--!strict
-- The first minutes, on our own screen (docs/design/first-minutes.md): what the lesson's step (the server's "Lesson"
-- attribute, LessonService) shows. Each step names one place or one button, and nothing that another sign, ring or line of
-- the game already says. On the dock one line, the game's own (UI/DockNotes, where "GO TO YOUR TANK TO DEPOSIT" is), and
-- the pointer (UI/LessonPointer, in the world); in the water only the hop button's words and arrow (UI/LessonPrompt); in
-- the tank's window a ring round PUT ALL IN.
-- (The dock's line only after a respawn, for a couple of seconds: Hugo, 2026-11-25, Config.DockLine. The words of a step that
-- begins between two respawns wait for the next one; the pointer, the arrow and the rings show through, as they did.)
--   Dive     on the dock, nothing caught   DIVE IN AND CATCH A FISH                  the strip
--   First    floating, nothing caught      HOP ON A FISH                             the hop button
--   Hop      the first fish is theirs      HOP TO THE NEXT FISH                      the hop button
--   Run      the rest of that dive         nothing
--   Deposit  home with a catch             the game's caption, or CLICK YOUR TANK    the tank, then PUT ALL IN
--   Train    the first fish is in          RIDE YOUR SEAHORSE TO HOLD STRONGER FISH  the seahorse
--   Again    ridden                        nothing while the first Index reward waits, then
--                                          DIVE IN AGAIN                             the strip
-- While the server's "LessonHold" is on (the first fish is still to come) the lock takes only a fish we can hold
-- (Lock.Allow), and there is no hop off a fish: the press is dropped here, before JumpController has it, and
-- the server refuses it too.
-- With no "Lesson" attribute (Config.Lesson.On 0, or the lesson is over) nothing here is built or runs each frame.
-- Between dives (NULLROOM lessons, 2026-11-30): the server's "LessonTip" (LessonService, one at a time, only while it can be
-- done now) is drawn the same way: the words on UI/LessonTip with its SKIP (Action "LessonSkip", name), the arrow and the
-- trail to the stall, sign or tank, and a ring round the one button to press once its window is open:
--   Tank      OPEN YOUR TANK TO PUT YOUR FISH IN       the tank; near it CLICK (TAP) YOUR TANK; open, PUT ALL IN ringed
--   Sell      SELL A FISH AT THE SELL STALL            the stall's ring; open, PICK A FISH, THEN PRESS SELL, SELL ringed
--   Aura      BUY AN AURA AT THE AURA STALL            the stall's ring; open, the next aura's cash button ringed
--   Seahorse  UPGRADE YOUR SEAHORSE AT ITS SIGN        its sign; in front of it, CLICK (TAP) THE PRICE
--   Pen       UPGRADE YOUR TANK AT ITS SIGN            the tank's sign; the same
--   Sub       BUY (or EQUIP) A SUBMARINE AT THE STAND  the stand's ring; open, that sub's button ringed
-- It waits (and comes back by itself) for the dive, a death, the end of a dive, a seahorse or tank ride, any window that
-- is not its own, and the Index's first reward (its own arrow says that, alone).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Actions = require(script.Parent.Parent.Lib.Actions)
local Lock = require(script.Parent.Parent.Lib.Lock)
local RideSlot = require(script.Parent.Parent.Lib.RideSlot)
local State = require(script.Parent.Parent.Lib.State)
local Anim = require(script.Parent.Parent.UI.Anim)
local CatchShow = require(script.Parent.Parent.UI.CatchShow)
local DockNotes = require(script.Parent.Parent.UI.DockNotes)
local HopButton = require(script.Parent.Parent.UI.HopButton)
local Kit = require(script.Parent.Parent.UI.Kit)
local LessonPointer = require(script.Parent.Parent.UI.LessonPointer)
local LessonPrompt = require(script.Parent.Parent.UI.LessonPrompt)
local LessonTip = require(script.Parent.Parent.UI.LessonTip)
local Shop = require(script.Parent.Parent.UI.Shop)
local TankPanel = require(script.Parent.Parent.UI.TankPanel)

local LessonController = {}

local player = Players.LocalPlayer
local PULL_WAIT = 0.2 -- after a pull-in's touch, while the server answers (Jump.AckTime), and this much more, a press is
-- still not the next hop (seconds)

local STEP = "Lesson" -- the render step's name
local TANK_AHEAD = 8 -- the tank's trail ends this far in front of its glass, studs
local ARRIVED = 10 -- no trail this near its end, studs
local STRIP_HIGH, STRIP_LOW, STRIP_FALL = 9, 2.5, 0.13 -- the arrow's point over the strip, far and near, and the share of
-- the way there (so it never climbs the screen into the land strip as we come to it)
local STRIP_ON = 15 -- and none once we stand on it, this near its middle, studs
local TURN = 0.6 -- waking on the dock, the camera is behind us for this long under the black, seconds

local running = false
local step: string? = nil
local tip: string? = nil -- the lesson between dives offered (the server's "LessonTip")
local skipped: string? = nil -- SKIP pressed on it: hidden until the server answers
local ringed: GuiObject? = nil -- the button the tip has a ring round
local modeAt = 0
local lastMode = ""
local reeledAt = -math.huge -- the last frame we were being pulled in
local panelAt = -math.huge -- the last frame the tank's window was open (it takes a moment to close)
local endedAt = -math.huge -- the last frame the end of a dive had the screen
local wrapped = false
local hopButton: GuiObject? = nil
local putAll: GuiObject? = nil

local function holding(): boolean
	return player:GetAttribute("LessonHold") == true
end

-- A fish our first may be (Config.firstFish), by its model
local function allowed(model: Model): boolean
	local id = model:GetAttribute("FishType")
	local kind = if type(id) == "string" then Config.FishById[id] else nil
	if not kind then
		return false
	end
	local size, variant = model:GetAttribute("SizeTier"), model:GetAttribute("Variant")
	local max = player:GetAttribute("MaxOxygen")
	return Config.firstFish(
		kind,
		if type(size) == "string" then size else nil,
		if type(variant) == "string" then variant else nil,
		if type(max) == "number" then max else Config.Oxygen.StartMax
	)
end

-- The press, before the hop has it (JumpController's, put in as it starts): none off the first fish, and none kept from
-- the pull-in onto it
local function wrapJump()
	if wrapped then
		return
	end
	wrapped = true
	local jump = Actions.jump
	Actions.jump = function(): boolean
		if holding() then
			local mode = State.Mode
			local pulled = State.Reeling or os.clock() - reeledAt < Config.Jump.AckTime + PULL_WAIT
			if mode == "Riding" or (mode == "Jumping" and pulled) then
				return false
			end
		end
		return jump()
	end
end

local function dock(): Instance?
	local blockout = workspace:FindFirstChild("ClaudeBlockout")
	return blockout and blockout:FindFirstChild("Dock")
end

local function ownPlot(): Instance?
	local name = player:GetAttribute("Plot")
	local d = dock()
	local plots = d and d:FindFirstChild("Plots")
	return if plots and type(name) == "string" then plots:FindFirstChild(name) else nil
end

-- Where the pointer is: the place on the floor to walk to, what the arrow's point is over, and the most times larger the
-- arrow gets with the distance
type Place = { To: Vector3, Over: Vector3?, Most: number }

local strip: BasePart? = nil -- (found once: the dock holds a lot)
local stripLookAt = 0

local function stripPlace(feet: Vector3?): Place?
	local found = strip
	if not (found and found:IsDescendantOf(workspace)) then
		found = nil
		if os.clock() >= stripLookAt then
			stripLookAt = os.clock() + 1
			local d = dock()
			local part = d and d:FindFirstChild("StartStrip", true)
			found = if part and part:IsA("BasePart") then part else nil
		end
		strip = found
	end
	if not found then
		return nil
	end
	local top = found.Position + Vector3.new(0, found.Size.Y / 2, 0)
	local gap = if feet then ((top - feet) * Vector3.new(1, 0, 1)).Magnitude else math.huge
	local high = math.clamp(gap * STRIP_FALL, STRIP_LOW, STRIP_HIGH)
	return { To = top, Over = if gap > STRIP_ON then top + Vector3.new(0, high, 0) else nil, Most = 2.4 }
end

local function tankWater(): BasePart?
	local plot = ownPlot()
	local water = plot and plot:FindFirstChild("TankWater")
	return if water and water:IsA("BasePart") then water else nil
end

-- (in front of the tank, where a player wakes with a catch: AquariumService's frontOf; the arrow over the tank's own
-- board, not over its roof, which is off the top of the screen from there)
local function tankPlace(): Place?
	local water = tankWater()
	local plot = ownPlot()
	if not (water and plot) then
		return nil
	end
	local pad = plot:FindFirstChild("Pad")
	local half = water.Size / 2
	local way = water.CFrame.LookVector * Vector3.new(1, 0, 1)
	local floor = water.Position.Y - half.Y
	if pad and pad:IsA("BasePart") then
		local toPad = (pad.Position - water.Position) * Vector3.new(1, 0, 1)
		way = if toPad.Magnitude >= 1 then toPad else way
		floor = pad.Position.Y + pad.Size.Y / 2
	end
	way = way.Unit
	local face = math.abs(way:Dot(water.CFrame.RightVector)) * half.X
		+ math.abs(way:Dot(water.CFrame.LookVector)) * half.Z
	local front = water.Position + way * face
	local over = Vector3.new(front.X, water.Position.Y + half.Y + 1, front.Z)
	local board = plot:FindFirstChild("SignBoard")
	if board and board:IsA("BasePart") then
		over = board.Position + Vector3.new(0, board.Size.Y / 2 + 0.4, 0)
	end
	return { To = Vector3.new(front.X, floor, front.Z) + way * TANK_AHEAD, Over = over, Most = 1.8 }
end

-- (between the seahorse's head and the TRAIN sign over it, so it never grows)
local function trainerPlace(): Place?
	local plot = ownPlot()
	local ride = plot and plot:FindFirstChild("TrainerRide")
	if not (ride and ride:IsA("Model")) then
		return nil
	end
	local at, size = ride:GetBoundingBox()
	local up = Vector3.new(0, size.Y / 2, 0)
	return { To = at.Position - up, Over = at.Position + up + Vector3.new(0, 0.3, 0), Most = 0.8 }
end

-- A button of another screen's, by name
local function findButton(known: GuiObject?, name: string): GuiObject?
	if known and known.Parent then
		return known
	end
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local found = gui and gui:FindFirstChild(name, true)
	return if found and found:IsA("GuiObject") then found else nil
end

-- Whether we are near enough to our tank to click it
local function atTank(root: BasePart): boolean
	local water, plot = tankWater(), ownPlot()
	if not (water and plot) then
		return false
	end
	local offset = water.CFrame:PointToObjectSpace(root.Position)
	local half = water.Size / 2
	local said = plot:GetAttribute("PanelReach")
	local reach = if type(said) == "number" then said else 36
	local dx = math.max(math.abs(offset.X) - half.X, 0)
	local dz = math.max(math.abs(offset.Z) - half.Z, 0)
	return math.sqrt(dx * dx + dz * dz) <= reach
end

----------------------------------------------------------------------------------------------------------------------
-- Between dives: the lessons' places and buttons

local PAGE = { Sell = "Sell", Aura = "Auras", Sub = "Sub" } :: { [string]: string } -- the tip's own dock window
local STALL = { Sell = "Sell", Aura = "Auras", Sub = "Sub" } :: { [string]: string } -- its stall under Dock/Stations

local function attr(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- (an arrow over a stall's floor ring, lower as we come, gone once we stand on it: the window opens there)
local function stallPlace(name: string, feet: Vector3?): Place?
	local d = dock()
	local stations = d and d:FindFirstChild("Stations")
	local stall = stations and stations:FindFirstChild(name)
	local found = stall and (stall:FindFirstChild("Ring") or (if stall:IsA("Model") then stall.PrimaryPart else nil))
	local ring: BasePart? = if found and found:IsA("BasePart") then found else nil
	if not ring then
		return nil
	end
	local top = ring.Position + Vector3.new(0, ring.Size.Y / 2, 0)
	local gap = if feet then flat(top - feet).Magnitude else math.huge
	local high = math.clamp(gap * STRIP_FALL, STRIP_LOW, STRIP_HIGH)
	return {
		To = top,
		Over = if gap > ring.Size.X / 2 then top + Vector3.new(0, high, 0) else nil,
		Most = 2.4,
	}
end

-- (an upgrade sign's board on our own plot: the arrow over it, the trail to the floor in front of its written face)
local function signPlace(board: BasePart, feet: Vector3?): Place
	local front = flat(board.CFrame.LookVector)
	front = if front.Magnitude > 0.01 then front.Unit else Vector3.new(0, 0, -1)
	local at = board.Position + front * (board.Size.Z / 2 + 5)
	local floor = if feet then feet.Y else board.Position.Y - board.Size.Y / 2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { board }
	if player.Character then
		table.insert(skip, player.Character)
	end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -40, 0), params)
	if hit then
		floor = hit.Position.Y
	end
	return {
		To = Vector3.new(at.X, floor, at.Z),
		Over = board.Position + Vector3.new(0, board.Size.Y / 2 + 0.4, 0),
		Most = 1.4,
	}
end

local function ownBoard(name: string): BasePart?
	local plot = ownPlot()
	local board = plot and plot:FindFirstChild(name, true)
	return if board and board:IsA("BasePart") then board else nil
end

-- A button inside a named window of ours: window, then the path of names under it
local function windowButton(window: string, ...: string): GuiObject?
	local gui = player:FindFirstChildOfClass("PlayerGui")
	local at: Instance? = gui and gui:FindFirstChild(window, true)
	for _, name in { ... } do
		at = at and at:FindFirstChild(name, true)
	end
	return if at and at:IsA("GuiObject") and at.Visible then at else nil
end

local function ringOn(button: GuiObject?)
	if ringed and ringed ~= button then
		LessonPrompt.ring(ringed, false)
	end
	ringed = button
	if button then
		LessonPrompt.ring(button, true)
	end
end

-- What the tip says, where it points and what it rings, this frame. busy: something else has the screen
local function tipFrame(name: string, feet: Vector3?, root: BasePart?): (string?, Place?, boolean, GuiObject?)
	local touch = Kit.touch()
	local click = if touch then "*TAP*" else "*CLICK*"
	local page = Shop.Page
	if name == "Tank" then
		if TankPanel.isOpen() then
			return "PRESS *PUT ALL IN*", nil, false, findButton(nil, "PutAll")
		elseif root and atTank(root) then
			return `{click} YOUR TANK`, tankPlace(), false, nil
		end
		return "*OPEN YOUR TANK* TO PUT YOUR FISH IN", tankPlace(), true, nil
	elseif name == "Sell" then
		if page == "Sell" then
			return "*PICK* A FISH, THEN PRESS *SELL*", nil, false, windowButton("SellFish", "Foot", "Sell")
		end
		return "*SELL A FISH* AT THE SELL STALL", stallPlace(STALL.Sell, feet), true, nil
	elseif name == "Aura" then
		local next = attr("Aura") + 1
		local price = Config.Aura.Prices[next]
		local cost = if type(price) == "number" then ` FOR *{Shop.cash(price)}*` else ""
		if page == "Auras" then
			return `*BUY AN AURA*{cost}`, nil, false, windowButton("AuraShop", "Aura" .. next, "Cash")
		end
		return "*BUY AN AURA* AT THE AURA STALL", stallPlace(STALL.Aura, feet), true, nil
	elseif name == "Seahorse" or name == "Pen" then
		local board = ownBoard(if name == "Pen" then "PlotBoard" else "UpgradeBoard")
		local near = if name == "Pen" then Config.PlotUpgrades.SignNear else Config.Train.SignNear
		if not board then
			return nil, nil, false, nil
		end
		local place = signPlace(board, feet)
		if root and flat(board.Position - root.Position).Magnitude <= near - 1 then
			return `{click} THE PRICE TO UPGRADE`, place, false, nil
		end
		local what = if name == "Pen" then "*UPGRADE YOUR TANK*" else "*UPGRADE YOUR SEAHORSE*"
		return `{what} AT ITS SIGN`, place, true, nil
	elseif name == "Sub" then
		local tier = attr("SubTier")
		local equip = tier > 0 and attr("SubEquip") == 0
		local n = if equip then tier else tier + 1
		if page == "Sub" then
			local price = Config.Sub.Prices[n]
			local words = if equip
				then "*EQUIP* YOUR SUBMARINE"
				elseif Config.Sub.Free == 1 or type(price) ~= "number" then "*BUY A SUBMARINE*"
				else `*BUY A SUBMARINE* FOR *{Shop.cash(price)}*`
			return words, nil, false, windowButton("SubShop", "Sub" .. n, "Buy")
		end
		local words = if equip then "*EQUIP YOUR SUB* AT THE SUB STAND" else "*BUY A SUBMARINE* AT THE SUB STAND"
		return words, stallPlace(STALL.Sub, feet), true, nil
	end
	return nil, nil, false, nil
end

-- Whether the tip waits: in the water, dying, the end of a dive, a ride on the dock, a window not its own, or the Index's
-- first reward, which its own arrow points at
local function tipWaits(name: string, docked: boolean, now: number, character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not docked or State.dying() or not humanoid or humanoid.Health <= 0 then
		return true
	end
	if now - endedAt < 0.25 or State.FadeText ~= "" or State.Fade > 0.02 or CatchShow.showing() then
		return true
	end
	if
		player:GetAttribute("TankRide") ~= nil
		or player:GetAttribute("TrainerRide") ~= nil
		or player:GetAttribute("Training") == true
	then
		return true
	end
	local own = PAGE[name]
	if Shop.Page ~= nil and Shop.Page ~= own then
		return true
	elseif Shop.Page == nil and Anim.Windows > 0 and not (name == "Tank" and TankPanel.isOpen()) then
		return true -- (a window that is no stall's: the Offline one, say)
	end
	if name ~= "Tank" and (TankPanel.isOpen() or now - panelAt < 0.25) then
		return true
	end
	local claims = player:GetAttribute("IndexClaims")
	if
		Config.Index.On ~= 0
		and player:GetAttribute("IndexPaid") ~= true
		and type(claims) == "number"
		and claims > 0
	then
		return true
	end
	return false
end

local function skipTip()
	local name = tip
	if name and skipped ~= name then
		skipped = name
		Net.Action:FireServer("LessonSkip", name)
	end
end

local function updateTip(now: number, docked: boolean)
	local name = tip
	local character, root = State.character()
	local feet: Vector3? = nil
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		feet = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
	end
	local words: string?, place: Place?, trail: boolean, button: GuiObject? = nil, nil, false, nil
	if name and skipped ~= name and not tipWaits(name, docked, now, character) then
		words, place, trail, button = tipFrame(name, feet, root)
	end
	local to: Vector3? = nil
	if place and feet and trail then
		local gap = (place.To - feet) * Vector3.new(1, 0, 1)
		to = if gap.Magnitude > ARRIVED then place.To else nil
	end
	-- (in its own window the ring alone says it: the card would sit on the window's title, the window fills a phone)
	local own = name ~= nil and (PAGE[name] ~= nil and Shop.Page == PAGE[name] or name == "Tank" and TankPanel.isOpen())
	LessonTip.show(if own then nil else words, skipTip)
	LessonPointer.update(to, if place then place.Over else nil, if place then place.Most else 1, feet, now)
	ringOn(if words then button else nil)
end

local function update()
	local now = os.clock()
	local mode = State.Mode
	if mode ~= lastMode then
		lastMode = mode
		modeAt = now
	end
	if State.Reeling then
		reeledAt = now
	end
	local docked = mode == "Dock"
	-- (home from a dive: the black, the fail's words, then the catch screen have the screen first)
	if docked and (State.FadeText ~= "" or State.Fade > 0.02 or CatchShow.showing()) then
		endedAt = now
		-- (the dive's camera looked anywhere: we wake looking where our body does, at the strip or our tank)
		-- (the opening lesson's only: a lesson between dives leaves the camera alone)
		if step ~= nil and now - modeAt < TURN and State.Fade > 0.5 then
			local _, body = State.character()
			local camera = workspace.CurrentCamera
			if body and camera.CameraType == Enum.CameraType.Custom then
				local from = body.Position - body.CFrame.LookVector * 12 + Vector3.new(0, 5, 0)
				camera.CFrame = CFrame.lookAt(from, body.Position + Vector3.new(0, 2, 0))
			end
		end
	end
	if TankPanel.isOpen() then
		panelAt = now
	end
	if step == nil then
		updateTip(now, docked)
		return
	end
	local quiet = (docked and math.min(now - endedAt, now - panelAt) < 0.25)
		or Shop.Page ~= nil
		or State.dying()
		or player:GetAttribute("TankRide") ~= nil
	local character, root = State.character()
	local feet: Vector3? = nil
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid then
		feet = root.Position - Vector3.new(0, root.Size.Y / 2 + humanoid.HipHeight, 0)
	end
	local caught = State.Caught
	local carrying = RideSlot.count(caught) > 0 -- (not the ride fish: it stays in its own slot)

	local words: string? = nil
	local place: Place? = nil
	local trail = true
	local hop: string? = nil
	local caption: string? = nil
	local putRing = false

	local near = docked and step == "Deposit" and carrying and root ~= nil and atTank(root)
	if near then
		-- (even while the end of the dive has the screen: so the line comes up with the right words)
		caption = if Kit.touch() then "*TAP* YOUR TANK" else "*CLICK* YOUR TANK"
	end
	if docked and TankPanel.isOpen() then
		putRing = step == "Deposit"
	elseif docked and not quiet then
		if step == "Deposit" and carrying then
			place = tankPlace()
			trail = not near
		elseif carrying then
			-- (a catch in hand at any other step: the game's own caption has the line)
			words = nil
		elseif step == "Train" then
			if player:GetAttribute("Training") ~= true and player:GetAttribute("TrainerRide") == nil then
				words = "*RIDE YOUR SEAHORSE* TO HOLD STRONGER FISH"
				place = trainerPlace()
			end
		elseif step == "Again" then
			local claims = player:GetAttribute("IndexClaims")
			local paid = player:GetAttribute("IndexPaid")
			-- (the first reward waits in the Index: its button's own arrow and ring say so, alone: UI.HubButtons)
			if paid == true or type(claims) ~= "number" or claims <= 0 then
				-- (since 2026-12-02 the lesson goes on to the Coral Reef: Config.Lesson.AfterMost)
				words = if Config.Lesson.AfterMost > 0 then "*DIVE* TO THE CORAL REEF" else "*DIVE IN* AGAIN"
				place = stripPlace(feet)
			end
		elseif step == "Dive" or caught ~= nil then
			-- (or home with nothing to put in the tank, sold or the lot lost: down again)
			words = "*DIVE IN* AND CATCH A FISH"
			place = stripPlace(feet)
		end
	elseif mode == "Free" and step == "First" and now - modeAt > 0.8 and not quiet then
		hop = "*HOP* ON A FISH"
	elseif mode == "Riding" and step == "Hop" and not quiet then
		hop = "*HOP* TO THE NEXT FISH"
	end

	local to: Vector3? = nil
	if place and feet and trail then
		local gap = (place.To - feet) * Vector3.new(1, 0, 1)
		to = if gap.Magnitude > ARRIVED then place.To else nil
	end
	DockNotes.words(caption)
	DockNotes.lesson(words)
	LessonPointer.update(to, if place then place.Over else nil, if place then place.Most else 1, feet, now)

	if hop or hopButton then
		hopButton = findButton(hopButton, "HopButton")
		LessonPrompt.point(hopButton, hop)
	end
	if putRing or putAll then
		putAll = findButton(putAll, "PutAll")
		LessonPrompt.ring(putAll, putRing)
	end
	-- (no hop button on the first fish: there is nothing to press yet)
	HopButton.hold(mode == "Riding" and holding())
end

local function stop()
	if running then
		running = false
		RunService:UnbindFromRenderStep(STEP)
	end
	LessonPrompt.clear()
	LessonPointer.clear()
	LessonTip.show(nil)
	ringed = nil
	DockNotes.words(nil)
	DockNotes.lesson(nil)
	HopButton.hold(false)
end

-- The opening lesson's step or a lesson between dives: running while there is either
local function onStep()
	local value = player:GetAttribute("Lesson")
	local now: string? = if type(value) == "string" then value else nil
	local offered = player:GetAttribute("LessonTip")
	local nextTip: string? = if type(offered) == "string" then offered else nil
	if now == step and nextTip == tip then
		return
	end
	if now ~= step then
		-- (the opening lesson's own pieces off as it hands over, or the tip's as it begins)
		LessonPrompt.clear()
		DockNotes.words(nil)
		DockNotes.lesson(nil)
		HopButton.hold(false)
	end
	step = now
	if nextTip ~= tip then
		tip = nextTip
		skipped = nil
		ringOn(nil)
		LessonTip.show(nil)
	end
	if not step and not tip then
		stop()
	elseif not running then
		if step then
			wrapJump()
		end
		-- (after every camera step: the arrow turns to this frame's view)
		running = true
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, update)
	end
end

local function onHold()
	Lock.Allow = if holding() then allowed else nil
	if holding() then
		wrapJump()
	end
end

function LessonController.Start()
	player:GetAttributeChangedSignal("Lesson"):Connect(onStep)
	player:GetAttributeChangedSignal("LessonTip"):Connect(onStep)
	player:GetAttributeChangedSignal("LessonHold"):Connect(onHold)
	onStep()
	onHold()
end

return LessonController
