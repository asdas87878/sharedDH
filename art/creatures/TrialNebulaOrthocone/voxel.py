"""Nebula Orthocone (trial): the third fish of Starfall Trench. A straight-shelled squid of the first seas with a
nebula for a shell: the long cone runs from peach at its mouth through rose, magenta, violet and blue to a teal point
in ragged bands like drifting gas, darker underneath, scattered with stars, a galaxy of light wound on its flank and a
point of light at its tip. A navy head sits in the shell's mouth under a peach hood, with slit eyes of light, eight
arms that sway and two long feelers that end in lit clubs. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math
import random

import voxel_lib as vl

NAME, ZONE, RARITY = "Nebula Orthocone (trial)", "STARFALL TRENCH", "LEGENDARY"
U = 0.5
PALETTE = {"skin": "#27306E", "under": "#171C47", "lip": "#FFF0D6", "peach": "#FFC38A", "rose": "#FF7FA8", "magenta": "#D54FD0",
           "violet": "#7B4FE0", "blue": "#3F63E6", "teal": "#27B5C9", "maw": "#0B1030", "glow": "#EAF2FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["peach", "rose", "magenta", "violet", "blue", "teal"]}]
FRAME, ORTHO = 7.4, 108.0
HEAD = (-56, 0)

X0, X1, LIP = -60, 96, -30  # the head's front, the shell's point, the shell's mouth
N_KEYS = ((X0, 5), (-56, 8), (-50, 10), (-44, 11), (LIP - 0.01, 11), (LIP, 16), (-20, 16), (X1, 1))  # cubes out: round all the way
BANDS = ((-17, "peach"), (8, "rose"), (32, "magenta"), (54, "violet"), (74, "blue"), (999, "teal"))  # a colour as far back as x
# the arms: (name, angle round the mouth in degrees, the lengths of its stretches, its width at the root)
# (no two alike: two arms that mirror each other up and down would share the planes of their side faces)
ARMS = (("ArmA", 68.0, (9, 4, 8, 4, 8), 3.6), ("ArmB", 27.0, (10, 4, 9, 4, 9), 3.9), ("ArmC", -20.0, (10, 4, 9, 4, 8), 3.2),
        ("ArmD", -63.0, (9, 4, 8, 4, 7), 3.0))
FEELER = ("Feeler", 6.0, (10, 4, 10, 4, 10, 4, 9), 2.6)
SEAT_X = -8


def row(x):
    """slice x: (cubes out, bottom, top), round. A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n = round(vl.between(N_KEYS, at, 1))
    return (n, -n, n + 1)


ROWS = {x: row(x) for x in range(X0, X1)}


def steps(n):
    """round corners for a slice n cubes out: a step to every row (every two rows on the big slices)"""
    if n < 1:
        return []
    q, out = (1 if n < 8 else 2 if n < 13 else 3), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round(n - math.sqrt(n * n - (n - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)
NAMES = [name + tag for name, *_ in ARMS + (FEELER,) for tag in "RL"]


def pose(parts, phase):
    """the shell is stiff: the arms sway, each a little after the one before, and the feelers trail"""
    sin = math.sin
    for k, name in enumerate(NAMES):
        wide = 6.0 if name.startswith("Feeler") else 4.0
        parts[name].rotation_euler.y = math.radians(wide) * sin(phase + 0.7 * (k // 2))
        parts[name].rotation_euler.z = (1 if name.endswith("R") else -1) * math.radians(wide * 0.7) * sin(phase + 0.7 * (k // 2) + 1.2)


def build(m):
    # the head and the shell, one stiff part: a round slice to every two cubes
    body = m.part("Shell", (0, 0, 0), None)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        body.hull(x, x + 1, n, bot, top, "skin" if x < LIP else "shell", CUTS[x], CUTS[x])
    whole = [body]
    vl.belly(whole, ROWS, tuple((x, -3) for x in range(X0, LIP + 1, 2)), "skin", "under")

    # the nebula: bands of colour whose edges drift with the height and the side, a tone darker underneath
    for (i, j, k), was in list(body.cells.items()):
        if was != "shell":
            continue
        drift = round(3.0 * math.sin(0.55 * k + 0.4 * i / 22) + 2.0 * math.sin(0.8 * abs(j) + 1.3))
        name = "lip" if i < LIP + 2 else "glow" if i >= X1 - 8 else next(c for x, c in BANDS if i + drift < x)
        body.cells[(i, j, k)] = name + ("-" if k < -2 and name not in ("glow", "lip") else "")

    # the stars: single cubes of light scattered down the flank, three small crosses, and a galaxy wound near the mouth
    rng = random.Random(11)
    stars = set()
    while len(stars) < 26:
        x = rng.randrange(-22, 84)
        k = rng.randrange(-ROWS[x][0] + 1, ROWS[x][0])
        if all(abs(x - a) + abs(k - b) > 4 for a, b in stars) and math.hypot(x + 4, k) > 15:
            stars.add((x, k))
    for cx, cz, r in ((22, 4, 2), (46, -1, 2), (66, 1, 1)):
        stars |= {(cx + a, cz + b) for a in range(-r, r + 1) for b in range(-r, r + 1) if a == 0 or b == 0}
    gx, gz = -4, 0
    galaxy = vl.spiral(gx, gz, 12, 1.4) | vl.spiral(gx, gz, 12, 1.4, start=math.pi)
    galaxy |= {(gx + a, gz + b) for a in (-1, 0, 1) for b in (-1, 0, 1)}
    vl.stamp(whole, stars | galaxy, "glow")

    # the hood: a peach tongue of shell over the head
    for x in range(-55, LIP):
        top = ROWS[x][2]
        body.sym(x, x + 1, round(3 + 7 * (x + 55) / 25), top - 2, top + (3 if x > -40 else 2 if x > -50 else 1), "peach")

    # the face: an eye of light with a slit for a pupil, in a dark socket; a dark beak in the ring of arms; a funnel under
    ex, ez = -46, 1
    near = [(a, b, math.hypot(a, b)) for a in range(-6, 7) for b in range(-6, 7)]
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 5.7}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b, r in near if r < 4.5 and not (b == 0 and abs(a) <= 3)}, "glow")
    for (i, j, k) in list(body.cells):
        if i == X0 and abs(j) <= 3 and abs(k) <= 3:
            body.cells[(i, j, k)] = "maw"
    body.beam((-44.0, 0.0, -8.0), (-55.0, 0.0, -14.5), 5.4, 4.4, "under", flat="z")

    # the arms: free pieces along an even arc, out from the mouth and in again at the tips; a part each so that they sway
    for name, angle, lengths, width in ARMS + (FEELER,):
        for tag, side in (("R", 1), ("L", -1)):
            a = math.radians(angle)
            out = (0.0, side * math.cos(a), math.sin(a))
            arc = vl.line((-51.0, 4.6) if name == "Feeler" else (-53.0, 3.3), 128.0 if name == "Feeler" else 135.0 + angle / 12, 62.0,
                           [v * 1.2 for v in lengths])
            pts = [(p[0], out[1] * p[2], out[2] * p[2]) for p in arc]
            count = len(lengths)
            widths = [1.25 * width * (1 - 0.4 * (i + i % 2) / count) for i in range(count)]  # a collar is as wide as the plate after it
            made, stretches = vl.chain(m, pts, widths, [name + tag] * count, [i % 2 == 0 for i in range(count)], "Shell", "skin",
                                       depth=0.5)
            s, part = stretches[-1], made[name + tag]
            if name == "Feeler":  # a club of light on its end
                part.beam(vl.sub(s.p1, vl.mul(s.along, 1.0)), vl.add(s.p1, vl.mul(s.along, 9.0)), 2 * s.hw + 2.4, 2 * s.ht + 1.2, "glow", flat="z")
            else:
                vl.point(part, vl.sub(s.p1, vl.mul(s.along, 0.35)), s.along, s.wide, s.thin, s.hw - 0.3, s.ht - 0.3,
                         vl.add(s.p1, vl.mul(s.along, 7.0)), "skin")
