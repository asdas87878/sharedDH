-- Before Update 2 (The Second Dive) is published (NULLROOM u1, 2026-12-07; docs/Handoff.md, "Publishing Update 2"):
-- the place as it must go out, checked, and in apply mode cleaned. Run it in Edit, from the update2-release checkout,
-- after Rojo has synced that branch (Config with SecondDive.On 1, Portal.On 1).
--   node ~/Projects/studio-runner/studio-run.mjs tools/studio/prepublish.luau             (CHECK: says, changes nothing)
--   node ~/Projects/studio-runner/studio-run.mjs tools/studio/prepublish.luau CHECK=false (APPLY: cleans, then says)
-- It KEEPS the second dive's map (Workspace.PortalAreas) and the combined water: the old "before any publish" steps
-- (f3, m3, t1, w6: delete PortalAreas, run main's 98_water.luau) were for a publish with the switches OFF, and would
-- now ship a portal into nothing. In apply mode it only ever:
--   takes away every attribute on Workspace, ReplicatedStorage, ServerStorage and ServerScriptService (the game sets
--     none in Edit; all are test switches: SecondDiveOn, PortalOn, TestRich, Sandbox, SaveReal, m3's M3Cmd ...),
--   destroys every ZZ* helper (as full_check.py place counts them),
--   moves Dock.Stations.Index, if it is there, to ServerStorage.HandMapBackup (as remove_index_station.luau does),
--   destroys a ready-made Remotes.Admin (the server makes it only with Config.Admin.On 1).
-- What it can't fix it reports as a PROBLEM, and the publish waits: the map or the combined water missing or doubled,
-- the place's Config not the branch's, the admin panel not shut, Rojo's session lock (disconnect Rojo), Play running.
-- ServerStorage.HandMapBackup is kept (Hugo's backup of his hand-placed props, in v54, v94 and v114; ServerStorage
-- never reaches a player): BACKUP = "drop" deletes it, and only if it holds no script. Not saved: Hugo saves.
local CHECK = true -- true: only say; false: clean, then say
local BACKUP = "keep" -- "keep" or "drop" (ServerStorage.HandMapBackup; Hugo's call)

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")

if RunService:IsRunning() then
	return "PREPUBLISH stop Play first (Edit only)"
end

local lines: { string } = {}
local problems = 0
local changed = 0
local function say(text: string)
	table.insert(lines, text)
end
local function problem(text: string)
	problems += 1
	say("  PROBLEM  " .. text)
end
local function good(text: string)
	say("  ok       " .. text)
end
local function did(text: string)
	changed += 1
	say("  " .. (if CHECK then "WOULD    " else "DONE     ") .. text)
end
say(
	"PREPUBLISH "
		.. (if CHECK then "CHECK (nothing changed)" else "APPLY")
		.. ", place "
		.. game.PlaceId
		.. ", "
		.. os.date("!%Y-%m-%d %H:%M UTC")
)

----------------------------------------------------------------------------------------------------------------------
-- 1. The second dive's map: kept, one copy, whole
say("the second dive's map (Workspace.PortalAreas: KEPT)")
local areasFolders = 0
for _, c in workspace:GetChildren() do
	if c.Name == "PortalAreas" then
		areasFolders += 1
	end
end
local areas = workspace:FindFirstChild("PortalAreas")
local second = areas and areas:FindFirstChild("SecondDive")
local copies = 0
if areas then
	for _, c in areas:GetChildren() do
		if c.Name == "SecondDive" then
			copies += 1
		end
	end
end
if areasFolders ~= 1 or copies ~= 1 or not second then
	problem(
		string.format(
			"Workspace.PortalAreas x%d, SecondDive x%d: load the map once (tools/studio/areas/second/*.luau in order, its 00_start clears the old)",
			areasFolders,
			copies
		)
	)
else
	local parts = 0
	for _, d in second:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local dive = second:FindFirstChild("Dive")
	local lane = second:FindFirstChild("Lane")
	local props = lane and lane:FindFirstChild("Props")
	local path = dive and dive:GetAttribute("Path")
	if not dive or type(path) ~= "string" or not lane or not props then
		problem("PortalAreas.SecondDive has no Dive (with its Path) or no Lane.Props: reload the map")
	elseif math.abs(parts - 52824) > 2000 then
		problem(
			string.format(
				"PortalAreas.SecondDive has %d parts, the loader's check expects 52,824: reload the map (or say why)",
				parts
			)
		)
	else
		good(
			string.format(
				"PortalAreas.SecondDive, one copy, %d parts (52,824 expected), %d land markers, %d props",
				parts,
				#dive:GetChildren(),
				#props:GetChildren()
			)
		)
	end
end
local main = workspace:FindFirstChild("ClaudeBlockout")
if not main then
	problem("no Workspace.ClaudeBlockout (the main map)")
end

----------------------------------------------------------------------------------------------------------------------
-- 2. The water: the combined bake (both dives), one WaterLook
say("the water (the combined bake: SECOND=1, update2-release's tools/studio/greybox/98_water.luau)")
local surface = main and main:FindFirstChild("Surface")
local looks = {}
if surface then
	for _, c in surface:GetChildren() do
		if c.Name == "WaterLook" then
			table.insert(looks, c)
		end
	end
end
if #looks ~= 1 then
	problem(
		string.format(
			"%d WaterLook scripts in ClaudeBlockout.Surface: run update2-release's greybox/98_water.luau",
			#looks
		)
	)
else
	local look = looks[1] :: any
	local source: string = look.Source
	-- the second dive's first land starts at s 999,000 in the combined bake's zones, nowhere in the main one's
	if string.find(source, "{ 999000,", 1, true) then
		good(string.format("WaterLook is the combined bake (%d characters; 103,730 at 2026-12-07)", #source))
	else
		problem(
			string.format(
				"WaterLook is main's water only (%d characters): the second dive would ship with no haze; run update2-release's greybox/98_water.luau",
				#source
			)
		)
	end
	if not surface:FindFirstChild("WaterKit") then
		problem("no ClaudeBlockout.Surface.WaterKit (the water's mesh): run 98_water.luau again")
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 3. The place's Config is the branch's: read as text (requiring it in Studio would take the Studio switches)
say("Config in the place (as text)")
local shared = ReplicatedStorage:FindFirstChild("Shared")
local configScript = shared and shared:FindFirstChild("Config")
if not configScript or not configScript:IsA("ModuleScript") then
	problem("no ReplicatedStorage.Shared.Config: is the code synced?")
else
	local text = configScript.Source
	local function firstOn(head: string): string?
		local at = string.find(text, head, 1, true)
		if not at then
			return nil
		end
		return string.match(text, "\n%s*On = (%-?%d+)", at)
	end
	local sd, portal, admin =
		firstOn("Config.SecondDive = {"), firstOn("Config.Portal = {"), firstOn("Config.Admin = {")
	local users = string.match(text, "Config%.Admin = {.-\n%s*Users = (%b{})")
	if sd == "1" and portal == "1" then
		good("SecondDive.On 1 and Portal.On 1 in the file (update2-release)")
	else
		problem(
			string.format(
				"SecondDive.On %s, Portal.On %s in the place's Config: sync update2-release, not main",
				tostring(sd),
				tostring(portal)
			)
		)
	end
	if admin == "0" and users == "{}" then
		good("Admin.On 0 and no Admin.Users in the file: no panel and no remote for anyone live")
	else
		problem(
			string.format(
				"Admin.On %s, Users %s in the place's Config: the admin panel must be off",
				tostring(admin),
				tostring(users)
			)
		)
	end
	if string.find(text, "IsStudio()", 1, true) and string.find(text, 'GetAttribute("TestRich") == 1', 1, true) then
		good("the rich start is still behind IsStudio in the file")
	else
		problem("Config's TestRich gate is not the one in the repo: sync update2-release")
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 4. No admin panel for a normal player
say("the admin panel")
local services = ServerScriptService:FindFirstChild("Server")
local adminService = services
	and services:FindFirstChild("Services")
	and services.Services:FindFirstChild("AdminService")
if adminService and adminService:IsA("ModuleScript") then
	local s = adminService.Source
	if
		string.find(s, "function AdminService.Init()\n\tif Config.Admin.On == 0 then\n\t\treturn", 1, true)
		and string.find(s, "function AdminService.Start()\n\tif Config.Admin.On == 0 then\n\t\treturn", 1, true)
	then
		good("AdminService makes no remote and marks no player while Admin.On is 0")
	else
		problem("AdminService is not the repo's (its Admin.On 0 stop is missing): sync update2-release")
	end
else
	problem("no ServerScriptService.Server.Services.AdminService: is the code synced?")
end
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
local readyAdmin = remotes and remotes:FindFirstChild("Admin")
if readyAdmin then
	did("destroy a ready-made ReplicatedStorage.Remotes.Admin (" .. readyAdmin.ClassName .. ")")
	if not CHECK then
		readyAdmin:Destroy()
	end
else
	good("no ready-made Remotes.Admin")
end
for _, root in { game:GetService("StarterGui"), game:GetService("StarterPlayer") } do
	for _, d in root:GetDescendants() do
		if string.find(string.lower(d.Name), "admin", 1, true) and not d:IsA("LuaSourceContainer") then
			problem("an admin-looking thing in " .. d:GetFullName() .. " (" .. d.ClassName .. "): look at it")
		end
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 5. Test switches: every attribute on the four roots (the game sets none in Edit)
say("switches (attributes on Workspace, ReplicatedStorage, ServerStorage, ServerScriptService)")
local switches = 0
for _, root in { workspace, ReplicatedStorage, ServerStorage, ServerScriptService } do
	local names = {}
	for k in root:GetAttributes() do
		table.insert(names, k)
	end
	table.sort(names)
	for _, k in names do
		switches += 1
		did(string.format("clear %s.%s (was %s)", root.Name, k, tostring(root:GetAttribute(k))))
		if not CHECK then
			root:SetAttribute(k, nil)
		end
	end
end
if switches == 0 then
	good("none")
end

----------------------------------------------------------------------------------------------------------------------
-- 6. ZZ* helpers, anywhere a check puts them
say("helpers (ZZ*)")
local helpers = {}
for _, root in
	{
		workspace,
		ReplicatedStorage,
		ServerStorage,
		ServerScriptService,
		game:GetService("StarterPlayer"),
		game:GetService("StarterGui"),
		game:GetService("ReplicatedFirst"),
		game:GetService("Lighting"),
		game:GetService("StarterPack"),
		game:GetService("SoundService"),
	}
do
	for _, d in root:GetDescendants() do
		if string.sub(d.Name, 1, 2) == "ZZ" then
			table.insert(helpers, d)
		end
	end
end
for _, d in helpers do
	if d.Parent then -- (one may be inside another)
		did("destroy " .. d:GetFullName() .. " (" .. d.ClassName .. ")")
		if not CHECK then
			d:Destroy()
		end
	end
end
if #helpers == 0 then
	good("none")
end

----------------------------------------------------------------------------------------------------------------------
-- 7. The Index lighthouse (Hugo, 2026-12-07: "Remove Index lighthouse"; x2)
say("Dock.Stations.Index (removed by Hugo)")
local dock = main and main:FindFirstChild("Dock")
local stations = dock and dock:FindFirstChild("Stations")
local index = stations and stations:FindFirstChild("Index")
local backup = ServerStorage:FindFirstChild("HandMapBackup")
if index then
	did("move Stations.Index to ServerStorage.HandMapBackup (Fuse and the rest untouched)")
	if not CHECK then
		if not backup then
			backup = Instance.new("Folder")
			backup.Name = "HandMapBackup"
			backup.Parent = ServerStorage
		end
		index.Parent = backup
	end
else
	good("not in the place")
end

----------------------------------------------------------------------------------------------------------------------
-- 8. ServerStorage: what is left there
say("ServerStorage")
for _, c in ServerStorage:GetChildren() do
	if c.Name == "HandMapBackup" then
		local scripts = 0
		for _, d in c:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				scripts += 1
			end
		end
		if BACKUP == "drop" and scripts == 0 then
			did(string.format("delete HandMapBackup (%d children, no scripts)", #c:GetChildren()))
			if not CHECK then
				c:Destroy()
			end
		elseif BACKUP == "drop" then
			problem(string.format("HandMapBackup holds %d script(s): not deleted; look at it", scripts))
		else
			good(
				string.format(
					'HandMapBackup kept (%d children, %d scripts; server only, in v54, v94, v114; BACKUP="drop" deletes it)',
					#c:GetChildren(),
					scripts
				)
			)
		end
	elseif c.Name == "__Rojo_SessionLock" then
		problem("__Rojo_SessionLock: disconnect Rojo (the plugin's Disconnect) before the save and the publish")
	elseif string.sub(c.Name, 1, 2) ~= "ZZ" then
		problem("ServerStorage." .. c.Name .. " (" .. c.ClassName .. "): not known; look at it")
	end
end

----------------------------------------------------------------------------------------------------------------------
-- 9. Things to know (no change)
say("to know")
say("  info     StreamingEnabled " .. tostring(workspace.StreamingEnabled) .. " (live v114: false)")
say("  info     FallenPartsDestroyHeight " .. workspace.FallenPartsDestroyHeight .. " (the dives need -20000)")
if workspace.FallenPartsDestroyHeight > -10000 then
	problem(
		"FallenPartsDestroyHeight above -10,000: the deep lands' fish would be destroyed (the map's 00_start sets -20000)"
	)
end

say(
	string.format(
		"PREPUBLISH %s: %d problem(s), %d change(s) %s",
		if problems == 0 then "READY" else "NOT READY",
		problems,
		changed,
		if CHECK then "to make (CHECK=false makes them)" else "made (not saved: Hugo saves)"
	)
)
return table.concat(lines, "\n")
