"""Molten Dunkleosteus (trial): the fifth fish of The Golden Core, the last of the seven more, and its biggest. A huge
armoured fish in dark iron: a blunt bulldog head and a trunk shield of plates, with molten gold in every seam (three
rings round the body, two lines down each flank, one down the back) that drips down the plates and runs back in streaks
over the bare soot-black body behind the armour. The jaws are blades of gold leaf with two cusps each, the mouth glows
inside like a crucible, the eye sits in a ring of gold, the fins and the long upper tail lobe are gold. Our own design
from the name. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Molten Dunkleosteus (trial)", "THE GOLDEN CORE", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#454A57", "under": "#23252E", "soot": "#2A1608", "gold": "#FFC928", "amber": "#F59A1B", "maw": "#2A1608",
           "glow": "#FFF3B8"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide"]}]
FRAME, ORTHO = 8.2, 124.0
HEAD = (-94, 2)

X0, X1 = -106, 86
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 9, -12, 10), (-99, 14, -18, 17), (-88, 18, -23, 23), (-70, 20, -25, 26), (-45, 21, -25, 27), (-20, 19, -22, 25),
        (10, 14, -15, 19), (40, 9, -8, 12), (65, 5, -4, 7), (X1, 3, -2, 4))
CORNER, CORNER_Z = -76, -4  # the corner of the mouth
ARMOUR = -16  # the armour ends here; the body behind it is bare
RINGS = (-64, -40, ARMOUR)  # the seams that run right round the body
PIECES = (("Head", X0), ("B1", 8), ("B2", 32), ("B3", 56), ("B4", 74))
SWAY = (3, 6, 9, 13)  # degrees, joint by joint down the tail
DRIPS = ((-80, 5), (-72, 9), (-58, 4), (-52, 11), (-46, 6), (-33, 8), (-27, 4))  # x, cubes down from the upper seam
STREAKS = ((15, 20), (10, 14), (4, 26), (-3, 18), (-9, 30))  # height from the middle, cubes back from the armour's end
CUSPS = ((1.5, 9.0, True), (5.5, 8.0, False), (9.5, 5.0, True), (12.5, 4.0, False))  # x from the nose, length, on the upper jaw
PADDLE = ((0, -4), (9, -6), (20, -2), (25, 6), (16, 11), (0, 8))  # a side fin: (out, back) from its root
BACK_FIN = ((0, 0), (21, 0), (27, 14), (20, 16), (8, 9))  # (back, up) from its root
TAIL_UP = ((0, -1.5), (9, -1), (30, 24), (26, 26), (3, 2.5))
TAIL_LOW = ((0, 1.5), (3, -2), (18, -14), (21, -13), (9, 1))
SEAT_X = -45


def base(x):
    """the slice that x belongs to: a slice to every six cubes"""
    return X0 + ((x - X0) // 6) * 6 + 3.0


def row(x):
    """slice x: (cubes out, bottom, top)"""
    n, bot, top = (vl.between(KEYS, base(x), k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))


def gape(x):
    """the mouth at slice x: (the lower jaw's top, the upper jaw's bottom); None behind the corner"""
    if x >= CORNER:
        return None
    t = (base(x) - X0) / (CORNER - X0)
    return (round(-8 + 4 * t), round(6 - 10 * t))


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


def build(m):
    # the body: a round slice to every six cubes, in five parts; each reaches a slice into the one in front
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

    # the mouth: a wedge cut right through the head
    for (i, j, k) in list(head.cells):
        g = gape(i)
        if g and g[0] <= k < g[1]:
            del head.cells[(i, j, k)]

    # the colours: iron armour over a darker underside, the bare body behind it soot black
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was == "hide":
                low = k < under_top(i)
                part.cells[(i, j, k)] = ("soot-" if low else "soot") if i >= ARMOUR else ("under" if low else "hide")

    # molten gold in the seams: three rings round the body and a line down the back
    for (i, j, k), was in list(head.cells.items()):
        if was in ("hide", "under", "soot", "soot-"):
            if any(r <= i < r + 2 for r in RINGS) or (k == ROWS[i][2] - 1 and abs(j) <= 1 and -94 <= i < ARMOUR):
                head.cells[(i, j, k)] = "glow"
    # two seams down each flank, drips down the plates from the upper one, streaks back over the bare body
    seams = {(x, mid(x) + 7 + b) for x in range(-86, ARMOUR) for b in (0, 1)}
    seams |= {(x, mid(x) - 9 + b) for x in range(CORNER, ARMOUR) for b in (0, 1)}
    for x, length in DRIPS:
        seams |= {(x + a, mid(x) + 7 - b) for a in (0, 1) for b in range(length + 1)}
    for dz, length in STREAKS:
        seams |= {(x, mid(ARMOUR) + dz + b) for x in range(ARMOUR, ARMOUR + length) for b in (0, 1)}
    vl.stamp(whole, seams, "glow")

    # the mouth's own faces: blades of gold leaf at the front, amber behind, the throat lit
    for (i, j, k) in list(head.cells):
        g = gape(i) or (CORNER_Z, CORNER_Z)
        if i < CORNER + 6 and k in (g[0] - 1, g[1]) and (i < CORNER or CORNER_Z - 2 <= k <= CORNER_Z + 1):
            t = (base(i) - X0) / (CORNER - X0)
            head.cells[(i, j, k)] = "gold" if t < 0.45 else "amber" if t < 0.8 else "glow"

    # the cusps: two a jaw a side, each on whole cubes of the jaw's edge
    def edge(xc, k):
        """the outermost y at which a cusp's base is buried in the row k round x = xc"""
        cols = (math.floor(xc) - 1, math.floor(xc), math.floor(xc) + 1)
        for j in range(20, 1, -1):
            if all((i, jj, kk) in head.cells for i in cols for jj in (j - 1, j, j + 1) for kk in (k, k + 1)):
                return j
        return None

    for dx, length, upper in CUSPS:
        x = X0 + dx
        g = gape(math.floor(x))
        j = edge(x, g[1] if upper else g[0] - 2)
        if j:
            z, down = (g[1] + 0.35, length) if upper else (g[0] - 0.35, -length)
            head.tooth(x, float(j), z, 2.2, down, "gold", mirror=True, lean=(-0.6, -0.8))

    # the eye: a ring of gold round a dark socket, a point of light
    ex, ez = -90, 9
    near = [(a, b, math.hypot(a, b)) for a in range(-5, 6) for b in range(-5, 6)]
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.6}, "gold")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 3.4}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 1.6}, "glow")

    # the fins: plates of gold. One on the back, the tail's long upper lobe and short lower one, two paddles
    back, up, side_way = (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0)
    vl.slab(parts["B1"], (10.0, 0.0, 12.0), back, up, side_way, BACK_FIN, 1.4, "gold")
    root = (X1 - 8.0, 0.0, mid(X1 - 8) + 0.5)
    vl.slab(parts["B4"], root, back, up, side_way, TAIL_UP, 1.4, "gold")
    vl.slab(parts["B4"], root, back, up, side_way, TAIL_LOW, 1.0, "gold-")
    for tag, side in (("R", 1), ("L", -1)):
        n = ROWS[-34][0]
        o = (-34.0, side * (n - 2.5), mid(-34) - 3.0)
        across = vl.unit((0.0, side * 1.0, -0.6))
        paddle = m.part("Fin" + tag, o, "Head")
        vl.slab(paddle, o, across, back, vl.unit(vl.cross(across, back)), PADDLE, 1.6, "gold")


def pose(parts, phase):
    """the armoured front rides stiff, the bare tail swims as a chain; the paddles row"""
    parts["Head"].rotation_euler.z = math.radians(1.2) * math.sin(phase + math.pi)
    for k, (name, _) in enumerate(PIECES[1:]):
        parts[name].rotation_euler.z = math.radians(SWAY[k]) * math.sin(phase - 0.75 * (k + 1))
    for tag, side in (("R", 1), ("L", -1)):
        parts["Fin" + tag].rotation_euler.x = side * math.radians(12) * math.sin(phase)
