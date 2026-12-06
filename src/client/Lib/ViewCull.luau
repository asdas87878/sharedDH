--!strict
-- Whether a ball can be seen by the camera: tested against the four sides of the view and the plane of the camera
-- itself, the sides widened by a margin. Cheap enough for every fish every frame, and no table is made in a frame:
-- ViewCull.take fills one view that ViewCull.sees then reads. (Config.Perf; first used by TankRideController)
local ViewCull = {}

export type View = {
	cf: CFrame,
	ch: number, -- cos and sin of half the view's width, margin in
	sh: number,
	cv: number, -- and of half its height
	sv: number,
}

local LIMIT = math.rad(89.5)

function ViewCull.new(): View
	return { cf = CFrame.identity, ch = 0, sh = 1, cv = 0, sv = 1 }
end

-- The camera's view now, its sides moved out by `margin` degrees
function ViewCull.take(view: View, camera: Camera, margin: number)
	local size = camera.ViewportSize
	local v = math.rad(camera.FieldOfView / 2)
	local h = math.atan(math.tan(v) * size.X / math.max(size.Y, 1))
	local m = math.rad(margin)
	h = math.min(h + m, LIMIT)
	v = math.min(v + m, LIMIT)
	view.cf = camera.CFrame
	view.ch, view.sh = math.cos(h), math.sin(h)
	view.cv, view.sv = math.cos(v), math.sin(v)
end

-- Whether any of the ball (centre, radius) is inside the view
function ViewCull.sees(view: View, centre: Vector3, radius: number): boolean
	local p = view.cf:PointToObjectSpace(centre)
	if p.Z > radius then
		return false -- wholly behind the camera
	end
	local x, y, z = p.X, p.Y, p.Z
	if x * view.ch + z * view.sh > radius or -x * view.ch + z * view.sh > radius then
		return false
	end
	if y * view.cv + z * view.sv > radius or -y * view.cv + z * view.sv > radius then
		return false
	end
	return true
end

return ViewCull
