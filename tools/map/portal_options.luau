--!strict
-- The Underworld's end portal: three looks to pick from (NULLROOM p1, 2026-12-06). Note: docs/design/portal.md
--
-- Builds ONE option at the Underworld's neck in lap 0 (the place's own copy of the neck lap 2 ends at), in Studio's
-- Edit mode, under Workspace.PortalTest. It is a test: nothing here is meant to be saved or published, and
-- `OPTION = "CLEAR"` takes it all out again.
--   node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_options.luau OPTION='"A"'
--   A: a voxel whirlpool: strand rings spinning into a gold ring, beams spiralling in, swirl arms across the dam
--   B: a coral and bone arch (a skull at its top) round a spinning vortex disc
--   C: a kelp tunnel: strands swaying as they spiral back into a glowing ring, trails running down it
-- Every option closes the whole canyon at that point, from the floor and the terraces up to the cliff tops, measured
-- here by raycasts (the "dam"); the portal sits on the lane's floor. It moves only by tools/map/portal_animate.luau
-- (the same code would run in a client script in the game). Built-in looks only: Parts, the map's own square-stud
-- picture (tile3, already hosted), and the engine's own particle pictures (rbxasset://, shipped with Roblox).
local OPTION = "A"
-- The neck's line of flags, the middle of it (world, lap 0; generator (104.1, 21234.9) + the place's x 3000)
local LINE = Vector3.new(3104.1, -1959.8, 21234.9)
local HEAD = Vector3.new(-0.175, 0, 0.985) -- the lane's way on there (square to the flag line)
local OFF = 60 -- the portal stands this far past the flags, so the flags are its gate
local CELL = 24 -- the dam's columns, and its steps

local Workspace = game:GetService("Workspace")
local folder = Workspace:FindFirstChild("PortalTest")
if OPTION == "CLEAR" then
	if folder then
		folder:Destroy()
	end
	return "cleared"
end
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "PortalTest"
	folder.Parent = Workspace
end
assert(folder, "no PortalTest folder")
for _, c in folder:GetChildren() do
	if c.Name ~= "Look" then -- (the capture's own pieces stay)
		c:Destroy()
	end
end
local root = Instance.new("Model")
root.Name = "Portal" .. OPTION
local rng = Random.new(1206)

local TILE = "rbxassetid://80588427262742" -- tile3 (art/map/textures.json), the map's own picture
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local C = {
	core = Color3.fromRGB(5, 3, 12),
	gold = Color3.fromRGB(255, 186, 52),
	goldW = Color3.fromRGB(255, 238, 196),
	foam = Color3.fromRGB(214, 255, 250),
	teal = {
		Color3.fromRGB(12, 66, 92),
		Color3.fromRGB(18, 104, 128),
		Color3.fromRGB(36, 156, 170),
		Color3.fromRGB(96, 214, 220),
		Color3.fromRGB(176, 246, 240),
	},
	dam = Color3.fromRGB(48, 24, 132), -- a little lighter than the Underworld's wall faces (34, 9, 121)
	damDeep = Color3.fromRGB(22, 10, 64),
	bone = Color3.fromRGB(238, 228, 200),
	boneDeep = Color3.fromRGB(190, 176, 146),
	coral = {
		Color3.fromRGB(255, 104, 138),
		Color3.fromRGB(255, 148, 76),
		Color3.fromRGB(184, 86, 232),
		Color3.fromRGB(84, 220, 200),
	},
	kelp = {
		Color3.fromRGB(26, 112, 84),
		Color3.fromRGB(44, 162, 112),
		Color3.fromRGB(96, 214, 150),
	},
	kelpTip = Color3.fromRGB(150, 255, 214),
}

-- the portal's frame: R to the rider's right, up, F on into the portal
local F = Vector3.new(HEAD.X, 0, HEAD.Z).Unit
local R = F:Cross(Vector3.yAxis).Unit
local base = LINE + F * OFF

-- the ground across the canyon there (the walls, terraces and floor; not props, flags or barriers)
local lane = Workspace:FindFirstChild("ClaudeBlockout") and Workspace.ClaudeBlockout:FindFirstChild("Lane")
assert(lane, "no Workspace.ClaudeBlockout.Lane in this place")
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances =
	{ lane:FindFirstChild("Walls"), lane:FindFirstChild("Ground"), lane:FindFirstChild("Seabed") } :: { Instance }
local function groundAt(x: number): number?
	local from = base + R * x + Vector3.yAxis * 1200
	local hit = Workspace:Raycast(from, Vector3.yAxis * -2400, ray)
	return if hit then hit.Position.Y - base.Y else nil
end
-- walk out from the flag line's middle each way: to the cliff top, or to where the map ends
local ground: { [number]: number } = {}
local function walk(sign: number): (number, number)
	local top, rim = -math.huge, 0
	for i = 0, 1200 // CELL do
		local x = sign * i * CELL
		local g = groundAt(x)
		if not g then
			break
		end
		ground[x] = g
		if g > top + 4 then
			top, rim = g, x
		end
	end
	return top, rim
end
local topR, rimR = walk(1)
local topL, rimL = walk(-1)
-- the floor: the lowest stretch, and its middle is where the portal stands
local lo, hi, low = math.huge, -math.huge, math.huge
for _, g in ground do
	low = math.min(low, g)
end
for x, g in ground do
	if g < low + 12 then
		lo, hi = math.min(lo, x), math.max(hi, x)
	end
end
local floorY = groundAt((lo + hi) / 2) or 0
local PX = (lo + hi) / 2
local function topLine(x: number): number
	local t = (x - rimL) / math.max(1, rimR - rimL)
	return topL + (topR - topL) * math.clamp(t, 0, 1)
end

local CF0 = CFrame.fromMatrix(base, R, Vector3.yAxis, -F) -- LookVector = F
local function at(x: number, y: number, f: number): CFrame
	return CF0 * CFrame.new(x, y, -f)
end

local count = { parts = 0, moving = 0, lights = 0, rate = 0, beams = 0, trails = 0 }
local function blk(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	colour: Color3,
	material: Enum.Material?,
	tiled: boolean?
): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color = size, cf, colour
	p.Material = material or Enum.Material.SmoothPlastic
	if tiled then
		local t = Instance.new("Texture")
		t.Texture, t.Face, t.StudsPerTileU, t.StudsPerTileV = TILE, Enum.NormalId.Back, 16, 16
		t.Transparency = 0.35
		t.Parent = p
	end
	p.Parent = parent
	count.parts += 1
	return p
end
local function group(name: string, kind: string, pivot: CFrame, rate: number): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Pivot", pivot)
	m:SetAttribute("Rate", rate)
	m.Parent = root
	return m
end
-- a part in a moving group keeps where it sits against the group's pivot
local function hold(p: BasePart, pivot: CFrame)
	p:SetAttribute("Rel", pivot:ToObjectSpace(p.CFrame))
	count.moving += 1
end
local function light(parent: BasePart, colour: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = colour, range, brightness, false
	l.Parent = parent
	count.lights += 1
end
local function emitter(parent: BasePart, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK
	e.LightEmission = 1
	e.LockedToPart = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	count.rate += e.Rate
end
local function holder(name: string, cf: CFrame, size: Vector3): Part
	local p = blk(root, cf, size, C.core)
	p.Name, p.Transparency = name, 1
	count.parts -= 1 -- (an unseen holder for lights and emitters: not counted as a seen part)
	return p
end

-- THE DAM: the canyon closed from the ground to the cliff tops, in columns of CELL, with a round hole (in steps of CELL:
-- a voxel circle) where the portal is. `paint(x, y0, y1)` may split a column into several coloured blocks.
local function dam(
	name: string,
	f: number,
	deep: number,
	hole: { x: number, y: number, r: number }?,
	paint: ((Instance, number, number, number) -> ())?,
	cap: Color3?
)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = root
	local x0 = math.min(rimL, rimR)
	for x = x0, math.max(rimL, rimR), CELL do
		local g = ground[x]
		if g then
			local bottom, top = g - 14, topLine(x) + 6
			if top - bottom >= 8 then
				local spans = { { bottom, top } }
				if hole and math.abs(x - hole.x) < hole.r then
					local dx = math.abs(x - hole.x)
					local s = math.sqrt(hole.r * hole.r - dx * dx)
					s = math.ceil(s / CELL) * CELL
					spans = { { bottom, math.min(top, hole.y - s) }, { math.max(bottom, hole.y + s), top } }
				end
				-- a glowing cap along the dam's top, so the line where it closes the canyon reads against the water
				if cap and spans[#spans][2] - spans[#spans][1] >= 10 then
					blk(m, at(x, top - 4, f - 3), Vector3.new(CELL, 8, deep + 6), cap, Enum.Material.Neon)
				end
				for _, sp in spans do
					if sp[2] - sp[1] >= 4 then
						if paint then
							paint(m, x, sp[1], sp[2])
						else
							local h = sp[2] - sp[1]
							blk(
								m,
								at(x, sp[1] + h / 2, f + deep / 2),
								Vector3.new(CELL, h, deep),
								C.dam,
								Enum.Material.SmoothPlastic,
								true
							)
						end
					end
				end
			end
		end
	end
	return m
end
-- is (x, y) on the dam's face (so a block put there doesn't hang in the water or sink into the cliffs)?
local function onDam(x: number, y: number, margin: number): boolean
	local cx = math.floor(x / CELL + 0.5) * CELL
	local g = ground[cx]
	return g ~= nil and y > g + margin and y < topLine(x) - margin
end

-- a voxel disc of rows (one block a row), facing the rider
local function disc(
	parent: Instance,
	cx: number,
	cy: number,
	f: number,
	r: number,
	step: number,
	deep: number,
	colour: Color3,
	material: Enum.Material?
)
	for y = -r + step / 2, r - step / 2, step do
		local w = 2 * math.sqrt(math.max(0, r * r - y * y))
		w = math.max(step, math.floor(w / step + 0.5) * step)
		blk(parent, at(cx, cy + y, f), Vector3.new(w, step, deep), colour, material)
	end
end
-- a ring of chunky blocks, each turned along the ring; returns them
local function ring(
	parent: Instance,
	cx: number,
	cy: number,
	f: number,
	r: number,
	n: number,
	size: Vector3,
	colours: { Color3 },
	material: Enum.Material?,
	from: number?,
	span: number?
): { Part }
	local out = {}
	for i = 0, n - 1 do
		local a = (from or 0) + (span or (2 * math.pi)) * i / n
		local cf = at(cx + math.cos(a) * r, cy + math.sin(a) * r, f) * CFrame.Angles(0, 0, a + math.pi / 2)
		table.insert(out, blk(parent, cf, size, colours[i % #colours + 1], material))
	end
	return out
end
-- the glow round the core: a wide band of bright blocks, white inside to gold outside. Nothing is drawn through the
-- water's fog in Roblox, so 600 studs out a black core shows dark purple; this bright band is what makes it read as a
-- dark hole from far off, as the reference's glowing rim does (up close the core is black)
local function halo(parent: Instance, cx: number, cy: number, f: number, r: number)
	ring(parent, cx, cy, f + 2, r + 4, 26, Vector3.new(22, 12, 4), { C.goldW, C.foam }, Enum.Material.Neon)
	ring(parent, cx, cy, f + 4, r + 18, 30, Vector3.new(24, 14, 4), { C.gold, C.goldW }, Enum.Material.Neon, 0.1)
	ring(
		parent,
		cx,
		cy,
		f + 6,
		r + 33,
		34,
		Vector3.new(24, 12, 4),
		{ C.gold, Color3.fromRGB(255, 150, 40) },
		Enum.Material.Neon,
		0.2
	)
end
local function spinGroup(name: string, cx: number, cy: number, f: number, rate: number): (Model, CFrame)
	local pivot = at(cx, cy, f)
	return group(name, "Spin", pivot, rate), pivot
end
local function holdAll(m: Model, pivot: CFrame)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			hold(p, pivot)
		end
	end
end

local PY -- the portal's middle, over the floor
if OPTION == "A" then
	-- A. THE WHIRLPOOL: the reference's tunnel of strands, in blocks. A dark dam with swirl arms that wind in toward
	-- the hole; in it, six rings of strand blocks, each a little deeper and quicker than the last (a funnel), then a
	-- gold ring round a black core. Six beams spiral in with the swirl.
	PY = floorY + 205
	local holeR = 200
	-- (the dam in the reference's deep teal, so the whirlpool reads apart from the purple cliffs)
	for _, p in dam("Dam", 0, 16, { x = PX, y = PY, r = holeR }, nil, C.teal[4]):GetChildren() do
		if (p :: BasePart).Material ~= Enum.Material.Neon then
			(p :: BasePart).Color = Color3.fromRGB(28, 92, 132)
		end
	end
	-- the swirl arms on the dam's face (still): log spirals out from the hole to the cliffs
	local arms = Instance.new("Model")
	arms.Name = "Arms"
	arms.Parent = root
	for k = 0, 5 do
		local a0 = k * math.pi / 3
		local r = holeR + 14
		local a = a0
		while r < 900 do
			local x, y = PX + math.cos(a) * r, PY + math.sin(a) * r
			if onDam(x, y, 10) then
				local t = math.clamp((r - holeR) / 500, 0, 1)
				local len = 22 + 18 * t
				local colour = C.teal[if t < 0.25 then 4 elseif t < 0.6 then 3 else 2]
				blk(
					arms,
					at(x, y, -2) * CFrame.Angles(0, 0, a + math.pi / 2 + 0.5),
					Vector3.new(len, 10 + 4 * t, 6),
					colour
				)
			end
			local stepA = 30 / r
			a -= stepA -- (winding in the spin's own way)
			r *= 1 + 0.38 * stepA
		end
	end
	-- the strand rings: arcs of blocks, each arc winding a little inward (a spiral piece), deeper and quicker inward
	local rings = { { 190, 0, 0.10 }, { 166, 12, 0.16 }, { 143, 24, 0.24 }, { 121, 36, 0.34 }, { 101, 48, 0.48 } }
	for i, spec in rings do
		local rr, f, rate = spec[1], spec[2], spec[3]
		local m, pivot = spinGroup("Strands" .. i, PX, PY, f, rate)
		local arcs = 3 + (i % 2)
		for k = 0, arcs - 1 do
			local a0 = k * 2 * math.pi / arcs + i * 0.7
			local n = math.floor(rr * 1.3 / 18)
			for j = 0, n - 1 do
				local a = a0 + j * 18 / rr
				local r2 = rr + 14 - j * 28 / n
				local cf = at(PX + math.cos(a) * r2, PY + math.sin(a) * r2, f)
					* CFrame.Angles(0, 0, a + math.pi / 2 - 0.25)
				local shade = C.teal[math.clamp(i + (if j > n * 0.6 then 1 else 0), 1, 5)]
				blk(
					m,
					cf,
					Vector3.new(30 - i * 2, 7, 8),
					shade,
					if i >= 4 and j > n * 0.6 then Enum.Material.Neon else nil
				)
			end
		end
		holdAll(m, pivot)
	end
	-- the gold ring, the white rim inside it (turning back), the black core
	local g, gp = spinGroup("GoldRing", PX, PY, 62, 0.9)
	ring(g, PX, PY, 62, 84, 22, Vector3.new(24, 14, 10), { C.gold, C.goldW }, Enum.Material.Neon)
	local h, hp = spinGroup("Halo", PX, PY, 58, 0.45)
	halo(h, PX, PY, 58, 92)
	holdAll(h, hp)
	holdAll(g, gp)
	g:SetAttribute("PulseA", C.gold)
	g:SetAttribute("PulseB", C.goldW)
	local w, wp = spinGroup("WhiteRim", PX, PY, 64, -0.6)
	ring(w, PX, PY, 64, 71, 18, Vector3.new(20, 6, 6), { C.foam }, Enum.Material.Neon)
	holdAll(w, wp)
	local core = Instance.new("Model")
	core.Name = "Core"
	core.Parent = root
	disc(core, PX, PY, 68, 70, 12, 4, C.core)
	-- behind the hole: the dark back of the funnel
	blk(root, at(PX, PY, 92), Vector3.new(holeR * 2.8, holeR * 2.8, 6), C.damDeep).Name = "Back" -- (wide enough for a ray past the hole's edge)
	-- beams spiralling in, turning with the swirl
	local bm, bp = spinGroup("Beams", PX, PY, 0, 0.3)
	local hub = blk(bm, bp, Vector3.new(4, 4, 4), C.core)
	hub.Transparency = 1
	count.parts -= 1
	hold(hub, bp)
	for k = 0, 5 do
		local a = k * math.pi / 3 + 0.3
		local a1 = a - 1.9
		local att0 = Instance.new("Attachment")
		att0.CFrame = bp:ToObjectSpace(
			at(PX + math.cos(a) * 188, PY + math.sin(a) * 188, -4) * CFrame.Angles(0, 0, a - math.pi / 2)
		)
		att0.Parent = hub
		local att1 = Instance.new("Attachment")
		att1.CFrame = bp:ToObjectSpace(
			at(PX + math.cos(a1) * 80, PY + math.sin(a1) * 80, 58) * CFrame.Angles(0, 0, a1 - math.pi / 2)
		)
		att1.Parent = hub
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = att0, att1
		b.CurveSize0, b.CurveSize1 = 120, -40
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = SPARK, Enum.TextureMode.Wrap, 40, 1.4
		b.Color = ColorSequence.new(C.gold, C.foam)
		b.Transparency = NumberSequence.new(0, 0.55)
		b.Width0, b.Width1, b.LightEmission, b.Segments, b.FaceCamera = 26, 8, 1, 20, true
		b.Parent = hub
		count.beams += 1
	end
	local glow = holder("Glow", at(PX, PY, 50), Vector3.new(2, 2, 2))
	light(glow, C.gold, 60, 3)
	local front = holder("Front", at(PX, PY - 80, -30), Vector3.new(2, 2, 2))
	light(front, C.teal[4], 60, 1.2)
	local motes = holder("Motes", at(PX, PY, 20), Vector3.new(360, 360, 4))
	emitter(motes, {
		Rate = 10,
		Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(2, 6),
		EmissionDirection = Enum.NormalId.Back,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 2.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Color = ColorSequence.new(C.gold, C.goldW),
	})
	local bubbles = holder("Bubbles", at(PX, 6, -40), Vector3.new(380, 2, 60))
	emitter(bubbles, {
		Rate = 6,
		Lifetime = NumberRange.new(6, 8),
		Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(2, 3),
		Transparency = NumberSequence.new(0.35, 0.8),
		LightEmission = 0.4,
		Color = ColorSequence.new(C.foam),
	})
elseif OPTION == "B" then
	-- B. THE CORAL AND BONE ARCH: the dam is a reef wall (stone with coral clumps); a spine arches over the hole with
	-- ribs pointing in and a skull at its top; in the hole, a disc of spiral arms spins round a gold ring and a black core.
	PY = floorY + 200
	local holeR = 212
	local function reef(m: Instance, x: number, y0: number, y1: number)
		local y = y0
		while y < y1 - 1 do
			local h = math.min(y1 - y, CELL * rng:NextInteger(1, 3))
			local roll = rng:NextNumber()
			local colour = if roll < 0.8 then C.dam elseif roll < 0.88 then C.damDeep else C.coral[rng:NextInteger(1, 4)]
			local stick = if colour == C.dam or colour == C.damDeep then 0 else rng:NextInteger(2, 8)
			blk(
				m,
				at(x, y + h / 2, 8 - stick / 2),
				Vector3.new(CELL, h, 16 + stick),
				colour,
				Enum.Material.SmoothPlastic,
				colour == C.dam
			)
			y += h
		end
	end
	dam("Dam", 0, 16, { x = PX, y = PY, r = holeR }, reef, C.coral[1])
	-- the spine: vertebrae round the hole's top, from the floor on one side to the floor on the other
	local arch = Instance.new("Model")
	arch.Name = "Arch"
	arch.Parent = root
	local ar = holeR + 24
	local a0 = math.asin(math.clamp((floorY + 10 - PY) / ar, -1, 1)) -- where the arch meets the floor
	local n = 26
	for i = 0, n do
		local a = a0 + (math.pi - 2 * a0) * i / n
		local x, y = PX + math.cos(a) * ar, PY + math.sin(a) * ar
		local cf = at(x, y, -14) * CFrame.Angles(0, 0, a + math.pi / 2)
		blk(arch, cf, Vector3.new(30, 26, 26), if i % 2 == 0 then C.bone else C.boneDeep)
		blk(arch, cf * CFrame.new(0, 0, -16), Vector3.new(10, 10, 8), C.boneDeep) -- (the knob on its front)
		if i % 2 == 1 and i > 1 and i < n - 1 then -- a rib, pointing in and curling
			local rib = at(x, y, -10) * CFrame.Angles(0, 0, a + math.pi / 2)
			for k, sz in { 16, 12, 8 } do
				rib = rib * CFrame.new(0, -sz - 2, 0) * CFrame.Angles(0, 0, 0.25)
				blk(arch, rib, Vector3.new(sz, sz + 4, sz), if k == 3 then C.boneDeep else C.bone)
			end
		end
	end
	-- the skull at the top
	local sk = at(PX, PY + ar + 34, -26)
	blk(arch, sk, Vector3.new(76, 58, 50), C.bone)
	blk(arch, sk * CFrame.new(0, 26, 4), Vector3.new(60, 12, 40), C.bone)
	for _, sx in { -18, 18 } do
		blk(arch, sk * CFrame.new(sx, 4, 25.5), Vector3.new(20, 18, 2), C.core) -- eyes
		local eye = blk(arch, sk * CFrame.new(sx, 4, 26.5), Vector3.new(6, 6, 1), C.teal[4], Enum.Material.Neon)
		eye.Name = "Eye"
	end
	blk(arch, sk * CFrame.new(0, -10, 25.5), Vector3.new(8, 10, 2), C.core) -- nose
	for t = -2, 2 do
		blk(arch, sk * CFrame.new(t * 12, -30, 20), Vector3.new(9, 12, 9), C.bone) -- teeth
	end
	-- coral clumps at the arch's feet, their tips glowing
	local tips = group("Tips", "Pulse", at(PX, PY, 0), 1.3)
	tips:SetAttribute("PulseA", C.coral[1])
	tips:SetAttribute("PulseB", C.goldW)
	for _, side in { -1, 1 } do
		local fx = PX + side * (ar + 40)
		for k = 0, 6 do
			local h = rng:NextInteger(40, 110)
			local x = fx + rng:NextInteger(-50, 50)
			local g = (ground[math.floor(x / CELL + 0.5) * CELL] or 0)
			local colour = C.coral[rng:NextInteger(1, 4)]
			blk(root, at(x, g + h / 2, -24 - k * 3), Vector3.new(14, h, 14), colour)
			blk(
				root,
				at(x + 9, g + h * 0.6, -24 - k * 3) * CFrame.Angles(0, 0, -0.6),
				Vector3.new(10, h * 0.4, 10),
				colour
			)
			blk(tips, at(x, g + h + 5, -24 - k * 3), Vector3.new(16, 10, 16), C.coral[1], Enum.Material.Neon)
		end
	end
	-- the vortex disc: a still back disc, two layers of spiral arms (the front one quicker), gold ring turning back
	disc(root, PX, PY, 34, holeR + 40, 12, 6, C.teal[1]) -- (wider than the hole: rays past its edge land on it)
	for layer = 1, 2 do
		local f = if layer == 1 then 22 else 14
		local m, pivot = spinGroup("Arms" .. layer, PX, PY, f, if layer == 1 then 0.3 else 0.55)
		for k = 0, 2 do
			local s0 = k * 2 * math.pi / 3 + (layer - 1) * math.pi / 3
			local r = holeR - 6
			while r > 78 do
				local t = (holeR - r) / (holeR - 78)
				local a = s0 + t * 2.4
				local colour = C.teal[math.clamp(layer + 1 + math.floor(t * 2.5), 1, 5)]
				local cf = at(PX + math.cos(a) * r, PY + math.sin(a) * r, f)
					* CFrame.Angles(0, 0, a + math.pi / 2 + 0.6)
				blk(m, cf, Vector3.new(30 - 14 * t, 14 - 5 * t, 6), colour, if t > 0.7 then Enum.Material.Neon else nil)
				r -= 13
			end
		end
		holdAll(m, pivot)
	end
	local g, gp = spinGroup("GoldRing", PX, PY, 8, -0.9)
	ring(g, PX, PY, 8, 76, 20, Vector3.new(24, 14, 10), { C.gold, C.goldW }, Enum.Material.Neon)
	local h, hp = spinGroup("Halo", PX, PY, 0, 0.45)
	halo(h, PX, PY, 0, 84)
	holdAll(h, hp)
	holdAll(g, gp)
	g:SetAttribute("PulseA", C.gold)
	g:SetAttribute("PulseB", C.goldW)
	local core = Instance.new("Model")
	core.Name = "Core"
	core.Parent = root
	disc(core, PX, PY, 12, 66, 12, 4, C.core)
	local glow = holder("Glow", at(PX, PY, -10), Vector3.new(2, 2, 2))
	light(glow, C.gold, 60, 3)
	local skullLight = holder("SkullLight", sk * CFrame.new(0, 0, 40), Vector3.new(2, 2, 2))
	light(skullLight, C.teal[4], 50, 1.5)
	local motes = holder("Motes", at(PX, PY, 0), Vector3.new(380, 380, 4))
	emitter(motes, {
		Rate = 8,
		Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(2, 5),
		EmissionDirection = Enum.NormalId.Back,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 2.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Color = ColorSequence.new(C.gold, C.goldW),
	})
	for _, side in { -1, 1 } do
		local b = holder("Bubbles", at(PX + side * (ar + 40), floorY + 30, -30), Vector3.new(110, 2, 30))
		emitter(b, {
			Rate = 4,
			Lifetime = NumberRange.new(6, 8),
			Speed = NumberRange.new(10, 16),
			EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new(2, 3),
			Transparency = NumberSequence.new(0.35, 0.8),
			LightEmission = 0.4,
			Color = ColorSequence.new(C.foam),
		})
	end
elseif OPTION == "C" then
	-- C. THE KELP TUNNEL: a rock dam with a wide mouth; kelp strands root round the mouth and spiral back, swaying, to
	-- a glowing ring 170 studs in; streaks of light (trails) run down the tunnel into it. A second dam closes it behind.
	PY = floorY + 214
	local mouthR = 210
	local DEPTH = 170
	dam("Dam", 0, 16, { x = PX, y = PY, r = mouthR }, nil, C.kelpTip)
	local back = dam("BackDam", DEPTH + 40, 12, nil)
	for _, p in back:GetChildren() do
		if p:IsA("BasePart") then
			p.Color = C.damDeep
			for _, t in p:GetChildren() do
				t:Destroy()
			end
		end
	end
	-- the strands: each a chain of blocks from the mouth's edge to the ring, turning 150 degrees on the way
	local sway = group("Kelp", "Sway", at(PX, PY, 0), 1.1)
	local strands = 14
	local segs = 13
	for k = 0, strands - 1 do
		local a0 = k * 2 * math.pi / strands
		local pts = {}
		for j = 0, segs do
			local u = j / segs
			local e = 1 - (1 - u) ^ 1.6
			local r = mouthR - 8 + (74 - (mouthR - 8)) * e
			local a = a0 + 2.6 * u
			table.insert(pts, at(PX + math.cos(a) * r, PY + math.sin(a) * r, DEPTH * u).Position)
		end
		for j = 1, segs do
			local p0, p1 = pts[j], pts[j + 1]
			local u = (j - 1) / segs
			local len = (p1 - p0).Magnitude + 3
			local wide = 18 - 9 * u
			local colour = if j > segs - 3 then C.kelpTip else C.kelp[math.clamp(1 + math.floor(u * 3), 1, 3)]
			local p = blk(
				sway,
				CFrame.lookAt((p0 + p1) / 2, p1, Vector3.yAxis) * CFrame.Angles(0, 0, a0),
				Vector3.new(wide, wide * 0.55, len),
				colour,
				if j > segs - 3 then Enum.Material.Neon else nil
			)
			hold(p, sway:GetAttribute("Pivot") :: CFrame)
			p:SetAttribute("Amp", 3 + 9 * u)
			p:SetAttribute("Phase", a0 * 2 + u * 3)
		end
	end
	-- leaves hanging from the mouth's rim (still)
	for k = 0, 23 do
		local a = k * 2 * math.pi / 24 + 0.1
		local x, y = PX + math.cos(a) * (mouthR + 10), PY + math.sin(a) * (mouthR + 10)
		if y > floorY + 20 then
			local h = rng:NextInteger(18, 40)
			blk(root, at(x, y - h / 2 + 6, -3), Vector3.new(10, h, 4), C.kelp[rng:NextInteger(2, 3)])
		end
	end
	-- the ring at the tunnel's end, the core, the dark behind
	local g, gp = spinGroup("GoldRing", PX, PY, DEPTH + 4, 0.8)
	ring(g, PX, PY, DEPTH + 4, 74, 20, Vector3.new(24, 14, 10), { C.gold, C.goldW }, Enum.Material.Neon)
	local h, hp = spinGroup("Halo", PX, PY, DEPTH - 2, 0.45)
	halo(h, PX, PY, DEPTH - 2, 82)
	holdAll(h, hp)
	holdAll(g, gp)
	g:SetAttribute("PulseA", C.gold)
	g:SetAttribute("PulseB", C.goldW)
	local w, wp = spinGroup("WhiteRim", PX, PY, DEPTH + 6, -0.5)
	ring(w, PX, PY, DEPTH + 6, 62, 16, Vector3.new(18, 6, 6), { C.foam }, Enum.Material.Neon)
	holdAll(w, wp)
	local core = Instance.new("Model")
	core.Name = "Core"
	core.Parent = root
	disc(core, PX, PY, DEPTH + 10, 60, 12, 4, C.core)
	-- light running down the tunnel: trail heads on the strands' spiral, each lap 2.6 s
	local runs = group("Runs", "Run", at(PX, PY, 0), 2.6)
	runs:SetAttribute("Depth", DEPTH)
	runs:SetAttribute("R0", mouthR - 40)
	runs:SetAttribute("R1", 70)
	for k = 0, 3 do
		local head = blk(runs, at(PX, PY, 0), Vector3.new(1, 1, 1), C.core)
		head.Transparency = 1
		count.parts -= 1
		head:SetAttribute("A0", k * math.pi / 2)
		head:SetAttribute("Phase", k / 4)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 6, 0)
		a0.Parent = head
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -6, 0)
		a1.Parent = head
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime, tr.MinLength, tr.FaceCamera, tr.LightEmission = 0.9, 0.5, true, 1
		tr.Color = ColorSequence.new(C.goldW, C.teal[4])
		tr.Transparency = NumberSequence.new(0.1, 1)
		tr.WidthScale = NumberSequence.new(1, 0.2)
		tr.Parent = head
		count.trails += 1
	end
	local glow = holder("Glow", at(PX, PY, DEPTH - 10), Vector3.new(2, 2, 2))
	light(glow, C.gold, 60, 3)
	local mid = holder("Mid", at(PX, PY, DEPTH * 0.45), Vector3.new(2, 2, 2))
	light(mid, C.kelpTip, 60, 1.2)
	local motes = holder("Motes", at(PX, PY, DEPTH * 0.4), Vector3.new(260, 260, DEPTH * 0.8))
	emitter(motes, {
		Rate = 10,
		Lifetime = NumberRange.new(3, 5),
		Speed = NumberRange.new(1, 4),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, 2.5),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Color = ColorSequence.new(C.gold, C.kelpTip),
	})
	local bubbles = holder("Bubbles", at(PX, 6, -40), Vector3.new(380, 2, 60))
	emitter(bubbles, {
		Rate = 5,
		Lifetime = NumberRange.new(6, 8),
		Speed = NumberRange.new(10, 16),
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(2, 3),
		Transparency = NumberSequence.new(0.35, 0.8),
		LightEmission = 0.4,
		Color = ColorSequence.new(C.foam),
	})
else
	error("OPTION must be A, B, C or CLEAR")
end

root:SetAttribute("Centre", at(PX, PY, 0))
root:SetAttribute("FloorY", floorY)
root:SetAttribute("Base", CF0)
root.Parent = folder
-- how well it fits: the widest gap between the dam's ends and the cliffs, and the counts
return string.format(
	"%s: floor y %.1f, floor %d..%d (%d wide), portal at x %.0f, %.0f over the floor; cliffs: right %.0f high at x %d, left %.0f high at x %d (%d across); parts %d (moving %d), lights %d, particles %d/s, beams %d, trails %d",
	root.Name,
	base.Y + floorY,
	lo,
	hi,
	hi - lo + CELL,
	PX,
	PY - floorY,
	topR,
	rimR,
	topL,
	rimL,
	rimR - rimL,
	count.parts,
	count.moving,
	count.lights,
	count.rate,
	count.beams,
	count.trails
)
