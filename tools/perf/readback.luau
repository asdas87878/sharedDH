--!nocheck
-- Pre-publish readback of the cloud place (from Oki's r1 publish check, 2026-12-06). Read only: touches nothing.
-- In Edit on the cloud place:  node ~/Projects/studio-runner/studio-run.mjs tools/perf/readback.luau
-- What must hold before File > Publish:
--   hosted = 4680 (MeshParts with an rbxassetid MeshId, Studio's CoreGui view cube not counted)
--   streaming, dockIsModel, streamService, hasStreamingConfig: all false for v114 as it is;
--     all true for the streaming publish (after stream_map.luau MODE='"apply"' and a sync of main)
--   portal = {}                                 (no PortalTest / PortalA..C left from captures)
--   zz = {}                                     (no ZZ* helper left by a check)
--   tankRootStill = "1"                         (r1's switch, read from the place's Config source)
--   running = false                             (Edit, not a playtest)
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local out = { meshParts = 0, hosted = 0, other = {}, portal = {}, zz = {} }
for _, svc in ipairs({ workspace, game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"),
	game:GetService("ServerScriptService"), game:GetService("StarterPlayer"), game:GetService("StarterGui"),
	game:GetService("Lighting") }) do
	for _, d in ipairs(svc:GetDescendants()) do
		if d:IsA("MeshPart") then
			out.meshParts += 1
			if string.find(d.MeshId, "rbxassetid://", 1, true) then
				out.hosted += 1
			elseif #out.other < 10 then
				table.insert(out.other, d:GetFullName() .. " " .. d.MeshId)
			end
		end
		if string.sub(d.Name, 1, 2) == "ZZ" then
			table.insert(out.zz, d:GetFullName())
		end
	end
end
for _, c in ipairs(workspace:GetDescendants()) do
	if c.Name == "PortalTest" or string.match(c.Name, "^Portal[ABC]$") then
		table.insert(out.portal, c:GetFullName())
	end
end
out.streaming = workspace.StreamingEnabled
out.streamingMin = workspace.StreamingMinRadius
out.streamingTarget = workspace.StreamingTargetRadius
local blockout = workspace:FindFirstChild("ClaudeBlockout")
local dock = blockout and blockout:FindFirstChild("Dock")
out.dockIsModel = dock ~= nil and dock:IsA("Model")
local server = game:GetService("ServerScriptService"):FindFirstChild("Server")
local services = server and server:FindFirstChild("Services")
out.streamService = services ~= nil and services:FindFirstChild("StreamService") ~= nil
local config = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
config = config and config:FindFirstChild("Config")
out.tankRootStill = config and string.match(config.Source, "TankRootStill%s*=%s*(%d)") or "missing"
out.hasStreamingConfig = config ~= nil and string.find(config.Source, "Config.Streaming", 1, true) ~= nil
out.running = RunService:IsRunning()
return HttpService:JSONEncode(out)
