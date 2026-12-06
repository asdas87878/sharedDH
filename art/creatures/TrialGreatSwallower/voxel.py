"""Great Swallower (trial): the fourth fish of Inside the Beast, and its biggest. A huge dark fish that is mostly mouth
and stomach: the lower jaw juts out past the upper one and both carry long pale fangs, the throat behind them is lit
bile yellow, the eye is a small ring of light, and under the body hangs a stretched red sack of a stomach with bands of
light round it, as if what it swallowed still glows. Bone spines down the back, a row of small lights down the flank,
two fins that paddle, a tall forked tail. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Great Swallower (trial)", "INSIDE THE BEAST", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#33274A", "under": "#1E172C", "sack": "#8E2F4F", "gum": "#B03A52", "maw": "#2A0A14", "fin": "#5A3E7A",
           "tooth": "#F6EBCB", "glow": "#E8FF4A"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 7.6, 116.0
HEAD = (-84, -2)

X0, X1 = -100, 100
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 6, -18, 7), (-96, 9, -21, 10), (-90, 12, -24, 13), (-70, 15, -27, 17), (-50, 16, -26, 19), (-20, 16, -24, 19),
        (12, 14, -20, 17), (30, 11, -14, 14), (55, 7, -7, 10), (80, 4, -3, 6), (X1, 2, -1, 4))
S0, S1, S_TOP = -54, 14, -14  # the stomach: a round sack that hangs under the body between these, a slice to every four cubes
CORNER = -64  # the corner of the mouth
PIECES = (("Head", X0), ("B1", 17), ("B1b", 32), ("B2", 47), ("B3", 62), ("B4", 77), ("B5", 89))  # the joints are behind the stomach
SWAY = (2.5, 4, 6, 8, 10, 12)  # degrees, joint by joint down the tail
SPINES = ((-62.5, 7.0), (-54.5, 8.5), (-46.5, 9.0), (-14.5, 9.0), (-6.5, 8.5), (1.5, 7.5), (9.5, 6.5), (17.5, 5.5))  # x, length
FIN = ((0, -4), (10, -6), (20, -2), (24, 6), (16, 11), (0, 8))  # a paddle: (out, back) from its root
SEAT_X = -30


def base(x):
    """the slice that x belongs to: a slice to every three cubes"""
    return X0 + ((x - X0) // 3) * 3 + 1.5


def row(x):
    """slice x: (cubes out, bottom, top)"""
    return tuple(round(vl.between(KEYS, base(x), k)) for k in (1, 2, 3))


def gape(x):
    """the mouth at slice x: (the lower jaw's top, the upper jaw's bottom); None behind the corner"""
    if x >= CORNER:
        return None
    t = (base(x) - X0) / (CORNER - X0)
    return (round(-14 + 8 * t), round(2 - 8 * t))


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


def sack(x):
    """the stomach at slice x: (cubes out, bottom); it swells to the middle and is lost inside the body at its ends"""
    at = S0 + ((x - S0) // 4) * 4 + 2.0
    swell = math.sqrt(1 - ((at + 20) / 35) ** 2)
    return (round(5 + 14 * swell), round(-16 - 30 * swell ** 1.6))


def oval(n, r, q):
    """the corners of a slice n cubes out that is round over r rows, in steps of q rows"""
    out = []
    for i in range(0, r, q):
        rows = min(q, r - i)
        inset = round(n - n * math.sqrt(max(0.0, 1 - ((r - i - rows / 2) / r) ** 2)))
        if inset >= 1:
            out.append((min(inset, n), rows))
    return out or [(1, 1)]


def build(m):
    # the body: a round slice to every two cubes, in seven parts; each reaches a slice into the one in front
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
    head = parts["Head"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    # the mouth: a wedge cut right through the head, the lower jaw four cubes longer than the upper one
    for (i, j, k) in list(head.cells):
        g = gape(i)
        if g and (g[0] <= k < g[1] or (i < X0 + 6 and k >= g[0])):
            del head.cells[(i, j, k)]
    for (i, j, k) in list(head.cells):  # the mouth's own faces: gums, then the dark, then the lit throat
        g = gape(i) or (-6, -6)
        if i < CORNER + 4 and k in (g[0] - 1, g[1]) and (i < CORNER or -8 <= k <= -5):
            t = (i - X0) / (CORNER - X0)
            head.cells[(i, j, k)] = "gum" if t < 0.5 else "maw" if t < 0.72 else "glow"

    # the colours: a darker underside, the stomach red with bands of light round it
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was != "hide":
                continue
            n, bot, top = ROWS[i]
            if k < bot + max(2, (top - bot) // 4):
                part.cells[(i, j, k)] = "under"
            elif k == top - 1:
                part.cells[(i, j, k)] = "hide+"

    # the stomach: red, darker underneath, with bands of light round it where it hangs clear of the body
    for x in range(S0, S1):
        n, bot = sack(x)
        cut = oval(n, (S_TOP - bot) // 2, 3 if n < 14 else 4)
        head.hull(x, x + 1, n, bot, S_TOP, "sack", cut, cut)
        lit = ((x - S0) // 4) % 2 == 1 and (x - S0) % 4 in (1, 2) and abs(x + 20) < 28
        for (i, j, k), was in list(head.cells.items()):
            if i == x and was == "sack":
                if lit and bot + 4 <= k < ROWS[x][1] - 2:
                    head.cells[(i, j, k)] = "glow"
                elif k < bot + 5:
                    head.cells[(i, j, k)] = "sack-"

    # the fangs: each stands on whole cubes of the jaw's edge; long at the front, short at the corner
    def edge(xc, k):
        """the outermost y at which a fang's base is buried in the row k round x = xc"""
        cols = (math.floor(xc) - 1, math.floor(xc), math.floor(xc) + 1)
        for j in range(18, 1, -1):
            if all((i, jj, kk) in head.cells for i in cols for jj in (j - 1, j, j + 1) for kk in (k, k + 1)):
                return j
        return None

    for n_fang in range(6):
        t = n_fang / 5
        xu, xl = X0 + 11.0 + 5 * n_fang, X0 + 3.5 + 5 * n_fang  # the upper ones stand between the lower ones
        ku = max((gape(i) or (0, -6))[1] for i in range(math.floor(xu) - 1, math.floor(xu) + 2))  # the upper jaw's lowest row there
        kl = min(gape(i)[0] for i in range(math.floor(xl) - 1, math.floor(xl) + 2))  # the lower jaw's top face there
        ju, jl = edge(xu, ku), edge(xl, kl - 2)
        if ju and xu <= CORNER - 4:
            head.tooth(xu, float(ju), ku + 0.35, 1.6, 8.5 - 5.5 * t, "tooth", mirror=True, lean=(-0.8, -1.0))
        if jl:
            head.tooth(xl, float(jl), kl - 0.35, 2.2, -(10.0 - 6.5 * t), "tooth", mirror=True, lean=(-0.8, -1.0))
    kl = min(gape(i)[0] for i in (X0, X0 + 1, X0 + 2))
    head.tooth(X0 + 1.5, 0.0, kl - 0.35, 2.2, -8.0, "tooth", mirror=False, lean=(-1.0, 0.0))  # one more at the jaw's tip

    # the eye: a small ring of light in a dark socket; the lights down the flank
    ex, ez = -80, 8
    socket = {(ex + a, ez + b) for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 6}
    ring = {(ex + a, ez + b) for a in range(-2, 3) for b in range(-2, 3) if max(abs(a), abs(b)) == 2 and abs(a) + abs(b) < 4}
    vl.stamp(whole, socket, "maw")
    vl.stamp(whole, ring | {(ex, ez)}, "glow")
    vl.stamp(whole, {(x + a, b + c) for x in range(-58, 86, 12) for a in (0, 1) for c in (0, 1)
                     for b in [round(vl.between(((-58, 2), (20, 4), (86, 3)), x, 1))]}, "glow")

    # the spines down the back, clear of the seat
    for x, length in SPINES:
        z = min(ROWS[a][2] for a in range(math.floor(x - 1.2), math.floor(x + 1.2) + 1))
        part_at(math.floor(x)).tooth(x, 0.0, z - 0.35, 2.4, -length, "tooth", mirror=False, lean=(2.2, 0.0))

    # the fins: one cube thick. A fin on the back, one under the tail, and the forked tail
    def fin(x, k):
        part_at(min(x, X1 - 1)).cells[(x, 0, k)] = "fin-" if x % 4 == 0 else "fin"

    for x in range(28, 66):
        for k in range(ROWS[x][2], ROWS[x][2] + round(11 * math.sin(math.pi * (x - 28) / 37) ** 0.6)):
            fin(x, k)
    for x in range(36, 70):
        for k in range(ROWS[x][1] - round(8 * math.sin(math.pi * (x - 36) / 33) ** 0.6), ROWS[x][1]):
            fin(x, k)
    for x in range(84, 118):  # the tail: two lobes that spread as they go back, a notch between them
        t = (x - 84) / 33
        spread, notch = round(2 + 22 * t ** 0.8), round(max(0.0, (x - 100) * 0.9))
        zc = mid(min(x, X1 - 1))
        for k in range(zc - spread, zc + spread + 2):
            inside = (ROWS[x][1] <= k < ROWS[x][2]) if x < X1 else False
            far = abs(k - zc - 0.5)
            if not inside and far >= notch and far <= spread + 1 - max(0.0, (x - 108) * 1.6):
                fin(x, k)

    # the paddles: a part each
    for tag, side in (("R", 1), ("L", -1)):
        n = ROWS[-50][0]
        o = (-50.0, side * (n - 2.5), -3.0)
        across = vl.unit((0.0, side * 1.0, -0.45))
        back = (1.0, 0.0, 0.0)
        paddle = m.part("Fin" + tag, o, "Head")
        vl.slab(paddle, o, across, back, vl.unit(vl.cross(across, back)), FIN, 1.6, "fin")


def pose(parts, phase):
    """the body swims as a chain, the head turning a little against it; the paddles row"""
    parts["Head"].rotation_euler.z = math.radians(1.5) * math.sin(phase + math.pi)
    for k, (name, _) in enumerate(PIECES[1:]):
        parts[name].rotation_euler.z = math.radians(SWAY[k]) * math.sin(phase - 0.75 * (k + 1))
    for tag, side in (("R", 1), ("L", -1)):
        parts["Fin" + tag].rotation_euler.x = side * math.radians(14) * math.sin(phase)
