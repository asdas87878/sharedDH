--!strict
-- The aquarium (the user, 2026-11-16: "catches are for depositing in your aquarium, in which they then earn money").
-- The other half of the loop (docs/design/core-loop.md, docs/design/aquarium.md): what a dive catches goes into the
-- player's own tank on the dock, and the best fish in it earn coins every second.
--   A plot each: the map's Dock.Plots.PlotN (TankWater, Pad, SignBoard). A player takes the first free one
--   as they join and gives it up as they leave. With more players than plots, the rest have none: their catch is only
--   counted, as before.
--   Coming home: a player who is carrying fish wakes on the dock at their own tank (RideService.Home), not at the
--   dock's spawn. The catch stays in their hands (the slots) until they put it in: at their own tank a prompt on the
--   tank's front (a click or tap, task e2; there is no pad any more, task k1) puts the chosen fish in, one at a time (Action "Place", index, id; AquariumController; RideService.takeCarried). A failed
--   dive keeps its catch the same way.
--   Earning: each fish earns by what it takes to hold at home, its size and its colour (Config.incomeOf). Up to
--   Config.earningOf(the plot's stage) of them are equipped and earn; the rest are kept (stored) and earn nothing. A
--   new fish takes a free place if there is one (Aquarium.AutoEquip), else it is stored.
--   The inventory (Hugo, 2026-11-22, task b1): the tank is the player's whole inventory and has no limit
--   (Aquarium.Hold 0). A fish is put in (deposited) and taken out into the hands again ("TakeOut", key: refused
--   "Hands" when the seven slots are full); depositing is not equipping. Any fish can be sold, from the tank or the
--   hands, for Config.sellOf coins: Action "Sell", "Tank", key | "Hand", index, id, anywhere on the dock (so a sell
--   stall can ask too); answered with Ride "Sold", id, coins, or "TankDenied", "Gone" or
--   "Equipped" (a fish equipped in the tank is never sold: it must be unequipped first; task b2) or "Ride" (the ride
--   fish, Q, has a slot of its own and is never held, put in, sold or fused from the hands: Hugo, 2026-11-29).
--   Fusing (Hugo, 2026-11-25; docs/design/fusing.md): AquariumService.fuse, FuseService's one step: three fish of a kind,
--   from the tank and the hands, become one.
--   Plot upgrades (the same task; Config.PlotUpgrades): a sign in the seahorse sign's style stands in front of the
--   far-left end of the tank's front (the parts PlotBoard and PlotPost, made here when the map has none; written on
--   by Client.UI.UpgradeSign). A click on its cash block asks Action "Plot", "Up": the owner, alive, on the dock,
--   within PlotUpgrades.SignNear of the board, not at the top stage, for the stage's price. Each stage lets
--   PlotUpgrades.Slots more fish be equipped and makes the tank PlotUpgrades.Taller studs taller (its water and posts
--   stretched, its rim, surface and sign lifted; put back as the owner leaves). Answered with Ride "PlotUp", stage
--   or "PlotNo", why ("Near", "Top", "Coins", "Dead", "Busy"). The player's "PlotStage" attribute is the stage and
--   "TankEarning" how many may be equipped.
--   The tank's popup (Hugo, 2026-11-19: "you should be able to click on the plot from nearby, then get a little popup
--   where you can equip the best fish instantly, unequip certain fishes and see how much money they produce"):
--   Client.UI.TankPanel. Its asks are Action "Tank", verb, a, b: "Best" (equip the best Earning, the rest stored),
--   "Equip", key, "Unequip", key, "PutIn", index, id (one carried fish in) and "PutAll" (every carried fish in). Each
--   only on the dock, near one's own tank (the plot's "PanelReach" attribute, studs from the tank, plus some slack);
--   refused with Ride "TankDenied", reason ("Far", "Full", "Gone"). What the popup shows comes from the player's
--   attributes "TankList" (every fish: key, id, size, variant, 1 if equipped) and "Hands" (what they carry: id, size,
--   variant, key, oldest first). Coins are the player's "Coins" attribute (the
--   HUD's coin row shows itself when it is there), "Income" what the tank earns a second, "TankFish" how many it holds.
--   Seen: the earning fish swim in the tank, small. The server puts each in its place, anchored, with the tag
--   "TankFish" and the numbers of its lap; every client moves them round itself (AquariumController), so they cost no
--   traffic. They are not in Workspace.Fish, so nothing can lock on to one or tag it. Its owner can ride one inside the
--   tank (Hugo, 2026-11-20, task k1: TankRideService, Config.TankRide).
--   Holding a fish over the head (Hugo, 2026-11-20; docs/design/holding.md): Action "Hold", index, id holds the
--   index-th fish the player carries (oldest first, which must still be `id`); index 0 puts it away. Only on the
--   dock. The server builds the fish, small, and welds it over the player's head, so everyone sees it; every client
--   lifts the arms (HoldController). The player's attributes: "HeldFish" (its id), "HeldSize", "HeldVariant",
--   "HeldIndex" (its place in the hands now). Held means one of the fish in the hands, that very one: once it is not
--   there any more (put in the tank, or gone any other way) it is put away. A new body (a respawn, a reset) puts it
--   away. A dive keeps it held, unseen. Holding is not riding (task e3): Q makes the held fish the ride fish
--   (RideService.equippedOf), and only that is ridden on land, after a dive in and after the sub.
-- For the session only: there are no saves yet.

-- In this file, in order:
--   Setup: services, modules, the tank and held-fish records, and a plot part finder
--   Signs: the plot's sign, its face and the upgrade board on it
--   The tank's height: remembering the map's tank and raising it for each stage
--   Shown fish and attributes: the tank's fish in the water, and what the player's attributes say
--   Holding over the head: building the held fish, dropping it, putting it away and holding another
--   The tank's fish: adding, trimming, placing, equipping, taking out and selling
--   Fusing: three fish of the tank and the hands made one
--   Upgrades and plots: buying the next stage, a player taking a plot, and leaving it
--   Where a player stands: on a plot, in front of its tank, and the way home
--   For other services: the plot, the shown fish, coins, spending and giving
--   The holding remote: the Hold ask, which works with or without a tank
--   Init and Start: the plots, the hooks into RideService, the tank asks, and the coin payout loop

----------------------------------------------------------------------------------------------------------------------
-- Setup: services, modules, the tank and held-fish records, and a plot part finder

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fuse = require(ReplicatedStorage.Shared.Fuse)
local Net = require(ReplicatedStorage.Shared.Net)
local StandName = require(ReplicatedStorage.Shared.StandName)
local Variants = require(ReplicatedStorage.Shared.Variants)
local FishModel = require(script.Parent.Parent.Lib.FishModel)
local Analytics = require(script.Parent.Analytics)
local PackService = require(script.Parent.PackService)
local RideService = require(script.Parent.RideService)

type Entry = {
	Key: string, -- the fish's own name in its tank, for the popup's asks
	Id: string,
	Size: string,
	Variant: string,
	Income: number,
	On: boolean, -- equipped: earning and swimming in the tank
}
type Tank = {
	Player: Player,
	Plot: Model,
	Fish: { Entry }, -- everything in the tank, the best earner first
	Coins: number,
	Income: number, -- coins a second: the equipped ones (at most Config.earningOf(Stage))
	Stage: number, -- the plot's stage, 0 to #PlotUpgrades.Stages (how many may be equipped, how tall the tank is)
	Made: number, -- fish keys handed out so far
	Hands: string, -- the "Hands" attribute last written
	Shown: Folder?,
	Keys: { [Model]: string }, -- each shown fish's entry Key (server only: a shown model carries none)
	ShownAs: string?, -- which fish those are (shownAs): the water is only laid out again when that changes
	Dumped: { DumpedFish }?, -- the Fish list dump() last handed to the save, kept while the fish are the same
}
type DumpedFish = { Id: string, Size: string, Variant: string, On: boolean }

local AquariumService = {}

-- Set by LessonService (only with Config.Lesson.On): told after each fish sold, so the lesson on selling ends on a real sale
AquariumService.Sold = nil :: ((player: Player, id: string) -> ())?

AquariumService.Tag = "TankFish"

local EVERY = 0.25 -- seconds between looks at who is standing where
-- How near one's own tank the popup opens (studs from the tank's water, across the floor), and the server's slack
-- over that for lag. Written on each plot as "PanelReach" so the player's machine uses the same number
local PANEL_REACH = 36
local PANEL_SLACK = 12
local plots: { Model } = {}
local tanks: { [Player]: Tank } = {}
local owners: { [Model]: Player } = {}

-- The fish a player holds over their head: the very entry of their hands (RideService.carried), and its model while shown
type Held = { Carry: RideService.Carry, Model: Model?, Body: Model? }
local held: { [Player]: Held } = {}
local heldFolder: Folder? = nil

local function part(plot: Model, name: string): BasePart?
	local found = plot:FindFirstChild(name)
	return if found and found:IsA("BasePart") then found else nil
end

----------------------------------------------------------------------------------------------------------------------
-- Signs: the plot's sign, its face and the upgrade board on it

-- The plot's sign, in the hub's sign style (the user's pick of 2026-11-16, "B": the gate's sign; docs/design/ui.md):
-- a blue board, a white band across its top with the owner's name in blue, and under it what the tank earns in white
-- letters with a dark edge. A free tank says so, paler, with no band.
-- Each player's own machine writes "YOUR TANK" over its own tank's band (Client.UI.HubSigns shows the label "Mine"
-- and hides "Owner"), so nothing here sets those two labels' Visible after they are made.
local SIGN_BLUE = Color3.fromRGB(30, 140, 255)
local SIGN_INK = Color3.fromRGB(16, 36, 63)
local SIGN_PALE = Color3.fromRGB(196, 224, 255)
local SIGN_FONT = Enum.Font.LuckiestGuy

local function signFace(board: BasePart, name: string, face: Enum.NormalId): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = name
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	local root = Instance.new("Frame")
	root.Name = "Board"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = SIGN_BLUE
	root.BorderSizePixel = 0
	root.Parent = gui
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.Size = UDim2.fromScale(1, 0.3)
	band.BackgroundColor3 = Color3.new(1, 1, 1)
	band.BorderSizePixel = 0
	band.Parent = root
	for _, which in { "Owner", "Mine" } do
		local label = Instance.new("TextLabel")
		label.Name = which
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.03, 0.08)
		label.Size = UDim2.fromScale(0.94, 0.84)
		label.Font = SIGN_FONT
		label.TextScaled = true
		label.TextColor3 = SIGN_BLUE
		label.Text = if which == "Mine" then "YOUR TANK" else ""
		label.Visible = which == "Owner"
		label.Parent = band
	end
	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.Font = SIGN_FONT
	text.TextScaled = true
	text.Parent = root
	local edge = Instance.new("UIStroke")
	edge.Thickness = 3
	edge.Color = SIGN_INK
	edge.LineJoinMode = Enum.LineJoinMode.Round
	edge.Parent = text
	gui.Parent = board
	return gui
end

local function sign(plot: Model, tank: Tank?)
	local board = part(plot, "SignBoard")
	if not board then
		return
	end
	local owner = if tank then tank.Player.DisplayName else ""
	local text = if not tank
		then "FREE TANK"
		elseif tank.Income > 0 then "$" .. Config.rate(tank.Income) .. "/s"
		else "no fish yet"
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local name = "Sign" .. face.Name
		local gui = board:FindFirstChild(name)
		if gui and not gui:FindFirstChild("Board") then
			gui:Destroy() -- (a sign of the old build)
			gui = nil
		end
		local root = (gui or signFace(board, name, face)):FindFirstChild("Board")
		local band = root and root:FindFirstChild("Band")
		local ownerLabel = band and band:FindFirstChild("Owner")
		local label = root and root:FindFirstChild("Text")
		if
			band
			and band:IsA("Frame")
			and ownerLabel
			and ownerLabel:IsA("TextLabel")
			and label
			and label:IsA("TextLabel")
		then
			band.Visible = tank ~= nil
			ownerLabel.Text = owner
			label.Text = text
			label.TextColor3 = if tank then Color3.new(1, 1, 1) else SIGN_PALE
			label.Position = if tank then UDim2.fromScale(0.03, 0.34) else UDim2.fromScale(0.05, 0.2)
			label.Size = if tank then UDim2.fromScale(0.94, 0.6) else UDim2.fromScale(0.9, 0.6)
		end
	end
end

-- The owner over the tank (Hugo, 2026-11-29): their Roblox head picture in a round frame and their display name under
-- it, floating over the middle of the water's top, in the market stands' letters (Shared/StandName). The sign on
-- the gate keeps saying what the tank earns. It hangs on an unseen part, OwnerMark, made before the tank's height is
-- remembered and lifted with the water's top (LIFTED), so a taller stage carries it up. A free tank shows none; a
-- tank that changes hands (leave, then join) shows its new owner at once. Everyone sees every tank's, their own too.
local TAG_WIDE, TAG_HIGH = 22, 13 -- studs
local TAG_OVER = 2 -- studs between the water's top and the tag's foot
local TAG_FACE = 0.68 -- of the tag's height: the head picture (square, round); the name has the rest
local TAG_FRAME = Color3.fromRGB(235, 245, 255)

local function headshot(userId: number): string
	-- (Studio's test players have no picture: ids 0 and under)
	return if userId > 0 then `rbxthumb://type=AvatarHeadShot&id={userId}&w=150&h=150` else ""
end

local function ownerTag(plot: Model, player: Player?)
	local mark = part(plot, "OwnerMark")
	if not mark then
		local water = part(plot, "TankWater")
		if not water then
			return
		end
		local p = Instance.new("Part")
		p.Name = "OwnerMark"
		p.Size = Vector3.new(1, 1, 1)
		p.CFrame = CFrame.new(water.Position + Vector3.new(0, water.Size.Y / 2, 0))
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = plot
		mark = p
	end
	assert(mark, "(made above)")
	local tag = mark:FindFirstChild("OwnerTag")
	if not (tag and tag:IsA("BillboardGui")) then
		local b = Instance.new("BillboardGui")
		b.Name = "OwnerTag"
		b.Size = UDim2.fromScale(TAG_WIDE, TAG_HIGH)
		b.StudsOffsetWorldSpace = Vector3.new(0, TAG_OVER + TAG_HIGH / 2, 0)
		b.MaxDistance = StandName.Far
		b.LightInfluence = 0
		b.Enabled = false
		local frame = Instance.new("Frame")
		frame.Name = "Frame"
		frame.AnchorPoint = Vector2.new(0.5, 0)
		frame.Position = UDim2.fromScale(0.5, 0)
		frame.Size = UDim2.fromScale(TAG_FACE * TAG_HIGH / TAG_WIDE, TAG_FACE)
		frame.BackgroundColor3 = TAG_FRAME
		frame.BorderSizePixel = 0
		frame.Parent = b
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = frame
		local rim = Instance.new("UIStroke")
		rim.Thickness = StandName.Edge
		rim.Color = StandName.Ink
		rim.Parent = frame
		local face = Instance.new("ImageLabel")
		face.Name = "Face"
		face.BackgroundTransparency = 1
		face.Size = UDim2.fromScale(1, 1)
		face.Image = ""
		face.Parent = frame
		local faceRound = Instance.new("UICorner")
		faceRound.CornerRadius = UDim.new(0.5, 0)
		faceRound.Parent = face
		StandName.line(b, "Name", "", Enum.Font.GothamBlack, TAG_FACE + 0.04, 1 - TAG_FACE - 0.04, StandName.Edge)
		b.Parent = mark
		tag = b
	end
	assert(tag and tag:IsA("BillboardGui"), "(made above)")
	local frame = tag:FindFirstChild("Frame")
	local face = frame and frame:FindFirstChild("Face")
	local name = tag:FindFirstChild("Name")
	if face and face:IsA("ImageLabel") then
		face.Image = if player then headshot(player.UserId) else ""
	end
	if name and name:IsA("TextLabel") then
		name.Text = if player then player.DisplayName else ""
	end
	tag:SetAttribute("UserId", if player then player.UserId else nil)
	tag.Enabled = player ~= nil
end

-- The plot's upgrade sign (task b1): the seahorse sign's board and post (TrainService.upgradeSign's parts, under
-- other names), in front of the far-left end of the tank's front as one faces the tank, its face toward the hub.
-- A map that already has a PlotBoard keeps its own.
local BOARD_EDGE = Color3.fromRGB(10, 12, 22) -- (the writing's border colour: Shop.Edge)
local BOARD_POST = Color3.fromRGB(28, 32, 46)

local function plotSign(plot: Model, way: Vector3)
	local water = part(plot, "TankWater")
	local pad = part(plot, "Pad")
	if plot:FindFirstChild("PlotBoard") or not water or Config.PlotUpgrades.On == 0 then
		return
	end
	local s = Config.PlotUpgrades.Sign
	local left = way:Cross(Vector3.yAxis).Unit -- (the left of someone facing the tank)
	local half = water.Size / 2
	local face = math.abs(way:Dot(water.CFrame.RightVector)) * half.X
		+ math.abs(way:Dot(water.CFrame.LookVector)) * half.Z
	local wide = math.abs(left:Dot(water.CFrame.RightVector)) * half.X
		+ math.abs(left:Dot(water.CFrame.LookVector)) * half.Z
	local floor = if pad then pad.Position.Y + pad.Size.Y / 2 else water.Position.Y - half.Y
	local at = Vector3.new(water.Position.X, floor, water.Position.Z)
		+ way * (face + s.Ahead)
		+ left * (wide - s.Inset - s.Wide / 2)
	local function piece(name: string, size: Vector3, middle: Vector3, colour: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.lookAt(middle, middle + way)
		p.Anchored = true
		p.CanCollide = true
		p.CanTouch = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = colour
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = plot
	end
	local postHigh = s.Foot + s.High / 2
	piece(
		"PlotPost",
		Vector3.new(s.Post, postHigh, s.Post),
		at + Vector3.new(0, postHigh / 2, 0) - way * (s.Thick / 2 + s.Post / 2),
		BOARD_POST
	)
	piece("PlotBoard", Vector3.new(s.Wide, s.High, s.Thick), at + Vector3.new(0, s.Foot + s.High / 2, 0), BOARD_EDGE)
end

----------------------------------------------------------------------------------------------------------------------
-- The tank's height: remembering the map's tank and raising it for each stage

-- The tank's height (task b1): a stage makes it taller. The map's tank is upright boxes: its water and corner posts
-- are stretched upward from where they stand, and what sits on top (the water's surface, the rim, the owner's sign)
-- is lifted by as much; the base, the sand and the reef stay. A sign with a SignBack stands on the tank's top and goes
-- up with it; one without (the pens' gate board, 2026-11-23) stands on its own posts and stays. Each part's own place
-- and size are kept from the start, so any height is counted from the map's, never from the last one.
local STRETCHED = { TankWater = true, Post = true }
local LIFTED =
	{ TankSurface = true, RimSide = true, RimEnd = true, SignBack = true, SignBoard = true, OwnerMark = true }
type Piece = { Part: BasePart, At: CFrame, Size: Vector3, Stretch: boolean }
local pieces: { [Model]: { Piece } } = {}
local raisedBy: { [Model]: number } = {}
local growing: { [Model]: number } = {} -- (a count: only the newest grow of a plot runs on)

local function remember(plot: Model)
	local list: { Piece } = {}
	local onTank = plot:FindFirstChild("SignBack") ~= nil
	for _, d in plot:GetChildren() do
		if d.Name == "SignBoard" and not onTank then
			continue
		end
		if d:IsA("BasePart") and (STRETCHED[d.Name] or LIFTED[d.Name]) then
			table.insert(list, { Part = d, At = d.CFrame, Size = d.Size, Stretch = STRETCHED[d.Name] == true })
		end
	end
	pieces[plot] = list
	raisedBy[plot] = 0
end

local function raise(plot: Model, extra: number)
	for _, piece in pieces[plot] or {} do
		if piece.Part.Parent then
			if piece.Stretch then
				piece.Part.Size = piece.Size + Vector3.new(0, extra, 0)
				piece.Part.CFrame = piece.At + Vector3.new(0, extra / 2, 0)
			else
				piece.Part.CFrame = piece.At + Vector3.new(0, extra, 0)
			end
		end
	end
	raisedBy[plot] = extra
	plot:SetAttribute("Raised", extra)
end

-- The tank's height for a stage, at once or grown over PlotUpgrades.Grow seconds; `after` runs when it is there
local function heighten(plot: Model, stage: number, grown: boolean, after: (() -> ())?)
	local to = Config.PlotUpgrades.Taller * stage
	local token = (growing[plot] or 0) + 1
	growing[plot] = token
	local time = Config.PlotUpgrades.Grow
	if not grown or time <= 0 then
		raise(plot, to)
		if after then
			after()
		end
		return
	end
	local from = raisedBy[plot] or 0
	task.spawn(function()
		local began = os.clock()
		while growing[plot] == token do
			local t = math.min((os.clock() - began) / time, 1)
			raise(plot, from + (to - from) * (1 - (1 - t) ^ 3)) -- (quick, then easing in)
			if t >= 1 then
				if after then
					after()
				end
				return
			end
			task.wait()
		end
	end)
end

----------------------------------------------------------------------------------------------------------------------
-- Shown fish and attributes: the tank's fish in the water, and what the player's attributes say

-- The tank's earning fish, put in the water for everyone to see: small, anchored, each with the numbers of its lap
local function shownAs(tank: Tank): string
	local keys = {}
	for _, entry in tank.Fish do
		if entry.On then
			table.insert(keys, entry.Key)
		end
	end
	return table.concat(keys, ",")
end

local function show(tank: Tank)
	local a = Config.Aquarium
	tank.ShownAs = shownAs(tank)
	if tank.Shown then
		tank.Shown:Destroy()
		tank.Shown = nil
	end
	table.clear(tank.Keys)
	local water = part(tank.Plot, "TankWater")
	local equipped = {}
	for _, entry in tank.Fish do
		if entry.On then
			table.insert(equipped, entry)
		end
	end
	if not water or #equipped == 0 then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "TankFish"
	local count = math.min(#equipped, a.Show)
	local half = water.Size / 2
	for i = 1, count do
		local entry = equipped[i]
		local kind = Config.FishById[entry.Id]
		if kind then
			local model = FishModel.build(kind)
			CollectionService:RemoveTag(model, FishModel.Tag)
			Variants.apply(model, entry.Variant)
			-- its size in the tank: its own size, a share of it, kept between two lengths so a Tiny shows and a
			-- Colossal fits
			local own = kind.Size.Z * Config.sizeScale(entry.Size, kind)
			local shown = math.clamp(own * a.ShowShare, a.ShowLeast, a.ShowMost)
			model:ScaleTo(model:GetScale() * shown / math.max(kind.Size.Z, 0.1))
			local root = model.PrimaryPart
			if root then
				for _, d in root:GetChildren() do
					-- (its movers, and its wake: a tank's fish leaves none)
					if d:IsA("Constraint") or d:IsA("Trail") then
						d:Destroy()
					end
				end
				root.Anchored = true
				-- a lap of its own: the big ones wide and slow in the middle of the water, the small ones nearer the
				-- glass, each at its own height
				local u = (i - 0.5) / count
				local rx = math.max(half.X - shown / 2 - 4, 4) * (0.45 + 0.5 * u)
				local rz = math.max(half.Z - shown / 2 - 4, 4) * (0.45 + 0.5 * u)
				local y = water.Position.Y - half.Y + 5 + (water.Size.Y - 10) * ((i * 0.618034) % 1)
				model:SetAttribute("TankCentre", Vector3.new(water.Position.X, y, water.Position.Z))
				model:SetAttribute("TankReach", Vector3.new(rx, math.min(2, half.Y / 6), rz))
				model:SetAttribute("TankPhase", (i * 2.399963) % (math.pi * 2))
				model:SetAttribute("TankPace", a.SwimPace / math.max((rx + rz) / 2, 1) * (if i % 2 == 0 then 1 else -1))
				model:SetAttribute("SizeTier", entry.Size)
				model:SetAttribute("Variant", entry.Variant)
				model:PivotTo(CFrame.new(water.Position.X + rx, y, water.Position.Z))
				CollectionService:AddTag(model, AquariumService.Tag)
				tank.Keys[model] = entry.Key
				model.Parent = folder
			else
				model:Destroy()
			end
		end
	end
	folder.Parent = tank.Plot
	tank.Shown = folder
end

local TANK_LISTED = 12 -- the tank's best fish listed for the player's own panels (the submarine's "Ride with")

local function tell(tank: Tank)
	tank.Player:SetAttribute("Coins", math.floor(tank.Coins))
	tank.Player:SetAttribute("Income", tank.Income)
	tank.Player:SetAttribute("TankFish", #tank.Fish)
	local listed = {}
	for i = 1, math.min(#tank.Fish, TANK_LISTED) do
		local f = tank.Fish[i]
		table.insert(listed, { f.Id, f.Size, f.Variant })
	end
	tank.Player:SetAttribute("Tank", HttpService:JSONEncode(listed))
	-- every fish, for the popup (Client.UI.TankPanel): key, id, size, variant, 1 if equipped
	local all = {}
	for _, f in tank.Fish do
		local row: { any } = { f.Key, f.Id, f.Size, f.Variant, if f.On then 1 else 0 }
		table.insert(all, row)
	end
	tank.Player:SetAttribute("TankList", HttpService:JSONEncode(all))
	tank.Player:SetAttribute("TankEarning", Config.earningOf(tank.Stage))
	tank.Player:SetAttribute("PlotStage", tank.Stage)
end

-- What a player carries, for the popup ("Hands": id, size, variant, key, oldest first), written only when it changed
local function tellHands(tank: Tank)
	local rows = {}
	for _, c in RideService.carried(tank.Player) do
		local row: { any } = { c.Id, c.Size, c.Variant, c.Key or 0 }
		table.insert(rows, row)
	end
	local json = HttpService:JSONEncode(rows)
	if json ~= tank.Hands then
		tank.Hands = json
		tank.Player:SetAttribute("Hands", json)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Holding over the head: building the held fish, dropping it, putting it away and holding another

-- How high above the head's middle its top is, with what is worn on it (a hat, hair: accessories joined to the head),
-- at most Hold.HatMost above the head itself. So the fish lies on the hat, not through it
local function headTop(character: Model, head: BasePart): number
	local top = head.Size.Y / 2
	for _, d in character:GetChildren() do
		local handle = if d:IsA("Accessory") then d:FindFirstChild("Handle") else nil
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		if handle and handle:IsA("BasePart") and weld and (weld.Part0 == head or weld.Part1 == head) then
			local cf, size = handle.CFrame, handle.Size
			for _, x in { -1, 1 } do
				for _, y in { -1, 1 } do
					for _, z in { -1, 1 } do
						local corner = head.CFrame:PointToObjectSpace(cf * (Vector3.new(x, y, z) * size / 2))
						-- (only what is over the head, not a scarf or a bag hanging down)
						if math.abs(corner.X) < head.Size.X * 1.5 and math.abs(corner.Z) < head.Size.Z * 1.5 then
							top = math.max(top, corner.Y)
						end
					end
				end
			end
		end
	end
	return math.min(top, head.Size.Y / 2 + Config.Hold.HatMost)
end

-- The held fish's model, built over the head of the player's body: small, its colour kept, every part welded and
-- weightless and touching nothing, so the body carries it and its owner's machine moves it for everyone
local function buildHeld(player: Player, h: Held): Model?
	local c = Config.Hold
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local kind = Config.FishById[h.Carry.Id]
	if not character or not head or not head:IsA("BasePart") or not kind or not heldFolder then
		return nil
	end
	local model = FishModel.build(kind)
	CollectionService:RemoveTag(model, FishModel.Tag)
	Variants.apply(model, h.Carry.Variant)
	local own = kind.Size.Z * Config.sizeScale(h.Carry.Size, kind)
	local shown = math.clamp(own * c.Share, c.Least, c.Most)
	model:ScaleTo(model:GetScale() * shown / math.max(kind.Size.Z, 0.1))
	local root = model.PrimaryPart
	if not root then
		model:Destroy()
		return nil
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Constraint") or d:IsA("Trail") then
			d:Destroy() -- (its movers and its wake)
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		end
	end
	-- the middle of its box over the middle of the head, its belly Above the head's top
	model:PivotTo(CFrame.new())
	local box, size = model:GetBoundingBox()
	local centre = root.CFrame:PointToObjectSpace(box.Position)
	local weld = Instance.new("Weld")
	weld.Name = "HeldWeld"
	weld.Part0 = head
	weld.Part1 = root
	weld.C0 = CFrame.new(0, headTop(character, head) + c.Above + size.Y / 2, 0) * CFrame.Angles(0, math.rad(c.Turn), 0)
	weld.C1 = CFrame.new(centre)
	weld.Parent = root
	model.Name = player.Name
	model:SetAttribute("HeldBy", player.UserId)
	model:SetAttribute("SizeTier", h.Carry.Size)
	model:SetAttribute("Variant", h.Carry.Variant)
	model.Parent = heldFolder
	return model
end

local function dropHeldModel(h: Held)
	if h.Model then
		h.Model:Destroy()
	end
	h.Model = nil
	h.Body = nil
end

local function putAway(player: Player)
	local h = held[player]
	if h then
		dropHeldModel(h)
		held[player] = nil
	end
	player:SetAttribute("HeldFish", nil)
	player:SetAttribute("HeldSize", nil)
	player:SetAttribute("HeldVariant", nil)
	player:SetAttribute("HeldIndex", nil)
end

-- Is the held fish still in the hands, and shown only on the dock, over the body the player has now
local function refreshHeld(player: Player)
	local h = held[player]
	if not h then
		return
	end
	local index = table.find(RideService.carried(player), h.Carry)
	if not index or Config.Hold.On == 0 then
		putAway(player)
		return
	end
	if player:GetAttribute("HeldIndex") ~= index then
		player:SetAttribute("HeldIndex", index)
	end
	local onDock = RideService.stateOf(player) == "Dock"
	if h.Model and (not onDock or h.Body ~= player.Character or not h.Model.Parent) then
		dropHeldModel(h)
	end
	if onDock and not h.Model then
		h.Model = buildHeld(player, h)
		h.Body = if h.Model then player.Character else nil
	end
end

-- The ride fish (Q) has a slot of its own (Hugo, 2026-11-29): it is still an entry of the hands, but never held, put
-- in, sold or fused from them, whatever an old or forged ask says (RideService.tellEquip; FuseService refuses it too)
local function isRide(player: Player, c: RideService.Carry?): boolean
	return c ~= nil and c == RideService.equippedOf(player)
end

-- Hold the index-th fish in the hands (it must still be `id`), or with index 0 put the held one away
local function hold(player: Player, index: number, id: string)
	if index == 0 then
		putAway(player)
		return
	end
	local c = RideService.carried(player)[index]
	if not c or c.Id ~= id or not Config.FishById[id] then
		Net.Ride:FireClient(player, "Denied", "Hold", "Gone")
		return
	end
	if isRide(player, c) then
		Net.Ride:FireClient(player, "Denied", "Hold", "Ride")
		return
	end
	local h = held[player]
	if h and h.Carry == c then
		return
	end
	putAway(player)
	-- (off the land fish to hold one up, task e3: the ride fish stays equipped until Q picks the held one)
	RideService.landOff(player)
	held[player] = { Carry = c, Model = nil, Body = nil }
	player:SetAttribute("HeldFish", c.Id)
	player:SetAttribute("HeldSize", c.Size)
	player:SetAttribute("HeldVariant", c.Variant)
	refreshHeld(player)
end

-- The fish a player holds (one of their hands' entries, the very table), or nil. Kept through a dive: the next
-- task's ride after the sub reads it
function AquariumService.heldOf(player: Player): RideService.Carry?
	local h = held[player]
	return if h then h.Carry else nil
end

----------------------------------------------------------------------------------------------------------------------
-- The tank's fish: adding, trimming, placing, equipping, taking out and selling

local function equippedCount(tank: Tank): number
	local n = 0
	for _, f in tank.Fish do
		if f.On then
			n += 1
		end
	end
	return n
end

-- What the tank earns: its equipped fish (the list is kept best first). Each fish's number is Config.incomeOf, worked
-- out again here so a change to how size or colour pays (the economy draft) reaches the fish already in tanks
local function count(tank: Tank)
	for _, f in tank.Fish do
		local kind = Config.FishById[f.Id]
		f.Income = if kind then Config.incomeOf(kind, f.Size, f.Variant) else 0
	end
	table.sort(tank.Fish, function(x, y)
		if x.Income ~= y.Income then
			return x.Income > y.Income
		end
		return x.Key < y.Key
	end)
	local income = 0
	local most = Config.earningOf(tank.Stage)
	local on = 0
	for _, f in tank.Fish do
		if f.On then
			on += 1
			if on > most then
				f.On = false -- (Earning was lowered: the poorest step out)
			else
				income += f.Income
			end
		end
	end
	tank.Income = income
end

-- A new fish in the tank: equipped if there is a free place, else stored
local function add(tank: Tank, id: string, size: string, variant: string): Entry?
	local kind = Config.FishById[id]
	if not kind then
		return nil
	end
	tank.Made += 1
	local entry: Entry = {
		Key = tostring(tank.Made),
		Id = id,
		Size = size,
		Variant = variant,
		Income = Config.incomeOf(kind, size, variant),
		On = Config.Aquarium.AutoEquip ~= 0 and equippedCount(tank) < Config.earningOf(tank.Stage),
	}
	table.insert(tank.Fish, entry)
	return entry
end

-- (the inventory has no limit: Aquarium.Hold 0, Hugo 2026-11-22. With a Hold above 0 the poorest stored fish past it
-- are let go; equipped ones are kept)
local function trim(tank: Tank)
	count(tank)
	local most = Config.Aquarium.Hold
	local i = #tank.Fish
	while most > 0 and #tank.Fish > most and i >= 1 do
		if not tank.Fish[i].On then
			table.remove(tank.Fish, i)
		end
		i -= 1
	end
end

-- Everything that follows a change to the tank: the numbers, the attributes, the fish in the water and the sign
-- (a fish that only goes into the store, or out of it, leaves the water as it is)
local function changed(tank: Tank)
	count(tank)
	tell(tank)
	if tank.ShownAs ~= shownAs(tank) then
		show(tank)
	end
	sign(tank.Plot, tank)
end

-- One fish from the player's hands goes into their tank: the index-th they carry (oldest first), which must still be
-- the kind their machine saw there (`id`), so a list that changed under the click puts nothing in
-- (nothing is told yet: placed tells it, once for however many)
local function putIn(tank: Tank, index: number, id: string, quiet: boolean?): RideService.Carry?
	local carried = RideService.carried(tank.Player)
	local c = carried[index]
	if not c or c.Id ~= id or not Config.FishById[id] or isRide(tank.Player, c) then
		return nil -- (the ride fish stays in its slot: PUT ALL IN passes it by)
	end
	local taken = RideService.takeCarried(tank.Player, index, quiet)
	if not taken then
		return nil
	end
	add(tank, taken.Id, taken.Size, taken.Variant)
	trim(tank)
	return taken
end

-- How many more coins a second Equip Best would bring now (the fish are the best earner first once counted)
local function couldEarn(tank: Tank): number
	local best = 0
	for i = 1, math.min(#tank.Fish, Config.earningOf(tank.Stage)) do
		best += tank.Fish[i].Income
	end
	return math.max(best - tank.Income, 0)
end

-- and the telling: Ride "Deposited", how many, the coins a second they brought, the tank's now, the kind (one fish;
-- of many, the best), and what Equip Best would bring on top (a stored fish that earns more than an equipped one)
local function placed(tank: Tank, n: number, before: number, id: string)
	changed(tank)
	tellHands(tank)
	refreshHeld(tank.Player) -- (put away at once if it was the held one)
	Net.Ride:FireClient(tank.Player, "Deposited", n, tank.Income - before, tank.Income, id, couldEarn(tank))
end

local function place(tank: Tank, index: number, id: string): boolean
	local before = tank.Income
	local taken = putIn(tank, index, id)
	if not taken then
		return false
	end
	placed(tank, 1, before, taken.Id)
	return true
end

-- Everything carried, at once: one telling, one look at the water. Returns how many went in
local function placeAll(tank: Tank): number
	local before, n = tank.Income, 0
	local best: RideService.Carry? = nil
	-- (the newest first, so each index still names the fish it did)
	for i = #RideService.carried(tank.Player), 1, -1 do
		local c = RideService.carried(tank.Player)[i]
		local taken = if c then putIn(tank, i, c.Id, true) else nil
		if taken then
			n += 1
			if not best or Config.finer(taken, best) then
				best = taken
			end
		end
	end
	if best then
		RideService.tellCarried(tank.Player)
		placed(tank, n, before, best.Id)
	end
	return n
end

-- The popup's asks (Action "Tank"). Each returns nil when done, or why not
local function equipBest(tank: Tank): string?
	count(tank)
	local most = Config.earningOf(tank.Stage)
	for i, f in tank.Fish do
		f.On = i <= most
	end
	changed(tank)
	return nil
end

local function find(tank: Tank, key: string): Entry?
	for _, f in tank.Fish do
		if f.Key == key then
			return f
		end
	end
	return nil
end

local function equip(tank: Tank, key: string, on: boolean): string?
	local entry = find(tank, key)
	if not entry then
		return "Gone"
	end
	if on and not entry.On and equippedCount(tank) >= Config.earningOf(tank.Stage) then
		return "Full"
	end
	entry.On = on
	changed(tank)
	return nil
end

-- A fish out of the tank and back into the hands (task b1), equipped or stored: refused while the hands are full
local function takeOut(tank: Tank, key: string): string?
	local entry = find(tank, key)
	local index = if entry then table.find(tank.Fish, entry) else nil
	if not entry or not index then
		return "Gone"
	end
	if
		#RideService.carried(tank.Player) >= Config.Tame.Carry
		or not RideService.giveCarried(tank.Player, { Id = entry.Id, Size = entry.Size, Variant = entry.Variant })
	then
		return "Hands"
	end
	table.remove(tank.Fish, index)
	changed(tank)
	tellHands(tank)
	return nil
end

-- A fish sold (task b1): out of the tank, or out of the hands (the index-th carried, which must still be `id`), for
-- Config.sellOf coins. Returns why not, or nil and tells the player what it paid
local function sell(tank: Tank, where: string, a: any, b: any): string?
	local id: string, size: string, variant: string
	if where == "Tank" and type(a) == "string" then
		local entry = find(tank, a)
		local index = if entry then table.find(tank.Fish, entry) else nil
		if not entry or not index then
			return "Gone"
		end
		if entry.On then
			return "Equipped" -- (an equipped fish is not for sale: unequip it first; task b2)
		end
		table.remove(tank.Fish, index)
		id, size, variant = entry.Id, entry.Size, entry.Variant
	elseif where == "Hand" and type(a) == "number" and type(b) == "string" then
		local c = RideService.carried(tank.Player)[a]
		if not c or c.Id ~= b then
			return "Gone"
		end
		if isRide(tank.Player, c) then
			return "Ride" -- (the ride fish is not for sale: unequip it first)
		end
		local taken = RideService.takeCarried(tank.Player, a)
		if not taken then
			return "Gone"
		end
		id, size, variant = taken.Id, taken.Size, taken.Variant
	else
		return "Gone"
	end
	local kind = Config.FishById[id]
	local coins = if kind then Config.sellOf(kind, size, variant) else 0
	tank.Coins += coins
	Analytics.source(tank.Player, "Coins", coins, tank.Coins, "Gameplay", "Sell")
	Analytics.first(tank.Player, "Sold", id)
	changed(tank)
	tellHands(tank)
	refreshHeld(tank.Player) -- (put away at once if it was the held one)
	Net.Ride:FireClient(tank.Player, "Sold", id, coins)
	if AquariumService.Sold then
		task.defer(AquariumService.Sold, tank.Player, id)
	end
	return nil
end

----------------------------------------------------------------------------------------------------------------------
-- Fusing: three fish of the tank and the hands made one

-- A part of the telling that went wrong says so and stops there: what was fused is fused
local function say(what: string, tellIt: () -> ())
	local ok, problem = pcall(function(): any
		tellIt()
		return nil
	end)
	if not ok then
		warn(`[AquariumService] fused, but {what} failed: {problem}`)
	end
end

-- Three of a player's fish fused (FuseService, which has checked the player, the place and the shape of the ask; the
-- rules are Shared/Fuse's, docs/design/fusing.md). Each pick names one fish, whatever its place now: "T" and its Key in
-- the tank, "H" and its Key in the hands. First everything is looked up and checked with nothing changed; then, in one
-- piece with nothing in it that waits or can fail, the two are taken out, the one that stays is made a size bigger
-- where it is, and the price is taken; only then is anyone told, and a telling that breaks undoes nothing.
-- Returns what it gave, or nil and why not: "Gone" (not theirs now, or the same one twice), "Equipped" (it earns in the
-- tank), "Ride" (the ride fish), "Coins", "Off" (no such price) or Fuse.outcome's own ("Three", "Kind", "Size", "Top")
export type Fused = {
	Pick: string, -- the one that stayed, as picked
	Id: string,
	Variant: string,
	From: string,
	To: string,
	Used: { Fuse.Fish },
}
function AquariumService.fuse(player: Player, picks: { string }): (Fused?, string?)
	local tank = tanks[player]
	local carried = RideService.carried(player)
	local list: { Fuse.Fish } = {}
	local entries: { [number]: Entry } = {}
	local carries: { [number]: RideService.Carry } = {}
	local seen: { [any]: boolean } = {}
	for i, pick in picks do
		local from, key = string.sub(pick, 1, 1), string.sub(pick, 2)
		local fish: Fuse.Fish? = nil
		if from == "T" and tank then
			local entry = find(tank, key)
			if entry and entry.On and Config.Fuse.Earning == 0 then
				return nil, "Equipped"
			elseif entry then
				entries[i] = entry
				fish = entry
			end
		elseif from == "H" then
			for _, carry in carried do
				if tostring(carry.Key) == key then
					if carry == RideService.equippedOf(player) then
						return nil, "Ride"
					end
					carries[i] = carry
					fish = carry
					break
				end
			end
		end
		if not fish or seen[fish] then
			return nil, "Gone"
		end
		seen[fish] = true
		table.insert(list, { Id = fish.Id, Size = fish.Size, Variant = fish.Variant })
	end
	local outcome, why = Fuse.outcome(list)
	if not outcome then
		return nil, why
	end
	local price = Config.Fuse.Price
	if type(price) ~= "number" or price ~= price or price < 0 then
		return nil, "Off"
	end
	if price > 0 and (not tank or tank.Coins < price) then
		return nil, "Coins"
	end
	local usedCarries: { RideService.Carry } = {}
	local usedEntries: { [Entry]: boolean } = {}
	local used: { Fuse.Fish } = {}
	for _, i in outcome.Used do
		table.insert(used, list[i])
		if carries[i] then
			table.insert(usedCarries, carries[i])
		else
			usedEntries[entries[i]] = true
		end
	end
	local keptEntry, keptCarry = entries[outcome.Keep], carries[outcome.Keep] :: RideService.Carry?
	-- the hands' part, all or nothing, then the tank's, which cannot fail
	if not RideService.fuseCarried(player, usedCarries, keptCarry, outcome.To) then
		return nil, "Gone"
	end
	if tank then
		for i = #tank.Fish, 1, -1 do
			if usedEntries[tank.Fish[i]] then
				table.remove(tank.Fish, i)
			end
		end
		if keptEntry then
			keptEntry.Size = outcome.To
			if keptEntry.On then
				tank.ShownAs = nil -- (it swims there: laid out again, bigger)
			end
		end
		tank.Coins -= price
		Analytics.sink(player, "Coins", price, tank.Coins, "Shop", "Fuse")
	end
	-- (done: the rest is telling)
	local h = held[player]
	if h and h.Carry == keptCarry then
		dropHeldModel(h) -- (held over the head: built again, bigger)
		player:SetAttribute("HeldSize", outcome.To)
	end
	say("telling the hands", function()
		RideService.tellCarried(player)
	end)
	if tank then
		say("counting the tank", function()
			count(tank)
			tell(tank)
			tellHands(tank)
		end)
		say("showing the tank", function()
			changed(tank)
		end)
	end
	say("the held fish", function()
		refreshHeld(player)
	end)
	local fused: Fused = {
		Pick = picks[outcome.Keep],
		Id = list[outcome.Keep].Id,
		Variant = list[outcome.Keep].Variant,
		From = outcome.From,
		To = outcome.To,
		Used = used,
	}
	return fused, nil
end

----------------------------------------------------------------------------------------------------------------------
-- Upgrades and plots: buying the next stage, a player taking a plot, and leaving it

local stageUp: (tank: Tank) -> ()

-- The next stage of the plot, bought at its sign (task b1). Returns why not, or nil when bought
local function upgrade(tank: Tank): string?
	local p = Config.PlotUpgrades
	local player = tank.Player
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return "Dead"
	end
	if player:GetAttribute("TankRide") ~= nil then
		return "Busy" -- (riding a fish in the tank that would grow round them: get off first)
	end
	local board = part(tank.Plot, "PlotBoard")
	local gap = if board then ((board.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude else math.huge
	if RideService.stateOf(player) ~= "Dock" or gap > p.SignNear then
		return "Near"
	end
	if tank.Stage >= #p.Stages then
		return "Top"
	end
	-- (a Robux upgrade's prompt is open: its receipt is this stage, so cash can't buy it first; paid-upgrade)
	if PackService.upgradeHeld(player, "Plot") then
		return "Buying"
	end
	local price = p.Stages[tank.Stage + 1].Price
	if p.Free ~= 1 then
		if price ~= price or price < 0 or tank.Coins < price then
			return "Coins"
		end
		tank.Coins -= price
		Analytics.sink(player, "Coins", price, tank.Coins, "Shop", `Plot{tank.Stage + 1}`)
	end
	stageUp(tank)
	return nil
end

-- The next stage given (bought with cash: upgrade above, or with Robux: AquariumService.paidStage). Doesn't yield
stageUp = function(tank: Tank)
	local player = tank.Player
	tank.Stage += 1
	-- the new places are taken by the best of the store at once (2026-11-24: a stage bought for a million changed
	-- nothing until Equip Best was found), where a fish put in takes a free place by itself
	count(tank)
	local before = tank.Income
	if Config.Aquarium.AutoEquip ~= 0 then
		local free = Config.earningOf(tank.Stage) - equippedCount(tank)
		for _, f in tank.Fish do
			if free <= 0 then
				break
			elseif not f.On then
				f.On = true
				free -= 1
			end
		end
		count(tank)
	end
	-- (the numbers and the sign at once; the fish are laid out again in the taller water when it has grown)
	tell(tank)
	sign(tank.Plot, tank)
	heighten(tank.Plot, tank.Stage, true, function()
		if tanks[player] == tank then
			show(tank)
		end
	end)
	Net.Ride:FireClient(player, "PlotUp", tank.Stage, tank.Income - before)
end

-- A Robux upgrade's receipt (PurchaseService, paid-upgrade 2026-11-29): the plot one stage up from where it is, as a
-- bought stage is, wherever the player is (a tank ride under them ends if the fish are laid out again); no coins
-- taken. The new stage, or nil for a player with no tank or a plot at the top (nothing changed). Doesn't yield.
function AquariumService.paidStage(player: Player): number?
	local tank = tanks[player]
	if not tank or tank.Stage >= #Config.PlotUpgrades.Stages then
		return nil
	end
	stageUp(tank)
	return tank.Stage
end

-- The plot's stage, 0 to #PlotUpgrades.Stages; nil for a player with no tank
function AquariumService.stageOf(player: Player): number?
	local tank = tanks[player]
	return if tank then tank.Stage else nil
end

local function join(player: Player)
	if tanks[player] then
		return
	end
	for _, plot in plots do
		if not owners[plot] then
			local tank: Tank = {
				Player = player,
				Plot = plot,
				Fish = {},
				Coins = 0,
				Income = 0,
				Stage = 0,
				Made = 0,
				Hands = "",
				Shown = nil,
				Keys = {},
			}
			owners[plot] = player
			tanks[player] = tank
			plot:SetAttribute("Owner", player.UserId)
			player:SetAttribute("Plot", plot.Name)
			tell(tank)
			sign(plot, tank)
			ownerTag(plot, player)
			return
		end
	end
	Net.Ride:FireClient(player, "NoPlot") -- (every tank is someone's: the next one left free is theirs)
end

local function leave(player: Player)
	local tank = tanks[player]
	if not tank then
		return
	end
	tanks[player] = nil
	owners[tank.Plot] = nil
	if tank.Shown then
		tank.Shown:Destroy()
	end
	tank.Plot:SetAttribute("Owner", nil)
	heighten(tank.Plot, 0, false) -- (the next owner starts with the map's tank)
	sign(tank.Plot, nil)
	ownerTag(tank.Plot, nil)
	-- someone who came when every tank was taken has this one
	for _, other in Players:GetPlayers() do
		if other ~= player and not tanks[other] then
			join(other)
			break
		end
	end
end

----------------------------------------------------------------------------------------------------------------------
-- Where a player stands: on a plot, in front of its tank, and the way home

-- Whether a place is on a plot (over its pad, near the ground)
local function onPlot(plot: Model, at: Vector3): boolean
	local pad = part(plot, "Pad")
	if not pad then
		return false
	end
	local offset = pad.CFrame:PointToObjectSpace(at)
	return math.abs(offset.X) <= pad.Size.X / 2
		and math.abs(offset.Z) <= pad.Size.Z / 2
		and offset.Y > -4
		and offset.Y < 30
end

-- The floor in front of a plot's tank, facing the tank (Hugo, 2026-11-20, task k1: the green collect pad is gone, so
-- this is where a player wakes with a catch, where the tank's E prompt sits and where a tank ride lets them off). The
-- plot's Pad (unseen, the area that counts as the plot) reaches further forward than the tank, so the way from the
-- water's middle to the Pad's is the plot's front.
local FRONT_AHEAD = 8 -- studs in front of the water's front face
local function frontOf(plot: Model): (CFrame?, Vector3?)
	local water = part(plot, "TankWater")
	local pad = part(plot, "Pad")
	if not water then
		return nil, nil
	end
	local way = if pad then (pad.Position - water.Position) * Vector3.new(1, 0, 1) else Vector3.zero
	if way.Magnitude < 1 then
		way = water.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
	way = way.Unit
	-- (how far the water's front face is from its middle, that way)
	local half = water.Size / 2
	local face = math.abs(way:Dot(water.CFrame.RightVector)) * half.X
		+ math.abs(way:Dot(water.CFrame.LookVector)) * half.Z
	local floor = if pad then pad.Position.Y + pad.Size.Y / 2 else water.Position.Y - half.Y
	local at = Vector3.new(water.Position.X, floor, water.Position.Z) + way * (face + FRONT_AHEAD)
	local toward = Vector3.new(water.Position.X, floor, water.Position.Z)
	return CFrame.lookAt(at, toward), way
end

-- Whether a player stands at their tank, near enough to put a fish in (on its plot, or near its water: the prompt on
-- the tank's front and the popup, and some slack for lag)
local function atTank(tank: Tank): boolean
	local character = tank.Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	if onPlot(tank.Plot, root.Position) then
		return true
	end
	local water = part(tank.Plot, "TankWater")
	if not water then
		return false
	end
	local offset = water.CFrame:PointToObjectSpace(root.Position)
	local half = water.Size / 2
	local dx = math.max(math.abs(offset.X) - half.X, 0)
	local dz = math.max(math.abs(offset.Z) - half.Z, 0)
	return math.sqrt(dx * dx + dz * dz) <= PANEL_REACH + PANEL_SLACK and math.abs(offset.Y) < half.Y + 40
end

-- Where a player comes home to: in front of their own tank, facing it, when they carry fish
local function home(player: Player): CFrame?
	local tank = tanks[player]
	if not tank or Config.Aquarium.HomeAtTank == 0 or RideService.handsCount(player) == 0 then
		return nil
	end
	local spot = frontOf(tank.Plot)
	return if spot then spot + Vector3.new(0, 1, 0) else nil
end

----------------------------------------------------------------------------------------------------------------------
-- For other services: the plot, the shown fish, coins, spending and giving

-- For the tank ride (TankRideService): the player's plot, its fish in the water now, whether they stand at it, the
-- floor in front of it, the fish put back in their laps, and the held fish put away
function AquariumService.plotOf(player: Player): Model?
	local tank = tanks[player]
	return if tank then tank.Plot else nil
end

function AquariumService.shownOf(player: Player): Folder?
	local tank = tanks[player]
	return if tank then tank.Shown else nil
end

function AquariumService.atTank(player: Player): boolean
	local tank = tanks[player]
	return tank ~= nil and atTank(tank)
end

AquariumService.frontOf = frontOf

function AquariumService.reshow(player: Player)
	local tank = tanks[player]
	if tank then
		show(tank)
	end
end

AquariumService.putAway = function(player: Player)
	putAway(player)
end

-- Riding a fish out of the tank (Config.TankRide.Out; TankRideService): the entry Key of one of the player's shown
-- fish (kept here when the fish were shown, never read from the model or the client), or nil
function AquariumService.keyOfShown(player: Player, model: Model): string?
	local tank = tanks[player]
	return if tank then tank.Keys[model] else nil
end

-- why that entry could not be taken out into the hands now (the very rules takeOut keeps: "Gone", "Hands"), or nil.
-- Changes nothing
function AquariumService.outRefusal(player: Player, key: string): string?
	local tank = tanks[player]
	if not tank or not find(tank, key) then
		return "Gone"
	end
	if #RideService.carried(player) >= Config.Tame.Carry then
		return "Hands"
	end
	return nil
end

-- and take it out, by takeOut itself (equipped or stored, the income, the attributes, the fish in the water and the
-- sign as after any change): the new entry of the hands, or nil with nothing changed
function AquariumService.takeOutKey(player: Player, key: string): RideService.Carry?
	local tank = tanks[player]
	if not tank or takeOut(tank, key) ~= nil then
		return nil
	end
	local carried = RideService.carried(player)
	return carried[#carried]
end

-- Config was tuned live (the sandbox panel): every tank's fish are counted again, so a stocked tank pays by the new
-- numbers from its next payout, not only after its next change (grade issue 3). The fish in the water are only rebuilt
-- when which ones earn changed
function AquariumService.retune()
	for _, tank in tanks do
		local before = tank.Income
		local earning: { [Entry]: boolean } = {}
		for _, f in tank.Fish do
			earning[f] = f.On
		end
		count(tank)
		local moved = false
		for _, f in tank.Fish do
			if earning[f] ~= f.On then
				moved = true
				break
			end
		end
		tell(tank)
		if moved then
			show(tank)
		end
		if moved or tank.Income ~= before then
			sign(tank.Plot, tank)
		end
	end
end

-- Studio and other services: what a player's tank holds (nil with no tank)
function AquariumService.tankOf(player: Player): { Entry }?
	local tank = tanks[player]
	return if tank then tank.Fish else nil
end

-- What a player has to spend (0 with no tank), and spending it: false, and nothing taken, when they haven't enough
function AquariumService.coinsOf(player: Player): number
	local tank = tanks[player]
	return if tank then tank.Coins else 0
end

function AquariumService.spend(player: Player, amount: number): boolean
	local tank = tanks[player]
	if not tank or amount ~= amount or amount < 0 or tank.Coins < amount then
		return false
	end
	tank.Coins -= amount
	tell(tank)
	return true
end

-- Coins and fish given straight to a tank: for the owner's admin panel (AdminService, which works in a live game too),
-- Studio's tests (SubService's test "give") and a bought pack (PurchaseService, the UI chat's Robux purchases).
-- Returns true when given; false, and nothing given, for a player with no plot or coins that are not a number
-- (NaN, endless). Doesn't yield.
function AquariumService.give(player: Player, coins: number, fish: { { string } }?): boolean
	local tank = tanks[player]
	if not tank or type(coins) ~= "number" or coins ~= coins or math.abs(coins) == math.huge then
		return false
	end
	tank.Coins += coins
	local list: { { string } } = fish or {}
	if #list == 0 then
		-- coins only (a bought pack, the admin panel's coins): the fish are as they were, so the shown fish are not
		-- rebuilt, which would end a tank ride under the buyer
		tell(tank)
		return true
	end
	for _, f in list do
		add(tank, f[1], f[2] or "Normal", f[3] or "")
	end
	trim(tank)
	changed(tank)
	return true
end

-- (a number that can be stored: not NaN, not endless)
local function finite(n: number): boolean
	return n == n and math.abs(n) ~= math.huge
end

-- For saving (src/server/Lib/SaveParts.luau, the UI chat's saving, part "Tank"): what the tank holds now, as a FRESH
-- outer table of plain values, { Coins, Stage, Fish = { { Id, Size, Variant, On } } } (no keys: a restore makes its
-- own). The Fish list is the SAME table as last time while the tank's fish have not changed, and a new one when they
-- have: the caller must never change it or its rows.
-- nil while the player has no tank (not joined yet, gone, or no plot), never a default, so a save is never written over
-- by an empty tank; nil too if the coins are not a number (the last good save is kept). Doesn't yield.
function AquariumService.dump(player: Player): { [string]: any }?
	local tank = tanks[player]
	if not tank or not finite(tank.Coins) then
		return nil
	end
	-- the Fish list is made again only when the tank's fish differ from the last one handed out (compared row by row
	-- here, so it can never be stale whatever changed them); the save calls this for every player twice a second
	local fish = tank.Dumped
	local same = fish ~= nil and #fish == #tank.Fish
	if fish and same then
		for i, f in tank.Fish do
			local row = fish[i]
			if row.Id ~= f.Id or row.Size ~= f.Size or row.Variant ~= f.Variant or row.On ~= f.On then
				same = false
				break
			end
		end
	end
	if not fish or not same then
		local made: { DumpedFish } = {}
		for _, f in tank.Fish do
			table.insert(made, { Id = f.Id, Size = f.Size, Variant = f.Variant, On = f.On })
		end
		tank.Dumped = made
		fish = made
	end
	return { Coins = math.max(tank.Coins, 0), Stage = tank.Stage, Fish = fish }
end

-- For saving (SaveParts, part "Tank"): a dump given back when the profile comes in, which may be seconds after the plot
-- was handed out, a payout or a catch. It ADDS: the saved coins and fish on top of what the tank has now, and the
-- higher of the two stages. All of it or nothing: the whole table is checked first (types, coins finite, every fish a
-- known kind, size and colour, a list and not a map), and false leaves the tank exactly as it was. No fish is let go:
-- one equipped in the save is equipped again while there is room (Config.earningOf), the poorest past that stored, as
-- count() does; and if Aquarium.Hold is above 0 and they would not all fit, nothing is given back (false, so the save
-- is kept as it was). Then the tank's numbers, attributes, fish in the water and sign, as after a change. Doesn't yield.
local RESTORE_MOST = 100000 -- fish in one saved tank past which the table is taken as broken
function AquariumService.restore(player: Player, data: any): boolean
	local tank = tanks[player]
	local function refuse(why: string): boolean
		warn(`[AquariumService] the saved tank of {player.Name} was not given back: {why}`)
		return false
	end
	if not tank then
		return false
	end
	if type(data) ~= "table" then
		return refuse("not a table")
	end
	local coins, stage, list = data.Coins, data.Stage, data.Fish
	if type(coins) ~= "number" or not finite(coins) or type(stage) ~= "number" or not finite(stage) then
		return refuse("coins or stage not a number")
	end
	if type(list) ~= "table" then
		return refuse("no fish list")
	end
	local n = 0
	for _ in list do
		n += 1
	end
	if n ~= #list or n > RESTORE_MOST then
		return refuse("the fish are not a list")
	end
	for i = 1, n do
		local f = list[i]
		if
			type(f) ~= "table"
			or type(f.Id) ~= "string"
			or not Config.FishById[f.Id]
			or type(f.Size) ~= "string"
			or Config.SizeScale[f.Size] == nil
			or type(f.Variant) ~= "string"
			or Config.VariantOxygen[f.Variant] == nil
			or type(f.On) ~= "boolean"
		then
			return refuse(`fish {i} is not one the tank knows ({tostring(type(f) == "table" and f.Id)})`)
		end
	end
	local room = Config.Aquarium.Hold
	if room > 0 and #tank.Fish + n > room then
		return refuse(`{#tank.Fish} + {n} fish would not fit (Aquarium.Hold {room})`)
	end
	local total = tank.Coins + math.max(coins, 0)
	if not finite(total) then
		return refuse("the coins would be endless")
	end
	-- (checked: from here on nothing can fail)
	tank.Coins = total
	for i = 1, n do
		local f = list[i]
		local entry = add(tank, f.Id, f.Size, f.Variant)
		if entry then
			entry.On = f.On
		end
	end
	local to = math.clamp(math.floor(stage), 0, #Config.PlotUpgrades.Stages)
	if to > tank.Stage then
		tank.Stage = to
		if Config.PlotUpgrades.On ~= 0 then
			heighten(tank.Plot, to, false) -- (before the fish are shown: their laps are laid out in the water's size)
		end
	end
	changed(tank)
	return true
end

----------------------------------------------------------------------------------------------------------------------
-- The holding remote: the Hold ask, which works with or without a tank

-- Holding works with or without a tank (the hands are RideService's)
local function startHolding()
	local folder = Instance.new("Folder")
	folder.Name = "HeldFish"
	folder.Parent = workspace
	heldFolder = folder
	-- Q equips the held fish (RideService, task e3)
	RideService.HeldOf = AquariumService.heldOf
	RideService.PutAway = putAway
	local lastHold: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, index: any, id: any)
		if action ~= "Hold" or type(index) ~= "number" or index ~= index or index % 1 ~= 0 then
			return
		end
		local now = os.clock()
		if Config.Hold.On == 0 or now - (lastHold[player] or 0) < 0.15 then
			return
		end
		lastHold[player] = now
		if index ~= 0 and (type(id) ~= "string" or RideService.stateOf(player) ~= "Dock") then
			Net.Ride:FireClient(player, "Denied", "Hold", "Far")
			return
		end
		-- (seated on the seahorse trainer or riding a fish in the tank: those own the body's pose, so no fish goes up
		-- over the head; get off first: grade issue 6)
		if index ~= 0 and (player:GetAttribute("TrainerRide") ~= nil or player:GetAttribute("TankRide") ~= nil) then
			Net.Ride:FireClient(player, "Denied", "Hold", "Seated")
			return
		end
		hold(player, index, if type(id) == "string" then id else "")
	end)
	local function watch(player: Player)
		-- a new body (a respawn, a reset) puts it away
		player.CharacterAdded:Connect(function()
			putAway(player)
		end)
		player.CharacterRemoving:Connect(function()
			putAway(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		putAway(player)
		lastHold[player] = nil
	end)
	-- (looked at a few times a second, as the hands are: anything that took the fish out of them puts it away)
	task.spawn(function()
		while true do
			task.wait(EVERY / 2)
			for player in held do
				refreshHeld(player)
			end
		end
	end)
end

----------------------------------------------------------------------------------------------------------------------
-- Init and Start: the plots, the hooks into RideService, the tank asks, and the coin payout loop

function AquariumService.Init()
	if Config.Aquarium.On == 0 then
		return
	end
	local blockout = workspace:FindFirstChild("ClaudeBlockout")
	local dock = blockout and blockout:FindFirstChild("Dock")
	local folder = dock and dock:FindFirstChild("Plots")
	if folder then
		for _, plot in folder:GetChildren() do
			if plot:IsA("Model") and part(plot, "TankWater") and part(plot, "Pad") then
				plot:SetAttribute("PanelReach", PANEL_REACH)
				table.insert(plots, plot)
			end
		end
	end
	if #plots == 0 then
		print("[AquariumService] the map has no plots (Dock.Plots.PlotN with a TankWater and a Pad): no aquariums")
		return
	end
	-- the nearest to the dock's spawn first, so the first players are the shortest walk from the gate
	local spawn = dock and dock:FindFirstChild("DockSpawn")
	local from = if spawn and spawn:IsA("BasePart") then spawn.Position else Vector3.zero
	table.sort(plots, function(x, y)
		local dx, dy = (x:GetPivot().Position - from).Magnitude, (y:GetPivot().Position - from).Magnitude
		return if dx ~= dy then dx < dy else x.Name < y.Name
	end)
	for _, plot in plots do
		sign(plot, nil)
		ownerTag(plot, nil) -- (before remember: its mark goes up with the water's top)
		remember(plot)
		local _, way = frontOf(plot)
		if way then
			plotSign(plot, way)
		end
	end
	RideService.Keeps = function(player: Player): boolean
		return tanks[player] ~= nil
	end
	RideService.Home = home
end

function AquariumService.Start()
	startHolding()
	if #plots == 0 then
		return
	end
	-- the player puts a fish they carry into their tank (Action "Place", index, id: AquariumController's click control). Only
	-- on the dock, at their own tank, a few a second at most
	local lastPlace: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, index: any, id: any)
		if action ~= "Place" or type(index) ~= "number" or type(id) ~= "string" then
			return
		end
		local tank = tanks[player]
		local now = os.clock()
		if not tank or now - (lastPlace[player] or 0) < 0.15 then
			return
		end
		lastPlace[player] = now
		if RideService.stateOf(player) ~= "Dock" or not atTank(tank) then
			Net.Ride:FireClient(player, "Denied", "Place", "Far")
			return
		end
		if isRide(player, RideService.carried(player)[index]) then
			Net.Ride:FireClient(player, "Denied", "Place", "Ride")
		elseif not place(tank, index, id) then
			Net.Ride:FireClient(player, "Denied", "Place", "Gone") -- (it stays in their hands: task e2)
		end
	end)
	-- the popup's asks (Action "Tank", verb, a, b: Client.UI.TankPanel). Only on the dock, near one's own tank, ten a
	-- second at most
	local lastAsk: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, verb: any, a: any, b: any)
		if action ~= "Tank" or type(verb) ~= "string" then
			return
		end
		local tank = tanks[player]
		local now = os.clock()
		if not tank or now - (lastAsk[player] or 0) < 0.1 then
			return
		end
		lastAsk[player] = now
		if RideService.stateOf(player) ~= "Dock" or not atTank(tank) then
			Net.Ride:FireClient(player, "TankDenied", "Far")
			return
		end
		local why: string? = nil
		if verb == "Best" then
			why = equipBest(tank)
		elseif (verb == "Equip" or verb == "Unequip") and type(a) == "string" then
			why = equip(tank, a, verb == "Equip")
		elseif verb == "PutIn" and type(a) == "number" and type(b) == "string" then
			if isRide(player, RideService.carried(player)[a]) then
				why = "Ride"
			elseif not place(tank, a, b) then
				why = "Gone"
			end
		elseif verb == "TakeOut" and type(a) == "string" then
			why = takeOut(tank, a)
		elseif verb == "PutAll" then
			placeAll(tank)
		end
		if why then
			Net.Ride:FireClient(player, "TankDenied", why)
		end
	end)
	-- the deposit card's PUT IN TANK (Action "Deposit": Client.UI.DepositCard): every fish in the hands in, as PUT ALL
	-- IN, on the dock; anywhere on it with Config.Deposit.Anywhere, else only near one's own tank. Twice a second at
	-- most. Answered with Ride "Deposited" (placed), or "TankDenied", "Far" | "Gone" (nothing to put in)
	local lastDeposit: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any)
		if action ~= "Deposit" then
			return
		end
		local tank = tanks[player]
		local now = os.clock()
		if not tank or now - (lastDeposit[player] or 0) < 0.5 then
			return
		end
		lastDeposit[player] = now
		if RideService.stateOf(player) ~= "Dock" or (Config.Deposit.Anywhere == 0 and not atTank(tank)) then
			Net.Ride:FireClient(player, "TankDenied", "Far")
		elseif placeAll(tank) == 0 then
			Net.Ride:FireClient(player, "TankDenied", "Gone")
		end
	end)
	-- selling (Action "Sell", "Tank", key | "Hand", index, id): anywhere on the dock, ten a second at most
	local lastSell: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, where: any, a: any, b: any)
		if action ~= "Sell" or type(where) ~= "string" then
			return
		end
		local tank = tanks[player]
		local now = os.clock()
		if not tank or now - (lastSell[player] or 0) < 0.1 then
			return
		end
		lastSell[player] = now
		local why = if RideService.stateOf(player) ~= "Dock" then "Far" else sell(tank, where, a, b)
		if why then
			Net.Ride:FireClient(player, "TankDenied", why)
		end
	end)
	-- the plot's next stage (Action "Plot", "Up": the cash block of the plot's sign, Client.UI.UpgradeSign); one ask in
	-- PlotUpgrades.UpAgain, so a double click buys one stage
	local lastUp: { [Player]: number } = {}
	Net.Action.OnServerEvent:Connect(function(player: Player, action: any, verb: any)
		if action ~= "Plot" or verb ~= "Up" or Config.PlotUpgrades.On == 0 then
			return
		end
		local tank = tanks[player]
		local now = os.clock()
		if not tank or now - (lastUp[player] or -math.huge) < Config.PlotUpgrades.UpAgain then
			return
		end
		lastUp[player] = now
		local why = upgrade(tank)
		if why then
			Net.Ride:FireClient(player, "PlotNo", why)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPlace[player] = nil
		lastAsk[player] = nil
		lastSell[player] = nil
		lastUp[player] = nil
	end)
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(leave)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	local paidAt = os.clock()
	while true do
		task.wait(EVERY)
		local now = os.clock()
		local pay = now - paidAt >= Config.Aquarium.Every
		for player, tank in tanks do
			if pay and tank.Income > 0 then
				local earned = tank.Income * (now - paidAt) * PackService.cashMult()
				tank.Coins += earned
				Analytics.trickle(player, "Coins", earned, tank.Coins, "Gameplay", "TankIncome")
				player:SetAttribute("Coins", math.floor(tank.Coins))
			end
			tellHands(tank)
		end
		if pay then
			paidAt = now
		end
	end
end

return AquariumService
