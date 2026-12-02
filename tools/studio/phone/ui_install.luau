local ps = game.Players.LocalPlayer.PlayerScripts
local old = ps:FindFirstChild("ZZPhoneUi") if old then old:Destroy() end
local s = Instance.new("LocalScript")
s.Name = "ZZPhoneUi"
s.Source = [==[
local RS = game:GetService("ReplicatedStorage")
local UI = script.Parent:WaitForChild("Client"):WaitForChild("UI")
workspace:GetAttributeChangedSignal("ZZUi"):Connect(function()
	local v = tostring(workspace:GetAttribute("ZZUi") or "")
	if v == "" then return end
	local verb, a = string.match(v, "^(%w+)|?([^|]*)")
	local ok, e = pcall(function()
		if verb == "page" then
			require(UI.Shop).go(if a == "none" then nil else a)
		elseif verb == "tank" then
			require(UI.TankPanel).toggle(a == "on")
		end
	end)
	workspace:SetAttribute("ZZUiSaid", v .. " " .. tostring(ok) .. " " .. tostring(e))
	workspace:SetAttribute("ZZUi", "")
end)
]==]
s.Parent = ps
return "ok"
