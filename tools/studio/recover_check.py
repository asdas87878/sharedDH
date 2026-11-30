"""Every way back from a dive, then a playable dock and a second dive (NULLROOM recover, 2026-11-30).
On Hugo's PC (studio-runner); Studio open on the place, in Edit, nobody playing in it.
    python tools/studio/recover_check.py install | remove   (in Edit, before Play / after the stop)
    python tools/studio/recover_check.py run [names...]     (in a playtest; all cases, or the ones named)
    python tools/studio/recover_check.py all [names...]     (install, Play, run, stop, remove, mouse and camera put back)
Each case starts on the dock: walks off the lip (the leap, the dive's hop, a fish by itself), does its thing, waits for the
dock, then asks whether the dock is playable: the client's mode and the server's state both Dock, no PlatformStand, no
float push or turn, no fail grab or ragdoll joint left, the joints back, standing on a floor, and a walk that moves the
body along the ground. Then the next case dives again from there (the second dive).
Cases:
  fail          RideService.forceFail on the fish (as Oxygen running out: the fish's own outcome)
  fail:<Kind>   the same with one outcome (Throw, Chomp, Gulp, Wrap, Roll, Flip, Shell, Coil, Pin)
  miss          a hop with no fish to grab (Lock.Allow says no to all): the short drown
  hopfail       forceFail while in the hop
  race          the death's end and a hop pressed in the same moment (sendHome, then the Jump on the same frame)
  homehop       sent home while in the hop
  kill:<when>   the body killed (Health 0) while Riding, Jumping, Failing, Drowning or Leaping; back on a new body
  sub           the submarine trip (tier 1 to land 2), let go at the drop, then the fail; sub:kill killed in the trip,
                sub:home sent home in the trip (the sub is put away again after each)
  seahorse      seated on the trainer ride, then killed: back on a new body
  clip:<what>   the clip probe (camera, rider, ridden fish inside the map's solid parts, frame by frame) over: ride (a
                30 s ride steered left and right), big (a Colossal Blue Whale, 30 s), sub (the whole trip), seahorse (8 s
                on the trainer), dock (a fail and the return to the dock)
LAG=0.25 before `all`: Studio's IncomingReplicationLag for the playtest (seconds; put back to 0 after), a real ping.
Log: work/recover_check/run.log (one line a case, then the probe's numbers).
"""
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")
NAME = "ZZRecoverCheck"
OUT = ROOT / "work/recover_check"

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
Players.RespawnTime = 1
local bodies = 0
local function tag(character)
	bodies += 1
	character:SetAttribute("ZZBody", bodies)
end
for _, p in Players:GetPlayers() do
	if p.Character then
		tag(p.Character)
	end
	p.CharacterAdded:Connect(tag)
end
Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(tag)
end)
local report = Instance.new("RemoteEvent")
report.Name = "ZZRecReport"
report.Parent = RS
local out = Instance.new("StringValue")
out.Name = "ZZRecOut"
out.Parent = SS
local heard, events = {}, {}
report.OnServerEvent:Connect(function(player, kind, text)
	if kind == "race" then
		-- the death's end, on the frame the client's hop leaves: the Jump arrives after it
		RideService.sendHome(player)
		table.insert(events, "race|home sent")
	elseif kind == "log" then
		if #heard < 200 then
			table.insert(heard, tostring(text))
		end
	elseif #events < 3000 then
		table.insert(events, tostring(text))
	end
end)
local function v3(v)
	return { math.floor(v.X * 10 + 0.5) / 10, math.floor(v.Y * 10 + 0.5) / 10, math.floor(v.Z * 10 + 0.5) / 10 }
end
local function answer(player, what, arg)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if what == "state" then
		return {
			state = RideService.stateOf(player),
			attr = player:GetAttribute("State"),
			root = root and v3(root.Position),
			ps = humanoid and humanoid.PlatformStand,
			health = humanoid and humanoid.Health,
			ragdoll = character and character:GetAttribute("Ragdoll"),
			phase = player:GetAttribute("SubPhase"),
			onRide = player:GetAttribute("TrainerRide"),
			char = character and character:GetAttribute("ZZBody"),
		}
	elseif what == "fail" then
		return { failed = RideService.forceFail(player, if arg ~= "" then arg else nil) }
	elseif what == "home" then
		RideService.sendHome(player)
		return { state = RideService.stateOf(player) }
	elseif what == "sub" then -- "tier,land": bought up to that tier, equipped, the land picked (SubService's test door)
		local t = SS:WaitForChild("SubTest")
		local tier, land = string.match(arg, "(%d+),(%d+)")
		t:Invoke("give", player.UserId, 1e13)
		for _ = 1, tonumber(tier) do
			t:Invoke("buy", player.UserId)
		end
		t:Invoke("equip", player.UserId, tonumber(tier))
		return HttpService:JSONDecode(t:Invoke("pick", player.UserId, tonumber(land), ""))
	elseif what == "subhome" then
		local t = SS:WaitForChild("SubTest")
		t:Invoke("equip", player.UserId, 0)
		return HttpService:JSONDecode(t:Invoke("pick", player.UserId, 0, ""))
	elseif what == "seahorse" then
		-- stood beside the player's own pen's ride, inside the walk-up reach (as full_check.py)
		local RideStyles = require(RS.Shared.RideStyles)
		local plot = workspace.ClaudeBlockout.Dock.Plots:FindFirstChild(tostring(player:GetAttribute("Plot")))
		local ride = plot and plot:FindFirstChild("TrainerRide")
		if not ride then
			return { error = "no ride" }
		end
		local base = ride:GetAttribute("SpringBase")
		local at = base.Position + base.LookVector * (RideStyles.Trainer.Reach - 1.5) + Vector3.new(0, 4, 0)
		character:PivotTo(CFrame.lookAt(at, at - base.LookVector))
		return { at = v3(at) }
	elseif what == "air" then
		-- endless air and no fail for this rider (the admin's switches), so a long ride for the clip probe ends by itself
		player:SetAttribute("AdminEndlessAir", arg == "on" or nil)
		player:SetAttribute("AdminNoFail", arg == "on" or nil)
		return { air = arg }
	elseif what == "big" then
		-- a try-out fish of that kind at that size, and seated on it (the sandbox's reset, Studio only)
		local id, size = string.match(arg, "([^,]+),([^,]+)")
		workspace:SetAttribute("TestSize", size)
		RideService.sandboxReset(player, 0, id)
		task.delay(3, function()
			workspace:SetAttribute("TestSize", nil)
		end)
		return { asked = id .. " " .. size }
	elseif what == "kill" then
		if humanoid then
			humanoid.Health = 0
		end
		return { killed = humanoid ~= nil, state = RideService.stateOf(player) }
	elseif what == "ping" then
		local t = os.clock()
		player:SetAttribute("ZZPing", t)
		local back = nil
		local c = report.OnServerEvent:Connect(function(_, kind, got)
			if kind == "pong" and got == t then
				back = os.clock() - t
			end
		end)
		local s = os.clock()
		repeat task.wait() until back or os.clock() - s > 5
		c:Disconnect()
		return { rtt = back }
	elseif what == "events" then
		return { events = events }
	elseif what == "logs" then
		local server = {}
		for _, m in LogService:GetLogHistory() do
			if m.messageType == Enum.MessageType.MessageWarning or m.messageType == Enum.MessageType.MessageError then
				table.insert(server, m.messageType.Name .. ": " .. string.sub(m.message, 1, 300))
			end
		end
		return { server = server, client = heard }
	end
	return { error = "no such command" }
end
RS:GetAttributeChangedSignal("RecCmd"):Connect(function()
	local cmd = RS:GetAttribute("RecCmd")
	if type(cmd) ~= "string" then
		return
	end
	local what, arg = string.match(cmd, "^([^|]*)|([^|]*)|")
	local player = Players:GetPlayers()[1]
	local ok, got = pcall(function()
		return if player then answer(player, what, arg) else { error = "no player" }
	end)
	out.Value = cmd .. "\n" .. HttpService:JSONEncode(if ok then got else { error = tostring(got) })
end)
'''

CLIENT = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local report = RS:WaitForChild("ZZRecReport")
local player = Players.LocalPlayer
local t0 = os.clock()
local sent = 0
local function log(message, kind)
	if (kind == Enum.MessageType.MessageWarning or kind == Enum.MessageType.MessageError) and sent < 150 then
		sent += 1
		report:FireServer("log", kind.Name .. ": " .. string.sub(message, 1, 300))
	end
end
for _, m in LogService:GetLogHistory() do
	log(m.message, m.messageType)
end
LogService.MessageOut:Connect(log)
local function ev(text)
	report:FireServer("ev", string.format("%.2f|%s", os.clock() - t0, text))
end
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local State = require(Client:WaitForChild("Lib"):WaitForChild("State"))
local Actions = require(Client.Lib:WaitForChild("Actions"))
local Lock = require(Client.Lib:WaitForChild("Lock"))
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Config = require(RS.Shared:WaitForChild("Config"))
local UP = Vector3.yAxis
local FLAT = Vector3.new(1, 0, 1)

local function controls(on)
	local ok, module = pcall(function()
		return require(player.PlayerScripts:WaitForChild("PlayerModule", 5)):GetControls()
	end)
	if ok and module then
		if on then
			module:Enable()
		else
			module:Disable()
		end
	end
end
local function params()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local list = { workspace.CurrentCamera }
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	p.FilterDescendantsInstances = list
	p.RespectCanCollide = true
	p.IgnoreWater = true
	return p
end
local function lip()
	local dock = Net.Folder:GetAttribute("Dock")
	if typeof(dock) ~= "CFrame" then
		return nil
	end
	local out = (dock.LookVector * FLAT).Unit
	local from = dock.Position + UP * 4
	local floor = nil
	for step = 0, 800 do
		local at = from + out * (step * 0.5)
		local hit = workspace:Raycast(at, -UP * 40, params())
		if not hit then
			if not floor then
				return nil
			end
			local edge = from + out * math.max(step * 0.5 - 0.5, 0)
			return Vector3.new(edge.X, floor, edge.Z), out
		end
		floor = hit.Position.Y
	end
	return nil
end
-- stood a run-up behind the lip and walked off it until we are in the water (12 s at most); `killAt`: "Leaping" kills the
-- body (on the server) the moment the leap begins
local busy = false
local function walk(killAt)
	if busy then
		return
	end
	local lipAt, out = lip()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not lipAt or not root or not humanoid then
		ev("walk|none|" .. (if lipAt then "no character" else "no lip found"))
		return
	end
	busy = true
	local height = if humanoid.RigType == Enum.HumanoidRigType.R15 then humanoid.HipHeight + root.Size.Y / 2 else 3
	local stand = lipAt - out * 16 + UP * (height + 0.2)
	controls(false)
	humanoid:Move(Vector3.zero)
	character:PivotTo(CFrame.lookAt(stand, stand + out))
	root.AssemblyLinearVelocity = Vector3.zero
	task.wait(0.8)
	ev(string.format("walk|start|mode=%s", State.Mode))
	local started = os.clock()
	local told = false
	while os.clock() - started < 12 and State.Mode == "Dock" and player.Character == character do
		humanoid:Move(if State.Leaping then Vector3.zero else out)
		if killAt == "Leaping" and State.Leaping and not told then
			told = true
			report:FireServer("ev", string.format("%.2f|leaping|now", os.clock() - t0))
		end
		RunService.RenderStepped:Wait()
	end
	humanoid:Move(Vector3.zero)
	controls(true)
	ev(string.format("walk|end|%.2f s mode=%s", os.clock() - started, State.Mode))
	busy = false
end
-- Is the dock playable? Everything that has held a floating body before, read off our own machine, then a short walk.
local function probe()
	if busy then
		return
	end
	busy = true
	local character, root, humanoid = State.character()
	local got = { mode = State.Mode, attr = player:GetAttribute("State"), leaping = State.Leaping,
		tankRide = player:GetAttribute("TankRide") }
	if character and root and humanoid then
		got.ps = humanoid.PlatformStand
		got.hstate = humanoid:GetState().Name
		got.anchored = root.Anchored
		got.ragdoll = character:GetAttribute("Ragdoll")
		got.floor = humanoid.FloorMaterial.Name
		got.walkSpeed = humanoid.WalkSpeed
		got.y = math.floor(root.Position.Y * 10) / 10
		got.surfaceY = Config.Oxygen.SurfaceY
		local movers, off = {}, 0
		for _, d in character:GetDescendants() do
			if d:IsA("Constraint") and d.Enabled and not d:IsA("BallSocketConstraint") and not d:IsA("RigidConstraint")
				and not d:IsA("AnimationConstraint") or d:IsA("BodyMover") then
				table.insert(movers, d.ClassName .. ":" .. d.Name)
			elseif d:IsA("BallSocketConstraint") and string.sub(d.Name, 1, 8) == "Ragdoll_" then
				table.insert(movers, "Ragdoll:" .. d.Name)
			elseif d:IsA("Motor6D") and not d.Enabled then
				off += 1
			end
		end
		got.movers = movers
		got.jointsOff = off
		-- a walk away from the water, then back: does the body move along the ground?
		local dock = Net.Folder:GetAttribute("Dock")
		local inland = if typeof(dock) == "CFrame" then -(dock.LookVector * FLAT).Unit else root.CFrame.LookVector * FLAT
		local from = root.Position
		controls(false)
		local t = os.clock()
		local highest = from.Y
		while os.clock() - t < 1.2 do
			humanoid:Move(inland)
			highest = math.max(highest, root.Position.Y)
			RunService.RenderStepped:Wait()
		end
		humanoid:Move(Vector3.zero)
		controls(true)
		local moved = root.Position - from
		got.walked = math.floor((moved * FLAT).Magnitude * 10) / 10
		got.walkDy = math.floor(moved.Y * 10) / 10
		got.rose = math.floor((highest - from.Y) * 10) / 10
		got.floorAfter = humanoid.FloorMaterial.Name
		got.hstateAfter = humanoid:GetState().Name
		local cam = workspace.CurrentCamera
		got.camType = cam.CameraType.Name
		got.camSubject = cam.CameraSubject and cam.CameraSubject.ClassName or "nil"
	end
	ev("probe|" .. HttpService:JSONEncode(got))
	busy = false
end

-- The clip probe (clip:on / clip:off): each frame, is the camera inside the map's solid parts (a 0.4 stud ball where
-- it stands), is the rider's root, is the ridden fish's root box? Exact shapes (GetPartsInPart), not bounding boxes.
local clip = nil
local ball = Instance.new("Part")
ball.Shape = Enum.PartType.Ball
ball.Size = Vector3.one * 0.8
ball.Anchored = true
ball.CanCollide = false
ball.CanTouch = false
ball.Transparency = 1
ball.Name = "ZZClipBall"
local rball = ball:Clone()
rball.Size = Vector3.one * 1.6
local function solids()
	local m = workspace:FindFirstChild("ClaudeBlockout")
	local list = {}
	local lane = m and m:FindFirstChild("Lane")
	for _, name in { "Walls", "Ground", "Seabed", "Barrier" } do
		local f = lane and lane:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	local dock = m and m:FindFirstChild("Dock")
	if dock then
		table.insert(list, dock)
	end
	local o = OverlapParams.new()
	o.FilterType = Enum.RaycastFilterType.Include
	o.FilterDescendantsInstances = list
	o.RespectCanCollide = true
	return o
end
local function clipStep()
	local c = clip
	if not c then
		return
	end
	c.frames += 1
	local cam = workspace.CurrentCamera
	ball.CFrame = CFrame.new(cam.CFrame.Position)
	local hits = workspace:GetPartsInPart(ball, c.params)
	if #hits > 0 then
		c.cam += 1
		if #c.camAt < 6 and os.clock() - c.camSaid > 0.5 then
			c.camSaid = os.clock()
			local p = cam.CFrame.Position
			table.insert(c.camAt, string.format("%s %s (%.0f,%.0f,%.0f) %s", State.Mode, hits[1]:GetFullName():gsub("Workspace.ClaudeBlockout.", ""), p.X, p.Y, p.Z, cam.CameraType.Name))
		end
	end
	local _, root = State.character()
	if root then
		rball.CFrame = CFrame.new(root.Position)
		local got = workspace:GetPartsInPart(rball, c.params)
		if #got > 0 then
			c.rider += 1
			if #c.riderAt < 6 and os.clock() - c.riderSaid > 0.5 then
				c.riderSaid = os.clock()
				local p = root.Position
				table.insert(c.riderAt, string.format("%s %s (%.0f,%.0f,%.0f)", State.Mode, got[1]:GetFullName():gsub("Workspace.ClaudeBlockout.", ""), p.X, p.Y, p.Z))
			end
		end
	end
	local fish = State.Fish
	local fr = fish and fish.PrimaryPart
	if fr then
		c.fishFrames += 1
		local got = workspace:GetPartsInPart(fr, c.params)
		if #got > 0 then
			c.fish += 1
			if #c.fishAt < 6 and os.clock() - c.fishSaid > 0.5 then
				c.fishSaid = os.clock()
				local p = fr.Position
				table.insert(c.fishAt, string.format("%s size %s %s (%.0f,%.0f,%.0f)", tostring(fish:GetAttribute("FishType")), tostring(fish:GetAttribute("Size")), got[1]:GetFullName():gsub("Workspace.ClaudeBlockout.", ""), p.X, p.Y, p.Z))
			end
		end
	end
end
RunService.RenderStepped:Connect(clipStep)
workspace:GetAttributeChangedSignal("RecDo"):Connect(function()
	local what, arg = string.match(tostring(workspace:GetAttribute("RecDo")), "^([^|]*)|([^|]*)|")
	if what == "walk" then
		task.spawn(walk, arg)
	elseif what == "probe" then
		task.spawn(probe)
	elseif what == "nolock" then
		Lock.Allow = if arg == "on" then function()
			return false
		end else nil
		ev("nolock|" .. arg)
	elseif what == "jump" then
		ev("jump|" .. tostring(Actions.jump()))
	elseif what == "steer" then
		local RideController = require(Client.Controllers.RideController)
		if not RideController.ZZMove then
			RideController.ZZMove = RideController.moveVector
		end
		local x = tonumber(arg)
		RideController.moveVector = if x then function()
			return Vector3.new(x, 0, 0)
		end else RideController.ZZMove
	elseif what == "clip" and arg == "on" then
		ball.Parent = workspace.CurrentCamera
		rball.Parent = workspace.CurrentCamera
		clip = { params = solids(), frames = 0, cam = 0, rider = 0, fish = 0, fishFrames = 0, camAt = {}, riderAt = {},
			fishAt = {}, camSaid = 0, riderSaid = 0, fishSaid = 0 }
	elseif what == "clip" and arg == "off" and clip then
		local c = clip
		clip = nil
		c.params = nil
		ev("clip|" .. HttpService:JSONEncode(c))
	elseif what == "race" then
		-- the server sends us home on this word; the hop leaves on the same frame, before its answer can be here
		report:FireServer("race")
		ev("racejump|" .. tostring(Actions.jump()))
	end
end)
player:GetAttributeChangedSignal("ZZPing"):Connect(function()
	report:FireServer("pong", player:GetAttribute("ZZPing"))
end)
ev("ready|mode=" .. State.Mode)
local mode = State.Mode
RunService.RenderStepped:Connect(function()
	if State.Mode ~= mode then
		ev(string.format("mode|%s>%s|server=%s", mode, State.Mode, tostring(player:GetAttribute("State"))))
		mode = State.Mode
	end
end)
'''


def run(args, timeout=180):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def edit(code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=os.environ.get("TMPDIR")) as f:
        f.write(code)
    try:
        return run([f.name])
    finally:
        os.unlink(f.name)


def lua(v):
    return "[==[" + str(v) + "]==]"


def install(remove=False):
    return edit(f"""local sss = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, at in {{ sss, sps }} do
	local old = at:FindFirstChild("{NAME}")
	if old then old:Destroy() end
end
workspace:SetAttribute("RecDo", nil)
game:GetService("ReplicatedStorage"):SetAttribute("RecCmd", nil)
if {"true" if remove else "false"} then
	return "removed"
end
local s = Instance.new("Script")
s.Name = "{NAME}"
s.Source = {lua(SERVER)}
s.Parent = sss
local c = Instance.new("LocalScript")
c.Name = "{NAME}"
c.Source = {lua(CLIENT)}
c.Parent = sps
return "installed " .. #s.Source .. " " .. #c.Source
""")


def cmd(what, arg="", wait=8.0):
    stamp = f"{what}|{arg}|{time.time()}"
    out = run(["--ctx", "server", "--code",
               f"local RS = game:GetService('ReplicatedStorage') local o = game:GetService('ServerStorage'):WaitForChild('ZZRecOut', 5) "
               f"if not o then return 'no helper' end RS:SetAttribute('RecCmd', {lua(stamp)}) local t = os.clock() "
               f"repeat task.wait(0.05) until string.sub(o.Value, 1, #{lua(stamp)}) == {lua(stamp)} or os.clock() - t > {wait} return o.Value"])
    at = out.find(stamp + "\n")
    if at < 0:
        raise SystemExit(f"no answer to {what}: {out[-400:]}")
    return json.JSONDecoder().raw_decode(out[at + len(stamp) + 1:])[0]


def do(what, arg=""):
    run(["--ctx", "server", "--code", f"workspace:SetAttribute('RecDo', {lua(what + '|' + arg + '|' + str(time.time()))}) return 'ok'"])


def until(test, seconds=6.0, every=0.3):
    end = time.time() + seconds
    while True:
        s = cmd("state")
        if test(s) or time.time() > end:
            return s
        time.sleep(every)


def events(since=0):
    got = []
    for row in cmd("events").get("events", [])[since:]:
        p = row.split("|", 2)
        if len(p) >= 2 and p[0].replace(".", "", 1).isdigit():
            got.append((float(p[0]), p[1], p[2] if len(p) > 2 else ""))
        else:
            got.append((0.0, p[0], "|".join(p[1:])))
    return got


def count():
    return len(cmd("events").get("events", []))


def wait_event(since, test, seconds):
    end = time.time() + seconds
    while True:
        got = events(since)
        hit = [e for e in got if test(e)]
        if hit or time.time() > end:
            return hit
        time.sleep(0.3)


def playing():
    try:
        return json.loads(run(["status"]))["connected"]["server"]
    except (ValueError, KeyError):
        return -1


CASES = ["fail", "fail:Throw", "fail:Chomp", "fail:Gulp", "fail:Wrap", "fail:Roll", "fail:Flip", "fail:Shell", "fail:Coil",
         "fail:Pin", "miss", "hopfail", "race", "homehop", "kill:Riding", "kill:Jumping", "kill:Failing", "kill:Drowning",
         "kill:Leaping", "sub", "sub:kill", "sub:home", "seahorse", "fail"]


def checks(names):
    OUT.mkdir(parents=True, exist_ok=True)
    lines, fails = [], []

    def say(text):
        lines.append(text)
        print(text, flush=True)

    def expect(name, ok, detail=""):
        say(("ok    " if ok else "FAIL  ") + name + (f"   [{detail}]" if detail else ""))
        if not ok:
            fails.append(name)
        return ok

    say("replication lag " + os.environ.get("LAG", "0"))
    say(time.strftime("recover check, %Y-%m-%d %H:%M:%S") + ", git " + subprocess.run(
        ["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True, cwd=ROOT).stdout.strip() + (
        " (+ changes)" if subprocess.run(["git", "status", "--porcelain", "src"], capture_output=True, text=True, cwd=ROOT).stdout.strip() else ""))
    s = until(lambda s: s.get("state") == "Dock", 60, 1.0)
    expect("boot: on the dock", s.get("state") == "Dock", json.dumps(s))
    wait_event(0, lambda e: e[1] == "ready", 30)
    time.sleep(2)
    say("round trip to the client: " + json.dumps(cmd("ping")))

    def dive(case, kill_leap=False):
        """off the lip and onto a fish by itself; True once Riding"""
        n = count()
        do("walk", "Leaping" if kill_leap else "")
        if kill_leap:
            hit = wait_event(n, lambda e: e[1] == "leaping", 14)
            if not hit:
                return expect(f"{case}: the leap began", False, "no leap seen")
            cmd("kill")
            return True
        s = until(lambda s: s.get("state") == "Riding", 20, 0.4)
        return expect(f"{case}: dived and riding", s.get("state") == "Riding", f"state {s.get('state')}")

    def back(case, seconds=25, char=None):
        """the dock again (on a new body when `char` is the old one's id)"""
        s = until(lambda s: s.get("state") == "Dock" and (char is None or (s.get("char") != char and (s.get("health") or 0) > 0)),
                  seconds, 0.4)
        return expect(f"{case}: back on the dock", s.get("state") == "Dock", json.dumps(s))

    def playable(case):
        time.sleep(2.0)  # (the black lifts, the body settles)
        n = count()
        do("probe")
        hit = wait_event(n, lambda e: e[1] == "probe", 10)
        if not hit:
            return expect(f"{case}: playable dock", False, "no probe answer")
        p = json.loads(hit[0][2])
        bad = []
        if p.get("mode") != "Dock" or p.get("attr") != "Dock":
            bad.append(f"mode {p.get('mode')} server {p.get('attr')}")
        if p.get("ps"):
            bad.append("PlatformStand")
        if p.get("anchored"):
            bad.append("root anchored")
        if p.get("ragdoll"):
            bad.append("Ragdoll attribute")
        if p.get("movers"):
            bad.append("left on the body: " + ",".join(p["movers"]))
        if p.get("jointsOff"):
            bad.append(f"{p['jointsOff']} joints off")
        if p.get("hstate") in ("Physics", "PlatformStanding", "Swimming", "Freefall", "Flying", "Dead"):
            bad.append("humanoid " + p["hstate"])
        if p.get("floor") == "Air" and p.get("floorAfter") == "Air":
            bad.append("no floor under")
        if (p.get("walked") or 0) < 6:
            bad.append(f"walked only {p.get('walked')} studs")
        if abs(p.get("walkDy") or 0) > 3 or (p.get("rose") or 0) > 3:
            bad.append(f"walk rose {p.get('rose')} dy {p.get('walkDy')}")
        if p.get("camType") != "Custom":
            bad.append("camera " + str(p.get("camType")))
        expect(f"{case}: playable dock", not bad, "; ".join(bad) + " | " + json.dumps(p))
        return not bad

    for case in names:
        kind, _, arg = case.partition(":")
        say(f"--- {case}")
        start = count()
        if kind == "kill" and arg == "Leaping":
            old = cmd("state").get("char")
            if not dive(case, kill_leap=True):
                continue
            back(case, 20, old)
            playable(case)
            continue
        if kind == "clip":
            def clipped(label, extra=""):
                n = count()
                do("clip", "off")
                hit = wait_event(n, lambda e: e[1] == "clip", 8)
                if not hit:
                    return expect(f"{case}: clip probe answered", False)
                c = json.loads(hit[0][2])
                fr, fishFrames = c["frames"], c["fishFrames"]
                say(f"      {label}: {fr} frames; camera inside {c['cam']} ({100 * c['cam'] / max(fr, 1):.1f}%), rider inside {c['rider']} "
                    f"({100 * c['rider'] / max(fr, 1):.1f}%), ridden fish's root box inside {c['fish']} of {fishFrames} "
                    f"({100 * c['fish'] / max(fishFrames, 1):.1f}%) {extra}")
                for k in ("camAt", "riderAt", "fishAt"):
                    for a in c[k]:
                        say(f"        {k[:-2]}: {a}")
                return c
            if arg in ("ride", "big"):
                cmd("air", "on")
                if arg == "ride":
                    if not dive(case):
                        cmd("air", "off")
                        continue
                else:
                    cmd("big", "BlueWhale,Colossal")
                    s = until(lambda s: s.get("state") == "Riding", 15, 0.4)
                    expect(f"{case}: seated on a Colossal Blue Whale", s.get("state") == "Riding", json.dumps(s))
                do("clip", "on")
                for x in (0, 1, -1, 1, -1, 0, 1, -1, 0, 1):
                    do("steer", str(x))
                    time.sleep(3)
                do("steer", "")
                clipped(arg)
                cmd("air", "off")
                cmd("home")
                back(case)
            elif arg == "sub":
                picked = cmd("sub", "1,2")
                do("clip", "on")
                do("walk")
                s = until(lambda s: s.get("state") == "Carried", 20, 0.3)
                expect(f"{case}: the sub takes you", s.get("state") == "Carried", json.dumps(s))
                s = until(lambda s: s.get("state") != "Carried", 60, 0.5)
                time.sleep(3)
                clipped("sub trip", f"(let go into {s.get('state')})")
                cmd("home")
                back(case)
                cmd("subhome")
            elif arg == "seahorse":
                cmd("seahorse")
                do("clip", "on")
                until(lambda s: s.get("onRide"), 8, 0.3)
                time.sleep(8)
                clipped("on the trainer")
                cmd("home")
                back(case)
            elif arg == "dock":
                if not dive(case):
                    continue
                time.sleep(1.5)
                do("clip", "on")
                cmd("fail")
                back(case, 30)
                time.sleep(3)
                clipped("fail and dock return")
            playable(case)
            continue
        if kind == "seahorse":
            old = cmd("state").get("char")
            cmd("seahorse")
            s = until(lambda s: s.get("onRide"), 8, 0.3)
            expect(f"{case}: seated on the trainer", bool(s.get("onRide")), json.dumps(s))
            time.sleep(1.5)
            cmd("kill")
            back(case, 20, old)
            playable(case)
            continue
        if kind == "sub":
            old = cmd("state").get("char")
            picked = cmd("sub", "1,2")
            expect(f"{case}: sub 1 equipped, land 2 picked", picked.get("Equip") == 1 and picked.get("Dest") == 2, json.dumps(picked))
            do("walk")
            s = until(lambda s: s.get("state") == "Carried", 20, 0.3)
            expect(f"{case}: the sub takes you", s.get("state") == "Carried", json.dumps(s))
            if arg == "kill" or arg == "home":
                time.sleep(3.0)
                say(f"      {arg} in phase {cmd('state').get('phase')}")
                cmd("kill" if arg == "kill" else "home")
                back(case, 25, old if arg == "kill" else None)
            else:
                s = until(lambda s: s.get("state") != "Carried", 60, 0.5)
                say(f"      let go into {s.get('state')}")
                time.sleep(1.5)
                cmd("fail")
                back(case, 30)
            cmd("subhome")
            playable(case)
            got = events(start)
            say("      modes: " + " ".join(f"{r.split('|')[0]}" for _, k, r in got if k == "mode"))
            continue
        if not dive(case):
            cmd("home")
            back(case)
            continue
        time.sleep(1.5)
        old = cmd("state").get("char")
        if kind == "fail":
            got = cmd("fail", arg)
            expect(f"{case}: the fail began", got.get("failed") is True, json.dumps(got))
            back(case, 30)
        elif kind == "miss" or kind == "hopfail" or kind == "homehop":
            do("nolock", "on")
            time.sleep(0.3)
            do("jump")
            s = until(lambda s: s.get("state") == "Jumping", 4, 0.2)
            expect(f"{case}: in the hop", s.get("state") == "Jumping", f"state {s.get('state')}")
            if kind == "hopfail":
                time.sleep(0.6)
                expect(f"{case}: the fail began", cmd("fail").get("failed") is True)
            elif kind == "homehop":
                time.sleep(0.6)
                cmd("home")
            else:
                s = until(lambda s: s.get("state") in ("Drowning", "Free", "Dock"), 12, 0.3)
                say(f"      the hop ended in {s.get('state')}")
            back(case, 30)
            do("nolock", "off")
        elif kind == "race":
            do("race")
            hit = wait_event(start, lambda e: e[1] == "racejump", 6)
            say("      " + (hit[0][2] if hit else "no hop answer"))
            back(case, 10)
            time.sleep(1.5)
        elif kind == "kill":
            if arg == "Jumping":
                do("nolock", "on")
                time.sleep(0.3)
                do("jump")
                until(lambda s: s.get("state") == "Jumping", 4, 0.1)
                time.sleep(0.4)
            elif arg == "Failing":
                cmd("fail", "Chomp")
                until(lambda s: s.get("state") == "Failing", 4, 0.1)
                time.sleep(1.0)
            elif arg == "Drowning":
                cmd("fail", "Throw")
                until(lambda s: s.get("state") == "Drowning", 4, 0.1)
                time.sleep(1.0)
            s = cmd("state")
            say(f"      killed in {s.get('state')}")
            cmd("kill")
            back(case, 20, old)
            do("nolock", "off")
        playable(case)
        got = events(start)
        say("      modes: " + " ".join(f"{r.split('|')[0]}" for _, k, r in got if k == "mode"))

    logs = cmd("logs")
    errs = [m for m in logs.get("server", []) + logs.get("client", []) if m.startswith("MessageError")]
    expect("no errors in the log", not errs, " / ".join(errs[:6]))
    for m in (logs.get("server", []) + logs.get("client", []))[:40]:
        say("      log: " + m)
    say(f"{len(fails)} failed: " + ", ".join(fails) if fails else "all passed")
    (OUT / "run.log").write_text("\n".join(lines) + "\n", encoding="utf-8")
    return 1 if fails else 0


RESET = r'''
local UserInputService = game:GetService("UserInputService")
task.delay(0.2, function()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Fixed
	end
end)
task.wait(0.6)
return tostring(UserInputService.MouseBehavior) .. " " .. tostring(workspace.CurrentCamera.CameraType)
'''


def main():
    what = sys.argv[1] if len(sys.argv) > 1 else "run"
    names = sys.argv[2:] or CASES
    if what == "install":
        print(install())
    elif what == "remove":
        print(install(remove=True))
    elif what == "run":
        sys.exit(checks(names))
    elif what == "all":
        if playing() != 0:
            raise SystemExit("a playtest is already running (or Studio isn't answering): not starting another")
        print(install())
        lag = float(os.environ.get("LAG", "0"))
        print("replication lag", edit(f"settings().Network.IncomingReplicationLag = {lag} return settings().Network.IncomingReplicationLag"))
        print(run(["play"]))
        end = time.time() + 90
        while playing() < 1 and time.time() < end:
            time.sleep(1)
        code = 1
        try:
            code = checks(names)
        finally:
            print(run(["stop"]))
            end = time.time() + 30
            while playing() != 0 and time.time() < end:
                time.sleep(1)
            time.sleep(3)
            print(install(remove=True))
            print(edit("settings().Network.IncomingReplicationLag = 0 return 'lag 0'"))
            print(edit(RESET))
        sys.exit(code)


if __name__ == "__main__":
    main()
