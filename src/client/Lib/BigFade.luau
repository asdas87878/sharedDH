--!strict
-- The sums of seeing through big fish (Config.BigFade; BigFadeController does the rest): is a part of a fish in the
-- way of the camera? Plain sums on a part's box (its CFrame and Size), nothing read from the game, so
-- tools/bigfade/sums_test.luau runs them with lune on the real exports' boxes.
-- (Fish parts are CanQuery false (Lib FishModel on the server), so no ray or shapecast can find them: hence the boxes.)

local BigFade = {}

export type Numbers = {
	Inset: number, -- the box is taken this many studs smaller each side (a mesh's box is a little bigger than it looks)
	Near: number, -- a camera this near the box (or in it) is in the way
	Short: number, -- the line from the camera ends this many studs short of the rider's head
}

-- The part a piece belongs to: "Body_Glow" and "Body_Clear2" are Body's (the same names FishModel welds them by)
function BigFade.ownerOf(name: string): string
	return (string.gsub((string.gsub(name, "_Glow$", "")), "_Clear%d*$", ""))
end

-- Does the line from a to b (world) pass through the box (centre cf, half sizes half)? The slab test, in its own space
function BigFade.lineHitsBox(cf: CFrame, half: Vector3, a: Vector3, b: Vector3): boolean
	if half.X <= 0 or half.Y <= 0 or half.Z <= 0 then
		return false
	end
	local p = cf:PointToObjectSpace(a)
	local q = cf:PointToObjectSpace(b)
	local d = q - p
	local lo, hi = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local s = (p :: any)[axis] :: number
		local v = (d :: any)[axis] :: number
		local h = (half :: any)[axis] :: number
		if math.abs(v) < 1e-9 then
			if s < -h or s > h then
				return false
			end
		else
			local t1, t2 = (-h - s) / v, (h - s) / v
			if t1 > t2 then
				t1, t2 = t2, t1
			end
			lo = math.max(lo, t1)
			hi = math.min(hi, t2)
			if lo > hi then
				return false
			end
		end
	end
	return true
end

-- How far the point is from the box (0 inside it)
function BigFade.gapToBox(cf: CFrame, half: Vector3, at: Vector3): number
	local o = cf:PointToObjectSpace(at)
	local dx = math.max(math.abs(o.X) - half.X, 0)
	local dy = math.max(math.abs(o.Y) - half.Y, 0)
	local dz = math.max(math.abs(o.Z) - half.Z, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Is the part (cf, size) in the way of the view: the camera in it or near it, or it across the line from the camera to
-- the rider's head (stopped n.Short before the head). A part whose box holds the head (the one we sit on, a head whose
-- horns reach back past the seat) is in the way only by the camera: the line always starts inside it, and the box
-- cannot say what of it is between
function BigFade.blocks(cf: CFrame, size: Vector3, camera: Vector3, head: Vector3, n: Numbers): boolean
	local half = size / 2 - Vector3.one * n.Inset
	if half.X <= 0 or half.Y <= 0 or half.Z <= 0 then
		return false
	end
	if BigFade.gapToBox(cf, half, camera) <= n.Near then
		return true
	end
	if BigFade.gapToBox(cf, half, head) <= 0 then
		return false
	end
	local way = head - camera
	local span = way.Magnitude
	if span <= n.Short then
		return false
	end
	return BigFade.lineHitsBox(cf, half, camera, camera + way * ((span - n.Short) / span))
end

-- One step of a fade toward want (0 to 1) over dt: quickly in (inTime), gently back (outTime), seconds to close ~63%;
-- never jumps, whatever the frame rate
function BigFade.ease(now: number, want: number, dt: number, inTime: number, outTime: number): number
	local time = if want > now then inTime else outTime
	if time <= 0 then
		return want
	end
	return now + (want - now) * (1 - math.exp(-dt / time))
end

return BigFade
