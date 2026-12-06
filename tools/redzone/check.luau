-- The red zone for every fish, checked offline (NULLROOM f2, 2026-12-06): a fish too strong for you goes red the same
-- way on every land, 1 to 15, because RideService decides it by what the fish needs (Config.strained(needOf(w), max)),
-- never by its land. What a fish must have for that to work, and what this checks for every fish in Config.Fish:
--   a Config.OxygenBase row        with none, Config.requiredOf says 1: the fish is never too strong, never red
--   a style in Shared/RideStyles    with none it falls back to Cruiser silently: the angry pulse (AngryStyles.of) and
--                                   the fail outcome (Config.failOf's ByStyle) are a shark's, whatever the body
--   an outcome from Config.failOf    what it does to you at 0 (eaten, thrown, rolled ...)
-- and the red-fish-in-a-row seconds (Oxygen.StrainTime, RedTimes) are the same numbers whatever the land.
-- Every fish must pass in full. A NEW fish (the partner's 36, by name with or without "Trial", see NEW below; or any
-- of land 11 or later) must also be in a ride style by name; for lands 1 to 10 that is only listed.
-- usage: rojo build -o "$TMPDIR/place.rbxl" && lune run tools/redzone/check.luau "$TMPDIR/place.rbxl"
local process = require("@lune/process")
local Harness = require("../index/harness")

local world = Harness.open(process.args[1] or "place.rbxl")
local ok, done = Harness.tally()
-- (Config asks RunService:IsStudio() as it loads, for Studio-only switches: offline it is a live game, no switches)
world.services.RunService = {
	IsStudio = function()
		return false
	end,
}

local Config = world.require(world.find("ReplicatedStorage.Shared.Config"))
local RideStyles = world.require(world.find("ReplicatedStorage.Shared.RideStyles"))
local AngryStyles = world.require(world.find("ReplicatedStorage.Shared.AngryStyles"))

print("red fish in a row: the same seconds on every land")
local want = { Config.Oxygen.StrainTime }
for _, s in Config.Oxygen.RedTimes do
	table.insert(want, s)
end
for run = 1, #want + 2 do
	local expect = want[math.min(run, #want)]
	ok(
		string.format(
			"the %d%s red fish in a row empties the meter in %.2f s",
			run,
			if run == 1 then "st" else "th",
			expect
		),
		math.abs(Config.strainSeconds(run) - expect) < 1e-6,
		Config.strainSeconds(run)
	)
end

-- (the check itself: a made-up land-11 fish with no rows anywhere is caught, and is never red)
do
	local base = Config.Fish[1]
	local ghost = table.clone(base)
	ghost.Id = "RedZoneGhost"
	ghost.Home = 11
	ok("self-check: a fish with no OxygenBase row is caught", Config.OxygenBase[ghost.Id] == nil)
	ok("self-check: ... and it needs 1, so it never goes red", Config.requiredOf(ghost, "Normal", "") == 1)
	ok("self-check: a fish in no ride style is caught", not RideStyles.listed(ghost.Id))
	table.clear(world.warnings) -- (requiredOf's warning for the ghost)
end

-- The partner's 36 new fish (docs/design/new-fish-log.md, docs/design/new-fish-struggles.md), whatever Id and land
-- they end up with in the game (with or without the "Trial" of their folders)
local NEW = {}
for _, name in
	{
		"Maelstrom",
		"RuneWhale",
		"Tidemare",
		"Ruinback",
		"Veilwyrm",
		"Deepwhale",
		"WireShark",
		"WireSerpent",
		"GlitchMegalodon",
		"GlitchMosasaur",
		"GutLamprey",
		"Hallucigenia",
		"GulletChimaera",
		"GreatSwallower",
		"StarMinnow",
		"MeteorCrab",
		"NebulaOrthocone",
		"CometOarfish",
		"PixelFish",
		"BufferingRay",
		"MissingWhale",
		"WindupMinnow",
		"BrassHorseshoeCrab",
		"ShearjawEdestus",
		"FurnaceLeedsichthys",
		"GoldFlakeFish",
		"IngotCowfish",
		"SolarThresher",
		"SunMola",
		"HeartbeatRay",
		"EclipseManta",
		"ConstellationPlesiosaur",
		"LoadingEel",
		"ErrorAngler",
		"MainspringNautilus",
		"MoltenDunkleosteus",
	}
do
	NEW[name] = true
	NEW["Trial" .. name] = true
end

local newLands, oldLands = 0, 0
local fallback: { string } = {}
for _, fish in Config.Fish do
	local new = fish.Home > 10 or NEW[fish.Id] == true
	if new then
		newLands += 1
	else
		oldLands += 1
	end
	local tag = string.format("%s (land %d, %s)", fish.Id, fish.Home, fish.Tier)
	ok(tag .. ": has a Config.OxygenBase row", Config.OxygenBase[fish.Id] ~= nil)
	local need = Config.requiredOf(fish, "Normal", "")
	ok(
		tag .. ": too strong one under its need, held at it",
		Config.strained(need, need - 1) and not Config.strained(need, need),
		need
	)
	local at = Config.angryAt(fish)
	ok(tag .. ": its red part starts inside the meter", at > 0 and at < 1, at)
	local style = AngryStyles.of(fish)
	ok(tag .. ": has an angry style", style ~= nil and type(style.Name) == "string")
	local outcome = Config.failOf(fish, RideStyles.nameOf(fish.Id), fish.Size.Z)
	ok(tag .. ": has a fail outcome", Config.Fail.Outcomes[outcome] ~= nil, outcome)
	if new then
		ok(tag .. ": is in a ride style by name", RideStyles.listed(fish.Id))
	elseif not RideStyles.listed(fish.Id) then
		table.insert(fallback, fish.Id)
	end
end
print(string.format("%d fish of lands 1-10, %d new (the partner's 36, or land 11 or later)", oldLands, newLands))
if newLands == 0 then
	print("  (none of the new fish is in the game yet: the checks above are ready for them)")
end
if #fallback > 0 then
	print("  lands 1-10 on the Cruiser fallback (not a fail): " .. table.concat(fallback, ", "))
end
for _, w in world.warnings do
	print("  warn: " .. w)
end
done()
