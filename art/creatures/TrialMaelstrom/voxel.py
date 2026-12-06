"""The Maelstrom (trial, a first concept for the lands after the launch; the user's idea, 2026-12-06: a long serpent that
coils round and round down to a point, like a cone-shaped spring) for tools/blender/voxel_kit.py.
Its idea: a sea serpent that is a whirlpool. The head reaches forward off the top of the coil, and the body winds down
under it in about five turns, each smaller, to a point: a funnel. Light lives inside the funnel.
- The body is one chain of armour plates with a short, recessed collar between each two. Every piece is cut square to
  the bend at both ends, and each collar runs a little way into the plates either side, so the joints are closed
  whatever the bend.
- The neck is one even curve: it leaves the top turn along the turn's own line and swings round, the other way, in one
  arc as wide as the coil, rising steadily, until it points straight ahead. No kink anywhere; and it is in four pieces,
  so the swim bends it a little at every joint, not at one.
- The body is darkest underneath and a little lighter on top, in four flat tones that are mixed pixel by pixel where they
  meet (GRADE: in the renders only).
- Down the INSIDE of every turn runs a lit aqua strip, set into a groove in each plate, so the funnel glows from within;
  in the middle of it floats the eye of the storm, a white ball of light that lights the turns from inside.
- On the outside, every second plate carries a pale swept blade with a lit point: from above a pinwheel, from the side
  a turbine.
- The head: a long wedge with a lit mouth, a halo eye under a brow, and a fan of five pale rays behind the skull that
  frames it from the rider's side.
The rider sits on the level stretch of neck behind the head; the coil hangs behind and below.
Not from the reference picture but its structure: a long banded body, fins at intervals, a strong head. Colours, head,
fins and the cone are our own."""
import math
import os

NAME, ZONE, RARITY = "Maelstrom (trial)", "NEW LANDS", "MYTHIC"
U = 0.5
PALETTE = {"deep": "#2A3894", "ice": "#DDF3FF", "aqua": "#3DF5E6", "core": "#F4FFFF", "tooth": "#FFFFFF", "black": "#0E1020"}
SHADE = 0.8
GLOW = {"aqua": 0.9, "core": 1.0}
FLOATING = ["Eye"]
TEXTURES = [{"tile": "stud", "on": "top", "colours": ["deep"]}]
FRAME, ORTHO = 5.6, 82.0

CX, R0, H = 20.0, 19.0, 30.0  # the cone: its axis (x; y is 0), the top turn's radius, the top turn's height
W0 = 6.4  # the body's width at the neck (its depth is 0.8 of it)
SHRINK = 3.6  # how much smaller each turn's radius is than the one above
LAND, SWING = math.radians(145), math.radians(55)  # where on the top turn the neck lands (180: the front), and how far it swings
ARC = R0 * math.sin(LAND) / (1 - math.cos(SWING))  # the neck's own radius, so it ends on the middle line pointing ahead
ARC_AT = (CX + (R0 + ARC) * math.cos(LAND), (R0 + ARC) * math.sin(LAND))  # its middle: straight out from the coil's axis through the landing
SADDLE, RISE = 8.0, 10.0  # the level stretch behind the head, and how far the neck climbs from the coil to it
HX, HZ = ARC_AT[0] - SADDLE, H + RISE  # where the head joins the neck
S = 1.4  # the head's size against its first drawing
SEAT = (HX + 4.0, HZ + 0.4 * W0, 0.5 * W0)
EYE_AT = (CX, 0.0, H - 11.0)
LIGHTS = [("Eye", EYE_AT, "#8DFBFF", 300, 1.6)]
FLEX = math.radians(1200)  # how far down the coil every plate has its own joint (3.3 turns)
CRUISE = 0.75  # how far it uncoils at full speed: 1 is every joint straight, which is half uncoiled
OVERLAP, STEP = 0.3, 0.45  # a collar runs this far into the plates either side, and is this much smaller a side
FACES = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(a, k):
    return tuple(x * k for x in a)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def unit(a):
    n = math.sqrt(dot(a, a))
    return tuple(x / n for x in a)


def frame(p0, p1):
    """a box's own directions between two points: its length, along it, across it (level), through it (nearest to up)"""
    d = sub(p1, p0)
    length = math.sqrt(dot(d, d))
    along = mul(d, 1 / length)
    thin = unit(sub((0.0, 0.0, 1.0), mul(along, along[2])))
    wide = (along[1] * thin[2] - along[2] * thin[1], along[2] * thin[0] - along[0] * thin[2], along[0] * thin[1] - along[1] * thin[0])
    return length, along, wide, thin


def line():
    """the body's middle line from the head back, as plates and collars in turn: (points, each stretch's width, the piece
    it belongs to, whether it is a plate). The level saddle, the neck's one arc down onto the coil, then the coil, turn
    after turn, each smaller and closer, down to the point"""
    pts, widths, pieces, plates = [(HX, 0.0, HZ), (ARC_AT[0], 0.0, HZ)], [W0], ["N1"], [True]
    lengths = [1.8, 4.4] * 4  # the neck: a collar and a plate, four times
    done = 0.0
    for k, length in enumerate(lengths):
        done += length
        t = done / sum(lengths)
        at = -math.pi / 2 + SWING * t  # round the neck's arc, from straight ahead to the coil's own line
        ease = t * t * (3 - 2 * t)  # it leaves the saddle level and meets the coil level
        pts.append((ARC_AT[0] + ARC * math.cos(at), ARC_AT[1] + ARC * math.sin(at), HZ - RISE * ease))
        widths.append(W0)
        pieces.append(f"N{1 + k // 2}" if k else "N1")
        plates.append(k % 2 == 1)
    theta, r, z, swept = LAND, R0, H, 0.0
    while r > 1.3:
        plate = not plates[-1]
        w = max(W0 * (r / R0) ** 0.8, 0.9)
        step = min((max(1.45 * w, 2.0) if plate else max(0.5 * w, 0.9)) / r, 0.62 if plate else 0.3)
        theta, swept = theta - step, swept + step
        r -= SHRINK * step / (2 * math.pi)
        z -= (1.52 * w + 1.0) * step / (2 * math.pi)
        pts.append((CX + r * math.cos(theta), r * math.sin(theta), z))
        widths.append(w)
        if not plate:  # a new piece at a collar: every collar for the first turns (they uncoil), then every third of a turn
            if swept - step < FLEX:
                name = f"P{1 + sum(1 for n in dict.fromkeys(pieces) if n.startswith('P')):02d}"
            else:
                name = f"T{1 + int((swept - step - FLEX) / math.radians(120))}"
        pieces.append(name)
        plates.append(plate)
    return pts, widths, pieces, plates


LINE = line()
FRAMES = [frame(LINE[0][i], LINE[0][i + 1]) for i in range(len(LINE[0]) - 1)]
CHAIN = list(dict.fromkeys(LINE[2]))  # the body's pieces, head to tail


def heading(i):
    return math.atan2(FRAMES[i][1][1], FRAMES[i][1][0])


def bend(i):
    """how far the body turns, seen from above, where stretch i starts (radians; the coil turns the negative way)"""
    d = heading(i) - heading(i - 1)
    return (d + math.pi) % (2 * math.pi) - math.pi


FIRST = {name: LINE[2].index(name) for name in CHAIN}  # each piece's first stretch
FLEXED = [name for name in CHAIN if name.startswith("P")]


def ease(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def story(t):
    """a ride in one loop, t from 0 to 1: (how far uncoiled, how much it swims, a flinch). At rest and coiled; it speeds
    up and the coil opens smoothly; it cruises, open; something hits it and it snaps shut; at rest again"""
    if t < 0.12:
        return 0.0, 0.25, 0.0
    if t < 0.45:
        k = ease((t - 0.12) / 0.33)
        return CRUISE * k, 0.25 + 0.75 * k, 0.0
    if t < 0.74:
        return CRUISE, 1.0, 0.0
    if t < 0.82:
        k = (t - 0.74) / 0.08
        return CRUISE * (1 - k) ** 3, 1.0 - 0.75 * k, math.sin(math.pi * k)
    return 0.0, 0.25, 0.0


def pose(parts, phase):
    """It swims half uncoiled (CRUISE), and this is that swim. How far it is uncoiled is one number, 0 to 1, that the game
    would set from its speed: 0 at rest, when it stops and when it is hit (coiled right up), rising smoothly to CRUISE as
    it speeds up. Uncoiling is real: every plate's joint in the first turns straightens by that share of its own bend, a
    little less toward the point, which stays curled; the coil leans back to trail behind the head and stretches a
    little. On top of it one slow wave runs down the whole body. With MAEL_STORY=k/n set, the cycle is a share of a short
    ride instead (story), for the picture"""
    told = os.environ.get("MAEL_STORY")
    if told:
        k, n = (int(v) for v in told.split("/"))
        open_, swim, flinch = story((k + phase / (2 * math.pi)) / n)
    else:
        open_, swim, flinch = CRUISE, 1.0, 0.0
    parts["Jaw"].rotation_euler.y = math.radians(7) * (0.5 + 0.5 * math.sin(phase)) + math.radians(10) * flinch
    for k, name in enumerate(CHAIN):
        wave = math.sin(phase - 0.4 * k)
        if name.startswith("N"):
            lean = 0.0 if name == "N1" else -math.radians(LEAN) * open_
            parts[name].rotation_euler = (0.0, lean + math.radians(0.6) * swim * math.sin(phase - 0.4 * k + 1.0) - math.radians(3) * flinch,
                                          math.radians(1.0) * swim * wave)
        elif name.startswith("P"):
            j = FLEXED.index(name)
            fade = 1.0 - 0.6 * j / max(len(FLEXED) - 1, 1)  # the point stays tighter than the top turn
            _, along, _, _ = FRAMES[FIRST[name]]
            roll = math.radians(STRETCH) * open_ * fade
            lean = -math.radians(LEAN) * open_ if j < 8 else 0.0
            parts[name].rotation_euler = (roll * along[0], roll * along[1] + lean,
                                          -bend(FIRST[name]) * open_ * fade + math.radians(0.5) * swim * wave)
        else:
            parts[name].rotation_euler = (math.radians(1.6) * swim * math.sin(phase - 0.4 * k + 1.3), 0.0, math.radians(2.2) * swim * wave)
    parts["Eye"].rotation_euler.z = phase


LEAN, STRETCH = 3.5, 1.5  # degrees a joint, fully open: the lean back (the neck and the first eight plates), the stretch


def grade_at(part, p):
    """how far up the body a point is, 0 at the underside and 1 on top: across the plate it belongs to; on the head,
    from the chin to the crown"""
    if part in ("Head", "Jaw"):
        return (p[2] - (HZ - 3.4 * S)) / (6.2 * S)
    best, found = 1e9, 0.5
    pts, widths = LINE[0], LINE[1]
    for i, (length, along, _, thin) in enumerate(FRAMES):
        rel = sub(p, pts[i])
        s = min(max(dot(rel, along), 0.0), length)
        off = sub(rel, mul(along, s))
        d = dot(off, off)
        if d < best:
            best, found = d, 0.5 + dot(off, thin) / (0.8 * widths[i])
    return found


GRADE = {"colours": ["deep"], "at": grade_at, "low": 0.55, "high": 1.12, "steps": 4, "pixels": 2, "dither": 0.7}


def ring(p, along, side, thin, s0, s1, t0, t1, at, normal):
    """the four corners where a box's long edges (from s0 to s1 to the side and t0 to t1 up, measured from its line through
    p) cross a plane"""
    out = []
    for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1)):
        q = add(add(p, mul(side, s)), mul(thin, t))
        out.append(add(q, mul(along, dot(sub(at, q), normal) / dot(along, normal))))
    return out


def point(part, base, along, wide, thin, hw, ht, tip, colour):
    """a pyramid whose base lies inside the piece it grows from"""
    part.spike([add(add(base, mul(wide, a * hw)), mul(thin, b * ht)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], tip, colour)


def build(m):
    pts, widths, pieces, plates = LINE
    count = len(pts) - 1

    head = m.part("Head", (HX, 0, HZ))
    at = lambda x, y, z: (HX + S * x, S * y, HZ + S * z)  # noqa: E731 (a point given from the head's joint, at the head's size)

    def box(part, x0, x1, y0, y1, z0, z1, colour, mirror=False):
        section = (S * y0, S * y1, HZ + S * z0, HZ + S * z1)
        part.block(HX + S * x0, section, HX + S * x1, section, colour, mirror=mirror)

    # the skull, the snout in two blocks, each lower and narrower and starting inside the last
    head.beam(at(1.2, 0, 0.0), at(-7.0, 0, 0.4), 6.4 * S, 5.2 * S, "deep", flat="z")
    head.beam(at(-6.0, 0, 0.2), at(-12.5, 0, -0.6), 4.8 * S, 3.4 * S, "deep", flat="z")
    head.beam(at(-11.8, 0, -0.5), at(-15.0, 0, -0.9), 3.0 * S, 2.0 * S, "deep", flat="z")
    # the lit inside of the mouth: its top is sunk in the snout, its light shows between the teeth
    box(head, -10.0, -5.0, -1.7, 1.7, -3.2, -1.2, "aqua")
    for x, size, length in ((-7.0, 1.0, 1.3), (-8.6, 1.0, 1.4), (-10.2, 0.9, 1.3), (-11.8, 0.8, 1.1)):
        centre = 0.2 + (x + 6.0) / -6.5 * -0.8
        head.tooth(HX + S * x, S * (2.4 - 0.25 - size / 2), HZ + S * (centre - 1.7 + 0.25), S * size, S * length, "tooth")
    # the eye: a lit ring and a dark pupil on the side of the skull, under a brow that slants down to the front
    box(head, -5.6, -3.4, 3.1, 3.45, 0.3, 2.3, "aqua", mirror=True)
    box(head, -5.0, -4.0, 3.35, 3.6, 0.7, 1.9, "black", mirror=True)
    head.beam(at(-7.2, 2.95, 1.6), at(-1.8, 2.95, 3.0), 1.5 * S, 1.9 * S, "deep", mirror=True)
    # the fan: five pale rays behind the skull, the middle one tallest, each with a lit point
    for root, tip in (((-2.4, 0.0, 2.2), (0.4, 0.0, 11.0)), ((-1.8, 1.3, 2.0), (2.0, 5.2, 9.2)), ((-1.2, 2.2, 1.4), (3.2, 9.0, 6.0))):
        for side in ((1, -1) if root[1] else (1,)):
            p0, p1 = at(root[0], root[1] * side, root[2]), at(tip[0], tip[1] * side, tip[2])
            head.beam(p0, p1, 1.6 * S, 0.9 * S, "ice", flat="z")
            _, along, wide, thin = frame(p0, p1)
            point(head, add(p1, mul(along, -0.35)), along, wide, thin, 0.55 * S, 0.25 * S, add(p1, mul(along, 2.6 * S)), "aqua")

    # the lower jaw, on its own joint, a little open, with its own teeth
    jaw = m.part("Jaw", at(-4.0, 0, -2.4), "Head")
    jaw.beam(at(-3.5, 0, -2.9), at(-11.0, 0, -5.0), 4.6 * S, 1.6 * S, "deep", flat="z")
    jaw.beam(at(-10.3, 0, -4.8), at(-14.0, 0, -5.8), 2.8 * S, 1.1 * S, "deep", flat="z")
    for x, size, length in ((-7.8, 0.9, 1.1), (-9.4, 0.9, 1.2)):
        top = -2.9 + (x + 3.5) / -7.5 * -2.1 + 0.83
        jaw.tooth(HX + S * x, S * (2.3 - 0.25 - size / 2), HZ + S * (top - 0.25), S * size, -S * length, "tooth")
    jaw.tooth(HX + S * -12.0, S * 0.85, HZ + S * -4.94, S * 0.7, -S * 1.0, "tooth")

    # the body: one chain from the head to the point, plates and collars in turn
    made = {}
    for k, name in enumerate(CHAIN):
        made[name] = m.part(name, pts[pieces.index(name)], "Head" if k == 0 else CHAIN[k - 1])
    blades = 0
    for i in range(count):
        length, along, wide, thin = FRAMES[i]
        part = made[pieces[i]]
        w = widths[i]
        hw, ht = w / 2, 0.4 * w
        front = along if i == 0 else unit(add(FRAMES[i - 1][1], along))
        back = along if i == count - 1 else unit(add(along, FRAMES[i + 1][1]))
        mid = mul(add(pts[i], pts[i + 1]), 0.5)
        to_axis = (CX - mid[0], -mid[1], 0.0)
        inward = wide if dot(wide, to_axis) > 0 else mul(wide, -1)  # toward the cone's axis; a plate's light is on this side
        if not plates[i]:
            step, reach = min(STEP, 0.2 * hw), min(OVERLAP, 0.25 * hw)
            # (where the collar starts a piece, it runs deeper into the plate before it: the joint there straightens)
            into = reach + hw * math.tan(abs(bend(i))) if i and pieces[i] != pieces[i - 1] else reach
            # (on the coil its inside face stays behind the plates' grooves, so both its ends lie wholly in their cores)
            inner = hw - (max(step, min(0.3, 0.24 * hw) + min(0.25, 0.2 * hw) + 0.05) if pieces[i][0] in "PT" else step)
            corners = ring(pts[i], along, inward, thin, step - hw, inner, step - ht, ht - step, sub(pts[i], mul(front, into)), front)
            corners += ring(pts[i], along, inward, thin, step - hw, inner, step - ht, ht - step, add(pts[i + 1], mul(back, reach)), back)
            part.solid(corners, FACES, "deep-")
            continue
        kink = math.acos(max(-1.0, min(1.0, dot(along, FRAMES[min(i + 1, count - 1)][1]))))
        inset = 0.4 + hw * math.tan(kink)
        lit = pieces[i][0] in "PT" and w >= 1.4 and length - 2 * inset > 0.8

        def prism(s0, s1, t0, t1, colour, short=0.0):
            corners = ring(pts[i], along, inward, thin, s0, s1, t0, t1, add(pts[i], mul(front, short)), front)
            corners += ring(pts[i], along, inward, thin, s0, s1, t0, t1, sub(pts[i + 1], mul(back, short)), back)
            part.solid(corners, FACES, colour)

        if not lit:
            prism(-hw, hw, -ht, ht, "deep")
            continue
        # a lit plate: its inside face carries a groove with the light set in it. The plate is a core, an upper and a
        # lower rail (a step lower than the core, so no two faces lie in one plane), and the lit strip between the rails,
        # a third of a cube back from their face
        deep, back_in, sink = min(0.3, 0.24 * hw), min(0.25, 0.2 * hw), min(0.3, 0.2 * hw)
        floor = hw - deep  # where the light's face is
        short = min(0.2, 0.1 * length)
        prism(-hw, floor - back_in, -ht, ht, "deep")
        prism(floor - back_in - sink, hw, 0.45 * ht, ht - 0.12, "deep", short)
        prism(floor - back_in - sink, hw, 0.12 - ht, -0.45 * ht, "deep", short)
        prism(floor - back_in - sink, floor, -0.45 * ht - 0.1, 0.45 * ht + 0.1, "aqua", short + 0.15)
        # a swept blade on the outside of every second plate, with a lit point
        blades += 1
        if blades % 2 == 1 and w >= 1.8:
            out = mul(inward, -1)
            way = unit(add(add(out, mul(along, 0.75)), (0.0, 0.0, 0.25)))
            blade = min(1.15 * w, 0.8 * length)
            _, b_along, b_wide, b_thin = frame(mid, add(mid, way))
            sink = 0.4 + 0.5 * blade * abs(dot(b_wide, out))
            p0 = add(mid, mul(out, hw - sink))
            p1 = add(p0, mul(way, 1.1 * w + 0.8 + sink))
            thick = max(0.16 * w, 0.5)
            part.beam(p0, p1, blade, thick, "ice", flat="z")
            point(part, add(p1, mul(b_along, -0.35)), b_along, b_wide, b_thin, 0.42 * blade, thick / 2 - 0.17, add(p1, mul(b_along, 0.7 * w + 0.8)), "aqua")
    # the point: the last piece runs out in a lit spike
    length, along, wide, thin = FRAMES[-1]
    hw = widths[-1] / 2
    outward = wide if dot(wide, (pts[-1][0] - CX, pts[-1][1], 0.0)) > 0 else mul(wide, -1)
    point(made[pieces[-1]], add(add(pts[-1], mul(along, -0.3)), mul(outward, 0.2 * hw)), along, wide, thin, 0.4 * hw, 0.4 * hw,
          add(add(pts[-1], mul(along, 2.6)), (0.0, 0.0, -1.6)), "aqua")

    # the eye of the storm: a ball of light floating in the middle of the funnel, in small cubes so it is round
    eye = m.part("Eye", EYE_AT, FLEXED[len(FLEXED) // 4])
    eye.fine = 2
    ex, ez = round(EYE_AT[0] * 2), round(EYE_AT[2] * 2)
    for i in range(-7, 8):
        for j in range(-7, 8):
            for k in range(-7, 8):
                r = math.sqrt((i + 0.5) ** 2 + j * j + (k + 0.5) ** 2)
                if r < 6.3:
                    eye.cells[(ex + i, j, ez + k)] = "core" if r < 4.6 else "aqua"
