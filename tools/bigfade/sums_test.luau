-- The sums of seeing through big fish (src/client/Lib/BigFade.luau, Config.BigFade), on the real exports' boxes
-- (tools/bigfade/boxes.luau, written by boxes.py), with the ride camera where RideController puts it.
--   ~/.rokit/tool-storage/lune-org/lune/0.11.1/lune run tools/bigfade/sums_test.luau
-- Prints which parts are in the way for each fish, size and camera, and fails on what must hold.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local here = "tools/bigfade/"

local function load(path: string, name: string): any
	local env = { CFrame = CFrame, Vector3 = Vector3, math = math, string = string, table = table }
	return luau.load(fs.readFile(path), { debugName = name, environment = env })()
end

local BigFade = load("src/client/Lib/BigFade.luau", "BigFade")
local Boxes = load(here .. "boxes.luau", "boxes")

-- Config.BigFade's numbers, read out of the file so the test follows it
local config = fs.readFile("src/shared/Config.luau")
local block = string.match(config, "Config%.BigFade = (%b{})") :: string
assert(block, "Config.BigFade not found")
local function num(key: string): number
	local v = string.match(block, "\n%s*" .. key .. " = ([%d%.]+)")
	assert(v, "Config.BigFade." .. key .. " not found")
	return tonumber(v) :: number
end
local n = { Inset = num("Inset"), Near = num("Near"), Short = num("Short") }
local minLength = num("MinLength")

-- the camera (Config.Camera and RideController: focus over the rider, the arm back along the view and lifted)
local CAMERA = { Height = 5, FocusHeight = 0.5, ArmHeight = 0.3, SeatHeight = 1.4, HeadUp = 1.5 }
local SIZE_LIMIT = { Length = 200, Width = 96 } -- Config.SizeLimit
local BASE = { BlueWhale = 2.2, Clownfish = 1.05 } -- Config.BaseScale (the second dive's kinds are 1)

local failures = 0
local function check(ok: boolean, what: string)
	if not ok then
		failures += 1
		print("  FAIL: " .. what)
	end
end

-- unit sums
check(BigFade.ownerOf("Body_Glow") == "Body", "ownerOf Body_Glow")
check(BigFade.ownerOf("Body_Clear12") == "Body", "ownerOf Body_Clear12")
check(BigFade.ownerOf("T7") == "T7", "ownerOf T7")
local unit = CFrame.new(0, 0, 0)
check(BigFade.lineHitsBox(unit, Vector3.one, Vector3.new(-5, 0, 0), Vector3.new(5, 0, 0)), "line through")
check(not BigFade.lineHitsBox(unit, Vector3.one, Vector3.new(-5, 2, 0), Vector3.new(5, 2, 0)), "line over")
check(not BigFade.lineHitsBox(unit, Vector3.one, Vector3.new(-5, 0, 0), Vector3.new(-2, 0, 0)), "line stops short")
check(BigFade.lineHitsBox(unit, Vector3.one, Vector3.new(0.5, 0, 0), Vector3.new(0.6, 0, 0)), "line inside")
check(
	BigFade.lineHitsBox(
		CFrame.Angles(0, math.rad(45), 0),
		Vector3.new(3, 1, 0.2),
		Vector3.new(-5, 0, 5),
		Vector3.new(5, 0, -5)
	),
	"turned box"
)
check(math.abs(BigFade.gapToBox(unit, Vector3.one, Vector3.new(4, 0, 0)) - 3) < 1e-6, "gap")
local v, t = 0, 0
while v < 0.65 * 0.95 do
	v = BigFade.ease(v, 0.65, 1 / 60, 0.12, 0.3)
	t += 1 / 60
end
check(t > 0.2 and t < 0.6, `ease in takes {t} s to 95%`)
local v30 = 0
for _ = 1, 30 do
	v30 = BigFade.ease(v30, 0.65, 1 / 30, 0.12, 0.3)
end
local v60 = 0
for _ = 1, 60 do
	v60 = BigFade.ease(v60, 0.65, 1 / 60, 0.12, 0.3)
end
check(math.abs(v30 - v60) < 1e-6, "ease is the same at 30 and 60 fps")

-- a fish of a size, swimming at the origin facing -Z (its parts as the game builds them: the mesh's box, scaled)
local function scaleOf(name: string, size: string): (number, number)
	local fish = Boxes[name]
	local base = BASE[name] or 1
	local len, wide = fish.Size[3] * base, fish.Size[1] * base
	local s = ({ Normal = 1, Big = 1.35, Giant = 1.8, Huge = 2.3, Colossal = 3 })[size]
	if s > 1 then
		s = math.max(1, math.min(s, SIZE_LIMIT.Length / len, SIZE_LIMIT.Width / wide))
	end
	return base * s, len * s
end

local function fadedParts(
	name: string,
	size: string,
	pitchDeg: number,
	distance: number,
	rider: boolean
): ({ string }, number)
	local fish = Boxes[name]
	local k, length = scaleOf(name, size)
	local seat = Vector3.new(fish.Seat[1], fish.Seat[2], fish.Seat[3]) * k
	local root = seat + Vector3.new(0, CAMERA.SeatHeight, 0)
	local head = root + Vector3.new(0, CAMERA.HeadUp, 0)
	local focus = root + Vector3.new(0, CAMERA.Height * CAMERA.FocusHeight, 0)
	local look = CFrame.fromOrientation(math.rad(pitchDeg), 0, 0).LookVector
	local camera = focus - look * distance + Vector3.new(0, CAMERA.Height * CAMERA.ArmHeight, 0)
	if not rider then
		-- someone riding beside it: the fish 30 studs to our right, we level with its seat
		head = seat + Vector3.new(-30 - fish.Size[1] * k / 2, 0, 0)
		camera = head + Vector3.new(0, 4, 17)
	end
	local out: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, p in fish.Parts do
		local owner = BigFade.ownerOf(p[1])
		local cf = CFrame.new(Vector3.new(p[2], p[3], p[4]) * k)
		local s = Vector3.new(p[5], p[6], p[7]) * k
		if not seen[owner] and BigFade.blocks(cf, s, camera, head, n) then
			seen[owner] = true
			table.insert(out, owner)
		end
	end
	return out, length
end

local function has(list: { string }, name: string): boolean
	return table.find(list, name) ~= nil
end

print(`Config.BigFade: Inset {n.Inset}, Near {n.Near}, Short {n.Short}, MinLength {minLength}`)
local results: { [string]: { string } } = {}
for _, name in
	{
		"Ruinback",
		"Deepwhale",
		"RuneWhale",
		"Veilwyrm",
		"GutLamprey",
		"GreatSwallower",
		"ErrorAngler",
		"BlueWhale",
		"Clownfish",
	}
do
	for _, size in { "Normal", "Huge", "Colossal" } do
		for _, view in
			{ { -12, 17, "rest" }, { 10, 17, "looking up" }, { -35, 17, "looking down" }, { -12, 30, "zoomed out" } }
		do
			local parts, length = fadedParts(name, size, view[1], view[2], true)
			local gated = length < minLength
			local key = `{name} {size} {view[3]}`
			results[key] = if gated then {} else parts
			print(
				string.format(
					"%-30s %5.0f studs  %s",
					key,
					length,
					if gated
						then "(under MinLength: never faded)"
						else (if #parts > 0 then table.concat(parts, " ") else "-")
				)
			)
		end
	end
end

-- what must hold
for _, size in { "Normal", "Huge", "Colossal" } do
	local r = results[`Ruinback {size} rest`]
	check(has(r, "Body"), `Ruinback {size}: its Body (the city) fades at the rest view`)
	check(not has(r, "Head") and not has(r, "Jaw"), `Ruinback {size}: the head ahead of us stays`)
	-- (the Blue Whale's S3 carries a tall coral tree just behind the seat, art/creatures/BlueWhale/voxel.py: in the way, so
	-- it fades; the hull we sit on, S1, and the head never do)
	local w = results[`BlueWhale {size} rest`]
	check(
		has(w, "S3") and not has(w, "S1") and not has(w, "Head"),
		`BlueWhale {size}: only the coral tree behind us fades`
	)
	check(#results[`Clownfish {size} rest`] == 0, `Clownfish {size}: never`)
end
-- someone else's (or a wild) Colossal Ruinback beside us, not between: nothing of it fades
local beside = fadedParts("Ruinback", "Colossal", -12, 17, false)
check(
	#beside == 0,
	"a Colossal Ruinback beside us, not in the way: nothing fades (" .. table.concat(beside, " ") .. ")"
)

if failures > 0 then
	print(`{failures} FAILED`)
	process.exit(1)
end
print("all passed")
