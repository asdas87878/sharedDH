local RS = game:GetService("ReplicatedStorage")
RS:SetAttribute("ZZRide", nil) task.wait() RS:SetAttribute("ZZRide", "home") task.wait(6)
return tostring(RS:GetAttribute("ZZRideSaid")) .. " " .. tostring(game.Players:GetPlayers()[1]:GetAttribute("State"))
