"""Mainspring Nautilus (trial): the fifth fish of Clockwork Deep, one of the seven more. A nautilus whose shell is a
coiled mainspring: a tall disc of spring steel with flat flanks, the gap between the coils a spiral of furnace light,
a brass hub at its heart with a wind-up key through it (a shaft and two rings a side) that turns as it swims, a brass
seam round the keel. The animal looks out of the shell low at the front: a copper head under a brass hood, a porthole
eye, seven copper arms that wave. Our own design from the name. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Mainspring Nautilus (trial)", "CLOCKWORK DEEP", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#CDD5E0", "under": "#77839A", "brass": "#E2B24C", "flesh": "#C7683A", "maw": "#1C1210", "glow": "#FF6A14"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide"]}]
FRAME, ORTHO = 5.8, 84.0
HEAD = (-40, -10)

CX, CZ, R, W = 10, 6, 38, 10  # the shell: its middle, how far it reaches, cubes out
XA, XB = CX - R, CX + R
PITCH, TURN0 = 10, math.radians(92)  # the spring: cubes from coil to coil, where the gap starts
HX0, HX1 = -48, -22  # the head
KEY = 10  # how far the key's rings stand off the flank
ARMS = (  # name, y and z at the root, cubes long, how far the tip goes out and up, a pair
    ("ArmsTop", 3.2, -7.0, 22, 3.5, 5.0, True), ("ArmsMid", 4.6, -12.0, 27, 7.0, -1.0, True),
    ("ArmsLow", 3.2, -17.0, 22, 2.5, -6.0, True), ("ArmMiddle", 0.0, -11.6, 18, 0.0, -2.0, False))
SEAT = (CX, CZ + R, W - 4.5)


def half(x):
    """half the shell's height at x"""
    return math.sqrt(max(0.0, R * R - (x - CX) ** 2))


def slices():
    """the shell's slices: four cubes long over the middle, shorter toward both ends so the round holds"""
    out, x = [], XA
    while x < XB:
        for length in (4, 3, 2, 1):
            if x + length <= XB and (length == 1 or abs(half(x + length) - half(x)) <= 3.2):
                break
        out.append((x, x + length))
        x += length
    return out


def cuts(n):
    """the round of a slice's corners"""
    return [(inset, rows) for inset, rows in ((round(n * 0.5), 1), (round(n * 0.3), 2), (round(n * 0.1), 2)) if inset >= 1]


def head_row(x):
    """the head at x: (cubes out, bottom, top); a slice to every two cubes"""
    t = (HX0 + ((x - HX0) // 2) * 2 + 1 - HX0) / (HX1 - HX0)
    return (5 + round(3 * min(1.0, t * 3)), round(-20 - 4 * min(1.0, t * 2)), round(-4 + 9 * t))


def gap(x, k):
    """is this place on the flank in the gap between two coils? Drawn in pixels of two cubes"""
    a, b = (x - CX) // 2 * 2 + 1, (k - CZ) // 2 * 2 + 1
    r = math.hypot(a, b)
    return 6 <= r <= R - 5 and ((r - 6) / PITCH + (math.atan2(b, a) - TURN0) / (2 * math.pi)) % 1 < 0.28


def build(m):
    shell = m.part("Shell", (CX, 0, CZ), None)
    # the shell: a disc on edge, flat flanks, round at the keel
    for x0, x1 in slices():
        h = half((x0 + x1) / 2)
        n = min(W, max(3, round(W * min(1.0, (h / R) ** 0.5 * 1.25))))
        shell.hull(x0, x1, n, round(CZ - h), round(CZ + h), "hide", cuts(n), cuts(n))
    for (i, j, k) in list(shell.cells):
        far = math.hypot(i + 0.5 - CX, k + 0.5 - CZ)
        if abs(j) <= 2 and far > R - 4:
            shell.cells[(i, j, k)] = "brass"  # the seam round the keel
        elif k < CZ - 18:
            shell.cells[(i, j, k)] = "under"
    own = dict(shell.cells)

    # the head: a copper lump that looks out low at the front, a brass hood over it
    for x in range(HX0, HX1):
        n, bot, top = head_row(x)
        shell.hull(x, x + 1, n, bot, top, "flesh", [(2, 1), (1, 1)], [(2, 1), (1, 1)])
    for (i, j, k), was in list(shell.cells.items()):
        if (i, j, k) in own:
            shell.cells[(i, j, k)] = own[(i, j, k)]
        elif was == "flesh":
            n, bot, top = head_row(i)
            shell.cells[(i, j, k)] = "brass" if k >= top - 3 else "flesh-" if k < bot + 3 else "flesh"

    # the spring: the gap between the coils is a spiral of light; a brass hub at its heart
    near = [(a, b, math.hypot(a, b)) for a in range(-7, 8) for b in range(-7, 8)]
    vl.stamp([shell], {(x, k) for x in range(XA, XB) for k in range(CZ - R, CZ + R) if gap(x, k)}, "glow")
    vl.stamp([shell], {(CX + a, CZ + b) for a, b, r in near if r <= 5.6}, "brass")
    vl.stamp([shell], {(CX + a, CZ + b) for a, b, r in near if 3.0 <= r <= 4.0}, "maw")

    # the eye: a porthole in a brass rim
    ex, ez = -36, -10
    vl.stamp([shell], {(ex + a, ez + b) for a, b, r in near if r < 3.7}, "brass")
    vl.stamp([shell], {(ex + a, ez + b) for a, b, r in near if r < 2.7}, "maw")
    vl.stamp([shell], {(ex + a, ez + b) for a, b, r in near if r < 1.3}, "glow")

    # the key: a shaft through the hub and two rings a side, three cubes thick; a part of its own, it turns
    key = m.part("Key", (CX, 0, CZ), "Shell")
    for side in (1, -1):
        for j in range(W - 1, W + KEY + 1):
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    key.cells[(CX + a, side * j, CZ + b)] = "brass" if j > W else "brass-"
        for j in range(W + KEY - 6, W + KEY + 7):
            for b in range(-13, 14):
                if any(2.6 <= math.hypot(j - W - KEY, b - c) <= 5.7 for c in (-6.5, 6.5)):
                    for a in (-1, 0, 1):
                        key.cells[(CX + a, side * j, CZ + b)] = "brass" if a else "brass-"

    # the arms: two tapered stretches each, a part to a pair, rooted inside the head
    bx = HX0 + 4.5
    for name, y, z, length, out, up, pair in ARMS:
        arm = m.part(name, (bx, 0, z), "Shell")
        xm, xt = bx - length * 0.5, bx - length
        ym, zm, size = y + out * 0.4, z + up * 0.3, 3.0 if pair else 2.6

        def at(yc, zc, s):
            return (yc - s / 2, yc + s / 2, zc - s / 2, zc + s / 2)

        arm.block(xm, at(ym, zm, 2.2), bx, at(y, z, size), "flesh", mirror=pair)
        arm.block(xt, at(y + out, z + up, 0.7), xm + 0.4, at(ym, zm, 1.6), "flesh-", mirror=pair)


def pose(parts, phase):
    """the shell rides still; the key winds one whole turn a cycle and the arms wave, each a little after the last"""
    parts["Key"].rotation_euler.y = phase
    for n, (name, *_) in enumerate(ARMS):
        parts[name].rotation_euler.y = math.radians(9) * math.sin(phase - 0.9 * n)
