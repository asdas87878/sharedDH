"""Constellation Plesiosaur (trial): a sixth fish for Starfall Trench. A long-necked plesiosaur of night blue that
carries a constellation: stars of the area's starlight on its neck, flank and tail, joined star to star by thin lines
of a bluer light, all flush on the cubes; its eye is the first star. A second line of stars runs down its back. Four
navy paddles, each with a lit rib that ends in a star, and a small diamond of a tail fin with a star at its heart.
The neck rises in an even curve to a level head; neck, tail and paddles each move in parts. Our own design from the name.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Constellation Plesiosaur (trial)", "STARFALL TRENCH", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#22338F", "under": "#0F1746", "fin": "#1D2466", "maw": "#0B1030", "tooth": "#CFE0FF",
           "line": "#8FB2FF", "glow": "#EAF2FF"}
GLOW = {"glow": 1.2, "line": 0.9}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 8.8, 134.0
HEAD = (-96, 26)

X0, X1, SL = -108, 90, 3
# the body: (x, cubes out, bottom, top)
KEYS = ((X0, 2, 23, 26), (-102, 4, 22, 28), (-94, 6, 21, 30), (-88, 7, 20, 31), (-84, 7, 19, 30),
        (-78, 6, 17, 29), (-66, 6, 12, 24), (-54, 7, 6, 19), (-42, 9, 0, 16), (-34, 11, -6, 15),
        (-26, 15, -11, 16), (-14, 19, -15, 18), (2, 21, -16, 19), (20, 19, -14, 17), (34, 14, -10, 14),
        (48, 8, -6, 10), (64, 5, -3, 7), (78, 3, -1, 5), (X1, 1, 1, 4))
P = 2.4  # how square the oval of a slice is (2: an ellipse)


ZONES = ((X0, 3), (-30, 6), (36, 3))  # (from x, cubes to a slice): the barrel changes slowly, so its slices are long


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every three cubes, every six along the barrel"""
    x0, sl = [z for z in ZONES if z[0] <= x][-1]
    at = x0 + ((x - x0) // sl) * sl + sl / 2
    n, bot, top = (vl.between(KEYS, at, k) for k in (1, 2, 3))
    return (round(n + 0.49), round(bot), round(top))  # the width steps half way between the height's steps


ROWS = {x: row(x) for x in range(X0, X1)}


def mid(x):
    """the middle row of slice x"""
    x = min(max(x, X0), X1 - 1)
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def step(n):
    """how many rows a corner step of a slice n out is tall"""
    return 1 if n < 5 else 2 if n < 13 else 3


def cut(n, tall):
    """the corner steps of a slice n out and `tall` high, from its outer row in: an oval. A step to every row, every
    two or three rows on the big slices"""
    half, out = tall // 2, []
    q = step(n)
    for i in range(0, half, q):
        rows = min(q, half - i)
        f = (half - i - rows / 2) / half
        inset = min(round(n * (1 - (1 - f ** P) ** (1 / P))), n)
        if inset >= 1:
            out.append((inset, rows))
    return out


CUTS = {x: cut(ROWS[x][0], ROWS[x][2] - ROWS[x][1]) for x in ROWS}
PIECES = (("Head", X0), ("N3", -84), ("N2", -66), ("N1", -48), ("Body", -30), ("T1", 39), ("T2", 63))
# made in this order, so that a part's parent is there before it: (name, the joint it turns about, its parent)
JOINTS = (("Body", 0, None), ("N1", -30, "Body"), ("N2", -48, "N1"), ("N3", -66, "N2"), ("Head", -84, "N3"),
          ("T1", 39, "Body"), ("T2", 63, "T1"))
# the constellation on each flank: (x, rows over the middle row, the star's size)
STARS = ((-78, 0, 2), (-66, 1, 2), (-54, 0, 3), (-30, 3, 4), (-14, 9, 2), (4, 11, 3), (20, 7, 2),
         (8, -4, 2), (-12, -3, 2), (36, 3, 2), (50, 1, 3), (80, 0, 2))
LINKS = ((0, 1, 2, 3, 4, 5, 6, 9, 10, 11), (3, 8, 7, 6))  # which stars the lines join, in order
EYE = (-92, 2)
SPINE = ((-24, 3), (-2, 4), (20, 3))  # the stars down the back: (x, size)
PADDLE = ((0, -5), (9, -6), (24, 0), (36, 12), (33, 17), (20, 14), (8, 9), (0, 5))  # a paddle: (out, back) from its root
RIB = ((3, 0), (30, 12))  # its rib of light, which ends in a star
FLIPPERS = (("FlipF", -18, 1.3), ("FlipB", 24, 1.0))  # (name, the root's x, the paddle's size)
FLUKE = (86, 7, 6)  # the tail fin: its root x, half its length, how far it reaches up and down
SEAT_X = -3
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def sparkle(r, p=0.7):
    """a four-point star: the cubes (along, up) from its middle, its sides drawn in"""
    return {(a, b) for a in range(-r, r + 1) for b in range(-r, r + 1) if (abs(a) / r) ** p + (abs(b) / r) ** p <= 1.0}


def pose(parts, phase):
    """it rows itself along: the neck sways a little, joint after joint, the head held against it; the tail sways
    behind; the paddles beat, the back pair late"""
    sin = math.sin
    for i, name in enumerate(("N1", "N2", "N3")):
        parts[name].rotation_euler.z = math.radians(3) * sin(phase - 0.5 * i)
    parts["Head"].rotation_euler.z = -math.radians(5) * sin(phase - 1.0)
    parts["T1"].rotation_euler.z = math.radians(5) * sin(phase - 0.6)
    parts["T2"].rotation_euler.z = math.radians(8) * sin(phase - 1.4)
    for tag, side in (("R", 1), ("L", -1)):
        parts["FlipF" + tag].rotation_euler.x = side * math.radians(16) * sin(phase)
        parts["FlipB" + tag].rotation_euler.x = side * math.radians(13) * sin(phase - 1.6)


def build(m):
    # the body: an oval slice to every three cubes, in seven parts from the head to the tail
    parts = {name: m.part(name, (x, 0, mid(x)), parent) for name, x, parent in JOINTS}
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        part_at(x).hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
    whole = list(parts.values())
    # a darker underside: its edge sits on a corner step of each slice, where a face ends anyway (it then costs little)
    for part in whole:
        for (i, j, k) in part.cells:
            n, bot, top = ROWS[i]
            q = step(n)
            if k < bot + q * round((mid(i) - max(2, (top - bot) // 5) - bot) / q):
                part.cells[(i, j, k)] = "under"

    # each part reaches a cube into the one in front: a plain box that lies inside both sections (an oval sleeve cost
    # 85 triangles a joint that nothing sees)
    for b, name in starts[1:]:
        ahead = {(j, k) for (i, j, k) in part_at(b - 1).cells if i == b - 1}
        both = ahead & {(j, k) for (i, j, k) in parts[name].cells if i == b}
        w, z0, z1 = min(ROWS[b - 1][0], ROWS[b][0]) - 1, max(ROWS[b - 1][1], ROWS[b][1]) + 1, min(ROWS[b - 1][2], ROWS[b][2]) - 1
        while not all((j, k) in both for j in (-w - 1, w + 1) for k in (z0 - 1, z1)):
            w, z0, z1 = w - 1, z0 + 1, z1 - 1
        parts[name].sym(b - 1, b, w, z0, z1, "hide-")

    # the constellation on the flanks: lines first, then the stars over them
    at = [(x, mid(x) + dz) for x, dz, _ in STARS] + [(EYE[0], mid(EYE[0]) + EYE[1])]
    lines = set()
    for chain in LINKS + ((len(STARS), 0),):  # and the eye to the first star
        for a, b in zip(chain, chain[1:]):
            (ax, az), (bx, bz) = at[a], at[b]
            count = max(abs(bx - ax), abs(bz - az))
            lines |= {(round(ax + (bx - ax) * s / count), round(az + (bz - az) * s / count)) for s in range(count + 1)}
    vl.stamp(whole, lines, "line")
    for (x, z), (_, _, size) in zip(at, STARS):
        vl.stamp(whole, {(x + a, z + b) for a, b in sparkle(size)}, "glow")

    # the stars down the back, joined along the spine
    for x in range(SPINE[0][0], SPINE[-1][0] + 1):
        top = ROWS[x][2] - 1
        for k in range(min(top, ROWS[x - 1][2], ROWS[x + 1][2]), top + 1):
            part_at(x).cells[(x, 0, k)] = "line"
    for x, size in SPINE:
        vl.stamp(whole, {(x + a, abs(b)) for a, b in sparkle(size)}, "glow", top=True)

    # the face: the eye is a star in a dark socket; a long dark mouth with pale teeth under it
    ex, ez = EYE[0], mid(EYE[0]) + EYE[1]
    vl.stamp(whole, {(ex + a, ez + b) for a in range(-4, 5) for b in range(-4, 5) if math.hypot(a, b) < 3.6}, "maw")
    vl.stamp(whole, {(ex + a, ez + b) for a, b in sparkle(2)}, "glow")
    for x in range(X0, -88):
        z = mid(x) - 2 + (x - X0) // 7
        vl.stamp(whole, {(x, z)}, "maw")
        if x % 2 == 0 and x > X0 + 1:
            vl.stamp(whole, {(x, z - 1)}, "tooth")

    # the tail fin: a small diamond plate on the middle line, its root inside the tail, a star at its heart
    fx, rx, rz = FLUKE
    o = (float(fx), 0.0, mid(X1 - 1) + 0.5)
    vl.slab(parts["T2"], o, (1.0, 0.0, 0.0), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0),
            ((0, -1.2), (rx, -rz), (2 * rx, 0), (rx, rz), (0, 1.2)), 0.8, "fin")
    for face in (0.4, -0.4):
        vl.box(parts["T2"], vl.add(o, (rx - 1.4, 0, 0)), vl.add(o, (rx + 1.4, 0, 0)), (0.0, 0.0, 1.0), (0.0, 1.0, 0.0),
               -1.4, 1.4, face - 0.15, face + 0.15, "glow")

    # the paddles: four, each its own part, a rib of light along it that ends in a star
    for name, x, size in FLIPPERS:
        shape = tuple((a * size, b * size) for a, b in PADDLE)
        r0, r1 = ((a * size, b * size) for a, b in RIB)
        for tag, side in (("R", 1), ("L", -1)):
            n = ROWS[x][0]
            o = (float(x), side * (n - 7.0), mid(x) - 7.0)
            flip = m.part(name + tag, o, "Body")
            across = vl.unit((0.0, side * 1.0, -0.45))
            back = (1.0, 0.0, 0.0)
            thin = vl.unit(vl.cross(across, back))
            vl.slab(flip, o, across, back, thin, shape, 2.0, "fin")
            p0, p1 = (vl.add(vl.add(o, vl.mul(across, a)), vl.mul(back, b)) for a, b in (r0, r1))
            along = vl.unit(vl.sub(p1, p0))
            rib = vl.unit(vl.cross(thin, along))
            for sign in (1, -1):
                face = sign * 1.0
                vl.box(flip, p0, p1, rib, thin, -0.5, 0.5, face - 0.15, face + 0.15, "line")
                vl.box(flip, vl.sub(p1, vl.mul(along, 1.4)), vl.add(p1, vl.mul(along, 1.4)), rib, thin, -1.4, 1.4,
                       face - 0.32, face + 0.32, "glow")
