--!strict
-- Each player's furthest distance down the lane (task l1, the land strip's best line). The server keeps it: every
-- quarter second, for a player in the water (State "Free", "Riding" or "Jumping": not on the dock, not drowning), it
-- finds their land and how far along it from their character, as the HUD does (Zones.locate), and raises their best
-- when they are further than ever. Two player attributes carry it to the clients:
--   BestMetres  the furthest depth on the gauge, whole metres (0 until the first dive)
--   BestLands   the same as lands: 2.6 is six tenths through the third land (for the strip's best line)
-- It lasts the session: there are no saves yet. When saves come, these two are what to keep.
-- A client moves its own character, so this is as sure as the rest of the riding; a jump of more than one land in
-- one check is not counted (no fish swims that fast).
-- The second dive (lands 11-15, behind Portal B) counts only once this server has itself seen the player at the portal
-- this session (NULLROOM u1, 2026-12-07): in the water within Config.Portal.SeenNear of the hole's middle in lap
-- Portal.Lap, or sent there by Studio's admin land button (BestService.pass). Never saved: a rejoin rides through
-- again. Before that, a character put at x -12,000 by its own client moves neither its best nor the boards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dives = require(ReplicatedStorage.Shared.Dives)
local Endless = require(ReplicatedStorage.Shared.Endless)
local Net = require(ReplicatedStorage.Shared.Net)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Analytics = require(script.Parent.Analytics)

local BestService = {}

local EVERY = 0.25
local IN_WATER = { Free = true, Riding = true, Jumping = true }

local zones: { Zones.Zone } = {}
local last: { [Player]: number } = {} -- the lands at the last check, to refuse a jump of more than a land
local passed: { [Player]: true } = {} -- seen at the portal this session: the second dive counts (not saved)

-- The portal's hole, in the lap it stands in (Config.Portal.Site, lap 0, moved on Lap laps)
function BestService.portalAt(): Vector3
	return Config.Portal.Site + Endless.shift() * Config.Portal.Lap
end

-- Whether a place is at the portal: within Config.Portal.SeenNear of its hole, in the main dive
function BestService.nearPortal(position: Vector3): boolean
	return Dives.of(position) == 1 and (position - BestService.portalAt()).Magnitude <= Config.Portal.SeenNear
end

-- Whether this server has seen the player at the portal this session (the second dive's depth counts)
function BestService.passed(player: Player): boolean
	return passed[player] == true
end

-- The server itself sends the player past the portal (Studio's admin land button)
function BestService.pass(player: Player)
	passed[player] = true
end

local function check(player: Player)
	if not IN_WATER[player:GetAttribute("State") :: string?] then
		last[player] = nil
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end
	local position = root.Position
	if not passed[player] and BestService.nearPortal(position) then
		passed[player] = true
	end
	if not passed[player] and Dives.of(position) == 2 then
		last[player] = nil
		return
	end
	local zone, along, metres = Zones.locate(zones, position)
	if not zone then
		return
	end
	local lands = zone.Index - 1 + along
	local before = last[player]
	last[player] = lands
	if before and lands - before > 1 then
		return
	end
	local best = (player:GetAttribute("BestMetres") :: number?) or 0
	local whole = math.floor(metres)
	if whole > best then
		-- (a new deepest land, for the analytics: BestLands is lands so far, so its whole part + 1 is the land)
		local was = player:GetAttribute("BestLands") :: number?
		if not was or zone.Index > math.floor(was) + 1 then
			Analytics.deepest(player, zone.Index, zone.Name)
		end
		player:SetAttribute("BestMetres", whole)
		player:SetAttribute("BestLands", math.floor(lands * 1000 + 0.5) / 1000)
	end
end

function BestService.Start()
	local json = Net.Folder:GetAttribute("Zones")
	while typeof(json) ~= "string" or json == "" do
		Net.Folder:GetAttributeChangedSignal("Zones"):Wait()
		json = Net.Folder:GetAttribute("Zones")
	end
	zones = Zones.decode(json :: string)
	Net.Folder:GetAttributeChangedSignal("Zones"):Connect(function()
		local fresh = Net.Folder:GetAttribute("Zones")
		if typeof(fresh) == "string" and fresh ~= "" then
			zones = Zones.decode(fresh)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
		passed[player] = nil
	end)
	while true do
		for _, player in Players:GetPlayers() do
			check(player)
		end
		task.wait(EVERY)
	end
end

BestService.check = check -- (for tools/portal/pass_test.luau: one check of one player, as the loop does)

return BestService
