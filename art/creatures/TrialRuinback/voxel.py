"""Ruinback (trial): a colossal sea dragon with a whale's body and a drowned city grown into its back. A long head, the
jaws wide: hooked tips, ragged teeth, barbels hanging from the lower jaw, light in the throat, horns and spines swept
back from the brow. A deep body of cubes with lines of light flush on the flank; paddle flippers; a long plated tail.
The city: three ruins like great shells, a spiral of light on each face, and leaning towers of turned blocks, each
smaller and starting inside the last, with lines of light and lamp windows.
Structure after the user's picture (work/voxel/ref/city-back-leviathan.jpg, another game's card art): the face, the
buildings, the pattern and the colours are ours. Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Ruinback (trial)", "NEW LANDS", "MYTHIC"
U = 0.5
PALETTE = {"hide": "#1A5A80", "under": "#102C52", "stone": "#A8AC98", "dark": "#0A1A30", "tooth": "#EDE6CC",
           "rune": "#5CFFD2", "lamp": "#FFC457", "eye": "#FFE9A8"}
GLOW = {"rune": 0.9, "lamp": 1.1, "eye": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 7.6, 110.0
HEAD = (-54, -2)

# the body: (x: cubes out, bottom, top)
KEYS = ((-36, 11, -11, 10), (-26, 13, -14, 11), (-12, 14, -17, 13), (6, 14, -16, 14), (24, 11, -12, 13), (38, 8, -7, 10),
        (48, 6, -4, 8))
ROWS = vl.outline(KEYS)
PIECES = (("Body", KEYS[0][0]), ("Hips", 38))
SEAT_X = -31  # ahead of the first tower, behind the horns
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] + 0.5)
# the lines of light on the flank: one long wave, three curls off it, two branches, two diamonds
FLANK = (vl.stroke([(-34, 3), (-24, 0), (-11, -4), (3, -1), (16, 4), (29, 2), (40, 3), (47, 3)], thick=(-12, 4))
         | vl.spiral(-23, 6, 5.0, 1.3, start=-1.4) | vl.spiral(9, -7, 4.6, 1.2, start=1.8, way=-1) | vl.spiral(30, 7, 3.4, 1.1, start=-1.6)
         | vl.stroke([(-11, -4), (-6, -9), (0, -11)]) | vl.stroke([(16, 4), (20, 8), (26, 9)])
         | vl.diamond(-4, 6, 2) | vl.diamond(21, -4, 2) | vl.diamond(-30, -4, 2))

TAIL_L, TAIL_W, TAIL_P = vl.links(10.0, (11.4, 10.4, 9.4, 8.4, 7.4, 6.4, 5.4), 0.7, 0.18)
TAIL_PTS = vl.line((43, 1.5), -6, 28, TAIL_L)
TAIL_IN = vl.names("T", TAIL_P)
TAIL = list(dict.fromkeys(TAIL_IN))


def pose(parts, phase):
    """a slow heavy swim: the hips and the tail rise and fall in a wave, the head rides against it, the jaw works, the
    flippers stroke"""
    sin = math.sin
    parts["Hips"].rotation_euler.y = math.radians(1.6) * sin(phase)
    for k, name in enumerate(TAIL):
        parts[name].rotation_euler.y = math.radians(1.0 + 0.5 * k) * sin(phase - 0.5 - 0.45 * k)
    parts["Head"].rotation_euler.y = math.radians(1.5) * sin(phase + 2.6)
    parts["Jaw"].rotation_euler.y = math.radians(3.0) * sin(phase + 1.0)
    for tag, side in (("R", 1), ("L", -1)):
        parts[f"Flip{tag}"].rotation_euler.x = side * math.radians(10) * sin(phase - 0.6)
        parts[f"Flip{tag}"].rotation_euler.y = math.radians(7) * sin(phase - 1.4)
        parts[f"Fin{tag}"].rotation_euler.x = side * math.radians(8) * sin(phase - 1.8)


def ridge(part, base, up, lean, size, thick, colour, tip):
    """a swept plate standing out of a piece, with a point: its base lies inside the piece"""
    end = vl.add(base, vl.add(vl.mul(up, 2.6 * size), vl.mul(lean, 1.6 * size)))
    part.beam(base, end, 1.5 * size, thick, colour, flat="y")
    _, along, wide, thin = vl.axes(base, end, "y")
    vl.point(part, vl.sub(end, vl.mul(along, 0.35)), along, wide, thin, 0.6 * size, thick / 2 - 0.15, vl.add(end, vl.mul(along, 1.5 * size)), tip)


def strips(s, under, light=None):
    """a plate's darker underside, and a line of light along each flank: thin strips, half sunk"""
    v = -s.top
    s.prism(0.6 - s.hw, s.hw - 0.6, min(v * (s.ht - 0.15), v * (s.ht + 0.15)), max(v * (s.ht - 0.15), v * (s.ht + 0.15)), under, 0.3)
    if light:
        s.prism(s.hw - 0.15, s.hw + 0.15, -0.5, 0.5, light, 0.12)
        s.prism(-s.hw - 0.15, 0.15 - s.hw, -0.5, 0.5, light, 0.12)


def jaw_block(part, p0, p1, wide, thick, colour, teeth, way):
    """a block of a jaw, with ragged teeth out of its edge: teeth = ((how far along, how long), ...), way: 1 for teeth
    that stand up out of its top, -1 for teeth that hang from its underside"""
    part.beam(p0, p1, wide, thick, colour, flat="z")
    _, along, w, t = vl.axes(p0, p1, "z")
    for u, long in teeth:
        for side in (1, -1):
            c = vl.add(vl.add(vl.add(p0, vl.mul(along, u)), vl.mul(w, side * (wide / 2 - 1.05))), vl.mul(t, way * (thick / 2 - 0.4)))
            flat = (along, w) if way > 0 else (w, along)  # the base lies flat in the block, under the face it grows from
            vl.point(part, c, None, flat[0], flat[1], 0.8, 0.8, vl.add(vl.add(c, vl.mul(t, way * (long + 0.4))), vl.mul(along, -0.5)), "tooth")
    return along, w, t


def barbel(part, start, steps, y):
    """a barbel hanging from the jaw: thin boxes, each thinner and starting inside the last. steps: ((back, down), ...)"""
    p, thick = (start[0], y, start[2]), 1.1
    for dx, dz in steps:
        q = (p[0] + dx, y + (0.5 if y > 0 else -0.5) * len(steps) * (thick < 1.0), p[2] - dz)
        part.beam(p, q, thick, thick, "dark" if thick > 0.6 else "rune", flat="y")
        p = vl.sub(q, vl.mul(vl.unit(vl.sub(q, p)), 0.5))
        thick -= 0.3


def shell(part, cx, cz, r, y, half, bite, turn, way, lamps):
    """a ruin like a great shell standing in the back: a disc of stone cubes, thinner at its rim, a bite out of it, a
    spiral of light flush on both faces, lamp windows low on it. It fills down to the body it stands in"""
    line = vl.spiral(cx, cz, r - 2.2, 1.6, start=turn, way=way)
    windows = {(cx + dx, cz + dz + k) for dx, dz in lamps for k in (0, 1)}
    for x in range(cx - r, cx + r + 1):
        for z in range(cz - r, cz + r + 1):
            d = math.hypot(x - cx, z - cz)
            if d > r + 0.3 or (d > 0.45 * r and abs((math.degrees(math.atan2(z - cz, x - cx)) - bite + 180) % 360 - 180) < 22):
                continue
            h = half if d < r - 1.6 else half - 1
            for j in range(y - h, y + h + 1):
                if (x, j, z) in part.cells:
                    continue
                face = j in (y - h, y + h)
                part.cells[(x, j, z)] = ("lamp" if face and (x, z) in windows else "rune" if face and (x, z) in line else
                                         "stone-" if d > r - 1.2 else "stone")


def tower(part, foot, lean, heights, size, twists, cap):
    """a leaning tower of stone blocks, each smaller, turned from the last and starting inside it: a line of light up two
    faces of each, a lamp window in the other two, a spire on the end. foot: inside the body; lean: (x, y) cubes out for
    every cube up, growing with each block"""
    p = foot
    for k, (h, tw) in enumerate(zip(heights, twists)):
        s = size * 0.62 ** k
        d = vl.unit((lean[0] * (1 + 0.5 * k), lean[1] * (1 + 0.5 * k), 1.0))
        q = vl.add(p, vl.mul(d, h))
        along, side, thin = vl.turned(part, p, q, s, s, "stone" if k % 2 == 0 else "stone-", twist=tw)
        low = 3.6 if k == 0 else 1.4  # clear of the body, or of the block below
        for sign in (1, -1):
            vl.box(part, vl.add(p, vl.mul(d, low)), vl.sub(q, vl.mul(d, 0.6)), thin, side, -0.3, 0.3, sign * s / 2 - 0.15, sign * s / 2 + 0.15, "rune")
            mid = vl.add(p, vl.mul(d, low + 0.55 * (h - low)))
            vl.box(part, vl.sub(mid, vl.mul(d, 0.6)), vl.add(mid, vl.mul(d, 0.6)), side, thin, -0.42, 0.42, sign * s / 2 - 0.15, sign * s / 2 + 0.15, "lamp")
        p = vl.sub(q, vl.mul(d, 0.8))
    vl.point(part, vl.sub(q, vl.mul(d, 0.35)), d, side, thin, s / 2 - 0.2, s / 2 - 0.2, vl.add(q, vl.mul(d, cap)), "stone-")


def paddle(part, root, e1, e2, arm, outline, thick, light):
    """a paddle: an arm out of the body from root to e1, then a shaped blade toward e2 that the arm ends inside; a line of
    light down both faces. arm: (wide, thick); outline: the blade's corners, along it and across"""
    part.beam(root, e1, arm[0], arm[1], "hide", flat="y")
    o = vl.sub(e1, vl.mul(vl.axes(root, e1, "y")[1], 2.0))
    _, along, wide, thin = vl.axes(o, e2, "y")
    vl.slab(part, o, along, wide, thin, outline, thick, "hide")
    long = max(a for a, _ in outline)
    for sign in (1, -1):
        vl.box(part, vl.add(o, vl.mul(along, 0.12 * long)), vl.add(o, vl.mul(along, 0.82 * long)), wide, thin, -0.5, 0.5,
               sign * thick / 2 - 0.15, sign * thick / 2 + 0.15, light)


def build(m):
    parts = vl.body(m, ROWS, PIECES, "hide")
    body, hips = parts["Body"], parts["Hips"]
    vl.belly([body, hips], ROWS, ((-36, -3), (-12, -8), (24, -5), (48, -1)), "hide", "under", groove="under-", pleats_to=4)
    vl.stamp([body, hips], FLANK, "rune", on="hide")

    def top(x):
        return ROWS[x][2]

    # the city: three shells apart along the back, the tallest in the middle, and five leaning towers between and beside
    shell(body, -17, top(-17) + 5, 8, 5, 3, 150, 0.6, 1, ((-3, -3), (2, -3), (4, -1)))
    shell(body, 6, top(6) + 9, 13, -2, 4, 35, 2.4, -1, ((-6, -7), (-1, -8), (4, -7), (8, -5)))
    shell(body, 29, top(29) + 5, 8, 3, 3, 60, 1.0, 1, ((-2, -3), (2, -3)))
    tower(body, (-8, 6.0, top(-8) - 3.5), (0.12, 0.12), (13, 10, 7), 7.5, (10, 45, 80), 9.0)
    tower(body, (20.5, -8.0, top(20) - 3.5), (0.24, -0.10), (10, 8, 5), 6.0, (-15, 20, 55), 6.0)
    tower(body, (-25, -7.5, top(-25) - 3.5), (-0.22, -0.12), (8, 6, 4), 5.0, (20, -15, 25), 5.0)
    tower(body, (12, 8.5, top(12) - 3.5), (0.10, 0.24), (9, 7, 4.5), 5.5, (35, 0, -35), 5.0)
    tower(body, (33, -5.0, top(33) - 3.5), (0.16, -0.18), (7, 5, 3.5), 4.5, (-30, 5, 40), 4.0)

    # the head: the skull out of the body's front, a brow block lifted over it, the upper jaw in two blocks to a hooked tip
    head = m.part("Head", (-35, 0, 0), "Body")
    k0, k1 = (-33, 0, -1.0), (-48, 0, 0.9)
    head.beam(k0, k1, 19.8, 12.6, "hide", flat="z")
    r0, r1 = (-36, 0, 2.6), (-48.5, 0, 6.2)
    head.beam(r0, r1, 15.0, 5.0, "hide+", flat="z")
    _, br_along, _, br_up = vl.axes(r0, r1, "z")
    jaw_block(head, (-46, 0, 2.4), (-60, 0, 5.8), 16.4, 7.0, "hide", ((5.0, 2.6), (7.8, 3.6), (10.6, 2.8)), -1)
    b0, b1 = (-58.5, 0, 5.5), (-71, 0, 9.2)
    along, w, t = jaw_block(head, b0, b1, 12.0, 5.4, "hide", ((2.5, 3.2), (5.2, 2.4), (7.9, 3.8), (10.6, 2.6)), -1)
    vl.point(head, vl.sub(b1, vl.mul(along, 0.35)), along, w, t, 5.5, 2.3, (-76.5, 0, 2.6), "hide-")
    ridge(head, vl.add(vl.add(b0, vl.mul(along, 8.0)), vl.mul(t, 2.7 - 0.9)), t, vl.mul(along, -1), 1.3, 1.5, "dark", "rune")
    head.beam((-44, 0, -1.4), (-54, 0, -4.0), 10.5, 4.0, "rune", flat="z")  # the light in the throat
    head.beam((-44, 9.4, 3.2), (-44, 10.6, 3.2), 3.2, 2.2, "eye", flat="z", mirror=True)
    head.beam((-47, 10.3, 4.4), (-41, 10.3, 5.0), 1.4, 1.6, "dark", flat="y", mirror=True)  # a brow that hoods the eye
    for s in (1, -1):  # two pairs of horns, swept back
        for a, b, wide, thick, long in (((-42, 7.0 * s, 3.0), (-29, 12.5 * s, 18.0), 3.2, 2.8, 6.5),
                                        ((-39, 8.0 * s, -0.5), (-31, 17.0 * s, 3.5), 2.6, 2.2, 5.0)):
            head.beam(a, b, wide, thick, "dark", flat="y")
            _, al, hw_, ht_ = vl.axes(a, b, "y")
            vl.point(head, vl.sub(b, vl.mul(al, 0.35)), al, hw_, ht_, wide / 2 - 0.2, thick / 2 - 0.2, vl.add(b, vl.mul(al, long)), "tooth")
    for u, size in ((2.5, 2.2), (6.5, 1.8), (10.5, 1.4)):  # spines down the middle of the brow
        ridge(head, vl.add(vl.add(r0, vl.mul(br_along, u)), vl.mul(br_up, 2.5 - 0.9)), br_up, vl.mul(br_along, -1), size, 1.5, "dark", "rune")

    # the lower jaw, dropped: two blocks to a hooked tip, teeth standing, three barbels a side
    jaw = m.part("Jaw", (-44, 0, -4.0), "Head")
    jaw_block(jaw, (-39, 0, -2.2), (-57, 0, -12.0), 17.6, 5.0, "under", ((10.5, 2.4), (13.3, 3.4), (16.1, 2.6)), 1)
    j0, j1 = (-55.5, 0, -11.2), (-69, 0, -17.2)
    along, w, t = jaw_block(jaw, j0, j1, 13.0, 3.8, "under", ((3.0, 3.0), (5.8, 2.2), (8.6, 3.6), (11.4, 2.6)), 1)
    vl.point(jaw, vl.sub(j1, vl.mul(along, 0.35)), along, w, t, 6.0, 1.6, (-73.5, 0, -11.2), "under-")
    for y in (1, -1):
        barbel(jaw, (-52, 0, -9.3), ((2.5, 6.5), (4.5, 5.0), (6.0, 2.5)), 7.2 * y)
        barbel(jaw, (-60, 0, -13.2), ((3.0, 8.5), (6.0, 6.5), (8.0, 3.0)), 5.4 * y)
        barbel(jaw, (-66, 0, -15.9), ((2.0, 6.0), (4.0, 4.5), (5.5, 2.0)), 4.8 * y)

    for tag, s in (("R", 1), ("L", -1)):
        # a great paddle out of the flank, and a small one on the hips
        flip = m.part(f"Flip{tag}", (-18, 9.5 * s, -8.0), "Body")
        paddle(flip, (-18, 9.5 * s, -8.0), (-12, 15.5 * s, -15.0), (4, 25.5 * s, -34.0), (7.0, 1.4),
               ((0, -4.2), (0, 4.2), (9, 6.5), (19, 5.5), (27, 2.2), (28.5, -0.8), (21, -5.0), (9, -6.2)), 3.0, "rune")
        fin = m.part(f"Fin{tag}", (41, 5.0 * s, -2.0), "Hips")
        paddle(fin, (41, 5.0 * s, -2.0), (45, 8.5 * s, -6.5), (53, 14.0 * s, -15.0), (3.6, 1.2),
               ((0, -2.2), (0, 2.2), (5, 3.2), (10, 1.6), (11, -0.6), (6, -3.0)), 2.2, "rune")

    # the tail: a darker underside and a line of light on every plate, spines on its back, a fluke of light on its end
    _, tail = vl.chain(m, TAIL_PTS, TAIL_W, TAIL_IN, TAIL_P, "Hips", "hide", depth=0.4, step=0.25)
    plates = [s for s in tail if s.plate]
    for k, s in enumerate(plates):
        strips(s, "under", "rune")
        if k in (1, 3, 5):
            back = vl.mul(s.thin, s.top)
            ridge(s.part, vl.add(s.mid, vl.mul(back, s.ht - 0.9)), back, s.along, 0.3 * s.hw + 0.5, 1.3, "dark", "rune")
    end = plates[-1]
    root = vl.sub(end.p1, vl.mul(end.along, 1.35))
    h = math.degrees(math.atan2(end.along[2], end.along[0]))
    tips = [(root[0] + r * math.cos(math.radians(h + a)), 0.0, root[2] + r * math.sin(math.radians(h + a)))
            for a, r in ((-42, 15.0), (-14, 21.0), (14, 21.0), (42, 15.0))]
    vl.fan(end.part, root, tips, "dark", "rune", wide=1.6, reach=0.92, dip=0.86, tip="dark", tiplen=4.0)
