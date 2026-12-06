"""Error Angler (trial): the fifth fish of the Glitch Sea, one of the seven more. A fat anglerfish in dead-screen blue:
its lure is a red warning sign (a lit triangle with an exclamation mark) that hangs from a dark stalk in front of the
mouth, the inside of the mouth is the missing-picture check, lines of error text run down the flank in cyan light, and
one strip of the body has slipped up three cubes, taking its text with it. Long pale fangs on a lower jaw that juts out,
a small ring of an eye, dark fins with a lit edge, loose pixels behind the tail. Our own design from the name.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "ERROR Angler (trial)", "GLITCH SEA", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#2456E8", "under": "#142C8C", "fin": "#160B2E", "maw": "#160B2E", "tooth": "#F4F7FF",
           "pink": "#FF2BE0", "void": "#121216", "glow": "#3DF5FF", "warn": "#FF2A3C", "mark": "#FFF4F4"}
GLOW = {"glow": 1.2, "warn": 1.2, "mark": 0.9}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide"]}]
FRAME, ORTHO = 6.4, 96.0
HEAD = (-58, 2)

X0, X1 = -64, 56
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 8, -16, 6), (-58, 12, -21, 11), (-46, 17, -25, 18), (-28, 20, -26, 23), (-8, 19, -23, 22), (12, 15, -17, 17),
        (30, 10, -10, 11), (44, 6, -5, 7), (X1, 4, -3, 5))
CORNER, CORNER_Z = -40, -5  # the corner of the mouth
PIECES = (("Head", X0), ("B1", 17), ("B2", 29), ("B3", 41), ("B4", 50))
SWAY = (4, 7, 10, 13)  # degrees, joint by joint down the tail
TEAR = (-1, 5, 3)  # the strip that has slipped: from, to, cubes up
SIGN = (-75, 25)  # the warning sign: the middle of its base
STALK = ((-42, 19), (-45, 33), (-54, 43), (-66, 48), (-75, 46))
TEXT = {6: ((-34, 12), (-19, 7), (-9, 14), (8, 6)), 1: ((-34, 7), (-24, 15), (-6, 9)), -4: ((-34, 10), (-21, 6))}
FIN = ((0, -3), (7, -4), (14, -1), (17, 5), (11, 8), (0, 6))  # a paddle: (out, back) from its root
SEAT_X = -24


def base(x):
    """the slice that x belongs to: a slice to every three cubes"""
    return X0 + ((x - X0) // 3) * 3 + 1.5


def row(x):
    """slice x: (cubes out, bottom, top); the slipped strip stands three cubes higher"""
    n, bot, top = (vl.between(KEYS, base(x), k) for k in (1, 2, 3))
    up = TEAR[2] if TEAR[0] <= x < TEAR[1] else 0
    return (round(n + 0.49), round(bot) + up, round(top) + up)


def gape(x):
    """the mouth at slice x: (the lower jaw's top, the upper jaw's bottom); None behind the corner"""
    if x >= CORNER:
        return None
    t = (base(x) - X0) / (CORNER - X0)
    return (round(-10 + 5 * t), round(4 - 9 * t))


ROWS = {x: row(x) for x in range(X0, X1)}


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


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def under_top(x):
    """where the dark underside ends at slice x: on the corner step nearest a quarter of the way up"""
    n, bot, top = ROWS[x]
    acc, best = 0, 2
    for _, rows in CUTS[x]:
        acc += rows
        if abs(acc - (top - bot) / 4) < abs(best - (top - bot) / 4):
            best = acc
    return bot + best


def check(i, j, k):
    """the missing-picture check, three cubes to a square"""
    return (i // 3 + (abs(j) + 1) // 3 + k // 3) % 2


def build(m):
    # the body: a round slice to every three cubes, in five parts; each reaches a slice into the one in front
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
    head, last = parts["Head"], parts["B4"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    # the mouth: a wedge cut right through the head, the lower jaw six cubes longer than the upper one
    for (i, j, k) in list(head.cells):
        g = gape(i)
        if g and (g[0] <= k < g[1] or (i < X0 + 6 and k >= g[0])):
            del head.cells[(i, j, k)]
    for (i, j, k) in list(head.cells):  # the mouth's own faces: the missing-picture check, the throat lit
        g = gape(i) or (CORNER_Z, CORNER_Z)
        if i < CORNER + 3 and k in (g[0] - 1, g[1]) and (i < CORNER or CORNER_Z - 2 <= k <= CORNER_Z + 1):
            t = (i - X0) / (CORNER - X0)
            head.cells[(i, j, k)] = "glow" if t > 0.86 else "pink" if check(i, j, k) else "void"

    # the colours: a darker underside
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was == "hide" and k < under_top(i):
                part.cells[(i, j, k)] = "under"

    # the error text: lines of light down the flank, a cursor after the last; they follow the slipped strip
    text = set()
    for dz, words in TEXT.items():
        for x0, length in words:
            text |= {(x, mid(x) + dz) for x in range(x0, x0 + length)}
    text |= {(x, mid(x) - 4 + b) for x in range(-13, -10) for b in (-1, 0, 1)}
    vl.stamp(whole, text, "glow", on="hide")

    # the fangs: each stands on whole cubes of the jaw's edge; long at the front, short at the corner
    def edge(xc, k):
        """the outermost y at which a fang's base is buried in the row k round x = xc"""
        cols = (math.floor(xc) - 1, math.floor(xc), math.floor(xc) + 1)
        for j in range(18, 1, -1):
            if all((i, jj, kk) in head.cells for i in cols for jj in (j - 1, j, j + 1) for kk in (k, k + 1)):
                return j
        return None

    for n_fang in range(4):
        t = n_fang / 3
        xu, xl = X0 + 10.0 + 5 * n_fang, X0 + 2.5 + 5 * n_fang  # the upper ones stand between the lower ones
        ku = max((gape(i) or (0, CORNER_Z))[1] for i in range(math.floor(xu) - 1, math.floor(xu) + 2))
        kl = min(gape(i)[0] for i in range(math.floor(xl) - 1, math.floor(xl) + 2))
        ju, jl = edge(xu, ku), edge(xl, kl - 2)
        if ju and xu <= CORNER - 4:
            head.tooth(xu, float(ju), ku + 0.35, 1.6, 7.5 - 4.0 * t, "tooth", mirror=True, lean=(-0.8, -1.0))
        if jl:
            head.tooth(xl, float(jl), kl - 0.35, 2.2, -(10.0 - 5.5 * t), "tooth", mirror=True, lean=(-0.8, -1.0))
    kl = min(gape(i)[0] for i in (X0, X0 + 1, X0 + 2))
    head.tooth(X0 + 1.5, 0.0, kl - 0.35, 2.2, -8.0, "tooth", mirror=False, lean=(-1.0, 0.0))  # one more at the jaw's tip

    # the eye: a small ring of light in a dark socket
    ex, ez = -52, 8
    socket = {(ex + a, ez + b) for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 6}
    ring = {(ex + a, ez + b) for a in range(-2, 3) for b in range(-2, 3) if max(abs(a), abs(b)) == 2 and abs(a) + abs(b) < 4}
    vl.stamp(whole, socket, "maw")
    vl.stamp(whole, ring | {(ex, ez)}, "glow")

    # the lure: a dark stalk from the brow, three cubes thick, and the warning sign that hangs from its end
    for x, k in vl.stroke(STALK):
        for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)):
            for j in (-1, 0, 1):
                head.cells.setdefault((x + a, j, k + b), "fin")
    sx, sz = SIGN
    for h in range(21):
        half = round(11 * (1 - h / 21))
        for a in range(-half, half + 1):
            mark = abs(a) <= 1 and (3 <= h <= 4 or 7 <= h <= 14)
            for j in (-1, 0, 1):
                head.cells[(sx + a, j, sz + h)] = "mark" if mark else "warn"

    # the fins: one cube thick, dark with a lit edge. One on the back, one under the tail, and the tail's fan
    def fin(cells, lit):
        for (x, k) in cells:
            colour = "glow" if (x, k) in lit else "fin"
            part_at(min(x, X1 - 1)).cells[(x, 0, k)] = colour

    back = {(x, k) for x in range(10, 41) for k in range(ROWS[x][2], ROWS[x][2] + round(11 * math.sin(math.pi * (x - 10) / 30) ** 0.6))}
    fin(back, {(x, k) for x, k in back if (x, k + 1) not in back})
    under = {(x, k) for x in range(22, 43) for k in range(ROWS[x][1] - round(7 * math.sin(math.pi * (x - 22) / 20) ** 0.6), ROWS[x][1])}
    fin(under, {(x, k) for x, k in under if (x, k - 1) not in under})
    tail = set()
    for x in range(X1 - 8, X1 + 22):
        t = (x - (X1 - 8)) / 29
        spread, notch = round(3 + 15 * t ** 0.7), max(0.0, (x - (X1 + 13)) * 0.7)
        zc = mid(min(x, X1 - 1))
        for k in range(zc - spread, zc + spread + 2):
            inside = (ROWS[x][1] <= k < ROWS[x][2]) if x < X1 else False
            far = abs(k - zc - 0.5)
            if not inside and notch <= far <= spread + 1 - max(0.0, (x - (X1 + 15)) * 1.5):
                tail.add((x, k))
    fin(tail, {(x, k) for x, k in tail if (x + 1, k) not in tail or (x + 2, k) not in tail})

    # loose pixels behind the tail
    zc = mid(X1 - 1)
    for a, b, colour in ((26, 7, "glow"), (29, -5, "pink"), (33, 1, "glow"), (25, -12, "void"), (31, 12, "pink")):
        for i in (0, 1):
            for j in (-1, 0, 1):
                for k in (0, 1):
                    last.cells[(X1 + a + i, j, zc + b + k)] = colour

    # the paddles: a part each
    for tag, side in (("R", 1), ("L", -1)):
        n = ROWS[-30][0]
        o = (-30.0, side * (n - 2.5), mid(-30) - 2.0)
        across = vl.unit((0.0, side * 1.0, -0.45))
        back_way = (1.0, 0.0, 0.0)
        paddle = m.part("Fin" + tag, o, "Head")
        vl.slab(paddle, o, across, back_way, vl.unit(vl.cross(across, back_way)), FIN, 1.6, "fin")


def pose(parts, phase):
    """the body swims as a chain, the head turning a little against it; the paddles row"""
    parts["Head"].rotation_euler.z = math.radians(1.5) * math.sin(phase + math.pi)
    for k, (name, _) in enumerate(PIECES[1:]):
        parts[name].rotation_euler.z = math.radians(SWAY[k]) * math.sin(phase - 0.75 * (k + 1))
    for tag, side in (("R", 1), ("L", -1)):
        parts["Fin" + tag].rotation_euler.x = side * math.radians(14) * math.sin(phase)
