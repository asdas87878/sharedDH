--!strict
-- The lap of a fish in a tank on the dock, and where it is on it at a given time. AquariumService gives each shown fish
-- its lap as attributes (TankCentre, TankReach, TankPhase, TankPace); every client works out the same place from the
-- server's clock, so a fish can be placed late, or skipped while unseen, and still be exactly where it should be.
-- The one copy of these sums on the client: AquariumController and TankRideController (Config.Perf.TankOnePass) both
-- place fish with it. (TankRideService.lapOf works out the same lap on the server: change both)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local TankLap = {}

export type Lap = {
	root: BasePart,
	centre: Vector3,
	reach: Vector3,
	phase: number,
	pace: number,
	-- a ball round the centre that holds the whole fish wherever it is on its lap (for the view test, Lib.ViewCull):
	-- the lap's reach and the fish's whole length, as the Root need not be in the fish's middle
	radius: number,
}

-- A shown fish's lap, or nil while its Root or its attributes have not come yet. `shown`: the length it is shown at on
-- this machine when not its real size (Config.Perf.TankFit, Lib.TankThin): only the view test's ball takes it, its pace
-- stays the server's
function TankLap.of(model: Instance, shown: number?): Lap?
	if not model:IsA("Model") then
		return nil
	end
	local root = model.PrimaryPart
	local centre, reach = model:GetAttribute("TankCentre"), model:GetAttribute("TankReach")
	local phase, pace = model:GetAttribute("TankPhase"), model:GetAttribute("TankPace")
	if
		not root
		or typeof(centre) ~= "Vector3"
		or typeof(reach) ~= "Vector3"
		or type(phase) ~= "number"
		or type(pace) ~= "number"
	then
		return nil
	end
	-- A tank's fish is its real size (task b4, Config.Aquarium.ShowShare 1), so one longer than its lap is wide would
	-- whirl on the spot: it comes round slower instead, its nose going no faster than a small fish swims.
	local kind = Config.FishById[tostring(model:GetAttribute("FishType"))]
	local long = if kind then kind.Size.Z * Config.sizeScale(Config.sizeTierOf(model), kind) else 0
	pace *= math.min(1, math.max((reach.X + reach.Z) / 2, 1) / math.max(long / 2, 1))
	return {
		root = root,
		centre = centre,
		reach = reach,
		phase = phase,
		pace = pace,
		radius = math.max(reach.X, reach.Z) + math.abs(reach.Y) + math.max(shown or long, 20),
	}
end

-- Where the fish is at server time `now`: round its lap, rising and sinking a little, nose first (nil: no way to face,
-- leave it as it is)
function TankLap.at(s: Lap, now: number): CFrame?
	local angle = s.phase + now * s.pace
	local cos, sin = math.cos(angle), math.sin(angle)
	local at = s.centre + Vector3.new(cos * s.reach.X, math.sin(now * 0.6 + s.phase) * s.reach.Y, sin * s.reach.Z)
	local way = Vector3.new(-sin * s.reach.X, 0, cos * s.reach.Z) * (if s.pace < 0 then -1 else 1)
	if way.Magnitude > 0.01 then
		return CFrame.lookAt(at, at + way)
	end
	return nil
end

-- Config.Perf.TankRootStill (perf round 2): a fish whose lap is folded into the one Motor6D off its Root. Its Root
-- stays still and the joint's Transform carries it round its lap: Transform = offset * key, where offset is
-- C0⁻¹ · Root⁻¹ · lap · C0 (written by TankRideController, the only writer) and key is the swim's own turn of that joint
export type Fold = {
	root: BasePart,
	motor: Motor6D,
	offset: CFrame, -- identity while not folded
	key: CFrame, -- the joint's own swim turn, last given
	on: boolean,
}
TankLap.folds = {} :: { [Model]: Fold } -- (TankRideController takes a fish out when it goes)

-- Where a tank's fish is shown now: its Root's place, or with its lap folded into its root joint (TankRootStill),
-- where that joint takes it. Every reader of a tank fish's place asks this, never its PrimaryPart (the aim, the
-- ring over it, the nearest fish, ...)
function TankLap.placeOf(model: Model): CFrame?
	local root = model.PrimaryPart
	if not root then
		return nil
	end
	local f = TankLap.folds[model]
	if f and f.on and f.root == root then
		local c0 = f.motor.C0
		return root.CFrame * c0 * f.offset * c0:Inverse()
	end
	return root.CFrame
end

-- The tank clock: the server's time; in Studio, workspace attribute "TankClock" (a number) holds every tank's fish at
-- that time and their swim still (the perf bench's A/B stills, tools/perf/bench.luau)
local isStudio = game:GetService("RunService"):IsStudio()
function TankLap.now(): (number, boolean)
	if isStudio then
		local held = workspace:GetAttribute("TankClock")
		if type(held) == "number" then
			return held, true
		end
	end
	return workspace:GetServerTimeNow(), false
end

return TankLap
