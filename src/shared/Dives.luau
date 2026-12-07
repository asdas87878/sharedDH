--!strict
-- Which dive a place is in: 1 the main dive (the dock, the ten lands, the endless Underworld), 2 the second dive behind
-- the portal (the partner's map at x -12,000, lands 11-15; Config.SecondDive, docs/design/second-dive.md). Plain sums,
-- the same on the server and the clients. Off (Config.SecondDive.On 0) every place is in dive 1: today's game.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Dives = {}

function Dives.on(): boolean
	return Config.SecondDive.On == 1
end

-- The dive a place is in, by how far over toward -x it is (and not as far down +z as the main dive's later laps)
function Dives.of(position: Vector3): number
	local sd = Config.SecondDive
	if sd.On == 1 and position.X < sd.SplitX and position.Z < sd.SplitZ then
		return 2
	end
	return 1
end

-- Whether a stream s (or a lane s) is in the second dive's stretch (FishService keeps it at Config.SecondDive.Offset on)
function Dives.ofS(s: number): number
	if Config.SecondDive.On == 1 and s >= Config.SecondDive.Offset * 0.5 then
		return 2
	end
	return 1
end

-- What the depth gauge adds to the studs below the surface in a dive (the second goes on from the portal's depth)
function Dives.metresAdd(dive: number): number
	return if dive == 2 then Config.SecondDive.MetresAdd else 0
end

-- The gauge's metres at a place: studs below the surface, one a stud, plus the dive's own (Config.metresAt)
function Dives.metresAt(position: Vector3): number
	return Config.metresAt(position.Y) + Dives.metresAdd(Dives.of(position))
end

return Dives
