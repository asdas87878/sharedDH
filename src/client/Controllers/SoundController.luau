--!strict
-- The game's sound (the play passes, 2026-11-24: the hub was silent and the sea had only Roblox's own character
-- sounds; the user: "Fix the others"). Every sound is from Roblox's own licensed catalogue (APM's music, Pro Sound
-- Effects), so nothing was uploaded; each id and its loudness is a line of Config.Sounds (0: that one is off).
--   Music   one steel-drum tune, all the time; under the water it is quieter and its highs are cut, as heard from below
--   Sea     the waves on the hub; Under: the low underwater sound, only in the water
--   the moments: a hop leaving, a catch (higher for a rarer fish and for each more in the dive; twice for a great one),
--     a fish put in the tank or sold, a level, stage or sub bought, an Index reward, a refusal, the air nearly out, a
--     fish left nearly tamed, a button pressed on the dock
--   the hook's touch on a fish: a thump, a splash and a two-note bubble that rises through the dive
--   each a little different every time (2026-12-01): speed and loudness moved, notes picked, never the same twice running
--   the small button under the hub's two turns it all off and on (for the visit)
-- Only this machine's: nothing here is the server's.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.Parent.Lib.State)
local HubButtons = require(script.Parent.Parent.UI.HubButtons)

local SoundController = {}

-- what the server says, and the moment heard for it
local HEARD: { [string]: string } = {
	Deposited = "Deposit",
	Sold = "Sold",
	PlotUp = "Up",
	PlotNo = "No",
	SubBought = "Up",
	SubDenied = "No",
	AuraBought = "Up",
	AuraDenied = "No",
	FuseDenied = "No",
}

local group: SoundGroup
local cut: EqualizerSoundEffect
local all: SoundGroup -- everything here, so one number is the whole of it
local muted = false
local runOf = 0 -- catches this dive
local loops: { [string]: Sound } = {}
local lastAt: { [string]: number } = {}
local AGAIN = 0.12 -- the same moment isn't heard twice inside this, seconds
local wet = 0 -- how far under we are heard to be, 0 to 1 (eased)
local rng = Random.new()
local lastStep: { [string]: number } = {} -- the step each list gave last (never the same twice running)
local lastHeard: { [string]: number } = {}
local hookRun = 0 -- fish touched this dive (the bloop rises with it)
local THUMP = "rbxasset://sounds/action_jump_land.mp3" -- Roblox's own landing, slowed (the long hook's thud was it)

local function idOf(id: number): string
	return "rbxassetid://" .. id
end

local function loop(name: string, id: number, parent: Instance?): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = idOf(id)
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = if parent and parent:IsA("SoundGroup") then parent else all
	s.Parent = SoundService
	s:Play()
	loops[name] = s
	return s
end

-- One share either way of 1, at random (the variation: Config.Sounds.Jitter and the rest)
local function spread(by: number): number
	return if by > 0 then 1 + rng:NextNumber(-by, by) else 1
end

-- One of a list of semitone steps, never the one this name had last time (when there are two or more)
local function stepOf(name: string, steps: { number }): number
	local n = #steps
	if n == 0 then
		return 0
	end
	local i = rng:NextInteger(1, n)
	if n > 1 and i == lastStep[name] then
		i = (i + rng:NextInteger(0, n - 2)) % n + 1 -- (any of the others)
	end
	lastStep[name] = i
	return steps[i]
end

-- One sound, heard once, unguarded (a moment's layers and notes go through here): faded out after `fade` seconds
local function one(name: string, id: string, volume: number, speed: number, life: number, fade: number?)
	if volume <= 0 or muted or not all then
		return
	end
	local s = Instance.new("Sound")
	s.SoundGroup = all
	s.Name = name
	s.SoundId = id
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.Parent = SoundService
	s:Play()
	if fade then
		task.delay(fade, function()
			TweenService:Create(s, TweenInfo.new(0.18), { Volume = 0 }):Play()
		end)
	end
	-- (its length from when it plays, not from when it began to load)
	Debris:AddItem(s, life)
end

-- A moment's sound, varied: its speed and loudness moved a little (Jitter), or a step of its own (Steps); `share` of
-- its loudness
local function moment(name: string, speed: number, share: number)
	local c = Config.Sounds
	local m = c.Moments[name]
	if not m or m.Volume <= 0 then
		return
	end
	local by = speed * spread(m.Jitter or c.Jitter)
	if m.Steps then
		by *= 2 ^ (stepOf(name, m.Steps) / 12)
	end
	one(name, idOf(m.Id), m.Volume * share * spread(c.JitterVolume), m.Speed * by, m.Length + 3)
	lastHeard[name] = by
end

-- One of the moments (Config.Sounds.Moments), heard once (false: not heard, off or just heard)
function SoundController.play(name: string, speed: number?): boolean
	local m = Config.Sounds.Moments[name]
	if Config.Sounds.On == 0 or not m or m.Volume <= 0 or muted or not all then
		return false
	end
	local now = os.clock()
	if now - (lastAt[name] or -math.huge) < AGAIN then
		return false
	end
	lastAt[name] = now
	moment(name, speed or 1, 1)
	return true
end

-- The speed each moment was last heard at, a share of its own (Studio checks: the variation)
function SoundController.lastHeard(): { [string]: number }
	return lastHeard
end

-- All of it off, or on again
function SoundController.mute(on: boolean)
	muted = on
	if all then
		all.Volume = if on then 0 else 1
	end
end

function SoundController.muted(): boolean
	return muted
end

-- The chime of a catch
local function caught(id: string, size: any, variant: any)
	local c = Config.Sounds
	local kind = Config.FishById[id]
	local tier = if kind then table.find(Config.TierOrder, kind.Tier) or 1 else 1
	local steps = (tier - 1 + math.min(runOf, c.CatchRun)) * c.CatchStep
	runOf += 1
	if not SoundController.play("Catch", 2 ^ (steps / 12)) then
		return
	end
	-- a softer second note, one of CatchSteps above, a little early or late; a great catch climbs the others after it
	local rest = table.clone(c.CatchSteps)
	if c.CatchSecond > 0 and #rest > 0 then
		local up = stepOf("CatchSecond", rest)
		task.delay(c.CatchGap * spread(1 / 3), moment, "Catch", 2 ^ ((steps + up) / 12), c.CatchSecond)
		table.remove(rest, table.find(rest, up) :: number)
	end
	if Config.greatCatch(id, size, variant) then
		table.sort(rest)
		for i, up in rest do
			task.delay(0.16 * i, moment, "Catch", 2 ^ ((steps + up) / 12), 1)
		end
	end
end

-- Our own touch on a fish (State.Touched: the gap, how long the hook was, 0 to 1 and more, its speed): a thump, a
-- splash and a bright two-note bubble, each a little different every time, the bubble a note higher for each fish more
-- in the dive (Config.Sounds.Hook*; with HookOn 0, JumpController's splash and LongHookController's thud instead)
local function hooked(_gap: number, far: number, _speed: number)
	local c = Config.Sounds
	if c.HookOn <= 0 then
		return
	end
	local long = math.clamp(far, 0, 1.5)
	local thump = c.HookThumpSpeed * (1 - c.HookDeeper * math.min(long, 1)) * spread(c.HookSpread)
	one("HookThump", THUMP, (c.HookThump + Config.Long.Thud * long) * spread(c.JitterVolume), thump, 3)
	local splash = c.HookSplashSpeed * spread(c.HookSpread)
	one("HookSplash", idOf(c.HookSplash), Config.Feel.Splash * spread(c.JitterVolume), splash, 3, 0.6)
	lastHeard.HookThump, lastHeard.HookSplash = thump, splash
	if c.HookBloop > 0 then
		local id = idOf(c.Moments.Click.Id)
		local first = c.HookBloopSpeed * 2 ^ (math.min(hookRun, c.HookRun) * c.HookRise / 12)
		local second = first * 2 ^ (stepOf("HookBloop", c.HookBloopSteps) / 12)
		one("HookBloop", id, c.HookBloop * spread(c.JitterVolume), first, 2)
		task.delay(
			c.HookBloopGap * spread(0.25),
			one,
			"HookBloop",
			id,
			c.HookBloop * 0.8 * spread(c.JitterVolume),
			second,
			2
		)
		lastHeard.HookBloop, lastHeard.HookBloop2 = first, second
	end
	hookRun += 1
end

local function update(dt: number)
	local c = Config.Sounds
	local want = if State.inWater() or (State.Mode == "Carried" and not State.SubAloft) then 1 else 0 -- (in a sub's hold we are under too)
	wet += (want - wet) * (1 - math.exp(-dt * c.Ease))
	loops.Music.Volume = c.MusicVolume * (1 + (c.MusicUnder - 1) * wet)
	loops.Sea.Volume = c.SeaVolume * (1 - wet)
	loops.Under.Volume = c.UnderVolume * wet
	cut.HighGain = c.CutHigh * wet
	cut.MidGain = c.CutMid * wet
end

-- The buttons on the dock: any press of one ticks (not Roblox's own stick and jump on a phone)
local function watchButton(d: Instance)
	if d:IsA("GuiButton") then
		local screen = d:FindFirstAncestorOfClass("ScreenGui")
		if screen and (screen.Name == "TouchGui" or screen.Name == "ContextActionGui") then
			return
		end
		d.Activated:Connect(function()
			if State.Mode == "Dock" then
				SoundController.play("Click")
			end
		end)
	end
end

function SoundController.Start()
	local c = Config.Sounds
	HubButtons.Pressed:Connect(function(name: string)
		if name == "Sound" then
			SoundController.mute(not muted)
			HubButtons.sound(not muted)
		end
	end)
	if c.On == 0 then
		return
	end
	all = Instance.new("SoundGroup")
	all.Name = "Game"
	all.Volume = if muted then 0 else 1
	all.Parent = SoundService
	group = Instance.new("SoundGroup")
	group.Name = "Music"
	group.Volume = 1
	group.Parent = all
	cut = Instance.new("EqualizerSoundEffect")
	cut.LowGain, cut.MidGain, cut.HighGain = 0, 0, 0
	cut.Parent = group
	loop("Music", c.Music, group)
	loop("Sea", c.Sea)
	loop("Under", c.Under)
	RunService.RenderStepped:Connect(update)

	State.ModeChanged.Event:Connect(function(mode: string, old: string)
		if mode == "Jumping" and old == "Riding" then -- (going in has its own splash: Feel.sound)
			SoundController.play("Hop")
		elseif old == "Dock" then
			runOf, hookRun = 0, 0
		end
	end)
	State.Tamed.Event:Connect(caught)
	State.Touched.Event:Connect(hooked)
	Net.Ride.OnClientEvent:Connect(function(what: string, action: any)
		local name = HEARD[what]
		if name then
			SoundController.play(name)
		elseif what == "Fused" then -- (as the bigger one comes out: UI/FusePanel's show)
			task.delay(Config.Fuse.SwirlTime, SoundController.play, "Up")
		elseif
			what == "Denied" and (action == "Tame" or action == "Equip" or action == "Hold" or action == "Place")
		then
			SoundController.play("No")
		end
	end)
	Net.Index.OnClientEvent:Connect(function(what: string)
		if what == "Paid" then
			SoundController.play("Claim")
		end
	end)
	task.spawn(function()
		local trainer: any = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Trainer", 30)
		if trainer and trainer:IsA("RemoteEvent") then
			trainer.OnClientEvent:Connect(function(what: string)
				if what == "Up" then
					SoundController.play("Up")
				elseif what == "UpNo" then
					SoundController.play("No")
				end
			end)
		end
	end)
	-- (so the first of each is heard as it happens, not once it has loaded)
	task.spawn(function()
		local load: { Instance } = {}
		for _, m in c.Moments do
			local s = Instance.new("Sound")
			s.SoundId = idOf(m.Id)
			table.insert(load, s)
		end
		local splash = Instance.new("Sound")
		splash.SoundId = idOf(c.HookSplash)
		table.insert(load, splash)
		ContentProvider:PreloadAsync(load)
	end)
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, d in gui:GetDescendants() do
		watchButton(d)
	end
	gui.DescendantAdded:Connect(watchButton)
end

return SoundController
