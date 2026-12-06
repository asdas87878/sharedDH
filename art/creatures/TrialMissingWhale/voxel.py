"""Missing Whale (trial): the third fish of the Glitch Sea, and its biggest. A great blunt-headed whale in the plain
pale grey of a model with no texture, and parts of it have not loaded: a whole section of the body behind the hump is
missing, only a frame of cyan wire holds the tail on; a block is missing from the top of the head, two rails of wire
bridge the hole; one fluke of the tail is there and the other is only its outline in wire. Every face the holes lay
bare, and a band round the body behind the head, shows the pink and black check of a missing texture. A ring of light
for an eye, a narrow lower jaw with pegs for teeth, two paddles, a hump and knuckles down the back, a darker underside.
Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Missing Whale (trial)", "GLITCH SEA", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#D6D9E8", "under": "#6F7592", "fin": "#8E93AE", "pink": "#FF2BE0", "black": "#121216", "maw": "#160B2E",
           "tooth": "#FFFFFF", "glow": "#3DF5FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 7.8, 122.0
HEAD = (-86, 0)

X0, X1 = -108, 102
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 14, -4, 17), (-102, 17, -8, 20), (-90, 18, -11, 21), (-60, 19, -15, 21), (-30, 20, -19, 22), (0, 19, -17, 21),
        (30, 15, -12, 17), (54, 10, -10, 14), (80, 6, -8, 11), (99, 3, -5, 7), (X1, 3, -4, 6))
GAP = (30, 54)  # the section that is missing
SLOT = (-96, -78, 12)  # the block missing from the head: from x, to x, its floor
BAND = (-44, -24)  # the band whose texture is missing
PIECES = (("Body", X0), ("T1", GAP[1]), ("T2", 69), ("T3", 84))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [2.5, 5, 8], "phaseStep": 0.7, "headCounter": 1}
PADDLE = ((0, -4), (10, -6), (20, -2), (24, 6), (16, 11), (0, 8))  # a paddle: (out, back) from its root
FLUKE = ((0, -12), (10, -8), (28, 6), (34, 16), (31, 17.5), (14, 11), (0, 3))  # a fluke: (out, back) from its root
SEAT_X = -6


def base(x):
    """the slice that x belongs to: a slice to every three cubes"""
    return X0 + ((x - X0) // 3) * 3 + 1.5


def row(x):
    """slice x: (cubes out, bottom, top)"""
    return tuple(round(vl.between(KEYS, base(x), k)) for k in (1, 2, 3))


ROWS = {x: row(x) for x in range(X0, X1) if not GAP[0] <= x < GAP[1]}


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """round corners for a slice n cubes out: the bigger the slice, the broader the steps"""
    q, out = (1 if n < 8 else 2 if n < 13 else 3), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round(n - math.sqrt(n * n - (n - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


def check(i, j, k):
    """the missing texture: a check of four-cube squares, in all three directions"""
    return "pink" if ((i + 200) // 4 + (j + 202) // 4 + (k + 200) // 4) % 2 == 0 else "black"


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def build(m):
    # the body: a round slice to every three cubes, nothing in the gap; the tail in three parts
    parts, prev, starts_at = {}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            after_gap = x == GAP[1]
            seg = parts[starts_at[x]] = m.part(starts_at[x], (GAP[0] if after_gap else x, 0, mid(x)), list(parts)[-1] if parts else None)
            if prev and not after_gap:
                fn, fbot, ftop, fcut = prev
                clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    whole = list(parts.values())
    body, t1, tail = parts["Body"], parts["T1"], parts["T3"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    def edge(x):
        return round((vl.between(KEYS, x, 2) + vl.between(KEYS, x, 3)) / 2) - 5

    vl.belly(whole, ROWS, tuple((x, edge(x)) for x in range(X0, X1 + 1, 3)), "hide", "under")
    for part in whole:  # a third tone between the pale back and the dark underside
        for (i, j, k), was in list(part.cells.items()):
            if was == "hide" and k < edge(i) + 7:
                part.cells[(i, j, k)] = "hide-"

    # the hump before the gap and three knuckles behind it
    for x in range(8, GAP[0]):
        for k in range(ROWS[x][2], ROWS[x][2] + round(5 * (1 - abs(x - 19) / 11))):
            body.sym(x, x + 1, 1, k, k + 1, "hide")
    for x0, h in ((58, 2), (67, 2), (76, 1)):
        for x in range(x0, x0 + 4):
            part_at(x).sym(x, x + 1, 1, ROWS[x][2], ROWS[x][2] + h, "hide")

    # the missing texture: a band round the body behind the head, and the two faces the gap lays bare
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if (BAND[0] <= i < BAND[1] and was.startswith("hide")) or i in (GAP[0] - 1, GAP[1]):
                part.cells[(i, j, k)] = check(i, j, k)
    # the block missing from the head: cut out, its floor and walls in the check
    sa, sb, floor = SLOT
    body.carve(sa, sb, -40, 41, floor, 60)
    for (i, j, k) in list(body.cells):
        if (sa <= i < sb and k == floor - 1) or (i in (sa - 1, sb) and k >= floor):
            body.cells[(i, j, k)] = check(i, j, k)

    # the face: a ring of light round a dark pupil in a dark socket; the narrow lower jaw, a dark mouth line, peg teeth
    ex, ez = -63, mid(-63) - 2
    near = [(a, c, math.hypot(a, c)) for a in range(-6, 7) for c in range(-6, 7)]
    vl.stamp(whole, {(ex + a, ez + c) for a, c, r in near if r < 5.7}, "maw")
    vl.stamp(whole, {(ex + a, ez + c) for a, c, r in near if 2.2 < r < 4.7}, "glow")
    for x in range(-99, -62):
        nj, bot = (3 if x < -93 else 4), ROWS[x][1]
        body.sym(x, x + 1, nj, bot - (3 if x < -96 else 4), bot, "under")
        body.paint(x, x + 1, -nj, nj + 1, bot - 1, bot, "maw")
        if x % 4 < 2:
            body.cells[(x, nj, bot - 1)] = body.cells[(x, -nj, bot - 1)] = "tooth"

    # the paddles
    for side in (1, -1):
        x = -50
        o = (float(x), side * (ROWS[x][0] - 4.5), mid(x) - 9.0)
        across = vl.unit((0.0, side * 1.0, -0.6))
        back = (1.0, 0.0, 0.0)
        vl.slab(body, o, across, back, vl.unit(vl.cross(across, back)), PADDLE, 1.6, "fin")

    # wire where the model is missing. The gap: four wires from the body to the tail and a frame half way
    (na, ba, ta), (nb, bb, tb) = ROWS[GAP[0] - 3], ROWS[GAP[1]]
    ya, yb, x0, x1 = na - 5.0, nb - 3.5, GAP[0] - 3.0, GAP[1] + 3.0
    ends = ((ta - 4.0, tb - 3.5), (ba + 4.0, bb + 3.5))
    for za, zb in ends:
        t1.beam((x0, ya, za), (x1, yb, zb), 1.8, 1.8, "glow", flat="y", mirror=True)
    for t in (1 / 3, 2 / 3):
        xm, ym, (zt, zu) = x0 + (x1 - x0) * t, ya + (yb - ya) * t, (za + (zb - za) * t for za, zb in ends)
        t1.beam((xm, ym, zu), (xm, ym, zt), 0.6, 1.0, "glow", flat="y", mirror=True)
        for z in (zt, zu):
            t1.beam((xm, -ym, z), (xm, ym, z), 1.0, 1.0, "glow", flat="z")
    # the head: two rails over the hole
    zr = min(ROWS[sa - 3][2], ROWS[sb][2]) - 1.7
    body.beam((sa - 2.5, 5.5, zr), (sb + 1.5, 5.5, zr), 1.3, 1.3, "glow", flat="y", mirror=True)

    # the tail: one fluke is there, the other is only its outline in wire
    fx, fz = 97.0, 1.0
    vl.slab(tail, (fx, -1.2, fz), (0.0, -1.0, 0.0), (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), FLUKE, 1.6, "fin")
    tip, root = (fx + 17.0, 35.2, fz), (fx - 10.0, 1.0, fz)
    tail.beam(root, tip, 1.5, 1.5, "glow", flat="z")
    along = vl.unit(vl.sub(tip, root))
    tail.beam((fx + 2.5, 1.0, fz), vl.sub(tip, vl.mul(along, 1.5)), 1.0, 1.0, "glow", flat="z")
