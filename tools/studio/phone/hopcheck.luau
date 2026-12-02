-- Riding with HudTouch on, Studio's whole window, the layout already set (workspace PhoneLayout) and a ride started
-- (ride_go.luau, Server): for 8 s, HOP's box against the clear corner (it must sit inside it in 2 and 3) and the most px² of
-- HOP any shown tag covers
local RS = game:GetService("ReplicatedStorage")
local pg = game.Players.LocalPlayer.PlayerGui
local Kit = require(game.Players.LocalPlayer.PlayerScripts.Client.UI.Kit)
local Config = require(RS.Shared.Config)
workspace:SetAttribute("HudTouch", true)
local out = {}
local cam = workspace.CurrentCamera
local side, foot = Kit.safeInsets(cam.ViewportSize)
table.insert(out, string.format("view %s insets side %d foot %d", tostring(cam.ViewportSize), side, foot))
local L = workspace:GetAttribute("PhoneLayout") do
	task.wait(0.5)
	local hop = pg.RideHud:FindFirstChild("HopButton", true)
	local s = pg.RideHud.Root:FindFirstChildOfClass("UIScale").Scale
	local reach = Config.Phone.HopClear * s
	local size = cam.ViewportSize
	local zx, zy = size.X - side - reach, size.Y - foot - reach
	local hp, hs = hop.AbsolutePosition + game:GetService("GuiService"):GetGuiInset(), hop.AbsoluteSize
	local inside = hp.X >= zx and hp.Y >= zy
	local worst, seen, states = 0, 0, {}
	for i = 1, 80 do
		local cover = 0
		local tags = pg.RideHudFx:FindFirstChild("Tags", true)
		for _, t in (tags and tags:GetChildren() or {}) do
			if t:IsA("GuiObject") and t.Visible then
				seen += 1
				local p, z = t.AbsolutePosition + game:GetService("GuiService"):GetGuiInset(), t.AbsoluteSize
				local w = math.min(p.X + z.X, hp.X + hs.X) - math.max(p.X, hp.X)
				local h = math.min(p.Y + z.Y, hp.Y + hs.Y) - math.max(p.Y, hp.Y)
				if w > 0 and h > 0 then cover += w * h end
			end
		end
		worst = math.max(worst, cover)
		states[tostring(game.Players.LocalPlayer:GetAttribute("State"))] = true
		task.wait(0.1)
	end
	local st = {} for k in states do table.insert(st, k) end
	table.insert(out, string.format("L%d hud %.2f hop %d,%d %dx%d zone from %d,%d inside %s | tag cover worst %d, tag-samples %d, states %s",
		L, s, hp.X, hp.Y, hs.X, hs.Y, zx, zy, tostring(inside), worst, seen, table.concat(st, ",")))
end
return table.concat(out, "\n")
