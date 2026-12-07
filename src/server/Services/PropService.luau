--!strict
-- Props that break (Config.Props; Hugo, 2026-11-13, in place of 2026-11-11's). The map's props are Models of loose
-- boxes in Workspace.ClaudeBlockout.Lane.Props (tools/map/greybox_luau.py: every box anchored); since 2026-12-07
-- (NULLROOM w4) also the second dive's (PortalAreas.SecondDive.Lane.Props) and both dives' set pieces (Lane.Set,
-- Props.SetBreaks): Shared/PropFolders says which folders, Lib/PropBricks which bricks. Who breaks which:
-- a ridden fish by its size against the prop's (Config.propBreak, Hugo 2026-11-18: small things for anyone, a bigger
-- prop for a bigger fish, everything for a Breaker), a wild one by Config.breaks. A fish that doesn't break a prop,
-- and every rider in the hop, goes straight through it, which costs this file nothing: nothing of the game's is
-- stopped by a prop any more.
-- Each prop carries its size (the attribute PropSize: Config.boxSize of its bounding box, written here when the
-- props are found), so the server and the rider's screen judge it by the same number.
-- A fish swimming into props (RideService for a ridden fish, FishService for a wild one inside a big thing's circle)
-- calls PropService.hit: the boxes it touches of the props it breaks are out, and so are the boxes of the same prop
-- resting on them. The boxes still in place stay.
-- WHAT THE SERVER KEEPS is only which boxes are out and when the prop is back:
--   a box that is out carries the CollectionService tag "PropOut" (PropService.Tag) and isn't solid;
--   its prop (the Model) carries BreakAt (where it was hit), BreakVel (the fish's velocity) and BreakT (the server's
--   clock, workspace:GetServerTimeNow()), written before the tags of that hit;
--   a prop that builds itself back loses the tags and gets RebuildT (the server's clock).
-- The boxes themselves never move here. Every player's own machine hides the tagged boxes, throws copies of them
-- from BreakAt along BreakVel, fades those out, and fades the real ones back in when the tag goes
-- (client/Controllers/PropController). A player who joins late, or whose machine loads that part of the map later,
-- finds the tags and sees the prop as it is. Nothing flying is solid or seen by any ray, so it can't block, trap or
-- slow anyone.
-- A broken prop builds itself back once no player has been within Props.RegenRadius of it for Props.RegenDelay
-- seconds: never in front of a rider.
-- Players' characters don't collide with props (collision groups "Riders" and "Props"), and a character that is
-- riding a fish collides with nothing (group "Riding", PropService.riding below).
local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Endless = require(game:GetService("ReplicatedStorage").Shared.Endless)
local PropBricks = require(script.Parent.Parent.Lib.PropBricks)
local PropFolders = require(game:GetService("ReplicatedStorage").Shared.PropFolders)

-- a prop with boxes out: the boxes, how solid each was, its middle, and since when no player has been near it (nil:
-- one is)
type Broken = { Out: { BasePart }, Was: { [BasePart]: boolean }, Centre: Vector3, ClearSince: number? }

local PropService = {}

PropService.Tag = "PropOut"

local folders: { Instance } = {}
local folderVersion = -1
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
-- (every brick is found: a set piece's glow counts; Lib/PropBricks.standing sorts out the rest, a prop's dressing and
-- the boxes already out)
overlap.RespectCanCollide = false
local broken: { [Instance]: Broken } = {}

local function isOut(part: BasePart): boolean
	return CollectionService:HasTag(part, PropService.Tag)
end

-- A prop's size (Config.boxSize of its bounding box), kept on it as PropSize
function PropService.sizeOf(model: Instance): number
	local size = model:GetAttribute("PropSize")
	if type(size) == "number" then
		return size
	end
	local box = Vector3.zero
	if model:IsA("Model") then
		local _, extent = model:GetBoundingBox()
		box = extent
	elseif model:IsA("BasePart") then
		box = model.Size
	end
	local measured = Config.boxSize(box)
	model:SetAttribute("PropSize", measured)
	return measured
end

-- The map's props folders (Shared/PropFolders), looked for when needed: the map can be rebuilt in Studio while the
-- game runs, and the second dive can load later. A folder new to us is made ready once: its bricks go in the
-- collision group "Props" (characters off a fish pass through them, as through every prop since 2026-11-13; the
-- second dive's props and the set pieces were left in Default and bumped a floating rider), and each prop's size
-- is written on it.
local ready: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function props(): { Instance }
	local list, version = PropFolders.list()
	if version == folderVersion then
		return folders
	end
	folderVersion = version
	folders = list
	overlap.FilterDescendantsInstances = list
	for _, folder in list do
		if not ready[folder] then
			ready[folder] = true
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") then
					d.CollisionGroup = "Props"
				end
			end
			local models: { Instance } = {}
			for _, model in folder:GetChildren() do
				if model.Name == Endless.Stretch then -- (the endless loop's holder in a streaming place: its models)
					for _, inner in model:GetChildren() do
						table.insert(models, inner)
					end
				else
					table.insert(models, model)
				end
			end
			for _, model in models do
				PropService.sizeOf(model)
			end
			-- (a set piece with no solid brick, all glow in open water, never stopped anything: no prop either)
			if folder.Name == "Set" then
				PropFolders.markGhosts(models)
			end
		end
	end
	return folders
end

-- A player's character passes through props (see the top of this file)
function PropService.passThrough(character: Model)
	local function mark(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = if character:GetAttribute("Riding") then "Riding" else "Riders"
		end
	end
	for _, d in character:GetDescendants() do
		mark(d)
	end
	character.DescendantAdded:Connect(mark)
end

-- On a fish, a rider's body touches nothing at all (group "Riding"); off it, it is solid to the map again. The fish
-- is kept in open water by its own steering's rays, from the fish's middle (Lib/Course). The rider sits above that,
-- and their body caught on what those rays pass under, the lip of the ground on top of a low wall and the end of the
-- next slab along it: the fish was held still there with nothing in its way (grey-box 15, 2026-11-13: measured at
-- 1 stud a second, 30 degrees into a terrace wall 2,750 studs down; docs/playtests/2026-11-13-wall-hop.md).
function PropService.riding(character: Model, on: boolean)
	if (character:GetAttribute("Riding") == true) == on then
		return
	end
	character:SetAttribute("Riding", if on then true else nil)
	local group = if on then "Riding" else "Riders"
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = group
		end
	end
end

-- The prop builds itself back: its boxes are as solid as they were and lose their tag (each machine fades them in)
local function rebuild(model: Instance, b: Broken)
	broken[model] = nil
	if not model.Parent then
		return
	end
	PropBricks.putBack(b.Out, b.Was)
	for _, part in b.Out do
		if part.Parent then
			CollectionService:RemoveTag(part, PropService.Tag)
		end
	end
	model:SetAttribute("RebuildT", workspace:GetServerTimeNow())
end

-- What one hit did: boxes knocked loose, props broken (small ones, Props.SmallSize, and bigger), and the share of its
-- speed the fish keeps (the least of Config.propBreak's over the props broken; 1: not slowed)
export type Hit = { Loose: number, Small: number, Big: number, Keep: number }

-- A fish swam into props at `at`, going `velocity`: the solid boxes within `reach` of the props it breaks are out,
-- with what rests on them. `kind` and `size` are a ridden fish's (Config.propBreak decides prop by prop); left out
-- (a wild fish that breaks props: Config.breaks), every prop touched breaks. Returns how many boxes went (0: no prop
-- there, or none it breaks), and the Hit.
function PropService.hit(
	at: Vector3,
	velocity: Vector3,
	reach: number,
	kind: Config.FishType?,
	size: number?
): (number, Hit)
	local result: Hit = { Loose = 0, Small = 0, Big = 0, Keep = 1 }
	if #props() == 0 then
		return 0, result
	end
	local p = Config.Props
	-- (in the endless Underworld's laps the server's own props stand in lap 0, and so does BreakAt: Shared/Endless)
	at = Endless.fold(at)
	local touched = workspace:GetPartBoundsInRadius(at, reach, overlap)
	if #touched == 0 then
		return 0, result
	end
	-- the lowest box touched of each prop: what is above it has lost its footing (a prop's solid boxes, a set piece's
	-- every brick, none that is out already: Lib/PropBricks)
	local lowest: { [Instance]: number } = {}
	local hit: { [Instance]: boolean } = {}
	local every: { [Instance]: boolean } = {}
	for _, part in touched do
		local model = PropFolders.propOf(part)
		if model then
			local all = every[model]
			if all == nil then
				all = PropFolders.everyBrick(model)
				every[model] = all
			end
			if PropBricks.standing(part, all :: boolean, isOut) then
				hit[part] = true
				lowest[model] = math.min(lowest[model] or math.huge, part.Position.Y)
			end
		end
	end
	-- the props this fish doesn't break stay whole (it goes through them)
	local keeps: { [Instance]: number } = {}
	if kind and size then
		for model in lowest do
			local breaks, keep = Config.propBreak(kind, size, PropService.sizeOf(model))
			if breaks then
				keeps[model] = keep
			else
				lowest[model] = nil
			end
		end
	end
	local count = 0
	for model, y in lowest do
		local out =
			PropBricks.pick(model:GetChildren(), hit, y, at, p.Topple, p.MaxLoose - count, every[model] == true, isOut)
		if #out > 0 then
			local b = broken[model]
			if not b then
				local centre = if model:IsA("Model") then model:GetBoundingBox().Position else at
				b = { Out = {}, Was = {}, Centre = centre, ClearSince = nil }
				broken[model] = b
			end
			local state = b :: Broken
			state.ClearSince = nil -- (whoever broke it is here: the wait starts again)
			-- the push first, then the tags: a machine that sees a box tagged reads how to throw it from its prop
			model:SetAttribute("BreakAt", at)
			model:SetAttribute("BreakVel", velocity)
			model:SetAttribute("BreakT", workspace:GetServerTimeNow())
			for _, part in out do
				-- (not solid, so nothing collides with it; how solid it was is kept for the rebuild, the first time only)
				local was = PropBricks.takeOut(part)
				if state.Was[part] == nil then
					state.Was[part] = was
					table.insert(state.Out, part)
				end
				CollectionService:AddTag(part, PropService.Tag)
			end
			count += #out
			if PropService.sizeOf(model) <= p.SmallSize then
				result.Small += 1
			else
				result.Big += 1
			end
			result.Keep = math.min(result.Keep, keeps[model] or 1)
		end
	end
	result.Loose = count
	return count, result
end

-- The broken props, looked at a couple of times a second: one that no player has been near for long enough builds
-- itself back
local function regenerate()
	local p = Config.Props
	local now = os.clock()
	local where: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(where, (Endless.fold(root.Position)))
		end
	end
	for model, b in broken do
		if not model.Parent then
			broken[model] = nil -- (the map was built again under us)
			continue
		end
		local near = false
		for _, at in where do
			if (at - b.Centre).Magnitude <= p.RegenRadius then
				near = true
				break
			end
		end
		if near then
			b.ClearSince = nil
		elseif not b.ClearSince then
			b.ClearSince = now
		elseif now - b.ClearSince >= p.RegenDelay then
			rebuild(model, b)
		end
	end
end

-- The props folders (empty with no map: Shared/PropFolders), for rays that must tell a prop from the rest of the map
function PropService.folders(): { Instance }
	return props()
end

function PropService.Init()
	for _, group in { "Props", "Riders", "Riding" } do
		if not PhysicsService:IsCollisionGroupRegistered(group) then
			PhysicsService:RegisterCollisionGroup(group)
		end
	end
	PhysicsService:CollisionGroupSetCollidable("Props", "Riders", false)
	for _, group in { "Default", "Props", "Riders", "Riding" } do
		PhysicsService:CollisionGroupSetCollidable("Riding", group, false)
	end
end

function PropService.Start()
	props()
	while true do
		task.wait(math.max(Config.Props.RegenEvery, 0.1))
		regenerate()
	end
end

return PropService
