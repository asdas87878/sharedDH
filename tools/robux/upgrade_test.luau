-- The Robux upgrades' purchases, offline (paid-upgrade, 2026-11-29): the seahorse's levels and the tank's stages bought
-- with Robux on the game's own PurchaseService, PackService, SaveService and ProfileStore, on stand-in servers that share
-- one store and one clock (tools/offline/servers.luau). The trainer and the tank are stand-ins there; their cash
-- upgrade is refused exactly as TrainService and AquariumService refuse it (PackService.upgradeHeld).
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/robux/upgrade_test.luau $TMPDIR/place.rbxl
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

-- the last thing the Purchase remote told this player
local function told(s: any, p: any): (any, any, any)
	for i = #s.told, 1, -1 do
		local row = s.told[i]
		if row[1] == p then
			return row[2], row[3], row[4]
		end
	end
	return nil
end

local function level(s: any, p: any): number
	return s.levels[p] or 1
end

-- The prices: Products' upgrades are Config's Robux prices, level by level, and every level that has one has a product
do
	local roblox = Servers.new(place)
	local s = join(roblox, "prices")
	local Config, Products = s.Config, s.Products
	local same = true
	for n = 2, #Config.Train.Levels do
		local offer = Products.upgrade("Seahorse", n)
		same = same and offer ~= nil and offer.Price == Config.Train.Robux[n] and offer.Gives == "Seahorse"
	end
	for n = 1, #Config.PlotUpgrades.Stages do
		local offer = Products.upgrade("Plot", n)
		same = same and offer ~= nil and offer.Price == Config.PlotUpgrades.Robux[n] and offer.Gives == "Plot"
	end
	ok("every seahorse level and tank stage is a product at Config's Robux price", same)
	ok(
		"no product for level 1 or past the top",
		Products.upgrade("Seahorse", 1) == nil
			and Products.upgrade("Seahorse", #Config.Train.Levels + 1) == nil
			and Products.upgrade("Plot", 0) == nil
	)
	ok("a receipt's product id finds its upgrade", Products.byId(205) == Products.upgrade("Seahorse", 5))
	s.stop()
end

-- The seahorse: a purchase, the cash race, a second ask, a duplicate receipt, a cancellation
do
	local roblox = Servers.new(place)
	local s, p = join(roblox, "seahorse")
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(0.15)
	ok(
		"the hold is saved before Roblox's prompt opens",
		#s.prompts == 0
			and p:GetAttribute("PackPendingUpgradeSeahorse") == true
			and roblox.kept("seahorse").Packs.Pending.UpgradeSeahorse ~= nil
	)
	roblox.pass(2)
	ok(
		"the prompt is the next level's product, the hold saved as opened",
		#s.prompts == 1
			and s.prompts[1][2] == 202
			and roblox.kept("seahorse").Packs.Pending.UpgradeSeahorse.Opened == true
			and roblox.kept("seahorse").Packs.Pending.UpgradeSeahorse.Id == 202
	)
	ok("the cash upgrade is refused while the prompt is open", s.cashUp(p, "Seahorse") == "Buying" and level(s, p) == 1)
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(1)
	local what, kind, why = told(s, p)
	ok(
		"a second Robux ask opens no second prompt",
		#s.prompts == 1 and what == "UpgradeNo" and kind == "Seahorse" and why == "Buying"
	)
	s.finishPrompt(p, 202, true)
	ok("closing the prompt with OK keeps the hold until the receipt", s.cashUp(p, "Seahorse") == "Buying")
	local receipt = s.receipt(p, 202, "sea-1")
	roblox.pass(2)
	ok(
		"the receipt gives level 2 and ends the hold",
		receipt.Decision == "Granted"
			and level(s, p) == 2
			and p:GetAttribute("PackPendingUpgradeSeahorse") == nil
			and roblox.kept("seahorse").Packs.Pending.UpgradeSeahorse == nil
			and roblox.kept("seahorse").Trainer == 2
	)
	local again = s.receipt(p, 202, "sea-1")
	roblox.pass(2)
	ok("the same receipt again gives nothing more", again.Decision == "Granted" and level(s, p) == 2)

	s.promptUpgrade(p, "Seahorse")
	roblox.pass(2)
	ok("the next ask is level 3's product", #s.prompts == 2 and s.prompts[2][2] == 203)
	s.finishPrompt(p, 203, false)
	ok(
		"a cancelled prompt ends the hold and cash can buy again",
		p:GetAttribute("PackPendingUpgradeSeahorse") == nil and s.cashUp(p, "Seahorse") == nil and level(s, p) == 3
	)
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(2)
	ok("after a cash upgrade the next ask is level 4's product", #s.prompts == 3 and s.prompts[3][2] == 204)
	s.finishPrompt(p, 204, false)
	roblox.pass(1)
	ok("the seahorse had no server faults", #roblox.faults == 0, roblox.faults[1])
	s.stop()
end

-- Reconnects: a prompt left open survives a new server, one that never opened does not; a hold ends after its time
do
	local roblox = Servers.new(place)
	local s, p = join(roblox, "rejoin")
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(0.15)
	s.stop()
	s, p = join(roblox, "rejoin")
	ok(
		"a hold whose prompt never opened is gone after a rejoin",
		p:GetAttribute("PackPendingUpgradeSeahorse") == nil and s.cashUp(p, "Seahorse") == nil and level(s, p) == 2
	)
	roblox.pass(2)
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(2)
	ok("the prompt is level 3's", #s.prompts == 1 and s.prompts[1][2] == 203)
	s.finishPrompt(p, 203, true)
	s.stop()

	s, p = join(roblox, "rejoin")
	ok(
		"an opened prompt's hold comes back on a new server, the level with it",
		p:GetAttribute("PackPendingUpgradeSeahorse") == true and level(s, p) == 2
	)
	ok("so cash still can't take its level there", s.cashUp(p, "Seahorse") == "Buying")
	local receipt = s.receipt(p, 203, "rejoin-1")
	roblox.pass(2)
	ok(
		"the receipt on the new server gives the level and ends the hold",
		receipt.Decision == "Granted" and level(s, p) == 3 and p:GetAttribute("PackPendingUpgradeSeahorse") == nil
	)

	s.promptUpgrade(p, "Seahorse")
	roblox.pass(2)
	s.finishPrompt(p, 204, true)
	roblox.pass(s.Config.PaidUpgrade.Hold + 1)
	ok(
		"a hold whose receipt never came ends after PaidUpgrade.Hold",
		p:GetAttribute("PackPendingUpgradeSeahorse") == nil and s.cashUp(p, "Seahorse") == nil and level(s, p) == 4
	)
	local late = s.receipt(p, 204, "rejoin-late")
	roblox.pass(2)
	ok("a receipt after that is still honoured: one level up", late.Decision == "Granted" and level(s, p) == 5)
	s.stop()
	s, p = join(roblox, "rejoin")
	ok("the level bought is saved", level(s, p) == 5 and p:GetAttribute("PackPendingUpgradeSeahorse") == nil)
	ok("reconnects had no server faults", #roblox.faults == 0, roblox.faults[1])
	s.stop()
end

-- Receipts without a hold, and the top
do
	local roblox = Servers.new(place)
	local s, p = join(roblox, "edges")
	local Config = s.Config
	local stray = s.receipt(p, 207, "edges-1")
	roblox.pass(2)
	ok(
		"a receipt with no hold gives one level up from where the player is",
		stray.Decision == "Granted" and level(s, p) == 2
	)
	s.levels[p] = #Config.Train.Levels
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(1)
	local _, _, why = told(s, p)
	ok("at the top level there is nothing to prompt", why == "Top" and #s.prompts == 0)
	local before = s.coins(p)
	local top = s.receipt(p, 212, "edges-2")
	roblox.pass(2)
	ok(
		"a receipt at the top pays the original Robux cash fallback",
		top.Decision == "Granted"
			and level(s, p) == #Config.Train.Levels
			and s.coins(p) == before + 500000000000000000
			and Config.Train.Levels[12].Price == 80000000000000
	)
	s.levels[p] = 3
	s.onSale = false
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(2)
	local _, _, offSale = told(s, p)
	ok(
		"a product Roblox has off sale opens nothing and keeps no hold",
		offSale == "Sale" and #s.prompts == 0 and p:GetAttribute("PackPendingUpgradeSeahorse") == nil
	)
	s.onSale = true
	s.Products.upgrade("Seahorse", 4).Id = 0
	s.promptUpgrade(p, "Seahorse")
	roblox.pass(1)
	local _, _, soon = told(s, p)
	ok("a level whose product has no Id yet says Sale", soon == "Sale" and #s.prompts == 0)
	ok("edges had no server faults", #roblox.faults == 0, roblox.faults[1])
	s.stop()
end

-- The tank: the same, on its own hold
do
	local roblox = Servers.new(place)
	local s, p = join(roblox, "tank")
	s.promptUpgrade(p, "Seahorse")
	s.promptUpgrade(p, "Plot")
	roblox.pass(2)
	local stages = s.Config.PlotUpgrades.Stages
	ok(
		"one prompt at a time: the tank's ask waits for the seahorse's",
		#s.prompts == 1 and select(3, told(s, p)) == "Buying" and p:GetAttribute("PackPendingUpgradePlot") == nil
	)
	s.finishPrompt(p, 202, false)
	s.promptUpgrade(p, "Plot")
	roblox.pass(2)
	ok(
		"the tank's prompt is stage 1's product; its cash upgrade is held, the seahorse's is not",
		#s.prompts == 2
			and s.prompts[2][2] == 301
			and s.cashUp(p, "Plot") == "Buying"
			and s.tanks[p].Stage == 0
			and s.cashUp(p, "Seahorse") == nil
	)
	s.finishPrompt(p, 301, true)
	local receipt = s.receipt(p, 301, "tank-1")
	roblox.pass(2)
	ok(
		"the receipt gives stage 1 and it is saved",
		receipt.Decision == "Granted"
			and s.tanks[p].Stage == 1
			and roblox.kept("tank").Tank.Stage == 1
			and p:GetAttribute("PackPendingUpgradePlot") == nil
	)
	local again = s.receipt(p, 301, "tank-1")
	roblox.pass(2)
	ok("the same receipt again gives nothing more", again.Decision == "Granted" and s.tanks[p].Stage == 1)
	s.promptUpgrade(p, "Plot")
	roblox.pass(2)
	s.finishPrompt(p, 302, true)
	s.stop()
	s, p = join(roblox, "tank")
	ok(
		"after a rejoin the stage is back and the open prompt still holds the cash upgrade",
		s.tanks[p].Stage == 1 and s.cashUp(p, "Plot") == "Buying"
	)
	s.receipt(p, 302, "tank-2")
	roblox.pass(2)
	local second = s.tanks[p].Stage == 2 and p:GetAttribute("PackPendingUpgradePlot") == nil
	s.tanks[p].Stage = #stages
	local before = s.coins(p)
	local top = s.receipt(p, 305, "tank-3")
	roblox.pass(2)
	ok(
		"stage 2 given; a capped receipt uses the original Robux cash fallback",
		second
			and top.Decision == "Granted"
			and s.coins(p) == before + 1000000000000
			and stages[5].Price == 300000000000
			and s.tanks[p].Stage == #stages
	)
	ok("the tank had no server faults", #roblox.faults == 0, roblox.faults[1])
	s.stop()
end

-- The cash a capped receipt pays is the quote the product was sold with (the coin prices of the release that made the
-- products, 2026-11-29). Any level or stage whose coin price has moved since must carry that quote as CoinFallback.
print("The fallbacks")
do
	local roblox = Servers.new(place)
	local s = join(roblox, "fallbacks")
	local Config = s.Config
	local SOLD_AT = {
		Seahorse = { 0, 15000, 250000, 4000000, 80000000, 2.5e9, 75e9, 3e12, 60e12, 1.2e15, 25e15, 500e15 },
		Plot = { 1e6, 30e6, 1e9, 30e9, 1e12 },
	}
	local rows = { Seahorse = Config.Train.Levels, Plot = Config.PlotUpgrades.Stages }
	for kind, quotes in SOLD_AT do
		local bad = {}
		for i, row in rows[kind] do
			local pays = row.CoinFallback or row.Price
			if pays ~= quotes[i] then
				table.insert(bad, `{i}: pays {pays}, sold at {quotes[i]}`)
			end
		end
		ok(`every {kind} row pays its original quote at the top`, #bad == 0 and #rows[kind] == #quotes, bad[1])
	end
	s.stop()
end

done()
