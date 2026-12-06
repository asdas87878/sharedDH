"""Veilwyrm (trial): a long wyrm of glass, head and all. The body is see-through: plates of glass, each a cross of two
prisms, with a ring of light between every two, a line of light down the back and the flanks, a dark cord down the
middle and organs hung on it (a glowing heart, amber sacs, violet blocks, then a bead of light in every plate). The
glass is purple at the head and turns step by step to pale blue down the body (real colours, a step to a plate). It
rises in one even arch and comes down to a glowing leaf of a tail. The head is a wedge of purple glass with a glowing
brain and the cord inside it, a crown of seven red eyes in dark sockets, lines of light swept back over it, a crest on
the nape, fangs under the snout, two dark toothed mandibles that open sideways, a red throat; and a long scythe of a
blade out of each side: a dark spar that curves back, purple glass behind it.
Structure after the user's picture (work/voxel/ref/ghost-glass-leviathan.jpg, fan art of another game's animal): only
the ideas (a bladed head, many eyes, a split mouth, a long clear body); the head, the eyes, the mouth, the blades, the
body's make, the tail and the colours are ours. Helpers: tools/blender/voxel_lib.py. CLEAR: the kit's glass colours."""
import math

import voxel_lib as vl

NAME, ZONE, RARITY = "Veilwyrm (trial)", "NEW LANDS", "MYTHIC"
U = 0.5
STEPS = 8  # the glass, from the head's purple (veil) to the tail's pale blue: g0 .. g7, a real colour each
VEIL, PALE = (0x9B, 0x5C, 0xF0), (0x4F, 0xC3, 0xF7)
PALETTE = {"veil": "#%02X%02X%02X" % VEIL, "mask": "#1C2A78", "ink": "#0C1238", "rib": "#D8FFFA", "eye": "#FF4D6D",
           "heart": "#FF4D6D", "sac": "#FFB347", "gut": "#7A45C8", "cord": "#2C3E9E", "tooth": "#F2F0E0"}
for _i in range(STEPS):
    PALETTE[f"g{_i}"] = "#%02X%02X%02X" % tuple(round(a + (b - a) * (_i + 1) / STEPS) for a, b in zip(VEIL, PALE))
GLOW = {"rib": 0.8, "eye": 1.3, "heart": 1.0, "sac": 0.7}
CLEAR = dict({"veil": 0.45}, **{f"g{_i}": 0.5 for _i in range(STEPS)})
SHADE = 0.6  # the darker tone ("name-"): the glass of the underside
TEXTURES = []
FRAME, ORTHO = 7.4, 108.0

MID, CAP, DEPTH = 0.55, 0.62, 0.42  # the body's cross: a wide prism MID of its depth, a tall one CAP of its width
COUNT = 20
W = tuple(round(4.0 + 18.0 * (1 - k / (COUNT - 1)) ** 1.1, 1) for k in range(COUNT))
B_L, B_W, B_P = vl.links(18.0, W, 0.5, 0.14)
BENDS = ((0, -6), (26, 0), (70, 72), (118, -40), (142, -18), (163, 22))  # (how far along, heading): even arcs between


def path(start, lengths, bends):
    """the body's line in the side view: each stretch heads where `bends` says at its middle"""
    pts, d = [(start[0], 0.0, start[1])], 0.0
    for length in lengths:
        h = math.radians(vl.between(bends, d + length / 2, 1))
        d += length
        pts.append((pts[-1][0] + length * math.cos(h), 0.0, pts[-1][2] + length * math.sin(h)))
    return pts


B_PTS = path((-29, 0), B_L, BENDS)
B_IN = ["Body" if n == "T1" else n for n in vl.names("T", B_P)]
TAIL = list(dict.fromkeys(B_IN))[1:]
SEAT_X = -18
SEAT = (SEAT_X, B_PTS[0][2] + (SEAT_X - B_PTS[0][0]) * (B_PTS[1][2] - B_PTS[0][2]) / (B_PTS[1][0] - B_PTS[0][0]) + DEPTH * W[0],
        CAP * W[0] / 2)

# the mask: (x: cubes out, bottom, top), snout to nape
HEAD_KEYS = ((-65, 5, -3, 2), (-58, 9, -4, 4), (-49, 14, -5, 6), (-41, 17, -6, 8), (-33, 15, -8, 10), (-26, 12, -10, 10))
EYES = {(x + dx, y + dy) for x, y in ((-56, 0), (-60, 4), (-54, 8), (-48, 12)) for dx in (0, 1) for dy in (0, 1)}
SOCKETS = {(x + dx, y + dy) for x, y in EYES for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
BROW = vl.stroke([(-51, 4), (-45, 9), (-37, 11), (-28, 8)])


def pose(parts, phase):
    """a wave runs down the glass body to the tail; the head rides against it, the blades flex, the mandibles open and
    close, the fins stroke"""
    sin = math.sin
    for k, name in enumerate(TAIL):
        parts[name].rotation_euler.y = math.radians(0.5 + 0.03 * k) * sin(phase - 0.4 * k)
    parts["Head"].rotation_euler.y = math.radians(1.5) * sin(phase + 2.4)
    for tag, side in (("R", 1), ("L", -1)):
        parts["Blade" + tag].rotation_euler.x = side * math.radians(4) * sin(phase - 0.8)
        parts["Jaw" + tag].rotation_euler.z = -side * math.radians(7) * (0.5 + 0.5 * sin(phase + 1.0))
        parts["Fin" + tag].rotation_euler.x = side * math.radians(9) * sin(phase - 1.6)


def glass(s):
    """a stretch's glass: purple by the head, a step paler every plate or two, pale blue from the middle of the body on"""
    return f"g{min(STEPS - 1, round((STEPS - 1) * ((s.i + 1) // 2) / 11))}"


def section(s):
    """a stretch of the body: a plate is a cross of two glass prisms (the tall one a little short, so no two ends share
    a plane); a collar is the same cross, smaller, of light, each prism ending inside the plate's"""
    hw, ht = s.hw, s.ht
    if s.plate:
        s.prism(-hw, hw, -MID * ht, MID * ht, glass(s))
        s.prism(-CAP * hw, CAP * hw, -ht, ht, glass(s), 0.2)
    else:
        sm = min(s.small, 0.12 * hw)  # a thin tail's ring stays clear of the plates' faces before it
        s.prism(sm - hw, hw - sm, sm - MID * ht, MID * ht - sm, "rib", -s.into, -s.reach)
        s.prism(sm - CAP * hw, CAP * hw - sm, sm - ht, ht - sm, "rib", -s.into - 0.35, -s.reach - 0.35)


def dress(s, last=False):
    """a plate's cord, the lines of light on its back and flanks, its darker underside: thin strips, half sunk"""
    hw, ht, v = s.hw, s.ht, s.top
    c = min(0.5, 0.3 * MID * ht)
    if not last:  # the last plate holds the tail's spines instead
        s.prism(-c, c, -c, c, "cord", 0.5)
    f, short = min(0.4, 0.35 * MID * ht), min(0.6, 0.25 * s.length)
    s.prism(hw - 0.15, hw + 0.15, -f, f, "rib", short)
    s.prism(-hw - 0.15, 0.15 - hw, -f, f, "rib", short)
    d = min(0.35, 0.3 * CAP * hw)
    lo, hi = sorted((v * (ht - 0.15), v * (ht + 0.15)))
    if not last:
        s.prism(-d, d, lo, hi, "rib", short)
    lo, hi = sorted((-v * (ht - 0.15), -v * (ht + 0.15)))
    s.prism(0.5 - CAP * hw, CAP * hw - 0.5, lo, hi, glass(s) + "-", short)


def organ(s, u, side, t, size, colour, twist):
    """a block inside a plate: its middle u along the stretch, `side` across and t up from the line; size: (long, wide,
    deep); turned `twist` degrees about the body's line. It must lie wholly inside the tall prism"""
    c = vl.add(vl.add(vl.add(s.p0, vl.mul(s.along, u)), vl.mul(s.side, side)), vl.mul(s.thin, t * s.top))
    half = vl.mul(s.along, size[0] / 2)
    vl.turned(s.part, vl.sub(c, half), vl.add(c, half), size[1], size[2], colour, twist=twist, flat="z")


def ridge(part, base, up, lean, size, thick, colour, tip):
    """a swept plate standing out of a piece, with a point: its base lies inside the piece"""
    end = vl.add(base, vl.add(vl.mul(up, 2.6 * size), vl.mul(lean, 1.6 * size)))
    part.beam(base, end, 1.5 * size, thick, colour, flat="y")
    _, along, wide, thin = vl.axes(base, end, "y")
    vl.point(part, vl.sub(end, vl.mul(along, 0.35)), along, wide, thin, 0.6 * size, thick / 2 - 0.15, vl.add(end, vl.mul(along, 1.5 * size)), tip)


def fangs(part, p0, p1, thick, teeth, way=1, size=0.6):
    """teeth in a row out of the top (way 1) or the underside (-1) of a beam from p0 to p1: ((how far along, how long), ...)"""
    _, along, w, t = vl.axes(p0, p1, "z")
    for u, long in teeth:
        c = vl.add(vl.add(p0, vl.mul(along, u)), vl.mul(t, way * (thick / 2 - 0.4)))
        flat = (along, w) if way > 0 else (w, along)
        vl.point(part, c, None, flat[0], flat[1], size, size, vl.add(vl.add(c, vl.mul(t, way * (long + 0.4))), vl.mul(along, 0.3)), "tooth")


def limb(part, pts, sizes, colour):
    """a bent limb of beams lying flat, each starting inside the last. Returns every beam's (start, end)"""
    p, out = pts[0], []
    for q, (wide, thick) in zip(pts[1:], sizes):
        part.beam(p, q, wide, thick, colour, flat="z")
        out.append((p, q))
        p = vl.sub(q, vl.mul(vl.unit(vl.sub(q, p)), 0.8))
    return out


def blade(part, pts, sizes, depths, tip):
    """a scythe of a blade: a dark spar that curves back, a line of light along it, glass behind it (a plate to each
    piece of the spar, its front edge inside the spar), a point on its end"""
    p = pts[0]
    for k, (q, (wide, thick)) in enumerate(zip(pts[1:], sizes)):
        length, along, w, t = vl.axes(p, q, "z")
        back = w if w[0] > 0 else vl.mul(w, -1)
        part.beam(p, q, wide, thick, "mask", flat="z")
        vl.box(part, vl.add(p, vl.mul(along, 1.2 if k else 6.0)), vl.sub(q, vl.mul(along, 1.0)), back, t, -0.3, 0.3, thick / 2 - 0.15, thick / 2 + 0.15, "rib")
        d0, d1 = depths[k], depths[k + 1]
        vl.slab(part, p, along, back, t, ((1.0 if k else 5.0, -0.2), (length - 0.5, -0.2), (length - 0.5, d1), (1.0 if k else 5.0, d0)), 0.6, "veil")
        end = (p, q, along, w, t, wide, thick)
        p = vl.sub(q, vl.mul(along, 0.8))
    p, q, along, w, t, wide, thick = end
    vl.point(part, vl.sub(q, vl.mul(along, 0.35)), along, w, t, wide / 2 - 0.2, thick / 2 - 0.2, tip, "rib")


def fin(part, origin, out, back, outline, light):
    """a glass paddle: a shaped plate whose root edge lies inside the body, a line of light on both faces"""
    out, back = vl.unit(out), vl.unit(back)
    thin = vl.unit(vl.cross(out, back))
    vl.slab(part, origin, out, back, thin, outline, 0.6, "g0")
    a, b = (vl.add(vl.add(origin, vl.mul(out, x)), vl.mul(back, y)) for x, y in light)
    along = vl.unit(vl.sub(b, a))
    side = vl.cross(thin, along)
    for sign in (1, -1):
        vl.box(part, a, b, side, thin, -0.3, 0.3, sign * 0.3 - 0.15, sign * 0.3 + 0.15, "rib")


def build(m):
    # the glass body: plates and rings of light along the line, the first plate the root
    parts, body = vl.chain(m, B_PTS, B_W, B_IN, B_P, None, "g0", depth=DEPTH, step=0.45, section=section)
    plates = [s for s in body if s.plate]
    for s in plates:
        dress(s, s is plates[-1])
    # the organs, hung round the cord in the first plates
    organ(plates[0], 8.0, 0.0, -3.0, (6.0, 5.6, 5.6), "heart", 25)
    for side in (1, -1):
        organ(plates[0], 14.0, side * 3.4, 3.4, (4.0, 3.2, 3.2), "sac", side * 20)
    organ(plates[1], 3.6, 0.0, -3.2, (5.0, 4.4, 3.6), "gut", -15)
    organ(plates[1], 8.0, 0.0, 3.4, (3.0, 2.8, 2.8), "sac", 30)
    organ(plates[2], 5.0, 0.0, -2.8, (4.2, 3.6, 3.0), "gut", 20)
    organ(plates[3], 3.2, 0.0, 2.8, (2.8, 2.4, 2.4), "sac", -25)
    organ(plates[3], 7.0, 0.0, -2.6, (3.4, 2.8, 2.4), "gut", 12)
    organ(plates[4], 4.5, 0.0, -2.2, (2.6, 2.2, 2.0), "gut", -20)
    for s in plates[5:16]:
        b = min(2.0, 0.45 * MID * s.ht * 2)
        organ(s, s.length / 2, 0.0, 0.0, (b, b, b), "sac", 45)
    # the tail: a leaf of light, glass between its spines
    s = plates[-1]
    root = vl.sub(s.p1, vl.mul(s.along, 0.9))
    h = math.atan2(s.along[2], s.along[0])
    tips = [vl.add(root, (r * math.cos(h + math.radians(a)), 0.0, r * math.sin(h + math.radians(a))))
            for a, r in ((64, 12.0), (33, 18.0), (0, 22.0), (-33, 18.0), (-64, 12.0))]
    vl.fan(s.part, root, tips, "rib", f"g{STEPS - 1}", wide=1.0, thick=0.64, flat="y", reach=0.9, dip=0.66)

    # the head: a wedge of purple glass, darker underneath; inside it the cord and a glowing brain
    head = m.part("Head", (-29, 0, 0), "Body")
    rows = vl.outline(HEAD_KEYS)
    for x, (n, bot, top) in rows.items():
        cut = vl.steps_for(n)
        head.hull(x, x + 1, n, bot, top, "veil", cut, cut)
    for (i, j, k) in list(head.cells):
        if k < -1:
            head.cells[(i, j, k)] = "heart" if -56 <= i <= -46 and abs(j) <= 3 and k == rows[i][1] else "veil-"
    vl.stamp([head], BROW, "rib", top=True, on="veil")
    vl.stamp([head], SOCKETS, "ink", top=True, on="veil")
    vl.stamp([head], EYES, "eye", top=True, on="ink")
    head.beam((-27.0, 0.0, 0.4), (-51.0, 0.0, 1.6), 0.7, 0.7, "cord", flat="z")
    vl.turned(head, (-48.0, 0.0, 1.2), (-41.0, 0.0, 2.6), 6.4, 4.6, "sac", twist=8)
    for side in (1, -1):
        vl.turned(head, (-40.5, side * 3.6, 2.2), (-35.5, side * 4.4, 3.6), 3.4, 3.0, "sac", twist=side * 24)
    for x, size in ((-42, 2.4), (-36, 2.0), (-30, 1.5)):
        ridge(head, (x, 0.0, rows[x][2] - 1.3), (0.0, 0.0, 1.0), (1.0, 0.0, 0.0), size, 1.0 + 0.3 * size, "veil-", "rib")
    for x, y, long in ((-64, 3, 4.8), (-61, 5, 3.6), (-58, 7, 4.4), (-55, 8, 3.2), (-52, 10, 3.8), (-49, 11, 2.8)):
        z = min(k for (a, b, k) in head.cells if a == x and b == y)
        head.tooth(x + 0.5, y, z + 0.35, 0.9, long, "tooth", lean=(-0.5, 0.0))
    for tag, side in (("R", 1), ("L", -1)):
        # a mandible: out, forward and down, then hooked in; teeth along its top
        jaw = m.part("Jaw" + tag, (-38, side * 6, -4), "Head")
        beams = limb(jaw, [(-38, side * 6.0, -4.0), (-48, side * 12.0, -11.5), (-60, side * 10.5, -12.5), (-69, side * 4.0, -8.5)],
                     ((3.8, 3.2), (3.3, 2.8), (2.7, 2.3)), "ink")
        fangs(jaw, *beams[1], 2.8, ((3.4, 2.4), (6.6, 3.4), (9.6, 2.6)), size=0.85)
        p, q = beams[2]
        fangs(jaw, p, q, 2.3, ((3.2, 3.0), (6.2, 2.2), (9.0, 2.6)), size=0.75)
        _, along, w, t = vl.axes(p, q, "z")
        vl.point(jaw, vl.sub(q, vl.mul(along, 0.35)), along, w, t, 1.1, 0.9, (-72.0, side * 1.5, -7.5), "tooth")
        # a blade out of the brow
        arm = m.part("Blade" + tag, (-44, side * 12, 2), "Head")
        blade(arm, [(-44, side * 12, 2.0), (-43, side * 26, 3.0), (-38.5, side * 39, 2.0), (-30, side * 49, -1.0)],
              ((4.4, 2.6), (3.4, 2.0), (2.5, 1.5)), (13.0, 12.0, 9.0, 4.0), (-22.0, side * 54.5, -3.5))
        # a glass paddle on the first plate
        flip = m.part("Fin" + tag, (-17, side * 9, -1.5), "Body")
        fin(flip, (-17, side * 9.0, -1.5), (0.0, side * 1.0, -0.25), (1.0, 0.0, 0.0),
            ((0, -3.5), (4, -4), (21, 3), (27, 11), (24, 13), (7, 7.3), (0, 4)), ((3.5, -1.4), (22.0, 7.5)))
