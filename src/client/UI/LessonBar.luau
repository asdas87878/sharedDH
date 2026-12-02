--!strict
-- The seahorse lesson's bar (2026-12-02; the seahorse-to-reef lesson, Config.Lesson.TrainToGoal; the game-code chat's
-- server, LessonService): while our "Lesson" step is "Train", over our own seahorse, just under its TRAIN name,
-- "Coral Reef: 150 / 613" by a Coral Reef fish's picture (the lesson's goal fish, Config.Lesson.Goal), and a bar
-- filling to the goal. A frame on the screen put over that point each frame, as the fish tags are (UI.Tags): a
-- BillboardGui made on the client draws nothing in Studio (2026-11-12, again 2026-12-02), so the HUD's way is used.
-- It hangs from the point (its top in the middle there), so it stays under the name at any distance, and keeps the
-- HUD's size on the screen. Not drawn behind the camera or past FAR studs.
--   LessonBar.place(spot, at)   hang it from spot.Position + at (nil: hidden, and nothing runs each frame)
--   LessonBar.set(now, goal)    the numbers and the fill (now is floored and the fill short of full until the goal)
--   LessonBar.reached(goal)     full, green, a punch: the goal is met (LessonBarController hides it a beat later)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Anim = require(script.Parent.Anim)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)

local LessonBar = {}

local WIDE, HIGH = 300, 70 -- the whole, points on a screen 720 high
local PICTURE = 70 -- the fish's square, at the left
local FAR = 160 -- not drawn past this many studs from the camera
local TOP = 128 -- its top never higher than this (HUD points): clear of the land strip and its BEST line
local SIDE = 8 -- and this far in from the screen's sides
local FILL = { Color3.fromRGB(120, 236, 255), Color3.fromRGB(30, 170, 232) } -- the fill, top and bottom
local DONE = { Color3.fromRGB(196, 255, 160), Color3.fromRGB(70, 200, 60) } -- and at the goal
local LAND = "Coral Reef"
local STEP = "LessonBar" -- the render step's name

local gui: ScreenGui? = nil
local holder: Frame
local scale: UIScale
local words: TextLabel
local fill: Frame
local shade: UIGradient
local body: Frame
local picture: Portrait.Portrait
local shownFor = ""
local spotNow: BasePart? = nil
local offsetNow = Vector3.zero
local bound = false

local function build(): ScreenGui
	local g: ScreenGui = Kit.new("ScreenGui", {
		Name = "LessonBar",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 3, -- (under the HUD's windows and lines)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	holder = Kit.new("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(0.5, 0), -- (its top in the middle at the point: it hangs from the name's foot)
		Size = UDim2.fromOffset(WIDE, HIGH),
		BackgroundTransparency = 1,
	}, g)
	scale = Kit.new("UIScale", {}, holder)
	body = Kit.new("Frame", { Name = "Body", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, holder)
	-- the plate: the dark see-through fill of every bar, right of the picture's middle
	local plate: Frame = Kit.new("Frame", {
		Name = "Plate",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, PICTURE / 2, 0.5, 0),
		Size = UDim2.new(1, -PICTURE / 2 - 3, 0, HIGH - 12),
		BackgroundColor3 = Kit.Deep,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
	}, body)
	Kit.corner(plate, Kit.Radius.Plate)
	Kit.stroke(plate, Kit.Outline.Bold, Kit.Edge)
	local left = PICTURE / 2 + 6 -- (clear of the picture over the plate's left end)
	words = Kit.text({
		Name = "Words",
		Position = UDim2.fromOffset(left, 3),
		Size = UDim2.new(1, -left - 10, 0, 26),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, plate)
	local track: Frame = Kit.new("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, left, 1, -8),
		Size = UDim2.new(1, -left - 12, 0, 18),
		BackgroundColor3 = Kit.Navy,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, plate)
	Kit.corner(track, 999)
	Kit.stroke(track, Kit.Outline.Thin, Kit.Ink)
	fill = Kit.new("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, track)
	Kit.corner(fill, 999)
	shade = Kit.gradient(fill, FILL[1], FILL[2])
	picture = Portrait.new(body, {
		Name = "Fish",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(PICTURE, PICTURE),
		ZIndex = 4,
	})
	gui = g
	return g
end

-- Each frame while placed: over the point, or hidden behind the camera and far off
local function follow()
	local spot, camera = spotNow, workspace.CurrentCamera
	if not (spot and camera and spot.Parent) then
		holder.Visible = false
		return
	end
	local point = spot.Position + offsetNow
	local at = camera:WorldToViewportPoint(point)
	local inFront = at.Z > 0 -- (its second answer is "on the screen": off the top, the bar is held under the strip)
	local near = (point - camera.CFrame.Position).Magnitude <= FAR
	holder.Visible = inFront and near
	if holder.Visible then
		local s = math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.5)
		if scale.Scale ~= s then
			scale.Scale = s
		end
		-- (kept on the screen and under the strip: riding, the point can be near the top or past it)
		local size = camera.ViewportSize
		local side = (WIDE / 2 + SIDE) * s
		local x = math.clamp(at.X, side, math.max(size.X - side, side))
		local y = math.clamp(at.Y, TOP * s, math.max(size.Y - (HIGH + SIDE) * s, TOP * s))
		holder.Position = UDim2.fromOffset(x, y)
	end
end

function LessonBar.place(spot: BasePart?, at: Vector3?)
	spotNow, offsetNow = spot, at or Vector3.zero
	if not spot then
		if bound then
			bound = false
			RunService:UnbindFromRenderStep(STEP)
		end
		if gui then
			gui.Enabled = false
		end
		return
	end
	local g = gui or build()
	if not g.Enabled then
		g.Enabled = true
		local goal = Config.Lesson.Goal
		if shownFor ~= goal then
			shownFor = if picture.show(goal) then goal else ""
		end
	end
	if not bound then
		bound = true
		-- (after the camera's step: the bar sits where this frame's view puts the point)
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, follow)
		follow()
	end
end

function LessonBar.set(now: number, goal: number)
	if not gui then
		build()
	end
	local had = math.floor(now)
	local share = if goal > 0 then math.clamp(had / goal, 0, 1) else 0
	if had < goal then
		share = math.min(share, 0.97) -- (never reads full before the server says so)
	end
	-- (never past the goal: the server ends the step there, a beat after the number may have gone by)
	words.Text = `{LAND}: {Config.wholeNumber(math.min(had, goal))} / {Config.wholeNumber(goal)}`
	shade.Color = ColorSequence.new(FILL[1], FILL[2])
	TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(share, 1) }):Play()
end

function LessonBar.reached(goal: number)
	if not gui then
		build()
	end
	words.Text = `{LAND}: {Config.wholeNumber(goal)} / {Config.wholeNumber(goal)}`
	shade.Color = ColorSequence.new(DONE[1], DONE[2])
	TweenService:Create(fill, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
	Anim.punch(body, 1.2)
end

return LessonBar
