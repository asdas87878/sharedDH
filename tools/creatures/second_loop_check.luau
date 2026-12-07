-- The Golden Core's endless loop offline (NULLROOM w1, 2026-12-07): the second dive's own lane and lands, read from its
-- loader (tools/studio/areas/second/00_start.luau, what Studio is given), run through the game's own Shared/Endless with
-- Config.SecondDive.Loop. It checks that the numbers in Config are the ones the generator wrote (path.json "Loop"),
-- that the loop takes (laps, the seam), that every lap is the same lap one shift on, that fold and back give every place
-- back, and that the two dives' laps never get taken for each other (Shared/Dives: SplitX, SplitZ).
-- usage, from the repo: rojo build -o $TMPDIR/place.rbxl && lune run tools/creatures/second_loop_check.luau $TMPDIR/place.rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Harness = require("../index/harness")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local KILL = -20000 -- workspace.FallenPartsDestroyHeight, set by the loaders' 00_start

local world = Harness.open(process.args[1] or "place.rbxl")
world.services.RunService = {
	IsStudio = function()
		return false
	end,
}
world.services.HttpService = {
	JSONDecode = function(_, s: string)
		return serde.decode("json", s)
	end,
	JSONEncode = function(_, t: any)
		return serde.encode("json", t)
	end,
}
-- (Config.SecondDive.On set to 1 here, as tools/creatures/second_dive_fish_check does: the file may have it 0)
local module = world.find("ReplicatedStorage.Shared.Config")
local at, stop = string.find(module.Source, "Config.SecondDive = {\n\tOn = %d+,")
assert(at and stop, "Config.SecondDive's On line moved: update this check")
module.Source = string.sub(module.Source, 1, at - 1)
	.. "Config.SecondDive = {\n\tOn = 1,"
	.. string.sub(module.Source, stop + 1)
local Config = world.require(module)
local Endless = world.require(world.find("ReplicatedStorage.Shared.Endless"))
local Lane = world.require(world.find("ReplicatedStorage.Shared.Lane"))
local Dives = world.require(world.find("ReplicatedStorage.Shared.Dives"))
local ok, done = Harness.tally()

local e = Config.SecondDive.Loop
local loop = Endless.Second

-- the generator's numbers
local root = process.args[2] or "." -- the repo (run from it)
local path = serde.decode("json", fs.readFile(root .. "/art/map/areas/second/path.json"))
local made = path.Loop
ok("path.json has the loop the generator made", made ~= nil)
ok(
	"Config.SecondDive.Loop is path.json's loop (From, To, ShiftX, ShiftY)",
	math.abs(made.From - e.From) < 0.05
		and math.abs(made.To - e.To) < 0.05
		and math.abs(made.ShiftX - e.ShiftX) < 0.05
		and math.abs(made.ShiftY - e.ShiftY) < 0.05,
	string.format("path.json %.1f %.1f %.1f %.1f", made.From, made.To, made.ShiftX, made.ShiftY)
)
ok(
	"the loop is on and the Underworld's is its own",
	e.On == 1 and loop.Dive == 2 and Endless.Main.Get() == Config.Endless
)

-- the lane and lands as Studio gets them (the loader's Path attribute and land markers)
local start = fs.readFile(root .. "/tools/studio/areas/second/00_start.luau")
local pathJson = string.match(start, 'dive:SetAttribute%("Path", %[==%[(.-)%]==%]%)')
local landsJson = string.match(start, "HttpService:JSONDecode%(%[==%[(.-)%]==%]%)")
assert(pathJson and landsJson, "the second dive's 00_start changed shape: update this check")
local zones = {}
for i, land in serde.decode("json", landsJson) do
	local a, b = Vector3.new(land.A[1], land.A[2], land.A[3]), Vector3.new(land.B[1], land.B[2], land.B[3])
	local mid = (a + b) / 2
	zones[i] = {
		Name = land.ZoneName,
		Frame = CFrame.lookAt(mid, mid - (b - a).Unit),
		Length = (b - a).Magnitude,
		Width = land.Width,
		Dive = 2,
	}
end
local built = Lane.build(zones, pathJson)
local laps, why = loop:count(built, KILL)
print(
	string.format(
		"      %d lands, the lane built %.0f studs; %d laps%s",
		#zones,
		built.Length,
		laps,
		if why then " (" .. why .. ")" else ""
	)
)
ok("the lane crosses both lines and its end meets its start: every lap", laps == e.Laps, laps)
loop:begin(laps)
local lane = loop:lane(built)
local shift = loop:shift()
local PERIOD = e.To - e.From
local last = #zones

-- the lane
do
	local sb = lane.ZoneEnd[last]
	local jump = 0
	for i = 2, #lane.Points do
		if lane.S[i] > sb then
			jump = math.max(jump, (lane.Points[i] - lane.Points[i - 1]).Magnitude)
		end
	end
	local period = (lane.Length - sb) / laps
	local worst, narrow = 0, 0
	for k = 0, 2000 do
		local s = sb + period * k / 2000
		local a = Lane.at(lane, s)
		for n = 1, laps - 1 do
			worst = math.max(worst, (Lane.at(lane, s + period * n) - a - shift * n).Magnitude)
		end
	end
	local turn, step = 0, 0
	local at, along = Lane.at(lane, sb - 400)
	for s = sb - 400, sb + period + 400, 4 do
		local p, way = Lane.at(lane, s)
		step = math.max(step, (p - at).Magnitude)
		turn = math.max(turn, math.deg(math.acos(math.clamp(way:Dot(along), -1, 1))))
		at, along = p, way
	end
	local turnMap, alongMap = 0, nil
	for s = lane.ZoneStart[last - 1], sb, 4 do
		local _, way = Lane.at(lane, s)
		if alongMap then
			turnMap = math.max(turnMap, math.deg(math.acos(math.clamp(way:Dot(alongMap), -1, 1))))
		end
		alongMap = way
	end
	local narrowMap = 0
	for i = 2, #lane.Points do
		local d = math.abs(lane.Widths[i] - lane.Widths[i - 1])
		if lane.S[i] > sb then
			narrow = math.max(narrow, d)
		elseif lane.S[i] > lane.ZoneStart[last - 1] then
			narrowMap = math.max(narrowMap, d)
		end
	end
	print(
		string.format(
			"      a lap is %.0f studs of lane (%.0f down the map), %.1f over and %.1f down",
			period,
			PERIOD,
			shift.X,
			-shift.Y
		)
	)
	print(
		string.format(
			"      the longest piece past the map %.0f; at the joints at most %.1f degrees turned, %.1f studs gone in 4 (lands 14 to 15: %.1f degrees)",
			jump,
			turn,
			step,
			turnMap
		)
	)
	ok("no gap in the lane past the map", jump < 110, jump)
	ok("every lap of the lane is the same lap, one shift on", worst < 0.6, worst)
	ok("no jump in the lane at a joint", step < 9 and turn <= turnMap + 1)
	print(
		string.format(
			"      the width's biggest step from one point to the next: %.1f past the map, %.1f in lands 14 to 15",
			narrow,
			narrowMap
		)
	)
	ok("no jump in its width either: no bigger a step than in the map", narrow <= narrowMap + 1, narrow)
	ok("the land is the Golden Core, all the way", Lane.zoneAt(lane, lane.Length - 1) == last)
	local lowest = math.huge
	for _, p in lane.Points do
		lowest = math.min(lowest, p.Y)
	end
	print(
		string.format(
			"      the last lap's floor line ends at y %.0f, z %.0f (SplitZ %d)",
			lowest,
			lane.Points[#lane.Points].Z,
			Config.SecondDive.SplitZ
		)
	)
	ok("the last lap stays above where things are destroyed", lowest > KILL + e.Spare, lowest)

	-- which dive: every place of the second dive's laps (to its walls) is in it, every place of the Underworld's is not
	local wrong = 0
	for i, p in lane.Points do
		local side = Vector3.new(lane.Widths[i] / 2 + 60, 0, 0)
		for _, q in { p, p + side, p - side } do
			if Dives.of(q) ~= 2 or Endless.of(q) ~= loop then
				wrong += 1
			end
		end
	end
	local m = Config.Endless
	local mainPath = serde.decode("json", fs.readFile(root .. "/art/map/greybox/path.json")).Path
	local mainShift = Vector3.new(m.ShiftX, m.ShiftY, m.To - m.From)
	local mainWrong = 0
	for _, row in mainPath do
		if row[4] >= m.From and row[4] <= m.To then
			for k = 0, m.Laps do
				local p = Vector3.new(row[2] + 3000, row[3], row[4]) + mainShift * k
				for _, q in { p, p + Vector3.new(row[5] / 2 + 60, 0, 0), p - Vector3.new(row[5] / 2 + 60, 0, 0) } do
					if Dives.of(q) ~= 1 or Endless.of(q) ~= Endless.Main then
						mainWrong += 1
					end
				end
			end
		end
	end
	ok("every lap of the Golden Core is the second dive's", wrong == 0, wrong)
	ok("every lap of the Underworld is the main dive's, out to lap " .. m.Laps, mainWrong == 0, mainWrong)
end

-- the sums, as the server folds a place for its rays
do
	local bad = 0
	local r = require("../endless/world").random(7)
	for _ = 1, 20000 do
		local z = r:NextNumber(0, e.To + PERIOD * laps)
		local p = Vector3.new(r:NextNumber(-16000, -9000), r:NextNumber(-15000, 0), z)
		local base, off = Endless.fold(p)
		local k = math.floor((z - e.From) / PERIOD)
		local inLoop = z >= e.From
		if
			(base + off - p).Magnitude > 0.02
			or (inLoop and (base.Z < e.From - 0.02 or base.Z > e.To + 0.02))
			or (not inLoop and base ~= p)
		then
			bad += 1
		end
		if inLoop and loop:lapOf(z) ~= math.clamp(k, 0, laps) then
			bad += 1
		end
		if inLoop and (loop:beside(base, p) - p).Magnitude > 0.02 and math.abs(base.Z - e.From) < PERIOD * 0.49 then
			bad += 1
		end
	end
	ok("fold and back, 20,000 places of the second dive", bad == 0, bad)
	ok(
		"the odds: nothing in the map, +1% a minute, +10% at most",
		loop:odds(-5) == 1
			and math.abs(loop:odds(175 * 60) - 1.01) < 1e-9
			and math.abs(loop:odds(175 * 600) - 1.1) < 1e-9
			and loop:odds(1e7) == 1.1
	)
	ok(
		"the Underworld's own laps are untouched by it",
		Endless.laps() == 0 and Endless.fold(Vector3.new(3000, -2000, 21000)) == Vector3.new(3000, -2000, 21000)
	)
end

done()
