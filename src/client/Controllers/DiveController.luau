--!strict
-- The leap off the dock (2026-11-23, the user: "make a sick dive animation for when the player jumps into the water
-- initially from the dive stand. We need nice camera angles, a splash and stuff. leave sound fx for now. We will need
-- to make sure it looks good and natural and dynamic"). Config.Dive.Leap, off (0) until it is played.
-- There is no stand: running off the flat lip of the start strip, under the DIVE IN arch, is the dive. A crouch at
-- the edge, a high arc out over the water, turning from upright to face down just after the top and head first at
-- the water, a splash, on under the surface along the same line, and the dive's hop (JumpController) takes over from
-- there as it always has. Our own machine moves our own body, as it does in a hop; the server is told nothing new (it
-- sees us go under and does what it always does). Every machine sees the arc, poses anyone leaping by the tilt of
-- their body (AnimController asks `poseOf`) and splashes anyone who goes in fast (Lib/Splash).
-- All we see of our own dive is worked out from the dive's time alone and what was frozen as it began (where, which
-- way, the camera's side): the body, its tilt, the pose, the camera and the splash. So any moment can be held and
-- looked at (the test hooks at the end).
-- In this file, in order:
--   looking for the water: rays down, under us, ahead of us and along the arc;
--   the plan: one dive, frozen as it begins, and where the body is and how it is tilted at any time in it;
--   the pose's phase: ours from the plan, anyone else's from the tilt of their body;
--   the fish's own motion in the leap on it: its swim, its fins and its back (AnimController.LandHook);
--   the camera's moves: its keys and the curve through them, the chase under the water, the hand-over;
--   the splash watcher: anyone crossing the surface fast, on every machine;
--   beginning a dive, and letting it go (the body, the pose and the camera each let go on their own);
--   the steps: the body's (just after the hop's, before the riding step) and the camera's (after the riding camera);
--   test hooks (tools/studio/dive_leap_check.py);
--   Init / Start.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Creatures = require(ReplicatedStorage.Shared.Creatures)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Net = require(ReplicatedStorage.Shared.Net)
local RideStyles = require(ReplicatedStorage.Shared.RideStyles)
local Feel = require(script.Parent.Parent.Lib.Feel)
local Fx = require(script.Parent.Parent.Lib.Fx)
local RiderGate = require(script.Parent.Parent.Lib.RiderGate)
local Shake = require(script.Parent.Parent.Lib.Shake)
local Splash = require(script.Parent.Parent.Lib.Splash)
local State = require(script.Parent.Parent.Lib.State)
local AnimController = require(script.Parent.AnimController)
local RideController = require(script.Parent.RideController)

local DiveController = {}

-- The submarine's air hop (Config.Sub.AirHop) is told of a leap on the ride fish as it begins (Shared/SubAir's Leap), and
-- says whose crossing of the surface is not this one's to splash for. SubController fills them
DiveController.Began = nil :: ((leap: { [string]: any }) -> ())?
DiveController.Quiet = nil :: ((player: Player) -> boolean)?

local UP = Vector3.yAxis
local FLAT = Vector3.new(1, 0, 1)
local isStudio = RunService:IsStudio()
local camera = workspace.CurrentCamera
local smooth = Ease.smoothstep
local lerp = Ease.lerp

----------------------------------------------------------------------------------------------------------------------
-- Looking for the water

-- Rays for the ground and walls: only what we could stand on or hit (CanCollide), never the water, never a character
-- (anyone's) or the camera's own effects
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
rayParams.IgnoreWater = true
local filteredAt = -math.huge
local function rays(): RaycastParams
	local now = os.clock()
	if now - filteredAt > 0.5 then
		filteredAt = now
		local skip: { Instance } = { camera }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(skip, player.Character)
			end
		end
		rayParams.FilterDescendantsInstances = skip
	end
	return rayParams
end
-- the ground under our own feet: only our own character left out (another player we stand on is ground)
local ownParams = RaycastParams.new()
ownParams.FilterType = Enum.RaycastFilterType.Exclude
ownParams.RespectCanCollide = true
ownParams.IgnoreWater = true
local ownFor: Instance? = nil -- the character the filter was last set for (set again only when it changes)
local function ownRays(): RaycastParams
	local character = State.Player.Character
	if character ~= ownFor then
		ownFor = character
		local skip: { Instance } = { camera }
		if character then
			table.insert(skip, character)
		end
		ownParams.FilterDescendantsInstances = skip
	end
	return ownParams
end

-- the camera's: as the riding camera's (the lane's props are left out: fish break them and swim through)
local cameraParams = RaycastParams.new()
cameraParams.FilterType = Enum.RaycastFilterType.Exclude
cameraParams.RespectCanCollide = true
cameraParams.IgnoreWater = true

local function surfaceY(): number
	return Config.Depth.SurfaceY
end

-- The top of what we could stand on under `from`, down to the water (nil: open water under it). `own`: under our own
-- feet (other characters count as ground there)
local function groundUnder(from: Vector3, own: boolean?): number?
	local drop = from.Y - surfaceY()
	if drop <= 0 then
		return nil
	end
	local hit = workspace:Raycast(from, Vector3.new(0, -(drop + 0.05), 0), if own then ownRays() else rays())
	return if hit then hit.Position.Y else nil
end

-- The dock's spawn (RideService sets it): where it stands and the way into the water
local function dockFrame(): CFrame?
	local dock = Net.Folder:GetAttribute("Dock")
	return if typeof(dock) == "CFrame" then dock else nil
end

local function yawOf(look: Vector3): number
	return math.atan2(-look.X, -look.Z)
end

----------------------------------------------------------------------------------------------------------------------
-- The plan: one dive, frozen as it begins

type Key = { t: number, at: Vector3, slope: Vector3 }

type Plan = {
	start: Vector3, -- the root as it began
	ground: number, -- the floor's top under it
	heading: Vector3, -- the way out, flat, length 1
	right: Vector3,
	yaw: number, -- the heading as a yaw
	fromYaw: number, -- the way the character faced as it began
	side: number, -- the camera's side: 1 right of the heading, -1 left
	crouch: number, -- seconds of crouch (0: begun over the water already)
	takeoff: Vector3, -- where the arc begins
	far: number, -- the arc: out this far, and up a * u - c * u * u at u of the way (y at u = 1 is the surface)
	a: number,
	c: number,
	air: number, -- seconds in the air
	top: number, -- u at the arc's top
	surface: number,
	entry: Vector3,
	entryVelocity: Vector3,
	entryTilt: number,
	line: Vector3, -- on under the water along this, length 1,
	sinkLength: number, -- this far,
	sink: number, -- over this long,
	sinkPower: number, -- easing out as 1 - (1 - s) ^ this (it leaves the surface at the speed it came in)
	lean: number,
	flip: boolean,
	camFrom: CFrame, -- the view as it began
	camFov: number,
	waterLine: number, -- the riding camera's line under the surface (RideController.waterLine)
	keys: { Key },
	tEntry: number,
	tTop: number,
	tFollow: number,
	-- on the ride fish (Config.Dive.LeapMounted): the fish's own dive. For a diver: false, 1, 1, 0.9, 0.6, 0
	mounted: boolean,
	scale: number, -- the fish's length over LeapMountedSize, held to LeapMountedLeast..Most
	camScale: number, -- the camera's distances times this
	dip: number, -- the crouch sinks this far, studs
	centreUp: number, -- the camera looks at the root plus this, up
	centreBack: number, -- and this far back along the way out (a long fish's middle: its rider may sit far forward)
	level: number, -- under the water the fish levels to this tilt, degrees
	endYaw: number, -- and turns to this (the way the water fish it is swapped for faces: straight out)
	edge: number, -- how far ahead of the takeoff the floor ends, studs
	tail: number, -- how far the fish reaches behind the root, and ahead of it, and under it
	nose: number,
	depth: number,
	wide: number, -- half its width
	over: number, -- and how far it (or the rider on it) reaches over the root
	mostDown: number, -- its nose never further down than this, degrees (a long fish's tail would swing up into the arch)
	tUnder: number, -- the root goes under Oxygen.WaterY here (the server's word that it is in the water): a diver, at the entry
	tNose: number?, -- a long fish's nose meets the water here, well before its middle does: a splash of its own
	noseAt: Vector3,
	lifts: { number }, -- the camera's rise over the fish's back (liftAt), every LIFT_STEP seconds
	clear: boolean, -- a big fish: before the water the camera is not pulled in to what is between (the gate's arch, for a moment)
	clearTo: number, -- until then, seconds (0: never)
	aloft: boolean, -- the camera cannot follow it under (the fish, the dock or the bed in the way): it stays over the water and hands over from there
	whyAloft: string?, -- what is in the way of following it under, first behind it and then beside it
	beside: number, -- under the water the camera follows this far to its side (a fish too big to see past from behind), studs
}

-- The ride fish under us, as the leap sees it: its box (and the rider's head over it) in the root's own space as it
-- stood, its length and how far its lowest point is under the root
type Fish = { rel: CFrame, size: Vector3, length: number, depth: number, nose: number, tail: number }

-- The arc at u (0 at the takeoff, 1 at the surface)
local function arcAt(p: Plan, u: number): Vector3
	return p.takeoff + p.heading * (p.far * u) + UP * (p.a * u - p.c * u * u)
end

-- The angle of the arc's line below level at u, degrees
local function pathAngle(p: Plan, u: number): number
	return math.deg(math.atan2(-(p.a - 2 * p.c * u), p.far))
end

-- Where the root is at dive time t
local function posAt(p: Plan, t: number): Vector3
	if t < p.crouch then
		-- the crouch: on a step or two to the edge, sinking into the knees and coming back up as the push begins
		local u = t / p.crouch
		local dip = if u < 0.7 then smooth(0, 0.7, u) else 1 - smooth(0.7, 1, u)
		return p.start:Lerp(p.takeoff, u) - UP * (p.dip * dip)
	elseif t < p.tEntry then
		return arcAt(p, (t - p.crouch) / p.air)
	end
	local s = math.clamp((t - p.tEntry) / math.max(p.sink, 0.01), 0, 1)
	return p.entry + p.line * (p.sinkLength * (1 - (1 - s) ^ p.sinkPower))
end

local function velocityAt(p: Plan, t: number): Vector3
	local h = 1 / 240
	return (posAt(p, t + h) - posAt(p, math.max(t - h, 0))) / (h + math.min(t, h))
end

-- The least a fish may be nosed down at air time u, degrees (minus: the most it may be nosed up): as much as keeps its
-- underside off the floor it is leaving, its tail while that is over the floor and its belly at the lip. Nil once its
-- tail is out past the lip
local function floorTilt(p: Plan, u: number): (number?, number)
	local at = arcAt(p, u)
	local past = p.far * u - p.edge -- (the root, out past the lip)
	if p.tail <= 0.5 or past >= p.tail then
		return nil, 0
	end
	-- (a little of it may go in: a belly is rounder than its box)
	local under = p.depth - (at.Y - p.ground) - (0.12 * p.depth + 0.3)
	local least = math.deg(math.asin(math.clamp(under / p.tail, -0.9, 0.9)))
	if past > 1 then
		least = math.max(least, math.deg(math.atan2(under, past)))
	end
	-- (let go over the last stretch of the tail, not at once)
	return least, smooth(0, 0.2, 1 - math.max(past, 0) / p.tail)
end

-- The fish's nose in the air at u: along the arc (up off the edge, over, down into the water), a moment behind it, from
-- level at the push; never down past what its tail has room for, nor up into the floor
local function fishTilt(p: Plan, u: number): number
	local lag = 0.05 * (1 - smooth(0.55, 1, u))
	local tilt = lerp(p.lean, math.min(pathAngle(p, u - lag), p.mostDown), smooth(0, 0.3, u))
	local least, hold = floorTilt(p, u)
	if least and least > tilt then
		tilt = lerp(tilt, least, hold)
	end
	return tilt
end

-- When it is level and facing straight out: as the server's word that it is under is on its way back
local function levelAt(p: Plan): number
	return math.max(p.tUnder + 0.1, p.tEntry + 0.3)
end

-- How far the body is tipped forward from upright at dive time t, degrees (90: face down; 180: head down)
local function tiltAt(p: Plan, t: number): number
	if t < p.crouch then
		if p.mounted then
			return fishTilt(p, 0) * smooth(0, p.crouch, t)
		end
		return p.lean * smooth(0, p.crouch, t)
	elseif p.mounted then
		if t < p.tEntry then
			return fishTilt(p, (t - p.crouch) / p.air)
		end
		-- (under the water it levels out: the water fish it is swapped for is level)
		return lerp(p.entryTilt, p.level, smooth(p.tEntry, levelAt(p), t))
	elseif t < p.tEntry then
		local u = (t - p.crouch) / p.air
		-- along the arc, a moment behind it (face down just after the top), and on it exactly at the water
		local lag = 0.07 * (1 - smooth(0.55, 1, u))
		local path = 90 + pathAngle(p, u - lag)
		local tilt = lerp(p.lean, path, smooth(0, 0.3, u))
		if p.flip then
			tilt += 360 * smooth(0.15, 0.8, u)
		end
		return tilt
	end
	return p.entryTilt
end

local function yawAt(p: Plan, t: number): number
	local turn = if p.crouch > 0 then smooth(0, p.crouch, t) else smooth(0, 0.12, t)
	local yaw = Ease.lerpAngle(p.fromYaw, p.yaw, turn)
	if p.mounted and t > p.tEntry then
		yaw = Ease.lerpAngle(yaw, p.endYaw, smooth(p.tEntry, levelAt(p), t))
	end
	return yaw
end

local function frameAt(p: Plan, t: number): CFrame
	return CFrame.new(posAt(p, t))
		* CFrame.fromOrientation(0, yawAt(p, t), 0)
		* CFrame.Angles(-math.rad(tiltAt(p, t)), 0, 0)
end

-- The tuck of a somersault at dive time t: 0 to 1
local function tuckAt(p: Plan, t: number): number
	if not p.flip or t < p.crouch or t >= p.tEntry then
		return 0
	end
	local u = (t - p.crouch) / p.air
	return smooth(0.12, 0.28, u) * (1 - smooth(0.62, 0.8, u))
end

-- The pose's phase at dive time t: 0 to 1 the crouch, 1 to 2 the air, 2 to 3 under the water
local function phaseAt(p: Plan, t: number): number
	if t < p.crouch then
		return t / p.crouch
	elseif t < p.tEntry then
		return 1 + (t - p.crouch) / p.air
	end
	return 2 + math.clamp((t - p.tEntry) / math.max(p.sink, 0.01), 0, 1)
end

-- A camera following beside a fish is this share of its way back (far back is at the gate, where the cove is narrow: it
-- opens out with the way the rider goes)
local BESIDE_BACK = 0.5

-- The camera under the water, following: straight back from the diver the way they went (not up their line, which
-- held it 4 to 6 studs off and put it through the surface inside the splash) and a little over, never above the riding
-- camera's line. `diver`: where the body is (the root)
local function chaseAt(p: Plan, diver: Vector3): Vector3
	local d = Config.Dive
	local back = d.LeapCamFollow * p.camScale + p.centreBack
	local lost = 0
	if p.mounted then
		-- (never back over the dock: the floor would be between. A big fish's goes up by what it loses there)
		local free = math.max(math.min(back, (diver - p.takeoff):Dot(p.heading) - p.edge - 4), 4)
		back, lost = free, back - free
		if p.beside ~= 0 then
			back *= BESIDE_BACK
		end
	end
	local at = diver - p.heading * back + UP * (d.LeapCamFollowUp * p.camScale)
	if p.aloft then
		local up = d.LeapCamOverHigh * p.camScale + 0.8 * lost
		return Vector3.new(at.X, p.surface + up, at.Z) + p.right * (p.side * 3 * p.camScale)
	end
	if p.beside ~= 0 then
		at += p.right * (p.side * p.beside)
	end
	return Vector3.new(at.X, math.min(at.Y, p.waterLine - 1), at.Z)
end

-- An offset of the film's, for a fish: to the side never further than Dive.LeapMountedSide (the gate's walls), what is
-- left of the distance gone back instead
local function offset(p: Plan, side: number, back: number): Vector3
	local k = p.camScale
	local x, z = side * k, back * k
	if p.mounted then
		local most = math.max(Config.Dive.LeapMountedSide, 0)
		if x > most then
			z = math.sqrt(x * x + z * z - most * most)
			x = most
		end
	end
	return p.right * (p.side * x) - p.heading * z
end

-- The camera's keys, each at a dive time: the view as it began; low beside the edge looking up; craned up and over
-- through the top; high behind where they go in; just over the water behind the splash; through the surface after
-- them (quickly: between the surface and the riding camera's line it is inside the water's lit layers, all white)
local function cameraKeys(p: Plan): { Key }
	local d = Config.Dive
	local k = p.camScale -- (1 for a diver; further back for a big fish)
	local keys: { Key } = {}
	local function add(t: number, at: Vector3)
		table.insert(keys, { t = t, at = at, slope = Vector3.zero })
	end
	add(0, p.camFrom.Position)
	-- (the key times always rise: off a high ledge the top comes early, and the keys either side are kept off it)
	local gap = 0.05
	local low = p.takeoff + offset(p, d.LeapCamSide, d.LeapCamBack)
	-- (a fish's arc is flat and a big one's long: its top comes early, and the crane then would be a jump. Halfway)
	local craneAt = if p.mounted then math.max(p.tTop, p.crouch + 0.55 * p.air) else p.tTop
	local craneU = if p.mounted then math.clamp((craneAt - p.crouch) / p.air, 0, 1) else p.top
	local lowAt = math.min(p.crouch + 0.28 * p.air, math.max(craneAt - gap, craneAt * 0.5))
	add(lowAt, Vector3.new(low.X, p.ground + d.LeapCamLow * k, low.Z))
	local middle = -p.heading * p.centreBack
	add(
		craneAt,
		arcAt(p, craneU) + middle + offset(p, d.LeapCamCraneSide, d.LeapCamCraneBack) + UP * (d.LeapCamCraneUp * k)
	)
	local high = p.entry + middle + offset(p, 3, d.LeapCamHighBack)
	local highAt = math.max(p.crouch + 0.85 * p.air, math.min(craneAt + gap, (craneAt + p.tFollow) / 2))
	add(highAt, Vector3.new(high.X, p.surface + d.LeapCamHigh * k, high.Z))
	local overAt = p.tEntry + d.LeapCamOver
	if d.LeapCamOver > 0 and overAt > keys[#keys].t + 0.05 and overAt < p.tFollow - 0.05 then
		local over = p.entry + middle + offset(p, 3, d.LeapCamFollow)
		local lost = 0
		if p.mounted then
			-- (never back over the dock, as the chase)
			lost = math.max((p.takeoff - over):Dot(p.heading) + p.edge + 4, 0)
			over += p.heading * lost
		end
		local up = d.LeapCamOverHigh * k + (if p.aloft then 0.8 * lost else 0)
		add(overAt, Vector3.new(over.X, p.surface + up, over.Z))
	end
	add(p.tFollow, chaseAt(p, posAt(p, p.tFollow)))
	-- the slopes (a curve through the keys by time): still at the first, the chase's own pace at the last
	for i = 2, #keys - 1 do
		keys[i].slope = (keys[i + 1].at - keys[i - 1].at) / math.max(keys[i + 1].t - keys[i - 1].t, 0.01)
	end
	local h = 1 / 60
	keys[#keys].slope = (chaseAt(p, posAt(p, p.tFollow + h)) - keys[#keys].at) / h
	return keys
end

-- Where the camera's curve is at dive time t (before the chase)
local function curveAt(p: Plan, t: number): Vector3
	local keys = p.keys
	if t <= keys[1].t then
		return keys[1].at
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b.t then
			local h = b.t - a.t
			local s = (t - a.t) / math.max(h, 1e-3)
			local s2, s3 = s * s, s * s * s
			return a.at * (2 * s3 - 3 * s2 + 1)
				+ a.slope * (h * (s3 - 2 * s2 + s))
				+ b.at * (-2 * s3 + 3 * s2)
				+ b.slope * (h * (s3 - s2))
		end
	end
	return keys[#keys].at
end

-- (a big fish's camera is not pulled in to what is between until this long after its nose is in, seconds: the last of
-- the gate goes by)
local CLEAR_LATE = 0.15

-- The film's camera kept out of the fish and clear of what is between it and the rider (the gate's arch): raised or
-- lowered off its keys, worked out ahead for the whole film (liftAt), eased, so it is a rise and never a step
local LIFT_STEP = 1 / 30
local LIFT_AHEAD = 8 -- steps
local LIFT_GRID = 1 / 20 -- the search's own steps
local LIFT_DOWN, LIFT_UP = 12, 26 -- how many of its sizes down and up it looks

-- Where the film's camera is at t without a lift, where the rider is, the least lift that keeps it out of the fish (its
-- box as it is tipped then; all of it when right over or under it, none from `room` studs out from its sides and
-- ends), and that for the search: less than none if it may come down (-math.huge: as far as it likes)
local function unlifted(p: Plan, t: number, room: number): (Vector3, Vector3, number, number)
	local pose = frameAt(p, t)
	local at = if t >= p.tFollow then chaseAt(p, pose.Position) else curveAt(p, t)
	local here = pose:PointToObjectSpace(at)
	local away = math.max(math.abs(here.X) - p.wide, -p.nose - here.Z, here.Z - p.tail)
	local short = (p.over + 2 - here.Y) / math.max(pose.UpVector.Y, 0.5)
	-- (under the water no more than it must: there is the riding camera's line to be under)
	local wide = if t > p.tEntry then math.min(room, 3) else room
	local least = (1 - smooth(1, 1 + wide, away)) * math.max(short, 0)
	return at, pose.Position + UP * 0.6, least, if away < 3 then short else -math.huge
end

-- `from` at each step: the most a little before and after, then the mean of that
local function eased(from: { number }): { number }
	local most: { number } = {}
	for i = 1, #from do
		local top = 0
		for k = math.max(i - LIFT_AHEAD, 1), math.min(i + LIFT_AHEAD, #from) do
			top = math.max(top, from[k])
		end
		most[i] = top
	end
	local out: { number } = {}
	for i = 1, #from do
		local sum, n = 0, 0
		for k = math.max(i - LIFT_AHEAD, 1), math.min(i + LIFT_AHEAD, #from) do
			sum += most[k]
			n += 1
		end
		out[i] = sum / n
	end
	return out
end

-- How many of the film's steps have something between the rider and the camera with these lifts
local function blockedBy(p: Plan, lifts: { number }, room: number, params: RaycastParams): number
	local count = 0
	for i = 4, #lifts do
		local t = (i - 1) * LIFT_STEP
		if t <= p.tFollow then
			local at, anchor = unlifted(p, t, room)
			local up = lifts[i] * smooth(0, 0.3, t)
			if workspace:Raycast(anchor, at + UP * up - anchor, params) then
				count += 1
			end
		end
	end
	return count
end

-- The lifts (up or down) that leave the least between the rider and the camera: the cheapest way through a grid of
-- them over time, a blocked step dear, a lift and its speed cheap, out of the fish always
local function searched(p: Plan, room: number, params: RaycastParams): { number }
	local size = math.clamp(p.camScale, 2, 6)
	local counts = LIFT_DOWN + LIFT_UP + 1
	local steps = math.ceil((p.tFollow + 1) / LIFT_GRID) + 1
	local need: { number } = {}
	for i = 1, steps do
		local _, _, _, free = unlifted(p, (i - 1) * LIFT_GRID, room)
		need[i] = free
	end
	local cost: { number } = table.create(counts, math.huge)
	cost[LIFT_DOWN + 1] = 0
	local cameFrom: { { number } } = {}
	for i = 2, steps do
		local t = (i - 1) * LIFT_GRID
		local at, anchor = unlifted(p, t, room)
		local ramp = smooth(0, 0.3, t)
		local least = -math.huge
		for k = math.max(i - 2, 1), math.min(i + 2, steps) do
			least = math.max(least, need[k])
		end
		local looked = t <= p.tFollow
		-- (never through the dock's floor, nor into the water before the fish is)
		local lowest = if t < p.tEntry then p.surface + 2 else -math.huge
		if t < p.tEntry and (at - p.takeoff):Dot(p.heading) < p.edge + 1 then
			lowest = math.max(lowest, p.ground + 2)
		end
		-- (a ray at every other lift, and between two that differ)
		local hits: { boolean } = table.create(counts, false)
		if looked then
			local function look(n: number)
				local up = (n - LIFT_DOWN - 1) * size * ramp
				hits[n] = workspace:Raycast(anchor, at + UP * up - anchor, params) ~= nil
			end
			for n = 1, counts, 2 do
				look(n)
			end
			for n = 2, counts - 1, 2 do
				if hits[n - 1] == hits[n + 1] then
					hits[n] = hits[n - 1]
				else
					look(n)
				end
			end
		end
		local nextCost: { number } = table.create(counts, math.huge)
		local from: { number } = table.create(counts, LIFT_DOWN + 1)
		for n = 1, counts do
			local lift = (n - LIFT_DOWN - 1) * size
			local here = 0.3 * math.abs(lift) / size
			if hits[n] then
				here += 60
			elseif (n > 1 and hits[n - 1]) or (n < counts and hits[n + 1]) then
				here += 12
			end
			if lift * ramp < least - 0.5 and lift < least then
				here += 40 + 4 * (least - lift * ramp)
			end
			if lift < 0 and at.Y + lift * ramp < lowest then
				here += 200
			end
			if lift < 0 and t > p.tEntry then
				here += 200 -- (after the water its keys are as low as they should be)
			end
			for m = math.max(n - 6, 1), math.min(n + 6, counts) do
				local c = cost[m] + here + 0.47 * (n - m) * (n - m)
				if c < nextCost[n] then
					nextCost[n], from[n] = c, m
				end
			end
		end
		cost = nextCost
		cameFrom[i] = from
	end
	local n = 1
	for m = 1, counts do
		if cost[m] < cost[n] then
			n = m
		end
	end
	local grid: { number } = {}
	for i = steps, 1, -1 do
		grid[i] = (n - LIFT_DOWN - 1) * size
		if i > 1 then
			n = cameFrom[i][n]
		end
	end
	-- (on the film's own steps, the corners rounded)
	local raw: { number } = {}
	for i = 0, math.ceil((p.tFollow + 1) / LIFT_STEP) do
		local at = math.clamp(i * LIFT_STEP / LIFT_GRID, 0, steps - 1)
		local k = math.floor(at)
		raw[i + 1] = lerp(grid[k + 1], grid[math.min(k + 2, steps)], at - k)
	end
	for _ = 1, 2 do
		local out: { number } = {}
		for i = 1, #raw do
			local sum, count = 0, 0
			for k = math.max(i - 2, 1), math.min(i + 2, #raw) do
				sum += raw[k]
				count += 1
			end
			out[i] = sum / count
		end
		raw = out
	end
	return raw
end

-- The lifts that only keep it out of the fish
local function plainLifts(p: Plan): { number }
	if not p.mounted then
		return {}
	end
	local room = math.max(Config.Dive.LeapMountedRoom, 1) * math.clamp(p.camScale / 2, 0.5, 3)
	local raw: { number } = {}
	for i = 0, math.ceil((p.tFollow + 1) / LIFT_STEP) do
		local t = i * LIFT_STEP
		local _, _, least = unlifted(p, t, room)
		table.insert(raw, least * smooth(0, 0.25, t))
	end
	return eased(raw)
end

-- Those, or if the rider is hidden with them the searched ones (if they hide the rider less)
local function clearedLifts(p: Plan): { number }
	local lifts = p.lifts
	if #lifts == 0 then
		return lifts
	end
	local room = math.max(Config.Dive.LeapMountedRoom, 1) * math.clamp(p.camScale / 2, 0.5, 3)
	local params = rays()
	local count = blockedBy(p, lifts, room, params)
	if count > 0 then
		local other = searched(p, room, params)
		if blockedBy(p, other, room, params) < count then
			return other
		end
	end
	return lifts
end

local function liftAt(p: Plan, t: number): number
	local n = #p.lifts
	if n == 0 then
		return 0
	end
	local at = math.clamp(t / LIFT_STEP, 0, n - 1)
	local i = math.floor(at)
	-- (nothing yet as it begins: the view is the player's own)
	return lerp(p.lifts[i + 1], p.lifts[math.min(i + 2, n)], at - i) * smooth(0, 0.3, t)
end

-- Whether the camera can follow the fish under the water (the player's beat, through the surface after them): from the
-- water to the end of the hand-over nothing between it and the rider, never in the fish, and under the riding camera's
-- line by the chase
local function underFits(p: Plan, look: boolean): string?
	local d = Config.Dive
	local params = rays()
	local t = p.tEntry
	local last = p.tFollow + d.LeapCamHandBack
	while t <= last do
		local pose = frameAt(p, t)
		local at = (if t >= p.tFollow then chaseAt(p, pose.Position) else curveAt(p, t)) + UP * liftAt(p, t)
		local here = pose:PointToObjectSpace(at)
		if
			math.abs(here.X) < p.wide
			and here.Y < p.over
			and here.Y > -p.depth
			and here.Z > -p.nose
			and here.Z < p.tail
		then
			return "it is in the fish"
		end
		local anchor = pose.Position + UP * 0.6
		local hit = if look then workspace:Raycast(anchor, at - anchor, params) else nil
		if hit and t >= p.clearTo then
			return `{hit.Instance.Name} in the way`
		end
		if t >= p.tFollow + 0.3 and at.Y > p.waterLine + 1 then -- (still under the lit sheet: Camera.LightMargin)
			return `its back is in the way ({math.floor(at.Y - p.waterLine)} over the line)`
		end
		t += LIFT_STEP
	end
	return nil
end

-- The film's keys and lifts, made for how it follows under the water (p.aloft, p.beside): what is in the way of that, if
-- anything (asked without a ray first)
local function filmed(p: Plan): string?
	p.keys = cameraKeys(p)
	p.lifts = plainLifts(p)
	if not p.mounted then
		return nil
	end
	local why = if p.aloft then nil else underFits(p, false)
	if why then
		return why
	end
	p.lifts = clearedLifts(p)
	return if p.aloft then nil else underFits(p, true)
end

-- The whole film: under the water behind the fish, as a diver's; or beside it; or, where neither can be, over the water
local function placeCamera(p: Plan)
	p.beside, p.aloft, p.whyAloft = 0, false, nil
	local behind = filmed(p)
	if not behind then
		return
	end
	local beside: string? = nil
	for _, way in { 1, -1 } do
		p.beside = (p.wide * 1.1 + 10) * way
		beside = filmed(p)
		if not beside then
			return
		end
	end
	p.beside, p.aloft = 0, true
	p.whyAloft = `behind it: {behind}; beside it: {beside}`
	filmed(p)
end

-- Whether the fish's box (and the rider over it) meets anything new along the arc: swept from pose to pose, and looked
-- for at each pose too (a sweep does not see what it begins inside). Not the water, nor any character, nor the floor it
-- leaves (its tilt keeps it off that), nor what it stands in already as it begins: a fish wider than the gate, or
-- taller than the arch, walked in through them (it bumps into nothing on land)
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.RespectCanCollide = true
local fishParams = RaycastParams.new()
fishParams.FilterType = Enum.RaycastFilterType.Exclude
fishParams.RespectCanCollide = true
fishParams.IgnoreWater = true
local function fishClear(p: Plan, fish: Fish, params: RaycastParams): (boolean, string?)
	local size = fish.size * 0.85
	local skip = table.clone(params.FilterDescendantsInstances)
	local floor = workspace:Raycast(p.start, Vector3.new(0, -(p.start.Y - p.surface + 0.05), 0), params)
	if floor then
		table.insert(skip, floor.Instance)
	end
	local last = frameAt(p, p.crouch) * fish.rel
	table.insert(skip, workspace.Terrain) -- (its water: the sweeps see the terrain's ground)
	overlap.FilterDescendantsInstances = skip
	local began = workspace:GetPartBoundsInBox(last, fish.size, overlap)
	for _, part in began do
		table.insert(skip, part)
	end
	overlap.FilterDescendantsInstances = skip
	-- (the sweeps do see the terrain, all but its water)
	local swept = table.clone(skip)
	table.remove(swept, table.find(swept, workspace.Terrain :: Instance) or (#swept + 1))
	fishParams.FilterDescendantsInstances = swept
	for i = 1, 10 do
		local at = frameAt(p, p.crouch + p.air * i / 10) * fish.rel
		local move = at.Position - last.Position
		local hit = if move.Magnitude > 0.01 then workspace:Blockcast(last, size, move, fishParams) else nil
		if hit then
			return false, `its box meets {hit.Instance.Name} (swept, step {i} of 10)`
		end
		if i < 10 then
			local inside = workspace:GetPartBoundsInBox(at, size, overlap)
			if #inside > 0 then
				return false, `its box is in {inside[1].Name} (step {i} of 10)`
			end
		end
		last = at
	end
	return true, nil
end

-- The arcs tried, in order: how high and how far (shares of what is asked), and what must be clear: "box", the whole
-- fish; "root", only the rider's own way; "open", only that it comes down in open water. A diver's end at "box" (as
-- far as they have one). A fish's go on: every fish dives (Hugo, 2026-11-24: "make sure each fish gets a diving
-- animation"), and one too big for any arc takes the last, its tail or a fin through whatever is in the way
local DIVER_TRIES: { { any } } = { { 1, 1, "box" }, { 0.6, 1, "box" }, { 0.6, 0.7, "box" }, { 0.3, 0.5, "box" } }
local FISH_TRIES: { { any } } = {
	{ 1, 1, "box" },
	{ 0.6, 1, "box" },
	{ 0.3, 1, "box" },
	{ 0.6, 0.7, "box" },
	{ 0.6, 1, "root" },
	{ 0.3, 0.7, "root" },
	{ 0.3, 0.4, "root" },
	{ 0.3, 0.4, "open" },
}

-- One dive from `start` (the root), facing `fromYaw`, out along `heading` (flat, length 1) at `speed`, with a crouch
-- or not. Nil when the arc would meet anything, or come down anywhere but open water. `fish`: on the ride fish (its
-- own dive: Config.Dive.LeapMounted), nil for a diver. `whyNot` is what the last call passed over, try by try (the test
-- hooks and the log read it)
local whyNot: { string } = {}
local function makePlan(
	start: Vector3,
	ground: number,
	heading: Vector3,
	fromYaw: number,
	speed: number,
	crouch: boolean,
	camFrom: CFrame,
	camFov: number,
	fish: Fish?
): Plan?
	local d = Config.Dive
	local surface = surfaceY()
	local right = Vector3.new(-heading.Z, 0, heading.X)
	local crouchTime = if crouch then math.max(d.LeapCrouch, 0) else 0
	local takeoff = start + heading * (math.min(speed, 20) * crouchTime * 0.6)
	-- the fish's size: the arc's height and length go as its square root, the time as its 0.35th power; and the arc
	-- ends with the root over the water by half the fish's depth (the fish noses in, its middle meets the water)
	local scale = 1
	local baseHigh, baseFar, baseTime = d.LeapHigh, d.LeapFar, d.LeapTime
	local endY = surface
	if fish then
		scale = math.clamp(
			fish.length / math.max(d.LeapMountedSize, 1),
			math.max(d.LeapMountedLeast, 0.1),
			math.max(d.LeapMountedMost, d.LeapMountedLeast, 0.1)
		)
		baseHigh = d.LeapMountedHigh * math.sqrt(scale)
		baseFar = d.LeapMountedFar * math.sqrt(scale)
		baseTime = d.LeapMountedTime * scale ^ 0.35
		-- (a long fish rises a little more, so its nose can come up with its tail still over the floor)
		baseHigh = math.max(baseHigh, d.LeapMountedRise * fish.length)
		-- (over the edge already and falling: from however low it is)
		-- (one that still has some of itself over the dock by then comes down only to its belly: the rest of it would go
		-- through the dock)
		local behind = math.clamp((fish.tail + 4 - baseFar) / math.max(fish.tail, 1), 0, 1)
		endY = math.min(surface + (0.5 + 0.4 * behind) * fish.depth, takeoff.Y - 2)
	end
	local drop = takeoff.Y - endY
	table.clear(whyNot)
	if drop < 0.5 then
		table.insert(whyNot, "no drop to the water from here")
		return nil
	end
	local params = rays()
	-- how far ahead the floor ends, and the way straight out from the dock
	local edge = 0
	while fish and crouch and edge < 12 and groundUnder(takeoff + heading * edge) do
		edge += 0.5
	end
	local dock = dockFrame()
	local outYaw = if dock then yawOf(dock.LookVector) else yawOf(heading)
	-- the arc that fits: as asked; lower; lower and shorter
	local tries: { { any } } = if fish then FISH_TRIES else DIVER_TRIES
	for n, try in tries do
		local needs: string = try[3]
		local high = math.max(baseHigh, 0.5) * try[1]
		local far = math.max(baseFar, 2) * try[2]
		local air = math.max(baseTime, 0.2) * (0.7 + 0.3 * try[1])
		if fish then
			-- (never faster across the ground than the server's land pace check lets the land fish go: Equip)
			local e = Config.Equip
			far = math.min(far, e.LandSpeed * e.PaceRoom * 0.8 * air)
		end
		local a = 2 * high + 2 * math.sqrt(high * high + high * drop)
		local c = a + drop
		local clear = true
		if not fish or needs ~= "open" then
			local last = takeoff
			for i = 1, 10 do
				local u = i / 10
				local at = takeoff + heading * (far * u) + UP * (a * u - c * u * u)
				local hit = workspace:Spherecast(last, 1.2, at - last, params)
				if hit then
					clear = false
					table.insert(whyNot, `arc {n}: {hit.Instance.Name} in the way`)
					break
				end
				last = at
			end
		end
		local entry = takeoff + heading * far + UP * (a - c)
		local open = clear and groundUnder(Vector3.new(entry.X, takeoff.Y, entry.Z)) == nil
		if clear and not open then
			table.insert(whyNot, `arc {n}: no open water where it comes down`)
		end
		if open then
			local entryVelocity = (heading * far + UP * (a - 2 * c)) / air
			local line = entryVelocity.Unit
			-- on under the water along that line: LeapDepth down, never nearer the seabed than 8, nor into a wall
			local bedHit = workspace:Raycast(entry, Vector3.new(0, -400, 0), params)
			local bed = if bedHit then bedHit.Position.Y else surface - 46
			local depth = math.max(math.min(d.LeapDepth, entry.Y - (bed + 8)), 1)
			local under = Config.Oxygen.WaterY - 3
			if fish then
				-- (as deep for the rider as a diver goes, from however high its back is over the water; its belly off the
				-- seabed if it can be; and always under WaterY, where the server swaps it for the water fish)
				local deep = math.max(surface - d.LeapDepth, bed + fish.depth + 2)
				depth = math.max(entry.Y - math.min(deep, under), 1)
			end
			local length = depth / math.max(-line.Y, 0.2)
			local wall = workspace:Raycast(entry, line * (length + 3), params)
			if wall then
				length = math.max((wall.Position - entry).Magnitude - 3, 1)
				local went = line * length
				if fish and entry.Y + went.Y > under then
					-- (a wall in the way: steeper, so it still goes under)
					went = Vector3.new(went.X, under - entry.Y, went.Z)
					line, length = went.Unit, went.Magnitude
				end
			end
			local sink = math.max(d.LeapSink, 0.05)
			if fish then
				sink = math.max(sink, 1.5 * length / entryVelocity.Magnitude)
			end
			local through = if fish then d.LeapMountedThrough else d.LeapCamThrough
			local p: Plan = {
				start = start,
				ground = ground,
				heading = heading,
				right = right,
				yaw = yawOf(heading),
				fromYaw = fromYaw,
				side = 1,
				crouch = crouchTime,
				takeoff = takeoff,
				far = far,
				a = a,
				c = c,
				air = air,
				top = a / (2 * c),
				surface = surface,
				entry = entry,
				entryVelocity = entryVelocity,
				entryTilt = 0,
				line = line,
				sinkLength = length,
				sink = sink,
				sinkPower = math.clamp(entryVelocity.Magnitude * sink / length, 1.2, 4),
				lean = if fish then -4 else d.LeapLean,
				flip = d.Flip > 0 and not fish,
				camFrom = camFrom,
				camFov = camFov,
				waterLine = RideController.waterLine(),
				keys = {},
				tEntry = crouchTime + air,
				tTop = crouchTime + air * a / (2 * c),
				tFollow = crouchTime + air + math.max(through, 0.05),
				mounted = fish ~= nil,
				scale = scale,
				camScale = 1,
				dip = if fish then 0.4 else 0.9,
				centreUp = if fish then (2 - fish.depth) / 2 else 0.6,
				centreBack = if fish then (fish.tail - fish.nose) / 2 else 0,
				level = d.LeapMountedLevel,
				endYaw = outYaw,
				edge = edge,
				tail = if fish then fish.tail else 0,
				nose = if fish then fish.nose else 0,
				depth = if fish then fish.depth else 0,
				wide = if fish then fish.size.X / 2 else 0,
				over = if fish then fish.rel.Position.Y + fish.size.Y / 2 else 0,
				mostDown = 90,
				tUnder = crouchTime + air,
				tNose = nil,
				noseAt = entry,
				clear = false,
				clearTo = 0,
				aloft = false,
				whyAloft = nil,
				beside = 0,
				lifts = {},
			}
			if fish then
				-- the camera further back for a bigger fish: as its length asks, and as far as its whole box needs to
				-- be in the view (the crane's own distance is sqrt(8^2 + 7^2 + 5^2), 11.7)
				local big = math.max(fish.length, 1.6 * fish.size.X, 1.6 * fish.size.Y)
				local crane = Vector3.new(d.LeapCamCraneSide, d.LeapCamCraneUp, d.LeapCamCraneBack).Magnitude
				p.camScale = math.max(
					math.max(d.LeapMountedCam, 0.5) * math.min(scale, 2) ^ 0.7,
					d.LeapMountedFrame * big / math.max(crane, 1)
				)
				p.clear = p.camScale >= d.LeapMountedAloft
				p.clearTo = if p.clear then p.tEntry + CLEAR_LATE else 0
				if fish.tail > 1 then
					p.mostDown = math.deg(math.asin(math.clamp(d.LeapMountedTail / fish.tail, 0.1, 1)))
				end
				p.entryTilt = fishTilt(p, 1)
				-- when the rider goes under WaterY, and a long fish's nose into the water
				local t = p.tEntry
				while t < p.tEntry + p.sink and posAt(p, t).Y > Config.Oxygen.WaterY - 0.2 do
					t += 1 / 60
				end
				p.tUnder = t
				p.tFollow = math.max(p.tFollow, t + 0.3)
				for i = 1, 40 do
					local at = p.crouch + p.air * i / 40
					local tip = frameAt(p, at) * Vector3.new(0, -p.depth / 2, -p.nose)
					if tip.Y <= surface and groundUnder(Vector3.new(tip.X, takeoff.Y, tip.Z)) == nil then
						if p.tEntry - at > 0.15 then
							p.tNose, p.noseAt = at, Vector3.new(tip.X, surface, tip.Z)
						end
						break
					end
				end
			else
				p.entryTilt = 90 + pathAngle(p, 1)
			end
			local fits, met = true, nil :: string?
			if fish and needs == "box" then
				fits, met = fishClear(p, fish, params)
			end
			if not fits then
				table.insert(whyNot, `arc {n}: {met}`)
			end
			if fits then
				-- the camera's side: the side it is on already, unless the low spot beside the edge is in a wall
				local onRight = (camFrom.Position - start):Dot(right)
				p.side = if onRight < 0 then -1 else 1
				local settled = false
				if fish then
					-- (a fish's camera is further out: to the middle of the strip, away from the gate's pillar and the cove's
					-- wall, unless the view is well round on the other side of it already)
					local aside = if dock then (start - dock.Position):Dot(right) else 0
					local back = (camFrom.Position - start).Magnitude
					if math.abs(aside) > 6 and math.abs(onRight) < 0.35 * back then
						p.side, settled = if aside > 0 then -1 else 1, true
					end
				end
				local low = takeoff + offset(p, d.LeapCamSide, d.LeapCamBack)
				low = Vector3.new(low.X, ground + d.LeapCamLow * p.camScale, low.Z)
				if not settled and workspace:Raycast(takeoff + UP * 2, low - (takeoff + UP * 2), params) then
					p.side = -p.side
				end
				placeCamera(p)
				return p
			end
		end
	end
	return nil
end

----------------------------------------------------------------------------------------------------------------------
-- The dive as it runs (one at a time: ours)

local plan: Plan? = nil
local startedAt = 0 -- os.clock() it began
local heldAt: number? = nil -- the test hook's held dive time
local leapCharacter: Model? = nil
local body = false -- we move the body
local lastWritten: Vector3? = nil
local lastRotation = CFrame.identity
local carryFrom: CFrame? = nil -- the body's turn as the hop took over, and when
local carryAt = 0
local freeAt: number? = nil -- the server said we are in the water (Free), and when
local bodyGoneAt = 0
local posing = false -- the pose is the dive's
local popHold = false -- held on through the hop's push
local seatHoldAt: number? = nil -- (on the ride fish) held seated after the water fish has us, until we are Riding
local ownPhase, ownTuck = 3, 0
local entered = false -- the water's moment (the splash, its shake) is past
local nosed = false -- (and a long fish's nose's)
local topped = false
local splashId: number? = nil
local ownSplashAt = -math.huge
local armed = true -- a dive may begin: not again until we have stood on something
local broken = false -- an error: off until the next join, with one warning
local warmed = false -- (the splash's pool and the bubbles' emitters made ahead)
local splashBroken = false -- (the splashes' own step failed too, once broken: no more tries)
-- the camera
local filming = false
local handAt: number? = nil -- the hand-over to the riding camera began
local handTime = 0.5
local took = false -- the player took the view
local orbit = false -- (on the dock, after the player took it: following us round, turned by them)
local orbitYaw, orbitPitch, orbitDistance = 0, 0, 0
local orbitFrom: CFrame? = nil
local orbitAt = 0
local lookMoved = 0
local turnBy = Vector2.zero -- the look input since the last frame, radians
local stick = Vector2.zero
local reach, camY = 1, math.huge
-- where the film takes the diver to be: the root, but a cut in it (put on a fish's saddle) is eased across
local diverLast: Vector3? = nil
local diverOffset = Vector3.zero
-- the log (test hook): `live` is the riding camera's view that frame (nil: none yet), `blend` how far the hand-over to
-- it has gone (0 to 1)
type Frame = {
	t: number,
	pos: Vector3,
	tilt: number,
	state: string,
	cam: Vector3,
	fov: number,
	body: boolean,
	live: Vector3?,
	blend: number,
}
local liveSeen: Vector3? = nil
local blendSeen = 0
local frames: { Frame } = {}
local events: { { [string]: any } } = {}
local lastFrameT = -1

local function event(kind: string, data: { [string]: any }?)
	local e: { [string]: any } = data or {}
	e.kind = kind
	e.t = if plan then (heldAt or (os.clock() - startedAt)) else 0
	e.clock = os.clock()
	if #events < 100 then
		table.insert(events, e)
	end
end

local function welded(root: BasePart): boolean
	for _, joint in root:GetJoints() do
		if joint.Name == "RideWeld" then
			return true
		end
	end
	return false
end

-- The ride fish a player rides on land (RideService's land fish: workspace.LandFish, its LandRider), nil if none
local function landFishOf(player: Player): Model?
	local folder = workspace:FindFirstChild("LandFish")
	if not folder then
		return nil
	end
	for _, model in folder:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("LandRider") == player.UserId then
			return model
		end
	end
	return nil
end

-- A fish as the leap sees it, from its box's corners in the root's own space (`low`, `high`)
local function fishFrom(low: Vector3, high: Vector3): Fish
	local length = high.Z - low.Z
	-- (the rider's head over the saddle is in the box too: the arch over the strip is looked for with it)
	high = Vector3.new(high.X, math.max(high.Y, 2.5), high.Z)
	return {
		rel = CFrame.new((low + high) / 2),
		size = high - low,
		length = length,
		depth = math.max(-low.Y, 0),
		nose = math.max(-low.Z, 0),
		tail = math.max(high.Z, 0),
	}
end

-- That fish as the leap sees it, from its box as it stands under `root` (nil: no fish, or none yet)
local function fishOf(player: Player, root: BasePart): Fish?
	local model = landFishOf(player)
	if not model or not model.PrimaryPart then
		return nil
	end
	local box, size = model:GetBoundingBox()
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, corner in
		{
			Vector3.new(-1, -1, -1),
			Vector3.new(-1, -1, 1),
			Vector3.new(-1, 1, -1),
			Vector3.new(-1, 1, 1),
			Vector3.new(1, -1, -1),
			Vector3.new(1, -1, 1),
			Vector3.new(1, 1, -1),
			Vector3.new(1, 1, 1),
		}
	do
		local at = root.CFrame:PointToObjectSpace(box:PointToWorldSpace(size / 2 * corner))
		low, high = low:Min(at), high:Max(at)
	end
	return fishFrom(low, high)
end

----------------------------------------------------------------------------------------------------------------------
-- The pose's phase

-- (each other player's pose as last worked out, and when they were last seen leaping on their ride fish)
local seen: { [Player]: { at: number, phase: number?, tuck: number, mounted: boolean, leapAt: number } } = {}
local otherParams = RaycastParams.new()
otherParams.FilterType = Enum.RaycastFilterType.Exclude
otherParams.RespectCanCollide = true
otherParams.IgnoreWater = true

local function otherPhase(player: Player): (number?, number, boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return nil, 0, false
	end
	-- (only asked while they are on the dock: AnimController poses anyone else's leap by Dock alone, or Land)
	if player:GetAttribute("State") ~= "Dock" then
		return nil, 0, false
	end
	local mounted = player:GetAttribute("LandMounted") == true
	if player:GetAttribute("TankRide") or (mounted and Config.Dive.LeapMounted <= 0) then
		return nil, 0, false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and (humanoid.Sit or humanoid.SeatPart) then
		return nil, 0, false
	end
	local dock = dockFrame()
	if dock and ((root.Position - dock.Position) * FLAT).Magnitude > Config.Oxygen.DockRadius + 90 then
		return nil, 0, false
	end
	local cf = root.CFrame
	local tilt = math.deg(math.atan2(-cf.LookVector.Y, cf.UpVector.Y))
	if mounted then
		-- on their ride fish: its nose up off the edge, over, and down (a gentler tilt than a diver's, through level
		-- at the top: held on through it for a moment), in the air over the fish's height
		local was = seen[player]
		local lately = was ~= nil and os.clock() - was.leapAt < 0.4
		if math.abs(tilt) < 3 and not lately then
			return nil, 0, false
		end
		local below = (if humanoid then humanoid.HipHeight else 0) + root.Size.Y / 2 + 3
		otherParams.FilterDescendantsInstances = { character }
		if workspace:Raycast(root.Position, Vector3.new(0, -below, 0), otherParams) then
			return nil, 0, false
		end
		if root.Position.Y < surfaceY() - 0.5 then
			return 2.5, 0, true
		end
		-- (the arc's way through, from the nose's tilt: about 30 degrees up off the edge, 37 down into the water)
		local u = (1 + 1.8 * math.tan(math.rad(math.clamp(tilt, -60, 60)))) / 2.35
		return 1 + 0.98 * math.clamp(u, 0, 1), 0, true
	end
	if math.abs(tilt) < 25 then
		return nil, 0, false
	end
	-- (in the air: nothing to stand on within 5 studs under them)
	otherParams.FilterDescendantsInstances = { character }
	if workspace:Raycast(root.Position, Vector3.new(0, -5, 0), otherParams) then
		return nil, 0, false
	end
	if root.Position.Y < surfaceY() - 0.5 then
		return 2.5, 0, false
	elseif tilt < -15 and tilt > -170 then
		-- past head down and on round: the somersault (Config.Dive.Flip)
		return 1.5, 1, false
	end
	return 1.15 + 0.85 * math.clamp((tilt - 20) / 130, 0, 1), 0, false
end

----------------------------------------------------------------------------------------------------------------------
-- The fish's own motion in the leap on it (Config.Dive.LeapMountedSwim): in the air and going in it swims by its own
-- keyed swim, at its body type's cadence (RideStyles, as the water fish does), kicking hard up off the edge, gliding
-- over the top with its fins out, the fins swept back as it goes in. A short fish arches its back over the top and
-- flicks its tail as it goes in (a long one's tail has the floor under it). AnimController asks for every land fish
-- each frame (LandHook: true and we moved its joints); the rider stays locked to the part they sit on. By the leap's
-- phase alone, so every machine sees it on anyone's fish.

type SwimJoint = {
	motor: any,
	turns: { CFrame }?, -- its keyed turns
	from: CFrame, -- as it was when the leap began: blended from
	jaw: boolean,
	tail: number, -- its share of the back's bend (the chain behind the first part)
	side: number, -- a side fin's own joint: 1 right, -1 left
	body: boolean,
}
type SwimRig = {
	joints: { SwimJoint },
	length: number,
	beat: number,
	fins: RideStyles.Fins,
	since: number,
	last: number,
	u: number,
}
local swimRigs: { [Model]: SwimRig } = setmetatable({}, { __mode = "k" }) :: any
local leapFish: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local swimBroken = false

local function swimRigOf(model: Model): SwimRig?
	local id = model:GetAttribute("FishType")
	local rig = if type(id) == "string" then Creatures.get(id) else nil
	local swim = if type(id) == "string" and rig then Creatures.swim(id) else nil
	if type(id) ~= "string" or not rig or not swim then
		return nil
	end
	local centre = 0.05 * rig.Size[1] + 0.05
	local first = rig.Parts[1]
	local onLine: { [string]: number } = { [first[1]] = 0 } -- the chain on the middle line behind the first part, by depth
	local most = 0
	local joints: { SwimJoint } = {}
	local xOf: { [string]: number } = {}
	for _, row in rig.Parts do
		local name, parent, x, z = row[1] :: string, row[2] :: string, row[3] :: number, row[5] :: number
		xOf[name] = x
		local depth = 0
		if name ~= first[1] and math.abs(x) <= centre and onLine[parent] and z > (first[5] :: number) then
			depth = onLine[parent] + 1
			onLine[name] = depth
			most = math.max(most, depth)
		end
		local motor = model:FindFirstChild("Rig_" .. name, true)
		if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
			local any: any = motor
			table.insert(joints, {
				motor = any,
				turns = swim[name],
				from = any.Transform,
				jaw = string.find(name, "Jaw") ~= nil,
				tail = depth,
				side = if math.abs(x) > centre and math.abs(xOf[parent] or 0) <= centre then math.sign(x) else 0,
				body = name == first[1],
			})
		end
	end
	if #joints == 0 then
		return nil
	end
	for _, j in joints do
		j.tail = if most > 0 then j.tail / (most * (most + 1) / 2) else 0
	end
	local length = math.max(model:GetExtentsSize().Z, 1)
	-- (the beat as the water fish's own: AnimController's, by its speed, its length and its style)
	local cadence = lerp(1, RideStyles.of(id).Cadence, math.clamp(Config.Animation.Cadence, 0, 1))
	local now = os.clock()
	return {
		joints = joints,
		length = length,
		beat = math.clamp(14 / length, 0.4, 1.1) * Config.Animation.Beat * cadence,
		fins = RideStyles.finsOf(id),
		since = now,
		last = now,
		u = 0,
	}
end

-- How the fish works at leap phase `at`: how wide its stroke is, how far its fins are out (1) or swept back (-1), and
-- its back's bend (-1 arched, the tail down; 1 the tail up)
local function effortAt(at: number): (number, number, number)
	local crouch = smooth(0, 1, at)
	local rise = smooth(0.9, 1.1, at) * (1 - smooth(1.3, 1.6, at))
	local over = smooth(1.2, 1.45, at) * (1 - smooth(1.6, 1.85, at))
	local going = smooth(1.65, 1.95, at) * (1 - smooth(2.5, 3, at))
	local stroke = lerp(0.5, 1, crouch) + 0.7 * rise - 0.35 * over + 0.3 * smooth(1.9, 2.1, at)
	return stroke, over - going, going * (1 - smooth(2, 2.4, at)) - over - 0.5 * crouch * (1 - smooth(0.9, 1.1, at))
end

local function swimStep(model: Model): boolean
	local riderId = model:GetAttribute("LandRider")
	local player = if type(riderId) == "number" then Players:GetPlayerByUserId(riderId) else nil
	if not player then
		return false
	end
	local phase, _, mounted = DiveController.poseOf(player)
	if not phase or not mounted then
		swimRigs[model] = nil
		leapFish[model] = nil
		return false
	end
	local rig: SwimRig? = swimRigs[model]
	if not rig and not leapFish[model] then
		leapFish[model] = true -- (asked once a leap: a stand-in has no rig)
		rig = swimRigOf(model)
		swimRigs[model] = rig :: any
	end
	if not rig then
		return false
	end
	local now = os.clock()
	local dt = math.min(now - rig.last, 0.1)
	rig.last = now
	local root = model.PrimaryPart
	local speed = if root then math.min(root.AssemblyLinearVelocity.Magnitude, 60) else 32
	local stroke, fins, bend = effortAt(phase)
	rig.u = (rig.u + dt * (0.5 + math.max(speed, 24) * 0.03) * rig.beat) % 1
	local u = rig.u
	local amount = Config.Dive.LeapMountedSwim
	local small = math.clamp((45 - rig.length) / 25, 0, 1)
	local lift = if bend > 0 then bend * 12 else bend * 14 * small
	local w = smooth(0, 0.14, now - rig.since)
	for _, j in rig.joints do
		local turn = CFrame.identity
		local turns = j.turns
		if turns then
			local count = #turns
			local at = u * count
			local i = math.floor(at)
			turn = turns[i % count + 1]:Lerp(turns[(i + 1) % count + 1], at - i)
			local scale = (if j.jaw then 0.15 else stroke) * amount
			local axis, angle = turn:ToAxisAngle()
			turn = CFrame.fromAxisAngle(axis, angle * scale)
		end
		if j.tail > 0 then
			-- (the tail up, or down: as the land motion's lift)
			turn = CFrame.Angles(-math.rad(lift * j.tail * amount), 0, 0) * turn
		elseif j.side ~= 0 then
			local out = math.max(fins, 0) * 2 * rig.fins.Tilt
			local back = math.max(-fins, 0) * math.min(6 * rig.fins.Sweep, 30)
			turn = CFrame.Angles(0, -math.rad(j.side * back * amount), math.rad(j.side * out * amount)) * turn
		end
		j.motor.Transform = if w < 1 then j.from:Lerp(turn, w) else turn
	end
	return true
end

-- (AnimController.LandHook; any hook set before ours is asked first)
local function swimHook(
	before: ((fish: Model, style: string, phase: number, move: number) -> boolean)?
): (fish: Model, style: string, phase: number, move: number) -> boolean
	return function(fish, style, phase, move)
		if before and before(fish, style, phase, move) then
			return true
		end
		local d = Config.Dive
		if swimBroken or d.LeapMounted <= 0 or d.LeapMountedSwim <= 0 then
			return false
		end
		local ok, moved = pcall(swimStep, fish)
		if not ok then
			swimBroken = true
			warn(`[DiveController] the fish's own motion failed, off until you rejoin: {moved}`)
			return false
		end
		return moved
	end
end

----------------------------------------------------------------------------------------------------------------------
-- The splash watcher: anyone going in fast, on every machine

local everyone: { Player } = {}
local lastY: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function powerOf(speed: number): number
	local d = Config.Dive
	return 0.25 + 0.75 * math.clamp((speed - d.LeapSplashFrom) / math.max(d.LeapSplashFull - d.LeapSplashFrom, 1), 0, 1)
end

local function watch(dt: number)
	local d = Config.Dive
	local surface = surfaceY()
	local eye = camera.CFrame.Position
	for _, player in everyone do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and root and root:IsA("BasePart") then
			local y = root.Position.Y
			local was = lastY[character]
			lastY[character] = y
			if was and was > surface and y <= surface and dt > 0 then
				local speed = (was - y) / dt
				local mine = player == State.Player
				-- (our own dive's splash is the dive's, at its own moment)
				-- (and one on their sub's seat is the submarine's: Lib/AirHop)
				local quiet = DiveController.Quiet
				local ours = (mine and (State.Leaping or os.clock() - ownSplashAt < 2))
					or (quiet ~= nil and quiet(player))
				-- someone on their ride fish (its leap, Config.Dive.LeapMounted, goes in less steeply): by their whole
				-- speed, and as big as the fish
				local size = 1
				if d.LeapMounted > 0 and not ours and player:GetAttribute("LandMounted") == true then
					speed = math.max(speed, root.AssemblyLinearVelocity.Magnitude)
					local fish = landFishOf(player)
					if fish then
						local length = fish:GetExtentsSize().Z
						size =
							math.clamp(length / math.max(d.LeapMountedSize, 1), d.LeapMountedLeast, d.LeapMountedMost)
					end
				end
				if not ours and speed >= d.LeapSplashFrom and (root.Position - eye).Magnitude <= d.LeapSplashFar then
					local at = Vector3.new(root.Position.X, surface, root.Position.Z)
					Splash.play(at, root.AssemblyLinearVelocity, math.min(powerOf(speed) * size, 1), player.UserId)
					if d.Splash > 0 then
						Fx.burstKept(at - UP, math.ceil(d.Splash * (if mine then 1 else 0.5)), d.SplashReach)
					end
				end
			end
		end
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Beginning, and letting go

local function releaseCamera(why: string)
	if not filming then
		return
	end
	filming = false
	orbit = false
	if not State.inWater() then
		-- back on the dock (or the dive let go before the water): the ordinary camera takes up from this view
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = Config.Camera.Fov
	end
	event("camera", { why = why })
end

local function releaseBody(why: string)
	if not body then
		return
	end
	body = false
	bodyGoneAt = os.clock()
	State.Leaping = false
	State.LeapHeading = nil
	if why ~= "hop" then
		-- (the dive's hop clears it itself, as it reads it)
		State.LeapSplashed = false
	end
	local _, root, humanoid = State.character()
	if humanoid and State.Mode == "Dock" then
		-- back to the humanoid as it was (in the water RideController holds it out of the way itself)
		humanoid.PlatformStand = false
	end
	-- (the pose is held on through the hop's push; on the ride fish, seated until the water fish's ride is ours:
	-- the weld can come a moment before the word that we are Riding)
	local seated = why == "riding" and plan ~= nil and plan.mounted
	posing = (why == "hop" or seated) and posing
	popHold = posing and not seated
	seatHoldAt = if posing and seated then os.clock() else nil
	event("release", { why = why, depth = if root then surfaceY() - root.Position.Y else 0 })
end

-- The dive's last frame as it let everything go (DiveController.handOver: the submarine's trip takes over from it)
export type HandOver = {
	why: string, -- "Carried": the submarine's trip has us
	at: number, -- os.clock()
	position: Vector3, -- the root, as the dive last put it
	velocity: Vector3,
	yaw: number,
	view: CFrame, -- the film's view that frame (or the player's own, if they took it)
	fov: number,
	mounted: boolean, -- on the ride fish
	scale: number, -- how big a fish, against LeapMountedSize
}
local lastHand: HandOver? = nil

local function releaseAll(why: string)
	local p = plan
	if p and not heldAt then
		local t = os.clock() - startedAt
		lastHand = {
			why = why,
			at = os.clock(),
			position = if lastWritten then lastWritten else posAt(p, t),
			velocity = velocityAt(p, t),
			yaw = yawAt(p, t),
			view = camera.CFrame,
			fov = camera.FieldOfView,
			mounted = p.mounted,
			scale = p.scale,
		}
	end
	releaseBody(why)
	State.Leaping = false
	State.LeapHeading = nil
	State.LeapSplashed = false
	releaseCamera(why)
	posing, popHold, seatHoldAt = false, false, nil
	if splashId and heldAt then
		Splash.release(splashId)
	end
	splashId = nil
	heldAt = nil
	plan = nil
	carryFrom = nil
end

local function begin(p: Plan, character: Model, held: number?, leaveCamera: boolean?)
	local _, root, humanoid = State.character()
	plan = p
	startedAt = os.clock()
	heldAt = held
	leapCharacter = character
	body = true
	posing = true
	popHold = false
	seatHoldAt = nil
	ownPhase, ownTuck = phaseAt(p, held or 0), 0
	carryFrom = nil
	freeAt = nil
	entered = false
	nosed = false
	topped = false
	splashId = nil
	armed = false
	lastWritten = nil
	handAt, took, orbit, orbitFrom = nil, false, false, nil
	lookMoved, turnBy = 0, Vector2.zero
	reach, camY = 1, math.huge
	diverLast, diverOffset = nil, Vector3.zero
	State.Leaping = true
	State.LeapHeading = p.yaw
	State.LeapSplashed = false
	if humanoid then
		humanoid.PlatformStand = true
	end
	filming = Config.Dive.LeapCam > 0 and not leaveCamera
	if filming then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	handTime = math.max(Config.Dive.LeapCamHandBack, 0.05)
	table.clear(frames)
	table.clear(events)
	lastFrameT = -1
	event("start", {
		pos = if root then root.Position else p.start,
		speed = if root then (root.AssemblyLinearVelocity * FLAT).Magnitude else 0,
		crouch = p.crouch,
		held = held ~= nil,
		high = p.a * p.a / (4 * p.c),
		far = p.far,
		mounted = p.mounted,
		scale = p.scale,
	})
	-- (the submarine's air hop hears of a leap on the ride fish as it begins)
	local began = DiveController.Began
	if began and p.mounted and held == nil then
		local tilts = {}
		for i = 0, 12 do
			tilts[i + 1] = tiltAt(p, p.crouch + p.air * i / 12 - (if i == 12 then 1e-4 else 0))
		end
		began({
			Take = p.takeoff,
			Heading = p.heading,
			Far = p.far,
			Rise = p.a,
			Fall = p.c,
			Crouch = p.crouch,
			Time = p.air,
			Tilts = tilts,
		})
	end
end

-- Whether a dive begins now, and its plan: on the dock (ours and the server's word), near it, running at the water or
-- gone over the edge already
local function tryStart(force: boolean?)
	local character, root, humanoid = State.character()
	if not character or not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if State.Mode ~= "Dock" or State.Player:GetAttribute("State") ~= "Dock" then
		return
	end
	-- (on the ride fish on land: its own dive, Config.Dive.LeapMounted)
	local landMounted = State.Player:GetAttribute("LandMounted") == true
	if
		State.Player:GetAttribute("TankRide")
		or (landMounted and Config.Dive.LeapMounted <= 0)
		or humanoid.Sit
		or humanoid.SeatPart
		or humanoid.PlatformStand
	then
		return
	end
	local dock = dockFrame()
	if not dock then
		return
	end
	local position = root.Position
	if ((position - dock.Position) * FLAT).Magnitude > Config.Oxygen.DockRadius + 90 then
		return
	end
	local d = Config.Dive
	local out = (dock.LookVector * FLAT).Unit
	local under = groundUnder(position, true)
	if under then
		armed = true
	end
	if not armed and not force then
		return
	end
	local going = root.AssemblyLinearVelocity * FLAT
	local speed = going.Magnitude
	local way = if speed > 4 then going.Unit else out
	local off = math.deg(math.acos(math.clamp(way:Dot(out), -1, 1)))
	local crouch: boolean
	if force then
		crouch = under ~= nil
		way = out
		off = 0
	elseif under then
		-- The line: LeapAhead studs in from the lip, the whole width of it, the same for a runner and a rider (the root
		-- crossing it, whichever way they run and however big the fish): the floor ends that far straight out. Crossed
		-- going out at LeapMinSpeed (along the edge, or away from it, is no dive)
		if going:Dot(out) < d.LeapMinSpeed or off > d.LeapRefuse then
			return
		end
		local ahead = position + out * d.LeapAhead
		if (ahead - dock.Position):Dot(out) <= 0 or groundUnder(ahead) ~= nil then
			return
		end
		crouch = true
	else
		-- over the edge already (walked off slowly, jumped, went off along it): no crouch, out from here
		if position.Y < surfaceY() + 1 or (position - dock.Position):Dot(out) <= 0 then
			return
		end
		crouch = false
	end
	-- the way out: the way we ran, within LeapCone of straight out
	local cone = math.rad(math.clamp(d.LeapCone, 0, 89))
	local heading = way
	if off > math.deg(cone) then
		local turn = if out:Cross(way).Y > 0 then cone else -cone
		heading = (CFrame.fromAxisAngle(UP, turn) * out).Unit
	end
	local fish: Fish? = nil
	if landMounted then
		fish = fishOf(State.Player, root)
		if not fish then
			if under and not force then
				return -- (its model not here yet: the next frame)
			end
			-- (over the edge and still not here: the dive goes on without its box, as a small fish's)
			local below = humanoid.HipHeight + root.Size.Y / 2
			fish = fishFrom(Vector3.new(-2, -below, -6), Vector3.new(2, 1, 6))
		end
	end
	RiderGate.through(false) -- (the plan counts the gate; opened again next frame if there is no dive)
	local ground = under or (position.Y - (if fish then fish.depth else 3))
	local function planAlong(to: Vector3): Plan?
		local facing = yawOf(root.CFrame.LookVector)
		return makePlan(position, ground, to, facing, speed, crouch, camera.CFrame, camera.FieldOfView, fish)
	end
	-- (a wall or a post that way: straight out, then)
	local p = planAlong(heading) or (if heading:Dot(out) < 0.999 then planAlong(out) else nil)
	if not p then
		armed = false -- (in the way of something: an ordinary drop, and no second try on the way down)
		if isStudio then
			warn("[DiveController] no dive: " .. table.concat(whyNot, "; "))
		end
		return
	end
	begin(p, character, nil, nil)
end

-- The water's moment: the splash where we went in, its bubbles, the existing splash sound, shake and wider view (the
-- dive's hop then makes none of its own: State.LeapSplashed)
local function enterWater(p: Plan)
	local d = Config.Dive
	local at = Vector3.new(p.entry.X, p.surface, p.entry.Z)
	-- (on the ride fish: as big as the fish, never past the whole splash)
	splashId = Splash.play(at, p.heading, math.min(powerOf(p.entryVelocity.Magnitude) * p.scale, 1), 7)
	ownSplashAt = os.clock()
	if heldAt then
		return
	end
	event("entry", {
		pos = p.entry,
		speed = p.entryVelocity.Magnitude,
		angle = -pathAngle(p, 1),
	})
	if d.Splash > 0 then
		local more = math.min(p.scale, 1.5)
		Fx.burstKept(at - UP, math.ceil(d.Splash * more), d.SplashReach * more)
		Fx.burstKept(p.entry + p.line * 3, math.ceil(d.Splash / 2 * more), d.SplashReach / 2 * more)
	end
	if d.SplashSound > 0 then
		Feel.sound("Splash", d.SplashSound, 0.95, 2)
	end
	if d.Shake > 0 then
		Shake.play("Land", d.Shake)
	end
	State.FovPunch = math.max(State.FovPunch, d.Fov)
	State.LeapSplashed = true
end

----------------------------------------------------------------------------------------------------------------------
-- The body's step: just after the hop's (it may take the hop's turn), before the riding step

local function bodyFrame(dt: number)
	local d = Config.Dive
	-- (the dive's hop reads the water's moment within a second; one it never read is not left for the next drop-in)
	if State.LeapSplashed and os.clock() - ownSplashAt > 2 then
		State.LeapSplashed = false
	end
	if d.Leap > 0 and not warmed then
		-- the splash's parts and the bubbles' emitters made ahead, a few a frame, once the leap is on: no dive makes
		-- or puts away an Instance (the first dive made them all at once)
		warmed = Splash.prewarm(24)
		if warmed then
			Fx.prewarmBursts()
		end
	end
	local p = plan
	do
		local _, riderRoot, rider = State.character()
		RiderGate.through(p == nil and rider ~= nil and RiderGate.tall(rider), riderRoot)
	end
	if not p then
		if d.Leap > 0 then
			watch(dt)
			tryStart(false)
		elseif next(lastY) then
			table.clear(lastY)
		end
		Splash.step()
		return
	end
	if d.Leap > 0 then
		watch(dt)
	end
	Splash.step()
	local now = os.clock()
	local t = heldAt or (now - startedAt)
	local character, root, humanoid = State.character()
	if character ~= leapCharacter or not root or not humanoid or humanoid.Health <= 0 then
		releaseAll("gone")
		return
	end
	local mode = State.Mode
	if mode == "Free" and not freeAt then
		freeAt = now
	end
	if not heldAt then
		if mode == "Carried" or mode == "Drowning" or mode == "Failing" then
			releaseAll(mode)
			return
		end
		local written = lastWritten
		if body and not carryFrom and written and (root.Position - written).Magnitude > 20 then
			-- put somewhere else (back on the dock, a respawn): the dive is over
			releaseAll("moved")
			return
		end
	end
	-- the water's moment, and the top (a long fish's nose is in well before the rest of it: a splash of its own)
	if p.tNose and t >= p.tNose and not nosed and not heldAt then
		nosed = true
		Splash.play(p.noseAt, p.heading, math.min(powerOf(p.entryVelocity.Magnitude) * p.scale, 1) * 0.8, 5)
		event("nose", { pos = p.noseAt })
	end
	if t >= p.tEntry and not entered then
		entered = true
		enterWater(p)
	end
	if heldAt then
		local id = splashId
		if t >= p.tEntry and id then
			Splash.hold(id, t - p.tEntry)
		elseif t < p.tEntry and id then
			Splash.release(id)
			splashId = nil
			entered = false
		end
	end
	if not topped and t >= p.tTop then
		topped = true
		event("top", { height = root.Position.Y - p.start.Y, pos = root.Position })
	end
	if body then
		if not heldAt and (mode == "Riding" or welded(root)) then
			-- on our own fish (the server seats the equipped fish as we go under): it has us now
			releaseBody("riding")
		elseif not heldAt and mode == "Jumping" then
			-- the dive's hop has begun: it moves us now, and our body turns from the dive's angle to its own
			if not carryFrom then
				carryFrom = lastRotation
				carryAt = now
				event("hop", { depth = surfaceY() - root.Position.Y, pos = root.Position })
			end
			local w = smooth(0, math.max(d.LeapBlend, 0.01), now - carryAt)
			local hop = root.CFrame
			root.CFrame = CFrame.new(hop.Position) * (carryFrom :: CFrame):Lerp(hop.Rotation, w)
			lastWritten = hop.Position
			if w >= 1 then
				releaseBody("hop")
			end
		elseif
			not heldAt
			and mode == "Free"
			and (Config.Dive.AutoHop <= 0 or now - (freeAt :: number) > math.max(d.HopDelay, 0) + 0.5)
		then
			-- no hop coming (it is off, or it could not begin): floating, as before
			releaseBody("no hop")
		elseif not heldAt and mode == "Dock" and t > p.tUnder + math.max(d.LeapHold, 0.1) then
			-- under the water and the server never said so: let go
			releaseBody("timeout")
		elseif
			not heldAt
			and p.mounted
			and State.Player:GetAttribute("LandMounted") ~= true
			and root.Position.Y > Config.Oxygen.WaterY
		then
			-- (on the ride fish, and it went before the water: the server took it, or it was lost. Not its swap for
			-- the water fish under the water, which the server makes once we are under WaterY). The whole leap ends,
			-- as the other early exits: the camera handed back at once, the splashes left to finish
			releaseAll("fish lost")
			return
		elseif not heldAt and (carryFrom or (mode ~= "Dock" and mode ~= "Free")) then
			-- (and once the hop had begun, its end before the turn was, at once or sent home, lets go too: never back
			-- to the dive's own path)
			releaseBody(mode)
		else
			local frame = frameAt(p, t)
			root.CFrame = frame
			root.AssemblyLinearVelocity = if heldAt then Vector3.zero else velocityAt(p, t)
			root.AssemblyAngularVelocity = Vector3.zero
			if not humanoid.PlatformStand then
				humanoid.PlatformStand = true
			end
			lastWritten = frame.Position
			lastRotation = frame.Rotation
		end
	end
	if posing then
		if body or heldAt then
			ownPhase, ownTuck = phaseAt(p, t), tuckAt(p, t)
		elseif popHold then
			-- held in the dive's last pose until the hop's push is over (no crouch flashing in between)
			ownPhase, ownTuck = 3, 0
			if State.Mode ~= "Jumping" or State.JumpPhase ~= "Pop" or State.Reeling then
				posing, popHold = false, false
			end
		elseif seatHoldAt then
			-- (on the ride fish: seated, tucked, until our mode says Riding and the ride's own pose has us; a second
			-- at most)
			ownPhase, ownTuck = 3, 0
			if State.Mode == "Riding" or now - seatHoldAt > 1 then
				posing, seatHoldAt = false, nil
			end
		else
			posing = false
		end
	end
end

----------------------------------------------------------------------------------------------------------------------
-- The camera's step: after the riding camera (it may hand over to its view), before the submarine's

-- The film's own view at dive time t: on the curve through the keys, then chasing; looking at where the diver will
-- be a moment ahead; banked a little through the top; wider at the top
-- `look` turned toward `aim` by as much as it is over `limit` radians off it
local function within(look: Vector3, aim: Vector3, limit: number): Vector3
	local off = math.acos(math.clamp(look:Dot(aim), -1, 1))
	if off > limit then
		-- (a turn about the axis between the two, by the part of the angle over the limit)
		local axis = look:Cross(aim)
		if axis.Magnitude > 1e-4 then
			return CFrame.fromAxisAngle(axis.Unit, off - limit) * look
		end
	end
	return look
end

local function filmAt(p: Plan, t: number, diver: Vector3, planned: Vector3): (CFrame, number)
	local d = Config.Dive
	local at: Vector3
	if t >= p.tFollow then
		at = chaseAt(p, diver)
	else
		-- (the diver let go early, onto a fish: the last stretch bends to follow where they really are)
		local drift = chaseAt(p, diver) - chaseAt(p, planned)
		at = curveAt(p, t) + drift * smooth(p.keys[4].t, p.tFollow, t)
	end
	at += UP * liftAt(p, t)
	-- (the look ahead is held to LeapCamLeadMost studs: at 72 studs a second into the water it was 9 studs ahead, and
	-- put the diver at the top edge of the view)
	local lead = velocityAt(p, math.min(t, p.tEntry + p.sink)) * d.LeapCamLead
	local most = math.max(d.LeapCamLeadMost, 0)
	if lead.Magnitude > most then
		lead = if most > 0 then lead.Unit * most else Vector3.zero
	end
	local centre = diver + UP * p.centreUp - p.heading * p.centreBack
	local toward = centre + lead - at
	local look = if toward.Magnitude > 0.05 then toward.Unit else p.camFrom.LookVector
	if t < 0.25 then
		look = p.camFrom.LookVector:Lerp(look, smooth(0, 0.25, t))
		look = if look.Magnitude > 0.01 then look.Unit else p.camFrom.LookVector
	end
	local peak = Config.Camera.Fov + d.LeapCamWide
	local fov = if t < p.tTop
		then lerp(p.camFov, peak, smooth(0, p.tTop, t))
		else lerp(peak, Config.Camera.Fov, smooth(p.tTop, p.tFollow, t))
	fov += State.FovPunch + State.FovLong
	-- the diver kept within the middle LeapCamKeep of the view (by height): turned toward them as far as that needs
	local toDiver = centre - at
	local keep = math.clamp(d.LeapCamKeep, 0.05, 1)
	if toDiver.Magnitude > 0.5 and keep < 1 then
		local tan = math.tan(math.rad(fov) / 2)
		look = within(look, toDiver.Unit, math.atan(tan * keep))
		if p.mounted then
			-- (and the rider on a tall fish's back in it too: the centre is the fish's middle)
			local toRider = diver + UP - at
			if toRider.Magnitude > 0.5 then
				local held = within(look, toRider.Unit, math.atan(tan * 0.8))
				look = look:Lerp(held, smooth(0, 0.25, t)).Unit
			end
		end
	end
	if math.abs(look.Y) > 0.995 then
		look = (look + p.heading * 0.1).Unit
	end
	local k1, k3 = p.keys[2].t, p.keys[4].t
	local bank = math.rad(d.LeapCamBank) * p.side * math.sin(math.pi * math.clamp((t - k1) / (k3 - k1), 0, 1))
	local view = CFrame.lookAt(at, at + look) * CFrame.Angles(0, 0, bank)
	return view, fov
end

local function cameraFrame(dt: number)
	local p = plan
	if not p then
		return
	end
	local now = os.clock()
	local t = heldAt or (now - startedAt)
	local _, root = State.character()
	if filming and root then
		-- the riding camera's view this frame (it has the camera in the water, and has just put its view there)
		local live: CFrame? = nil
		local liveFov = 0
		if not heldAt and State.inWater() and camera.CameraType == Enum.CameraType.Scriptable then
			live, liveFov = camera.CFrame, camera.FieldOfView
		end
		if State.DeathCam or State.Mode == "Carried" then
			releaseCamera("taken")
		else
			-- where the diver is: the root itself, whoever moves it (the dive, the hop as it carries on, the riding
			-- step). Filming the plan's point instead held the camera still while the hop moved the body on, and then cut
			-- 30 studs to the root as the hop let go (2026-11-23, the tester: 6 of 8 dives). A cut in the root itself
			-- (put on the fish's saddle) is eased across, never followed at once.
			local planned = posAt(p, t)
			local diver = planned
			if not heldAt then
				local here = root.Position
				local was = diverLast
				if p.mounted then
					-- (on the ride fish the swap onto the water fish is a few studs: a cut is a jump past where the
					-- body was going this frame, by more than 2.5 studs. A diver's test below is plain 6 studs)
					local going = if was then was + root.AssemblyLinearVelocity * dt else here
					if was and (here - going).Magnitude > 2.5 then
						diverOffset += going - here
						event("cut", { studs = (here - going).Magnitude })
					end
				elseif was and (here - was).Magnitude > 6 then
					diverOffset += was - here
				end
				diverLast = here
				diverOffset *= 1 - Ease.alpha(8, dt)
				diver = here + diverOffset
			end
			local view, fov = filmAt(p, t, diver, planned)
			-- the player took the view on the dock: it follows us round, turned by them, from where the film was
			if orbit then
				orbitYaw += turnBy.X
				orbitPitch = math.clamp(orbitPitch + turnBy.Y, math.rad(-75), math.rad(60))
				orbitDistance = lerp(orbitDistance, Config.Camera.Distance, Ease.alpha(4, dt))
				local focus = root.Position + UP * (Config.Camera.Height * Config.Camera.FocusHeight)
				local turn = CFrame.fromOrientation(orbitPitch, orbitYaw, 0)
				local follow = CFrame.lookAt(focus - turn.LookVector * orbitDistance, focus)
				view = (orbitFrom :: CFrame):Lerp(follow, smooth(0, handTime, now - orbitAt))
				fov = lerp(fov, Config.Camera.Fov, smooth(0, handTime, now - orbitAt))
			end
			turnBy = Vector2.zero
			-- out of the floor and walls: in at once, easing back out (a big fish's is far back, and has the gate's arch
			-- between for a moment: left there, over the dock's floor anyway, and not cut in to the rider's back)
			-- (from the rider, on a fish: its middle may be in the seabed)
			local anchor = diver + UP * (if p.mounted then 0.6 else p.centreUp)
			local arm = view.Position - anchor
			local through = t < p.clearTo
			local hit = if arm.Magnitude > 0.1 and not through
				then workspace:Raycast(anchor, arm, cameraParams)
				else nil
			local free = if hit
				then math.max(0, (hit.Position - anchor).Magnitude - Config.Camera.WallGap) / arm.Magnitude
				else 1
			if heldAt or free < reach then
				reach = free
			else
				reach = lerp(reach, free, Ease.alpha(6, dt))
			end
			if reach < 0.999 then
				view = CFrame.new(anchor + arm * reach) * view.Rotation
			end
			-- the shakes (on the dock they are ours to play; in the water the riding camera's view has them already,
			-- and theirs is the clock: nothing is run on twice)
			view *= Shake.update(if State.inWater() then 0 else dt)
			-- the hand-over: once under the water and the riding camera's view is under its line too (or the player
			-- took the view, or there will be no hop to wait for). (When that is varies by about 0.6 s: the riding
			-- camera takes up our view as the server says Free, and its own height then lands within a stud of its
			-- line, under it at once or ridden down by its ceiling over Camera.SurfaceTime. Following the root, the
			-- film no longer shows the wait.)
			if live and not handAt and not heldAt then
				local ready = took
					or (
						t >= p.tFollow
						and (
							live.Position.Y <= RideController.waterLine() + 0.05
							or (not body and now - bodyGoneAt > 0.6)
							or t > p.tUnder + p.sink + 1.5
							or (p.aloft and State.Mode == "Riding")
						)
					)
				if ready then
					handAt = now
					event("handover", { live = live.Position.Y })
				end
			end
			local handed = false
			blendSeen = 0
			if handAt and live then
				local w = smooth(0, if took then handTime * 0.6 else handTime, now - handAt)
				view = view:Lerp(live, w)
				fov = lerp(fov, liveFov, w)
				handed = w >= 1
				blendSeen = w
			end
			liveSeen = if live then live.Position else nil
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = view
			camera.FieldOfView = fov
			-- through the surface: a few bubbles by the lens
			local y = view.Position.Y
			if camY > p.surface and y <= p.surface and not heldAt then
				Fx.burstKept(view.Position + view.LookVector * 1.5, 14, 2.5)
			end
			camY = y
			if handed then
				releaseCamera("handed")
			elseif not heldAt and t > p.tUnder + math.max(Config.Dive.LeapHold, 0.1) + 3 and not State.inWater() then
				releaseCamera("timeout")
			end
		end
	end
	-- the log (test hook)
	if root and t ~= lastFrameT and #frames < 900 then
		lastFrameT = t
		local cf = root.CFrame
		table.insert(frames, {
			t = t,
			pos = root.Position,
			tilt = math.deg(math.atan2(-cf.LookVector.Y, cf.UpVector.Y)),
			state = State.Mode,
			cam = camera.CFrame.Position,
			fov = camera.FieldOfView,
			body = body,
			live = if filming then liveSeen else nil,
			blend = if filming then blendSeen else 1,
		})
	end
	-- over: the body, the pose and the camera all let go
	if not body and not filming and not posing and not heldAt then
		plan = nil
		carryFrom = nil
	end
end

-- Each step, guarded: an error lets everything go cleanly and turns the leap off until the next join
local function guarded(what: string, f: (number) -> (), dt: number)
	if broken then
		return
	end
	local ok, problem = pcall(f, dt)
	if not ok then
		broken = true
		warn(`[DiveController] {what} failed, the leap is off until you rejoin: {problem}`)
		pcall(releaseAll, "error")
	end
end

-- The camera's rays leave out every character, the camera and the lane's props, as the riding camera's do (looked
-- up again now and then while a film runs)
local cameraFilteredAt = -math.huge
local function cameraRays()
	local now = os.clock()
	if now - cameraFilteredAt < 1 then
		return
	end
	cameraFilteredAt = now
	local skip: { Instance } = { camera }
	for _, player in everyone do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	local map = workspace:FindFirstChild("ClaudeBlockout")
	local lane = map and map:FindFirstChild("Lane")
	local props = lane and lane:FindFirstChild("Props")
	if props then
		table.insert(skip, props)
	end
	cameraParams.FilterDescendantsInstances = skip
end

local function cameraStep(dt: number)
	if filming then
		cameraRays()
		-- the stick counts as looking too (400 a second, pushed right over)
		if stick.Magnitude > 0 then
			lookMoved += 400 * stick.Magnitude * dt
			turnBy += Vector2.new(-stick.X, stick.Y) * (Config.Camera.StickSensitivity * dt)
			local now = UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)
			for _, input in now do
				-- (its letting go can come while nothing here listens)
				if input.KeyCode == Enum.KeyCode.Thumbstick2 and input.Position.Magnitude < 0.2 then
					stick = Vector2.zero
				end
			end
		end
		if not took and not heldAt and lookMoved >= Config.Dive.LeapLookOff then
			-- the player looks round: the view is theirs. In the water the riding camera has it at once (eased); on the
			-- dock the film turns into a camera following us round, turned by them, until the water
			took = true
			event("took", {})
			if State.inWater() then
				handAt = os.clock()
			else
				orbit = true
				orbitFrom = camera.CFrame
				orbitAt = os.clock()
				local look = camera.CFrame.LookVector
				orbitYaw, orbitPitch = yawOf(look), math.asin(math.clamp(look.Y, -1, 1))
				local _, root = State.character()
				orbitDistance = if root then (camera.CFrame.Position - root.Position).Magnitude else 12
			end
		end
	end
	cameraFrame(dt)
end

----------------------------------------------------------------------------------------------------------------------
-- Hooks for other controllers

local function poseNow(player: Player): (number?, number, boolean)
	if player == State.Player then
		local p = plan
		if posing and p then
			return ownPhase, ownTuck, p.mounted
		end
		return nil, 0, false
	end
	if Config.Dive.Leap <= 0 or broken then
		return nil, 0, false
	end
	local now = os.clock()
	local cached = seen[player]
	if cached and now - cached.at < 0.004 then
		return cached.phase, cached.tuck, cached.mounted
	end
	local phase, tuck, mounted = otherPhase(player)
	local leapAt = if phase and mounted then now elseif cached then cached.leapAt else -math.huge
	seen[player] = { at = now, phase = phase, tuck = tuck, mounted = mounted, leapAt = leapAt }
	return phase, tuck, mounted
end

-- The dive's pose for that player now (AnimController, through State.LeapPose): its phase (0 to 1 the crouch, 1 to 2
-- the air, 2 to 3 under the water), the somersault's tuck (0 to 1), and whether it is the leap on the ride fish (the
-- rider seated on it: Config.Dive.LeapMounted); nil when they are not leaping. Guarded as the steps are: an error turns
-- the leap off, and every pose goes on as it was
function DiveController.poseOf(player: Player): (number?, number, boolean)
	if broken then
		return nil, 0, false
	end
	local ok, phase, tuck, mounted = pcall(poseNow, player)
	if not ok then
		broken = true
		warn(`[DiveController] the pose failed, the leap is off until you rejoin: {phase}`)
		pcall(releaseAll, "error")
		return nil, 0, false
	end
	return phase, tuck, mounted
end

-- The last dive's last frame as it let everything go at once (a hop or a ride takes over bit by bit instead), or nil.
-- For the submarine: its trip takes the player on the frame State.Mode is first "Carried", and this is where the dive
-- left them and the camera
function DiveController.handOver(): HandOver?
	return lastHand
end

-- The submarine's air hop (SubController): the rider jumps off in the air, so the dive lets go of the body, the camera and
-- the pose at once
function DiveController.letGo(why: string)
	if plan and not heldAt then
		releaseAll(why)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Test hooks

-- Where a dive from the lip begins, the same every time: walked out from the dock's spawn along its look until there
-- is open water under us, and back from that edge a little; at a standing root's height
local function lipStart(): (Vector3?, number, Vector3)
	local dock = dockFrame()
	local _, root, humanoid = State.character()
	if not dock then
		return nil, 0, Vector3.zero
	end
	local out = (dock.LookVector * FLAT).Unit
	local height = 3
	if humanoid and root and humanoid.RigType == Enum.HumanoidRigType.R15 then
		height = humanoid.HipHeight + root.Size.Y / 2
	elseif humanoid and root and State.Player:GetAttribute("LandMounted") == true then
		-- (an R6 rider on the ride fish: its hip height is raised by the fish's depth, over the legs)
		height = humanoid.HipHeight + root.Size.Y / 2 + 2
	end
	local from = dock.Position + UP * 4
	local floor: number? = nil
	for step = 0, 400 do
		local at = from + out * step
		local top = groundUnder(at)
		if not top then
			if not floor then
				return nil, 0, out
			end
			local lip = from + out * math.max(step - 3, 0)
			return Vector3.new(lip.X, floor + height, lip.Z), floor, out
		end
		floor = top
	end
	return nil, 0, out
end

-- Test hook: only the Studio checks call this (tools/studio/dive_leap_check.py). Begins a dive from where the
-- character stands, straight out from the dock (as if run at the water). True if it began.
function DiveController.start(): boolean
	if plan then
		releaseAll("restart")
	end
	broken, splashBroken = false, false
	armed = true
	tryStart(true)
	return plan ~= nil
end

-- Test hook: only the Studio checks call this (tools/studio/dive_leap_check.py). Holds the whole dive at dive time
-- `t` (the arc, the tilt, the pose, the camera and the splash as they are then), begun at the lip, the same every
-- time; `leaveCamera` leaves the camera alone (for a director's camera). Again with another t to move it; nil to let
-- go. True if it is held. On the ride fish on land, the fish's own dive (Config.Dive.LeapMounted); held under WaterY
-- the server takes the land fish away, as it would for a real dive.
function DiveController.hold(t: number?, leaveCamera: boolean?): boolean
	if t == nil then
		if plan then
			releaseAll("held off")
		end
		return false
	end
	if plan and heldAt then
		heldAt = t
		if leaveCamera and filming then
			releaseCamera("held off")
		end
		return true
	end
	if plan then
		releaseAll("restart")
	end
	broken, splashBroken = false, false
	local character, root = State.character()
	local start, floor, out = lipStart()
	if not character or not root or not start then
		return false
	end
	local fish: Fish? = nil
	if State.Player:GetAttribute("LandMounted") == true and Config.Dive.LeapMounted > 0 then
		fish = fishOf(State.Player, root)
		if not fish then
			return false
		end
	end
	local behind = start - out * Config.Camera.Distance + UP * Config.Camera.Height
	local p = makePlan(start, floor, out, yawOf(out), 16, true, CFrame.lookAt(behind, start), Config.Camera.Fov, fish)
	if not p then
		return false
	end
	-- (the same side every time)
	if p.side ~= 1 then
		p.side = 1
		placeCamera(p)
	end
	begin(p, character, t, leaveCamera)
	return true
end

-- Test hook: only the Studio checks call this (tools/studio/dive_leap_check.py). The last dive's log: a frame each
-- render frame (dive time, root, tilt, our mode, camera, view width, whether the dive moved the body, the riding
-- camera's view that frame as the film read it and how far the hand-over had gone, 1 once the film is not the view)
-- and its moments (start, top, entry, hop, release, handover, camera, took), with the plan's numbers and the splashes'.
function DiveController.log(): { [string]: any }
	local p = plan
	return {
		frames = frames,
		events = events,
		active = p ~= nil,
		held = heldAt,
		body = body,
		filming = filming,
		broken = broken,
		splash = Splash.stats(),
		plan = if p
			then {
				start = p.start,
				takeoff = p.takeoff,
				entry = p.entry,
				tEntry = p.tEntry,
				tTop = p.tTop,
				tFollow = p.tFollow,
				side = p.side,
				speed = p.entryVelocity.Magnitude,
				angle = -pathAngle(p, 1),
				sinkLength = p.sinkLength,
				mounted = p.mounted,
				scale = p.scale,
				camScale = p.camScale,
				high = p.a * p.a / (4 * p.c),
				far = p.far,
				air = p.air,
				entryTilt = p.entryTilt,
				tUnder = p.tUnder,
				tNose = p.tNose,
				clear = p.clear,
				clearTo = p.clearTo,
				aloft = p.aloft,
				edge = p.edge,
				passed = table.clone(whyNot), -- why each arc before this one was passed over
			}
			else nil,
		whyNot = table.clone(whyNot),
	}
end

-- Test hook: only the checks call this (tools/dive/fish_dive_check.luau, offline in Lune). The plan a dive from
-- `start` would get, without beginning it: nil and why not, or the plan, why each arc before it was passed over, and
-- the dive's own sums at any dive time (`frameAt`: the root; `viewAt`: the film's view and its width, with the body
-- on the plan's path). `box`: the ride fish's box in the root's own space, its low and high corners (nil: a diver)
function DiveController.planOf(
	start: Vector3,
	ground: number,
	heading: Vector3,
	speed: number,
	crouch: boolean,
	camFrom: CFrame,
	camFov: number,
	box: { low: Vector3, high: Vector3 }?
): ({ [string]: any }?, { string }, { [string]: any }?)
	local fish = if box then fishFrom(box.low, box.high) else nil
	local p = makePlan(start, ground, heading, yawOf(heading), speed, crouch, camFrom, camFov, fish)
	local why = table.clone(whyNot)
	if not p then
		return nil, why, nil
	end
	local made: Plan = p
	return made :: any,
		why,
		{
			fish = fish,
			frameAt = function(t: number): CFrame
				return frameAt(made, t)
			end,
			tiltAt = function(t: number): number
				return tiltAt(made, t)
			end,
			viewAt = function(t: number): (CFrame, number)
				local at = posAt(made, t)
				return filmAt(made, t, at, at)
			end,
		}
end

-- Test hook: only the Studio checks call this (tools/studio/dive_leap_check.py). Empties the last dive's log (not a
-- running dive's), so a run without a dive does not report the one before.
function DiveController.clearLog()
	if not plan then
		table.clear(frames)
		table.clear(events)
		lastFrameT = -1
	end
end

-- Test hook: only the Studio checks call this (tools/studio/dive_leap_check.py). As if the player moved the mouse
-- (looking round) by `moved` pixels while the film runs: what InputChanged adds up.
function DiveController.pretendLook(moved: Vector2)
	if not filming or heldAt then
		return
	end
	lookMoved += moved.Magnitude
	turnBy += Vector2.new(-moved.X, -moved.Y) * Config.Camera.MouseSensitivity
end

----------------------------------------------------------------------------------------------------------------------
-- Setup

function DiveController.Init()
	everyone = Players:GetPlayers()
	State.LeapPose = DiveController.poseOf
	AnimController.LandHook = swimHook(AnimController.LandHook)
end

function DiveController.Start()
	Players.PlayerAdded:Connect(function()
		everyone = Players:GetPlayers()
	end)
	Players.PlayerRemoving:Connect(function(player)
		seen[player] = nil
		task.defer(function()
			everyone = Players:GetPlayers()
		end)
	end)
	State.Player.CharacterAdded:Connect(function()
		if plan then
			releaseAll("respawn")
		end
		armed = true
	end)
	-- the player looking round while the film runs: once it adds up to LeapLookOff, the view is theirs
	UserInputService.InputChanged:Connect(function(input: InputObject, processed: boolean)
		if not filming or heldAt then
			return
		end
		local c = Config.Camera
		local moved = Vector2.zero
		local sensitivity = c.MouseSensitivity
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local looking = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
				or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
				or (State.Mode == "Jumping" and c.AirMouseLook > 0)
			if looking then
				moved = Vector2.new(input.Delta.X, input.Delta.Y)
			end
		elseif input.UserInputType == Enum.UserInputType.Touch and not processed then
			moved = Vector2.new(input.Delta.X, input.Delta.Y)
			sensitivity = c.TouchSensitivity
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			local v = Vector2.new(input.Position.X, input.Position.Y)
			stick = if v.Magnitude > 0.2 then v else Vector2.zero
		end
		if moved.Magnitude > 0 then
			lookMoved += moved.Magnitude
			turnBy += Vector2.new(-moved.X, -moved.Y) * sensitivity
		end
	end)
	RunService:BindToRenderStep("DiveBody", Enum.RenderPriority.Camera.Value - 4, function(dt: number)
		if broken then
			-- (the leap is off, but the splashes on screen as it broke still play out and go)
			if not splashBroken then
				local ok, problem = pcall(Splash.step)
				if not ok then
					splashBroken = true
					warn(`[DiveController] the splashes' step failed: {problem}`)
				end
			end
		else
			guarded("the body's step", bodyFrame, dt)
		end
	end)
	RunService:BindToRenderStep("DiveCamera", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
		if plan then
			guarded("the camera's step", cameraStep, dt)
		end
	end)
end

return DiveController
