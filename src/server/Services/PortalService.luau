--!strict
-- The portal's one server part (Portal B, Controllers/PortalController; the second dive, Config.SecondDive). The cut
-- itself is the rider's own client's, and the place it goes is Config.Portal.To, which the server knows too: so when
-- the pull begins the client says "PortalStream" and the server sends that place's map to the player
-- (RequestStreamAroundAsync is the server's), so it is there when the hold ends, and the herd stocks the water there
-- (FishService.stockFor: the second dive's water is empty with nobody near) while nobody sees it. The place is the
-- server's own, never one the client names; once per Config.Portal.Again a player, and only from a player the server
-- sees at the portal (BestService.nearPortal) or already in the second dive (NULLROOM u1, 2026-12-07: before that any
-- client could ask it from anywhere). Off (Config.Portal.On 0, or no To): nothing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dives = require(ReplicatedStorage.Shared.Dives)
local Net = require(ReplicatedStorage.Shared.Net)
local BestService = require(script.Parent.BestService)
local FishService = require(script.Parent.FishService)

local PortalService = {}

local STOCK_FOR = 12 -- seconds the landing is stocked for a player on the way (the pull, the hold, and after the cut)

function PortalService.Start()
	local last: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any)
		if action ~= "PortalStream" then
			return
		end
		local to = Config.Portal.To
		-- (in Studio a check switches the portal on for its Play with Workspace's "PortalOn" 1)
		local on = Config.Portal.On == 1 or (RunService:IsStudio() and workspace:GetAttribute("PortalOn") == 1)
		if not on or not to then
			return
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return
		end
		if not BestService.nearPortal(root.Position) and Dives.of(root.Position) ~= 2 then
			return
		end
		local now = os.clock()
		if now - (last[player] or -math.huge) < Config.Portal.Again then
			return
		end
		last[player] = now
		FishService.stockFor(player, to.Position, STOCK_FOR)
		task.spawn(function()
			local ok, err = pcall(function()
				player:RequestStreamAroundAsync(to.Position, 5)
			end)
			if not ok then
				warn("[PortalService] stream round the landing:", err)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return PortalService
