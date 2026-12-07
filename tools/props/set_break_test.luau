-- The set pieces and the second dive's props breaking as props do (NULLROOM w4, 2026-12-07; Config.Props.SetBreaks,
-- Shared/PropFolders, server/Lib/PropBricks), offline: the game's own modules on a place built by Rojo, with the map's
-- folders made here and real set pieces read from the loaders Studio is given (tools/studio/greybox and
-- tools/studio/areas/second).
--   1. which folders count as props: both dives' Props, and both dives' Set with SetBreaks 1 (none of Set with 0);
--      never Walls, Ground, Barrier or Seabed;
--   2. a brick's prop: in its folder, or in a Model the endless loop's Stretch has taken in (server/Lib/Stretch in a
--      streaming place, before 2026-12-07);
--   3. what one hit takes out of a real set piece (Midnight's light, main Set_21: 2 solid bricks of 49; the Glitch Sea's,
--      second Set_27: 2 of 268; a gate, main Set_0): every brick, glow and smoke too, and of a prop only its solid ones;
--      a brick out is never taken twice;
--   4. the rebuild gives each brick the solidity it had: glow and smoke come back not solid, stone solid.
-- usage, from the repo: rojo build -o $TMPDIR/place.rbxl && lune run tools/props/set_break_test.luau $TMPDIR/place.rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Harness = require("../index/harness")

local Vector3 = roblox.Vector3
local Instance = roblox.Instance

local world = Harness.open(process.args[1] or "place.rbxl")
local Config = world.require(world.find("ReplicatedStorage.Shared.Config"))
local PropFolders = world.require(world.find("ReplicatedStorage.Shared.PropFolders"))
local PropBricks = world.require(world.find("ServerScriptService.Server.Lib.PropBricks"))
local ok, done = Harness.tally()

-- a set piece's bricks, from the loader files: { Name, Solid, Position, Size }
type Brick = { Name: string, Solid: boolean, Position: any, Size: any }
local function readModel(dir: string, key: string): { Brick }
	local bricks: { Brick } = {}
	for _, file in fs.readDir(dir) do
		if string.match(file, "_parts%.luau$") then
			local text = fs.readFile(dir .. "/" .. file)
			local models = string.match(text, "local MODELS = (%b{})") :: string
			local index: number? = nil
			local i = 0
			for name in string.gmatch(models, '"([^"]*)"') do
				if name == key then
					index = i
				end
				i += 1
			end
			if index ~= nil then
				local names: { string } = {}
				for name in string.gmatch(string.match(text, "local NAMES = (%b{})") :: string, '"([^"]*)"') do
					table.insert(names, name)
				end
				local folders: { string } = {}
				for name in string.gmatch(string.match(text, "local FOLDERS = (%b{})") :: string, '"([^"]*)"') do
					table.insert(folders, name)
				end
				local rows = serde.decode("json", string.match(text, "%[==%[(.-)%]==%]") :: string)
				for _, r in rows do
					if r[3] == index and folders[r[1] + 1] == "Lane/Set" then
						table.insert(bricks, {
							Name = names[r[2] + 1],
							Solid = bit32.band(r[5], 1) ~= 0,
							Position = Vector3.new(r[6], r[7], r[8]),
							Size = Vector3.new(r[9], r[10], r[11]),
						})
					end
				end
			end
		end
	end
	return bricks
end

-- 1, 2: the folders, made in the place's Workspace as the loaders make them
local workspace = world.place:GetService("Workspace")
local function folder(parent: any, name: string): any
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function lane(map: any): { [string]: any }
	local l = folder(map, "Lane")
	local out = {}
	for _, name in { "Seabed", "Ground", "Walls", "Far", "Props", "Trim", "Barrier", "Set" } do
		out[name] = folder(l, name)
	end
	return out
end
local mainMap = folder(workspace, "ClaudeBlockout")
local main = lane(mainMap)
local second = lane(folder(folder(workspace, "PortalAreas"), "SecondDive"))
local function model(parent: any, name: string): any
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	local p = Instance.new("Part")
	p.Name = "Brick"
	p.Parent = m
	return m, p
end
local coral, coralBrick = model(main.Props, "pagoda_coral_1")
local mound, moundBrick = model(second.Props, "flesh_mound_1")
local tower, towerBrick = model(main.Set, "Set_21")
local gate, gateBrick = model(second.Set, "Set_0")
local wall = Instance.new("Part")
wall.Parent = main.Walls

Config.Props.SetBreaks = 1
local list = PropFolders.list()
local has: { [any]: boolean } = {}
for _, f in list do
	has[f] = true
end
ok("SetBreaks 1: four folders", #list == 4, #list)
ok("both dives' Props and Set", has[main.Props] and has[main.Set] and has[second.Props] and has[second.Set])
ok(
	"no Walls, Ground, Barrier or Seabed",
	not (has[main.Walls] or has[main.Ground] or has[main.Barrier] or has[main.Seabed])
)
ok("a main prop's brick", PropFolders.propOf(coralBrick) == coral)
ok("a second-dive prop's brick", PropFolders.propOf(moundBrick) == mound)
ok("a main set piece's brick", PropFolders.propOf(towerBrick) == tower)
ok("a second-dive gate's brick", PropFolders.propOf(gateBrick) == gate)
ok("a wall is no prop", PropFolders.propOf(wall) == nil)
ok("a set piece counts every brick", PropFolders.everyBrick(tower) and PropFolders.everyBrick(gate))
ok("a prop counts its solid ones", not PropFolders.everyBrick(coral) and not PropFolders.everyBrick(mound))
ok("contains: in, and not", PropFolders.contains(gateBrick) and not PropFolders.contains(wall))
-- (the endless loop's holder, server/Lib/Stretch before this change: a Model "Stretch" in the folder)
local stretch = Instance.new("Model")
stretch.Name = "Stretch"
stretch.Parent = main.Set
tower.Parent = stretch
ok("a set piece inside the loop's Stretch is still one", PropFolders.propOf(towerBrick) == tower)
tower.Parent = main.Set
stretch:Destroy()
-- (a set piece with no solid brick: the second dive's comets, Set_5638 to Set_5642; marked by the server, no prop)
local comet, cometBrick = model(second.Set, "Set_5642")
cometBrick.CanCollide = false
local glowOnly = Instance.new("Part")
glowOnly.CanCollide = false
glowOnly.Parent = tower -- (a mixed piece: one glow brick beside its stone)
local marked = PropFolders.markGhosts(second.Set:GetChildren()) + PropFolders.markGhosts(main.Set:GetChildren())
ok("only the all-glow piece is marked", marked == 1 and comet:GetAttribute(PropFolders.Ghost) == true, marked)
ok("an all-glow piece is no prop", PropFolders.propOf(cometBrick) == nil)
ok("a mixed piece's glow brick is its prop's", PropFolders.propOf(glowOnly) == tower)
ok("marking twice marks nothing more", PropFolders.markGhosts(second.Set:GetChildren()) == 0)
local realComet = readModel("tools/studio/areas/second", "Set_5642")
local cometSolid = 0
for _, b in realComet do
	cometSolid += if b.Solid then 1 else 0
end
ok("the real Set_5642 has no solid brick (" .. #realComet .. " bricks)", #realComet > 0 and cometSolid == 0)
local _, before = PropFolders.list()
Config.Props.SetBreaks = 0
local off, after = PropFolders.list()
ok("SetBreaks 0: only the two Props folders", #off == 2, #off)
ok("the version changes with the list", after ~= before)
ok(
	"SetBreaks 0: a set piece is no prop",
	PropFolders.propOf(towerBrick) == nil and PropFolders.propOf(gateBrick) == nil
)
ok("SetBreaks 0: props still are", PropFolders.propOf(coralBrick) == coral and PropFolders.propOf(moundBrick) == mound)
Config.Props.SetBreaks = 1
mainMap.Parent = nil
local gone = PropFolders.list()
ok("a map taken away is looked for again at once", #gone == 2, #gone)
mainMap.Parent = workspace

-- 3, 4: one hit on real set pieces, by PropBricks with stand-in bricks
local function bricksOf(real: { Brick }): { any }
	local list = {}
	for _, b in real do
		table.insert(list, {
			Name = b.Name,
			Position = b.Position,
			Size = b.Size,
			CanCollide = b.Solid,
			Parent = true,
			IsA = function(_, class: string)
				return class == "BasePart"
			end,
		})
	end
	return list
end
local p = Config.Props
local function strike(label: string, dir: string, key: string)
	local real = readModel(dir, key)
	ok(label .. ": read from the loader", #real > 0, #real)
	local bricks = bricksOf(real)
	local solid, glow = 0, 0
	for _, b in bricks do
		if b.CanCollide then
			solid += 1
		else
			glow += 1
		end
	end
	-- the hit: at its lowest solid brick (a fish's nose there), touching it and whatever is within 6 studs of it
	local low: any = nil
	for _, b in bricks do
		if b.CanCollide and (low == nil or b.Position.Y < low.Position.Y) then
			low = b
		end
	end
	local at = low.Position
	local tagged: { [any]: boolean } = {}
	local function isOut(b: any): boolean
		return tagged[b] == true
	end
	local function touch(every: boolean): { [any]: boolean }
		local t = {}
		for _, b in bricks do
			if (b.Position - at).Magnitude <= 6 + b.Size.Magnitude / 2 and PropBricks.standing(b, every, isOut) then
				t[b] = true
			end
		end
		return t
	end
	local lowest = at.Y - 0.01
	local asProp = PropBricks.pick(bricks, touch(false), lowest, at, p.Topple, 1000, false, isOut)
	local asSet = PropBricks.pick(bricks, touch(true), lowest, at, p.Topple, 1000, true, isOut)
	local propGlow, setGlow = 0, 0
	for _, b in asProp do
		propGlow += if b.CanCollide then 0 else 1
	end
	for _, b in asSet do
		setGlow += if b.CanCollide then 0 else 1
	end
	print(
		string.format(
			"    %s %s: %d bricks (%d solid); one hit takes %d as a prop (%d glow or smoke), %d as a set piece (%d glow or smoke)",
			label,
			key,
			#bricks,
			solid,
			#asProp,
			propGlow,
			#asSet,
			setGlow
		)
	)
	ok(label .. ": as a prop, only solid bricks", propGlow == 0)
	-- (the glow and smoke the rule reaches: touched, or above the lowest touched and within Topple across)
	local reached = 0
	local touchedAll = touch(true)
	for _, b in bricks do
		local off = b.Position - at
		local above = b.Position.Y > lowest and Vector3.new(off.X, 0, off.Z).Magnitude <= p.Topple
		if not b.CanCollide and (touchedAll[b] or above) then
			reached += 1
		end
	end
	ok(
		label .. ": as a set piece, its glow and smoke too (" .. reached .. " in reach)",
		setGlow == reached and (glow == 0 or reached == 0 or setGlow > 0),
		setGlow
	)
	ok(label .. ": no fewer than as a prop", #asSet >= #asProp)
	ok(
		label .. ": MaxLoose holds",
		#PropBricks.pick(bricks, touch(true), lowest, at, p.Topple, p.MaxLoose, true, isOut) <= p.MaxLoose
	)
	-- out, as PropService does: not solid, tagged, how solid it was kept
	local was: { [any]: boolean } = {}
	for _, b in asSet do
		was[b] = PropBricks.takeOut(b)
		tagged[b] = true
	end
	local again = PropBricks.pick(bricks, touch(true), lowest, at, p.Topple, 1000, true, isOut)
	local twice = false
	for _, b in again do
		twice = twice or tagged[b] == true
	end
	ok(label .. ": a brick out is never taken twice", not twice)
	local allOff = true
	for _, b in asSet do
		allOff = allOff and not b.CanCollide
	end
	ok(label .. ": bricks out are not solid", allOff)
	PropBricks.putBack(asSet, was)
	local right = true
	for i, b in bricks do
		right = right and b.CanCollide == real[i].Solid
	end
	ok(label .. ": rebuilt, each brick as solid as it was (glow and smoke not)", right)
end
strike("main Midnight light", "tools/studio/greybox", "Set_21")
strike("main Open Blue gate", "tools/studio/greybox", "Set_0")
strike("second Glitch Sea piece", "tools/studio/areas/second", "Set_27")
strike("second Golden Core gate", "tools/studio/areas/second", "Set_52")
-- (the old way, a brick nobody kept: back solid)
local lone = bricksOf({ { Name = "Brick", Solid = true, Position = Vector3.zero, Size = Vector3.one } })
lone[1].CanCollide = false
PropBricks.putBack(lone, {})
ok("a brick with nothing kept comes back solid (as before)", lone[1].CanCollide == true)

done()
