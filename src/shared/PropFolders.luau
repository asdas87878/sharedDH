--!strict
-- Where the map's breakable things are (Config.Props; NULLROOM w4, 2026-12-07, Hugo's playtest: "a lot of bigger
-- objects aren't treated as breakable"). Every file that breaks a prop, sees through one or leaves props out of its
-- rays asks here, so they all mean the same things:
--   the props of both dives: ClaudeBlockout.Lane.Props and PortalAreas.SecondDive.Lane.Props (before this only the
--   main dive's were read: the second dive's never broke, and the server's crash ray charged a crash for them);
--   and with Props.SetBreaks 1, the set pieces of both (Lane.Set: the later lands' gates and big lit heroes,
--   tools/map/setpieces.py and areas.py). Built as landmarks that never break, they were the riding rays' walls: a
--   fish rode along them, was lifted over them, and a head-on touch was a Crash.
-- The map's own boundary (Lane/Walls, Ground, Barrier, Seabed) is never here: it stays solid.
-- A set piece breaks by every brick it has (its glow and smoke are most of some: Midnight's lights are 2 solid bricks
-- of 49), a prop by its solid bricks only, as before (PropFolders.everyBrick).
-- Plain lookups, the same on the server and every client. The list is looked for again when a folder has gone (the
-- map rebuilt in Studio) and every RESCAN seconds (a map loaded, or streamed in, later).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Endless = require(ReplicatedStorage.Shared.Endless)

local PropFolders = {}

local RESCAN = 2

local list: { Instance } = {}
local member: { [Instance]: boolean } = {}
local version = 0
local scannedAt = -math.huge
local setsWere: boolean? = nil

-- The maps whose Lane folders hold props: the main dive's, then the second dive's (either may be missing)
local function maps(): { Instance }
	local found: { Instance } = {}
	local main = workspace:FindFirstChild("ClaudeBlockout")
	if main then
		table.insert(found, main)
	end
	local areas = workspace:FindFirstChild("PortalAreas")
	local second = areas and areas:FindFirstChild("SecondDive")
	if second then
		table.insert(found, second)
	end
	return found
end

-- Whether the set pieces break (Props.SetBreaks; read live)
function PropFolders.setsBreak(): boolean
	return (Config.Props.SetBreaks or 0) ~= 0
end

local function scan()
	scannedAt = os.clock()
	local sets = PropFolders.setsBreak()
	local now: { Instance } = {}
	for _, map in maps() do
		local lane = map:FindFirstChild("Lane")
		if lane then
			local props = lane:FindFirstChild("Props")
			if props then
				table.insert(now, props)
			end
			local set = if sets then lane:FindFirstChild("Set") else nil
			if set then
				table.insert(now, set)
			end
		end
	end
	local same = #now == #list and sets == setsWere
	if same then
		for i, folder in now do
			if list[i] ~= folder then
				same = false
				break
			end
		end
	end
	setsWere = sets
	if not same then
		list = now
		member = {}
		for _, folder in now do
			member[folder] = true
		end
		version += 1
	end
end

-- The folders, and a number that changes whenever the list does (so a caller sets its filters again only then)
function PropFolders.list(): ({ Instance }, number)
	local stale = os.clock() - scannedAt >= RESCAN or PropFolders.setsBreak() ~= setsWere
	if not stale then
		for _, folder in list do
			if not folder:IsDescendantOf(workspace) then
				stale = true
				break
			end
		end
	end
	if stale then
		scan()
	end
	return list, version
end

-- The folder of the lane a prop's Model is in, if it is one of ours (a Model the endless loop's Stretch, or a
-- streaming chunk, has taken in counts as in its folder: Endless.folder)
-- (asked for every brick a query finds, so the common case is one lookup; the callers have asked list() already)
function PropFolders.folderOf(model: Instance): Instance?
	local parent = model.Parent
	if parent and member[parent] then
		return parent
	end
	local folder = Endless.folder(model)
	return if folder and member[folder] then folder else nil
end

-- A set piece with no solid brick at all (the second dive's comets and falling stars, all glow, in open water): it
-- never stopped anything, so it is no prop either (no stun, no break). The server marks them with this attribute when
-- it first readies the folder, before anything is broken (PropFolders.markGhosts)
PropFolders.Ghost = "PropGhost"

-- The prop (its Model) a brick belongs to, or nil if the brick is not a prop's (call list() first, once a frame or a
-- query: the folders are what it found)
function PropFolders.propOf(part: Instance): Instance?
	local model = part.Parent
	if not model or not model:IsA("Model") then
		return nil
	end
	local folder = PropFolders.folderOf(model)
	if not folder or (folder.Name == "Set" and model:GetAttribute(PropFolders.Ghost) == true) then
		return nil
	end
	return model
end

-- Server, once a folder: marks the set pieces that have bricks but no solid one (PropFolders.Ghost). `models`: the folder's models
-- (a Stretch holder's taken out). Returns how many it marked.
function PropFolders.markGhosts(models: { Instance }): number
	local marked = 0
	for _, model in models do
		if model:IsA("Model") and model:GetAttribute(PropFolders.Ghost) == nil then
			local any, solid = false, false
			for _, brick in model:GetChildren() do
				if brick:IsA("BasePart") then
					any = true
					if brick.CanCollide then
						solid = true
						break
					end
				end
			end
			if any and not solid then
				model:SetAttribute(PropFolders.Ghost, true)
				marked += 1
			end
		end
	end
	return marked
end

-- Whether every brick of a prop counts, not only its solid ones: a set piece's (Lane/Set)
function PropFolders.everyBrick(model: Instance): boolean
	local folder = Endless.folder(model)
	return folder ~= nil and folder.Name == "Set"
end

-- Whether a thing is inside one of the folders (a ray's hit)
function PropFolders.contains(thing: Instance): boolean
	for _, folder in (PropFolders.list()) do
		if thing:IsDescendantOf(folder) then
			return true
		end
	end
	return false
end

return PropFolders
