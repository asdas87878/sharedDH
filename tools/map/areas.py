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
}


def dive(key, folder, title, origin, lands, wide, room, look):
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
        "Far": [(li, g["Far"]) for li, g in enumerate(R) if g.get("Far") and (li + 1 == len(R) or lands[li + 1][3] != lands[li][3])],
        "Room": room, "Look": look,
    }


AREAS = {
    "second": dive(
        "second", "SecondDive", "The Second Dive",
        # Far to one side of the main map (which with its cliffs stands in x -1,000 to 7,000, z -2,000 to 26,000), so
        # neither is ever sent to a player in the other: the place streams the map about 2,400 studs round each player.
        # About 13,000 studs of +z are free here.
        (-12000.0, 0.0, 0.0),
        [("Beast's Mouth", 500, 2.5, "beast"), ("Inside the Beast", 2600, 4.5, "beast"),
         ("Starfall Trench", 2400, 6.0, "starfall")],
        1.6,  # the lane's width over its start's, out of the mouth (the main dive is 1.8 half way down)
        {"HUB_HALF": 120.0, "HUB_BACK": -200.0},
        {"floor": (210, 96, 110), "face": BEAST_FACE, "top": BEAST_FLOOR, "strip": (240, 226, 204), "frame": BONE_SHADE},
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
