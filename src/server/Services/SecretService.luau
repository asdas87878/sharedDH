--!strict
-- Secret events (the user, 2026-12-03: "id like to add those, and make sure the mobile ui for it works";
-- docs/design/secret-events.md; Config.Secrets). Now and then (a draw every Secrets.Every seconds) a land may get its
-- own Secret (Secrets.Chance, at most Secrets.Most in the sea): one fish for the whole server, held in its land
-- (FishService: past the land's end, out of sight, it comes round to the land's start). The first player to tame it
-- and keep it has it, everyone is told (Net.News), and the fish leaves the sea with them. At the next draw the untamed
-- ones leave, out of sight. Net.Folder's "Secrets" attribute lists the ones swimming now ("land:Id,...", sorted), for
-- a player who joins late (SecretController).
-- Studio only: the workspace's "SecretNow" attribute ("draw", or a Secret's Id) draws now, or puts that one in now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local FishService = require(script.Parent.FishService)
local RideService = require(script.Parent.RideService)

type Wild = FishService.Wild

local SecretService = {}

local rng = Random.new()
-- the event's Secrets swimming now (not the ones leaving, nor one tamed)
local live: { [Wild]: boolean } = {}
-- each land's Secret (Config.Fish's Secrets, by their Home)
local byLand: { [number]: Config.FishType } = {}

local function publish()
	local list = {}
	for w in live do
		table.insert(list, `{w.Type.Home}:{w.Type.Id}`)
	end
	table.sort(list)
	Net.Folder:SetAttribute("Secrets", table.concat(list, ","))
end

local function count(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

-- That land's Secret in the sea, and everyone told; whether it came (not while one of its kind swims, nor while
-- someone is near every stretch of its land)
local function put(fishType: Config.FishType): boolean
	for w in live do
		if w.Type.Id == fishType.Id then
			return false
		end
	end
	local ok, made = pcall(FishService.putSecret, fishType)
	if not ok then
		warn("[SecretService] " .. fishType.Id .. ": " .. tostring(made))
		return false
	end
	if not made then
		return false
	end
	local w = made :: Wild
	live[w] = true
	w.Model.Destroying:Connect(function()
		if live[w] then
			live[w] = nil
			publish()
		end
	end)
	publish()
	Net.News:FireAllClients("Spawn", fishType.Id, fishType.Home)
	if RunService:IsStudio() then
		print(`[SecretService] {fishType.Id} swims in land {fishType.Home}`)
	end
	return true
end

-- The draw: the last one's untamed Secrets leave, and each land rolls for its own (in a shuffled order, so Most does not
-- always favour the first lands)
local function draw()
	local c = Config.Secrets
	for w in live do
		live[w] = nil
		FishService.endSecret(w)
	end
	publish()
	if c.On == 0 then
		return
	end
	local lands: { number } = {}
	for land in byLand do
		table.insert(lands, land)
	end
	for i = #lands, 2, -1 do
		local j = rng:NextInteger(1, i)
		lands[i], lands[j] = lands[j], lands[i]
	end
	for _, land in lands do
		if count() >= c.Most then
			break
		end
		if rng:NextNumber() < (c.Chance[land] or 0) then
			put(byLand[land])
		end
	end
end

-- A tame (RideService.onTamed): a Secret kept is that player's, and the server is told. (A Secret whose event ended
-- while they rode it counts too.)
local function onTamed(player: Player, w: Wild, kept: boolean)
	if not kept or not w.Secret or w.SecretTaken then
		return
	end
	live[w] = nil
	FishService.takeSecret(w, player)
	publish()
	Net.News:FireAllClients("Tamed", w.Type.Id, w.Type.Home, player.DisplayName)
	if RunService:IsStudio() then
		print(`[SecretService] {player.Name} tamed {w.Type.Id}`)
	end
end

function SecretService.Start()
	for _, fish in Config.Fish do
		if fish.Tier == "Secret" and fish.Reach >= 0 then
			byLand[fish.Home] = fish
		end
	end
	RideService.onTamed(onTamed)
	publish()
	task.spawn(function()
		local nextAt = os.clock() + Config.Secrets.First
		while true do
			task.wait(1)
			if os.clock() >= nextAt then
				nextAt = os.clock() + math.max(Config.Secrets.Every, 10)
				local ok, err = pcall(draw)
				if not ok then
					warn("[SecretService] the draw: " .. tostring(err))
				end
			end
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("SecretNow"):Connect(function()
			local what = workspace:GetAttribute("SecretNow")
			if type(what) ~= "string" or what == "" then
				return
			end
			workspace:SetAttribute("SecretNow", nil)
			if what == "draw" then
				local ok, err = pcall(draw)
				if not ok then
					warn("[SecretService] the draw: " .. tostring(err))
				end
				return
			end
			local fish = Config.FishById[what]
			if fish and fish.Tier == "Secret" then
				if not put(fish) then
					print(
						`[SecretService] {what} did not come (one swims already, or every stretch of its land is seen)`
					)
				end
			else
				warn("[SecretService] no Secret called " .. what)
			end
		end)
	end
end

return SecretService
