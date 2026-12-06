"""The portal areas (the user, 2026-12-06; cards in art/concepts/areas/, notes in docs/design/portal-areas.md): places of
their own, reached through a portal at the hub (Hugo builds the portal). Build order: Inside the Beast, Starfall Trench,
Glitch Sea, Clockwork Deep, The Golden Core.

Each area is built by the map's own generator, with the main dive's rules (narrow and wide rooms, sides waving against
each other, flags at the necks, terraces and two cliff layers behind the walls, a slope that steepens): greybox.py with
AREA=<key> set writes it to art/map/areas/<key>/ (never the live art/map/greybox), and greybox_luau.py with the same
AREA writes its loader to tools/studio/areas/<key>/, which builds Workspace.PortalAreas.<Folder> far to one side of the
main map and touches nothing else. An area is a small closed room level with its water (where the portal puts you: the
PortalLanding marker), a gate, a short calm stretch (the area's "mouth", land 0) and then the area itself.

What is here: each area's place in the world, its lands, colours, water and pieces; the Beast's own props (breakable,
loose boxes in break groups, as tools/map/props2.py's) and set pieces (landmarks that never break, as
tools/map/setpieces.py's). `apply(area)` puts an area's pieces into props2's and setpieces' tables under its own lands'
numbers, in the generator's process only."""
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


# ================================================================ the areas
# key: (folder name in the place, world offset of the generator's origin, lands as (name, length, slope), per land
# (floor, face, water zone), the room the portal lands you in, its colours, the pieces)
AREAS = {
    "beast": {
        "Folder": "InsideTheBeast",
        "Title": "Inside the Beast",
        # Far to one side of the main map (which with its cliffs stands in x -1,000 to 7,000, z -2,000 to 26,000), so
        # neither is ever sent to a player in the other: the place streams the map about 2,400 studs round each player.
        # About 13,000 studs of +z are free here, enough for the five areas as one dive if the user wants that.
        "Origin": (-12000.0, 0.0, 0.0),
        "Lands": [("Beast's Mouth", 500, 2.5), ("Inside the Beast", 2600, 4.5)],
        "Wide": 1.6,  # the lane's width over its start's, out of the mouth (the main dive is 1.8 half way down)
        "Ground": [BEAST_FLOOR, BEAST_FLOOR],
        "Faces": [BEAST_FACE, BEAST_FACE],
        "Zones": [{"name": "Inside the Beast", "water": BEAST_WATER, "glow": BEAST_GLOW}] * 2,
        "Room": {"HUB_HALF": 120.0, "HUB_BACK": -200.0},
        "Look": {"floor": (210, 96, 110), "face": BEAST_FACE, "top": BEAST_FLOOR, "strip": (240, 226, 204), "frame": BONE_SHADE},
        "Assets": BEAST_ASSETS,
        "Palettes": BEAST_PALS,
        "Props": ["tooth_spike", "flesh_mound", "gut_polyp", "tooth_row", "flesh_lump"],
        "Dressing": ["flesh_bits", "flesh_bits", "lip_tooth", "bile_pool", "flesh_bits", "flesh_bits"],
        "Lip": "lip_tooth",
        "Tall": "tall_fang",
        "Gate": rib_arch,
        "GateEveryNeck": True,  # ribs over every neck, not only the first: the card's ribcage overhead
        "Heroes": [great_tooth, bile_spring],
        "Far": far_fish,
    },
}


def apply(area):
    """put an area's pieces into props2's and setpieces' tables under its own lands' numbers (0 = its mouth, 1 on =
    the area): only ever in the generator's own process, so the main map's tables are never changed on disk"""
    import setpieces
    props2.ASSETS.update(area["Assets"])
    for li in range(len(area["Lands"])):
        props2.PALETTES[li] = area["Palettes"]
        props2.LANDS[li] = list(area["Props"])
        props2.DRESSING[li] = list(area["Dressing"])
        props2.LIP[li] = area["Lip"]
        props2.TALL[li] = area["Tall"]
        setpieces.GATES[li] = area["Gate"]
        setpieces.HEROES[li] = list(area["Heroes"])
    props2.EARLY = 0  # the first lands' colour rules (tint_at) are the main dive's own
