local old = game:GetService("ServerScriptService"):FindFirstChild("ZZPhoneRide")
if old then old:Destroy() end
local s = Instance.new("Script")
s.Name = "ZZPhoneRide"
s.Source = [==[
local RS = game:GetService("ReplicatedStorage")
local RideService = require(game:GetService("ServerScriptService").Server.Services.RideService)
RS:GetAttributeChangedSignal("ZZRide"):Connect(function()
	local v = RS:GetAttribute("ZZRide")
	local player = game.Players:GetPlayers()[1]
	local ok, e = pcall(function()
		if v == "home" then RideService.sendHome(player) return end
		workspace:SetAttribute("TestMaxOxygen", 10000000)
		local at, along = RideService.sandboxStart()
		RideService.sandboxReset(player, nil, v, nil, { At = at + along * 160, Along = along })
	end)
	RS:SetAttribute("ZZRideSaid", tostring(ok) .. " " .. tostring(e))
end)
]==]
s.Parent = game:GetService("ServerScriptService")
return "installed"
