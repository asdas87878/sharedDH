"""Gold Flake Fish (trial): the first fish of The Golden Core. A deep, hump-backed fish of rose gold whose scales are
flakes of gold leaf: square flakes in two tones of gold laid flush over the flank in a brick bond, thick at the
shoulder and thinning toward the tail, some curling a cube proud; a wave of lit flakes runs down the flank; the fins
are built of the same flakes and the tail fan breaks up into loose ones. A bare rose-gold face with a lit eye in a
gold rim. Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Gold Flake Fish (trial)", "THE GOLDEN CORE", "RARE"
U = 0.5
PALETTE = {"hide": "#F0957F", "under": "#A04E4C", "fin": "#D2665A", "leaf": "#FFC928", "amber": "#F59A1B", "maw": "#2A1608", "glow": "#FFF3B8"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 5.6, 82.0

X0, X1 = -59, 46
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 3, -3, 3), (-55, 5, -6, 6), (-50, 7, -9, 10), (-42, 9, -13, 15), (-30, 11, -16, 19), (-12, 11, -17, 19),
        (6, 9, -13, 14), (22, 7, -9, 10), (34, 4, -6, 7), (X1, 3, -4, 5))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every three cubes"""
    at = X0 + ((x - X0) // 3) * 3 + 1.5
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 10), ("T2", 22), ("T3", 34))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [4, 7, 11], "phaseStep": 0.7, "headCounter": 2}
FLAKES_FROM = -38  # the face in front of this is bare
PECTORAL = ((0, -3), (8, -4), (22, 7), (6, 5), (0, 3))  # a side fin: (out, back) from its root
PELVIC = ((0, -2), (5, -2), (12, 5), (4, 4), (0, 2))
SEAT_X = -28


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


def rnd(a, b, salt=0):
    """a fixed number from 0 to 1 for a pair of whole numbers"""
    v = math.sin(a * 12.9898 + b * 78.233 + salt * 37.719) * 43758.5453
    return v - math.floor(v)


def flake(x, k):
    """which flake the cube at (x, k) belongs to: a flake is a slice long and four cubes tall, in a brick bond"""
    s = (x - X0) // 3
    return s, (k - 2 * (s % 2)) // 4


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
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 5) for x in range(X0, X1 + 1, 2)), "hide", "under")

    # the flakes: gold leaf in two tones, thick at the shoulder and thinner toward the tail; a wave of lit ones
    gold, shade, light, proud = set(), set(), set(), set()
    for x in range(FLAKES_FROM, X1):
        n, bot, top = ROWS[x]
        corner = sum(rows for _, rows in CUTS[x])
        for k in range(bot, top):
            s, r = flake(x, k)
            xc, kc = X0 + 3 * s + 1.5, 4 * r + 2 * (s % 2) + 2
            wave = mid(x) + 1 + min(6.0, (top - bot) * 0.2) * math.sin((xc + 30) / 10.0)
            if -35 < xc < 38 and abs(kc - wave) < 2.0:
                light.add((x, k))
                continue
            dens = 0.74 if xc < 6 else max(0.74 - (xc - 6) * 0.015, 0.22)
            v = rnd(s, r)
            if v < dens * 0.6:
                gold.add((x, k))
                low = 4 * r + 2 * (s % 2)
                if rnd(s, r, 1) < 0.2 and xc < 20 and low >= bot + corner and low + 4 <= top - corner:
                    proud.add((x, k))
            elif v < dens:
                shade.add((x, k))
    vl.stamp(whole, gold, "leaf", on="hide")
    vl.stamp(whole, shade, "amber", on="hide")
    vl.stamp(whole, light, "glow", on="hide")
    above = {"leaf": set(), "amber": set()}
    for x in range(FLAKES_FROM, X1):
        s = (x - X0) // 3
        for j in range(0, ROWS[x][0] + 1):
            r = (j + (s % 2)) // 3
            v = rnd(s, r, 5)
            bare = abs(x - SEAT_X) < 9 and j < 6
            if not bare and v < 0.55:
                above["leaf" if v < 0.33 else "amber"].add((x, j))
    for colour, cells in above.items():
        vl.stamp(whole, cells, colour, top=True, on="hide")
    for x, k in proud:  # a flake that curls: the same flake again, a cube proud of the flank
        for side in (1, -1):
            part_at(x).cells[(x, side * (ROWS[x][0] + 1), k)] = "leaf"

    # the face: a lit eye in a gold rim, a mouth turned up, the edge of the gill plate
    near = [(a, b, math.hypot(a, b)) for a in range(-6, 7) for b in range(-6, 7)]
    ex, ez = -48, mid(-48) + 3
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 5.4}, "leaf")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.2}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if 1.5 < r < 3.3}, "glow")
    vl.stamp(whole, {(x, mid(x) - 2 + (x - X0) // 4) for x in range(X0, -52)}, "maw")
    gz = mid(-40)
    vl.stamp(whole, {(-42 + round(3 * math.cos((k - gz) / 7.5)), k) for k in range(gz - 9, gz + 11)}, "under", on="hide")

    # the fins on the middle line, built of flakes three cubes square: a sail behind the rider, one under the tail
    def fin(x, k, colour, wide=0):
        for j in range(-wide, wide + 1):
            part_at(x).cells[(x, j, k)] = colour

    for x in range(-17, 10):
        s = (x - X0) // 3
        t = (3 * s + 1.5 + X0 + 17) / 27
        h = 3 * max(round((18 * (t / 0.3) ** 0.8 if t < 0.3 else 18 * (1 - (t - 0.3) / 0.7) ** 0.7 + 1) / 3), 1)
        top = max(ROWS[a][2] for a in range(X0 + 3 * s, X0 + 3 * s + 3))
        for k in range(top, top + h):
            b = (k - top) // 3
            fin(x, k, "leaf" if b == h // 3 - 1 else "amber" if rnd(s, b, 2) < 0.3 else "fin", 1 if k < top + 3 else 0)
    for x in range(13, 22):
        s = (x - X0) // 3
        bot = min(ROWS[a][1] for a in range(X0 + 3 * s, X0 + 3 * s + 3))
        for k in range(bot - (6 if s % 3 == 1 else 3), bot):
            fin(x, k, "leaf" if k < bot - 3 or s % 3 != 1 else "fin")

    # the tail fan: flakes three cubes square, forked, the last of them loose
    tz = mid(X1 - 1)
    for a in range(0, 24):
        c = a // 3
        reach = min(3 * (c + 1), 21)
        notch = 3 * (c - 4)
        for b in range(-reach, reach):
            bi = b // 3
            if min(abs(3 * bi), abs(3 * bi + 3)) < notch:
                continue
            x, k = X1 - 2 + a, tz + b
            colour = "leaf" if c == 7 or rnd(c, bi, 3) < 0.3 else "amber" if rnd(c, bi, 3) < 0.5 else "fin"
            for j in ((-1, 0, 1) if c < 2 and -4 <= b < 4 else (0,)):
                if not any((x, j, k) in p.cells for p in whole):
                    tail.cells[(x, j, k)] = colour
    for c, bi, colour in ((8, 5, "leaf"), (8, -6, "leaf"), (9, 2, "glow"), (9, -3, "leaf"), (10, 5, "leaf"), (10, -5, "glow"), (9, -8, "amber"), (9, 7, "leaf"), (11, 1, "leaf"), (11, -2, "amber"), (12, 4, "leaf"), (12, -6, "leaf"), (13, -1, "glow"), (14, 3, "amber")):
        for a in (0, 1):
            for b in (0, 1):
                tail.cells[(X1 - 2 + 3 * c + a, 0, tz + 3 * bi + b)] = colour

    # the side fins: a rose-gold blade each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-33, 5.0, -0.45, PECTORAL, 1.6, ((2, 0), (18, 5.5))), (-6, 7.0, -0.7, PELVIC, 1.4, None)):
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
