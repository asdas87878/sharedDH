-- The second dive's 36 kinds, checked offline (NULLROOM m2, 2026-12-06): each is in Config.Fish in its land with its
-- rarity, has its own FishStats row (speed, archetypes) and OxygenBase, breaks props only as a Tank or Breaker, has an
-- icon in UI.FishIcons, is in the Index with Config.SecondDive.On 1 and nowhere (Reach -1, out of the Index) with it 0.
-- Prints each land's kinds with what a Normal plain one needs, its sale and its speed, beside the Underworld's.
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/creatures/second_dive_fish_check.luau $TMPDIR/place.rbxl
local process = require("@lune/process")
local Harness = require("../index/harness")

local LANDS = {
	[11] = {
		GutLamprey = "Rare",
		Hallucigenia = "Epic",
		GulletChimaera = "Legendary",
		HeartbeatRay = "Legendary",
		GreatSwallower = "Mythic",
		Veilwyrm = "Mythic",
		Deepwhale = "Mythic",
	},
	[12] = {
		StarMinnow = "Rare",
		MeteorCrab = "Epic",
		NebulaOrthocone = "Legendary",
		EclipseManta = "Legendary",
		CometOarfish = "Mythic",
		ConstellationPlesiosaur = "Mythic",
		RuneWhale = "Mythic",
		Tidemare = "Mythic",
	},
	[13] = {
		PixelFish = "Rare",
		WireShark = "Epic",
		LoadingEel = "Epic",
		BufferingRay = "Legendary",
		ErrorAngler = "Legendary",
		WireSerpent = "Legendary",
		GlitchMegalodon = "Legendary",
		GlitchMosasaur = "Legendary",
		MissingWhale = "Mythic",
	},
	[14] = {
		WindupMinnow = "Rare",
		BrassHorseshoeCrab = "Epic",
		ShearjawEdestus = "Legendary",
		MainspringNautilus = "Legendary",
		FurnaceLeedsichthys = "Mythic",
		Maelstrom = "Mythic",
	},
	[15] = {
		GoldFlakeFish = "Rare",
		IngotCowfish = "Epic",
		SolarThresher = "Legendary",
		SunMola = "Mythic",
		MoltenDunkleosteus = "Mythic",
		Ruinback = "Mythic",
	},
}

-- the second dive's giants (Config.Props.GiantVolumeSecond): the four biggest
local GIANTS = { SunMola = true, SolarThresher = true, GlitchMegalodon = true, Veilwyrm = true }

local function load(on: number)
	local world = Harness.open(process.args[1] or "place.rbxl")
	world.services.RunService = {
		IsStudio = function()
			return false
		end,
	}
	local module = world.find("ReplicatedStorage.Shared.Config")
	local source = module.Source
	-- (it sets the switch itself, so it runs the same on a place built with it 0 or 1)
	local at, stop = string.find(source, "Config.SecondDive = {\n\tOn = %d+,")
	assert(at and stop, "Config.SecondDive's On line moved: update this check")
	module.Source = string.sub(source, 1, at - 1)
		.. `Config.SecondDive = \{\n\tOn = {on},`
		.. string.sub(source, stop + 1)
	return world,
		world.require(module),
		world.require(world.find("StarterPlayer.StarterPlayerScripts.Client.UI.FishIcons"))
end

local ok, done = Harness.tally()

-- switch off: none of the 36 anywhere
do
	local _, Config = load(0)
	local seen, out = 0, true
	for _, kinds in LANDS do
		for id in kinds do
			local fish = Config.FishById[id]
			seen += if fish then 1 else 0
			out = out and fish ~= nil and fish.Reach < 0 and not Config.inIndex(fish)
		end
	end
	ok("off: all 36 are known kinds", seen == 36, seen)
	ok("off: every one is kept out of the herd and the Index", out)
	ok("off: the Index still has ten lands", Config.indexLands() == 10, Config.indexLands())
end

-- switch on
local world, Config, FishIcons = load(1)
local count = 0
for land = 11, 15 do
	local kinds = LANDS[land]
	local ids = {}
	for id in kinds do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Config.requiredOf(Config.FishById[a], "Normal", "") < Config.requiredOf(Config.FishById[b], "Normal", "")
	end)
	print(`land {land}:`)
	for _, id in ids do
		count += 1
		local fish = Config.FishById[id]
		local stat = Config.FishStats[id]
		ok(`{id}: lives in land {land}`, fish.Home == land, fish.Home)
		ok(`{id}: is {kinds[id]}`, fish.Tier == kinds[id], fish.Tier)
		ok(
			`{id}: swims (Reach 0 or more) and is in the Index`,
			fish.Reach >= 0 and Config.inIndex(fish) and Config.inIndexSet(fish)
		)
		ok(`{id}: has its own speed`, stat ~= nil and type(stat.Speed) == "number")
		ok(`{id}: has its own Oxygen base`, type(Config.OxygenBase[id]) == "number")
		local tough = string.find(fish.Archetype, "Tank") ~= nil or string.find(fish.Archetype, "Breaker") ~= nil
		local giant = GIANTS[id] == true
		ok(
			`{id}: breaks props wild only as a Tank, a Breaker or one of the four giants`,
			Config.breaks(fish) == (tough or giant),
			fish.Archetype
		)
		ok(`{id}: has an icon`, FishIcons.Icons[id] ~= nil and FishIcons.Icons[id].Page == 4)
		local need = Config.requiredOf(fish, "Normal", "")
		print(
			string.format(
				"  %-24s %-9s need %7.2fB  sale %10s  income %8s/s  speed %5.1f  %s",
				id,
				fish.Tier,
				need / 1e9,
				tostring(Config.sellOf(fish, "Normal", "")),
				tostring(Config.incomeOf(fish, "Normal", "")),
				Config.speedOf(fish, ""),
				fish.Archetype
			)
		)
	end
	ok(`land {land}: the Index's set is these {#ids}`, #Config.indexSet(land) == #ids, #Config.indexSet(land))
end
ok("36 kinds checked", count == 36, count)

-- the herd's pool for each land (lands 2-10 only measured, for comparison), as FishService's pool() and pick() build it (Config.ZoneMix by rarity, then each kind
-- by Config.ReachWeight for how far it is from home): every rarity of the land's mix has kinds, and the share each kind
-- turns up at
local mostStrays = 0
for land = 2, 15 do
	local byTier = {}
	for _, fish in Config.Fish do
		local away = land - fish.Home
		if away >= 0 and away <= fish.Reach then
			local weight = Config.ReachWeight[away + 1] or 0
			if weight > 0 then
				byTier[fish.Tier] = byTier[fish.Tier] or {}
				table.insert(byTier[fish.Tier], { id = fish.Id, home = fish.Home, weight = weight })
			end
		end
	end
	local mix = Config.ZoneMix[land]
	local total = 0
	for tier, share in mix do
		ok(`land {land}: its mix's {tier} has kinds to swim`, byTier[tier] ~= nil)
		total += if byTier[tier] then share else 0
	end
	local shares, strays = {}, 0
	for tier, options in byTier do
		local sum = 0
		for _, o in options do
			sum += o.weight
		end
		for _, o in options do
			local share = (mix[tier] or 0) / total * o.weight / sum
			if o.home == land then
				table.insert(shares, string.format("%s %.0f%%", o.id, share * 100))
			else
				strays += share
			end
		end
	end
	table.sort(shares)
	if land <= 10 then
		mostStrays = math.max(mostStrays, strays)
	else
		print(
			string.format("land %d's herd: %s; from other lands %.0f%%", land, table.concat(shares, ", "), strays * 100)
		)
		if strays > mostStrays + 0.005 then
			-- (not a failure: the usual Reach 2 brings the lands before's kinds; a land with few Legendaries of its
			-- own gets more of them: a call for Hugo, in the Handoff)
			print(
				string.format(
					"  NOTE  land %d: %.0f%% from other lands, over lands 2-10's most (%.0f%%)",
					land,
					strays * 100,
					mostStrays * 100
				)
			)
		end
	end
end
ok("on: the Index has fifteen lands", Config.indexLands() == 15, Config.indexLands())
-- each land's cheapest and dearest need (a Normal plain one of its own kinds in the herd), lands 1-15: where one land
-- overlaps the next
for land = 1, 15 do
	local low, high = math.huge, 0
	for _, fish in Config.indexKinds(land) do
		if Config.inIndexSet(fish) then
			local need = Config.requiredOf(fish, "Normal", "")
			low, high = math.min(low, need), math.max(high, need)
		end
	end
	print(string.format("land %2d needs %s to %s", land, Config.shortNumber(low), Config.shortNumber(high)))
end
print("the Underworld (land 10), for comparison:")
for _, fish in Config.indexKinds(10) do
	print(
		string.format(
			"  %-24s %-9s need %7.2fB  speed %5.1f",
			fish.Id,
			fish.Tier,
			Config.requiredOf(fish, "Normal", "") / 1e9,
			Config.speedOf(fish, "")
		)
	)
end
ok("no warnings", #world.warnings == 0, table.concat(world.warnings, " | "))
done()
