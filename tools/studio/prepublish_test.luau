-- tools/studio/prepublish.luau run offline (NULLROOM u1, 2026-12-07) on a stand-in of the place as w6 left it: the
-- branch's code, a second dive of 52,824 parts, the combined water, the three switches, m3's M3Cmd, a ZZ helper, the
-- Index station, HandMapBackup and Rojo's lock. CHECK changes nothing; APPLY keeps the map and the water, clears the
-- switches and helpers, moves the Index; a second CHECK is READY but for Rojo's lock. Then the traps: main's water,
-- main's Config, the map deleted (the old pre-publish step) or loaded twice: each a PROBLEM.
-- usage: rojo build -o $TMPDIR/place.rbxl && lune run tools/studio/prepublish_test.luau $TMPDIR/place.rbxl [main's 98_water.luau]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Harness = require("../index/harness")

local PLACE = process.args[1] or "place.rbxl"
local MAIN_WATER = process.args[2]
local Instance = roblox.Instance
local ok, done = Harness.tally()

local SCRIPT = fs.readFile("tools/studio/prepublish.luau")
local function literal(path: string): string
	local src = fs.readFile(path)
	local a = (string.find(src, "[==[", 1, true) :: number) + 4
	local b = string.find(src, "]==]", a, true) :: number
	return string.sub(src, a, b - 1)
end
local COMBINED = literal("tools/studio/greybox/98_water.luau")

local function folder(name: string, parent: any): any
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- the place w6 left (2026-12-07), as far as the script looks at it
local function stage(opts: { water: string?, copies: number?, mainConfig: boolean? })
	local place = roblox.deserializePlace(fs.readFile(PLACE))
	local ws = place:GetService("Workspace")
	ws.FallenPartsDestroyHeight = -20000
	local main = folder("ClaudeBlockout", ws)
	local surface = folder("Surface", main)
	local look = Instance.new("Script")
	look.Name = "WaterLook"
	look.Source = opts.water or COMBINED
	look.Parent = surface
	local kit = Instance.new("Model")
	kit.Name = "WaterKit"
	kit.Parent = surface
	local stations = folder("Stations", folder("Dock", main))
	local index = Instance.new("Model")
	index.Name = "Index"
	index.Parent = stations
	local fuse = Instance.new("Model")
	fuse.Name = "Fuse"
	fuse.Parent = stations
	if (opts.copies or 1) > 0 then
		local areas = folder("PortalAreas", ws)
		for _ = 1, opts.copies or 1 do
			local second = folder("SecondDive", areas)
			second:SetAttribute("Area", "The Second Dive")
			local dive = folder("Dive", second)
			dive:SetAttribute("Path", "[[0,-12000,-46,0,96,0]]")
			for i = 1, 6 do
				folder("Land" .. i, dive)
			end
			local lane = folder("Lane", second)
			local props = folder("Props", lane)
			local seabed = folder("Seabed", lane)
			for i = 1, 52824 do
				local p = Instance.new("Part")
				p.Parent = if i <= 100 then props else seabed
			end
		end
	end
	ws:SetAttribute("SecondDiveOn", 1)
	ws:SetAttribute("PortalOn", 1)
	ws:SetAttribute("TestRich", 1)
	local rs = place:GetService("ReplicatedStorage")
	rs:SetAttribute("M3Cmd", "run|13|MissingWhale")
	local helper = Instance.new("Script")
	helper.Name = "ZZM3Server"
	helper.Parent = place:GetService("ServerScriptService")
	local ss = place:GetService("ServerStorage")
	local backup = folder("HandMapBackup", ss)
	for i = 1, 3 do
		folder("Prop" .. i, backup)
	end
	local lock = Instance.new("StringValue")
	lock.Name = "__Rojo_SessionLock"
	lock.Parent = ss
	if opts.mainConfig then
		local config = rs:FindFirstChild("Shared"):FindFirstChild("Config")
		config.Source = string.gsub(
			string.gsub(
				config.Source,
				"\n(%s*)On = 1, %-%- 1: the portal stands",
				"\n%1On = 0, -- 1: the portal stands"
			),
			"\n(%s*)On = 1, %-%- 1: the second dive is read",
			"\n%1On = 0, -- 1: the second dive is read"
		)
	end
	return place
end

local function run(place: any, check: boolean): string
	local game = {
		PlaceId = 94178868733665,
		GetService = function(_, name: string): any
			if name == "RunService" then
				return {
					IsRunning = function()
						return false
					end,
				}
			end
			return place:GetService(name)
		end,
	}
	local source = string.gsub(SCRIPT, "\nlocal CHECK = true", "\nlocal CHECK = " .. tostring(check), 1)
	local chunk = luau.load(source, {
		debugName = "prepublish",
		environment = { game = game, workspace = place:GetService("Workspace"), Instance = Instance },
	})
	return chunk()
end

local function count(text: string, pattern: string): number
	local n = 0
	for _ in string.gmatch(text, pattern) do
		n += 1
	end
	return n
end

-- CHECK on w6's place: says, changes nothing
local place = stage({})
local said = run(place, true)
print(said)
local ws, ss = place:GetService("Workspace"), place:GetService("ServerStorage")
ok(
	"CHECK: the map is good",
	string.find(said, "ok       PortalAreas.SecondDive, one copy, 52824 parts", 1, true) ~= nil
)
ok(
	"CHECK: the water is the combined bake",
	string.find(said, "ok       WaterLook is the combined bake", 1, true) ~= nil
)
ok("CHECK: the branch's Config", string.find(said, "ok       SecondDive.On 1 and Portal.On 1", 1, true) ~= nil)
ok("CHECK: the admin panel off", string.find(said, "ok       Admin.On 0 and no Admin.Users", 1, true) ~= nil)
ok("CHECK: says it would clear the 4 switches", count(said, "WOULD    clear ") == 4, count(said, "WOULD    clear "))
ok(
	"CHECK: says it would take the ZZ helper",
	string.find(said, "WOULD    destroy ServerScriptService.ZZM3Server", 1, true) ~= nil
)
ok("CHECK: says it would move the Index", string.find(said, "WOULD    move Stations.Index", 1, true) ~= nil)
ok("CHECK: Rojo's lock is a problem", string.find(said, "PROBLEM  __Rojo_SessionLock", 1, true) ~= nil)
ok("CHECK: NOT READY, 1 problem", string.find(said, "NOT READY: 1 problem(s), 6 change(s)", 1, true) ~= nil)
ok(
	"CHECK: nothing changed",
	ws:GetAttribute("TestRich") == 1
		and ws.ClaudeBlockout.Dock.Stations:FindFirstChild("Index") ~= nil
		and place:GetService("ServerScriptService"):FindFirstChild("ZZM3Server") ~= nil
)

-- APPLY: the map and the water kept, the rest cleaned
said = run(place, false)
ok(
	"APPLY: the map kept",
	ws:FindFirstChild("PortalAreas") ~= nil and #ws.PortalAreas.SecondDive.Lane.Seabed:GetChildren() == 52724
)
ok("APPLY: the water kept", ws.ClaudeBlockout.Surface:FindFirstChild("WaterLook").Source == COMBINED)
ok(
	"APPLY: no switch left",
	next(ws:GetAttributes()) == nil and next(place:GetService("ReplicatedStorage"):GetAttributes()) == nil
)
ok("APPLY: the ZZ helper gone", place:GetService("ServerScriptService"):FindFirstChild("ZZM3Server") == nil)
ok(
	"APPLY: the Index in HandMapBackup, Fuse where it was",
	ws.ClaudeBlockout.Dock.Stations:FindFirstChild("Index") == nil
		and ss.HandMapBackup:FindFirstChild("Index") ~= nil
		and ws.ClaudeBlockout.Dock.Stations:FindFirstChild("Fuse") ~= nil
)
ok("APPLY: HandMapBackup kept (3 props and the Index)", #ss.HandMapBackup:GetChildren() == 4)
ok("APPLY: the map's own attribute kept", ws.PortalAreas.SecondDive:GetAttribute("Area") == "The Second Dive")
said = run(place, true)
ok(
	"CHECK after APPLY: nothing more to do, only Rojo's lock",
	string.find(said, "NOT READY: 1 problem(s), 0 change(s)", 1, true) ~= nil,
	said
)
ss.__Rojo_SessionLock:Destroy()
said = run(place, true)
ok("CHECK with Rojo disconnected: READY", string.find(said, "READY: 0 problem(s), 0 change(s)", 1, true) ~= nil, said)

-- the traps
local function trap(what: string, opts: any, expect: string)
	local p = stage(opts)
	p:GetService("ServerStorage").__Rojo_SessionLock:Destroy()
	local text = run(p, true)
	ok(what, string.find(text, expect, 1, true) ~= nil and string.find(text, "NOT READY", 1, true) ~= nil, text)
end
trap("the map deleted (the old pre-publish step): a problem", { copies = 0 }, "PROBLEM  Workspace.PortalAreas x0")
trap("the map loaded twice: a problem", { copies = 2 }, "SecondDive x2")
trap("main's Config synced: a problem", { mainConfig = true }, "PROBLEM  SecondDive.On 0, Portal.On 0")
if MAIN_WATER then
	trap("main's water: a problem", { water = literal(MAIN_WATER) }, "PROBLEM  WaterLook is main's water only")
end

done()
