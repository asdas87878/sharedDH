-- The numbered slots with a ride fish (Hugo, 2026-11-29), offline: the real UI.Slots and Lib.RideSlot under the GUI
-- stand-ins (tools/index/gui.luau, as tools/fuse/panel_test.luau). The fish whose Key is "EquippedKey" is in no
-- numbered slot and not in the count; every other slot still answers with its place in the server's list (the asks go
-- by it); unequipped or swapped, it is back in the row once.
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/ride/slots_test.luau $TMPDIR/place.rbxl
local process = require("@lune/process")
local Gui = require("../index/gui")
local Harness = require("../index/harness")
local World = require("../fuse/world")

local ok, done = Harness.tally()
local CLIENT = "StarterPlayer.StarterPlayerScripts.Client."

local w = World.new(process.args[1] or "place.rbxl")
local world = w.world
local p = w.join("Ann")
local make = world.globals.Instance.new
local playerGui = make("PlayerGui", p)
world.services.Players = {
	LocalPlayer = p,
	PlayerAdded = Gui.signal(),
	PlayerRemoving = Gui.signal(),
	GetPlayers = function()
		return { p }
	end,
}
world.stubs[CLIENT .. "Lib.State"] =
	{ Player = p, Mode = "Dock", Fade = 0, FadeText = "", Caught = nil, ModeChanged = { Event = Gui.signal() } }
world.stubs[CLIENT .. "UI.Portrait"] = {
	new = function(parent: any)
		local holder = make("Frame", parent)
		return {
			Frame = holder,
			show = function(id: string?): boolean
				return id ~= nil
			end,
		}
	end,
}
local Slots = world.require(world.find(CLIENT .. "UI.Slots"))
Slots.build(make("ScreenGui", playerGui))

local picked: { [number]: any } = {}
Slots.Picked:Connect(function(at: number, item: any)
	table.insert(picked, { at, item })
end)

-- What stands in the numbered slots, as "place:Key" (empty: "-"), slot 1 first
local function row(): string
	local out = {}
	for n = 1, 7 do
		table.clear(picked)
		Slots.pick(n)
		local hit = picked[1]
		table.insert(out, if hit and hit[2] then `{hit[1]}:{hit[2].Key}` else "-")
	end
	return table.concat(out, " ")
end

-- The same, each fish once in any order (a fish keeps its slot: one that comes back goes in at the end)
local function members(): string
	local keys = {}
	for item in string.gmatch(row(), "%d+:(%d+)") do
		table.insert(keys, tonumber(item))
	end
	table.sort(keys)
	local out = {}
	for _, key in keys do
		table.insert(out, tostring(key))
	end
	return table.concat(out, " ")
end

local function countText(): string
	for _, d in playerGui:GetDescendants() do
		if d:IsA("TextLabel") and string.find(d.Text, "CAUGHT", 1, true) then
			return d.Text
		end
	end
	return ""
end

-- the ride fish, as EquipController tells Slots (the attributes, then Slots.equipped)
local function ride(key: number?)
	p:SetAttribute("EquippedKey", key)
	Slots.equipped(if key then { Id = "Clownfish", Tier = "Common", Key = key } else nil, false)
end

local list = {}
for key = 11, 14 do
	table.insert(list, { Id = "Clownfish", Tier = "Common", Size = "Normal", Variant = "", Key = key })
end
Slots.update(list)
ok("four carried: all in the row", row() == "1:11 2:12 3:13 4:14 - - -", row())
ok("  counted", countText() == "4 CAUGHT", countText())

ride(12)
ok("12 is the ride fish: not in the row, the others keep their places", row() == "1:11 3:13 4:14 - - - -", row())
ok("  not counted", countText() == "3 CAUGHT", countText())
ok("  an empty slot names no fish", (function()
	table.clear(picked)
	Slots.pick(5)
	return picked[1] and picked[1][2] == nil and picked[1][1] > #list
end)())

ride(14)
ok("swapped for 14: 12 is back once, 14 gone", members() == "11 12 13", row())
ok("  each slot still names its place in the list", row() == "1:11 3:13 2:12 - - - -", row())
ok("  counted", countText() == "3 CAUGHT", countText())

ride(nil)
ok("unequipped: every fish in the row once", members() == "11 12 13 14", row())
ok("  counted", countText() == "4 CAUGHT", countText())

-- more than seven: the best seven of the rest, never the ride fish, even the best one
local many = {}
for key = 1, 9 do
	table.insert(many, {
		Id = "Clownfish",
		Tier = "Common",
		Size = if key == 9 then "Colossal" else "Normal", -- (109: the finest of them)
		Variant = "",
		Key = 100 + key,
	})
end
Slots.update(many)
ride(109)
local shown = row()
ok("the best fish as the ride fish: not in the row", not string.find(shown, ":109", 1, true), shown)
ok("  seven others are", not string.find(shown, "-", 1, true), shown)
ok("  counted without it", string.find(countText(), "8 / ", 1, true) == 1, countText())
ride(nil)
ok("let go: the best is in the row again", string.find(row(), ":109", 1, true) ~= nil, row())

done()
