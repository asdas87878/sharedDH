"""Comet Oarfish (trial): the fourth fish of Starfall Trench, the area's biggest. A ribbon of a fish that is a comet:
the head is its bright core, with a crown of navy spines and a web of light that streams back from the brow, and the
long flat body cools behind it from ice white through sky and blue to indigo in ragged steps, a tone darker underneath,
strung with spots of light that shrink toward the tail. A navy ribbon fin runs down the back, two long oars hang under
the head and end in lit paddles, and the tail ends in a small fan of light. The body rises and dips along its length.
Our own design from the name on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Comet Oarfish (trial)", "STARFALL TRENCH", "MYTHIC"
U = 0.5
PALETTE = {"ice": "#DCEBF7", "sky": "#A9CDEE", "blue": "#6F9FE0", "deep": "#4468CC", "indigo": "#2B3A8C", "fin": "#1D2466",
           "maw": "#0B1030", "glow": "#EAF2FF", "veil": "#8FC0FF"}
GLOW = {"glow": 1.2, "veil": 0.7}  # veil: the light of the free-standing webs (white is lost off the body)
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["ice", "sky", "blue", "deep", "indigo"]}]
FRAME, ORTHO = 8.8, 130.0

X0, X1 = -110, 98
N_KEYS = ((X0, 2), (-106, 4), (-98, 6), (-60, 6), (0, 5), (56, 3), (86, 2), (X1, 1))  # cubes out: a flat-sided fish
H_KEYS = ((X0, 4), (-106, 8), (-100, 12), (-90, 13), (-60, 12), (0, 10), (56, 7), (86, 3), (X1, 2))  # half the height
WAVE = ((X0, -2), (-98, 4), (-84, 4), (-40, -3), (10, 3), (56, -2), (X1, 0))  # the middle line's height: the snout dips, so the brow is steep
BANDS = ((-72, "ice"), (-32, "sky"), (8, "blue"), (48, "deep"), (999, "indigo"))  # a colour as far back as x
PIECES = (("Head", X0), ("B1", -70), ("B2", -48), ("B3", -26), ("B4", -4), ("B5", 18), ("B6", 40), ("B7", 56), ("B8", 70), ("B9", 84))
SWING = (1.5, 2.2, 3.0, 4.0, 5.0, 6.0, 7.5, 9.0, 11.0)  # degrees, joint by joint
CREST = ((118, 19.0), (98, 26.0), (78, 31.0), (58, 34.0), (40, 36.0), (25, 35.0))  # a spine: its angle up from straight back, its length
PADDLE = ((-5.0, 0.0), (6.0, -5.5), (20.0, 0.0), (6.0, 5.5))
SEAT_X = -52


def wave(x):
    """the middle line's height at x: it eases from each height of WAVE to the next, so the curve is even"""
    for (xa, za), (xb, zb) in zip(WAVE, WAVE[1:]):
        if x <= xb:
            t = min(max((x - xa) / (xb - xa), 0.0), 1.0)
            return za + (zb - za) * (1 - math.cos(math.pi * t)) / 2
    return WAVE[-1][1]


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, h, z = round(vl.between(N_KEYS, at, 1) + 0.49), round(vl.between(H_KEYS, at, 1)), round(wave(at))
    return (n, z - h, z + h + 1)


ROWS = {x: row(x) for x in range(X0, X1)}


def mid(x):
    """the middle row of slice x"""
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
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)
HEAD = (-100, mid(-100) + 2)


def pose(parts, phase):
    """a slow wave runs down the body and grows toward the tail; the oars trail and sway"""
    sin = math.sin
    for k, (name, _) in enumerate(PIECES[1:]):
        parts[name].rotation_euler.z = math.radians(SWING[k]) * sin(phase - 0.6 * k)
    for tag, side in (("R", 1), ("L", -1)):
        parts["Oar" + tag].rotation_euler.x = side * math.radians(7) * sin(phase + 0.8)
        parts["Oar" + tag].rotation_euler.y = math.radians(6) * sin(phase)


def build(m):
    # the body: a tall flat-sided slice to every two cubes, in ten parts; each reaches a slice into the one in front
    parts, prev, starts_at = {}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, mid(x)), list(parts)[-1] if parts else None)
            if prev:
                fn, fbot, ftop, fcut = prev
                clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "ice-")
        seg.hull(x, x + 1, n, bot, top, "body", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    whole = list(parts.values())
    head = parts["Head"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    # the comet cools from its head to its tail: steps of colour with ragged edges, a tone darker underneath
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was != "body":
                continue
            drift = round(3.0 * math.sin(0.5 * (k - mid(i)) + i / 40) + 1.5 * math.sin(1.1 * abs(j) + 0.7))
            name = next(c for x, c in BANDS if i + drift < x)
            part.cells[(i, j, k)] = name + ("-" if k < mid(i) - 3 else "")

    # spots of light down the flank, smaller toward the tail
    for s in range(10):
        x, r = -76 + 17 * s, 3.3 - 0.25 * s
        cz = mid(x) + 1
        vl.stamp(whole, {(x + a, cz + b) for a in range(-4, 5) for b in range(-4, 5) if math.hypot(a, b) < r}, "glow")

    # dark bars on the upper flank, one between each two spots
    for s in range(9):
        x = -68 + 17 * s
        vl.stamp(whole, {(x + a, k) for a in (0, 1) for k in range(mid(x) + 4, ROWS[x][2] - 2)}, "fin")

    # the face: a ring of light round a dark pupil in a dark socket, a mouth that slopes down to the chin
    ex, ez = -100, mid(-100) + 3
    near = [(a, b, math.hypot(a, b)) for a in range(-6, 7) for b in range(-6, 7)]
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 5.2}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if 1.8 < r < 4.1}, "glow")
    low = ROWS[X0][1]
    vl.stamp(whole, {(X0 + a, low + 3 + a // 3 + b) for a in range(0, 10) for b in ((0, 1) if a < 5 else (0,))}, "maw")

    vl.stamp(whole, vl.stroke([(-90, mid(-90) + 8), (-88, mid(-90)), (-90, mid(-90) - 7)]), "blue")  # the gill

    # the crown: navy spines fanned back from the brow with a web of light between them
    root = (-97.5, 0.0, ROWS[-98][2] - 3.0)
    tips = [(root[0] + r * math.cos(math.radians(a)), 0.0, root[2] + r * math.sin(math.radians(a))) for a, r in CREST]
    vl.fan(head, root, tips, "fin", "veil", wide=1.6, reach=0.93, dip=0.84, tip="fin", tiplen=4.0)

    # the ribbon down the back, behind the seat: cubes, its edge in scallops, a lighter ray every sixth
    for x in range(-40, X1):
        tall = min(round(8 - 5 * (x + 40) / 138) + (1 if (x // 4) % 2 == 0 else 0), (x + 42) // 2)
        for k in range(ROWS[x][2], ROWS[x][2] + tall):
            part_at(x).cells[(x, 0, k)] = "fin-" if x % 6 == 0 else "fin"

    # the tail's end: a small fan of light
    end = parts["B9"]
    root = (X1 - 2.5, 0.0, mid(X1 - 1) + 0.5)
    tips = [(root[0] + r * math.cos(math.radians(a)), 0.0, root[2] + r * math.sin(math.radians(a)))
            for a, r in ((-52, 15.0), (-18, 19.0), (18, 19.0), (52, 15.0))]
    vl.fan(end, root, tips, "fin", "veil", wide=1.2, reach=0.92, dip=0.84, tip="fin", tiplen=3.0)

    # the oars: a long thin ray under each side of the head that ends in a paddle of light; a part each so that they sway
    n, bot, _ = ROWS[-86]
    for tag, side in (("R", 1), ("L", -1)):
        hip = (-86.0, side * (n - 2.4), bot + 2.6)
        end_at = (-50.0, side * (n + 13.0), bot - 24.0)
        oar = m.part("Oar" + tag, hip, "Head")
        oar.beam(hip, end_at, 2.8, 1.8, "fin", flat="z")
        _, along, wide, thin = vl.axes(hip, end_at, "z")
        vl.slab(oar, end_at, along, wide, thin, PADDLE, 2.4, "veil")
