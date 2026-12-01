"""The lessons between dives (NULLROOM lessons, 2026-11-30; LessonService's "LessonTip", LessonController, UI/LessonTip):
checked in a playtest on Hugo's PC, through ~/Projects/studio-runner.
    python tools/studio/lesson_tips_check.py install | remove   (in Edit, before Play: LessonTest on, a server Script and a
                                                                 LocalScript, ZZLTCheck)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/lesson_tips_check.py run                (in the playtest: every lesson in turn, PC then touch)
    python tools/studio/lesson_tips_check.py shot NAME          (a still, work/lesson_tips/NAME.png)
    node ~/Projects/studio-runner/studio-run.mjs stop
What run does: the opening lesson is still a new player's; an older save ({Done = true}, no Tips) and one with Tips are
read; each lesson is offered only when it can be done (coins under the real price: none), its words, pointer and ring are
read off the screen, and it ends on the game's own action, fired through the game's own remotes as its button would
(a script can't click): PUT ALL IN, Sell, AuraBuy, Trainer Up, Plot Up, SubBuy. One is skipped. Death and a dive take it
away and it comes back on the dock. The card is checked against every other drawn thing on the screen for overlaps.
Log: work/lesson_tips/check.log.
"""
import json
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/lesson_tips"
OUT.mkdir(parents=True, exist_ok=True)
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local Config = require(RS.Shared.Config)
local RideService = require(Services:WaitForChild("RideService"))
local AquariumService = require(Services:WaitForChild("AquariumService"))
local AuraService = require(Services:WaitForChild("AuraService"))
local LessonService = require(Services:WaitForChild("LessonService"))
workspace:SetAttribute("Sandbox", false)
local report = Instance.new("RemoteEvent")
report.Name = "ZZLTReport"
report.Parent = RS
report.OnServerEvent:Connect(function(_, text)
	RS:SetAttribute("LTClient", tostring(text))
end)
local function floorAt(at)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local p = Players:GetPlayers()[1]
	params.FilterDescendantsInstances = { p.Character }
	local hit = workspace:Raycast(at + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	return if hit then hit.Position else at
end
local function place(name)
	local p = Players:GetPlayers()[1]
	local dock = workspace.ClaudeBlockout.Dock
	local stall = dock.Stations:FindFirstChild(name)
	if stall then
		local ring = stall:FindFirstChild("Ring") or stall.PrimaryPart
		return ring.Position
	end
	local plot = dock.Plots[p:GetAttribute("Plot")]
	if name == "tank" then
		local water, pad = plot.TankWater, plot:FindFirstChild("Pad")
		local way = if pad then ((pad.Position - water.Position) * Vector3.new(1, 0, 1)).Unit else water.CFrame.LookVector
		return floorAt(water.Position + way * (water.Size.Z / 2 + 8))
	elseif name == "far" then
		return floorAt(dock.DockSpawn.Position)
	end
	local board = plot:FindFirstChild(name, true)
	return floorAt(board.Position + board.CFrame.LookVector * 6)
end
local function state(p)
	local out = {}
	for _, k in { "State", "Lesson", "LessonTip", "Coins", "Aura", "TrainerLevel", "PlotStage", "SubTier", "SubEquip", "TankFish", "Plot" } do
		out[k] = p:GetAttribute(k)
	end
	out.Hands = RideService.handsCount(p)
	return Http:JSONEncode(out)
end
RS:GetAttributeChangedSignal("LTCmd"):Connect(function()
	local line = tostring(RS:GetAttribute("LTCmd") or "")
	local verb, arg = string.match(line, "^(%w+)|([^|]*)|")
	local p = Players:GetPlayers()[1]
	local ok, said = pcall(function()
		if verb == "state" then
			return state(p)
		elseif verb == "restore" then
			LessonService.restore(p, Http:JSONDecode(arg))
		elseif verb == "dump" then
			return Http:JSONEncode(LessonService.dump(p))
		elseif verb == "coins" then
			AquariumService.give(p, tonumber(arg), nil)
		elseif verb == "zero" then
			AquariumService.spend(p, AquariumService.coinsOf(p))
		elseif verb == "hands" then
			RideService.giveCarried(p, { Id = arg, Size = "Normal", Variant = "" })
		elseif verb == "aura" then
			AuraService.setTier(p, tonumber(arg))
		elseif verb == "at" then
			p.Character:PivotTo(CFrame.new(place(arg) + Vector3.new(0, 3.5, 0)))
		elseif verb == "paid" then
			p:SetAttribute("IndexPaid", true) -- (the Index's first reward has its own arrow, and the lesson waits for it)
		elseif verb == "kill" then
			p.Character:FindFirstChildOfClass("Humanoid").Health = 0
		elseif verb == "home" then
			RideService.sendHome(p)
		elseif verb == "prices" then
			local t = Config.Train.Levels[math.max(p:GetAttribute("TrainerLevel") or 1, 1) + 1]
			local u = Config.PlotUpgrades.Stages[(p:GetAttribute("PlotStage") or 0) + 1]
			return Http:JSONEncode({
				Aura = Config.Aura.Prices[(p:GetAttribute("Aura") or 0) + 1],
				Seahorse = t and t.Price,
				Pen = u and u.Price,
				Sub = Config.Sub.Prices[(p:GetAttribute("SubTier") or 0) + 1],
			})
		end
		task.wait(0.7) -- (the lesson looks again every half a second)
		return state(p)
	end)
	RS:SetAttribute("LTSaid", tostring(said) .. (if ok then "" else " FAILED"))
end)
'''

CLIENT = r'''
local RS = game:GetService("ReplicatedStorage")
local Http = game:GetService("HttpService")
local player = game:GetService("Players").LocalPlayer
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local Net = require(RS.Shared.Net)
local State = require(Client.Lib.State)
local Shop = require(Client.UI.Shop)
local TankPanel = require(Client.UI.TankPanel)
local report = RS:WaitForChild("ZZLTReport")
local walking, dir = false, nil
game:GetService("RunService").PreSimulation:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if walking and humanoid then
		humanoid:Move(if State.Mode == "Dock" then dir else Vector3.zero)
	end
end)
local function controls(on)
	local module = player.PlayerScripts:FindFirstChild("PlayerModule")
	if not module then return end
	local m = require(module):GetControls()
	if on then m:Enable() else m:Disable() end
end
local function rect(g)
	return g.AbsolutePosition, g.AbsolutePosition + g.AbsoluteSize
end
local function shown(g)
	local at = g
	while at and not at:IsA("ScreenGui") do
		if at:IsA("GuiObject") and not at.Visible then return false end
		at = at.Parent
	end
	return at ~= nil and at.Enabled
end
local function ui()
	local gui = player.PlayerGui
	local tip = gui:FindFirstChild("LessonTip")
	local out = { Card = false }
	if tip and tip.Enabled then
		local card = tip.Root.Card
		local words = card:FindFirstChild("Words")
		local skip = card:FindFirstChild("LessonSkip")
		local lo, hi = rect(card)
		out.Card = true
		out.Words = words and words:GetAttribute("Words")
		out.SkipH = skip and math.floor(skip.AbsoluteSize.Y)
		out.CardAt = { math.floor(lo.X), math.floor(lo.Y), math.floor(hi.X), math.floor(hi.Y) }
		out.Screen = { math.floor(workspace.CurrentCamera.ViewportSize.X), math.floor(workspace.CurrentCamera.ViewportSize.Y) }
		-- what else drawn meets it (labels, buttons, images with something in them)
		local met = {}
		for _, sg in gui:GetChildren() do
			if sg:IsA("ScreenGui") and sg ~= tip and sg.Enabled then
				for _, g in sg:GetDescendants() do
					if g:IsA("GuiObject") and shown(g) and (g:IsA("TextLabel") and g.Text ~= "" and g.TextTransparency < 0.95 or g:IsA("GuiButton") or (g:IsA("ImageLabel") and g.Image ~= "")) then
						local a, b = rect(g)
						if a.X < hi.X and b.X > lo.X and a.Y < hi.Y and b.Y > lo.Y and g.AbsoluteSize.X > 2 then
							-- (what it is and where: the parent, the words, the box)
							local words = g:IsA("TextLabel") and string.sub(g.Text, 1, 16) or ""
							table.insert(met, string.format("%s.%s.%s %q %d,%d-%d,%d", sg.Name, g.Parent.Name, g.Name, words, a.X, a.Y, b.X, b.Y))
						end
					end
				end
			end
		end
		out.Overlaps = met
	end
	local rings = {}
	for _, d in gui:GetDescendants() do
		if d.Name == "LessonRing" and d.Visible then
			table.insert(rings, d.Parent.Name)
		end
	end
	out.Rings = rings
	local pointer = workspace:FindFirstChild("LessonPointer")
	local parts = 0
	if pointer then
		for _, d in pointer:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 and d.Position.Y > -1e4 then parts += 1 end
		end
	end
	out.Pointer = parts
	out.Page = Shop.Page
	out.Tank = TankPanel.isOpen()
	out.Mode = State.Mode
	return Http:JSONEncode(out)
end
workspace:GetAttributeChangedSignal("LTDo"):Connect(function()
	local line = tostring(workspace:GetAttribute("LTDo") or "")
	local verb, arg = string.match(line, "^(%w+)|([^|]*)|")
	local ok, said = pcall(function()
		if verb == "ui" then
			return ui()
		elseif verb == "fire" then
			Net.Action:FireServer(table.unpack(Http:JSONDecode(arg)))
		elseif verb == "trainer" then
			RS.Remotes.Trainer:FireServer("Up")
		elseif verb == "page" then
			Shop.go(if arg == "" then nil else arg)
		elseif verb == "tank" then
			TankPanel.toggle(arg == "on")
		elseif verb == "touch" then
			workspace:SetAttribute("HudTouch", arg == "on")
		elseif verb == "dive" then
			local strip = workspace.ClaudeBlockout.Dock:FindFirstChild("StartStrip", true).Position
			local _, root = State.character()
			dir = ((strip - root.Position) * Vector3.new(1, 0, 1)).Unit
			controls(false)
			walking = true
		elseif verb == "stay" then
			walking = false
			controls(true)
		elseif verb == "probe" then
			local gui = player.PlayerGui
			local out = {}
			local chat = gui:FindFirstChild("Chat")
			if chat then
				for _, d in chat:GetDescendants() do
					if d:IsA("TextLabel") and shown(d) and d.Text ~= "" then
						table.insert(out, string.format("chat %s %q at %s size %s", d:GetFullName(), string.sub(d.Text, 1, 40), tostring(d.AbsolutePosition), tostring(d.AbsoluteSize)))
					end
				end
			end
			local put = gui:FindFirstChild("PutAll", true)
			table.insert(out, "putall " .. tostring(put and put:GetFullName()) .. " shown=" .. tostring(put and shown(put)))
			local GuiService = game:GetService("GuiService")
			table.insert(out, "inset " .. tostring(GuiService:GetGuiInset()) .. " topbar " .. tostring(GuiService.TopbarInset))
			table.insert(out, "windows " .. tostring(require(Client.UI.Anim).Windows) .. " page " .. tostring(Shop.Page) .. " tank " .. tostring(TankPanel.isOpen()))
			table.insert(out, "index " .. tostring(player:GetAttribute("IndexClaims")) .. " paid " .. tostring(player:GetAttribute("IndexPaid")))
			return table.concat(out, "\n")
		end
		task.wait(0.6)
		return ui()
	end)
	report:FireServer(tostring(said) .. (if ok then "" else " FAILED"))
end)
'''


def run(args, timeout=120):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    eq = "=" * 6
    return f"[{eq}[" + str(v) + f"]{eq}]"


def job(code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=OUT) as f:
        f.write(code)
    try:
        return run([f.name])
    finally:
        Path(f.name).unlink(missing_ok=True)


def server(code, timeout=120):
    return run(["--ctx", "server", "--code", code], timeout=timeout)


def install(remove=False):
    return job(f"""local sss = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, at in {{ sss, sps }} do
	local old = at:FindFirstChild("ZZLTCheck")
	if old then old:Destroy() end
end
workspace:SetAttribute("LessonTest", if {lua(remove)} then nil else true)
workspace:SetAttribute("LTDo", nil)
workspace:SetAttribute("HudTouch", nil)
if {lua(remove)} then
	return "removed"
end
local s = Instance.new("Script")
s.Name = "ZZLTCheck"
s.Source = {lua(SERVER)}
s.Parent = sss
local c = Instance.new("LocalScript")
c.Name = "ZZLTCheck"
c.Source = {lua(CLIENT)}
c.Parent = sps
return "installed"
""")


def last_json(text):
    for line in reversed(text.splitlines()):
        line = line.strip()
        if line.startswith("{") or line.startswith("null"):
            try:
                return json.loads(line)
            except json.JSONDecodeError:
                pass
    return {"raw": text}


def cmd(c, arg="", wait=1.4):
    out = server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('LTSaid', '') "
        f"RS:SetAttribute('LTCmd', {lua(c + '|' + arg + '|' + str(time.time()))}) "
        f"task.wait({wait}) return RS:GetAttribute('LTSaid')"
    )
    return last_json(out)


def do(c, arg="", wait=1.4):
    out = server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('LTClient', '') "
        f"workspace:SetAttribute('LTDo', {lua(c + '|' + arg + '|' + str(time.time()))}) "
        f"task.wait({wait}) return RS:GetAttribute('LTClient')"
    )
    return last_json(out)


def check():
    log = open(OUT / "check.log", "w")
    fails = []

    def note(text):
        print(text)
        log.write(text + "\n")
        log.flush()

    def expect(name, ok, detail=""):
        note(f"{'PASS' if ok else 'FAIL'} {name} {detail}")
        if not ok:
            fails.append(name)

    def ui_ok(name, u, words=None, ring=None, pointer=None):
        expect(f"{name}: card up", u.get("Card") is True, json.dumps(u))
        if words:
            expect(f"{name}: words", words in (u.get("Words") or ""), str(u.get("Words")))
        if ring is not None:
            expect(f"{name}: ring", (ring in u.get("Rings", [])) if ring else u.get("Rings") == [], str(u.get("Rings")))
        if pointer is not None:
            expect(f"{name}: pointer", (u.get("Pointer", 0) > 0) == pointer, str(u.get("Pointer")))
        expect(f"{name}: overlaps none", not u.get("Overlaps"), str(u.get("Overlaps")))

    def window_ok(name, u, ring):
        expect(f"{name}: card down in its own window", u.get("Card") is False, json.dumps(u))
        expect(f"{name}: ring", ring in u.get("Rings", []), str(u.get("Rings")))

    # a new player: the opening lesson as it was, no tip
    s = cmd("state")
    note("start " + json.dumps(s))
    expect("new player: opening lesson", s.get("Lesson") == "Dive", str(s.get("Lesson")))
    expect("new player: no tip", s.get("LessonTip") is None)
    cmd("hands", "Clownfish")
    s = cmd("state")
    expect("opening running: still no tip with a fish in hand", s.get("LessonTip") is None, str(s.get("LessonTip")))

    # an older save: Done, no Tips
    cmd("paid")
    s = cmd("restore", json.dumps({"Done": True}))
    expect("older save: opening over", s.get("Lesson") is None, str(s.get("Lesson")))
    expect("older save, fish in hand, empty tank: Tank", s.get("LessonTip") == "Tank", str(s.get("LessonTip")))
    cmd("at", "far")
    u = do("ui")
    ui_ok("Tank far", u, words="OPEN YOUR TANK", pointer=True, ring="")
    cmd("at", "tank")
    u = do("ui")
    ui_ok("Tank near", u, words="CLICK YOUR TANK", ring="")
    u = do("tank", "on")
    window_ok("Tank open", u, "PutAll")
    do("fire", json.dumps(["Tank", "PutAll"]))
    do("tank", "off")
    s = cmd("state")
    expect("Tank done on PUT ALL IN", (s.get("TankFish") or 0) > 0 and s.get("LessonTip") != "Tank", json.dumps(s))

    # Sell: a fish to sell (the deposited one is equipped, so one in hand)
    cmd("zero")
    cmd("hands", "Clownfish")
    s = cmd("state")
    expect("Sell offered with a fish in hand", s.get("LessonTip") == "Sell", str(s.get("LessonTip")))
    cmd("at", "far")
    ui_ok("Sell far", do("ui"), words="SELL A FISH", pointer=True)
    cmd("at", "Sell")
    u = do("page", "Sell", wait=2)
    window_ok("Sell window", u, "Sell")
    do("fire", json.dumps(["Sell", "Hand", 1, "Clownfish"]))
    s = cmd("state")
    expect("Sell done on a sale", s.get("LessonTip") != "Sell", json.dumps(s))
    do("page", "")
    cmd("at", "far")

    # Aura: not offered short of its price, offered at it
    p = cmd("prices")
    note("prices " + json.dumps(p))
    cmd("zero")
    cmd("coins", str(p["Aura"] - 40))  # (the tank earns a few coins a second meanwhile)
    time.sleep(1.2)  # (LessonService looks again every 0.5 s: a tip offered at the sale's coins is taken back then)
    s = cmd("state")
    expect("Aura not offered a coin short", s.get("LessonTip") != "Aura", str(s.get("LessonTip")))
    cmd("coins", "40")
    s = cmd("state")
    expect("Aura offered at its price", s.get("LessonTip") == "Aura", str(s.get("LessonTip")))
    ui_ok("Aura far", do("ui"), words="BUY AN AURA", pointer=True)
    # death: away, and back after the respawn
    cmd("kill")
    s = cmd("state", wait=1)
    expect("death: no tip", s.get("LessonTip") is None, str(s.get("LessonTip")))
    time.sleep(8)
    s = cmd("state")
    expect("respawned: Aura again", s.get("LessonTip") == "Aura", str(s.get("LessonTip")))
    cmd("at", "Auras")
    u = do("page", "Auras", wait=2)
    window_ok("Aura window", u, "Cash")
    do("fire", json.dumps(["AuraBuy", 1]))
    s = cmd("state")
    expect("Aura done on the buy", s.get("Aura") == 1 and s.get("LessonTip") != "Aura", json.dumps(s))
    do("page", "")
    cmd("at", "far")

    # Seahorse: offered at its price, then skipped
    p = cmd("prices")
    cmd("zero")
    if p.get("Seahorse"):
        cmd("coins", str(p["Seahorse"]))
        s = cmd("state")
        expect("Seahorse offered at its price", s.get("LessonTip") == "Seahorse", str(s.get("LessonTip")))
        ui_ok("Seahorse far", do("ui"), words="UPGRADE YOUR SEAHORSE", pointer=True)
        cmd("at", "UpgradeBoard")
        ui_ok("Seahorse near", do("ui"), words="THE PRICE TO UPGRADE")
        do("fire", json.dumps(["LessonSkip", "Seahorse"]))
        s = cmd("state")
        expect("Seahorse skipped", s.get("LessonTip") != "Seahorse" and s.get("TrainerLevel") == 1, json.dumps(s))
        cmd("at", "far")

    # Pen: offered at its price, done on the upgrade
    p = cmd("prices")
    cmd("zero")
    if p.get("Pen"):
        cmd("coins", str(p["Pen"]))
        s = cmd("state")
        expect("Pen offered at its price", s.get("LessonTip") == "Pen", str(s.get("LessonTip")))
        ui_ok("Pen far", do("ui"), words="UPGRADE YOUR TANK", pointer=True)
        cmd("at", "PlotBoard")
        ui_ok("Pen near", do("ui"), words="THE PRICE TO UPGRADE")
        do("fire", json.dumps(["Plot", "Up"]))
        s = cmd("state")
        expect("Pen done on the upgrade", (s.get("PlotStage") or 0) > 0 and s.get("LessonTip") != "Pen", json.dumps(s))
        cmd("at", "far")

    # Sub: offered at its price (touch layout now), paused on a dive, done on the buy (it equips)
    do("touch", "on")
    p = cmd("prices")
    cmd("zero")
    cmd("coins", str(p["Sub"]))
    s = cmd("state")
    expect("Sub offered at its price", s.get("LessonTip") == "Sub", str(s.get("LessonTip")))
    u = do("ui")
    ui_ok("Sub far (touch)", u, words="BUY A SUBMARINE", pointer=True)
    expect("touch: SKIP 44 high", (u.get("SkipH") or 0) >= 44 * min(1, u.get("Screen", [0, 720])[1] / 720) - 1, str(u.get("SkipH")))
    do("dive")
    time.sleep(4)
    s = cmd("state")
    do("stay")
    expect("dive: no tip in the water", s.get("State") != "Dock" and s.get("LessonTip") is None, json.dumps(s))
    cmd("home")
    time.sleep(6)
    s = cmd("state")
    expect("home: Sub again", s.get("LessonTip") == "Sub", json.dumps(s))
    cmd("at", "Sub")
    u = do("page", "Sub", wait=2)
    window_ok("Sub window (touch)", u, "Buy")
    do("fire", json.dumps(["SubBuy", 1]))
    s = cmd("state")
    expect("Sub done on the buy (equipped)", s.get("SubTier") == 1 and s.get("SubEquip") == 1 and s.get("LessonTip") != "Sub", json.dumps(s))
    do("page", "")
    do("touch", "off")

    # saved: done and skipped kept; a restore can't undo them
    d = cmd("dump")
    note("dump " + json.dumps(d))
    tips = d.get("Tips", {})
    expect("dump keeps each", tips.get("Tank") == "Done" and tips.get("Sell") == "Done" and tips.get("Aura") == "Done"
           and tips.get("Seahorse") == "Skip" and tips.get("Sub") == "Done", json.dumps(tips))
    cmd("restore", json.dumps({"Done": True, "Tips": {"Seahorse": "Done"}}))
    d = cmd("dump")
    expect("restore merges, never undoes", d.get("Tips", {}).get("Seahorse") == "Skip", json.dumps(d))
    note("errors: " + str(server("local out = {} for _, e in game:GetService('LogService'):GetLogHistory() do if e.messageType == Enum.MessageType.MessageError then table.insert(out, e.message) end end return table.concat(out, ' || ', math.max(1, #out - 8))")))
    note(f"{len(fails)} failed: {fails}")
    log.close()
    return not fails


def shot(name):
    path = OUT / f"{name}.png"
    path.unlink(missing_ok=True)
    out = run(["shot", str(path)], timeout=60)
    end = time.time() + 10
    size = -1
    while time.time() < end:
        now = path.stat().st_size if path.exists() else -1
        if now > 0 and now == size:
            print(path)
            return
        size = now
        time.sleep(0.2)
    raise SystemExit("no shot: " + out)


if __name__ == "__main__":
    verb = sys.argv[1] if len(sys.argv) > 1 else ""
    if verb == "install":
        print(install())
    elif verb == "remove":
        print(install(True))
    elif verb == "run":
        sys.exit(0 if check() else 1)
    elif verb == "shot":
        shot(sys.argv[2])
    elif verb == "cmd":
        print(cmd(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else ""))
    elif verb == "do":
        print(do(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else ""))
    else:
        print(__doc__)
