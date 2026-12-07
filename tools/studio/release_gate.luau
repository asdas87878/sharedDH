-- Update 2's live switches (NULLROOM u1, 2026-12-07; branch update2-release), checked offline on a place built from
-- the branch: in a live server (no Studio) the second dive and Portal B are ON from the file alone, whatever Workspace
-- attributes the place carries, and the playtest things stay OFF: no admin panel or remote (Config.Admin.On 0), no rich
-- start (TestRich, 1e13 Oxygen, 1e15 coins, every sub), the trailer and the sandbox Studio only. It also checks the
-- repo's water installer is the combined bake (the second dive's water), the one to put in the place before a publish.
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/studio/release_gate.luau $TMPDIR/place.rbxl [repo folder]
-- (Lune 0.11 on Hugo's PC: ~/.rokit/tool-storage/lune-org/lune/0.11.1/lune)
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../index/harness")
local Vector3 = roblox.Vector3

local PLACE = process.args[1] or "place.rbxl"
local REPO = process.args[2] or "."

local function load(studio: boolean, attributes: { [string]: any })
	local world = Harness.open(PLACE)
	world.services.RunService = {
		IsStudio = function()
			return studio
		end,
	}
	local ws = world.game:GetService("Workspace")
	for k, v in attributes do
		ws:SetAttribute(k, v)
	end
	return world.require(world.find("ReplicatedStorage.Shared.Config")), world
end

local ok, done = Harness.tally()

-- the live game, from the file
local cases = {
	{ "live, a clean place", false, {} },
	{
		"live, every test switch left on the place",
		false,
		{ TestRich = 1, SecondDiveOn = 1, PortalOn = 1, SaveReal = nil, Sandbox = true },
	},
	{ "live, the Studio switches set to 0", false, { SecondDiveOn = 0, PortalOn = 0 } },
	{ "Studio, a clean place (Edit's Play: what Hugo tries before the publish)", true, {} },
}
for _, c in cases do
	local Config = load(c[2], c[3])
	local sd, portal, admin = Config.SecondDive, Config.Portal, Config.Admin
	ok(c[1] .. ": the second dive on (SecondDive.On 1)", sd.On == 1, sd.On)
	ok(c[1] .. ": the portal on (Portal.On 1)", portal.On == 1, portal.On)
	local want = sd.Landing + Vector3.new(0, 0, sd.Ahead)
	ok(
		c[1] .. ": the portal leads to land 11's landing (Portal.To)",
		portal.To ~= nil and (portal.To.Position - want).Magnitude < 0.01,
		portal.To
	)
	ok(c[1] .. ": the Golden Core's loop on", sd.Loop.On == 1, sd.Loop.On)
	ok(c[1] .. ": no admin panel (Admin.On 0)", admin.On == 0, admin.On)
	ok(c[1] .. ": no rich start (Admin.TestRich false)", admin.TestRich == false, admin.TestRich)
	ok(c[1] .. ": no user list for the panel", #admin.Users == 0, #admin.Users)
end

-- Hugo's decisions for Update 2 (2026-12-07 evening, through the Boss) are what the file ships
do
	local Config = load(false, {})
	local ix, lf, li = Config.Index, Config.LandFactor, Config.LandIncome
	local function same(t: { [number]: number }, want: { number }): boolean
		for i, v in want do
			if math.abs((t[10 + i] or -1) - v) > 1e-9 then
				return false
			end
		end
		return true
	end
	ok(
		"the Index is Hugo's version A (FirstOxygen 0.1, SetOxygen 2; docs/design/index-rewards.md)",
		ix.FirstOxygen == 0.1 and ix.SetOxygen == 2,
		`{ix.FirstOxygen}, {ix.SetOxygen}`
	)
	ok(
		"lands 11-15: version A's LandFactor and LandIncome",
		same(lf, { 2.7, 6.1, 12.2, 30, 52 }) and same(li, { 0.554, 0.375, 0.283, 0.169, 0.147 })
	)
	ok("big fish see-through on (BigFade.On 1)", Config.BigFade.On == 1, Config.BigFade.On)
	ok("auras 13 and 14 not for sale (Aura.More 0)", Config.Aura.More == 0, Config.Aura.More)
	ok("set pieces break (Props.SetBreaks 1)", Config.Props.SetBreaks == 1, Config.Props.SetBreaks)
end

-- the rich start opens in Studio only, with TestRich 1 (as test_rich_gate), and never live
do
	local Config = load(true, { TestRich = 1 })
	ok(
		"Studio, TestRich 1: the rich playtest still opens there",
		Config.Admin.On == 1 and Config.Admin.TestRich == true
	)
	local Live = load(false, { TestRich = 1 })
	ok("live, TestRich 1: shut", Live.Admin.On == 0 and Live.Admin.TestRich == false)
end

-- the services that give test grants stop before anything is made unless allowed (read from the place's own sources)
local _, world = load(false, {})
local function source(path: string): string
	return world.find(path).Source
end
local function has(text: string, pattern: string): boolean
	return string.find(text, pattern) ~= nil
end
do
	local admin = source("ServerScriptService.Server.Services.AdminService")
	local init = string.match(admin, "function AdminService%.Init%(%)(.-)\nend") or ""
	local start = string.match(admin, "function AdminService%.Start%(%)(.-)\nend") or ""
	ok(
		"AdminService.Init makes no remote with Admin.On 0",
		has(init, "^%s*if Config%.Admin%.On == 0 then%s*return%s*end") and has(init, 'Instance%.new%("RemoteEvent"%)'),
		init
	)
	ok(
		"AdminService.Start hooks no player with Admin.On 0",
		has(start, "^%s*if Config%.Admin%.On == 0 then%s*return%s*end")
	)
	local allowed = string.match(admin, "local function allowed%(player: Player%): boolean(.-)\nend") or ""
	ok(
		"AdminService.allowed: no one with Admin.On 0",
		has(allowed, "^%s*if Config%.Admin%.On == 0 then%s*return false")
	)
	local rich = string.match(admin, "local function rich%(player: Player%)(.-)\nend") or ""
	ok(
		"AdminService.rich: Studio only, never with SaveReal, only with TestRich",
		has(
			rich,
			'^%s*if not Config%.Admin%.TestRich or not RunService:IsStudio%(%) or workspace:GetAttribute%("SaveReal"%) == true then%s*return'
		)
	)
	-- every other caller of the grants is Studio only
	local trailer = source("ServerScriptService.Server.Services.TrailerService")
	ok(
		"TrailerService (max Oxygen, every sub) is Studio only",
		has(trailer, "function TrailerService%.Init%(%)%s*if not RunService:IsStudio%(%)")
	)
	local sandbox = source("ServerScriptService.Server.Services.SandboxService")
	ok("SandboxService is Studio only", has(sandbox, "if not RunService:IsStudio%(%) then"))
	-- nothing else grants: the only callers of setMax and unlockAll are AdminService and TrailerService
	local callers = {}
	for _, d in world.place:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			-- (their own definitions don't count)
			local s = string.gsub(
				string.gsub(d.Source, "function RideService%.setMax%(", ""),
				"function SubService%.unlockAll%(",
				""
			)
			if has(s, "RideService%.setMax%(") or has(s, "SubService%.unlockAll%(") then
				table.insert(callers, d.Name)
			end
		end
	end
	table.sort(callers)
	ok(
		"the grants (setMax, unlockAll) are called from AdminService and TrailerService only",
		table.concat(callers, ",") == "AdminService,TrailerService",
		table.concat(callers, ",")
	)
	ok(
		"no Remotes.Admin made in advance in the built place",
		world.place:GetService("ReplicatedStorage"):FindFirstChild("Admin", true) == nil
	)
end

-- the water installer in the repo is the combined one (SECOND=1 python tools/map/water_luau.py)
do
	local okRead, water = pcall(fs.readFile, REPO .. "/tools/studio/greybox/98_water.luau")
	ok("the repo's 98_water.luau is readable", okRead, REPO)
	if okRead then
		ok(
			"98_water.luau is the combined bake (the second dive's first land, s 999000, in its zones)",
			string.find(water, "{ 999000,", 1, true) ~= nil
		)
	end
end

done()
