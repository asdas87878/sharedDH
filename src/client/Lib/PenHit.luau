--!strict
-- The sums behind a click or a tap on one's own pen (UI.TankPanel; NULLROOM task pen, 2026-11-30: "improve the
-- TankPanel click and tap hit area on the player's own aquarium, including its visible front and sides"). Plain sums
-- of CFrames, sizes and rays, no services, so tools/pen/hit_test.luau runs them on the saved place with lune.
--   Which parts are the pen: the plot's parts that stand within FOOTPRINT studs of the water's sides (the fence, the
--   plate, the corner posts, the gate's sign), not the unseen Pad, not the fish, not the seahorse and its stand, and
--   not the two boards in front (UpgradeBoard, PlotBoard and their posts: they have buttons of their own, UI.UpgradeSign).
--   The box: those parts' bounds in the water's own axes (the white hover outline is drawn round it), grown by a little
--   for a mouse and a little more for a finger, so the fence's outer face and the plate's edge are inside it.
--   What is in front: a ray that meets something solid (a board, a neighbour's fence, the floor, a stall) before it
--   reaches the box is that thing's click, not the pen's; and a ray that passes through a neighbour's water first (its
--   glass and water let rays through, CanQuery off) is on the neighbour's pen. TankPanel asks the world (a raycast);
--   `blocks` here is the rule it applies to each hit.

local PenHit = {}

PenHit.FOOTPRINT = 6 -- studs past the water's sides that still count as the pen (its fence, plate and sign)
PenHit.MARGIN = 1.5 -- studs the box is grown by on every side for a mouse
PenHit.MARGIN_TOUCH = 3 -- and for a finger (a tap covers more of the screen than a pointer's tip)

-- Parts of the plot that are never the pen, whatever their place: the boards in front of it with their own buttons,
-- and the seahorse's marks
local NOT_PEN: { [string]: boolean } = {
	Pad = true,
	UpgradeBoard = true,
	UpgradePost = true,
	PlotBoard = true,
	PlotPost = true,
	TrainerSpot = true,
	OwnerMark = true,
}
PenHit.NOT_PEN = NOT_PEN

-- Models under the plot whose parts are never the pen (the fish in it, the seahorse, its stand)
local NOT_PEN_MODEL: { [string]: boolean } = { TankFish = true, TrainerRide = true }
PenHit.NOT_PEN_MODEL = NOT_PEN_MODEL

export type PartLike = { CFrame: CFrame, Size: Vector3, Name: string, Transparency: number }

local CORNERS = {
	Vector3.new(-1, -1, -1),
	Vector3.new(-1, -1, 1),
	Vector3.new(-1, 1, -1),
	Vector3.new(-1, 1, 1),
	Vector3.new(1, -1, -1),
	Vector3.new(1, -1, 1),
	Vector3.new(1, 1, -1),
	Vector3.new(1, 1, 1),
}

-- Whether a part of the plot (by name and place) is part of the pen; `inside` is whether it is under one of the
-- NOT_PEN_MODEL models (the caller knows the tree)
function PenHit.isPen(part: PartLike, water: PartLike, inside: boolean): boolean
	if inside or NOT_PEN[part.Name] or part.Transparency >= 0.98 then
		return false
	end
	local at = water.CFrame:PointToObjectSpace(part.CFrame.Position)
	local half = water.Size / 2
	return math.abs(at.X) <= half.X + PenHit.FOOTPRINT and math.abs(at.Z) <= half.Z + PenHit.FOOTPRINT
end

-- The pen's box in the water's axes: lowest and highest corner of the water and every pen part
function PenHit.bounds(water: PartLike, parts: { PartLike }): (Vector3, Vector3)
	local half = water.Size / 2
	local lo, hi = -half, half
	for _, p in parts do
		local cf = water.CFrame:ToObjectSpace(p.CFrame)
		local s = p.Size / 2
		for _, corner in CORNERS do
			local q = cf:PointToWorldSpace(corner * s)
			lo, hi = lo:Min(q), hi:Max(q)
		end
	end
	return lo, hi
end

-- Where a ray (origin, direction: world) first enters a box given in a frame's axes (lo, hi), as a share of the
-- direction (0 at the origin); nil when it misses it, or the box is all behind
function PenHit.enter(frame: CFrame, lo: Vector3, hi: Vector3, origin: Vector3, direction: Vector3): number?
	local o = frame:PointToObjectSpace(origin)
	local d = frame:VectorToObjectSpace(direction)
	local near, far = -math.huge, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local oa, da = (o :: any)[axis], (d :: any)[axis]
		local l, h = (lo :: any)[axis], (hi :: any)[axis]
		if math.abs(da) < 1e-9 then
			if oa < l or oa > h then
				return nil
			end
		else
			local a, b = (l - oa) / da, (h - oa) / da
			near = math.max(near, math.min(a, b))
			far = math.min(far, math.max(a, b))
		end
	end
	if near > far or far < 0 then
		return nil
	end
	return math.max(near, 0)
end

-- A part the ray met before the pen: does it hold the click? Only something solid and seen (a board, a fence, the
-- floor, a wall); a fish, a ripple, a sign's text or a glow lets it through, so the pen stays easy to hit
function PenHit.blocks(part: { CanCollide: boolean, Transparency: number }): boolean
	return part.CanCollide and part.Transparency < 0.98
end

return PenHit
