"""Deepwhale (trial): a colossal whale of the deep, the biggest of the batch. An enormous head, a third of the animal:
the forehead climbs to a blunt peak that overhangs the snout, the upper jaw is hooked over the lower, a pale ragged
fringe runs along the mouth, the throat is grooved, the eye is very small and low. A hump behind the head, a very deep
chest and belly with round sides, a small fin far back, a narrow tail stock and broad flukes; huge long flippers with a
raised bone and pale mottled patches toward their tips. Dark blue-teal, a little paler underneath. The glow is a touch:
a few single yellow cubes on the forehead, the flank and toward the tail, and the eye.
After the user's picture (work/voxel/ref/deep-giant-whale.jpg, a painting): the outline is matched closely.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Deepwhale (trial)", "NEW LANDS", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#17465A", "under": "#2C6676", "groove": "#123A4A", "mouth": "#07161E", "fringe": "#C9D2C0",
           "patch": "#9DB6AE", "light": "#FFE45C"}
GLOW = {"light": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 8.4, 122.0

# the body: (x: cubes out, bottom, top). The forehead's peak overhangs: the first slices are only the brow, the upper jaw
# ends at -86 and the lower jaw starts under it
KEYS = ((-99, 4, 20, 27), (-97, 6, 14, 29), (-94, 9, 7, 30), (-91, 12, 1, 30), (-88, 14, -3, 29), (-85, 15, -4, 28),
        (-84, 16, -13, 28), (-74, 20, -18, 26), (-60, 23, -22, 22), (-46, 25, -26, 23), (-32, 26, -28, 28), (-20, 26, -29, 31),
        (-6, 25, -28, 29), (14, 23, -25, 24), (34, 19, -19, 18), (52, 14, -13, 13), (68, 10, -8, 9), (82, 7, -5, 6))
# a slice to every two cubes: half the steps, half the triangles, and still some ninety slices
ROWS = {x: tuple(round(vl.between(KEYS, (x // 2) * 2 + 1.0, k)) for k in (1, 2, 3)) for x in range(KEYS[0][0], KEYS[-1][0])}
HIPS_X = 40
MOUTH = ((-84, -3), (-70, -5), (-56, -8), (-49, -11), (-46, -15))  # the upper lip's line on the flank: (x, height)
FRINGE = (3, 2, 4, 2, 3, 1, 3, 2, 4, 3, 1, 2)  # how far the pale fringe hangs from the lip, slice by slice
LIGHTS_SIDE = ((-93, 22), (-89, 14), (-86, 24), (-82, 17), (-78, 9), (-74, 20), (-69, 13), (-28, 6), (-6, -4), (12, 8), (30, 1),
               (50, 3), (66, 1))
LIGHTS_TOP = ((-90, 2), (-70, 6), (8, 5))
EYE = {(-61, -1): "light", (-60, -1): "light", (-62, -1): "mouth", (-59, -1): "mouth", (-61, -2): "mouth", (-60, -2): "mouth",
       (-63, -1): "mouth", (-62, 0): "mouth", (-61, 0): "mouth", (-60, 0): "mouth", (-59, 1): "mouth", (-58, 1): "mouth"}
KNUCKLES = (-39, -32, -25, -18, -11, -4)  # the lumps along the hump's crest start here

TAIL_L, TAIL_W, TAIL_P = vl.links(8.0, (10.6, 9.4, 8.2), 0.9, 0.2)
TAIL_PTS = vl.line((76, 0.5), -6, 10, TAIL_L)
TAIL_IN = vl.names("T", TAIL_P)
TAIL = list(dict.fromkeys(TAIL_IN))
SEAT_X = -56


def round_cut(n, tall):
    """the stepped corners of a slice n cubes out and `tall` high: a quarter round in a few broad steps (two or three
    rows to a step on the big slices: a third of the triangles of a step to every row)"""
    r = max(1, min(round(0.6 * n), (tall - 1) // 2))
    q = 1 if r < 6 else 2 if r < 11 else 3
    out = []
    for i in range(0, r, q):
        rows = min(q, r - i)
        inset = round(r - math.sqrt(r * r - (r - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out


CUTS = {x: round_cut(n, top - bot) for x, (n, bot, top) in ROWS.items()}
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def pose(parts, phase):
    """a slow, heavy swim: the hips and the tail rise and fall, the flukes follow, the flippers stroke"""
    sin = math.sin
    parts["Hips"].rotation_euler.y = math.radians(1.4) * sin(phase)
    for k, name in enumerate(TAIL):
        parts[name].rotation_euler.y = math.radians(1.2 + 0.4 * k) * sin(phase - 0.5 - 0.4 * k)
    parts["Fluke"].rotation_euler.y = math.radians(5.0) * sin(phase - 2.8)
    for tag, side in (("R", 1), ("L", -1)):
        parts["Flip" + tag].rotation_euler.x = side * math.radians(7) * sin(phase - 0.8)
        parts["Flip" + tag].rotation_euler.y = math.radians(5) * sin(phase - 1.6)


def outer(part, x, k):
    """how far out the cubes reach at slice x, height k (None: nothing there)"""
    far = [j for (a, j, b) in part.cells if a == x and b == k]
    return max(far) if far else None


def flipper(part, root, e1, e2, side):
    """a huge flipper: an arm out of the chest, a long leaf of a blade the arm ends inside, a raised bone down the
    middle of both faces, pale patches toward the tip"""
    part.beam(root, e1, 12.0, 2.2, "hide", flat="y")
    o = vl.sub(e1, vl.mul(vl.axes(root, e1, "y")[1], 2.0))
    _, along, wide, thin = vl.axes(o, e2, "y")
    thick = 3.2
    vl.slab(part, o, along, wide, thin, ((0, -7), (14, -9.5), (34, -9), (50, -6), (58, 0), (50, 6), (34, 9), (14, 9.5), (0, 7)), thick, "hide")

    def at(a, b=0.0):
        return vl.add(vl.add(o, vl.mul(along, a)), vl.mul(wide, b))

    for sign in (1, -1):
        face = sign * thick / 2
        lo, hi = sorted((face - 0.6, face + 0.6))
        vl.box(part, at(3), at(26), wide, thin, -3.6, 3.6, lo, hi, "hide-")
        lo, hi = sorted((face - 0.45, face + 0.45))
        vl.box(part, at(24), at(46), wide, thin, -2.4, 2.4, lo, hi, "hide-")
        for a, b, la, lb in ((38, 6.0, 3.0, 2.0), (42, -5.8, 2.4, 2.0), (45, 5.0, 2.0, 2.4), (48, -4.0, 3.0, 2.0), (49, 1.0, 2.0, 2.0),
                             (51, 2.8, 2.0, 1.6), (52.5, -1.6, 2.4, 1.6), (54.5, 0.4, 1.4, 1.2), (30, 7.0, 2.4, 1.6), (34, -7.0, 2.0, 1.6),
                             (35, 4.6, 1.6, 1.6), (40, -3.8, 2.0, 1.4), (41.5, 3.6, 1.6, 1.4), (47.2, -1.4, 1.6, 1.6), (26, -7.4, 2.0, 1.2)):
            vl.box(part, at(a - la / 2, b), at(a + la / 2, b), wide, thin, -lb / 2, lb / 2, face - 0.15, face + 0.15, "patch")


def build(m):
    # the body: a hull slice to every x, its corners a quarter round; the hips a part of their own
    body = m.part("Body", (KEYS[0][0], 0, 0), None)
    hips = m.part("Hips", (HIPS_X, 0, 0), "Body")
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        seg = hips if x >= HIPS_X else body
        if x == HIPS_X:  # a sleeve one slice into the body, so the joint shows hide when it bends
            fn, fbot, ftop = ROWS[x - 1]
            clear = max(sum(rows for _, rows in CUTS[a]) for a in (x, x - 1)) + 1
            hips.sym(x - 1, x, min(n, fn) - 2, max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
    whole = [body, hips]
    for x0 in KNUCKLES:  # the hump's lumpy crest
        for dx, h in enumerate((1, 2, 2, 1)):
            for j in range(-2, 3):
                for dk in range(h - (1 if abs(j) == 2 else 0)):
                    body.cells[(x0 + dx, j, ROWS[x0 + dx][2] + dk)] = "hide-"
    vl.belly(whole, ROWS, ((-84, -10), (-60, -14), (-20, -17), (30, -13), (82, -3)), "hide", "under", groove="groove", pleats_to=-48)
    # the small fin far back
    for i, h in enumerate((1, 2, 3, 4, 5, 5, 4, 4, 3, 2)):
        x = 42 + i
        for k in range(ROWS[x][2], ROWS[x][2] + h - (1 if i < 5 else 0) + 1):
            for j in (-1, 0, 1):
                hips.cells[(x, j, k)] = "hide-" if abs(j) == 1 and k == ROWS[x][2] + h - (1 if i < 5 else 0) else "hide"
    # the mouth: a long grim line that turns down at its corner. The pale fringe hangs ragged from the upper lip, flush
    # with the hide; under it the mouth is dark, a cube back
    for x in range(MOUTH[0][0], MOUTH[-1][0]):
        zm = round(vl.between(MOUTH, x + 0.5, 1))
        hang = FRINGE[x % len(FRINGE)] + (1 if x < -72 else 0)
        for d in range(6):
            far = outer(body, x, zm - d)
            if far is None:
                continue
            for side in (1, -1):
                if d < hang:
                    body.cells[(x, side * far, zm - d)] = "fringe"
                else:
                    body.cells.pop((x, side * far, zm - d), None)
                    body.cells[(x, side * (far - 1), zm - d)] = "mouth"
    # the hook of the upper jaw, over the lower jaw's front
    z = max(ROWS[x][1] for x in (-88, -87, -86, -85))
    body.tooth(-86.5, 0.0, z + 0.35, 3.0, 7.0, "hide-", mirror=False, lean=(1.6, 0.0))
    # the eye: very small, low, under a heavy dark brow that slopes down to the front; and the lights, a cube each
    for (x, k), colour in EYE.items():
        far = outer(body, x, k)
        for side in (1, -1):
            body.cells[(x, side * far, k)] = colour
    vl.stamp(whole, set(LIGHTS_SIDE), "light", on="hide")
    vl.stamp(whole, set(LIGHTS_TOP), "light", top=True, on="hide")

    # the tail stock and the flukes: broad, level, swept back
    _, tail = vl.chain(m, TAIL_PTS, TAIL_W, TAIL_IN, TAIL_P, "Hips", "hide", depth=0.5, step=0.3)
    for s in tail:
        if s.plate:
            v = -s.top
            lo, hi = sorted((v * (s.ht - 0.15), v * (s.ht + 0.15)))
            s.prism(0.6 - s.hw, s.hw - 0.6, lo, hi, "under", 0.3)
    s = tail[-1]
    fluke = m.part("Fluke", s.mid, s.name)
    start = vl.sub(s.p1, vl.mul(s.along, 2.2))
    end = vl.add(start, vl.mul(s.along, 16.0))
    fluke.beam(start, end, 6.4, 2.8, "hide", flat="z")
    _, along, w, t = vl.axes(start, end, "z")
    for side in (1, -1):
        out = w if w[1] * side > 0 else vl.mul(w, -1)
        vl.slab(fluke, vl.add(vl.add(start, vl.mul(along, 5.5)), vl.mul(out, 1.2)), out, along, t,
                ((0, -5), (14, -4.2), (37, 7), (43, 17), (34, 18.5), (13, 13.5), (0, 8.5)), 2.2, "hide")

    for tag, side in (("R", 1), ("L", -1)):
        flip = m.part("Flip" + tag, (-38, side * 19, -18), "Body")
        flipper(flip, (-38, side * 19.0, -18.0), (-33, side * 29.0, -29.0), (10, side * 43.0, -64.0), side)
