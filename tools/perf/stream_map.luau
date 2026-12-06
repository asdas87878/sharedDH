--!nocheck
-- Streaming for Ride a Fish, the place switch (perf round 3, docs/perf/round3.md). Edit mode, through studio-runner:
--   node ~/Projects/studio-runner/studio-run.mjs tools/perf/stream_map.luau MODE='"status"'
--   node ~/Projects/studio-runner/studio-run.mjs tools/perf/stream_map.luau MODE='"apply"'    (then save / publish)
--   node ~/Projects/studio-runner/studio-run.mjs tools/perf/stream_map.luau MODE='"undo"'     (back to how it was)
-- "apply" does, in this order, and each step remembers what it changed so "undo" puts it back exactly:
--   1. the dock (ClaudeBlockout.Dock, a Folder) becomes a Model of the same name, ModelStreamingMode Persistent: every
--      player has the whole hub, the tanks, the stalls, the spawn and the gate at all times, as before; the same for
--      Surface (the water) and Dive (the deep floors): PERSIST below;
--   2. the loose parts of each folder of the lane (not Props, not Barrier) go into Models of one cell each (CELL studs
--      across, CELL_Y high), Model.LevelOfDetail = LOD, so a stretch that is streamed out still draws as a coarse
--      stand-in: the lane's whole length reads from the dock. A model a cell keeps the lane's two sides apart (one
--      model over both would wrap the water between them). The stretch the Underworld repeats and the tail past it
--      stay loose (server/Lib/Stretch and FishService.putTailAway read them one by one; 20,000 studs out, the fog has
--      them anyway); the Lane folder's attribute "StreamLod" records the LOD used;
--   3. each prop's Model (and any other model in a lane folder) gets PROPS_LOD;
--   4. Workspace: StreamingEnabled true and the radii, StreamOutBehavior, StreamingIntegrityMode, PredictiveStreamingMode.
-- Idempotent: "apply" twice changes nothing more. "status" counts and changes nothing. Yields as it goes (Studio
-- stays live). A full map reload (tools/studio/load_greybox.py) rebuilds the dock as a Folder and the lane loose: run
-- "apply" again after one.
local MODE = "status"
local CELL = 192 -- studs across a cell (x and z)
local CELL_Y = 192 -- studs high
local LOD = "StreamingMesh" -- the lane's cells: "StreamingMesh", "SLIM" or "Disabled"
local PROPS_LOD = "Disabled" -- the props
local TARGET = 1280 -- Workspace.StreamingTargetRadius
local MIN = 320 -- Workspace.StreamingMinRadius (the client's floor and wall rays reach 260 to 300: Lib/Course)
local OUT = "Opportunistic" -- Workspace.StreamOutBehavior
local INTEGRITY = "Disabled" -- Workspace.StreamingIntegrityMode: never pause a rider (StreamService asks ahead)
local PREDICT = "Enabled" -- Workspace.PredictiveStreamingMode (respawns on the dock come in first)
local SKIP = { Props = true, Barrier = true } -- folders of the lane left loose (props get PROPS_LOD on their models)

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Endless = require(ReplicatedStorage.Shared.Endless)
local CHUNK = Endless.Chunk or "StreamChunk" -- (Studio keeps a required module cached after a push) the attribute that marks a cell's model (its value: the folder's name)
local WAS = "StreamLodWas" -- on a model whose LevelOfDetail we set: what it was
local WAS_FOLDER = "StreamWasFolder" -- on the dock's Model: it was a Folder
local WS_WAS = "StreamWorkspaceWas" -- on Workspace: JSON of the properties as they were

local map = workspace:FindFirstChild("ClaudeBlockout")
assert(map, "no Workspace.ClaudeBlockout")
local lane = map:FindFirstChild("Lane")
assert(lane, "no ClaudeBlockout.Lane")

local report = { mode = MODE, folders = {}, dock = {}, props = {}, workspace = {} }
local budget = 0
local function breathe(n: number?)
	budget += n or 1
	if budget >= 2000 then
		budget = 0
		task.wait()
	end
end

local function partsUnder(inst: Instance): number
	local n = if inst:IsA("BasePart") then 1 else 0
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- Whether a loose part of a lane folder must stay loose: the Underworld's stretch or the tail past it
local function keptLoose(folder: Instance, part: BasePart): boolean
	local z = part.Position.Z
	return Endless.belongs(folder.Name, part.Name, z) or Endless.tail(folder.Name, part.Name, z)
end

---------------------------------------------------------------------------------------------------------------- dock
-- The map's folders every player has whole at all times (each becomes a Persistent Model of the same name):
--   Dock     the hub, tanks, stalls, spawn and gate;
--   Surface  the sea tiles and the water's own kit (its WaterLook script waits for WaterKit.Slab before it makes the
--            water's layers: streamed, that wait lasted until the rider passed the slab);
--   Dive     each land's deep floor (10 parts).
local PERSIST = { "Dock", "Surface", "Dive" }

local function dockStatus()
	for _, name in PERSIST do
		local dock = map:FindFirstChild(name)
		report.dock[name] = {
			class = dock and dock.ClassName,
			parts = dock and partsUnder(dock) or 0,
			mode = dock and dock:IsA("Model") and dock.ModelStreamingMode.Name or nil,
			wasFolder = dock and dock:GetAttribute(WAS_FOLDER) or nil,
		}
	end
end

local function swapClass(from: Instance, class: string): Instance
	local to = Instance.new(class)
	to.Name = from.Name
	for name, value in from:GetAttributes() do
		to:SetAttribute(name, value)
	end
	for _, tag in from:GetTags() do
		to:AddTag(tag)
	end
	for _, child in from:GetChildren() do
		child.Parent = to
		breathe()
	end
	to.Parent = from.Parent
	from:Destroy()
	return to
end

local function dockApply()
	for _, name in PERSIST do
		local dock = map:FindFirstChild(name)
		assert(dock, "no ClaudeBlockout." .. name)
		if dock:IsA("Folder") then
			dock = swapClass(dock, "Model")
			dock:SetAttribute(WAS_FOLDER, true)
		end
		dock.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
end

local function dockUndo()
	for _, name in PERSIST do
		local dock = map:FindFirstChild(name)
		if dock and dock:IsA("Model") and dock:GetAttribute(WAS_FOLDER) then
			dock:SetAttribute(WAS_FOLDER, nil)
			swapClass(dock, "Folder")
		end
	end
end

---------------------------------------------------------------------------------------------------------------- lane
local function cellOf(p: Vector3): string
	return `{math.floor(p.X / CELL)},{math.floor(p.Y / CELL_Y)},{math.floor(p.Z / CELL)}`
end

local function laneStatus()
	for _, folder in lane:GetChildren() do
		local row = { loose = 0, kept = 0, chunks = 0, chunkParts = 0, models = 0, modelParts = 0, other = 0, cells = 0 }
		local cells = {}
		for _, child in folder:GetChildren() do
			if child:GetAttribute(CHUNK) ~= nil then
				row.chunks += 1
				row.chunkParts += #child:GetChildren()
			elseif child:IsA("BasePart") then
				if keptLoose(folder, child) then
					row.kept += 1
				else
					row.loose += 1
					local key = cellOf(child.Position)
					if not cells[key] then
						cells[key] = true
						row.cells += 1
					end
				end
			elseif child:IsA("Model") then
				row.models += 1
				row.modelParts += partsUnder(child)
			else
				row.other += 1
			end
			breathe()
		end
		row.skip = SKIP[folder.Name] == true
		report.folders[folder.Name] = row
	end
	report.lod = lane:GetAttribute("StreamLod")
end

local function laneApply()
	local lod = Enum.ModelLevelOfDetail[LOD]
	for _, folder in lane:GetChildren() do
		if not SKIP[folder.Name] then
			local cells: { [string]: Model } = {}
			for _, child in folder:GetChildren() do
				if child:GetAttribute(CHUNK) ~= nil then
					cells[child.Name] = child
				end
			end
			for _, child in folder:GetChildren() do
				if child:IsA("BasePart") and not keptLoose(folder, child) then
					local key = cellOf(child.Position)
					local model = cells[key]
					if not model then
						model = Instance.new("Model")
						model.Name = key
						model:SetAttribute(CHUNK, folder.Name)
						model.ModelStreamingMode = Enum.ModelStreamingMode.Default
						model.Parent = folder
						cells[key] = model
					end
					child.Parent = model
					breathe()
				end
			end
			for _, model in cells do
				model.LevelOfDetail = lod
			end
		end
	end
	lane:SetAttribute("StreamLod", LOD)
end

local function laneUndo()
	for _, folder in lane:GetChildren() do
		for _, child in folder:GetChildren() do
			if child:GetAttribute(CHUNK) ~= nil then
				for _, part in child:GetChildren() do
					part.Parent = folder
					breathe()
				end
				child:Destroy()
			end
		end
	end
	lane:SetAttribute("StreamLod", nil)
end

---------------------------------------------------------------------------------------------------------------- props
local function propsEach(f: (Model) -> ())
	for _, folder in lane:GetChildren() do
		for _, child in folder:GetChildren() do
			if child:IsA("Model") and child:GetAttribute(CHUNK) == nil and child.Name ~= Endless.Stretch then
				f(child)
				breathe()
			end
		end
	end
end

local function propsStatus()
	local by = {}
	propsEach(function(m)
		by[m.LevelOfDetail.Name] = (by[m.LevelOfDetail.Name] or 0) + 1
	end)
	report.props = by
end

local function propsApply()
	local lod = Enum.ModelLevelOfDetail[PROPS_LOD]
	propsEach(function(m)
		if m:GetAttribute(WAS) == nil then
			m:SetAttribute(WAS, m.LevelOfDetail.Name)
		end
		m.LevelOfDetail = lod
	end)
end

local function propsUndo()
	propsEach(function(m)
		local was = m:GetAttribute(WAS)
		if type(was) == "string" then
			m.LevelOfDetail = Enum.ModelLevelOfDetail[was]
			m:SetAttribute(WAS, nil)
		end
	end)
end

------------------------------------------------------------------------------------------------------------- workspace
local PROPS = {
	"StreamingEnabled",
	"StreamingTargetRadius",
	"StreamingMinRadius",
	"StreamOutBehavior",
	"StreamingIntegrityMode",
	"PredictiveStreamingMode",
	"ModelStreamingBehavior",
}

local function wsRead(): { [string]: any }
	local out = {}
	for _, name in PROPS do
		local ok, value = pcall(function()
			return workspace[name]
		end)
		out[name] = if not ok then "?" elseif typeof(value) == "EnumItem" then value.Name else value
	end
	return out
end

local function wsSet(name: string, value: any): string?
	local ok, problem = pcall(function()
		local now = workspace[name]
		workspace[name] = if typeof(now) == "EnumItem" then (Enum :: any)[tostring(now.EnumType)][value] else value
	end)
	return if ok then nil else tostring(problem)
end

local function wsApply()
	if workspace:GetAttribute(WS_WAS) == nil then
		workspace:SetAttribute(WS_WAS, HttpService:JSONEncode(wsRead()))
	end
	local want = {
		StreamingEnabled = true,
		StreamingTargetRadius = TARGET,
		StreamingMinRadius = MIN,
		StreamOutBehavior = OUT,
		StreamingIntegrityMode = INTEGRITY,
		PredictiveStreamingMode = PREDICT,
	}
	local failed = {}
	for name, value in want do
		local problem = wsSet(name, value)
		if problem then
			failed[name] = problem
		end
	end
	report.workspaceFailed = failed
end

local function wsUndo()
	local raw = workspace:GetAttribute(WS_WAS)
	if type(raw) ~= "string" then
		return
	end
	local was = HttpService:JSONDecode(raw)
	local failed = {}
	for _, name in PROPS do
		if was[name] ~= nil and was[name] ~= "?" then
			local problem = wsSet(name, was[name])
			if problem then
				failed[name] = problem
			end
		end
	end
	report.workspaceFailed = failed
	if next(failed) == nil then
		workspace:SetAttribute(WS_WAS, nil)
	end
end

------------------------------------------------------------------------------------------------------------------ run
local began = os.clock()
if MODE == "apply" then
	dockApply()
	laneApply()
	propsApply()
	wsApply()
elseif MODE == "undo" then
	wsUndo()
	propsUndo()
	laneUndo()
	dockUndo()
elseif MODE ~= "status" then
	error("MODE is status, apply or undo")
end
dockStatus()
laneStatus()
propsStatus()
report.workspace = wsRead()
report.seconds = math.floor((os.clock() - began) * 10) / 10
report.parts = partsUnder(map)
return HttpService:JSONEncode(report)
