"""Pixel Fish (trial): the first fish of the Glitch Sea. A deep-bodied neon green fish that loses its resolution from
nose to tail: the head is drawn fine (a slice to every two cubes), the body in pixels of three cubes, then four, then
five, and the tail fin is big square pixels that come loose and drift off behind it, shrinking, as cyan light. A square
pixel eye with a ring of light and one white highlight, a row of squares of light down the flank that grow with the
pixels, a dithered edge where the green meets the dark underside, violet fins in pixel steps. Our own design from the
name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Pixel Fish (trial)", "GLITCH SEA", "RARE"
U = 0.5
PALETTE = {"hide": "#63F23C", "under": "#127A5C", "fin": "#5A2CE0", "maw": "#160B2E", "white": "#FFFFFF", "pink": "#FF3FB4", "lite": "#C4FF8A",
           "glow": "#3DF5FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 6.2, 94.0

X0, X1 = -60, 44
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 2, -3, 3), (-56, 6, -7, 6), (-50, 8, -11, 10), (-40, 11, -15, 14), (-22, 12, -17, 17), (0, 11, -15, 15),
        (18, 7, -10, 10), (32, 4, -6, 6), (40, 3, -6, 6), (X1, 3, -6, 6))
ZONES = ((X0, 2), (-24, 3), (6, 4), (26, 6))  # (from x, the pixel's size in cubes): the resolution drops toward the tail


def zone(x):
    return [z for z in ZONES if z[0] <= x][-1]


def block(x):
    return zone(x)[1]


def pixel(x):
    """which pixel of its zone slice x is in"""
    start, b = zone(x)
    return (x - start) // b


def row(x):
    """slice x: (cubes out, bottom, top), read at the middle of its pixel and rounded to that pixel's size"""
    start, b = zone(x)
    at = start + pixel(x) * b + b / 2
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    if b == 2:
        return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps
    h = max(1, b // 2)
    return (max(round(n / h) * h, h), round(bot / b) * b, round(top / b) * b)


ROWS = {x: row(x) for x in range(X0, X1)}
PIECES = (("Body", X0), ("T1", 6), ("T2", 26), ("T3", 38))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [4, 7, 11], "phaseStep": 0.7, "headCounter": 2}
SEAT_X = -19
PX = 6  # the tail fin's pixel, in cubes
TAIL = ((0, -1), (0, 0), (1, -2), (1, -1), (1, 0), (1, 1), (2, -3), (2, -2), (2, -1), (2, 0), (2, 1), (2, 2),
        (3, -3), (3, -2), (3, 1), (3, 2))  # (column, row)
LOOSE = ((26, -25, 6, "fin"), (27, 18, 6, "fin"), (30, -4, 5, "glow"), (35, -15, 5, "glow"), (36, 8, 5, "glow"),
         (40, 22, 4, "glow"), (43, -27, 4, "pink"), (44, -5, 4, "glow"), (50, 12, 3, "glow"), (52, -16, 3, "glow"),
         (56, 2, 3, "glow"), (60, 19, 2, "pink"), (62, -8, 2, "glow"), (66, 6, 2, "glow"))
# the pixels that came loose: (back from the tail's root, up, size, colour)


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n, b):
    """round corners for a slice n cubes out: a step to every row on the head (two rows on the big slices), a step to
    every pixel behind it"""
    if n < 1:
        return []
    q, h, out = (b if b > 2 else (1 if n < 8 else 2)), max(1, b // 2), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round((n - math.sqrt(n * n - (n - i - rows / 2) ** 2)) / h) * h
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0], block(x)) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def build(m):
    # the body: a round slice to every pixel; the tail in three parts, each reaching a slice into the one in front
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

    # the underside: darker under a line one pixel below the middle, and one row of dither above it behind the head
    vl.belly(whole, ROWS, tuple((x, -4 if block(min(x, X1 - 1)) == 2 else -block(min(x, X1 - 1))) for x in range(X0, X1 + 1)),
             "hide", "under")
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            b = block(i)
            if b > 2 and was.startswith("hide") and -b <= k < 0 and pixel(i) % 2 == 0:
                part.cells[(i, j, k)] = "under"
            elif b > 2 and was == "under" and -2 * b <= k < -b and pixel(i) % 2 == 1:
                part.cells[(i, j, k)] = "hide"

    # the line of light: a line behind the gill that breaks into squares, one to every second pixel, growing with them
    line = {(x, k) for x in range(-34, -24) for k in (0, 1)}
    line |= {(x, k) for x in range(-24, X1) if pixel(x) % 2 == 1 for k in range(0, block(x))}
    vl.stamp(whole, line, "glow")
    # a glint on the shoulder, as a sprite has: a run of pale pixels and one more behind it
    vl.stamp(whole, {(x, k) for x in list(range(-21, -9)) + [-3, -2, -1] for k in (9, 10, 11)}, "lite")
    # two pixels that came out wrong
    for x0, k0 in ((6, 8), (18, 4)):
        b = block(x0)
        vl.stamp(whole, {(x0 + a, k0 + c) for a in range(b) for c in range(b)}, "pink")

    # the face: a square eye (a ring of light round a dark pupil, one white highlight), a mouth with two teeth, a gill
    ex, ez = -46, mid(-46) + 3
    near = [(a, c, max(abs(a), abs(c))) for a in range(-5, 6) for c in range(-5, 6)]
    vl.stamp(whole, {(ex + a, ez + c) for a, c, r in near if r <= 4}, "maw")
    vl.stamp(whole, {(ex + a, ez + c) for a, c, r in near if 2 <= r <= 3}, "glow")
    vl.stamp(whole, {(ex + a, ez + c) for a in (-3, -2) for c in (2, 3)}, "white")
    vl.stamp(whole, {(x, -2) for x in range(X0, -50)} | {(x, -3) for x in (-51, -50, -49)}, "maw")
    vl.stamp(whole, {(x, k) for x in (-58, -57, -54, -53) for k in (-1, 0)}, "white")
    vl.stamp(whole, vl.stroke([(-36, mid(-36) + 8), (-34, mid(-36)), (-36, mid(-36) - 8)]), "under")

    # the fins on the middle line, in pixel steps: one on the back behind the rider, a smaller one under the tail
    def fin(x, k):
        part_at(x).cells[(x, 0, k)] = "fin-" if pixel(x) % 2 else "fin"

    for x in range(-12, 32):
        start, b = zone(x)
        at = start + pixel(x) * b + b / 2
        h = 15 * ((at + 12) / 14) ** 0.8 if at < 2 else 15 * max(1 - (at - 2) / 30, 0) ** 1.2
        for k in range(ROWS[x][2], ROWS[x][2] + round(h / b) * b):
            fin(x, k)
    for x in range(10, 31):
        start, b = zone(x)
        at = start + pixel(x) * b + b / 2
        h = 8 * ((at - 10) / 10) ** 1.3 if at < 20 else 8 * max(1 - (at - 20) / 11, 0) ** 0.8
        for k in range(ROWS[x][1] - round(h / b) * b, ROWS[x][1]):
            fin(x, k)

    # the side fins: a stair of pixels out, down and back from the flank
    n0 = ROWS[-30][0]
    for s, (xa, xb) in enumerate(((-33, -21), (-30, -18), (-27, -15), (-21, -12))):
        for x in range(xa, xb):
            tone = "fin-" if ((x + 33) // 3 + s) % 2 else "fin"
            body.pair(x, x + 1, n0 - 2 + 3 * s, n0 + 2 + 3 * s, -8 - 2 * s, -6 - 2 * s, tone)

    # the tail: a forked fin of big pixels, three cubes thick at its root, and the pixels that have come loose
    cz = mid(X1 - 1) + 1
    for c, r in TAIL:
        for x in range(X1 - 1 + c * PX, X1 - 1 + (c + 1) * PX):
            for k in range(cz + r * PX, cz + (r + 1) * PX):
                for j in ((-1, 0, 1) if c < 2 else (0,)):
                    if not any((x, j, k) in p.cells for p in whole):
                        tail.cells[(x, j, k)] = "fin-" if (c + r) % 2 else "fin"
    for back, up, size, colour in LOOSE:
        tail.box(X1 + back, X1 + back + size, 0, 1, cz + up, cz + up + size, colour)
