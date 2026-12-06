"""Buffering Ray (trial): the second fish of the Glitch Sea. A hot pink manta that is still loading: on its back, round
the rider, the ring of dots a screen shows while it waits (eight dots of cyan light, the first big and bright, each one
after it smaller and fainter; flush), and its whip tail is a loading bar, block after block of light, the last ones
still empty. A dark visor for a face with three dots of light in it, two horns with lit tips and an eye on the side of
each, a plum underside. The wings flap in two parts a side. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Buffering Ray (trial)", "GLITCH SEA", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#FF4F9A", "under": "#7B1F63", "maw": "#160B2E", "empty": "#4A3390", "mid": "#35B4DC",
           "glow": "#3DF5FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 5.4, 150.0
HEAD = (-36, 0)

X0, X1, TAIL_END = -34, 30, 90
# the disc: (x, cubes out to the wing's edge, the body's half width, its height above the wing, its depth under it)
KEYS = ((X0, 11, 11, 4, 3), (-30, 15, 12, 7, 4), (-24, 26, 14, 10, 6), (-15, 44, 15, 12, 7), (-6, 60, 15, 12, 7),
        (3, 70, 14, 11, 7), (6, 62, 13, 10, 6), (12, 40, 11, 8, 5), (18, 24, 8, 6, 4), (24, 12, 5, 4, 3), (X1, 4, 3, 2, 2))
J1, J2 = 15, 42  # the wing's two joints: cubes out from the middle
TW, TB = 4, 2  # how many rows the wing is thicker at its root, above and below its two-cube plate
RING, DOTS = 24, (6.4, 5.9, 5.4, 4.9, 4.4, 3.9, 3.4, 2.9)  # the loading ring: its radius, and each dot's
DOT_COLOURS = ("glow", "glow", "glow", "mid", "mid", "empty", "empty", "empty")  # lit, fading, not lit yet
SEAT_X = 0


def row(x):
    """slice x: (cubes out, body half width, height, depth). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    return tuple(round(vl.between(KEYS, at, k)) for k in (1, 2, 3, 4))


SHAPE = {x: row(x) for x in range(X0, X1)}
ROWS = {x: (n, -hb - 1, ht + 1) for x, (n, w, ht, hb) in SHAPE.items()}  # (cubes out, bottom, top), as the helpers read a body


def lens(n, w, h, thin):
    """the corners of half a ray's slice, from its outer row in: a round body w out and h tall on a wing n out that thins
    from `thin` rows at the middle to nothing at its edge"""
    out = []
    for r in range(h - 1, -1, -1):
        body = min(w, n) * (1 - ((r + 0.5) / h) ** 2.4) ** (1 / 2.4)
        wing = n * (1 - (r + 0.5) / thin) if r < thin else 0.0
        inset = min(n - round(max(body, wing)), n)
        if inset >= 1:
            if out and out[-1][0] == inset:
                out[-1] = (inset, out[-1][1] + 1)
            else:
                out.append((inset, 1))
    return out


SEAT = (SEAT_X, ROWS[SEAT_X][2], 8.0)


def pose(parts, phase):
    """it flies: the wings beat, their outer halves a little late, and the tail sways behind"""
    sin = math.sin
    for tag, side in (("R", 1), ("L", -1)):
        parts["Wing" + tag].rotation_euler.x = side * math.radians(12) * sin(phase)
        parts["Tip" + tag].rotation_euler.x = side * math.radians(15) * sin(phase - 0.9)
    parts["T1"].rotation_euler.z = math.radians(5) * sin(phase - 0.6)
    parts["T2"].rotation_euler.z = math.radians(8) * sin(phase - 1.4)


def build(m):
    # the disc: a slice to every two cubes, a round body on a thin wing; all in one part first
    body = m.part("Body", (0, 0, 0), None)
    for x in sorted(SHAPE):
        n, w, ht, hb = SHAPE[x]
        body.hull(x, x + 1, n, -hb - 1, ht + 1, "hide", lens(n, w, ht, TW), lens(n, max(w - 2, 1), hb, TB))
    vl.belly([body], ROWS, tuple((x, 0) for x in range(X0, X1 + 1, 2)), "hide", "under")

    # the loading ring on the back, round the rider: painted on the cubes that show from above, and down the step faces
    tops = {}
    for (i, j, k) in body.cells:
        tops[(i, j)] = max(tops.get((i, j), -99), k)

    def paint(cells, colour):
        for (i, j) in cells:
            if (i, j) not in tops:
                continue
            k = tops[(i, j)]
            body.cells[(i, j, k)] = colour
            while k > 0:
                k -= 1
                if all(c in body.cells for c in ((i, j + (1 if j > 0 else -1), k), (i - 1, j, k), (i + 1, j, k))):
                    break
                body.cells[(i, j, k)] = colour

    for d, (r, colour) in enumerate(zip(DOTS, DOT_COLOURS)):
        a = math.radians(45 * d)
        cx, cy = SEAT_X - RING * math.cos(a), RING * math.sin(a)
        reach = range(-8, 9)
        paint({(round(cx) + p, round(cy) + q) for p in reach for q in reach
               if math.hypot(round(cx) + p - cx, round(cy) + q - cy) <= r}, colour)

    # a line of light along each wing's leading edge
    front = {}
    for (i, j) in tops:
        front[j] = min(front.get(j, 99), i)
    paint({(front[j] + d, j) for j in front if abs(j) > J1 for d in (0, 1, 2)}, "glow")

    # the face: a dark visor across the front with three dots of light; two horns with lit tips, an eye on each
    body.paint(X0, X0 + 1, -7, 8, -3, 2, "maw")
    for j in (-5, 0, 5):
        body.paint(X0, X0 + 1, j - 1, j + 2, -2, 1, "glow")
    body.pair(-39, X0, 8, 12, -2, 3, "hide")
    body.pair(-42, -39, 9, 12, -2, 2, "hide")
    body.paint_pair(-42, X0, 8, 12, -2, 0, "under")
    body.paint_pair(-42, -41, 9, 12, -2, 2, "glow")
    body.paint_pair(-38, X0, 11, 12, -1, 3, "maw")
    body.paint_pair(-37, -34, 11, 12, 0, 2, "glow")

    # the wings: each side's cubes go to a wing and a tip, which reach a column into the piece they hang from
    wings, tips = {}, {}
    for tag, side in (("R", 1), ("L", -1)):
        wings[side] = m.part("Wing" + tag, (0, side * (J1 + 0.5), 0), "Body")
        tips[side] = m.part("Tip" + tag, (0, side * (J2 + 0.5), 0), "Wing" + tag)
    for c in list(body.cells):
        side = 1 if c[1] > 0 else -1
        if abs(c[1]) > J2:
            tips[side].cells[c] = body.cells.pop(c)
        elif abs(c[1]) > J1:
            wings[side].cells[c] = body.cells.pop(c)
    for side in (1, -1):
        for child, at in ((wings[side], J1 + 1), (tips[side], J2 + 1)):
            cols = {}
            for (i, j, k) in child.cells:
                if j == side * at:
                    cols.setdefault(i, []).append(k)
            for i in sorted(cols)[2:-2]:
                for k in sorted(cols[i])[1:-1]:
                    child.cells[(i, side * (at - 1), k)] = "under"

    # the tail: a loading bar, blocks of light with the last ones still empty, in two parts
    last = "Body"
    for name, x0, x1 in (("T1", X1, 57), ("T2", 57, TAIL_END)):
        tail = m.part(name, (x0, 0, 0.5), last)
        tail.sym(x0 - 1, x0, 1, 0, 1, "maw")
        for x in range(x0, x1):
            s, r = divmod(x - X1, 6)
            if r < 5:
                tail.sym(x, x + 1, 2, -1, 2, "glow" if s < 6 else "mid" if s == 6 else "empty")
            else:
                tail.sym(x, x + 1, 1, 0, 1, "maw")
        last = name
