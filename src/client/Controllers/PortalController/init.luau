--!strict
-- The Underworld's end portal and the way through it (Config.Portal; docs/design/portal.md). All on our own machine.
--
-- The portal: B, the coral and bone arch round a deep swirl (./Build). Built a few parts a frame once the camera comes
-- within Portal.BuildAt of it, in the world only while the camera is within Portal.Near (the Underworld's fog is whole
-- before that), turned by one BulkMoveTo a frame. It stands at lap Portal.Lap's copy of the Underworld's first neck.
--
-- The way through (Hugo, 2026-12-06: "When entering the portal your vision should get slowly faded to a light orange
-- while the camera slowly starts shaking more and more, until you pop out at the next area where the camera shakes for
-- a last time as the light fades out"):
--   Pull  from Portal.Lead seconds before the dam's face (anywhere across the canyon it closes), the screen fills with
--         light orange and the world turns warm under it, and a rumble grows with it (Shake.Presets.PortalPull), on the
--         clock: Portal.Least to Portal.Pull seconds, all orange as we reach the face. Turned away early, it fades back.
--   Hold  all orange: the cut waits for a hop to land (the hop's own controller holds where we are) and, in a place that
--         streams, for the ground where we come out; never longer than Portal.HoldMost.
--   Cut   the fish we ride (we hold it, and we are welded to it), or we ourselves floating, carried to where we come out,
--         with our heading and speed, and the camera with us (RideController.carry).
--   Out   one last shake (PortalPop) as the orange fades, over Portal.FadeOut.
-- With the player's Reduced Motion setting on, nothing shakes; the orange is the same. Shake.Amount and the phone's
-- share (Shake.Touch) apply as to every shake.
-- The server is told nothing: our machine moves the fish we ride as it always does. Its speed check (Ride.SpeedSlack)
-- warns once for the jump. Where we come out until land 11 is built (Portal.To nil): the same place two laps back.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Endless = require(ReplicatedStorage.Shared.Endless)
local Net = require(ReplicatedStorage.Shared.Net)
local Shake = require(script.Parent.Parent.Lib.Shake)
local State = require(script.Parent.Parent.Lib.State)
local RideController = require(script.Parent.RideController)
local Build = require(script.Build)

local PortalController = {}

type Phase = "Idle" | "Pull" | "Hold" | "Out"

local built: Build.Built? = nil
local building: thread? = nil
local folder: Folder? = nil
local clock0 = os.clock()

local phase: Phase = "Idle"
local began = 0 -- os.clock() the phase began
local length = 2 -- the pull's own length, seconds
local d0 = 1 -- how far before the face we were as it began, studs
local shown = 0 -- how much orange is on the screen now (0 to 1)
local fadeFrom = 0 -- the orange as the fade out began
local forced = false -- the pull was started by a check (pullNow): by the clock only
-- coming out: the frames just after the cut can be long (the place we come out at drawn, the map's laps moved); the
-- orange stays whole through them, and the fade and the shake begin on the first calm frame
local settling = false
local settleSince = 0
local outT = 0 -- the fade's own time, seconds: each frame counts at most CALM
local lastStep = os.clock()
local cutFrame = false -- this frame carried us (left out of the step's cost)
local CALM = 0.05 -- a frame this short or shorter is calm (a phone at 30 a second is)
local SETTLE_MOST = 0.6 -- held whole at most this long after the cut, seconds
local readyAt = 0 -- not again before this os.clock()

local gui: ScreenGui? = nil
local veil: Frame? = nil
local warm: ColorCorrectionEffect? = nil

-- For the checks (tools/studio/portal_check.luau): what happened, and when
-- (StepMean and StepMost: this controller's own work a frame, ms, while the portal is in the world)
PortalController.Stats = {
	Pulls = 0,
	Cuts = 0,
	Cancels = 0,
	LastPull = 0,
	LastHold = 0,
	Carried = Vector3.zero,
	StepMean = 0,
	StepMost = 0,
}

local function cfg()
	return Config.Portal
end

local function ensureGui()
	if gui and gui.Parent then
		return
	end
	local player = Players.LocalPlayer
	local g = Instance.new("ScreenGui")
	g.Name = "PortalVeil"
	g.IgnoreGuiInset = true
	g.ScreenInsets = Enum.ScreenInsets.None -- (over a phone's notch and bars too)
	g.ResetOnSpawn = false
	g.DisplayOrder = 55 -- over the HUD and its black (40)
	g.Enabled = false
	local f = Instance.new("Frame")
	f.Name = "Veil"
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundTransparency = 1
	f.Active = false
	f.Parent = g
	g.Parent = player:WaitForChild("PlayerGui")
	gui, veil = g, f
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = "PortalWarm"
	c.Enabled = false
	c.Parent = Lighting
	warm = c
end

-- The orange on the screen, and the warmth under it
local function paint(alpha: number)
	shown = alpha
	local c = cfg()
	if alpha <= 0.001 then
		if gui then
			gui.Enabled = false
		end
		if warm then
			warm.Enabled = false
		end
		return
	end
	ensureGui()
	local g, f, w = gui :: ScreenGui, veil :: Frame, warm :: ColorCorrectionEffect
	g.Enabled = true
	f.BackgroundColor3 = c.Colour
	f.BackgroundTransparency = 1 - alpha
	w.Enabled = true
	w.TintColor = Color3.new(1, 1, 1):Lerp(c.Tint, math.min(alpha * 1.5, 1))
	w.Brightness = 0.12 * alpha
	w.Saturation = -0.15 * alpha
end

local function motion(): number
	return if GuiService.ReducedMotionEnabled then 0 else 1
end

-- The site's frame and the canyon, from the numbers (no rays: the map's parts here may stand in another lap on our
-- screen, and in a place that streams may not be here yet)
local function site(): Build.Site
	return Build.site(Endless.shift(), cfg().Lap)
end

local function lapsOk(): boolean
	local laps = Net.Folder:GetAttribute("EndlessLaps")
	return type(laps) == "number" and laps >= cfg().Lap
end

local function tearDown()
	if building then
		pcall(task.cancel, building)
		building = nil
	end
	if built then
		built.Model:Destroy()
		built = nil
	end
	if phase ~= "Idle" then
		phase = "Idle"
		Shake.rumble("Portal", "PortalPull", 0)
		paint(0)
	end
end

local function startBuilding()
	local c = cfg()
	building = task.spawn(function()
		local b = Build.build(
			site(),
			function()
				RunService.PreRender:Wait()
			end,
			{ Parts = c.MostParts, Moving = c.MostMoving, Lights = c.MostLights, Particles = c.MostParticles },
			c.BuildBatch
		)
		Build.weld(b)
		built = b
		building = nil
	end)
end

-- What we are on and where we are: the root of what to carry (the fish we ride, or our own character floating)
local function rider(): (PVInstance?, BasePart?)
	local character, root = State.character()
	if not character or not root then
		return nil, nil
	end
	local fish = State.Fish
	if State.Mode == "Riding" and fish and fish.Parent and fish.PrimaryPart then
		return fish, fish.PrimaryPart
	end
	return character, root
end

local function inWater(): boolean
	local m = State.Mode
	return m == "Riding" or m == "Jumping" or m == "Free"
end

-- Where we come out: the move (by, turn about `at`), from a place `at` going `heading` (a flat way)
local function destination(at: Vector3, heading: Vector3): (Vector3, number)
	local to = cfg().To
	if to then
		local want = Vector3.new(to.LookVector.X, 0, to.LookVector.Z)
		local turn = 0
		if want.Magnitude > 0.01 and heading.Magnitude > 0.01 then
			turn = math.atan2(-want.X, -want.Z) - math.atan2(-heading.X, -heading.Z)
		end
		return to.Position - at, turn
	end
	-- (the stand-in: the same place two laps back, lap 0's copy of the neck)
	return -Endless.shift() * cfg().Lap, 0
end

local function clearTrails(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("Trail") then
			d:Clear()
		end
	end
end

-- The cut: carried to where we come out
local function cut(): boolean
	local thing, root = rider()
	if not thing or not root then
		return false
	end
	local at = root.Position
	local v = root.AssemblyLinearVelocity
	local by, turn = destination(at, Vector3.new(v.X, 0, v.Z))
	local move = CFrame.new(at + by) * CFrame.Angles(0, turn, 0) * CFrame.new(-at)
	thing:PivotTo(move * thing:GetPivot())
	if turn ~= 0 then
		root.AssemblyLinearVelocity = CFrame.Angles(0, turn, 0) * v
	end
	RideController.carry(by, turn, at)
	clearTrails(thing)
	local character = State.Player.Character
	if character and character ~= thing then
		clearTrails(character)
	end
	local stats = PortalController.Stats
	stats.Cuts += 1
	stats.Carried = by
	cutFrame = true
	return true
end

-- The ground where we come out is here (a place that streams sends it as it can; the stand-in's is always here)
-- The place we come out at is far from the portal, and the server streams the map round where the character is: so
-- as the pull begins the server is asked to send that place too (Services/PortalService), or the hold waits it out
-- (HoldMost) and the cut lands in nothing
local function askStream()
	if cfg().To then
		Net.Action:FireServer("PortalStream")
	end
end

local function landed(): boolean
	local to = cfg().To
	if not to or not workspace.StreamingEnabled then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = State.Player.Character
	params.FilterDescendantsInstances = if character then { character } else {}
	return workspace:Raycast(to.Position + Vector3.new(0, 50, 0), Vector3.new(0, -600, 0), params) ~= nil
end

local function fadeOut(afterCut: boolean)
	phase = "Out"
	began = os.clock()
	fadeFrom = shown
	outT = 0
	settling = afterCut
	settleSince = os.clock()
	Shake.rumble("Portal", "PortalPull", 0)
end

local function step()
	local c = cfg()
	-- (in Studio a check switches it on with Workspace's "PortalOn" 1, as Services/PortalService reads it: g2)
	local on = c.On == 1 or (RunService:IsStudio() and workspace:GetAttribute("PortalOn") == 1)
	if not on or not lapsOk() then
		if built or building or phase ~= "Idle" then
			tearDown()
		end
		return
	end
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local s = if built then built.Centre.Position else site().Base.Position
	local far = (eye - s).Magnitude
	if not built and not building and far < c.BuildAt then
		startBuilding()
	end
	local b = built
	if b then
		if far < c.Near then
			if not folder or not folder.Parent then
				local f = Instance.new("Folder")
				f.Name = "Portal"
				f.Parent = workspace
				folder = f
			end
			if b.Model.Parent ~= folder then
				b.Model.Parent = folder
			end
			Build.pose(b, os.clock() - clock0, function(parts, goals)
				workspace:BulkMoveTo(parts, goals, Enum.BulkMoveMode.FireCFrameChanged)
			end)
		elseif b.Model.Parent and far >= c.Near + (c.Leave or 150) then
			b.Model.Parent = nil
		end
	end

	local now = os.clock()
	local dt = now - lastStep
	lastStep = now
	local stats = PortalController.Stats
	if phase == "Idle" then
		if not b or now < readyAt or not inWater() or State.dying() or State.SubAloft then
			return
		end
		local _, root = rider()
		if not root then
			return
		end
		local d = Build.face(b, root.Position)
		if d < -30 or d > 1500 or not Build.across(b, root.Position) then
			return
		end
		local toward = root.AssemblyLinearVelocity:Dot(b.Centre.LookVector)
		if d <= c.Close or (toward > 5 and d / toward <= c.Lead) then
			phase = "Pull"
			began = now
			d0 = math.max(d, 1)
			forced = false
			length = math.clamp(if toward > 5 then d / toward else c.Pull, c.Least, c.Pull)
			stats.Pulls += 1
			askStream()
		end
	elseif phase == "Pull" then
		local _, root = rider()
		local u = math.clamp((now - began) / length, 0, 1)
		if root and b and not forced then
			local d = Build.face(b, root.Position)
			u = math.max(u, math.clamp(1 - d / d0, 0, 1))
			local toward = root.AssemblyLinearVelocity:Dot(b.Centre.LookVector)
			-- turned away early: let go
			if u < c.Turned and (toward < 0 or not Build.across(b, root.Position)) then
				stats.Cancels += 1
				readyAt = now + 1
				fadeOut(false)
				return
			end
		end
		if State.dying() or State.Mode == "Dock" then
			stats.Cancels += 1
			readyAt = now + c.Again
			fadeOut(false)
			return
		end
		paint(u ^ 1.6)
		Shake.rumble("Portal", "PortalPull", (u ^ 1.5) * c.Shake * motion())
		if u >= 1 then
			stats.LastPull = now - began
			phase = "Hold"
			began = now
		end
	elseif phase == "Hold" then
		paint(1)
		Shake.rumble("Portal", "PortalPull", c.Shake * motion())
		local held = now - began
		if State.dying() or State.Mode == "Dock" then
			stats.Cancels += 1
			readyAt = now + c.Again
			fadeOut(false)
			return
		end
		local can = State.Mode == "Riding" or State.Mode == "Free"
		if (can and landed()) or held >= c.HoldMost then
			stats.LastHold = held
			-- (past the most a hop may hold us: still in the hop, it is not ours to move; we let go)
			local ok = can and cut()
			if not ok then
				stats.Cancels += 1
			end
			readyAt = now + c.Again
			fadeOut(ok)
		end
	elseif phase == "Out" then
		if settling then
			paint(fadeFrom)
			if dt <= CALM or now - settleSince >= SETTLE_MOST then
				-- (the last shake, as the fade begins: seen, not lost in a long frame)
				settling = false
				Shake.play("PortalPop", c.PopShake * motion())
			end
			return
		end
		outT += math.min(dt, CALM)
		local u = math.clamp(outT / math.max(c.FadeOut, 0.01), 0, 1)
		-- (eased: the orange lifts quickly at first, then lingers a moment as it clears)
		paint(fadeFrom * (1 - u) ^ 1.7)
		if u >= 1 then
			phase = "Idle"
			paint(0)
		end
	end
end

-- For the checks: start the pull now, wherever we are (the cut takes us where it would from the portal)
function PortalController.pullNow()
	if phase == "Idle" then
		phase = "Pull"
		began = os.clock()
		d0 = 1
		forced = true
		length = cfg().Pull
		PortalController.Stats.Pulls += 1
		askStream()
	end
end

function PortalController.phase(): string
	return phase
end

function PortalController.built(): Build.Built?
	return built
end

function PortalController.Start()
	RunService.PreRender:Connect(function()
		local t0 = os.clock()
		cutFrame = false
		step()
		if built and built.Model.Parent and not cutFrame then
			local ms = (os.clock() - t0) * 1000
			local stats = PortalController.Stats
			stats.StepMean += (ms - stats.StepMean) * 0.05
			stats.StepMost = math.max(stats.StepMost, ms)
		end
	end)
end

return PortalController
