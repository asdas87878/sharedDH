"""Solar Thresher (trial): the third fish of The Golden Core. A thresher shark of dark bronze whose tail is a blade
of sunlight as long as its body: four gold plates in four parts, each with a broad core of light, that whip behind it.
A line of light runs down the flank like the sun's rim, three flares loop up from it, five lit gill slits, a lit eye
in a gold rim, a sun drawn on the brow in front of the rider, dark fins with a lit rib. Our own design from the name
on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Solar Thresher (trial)", "THE GOLDEN CORE", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#9C5B26", "under": "#3F2411", "fin": "#4A2C16", "leaf": "#FFC928", "maw": "#2A1608", "glow": "#FFF3B8"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 8.8, 130.0
HEAD = (-54, 0)

X0, X1 = -64, 56
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 2, -2, 2), (-60, 5, -5, 5), (-54, 8, -8, 9), (-44, 11, -12, 13), (-28, 13, -16, 16), (-8, 13, -15, 16),
        (14, 10, -11, 12), (34, 6, -6, 8), (48, 5, -5, 7), (X1, 5, -5, 6))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every three cubes"""
    at = X0 + ((x - X0) // 3) * 3 + 1.5
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 8), ("T2", 29), ("T3", 44))
BLADE = ((0.0, 0.0), (24.0, 14.0), (50.0, 27.0), (76.0, 37.0), (106.0, 43.0))  # the tail blade's middle line, from its root
WIDE = (9.0, 12.5, 11.0, 8.0, 0.8)  # how wide the blade is at each of those points
THICK = (3.0, 2.4, 1.8, 1.2)  # each plate thinner than the one before, so no two faces share a plane
SWIM = {"chain": [name for name, _ in PIECES] + ["S1", "S2", "S3"], "amplitudes": [3, 5, 8, 5, 6, 7], "phaseStep": 0.7, "headCounter": 2}
SUN = (-16, 7.0)  # the sun that rises from the flank line: its middle, how far its disc reaches
PECTORAL = ((0, -5), (12, -6), (38, 14), (34, 17), (8, 9), (0, 5))  # a side fin: (out, back) from its root
PELVIC = ((0, -2), (5, -2), (13, 6), (4, 4), (0, 2))
DORSAL = ((0.0, 0.0), (17.0, 0.0), (22.0, 19.0), (15.0, 20.0))  # the fin on the back: (back, up) from its root
LOBE = ((0.0, 2.0), (9.0, -13.0), (13.0, -13.0), (8.0, 2.0))  # the tail's lower lobe
SEAT_X = -30


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """round corners for a slice n cubes out: a step to every row (every two rows on the big slices)"""
    if n < 1:
        return []
    q, out = (1 if n < 8 else 2), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round(n - math.sqrt(n * n - (n - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def build(m):
    # the body: a round slice to every three cubes; the tail in three parts, each reaching a slice into the one in front
    parts, prev, starts_at = {}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, mid(x)), list(parts)[-1] if parts else None)
            if prev:
                fn, fbot, ftop, fcut = prev
                clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    whole = list(parts.values())
    body, tail = parts["Body"], parts["T3"]

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 4) for x in range(X0, X1 + 1, 2)), "hide", "under")

    for part in whole:  # a third tone: the flank under the line is a tone darker
        for (i, j, k), was in list(part.cells.items()):
            if was == "hide" and k < mid(i):
                part.cells[(i, j, k)] = "hide-"

    # the horizon: a line of light down the flank over a line of gold, and half a sun inside a halo rising from it
    line = {(x, mid(x) + 1 + d) for x in range(-30, X1) for d in ((0, 1) if x < 14 else (0,))}
    sx, sz = SUN[0], mid(SUN[0]) + 2
    for a in range(-14, 15):
        for b in range(0, 15):
            r, t = math.hypot(a, b), math.degrees(math.atan2(b, a))
            if r < SUN[1] or abs(r - 10.6) < 0.9:
                line.add((sx + a, sz + b))
    for x in range(8, X1 - 6, 6):  # short rays along the line, dying away toward the tail
        line |= {(x, mid(x) + 2 + d) for d in range(max(4 - (x - 8) // 12, 1))}
    vl.stamp(whole, {(x, mid(x)) for x in range(-30, X1)}, "leaf")
    vl.stamp(whole, line, "glow")
    for part in whole:  # a gold cuff where the blade begins
        for c, was in list(part.cells.items()):
            if X1 - 3 <= c[0] and was.startswith("hide"):
                part.cells[c] = "leaf"

    # the face: five lit gill slits, a lit eye in a gold rim, a dark mouth under the snout, a sun on the brow
    vl.stamp(whole, {(x, k) for x in (-43, -40, -37, -34, -31) for k in range(mid(x) - 5, mid(x) + 6 - (x + 43) // 3)}, "glow")
    near = [(a, b, math.hypot(a, b)) for a in range(-6, 7) for b in range(-6, 7)]
    ex, ez = -52, mid(-52) + 3
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.5}, "leaf")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 3.5}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 2.2}, "glow")
    vl.stamp(whole, {(x, mid(x) - 4) for x in range(-59, -48)} | {(-48, mid(-48) - 3), (-47, mid(-47) - 2)}, "maw")
    bx = -44
    brow = {(bx + a, abs(b)) for a, b, r in near if r < 3.3}
    brow |= {(bx + round(r * math.cos(t * math.pi / 4)), abs(round(r * math.sin(t * math.pi / 4)))) for t in range(8) for r in (5, 6)}
    vl.stamp(whole, brow, "glow", top=True)

    # the fin on the back: a dark blade with a gold leading edge and a rib of light
    side, up, thin = (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)
    fx = -16
    o = (float(fx), 0.0, min(ROWS[x][2] for x in range(fx, fx + 18)) - 1.6)
    vl.slab(body, o, side, up, thin, DORSAL, 2.0, "fin")
    for (a0, b0), (a1, b1), colour, half in (((1.5, 2.5), (15.5, 18.5), "leaf", 1.0), ((7.0, 2.5), (18.0, 17.0), "glow", 0.6)):
        p0, p1 = (o[0] + a0, 0.0, o[2] + b0), (o[0] + a1, 0.0, o[2] + b1)
        rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
        for sign in (1, -1):
            vl.box(body, p0, p1, rib, thin, -half, half, sign * 1.0 - 0.15, sign * 1.0 + 0.15, colour)

    for sign, z in ((1, ROWS[30][2] - 1.2), (-1, ROWS[30][1] + 1.2)):
        vl.slab(parts["T2"], (30.0, 0.0, z), side, (0.0, 0.0, float(sign)), thin, ((0.0, 0.0), (8.0, 0.0), (11.0, 6.0), (8.0, 6.5)), 1.4, "fin")

    # the tail: a short dark lower lobe, and the blade of sunlight in four gold plates, each with a core of light
    tz = mid(X1 - 1)
    vl.slab(tail, (X1 - 10.0, 0.0, tz - 1.0), side, up, thin, LOBE, 1.8, "fin")
    root = (X1 - 4.0, 0.0, tz + 1.0)
    pts = [(root[0] + a, 0.0, root[2] + b) for a, b in BLADE]
    dirs = [vl.unit(vl.sub(q, p)) for p, q in zip(pts, pts[1:])]
    norm = [(-d[2], 0.0, d[0]) for d in dirs]
    piece = tail
    for i in range(4):
        if i:
            piece = m.part("S%d" % i, pts[i], piece.name)
        start = vl.sub(pts[i], vl.mul(dirs[i], 2.0)) if i else pts[i]
        h0 = WIDE[i] / 2 - (0.9 if i else 0.0)
        h1 = WIDE[i + 1] / 2
        n1 = vl.unit(vl.add(norm[i], norm[i + 1])) if i < 3 else norm[i]
        corners = [vl.sub(start, vl.mul(norm[i], h0)), vl.sub(pts[i + 1], vl.mul(n1, h1)), vl.add(pts[i + 1], vl.mul(n1, h1)), vl.add(start, vl.mul(norm[i], h0))]
        vl.slab(piece, root, side, up, thin, [(c[0] - root[0], c[2] - root[2]) for c in corners], THICK[i], "leaf")
        core = 0.3 * min(WIDE[i], WIDE[i + 1]) if i < 3 else 1.1
        p0, p1 = vl.add(pts[i], vl.mul(dirs[i], -1.5 if i else 3.0)), vl.sub(pts[i + 1], vl.mul(dirs[i], 0.2 if i < 3 else 12.0))
        for sign in (1, -1):
            face = sign * THICK[i] / 2
            vl.box(piece, p0, p1, norm[i], thin, -core, core, face - 0.15, face + 0.15, "glow")

    # the side fins: a long dark blade each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-30, 7.0, -0.4, PECTORAL, 1.6, ((2, 0), (32, 13.0))), (10, 5.0, -0.7, PELVIC, 1.4, None)):
            n = ROWS[x][0]
            o = (float(x), side * (n - 2.5), mid(x) - drop)
            across = vl.unit((0.0, side * 1.0, lean))
            back = (1.0, 0.0, 0.0)
            thin = vl.unit(vl.cross(across, back))
            vl.slab(body, o, across, back, thin, shape, thick, "fin")
            if lit:
                p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in lit)
                rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
                for sign in (1, -1):
                    face = sign * thick / 2
                    vl.box(body, p0, p1, rib, thin, -0.6, 0.6, face - 0.15, face + 0.15, "glow")
