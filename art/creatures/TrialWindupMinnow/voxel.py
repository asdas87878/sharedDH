"""Wind-up Minnow (trial): the first fish of Clockwork Deep. A plump tin-toy minnow in patina green: a brass wind-up
key of two rings stands on its back, a brass gear with a lit hub is set flush in its shoulder, the mainspring shows as
a zigzag of orange light down the flank, a porthole eye in a brass rim, a brass collar, panel seams with rivets, copper
fins. Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Wind-up Minnow (trial)", "CLOCKWORK DEEP", "RARE"
U = 0.5
PALETTE = {"hide": "#62C9A6", "under": "#2B7A6C", "brass": "#E2B24C", "copper": "#C7683A", "maw": "#1C1210", "glow": "#FF6A14"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 5.2, 76.0

X0, X1 = -60, 46
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 2, -2, 3), (-57, 5, -6, 6), (-52, 7, -9, 9), (-44, 9, -13, 12), (-28, 10, -16, 15), (-8, 9, -15, 13),
        (14, 7, -9, 9), (30, 4, -5, 6), (40, 2, -3, 4), (X1, 2, -3, 4))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 12), ("T2", 24), ("T3", 34))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [4, 7, 11], "phaseStep": 0.7, "headCounter": 2}
KEY_X, KEY_R = -3, 7.3  # the wind-up key: its shaft, how far each ring reaches
GEAR = (-24, 8)  # the flank gear: its middle, its teeth
SEAMS = (-12, 14)
PECTORAL = ((0, -3), (8, -4), (22, 7), (6, 5), (0, 3))  # a side fin: (out, back) from its root
PELVIC = ((0, -2), (5, -2), (12, 5), (4, 4), (0, 2))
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
    # the body: a round slice to every two cubes; the tail in three parts, each reaching a slice into the one in front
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

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 4) for x in range(X0, X1 + 1, 2)), "hide", "under")

    # tin panels: a brass collar behind the head, a brass cuff before the tail fin, two seams with rivets
    band(-40, -38, "brass")
    band(40, 42, "brass")
    for s in SEAMS:
        band(s, s + 1, "under")
        vl.stamp(whole, {(s + d, k) for d in (-2, 3) for k in range(ROWS[s][1] + 3, ROWS[s][2] - 2, 4)}, "brass", on="hide")

    # the mainspring: a zigzag of light down the flank, its swing dying away toward the tail
    spring, last = set(), None
    for x in range(-10, 39):
        ph = (x + 10) % 8
        z = round(mid(x) + 1 + max(1.0, 4.4 - (x + 10) * 0.075) * ((ph if ph < 4 else 8 - ph) / 2 - 1))
        for k in range(min(z, last if last is not None else z), max(z, last if last is not None else z) + 1):
            spring.add((x, k))
        last = z
    vl.stamp(whole, spring, "glow")

    # the gear in the shoulder: flush brass with eight teeth, a dark ring and a hub of light
    gx, gz = GEAR[0], mid(GEAR[0]) + 1
    near = [(a, b, math.hypot(a, b), math.atan2(b, a)) for a in range(-9, 10) for b in range(-9, 10)]
    vl.stamp(whole, {(gx + a, gz + b) for a, b, r, t in near if r <= 6.4 or (r <= 8.8 and math.cos(GEAR[1] * t) > 0.25)}, "brass")
    vl.stamp(whole, {(gx + a, gz + b) for a, b, r, t in near if r <= 3.7}, "maw")
    vl.stamp(whole, {(gx + a, gz + b) for a, b, r, t in near if r <= 2.3}, "glow")

    # the face: a porthole eye (a brass rim, a ring of light round a dark pupil), a mouth turned up
    ex, ez = -49, mid(-49) + 3
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r, t in near if r < 5.4}, "brass")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r, t in near if r < 4.2}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r, t in near if 1.5 < r < 3.3}, "glow")
    vl.stamp(whole, {(x, mid(x) - 2 + (x - X0) // 4) for x in range(X0, -52)}, "maw")

    # the wind-up key on the back: a shaft and two rings, three cubes thick, in brass
    cz = max(ROWS[x][2] for x in range(KEY_X - 1, KEY_X + 2)) + 12
    key = {(KEY_X + a, k) for a in (-1, 0, 1) for k in range(ROWS[KEY_X + a][2], cz + 1)}
    for cx in (KEY_X - 7, KEY_X + 7):
        key |= {(cx + a, cz + b) for a in range(-8, 9) for b in range(-8, 9) if 3.6 <= math.hypot(a, b) <= KEY_R}
    for x, k in key:
        if k >= ROWS[x][2]:
            for j in (-1, 0, 1):
                body.cells[(x, j, k)] = "brass" if j else "brass-"

    # the fins on the middle line: a small one behind the key, one under the tail; cubes, darker every third
    def fin(x, k):
        part_at(x).cells[(x, 0, k)] = "copper-" if x % 3 == 0 else "copper"

    for x in range(14, 32):
        h = round(8 * ((x - 14) / 12) ** 1.4) if x < 26 else round(8 * (1 - (x - 26) / 6) ** 0.7)
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k)
        for k in range(ROWS[x][1] - round(h * 0.75), ROWS[x][1]):
            fin(x, k)

    # the tail fin: a forked fan of copper, three cubes thick at its root, ribs every eighth cube, a brass edge
    tz = mid(X1 - 1)
    for a in range(0, 24):
        reach = 3 + round(a * 0.78)
        notch = (a - 13) * 1.15
        for b in range(-reach, reach + 1):
            if abs(b) < notch:
                continue
            x, k = X1 - 2 + a, tz + b
            edge = a == 23 or abs(b) < notch + 1.15 and a > 13
            for j in ((-1, 0, 1) if a < 6 and abs(b) < 4 else (0,)):
                if not any((x, j, k) in p.cells for p in whole):
                    tail.cells[(x, j, k)] = "brass" if edge else "copper-" if (a - abs(b)) % 8 == 0 else "copper"

    # the side fins: a long copper ray each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-34, 4.0, -0.45, PECTORAL, 1.6, ((2, 0), (18, 5.5))), (-4, 6.0, -0.7, PELVIC, 1.4, None)):
            n = ROWS[x][0]
            o = (float(x), side * (n - 2.5), mid(x) - drop)
            across = vl.unit((0.0, side * 1.0, lean))
            back = (1.0, 0.0, 0.0)
            thin = vl.unit(vl.cross(across, back))
            vl.slab(body, o, across, back, thin, shape, thick, "copper")
            if lit:
                p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in lit)
                rib = vl.unit(vl.cross(thin, vl.sub(p1, p0)))
                for sign in (1, -1):
                    face = sign * thick / 2
                    vl.box(body, p0, p1, rib, thin, -0.6, 0.6, face - 0.15, face + 0.15, "glow")
