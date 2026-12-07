"""The portal and the way through it (Config.Portal, src/client/Controllers/PortalController): checked in a playtest.
    python tools/studio/portal_check.py install | remove   (in Edit, before Play: a server Script and a LocalScript)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/portal_check.py run [BACK] [FISH] [SIDE]   (seated on FISH (HellfinShark) BACK studs (900)
                                                   before the portal's face, SIDE studs (0) right of its middle, at the
                                                   herd's height, looking at it; Config.Portal.On switched on for this
                                                   Play on our machine only; rides in and through; log
                                                   work/portal/check.log, frames work/portal/frames.txt)
    python tools/studio/portal_check.py run BACK FISH SIDE 1 NET   (the same, with the pull held off all the way in
                                                   (PortalController.block, as a let-go's wait): the net alone must
                                                   take us through, Nets 1; NET "aloft": State.SubAloft held on
                                                   instead, as a sub trip left it)
                                                   (u2, 2026-12-07: a second `run` in the same Play starts while
                                                   still Riding the last run's fish, so its "SameFish" compares with
                                                   that fish and its camera jump is the reseat, at about 0.4 s. Read
                                                   the cut in frames.txt; Stats count from Play on, so take the
                                                   difference from the run before)
    python tools/studio/portal_check.py park [BACK] [UP]  (the rider held still BACK studs before the face, the camera
                                                   UP studs over the floor looking at the portal: for stills)
    python tools/studio/portal_check.py home
Reported: when the pull began (studs before the face, seconds to it), how long it ran, the hold, the cut (how far it
carried us, the mode and the fish before and after: the ride must go on, on the same fish), the orange at each stage and
when it was gone, the camera's biggest jump between frames other than the cut's, the shake's most, Oxygen before and
after, the wild fish within 300 studs 3 s after (the herd where we came out), the portal's own frame cost (its step,
ms: mean and most) and its counts, and errors.
Needs Studio open with the studio-runner plugin and this repo's src in the place.
"""
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/portal"
OUT.mkdir(parents=True, exist_ok=True)
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")

SERVER = r'''
local RS = game:GetService("ReplicatedStorage")
local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
local RideService = require(Services:WaitForChild("RideService"))
local ask = Instance.new("RemoteEvent")
ask.Name = "ZZPortalAsk"
ask.Parent = RS
ask.OnServerEvent:Connect(function(player, verb, a, b, c)
	if verb == "report" then
		RS:SetAttribute("PTClient", tostring(a))
	elseif verb == "ride" then
		RideService.setMax(player, 1e13)
		RideService.sandboxReset(player, nil, c, "", { At = a, Along = b })
	elseif verb == "home" then
		RideService.sendHome(player)
	end
end)
'''

CLIENT = r'''
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Client = script.Parent:WaitForChild("Client")
local Controllers = Client:WaitForChild("Controllers")
local Config = require(RS:WaitForChild("Shared"):WaitForChild("Config"))
local Endless = require(RS.Shared:WaitForChild("Endless"))
local State = require(Client:WaitForChild("Lib"):WaitForChild("State"))
local Shake = require(Client.Lib:WaitForChild("Shake"))
local RideController = require(Controllers:WaitForChild("RideController"))
local PortalController = require(Controllers:WaitForChild("PortalController"))
local Build = require(Controllers.PortalController:WaitForChild("Build"))
local ask = RS:WaitForChild("ZZPortalAsk")
local player = Players.LocalPlayer
local errors = {}
game:GetService("ScriptContext").Error:Connect(function(message, trace)
	table.insert(errors, message .. " @ " .. string.sub(tostring(trace), 1, 120))
end)
local function report(t)
	ask:FireServer("report", t)
end
local function siteNow()
	return Build.site(Endless.shift(), Config.Portal.Lap)
end
local function seat(back, fish, side)
	local site = siteNow()
	local centre = site.Base * CFrame.new(site.PX, site.FloorY + 200, 0)
	local F = centre.LookVector
	local floor = site.Base.Position.Y + site.FloorY
	local at = centre.Position - F * back + centre.RightVector * side
	at = Vector3.new(at.X, floor + Config.Herd.RideHeight + 12, at.Z)
	ask:FireServer("ride", at, F, fish)
	return centre, F
end
RS:GetAttributeChangedSignal("PTCmd"):Connect(function()
	local cmd = tostring(RS:GetAttribute("PTCmd") or "")
	local parts = string.split(cmd, "|")
	local verb = parts[1]
	if verb == "home" then
		Config.Portal.On = 0
		ask:FireServer("home")
		report("home")
		return
	end
	if verb == "park" then
		Config.Portal.On = 1
		local back, up = tonumber(parts[2]) or 600, tonumber(parts[3]) or 85
		local site = siteNow()
		local centre = site.Base * CFrame.new(site.PX, site.FloorY + 200, 0)
		local F = centre.LookVector
		local at = centre.Position - F * back
		at = Vector3.new(at.X, site.Base.Position.Y + site.FloorY + up, at.Z)
		ask:FireServer("ride", at - F * 40 + Vector3.new(0, -40, 0), F, "HellfinShark")
		task.wait(1.5)
		local camera = workspace.CurrentCamera
		local look = centre.Position + Vector3.new(0, 30, 0)
		local conn
		conn = RunService:BindToRenderStep("ZZPortalPark", Enum.RenderPriority.Last.Value, function()
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = CFrame.lookAt(at, look)
		end)
		report(string.format("parked %d before the face, %d up; built %s", back, up, tostring(PortalController.built() ~= nil)))
		return
	end
	if verb ~= "run" then
		return
	end
	pcall(function() RunService:UnbindFromRenderStep("ZZPortalPark") end)
	Config.Portal.On = 1
	local back, fish, side = tonumber(parts[2]) or 900, parts[3] or "HellfinShark", tonumber(parts[4]) or 0
	-- (film: the way through stretched this many times on our machine, so Studio's slow shots catch it)
	local stretch = tonumber(parts[5]) or 1
	-- (x1: "net" holds the pull off all the way in, "aloft" keeps State.SubAloft on: the net alone must take us through)
	local net = parts[6] or ""
	local P = Config.Portal
	local kept = { Lead = P.Lead, Pull = P.Pull, Least = P.Least, FadeOut = P.FadeOut }
	for k, v in kept do
		P[k] = v * stretch
	end
	local centre, F = seat(back, fish, side)
	-- wait to be on the fish
	local t0 = os.clock()
	while State.Mode ~= "Riding" and os.clock() - t0 < 8 do
		task.wait(0.1)
	end
	local yaw = math.atan2(-F.X, -F.Z)
	RideController.look(yaw, math.rad(-8))
	if net == "net" then
		PortalController.block(30)
	end
	local aloft = if net == "aloft" then RunService.Heartbeat:Connect(function()
		State.SubAloft = true
	end) else nil
	local fishBefore = State.Fish
	local o2Before = player:GetAttribute("Oxygen")
	local frames = {}
	local lastCam = nil
	local mostJump, mostJumpAt = 0, 0
	local mostShake = 0
	local began = os.clock()
	local cutAt, pullAt, holdAt, clearAt = nil, nil, nil, nil
	local pullD, pullSpeed = nil, nil
	local beforeCut, afterCut = nil, nil
	local veilAtCut = nil
	local lastPhase = "Idle"
	local done = false
	local step = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock() - began
		local camera = workspace.CurrentCamera
		local _, root = State.character()
		local phase = PortalController.phase()
		local gui = player.PlayerGui:FindFirstChild("PortalVeil")
		local veil = gui and gui.Enabled and gui:FindFirstChild("Veil")
		local orange = if veil then 1 - veil.BackgroundTransparency else 0
		local built = PortalController.built()
		local d = if built and root then (Build.face(built, root.Position)) else nil
		if phase == "Pull" and lastPhase == "Idle" then
			pullAt = now
			pullD = d
			pullSpeed = root and root.AssemblyLinearVelocity:Dot(F)
		end
		if phase == "Hold" and lastPhase == "Pull" then
			holdAt = now
		end
		if phase == "Out" and lastPhase == "Hold" then
			cutAt = now
			veilAtCut = orange
		end
		if phase == "Idle" and lastPhase == "Out" then
			clearAt = now
		end
		local cam = camera.CFrame.Position
		if lastCam then
			local jump = (cam - lastCam).Magnitude
			if jump > mostJump and not (phase == "Out" and lastPhase == "Hold") then
				mostJump, mostJumpAt = jump, now
			end
		end
		lastCam = cam
		mostShake = math.max(mostShake, Shake.moving())
		lastPhase = phase
		table.insert(frames, string.format("%.3f %s %s %.3f %.2f %s %s %s", now, State.Mode, phase, orange,
			Shake.moving(), if d then string.format("%.0f", d) else "-", if root then string.format("%.0f,%.0f,%.0f", root.Position.X, root.Position.Y, root.Position.Z) else "-",
			string.format("%.1f", dt * 1000)))
	end)
	while os.clock() - began < 25 do
		if cutAt and os.clock() - began > cutAt + 3 and not afterCut then
			local _, root = State.character()
			local near = 0
			local herd = workspace:FindFirstChild("Fish")
			for _, m in (if herd then herd:GetChildren() else {}) do
				if m:IsA("Model") and m.PrimaryPart and root
					and (m.PrimaryPart.Position - root.Position).Magnitude < 300 and m ~= State.Fish then
					near += 1
				end
			end
			afterCut = { Mode = State.Mode, SameFish = State.Fish == fishBefore and fishBefore ~= nil, Near = near,
				Oxygen = player:GetAttribute("Oxygen"), Pos = root and tostring(root.Position) }
			break
		end
		task.wait(0.1)
	end
	step:Disconnect()
	if aloft then
		aloft:Disconnect()
		State.SubAloft = false
	end
	PortalController.block(0)
	local stats = PortalController.Stats
	local built = PortalController.built()
	local c = built and built.Count
	local out = {
		pull_began_s = pullAt, pull_began_studs_before_face = pullD, pull_speed_toward = pullSpeed,
		pull_s = stats.LastPull, hold_s = stats.LastHold, cut_s = cutAt, clear_s = clearAt,
		fade_out_s = if clearAt and cutAt then clearAt - cutAt else nil,
		orange_at_cut = veilAtCut, carried = tostring(stats.Carried), cuts = stats.Cuts, cancels = stats.Cancels,
		nets = stats.Nets, last_skip = stats.LastSkip, skips = stats.Skips, pulls = stats.Pulls, net_mode = net,
		camera_most_jump_besides_cut = mostJump, camera_most_jump_at = mostJumpAt, shake_most_move = mostShake,
		oxygen_before = o2Before, after = afterCut,
		portal_step_ms_mean = stats.StepMean, portal_step_ms_most = stats.StepMost,
		parts = c and c.Parts, moving = c and c.Moving, lights = c and c.Lights, particles = c and c.Rate,
		errors = errors,
	}
	report(game:GetService("HttpService"):JSONEncode(out) .. "\n#FRAMES\n" .. table.concat(frames, "\n"))
	for k, v in kept do
		P[k] = v
	end
	Config.Portal.On = 0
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
        'for _, x in { SSS:FindFirstChild("ZZPortalServer"), SPS:FindFirstChild("ZZPortalClient") } do x:Destroy() end',
    ]
    if not remove:
        lines += [
            'local s = Instance.new("Script") s.Name = "ZZPortalServer" s.Source = ' + json.dumps(SERVER) + ' s.Parent = SSS',
            'local l = Instance.new("LocalScript") l.Name = "ZZPortalClient" l.Source = ' + json.dumps(CLIENT) + ' l.Parent = SPS',
        ]
    lines.append('return "' + ("removed" if remove else "installed") + '"')
    print(job("\n".join(lines)))


def command(cmd, wait=0):
    job(f'local RS = game:GetService("ReplicatedStorage") RS:SetAttribute("PTClient", "") RS:SetAttribute("PTCmd", "") task.wait(0.1) RS:SetAttribute("PTCmd", {json.dumps(cmd)}) return "sent"', "server")
    t0 = time.time()
    while time.time() - t0 < wait:
        time.sleep(1.5)
        out = job('return game:GetService("ReplicatedStorage"):GetAttribute("PTClient") or ""', "server")
        text = out.strip()
        if text and "#FRAMES" in text or (wait < 40 and len(text) > 3):
            return text
    return ""


if __name__ == "__main__":
    verb = sys.argv[1] if len(sys.argv) > 1 else "run"
    if verb in ("install", "remove"):
        install(verb == "remove")
    elif verb == "home":
        print(command("home", 10))
    elif verb == "park":
        print(command("park|" + "|".join(sys.argv[2:4]), 15))
    elif verb == "film":
        # the way through stretched STRETCH (4) times, Studio's window shot as fast as it goes (about 1 to 2 a second)
        # into $TMPDIR/portal_film/, then a gif of the frames from just before the orange to just after it clears
        from PIL import Image
        import os
        stretch = sys.argv[2] if len(sys.argv) > 2 else "4"
        out = Path(os.environ.get("TMPDIR") or OUT) / "portal_film"
        out.mkdir(parents=True, exist_ok=True)
        for f in out.glob("*.png"):
            f.unlink()
        job('local RS = game:GetService("ReplicatedStorage") RS:SetAttribute("PTClient", "") RS:SetAttribute("PTCmd", "") task.wait(0.1) RS:SetAttribute("PTCmd", ' + json.dumps("run|1600|HellfinShark|0|" + stretch) + ') return "sent"', "server")
        t0 = time.time()
        k = 0
        while time.time() - t0 < 32:
            raw = out / f"{k:03d}.png"
            run(["shot", str(raw)])
            last = -1
            for _ in range(40):
                size = raw.stat().st_size if raw.exists() else 0
                if size > 1000 and size == last:
                    break
                last = size
                time.sleep(0.1)
            k += 1
        print("frames", k)
        text = ""
        for _ in range(30):  # (the report comes after the ride: read it, never clear it)
            text = job('return game:GetService("ReplicatedStorage"):GetAttribute("PTClient") or ""', "server").strip()
            if "#FRAMES" in text:
                break
            time.sleep(1.5)
        head, _, frames = text.partition("#FRAMES")
        (OUT / "film.log").write_text(head)
        print(head[:1500])
    elif verb == "run":
        text = command("run|" + "|".join(sys.argv[2:7]), 60)
        head, _, frames = text.partition("#FRAMES")
        (OUT / "frames.txt").write_text(frames.strip() + "\n")
        (OUT / "check.log").write_text(head)
        print(head[:4000])
