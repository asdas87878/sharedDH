"""Hallucigenia (trial): the second fish of Inside the Beast. The spined worm of the first seas, grown huge: a ringed
tube of a body in acid green, seven pairs of long bone spines that lean out from dark pads on its back, seven pairs of
thin dark legs with two claws each that paddle in a wave, a lit porthole on the flank under every spine, a neck that
climbs to a small round head with ring eyes, feelers under the neck, a tail that droops. Our own design from the name
on the user's card. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Hallucigenia (trial)", "INSIDE THE BEAST", "EPIC"
U = 0.5
PALETTE = {"hide": "#6FB243", "under": "#3F7A2E", "plum": "#2E1838", "bone": "#F6EBCB", "maw": "#1D0A14", "glow": "#E8FF4A"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 5.6, 80.0
HEAD = (-65, 12)

X0, X1 = -72, 66  # the head's tip, the tail's tip
NECK_X, TAIL_X = -30, 40  # the trunk runs between these
N_KEYS = ((X0, 3), (-68, 5), (-64, 6), (-58, 6), (-53, 4), (-36, 4), (NECK_X, 6), (-10, 7), (16, 7), (TAIL_X, 6), (56, 4), (X1, 2))
WAVE = ((X0, 11), (-58, 11), (NECK_X, 1), (0, 2), (TAIL_X, 0), (X1, -7))  # the middle line's height
STATIONS = (-24, -14, -4, 6, 16, 26, 36)  # a pair of spines, a pair of legs and a porthole at each
SEAT_X = 1


def wave(x):
    """the middle line's height at x: it eases from each height of WAVE to the next, so the curve is even"""
    for (xa, za), (xb, zb) in zip(WAVE, WAVE[1:]):
        if x <= xb:
            t = min(max((x - xa) / (xb - xa), 0.0), 1.0)
            return za + (zb - za) * (1 - math.cos(math.pi * t)) / 2
    return WAVE[-1][1]


def row(x):
    """slice x: (cubes out, bottom, top), round. A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, z = round(vl.between(N_KEYS, at, 1)), round(wave(at))
    return (n, z - n, z + n + 1)


ROWS = {x: row(x) for x in range(X0, X1)}


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """a round section: the corners of a slice n cubes out, a step to every row"""
    out = []
    for i in range(n):
        inset = round(n - math.sqrt(n * n - (n - i - 0.5) ** 2))
        if inset >= 1:
            out.append((inset, 1))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def pose(parts, phase):
    """it paddles: the legs swing in a wave that runs from the back to the front, the neck nods, the tail sways"""
    sin = math.sin
    parts["Neck"].rotation_euler.y = math.radians(3.0) * sin(phase)
    parts["Tail"].rotation_euler.y = math.radians(6.0) * sin(phase - 1.6)
    for i in range(len(STATIONS)):
        for tag, side in (("R", 1), ("L", -1)):
            leg = parts[f"Leg{tag}{i + 1}"]
            leg.rotation_euler.y = math.radians(16) * sin(phase + 0.9 * i + (0.0 if side > 0 else 0.6))
            leg.rotation_euler.x = side * math.radians(4) * sin(phase + 0.9 * i + 1.2)


def build(m):
    # the body: the trunk is the root; the neck with the head, and the tail, hang on it and reach a slice into it
    trunk = m.part("Trunk", (0, 0, mid(0)), None)
    neck = m.part("Neck", (NECK_X, 0, mid(NECK_X)), "Trunk")
    tail = m.part("Tail", (TAIL_X, 0, mid(TAIL_X)), "Trunk")
    whole = [trunk, neck, tail]
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        seg = neck if x < NECK_X else tail if x >= TAIL_X else trunk
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
    for seg, x in ((neck, NECK_X), (tail, TAIL_X - 1)):  # the sleeves
        n, bot, top = ROWS[x]
        clear = len(CUTS[x]) + 1
        seg.sym(x, x + 1, n - 2, bot + clear, top - clear, "hide-")
    vl.belly(whole, ROWS, tuple((x, mid(min(x, X1 - 1)) - 2) for x in range(X0, X1 + 1, 2)), "hide", "under")
    for part in whole:  # the rings of a worm's body: every third pair of slices darker
        for (i, j, k), was in list(part.cells.items()):
            if ((i - X0) // 2) % 3 == 0 and was in ("hide", "hide+", "under"):
                part.cells[(i, j, k)] = "hide-" if was.startswith("hide") else "under-"

    # the spines: long bone points that lean out and a little back, each on a dark pad; a lit porthole under each
    for x in STATIONS:
        xc, yc, half = x + 0.5, 3.0, 1.4
        top = min(ROWS[a][2] for a in (x - 1, x, x + 1))
        k = next(k for k in range(top - 1, top - 6, -1)
                 if all((a, j, k) in trunk.cells for a in (x - 1, x, x + 1) for j in (2, 3, 4)))
        z = k + 0.5
        base = [(xc - half, yc - half, z), (xc + half, yc - half, z), (xc + half, yc + half, z), (xc - half, yc + half, z)]
        trunk.spike(base, (xc + 3.5, yc + 10.0, z + 23.0), "bone", mirror=True)
        for (i, j, kk) in list(trunk.cells):
            if abs(i - x) <= 2 and 1 <= abs(j) <= 5 and kk >= k - 1 and max(abs(i - x), abs(abs(j) - 3)) <= 2:
                trunk.cells[(i, j, kk)] = "plum"
        vl.stamp(whole, {(x + a, mid(x) + b) for a in (-1, 0, 1) for b in (-2, -1, 0)}, "glow")

    # the legs: thin, dark, two claws each; a part to a leg so that they paddle
    for i, x in enumerate(STATIONS):
        n, bot, top = ROWS[x + 2]
        for tag, side in (("R", 1), ("L", -1)):
            hip = (x + 2.5, side * (n - 2.6), bot + 2.6)
            foot = (x + 5.0, side * (n + 6.0), bot - 19.0)
            leg = m.part(f"Leg{tag}{i + 1}", hip, "Trunk")
            knee = tuple(a + (b - a) * 0.5 for a, b in zip(hip, foot))
            leg.beam(hip, tuple(a + (b - a) * 0.56 for a, b in zip(hip, foot)), 3.4, 3.4, "plum", flat="y")  # the thigh
            leg.beam(knee, foot, 2.2, 2.2, "plum", flat="y")  # the shin starts inside it
            _, along, wide, thin = vl.axes(hip, foot, "y")
            for s in (1, -1):
                c = vl.add(vl.sub(foot, vl.mul(along, 0.6)), vl.mul(wide, s * 0.52))
                base = [vl.add(vl.add(c, vl.mul(wide, a * 0.5)), vl.mul(thin, b * 0.5)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                apex = vl.add(vl.add(foot, vl.mul(along, 5.0)), vl.mul(wide, s * 1.8))
                leg.spike(base, (apex[0] - 1.6, apex[1], apex[2]), "bone")

    # the feelers under the neck
    for x in (-52, -45):
        n, bot, top = ROWS[x]
        neck.beam((x + 0.5, 1.6, bot + 1.6), (x - 9.0, 5.4, bot - 12.0), 1.6, 1.6, "plum", flat="y", mirror=True)

    # the head: ring eyes in dark sockets, a small round mouth with teeth at the tip
    ex, ez = -63, mid(-63) + 1
    socket = {(ex + a, ez + b) for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 5}
    ring = {(ex + a, ez + b) for a in (-1, 1) for b in (-1, 0, 1)}  # two bars of light round a slit
    vl.stamp(whole, socket, "maw")
    vl.stamp(whole, ring, "glow")
    mz = mid(X0)
    for j in range(-2, 3):
        for k in range(mz - 3, mz + 2):
            if (X0, j, k) in neck.cells:
                corner = abs(j) == 2 and k in (mz - 3, mz + 1)
                neck.cells[(X0, j, k)] = "hide" if corner else "bone" if (abs(j) == 2 or k in (mz - 3, mz + 1)) and (j + k) % 2 == 0 else "maw"
