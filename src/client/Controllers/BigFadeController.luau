--!strict
-- Big fish see-through near the camera (Config.BigFade; Hugo's playtest, 2026-12-07: "bigger fish such as the
-- Ruinback, when big, completely block the view with the big stuff on their back"). Riding or in the hop, every part
-- of a big fish (the one we ride, a wild one, someone else's) that is in the way of the view goes see-through, smoothly,
-- and comes back when it is not: the camera in it or near it, or it across the line from the camera to our head.
-- On our own screen only (LocalTransparencyModifier): nothing is sent, nothing on the server or anyone else's view changes.
-- A part's glow and see-through pieces (<Part>_Glow, <Part>_Clear<N>) and its pictures go with it.
-- What it cannot do: a creature's pieces are its export's parts, and the Ruinback's city is built into its Body
-- (art/creatures/TrialRuinback/voxel.py), so on a Ruinback the whole torso goes see-through, not only the towers. A
-- finer split needs a new export and upload (the handoff, 2026-12-07).
-- The sums are Lib/BigFade (checked offline: tools/bigfade/sums_test.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local BigFade = require(script.Parent.Parent.Lib.BigFade)
local State = require(script.Parent.Parent.Lib.State)

local BigFadeController = {}

type Group = { Parts: { BasePart }, Look: { Instance } }
type Entry = { Length: number, Radius: number, Groups: { Group }, At: number }

local REFRESH = 2 -- seconds before a fish's parts are listed again (a variant's pieces can come after it)

local entries: { [Model]: Entry } = setmetatable({}, { __mode = "k" }) :: any
local mine: { [Instance]: number } = {} -- what we have set on each part or picture now (only ours are ever written)

local function entryOf(model: Model): Entry
	local known = entries[model]
	if known and os.clock() - known.At < REFRESH then
		return known
	end
	local byOwner: { [string]: Group } = {}
	local groups: { Group } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Root" and d ~= model.PrimaryPart and d.Transparency < 1 then
			local owner = BigFade.ownerOf(d.Name)
			local group: Group = byOwner[owner] or { Parts = {}, Look = {} }
			if not byOwner[owner] then
				byOwner[owner] = group
				table.insert(groups, group)
			end
			table.insert(group.Parts, d)
			for _, picture in d:GetChildren() do
				if picture:IsA("Decal") then -- (and Textures)
					table.insert(group.Look, picture)
				end
			end
		end
	end
	local size = model:GetExtentsSize()
	local entry: Entry = {
		Length = math.max(size.X, size.Y, size.Z),
		Radius = size.Magnitude / 2,
		Groups = groups,
		At = os.clock(),
	}
	entries[model] = entry
	return entry
end

local function headOf(): Vector3?
	local character = State.Player.Character
	local head = character and character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head.Position
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position + Vector3.new(0, 1.5, 0)
	end
	return nil
end

-- The fish to look at: every fish in the water (or only the one we ride, BigFade.Others 0), and the one we ride or are
-- hooked to wherever it is kept. Not a submarine's escort: SubController fades that one itself
local function fishList(others: boolean): { Model }
	local list: { Model } = {}
	local seen: { [Model]: boolean } = {}
	local function add(m: Instance?)
		if m and m:IsA("Model") and not seen[m] and m.Parent and m:GetAttribute("SubFor") == nil then
			seen[m] = true
			table.insert(list, m)
		end
	end
	add(State.Fish)
	if others then
		add(State.JumpTarget)
		local folder = workspace:FindFirstChild("Fish")
		if folder then
			for _, m in folder:GetChildren() do
				add(m)
			end
		end
	end
	return list
end

-- Everything of ours back at once, and let go (a death's shot or anything else is about to take the fish over)
local function release()
	for d in mine do
		if d.Parent then
			(d :: any).LocalTransparencyModifier = 0
		end
	end
	table.clear(mine)
end

local function step(dt: number)
	local n = Config.BigFade
	if State.dying() then
		-- (FailController's death shot fades fish its own way: ours go at once, before it starts)
		if next(mine) then
			release()
		end
		return
	end
	local want: { [Instance]: number } = {}
	local mode = State.Mode
	local camera = workspace.CurrentCamera
	local head = headOf()
	if n.On > 0 and n.FadeTo > 0 and (mode == "Riding" or mode == "Jumping") and camera and head then
		local at = camera.CFrame.Position
		local span = (head - at).Magnitude
		-- (no fish is longer than Config.SizeLimit.Length: one whose middle is further than that is never in the way)
		local reach = Config.SizeLimit.Length + span + n.Near
		for _, model in fishList(n.Others > 0) do
			local gap = (model:GetPivot().Position - at).Magnitude
			local entry = if gap <= reach then entryOf(model) else nil
			if entry and entry.Length >= n.MinLength and gap <= entry.Radius + span + n.Near then
				for _, group in entry.Groups do
					local hit = false
					for _, part in group.Parts do
						if part.Parent and BigFade.blocks(part.CFrame, part.Size, at, head, n) then
							hit = true
							break
						end
					end
					if hit then
						for _, part in group.Parts do
							want[part] = n.FadeTo
						end
						for _, picture in group.Look do
							want[picture] = n.FadeTo
						end
					end
				end
			end
		end
	end
	-- ease ours toward what is wanted; a part someone else has made see-through (a fish fading in, the trailer's hidden
	-- ones) is never taken over
	for d, goal in want do
		if mine[d] == nil then
			if (d :: any).LocalTransparencyModifier > 0.01 then
				continue
			end
			mine[d] = 0
		end
		local now = BigFade.ease(mine[d], goal, dt, n.FadeIn, n.FadeOut)
		mine[d] = now;
		(d :: any).LocalTransparencyModifier = now
	end
	for d, now in mine do
		if want[d] == nil then
			if not d.Parent then
				mine[d] = nil
				continue
			end
			local after = BigFade.ease(now, 0, dt, n.FadeIn, n.FadeOut)
			if after < 0.01 then
				after = 0
				mine[d] = nil
			else
				mine[d] = after
			end
			(d :: any).LocalTransparencyModifier = after
		end
	end
end

function BigFadeController.Start()
	-- (after the ride camera has moved this frame: RideController's "RideFish" is Camera + 1)
	RunService:BindToRenderStep("BigFade", Enum.RenderPriority.Camera.Value + 2, step)
end

return BigFadeController
