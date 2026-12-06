--!strict
-- Death looks (NULLROOM f2, 2026-12-06): three trial looks for losing a run, each behind its own switch in
-- Config.DeathLooks (0: none, the game exactly as before; Hugo picks). Sheet: docs/design/death-looks.md.
--   Drown  1  "Iris": out of Oxygen, a cartoon iris closes on your head, a last big bubble rises out of the hole and
--             pops, and the iris shuts just as the black comes
--   Miss   1  "Whiff": a jump that came down on nothing, a white flash, the colour drains out and a "?!" pops over
--             your head and wobbles until the black
--   Eaten  1  "Jaws": eaten (a Chomp or a Gulp, Config.Fail.Outcomes), rows of teeth come in from the screen's top and
--             bottom and snap shut at the bite, shake, chew once and hold shut until the black
-- Only ever on the victim's own screen (a ScreenGui under the black, RideBlack, and the fail words over it) and the
-- client's own Lighting: nothing in the world, nothing told to the server, so nobody else sees it and nothing the
-- server times changes (Death.DrownTime, MissTime, an outcome's Time + Fail.TakenFade: every look ends inside them).
-- It reads only what the server already sets on the player (State, DeathAt, DeathThrown, DeathLoose, DeathQuick,
-- FailKind, FailAt) and our own State.Mode; DeathController, FailController and the partner's animation hooks are not
-- touched. State.Fade and FadeText go on underneath exactly as before.
-- Studio only, for the captures (tools/studio/death_look_shots.py): workspace attributes DeathLookDrown, DeathLookMiss,
-- DeathLookEaten (a number) override the switches, and DeathClock / FailClock hold the time as they do for the drown
-- and the fail.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Ease = require(ReplicatedStorage.Shared.Ease)
local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.Parent.Lib.State)

local DeathLookController = {}

-- seconds into a Chomp and a Gulp that the jaws bite (FailController's BEATS: keep the two the same)
local BITE = { Chomp = 1.27, Gulp = 1.6 } :: { [string]: number }

local IRIS_COLOUR = Color3.fromRGB(6, 16, 38)
local IRIS_RIM = Color3.fromRGB(120, 210, 255)
local GUM = Color3.fromRGB(176, 28, 58)
local GUM_DEEP = Color3.fromRGB(96, 8, 30)
local TOOTH = Color3.fromRGB(255, 250, 236)
local TEETH = 9 -- across the screen, each jaw

-- The switch for a look: Config.DeathLooks (read live, so the sandbox and the captures can change it), a Studio
-- capture's workspace attribute over it
local function switch(name: string): number
	if RunService:IsStudio() then
		local held = workspace:GetAttribute("DeathLook" .. name)
		if type(held) == "number" then
			return held
		end
	end
	local looks = (Config :: any).DeathLooks
	local value = if type(looks) == "table" then looks[name] else nil
	return if type(value) == "number" then value else 0
end

local function heldClock(name: string): number?
	if not RunService:IsStudio() then
		return nil
	end
	local held = workspace:GetAttribute(name)
	return if type(held) == "number" and held >= 0 then held else nil
end

-- Seconds since the server's stamp `at` (workspace:GetServerTimeNow() time), or nil
local function since(at: any): number?
	if type(at) ~= "number" then
		return nil
	end
	return math.max(0, workspace:GetServerTimeNow() - at)
end

local gui: ScreenGui
local iris: Frame
local irisRim: Frame
local irisStroke: UIStroke
local irisBlack: Frame
local bubble: Frame
local flash: Frame
local sticker: TextLabel
local stickerScale: UIScale
local upper: Frame
local lower: Frame
local drain: ColorCorrectionEffect

local function circle(props: { [string]: any }, parent: Instance): Frame
	local frame = Kit.new("Frame", props, parent)
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
	return frame
end

-- One jaw: gum filling its half of the screen and more, with a row of teeth along its inner edge (squares turned 45
-- degrees, half of each showing); the lower row is offset half a tooth so the two rows meet between each other
local function jaw(top: boolean): Frame
	local frame = Kit.new("Frame", {
		Name = if top then "Upper" else "Lower",
		AnchorPoint = Vector2.new(0, if top then 1 else 0),
		Size = UDim2.fromScale(1, 0.62),
		BackgroundColor3 = GUM,
		BorderSizePixel = 0,
		Visible = false,
	}, gui)
	Kit.new("UIGradient", {
		Color = ColorSequence.new(GUM_DEEP, GUM),
		Rotation = if top then 90 else 270,
	}, frame)
	local row = Kit.new("Frame", {
		Name = "Teeth",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, if top then 1 else 0),
		Size = UDim2.fromScale(1, 0),
		BackgroundTransparency = 1,
	}, frame)
	for i = 0, TEETH do
		local x = (i + (if top then 0.5 else 0)) / TEETH
		local tooth = Kit.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0),
			Size = UDim2.fromScale(0.75 / TEETH, 0.75 / TEETH),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Rotation = 45,
			BackgroundColor3 = TOOTH,
			BorderSizePixel = 0,
		}, row)
		Kit.new("UICorner", { CornerRadius = UDim.new(0.18, 0) }, tooth)
		Kit.new("UIStroke", { Color = GUM_DEEP, Thickness = 3 }, tooth)
	end
	return frame
end

local function build()
	local playerGui = State.Player:WaitForChild("PlayerGui")
	gui = Kit.new("ScreenGui", {
		Name = "DeathLooks",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		-- (under the black, RideBlack at 15, and the fail words at 40; over the HUD at 5)
		DisplayOrder = 14,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = true,
	}, playerGui)

	-- the iris: a round hole, everything outside it the stroke (as thick as the screen is wide), a bright rim inside
	iris = circle({
		Name = "Iris",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	}, gui)
	irisStroke = Kit.new("UIStroke", { Color = IRIS_COLOUR, Thickness = 4000 }, iris)
	irisRim = circle({
		Name = "Rim",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, iris)
	Kit.new("UIStroke", { Color = IRIS_RIM, Thickness = 6 }, irisRim)
	irisBlack = Kit.new("Frame", {
		Name = "Shut",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = IRIS_COLOUR,
		BorderSizePixel = 0,
		Visible = false,
	}, gui)
	bubble = circle({
		Name = "LastBubble",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(210, 240, 255),
		BackgroundTransparency = 0.7,
		Visible = false,
		ZIndex = 2,
	}, gui)
	Kit.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 4 }, bubble)
	circle({
		Name = "Shine",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.32, 0.3),
		Size = UDim2.fromScale(0.22, 0.22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.1,
	}, bubble)

	-- the whiff: a white flash, and the "?!" over the head
	flash = Kit.new("Frame", {
		Name = "Flash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
	}, gui)
	sticker = Kit.new("TextLabel", {
		Name = "Whiff",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(220, 140),
		BackgroundTransparency = 1,
		Font = Kit.Font,
		Text = "?!",
		TextScaled = true,
		TextColor3 = Color3.fromRGB(255, 226, 60),
		Visible = false,
		ZIndex = 3,
	}, gui)
	Kit.new("UIStroke", { Color = Color3.fromRGB(40, 22, 70), Thickness = 7 }, sticker)
	stickerScale = Kit.new("UIScale", {}, sticker)

	-- the jaws
	upper = jaw(true)
	lower = jaw(false)

	drain = Instance.new("ColorCorrectionEffect")
	drain.Name = "DeathLookDrain"
	drain.Enabled = false
	drain.Parent = Lighting
end

local function hideAll()
	iris.Visible = false
	irisBlack.Visible = false
	bubble.Visible = false
	flash.Visible = false
	sticker.Visible = false
	upper.Visible = false
	lower.Visible = false
	drain.Enabled = false
end

-- Where the head is on the screen, in pixels (the middle, a little up, when it is out of sight)
local function headOnScreen(camera: Camera): Vector2
	local character = State.Player.Character
	local head = character and character:FindFirstChild("Head")
	local size = camera.ViewportSize
	if head and head:IsA("BasePart") then
		local point, onScreen = camera:WorldToViewportPoint(head.Position)
		if onScreen then
			return Vector2.new(point.X, point.Y)
		end
	end
	return Vector2.new(size.X / 2, size.Y * 0.45)
end

-- The drown's own timeline, as DeathController counts it: the seconds it lasts and when its fade begins
local function drownTimes(): (number, number)
	local c = Config.Death
	local player = State.Player
	local thrown = player:GetAttribute("DeathThrown") == true
	local loose = player:GetAttribute("DeathLoose")
	local throwT = if thrown then (if type(loose) == "number" then loose else c.Throw) else 0
	local struggle = if player:GetAttribute("DeathQuick") == true then c.MissStruggle else c.Struggle
	local total = throwT + struggle + c.Weak + c.Still
	return total, total - 0.15 - c.DrownFade
end

-- Drown 1, the iris. t: seconds into the drown
local function irisStep(t: number, camera: Camera)
	local total, fadeFrom = drownTimes()
	local size = camera.ViewportSize
	local h = size.Y
	local centre = headOnScreen(camera)
	-- (as wide as the farthest corner from the head: the stroke then covers the whole screen at any hole)
	local far = math.max(
		(centre - Vector2.new(0, 0)).Magnitude,
		(centre - Vector2.new(size.X, 0)).Magnitude,
		(centre - Vector2.new(0, size.Y)).Magnitude,
		(centre - size).Magnitude
	)
	local shrinkFrom = math.max(0, fadeFrom - 0.55)
	local shrinkTo = fadeFrom - 0.1
	local shutFrom = fadeFrom + 0.12
	local shutTo = math.min(fadeFrom + 0.38, total - 0.15)
	local hole = 0.15 * h
	local r: number
	if t < shrinkFrom then
		r = far
	elseif t < shrinkTo then
		local u = (t - shrinkFrom) / math.max(shrinkTo - shrinkFrom, 0.01)
		-- (eased in, then a small overshoot inwards and back: a cartoon iris)
		r = Ease.lerp(far, hole * 0.9, Ease.smoothstep(0, 1, u))
	elseif t < shutFrom then
		local u = (t - shrinkTo) / math.max(shutFrom - shrinkTo, 0.01)
		r = Ease.lerp(hole * 0.9, hole, math.sin(u * math.pi * 0.5))
	elseif t < shutTo then
		local u = (t - shutFrom) / math.max(shutTo - shutFrom, 0.01)
		r = hole * (1 - u * u)
	else
		r = 0
	end
	iris.Visible = r >= 2 and t >= shrinkFrom
	irisBlack.Visible = r < 2
	iris.Position = UDim2.fromOffset(centre.X, centre.Y)
	iris.Size = UDim2.fromOffset(r * 2, r * 2)
	irisStroke.Thickness = far + 8
	-- the last bubble: out of the mouth as the iris stops, up through the hole, a pop just before it shuts
	local rise0, pop = shrinkTo - 0.12, shutFrom - 0.02
	if t >= rise0 and t < pop + 0.1 then
		local u = math.clamp((t - rise0) / math.max(pop - rise0, 0.01), 0, 1)
		local popping = math.clamp((t - pop) / 0.1, 0, 1)
		local d = h * 0.075 * (0.6 + 0.4 * u) * (1 + 0.6 * popping)
		bubble.Visible = true
		bubble.Size = UDim2.fromOffset(d, d)
		bubble.Position = UDim2.fromOffset(centre.X + math.sin(u * 9) * h * 0.01, centre.Y - h * 0.11 * Ease.outQuad(u))
		bubble.BackgroundTransparency = 0.7 + 0.3 * popping
		local stroke = bubble:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = popping
		end
	else
		bubble.Visible = false
	end
end

-- Miss 1, the whiff. t: seconds into the (quick) drown
local function whiffStep(t: number, camera: Camera)
	local h = camera.ViewportSize.Y
	-- the flash, at once and gone in a quarter second
	flash.Visible = t < 0.3
	flash.BackgroundTransparency = 0.25 + 0.75 * math.clamp(t / 0.3, 0, 1)
	-- the colour drains out
	drain.Enabled = true
	drain.Saturation = -0.9 * math.clamp(t / 0.15, 0, 1)
	drain.Contrast = 0.12 * math.clamp(t / 0.15, 0, 1)
	-- "?!" pops over the head (overshoots, settles) and wobbles
	local centre = headOnScreen(camera)
	local pop = math.clamp((t - 0.05) / 0.22, 0, 1)
	local back = 1.7
	local s = if pop <= 0 then 0 else 1 + (back + 1) * (pop - 1) ^ 3 + back * (pop - 1) ^ 2
	sticker.Visible = pop > 0
	stickerScale.Scale = math.max(0, s) * (h / 720)
	sticker.Position = UDim2.fromOffset(centre.X + h * 0.05, centre.Y - h * 0.05)
	sticker.Rotation = 12 * math.sin(t * 14) * math.exp(-t * 1.5) - 8
end

-- Eaten 1, the jaws. t: seconds into the outcome
local function jawsStep(t: number, bite: number, camera: Camera)
	local h = camera.ViewportSize.Y
	-- how far each jaw is in, as a share of the screen's height (0.5: they meet; a little past: the teeth overlap)
	local shut = 0.5 + 0.03
	local inset: number
	local opening = bite - 0.4
	if t < opening then
		inset = 0
	elseif t < bite - 0.12 then
		-- the mouth comes round you, slowly
		inset = 0.16 * Ease.smoothstep(opening, bite - 0.12, t)
	elseif t < bite then
		-- the snap
		local u = (t - (bite - 0.12)) / 0.12
		inset = Ease.lerp(0.16, shut, u * u)
	elseif t < bite + 0.45 then
		-- shut, a bounce off the bite
		inset = shut - 0.035 * math.exp(-(t - bite) * 14) * math.abs(math.sin((t - bite) * 40))
	elseif t < bite + 0.75 then
		-- one chew: a little open and shut again
		local u = (t - bite - 0.45) / 0.3
		inset = shut - 0.07 * math.sin(u * math.pi)
	else
		inset = shut
	end
	local shake = 0
	if t >= bite then
		local after = t - bite
		local chew = t - (bite + 0.75)
		shake = h * 0.02 * math.exp(-after * 7) * math.sin(after * 60)
		if chew >= 0 then
			shake += h * 0.01 * math.exp(-chew * 9) * math.sin(chew * 55)
		end
	end
	upper.Visible = inset > 0
	lower.Visible = inset > 0
	upper.Position = UDim2.new(0, shake, inset, 0)
	lower.Position = UDim2.new(0, -shake, 1 - inset, 0)
end

local function step()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local player = State.Player
	local state = player:GetAttribute("State")
	local drowning = State.Mode == "Drowning" or state == "Drowning"
	local quick = player:GetAttribute("DeathQuick") == true
	local failKind = player:GetAttribute("FailKind")
	local failing = (State.Mode == "Failing" or state == "Failing") and type(failKind) == "string"

	local showIris, showWhiff, showJaws = false, false, false
	if drowning then
		local t = heldClock("DeathClock") or since(player:GetAttribute("DeathAt"))
		if t then
			if quick and switch("Miss") == 1 then
				showWhiff = true
				whiffStep(t, camera)
			elseif not quick and switch("Drown") == 1 then
				showIris = true
				irisStep(t, camera)
			end
		end
	elseif failing then
		local bite = BITE[failKind :: string]
		local def = Config.Fail.Outcomes[failKind :: string]
		if bite and def and def.End == "Taken" and switch("Eaten") == 1 then
			local t = heldClock("FailClock") or since(player:GetAttribute("FailAt"))
			if t then
				showJaws = true
				jawsStep(t, bite, camera)
			end
		end
	end
	-- (each look stays as it ended while the black still covers the move home, then goes)
	local blackHolds = State.Fade > 0.98
	if not showIris and not (blackHolds and (iris.Visible or irisBlack.Visible)) then
		iris.Visible = false
		irisBlack.Visible = false
		bubble.Visible = false
	end
	if not showWhiff and not (blackHolds and sticker.Visible) then
		flash.Visible = false
		sticker.Visible = false
		drain.Enabled = false
	end
	if not showJaws and not (blackHolds and upper.Visible) then
		upper.Visible = false
		lower.Visible = false
	end
end

function DeathLookController.Init() end

function DeathLookController.Start()
	build()
	hideAll()
	-- (after the death's own steps, DeathController's and FailController's, so the clocks agree)
	RunService:BindToRenderStep("DeathLooks", Enum.RenderPriority.Camera.Value + 2, step)
end

return DeathLookController
