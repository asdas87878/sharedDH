--!strict
-- What the game tells Roblox's analytics (docs/design/analytics.md; the user, 2026-11-30): one call per event, server
-- only, through AnalyticsService. It requires no other service: the caller passes what it already has (the amount,
-- the balance after, the land). Every call is spawned and pcall'd, so a refused event never breaks the game.
--   The economy, currencies "Coins" and "Oxygen" (max Oxygen, the progression resource; the meter is not counted):
--     Analytics.source / Analytics.sink   one transaction (a sale, a purchase, an upgrade, an Index reward)
--     Analytics.trickle                   a frequent source (tank income, seahorse training): added up per player and
--                                         sent once a Analytics.Every seconds and when they leave
--   Custom events (Roblox keeps 100 names, 3 fields, 8,000 field combinations):
--     "DeepestLand"  value the land number, field 1 the land ("03 Kelp"): a new personal deepest land
--     "Fail"         value the land number, field 1 the land, field 2 how (the fail kind, "Drown", "Miss");
--                    Analytics.failHere finds the land from where the player is
--     "ShopOpened"   at most once a ShopEvery seconds a player
--     "Sold", "Bought"  once a player a server: read with CustomEventCountUser and IsNewUser for the share of new
--                       players who sell, or buy, in their first session (the onboarding funnel is LessonService's)
-- No player names anywhere: Roblox keys every event to the player itself. In Studio nothing is sent (AnalyticsService
-- only counts in a published game); each call prints "[Analytics]" instead, so a play test shows the hooks fire.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Endless = require(ReplicatedStorage.Shared.Endless)
local Net = require(ReplicatedStorage.Shared.Net)
local Zones = require(ReplicatedStorage.Shared.Zones)

local Analytics = {}

Analytics.Every = 60 -- seconds between trickle sends
Analytics.ShopEvery = 30 -- seconds a player's "ShopOpened" is quiet after one is sent

type Flow = "Source" | "Sink"
type Pile = { Currency: string, Kind: string, Sku: string?, Amount: number, Balance: number }

local STUDIO = RunService:IsStudio()
local FIELDS = { "CustomField01", "CustomField02", "CustomField03" }
local piles: { [Player]: { [string]: Pile } } = {}
local shopAt: { [Player]: number } = {}
local once: { [Player]: { [string]: true } } = {}
local zoneJson: string? = nil -- the lands as last read from Net.Folder's "Zones" (FishService writes it)
local zoneList: { Zones.Zone } = {}

-- A custom event's fields as AnalyticsService takes them (Enum keys), nil when there are none. Only called inside the
-- guarded send: a stand-in Enum (the offline checks) never reaches the game's own code.
local function fields(list: { string }): { [string]: string }?
	local out: { [string]: string } = {}
	local any = false
	for i = 1, #FIELDS do
		local value = list[i]
		if value and value ~= "" then
			out[(Enum.AnalyticsCustomFieldKeys :: any)[FIELDS[i]].Name] = value
			any = true
		end
	end
	return if any then out else nil
end

-- One event to AnalyticsService, off this thread and guarded; in Studio printed instead, every value shown (the fields
-- as "f1|f2|f3"). The economy's flow goes in as "Source"/"Sink" and the custom event's fields as a plain list: the
-- service and its Enums are looked up only here, inside the pcall.
local function send(method: string, player: Player, ...: any)
	if Config.Analytics.On == 0 then
		return
	end
	local args = table.pack(...)
	if STUDIO then
		local words = {}
		for i = 1, args.n do
			local v = args[i]
			table.insert(words, if type(v) == "table" then table.concat(v, "|") else tostring(v))
		end
		print(`[Analytics] {method} {player.UserId} {table.concat(words, " ")}`)
		return
	end
	task.spawn(function()
		local ok, problem = pcall(function()
			if method == "LogEconomyEvent" then
				args[1] = (Enum.AnalyticsEconomyFlowType :: any)[args[1]]
			elseif method == "LogCustomEvent" then
				args[3] = fields(args[3])
			end
			local service = game:GetService("AnalyticsService") :: any
			service[method](service, player, table.unpack(args, 1, args.n))
		end)
		if not ok then
			warn(`[Analytics] {method} wasn't sent: {problem}`)
		end
	end)
end

local function economy(
	player: Player,
	flow: Flow,
	currency: string,
	amount: number,
	balance: number,
	kind: string,
	sku: string?
)
	if amount <= 0 or amount ~= amount or not player.Parent then
		return
	end
	send("LogEconomyEvent", player, flow, currency, math.round(amount), math.max(0, math.round(balance)), kind, sku)
end

-- Kinds: Roblox's own transaction types are "IAP", "TimedReward", "Onboarding", "Shop", "Gameplay",
-- "ContextualPurchase"; anything else is our own (Roblox keeps the top 20). The sku names the thing (top 100).
function Analytics.source(player: Player, currency: string, amount: number, balance: number, kind: string, sku: string?)
	economy(player, "Source", currency, amount, balance, kind, sku)
end

function Analytics.sink(player: Player, currency: string, amount: number, balance: number, kind: string, sku: string?)
	economy(player, "Sink", currency, amount, balance, kind, sku)
end

-- A source that comes many times a minute: kept here and sent as one Source a Analytics.Every seconds.
function Analytics.trickle(
	player: Player,
	currency: string,
	amount: number,
	balance: number,
	kind: string,
	sku: string?
)
	if amount <= 0 or amount ~= amount then
		return
	end
	local mine = piles[player]
	if not mine then
		mine = {}
		piles[player] = mine
	end
	local key = `{currency}|{kind}|{sku or ""}`
	local pile = mine[key]
	if not pile then
		pile = { Currency = currency, Kind = kind, Sku = sku, Amount = 0, Balance = 0 }
		mine[key] = pile
	end
	pile.Amount += amount
	pile.Balance = balance
end

local function flush(player: Player)
	local mine = piles[player]
	if not mine then
		return
	end
	piles[player] = nil
	for _, pile in mine do
		economy(player, "Source", pile.Currency, pile.Amount, pile.Balance, pile.Kind, pile.Sku)
	end
end

function Analytics.event(
	player: Player,
	name: string,
	value: number?,
	field1: string?,
	field2: string?,
	field3: string?
)
	if not player.Parent then
		return
	end
	send("LogCustomEvent", player, name, value or 1, { field1 or "", field2 or "", field3 or "" })
end

-- The land as one field: its number first so the viewer sorts them ("03 Kelp").
function Analytics.land(index: number, name: string?): string
	return string.format("%02d %s", index, name or "")
end

function Analytics.deepest(player: Player, index: number, name: string?)
	Analytics.event(player, "DeepestLand", index, Analytics.land(index, name))
end

function Analytics.fail(player: Player, index: number?, name: string?, how: string)
	Analytics.event(player, "Fail", index or 0, if index then Analytics.land(index, name) else "00 Dock", how)
end

-- A fail where the player is now: their land found from where they are, as the HUD and BestService find it (an
-- endless lap folded back onto the first). Guarded: a fail is never held up by its analytics.
function Analytics.failHere(player: Player, how: string)
	if Config.Analytics.On == 0 then
		return
	end
	local ok, problem = pcall(function()
		local json = Net.Folder:GetAttribute("Zones")
		if type(json) == "string" and json ~= zoneJson then
			zoneJson = json
			zoneList = Zones.decode(json)
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local zone = if root and root:IsA("BasePart")
			then (Zones.locate(zoneList, (Endless.fold(root.Position))))
			else nil
		Analytics.fail(player, if zone then zone.Index else nil, if zone then zone.Name else nil, how)
	end)
	if not ok then
		warn(`[Analytics] Fail wasn't sent: {problem}`)
	end
end

function Analytics.shopOpened(player: Player, page: string?)
	local now = os.clock()
	if now - (shopAt[player] or -math.huge) < Analytics.ShopEvery then
		return
	end
	shopAt[player] = now
	Analytics.event(player, "ShopOpened", 1, page)
end

-- Once a player a server (the first sale, the first purchase of this session).
function Analytics.first(player: Player, name: "Sold" | "Bought", what: string?)
	local mine = once[player]
	if not mine then
		mine = {}
		once[player] = mine
	end
	if mine[name] then
		return
	end
	mine[name] = true
	Analytics.event(player, name, 1, what)
end

function Analytics.Start()
	Players.PlayerRemoving:Connect(function(player)
		flush(player)
		shopAt[player] = nil
		once[player] = nil
	end)
	game:BindToClose(function()
		for player in piles do
			flush(player)
		end
	end)
	while true do
		task.wait(Analytics.Every)
		for player in piles do
			flush(player)
		end
	end
end

return Analytics
