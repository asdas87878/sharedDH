--!nocheck
-- Checks the portal's sums outside Roblox (lune): where it stands in lap 2, the face and the canyon tests the pull uses,
-- and the counts against Config.Portal's caps. lune run tools/map/portal_sums_check.luau
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local RandomShim = {
	new = function(seed)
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
	end,
}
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
local Build = luau.load(fs.readFile("src/client/Controllers/PortalController/Build.luau"), { environment = env })()
local V = roblox.Vector3
local shift = V.new(-224, -354.1, 2440) -- Config.Endless ShiftX, ShiftY, To - From
local fails = 0
local function check(what, ok, detail)
	print((if ok then "ok   " else "FAIL ") .. what .. (if detail then "  (" .. detail .. ")" else ""))
	if not ok then
		fails += 1
	end
end
local site = Build.site(shift, 2)
local b = Build.build(site, nil, { Parts = 950, Moving = 330, Lights = 3, Particles = 16 })
local c = b.Centre
local F = c.LookVector
-- lap 2's neck, from progression-2.md: lane middle world (2,614.3, -2,668.0, 26,107.3), the floor -2,675.8 or so
local floorWorld = site.Base.Position.Y + site.FloorY
check("lap 2 floor height", math.abs(floorWorld - (-1967.8 - 708.2)) < 1, string.format("%.1f", floorWorld))
check(
	"lap 2 near the plan's site",
	(V.new(c.Position.X, 0, c.Position.Z) - V.new(2614.3, 0, 26107.3)).Magnitude < 250,
	tostring(c.Position)
)
local ahead = c.Position - F * 300 + V.new(0, -150, 0) -- 300 studs before the face, at herd height
local d, off = Build.face(b, ahead)
check("300 before the face", math.abs(d - 300) < 0.01, string.format("d %.1f off %.1f", d, off))
check("in the canyon", Build.across(b, ahead))
local past = c.Position + F * 50
check("past the face is negative", (Build.face(b, past)) < 0)
local wide = c.Position - F * 100 + site.Base.RightVector * 2000
check("off to the side of the canyon is not across", not Build.across(b, wide))
local over = c.Position - F * 100 + V.new(0, 900, 0)
check("over the cliff tops is not across", not Build.across(b, over))
local cnt = b.Count
check("parts", cnt.Parts <= 950, tostring(cnt.Parts))
check("moving", cnt.Moving <= 330, tostring(cnt.Moving))
check("lights", cnt.Lights <= 3, tostring(cnt.Lights))
check("particles", cnt.Rate <= 16, tostring(cnt.Rate))
local ratio = cnt.Orange / cnt.Purple
check("orange to purple about even", ratio > 0.8 and ratio < 1.25, string.format("%.2f", ratio))
check("orange in the middle", cnt.Bands[1].Orange > cnt.Bands[1].Purple)
check("purple on the rim", cnt.Bands[4].Purple > cnt.Bands[4].Orange)
-- the stand-in destination is two laps back: the same place in lap 0
local to = ahead - shift * 2
check("stand-in comes out in lap 0", math.abs(to.Z - (ahead.Z - 4880)) < 0.01, string.format("z %.0f", to.Z))
print(if fails == 0 then "all good" else fails .. " failed")
