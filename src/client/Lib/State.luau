--!strict
-- What the local player is doing, shared between the controllers. Mode mirrors the server's State attribute (Dock,
-- Free, Riding, Jumping, Drowning); our client goes to Jumping at once on the key press, ahead of the server. Jumping
-- is the hop off a fish (the pop, the glide, the drop), with the window to grab the next one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Zones = require(ReplicatedStorage.Shared.Zones)

export type DeathCam = { Focus: Vector3, Position: Vector3 }
export type Caught = { Id: string, Tier: string, Size: string?, Variant: string?, Key: number? }
-- a fit of the fish under us (Config.Wild): which fish, which kind, when, to which side, how hard
export type Fit = { Fish: Model, Kind: string, At: number, Sign: number, Power: number }

local State = {
	Player = Players.LocalPlayer,
	Mode = "Dock",
	Fish = nil :: Model?, -- the fish we ride
	MountedAt = -math.huge, -- os.clock() of the mount
	Speed = 0, -- our speed, for the HUD and camera
	JumpTarget = nil :: Model?, -- the locked fish (Lib/Lock): the one a grab would take; it glows
	Reeling = false, -- in a jump: being pulled onto the fish (its own pose)
	WindowLeft = nil :: number?, -- in a jump: seconds left to grab a fish (nil outside the window), for the HUD
	JumpPhase = nil :: string?, -- in a jump: "Pop", "Glide" or "Drop" (nil outside one), for the pose
	Reach = nil :: number?, -- in a jump: the hook's reach right now, studs (Config.reachOf: by our speed across the water)
	CrashAt = -math.huge, -- os.clock() the server last said we ran into something (the HUD's meter flashes)
	NoTargetAt = -math.huge, -- os.clock() of a grab pressed with no fish locked (the HUD's reticle flashes)
	-- The wall ride (Lib/WallRide; Config.Wall), the hook for authored animations: "Slide" while we ride along a wall,
	-- "Swing" while we rock up and down one we met square on, nil off a wall; and which side the wall is on
	Wall = nil :: string?,
	WallSide = 0, -- -1: the wall is on our left; 1: on our right; 0: none
	Heading = 0, -- the way we are going (its yaw): A and D turn it, on a fish, in a jump and floating
	CamYaw = 0, -- where the camera looks (its yaw)
	SideCam = false, -- the sandbox's side view: the camera stands off to the side, and the steering keeps its own heading
	FovPunch = 0, -- extra field of view put on at once, with no easing (the pull-in's zoom, the landing's snap)
	KickVelocity = 0, -- a knock to the camera, studs a second downward: RideController's spring takes it
	-- The wild ride (Config.Wild). AnimController says what the fish under us is doing; RideController's drive and
	-- camera and WildController read it
	Fit = nil :: Fit?, -- its last fit (a buck, a thrash, a bolt ...)
	Fitted = Instance.new("BindableEvent"), -- fired as one begins: kind, sign, power
	RideLift = 0, -- studs a ridden fish keeps higher over the floor than the herd (the trailer mode, for the giants)
	RideBeat = 0, -- its swim beat, radians, counting up (one stroke of the tail each 2 pi)
	RideEffort = 1, -- how hard it is working (1: cruising)
	CamRoll = 0, -- the view's roll, radians (WildController: into a turn)
	CamPull = 0, -- the camera is this share further back (WildController: left behind by a bolt)
	-- The stride (Config.Stride) of the fish under us, from AnimController each frame: its steps so far, how far up
	-- its body is through this step (-0.5 at a footfall to 0.5 between, round; a little lower with Stride.Sharp), how
	-- far to a side (-1 to 1),
	-- how heavy its steps are (bigger and slower: more), and how much of the stride shows now (0 to 1)
	Stride = { Step = 0, Height = 0, Across = 0, Weight = 1, Rate = 0, On = 0 },
	CamStep = CFrame.identity, -- the camera's move with the stride, in its own space (WildController)
	-- The long hook (Config.Long): the gap at this pull-in's grab and how long a hook that counts as (0 to 1;
	-- JumpController), and what the long shot does to the camera now (LongHookController): this share further back,
	-- this many degrees wider, and held still until this os.clock()
	ReelGap = 0,
	ReelFar = 0,
	CamLong = 0,
	FovLong = 0,
	FovAir = 0, -- the view this many degrees wider (narrower below 0) by the keys in the glide (JumpController, Jump.AirFov*)
	CamAirRoll = 0, -- the camera's bank with A or D in the glide, radians (JumpController, Jump.AirCamRoll)
	CamAirSide = 0, -- and its swing to the side, studs, right is + (Jump.AirCamSwing)
	CamHoldUntil = 0,
	Touched = Instance.new("BindableEvent"), -- fired at our own pull-in's touch: the gap, how long (0 to 1), the speed
	JumpReadyAt = 0,
	Zones = {} :: { Zones.Zone },
	Squash = {} :: { [Model]: number }, -- character -> os.clock() of its last landing
	Buck = {} :: { [Model]: number }, -- fish -> os.clock() it began bucking its rider off
	DeathStart = {} :: { [Player]: number }, -- os.clock() each dying player's death began (for the poses)
	DeathThrown = {} :: { [Player]: boolean }, -- and whether a fish threw them off first
	DeathStruggle = {} :: { [Player]: number }, -- and how long they struggle (short after a jump that sank)
	DeathCam = nil :: DeathCam?, -- where the camera goes during a death (it eases there, no cut)
	Fade = 0, -- the black over everything, 0 to 1 (the deaths own it)
	FadeText = "",
	Vignette = 0, -- the screen edges closing in, 0 to 1
	Darken = 0, -- the water going dark, 0 to 1
	ModeChanged = Instance.new("BindableEvent"),
	-- Taming (TameController fills these from the server; the HUD reads them). With taming off they stay nil.
	Tame = nil :: number?, -- 0 to 1: how far the fish under us is from being ours (nil: nothing to show)
	Caught = nil :: { Caught }?, -- what we carry on this dive, oldest first
	Tamed = Instance.new("BindableEvent"), -- fired with the fish's id when the fish under us becomes ours
	-- The passive archetypes' moments on our own machine (ArchetypeController plays their words and bubbles)
	Launched = Instance.new("BindableEvent"), -- the Fast fish we landed on takes off
	Leapt = Instance.new("BindableEvent"), -- we hopped off a Leaper: the big hop
	Strained = false, -- the fish under us is too strong for us: the meter is emptying at once
	-- The leap off the dock (Config.Dive.Leap, DiveController): true while it moves our body (RideController leaves the
	-- humanoid and the floating alone meanwhile), the way it went (a yaw, for the dive's hop to carry on along; nil
	-- outside one), and whether it already made the splash and its shake (the dive's hop then makes none of its own)
	Leaping = false,
	LeapHeading = nil :: number?,
	LeapSplashed = false,
	-- and the leap's pose for a player (AnimController asks; DiveController fills it at Init, so a DiveController that
	-- failed to load leaves it nil and every other pose as it was): its phase and tuck, nil when not leaping, and
	-- whether it is the leap on the ride fish (Config.Dive.LeapMounted: seated on it)
	LeapPose = nil :: ((Player) -> (number?, number, boolean))?,
	-- The submarine's air hop (Config.Sub.AirHop; SubController fills them): the rider's pose for a player, nil when not in
	-- it (-1 to 0: crouching on the fish's back; 0 to 1: off it, to the sub's seat), a fish's joints after its own pose
	-- (the jump's swap of the land fish for the one that swims), and whether our own trip is still over the water
	AirPose = nil :: ((Player) -> number?)?,
	AfterPose = nil :: (() -> ())?,
	SubAloft = false,
}

function State.setMode(mode: string)
	if State.Mode ~= mode then
		local old = State.Mode
		State.Mode = mode
		State.ModeChanged:Fire(mode, old)
	end
end

function State.character(): (Model?, BasePart?, Humanoid?)
	local character = State.Player.Character
	if not character then
		return nil, nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid then
		return character, root, humanoid
	end
	return character, nil, nil
end

-- Whether landing on that fish would be landing on one too strong for us (Oxygen.StrainTime: the meter empties at
-- once and it throws us off). false when it can't be told yet.
function State.tooStrong(fish: Model): boolean
	local need = Config.requiredOfModel(fish)
	local max = State.Player:GetAttribute("MaxOxygen")
	if not need or type(max) ~= "number" then
		return false
	end
	return Config.strained(need, max)
end

function State.dying(): boolean
	-- (and "Failing": held by a fish that has had enough, Config.Fail, FailController: no input, as a drown)
	return State.Mode == "Drowning" or State.Mode == "Failing"
end

-- Underwater and in play (or dying there): the ride camera is live
function State.inWater(): boolean
	local m = State.Mode
	return m == "Riding" or m == "Free" or m == "Jumping" or State.dying()
end

-- A wild fish nobody is on or heading to (and not ours)
function State.isFreeFish(model: Model): boolean
	return model ~= State.Fish
		and model.Parent ~= nil
		and model.PrimaryPart ~= nil
		and model:GetAttribute("Rider") == 0
		and model:GetAttribute("Reserved") == 0
end

return State
