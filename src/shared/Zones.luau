--!strict
-- The dive's zones as the code sees them: a frame on the lane's floor at each zone's middle (+Z down the lane, +Y up off
-- the floor), its length and width, and the depth where it starts.
-- The server reads them from the map (any instance with a "DiveZones" attribute, else Workspace.ClaudeBlockout.Dive or
-- Workspace.Map.Dive: one child per zone, "01_SHALLOWS" and so on, each holding a BasePart named "Floor"; a zone may set
-- "ZoneName") and falls back to the lands below (FALLBACK). It publishes them to clients
-- as JSON (Net.Folder's "Zones" attribute).
-- The gauge (Hugo, 2026-11-19, "every stud is a meter"): metres are how far below the sea's surface you are, one a
-- stud (Config.Depth, Config.metresAt). A land's Metres is the depth of the lane's floor where it starts, worked out
-- from its marker; the map's old "Metres" attribute (real-ocean depths, 0 to 6,000 m) is no longer read.
local HttpService = game:GetService("HttpService")

local Config = require(script.Parent.Config)
local Dives = require(script.Parent.Dives)

export type Zone = {
	Index: number,
	Name: string,
	Metres: number, -- the depth of the lane's floor where the zone begins (metres = studs below the surface)
	NextMetres: number, -- and where it ends (the next zone's start; the last zone's own end)
	Frame: CFrame,
	Length: number,
	Width: number,
	-- which dive it is in (Shared/Dives): 1 the main dive, 2 the second (lands 11-15, Config.SecondDive)
	Dive: number,
}

local Zones = {}

-- The lands as the place's map has them (read from its markers on 2026-11-19; tools/studio/greybox/00_start.luau in the
-- repo has older, slightly longer lands): each land's name, the floor's start (x, y, z) and end, its width
-- stylua: ignore
local FALLBACK: { { any } } = {
	{ "SHALLOWS", 2999.9, -46.0, 0.0, 3009.6, -80.5, 984.0, 188.5 },
	{ "CORAL REEF", 2986.3, -90.5, 1211.6, 2768.4, -180.3, 3245.9, 279.1 },
	{ "KELP FOREST", 2764.2, -200.7, 3665.6, 2869.8, -311.4, 5707.8, 364.2 },
	{ "SHIPWRECKS", 2850.6, -336.4, 6103.0, 2566.2, -481.1, 8126.0, 378.3 },
	{ "OPEN BLUE", 2526.9, -517.1, 8553.3, 2304.9, -719.4, 10579.1, 448.3 },
	{ "TWILIGHT", 2335.7, -759.5, 11005.4, 2776.7, -938.7, 12997.4, 513.3 },
	{ "MIDNIGHT", 2838.7, -981.0, 13430.1, 3014.7, -1197.9, 15458.9, 559.8 },
	{ "VENTS", 3066.9, -1251.2, 15891.1, 3305.2, -1534.7, 17905.3, 595.7 },
	{ "BONE GRAVEYARD", 3299.9, -1595.0, 18363.3, 3180.4, -1845.6, 20392.4, 669.8 },
	{ "THE UNDERWORLD", 3152.3, -1904.6, 20835.2, 3015.4, -2193.0, 22858.2, 765.7 },
}

-- The depth of a zone's floor at its start (s = -1) or its end (s = 1) (the second dive's gauge goes on from the portal)
local function floorMetres(zone: Zone, s: number): number
	return Config.metresAt((zone.Frame * CFrame.new(0, 0, s * zone.Length / 2)).Position.Y) + Dives.metresAdd(zone.Dive)
end

local function link(list: { Zone }): { Zone }
	for i, zone in list do
		zone.Index = i
		local nextZone: Zone? = list[i + 1]
		if nextZone and nextZone.Dive ~= zone.Dive then
			nextZone = nil -- (the last land of a dive ends where it ends)
		end
		zone.Metres = floorMetres(zone, -1)
		zone.NextMetres = if nextZone then floorMetres(nextZone, -1) else floorMetres(zone, 1)
	end
	return list
end

function Zones.fallback(): { Zone }
	local list: { Zone } = {}
	for _, row in FALLBACK do
		local a = Vector3.new(row[2], row[3], row[4])
		local b = Vector3.new(row[5], row[6], row[7])
		local mid = (a + b) / 2
		-- lookAt points -Z at its target, so look back up the lane to get +Z down it
		table.insert(list, {
			Index = 0,
			Name = row[1],
			Metres = 0,
			NextMetres = 0,
			Frame = CFrame.lookAt(mid, mid - (b - a).Unit),
			Length = (b - a).Magnitude,
			Width = row[8],
			Dive = 1,
		})
	end
	return link(list)
end

local function findDive(): Instance?
	for _, d in workspace:GetDescendants() do
		if d:GetAttribute("DiveZones") then
			return d
		end
	end
	for _, path in { { "ClaudeBlockout", "Dive" }, { "Map", "Dive" } } do
		local at: Instance? = workspace
		for _, name in path do
			at = if at then at:FindFirstChild(name) else nil
		end
		if at then
			return at
		end
	end
	return nil
end

-- The second dive's markers folder (Workspace.PortalAreas.SecondDive.Dive, tools/studio/areas/second), if it is loaded
function Zones.secondFolder(): Instance?
	local areas = workspace:FindFirstChild("PortalAreas")
	local second = areas and areas:FindFirstChild("SecondDive")
	return second and second:FindFirstChild("Dive")
end

-- One zone's floor marker as a zone (unlinked)
local function fromFloor(child: Instance, floor: BasePart, dive: number): Zone
	local name = child:GetAttribute("ZoneName")
	return {
		Index = 0,
		Name = if type(name) == "string" then name else (string.gsub(child.Name, "^%d+_", "")),
		Metres = 0,
		NextMetres = 0,
		Frame = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0),
		Length = floor.Size.Z,
		Width = floor.Size.X,
		Dive = dive,
	}
end

-- Two lands end to end as one: from the first's start to the second's end, as wide as the wider
local function joined(a: Zone, b: Zone): Zone
	local from = (a.Frame * CFrame.new(0, 0, -a.Length / 2)).Position
	local to = (b.Frame * CFrame.new(0, 0, b.Length / 2)).Position
	local mid = (from + to) / 2
	return {
		Index = 0,
		Name = b.Name,
		Metres = 0,
		NextMetres = 0,
		Frame = CFrame.lookAt(mid, mid - (to - from).Unit),
		Length = (to - from).Magnitude,
		Width = math.max(a.Width, b.Width),
		Dive = b.Dive,
	}
end

-- Server only: the second dive's lands from its markers (Config.SecondDive.Merge joins a marker to the land after it),
-- linked as lands FirstLand on, or nil when it is off or not loaded. Each has Dive 2; Index is set by `Zones.join`.
function Zones.discoverSecond(): { Zone }?
	if Config.SecondDive.On ~= 1 then
		return nil
	end
	local dive = Zones.secondFolder()
	if not dive then
		warn("[Zones] Config.SecondDive is on but Workspace.PortalAreas.SecondDive isn't loaded: one dive only")
		return nil
	end
	local children = dive:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)
	local list: { Zone } = {}
	local held: Zone? = nil
	for _, child in children do
		local floor = child:FindFirstChild("Floor")
		if floor and floor:IsA("BasePart") then
			local zone = fromFloor(child, floor, 2)
			if held then
				zone = joined(held, zone)
				held = nil
			end
			if Config.SecondDive.Merge[string.upper(zone.Name)] then
				held = zone
			else
				table.insert(list, zone)
			end
		end
	end
	if held then
		table.insert(list, held)
	end
	if #list == 0 then
		warn("[Zones] " .. dive:GetFullName() .. " has no zone floors: one dive only")
		return nil
	end
	return list
end

-- The main dive's lands, then the second dive's (if any), linked as one list: the second's lands are numbered on from
-- the main dive's (Config.SecondDive.FirstLand is checked against it)
function Zones.join(main: { Zone }, second: { Zone }?): { Zone }
	if not second then
		return main
	end
	if #main + 1 ~= Config.SecondDive.FirstLand then
		warn(
			string.format(
				"[Zones] the main dive has %d lands, but Config.SecondDive.FirstLand is %d",
				#main,
				Config.SecondDive.FirstLand
			)
		)
	end
	local list = table.clone(main)
	for _, zone in second do
		table.insert(list, zone)
	end
	return link(list)
end

-- Server only: the zones from the map, else the fallback
function Zones.discover(): { Zone }
	local dive = findDive()
	if not dive then
		warn("[Zones] no dive markers in Workspace, using the fallback lands")
		return Zones.fallback()
	end
	local children = dive:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)
	local list: { Zone } = {}
	for _, child in children do
		local floor = child:FindFirstChild("Floor")
		if floor and floor:IsA("BasePart") then
			table.insert(list, fromFloor(child, floor, 1))
		end
	end
	if #list == 0 then
		warn("[Zones] " .. dive:GetFullName() .. " has no zone floors, using the fallback lands")
		return Zones.fallback()
	end
	-- make sure every frame's +Z points on down the lane
	if #list >= 2 and (list[2].Frame.Position - list[1].Frame.Position):Dot(list[1].Frame.ZVector) < 0 then
		for _, zone in list do
			zone.Frame *= CFrame.Angles(0, math.pi, 0)
		end
	end
	return link(list)
end

-- Server only: the lane's exact centreline as JSON, if the map's dive folder carries one (v3's "Path", or "LanePath");
-- `folder`: another dive's markers folder (Zones.secondFolder) instead of the main map's
function Zones.pathJson(folder: Instance?): string?
	local dive = folder or findDive()
	if not dive then
		return nil
	end
	for _, name in { "Path", "LanePath" } do
		local json = dive:GetAttribute(name)
		if type(json) == "string" then
			return json
		end
	end
	return nil
end

-- Server only: the big solid things standing in the lane (the map's "BigAssets" attribute on the dive folder: JSON rows
-- of world x, z and radius), for the herd to steer round. Empty with none. `folder`: as for pathJson
function Zones.bigAssets(folder: Instance?): { { number } }
	local dive = folder or findDive()
	local json = dive and dive:GetAttribute("BigAssets")
	if type(json) ~= "string" then
		return {}
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(json)
	end)
	local out = {}
	if ok and type(data) == "table" then
		for _, row in data do
			if
				type(row) == "table"
				and type(row[1]) == "number"
				and type(row[2]) == "number"
				and type(row[3]) == "number"
			then
				table.insert(out, row)
			end
		end
	end
	return out
end

function Zones.encode(list: { Zone }): string
	local out = {}
	for _, zone in list do
		table.insert(out, {
			N = zone.Name,
			M = zone.Metres,
			L = zone.Length,
			W = zone.Width,
			C = { zone.Frame:GetComponents() },
			-- (only for the second dive's lands: off, the JSON is as it always was)
			D = if zone.Dive ~= 1 then zone.Dive else nil,
		})
	end
	return HttpService:JSONEncode(out)
end

function Zones.decode(json: string): { Zone }
	local ok, data = pcall(function()
		return HttpService:JSONDecode(json)
	end)
	if not ok or type(data) ~= "table" then
		return Zones.fallback()
	end
	local list: { Zone } = {}
	for _, row in data do
		table.insert(list, {
			Index = 0,
			Name = row.N,
			Metres = row.M,
			NextMetres = 0,
			Frame = CFrame.new(table.unpack(row.C)),
			Length = row.L,
			Width = row.W,
			Dive = if type(row.D) == "number" then row.D else 1,
		})
	end
	return link(list)
end

-- A point in a zone: x across the lane, h above its floor, s along it from the middle
function Zones.point(zone: Zone, x: number, h: number, s: number): Vector3
	return (zone.Frame * CFrame.new(x, 0, s)).Position + Vector3.new(0, h, 0)
end

-- The zone a point is in (nil before the first one, at the dock), how far along it (0 to 1), and the gauge's metres:
-- how far below the surface the point is, one a stud (0 at the dock; the second dive's go on from the portal's).
-- Only the lands of the dive the point is in (Shared/Dives) are looked at.
function Zones.locate(all: { Zone }, position: Vector3): (Zone?, number, number)
	local dive = Dives.of(position)
	local list = all
	if dive ~= 1 or (all[#all] and all[#all].Dive ~= 1) then
		list = {}
		for _, zone in all do
			if zone.Dive == dive then
				table.insert(list, zone)
			end
		end
	end
	local best: Zone? = nil
	local bestU = 0
	local bestHeight = math.huge
	for _, zone in list do
		local p = zone.Frame:PointToObjectSpace(position)
		if math.abs(p.Z) <= zone.Length / 2 and math.abs(p.Y) < bestHeight then
			best = zone
			bestU = (p.Z + zone.Length / 2) / zone.Length
			bestHeight = math.abs(p.Y)
		end
	end
	if not best and #list > 0 then
		local last = list[#list]
		local p = last.Frame:PointToObjectSpace(position)
		if p.Z > last.Length / 2 then
			return last, 1, Config.metresAt(position.Y) + Dives.metresAdd(dive)
		end
		-- between two lands (on a waving lane their boxes don't meet end to end): the nearer one. Before the first
		-- land (the dock, the lagoon) there is still none.
		local first = list[1]
		if first.Frame:PointToObjectSpace(position).Z >= -first.Length / 2 then
			local gap = math.huge
			for _, zone in list do
				local along = zone.Frame:PointToObjectSpace(position).Z
				local over = math.abs(along) - zone.Length / 2
				if over < gap then
					gap = over
					best = zone
					bestU = if along < 0 then 0 else 1
				end
			end
		end
	end
	if not best then
		return nil, 0, 0
	end
	return best, bestU, Config.metresAt(position.Y) + Dives.metresAdd(dive)
end

return Zones
