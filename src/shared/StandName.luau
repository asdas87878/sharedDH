--!strict
-- The market stands' floating name, style C (the user, 2026-11-16: "for stations, C"; docs/design/ui.md): bare
-- words, no board. The name in Gotham Black, white under a gradient of the stand's colour (lighter at the top), with a
-- thick dark edge, and one small Fredoka One line under it. Sized in studs, so it keeps its size in the world, and
-- seen from 420 studs. The stands' own are made by the map's loader (tools/map/hub_luau.py, `r.bill.sub`) with these
-- very numbers: change one, change both.
-- Used for what is not a stand but should read like one: the seahorse trainer's TRAIN (TrainService) and the name over
-- each owned tank (AquariumService).
local StandName = {}

StandName.Ink = Color3.fromRGB(16, 36, 63)
StandName.Wide = 30 -- studs
StandName.High = 11
StandName.Far = 420
StandName.Edge = 3.5 -- the name's dark edge
StandName.SubEdge = 2

-- One line of words, white with the dark edge (the stand's own `line`)
function StandName.line(
	parent: Instance,
	name: string,
	text: string,
	font: Enum.Font,
	y: number,
	high: number,
	edge: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, y)
	label.Size = UDim2.fromScale(1, high)
	label.Font = font
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = edge
	stroke.Color = StandName.Ink
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Parent = label
	label.Parent = parent
	return label
end

-- The stand's colour over a label: lighter at the top
function StandName.shade(label: TextLabel, colour: Color3)
	local shade = Instance.new("UIGradient")
	shade.Color = ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.7), colour:Lerp(Color3.new(1, 1, 1), 0.1))
	shade.Rotation = 90
	shade.Parent = label
end

-- A stand's whole name: "Text" (the name) and "Sub" (the line under it) in a BillboardGui, not yet parented
function StandName.make(name: string, text: string, sub: string, colour: Color3): BillboardGui
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Size = UDim2.fromScale(StandName.Wide, StandName.High)
	b.MaxDistance = StandName.Far
	b.LightInfluence = 0
	local big = StandName.line(b, "Text", text, Enum.Font.GothamBlack, 0.02, 0.66, StandName.Edge)
	StandName.shade(big, colour)
	StandName.line(b, "Sub", sub, Enum.Font.FredokaOne, 0.7, 0.26, StandName.SubEdge)
	return b
end

return StandName
