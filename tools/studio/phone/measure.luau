-- Measures the phone view sim.luau set up: each group's box (as a share of the phone), groups whose drawn pieces overlap,
-- pieces off the phone or out of the safe area, and pieces on Roblox's controls.
local pg = game.Players.LocalPlayer.PlayerGui
local over = pg:FindFirstChild("ZZPhoneOver")
assert(over, "run sim.luau first")
local phone = over.Phone
local P0 = phone.AbsolutePosition
local PW, PH = phone.AbsoluteSize.X, phone.AbsoluteSize.Y
local SKIP = { Sandbox = true, FeelLog = true, Freecam = true, Chat = true, BubbleChat = true, TrailerSlate = true, TouchGui = true }

local function shown(o: Instance, top: Instance): boolean
	while o and o ~= top do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return true
end
-- the rectangle a piece draws, in phone points (a word: its letters only)
local function ink(o: GuiObject)
	local lo, sz = o.AbsolutePosition - P0, o.AbsoluteSize
	if sz.X < 3 or sz.Y < 3 then return nil end
	if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.Text ~= "" and o.TextTransparency < 0.95 then
		local b = o.TextBounds
		local bx = math.min(b.X, sz.X)
		local by = math.min(b.Y, sz.Y)
		local x0 = lo.X + (if o.TextXAlignment == Enum.TextXAlignment.Left then 0 elseif o.TextXAlignment == Enum.TextXAlignment.Right then sz.X - bx else (sz.X - bx) / 2)
		local y0 = lo.Y + (if o.TextYAlignment == Enum.TextYAlignment.Top then 0 elseif o.TextYAlignment == Enum.TextYAlignment.Bottom then sz.Y - by else (sz.Y - by) / 2)
		return x0, y0, x0 + bx, y0 + by
	end
	local drawn = o.BackgroundTransparency < 0.9
	if (o:IsA("ImageLabel") or o:IsA("ImageButton")) and o.Image ~= "" and o.ImageTransparency < 0.95 then drawn = true end
	if o:IsA("ViewportFrame") then drawn = true end
	if not drawn then return nil end
	return lo.X, lo.Y, lo.X + sz.X, lo.Y + sz.Y
end

-- groups: the HUD's Root children, else each wrapped gui's top children
local groups = {}
local function addGroup(name: string, top: Instance, guiTop: Instance)
	if not shown(top, guiTop) then return end
	local leaves = {}
	local list = top:GetDescendants()
	table.insert(list, top)
	for _, d in list do
		if d:IsA("GuiObject") and shown(d, guiTop) then
			local x0, y0, x1, y1 = ink(d)
			-- cut to every clipping frame above it (a scroll list's hidden rows draw nothing)
			local p = d.Parent
			while x0 and p and p ~= guiTop do
				if p:IsA("GuiObject") and (p.ClipsDescendants or p:IsA("ScrollingFrame")) then
					local a = p.AbsolutePosition - P0
					x0, y0 = math.max(x0, a.X), math.max(y0, a.Y)
					x1, y1 = math.min(x1, a.X + p.AbsoluteSize.X), math.min(y1, a.Y + p.AbsoluteSize.Y)
					if x1 - x0 < 2 or y1 - y0 < 2 then x0 = nil end
				end
				p = p.Parent
			end
			if x0 then table.insert(leaves, { x0, y0, x1, y1, d }) end
		end
	end
	if #leaves > 0 then table.insert(groups, { name = name, leaves = leaves }) end
end
for _, gui in pg:GetChildren() do
	if gui:IsA("ScreenGui") and gui.Enabled and not SKIP[gui.Name] and gui.Name ~= "ZZPhoneOver" then
		local holder = gui:FindFirstChild("ZZPhone") or gui
			local root = holder:FindFirstChild("Root")
			local tops = if root and gui.Name == "RideHud" then root:GetChildren() else holder:GetChildren()
			for _, t in tops do
				if t:IsA("GuiObject") then addGroup(gui.Name .. "." .. t.Name, t, gui) end
			end
	end
end

local function inter(a, b): number
	local w = math.min(a[3], b[3]) - math.max(a[1], b[1])
	local h = math.min(a[4], b[4]) - math.max(a[2], b[2])
	return if w > 0 and h > 0 then w * h else 0
end
local out = {}
local zones = {}
for _, z in over:GetChildren() do
	if z.Name ~= "Phone" and z.Name ~= "Safe" then
		local p = z.AbsolutePosition - P0
		zones[z.Name] = { p.X, p.Y, p.X + z.AbsoluteSize.X, p.Y + z.AbsoluteSize.Y }
	end
end
local safe = over.Safe
local S = { safe.AbsolutePosition.X - P0.X, safe.AbsolutePosition.Y - P0.Y }
S[3], S[4] = S[1] + safe.AbsoluteSize.X, S[2] + safe.AbsoluteSize.Y
table.insert(out, string.format("phone %dx%d  safe %d,%d-%d,%d", PW, PH, S[1], S[2], S[3], S[4]))
for _, g in groups do
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, l in g.leaves do
		x0, y0, x1, y1 = math.min(x0, l[1]), math.min(y0, l[2]), math.max(x1, l[3]), math.max(y1, l[4])
	end
	g.box = { x0, y0, x1, y1 }
	local area = math.max(0, math.min(x1, PW) - math.max(x0, 0)) * math.max(0, math.min(y1, PH) - math.max(y0, 0))
	local notes = {}
	if x0 < -1 or y0 < -1 or x1 > PW + 1 or y1 > PH + 1 then table.insert(notes, "OFF-PHONE") end
	if x0 < S[1] - 1 or x1 > S[3] + 1 or y1 > S[4] + 1 then table.insert(notes, "out-of-safe") end
	for zn, z in zones do
		local hit = 0
		for _, l in g.leaves do hit += inter(l, z) end
		if hit > 30 then table.insert(notes, zn .. ":" .. math.floor(hit)) end
	end
	table.insert(out, string.format("%-34s %4d,%4d-%4d,%4d  %3dx%3d  %4.1f%%  %s", g.name, x0, y0, x1, y1, x1 - x0, y1 - y0, 100 * area / (PW * PH), table.concat(notes, " ")))
end
table.insert(out, "-- overlaps between groups (px² of drawn pieces)")
for i = 1, #groups do
	for j = i + 1, #groups do
		local a, b = groups[i], groups[j]
		if inter(a.box, b.box) > 0 then
			local sum, worst, wa, wb = 0, 0, nil, nil
			for _, la in a.leaves do
				for _, lb in b.leaves do
					local v = inter(la, lb)
					if v > 0 then
						sum += v
						if v > worst then worst, wa, wb = v, la[5], lb[5] end
					end
				end
			end
			if sum > 40 then
				table.insert(out, string.format("%s x %s: %d  (worst %s / %s)", a.name, b.name, sum, wa.Name, wb.Name))
			end
		end
	end
end
table.insert(out, "-- words drawn over other words")
local words = {}
for _, g in groups do
	for _, l in g.leaves do
		if (l[5]:IsA("TextLabel") or l[5]:IsA("TextButton")) and l[5].Text ~= "" then table.insert(words, { l, g.name }) end
	end
end
local n = 0
for i = 1, #words do
	for j = i + 1, #words do
		local a, b = words[i][1], words[j][1]
		local v = inter(a, b)
		-- (a word's own outline copy, or a shadow copy of the same text, is not a clash)
		if v > 25 and a[5].Text ~= b[5].Text and not a[5]:IsAncestorOf(b[5]) and not b[5]:IsAncestorOf(a[5]) then
			n += 1
			if n <= 30 then
				table.insert(out, string.format("%5d  %s '%s'  /  %s '%s'", v, words[i][2], string.sub(a[5].Text, 1, 20), words[j][2], string.sub(b[5].Text, 1, 20)))
			end
		end
	end
end
table.insert(out, "word clashes: " .. n)
return table.concat(out, "\n")
