--!strict
-- Streaming ahead (perf round 3, docs/perf/round3.md; Config.Streaming). In a place that streams, a player's machine has
-- the map round where their character is (Workspace.StreamingMinRadius, StreamingTargetRadius). A fast rider goes
-- further in a few seconds than the near ring reaches, so the server asks for the map where they will be: their place
-- AheadLead seconds on, at the speed they went over the last look. Read from where they are, not from the physics, so a
-- hop placed by CFrame, a fish and a sub all count. One ask at a time a player (it yields), never one a frame.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local StreamService = {}

type Watch = { At: Vector3?, Clock: number, Asking: boolean }
local watched: { [Player]: Watch } = {}

-- Counts for checks (tools/perf): asks made, asks that failed
StreamService.Stats = { Asks = 0, Failed = 0, Last = Vector3.zero }

local function ask(player: Player, watch: Watch, at: Vector3)
	watch.Asking = true
	StreamService.Stats.Asks += 1
	StreamService.Stats.Last = at
	local ok = pcall(function()
		player:RequestStreamAroundAsync(at, math.max(Config.Streaming.AheadWait, 0.5))
	end)
	if not ok then
		StreamService.Stats.Failed += 1
	end
	watch.Asking = false
end

local function look(now: number)
	local s = Config.Streaming
	for _, player in Players:GetPlayers() do
		local watch = watched[player]
		if not watch then
			watch = { At = nil, Clock = now, Asking = false }
			watched[player] = watch
		end
		local w = watch :: Watch
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			w.At = nil
			continue
		end
		local at = root.Position
		local was, before = w.At, w.Clock
		w.At, w.Clock = at, now
		if not was or now - before <= 0 then
			continue
		end
		local velocity = (at - was) / (now - before)
		local speed = velocity.Magnitude
		-- (a respawn or a sub's drop moves us thousands of studs at once: not a speed; those ask for themselves)
		if speed < s.AheadFrom or speed > 3000 or w.Asking then
			continue
		end
		task.spawn(ask, player, w, at + velocity * s.AheadLead)
	end
end

function StreamService.Start()
	if not workspace.StreamingEnabled then
		return
	end
	Players.PlayerRemoving:Connect(function(player)
		watched[player] = nil
	end)
	while true do
		task.wait(math.max(Config.Streaming.AheadEvery, 0.1))
		if Config.Streaming.Ahead ~= 0 then
			look(os.clock())
		end
	end
end

return StreamService
