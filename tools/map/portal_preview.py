#!/usr/bin/env python3
"""Draws the portal's parts (tools/map/portal_dump.luau's JSON) as Studio would roughly see them from the rider's
approach, without Studio: flat-shaded boxes in perspective, the Underworld's fog (112, 93, 195 from 80 to 1,200 studs).
Good for judging the swirl's layout and colours while Studio is busy; the real look is Studio's.

  lune run tools/map/portal_dump.luau 0 > dump.json
  python3 tools/map/portal_preview.py dump.json out.png [--back 600] [--up 85] [--side 0] [--size 900]
"""
import argparse, json, math
from PIL import Image, ImageDraw

FOG = (112, 93, 195)
FOG_START, FOG_END = 80, 1200

ap = argparse.ArgumentParser()
ap.add_argument("dump")
ap.add_argument("out")
ap.add_argument("--back", type=float, default=600)
ap.add_argument("--up", type=float, default=85)
ap.add_argument("--side", type=float, default=0)
ap.add_argument("--size", type=int, default=900)
ap.add_argument("--fov", type=float, default=70)
a = ap.parse_args()
d = json.load(open(a.dump))
W = H = a.size
# the portal's frame: x right, y up, the way on is -z (f = -z). The camera stands `back` before the face.
px, floor = d["px"], d["floor"]
cam = (px + a.side, floor + a.up, a.back)  # z = +back: before the face
target = (px, floor + 200, 0)
fwd = [target[i] - cam[i] for i in range(3)]
n = math.sqrt(sum(v * v for v in fwd)); fwd = [v / n for v in fwd]
right = [-fwd[2], 0, fwd[0]]
n = math.sqrt(sum(v * v for v in right)); right = [-v / n for v in right]
upv = [right[1] * fwd[2] - right[2] * fwd[1], right[2] * fwd[0] - right[0] * fwd[2], right[0] * fwd[1] - right[1] * fwd[0]]
if upv[1] < 0:
    upv = [-v for v in upv]; right = [-v for v in right]
focal = (H / 2) / math.tan(math.radians(a.fov / 2))

def proj(p):
    v = [p[i] - cam[i] for i in range(3)]
    z = sum(v[i] * fwd[i] for i in range(3))
    if z < 1:
        return None
    x = sum(v[i] * right[i] for i in range(3)); y = sum(v[i] * upv[i] for i in range(3))
    return (W / 2 + focal * x / z, H / 2 - focal * y / z, z)

def fogged(c, dist, neon):
    f = min(max((dist - FOG_START) / (FOG_END - FOG_START), 0), 1)
    if neon:
        f *= 0.55
    return tuple(int(c[i] * (1 - f) + FOG[i] * f) for i in range(3))

LIGHT = [0.3, 0.8, 0.5]
polys = []
for part in d["parts"]:
    p, r, s = part["p"], part["r"], part["s"]
    ax = [(r[0], r[3], r[6]), (r[1], r[4], r[7]), (r[2], r[5], r[8])]  # columns: the part's x, y, z
    h = [s[0] / 2, s[1] / 2, s[2] / 2]
    for k in range(3):
        for sign in (-1, 1):
            nrm = [ax[k][i] * sign for i in range(3)]
            centre = [p[i] + nrm[i] * h[k] for i in range(3)]
            tocam = [cam[i] - centre[i] for i in range(3)]
            if sum(tocam[i] * nrm[i] for i in range(3)) <= 0:
                continue
            o = [j for j in range(3) if j != k]
            corners = []
            for su, sv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                q = [centre[i] + ax[o[0]][i] * h[o[0]] * su + ax[o[1]][i] * h[o[1]] * sv for i in range(3)]
                corners.append(proj(q))
            if any(c is None for c in corners):
                continue
            dist = math.sqrt(sum(v * v for v in tocam))
            lit = 1.0 if part["n"] else 0.62 + 0.38 * max(0, sum(nrm[i] * LIGHT[i] for i in range(3)))
            col = tuple(min(255, int(c * lit)) for c in part["c"])
            polys.append((dist, [(c[0], c[1]) for c in corners], fogged(col, dist, part["n"])))
img = Image.new("RGB", (W, H), FOG)
dr = ImageDraw.Draw(img)
# a floor: the canyon's floor colour under the fog
fl = []
for q in ((px - 700, floor, a.back + 50), (px + 700, floor, a.back + 50), (px + 700, floor, -400), (px - 700, floor, -400)):
    pr = proj(q)
    if pr:
        fl.append((pr[0], pr[1]))
if len(fl) == 4:
    dr.polygon(fl, fill=fogged((150, 132, 236), 400, False))
for dist, pts, col in sorted(polys, key=lambda t: -t[0]):
    dr.polygon(pts, fill=col)
img.save(a.out)
print(a.out, len(polys), "faces")
