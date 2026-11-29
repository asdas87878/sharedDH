"""The phone's RIDE FISH button (NULLROOM mobile-ride, 2026-11-29; UI/RideButton): checked and pictured in a playtest.
    python tools/studio/mobile_ride_check.py install | remove   (in Edit, before Play: a server Script and a LocalScript)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/mobile_ride_check.py run                (in the playtest)
How: the HUD's Root is moved into an 844 by 390 frame (an iPhone held sideways, HUD scale 1) with the phone layout on
(workspace HudTouch) and every piece placed for it, with a stand-in drawn where Roblox's jump button goes on that screen
(Studio shows no TouchGui). Keys go through EquipController.press, the button's tap through RideButton.press (what its
Activated fires; a script can't make a finger's touch). The server Script puts fish in the hands and reports the
player's attributes. Log: work/mobile_ride/check.log; pictures docs/attachments/mobile-ride-*.png.
Needs Studio open with the studio-runner plugin, and the repo's code in the place (tools/ui/catch_show/sync_src.py).
"""
import json
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/mobile_ride"
OUT.mkdir(parents=True, exist_ok=True)
ATTACH = ROOT / "docs/attachments"
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")
PHONE = (844, 390)
EDGE = (255, 0, 255)  # the phone frame's outline, found in the shot by its colour

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local report = Instance.new("RemoteEvent")
report.Name = "ZZMRReport"
report.Parent = RS
report.OnServerEvent:Connect(function(_, text)
	RS:SetAttribute("MRClient", tostring(text))
end)
RS:GetAttributeChangedSignal("MRCmd"):Connect(function()
	local cmd = tostring(RS:GetAttribute("MRCmd") or "")
	local verb, arg = string.match(cmd, "^(%w+)|?([^|]*)")
	local player = Players:GetPlayers()[1]
	local ok, said = pcall(function()
		if verb == "setup" then
			for _, f in game:GetService("HttpService"):JSONDecode(arg) do
				RideService.giveCarried(player, { Id = f[1], Size = f[2], Variant = f[3] })
			end
			return "hands " .. #RideService.carried(player)
		elseif verb == "clear" then
			while #RideService.carried(player) > 0 do
				RideService.takeCarried(player, 1)
			end
			return "hands 0"
		elseif verb == "stand" then
			local spawn = workspace.ClaudeBlockout.Dock.DockSpawn
			player.Character:PivotTo(CFrame.new(spawn.Position + Vector3.new(0, 4, 0)) * CFrame.Angles(0, math.rad(tonumber(arg) or 0), 0))
			return "stood"
		elseif verb == "state" then
			local landF = workspace:FindFirstChild("LandFish")
			return string.format("state=%s held=%s eq=%s mounted=%s landModels=%d",
				tostring(RideService.stateOf(player)), tostring(player:GetAttribute("HeldFish")),
				tostring(player:GetAttribute("EquippedFish")), tostring(player:GetAttribute("LandMounted")),
				if landF then #landF:GetChildren() else 0)
		elseif verb == "dive" then
			player.Character:PivotTo(CFrame.new(RideService.sandboxStart()))
			return "dived"
		elseif verb == "home" then
			RideService.sendHome(player)
			return "home"
		end
		return "?"
	end)
	RS:SetAttribute("MRSaid", tostring(said) .. " " .. tostring(ok))
end)
'''

CLIENT = r'''
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local UI = Client:WaitForChild("UI")
local EquipController = require(Client:WaitForChild("Controllers"):WaitForChild("EquipController"))
local RideButton = require(UI:WaitForChild("RideButton"))
local Shop = require(UI:WaitForChild("Shop"))
local report = RS:WaitForChild("ZZMRReport", 60)
local W, H = __W__, __H__
local phone, jump = nil, nil
local denied = ""
Net.Ride.OnClientEvent:Connect(function(kind, a, b)
	if kind == "Denied" and a == "Equip" then
		denied = tostring(b)
	end
end)

local function rect(g)
	return g.AbsolutePosition.X, g.AbsolutePosition.Y, g.AbsolutePosition.X + g.AbsoluteSize.X, g.AbsolutePosition.Y + g.AbsoluteSize.Y
end
local function overlaps(a, b)
	local ax0, ay0, ax1, ay1 = rect(a)
	local bx0, by0, bx1, by1 = rect(b)
	return ax0 < bx1 and bx0 < ax1 and ay0 < by1 and by0 < ay1
end
-- every visible piece of the HUD with a size, its own children too (the hotbar's slots, the pack's words)
local function pieces(root, skip)
	local list = {}
	for _, d in root:GetDescendants() do
		if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 2 and not d:IsDescendantOf(skip) and d ~= skip then
			local seen, at = true, d
			while at and at ~= root do
				if at:IsA("GuiObject") and not at.Visible then
					seen = false
				end
				at = at.Parent
			end
			local text = d:IsA("TextLabel") and d.Text ~= ""
			if seen and (d:IsA("GuiButton") or d:IsA("ImageLabel") or text or (d:IsA("Frame") and d.BackgroundTransparency < 0.95)) then
				table.insert(list, d)
			end
		end
	end
	return list
end

local function ui()
	local b = RideButton.instance()
	if not b then
		return "button=none"
	end
	local x0, y0, x1, y1 = rect(b)
	local fx0, fy0, fx1, fy1 = 0, 0, 0, 0
	if phone then
		fx0, fy0, fx1, fy1 = rect(phone)
	end
	local hits = {}
	if b.Visible then
		local root = phone and phone:FindFirstChild("Root") or player.PlayerGui.RideHud.Root
		for _, g in pieces(root, b) do
			if overlaps(b, g) then
				table.insert(hits, (string.gsub(g:GetFullName(), "^.*Root%.", "")))
			end
		end
	end
	local word = b:FindFirstChild("Word", true)
	return string.format("shown=%s word=%s box=%d,%d,%d,%d inPhone=%s jumpGap=%s hits=[%s] denied=%s",
		tostring(b.Visible), if word then word.Text else "?",
		x0 - fx0, y0 - fy0, x1 - fx0, y1 - fy0,
		tostring(phone ~= nil and x0 >= fx0 and y0 >= fy0 and x1 <= fx1 and y1 <= fy1),
		if jump then tostring(math.floor(select(2, rect(jump)) - y1)) else "n/a",
		table.concat(hits, ","), denied)
end

local function phoneOn(on)
	local gui = player.PlayerGui:WaitForChild("RideHud")
	local hud = gui:FindFirstChild("Root") or (phone and phone:FindFirstChild("Root"))
	if on and not phone then
		local holder = Instance.new("ScreenGui")
		holder.Name = "ZZMRPhone"
		holder.ResetOnSpawn = false
		holder.ScreenInsets = Enum.ScreenInsets.None
		holder.DisplayOrder = 5
		holder.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		holder.Parent = player.PlayerGui
		phone = Instance.new("Frame")
		phone.Name = "Phone"
		phone.AnchorPoint = Vector2.new(0.5, 0.5)
		phone.Position = UDim2.fromScale(0.5, 0.5)
		phone.Size = UDim2.fromOffset(W, H)
		phone.BackgroundTransparency = 1
		phone.ClipsDescendants = true
		phone.Parent = holder
		local edge = Instance.new("UIStroke")
		edge.Thickness = 4
		edge.Color = Color3.fromRGB(255, 0, 255)
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Parent = phone
		-- where Roblox's jump button stands on this screen (its TouchJumpController: a short side of 500 or less)
		jump = Instance.new("Frame")
		jump.Name = "ZZJump"
		jump.Position = UDim2.new(1, -95, 1, -90)
		jump.Size = UDim2.fromOffset(70, 70)
		jump.BackgroundColor3 = Color3.new(1, 1, 1)
		jump.BackgroundTransparency = 0.55
		jump.ZIndex = 50
		jump.Parent = phone
		Instance.new("UICorner", jump).CornerRadius = UDim.new(1, 0)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "jump"
		t.TextSize = 14
		t.ZIndex = 51
		t.Parent = jump
		hud.Parent = phone
	elseif not on and phone then
		hud = phone:FindFirstChild("Root")
		if hud then
			hud.Parent = gui
		end
		phone.Parent:Destroy()
		phone, jump = nil, nil
	end
	hud = gui:FindFirstChild("Root") or phone:FindFirstChild("Root")
	if on then
		-- the HUD as HudController lays it out on this phone: scale 1, the phone layout
		hud:FindFirstChildOfClass("UIScale").Scale = 1
		hud.Size = UDim2.fromScale(1, 1)
		for _, name in { "LandStrip", "StatRows", "HubButtons", "PackIcon", "Slots", "Rings", "HopButton" } do
			require(UI:WaitForChild(name)).place(true)
		end
		require(UI.Slots).fit(W)
		RideButton.place(1, Vector2.new(W, H))
	end
	return "phone " .. tostring(on)
end

workspace:GetAttributeChangedSignal("MRDo"):Connect(function()
	local cmd = tostring(workspace:GetAttribute("MRDo") or "")
	local verb, a = string.match(cmd, "^(%w+)|?([^|]*)")
	local said = ""
	denied = ""
	if verb == "key" then
		EquipController.press(Enum.KeyCode[a])
		task.wait(0.8)
	elseif verb == "tap" then
		RideButton.press()
		task.wait(0.8)
	elseif verb == "raw" then
		Net.Action:FireServer(a)
		task.wait(0.8)
	elseif verb == "shop" then
		Shop.go(if a == "on" then "Shop" else nil)
		task.wait(0.3)
	elseif verb == "phone" then
		said = phoneOn(a == "on")
		task.wait(0.3)
	end
	report:FireServer(said .. " " .. ui() .. " @" .. cmd)
end)
'''.replace("__W__", str(PHONE[0])).replace("__H__", str(PHONE[1]))


def run(args, timeout=120):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if v is None:
        return "nil"
    return "[==[" + str(v) + "]==]"


def server(code):
    return run(["--ctx", "server", "--code", code])


def install(remove=False):
    job = f"""local sss = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, at in {{ sss, sps }} do
	local old = at:FindFirstChild("ZZMRCheck")
	if old then old:Destroy() end
end
for _, k in {{ "MRDo", "HudTouch" }} do
	workspace:SetAttribute(k, nil)
end
if {lua(remove)} then
	return "removed"
end
local s = Instance.new("Script")
s.Name = "ZZMRCheck"
s.Source = {lua(SERVER)}
s.Parent = sss
local c = Instance.new("LocalScript")
c.Name = "ZZMRCheck"
c.Source = {lua(CLIENT)}
c.Parent = sps
return "installed " .. #c.Source
"""
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=OUT) as f:
        f.write(job)
    return run([f.name])


def cmd(c, wait=0.8):
    return server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('MRCmd', {lua(c + '|' + str(time.time()))}) "
        f"task.wait({wait}) return RS:GetAttribute('MRSaid')"
    )


def do(c, wait=1.4):
    return server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('MRClient', '') "
        f"workspace:SetAttribute('MRDo', {lua(c + '|' + str(time.time()))}) "
        f"task.wait({wait}) return RS:GetAttribute('MRClient')"
    )


def setw(**kw):
    code = ""
    for k, v in kw.items():
        code += f"workspace:SetAttribute({lua(k)}, {lua(v)}) "
    return server(code + "return 'ok'")


def shot(path):
    path = Path(path)
    path.unlink(missing_ok=True)
    out = run(["shot", str(path)], timeout=60)
    size, end = -1, time.time() + 10
    while time.time() < end:
        now = path.stat().st_size if path.exists() else -1
        if now > 0 and now == size:
            break
        size = now
        time.sleep(0.15)
    else:
        raise SystemExit("no shot: " + out)
    return Image.open(path).convert("RGB")


def phone_still(name):
    """The phone frame, found by its magenta outline, cut out of a shot of the Studio window."""
    im = shot(OUT / f"raw_{name}.png")
    px = im.load()
    xs, ys = [], []
    for y in range(0, im.height, 2):
        for x in range(0, im.width, 2):
            r, g, b = px[x, y]
            if r > 230 and g < 40 and b > 230:
                xs.append(x)
                ys.append(y)
    if not xs:
        im.save(ATTACH / f"mobile-ride-{name}.png")
        return "no outline found: whole window saved"
    box = (min(xs) - 2, min(ys) - 2, max(xs) + 3, max(ys) + 3)
    im.crop(box).save(ATTACH / f"mobile-ride-{name}.png")
    return f"cropped {box}"


RESULTS = []


def field(state, key):
    for part in state.split(" "):
        if part.startswith(key + "="):
            return part[len(key) + 1 :]
    return None


def check():
    log = []

    def note(text):
        print(text)
        log.append(text)

    def expect(name, ok, detail=""):
        RESULTS.append((name, ok))
        note(("PASS " if ok else "FAIL ") + name + (("  [" + detail + "]") if detail else ""))

    def st():
        s = cmd("state")
        note("    " + s)
        return s

    def clear_of_all(u):
        return field(u, "hits") == "[]" and field(u, "inPhone") == "true" and int(field(u, "jumpGap") or -1) >= 4

    note("clear: " + cmd("clear"))
    note("stand: " + cmd("stand|180", 1.2))
    note("setup: " + cmd("setup|" + json.dumps([["Clownfish", "Normal", ""], ["ReefShark", "Big", "Gold"]]), 1.2))

    # the keyboard: never
    setw(HudTouch=False)
    time.sleep(0.6)
    do("key|One")
    u = do("ui")
    note("keyboard, holding: " + u)
    expect("keyboard: hidden while holding a fish", field(u, "shown") == "false", u)
    do("key|One")  # put away

    # the phone
    setw(HudTouch=True)
    time.sleep(0.6)
    note(do("phone|on"))
    u = do("ui")
    expect("phone, nothing held or equipped: hidden", field(u, "shown") == "false", u)
    do("key|One")
    u = do("ui")
    s = st()
    expect("phone, holding: RIDE FISH", field(u, "shown") == "true" and field(u, "word") == "RIDE" and field(s, "held") == "Clownfish", u)
    expect("phone: inside the screen, clear of the jump button and every HUD piece", clear_of_all(u), u)
    note("still: " + phone_still("holding"))

    # tap: mount
    u = do("tap")
    s = st()
    expect("tap: equips the held fish and rides it", field(s, "eq") == "Clownfish" and field(s, "mounted") == "true" and field(s, "landModels") == "1", s)
    expect("then HOP OFF", field(u, "shown") == "true" and field(u, "word") == "HOP", u)
    expect("HOP OFF clear of everything too", clear_of_all(u), u)
    time.sleep(1.0)
    note("still: " + phone_still("mounted"))
    # tap: off
    u = do("tap")
    s = st()
    expect("tap: hops off, still equipped", field(s, "mounted") == "nil" and field(s, "eq") == "Clownfish" and field(s, "landModels") == "0", s)
    expect("then RIDE FISH again (the equipped one)", field(u, "shown") == "true" and field(u, "word") == "RIDE", u)
    # tap: back on
    u = do("tap")
    s = st()
    expect("tap: remounts the equipped fish", field(s, "mounted") == "true" and field(s, "eq") == "Clownfish", s)
    expect("then HOP OFF", field(u, "word") == "HOP", u)

    # a window over it: hidden
    u = do("shop|on")
    expect("the Shop open: hidden", field(u, "shown") == "false", u)
    u = do("shop|off")
    expect("the Shop shut: back", field(u, "shown") == "true", u)

    # the ride slot's own press and cross, as before
    do("raw|RideMount")
    s = st()
    expect("the ride slot's press still gets off", field(s, "mounted") == "nil" and field(s, "eq") == "Clownfish", s)
    do("raw|RideMount")
    s = st()
    expect("and back on", field(s, "mounted") == "true", s)
    do("key|Q")
    s = st()
    expect("Q still gets off", field(s, "mounted") == "nil" and field(s, "eq") == "Clownfish", s)
    do("raw|RideUnequip")
    s = st()
    u = do("ui")
    expect("the cross (X) still unequips", field(s, "eq") == "nil" and field(s, "mounted") == "nil", s)
    expect("nothing held or equipped: hidden", field(u, "shown") == "false", u)

    # in the water: hidden, and back on the dock it comes back
    for key in ("One", "Two"):  # (the hotbar's order is its own: whichever slot holds the Reef Shark)
        do("key|" + key)
        if field(cmd("state"), "held") == "ReefShark":
            break
        do("key|" + key)  # (put away)
    do("tap")
    s = st()
    expect("tap on a held Reef Shark rides it", field(s, "eq") == "ReefShark" and field(s, "mounted") == "true", s)
    note("dive: " + cmd("dive", 3))
    s = st()
    u = do("ui")
    expect("in the water: hidden", field(s, "state") != "Dock" and field(u, "shown") == "false", s + " / " + u)
    note("home: " + cmd("home", 3))
    time.sleep(2.5)
    u = do("ui")
    note("    after home: " + u)
    expect("back on the dock with the fish equipped: RIDE FISH", field(u, "shown") == "true" and field(u, "word") == "RIDE", u)

    note(do("phone|off"))
    setw(HudTouch=None)
    passed = sum(1 for _, ok in RESULTS if ok)
    note(f"\n{passed}/{len(RESULTS)} PASS")
    (OUT / "check.log").write_text("\n".join(log) + "\n")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "run"
    if what == "install":
        print(install())
    elif what == "remove":
        print(install(remove=True))
    else:
        check()
