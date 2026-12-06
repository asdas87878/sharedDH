--!nocheck
-- Perf round 2, section 5 (docs/perf/round2.md): the skinned tank fish prototype, on top of tools/perf/bench.luau's
-- heavy lobby. Local only: the meshes are rbxasset://ridefish_skin/... files in Studio's content folder
-- (tools/perf/round2/skin_meshes.py), nothing uploaded, and nothing here is in src/ or saved in the place.
-- skin_bench.py install puts this file in twice (with DATA, the bones and mesh boxes from skin_meshes.json, filled in):
--   ServerScriptService.ZZSkinBench (Script): on workspace "SkinBenchCmd" (JSON), answers in
--     ServerStorage.ZZSkinBenchResult (Value, "Done" = the command's id):
--       {kind="swap", to="skin"}   every bench tank fish swapped for its skinned twin: same kind, size, variant, lap
--                                   and place, the rigid model kept in ServerStorage.ZZSkinStash
--       {kind="swap", to="rigid"}  the skinned ones gone, the rigid ones back
--       {kind="solo", id=, variant=, size=, at={x,y,z,yaw}, which="rigid"|"skin"|"none"}  one fish held still at a spot
--         (anchored, its joints posed by the client), for the close stills; "none" takes it away
--       {kind="count"}             the parts, Motor6Ds, welds and bones of the tank fish (the census, both ways)
--   StarterPlayerScripts.ZZSkinBench (LocalScript): swims the skinned tank fish's bones the way TankRideController
--     swims a rig's Motor6Ds (the same keys, beat, jaw, reach and view cull, still while the tank clock is held); the
--     root joint (Rig_<first part>, a real Motor6D, Root -> Body) stays the controller's, lap fold and all.
--     workspace "SkinBenchPose" = K (1-based key index): every tank fish's and the solo fish's joints and bones held at
--     key K, rigid and skinned alike (the frozen A/B); nil lets them swim.
-- A skinned fish: Root (invisible, anchored in a tank) -Motor6D Rig_<first>-> Body (a skinned MeshPart, SmoothPlastic,
-- vertex colours) holding a Bone a jointed part, named as the part, each at its pivot, parented as the rig's parts;
-- Glow (the same, Neon) welded to Body. 3 parts a fish against ~28.
local DATA = {} -- (filled in by skin_bench.py install)
local FOLDER_URI = "rbxasset://ridefish_skin/"

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

if not RunService:IsStudio() then
	return
end

local Config = require(ReplicatedStorage.Shared.Config)
local Creatures = require(ReplicatedStorage.Shared.Creatures)

local function server()
	local ServerStorage = game:GetService("ServerStorage")
	local AssetService = game:GetService("AssetService")
	local Variants = require(ReplicatedStorage.Shared.Variants)
	local FishModel = require(game:GetService("ServerScriptService").Server.Lib.FishModel)

	local result = ServerStorage:FindFirstChild("ZZSkinBenchResult") or Instance.new("StringValue")
	result.Name = "ZZSkinBenchResult"
	result.Parent = ServerStorage

	-- the client's probe (once a second: fish set up, bones set, the largest bone turn seen), so a runner job on the
	-- server can tell the bones really swim
	local net = ReplicatedStorage:FindFirstChild("ZZSkinBenchNet") or Instance.new("RemoteEvent")
	net.Name = "ZZSkinBenchNet"
	net.Parent = ReplicatedStorage
	net.OnServerEvent:Connect(function(_, json)
		result:SetAttribute("Client", json)
	end)

	local meshCache = {}
	local function meshPart(id: string, name: string, variant: string): MeshPart
		local suffix = if variant == "Gold" then ".gold" elseif variant == "Rainbow" then ".rainbow" else ""
		local uri = FOLDER_URI .. id .. "/" .. name .. suffix .. ".mesh"
		local made = meshCache[uri]
		if not made then
			made = AssetService:CreateMeshPartAsync(Content.fromUri(uri), {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
			meshCache[uri] = made
		end
		return made:Clone()
	end

	local function setPart(p: BasePart)
		p.Anchored = false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.Color = Color3.new(1, 1, 1)
	end

	-- The skinned twin of a creature, in the creature's own studs (scaled after), its Root at the middle of its box
	-- (as FishModel.fromRig puts it)
	local function buildSkinned(id: string, variant: string): Model
		local d = DATA[id]
		assert(d, "no skinned data for " .. id)
		local kind = Config.FishById[id]
		local model = Instance.new("Model")
		model.Name = kind and kind.Name or id
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, m in d.meshes do
			local c, s = Vector3.new(unpack(m.centre)), Vector3.new(unpack(m.size))
			lo = lo:Min(c - s / 2)
			hi = hi:Max(c + s / 2)
		end
		local centre = (lo + hi) / 2
		local root = Instance.new("Part")
		root.Name = "Root"
		root.Size = Vector3.one
		root.CFrame = CFrame.new(centre)
		root.Transparency = 1
		root.Anchored = false
		root.CanCollide = false
		root.CanTouch = false
		root.CanQuery = false
		root.CastShadow = false
		root.Parent = model
		model.PrimaryPart = root
		local center = Instance.new("Attachment")
		center.Name = "Center"
		center.Parent = root

		local body = meshPart(id, "Body", variant)
		body.Name = "Body"
		setPart(body)
		body.Material = Enum.Material.SmoothPlastic
		local bc = Vector3.new(unpack(d.meshes.Body.centre))
		body.CFrame = CFrame.new(bc)
		body:SetAttribute("Baked", if variant == "" then nil else true)
		body.Parent = model

		-- the bones, each at its pivot, parented as the rig's parts
		local bones = {}
		for i, b in d.bones do
			local bone = Instance.new("Bone")
			bone.Name = b.name
			bones[i] = bone
		end
		for i, b in d.bones do
			local pivot = Vector3.new(unpack(b.pivot))
			if b.parent == nil then
				bones[i].CFrame = CFrame.new(pivot - bc)
				bones[i].Parent = body
			else
				local pp = Vector3.new(unpack(d.bones[b.parent + 1].pivot))
				bones[i].CFrame = CFrame.new(pivot - pp)
			end
		end
		for i, b in d.bones do
			if b.parent ~= nil then
				bones[i].Parent = bones[b.parent + 1]
			end
		end

		-- the one joint off the Root: the first part's (the controller's lap fold and its swim key go through it)
		local first = d.bones[1]
		local fp = CFrame.new(Vector3.new(unpack(first.pivot)))
		local m6 = Instance.new("Motor6D")
		m6.Name = "Rig_" .. first.name
		m6.Part0 = root
		m6.Part1 = body
		m6.C0 = root.CFrame:Inverse() * fp
		m6.C1 = body.CFrame:Inverse() * fp
		m6.Parent = root

		if d.meshes.Glow then
			local glow = meshPart(id, "Glow", variant)
			glow.Name = "Glow"
			setPart(glow)
			glow.Material = Enum.Material.Neon
			glow.CFrame = CFrame.new(Vector3.new(unpack(d.meshes.Glow.centre)))
			glow:SetAttribute("Baked", if variant == "" then nil else true)
			glow.Parent = model
			local w = Instance.new("WeldConstraint")
			w.Part0 = body
			w.Part1 = glow
			w.Parent = glow
		end
		model:SetAttribute("FishType", id)
		model:SetAttribute("Rig", id)
		model:SetAttribute("Skinned", true)
		model:SetAttribute("SkinLength", hi.Z - lo.Z)
		return model
	end

	local function tanks(): Instance?
		local f = workspace:FindFirstChild("ZZPerfBench")
		return f and f:FindFirstChild("Tanks")
	end

	local function stash(): Folder
		local s = ServerStorage:FindFirstChild("ZZSkinStash")
		if not s then
			s = Instance.new("Folder")
			s.Name = "ZZSkinStash"
			s.Parent = ServerStorage
		end
		return s
	end

	local function swapToSkin(): number
		local t = tanks()
		assert(t, "no bench tanks: bench.py cmd '{\"kind\":\"build\"}' first")
		local n = 0
		for _, rigid in t:GetChildren() do
			if not rigid:IsA("Model") or rigid:GetAttribute("Skinned") or not rigid.PrimaryPart then
				continue
			end
			local id = rigid:GetAttribute("Rig") or rigid:GetAttribute("FishType")
			local variant = rigid:GetAttribute("Variant") or ""
			local skin = buildSkinned(id, variant)
			-- dressed as the server dresses the rigid one (its baked meshes take only the sheen; sparkles)
			Variants.apply(skin, variant)
			-- the same length as the rigid fish: its box along the body
			local _, size = rigid:GetBoundingBox()
			local rootCf = rigid.PrimaryPart.CFrame
			local rigidLen = rigid:GetAttribute("ShownLength")
			if not rigidLen then
				-- (the rigid model's own length at rest: its scale against its kind, as the bench scaled it)
				local kind = Config.FishById[id]
				local own = kind.Size.Z * Config.sizeScale(rigid:GetAttribute("SizeTier"), kind)
				local a = Config.Aquarium
				rigidLen = math.clamp(own * a.ShowShare, a.ShowLeast, a.ShowMost)
			end
			skin:ScaleTo(rigidLen / skin:GetAttribute("SkinLength"))
			for k, v in rigid:GetAttributes() do
				skin:SetAttribute(k, v)
			end
			skin:SetAttribute("Skinned", true)
			skin.PrimaryPart.Anchored = true
			skin:PivotTo(rootCf)
			CollectionService:AddTag(skin, "TankFish")
			rigid:SetAttribute("SkinTwinOf", nil)
			rigid.Parent = stash()
			skin.Parent = t
			n += 1
			if n % 8 == 0 then
				task.wait()
			end
			local _ = size
		end
		return n
	end

	local function swapToRigid(): number
		local t = tanks()
		local n = 0
		if t then
			for _, m in t:GetChildren() do
				if m:GetAttribute("Skinned") then
					m:Destroy()
				end
			end
			for _, rigid in stash():GetChildren() do
				rigid.Parent = t
				n += 1
			end
		end
		return n
	end

	local solo: Model? = nil
	local function makeSolo(cmd): string
		if solo then
			solo:Destroy()
			solo = nil
		end
		if cmd.which == "none" then
			return "none"
		end
		local kind = Config.FishById[cmd.id]
		local variant = cmd.variant or ""
		local model
		if cmd.which == "skin" then
			model = buildSkinned(cmd.id, variant)
			Variants.apply(model, variant)
		else
			model = FishModel.build(kind)
			CollectionService:RemoveTag(model, FishModel.Tag)
			Variants.apply(model, variant)
		end
		local own = kind.Size.Z * Config.sizeScale(cmd.size or "Big", kind)
		local a = Config.Aquarium
		local shown = math.clamp(own * a.ShowShare, a.ShowLeast, a.ShowMost)
		if cmd.which == "skin" then
			model:ScaleTo(shown / model:GetAttribute("SkinLength"))
		else
			model:ScaleTo(model:GetScale() * shown / math.max(kind.Size.Z, 0.1))
		end
		for _, d in model.PrimaryPart:GetChildren() do
			if d:IsA("Constraint") or d:IsA("Trail") then
				d:Destroy()
			end
		end
		model.PrimaryPart.Anchored = true
		local at = cmd.at
		model:PivotTo(CFrame.new(at[1], at[2], at[3]) * CFrame.Angles(0, math.rad(at[4] or 0), 0))
		model:SetAttribute("SkinSolo", true)
		model:SetAttribute("Variant", variant)
		model.Name = "ZZSkinSolo"
		model.Parent = workspace
		solo = model
		local _, size = model:GetBoundingBox()
		return string.format("%s %s %.1f long", cmd.which, cmd.id, size.Z)
	end

	local function count()
		local out = { fish = 0, skinned = 0, parts = 0, motors = 0, welds = 0, bones = 0 }
		local t = tanks()
		for _, m in (t and t:GetChildren() or {}) do
			if m:IsA("Model") then
				out.fish += 1
				if m:GetAttribute("Skinned") then
					out.skinned += 1
				end
				for _, d in m:GetDescendants() do
					if d:IsA("BasePart") then
						out.parts += 1
					elseif d:IsA("Motor6D") then
						out.motors += 1
					elseif d:IsA("WeldConstraint") or d:IsA("Weld") then
						out.welds += 1
					elseif d:IsA("Bone") then
						out.bones += 1
					end
				end
			end
		end
		return out
	end

	workspace:GetAttributeChangedSignal("SkinBenchCmd"):Connect(function()
		local ok, cmd = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("SkinBenchCmd") or "")
		if not ok or type(cmd) ~= "table" then
			return
		end
		local done, answer = pcall(function()
			if cmd.kind == "swap" then
				local n = if cmd.to == "skin" then swapToSkin() else swapToRigid()
				task.wait(1)
				return { swapped = n, census = count() }
			elseif cmd.kind == "solo" then
				return { solo = makeSolo(cmd) }
			elseif cmd.kind == "probe" then
				return { client = result:GetAttribute("Client") }
			elseif cmd.kind == "count" then
				return { census = count() }
			end
			return { error = "unknown command" }
		end)
		result.Value = HttpService:JSONEncode(if done then answer else { error = tostring(answer) })
		result:SetAttribute("Done", cmd.id)
	end)
	workspace:SetAttribute("SkinBenchServer", true)
end

------------------------------------------------------------------------------------------------------------------------
-- the client: the bones' swim

local function client()
	local Client = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
	local Ease = require(ReplicatedStorage.Shared.Ease)
	local RideStyles = require(ReplicatedStorage.Shared.RideStyles)
	local TankLap = require(Client.Lib.TankLap)
	local ViewCull = require(Client.Lib.ViewCull)
	local TAU = math.pi * 2

	type Fish = {
		bones: { { bone: Bone, frames: { CFrame }, jaw: boolean } },
		lap: any,
		phase: number,
		seed: number,
		beat: number,
		cadence: number,
		rate: number,
		speed: number,
		was: Vector3,
		at: number,
	}
	local fish: { [Model]: Fish } = {}
	local view = ViewCull.new()
	local counts = { frames = 0, turned = 0, bonesSet = 0, fish = 0, maxTurnDeg = 0 }
	local net = ReplicatedStorage:WaitForChild("ZZSkinBenchNet", 30)
	local lastSent = 0

	local function setUp(model: Model, now: number): Fish?
		local id = model:GetAttribute("Rig")
		local keys = Creatures.swim(id)
		local rig = Creatures.get(id)
		local body = model:FindFirstChild("Body")
		if not keys or not rig or not body then
			return nil
		end
		local first = rig.Parts[1][1]
		local list = {}
		for part, frames in keys do
			if part ~= first then
				local bone = body:FindFirstChild(part, true)
				if not bone then
					return nil -- (still arriving)
				end
				table.insert(list, { bone = bone, frames = frames, jaw = string.find(part, "Jaw") ~= nil })
			end
		end
		local kind = Config.FishById[tostring(model:GetAttribute("FishType"))]
		local length = if kind then kind.Size.Z * Config.sizeScale(Config.sizeTierOf(model), kind) else 14
		local style = RideStyles.of(id)
		local place = TankLap.placeOf(model)
		return {
			bones = list,
			lap = TankLap.of(model),
			phase = math.random() * 10,
			seed = math.random() * 100,
			beat = math.clamp(14 / math.max(length, 1), 0.4, 1.1),
			cadence = if style then Ease.lerp(1, style.Cadence, math.clamp(Config.Animation.Cadence, 0, 1)) else 1,
			rate = 0,
			speed = 0,
			was = if place then place.Position else Vector3.zero,
			at = now,
		}
	end

	-- the frozen A/B: every joint and bone of the tank fish and the solo fish at key K (the root joint through the
	-- controller's fold record, which it keeps putting on top of the lap)
	local function pose(k: number)
		local models = CollectionService:GetTagged("TankFish")
		local solo = workspace:FindFirstChild("ZZSkinSolo")
		if solo then
			table.insert(models, solo)
		end
		for _, model in models do
			local id = model:GetAttribute("Rig")
			local keys = id and Creatures.swim(id)
			if not keys then
				continue
			end
			local fold = TankLap.folds[model]
			local body = model:FindFirstChild("Body")
			-- (the variants' sparkles are random: off for the A/B, both ways; where they sit is noted apart)
			for _, d in model:GetDescendants() do
				if d:IsA("ParticleEmitter") and d.Enabled then
					d.Enabled = false
					d:Clear()
				end
			end
			for part, frames in keys do
				local turn = frames[((k - 1) % #frames) + 1]
				local motor = model:FindFirstChild("Rig_" .. part, true)
				if motor and motor:IsA("Motor6D") then
					if fold and fold.motor == motor then
						fold.key = turn
						motor.Transform = if fold.on then fold.offset * turn else turn
					else
						motor.Transform = turn
					end
				elseif body then
					local bone = body:FindFirstChild(part, true)
					if bone and bone:IsA("Bone") then
						bone.Transform = turn
					end
				end
			end
		end
	end

	RunService.PreSimulation:Connect(function()
		local k = workspace:GetAttribute("SkinBenchPose")
		if type(k) == "number" then
			pose(k)
			return
		end
		if Config.TankRide.Swim == 0 then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local now = os.clock()
		local _, held = TankLap.now()
		local eye = camera.CFrame.Position
		local look = camera.CFrame.LookVector
		local cull = Config.Perf.TankCull ~= 0
		local far = Config.Aquarium.SeeFrom
		local a = Config.Animation
		if cull then
			ViewCull.take(view, camera, Config.Perf.CullMargin)
		end
		counts.frames += 1
		if net and now - lastSent > 1 then
			lastSent = now
			local n = 0
			for _ in fish do
				n += 1
			end
			counts.fish = n
			net:FireServer(HttpService:JSONEncode(counts))
			counts.maxTurnDeg = 0
		end
		for model, s in fish do
			if not model.Parent then
				fish[model] = nil
			end
		end
		for _, model in CollectionService:GetTagged("TankFish") do
			if not model:GetAttribute("Skinned") then
				continue
			end
			local s = fish[model]
			if not s then
				s = setUp(model, now)
				if not s then
					continue
				end
				fish[model] = s
			end
			-- (the controller's rules: too far, or out of view, not moved)
			local place = TankLap.placeOf(model)
			if not place then
				continue
			end
			local offset = place.Position - eye
			if offset.Magnitude > far then
				continue
			end
			s.lap = s.lap or TankLap.of(model)
			if cull and s.lap then
				if not ViewCull.sees(view, s.lap.centre, s.lap.radius) then
					continue
				end
			elseif offset:Dot(look) < -20 then
				continue
			end
			counts.turned += 1
			local gap = now - s.at
			s.at = now
			local dt = math.min(gap, 0.1)
			if dt <= 0 or held then
				continue
			end
			local speed = if gap > 0.3 then s.speed else math.min((place.Position - s.was).Magnitude / dt, 200)
			s.was = place.Position
			s.speed = Ease.lerp(s.speed, speed, Ease.alpha(6, dt))
			local rate = (0.5 + s.speed * 0.03) * s.beat * a.Beat * s.cadence
			s.rate = if s.rate > 0 then Ease.lerp(s.rate, rate, Ease.alpha(4, dt)) else rate
			s.phase += dt * TAU * s.rate
			local u = (s.phase / TAU) % 1
			local jawOpen = if a.Jaw > 0 then 0.15 + 0.85 * math.max(0, math.sin(now * 0.8 + s.seed)) ^ 4 else 1
			for _, r in s.bones do
				local count = #r.frames
				local turn = r.frames[1]
				if count > 1 then
					local f = u * count
					local i = math.floor(f)
					turn = r.frames[i % count + 1]:Lerp(r.frames[(i + 1) % count + 1], f - i)
					if r.jaw and jawOpen < 0.97 then
						local axis, angle = turn:ToAxisAngle()
						turn = CFrame.fromAxisAngle(axis, angle * jawOpen)
					end
				end
				r.bone.Transform = turn
				counts.bonesSet += 1
				local _, angle = turn:ToAxisAngle()
				counts.maxTurnDeg = math.max(counts.maxTurnDeg, math.deg(math.abs(angle)))
			end
		end
	end)
end

if RunService:IsServer() then
	server()
else
	client()
end
