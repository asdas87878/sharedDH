--!strict
-- Secret events on screen (docs/design/secret-events.md; SecretService, Config.Secrets): the news line (UI/SecretNews)
-- and a line in the chat for each Secret that comes and each one tamed, and on joining the ones swimming already. The
-- line is held while the player's first-minutes lesson runs (its prompts have the top of the screen then), and while
-- the catch screen, the catch card, a new land's plate, a tame's or a fail's words are up; after, the Secrets still
-- swimming are told, once (so a tamer sees their own Secret's "CAUGHT!", not the line, which the others see). The chat
-- line is never held.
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

-- Whether a plate the HUD puts near the top is up where the line goes (UI/Banners' new-land plate "NewLand", 300 x 44
-- at 88 points; the tame's words: UI/CaughtText's "Caught", or Banners' own "Catch" plate when no look is picked; and
-- Banners' plain "GreatDive" and "Miss" plates, when no animated look takes their place). Studio's phone check,
-- 2026-12-03: "CAUGHT!" over the line at the tame of a Secret.
local hudRoot: Instance? = nil
local function plateUp(): boolean
	if not (hudRoot and hudRoot.Parent) then
		local gui = player:FindFirstChildOfClass("PlayerGui")
		local hud = gui and gui:FindFirstChild("RideHud")
		local plate = hud and hud:FindFirstChild("NewLand", true)
		hudRoot = plate and plate.Parent
	end
	local root = hudRoot
	if not root then
		return false
	end
	for _, name in { "NewLand", "Catch", "GreatDive", "Miss" } do
		local plate = root:FindFirstChild(name)
		if plate and plate:IsA("GuiObject") and plate.Visible then
			return true
		end
	end
	return root:FindFirstChild("Caught") ~= nil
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

-- After a hold that cut a line short: the Secrets swimming, told again, but each set of them once only (a rider tames
-- every few seconds, and each "CAUGHT!" holds the line: told again every time, the same line came back all event long)
local retold: string? = nil
local function again()
	local list = Net.Folder:GetAttribute("Secrets")
	if type(list) ~= "string" or list == retold then
		return
	end
	retold = list
	swimming()
end

function SecretController.Start()
	-- (no line while the lesson runs, its prompts have the top of the screen, nor under the end of a dive's catch screen
	-- or the catch card, which cover it: Studio's phone check, 2026-12-03, had it over "GREAT DIVE!"; nor while a new
	-- land's plate, a tame's words or a fail's words are up, in the same place. A line held back is dropped, and once
	-- the screen is clear the Secrets still swimming are told again, once for each set of them; a "tamed" line dropped
	-- is in the chat still)
	SecretNews.holdWhile(function()
		return lessonOn() or State.FadeText ~= "" or CatchShow.showing() or DepositCard.isOpen() or plateUp()
	end, again)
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
