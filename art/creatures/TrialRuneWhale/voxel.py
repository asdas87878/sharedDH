"""The Rune Whale (trial, a concept for the lands after the launch; from the user's reference picture, 2026-12-06: night-blue
whales covered in glowing line work, with pale pleated bellies and long flowing tails) for tools/blender/voxel_kit.py.
Its idea: a humpback of the night sea, written all over in light.
- The body is cubes, in slices; one number changes by one cube from slice to slice. A big head a third of the animal, the
  back highest over the flippers, a long taper to a slim stalk.
- The pale belly runs from the chin to the middle of the body and is PLEATED: every second row is a darker groove, on the
  flank's lower steps and across the underside, as a humpback's throat is.
- The line work is painted ON the cubes, flush, in a glowing colour: one long current down each flank that thickens and
  thins, three spirals under it, hooks that rise off it to the back, diamonds toward the tail, stars; two currents and a
  row of diamonds down the back. It is our own drawing, made of strokes in this file (ART), not the picture's.
- The eyes glow.
- The tail is long and flows: a fan at the stalk and two long lobes that sweep out and back and thin to ribbons, each in
  three pieces on joints, so the swim's wave runs out through them. Long humpback flippers on joints.
The rider sits on the back behind the head, between two wells for the legs."""
import math

NAME, ZONE, RARITY = "Rune Whale (trial)", "NEW LANDS", "MYTHIC"
U = 0.4
PALETTE = {"night": "#232B62", "pale": "#E9E6F8", "groove": "#A9A4D6", "rune": "#74E4FF", "eye": "#E4FBFF", "black": "#0D1024"}
SHADE = 0.82
GLOW = {"rune": 0.9, "eye": 1.3}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["night"]}]
FRAME, ORTHO = 5.6, 78.0
X0, X1 = -46, 40
# the body's outline at these places along it: (x: cubes out, bottom, top); between them it changes evenly
KEYS = ((-46, 6, -6, 4), (-40, 8, -9, 6), (-32, 11, -12, 9), (-22, 13, -14, 12), (-10, 14, -15, 14), (2, 14, -13, 14), (12, 12, -11, 13),
        (21, 9, -8, 11), (29, 6, -5, 8), (35, 4, -3, 6), (40, 2, -1, 4))
BELLY = ((-46, -1), (-38, -2), (-28, -4), (-10, -7), (8, -8), (18, -12))  # (x: the height where the pale belly ends)
PLEATS_TO = 4  # the pleats run from the chin to here
PIECES = (("Head", X0), ("B1", -24), ("B2", -3), ("B3", 10), ("B4", 20), ("B5", 28), ("B6", 35))
CHAIN = [name for name, _ in PIECES[1:]]
SEAT_X = -12


def between(keys, x, k):
    for a, b in zip(keys, keys[1:]):
        if x <= b[0]:
            t = min(max((x - a[0]) / (b[0] - a[0]), 0.0), 1.0)
            return a[k] + (b[k] - a[k]) * t
    return keys[-1][k]


def outline():
    """the body cube by cube along its length: at most one of its three numbers changes, by one, from one to the next"""
    rows, now = {}, None
    for x in range(X0, X1):
        want = [round(between(KEYS, x + 0.5, k)) for k in (1, 2, 3)]
        if now is None:
            now = want
        else:
            gap = [want[k] - now[k] for k in range(3)]
            k = max(range(3), key=lambda i: abs(gap[i]))
            if gap[k]:
                now = list(now)
                now[k] += 1 if gap[k] > 0 else -1
        rows[x] = tuple(now)
    return rows


ROWS = outline()
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] + 0.5)


def steps_for(n):
    if n >= 13:
        return [(6, 1), (4, 1), (3, 1), (2, 1), (1, 1)]
    if n >= 10:
        return [(5, 1), (3, 1), (2, 1), (1, 1)]
    if n >= 8:
        return [(4, 1), (2, 1), (1, 1)]
    if n >= 6:
        return [(3, 1), (2, 1), (1, 1)]
    return [(2, 1), (1, 1)] if n == 5 else [(1, 1)]


# ---- the line work: strokes drawn in whole cubes, on the flank (along, up) and on the back (along, across)
def stroke(points, thick=None):
    """a smooth line through the points; thick: (from, to) along it where it is two cubes wide"""
    pts = [points[0]] + list(points) + [points[-1]]
    cells = set()
    for a, b, c, d in zip(pts, pts[1:], pts[2:], pts[3:]):
        for s in range(24):
            t = s / 24
            xy = [0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3)
                  for k in (0, 1)]
            cell = (round(xy[0]), round(xy[1]))
            cells.add(cell)
            if thick and thick[0] <= xy[0] <= thick[1]:
                cells.add((cell[0], cell[1] + 1))
    return cells


def spiral(cx, cz, r, turns, start=0.0, way=1):
    cells = set()
    for s in range(120):
        t = s / 119
        a = start + way * 2 * math.pi * turns * t
        rr = r * (1 - 0.82 * t)
        cells.add((round(cx + rr * math.cos(a)), round(cz + rr * math.sin(a))))
    return cells


def diamond(cx, cz, r):
    return {(cx + dx, cz + dz) for dx in range(-r, r + 1) for dz in range(-r, r + 1) if abs(dx) + abs(dz) == r}


FLANK = (stroke([(-28, 3), (-21, 6), (-12, 2.5), (-3, 6), (6, 2.5), (15, 4.5), (24, 3), (31, 3.5), (37, 2.5)], thick=(-24, 4))
         | spiral(-18, -1, 3.6, 1.3, start=1.2, way=-1) | spiral(-2, -2, 3.2, 1.2, start=2.6, way=1) | spiral(11, -3, 2.6, 1.1, start=0.4, way=-1)
         | stroke([(-8, 4.5), (-5, 7.5), (-1, 8.5)]) | stroke([(9, 3.5), (12, 6.5), (16, 7)]) | stroke([(19, 4), (22, 6), (25, 5.5)])
         | stroke([(-42, 1), (-37, 4), (-31, 6), (-26, 5)])
         | diamond(27, 0, 2) | diamond(33, 1, 1)
         | {(-25, 0), (-12, 7), (-9, -4), (1, 8), (17, 0), (22, 0), (30, 4), (-33, 2), (-22, -3), (7, 7)})
BACK = (stroke([(-38, 2), (-30, 5), (-20, 3), (-8, 6), (4, 3.5), (14, 4), (24, 2), (34, 1)])
        | diamond(-26, 0, 2) | diamond(8, 0, 2) | diamond(22, 0, 1) | {(-33, 0), (-2, 0), (15, 0), (30, 0)})
EYE = {(x, z) for x in (-36, -35) for z in (0, 1)}


def pose(parts, phase):
    """a whale's swim: a slow wave runs down the body, up and down, and out through the tail's three pieces, each later and
    wider than the last, so the lobes flow; the flippers row slowly"""
    parts["Head"].rotation_euler.y = math.radians(0.8) * math.sin(phase + math.pi)
    for k, name in enumerate(CHAIN):
        parts[name].rotation_euler.y = math.radians((0.8, 1.6, 2.6, 3.8, 5.0, 6.0)[k]) * math.sin(phase - 0.55 * (k + 1))
    for tag, side in (("R", 1), ("L", -1)):
        for k, wide in enumerate((8, 11, 15)):
            parts[f"Fluke{tag}{k + 1}"].rotation_euler.y = math.radians(wide) * math.sin(phase - 0.55 * (7 + 1.3 * k))
            parts[f"Fluke{tag}{k + 1}"].rotation_euler.z = side * math.radians(3) * math.sin(phase - 0.55 * (7 + 1.3 * k) + 1.2)
        parts["Flip" + tag].rotation_euler.x = side * math.radians(10) * math.sin(phase - 1.0)
        parts["Flip" + tag].rotation_euler.z = side * math.radians(4) * math.sin(phase - 2.0)


def frame(p0, p1):
    d = [b - a for a, b in zip(p0, p1)]
    length = math.sqrt(sum(v * v for v in d))
    along = [v / length for v in d]
    thin = [r - along[2] * a for a, r in zip(along, (0.0, 0.0, 1.0))]
    n = math.sqrt(sum(v * v for v in thin))
    thin = [v / n for v in thin]
    return length, along, thin


def lit(part, p0, p1, wide, thick, inset=0.9, colour="rune"):
    """a line of light along a fin's box, nearly flush: a thin strip on its top, 0.15 of a cube proud"""
    length, along, thin = frame(p0, p1)
    a = tuple(p0[k] + along[k] * inset + thin[k] * thick / 2 for k in range(3))
    b = tuple(p1[k] - along[k] * inset + thin[k] * thick / 2 for k in range(3))
    part.beam(a, b, wide, 0.3, colour, flat="z")


def stamp(parts, cells, colour, top=False):
    """paint the cubes that show from the side (or from above) at these places, on both sides"""
    for part in parts:
        outer = {}
        for (i, j, k) in part.cells:
            key, far = ((i, abs(j)), k) if top else ((i, k), abs(j))
            if far > outer.get(key, -99):
                outer[key] = far
        for a, b in cells:
            for key in ([(a, abs(b))] if top else [(a, b)]):
                if key not in outer:
                    continue
                for side in (1, -1):
                    cell = (a, side * abs(b), outer[key]) if top else (a, side * outer[key], b)
                    if part.cells.get(cell, "").startswith("night"):
                        part.cells[cell] = colour


def build(m):
    made, prev = {}, None
    starts = dict((x, name) for name, x in PIECES)
    for x in range(X0, X1):
        n, bot, top = ROWS[x]
        steps = steps_for(n)
        if x in starts:
            seg = made[starts[x]] = m.part(starts[x], (x, 0, 0), None if not made else list(made)[-1])
            if prev:  # a sleeve into the piece in front, so a bending joint shows body
                fn, fbot, ftop, fsteps = prev
                clear = max(len(steps), fsteps)
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "night-")
        seg.hull(x, x + 1, n, bot, top, "night", steps, steps)
        prev = (n, bot, top, len(steps))
    # the colours: a lighter top row, and the pale belly with its pleats (every second row a groove; across the underside,
    # every second column)
    for seg in made.values():
        for (i, j, k), colour in list(seg.cells.items()):
            if colour != "night":
                continue
            n, bot, top = ROWS[i]
            edge = round(between(BELLY, i + 0.5, 1))
            if k < edge:
                pleat = i <= PLEATS_TO and (j % 2 == 0 if k == bot else (k - bot) % 2 == 0)
                seg.cells[(i, j, k)] = "groove" if pleat else "pale"
            elif k == top - 1:
                seg.cells[(i, j, k)] = "night+"
    # the line work and the eyes, painted on the cubes
    stamp(made.values(), FLANK, "rune")
    stamp(made.values(), BACK, "rune", top=True)
    stamp([made["Head"]], EYE, "eye")
    # the saddle: three cubes of back between two wells for the rider's legs
    top = ROWS[SEAT_X][2]
    made["B1"].carve_pair(SEAT_X - 1, SEAT_X + 2, 2, 4, top - 2, top)

    # the flippers, long as a humpback's, on joints: three boxes swept out, back and down, a line of light along them
    for tag, s in (("R", 1), ("L", -1)):
        flip = m.part("Flip" + tag, (-20, 12.0 * s, -7.5), "B1")
        boxes = (((-21.5, 9.5, -7.5), (-14, 20.5, -11), 8.5, 2.0), ((-15.2, 19.2, -10.6), (-5, 28, -13.5), 6.5, 1.4),
                 ((-6.4, 26.8, -13.1), (4, 33, -15.5), 4.2, 0.9))
        for k, (a, b, wide, thick) in enumerate(boxes):
            a, b = (a[0], a[1] * s, a[2]), (b[0], b[1] * s, b[2])
            flip.beam(a, b, wide, thick, "night", flat="z")
            lit(flip, a, b, (1.8, 1.4, 0.9)[k], thick, inset=(2.2, 1.0, 2.6)[k])
    # a small hooked fin on the back
    top = ROWS[13][2]
    made["B3"].beam((11.0, 0, top - 1.8), (15.5, 0, top + 3.6), 5.6, 1.3, "night")
    made["B3"].beam((14.6, 0, top + 2.6), (18.4, 0, top + 5.0), 3.0, 0.8, "night-")

    # the tail: a fan at the stalk, then two long lobes that sweep out and back and thin to ribbons, in three pieces each
    made["B6"].block(37.5, (-2.0, 2.0, 0.4, 3.0), 45.0, (-8.0, 8.0, 0.9, 2.7), "night")
    line = ((43.0, 2.2, 1.8), (50.5, 7.0, 2.4), (57, 13.5, 2.3), (64, 17, 1.6), (72, 18.6, 0.4), (80, 17.6, -1.3), (87, 15, -3.3))
    sizes = ((6.0, 1.5), (10.0, 1.3), (8.5, 1.0), (6.0, 0.8), (3.8, 0.6), (2.0, 0.34))
    for tag, s in (("R", 1), ("L", -1)):
        pts = [(x, y * s, z) for x, y, z in line]
        parent = "B6"
        for piece in range(3):
            part = m.part(f"Fluke{tag}{piece + 1}", pts[2 * piece], parent)
            parent = part.name
            for i in (2 * piece, 2 * piece + 1):
                _, along, _ = frame(pts[i], pts[i + 1])
                start = pts[i] if i == 0 else tuple(pts[i][k] - along[k] * (0.5 if i == 5 else 1.0) for k in range(3))
                part.beam(start, pts[i + 1], sizes[i][0], sizes[i][1], "night" if i < 4 else "night-", flat="z")
                if 1 <= i <= 4:
                    lit(part, start, pts[i + 1], (1.8, 1.5, 1.1, 0.7)[i - 1], sizes[i][1], inset=1.6)
