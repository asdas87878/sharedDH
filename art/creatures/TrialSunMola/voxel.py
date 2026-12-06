"""Sun Mola (trial): the fourth fish of The Golden Core, its giant. An ocean sunfish that is the sun: a great flat
disc of molten orange, on each flank a core of white-gold light inside a gold ring with twelve gold rays round it,
the rim a deeper red; its two tall fins are flames with a core of light that scull from side to side, the scalloped
rudder behind is a row of gold points, a round dark mouth and a lit eye in a gold rim. Our own design from the name
on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Sun Mola (trial)", "THE GOLDEN CORE", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#FF7A1A", "ember": "#DB4A12", "under": "#8A2E0E", "leaf": "#FFC928", "maw": "#2A1608", "glow": "#FFF3B8"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+", "ember"]}]
FRAME, ORTHO = 11.5, 190.0
HEAD = (-56, 2)

X0, X1, HALF = -66, 60, 46  # the disc from nose to rudder, and how far it reaches up and down from its middle
ZONES = ((X0, 2), (-42, 6), (30, 3))  # where the slices change length: (from x, cubes to a slice)
PIECES = (("Body", X0), ("Tail", 48))
SUN = (3, 0)  # the middle of the sun on the flank
CORE, RING, RAY0, RAYS = 15.0, 19.0, 23.0, (39.0, 34.0)  # the core of light, the gold ring, where a ray begins, long and short rays
FIN = ((0.0, 0.0), (34.0, 0.0), (39.0, 42.0), (29.0, 45.0))  # a tall fin: (back, up) from its root
PECTORAL = ((0, -4), (9, -5), (20, 5), (14, 10), (0, 5))  # a side fin: (out, back) from its root


def row(x):
    """slice x: (cubes out, bottom, top). The outline is a blunt oval cut off square behind; the sides are flat"""
    start, step = [(a, w) for a, w in ZONES if a <= x][-1]
    at = start + ((x - start) // step) * step + step / 2
    top = HALF * (1 - min(abs(at) / (66.0 if at < 0 else 78.0), 1.0) ** 2.5) ** 0.4
    n = 4 + 10 * math.sin(math.pi / 2 * min((at - X0) / 26, 1.0)) if at < 24 else 14 - 8 * ((at - 24) / 36) ** 1.2
    return (round(n), -round(top), round(top))


ROWS = {x: row(x) for x in range(X0, X1)}
SEAT = (-12, ROWS[-12][2], 10.5)


def steps(n):
    """corners for a slice n cubes out: a flat side with its edges rounded over three rows"""
    r, out = min(n, 5), []
    for i in range(r):
        inset = round(r - math.sqrt(r * r - (r - i - 0.5) ** 2))
        if inset >= 1:
            out.append((inset, 1))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}


def pose(parts, phase):
    """it sculls: the two tall fins lean to the same side together, and the rudder sways a little behind them"""
    lean = math.radians(16) * math.sin(phase)
    parts["Dorsal"].rotation_euler.x = lean
    parts["Anal"].rotation_euler.x = -lean
    parts["Tail"].rotation_euler.z = math.radians(5) * math.sin(phase - 0.8)


def build(m):
    # the disc: flat sides, slices two cubes long round the nose, six along the middle, three behind; the rudder a part
    parts, prev, starts_at = {}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, 0), list(parts)[-1] if parts else None)
            if prev:
                fn, fbot, ftop, fcut = prev
                clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    whole = list(parts.values())
    body, tail = parts["Body"], parts["Tail"]

    # the colours of the disc: a deeper red at the rim above, a dark underside, a gold band on the rudder
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was != "hide":
                continue
            top = ROWS[i][2]
            if i >= X1 - 6:
                part.cells[(i, j, k)] = "leaf"
            elif k < -0.72 * top:
                part.cells[(i, j, k)] = "under"
            elif (abs(i + 0.5) / (66.0 if i < 0 else 78.0)) ** 2.5 + (abs(k + 0.5) / HALF) ** 2.5 > 0.8 or k >= top - 3:
                part.cells[(i, j, k)] = "ember"

    # the sun on each flank: a core of light, a gold ring, twelve gold rays, long and short in turn
    core, gold = set(), set()
    for a in range(-40, 41):
        for b in range(-40, 41):
            r, t = math.hypot(a + 0.5, b + 0.5), math.degrees(math.atan2(b + 0.5, a + 0.5)) % 360
            if r < CORE:
                core.add((SUN[0] + a, SUN[1] + b))
            elif r < RING:
                gold.add((SUN[0] + a, SUN[1] + b))
            elif r >= RAY0:
                ray = round(t / 30) % 12
                reach = RAYS[ray % 2]
                off = abs((t - ray * 30 + 180) % 360 - 180)
                if r < reach and off <= 9.5 * (reach - r) / (reach - RAY0) + 0.8:
                    gold.add((SUN[0] + a, SUN[1] + b))
    vl.stamp(whole, gold, "leaf")
    vl.stamp(whole, core, "glow")

    back = {(x, j) for x in range(-58, 46) for j in (0, 1) if not -22 < x < -2}
    vl.stamp(whole, back, "leaf", top=True)
    vl.stamp(whole, {(x, 0) for x, j in back}, "glow", top=True)

    # the face: a round dark mouth cut into the nose, a lit eye in a gold rim
    for c in [c for c in body.cells if c[0] < X0 + 4 and abs(c[1]) <= 2 and -4 <= c[2] <= 2 and not (abs(c[1]) == 2 and c[2] in (-4, 2))]:
        del body.cells[c]
    for c in body.cells:
        if c[0] < X0 + 5 and abs(c[1]) <= 3 and -5 <= c[2] <= 3:
            body.cells[c] = "leaf" if c[0] < X0 + 1 else "maw"
    near = [(a, b, math.hypot(a, b)) for a in range(-7, 8) for b in range(-7, 8)]
    ex, ez = -52, 9
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 6.2}, "leaf")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 5.0}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if 1.9 < r < 3.9}, "glow")

    # the two tall fins: flames in the deeper red, a gold leading edge and a core of light; each a part, so they scull
    along = (1.0, 0.0, 0.0)
    for name, sign in (("Dorsal", 1), ("Anal", -1)):
        z = sign * (min(ROWS[x][2] for x in range(16, 44)) - 2.5)
        fin = m.part(name, (30, 0, z), "Body")
        o, up, thin = (16.0, 0.0, z), (0.0, 0.0, float(sign)), (0.0, float(sign), 0.0)
        vl.slab(fin, o, along, up, thin, FIN, 3.0, "ember")
        for (a0, b0), (a1, b1), colour, half in (((3.0, 1.5), (29.4, 42.0), "leaf", 1.0), ((12.0, 3.0), (33.0, 38.0), "glow", 2.3)):
            p0, p1 = (vl.add(vl.add(o, vl.mul(along, a)), vl.mul(up, b)) for a, b in ((a0, b0), (a1, b1)))
            rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
            for face in (1.5, -1.5):
                vl.box(fin, p0, p1, rib, thin, -half, half, face - 0.15, face + 0.15, colour)

    # the rudder: seven gold points fanned out behind
    for i in range(-3, 4):
        base, tip = (X1 - 1.5, 0.0, 9.0 * i), (X1 + 15.0 - abs(i), 0.0, 10.8 * i)
        aim = vl.unit(vl.sub(tip, base))
        vl.point(tail, base, aim, (0.0, 1.0, 0.0), vl.cross(aim, (0.0, 1.0, 0.0)), 2.2, 4.2, tip, "leaf")

    # the side fins: a small red paddle each with a line of light
    for side in (1, -1):
        o = (-45.0, side * (ROWS[-45][0] - 2.5), -11.0)
        across = vl.unit((0.0, side * 1.0, -0.3))
        back = (1.0, 0.0, 0.0)
        thin = vl.unit(vl.cross(across, back))
        vl.slab(body, o, across, back, thin, PECTORAL, 1.6, "ember")
        p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in ((2, 0), (16, 5.5)))
        rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
        for sign in (1, -1):
            face = sign * 0.8
            vl.box(body, p0, p1, rib, thin, -0.6, 0.6, face - 0.15, face + 0.15, "glow")
