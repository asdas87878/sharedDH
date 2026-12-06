--!strict
-- How each kind of body moves, beyond its own keyed swim (docs/design/animation-study.md, section 4): nine loose styles,
-- a few numbers each, and which creature has which. A style is a starting row: any creature may be given another, or a
-- row of its own. The client's AnimController plays them (Config.Animation scales each layer, 0 turns it off); all of
-- it is seen only, on the fish's first joint, so the Root, the Saddle and the lock never move.
--   Cadence: the beat's rate against what the length alone gives (a turtle strokes slowly, a darter is quick)
--   Heave: up and down each beat, studs.  Nod: nose up and down each beat, degrees.
--   Sway: the whole body's yaw each beat, degrees.  Rock: its roll each beat, degrees.
--   Dip: how far it sinks under a rider's landing, against the usual
-- First guesses, 2026-11-11, not judged in play.
local RideStyles = {}

export type Style = { Cadence: number, Heave: number, Nod: number, Sway: number, Rock: number, Dip: number }

local function style(cadence: number, heave: number, nod: number, sway: number, rock: number, dip: number): Style
	return { Cadence = cadence, Heave = heave, Nod = nod, Sway = sway, Rock = rock, Dip = dip }
end

RideStyles.Styles = {
	Darter = style(1.0, 0.15, 1, 3, 2, 1.6), -- light, twitchy
	Cruiser = style(0.9, 0.1, 0, 2, 1, 0.8), -- level, heavy head
	Snake = style(1.0, 0, 0, 5, 4, 0.6), -- S-curves, the tail late
	Galloper = style(0.7, 0.9, 4, 0, 0, 0.4), -- a rolling up and down
	Glider = style(0.5, 0.6, 2, 0, 0, 1.0), -- sails
	Paddler = style(0.6, 0.5, 3, 0, 3, 0.7), -- a stroke, then a glide
	Jetter = style(0.45, 0.3, 0, 0, 0, 0.8), -- a pulse and a coast
	Bobber = style(0.9, 0.3, 2, 4, 5, 1.4), -- waddles and wobbles
	Crawler = style(0.8, 0.2, 1, 0, 2, 0.6), -- a level raft, rippling
} :: { [string]: Style }

local MEMBERS: { [string]: { string } } = {
	Darter = {
		"SergeantMajor",
		"Clownfish",
		"YellowTang",
		"Angelfish",
		"Garibaldi",
		"Parrotfish",
		"Lionfish",
		"Viperfish",
		-- the second dive (docs/design/new-fish-struggles.md, Hugo OKed 2026-12-06)
		"StarMinnow",
		"PixelFish",
		"GoldFlakeFish",
	},
	Cruiser = {
		"ReefShark",
		"LeopardShark",
		"GreatWhite",
		"HammerheadShark",
		"GoblinShark",
		"Sawfish",
		"Swordfish",
		"Barracuda",
		"Helicoprion",
		"HellfinShark",
		"Megalodon",
		"Otodus",
		"GinsuShark",
		"WhaleShark",
		"MoltenMegalodon",
		"HalfboneMegalodon",
		"Dunkleosteus",
		"Hellmaw",
		"TheDevourer",
		"Xiphactinus",
		"HumpheadWrasse",
		"GiantSeaBass",
		"GoliathGrouper",
		"Mosasaurus",
		"Dakosaurus",
		"Shonisaurus",
		-- the second dive (new-fish-struggles.md); the restyles as their base fish
		"GulletChimaera",
		"ShearjawEdestus",
		"FurnaceLeedsichthys",
		"SolarThresher",
		"MoltenDunkleosteus",
		"WireShark",
		"GlitchMegalodon",
		"GlitchMosasaur",
	},
	Snake = {
		"MorayEel",
		"FrilledShark",
		"BrimstoneEel",
		"WraithEel",
		"BobbitWorm",
		"PearlSerpent",
		"StormSerpent",
		"EmberSerpent",
		"CoralDragon",
		"LanternLeviathan",
		"BoneLeviathan",
		-- the second dive (new-fish-struggles.md); WireSerpent as EmberSerpent
		"GutLamprey",
		"CometOarfish",
		"LoadingEel",
		"Maelstrom",
		"Veilwyrm",
		"WireSerpent",
	},
	Galloper = {
		"Dolphin",
		"Orca",
		"SeaLion",
		"StellersSeaCow",
		"Basilosaurus",
		"Livyatan",
		"BlueWhale",
		"GalleonWhale",
		"PhantomWhale",
		"VoidWhale",
		"KelpWyrm",
		-- the second dive (new-fish-struggles.md)
		"MissingWhale",
		"RuneWhale",
		"Tidemare",
		"Ruinback",
		"Deepwhale",
	},
	Glider = {
		"Stingray",
		"MantaRay",
		"ElectricRay",
		"CinderRay",
		"GraveRay",
		"Totality",
		"HeartbeatRay",
		"EclipseManta",
		"BufferingRay",
	},
	Paddler = {
		"SeaTurtle",
		"Archelon",
		"GraveTurtle",
		"Ringbearer",
		"Elasmosaurus",
		"Kronosaurus",
		"Liopleurodon",
		"ConstellationPlesiosaur",
	},
	Jetter = { "Octopus", "Kraken", "GiantSquid", "Cuttlefish", "AuroraJelly", "NebulaOrthocone", "MainspringNautilus" },
	Bobber = {
		"Pufferfish",
		"Seahorse",
		"Anglerfish",
		"InfernalAngler",
		"SkullAngler",
		"AbyssalWatcher",
		"GreatSwallower",
		"ErrorAngler",
		"WindupMinnow",
		"IngotCowfish",
		"SunMola",
	},
	Crawler = { "Anomalocaris", "GiantIsopod", "SeaScorpion", "Hallucigenia", "MeteorCrab", "BrassHorseshoeCrab" },
}

-- The slow wave every creature rides on (the user, 2026-11-11: wavy and rhythmic, not separate moves; tried in the
-- Swim Lab preview). One wave is T seconds for a mid-sized animal. On its rise the stroke widens (Effort) and the beat
-- quickens a little (Beat); the body rises after it (Lift, studs for a 14-stud animal); it drifts to one side over one
-- wave and back over the next (Side, degrees) and leans with it (Lean, degrees). Skew makes the push quicker than
-- the glide (a turtle's stroke, a squid's pulse).
export type Wave = { T: number, Effort: number, Beat: number, Lift: number, Side: number, Lean: number, Skew: number }

local function wave(
	t: number,
	effort: number,
	beat: number,
	lift: number,
	side: number,
	lean: number,
	skew: number
): Wave
	return { T = t, Effort = effort, Beat = beat, Lift = lift, Side = side, Lean = lean, Skew = skew }
end

RideStyles.Waves = {
	Darter = wave(3.2, 0.091, 0.03, 0.375, 2.56, 2.4, 0.2),
	Cruiser = wave(5.0, 0.104, 0.03, 0.5, 2.24, 4, 0.1),
	Snake = wave(4.2, 0.091, 0.03, 0.375, 4.16, 4, 0),
	Galloper = wave(6.0, 0.13, 0.04, 1.38, 0.96, 4, 0.1),
	Glider = wave(7.0, 0.13, 0.05, 1, 1.28, 8, 0.2),
	Paddler = wave(4.5, 0.182, 0.05, 0.625, 0.96, 4, 0.45),
	Jetter = wave(3.6, 0.208, 0.06, 0.5, 0.64, 2.4, 0.6),
	Bobber = wave(4.0, 0.078, 0.02, 0.5, 1.92, 6.4, 0),
	Crawler = wave(5.5, 0.078, 0.02, 0.375, 1.6, 1.6, 0),
} :: { [string]: Wave }

-- What the side fins (flippers, wings, legs) do in a turn, each body type in its own mix. Tilt: they bank further than
-- the body, the inner one down (degrees). Sweep: the inner one swings back and the outer one reaches forward, a moment
-- late (degrees). Row: the outer one strokes wider and the inner one less (a share).
export type Fins = { Tilt: number, Sweep: number, Row: number }

local function fins(tilt: number, sweep: number, row: number): Fins
	return { Tilt = tilt, Sweep = sweep, Row = row }
end

RideStyles.Fins = {
	Darter = fins(3.6, 4.8, 0.15),
	Cruiser = fins(4.8, 2.4, 0.06),
	Snake = fins(1.8, 1.8, 0.06),
	Galloper = fins(4.2, 3.6, 0.09),
	Glider = fins(6, 1.2, 0.18),
	Paddler = fins(2.4, 6, 0.21),
	Jetter = fins(1.8, 3.6, 0.06),
	Bobber = fins(3, 4.8, 0.18),
	Crawler = fins(1.8, 2.4, 0.15),
} :: { [string]: Fins }

-- What a wild animal does when a rider lands on it: its usual reaction, then its second. Config.Animation.LandingMix
-- picks between them (and now and then any of the seven: the user wants a mix of landing types).
RideStyles.Landings = {
	Darter = { "startle", "bolt" },
	Cruiser = { "thrash", "buck" },
	Snake = { "thrash", "barrel" },
	Galloper = { "buck", "shudder" },
	Glider = { "wobble", "bolt" },
	Paddler = { "buck", "wobble" },
	Jetter = { "bolt", "startle" },
	Bobber = { "wobble", "startle" },
	Crawler = { "shudder", "thrash" },
} :: { [string]: { string } }
RideStyles.AllLandings = { "startle", "buck", "thrash", "bolt", "wobble", "shudder", "barrel" }

local byId: { [string]: string } = {}
for name, ids in MEMBERS do
	for _, id in ids do
		byId[id] = name
	end
end

-- The style's name for a creature's Id ("Cruiser" for one not listed)
function RideStyles.nameOf(id: string): string
	return byId[id] or "Cruiser"
end

-- Whether a creature is listed in a style by name (not just the Cruiser fallback): tools/redzone/check.luau
function RideStyles.listed(id: string): boolean
	return byId[id] ~= nil
end

function RideStyles.waveOf(id: string): Wave
	return RideStyles.Waves[RideStyles.nameOf(id)]
end

function RideStyles.finsOf(id: string): Fins
	return RideStyles.Fins[RideStyles.nameOf(id)]
end

function RideStyles.landingsOf(id: string): { string }
	return RideStyles.Landings[RideStyles.nameOf(id)]
end

function RideStyles.of(id: string): Style
	return RideStyles.Styles[RideStyles.nameOf(id)]
end

-- The trainer on every plot (Hugo, 2026-11-19, task h1: "a real spring on a small red pad; ride it"): the toy Seahorse
-- on a short grey coil, from the middle of its body's underside down to a small round red pad. The server builds it
-- (TrainService) and seats the rider; every machine rocks it, and the rider with it (TrainerController). Kept here,
-- not in Config, so both sides read the same shape. Claude's numbers, 2026-11-19, judged on captures only.
RideStyles.Trainer = {
	-- the spring
	Length = 4.2, -- studs from the pad's top to the body's underside
	Radius = 1.0, -- from the coil's axis to the middle of its wire (1.25 until sh1: slimmer, so it clears the tail's curl)
	Wire = 0.45, -- the wire's square side: chunky (0.5 until sh1)
	Turns = 3.5,
	PerTurn = 12, -- straight pieces a turn
	Colour = Color3.fromRGB(176, 184, 198),
	CapColour = Color3.fromRGB(128, 136, 152), -- the two round plates the coil is fixed to
	-- the pad: just wider than the coil
	PadRadius = 2.05,
	PadHigh = 0.7,
	PadColour = Color3.fromRGB(226, 62, 62),
	-- the rock: nose down and up about the pad, a little dip at each end of the swing
	Beat = 0.95, -- swings (forward and back) a second
	Swing = 11, -- degrees each way
	Dip = 0.22, -- studs the spring gives at each end of a swing
	Ease = 2.2, -- how quickly the rock grows when a rider sits and dies away when they leave (a second)
	-- a hop's landing on it: the spring gives, then bounces back
	Bounce = 0.7, -- studs
	BounceDamp = 5,
	BounceRate = 2.6, -- bounces a second
	-- riding it
	Reach = 5.5, -- studs from the coil's axis (flat) inside which walking up seats you
	OnTop = 3.6, -- a jump that comes down within this of the axis, above the body's underside, seats you anywhere
	Seat = Vector3.new(0, 2.3, -0.9), -- where the rider's root sits: from the body's middle, along its up and forward
	-- the seated legs spread a little wider than Roblox's sit pose (Hugo, 2026-11-19, task s1): each hip turned out
	-- about the torso's up (the knees part) and rolled out about its forward (the feet part), on every machine
	LegSpread = 22, -- degrees each knee turns out
	FootOut = 8, -- degrees each foot rolls out
	HopOn = 0.42, -- seconds of the hop up onto the seat
	HopArc = 3.2, -- studs the hop rises over the straight line
	OffTime = 0.5, -- seconds of the hop off
	OffReach = 8, -- studs it carries you away (the way you steer, or off the toy's side)
	OffRise = 3.4, -- studs it rises over the straight line
	-- the 12 levels (Hugo, 2026-11-19, task sh1; models in ReplicatedStorage.TrainerModels.T1..T12, from
	-- art/creatures/Seahorse/tiers): each level its own seahorse and stand, at the hub's own size for the toy. No plate
	-- (Hugo, 2026-11-19: seahorse, spring, ground, as a playground spring rider): the coil runs from the stand's top
	-- straight into the body's underside (the model's SpringAt), SpringLength long, in the level's colours
	-- (CoilColours); the stand stands under it. Length above is only for the kit's old toy (no models installed)
	SpringLength = 5.2, -- studs from the stand's top to where the coil meets the body (the tail's curl clears the
	-- stand by about a stud, and still does at the bottom of a rock)
	Scale = 0.85, -- the models' size in the hub (the kit's Toy is 0.85 too)
	SeatLift = 1.75, -- studs the rider's root sits over the saddle's top (SeatAt): level 1 then seats as before
	SeatBack = 0.9, -- and this far back from it, toward the tail
	-- the upgrade: the new seahorse springs up from the coil in the old one's place, a white flash and a burst of sparks
	UpIn = 0.45, -- seconds the new one takes to spring up (an overshoot)
	UpFlash = 0.7, -- seconds the white flash takes to fade
	UpSparks = 40, -- sparks in the burst
	-- the evolved rockers (levels 2 to 12 since 2026-11-25, docs/style/13-seahorse-evolution.md): each model says its own
	-- spring, coil, swing and size (its attributes, written by art/creatures/Seahorse/evolve/install_rockers.py);
	-- RideStyles.numbers below turns them into what the code needs. A model without them keeps the numbers above.
	-- Where one stands: the tank fills its pen, so a big one stands further out in front of it, by its level. Solved
	-- against the hub's own boxes with every tank at its tallest, at full rock (docs/design/trainer.md, "The rockers")
	Push = { 0, 0, 1, 6, 6, 6, 9, 11, 11, 11, 15, 18 }, -- studs each level stands out from its spot, the way it faces
	Apart = 1, -- studs kept free between two rides that stand side by side (plots 2 and 3): each moves its half away
	SignOver = 6.9, -- studs the TRAIN name's middle stands over a rocker's top (its foot 1.4 over it; 4.6 for the old board)
}

-- The coil's colours on each level (the draft's STANDS: coil, the glowing rings' colour or none, the plates')
RideStyles.CoilColours = {
	{ "#9AA2AE", nil, "#7A828E" },
	{ "#B9C2CF", nil, "#8E97A4" },
	{ "#C4CCD8", nil, "#98A0AC" },
	{ "#D2DAE4", nil, "#A2AAB4" },
	{ "#E3E9EF", nil, "#8E9BA8" },
	{ "#E8EDF2", nil, "#7F8D9B" },
	{ "#E8EDF2", "#3FE0D8", "#5A6A80" },
	{ "#FFCF2E", "#FF4FD8", "#F4EEF8" },
	{ "#FFDA3A", "#B25CFF", "#FFD23A" },
	{ "#2A3B55", "#2FE6FF", "#17233A" },
	{ "#3A2560", "#FF6A2A", "#24153C" },
	{ "#3A3060", "#FFFFFF", "#2E2550" },
} :: { { string? } }

export type TrainerShape = typeof(RideStyles.Trainer)

-- A level's own numbers, from what its model (or the ride built from it) says in its attributes, else the ones above
export type TrainerNumbers = {
	SpringLength: number,
	Radius: number,
	Wire: number,
	Swing: number,
	Side: number, -- studs it reaches each side of its axis (0: a model that does not say)
	Top: number, -- studs it stands tall (0: a model that does not say)
	Reach: number,
	OnTop: number,
	HopOn: number,
	HopArc: number,
	OffTime: number,
	OffReach: number,
	OffRise: number,
}

function RideStyles.numbers(from: Instance): TrainerNumbers
	local t = RideStyles.Trainer
	local function said(name: string, default: number): number
		local value = from:GetAttribute(name)
		return if type(value) == "number" then value else default
	end
	local pad = said("Pad", 0)
	-- (the seat's height over the floor, on a built ride; level 1's is about 11: the hop on takes longer higher up)
	local high = math.max(said("SeatHigh", 11) / 11, 1)
	local reach = math.max(t.Reach, pad + 2.4) -- (the pad is a block you walk into: past it by a body's half)
	return {
		SpringLength = said("SpringLength", t.SpringLength),
		Radius = said("CoilRadius", t.Radius),
		Wire = said("CoilWire", t.Wire),
		Swing = said("Swing", t.Swing),
		Side = said("Side", 0),
		Top = said("Top", 0),
		Reach = reach,
		OnTop = math.max(t.OnTop, pad * 0.8),
		HopOn = t.HopOn * math.sqrt(high),
		HopArc = t.HopArc * math.sqrt(high),
		OffTime = t.OffTime * math.sqrt(high),
		-- (past Reach and the 1.5 the server wants before a walk-up seats you again)
		OffReach = math.max(t.OffReach, reach + 2.5),
		OffRise = t.OffRise,
	}
end

-- The coil's pieces between a base frame (on the pad's top, its up along the coil) and a top frame (at the body's
-- underside), each a CFrame and a length (along its Z). Bent: the coil's middle follows a curve that leaves the base
-- straight up and meets the top along the top's own up, so a rocking toy bends it rather than tearing it.
export type Piece = { At: CFrame, Length: number }

function RideStyles.coil(base: CFrame, top: CFrame, radius: number?, wide: number?): { Piece }
	local t = RideStyles.Trainer
	local ring, wire = radius or t.Radius, wide or t.Wire
	local p0, p3 = base.Position, top.Position
	local reach = (p3 - p0).Magnitude / 3
	local p1, p2 = p0 + base.UpVector * reach, p3 - top.UpVector * reach
	local count = math.floor(t.Turns * t.PerTurn + 0.5)
	local points = table.create(count + 1)
	local ups = table.create(count + 1)
	for k = 0, count do
		local s = k / count
		local u = 1 - s
		local middle = p0 * (u * u * u) + p1 * (3 * u * u * s) + p2 * (3 * u * s * s) + p3 * (s * s * s)
		local turn = base:Lerp(top, s).Rotation
		local a = s * t.Turns * math.pi * 2
		points[k + 1] = middle + turn:VectorToWorldSpace(Vector3.new(math.cos(a) * ring, 0, math.sin(a) * ring))
		ups[k + 1] = turn.UpVector
	end
	local pieces: { Piece } = table.create(count)
	for k = 1, count do
		local a, b = points[k], points[k + 1]
		local length = (b - a).Magnitude
		-- (a little longer than the gap, so the outer corners of two pieces meet)
		pieces[k] = { At = CFrame.lookAt((a + b) / 2, b, ups[k]), Length = length + wire * 0.55 }
	end
	return pieces
end

return RideStyles
