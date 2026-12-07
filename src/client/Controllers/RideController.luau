--!strict
-- Riding on the client: steering the fish we own (the server hands us its network ownership on mount), the speed-up,
-- coasting the fish we just left (it stays ours for Switch.HandBack seconds, so it swims off without a hitch), floating
-- while off a fish, and the camera for everything underwater.
-- Steering: we always go forward. A and D (or the stick's sideways) turn the way we go directly, and the view by as
-- much; a look (a drag, a stick, the mouse in the hop) is followed by the way we go (Ride.CameraSteer), and the key
-- against that look holds our line with the view left on the fish's side. The same on a
-- fish, in the hop off it (JumpController) and floating: RideController.steer. W and S do nothing; a ridden fish
-- follows the lane down at the herd's height above the floor by itself.
-- The camera follows our own character (so leaving a fish and landing on one never cut), behind the way we are going.
-- Everything it does goes through a critically damped spring (Lib/Spring): where it looks from, its turn and tilt, its
-- distance, its field of view; so riding, the hop, the pull-in and the landing run into each other with no snap. The
-- player's look wins (Hugo, 2026-11-11): a right mouse drag, a touch drag or a gamepad's right stick looks round, in
-- the hop the mouse aims freely (that look is the lock-on's aim, Lib/Lock), and the view stays where it is put: nothing
-- pulls it behind the fish after a landing or tilts it in the hop. Left alone for Camera.LookBack seconds it drifts
-- back behind us, gently (Camera.AutoRecentre). The field of view widens with speed; the pull-in's zoom, the landing's
-- snap, its jolt and its shake (RideController.shake) sit on top, and the drowning's shot is eased to.
-- Fish don't collide with the map: Lib/Course keeps the one we ride out of the floor, the walls and the air. Running
-- into something solid is the server's call ("Crashed": Config.Crash, Config.Props): we lose speed for a moment.
-- The landing's slow-down (Config.Ride.Startle...; Hugo, 2026-11-12): a fish we LAND on slows for a
-- moment, never stopping, then eases back to its speed. It is this fish's speed curve, nothing else: no force is
-- added, and the limits on its force and torque (Lib/FishModel) are what they were.
-- Angry mode (Config.Angry; Hugo, 2026-11-12): while the server says the fish under us is angry (its "Angry"
-- attribute: the meter in its red part, or a fish too strong), its speed is also times its angry style's curve
-- (Shared/AngryStyles: a steady drag, a stutter, a surge and stall, ...), eased in and out. Only the speed: A and D,
-- the look and the hop are what they were. The style's stand-in motion is one marked block in `drive`.
-- The passive archetypes (Config.Archetype; docs/design/archetypes.md), the rider's side of them: a burst of speed the
-- server gave us for a bite or a smashed prop (RideController.boost: on top of the speed's curve, like a crash's
-- slow-down), a Fast fish's launch as it recovers from the landing's slow-down, and the stand-in motion for a bite
-- and a smash (one marked block in `drive`). Steering and the hop are untouched by all of it.
-- Every fish has its own speed (Config.speedOf: its species' own number in Config.FishStats, spread round its home
-- land's pace, times Speed.Ride, and its variant).
-- The camera stays underwater once we have dived (Config.Camera.Submerge...), until the dock or a respawn.
-- In this file, in order:
--   Ride state: the steering, the speed's moments, the coasting fish, floating and the camera's springs
--   Steering: the move keys, A and D, and the way we go on a fish, in the hop and floating
--   Hooks for other controllers: the ridden speed, shakes, the stun and the lean
--   Float forces: the push and turn that hold us up while off a fish
--   Mounting: taking over the fish the server gave us
--   Speed moments: the landing slow-down, angry mode, bursts and a Fast fish's launch
--   Driving the fish: each frame's speed, height, wild ride, wall ride and turn
--   Leaving a fish: the coast, the leave, the rejoin and floating
--   The camera: where it looks from, kept under the surface and out of walls
--   Dock view and the frame step: facing the water, then everything run in order each frame
--   Setup: the server's state, its messages and the look input
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AngryStyles = require(ReplicatedStorage.Shared.AngryStyles)
local Config = require(ReplicatedStorage.Shared.Config)
local Ease = require(ReplicatedStorage.Shared.Ease)
local PropFolders = require(ReplicatedStorage.Shared.PropFolders)
local Net = require(ReplicatedStorage.Shared.Net)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Course = require(script.Parent.Parent.Lib.Course)
local Feel = require(script.Parent.Parent.Lib.Feel)
local Shake = require(script.Parent.Parent.Lib.Shake)
local Spring = require(script.Parent.Parent.Lib.Spring)
local State = require(script.Parent.Parent.Lib.State)
local WallRide = require(script.Parent.Parent.Lib.WallRide)

local RideController = {}

----------------------------------------------------------------------------------------------------------------------
-- Ride state: the steering, the speed's moments, the coasting fish, floating and the camera's springs

local controls: any = nil
local camera = workspace.CurrentCamera

-- riding
local yaw, pitch, roll = 0, 0, 0
local turnNow = 0 -- how fast A and D are turning us now, radians a second (eased in and out)
local turned = 0 -- and by how much this frame: the camera turns by as much
local keyNow = 0 -- the plain way (Ride.CameraSteer 2): A and D now, -1 to 1 (eased in and out)
local steerRate = 0 -- how fast the way we are going is really turning, radians a second (eased): the bank follows it
local lastMode = "Dock"
local startSpeed = 0
local rideType: Config.FishType? = nil
-- how far under the ridden fish's root its belly reaches (its box, upright, from the mount): a big fish is held this
-- much higher off the floor, so a Colossal's body and its rider never ride through the seabed (Spawn.Belly, as the herd)
local rideBelly = 0
local startled = false -- this ride began with a landing: the fish slows for a moment (Ride.Startle)
local bolted = false -- and it is picking its speed up again (its kick to the view is given once)
local angry = false -- the server says the fish under us is angry (Config.Angry),
local angryAt = 0 -- since this os.clock(),
local angryIn = 0 -- and how far its slow-down is in, 0 to 1 (eased in and out)
local crashAt = -math.huge -- os.clock() of the last crash or smashed prop,
local crashSlow = 1 -- and the share of our speed it left us (it comes back over Crash.Recover)
-- stunned against a prop (Config.Props.Stun; PropController calls RideController.stun): when, how long we are held,
-- how long the speed takes to come back after that, and the share of our speed we are held at
local stunAt = -math.huge
local stunHold, stunRecover, stunSlow = 0, 0, 1
-- the wild ride's rise, fall and weave: where in their rhythms this machine's rider starts (Config.Wild)
local wildSeed = math.random() * 100
local boostAt = -math.huge -- os.clock() of the last burst of speed (a bite's, a smashed prop's: Config.Archetype),
local boostBy = 1 -- how many times our speed it is,
local boostTime = 0 -- and for how long (it fades over the last third: Config.burstShare)
local actAt = -math.huge -- os.clock() of the last bite or smash, for the stand-in motion,
local actKind = "" -- and which: "Eat" or "Smash"
local wall = WallRide.new() -- the wall ride of the fish under us (Config.Wall)

-- the fish we just left, coasting on its heading to idle until the server takes it back
type Coast = { Fish: Model, At: number, Speed: number, Look: Vector3, Idle: number }
local coasting: Coast? = nil

-- the sandbox's reset is seating us: the fish we hold ourselves on until the server joins us to it, and since when
local seating: Model? = nil
local seatingAt = 0
local seatingTold = false
-- seconds we sit on the saddle ourselves before telling the server: long enough for the server to have seen us arrive
-- there (at 0.15 it had not, and refused 14 seats of 16; at 0.6 none)
local SEAT_HOLD = 0.4

-- floating
local floatVelocity: LinearVelocity? = nil
local floatTurn: AlignOrientation? = nil

-- the fish a jump has just left, and its weld (switched off here at once; the server takes it away a moment later)
local leftFish: Model? = nil
local leftWeld: Weld? = nil

-- camera: what it is asked for (camYaw, camPitch, the zoom), and what it shows, each on a spring
local camYaw, camPitch = 0, math.rad(Config.Camera.RestPitch)
local shownYaw, shownPitch = 0, math.rad(Config.Camera.RestPitch)
local yawSpeed, pitchSpeed = 0, 0
local camPosition: Vector3? = nil
local camFocus: Vector3? = nil
local focusSpeed = Vector3.zero
local zoom = Config.Camera.Distance
local zoomScale, zoomSpeed = 1, 0 -- the hop sits a little further back
local reach, reachSpeed = 1, 0 -- how much of its distance the camera has, with a wall behind it
local fovEased, fovSpeed = Config.Camera.Fov, 0 -- the field of view before the punch
local kickAt, kickSpeed = 0, 0 -- the landing's jolt: the camera's height off true, on a spring
local airAt = -math.huge -- os.clock() the hop began
local lookedAt = -math.huge -- os.clock() the player last looked round themselves
-- the tilt this one hop rests at, radians, in place of Jump.CameraPitch (the dive-in's plunge; nil: the usual)
local hopPitch: number? = nil
local rightHeld = false
local stick = Vector2.zero -- a gamepad's right stick
local wasScripted = false
local cameraParams = RaycastParams.new() -- for keeping the camera out of the floor and walls
cameraParams.FilterType = Enum.RaycastFilterType.Exclude
cameraParams.RespectCanCollide = true
local cameraProps = -1 -- the version of the map's breakable props (Shared/PropFolders) the camera's rule leaves out
local cameraFor: Model? = nil -- the character those rays skip
local deathBlend = 0 -- 0 to 1, how far the camera has turned to look at a death shot's focus
local submerged = false -- we have dived: the camera stays under the surface until the dock or a respawn
local surfaced = false -- floating at the surface ourselves, over the water's lit sheet: the camera is kept above the water
local heldBy = 0 -- how far the ceiling or the floor has the camera off where its arm would put it, studs (eased as they let go)
local heldHow, heldOver, heldAt = 0, 0, 0 -- which line holds it (1 the ceiling, 2 the floor), and what the last one left, running out
local lineFrom, lineAt = 0, 0 -- where the ceiling or the floor set off from, and when
local floorLine = 0 -- the lowest the camera may be then (it comes up to its line from where the camera was)
local ceiling = 0 -- the highest the camera may be now (it comes down to the surface's line from where the camera was)

----------------------------------------------------------------------------------------------------------------------
-- Steering: the move keys, A and D, and the way we go on a fish, in the hop and floating

-- (Studio only: keys a scripted check holds, RideController.testKeys; nil: the real ones)
local testKeys: Vector3? = nil
-- (and a look it holds: the camera's yaw and pitch, radians, RideController.testLook; nil: the player's)
local testLook: Vector2? = nil

-- The move stick or keys: X is right, Z is back (W is -Z)
function RideController.moveVector(): Vector3
	if testKeys then
		return Vector3.new(testKeys.X, 0, 0)
	end
	if UserInputService:GetFocusedTextBox() then
		return Vector3.zero
	end
	-- Read the lateral keys before PlayerModule can normalize W+A into a weaker turn.
	if UserInputService.KeyboardEnabled then
		local x = (if UserInputService:IsKeyDown(Enum.KeyCode.D) then 1 else 0)
			- (if UserInputService:IsKeyDown(Enum.KeyCode.A) then 1 else 0)
		if x ~= 0 or UserInputService:GetLastInputType() == Enum.UserInputType.Keyboard then
			return Vector3.new(x, 0, 0)
		end
	end
	local lastInput = UserInputService:GetLastInputType()
	if controls and (lastInput == Enum.UserInputType.Touch or string.match(lastInput.Name, "^Gamepad")) then
		local ok, v = pcall(controls.GetMoveVector, controls)
		if ok and typeof(v) == "Vector3" then
			return Vector3.new(v.X, 0, 0)
		end
	end
	return Vector3.zero
end

-- W and S, or the stick forward and back: 1 is W, -1 is S (only the hop's view uses it: Jump.AirFov*)
function RideController.moveAhead(): number
	if testKeys then
		return -testKeys.Z
	end
	if UserInputService:GetFocusedTextBox() then
		return 0
	end
	if UserInputService.KeyboardEnabled then
		local z = (if UserInputService:IsKeyDown(Enum.KeyCode.W) then 1 else 0)
			- (if UserInputService:IsKeyDown(Enum.KeyCode.S) then 1 else 0)
		if z ~= 0 or UserInputService:GetLastInputType() == Enum.UserInputType.Keyboard then
			return z
		end
	end
	local lastInput = UserInputService:GetLastInputType()
	if controls and (lastInput == Enum.UserInputType.Touch or string.match(lastInput.Name, "^Gamepad")) then
		local ok, v = pcall(controls.GetMoveVector, controls)
		if ok and typeof(v) == "Vector3" then
			return math.clamp(-v.Z, -1, 1)
		end
	end
	return 0
end

-- For a scripted check in Studio: hold these keys (x: D is 1, A is -1; ahead: W is 1, S is -1); nil lets go
-- (Studio only: hold the view this many degrees round from where it looks now, at this pitch; nil lets go)
function RideController.testLook(yawOff: number?, pitchDeg: number?)
	testLook = if RunService:IsStudio() and yawOff
		then Vector2.new(camYaw + math.rad(yawOff), math.rad(pitchDeg or Config.Jump.CameraPitch))
		else nil
end

function RideController.testKeys(x: number?, ahead: number?)
	testKeys = if RunService:IsStudio() and x then Vector3.new(x, 0, -(ahead or 0)) else nil
end

-- A and D, this frame: the turn to add to the way we are going (radians), the same on a fish, in the swim and
-- floating. It comes in and stops over a moment (Ride.TurnEase), and the camera turns by as much.
function RideController.turn(dt: number): number
	local r = Config.Ride
	local want = -RideController.moveVector().X * math.rad(r.YawRate)
	turnNow = Ease.lerp(turnNow, want, Ease.alpha(r.TurnEase, dt))
	turned += turnNow * dt
	return turnNow * dt
end

-- The way we are going, a frame on: `now` is it this frame (radians), and the new one comes back. A and D turn it
-- directly, and the view by as much (Hugo, 2026-11-12: until then they turned only the view and the way we go chased
-- it, a second lag on top of the key's own ease, so a turn began late and ran on after the key was let go). With
-- Ride.CameraSteer on (the reference, and the user after playing, 2026-11-11) it also comes round to where the camera
-- looks, no faster than Ride.SteerRate: a drag, a stick or the mouse in the hop turn the view, and the fish, the hop
-- and the float all follow it. With it off, only A and D turn us (Movement v3.1).
--
-- Two pulls, added (the user, 2026-11-16: "you should be able to turn the camera and see the side of your fish, it will
-- still turn you toward that direction but you should have the freedom to do that if you're counteracting the direction
-- of turning with a direction key"): the look pulls the way we go round to it, and a key turns it. A key held AGAINST
-- the look's pull is spent on that pull first: with the look far to one side and the other key held, the two cancel, we
-- hold our line and the view stays where it was put, on the fish's side. Only what is left of the key turns us, and
-- the view by as much. On a fish the look pulls no harder than a key at full press (Ride.LookRate), so one key holds
-- it; until this the way we went came round at 220 degrees a second and a key turned the view with it, so the side of
-- the fish was never in view for longer than a moment.
--
-- The plain way (Ride.CameraSteer 2; the user, 2026-11-16, on the two pulls above: "too intentionally coded ... in
-- ride a dino I think the movement is more simple and this feature comes from a byproduct of how it was coded"). It is
-- how any Roblox character moves: the keys mean a direction as the camera sees it. No key is forward, where the
-- camera looks; A and D are the camera's left and right (Ride.KeyAngle off its look); we turn to face that, no faster
-- than a fish turns. Nothing else. The camera is never touched by the keys and never pulls. What falls out of it:
-- turn the view and we come round to it; turn the view to our side and hold the key that points down our line, and we
-- hold the line with our side in view (the reference's side-on recording, 30 seconds of it); tap a key and we veer,
-- let go and we come back to the look.
local function steerPlain(now: number, dt: number, keyAngle: number?): number
	local r = Config.Ride
	local riding = State.Mode == "Riding"
	keyNow = Ease.lerp(keyNow, RideController.moveVector().X, Ease.alpha(r.TurnEase, dt))
	if math.abs(keyNow) > 0.05 then
		-- (a held key is the player steering: the view is not brought back behind us meanwhile)
		lookedAt = os.clock()
	end
	local wanted = camYaw - keyNow * math.rad(keyAngle or r.KeyAngle)
	local gap = math.atan2(math.sin(wanted - now), math.cos(wanted - now))
	local most = math.rad(if riding then r.LookRate else r.SteerRate) * dt
	local by = math.clamp(gap * Ease.alpha(if riding then r.LookEase else r.SteerEase, dt), -most, most)
	if riding and r.LandSteerTime > 0 then
		by *= Ease.smoothstep(0, r.LandSteerTime, os.clock() - State.MountedAt)
	end
	turnNow = 0
	steerRate = Ease.lerp(steerRate, by / math.max(dt, 1e-4), Ease.alpha(r.TurnEase, dt))
	return now + by
end

-- (`keyAngle`: how far off the camera's look A and D point, degrees, in place of Ride.KeyAngle: the hop's, Jump.AirKeyAngle)
function RideController.steer(now: number, dt: number, keyAngle: number?): number
	local r = Config.Ride
	if r.CameraSteer >= 2 then
		return steerPlain(now, dt, keyAngle)
	end
	turnNow = Ease.lerp(turnNow, -RideController.moveVector().X * math.rad(r.YawRate), Ease.alpha(r.TurnEase, dt))
	local key = turnNow * dt
	if r.CameraSteer <= 0 then
		turned += key
		steerRate = turnNow
		return now + key
	end
	local riding = State.Mode == "Riding"
	local view = camYaw + turned -- (key turns not yet given to camYaw: cameraStep takes them a moment later)
	local gap = math.atan2(math.sin(view - now), math.cos(view - now))
	local most = math.rad(if riding then r.LookRate else r.SteerRate) * dt
	local pull = math.clamp(gap * Ease.alpha(if riding then r.LookEase else r.SteerEase, dt), -most, most)
	-- just landed: the fish swims on the way it swam, and comes round to our look gently (Ride.LandSteerTime)
	if riding and r.LandSteerTime > 0 then
		pull *= Ease.smoothstep(0, r.LandSteerTime, os.clock() - State.MountedAt)
	end
	if key * pull < 0 then
		local spent = math.min(math.abs(key), math.abs(pull))
		key -= math.sign(key) * spent
		pull -= math.sign(pull) * spent
		-- (holding the view to one side this way is looking round: the view is not brought back behind us meanwhile)
		lookedAt = os.clock()
	end
	turned += key
	steerRate = Ease.lerp(steerRate, (key + pull) / math.max(dt, 1e-4), Ease.alpha(r.TurnEase, dt))
	return now + key + pull
end

-- Turns the view to a yaw and a pitch (radians), as a drag of the mouse would: for the sandbox and for tests driven by
-- script, which have no mouse. It counts as the player looking round.
-- (`hop`: this is the hop's own view, not the player's. The hop that is beginning rests at this tilt in place of
-- Jump.CameraPitch and gives it back at the landing, as any hop does; a touch of the mouse still takes over.)
function RideController.look(toYaw: number, toPitch: number, hop: boolean?)
	camYaw = toYaw
	camPitch = math.clamp(toPitch, math.rad(Config.Camera.PitchMin), math.rad(Config.Camera.PitchMax))
	if hop then
		hopPitch = camPitch
		lookedAt = -math.huge
	else
		lookedAt = os.clock()
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Hooks for other controllers: the ridden speed, shakes, the stun and the lean

-- This fish's own ridden speed now (its species, rarity, home land and variant; read live, so the sandbox's panel shows)
local function riddenSpeed(): number
	local fish = State.Fish
	if fish and rideType then
		return Config.riddenOf(fish, rideType)
	end
	return if rideType then Config.speedOf(rideType) else Config.Speed.Base
end

-- A plain shake: `size` is how far the camera is thrown, studs; `time` is this shake's own seconds to die away
-- (without it, Jump.LandShakeTime). Since 2026-11-16 the shakes are Lib/Shake's: they add up, where a new one used to
-- replace the old, and the moments with a character of their own ask Shake for it by name (Config.Shake.Presets).
function RideController.shake(size: number, time: number?)
	Shake.jolt(size, time)
end

-- Our fish has run into a prop it can't break (Config.Props.Stun): it is held at `slow` of its speed for `hold`
-- seconds and takes `recover` more to pick up again, with the crash's jolt and its shake at `shake`. Ours alone: we
-- steer the fish, and the server only ever minds a fish going too fast.
function RideController.stun(hold: number, recover: number, slow: number, shake: number)
	stunAt = os.clock()
	stunHold, stunRecover, stunSlow = math.max(hold, 0), math.max(recover, 0), math.clamp(slow, 0, 1)
	State.KickVelocity = Config.Crash.Kick * 2 * math.pi * Config.Jump.LandKickRate
	if shake > 0 then
		Shake.play("Crash", shake, if math.random() < 0.5 then -1 else 1)
	end
end

-- How far the shakes throw the camera now, studs (0: none running), so a small shake can leave a big one be
function RideController.shaking(): number
	return Shake.moving()
end

-- How hard we are turning, -1 to 1, for banking into it
function RideController.lean(): number
	return math.clamp(steerRate / math.rad(math.max(Config.Ride.YawRate, 1)), -1, 1)
end

----------------------------------------------------------------------------------------------------------------------
-- Float forces: the push and turn that hold us up while off a fish

local function clearFloat()
	if floatVelocity then
		floatVelocity:Destroy()
		floatVelocity = nil
	end
	if floatTurn then
		floatTurn:Destroy()
		floatTurn = nil
	end
end

local function ensureFloat(root: BasePart)
	if floatVelocity and floatVelocity.Parent == root then
		return
	end
	clearFloat()
	local attachment = root:FindFirstChild("RootAttachment") or root:FindFirstChild("RootRigAttachment")
	if not attachment or not attachment:IsA("Attachment") then
		local a = Instance.new("Attachment")
		a.Name = "FloatAttachment"
		a.Parent = root
		attachment = a
	end
	local v = Instance.new("LinearVelocity")
	v.Name = "Float"
	v.Attachment0 = attachment :: Attachment
	v.RelativeTo = Enum.ActuatorRelativeTo.World
	-- (a few times the character's weight, no more: a force in the millions is never needed, and forces without a
	-- sensible limit are what threw riders about at a mount: Lib/FishModel, 2026-11-12)
	v.MaxForce = root.AssemblyMass * workspace.Gravity * 4
	v.Parent = root
	local t = Instance.new("AlignOrientation")
	t.Name = "FloatTurn"
	t.Mode = Enum.OrientationAlignmentMode.OneAttachment
	t.Attachment0 = attachment :: Attachment
	t.MaxTorque = 2e4
	t.Responsiveness = 12
	t.Parent = root
	floatVelocity = v
	floatTurn = t
end

----------------------------------------------------------------------------------------------------------------------
-- Mounting: taking over the fish the server gave us

-- the yaw and pitch of a look vector, for CFrame.fromOrientation(pitch, yaw, 0)
local function anglesOf(look: Vector3): (number, number)
	return math.atan2(-look.X, -look.Z), math.asin(math.clamp(look.Y, -1, 1))
end

local function onMounted(fish: Model, landing: boolean?)
	if typeof(fish) ~= "Instance" or not fish:IsA("Model") then
		-- the fish hasn't reached us yet (the server's word came first): look for the one marked as ours
		task.spawn(function()
			for _ = 1, 30 do
				task.wait(0.1)
				if State.Fish or State.Player:GetAttribute("State") ~= "Riding" then
					return
				end
				local folder = workspace:FindFirstChild("Fish")
				for _, model in if folder then folder:GetChildren() else {} do
					if
						model:IsA("Model")
						and model.PrimaryPart
						and model:GetAttribute("Rider") == State.Player.UserId
					then
						RideController.mounted(model, landing)
						return
					end
				end
			end
		end)
		return
	end
	State.Fish = fish
	State.MountedAt = os.clock()
	local root = fish.PrimaryPart
	rideType = Config.FishById[fish:GetAttribute("FishType") :: string]
	rideBelly = 0
	if root then
		local box, size = fish:GetBoundingBox()
		local bottom = box.Position - box.UpVector * (size.Y / 2)
		rideBelly = math.max(0, (root.Position - bottom):Dot(box.UpVector))
	end
	if root then
		-- carry on exactly as it swam: no turn, no drop in speed, then the speed-up
		yaw, pitch = anglesOf(root.CFrame.LookVector)
		pitch = math.clamp(pitch, -math.rad(35), math.rad(35)) -- (a wild fish never noses further than this)
		-- (never more than the fish can swim: in the frame its body joins ours the engine can report a speed in the
		-- thousands, and the ride then carried on at that speed: riders were thrown 10,000 studs, 2026-11-12)
		local most = if rideType then Config.riddenOf(fish, rideType) else 100
		startSpeed = math.min(root.AssemblyLinearVelocity.Magnitude, most)
		if startSpeed ~= startSpeed then
			startSpeed = 0
		end
	end
	if coasting and coasting.Fish == fish then
		coasting = nil
	end
	leftFish = nil
	leftWeld = nil
	roll = 0
	startled = landing == true and Config.Ride.Startle > 0
	bolted = false
	angry = false
	angryIn = 0
	boostAt = -math.huge -- (a burst belongs to the fish that earned it)
	WallRide.reset(wall)
	actAt = -math.huge
	clearFloat()
	-- (no fish is stopped by a prop: Config.Props)
	Course.begin()
	State.setMode("Riding")
end

----------------------------------------------------------------------------------------------------------------------
-- Speed moments: the landing slow-down, angry mode, bursts and a Fast fish's launch

-- A startled fish's speed, `t` seconds after the landing: it never stops. It comes down to StartleSlow of its ridden
-- speed at the touch (a fish that was slower than that, a wild one at the herd's pace, comes up to it), stays there for
-- StartleHold, then eases back to full over StartleRecover.
local function startleSpeed(from: number, ridden: number, t: number): number
	local r = Config.Ride
	local slow = ridden * math.clamp(r.StartleSlow, 0, 1)
	if t < r.StartleHold then
		return Ease.lerp(from, slow, Ease.outQuad(t / math.max(r.StartleBrake, 0.01)))
	end
	return Ease.lerp(slow, ridden, Ease.smoothstep(0, math.max(r.StartleRecover, 0.01), t - r.StartleHold))
end

-- Angry mode, this frame: the share of its speed the fish under us keeps (1 when calm), and its style's stand-in
-- motion (nose, turn and roll, radians; zeros when calm or with Angry.Motion 0). The server's word is the fish's
-- "Angry" attribute; how far through its red part the meter is comes from our own Oxygen, as the server last said it.
local function angrySpeed(fish: Model, kind: Config.FishType, dt: number): (number, number, number, number)
	local a = Config.Angry
	local now = os.clock()
	local on = a.On ~= 0 and fish:GetAttribute("Angry") == true
	if on and not angry then
		angryAt = now
	end
	angry = on
	local step = dt / math.max(if on then a.EaseIn else a.EaseOut, 0.01)
	angryIn = math.clamp(angryIn + (if on then step else -step), 0, 1)
	if angryIn <= 0 then
		return 1, 0, 0, 0
	end
	local player = State.Player
	local heat = 1
	if RunService:IsStudio() and a.Test > 0 then
		heat = a.Test
	elseif player:GetAttribute("Strained") ~= true then
		local oxygen = player:GetAttribute("Oxygen")
		local max = player:GetAttribute("MaxOxygen")
		if type(oxygen) == "number" and type(max) == "number" then
			heat = Config.heat(oxygen, max, kind) -- (a Tank's red part starts lower)
		end
	end
	local style = AngryStyles.of(kind)
	local t = now - angryAt
	local blend = Ease.smoothstep(0, 1, angryIn)
	local share = Ease.lerp(1, AngryStyles.speed(style, t, heat, kind.Tier), blend)
	-- THE STAND-IN MOTION (Angry.Motion; see Shared/AngryStyles): a sine on the nose, the turn and the roll. Take this
	-- out, or set Angry.Motion to 0, when authored animations play by the fish's "AngryStyle" attribute instead.
	local nod, wag, rock = 0, 0, 0
	if a.Motion > 0 then
		local size = math.rad(math.min(a.Motion, 2) * blend)
		nod, wag, rock = AngryStyles.motion(style, t)
		nod, wag, rock = nod * size, wag * size, rock * size
	end
	return share, nod, wag, rock
end

-- A burst of speed for the fish under us, the server's reward for a bite ("Eat") or a smashed prop ("Smash"): `by`
-- times its speed for `time` seconds. A stronger burst still running is kept.
function RideController.boost(kind: string, by: number, time: number)
	local now = os.clock()
	local running = 1 + (boostBy - 1) * Config.burstShare(now - boostAt, boostTime)
	if by >= running then
		boostAt = now
		boostBy = math.max(by, 1)
		boostTime = math.max(time, 0.05)
	end
	actAt = now
	actKind = kind
end

-- The burst's share of our speed this frame (1: none), and how much of it is left, 0 to 1
local function boostNow(): (number, number)
	local t = os.clock() - boostAt
	local left = Config.burstShare(t, boostTime)
	if left <= 0 then
		return 1, 0
	end
	-- (it comes in over a moment: a shove, not a snap)
	left *= Ease.smoothstep(0, math.max(Config.ArchetypeFeel.BoostIn, 0.001), t)
	return 1 + (boostBy - 1) * left, left
end

-- A Fast fish's launch (Config.Archetype.Fast), `t` seconds after the landing's slow-down has been held: the share
-- on top of its speed. It comes in as the fish recovers, peaks at its burst (Config.surgeOf), and settles.
local function launchShare(kind: Config.FishType, t: number): number
	if t <= 0 or not Config.hasArchetype(kind, "Fast") then
		return 1
	end
	local r = Config.Ride
	local surge, surgeTime = Config.surgeOf(kind)
	local up = Ease.smoothstep(0, math.max(r.StartleRecover, 0.01), t)
	local down = Ease.smoothstep(surgeTime * 0.6, surgeTime * 1.4, t - r.StartleRecover)
	return 1 + (surge - 1) * up * (1 - down)
end

----------------------------------------------------------------------------------------------------------------------
-- Driving the fish: each frame's speed, height, wild ride, wall ride and turn

local function drive(dt: number)
	local fish = State.Fish
	local root = fish and fish.PrimaryPart
	if not fish or not root or not rideType then
		return
	end
	local swim = root:FindFirstChild("Swim") :: LinearVelocity?
	local turn = root:FindFirstChild("Turn") :: AlignOrientation?
	if not swim or not turn then
		return
	end
	local r = Config.Ride
	-- always forward, turning to where the camera looks (A and D turn the camera); with Ride.CameraSteer off, A and D only
	yaw = RideController.steer(yaw, dt)
	State.Heading = yaw
	local at = root.Position
	local floorY = Course.floor(at)
	local height = if floorY then at.Y - floorY else nil
	-- the herd's height here: lower in the shallows, where it leaves room above it for a jump
	local level = if floorY then math.min(Config.Herd.RideHeight, Config.herdTop(floorY)) else Config.Herd.RideHeight
	level += State.RideLift
	-- (never lower than its belly lets it: room under the belly as the herd keeps)
	local least = rideBelly + Config.Spawn.Belly
	level = math.max(level, least)
	if height then
		-- it follows the lane down by itself, settling at the herd's height above the floor
		local h = Config.Herd
		local want = math.clamp((level - height) * h.RideHeightGain, -h.RideHeightPitch, h.RideHeightPitch)
		pitch = Ease.lerp(pitch, math.rad(want), Ease.alpha(2.5, dt))
	else
		-- no floor known (off the map): level, never down
		pitch = Ease.lerp(pitch, 0, Ease.alpha(2, dt))
	end
	-- keep off the floor and under the surface
	if height and height < math.max(math.min(r.FloorClearance + 4, level - 1), least) and pitch < math.rad(6) then
		pitch = Ease.lerp(pitch, math.rad(10), Ease.alpha(6, dt))
	end
	if at.Y > Config.Oxygen.SurfaceY - r.Ceiling and pitch > 0 then
		pitch = Ease.lerp(pitch, math.rad(-6), Ease.alpha(6, dt))
	end
	pitch = math.clamp(pitch, -math.rad(r.MaxPitch), math.rad(r.MaxPitch))
	-- banking into the turn
	roll = Ease.lerp(roll, RideController.lean() * math.rad(r.Bank), Ease.alpha(r.BankEase, dt))

	local since = os.clock() - State.MountedAt
	local ridden = riddenSpeed()
	-- (the burst on getting on: Ride.Surge, a Fast fish's bigger and longer one)
	local surge, surgeTime = Config.surgeOf(rideType)
	local speed = if startled
		then startleSpeed(startSpeed, ridden, since)
		else Ease.rideSpeed(startSpeed, ridden, since, r.RampTime, surge, surgeTime)
	if startled and since >= r.StartleHold then
		-- a Fast fish doesn't just recover: it launches (Config.Archetype.Fast)
		local launch = launchShare(rideType, since - r.StartleHold)
		local fast = Config.hasArchetype(rideType, "Fast")
		speed *= launch
		-- it picks its speed up again: the view kicks a little wider once, and speed lines while it gathers speed
		if not bolted then
			bolted = true
			local af = Config.ArchetypeFeel
			State.FovPunch = Config.Feel.BoltFov + (if fast then af.LaunchFov else 0)
			Feel.sound(
				"Whoosh",
				Config.Feel.Whoosh * (if fast then 1.1 else 0.7),
				Config.Feel.WhooshPitch * (if fast then 1.1 else 0.8),
				if fast then 0.8 else 0.45
			)
			if fast then
				State.Launched:Fire()
			end
		end
		local gathering =
			math.sin(math.clamp((since - r.StartleHold) / math.max(r.StartleRecover, 0.01), 0, 1) * math.pi)
		if gathering > 0.05 then
			Feel.rush(Config.Feel.BoltLines * gathering)
		end
		if launch > 1.02 then
			Feel.rush(Config.ArchetypeFeel.LaunchLines * math.clamp((launch - 1) / math.max(surge - 1, 0.01), 0, 1))
		end
	end
	-- just run into something: slowed at once, picking up again
	local crashed = os.clock() - crashAt
	speed *= Ease.lerp(crashSlow, 1, Ease.smoothstep(0, math.max(Config.Crash.Recover, 0.01), crashed))
	-- stunned against a prop: held for a moment, then picking up again
	local stunned = os.clock() - stunAt
	if stunned < stunHold + stunRecover then
		local back = math.clamp((stunned - stunHold) / math.max(stunRecover, 0.01), 0, 1)
		speed *= Ease.lerp(stunSlow, 1, back * back * (3 - 2 * back))
	end
	-- The wild ride (Config.Wild; AnimController's fits, WildController's camera): the fish does not carry us on
	-- rails. Each stroke of its tail is a small push; a fit changes its speed for a moment (a bolt gathers and
	-- lunges, the others check it); and its line rises, falls and weaves a little (wildPitch and wildYaw, used
	-- below for the way it goes and the way it faces). All well inside what the server allows (Ride.SpeedSlack).
	local wd = Config.Wild
	local wildPitch, wildYaw = 0, 0
	if wd.Amount > 0 then
		local amount = math.min(wd.Amount, 2)
		local clock = os.clock()
		local going = math.clamp(speed / math.max(ridden, 1), 0, 1)
		wildPitch = math.rad(wd.Porpoise) * amount * going * math.sin(clock * 2 * math.pi * wd.PorpoiseRate + wildSeed)
		wildYaw = math.rad(wd.Weave) * amount * going * math.sin(clock * 2 * math.pi * wd.WeaveRate + wildSeed * 1.7)
		speed *= 1 + wd.BeatSurge * amount * math.sin(State.RideBeat)
		local fit = State.Fit
		if fit and fit.Fish == fish and wd.FitSpeed > 0 then
			local u = clock - fit.At
			local by = 0
			if fit.Kind == "bolt" then
				by = if u < 0.15
					then -0.2 * u / 0.15
					elseif u < 0.45 then Ease.lerp(-0.2, 0.14, (u - 0.15) / 0.3)
					elseif u < 1.5 then 0.14 * (1 - (u - 0.45) / 1.05)
					else 0
			elseif u < 0.9 then
				by = -0.12 * math.sin(math.pi * u / 0.9)
			end
			speed *= 1 + by * wd.FitSpeed * math.min(fit.Power, 1.3)
		end
	end
	-- angry (the meter in its red part, or a fish too strong): slowed in its own style's way
	local angryShare, nod, wag, rock = angrySpeed(fish, rideType, dt)
	speed *= angryShare
	-- a burst the server gave us (a Predator's bite, a Breaker's prop): on top of all of the above
	local boostShare, boostLeft = boostNow()
	speed *= boostShare
	if boostLeft > 0 then
		Feel.rush(Config.ArchetypeFeel.BoostLines * boostLeft)
	end
	-- THE STAND-IN MOTION for a bite and a smash (ArchetypeFeel.Motion): the nose lunges down and back on a bite, the
	-- body shudders side to side on a smash. Take this out, or set ArchetypeFeel.Motion to 0, when authored animations
	-- play by the fish's "Bite" and "Smash" attributes instead.
	local af = Config.ArchetypeFeel
	if af.Motion > 0 then
		local acted = os.clock() - actAt
		if actKind == "Eat" and acted < af.LungeTime then
			local u = acted / math.max(af.LungeTime, 0.01)
			nod -= math.rad(af.Lunge * math.min(af.Motion, 2)) * math.sin(math.pi * u) * (1 - u * 0.5)
		elseif actKind == "Smash" and acted < af.ShudderTime then
			local u = acted / math.max(af.ShudderTime, 0.01)
			rock += math.rad(af.Shudder * math.min(af.Motion, 2)) * math.sin(6 * math.pi * u) * (1 - u)
		end
	end
	-- The wall ride (Config.Wall, Lib/WallRide): steered at a wall or the lane's edge, the fish is turned along it
	-- from Wall.Look seconds ahead, so it curves along the wall without touching, and keeps its speed but for a share
	-- by how square on; dead straight in, it slows into the wall and rocks up it and back down.
	-- The way we steer (`yaw`) is untouched: steering off the wall is just steering.
	local size = Config.bodyOf(fish, rideType)
	local body = size.Z / 2 + 1
	local way, kept = WallRide.step(wall, at, yaw + wildYaw, speed, body, math.min(size.X / 2, body), dt, true)
	speed *= kept
	local swung = if wall.Swinging then 1 - wall.Slide else 0
	if swung > 0 then
		-- THE STAND-IN MOTION for the swing (Wall.SwingPitch): the nose goes up the wall and comes back down with it.
		-- Authored animations play by State.Wall ("Swing", "Slide") instead.
		local w = Config.Wall
		local most = math.max(w.SwingMost * 2 * math.pi * math.max(w.SwingRate, 0.05), 1)
		local nose = math.rad(w.SwingPitch) * math.clamp(wall.LiftSpeed / most * 2, -1, 1)
		pitch = Ease.lerp(pitch, nose, Ease.alpha(10, dt) * swung)
	elseif not wall.Swinging then
		-- (the swing is this fish's only while it is in one: off the wall its height is the herd's again)
		wall.Lift, wall.LiftSpeed = 0, 0
	end
	State.Wall = WallRide.state(wall)
	State.WallSide = if wall.Touch then (if wall.Lean >= 0 then 1 else -1) else 0
	roll += wall.Lean * math.rad(Config.Wall.Lean) * Ease.alpha(r.BankEase, dt)
	-- (the body turns with the way it really goes by as much as it slides along the wall: square on, in the swing,
	-- it faces the wall. Off a wall that way is the way we steer, so this is `yaw`.)
	local nose = pitch + wildPitch
	local heading =
		CFrame.fromOrientation(nose, Ease.lerpAngle(yaw + wildYaw, math.atan2(-way.X, -way.Z), wall.Slide), 0)
	-- the easing above is the soft part; this is the hard one: the fish can't be steered into the floor, a wall, a roof,
	-- the air or out of the lane, however the keys are held
	local wanted = way * (speed * math.cos(nose)) + Vector3.new(0, math.sin(nose) * speed, 0)
	if swung > 0 then
		wanted = Vector3.new(wanted.X, Ease.lerp(wanted.Y, wall.LiftSpeed, swung), wanted.Z)
	end
	local velocity = Course.clearVelocity(at, wanted, r.FloorClearance, body)
	swim.VectorVelocity = velocity
	if math.abs(velocity.Y - wanted.Y) > 1 and swung <= 0 then
		-- stopped from diving or climbing: the nose comes round to the way it is really going
		local truePitch = math.asin(math.clamp(velocity.Y / math.max(speed, 1), -1, 1))
		pitch = Ease.lerp(pitch, truePitch, Ease.alpha(8, dt))
	end
	-- (how tightly its body follows: ours while we drive it; the server's own copy, the herd's, is untouched)
	if turn.Responsiveness ~= r.Response then
		turn.Responsiveness = math.clamp(r.Response, 5, 200)
	end
	turn.CFrame = heading * CFrame.Angles(0, 0, roll)
	if nod ~= 0 or wag ~= 0 or rock ~= 0 then
		-- (the stand-in motion: the body only; the way we go, `heading`, is untouched)
		turn.CFrame *= CFrame.fromOrientation(nod, wag, rock)
	end
	State.Speed = speed
end

RideController.mounted = onMounted

----------------------------------------------------------------------------------------------------------------------
-- Leaving a fish: the coast, the leave, the rejoin and floating

-- Leaving a fish (a jump, the throw-off): it carries on along its heading, slowing to idle
function RideController.coast(fish: Model?)
	local root = fish and fish.PrimaryPart
	if not fish or not root then
		return
	end
	local kind = Config.FishById[fish:GetAttribute("FishType") :: string]
	coasting = {
		Fish = fish,
		At = os.clock(),
		Speed = root.AssemblyLinearVelocity.Magnitude,
		Look = root.CFrame.LookVector,
		Idle = if kind then Config.riddenOf(fish, kind) * Config.Herd.SpeedShare else 14,
	}
end

local function coast()
	local c = coasting
	if not c then
		return
	end
	local root = c.Fish.PrimaryPart
	local t = os.clock() - c.At
	local rider = c.Fish:GetAttribute("Rider")
	local taken = rider ~= 0 and rider ~= State.Player.UserId -- someone else is on it now
	if not root or not c.Fish.Parent or t > Config.Switch.HandBack or taken then
		coasting = nil
		return
	end
	local swim = root:FindFirstChild("Swim") :: LinearVelocity?
	local turn = root:FindFirstChild("Turn") :: AlignOrientation?
	if swim and turn then
		local level = Vector3.new(c.Look.X, c.Look.Y * (1 - Ease.smoothstep(0, 1.2, t)), c.Look.Z)
		local look = if level.Magnitude > 0.01 then level.Unit else c.Look
		local speed = Ease.lerp(c.Speed, c.Idle, Ease.smoothstep(0, Config.Ride.SlowDownTime, t))
		-- (kept out of the floor like the fish we ride: left in a dive, it would sink into it)
		Course.floor(root.Position)
		swim.VectorVelocity = Course.clearVelocity(root.Position, look * speed, Config.Ride.FloorClearance, 2)
		turn.CFrame = CFrame.lookAt(Vector3.zero, look)
	end
end

-- A jump leaves the fish at once on our side: it coasts, and its weld to us is switched off here, ahead of the server
function RideController.leave()
	local fish = State.Fish
	local root = fish and fish.PrimaryPart
	local weld = root and root:FindFirstChild("RideWeld")
	RideController.coast(fish)
	leftFish = fish
	leftWeld = nil
	if weld and weld:IsA("Weld") then
		weld.Enabled = false
		leftWeld = weld
	end
	State.Fish = nil
end

-- Carried somewhere else in one step (the portal: PortalController): `by` studs on, turned `turn` radians about the up
-- axis round `about`. The way we go and the camera's springs come with us, so the view arrives whole with us, with no
-- swoop across the map and no turn back to the old heading.
function RideController.carry(by: Vector3, turn: number?, about: Vector3?)
	local t = turn or 0
	local move = CFrame.new((about or Vector3.zero) + by)
		* CFrame.Angles(0, t, 0)
		* CFrame.new(-(about or Vector3.zero))
	if camFocus then
		camFocus = move * (camFocus :: Vector3)
	end
	if camPosition then
		camPosition = move * (camPosition :: Vector3)
	end
	focusSpeed = CFrame.Angles(0, t, 0) * focusSpeed
	yaw += t
	camYaw += t
	shownYaw += t
	State.Heading = yaw
	camera.CFrame = move * camera.CFrame
	coasting = nil
end

-- The server refused the jump: back on the fish we left, if it is still ours
function RideController.rejoin(): boolean
	local fish, weld = leftFish, leftWeld
	leftFish = nil
	leftWeld = nil
	if fish and weld and weld.Parent and fish.Parent and fish:GetAttribute("Rider") == State.Player.UserId then
		weld.Enabled = true
		coasting = nil
		State.Fish = fish
		State.setMode("Riding")
		return true
	end
	return false
end

local function float(root: BasePart, dt: number)
	-- Already joined to a fish (the server's weld can reach us a frame before its word that we are mounted): our own
	-- push comes off, so it never pulls against the fish's.
	for _, joint in root:GetJoints() do
		if joint.Name == "RideWeld" then
			clearFloat()
			return
		end
	end
	ensureFloat(root)
	local o = Config.Oxygen
	local rise = o.FloatSpeed
	if root.Position.Y > o.SurfaceY then
		rise = math.min(rise, (o.SurfaceY - root.Position.Y) * 4)
	end
	-- left under the floor (a landing lost on a fish that was), we would float up against its underside for good
	-- (against the lane's own floor, not a ray from above: that would find the top of an arch we are under)
	local laneY = Course.laneFloor(root.Position)
	if laneY and root.Position.Y < laneY - 1 then
		root.CFrame += Vector3.new(0, laneY + 4 - root.Position.Y, 0)
		root.AssemblyLinearVelocity = Vector3.zero
	end
	-- drifting forward, steered as on a fish (never W and S)
	yaw = RideController.steer(yaw, dt)
	State.Heading = yaw
	local heading = CFrame.fromOrientation(0, yaw, 0)
	local v = floatVelocity :: LinearVelocity
	v.VectorVelocity = Vector3.new(0, rise, 0) + heading.LookVector * o.SwimSpeed
	local t = floatTurn :: AlignOrientation
	t.CFrame = heading
	State.Speed = root.AssemblyLinearVelocity.Magnitude
end

----------------------------------------------------------------------------------------------------------------------
-- The camera: where it looks from, kept under the surface and out of walls

-- The camera takes up from wherever the view is now (entering the water, after the drowning's shot): the springs start
-- there, at rest, so it never jumps
local function adopt()
	local view = camera.CFrame
	camYaw, camPitch = anglesOf(view.LookVector)
	shownYaw, shownPitch = camYaw, camPitch
	yawSpeed, pitchSpeed = 0, 0
	camPosition = view.Position
	-- (the focus that puts the camera where it is)
	camFocus = view.Position
		+ view.LookVector * (zoom * zoomScale)
		- Vector3.new(0, Config.Camera.Height * Config.Camera.ArmHeight, 0)
	focusSpeed = Vector3.zero
	reach, reachSpeed = 1, 0
	fovEased, fovSpeed = camera.FieldOfView, 0
end

-- The underside of the lit sheet the map's water hangs under its surface (tools/map/water_look.luau: the parts named
-- "Under" in ClaudeBlockout.Surface.WaterLayers, made on this machine; deep down the script lifts them high over the
-- camera, which only raises this). Without that water (another place, a look that hasn't begun): Camera.LightLayer
-- under Camera.WaterTop.
local lightSheet: BasePart? = nil
local function lightFloor(): number
	local sheet = lightSheet
	if not sheet or not sheet.Parent then
		local map = workspace:FindFirstChild("ClaudeBlockout")
		local surface = map and map:FindFirstChild("Surface")
		local layers = surface and surface:FindFirstChild("WaterLayers")
		local found = layers and layers:FindFirstChild("Under")
		sheet = if found and found:IsA("BasePart") then found else nil
		lightSheet = sheet
	end
	local c = Config.Camera
	if sheet then
		-- (never above where the water's layers end, wherever the sheet is)
		return math.min(sheet.Position.Y - sheet.Size.Y / 2, c.WaterTop)
	end
	return c.WaterTop - c.LightLayer
end

-- The line the camera is held under once dived (under the surface and under the lit sheet): DiveController hands its
-- film over to this camera only once this camera's view is under it
function RideController.waterLine(): number
	local c = Config.Camera
	return math.min(c.WaterTop - c.SurfaceMargin, lightFloor() - c.LightMargin)
end

local function cameraStep(dt: number)
	local character, root = State.character()
	if not State.inWater() or not character or not root then
		submerged = false
		stick = Vector2.zero -- (let go of on the dock, it was still pushed at the next dive)
		if wasScripted then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = Config.Camera.Fov
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			wasScripted = false
		end
		camPosition = nil
		turned = 0
		return
	end
	if not wasScripted or not camFocus then
		adopt()
		wasScripted = true
	end
	camera.CameraType = Enum.CameraType.Scriptable
	if os.clock() < State.CamHoldUntil then
		-- the long hook's beat at the touch (Config.Long.Hold, LongHookController): the camera holds still, every
		-- spring and the landing's snap, knock and shake waiting, and all of them go on from here as it ends
		return
	end
	local c = Config.Camera
	local mode = State.Mode
	-- the camera always follows our own character (it sits on the saddle while riding), so a jump never cuts

	-- the drowning's shot: ease there, no cut, turning to look at the shot's focus
	local shot = State.DeathCam
	if shot then
		deathBlend = math.min(1, deathBlend + dt / 0.5)
		camFocus = (camFocus or shot.Focus):Lerp(shot.Focus, Ease.alpha(5, dt))
		camPosition = (camPosition or shot.Position):Lerp(shot.Position, Ease.alpha(3, dt))
		local at = camPosition :: Vector3
		if submerged and at.Y > ceiling then
			-- (the drowning's shot stays under the surface too)
			at = Vector3.new(at.X, ceiling, at.Z)
			camPosition = at
		end
		local towards = (camFocus :: Vector3) - at
		local free = CFrame.fromOrientation(shownPitch, shownYaw, 0).LookVector
		local look = if towards.Magnitude > 0.1
			then free:Lerp(towards.Unit, Ease.smoothstep(0, 1, deathBlend))
			else free
		camera.CFrame = CFrame.lookAt(at, at + look)
		camera.FieldOfView = Ease.lerp(camera.FieldOfView, c.Fov, Ease.alpha(3, dt))
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		turned = 0
		return
	end
	if deathBlend > 0 then
		deathBlend = 0
		adopt()
	end

	-- Where the camera is asked to look. It turns with us (A and D turn the way we are going, and the camera by as
	-- much); beyond that the player's look wins. A gamepad's right stick looks round at any time. Nothing brings the
	-- view round after a landing or tilts it in the hop (Camera.AirRest gives that tilt back, until the view is
	-- touched). Only left alone for LookBack seconds, on a fish or floating, does it drift back behind us, gently.
	camYaw += turned
	turned = 0
	if stick.Magnitude > 0 then
		camYaw -= stick.X * c.StickSensitivity * dt
		camPitch += stick.Y * c.StickSensitivity * dt
		lookedAt = os.clock()
	elseif rightHeld then
		lookedAt = os.clock()
	end
	local heading = State.Heading
	if mode == "Jumping" then
		if c.AirRest > 0 and lookedAt < airAt then
			camPitch =
				Ease.lerp(camPitch, hopPitch or math.rad(Config.Jump.CameraPitch), Ease.alpha(c.AirPitchFollow, dt))
		end
	elseif c.AutoRecentre > 0 and os.clock() - math.max(lookedAt, airAt, State.MountedAt) >= c.LookBack then
		-- (a hop and a landing count as looking: the view is never brought round sooner than LookBack after one)
		local rest = if mode == "Riding" then pitch * 0.5 + math.rad(c.RestPitch) else math.rad(c.RestPitch)
		camYaw = Ease.lerpAngle(camYaw, heading, Ease.alpha(c.Recentre, dt))
		camPitch = Ease.lerp(camPitch, rest, Ease.alpha(c.PitchFollow, dt))
	end
	if mode ~= "Jumping" and c.AirRest > 0 and lookedAt < airAt then
		-- the hop tilted the view down and we never touched it: back up to the riding view as soon as we are down
		local rest = if mode == "Riding" then pitch * 0.5 + math.rad(c.RestPitch) else math.rad(c.RestPitch)
		camPitch = Ease.lerp(camPitch, rest, Ease.alpha(c.AirPitchFollow, dt))
	end
	if testLook then
		camYaw, camPitch = testLook.X, testLook.Y
		lookedAt = os.clock()
	end
	camPitch = math.clamp(camPitch, math.rad(c.PitchMin), math.rad(c.PitchMax))
	State.CamYaw = camYaw

	-- in the hop the mouse aims with no button held
	UserInputService.MouseBehavior = if mode == "Jumping" and c.AirMouseLook > 0
		then Enum.MouseBehavior.LockCenter
		elseif rightHeld then Enum.MouseBehavior.LockCurrentPosition
		else Enum.MouseBehavior.Default

	-- what it shows: each on its spring
	shownYaw, yawSpeed = Spring.angle(shownYaw, camYaw, yawSpeed, c.TurnTime, dt)
	shownPitch, pitchSpeed = Spring.number(shownPitch, camPitch, pitchSpeed, c.TurnTime, dt)
	-- (and left behind for a moment by a bolt: State.CamPull, WildController's)
	local zoomGoal = (if mode == "Jumping" then Config.Jump.CameraZoom else 1) * (1 + State.CamPull)
	zoomScale, zoomSpeed = Spring.number(zoomScale, zoomGoal, zoomSpeed, c.ZoomTime, dt)
	-- (and the long shot's pull back as a long hook flies out: State.CamLong, eased by LongHookController itself)
	local distance = zoom * zoomScale * (1 + State.CamLong)
	local rotation = CFrame.fromOrientation(shownPitch, shownYaw, 0)
	if State.SideCam then
		-- the sandbox's side view: square on to the way we are headed, far enough to see a whole jump
		distance = math.max(distance, 70)
		rotation = CFrame.fromOrientation(math.rad(-4), shownYaw + math.pi / 2, 0)
	end
	local focusGoal = root.Position + Vector3.new(0, c.Height * c.FocusHeight, 0)
	local focus: Vector3
	focus, focusSpeed = Spring.vector(camFocus :: Vector3, focusGoal, focusSpeed, c.FocusTime, dt)
	if mode == "Jumping" and c.ReelLeash > 0 then
		-- in the hop, and most of all in a fast pull-in, the camera falls behind: never by more than Camera.ReelLeash,
		-- a little more on a long hook (Config.Long.Leash), so we are never small in the distance at the touch
		local leash = c.ReelLeash * (1 + Config.Long.Leash * State.ReelFar)
		local behind = focus - focusGoal
		if behind.Magnitude > leash then
			focus = focusGoal + behind.Unit * leash
		end
	end
	camFocus = focus
	local lift = c.Height * c.ArmHeight
	-- Under the surface, once we have dived (Camera.Submerge): where the arm would lift the camera past the line, it
	-- swings down behind us instead, as far as it must, and the view gives up a share of that tilt (SurfaceTilt).
	-- The line is under the water's own layers AND under the lit sheet the water script hangs below them (the surface
	-- seen from below, the bright ceiling; `lightFloor`): held at the old line, 3 under the surface, the camera sat
	-- in between those layers, over the lit sheet, looking at the fish through it (Hugo, 2026-11-13: stuck on a thin
	-- layer of light). Nothing there is solid and no ray meets it: it was this line itself that held the camera there.
	local top = c.WaterTop - c.SurfaceMargin
	local line = math.min(top, lightFloor() - c.LightMargin)
	local armRotation = rotation
	-- Floating at the surface (not on a fish, not in a hop) we are over that lit sheet ourselves, and a camera held
	-- under it sees us only as a dark shape behind it (pictured 2026-11-13). So there the same idea is turned over:
	-- the camera stays AirMargin above the water, swinging up behind us instead of dipping, until we go under
	-- again. Either way it never rests in the band of layers.
	local sheet = lightFloor()
	local wasSurfaced = surfaced
	surfaced = c.Submerge > 0
		and c.FloatAbove > 0
		and mode == "Free"
		and root.Position.Y > sheet - (if surfaced then 4 else 1)
	if surfaced then
		local air = c.WaterTop + c.AirMargin
		if not wasSurfaced then
			lineFrom = math.min(air, (camPosition or focus).Y) - math.max(c.SurfaceKnee, 0)
			lineAt = os.clock()
		end
		-- (the line sets off gently and arrives gently, Camera.SurfaceTime: the camera rides it through the layers)
		floorLine = Ease.lerp(lineFrom, air, Ease.smoothstep(0, math.max(c.SurfaceTime, 0.01), os.clock() - lineAt))
		submerged = false
	elseif c.Submerge <= 0 then
		submerged = false
	elseif not submerged then
		-- dived: we are riding or in a hop (always under), the camera is under by itself, or we are well under. It is
		-- then brought down from where it is, not snapped.
		local wantedY = focus.Y + lift - rotation.LookVector.Y * distance
		if mode == "Riding" or mode == "Jumping" or wantedY <= top or root.Position.Y < top - 6 then
			submerged = true
			-- (from where the camera is, and the knee below clear of it, so nothing moves in the frame we dive)
			lineFrom = math.max(line, wantedY, (camPosition or focus).Y) + math.max(c.SurfaceKnee, 0)
			lineAt = os.clock()
		end
	end
	if submerged then
		ceiling = Ease.lerp(lineFrom, line, Ease.smoothstep(0, math.max(c.SurfaceTime, 0.01), os.clock() - lineAt))
	end
	-- Where that leaves the camera: under its ceiling, or over its floor. Each line is met softly: from SurfaceKnee
	-- short of it the camera gives up more and more of its way there, and all of it at the line (met hard, a camera
	-- rising with us in a hop stopped dead at the line). The arm swings down (up) behind us by as much as it must,
	-- and the view gives up SurfaceTilt of that tilt. When a line lets go (we surface, or dive from the surface)
	-- what it held the camera by runs out over a moment, so the camera is never thrown to where it would be.
	do
		local rise = -rotation.LookVector.Y -- the sine of how far the camera sits above our level
		local wantedY = focus.Y + lift + rise * distance
		local knee = math.max(c.SurfaceKnee, 0)
		local heldY = wantedY
		if State.SideCam then
			heldY = wantedY
		elseif submerged then
			heldY = math.min(wantedY, ceiling)
			if knee > 0 and wantedY > ceiling - knee and wantedY < ceiling + knee then
				local u = (wantedY - (ceiling - knee)) / (2 * knee)
				heldY = wantedY - knee * u * u
			end
		elseif surfaced then
			heldY = math.max(wantedY, floorLine)
			if knee > 0 and wantedY > floorLine - knee and wantedY < floorLine + knee then
				local u = ((floorLine + knee) - wantedY) / (2 * knee)
				heldY = wantedY + knee * u * u
			end
		end
		local by = heldY - wantedY
		local holder = if submerged then 1 elseif surfaced then 2 else 0
		if holder ~= heldHow then
			-- one line let go, the other took over: what the first held the camera by runs out over SurfaceTime
			heldHow = holder
			heldOver = heldBy - by
			heldAt = os.clock()
		end
		heldBy = by + heldOver * (1 - Ease.smoothstep(0, math.max(c.SurfaceTime, 0.01), os.clock() - heldAt))
		-- (a line that holds the camera has it at once; what the other line left runs out, short of this one)
		if submerged then
			heldBy = math.min(heldBy, if by < 0 then by else ceiling - wantedY)
		elseif surfaced then
			heldBy = math.max(heldBy, if by > 0 then by else floorLine - wantedY)
		end
		if State.SideCam or math.abs(heldBy) < 0.01 then
			heldBy = if State.SideCam then 0 else heldBy
		else
			local level = math.clamp((wantedY + heldBy - focus.Y - lift) / math.max(distance, 0.1), -0.5, 0.9)
			local lost = math.asin(math.clamp(rise, -1, 1)) - math.asin(level)
			armRotation = CFrame.fromOrientation(-math.asin(level), shownYaw, 0)
			rotation = CFrame.fromOrientation(shownPitch + lost * math.clamp(c.SurfaceTilt, 0, 1), shownYaw, 0)
		end
	end
	local arm = -armRotation.LookVector * distance + Vector3.new(0, lift, 0)
	-- (and swung out to the side by A or D in the glide: State.CamAirSide, JumpController's; before the walls are looked
	-- for, so it never swings into one)
	if State.CamAirSide ~= 0 and not State.SideCam then
		arm += Vector3.new(math.cos(shownYaw), 0, -math.sin(shownYaw)) * State.CamAirSide
	end

	-- keep the camera out of the floor and walls: it comes in at once (never inside one), and eases back out
	-- (not out of the map's props: a fish breaks them and swims through, and a camera that came in at once for the
	-- coral we were breaking jumped 8 studs in a frame, measured 2026-11-13 riding along a wall past one)
	local propFolders, propVersion = PropFolders.list()
	if cameraFor ~= character or cameraProps ~= propVersion then
		cameraFor = character
		cameraProps = propVersion
		local skip: { Instance } = { character, camera }
		for _, folder in propFolders do
			table.insert(skip, folder)
		end
		cameraParams.FilterDescendantsInstances = skip
	end
	local hit = workspace:Raycast(focus, arm, cameraParams)
	local free = if hit
		then math.max(0, (hit.Position - focus).Magnitude - c.WallGap) / math.max(arm.Magnitude, 0.1)
		else 1
	if free < reach then
		reach, reachSpeed = free, 0
	else
		reach, reachSpeed = Spring.number(reach, free, reachSpeed, c.ZoomTime, dt)
	end
	local position = focus + arm * reach
	camPosition = position
	-- the landing's jolt: knocked down, springing back
	local j = Config.Jump
	if State.KickVelocity ~= 0 then
		kickSpeed -= State.KickVelocity
		State.KickVelocity = 0
	end
	local w = 2 * math.pi * j.LandKickRate
	-- in small steps, so a slow frame can't throw the spring
	local steps = math.max(math.ceil(dt * 240), 1)
	local h = dt / steps
	for _ = 1, steps do
		kickSpeed += (-w * w * kickAt - 2 * j.LandKickDamp * w * kickSpeed) * h
		kickAt += kickSpeed * h
	end
	-- and the shakes: every one running, added together (Lib/Shake)
	local shake = Shake.update(dt)
	-- (and the roll into a turn: State.CamRoll, and the fish's steps: State.CamStep, WildController's; and the bank with
	-- A or D in the glide: State.CamAirRoll, JumpController's)
	local view = CFrame.lookAt(position, position + rotation.LookVector)
		* CFrame.new(0, kickAt, 0)
		* shake
		* CFrame.Angles(0, 0, State.CamRoll + State.CamAirRoll)
		* State.CamStep
	if submerged and view.Position.Y > ceiling then
		-- whatever is left (the jolt, the shake, the side view, a camera that had nowhere lower to go): held under
		view -= Vector3.new(0, view.Position.Y - ceiling, 0)
	elseif surfaced and view.Position.Y < floorLine then
		view += Vector3.new(0, floorLine - view.Position.Y, 0)
	end
	camera.CFrame = view

	-- field of view: wider with speed
	local speedT = Ease.smoothstep(c.SpeedFovFrom, c.SpeedFovTo, State.Speed)
	local fovGoal = c.Fov + c.SpeedFov * speedT
	fovEased, fovSpeed = Spring.number(fovEased, fovGoal, fovSpeed, c.FovTime, dt)
	-- the punch goes on top at once (the pull-in's zoom in, the landing's snap out), and runs down by itself
	-- (and the long shot's widening and narrowing: State.FovLong, LongHookController's; and the keys' in the glide:
	-- State.FovAir, JumpController's)
	camera.FieldOfView = math.clamp(fovEased + State.FovPunch + State.FovLong + State.FovAir, 30, 120)
	local run = math.abs(j.LandFov) / math.max(j.LandFovTime, 0.01) * dt
	State.FovPunch = if State.FovPunch > 0 then math.max(0, State.FovPunch - run) else math.min(0, State.FovPunch + run)
end

----------------------------------------------------------------------------------------------------------------------
-- Dock view and the frame step: facing the water, then everything run in order each frame

-- On the dock Roblox's own camera is used, and it keeps looking the way it did before the server stood us on the dock's
-- spawn: a new player looked at the hub with the water behind them, face to face with their own character (seen
-- 2026-11-11 on grey-box 9). So each time we are put on the dock, the view is brought round behind the character,
-- looking the way the dock's spawn faces (the server's "Dock" attribute), which is toward the water.
local facing = 0
local function faceWater()
	facing += 1
	local mine = facing
	task.spawn(function()
		-- the server moves the character a moment after it appears: wait until it is standing at the spawn
		local began = os.clock()
		while os.clock() - began < 5 do
			if mine ~= facing or State.Mode ~= "Dock" then
				return
			end
			local dock = Net.Folder:GetAttribute("Dock")
			local _, root = State.character()
			if typeof(dock) == "CFrame" and root then
				local away = (root.Position - dock.Position) * Vector3.new(1, 0, 1)
				if away.Magnitude < 12 then
					local look = dock.LookVector * Vector3.new(1, 0, 1)
					if look.Magnitude > 0.1 then
						look = look.Unit
						local head = root.Position + Vector3.new(0, 2, 0)
						camera.CFrame = CFrame.lookAt(head - look * 14 + Vector3.new(0, 5, 0), head + look * 8)
					end
					return
				end
			end
			task.wait(0.1)
		end
	end)
end

local function step(dt: number)
	local mode = State.Mode
	if mode ~= lastMode then
		if lastMode == "Jumping" then
			hopPitch = nil
		end
		if mode == "Dock" then
			faceWater()
		elseif mode == "Free" then
			-- floating carries on the way we were going; off the dock, the way the camera looks (or after the leap
			-- off it, DiveController, the way the leap went)
			yaw = if lastMode == "Dock"
				then (State.LeapHeading or (anglesOf(camera.CFrame.LookVector)))
				else State.Heading
			State.Heading = yaw
		elseif mode == "Jumping" then
			airAt = os.clock()
		end
		lastMode = mode
	end
	local _, root, humanoid = State.character()
	if root and humanoid then
		if State.inWater() then
			if not humanoid.PlatformStand then
				humanoid.PlatformStand = true
			end
			if mode == "Riding" then
				seating = nil
				drive(dt)
			elseif mode == "Free" and seating then
				-- The sandbox's reset: we sit ourselves on the fish, as a pull-in does, before the server welds us to
				-- it. Held on the saddle and moving with it for a few frames, then the server is told.
				local fishRoot = seating.PrimaryPart
				local saddle = fishRoot and fishRoot:FindFirstChild("Saddle")
				if not fishRoot or not saddle or not saddle:IsA("Attachment") or os.clock() - seatingAt > 2.5 then
					seating = nil
				else
					clearFloat()
					root.CFrame = saddle.WorldCFrame
					root.AssemblyLinearVelocity = fishRoot.AssemblyLinearVelocity
					root.AssemblyAngularVelocity = Vector3.zero
					if not seatingTold and os.clock() - seatingAt > SEAT_HOLD then
						seatingTold = true
						Net.Action:FireServer("SandboxSit", seating)
					end
				end
			elseif mode == "Free" and not State.Leaping then
				-- (not while the leap off the dock still moves us, DiveController: the dive's hop takes over from it)
				float(root, dt)
			else
				clearFloat()
			end
		else
			clearFloat()
			-- (riding a fish in our tank is on the dock too, sitting: TankRideController; and the leap off the dock moves
			-- us itself, DiveController)
			if
				mode == "Dock"
				and humanoid.PlatformStand
				and not State.Player:GetAttribute("TankRide")
				and not State.Leaping
			then
				humanoid.PlatformStand = false
			end
			State.Speed = root.AssemblyLinearVelocity.Magnitude
		end
	end
	if State.Wall and mode ~= "Riding" and mode ~= "Jumping" then
		State.Wall = nil
		State.WallSide = 0
	end
	coast()
	cameraStep(dt)
end

----------------------------------------------------------------------------------------------------------------------
-- Setup: the server's state, its messages and the look input

-- The server's State, where our own prediction doesn't already cover it
local function fromServerState()
	local state = State.Player:GetAttribute("State")
	if state == "Dock" or state == "Drowning" then
		State.Fish = nil
		State.setMode(state)
	elseif state == "Free" then
		-- also the end of a jump that missed from floating, or lost its fish
		State.Fish = nil
		State.setMode("Free")
	elseif state == "Carried" then
		-- the submarine has us (SubController moves us and the camera)
		State.Fish = nil
		State.setMode("Carried")
	end
end

function RideController.Init()
	Net.Ride.OnClientEvent:Connect(function(kind: string, a: any, b: any)
		if kind == "Mounted" then
			-- (`b`: whether it is a landing, which startles the fish, or the sandbox's reset, which doesn't)
			onMounted(a, b == true)
		elseif kind == "SandboxMount" then
			-- the sandbox's reset has kept this fish for us: sit on it (step), then say so
			-- (only a fish that is near us as we see it. Otherwise it is left alone: the server gives the seat up
			-- after a moment and offers another.)
			local _, root = State.character()
			local fishRoot = if typeof(a) == "Instance" and a:IsA("Model") then a.PrimaryPart else nil
			if root and fishRoot and (fishRoot.Position - root.Position).Magnitude < 400 then
				submerged = false -- (the sandbox's reset counts as a respawn: the camera dives again from where it is)
				seating = a
				seatingAt = os.clock()
				seatingTold = false
			end
		elseif kind == "Crashed" then
			-- the server saw our fish run into something (a wall, or a prop it broke): `a` is the share of speed left
			if type(a) == "number" then
				crashAt = os.clock()
				crashSlow = math.clamp(a, 0, 1)
				State.CrashAt = crashAt
				State.KickVelocity = Config.Crash.Kick * 2 * math.pi * Config.Jump.LandKickRate
				-- (harder the more speed it took; rolled to one side or the other)
				Shake.play("Crash", 0.5 + 0.7 * (1 - crashSlow), if math.random() < 0.5 then -1 else 1)
			end
		elseif kind == "Dismounted" then
			if a == "Jump" or a == "OutOfOxygen" then
				-- the jump or the throw-off takes over; the fish swims on without us
				if State.Fish then
					RideController.coast(State.Fish)
				end
				State.Fish = nil
				if a == "Jump" and State.Mode == "Riding" then
					-- the server took a jump we aren't flying (a press that crossed with a mount): float, don't
					-- sit in Riding with no fish
					State.setMode("Free")
				end
				return
			end
			State.Fish = nil
			if a == "Lost" then
				State.setMode("Free")
			end
		end
	end)
	State.Player:GetAttributeChangedSignal("State"):Connect(fromServerState)
	State.Player.CharacterAdded:Connect(function()
		submerged = false
		State.Fish = nil
		coasting = nil
		clearFloat()
		camFocus = nil
		fromServerState()
		faceWater()
	end)

	-- The fingers that turn the camera: one put down on nothing (never the stick's), or on the HOP button, so the thumb
	-- that hops aims too (Phone.HopLook). Each is a looking finger until it lifts.
	local fingers: { [InputObject]: boolean } = {}
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local looks = not processed
		if processed and Config.Phone.HopLook ~= 0 then
			local gui = State.Player:FindFirstChildOfClass("PlayerGui")
			for _, g in (if gui then gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) else {}) do
				looks = looks or g.Name == "HopButton"
			end
		end
		if looks then
			fingers[input] = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		fingers[input] = nil
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if not State.inWater() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if rightHeld or (State.Mode == "Jumping" and Config.Camera.AirMouseLook > 0) then
				camYaw -= input.Delta.X * Config.Camera.MouseSensitivity
				camPitch -= input.Delta.Y * Config.Camera.MouseSensitivity
				lookedAt = os.clock()
			end
		elseif fingers[input] then
			camYaw -= input.Delta.X * Config.Camera.TouchSensitivity
			camPitch -= input.Delta.Y * Config.Camera.TouchSensitivity
			lookedAt = os.clock()
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then
			-- (read every frame in cameraStep; a dead zone, so a stick at rest never counts as looking)
			local v = Vector2.new(input.Position.X, input.Position.Y)
			stick = if v.Magnitude > 0.2 then v else Vector2.zero
		elseif input.UserInputType == Enum.UserInputType.MouseWheel then
			zoom = math.clamp(
				zoom - input.Position.Z * Config.Camera.WheelStep,
				Config.Camera.ZoomMin,
				Config.Camera.ZoomMax
			)
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightHeld = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rightHeld = false
		end
	end)
end

function RideController.Start()
	-- Roblox's own controls, for the move stick on a phone or gamepad: looked for on the side, never waited on. In
	-- Studio on 2026-11-10 PlayerScripts had no PlayerModule at all, and waiting 10 s for it here held back everything
	-- below: no camera, floating or steering for the first 10 seconds of a session. The keys are read directly anyway
	-- (moveVector).
	task.spawn(function()
		local playerModule = State.Player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 30)
		if playerModule and playerModule:IsA("ModuleScript") then
			local ok, module = pcall(require, playerModule)
			if ok then
				controls = (module :: any):GetControls()
			end
		end
	end)
	local zonesJson = Net.Folder:GetAttribute("Zones")
	if type(zonesJson) == "string" then
		State.Zones = Zones.decode(zonesJson)
	end
	faceWater() -- our first character may have appeared before we were listening
	Net.Folder:GetAttributeChangedSignal("Zones"):Connect(function()
		local json = Net.Folder:GetAttribute("Zones")
		if type(json) == "string" then
			State.Zones = Zones.decode(json)
		end
	end)
	fromServerState()
	RunService:BindToRenderStep("RideFish", Enum.RenderPriority.Camera.Value + 1, step)
	-- Just before each physics step, after the frame's news from the server is in: if a fish's weld has joined us while
	-- our floating push is still on, the push goes now (see ensureFloat). The step above runs too early in the frame
	-- to see a weld that arrived in it.
	RunService.PreSimulation:Connect(function()
		if not floatVelocity then
			return
		end
		local _, root = State.character()
		if not root then
			return
		end
		for _, joint in root:GetJoints() do
			if joint.Name == "RideWeld" then
				clearFloat()
				return
			end
		end
	end)
end

return RideController
