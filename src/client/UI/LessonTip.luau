--!strict
-- The lessons between dives' one card (NULLROOM lessons, 2026-11-30; Server LessonService offers one, Controllers/
-- LessonController says what it shows and when): one line of what to do in the dock lines' sticker look (UI/Sticker:
-- words between stars on the gold sticker, money between stars on the green one) and a grey SKIP beside it, at the top
-- of the screen's middle, under Roblox's own bar (or, with the chat's window open at the top left, in the middle of what is
-- right of it). The lesson's pointer and rings (UI/LessonPointer, UI/LessonPrompt)
-- show where; this only says what, and lets it be skipped.
--   LessonTip.show(words, skip)   up with these words, SKIP calling skip (once a press); nil: down
-- Nothing is built until the first call that shows something.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Kit = require(script.Parent.Kit)
local Shop = require(script.Parent.Shop)
local Sticker = require(script.Parent.Sticker)

local LessonTip = {}

local SIZE = 26 -- the words' letters, in a 720-high screen's points
local SKIP_W, SKIP_H = 92, 40 -- the SKIP button (44 high on a touch screen: a thumb's)
local GAP = 12 -- between the words and SKIP
local BELOW = 10 -- under Roblox's bar
local SIDE = 24 -- clear of the screen's sides

local gui: ScreenGui? = nil
local card: Frame
local words: Sticker.Sticker
local skipButton: Shop.Button
local scaleNow = 1
local wideNow = 1000
local said = ""
local onSkip: (() -> ())? = nil
local leftNow = 0 -- the card keeps right of this (the chat's window), points
local touchNow = false

-- The chat's window, Roblox's own at the top left (the legacy chat's, in the PlayerGui): its right edge, points (0: none)
local function chatEdge(): number
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local chat = playerGui and playerGui:FindFirstChild("Chat")
	local frame = chat and chat:IsA("ScreenGui") and chat.Enabled and chat:FindFirstChild("Frame")
	if frame and frame:IsA("GuiObject") and frame.Visible then
		return (frame.AbsolutePosition.X + frame.AbsoluteSize.X) / scaleNow
	end
	return 0
end

-- The HUD's pieces the card keeps clear of (RideHud, when it is up): the land strip at the top's middle (the card goes
-- under its bottom edge) and the Starter Pack icon at the top right (the card keeps left of it); points, 0 when not shown
local function shownIn(name: string): GuiObject?
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("RideHud")
	local found = hud and hud:IsA("ScreenGui") and hud.Enabled and hud:FindFirstChild(name, true)
	if found and found:IsA("GuiObject") and found.Visible and found.AbsoluteSize.X > 0 then
		local up: Instance? = found.Parent
		while up and up ~= hud do
			if up:IsA("GuiObject") and not up.Visible then
				return nil
			end
			up = up.Parent
		end
		return found
	end
	return nil
end
local function stripBottom(): number
	local strip = shownIn("LandStrip")
	return if strip then (strip.AbsolutePosition.Y + strip.AbsoluteSize.Y) / scaleNow else 0
end
local function packLeft(): number
	local pack = shownIn("PackIcon")
	return if pack then pack.AbsolutePosition.X / scaleNow else 0
end
local topNow, rightNow = 0, 0

local function lay()
	local touch = Kit.touch()
	touchNow = touch
	local high = if touch then 44 else SKIP_H
	skipButton.Root.Size = UDim2.fromOffset(SKIP_W, high)
	local inset = GuiService:GetGuiInset().Y / scaleNow
	-- (between the chat's window and the screen's right side, in the middle of what is left)
	local whole = wideNow + SIDE * 2
	local left = math.max(SIDE, leftNow + GAP)
	local right = if rightNow > 0 then math.min(whole - SIDE, rightNow - GAP) else whole - SIDE
	local room = math.max(right - left, 200)
	card.Position = UDim2.fromOffset(left + room / 2, math.max(inset + BELOW, topNow + GAP))
	if said ~= "" then
		words.set(said, SIZE, math.max(room - SKIP_W - GAP, 120))
	end
end

local function build()
	local g: ScreenGui = Kit.new("ScreenGui", {
		Name = "LessonTip",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local root: Frame = Kit.new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, g)
	local scale: UIScale = Kit.new("UIScale", {}, root)
	card = Kit.new("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	}, root)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, card)
	words = Sticker.new(card, { Name = "Words", LayoutOrder = 1 })
	skipButton = Shop.button(card, {
		Name = "LessonSkip",
		Kind = "Off",
		Text = "SKIP",
		TextSize = 22,
		Size = UDim2.fromOffset(SKIP_W, SKIP_H),
		LayoutOrder = 2,
	})
	local function skipped()
		local f = onSkip
		if f and gui and gui.Enabled then
			f()
		end
	end
	skipButton.Root.Activated:Connect(skipped)
	-- a thumb's room round it, unseen (the card is drawn at 0.6 on a phone: SKIP alone is about 26 points high)
	local room: TextButton = Kit.new("TextButton", {
		Name = "Room",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 24, 1, 34),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Text = "",
		ZIndex = skipButton.Root.ZIndex + 5,
	}, skipButton.Root)
	room.Activated:Connect(skipped)
	-- (in a 720-high screen's points, as the dock's lines)
	local function fit()
		local camera = workspace.CurrentCamera
		local s = if camera then math.clamp(camera.ViewportSize.Y / 720, 0.6, 1.5) else 1
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
		scaleNow = s
		wideNow = if camera then math.max(camera.ViewportSize.X / s - SIDE * 2, 200) else 1000
		lay()
	end
	gui = g
	fit()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
end

function LessonTip.show(text: string?, skip: (() -> ())?)
	if not text then
		onSkip = nil
		if gui then
			gui.Enabled = false
		end
		return
	end
	if not gui then
		build()
	end
	onSkip = skip
	local edge, top, right = chatEdge(), stripBottom(), packLeft()
	if
		text ~= said
		or math.abs(edge - leftNow) > 1
		or math.abs(top - topNow) > 1
		or math.abs(right - rightNow) > 1
		or Kit.touch() ~= touchNow
	then
		said = text
		leftNow, topNow, rightNow = edge, top, right
		lay()
		words.Root:SetAttribute("Words", (string.gsub(text, "%*", "")))
	end
	local g = gui :: ScreenGui
	g.Enabled = true
end

-- Whether it is up (for checks)
function LessonTip.showing(): boolean
	return gui ~= nil and (gui :: ScreenGui).Enabled
end

return LessonTip
