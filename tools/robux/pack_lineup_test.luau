-- The pack lineup (Hugo, 2026-11-29: Great White 49, Xiphactinus 79, Kraken 149, Devourer 199 Robux): each pack is its
-- own once-per-player offer through the same receipt flow as the Great White, and every fish it gives is kept.
-- Run against a Rojo-built place with Lune (the offline server harness simulates Roblox, the store and time):
--   rojo build default.project.json -o $TMPDIR/place.rbxl
--   heavy lune run tools/robux/pack_lineup_test.luau $TMPDIR/place.rbxl
-- In the harness the packs after the Great White are products 112, 113 and 114 (tools/offline/servers.luau).
local Servers = require("../offline/servers")
local Harness = require("../index/harness")
local place = assert(require("@lune/process").args[1], "Pass the path to a Rojo-built place")
local ok, done = Harness.tally()

local function join(roblox: any, name: string): (any, any)
	local server = roblox.server({ NoStudio = true, Purchases = true })
	local player = server.join(name)
	roblox.pass(3)
	return server, player
end

-- How many of the tank's fish (live, or as saved) are this kind, size and colour
local function count(list: { any }, id: string, size: string, variant: string): number
	local n = 0
	for _, f in list do
		if f.Id == id and f.Size == size and f.Variant == variant then
			n += 1
		end
	end
	return n
end

-- Whether a list of fish holds every fish of a pack exactly `times` times
local function holds(list: { any }, pack: any, times: number): boolean
	for _, f in pack.Fish do
		local same = 0
		for _, g in pack.Fish do
			if g[1] == f[1] and g[2] == f[2] and g[3] == f[3] then
				same += 1
			end
		end
		if count(list, f[1], f[2], f[3]) ~= same * times then
			return false
		end
	end
	return true
end

do
	local roblox = Servers.new(place)
	local s, p = join(roblox, "lineup")
	local offers = s.Products.Sections[1].Offers
	local packs = {}
	for _, offer in offers do
		if offer.Pack then
			table.insert(packs, offer)
		end
	end
	local keys, prices = {}, {}
	for _, offer in packs do
		table.insert(keys, offer.Key)
		table.insert(prices, offer.Price)
	end
	ok(
		"the Shop's packs are Great White 49, Xiphactinus 79, Kraken 149, Devourer 199, each sold once",
		table.concat(keys, ",") == "Starter,Xiphactinus,Kraken,Devourer"
			and table.concat(prices, ",") == "49,79,149,199"
			and packs[1].Once
			and packs[2].Once
			and packs[3].Once
			and packs[4].Once,
		table.concat(keys, ",") .. " " .. table.concat(prices, ",")
	)
	local starter, xiph, kraken, devourer = packs[1], packs[2], packs[3], packs[4]
	ok(
		"the Great White's rewards are as they were",
		starter.Pack.Oxygen == 50000
			and starter.Pack.Coins == 1000000
			and starter.Pack.Boost == 3600
			and #starter.Pack.Fish == 1
			and starter.Pack.Fish[1][1] == "GreatWhite"
			and starter.Pack.Fish[1][2] == "Colossal"
			and starter.Pack.Fish[1][3] == ""
	)
	local function rewards(offer: any, oxygen: number, coins: number, minutes: number, fish: { string }): boolean
		local list = {}
		for _, f in offer.Pack.Fish do
			table.insert(list, `{f[1]}/{f[2]}/{f[3]}`)
		end
		return offer.Pack.Oxygen == oxygen
			and offer.Pack.Coins == coins
			and offer.Pack.Boost == minutes * 60
			and table.concat(list, ",") == table.concat(fish, ",")
	end
	ok(
		"the new packs give the concept's rewards, bonus fish Normal and plain",
		rewards(xiph, 250000, 5000000, 75, { "Xiphactinus/Colossal/" })
			and rewards(kraken, 1000000, 25000000, 90, { "Kraken/Colossal/", "Otodus/Normal/" })
			and rewards(
				devourer,
				4000000,
				100000000,
				120,
				{ "TheDevourer/Colossal/", "MoltenMegalodon/Normal/", "BoneLeviathan/Normal/" }
			)
	)
	local known = true
	for _, offer in packs do
		for _, f in offer.Pack.Fish do
			known = known
				and s.Config.FishById[f[1]] ~= nil
				and table.find(s.Config.SizeOrder, f[2]) ~= nil
				and (f[3] == "" or s.Config.Variant[f[3]] ~= nil)
		end
		known = known and offer.Fish == offer.Pack.Fish[1][1]
	end
	ok("every pack fish is a known kind, size and colour, and the card shows its first fish", known)
	ok(
		"the most time the server's x2 can be bought holds the Devourer's 2 hours",
		s.Config.Boost.Most >= devourer.Pack.Boost
	)

	-- the Great White bought: the others are still for sale, each to itself
	local first = s.receipt(p, starter.Id, "lineup-starter")
	roblox.pass(2)
	ok(
		"owning the Great White owns none of the others",
		first.Decision == "Granted"
			and p:GetAttribute("PackStarter")
			and not p:GetAttribute("PackXiphactinus")
			and not p:GetAttribute("PackKraken")
			and not p:GetAttribute("PackDevourer")
	)
	s.promptOnce(p, xiph.Id)
	roblox.pass(2)
	local kept = roblox.kept("lineup")
	ok(
		"the Xiphactinus prompts after the Great White, reserved under its own key",
		#s.prompts == 1
			and s.prompts[1][2] == xiph.Id
			and kept.Packs.Pending.Xiphactinus ~= nil
			and kept.Packs.Pending.Starter == nil
			and p:GetAttribute("PackPendingXiphactinus")
	)
	s.finishPrompt(p, xiph.Id, false)
	ok("cancelling it frees it again", not p:GetAttribute("PackPendingXiphactinus"))

	-- the Devourer, three fish in one receipt, given whole and saved with the receipt
	local coins = s.coins(p)
	local had = #s.tanks[p].Fish
	local big = s.receipt(p, devourer.Id, "lineup-devourer")
	roblox.pass(2)
	kept = roblox.kept("lineup")
	ok(
		"the Devourer's receipt gives all three fish, the cash and owns only the Devourer",
		big.Decision == "Granted"
			and s.coins(p) == coins + devourer.Pack.Coins
			and #s.tanks[p].Fish == had + 3
			and holds(s.tanks[p].Fish, devourer.Pack, 1)
			and p:GetAttribute("PackDevourer")
			and not p:GetAttribute("PackKraken")
			and not p:GetAttribute("PackXiphactinus")
	)
	ok(
		"the saved tank holds the three fish and the save says Devourer and Great White, nothing else",
		holds(kept.Tank.Fish, devourer.Pack, 1)
			and kept.Packs.Once.Devourer
			and kept.Packs.Once.Starter
			and not kept.Packs.Once.Kraken
			and not kept.Packs.Once.Xiphactinus
	)
	s.promptOnce(p, devourer.Id)
	local again = s.receipt(p, devourer.Id, "lineup-devourer")
	roblox.pass(2)
	ok(
		"the owned Devourer cannot prompt and its receipt again gives nothing twice",
		#s.prompts == 1
			and again.Decision == "Granted"
			and #s.tanks[p].Fish == had + 3
			and s.coins(p) == coins + devourer.Pack.Coins
	)

	-- the Kraken, two fish
	local kr = s.receipt(p, kraken.Id, "lineup-kraken")
	roblox.pass(2)
	ok(
		"the Kraken's receipt gives the Kraken and the Otodus",
		kr.Decision == "Granted"
			and #s.tanks[p].Fish == had + 5
			and holds(s.tanks[p].Fish, kraken.Pack, 1)
			and p:GetAttribute("PackKraken")
	)
	local fishNow = #s.tanks[p].Fish
	s.stop()

	-- another server: what was bought is still there, once
	s, p = join(roblox, "lineup")
	ok(
		"after a rejoin the five pack fish are in the tank once and each pack is owned by itself",
		#s.tanks[p].Fish == fishNow
			and holds(s.tanks[p].Fish, devourer.Pack, 1)
			and holds(s.tanks[p].Fish, kraken.Pack, 1)
			and p:GetAttribute("PackStarter")
			and p:GetAttribute("PackDevourer")
			and p:GetAttribute("PackKraken")
			and not p:GetAttribute("PackXiphactinus")
	)
	local late = s.receipt(p, kraken.Id, "lineup-kraken")
	roblox.pass(2)
	ok(
		"a Kraken receipt asked again on the new server gives nothing twice",
		late.Decision == "Granted" and #s.tanks[p].Fish == fishNow
	)
	s.promptOnce(p, xiph.Id)
	roblox.pass(2)
	ok("the Xiphactinus is still for sale to them", #s.prompts == 1 and s.prompts[1][2] == xiph.Id)
	ok("the lineup had no server faults", #roblox.faults == 0, roblox.faults[1])
end

done()
