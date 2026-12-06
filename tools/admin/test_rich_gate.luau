-- Hugo's rich playtest (Config.Admin.Rich, NULLROOM t1, 2026-12-07) is Studio only: checked offline that Config opens
-- the admin panel and the rich start only in Studio with Workspace "TestRich" 1 and never with "SaveReal".
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/admin/test_rich_gate.luau $TMPDIR/place.rbxl
local process = require("@lune/process")
local Harness = require("../index/harness")

local function load(studio: boolean, rich: any, real: any)
	local world = Harness.open(process.args[1] or "place.rbxl")
	world.services.RunService = {
		IsStudio = function()
			return studio
		end,
	}
	local ws = world.game:GetService("Workspace")
	ws:SetAttribute("TestRich", rich)
	ws:SetAttribute("SaveReal", real)
	return world.require(world.find("ReplicatedStorage.Shared.Config"))
end

local ok, done = Harness.tally()
local cases = {
	{ "live, no switch", false, nil, nil, false },
	{ "live, TestRich 1 (a live server never opens it)", false, 1, nil, false },
	{ "Studio, no switch", true, nil, nil, false },
	{ "Studio, TestRich true (only the number 1 opens it)", true, true, nil, false },
	{ "Studio, TestRich 1 and SaveReal (the real save)", true, 1, true, false },
	{ "Studio, TestRich 1", true, 1, nil, true },
}
for _, c in cases do
	local Config = load(c[2], c[3], c[4])
	local open = Config.Admin.TestRich == true and Config.Admin.On == 1
	local shut = Config.Admin.TestRich == false and Config.Admin.On == 0
	ok(
		c[1] .. (if c[5] then ": open" else ": shut"),
		if c[5] then open else shut,
		`On {Config.Admin.On} TestRich {Config.Admin.TestRich}`
	)
end
local Config = load(true, 1, nil)
ok(
	"the Oxygen is past the most any fish needs (3.744e12)",
	Config.Admin.Rich.Oxygen >= 3.744e12,
	Config.Admin.Rich.Oxygen
)
ok("the coins stay a whole number (under 2^53)", Config.Admin.Rich.Coins < 2 ^ 53, Config.Admin.Rich.Coins)
done()
