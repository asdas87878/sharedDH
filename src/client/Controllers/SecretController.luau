--!strict
-- Secret events on screen (docs/design/secret-events.md; SecretService, Config.Secrets): the news line (UI/SecretNews)
-- and a line in the chat for each Secret that comes and each one tamed, and on joining the ones swimming already. The
-- line waits while the player's first-minutes lesson runs (its prompts have the top of the screen then), and while the
-- catch screen or the catch card is up; the chat line does not.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local State = require(script.Parent.Parent.Lib.State)
local CatchShow = require(script.Parent.Parent.UI.CatchShow)
local DepositCard = require(script.Parent.Parent.UI.DepositCard)
local SecretNews = require(script.Parent.Parent.UI.SecretNews)

local SecretController = {}

local GOLD = "#FFD650"
local player = Players.LocalPlayer
local waiting = false -- a line held back by the lesson

local function landName(land: number): string
	for _, zone in State.Zones do
		if zone.Index == land then
			return zone.Name
		end
	end
	return `land {land}`
end

local function fishName(id: string): string
	local fish = Config.FishById[id]
	return if fish then fish.Name else id
end

local function lessonOn(): boolean
	local step = player:GetAttribute("Lesson")
	return type(step) == "string" and step ~= ""
end

local function chat(text: string)
	if Config.Secrets.Chat == 0 then
		return
	end
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		-- (Roblox's old chat, which Hugo's place still ran on 2026-12-03: plain words, in gold)
		local plain = string.gsub(text, "<[^>]*>", "")
		pcall(function()
			StarterGui:SetCore("ChatMakeSystemMessage", { Text = plain, Color = Color3.fromRGB(255, 214, 80) })
		end)
		return
	end
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		pcall(function()
			general:DisplaySystemMessage(text)
		end)
	end
end

local function line(text: string)
	if lessonOn() then
		waiting = true
		return
	end
	SecretNews.show(text, Config.Secrets.News)
end

-- "A Kelp Wyrm", "An Aurora Jelly", "The Devourer"
local function named(id: string): string
	local name = fishName(id)
	if string.sub(name, 1, 4) == "The " then
		return name
	end
	return (if string.find(name, "^[AEIOUaeiou]") then "An " else "A ") .. name
end

local function spawned(id: string, land: number): string
	return `<font color="{GOLD}">SECRET!</font> {named(id)} swims in {landName(land)}`
end

-- The Secrets swimming now (Net.Folder's "Secrets": "land:Id,..."), each as a news line
local function swimming()
	local list = Net.Folder:GetAttribute("Secrets")
	if type(list) ~= "string" or list == "" then
		return
	end
	for _, entry in string.split(list, ",") do
		local land, id = string.match(entry, "^(%d+):(.+)$")
		if land and id then
			line(spawned(id, tonumber(land) :: number))
		end
	end
end

function SecretController.Start()
	-- (the line waits out the end of a dive's catch screen and the catch card on the dock, which cover the top of the
	-- screen; Studio's phone check, 2026-12-03, had it over "GREAT DIVE!")
	SecretNews.holdWhile(function()
		return CatchShow.showing() or DepositCard.isOpen()
	end)
	Net.News.OnClientEvent:Connect(function(kind: any, id: any, land: any, who: any)
		if type(id) ~= "string" or type(land) ~= "number" then
			return
		end
		if kind == "Spawn" then
			local text = spawned(id, land)
			chat(text)
			line(text)
		elseif kind == "Tamed" and type(who) == "string" then
			-- ("tamed the Secret Devourer", not "the Secret The Devourer")
			local bare = string.gsub(fishName(id), "^The ", "")
			local text = `{who} tamed the <font color="{GOLD}">Secret</font> {bare}!`
			chat(text)
			line(text)
		end
	end)
	-- (a line the lesson held back: the ones still swimming once it ends)
	player:GetAttributeChangedSignal("Lesson"):Connect(function()
		if waiting and not lessonOn() then
			waiting = false
			swimming()
		end
	end)
	-- (on joining: the ones swimming already, once the lands' names are in)
	task.spawn(function()
		for _ = 1, 30 do
			if #State.Zones > 0 then
				break
			end
			task.wait(0.5)
		end
		task.wait(2)
		swimming()
	end)
end

return SecretController
