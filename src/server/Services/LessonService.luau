--!strict
-- The first minutes (docs/design/first-minutes.md, the smallest set; the user's yes, 2026-11-23): the lesson a new player
-- is taken through once. The server keeps each player's step and the client only draws it (LessonController).
--   The player's "Lesson" attribute, the step:
--     "Dive"     on the dock, nothing caught yet: go to the strip
--     "First"    in the water, nothing caught yet (the first-fish rule, below, is on: the "LessonHold" attribute)
--     "Hop"      the first fish is theirs: hop to the next
--     "Run"      they have hopped: the rest of the dive, taught by nothing
--     "Deposit"  home with a catch: put it in the tank
--     "Train"    the first fish is in: ride the seahorse until Config.lessonGoal(), or until they get off it
--     "Again"    ridden: dive again
--     nil        over: down again (or never: no tank of their own ends it after the first dive)
--   The first-fish rule (RideService.FirstFish): until the first tame the hook takes only a fish they can hold, its meter
--   doesn't run, and it can't be hopped off; and one is put ahead of them as they go in when none is in reach. It lets go by
--   itself: Lesson.HoldMost in the water, Lesson.RideMost on one fish. Never off the submarine or on their own fish.
--   What happened is read from the attributes the other services already keep (State, TankFish, Training, MaxOxygen) and
--   from each tame (RideService.OnTamed). Each step is counted once (Roblox's onboarding funnel), in one fixed order.
-- That it is over is saved (SaveParts, part "Lesson"), so it is a player's first visits' only. Off (Config.Lesson.On 0) nothing here hooks anything.
-- In Studio: the workspace's "LessonTest" attribute, true before Play, switches it on, the movement sandbox or not.
-- Between dives (NULLROOM lessons, 2026-11-30): once the opening lesson is over, short lessons, one at a time, each with
-- its own Skip, in the player's "LessonTip" attribute (a name in TIPS, in their order; nil: none now):
--     "Tank"      open your own tank and put a fish in     a fish in the hands (not the ride fish) and a tank of one's own
--     "Sell"      sell a fish at the Sell stall             a fish that can be sold (in the hands, or stored in the tank)
--     "Aura"      buy the next aura at the Auras stall      the next aura's price in coins (Config.Aura.Prices)
--     "Seahorse"  upgrade the seahorse at its sign          the next level's price (Config.Train.Levels; Free) and a plot
--     "Pen"       upgrade the tank at its sign              the next stage's price (Config.PlotUpgrades; Free) and a plot
--     "Sub"       buy, then equip, a submarine at its stand the next sub's price and a land for it (SubService's rule);
--                                                           or one bought and none equipped
--   One is offered only on the dock, alive, with the opening lesson over, and only while it can be done right now (the
--   column on the right, read from the server's own numbers each look); it stays while it can, else the next in order
--   that can. In the water, dead or busy it is taken away and offered again on the dock (the client also keeps it off
--   while the end of a dive, a death or another window has the screen). Each is over when the game action itself
--   succeeds: the tank's fish count rising, AquariumService.Sold, the Aura, TrainerLevel or PlotStage attribute rising,
--   a sub owned and equipped. So what a player already has (an older save, or bought before it was offered) counts as
--   done the moment it shows. Skip: Action "LessonSkip", name (only the one offered). Done and skipped are saved with
--   the lesson (part "Lesson", Tips); an older save has no Tips and is read as none of them yet. Fusing is not one.
local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Auras = require(ReplicatedStorage.Shared.Auras)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local AquariumService = require(script.Parent.AquariumService)
local FishService = require(script.Parent.FishService)
local PackService = require(script.Parent.PackService)
local RideService = require(script.Parent.RideService)

type Wild = FishService.Wild
type Step = "Dive" | "First" | "Hop" | "Run" | "Deposit" | "Train" | "Again"
type Record = {
	Step: Step?,
	State: string, -- the State attribute as last seen
	Tamed: boolean, -- their first fish is theirs
	Reef: boolean, -- one of the goal land's own fish is theirs
	Dives: number, -- times into the water off the dock
	Deposited: boolean,
	Bonus: boolean, -- the first deposit's bonus is had (Config.Deposit.FirstBonus; saved, so once an account)
	TankFish: number, -- as last seen
	TrainFrom: number, -- their Oxygen as they got on the seahorse (0: not yet)
	Wet: number, -- os.clock() they went in, this dive
	HoldEnd: number, -- os.clock() the first-fish rule lets go (0: off)
	PutAt: number, -- os.clock() of the last look for a fish in reach
	Put: number, -- fish put for them so far
	Later: number, -- dives in at the seahorse or "Again" step (Lesson.AfterMost)
	ReefPut: boolean, -- the goal land's fish have been put ahead of them (Lesson.ReefPut)
	ReefBonus: boolean, -- the first Coral Reef fish's bonus is had (Lesson.ReefBonus; saved, so once an account)
	Counted: number, -- the furthest funnel step counted
	Links: { RBXScriptConnection },
	Tips: { [string]: string }, -- the lessons between dives over: "Done" or "Skip", by name
	Tip: string?, -- the one offered now
}

-- The lessons between dives, in the order they are offered
local TIPS = { "Tank", "Sell", "Aura", "Seahorse", "Pen", "Sub" }
local OVER = { Done = true, Skip = true }

-- The funnel, in its one order: a step reached after a later one isn't counted (so what could come out of order waits
-- for the first deposit).
local FUNNEL = {
	Joined = { 1, "Joined" },
	Dived = { 2, "Left the dock" },
	Landed = { 3, "First landing" },
	Tamed = { 4, "First tame" },
	Home = { 5, "First dive ended" },
	Deposited = { 6, "First deposit" },
	Trained = { 7, "Rode the seahorse" },
	Again = { 8, "Second dive" },
	Reef = { 9, "Tamed a Coral Reef fish" },
}

local LessonService = {}

local records: { [Player]: Record } = {}
local easy: { Config.FishType } = {} -- the first land's fish a new player holds, with no archetype to surprise them
local reefEasy: { Config.FishType } = {} -- the goal land's own fish with no archetype, the easiest to hold first

local function testing(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("LessonTest") == true
end

-- On at all (asked once, as the server starts), and on right now
local function wanted(): boolean
	return Config.Lesson.On ~= 0 or testing()
end

local function on(): boolean
	return testing() or (Config.Lesson.On ~= 0 and workspace:GetAttribute("Sandbox") ~= true)
end

local function count(player: Player, r: Record, step: { any })
	local number: number, name: string = step[1], step[2]
	if number <= r.Counted or Config.Lesson.Count == 0 then
		return
	end
	r.Counted = number
	if RunService:IsStudio() then
		print(`[Lesson] {player.Name}: {number} {name}`)
		return
	end
	task.spawn(function()
		local ok, problem = pcall(function()
			(AnalyticsService :: any):LogOnboardingFunnelStepEvent(player, number, name)
		end)
		if not ok then
			warn(`[Lesson] step {number} wasn't counted: {problem}`)
		end
	end)
end

local function setStep(player: Player, r: Record, step: Step?)
	if r.Step == step then
		return
	end
	r.Step = step
	player:SetAttribute("Lesson", step)
end

local function setHold(player: Player, r: Record, untilAt: number)
	r.HoldEnd = untilAt
	player:SetAttribute("LessonHold", if untilAt > 0 then true else nil)
end

local function attr(player: Player, name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- The first-fish rule is on (RideService asks in its tick: a table lookup and no more)
local function holding(player: Player): boolean
	local r = records[player]
	return r ~= nil and r.HoldEnd > 0 and os.clock() < r.HoldEnd and Config.Tame.On ~= 0 and on()
end

----------------------------------------------------------------------------------------------------------------------
-- A fish they can hold, in reach as they go in

local function ensureFish(player: Player, r: Record)
	local l = Config.Lesson
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") or #easy == 0 then
		return
	end
	r.PutAt = os.clock()
	local max = attr(player, "MaxOxygen")
	local s = FishService.streamS(root.Position)
	local there = FishService.nearest(root.Position, l.InReachWide, player, nil, function(w: Wild): boolean
		if not Config.firstFish(w.Type, w.SizeTier, w.Variant, max) then
			return false
		end
		local ahead = FishService.streamS(w.Root.Position) - s
		return ahead >= l.InReachFrom and ahead <= l.InReachTo
	end)
	local put = 0
	local first = math.abs(player.UserId)
	if not there then
		for i = 1, l.PutCount do
			if r.Put >= l.PutMost then
				break
			end
			r.Put += 1
			put += 1
			local side = if i % 2 == 1 then 1 else -1
			-- (one kind after another, so a first dive's two catches aren't the same fish: 2026-11-24)
			local kind = easy[(first + r.Put) % #easy + 1]
			FishService.put(kind, s + l.PutAhead + (i - 1) * l.PutGap, side * l.PutShare, l.PutLift)
		end
	end
	if RunService:IsStudio() then
		local word = if there
			then `{there.Type.Id} {math.floor((there.Root.Position - root.Position).Magnitude)} studs off`
			else `none in reach, {put} put`
		print(`[Lesson] a first fish for {player.Name} at s {math.floor(s)}: {word}`)
	end
end

-- On the way to the Coral Reef (the seahorse's goal reached): the first time they come to the goal land, its easiest
-- fish they can hold are put ahead of them, so the first one there is sure (Lesson.ReefPut; 2026-12-02)
local function reefPut(player: Player, r: Record)
	local l = Config.Lesson
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local start = FishService.landStart(l.GoalLand)
	if not root or not root:IsA("BasePart") or not start then
		return
	end
	local s = FishService.streamS(root.Position)
	if s < start - l.ReefBefore then
		return
	end
	local max = attr(player, "MaxOxygen")
	local kinds = {}
	for _, fish in reefEasy do
		if Config.firstFish(fish, "Normal", "", max) then
			table.insert(kinds, fish)
		end
	end
	if #kinds == 0 then
		-- (none they can hold yet: the put waits for a visit when they can, Lesson.ReefPut's "able to hold")
		return
	end
	r.ReefPut = true
	for i = 1, l.ReefPut do
		local side = if i % 2 == 1 then 1 else -1
		-- (the easiest first, then the next: two of the same kind side by side read as a glitch)
		local kind = kinds[(i - 1) % #kinds + 1]
		FishService.put(kind, s + l.ReefAhead + (i - 1) * l.PutGap, side * l.PutShare, l.PutLift)
	end
	if RunService:IsStudio() then
		print(
			`[Lesson] the goal land for {player.Name} at s {math.floor(s)} (land from {math.floor(start)}), max {max}: {#kinds} kinds they can hold, {kinds[1].Id} put {math.floor(
				l.ReefAhead
			)} ahead`
		)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Between dives: the short lessons (TIPS)

-- Coins enough for this price (always, while that thing is free)
local function affords(player: Player, price: any, free: boolean): boolean
	if free then
		return true
	end
	return type(price) == "number" and price == price and price >= 0 and AquariumService.coinsOf(player) >= price
end

-- Over by what the player has now: the action's result, in the server's own attributes
local function shows(player: Player, name: string): boolean
	if name == "Tank" then
		return attr(player, "TankFish") > 0
	elseif name == "Aura" then
		return attr(player, "Aura") > 0
	elseif name == "Seahorse" then
		return attr(player, "TrainerLevel") > 1
	elseif name == "Pen" then
		return attr(player, "PlotStage") > 0
	elseif name == "Sub" then
		return attr(player, "SubTier") > 0 and attr(player, "SubEquip") > 0
	end
	return false -- (Sell: only a sale ends it, AquariumService.Sold)
end

-- Can be done right now, by the same rules and prices the service that does it uses
local function doable(player: Player, name: string): boolean
	local plot = player:GetAttribute("Plot") ~= nil
	if name == "Tank" then
		return Config.Aquarium.On ~= 0 and plot and RideService.handsCount(player) > 0
	elseif name == "Sell" then
		if RideService.handsCount(player) > 0 then
			return true -- (the ride fish is not counted: it is never sold)
		end
		local tank = AquariumService.tankOf(player)
		if tank then
			for _, f in tank do
				if not f.On then
					return true -- (an equipped fish is never sold)
				end
			end
		end
		return false
	elseif name == "Aura" then
		local c = Config.Aura
		local price = c.Prices[attr(player, "Aura") + 1]
		return c.On ~= 0
			and attr(player, "Aura") + 1 <= #Auras.Tiers
			and type(price) == "number"
			and price > 0
			and affords(player, price, false)
	elseif name == "Seahorse" then
		local t = Config.Train
		local row = t.Levels[math.max(attr(player, "TrainerLevel"), 1) + 1]
		return t.On ~= 0
			and plot
			and row ~= nil
			and not PackService.upgradeHeld(player, "Seahorse")
			and affords(player, row.Price, t.Free == 1)
	elseif name == "Pen" then
		local u = Config.PlotUpgrades
		local stage = u.Stages[attr(player, "PlotStage") + 1]
		return u.On ~= 0
			and plot
			and player:GetAttribute("PlotStage") ~= nil
			and stage ~= nil
			and not PackService.upgradeHeld(player, "Plot")
			and affords(player, stage.Price, u.Free == 1)
	elseif name == "Sub" then
		local c = Config.Sub
		local tier = attr(player, "SubTier")
		if c.On == 0 then
			return false
		elseif tier > 0 and attr(player, "SubEquip") == 0 then
			return true -- (bought and not equipped: equipping is free)
		end
		-- (SubService's rule: sub N carries to land N + 1, so the next is for sale while that land is there)
		return c.Prices[tier + 1] ~= nil
			and tier + 2 <= #FishService.zones()
			and affords(player, c.Prices[tier + 1], c.Free == 1)
	end
	return false
end

local function alive(player: Player): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

-- Marks what is over and offers the one that can be done now (or none): kept while it can be, else the first in order
local function offer(player: Player, r: Record)
	for _, name in TIPS do
		if not r.Tips[name] and shows(player, name) then
			r.Tips[name] = "Done"
		end
	end
	local chosen: string? = nil
	if
		on()
		and r.Step == nil
		and r.Tamed
		and RideService.stateOf(player) == "Dock"
		and alive(player)
		and player:GetAttribute("TankRide") == nil
	then
		if r.Tip and not r.Tips[r.Tip] and doable(player, r.Tip) then
			chosen = r.Tip
		else
			for _, name in TIPS do
				if not r.Tips[name] and doable(player, name) then
					chosen = name
					break
				end
			end
		end
	end
	if chosen ~= r.Tip then
		r.Tip = chosen
		player:SetAttribute("LessonTip", chosen)
		if RunService:IsStudio() then
			print(`[Lesson] {player.Name}: tip {chosen or "none"}`)
		end
	end
end

local function tipOver(player: Player, r: Record, name: string, how: string)
	if r.Tips[name] then
		return
	end
	r.Tips[name] = how
	if RunService:IsStudio() then
		print(`[Lesson] {player.Name}: tip {name} {how}`)
	end
	offer(player, r)
end

----------------------------------------------------------------------------------------------------------------------
-- The steps

local function finish(player: Player, r: Record)
	setStep(player, r, nil)
	setHold(player, r, 0)
end

-- After the first deposit: ride the seahorse, or (strong enough already) dive again
local function onward(player: Player, r: Record)
	if r.Reef then
		count(player, r, FUNNEL.Reef)
	end
	if attr(player, "MaxOxygen") >= Config.lessonGoal() then
		setStep(player, r, "Again")
	else
		setStep(player, r, "Train")
	end
end

local function wentIn(player: Player, r: Record)
	r.Dives += 1
	r.Wet = os.clock()
	count(player, r, FUNNEL.Dived)
	if r.Dives > 1 and r.Deposited then
		count(player, r, FUNNEL.Again)
	end
	if not r.Tamed then
		setStep(player, r, "First")
	elseif r.Step == "Train" or r.Step == "Again" then
		-- (on to the Coral Reef: the step lasts, Lesson.AfterMost dives at most; 0 ends it here, as before)
		r.Later += 1
		if r.Later > Config.Lesson.AfterMost then
			finish(player, r)
		end
	end
end

local function cameHome(player: Player, r: Record)
	setHold(player, r, 0)
	if not r.Tamed then
		setStep(player, r, "Dive")
		return
	end
	count(player, r, FUNNEL.Home)
	if r.Deposited then
		return
	end
	if player:GetAttribute("Plot") == nil then
		finish(player, r) -- (no tank of their own: nothing more to teach)
	elseif RideService.handsCount(player) > 0 then -- (not the ride fish: it stays in its own slot)
		setStep(player, r, "Deposit")
	end
end

local function onState(player: Player, r: Record)
	local state = player:GetAttribute("State")
	if type(state) ~= "string" or state == r.State or not on() then
		return
	end
	local was = r.State
	r.State = state
	if state == "Dock" then
		if was ~= "" then
			cameHome(player, r)
		elseif r.Step == nil and not r.Tamed then
			setStep(player, r, "Dive")
		end
		return
	end
	if was == "Dock" or was == "" then
		wentIn(player, r)
		if state == "Free" and not r.Tamed and Config.Tame.On ~= 0 then
			setHold(player, r, os.clock() + Config.Lesson.HoldMost)
			ensureFish(player, r)
		end
	end
	if state == "Riding" then
		count(player, r, FUNNEL.Landed)
		if not r.Tamed and r.HoldEnd > 0 then
			setHold(player, r, math.min(r.HoldEnd, os.clock() + Config.Lesson.RideMost))
		elseif r.Step == "Hop" and was == "Jumping" then
			setStep(player, r, "Run")
		end
	elseif state == "Free" and was == "Riding" and not r.Tamed and r.HoldEnd > 0 then
		-- (that fish was lost under them: the rule is for the next one, within what is left of the dive's own time)
		setHold(player, r, r.Wet + Config.Lesson.HoldMost)
	elseif state == "Drowning" or state == "Failing" or state == "Carried" then
		setHold(player, r, 0)
	end
end

local function onTamed(player: Player, w: Wild)
	local r = records[player]
	if not r or not on() then
		return
	end
	setHold(player, r, 0)
	if w.Type.Home == Config.Lesson.GoalLand then
		r.Reef = true
		if r.Deposited then
			count(player, r, FUNNEL.Reef)
			-- the first Coral Reef fish's bonus (Lesson.ReefBonus, a draft: 0 is none): once an account; Ride
			-- "ReefBonus", coins says so
			local bonus = Config.Lesson.ReefBonus
			if bonus > 0 and not r.ReefBonus then
				r.ReefBonus = true
				task.defer(function()
					if player.Parent == Players and AquariumService.give(player, bonus) then
						Net.Ride:FireClient(player, "ReefBonus", bonus)
					end
				end)
			end
			-- (the lesson's last goal: over)
			if r.Step == "Train" or r.Step == "Again" then
				finish(player, r)
			end
		end
	end
	if not r.Tamed then
		r.Tamed = true
		count(player, r, FUNNEL.Tamed)
		setStep(player, r, "Hop")
	end
end

local function onTankFish(player: Player, r: Record)
	local fish = attr(player, "TankFish")
	local more = fish > r.TankFish
	r.TankFish = fish
	if not more or r.Deposited or not on() then
		return
	end
	if not r.Tamed then
		-- (fish in the tank with none made theirs here: given back from a save, so not a new player)
		r.Tamed, r.Deposited, r.Bonus, r.ReefBonus = true, true, true, true
		finish(player, r)
		return
	end
	r.Deposited = true
	count(player, r, FUNNEL.Deposited)
	-- the first deposit's bonus (Config.Deposit.FirstBonus): once an account, after this telling is over (this runs
	-- inside AquariumService's own, which giving coins would start again); Ride "FirstBonus", coins says so
	local bonus = Config.Deposit.FirstBonus
	if bonus > 0 and not r.Bonus then
		r.Bonus = true
		task.defer(function()
			if player.Parent == Players and AquariumService.give(player, bonus) then
				Net.Ride:FireClient(player, "FirstBonus", bonus)
			end
		end)
	end
	onward(player, r)
end

local function join(player: Player)
	if records[player] then
		return
	end
	local r: Record = {
		Step = nil,
		State = "",
		Tamed = false,
		Reef = false,
		Dives = 0,
		Deposited = false,
		Bonus = false,
		TankFish = attr(player, "TankFish"),
		TrainFrom = 0,
		Wet = 0,
		HoldEnd = 0,
		PutAt = 0,
		Put = 0,
		Later = 0,
		ReefPut = false,
		ReefBonus = false,
		Counted = 0,
		Links = {},
		Tips = {},
		Tip = nil,
	}
	if r.TankFish > 0 then
		r.Tamed, r.Deposited, r.Bonus, r.ReefBonus = true, true, true, true -- (not a new player)
	end
	records[player] = r
	local function watch(name: string, f: () -> ())
		table.insert(r.Links, player:GetAttributeChangedSignal(name):Connect(f))
	end
	watch("State", function()
		onState(player, r)
		offer(player, r)
	end)
	watch("TankFish", function()
		onTankFish(player, r)
	end)
	watch("Training", function()
		if not r.Deposited or not on() then
			return
		end
		if player:GetAttribute("Training") == true then
			r.TrainFrom = attr(player, "MaxOxygen")
			count(player, r, FUNNEL.Trained)
		elseif
			Config.Lesson.TrainToGoal == 0
			and r.Step == "Train"
			and r.TrainFrom > 0
			and attr(player, "MaxOxygen") > r.TrainFrom
		then
			-- (off it again with some Oxygen gained: that was the lesson until 2026-12-02; now the goal is, Lesson.TrainToGoal)
			setStep(player, r, "Again")
		end
	end)
	watch("MaxOxygen", function()
		if r.Step == "Train" and on() then
			onward(player, r)
			if r.Step == "Again" then
				-- the goal reached on the seahorse: Ride "LessonGoal", Oxygen. The moment is the client's (the step
				-- alone can't say it: a player strong enough already goes from the deposit straight to "Again")
				Net.Ride:FireClient(player, "LessonGoal", Config.lessonGoal())
			end
		end
	end)
	if on() then
		count(player, r, FUNNEL.Joined)
	end
	onState(player, r)
	offer(player, r)
end

local function leave(player: Player)
	local r = records[player]
	if r then
		for _, link in r.Links do
			link:Disconnect()
		end
		records[player] = nil
	end
end

-- For saving (SaveParts, part "Lesson"): whether it is over for them, and the lessons between dives done or skipped
-- (Tips, by name: "Done" or "Skip"); nil while we don't have them
function LessonService.dump(player: Player): { [string]: any }?
	local r = records[player]
	if not r then
		return nil
	end
	return { Done = r.Deposited and r.Step == nil, Tips = table.clone(r.Tips), Bonus = r.Bonus, ReefBonus = r.ReefBonus }
end

-- (a save from before the lessons between dives has no Tips: none of them is over yet, except what already shows)
function LessonService.restore(player: Player, kept: any): boolean
	local r = records[player]
	if r and type(kept) == "table" then
		if kept.Bonus == true or kept.Done == true then
			r.Bonus = true
		end
		-- (a lesson over before the reef's bonus was had: not a new player's, so not theirs)
		if kept.ReefBonus == true or kept.Done == true then
			r.ReefBonus = true
		end
		if kept.Done == true then
			r.Tamed, r.Deposited = true, true
			setHold(player, r, 0)
			setStep(player, r, nil)
		end
		if type(kept.Tips) == "table" then
			for _, name in TIPS do
				local how = kept.Tips[name]
				if type(how) == "string" and OVER[how] and not r.Tips[name] then
					r.Tips[name] = how
				end
			end
		end
		offer(player, r)
	end
	return true
end

function LessonService.Init()
	if not wanted() then
		return
	end
	for _, fish in Config.Fish do
		if fish.Home == 1 and fish.Archetype == "" and Config.firstFish(fish, "Normal", "", Config.Oxygen.StartMax) then
			table.insert(easy, fish)
		end
		if fish.Home == Config.Lesson.GoalLand and fish.Archetype == "" then
			table.insert(reefEasy, fish)
		end
	end
	table.sort(reefEasy, function(a: Config.FishType, b: Config.FishType): boolean
		return Config.requiredOf(a, "Normal", "") < Config.requiredOf(b, "Normal", "")
	end)
	RideService.FirstFish = holding
	RideService.OnTamed = onTamed
	AquariumService.Sold = function(player: Player)
		local r = records[player]
		if r then
			tipOver(player, r, "Sell", "Done")
		end
	end
	-- Skip, on the lesson offered now (Action "LessonSkip", name)
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, name: any)
		local r = records[player]
		if action ~= "LessonSkip" or not r or type(name) ~= "string" or r.Tip ~= name then
			return
		end
		tipOver(player, r, name, "Skip")
	end)
end

function LessonService.Start()
	if not wanted() then
		return
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
	-- (the rule lets go by itself; and a player floating or hopping with no fish to take gets one)
	while true do
		task.wait(0.5)
		local now = os.clock()
		for player, r in records do
			-- (each in a pcall: one error here once ended this loop for the server's life, and with it every
			-- first-fish hold's letting go and every lesson tip)
			local ok, problem = pcall(function()
				-- (coins, catches and prices change all the time: what can be done now is looked at again)
				offer(player, r)
				if
					Config.Lesson.ReefPut > 0
					and (r.Step == "Train" or r.Step == "Again")
					and not r.Reef
					and not r.ReefPut
					and (r.State == "Free" or r.State == "Riding" or r.State == "Jumping")
				then
					reefPut(player, r)
				end
				if r.HoldEnd > 0 then
					if not holding(player) then
						setHold(player, r, 0)
					elseif
						(r.State == "Free" or r.State == "Jumping")
						and now - r.PutAt >= Config.Lesson.PutEvery
						and r.Put < Config.Lesson.PutMost
					then
						ensureFish(player, r)
					end
				end
			end)
			if not ok then
				warn("[Lesson] " .. tostring(problem))
			end
		end
	end
end

return LessonService
