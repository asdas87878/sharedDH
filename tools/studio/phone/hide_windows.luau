-- Hides the catch card and its dim (news_dock.sh: they would cover the HUD on the dock)
local pg = game.Players.LocalPlayer.PlayerGui
for _, n in { "DepositCard", "Dim" } do
	local g = pg:FindFirstChild(n)
	if g then
		g.Enabled = false
	end
end
return "hid"
