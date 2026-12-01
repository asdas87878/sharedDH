--!strict
-- The deposit card's when and its answers (UI.DepositCard; Config.Deposit; the user, 2026-12-01, the funnel's first
-- deposit; docs/design/funnel-2026-12-01.md, section 1):
--   When: home from the water (State.Mode back to "Dock", the first spawn not counted) with fish in the hands that can
--   go in and earn (not when the tank is full: they would only be stored) and a tank of one's own (the player's
--   "Plot"), once the dock is clear (the end of the dive's screens gone, no other dock window, the tank's popup shut,
--   alive, not riding in the tank or on the seahorse) for a moment. Once
--   each time home; Deposit.CardMost a session at most (0: no limit). The X keeps the fish in the hands; the tank's
--   popup still puts them in as before. It goes by itself when there is nothing left to put in or the player leaves
--   the dock.
--   PUT IN TANK: Action "Deposit" (AquariumService: every fish in the hands in, as PUT ALL IN, anywhere on the dock).
--   The server answers Ride "Deposited", count, gained (the view turns to the tank and its line rises there, as ever:
--   AquariumController), and the card shuts with the gain flying to the income beside the coins. "TankDenied" lets
--   PUT IN TANK be pressed again. On a new player's first deposit Ride "FirstBonus", coins follows: the coins fly to
--   the coins' number and a green note says so (LessonService pays it, once an account).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.Parent.Lib.State)
local Anim = require(script.Parent.Parent.UI.Anim)
local CatchShow = require(script.Parent.Parent.UI.CatchShow)
local DepositCard = require(script.Parent.Parent.UI.DepositCard)
local DockNotes = require(script.Parent.Parent.UI.DockNotes)
local Shop = require(script.Parent.Parent.UI.Shop)
local StatRows = require(script.Parent.Parent.UI.StatRows)
local TankPanel = require(script.Parent.Parent.UI.TankPanel)

local DepositController = {}

local EVERY = 0.2 -- seconds between looks
local SETTLE = 0.6 -- seconds the dock is clear before the card comes
local ANSWER = 3 -- seconds PUT IN TANK waits for the server before it can be pressed again
local BONUS_AFTER = 0.9 -- seconds after the gain's flight that the bonus flies (one at a time)

local was = "" -- State.Mode as last seen ("": not yet)
local due = false -- home from the water: the card comes once the dock is clear
local clearSince = math.huge
local times = 0 -- opened by itself this session
local askedAt = -math.huge

-- The dock is the player's: as OfflineController's
local function clear(): boolean
	local player = State.Player
	local _, root, humanoid = State.character()
	return State.Mode == "Dock"
		and root ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and Shop.Page == nil
		and Anim.Windows == 0
		and not TankPanel.isOpen()
		and State.FadeText == ""
		and State.Fade <= 0.02
		and not CatchShow.showing()
		and player:GetAttribute("TankRide") == nil
		and player:GetAttribute("TrainerRide") == nil
end

local function answered()
	askedAt = -math.huge
	DepositCard.waiting(false)
end

local function look()
	local now = os.clock()
	local mode = State.Mode
	if mode ~= was then
		due = mode == "Dock" and was ~= ""
		was = mode
		if mode ~= "Dock" and DepositCard.isOpen() then
			Shop.go(nil)
		end
	end
	if askedAt > 0 and now - askedAt > ANSWER then
		answered()
	end
	if DepositCard.isOpen() then
		-- (nothing left to put in: put in at the tank, sold, held as the ride fish)
		if askedAt < 0 and DepositCard.count() == 0 then
			Shop.go(nil)
		end
		return
	end
	if not due or Config.Deposit.Card == 0 or State.Player:GetAttribute("Plot") == nil then
		due = false
		clearSince = math.huge
		return
	end
	if not clear() then
		clearSince = math.huge
		return
	end
	clearSince = math.min(clearSince, now)
	if now - clearSince < SETTLE then
		return
	end
	due = false
	-- (not for fish that would only be stored: a full tank earns nothing more; its popup still stores them)
	local most = Config.Deposit.CardMost
	local n, gain = DepositCard.count()
	if n > 0 and gain > 0 and (most <= 0 or times < most) then
		times += 1
		Shop.go("Deposit")
	end
end

function DepositController.Start()
	DepositCard.Pressed:Connect(function()
		askedAt = os.clock()
		DepositCard.waiting(true)
		Net.Action:FireServer("Deposit")
	end)
	Net.Ride.OnClientEvent:Connect(function(what: any, a: any, b: any)
		if what == "Deposited" then
			local mine = askedAt > 0
			if mine then
				answered()
				if DepositCard.isOpen() then
					Shop.go(nil)
				end
				local _, income = StatRows.labels()
				if type(b) == "number" and b > 0 then
					DepositCard.fly("+$" .. Config.rate(b) .. "/s", Shop.Money, income)
				end
			elseif DepositCard.isOpen() then
				DepositCard.paint()
			end
		elseif what == "TankDenied" and askedAt > 0 then
			answered()
		elseif what == "FirstBonus" and type(a) == "number" then
			task.delay(BONUS_AFTER, function()
				local coins = StatRows.labels()
				DepositCard.fly("+" .. Shop.cash(a), Color3.fromRGB(255, 214, 64), coins)
				-- (no direction: the lesson points the way next; Auras or the seahorse is the user's call)
				DockNotes.note("FIRST CATCH BONUS!", "+" .. Shop.cash(a), true)
			end)
		end
	end)
	for _, name in { "Hands", "TankList", "TankEarning", "Lesson" } do
		State.Player:GetAttributeChangedSignal(name):Connect(function()
			if DepositCard.isOpen() then
				DepositCard.paint()
			end
		end)
	end
	task.spawn(function()
		while true do
			local ok, err = pcall(look)
			if not ok then
				warn("DepositController:", err)
			end
			task.wait(EVERY)
		end
	end)
end

return DepositController
