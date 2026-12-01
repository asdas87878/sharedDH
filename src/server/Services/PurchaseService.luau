--!strict
-- What a Robux purchase gives (the user, 2026-11-23). Roblox calls the one ProcessReceipt here for each bought product;
-- what it gives is Shared/Products' own line for it (Gives, Amount). The server opens prompts for the once-only pack
-- and Claim x3 after saving their reservation. Only opened prompts are restored as pending on a new server.
--   Each receipt is given once: its PurchaseId goes into the player's profile (SaveService) in the same snapshot as what
--   it gave, and Roblox is told "granted" only when that profile is seen saved. Every other ending (the player gone, no
--   profile, no wallet yet, the store down) is "not yet": Roblox asks again, here or when they next join.
--   A pack (Products' Pack) is given whole or not at all, when its three parts of the save are on: checked first, then
--   the coins and fish into the tank, the Oxygen, the once-only mark and the server's boost, with no yield between.
--   A pass is kept by Roblox: asked as the player joins (and again if Roblox doesn't answer), and at the purchase.
--   Claim x3 (Products.Triple, Gives "Offline") pays the reserved reward or saves a prepaid x3 claim if there is no
--   matching reservation. Both the tank and offline parts of the save must be on.
--   Coins need a tank of their own (the wallet): without one nothing is given until they have one.
--   Robux upgrades (paid-upgrade, 2026-11-29; Products.Upgrades, Gives "Seahorse" or "Plot", Amount the level): the
--   sign's purple block asks "PromptUpgrade", kind; the server picks the product for the next level itself, saves a
--   hold (PackService, key "Upgrade" .. kind, Config.PaidUpgrade.Hold) and opens the prompt as for the once-only pack.
--   While the hold lasts that sign's cash upgrade is refused ("Buying"). A receipt gives one level up from where the
--   player is then (TrainService.paidUp, AquariumService.paidStage); at the top, the cash price of the level it was
--   bought for, as coins. Its PurchaseId is kept as every receipt's is, so a repeat never gives twice. A refused ask is
--   told back: "UpgradeNo", kind, why ("Sale", "Top", "Save", "Buying").
-- The remote "Purchase" tells the buyer's machine ("Got", the offer's key, the amount).
-- Studio's checks: ServerStorage.TestReceipt (a BindableFunction), Invoke(player, offer, purchase id) runs a made-up
-- receipt for an offer (a table as in Products) and answers with the decision's name. It is not there in a live game.
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any
local Net = require(ReplicatedStorage.Shared.Net)
local Products = require(ReplicatedStorage.Shared.Products)
local Analytics = require(script.Parent.Analytics)
local AquariumService = require(script.Parent.AquariumService) :: any
local OfflineService = require(script.Parent.OfflineService)
local PackService = require(script.Parent.PackService)
local RideService = require(script.Parent.RideService) :: any
local SaveService = require(script.Parent.SaveService)
local TrainService = require(script.Parent.TrainService) :: any

local PurchaseService = {}

local WAIT_PROFILE = 20 -- seconds a receipt waits for the player's profile
local WAIT_SAVE = 40 -- and for the save after it
local WAIT_PROMPT_SAVE = 15 -- seconds for a prompt reservation to be saved before opening Roblox's window

-- The level a sign's kind is at now (nil: not known yet), and the rows of what each level costs in cash
local UPGRADES = {
	Seahorse = {
		Now = function(player: Player): number?
			return TrainService.levelOf(player)
		end,
		Up = function(player: Player): number?
			return TrainService.paidUp(player)
		end,
		Rows = function(): { { Price: number, CoinFallback: number? } }
			return Config.Train.Levels
		end,
	},
	Plot = {
		Now = function(player: Player): number?
			return AquariumService.stageOf(player)
		end,
		Up = function(player: Player): number?
			return AquariumService.paidStage(player)
		end,
		Rows = function(): { { Price: number, CoinFallback: number? } }
			return Config.PlotUpgrades.Stages
		end,
	},
}

-- A Robux upgrade's receipt: everything it needs is looked at first, then one level up, or at the top the cash price
-- of the level it was bought for (`level`, the offer's Amount) into the wallet. Use the product's original
-- fallback for an existing product whose coin-shop price changed. Never yields.
local function giveUpgrade(kind: string, player: Player, level: number, productId: number): boolean
	local u = (UPGRADES :: any)[kind]
	local now = u.Now(player)
	local row = u.Rows()[level]
	-- (a tank is the wallet the top level pays into: without one nothing is given yet)
	if now == nil or row == nil or AquariumService.stageOf(player) == nil then
		return false
	end
	-- only the level it was bought for goes up: a late or repeated receipt (already that level) pays its cash price
	local given = if now < #u.Rows() and level == now + 1
		then u.Up(player) ~= nil
		else AquariumService.give(player, row.CoinFallback or row.Price) == true
	if given then
		PackService.upgradeDone(player, kind, productId)
	end
	return given
end

-- What an offer gives -> the giving of it (true when given; never yields). Where it is kept: Products.Part
local GIVES: { [string]: (player: Player, amount: number, productId: number) -> boolean } = {
	Coins = function(player, amount, _)
		return AquariumService.give(player, amount) == true
	end,
	Oxygen = function(player, amount, _)
		return RideService.grantOxygen(player, amount) == true
	end,
	Offline = OfflineService.triple,
	Seahorse = function(player, level, productId)
		return giveUpgrade("Seahorse", player, level, productId)
	end,
	Plot = function(player, level, productId)
		return giveUpgrade("Plot", player, level, productId)
	end,
}

-- The key an offer's reservation is kept under in PackService (a Robux upgrade's: one hold for each sign's kind)
local function holdKey(offer: Products.Offer): string
	return if offer.Gives == "Seahorse" or offer.Gives == "Plot" then "Upgrade" .. offer.Gives else offer.Key
end

-- A bundle: what it needs is looked at before any of it is given
local function givePack(player: Player, offer: Products.Offer): boolean
	local pack = offer.Pack :: Products.Pack
	if RideService.trainedOxygen(player) == nil or AquariumService.give(player, pack.Coins, pack.Fish) ~= true then
		return false
	end
	if RideService.grantOxygen(player, pack.Oxygen) ~= true then
		warn(`[PurchaseService] {offer.Key}: the Oxygen of {player.Name} was not given`)
	end
	if offer.Once then
		PackService.once(player, offer.Key)
	end
	PackService.boost(player, pack.Boost)
	return true
end

-- What a purchase gave, for the analytics (docs/design/analytics.md): its coins and Oxygen as IAP sources (a Robux
-- upgrade gives a level and the triple its own coins, OfflineService), and the player's first purchase this server.
-- Called pcall'd once the receipt is kept: the analytics never fail a grant
local function logBought(player: Player, offer: Products.Offer, amount: number)
	local coins, oxygen = 0, 0
	if offer.Pack then
		local pack = offer.Pack :: Products.Pack
		coins, oxygen = pack.Coins or 0, pack.Oxygen or 0
	elseif offer.Gives == "Coins" then
		coins = amount
	elseif offer.Gives == "Oxygen" then
		oxygen = amount
	end
	Analytics.source(player, "Coins", coins, AquariumService.coinsOf(player), "IAP", offer.Key)
	local max = Config.Oxygen.StartMax + (RideService.trainedOxygen(player) or 0)
	Analytics.source(player, "Oxygen", oxygen, max, "IAP", offer.Key)
	Analytics.first(player, "Bought", offer.Key)
end

-- The parts of the save an offer is kept in: all must be on
local function partsOn(player: Player, offer: Products.Offer): boolean
	if offer.Pack then
		return SaveService.isOn(player, "Tank")
			and SaveService.isOn(player, "Oxygen")
			and SaveService.isOn(player, "Packs")
	end
	if offer.Gives == "Offline" and not SaveService.isOn(player, "Tank") then
		return false
	end
	-- (an upgrade's hold is kept in Packs, and at the top it pays into the tank's wallet)
	if
		(offer.Gives == "Seahorse" or offer.Gives == "Plot")
		and not (SaveService.isOn(player, "Tank") and SaveService.isOn(player, "Packs"))
	then
		return false
	end
	local part = Products.Part[offer.Gives or ""]
	return part ~= nil and SaveService.isOn(player, part)
end

local remote: RemoteEvent
local busy: { [string]: boolean } = {} -- receipts being handled (Roblox can ask again before the answer)
local prompts: { [Player]: { [number]: string } } = setmetatable({}, { __mode = "k" }) :: any

local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet
local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted

local function cancelPrompt(player: Player, offer: Products.Offer, token: string)
	local canceled = if offer.Gives == "Offline"
		then OfflineService.cancelPrompt(player, token)
		else PackService.cancelPrompt(player, holdKey(offer), token)
	local profile = if canceled then SaveService.profileOf(player) else nil
	if profile and SaveService.take(player) then
		profile:Save()
	end
end

-- Distinguish a reservation from earlier saves of the same offer, and require it to survive a server crash.
local function reserved(parts: any, offer: Products.Offer, token: string): boolean
	if offer.Gives == "Offline" then
		return parts.Offline ~= nil and parts.Offline.HoldId == token
	end
	local pending = parts.Packs and parts.Packs.Pending
	local record = pending and pending[holdKey(offer)]
	return record ~= nil and record.Token == token
end

local function openPrompt(player: Player, offer: Products.Offer, token: string): string?
	local active = prompts[player]
	if not active then
		active = {}
		prompts[player] = active
	end
	local profile = SaveService.profileOf(player)
	if next(active) or not profile then
		cancelPrompt(player, offer, token)
		return if next(active) then "Buying" else "Save"
	end
	active[offer.Id] = token
	local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, offer.Id, Enum.InfoType.Product)
	local forSale = ok and type(info) == "table" and info.IsForSale == true
	if forSale and player.Parent == Players and SaveService.take(player) then
		profile:Save()
		local untilAt = os.clock() + WAIT_PROMPT_SAVE
		while
			player.Parent == Players
			and profile:IsActive()
			and os.clock() < untilAt
			and not reserved(profile.LastSavedData.Parts, offer, token)
		do
			task.wait(0.2)
		end
		if
			player.Parent == Players
			and profile:IsActive()
			and reserved(profile.LastSavedData.Parts, offer, token)
			and SaveService.take(player)
			and reserved(profile.Data.Parts, offer, token)
			and pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, offer.Id)
		then
			-- PromptProductPurchase returns before the player can answer. Mark the live prompt and snapshot it
			-- without yielding so a normal disconnect persists it. A saved preparation alone is safe to discard.
			if offer.Gives == "Offline" then
				OfflineService.promptOpened(player, token)
			else
				PackService.promptOpened(player, holdKey(offer), token)
			end
			if SaveService.take(player) then
				profile:Save()
			end
			return nil
		end
	end
	active[offer.Id] = nil
	cancelPrompt(player, offer, token)
	return if forSale then "Save" else "Sale"
end

local function promptOnce(player: Player, action: any, id: any)
	if action ~= "PromptOnce" or type(id) ~= "number" then
		return
	end
	local offer = Products.byId(id)
	if not offer or not offer.Once or not offer.Pack or not Products.onSale(offer) or not partsOn(player, offer) then
		return
	end
	local token = HttpService:GenerateGUID(false)
	if PackService.reserve(player, offer.Key, token) then
		openPrompt(player, offer, token)
	end
end

-- The purple block of a sign: the product for the player's next level, after its hold is saved. The level is the
-- server's own; the client says only which sign
local function promptUpgrade(player: Player, action: any, kind: any)
	if action ~= "PromptUpgrade" or (kind ~= "Seahorse" and kind ~= "Plot") then
		return
	end
	local now = (UPGRADES :: any)[kind].Now(player)
	local offer = if type(now) == "number" then Products.upgrade(kind, now + 1) else nil
	local why: string? = nil
	if type(now) == "number" and now >= #(UPGRADES :: any)[kind].Rows() then
		why = "Top"
	elseif not offer or not Products.onSale(offer) or (kind == "Plot" and Config.PlotUpgrades.On == 0) then
		why = "Sale"
	elseif not partsOn(player, offer) then
		why = "Save"
	else
		local token = HttpService:GenerateGUID(false)
		if PackService.reserve(player, holdKey(offer), token, offer.Id, os.time() + Config.PaidUpgrade.Hold) then
			why = openPrompt(player, offer, token)
		else
			why = "Buying"
		end
	end
	if why and player.Parent == Players then
		remote:FireClient(player, "UpgradeNo", kind, why)
	end
end

-- Whether Roblox's store is seen to have the receipt
local function saved(profile: any, id: string): boolean
	return table.find(profile.LastSavedData.Receipts or {}, id) ~= nil
end

local function handle(
	player: Player,
	offer: Products.Offer,
	id: string,
	productId: number
): Enum.ProductPurchaseDecision
	local give = GIVES[offer.Gives or ""]
	local amount = offer.Amount or 0
	if not offer.Pack and (not give or amount <= 0) then
		warn(`[PurchaseService] {offer.Key} was bought but says nothing to give`)
		return NOT_YET
	end
	local from = os.clock()
	local profile = SaveService.profileOf(player)
	while (not profile or not partsOn(player, offer)) and os.clock() - from < WAIT_PROFILE do
		task.wait(0.25)
		if player.Parent ~= Players then
			return NOT_YET
		end
		profile = SaveService.profileOf(player)
	end
	if not profile or not partsOn(player, offer) then
		return NOT_YET
	end
	if not SaveService.hasReceipt(player, id) then
		-- (no yield from here to the end of the block: the gift, its receipt and the snapshot are one moment)
		if not SaveService.take(player) then
			return NOT_YET
		end
		local given = if offer.Pack then givePack(player, offer) else (give :: any)(player, amount, productId)
		if not given then
			return NOT_YET
		end
		SaveService.gave(player, id)
		pcall(logBought, player, offer, amount)
		remote:FireClient(player, "Got", offer.Key, amount)
	end
	local asked = false
	from = os.clock()
	while not saved(profile, id) and os.clock() - from < WAIT_SAVE do
		if not asked and profile:IsActive() and table.find(profile.Data.Receipts, id) then
			asked = true
			profile:Save()
		end
		if not profile:IsActive() and os.clock() - from > 10 then
			break
		end
		task.wait(0.2)
	end
	return if saved(profile, id) then GRANTED else NOT_YET
end

local function receipt(
	player: Player?,
	offer: Products.Offer?,
	id: string,
	productId: number
): Enum.ProductPurchaseDecision
	if not player or not offer or busy[id] then
		return NOT_YET
	end
	busy[id] = true
	local ok, decision = pcall(handle, player, offer, id, productId)
	busy[id] = nil
	if not ok then
		warn(`[PurchaseService] a receipt of {player.Name} failed: {decision}`)
		return NOT_YET
	end
	return decision
end

-- The passes a player owns, as they join; Roblox not answering is asked again a few times
local function passes(player: Player)
	for _, section in Products.Sections do
		for _, offer in section.Offers do
			if offer.Kind ~= "Pass" or not Products.onSale(offer) then
				continue
			end
			for try = 1, 4 do
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, offer.Id)
				end)
				if player.Parent ~= Players then
					return
				elseif ok then
					if owns and offer.Gives then
						PackService.pass(player, offer.Gives)
					end
					break
				end
				task.wait(3 * try)
			end
		end
	end
end

function PurchaseService.Init()
	local existing = Net.Folder:FindFirstChild("Purchase")
	if existing and existing:IsA("RemoteEvent") then
		remote = existing
	else
		remote = Instance.new("RemoteEvent")
		remote.Name = "Purchase"
		remote.Parent = Net.Folder
	end
	OfflineService.OpenTriple = function(player, token)
		return openPrompt(player, Products.Triple, token)
	end
end

-- The Shop opened on a player's screen (ShopScreen), for the analytics. The page is the client's word: only a real
-- section's title is kept, anything else is "Other"; Analytics keeps it to one a ShopEvery seconds a player
local PAGES: { [string]: true } = {}
for _, section in Products.Sections do
	PAGES[section.Title] = true
end

local function shopOpened(player: Player, action: any, page: any)
	if action ~= "ShopOpened" then
		return
	end
	local named = if page == nil
		then nil
		elseif type(page) == "string" and #page <= 40 and PAGES[page] then page
		else "Other"
	Analytics.shopOpened(player, named)
end

function PurchaseService.Start()
	remote.OnServerEvent:Connect(promptOnce)
	remote.OnServerEvent:Connect(promptUpgrade)
	remote.OnServerEvent:Connect(shopOpened)
	Players.PlayerAdded:Connect(passes)
	for _, player in Players:GetPlayers() do
		task.spawn(passes, player)
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, id: number, bought: boolean)
		local offer = Products.byId(id, "Pass")
		if bought and offer and offer.Gives then
			-- the client can fire this event: ask Roblox whether the pass is really owned before giving it
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
			if ok and owns and player.Parent then
				PackService.pass(player, offer.Gives)
				remote:FireClient(player, "Got", offer.Key, 0)
			end
		end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, id: number, bought: boolean)
		local player = Players:GetPlayerByUserId(userId)
		local active = if player then prompts[player] else nil
		local token = if active then active[id] else nil
		if not player or not active or not token then
			return
		end
		active[id] = nil
		local offer = Products.byId(id)
		if not bought and offer then
			cancelPrompt(player, offer, token)
		end
	end)
	MarketplaceService.ProcessReceipt = function(info): Enum.ProductPurchaseDecision
		local offer = Products.byId(info.ProductId)
		if not offer then
			warn(`[PurchaseService] a product that is not in Products was bought: {info.ProductId}`)
		end
		return receipt(Players:GetPlayerByUserId(info.PlayerId), offer, info.PurchaseId, info.ProductId)
	end
	if RunService:IsStudio() then
		local test = Instance.new("BindableFunction")
		test.Name = "TestReceipt"
		test.OnInvoke = function(player: Player, offer: Products.Offer, id: string)
			return receipt(player, offer, id, offer.Id).Name
		end
		test.Parent = ServerStorage
	end
end

return PurchaseService
