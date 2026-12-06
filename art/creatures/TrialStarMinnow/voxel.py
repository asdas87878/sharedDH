"""Star Minnow (trial): the first fish of Starfall Trench. A plump teal minnow that carries a fallen star: its tail fin
is a four-point star with a core of light, a second star is set on its shoulder with a trail of light running back
down the flank to the tail, a ring of light for an eye, navy fins cut like star rays with a line of light on the side
fins. Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Star Minnow (trial)", "STARFALL TRENCH", "RARE"
U = 0.5
PALETTE = {"hide": "#22B8A6", "under": "#0F6672", "fin": "#1D2466", "night": "#1B2B6E", "spark": "#CFE0FF", "maw": "#0B1030", "glow": "#EAF2FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+", "night"]}]
FRAME, ORTHO = 5.0, 74.0

X0, X1 = -58, 44
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 1, -1, 2), (-55, 4, -5, 5), (-50, 6, -8, 7), (-42, 8, -11, 10), (-25, 9, -14, 12), (-5, 8, -12, 11),
        (15, 6, -7, 8), (30, 3, -4, 5), (40, 1, -2, 3), (X1, 1, -2, 3))


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 6), ("T2", 20), ("T3", 32))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [4, 7, 11], "phaseStep": 0.7, "headCounter": 2}
STAR_X, STAR_RX, STAR_RZ = 53, 15, 19  # the tail star: its middle, how far its points reach along and up
PECTORAL = ((0, -3), (8, -4), (24, 8), (6, 5), (0, 3))  # a side fin: (out, back) from its root
PELVIC = ((0, -2), (5, -2), (12, 5), (4, 4), (0, 2))
SEAT_X = -22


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


def sparkle(rx, rz, p=0.7):
    """a four-point star: the cubes (along, up) from its middle, its sides drawn in"""
    return {(a, b) for a in range(-rx, rx + 1) for b in range(-rz, rz + 1)
            if (abs(a) / rx) ** p + (abs(b) / rz) ** p <= 1.0}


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

    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 2) for x in range(X0, X1 + 1, 2)), "hide", "under")

    # a night sky over the back: navy from behind the head to the tail, with pale specks
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if not was.startswith("hide") or i < -40 or abs(j) > (i + 41) * 0.55:
                continue
            deep = min((i + 42) // 3, 4 + (1 if i % 8 < 3 else 0), (ROWS[i][2] - ROWS[i][1]) // 3)
            if k >= ROWS[i][2] - deep:
                part.cells[(i, j, k)] = "spark" if (i * 7 + j * 13 + k * 5) % 29 == 0 and i % 2 == 0 else "night"

    # the shoulder star and its trail: flush, the trail two cubes deep by the star and one further back, in dashes
    sx, sz = -24, mid(-24) + 1
    trail = {(x, sz + b) for x in range(sx + 4, 0) for b in (0, 1) if x < -8 or b == 0}
    trail |= {(x, round(sz + (mid(x) - sz) * (x / 40))) for x in range(0, 40) if x % 6 < 4}
    vl.stamp(whole, trail, "glow")
    vl.stamp(whole, {(sx + a, sz + b) for a, b in sparkle(8, 9, 0.62)}, "glow")

    # the face: a ring of light round a dark pupil in a dark socket, a mouth turned up, a gill line
    ex, ez = -47, mid(-47) + 2
    near = [(a, b, math.hypot(a, b)) for a in range(-5, 6) for b in range(-5, 6)]
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.7}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if 1.6 < r < 3.7}, "glow")
    vl.stamp(whole, {(x, mid(x) - 2 + (x + 58) // 4) for x in range(X0, -50)}, "maw")
    vl.stamp(whole, vl.stroke([(-40, mid(-40) + 6), (-38, mid(-40)), (-40, mid(-40) - 6)]), "under")

    # the fins on the middle line: a tall ray on the back, a smaller one under the tail; cubes, lighter every third
    def fin(x, k):
        part_at(x).cells[(x, 0, k)] = "fin-" if x % 3 == 0 else "fin"

    for x in range(-4, 24):
        h = round(15 * ((x + 4) / 20) ** 1.4) if x < 16 else round(15 * (1 - (x - 16) / 8) ** 0.7)
        for k in range(ROWS[x][2], ROWS[x][2] + h):
            fin(x, k)
    for x in range(8, 26):
        h = round(8 * ((x - 8) / 12) ** 1.4) if x < 20 else round(8 * (1 - (x - 20) / 6) ** 0.7)
        for k in range(ROWS[x][1] - h, ROWS[x][1]):
            fin(x, k)

    # the tail: a four-point star, three cubes thick at its heart, with a core of light
    cz = mid(X1 - 1)
    for a, b in sparkle(STAR_RX, STAR_RZ):
        x, k = STAR_X + a, cz + b
        heart = (abs(a) / STAR_RX) ** 0.7 + (abs(b) / STAR_RZ) ** 0.7
        for j in ((-1, 0, 1) if heart <= 0.75 else (0,)):
            if not any((x, j, k) in p.cells for p in whole):
                tail.cells[(x, j, k)] = "glow" if heart <= 0.5 and j != 0 else "fin"

    # the side fins: a long ray each with a line of light, and two small ones under the belly
    for side in (1, -1):
        for x, drop, lean, shape, thick, lit in ((-34, 3.0, -0.45, PECTORAL, 1.6, ((2, 0), (20, 6.5))), (-6, 5.0, -0.7, PELVIC, 1.4, None)):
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
