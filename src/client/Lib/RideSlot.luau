--!strict
-- The ride fish's slot of its own (Hugo, 2026-11-29): the fish Q equips is shown only in the ride slot (UI.Slots, at
-- the far left), never in the numbered slots, Sell Fish, Fuse or the tank's popup. It is still one of the hands on the
-- server (RideService.tellEquip), so every list here keeps the server's places and leaves that one out by its Key,
-- the player's "EquippedKey" attribute. Unequipped or swapped, it is in the lists again.
local State = require(script.Parent.State)

local RideSlot = {}

-- The ride fish's Key in the hands (nil: none equipped)
function RideSlot.key(): number?
	local key = State.Player:GetAttribute("EquippedKey")
	return if type(key) == "number" then key else nil
end

-- Whether a hands row's Key (a number, or the text of one) is the ride fish's
function RideSlot.is(key: any): boolean
	local ride = RideSlot.key()
	return ride ~= nil and key ~= nil and tonumber(key) == ride
end

-- How many fish of a list of the hands are in the inventory: all but the ride fish
function RideSlot.count(list: { any }?): number
	if not list then
		return 0
	end
	local n = 0
	for _, item in list do
		if not RideSlot.is(item.Key) then
			n += 1
		end
	end
	return n
end

-- Calls `redraw` whenever the ride fish changes (the lists are drawn again without it, or with the one let go)
function RideSlot.watch(redraw: () -> ())
	State.Player:GetAttributeChangedSignal("EquippedKey"):Connect(redraw)
end

return RideSlot
