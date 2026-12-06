"""A whole dive down the lane, measured for streaming (perf round 3, docs/perf/round3.md). Hugo's PC, studio-runner.
    python3 tools/perf/stream_dive.py install       (Edit: a server Script and a LocalScript, both named ZZStreamDive)
    node ~/Projects/studio-runner/studio-run.mjs play
    python3 tools/perf/stream_dive.py run [--fish EmberSerpent] [--from 120] [--to 23300] [--minutes 6] [--label x]
    node ~/Projects/studio-runner/studio-run.mjs stop
    python3 tools/perf/stream_dive.py remove        (must say "left 0"; never save or publish with them in)
The server seats the player on a fish just past the gate (RideService.sandboxReset, Studio only), with endless air and
no fails; the client steers it down the lane's middle at the fish's own speed (RideController.testLook: the fish goes
where the camera looks) to the lane's end, then the server sends the player home to the dock. All along the client
counts, in the same way with streaming on or off:
  pops      parts of the map that arrive within POP studs of the camera, in front of it (a pop near the player)
  near      the nearest such arrival, studs
  misses    looks down (every 0.2 s) where the lane's own floor (Lib/Course.laneFloor) says there is ground and no
            solid part is met within 25 studs of it (a floor not there yet)
  under     looks where the ridden fish is more than 15 studs under the lane's floor (a fall through)
  partial   wild fish seen without their PrimaryPart (a fish come in a part at a time)
  paused    times Player.GameplayPaused went on
  errors    warnings and errors in the output, ours and the engine's
  home      after the dive, the player on the dock: the floor under their feet found (1) or not (0)
and every 5 s a line: time, s down the lane, height, speed, parts of the map on this machine, memory.
Log: work/stream_dive/<label>.log; the last line is RESULT {json}.
"""
import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work" / "stream_dive"
RUN = str(Path.home() / "Projects" / "studio-runner" / "studio-run.mjs")

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local RideService = require(Services:WaitForChild("RideService"))
local FishService = require(Services:WaitForChild("FishService"))
local okStream, StreamService = pcall(require, Services:FindFirstChild("StreamService"))
local log = Instance.new("StringValue")
log.Name = "ZZSDLog"
log.Parent = SS
local report = Instance.new("RemoteEvent")
report.Name = "ZZSDReport"
report.Parent = RS
local function add(line)
	log.Value ..= line .. "\n"
end
local riding = "EmberSerpent"
local mount
report.OnServerEvent:Connect(function(player, line)
	line = tostring(line)
	add(line)
	-- the client's fish is stuck against a wall or a neck (the test's steering, not streaming): put it on again
	-- further down the lane, as a rider coming back would be
	local at = tonumber(string.match(line, "^STALL (%-?[%d%.]+)"))
	if at then
		local ok, problem = pcall(mount, player, riding, at)
		add(if ok then `server: remounted {riding} at s {math.floor(at)}` else "server ERROR " .. tostring(problem))
	end
end)
function mount(player, fish, s)
	riding = fish
	player:SetAttribute("AdminEndlessAir", true)
	player:SetAttribute("AdminNoFail", true)
	local kind = Config.FishById[fish]
	local tall = kind.Size.Y * (Config.BaseScale[fish] or 1)
	local lift = Config.Herd.RideHeight + 6 + math.max(0, tall / 2 + 4)
	local at = FishService.streamPoint(s, lift, 8)
	local flat = (FishService.streamPoint(s + 30, lift, 8) - at) * Vector3.new(1, 0, 1)
	if workspace.StreamingEnabled then
		pcall(player.RequestStreamAroundAsync, player, at, 8)
	end
	RideService.sandboxReset(player, nil, fish, "", { At = at, Along = flat.Unit })
end
RS:GetAttributeChangedSignal("ZZSDCmd"):Connect(function()
	local words = string.split(tostring(RS:GetAttribute("ZZSDCmd") or ""), " ")
	local player = Players:GetPlayers()[1]
	if not player then
		return
	end
	local ok, problem = pcall(function()
		if words[1] == "mount" then
			mount(player, words[2], tonumber(words[3]))
			add("server: mounted " .. words[2] .. " at s " .. words[3])
		elseif words[1] == "home" then
			RideService.sendHome(player)
			add("server: sent home")
		elseif words[1] == "stats" then
			local s = if okStream and StreamService then StreamService.Stats else nil
			add("server: stream asks " .. (if s then `{s.Asks} failed {s.Failed}` else "(no StreamService)")
				.. " streaming " .. tostring(workspace.StreamingEnabled))
		end
	end)
	if not ok then
		add("server ERROR " .. tostring(problem))
	end
end)
add("server up")
'''

CLIENT = r'''
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local report = RS:WaitForChild("ZZSDReport")
local function say(line)
	report:FireServer(line)
end
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local RideController = require(Client:WaitForChild("Controllers"):WaitForChild("RideController"))
local State = require(Client:WaitForChild("Lib"):WaitForChild("State"))
local Course = require(Client.Lib:WaitForChild("Course"))
local Shared = RS:WaitForChild("Shared")
local Lane = require(Shared:WaitForChild("Lane"))
local Endless = require(Shared:WaitForChild("Endless"))
local Net = require(Shared:WaitForChild("Net"))
local camera = workspace.CurrentCamera
local POP = 250

local errors = {}
LogService.MessageOut:Connect(function(message, kind)
	if kind == Enum.MessageType.MessageWarning or kind == Enum.MessageType.MessageError then
		if #errors < 60 and not string.find(message, "ZZSD", 1, true) then
			table.insert(errors, kind.Name .. ": " .. string.sub(message, 1, 300))
		end
	end
end)

local function laneOf()
	local json = Net.Folder:GetAttribute("LanePath")
	local laps = Net.Folder:GetAttribute("EndlessLaps")
	Endless.begin(if type(laps) == "number" then laps else 0)
	return Lane.build(State.Zones, if type(json) == "string" and json ~= "" then json else nil)
end

local map = workspace:WaitForChild("ClaudeBlockout")
local mapParts = 0
for _, d in map:GetDescendants() do
	if d:IsA("BasePart") then
		mapParts += 1
	end
end
local m = { pops = 0, near = math.huge, arrived = 0, misses = 0, under = 0, partial = 0, paused = 0, looks = 0,
	stalls = {}, popList = {}, missList = {} }
local mountedAt = os.clock()
local quietUntil = 0
local sNow = 0
local began = os.clock()
-- a mount (the first, or after a stall) is a teleport: what arrives in the next 4 s is the teleport's, not a pop
RS:GetAttributeChangedSignal("ZZSDCmd"):Connect(function()
	if string.find(tostring(RS:GetAttribute("ZZSDCmd")), "^mount") then
		quietUntil = os.clock() + 4
		mountedAt = os.clock()
	end
end)
map.DescendantAdded:Connect(function(d)
	if not d:IsA("BasePart") then
		return
	end
	mapParts += 1
	m.arrived += 1
	if os.clock() < quietUntil then
		return
	end
	local cam = camera.CFrame
	local off = d.Position - cam.Position
	local gap = off.Magnitude - math.max(d.Size.X, d.Size.Y, d.Size.Z) / 2
	if gap < POP and off.Unit:Dot(cam.LookVector) > 0.3 then
		m.pops += 1
		m.near = math.min(m.near, math.max(gap, 0))
		if #m.popList < 40 then
			table.insert(m.popList, string.format("t %.1f s %.0f gap %.0f %s %s", os.clock() - began, sNow,
				math.max(gap, 0), string.gsub(d:GetFullName(), "^Workspace%.ClaudeBlockout%.", ""),
				tostring(Vector3.new(math.floor(d.Size.X), math.floor(d.Size.Y), math.floor(d.Size.Z)))))
		end
	end
end)
map.DescendantRemoving:Connect(function(d)
	if d:IsA("BasePart") then
		mapParts -= 1
	end
end)
player:GetPropertyChangedSignal("GameplayPaused"):Connect(function()
	if player.GameplayPaused then
		m.paused += 1
	end
end)

local down = RaycastParams.new()
down.FilterType = Enum.RaycastFilterType.Exclude
down.RespectCanCollide = true

local function memory()
	local g = Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsParts)
	local i = Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.Internal)
	return string.format("mem %.0f MB (parts gfx %.0f, internal %.0f)", Stats:GetTotalMemoryUsageMb(), g, i)
end

local function body(): BasePart?
	local fish = State.Fish
	if fish and fish.PrimaryPart then
		return fish.PrimaryPart
	end
	local c = player.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function dive(to: number, minutes: number)
	local lane = laneOf()
	began = os.clock()
	local lastLine, lastLook, lastFish = 0, 0, 0
	local progS, progT = -math.huge, os.clock()
	while os.clock() - began < minutes * 60 do
		RunService.RenderStepped:Wait()
		local root = body()
		if root then
			local at = root.Position
			local s = Lane.project(lane, at)
			sNow = s
			if s >= to then
				break
			end
			local now0 = os.clock()
			if s > progS + 40 then
				progS, progT = s, now0
			elseif now0 - progT > 6 and now0 > quietUntil then
				-- stuck: the steering's fault, not streaming's (it happens with streaming off too); on again further down
				table.insert(m.stalls, math.floor(s))
				local again = math.min(s + 250, to)
				say(string.format("STALL %.0f", again))
				quietUntil = now0 + 4
				mountedAt = now0
				progS, progT = again, now0 + 6
			end
			local ahead = Lane.at(lane, math.min(s + 140, lane.Length))
			local goal = ahead + Vector3.new(0, 14, 0)
			local way = goal - at
			local yaw = math.atan2(-way.X, -way.Z)
			local camYaw = select(2, camera.CFrame:ToOrientation())
			local off = math.deg((yaw - camYaw + math.pi) % (2 * math.pi) - math.pi)
			local pitch = math.deg(math.atan2(way.Y, Vector2.new(way.X, way.Z).Magnitude))
			RideController.testLook(off, math.clamp(pitch, -50, 50))
			local now = os.clock()
			if now - lastLook > 0.2 then
				lastLook = now
				m.looks += 1
				local skip = { camera }
				for _, p in Players:GetPlayers() do
					if p.Character then
						table.insert(skip, p.Character)
					end
				end
				local fishFolder = workspace:FindFirstChild("Fish")
				if fishFolder then
					table.insert(skip, fishFolder)
				end
				down.FilterDescendantsInstances = skip
				local floor = Course.laneFloor(at)
				if floor then
					local hit = workspace:Raycast(at + Vector3.new(0, 3, 0), Vector3.new(0, -600, 0), down)
					if not hit or hit.Position.Y < floor - 25 then
						m.misses += 1
						if #m.missList < 30 then
							table.insert(m.missList, string.format("t %.1f s %.0f y %.0f floor %.0f hit %s, %.1f s after a mount",
								now - began, s, at.Y, floor, if hit then string.format("%.0f %s", hit.Position.Y,
									hit.Instance:GetFullName()) else "none", now - mountedAt))
						end
					end
					if at.Y < floor - 15 then
						m.under += 1
					end
				end
			end
			if now - lastFish > 1 then
				lastFish = now
				local fishFolder = workspace:FindFirstChild("Fish")
				for _, f in if fishFolder then fishFolder:GetChildren() else {} do
					if f:IsA("Model") and not f.PrimaryPart then
						m.partial += 1
					end
				end
			end
			if now - lastLine > 5 then
				lastLine = now
				local v = root.AssemblyLinearVelocity.Magnitude
				say(string.format("t %5.1f  s %6.0f  y %6.0f  v %4.0f  mode %s  map parts %6d  pops %d (near %s)  misses %d  under %d  %s",
					now - began, s, at.Y, v, tostring(State.Mode), mapParts, m.pops,
					if m.near < math.huge then string.format("%.0f", m.near) else "-", m.misses, m.under, memory()))
			end
		end
	end
	RideController.testLook(nil)
	return sNow, os.clock() - began
end

RS:GetAttributeChangedSignal("ZZSDGo"):Connect(function()
	local raw = RS:GetAttribute("ZZSDGo")
	if type(raw) ~= "string" or raw == "" then
		return
	end
	local a = HttpService:JSONDecode(raw)
	say("client: dive to " .. a.to .. " " .. memory() .. " map parts " .. mapParts)
	local reached, secs = dive(a.to, a.minutes)
	say(string.format("client: reached s %.0f in %.0f s; %s; map parts %d", reached, secs, memory(), mapParts))
	-- home: sent back to the dock by the server, then the floor under our feet
	quietUntil = os.clock() + 6
	RS:SetAttribute("ZZSDHome", (RS:GetAttribute("ZZSDHome") or 0) + 1)
	local home = 0
	local t0 = os.clock()
	while os.clock() - t0 < 20 do
		task.wait(0.5)
		local c = player.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r and State.Mode == "Dock" then
			down.FilterDescendantsInstances = { camera, c }
			local hit = workspace:Raycast(r.Position, Vector3.new(0, -12, 0), down)
			if hit then
				home = 1
				break
			end
		end
	end
	task.wait(4)
	local result = {
		reached = math.floor(reached), seconds = math.floor(secs), pops = m.pops,
		near = if m.near < math.huge then math.floor(m.near) else nil, arrived = m.arrived, misses = m.misses,
		looks = m.looks, under = m.under, stalls = m.stalls, popList = m.popList, missList = m.missList, partial = m.partial, paused = m.paused, home = home,
		mapParts = mapParts, memory = memory(), errors = errors, streaming = workspace.StreamingEnabled,
	}
	say("RESULT " .. HttpService:JSONEncode(result))
	say("DONE")
end)
say("client up, streaming " .. tostring(workspace.StreamingEnabled) .. ", map parts " .. mapParts)
'''


def runner(*args, timeout=200):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    if r.returncode != 0:
        raise SystemExit(f"runner {args[:2]}: {r.stdout}{r.stderr}")
    return r.stdout.strip()


def long_string(s: str) -> str:
    n = 0
    while ("]" + "=" * n + "]") in s:
        n += 1
    return "[" + "=" * n + "[" + s + "]" + "=" * n + "]"


def install():
    code = f"""
local SSS = game:GetService("ServerScriptService")
local SP = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, where in {{ SSS, SP }} do
	local old = where:FindFirstChild("ZZStreamDive")
	if old then old:Destroy() end
end
local s = Instance.new("Script")
s.Name = "ZZStreamDive"
s.Source = {long_string(SERVER)}
s.Parent = SSS
local c = Instance.new("LocalScript")
c.Name = "ZZStreamDive"
c.Source = {long_string(CLIENT)}
c.Parent = SP
return "installed " .. #s.Source .. " + " .. #c.Source
"""
    path = OUT / "install.luau"
    OUT.mkdir(parents=True, exist_ok=True)
    path.write_text(code)
    print(runner(str(path)))


def remove():
    print(runner("--code", """
local n = 0
for _, where in { game:GetService("ServerScriptService"), game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts") } do
	local old = where:FindFirstChild("ZZStreamDive")
	if old then old:Destroy() end
end
for _, d in game:GetDescendants() do
	local ok, name = pcall(function() return d.Name end)
	if ok and name == "ZZStreamDive" then n += 1 end
end
return "left " .. n
"""))


def server(code: str, timeout=60) -> str:
    return runner("--ctx", "server", "--timeout", str(timeout), "--code", code, timeout=timeout + 20)


def log_text() -> str:
    return server('local v = game.ServerStorage:FindFirstChild("ZZSDLog") return v and v.Value or ""')


def run(fish: str, start: float, to: float, minutes: float, label: str):
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"{label}.log"
    seen = 0
    for _ in range(60):
        if "client up" in log_text():
            break
        time.sleep(2)
    else:
        raise SystemExit("the playtest's helpers are not up (install, then play)")
    server(f'game.ReplicatedStorage:SetAttribute("ZZSDCmd", "mount {fish} {start} " .. os.clock()) return "ok"')
    time.sleep(6)
    go = json.dumps({"to": to, "minutes": minutes})
    server(f"game.ReplicatedStorage:SetAttribute(\"ZZSDGo\", {long_string(go)}) return 'ok'")
    homed = False
    deadline = time.time() + minutes * 60 + 120
    while time.time() < deadline:
        time.sleep(5)
        text = log_text()
        new = text[seen:]
        seen = len(text)
        if new:
            sys.stdout.write(new)
            sys.stdout.flush()
            with out.open("a") as f:
                f.write(new)
        if not homed and "client: reached" in text:
            homed = True
            server('game.ReplicatedStorage:SetAttribute("ZZSDCmd", "home " .. os.clock()) return "ok"')
        if "DONE" in text:
            server('game.ReplicatedStorage:SetAttribute("ZZSDCmd", "stats " .. os.clock()) return "ok"')
            time.sleep(1)
            tail = log_text()[seen:]
            sys.stdout.write(tail)
            with out.open("a") as f:
                f.write(tail)
            print(f"log: {out}")
            return
    raise SystemExit(f"no DONE in time; log so far: {out}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("verb", choices=["install", "remove", "run"])
    ap.add_argument("--fish", default="EmberSerpent")
    ap.add_argument("--from", dest="start", type=float, default=120)
    ap.add_argument("--to", type=float, default=23300)
    ap.add_argument("--minutes", type=float, default=6)
    ap.add_argument("--label", default="dive")
    a = ap.parse_args()
    if a.verb == "install":
        install()
    elif a.verb == "remove":
        remove()
    else:
        run(a.fish, a.start, a.to, a.minutes, a.label)


if __name__ == "__main__":
    sys.exit(main())
