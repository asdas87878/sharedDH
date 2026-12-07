--!nocheck
-- The portal's way through, frame by frame, offline (x1, 2026-12-07; docs/design/portal.md, "Why a ride went straight
-- through"). Scripted rides into lap 2's portal, measured with the game's own sums (Build.site, Build.centre, faceOf,
-- acrossOf) and decided by the game's own PortalController/Gate, each beside the controller's old rules (before x1,
-- copied below as they were) to show which rides those let through with nothing.
--   ~/.rokit/tool-storage/lune-org/lune/0.11.1/lune run tools/portal/gate_test.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local V = roblox.Vector3
local CF = roblox.CFrame

local env = setmetatable({
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
}, { __index = _G })
local Build = luau.load(fs.readFile("src/client/Controllers/PortalController/Build.luau"), { environment = env })()
local Gate = luau.load(fs.readFile("src/client/Controllers/PortalController/Gate.luau"), { environment = env })()

-- Config.Portal's numbers, read from the file (the ones the way through uses)
local configText = fs.readFile("src/shared/Config.luau")
local portalBlock = string.match(configText, "Config%.Portal = (%b{})")
assert(portalBlock, "no Config.Portal in Config.luau")
local function num(name: string): number
	local v = string.match(portalBlock, "\n%s*" .. name .. " = ([%d%.]+)")
	assert(v, "Config.Portal." .. name .. " not found")
	return tonumber(v)
end
local C = {
	Lap = num("Lap"),
	Lead = num("Lead"),
	Close = num("Close"),
	Pull = num("Pull"),
	Least = num("Least"),
	Turned = num("Turned"),
	TurnedFor = num("TurnedFor"),
	HoldMost = num("HoldMost"),
	HopMost = num("HopMost"),
	FadeOut = num("FadeOut"),
	Again = num("Again"),
	Jump = num("Jump"),
}
local shift = V.new(-224, -354.1, 2440) -- Config.Endless ShiftX, ShiftY, To - From (as portal_sums_check.luau)
local site = Build.site(shift, C.Lap)
local centre = Build.centre(site)
local F = centre.LookVector
local R = site.Base.RightVector

-- the old rules (PortalController before x1, main 1a4e0b3e..aaab8e3c): Idle, Pull, Hold, Out, by one frame's numbers
local function oldNew()
	return { Phase = "Idle", Began = 0, Length = 2, D0 = 1, ReadyAt = 0, OutT = 0, Pulls = 0, Cuts = 0, Cancels = 0 }
end
local function oldStep(s, f, dt)
	local now = f.Now
	local function fade(wait)
		s.Phase = "Out"
		s.OutT = 0
		s.ReadyAt = now + wait
	end
	local water = f.Mode == "Riding" or f.Mode == "Jumping" or f.Mode == "Free"
	if s.Phase == "Idle" then
		if now < s.ReadyAt or not water or f.Dying or f.Aloft then
			return nil
		end
		local d = f.D
		if d < -30 or d > 1500 or not f.Across then
			return nil
		end
		if d <= C.Close or (f.Toward > 5 and d / f.Toward <= C.Lead) then
			s.Phase, s.Began, s.D0 = "Pull", now, math.max(d, 1)
			s.Length = math.clamp(if f.Toward > 5 then d / f.Toward else C.Pull, C.Least, C.Pull)
			s.Pulls += 1
		end
	elseif s.Phase == "Pull" then
		local u = math.clamp((now - s.Began) / s.Length, 0, 1)
		u = math.max(u, math.clamp(1 - f.D / s.D0, 0, 1))
		if u < C.Turned and (f.Toward < 0 or not f.Across) then
			s.Cancels += 1
			fade(1)
			return nil
		end
		if f.Dying or f.Mode == "Dock" then
			s.Cancels += 1
			fade(C.Again)
			return nil
		end
		if u >= 1 then
			s.Phase, s.Began = "Hold", now
		end
	elseif s.Phase == "Hold" then
		local held = now - s.Began
		if f.Dying or f.Mode == "Dock" then
			s.Cancels += 1
			fade(C.Again)
			return nil
		end
		local can = f.Mode == "Riding" or f.Mode == "Free"
		if can or held >= C.HoldMost then
			if can then
				s.Cuts += 1
				fade(C.Again)
				return "Cut"
			end
			s.Cancels += 1
			fade(C.Again)
		end
	elseif s.Phase == "Out" then
		s.OutT += math.min(dt, 0.05)
		if s.OutT >= C.FadeOut then
			s.Phase = "Idle"
		end
	end
	return nil
end

-- A ride: `at(t)` gives where what the cut carries is (d before the face, side studs right of the middle, up studs over
-- the hole's middle), its speed on toward the portal, the mode, and where we ourselves sit off it (studs along the way
-- on: + toward the portal). `frames(t)` the frame's length at t.
local function place(d: number, side: number, up: number)
	return centre.Position - F * d + R * side + V.new(0, up, 0)
end

local function ride(spec)
	local s = Gate.new()
	local o = oldNew()
	local t = 0
	local newCut, oldCut = false, false
	local newAt, oldAt = nil, nil
	local acts = {}
	while t < (spec.Time or 12) do
		local dt = if spec.frames then spec.frames(t) else 1 / 60
		t += dt
		local w = spec.at(t)
		local pos = w.Pos or place(w.D, w.Side or 0, w.Up or -150)
		local me = pos + F * (w.Ahead or 0)
		local vel = w.Vel or F * (w.Toward or 0)
		local frame = {
			Now = t,
			Ready = true,
			Mode = w.Mode or "Riding",
			Dying = w.Dying or false,
			Aloft = w.Aloft or false,
			D = (Build.faceOf(centre, pos)),
			Across = Build.acrossOf(site, pos),
			Toward = vel:Dot(F),
			Rd = (Build.faceOf(centre, me)),
			RAcross = Build.acrossOf(site, me),
			Landed = true,
		}
		if spec.setup and not spec.didSetup then
			spec.didSetup = true
			spec.setup(s, o, t)
		end
		if not newCut then
			local act = Gate.step(s, frame, C)
			if act then
				table.insert(acts, string.format("%.2f %s", t, act))
			end
			if act == "Cut" then
				Gate.cut(s, t, true, C)
				newCut, newAt = true, frame.D
			end
			if s.Phase == "Out" and not newCut then
				s.FadeLeft = (s.FadeLeft or C.FadeOut) - math.min(dt, 0.05)
				if s.FadeLeft <= 0 then
					s.FadeLeft = nil
					Gate.faded(s)
				end
			end
		end
		if not oldCut then
			if oldStep(o, frame, dt) == "Cut" then
				oldCut, oldAt = true, frame.D
			end
		end
	end
	return {
		New = newCut,
		Old = oldCut,
		NewAt = newAt,
		OldAt = oldAt,
		Nets = s.Stats.Nets,
		Cancels = s.Stats.Cancels,
		OldCancels = o.Cancels,
		Skip = s.Stats.LastSkip,
		Acts = table.concat(acts, ", "),
	}
end

-- A straight ride at `v` studs a second from 1,400 before the face
local function straight(v: number, extra)
	return function(t)
		local w = { D = 1400 - v * t, Toward = v }
		if extra then
			extra(w, t, v)
		end
		return w
	end
end

local fails = 0
local function check(name: string, spec, wantNew: boolean, wantOld: boolean?)
	local r = ride(spec)
	local ok = r.New == wantNew and (wantOld == nil or r.Old == wantOld)
	if not ok then
		fails += 1
	end
	print(
		string.format(
			"%s %-58s new %-5s (net %d, lets-go %d%s)  old %-5s (lets-go %d)%s",
			if ok then "ok  " else "FAIL",
			name,
			if r.New then "cut" else "none",
			r.Nets,
			r.Cancels,
			if r.Skip ~= "" then ", skipped: " .. r.Skip else "",
			if r.Old then "cut" else "none",
			r.OldCancels,
			if ok then "" else "\n     " .. r.Acts
		)
	)
	return r
end

print(string.format("lap %d's face at %s, on into it %s", C.Lap, tostring(centre.Position), tostring(F)))

-- 1. the plain rides: both rules take them through, by the pull
check("riding 180 studs/s, 60 fps", { at = straight(180) }, true, true)
check("riding 320 studs/s, 20 fps", {
	at = straight(320),
	frames = function()
		return 1 / 20
	end,
}, true, true)
check("riding 140 studs/s, 160 right of the middle", { at = straight(140, function(w)
	w.Side = 160
end) }, true, true)

-- 2. the gate shut through the whole window: the old rules let these through with nothing
check("a let-go just before (not again for 8 s)", {
	at = straight(220),
	setup = function(s, o, t)
		s.ReadyAt = t + 8
		o.ReadyAt = t + 8
	end,
}, true, false)
check("the sub's 'aloft' left on", { at = straight(220, function(w)
	w.Aloft = true
end) }, true, false)

-- 3. a frame jumping the old window (Close 60 to 30 past) with no speed read toward it (the hop's own velocity was 0)
check("hop, no velocity read, a 0.5 s frame over the face", {
	at = function(t)
		local d = 1400 - 250 * t
		return { D = d, Toward = 0, Mode = if d < -100 then "Riding" else "Jumping" }
	end,
	frames = function(t)
		local d = 1400 - 250 * t
		return if d < 75 and d > 60 then 0.5 else 1 / 60
	end,
}, true, false)

-- 4. turned away by a hop back and then on again, twice, near the portal (a fast fish)
check("two short hops back on the way in, 330 studs/s", {
	at = function(t)
		local d0 = 1400 - 330 * t
		local back = (d0 < 650 and d0 > 610) or (d0 < 330 and d0 > 290)
		return { D = d0, Toward = if back then -60 else 330, Mode = if back then "Jumping" else "Riding" }
	end,
}, true)

-- 5. a long hop past the face: the hold waits for it to land (old: let go after 1.5 s, orange then nothing)
check("in a hop 5 s across the face (a late grab)", {
	at = function(t)
		local d = 1400 - 200 * t
		local hop = d < 20 and d > 20 - 200 * 5
		return { D = d, Toward = 200, Mode = if hop then "Jumping" else "Riding" }
	end,
}, true, false)

-- 6. a big fish: we sit 90 studs ahead of its middle; the cut carries the fish
check("a big fish, the rider 90 ahead of its root", { at = straight(200, function(w)
	w.Ahead = 90
end) }, true, true)

-- 7. never: these must not take anyone through
check("a teleport from before the portal to 200 past it", {
	at = function(t)
		return { D = if t < 1 then 3000 else -200, Toward = 0 }
	end,
}, false)
check("riding back out through the face (past to before), the pull not ready", {
	at = function(t)
		return { D = -400 + 150 * t, Toward = -150 }
	end,
	setup = function(s, o, t)
		s.ReadyAt = t + 30
		o.ReadyAt = t + 30
	end,
	Time = 6,
}, false)
check("the second dive (x -12,000) crossing the face's plane", {
	at = function(t)
		local p = place(1400 - 200 * t, 0, -150)
		return { Pos = V.new(-12000, -24, p.Z), Vel = F * 200, Toward = 200 }
	end,
}, false)
check("crossing again within Again of our own cut", {
	at = straight(200, function(w, t)
		w.D = 500 - 200 * t
	end),
	setup = function(s, o, t)
		s.CutAt, s.ReadyAt = t, t + 6
		o.ReadyAt = t + 6
	end,
	Time = 5,
}, false)
check(
	"dying (drowning) through the face",
	{ at = straight(200, function(w)
		w.Mode = "Drowning"
		w.Dying = true
	end) },
	false
)
check("on the dock (a respawn) far before it", {
	at = function(t)
		return { Pos = V.new(3000, 5, -100), Toward = 0, Mode = "Dock" }
	end,
	Time = 3,
}, false)

print(if fails == 0 then "all good" else fails .. " failed")
if fails > 0 then
	error("gate_test: " .. fails .. " failed")
end
