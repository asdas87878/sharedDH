--!strict
-- The tank's popup (Hugo, 2026-11-19: "Making placing in the fishtank easier, you should be able to click on the plot
-- from nearby, then get a little popup where you can equip the best fish instantly, unequip certain fishes and see how
-- much money they produce and their rarities and special traits (like gold or colossal)").
--   Opening it: a click (or a tap) on one's own tank, from no further than the plot's "PanelReach" studs (written by
--   AquariumService, so both sides use one number). Near enough, the WHOLE tank (base, glass, frame, sign) is outlined
--   white under the mouse, outline only (Hugo, 2026-11-20, task c1: "just outlines the full tank whenever you hover
--   over it ... just open the gui when player clicks on it"): no sign over the tank, no prompt on its glass, and a click
--   never puts a fish in by itself. A phone has no hover: a tap opens it. Only one's own tank: others' are neither
--   outlined nor clickable. What counts as on the pen (task pen, 2026-11-30): its fence, plate, posts and sign, a
--   little past them (more for a finger), unless a board, a neighbour's pen or the floor is in front (Lib.PenHit).
--   It closes with its X, a second click on the tank, walking away or leaving the dock.
--   What it shows: every fish in the tank, the equipped ones (which earn and swim there, at most "TankEarning") and the
--   stored ones, and what one carries; each as a card with its picture (UI.Portrait: the partner's renders), name,
--   rarity, size (Tiny to Colossal), colour (Silver, Gold, Rainbow), archetype icons and coins a second. The coins are
--   Config.incomeOf, the one function the server pays by too, so the economy draft's numbers show here as they land.
--   What it asks (the server decides, AquariumService: Action "Tank", verb, ...): EQUIP BEST, EQUIP and UNEQUIP on a
--   card, PUT IN on a carried fish and PUT ALL IN; and RIDE A FISH (task c1: what the glass's prompt did with empty
--   hands, now here: Action "TankRide", "On", the tank's fish nearest us; TankRideService). Refusals come back as Ride
--   "TankDenied", reason.
--   The look (Hugo, 2026-11-20, task s3: "make placing down fishes UI cohesive with these styles"): the shop kit
--   (UI.Shop, task s1), laid out as its sell list: the Kelp header with the tank's earnings, a "Sort by" column
--   (Income, Rarity, Size: this screen's order only), the cards in a dark tray, each tinted in its rarity's colour
--   with its name in that colour and its rate in green, and a footer with the totals, PUT ALL IN and EQUIP BEST.
--   Buttons say what they do in the kit's colours: green EQUIP, blue UNEQUIP (an earning card is outlined light), gold
--   PUT IN, grey FULL (the tank's earning places are all taken; pressing it still asks, and the server says why).
--   The inventory (Hugo, 2026-11-22, task b1): the tank holds any number of fish, and every card has two small
--   buttons under its main one: TAKE OUT (a tank fish back into the hands: Action "Tank", "TakeOut", key; refused
--   "Hands" with Tame.Carry carried) and SELL (any fish, in the tank or the hands: Action "Sell", "Tank", key |
--   "Hand", index, id; the card says what it sells for, Config.sellOf; the first press asks SURE?, the second sells;
--   the server answers Ride "Sold", id, coins). How many may be equipped is the server's "TankEarning", which grows
--   only with the plot's stage (the plot's sign, UI.UpgradeSign).
--   The ride fish (Q) is not among the carried cards: it is in its own slot (Hugo, 2026-11-29; Lib.RideSlot), so PUT
--   IN, PUT ALL IN and SELL never reach it (the server refuses it too, "Ride").

-- In this file, in order:
--   Sizes and colours: the window's measures, the size and variant colours and the sort orders
--   Types and state: what a card holds and what the open window keeps
--   Reading the player: the tank and hands lists from the player's attributes, and what a fish earns
--   Finding the tank: our plot, how far we stand from it, and whether a screen point is over it
--   Small helpers: the toast line, sale prices, rarity colours and colour codes
--   Cards: building one fish card with its buttons, and filling it in for a fish
--   The list: the sections, the sort order, and laying out every card
--   Fitting the screen: the window's size and the number of card columns for this screen
--   Opening and closing: the fish to ride, showing the window, and the calls other modules use
--   Building the window: the header, the sort column, the tray, the footer and the toast
--   The hover outline: the white box drawn round the tank under the mouse, and its test hooks
--   Clicks and start-up: telling a click from a camera drag, and wiring everything up at start

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Archetypes = require(ReplicatedStorage.Shared.Archetypes)
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local PenHit = require(script.Parent.Parent.Lib.PenHit)
local RideSlot = require(script.Parent.Parent.Lib.RideSlot)
local State = require(script.Parent.Parent.Lib.State)
local TankLap = require(script.Parent.Parent.Lib.TankLap)
local Anim = require(script.Parent.Anim)
local CatchShow = require(script.Parent.CatchShow)
local DockNotes = require(script.Parent.DockNotes)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)
local Shop = require(script.Parent.Shop)

local TankPanel = {}

----------------------------------------------------------------------------------------------------------------------
-- Sizes and colours: the window's measures, the size and variant colours and the sort orders

-- sizes in the window's own points (it is scaled to the screen)
local PANEL_W, PANEL_H = 860, 540
local SIDE = 168 -- the "Sort by" column
local SORT_FROM = 4 -- its buttons show with this many fish or more
local FOOT = 64 -- the footer bar
local CARD_W, CARD_H = 144, 264
local SMALL, SMALL_TOUCH = 28, 42 -- a card's two small buttons' height, and on a phone (the card is that much taller)
local GAP = 10
local CLICK_MOVE = 12 -- a press that moves further than this (pixels) is a camera drag, not a click
local CLICK_TIME = 0.45
local TAP_MOVE = 18 -- the same for a finger, which wobbles more than a mouse in a tap (task pen, 2026-11-30)
local TAP_TIME = 0.5
local SURE = 2.5 -- seconds a SELL button asks SURE? before it is SELL again

local SIZE_HUE = { -- as the fish tags' size words (UI.Tags), cool to hot
	Tiny = Color3.fromRGB(150, 178, 204),
	Normal = Color3.fromRGB(176, 192, 214),
	Big = Color3.fromRGB(84, 226, 190),
	Giant = Color3.fromRGB(80, 182, 255),
	Huge = Color3.fromRGB(255, 160, 48),
	Colossal = Color3.fromRGB(255, 72, 80),
}
local VARIANT_LOOK = {
	Silver = { Top = Color3.fromRGB(226, 234, 244), Bottom = Color3.fromRGB(120, 136, 160), Word = "SILVER" },
	Gold = { Top = Color3.fromRGB(255, 232, 110), Bottom = Color3.fromRGB(226, 140, 16), Word = "GOLD" },
	Rainbow = { Top = Color3.new(1, 1, 1), Bottom = Color3.new(1, 1, 1), Word = "RAINBOW" },
}
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 140)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 200, 110)),
	ColorSequenceKeypoint.new(0.4, Color3.fromRGB(240, 250, 130)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(130, 240, 170)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(120, 190, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 140, 255)),
})
local TIER_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7 }
local SIZE_RANK: { [string]: number } = {}
for i, name in Config.SizeOrder do
	SIZE_RANK[name] = i
end
local SORTS = { "Income", "Rarity", "Size" }

----------------------------------------------------------------------------------------------------------------------
-- Types and state: what a card holds and what the open window keeps

type Fish = { Key: string, Id: string, Size: string, Variant: string, On: boolean, Hand: number? }
type Card = {
	Root: Frame,
	Fill: UIGradient,
	Edge: UIStroke,
	Ring: UIStroke,
	Name: TextLabel,
	Info: TextLabel,
	Back: Frame,
	BackFill: UIGradient,
	Picture: Portrait.Portrait,
	VariantChip: Frame,
	VariantWord: TextLabel,
	VariantFill: UIGradient,
	Icons: Frame,
	Rate: TextLabel,
	Worth: TextLabel,
	Button: Shop.Button,
	Take: Shop.Button,
	Sell: Shop.Button,
	SureUntil: number, -- the SELL button asks SURE? until then
	Fish: Fish,
}

local window: Shop.Window
local list: ScrollingFrame
local tray: Frame
local headIncome: TextLabel
local footIncome: TextLabel
local countPill: Frame
local countWord: TextLabel
local bestButton: Shop.Button
local allButton: Shop.Button
local sortButtons: { [string]: Shop.Button } = {}
local sortBy = "Income"
local empty: TextLabel
local note: TextLabel
local toast: Frame
local toastWord: TextLabel
local toastFill: UIGradient
local toastAt = -math.huge
local toastShown = false
local sections: { [string]: { Head: TextLabel, Grid: Frame, Layout: UIGridLayout } } = {}
local cards: { [string]: Card } = {}
local open = false
local sortTitle: TextLabel -- the "Sort By" over its buttons
local putAllAt = 0 -- when PUT ALL IN was last pressed
local touch = false

local rideButton: Shop.Button
-- The hover outline (task c1): a white box round the whole tank, its edges drawn as lines (a SelectionBox on a clear
-- part the size of the tank's own parts together: the plot's parts that stand within the tank's footprint, not the pad,
-- the trainer, the upgrade sign or the fish), client-only, under the camera. (Not a Highlight: a Highlight outlines
-- only opaque parts, so round a glass tank it traced the frame's bars, and round a clear stand-in nothing at all;
-- tried in Studio, 2026-11-22, work/c1/hl_cmp.png)
local outline: SelectionBox? = nil
local shape: BasePart? = nil
local shapeParts = 0 -- how many of the tank's parts the box was made round
local shapeOf: BasePart? = nil -- the water the box was made round
local shapeDirty = true
local shapeWatch: { RBXScriptConnection } = {}
-- the pen's own parts and their box in the water's axes (Lib.PenHit: what a click or tap on the pen is tested against)
local penParts: { [BasePart]: boolean } = {}
local shapeLo, shapeHi = Vector3.zero, Vector3.zero
local OUTLINE_THICK = 0.3 -- studs
local OUTLINE_COLOUR = Kit.White -- (the slots' white ring, the kit's light lines)

----------------------------------------------------------------------------------------------------------------------
-- Reading the player: the tank and hands lists from the player's attributes, and what a fish earns

local function attr(name: string, default: any): any
	local value = State.Player:GetAttribute(name)
	return if value == nil then default else value
end

local function decode(name: string): { any }
	local ok, rows = pcall(function()
		return HttpService:JSONDecode(attr(name, "[]"))
	end)
	return if ok and type(rows) == "table" then rows else {}
end

-- What a fish earns a second: the server's own function (AquariumService pays by it too)
local function incomeOf(f: Fish): number
	local kind = Config.FishById[f.Id]
	return if kind then Config.incomeOf(kind, f.Size, f.Variant) else 0
end

local function tankRows(): { Fish }
	local out: { Fish } = {}
	for _, row in decode("TankList") do
		if type(row) == "table" and type(row[1]) == "string" and type(row[2]) == "string" then
			table.insert(out, {
				Key = row[1],
				Id = row[2],
				Size = tostring(row[3] or "Normal"),
				Variant = tostring(row[4] or ""),
				On = row[5] == 1,
			})
		end
	end
	return out
end

local function handRows(): { Fish }
	local out: { Fish } = {}
	for i, row in decode("Hands") do
		if type(row) == "table" and type(row[1]) == "string" and not RideSlot.is(row[4]) then
			table.insert(out, {
				Key = "H" .. i .. "|" .. row[1],
				Id = row[1],
				Size = tostring(row[2] or "Normal"),
				Variant = tostring(row[3] or ""),
				On = false,
				Hand = i,
			})
		end
	end
	return out
end

----------------------------------------------------------------------------------------------------------------------
-- Finding the tank: our plot, how far we stand from it, and whether a screen point is over it

-- Our own plot, and its tank's water (nil: no tank, or not streamed in)
local function ownPlot(): (Model?, BasePart?)
	local name = State.Player:GetAttribute("Plot")
	local blockout = workspace:FindFirstChild("ClaudeBlockout")
	local dock = blockout and blockout:FindFirstChild("Dock")
	local plots = dock and dock:FindFirstChild("Plots")
	local plot = plots and type(name) == "string" and plots:FindFirstChild(name)
	if not plot or not plot:IsA("Model") then
		return nil, nil
	end
	local water = plot:FindFirstChild("TankWater")
	return plot, if water and water:IsA("BasePart") then water else nil
end

-- How far we stand from our tank's water, across the floor (math.huge with no tank), and the reach it opens from
local function distance(): (number, number)
	local plot, water = ownPlot()
	local _, root = State.character()
	if not plot or not water or not root then
		return math.huge, 0
	end
	local offset = water.CFrame:PointToObjectSpace(root.Position)
	local half = water.Size / 2
	local dx = math.max(math.abs(offset.X) - half.X, 0)
	local dz = math.max(math.abs(offset.Z) - half.Z, 0)
	local reach = plot:GetAttribute("PanelReach")
	return math.sqrt(dx * dx + dz * dz), if type(reach) == "number" then reach else 36
end

-- The pen's box, as a click sees it (task pen, 2026-11-30; Lib.PenHit): the bounds of the pen's own parts (the fence,
-- the plate, the corner posts, the gate's sign: what is seen of it, front and sides), not the boards in front of it or
-- the seahorse, grown a little more for a finger than for a mouse. The white hover outline is drawn round the same
-- bounds. (The pen's glass, water and sign are CanQuery off in the map, so a raycast passes through them; the ray is
-- tested against this box, and a raycast says only whether something solid stands in front of it.) Made again when
-- the plot's parts change (an upgrade, streaming), never for the fish swimming in it
local function underSkipped(d: Instance, plot: Model): boolean
	local at = d.Parent
	while at and at ~= plot do
		if PenHit.NOT_PEN_MODEL[at.Name] then
			return true
		end
		at = at.Parent
	end
	return false
end

local function makeShape(plot: Model, water: BasePart)
	for _, c in shapeWatch do
		c:Disconnect()
	end
	table.clear(shapeWatch)
	table.clear(penParts)
	local parts: { BasePart } = {}
	for _, d in plot:GetDescendants() do
		if d:IsA("BasePart") and d ~= water and PenHit.isPen(d, water, underSkipped(d, plot)) then
			table.insert(parts, d)
			penParts[d] = true
		end
	end
	penParts[water] = true
	shapeLo, shapeHi = PenHit.bounds(water, parts)
	local box = shape
	if not box then
		local made = Instance.new("Part")
		made.Name = "TankOutlineBox"
		made.Anchored = true
		made.CanCollide = false
		made.CanQuery = false
		made.CanTouch = false
		made.CastShadow = false
		made.Transparency = 1
		box = made
	end
	local b = box :: BasePart
	b.Size = shapeHi - shapeLo
	b.CFrame = water.CFrame * CFrame.new((shapeLo + shapeHi) / 2)
	b.Parent = workspace.CurrentCamera
	shape, shapeOf, shapeDirty, shapeParts = b, water, false, #parts
	local fishes = plot:FindFirstChild("TankFish")
	local function changed(d: Instance)
		if d:IsA("BasePart") and not (fishes and d:IsDescendantOf(fishes)) then
			shapeDirty = true
		end
	end
	table.insert(shapeWatch, plot.DescendantAdded:Connect(changed))
	table.insert(shapeWatch, plot.DescendantRemoving:Connect(changed))
	-- (a plot upgrade makes the tank taller: the box is made again round it, task b1)
	table.insert(
		shapeWatch,
		water:GetPropertyChangedSignal("Size"):Connect(function()
			shapeDirty = true
		end)
	)
	if outline then
		outline.Adornee = b
	end
end

local function keepShape(plot: Model, water: BasePart)
	if shapeDirty or shapeOf ~= water or not shape or not shape.Parent then
		makeShape(plot, water)
	end
end

-- Whether something solid stands in front of the pen along the ray, `look` studs out (PenHit.reach): a board, a
-- neighbour's fence, the floor in front, a stall. The players (ours too) and the camera's own parts are looked through,
-- and so is what PenHit.blocks lets by (a fish, a ripple, a glow, the ground inside the margin)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function blockedBefore(origin: Vector3, direction: Vector3, at: number, look: number, water: BasePart): boolean
	if look < 0.05 then
		return false
	end
	local skip: { Instance } = { workspace.CurrentCamera :: Instance }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	for _ = 1, 8 do
		rayParams.FilterDescendantsInstances = skip
		local result = workspace:Raycast(origin, direction * look, rayParams)
		if not result then
			return false
		end
		local hit = result.Instance
		if penParts[hit :: any] then
			return false
		end
		local t = (result.Position - origin):Dot(direction)
		if hit:IsA("BasePart") and PenHit.blocks(hit, t, result.Position, water.CFrame, shapeLo, at) then
			return true
		end
		table.insert(skip, hit)
	end
	return false
end

-- Whether a point on the screen is over our pen: an input's Position (under the top bar's inset), or with `whole` a
-- point on the whole viewport (UserInputService:GetMouseLocation); `finger`: a tap, which gets the wider margin
local function overTank(x: number, y: number, whole: boolean?, finger: boolean?): boolean
	local plot, water = ownPlot()
	local camera = workspace.CurrentCamera
	if not plot or not water or not camera then
		return false
	end
	keepShape(plot, water)
	local ray = if whole then camera:ViewportPointToRay(x, y) else camera:ScreenPointToRay(x, y)
	local direction = ray.Direction.Unit
	-- the other plots' water: a ray that only grazes our margin and goes on into a neighbour's pen is theirs
	local others: { BasePart } = {}
	local plots = plot.Parent
	if plots then
		for _, other in plots:GetChildren() do
			local w = if other ~= plot then other:FindFirstChild("TankWater") else nil
			if w and w:IsA("BasePart") then
				table.insert(others, w)
			end
		end
	end
	local margin = if finger then PenHit.MARGIN_TOUCH else PenHit.MARGIN
	local at, look = PenHit.reach(water.CFrame, shapeLo, shapeHi, margin, ray.Origin, direction, others)
	if not at then
		return false
	end
	return not blockedBefore(ray.Origin, direction, at, look, water)
end

----------------------------------------------------------------------------------------------------------------------
-- Small helpers: the toast line, sale prices, rarity colours and colour codes

-- A line over the tray's foot for a moment: a refusal in the kit's red, or with `good` a gain in its green
local function say(text: string, good: boolean?)
	local pair = if good then Shop.Kinds.Cash else Shop.Kinds.Red
	toastFill.Color = Shop.halves(pair[1], pair[2])
	toastWord.Text = text
	toastAt = os.clock()
	if toastShown then
		Anim.punch(toast, 1.08) -- a new line over one still up
	end
end

-- What a fish sells for: the server's own function
local function sellOf(f: Fish): number
	local kind = Config.FishById[f.Id]
	return if kind then Config.sellOf(kind, f.Size, f.Variant) else 0
end

-- A rarity's colour as the cards use it (the Secret's own colour is near black: on a dark card its words are drawn
-- white and its tint pink)
local function tierLook(tier: string): (Color3, Color3)
	local entry = Config.Tiers[tier]
	local colour = if entry then entry.Colour else Kit.White
	if colour.R + colour.G + colour.B < 0.6 then
		return Kit.White, Kit.Pink
	end
	return colour, colour
end

local function hex(c: Color3): string
	return string.format("#%02X%02X%02X", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
end

----------------------------------------------------------------------------------------------------------------------
-- Cards: building one fish card with its buttons, and filling it in for a fish

local function newCard(f: Fish): Card
	local root: Frame = Kit.new("Frame", {
		Name = "Card",
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
	}, nil)
	Kit.corner(root, Shop.Round.Card)
	local fill = Kit.new("UIGradient", { Rotation = 90 }, root)
	local edge = Kit.stroke(root, 3, Shop.Edge)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Shop.pattern(root, "Card")
	-- the light border of an earning card (as the shop's chosen card)
	local ring: UIStroke = Kit.new(
		"UIStroke",
		{
			Name = "Earning",
			Thickness = 0,
			Color = Color3.fromRGB(236, 255, 230),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		},
		Kit.new("Frame", {
			Name = "EarningRing",
			Position = UDim2.fromOffset(-4, -4),
			Size = UDim2.new(1, 8, 1, 8),
			BackgroundTransparency = 1,
			ZIndex = 1,
		}, root)
	)

	local name = Shop.text(root, {
		Name = "FishName",
		Position = UDim2.fromOffset(8, 5),
		Size = UDim2.new(1, -16, 0, 20),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	})
	local info = Shop.text(root, {
		Name = "Info",
		Position = UDim2.fromOffset(8, 25),
		Size = UDim2.new(1, -16, 0, 15),
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		ZIndex = 4,
	})

	-- the picture, on a dark well that turns gold or rainbow with the fish
	local back: Frame = Kit.new("Frame", {
		Name = "Back",
		Position = UDim2.fromOffset(7, 44),
		Size = UDim2.new(1, -14, 0, 100),
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, root)
	Kit.corner(back, 4)
	Kit.stroke(back, 2, Shop.Edge).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local backFill = Kit.new("UIGradient", { Rotation = 90 }, back)
	Shop.pattern(back, "Body")
	local picture = Portrait.new(back, {
		Position = UDim2.fromOffset(2, 4),
		Size = UDim2.new(1, -4, 1, -8),
		ZIndex = 3,
	})
	local chip: Frame = Kit.new("Frame", {
		Name = "Variant",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(60, 17),
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, back)
	Kit.corner(chip, 4)
	Kit.stroke(chip, 2, Shop.Edge).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local chipFill = Kit.new("UIGradient", {}, chip)
	local chipWord = Shop.text(chip, {
		Size = UDim2.fromScale(1, 1),
		TextSize = 12,
		ZIndex = 6,
	})
	local icons: Frame = Kit.new("Frame", {
		Name = "Icons",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -3),
		Size = UDim2.new(1, -8, 0, 18),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, back)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 2),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
	}, icons)

	-- what it earns, in the shop's green, and the button
	local rate = Shop.text(root, {
		Name = "Rate",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 144),
		Size = UDim2.new(1, -12, 0, 26),
		TextSize = 25,
		TextColor3 = Shop.Money,
		ZIndex = 4,
	})
	local worth = Shop.text(root, {
		Name = "Worth",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 169),
		Size = UDim2.new(1, -12, 0, 15),
		TextSize = 13,
		TextColor3 = Color3.fromRGB(206, 214, 230),
		ZIndex = 4,
	})
	local b = Shop.button(root, {
		Name = "Do",
		Text = "Equip",
		TextSize = 18,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -41),
		Size = UDim2.new(1, -14, 0, 36),
	})
	b.Root.ZIndex = 4
	-- the two small ones under it: TAKE OUT (a tank fish back into the hands) and SELL (task b1)
	local take = Shop.button(root, {
		Name = "Take",
		Text = "Take Out",
		Kind = "Lavender",
		TextSize = 12,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 7, 1, -7),
		Size = UDim2.new(0.56, -10, 0, 28),
	})
	take.Root.ZIndex = 4
	local sell = Shop.button(root, {
		Name = "Sell",
		Text = "Sell",
		Kind = "Red",
		TextSize = 13,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -7, 1, -7),
		Size = UDim2.new(0.44, -8, 0, 28),
	})
	sell.Root.ZIndex = 4

	local card: Card = {
		Root = root,
		Fill = fill,
		Edge = edge,
		Ring = ring,
		Name = name,
		Info = info,
		Back = back,
		BackFill = backFill,
		Picture = picture,
		VariantChip = chip,
		VariantWord = chipWord,
		VariantFill = chipFill,
		Icons = icons,
		Rate = rate,
		Worth = worth,
		Button = b,
		Take = take,
		Sell = sell,
		SureUntil = 0,
		Fish = f,
	}
	b.Root.Activated:Connect(function()
		local now = card.Fish
		if now.Hand then
			Net.Action:FireServer("Tank", "PutIn", now.Hand, now.Id)
		elseif now.On then
			Net.Action:FireServer("Tank", "Unequip", now.Key)
		else
			Net.Action:FireServer("Tank", "Equip", now.Key)
		end
	end)
	take.Root.Activated:Connect(function()
		local now = card.Fish
		if not now.Hand then
			Net.Action:FireServer("Tank", "TakeOut", now.Key)
		end
	end)
	-- SELL asks once (SURE?) and sells on the second press: a sale can't be undone
	sell.Root.Activated:Connect(function()
		local now = card.Fish
		if os.clock() > card.SureUntil then
			card.SureUntil = os.clock() + SURE
			sell.set("Sure?", "Gold", true)
			return
		end
		card.SureUntil = 0
		sell.set("Sell", "Red", true)
		if now.Hand then
			Net.Action:FireServer("Sell", "Hand", now.Hand, now.Id)
		else
			Net.Action:FireServer("Sell", "Tank", now.Key)
		end
	end)
	return card
end

local function fill(card: Card, f: Fish, full: boolean)
	local kind = Config.FishById[f.Id]
	card.Picture.show(f.Id)
	local tier = if kind then kind.Tier else "Common"
	local words, tint = tierLook(tier)
	card.Name.Text = if kind then kind.Name else f.Id
	card.Name.TextColor3 = words
	card.Info.Text = string.format(
		'<font color="%s">%s</font>  <font color="%s">%s</font>',
		hex(Kit.lighter(words, 0.25)),
		string.upper(tier),
		hex(SIZE_HUE[f.Size] or Kit.White),
		string.upper(f.Size)
	)
	-- tinted in its rarity's colour: lit at the top, deepening into the shop's slate
	card.Fill.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Shop.Body:Lerp(Kit.lighter(tint, 0.1), 0.62)),
		ColorSequenceKeypoint.new(0.45, Shop.Body:Lerp(tint, 0.42)),
		ColorSequenceKeypoint.new(1, Shop.Body:Lerp(tint, 0.16)),
	})
	card.Ring.Thickness = if f.On then 3 else 0
	card.Edge.Color = if f.On then Kit.White else Shop.Edge
	local look = VARIANT_LOOK[f.Variant]
	card.VariantChip.Visible = look ~= nil
	if look then
		card.VariantWord.Text = look.Word
		card.VariantFill.Rotation = if f.Variant == "Rainbow" then 0 else 90
		card.VariantFill.Color = if f.Variant == "Rainbow" then RAINBOW else ColorSequence.new(look.Top, look.Bottom)
		card.BackFill.Rotation = if f.Variant == "Rainbow" then 20 else 90
		card.BackFill.Color = if f.Variant == "Rainbow"
			then RAINBOW
			else ColorSequence.new(Kit.lighter(look.Top, 0.2), look.Bottom)
	else
		card.BackFill.Rotation = 90
		card.BackFill.Color = ColorSequence.new(Shop.BodyDeep:Lerp(tint, 0.18), Shop.BodyDeep)
	end
	Archetypes.icons(card.Icons, if kind then Archetypes.line(kind) else "", 18)
	card.Rate.Text = Kit.rate(incomeOf(f))
	card.Worth.Text = "Sells for " .. Shop.cash(sellOf(f))
	-- (a card is used again for another fish as the list moves: its SURE? is that fish's no longer)
	if card.Fish.Key ~= f.Key or card.Fish.Id ~= f.Id then
		card.SureUntil = 0
	end
	card.Fish = f
	card.Take.Root.Visible = f.Hand == nil
	local small = if touch then SMALL_TOUCH else SMALL
	card.Button.Root.Position = UDim2.new(0.5, 0, 1, -13 - small)
	card.Take.Root.Size = UDim2.new(0.56, -10, 0, small)
	card.Sell.Root.Size = if f.Hand then UDim2.new(1, -14, 0, small) else UDim2.new(0.44, -8, 0, small)
	if os.clock() > card.SureUntil then
		card.Sell.set("Sell", "Red", true)
	end
	if f.Hand then
		card.Button.set("Put In", "Gold", true)
	elseif f.On then
		card.Button.set("Unequip", "Blue", true)
	elseif full then
		-- (still live: the server answers "Full" and the toast says to unequip one first)
		card.Button.set("Full", "Off", true)
	else
		card.Button.set("Equip", "Cash", true)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- The list: the sections, the sort order, and laying out every card

local function section(name: string, order: number)
	local head = Shop.text(list, {
		Name = name .. "Head",
		Size = UDim2.new(1, -8, 0, 26),
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
		RichText = true,
		LayoutOrder = order,
		ZIndex = 3,
	})
	local grid: Frame = Kit.new("Frame", {
		Name = name,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = order + 1,
		ZIndex = 3,
	}, list)
	local layout = Kit.new("UIGridLayout", {
		CellSize = UDim2.fromOffset(CARD_W, CARD_H),
		CellPadding = UDim2.fromOffset(GAP, GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
	}, grid)
	sections[name] = { Head = head, Grid = grid, Layout = layout }
end

local function byIncome(a: Fish, b: Fish): boolean
	local x, y = incomeOf(a), incomeOf(b)
	return if x ~= y then x > y else a.Key < b.Key
end

-- The order the cards are shown in ("Sort by"): only this screen's; which fish earn is the server's
local function order(a: Fish, b: Fish): boolean
	if sortBy == "Rarity" then
		local ka, kb = Config.FishById[a.Id], Config.FishById[b.Id]
		local x = TIER_RANK[if ka then ka.Tier else "Common"] or 0
		local y = TIER_RANK[if kb then kb.Tier else "Common"] or 0
		if x ~= y then
			return x > y
		end
	elseif sortBy == "Size" then
		local x, y = SIZE_RANK[a.Size] or 0, SIZE_RANK[b.Size] or 0
		if x ~= y then
			return x > y
		end
	end
	return byIncome(a, b)
end

-- The cards as last laid out, top to bottom (the stagger's order)
local laid: { GuiObject } = {}

local function refresh()
	if not open then
		return
	end
	local fish = tankRows()
	local hands = handRows()
	local most = attr("TankEarning", Config.Aquarium.Earning)
	local equipped, stored = {}, {}
	local income = 0
	for _, f in fish do
		if f.On then
			table.insert(equipped, f)
			income += incomeOf(f)
		else
			table.insert(stored, f)
		end
	end
	local full = #equipped >= most
	headIncome.Text = Kit.rate(income)
	footIncome.Text = Kit.rate(income)

	-- EQUIP BEST is bright while it would change something: a free place and a stored fish, or a stored fish that
	-- earns more than the poorest equipped one
	table.sort(equipped, byIncome)
	table.sort(stored, byIncome)
	local better = #stored > 0 and (not full or (#equipped > 0 and incomeOf(stored[1]) > incomeOf(equipped[#equipped])))
	bestButton.set(if better then "Equip Best" else "Best Equipped", if better then "Cash" else "Off", true)
	-- (nothing to put in an order until there are a few)
	for _, name in SORTS do
		sortButtons[name].Root.Visible = #fish >= SORT_FROM
	end
	sortTitle.Visible = #fish >= SORT_FROM
	allButton.Root.Visible = #hands > 0
	allButton.set("Put All In (" .. #hands .. ")", "Gold", true)
	-- the count: how many earn of how many may; red when the tank is full
	countWord.Text = "Equipped " .. #equipped .. "/" .. most
	local pill = countPill:FindFirstChildOfClass("UIGradient") :: UIGradient
	local pair = if full then Shop.Kinds.Red else Shop.Kinds.Off
	pill.Color = Shop.halves(Kit.darker(pair[1], 0.45), Kit.darker(pair[2], 0.5))
	local maxed = attr("PlotStage", 0) >= #Config.PlotUpgrades.Stages
	note.Text = if full and not maxed and Config.PlotUpgrades.On ~= 0 then "Upgrade your tank to equip more" else "" -- (only when it matters)

	table.sort(equipped, order)
	table.sort(stored, order)
	table.sort(hands, order)
	local seen: { [string]: boolean } = {}
	table.clear(laid)
	local function lay(rows: { Fish }, where: string)
		for i, f in rows do
			local key = if f.Hand then f.Key else "T" .. f.Key
			seen[key] = true
			local card = cards[key]
			if not card then
				card = newCard(f)
				cards[key] = card
			end
			card.Root.LayoutOrder = i
			card.Root.Parent = sections[where].Grid
			table.insert(laid, card.Root)
			fill(card, f, full)
		end
	end
	lay(hands, "Hands")
	lay(equipped, "Earning")
	lay(stored, "Stored")
	for key, card in cards do
		if not seen[key] then
			card.Root:Destroy()
			cards[key] = nil
		end
	end
	local gold = hex(Kit.Sun)
	sections.Hands.Head.Visible = #hands > 0
	sections.Hands.Grid.Visible = #hands > 0
	sections.Hands.Head.Text = string.format(
		'<font color="%s">In Your Hands</font> (%d)<font size="16" color="#c4ccdc">   PUT IN one, or PUT ALL IN</font>',
		gold,
		#hands
	)
	sections.Earning.Head.Visible = #equipped > 0
	sections.Earning.Grid.Visible = #equipped > 0
	sections.Earning.Head.Text = string.format("Earning (%d/%d)", #equipped, most)
	sections.Stored.Head.Visible = #stored > 0
	sections.Stored.Grid.Visible = #stored > 0
	sections.Stored.Head.Text = "Stored (" .. #stored .. ")"
	empty.Visible = #fish == 0 and #hands == 0
end

----------------------------------------------------------------------------------------------------------------------
-- Fitting the screen: the window's size and the number of card columns for this screen

-- The window's size and its points for this screen; the cards' columns follow the width. (Shop.window's own fit, made
-- roomier on a phone: the window takes the whole height there, so the cards' words stay readable)
local function layout()
	local camera = workspace.CurrentCamera
	if not camera or not window then
		return
	end
	local view = camera.ViewportSize
	touch = Kit.touch()
	-- (Studio's phone still: the workspace's "PanelPhone", a phone's screen in pixels, lays the window out for that
	-- screen in a box of its size in the middle of this one)
	local phone = if RunService:IsStudio() then workspace:GetAttribute("PanelPhone") else nil
	if typeof(phone) == "Vector2" then
		view = phone
		touch = true
	end
	-- (a phone kept clear: not under Roblox's top bar; a phone's smaller layout: Config.Phone.WindowSize of it)
	local area, side, top, foot = Kit.windowArea(view, touch)
	local s = math.clamp(view.Y / (if touch then 430 else 720), 0.5, 1.4)
	if Kit.phoneSmaller(touch) and not Kit.phoneClear(touch) then
		s *= Config.Phone.WindowSize
	end
	local w = math.min(PANEL_W, area.X / s - 24)
	local h = math.min(PANEL_H, area.Y / s - 14)
	window.Scale.Scale = s
	window.Frame.Size = UDim2.fromOffset(w, h)
	window.Root.Size = UDim2.new(1 / s, -2 * side / s, 1 / s, -(top + foot) / s)
	window.Root.Position = UDim2.fromOffset(side, top)
	if typeof(phone) == "Vector2" then
		local whole = camera.ViewportSize
		window.Root.Size = UDim2.fromOffset(area.X / s, area.Y / s)
		window.Root.Position = UDim2.fromOffset((whole.X - view.X) / 2 + side, (whole.Y - view.Y) / 2 + top)
	end
	-- the tray's width: the window's, less its body's padding, the side column and the gap
	local trayWide = w - (Shop.Pad + 2) * 2 - SIDE - 12
	local columns = math.max(1, math.floor((trayWide - 40 + GAP) / (CARD_W + GAP)))
	for _, s2 in sections do
		s2.Layout.FillDirectionMaxCells = columns
		s2.Layout.CellSize = UDim2.fromOffset(CARD_W, CARD_H + if touch then SMALL_TOUCH - SMALL else 0)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Opening and closing: the fish to ride, showing the window, and the calls other modules use

-- Our tank's fish swimming in it now, the one nearest us (what RIDE A FISH gets us on)
local function nearestTankFish(): Model?
	local plot = ownPlot()
	local shown = plot and plot:FindFirstChild("TankFish")
	local _, root = State.character()
	if Config.TankRide.On == 0 or not shown or not root then
		return nil
	end
	local best, found = math.huge, nil
	for _, m in shown:GetChildren() do
		if m:IsA("Model") and m.PrimaryPart and CollectionService:HasTag(m, "TankFish") then
			-- (where it shows: with Config.Perf.TankRootStill its Root stays still, Lib.TankLap.placeOf)
			local at = TankLap.placeOf(m)
			local d = ((if at then at.Position else m.PrimaryPart.Position) - root.Position).Magnitude
			if d < best then
				best, found = d, m
			end
		end
	end
	return found
end

local function show(on: boolean)
	local opening = not window.isOpen()
	open = on and State.Mode == "Dock" and not State.Player:GetAttribute("TankRide")
	if open then
		refresh()
		rideButton.Root.Visible = nearestTankFish() ~= nil
	end
	window.show(open)
	-- the cards pop in one after another as it opens (only then: a refresh doesn't replay it)
	if open and opening then
		Anim.stagger(laid)
		-- carrying fish: they are the first cards, so the list starts at the top, and PUT ALL IN jumps once the cards
		-- are in (task pen, 2026-11-30: PUT IN and PUT ALL IN easy to find; a press still puts them in, never the click)
		if #handRows() > 0 then
			list.CanvasPosition = Vector2.zero
			task.delay(0.35, function()
				if open and allButton.Root.Visible then
					Anim.punch(allButton.Root, 1.18)
				end
			end)
		end
	end
end

-- Studio's tests: open or close the popup as a click on the tank does
-- Test hook: only the Studio checks call this (tools/studio/b1_inventory_check.py, c1_tank_hotbar_check.py).
function TankPanel.toggle(on: boolean)
	show(on)
end

function TankPanel.isOpen(): boolean
	return open
end

-- The cards' order ("Income", "Rarity" or "Size"): the Sort by buttons, and Studio's tests
function TankPanel.sort(name: string)
	sortBy = name
	for other, b in sortButtons do
		b.set(nil, if other == sortBy then "Cash" else "Off")
	end
	refresh()
end

-- A line in the toast (Studio's tests: the refusals' look)
-- Test hook: only the Studio checks call this (tools/ui/shop_kit/tank_client.luau).
function TankPanel.notice(text: string)
	say(text)
end

----------------------------------------------------------------------------------------------------------------------
-- Building the window: the header, the sort column, the tray, the footer and the toast

local function build()
	window = Shop.window({
		Name = "TankPanel",
		Parent = State.Player:WaitForChild("PlayerGui"),
		Title = "Your Tank",
		Icon = "Bubble",
		Head = "Kelp",
		Width = PANEL_W,
		Height = PANEL_H,
		DisplayOrder = 8,
		OnClose = function()
			show(false)
		end,
	})
	window.fit = layout
	local body = window.Body

	-- the tank's earnings in the header, before the X
	local label, holder = Shop.money(window.Header, {
		Name = "Income",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(Shop.HeadHigh + 2), 0.5, 0),
		Size = UDim2.fromOffset(300, 40),
		TextSize = 34,
		ZIndex = 4,
	})
	headIncome = label
	holder.ZIndex = 4

	-- the "Sort by" column
	local side: Frame = Kit.new("Frame", {
		Name = "Side",
		Size = UDim2.new(0, SIDE, 1, -(FOOT + 12)),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, body)
	Kit.new("UIListLayout", {
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, side)
	sortTitle =
		Shop.text(side, { Size = UDim2.new(1, 0, 0, 28), TextSize = 26, Text = "Sort By", LayoutOrder = 1, ZIndex = 3 })
	for i, name in SORTS do
		local b = Shop.sort(side, {
			Name = "Sort" .. name,
			Text = "  " .. name,
			On = name == sortBy,
			Size = UDim2.new(1, 0, 0, 44),
			LayoutOrder = 1 + i,
		})
		sortButtons[name] = b
		b.Root.Activated:Connect(function()
			TankPanel.sort(name)
		end)
	end
	-- riding a fish in the tank (task c1: the glass's prompt did it with empty hands; it went with the prompt)
	rideButton = Shop.button(side, {
		Name = "Ride",
		Text = "Ride a Fish",
		Kind = "Blue",
		TextSize = 20,
		Size = UDim2.new(1, 0, 0, 44),
		LayoutOrder = 8,
	})
	rideButton.Root.Visible = false
	rideButton.Root.Activated:Connect(function()
		local fish = nearestTankFish()
		if fish then
			show(false)
			Net.Action:FireServer("TankRide", "On", fish)
		end
	end)
	note = Shop.text(side, {
		Name = "Note",
		Size = UDim2.new(1, -6, 0, 54),
		TextSize = 14,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = Color3.fromRGB(196, 204, 220),
		LayoutOrder = 9,
		ZIndex = 3,
	})

	-- the cards' tray
	tray = Shop.inset(body, {
		Name = "Tray",
		Position = UDim2.fromOffset(SIDE + 12, 0),
		Size = UDim2.new(1, -(SIDE + 12), 1, -(FOOT + 12)),
		ZIndex = 2,
	})
	list = Kit.new("ScrollingFrame", {
		Name = "List",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.fromRGB(150, 220, 120),
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 3,
	}, tray)
	Kit.new("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	}, list)
	Kit.new("UIPadding", {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
	}, list)
	section("Hands", 1)
	section("Earning", 3)
	section("Stored", 5)
	empty = Shop.text(tray, {
		Name = "Empty",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(1, -40, 0, 70),
		TextSize = 26,
		TextWrapped = true,
		Text = "No fish yet",
		Visible = false,
		ZIndex = 4,
	})

	-- the footer: the totals, PUT ALL IN, EQUIP BEST
	local foot = Shop.inset(body, {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, FOOT),
		ZIndex = 2,
	})
	local totals: Frame = Kit.new("Frame", {
		Name = "Totals",
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -420, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, foot)
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, totals)
	Shop.text(totals, {
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 28,
		Text = "Earning:",
		LayoutOrder = 1,
		ZIndex = 3,
	})
	local fi, fh = Shop.money(totals, {
		Name = "Total",
		Size = UDim2.fromOffset(0, 36),
		TextSize = 28,
		Align = Enum.HorizontalAlignment.Left,
		ZIndex = 3,
	})
	fh.AutomaticSize = Enum.AutomaticSize.X
	fh.LayoutOrder = 2
	footIncome = fi
	countPill = Kit.new("Frame", {
		Name = "Count",
		Size = UDim2.fromOffset(0, 34),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		LayoutOrder = 3,
		ZIndex = 3,
	}, totals)
	Kit.corner(countPill, 5)
	Kit.stroke(countPill, 2, Shop.Edge)
	Kit.new("UIGradient", { Rotation = 90 }, countPill)
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, countPill)
	countWord = Shop.text(countPill, {
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 19,
		ZIndex = 4,
	})
	bestButton = Shop.button(foot, {
		Name = "Best",
		Text = "Equip Best",
		Kind = "Cash",
		TextSize = 22,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(196, 46),
	})
	bestButton.Root.ZIndex = 4
	bestButton.Root.Activated:Connect(function()
		Net.Action:FireServer("Tank", "Best")
	end)
	allButton = Shop.button(foot, {
		Name = "PutAll",
		Text = "Put All In",
		Kind = "Gold",
		TextSize = 20,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -216, 0.5, 0),
		Size = UDim2.fromOffset(190, 46),
	})
	allButton.Root.ZIndex = 4
	allButton.Root.Activated:Connect(function()
		putAllAt = os.clock()
		Net.Action:FireServer("Tank", "PutAll")
	end)
	-- all in: the window goes, so the fish and what they earn are what is seen (2026-11-24; a refusal leaves it up).
	-- Not when Equip Best would earn more: it stays, and that button jumps
	Net.Ride.OnClientEvent:Connect(function(what: string, _n: any, _gained: any, _income: any, _id: any, more: any)
		if what ~= "Deposited" or not open then
			return
		end
		if type(more) == "number" and more > 0 then
			Anim.punch(bestButton.Root, 1.18)
			say("PRESS EQUIP BEST: +" .. Kit.rate(more), true)
		elseif os.clock() - putAllAt < 2 then
			show(false)
		end
		putAllAt = 0
	end)

	-- a refusal, over the tray's foot: the kit's red bar
	toast = Kit.new("Frame", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, (SIDE + 12) / 2, 1, -(FOOT + 22)),
		Size = UDim2.fromOffset(610, 44),
		BackgroundColor3 = Kit.White,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
	}, body)
	Kit.corner(toast, 6)
	Kit.stroke(toast, 3, Shop.Edge)
	toastFill =
		Kit.new("UIGradient", { Rotation = 90, Color = Shop.halves(Shop.Kinds.Red[1], Shop.Kinds.Red[2]) }, toast)
	Shop.pattern(toast, "Button")
	toastWord = Shop.text(toast, { Size = UDim2.fromScale(1, 1), TextSize = 19, ZIndex = 9 })
end

----------------------------------------------------------------------------------------------------------------------
-- The hover outline: the white box drawn round the tank under the mouse, and its test hooks

-- The whole tank outlined while the mouse is over it, near enough to open it, the popup shut (task c1)
local function keepOutline(hovered: boolean)
	local plot, water = ownPlot()
	if not plot or not water then
		if outline then
			outline.Visible = false
		end
		return
	end
	if hovered then
		keepShape(plot, water)
	end
	if not outline then
		outline = Kit.new("SelectionBox", {
			Name = "TankHover",
			Adornee = shape,
			Color3 = OUTLINE_COLOUR,
			LineThickness = OUTLINE_THICK,
			SurfaceTransparency = 1,
			Transparency = 0,
			Visible = false,
		}, State.Player:WaitForChild("PlayerGui"))
	end
	(outline :: SelectionBox).Visible = hovered and shape ~= nil
end

-- (Studio's tests: a mouse point on the whole viewport to use in place of the real mouse, nil for the mouse again)
local testMouse: Vector2? = nil
-- Test hook: only the Studio checks call this (tools/studio/b1_inventory_check.py, c1_tank_hotbar_check.py).
function TankPanel.pretendMouse(at: Vector2?)
	if RunService:IsStudio() then
		testMouse = at
	end
end

-- (Studio's tests: whether the outline is on, and round how many of the tank's parts)
-- Test hook: only the Studio checks call this (tools/studio/b1_inventory_check.py, c1_tank_hotbar_check.py).
function TankPanel.outlined(): (boolean, number)
	local on = outline ~= nil and outline.Visible and outline.Adornee ~= nil
	return on, shapeParts
end

----------------------------------------------------------------------------------------------------------------------
-- Clicks and start-up: telling a click from a camera drag, and wiring everything up at start

-- A press on the world (not on a button): a click if it neither moved far nor lasted long
local function watchClicks()
	local downAt: { [InputObject]: { at: Vector3, t: number } } = {}
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		local kind = input.UserInputType
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
			downAt[input] = { at = input.Position, t = os.clock() }
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject, processed: boolean)
		local start = downAt[input]
		downAt[input] = nil
		-- (a click while the end of a dive shows is its skip, not the tank's; and a tap through a dock window's dim
		-- doesn't open the tank over it)
		if not start or processed or State.Mode ~= "Dock" or CatchShow.showing() or Shop.Page ~= nil then
			return
		end
		-- (a finger may wobble a little more in a tap than a mouse in a click; further is the camera turning)
		local finger = input.UserInputType == Enum.UserInputType.Touch
		local move, time = if finger then TAP_MOVE else CLICK_MOVE, if finger then TAP_TIME else CLICK_TIME
		if (input.Position - start.at).Magnitude > move or os.clock() - start.t > time then
			return
		end
		TankPanel.click(input.Position.X, input.Position.Y, finger)
	end)
end

-- A click or tap at a point on the screen (an input's Position): on our pen and near enough, the popup opens (or
-- shuts); `finger`: a tap (Lib.PenHit's wider margin). Studio's tests call it too. True when it was on the pen
function TankPanel.click(x: number, y: number, finger: boolean?): boolean
	if State.Mode ~= "Dock" or not overTank(x, y, false, finger) then
		return false
	end
	local gap, reach = distance()
	if gap <= reach then
		show(not open)
	elseif gap <= reach + 60 then
		DockNotes.note("WALK CLOSER!", "Your tank opens beside it", false)
	end
	return true
end

function TankPanel.init()
	if Config.Aquarium.On == 0 then
		return
	end
	build()
	watchClicks()
	for _, name in { "TankList", "Hands", "TankEarning", "EquippedKey" } do
		State.Player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	Net.Ride.OnClientEvent:Connect(function(kind: string, reason: any, coins: any)
		if kind == "TankDenied" and reason == "Full" then
			-- (the reference's pen-full moment: a pill in the middle of the screen, UI.DockNotes)
			DockNotes.full("Upgrade your tank to equip more")
		elseif kind == "TankDenied" then
			say(
				if reason == "Hands"
					then "YOU CARRY " .. Config.Tame.Carry .. " ALREADY"
					elseif reason == "Far" then "TOO FAR AWAY"
					elseif reason == "Equipped" then "UNEQUIP IT FIRST"
					elseif reason == "Ride" then "THAT'S YOUR RIDE FISH"
					else "THAT FISH IS GONE"
			)
		elseif kind == "Sold" and type(coins) == "number" then
			local sold = Config.FishById[tostring(reason)]
			say(
				string.format("SOLD %s FOR %s", string.upper(if sold then sold.Name else "A FISH"), Shop.cash(coins)),
				true
			)
		end
	end)
	State.ModeChanged.Event:Connect(function(mode: string)
		if mode ~= "Dock" then
			show(false)
		end
	end)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
	UserInputService.LastInputTypeChanged:Connect(function()
		if Kit.touch() ~= touch then
			layout()
			refresh()
		end
	end)
	layout()
	local lastLook = 0
	RunService.RenderStepped:Connect(function()
		local up = os.clock() - toastAt < 2.2
		if up ~= toastShown then
			toastShown = up
			Anim.toast(toast, up)
		end
		-- (a SELL button left at SURE? goes back by itself)
		if open then
			for _, card in cards do
				if card.SureUntil ~= 0 and os.clock() > card.SureUntil then
					card.SureUntil = 0
					card.Sell.set("Sell", "Red", true)
				end
			end
		end
		if os.clock() - lastLook < 0.05 then
			return
		end
		lastLook = os.clock()
		local hovered = false
		if State.Mode == "Dock" and not State.Player:GetAttribute("TankRide") then
			local gap, reach = distance()
			local mouse = testMouse or UserInputService:GetMouseLocation()
			hovered = gap <= reach and not open and (not touch or testMouse ~= nil) and overTank(mouse.X, mouse.Y, true)
			-- walked away: it closes
			if open and gap > reach + 8 then
				show(false)
			end
			if open then
				rideButton.Root.Visible = nearestTankFish() ~= nil
			end
		end
		keepOutline(hovered)
	end)
end

return TankPanel
