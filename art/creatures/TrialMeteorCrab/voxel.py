"""Meteor Crab (trial): the second fish of Starfall Trench. A crab whose shell is a fallen meteor: a broad boulder of
rusty iron, pitted with craters and split by cracks that still shine with starlight (flush, and not the same on both
sides), a dark underside, two lit eyes on stalks, eight dark legs with boulder knuckles and pale crystal points, and
two heavy claws with a crack of light along each. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Meteor Crab (trial)", "STARFALL TRENCH", "EPIC"
U = 0.5
PALETTE = {"shell": "#8A4B32", "under": "#3A2630", "pit": "#55291F", "limb": "#463041", "tip": "#F1E9FF", "crystal": "#B79CFF", "maw": "#160C18",
           "glow": "#EAF2FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["shell", "shell+"]}]
FRAME, ORTHO = 6.4, 84.0
HEAD = (-30, 2)

X0, X1 = -28, 30
N_KEYS = ((X0, 14), (-26, 22), (-22, 28), (-14, 33), (-4, 34), (8, 32), (18, 25), (26, 15), (X1, 8))  # cubes out
TOP_KEYS = ((X0, 6), (-24, 13), (-18, 19), (-10, 23), (0, 24), (8, 22), (14, 23), (22, 17), (27, 10), (X1, 5))  # the dome's height
BOT_KEYS = ((X0, 5), (-18, 9), (0, 10), (18, 9), (X1, 4))  # how deep the underside hangs
LEGS = ((-12, -28), (-2, -6), (8, 16), (17, 40))  # a pair of legs: where it leaves the shell, how far it points back (degrees)
# the cracks, drawn on the back as (x, across); and the craters: (x, across, radius)
CRACKS = (((-24, -6), (-18, -2), (-12, -8), (-5, -4), (2, -10), (9, -5), (16, -9), (24, -4)),
          ((-12, -8), (-14, -18), (-8, -26), (-10, -34)),
          ((-5, -4), (-9, 6), (-4, 14), (-8, 24), (-3, 33)),
          ((9, -5), (13, 6), (20, 12), (22, 20)),
          ((2, -10), (4, -18), (0, -27)))
CRATERS = ((6, 23, 6.5), (17, -19, 4.0), (-17, 19, 4.0), (-20, -15, 3.0))
CRYSTALS = ((16.5, -9.0, 5.4, 16.0, (2.0, -2.0)), (21.5, -5.0, 3.6, 9.0, (4.0, 2.0)), (13.5, -14.0, 3.6, 10.0, (-2.0, -5.0)))  # x, across, base, length, lean
SEAT_X = 0


def row(x):
    """slice x: (cubes out, the underside's depth, the dome's height). A slice to every three cubes"""
    at = X0 + ((x - X0) // 3) * 3 + 1.5
    return (round(vl.between(N_KEYS, at, 1)), round(vl.between(BOT_KEYS, at, 1)), round(vl.between(TOP_KEYS, at, 1)))


SHAPE = {x: row(x) for x in range(X0, X1)}
ROWS = {x: (n, -hb, ht) for x, (n, hb, ht) in SHAPE.items()}  # (cubes out, bottom, top), as the helpers read a body


def dome(n, h, power):
    """the corners of half a boulder n cubes out and h tall: steps from its far edge in, two rows a step when it is tall"""
    q, out = (1 if h < 6 else 2 if h < 16 else 3), []
    for i in range(0, h, q):
        rows = min(q, h - i)
        inset = round(n - n * max(1 - ((h - i - rows / 2) / h) ** power, 0.0) ** (1 / power))
        if inset >= 1:
            out.append((inset, rows))
    return out


SEAT = (SEAT_X, ROWS[SEAT_X][2], 12.0)


def pose(parts, phase):
    """it paddles: the legs sweep and lift in a wave down each side, the two sides out of step; the claws nod in turn"""
    sin = math.sin
    for i in range(len(LEGS)):
        for tag, side in (("R", 1), ("L", -1)):
            a = phase + 1.1 * i + (0.0 if side > 0 else math.pi)
            leg = parts[f"Leg{tag}{i + 1}"]
            leg.rotation_euler.z = side * math.radians(9) * sin(a)
            leg.rotation_euler.x = side * math.radians(6) * sin(a + 1.3)
    for tag, side in (("R", 1), ("L", -1)):
        parts["Claw" + tag].rotation_euler.y = math.radians(5) * sin(phase + (0.0 if side > 0 else 1.6))


def build(m):
    # the shell: a boulder, a slice to every two cubes, its top a dome and its underside a shallow bowl
    body = m.part("Body", (0, 0, 0), None)
    for x in sorted(SHAPE):
        n, hb, ht = SHAPE[x]
        body.hull(x, x + 1, n, -hb, ht, "shell", dome(n, ht, 2.4), dome(n, hb, 2.0))
    vl.belly([body], ROWS, tuple((x, -1) for x in range(X0, X1 + 1, 2)), "shell", "under", top=None)

    # the craters and the cracks, painted on the cubes that show from above; the two sides are not alike
    tops = {}
    for (i, j, k) in body.cells:
        tops[(i, j)] = max(tops.get((i, j), -99), k)

    for c, was in list(body.cells.items()):  # the first step above the underside is a tone darker
        if was == "shell" and c[2] < 3:
            body.cells[c] = "shell-"

    def paint(cells, colour, down=False):
        """colour the top cube of these columns; down: and the cubes under it that show on the face of a step"""
        for (i, j) in cells:
            if (i, j) not in tops:
                continue
            k = tops[(i, j)]
            body.cells[(i, j, k)] = colour
            while down and k > 0:
                k -= 1
                open_side = [c for c in ((i, j + (1 if j > 0 else -1), k), (i - 1, j, k), (i + 1, j, k)) if c not in body.cells]
                if not open_side or (j == 0 and len(open_side) < 1):
                    break
                body.cells[(i, j, k)] = colour

    for cx, cy, r in CRATERS:
        near = [(a, b, math.hypot(a, b)) for a in range(-9, 10) for b in range(-9, 10)]
        paint({(cx + a, cy + b) for a, b, d in near if d < r}, "pit")
        paint({(cx + a, cy + b) for a, b, d in near if r <= d < r + 1.3 and a + b > -1}, "shell+")  # the rim, lit from one side
    for k, points in enumerate(CRACKS):
        paint(vl.stroke(points, thick=(-14, 10) if k == 0 else None), "glow", down=True)

    # the face: a dark mouth with two pale plates, and a lit eye on a stalk at each side of it
    front = [c for c in body.cells if c[0] == X0 and (X0 - 1, c[1], c[2]) not in body.cells]
    for (i, j, k) in front:
        if abs(j) <= 6 and -3 <= k <= 0:
            body.cells[(i, j, k)] = "limb" if abs(j) in (1, 2, 3) and k >= -2 else "maw"
    top = ROWS[X0][2]
    body.pair(X0, X0 + 2, 9, 12, 0, top + 3, "limb")
    body.pair(X0 - 1, X0 + 3, 8, 13, top + 3, top + 8, "glow")
    body.pair(X0 - 1, X0, 9, 12, top + 4, top + 7, "maw")

    def limb(part, hip, knee, foot, t1, t2, lump, reach):
        """a leg in two stretches: a thigh to a boulder knuckle, a thinner shin out of it, a pale point on its end"""
        part.beam(hip, knee, t1, t1, "limb", flat="z")
        _, along, _, _ = vl.axes(hip, knee, "z")
        part.beam(vl.sub(knee, vl.mul(along, lump / 2)), vl.add(knee, vl.mul(along, lump / 2)), lump, lump, "shell", flat="z")
        part.beam(knee, foot, t2, t2, "limb", flat="z")
        _, down, wide, thin = vl.axes(knee, foot, "z")
        vl.point(part, vl.sub(foot, vl.mul(down, 0.35)), down, wide, thin, t2 / 2 - 0.3, t2 / 2 - 0.3,
                 vl.add(foot, vl.mul(down, reach)), "tip")

    # the legs: four a side, a part to each so that they paddle
    for i, (x, angle) in enumerate(LEGS):
        n = min(ROWS[a][0] for a in range(x - 3, x + 4))
        for tag, side in (("R", 1), ("L", -1)):
            d = (math.sin(math.radians(angle)), side * math.cos(math.radians(angle)))
            hip = (float(x), side * (n - 7.0), -1.0)
            knee = (hip[0] + 22 * d[0], hip[1] + 22 * d[1], 10.0)
            foot = (knee[0] + 13 * d[0], knee[1] + 13 * d[1], -19.0)
            limb(m.part(f"Leg{tag}{i + 1}", hip, "Body"), hip, knee, foot, 5.4, 4.0, 8.2, 10.0)

    # crystals of the trench grown out of the shell, on one side only
    for x, y, size, length, lean in CRYSTALS:
        h = size / 2
        z = min(tops[(i, j)] for i in range(math.floor(x - h), math.floor(x + h) + 1) for j in range(round(y - h), round(y + h) + 1)) + 0.65
        body.tooth(x, y, z, size, -length, "crystal", mirror=False, lean=lean)

    # the claws: an arm out to a heavy fist of cubes that narrows to two pale fingers, the hinge between them lit
    n = min(ROWS[a][0] for a in range(-21, -14))
    xa, long = -33, 28
    for tag, side in (("R", 1), ("L", -1)):
        hip = (-18.0, side * (n - 7.0), -1.0)
        claw = m.part("Claw" + tag, hip, "Body")
        claw.beam(hip, (-38.0, side * 32.0, 1.5), 5.6, 5.6, "limb", flat="z")
        for i in range(xa - long, xa):
            t = (xa - 1 - ((xa - 1 - i) // 2) * 2 + 0.0 - i * 0.0)  # a slice to every two cubes
            t = (xa - t) / long
            cy = 33.0 - 6.0 * t
            blobs = []  # (middle height, half height, half width, colour)
            if t <= 0.55:
                rz = 4.0 + 5.5 * math.sin(math.pi * (0.15 + 0.75 * t / 0.55))
                blobs.append((1.0, rz, 0.72 * rz, None))
            if t > 0.5:
                f = (t - 0.5) / 0.5
                blobs.append((5.5 - 3.5 * f * f, 3.6 * (1 - f) + 0.9, 4.2 * (1 - f) + 0.9, "tip" if f > 0.22 else "shell"))
                if f <= 0.8:
                    g = f / 0.8
                    blobs.append((-3.5 + 2.0 * g, 3.0 * (1 - g) + 0.9, 3.6 * (1 - g) + 0.9, "tip" if f > 0.22 else "under"))
            for cz, rz, ry, colour in blobs:
                for j in range(round(cy - ry) - 1, round(cy + ry) + 2):
                    for k in range(math.floor(cz - rz) - 1, math.floor(cz + rz) + 2):
                        if ((j - cy) / ry) ** 2 + ((k + 0.5 - cz) / rz) ** 2 <= 1.0:
                            tone = colour or ("glow" if t > 0.44 and abs(k + 0.5 - 1.0) < 2.4 else "shell" if k >= -1 else "under")
                            claw.cells.setdefault((i, side * j, k), tone)
