-- The ride fish's slot of its own (Hugo, 2026-11-29), checked offline with the game's own RideService,
-- AquariumService and FuseService (tools/fuse/world.luau): once Q equips a fish it is only in the ride slot. The server
-- refuses it to holding, putting in (one or PUT ALL IN), selling (one, or a Select All sent one by one) and fusing,
-- however old or forged the ask; it keeps its Key, its owner, its place in what is saved; and unequipped or swapped for
-- another it is back in the hands exactly once. The client's lists (Lib.RideSlot) leave out the Key in "EquippedKey".
-- After every step the fish are counted: none lost, none doubled.
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/ride/ride_slot_test.luau $TMPDIR/place.rbxl
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../index/harness")
local World = require("../fuse/world")

local Vector3 = (roblox :: any).Vector3
local ok, done = Harness.tally()

local w = World.new(process.args[1] or "place.rbxl")
w.plot(1)
local Config = w.require("ReplicatedStorage.Shared.Config")
-- (the world's stand-in fish gets a saddle and a pivot, so the land ride itself is built offline: Q's on and off)
local CFrame = (roblox :: any).CFrame
local FishModel = w.require("ServerScriptService.Server.Lib.FishModel")
local build = FishModel.build
FishModel.build = function(...)
	local m = build(...)
	local saddle = w.world.globals.Instance.new("Attachment")
	saddle.Name = "Saddle"
	saddle.Parent = m.PrimaryPart
	local own = rawget(saddle, "_own")
	own.Position, own.CFrame, own.WorldPosition = Vector3.new(0, 0, 0), CFrame.new(), Vector3.new(0, 1, 0)
	function m.GetPivot()
		return CFrame.new()
	end
	return m
end
local Ride = w.service("RideService")
local Tank = w.service("AquariumService")
local Index = w.service("IndexService")
local Fuse = w.service("FuseService")
for _, s in { Ride, Tank, Index, Fuse } do
	if s.Init then
		s.Init()
	end
end
for _, s in { Ride, Tank, Index, Fuse } do
	if s.Start then
		coroutine.wrap(s.Start)()
	end
end
Config.Aquarium.AutoEquip = 0
Config.Equip.On = 1
Config.Equip.Again = 0
Config.Fuse.On = 1
Config.Fuse.Price = 0
Config.Fuse.SameSize = 0
local KIND, OTHER = "Clownfish", "Pufferfish"

local AT = Vector3.new(102, 3, 101) -- (the dock, away from the tank)
local made = 0
local function newcomer(): any
	made += 1
	for _, old in table.clone(w.players) do
		w.leave(old)
	end
	local p = w.join("P" .. made)
	w.stand(p, AT)
	return p
end

local function nearTank(p: any)
	local plot = w.space:FindFirstChild("ClaudeBlockout").Dock.Plots:FindFirstChild(p:GetAttribute("Plot"))
	w.stand(p, plot:FindFirstChild("Pad").Position)
end

local function give(p: any, size: string, id: string?): any
	assert(Ride.giveCarried(p, { Id = id or KIND, Size = size, Variant = "" }), "hands full")
	local list = Ride.carried(p)
	return list[#list]
end

local function placeOf(p: any, carry: any): number?
	return table.find(Ride.carried(p), carry)
end

-- Every fish the player has, as text, in one order whatever order they are kept in
local function all(p: any): string
	local rows = {}
	for _, f in Tank.tankOf(p) or {} do
		table.insert(rows, `T {f.Id} {f.Size}`)
	end
	for _, f in Ride.carried(p) do
		table.insert(rows, `H{f.Key} {f.Id} {f.Size}`)
	end
	table.sort(rows)
	return table.concat(rows, "; ")
end

local function count(p: any): number
	return #(Tank.tankOf(p) or {}) + #Ride.carried(p)
end

-- How many entries of the hands are this very fish (it must be 1 while it is theirs)
local function copies(p: any, carry: any): number
	local n = 0
	for _, c in Ride.carried(p) do
		if c == carry or c.Key == carry.Key then
			n += 1
		end
	end
	return n
end

-- The last answer the player was sent, after `from` (Ride remote, not "Caught")
local function answer(p: any, from: number): any
	for i = #w.sent, from + 1, -1 do
		local row = w.sent[i]
		if row.Player == p and row.Remote == "Ride" and row[1] ~= "Caught" then
			return row
		end
	end
	return nil
end

local function ask(p: any, ...: any): any
	w.clock += 5
	local n = #w.sent
	pcall(w.ask, p, ...) -- (the fish on land is not built offline)
	return answer(p, n)
end

-- Q with that fish held
local function equip(p: any, carry: any)
	local at = assert(placeOf(p, carry), "not carried")
	ask(p, "Hold", at, carry.Id)
	ask(p, "RideEquip")
end

----------------------------------------------------------------------------------------------------------------------
print("Q puts the held fish in the ride slot")
local p = newcomer()
local a, b, c = give(p, "Normal"), give(p, "Big"), give(p, "Tiny")
equip(p, b)
ok("the Big one is the ride fish", Ride.equippedOf(p) == b)
ok(
	"its Key is told (EquippedKey), with its place",
	p:GetAttribute("EquippedKey") == b.Key and p:GetAttribute("EquippedIndex") == 2
)
ok("it is no longer held over the head", p:GetAttribute("HeldFish") == nil)
ok("still one of the hands, once, same Key and size", copies(p, b) == 1 and b.Size == "Big" and count(p) == 3, all(p))
ok("the hands besides it: 2", Ride.handsCount(p) == 2)

print("Holding it: refused")
local row = ask(p, "Hold", placeOf(p, b), b.Id)
ok("Denied Hold Ride", row and row[1] == "Denied" and row[2] == "Hold" and row[3] == "Ride", row and row[3])
ok("  not held", p:GetAttribute("HeldFish") == nil)

print("Selling it: refused, one or as part of Select All")
local coins = Tank.coinsOf(p)
row = ask(p, "Sell", "Hand", placeOf(p, b), b.Id)
ok("TankDenied Ride", row and row[1] == "TankDenied" and row[2] == "Ride", row and row[2])
ok("  nothing changed", count(p) == 3 and Tank.coinsOf(p) == coins and Ride.equippedOf(p) == b, all(p))
-- a stale Select All, as the client sends it: every carried fish, the highest place first
local before = all(p)
local queue = {}
for i = #Ride.carried(p), 1, -1 do
	table.insert(queue, { i, Ride.carried(p)[i].Id })
end
for _, q in queue do
	ask(p, "Sell", "Hand", q[1], q[2])
end
ok("Select All sold the others, not it", #Ride.carried(p) == 1 and Ride.carried(p)[1] == b, all(p))
ok("  and paid for two", Tank.coinsOf(p) > coins, before)
ok("  it is the ride fish still, at its new place", Ride.equippedOf(p) == b and p:GetAttribute("EquippedIndex") == 1)

print("Putting it in the tank: refused, one or PUT ALL IN")
a, c = give(p, "Normal"), give(p, "Tiny")
nearTank(p)
row = ask(p, "Place", placeOf(p, b), b.Id)
ok("Place: Denied Place Ride", row and row[1] == "Denied" and row[2] == "Place" and row[3] == "Ride", row and row[3])
row = ask(p, "Tank", "PutIn", placeOf(p, b), b.Id)
ok("PutIn: TankDenied Ride", row and row[1] == "TankDenied" and row[2] == "Ride", row and row[2])
ok("  nothing changed", count(p) == 3 and Ride.equippedOf(p) == b and #(Tank.tankOf(p) or {}) == 0, all(p))
ask(p, "Tank", "PutAll")
ok("PUT ALL IN put the other two in, not it", #(Tank.tankOf(p) or {}) == 2 and #Ride.carried(p) == 1, all(p))
ok("  it is the ride fish still", Ride.equippedOf(p) == b and copies(p, b) == 1 and Ride.handsCount(p) == 0)
w.stand(p, AT)

print("Fusing it: refused")
local x, y = give(p, "Normal"), give(p, "Tiny")
row = ask(p, "Fuse", { "H" .. b.Key, "H" .. x.Key, "H" .. y.Key })
ok("FuseDenied Ride", row and row[1] == "FuseDenied" and row[2] == "Ride", row and row[2])
ok("  nothing changed", b.Size == "Big" and copies(p, b) == 1 and count(p) == 5, all(p))

print("Swapping: Q on another gives the first back, once")
local n = count(p)
equip(p, x)
ok("the new one is the ride fish", Ride.equippedOf(p) == x and p:GetAttribute("EquippedKey") == x.Key)
ok("the old one is back in the hands once, as it was", copies(p, b) == 1 and b.Size == "Big" and count(p) == n, all(p))
row = ask(p, "Hold", placeOf(p, b), b.Id)
ok("  and can be held again", p:GetAttribute("HeldFish") == b.Id, row and row[3])
ask(p, "RideEquip")
ok("swapped back: the first is the ride fish again", Ride.equippedOf(p) == b and copies(p, x) == 1 and count(p) == n)

print("Q toggles the land ride: on, off (still in the ride slot), on again")
n = count(p)
local function riding(): boolean
	return p:GetAttribute("LandMounted") == true
end
local function landModels(): number -- (the land fish not yet destroyed)
	local n = 0
	for _, m in w.built do
		if m.Name == p.Name and not m.Gone then
			n += 1
		end
	end
	return n
end
local function slotOnly(what: string)
	ok(`{what}: still the ride fish, Key told`, Ride.equippedOf(p) == b and p:GetAttribute("EquippedKey") == b.Key)
	ok(`{what}: once in the hands, nothing lost`, copies(p, b) == 1 and count(p) == n, all(p))
	ok(`{what}: not held`, p:GetAttribute("HeldFish") == nil)
	ok(`{what}: not among the hands besides it`, Ride.handsCount(p) == #Ride.carried(p) - 1)
end
ok("on it after Q (swapped back)", riding() and landModels() == 1, tostring(p:GetAttribute("LandMounted")))
local humanoid = p.Character:FindFirstChildOfClass("Humanoid")
local speedOn = humanoid.WalkSpeed
ask(p, "RideEquip")
ok("Q while on it: off", not riding() and landModels() == 0)
ok("  walk speed back", humanoid.WalkSpeed ~= speedOn, tostring(humanoid.WalkSpeed))
slotOnly("off")
row = ask(p, "Sell", "Hand", placeOf(p, b), b.Id)
ok("  selling it off the fish: refused", row and row[1] == "TankDenied" and row[2] == "Ride", row and row[2])
row = ask(p, "Fuse", { "H" .. b.Key, "H" .. x.Key, "H" .. y.Key })
ok("  fusing it off the fish: refused", row and row[1] == "FuseDenied" and row[2] == "Ride", row and row[2])
ask(p, "RideEquip")
ok("Q again: back on", riding() and landModels() == 1 and humanoid.WalkSpeed == speedOn)
slotOnly("on again")
ask(p, "RideEquip")
ask(p, "RideEquip")
ok("Q twice more: on, one land fish", riding() and landModels() == 1)
slotOnly("after four Qs")
p:SetAttribute("TrainerRide", 1) -- (seated on the seahorse trainer: Q is refused, nothing changes)
row = ask(p, "RideEquip")
ok(
	"on the trainer: Q refused Busy",
	row and row[1] == "Denied" and row[2] == "Equip" and row[3] == "Busy",
	row and row[3]
)
ok("  still on, still equipped", riding() and Ride.equippedOf(p) == b)
p:SetAttribute("TrainerRide", nil)

print("Unequip gives it back, once")
ask(p, "RideUnequip")
ok("no ride fish, no Key told", Ride.equippedOf(p) == nil and p:GetAttribute("EquippedKey") == nil)
ok(
	"the X while on it: off, no land fish, walk speed back",
	not riding() and landModels() == 0 and humanoid.WalkSpeed ~= speedOn
)
ok("it is in the hands once, the same entry", copies(p, b) == 1 and placeOf(p, b) ~= nil and count(p) == n, all(p))
ask(p, "RideUnequip")
ok("unequipping twice adds nothing", count(p) == n and copies(p, b) == 1, all(p))
coins = Tank.coinsOf(p)
row = ask(p, "Sell", "Hand", placeOf(p, b), b.Id)
ok("now it may be sold, once", row and row[1] == "Sold" and copies(p, b) == 0 and count(p) == n - 1, row and row[1])
ok("  paid", Tank.coinsOf(p) > coins)

print("A forged ask with a stale place")
p = newcomer()
a, b = give(p, "Normal"), give(p, "Big", OTHER)
equip(p, b)
-- the client's list from before the equip named b at place 2; then a was put in, so b is at place 1 now
nearTank(p)
ask(p, "Tank", "PutIn", 1, a.Id)
ok("(a put in)", #Ride.carried(p) == 1 and placeOf(p, b) == 1)
row = ask(p, "Sell", "Hand", 1, OTHER)
ok("selling place 1 (it now): refused", row and row[2] == "Ride" and copies(p, b) == 1, row and row[2])
row = ask(p, "Sell", "Hand", 2, OTHER)
ok("the old place 2: gone", row and row[2] == "Gone" and copies(p, b) == 1, row and row[2])
ok("the ride fish is the ride fish still", Ride.equippedOf(p) == b)

print("Saving: the ride fish is still saved with the hands")
local saved = 0
for _, f in Ride.carried(p) do
	if f == b then
		saved += 1
	end
end
ok("in RideService.carried (what SaveParts writes), once", saved == 1)

done()
