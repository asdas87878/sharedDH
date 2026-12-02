--!strict
-- The seahorse lesson on to the Coral Reef, on our own screen (2026-12-02; the server is LessonService's,
-- Config.Lesson.TrainToGoal; the user cut the UI to these two the same day):
--   the bar   while our "Lesson" is "Train": UI.LessonBar over our own seahorse, under its TRAIN name, our max Oxygen
--             against the goal (Config.lessonGoal(), the Lionfish's need). Read here from our own attributes: nothing
--             asked of the server. When the step ends at the goal the bar fills, goes green and punches, then goes
--             (whichever of the step and the server's signal comes first); ended short of it, it just goes.
--   the goal  Net.Ride "LessonGoal", goal (sent only when the goal is reached on the seahorse): the dock's green note,
--             as the first deposit's bonus (UI.DockNotes.note), "You can hold Coral Reef fish now!"
-- Nothing is built while there is no "Train" step.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local StandName = require(ReplicatedStorage.Shared.StandName)
local DockNotes = require(script.Parent.Parent.UI.DockNotes)
local LessonBar = require(script.Parent.Parent.UI.LessonBar)

local LessonBarController = {}

local player = Players.LocalPlayer
local LOOK = 1 -- seconds between looks for our seahorse's name (a level up moves it, a new plot replaces it)
local HOLD = 1.6 -- seconds the full bar stays at the goal
local GAP = 0.4 -- studs between the name's foot and the bar
local WORD = "GOAL REACHED!"
local LINE = "You can hold Coral Reef fish now!"

local training = false
local doneAt = 0 -- (a stamp: a newer show or hide cancels the full bar's going)

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Our own seahorse's spot and the foot of the TRAIN name over it (TrainService's "Sign" on the plot's TrainerSpot)
local function anchor(): (BasePart?, Vector3?)
	local name = player:GetAttribute("Plot")
	local blockout = workspace:FindFirstChild("ClaudeBlockout")
	local dock = blockout and blockout:FindFirstChild("Dock")
	local plots = dock and dock:FindFirstChild("Plots")
	local plot = if plots and type(name) == "string" then plots:FindFirstChild(name) else nil
	local spot = plot and plot:FindFirstChild("TrainerSpot")
	if not (spot and spot:IsA("BasePart")) then
		return nil, nil
	end
	local sign = spot:FindFirstChild("Sign")
	local over = if sign and sign:IsA("BillboardGui")
		then sign.StudsOffsetWorldSpace
		else Vector3.new(0, 19 + StandName.High / 2, 0)
	return spot, over - Vector3.new(0, StandName.High / 2 + GAP, 0)
end

local function place()
	local spot, at = anchor()
	LessonBar.place(spot, at)
end

local function reached()
	local goal = Config.lessonGoal()
	doneAt += 1
	local stamp = doneAt
	LessonBar.reached(goal)
	task.delay(HOLD, function()
		if doneAt == stamp and not training then
			LessonBar.place(nil)
		end
	end)
end

local function onChange()
	local now = player:GetAttribute("Lesson") == "Train" and Config.Lesson.TrainToGoal ~= 0
	local goal = Config.lessonGoal()
	if now then
		doneAt += 1
		training = true
		place()
		LessonBar.set(number("MaxOxygen"), goal)
	elseif training then
		training = false
		if goal > 0 and number("MaxOxygen") >= goal then
			reached()
		else
			doneAt += 1
			LessonBar.place(nil)
		end
	end
end

function LessonBarController.Start()
	for _, name in { "Lesson", "MaxOxygen", "Plot" } do
		player:GetAttributeChangedSignal(name):Connect(onChange)
	end
	Net.Ride.OnClientEvent:Connect(function(what: any)
		if what == "LessonGoal" then
			-- (before the step's change has come: the bar fills now; after it, it already has)
			if training then
				training = false
				reached()
			end
			DockNotes.note(WORD, LINE, true)
		end
	end)
	onChange()
	task.spawn(function()
		while true do
			task.wait(LOOK)
			if training then
				local ok, err = pcall(place)
				if not ok then
					warn("LessonBarController:", err)
				end
			end
		end
	end)
end

return LessonBarController
