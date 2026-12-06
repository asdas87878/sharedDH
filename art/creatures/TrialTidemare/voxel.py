"""Tidemare (trial): a horse of the sea. A deep chest of cubes; an arched neck of plates with a crest of swept ridges; a
long head with a lit mouth and glowing eyes; two front legs tucked in a gallop, ending in webbed, clawed fin-feet; two
great spined sails from the shoulders; no hind legs: a thick tail curls down, under and forward into a long fluke.
Blue at the head, magenta at the tail's tip, in flat steps along the body (real colours: the game draws them).
Structure after the user's picture (work/voxel/ref/sea-horse-of-myth.jpg); the colours, face and details are ours.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Tidemare (trial)", "NEW LANDS", "MYTHIC"
U = 0.5
K = 1.5  # the whole animal's size, in cubes, against its first drawing
STEPS = 10  # flat colours from blue (g0, the head) to magenta (g9, the tail's tip); u0 to u9 are their dark undersides
BLUE, MAGENTA = (0x1F, 0x5C, 0xFF), (0xF0, 0x2F, 0xB4)


def tone(t, dark=1.0):
    t = t ** 1.7  # blue holds longer: the violet between the two is a short stretch of the tail
    return "#" + "".join(f"{round((a + (b - a) * t) * dark):02X}" for a, b in zip(BLUE, MAGENTA))


PALETTE = {"plate": "#141A4A", "pink": "#FF6AD5", "ice": "#9BEBFF", "eye": "#F2FDFF"}
for _k in range(STEPS):
    PALETTE[f"g{_k}"], PALETTE[f"u{_k}"] = tone(_k / (STEPS - 1)), tone(_k / (STEPS - 1), 0.5)
GLOW = {"pink": 0.7, "ice": 0.9, "eye": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": [f"g{k}" for k in range(STEPS)]}]
FRAME, ORTHO = 5.6, 80.0
HEAD = (-40, 25)  # the head rides high on the neck: the close views aim there

# the chest: (x: cubes out, bottom, top)
KEYS = ((-18, 5, -8, 5), (-15, 6, -9, 6), (-12, 7, -12, 8), (-8, 8, -15, 9), (4, 8, -12, 9), (14, 6, -8, 7), (21, 4, -4, 6))
ROWS = vl.outline(KEYS)
SEAT_X = 2
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] + 0.5)
# a line of light along the flank, into the tail's, and a curl of it on the shoulder
FLANK = vl.stroke([(-13, 0), (-6, -3), (4, -2), (13, 0), (20, 0)]) | vl.spiral(-7, 3, 3.6, 1.2, start=-1.6, way=1)


def links(first, widths, plate, collar):
    """a chain's lists from its plates' widths: a first plate `first` long, then a collar and a plate for every other
    width (their lengths as shares of the width)"""
    lengths, wide, plates = [first], [widths[0]], [True]
    for w in widths[1:]:
        lengths += [collar * w, plate * w]
        wide += [w, w]
        plates += [False, True]
    return lengths, wide, plates


def names(tag, plates):
    out, n = [], 0
    for plate in plates:
        n += 0 if plate and out else 1
        out.append(f"{tag}{n}")
    return out


# the neck: one even arch up and forward from inside the chest; the tail: down, under and forward, tightening
NECK_L, NECK_W, NECK_P = links(9.0, (10.0, 9.4, 8.9, 8.4, 8.0, 7.6), 0.55, 0.16)
NECK_PTS = vl.line((-7, 2), 100, 70, NECK_L)
NECK_IN = names("N", NECK_P)
NECK_G = (2, 2, 1, 1, 0, 0)  # each neck plate's colour step
TAIL_L, TAIL_W, TAIL_P = links(13.0, (9.4, 9.0, 8.6, 8.1, 7.6, 7.1, 6.6, 6.1, 5.6, 5.2, 4.8, 4.4), 0.53, 0.155)
TAIL_PTS = vl.line((12, 0), -8, -182, TAIL_L, [x ** 0.5 for x in TAIL_L])
TAIL_IN = names("T", TAIL_P)
NECK, TAIL = list(dict.fromkeys(NECK_IN)), list(dict.fromkeys(TAIL_IN))
HEAD_AT = math.radians(215)  # the head hangs forward and down from the top of the neck
WING = ((-3, 9, 31.5), (9, 14.25, 39), (22.5, 17.25, 33), (33, 15, 20.25), (35.25, 10.5, 6.75))  # the sail's spine tips, from its root


def pose(parts, phase):
    """a gallop through water: the tail's curl opens and closes in a wave, the neck nods against it, the legs strike in
    turn, the sails beat slowly"""
    sin = math.sin
    for k, name in enumerate(TAIL):
        parts[name].rotation_euler.y = math.radians(0.8 + 0.45 * k) * sin(phase - 0.4 * k)
    for k, name in enumerate(NECK):
        parts[name].rotation_euler.y = math.radians(0.8 + 0.3 * k) * sin(phase + 1.0 + 0.35 * k)
    parts["Head"].rotation_euler.y = math.radians(3) * sin(phase + 2.8)
    parts["Jaw"].rotation_euler.y = math.radians(2.5) * sin(2 * phase)
    for tag, side in (("R", 1), ("L", -1)):
        beat = phase + (0.0 if side > 0 else math.pi)
        parts[f"Leg{tag}1"].rotation_euler.y = math.radians(16) * sin(beat)
        parts[f"Leg{tag}2"].rotation_euler.y = math.radians(20) * sin(beat - 1.0)
        parts[f"Foot{tag}"].rotation_euler.y = math.radians(14) * sin(beat - 1.8)
        parts[f"Wing{tag}"].rotation_euler.x = side * math.radians(9) * sin(phase - 0.8)
        parts[f"Wing{tag}"].rotation_euler.z = side * math.radians(3) * sin(phase - 1.6)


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


def build(m):
    chest = vl.body(m, ROWS, (("Chest", KEYS[0][0]),), "g3")["Chest"]
    vl.belly([chest], ROWS, ((-18, -5), (-15, -6), (21, -2)), "g3", "u3")
    # the chest's share of the gradient: g2 at the breast to g4 at the tail's root, the steps' edges mixed cube by cube
    x0, x1 = KEYS[0][0], KEYS[-1][0]
    for (i, j, k), colour in list(chest.cells.items()):
        at = 2 + 2.99 * (i - x0) / (x1 - x0)
        step = min(int(at + (0.3 if (i + j + k) % 2 else -0.3) * (abs(at % 1 - 0.5) > 0.2)), 4)
        chest.cells[(i, j, k)] = colour.replace("3", str(max(step, 2)), 1)
    vl.stamp([chest], FLANK, "ice", on="g")

    # the neck, with its crest: a swept ridge on every plate clear of the chest
    _, neck = vl.chain(m, NECK_PTS, NECK_W, NECK_IN, NECK_P, "Chest", "g2", depth=0.6, step=0.3)
    plates = [s for s in neck if s.plate]
    for k, s in enumerate(plates):
        s.part.shapes[-1] = s.part.shapes[-1][:2] + (f"g{NECK_G[k]}",)
        if not k:
            continue
        strips(s, f"u{NECK_G[k]}")
        base = vl.add(s.mid, vl.mul(s.thin, s.top * (s.ht - 0.9)))
        ridge(s.part, base, vl.mul(s.thin, s.top), vl.mul(s.along, -1), 2.0 - 0.08 * k, 1.7 if k % 2 else 1.3, "plate", "pink")

    # the head: a poll out of the neck, the skull, the muzzle and the nose, each starting inside the last
    pn, d = NECK_PTS[-1], (math.cos(HEAD_AT), 0.0, math.sin(HEAD_AT))
    n = vl.frame((0, 0, 0), d)[3]

    def at(u, v, y=0.0):  # a point u along the head and v above its middle line, at the animal's size
        return (pn[0] + K * (d[0] * u + n[0] * v), K * y, pn[2] + K * (d[2] * u + n[2] * v))

    head = m.part("Head", pn, NECK[-1])
    head.beam(vl.sub(pn, vl.mul(neck[-1].along, 1.2 * K)), at(1.6, 0), 3.2 * K, 3.4 * K, "g0", flat="z")
    head.beam(at(-0.4, 0.3), at(4.6, 0.3), 4.6 * K, 5.0 * K, "g0", flat="z")
    head.beam(at(3.8, 0.5), at(9.4, 0.1), 3.2 * K, 3.2 * K, "g0", flat="z")
    head.beam(at(8.8, 0.0), at(10.8, -0.1), 2.6 * K, 2.4 * K, "g0-", flat="z")
    head.beam(at(5.0, -1.0), at(8.6, -1.3), 2.0 * K, 1.2 * K, "pink", flat="z")  # the light in the mouth, its top sunk in the muzzle
    eye = at(2.2, 1.0)
    head.beam((eye[0], 1.6 * K, eye[2]), (eye[0], 2.6 * K, eye[2]), 2.0 * K, 2.0 * K, "eye", flat="z", mirror=True)
    head.beam(at(0.2, 2.2, 2.25), at(2.8, 2.1, 2.25), 0.9 * K, 1.0 * K, "plate", flat="y", mirror=True)  # a brow that hoods the eye
    head.beam(at(9.9, 0.75, 0.9), at(9.9, 0.75, 1.42), 0.7 * K, 0.5 * K, "plate", flat="z", mirror=True)  # the nostrils
    for s in (1, -1):  # the ears, swept back
        a, b = at(0.8, 2.0, 1.3 * s), at(-2.4, 5.2, 2.1 * s)
        head.beam(a, b, 1.5 * K, 0.8 * K, "g0", flat="y")
        _, along, wide, thin = vl.axes(a, b, "y")
        vl.point(head, vl.sub(b, vl.mul(along, 0.35)), along, wide, thin, 0.6 * K, 0.3 * K, vl.add(b, vl.mul(along, 1.6 * K)), "plate")
    ridge(head, at(2.0, 2.2), n, vl.mul(d, -1), 0.9 * K, 1.3, "plate", "pink")
    jaw = m.part("Jaw", at(2.6, -1.6), "Head")
    jaw.beam(at(2.2, -1.3), at(8.8, -3.2), 2.6 * K, 1.3 * K, "g0-", flat="z")
    jaw.beam(at(8.2, -3.03), at(10.0, -3.5), 2.0 * K, 1.0 * K, "g0-", flat="z")

    for tag, s in (("R", 1), ("L", -1)):
        # a front leg, tucked: a shoulder and the upper leg out of the chest, the lower folded back under it, a webbed
        # foot of four claws
        hip, knee, ankle = (-8.25, 5.4 * s, -9.0), (-17.25, 5.7 * s, -15.75), (-12.9, 5.7 * s, -24.0)
        upper = m.part(f"Leg{tag}1", hip, "Chest")
        upper.beam((-6.9, 5.2 * s, -7.8), (-12.9, 5.4 * s, -12.3), 6.3, 4.2, "g2", flat="y")
        upper.beam(hip, knee, 4.8, 3.6, "g2", flat="y")
        start = vl.sub(knee, vl.mul(vl.axes(hip, knee, "y")[1], 2.25))
        lower = m.part(f"Leg{tag}2", knee, upper.name)
        lower.beam(start, ankle, 3.6, 3.0, "g2-", flat="y")
        foot = m.part(f"Foot{tag}", ankle, lower.name)
        root = vl.sub(ankle, vl.mul(vl.axes(start, ankle, "y")[1], 1.5))
        tips = [(root[0] + r * math.cos(math.radians(a)), root[1], root[2] + r * math.sin(math.radians(a)))
                for a, r in ((-118, 9.5), (-92, 12.5), (-64, 12.5), (-38, 9.5))]
        vl.fan(foot, root, tips, "plate", "pink", wide=1.1, reach=0.9, dip=0.8, tip="plate", tiplen=2.0)
        # a sail: five spines up, out and back from the shoulder, light in the web between them
        root = (10.5, 4.8 * s, 4.5)
        wing = m.part(f"Wing{tag}", root, "Chest")
        vl.fan(wing, root, [vl.add(root, (x, y * s, z)) for x, y, z in WING], "plate", "pink", wide=1.5, reach=0.93,
               dip=0.86, tip="plate", tiplen=3.6)

    # the tail: a darker underside and a line of light on every plate, three fins on its back, the fluke on its end
    _, tail = vl.chain(m, TAIL_PTS, TAIL_W, TAIL_IN, TAIL_P, "Chest", "g4", depth=0.45, step=0.25)
    plates = [s for s in tail if s.plate]
    for k, s in enumerate(plates):
        g = round(4 + 5 * min(1.0, k / (0.65 * (len(plates) - 1))))
        s.part.shapes[-1] = s.part.shapes[-1][:2] + (f"g{g}",)
        strips(s, f"u{g}", "ice")
        if k in (2, 4, 6):
            back, size = vl.mul(s.thin, s.top), s.hw / 1.9
            root = vl.add(s.mid, vl.mul(back, s.ht - 1.2))
            tips = [vl.add(root, vl.mul(vl.add(vl.mul(s.along, a), vl.mul(back, b)), r * size))
                    for a, b, r in ((-0.35, 1.0, 4.5), (0.25, 1.0, 6.0), (0.9, 0.8, 5.5))]
            vl.fan(s.part, root, tips, "plate", "ice", wide=1.1, reach=0.92, dip=0.84, tip="plate", tiplen=2.0)
    end = plates[-1]
    root = vl.sub(end.p1, vl.mul(end.along, 1.35))
    h = math.degrees(math.atan2(end.along[2], end.along[0]))
    tips = [(root[0] + r * math.cos(math.radians(h + a)), 0.0, root[2] + r * math.sin(math.radians(h + a)))
            for a, r in ((-30, 13.5), (-10, 19.5), (12, 19.5), (34, 13.5))]
    vl.fan(end.part, root, tips, "plate", "ice", wide=1.2, reach=0.92, dip=0.86, tip="plate", tiplen=3.0)
