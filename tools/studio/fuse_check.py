"""The fuse rule in a real Studio playtest (one size tier, Config.Fuse.Below; NULLROOM publish-fuse, 2026-12-03).
On Hugo's PC (studio-runner); Studio open on the place, in Edit, nobody playing in it.
    python tools/studio/fuse_check.py all     (install, Play, run, stop, remove, mouse and camera put back)
What it does, through the game's own path (the client's Action "Fuse", the server's Ride answer):
  six Clownfish given to the player's tank, stored (Big, Big, Giant Gold, Giant, Tiny, Tiny), the player put on the ring;
  A: Big + Big + Giant Gold   -> "Fused": the Giant Gold stays (same Key, Id, Gold) as a Huge; the two Bigs are gone;
  B: Giant + Tiny + Tiny      -> "FuseDenied" "Size": all three still in the tank, as they were;
  and every error line of the server's and the client's log from the start (Studio's known warning aside).
Saves in a Studio playtest go to ProfileStore's mock unless workspace's SaveReal is true: it checks that it isn't.
Log: work/fuse_check/run.log. Exit code 1 on a miss.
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
NAME = "ZZFuseCheck"
OUT = ROOT / "work/fuse_check"
KNOWN = ("203785492",)

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local AquariumService = require(Services:WaitForChild("AquariumService"))
local FuseService = require(Services:WaitForChild("FuseService"))
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local errors = {}
LogService.MessageOut:Connect(function(text, kind)
	if kind == Enum.MessageType.MessageError and #errors < 50 then
		table.insert(errors, text)
	end
end)
local report = Instance.new("RemoteEvent")
report.Name = "ZZFuseReport"
report.Parent = RS
local out = Instance.new("StringValue")
out.Name = "ZZFuseOut"
out.Parent = SS
local KIND = "Clownfish"
local function find(player, key)
	for _, e in AquariumService.tankOf(player) or {} do
		if e.Key == key then
			return { Key = e.Key, Id = e.Id, Size = e.Size, Variant = e.Variant, On = e.On }
		end
	end
	return nil
end
local keys = {}
local function setUp(player)
	local t = os.clock()
	while os.clock() - t < 40 do
		if AquariumService.tankOf(player) and RideService.stateOf(player) == "Dock" and player.Character
			and player.Character:FindFirstChild("HumanoidRootPart") then
			break
		end
		task.wait(0.25)
	end
	task.wait(2)
	local auto = Config.Aquarium.AutoEquip
	Config.Aquarium.AutoEquip = 0
	local had = {}
	for _, e in AquariumService.tankOf(player) or {} do
		had[e.Key] = true
	end
	local wanted = {
		{ KIND, "Big", "" }, { KIND, "Big", "" }, { KIND, "Giant", "Gold" },
		{ KIND, "Giant", "" }, { KIND, "Tiny", "" }, { KIND, "Tiny", "" },
	}
	local ok = AquariumService.give(player, 0, wanted)
	Config.Aquarium.AutoEquip = auto
	-- (the tank keeps its own order, so each new fish is matched to the row it was given for by size and colour)
	local used = {}
	for i, row in wanted do
		for _, e in AquariumService.tankOf(player) or {} do
			if not had[e.Key] and not used[e.Key] and e.Id == row[1] and e.Size == row[2] and e.Variant == row[3] then
				used[e.Key] = true
				keys[i] = e.Key
				break
			end
		end
	end
	local ring = workspace.ClaudeBlockout.Dock.Stations.Fuse
	ring = ring:FindFirstChild("Ring") or ring.PrimaryPart
	player.Character:PivotTo(CFrame.new(ring.Position + Vector3.new(0, 4, 0)))
	task.wait(1)
	local picks = {
		A = { "T" .. keys[1], "T" .. keys[2], "T" .. keys[3] },
		B = { "T" .. keys[4], "T" .. keys[5], "T" .. keys[6] },
	}
	out.Value = HttpService:JSONEncode({ phase = "set", given = ok, keys = keys, at = FuseService.atMachine(player) or "ok",
		below = Config.Fuse.Below, saveReal = workspace:GetAttribute("SaveReal") == true })
	player:SetAttribute("ZZFusePicks", HttpService:JSONEncode(picks))
end
report.OnServerEvent:Connect(function(player, text)
	local client = HttpService:JSONDecode(text)
	local after = {}
	for i, key in keys do
		after[i] = find(player, key) or false
	end
	out.Value = HttpService:JSONEncode({ phase = "done", client = client, after = after, keys = keys,
		serverErrors = errors, below = Config.Fuse.Below, saveReal = workspace:GetAttribute("SaveReal") == true })
end)
Players.PlayerAdded:Connect(setUp)
for _, p in Players:GetPlayers() do
	task.spawn(setUp, p)
end
'''

CLIENT = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local HttpService = game:GetService("HttpService")
local errors = {}
LogService.MessageOut:Connect(function(text, kind)
	if kind == Enum.MessageType.MessageError and #errors < 50 then
		table.insert(errors, text)
	end
end)
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local player = Players.LocalPlayer
local answers = {}
Net.Ride.OnClientEvent:Connect(function(kind, what)
	if kind == "Fused" then
		table.insert(answers, { kind = kind, Pick = what.Pick, Id = what.Id, Variant = what.Variant, From = what.From, To = what.To, Used = #what.Used })
	elseif kind == "FuseDenied" then
		table.insert(answers, { kind = kind, why = what })
	end
end)
while not player:GetAttribute("ZZFusePicks") do
	task.wait(0.2)
end
local picks = HttpService:JSONDecode(player:GetAttribute("ZZFusePicks"))
local function ask(three)
	local n = #answers
	Net.Action:FireServer("Fuse", three)
	local t = os.clock()
	while #answers == n and os.clock() - t < 6 do
		task.wait(0.1)
	end
	return answers[n + 1] or { kind = "none" }
end
local a = ask(picks.A)
task.wait(1.2)
local b = ask(picks.B)
task.wait(0.5)
RS:WaitForChild("ZZFuseReport"):FireServer(HttpService:JSONEncode({ A = a, B = b, picks = picks, errors = errors }))
'''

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


def run(args, timeout=180):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def edit(code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False) as f:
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
if {"true" if remove else "false"} then
	local left = {{}}
	for _, d in game:GetDescendants() do
		if string.sub(d.Name, 1, 2) == "ZZ" then table.insert(left, d:GetFullName()) end
	end
	return "removed; ZZ left: " .. #left .. " " .. table.concat(left, ",")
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


def playing():
    try:
        return json.loads(run(["status"]))["connected"]["server"]
    except (ValueError, KeyError):
        return -1


def read_out():
    got = run(["--ctx", "server", "--code",
               "local o = game:GetService('ServerStorage'):FindFirstChild('ZZFuseOut') return o and o.Value or ''"])
    for line in got.splitlines():
        if line.startswith("{"):
            return json.loads(line)
    return {}


def checks(log):
    bad = 0

    def expect(name, ok, detail=""):
        nonlocal bad
        line = f"  {'ok  ' if ok else 'MISS'}  {name}" + (f"   ({detail})" if detail and not ok else "")
        print(line)
        log.write(line + "\n")
        bad += 0 if ok else 1

    end = time.time() + 90
    got = {}
    while time.time() < end:
        got = read_out()
        if got.get("phase") == "done":
            break
        time.sleep(2)
    log.write(json.dumps(got, indent=1) + "\n")
    if got.get("phase") != "done":
        expect("the check finished", False, json.dumps(got)[:400])
        return bad
    keys, after, client = got["keys"], got["after"], got["client"]
    a, b = client["A"], client["B"]
    expect("saves are the mock (SaveReal not set)", not got["saveReal"])
    expect("Config.Fuse.Below is 1 in the place", got["below"] == 1, got["below"])
    expect("A: Big + Big + Giant Gold fused", a.get("kind") == "Fused", json.dumps(a))
    expect("A: the Giant Gold stays, grown to a Huge", a.get("Pick") == "T" + keys[2] and a.get("From") == "Giant"
           and a.get("To") == "Huge" and a.get("Variant") == "Gold" and a.get("Used") == 2, json.dumps(a))
    kept = after[2]
    expect("A: in the tank the same fish (Key, Clownfish, Gold) is a Huge now", bool(kept) and kept["Key"] == keys[2]
           and kept["Id"] == "Clownfish" and kept["Variant"] == "Gold" and kept["Size"] == "Huge", json.dumps(kept))
    expect("A: the two Bigs are used up", after[0] is False and after[1] is False, json.dumps(after[:2]))
    expect("B: Giant + Tiny + Tiny refused for Size", b.get("kind") == "FuseDenied" and b.get("why") == "Size",
           json.dumps(b))
    expect("B: all three still in the tank as they were",
           [x and x["Size"] for x in after[3:]] == ["Giant", "Tiny", "Tiny"], json.dumps(after[3:]))
    errs = [e for e in got["serverErrors"] + client["errors"] if not any(k in e for k in KNOWN)]
    expect("no error lines on the server or the client", not errs, " | ".join(errs)[:600])
    return bad


def everything():
    if playing() != 0:
        print("a playtest is up (or the runner gave no status): not started")
        return 1
    OUT.mkdir(parents=True, exist_ok=True)
    bad = 0
    with open(OUT / "run.log", "w") as log:
        print(install())
        print(run(["play"]).splitlines()[-1:])
        for _ in range(60):
            time.sleep(2)
            if playing() == 1:
                break
        else:
            print("the playtest did not come up")
            return 1
        try:
            bad += checks(log)
        finally:
            print(run(["stop"]).splitlines()[-1:])
            for _ in range(40):
                time.sleep(2)
                if playing() == 0:
                    break
            time.sleep(6)
            print(install(remove=True))
            print("mouse and camera:", edit(RESET).splitlines()[-1:])
    print("problems:", bad)
    return bad


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what == "install":
        print(install())
    elif what == "remove":
        print(install(remove=True))
        print("mouse and camera:", edit(RESET).splitlines()[-1:])
    elif what == "all":
        sys.exit(1 if everything() else 0)
    else:
        print(__doc__)
