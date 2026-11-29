-- The plots' floating words, checked offline (Hugo, 2026-11-29, NULLROOM task plot-labels):
--   the trainer's TRAIN is the market stands' floating name (Shared/StandName, the numbers of tools/map/hub_luau.py's
--   style C), not the old blue board, and the upgrade sign beside the ride is still made;
--   each owned tank has its owner's head picture and display name floating over it (AquariumService's OwnerTag), a
--   free tank none, the tag follows the plot when it changes hands, and it goes up with the tank on an upgrade while
--   the gate sign keeps the earnings.
-- The modules under test are the game's own, from a place built by Rojo (tools/fuse/world.luau's stand-in server).
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/plots/labels_test.luau $TMPDIR/place.rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../index/harness")
local World = require("../fuse/world")

local Vector3 = (roblox :: any).Vector3
local Color3 = (roblox :: any).Color3
local UDim2 = (roblox :: any).UDim2
local Enum = (roblox :: any).Enum
local place = process.args[1] or "place.rbxl"
local tally, done = Harness.tally()
local function ok(condition: any, what: string)
	tally(what, condition)
end

local w = World.new(place)
local plot1 = w.plot(1)
local plot2 = w.plot(2)
-- (the seahorse's spot on plot 1, for TrainService)
w.part("TrainerSpot", plot1, Vector3.new(6, 0.5, 6), Vector3.new(320, 0.75, 30))
local Config = w.require("ReplicatedStorage.Shared.Config")
local StandName = w.require("ReplicatedStorage.Shared.StandName")
local Ride = w.service("RideService")
local Tank = w.service("AquariumService")
local Index = w.service("IndexService")
for _, s in { Ride, Tank, Index } do
	if s.Init then
		s.Init()
	end
end
for _, s in { Ride, Tank, Index } do
	if s.Start then
		coroutine.wrap(s.Start)()
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 1. StandName is the stands' style C, number for number

local loader = fs.readFile("tools/map/hub_luau.py")
local kit = fs.readFile("tools/map/hub_kit.py")
ok(
	string.find(loader, 'line("Text", r.bill.text, Enum.Font.GothamBlack, 0.02, 0.66, 3.5)', 1, true) ~= nil,
	"the stands' name line is still GothamBlack 0.02 / 0.66, edge 3.5 (else StandName must follow)"
)
ok(
	string.find(loader, 'line("Sub", r.bill.sub, Enum.Font.FredokaOne, 0.7, 0.26, 2)', 1, true) ~= nil,
	"the stands' small line is still FredokaOne 0.7 / 0.26, edge 2"
)
ok(string.find(loader, "Color3.fromRGB(16, 36, 63)", 1, true) ~= nil, "the stands' ink is 16, 36, 63")
ok(
	string.find(loader, "colour:Lerp(Color3.new(1, 1, 1), 0.7), colour:Lerp(Color3.new(1, 1, 1), 0.1)", 1, true) ~= nil,
	"the stands' gradient is the colour lightened 0.7 to 0.1"
)
ok(
	string.find(kit, '"size": [30, 11], "colour": list(c), "far": 420', 1, true) ~= nil,
	"the stands' names are 30 by 11 studs, seen from 420"
)

local sell = StandName.make("Name", "SELL", "fish for coins", Color3.fromRGB(232, 62, 62))
local text, sub = sell:FindFirstChild("Text"), sell:FindFirstChild("Sub")
ok(sell.Size == UDim2.fromScale(30, 11) and sell.MaxDistance == 420 and sell.LightInfluence == 0, "made: 30 x 11, 420")
ok(text and text.Font == Enum.Font.GothamBlack and text.Position == UDim2.fromScale(0, 0.02), "made: the name")
ok(text and text.Size == UDim2.fromScale(1, 0.66) and text.TextColor3 == Color3.new(1, 1, 1), "made: name size")
local stroke = text and text:FindFirstChildOfClass("UIStroke")
ok(stroke and stroke.Thickness == 3.5 and stroke.Color == Color3.fromRGB(16, 36, 63), "made: the name's edge")
local grad = text and text:FindFirstChildOfClass("UIGradient")
ok(grad and grad.Rotation == 90, "made: the name's gradient")
ok(sub and sub.Font == Enum.Font.FredokaOne and sub.Position == UDim2.fromScale(0, 0.7), "made: the small line")
ok(sub and sub.Size == UDim2.fromScale(1, 0.26) and sub:FindFirstChildOfClass("UIStroke").Thickness == 2, "made: line")
ok(sell:FindFirstChildOfClass("Frame") == nil, "made: no board behind the words")

----------------------------------------------------------------------------------------------------------------------
-- 2. The trainer's TRAIN, made by the game's TrainService on plot 1

w.world.globals.Random = { -- (the bonus dice: never rolled here)
	new = function()
		return {
			NextNumber = function()
				return 0.5
			end,
			NextInteger = function(_self: any, low: number)
				return low
			end,
		}
	end,
}
local Train = w.service("TrainService")
local started, why = pcall(function()
	if Train.Init then
		Train.Init()
	end
	coroutine.wrap(Train.Start)()
end)
ok(started, "TrainService starts on the stand-in plot: " .. tostring(why))
local spot = plot1:FindFirstChild("TrainerSpot")
local sign = spot and spot:FindFirstChild("Sign")
ok(sign ~= nil and sign.ClassName == "BillboardGui", "the ride has its Sign (HubSigns shows it on our plot only)")
if sign then
	ok(sign:FindFirstChild("Board") == nil and sign:FindFirstChildOfClass("Frame") == nil, "no blue board any more")
	local title, line = sign:FindFirstChild("Text"), sign:FindFirstChild("Sub")
	ok(title and title.Text == "TRAIN" and title.Font == Enum.Font.GothamBlack, "it says TRAIN in the stands' font")
	ok(line and line.Text == "ride it: more Oxygen" and line.Font == Enum.Font.FredokaOne, "and what riding gives")
	ok(sign.Size == UDim2.fromScale(30, 11) and sign.MaxDistance == 420, "at the stands' size and distance")
	local foot = sign.StudsOffsetWorldSpace.Y - 11 / 2
	ok(foot >= 17.9, `its foot ({foot}) is over the tallest seahorse (17.9)`)
end
ok(plot1:FindFirstChild("UpgradeBoard") ~= nil, "the seahorse's upgrade board is still made")

----------------------------------------------------------------------------------------------------------------------
-- 3. The owner over each tank

local function tagOf(plot: any): any
	local mark = plot:FindFirstChild("OwnerMark")
	return mark and mark:FindFirstChild("OwnerTag"), mark
end
local function says(plot: any): (boolean, string, string)
	local tag = tagOf(plot)
	if not tag then
		return false, "", ""
	end
	return tag.Enabled, tag:FindFirstChild("Name").Text, tag:FindFirstChild("Frame"):FindFirstChild("Face").Image
end
local function face(id: number): string
	return `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150`
end
-- A player joins with their display name and id already set, as a real one does (w.join sets its id after)
local Gui = require("../index/gui")
local joinedSignal = w.world.services.Players.PlayerAdded
local made = 0
local function join(name: string, display: string, id: number?): any
	made += 1
	local player = w.world.globals.Instance.new("Player")
	player.Name = name
	local own = rawget(player, "_own")
	own.UserId = id or (1000 + made)
	own.DisplayName = display
	own.CharacterAdded = Gui.signal()
	own.CharacterRemoving = Gui.signal()
	local character = w.world.globals.Instance.new("Model")
	character.Name = name
	character.Parent = w.space
	w.part("HumanoidRootPart", character, Vector3.new(2, 2, 1), Vector3.new(102, 3, 101))
	w.part("Head", character, Vector3.new(1, 1, 1), Vector3.new(102, 5, 101))
	local humanoid = w.world.globals.Instance.new("Humanoid")
	humanoid.Health = 100
	rawget(humanoid, "_own").Sit = false
	humanoid.Parent = character
	table.insert(w.players, player)
	joinedSignal:Fire(player)
	own.Character = character
	return player
end

for _, plot in { plot1, plot2 } do
	local tag, mark = tagOf(plot)
	ok(
		tag ~= nil and mark.Transparency == 1 and not mark.CanCollide and not mark.CanQuery,
		plot.Name .. ": an unseen mark"
	)
	local on, name, image = says(plot)
	ok(not on and name == "" and image == "", plot.Name .. ": a free tank shows no owner")
	local water = plot:FindFirstChild("TankWater")
	ok(
		mark and math.abs(mark.CFrame.Position.Y - (water.Position.Y + water.Size.Y / 2)) < 1e-3,
		plot.Name .. ": on the water's top"
	)
end

local ann = join("Ann", "Annie")
local on, name, image = says(plot1)
ok(ann:GetAttribute("Plot") == "Plot1", "Ann has plot 1")
ok(on and image == face(ann.UserId), "Ann's tank shows her head picture")
ok(name == "Annie", `and her display name, not her user name (said "{name}")`)
local tag1 = tagOf(plot1)
ok(tag1:GetAttribute("UserId") == ann.UserId, "the tag says whose it is")
ok(tag1.MaxDistance == 420 and tag1.LightInfluence == 0 and tag1.AlwaysOnTop == false, "seen like the stands' names")
local name1 = tag1:FindFirstChild("Name")
ok(
	name1.Font == Enum.Font.GothamBlack and name1:FindFirstChildOfClass("UIStroke").Thickness == 3.5,
	"the name in the stands' letters"
)
local frame = tag1:FindFirstChild("Frame")
ok(math.abs(frame.Size.X.Scale * 22 - frame.Size.Y.Scale * 13) < 1e-6, "the head picture's frame is square in studs")

-- three players on two plots, and the plot changing hands
w.leave(ann)
on = says(plot1)
ok(not on, "Ann left: plot 1 shows no one")
local bo = join("Bo", "Bo Display")
local cy = join("Cy", "Cy Display")
local di = join("Di", "Di Display")
ok(bo:GetAttribute("Plot") == "Plot1" and cy:GetAttribute("Plot") == "Plot2", "Bo has plot 1, Cy plot 2")
ok(di:GetAttribute("Plot") == nil, "Di waits: every tank is someone's")
on, name, image = says(plot1)
ok(on and image == face(bo.UserId) and name == "Bo Display", "plot 1 shows Bo, not Ann")
on, name, image = says(plot2)
ok(on and image == face(cy.UserId) and name == "Cy Display", "plot 2 shows Cy")

w.leave(bo) -- plot 1 goes to Di, who was waiting
ok(di:GetAttribute("Plot") == "Plot1", "Di gets plot 1 when Bo leaves")
on, name, image = says(plot1)
ok(on and image == face(di.UserId) and name == "Di Display", `plot 1 now shows Di (said "{name}")`)
ok(tagOf(plot1):GetAttribute("UserId") == di.UserId, "and says it is Di's")
w.leave(cy)
on, name, image = says(plot2)
ok(not on and name == "" and image == "", "plot 2 is free again: no owner shown")
ok(#plot1:FindFirstChild("OwnerMark"):GetChildren() == 1, "still one tag on plot 1 after three owners")
w.leave(di)

-- a Studio test player (id 0 or under) has a name and no picture to ask for
local studio = join("Player1", "Player1", -1)
on, name, image = says(plot1)
ok(on and name == "Player1" and image == "", "a Studio test player: their name, no picture")
w.leave(studio)

----------------------------------------------------------------------------------------------------------------------
-- 4. An upgrade lifts the tag with the tank

Config.PlotUpgrades.Free = 1
Config.PlotUpgrades.Grow = 0
local eve = join("Eve", "Eve")
local plot = Tank.plotOf(eve)
ok(plot ~= nil, "Eve has a plot")
if plot then
	local _, mark = tagOf(plot)
	local before = mark.CFrame.Position.Y
	local pb = plot:FindFirstChild("PlotBoard")
	ok(pb ~= nil, "the plot's upgrade board is there")
	if pb then
		rawget(pb, "_own").Position = pb.CFrame.Position -- (Lune's parts have none of their own)
		w.stand(eve, pb.Position)
		w.ask(eve, "Plot", "Up")
		local raised = plot:GetAttribute("Raised") or 0
		ok(raised > 0, `the tank went up a stage (raised {raised})`)
		ok(math.abs(mark.CFrame.Position.Y - (before + raised)) < 1e-3, "the tag went up with it")
		on = says(plot)
		ok(on, "and still shows Eve")
	end
	w.leave(eve)
	ok(math.abs(mark.CFrame.Position.Y - before) < 1e-3, "back down when the plot is freed")
end

ok(#w.faults == 0, "no thread failed: " .. table.concat(w.faults, " | "))
done()
