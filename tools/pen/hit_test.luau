--!nocheck
-- The pen's click and tap box (task pen, 2026-11-30; src/client/Lib/PenHit.luau, UI.TankPanel's overTank), checked on
-- a saved place without Studio:
--   lune run tools/pen/hit_test.luau <place.rbxl> [PlotN]
-- (on Hugo's PC: ~/.rokit/tool-storage/lune-org/lune/0.11.1/lune; through `heavy`, a place is big)
-- Rays from a camera in front of the pen (where a player stands to open it) and from one beside it, aimed at named
-- points in the water's axes: the fence's outer face, the plate's edge, the corner posts, the gate's sign, the boards
-- in front, the floor, the neighbour's pen. Each is tested the old way (the water grown by 4, 10, 4: the box before
-- this task) and the new way (PenHit's box of the pen's parts, a mouse's and a finger's margin, the neighbour's water
-- in front, and the game's raycast copied here as a box test against every solid, queryable part of the place near
-- the pen). Prints a table and fails on any row whose new answer is not the expected one.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local root = process.args[3] or "."
local PenHit = luau.load(fs.readFile(root .. "/src/client/Lib/PenHit.luau"), {
	debugName = "PenHit",
	environment = { Vector3 = Vector3, CFrame = CFrame, math = math, table = table },
})()

local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local plots = game:GetService("Workspace").ClaudeBlockout.Dock.Plots
local plot = plots:FindFirstChild(process.args[2] or "Plot1")
local water = plot.TankWater

local function underSkipped(d)
	local at = d.Parent
	while at and at ~= plot do
		if PenHit.NOT_PEN_MODEL[at.Name] then
			return true
		end
		at = at.Parent
	end
	return false
end

local penParts, parts = {}, {}
for _, d in plot:GetDescendants() do
	if d:IsA("BasePart") and d ~= water and PenHit.isPen(d, water, underSkipped(d)) then
		table.insert(parts, d)
		penParts[d] = true
	end
end
local lo, hi = PenHit.bounds(water, parts)
print(string.format("%s: %d pen parts, box x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f (water half %s)", plot.Name, #parts,
	lo.X, hi.X, lo.Y, hi.Y, lo.Z, hi.Z, tostring(water.Size / 2)))
for _, d in plot:GetDescendants() do
	if d:IsA("BasePart") and (d.Name:match("Board") or d.Name:match("Post$")) and d.Name ~= "Post" and d.Name ~= "FencePost" then
		print("  ", d.Name, if penParts[d] then "IN the pen" else "not the pen")
	end
end

-- every solid thing the game's raycast could meet near the pen (CanQuery on: the raycast skips the rest)
local solids = {}
local centre = water.CFrame.Position
for _, d in game:GetService("Workspace"):GetDescendants() do
	if d:IsA("BasePart") and d.CanQuery and not penParts[d] and d ~= water then
		if (d.CFrame.Position - centre).Magnitude < 200 + d.Size.Magnitude / 2 then
			table.insert(solids, d)
		end
	end
end

-- the game's raycast, as a box test: the queryable parts along the ray within `look`, nearest first, skipping what
-- PenHit.blocks lets by (as TankPanel's blockedBefore does); the first that holds the click, or nil
local function blockedBefore(origin, direction, at, look)
	local met = {}
	for _, p in solids do
		local t = PenHit.enter(p.CFrame, -p.Size / 2, p.Size / 2, origin, direction)
		if t and t <= look then
			table.insert(met, { t = t, p = p })
		end
	end
	table.sort(met, function(a, b)
		return a.t < b.t
	end)
	for _, m in met do
		if PenHit.blocks(m.p, m.t, origin + direction * m.t, water.CFrame, lo, at) then
			return m.p
		end
	end
	return nil
end

local others = {}
for _, other in plots:GetChildren() do
	local w = if other ~= plot then other:FindFirstChild("TankWater") else nil
	if w then
		table.insert(others, w)
	end
end

-- TankPanel's overTank, with the raycast above
local function newWay(origin, direction, finger)
	local margin = if finger then PenHit.MARGIN_TOUCH else PenHit.MARGIN
	local at, look = PenHit.reach(water.CFrame, lo, hi, margin, origin, direction, others)
	if not at then
		return false, "misses (or a neighbour's)"
	end
	local by = if look < 0.05 then nil else blockedBefore(origin, direction, at, look)
	if by then
		return false, "behind " .. by.Name .. " (" .. by.Parent.Name .. ")"
	end
	return true, "pen"
end

local function oldWay(origin, direction)
	local half = (water.Size + Vector3.new(4, 10, 4)) / 2
	local at = PenHit.enter(water.CFrame, -half, half, origin, direction)
	return at ~= nil and at < 600
end

local w = function(x, y, z)
	return water.CFrame:PointToWorldSpace(Vector3.new(x, y, z))
end
-- cameras: behind a player standing 14 studs in front of the gate, one to the front left, and one to the front right
-- (the pens stand 4 studs apart side by side, so a side fence is seen from in front, at a slant)
local FRONT = w(0, 8, 62)
local FRONT_LEFT = w(-18, 6, 58)
local SIDE = w(28, 9, 58)
local cases = {
	-- name, camera, aim (water axes), expected (new way, mouse), expected (new way, finger)
	{ "front fence, outer face low", FRONT, Vector3.new(20, -6.5, 31.2), true, true },
	{ "front fence, behind the board", FRONT, Vector3.new(10, -4, 31.2), false, false },
	{ "front fence, top rail", FRONT, Vector3.new(-20, -2.6, 31.0), true, true },
	{ "front plate edge", FRONT, Vector3.new(5, -7.1, 30.95), true, true },
	{ "front corner post", FRONT_LEFT, Vector3.new(-23.7, -3, 31.1), true, true },
	{ "gate sign", FRONT, Vector3.new(0, 1, 30.4), true, true },
	{ "gate gap (floor of the pen)", FRONT, Vector3.new(0, -6.9, 28), true, true },
	{ "the water, middle", FRONT, Vector3.new(0, 0, 0), true, true },
	{ "side fence, outer face", SIDE, Vector3.new(23.8, -4, 15), true, true },
	{ "side plate edge", SIDE, Vector3.new(23.45, -7.1, 12), true, true },
	{ "side fence, back end", SIDE, Vector3.new(23.6, -3, -28), true, true },
	{ "1 stud past the side fence", SIDE, Vector3.new(24.9, -3, 15), true, true },
	{ "2.5 past the side fence (finger)", SIDE, Vector3.new(26.1, -3, 15), false, true },
	{ "floor 1 stud short of the fence", FRONT, Vector3.new(-20, -8, 32.3), true, true },
	{ "upgrade board face", FRONT, Vector3.new(11.4, -2.4, 34.25), false, false },
	{ "plot board face", FRONT, Vector3.new(-11.4, -2.4, 34.25), false, false },
	{ "upgrade board post", FRONT, Vector3.new(11.4, -6.5, 33.85), false, false },
	{ "floor 6 studs in front", FRONT, Vector3.new(0, -8, 37), false, false },
	{ "neighbour's pen (+x), its water", FRONT, Vector3.new(48, -3, 10), false, false },
	{ "neighbour's fence (+x side)", SIDE, Vector3.new(27.5, -4, 0), false, false },
	{ "neighbour's pen (-x), its water", FRONT_LEFT, Vector3.new(-50, -3, 10), false, false },
}

local bad = 0
print(string.format("%-34s %-6s %-6s %-6s  %s", "aim", "old", "mouse", "finger", "why (mouse)"))
for _, c in cases do
	local origin = c[2]
	local direction = (w(c[3].X, c[3].Y, c[3].Z) - origin).Unit
	local old = oldWay(origin, direction)
	local mouse, why = newWay(origin, direction, false)
	local finger = newWay(origin, direction, true)
	local ok = mouse == c[4] and finger == c[5]
	if not ok then
		bad += 1
	end
	print(string.format("%-34s %-6s %-6s %-6s  %s%s", c[1], tostring(old), tostring(mouse), tostring(finger), why,
		if ok then "" else "   <-- EXPECTED " .. tostring(c[4]) .. "/" .. tostring(c[5])))
end
print(if bad == 0 then "ALL " .. #cases .. " AS EXPECTED" else bad .. " NOT AS EXPECTED")
process.exit(if bad == 0 then 0 else 1)
