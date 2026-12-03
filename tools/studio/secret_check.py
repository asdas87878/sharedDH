"""Secret events (docs/design/secret-events.md; SecretService, SecretController, UI/SecretNews): checked in a Studio playtest.
On Windows, through the direct client (C:/Users/blast/RpgGame/tools/studio/studio_mcp.py). STUDIO_ID must be set.
    python tools/studio/secret_check.py install | remove   (in Edit, before Play: a server Script and a LocalScript)
    python tools/studio/secret_check.py play | stop        (stop also gives the mouse and the camera back)
    python tools/studio/secret_check.py cmd VERB [A]       (the server: now ID|draw, state, push ID, ten, ride ID[,max],
                                                            tell ID (a tame of the live event fish told to the hooks),
                                                            full N, home, cfg Section.Key=n)
    python tools/studio/secret_check.py do VERB [A]        (the client: log (News, Denied and Tame heard), show TEXT~SECONDS,
                                                            rect (the news line's box and what it meets), close (the dock
                                                            windows), page NAME (open one), cfg Section.Key=n)
    The phone sweep (an 844 x 390 phone, layouts 0-3, the longest lines): tools/studio/phone/news_dock.sh (on the dock)
    and news_ride.sh (mid-ride, one call a layout), on sim.luau and measure.luau; the 2026-12-03 run is in
    docs/design/secret-events.md.
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/secret"
OUT.mkdir(parents=True, exist_ok=True)
CLIENT = "C:/Users/blast/RpgGame/tools/studio/studio_mcp.py"
ID = os.environ.get("STUDIO_ID", "")

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local FishService = require(Services:WaitForChild("FishService"))
local Config = require(RS.Shared.Config)
local Net = require(RS.Shared.Net)
workspace:SetAttribute("Sandbox", false)
local function secrets()
	local out = {}
	for _, where in { workspace:FindFirstChild("Fish"), game:GetService("ServerStorage"):FindFirstChild("ParkedFish") } do
		for _, m in (where and where:GetChildren() or {}) do
			local w = FishService.get(m)
			if w and w.Secret then
				table.insert(out, w)
			end
		end
	end
	return out
end
local function describe(w)
	local home = w.Type.Home
	local from, to = FishService.landStart(home), FishService.landStart(home + 1)
	return string.format("%s home=%d zone=%d s=%d [%s..%s] parked=%s leave=%s taken=%s rider=%s", w.Type.Id, home,
		w.Zone, math.floor(w.S), tostring(from and math.floor(from)), tostring(to and math.floor(to)), tostring(w.Parked),
		tostring(w.SecretLeave), tostring(w.SecretTaken), tostring(w.Rider))
end
local function cmd(verb, a)
	local p = Players:GetPlayers()[1]
	if verb == "now" then
		workspace:SetAttribute("SecretNow", a)
		task.wait(0.3)
	elseif verb == "push" then
		-- past its land's end, as if it had swum there out of sight
		for _, w in secrets() do
			if w.Type.Id == a then
				local beyond = FishService.landStart(w.Type.Home + 1) or (FishService.streamLength() - 20)
				w.S = beyond + 40
				w.Home = w.S
				w.Zone = w.Type.Home + 1
			end
		end
	elseif verb == "ten" then
		local made, failed = {}, {}
		for _, fish in Config.Fish do
			if fish.Tier == "Secret" then
				local ok, w = pcall(FishService.putSecret, fish)
				if ok and w then
					table.insert(made, fish.Id .. "@" .. w.Zone)
					w.Model:Destroy()
				else
					table.insert(failed, fish.Id .. ":" .. tostring(w))
				end
			end
		end
		return "made " .. #made .. ": " .. table.concat(made, " ") .. " | failed: " .. table.concat(failed, " ")
	elseif verb == "ride" then
		-- the player sat on a fish of that kind in its own land, made a Secret, with Oxygen enough to hold it
		local id, max = string.match(a, "^([^,]+),?(.*)$")
		RideService.setMax(p, tonumber(max) or 1e8)
		local fish = Config.FishById[id]
		local s0 = FishService.landStart(fish.Home) + 80
		local at = FishService.streamPoint(s0, 16, 0)
		local along = (FishService.streamPoint(s0 + 10, 16, 0) - at).Unit
		RideService.sandboxReset(p, nil, id, "", { At = at, Along = along })
		for _ = 1, 20 do
			task.wait(0.25)
			for _, m in workspace.Fish:GetChildren() do
				local w = FishService.get(m)
				if w and w.Type.Id == id and not w.Secret then
					w.Secret = true
					m:SetAttribute("Secret", true)
					return "made a Secret: " .. describe(w)
				end
			end
		end
		return "no test fish came"
	elseif verb == "tell" then
		-- a tame of the live event fish told to every hook, as RideService's checks do (no ride needed)
		for _, w in secrets() do
			if w.Type.Id == a and not w.SecretTaken then
				RideService.tellTamed(p, w, true)
				task.wait(0.5)
				return "told: " .. describe(w) .. " model " .. tostring(w.Model.Parent ~= nil) .. " attr "
					.. tostring(Net.Folder:GetAttribute("Secrets"))
			end
		end
		return "no live " .. a
	elseif verb == "full" then
		for _ = 1, tonumber(a) or 3 do
			RideService.giveCarried(p, { Id = "Clownfish", Size = "Normal", Variant = "" })
		end
		return "carried " .. #RideService.carried(p)
	elseif verb == "home" then
		RideService.sendHome(p)
	elseif verb == "cfg" then
		local section, key, value = string.match(a, "^(%w+)%.(%w+)=(.+)$")
		Config[section][key] = tonumber(value)
		return "server " .. a
	end
	local lines = {}
	for _, w in secrets() do
		table.insert(lines, describe(w))
	end
	return string.format("attr=%s state=%s carried=%d | %s", tostring(RS.Remotes:GetAttribute("Secrets")),
		tostring(RideService.stateOf(p)), #RideService.carried(p), table.concat(lines, " ; "))
end
RS:GetAttributeChangedSignal("SCCmd"):Connect(function()
	local line = tostring(RS:GetAttribute("SCCmd"))
	local verb, a = string.match(line, "^(%w*)|([^|]*)|")
	local ok, said = pcall(cmd, verb, a)
	RS:SetAttribute("SCSaid", tostring(said))
end)
'''

CLIENT_LUA = r'''
local RS = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local SecretNews = require(Client:WaitForChild("UI"):WaitForChild("SecretNews"))
local Net = require(RS.Shared.Net)
local Config = require(RS.Shared.Config)
local log = {}
local function add(s)
	table.insert(log, string.format("%.1f %s", os.clock() % 1000, s))
end
Net.News.OnClientEvent:Connect(function(...)
	local bits = {}
	for _, v in { ... } do
		table.insert(bits, tostring(v))
	end
	add("News " .. table.concat(bits, " "))
end)
Net.Ride.OnClientEvent:Connect(function(what, a, b)
	if what == "Denied" or what == "Tamed" then
		add(tostring(what) .. " " .. tostring(a) .. " " .. tostring(b))
	end
end)
player:GetAttributeChangedSignal("Tame"):Connect(function()
	local t = player:GetAttribute("Tame")
	if t == 1 or (type(t) == "number" and t >= 0.95) then
		add("Tame " .. tostring(t))
	end
end)
local function shown(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("ScreenGui") or o.Enabled)
end
local function rect(o)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	return p.X, p.Y, p.X + s.X, p.Y + s.Y
end
local function drawn(o)
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		if o.Text ~= "" and o.TextTransparency < 0.95 then return true end
	end
	if o:IsA("ImageLabel") or o:IsA("ImageButton") then
		if o.Image ~= "" and o.ImageTransparency < 0.95 then return true end
	end
	return o.BackgroundTransparency < 0.95
end
local function cmd(verb, a)
	if verb == "log" then
		local out = table.concat(log, " / ")
		table.clear(log)
		return out
	elseif verb == "show" then
		local text, seconds = string.match(a, "^(.*)~(%d+)$")
		SecretNews.show(text, tonumber(seconds))
		return "shown"
	elseif verb == "close" then
		require(Client.UI.Shop).go(nil)
		return "closed"
	elseif verb == "page" then
		-- a dock window opened as its button does (Shop, Index, Deposit, ...)
		require(Client.UI.Shop).go(a)
		return "page " .. a
	elseif verb == "cfg" then
		local section, key, value = string.match(a, "^(%w+)%.(%w+)=(.+)$")
		Config[section][key] = tonumber(value)
		return "client " .. a
	elseif verb == "rect" then
		local news = SecretNews.frame()
		if not news then return "no news line on screen" end
		local x0, y0, x1, y1 = rect(news)
		local view = workspace.CurrentCamera.ViewportSize
		local inset = game:GetService("GuiService"):GetGuiInset()
		local out = { string.format("news %d,%d..%d,%d (view %dx%d, inset %d, topbar %d)", x0, y0, x1, y1, view.X, view.Y,
			inset.Y, game:GetService("GuiService").TopbarInset.Max.Y) }
		for _, o in player.PlayerGui:GetDescendants() do
			if o:IsA("GuiObject") and not o:IsDescendantOf(news) and o ~= news and shown(o) and drawn(o) then
				local a0, b0, a1, b1 = rect(o)
				local w = math.min(x1, a1) - math.max(x0, a0)
				local h = math.min(y1, b1) - math.max(y0, b0)
				if w > 0 and h > 0 and (a1 - a0) * (b1 - b0) < view.X * view.Y * 0.6 then
					table.insert(out, string.format("%s %dpx2", o:GetFullName():gsub("^.-PlayerGui%.", ""), w * h))
				end
			end
		end
		return table.concat(out, " / ")
	end
	return "?"
end
workspace:GetAttributeChangedSignal("SCDo"):Connect(function()
	local line = tostring(workspace:GetAttribute("SCDo"))
	local verb, a = string.match(line, "^(%w*)|(.*)|[%d%.]+$")
	local ok, said = pcall(cmd, verb, a)
	workspace:SetAttribute("SCClient", tostring(said))
end)
'''


def call(tool, args, timeout=120):
    path = OUT / "_args.json"
    path.write_text(json.dumps({"studio_id": ID, **args}), encoding="utf-8")
    r = subprocess.run(
        [sys.executable, CLIENT, "call", tool, "@" + str(path), str(timeout)],
        capture_output=True,
        text=True,
        encoding="utf-8",
    )
    for line in r.stdout.splitlines():
        if line.startswith('{"content"'):
            return json.loads(line)
    return {"content": [{"type": "text", "text": "ERR " + r.stdout[-800:] + r.stderr[-400:]}]}


def text(result):
    return "\n".join(c.get("text", "") for c in result["content"])


def luau(code, where):
    return text(call("execute_luau", {"datamodel_type": where, "code": code}))


def lua(v):
    return "[==[" + str(v) + "]==]"


def install(remove=False):
    return luau(
        f"""local sss = game:GetService("ServerScriptService")
local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, at in {{ sss, sps }} do
	local old = at:FindFirstChild("ZZSecretCheck")
	if old then old:Destroy() end
end
if {"true" if remove else "false"} then
	return "removed"
end
local s = Instance.new("Script")
s.Name = "ZZSecretCheck"
s.Source = {lua(SERVER)}
s.Parent = sss
local c = Instance.new("LocalScript")
c.Name = "ZZSecretCheck"
c.Source = {lua(CLIENT_LUA)}
c.Parent = sps
return "installed"
""",
        "Edit",
    )


def cmd(v, a=""):
    return luau(
        f"local RS = game:GetService('ReplicatedStorage') RS:SetAttribute('SCCmd', {lua(f'{v}|{a}|{time.time()}')}) "
        f"task.wait(1) return RS:GetAttribute('SCSaid')",
        "Server",
    )


def do(v, a=""):
    return luau(
        f"workspace:SetAttribute('SCDo', {lua(f'{v}|{a}|{time.time()}')}) task.wait(0.4) "
        f"return workspace:GetAttribute('SCClient')",
        "Client",
    )


def main():
    verb, rest = sys.argv[1], sys.argv[2:]
    if verb in ("install", "remove"):
        print(install(verb == "remove"))
    elif verb == "play":
        print(text(call("start_stop_play", {"is_start": True})))
    elif verb == "stop":
        print(text(call("start_stop_play", {"is_start": False})))
        time.sleep(6)
        print(
            luau(
                "task.delay(0.5, function() game:GetService('UserInputService').MouseBehavior = Enum.MouseBehavior.Default "
                "workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed end) return 'ok'",
                "Edit",
            )
        )
    elif verb == "cmd":
        print(cmd(*rest))
    elif verb == "do":
        print(do(*rest))


main()
