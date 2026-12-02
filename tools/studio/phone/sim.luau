-- The phone view (test only, in Play): every one of our ScreenGuis' contents moved into a box of the area that gui would
-- get on a phone held sideways, the HUD laid out as HudController does for a phone (scale 1, touch layout), and Roblox's
-- own phone controls drawn where they stand. Run again before each measure: it wraps guis made since.
local W, H, TOP = __W__, __H__, 58
local SAFE_L, SAFE_R, SAFE_B = __SL__, __SR__, __SB__
local VIEW = workspace.CurrentCamera.ViewportSize
local OX, OY = math.floor((VIEW.X - W) / 2), math.floor((VIEW.Y - H) / 2) -- centred, as PanelPhone centres the windows
-- the dock's windows lay themselves out for a phone (PanelPhone): not wrapped
local WIN = { ShopScreen = true, IndexPanel = true, SellFish = true, AuraShop = true, SubShop = true, FusePanel = true, DepositCard = true, TankPanel = true, OfflinePanel = true }
workspace:SetAttribute("PanelPhone", Vector2.new(W, H))
workspace:SetAttribute("PhoneSafe", Vector2.new(__SL__, __SB__))
local SKIP = { Sandbox = true, FeelLog = true, Freecam = true, Chat = true, BubbleChat = true, TrailerSlate = true, TouchGui = true }
local Players = game:GetService("Players")
local pg = Players.LocalPlayer.PlayerGui
local UI = Players.LocalPlayer.PlayerScripts.Client.UI
workspace:SetAttribute("HudTouch", true)
local sb = pg:FindFirstChild("Sandbox")
if sb then sb.Enabled = false end

local function box(gui: ScreenGui): (number, number, number, number)
	local x0, y0, x1, y1 = 0, 0, W, H
	if gui.ScreenInsets ~= Enum.ScreenInsets.None then
		x0, x1, y1 = SAFE_L, W - SAFE_R, H - SAFE_B
	end
	if not gui.IgnoreGuiInset then
		y0 = TOP
	end
	return x0, y0, x1, y1
end

local made = 0
for _, gui in pg:GetChildren() do
	if gui:IsA("ScreenGui") and not SKIP[gui.Name] and not WIN[gui.Name] and string.sub(gui.Name, 1, 2) ~= "ZZ" then
		local holder = gui:FindFirstChild("ZZPhone")
		if not holder then
			local x0, y0, x1, y1 = box(gui)
			local gy = if gui.IgnoreGuiInset then 0 else TOP
			holder = Instance.new("Frame")
			holder.Name = "ZZPhone"
			holder.BackgroundTransparency = 1
			holder.Position = UDim2.fromOffset(OX + x0, OY + y0 - gy)
			holder.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
			holder.Parent = gui
			made += 1
		end
		for _, c in gui:GetChildren() do
			if c ~= holder and c:IsA("GuiObject") then
				c.Parent = holder
			end
		end
	end
end

-- the HUD as HudController lays it out on this phone
local hud = pg:FindFirstChild("RideHud")
local root = hud and hud:FindFirstChild("Root", true)
if root then
	root:FindFirstChildOfClass("UIScale").Scale = __SCALE__
	root.Size = UDim2.fromScale(1 / __SCALE__, 1 / __SCALE__)
	for _, name in { "LandStrip", "StatRows", "HubButtons", "PackIcon", "Slots", "Rings", "HopButton" } do
		pcall(function() require(UI:WaitForChild(name)).place(true) end)
	end
	pcall(function() require(UI.Slots).fit((W - SAFE_L - SAFE_R) / __SCALE__) end)
	pcall(function() require(UI.RideButton).place(__SCALE__, Vector2.new(W, H)) end)
end

-- the phone's outline and Roblox's controls, drawn over everything
local over = pg:FindFirstChild("ZZPhoneOver")
if not over then
	over = Instance.new("ScreenGui")
	over.Name = "ZZPhoneOver"
	over.IgnoreGuiInset = true
	over.ScreenInsets = Enum.ScreenInsets.None
	over.DisplayOrder = 99999
	over.ResetOnSpawn = false
	over.Parent = pg
	local function zone(name, x0, y0, x1, y1, colour, round)
		local f = Instance.new("Frame")
		f.Name = name
		f.Position = UDim2.fromOffset(OX + x0, OY + y0)
		f.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
		f.BackgroundColor3 = colour
		f.BackgroundTransparency = if name == "Phone" or name == "Safe" then 1 else 0.6
		f.Parent = over
		local s = Instance.new("UIStroke")
		s.Color = colour
		s.Thickness = if name == "Phone" then 3 else 1
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = f
		if round then Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0) end
		return f
	end
	zone("Phone", 0, 0, W, H, Color3.fromRGB(255, 0, 255))
	zone("Safe", SAFE_L, 0, W - SAFE_R, H - SAFE_B, Color3.fromRGB(255, 160, 255))
	-- Roblox's top-left buttons (menu, chat, the unibar): GuiService.TopbarInset starts past them
	local free = game:GetService("GuiService").TopbarInset.Min.X
	zone("RobloxButtons", 0, 0, math.max(free, SAFE_L + 120), TOP, Color3.fromRGB(255, 60, 60))
	-- the jump button on a short side of 500 or less (TouchJumpController), shown on the dock
	zone("RobloxJump", W - 95, H - 90, W - 25, H - 20, Color3.fromRGB(255, 60, 60), true)
	-- the thumbstick: its resting ring, bottom left
	zone("RobloxStick", SAFE_L + 30, H - 150, SAFE_L + 150, H - 30, Color3.fromRGB(255, 120, 0), true)
end
return "wrapped " .. made .. " guis"
