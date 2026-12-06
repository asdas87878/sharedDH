"""Shear-jaw Edestus (trial): the third fish of Clockwork Deep. A shark of blued steel whose jaws are a pair of
shears: two curved steel blades with brass backs stand out past its snout, their inner edges saw teeth of orange
light, hinged on a brass bolt; a lit eye, gill slots, a line of light down the flank, panel seams with rivets, dark
steel fins. Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Shear-jaw Edestus (trial)", "CLOCKWORK DEEP", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#4A6C8C", "under": "#22344A", "fin": "#2A3F5A", "blade": "#D5DEE6", "brass": "#E2B24C", "maw": "#1C1210", "glow": "#FF6A14"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 7.0, 104.0
HEAD = (-66, 0)

X0, X1 = -62, 64
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 5, -5, 6), (-56, 8, -9, 9), (-44, 11, -13, 13), (-26, 13, -16, 16), (-6, 12, -15, 15), (16, 9, -10, 11),
        (36, 5, -5, 7), (52, 3, -3, 4), (X1, 2, -2, 3))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every three cubes"""
    at = X0 + ((x - X0) // 3) * 3 + 1.5
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 10), ("T2", 31), ("T3", 46))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [4, 7, 11], "phaseStep": 0.7, "headCounter": 2}
BLADE = 36  # how far a blade reaches past its root
SEAMS = (-8, 22)
PECTORAL = ((0, -4), (10, -5), (30, 10), (8, 7), (0, 4))  # a side fin: (out, back) from its root
PELVIC = ((0, -2), (5, -2), (13, 6), (4, 4), (0, 2))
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
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    def band(x0, x1, colour):
        """a band of colour right round the body"""
        for part in whole:
            for c, was in list(part.cells.items()):
                if x0 <= c[0] < x1 and was.startswith("hide"):
                    part.cells[c] = colour

    # the mouth: a wedge cut back into the head between the blades, its faces dark
    for c in [c for c in body.cells if c[0] < -53 and abs(c[2]) <= (-53 - c[0]) * 0.45]:
        del body.cells[c]

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 3) for x in range(X0, X1 + 1, 2)), "hide", "under")
    for (i, j, k) in list(body.cells):
        if i < -52 and any((i, j, k + d) not in body.cells and abs(k + d) <= (-53 - i) * 0.45 for d in (1, -1)):
            body.cells[(i, j, k)] = "maw"

    # steel plates: a brass collar behind the gills, two seams with rivets, three gill slots
    band(-33, -31, "brass")
    for s in SEAMS:
        band(s, s + 1, "under")
        vl.stamp(whole, {(s + d, k) for d in (-2, 3) for k in range(ROWS[s][1] + 3, ROWS[s][2] - 2, 4)}, "brass", on="hide")
    vl.stamp(whole, {(x, k) for x in (-43, -40, -37) for k in range(mid(x) - 4, mid(x) + 6)}, "maw")

    # the line of light down the flank, in long dashes
    vl.stamp(whole, {(x, mid(x) + 1) for x in range(-27, 58) if x % 12 < 9 and x not in SEAMS}, "glow")

    # the face: a lit eye in a dark socket, and the brass bolt the shears turn on
    near = [(a, b, math.hypot(a, b)) for a in range(-5, 6) for b in range(-5, 6)]
    ex, ez = -49, 7
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 3.4}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 2.1}, "glow")
    vl.stamp(whole, {(-50 + a, -2 + b) for a, b, r in near if r < 3.7}, "brass")
    vl.stamp(whole, {(-50 + a, -2 + b) for a, b, r in near if r < 1.6}, "maw")

    # the shears: two curved blades three cubes thick, a brass back, saw teeth of light on the inner edge
    for sign in (1, -1):
        for a in range(BLADE):
            x = -58 - a
            zc = 4 + 0.46 * a - 0.0105 * a * a
            h = 8.0 * (1 - a / (BLADE + 1)) + 1.2
            lo, hi = math.floor(zc - h / 2), math.ceil(zc + h / 2)
            tooth = (2 - a % 4 if a % 4 < 2 else 0) if 5 <= a < BLADE - 2 else 0
            for k in range(lo - tooth, hi):
                colour = "glow" if k < lo else "brass" if k == hi - 1 and a < BLADE - 3 else "blade"
                for j in ((-1, 0, 1) if a < BLADE - 5 else (0,)):
                    if (x, j, sign * k) not in body.cells:
                        body.cells[(x, j, sign * k)] = colour

    # the fins on the middle line: a tall shark's fin on the back, a small one behind it and one under the tail
    def fin(x, k, wide=0):
        for j in range(-wide, wide + 1):
            part_at(x).cells[(x, j, k)] = "fin-" if x % 3 == 0 else "fin"

    for x in range(-16, 14):
        t = (x + 16) / 30
        h = round(22 * (t / 0.72) ** 1.25) if t < 0.72 else round(22 * (1 - (t - 0.72) / 0.28) ** 0.6)
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k, 1 if k < ROWS[x][2] + 5 and -10 < x < 8 else 0)
    for x in range(30, 44):
        h = round(7 * ((x - 30) / 10) ** 1.4) if x < 40 else round(7 * (1 - (x - 40) / 4) ** 0.7)
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k)
        for k in range(ROWS[x][1] - round(h * 0.8), ROWS[x][1]):
            fin(x, k)

    # the tail fin: a tall upper lobe and a shorter lower one, three cubes thick at the root
    tz = mid(X1 - 1)
    for dx, dz, w0 in ((24, 28, 7.0), (15, -16, 6.0)):
        length = math.hypot(dx, dz)
        for a in range(-3, dx + 2):
            for b in range(min(dz, 0) - 3, max(dz, 0) + 4):
                t = min(max((a * dx + b * dz) / length ** 2, 0.0), 1.0)
                if math.hypot(a - t * dx, b - t * dz) > w0 * (1 - t) ** 0.8 / 2 + 0.7:
                    continue
                x, k = X1 - 2 + a, tz + b
                for j in ((-1, 0, 1) if t < 0.25 else (0,)):
                    if not any((x, j, k) in p.cells for p in whole):
                        tail.cells[(x, j, k)] = "fin"

    # the side fins: a long dark blade each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-30, 6.0, -0.4, PECTORAL, 1.6, ((2, 0), (25, 8.0))), (8, 5.0, -0.7, PELVIC, 1.4, None)):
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
