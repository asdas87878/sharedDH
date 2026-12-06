--!nocheck
-- Ride a Fish perf bench (tools/perf/README.md). One file, installed twice by `tools/perf/bench.py install` (Edit):
--   ServerScriptService.ZZPerfBench (Script): builds the fixed heavy lobby on command.
--   StarterPlayer.StarterPlayerScripts.ZZPerfBench (LocalScript): drives fixed cameras, samples frame times and
--   memory, runs the on/off toggles, and reports back.
-- Both sit idle until `bench.py` sets workspace attribute "PerfBenchCmd" (a JSON command) in a playtest, and both do
-- nothing at all outside Studio. The ZZ prefix is the release check's "test helper left in" mark: `bench.py remove`
-- takes them out. Never save or publish with them in.
--
-- The scenario (fixed, so before and after are the same scene):
--   * every plot's tank full: 8 plots x 17 shown fish (Config.Aquarium.Show), built exactly as AquariumService.show
--     builds them (FishModel.build, Variants.apply on the server, scaled, anchored, "TankFish"-tagged so the client's
--     AquariumController swims them), big kinds, Huge/Giant/Colossal/Big, Rainbow and Gold alternating;
--   * RING fish ridden round the dock: unanchored, their own Swim/Turn movers driven by the server (as wild fish are),
--     with their wakes, each carrying a rider stand-in tagged "AuraRig" with a top aura (tiers 9 to 12, riding);
--   * one HERO fish (a Rainbow Huge Molten Megalodon with a tier 12 rider) held still beside the dock for the stills.
-- The glow blocks are the map's own (Workspace.ClaudeBlockout.Lane "Glow" Neon parts); the "glow" stop looks at the
-- densest patch of them.
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stats = game:GetService("Stats")

local NET = "ZZPerfBenchNet"
local FOLDER = "ZZPerfBench"

-- the scenario's numbers
local KINDS = {
	"TheDevourer",
	"Kraken",
	"BoneLeviathan",
	"MoltenMegalodon",
	"Megalodon",
	"Mosasaurus",
	"PhantomWhale",
	"VoidWhale",
	"EmberSerpent",
	"LanternLeviathan",
	"GalleonWhale",
	"StormSerpent",
	"HalfboneMegalodon",
	"BlueWhale",
}
local SIZES = { "Huge", "Giant", "Colossal", "Big" }
local VARIANTS = { "Rainbow", "Gold" }
local TANK_FISH = 17
local RING_FISH = 12
local RING_CENTRE = Vector3.new(3000, 0, -105)
local RING_RADIUS = 75
local RING_SPEED = 18 -- studs a second
local AURA_TIERS = { 12, 11, 10, 9 }
local HERO =
	{ Kind = "MoltenMegalodon", Size = "Huge", Variant = "Rainbow", At = Vector3.new(2950, 22, -100), Aura = 12 }

-- the fixed cameras (also the stills' cameras)
local STOPS = {
	lobby = CFrame.lookAt(Vector3.new(3000, 70, 40), Vector3.new(3000, 5, -130)),
	tanks = CFrame.lookAt(Vector3.new(3000, 24, -130), Vector3.new(3000, 8, -192)),
	hero = CFrame.lookAt(Vector3.new(3045, 40, -30), Vector3.new(2950, 20, -100)),
	glow = CFrame.lookAt(Vector3.new(2700, -840, 13150), Vector3.new(2900, -920, 13450)),
	-- "orbit": moving, one lap round the dock in the sample time (see orbitAt)
}
-- cameras for the stills only (the quality reference); the measured stops above stay as they were measured
local SHOTS = {
	wide = CFrame.lookAt(Vector3.new(3000, 170, 90), Vector3.new(3000, 0, -120)),
	rainbow = CFrame.lookAt(Vector3.new(3075, 55, -45), Vector3.new(2950, 22, -100)), -- with "solo"
}
for name, cf in SHOTS do
	STOPS[name] = cf
end
local function orbitAt(u: number): CFrame
	local a = u * math.pi * 2
	local at = Vector3.new(3000, 0, -110) + Vector3.new(math.sin(a) * 120, 45, math.cos(a) * 120)
	return CFrame.lookAt(at, Vector3.new(3000, 8, -110))
end

local function pick(list, i)
	return list[(i - 1) % #list + 1]
end

---------------------------------------------------------------------------------------------------------- server
local function server()
	local ServerScriptService = game:GetService("ServerScriptService")
	local ServerStorage = game:GetService("ServerStorage")
	local Config = require(ReplicatedStorage.Shared.Config)
	local Variants = require(ReplicatedStorage.Shared.Variants)
	local FishModel = require(ServerScriptService.Server.Lib.FishModel)

	local net = Instance.new("RemoteEvent")
	net.Name = NET
	net.Parent = ReplicatedStorage
	local result = Instance.new("StringValue")
	result.Name = "ZZPerfBenchResult"
	result.Parent = ServerStorage

	local folder: Folder? = nil
	local ring = {}
	local beat: RBXScriptConnection? = nil

	local function kindOf(id: string)
		return Config.FishById[id]
	end

	local function rider(fish: Model, tier: number, name: string): Model
		local root = fish.PrimaryPart :: BasePart
		local saddle = root:FindFirstChild("Saddle") :: Attachment?
		local m = Instance.new("Model")
		m.Name = name
		local hrp = Instance.new("Part")
		hrp.Name = "HumanoidRootPart"
		hrp.Size = Vector3.new(2, 2, 1)
		hrp.Transparency = 1
		hrp.CanCollide = false
		hrp.CanTouch = false
		hrp.CanQuery = false
		hrp.Massless = true
		hrp.Anchored = false
		hrp.CFrame = if saddle then saddle.WorldCFrame * CFrame.new(0, 2.5, 0) else root.CFrame
		hrp.Parent = m
		m.PrimaryPart = hrp
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = hrp
		w.Parent = hrp
		m:SetAttribute("Aura", tier)
		m:SetAttribute("State", "Riding")
		CollectionService:AddTag(m, "AuraRig")
		m.Parent = fish
		return m
	end

	local function wildSized(id: string, size: string, variant: string, at: CFrame): Model?
		local kind = kindOf(id)
		if not kind then
			warn("[ZZPerfBench] no fish " .. id)
			return nil
		end
		local model = FishModel.build(kind)
		local scale = Config.sizeScale(size, kind)
		model:SetAttribute("SizeTier", size)
		model:SetAttribute("Size", scale)
		if scale ~= 1 then
			model:ScaleTo(model:GetScale() * scale)
		end
		model:SetAttribute("Variant", variant)
		Variants.apply(model, variant)
		model:PivotTo(at)
		return model
	end

	local function build()
		local old = workspace:FindFirstChild(FOLDER)
		if old then
			old:Destroy()
		end
		table.clear(ring)
		local root = Instance.new("Folder")
		root.Name = FOLDER
		local tanks = Instance.new("Folder")
		tanks.Name = "Tanks"
		tanks.Parent = root
		local a = Config.Aquarium
		local plots = workspace.ClaudeBlockout.Dock.Plots
		local n = 0
		for p = 1, 8 do
			local plot = plots:FindFirstChild("Plot" .. p)
			local water = plot and plot:FindFirstChild("TankWater")
			if water then
				local half = water.Size / 2
				local count = TANK_FISH
				for i = 1, count do
					n += 1
					local id = pick(KINDS, n + p)
					local size = pick(SIZES, n)
					local variant = pick(VARIANTS, n)
					local kind = kindOf(id)
					if kind then
						local model = FishModel.build(kind)
						CollectionService:RemoveTag(model, FishModel.Tag)
						Variants.apply(model, variant)
						local own = kind.Size.Z * Config.sizeScale(size, kind)
						local shown = math.clamp(own * a.ShowShare, a.ShowLeast, a.ShowMost)
						model:ScaleTo(model:GetScale() * shown / math.max(kind.Size.Z, 0.1))
						local r = model.PrimaryPart
						for _, d in r:GetChildren() do
							if d:IsA("Constraint") or d:IsA("Trail") then
								d:Destroy()
							end
						end
						r.Anchored = true
						local u = (i - 0.5) / count
						local rx = math.max(half.X - shown / 2 - 4, 4) * (0.45 + 0.5 * u)
						local rz = math.max(half.Z - shown / 2 - 4, 4) * (0.45 + 0.5 * u)
						local y = water.Position.Y - half.Y + 5 + (water.Size.Y - 10) * ((i * 0.618034) % 1)
						model:SetAttribute("TankCentre", Vector3.new(water.Position.X, y, water.Position.Z))
						model:SetAttribute("TankReach", Vector3.new(rx, math.min(2, half.Y / 6), rz))
						model:SetAttribute("TankPhase", (i * 2.399963) % (math.pi * 2))
						model:SetAttribute(
							"TankPace",
							a.SwimPace / math.max((rx + rz) / 2, 1) * (if i % 2 == 0 then 1 else -1)
						)
						model:SetAttribute("SizeTier", size)
						model:SetAttribute("Variant", variant)
						model:PivotTo(CFrame.new(water.Position.X + rx, y, water.Position.Z))
						CollectionService:AddTag(model, "TankFish")
						model.Parent = tanks
					end
					if n % 8 == 0 then
						task.wait()
					end
				end
			end
		end
		-- the ring: ridden fish round the dock
		local ringFolder = Instance.new("Folder")
		ringFolder.Name = "Ring"
		ringFolder.Parent = root
		for i = 1, RING_FISH do
			local phase = (i - 1) / RING_FISH * math.pi * 2
			local y = 12 + (i % 3) * 6
			local at = RING_CENTRE + Vector3.new(math.cos(phase) * RING_RADIUS, y, math.sin(phase) * RING_RADIUS)
			local way = Vector3.new(-math.sin(phase), 0, math.cos(phase))
			local model = wildSized(
				pick(KINDS, i),
				pick({ "Huge", "Giant", "Colossal" }, i),
				pick(VARIANTS, i),
				CFrame.lookAt(at, at + way)
			)
			if model then
				rider(model, pick(AURA_TIERS, i), "Rider" .. i)
				model.Parent = ringFolder
				local r = model.PrimaryPart
				pcall(function()
					r:SetNetworkOwner(nil)
				end)
				table.insert(ring, { model = model, root = r, phase = phase, y = y })
			end
			task.wait()
		end
		-- the hero, held still for the stills
		local hero =
			wildSized(HERO.Kind, HERO.Size, HERO.Variant, CFrame.lookAt(HERO.At, HERO.At + Vector3.new(1, 0, 0)))
		if hero then
			hero.Name = "Hero"
			hero.PrimaryPart.Anchored = true
			rider(hero, HERO.Aura, "HeroRider")
			hero.Parent = root
		end
		root.Parent = workspace
		folder = root
		if beat then
			beat:Disconnect()
		end
		local acc = 0
		beat = RunService.Heartbeat:Connect(function(dt)
			acc += dt
			if acc < 0.1 then
				return
			end
			acc = 0
			local t = workspace:GetServerTimeNow()
			for _, f in ring do
				if f.model.Parent then
					local angle = f.phase + t * RING_SPEED / RING_RADIUS
					local want = RING_CENTRE
						+ Vector3.new(math.cos(angle) * RING_RADIUS, f.y, math.sin(angle) * RING_RADIUS)
					local way = Vector3.new(-math.sin(angle), 0, math.cos(angle))
					local swim = f.root:FindFirstChild("Swim")
					local turn = f.root:FindFirstChild("Turn")
					if swim then
						swim.VectorVelocity = way * RING_SPEED + (want - f.root.Position) * 2
					end
					if turn then
						turn.CFrame = CFrame.lookAt(Vector3.zero, way)
					end
				end
			end
		end)
		return n, #ring
	end

	local function clear()
		if beat then
			beat:Disconnect()
			beat = nil
		end
		table.clear(ring)
		if folder then
			folder:Destroy()
			folder = nil
		end
		local old = workspace:FindFirstChild(FOLDER)
		if old then
			old:Destroy()
		end
	end

	local parts = {}
	net.OnServerEvent:Connect(function(_player, what, a, b)
		if what == "window" then
			workspace:SetAttribute("PerfBenchWindow", a)
		elseif what == "chunk" then
			parts[a] = parts[a] or {}
			table.insert(parts[a], b)
		elseif what == "done" then
			result.Value = table.concat(parts[a] or {})
			parts[a] = nil
			result:SetAttribute("Done", a)
		end
	end)

	workspace:GetAttributeChangedSignal("PerfBenchCmd"):Connect(function()
		local ok, cmd = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("PerfBenchCmd") or "")
		if not ok or type(cmd) ~= "table" then
			return
		end
		-- (perf round 3) in a place that streams a camera far from the player sees only what streamed in round the
		-- player: "focus" (x, y, z) streams round that point instead (Player.ReplicationFocus on a still part there),
		-- until a release. Done the same in a place that doesn't stream, so the two are shot the same way.
		if type(cmd.focus) == "table" then
			local at = Vector3.new(cmd.focus[1], cmd.focus[2], cmd.focus[3])
			local spot = workspace:FindFirstChild("ZZPerfFocus")
			if not spot then
				spot = Instance.new("Part")
				spot.Name = "ZZPerfFocus"
				spot.Anchored = true
				spot.CanCollide = false
				spot.CanQuery = false
				spot.CanTouch = false
				spot.Transparency = 1
				spot.Size = Vector3.one
				spot.Parent = workspace
			end
			spot.Position = at
			for _, player in game:GetService("Players"):GetPlayers() do
				player.ReplicationFocus = spot
				if workspace.StreamingEnabled then
					task.spawn(pcall, player.RequestStreamAroundAsync, player, at, 10)
				end
			end
		elseif cmd.kind == "release" then
			local spot = workspace:FindFirstChild("ZZPerfFocus")
			for _, player in game:GetService("Players"):GetPlayers() do
				player.ReplicationFocus = nil
			end
			if spot then
				spot:Destroy()
			end
		end
		if cmd.kind == "build" then
			local tankN, ringN = build()
			result.Value = HttpService:JSONEncode({ tankFish = tankN, ring = ringN })
			result:SetAttribute("Done", cmd.id)
		elseif cmd.kind == "clear" then
			clear()
			result.Value = "{}"
			result:SetAttribute("Done", cmd.id)
		end
		-- everything else is the client's
	end)
	workspace:SetAttribute("PerfBenchServer", true)
end

---------------------------------------------------------------------------------------------------------- client
local function client()
	local Lighting = game:GetService("Lighting")
	local net = ReplicatedStorage:WaitForChild(NET)
	local camera = workspace.CurrentCamera
	local wanted: CFrame? = nil

	-- the camera is held where the bench wants it after every other camera script has run
	RunService:BindToRenderStep("ZZPerfBenchCam", Enum.RenderPriority.Last.Value + 1, function()
		if wanted then
			camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = wanted
		end
	end)

	local frames: { number } = {}
	local sampling = false
	RunService.RenderStepped:Connect(function(dt)
		if sampling then
			table.insert(frames, dt)
		end
	end)
	local function window(label: string)
		net:FireServer("window", label)
	end

	local TAGS = Enum.DeveloperMemoryTag:GetEnumItems()
	local function memory(): { [string]: number }
		local m = { Total = Stats:GetTotalMemoryUsageMb() }
		for _, tag in TAGS do
			local ok, v = pcall(Stats.GetMemoryUsageMbForTag, Stats, tag)
			if ok then
				m[tag.Name] = math.floor(v * 10 + 0.5) / 10
			end
		end
		return m
	end

	local perf = Stats:FindFirstChild("PerformanceStats")
	local breakdown = Stats:FindFirstChild("RenderBreakdown")
	local function engineNow(row)
		-- the engine's own frame numbers, if a game script may read them (checked: see the census "engineReadable")
		pcall(function()
			row.cpuMs = perf.CPU:GetValue()
			row.gpuMs = perf.GPU:GetValue()
		end)
		pcall(function()
			local d, t = 0, 0
			for _, item in breakdown:GetChildren() do
				local tris, draws = item:GetValueString():match("(%d+) tris, (%d+) draws")
				if tris then
					d += tonumber(draws)
					t += tonumber(tris)
					row["draws_" .. item.Name] = tonumber(draws)
					row["tris_" .. item.Name] = tonumber(tris)
				end
			end
			row.draws = d
			row.tris = t
		end)
		return row
	end

	local function statsNow()
		return engineNow({
			instances = Stats.InstanceCount,
			primitives = Stats.PrimitivesCount,
			moving = Stats.MovingPrimitivesCount,
			contacts = Stats.ContactsCount,
			heartbeatMs = Stats.HeartbeatTimeMs,
			physicsMs = Stats.PhysicsStepTimeMs,
			recvKbps = Stats.DataReceiveKbps,
		})
	end

	local function summarise(list: { number })
		local n = #list
		if n == 0 then
			return { frames = 0 }
		end
		local sum = 0
		for _, d in list do
			sum += d
		end
		local sorted = table.clone(list)
		table.sort(sorted, function(a, b)
			return a > b
		end)
		local worst = math.max(1, math.floor(n * 0.01))
		local wsum = 0
		for i = 1, worst do
			wsum += sorted[i]
		end
		local function pct(p)
			return sorted[math.clamp(math.floor(n * (1 - p)) + 1, 1, n)] * 1000
		end
		return {
			frames = n,
			seconds = sum,
			fps = n / sum,
			frameMs = sum / n * 1000,
			low1Fps = worst / wsum,
			p50Ms = pct(0.5),
			p95Ms = pct(0.95),
			p99Ms = pct(0.99),
			maxMs = sorted[1] * 1000,
		}
	end

	-- one measured window: settle, then sample; `moving(u)` moves the camera along a path (u 0 to 1 over the sample)
	-- the tank fish's own counts (Config.Perf, TankRideController.perfCounts; absent before the perf fixes)
	local function tankCounts(): { [string]: number }
		local ok, got = pcall(function()
			local scripts = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
			return require(scripts.Client.Controllers.TankRideController).perfCounts()
		end)
		local out = {}
		if ok and type(got) == "table" then
			for k, v in got do
				out[k] = v
			end
		end
		return out
	end

	local function measure(label: string, at: CFrame?, settle: number, sample: number, moving: ((number) -> CFrame)?)
		-- (counted from before the camera's cut to this stop, so a fish drawn stale by the cut is counted too)
		local tank0 = tankCounts()
		if at then
			wanted = at
		end
		window("")
		task.wait(settle)
		table.clear(frames)
		local mem0 = memory()
		window(label)
		sampling = true
		local t0 = os.clock()
		local unix0 = DateTime.now().UnixTimestampMillis
		local drift = 0
		local stats = {}
		local nextStat = 0
		while os.clock() - t0 < sample do
			local u = (os.clock() - t0) / sample
			if moving then
				wanted = moving(u)
			end
			if os.clock() - t0 >= nextStat then
				nextStat += 1
				table.insert(stats, statsNow())
				if wanted then
					drift = math.max(drift, (workspace.CurrentCamera.CFrame.Position - wanted.Position).Magnitude)
				end
			end
			RunService.RenderStepped:Wait()
		end
		sampling = false
		local unix1 = DateTime.now().UnixTimestampMillis
		window("")
		local s = summarise(frames)
		s.label = label
		s.t0 = unix0
		s.t1 = unix1
		s.memory = memory()
		s.memoryStart = mem0
		s.cameraDrift = drift
		local tank1 = tankCounts()
		s.tank = {}
		for k, v in tank1 do
			s.tank[k] = v - (tank0[k] or 0)
		end
		-- the per-second engine numbers, averaged
		local avg = {}
		for _, row in stats do
			for k, v in row do
				avg[k] = (avg[k] or 0) + v / #stats
			end
		end
		s.engine = avg
		return s
	end

	-- the on/off switches for attribution; each off() returns its undo
	local function lane()
		return workspace:FindFirstChild("ClaudeBlockout") and workspace.ClaudeBlockout:FindFirstChild("Lane")
	end
	local function each(root: Instance?, test, fn)
		if not root then
			return
		end
		for _, d in root:GetDescendants() do
			if test(d) then
				fn(d)
			end
		end
	end
	local function holdOff(class: string, prop: string, value)
		-- sets prop on every instance of class, on new ones as they come, and again if the game sets it back; undoes
		-- after. One scan only: rescanning the whole workspace (260k instances) costs a hitch of its own.
		local was = {}
		local links = {}
		local function hold(d: Instance)
			if d:IsA(class) and was[d] == nil then
				was[d] = d[prop]
				d[prop] = value
				if class == "ParticleEmitter" then
					d:Clear()
				end
				table.insert(
					links,
					d:GetPropertyChangedSignal(prop):Connect(function()
						if d[prop] ~= value then
							d[prop] = value
						end
					end)
				)
			end
		end
		for _, d in workspace:GetDescendants() do
			hold(d)
		end
		table.insert(links, workspace.DescendantAdded:Connect(hold))
		return function()
			for _, l in links do
				l:Disconnect()
			end
			for d, v in was do
				if d.Parent then
					d[prop] = v
				end
			end
		end
	end
	local function reparent(inst: Instance?)
		if not inst then
			return function() end
		end
		local parent = inst.Parent
		inst.Parent = nil
		return function()
			inst.Parent = parent
		end
	end
	local TOGGLES = {
		tankFish = function()
			local f = workspace:FindFirstChild(FOLDER)
			return reparent(f and f:FindFirstChild("Tanks"))
		end,
		ringFish = function()
			local f = workspace:FindFirstChild(FOLDER)
			local undoRing = reparent(f and f:FindFirstChild("Ring"))
			local undoHero = reparent(f and f:FindFirstChild("Hero"))
			return function()
				undoRing()
				undoHero()
			end
		end,
		auras = function()
			local was = {}
			for _, m in CollectionService:GetTagged("AuraRig") do
				was[m] = m:GetAttribute("Aura")
				m:SetAttribute("Aura", 0)
			end
			return function()
				for m, v in was do
					m:SetAttribute("Aura", v)
				end
			end
		end,
		emitters = function()
			return holdOff("ParticleEmitter", "Enabled", false)
		end,
		trails = function()
			return holdOff("Trail", "Enabled", false)
		end,
		beams = function()
			return holdOff("Beam", "Enabled", false)
		end,
		fishShadows = function()
			local was = {}
			local f = workspace:FindFirstChild(FOLDER)
			each(f, function(d)
				return d:IsA("BasePart") and d.CastShadow
			end, function(d)
				was[d] = true
				d.CastShadow = false
			end)
			return function()
				for d in was do
					d.CastShadow = true
				end
			end
		end,
		globalShadows = function()
			local was = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
			return function()
				Lighting.GlobalShadows = was
			end
		end,
		bloom = function()
			local was = {}
			for _, e in Lighting:GetChildren() do
				if e:IsA("PostEffect") and e.Enabled then
					was[e] = true
					e.Enabled = false
				end
			end
			return function()
				for e in was do
					e.Enabled = true
				end
			end
		end,
		textures = function()
			local was = {}
			local n = 0
			for _, d in workspace:GetDescendants() do
				if d:IsA("Texture") then
					was[d] = d.Transparency
					d.Transparency = 1
					n += 1
					if n % 5000 == 0 then
						task.wait()
					end
				end
			end
			return function()
				for d, v in was do
					d.Transparency = v
				end
			end
		end,
		glowHidden = function()
			local was = {}
			each(lane(), function(d)
				return d:IsA("BasePart") and d.Name == "Glow"
			end, function(d)
				was[d] = d.LocalTransparencyModifier
				d.LocalTransparencyModifier = 1
			end)
			return function()
				for d, v in was do
					d.LocalTransparencyModifier = v
				end
			end
		end,
		glowPlastic = function()
			local was = {}
			each(lane(), function(d)
				return d:IsA("BasePart") and d.Name == "Glow" and d.Material == Enum.Material.Neon
			end, function(d)
				was[d] = true
				d.Material = Enum.Material.SmoothPlastic
			end)
			return function()
				for d in was do
					d.Material = Enum.Material.Neon
				end
			end
		end,
		lane = function()
			return reparent(lane())
		end,
	}

	-- "cfg:Section.Key=value" (several joined by ";"): sets numbers in the client's own Config (the game reads it live)
	-- for the window and puts them back after. Used to split a cost (cfg:TankRide.Swim=0) and to switch the
	-- Config.Perf fixes off one at a time (cfg:Perf.TankCull=0).
	local function cfgToggle(name: string)
		if name:sub(1, 4) ~= "cfg:" then
			return nil
		end
		return function()
			local Config = require(ReplicatedStorage.Shared.Config)
			local undo = {}
			for part in name:sub(5):gmatch("[^;]+") do
				local section, key, value = part:match("^(%w+)%.(%w+)=(.+)$")
				local t = section and Config[section]
				if type(t) == "table" then
					table.insert(undo, { t, key, t[key] })
					t[key] = tonumber(value) or value
				end
			end
			return function()
				for _, u in undo do
					u[1][u[2]] = u[3]
				end
			end
		end
	end

	local function census()
		local c = {
			instances = 0,
			parts = 0,
			emitters = 0,
			emittersOn = 0,
			rate = 0,
			trailsOn = 0,
			beamsOn = 0,
			lightsOn = 0,
			neon = 0,
			transparent = 0,
			highlights = 0,
			auraFx = 0,
			benchParts = 0,
		}
		for _, d in workspace:GetDescendants() do
			c.instances += 1
			if d:IsA("BasePart") then
				c.parts += 1
				if d.Material == Enum.Material.Neon and d.Transparency < 1 then
					c.neon += 1
				end
				if d.Transparency > 0 and d.Transparency < 1 then
					c.transparent += 1
				end
			elseif d:IsA("ParticleEmitter") then
				c.emitters += 1
				if d.Enabled then
					c.emittersOn += 1
					c.rate += d.Rate
				end
			elseif d:IsA("Trail") and d.Enabled then
				c.trailsOn += 1
			elseif d:IsA("Beam") and d.Enabled then
				c.beamsOn += 1
			elseif d:IsA("Light") and d.Enabled then
				c.lightsOn += 1
			elseif d:IsA("Highlight") then
				c.highlights += 1
			end
		end
		local fx = workspace:FindFirstChild("AuraFx")
		c.auraFx = fx and #fx:GetDescendants() or 0
		local f = workspace:FindFirstChild(FOLDER)
		if f then
			for _, d in f:GetDescendants() do
				if d:IsA("BasePart") then
					c.benchParts += 1
				end
			end
		end
		c.tankFish = #CollectionService:GetTagged("TankFish")
		c.fishTagged = #CollectionService:GetTagged("Fish")
		c.auraRigs = #CollectionService:GetTagged("AuraRig")
		c.quality = (
			pcall(function()
				return UserSettings().GameSettings.SavedQualityLevel.Name
			end) and UserSettings().GameSettings.SavedQualityLevel.Name
		) or "?"
		c.viewport = tostring(workspace.CurrentCamera.ViewportSize)
		c.engineReadable = engineNow({}).gpuMs ~= nil
		return c
	end

	local function reply(id, data)
		local s = HttpService:JSONEncode(data)
		for i = 1, #s, 30000 do
			net:FireServer("chunk", id, s:sub(i, i + 29999))
		end
		net:FireServer("done", id)
	end

	local busy = false
	local soloUndo: (() -> ())? = nil
	local holdCfgUndo: (() -> ())? = nil
	local frozenEmitters: { [ParticleEmitter]: number }? = nil
	local function run(cmd)
		local out = { id = cmd.id, kind = cmd.kind }
		if cmd.kind == "stops" then
			out.windows = {}
			for _, name in cmd.stops do
				local s
				local own = if type(cmd.at) == "table" then cmd.at[name] else nil -- a camera of its own: {eye xyz, target xyz}
				if own then
					local cf = CFrame.lookAt(Vector3.new(own[1], own[2], own[3]), Vector3.new(own[4], own[5], own[6]))
					s = measure(name, cf, cmd.settle or 5, cmd.sample or 30)
				elseif name == "orbit" then
					s = measure(name, orbitAt(0), cmd.settle or 5, cmd.sample or 30, orbitAt)
				else
					s = measure(name, STOPS[name], cmd.settle or 5, cmd.sample or 30)
				end
				table.insert(out.windows, s)
			end
		elseif cmd.kind == "toggles" then
			out.windows = {}
			local own = cmd.at
			wanted = if type(own) == "table" -- (a camera of its own: {eye xyz, target xyz})
				then CFrame.lookAt(Vector3.new(own[1], own[2], own[3]), Vector3.new(own[4], own[5], own[6]))
				else STOPS[own]
			task.wait(cmd.settle or 5)
			for _, name in cmd.list do
				local toggle = TOGGLES[name] or cfgToggle(name)
				if toggle then
					local on = measure(name .. ":on", nil, cmd.settle or 3, cmd.sample or 12)
					local undo = toggle()
					local off = measure(name .. ":off", nil, cmd.settle or 3, cmd.sample or 12)
					undo()
					table.insert(out.windows, on)
					table.insert(out.windows, off)
				end
			end
		elseif cmd.kind == "hold" then
			wanted = if cmd.cf
				then CFrame.lookAt(
					Vector3.new(cmd.cf[1], cmd.cf[2], cmd.cf[3]),
					Vector3.new(cmd.cf[4], cmd.cf[5], cmd.cf[6])
				)
				elseif cmd.at == "orbit" then orbitAt(0)
				else STOPS[cmd.at]
			if soloUndo then
				soloUndo()
				soloUndo = nil
			end
			if holdCfgUndo then
				holdCfgUndo()
				holdCfgUndo = nil
			end
			-- the A/B stills (bench.py ab): the tank clock held (Lib.TankLap's Studio "TankClock") at one time for both
			-- shots, every particle paused, the ring and the hero hidden (they move on the server's clock); and the
			-- Config switches given ("cfg:Perf.TankCull=0;..."), so the same frozen scene is shot with a fix off and on
			if cmd.freeze then
				if workspace:GetAttribute("TankClock") == nil then
					workspace:SetAttribute("TankClock", workspace:GetServerTimeNow())
				end
				if not frozenEmitters then
					frozenEmitters = {}
					for _, d in workspace:GetDescendants() do
						if d:IsA("ParticleEmitter") then
							frozenEmitters[d] = d.TimeScale
							d.TimeScale = 0
						end
					end
				end
			end
			if cmd.cfg then
				local toggle = cfgToggle(cmd.cfg)
				holdCfgUndo = toggle and toggle()
			end
			if cmd.tanksOnly then
				local f = workspace:FindFirstChild(FOLDER)
				local undoRing = reparent(f and f:FindFirstChild("Ring"))
				local undoHero = reparent(f and f:FindFirstChild("Hero"))
				soloUndo = function()
					undoRing()
					undoHero()
				end
			end
			if cmd.solo then
				-- a still of the hero alone: the other bench fish hidden on this client until the next hold or release
				local f = workspace:FindFirstChild(FOLDER)
				local undoTanks = reparent(f and f:FindFirstChild("Tanks"))
				local undoRing = reparent(f and f:FindFirstChild("Ring"))
				soloUndo = function()
					undoTanks()
					undoRing()
				end
			end
			task.wait(cmd.settle or 8)
			out.census = census()
		elseif cmd.kind == "release" then
			if soloUndo then
				soloUndo()
				soloUndo = nil
			end
			if holdCfgUndo then
				holdCfgUndo()
				holdCfgUndo = nil
			end
			workspace:SetAttribute("TankClock", nil)
			if frozenEmitters then
				for e, v in frozenEmitters do
					if e.Parent then
						e.TimeScale = v
					end
				end
				frozenEmitters = nil
			end
			wanted = nil
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
		elseif cmd.kind == "census" then
			out.census = census()
		elseif cmd.kind == "profiler" then
			-- can a game script reach the script profiler? (recorded, not relied on)
			local sps = game:GetService("ScriptProfilerService")
			out.clientStart = { pcall(function()
				sps:ClientStart()
			end) }
			task.wait(1)
			out.clientStop = { pcall(function()
				sps:ClientStop()
			end) }
			out.clientStart[2] = tostring(out.clientStart[2])
			out.clientStop[2] = tostring(out.clientStop[2])
		else
			return
		end
		reply(cmd.id, out)
	end

	workspace:GetAttributeChangedSignal("PerfBenchCmd"):Connect(function()
		local ok, cmd = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("PerfBenchCmd") or "")
		if not ok or type(cmd) ~= "table" or cmd.kind == "build" or cmd.kind == "clear" or busy then
			return
		end
		busy = true
		local fine, err = pcall(run, cmd)
		busy = false
		if not fine then
			reply(cmd.id, { id = cmd.id, error = tostring(err) })
		end
	end)
end

if RunService:IsServer() then
	server()
else
	client()
end
