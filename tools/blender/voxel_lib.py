"""Helpers for voxel models (art/creatures/<Name>/voxel.py), lifted from TrialMaelstrom and TrialRuneWhale, so a new
model is its own shapes and numbers and little else. voxel_kit.py puts this folder on the path: `import voxel_lib as vl`.
Everything is in cubes, in the creature's frame (it points to -X, up is +Z, y is measured from the middle).

  vectors          add, sub, mul, dot, cross, unit, frame(p0, p1)
  free bodies      line (an even curve in the side view), ring, chain (plates and collars along any line, a joint wherever
                   a new piece starts), Stretch
  cube bodies      between, outline (from keyframes), steps_for, body (hull slices, sleeves at the joints), belly
  line work        stroke, spiral, diamond, stamp (painted flush on the cubes)
  details          lit (a strip of light along a box), point (a pyramid growing out of a piece), axes (a beam's own
                   directions), web (a thin flat sheet), fan (a fin of spines with a web between them)

What the gate wants of the pieces made here is in docs/handoffs/new-fish.md.
"""
import math

FACES = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]  # a box from two rings of four


# ---- vectors
def add(a, b):
    return tuple(x + y for x, y in zip(a, b))


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def mul(a, k):
    return tuple(x * k for x in a)


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def unit(a):
    n = math.sqrt(dot(a, a))
    return tuple(x / n for x in a)


def axes(p0, p1, flat="z"):
    """the directions Part.beam gives a box from p0 to p1: its length, along it, across its width, through its thin side
    (flat: "z", nearest to up, or "y", nearest to sideways, as for beam). Not for a box that runs straight along `flat`"""
    d = sub(p1, p0)
    length = math.sqrt(dot(d, d))
    along = mul(d, 1 / length)
    ref = (0.0, 1.0, 0.0) if flat == "y" else (0.0, 0.0, 1.0)
    thin = unit(sub(ref, mul(along, dot(along, ref))))
    return length, along, cross(along, thin), thin


def frame(p0, p1):
    """a box's own directions between two points: its length, along it, across it (level), through it (nearest to up)"""
    return axes(p0, p1, "z")


def line(start, heading, turn, lengths, weights=None):
    """the points of an even curve in the side view: from start = (x, z), first heading `heading` (degrees: 0 is back,
    90 up, 180 forward, -90 down), turning `turn` degrees in all over stretches of these lengths. The turn is shared out
    by length (one even arc), or by `weights`, one a stretch (equal weights on shrinking stretches: a curl that
    tightens). Keep every stretch off straight up or down: a box has no level side there"""
    weights = list(weights or lengths)
    pts, done, whole = [(start[0], 0.0, start[1])], 0.0, float(sum(weights))
    for length, weight in zip(lengths, weights):
        mid = math.radians(heading + turn * (done + weight / 2) / whole)
        done += weight
        pts.append((pts[-1][0] + length * math.cos(mid), 0.0, pts[-1][2] + length * math.sin(mid)))
    return pts


def angle(a, b):
    """the angle between two unit vectors, in radians"""
    return math.acos(max(-1.0, min(1.0, dot(a, b))))


# ---- free bodies: pieces along any line, cut square to the bend
def ring(p, along, side, thin, s0, s1, t0, t1, at, normal):
    """the four corners where a box's long edges (from s0 to s1 to the side and t0 to t1 up, measured from its line through
    p) cross a plane (through `at`, facing `normal`): two rings make a piece, cut at the half angle at each end"""
    out = []
    for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1)):
        q = add(add(p, mul(side, s)), mul(thin, t))
        out.append(add(q, mul(along, dot(sub(at, q), normal) / dot(along, normal))))
    return out


class Stretch:
    """one stretch of a chain, from p0 to p1: i (its number), part, name, plate (or a collar), p0, p1, mid, length, along,
    wide, thin, side (wide, turned toward the inside of the bend), hw and ht (its half width and half depth), front and
    back (the planes it is cut on: the half angle to its neighbours), turn (how far the line turns where it starts), kink
    (and where it ends), room (its length clear of the bends), grooved (a plate with light set in its inside face), top
    (1, or -1 once the line has turned past straight up or down: thin * top stays on the body's same side, its back)"""

    def prism(self, s0, s1, t0, t1, colour, short=0.0, short1=None):
        """a piece of this stretch: from s0 to s1 to the side and t0 to t1 up, `short` of its front plane and `short1`
        (the same, if not given) of its back plane; negative runs on past them"""
        short1 = short if short1 is None else short1
        corners = ring(self.p0, self.along, self.side, self.thin, s0, s1, t0, t1, add(self.p0, mul(self.front, short)), self.front)
        corners += ring(self.p0, self.along, self.side, self.thin, s0, s1, t0, t1, sub(self.p1, mul(self.back, short1)), self.back)
        self.part.solid(corners, FACES, colour)


def chain(m, pts, widths, pieces, plates, parent, colour, collar=None, depth=0.4, step=0.45, overlap=0.3, inside=None,
          groove=None, light=None, section=None):
    """a body of free pieces along the line `pts`, plates and collars in turn. Stretch i runs from pts[i] to pts[i + 1], is
    widths[i] wide and 2 * depth of that deep, belongs to the part pieces[i] and is a plate if plates[i], else a collar:
    `step` smaller a side (at most a fifth of its half width) and running `overlap` into the plates either side, deeper
    where it starts a new part, so the joint there shows body when it straightens. A new part starts at the first stretch
    that carries its name (its joint is that stretch's start); start one at a collar. The first hangs on `parent`, each
    next one on the one before. The first stretch's start face must lie inside `parent`'s shapes: the chain doesn't check.
    inside: f(a stretch's middle) giving a direction toward the inside of the bend (a coil's axis); `side` then points
    that way. groove: f(stretch) saying which plates carry a groove in their inside face with the colour `light` set in
    it, a third of a cube back (a core, two rails a step lower, the strip between them: no two faces in one plane).
    section: f(stretch) that makes every stretch's pieces itself, for a body that is not a plain box (a cross of two
    prisms, say); a collar's stretch then carries small (how much smaller a side), into and reach (how far it runs into
    the plate before it and the plate after: give them to prism as -into, -reach).
    Returns (the parts by name, the stretches), for the model's own blades, fins and points."""
    count = len(pts) - 1
    frames = [frame(pts[i], pts[i + 1]) for i in range(count)]
    names = list(dict.fromkeys(pieces))
    made = {}
    for k, name in enumerate(names):
        made[name] = m.part(name, pts[pieces.index(name)], parent if k == 0 else names[k - 1])
    out = []
    for i in range(count):
        s = Stretch()
        s.i, s.name, s.part, s.plate = i, pieces[i], made[pieces[i]], bool(plates[i])
        s.p0, s.p1, s.mid = pts[i], pts[i + 1], mul(add(pts[i], pts[i + 1]), 0.5)
        s.length, s.along, s.wide, s.thin = frames[i]
        s.hw, s.ht = widths[i] / 2, depth * widths[i]
        s.front = s.along if i == 0 else unit(add(frames[i - 1][1], s.along))
        s.back = s.along if i == count - 1 else unit(add(s.along, frames[i + 1][1]))
        s.turn = angle(frames[i - 1][1], s.along) if i else 0.0
        s.kink = angle(s.along, frames[i + 1][1]) if i < count - 1 else 0.0
        s.room = s.length - 2 * (0.4 + s.hw * math.tan(s.kink))
        s.side = s.wide if inside is None or dot(s.wide, inside(s.mid)) > 0 else mul(s.wide, -1)
        s.top = 1 if not out or dot(s.thin, mul(out[-1].thin, out[-1].top)) > 0 else -1
        out.append(s)
    for s in out:
        s.grooved = bool(s.plate and groove and groove(s))
    for s in out:
        hw, ht = s.hw, s.ht
        if not s.plate:
            small, reach = min(step, 0.2 * hw), min(overlap, 0.25 * hw)
            into = reach + hw * math.tan(s.turn) if s.i and pieces[s.i] != pieces[s.i - 1] else reach
            s.small, s.reach, s.into = small, reach, into
        if section:
            section(s)
            continue
        if not s.plate:
            small, reach, into = s.small, s.reach, s.into
            # beside a grooved plate its inside face stays behind the groove, so both its ends lie wholly in the cores
            beside = any(out[j].grooved for j in (s.i - 1, s.i + 1) if 0 <= j < count)
            inner = hw - (max(small, min(0.3, 0.24 * hw) + min(0.25, 0.2 * hw) + 0.05) if beside else small)
            s.prism(small - hw, inner, small - ht, ht - small, collar or colour + "-", -into, -reach)
        elif not s.grooved:
            s.prism(-hw, hw, -ht, ht, colour)
        else:
            deep, back_in, sink = min(0.3, 0.24 * hw), min(0.25, 0.2 * hw), min(0.3, 0.2 * hw)
            floor = hw - deep  # where the light's face is
            short = end = min(0.2, 0.1 * s.length)
            if min(step, 0.2 * hw) - 0.12 < 0.2:
                # a narrow plate: the collars' faces would lie too near the rails' (the gate wants 0.05 studs), so the
                # rails and the light stop clear of where the collars reach in
                reach = min(overlap, 0.25 * hw) + 0.06
                short, end = max(short, reach), max(end, reach + hw * math.tan(s.kink))
            s.prism(-hw, floor - back_in, -ht, ht, colour)
            s.prism(floor - back_in - sink, hw, 0.45 * ht, ht - 0.12, colour, short, end)
            s.prism(floor - back_in - sink, hw, 0.12 - ht, -0.45 * ht, colour, short, end)
            s.prism(floor - back_in - sink, floor, -0.45 * ht - 0.1, 0.45 * ht + 0.1, light, short + 0.15, end + 0.15)
    return made, out


# ---- cube bodies from keyframes
def between(keys, x, k):
    """number k of the keys ((x, ...), ...) at x: it changes evenly from one key to the next"""
    for a, b in zip(keys, keys[1:]):
        if x <= b[0]:
            t = min(max((x - a[0]) / (b[0] - a[0]), 0.0), 1.0)
            return a[k] + (b[k] - a[k]) * t
    return keys[-1][k]


def outline(keys, x0=None, x1=None):
    """a cube body slice by slice from keys of (x, cubes out, bottom, top): {x: (n, bottom, top)} for x0 <= x < x1 (the
    first and last keys, if not given). At most one of the three numbers changes, by one, from a slice to the next"""
    x0, x1 = keys[0][0] if x0 is None else x0, keys[-1][0] if x1 is None else x1
    rows, now = {}, None
    for x in range(x0, x1):
        want = [round(between(keys, x + 0.5, k)) for k in (1, 2, 3)]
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


def steps_for(n):
    """the stepped corners of a slice n cubes out, for Part.hull: rounder the wider it is"""
    if n >= 13:
        return [(6, 1), (4, 1), (3, 1), (2, 1), (1, 1)]
    if n >= 10:
        return [(5, 1), (3, 1), (2, 1), (1, 1)]
    if n >= 8:
        return [(4, 1), (2, 1), (1, 1)]
    if n >= 6:
        return [(3, 1), (2, 1), (1, 1)]
    return [(2, 1), (1, 1)] if n == 5 else [(1, 1)]


def body(m, rows, pieces, colour, parent=None, sleeve=None, steps=steps_for, axis=0):
    """the cube body: a hull slice for every row of `rows` (from outline), in the parts `pieces` = ((name, first x), ...),
    front to back, each hung on the one before (the first on `parent`), its joint at (its first x, 0, axis). Each part
    after the first reaches one slice into the part in front as a sleeve (`sleeve`, or the darker tone), so a bending
    joint shows body. Returns the parts by name"""
    made, prev, seg = {}, None, None
    starts = dict((x, name) for name, x in pieces)
    for x in sorted(rows):
        n, bot, top = rows[x]
        cut = steps(n)
        if x in starts:
            seg = made[starts[x]] = m.part(starts[x], (x, 0, axis), parent if not made else list(made)[-1])
            if prev:
                fn, fbot, ftop, fcut = prev
                clear = max(len(cut), fcut)
                seg.sym(x - 1, x, max(min(n, fn) - 2, 0), max(bot, fbot) + clear, min(top, ftop) - clear, sleeve or colour + "-")
        seg.hull(x, x + 1, n, bot, top, colour, cut, cut)
        prev = (n, bot, top, len(cut))
    return made


def belly(parts, rows, edge, colour, pale, groove=None, pleats_to=None, top="+"):
    """the colours of a cube body: the cubes of `colour` under the line `edge` = ((x, height), ...) turn `pale`, with
    pleats in `groove` as far back as x = pleats_to (every second row up the side, every second column across the
    underside), and the top row takes the lighter tone (top=None: left alone)"""
    for part in parts:
        for (i, j, k), was in list(part.cells.items()):
            if was != colour or i not in rows:
                continue
            n, bot, high = rows[i]
            if k < round(between(edge, i + 0.5, 1)):
                pleat = groove and pleats_to is not None and i <= pleats_to and (j % 2 == 0 if k == bot else (k - bot) % 2 == 0)
                part.cells[(i, j, k)] = groove if pleat else pale
            elif top and k == high - 1:
                part.cells[(i, j, k)] = colour + top


# ---- line work: sets of (a, b) cubes, on the flank (along, up) or on the back (along, across), painted with stamp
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
    """a spiral that winds in from radius r round (cx, cz); start: its first angle, way: 1 or -1"""
    cells = set()
    for s in range(120):
        t = s / 119
        a = start + way * 2 * math.pi * turns * t
        rr = r * (1 - 0.82 * t)
        cells.add((round(cx + rr * math.cos(a)), round(cz + rr * math.sin(a))))
    return cells


def diamond(cx, cz, r):
    """the outline of a diamond r cubes from its middle to its points"""
    return {(cx + dx, cz + dz) for dx in range(-r, r + 1) for dz in range(-r, r + 1) if abs(dx) + abs(dz) == r}


def stamp(parts, cells, colour, top=False, on=None):
    """paint the cubes that show from the side (or, top=True, from above) at these places, on both sides. on: only cubes
    whose colour starts with this name (the body colour, so the belly and the eyes are left alone)"""
    for part in parts:
        outer = {}
        for (i, j, k) in part.cells:
            key, far = ((i, abs(j)), k) if top else ((i, k), abs(j))
            if far > outer.get(key, -99):
                outer[key] = far
        for a, b in cells:
            key = (a, abs(b)) if top else (a, b)
            if key not in outer:
                continue
            for side in (1, -1):
                cell = (a, side * abs(b), outer[key]) if top else (a, side * outer[key], b)
                if cell in part.cells and (on is None or part.cells[cell].startswith(on)):
                    part.cells[cell] = colour


# ---- details
def lit(part, p0, p1, wide, thick, colour, inset=0.9):
    """a line of light along the top of a box that runs from p0 to p1 and is `thick` through (a beam with flat="z"),
    nearly flush: a strip `wide` across and 0.3 thick, centred on the surface, `inset` short of each end"""
    _, along, _, thin = frame(p0, p1)
    lift = mul(thin, thick / 2)
    part.beam(add(add(p0, mul(along, inset)), lift), add(sub(p1, mul(along, inset)), lift), wide, 0.3, colour, flat="z")


def point(part, base, along, wide, thin, hw, ht, tip, colour):
    """a pyramid to `tip` whose base (hw and ht its half sizes, across `wide` and `thin`) lies inside the piece it grows
    from: put `base` a third of a cube inside that piece's end, and keep hw and ht inside its section"""
    part.spike([add(add(base, mul(wide, a * hw)), mul(thin, b * ht)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], tip, colour)


def web(part, corners, colour, skin=0.3):
    """a thin flat sheet over three or four corners in one plane (a fin's membrane), `skin` thick. Give it an edge that
    lies inside another piece (along a spine's middle line)"""
    n = mul(unit(cross(sub(corners[1], corners[0]), sub(corners[2], corners[0]))), skin / 2)
    k = len(corners)
    verts = [add(c, n) for c in corners] + [sub(c, n) for c in corners]
    faces = [tuple(range(k)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
    part.solid(verts, faces, colour)


def fan(part, root, tips, spine, membrane=None, wide=1.0, thick=0.64, flat="y", reach=0.85, dip=0.62, tip=None, tiplen=1.6,
        skin=0.3, step=0.24):
    """a fin of spines with a web between them (a sail, a fluke, a webbed foot): a beam from `root` to each of `tips`
    (colour `spine`, `wide` across, flat as for beam), and between each two a sheet (colour `membrane`) that reaches
    `reach` of the way out along them and is scalloped in to `dip` halfway between. tip: the colour of a point on the
    end of every spine, `tiplen` long. `root` must lie inside the piece the fin grows from, deep enough for every spine's
    start face. The spines differ in thickness (from `thick`, the outer ones, up by `step` each toward the middle), since
    they cross at the root and no two faces may share a plane: half of `step`, and half of `thick` less `skin`, must
    each be over 0.05 studs (so 0.24 and 0.64 at U = 0.5; more for smaller cubes)"""
    n = len(tips)
    order = sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2 + 0.01))
    for rank, i in enumerate(order):
        through = thick + step * rank
        part.beam(root, tips[i], wide, through, spine, flat=flat)
        if tip:
            _, along, across, thin = axes(root, tips[i], flat)
            point(part, sub(tips[i], mul(along, 0.35)), along, across, thin, 0.42 * wide, through / 2 - 0.12,
                  add(tips[i], mul(along, tiplen)), tip)
    if not membrane:
        return
    for a, b in zip(tips, tips[1:]):
        ra, rb = sub(a, root), sub(b, root)
        la, lb = math.sqrt(dot(ra, ra)), math.sqrt(dot(rb, rb))
        ua, ub = unit(ra), unit(rb)
        um = unit(add(ua, ub))
        mid, near = add(root, mul(um, dip * (la + lb) / 2)), add(root, mul(um, 0.5))
        web(part, [add(root, mul(ua, 0.5)), add(root, mul(ua, reach * la)), mid, near], membrane, skin)
        web(part, [near, mid, add(root, mul(ub, reach * lb)), add(root, mul(ub, 0.5))], membrane, skin)


# ---- boxes with their own directions (a turned tower block, a strip set flush on any face of it)
def box(part, p0, p1, side, thin, s0, s1, t0, t1, colour):
    """a box from p0 to p1, its ends square: from s0 to s1 along `side` and t0 to t1 along `thin` (two directions square
    to its length, as turned() returns them). A strip on a face: 0.3 thick, centred on the surface"""
    corners = [add(add(p, mul(side, s)), mul(thin, t)) for p in (p0, p1) for s, t in ((s0, t0), (s1, t0), (s1, t1), (s0, t1))]
    part.solid(corners, FACES, colour)


def turned(part, p0, p1, wide, thick, colour, twist=0.0, flat="z"):
    """a box from p0 to p1 as Part.beam lays it, then turned `twist` degrees about its own length (a leaning tower's
    blocks, each turned from the last). Returns its directions (along, side, thin), for box() to set strips on its faces"""
    _, along, w, t = axes(p0, p1, flat)
    a = math.radians(twist)
    side, thin = add(mul(w, math.cos(a)), mul(t, math.sin(a))), sub(mul(t, math.cos(a)), mul(w, math.sin(a)))
    box(part, p0, p1, side, thin, -wide / 2, wide / 2, -thick / 2, thick / 2, colour)
    return along, side, thin


def slab(part, origin, across, up, thin, outline, thick, colour):
    """a flat plate of any outline (a paddle, a blade): the corners `outline` = ((a, b), ...), measured from `origin`
    along `across` and `up`, run round a shape with no dents; `thick` through, along `thin`. Let a piece of the same part
    end wholly inside it, or give it a face inside another piece"""
    k = len(outline)
    verts = [add(add(add(origin, mul(across, a)), mul(up, b)), mul(thin, t)) for t in (thick / 2, -thick / 2) for a, b in outline]
    faces = [tuple(range(k)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
    part.solid(verts, faces, colour)


# ---- a chain's lists
def links(first, widths, plate, collar):
    """a chain's lists from its plates' widths: a first plate `first` long, then a collar and a plate for every other
    width (their lengths as shares of the width). Returns (lengths, widths, plates) for line() and chain()"""
    lengths, wide, plates = [first], [widths[0]], [True]
    for w in widths[1:]:
        lengths += [collar * w, plate * w]
        wide += [w, w]
        plates += [False, True]
    return lengths, wide, plates


def names(tag, plates):
    """a part name for every stretch of a chain: a new part at every collar (tag1, tag2, ...)"""
    out, n = [], 0
    for plate in plates:
        n += 0 if plate and out else 1
        out.append(f"{tag}{n}")
    return out


# ---------------------------------------------------------------- styles: a finished creature shown another way
def base(name):
    """another creature's model file, loaded to restyle it: art/creatures/<name>/voxel.py as a module (its build, its
    swim, its seat). The new model calls base.build(m), then wireframe(m) or glitch(m)"""
    import importlib.util
    import os

    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, "..", "..", "art", "creatures", name, "voxel.py")
    spec = importlib.util.spec_from_file_location("base_" + name, path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _planes(verts, faces):
    """a convex piece's faces as (normal pointing out, distance)"""
    mid = tuple(sum(v[a] for v in verts) / len(verts) for a in range(3))
    out = []
    for f in faces:
        a, b, c = (verts[i] for i in f[:3])
        n = unit(cross(sub(b, a), sub(c, a)))
        d = dot(n, a)
        if dot(n, mid) > d:
            n, d = mul(n, -1), -d
        out.append((n, d))
    return out


def _cell(p):
    return (math.floor(p[0]), math.floor(p[1] + 0.5), math.floor(p[2]))


def cells_of(verts, faces, grow=0.3):
    """the cubes a free piece covers: each cube whose middle is inside it or within `grow` of it (a thin fin still gives
    a sheet of cubes)"""
    planes = _planes(verts, faces)
    lo = [math.floor(min(v[a] for v in verts)) - 1 for a in range(3)]
    hi = [math.ceil(max(v[a] for v in verts)) + 1 for a in range(3)]
    out = set()
    for i in range(lo[0], hi[0] + 1):
        for j in range(lo[1], hi[1] + 1):
            for k in range(lo[2], hi[2] + 1):
                p = (i + 0.5, j, k + 0.5)
                if all(dot(n, p) - d < grow for n, d in planes):
                    out.add((i, j, k))
    return out


def cube_line(a, b):
    """the cubes along the straight line a to b, each sharing a face with the next"""
    n = max(1, int(math.dist(a, b) / 0.3))
    cells, last = [], None
    for t in range(n + 1):
        cell = _cell([a[c] + (b[c] - a[c]) * t / n for c in range(3)])
        if last is None:
            cells.append(cell)
        elif cell != last:
            cur = list(last)
            for c in range(3):
                while cur[c] != cell[c]:
                    cur[c] += 1 if cell[c] > cur[c] else -1
                    cells.append(tuple(cur))
        last = cell
    return cells


def _measure(verts, faces):
    """a piece's thinnest measure, the direction of it, its longest measure and its middle"""
    thin, way = None, (0, 1, 0)
    for n, _ in _planes(verts, faces):
        along = [dot(n, v) for v in verts]
        if thin is None or max(along) - min(along) < thin:
            thin, way = max(along) - min(along), n
    far = max(math.dist(a, b) for a in verts for b in verts)
    return thin, way, far, tuple(sum(v[a] for v in verts) / len(verts) for a in range(3))


def wireframe(m, wire="wire", dark="fin", run=3, tol=1, small=7.0, chunky=3.0, solid=None, skip=()):
    """every part redrawn as a frame of bars one cube thick, the way a model shows in an editor's wireframe view. A part's
    cubes become a row of boxes, each drawn by its twelve edges: a new box wherever the body's width or height changes by
    more than `tol` cubes (and none under `run` slices long), each sharing its first ring with the box in front. The free
    pieces: a fin (at most `chunky` cubes thick, and either off the middle plane or a blade standing on it) is filled
    solid in the colour `dark`; any other piece at least `small` cubes long counts as body and joins the row of boxes (a
    snout's blocks, a jaw); the rest is left out (teeth, line work under 0.8 of a cube thick). solid: f(part name, thin,
    way, far, middle) to choose the solid pieces yourself. skip: parts left as they are. The parts keep their names and
    pivots, so the swim is the base's"""
    if solid is None:
        def solid(name, thin, way, far, mid):
            return 0.8 <= thin <= chunky and (abs(mid[1]) >= 1.5 or abs(way[1]) > 0.8)
    before = {part.name: set(part.cells) for part in m.parts.values()}
    taken = set()
    slices = {name: {cell[0] for cell in cells} for name, cells in before.items()}
    for part in m.parts.values():
        if part.name in skip:
            continue
        out = {}
        ext = {}
        pieces = [(verts, faces) + _measure(verts, faces) for verts, faces, _ in part.shapes]
        bulk = set()
        for verts, faces, thin, way, far, mid in pieces:
            if thin >= 0.8 and far >= small and not solid(part.name, thin, way, far, mid):
                bulk |= cells_of(verts, faces, 0.0)
        for (i, j, k) in list(part.cells) + sorted(bulk):
            if any((i, j, k) in cells for name, cells in before.items() if name != part.name):
                continue  # a sleeve inside the part in front: not part of the outline
            e = ext.setdefault(i, [0, k, k])
            e[0], e[1], e[2] = max(e[0], abs(j)), min(e[1], k), max(e[2], k)
        boxes = []
        for x in sorted(ext):
            e = ext[x]
            if boxes and x == boxes[-1][1] + 1 and (x - boxes[-1][0] < run or all(abs(e[c] - boxes[-1][3][c]) <= tol for c in range(3))):
                b = boxes[-1]
                b[1] = x
                b[2] = [max(b[2][0], e[0]), min(b[2][1], e[1]), max(b[2][2], e[2])]
            else:
                joined = bool(boxes) and x == boxes[-1][1] + 1
                boxes.append([x - 1 if joined else x, x, list(e), list(e)])
        last = boxes[-1][1] if boxes else None
        for x0, x1, (n, z0, z1), _ in boxes:
            # the last box of a part has no end ring where another part carries on behind it: one ring to a joint
            ends = (x0,) if x1 == last and any(x1 + 1 in xs for name, xs in slices.items() if name != part.name) else (x0, x1)
            for i in range(x0, x1 + 1):
                for j in range(-n, n + 1):
                    for k in range(z0, z1 + 1):
                        if (i in ends) + (abs(j) == n) + (k in (z0, z1)) >= 2:
                            out[(i, j, k)] = wire
        fill = set()

        def proud(v):  # how far a point stands outside the part's boxes
            return min((max(x0 - v[0], v[0] - x1 - 1, abs(v[1]) - n - 0.5, z0 - v[2], v[2] - z1 - 1, 0.0)
                        for x0, x1, (n, z0, z1), _ in boxes), default=9.0)

        for verts, faces, thin, way, far, mid in pieces:
            if solid(part.name, thin, way, far, mid) and far >= 3.0 and max(map(proud, verts)) >= 2.5:
                fill |= cells_of(verts, faces)  # a fin: it stands out of the boxes (a brow or a gum on the body is left out)
        for cell in fill:
            out.setdefault(cell, dark)
        part.cells.clear()
        part.cells.update({cell: colour for cell, colour in out.items() if cell not in taken})  # no cube in two parts
        taken.update(out)
        del part.shapes[:]


def glitch(m, a="pink", b="black", check=2, keep=(), plain=None, grey="none", tear=(), avoid=None, width=3):
    """every part painted as a texture that failed to load: a checker of the colours a and b, `check` cubes to a square,
    through the cubes; the free pieces of a part take the two colours in turn from nose to tail, so fins and a snout's
    blocks come out as flat panels.
    keep: colour names left alone (an eye). plain: f(part name, middle) saying which free pieces turn `grey`, the plain
    colour of a piece with no texture at all. tear: ((from x, to x, cubes sideways), ...): slices of the body knocked
    sideways, as if a strip of the model had slipped; or a number: that many strips `width` slices long, put where no
    free piece is rooted (a fin on a slipped strip would hang in the air) and outside avoid = (from x, to x), the seat"""
    if isinstance(tear, int):
        spans = [(min(v[0] for v in verts), max(v[0] for v in verts)) for part in m.parts.values() for verts, _, _ in part.shapes]
        xs = [cell[0] for part in m.parts.values() for cell in part.cells]
        lo, hi = min(xs), max(xs)
        free = [x for x in range(lo + 4, hi - width - 3) if not any(p0 - 0.5 < x + width and p1 + 0.5 > x for p0, p1 in spans)
                and not (avoid and avoid[0] - width < x < avoid[1])]
        found = []
        for n in range(tear):
            want = lo + (hi - lo) * (n + 1) / (tear + 1)
            best = min((x for x in free if all(abs(x - f) > 2 * width for f in found)), key=lambda x: abs(x - want), default=None)
            if best is not None:
                found.append(best)
        tear = tuple((x, x + width, 2 if n % 2 == 0 else -2) for n, x in enumerate(sorted(found)))
        print("voxel kit: strips slipped at", tear)

    def square(i, j, k):
        return a if (math.floor(i / check) + (abs(round(j)) + check // 2) // check + math.floor(k / check)) % 2 else b

    for part in m.parts.values():
        cells = {}
        for (i, j, k), was in part.cells.items():
            dj = next((d for x0, x1, d in tear if x0 <= i < x1), 0)
            cells[(i, j + dj, k)] = was if str(was).rstrip("+-") in keep else square(i, j, k)
        part.cells.clear()
        part.cells.update(cells)
        mids = [tuple(sum(v[c] for v in verts) / len(verts) for c in range(3)) for verts, _, _ in part.shapes]
        order = sorted({(round(mid[0], 1), round(mid[2], 1)) for mid in mids})
        for n, (verts, faces, was) in enumerate(part.shapes):
            mid = mids[n]
            dj = next((d for x0, x1, d in tear if x0 <= mid[0] < x1), 0)
            if dj:
                verts = [(v[0], v[1] + dj, v[2]) for v in verts]
            if str(was).rstrip("+-") in keep:
                colour = was
            elif plain is not None and plain(part.name, mid):
                colour = grey
            else:
                colour = (a, b)[order.index((round(mid[0], 1), round(mid[2], 1))) % 2]  # a pair shares a colour
            part.shapes[n] = (verts, faces, colour)
