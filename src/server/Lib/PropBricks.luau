--!strict
-- Which bricks of a prop one hit takes out, and putting them back (PropService; plain sums on the bricks, checked
-- offline by tools/props/set_break_test.luau).
--   A prop (Lane/Props) counts its solid bricks only: its dressing (crumbs, lips, shells) never collided and never
--   broke, and a brick that is out is not solid (so it can't be taken twice).
--   A set piece (Lane/Set, Shared/PropFolders.everyBrick; NULLROOM w4) counts every brick: its glow and smoke are most
--   of some (Midnight's lights: 2 solid of 49), and left hanging where the stone went they would look broken. One that
--   is out carries the tag (PropService.Tag), and that is what says so, not its CanCollide.
-- Putting a brick back gives it the CanCollide it had before it went out, so a glow brick never comes back solid.
local PropBricks = {}

-- Whether a brick of a prop can still be taken out by a hit (`every`: a set piece's; `isOut`: it carries the tag)
function PropBricks.standing(part: BasePart, every: boolean, isOut: (BasePart) -> boolean): boolean
	if every then
		return not isOut(part)
	end
	return part.CanCollide
end

-- The bricks of one prop a hit at `at` takes out: those it touched (`touched`) and those of it above the lowest brick
-- touched (`lowest`, a height) and no further across than `topple`, standing ones only, at most `room` of them
function PropBricks.pick(
	bricks: { Instance },
	touched: { [Instance]: boolean },
	lowest: number,
	at: Vector3,
	topple: number,
	room: number,
	every: boolean,
	isOut: (BasePart) -> boolean
): { BasePart }
	local out: { BasePart } = {}
	for _, part in bricks do
		if #out >= room then
			break
		end
		if part:IsA("BasePart") and PropBricks.standing(part, every, isOut) then
			local off = part.Position - at
			local above = part.Position.Y > lowest and Vector3.new(off.X, 0, off.Z).Magnitude <= topple
			if touched[part] or above then
				table.insert(out, part)
			end
		end
	end
	return out
end

-- A brick going out: not solid from now (so nothing collides with it and it isn't found again). Returns what it was.
function PropBricks.takeOut(part: BasePart): boolean
	local was = part.CanCollide
	part.CanCollide = false
	return was
end

-- The bricks back, each as solid as it was before it went out (`was`; a brick not in it was solid: the old way)
function PropBricks.putBack(parts: { BasePart }, was: { [BasePart]: boolean })
	for _, part in parts do
		if part.Parent then
			local solid = was[part]
			part.CanCollide = if solid == nil then true else solid
		end
	end
end

return PropBricks
