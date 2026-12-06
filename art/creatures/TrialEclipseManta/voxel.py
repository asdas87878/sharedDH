"""Eclipse Manta (trial): a fifth fish for Starfall Trench. A manta that is an eclipse: a round black disc, a lens with
no body standing on it, and round its whole edge a rim of the area's starlight with the corona streaming out of it,
long and short rays of a bluer light, thin as a sheet. Craters drawn flush on its back in navy, as on the moon that
hides the sun. Two navy horns with lit tips, two lit eyes, a mouth where the rim breaks, and a thin tail that ends in a
crescent of light. The wings flap in two parts a side. Our own design from the name.
Helpers: tools/blender/voxel_lib.py."""
import math

NAME, ZONE, RARITY = "Eclipse Manta (trial)", "STARFALL TRENCH", "LEGENDARY"
U = 0.5
PALETTE = {"hide": "#17152A", "under": "#08070E", "navy": "#1D2466", "veil": "#8FB2FF", "glow": "#EAF2FF"}
GLOW = {"glow": 1.2, "veil": 0.9}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide"]}]
FRAME, ORTHO = 5.6, 150.0
HEAD = (-46, 0)

R = 46  # the disc: cubes out from its middle
SL = 3  # cubes to a slice
HU, HD = 10, 6  # how far the lens stands over its two-cube plate at the middle, and how far it hangs under it
RIM = 3.2  # the lit rim: cubes in from the edge
J1, J2 = 14, 32  # the wing's two joints: cubes out from the middle
# the corona, on the right side (the left mirrors it): (degrees round from the nose, cubes long)
RAYS = ((15, 7), (31, 13), (48, 6), (64, 10), (81, 16), (98, 7), (115, 12), (132, 6), (149, 14), (165, 7))
CRATERS = ((-15, 21, 7), (11, -25, 9), (22, 13, 5), (-25, -13, 5), (-4, -3, 3))  # (x, y, cubes across the half)
TAIL = ((R, 62), (62, 76))  # the tail's two parts
MOON = (83, 7, 6, 3.5)  # the crescent at its end: its middle x, its radius, the bite's radius and how far back the bite sits


def middle(x):
    """the middle of the slice x is in"""
    return -R + ((x + R) // SL) * SL + SL / 2


SEAT = (0, HU + 1, 8.0)


def pose(parts, phase):
    """it flies: the wings beat, their outer halves a little late, and the tail sways behind"""
    sin = math.sin
    for tag, side in (("R", 1), ("L", -1)):
        parts["Wing" + tag].rotation_euler.x = side * math.radians(8) * sin(phase)
        parts["Tip" + tag].rotation_euler.x = side * math.radians(14) * sin(phase - 0.9)
    parts["T1"].rotation_euler.z = math.radians(5) * sin(phase - 0.6)
    parts["T2"].rotation_euler.z = math.radians(8) * sin(phase - 1.4)


def build(m):
    # the disc: a lens, a slice to every two cubes; all in one part first
    body = m.part("Body", (0, 0, 0), None)
    for x in range(-R, R):
        at = middle(x)
        for j in range(-R, R + 1):
            r = math.hypot(at, j)
            if r > R + 0.3:
                continue
            full = max(1 - (r / R) ** 2, 0.0)
            lit = r > R - RIM
            for k in range(-1 - 2 * round(HD * full / 2), 1 + 2 * round(HU * full / 2)):  # terraces two cubes tall
                body.cells[(x, j, k)] = "glow" if lit else "hide" if k >= 0 else "under"

    # painted from above, and carried down the step faces
    tops = {}
    for (i, j, k) in body.cells:
        tops[(i, j)] = max(tops.get((i, j), -99), k)

    def paint(cells, colour):
        for (i, j) in cells:
            if (i, j) not in tops or body.cells[(i, j, tops[(i, j)])] == "glow":
                continue
            k = tops[(i, j)]
            body.cells[(i, j, k)] = colour
            while k > 0:
                k -= 1
                if all(c in body.cells for c in ((i, j + (1 if j > 0 else -1), k), (i - 1, j, k), (i + 1, j, k))):
                    break
                body.cells[(i, j, k)] = colour

    # craters, flush: a ring each, as on the moon
    for cx, cy, cr in CRATERS:
        paint({(i, j) for i in range(cx - cr - 2, cx + cr + 2) for j in range(cy - cr - 2, cy + cr + 3)
               if abs(math.hypot(i + 0.5 - cx, j - cy) - cr) <= 0.75}, "navy")

    # the corona: rays of light out of the rim, a cube thick, each a point
    for deg, length in RAYS:
        a = math.radians(deg)
        ux, uy = -math.cos(a), math.sin(a)
        for i in range(-R - 14, R + 14):
            for j in range(0, R + 14):
                px, py = i + 0.5, j
                out = px * ux + py * uy - (R - 1)
                off = abs(-px * uy + py * ux)
                if 0 < out <= length + 1 and off <= 0.6 + 2.2 * (1 - out / (length + 1)) and (i, j, 0) not in body.cells:
                    body.cells[(i, j, 0)] = "veil"
                    body.cells[(i, -j, 0)] = "veil"

    # the face: a mouth where the rim breaks, two lit eyes over it, two navy horns with lit tips
    body.carve(-R, -R + 4, -5, 6, -1, 1)
    body.paint(-R + 4, -R + 5, -5, 6, -1, 1, "navy")
    for j in (-9, -8, -7, -6, 6, 7, 8, 9):  # each eye: four columns of the second terrace's front, two cubes tall
        front = min(i for (i, jj, k) in body.cells if jj == j and k == 4)
        for k in (3, 4):
            body.cells[(front, j, k)] = "glow"
    body.pair(-R - 5, -R + 4, 7, 12, -1, 2, "navy")
    body.pair(-R - 10, -R - 5, 8, 11, -1, 1, "navy")
    body.pair(-R - 13, -R - 10, 9, 11, -1, 1, "glow")

    # a root for the tail to stand in
    body.sym(R - 6, R, 2, -2, 2, "hide")
    body.paint_sym(R - 6, R, 2, -2, 0, "under")

    # the wings: each side's cubes go to a wing and a tip, which reach a column into the piece they hang from
    wings, tips = {}, {}
    for tag, side in (("R", 1), ("L", -1)):
        wings[side] = m.part("Wing" + tag, (0, side * (J1 + 0.5), 1), "Body")
        tips[side] = m.part("Tip" + tag, (0, side * (J2 + 0.5), 1), "Wing" + tag)
    for c in list(body.cells):
        side = 1 if c[1] > 0 else -1
        if abs(c[1]) > J2:
            tips[side].cells[c] = body.cells.pop(c)
        elif abs(c[1]) > J1:
            wings[side].cells[c] = body.cells.pop(c)
    for side in (1, -1):
        for child, parent, at in ((wings[side], body, J1 + 1), (tips[side], wings[side], J2 + 1)):
            col = side * (at - 1)
            for (i, j, k) in list(child.cells):
                if j == side * at and all(c in parent.cells and c2 in child.cells for c, c2 in (
                        ((i, col, k - 1), (i, j, k - 1)), ((i, col, k + 1), (i, j, k + 1)),
                        ((i - 1, col, k), (i - 1, j, k)), ((i + 1, col, k), (i + 1, j, k)))):
                    child.cells[(i, col, k)] = "under"

    # the tail: thin and navy, in two parts, a crescent of light at its end
    last = "Body"
    for name, (x0, x1) in zip(("T1", "T2"), TAIL):
        tail = m.part(name, (x0, 0, 0), last)
        tail.sym(x0 - 1, x0, 0, 0, 1, "navy")
        tail.sym(x0, x1, 1, -1, 2, "navy")
        last = name
    cx, rad, bite, back = MOON
    for i in range(cx - rad - 1, cx + rad + 1):
        for k in range(-rad - 1, rad + 1):
            if math.hypot(i + 0.5 - cx, k) <= rad and math.hypot(i + 0.5 - cx - back, k) > bite:
                tail.sym(i, i + 1, 1, k, k + 1, "glow")
