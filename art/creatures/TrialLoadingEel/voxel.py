"""Loading Eel (trial): a fourth fish for the Glitch Sea. An eel that is a progress bar: a head and ten segments on dark
joints, each segment a window of the area's cyan light on both flanks and on its back; the windows fill from the head
(six full, the seventh half way with a paler leading edge), the rest still dark. The last segment and the tail fin have
not loaded: they are the missing-texture check. A violet body with a darker underside, a lit square eye in a dark
socket, a long mouth with pale teeth. It swims as an eel does, a wave down twelve parts. Our own design from the name.
Helpers: tools/blender/voxel_lib.py."""
import voxel_lib as vl

NAME, ZONE, RARITY = "Loading Eel (trial)", "GLITCH SEA", "EPIC"
U = 0.5
PALETTE = {"hide": "#8A5CFF", "under": "#40288F", "maw": "#160B2E", "mid": "#35B4DC", "pink": "#FF2BE0",
           "black": "#121216", "tooth": "#F2F0FF", "fin": "#B8A0FF", "glow": "#3DF5FF"}
GLOW = {"glow": 1.2}
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["hide"]}]
FRAME, ORTHO = 8.8, 134.0
HEAD = (-96, 0)

HEAD_X, HEAD_END = -108, -74
SEGS, PITCH, GAP = 10, 16, 2  # how many segments, cubes from one to the next, of which the dark joint
N = (9, 9, 9, 9, 8, 8, 7, 6, 5, 4)  # each segment: cubes out
H = (12, 12, 12, 11, 10, 9, 8, 7, 6, 5)  # and cubes up and down from its middle row
FILL = 6.5  # how many segments have loaded
TAIL = ((2, 6, 1, 6), (6, 10, 1, 5), (10, 13, 1, 3), (13, 15, 0, 1))  # the tail fin: (from, to, cubes out, up and down)
SEAT_X = HEAD_END + GAP + 7
SEAT = (SEAT_X, H[0] + 1, 4.5)
SWIM = {"chain": ["Head"] + ["S%d" % i for i in range(SEGS)] + ["Tail"],
        "amplitudes": [1.5, 2, 2.5, 3, 4, 5, 6, 7, 8, 10, 12], "phaseStep": 0.6, "headCounter": 2}


def corner(n):
    """the corner steps of a segment n out, from its outer row in"""
    if n >= 8:
        return ((5, 1), (3, 1), (2, 1), (1, 2))
    return ((4, 1), (2, 1), (1, 2)) if n >= 7 else ((3, 1), (2, 1), (1, 1)) if n >= 5 else ((2, 1), (1, 1))


def check(i, j, k):
    """the missing texture: a check of three-cube squares, in all three directions"""
    return "pink" if ((i + 300) // 3 + (j + 301) // 3 + (k + 300) // 3) % 2 == 0 else "black"


def build(m):
    # the head: long and low, the lower jaw out in front of the upper; a dark underside
    head = m.part("Head", (HEAD_X, 0, 0.5), None)
    for a, b, n, z0, z1 in ((0, 4, 4, -9, -3), (4, 9, 6, -10, 5), (9, 16, 8, -11, 10), (16, HEAD_END - HEAD_X, 10, -13, 14)):
        head.hull(HEAD_X + a, HEAD_X + b, n, z0, z1, "hide", corner(n) if z1 - z0 > 8 else corner(4), corner(n))
        head.paint_sym(HEAD_X + a, HEAD_X + b, n, z0, z0 + sum(r for _, r in corner(n)), "under")
    # the face: a lit square eye in a dark socket, a long mouth that turns up at its end, teeth from both jaws
    ex = HEAD_X + 22
    vl.stamp([head], {(ex + a, 4 + b) for a in range(-3, 4) for b in range(-3, 4)}, "maw")
    vl.stamp([head], {(ex + a, 4 + b) for a in range(-1, 3) for b in range(-1, 3)}, "glow")
    mouth = {(x, z) for x in range(HEAD_X + 4, HEAD_X + 28) for z in (-5, -4)} | {(HEAD_X + 28, -4), (HEAD_X + 29, -3)}
    vl.stamp([head], mouth, "maw")
    vl.stamp([head], {(x, -4) for x in range(HEAD_X + 5, HEAD_X + 27, 4)}, "tooth")
    vl.stamp([head], {(x, -5) for x in range(HEAD_X + 7, HEAD_X + 27, 4)}, "tooth")
    vl.stamp([head], {(x, -3) for x in range(HEAD_X + 1, HEAD_X + 4, 2)}, "tooth")

    # the segments: each its own part, a dark joint in front of it that reaches a cube into the piece before
    last, x = "Head", HEAD_END
    for i in range(SEGS):
        n, h = N[i], H[i]
        seg = m.part("S%d" % i, (x + GAP / 2, 0, 0.5), last)
        seg.sym(x - 1, x, n - 3, -h + 4, h - 3, "maw")
        seg.sym(x, x + GAP, n - 2, -h + 3, h - 2, "maw")
        b0, b1 = x + GAP, x + PITCH
        seg.hull(b0, b1, n, -h, h + 1, "hide", corner(n), corner(n))
        seg.paint_sym(b0, b1, n, -h, -h + sum(r for _, r in corner(n)), "under")
        if i == SEGS - 1:  # not loaded yet: the missing texture
            for c in seg.cells:
                if c[0] >= b0:
                    seg.cells[c] = check(*c)
        else:  # its windows, on both flanks and on the back: lit as far as it has loaded
            full = min(max(FILL - i, 0.0), 1.0)
            w0, w1 = b0 + 2, b1 - 2
            edge = w0 + round((w1 - w0) * full)
            tall, wide = max(h - 5, 1), n - corner(n)[0][0] - 1
            for a, b, colour in ((w0, edge, "glow"), (edge, w1, "maw"), (edge - 1, edge, "mid" if 0 < full < 1 else None)):
                if a < b and colour:
                    seg.paint_pair(a, b, n, n + 1, -tall, tall + 1, colour)
                    seg.paint_sym(a, b, wide, h, h + 1, colour)
            if i:  # the crest, one long back fin cut by the joints: it fills with the window (the rider sits on the first)
                tall = 3 if h >= 10 else 2 if h >= 7 else 1
                for xx in range(b0 + 1, b1 - 1):
                    colour = "maw" if full < 1 and xx >= edge else "mid" if 0 < full < 1 and xx == edge - 1 else "glow"
                    seg.sym(xx, xx + 1, 0, h + 1, h + 1 + (tall if xx >= b0 + 4 else max(tall - 1, 1)), colour)
            if i == 0:  # two breast fins, low on the first segment
                for side in (1, -1):
                    across = vl.unit((0.0, side * 1.0, -0.45))
                    thin = vl.unit(vl.cross(across, (1.0, 0.0, 0.0)))
                    vl.slab(seg, (b0 + 2.5, side * (n - 2.0), -5.3), across, (1.0, 0.0, 0.0), thin,
                            ((0, -2), (7, -3), (16, 5), (15, 13), (6, 10), (0, 7)), 1.0, "fin")
        last, x = "S%d" % i, x + PITCH

    # the tail fin: a tall leaf in steps, the missing texture too
    tail = m.part("Tail", (x + GAP / 2, 0, 0.5), last)
    tail.sym(x - 1, x, 1, -1, 2, "maw")
    tail.sym(x, x + GAP, 2, -2, 3, "maw")
    for a, b, n, h in TAIL:
        tail.sym(x + a, x + b, n, -h, h + 1, "pink")
    for c in tail.cells:
        if c[0] >= x + GAP:
            tail.cells[c] = check(*c)
