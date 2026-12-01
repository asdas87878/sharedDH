"""Rapid input: each paying or giving ask fired six times in one frame by the client, measured on the server (NULLROOM
playtest, 2026-12-01). On Hugo's PC (studio-runner); Studio open on the place, in Edit, nobody playing in it.
    python tools/studio/rapid_check.py all      (install, Play, run, stop, remove, mouse and camera put back)
    python tools/studio/rapid_check.py install | run | remove
Each case puts the player where the ask is allowed (the stall's ring, the sub stand, the plot's board, the seahorse's
board, the tank, the Fuse machine), gives the coins or fish it needs, fires the remote six times in the same frame from
the client, waits, and checks that it was paid or given exactly once: the aura (AuraBuy 1), the sub (SubBuy 1), the
pen (Plot Up), the seahorse (Trainer Up), a sale from the tank (Sell Tank key), PUT ALL IN (Tank PutAll), a fuse (Fuse,
three picks) and a lesson's SKIP (LessonSkip, the shown tip). Studio currency only: coins given by AquariumService.give.
Log: work/rapid_check/run.log.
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
NAME = "ZZRapidCheck"
OUT = ROOT / "work/rapid_check"

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local Aquarium = require(Services:WaitForChild("AquariumService"))
local Ride = require(Services:WaitForChild("RideService"))
local Aura = require(Services:WaitForChild("AuraService"))
local Sub = require(Services:WaitForChild("SubService"))
local Train = require(Services:WaitForChild("TrainService"))
local Lesson = require(Services:WaitForChild("LessonService"))
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local out = Instance.new("StringValue")
out.Name = "ZZRapidOut"
out.Parent = SS
-- what the server told the client (Net.Ride), forwarded back by the client: the reasons a burst's asks were refused
local told = {}
local back = Instance.new("RemoteEvent")
back.Name = "ZZRapidTold"
back.Parent = RS
back.OnServerEvent:Connect(function(_p, line)
	if type(line) == "string" then
		table.insert(told, line)
	end
end)
local function player()
	return Players:GetPlayers()[1]
end
local function dock()
	return workspace:FindFirstChild("ClaudeBlockout") and workspace.ClaudeBlockout:FindFirstChild("Dock")
end
local function plot(p)
	local plots = dock() and dock():FindFirstChild("Plots")
	return plots and plots:FindFirstChild(tostring(p:GetAttribute("Plot")))
end
local function place(p, part)
	local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not root or not part then
		return false
	end
	local at = if part:IsA("Model") then part:GetPivot().Position else part.Position
	p.Character:PivotTo(CFrame.new(at + Vector3.new(0, 4, 0)))
	return true
end
local function station(name)
	local s = dock() and dock():FindFirstChild("Stations")
	s = s and s:FindFirstChild(name)
	return s and (s:FindFirstChild("Ring") or s:FindFirstChild("Core") or s)
end
local function read(p)
	local tank = Aquarium.tankOf(p) or {}
	local keys, on = {}, {}
	for _, f in tank do
		-- (keys: only the unequipped, as an equipped fish is not for sale or fusing; on: the equipped)
		table.insert(if f.On then on else keys, f.Key)
	end
	local tips = Lesson.dump(p)
	return {
		coins = Aquarium.coinsOf(p),
		aura = Aura.tierOf(p),
		sub = Sub.tierOf(p),
		subEquip = Sub.equipOf(p),
		train = Train.levelOf(p),
		stage = Aquarium.stageOf(p),
		tank = #tank,
		keys = keys,
		on = on,
		told = table.clone(told),
		hands = Ride.handsCount(p),
		state = Ride.stateOf(p),
		tip = p:GetAttribute("LessonTip"),
		tips = tips and tips.Tips,
		lesson = p:GetAttribute("Lesson"),
	}
end
local function answer(stamp, value)
	out.Value = stamp .. "\n" .. HttpService:JSONEncode(value)
end
RS:GetAttributeChangedSignal("RapidCmd"):Connect(function()
	local raw = RS:GetAttribute("RapidCmd")
	if type(raw) ~= "string" then
		return
	end
	local what, arg = string.match(raw, "^([^|]*)|([^|]*)|")
	local p = player()
	if not p then
		return answer(raw, { error = "no player" })
	end
	local ok, res = pcall(function(): any
		if what == "read" then
			return read(p)
		elseif what == "clear" then
			table.clear(told)
			return read(p)
		elseif what == "coins" then
			local want = tonumber(arg) or 0
			Aquarium.give(p, want - Aquarium.coinsOf(p))
			return read(p)
		elseif what == "fish" then
			-- arg "Id,n": n stored fish of one kind, Normal, plain
			local id, n = string.match(arg, "^(%w+),(%d+)$")
			local list = {}
			for _ = 1, tonumber(n) do
				table.insert(list, { id, "Normal", "" })
			end
			return { ok = Aquarium.give(p, 0, list), read = read(p) }
		elseif what == "hands" then
			local id, n = string.match(arg, "^(%w+),(%d+)$")
			local got = 0
			for _ = 1, tonumber(n) do
				if Ride.giveCarried(p, { Id = id, Size = "Normal", Variant = "" } :: any) then
					got += 1
				end
			end
			return { got = got, read = read(p) }
		elseif what == "go" then
			local target
			if arg == "Auras" or arg == "Sub" or arg == "Fuse" then
				target = station(arg)
			elseif arg == "PlotBoard" or arg == "UpgradeBoard" or arg == "TankWater" or arg == "Pad" then
				target = plot(p) and plot(p):FindFirstChild(arg, true)
			end
			return { placed = place(p, target), at = target and target:GetFullName() }
		elseif what == "lessonOn" then
			-- the opening lesson treated as done, so the lessons between dives can show (as a returning player)
			Lesson.restore(p, { Done = true, Tips = {} })
			return read(p)
		end
		return { error = "unknown " .. tostring(what) }
	end)
	answer(raw, if ok then res else { error = tostring(res) })
end)
'''

CLIENT = r'''
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local player = Players.LocalPlayer
local back = RS:WaitForChild("ZZRapidTold")
local KEEP = { TankDenied = true, FuseDenied = true, Fused = true, Sold = true, AuraBought = true, SubBought = true,
	PlotNo = true, Denied = true }
Net.Ride.OnClientEvent:Connect(function(name, a)
	if KEEP[name] then
		back:FireServer(tostring(name) .. ":" .. (if type(a) == "table" then "table" else tostring(a)))
	end
end)
player:GetAttributeChangedSignal("ZZUnequip"):Connect(function()
	local raw = player:GetAttribute("ZZUnequip")
	if type(raw) ~= "string" or raw == "" then
		return
	end
	for _, key in HttpService:JSONDecode(raw).keys do
		Net.Action:FireServer("Tank", "Unequip", key)
		task.wait(0.2) -- (the tank's asks: ten a second at most)
	end
	player:SetAttribute("ZZUnequipDone", raw)
end)
player:GetAttributeChangedSignal("ZZBurst"):Connect(function()
	local raw = player:GetAttribute("ZZBurst")
	if type(raw) ~= "string" or raw == "" then
		return
	end
	local ask = HttpService:JSONDecode(raw)
	local remote = if ask.remote == "Action" then Net.Action else Net.Folder:FindFirstChild(ask.remote)
	for _ = 1, ask.n do
		remote:FireServer(table.unpack(ask.args))
	end
	player:SetAttribute("ZZBurstDone", raw)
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
game:GetService("ReplicatedStorage"):SetAttribute("RapidCmd", nil)
-- (the lessons don't run in the place's movement sandbox unless LessonTest is on before Play: LessonService.testing)
workspace:SetAttribute("LessonTest", if {"true" if remove else "false"} then nil else true)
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
               f"local RS = game:GetService('ReplicatedStorage') local o = game:GetService('ServerStorage'):WaitForChild('ZZRapidOut', 10) "
               f"if not o then return 'no helper' end RS:SetAttribute('RapidCmd', {lua(stamp)}) local t = os.clock() "
               f"repeat task.wait(0.05) until string.sub(o.Value, 1, #{lua(stamp)}) == {lua(stamp)} or os.clock() - t > {wait} return o.Value"])
    at = out.find(stamp + "\n")
    if at < 0:
        raise SystemExit(f"no answer to {what}: {out[-400:]}")
    return json.JSONDecoder().raw_decode(out[at + len(stamp) + 1:])[0]


def burst(remote, args, n=6, settle=1.5):
    raw = json.dumps({"remote": remote, "args": args, "n": n, "t": time.time()})
    out = run(["--ctx", "server", "--code",
               f"local p = game:GetService('Players'):GetPlayers()[1] p:SetAttribute('ZZBurst', {lua(raw)}) local t = os.clock() "
               f"repeat task.wait(0.05) until p:GetAttribute('ZZBurstDone') == {lua(raw)} or os.clock() - t > 8 "
               f"return p:GetAttribute('ZZBurstDone') == {lua(raw)}"])
    time.sleep(settle)
    return "true" in out


def unequip(keys):
    raw = json.dumps({"keys": keys, "t": time.time()})
    run(["--ctx", "server", "--code",
         f"local p = game:GetService('Players'):GetPlayers()[1] p:SetAttribute('ZZUnequip', {lua(raw)}) local t = os.clock() "
         f"repeat task.wait(0.1) until p:GetAttribute('ZZUnequipDone') == {lua(raw)} or os.clock() - t > 30 return 'ok'"])
    time.sleep(0.5)


def playing():
    try:
        return json.loads(run(["status"]))["connected"]["server"]
    except (ValueError, KeyError):
        return -1


def config(path):
    out = run(["--ctx", "server", "--code",
               "local C = require(game:GetService('ReplicatedStorage').Shared.Config) "
               f"return game:GetService('HttpService'):JSONEncode({path})"])
    line = [l for l in out.splitlines() if l.strip().startswith(("[", "{", "\"")) or l.strip().replace(".", "").isdigit()]
    return json.loads(line[-1]) if line else None


def checks():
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

    say(time.strftime("rapid check, %Y-%m-%d %H:%M:%S") + ", git " + subprocess.run(
        ["git", "rev-parse", "--short", "HEAD"], capture_output=True, text=True, cwd=ROOT).stdout.strip() + (
        " (+ changes)" if subprocess.run(["git", "status", "--porcelain", "src"], capture_output=True, text=True, cwd=ROOT).stdout.strip() else ""))
    end = time.time() + 60
    s = {}
    while time.time() < end:
        try:
            s = cmd("read")
            if s.get("state") == "Dock" and s.get("stage") is not None:
                break
        except SystemExit:
            pass
        time.sleep(1)
    expect("boot: on the dock with a plot", s.get("state") == "Dock" and s.get("stage") is not None, json.dumps(s))
    time.sleep(3)

    # a lesson's SKIP: six asks for the tip shown
    # (first, on the fresh profile: the opening lesson marked done, and coins for every purchase lesson, so that when
    # the shown one is skipped the next is offered at once, and the burst's other five name a tip no longer shown)
    cmd("lessonOn")
    cmd("coins", str(10 ** 9))
    cmd("go", "Pad")
    tip = None
    end = time.time() + 20
    while time.time() < end:
        r = cmd("read")
        tip = r.get("tip")
        if tip:
            break
        time.sleep(0.5)
    if tip:
        before = cmd("read")
        burst("Action", ["LessonSkip", tip], settle=2.5)
        after = cmd("read")
        changed = {k: v for k, v in (after.get("tips") or {}).items() if (before.get("tips") or {}).get(k) != v}
        expect("lesson: six LessonSkip of the shown tip in a frame skip only that one",
               list(changed.keys()) == [tip] and changed[tip] == "Skip",
               f"tip {tip}, changed {changed}, now {after.get('tip')}")
    else:
        say("skip  lesson: no tip was offered in 20 s   " + json.dumps(cmd("read")))

    # the aura: tier 1, six asks, coins for three tiers
    prices = config("C.Aura.Prices") or []
    p1 = prices[0] if prices else 0
    base = (s.get("aura") or 0)
    if base == 0 and p1:
        cmd("coins", str(sum(prices[:3])))
        cmd("go", "Auras")
        time.sleep(0.6)
        before = cmd("read")
        burst("Action", ["AuraBuy", 1])
        after = cmd("read")
        expect("aura: six AuraBuy 1 in a frame buy tier 1 once",
               after["aura"] == 1 and before["coins"] - after["coins"] == p1,
               f"tier {before['aura']}->{after['aura']}, paid {before['coins'] - after['coins']} (price {p1})")
    else:
        say(f"skip  aura: already tier {base}")

    # the sub: tier 1, six asks
    sp = config("C.Sub.Prices") or []
    free = config("C.Sub.Free")
    cmd("coins", str(sum(sp[:3]) if sp else 0))
    cmd("go", "Sub")
    time.sleep(0.6)
    before = cmd("read")
    nxt = (before["sub"] or 0) + 1
    burst("Action", ["SubBuy", nxt])
    after = cmd("read")
    price = 0 if free == 1 else (sp[nxt - 1] if len(sp) >= nxt else 0)
    expect(f"sub: six SubBuy {nxt} in a frame buy tier {nxt} once and equip it",
           after["sub"] == nxt and after["subEquip"] == nxt and before["coins"] - after["coins"] == price,
           f"tier {before['sub']}->{after['sub']}, equip {after['subEquip']}, paid {before['coins'] - after['coins']} (price {price})")

    # the pen: Plot Up, six asks
    stages = config("[[C.PlotUpgrades.Stages]]")
    cmd("coins", str(10 ** 12))
    cmd("go", "PlotBoard")
    time.sleep(0.6)
    before = cmd("read")
    burst("Action", ["Plot", "Up"])
    after = cmd("read")
    expect("pen: six Plot Up in a frame buy one stage",
           after["stage"] == before["stage"] + 1,
           f"stage {before['stage']}->{after['stage']}, paid {before['coins'] - after['coins']}")
    del stages

    # the seahorse: Trainer Up, six asks
    cmd("coins", str(10 ** 12))
    cmd("go", "UpgradeBoard")
    time.sleep(0.6)
    before = cmd("read")
    burst("Trainer", ["Up"])
    after = cmd("read")
    expect("seahorse: six Trainer Up in a frame buy one level",
           after["train"] == before["train"] + 1,
           f"level {before['train']}->{after['train']}, paid {before['coins'] - after['coins']}")

    # a sale from the tank: six asks for one unequipped key (a fish given to the tank is equipped while there is room,
    # and an equipped fish is not for sale: Unequip it first, as a player would)
    got = cmd("fish", "Clownfish,4")
    cmd("go", "Pad")
    time.sleep(0.6)
    before = cmd("read")
    if not before["keys"] and before["on"]:
        unequip(before["on"][-2:])
    before = cmd("clear")
    key = before["keys"][-1] if before["keys"] else ""
    burst("Action", ["Sell", "Tank", key])
    after = cmd("read")
    expect("sale: six Sell of one tank fish in a frame sell it once",
           key != "" and after["tank"] == before["tank"] - 1 and key not in after["keys"] + after["on"]
           and after["told"].count("Sold:Clownfish") == 1,
           f"key {key!r}, tank {before['tank']}->{after['tank']}, coins +{after['coins'] - before['coins']:.0f}, "
           f"told {after['told']}, fish given {got.get('ok')}")

    # PUT ALL IN: three in the hands, six asks
    got = cmd("hands", "Clownfish,3")
    cmd("go", "Pad")
    time.sleep(0.6)
    before = cmd("read")
    burst("Action", ["Tank", "PutAll"])
    after = cmd("read")
    expect("put all in: six PutAll in a frame move the hands into the tank once, no fish made or lost",
           after["hands"] == 0 and after["tank"] == before["tank"] + before["hands"],
           f"hands {before['hands']}->{after['hands']}, tank {before['tank']}->{after['tank']} (given {got.get('got')})")

    # a fuse: three unequipped Clownfish picked, six asks
    cmd("coins", str(10 ** 12))
    cmd("fish", "Clownfish,3")
    cmd("go", "Pad")
    time.sleep(0.6)
    r = cmd("read")
    if len(r["keys"]) < 3:
        unequip(r["on"][-(3 - len(r["keys"])):])
    cmd("go", "Fuse")
    time.sleep(0.6)
    before = cmd("clear")
    picks = ["T" + k for k in before["keys"][-3:]]
    burst("Action", ["Fuse", picks])
    after = cmd("read")
    expect("fuse: six Fuse of the same three in a frame fuse once (tank -2, paid once)",
           len(picks) == 3 and after["tank"] == before["tank"] - 2 and after["told"].count("Fused:table") == 1,
           f"picks {picks}, tank {before['tank']}->{after['tank']}, paid {before['coins'] - after['coins']:.0f}, told {after['told']}")

    say(f"{len(fails)} failed" if fails else "all passed")
    (OUT / "run.log").write_text("\n".join(lines) + "\n")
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
    if what == "install":
        print(install())
    elif what == "remove":
        print(install(remove=True))
    elif what == "run":
        sys.exit(checks())
    elif what == "all":
        if playing() != 0:
            raise SystemExit("a playtest is already running (or Studio isn't answering): not starting another")
        print(install())
        print(run(["play"]))
        end = time.time() + 90
        while playing() < 1 and time.time() < end:
            time.sleep(1)
        code = 1
        try:
            code = checks()
        finally:
            print(run(["stop"]))
            end = time.time() + 30
            while playing() != 0 and time.time() < end:
                time.sleep(1)
            time.sleep(3)
            print(install(remove=True))
            print(edit(RESET))
        sys.exit(code)


if __name__ == "__main__":
    main()
