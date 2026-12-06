--!strict
-- The Underworld's end portal, B: the coral and bone arch round a deep swirl (docs/design/portal.md). The one builder:
-- PortalController builds it in the game, tools/map/portal_options.luau (OPTION "B") in Studio's Edit for the stills.
-- Only Instances and sums here, no services, so it runs anywhere (lune too: tools/map/portal_preview.py).
--
-- Hugo, 2026-12-06, on B: "make inside of portal not so one dimensional, and equal distribution of orange to blue, not
-- in this separated way but swirls together (orange thicker and purple more on the outside and rim)". So the inside is
-- a tunnel: five layers of spiral arms, each deeper and narrower than the one before and turning quicker, orange arms
-- and blue-purple ones between each other in every layer. The orange arms are thicker and reach further in; the purple
-- ones own the outside and the rim (a glowing violet ring round the hole), and give way to orange toward the middle.
-- At the end of the tunnel a gold-white lip round the black core (the reference's bright ring), and behind all of it a
-- dark back, so the gaps between the arms read as depth. Each deeper layer is shaded darker by hand: the fog barely
-- changes over the tunnel's 200 studs.
--
-- The portal's frame: x to the rider's right, y up, f on into the portal (the face of the dam at f 0).
local Build = {}

local TILE = "rbxassetid://80588427262742" -- tile3 (art/map/textures.json), the map's own picture, already hosted
local SPARK = "rbxasset://textures/particles/sparkles_main.dds" -- ships with Roblox

local CELL = 24 -- the dam's columns, and its steps

-- The site, measured once (2026-12-06) by rays down the saved map's boxes (art/map/greybox/parts.json, the same as
-- Studio's own rays in p1: floor -120..408, cliffs 424 at x 888 and 472 at x -480) across the Underworld's first neck,
-- lap 0: the ground's height under each column of the dam, from the frame's base, every CELL studs.
local LINE = Vector3.new(3104.1, -1959.8, 21234.9) -- the neck's line of flags, its middle (world, lap 0)
local HEAD = Vector3.new(-0.175, 0, 0.985) -- the lane's way on there (square to the flags)
local OFF = 60 -- the portal stands this far past the flags, so they are its gate
-- stylua: ignore
local GROUND: { number } = { -- x from -480 to 888, every 24
	471.8, 463.8, 463.8, 207.8, 207.8, 207.8, 207.8, 207.8, 207.8, 87.7, 87.8, 87.8, 55.8, 55.8, 23.8,
	-6.9, -7.0, -7.1, -7.2, -7.3, -7.4, -7.5, -7.6, -7.7, -7.8, -7.9, -8.0, -8.1, -8.2, -8.4, -8.5, -8.6, -8.7, -8.9, -9.0,
	-9.1, -9.3, -9.5, 15.8, 15.8, 15.8, 15.8, 39.8, 39.8, 39.8, 39.8, 23.8, 55.8, 55.8, 55.8, 55.7, 239.8, 239.8, 239.8,
	239.8, 239.8, 239.8, 423.8,
}
local GROUND_FROM = -480

export type Site = {
	Base: CFrame, -- the frame: its LookVector on into the portal
	Ground: { [number]: number }, -- column x -> the ground's height there, from Base
	RimL: number,
	RimR: number,
	TopL: number,
	TopR: number,
	PX: number, -- where the portal's middle is across the canyon (the floor's middle)
	FloorY: number, -- the floor there
}

-- The site in lap `lap` (0: the place's own map), moved on by `shift` a lap (Endless.shift())
function Build.site(shift: Vector3, lap: number): Site
	local F = Vector3.new(HEAD.X, 0, HEAD.Z).Unit
	local R = F:Cross(Vector3.yAxis).Unit
	local base = LINE + F * OFF + shift * lap
	local ground = {}
	for i, g in GROUND do
		ground[GROUND_FROM + (i - 1) * CELL] = g
	end
	local last = GROUND_FROM + (#GROUND - 1) * CELL
	return {
		Base = CFrame.fromMatrix(base, R, Vector3.yAxis, -F),
		Ground = ground,
		RimL = GROUND_FROM,
		RimR = last,
		TopL = GROUND[1],
		TopR = GROUND[#GROUND],
		PX = 144,
		FloorY = ground[144],
	}
end

-- The same, measured where it stands by `groundAt(x)` (the height under column x, from `base`; nil past the map's edge):
-- Studio's test (tools/map/portal_options.luau) measures with rays, as p1 did
function Build.measure(base: CFrame, groundAt: (number) -> number?): Site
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
	local lo, hi, low = math.huge, -math.huge, math.huge
	for _, g in ground do
		low = math.min(low, g)
	end
	for x, g in ground do
		if g < low + 12 then
			lo, hi = math.min(lo, x), math.max(hi, x)
		end
	end
	local px = (lo + hi) / 2
	return {
		Base = base,
		Ground = ground,
		RimL = rimL,
		RimR = rimR,
		TopL = topL,
		TopR = topR,
		PX = px,
		FloorY = groundAt(px) or 0,
	}
end

local C = {
	core = Color3.fromRGB(5, 3, 12),
	gold = Color3.fromRGB(255, 186, 52),
	goldW = Color3.fromRGB(255, 238, 196),
	foam = Color3.fromRGB(214, 255, 250),
	dam = Color3.fromRGB(48, 24, 132),
	damDeep = Color3.fromRGB(22, 10, 64),
	back = Color3.fromRGB(14, 8, 40),
	wall = Color3.fromRGB(44, 26, 112), -- the tunnel's wall, darker deeper
	bone = Color3.fromRGB(238, 228, 200),
	boneDeep = Color3.fromRGB(190, 176, 146),
	coral = {
		Color3.fromRGB(255, 104, 138),
		Color3.fromRGB(255, 148, 76),
		Color3.fromRGB(184, 86, 232),
		Color3.fromRGB(84, 220, 200),
	},
	eye = Color3.fromRGB(96, 214, 220),
	-- the swirl: orange from deep to bright, blue-purple from bright (the rim) to deep
	orange = {
		Color3.fromRGB(230, 92, 24),
		Color3.fromRGB(250, 122, 32),
		Color3.fromRGB(255, 150, 48),
		Color3.fromRGB(255, 188, 84),
	},
	purple = {
		Color3.fromRGB(170, 124, 255), -- the rim: brighter and bluer than the Underworld's fog (112, 93, 195)
		Color3.fromRGB(116, 92, 240),
		Color3.fromRGB(78, 70, 206),
		Color3.fromRGB(52, 50, 160),
	},
	rim = { Color3.fromRGB(120, 80, 255), Color3.fromRGB(90, 130, 255) },
	-- the orange arms past the first layer glow (2026-12-06, the first still in Studio: plain orange, shaded, read as
	-- brick and mauve through the Underworld's fog). Deep oranges, so the glow stays orange and does not blow out to
	-- yellow; the yellow (orange[4]) is kept for the inner tips, the core's light
	neonOrange = {
		Color3.fromRGB(255, 110, 20),
		Color3.fromRGB(255, 125, 24),
		Color3.fromRGB(255, 140, 30),
	},
}
Build.Colours = C

-- The tunnel's layers, front to back: depth, outer and inner radius, turn (radians a second, all the one way, quicker
-- inward), arms, and where along an arm (0 its outer end, 1 its inner) the purple arms stop and the orange ones start:
-- purple owns the outside, orange the inside
-- stylua: ignore
local LAYERS = {
	{ F = 16,  R = 206, In = 124, Rate = 0.11, Arms = 6, PurpleTo = 1,    OrangeFrom = 0.3 },
	{ F = 50,  R = 186, In = 108, Rate = 0.18, Arms = 6, PurpleTo = 1,    OrangeFrom = 0.1 },
	{ F = 88,  R = 160, In = 96,  Rate = 0.28, Arms = 6, PurpleTo = 0.75, OrangeFrom = 0 },
	{ F = 126, R = 132, In = 86,  Rate = 0.42, Arms = 6, PurpleTo = 0.5,  OrangeFrom = 0 },
	{ F = 162, R = 106, In = 78,  Rate = 0.62, Arms = 6, PurpleTo = 0.3,  OrangeFrom = 0 },
}
Build.Layers = LAYERS
local PITCH_DEG = 18 -- how steeply the arms close in on the axis, degrees off the round
local HOLE = 212 -- the hole in the dam
local PORTAL_UP = 200 -- the portal's middle over the floor
local LIP_F = 184 -- the gold-white lip round the core, and the core just behind it
local CORE_R = 64

export type Mover = { Part: BasePart, Rel: CFrame }
export type Group = { Pivot: CFrame, Rate: number, Parts: { Mover }, Hub: BasePart? }
export type Pulse = { Part: BasePart, A: Color3, B: Color3 }
export type Count = {
	Parts: number,
	Moving: number,
	Lights: number,
	Rate: number,
	Orange: number, -- the swirl's face area, studs squared
	Purple: number,
	Bands: { { Orange: number, Purple: number } }, -- the same by radius: 60-100, 100-140, 140-180, 180-230
}
export type Built = {
	Model: Model,
	Groups: { Group },
	Pulses: { Pulse },
	Count: Count,
	Centre: CFrame, -- the hole's middle on the dam's face, LookVector on into the portal
	Hole: number, -- its radius
	Site: Site,
}

-- Builds it (unparented: the caller parents it). `pause`, if given, is called every `every` parts (the game builds a
-- few parts a frame). `caps`: the most it may have (Config.Portal's Most...): it errors past them.
function Build.build(
	site: Site,
	pause: (() -> ())?,
	caps: { Parts: number, Moving: number, Lights: number, Particles: number }?,
	every: number?
): Built
	local batch = math.max(every or 40, 1)
	local rng = Random.new(1206)
	local root = Instance.new("Model")
	root.Name = "PortalB"
	local CF0 = site.Base
	local ground = site.Ground
	local function at(x: number, y: number, f: number): CFrame
		return CF0 * CFrame.new(x, y, -f)
	end
	local function topLine(x: number): number
		local t = (x - site.RimL) / math.max(1, site.RimR - site.RimL)
		return site.TopL + (site.TopR - site.TopL) * math.clamp(t, 0, 1)
	end
	local PX = site.PX
	local PY = site.FloorY + PORTAL_UP

	local count: Count = {
		Parts = 0,
		Moving = 0,
		Lights = 0,
		Rate = 0,
		Orange = 0,
		Purple = 0,
		Bands = {
			{ Orange = 0, Purple = 0 },
			{ Orange = 0, Purple = 0 },
			{ Orange = 0, Purple = 0 },
			{ Orange = 0, Purple = 0 },
		},
	}
	local made = 0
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
		count.Parts += 1
		made += 1
		if pause and made % batch == 0 then
			pause()
		end
		return p
	end
	local groups: { Group } = {}
	local pulses: { Pulse } = {}
	-- a group that turns about the portal's axis at `rate` (radians a second); its parts keep where they sit against
	-- its pivot (the attributes are for tools/map/portal_animate.luau, the Studio test's mover)
	local function spinGroup(name: string, f: number, rate: number): (Model, Group)
		local m = Instance.new("Model")
		m.Name = name
		m:SetAttribute("Kind", "Spin")
		local pivot = at(PX, PY, f)
		m:SetAttribute("Pivot", pivot)
		m:SetAttribute("Rate", rate)
		m.Parent = root
		local g: Group = { Pivot = pivot, Rate = rate, Parts = {} }
		table.insert(groups, g)
		return m, g
	end
	local function holdAll(m: Model, g: Group)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local rel = g.Pivot:ToObjectSpace(p.CFrame)
				p:SetAttribute("Rel", rel)
				table.insert(g.Parts, { Part = p, Rel = rel })
				count.Moving += 1
			end
		end
	end
	local function pulse(m: Instance, a: Color3, b: Color3)
		if m:IsA("Model") then
			m:SetAttribute("PulseA", a)
			m:SetAttribute("PulseB", b)
		end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
				local swap = p.Color:ToHex() == b:ToHex()
				table.insert(pulses, { Part = p, A = if swap then b else a, B = if swap then a else b })
			end
		end
	end
	local function light(parent: BasePart, colour: Color3, range: number, brightness: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = colour, range, brightness, false
		l.Parent = parent
		count.Lights += 1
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
		count.Rate += e.Rate
	end
	local function holder(name: string, cf: CFrame, size: Vector3): Part
		local p = blk(root, cf, size, C.core)
		p.Name, p.Transparency = name, 1
		count.Parts -= 1 -- (an unseen holder for lights and emitters: not a seen part)
		return p
	end
	-- a ring of chunky blocks round the axis, each turned along the ring
	local function ring(
		parent: Instance,
		f: number,
		r: number,
		n: number,
		size: Vector3,
		colours: { Color3 },
		material: Enum.Material?,
		from: number?
	)
		for i = 0, n - 1 do
			local a = (from or 0) + 2 * math.pi * i / n
			local cf = at(PX + math.cos(a) * r, PY + math.sin(a) * r, f) * CFrame.Angles(0, 0, a + math.pi / 2)
			blk(parent, cf, size, colours[i % #colours + 1], material)
		end
	end
	-- a voxel disc of rows, facing the rider
	local function disc(parent: Instance, f: number, r: number, step: number, deep: number, colour: Color3)
		for y = -r + step / 2, r - step / 2, step do
			local w = 2 * math.sqrt(math.max(0, r * r - y * y))
			w = math.max(step, math.floor(w / step + 0.5) * step)
			blk(parent, at(PX, PY + y, f), Vector3.new(w, step, deep), colour)
		end
	end

	-- THE DAM: the canyon closed from the ground to the cliff tops, a reef wall of stone with coral clumps, round a hole
	-- (a voxel circle in steps of CELL) where the portal is; a glowing coral cap along its top
	local damModel = Instance.new("Model")
	damModel.Name = "Dam"
	damModel.Parent = root
	local function reef(x: number, y0: number, y1: number)
		local y = y0
		while y < y1 - 1 do
			local h = math.min(y1 - y, CELL * rng:NextInteger(1, 4))
			local roll = rng:NextNumber()
			local colour = if roll < 0.8 then C.dam elseif roll < 0.88 then C.damDeep else C.coral[rng:NextInteger(1, 4)]
			local stick = if colour == C.dam or colour == C.damDeep then 0 else rng:NextInteger(2, 8)
			blk(
				damModel,
				at(x, y + h / 2, 8 - stick / 2),
				Vector3.new(CELL, h, 16 + stick),
				colour,
				Enum.Material.SmoothPlastic,
				colour == C.dam
			)
			y += h
		end
	end
	for x = math.min(site.RimL, site.RimR), math.max(site.RimL, site.RimR), CELL do
		local g = ground[x]
		if g then
			local bottom, top = g - 14, topLine(x) + 6
			if top - bottom >= 8 then
				local spans = { { bottom, top } }
				if math.abs(x - PX) < HOLE then
					local dx = math.abs(x - PX)
					local s = math.ceil(math.sqrt(HOLE * HOLE - dx * dx) / CELL) * CELL
					spans = { { bottom, math.min(top, PY - s) }, { math.max(bottom, PY + s), top } }
				end
				if spans[#spans][2] - spans[#spans][1] >= 10 then
					blk(damModel, at(x, top - 4, -3), Vector3.new(CELL, 8, 22), C.coral[1], Enum.Material.Neon)
				end
				for _, sp in spans do
					if sp[2] - sp[1] >= 4 then
						reef(x, sp[1], sp[2])
					end
				end
			end
		end
	end

	-- THE ARCH: a spine round the hole's top, from the floor on one side to the floor on the other, ribs pointing in
	-- and curling, a skull at its top with glowing eyes
	local arch = Instance.new("Model")
	arch.Name = "Arch"
	arch.Parent = root
	local ar = HOLE + 24
	local a0 = math.asin(math.clamp((site.FloorY + 10 - PY) / ar, -1, 1))
	local n = 26
	for i = 0, n do
		local a = a0 + (math.pi - 2 * a0) * i / n
		local x, y = PX + math.cos(a) * ar, PY + math.sin(a) * ar
		local cf = at(x, y, -14) * CFrame.Angles(0, 0, a + math.pi / 2)
		blk(arch, cf, Vector3.new(30, 26, 26), if i % 2 == 0 then C.bone else C.boneDeep)
		blk(arch, cf * CFrame.new(0, 0, -16), Vector3.new(10, 10, 8), C.boneDeep)
		if i % 2 == 1 and i > 1 and i < n - 1 then
			local rib = at(x, y, -10) * CFrame.Angles(0, 0, a + math.pi / 2)
			for k, sz in { 16, 12, 8 } do
				rib = rib * CFrame.new(0, -sz - 2, 0) * CFrame.Angles(0, 0, 0.25)
				blk(arch, rib, Vector3.new(sz, sz + 4, sz), if k == 3 then C.boneDeep else C.bone)
			end
		end
	end
	local sk = at(PX, PY + ar + 34, -26)
	blk(arch, sk, Vector3.new(76, 58, 50), C.bone)
	blk(arch, sk * CFrame.new(0, 26, 4), Vector3.new(60, 12, 40), C.bone)
	for _, sx in { -18, 18 } do
		blk(arch, sk * CFrame.new(sx, 4, 25.5), Vector3.new(20, 18, 2), C.core)
		local eye = blk(arch, sk * CFrame.new(sx, 4, 26.5), Vector3.new(6, 6, 1), C.eye, Enum.Material.Neon)
		eye.Name = "Eye"
	end
	blk(arch, sk * CFrame.new(0, -10, 25.5), Vector3.new(8, 10, 2), C.core)
	for t = -2, 2 do
		blk(arch, sk * CFrame.new(t * 12, -30, 20), Vector3.new(9, 12, 9), C.bone)
	end
	-- coral clumps at the arch's feet, their tips glowing
	local tips = Instance.new("Model")
	tips.Name = "Tips"
	tips:SetAttribute("Kind", "Pulse")
	tips.Parent = root
	for _, side in { -1, 1 } do
		local fx = PX + side * (ar + 40)
		for k = 0, 6 do
			local h = rng:NextInteger(40, 110)
			local x = fx + rng:NextInteger(-50, 50)
			local g = ground[math.floor(x / CELL + 0.5) * CELL] or site.FloorY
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
	pulse(tips, C.coral[1], C.goldW)

	-- THE SWIRL
	local function band(r: number): number
		return if r < 100 then 1 elseif r < 140 then 2 elseif r < 180 then 3 else 4
	end
	local function shade(colour: Color3, by: number): Color3
		return Color3.new(colour.R * by, colour.G * by, colour.B * by)
	end
	-- the rim: a ring of glowing violet and blue blocks just inside the hole's edge, turning slowly the swirl's way
	local rimModel, rimGroup = spinGroup("Rim", -2, 0.06)
	ring(rimModel, -2, HOLE - 4, 40, Vector3.new(34, 12, 8), C.rim, Enum.Material.Neon)
	count.Purple += 40 * 34 * 12
	count.Bands[4].Purple += 40 * 34 * 12
	holdAll(rimModel, rimGroup)
	-- the layers of arms
	-- Each arm is a strand of blocks laid end to end along a log spiral (it closes in on the axis at PITCH to the round),
	-- so the arms read as strands winding into the tunnel, not as rungs
	local PITCH = math.rad(PITCH_DEG)
	for i, L in LAYERS do
		local m, g = spinGroup("Swirl" .. i, L.F, L.Rate)
		local dark = 1 - 0.1 * (i - 1)
		for k = 0, L.Arms - 1 do
			local orange = k % 2 == 1
			local a = k * 2 * math.pi / L.Arms + i * 0.45
			local r = L.R
			local span = L.R - L.In
			while r >= L.In do
				local t = (L.R - r) / span
				local keep = if orange then t >= L.OrangeFrom - 1e-6 else t <= L.PurpleTo + 1e-6
				local len, wide = if orange then 36 - 10 * t else 30 - 8 * t, if orange then 22 - 6 * t else 13 - 3 * t
				if keep then
					local colour, material
					if orange then
						local u = math.clamp((i - 1) / 4 * 0.6 + t * 0.6, 0, 1)
						if i >= 3 and t > 0.55 then
							-- (the inner ends of the deeper layers glow yellow: the light of the core)
							colour, material = C.orange[4], Enum.Material.Neon
						elseif i >= 2 then
							colour = C.neonOrange[math.clamp(1 + math.floor(u * 3), 1, 3)]
							material = Enum.Material.Neon
						else
							colour = C.orange[math.clamp(1 + math.floor(u * 4), 1, 4)]
						end
					else
						colour = C.purple[math.clamp(1 + math.floor((i - 1) / 4 * 2 + t * 2), 1, 4)]
						material = if i == 1 and t < 0.3 then Enum.Material.Neon else nil
					end
					if material ~= Enum.Material.Neon then
						colour = shade(colour, if orange then (1 + dark) / 2 else dark)
					end
					local f = L.F + 12 * t -- (each arm goes a little deeper as it goes in: a funnel)
					-- (along the strand: round the axis against the turn, closing in by PITCH)
					local cf = at(PX + math.cos(a) * r, PY + math.sin(a) * r, f)
						* CFrame.Angles(0, 0, a - math.pi / 2 - PITCH)
					blk(m, cf, Vector3.new(len, wide, 8), colour, material)
					local area = len * wide
					local b = band(r)
					if orange then
						count.Orange += area
						count.Bands[b].Orange += area
					else
						count.Purple += area
						count.Bands[b].Purple += area
					end
				end
				-- on along the spiral by most of a block (they overlap a little end to end)
				local ds = len * 0.85
				a -= ds * math.cos(PITCH) / r
				r -= ds * math.sin(PITCH)
			end
		end
		holdAll(m, g)
	end
	-- the lip: gold-white round the core, turning back against the swirl, breathing gold to white
	local lip, lipGroup = spinGroup("Lip", LIP_F, -0.5)
	ring(lip, LIP_F, CORE_R + 10, 22, Vector3.new(22, 12, 8), { C.goldW, C.gold }, Enum.Material.Neon)
	ring(lip, LIP_F - 4, CORE_R + 24, 26, Vector3.new(22, 10, 6), { C.orange[4], C.gold }, Enum.Material.Neon, 0.12)
	holdAll(lip, lipGroup)
	pulse(lip, C.gold, C.goldW)
	-- the core, and the dark back of the tunnel (wide enough that a ray past the hole's edge lands on it)
	local core = Instance.new("Model")
	core.Name = "Core"
	core.Parent = root
	disc(core, LIP_F + 4, CORE_R, 12, 4, C.core)
	-- (a part's colour is fogged like the water at this range, so the core read lavender: its face is a black picture
	-- that takes no light, round)
	local face = blk(core, at(PX, PY, LIP_F + 1), Vector3.new(CORE_R * 2, CORE_R * 2, 1), C.core)
	face.Name, face.Transparency = "CoreFace", 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- (the side toward the rider: at() turns the way on into -Z)
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 2
	gui.Parent = face
	local black = Instance.new("Frame")
	black.Size = UDim2.new(1, 0, 1, 0)
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BorderSizePixel = 0
	black.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = black
	local back = Instance.new("Model")
	back.Name = "Back"
	back.Parent = root
	disc(back, 204, 150, 24, 6, C.back)
	-- the tunnel's wall: a cone of dark plates from the hole's edge to the back, outside every layer, so no look into
	-- the hole at a slant finds the open water behind the dam
	local SIDES, RINGS = 16, 3
	local f0, f1, r0, r1 = 18, 204, HOLE + 4, 100
	for j = 0, RINGS - 1 do
		local fa, fb = f0 + (f1 - f0) * j / RINGS, f0 + (f1 - f0) * (j + 1) / RINGS
		local ra, rb = r0 + (r1 - r0) * j / RINGS, r0 + (r1 - r0) * (j + 1) / RINGS
		for k = 0, SIDES - 1 do
			local th = (k + 0.5) * 2 * math.pi / SIDES
			local cos, sin = math.cos(th), math.sin(th)
			local mid = at(PX + cos * (ra + rb) / 2, PY + sin * (ra + rb) / 2, (fa + fb) / 2).Position
			local across = CF0:VectorToWorldSpace(Vector3.new(-sin, cos, 0))
			local along = CF0:VectorToWorldSpace(Vector3.new(cos * (rb - ra), sin * (rb - ra), -(fb - fa)))
			local wide = 2 * ra * math.sin(math.pi / SIDES) * 1.1
			blk(
				back,
				CFrame.fromMatrix(mid, across, along.Unit),
				Vector3.new(wide, along.Magnitude + 4, 6),
				shade(C.wall, 1 - 0.28 * j)
			)
		end
	end

	-- light and motes
	local glow = holder("Glow", at(PX, PY, LIP_F - 24), Vector3.new(2, 2, 2))
	light(glow, C.gold, 60, 3)
	local skullLight = holder("SkullLight", sk * CFrame.new(0, 0, 40), Vector3.new(2, 2, 2))
	light(skullLight, C.eye, 50, 1.5)
	local motes = holder("Motes", at(PX, PY, 30), Vector3.new(360, 360, 4))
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
		local b = holder("Bubbles", at(PX + side * (ar + 40), site.FloorY + 30, -30), Vector3.new(110, 2, 30))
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

	if caps then
		assert(count.Parts <= caps.Parts, `the portal has {count.Parts} parts, more than {caps.Parts}`)
		assert(count.Moving <= caps.Moving, `the portal moves {count.Moving} parts, more than {caps.Moving}`)
		assert(count.Lights <= caps.Lights, `the portal has {count.Lights} lights, more than {caps.Lights}`)
		assert(
			count.Rate <= caps.Particles,
			`the portal makes {count.Rate} particles a second, more than {caps.Particles}`
		)
	end
	local centre = at(PX, PY, 0)
	root:SetAttribute("Centre", centre)
	root:SetAttribute("FloorY", site.FloorY)
	root:SetAttribute("Base", CF0)
	return { Model = root, Groups = groups, Pulses = pulses, Count = count, Centre = centre, Hole = HOLE, Site = site }
end

-- Every moving part where it is at time t (seconds), in one move; the glowing ones breathing between their colours
local parts: { BasePart } = {}
local goals: { CFrame } = {}
-- For the game: each turning group's blocks welded to one unseen anchored hub, so a frame turns the hub (seven CFrames)
-- and not every block (about 300 moves; measured in Studio 2026-12-06: 0.22 ms of work a frame welded, 1.36 moved one by
-- one). The Studio tools leave it unwelded and move the blocks themselves (`pose` does either).
function Build.weld(built: Built)
	for _, g in built.Groups do
		if g.Hub or #g.Parts == 0 then
			continue
		end
		local hub = Instance.new("Part")
		hub.Name = "Hub"
		hub.Anchored, hub.CanCollide, hub.CanQuery, hub.CanTouch, hub.CastShadow = true, false, false, false, false
		hub.Transparency = 1
		hub.Size = Vector3.one
		hub.CFrame = g.Pivot
		hub.Parent = g.Parts[1].Part.Parent
		for _, mv in g.Parts do
			mv.Part.CFrame = g.Pivot * mv.Rel
			mv.Part.Anchored = false
			mv.Part.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hub, mv.Part
			w.Parent = hub
		end
		g.Hub = hub
	end
end

local lastPulse = -math.huge
function Build.pose(built: Built, t: number, move: (({ BasePart }, { CFrame }) -> ())?)
	table.clear(parts)
	table.clear(goals)
	for _, g in built.Groups do
		local turn = g.Pivot * CFrame.Angles(0, 0, -g.Rate * t)
		local hub = g.Hub
		if hub then
			hub.CFrame = turn
		else
			for _, mv in g.Parts do
				table.insert(parts, mv.Part)
				table.insert(goals, turn * mv.Rel)
			end
		end
	end
	if move and #parts > 0 then
		move(parts, goals)
	end
	-- (the glow breathes at 0.6 a second: 20 steps a second are plenty, and a third of the colour changes)
	if math.abs(t - lastPulse) < 0.05 then
		return
	end
	lastPulse = t
	local s = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 0.6)
	for _, p in built.Pulses do
		p.Part.Color = p.A:Lerp(p.B, s)
	end
end

-- Whether a place is in front of the dam's face and how far (studs, along the way on: + before the face), and how far
-- off the portal's axis it is across the face
function Build.face(built: Built, position: Vector3): (number, number)
	local local_ = built.Centre:PointToObjectSpace(position)
	return local_.Z, Vector2.new(local_.X, local_.Y).Magnitude
end

-- Whether a place on the dam's face is inside the canyon it closes (between the cliff tops, over the ground)
function Build.across(built: Built, position: Vector3): boolean
	local site = built.Site
	local p = site.Base:PointToObjectSpace(position)
	if p.X < math.min(site.RimL, site.RimR) - CELL or p.X > math.max(site.RimL, site.RimR) + CELL then
		return false
	end
	local t = (p.X - site.RimL) / math.max(1, site.RimR - site.RimL)
	return p.Y < site.TopL + (site.TopR - site.TopL) * math.clamp(t, 0, 1) + 40
end

return Build
