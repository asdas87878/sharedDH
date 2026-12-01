--!strict
-- The phone's RIDE FISH button (NULLROOM mobile-ride, 2026-11-29): Q has no key on a phone, so on the dock a touch
-- screen gets the Q action as a button of its own at the right, over Roblox's jump button. RIDE FISH while a fish is held
-- over the head, or while the equipped one waits to be ridden again; HOP OFF while on it. A press is Q's own path
-- (RideButton.Pressed: EquipController sends "RideEquip"; RideService decides). The ride slot and its cross are untouched.
-- Shown only with the phone layout (Kit.touch), on the dock and not leaping in, with no dock window, popup or end-of-dive
-- screen up, and not on a tank fish. Never on a keyboard, never in the water.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local State = require(script.Parent.Parent.Lib.State)
local Anim = require(script.Parent.Anim)
local CatchShow = require(script.Parent.CatchShow)
local Kit = require(script.Parent.Kit)
local Shop = require(script.Parent.Shop)
local TankPanel = require(script.Parent.TankPanel)

local RideButton = {}

local pressed = Instance.new("BindableEvent")
-- Fired when the button is pressed (EquipController: the Q action)
RideButton.Pressed = pressed.Event

local WIDTH = 108
local HEIGHT = 44
local GAP = 10 -- from Roblox's jump button, and from the screen's right edge
-- Roblox's jump button (its TouchJumpController), in screen pixels: 70 square, 95 from the right and 90 from the foot on
-- a screen whose short side is 500 or less; else 120 square, 170 from the right and 210 from the foot
local SMALL_SCREEN = 500
local JUMP_SMALL = { Size = 70, Right = 95, Top = 90 }
local JUMP_BIG = { Size = 120, Right = 170, Top = 210 }
-- the lowest the pack's icon at the top right reaches (UI.PackIcon: TOP 72, the icon 108, its two price lines under it):
-- the button never goes above it; where there is no room between it and the jump button, it sits left of the jump button
local CLEAR_TOP = 240

local button: TextButton
local look: Kit.Dressed
local word: TextLabel
local shownWord = ""

local THEMES = {
	Ride = Kit.Themes.Good,
	Off = Kit.Themes.Grab,
}

function RideButton.build(parent: Instance)
	button = Kit.new("TextButton", {
		Name = "RideButton",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 3,
	}, parent)
	local panel = Kit.panel(button, { Size = UDim2.fromScale(1, 1) }, THEMES.Ride)
	look = panel.Look
	Kit.stripes(panel.Face, Kit.Radius.Plate)
	word = Kit.text({
		Name = "Word",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Text = "RIDE FISH",
		TextSize = 18,
		ZIndex = 4,
	}, panel.Face)
	button.Activated:Connect(function()
		pressed:Fire()
	end)
	Anim.button(button, { Grow = 1.05, Press = 0.9 })
end

-- Where it stands, in the HUD's own units (scale: HUD units to pixels; screen: the viewport, pixels): over Roblox's
-- jump button, its middle over the jump button's, or left of it on a screen too short for that
function RideButton.place(scale: number, screen: Vector2)
	if not button then
		return
	end
	local jump = if math.min(screen.X, screen.Y) <= SMALL_SCREEN then JUMP_SMALL else JUMP_BIG
	local high = screen.Y / scale
	local jumpTop = jump.Top / scale
	local jumpMiddle = (jump.Right - jump.Size / 2) / scale
	if high - jumpTop - GAP - HEIGHT >= CLEAR_TOP then
		local middle = math.max(jumpMiddle, WIDTH / 2 + GAP)
		button.Position = UDim2.new(1, -middle, 1, -(jumpTop + GAP))
	else
		local jumpFoot = (jump.Top - jump.Size) / scale
		button.Position = UDim2.new(1, -(jump.Right / scale + GAP + WIDTH / 2), 1, -jumpFoot)
	end
end

-- What it would say now, or nil when it is hidden (touch: the phone layout)
function RideButton.wanted(touch: boolean): string?
	local player = Players.LocalPlayer
	if
		not touch
		or Config.Equip.On == 0
		or State.Mode ~= "Dock"
		or player:GetAttribute("State") ~= "Dock"
		or State.Leaping
		or player:GetAttribute("TankRide") ~= nil
		or Shop.Page ~= nil
		or TankPanel.isOpen()
		or Anim.Windows > 0
		or State.Fade > 0.02
		or State.FadeText ~= ""
		or CatchShow.showing()
	then
		return nil
	end
	if player:GetAttribute("LandMounted") == true then
		return "HOP OFF"
	elseif
		(player:GetAttribute("HeldFish") ~= nil or type(player:GetAttribute("EquippedFish")) == "string")
		and not (Config.Lesson.HoldCatch ~= 0 and player:GetAttribute("Lesson") == "Deposit")
	then
		return "RIDE FISH"
	end
	return nil
end

function RideButton.update(touch: boolean)
	if not button then
		return
	end
	local want = RideButton.wanted(touch)
	local on = want ~= nil
	if button.Visible ~= on then
		button.Visible = on
	end
	if want and want ~= shownWord then
		shownWord = want
		word.Text = want
		local theme = if want == "HOP OFF" then THEMES.Off else THEMES.Ride
		look.paint(theme.Top, theme.Bottom)
	end
end

-- The button itself, and what a tap on it does (for Studio's checks, tools/studio/mobile_ride_check.py: a script can't
-- make a finger's touch)
function RideButton.instance(): TextButton?
	return button
end

function RideButton.press()
	pressed:Fire()
end

return RideButton
