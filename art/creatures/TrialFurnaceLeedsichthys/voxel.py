"""Furnace Leedsichthys (trial): the fourth fish of Clockwork Deep, its giant. A great filter-feeder built as a
boiler of rusted iron: its gaping round mouth is a furnace door, a fire of orange light behind an iron grate inside a
brass rim; three iron chimneys with brass bands stand on its back, fire in their mouths; brass hoops ring the hull,
three lit windows with iron crosses in each flank, gill vents of light, a lit porthole eye, iron fins and a tall
forked tail. Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Furnace Leedsichthys (trial)", "CLOCKWORK DEEP", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#A5482A", "under": "#3B1D18", "iron": "#3A2E30", "brass": "#E2B24C", "ember": "#8C2A12", "maw": "#1C1210", "glow": "#FF6A14"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 8.4, 126.0
HEAD = (-98, 1)

X0, X1 = -100, 92
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 13, -15, 15), (-92, 16, -19, 18), (-76, 19, -24, 23), (-56, 20, -26, 27), (-30, 19, -24, 23), (0, 16, -18, 18),
        (30, 11, -11, 13), (56, 7, -7, 9), (80, 3, -3, 5), (X1, 3, -3, 4))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every six cubes"""
    at = X0 + ((x - X0) // 6) * 6 + 3.0
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
for x in range(X0, X0 + 6):  # the furnace door's rim flares two cubes past the head behind it
    ROWS[x] = (ROWS[X0 + 6][0] + 2, ROWS[X0 + 6][1] - 2, ROWS[X0 + 6][2] + 2)
PIECES = (("Body", X0), ("T1", 32), ("T2", 56), ("T3", 80))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [3, 6, 10], "phaseStep": 0.7, "headCounter": 1}
MOUTH = 9  # how deep the furnace is cut into the head
HOOPS = (-70, -34, 2, 38)  # each a whole slice, so a hoop costs no triangles
WINDOWS = ((-52, 5.0), (-15, 4.4), (20, 3.4))  # a lit window in the flank: its x, how far its glass reaches
STACKS = ((-60, 8, 3, 16), (-14, 7, 3, 12), (16, 6, 2, 9))  # a chimney: its front, its length, cubes out, its height
PECTORAL = ((0, -5), (12, -6), (36, 12), (10, 9), (0, 5))  # a side fin: (out, back) from its root
PELVIC = ((0, -3), (7, -3), (16, 8), (5, 6), (0, 3))
LOBE = ((0, 0.0), (9, 0.0), (31, 34.0), (25, 34.0), (0, 3.2))  # a tail blade: (back, up) from its root
SEAT_X = -36


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """round corners for a slice n cubes out: a step to every row, two rows from 8 out, three from 14"""
    if n < 1:
        return []
    q, out = (1 if n < 8 else 2 if n < 14 else 3), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round(n - math.sqrt(n * n - (n - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def build(m):
    # the hull: a round slice to every six cubes; the tail in three parts, each reaching a slice into the one in front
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

    # brass: the rim of the furnace door, the hoops round the boiler, a cuff before the tail fin
    band(X0, X0 + 6, "brass")
    for x in HOOPS:
        band(x, x + 6, "brass")
    band(86, 92, "brass")
    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 7) for x in range(X0, X1 + 1, 2)), "hide", "under")
    for part in whole:  # a third tone: the lower flank is a tone darker
        for (i, j, k), was in list(part.cells.items()):
            if was == "hide" and k < mid(i) - 1:
                part.cells[(i, j, k)] = "hide-"

    # the furnace: a round mouth cut into the head, its inside all fire, an iron grate across it
    n2, bot2, top2 = ROWS[X0 + 6]
    cz, ry, rz = mid(X0 + 6), n2 - 3.0, (top2 - bot2) / 2 - 3.0
    hole = {c for c in body.cells if c[0] < X0 + MOUTH and (c[1] / ry) ** 2 + ((c[2] - cz) / rz) ** 2 < 1.0}
    for c in hole:
        del body.cells[c]
    for (i, j, k) in list(body.cells):
        if i == X0 + MOUTH and (i - 1, j, k) in hole:
            body.cells[(i, j, k)] = "glow"
        elif i < X0 + MOUTH and any(c in hole for c in ((i, j + 1, k), (i, j - 1, k), (i, j, k + 1), (i, j, k - 1))):
            body.cells[(i, j, k)] = "glow" if i > X0 + 5 else "brass"
    for (i, j, k) in hole:
        if i == X0 + 4 and (abs(j) in (2, 7) or k == cz):
            body.cells[(i, j, k)] = "iron"

    # the flank: three lit windows with brass rims and iron crosses, gill vents of light, a lit porthole eye
    near = [(a, b, math.hypot(a, b)) for a in range(-7, 8) for b in range(-7, 8)]
    for wx, r in WINDOWS:
        wz = mid(wx) + 3
        vl.stamp(whole, {(wx + a, wz + b) for a, b, d in near if d <= r + 1.5}, "brass")
        vl.stamp(whole, {(wx + a, wz + b) for a, b, d in near if d <= r}, "glow")
        vl.stamp(whole, {(wx + a, wz + b) for a, b, d in near if d <= r and 0 in (a, b) and r > 4}, "iron")  # the small window has no cross
    vl.stamp(whole, {(x, k) for x in (-80, -77, -74) for k in range(mid(x) - 7, mid(x) + 9)}, "glow")
    ex, ez = -88, mid(-88) + 9
    vl.stamp(whole, {(ex + a, ez + b) for a, b, d in near if d < 4.6}, "brass")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, d in near if d < 3.4}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, d in near if d < 2.2}, "glow")

    # the chimneys: iron stacks with a brass band and a wider cap, fire in their mouths
    for xs, w, half, tall in STACKS:
        base = min(ROWS[x][2] for x in range(xs, xs + w)) - 1
        high = max(ROWS[x][2] for x in range(xs, xs + w)) + tall
        for k in range(base, high):
            cap = 1 if k >= high - 2 else 0
            for x in range(xs - cap, xs + w + cap):
                for j in range(-half - cap, half + cap + 1):
                    if (x, j, k) not in body.cells:
                        body.cells[(x, j, k)] = "brass" if high - 6 <= k < high - 4 else "iron"
        for x in range(xs, xs + w):
            for j in range(-half, half + 1):
                body.cells[(x, j, high - 1)] = "glow"

    # the fins on the middle line: a small one on the back near the tail and one under it; cubes
    def fin(x, k):
        part_at(x).cells[(x, 0, k)] = "iron"

    for x in range(40, 62):
        h = round(11 * ((x - 40) / 15) ** 1.4) if x < 55 else round(11 * (1 - (x - 55) / 7) ** 0.7)
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k)
        for k in range(ROWS[x][1] - round(h * 0.8), ROWS[x][1]):
            fin(x, k)

    # the tail fin: two tall iron blades with a line of light, their roots inside the stalk
    for sign in (1, -1):
        o, across, up = (X1 - 5.5, 0.0, mid(X1 - 1) + 0.5), (1.0, 0.0, 0.0), (0.0, 0.0, float(sign))
        thin = vl.unit(vl.cross(across, up))
        vl.slab(tail, o, across, up, thin, LOBE, 1.6, "iron")
        p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(up, b)) for a, b in ((5, 2.0), (26, 31.0)))
        rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
        for face in (0.8, -0.8):
            vl.box(tail, p0, p1, rib, thin, -0.7, 0.7, face - 0.15, face + 0.15, "glow")

    # the side fins: a long iron blade each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-66, 12.0, -0.5, PECTORAL, 2.0, ((3, 0), (30, 10.0))), (0, 8.0, -0.7, PELVIC, 1.6, None)):
            n = ROWS[x][0]
            o = (float(x), side * (n - (4.5 if lit else 8.5)), mid(x) - drop)
            across = vl.unit((0.0, side * 1.0, lean))
            back = (1.0, 0.0, 0.0)
            thin = vl.unit(vl.cross(across, back))
            vl.slab(body, o, across, back, thin, shape, thick, "iron")
            if lit:
                p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in lit)
                rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
                for sign in (1, -1):
                    face = sign * thick / 2
                    vl.box(body, p0, p1, rib, thin, -0.7, 0.7, face - 0.15, face + 0.15, "glow")
