"""The second dive (the user, 2026-12-06; cards in art/concepts/areas/, notes in docs/design/portal-areas.md): one long
dive of its own, reached through a portal at the hub (Hugo builds the portal), its five areas in a row and joined:
Inside the Beast, Starfall Trench, Glitch Sea, Clockwork Deep, The Golden Core.

The dive is built by the map's own generator, with the main dive's rules (narrow and wide rooms, sides waving against
each other, flags at the necks, terraces and two cliff layers behind the walls, a slope that steepens): greybox.py with
AREA=second writes it to art/map/areas/second/ (never the live art/map/greybox), and greybox_luau.py with the same AREA
writes its loader to tools/studio/areas/second/, which builds Workspace.PortalAreas.SecondDive far to one side of the
main map and touches nothing else. It starts in a small closed room level with its water (where the portal puts you: the
PortalLanding marker), then a gate, a calm stretch (the Beast's mouth, land 0) and the areas one after another, and ends
in a closed canyon end.

What is here: each area as a region (its colours, water, breakable props of loose boxes in break groups as
tools/map/props2.py's, and set pieces that never break as tools/map/setpieces.py's); the dive's lands, each naming its
region. `apply(area)` puts each land's region pieces into props2's and setpieces' tables under that land's number, in
the generator's process only. A new area: a region in REGIONS and a land (or two) in the dive."""
import math

import prop_drafts as d1
import props
import props2


def _h(x):
    return tuple(int(x[i:i + 2], 16) for i in (1, 3, 5))


def tone(pal, slot, k):
    return d1.tone(pal, slot, k)


# ================================================================ Inside the Beast (card 3B)
# A pink-red flesh cavern: rib arches overhead, pale teeth standing out of the floor, glowing yellow pools, a huge dark
# fish far off. Flesh pinks for the floor and walls (the floor light, the wall sides a darker red, at least 14 of L* apart
# as colour.md asks), bone and tooth in ivory, the one accent a bile yellow that glows.
BEAST_FLOOR = (226, 120, 128)  # the floor and the wall tops: light flesh pink
BEAST_FACE = (168, 58, 82)  # the walls' sides: deep flesh red
BEAST_WATER = (150, 52, 78)  # what the cliffs fade into far off: a deep red haze, well under the floor (the card)
BEAST_GLOW = (255, 214, 72)  # bile: the pools, the ledges' glow
BONE = (240, 226, 204)
BONE_SHADE = (214, 196, 170)
SHADOW = (74, 22, 38)  # the far fish


def _bpal(dark, main, light, pop):
    return {"Main": [_h(dark), _h(main), _h(light)], "Stone": [BONE_SHADE, BONE], "Cap": BEAST_FLOOR, "Pop": _h(pop),
            "Glow": BEAST_GLOW, "Soft": [_h(light)]}


BEAST_PALS = [_bpal("#8e2a3c", "#cc5468", "#ee8a98", "#ffd23c"),  # flesh, bile yellow
              _bpal("#76203a", "#b04462", "#e07a92", "#ff9e3c")]  # darker flesh, bile orange


def tooth_spike(k, r, pal):
    """a tooth standing out of the floor: a gum mound, then a pale fang tapering one step at a time, leaning a little"""
    k.group = "gum"
    k.box(0, 0, 0, 22, 5, 20, tone(pal, "Main", 1), yaw=r.uniform(0, 30))
    k.box(r.uniform(-3, 3), 4, r.uniform(-3, 3), 15, 3, 14, tone(pal, "Main", 2), yaw=r.uniform(0, 30))
    lean = r.uniform(-10, 10)
    tip = (0, 6, 0)
    h = r.uniform(42, 58)
    for i, w in enumerate((13, 11, 9, 7, 5)):
        k.group = "root" if i < 2 else f"fang{i}"
        tip = k.beam(tip, w, h / 5, w * 0.9, BONE if i % 2 == 0 else BONE_SHADE, roll=lean * (0.3 + 0.2 * i), studs=i < 2)


def flesh_mound(k, r, pal):
    """a lump of flesh: tiers of pink blocks, a darker vein across it, a bile bulb glowing in a fold"""
    y = 0.0
    for i, (n, size, h) in enumerate(((3, 11, 9), (2, 11, 8), (1, 12, 8))):
        k.group = f"tier{i}"
        off = (n - 1) * size / 2
        for a in range(n):
            for b in range(n):
                if n > 2 and r.random() < 0.2:
                    continue
                k.box(a * size - off + r.uniform(-1.5, 1.5), y, b * size - off + r.uniform(-1.5, 1.5), size, h, size, tone(pal, "Main", (i + a + b) % 3), yaw=r.uniform(-10, 10))
        y += h
    k.group = "vein"
    k.beam((-14, 4, r.uniform(-6, 6)), 3.5, 30, 3.5, tone(pal, "Main", 0), roll=-70, yaw=r.uniform(-20, 20), studs=False)
    if r.random() < 0.4:
        k.group = "bulb"
        k.box(r.uniform(-8, 8), y - 2, r.uniform(-8, 8), 6, 5, 6, pal["Glow"], n="Glow", studs=False)


def gut_polyp(k, r, pal):
    """a fleshy stalk out of the floor, bent, with a glowing bile bulb at its tip (what lights the cavern)"""
    k.group = "foot"
    k.box(0, 0, 0, 16, 4, 16, tone(pal, "Main", 0), yaw=r.uniform(0, 40))
    tip = (0, 4, 0)
    bend = r.choice((-1, 1)) * r.uniform(6, 12)
    for i in range(5):
        k.group = f"stalk{i}"
        tip = k.beam(tip, 8 - i * 0.8, 10, 8 - i * 0.8, tone(pal, "Main", 1 if i % 2 else 2), roll=bend * i, studs=i < 2)
    k.group = "bulb"
    k.box(tip[0], tip[1] - 2, tip[2], 12, 9, 12, tone(pal, "Main", 2))
    k.box(tip[0], tip[1] + 3, tip[2], 7, 6, 7, pal["Glow"], n="Glow", studs=False)


def tooth_row(k, r, pal):
    """a short row of small teeth on a ridge of gum: the middling piece"""
    k.group = "gum"
    k.box(0, 0, 0, 34, 4, 10, tone(pal, "Main", 1))
    for i in range(4):
        k.group = f"tooth{i}"
        h = r.uniform(10, 18)
        x = -12 + i * 8 + r.uniform(-1, 1)
        tip = k.beam((x, 4, 0), 6, h * 0.6, 6, BONE, roll=r.uniform(-8, 8))
        k.beam(tip, 3.5, h * 0.4, 3.5, BONE_SHADE, roll=r.uniform(-8, 8), studs=False)


def flesh_lump(k, r, pal):
    """two or three soft blocks heaped: the small middling piece"""
    k.group = "lump"
    k.box(0, 0, 0, 14, 7, 12, tone(pal, "Main", 1), yaw=r.uniform(0, 40))
    k.box(r.uniform(-3, 3), 7, r.uniform(-3, 3), 9, 5, 9, tone(pal, "Main", 2), yaw=r.uniform(0, 40))
    if r.random() < 0.5:
        k.box(8, 0, 6, 8, 5, 8, tone(pal, "Main", 0), yaw=r.uniform(0, 40))


def bile_pool(k, r, pal):
    """a glowing yellow pool in the floor: a darker rim, the lit bile inside (flat dressing, nothing collides)"""
    w, d = r.uniform(16, 26), r.uniform(10, 18)
    k.group = "dressing"
    k.box(0, 0, 0, w + 5, 0.8, d + 5, tone(pal, "Main", 0), yaw=r.uniform(0, 90), studs=False)
    k.box(0, 0.3, 0, w, 0.8, d, pal["Glow"], n="Glow", studs=False)


def flesh_bits(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        k.box(r.uniform(-6, 6), 0, r.uniform(-6, 6), r.uniform(2.5, 4.5), r.uniform(1.5, 3), r.uniform(2.5, 4.5), tone(pal, "Main", r.randrange(3)), yaw=r.uniform(0, 90), studs=False)


def lip_tooth(k, r, pal):
    """a small tooth on a terrace's lip"""
    k.group = "dressing"
    tip = k.beam((0, 0, 0), 4.5, r.uniform(5, 8), 4.5, BONE, roll=r.uniform(-10, 10), studs=False)
    k.beam(tip, 2.5, 3.5, 2.5, BONE_SHADE, studs=False)


def tall_fang(k, r, pal):
    """the land's tall piece, for the first terrace: a great fang"""
    k.group = "gum"
    k.box(0, 0, 0, 18, 5, 18, tone(pal, "Main", 1))
    tip = (0, 5, 0)
    lean = r.uniform(-8, 8)
    for i, w in enumerate((12, 11, 10, 8, 6, 4)):
        k.group = "root" if i < 2 else f"fang{i}"
        tip = k.beam(tip, w, 12, w, BONE if i % 2 == 0 else BONE_SHADE, roll=lean * (0.2 + 0.15 * i), studs=i < 2)


BEAST_ASSETS = {
    "tooth_spike": (tooth_spike, "big", "tooth"), "flesh_mound": (flesh_mound, "big", "flesh mound"),
    "gut_polyp": (gut_polyp, "big", "glowing polyp"), "tooth_row": (tooth_row, "mid", "row of teeth"),
    "flesh_lump": (flesh_lump, "mid", "flesh lump"), "bile_pool": (bile_pool, "small", "bile pool"),
    "flesh_bits": (flesh_bits, "small", "flesh bits"), "lip_tooth": (lip_tooth, "small", "small tooth"),
    "tall_fang": (tall_fang, "mid", "great fang"),
}


# ---------------------------------------------------------------- the Beast's set pieces (never break)
RISE = 100.0  # set by the generator before each rib arch: how high it may stand over the floor (kept under the surface)


def rib_arch(k, r, span, land=0):
    """a rib of the beast arching over the lane: thick ivory blocks along a curve from one side's floor to the
    other's, a darker joint every few, and a short stub of the next rib beside it at the top"""
    rise = min(RISE, span * 0.55)
    thick = 16.0
    pts = [(-span / 2 * math.cos(math.pi * i / 64), rise * math.sin(math.pi * i / 64)) for i in range(65)]
    length = sum(math.dist(pts[i], pts[i + 1]) for i in range(64))
    n = max(9, math.ceil(length / (thick * 1.6)))  # pieces long enough to touch: one unbroken rib, not a dotted line
    piece = length / n * 1.12
    for j in range(n):
        a = math.pi * (j + 0.5) / n
        x, y = -span / 2 * math.cos(a), rise * math.sin(a)
        tang = math.degrees(math.atan2(rise * math.cos(a), span / 2 * math.sin(a)))
        c = BONE_SHADE if j % 4 == 0 else BONE
        k.box(x, y - thick / 2, 0, piece, thick, thick * 1.2, c, n="Brick", studs=j % 4 != 0)
        k.b[-1] = (k.b[-1][0], k.b[-1][1], k.b[-1][2], k.b[-1][3], props.axes(0, 0, tang), k.b[-1][5], k.b[-1][6])
    for side in (-1, 1):  # the feet: knuckles of bone where the rib meets the floor
        k.box(side * span / 2 * 0.98, 0, 0, 26, 14, 22, BONE_SHADE)


def bile_spring(k, r, land=0):
    """the room's lit piece: a wide glowing bile pool in a ring of flesh, bubbles rising from it"""
    pal = BEAST_PALS[0]
    for j in range(10):
        a = j / 10 * math.tau
        k.box(math.cos(a) * 26, 0, math.sin(a) * 22, 16, r.uniform(6, 10), 14, tone(pal, "Main", j % 3), yaw=-math.degrees(a))
    k.box(0, 0.5, 0, 44, 1.2, 36, BEAST_GLOW, n="Glow", studs=False)
    for j in range(3):
        k.box(r.uniform(-10, 10), 2, r.uniform(-8, 8), 6, 6, 6, (255, 236, 150), n="Smoke", studs=False)


def great_tooth(k, r, land=0):
    """the room's other piece: a cluster of three great teeth out of one gum, the tallest leaning over the lane"""
    pal = BEAST_PALS[0]
    k.box(0, 0, 0, 40, 8, 34, tone(pal, "Main", 1), yaw=r.uniform(0, 30))
    k.box(0, 8, 0, 30, 4, 24, tone(pal, "Main", 2), yaw=r.uniform(0, 30))
    for x, z, h, w, lean in ((0, 0, 86, 16, 8), (-14, 6, 58, 12, -6), (13, -7, 48, 11, 4)):
        tip = (x, 11, z)
        for i in range(6):
            w_ = w * (1 - i * 0.13)
            tip = k.beam(tip, w_, h / 6, w_, BONE if i % 2 == 0 else BONE_SHADE, roll=lean * (0.2 + 0.2 * i), studs=i < 2)


def far_fish(k, r, land=0):
    """the huge dark fish far off (the card): a blocky silhouette swimming across, a body of a few big boxes, a tail, fins
    and a jaw; dark, so it reads as a shape against the haze. Nothing collides with it"""
    c = SHADOW
    k.box(0, -14, 0, 70, 30, 40, c, studs=False)  # the body
    k.box(40, -11, 0, 30, 24, 32, c, studs=False)  # the head
    k.box(62, -6, 0, 18, 12, 24, c, studs=False)  # the jaw, open a little
    k.box(60, -20, 0, 16, 6, 22, c, studs=False)
    k.box(-45, -9, 0, 28, 18, 26, c, studs=False)  # the tail's root
    k.box(-62, -4, 0, 14, 10, 14, c, studs=False)
    for y, pitch in ((10, 35), (-26, -35)):  # the tail's two lobes
        k.beam((-68, y, 0), 10, 30, 6, c, roll=90 + pitch, studs=False)
    k.beam((0, 15, 0), 8, 24, 20, c, roll=-25, studs=False)  # the back fin
    for side in (-1, 1):
        k.beam((24, -18, side * 18), 6, 22, 14, c, pitch=side * 55, studs=False)  # side fins


# ================================================================ Starfall Trench (card 5A)
# A night trench in violet: purple crystal clusters, falling stars and meteors with glowing trails, pale crystal steps.
# Kept apart from the main dive's Twilight (pale lilac water, crystals): the walls are the darkest thing, standing against
# a lit mid-violet haze (the card), the floor an indigo, the crystals a pinker purple well over the floor (the look check,
# 2026-12-06: one violet everywhere read as nothing), the light from white-gold stars and the meteors' orange.
STAR_FLOOR = (76, 74, 156)  # the floor and the wall tops: indigo (L* about 35)
STAR_FACE = (42, 30, 88)  # the walls' sides, the darkest (about 15)
STAR_WATER = (120, 96, 190)  # the lit violet haze the cliffs fade into (about 45)
STAR_GLOW = (255, 244, 200)  # a star: white-gold
METEOR = (255, 140, 60)  # a meteor's trail and its cracks
CHAR = (58, 44, 62)  # a fallen meteor's crust
PALE = (214, 204, 246)  # the pale crystal steps
PALE_SHADE = (178, 164, 226)


def _spal(dark, main, light, pop):
    return {"Main": [_h(dark), _h(main), _h(light)], "Stone": [STAR_FACE, STAR_FLOOR], "Cap": STAR_FLOOR, "Pop": _h(pop),
            "Glow": STAR_GLOW, "Soft": [_h(light)]}


STAR_PALS = [_spal("#8c46c8", "#be6ef0", "#e8aaff", "#ffd27a"),  # pink-purple crystal (L* about 58), gold star
             _spal("#7a44c8", "#a86ae8", "#d8b4ff", "#ff9a52")]  # violet crystal, meteor orange


def star_crystal(k, r, pal):
    """a clump of chunky purple prisms standing almost upright, the tallest with a lit tip: the card's crystal clusters"""
    k.group = "base"
    k.box(0, 0, 0, 18, 4, 16, tone(pal, "Main", 0), yaw=r.uniform(0, 40))
    for j in range(r.randint(3, 5)):
        k.group = f"prism{j}"
        a = j * 85 + r.uniform(-20, 20)
        foot = props.turn((r.uniform(2, 6), 3, 0), yaw=a)
        h = 36 if j == 0 else r.uniform(14, 26)
        w = 8 if j == 0 else r.uniform(5, 7)
        tip = k.beam(foot, w, h * 0.6, w, tone(pal, "Main", 1), pitch=r.uniform(4, 14), yaw=a)
        tip = k.beam(tip, w * 0.7, h * 0.3, w * 0.7, tone(pal, "Main", 2), pitch=r.uniform(4, 14), yaw=a)
        if j == 0:
            k.beam(tip, w * 0.4, h * 0.12, w * 0.4, pal["Glow"], pitch=8, yaw=a, n="Glow", studs=False)


def meteor_rock(k, r, pal):
    """a fallen meteor half sunk in the floor: a dark crust of blocks in a low crater rim, orange cracks lit in it"""
    k.group = "rim"
    for j in range(8):
        a = j / 8 * math.tau
        k.box(math.cos(a) * 17, 0, math.sin(a) * 15, 12, r.uniform(3, 6), 10, tone(pal, "Stone", 1), yaw=-math.degrees(a))
    k.group = "rock"
    k.box(0, 0, 0, 22, 14, 20, CHAR, yaw=r.uniform(0, 60))
    k.box(r.uniform(-3, 3), 13, r.uniform(-3, 3), 15, 9, 14, CHAR, yaw=r.uniform(0, 60))
    k.group = "cracks"
    k.box(0, 6, 0, 23, 1.6, 4, METEOR, yaw=r.uniform(0, 180), n="Glow", studs=False)
    k.box(0, 15, 0, 3.5, 1.4, 16, METEOR, yaw=r.uniform(0, 180), n="Glow", studs=False)


def crystal_steps(k, r, pal):
    """the card's pale crystal steps: flat pale slabs climbing one on another, each a little smaller, the top one lit"""
    y = 0.0
    n = r.randint(4, 6)
    for j in range(n):
        k.group = f"step{j}"
        w = 26 - j * 3.5
        k.box(j * 3.0, y, r.uniform(-1, 1), w, 4, w * 0.7, PALE if j % 2 else PALE_SHADE, yaw=r.uniform(-8, 8))
        y += 4
    k.group = "top"
    k.box(n * 3.0, y, 0, 4, 4, 4, pal["Glow"], n="Glow", studs=False)


def shard_row(k, r, pal):
    """a short row of purple shards on a ridge: the middling piece"""
    k.group = "ridge"
    k.box(0, 0, 0, 32, 4, 10, tone(pal, "Stone", 0))
    for i in range(4):
        k.group = f"shard{i}"
        h = r.uniform(9, 17)
        tip = k.beam((-12 + i * 8, 4, 0), 5, h * 0.7, 5, tone(pal, "Main", 1), roll=r.uniform(-10, 10))
        k.beam(tip, 3, h * 0.3, 3, tone(pal, "Main", 2), roll=r.uniform(-10, 10), studs=False)


def crater_lump(k, r, pal):
    """a scorched lump of floor: two dark blocks and a crust"""
    k.group = "lump"
    k.box(0, 0, 0, 14, 6, 12, tone(pal, "Stone", 0), yaw=r.uniform(0, 40))
    k.box(r.uniform(-3, 3), 6, r.uniform(-3, 3), 9, 4, 8, CHAR, yaw=r.uniform(0, 40))


def star_bits(k, r, pal):
    """fallen star dust: two to four tiny lit cubes on the floor"""
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        s = r.uniform(1.0, 1.8)
        k.box(r.uniform(-7, 7), 0, r.uniform(-7, 7), s, s, s, pal["Glow"], yaw=r.uniform(0, 90), n="Glow", studs=False)


def rubble(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        k.box(r.uniform(-6, 6), 0, r.uniform(-6, 6), r.uniform(2.5, 4.5), r.uniform(1.5, 3), r.uniform(2.5, 4.5), tone(pal, "Main", r.randrange(2)), yaw=r.uniform(0, 90), studs=False)


def lip_shard(k, r, pal):
    """a small purple shard on a terrace's lip"""
    k.group = "dressing"
    tip = k.beam((0, 0, 0), 3.5, r.uniform(5, 8), 3.5, tone(pal, "Main", 1), roll=r.uniform(-12, 12), studs=False)
    k.beam(tip, 2, 3, 2, tone(pal, "Main", 2), studs=False)


def star_spire(k, r, pal):
    """the land's tall piece: a pale crystal column stepping in, a star lit on its top"""
    k.group = "foot"
    k.box(0, 0, 0, 14, 4, 14, STAR_FACE)
    tip = (0, 4, 0)
    for i, w in enumerate((10, 9, 8, 6, 5)):
        k.group = "root" if i < 2 else f"seg{i}"
        tip = k.beam(tip, w, 12, w, PALE if i % 2 == 0 else PALE_SHADE, roll=r.uniform(-3, 3), yaw=45, studs=i < 2)
    k.group = "star"
    k.box(tip[0], tip[1], tip[2], 6, 6, 6, pal["Glow"], yaw=45, n="Glow", studs=False)


STAR_ASSETS = {
    "star_crystal": (star_crystal, "big", "star crystal"), "meteor_rock": (meteor_rock, "big", "fallen meteor"),
    "crystal_steps": (crystal_steps, "big", "crystal steps"), "shard_row": (shard_row, "mid", "row of shards"),
    "crater_lump": (crater_lump, "mid", "crater lump"), "star_bits": (star_bits, "small", "star dust"),
    "rubble": (rubble, "small", "rubble"), "lip_shard": (lip_shard, "small", "small shard"),
    "star_spire": (star_spire, "mid", "star spire"),
}


def _trail(k, head, length, size, colour, fall=(-0.55, 0.83)):
    """a falling thing's trail: three long thin lit pieces end to end up and back from its head along `fall` (x, y),
    thinning, so it reads as a streak (spaced cubes read as stepping tiles, the look check 2026-12-06)"""
    roll = math.degrees(math.atan2(-fall[0], fall[1]))  # turns a piece's length (y) onto the fall line
    tip = (head[0], head[1], head[2])
    for j, (f, w) in enumerate(((0.3, 0.75), (0.33, 0.5), (0.37, 0.28))):
        tip = k.beam(tip, size * w, length * f, size * w, STAR_GLOW if j == 0 else colour, roll=roll, n="Glow", studs=False)


def meteor_gate(k, r, span, land=0):
    """the trench's gate: two pale crystal columns flanking the neck, a meteor falling between them high over the lane,
    its orange trail streaming up and back"""
    for side in (-1, 1):
        x = side * span * 0.42
        tip = (x, 0, 0)
        for i, w in enumerate((16, 14, 12, 9)):
            tip = k.beam(tip, w, min(RISE, 90) / 4, w, PALE if i % 2 == 0 else PALE_SHADE, roll=side * 3, studs=i < 2)
        k.box(tip[0], tip[1], tip[2], 7, 7, 7, STAR_GLOW, n="Glow", studs=False)
    y = min(RISE, 90) * 0.8
    k.box(span * 0.08, y - 7, 0, 14, 14, 14, CHAR, yaw=30)
    k.box(span * 0.08, y - 4, 0, 10, 10, 10, METEOR, yaw=10, n="Glow", studs=False)
    _trail(k, (span * 0.08, y, 0), min(span * 0.5, 160), 9, METEOR)


def falling_star(k, r, land=0):
    """the room's lit piece: a star come down into a crater of purple crystals, its trail still hanging over it"""
    for j in range(9):
        a = j / 9 * math.tau
        k.box(math.cos(a) * 24, 0, math.sin(a) * 20, 12, r.uniform(5, 9), 11, tone(STAR_PALS[0], "Main", j % 2), yaw=-math.degrees(a))
    k.box(0, 0, 0, 16, 10, 16, STAR_GLOW, yaw=45, n="Glow", studs=False)
    k.box(0, 4, 0, 24, 3, 6, STAR_GLOW, yaw=45, n="Glow", studs=False)  # the star's points
    k.box(0, 4, 0, 6, 3, 24, STAR_GLOW, yaw=45, n="Glow", studs=False)
    _trail(k, (0, 14, 0), 110, 10, (255, 214, 120))


def crystal_stair(k, r, land=0):
    """the room's other piece: a tall flight of pale crystal steps winding up round a purple column"""
    k.box(0, 0, 0, 14, 70, 14, tone(STAR_PALS[0], "Main", 1))
    k.box(0, 70, 0, 8, 10, 8, STAR_GLOW, n="Glow", studs=False)
    for j in range(12):
        a = j * 0.6
        k.box(math.cos(a) * 16, j * 6, math.sin(a) * 16, 14, 3, 9, PALE if j % 2 else PALE_SHADE, yaw=-math.degrees(a))


def comet(k, r, land=0):
    """the far piece: a comet crossing the trench high up, a pale head and a long tail. Nothing collides with it"""
    k.box(0, -8, 0, 16, 16, 16, STAR_GLOW, yaw=45, n="Glow", studs=False)
    for j in range(1, 14):
        s = 13 * (1 - j / 16)
        k.box(-j * 13, -s / 2 + j * 2.0, 0, 12, s, s, (230, 220, 255) if j % 2 else (180, 160, 250), n="Glow", studs=False)


# ================================================================ shared helpers for the later areas
def _rbox(k, centre, w, h, d, c, roll=0.0, pitch=0.0, yaw=0.0, n="Brick", studs=False):
    """a box centred on `centre`, turned (roll about z, pitch about x, yaw about y)"""
    up = props.axes(pitch, yaw, roll)[1]
    k.beam((centre[0] - up[0] * h / 2, centre[1] - up[1] * h / 2, centre[2] - up[2] * h / 2), w, h, d, c, pitch=pitch, roll=roll, yaw=yaw, n=n, studs=studs)


def _arc(k, span, rise, thick, colour, z=0.0, n="Brick", studs=False):
    """pieces end to end along a half-ellipse over the neck (span wide, rise high), each turned along the curve and long
    enough to touch its neighbours: one unbroken band. colour(j) gives each piece's colour"""
    pts = [(-span / 2 * math.cos(math.pi * i / 64), rise * math.sin(math.pi * i / 64)) for i in range(65)]
    length = sum(math.dist(pts[i], pts[i + 1]) for i in range(64))
    m = max(5, math.ceil(length / (thick * 1.6)))
    piece = length / m * 1.12
    out = []
    for j in range(m):
        a = math.pi * (j + 0.5) / m
        x, y = -span / 2 * math.cos(a), rise * math.sin(a)
        tang = math.degrees(math.atan2(rise * math.cos(a), span / 2 * math.sin(a)))
        _rbox(k, (x, y, z), thick, piece, thick, colour(j), roll=tang - 90.0, n=n, studs=studs)
        out.append((x, y, a))
    return out


def _gear(k, cx, cy, z, radius, teeth, thick, c, tooth_c, hub_c, d=None):
    """a gear standing on edge across the lane (its face toward the riders): a ring of pieces, teeth outward, three
    spokes and a hub"""
    d = d or thick
    ring = max(8, int(radius * 0.8))
    for j in range(ring):
        a = math.tau * (j + 0.5) / ring
        _rbox(k, (cx + math.cos(a) * radius, cy + math.sin(a) * radius, z), thick, math.tau * radius / ring * 1.15, d, c, roll=math.degrees(a))
    for j in range(teeth):
        a = math.tau * j / teeth
        r_ = radius + thick * 0.9
        _rbox(k, (cx + math.cos(a) * r_, cy + math.sin(a) * r_, z), thick * 0.9, thick * 1.1, d * 0.9, tooth_c, roll=math.degrees(a) - 90.0)
    for j in range(3):
        a = math.tau * j / 3 + 0.3
        _rbox(k, (cx + math.cos(a) * radius / 2, cy + math.sin(a) * radius / 2, z), thick * 0.6, radius, d * 0.7, c, roll=math.degrees(a) - 90.0)
    _rbox(k, (cx, cy, z), thick * 1.6, thick * 1.6, d * 1.3, hub_c)


# ================================================================ Glitch Sea (card 4A)
# A broken digital sea: a dark violet floor, neon green and pink checker blocks floating and stacked, cyan wireframe
# arches over the lane, lit tiles in the floor. The walls the darkest, a lit violet haze, the neons the only bright things.
GLITCH_FLOOR = (90, 84, 140)  # the floor and the wall tops (L* about 37)
GLITCH_FACE = (30, 24, 56)  # the walls' sides, the darkest (about 10)
GLITCH_WATER = (56, 40, 96)  # a dark haze (about 20), well under Starfall's lit violet next door: the neons carry it
NEON_GREEN = (60, 255, 120)
NEON_PINK = (255, 60, 200)
NEON_CYAN = (60, 240, 255)
VOID = (24, 20, 36)  # a pixel's black


def _gpal(dark, main, light, pop):
    return {"Main": [_h(dark), _h(main), _h(light)], "Stone": [GLITCH_FACE, GLITCH_FLOOR], "Cap": GLITCH_FLOOR, "Pop": _h(pop),
            "Glow": NEON_GREEN, "Soft": [_h(light)]}


GLITCH_PALS = [_gpal("#2a2440", "#4a3e78", "#7a68b8", "#ff3cc8"),  # violet blocks, pink
               _gpal("#20283a", "#3a4a70", "#6a84b0", "#3cff78")]  # blue-grey blocks, green


def checker_stack(k, r, pal):
    """the card's stacked checker blocks: big cubes heaped crooked, each a neon or a black, the top ones floating a little
    apart as if the picture had slipped"""
    y = 0.0
    for j in range(r.randint(3, 5)):
        k.group = f"block{j}"
        s = r.uniform(9, 14) - j * 1.2
        lit = (j + r.randint(0, 1)) % 2 == 0
        c = r.choice((NEON_GREEN, NEON_PINK)) if lit else VOID
        k.box(r.uniform(-4, 4), y, r.uniform(-4, 4), s, s, s, c, yaw=r.choice((0, 0, 15, -15)), n="Glow" if lit else "Brick", studs=not lit)
        y += s + (r.uniform(1, 4) if j >= 2 else 0)


def wire_cube(k, r, pal):
    """a wireframe cube: twelve thin cyan edges round a dark core block floating inside"""
    S = r.uniform(18, 24)
    y0 = r.uniform(2, 6)
    k.group = "frame"
    for a in (-1, 1):
        for b in (-1, 1):
            k.box(a * S / 2, y0, b * S / 2, 1.4, S, 1.4, NEON_CYAN, n="Glow", studs=False)  # the uprights
        k.box(0, y0 + (S if a > 0 else 0) - 0.7, -S / 2, S, 1.4, 1.4, NEON_CYAN, n="Glow", studs=False)
        k.box(0, y0 + (S if a > 0 else 0) - 0.7, S / 2, S, 1.4, 1.4, NEON_CYAN, n="Glow", studs=False)
        k.box(-S / 2, y0 + (S if a > 0 else 0) - 0.7, 0, 1.4, 1.4, S, NEON_CYAN, n="Glow", studs=False)
        k.box(S / 2, y0 + (S if a > 0 else 0) - 0.7, 0, 1.4, 1.4, S, NEON_CYAN, n="Glow", studs=False)
    k.group = "core"
    k.box(0, y0 + S * 0.3, 0, S * 0.45, S * 0.45, S * 0.45, tone(pal, "Main", 1), yaw=r.uniform(0, 45))
    k.group = "stand"
    k.box(0, 0, 0, 6, y0 + S * 0.3, 6, VOID)


def pixel_tower(k, r, pal):
    """a column of cubes, each slid sideways off the last (a glitch), a lit cube on top"""
    x = z = 0.0
    y = 0.0
    for j in range(r.randint(5, 7)):
        k.group = f"px{j}"
        s = 10 - j * 0.6
        k.box(x, y, z, s, s, s, tone(pal, "Main", j % 3))
        x += r.choice((-1, 1)) * r.uniform(0, 3.5)
        z += r.choice((-1, 1)) * r.uniform(0, 2)
        y += s
    k.group = "top"
    k.box(x, y, z, 6, 6, 6, pal["Pop"], n="Glow", studs=False)


def glitch_slab(k, r, pal):
    """a raised slab with a checker of lit and dark squares on top: the middling piece"""
    k.group = "slab"
    k.box(0, 0, 0, 24, 3, 18, tone(pal, "Main", 0))
    k.group = "squares"
    c = r.choice((NEON_GREEN, NEON_PINK))
    for a in range(3):
        for b in range(2):
            if (a + b) % 2 == 0:
                k.box(-8 + a * 8, 3, -4.5 + b * 9, 7.6, 0.6, 8.6, c, n="Glow", studs=False)


def float_bits(k, r, pal):
    """three or four cubes hanging still in the water at different heights over a dark base"""
    k.group = "base"
    k.box(0, 0, 0, 12, 3, 12, VOID)
    for j in range(r.randint(3, 4)):
        k.group = f"bit{j}"
        s = r.uniform(4, 7)
        lit = j == 0
        k.box(r.uniform(-6, 6), r.uniform(6, 22), r.uniform(-6, 6), s, s, s, pal["Pop"] if lit else tone(pal, "Main", 2), yaw=r.uniform(0, 45), n="Glow" if lit else "Brick", studs=False)


def pixel_bits(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        s = r.uniform(1.2, 2.2)
        k.box(r.uniform(-7, 7), r.uniform(0, 3), r.uniform(-7, 7), s, s, s, r.choice((NEON_GREEN, NEON_PINK, NEON_CYAN)), n="Glow", studs=False)


def lit_tile(k, r, pal):
    """a lit square in the floor (the card's green and pink floor tiles): flat, nothing collides"""
    k.group = "dressing"
    s = r.choice((8, 8, 16))
    k.box(0, 0, 0, s, 0.5, s, r.choice((NEON_GREEN, NEON_PINK)), n="Glow", studs=False)


def dark_bits(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        s = r.uniform(2, 4)
        k.box(r.uniform(-6, 6), 0, r.uniform(-6, 6), s, s, s, tone(pal, "Main", r.randrange(2)), studs=False)


def lip_pixel(k, r, pal):
    k.group = "dressing"
    k.box(0, 0, 0, 4, 4, 4, tone(pal, "Main", 1), studs=False)
    if r.random() < 0.4:
        k.box(0, 4, 0, 2.5, 2.5, 2.5, pal["Pop"], n="Glow", studs=False)


def pixel_spire(k, r, pal):
    """the land's tall piece: a stack of shrinking cubes, every third one lit"""
    y = 0.0
    for j in range(7):
        k.group = "root" if j < 2 else f"px{j}"
        s = 11 - j
        lit = j % 3 == 2
        k.box(r.uniform(-1, 1) * (j > 2), y, 0, s, s, s, NEON_CYAN if lit else tone(pal, "Main", j % 2 + 1), n="Glow" if lit else "Brick", studs=j < 2)
        y += s


GLITCH_ASSETS = {
    "checker_stack": (checker_stack, "big", "checker stack"), "wire_cube": (wire_cube, "big", "wireframe cube"),
    "pixel_tower": (pixel_tower, "big", "pixel tower"), "glitch_slab": (glitch_slab, "mid", "checker slab"),
    "float_bits": (float_bits, "mid", "floating cubes"), "pixel_bits": (pixel_bits, "small", "loose pixels"),
    "lit_tile": (lit_tile, "small", "lit tile"), "dark_bits": (dark_bits, "small", "dark cubes"),
    "lip_pixel": (lip_pixel, "small", "pixel"), "pixel_spire": (pixel_spire, "mid", "pixel spire"),
}


def wire_arch(k, r, span, land=0):
    """the card's cyan wireframe arch over the lane: two thin lit arcs, one behind the other, joined by rungs"""
    rise = min(RISE, span * 0.5)
    front = _arc(k, span, rise, 2.2, lambda j: NEON_CYAN, z=-7, n="Glow")
    _arc(k, span, rise, 2.2, lambda j: NEON_CYAN, z=7, n="Glow")
    for x, y, a in front[::3]:
        k.box(x, y - 1, 0, 1.6, 1.6, 14, NEON_CYAN, n="Glow", studs=False)
    for side in (-1, 1):
        k.box(side * span / 2 * 0.98, 0, 0, 12, 6, 18, VOID)


def missing_block(k, r, land=0):
    """the room's piece: a huge cube in the broken-picture checker of pink and black, a corner bitten out of it, the
    pieces of that corner floating off"""
    s = 9.0
    for a in range(4):
        for b in range(4):
            for c in range(4):
                if a == 3 and b == 3 and c >= 2:
                    continue  # the bitten corner
                if 0 < a < 3 and 0 < b < 3 and 0 < c < 3:
                    continue  # nothing inside
                lit = (a + b + c) % 2 == 0
                k.box((a - 1.5) * s, b * s, (c - 1.5) * s, s, s, s, NEON_PINK if lit else VOID, n="Glow" if lit else "Brick", studs=not lit)
    for j in range(3):
        k.box(1.5 * s + j * 7 + 6, 3.5 * s + j * 6, 0.5 * s + j * 3, s * 0.8, s * 0.8, s * 0.8, NEON_PINK if j % 2 else VOID, yaw=j * 20, n="Glow" if j % 2 else "Brick", studs=False)


def buffer_ring(k, r, land=0):
    """the room's other piece: a loading ring standing on edge, eight blocks round a circle, the lit ones fading behind
    the head (the Buffering Ray's sea)"""
    k.box(0, 0, 0, 20, 6, 14, VOID)
    k.box(0, 6, 0, 6, 6, 6, VOID)
    for j in range(8):
        a = math.tau * j / 8
        lit = j < 4
        c = (60, 240 - j * 45, 255) if lit else VOID
        _rbox(k, (math.cos(a) * 26, 38 + math.sin(a) * 26, 0), 9, 9, 9, c, roll=math.degrees(a), n="Glow" if lit else "Brick")


def missing_whale(k, r, land=0):
    """the far piece: a whale drawn in the broken-picture checker, pink and black blocks, hanging over the room"""
    for j, (x, w, h) in enumerate(((-60, 24, 22), (-36, 26, 30), (-10, 28, 36), (16, 28, 36), (42, 26, 30), (64, 18, 24))):
        lit = j % 2 == 0
        k.box(x, -h / 2, 0, w, h, 30, NEON_PINK if lit else VOID, n="Glow" if lit else "Brick", studs=False)
    k.box(-80, 6, 0, 14, 12, 8, VOID, studs=False)  # the tail's two lobes
    k.box(-80, -14, 0, 14, 12, 8, NEON_PINK, n="Glow", studs=False)


# ================================================================ Clockwork Deep (card 2B)
# A drowned machine: brass and rust, a big gear wall, a clock face, a factory chimney, warm orange light. Rust floor,
# dark iron-brown walls, an amber haze lighter than both; brass, copper and the furnaces' orange for the pieces.
CLOCK_FLOOR = (150, 96, 60)  # rust (L* about 45)
CLOCK_FACE = (78, 46, 30)  # dark iron brown (about 22)
CLOCK_WATER = (112, 68, 40)  # a smoky brown-orange haze (about 33): the brass and the furnaces stand out of it
BRASS = (214, 170, 70)
BRASS_SHADE = (176, 132, 52)
COPPER = (190, 110, 60)
IRON = (90, 80, 76)
EMBER = (255, 150, 50)


def _cpal(dark, main, light, pop):
    return {"Main": [_h(dark), _h(main), _h(light)], "Stone": [CLOCK_FACE, CLOCK_FLOOR], "Cap": CLOCK_FLOOR, "Pop": _h(pop),
            "Glow": EMBER, "Soft": [_h(light)]}


CLOCK_PALS = [_cpal("#8a6420", "#c89a3c", "#e6c46a", "#ff9632"),  # brass
              _cpal("#7a4a28", "#b46a3a", "#d8925a", "#ffb446")]  # copper


def gear_stand(k, r, pal):
    """a big gear standing on edge in a cradle of iron, half sunk in the floor"""
    k.group = "cradle"
    k.box(0, 0, 0, 34, 5, 12, IRON)
    k.group = "gear"
    _gear(k, 0, 18, 0, 15, 10, 4.5, tone(pal, "Main", 1), tone(pal, "Main", 2), tone(pal, "Main", 0), d=5)


def pipe_works(k, r, pal):
    """pipes: one up out of the floor, an elbow, one along, a valve wheel lit at the joint"""
    k.group = "pipe"
    h = r.uniform(18, 26)
    k.box(0, 0, 0, 7, h, 7, COPPER)
    k.box(0, h - 1, 0, 9, 3, 9, IRON)
    k.box(9, h - 4, 0, 18, 6, 6, COPPER)
    k.box(18, 0, 0, 6, h - 4, 6, COPPER)
    k.group = "valve"
    k.box(-5, h * 0.55, 0, 2, 9, 9, BRASS, studs=False)
    k.box(-6, h * 0.55 + 3.5, 0, 1.4, 2, 2, EMBER, n="Glow", studs=False)
    k.group = "foot"
    k.box(18, 0, 0, 10, 3, 10, IRON)


def furnace_stack(k, r, pal):
    """a short brick chimney stepping in, its mouth lit orange"""
    y = 0.0
    for j, (w, h) in enumerate(((18, 10), (14, 12), (11, 12), (9, 8))):
        k.group = f"tier{j}"
        k.box(0, y, 0, w, h, w, tone(pal, "Main", 0) if j % 2 else IRON)
        y += h
    k.group = "fire"
    k.box(0, y - 1.5, 0, 6.5, 2, 6.5, EMBER, n="Glow", studs=False)
    k.box(0, 3, 9.2, 7, 5, 1, EMBER, n="Glow", studs=False)


def bolt_pile(k, r, pal):
    """plates and bolts heaped: the middling piece"""
    y = 0.0
    for j in range(r.randint(3, 4)):
        k.group = f"plate{j}"
        w = r.uniform(10, 15)
        k.box(r.uniform(-3, 3), y, r.uniform(-3, 3), w, 2.4, w * 0.8, IRON if j % 2 else tone(pal, "Main", 1), yaw=r.uniform(0, 90))
        y += 2.4
    k.group = "bolt"
    k.box(0, y, 0, 3, 5, 3, BRASS)


def cog_lump(k, r, pal):
    """a gear lying flat on a rusty block"""
    k.group = "block"
    k.box(0, 0, 0, 14, 6, 12, CLOCK_FACE, yaw=r.uniform(0, 40))
    k.group = "cog"
    for j in range(8):
        a = j * 45 + r.uniform(0, 10)
        k.box(math.cos(math.radians(a)) * 5, 6, math.sin(math.radians(a)) * 5, 3, 2, 3, tone(pal, "Main", 2), yaw=-a, studs=False)
    k.box(0, 6, 0, 7, 2, 7, tone(pal, "Main", 1), studs=False)


def scrap(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        k.box(r.uniform(-6, 6), 0, r.uniform(-6, 6), r.uniform(2, 5), r.uniform(1, 2.5), r.uniform(2, 4), r.choice((IRON, COPPER, BRASS_SHADE)), yaw=r.uniform(0, 90), studs=False)


def ember_vent(k, r, pal):
    """a grate in the floor with orange light under it: flat, nothing collides"""
    k.group = "dressing"
    k.box(0, 0, 0, 12, 0.6, 9, IRON, studs=False)
    for j in range(3):
        k.box(-3.5 + j * 3.5, 0.3, 0, 1.6, 0.6, 7, EMBER, n="Glow", studs=False)


def lip_bolt(k, r, pal):
    k.group = "dressing"
    k.box(0, 0, 0, 3.5, 4, 3.5, IRON, studs=False)
    k.box(0, 4, 0, 4.5, 1.2, 4.5, BRASS, studs=False)


def tall_chimney_c(k, r, pal):
    """the land's tall piece: the card's factory chimney, brick, banded in iron, a glow at its top"""
    y = 0.0
    for j in range(5):
        k.group = "root" if j < 2 else f"seg{j}"
        w = 11 - j * 0.8
        k.box(0, y, 0, w, 12, w, tone(pal, "Main", 0) if j % 2 == 0 else COPPER, studs=j < 2)
        y += 12
        k.box(0, y - 1, 0, w + 1.5, 2, w + 1.5, IRON, studs=False)
    k.group = "top"
    k.box(0, y, 0, 6, 2, 6, EMBER, n="Glow", studs=False)


CLOCK_ASSETS = {
    "gear_stand": (gear_stand, "big", "standing gear"), "pipe_works": (pipe_works, "big", "pipes"),
    "furnace_stack": (furnace_stack, "big", "furnace"), "bolt_pile": (bolt_pile, "mid", "bolt pile"),
    "cog_lump": (cog_lump, "mid", "cog on a block"), "scrap": (scrap, "small", "scrap"),
    "ember_vent": (ember_vent, "small", "ember vent"), "lip_bolt": (lip_bolt, "small", "bolt"),
    "tall_chimney_c": (tall_chimney_c, "mid", "chimney"),
}


def gear_arch(k, r, span, land=0):
    """the gate: half a great brass gear arching over the neck, teeth outward, on two iron feet"""
    rise = min(RISE, span * 0.5)
    pts = _arc(k, span, rise, 12.0, lambda j: BRASS if j % 3 else BRASS_SHADE)
    for x, y, a in pts[1::2]:  # the teeth, standing out of the curve along its outward normal
        nx, ny = math.cos(a) * -rise, math.sin(a) * span / 2
        L = math.hypot(nx, ny)
        nx, ny = nx / L, ny / L
        _rbox(k, (x + nx * 10, y + ny * 10, 0), 9, 10, 10, BRASS_SHADE, roll=math.degrees(math.atan2(-nx, ny)))
    for side in (-1, 1):
        k.box(side * span / 2 * 0.98, 0, 0, 24, 14, 20, IRON)


def clock_tower(k, r, land=0):
    """the room's piece: the card's clock, a square brick tower with a great dial facing the riders, its hands lit"""
    k.box(0, 0, 0, 30, 70, 24, CLOCK_FACE)
    k.box(0, 70, 0, 34, 4, 28, IRON)
    k.box(0, 74, 0, 20, 12, 16, COPPER)
    for roll in (0, 45):  # the dial: two squares crossed, an eight-sided face, on the side the riders come from
        _rbox(k, (0, 50, -13), 24, 24, 2, (236, 220, 180), roll=roll)
    _rbox(k, (0, 55, -14.5), 1.8, 10, 1, EMBER, n="Glow")  # the hour hand
    _rbox(k, (4, 50, -14.5), 1.4, 14, 1, EMBER, roll=-110, n="Glow")  # the minute hand
    for j in range(12):
        a = math.tau * j / 12
        k.box(math.cos(a) * 10, 50 + math.sin(a) * 10 - 1, -14.5, 2, 2, 1, BRASS, studs=False)


def gear_wall(k, r, land=0):
    """the room's other piece: the card's gear wall, three gears of three sizes meshing on an iron frame, a lit boss on
    each"""
    k.box(0, 0, 0, 70, 6, 10, IRON)
    for cx, cy, rad, c in ((-18, 30, 20, BRASS), (18, 22, 13, COPPER), (6, 54, 10, BRASS_SHADE)):
        _gear(k, cx, cy, 0, rad, int(rad * 0.7), 4.5, c, BRASS_SHADE, IRON, d=5)
        _rbox(k, (cx, cy, -3.5), 3, 3, 2, EMBER, n="Glow")


def great_gear(k, r, land=0):
    """the far piece: one huge gear turning over the side of the last room, dark against the amber haze"""
    _gear(k, 0, 0, 0, 40, 18, 9, (110, 70, 40), (96, 60, 34), (70, 44, 28), d=8)


# ================================================================ The Golden Core (card 5B)
# The dive's end: gold walls, a molten gold river down the lane, a blazing white-gold sun ahead. A dark bronze floor so
# the river and the gold stand out, gold walls lighter than it, a bright warm haze.
GOLD_FLOOR = (96, 62, 34)  # dark bronze (L* about 30)
GOLD_FACE = (196, 140, 40)  # the walls' sides: gold (about 61)
GOLD_WATER = (250, 228, 176)  # a blinding pale-gold haze (about 91): the gold stands darker against it
GOLD = (240, 190, 60)
GOLD_SHADE = (200, 150, 40)
MOLTEN = (255, 200, 60)
SUN = (255, 248, 220)


def _opal(dark, main, light, pop):
    return {"Main": [_h(dark), _h(main), _h(light)], "Stone": [GOLD_FLOOR, GOLD_FACE], "Cap": GOLD_FLOOR, "Pop": _h(pop),
            "Glow": MOLTEN, "Soft": [_h(light)]}


GOLD_PALS = [_opal("#b47e22", "#e8b83a", "#ffd970", "#fff0b4"),  # gold
             _opal("#8a5a26", "#c88e3a", "#eab86a", "#ffd23c")]  # bronze-gold


def gold_heap(k, r, pal):
    """gold blocks heaped: big cubes in three golds, tumbled"""
    y = 0.0
    for i, (n, size) in enumerate(((3, 10), (2, 9), (1, 9))):
        k.group = f"tier{i}"
        off = (n - 1) * size / 2
        for a in range(n):
            for b in range(n):
                if n > 2 and r.random() < 0.25:
                    continue
                k.box(a * size - off + r.uniform(-1.5, 1.5), y, b * size - off + r.uniform(-1.5, 1.5), size, size * 0.8, size, tone(pal, "Main", (i + a + b) % 3), yaw=r.uniform(-12, 12))
        y += size * 0.8


def ingot_stack(k, r, pal):
    """ingots stacked crosswise, each layer turned a quarter"""
    y = 0.0
    for j in range(r.randint(3, 5)):
        k.group = f"layer{j}"
        for i in (-1, 1):
            if j % 2:
                k.box(i * 3.5, y, 0, 6, 3, 14, tone(pal, "Main", 1 + j % 2))
            else:
                k.box(0, y, i * 3.5, 14, 3, 6, tone(pal, "Main", 1 + j % 2))
        y += 3


def vein_rock(k, r, pal):
    """a dark rock with gold veins lit in it"""
    k.group = "rock"
    k.box(0, 0, 0, 22, 14, 18, (70, 46, 28), yaw=r.uniform(0, 60))
    k.box(r.uniform(-3, 3), 13, r.uniform(-3, 3), 14, 9, 12, (84, 56, 32), yaw=r.uniform(0, 60))
    k.group = "veins"
    k.box(0, 5, 0, 23, 1.6, 3, MOLTEN, yaw=r.uniform(0, 180), n="Glow", studs=False)
    k.box(0, 14, 0, 3, 1.4, 15, MOLTEN, yaw=r.uniform(0, 180), n="Glow", studs=False)


def gold_spire_o(k, r, pal):
    """a stepped gold column with a lit crack up one side"""
    y = 0.0
    for j, w in enumerate((14, 12, 10, 8)):
        k.group = f"step{j}"
        k.box(0, y, 0, w, 9, w, tone(pal, "Main", j % 3))
        y += 9
    k.group = "crack"
    k.box(5.2, 2, 0, 1, y - 6, 2, MOLTEN, n="Glow", studs=False)


def nugget_pile(k, r, pal):
    k.group = "pile"
    for _ in range(r.randint(3, 5)):
        s = r.uniform(3, 6)
        k.box(r.uniform(-5, 5), 0, r.uniform(-5, 5), s, s * 0.8, s, tone(pal, "Main", r.randrange(3)), yaw=r.uniform(0, 90))


def gold_bits(k, r, pal):
    k.group = "dressing"
    for _ in range(r.randint(2, 4)):
        s = r.uniform(1.5, 3)
        k.box(r.uniform(-7, 7), 0, r.uniform(-7, 7), s, s * 0.6, s, tone(pal, "Main", r.randrange(3)), yaw=r.uniform(0, 90), studs=False)


def molten_pool(k, r, pal):
    k.group = "dressing"
    w, d = r.uniform(12, 20), r.uniform(8, 14)
    k.box(0, 0, 0, w + 4, 0.8, d + 4, (70, 46, 28), yaw=r.uniform(0, 90), studs=False)
    k.box(0, 0.3, 0, w, 0.8, d, MOLTEN, n="Glow", studs=False)


def lip_nugget(k, r, pal):
    k.group = "dressing"
    k.box(0, 0, 0, 4, 3, 4, tone(pal, "Main", 1), yaw=r.uniform(0, 45), studs=False)


def gold_obelisk(k, r, pal):
    """the land's tall piece: a gold obelisk stepping in, a lit cap"""
    k.group = "foot"
    k.box(0, 0, 0, 14, 4, 14, GOLD_FLOOR)
    tip = (0, 4, 0)
    for i, w in enumerate((9, 8, 7, 6, 4)):
        k.group = "root" if i < 2 else f"seg{i}"
        tip = k.beam(tip, w, 12, w, GOLD if i % 2 == 0 else GOLD_SHADE, studs=i < 2)
    k.group = "cap"
    k.box(tip[0], tip[1], tip[2], 4, 4, 4, SUN, n="Glow", studs=False)


GOLD_ASSETS = {
    "gold_heap": (gold_heap, "big", "gold heap"), "vein_rock": (vein_rock, "big", "gold-veined rock"),
    "gold_spire_o": (gold_spire_o, "big", "gold column"), "ingot_stack": (ingot_stack, "mid", "ingot stack"),
    "nugget_pile": (nugget_pile, "mid", "nuggets"), "gold_bits": (gold_bits, "small", "gold bits"),
    "molten_pool": (molten_pool, "small", "molten pool"), "lip_nugget": (lip_nugget, "small", "nugget"),
    "gold_obelisk": (gold_obelisk, "mid", "gold obelisk"),
}


def gold_gate(k, r, span, land=0):
    """the gate: a square-stepped arch of gold blocks over the neck, a lit keystone at its top"""
    rise = min(RISE, span * 0.45)
    for side in (-1, 1):
        y = 0.0
        x = side * span / 2 * 0.9
        while y < rise - 14:
            k.box(x, y, 0, 18, 14, 18, GOLD if int(y / 14) % 2 else GOLD_SHADE)
            y += 14
        k.box(x - side * 6, y, 0, 30, 10, 18, GOLD)
    k.box(0, rise - 4, 0, span * 0.9 - 20, 10, 16, GOLD_SHADE)
    k.box(0, rise - 8, 0, 14, 18, 18, MOLTEN, n="Glow", studs=False)


def molten_fall(k, r, land=0):
    """the room's lit piece: a gold block tower with molten gold pouring from its top into a pool at its foot"""
    k.box(0, 0, 0, 22, 60, 22, GOLD_SHADE)
    k.box(0, 60, 0, 26, 6, 26, GOLD)
    k.box(0, 2, -12.5, 8, 64, 3, MOLTEN, n="Glow", studs=False)  # the pour, on the side the riders come from
    k.box(0, 0, -24, 36, 0.8, 28, GOLD_FLOOR, studs=False)
    k.box(0, 0.3, -24, 30, 1.2, 22, MOLTEN, n="Glow", studs=False)


def gold_hoard(k, r, land=0):
    """the room's other piece: a great hoard, gold blocks heaped high round a lit core"""
    y = 0.0
    for i, (n, size) in enumerate(((5, 10), (4, 10), (3, 10), (2, 9), (1, 9))):
        off = (n - 1) * size / 2
        for a in range(n):
            for b in range(n):
                if n > 2 and r.random() < 0.2:
                    continue
                k.box(a * size - off + r.uniform(-1, 1), y, b * size - off + r.uniform(-1, 1), size, size * 0.8, size, (GOLD, GOLD_SHADE, (255, 214, 112))[(i + a + b) % 3], yaw=r.uniform(-10, 10))
        y += size * 0.8
    k.box(0, y, 0, 8, 8, 8, SUN, n="Glow", studs=False)


def sun(k, r, land=0):
    """the far piece: the card's blazing sun ahead, over the end of the dive: a white-gold core, a turned cube round it,
    rays out four ways"""
    k.box(0, -20, 0, 40, 40, 40, SUN, n="Glow", studs=False)
    k.box(0, -17, 0, 34, 34, 34, (255, 230, 150), yaw=45, n="Glow", studs=False)
    for roll in (0, 45, 90, 135):
        _rbox(k, (0, 0, 0), 6, 96, 6, (255, 236, 170), roll=roll, n="Glow")


# ================================================================ the second dive
# The user, 2026-12-06: "one long second dive, 5 seperate areas, not seperated by portals. they are just distinct. But its
# one large area they are connected". One portal (Hugo's) into one room, then the areas in a row in the user's order,
# each its own look, joined as the main dive's lands are: Inside the Beast, Starfall Trench, Glitch Sea, Clockwork Deep,
# The Golden Core. Each area is a region: its colours, water, props and set pieces; the dive's lands each name theirs.
REGIONS = {
    "beast": {
        "Ground": BEAST_FLOOR, "Face": BEAST_FACE, "Water": BEAST_WATER, "Glow": BEAST_GLOW,
        "Assets": BEAST_ASSETS, "Palettes": BEAST_PALS,
        "Props": ["tooth_spike", "flesh_mound", "gut_polyp", "tooth_row", "flesh_lump"],
        "Dressing": ["flesh_bits", "flesh_bits", "lip_tooth", "bile_pool", "flesh_bits", "flesh_bits"],
        "Lip": "lip_tooth", "Tall": "tall_fang",
        "Gate": rib_arch, "GateEveryNeck": True,  # ribs over every neck: the card's ribcage overhead
        "Heroes": [great_tooth, bile_spring], "Far": far_fish,
    },
    "starfall": {
        "Ground": STAR_FLOOR, "Face": STAR_FACE, "Water": STAR_WATER, "Glow": STAR_GLOW,
        "Assets": STAR_ASSETS, "Palettes": STAR_PALS,
        "Props": ["star_crystal", "meteor_rock", "crystal_steps", "shard_row", "crater_lump"],
        "Dressing": ["rubble", "star_bits", "lip_shard", "rubble", "star_bits", "rubble"],
        "Lip": "lip_shard", "Tall": "star_spire",
        "Gate": meteor_gate, "GateEveryNeck": False,
        "Heroes": [falling_star, crystal_stair], "Far": comet,
    },
    "glitch": {
        "Ground": GLITCH_FLOOR, "Face": GLITCH_FACE, "Water": GLITCH_WATER, "Glow": NEON_CYAN,
        "Assets": GLITCH_ASSETS, "Palettes": GLITCH_PALS,
        "Props": ["checker_stack", "wire_cube", "pixel_tower", "glitch_slab", "float_bits"],
        "Dressing": ["dark_bits", "lit_tile", "pixel_bits", "dark_bits", "lip_pixel", "dark_bits"],
        "Lip": "lip_pixel", "Tall": "pixel_spire",
        "Gate": wire_arch, "GateEveryNeck": True,  # the card's wireframe arches over the lane
        "Heroes": [missing_block, buffer_ring], "Far": missing_whale,
    },
    "clockwork": {
        "Ground": CLOCK_FLOOR, "Face": CLOCK_FACE, "Water": CLOCK_WATER, "Glow": EMBER,
        "Assets": CLOCK_ASSETS, "Palettes": CLOCK_PALS,
        "Props": ["gear_stand", "pipe_works", "furnace_stack", "bolt_pile", "cog_lump"],
        "Dressing": ["scrap", "scrap", "lip_bolt", "ember_vent", "scrap", "scrap"],
        "Lip": "lip_bolt", "Tall": "tall_chimney_c",
        "Gate": gear_arch, "GateEveryNeck": False,
        "Heroes": [clock_tower, gear_wall], "Far": great_gear, "FarFlat": True,  # a flat piece faces the riders
    },
    "golden": {
        "Ground": GOLD_FLOOR, "Face": GOLD_FACE, "Water": GOLD_WATER, "Glow": MOLTEN,
        "Assets": GOLD_ASSETS, "Palettes": GOLD_PALS,
        "Props": ["gold_heap", "vein_rock", "gold_spire_o", "ingot_stack", "nugget_pile"],
        "Dressing": ["gold_bits", "gold_bits", "lip_nugget", "molten_pool", "gold_bits", "gold_bits"],
        "Lip": "lip_nugget", "Tall": "gold_obelisk",
        "Gate": gold_gate, "GateEveryNeck": False,
        "Heroes": [molten_fall, gold_hoard], "Far": sun, "FarSide": 0, "FarFlat": True, "FarUp": 300.0,  # the sun straight ahead, high over the dive's end
        "River": MOLTEN,  # the card's molten gold river down the lane
    },
}


def dive(key, folder, title, origin, lands, wide, room, look, loop=None):
    """a dive's table for the generator from its lands, each (name, length, slope, region key)"""
    R = [REGIONS[l[3]] for l in lands]
    return {
        "Key": key, "Folder": folder, "Title": title, "Origin": origin,
        "Lands": [(n, length, slope) for n, length, slope, _r in lands],
        "Regions": [l[3] for l in lands],
        "Wide": wide,
        "Ground": [g["Ground"] for g in R], "Faces": [g["Face"] for g in R],
        "Zones": [{"name": n, "water": g["Water"], "glow": g["Glow"]} for (n, *_), g in zip(lands, R)],
        "GateEveryNeck": [g["GateEveryNeck"] for g in R],
        # each area's far piece over the last room of its last land
        "Far": [(li, g["Far"], g.get("FarSide"), g.get("FarFlat", False), g.get("FarUp", 150.0)) for li, g in enumerate(R) if g.get("Far") and (li + 1 == len(R) or lands[li + 1][3] != lands[li][3])],
        "River": [g.get("River") for g in R],
        "Room": room, "Look": look, "Loop": loop,
    }


AREAS = {
    "second": dive(
        "second", "SecondDive", "The Second Dive",
        # Far to one side of the main map (which with its cliffs stands in x -1,000 to 7,000, z -2,000 to 26,000), so
        # neither is ever sent to a player in the other: the place streams the map about 2,400 studs round each player.
        # About 13,000 studs of +z are free here.
        (-12000.0, 0.0, 0.0),
        # Hugo after his playtest, 2026-12-07: "Make each segment a little longer, from areas 11-15, make land overall a
        # little wider, add infinite loop to last segment". So each area about 22% longer than the first build (2,600
        # and 2,400 each), the mouth kept (the room and the portal's landing don't move)
        [("Beast's Mouth", 500, 2.5, "beast"), ("Inside the Beast", 3200, 4.5, "beast"),
         ("Starfall Trench", 2900, 6.0, "starfall"), ("Glitch Sea", 2900, 7.0, "glitch"),
         ("Clockwork Deep", 2900, 8.0, "clockwork"), ("The Golden Core", 2900, 9.0, "golden")],
        1.9,  # the lane's width over its start's, out of the mouth (1.6 until 2026-12-07, Hugo: "a little wider"; the main dive is 1.8 half way down)
        {"HUB_HALF": 120.0, "HUB_BACK": -200.0},
        {"floor": (210, 96, 110), "face": BEAST_FACE, "top": BEAST_FLOOR, "strip": (240, 226, 204), "frame": BONE_SHADE},
        # the last segment goes on for ever (Hugo, 2026-12-07; the main dive's endless Underworld, Shared/Endless): the
        # Golden Core's last `Rooms` rooms are built so that their end is their start moved on (the same turns, pinches,
        # bulges and walls round both necks), and one more round of them is built past the end, put away in the game.
        # greybox.py writes where the loop's two lines are and the shift into path.json ("Loop"), for Config.SecondDive.Loop
        {"Rooms": 3, "Tail": 1},
    ),
}


def apply(area):
    """put each land's region pieces into props2's and setpieces' tables under that land's number (0 = the mouth): only
    ever in the generator's own process, so the main map's tables are never changed on disk"""
    import setpieces
    for li, key in enumerate(area["Regions"]):
        g = REGIONS[key]
        props2.ASSETS.update(g["Assets"])
        props2.PALETTES[li] = g["Palettes"]
        props2.LANDS[li] = list(g["Props"])
        props2.DRESSING[li] = list(g["Dressing"])
        props2.LIP[li] = g["Lip"]
        props2.TALL[li] = g["Tall"]
        setpieces.GATES[li] = g["Gate"]
        setpieces.HEROES[li] = list(g["Heroes"])
    props2.EARLY = 0  # the first lands' colour rules (tint_at) are the main dive's own
