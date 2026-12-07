"""The second dive in the game (Config.SecondDive, docs/design/second-dive.md): checked in a playtest.
    python tools/studio/second_dive_check.py install | remove   (in Edit, before Play: a server Script, a LocalScript, and
                                                    Workspace "SecondDiveOn" 1 + "PortalOn" 1, which switch the dive
                                                    and the portal's server side on in Studio only; remove clears them)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/second_dive_check.py tour [SECONDS] [FISH]   (seated on FISH (HellfinShark) at the start of each
                                                    of lands 11-15 in turn, riding SECONDS (12) down its lane, the camera
                                                    kept on the lane ahead; log work/second_dive/tour.log)
    python tools/studio/second_dive_check.py through [SECONDS] [FISH]   (one ride from the start of land 11 down the
                                                    whole dive, up to SECONDS (100): each land change (time, land,
                                                    metres, fish near, mode), mode changes, frame times a land, and
                                                    at the lane's end (or 10 s stuck) ten seconds more; through.log)
Reported for each land: where we were put, the land and metres the HUD's sums give there (Zones.locate) at the start and
the end, the mode at the end (still Riding?), studs ridden, wild fish within 300 studs at 3 s and at the end, the frame
time (mean, worst, frames over 33 ms) and the frames a second; with the server's FishService.stats() before and after,
and every script error on the client.
Needs Studio open with the studio-runner plugin, this repo's src in the place, and the second dive's map loaded
(tools/studio/areas/second/*.luau).
"""
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/second_dive"
OUT.mkdir(parents=True, exist_ok=True)
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local FishService = require(Services:WaitForChild("FishService"))
local ask = Instance.new("RemoteEvent")
ask.Name = "ZZSecondAsk"
ask.Parent = RS
ask.OnServerEvent:Connect(function(player, verb, a, b, c)
	if verb == "report" then
		RS:SetAttribute("SDClient", tostring(a))
	elseif verb == "ride" then
		-- (endless air: the meter drains a share of the max, so even a huge max runs out in a long ride)
		player:SetAttribute("AdminEndlessAir", true)
		RideService.setMax(player, 1e13)
		RideService.sandboxReset(player, nil, c, "", { At = a, Along = b })
	elseif verb == "stats" then
		local ok, s = pcall(FishService.stats)
		local parts = {}
		if ok and type(s) == "table" then
			for k, v in s do
				if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
					table.insert(parts, k .. "=" .. tostring(v))
				end
			end
		end
		RS:SetAttribute("SDStats", table.concat(parts, " "))
	elseif verb == "home" then
		RideService.sendHome(player)
	end
end)
'''

CLIENT = r'''
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Client = script.Parent:WaitForChild("Client")
local Controllers = Client:WaitForChild("Controllers")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Lane = require(RS.Shared:WaitForChild("Lane"))
local Zones = require(RS.Shared:WaitForChild("Zones"))
local Dives = require(RS.Shared:WaitForChild("Dives"))
local Net = require(RS.Shared:WaitForChild("Net"))
local State = require(Client:WaitForChild("Lib"):WaitForChild("State"))
local RideController = require(Controllers:WaitForChild("RideController"))
local ask = RS:WaitForChild("ZZSecondAsk")
local player = Players.LocalPlayer
local errors = {}
game:GetService("ScriptContext").Error:Connect(function(message, trace)
	table.insert(errors, message .. " @ " .. string.sub(tostring(trace), 1, 160))
end)
local function report(t)
	ask:FireServer("report", t)
end
local function near(root)
	local n = 0
	local herd = workspace:FindFirstChild("Fish")
	for _, m in (if herd then herd:GetChildren() else {}) do
		if m:IsA("Model") and m.PrimaryPart and root and m ~= State.Fish
			and (m.PrimaryPart.Position - root.Position).Magnitude < 300 then
			n += 1
		end
	end
	return n
end
local function where(root)
	if not root then
		return "-"
	end
	local zone, along, metres = Zones.locate(State.Zones, root.Position)
	return string.format("%s %s %.2f %.0fm", zone and tostring(zone.Index) or "-", zone and zone.Name or "-", along, metres)
end
RS:GetAttributeChangedSignal("SDCmd"):Connect(function()
	local cmd = tostring(RS:GetAttribute("SDCmd") or "")
	local parts = string.split(cmd, "|")
	if parts[1] == "home" then
		ask:FireServer("home")
		report("home")
		return
	end
	if parts[1] == "through" then
		-- one ride from the start of land 11 to the dive's end (or SECONDS), logging each land change on the way
		local seconds, fish = tonumber(parts[2]) or 100, parts[3] or "HellfinShark"
		local second = {}
		for _, zone in State.Zones do
			if zone.Dive == 2 then
				table.insert(second, zone)
			end
		end
		local json = Net.Folder:GetAttribute("LanePath2")
		if #second == 0 or type(json) ~= "string" or json == "" then
			report(HttpService:JSONEncode({ error = "no second dive published" }))
			return
		end
		-- (with the Golden Core's laps, the lane goes on through them as Course's getLane2 builds it)
		local Endless = require(RS.Shared:WaitForChild("Endless"))
		local laps2 = Net.Folder:GetAttribute("EndlessLaps2")
		Endless.Second:begin(if type(laps2) == "number" then laps2 else 0)
		local l = Endless.Second:lane(Lane.build(second, json))
		local lastLap = 0
		local s0 = (l.ZoneStart[1] or 0) + 80
		local centre, along = Lane.at(l, s0)
		ask:FireServer("ride", centre + Vector3.new(0, Config.Herd.RideHeight + 12, 0), Vector3.new(along.X, 0, along.Z).Unit, fish)
		local t0 = os.clock()
		while State.Mode == "Riding" and os.clock() - t0 < 3 do
			task.wait(0.05)
		end
		while State.Mode ~= "Riding" and os.clock() - t0 < 10 do
			task.wait(0.1)
		end
		local out = { lane_length = l.Length, laps2 = Endless.Second:laps(), seated_s = os.clock() - t0, events = {}, lands = {} }
		local dts, over = {}, 0
		local conn = RunService.RenderStepped:Connect(function(dt)
			table.insert(dts, dt)
			if dt > 1 / 30 then
				over += 1
			end
		end)
		local began, lastS, lastLand, lastMode, stuck, lastPos = os.clock(), s0, nil, State.Mode, 0, nil
		local landT, landDts = began, 1
		local function closeLand(t)
			if lastLand then
				local sum, most, n = 0, 0, 0
				for k = landDts, #dts do
					sum += dts[k]
					most = math.max(most, dts[k])
					n += 1
				end
				table.insert(out.lands, { land = lastLand, secs = math.floor((t - landT) * 10) / 10,
					frame_ms_mean = if n > 0 then math.floor(sum / n * 10000) / 10 else -1,
					frame_ms_most = math.floor(most * 10000) / 10 })
			end
			landT, landDts = t, #dts + 1
		end
		while os.clock() - began < seconds do
			local _, r = State.character()
			local t = os.clock() - began
			if r then
				local s = Lane.project(l, r.Position, lastS)
				lastS = s
				local ahead = Lane.at(l, math.min(s + 160, l.Length))
				local d = ahead + Vector3.new(0, Config.Herd.RideHeight, 0) - r.Position
				RideController.look(math.atan2(-d.X, -d.Z), math.clamp(math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude), -0.6, 0.3))
				local zone, _, metres = Zones.locate(State.Zones, r.Position)
				local land = zone and zone.Index or -1
				if land ~= lastLand then
					closeLand(os.clock())
					table.insert(out.events, string.format("t=%.1f land %s %s s=%.0f %.0fm near=%d mode=%s", t, tostring(land),
						zone and zone.Name or "-", s, metres, near(r), State.Mode))
					lastLand = land
				end
				local lap = Endless.Second:lapOf(r.Position.Z)
				if lap ~= lastLap and Dives.of(r.Position) == 2 then
					table.insert(out.events, string.format("t=%.1f lap %d s=%.0f %s near=%d mode=%s", t, lap, s, where(r),
						near(r), State.Mode))
					lastLap = lap
				end
				if lastPos and (r.Position - lastPos).Magnitude > 150 then
					table.insert(out.events, string.format("t=%.1f MOVED %.0f studs in a step to %s mode=%s", t,
						(r.Position - lastPos).Magnitude, where(r), State.Mode))
				end
				if lastPos and (r.Position - lastPos).Magnitude < 1 then
					stuck += 0.25
				else
					stuck = 0
				end
				lastPos = r.Position
				if s >= l.Length - 40 or stuck >= 10 then
					table.insert(out.events, string.format("t=%.1f %s s=%.0f of %.0f %s near=%d mode=%s", t,
						if stuck >= 10 then "still 10 s" else "lane end", s, l.Length, where(r), near(r), State.Mode))
					-- ten seconds more at the end: does the ride hold?
					local hold = os.clock()
					while os.clock() - hold < 10 do
						task.wait(0.5)
					end
					local _, r2 = State.character()
					table.insert(out.events, string.format("t=%.1f after 10 s: %s near=%d mode=%s moved=%.0f", os.clock() - began,
						where(r2), near(r2), State.Mode, if r2 then (r2.Position - r.Position).Magnitude else -1))
					break
				end
			end
			if State.Mode ~= lastMode then
				table.insert(out.events, string.format("t=%.1f mode %s -> %s", t, tostring(lastMode), tostring(State.Mode)))
				lastMode = State.Mode
			end
			task.wait(0.25)
		end
		closeLand(os.clock())
		conn:Disconnect()
		local over33 = over
		out.frames_over_33ms = over33
		out.errors = errors
		report(HttpService:JSONEncode(out))
		return
	end
	if parts[1] ~= "tour" then
		return
	end
	local seconds, fish = tonumber(parts[2]) or 12, parts[3] or "HellfinShark"
	local out = { on = Config.SecondDive.On, zones = #State.Zones, portal_to = tostring(Config.Portal.To), lands = {} }
	local second = {}
	for _, zone in State.Zones do
		if zone.Dive == 2 then
			table.insert(second, zone)
		end
	end
	out.second_lands = #second
	local json = Net.Folder:GetAttribute("LanePath2")
	if #second == 0 or type(json) ~= "string" or json == "" then
		out.error = "no second dive published (Zones Dive 2: " .. #second .. ", LanePath2: " .. type(json) .. ")"
		report(HttpService:JSONEncode(out))
		return
	end
	local l = Lane.build(second, json)
	out.lane_length = l.Length
	for k, zone in second do
		local s0 = (l.ZoneStart[k] or 0) + 80
		local centre, along = Lane.at(l, s0)
		local flat = Vector3.new(along.X, 0, along.Z).Unit
		local at = centre + Vector3.new(0, Config.Herd.RideHeight + 12, 0)
		ask:FireServer("ride", at, flat, fish)
		local t0 = os.clock()
		-- (riding already, the reset first takes us off: wait for that, then for the new seat)
		while State.Mode == "Riding" and os.clock() - t0 < 3 do
			task.wait(0.05)
		end
		while State.Mode ~= "Riding" and os.clock() - t0 < 10 do
			task.wait(0.1)
		end
		local row = { land = zone.Index, name = zone.Name, put = string.format("%.0f,%.0f,%.0f", at.X, at.Y, at.Z),
			seated_s = os.clock() - t0, mode_start = State.Mode }
		local _, root = State.character()
		row.hud_start = where(root)
		local startPos = root and root.Position
		local dts, over = {}, 0
		local lastS = s0
		local began = os.clock()
		local conn = RunService.RenderStepped:Connect(function(dt)
			table.insert(dts, dt)
			if dt > 1 / 30 then
				over += 1
			end
		end)
		local near3 = nil
		while os.clock() - began < seconds do
			local _, r = State.character()
			if r then
				local s = Lane.project(l, r.Position, lastS)
				lastS = s
				local ahead = Lane.at(l, math.min(s + 160, l.Length))
				local d = ahead + Vector3.new(0, Config.Herd.RideHeight, 0) - r.Position
				RideController.look(math.atan2(-d.X, -d.Z), math.clamp(math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude), -0.6, 0.3))
			end
			if not near3 and os.clock() - began >= 3 then
				near3 = near(r)
			end
			task.wait(0.25)
		end
		conn:Disconnect()
		local _, r = State.character()
		local sum, most = 0, 0
		for _, dt in dts do
			sum += dt
			most = math.max(most, dt)
		end
		row.mode_end = State.Mode
		row.hud_end = where(r)
		row.ridden = if r and startPos then math.floor((r.Position - startPos).Magnitude) else -1
		row.lane_s_end = math.floor(lastS)
		row.near_3s = near3
		row.near_end = near(r)
		row.frame_ms_mean = if #dts > 0 then math.floor(sum / #dts * 10000) / 10 else -1
		row.frame_ms_most = math.floor(most * 10000) / 10
		row.frames_over_33ms = over
		row.fps = if sum > 0 then math.floor(#dts / sum * 10) / 10 else -1
		table.insert(out.lands, row)
	end
	out.errors = errors
	report(HttpService:JSONEncode(out))
end)
'''


def run(args, timeout=120):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout or "") + (r.stderr or "")


def job(source, ctx=None, timeout=120):
    p = OUT / "job.luau"
    p.write_text(source)
    return run(([] if not ctx else ["--ctx", ctx]) + [str(p)], timeout)


def install(remove=False):
    lines = [
        'local SSS = game:GetService("ServerScriptService")',
        'local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")',
        'for _, x in { SSS:FindFirstChild("ZZSecondServer"), SPS:FindFirstChild("ZZSecondClient") } do x:Destroy() end',
    ]
    if remove:
        lines += ['workspace:SetAttribute("SecondDiveOn", nil)', 'workspace:SetAttribute("PortalOn", nil)']
    else:
        lines += [
            'local s = Instance.new("Script") s.Name = "ZZSecondServer" s.Source = ' + json.dumps(SERVER) + ' s.Parent = SSS',
            'local l = Instance.new("LocalScript") l.Name = "ZZSecondClient" l.Source = ' + json.dumps(CLIENT) + ' l.Parent = SPS',
            'workspace:SetAttribute("SecondDiveOn", 1)',
            'workspace:SetAttribute("PortalOn", 1)',
        ]
    lines.append('return "' + ("removed" if remove else "installed") + '"')
    print(job("\n".join(lines)))


def server_stats():
    # (the game's own FishService.stats, through the BindableFunction it leaves in ServerStorage in Studio)
    return job('local ok, s = pcall(function() return game:GetService("ServerStorage"):FindFirstChild("FishStats") '
               'and game:GetService("ServerStorage").FishStats:Invoke() end) '
               'if not ok or type(s) ~= "table" then return tostring(s) end '
               'local t = {} for k, v in s do if type(v) ~= "table" then table.insert(t, k .. "=" .. tostring(v)) end end '
               'table.sort(t) return table.concat(t, " ")', "server").strip()


def command(cmd, wait):
    job(f'local RS = game:GetService("ReplicatedStorage") RS:SetAttribute("SDClient", "") RS:SetAttribute("SDCmd", "") '
        f'task.wait(0.1) RS:SetAttribute("SDCmd", {json.dumps(cmd)}) return "sent"', "server")
    t0 = time.time()
    while time.time() - t0 < wait:
        time.sleep(3)
        text = job('return game:GetService("ReplicatedStorage"):GetAttribute("SDClient") or ""', "server").strip()
        if len(text) > 3:
            return text
    return ""


if __name__ == "__main__":
    verb = sys.argv[1] if len(sys.argv) > 1 else "tour"
    if verb in ("install", "remove"):
        install(verb == "remove")
    elif verb == "home":
        print(command("home", 15))
    elif verb == "tour":
        seconds = sys.argv[2] if len(sys.argv) > 2 else "12"
        fish = sys.argv[3] if len(sys.argv) > 3 else "HellfinShark"
        before = server_stats()
        text = command(f"tour|{seconds}|{fish}", 5 * (float(seconds) + 14) + 30)
        after = server_stats()
        log = f"server before: {before}\nclient: {text}\nserver after: {after}\n"
        (OUT / "tour.log").write_text(log)
        try:
            data = json.loads(text.split("\n", 1)[0]) if text.startswith("{") else None
        except ValueError:
            data = None
        print(json.dumps(data, indent=1)[:6000] if data else log[:6000])
    elif verb == "through":
        seconds = sys.argv[2] if len(sys.argv) > 2 else "100"
        fish = sys.argv[3] if len(sys.argv) > 3 else "HellfinShark"
        text = command(f"through|{seconds}|{fish}", float(seconds) + 60)
        (OUT / "through.log").write_text(text + "\n")
        try:
            data = json.loads(text) if text.startswith("{") else None
        except ValueError:
            data = None
        print(json.dumps(data, indent=1)[:6000] if data else text[:6000])
