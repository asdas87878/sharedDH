-- The second dive's 36 fish get the struggle and the fail docs/design/new-fish-struggles.md gives them (NULLROOM t2,
-- 2026-12-07; Hugo OKed the table): each is in that ride style by name (Shared/RideStyles) and Config.failOf gives that
-- outcome, at its own Normal length. The four restyles must match what their base fish gets today, whatever the table
-- says. tools/redzone/check.luau checks only that a style and an outcome exist; this checks which.
-- usage: rojo build -o "$TMPDIR/place.rbxl" && lune run tools/redzone/new_fish_rows.luau "$TMPDIR/place.rbxl"
local process = require("@lune/process")
local Harness = require("../index/harness")

local world = Harness.open(process.args[1] or "place.rbxl")
local ok, done = Harness.tally()
world.services.RunService = {
	IsStudio = function()
		return false
	end,
}

local Config = world.require(world.find("ReplicatedStorage.Shared.Config"))
local RideStyles = world.require(world.find("ReplicatedStorage.Shared.RideStyles"))
local AngryStyles = world.require(world.find("ReplicatedStorage.Shared.AngryStyles"))

-- the note's table: fish = { style, fail }
local TABLE = {
	HeartbeatRay = { "Glider", "Flip" },
	GutLamprey = { "Snake", "Chomp" },
	Hallucigenia = { "Crawler", "Pin" },
	GulletChimaera = { "Cruiser", "Chomp" },
	GreatSwallower = { "Bobber", "Gulp" },
	StarMinnow = { "Darter", "Throw" },
	MeteorCrab = { "Crawler", "Pin" },
	NebulaOrthocone = { "Jetter", "Wrap" },
	CometOarfish = { "Snake", "Coil" },
	EclipseManta = { "Glider", "Flip" },
	ConstellationPlesiosaur = { "Paddler", "Roll" },
	PixelFish = { "Darter", "Throw" },
	BufferingRay = { "Glider", "Flip" },
	MissingWhale = { "Galloper", "Roll" },
	LoadingEel = { "Snake", "Coil" },
	ErrorAngler = { "Bobber", "Gulp" },
	WindupMinnow = { "Bobber", "Throw" },
	BrassHorseshoeCrab = { "Crawler", "Shell" },
	ShearjawEdestus = { "Cruiser", "Chomp" },
	FurnaceLeedsichthys = { "Cruiser", "Roll" },
	MainspringNautilus = { "Jetter", "Wrap" },
	GoldFlakeFish = { "Darter", "Throw" },
	IngotCowfish = { "Bobber", "Shell" },
	SolarThresher = { "Cruiser", "Chomp" },
	SunMola = { "Bobber", "Roll" },
	MoltenDunkleosteus = { "Cruiser", "Chomp" },
	Maelstrom = { "Snake", "Coil" },
	RuneWhale = { "Galloper", "Roll" },
	Tidemare = { "Galloper", "Throw" },
	Ruinback = { "Galloper", "Roll" },
	Veilwyrm = { "Snake", "Coil" },
	Deepwhale = { "Galloper", "Roll" },
	WireShark = { "Cruiser", "Chomp" },
	WireSerpent = { "Snake", "Coil" },
	GlitchMegalodon = { "Cruiser", "Chomp" },
	GlitchMosasaur = { "Cruiser", "Chomp" },
}
local BASE = {
	WireShark = "HellfinShark",
	WireSerpent = "EmberSerpent",
	GlitchMegalodon = "Megalodon",
	GlitchMosasaur = "Mosasaurus",
}

local function got(id: string): (string, string, string)
	local fish = Config.FishById[id]
	local style = RideStyles.nameOf(id)
	return style, Config.failOf(fish, style, fish.Size.Z), AngryStyles.of(fish).Name
end

local count = 0
for id, want in TABLE do
	count += 1
	local fish = Config.FishById[id]
	ok(`{id} is a kind in Config.Fish`, fish ~= nil)
	if fish then
		local style, fail, angry = got(id)
		ok(`{id} is listed in a style by name`, RideStyles.listed(id))
		ok(`{id}: style {want[1]}`, style == want[1], style)
		ok(`{id}: fail {want[2]}`, fail == want[2], fail)
		print(`        {id}: {fish.Tier}, {math.floor(fish.Size.Z * 10 + 0.5) / 10} long, struggle {angry}`)
	end
end
ok("the table has all 36", count == 36, count)

for id, base in BASE do
	local style, fail = got(id)
	local bStyle, bFail = got(base)
	ok(`the restyle {id} keeps {base}'s style ({bStyle})`, style == bStyle, style)
	ok(`the restyle {id} keeps {base}'s fail ({bFail})`, fail == bFail, fail)
end

-- the Maelstrom's fail is a held move now, not the plain throw (f3: it went straight from Riding to Drowning)
local mFail = Config.failOf(Config.FishById.Maelstrom, "Snake", Config.FishById.Maelstrom.Size.Z)
ok("the Maelstrom's fail is held (Outcomes Time > 0)", Config.Fail.Outcomes[mFail].Time > 0, mFail)

done()
