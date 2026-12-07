-- Offline test of tools/studio/seahorse_ends.luau (Hugo, 2026-12-07: the end pens' seahorses to their far side): builds
-- Plot5, Plot6 and Plot8 from the hub.json before the change, runs the script (check, move, again, and on a place with a
-- part moved by hand) and checks every part against the hub.json after it.
--   git show 8b82dce2:art/map/greybox/hub.json > "$TMPDIR/hub_old.json"
--   lune run tools/map/seahorse_ends_test.luau . "$TMPDIR/hub_old.json" art/map/greybox/hub.json
-- (lune: ~/.rokit/tool-storage/lune-org/lune/0.11.1/lune on Hugo's Linux PC)
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local process = require("@lune/process")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local ROOT, OLD, NEW = process.args[1], process.args[2], process.args[3]

local function parts(of: Instance)
	local out = {}
	for _, d in of:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end
roblox.implementProperty("Part", "Position", function(p)
	return p.CFrame.Position
end)
roblox.implementMethod("Model", "GetPivot", function(m)
	local p = m.PrimaryPart or parts(m)[1]
	return p.CFrame
end)
roblox.implementMethod("Model", "PivotTo", function(m, to)
	local from = m:GetPivot()
	for _, p in parts(m) do
		p.CFrame = to * from:ToObjectSpace(p.CFrame)
	end
end)

local function build(json)
	local ws = Instance.new("Folder")
	ws.Name = "Workspace"
	local cb = Instance.new("Folder")
	cb.Name = "ClaudeBlockout"
	cb.Parent = ws
	local dock = Instance.new("Folder")
	dock.Name = "Dock"
	dock.Parent = cb
	local models = {}
	local function modelAt(path)
		if models[path] then
			return models[path]
		end
		local parent = dock
		local acc = ""
		for name in string.gmatch(path, "[^/]+") do
			acc = if acc == "" then name else acc .. "/" .. name
			local m = models[acc]
			if not m then
				m = Instance.new(if acc == "Plots" then "Folder" else "Model")
				m.Name = name
				m.Parent = parent
				models[acc] = m
			end
			parent = m
		end
		return parent
	end
	for _, r in json.parts do
		if string.match(r.m, "^Plots/Plot[568]") then
			local p = Instance.new("Part")
			p.Name = r.n
			p.Size = Vector3.new(r.s[1], r.s[2], r.s[3])
			p.CFrame = CFrame.fromMatrix(
				Vector3.new(r.p[1], r.p[2], r.p[3]),
				Vector3.new(r.x[1], r.x[2], r.x[3]),
				Vector3.new(r.y[1], r.y[2], r.y[3])
			)
			local parent = modelAt(r.m)
			p.Parent = parent
			if r.n == "TrainerRide" and string.match(r.m, "/TrainerRide$") then
				parent.PrimaryPart = p
			end
		end
	end
	-- an Edit picture on each spot, as trainer_edit.luau leaves one
	for _, name in { "Plot5", "Plot6", "Plot8" } do
		local plot = models["Plots/" .. name]
		local spot = plot:FindFirstChild("TrainerSpot")
		local m = Instance.new("Model")
		m.Name = "TrainerStand"
		m:SetAttribute("EditPreview", true)
		local p = Instance.new("Part")
		p.Name = "Stand"
		p.CFrame = spot.CFrame + Vector3.new(0, 2, 0)
		p.Parent = m
		m.Parent = plot
	end
	-- another Edit picture, not the seahorse's: must not move
	local decoy = Instance.new("Model")
	decoy.Name = "OtherPreview"
	decoy:SetAttribute("EditPreview", true)
	local dp = Instance.new("Part")
	dp.Name = "Stand"
	dp.CFrame = CFrame.new(-90, 3, -60)
	dp.Parent = decoy
	decoy.Parent = models["Plots/Plot6"]
	return ws
end

-- (the test builds the plots at hub.json's own x, so the loader's ORIGIN is taken out)
local source, origins = string.gsub(fs.readFile(ROOT .. "/tools/studio/seahorse_ends.luau"), "local ORIGIN_X = 3000", "local ORIGIN_X = 0", 1)
assert(origins == 1, "no ORIGIN_X line in seahorse_ends.luau")
local function run(ws, check)
	local src = if check then string.gsub(source, "local CHECK = false", "local CHECK = true", 1) else source
	local game = {
		GetService = function()
			return {
				IsRunning = function()
					return false
				end,
			}
		end,
	}
	local f = luau.load(src, { environment = { workspace = ws, game = game, Vector3 = Vector3, CFrame = CFrame } })
	return f()
end

local function snapshot(ws)
	local out = {}
	for _, d in ws:GetDescendants() do
		if d:IsA("BasePart") then
			out[d:GetFullName()] = d.CFrame.Position
		end
	end
	return out
end

local fails = 0
local function expect(ok, what)
	print((if ok then "ok   " else "FAIL ") .. what)
	if not ok then
		fails += 1
	end
end

local old, new = serde.decode("json", fs.readFile(OLD)), serde.decode("json", fs.readFile(NEW))
local ws = build(old)
local before = snapshot(ws)
local said = run(ws, true)
print(said)
expect(string.find(said, "would move 12", 1, true) ~= nil, "check mode: 12 to move")
local same = true
for k, v in snapshot(ws) do
	same = same and (v - before[k]).Magnitude < 1e-6
end
expect(same, "check mode moves nothing")

said = run(ws, false)
print(said)
expect(
	string.find(said, "moved 12", 1, true) ~= nil and string.find(said, "2 Edit pictures", 1, true) ~= nil,
	"moves 12 and 2 pictures"
)
-- every part of the three plots now where the NEW hub.json has it (orientation too)
local want = build(new)
local function list(of)
	local out = {}
	for _, d in of:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Stand" then
			table.insert(out, d)
		end
	end
	return out
end
local gotList, wantList = list(ws), list(want)
local worst, n = if #gotList == #wantList then 0 else math.huge, 0
for i, d in wantList do
	local g = gotList[i]
	n += 1
	if g.Name ~= d.Name then
		worst = math.huge
	else
		worst = math.max(
			worst,
			(g.CFrame.Position - d.CFrame.Position).Magnitude,
			(g.CFrame.LookVector - d.CFrame.LookVector).Magnitude,
			(g.CFrame.UpVector - d.CFrame.UpVector).Magnitude
		)
	end
end
-- and the test can fail: the old build does not match the new
local oldList, moved = list(build(old)), 0
for i, d in wantList do
	if (oldList[i].CFrame.Position - d.CFrame.Position).Magnitude > 1e-3 then
		moved += 1
	end
end
expect(moved == 16, "the old and new hub.json differ in exactly 16 parts of these plots (" .. moved .. ")")
expect(worst < 1e-3, string.format("all %d parts of Plot5/6/8 match the new hub.json (worst %.5f)", n, worst))
-- the pictures went with their spots; Plot5's stayed
for _, name in { "Plot5", "Plot6", "Plot8" } do
	local plot = ws.ClaudeBlockout.Dock.Plots:FindFirstChild(name)
	local d = plot.TrainerStand.Stand.CFrame.Position - plot.TrainerSpot.CFrame.Position
	expect((d - Vector3.new(0, 2, 0)).Magnitude < 1e-4, name .. ": the Edit picture stands on its spot")
end

expect(
	(ws.ClaudeBlockout.Dock.Plots.Plot6.OtherPreview.Stand.CFrame.Position - Vector3.new(-90, 3, -60)).Magnitude < 1e-6,
	"another Edit picture in the plot stays"
)

said = run(ws, false)
print(said)
expect(string.find(said, "already done: all 12", 1, true) ~= nil, "a second run moves nothing")

-- a place where one part was moved by hand: refused, nothing moved
local ws2 = build(old)
local board = ws2.ClaudeBlockout.Dock.Plots.Plot8.PlotBoard
board.CFrame = board.CFrame + Vector3.new(0, 0, 3)
local b2 = snapshot(ws2)
said = run(ws2, false)
print(said)
same = true
for k, v in snapshot(ws2) do
	same = same and (v - b2[k]).Magnitude < 1e-6
end
expect(
	string.find(said, "refused", 1, true) ~= nil and string.find(said, "Plot8.PlotBoard", 1, true) ~= nil and same,
	"a hand-moved part: refused, named, nothing moved"
)
print(if fails == 0 then "ALL PASS" else fails .. " FAILED")
process.exit(if fails == 0 then 0 else 1)
