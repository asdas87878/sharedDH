"""Brass Horseshoe Crab (trial): the second creature of Clockwork Deep. A horseshoe crab that is a brass clock: its
round shell is a cog (copper teeth all round the rim) with a dark clock face set flush in the dome, twelve ticks and
two hands of orange light; two lit porthole eyes; the hinged abdomen has lit furnace louvres and cog spines; the long
tail spike is a clock hand with a lit lozenge. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Brass Horseshoe Crab (trial)", "CLOCKWORK DEEP", "EPIC"
U = 0.5
PALETTE = {"shell": "#D8A53C", "under": "#6E4420", "trim": "#B5622E", "dial": "#2A1A14", "maw": "#1C1210", "glow": "#FF6A14"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["shell", "shell+"]}]
FRAME, ORTHO = 6.2, 82.0
HEAD = (-44, 5)

X0, XA, XT, X1 = -54, -6, 24, 82  # the shell's front, the abdomen's, the tail spike's, the tip
R = 30  # the shell's half width
# (x, cubes out, the underside's depth, the top's height)
ABDOMEN = ((XA, 19, 3, 14), (6, 17, 3, 12), (18, 12, 2, 8), (XT, 8, 2, 5))
TELSON = ((XT, 4, 1, 5), (42, 3, 1, 4), (48, 3, 1, 3), (54, 6, 1, 3), (60, 3, 1, 2), (70, 2, 1, 2), (X1, 1, 0, 1))
PIECES = (("Body", X0), ("Abdomen", XA), ("T1", XT), ("T2", 52))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [3, 5, 7], "phaseStep": 0.7, "headCounter": 1}
DIAL = (-28, 17.2)  # the clock face: its middle, how far its rim reaches
EYES = (-43, 18)
SEAT_X = -24


def row(x):
    """slice x: (cubes out, the underside's depth, the top's height). A slice to every two cubes"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    if at < XA:  # the shell: half a disc in front, straight sides behind, a dome over it
        f = max(-24 - at, 0.0) / R
        n = R * math.sqrt(1 - f * f) if f else vl.between(((-24, R), (XA, 28)), at, 1)
        ht = 20 * (1 - (f * 0.97) ** 2) ** 0.6 if f else vl.between(((-24, 20), (XA, 15)), at, 1)
        return (round(n), 3 if at > -46 else 2, max(round(ht), 3))
    keys = ABDOMEN if at < XT else TELSON
    return tuple(round(vl.between(keys, at, k)) for k in (1, 2, 3))


SHAPE = {x: row(x) for x in range(X0, X1)}
ROWS = {x: (n, -hb, ht) for x, (n, hb, ht) in SHAPE.items()}  # (cubes out, bottom, top), as the helpers read a body


def dome(n, h, power):
    """the corners of half a boulder n cubes out and h tall: steps from its far edge in, two rows a step when it is tall"""
    q, out = (1 if h < 6 else 2), []
    for i in range(0, h, q):
        rows = min(q, h - i)
        inset = round(n - n * max(1 - ((h - i - rows / 2) / h) ** power, 0.0) ** (1 / power))
        if inset >= 1:
            out.append((inset, rows))
    return out


SEAT = (SEAT_X, ROWS[SEAT_X][2], 12.0)


def build(m):
    # the shell, the abdomen and the tail spike: domes, a slice to every two cubes
    parts, starts_at = {}, dict((x, name) for name, x in PIECES)
    for x in sorted(SHAPE):
        n, hb, ht = SHAPE[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, 1), list(parts)[-1] if parts else None)
        seg.hull(x, x + 1, n, -hb, ht, "shell", dome(n, ht, 2.4), dome(n, hb, 2.0))
    whole = list(parts.values())
    body, abdomen = parts["Body"], parts["Abdomen"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    # each part reaches one slice into the part in front: the cubes that lie a cube inside both sections
    for name, x in PIECES[1:]:
        front, seg = part_at(x - 1), parts[name]
        a = {(j, k) for (i, j, k) in front.cells if i == x - 1}
        b = {(j, k) for (i, j, k) in seg.cells if i == x}
        for j, k in a & b:
            if all((j + dj, k + dk) in a and (j + dj, k + dk) in b for dj in (-1, 0, 1) for dk in (-1, 0, 1)):
                seg.cells[(x - 1, j, k)] = "shell-"

    # the horns that trail from the shell's back corners
    for x in range(XA, XA + 15):
        t = (x - XA) / 15
        out = 28 - round(2 * t)
        body.pair(x, x + 1, out - round(7 * (1 - t)), out + 1, 0, 2 + round(5 * (1 - t)), "shell")

    for part in whole:  # a dark underside, and the first rows above it a tone darker
        for c, was in list(part.cells.items()):
            if was == "shell" and c[2] < 2:
                part.cells[c] = "under" if c[2] < 0 else "shell-"

    # the cog: copper teeth round the shell's rim, and square spines down the abdomen's sides
    foot = {(i, j) for i in range(X0, XA) for j in range(-SHAPE[i][0], SHAPE[i][0] + 1)}
    for i in range(X0 - 2, XA - 2):
        for j in range(-R - 2, R + 3):
            if (i, j) in foot or not any((i + a, j + b) in foot for a in (-2, -1, 0, 1, 2) for b in (-2, -1, 0, 1, 2)):
                continue
            if int((math.degrees(math.atan2(abs(j), i + 24)) + 3.75) // 7.5) % 2 == 0:
                for k in (0, 1):
                    body.cells[(i, j, k)] = "trim"
    for x in range(0, XT):
        n = SHAPE[x][0]
        for j in range(n + 1, n + 2 + x % 6 if x % 6 < 3 else 0):
            for k in (0, 1):
                abdomen.cells[(x, j, k)] = abdomen.cells[(x, -j, k)] = "trim"

    tops = {}
    for part in whole:
        for (i, j, k) in part.cells:
            tops[(i, j)] = max(tops.get((i, j), -99), k)

    def paint(cells, colour, down=True):
        """colour the top cube of these columns; down: and the cubes under it that show on the face of a step"""
        for (i, j) in cells:
            if (i, j) not in tops or i < X0:
                continue
            part, k = part_at(i), tops[(i, j)]
            if (i, j, k) not in part.cells:
                continue
            part.cells[(i, j, k)] = colour
            while down and k > 2:
                k -= 1
                if all(c in part.cells for c in ((i, j + (1 if j > 0 else -1), k), (i - 1, j, k), (i + 1, j, k))):
                    break
                part.cells[(i, j, k)] = colour

    # the clock face in the dome: a copper rim, a dark face, twelve ticks and two hands of light, a brass hub
    cx, rim = DIAL
    near = [(a, b, math.hypot(a, b)) for a in range(-18, 19) for b in range(-18, 19)]
    paint({(cx + a, b) for a, b, r in near if r <= rim}, "trim")
    paint({(cx + a, b) for a, b, r in near if r <= rim - 2}, "dial")
    lit = set()
    for a, b, r in near:
        for tick in range(12):
            ux, uy = math.cos(math.radians(30 * tick)), math.sin(math.radians(30 * tick))
            if 11.0 <= a * ux + b * uy <= 14.2 and abs(a * uy - b * ux) <= (1.3 if tick % 3 == 0 else 0.7):
                lit.add((cx + a, b))
        for angle, reach, half in ((150, 8.0, 1.3), (282, 12.0, 0.8)):
            ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
            if 0 <= a * ux + b * uy <= reach and abs(a * uy - b * ux) <= half:
                lit.add((cx + a, b))
    paint(lit, "glow")
    paint({(cx + a, b) for a, b, r in near if r <= 2.3}, "shell")

    # the eyes: a lit porthole in a dark ring on each shoulder
    for side in (1, -1):  # a lens that follows the dome, two cubes proud of it
        for i, j, r in [(EYES[0] + a, side * EYES[1] + b, r) for a, b, r in near if r <= 4.3]:
            for k in (tops[(i, j)] + 1, tops[(i, j)] + 2):
                body.cells[(i, j, k)] = "glow" if r <= 2.9 and k == tops[(i, j)] + 2 else "dial"
    # rivets round the clock face
    paint({(cx + round(21 * math.cos(math.radians(t))), round(21 * math.sin(math.radians(t)))) for t in range(15, 360, 30)}, "trim", down=False)

    # the face: a dark grille in the shell's front with slots of light
    for (i, j, k) in [c for c in body.cells if c[0] in (X0, X0 + 1) and (c[0] - 1, c[1], c[2]) not in body.cells]:
        if abs(j) <= 6 and 2 <= k <= 4:
            body.cells[(i, j, k)] = "glow" if j % 3 == 0 and k < 4 else "dial"

    # the abdomen: a dark hinge, four lit louvres; the tail spike: a lit lozenge, a line of light to its tip
    paint({(x, j) for x in (XA, XA + 1) for j in range(-19, 20)}, "dial")
    for x in (3, 9, 15, 21):
        n = SHAPE[x][0]
        paint({(x + d, j) for d in (0, 1) for j in range(-(n - 3), n - 2)}, "glow")
    paint({(55 + a, b) for a in range(-4, 5) for b in range(-4, 5) if abs(a) + abs(b) <= 4}, "dial")
    paint({(55 + a, b) for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) <= 2}, "glow")
    paint({(x, 0) for x in range(27, 48) if x % 6 < 4} | {(x, 0) for x in range(62, X1 - 2)}, "glow")
