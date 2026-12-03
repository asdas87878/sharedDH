--!strict
-- The server's news line (Secret events: SecretController; docs/design/secret-events.md): one line at the top of the
-- screen, just under the land strip, that drops in, stays a while and goes. It lives in the HUD's own root (RideHud:
-- kept to the device's safe area and drawn at the HUD's scale), so on a phone it sits below Roblox's top bar band and
-- clear of the notch, at the strip's size; a dock window (drawn over the HUD) covers it. It takes at most WIDE of the
-- HUD's width, and a long line wraps to two.
--   SecretNews.show(text, seconds)   rich text; one after another, never two at once
--   SecretNews.holdWhile(check, onRelease)   while check() no line shows (one showing leaves, those waiting
--                                            are dropped); after, onRelease() if any was
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = require(script.Parent.Kit)

local SecretNews = {}

local GAP = 6 -- points under the land strip
local TOP = 10 -- points from the top when there is no strip
local WIDE = 0.62 -- the most of the HUD's width the line takes
local TEXT = 17 -- its letters, HUD points
local DROP = 14 -- points it drops in from
local GOLD = Color3.fromRGB(255, 214, 80)

local holder: Frame? = nil
local pill: Frame
local label: TextLabel
local edge: UIStroke
local limit: UISizeConstraint
local queue: { { Text: string, Seconds: number } } = {}
local busy = false
local retrying = false
local hold: (() -> boolean)? = nil
local released: (() -> ())? = nil
local dropped = false -- a line dropped while held

local function root(): Frame?
	local gui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = gui and gui:FindFirstChild("RideHud")
	-- (Studio's phone check moves the HUD's Root one level down)
	local found = hud and (hud:FindFirstChild("Root") or hud:FindFirstChild("Root", true))
	return if found and found:IsA("Frame") then found else nil
end

local function build(): Frame?
	if holder and holder.Parent then
		return holder
	end
	local parent = root()
	if not parent then
		return nil
	end
	-- (a band the HUD's width that draws nothing, the pill centred in it: an auto-sized frame anchored at its middle
	-- only grows into half its parent's width, so the line wrapped at about half the HUD rather than at WIDE)
	local frame: Frame = Kit.new("Frame", {
		Name = "SecretNews",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 30,
	}, parent)
	Kit.new("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	pill = Kit.new("Frame", {
		Name = "Pill",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Color3.fromRGB(18, 14, 30),
		BackgroundTransparency = 1,
		ZIndex = 30,
	}, frame)
	Kit.corner(pill, 10)
	edge = Kit.stroke(pill, 2, GOLD, 1)
	Kit.new("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 5),
		PaddingBottom = UDim.new(0, 5),
	}, pill)
	label = Kit.text({
		Name = "Line",
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		TextSize = TEXT,
		RichText = true,
		TextWrapped = true,
		ZIndex = 31,
	}, pill, 2)
	limit = Kit.new("UISizeConstraint", {}, label)
	Kit.fadeText(label, 1)
	holder = frame
	return frame
end

-- Whether a piece of the strip is on screen and draws something
local function draws(o: GuiObject, strip: GuiObject): boolean
	local at: Instance? = o
	while at and at ~= strip do
		if at:IsA("GuiObject") and not at.Visible then
			return false
		end
		at = at.Parent
	end
	if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" then
		return true
	end
	if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" then
		return true
	end
	return o.BackgroundTransparency < 1
end

-- Its top, HUD points: under everything the land strip draws (its "You" marker hangs below the strip's frame), and
-- the most its words may take across
local function place(frame: Frame): number
	local parent = frame.Parent :: Frame
	local scale = parent:FindFirstChildOfClass("UIScale")
	local s = if scale then math.max(scale.Scale, 0.01) else 1
	limit.MaxSize = Vector2.new(math.max(parent.AbsoluteSize.X / s * WIDE - 24, 120), math.huge)
	local strip = parent:FindFirstChild("LandStrip")
	if strip and strip:IsA("GuiObject") and strip.Visible then
		local lowest = strip.AbsolutePosition.Y + strip.AbsoluteSize.Y
		for _, piece in strip:GetDescendants() do
			if piece:IsA("GuiObject") and piece.AbsoluteSize.Y > 0 and draws(piece, strip) then
				lowest = math.max(lowest, piece.AbsolutePosition.Y + piece.AbsoluteSize.Y)
			end
		end
		return (lowest - parent.AbsolutePosition.Y) / s + GAP
	end
	return TOP
end

local function fade(see: number, time: number)
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad)
	TweenService:Create(pill, info, { BackgroundTransparency = 0.15 + 0.85 * (1 - see) }):Play()
	TweenService:Create(edge, info, { Transparency = 1 - see }):Play()
	TweenService:Create(label, info, { TextTransparency = 1 - see }):Play()
	local line = label:FindFirstChildOfClass("UIStroke")
	if line then
		TweenService:Create(line, info, { Transparency = 1 - see }):Play()
	end
end

local pump: () -> ()

-- One retry a second, while a line waits (the HUD not up yet, or the screen held)
local function later()
	if not retrying then
		retrying = true
		task.delay(1, function()
			retrying = false
			pump()
		end)
	end
end

function pump()
	if busy then
		return
	end
	if hold and hold() then
		-- (held: the lines waiting are dropped, as they may be old by the time the screen is clear; then released()
		-- says again what is still true)
		if #queue > 0 then
			table.clear(queue)
			dropped = true
		end
		if dropped then
			later()
		end
		return
	end
	if dropped then
		dropped = false
		if released then
			-- (what came in meanwhile is in what released() tells, if it tells: not told twice)
			table.clear(queue)
			released()
			return
		end
	end
	if #queue == 0 then
		return
	end
	local frame = build()
	if not frame then
		later()
		return
	end
	local item = table.remove(queue, 1) :: { Text: string, Seconds: number }
	busy = true
	local y = place(frame)
	label.Text = item.Text
	frame.Position = UDim2.new(0.5, 0, 0, y - DROP)
	frame.Visible = true
	fade(1, 0.25)
	TweenService:Create(frame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, y),
	}):Play()
	task.spawn(function()
		-- (its time, or less if the screen is held meanwhile: then it counts as dropped)
		local from = os.clock()
		while os.clock() - from < item.Seconds do
			if hold and hold() then
				dropped = true
				break
			end
			task.wait(0.25)
		end
		fade(0, 0.3)
		TweenService:Create(frame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
			Position = UDim2.new(0.5, 0, 0, y - DROP),
		}):Play()
		task.delay(0.35, function()
			frame.Visible = false
			busy = false
			pump()
		end)
	end)
end

-- What holds the line (no line shows, and one showing leaves), and what to say once the hold is over if a line was
-- dropped meanwhile (SecretController: the lesson, the catch screen, the catch card; then the Secrets still swimming)
function SecretNews.holdWhile(check: () -> boolean, onRelease: () -> ())
	hold = check
	released = onRelease
end

function SecretNews.show(text: string, seconds: number)
	table.insert(queue, { Text = text, Seconds = math.max(seconds, 1) })
	pump()
end

-- Whether a line is on screen now, and its frame (Studio's phone check measures it)
function SecretNews.frame(): Frame?
	return if busy then pill else nil
end

return SecretNews
