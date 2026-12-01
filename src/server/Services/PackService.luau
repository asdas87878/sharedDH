--!strict
-- What packs and passes leave with a player, and the server's boost (the user, 2026-11-25: the Great White pack, "1 hour
-- x2 oxygen, cash and luck for the whole server"; luck is later; docs/design/starter-packs.md). PurchaseService calls in
-- here; nothing is asked of the client.
--   Once: packs sold once an account (Products' Once): kept in the save's part "Packs", the player's "Pack" .. key
--   attribute says so and the Shop says OWNED. A receipt for one already had is still given: they paid.
--   Pending: the server saves a reservation before showing a prompt. Only a prompt that opened survives a reconnect.
--   A Robux upgrade's hold (PurchaseService; keys "UpgradeSeahorse", "UpgradePlot") is a reservation too, with the
--   product it is for (Id) and when it stops holding back that sign's cash upgrade (Ends, os.time; upgradeHeld).
--   The boost: Config.Boost's shares on what the seahorse trains and the tank earns, for everyone in this server until
--   the workspace's "BoostEnds" (os.time, seconds; nil: none), "BoostBy" who bought it. Two bought add their time, never
--   their shares, up to Boost.Most from now. The buyer's own end is saved: a server they join before it is boosted until
--   then (rejoining never adds time).
--   Passes: PurchaseService asks Roblox which are owned and says so here (the player's "Pass" .. what it gives).
-- Nothing here requires another service (the trainer, the tank and the save ask it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config) :: any

local PackService = {}

type Pending = { Token: string, Opened: boolean, Id: number?, Ends: number? }
type Record = { Once: { [string]: boolean }, Pending: { [string]: Pending }, Ends: number }

local records: { [Player]: Record } = setmetatable({}, { __mode = "k" }) :: any
local ends = 0 -- os.time() the server's boost ends

local function record(player: Player): Record
	local r = records[player]
	if not r then
		r = { Once = {}, Pending = {}, Ends = 0 }
		records[player] = r
	end
	return r
end

local function running(): boolean
	return Config.Boost.On ~= 0 and os.time() < ends
end

local function setEnds(at: number, by: string)
	if at <= ends then
		return
	end
	ends = at
	workspace:SetAttribute("BoostBy", by)
	workspace:SetAttribute("BoostEnds", at)
end

-- A bought boost, so many seconds more for the server; the buyer keeps its end
function PackService.boost(player: Player, seconds: number)
	local now = os.time()
	setEnds(math.min(math.max(ends, now) + seconds, now + Config.Boost.Most), player.DisplayName)
	record(player).Ends = ends
end

function PackService.once(player: Player, key: string)
	local r = record(player)
	r.Once[key] = true
	r.Pending[key] = nil
	player:SetAttribute("Pack" .. key, true)
	player:SetAttribute("PackPending" .. key, nil)
end

-- A hold past its Ends is over: as if there were none (its record goes at once, or when the timer below runs)
local function live(pending: Pending?): boolean
	return pending ~= nil and (pending.Ends == nil or os.time() < pending.Ends)
end

-- (id and holdEnds: a Robux upgrade's hold, the product it is for and when it ends, os.time)
function PackService.reserve(player: Player, key: string, token: string, id: number?, holdEnds: number?): boolean
	local r = record(player)
	if r.Once[key] or live(r.Pending[key]) then
		return false
	end
	r.Pending[key] = { Token = token, Opened = false, Id = id, Ends = holdEnds }
	player:SetAttribute("PackPending" .. key, true)
	if holdEnds then
		task.delay(math.max(holdEnds - os.time(), 0) + 0.5, function()
			local pending = r.Pending[key]
			if pending and pending.Token == token and not live(pending) then
				r.Pending[key] = nil
				player:SetAttribute("PackPending" .. key, nil)
			end
		end)
	end
	return true
end

function PackService.promptOpened(player: Player, key: string, token: string)
	local r = records[player]
	local pending = r and r.Pending[key]
	if r and pending and pending.Token == token then
		-- A saved snapshot may still refer to the prepared record.
		r.Pending[key] = { Token = token, Opened = true, Id = pending.Id, Ends = pending.Ends }
	end
end

-- Whether a Robux upgrade prompt of this sign's kind ("Seahorse", "Plot") holds back its cash upgrade now
function PackService.upgradeHeld(player: Player, kind: string): boolean
	local r = records[player]
	return r ~= nil and live(r.Pending["Upgrade" .. kind])
end

-- A Robux upgrade's receipt: its hold ends if it was for this product (an older product's receipt leaves a newer hold)
function PackService.upgradeDone(player: Player, kind: string, id: number)
	local r = records[player]
	local key = "Upgrade" .. kind
	local pending = r and r.Pending[key]
	if r and pending and pending.Id == id then
		r.Pending[key] = nil
		player:SetAttribute("PackPending" .. key, nil)
	end
end

function PackService.cancelPrompt(player: Player, key: string, token: string): boolean
	local r = records[player]
	local pending = r and r.Pending[key]
	if not r or not pending or pending.Token ~= token then
		return false
	end
	r.Pending[key] = nil
	player:SetAttribute("PackPending" .. key, nil)
	return true
end

function PackService.pass(player: Player, gives: string)
	player:SetAttribute("Pass" .. gives, true)
end

-- What trained Oxygen and the tank's coins are multiplied by now
function PackService.oxygenMult(player: Player): number
	local mult = if running() then Config.Boost.Oxygen else 1
	return if player:GetAttribute("PassDoubleOxygen") == true then mult * 2 else mult
end

function PackService.cashMult(): number
	return if running() then Config.Boost.Cash else 1
end

-- For saving (SaveParts, part "Packs"); there is nothing to wait for
function PackService.dump(player: Player): { [string]: any }?
	if player.Parent ~= Players then
		return nil
	end
	local r = record(player)
	return { Once = table.clone(r.Once), Pending = table.clone(r.Pending), Ends = r.Ends }
end

function PackService.restore(player: Player, kept: any): boolean
	if type(kept) ~= "table" then
		return true
	end
	if type(kept.Once) == "table" then
		for key, had in kept.Once do
			if type(key) == "string" and had == true then
				PackService.once(player, key)
			end
		end
	end
	if type(kept.Pending) == "table" then
		for key, pending in kept.Pending do
			if
				type(key) == "string"
				and type(pending) == "table"
				and pending.Opened == true
				and type(pending.Token) == "string"
				and (pending.Id == nil or type(pending.Id) == "number")
				-- (a hold with no end is not brought back: it would block that pack for good after a rejoin)
				and type(pending.Ends) == "number"
				and pending.Ends > os.time()
				and PackService.reserve(player, key, pending.Token, pending.Id, pending.Ends)
			then
				PackService.promptOpened(player, key, pending.Token)
			end
		end
	end
	local at = kept.Ends
	if type(at) == "number" and at == at and at > os.time() then
		at = math.min(at, os.time() + Config.Boost.Most)
		record(player).Ends = math.max(record(player).Ends, at)
		setEnds(at, player.DisplayName)
	end
	return true
end

return PackService
