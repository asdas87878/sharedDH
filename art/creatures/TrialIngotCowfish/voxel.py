"""Ingot Cowfish (trial): the second fish of The Golden Core. A cowfish whose box of a body is a cast bar of white
gold: sloped sides and sloped ends as a bar has from its mould, a sunk panel in each flank with a lit sun and three
inlaid gold lines, the hallmark 999 lit on its back inside a stamped frame; two long gold horns, bulging lit eyes in
gold sockets, a pouting snout, two gold spines behind, a thin stalk out of a gold collar and a round fan of a tail.
Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Ingot Cowfish (trial)", "THE GOLDEN CORE", "EPIC"
U = 0.5
PALETTE = {"hide": "#EDE6CC", "under": "#7A6238", "deep": "#A8935A", "leaf": "#FFC928", "amber": "#F59A1B", "lip": "#F0957F",
           "maw": "#2A1608", "glow": "#FFF3B8"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 6.6, 98.0
HEAD = (-58, -3)

XA, XB, X1 = -56, 36, 60  # the bar from XA to XB, the tail stalk on to X1
BOT, TALL, OUT, STEP = -19, 36, 17, 6  # the bar: its underside, its height, cubes out at its foot
TOP = BOT + TALL - 1  # the row of cubes that is its back
# the tail stalk: (x, cubes out, bottom, top)
KEYS = ((XB, 4, -6, 3), (48, 3, -5, 2), (X1, 2, -4, 1))
PIECES = (("T1", XB), ("T2", 44), ("T3", 52))
SWIM = {"chain": ["Body"] + [name for name, _ in PIECES], "amplitudes": [6, 9, 13], "phaseStep": 0.7, "headCounter": 1}
PANEL = (-24, 19, -9, 11)  # the sunk panel in the flank: x from, to; z from, to
NINE = ("###", "#.#", "###", "..#", "###")
PECTORAL = ((0, -4), (10, -6), (23, 4), (17, 11), (0, 6))  # a side fin: (out, back) from its root
SEAT = (-30, TOP + 1, 9.5)


def tall(x):
    """how many rows the bar has at slice x: its ends slope, two cubes to every six rows"""
    d = min(x - XA, XB - 1 - x)
    return min(TALL, STEP * (d // 2 + 1))


def half(h):
    """cubes out at row h of the bar, counted from its underside: the sides slope a cube to every six rows"""
    return OUT - h // STEP


def row(x):
    """slice x of the stalk: (cubes out, bottom, top). A slice to every two cubes"""
    at = XB + ((x - XB) // 2) * 2 + 1.0
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))


ROWS = {x: row(x) for x in range(XB, X1)}


def mid(x):
    """the middle row of slice x of the stalk"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """round corners for a slice n cubes out: a step to every row"""
    out = []
    for i in range(n):
        inset = round(n - math.sqrt(n * n - (n - i - 0.5) ** 2))
        if inset >= 1:
            out.append((inset, 1))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}


def build(m):
    # the bar: one part, its sides and ends sloped as a cast bar's are; three tones from the underside up
    body = m.part("Body", (-10, 0, -2), None)
    for x in range(XA, XB):
        for h in range(tall(x)):
            n = half(h)
            colour = "under" if h < 5 else "hide-" if h < 9 else "glow" if h == 9 else "hide+" if h == TALL - 1 else "hide"
            for j in range(-n, n + 1):
                if not (h == 0 and abs(j) == n):
                    body.cells[(x, j, BOT + h)] = colour

    # the sunk panel in each flank: a cube deep, darker, with a lit sun and three inlaid lines of gold
    x0, x1, z0, z1 = PANEL

    def mark(cells, colour):
        for x, k in cells:
            if x0 <= x < x1 and z0 <= k < z1:
                for side in (1, -1):
                    body.cells[(x, side * (half(k - BOT) - 1), k)] = colour

    for x in range(x0, x1):
        for k in range(z0, z1):
            if x in (x0, x1 - 1) and k in (z0, z1 - 1):
                continue
            for side in (1, -1):
                del body.cells[(x, side * half(k - BOT), k)]
            mark({(x, k)}, "deep")
    sx, sz = -13, 0
    sun = {(sx + a, sz + b) for a in range(-5, 6) for b in range(-5, 6) if math.hypot(a, b) <= 4.6}
    sun |= {(sx + round(r * math.cos(t * math.pi / 4)), sz + round(r * math.sin(t * math.pi / 4))) for t in range(8) for r in (7, 8, 9)}
    mark(sun, "glow")
    mark({(x, k) for a, b, k0 in ((1, 17, 5), (1, 13, 0), (1, 9, -5)) for x in range(a, b) for k in (k0, k0 + 1)}, "leaf")

    rivets = {(x, k) for x in range(x0 - 2, x1 + 2, 5) for k in (z0 - 2, z1 + 1)} | {(x, k) for x in (x0 - 2, x1 + 1) for k in range(z0 - 2, z1 + 2, 5)}
    for x, k in rivets:
        for side in (1, -1):
            body.cells[(x, side * half(k - BOT), k)] = "leaf"

    # the back: a raised gold rim round it, and the hallmark 999 lit inside a darker plate
    for x in range(XA + 11, XB - 11):
        for j in range(-11, 12):
            if x in (XA + 11, XB - 12) or abs(j) == 11:
                body.cells[(x, j, TOP + 1)] = "leaf"
    for x in range(-19, 10):
        for j in range(-6, 7):
            body.cells[(x, j, TOP)] = "deep"
    spans = ((5, 4), (3, 2, 1), (0,), (-1, -2, -3), (-4, -5))
    for d in range(3):
        for r, line in enumerate(NINE):
            for c, ch in enumerate(line):
                if ch == "#":
                    for dx in (0, 1):
                        for j in spans[r]:
                            body.cells[(-16 + 8 * d + 2 * c + dx, j, TOP)] = "glow"

    # the face: a pouting snout at the foot of the front slope, bulging lit eyes in gold sockets
    for x in range(XA - 8, XA + 5):
        for j in range(-4, 5):
            for k in range(BOT + 1, BOT + 12):
                if not (abs(j) == 4 and k in (BOT + 1, BOT + 11)) and (x, j, k) not in body.cells:
                    body.cells[(x, j, k)] = "under" if k == BOT + 1 else "hide"
    for j in range(-3, 4):
        for k in range(BOT + 2, BOT + 11):
            body.cells[(XA - 9, j, k)] = "maw" if abs(j) <= 1 and BOT + 5 <= k <= BOT + 7 else "lip"
    ex, ez, far = -37, 7, 17
    for a in range(-6, 7):
        for b in range(-6, 7):
            r = math.hypot(a, b)
            if r < 5.6:
                for j in range(half(ez + b - BOT) + 1, far + 1):
                    colour = "leaf" if j < far or r >= 4.5 else "glow" if 1.9 < r < 3.7 else "maw"
                    for side in (1, -1):
                        body.cells[(ex + a, side * j, ez + b)] = colour

    for k in range(-9, 13):
        for side in (1, -1):
            body.cells[(-29 + round(1.6 * math.cos((k - 1) / 7.0)), side * half(k - BOT), k)] = "deep"

    # the horns and the spines behind: long gold points, their bases inside the bar
    for side in (1, -1):
        for base, tip, hw in (((XA + 14.5, side * 8.0, TOP - 4.0), (XA - 16.0, side * 14.0, TOP + 16.0), 2.8), ((XB - 7.0, side * 13.0, BOT + 3.0), (XB + 16.0, side * 20.0, BOT + 1.0), 2.0)):
            along = vl.unit(vl.sub(tip, base))
            wide = vl.unit(vl.cross(along, (0.0, 0.0, 1.0)))
            vl.point(body, base, along, wide, vl.cross(along, wide), hw, hw, tip, "leaf")

    # the gold collar the tail turns in: a round stub out of the sloped end
    for x in range(XB - 10, XB):
        cut = steps(5)
        for h in range(13):
            edge = min(h, 12 - h)
            n = 5 - (cut[edge][0] if edge < len(cut) else 0)
            for j in range(-n, n + 1):
                if (x, j, -8 + h) not in body.cells:
                    body.cells[(x, j, -8 + h)] = "leaf"

    # the stalk: a round slice to every two cubes, in three parts, each reaching a slice into the one in front
    parts, prev, starts_at = {"Body": body}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, mid(x)), list(parts)[-1])
            fn, fbot, ftop, fcut = prev or (5, -8, 5, steps(5))
            clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
            seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    tail = parts["T3"]
    for part in list(parts.values())[1:]:
        for (i, j, k) in list(part.cells):
            if k < mid(min(max(i, XB), X1 - 1)) - 1:
                part.cells[(i, j, k)] = "under"

    # the tail: a round fan of gold in rays, three cubes thick at its root
    tz = mid(X1 - 1)
    for a in range(0, 31):
        reach = 3 + 13 * (a / 16) ** 0.7 if a < 16 else 16 * math.sqrt(max(1 - ((a - 16) / 14.5) ** 2, 0.0))
        for b in range(-round(reach), round(reach) + 1):
            x, k = X1 - 2 + a, tz + b
            ray = int((math.degrees(math.atan2(b, a + 7)) + 90) // 15)
            for j in ((-1, 0, 1) if a < 5 and abs(b) < 4 else (0,)):
                if not any((x, j, k) in p.cells for p in parts.values()):
                    tail.cells[(x, j, k)] = "amber" if ray % 2 else "leaf"

    # the fins: a small one on the back and one underneath, two paddles at the sides with a line of light
    for x in range(XB - 30, XB - 12):
        t = x - (XB - 30)
        h = round(16 * (t / 13) ** 1.2) if t < 13 else round(16 * (1 - (t - 13) / 5) ** 0.6)
        for k in range(TOP + 1, TOP + 1 + h):
            for j in ((-1, 0, 1) if k < TOP + 3 and 3 < t < 15 else (0,)):
                body.cells[(x, j, k)] = "amber" if x % 3 == 0 else "leaf"
            body.cells[(x, 0, k)] = "amber" if x % 3 == 0 else "leaf"
        for k in range(BOT - round(h * 0.6), BOT):
            body.cells[(x, 0, k)] = "amber" if x % 3 == 0 else "leaf"
    for side in (1, -1):
        o = (-31.0, side * 13.5, -12.0)
        across = vl.unit((0.0, side * 1.0, -0.35))
        back = (1.0, 0.0, 0.0)
        thin = vl.unit(vl.cross(across, back))
        vl.slab(body, o, across, back, thin, PECTORAL, 1.6, "leaf")
        p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in ((3, 0), (18, 6.0)))
        rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
        for sign in (1, -1):
            face = sign * 0.8
            vl.box(body, p0, p1, rib, thin, -0.6, 0.6, face - 0.15, face + 0.15, "glow")
