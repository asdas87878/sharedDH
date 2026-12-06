"""Heartbeat Ray (trial): a fifth fish for Inside the Beast. A manta that is a heart: seen from above its disc is a
heart, two round lobes in front with the head in the cleft between them and the point running out into the tail. Its
red runs in rings from a bright middle to a dark rim, like a beat going out through the wings. A heart of the area's
bile-yellow light on its back, veins of the same light branching from it across both wings (flush), and the whip tail
is the line a heart monitor draws: flat, a beat, flat, a smaller beat. Two lit eyes on the brow, a dark mouth in the
cleft, a dark underside. The wings flap in two parts a side. Our own design from the name.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Heartbeat Ray (trial)", "INSIDE THE BEAST", "LEGENDARY"
U = 0.5
PALETTE = {"pulse": "#FF4458", "hide": "#C81A3A", "rim": "#6A0D2E", "under": "#3A0A20",
           "maw": "#1D0A14", "glow": "#E8FF4A"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["pulse", "hide", "rim"]}]
FRAME, ORTHO = 5.2, 135.0
HEAD = (-40, 1)

SX, SY, LOBE = 50.0, 30.0, 60.0  # cubes to the heart's unit across and along; along in front of 0.9 (long lobes, a deep cleft)
SL = 2  # cubes to a slice
X0, X1 = -46, 30
J1, J2 = 15, 38  # the wing's two joints: cubes out from the middle
TW, TB = 4, 1  # how many rows the wing is thicker at its root, above and below its two-cube plate
# the round body down the middle: (x, half width, height above the wing, depth under it)
BODY = ((-39, 7, 4, 3), (-33, 11, 8, 4), (-24, 14, 11, 6), (-8, 15, 12, 7), (6, 14, 11, 7), (16, 10, 8, 5),
        (24, 6, 5, 3), (30, 3, 2, 2))
RINGS = ((0.4, "pulse"), (0.8, "hide"), (9.0, "rim"))  # the beat going out: (as far as, colour)
HX, HR = -16, 9.0  # the heart of light on the back: its middle and its size
VEINS = (  # (half thickness, the line's points (x, y)), on the right side; the left mirrors them
    (1.3, ((-16, 9), (-17, 22), (-15, 38), (-10, 51))),
    (0.8, ((-17, 22), (-27, 27), (-38, 26))),
    (0.8, ((-16, 32), (-4, 35), (6, 31))),
    (0.8, ((-17, 16), (-4, 20), (8, 17), (18, 11))),
)
# the tail: the line a heart monitor draws, (x, z), in two parts
TRACE = (((30, 0.5), (41, 0.5), (44, 4.5), (47, 0.5), (51, 0.5), (53, -3.5), (58, 15.5), (63, -9.5), (66, 0.5), (72, 0.5)),
         ((72, 0.5), (80, 0.5), (82, -1.5), (85, 8.5), (88, -4.5), (90, 0.5), (95, 0.5)))
TAIL_END = 101
SEAT_X = 2


def heart(X, Y):
    """under 0 inside the heart: its cleft at (0, 1), its point at (0, -1)"""
    return (X * X + Y * Y - 1) ** 3 - X * X * Y ** 3


def along(x):
    """the heart's own measure along the body at x (forward is up the heart)"""
    d = -x
    return d / SY if d <= 0.9 * SY else 0.9 + (d - 0.9 * SY) / LOBE


def middle(x):
    """the middle of the slice x is in"""
    return X0 + ((x - X0) // SL) * SL + SL / 2


def span(x):
    """the heart at x covers c <= |j| <= n: (c, n); (0, -1) where it is not"""
    inside = [j for j in range(80) if heart(j / SX, along(x)) <= 0]
    return (inside[0], inside[-1]) if inside else (0, -1)


def beat(x, j):
    """how far out from the heart's middle this place is: 0 at the middle, 1 on the outline"""
    lo, hi = 0.02, 3.0
    for _ in range(14):
        s = (lo + hi) / 2
        if heart(j / SX / s, along(x) / s) <= 0:
            hi = s
        else:
            lo = s
    return hi


def dome(w, h, j):
    """how many rows of a round body, w out and h tall, stand at column j"""
    return sum(1 for r in range(h) if abs(j) <= round(w * (1 - ((r + 0.5) / h) ** 2.4) ** (1 / 2.4)))


def near(p, pts):
    """how far the point is from the line through pts"""
    best = 99.0
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        dx, dy = bx - ax, by - ay
        t = min(max(((p[0] - ax) * dx + (p[1] - ay) * dy) / (dx * dx + dy * dy), 0.0), 1.0)
        best = min(best, math.hypot(p[0] - ax - dx * t, p[1] - ay - dy * t))
    return best


SEAT = (SEAT_X, round(vl.between(BODY, middle(SEAT_X), 2)) + 1, 8.0)


def pose(parts, phase):
    """it flies: the wings beat, their outer halves a little late, and the tail sways behind"""
    sin = math.sin
    for tag, side in (("R", 1), ("L", -1)):
        parts["Wing" + tag].rotation_euler.x = side * math.radians(11) * sin(phase)
        parts["Tip" + tag].rotation_euler.x = side * math.radians(14) * sin(phase - 0.9)
    parts["T1"].rotation_euler.z = math.radians(4) * sin(phase - 0.6)
    parts["T2"].rotation_euler.z = math.radians(7) * sin(phase - 1.4)


def build(m):
    # the disc: a heart, a slice to every two cubes; a round body down the middle on a thin wing; all in one part first
    body = m.part("Body", (0, 0, 0), None)
    for x in range(X0, X1):
        at = middle(x)
        c, n = span(at)
        w, ht, hb = [round(vl.between(BODY, at, k)) for k in (1, 2, 3)] if at >= BODY[0][0] else (0, 0, 0)
        for j in range(-max(n, w), max(n, w) + 1):
            a = abs(j)
            wing, core = c <= a <= n, w > 0 and a <= w
            if not (wing or core):
                continue
            up = down = 0
            if wing:
                thin = (1 - a / (n + 0.5)) * (min(1.0, (a - c + 1) / 5.0) if c else 1.0)
                up, down = round(TW * thin), round(TB * thin)
            if core:
                up, down = max(up, dome(w, ht, j)), max(down, dome(max(w - 2, 1), hb, j))
            s = min(beat(at, j), 0.79) if core else beat(at, j)
            tone = next(name for far, name in RINGS if s < far)
            for k in range(-1 - down, 1 + up):
                body.cells[(x, j, k)] = tone if k >= 0 else "under"

    # painted from above, and carried down the step faces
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

    # the veins of light across both wings, then the heart of light they run from
    for r, pts in VEINS:
        paint({(i, side * j) for i in range(X0, X1) for j in range(60) for side in (1, -1)
               if near((i + 0.5, j), pts) <= r}, "glow")
    paint({(i, j) for i in range(HX - 14, HX + 12) for j in range(-12, 13)
           if heart(j / HR, -(i + 0.5 - HX) / HR) <= 0}, "glow")

    # the face: a dark mouth in the cleft, two lit eyes on the brow in dark sockets
    head = min(i for (i, j, k) in body.cells if j == 0)
    body.paint(head, head + 1, -4, 5, -2, 1, "maw")
    paint({(i, side * j) for i in range(head + 1, head + 6) for j in (3, 4, 5, 6) for side in (1, -1)}, "maw")
    paint({(i, side * j) for i in range(head + 2, head + 5) for j in (4, 5) for side in (1, -1)}, "glow")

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
        for child, parent, at in ((wings[side], body, J1 + 1), (tips[side], wings[side], J2 + 1)):
            cols = {}
            for (i, j, k) in child.cells:
                if j == side * at:
                    cols.setdefault(i, []).append(k)
            for i in sorted(cols)[2:-2]:
                for k in sorted(cols[i])[1:-1]:
                    col = side * (at - 1)
                    if all(c in parent.cells for c in ((i, col, k - 1), (i, col, k + 1), (i - 1, col, k), (i + 1, col, k))):
                        child.cells[(i, col, k)] = "under"

    # the tail: a heartbeat drawn in light, three cubes thick
    last = "Body"
    for name, pts in zip(("T1", "T2"), TRACE):
        x0, x1 = pts[0][0], pts[-1][0]
        tail = m.part(name, (x0, 0, 0.5), last)
        tail.sym(x0 - 1, x0, 0, 0, 1, "maw")
        for i in range(x0, x1):
            for k in range(-14, 20):
                if near((i + 0.5, k + 0.5), pts) <= 1.5:
                    tail.sym(i, i + 1, 1, k, k + 1, "glow")
        last = name
    tail.sym(TRACE[1][-1][0], TAIL_END, 0, 0, 1, "glow")
