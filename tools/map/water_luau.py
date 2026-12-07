"""Writes the Studio installer for the moving water (docs/design/water.md): tools/studio/greybox/98_water.luau, which
puts tools/map/water_look.luau into the map as a client script, ClaudeBlockout.Surface.WaterLook. Run it after the
map's own loader files (it is numbered to sort after them and before the check):
    python tools/map/water_luau.py
    node tools/studio/run_luau.js <studio_id> tools/studio/greybox/98_water.luau
The water shows when the game is played: the script builds it on the player's own machine."""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import json
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from water_zones import ZONES  # noqa: E402

source = open(os.path.join(ROOT, "tools", "map", "water_look.luau"), encoding="utf-8").read()
# the lands' water and the lane's line, baked in from the map as it was built (the map sits 3,000 studs along X)
info = json.load(open(os.path.join(ROOT, "art", "map", "greybox", "path.json")))
starts = [land["S0"] for land in info["Lands"]]


def c3(c):
    return f"Color3.fromRGB({c[0]}, {c[1]}, {c[2]})"


rows = ["{ %g, %g, %g }" % (r[1] + 3000, r[3], r[0]) for r in info["Path"]]
# SECOND=1: the second dive's water too (docs/design/second-dive.md; Config.SecondDive), the partner's map at x -12,000
# (tools/map/areas.py AREAS["second"]). Its line follows the main one's in LINE with its s past SECOND_S, and its lands
# follow in ZONES from there, so the script is unchanged: the camera's nearest point of the line is on the dive it is
# in (the two lines are 5,000 studs apart; a portal's jump is "far from where it was last" and looks along all of it).
# Each area's water is its haze (REGIONS "Water"), its specks its glow, the rest one deep land's way (the rules above).
SECOND_S = 1000000
if os.environ.get("SECOND") == "1":
    import areas
    area = areas.AREAS["second"]
    ox, _oy, oz = area["Origin"]
    info2 = json.load(open(os.path.join(ROOT, "art", "map", "areas", "second", "path.json")))

    def toward(c, to, t):
        return tuple(round(a + (b - a) * t) for a, b in zip(c, to))

    for k, (land, z) in enumerate(zip(info2["Lands"], area["Zones"])):
        w = z["water"]
        look = {"water": w, "see": 1500, "thick": 0.7, "tint": toward(w, (255, 255, 255), 0.85), "vivid": 0.05,
                "shafts": 0.45, "specks": z["glow"], "ceiling": toward(w, (255, 255, 255), 1 / 3)}
        if k == 0:
            # the first land's look once more, well before its start: the script mixes a land's first LOOK.Border
            # studs with the land before it, which would be the main dive's last
            starts.append(SECOND_S - 1000)
            ZONES = ZONES + [look]
        starts.append(SECOND_S + land["S0"])
        ZONES = ZONES + [look]
    rows += ["{ %g, %g, %d }" % (r[1] + ox, r[3] + oz, round(SECOND_S + r[0])) for r in info2["Path"]]

    # Both dives' endless laps (NULLROOM w1, 2026-12-07): the script looks for the line's nearest point, and from about
    # the Golden Core's 15th lap the main line's end is nearer than the second's, so its laps would get the Underworld's
    # water (and with these rows, the Underworld's far laps the Golden Core's). So each loop's stretch goes on in the
    # line, lap after lap, a point every 8 rows (192 studs), each with its own s: the same land's look all the way.
    import re

    config = open(os.path.join(ROOT, "src", "shared", "Config.luau"), encoding="utf-8").read()

    def laps_of(head):
        block = config[config.index(head):]
        block = block[:block.index("\n}") if head.startswith("Config.") else block.index("\n\t}")]
        num = {k: float(re.search(r"\n\s*%s = (-?[\d.]+)" % k, block).group(1)) for k in ("On", "From", "To", "ShiftX", "Laps")}
        return num if num["On"] == 1 else None

    def lap_rows(path, x0, z0, s0, loop, laps):
        out = []
        stretch = [r for r in path if loop["From"] <= r[3] + z0 <= loop["To"]][::8]
        for k in range(1, int(laps) + 1):
            for r in stretch:
                out.append("{ %g, %g, %d }" % (r[1] + x0 + loop["ShiftX"] * k, r[3] + z0 + (loop["To"] - loop["From"]) * k,
                                               round(s0 + r[0])))
        return out

    main_loop = laps_of("Config.Endless = {")
    if main_loop:
        rows += lap_rows(info["Path"], 3000, 0, 0, main_loop, main_loop["Laps"])
    second_loop = laps_of("\tLoop = {") if info2.get("Loop") else None
    if second_loop:
        rows += lap_rows(info2["Path"], ox, oz, SECOND_S, second_loop, second_loop["Laps"])
zones = ",\n\t".join("{ %.10g, %s, %d, %s, %g, %g, %s, %g, %s }" % (s0, c3(z["water"]), z["see"], c3(z["tint"]), z["vivid"], z["shafts"], c3(z["specks"]),
                                                                    z["thick"], c3(z["ceiling"]))
                       for s0, z in zip(starts, ZONES))
line = ",\n\t".join(", ".join(rows[k:k + 6]) for k in range(0, len(rows), 6))
assert "--ZONES--" in source and "--LINE--" in source
source = source.replace("--ZONES--", zones).replace("--LINE--", line)
assert "]==]" not in source
MESH = "rbxassetid://446556804"  # a plain cube from the Creator Store ("Smooth Cube", asset 446556868, free). The
# creatures' own box meshes were tried first: they are painted dark, and a mesh's paint darkens everything, foam included
out = '''--!nocheck
-- Generated by tools/map/water_luau.py from tools/map/water_look.luau: do not edit by hand.
local surface = workspace:FindFirstChild("ClaudeBlockout") and workspace.ClaudeBlockout:FindFirstChild("Surface")
assert(surface, "the map isn't loaded: run the grey-box loader first")
for _, old in surface:GetChildren() do
	if old.Name == "WaterLook" then
		old:Destroy()
	end
end
local layers = surface:FindFirstChild("WaterLayers") -- left by a look in Edit mode: they don't survive a save
if layers then
	layers:Destroy()
end
for _, sea in surface:GetChildren() do
	if sea:IsA("BasePart") and sea.Name == "SeaTile" then
		sea.Transparency = 0.35
	end
end
local s = Instance.new("Script")
s.Name = "WaterLook"
s.RunContext = Enum.RunContext.Client
s.Source = [==[%s]==]
-- the box mesh the layers are copies of: a plain unpainted cube from the Creator Store
local slab = game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri("%s"))
slab.Name, slab.Anchored, slab.CanCollide, slab.Size = "Slab", true, false, Vector3.new(4, 0.4, 4)
slab.CanTouch, slab.CanQuery = false, false
local kit = surface:FindFirstChild("WaterKit")
if kit then
	kit:Destroy()
end
kit = Instance.new("Model")
kit.Name = "WaterKit"
kit.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- so the mesh reaches every player wherever they are
slab.Transparency = 1
slab.Position = Vector3.new(3000, -30, -128) -- out of sight inside the hub's floor
slab.Parent = kit
kit.Parent = surface
s.Parent = surface
return "WaterLook installed in " .. surface:GetFullName() .. " (" .. #s.Source .. " characters): press Play to see it"
''' % (source, MESH)
path = os.path.join(ROOT, "tools", "studio", "greybox", "98_water.luau")
open(path, "w", encoding="utf-8", newline="").write(out)
print("written", path)
