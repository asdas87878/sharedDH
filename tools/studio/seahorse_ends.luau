--!nocheck
-- The two end pens' seahorses to their pen's far side, in a loaded place, in Edit (Hugo, 2026-12-07: at the ends of the
-- pen row the seahorse stood in front of the leaderboards, Plot6, and the SUBMARINE stand, Plot8). The kit does the
-- same since then (tools/map/hub_kit.py `pen_side`), so a later hub load agrees; this moves only what changed, in only
-- these two plots, and leaves everything else in the place as it is (a whole hub load would rebuild every station).
--   node tools/studio/run_luau.js <studio_id> tools/studio/seahorse_ends.luau CHECK=true    (only says what it would do)
--   node tools/studio/run_luau.js <studio_id> tools/studio/seahorse_ends.luau               (moves them; then Ctrl+S)
-- What moves, straight along the plot's front (world z), nothing turned (the numbers are art/map/greybox/hub.json's,
-- before and after): the seahorse's marks TrainerSpot and the TrainerRide model (with its Toy) 40 studs toward the
-- pen behind; the seahorse's upgrade sign (UpgradePost, UpgradeBoard) and the plot's own sign (PlotPost, PlotBoard)
-- trade places, 22.8 studs each. The Edit picture of the seahorse (trainer_edit.luau's TrainerStand) goes with the
-- marks; run trainer_edit.luau after anyway. Everything the game makes at Play (the seahorse, its TRAIN name, the
-- lesson's bar and arrow, the click areas) is placed from these parts, so it follows.
-- Safe to run again: a part already where the kit has it now is left. A part that is in neither place (moved by hand)
-- stops it before anything is moved, and is named.
local CHECK = false
if game:GetService("RunService"):IsRunning() then
	return "SEAHORSE_ENDS stop Play first"
end
local root = workspace:FindFirstChild("ClaudeBlockout")
local dock = root and root:FindFirstChild("Dock")
local plots = dock and dock:FindFirstChild("Plots")
if not plots then
	return "SEAHORSE_ENDS no ClaudeBlockout.Dock.Plots in this place"
end

-- name, the x of its middle (it stays), its z before, its z after
local MOVES = {
	{ "TrainerSpot", 78.0, -50.5, -90.5 },
	{ "TrainerRide", 78.0, -50.5, -90.5 },
	{ "UpgradePost", 83.7, -59.1, -81.9 },
	{ "UpgradeBoard", 83.0, -59.1, -81.9 },
	{ "PlotPost", 83.7, -81.9, -59.1 },
	{ "PlotBoard", 83.0, -81.9, -59.1 },
}
-- the hub loader puts hub.json's parts this far along x (tools/map/hub_luau.py ORIGIN: the dock is at x 3000 in the
-- place; hub.json and this table are about x 0)
local ORIGIN_X = 3000
local PLOTS = { Plot6 = -1, Plot8 = 1 } -- the sign of x: Plot6 on the left (-x), Plot8 on the right
local NEAR = 0.05

local function middle(thing: Instance): Vector3?
	if thing:IsA("Model") then
		local p = thing.PrimaryPart
		return p and p.CFrame.Position
	elseif thing:IsA("BasePart") then
		return thing.CFrame.Position
	end
	return nil
end

local said, todo, done, bad = {}, {}, 0, 0
for plotName, sx in PLOTS do
	local plot = plots:FindFirstChild(plotName)
	if not plot then
		table.insert(said, plotName .. ": MISSING")
		bad += 1
		continue
	end
	for _, m in MOVES do
		local name, x, before, after = m[1], ORIGIN_X + m[2] * sx, m[3], m[4]
		local thing = plot:FindFirstChild(name)
		local at = thing and middle(thing)
		if not at then
			table.insert(said, plotName .. "." .. name .. ": MISSING")
			bad += 1
		elseif math.abs(at.X - x) < NEAR and math.abs(at.Z - after) < NEAR then
			done += 1
		elseif math.abs(at.X - x) < NEAR and math.abs(at.Z - before) < NEAR then
			table.insert(
				todo,
				{
					plot = plot,
					thing = thing,
					shift = Vector3.new(0, 0, after - before),
					name = plotName .. "." .. name,
				}
			)
		else
			table.insert(
				said,
				string.format(
					"%s.%s: at %.2f, %.2f, neither the old place nor the new (moved by hand?)",
					plotName,
					name,
					at.X,
					at.Z
				)
			)
			bad += 1
		end
	end
end
if bad > 0 then
	return "SEAHORSE_ENDS refused, nothing moved: " .. table.concat(said, "; ")
end
if #todo == 0 then
	return string.format("SEAHORSE_ENDS already done: all %d parts stand where the kit has them", done)
end
local names = {}
for _, t in todo do
	table.insert(names, t.name)
end
if CHECK then
	return string.format(
		"SEAHORSE_ENDS check: would move %d (%s); %d already right",
		#todo,
		table.concat(names, ", "),
		done
	)
end
local previews = 0
for _, t in todo do
	if t.thing:IsA("Model") then
		t.thing:PivotTo(t.thing:GetPivot() + t.shift)
	else
		t.thing.CFrame = t.thing.CFrame + t.shift
	end
	if t.thing.Name == "TrainerSpot" then
		-- (the Edit picture of the seahorse stands on the spot: it goes with it)
		for _, child in t.plot:GetChildren() do
			if child.Name == "TrainerStand" and child:GetAttribute("EditPreview") == true and child:IsA("Model") then
				child:PivotTo(child:GetPivot() + t.shift)
				previews += 1
			end
		end
	end
end
return string.format(
	"SEAHORSE_ENDS moved %d (%s), %d Edit pictures with them; %d already right. Save the place (Ctrl+S)",
	#todo,
	table.concat(names, ", "),
	previews,
	done
)
