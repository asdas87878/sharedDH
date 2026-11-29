--!strict
-- What the Shop sells for Robux (UI review 1, the user, 2026-11-22: the Shop is its own screen, laid out as the
-- reference's: one scrolling list of offers in sections). Ids come from Roblox (tools/robux/setup.py). The Shop shows
-- SOON until an offer has an Id and a server grant (Products.onSale). The client reads the charged price from Roblox
-- and asks it for the prompt. PurchaseService grants products and checks pass ownership.
-- The Oxygen and Cash packs' amounts and prices are the fixed ladder (the user, 2026-11-23: "Yes, show all": every pack
-- shown to everyone, none locked; docs/design/money.md, "Selling"). Price is what to set on the Roblox site.
--   Gives: what the server gives for it, "Coins" or "Oxygen" (max Oxygen, for good); Amount: how much, a whole number
--   Kind: "Product" (bought again and again) or "Pass" (bought once, kept)
--   Look: the card's colours, a name in Products.Looks
--   Picture: a name in UI.Kit's Textures, or nil for the card's big word (Big)
-- The sections run in this order down the Shop, the reference's (featured, packs, passes, then the boosts by size).
-- Featured has no offers of its own: it shows the one Oxygen pack that fits the player now (Pick; UI.ShopScreen says by
-- what rule).
-- "Oxygen" and "Cash" are what the stat rows' plus buttons open (StallController finds them by these titles).
--   Gives "Pack": a bundle (Pack), all of it in one receipt; Once: sold once an account, its button then says OWNED
--   Gives "DoubleOxygen": a pass, for good (PackService.oxygenMult)
--   Hidden: not shown (nothing is decided for it yet). A pack (Gives "Pack") whose Id is still 0 is not shown either,
--   only in Studio's ShopPreview (UI.ShopScreen)
local Products = {}

export type Pack = {
	Oxygen: number,
	Coins: number,
	Fish: { { string } }, -- each { id, size, colour }
	Boost: number, -- seconds of the server's x2
}

export type Offer = {
	Key: string,
	Name: string,
	Kind: string,
	Id: number,
	Price: number, -- Robux, shown until Roblox has told the product's own price
	Gives: string?, -- "Coins" or "Oxygen"
	Amount: number?, -- how much of it
	Look: string,
	Picture: string?,
	Big: string?,
	Pack: Pack?,
	Once: boolean?,
	Hidden: boolean?,
	Fish: string?, -- the card's picture is this fish
	Line: string?, -- one short line under the name: what it does, only what is true
}

-- Colour: its title's (white without). Rail: its picture on the Shop's rail, a Kit texture or a big word.
-- Pick: the section whose pack for this player it shows
export type Section = {
	Title: string,
	Wide: boolean,
	Colour: Color3?,
	Rail: string,
	Pick: string?,
	Offers: { Offer },
}

-- The card colours: { top, bottom } of the gradient, vivid as the reference's
Products.Looks = {
	Gold = { Color3.fromRGB(255, 214, 72), Color3.fromRGB(255, 132, 24) },
	Sky = { Color3.fromRGB(96, 214, 255), Color3.fromRGB(36, 116, 236) },
	Berry = { Color3.fromRGB(255, 108, 176), Color3.fromRGB(196, 40, 120) },
	Grape = { Color3.fromRGB(190, 120, 255), Color3.fromRGB(110, 54, 220) },
	Lime = { Color3.fromRGB(150, 245, 80), Color3.fromRGB(40, 176, 60) },
	Sea = { Color3.fromRGB(70, 236, 214), Color3.fromRGB(16, 150, 170) },
}

Products.Sections = {
	{
		Title = "Packs",
		Wide = true,
		Rail = "Shop",
		Offers = {
			{
				-- The Great White remodel, +50K Oxygen, +$1M and an hour of x2 for the server.
				Key = "Starter",
				Name = "Great White Pack",
				Kind = "Product",
				Gives = "Pack",
				Once = true,
				Id = 3736313285,
				Price = 49,
				Pack = { Oxygen = 50_000, Coins = 1_000_000, Fish = { { "GreatWhite", "Colossal", "" } }, Boost = 3600 },
				Look = "Gold",
				Fish = "GreatWhite",
				Line = "Colossal Great White, +50K Oxygen, +$1M, 1 hour x2 Oxygen and Cash for the whole server",
			},
			-- The pack lineup (Hugo, 2026-11-29: 49 / 79 / 149 / 199 Robux, in this order; the rewards are the concept's,
			-- docs/design/starter-packs.md). Each is its own once-only pack: its own Key, so its own "Pack" .. Key mark.
			-- The bonus fish are Normal and plain (Hugo: their size and colour were open). The heroes' ride requirements
			-- are the fish's own (Config), not changed: each pack's Oxygen is below what its hero needs to be ridden.
			-- Not shown in the Shop while their Id is 0 (ShopScreen; tools/robux/setup.py --only packs sets them up).
			{
				Key = "Xiphactinus",
				Name = "Xiphactinus Pack",
				Kind = "Product",
				Gives = "Pack",
				Once = true,
				Id = 3737614150,
				Price = 79,
				Pack = {
					Oxygen = 250_000,
					Coins = 5_000_000,
					Fish = { { "Xiphactinus", "Colossal", "" } },
					Boost = 4500,
				},
				Look = "Sea",
				Fish = "Xiphactinus",
				Line = "Colossal Xiphactinus, +250K Oxygen, +$5M, 75 minutes x2 Oxygen and Cash for the whole server",
			},
			{
				Key = "Kraken",
				Name = "Kraken Pack",
				Kind = "Product",
				Gives = "Pack",
				Once = true,
				Id = 3737614156,
				Price = 149,
				Pack = {
					Oxygen = 1_000_000,
					Coins = 25_000_000,
					Fish = { { "Kraken", "Colossal", "" }, { "Otodus", "Normal", "" } },
					Boost = 5400,
				},
				Look = "Grape",
				Fish = "Kraken",
				Line = "Colossal Kraken and an Otodus, +1M Oxygen, +$25M, 90 minutes x2 Oxygen and Cash for the whole server",
			},
			{
				Key = "Devourer",
				Name = "Devourer Pack",
				Kind = "Product",
				Gives = "Pack",
				Once = true,
				Id = 3737614169,
				Price = 199,
				Pack = {
					Oxygen = 4_000_000,
					Coins = 100_000_000,
					Fish = {
						{ "TheDevourer", "Colossal", "" },
						{ "MoltenMegalodon", "Normal", "" },
						{ "BoneLeviathan", "Normal", "" },
					},
					Boost = 7200,
				},
				Look = "Berry",
				Fish = "TheDevourer",
				Line = "Colossal The Devourer, a Molten Megalodon and a Bone Leviathan, +4M Oxygen, +$100M, 2 hours x2 Oxygen and Cash for the whole server",
			},
			{
				Key = "Exclusive",
				Hidden = true,
				Name = "Exclusive",
				Kind = "Product",
				Id = 0,
				Price = 0,
				Look = "Grape",
				Picture = "Shop",
			},
		},
	},
	{
		Title = "Featured",
		Wide = true,
		Colour = Color3.fromRGB(255, 214, 72),
		Rail = "★",
		Pick = "Oxygen",
		Offers = {},
	},
	{
		Title = "Passes",
		Wide = true,
		Rail = "x2",
		Offers = {
			{
				Key = "DoubleOxygen",
				Name = "Double Oxygen",
				Kind = "Pass",
				Gives = "DoubleOxygen",
				Line = "x2 Oxygen from your seahorse, for good",
				Id = 2099088036,
				Price = 249,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "DoubleLuck",
				Hidden = true,
				Name = "Double Luck",
				Kind = "Pass",
				Id = 0,
				Price = 0,
				Look = "Lime",
				Big = "x2",
			},
		},
	},
	{
		Title = "Oxygen",
		Wide = false,
		Rail = "Oxygen",
		Colour = Color3.fromRGB(96, 224, 255),
		Offers = {
			{
				Key = "Oxygen1",
				Name = "Small Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 50_000,
				Id = 3736313308,
				Price = 59,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "Oxygen2",
				Name = "Medium Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 500_000,
				Id = 3736313324,
				Price = 149,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "Oxygen3",
				Name = "Big Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 5_000_000,
				Id = 3736313342,
				Price = 349,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "Oxygen4",
				Name = "Huge Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 60_000_000,
				Id = 3736313357,
				Price = 699,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "Oxygen5",
				Name = "Giant Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 800_000_000,
				Id = 3736313373,
				Price = 1199,
				Look = "Sea",
				Picture = "Oxygen",
			},
			{
				Key = "Oxygen6",
				Name = "Colossal Tank",
				Kind = "Product",
				Gives = "Oxygen",
				Amount = 10_000_000_000,
				Id = 3736313391,
				Price = 2249,
				Look = "Sea",
				Picture = "Oxygen",
			},
		},
	},
	{
		Title = "Cash",
		Wide = false,
		Rail = "Cash",
		Colour = Color3.fromRGB(120, 255, 96),
		Offers = {
			{
				Key = "Cash1",
				Name = "Handful of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 1_000_000,
				Id = 3736313409,
				Price = 49,
				Look = "Lime",
				Picture = "Cash",
			},
			{
				Key = "Cash2",
				Name = "Pile of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 25_000_000,
				Id = 3736313425,
				Price = 99,
				Look = "Lime",
				Picture = "Cash",
			},
			{
				Key = "Cash3",
				Name = "Bag of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 1_000_000_000,
				Id = 3736313446,
				Price = 199,
				Look = "Lime",
				Picture = "Cash",
			},
			{
				Key = "Cash4",
				Name = "Crate of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 50_000_000_000,
				Id = 3736313460,
				Price = 399,
				Look = "Lime",
				Picture = "Cash",
			},
			{
				Key = "Cash5",
				Name = "Chest of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 2_000_000_000_000,
				Id = 3736313476,
				Price = 699,
				Look = "Lime",
				Picture = "Cash",
			},
			{
				Key = "Cash6",
				Name = "Vault of Cash",
				Kind = "Product",
				Gives = "Coins",
				Amount = 75_000_000_000_000,
				Id = 3736313485,
				Price = 1299,
				Look = "Lime",
				Picture = "Cash",
			},
		},
	},
} :: { Section }

-- Claim x3 in the Welcome back window (Hugo, 2026-11-25: 29 Robux; docs/design/offline-rewards.md). Not in Sections: the
-- Shop never lists it, and while its Id is 0 the window has no button for it. Amount: this many times what is owed, the
-- server's own number at the receipt (OfflineService.triple)
Products.Triple = {
	Key = "OfflineTriple",
	Name = "Claim x3 (Welcome Back)",
	Kind = "Product",
	Gives = "Offline",
	Amount = 3,
	Id = 3736313495,
	Price = 29,
	Look = "Gold",
} :: Offer

-- Setup fills these with earlier Claim x3 product IDs. They can still deliver receipts after being taken off sale.
Products.TripleRetiredIds = {} :: { number }

-- Robux upgrades (paid-upgrade, 2026-11-29): the purple block on the seahorse's and the tank's upgrade signs
-- (Client.UI.UpgradeSign). One developer product a level (Amount: the level or stage it is bought for), at the prices
-- in Config.Train.Robux and Config.PlotUpgrades.Robux (tools/robux/upgrade_test.luau checks they agree). Not in
-- Sections: the Shop never lists them. The server opens the prompt (PurchaseService, "PromptUpgrade", kind) after
-- saving a hold; a receipt gives one level up from where the player is then (Config.PaidUpgrade). While an Id is 0 the
-- block says SOON. Setup: python3 tools/robux/setup.py --only upgrades
Products.Upgrades = {
	Seahorse = {
		{
			Key = "UpSeahorse2",
			Name = "Upgrade Seahorse: Lv 2 Painted",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 2,
			Id = 3737503718,
			Price = 25,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 2 Painted",
		},
		{
			Key = "UpSeahorse3",
			Name = "Upgrade Seahorse: Lv 3 Saddled",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 3,
			Id = 3737503724,
			Price = 39,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 3 Saddled",
		},
		{
			Key = "UpSeahorse4",
			Name = "Upgrade Seahorse: Lv 4 Racer",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 4,
			Id = 3737503729,
			Price = 49,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 4 Racer",
		},
		{
			Key = "UpSeahorse5",
			Name = "Upgrade Seahorse: Lv 5 Iron",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 5,
			Id = 3737503734,
			Price = 79,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 5 Iron",
		},
		{
			Key = "UpSeahorse6",
			Name = "Upgrade Seahorse: Lv 6 Spiked",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 6,
			Id = 3737503740,
			Price = 99,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 6 Spiked",
		},
		{
			Key = "UpSeahorse7",
			Name = "Upgrade Seahorse: Lv 7 Knight",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 7,
			Id = 3737503746,
			Price = 149,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 7 Knight",
		},
		{
			Key = "UpSeahorse8",
			Name = "Upgrade Seahorse: Lv 8 Royal",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 8,
			Id = 3737503750,
			Price = 199,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 8 Royal",
		},
		{
			Key = "UpSeahorse9",
			Name = "Upgrade Seahorse: Lv 9 Golden",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 9,
			Id = 3737503757,
			Price = 249,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 9 Golden",
		},
		{
			Key = "UpSeahorse10",
			Name = "Upgrade Seahorse: Lv 10 Abyssal",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 10,
			Id = 3737503761,
			Price = 349,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 10 Abyssal",
		},
		{
			Key = "UpSeahorse11",
			Name = "Upgrade Seahorse: Lv 11 Starfire",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 11,
			Id = 3737503763,
			Price = 499,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 11 Starfire",
		},
		{
			Key = "UpSeahorse12",
			Name = "Upgrade Seahorse: Lv 12 Prismatic",
			Kind = "Product",
			Gives = "Seahorse",
			Amount = 12,
			Id = 3737503770,
			Price = 799,
			Look = "Grape",
			Line = "Your seahorse goes up one level, to Lv 12 Prismatic",
		},
	} :: { Offer },
	Plot = {
		{
			Key = "UpTank1",
			Name = "Upgrade Tank: Stage 1 of 5",
			Kind = "Product",
			Gives = "Plot",
			Amount = 1,
			Id = 3737558977,
			Price = 29,
			Look = "Grape",
			Line = "Your tank goes up one stage, to Stage 1 of 5: 9 earning fish",
		},
		{
			Key = "UpTank2",
			Name = "Upgrade Tank: Stage 2 of 5",
			Kind = "Product",
			Gives = "Plot",
			Amount = 2,
			Id = 3737558987,
			Price = 59,
			Look = "Grape",
			Line = "Your tank goes up one stage, to Stage 2 of 5: 11 earning fish",
		},
		{
			Key = "UpTank3",
			Name = "Upgrade Tank: Stage 3 of 5",
			Kind = "Product",
			Gives = "Plot",
			Amount = 3,
			Id = 3737558996,
			Price = 99,
			Look = "Grape",
			Line = "Your tank goes up one stage, to Stage 3 of 5: 13 earning fish",
		},
		{
			Key = "UpTank4",
			Name = "Upgrade Tank: Stage 4 of 5",
			Kind = "Product",
			Gives = "Plot",
			Amount = 4,
			Id = 3737559003,
			Price = 199,
			Look = "Grape",
			Line = "Your tank goes up one stage, to Stage 4 of 5: 15 earning fish",
		},
		{
			Key = "UpTank5",
			Name = "Upgrade Tank: Stage 5 of 5",
			Kind = "Product",
			Gives = "Plot",
			Amount = 5,
			Id = 3737559007,
			Price = 399,
			Look = "Grape",
			Line = "Your tank goes up one stage, to Stage 5 of 5: 17 earning fish",
		},
	} :: { Offer },
} :: { [string]: { Offer } }

-- Whether an offer can be bought: it has a product, and the server has something to give for it
function Products.onSale(offer: Offer): boolean
	if offer.Id <= 0 or offer.Gives == nil or offer.Hidden then
		return false
	elseif offer.Kind == "Pass" then
		return true
	end
	local amount = offer.Amount
	return offer.Pack ~= nil or (amount ~= nil and amount > 0)
end

-- Whether the Shop draws an offer: not Hidden, and a pack only once it has a product (Id), or in Studio's preview
function Products.shown(offer: Offer, preview: boolean): boolean
	return not offer.Hidden and (offer.Id > 0 or offer.Pack == nil or preview)
end

-- The part of the save each thing given is kept in (SaveService; the player's attribute "Saved" .. part says it is on)
Products.Part = {
	Coins = "Tank",
	Oxygen = "Oxygen",
	Pack = "Packs",
	Offline = "Offline",
	Seahorse = "Trainer",
	Plot = "Tank",
} :: { [string]: string }

-- The offer a Roblox product is (the server's: a receipt's ProductId)
function Products.byId(id: number, kind: string?): Offer?
	if
		id > 0
		and (kind or "Product") == "Product"
		and (Products.Triple.Id == id or table.find(Products.TripleRetiredIds, id) ~= nil)
	then
		return Products.Triple
	end
	for _, section in Products.Sections do
		for _, offer in section.Offers do
			if id > 0 and offer.Id == id and offer.Kind == (kind or "Product") then
				return offer
			end
		end
	end
	for _, list in Products.Upgrades do
		for _, offer in list do
			if id > 0 and offer.Id == id and offer.Kind == (kind or "Product") then
				return offer
			end
		end
	end
	return nil
end

-- The Robux upgrade that buys `level` of a sign's kind ("Seahorse" levels 2 to 12, "Plot" stages 1 to 5), or nil
function Products.upgrade(kind: string, level: number): Offer?
	local list = Products.Upgrades[kind]
	if not list then
		return nil
	end
	for _, offer in list do
		if offer.Amount == level then
			return offer
		end
	end
	return nil
end

-- The offer of that Key, wherever it is kept (the Shop's sections, the upgrades, Claim x3)
function Products.byKey(key: string): Offer?
	if Products.Triple.Key == key then
		return Products.Triple
	end
	for _, section in Products.Sections do
		for _, offer in section.Offers do
			if offer.Key == key then
				return offer
			end
		end
	end
	for _, list in Products.Upgrades do
		for _, offer in list do
			if offer.Key == key then
				return offer
			end
		end
	end
	return nil
end

return Products
