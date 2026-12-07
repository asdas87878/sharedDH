-- The portal can't be skipped by a client (NULLROOM u1, 2026-12-07, branch update2-release). A client moves its own
-- character, so before this a client could put itself at x -12,000 (the second dive, lands 11-15) and BestService
-- raised its best depth and the boards, and it could ask "PortalStream" from anywhere. Now:
--   BestService counts the second dive only after the server itself has seen the player at the portal this session
--     (in the water within Config.Portal.SeenNear of the hole in lap Portal.Lap), or the admin land button sent them;
--   PortalService takes "PortalStream" only from a player at the portal or already in the second dive, once per Again.
-- It runs the real BestService and PortalService from a built place with stand-ins for Players, Net and FishService,
-- the main dive's fallback lands and the second dive's five from its loader (tools/studio/areas/second/00_start.luau).
-- Positive checks first (a ride counts, the portal unlocks it), so "nothing moved" can't pass by counting nothing.
-- usage, from the repo: rojo build -o $TMPDIR/place.rbxl && lune run tools/portal/pass_test.luau $TMPDIR/place.rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Harness = require("../index/harness")

local Vector3 = roblox.Vector3
local CFrame = roblox.CFrame
local ok, done = Harness.tally()

local world = Harness.open(process.args[1] or "place.rbxl")
world.services.RunService = {
	IsStudio = function()
		return false
	end,
}
world.services.HttpService = {
	JSONDecode = function(_, s: string)
		return serde.decode("json", s)
	end,
	JSONEncode = function(_, t: any)
		return serde.encode("json", t)
	end,
}
local noSignal = {
	Connect = function() end,
	Wait = function() end,
}
local players: { any } = {}
world.services.Players = {
	PlayerRemoving = noSignal,
	PlayerAdded = noSignal,
	GetPlayers = function()
		return players
	end,
}

local Config = world.require(world.find("ReplicatedStorage.Shared.Config"))
local Zones = world.require(world.find("ReplicatedStorage.Shared.Zones"))
local Dives = world.require(world.find("ReplicatedStorage.Shared.Dives"))
local Endless = world.require(world.find("ReplicatedStorage.Shared.Endless"))
ok("the branch's file: the second dive and the portal on", Config.SecondDive.On == 1 and Config.Portal.On == 1)

-- the lands: the main dive's fallback ten, then the second dive's five as Studio gets them
local start = fs.readFile("tools/studio/areas/second/00_start.luau")
local landsJson = string.match(start, "HttpService:JSONDecode%(%[==%[(.-)%]==%]%)")
assert(landsJson, "the second dive's 00_start changed shape: update this check")
local second = {}
local held: any = nil -- (Config.SecondDive.Merge: a marker joined to the land after it, as Zones.discoverSecond does)
for _, land in serde.decode("json", landsJson) do
	local a, b = Vector3.new(land.A[1], land.A[2], land.A[3]), Vector3.new(land.B[1], land.B[2], land.B[3])
	if held then
		a, held = held, nil
	end
	if Config.SecondDive.Merge[string.upper(land.ZoneName)] then
		held = a
		continue
	end
	local mid = (a + b) / 2
	table.insert(second, {
		Index = 0,
		Name = land.ZoneName,
		Metres = 0,
		NextMetres = 0,
		Frame = CFrame.lookAt(mid, mid - (b - a).Unit),
		Length = (b - a).Magnitude,
		Width = land.Width,
		Dive = 2,
	})
end
local all = Zones.join(Zones.fallback(), second)
ok("fifteen lands, 11-15 in the second dive", #all == 15 and all[11].Dive == 2 and all[10].Dive == 1, #all)
local json = Zones.encode(all)

-- Net: the zones on its folder, and the Action remote's handler kept to call
local handlers: { (any, any) -> () } = {}
world.stubs["ReplicatedStorage.Shared.Net"] = {
	Folder = {
		GetAttribute = function(_, name: string)
			return if name == "Zones" then json else nil
		end,
		GetAttributeChangedSignal = function()
			return noSignal
		end,
	},
	Action = {
		OnServerEvent = {
			Connect = function(_, f)
				table.insert(handlers, f)
			end,
		},
	},
}
world.stubs["ServerScriptService.Server.Services.Analytics"] = { deepest = function() end }
local stocked = 0
world.stubs["ServerScriptService.Server.Services.FishService"] = {
	stockFor = function()
		stocked += 1
	end,
}

-- BestService: Start reads the zones, then its loop's first wait stops it (the check calls check itself)
world.globals.task = {
	wait = function()
		error("stop", 0)
	end,
	spawn = function(f, ...)
		f(...)
	end,
}
local BestService = world.require(world.find("ServerScriptService.Server.Services.BestService"))
local started, why = pcall(BestService.Start)
ok("BestService started (read the zones)", not started and why == "stop", why)

local function player(name: string)
	local attrs: { [string]: any } = { State = "Riding" }
	local root = {
		Position = Vector3.zero,
		IsA = function(_, class: string)
			return class == "BasePart"
		end,
	}
	local p = {
		Name = name,
		Root = root,
		GetAttribute = function(_, k: string)
			return attrs[k]
		end,
		SetAttribute = function(_, k: string, v: any)
			attrs[k] = v
		end,
		RequestStreamAroundAsync = function() end,
	}
	p.Character = {
		FindFirstChild = function(_, n: string)
			return if n == "HumanoidRootPart" then root else nil
		end,
	}
	return p
end
local function at(p: any, position: Vector3)
	p.Root.Position = position
	BestService.check(p)
end
local function best(p: any): number
	return p:GetAttribute("BestMetres") or 0
end

-- where things are
local function inLand(index: number, along: number): Vector3
	local z = all[index]
	return Zones.point(z, 0, 20, (along - 0.5) * z.Length)
end
local landing = Config.Portal.To.Position
local deep15 = inLand(15, 0.5)
ok("x -12,000 is the second dive", Dives.of(landing) == 2 and Dives.of(deep15) == 2)
local portal = BestService.portalAt()

-- the server's portal is the one the client builds (PortalController/Build, the same sums)
local Build = world.require(world.find("StarterPlayer.StarterPlayerScripts.Client.Controllers.PortalController.Build"))
local built = Build.centre(Build.site(Endless.shift(), Config.Portal.Lap)).Position
ok(
	"Config.Portal.Site is Build's hole, lap Portal.Lap (the server and the client agree where the portal is)",
	(built - portal).Magnitude < 1,
	string.format("server %s, client %s", tostring(portal), tostring(built))
)
ok("the portal stands in the main dive", Dives.of(portal) == 1)

-- 1. a ride in the main dive counts (the positive control)
local ann = player("Ann")
at(ann, inLand(3, 0.2))
at(ann, inLand(3, 0.4))
local three = best(ann)
ok("a ride in land 3 raises the best", three > 0, three)

-- 2. THE SPOOF: straight to x -12,000 (land 11's landing, then land 15) without the portal: nothing moves
local cheat = player("Cheat")
at(cheat, inLand(2, 0.5))
local before = best(cheat)
at(cheat, landing)
at(cheat, landing + Vector3.new(0, -50, 20))
at(cheat, deep15)
at(cheat, deep15 + Vector3.new(0, -10, 30))
ok(
	"a client teleport to x -12,000 moves neither BestMetres nor BestLands",
	best(cheat) == before and (cheat:GetAttribute("BestLands") or 0) < 10,
	string.format("%s -> %s, lands %s", before, best(cheat), tostring(cheat:GetAttribute("BestLands")))
)
ok("nor marks it through the portal", not BestService.passed(cheat))

-- 3. seen at the portal (riding through it, lap 2): from then on the second dive counts
local bo = player("Bo")
at(bo, portal + Vector3.new(0, 0, -900))
ok("riding up to the portal marks it seen", BestService.passed(bo))
at(bo, landing)
at(bo, landing + Vector3.new(0, -20, 40))
local eleven = best(bo)
ok("then the landing counts (land 11's depth)", eleven >= Config.SecondDive.MetresAdd, eleven)
ok("and its lands are past the tenth", (bo:GetAttribute("BestLands") or 0) >= 10, bo:GetAttribute("BestLands"))
-- (on down the dive a land at a time, as a fish swims: each check under a land on)
for land = 11, 15 do
	for _, along in { 0.1, 0.4, 0.7, 0.95 } do
		at(bo, inLand(land, along))
	end
end
ok("riding on down to land 15 counts", best(bo) > eleven and (bo:GetAttribute("BestLands") or 0) >= 14, best(bo))

-- 4. far from the portal in the main dive is not the portal
local cy = player("Cy")
at(cy, portal + Vector3.new(0, 0, -(Config.Portal.SeenNear + 200)))
ok("just beyond SeenNear of the portal: not seen", not BestService.passed(cy))
at(cy, inLand(10, 0.5))
ok("the Underworld itself: not seen", not BestService.passed(cy))

-- 5. Studio's admin land button: the server sent them, so it counts
local dee = player("Dee")
BestService.pass(dee)
at(dee, landing)
at(dee, landing + Vector3.new(0, -20, 40))
ok("sent by the admin land button: the second dive counts", best(dee) >= Config.SecondDive.MetresAdd, best(dee))

-- 6. not in the water: nothing is seen, nothing counts
local eve = player("Eve")
eve:SetAttribute("State", "Dock")
at(eve, portal)
ok("on the dock (State Dock) at the portal's place: not seen", not BestService.passed(eve))

-- PortalService: "PortalStream" only at the portal or in the second dive, once per Again
local PortalService = world.require(world.find("ServerScriptService.Server.Services.PortalService"))
PortalService.Start()
ok("PortalService listens on Net.Action", #handlers == 1)
local function ask(p: any, position: Vector3): boolean
	p.Root.Position = position
	local was = stocked
	handlers[1](p, "PortalStream")
	return stocked > was
end
local fay = player("Fay")
ok("asked from the dock's lands (land 1): refused", not ask(fay, inLand(1, 0.5)))
ok("asked from the Underworld far from the portal: refused", not ask(fay, inLand(10, 0.5)))
ok("asked at the portal: the landing is stocked", ask(fay, portal + Vector3.new(0, 0, -400)))
ok("asked again within Portal.Again: refused", not ask(fay, portal + Vector3.new(0, 0, -300)))
local gus = player("Gus")
ok("asked from inside the second dive: taken", ask(gus, landing))
local hal = player("Hal")
hal.Character = nil
ok("asked with no character: refused", not ask(hal, portal))
handlers[1](player("Ivy"), "SomethingElse")
ok("other actions untouched", true)

done()
