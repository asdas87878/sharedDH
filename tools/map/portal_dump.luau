--!nocheck
-- Runs the portal's builder (src/client/Controllers/PortalController/Build.luau) outside Roblox, in lune, and prints
-- every seen part (where, size, colour, glow) and the counts as JSON, posed at time T. tools/map/portal_preview.py
-- draws it. lune run tools/map/portal_dump.luau [T]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local process = require("@lune/process")

local T = tonumber(process.args[1] or "0") or 0
-- (Random: lune has none; a small LCG is enough for the dam's colours)
local RandomShim = {}
function RandomShim.new(seed)
	local s = seed
	local r = {}
	local function nx()
		s = (s * 1103515245 + 12345) % 2147483648
		return s / 2147483648
	end
	function r:NextNumber()
		return nx()
	end
	function r:NextInteger(a, b)
		return a + math.floor(nx() * (b - a + 1))
	end
	return r
end
local env = setmetatable({
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	Enum = roblox.Enum,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	Random = RandomShim,
}, { __index = _G })
local source = fs.readFile("src/client/Controllers/PortalController/Build.luau")
local Build = luau.load(source, { debugName = "Build", environment = env })()
local site = Build.site(roblox.Vector3.new(-224, -354.1, 2440), 0)
local built = Build.build(site, nil, { Parts = 950, Moving = 330, Lights = 3, Particles = 16 })
Build.pose(built, T, function(parts, goals)
	for i, p in parts do
		p.CFrame = goals[i]
	end
end)
local out = {}
local inv = site.Base:Inverse()
for _, p in built.Model:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local cf = inv * p.CFrame -- (in the portal's frame)
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
		table.insert(out, {
			p = { x, y, z },
			r = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
			s = { p.Size.X, p.Size.Y, p.Size.Z },
			c = { math.floor(p.Color.R * 255 + 0.5), math.floor(p.Color.G * 255 + 0.5), math.floor(p.Color.B * 255 + 0.5) },
			n = p.Material == roblox.Enum.Material.Neon,
		})
	end
end
local c = built.Count
print(serde.encode("json", {
	parts = out,
	count = {
		parts = c.Parts,
		moving = c.Moving,
		lights = c.Lights,
		rate = c.Rate,
		orange = c.Orange,
		purple = c.Purple,
		bands = c.Bands,
	},
	px = site.PX,
	floor = site.FloorY,
}))
