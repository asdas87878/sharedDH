"""Lands 11 to 15, past the Underworld portal: their numbers and their prop kit, as data (docs/design/new-lands.md).

Hugo's picks (2026-12-06), in order: 11 Starfall Trench (5A), 12 Clockwork Deep (2B), 13 Inside the Beast (3B),
14 Glitch Sea (4A), 15 The Golden Core (5B). Concepts: docs/design/next-areas.md.

Every prop is a list of loose bricks in the map's own format (tools/map/props.py, Kit): (name, centre, size, colour,
axes), y up, the prop's foot at y = 0, its front facing +z, sizes in studs. name is "Brick" (Plastic) or "Glow" (Neon),
the two kinds the Studio loader builds (tools/map/greybox_luau.py). So the picture, the part count and the loadable data
are one thing: the renders read the same list.

    python art/props/new-lands/lands.py           writes art/props/new-lands/props.json and prints the budget table
    blender --background --python tools/blender/new_lands_kit.py -- <out folder>     renders (see that file)

No bpy here: the sheet script and the doc's table read this file too."""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


# ================================================================ the five lands
# pace: Config.LandPace (116, the Underworld's: these lands spawn the Underworld's roster for now) x Speed.Ride 1.6.
# gen: the generator's length (tools/map/greybox.py, LANDS). game: Lane.S, the lane measured along its true middle; the
# Underworld's loop measures 3,299 game studs for 2,482 generator studs (progression-2.md), so game = gen x 1.33 for a
# land as wide and as bendy as the Underworld. Check with Lane.S once built.
PACE = 116 * 1.6
GAME_PER_GEN = 3299 / 2482
PORTAL_FLOOR = 2668  # the Underworld's end, lap 2's first neck (progression-2.md)
ENTRY_STEP = 32  # the step from the portal's floor to land 11's (a guess until the transition is built: Pip's task pt)
BORDER_STEP = 24  # the step at each border after it (map-method: a step at every border, growing land by land)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


LANDS = [
    {
        "n": 11, "id": "starfall", "name": "Starfall Trench", "pick": "5A",
        "idea": "The sea floor cracks open onto space: a trench where stars fell. Everything grows from where a star "
                "hit: craters in the floor, violet crystals on their rims, and one Fallen Star still burning.",
        "gen": 5600, "slope": 8.5, "steep": (16.0, 1000.0, "start"),
        "neck": (440, 500), "room": (850, 1000), "big_room": 1100, "walls": (420, 520),
        "acts": [(0, 1000, "The Fall", "16 degrees down from the portal into the trench; the Fallen Star's glow ahead"),
                 (1000, 2600, "Crater Field", "three rooms, each a shallow crater round a meteor or a crystal cluster; crystals on the rims"),
                 (2600, 3700, "The Fallen Star", "the widest room (1,100): the star in its crater off-centre, the lane passing both sides; the ringed planet on the high terrace beyond"),
                 (3700, 5600, "Comet Run", "narrower rooms, star rocks; comets over the terraces point down the lane")],
        "landmark_at": 3150,
        "pal": {"floor": "#b48ad8", "face": "#3a1458", "top": "#e05cc0", "main": "#a874ff", "soft": "#c9a6ff",
                "dark": "#2a1c48", "glow": "#fff2b0", "accent": "#5ae8ff"},
        "pal_roles": {"main": "crystals", "soft": "crystal tips, planet", "dark": "star rock, meteors",
                      "glow": "stars, the Fallen Star", "accent": "comet tails only"},
        "water": {"name": "Starfall Trench", "water": (158, 58, 156), "see": 1500, "thick": 0.75, "tint": (255, 232, 250),
                  "vivid": 0.0, "shafts": 0.3, "specks": (255, 246, 192), "ceiling": (190, 124, 189),
                  "glow": (255, 246, 192), "light": "nebula magenta; the Fallen Star lights its crater white-gold; star specks"},
        "light": {"ambient": "#7a4a8a", "sun": "#ffe6c0", "sun_power": 1.6, "sun_rot": (62, 0, 200)},
    },
    {
        "n": 12, "id": "clockwork", "name": "Clockwork Deep", "pick": "2B",
        "idea": "You ride THROUGH one machine. Its walls are the casing, its floor the deck. Gears are set into the "
                "walls and the floor (never scattered), one pipe runs along every wall top, one clock tower stands in "
                "the middle of the land. Brass and verdigris teal only; the lamps are the light.",
        "gen": 5600, "slope": 9.0, "steep": None,
        "neck": (440, 480), "room": (850, 950), "big_room": 1050, "walls": (380, 440),
        "acts": [(0, 1200, "Intake", "a piston gate; the pipe starts on both wall tops and runs the whole land"),
                 (1200, 2700, "Gear Hall", "floor gears in meshing pairs at the room edges, wall gears overhead, a turntable in each room's middle"),
                 (2700, 3800, "The Clock Room", "the widest room (1,050): the clock tower in its middle, the lane passing both sides"),
                 (3800, 5600, "Boiler Works", "boilers and lamps on the terraces, steam marking the floor gears; the last piston gate opens onto the Beast's teeth")],
        "landmark_at": 3250,
        "pal": {"floor": "#8fb3ad", "face": "#1f4a4f", "top": "#d9a441", "main": "#d9a441", "soft": "#f6e7c1",
                "dark": "#8a5a22", "glow": "#ffc46b", "accent": "#3fb8a4"},
        "pal_roles": {"main": "brass: gears, bands, trim", "soft": "the clock face", "dark": "shadow brass: hubs, hands",
                      "glow": "lamps, portholes", "accent": "verdigris: pipes, housings"},
        "water": {"name": "Clockwork Deep", "water": (52, 132, 128), "see": 1600, "thick": 0.65, "tint": (255, 240, 214),
                  "vivid": 0.05, "shafts": 0.55, "specks": (255, 214, 140), "ceiling": (113, 173, 170),
                  "glow": (255, 196, 107), "light": "verdigris teal water, warm lamplight on the brass; amber shafts"},
        "light": {"ambient": "#4f8f8a", "sun": "#ffd7a0", "sun_power": 2.6, "sun_rot": (50, 0, 150)},
    },
    {
        "n": 13, "id": "beast", "name": "Inside the Beast", "pick": "3B",
        "idea": "Something swallowed the sea and you ride down its body: in through a mouth of teeth, along the ribs, "
                "through the stomach (acid and the things it swallowed, a gear from Clockwork among them), and out "
                "down the gullet, the land's long steep slope.",
        "gen": 5700, "slope": 9.5, "steep": (17.0, 1100.0, "end"),
        "neck": (360, 420), "room": (650, 800), "big_room": 1000, "walls": (300, 380),
        "acts": [(0, 500, "The Mouth", "fangs up from the floor's edges and down from the wall lips; the narrowest neck (360)"),
                 (500, 2400, "The Ribs", "ribs lean in from both walls every 110; at each neck two meet high overhead, hung with glow-worms; flesh stalks, molars"),
                 (2400, 4600, "The Stomach", "the widest room (1,000): acid pools and what it swallowed: an anchor, a gear from Clockwork"),
                 (4600, 5700, "The Gullet", "17 degrees down over 1,100; the walls close to 360 and the floor drops into the Glitch Sea")],
        "landmark_at": 250,
        "pal": {"floor": "#e8707c", "face": "#7e1c36", "top": "#ff9cad", "main": "#f2e8d0", "soft": "#ffc2cc",
                "dark": "#b23a55", "glow": "#9be22e", "accent": "#fff0b0"},
        "pal_roles": {"main": "bone: ribs, teeth", "soft": "stalk tips, bumps", "dark": "flesh: gums, stalks",
                      "glow": "acid", "accent": "glow-worm bulbs (the gold thread)"},
        "water": {"name": "Inside the Beast", "water": (186, 60, 84), "see": 1300, "thick": 0.8, "tint": (255, 226, 232),
                  "vivid": 0.0, "shafts": 0.2, "specks": (255, 190, 205), "ceiling": (209, 125, 141),
                  "glow": (182, 255, 58), "light": "warm crimson from all round, no sun; the acid pools glow green"},
        "light": {"ambient": "#a04a5a", "sun": "#ffd0d8", "sun_power": 1.2, "sun_rot": (70, 0, 180)},
    },
    {
        "n": 14, "id": "glitch", "name": "Glitch Sea", "pick": "4A",
        "idea": "The sea's memory, half loaded. Every prop is a shape from lands 1 to 10 (a coral pillar, a kelp, "
                "a boulder) that never finished loading: grey stand-ins, wireframe tops, missing-texture checker. "
                "Electric screen-blue water so it can't be mistaken for the Starfall's magenta.",
        "gen": 5700, "slope": 10.0, "steep": None,
        "neck": (440, 480), "room": (850, 1000), "big_room": 1050, "walls": (400, 480),
        "acts": [(0, 900, "Loading", "the first 200 studs still flesh-pink, then the grid takes over; a loading bar at 25% over the first neck"),
                 (900, 2800, "Wireframe Reef", "half-loaded corals and low-detail kelp; floor squares flicker"),
                 (2800, 3900, "The Cursor", "the widest room (1,050): a giant arrow cursor stuck in the floor, cubes hanging round it"),
                 (3900, 5700, "Missing Textures", "checker boulders, torn floor, stretched spikes; the last bar at 99%; gold light in the far fog")],
        "landmark_at": 3350,
        "pal": {"floor": "#a4acc4", "face": "#141830", "top": "#3bff6e", "main": "#8c93a8", "soft": "#f4f6ff",
                "dark": "#16121c", "glow": "#3bff6e", "accent": "#ff2bd6"},
        "pal_roles": {"main": "unloaded grey", "soft": "the cursor, frames", "dark": "checker black, holes",
                      "glow": "wireframe green", "accent": "missing-texture magenta"},
        "water": {"name": "Glitch Sea", "water": (40, 78, 200), "see": 1300, "thick": 0.8, "tint": (226, 236, 255),
                  "vivid": 0.05, "shafts": 0.0, "specks": (59, 255, 110), "ceiling": (108, 134, 218),
                  "glow": (59, 255, 110), "light": "flat screen light, no shafts, no shadows; neon edges"},
        "light": {"ambient": "#8090c8", "sun": "#ffffff", "sun_power": 0.8, "sun_rot": (20, 0, 90)},
    },
    {
        "n": 15, "id": "core", "name": "The Golden Core", "pick": "5B",
        "idea": "The bottom of everything: an avenue of gold pillars, gold rivers running down the floor toward a "
                "white-gold sun at the end. The slope eases out to a plain and the lane ends at the Core itself.",
        "gen": 6100, "slope": 8.0, "steep": None,
        "neck": (480, 520), "room": (900, 1050), "big_room": 1250, "walls": (160, 300),
        "acts": [(0, 2000, "The Avenue", "gold pillars in pairs on both rims; one gold river starts down the middle"),
                 (2000, 4000, "Gold Fields", "gold crystals (the Starfall's, in gold), geysers, gold bars on the terraces; black rocks float over the rims"),
                 (4000, 6100, "The Core", "the slope eases to 1.5 degrees, the walls fall to 160, the lane opens to 1,250, the rivers meet; the lane ends at the Core")],
        "landmark_at": 6000,
        "pal": {"floor": "#6a4526", "face": "#22170e", "top": "#ffc23b", "main": "#ffc23b", "soft": "#fff0b0",
                "dark": "#2a2018", "glow": "#fff0b0", "accent": "#ff7a1f"},
        "pal_roles": {"main": "gold", "soft": "pale gold, crystal tips", "dark": "black rock",
                      "glow": "the Core, rivers, caps", "accent": "molten orange, sparingly"},
        "water": {"name": "The Golden Core", "water": (255, 204, 128), "see": 1800, "thick": 0.5, "tint": (255, 246, 226),
                  "vivid": 0.0, "shafts": 0.9, "specks": (255, 240, 176), "ceiling": (255, 221, 170),
                  "glow": (255, 240, 176), "light": "white-gold from the Core ahead; every shadow points back up the lane"},
        "light": {"ambient": "#a07a4a", "sun": "#fff2c8", "sun_power": 4.0, "sun_rot": (78, 0, 270)},
    },
]
UNDERWORLD_WATER = (112, 93, 195)


def hue(c):
    r, g, b = (v / 255 for v in c)
    mx, mn = max(r, g, b), min(r, g, b)
    if mx == mn:
        return 0.0
    if mx == r:
        h = ((g - b) / (mx - mn)) % 6
    elif mx == g:
        h = (b - r) / (mx - mn) + 2
    else:
        h = (r - g) / (mx - mn) + 4
    return 60 * h


def numbers():
    """each land's length, seconds and floor depths (rough: the steep stretch eases up and back, so it adds about half
    its extra drop)"""
    out, d = [], PORTAL_FLOOR + ENTRY_STEP
    for L in LANDS:
        drop = L["gen"] * math.tan(math.radians(L["slope"]))
        if L["steep"]:
            a, n, _ = L["steep"]
            drop += n * (math.tan(math.radians(a)) - math.tan(math.radians(L["slope"]))) * 0.5
        game = L["gen"] * GAME_PER_GEN
        out.append({"n": L["n"], "gen": L["gen"], "game": game, "secs_gen": L["gen"] / PACE, "secs": game / PACE,
                    "top": d, "bottom": d + drop})
        d += drop + BORDER_STEP
    return out


# ================================================================ the brick list
def turn(v, pitch=0.0, yaw=0.0, roll=0.0):
    """as tools/map/props.py: roll about z, then pitch about x, then yaw about y, in degrees"""
    x, y, z = v
    a = math.radians(roll)
    x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
    a = math.radians(pitch)
    y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
    a = math.radians(yaw)
    x, z = x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
    return (x, y, z)


def axes(pitch=0.0, yaw=0.0, roll=0.0):
    return tuple(turn(v, pitch, yaw, roll) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))


def _norm(v):
    n = math.sqrt(sum(c * c for c in v)) or 1.0
    return tuple(c / n for c in v)


def _cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


class Kit:
    """collects one prop's bricks"""

    def __init__(self, pal):
        self.b = []
        self.pal = pal

    def col(self, c):
        return rgb(self.pal.get(c, c)) if isinstance(c, str) and not c.startswith("#") else rgb(c)

    def box(self, c, size, colour, rot=(0, 0, 0), glow=False):
        """a box centred on c; rot = (pitch, yaw, roll) as props.turn"""
        self.b.append(("Glow" if glow else "Brick", tuple(float(v) for v in c), tuple(float(v) for v in size),
                       self.col(colour), axes(*rot)))

    def box_ax(self, c, size, colour, ax, glow=False):
        """a box with its axes given (for a turn that props.turn's order can't make, as a tilted ring)"""
        self.b.append(("Glow" if glow else "Brick", tuple(float(v) for v in c), tuple(float(v) for v in size),
                       self.col(colour), tuple(tuple(v) for v in ax)))

    def stand(self, x, y0, z, w, h, d, colour, yaw=0.0, glow=False):
        self.box((x, y0 + h / 2, z), (w, h, d), colour, (0, yaw, 0), glow)

    def beam(self, p0, p1, w, t, colour, glow=False, side=(0, 0, 1)):
        """a box from p0 to p1 (its local y), w wide (local x) and t thick (local z)"""
        d = tuple(b - a for a, b in zip(p0, p1))
        L = math.sqrt(sum(c * c for c in d))
        Y = _norm(d)
        X = _cross(Y, side)
        if math.sqrt(sum(c * c for c in X)) < 1e-3:
            X = _cross(Y, (1, 0, 0))
        X = _norm(X)
        Z = _cross(X, Y)
        mid = tuple((a + b) / 2 for a, b in zip(p0, p1))
        self.b.append(("Glow" if glow else "Brick", mid, (w, L, t), self.col(colour), (X, Y, Z)))

    def plates(self, c, a, t, n, colour, face="z", yaw=0.0, pitch=0.0, spin=0.0, glow=False):
        """n squares a across and t thick, each turned 90/n degrees from the last about the same axis: 2 give an
        8-point star, 3 a 12-tooth gear, from 2 or 3 parts. face 'z': standing, facing +z (then yawed); 'y': lying flat"""
        for i in range(n):
            ang = spin + 90.0 * i / n
            if face == "z":
                self.box(c, (a, a, t), colour, (pitch, yaw, ang), glow)
            else:
                self.box(c, (a, t, a), colour, (pitch, yaw + ang, 0), glow)

    def ball(self, c, d, colour, glow=False):
        """a rounded lump from 3 cubes turned differently (26 faces' worth of outline)"""
        self.box(c, (d, d, d), colour, (0, 0, 0), glow)
        self.box(c, (d, d, d), colour, (0, 45, 0), glow)
        self.box(c, (d * 0.94, d * 0.94, d * 0.94), colour, (45, 0, 0), glow)

    def ring(self, c, r, n, seg, colour, tilt=(0, 0, 0), glow=False):
        """n slabs (seg = (thick, wide)) laid tangent round a level circle of radius r, the whole ring then tilted
        (pitch, yaw, roll)"""
        for i in range(n):
            a = 2 * math.pi * i / n
            ax = axes(0, -math.degrees(a) - 90, 0)
            ax = tuple(turn(v, *tilt) for v in ax)
            p = turn((r * math.cos(a), 0, r * math.sin(a)), *tilt)
            L = 2 * r * math.tan(math.pi / n) * 1.04
            self.box_ax((c[0] + p[0], c[1] + p[1], c[2] + p[2]), (L, seg[0], seg[1]), colour, ax, glow)


# ================================================================ the props
# Rules for every prop (docs/design/new-lands.md, "The prop kit"):
#  - one shape idea that reads from 150 studs at riding speed; detail from overlapping turned plates, a glowing inset,
#    a darker plate behind as an outline, never from many small bricks;
#  - obstacles 30 to 135 tall and 35 to 110 across (map-method), loose bricks so they can collapse when hit;
#  - nothing wide hangs over the lane where fish swim; arches only at necks, their underside 160+ over the floor.
PROPS = {}


def prop(land, name, role, note):
    def deco(f):
        PROPS.setdefault(land, []).append({"name": name, "role": role, "note": note, "build": f})
        return f
    return deco


# ---------------------------------------------------------------- 11 Starfall Trench
@prop("starfall", "Fallen Star", "landmark", "the land's light: an 8-point star stuck in its crater, a white-hot core over it, cracks of light across the floor")
def fallen_star(k):
    for i in range(8):  # the crater's rim: slabs leaning out, every other one taller, magenta on top
        a = math.radians(i * 45 + 22.5)
        h = 22 if i % 2 else 14
        k.box((78 * math.sin(a), h / 2 - 2, 78 * math.cos(a)), (60, h, 22), "top" if i % 2 else "dark", (-30, i * 45 + 22.5, 0))
    k.plates((0, 52, 0), 62, 10, 2, "glow", pitch=-18, glow=True)  # the star, leaning back
    k.plates((0, 54, 4), 36, 10, 2, "#ffffff", pitch=-18, spin=22.5, glow=True)  # its white-hot middle
    k.box((0, 22, 0), (26, 26, 26), "glow", (30, 45, 0), glow=True)  # where it went in
    for i in range(4):  # cracks of light running out over the floor
        a = math.radians(i * 90 + 40)
        k.box((105 * math.sin(a), 0.5, 105 * math.cos(a)), (5, 1, 60), "glow", (0, i * 90 + 40, 0), glow=True)
    for x, z, h in ((-48, 30, 16), (52, -26, 20), (30, 44, 12)):  # shards thrown out
        k.box((x, h / 2, z), (7, h, 7), "main", (12, 45, 8))


@prop("starfall", "Ringed planet", "landmark", "rests on a high terrace beyond the Fallen Star: a banded ball and a tilted ring of 8 slabs")
def ringed_planet(k):
    k.stand(0, 0, 0, 30, 8, 30, "dark", 20)
    k.ball((0, 38, 0), 50, "top")
    k.box((0, 40, 0), (54, 10, 54), "soft", (0, 22, 0))  # a band round it
    k.ring((0, 38, 0), 46, 8, (3, 12), "#f8e8c8", tilt=(0, 30, 20))


@prop("starfall", "Crystal cluster", "obstacle", "five diamond-turned crystals leaning out of one rock, a glowing core in the tallest")
def crystal_cluster(k):
    k.stand(0, 0, 0, 34, 8, 30, "dark", 15)
    for (x, z, h, w, lean, yaw) in ((0, 0, 58, 16, 0, 45), (-15, 6, 40, 12, 18, 30), (14, -4, 44, 12, -16, 60),
                                    (-8, -14, 22, 9, 24, 10), (12, 13, 20, 9, -22, 80)):
        foot = (x, 4, z)
        tip = turn((0, h, 0), pitch=lean * 0.6, roll=lean)
        k.box((foot[0] + tip[0] / 2, foot[1] + tip[1] / 2, foot[2] + tip[2] / 2), (w, h, w), "main", (lean * 0.6, yaw, lean))
        if h > 30:  # a diamond cap
            k.box((foot[0] + tip[0], foot[1] + tip[1], foot[2] + tip[2]), (w * 0.72, w * 0.72, w * 0.72), "soft", (45, yaw, 35))
    k.box((0, 30, 0), (4, 44, 4), "glow", (0, 45, 0), glow=True)


@prop("starfall", "Star rock", "obstacle", "a dark boulder with three little stars set in it (2 crossed plates each)")
def star_rock(k):
    k.stand(0, 0, 0, 40, 24, 34, "dark", 18)
    k.box((4, 30, -2), (28, 18, 26), "dark", (8, 40, 6))
    for (x, y, z) in ((-12, 16, 17.5), (6, 32, 13), (20.5, 12, -6)):
        k.plates((x, y, z), 13, 2, 2, "glow", yaw=math.degrees(math.atan2(x, z)), glow=True)


@prop("starfall", "Meteor", "obstacle", "a half-buried tumbled rock with glowing cracks and a splash ring of ejecta")
def meteor(k):
    k.box((0, 16, 0), (40, 34, 36), "dark", (20, 30, 14))
    k.box((10, 26, 6), (24, 22, 22), "#3a2a5e", (-10, 70, 30))
    k.box((0, 20, 19), (34, 3, 2), "#ffb46b", (0, 30, 24), glow=True)
    k.box((-19, 22, 0), (2, 3, 30), "#ffb46b", (0, 30, -30), glow=True)
    for i in range(3):
        a = math.radians(i * 120 + 10)
        k.box((40 * math.sin(a), 3, 40 * math.cos(a)), (30, 6, 10), "floor", (-12, i * 120 + 10 + 90, 0))


@prop("starfall", "Comet", "high", "hangs 120+ up over the terraces (never the lane), pointing down the lane: a glowing head, a tapering tail")
def comet(k):
    k.ball((0, 10, 0), 22, "glow", glow=True)  # the head: a glowing ball, wider than the tail
    k.box((0, 10, -8 - 22), (12, 9, 44), "accent", (0, 0, 0), glow=True)  # the tail tapers in two steps
    k.box((0, 10.5, -8 - 44 - 25), (5, 4, 50), "top", (0, 0, 0), glow=True)


@prop("starfall", "Star bunting", "neck", "the land's flags: a line of 8-point stars (2 plates each); the gold thread at every neck")
def star_bunting(k):
    for i in range(5):
        x = (i - 2) * 22
        k.plates((x, 10 - 3 * abs(i - 2), 0), 9, 2, 2, "glow" if i % 2 == 0 else "top", glow=i % 2 == 0)


@prop("starfall", "Moon lamp", "terrace", "a post with a pixel crescent: lights the terrace edges")
def moon_lamp(k):
    k.stand(0, 0, 0, 4, 34, 4, "dark")
    k.box((0, 40, 0), (4, 14, 4), "glow", (0, 0, 0), glow=True)
    k.box((-5, 47, 0), (8, 4, 4), "glow", (0, 0, 0), glow=True)
    k.box((-5, 33, 0), (8, 4, 4), "glow", (0, 0, 0), glow=True)


# ---------------------------------------------------------------- 12 Clockwork Deep
@prop("clockwork", "Clock tower", "landmark", "the one landmark, in the middle of the widest room: octagonal brass shaft, verdigris bands, a cream face in a 12-tooth brass gear, a lamp on top")
def clock_tower(k):
    k.plates((0, 5, 0), 64, 10, 2, "dark", face="y")  # plinth
    k.plates((0, 70, 0), 36, 120, 2, "main", face="y")  # the shaft: brass, so it stands off the teal water and walls
    k.plates((0, 64, 0), 40, 6, 2, "accent", face="y")  # verdigris bands
    k.plates((0, 124, 0), 40, 6, 2, "accent", face="y")
    k.box((0, 152, 0), (50, 50, 50), "dark")  # the clock's head, shadow brass
    k.plates((0, 152, 25), 46, 3, 3, "main")  # the gear round the face
    k.plates((0, 152, 27), 36, 2, 2, "soft")  # the face
    k.box((0, 160, 28.5), (3, 18, 1.5), "dark", (0, 0, 0))  # hands
    k.box((5, 150, 28.5), (13, 3, 1.5), "dark", (0, 0, -20))
    k.box((0, 152, 29.5), (4, 4, 2), "glow", glow=True)
    for sx in (-1, 1):  # windows on the sides
        k.box((sx * 25.5, 152, 0), (1.5, 14, 8), "glow", glow=True)
    k.box((0, 182, 0), (56, 10, 56), "main", (0, 45, 0))  # roof, stepped
    k.box((0, 192, 0), (38, 10, 38), "main", (0, 0, 0))
    k.box((0, 203, 0), (8, 12, 8), "glow", (0, 45, 0), glow=True)
    k.box((0, 216, 0), (3, 16, 3), "dark")


@prop("clockwork", "Wall gear", "wall", "set into a wall face, half above its top, turning slowly; 3 plates make 12 teeth. Pairs mesh and turn opposite ways")
def wall_gear(k):
    k.plates((0, 40, 0), 64, 6, 3, "main")
    k.plates((0, 40, 3.5), 34, 3, 2, "dark")
    k.box((0, 40, 5.5), (12, 12, 2), "accent", (0, 0, 45))


@prop("clockwork", "Floor gear", "obstacle", "a gear 90 across standing half sunk in the floor at a room's edge; dark cut-outs on both faces")
def floor_gear(k):
    k.plates((0, 10, 0), 72, 8, 3, "main")
    k.plates((0, 10, 4.5), 34, 2, 2, "face")
    k.plates((0, 10, -4.5), 34, 2, 2, "face")
    k.box((0, 10, 0), (12, 12, 16), "accent", (0, 0, 45))


@prop("clockwork", "Pipe and valve", "wall", "one verdigris pipe along every wall top (octagonal: 2 boxes), a brass collar every 60, a valve wheel every 200")
def pipe_valve(k):
    for yaw in (0, 45):
        k.box((0, 6, 0), (10, 10, 120), "accent", (0, 0, yaw))
    for z in (-40, 20):
        k.box((0, 6, z), (13, 13, 4), "main", (0, 0, 45))
    k.box((0, 14, -10), (4, 8, 4), "dark")
    k.plates((0, 22, -10), 14, 2, 2, "main", face="y")


@prop("clockwork", "Piston gate", "neck", "a neck's two posts, one on each wall top: verdigris housing, a pumping rod, a brass head and a lamp; amber lamps strung between")
def piston(k):
    k.plates((0, 25, 0), 22, 50, 2, "accent", face="y")
    k.plates((0, 48, 0), 25, 5, 2, "main", face="y")
    k.box((0, 62, 0), (8, 30, 8), "#c8d8d4")
    k.box((0, 79, 0), (20, 6, 20), "main", (0, 45, 0))
    k.box((0, 86, 0), (8, 8, 8), "glow", (0, 45, 0), glow=True)


@prop("clockwork", "Boiler", "terrace", "terraces and room edges: an octagonal teal tank in brass bands, three lit portholes, a chimney")
def boiler(k):
    k.plates((0, 22, 0), 34, 44, 2, "accent", face="y")
    k.plates((0, 12, 0), 37, 4, 2, "main", face="y")
    k.plates((0, 34, 0), 37, 4, 2, "main", face="y")
    k.box((0, 47, 0), (24, 8, 24), "main", (0, 45, 0))
    k.box((8, 60, -4), (7, 22, 7), "dark")
    for x in (-9, 0, 9):
        k.box((x, 23, 17.5), (5, 5, 2), "glow", (0, 0, 45), glow=True)


@prop("clockwork", "Lamp post", "terrace", "along terrace rims and the necks: a post, an arm, a lamp")
def lamp_post(k):
    k.stand(0, 0, 0, 4, 40, 4, "dark")
    k.box((4, 40, 0), (12, 3, 3), "dark")
    k.box((9, 35, 0), (6, 7, 6), "glow", (0, 45, 0), glow=True)
    k.box((9, 39.5, 0), (8, 2, 8), "main", (0, 45, 0))


@prop("clockwork", "Turntable", "floor", "a flat gear flush in the floor of every room's middle, turning: the floor is part of the machine too")
def turntable(k):
    k.plates((0, 0.6, 0), 60, 1.2, 3, "main", face="y")
    k.plates((0, 1.0, 0), 30, 1.2, 2, "face", face="y")
    k.box((0, 1.4, 0), (8, 1.2, 8), "glow", (0, 45, 0), glow=True)


@prop("clockwork", "Steam vent", "floor", "a grate at a room's edge breathing steam (the loader's Smoke kind); marks where the floor gears are")
def steam_vent(k):
    k.plates((0, 1, 0), 22, 2, 2, "main", face="y")
    k.box((0, 1.6, 0), (14, 1.2, 14), "dark")
    k.box((0, 1.8, 0), (2, 1.2, 14), "face")


# ---------------------------------------------------------------- 13 Inside the Beast
@prop("beast", "Fang row", "landmark", "the Mouth: rows of fangs along both walls' lips and the floor's edges at the land's entry (4 rows = 52 parts); each fang 5 times taller than its root")
def fang_row(k):
    k.box((0, 6, 0), (150, 12, 22), "dark")  # the gum
    for i, x in enumerate((-54, -18, 18, 54)):
        h = 104 if i % 3 == 0 else 86  # a fang is about 5 times taller than its root: tall, pale, narrow
        lean = (-8, 5, -5, 8)[i]
        r = -lean * 0.5
        k.box((x, 12 + h * 0.17, 0), (16, h * 0.34 + 2, 16), "main", (0, 45, r))  # root
        k.box((x + lean * 0.35, 12 + h * 0.5, 0), (9, h * 0.34 + 2, 9), "main", (0, 45, r))  # shank
        k.box((x + lean * 0.7, 12 + h * 0.82, 0), (5, h * 0.32, 5), "main", (0, 45, r))  # the point


@prop("beast", "Rib", "wall", "rises from a wall top and leans in over the terraces (3 bone beams and a knuckle); at a neck two meet high over the lane")
def rib(k):
    p = [(0, 0, 0), (0, 70, 22), (0, 124, 70), (0, 150, 135)]
    for i in range(3):
        k.beam(p[i], p[i + 1], 18 - 3 * i, 16 - 3 * i, "main")
    k.box((0, 4, 0), (26, 14, 24), "main", (0, 0, 0))


@prop("beast", "Acid pool", "floor", "a glowing green pool in a fleshy octagonal rim, three bubbles rising")
def acid_pool(k):
    k.plates((0, 1.5, 0), 64, 3, 2, "dark", face="y")
    k.plates((0, 2.2, 0), 52, 3, 2, "glow", face="y", glow=True)
    for (x, y, z, s) in ((-8, 9, 4, 4), (10, 16, -6, 3), (2, 24, 8, 2.5)):
        k.box((x, y, z), (s, s, s), "glow", (30, 45, 0), glow=True)


@prop("beast", "Flesh stalk", "obstacle", "a tall papilla: two leaning stems, a pale bulb, a glow-worm tip (the gold thread)")
def flesh_stalk(k):
    k.beam((0, 0, 0), (4, 34, 2), 18, 18, "dark")
    k.beam((4, 32, 2), (10, 60, 6), 13, 13, "dark")
    k.box((10, 66, 6), (20, 16, 20), "soft", (0, 0, 0))
    k.box((10, 66, 6), (20, 14, 20), "soft", (0, 45, 0))
    k.box((10, 77, 6), (6, 6, 6), "accent", (30, 45, 0), glow=True)


@prop("beast", "Swallowed anchor", "obstacle", "half sunk at a tilt in the stomach, acid eating its crown")
def anchor(k):
    with_tilt = (0, 0, 14)
    k.box((0, 30, 0), (8, 62, 8), "#5a4e56", with_tilt)
    top = turn((0, 58, 0), roll=14)
    k.box((top[0], top[1], 0), (40, 7, 7), "#5a4e56", with_tilt)
    k.box((top[0] * 0.9, top[1] + 7, 0), (10, 10, 3), "#5a4e56", with_tilt)
    for s in (-1, 1):
        k.beam((0, 6, 0), (s * 22, 18, 0), 7, 7, "#5a4e56")
        k.box((s * 24, 20, 0), (12, 8, 8), "#5a4e56", (0, 0, s * 40))
    k.box((0, 3, 0), (16, 3, 12), "glow", (0, 0, 0), glow=True)


@prop("beast", "Swallowed gear", "obstacle", "a gear from Clockwork Deep, swallowed whole, lying tilted with acid dripping off it: the land above, inside this one")
def swallowed_gear(k):
    k.plates((0, 24, 0), 56, 7, 3, "#d9a441", pitch=-55)
    k.plates((0, 26, 2), 26, 3, 2, "#8a5a22", pitch=-55)
    k.box((14, 8, 14), (4, 10, 4), "glow", glow=True)
    k.box((-16, 10, 10), (3, 8, 3), "glow", glow=True)


@prop("beast", "Molar", "obstacle", "a single giant tooth from the floor: crown, two cusps, a gum collar")
def molar(k):
    k.stand(0, 0, 0, 40, 10, 36, "dark")
    k.stand(0, 6, 0, 32, 34, 30, "main", 8)
    k.box((-8, 44, 0), (13, 10, 24), "main", (0, 8, 10))
    k.box((9, 43, 0), (13, 8, 24), "main", (0, 8, -10))


@prop("beast", "Flesh bumps", "terrace", "dressing for terraces and room edges: three soft domes, each a big low box and a small one on top")
def bumps(k):
    for (x, z, s) in ((0, 0, 24), (22, 10, 16), (-18, 14, 12)):
        k.stand(x, 0, z, s, s * 0.5, s, "dark", 20)
        k.stand(x, s * 0.5, z, s * 0.6, s * 0.3, s * 0.6, "soft", 65)


# ---------------------------------------------------------------- 14 Glitch Sea
@prop("glitch", "Arrow cursor", "landmark", "a giant pointer stuck in the floor of the widest room, tilted: a pixel stair of white on a black backing")
def cursor(k):
    """built pointing up, tip at the origin's top, then turned tip-down into the floor"""
    t = Kit(k.pal)
    cell = 10
    for i in range(5):  # the arrow's stair: each row one cell wider than the one above, left-aligned
        w = cell * (i + 1)
        t.box((w / 2, -cell * (i + 0.5), 0), (w, cell, 6), "soft")
        t.box((w / 2 + 2, -cell * (i + 0.5) - 2, -4), (w + 6, cell + 4, 2), "dark")  # the black outline, behind
    t.box((cell * 2.2, -cell * 6.2, 0), (cell * 1.2, cell * 2.6, 6), "soft", (0, 0, 24))  # the tail
    t.box((cell * 2.4, -cell * 6.3, -4), (cell * 1.2 + 6, cell * 2.6 + 4, 2), "dark", (0, 0, 24))
    for name, c, size, col, ax in t.b:  # tip down, leaning, sunk a little
        c2 = turn(c, roll=200)
        ax2 = tuple(turn(v, roll=200) for v in ax)
        k.b.append((name, (c2[0] - 6, c2[1] + 74, c2[2]), size, col, ax2))
    k.box((0, 1, 0), (70, 2, 6), "glow", (0, 30, 0), glow=True)  # the floor cracked where it hit
    k.box((0, 1, 0), (6, 2, 56), "glow", (0, -20, 0), glow=True)


@prop("glitch", "Half-loaded coral", "obstacle", "a coral pillar from land 2 loading from the bottom: grey stand-in boxes below, green wireframe above")
def half_coral(k):
    k.stand(0, 0, 0, 30, 26, 30, "main", 10)
    k.stand(2, 26, 1, 22, 16, 22, "main", 30)
    h, s, y0 = 30, 18, 42
    for (x, z) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        k.box((2 + x * s / 2, y0 + h / 2, 1 + z * s / 2), (1.6, h, 1.6), "glow", glow=True)
    for (x, z, sx, sz) in ((0, -1, s, 1.6), (0, 1, s, 1.6), (-1, 0, 1.6, s), (1, 0, 1.6, s)):
        k.box((2 + x * s / 2, y0 + h, 1 + z * s / 2), (sx, 1.6, sz), "glow", glow=True)


@prop("glitch", "Checker boulder", "obstacle", "a boulder whose texture never arrived: 2x2x2 magenta and black cubes, one slipped out of place")
def checker(k):
    s = 18
    for i in range(2):
        for j in range(2):
            for m in range(2):
                off = (6, 3, 0) if (i, j, m) == (1, 1, 0) else (0, 0, 0)
                k.box(((i - 0.5) * s + off[0], s / 2 + j * s + off[1], (m - 0.5) * s + off[2]), (s, s, s),
                      "accent" if (i + j + m) % 2 else "dark", (0, 12, 0), glow=(i + j + m) % 2 == 1)


@prop("glitch", "Low-detail kelp", "obstacle", "a kelp from land 3 at its lowest detail: three cubes stacked with gaps, one popped sideways")
def lod_kelp(k):
    for i, (s, dx) in enumerate(((22, 0), (18, 3), (15, 12), (11, -4))):
        k.box((dx, 11 + i * 26, 0), (s, s, s), "#5a8a62" if i % 2 == 0 else "#6ea078", (0, 8 * i, 0))


@prop("glitch", "Wire cube", "high", "a big green wireframe cube hanging in the water over a terrace, tilted (12 bars)")
def wire_cube(k):
    s, t = 40, 1.8
    rot = (20, 30, 10)
    for a in (-1, 1):
        for b in (-1, 1):
            for axis in range(3):
                c = [0, 0, 0]
                o = [i for i in range(3) if i != axis]
                c[o[0]], c[o[1]] = a * s / 2, b * s / 2
                size = [t, t, t]
                size[axis] = s + t
                cc = turn(tuple(c), *rot)
                k.box((cc[0], 40 + cc[1], cc[2]), size, "glow", rot, glow=True)


@prop("glitch", "Loading bar", "neck", "strung across a neck 160+ over the floor: a white frame and a gold fill that grows neck by neck (25%, 50%, 75%, 99%): the gold thread")
def loading_bar(k):
    L, H = 120, 12
    for y in (0, H):
        k.box((0, y, 0), (L, 2, 2), "soft")
    for x in (-L / 2, L / 2):
        k.box((x, H / 2, 0), (2, H + 2, 2), "soft")
    k.box((-L / 2 + L * 0.375, H / 2, 0), (L * 0.72, H - 4, 1.5), "#fff0b0", glow=True)
    k.box((L * 0.37, H / 2, -0.5), (L * 0.26, H - 4, 1), "dark")


@prop("glitch", "Torn floor", "floor", "floor squares lifted off a black hole, hanging in the water; one magenta")
def torn_floor(k):
    k.box((0, 0.5, 0), (24, 1, 24), "dark")
    for i, (x, y, z, c) in enumerate(((-6, 8, -4, "floor"), (6, 14, 5, "floor"), (-3, 22, 6, "accent"), (7, 30, -6, "floor"))):
        k.box((x, y, z), (8, 2, 8), c, (14 * i, 20 * i, 9 * i), glow=c == "accent")


@prop("glitch", "Error sign", "terrace", "a post and a board with a green !: terraces and the walls' gaps")
def error_sign(k):
    k.stand(0, 0, 0, 3, 26, 3, "dark")
    k.stand(0, 26, 0, 22, 18, 2, "dark")
    k.box((0, 38, 1.4), (4, 9, 1), "glow", glow=True)
    k.box((0, 30.5, 1.4), (4, 3, 1), "glow", glow=True)


@prop("glitch", "Stretched spike", "obstacle", "a polygon pulled to the sky: two crossed slabs leaning, a magenta edge")
def spike(k):
    k.beam((0, 0, 0), (10, 110, -6), 16, 4, "main", side=(0, 0, 1))
    k.beam((0, 0, 0), (10, 110, -6), 16, 4, "main", side=(1, 0, 0))
    k.beam((0, 0, 0), (10, 110, -6), 3, 3, "accent", glow=True, side=(1, 0, 1))


# ---------------------------------------------------------------- 15 The Golden Core
@prop("core", "The Core", "landmark", "the end of the lane and of the world: a white-gold ball 220 across, half sunk, an 8-point sunburst behind it and 8 rays")
def the_core(k):
    k.ball((0, 60, 0), 220, "glow", glow=True)
    k.plates((0, 80, -60), 300, 6, 2, "main", glow=True)
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        p0 = (150 * math.cos(a), 80 + 150 * math.sin(a), -64)
        p1 = (260 * math.cos(a), 80 + 260 * math.sin(a), -64)
        k.beam(p0, p1, 14, 4, "soft", glow=True)


@prop("core", "Gold pillar", "obstacle", "in pairs down the avenue: octagonal base and shaft, a dark band, a gold cap with a glowing top")
def gold_pillar(k):
    k.plates((0, 5, 0), 30, 10, 2, "dark", face="y")
    k.plates((0, 45, 0), 20, 70, 2, "main", face="y")
    k.plates((0, 64, 0), 22, 4, 2, "dark", face="y")
    k.plates((0, 84, 0), 30, 8, 2, "main", face="y")
    k.box((0, 93, 0), (14, 10, 14), "glow", (0, 45, 0), glow=True)


@prop("core", "Gold river", "floor", "flat glowing slabs laid down the floor in a meander, all flowing toward the Core; 3 per 100 studs")
def gold_river(k):
    for i, (x, yaw) in enumerate(((0, 0), (5, 9), (11, 5))):  # a gentle bend, each slab overlapping the last
        k.box((x, 0.6, -36 + i * 34), (16, 1.2, 42), "main", (0, yaw, 0), glow=True)


@prop("core", "Floating rock", "high", "black rocks hanging over the terraces, drawn toward the Core, their undersides lit gold")
def floating_rock(k):
    k.box((0, 30, 0), (28, 18, 22), "dark", (14, 30, 10))
    k.box((6, 40, -2), (16, 12, 14), "dark", (-12, 60, 20))
    k.box((0, 21, 0), (18, 2, 14), "glow", (14, 30, 10), glow=True)


@prop("core", "Gold bars", "terrace", "a stack of six ingots on the terraces and in corners")
def gold_bars(k):
    i = 0
    for row, n in enumerate((3, 2, 1)):
        for j in range(n):
            x = (j - (n - 1) / 2) * 11
            k.box((x, 3 + row * 6, 0), (10, 6, 20), "main" if (i % 2 == 0) else "soft", (0, 0, 0))
            i += 1


@prop("core", "Gold crystals", "obstacle", "the Starfall's crystal cluster again, in gold: where the star fell from")
def gold_crystals(k):
    crystal_cluster(k)


@prop("core", "Gold geyser", "obstacle", "a ring on the floor with a column of light rising, narrowing (glow slabs turned to each other)")
def gold_geyser(k):
    k.plates((0, 3, 0), 30, 6, 2, "dark", face="y")
    for i, (y, s) in enumerate(((20, 14), (44, 10), (64, 6))):
        k.box((0, y, 0), (s, 22, s), "glow", (0, 30 * i, 0), glow=True)


@prop("core", "Diamond line", "neck", "the necks' flags: gold diamonds (turned cubes) on a line, between two gold pillars")
def diamond_line(k):
    for i in range(5):
        k.box(((i - 2) * 20, 10 - 3 * abs(i - 2), 0), (9, 9, 9), "glow" if i % 2 else "main", (45, 0, 45), glow=i % 2 == 1)


# ================================================================ out
def build(land_id):
    """every prop of one land, built: [{name, role, note, bricks}]"""
    pal = next(L["pal"] for L in LANDS if L["id"] == land_id)
    out = []
    for p in PROPS[land_id]:
        k = Kit(pal)
        p["build"](k)
        out.append({"name": p["name"], "role": p["role"], "note": p["note"], "bricks": k.b})
    return out


def main():
    data = {"format": "bricks: [name ('Brick' Plastic | 'Glow' Neon), centre, size, colour 0-255, axes (local x, y, z "
                      "in prop space)]; y up, foot at y 0, front +z, studs", "lands": {}}
    for L in LANDS:
        data["lands"][L["id"]] = [{k: v for k, v in p.items()} for p in build(L["id"])]
    with open(os.path.join(HERE, "props.json"), "w") as f:
        json.dump(data, f, indent=None, separators=(",", ":"))
    if "--table" in sys.argv or True:
        for L in LANDS:
            print(f"\n{L['n']} {L['name']}")
            for p in build(L["id"]):
                b = p["bricks"]
                lo = [min(c[i] - max(abs(s) for s in sz) / 2 for _, c, sz, _, _ in b) for i in range(3)]
                hi = [max(c[i] + max(abs(s) for s in sz) / 2 for _, c, sz, _, _ in b) for i in range(3)]
                glow = sum(1 for x in b if x[0] == "Glow")
                print(f"  {p['name']:<20} {p['role']:<9} parts {len(b):>3} (glow {glow})  ~{hi[0]-lo[0]:.0f} x {hi[1]-max(lo[1],0):.0f} tall x {hi[2]-lo[2]:.0f}")
        print()
        for r in numbers():
            print(r)
        for L in LANDS:
            print(L["name"], round(hue(L["water"]["water"])))
        print("Underworld", round(hue(UNDERWORLD_WATER)))


if __name__ == "__main__":
    main()
