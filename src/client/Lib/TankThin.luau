--!strict
-- Perf round 3, task s2 (docs/perf/round3.md, "Tank fish and sparkles: the options"): the levers on the tanks' fish
-- that change how the tanks look. Each one is its own Config.Perf switch, and 0 is today. They are options for Hugo to
-- pick from, and none of them is on in the file. Everything here happens on this machine only; the server, the tank's
-- money and the lap the server works out (TankRideService.lapOf) are untouched.
--
--   A1 TankFit          a tank fish is at most this many studs long here (ScaleTo on our own copy). Its lap and its
--                       pace stay the server's, so a shrunk big fish still turns on its small lap as it does today
--   A2 TankCap          a tank shows at most this many of its fish at once. Every TankSwap seconds of the tank clock
--                       one of them fades out and one not shown fades in (TankFade seconds), so all are seen in turn
--   A3 TankThin         a tank further than TankThinFrom studs from the camera shows only this many (its biggest, in
--                       turn as in A2); our own tank is never thinned
--   B1 TankSparkleEach  no tank fish's Gold or Rainbow sparkles come faster than this many a second
--   B2 TankSparkleTank  a tank's sparkles together come at most this many a second, shared evenly by its fish
--   B3 TankSparkleTop   only this many fish in each tank sparkle (its biggest)
--
-- A fish not shown is taken out of the world on this machine (parented to nil, as the perf bench's "tankFish" switch
-- does), so its parts and joints cost nothing; CollectionService then forgets it for every controller, and it comes
-- back as a new arrival when shown again. Set back to 0, every switch puts back exactly what it changed (scale,
-- shown, Rate), so the bench can measure a version and today in one playtest (tools/perf/bench.luau "cfg:").
-- Tanks are told apart by their fish's TankCentre (X, Z), never by folder: the bench keeps all its tanks in one.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local TankLap = require(script.Parent.TankLap)

local TankThin = {}

local TAG = "TankFish"
local SPARKLE = "VariantSparkle" -- (Shared.Variants' sparkles)
local TICK = 0.25 -- seconds between looks at the tanks (fades are moved every frame)
local LOST_AFTER = 30 -- seconds a fish taken out may wait for its folder to come back into the world before it is let go
local NEAR_BAND = 10 -- studs of grace round TankThinFrom, so a tank at the edge doesn't flicker between full and thin

type Fish = {
	model: Model,
	tank: string,
	long: number, -- its real length (kind and size), the server's size
	phase: number, -- (a fixed tie-break for the order)
	base: number?, -- the server's scale, kept while fitted
	factor: number, -- the fit: 1 today
	out: boolean, -- taken out of the world by us
	parent: Instance?, -- while out: where it goes back
	outSince: number,
	gone: RBXScriptConnection?, -- while out: its folder destroyed, it goes too
	fading: number, -- 0 none, 1 in, -1 out
	fadeFrom: number,
	parts: { BasePart }?,
	sparkle: ParticleEmitter?,
	rate: number?, -- the sparkles' own Rate, as the server made it
	putting: boolean, -- (we are moving it in or out: the tag signals that fires are ours)
}

type Tank = {
	key: string,
	centre: Vector3,
	order: { Fish }, -- biggest first; the A2/A3 turn moves the front to the back
	sorted: boolean,
	far: boolean,
	swapAt: number?,
	own: boolean,
}

local fishes: { [Model]: Fish } = {}
local tanks: { [string]: Tank } = {}
local nextTick = 0
local active = false -- something is changed from today (or was, and is still being put back)
local refitted: { Model } = {}
local beforeScale: ((Model) -> ())? = nil -- (TankRideController: the fold on it taken off where it shows, first)

local function keyOf(centre: Vector3): string
	return string.format("%d,%d", math.round(centre.X), math.round(centre.Z))
end

local function lengthOf(model: Model): number
	local kind = Config.FishById[tostring(model:GetAttribute("FishType"))]
	return if kind then kind.Size.Z * Config.sizeScale(Config.sizeTierOf(model), kind) else 14
end

local function anyOn(): boolean
	local p = Config.Perf :: any
	return (p.TankFit or 0) > 0
		or (p.TankCap or 0) > 0
		or (p.TankThin or 0) > 0
		or (p.TankSparkleEach or 0) > 0
		or (p.TankSparkleTank or 0) > 0
		or (p.TankSparkleTop or 0) > 0
end

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local known = fishes[model]
	if known then
		return -- (back in the world after we took it out)
	end
	local centre = model:GetAttribute("TankCentre")
	if typeof(centre) ~= "Vector3" then
		return
	end
	local key = keyOf(centre)
	local phase = model:GetAttribute("TankPhase")
	local f: Fish = {
		model = model,
		tank = key,
		long = lengthOf(model),
		phase = if type(phase) == "number" then phase else 0,
		base = nil,
		factor = 1,
		out = false,
		parent = nil,
		outSince = 0,
		gone = nil,
		fading = 0,
		fadeFrom = 0,
		parts = nil,
		sparkle = nil,
		rate = nil,
		putting = false,
	}
	fishes[model] = f
	local tank = tanks[key]
	if not tank then
		tank = {
			key = key,
			centre = Vector3.new(centre.X, centre.Y, centre.Z),
			order = {},
			sorted = false,
			far = false,
			swapAt = nil,
			own = false,
		}
		tanks[key] = tank
	end
	table.insert(tank.order, f)
	tank.sorted = false
end

local function setFade(f: Fish, alpha: number)
	if not f.parts then
		local parts = {}
		for _, d in f.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
			end
		end
		f.parts = parts
	end
	for _, part in f.parts :: { BasePart } do
		part.LocalTransparencyModifier = alpha
	end
end

local function forget(f: Fish)
	if f.gone then
		f.gone:Disconnect()
		f.gone = nil
	end
	fishes[f.model] = nil
	local tank = tanks[f.tank]
	if tank then
		local i = table.find(tank.order, f)
		if i then
			table.remove(tank.order, i)
		end
		if #tank.order == 0 then
			tanks[f.tank] = nil
		end
	end
end

-- Back to how the server made it: its own scale and its own sparkles (a fish leaving the tank for good, or a switch
-- set back to 0)
local function unfit(f: Fish)
	if f.base then
		if beforeScale then
			beforeScale(f.model)
		end
		f.model:ScaleTo(f.base :: number)
	end
	f.base = nil
	f.factor = 1
	f.parts = nil
	if f.sparkle and f.rate and f.sparkle.Rate ~= f.rate then
		f.sparkle.Rate = f.rate
	end
end

local function removed(model: Instance)
	local f = fishes[model :: Model]
	if not f or f.putting or f.out then
		return -- (ours: taken out to be hidden)
	end
	-- its tag taken away by the server (ridden in the tank), or gone: as the server made it, and forgotten
	if model.Parent ~= nil then
		unfit(f)
		if f.fading ~= 0 then
			setFade(f, 0)
		end
	end
	forget(f)
end

local function takeOut(f: Fish, now: number)
	if f.out then
		return
	end
	local parent = f.model.Parent
	if not parent then
		return
	end
	f.out = true
	f.parent = parent
	f.outSince = now
	f.fading = 0
	f.gone = parent.Destroying:Connect(function()
		if f.out then
			forget(f)
			f.model:Destroy()
		end
	end)
	f.putting = true
	f.model.Parent = nil
	f.putting = false
end

local function putBack(f: Fish, clock: number, fade: number)
	if not f.out then
		return
	end
	local parent = f.parent
	if not parent or not parent:IsDescendantOf(game) then
		return -- (its folder is out of the world itself: the bench's own switch; it waits)
	end
	if f.gone then
		f.gone:Disconnect()
		f.gone = nil
	end
	f.out = false
	f.parent = nil
	if fade > 0 then
		setFade(f, 1)
		f.fading, f.fadeFrom = 1, clock
	end
	f.putting = true
	f.model.Parent = parent
	f.putting = false
end

local function sortTank(tank: Tank)
	table.sort(tank.order, function(a, b)
		if a.long ~= b.long then
			return a.long > b.long
		end
		return a.phase < b.phase
	end)
	tank.sorted = true
end

-- Our own tank's middle (X, Z), or nil (the bench has none)
local function ownCentre(): Vector3?
	local name = Players.LocalPlayer:GetAttribute("Plot")
	local blockout = workspace:FindFirstChild("ClaudeBlockout")
	local dock = blockout and blockout:FindFirstChild("Dock")
	local plots = dock and dock:FindFirstChild("Plots")
	local plot = plots and type(name) == "string" and plots:FindFirstChild(name)
	local water = plot and plot:FindFirstChild("TankWater")
	return if water and water:IsA("BasePart") then water.Position else nil
end

-- How many of a tank's fish it shows now (math.huge: all)
local function shownOf(tank: Tank, eye: Vector3): number
	local p = Config.Perf :: any
	local want = math.huge
	local cap = p.TankCap or 0
	if cap > 0 then
		want = cap
	end
	local thin = p.TankThin or 0
	if thin > 0 and not tank.own then
		local from = p.TankThinFrom or 100
		local d = (Vector3.new(tank.centre.X, eye.Y, tank.centre.Z) - eye).Magnitude
		if tank.far then
			tank.far = d > from - NEAR_BAND
		else
			tank.far = d > from + NEAR_BAND
		end
		if tank.far then
			want = math.min(want, thin)
		end
	else
		tank.far = false
	end
	return want
end

local function tick(eye: Vector3, clock: number)
	local p = Config.Perf :: any
	local lapNow = TankLap.now()
	local fit = p.TankFit or 0
	local swap = p.TankSwap or 0
	local fade = p.TankFade or 0
	local each, perTank, top = p.TankSparkleEach or 0, p.TankSparkleTank or 0, p.TankSparkleTop or 0
	local own = ownCentre()
	local changed = false
	local count = 0
	for _ in tanks do
		count += 1
	end
	local index = 0
	for _, tank in tanks do
		index += 1
		if not tank.sorted then
			sortTank(tank)
		end
		tank.own = own ~= nil and math.abs(own.X - tank.centre.X) < 2 and math.abs(own.Z - tank.centre.Z) < 2
		local order = tank.order
		-- (taken out, and its folder out of the world too long: destroyed by the server while we held it; let go)
		for i = #order, 1, -1 do
			local f = order[i]
			if f.out and not (f.parent and f.parent:IsDescendantOf(game)) and clock - f.outSince > LOST_AFTER then
				forget(f)
				f.model:Destroy()
			end
		end
		local n = #order
		local want = shownOf(tank, eye)
		-- A2/A3: the turn, on the tank clock (held still for the bench's frozen stills); each tank at its own moment
		if want < n and swap > 0 then
			if not tank.swapAt then
				tank.swapAt = lapNow + swap * (index / math.max(count, 1))
			elseif lapNow >= tank.swapAt then
				table.insert(order, table.remove(order, 1) :: Fish)
				tank.swapAt = lapNow + swap
			end
		else
			tank.swapAt = nil
		end
		local sparkly = 0
		for i, f in order do
			local model = f.model
			-- A1: the fit
			local factor = if fit > 0 and f.long > fit then fit / f.long else 1
			if math.abs(factor - f.factor) > 1e-4 then
				if not f.base then
					f.base = model:GetScale()
				end
				table.insert(refitted, model)
				if beforeScale then
					beforeScale(model)
				end
				model:ScaleTo((f.base :: number) * factor)
				f.factor = factor
				f.parts = nil
				if factor == 1 then
					f.base = nil
				end
				changed = true
			end
			-- A2/A3: shown or not
			local shown = i <= want
			if shown and f.out then
				putBack(f, clock, fade)
				changed = true
			elseif not shown and not f.out then
				if fade > 0 and f.fading ~= -1 then
					if f.fading == 0 then
						setFade(f, 0)
					end
					f.fading, f.fadeFrom = -1, clock
				elseif fade <= 0 then
					takeOut(f, clock)
				end
				changed = true
			elseif shown and f.fading == -1 then
				f.fading, f.fadeFrom = 1, clock -- (wanted back while fading out)
			end
			-- B: the sparkles of the fish shown, biggest first
			local e = f.sparkle
			if not e or e.Parent == nil then
				local found = model:FindFirstChild(SPARKLE, true)
				e = if found and found:IsA("ParticleEmitter") then found else nil
				f.sparkle = e
				f.rate = if e then e.Rate else nil
			end
			if e and f.rate and not f.out then
				sparkly += 1
			end
		end
		local share = if perTank > 0 and sparkly > 0
			then perTank / math.min(sparkly, if top > 0 then top else sparkly)
			else math.huge
		local rank = 0
		for _, f in order do
			local e, rate = f.sparkle, f.rate
			if e and rate and not f.out then
				rank += 1
				local r = rate
				if each > 0 then
					r = math.min(r, each)
				end
				if top > 0 and rank > top then
					r = 0
				end
				r = math.min(r, share)
				if math.abs(e.Rate - r) > 1e-3 then
					e.Rate = r
					changed = true
				end
			end
		end
	end
	return changed
end

-- Each frame, before the tank fish are placed (TankRideController.animate). Returns the fish just scaled (A1): their
-- laps (the view test's ball) and any fold on them must be read again. Nothing at all happens while every switch is 0
-- and nothing is left to put back.
function TankThin.step(eye: Vector3): { Model }
	table.clear(refitted)
	local on = anyOn()
	if not on and not active then
		return refitted
	end
	local clock = os.clock()
	local fade = (Config.Perf :: any).TankFade or 0
	-- the fades, every frame
	for _, f in fishes do
		if f.fading ~= 0 then
			local u = if fade > 0 then math.clamp((clock - f.fadeFrom) / fade, 0, 1) else 1
			if f.fading == 1 then
				setFade(f, 1 - u)
				if u >= 1 then
					f.fading = 0
				end
			else
				setFade(f, u)
				if u >= 1 then
					f.fading = 0
					setFade(f, 0)
					takeOut(f, clock)
				end
			end
		end
	end
	if clock < nextTick then
		return refitted
	end
	nextTick = clock + TICK
	local changed = tick(eye, clock)
	-- (back to today and nothing moving: quiet again)
	if not on and not changed then
		local busy = false
		for _, f in fishes do
			if f.out or f.fading ~= 0 or f.base then
				busy = true
				break
			end
		end
		active = busy
	else
		active = true
	end
	return refitted
end

-- The length a tank fish is shown at here (A1), or nil when it is its real size
function TankThin.shownLength(model: Model): number?
	local f = fishes[model]
	return if f and f.factor < 1 then f.long * f.factor else nil
end

-- Studio's counts for the perf bench: fish taken out, fitted, sparkles a second in all
function TankThin.counts(): { [string]: number }
	local out, fitted, rate = 0, 0, 0
	for _, f in fishes do
		if f.out then
			out += 1
		end
		if f.factor < 1 then
			fitted += 1
		end
		if f.sparkle and not f.out then
			rate += f.sparkle.Rate
		end
	end
	return { hidden = out, fitted = fitted, sparkleRate = rate }
end

function TankThin.start(before: (Model) -> ())
	beforeScale = before
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(removed)
	for _, model in CollectionService:GetTagged(TAG) do
		add(model)
	end
end

return TankThin
