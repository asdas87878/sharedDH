"""Gut Lamprey (trial): the first fish of Inside the Beast. A long round eel of ink blue that lives in the beast's gut:
a flared hood round a sucker mouth, a funnel of three rings of fangs down to a throat lit bile yellow, a ring of light
for an eye, seven lit gill pores in a row, a dashed line of light down the flank, dark saddles and a crest of bone spikes over the
back, two ribbon fins that run round the tail's tip. The hood is held up and the body dips and rises behind it. Our own design from the name on the user's card.
Helpers: tools/blender/voxel_lib.py."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Gut Lamprey (trial)", "INSIDE THE BEAST", "RARE"
U = 0.5
PALETTE = {"hide": "#2B3A67", "under": "#1B2443", "lip": "#F29C8E", "gum": "#A3283B", "maw": "#3B0B18", "fin": "#6C4BA6",
           "tooth": "#F6EBCB", "glow": "#C9FF3B"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide", "hide+"]}]
FRAME, ORTHO = 6.6, 96.0

X0 = -85  # the hood's rim
N_KEYS = ((X0, 14), (X0 + 3, 14), (-73, 8), (-45, 11), (0, 10), (35, 7), (62, 4), (85, 1))  # cubes out
H_KEYS = ((X0, 14), (X0 + 3, 14), (-73, 8), (-45, 11), (0, 10), (35, 8), (62, 6), (85, 4))  # half the height
WAVE = ((X0, 5), (-70, 5), (-30, -3), (40, 3), (85, 1))  # the middle line's height: the hood held up, a dip, a rise


def wave(x):
    """the middle line's height at x: it eases from each height of WAVE to the next, so the curve is even"""
    for (xa, za), (xb, zb) in zip(WAVE, WAVE[1:]):
        if x <= xb:
            t = min(max((x - xa) / (xb - xa), 0.0), 1.0)
            return za + (zb - za) * (1 - math.cos(math.pi * t)) / 2
    return WAVE[-1][1]


def row(x):
    """slice x: (cubes out, bottom, top). A slice to every two cubes: half the steps, half the triangles"""
    at = X0 + ((x - X0) // 2) * 2 + 1.0
    n, h, z = round(vl.between(N_KEYS, at, 1)), round(vl.between(H_KEYS, at, 1)), round(wave(at))
    return (n, z - h, z + h + 1)


ROWS = {x: row(x) for x in range(X0, 85)}
PIECES = (("Head", X0), ("B1", -20), ("B2", -5), ("B3", 10), ("B4", 25), ("B5", 40), ("B6", 54), ("B7", 66), ("B8", 76))
SWIM = {"chain": [name for name, _ in PIECES], "amplitudes": [1.5, 2.5, 3.5, 5, 6.5, 8, 10, 12], "phaseStep": 0.7,
        "headCounter": 2}
FUNNEL = (12, 12, 10, 10, 8, 8, 6, 6, 4, 4)  # the mouth's radius, slice by slice in from the rim; the throat behind is lit
# fangs: slices in, radius, count, base, length
RINGS = ((2, 11.0, 18, 1.6, 4.6), (4, 9.0, 14, 1.6, 3.8), (6, 7.0, 10, 1.6, 3.2), (8, 5.0, 6, 1.6, 2.6))
PORES = (-66, -62, -58, -54, -50, -46, -42)
SPIKES = ((-63.5, 5.0), (-57.5, 6.0), (-51.5, 6.0), (-45.5, 5.0), (-15.5, 5.0), (-9.5, 4.4), (-2.5, 3.8))  # the crest: x, length
SEAT_X = -30


def mid(x):
    """the middle row of slice x"""
    return (ROWS[x][1] + ROWS[x][2] - 1) // 2


def steps(n):
    """a round section: the corners of a slice n cubes out, a step to every row (every two rows on the big slices)"""
    q, out = (1 if n < 8 else 2), []
    for i in range(0, n, q):
        rows = min(q, n - i)
        inset = round(n - math.sqrt(n * n - (n - i - rows / 2) ** 2))
        if inset >= 1:
            out.append((inset, rows))
    return out or [(1, 1)]


CUTS = {x: steps(ROWS[x][0]) for x in ROWS}
MZ = mid(X0)  # the mouth's middle
SEAT = (SEAT_X, ROWS[SEAT_X][2], ROWS[SEAT_X][0] - CUTS[SEAT_X][0][0] + 0.5)


def radius(j, k):
    """how far a cube is from the mouth's middle line"""
    return math.hypot(j, k - MZ)


def fangs(head, xface, r, count, size, length):
    """a ring of fangs on the step of the funnel at slice xface: each stands on four whole cubes and points out of the
    mouth, leaning to the middle"""
    used, h = set(), size / 2
    for i in range(count // 2):
        a = -math.pi / 2 + (i + 0.5) * math.pi / (count // 2)
        want = (r * math.cos(a), MZ + 0.5 + r * math.sin(a))
        best = None
        for j in range(1, 16):
            for k in range(MZ - 15, MZ + 17):
                block = ((j, k - 1), (j, k), (j + 1, k - 1), (j + 1, k))
                if all((xface, bj, bk) in head.cells and (xface - 1, bj, bk) not in head.cells for bj, bk in block):
                    d = math.hypot(j + 0.5 - want[0], k - want[1])
                    if d < 1.6 and (j, k) not in used and (best is None or d < best[0]):
                        best = (d, j, k)
        if best is None:
            continue
        _, j, k = best
        used.add((j, k))
        y, z, x = j + 0.5, float(k), xface + 0.35
        base = [(x, y - h, z - h), (x, y + h, z - h), (x, y + h, z + h), (x, y - h, z + h)]
        head.spike(base, (xface - length, y * 0.84, MZ + 0.5 + (z - MZ - 0.5) * 0.84), "tooth", mirror=True)


def build(m):
    # the body: a round slice to every two cubes, in nine parts; each reaches a slice into the one in front
    parts, prev, starts_at = {}, None, dict((x, name) for name, x in PIECES)
    for x in sorted(ROWS):
        n, bot, top = ROWS[x]
        if x in starts_at:
            seg = parts[starts_at[x]] = m.part(starts_at[x], (x, 0, mid(x)), list(parts)[-1] if parts else None)
            if prev:
                fn, fbot, ftop, fcut = prev
                clear = max(sum(rows for _, rows in c) for c in (CUTS[x], fcut)) + 1
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, "hide-")
        seg.hull(x, x + 1, n, bot, top, "hide", CUTS[x], CUTS[x])
        prev = (n, bot, top, CUTS[x])
    whole = list(parts.values())
    head = parts["Head"]
    starts = sorted((x, name) for name, x in PIECES)

    def part_at(x):
        return parts[[name for start, name in starts if start <= x][-1]]

    vl.belly(whole, ROWS, tuple((x, mid(min(x, 84)) - 3) for x in range(X0, 86, 2)), "hide", "under")
    # dark saddles over the back
    for part in whole:
        for (i, j, k), was in list(part.cells.items()):
            if was.startswith("hide") and i > -18 and (i + 38) % 14 < 5 and k >= ROWS[i][2] - 5 - (2 if (i + 38) % 14 in (1, 2, 3) else 0):
                part.cells[(i, j, k)] = "under"

    # the mouth: a funnel in steps down to a lit throat, the rim a pale lip
    for d, r in enumerate(FUNNEL):
        for (i, j, k) in [c for c in head.cells if c[0] == X0 + d and radius(c[1], c[2]) < r]:
            del head.cells[(i, j, k)]
    for (i, j, k) in list(head.cells):
        if i > X0 + len(FUNNEL):
            continue
        r = radius(j, k)
        if i <= X0 + 1 or (i == X0 + 2 and r >= 12.5):
            head.cells[(i, j, k)] = "lip"
        elif r < FUNNEL[max(i - X0 - 1, 0)] or (i < X0 + len(FUNNEL) and r < FUNNEL[i - X0] + 1.5):  # the funnel's own faces
            step = int((12 - r) // 2)
            head.cells[(i, j, k)] = "glow" if step >= 4 and i == X0 + len(FUNNEL) else ("gum", "gum-", "maw", "maw")[min(step, 3)]
    for d, r, count, size, length in RINGS:
        fangs(head, X0 + d, r, count, size, length)

    # the eye: a ring of light in a dark socket; the gill pores; the flank's dashes
    ex, ez = -71, mid(-71) + 2
    socket = {(ex + a, ez + b) for a in range(-3, 4) for b in range(-3, 4) if abs(a) + abs(b) < 6}
    ring = {(ex + a, ez + b) for a in range(-2, 3) for b in range(-2, 3) if max(abs(a), abs(b)) == 2 and abs(a) + abs(b) < 4}
    vl.stamp(whole, socket, "maw")
    vl.stamp(whole, ring | {(ex, ez)}, "glow")
    vl.stamp(whole, {(x + a, mid(x) + k) for x in PORES for a in (0, 1) for k in (0, 1, 2)}, "glow")
    vl.stamp(whole, {(x, mid(x) + 1) for x in range(-36, 62) if x % 8 < 3}, "glow")

    # the crest: bone spikes down the back, clear of the seat
    for x, length in SPIKES:
        z = min(ROWS[a][2] for a in range(math.floor(x - 1.1), math.floor(x + 1.1) + 1))
        part_at(math.floor(x)).tooth(x, 0.0, z - 0.35, 2.2, -length, "tooth", mirror=False, lean=(1.6, 0.0))

    # the fins: ribbons one cube thick, the second running round the tail's tip
    def fin(x, k):
        part_at(min(x, 84)).cells[(x, 0, k)] = "fin-" if x % 3 == 0 else "fin"

    for x in range(0, 35):
        for k in range(ROWS[x][2], ROWS[x][2] + round(8 * math.sin(math.pi * x / 34) ** 0.7)):
            fin(x, k)
    for x in range(40, 85):
        for k in range(ROWS[x][2], ROWS[x][2] + round(9 * ((x - 40) / 44) ** 0.6)):
            fin(x, k)
        if x >= 50:
            for k in range(ROWS[x][1] - round(6 * ((x - 50) / 34) ** 0.7), ROWS[x][1]):
                fin(x, k)
    lo, hi = ROWS[84][1] - 6, ROWS[84][2] + 8
    for t in range(10):
        cut = (t / 9) ** 1.6
        for k in range(lo + round((mid(84) - lo) * cut), hi - round((hi - mid(84) - 1) * cut) + 1):
            fin(85 + t, k)
