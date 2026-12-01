--!strict
-- The deposit card (the user, 2026-12-01: "add a ui for depositing fish instead of just clicking on the tank, making it
-- way more clear that the player should deposit, showing the rewards of the deposit in their face straight away and
-- making it super clear and dopamine fueling, providing incentives to deposit and nice bright UI features";
-- docs/design/funnel-2026-12-01.md, section 1; Config.Deposit). A dock window in the shop kit's look (UI.Shop, as
-- UI.OfflinePanel): "YOUR CATCH!" on the tank's green header; a line saying fish in the hands earn nothing; a tile for
-- each fish carried (its picture in its rarity's border, and what it will earn a second in the cash green, or STORED
-- when every place in the tank is taken); what they add a second together, big, in gold; and one PUT IN TANK. On a new
-- player's first deposit (the lesson's "Deposit" step) a gold badge says FIRST CATCH BONUS and what it pays.
--   What it shows is counted as the server will count it (AquariumService.placeAll): the newest fish first, each into
--   a free place while there is one (the player's "TankEarning" less the equipped fish in "TankList"), the ride fish
--   (Lib.RideSlot) left out. The fish are the player's "Hands" (id, size, variant, key, oldest first).
--   DepositCard.open(on)              as Shop.go("Deposit"): one dock window at a time
--   DepositCard.isOpen()
--   DepositCard.paint()               reads the hands and the tank again
--   DepositCard.count()               how many fish it would put in, and what they add a second
--   DepositCard.waiting(on)           PUT IN TANK was pressed: "..." until the server answers
--   DepositCard.Pressed               fired as PUT IN TANK is pressed (Controllers/DepositController asks the server)
--   DepositCard.press()               as the button (a scripted check presses it so)
--   DepositCard.fly(text, colour, to) a reward flies from the middle of the screen to a HUD label and punches it
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local RideSlot = require(script.Parent.Parent.Lib.RideSlot)
local State = require(script.Parent.Parent.Lib.State)
local Anim = require(script.Parent.Anim)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)
local Shop = require(script.Parent.Shop)

local DepositCard = {}

local WIDE, HIGH = 640, 480 -- the window, in points (the kit fits it to the screen; a phone's points are bigger)
-- The fish tiles are as big as their count lets: a lone first catch big, seven in a row at the smallest
local ROW_WIDE, ROW_HIGH, TILE_GAP = 580, 164, 8
local TILE_MOST, TILE_UNDER = 128, 30 -- the widest tile; a tile is its picture's width plus this for its +$/s
local MOST = 7 -- tiles shown (the hands' own seven slots)
local PALE = Color3.fromRGB(214, 222, 236) -- quiet words on the dark body (Sell Fish's)
local STORED = Color3.fromRGB(160, 166, 182)
local GOLD = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 170)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 210, 63)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(246, 150, 26)),
})

type Tile = {
	Root: Frame,
	Well: Frame,
	Picture: Portrait.Portrait,
	Rate: TextLabel,
	Stroke: UIStroke,
	Id: string?,
	Wide: number,
}
type Fish = { Id: string, Size: string, Variant: string, Income: number, Earns: boolean }

local window: Shop.Window? = nil
local tiles: { Tile } = {}
local row: Frame
local amount: TextLabel
local caption: TextLabel
local badge: Frame
local badgeWords: TextLabel
local button: Shop.Button
local beat: Tween
local beating = false
local asking = false

local pressed = Instance.new("BindableEvent")
-- Fired as PUT IN TANK is pressed
DepositCard.Pressed = pressed.Event

local function decode(name: string): { any }
	local raw = State.Player:GetAttribute(name)
	if type(raw) ~= "string" then
		return {}
	end
	local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
	return if ok and type(list) == "table" then list else {}
end

-- The fish the card would put in, newest first, each with what it earns and whether a free place takes it
local function fish(): { Fish }
	local equipped = 0
	for _, entry in decode("TankList") do
		if type(entry) == "table" and entry[5] == 1 then
			equipped += 1
		end
	end
	local earning = State.Player:GetAttribute("TankEarning")
	local free = if Config.Aquarium.AutoEquip ~= 0 and type(earning) == "number"
		then math.max(earning - equipped, 0)
		else 0
	local hands = decode("Hands")
	local list: { Fish } = {}
	for i = #hands, 1, -1 do
		local h = hands[i]
		local kind = if type(h) == "table" then Config.FishById[h[1]] else nil
		if kind and not RideSlot.is(h[4]) then
			local size = if type(h[2]) == "string" then h[2] else "Normal"
			local variant = if type(h[3]) == "string" then h[3] else ""
			local earns = free > 0
			if earns then
				free -= 1
			end
			table.insert(list, {
				Id = h[1],
				Size = size,
				Variant = variant,
				Income = Config.incomeOf(kind, size, variant),
				Earns = earns,
			})
		end
	end
	return list
end

-- How many fish it would put in, and what they would add a second
function DepositCard.count(): (number, number)
	local n, gain = 0, 0
	for _, f in fish() do
		n += 1
		if f.Earns then
			gain += f.Income
		end
	end
	return n, gain
end

local function tile(order: number): Tile
	local root: Frame = Kit.new("Frame", {
		Name = "Fish" .. order,
		BackgroundColor3 = Shop.Card,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Visible = false,
		ZIndex = 3,
	}, row)
	Kit.corner(root, Shop.Round.Card)
	local stroke = Kit.stroke(root, 3, Shop.Edge)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local well: Frame = Kit.new("Frame", {
		Name = "Well",
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = Color3.fromRGB(250, 240, 214), -- the cards' cream picture well (Shop.card)
		BorderSizePixel = 0,
		ZIndex = 3,
	}, root)
	Kit.corner(well, Shop.Round.Inset)
	local picture = Portrait.new(well, { Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	local rate = Shop.text(root, {
		Name = "Rate",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -3),
		Size = UDim2.new(1, -4, 0, TILE_UNDER - 2),
		TextSize = 17,
		TextColor3 = Shop.Money,
		ZIndex = 5,
	})
	return { Root = root, Well = well, Picture = picture, Rate = rate, Stroke = stroke, Id = nil, Wide = 0 }
end

-- A tile's width for so many in the row
local function wideFor(n: number): number
	return math.min(TILE_MOST, math.floor((ROW_WIDE - (n - 1) * TILE_GAP) / math.max(n, 1)))
end

local function size(t: Tile, wide: number)
	if t.Wide == wide then
		return
	end
	t.Wide = wide
	t.Root.Size = UDim2.fromOffset(wide, wide + TILE_UNDER)
	t.Well.Size = UDim2.fromOffset(wide - 8, wide - 8)
	t.Rate.TextSize = math.clamp(math.floor(wide * 0.2), 17, 25)
end

local function tierColour(id: string): Color3
	local kind = Config.FishById[id]
	local entry = if kind then Config.Tiers[kind.Tier] else nil
	local colour = if entry then entry.Colour else Kit.White
	-- (the Secret's own colour is near black: on the dark body its border is pink, as Sell Fish's names)
	return if colour.R + colour.G + colour.B < 0.6 then Kit.Pink else colour
end

-- What it says now
function DepositCard.paint()
	if not window then
		return
	end
	local list = fish()
	local gain = 0
	local wide = wideFor(math.min(#list, MOST))
	for i = 1, MOST do
		local t = tiles[i]
		local f = list[i]
		t.Root.Visible = f ~= nil
		if f then
			size(t, wide)
			if t.Id ~= f.Id then
				t.Id = f.Id
				t.Picture.show(f.Id)
			end
			t.Stroke.Color = tierColour(f.Id)
			if f.Earns then
				gain += f.Income
				t.Rate.Text = "+" .. Kit.rate(f.Income)
				t.Rate.TextColor3 = Shop.Money
			else
				t.Rate.Text = "STORED"
				t.Rate.TextColor3 = STORED
			end
		end
	end
	if gain > 0 then
		caption.Text = "YOUR TANK WILL EARN"
		amount.Text = "+" .. Kit.rate(gain)
	else
		-- (every place taken: they go in stored, and the tank's EQUIP BEST may do better)
		caption.Text = "YOUR TANK IS FULL"
		amount.Text = if #list > 0 then "STORE " .. #list else ""
	end
	local bonus = Config.Deposit.FirstBonus
	badge.Visible = bonus > 0 and State.Player:GetAttribute("Lesson") == "Deposit"
	badgeWords.Text = 'FIRST CATCH BONUS\n<font size="32">+' .. Shop.cash(bonus) .. "</font>"
	local live = not asking and #list > 0
	button.set(if asking then "..." else "PUT IN TANK", if live then "Cash" else "Off", live)
	-- (it beats while it can be pressed)
	if live ~= beating then
		beating = live
		if live then
			beat:Play()
		else
			beat:Cancel()
			local scale = beat.Instance :: UIScale
			scale.Scale = 1
		end
	end
end

function DepositCard.waiting(on: boolean)
	asking = on
	DepositCard.paint()
end

-- PUT IN TANK pressed (its button; a scripted check)
function DepositCard.press()
	if button and button.Live and not asking and DepositCard.isOpen() then
		pressed:Fire()
	end
end

local function build()
	local w = Shop.window({
		Name = "DepositCard",
		Parent = State.Player:WaitForChild("PlayerGui"),
		Title = "YOUR CATCH!",
		Head = "Kelp",
		Centre = true,
		Gloss = true,
		Dim = true,
		Width = WIDE,
		Height = HIGH,
		OnClose = function()
			Shop.go(nil)
		end,
	})
	local body = w.Body
	Shop.text(body, {
		Name = "Note",
		Size = UDim2.new(1, 0, 0, 26),
		TextSize = 22,
		TextColor3 = PALE,
		Text = "Fish in your hands earn nothing!",
		ZIndex = 3,
	})
	row = Kit.new("Frame", {
		Name = "Row",
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, ROW_HIGH),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, body)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, TILE_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, row)
	for i = 1, MOST do
		tiles[i] = tile(i)
	end
	-- (the total sits right on the button: 68 high, then 8, then the amount 80 high, then the caption)
	caption = Shop.text(body, {
		Name = "Caption",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -156),
		Size = UDim2.new(1, 0, 0, 22),
		TextSize = 20,
		TextColor3 = PALE,
		ZIndex = 3,
	})
	amount = Shop.text(body, {
		Name = "Amount",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -76),
		Size = UDim2.new(1, 0, 0, 80),
		TextSize = 76,
		ZIndex = 4,
	})
	Kit.new("UIGradient", { Rotation = 90, Color = GOLD }, amount)
	-- the button in a frame of its own that beats (Anim owns the button's own UIScale)
	local holder: Frame = Kit.new("Frame", {
		Name = "Beat",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, -40, 0, 68),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, body)
	beat = TweenService:Create(
		Kit.new("UIScale", {}, holder),
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Scale = 1.04 }
	)
	button = Shop.button(holder, {
		Name = "PutIn",
		Text = "PUT IN TANK",
		Kind = "Cash",
		TextSize = 36,
		Size = UDim2.fromScale(1, 1),
		Shine = true, -- (the window's one money button)
	})
	button.Root.ZIndex = 3
	button.Root.Activated:Connect(DepositCard.press)
	-- the bonus: a gold sticker to the right of the total, tilted, beating (inside the window: on a phone the
	-- window nearly fills the screen's height, and the corner holds the X)
	badge = Kit.new("Frame", {
		Name = "Bonus",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -90, 1, -116),
		Size = UDim2.fromOffset(170, 70),
		Rotation = 8,
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 20,
	}, body)
	Kit.corner(badge, 10)
	Kit.stroke(badge, 3, Shop.Edge).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Kit.new("UIGradient", { Rotation = 90, Color = GOLD }, badge)
	badgeWords = Shop.text(badge, {
		Name = "Words",
		Size = UDim2.fromScale(1, 1),
		TextSize = 16,
		LineHeight = 0.95,
		RichText = true, -- (the money line bigger)
		ZIndex = 21,
	})
	local throb: UIScale = Kit.new("UIScale", {}, badge)
	TweenService
		:Create(
			throb,
			TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.08 }
		)
		:Play()
	window = w
end

function DepositCard.isOpen(): boolean
	return window ~= nil and window.isOpen()
end

-- (through Shop.go("Deposit"), so another dock window closes)
function DepositCard.open(on: boolean)
	if not window then
		if not on then
			return
		end
		build()
	end
	if on then
		asking = false
		DepositCard.paint()
	end
	(window :: Shop.Window).show(on)
	if on then
		local shown: { GuiObject } = {}
		for _, t in tiles do
			if t.Root.Visible then
				table.insert(shown, t.Root)
			end
		end
		Anim.stagger(shown)
		Anim.punch(amount, 1.2)
	end
end

Shop.page("Deposit", DepositCard.open)

-- A reward flies from the middle of the screen to a HUD label (the coins, the income) and punches it there
local flyGui: ScreenGui? = nil
function DepositCard.fly(text: string, colour: Color3, to: GuiObject?)
	if not flyGui then
		flyGui = Kit.new("ScreenGui", {
			Name = "DepositFly",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 30,
		}, State.Player:WaitForChild("PlayerGui"))
	end
	local camera = workspace.CurrentCamera
	local view = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local big = math.clamp(view.Y * 0.11, 40, 96)
	local label = Kit.text({
		Name = "Reward",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(view.X / 2, view.Y * 0.42),
		Size = UDim2.fromOffset(view.X, big * 1.2),
		TextSize = big,
		TextColor3 = colour,
		Text = text,
		ZIndex = 5,
	}, flyGui :: ScreenGui, math.clamp(big * 0.08, 2, 5))
	local scale: UIScale = Kit.new("UIScale", { Scale = 0.2 }, label)
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(0.75, function()
		local target = Vector2.new(view.X / 2, view.Y * 0.1)
		if to and to.Parent and to.Visible then
			-- (absolute places are counted from under the top bar in every screen; ours starts at the very top, so
			-- the target is taken from our screen's own corner: (0, -58) in Studio, measured 2026-12-01)
			target = to.AbsolutePosition + to.AbsoluteSize / 2 - (flyGui :: ScreenGui).AbsolutePosition
		end
		local go = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(label, go, { Position = UDim2.fromOffset(target.X, target.Y) }):Play()
		TweenService:Create(scale, go, { Scale = 0.3 }):Play()
		task.wait(0.5)
		label:Destroy()
		if to and to.Parent then
			Anim.punch(to, 1.4)
		end
	end)
end

return DepositCard
