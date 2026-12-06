"""Gullet Chimaera (trial): the third fish of Inside the Beast. A ghost shark that haunts the beast's throat: silver,
stitched all over with dark dashed lines like a thing sewn together, a snout that ends in a hook, huge lit eyes, a tall
sail with a bone spine in front of it, two broad dark wings with ribs of light that it flies on, and a body that runs
out into a long whip of a tail. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Gullet Chimaera (trial)", "INSIDE THE BEAST", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#C9CEDB", "under": "#8D93A8", "line": "#3A2A52", "fin": "#3A2A52", "bone": "#F6EBCB", "maw": "#1D0A14",
           "glow": "#E8FF4A"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 7.0, 104.0

X0, X1 = -82, 100
# the body: (x, cubes out, bottom, top). The snout is a bar high on the face that ends in a hook hanging down
KEYS = ((X0, 2, -6, 5), (-79, 2, -6, 6), (-78, 3, 1, 7), (-71, 4, 0, 8), (-70, 6, -6, 9), (-62, 9, -9, 11), (-50, 10, -10, 12),
        (-25, 9, -9, 11), (0, 7, -7, 9), (20, 5, -5, 7), (44, 2, -4, 4), (62, 1, -4, 1), (X1, 0, -8, -6))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 10), ("T2", 28), ("T3", 44), ("T4", 60), ("T5", 76), ("T6", 88))
TAIL = [name for name, _ in PIECES[1:]]
SAIL = (3, 6, 9, 12, 14, 16, 17, 17, 17, 16, 16, 15, 14, 13, 12, 11, 10, 8, 7, 6, 5, 4, 3, 2)  # the sail's height, slice by slice from x = -52
WING = ((0, -8), (14, -10), (30, -6), (42, 4), (40, 12), (26, 15), (10, 13), (0, 10))  # the wing: (out, back) from its root
RIBS = (((2, -4), (28, -5)), ((2, 1), (38, 5)), ((2, 6), (33, 11.5)))
PELVIC = ((0, -3), (8, -2), (12, 4), (6, 7), (0, 5))  # the small fins under the belly
SEAT_X = -27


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


def pose(parts, phase):
    """it flies on its wings: they beat together, and the whip of a tail trails in a slow wave"""
    sin = math.sin
    for k, name in enumerate(TAIL):
        parts[name].rotation_euler.z = math.radians(3.0 + 2.5 * k) * sin(phase - 0.8 - 0.7 * k)
    for tag, side in (("R", 1), ("L", -1)):
        parts["Wing" + tag].rotation_euler.x = side * math.radians(20) * sin(phase)


def build(m):
    # the body: a round slice to every two cubes; the tail in four parts, each reaching a slice into the one in front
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
    body = parts["Body"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 3) for x in range(-70, X1 + 1, 2)), "hide", "under")

    # the stitches: dark dashed lines, flush. One down the whole flank, one over the eye, one under it, one behind it
    def dashed(cells):
        return {(a, b) for a, b in cells if a % 3 != 0}

    flank = vl.stroke([(-50, mid(-50) + 3)] + [(x, mid(x) + 2) for x in range(-40, 70, 10)])
    over = vl.stroke([(-76, 4), (-68, 7), (-60, 9), (-52, 6), (-50, mid(-50) + 3)])
    under = vl.stroke([(-69, -2), (-62, -4), (-55, -3), (-48, 0), (-44, 4)])
    behind = {(-46, k) for k in range(-6, 10) if k % 3 != 0} | {(-45, k) for k in range(-6, 10) if k % 3 != 0}
    vl.stamp(whole, dashed(flank) | dashed(over) | dashed(under) | behind, "line")

    # the eye: huge, a disc of light round a dark pupil, in a dark socket; the mouth under the snout, with tooth plates
    ex, ez = -61, 3
    near = [(a, b, math.hypot(a, b)) for a in range(-5, 6) for b in range(-5, 6)]
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.7}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if 1.5 < r < 3.6}, "glow")
    vl.stamp(whole, {(x, ROWS[x][1] + 2) for x in range(-70, -63)}, "maw")
    vl.stamp(whole, {(x, ROWS[x][1] + 1) for x in (-70, -69, -67, -66)}, "bone")

    # the sail and its spine; a low ribbon down the back and round the whip
    def fin(x, k):
        part_at(x).cells[(x, 0, k)] = "fin-" if x % 3 == 0 else "fin"

    for i, h in enumerate(SAIL):
        x = -52 + i
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k)
            if i % 4 == 2 and k < ROWS[x][2] + h - 2:
                body.cells[(x, 0, k)] = "glow"  # the sail's rays are lit
    z = min(ROWS[a][2] for a in (-55, -54, -53))
    body.tooth(-53.5, 0.0, z - 0.35, 2.4, -21.0, "bone", mirror=False, lean=(3.5, 0.0))
    for x in range(-16, X1):
        for k in range(ROWS[x][2], ROWS[x][2] + (3 if x < 40 else 2 if x < 84 else 1)):
            fin(x, k)
        if x >= 26:
            for k in range(ROWS[x][1] - (2 if x < 84 else 1), ROWS[x][1]):
                fin(x, k)

    # the wings: a broad swept blade each, ribs of light on both faces; a part each so that they beat
    for tag, side in (("R", 1), ("L", -1)):
        n = ROWS[-46][0]
        o = (-46.0, side * (n - 2.5), mid(-46) - 2.0)
        across = vl.unit((0.0, side * 1.0, -0.3))
        back = (1.0, 0.0, 0.0)
        thin = vl.unit(vl.cross(across, back))
        wing = m.part("Wing" + tag, o, "Body")
        thick = 1.6
        vl.slab(wing, o, across, back, thin, WING, thick, "fin")

        def at(a, b):
            return vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b))

        for sign in (1, -1):
            face = sign * thick / 2
            for p, q in RIBS:
                p0, p1 = at(*p), at(*q)
                rib_side = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
                vl.box(wing, p0, p1, rib_side, thin, -0.5, 0.5, face - 0.15, face + 0.15, "glow")

    # the small fins under the belly, fixed
    for side in (1, -1):
        n = ROWS[-2][0]
        o = (-2.0, side * (n - 2.5), mid(-2) - 3.0)
        across = vl.unit((0.0, side * 1.0, -0.55))
        back = (1.0, 0.0, 0.0)
        vl.slab(body, o, across, back, vl.unit(vl.cross(across, back)), PELVIC, 1.4, "fin")
