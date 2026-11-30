"""Opening one's own pen (task pen, 2026-11-30; src/client/Lib/PenHit.luau, UI.TankPanel): checked in a Studio playtest.
    python tools/studio/pen_click_check.py install | remove   (in Edit, before Play: a server Script and a LocalScript)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/pen_click_check.py run                (in the playtest: the checks, and one still)
How: the server Script empties the player's hands and fills them with four fish (RideService.giveCarried) and stands
the player in front of their pen (AquariumService.frontOf). The LocalScript makes the first fish the ride fish (Action
"Hold", then "RideEquip" and "RideMount" as the keys do), then holds the camera at three places in front of the pen and
aims at the same points as the offline check (tools/pen/hit_test.luau): the fence's outer face, the plate's edge, the
corner post, the gate's sign, the boards, the floor, the neighbours' pens. Each is "clicked" and "tapped" through
TankPanel.click(x, y, finger), the very path a real click and tap take after the drag test (a script can't press the
real mouse), and hovered through TankPanel.pretendMouse. Then: the window opened while carrying (the list at the top,
the hands' cards without the ride fish, PUT ALL IN's count, the heading's hint), PUT ALL IN (the ride fish stays in
the hands), PUT IN asked for the ride fish (the server's "Ride"), and a click from too far (no window).
Log: work/pen/check.log; the still: docs/attachments/pen-open-carrying.png.
Needs Studio open with the studio-runner plugin and Rojo serving this repo.
"""
import json
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/pen"
OUT.mkdir(parents=True, exist_ok=True)
ATTACH = ROOT / "docs/attachments"
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")

HANDS = [["Clownfish", "Normal", ""], ["ReefShark", "Normal", ""], ["YellowTang", "Normal", ""], ["Pufferfish", "Big", "Silver"]]

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local AquariumService = require(Services:WaitForChild("AquariumService"))
local report = Instance.new("RemoteEvent")
report.Name = "ZZPenReport"
report.Parent = RS
report.OnServerEvent:Connect(function(_, text)
	RS:SetAttribute("PenClient", tostring(text))
end)
RS:GetAttributeChangedSignal("PenCmd"):Connect(function()
	local cmd = tostring(RS:GetAttribute("PenCmd") or "")
	local verb, arg = string.match(cmd, "^(%w+)|?([^|]*)")
	local player = Players:GetPlayers()[1]
	local ok, said = pcall(function()
		if verb == "setup" then
			while #RideService.carried(player) > 0 do
				RideService.takeCarried(player, 1)
			end
			for _, f in HttpService:JSONDecode(arg) do
				RideService.giveCarried(player, { Id = f[1], Size = f[2], Variant = f[3] })
			end
			return "hands=" .. #RideService.carried(player)
		elseif verb == "front" then
			local plot = AquariumService.plotOf(player)
			local spot = plot and AquariumService.frontOf(plot)
			if not spot then
				return "no plot"
			end
			player.Character:PivotTo(spot + Vector3.new(0, 3, 0))
			return "front of " .. plot.Name
		elseif verb == "state" then
			local list = HttpService:JSONDecode(player:GetAttribute("TankList") or "[]")
			local eq = RideService.equippedOf(player)
			return string.format("state=%s hands=%d tank=%d ride=%s",
				tostring(RideService.stateOf(player)), #RideService.carried(player), #list,
				if eq then eq.Id else "none")
		end
		return "?"
	end)
	RS:SetAttribute("PenSaid", tostring(said) .. " ok=" .. tostring(ok))
end)
'''

CLIENT = r'''
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local TankPanel = require(Client:WaitForChild("UI"):WaitForChild("TankPanel"))
local Net = require(RS:WaitForChild("Shared"):WaitForChild("Net"))
local report = RS:WaitForChild("ZZPenReport", 60)
local denied = {}
Net.Ride.OnClientEvent:Connect(function(kind, reason)
	if kind == "TankDenied" then
		table.insert(denied, tostring(reason))
	end
end)
local function plotAndWater()
	local plots = workspace.ClaudeBlockout.Dock.Plots
	local plot = plots:FindFirstChild(tostring(player:GetAttribute("Plot")))
	return plot, plot and plot:FindFirstChild("TankWater"), plots
end
-- (as tools/pen/hit_test.luau: cameras and aims in the water's axes; expected for a click and for a tap)
local CAMS = { FRONT = Vector3.new(0, 8, 62), LEFT = Vector3.new(-18, 6, 58), SIDE = Vector3.new(28, 9, 58) }
local CASES = {
	{ "front fence, outer face low", "FRONT", Vector3.new(20, -6.5, 31.2), true, true },
	{ "front fence, behind the board", "FRONT", Vector3.new(10, -4, 31.2), false, false },
	{ "front fence, top rail", "FRONT", Vector3.new(-20, -2.6, 31.0), true, true },
	{ "front plate edge", "FRONT", Vector3.new(5, -7.1, 30.95), true, true },
	{ "front corner post", "LEFT", Vector3.new(-23.7, -3, 31.1), true, true },
	{ "gate sign", "FRONT", Vector3.new(0, 1, 30.4), true, true },
	{ "the water, middle", "FRONT", Vector3.new(0, 0, 0), true, true },
	{ "side fence, outer face", "SIDE", Vector3.new(23.8, -4, 15), true, true },
	{ "side plate edge", "SIDE", Vector3.new(23.45, -7.1, 12), true, true },
	{ "side fence, back end", "SIDE", Vector3.new(23.6, -3, -28), true, true },
	{ "1 stud past the side fence", "SIDE", Vector3.new(24.9, -3, 15), true, true },
	{ "2.5 past the side fence", "SIDE", Vector3.new(26.1, -3, 15), false, true },
	{ "upgrade/plot board face (+x)", "FRONT", Vector3.new(11.4, -2.4, 34.25), false, false },
	{ "upgrade/plot board face (-x)", "FRONT", Vector3.new(-11.4, -2.4, 34.25), false, false },
	{ "floor 6 studs in front", "FRONT", Vector3.new(0, -8, 37), false, false },
	{ "neighbour's pen (+x)", "FRONT", Vector3.new(48, -3, 10), false, false },
	{ "neighbour's fence (+x side)", "SIDE", Vector3.new(27.5, -4, 0), false, false },
}
local function gui()
	return player.PlayerGui:FindFirstChild("TankPanel")
end
local function find(name)
	local g = gui()
	return g and g:FindFirstChild(name, true)
end
workspace:GetAttributeChangedSignal("PenDo"):Connect(function()
	local cmd = tostring(workspace:GetAttribute("PenDo") or "")
	local verb = string.match(cmd, "^(%w+)")
	local camera = workspace.CurrentCamera
	local plot, water, plots = plotAndWater()
	local said = ""
	if verb == "ride" then
		-- the first fish becomes the ride fish, as key 1 then Q do, and off it again (it stays equipped)
		local rows = HttpService:JSONDecode(player:GetAttribute("Hands") or "[]")
		Net.Action:FireServer("Hold", 1, rows[1] and rows[1][1])
		task.wait(1.2)
		Net.Action:FireServer("RideEquip")
		task.wait(1.6)
		Net.Action:FireServer("RideMount")
		task.wait(1.4)
		said = "EquippedKey=" .. tostring(player:GetAttribute("EquippedKey")) .. " EquippedIndex=" .. tostring(player:GetAttribute("EquippedIndex"))
	elseif verb == "targets" then
		local w = function(v) return water.CFrame:PointToWorldSpace(v) end
		camera.CameraType = Enum.CameraType.Scriptable
		local rows = {}
		for _, c in CASES do
			local at = w(c[3])
			camera.CFrame = CFrame.lookAt(w(CAMS[c[2]]), w(Vector3.new(0, -2, 10)))
			local s, on = camera:WorldToScreenPoint(at)
			local v = camera:WorldToViewportPoint(at)
			TankPanel.toggle(false)
			local click = TankPanel.click(s.X, s.Y, false)
			local clickOpen = TankPanel.isOpen()
			TankPanel.toggle(false)
			local tap = TankPanel.click(s.X, s.Y, true)
			TankPanel.toggle(false)
			TankPanel.pretendMouse(Vector2.new(v.X, v.Y))
			task.wait(0.15)
			local hovered = TankPanel.outlined()
			TankPanel.pretendMouse(nil)
			table.insert(rows, { c[1], on, click, tap, clickOpen, hovered, c[4], c[5] })
		end
		camera.CameraType = Enum.CameraType.Custom
		said = HttpService:JSONEncode(rows)
	elseif verb == "carry" then
		-- the window opened by a click on the pen while carrying
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(water.CFrame:PointToWorldSpace(Vector3.new(0, 14, 66)), water.Position)
		TankPanel.toggle(false)
		local s = camera:WorldToScreenPoint(water.Position)
		local hit = TankPanel.click(s.X, s.Y, false)
		task.wait(1.0)
		local list = find("List")
		local hands = find("Hands")
		local head = find("HandsHead")
		local all = find("PutAll")
		local cards = 0
		if hands then
			for _, d in hands:GetChildren() do
				if d:IsA("GuiObject") then cards += 1 end
			end
		end
		local word = all and all:FindFirstChildWhichIsA("TextLabel", true)
		local data = {
			hit = hit, open = TankPanel.isOpen(),
			canvasY = list and list.CanvasPosition.Y or -1,
			handsTop = hands and list and (hands.AbsolutePosition.Y - list.AbsolutePosition.Y) or -1,
			cards = cards,
			allVisible = all and all.Visible or false,
			allText = word and word.Text or "?",
			head = head and head.Text or "?",
			handsRows = #HttpService:JSONDecode(player:GetAttribute("Hands") or "[]"),
		}
		said = HttpService:JSONEncode(data)
	elseif verb == "putall" then
		table.clear(denied)
		Net.Action:FireServer("Tank", "PutAll")
		task.wait(1.5)
		said = "open=" .. tostring(TankPanel.isOpen()) .. " denied=" .. table.concat(denied, ",")
	elseif verb == "putride" then
		table.clear(denied)
		local index = player:GetAttribute("EquippedIndex")
		local rows = HttpService:JSONDecode(player:GetAttribute("Hands") or "[]")
		Net.Action:FireServer("Tank", "PutIn", index, rows[index or 0] and rows[index][1] or "")
		task.wait(1.2)
		said = "index=" .. tostring(index) .. " denied=" .. table.concat(denied, ",")
	elseif verb == "far" then
		TankPanel.toggle(false)
		local root = player.Character.HumanoidRootPart
		local back = root.CFrame
		root.CFrame = CFrame.new(water.CFrame:PointToWorldSpace(Vector3.new(0, 0, 90)))
		task.wait(0.6)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(water.CFrame:PointToWorldSpace(Vector3.new(0, 20, 110)), water.Position)
		local s = camera:WorldToScreenPoint(water.Position)
		local hit = TankPanel.click(s.X, s.Y, false)
		said = "hit=" .. tostring(hit) .. " open=" .. tostring(TankPanel.isOpen())
		root.CFrame = back
		task.wait(0.4)
		camera.CameraType = Enum.CameraType.Custom
	elseif verb == "free" then
		TankPanel.toggle(false)
		camera.CameraType = Enum.CameraType.Custom
		said = "free"
	elseif verb == "log" then
		local out = {}
		for _, e in game:GetService("LogService"):GetLogHistory() do
			if e.messageType == Enum.MessageType.MessageError then
				table.insert(out, (string.gsub(e.message, "%s+", " ")))
			end
		end
		said = "errors: " .. table.concat(out, " || ", math.max(1, #out - 8))
	end
	report:FireServer(said)
end)
'''


def run(args, timeout=120):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    return "[==[" + str(v) + "]==]"


def server(code, timeout=120):
    return run(["--ctx", "server", "--code", code], timeout=timeout)


def install(remove=False):
    job = f"""local sss = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, at in {{ sss, sps }} do
	local old = at:FindFirstChild("ZZPenCheck")
	if old then old:Destroy() end
end
workspace:SetAttribute("PenDo", nil)
if {lua(remove)} then
	return "removed"
end
local s = Instance.new("Script")
s.Name = "ZZPenCheck"
s.Source = {lua(SERVER)}
s.Parent = sss
local c = Instance.new("LocalScript")
c.Name = "ZZPenCheck"
c.Source = {lua(CLIENT)}
c.Parent = sps
return "installed"
"""
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=OUT) as f:
        f.write(job)
    return run([f.name])


def cmd(c, wait=0.8):
    return server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('PenCmd', {lua(c + '|' + str(time.time()))}) "
        f"task.wait({wait}) return RS:GetAttribute('PenSaid')"
    )


def do(c, wait=20):
    """a client step: waits until the client has answered (or `wait` seconds)"""
    return server(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('PenClient', '') "
        f"workspace:SetAttribute('PenDo', {lua(c + '|' + str(time.time()))}) "
        f"local t = os.clock() repeat task.wait(0.1) until RS:GetAttribute('PenClient') ~= '' or os.clock() - t > {wait} "
        f"return RS:GetAttribute('PenClient')",
        timeout=wait + 60,
    )


def answer(text):
    """the client's answer out of the runner's output (the last line that parses as JSON, or the text)"""
    for line in reversed(text.splitlines()):
        line = line.strip()
        for start in ("[", "{"):
            i = line.find(start)
            if i >= 0:
                try:
                    return json.loads(line[i:])
                except ValueError:
                    pass
    return text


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
        return None, out
    return Image.open(path).convert("RGB"), out


def check():
    log, results = [], []

    def note(text):
        print(text)
        log.append(text)

    def expect(name, ok, detail=""):
        results.append(ok)
        note(("PASS " if ok else "FAIL ") + name + (("  [" + str(detail) + "]") if detail else ""))

    note("setup: " + cmd("setup|" + json.dumps(HANDS), 1.5))
    note("front: " + cmd("front", 1.5))
    r = do("ride")
    note("ride: " + r)
    expect("the first fish is the ride fish", "EquippedKey=nil" not in r and "EquippedKey=" in r, r)
    note("state: " + cmd("state"))

    rows = answer(do("targets", 40))
    if not isinstance(rows, list):
        expect("targets answered", False, rows)
    else:
        note(f"{'aim':34} {'seen':5} {'click':6} {'tap':6} {'hover':6} expected")
        for name, on, click, tap, opened, hovered, want_click, want_tap in rows:
            note(f"{name:34} {str(on):5} {str(click):6} {str(tap):6} {str(hovered):6} {want_click}/{want_tap}")
            expect(f"{name}: click {want_click}, tap {want_tap}, hover as the click", on and click == want_click and tap == want_tap and hovered == want_click)
            if want_click:
                expect(f"{name}: the click opened the window (near enough)", opened is True)

    c = answer(do("carry"))
    note("carry: " + json.dumps(c))
    if isinstance(c, dict):
        expect("carrying: a click on the pen opens the window", c["hit"] and c["open"])
        expect("carrying: the list starts at the top, the hands first", c["canvasY"] == 0 and 0 <= c["handsTop"] < 60, c)
        expect("carrying: three cards in the hands (the ride fish is not one)", c["cards"] == 3 and c["handsRows"] == 4, c)
        expect("carrying: PUT ALL IN shown with the count 3", c["allVisible"] and "(3)" in c["allText"], c["allText"])
        expect("carrying: the heading points at PUT IN and PUT ALL IN", "PUT ALL IN" in c["head"], c["head"])
    img, out = shot(OUT / "raw_open_carrying.png")
    if img:
        img.save(ATTACH / "pen-open-carrying.png")
        note("still: docs/attachments/pen-open-carrying.png (look at it: a stale Studio window gives an old picture)")
    else:
        note("no still: " + out)

    s0 = cmd("state")
    p = do("putall")
    s1 = cmd("state")
    note("putall: " + p + " | " + s0 + " -> " + s1)
    expect("PUT ALL IN: three in, the ride fish stays in the hands", "hands=1" in s1 and "ride=Clownfish" in s1, s0 + " -> " + s1)
    r = do("putride")
    note("put ride: " + r)
    expect("PUT IN on the ride fish: the server says Ride", "denied=Ride" in r, r)
    f = do("far")
    note("far: " + f)
    expect("too far: the pen is hit but no window opens", "hit=true" in f and "open=false" in f, f)
    note("free: " + do("free"))
    note("client: " + do("log"))
    ok = all(results)
    note(f"{sum(results)}/{len(results)} passed")
    (OUT / "check.log").write_text("\n".join(log) + "\n")
    return ok


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "run"
    if what == "install":
        print(install())
    elif what == "remove":
        print(install(remove=True))
    else:
        sys.exit(0 if check() else 1)
