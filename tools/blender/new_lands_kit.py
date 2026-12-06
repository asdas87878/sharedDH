"""Renders lands 11 to 15 (docs/design/new-lands.md): every prop of the kit alone, and one establishing shot per land,
from the brick lists in art/props/new-lands/lands.py (the same data the map would load). Headless Blender, Eevee, no
uploads. The scene, the fog in the shader and the stand-in fish come from tools/blender/concept_kit.py.

    blender --background --python tools/blender/new_lands_kit.py -- <out folder> [--only starfall,core] [--fast]
        [--props-only | --shots-only]

Writes <out>/<land>/prop_NN.png (each prop, three-quarter view, a rider beside it for scale), <out>/<land>/shot.png,
and <out>/index.json (names, roles, part counts) for tools/blender/new_lands_sheet.py.

The shot is a stretch of lane at the game's own scale (necks and rooms from the land's numbers, walls in three tiers,
16-stud floor squares) with the game's fog: linear, reaching `thick` at `see` studs (water_zones.py), so end = see /
thick. Axes: Blender z up, the lane runs +x. A prop's own axes (y up, front +z) are turned so its front faces -x, toward
the camera."""

import importlib.util
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import concept_kit as ck  # noqa: E402
from mathutils import Vector  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
_spec = importlib.util.spec_from_file_location("lands", os.path.join(ROOT, "art", "props", "new-lands", "lands.py"))
LD = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(LD)


def hexs(c):
    return "#%02x%02x%02x" % tuple(int(v) for v in c)


def lighten(h, k):
    c = LD.rgb(h) if isinstance(h, str) else h
    return hexs(tuple(v + (255 - v) * k for v in c))


def darken(h, k):
    c = LD.rgb(h) if isinstance(h, str) else h
    return hexs(tuple(v * (1 - k) for v in c))


# ================================================================ bricks into the scene
GLOW = 1.3


def draw(S, bricks, at=(0, 0, 0), yaw=0.0, scale=1.0, flip=False):
    """prop-space bricks (y up, front +z) into Blender at `at`, the front facing -x turned by yaw (degrees, about z)"""
    cy, sy = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    for name, c, size, col, ax in bricks:
        pts = []
        for a in (-0.5, 0.5):
            for b in (-0.5, 0.5):
                for d in (-0.5, 0.5):
                    p = [c[i] + a * size[0] * ax[0][i] + b * size[1] * ax[1][i] + d * size[2] * ax[2][i] for i in range(3)]
                    if flip:  # upside down (a half turn about the prop's front axis)
                        p = [-p[0], -p[1], p[2]]
                    bx, by, bz = -p[2] * scale, -p[0] * scale, p[1] * scale
                    pts.append(Vector((at[0] + bx * cy - by * sy, at[1] + bx * sy + by * cy, at[2] + bz)))
        S._poly(pts, S.BOX_FACES, S.mat(hexs(col), GLOW if name == "Glow" else 0.0))


# ================================================================ the lane at the game's scale
class BigLane:
    def __init__(self, L, x1=3000, seed=1):
        self.L = L
        self.x1 = x1
        self.rng = random.Random(seed)
        self.R = 560.0  # one side's pinch to its next
        self.neck_half = L["neck"][0] / 2
        self.bulge = (L["room"][1] - L["neck"][0]) / 2
        self.necks = [x for x in range(-200, int(x1) + 600, int(self.R)) if x > 120]
        self.big = None  # (x0, x1) of a room made wider for the landmark

    def slope_at(self, x):
        L = self.L
        base = math.tan(math.radians(L["slope"]))
        if L["id"] == "starfall":  # the fall into the trench: 16 degrees, easing to the land's own by 900
            t = min(1.0, max(0.0, (x - 500) / 400))
            return math.tan(math.radians(16)) * (1 - t) + base * t
        if L["id"] == "core":  # the slope eases out to a plain before the Core
            t = min(1.0, max(0.0, (x - 1200) / 900))
            return base * (1 - t) + math.tan(math.radians(1.5)) * t
        return base

    def floor(self, x):
        n = max(1, int(abs(x) / 20))
        h = 0.0
        for i in range(n):
            xi = x * (i + 0.5) / n
            h += self.slope_at(xi) * x / n
        return -h

    def half(self, x, side):
        off = 0.0 if side > 0 else 0.36 * self.R
        ph = ((x - off) / self.R) % 1.0
        b = self.bulge
        if self.big and self.big[0] < x < self.big[1]:
            b += (self.L["big_room"] - self.L["room"][1]) / 2 * math.sin(math.pi * (x - self.big[0]) / (self.big[1] - self.big[0]))
        return self.neck_half + b * math.sin(math.pi * ph) ** 1.25

    def wall_h(self, x, side):
        lo, hi = self.L["walls"]
        h = lo + (hi - lo) * (0.5 + 0.5 * math.sin(x / 230.0 + side * 1.3))
        if self.L["id"] == "core":
            h *= 1.0 - 0.45 * min(1.0, max(0.0, (x - 1500) / 1000))
        return h

    def tiers(self, x, side):
        """(inner edge, outer edge, height over the floor) of each tier"""
        h = self.half(x, side)
        wh = self.wall_h(x, side)
        return [(h, h + 70, 48), (h + 70, h + 160, 48 + 0.35 * (wh - 48)), (h + 160, h + 480, wh)]

    def build(self, S, glitch=False):
        P = self.L["pal"]
        f1, f2 = P["floor"], darken(P["floor"], 0.08)
        face, top = P["face"], P["top"]
        s = 16
        for xi in range(int(-80 // s), int(self.x1 // s)):
            x = xi * s + s / 2
            fz = self.floor(x)
            hp, hm = self.half(x, 1), self.half(x, -1)
            for yi in range(int(-hm // s) - 1, int(hp // s) + 1):
                y = yi * s + s / 2
                col, g = (f1 if (xi + yi) % 2 == 0 else f2), 0.0
                if glitch:
                    r = self.rng.random()
                    if r < 0.012:
                        col = "#16121c"
                    elif r < 0.024:
                        col, g = self.rng.choice(("#3bff6e", "#ff2bd6")), 1.6
                S.box((x, y, fz - 6), (s, s, 12), col, glow=g)
            for side in (1, -1):
                for k, (a, b, h) in enumerate(self.tiers(x, side)):
                    w = b - a
                    yc = side * (a + w / 2)
                    S.box((x, yc, fz - 10 + (h + 10) / 2), (s, w, h + 10), face)
                    S.box((x, yc, fz + h + 2), (s, w, 4), top if (k < 2 or (xi % 2 == 0)) else lighten(top, 0.1))

    def ground_side(self, x, side, tier):
        a, b, h = self.tiers(x, side)[tier]
        return (a + b) / 2 * side, self.floor(x) + h + 4


# ================================================================ the stand-in herd (the Underworld's roster)
HELLFIN = {"main": "#5a1a26", "belly": "#ff8a4a", "fin": "#3a0f18", "snout": "#6a2230", "halo": "#ffb070"}
CINDER = {"main": "#3a2630", "belly": "#ff7a3a", "tail": "#2a1a20"}
BRIMSTONE = {"main": "#7a2a1a", "belly": "#ffc24a", "fin": "#4a1a10"}


def herd(S, lane, rng, n=14, x0=140, x1=900):
    for i in range(n):
        x = rng.uniform(x0, x1)
        y = rng.uniform(-0.6, 0.6) * min(lane.half(x, 1), lane.half(x, -1))
        z = lane.floor(x) + rng.uniform(14, 30)
        with S.at((x, y, z), (0, 0, rng.uniform(-12, 12))):
            if rng.random() < 0.3:
                ck.ray(S, rng.uniform(16, 22), CINDER)
            else:
                ck.shark(S, rng.uniform(16, 24), HELLFIN if rng.random() < 0.7 else BRIMSTONE, eye_style="halo", teeth=False)


def ridden(S, lane, x, y):
    z = lane.floor(x) + 18
    with S.at((x, y, z), (0, 0, 4)):
        info = ck.shark(S, 24, HELLFIN, eye_style="halo", teeth=False)
        with S.at((0.05 * 24, 0, 0)):
            ck.rider(S, info["top"])


# ================================================================ one land's shot
def kit_of(land_id):
    return {p["name"]: p["bricks"] for p in LD.build(land_id)}


def scatter(lane, rng, n, x0, x1, keep=0.62, avoid=()):
    """places in the lane's outer two thirds, not in a neck, apart from each other and from `avoid`"""
    out = []
    tries = 0
    while len(out) < n and tries < n * 60:
        tries += 1
        x = rng.uniform(x0, x1)
        if any(abs(x - nx) < 90 for nx in lane.necks):
            continue
        side = rng.choice((1, -1))
        h = lane.half(x, side)
        y = side * rng.uniform(0.3, keep) * h
        if any((x - a) ** 2 + (y - b) ** 2 < 95 ** 2 for a, b in out + list(avoid)):
            continue
        out.append((x, y))
    return out


def neck_line(S, lane, x, bricks, every, height, post=None, post_tier=0):
    """a line across a neck `height` over the floor: posts on the first tier both sides, the marker every `every`"""
    fz = lane.floor(x)
    hp, hm = lane.half(x, 1), lane.half(x, -1)
    S.box((x, (hp - hm) / 2, fz + height + 6), (1.2, hp + hm + 60, 1.2), "#2a2030")
    y = -hm + every / 2
    while y < hp:
        draw(S, bricks, (x, y, fz + height - 4), yaw=0, scale=0.9)
        y += every
    if post:
        for side in (1, -1):
            gy, gz = lane.ground_side(x, side, post_tier)
            draw(S, post, (x, gy, gz))


def shot(L, out, fast=False):
    W = L["water"]
    look = L["light"]
    end = W["see"] / W["thick"]
    S = ck.Scene(fog=(hexs(W["water"]), 0.0, end, 0.97), ambient=look["ambient"], sky=hexs(W["water"]),
                 sun=(look["sun"], look["sun_power"], look["sun_rot"]), samples=16 if fast else 48)
    rng = random.Random(L["n"])
    lane = BigLane(L, x1=3200 if L["id"] == "core" else 2800, seed=L["n"])
    K = kit_of(L["id"])
    lid = L["id"]
    cam = (-60, 0, 110)
    look_at = (1100, 0, None)
    if lid == "starfall":
        lane.big = (650, 1350)
        lane.build(S)
        star = (950, 70)
        draw(S, K["Fallen Star"], (star[0], star[1], lane.floor(star[0]) - 4), yaw=20, scale=2.4)
        S.add_point((star[0], star[1], lane.floor(star[0]) + 90), "#fff0c0", power=6.0e6, radius=1100)
        gy, gz = lane.ground_side(1500, -1, 1)
        draw(S, K["Ringed planet"], (1500, gy, gz), yaw=-30, scale=2.4)
        for (x, y) in scatter(lane, rng, 16, 250, 2500, avoid=[star]):
            nm = rng.choice(("Crystal cluster", "Crystal cluster", "Star rock", "Meteor"))
            draw(S, K[nm], (x, y, lane.floor(x)), yaw=rng.uniform(0, 360), scale=rng.uniform(0.9, 1.3))
        for x in range(200, 2600, 150):
            for side in (1, -1):
                gy, gz = lane.ground_side(x + side * 40, side, 0)
                if rng.random() < 0.6:
                    draw(S, K["Crystal cluster"] if rng.random() < 0.5 else K["Moon lamp"], (x + side * 40, gy, gz),
                         yaw=rng.uniform(0, 360), scale=0.8)
        for x in (700, 1500, 2200):
            side = rng.choice((1, -1))
            gy, gz = lane.ground_side(x, side, 1)
            draw(S, K["Comet"], (x, gy, gz + 120), yaw=180, scale=1.4)
        for nx in lane.necks:
            neck_line(S, lane, nx, K["Star bunting"], 110, 160)
        cam = (-40, -30, lane.floor(-40) + 120)
        look_at = (950, 30, lane.floor(950) + 60)
    elif lid == "clockwork":
        lane.big = (700, 1400)
        lane.build(S)
        tower = (1050, 0)
        draw(S, K["Clock tower"], (tower[0], tower[1], lane.floor(tower[0]) - 2), yaw=0, scale=1.8)
        S.add_point((1050, 0, lane.floor(1050) + 300), "#ffc46b", power=2.5e6, radius=700)
        for side in (1, -1):  # big gears on the high walls' skyline, half over the top
            for x in range(250, 2700, 420):
                a, b, h = lane.tiers(x, side)[2]
                draw(S, K["Wall gear"], (x, side * (a - 4), lane.floor(x) + h - 40 * 3.2), yaw=90 if side > 0 else -90, scale=3.2)
        # gears in the walls: on the first tier's face, centred at its top, every 140; neighbours mesh
        for side in (1, -1):
            for i, x in enumerate(range(160, 2700, 140)):
                a, b, h = lane.tiers(x, side)[0]
                draw(S, K["Wall gear"], (x, side * (a - 2), lane.floor(x) + h - 40 * 1.6), yaw=90 if side > 0 else -90, scale=1.6)
            for x in range(120, 2700, 120):  # one pipe along the first tier's top
                a, b, h = lane.tiers(x, side)[0]
                draw(S, K["Pipe and valve"], (x, side * (a + 14), lane.floor(x) + h + 4), yaw=90)
            for x in range(190, 2700, 230):
                gy, gz = lane.ground_side(x, side, 1)
                draw(S, K["Boiler"], (x, gy, gz), yaw=rng.uniform(0, 90))
                gy, gz = lane.ground_side(x + 110, side, 0)
                draw(S, K["Lamp post"], (x + 110, gy + side * 20, gz), yaw=90 if side < 0 else -90)
        for (x, y) in scatter(lane, rng, 9, 250, 2500, keep=0.85, avoid=[tower]):
            if abs(y) > 0.5 * lane.half(x, 1 if y > 0 else -1):
                draw(S, K["Floor gear"], (x, y, lane.floor(x) - 12), yaw=90 + rng.uniform(-20, 20), scale=1.3)
                draw(S, K["Steam vent"], (x + 50, y * 0.8, lane.floor(x + 50)), yaw=0)
        for nx in lane.necks:
            for d in (-280, 280):
                if 0 < nx + d < 2700 and abs(nx + d - tower[0]) > 200:
                    draw(S, K["Turntable"], (nx + d, 0, lane.floor(nx + d) + 0.5), yaw=0, scale=1.5)
        for nx in lane.necks:
            neck_line(S, lane, nx, [b for b in K["Lamp post"] if b[0] == "Glow"], 50, 150, post=K["Piston gate"])
        cam = (-60, 0, lane.floor(-60) + 120)
        look_at = (1050, 0, lane.floor(1050) + 110)
    elif lid == "beast":
        lane.big = (500, 1300)
        lane.build(S)
        # the Mouth: fangs up from the floor's edges and down from the second tier's lip, at the entry
        for side in (1, -1):
            for x in range(60, 420, 150):
                a, b, h = lane.tiers(x, side)[0]
                draw(S, K["Fang row"], (x, side * (a - 10), lane.floor(x) - 10), yaw=90 if side > 0 else -90)
                a2, b2, h2 = lane.tiers(x, side)[1]
                draw(S, K["Fang row"], (x, side * (a2 - 12), lane.floor(x) + h2 + 10), yaw=90 if side > 0 else -90,
                     flip=True)
        # ribs from the second tier, leaning in; at necks two meet high over the lane
        for side in (1, -1):
            for x in range(500, 2800, 110):
                a, b, h = lane.tiers(x, side)[1]
                draw(S, K["Rib"], (x, side * (a + 30), lane.floor(x) + h), yaw=90 if side > 0 else -90, scale=1.2)
        for nx in lane.necks:
            if nx < 450:
                continue
            fz = lane.floor(nx)
            apex = (nx, 0, fz + 330)
            for side in (1, -1):
                a, b, h = lane.tiers(nx, side)[1]
                foot = (nx, side * (a + 20), fz + h)
                mid = (nx, side * (a * 0.55), fz + h + 120)
                S.beam(foot, mid, 22, 20, LD.LANDS[2]["pal"]["main"])
                S.beam(mid, apex, 18, 16, LD.LANDS[2]["pal"]["main"])
                for k in range(4):
                    t = (k + 1) / 5
                    p = Vector(mid).lerp(Vector(apex), t)
                    S.box((p.x, p.y, p.z - 12), (5, 5, 5), "#fff0b0", glow=3.0)
        pools = scatter(lane, rng, 7, 500, 1400, keep=0.7)
        for (x, y) in pools:
            draw(S, K["Acid pool"], (x, y, lane.floor(x)), yaw=rng.uniform(0, 90), scale=rng.uniform(1.0, 1.6))
        S.add_point((900, 0, lane.floor(900) + 40), "#b6ff3a", power=8e5, radius=600)
        draw(S, K["Swallowed anchor"], (820, -170, lane.floor(820)), yaw=40, scale=1.4)
        draw(S, K["Swallowed gear"], (1100, 190, lane.floor(1100)), yaw=-30, scale=1.5)
        for (x, y) in scatter(lane, rng, 14, 450, 2600, avoid=pools + [(820, -170), (1100, 190)]):
            nm = rng.choice(("Flesh stalk", "Flesh stalk", "Molar"))
            draw(S, K[nm], (x, y, lane.floor(x)), yaw=rng.uniform(0, 360), scale=rng.uniform(1.0, 1.4))
        for x in range(300, 2600, 170):
            for side in (1, -1):
                gy, gz = lane.ground_side(x, side, 0)
                draw(S, K["Flesh bumps"], (x, gy, gz), yaw=rng.uniform(0, 360), scale=1.4)
        cam = (-80, 0, lane.floor(-80) + 75)
        look_at = (1000, 0, lane.floor(1000) + 70)
    elif lid == "glitch":
        lane.big = (500, 1200)
        lane.build(S, glitch=True)
        cur = (820, -60)
        draw(S, K["Arrow cursor"], (cur[0], cur[1], lane.floor(cur[0]) - 6), yaw=-25, scale=2.2)
        for (x, y) in scatter(lane, rng, 18, 250, 2600, avoid=[cur]):
            nm = rng.choice(("Half-loaded coral", "Checker boulder", "Low-detail kelp", "Stretched spike", "Half-loaded coral"))
            draw(S, K[nm], (x, y, lane.floor(x)), yaw=rng.uniform(0, 360), scale=rng.uniform(1.0, 1.4))
        for (x, y) in scatter(lane, rng, 8, 300, 2400, keep=0.5, avoid=[cur]):
            draw(S, K["Torn floor"], (x, y, lane.floor(x)), yaw=rng.uniform(0, 90), scale=1.5)
        for x in (500, 1050, 1700, 2200):
            side = rng.choice((1, -1))
            gy, gz = lane.ground_side(x, side, 1)
            draw(S, K["Wire cube"], (x, gy, gz + 40), yaw=rng.uniform(0, 90), scale=1.2)
        for x in range(200, 2600, 260):
            side = rng.choice((1, -1))
            gy, gz = lane.ground_side(x, side, 0)
            draw(S, K["Error sign"], (x, gy, gz), yaw=90 if side < 0 else -90, scale=1.2)
        for _ in range(60):  # cubes hanging in the water
            x = rng.uniform(150, 2400)
            y = rng.uniform(-1, 1) * lane.half(x, 1)
            z = lane.floor(x) + rng.uniform(60, 220)
            s = rng.uniform(4, 14)
            S.box((x, y, z), (s, s, s), rng.choice(("#8c93a8", "#16121c", "#3bff6e", "#ff2bd6")), rot=(rng.uniform(0, 45),) * 3,
                  glow=1.5 if rng.random() < 0.3 else 0)
        for i, nx in enumerate(lane.necks):
            fz = lane.floor(nx)
            bar = K["Loading bar"]
            draw(S, bar, (nx, 0, fz + 210), yaw=0, scale=2.2)
        cam = (-60, 0, lane.floor(-60) + 100)
        look_at = (900, 0, lane.floor(900) + 70)
    elif lid == "core":
        lane.build(S)
        cx = 2900
        draw(S, K["The Core"], (cx, 0, lane.floor(cx) - 20), yaw=0, scale=1.6)
        S.add_point((cx - 300, 0, lane.floor(cx) + 200), "#fff0b0", power=2.5e7, radius=2500)
        for x in range(200, 2600, 200):
            for side in (1, -1):
                y = side * (lane.half(x, side) - 40)
                draw(S, K["Gold pillar"], (x, y, lane.floor(x)), yaw=0, scale=1.1)
        x = 60
        y = 0
        while x < 2700:  # one river meandering down the middle, toward the Core
            y = 60 * math.sin(x / 180.0)
            S.box((x, y, lane.floor(x) + 0.8), (40, 14, 1.4), "#ffc23b", rot=(0, 0, math.degrees(math.atan(60 / 180 * math.cos(x / 180.0)))), glow=1.3)
            x += 36
        for (x, y) in scatter(lane, rng, 12, 300, 2500, keep=0.75):
            nm = rng.choice(("Gold crystals", "Gold geyser", "Gold crystals"))
            draw(S, K[nm], (x, y, lane.floor(x)), yaw=rng.uniform(0, 360), scale=rng.uniform(1.0, 1.4))
        for x in range(250, 2600, 240):
            for side in (1, -1):
                gy, gz = lane.ground_side(x, side, 0)
                draw(S, K["Gold bars"], (x, gy, gz), yaw=rng.uniform(0, 360), scale=1.3)
                gy, gz = lane.ground_side(x + 120, side, 1)
                draw(S, K["Floating rock"], (x + 120, gy - side * 60, gz + rng.uniform(40, 120)), yaw=rng.uniform(0, 360), scale=1.8)
        for nx in lane.necks:
            neck_line(S, lane, nx, K["Diamond line"], 110, 150)
        cam = (-60, 0, lane.floor(-60) + 110)
        look_at = (1600, 0, lane.floor(1600) + 60)
    herd(S, lane, rng, n=16, x0=120, x1=900)
    ridden(S, lane, 70, -10)
    # specks
    sp = hexs(W["specks"])
    for _ in range(160):
        x = rng.uniform(0, 1200)
        S.box((x, rng.uniform(-300, 300), lane.floor(x) + rng.uniform(5, 200)), (0.7, 0.7, 0.7), sp, glow=1.5)
    S.camera(cam, look_at, lens=20)
    S.scene.camera.data.clip_end = 8000
    w, h = (960, 540) if fast else (1600, 900)
    S.render(os.path.join(out, lid, "shot.png"), w, h)


# ================================================================ each prop alone
def prop_card(L, p, idx, out, fast=False):
    P = L["pal"]
    W = L["water"]
    look = L["light"]
    S = ck.Scene(fog=None, ambient=lighten(look["ambient"], 0.35), sky=lighten(hexs(W["water"]), 0.55),
                 sun=("#fff6ea", 3.0, (52, 0, 215)), samples=16 if fast else 40)
    b = p["bricks"]
    S.track = []
    draw(S, b)
    pts = list(S.track)
    S.track = None
    lo = Vector((min(q.x for q in pts), min(q.y for q in pts), min(q.z for q in pts)))
    hi = Vector((max(q.x for q in pts), max(q.y for q in pts), max(q.z for q in pts)))
    size = hi - lo
    span = max(size.x, size.y, 40)
    # context: a floor pad always; a wall block for wall pieces
    S.box(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, min(lo.z, 0) - 2), (span * 1.6, span * 1.6, 4), P["floor"])
    role = p["role"]
    if role == "wall":
        S.box((hi.x + 18 if p["name"] != "Pipe and valve" else (lo.x + hi.x) / 2, (lo.y + hi.y) / 2,
               (40 if p["name"] == "Wall gear" else 0) / 2 - 2),
              (36 if p["name"] != "Pipe and valve" else 40, span * 1.3, (40 if p["name"] == "Wall gear" else 0) + 4 + 2 * 2),
              P["face"])
        if p["name"] == "Wall gear":
            S.box((hi.x + 18, (lo.y + hi.y) / 2, 42), (36, span * 1.3, 4), P["top"])
    # a rider for scale (5 studs), at the front-left
    with S.at((lo.x - 6, lo.y - 4, 0), (0, 0, 0)):
        ck.rider(S, 0.2)
    pts.append(Vector((lo.x - 8, lo.y - 6, 0)))
    mid = (lo + hi) / 2
    d = Vector((-1.0, -0.75, 0.55)).normalized()
    cam = S.camera(mid + d * 2000, mid, ortho=10)
    rot = cam.rotation_euler.to_matrix()
    ax, ay = rot.col[0], rot.col[1]
    us = [(q - mid).dot(ax) for q in pts]
    vs = [(q - mid).dot(ay) for q in pts]
    cw, chh = (480, 360) if fast else (720, 540)
    sp = max(max(us) - min(us), (max(vs) - min(vs)) * cw / chh) * 1.15
    cam.data.ortho_scale = sp
    cam.location = mid + d * 2000 + ax * (max(us) + min(us)) / 2 + ay * (max(vs) + min(vs)) / 2
    cam.data.clip_end = 6000
    S.render(os.path.join(out, L["id"], "prop_%02d.png" % idx), cw, chh)
    return {"name": p["name"], "role": role, "note": p["note"], "parts": len(b),
            "glow": sum(1 for x in b if x[0] == "Glow"), "size": [round(size.y), round(size.z), round(size.x)],
            "file": "%s/prop_%02d.png" % (L["id"], idx)}


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = os.path.abspath(argv[0])
    only = set(argv[argv.index("--only") + 1].split(",")) if "--only" in argv else None
    fast = "--fast" in argv
    index_path = os.path.join(out, "index.json")
    index = json.load(open(index_path)) if os.path.exists(index_path) else {}
    for L in LD.LANDS:
        if only and L["id"] not in only:
            continue
        if "--shots-only" not in argv:
            cards = []
            for i, p in enumerate(LD.build(L["id"]), 1):
                print("== prop", L["id"], p["name"], flush=True)
                cards.append(prop_card(L, p, i, out, fast))
            index[L["id"]] = {"props": cards}
        if "--props-only" not in argv:
            print("== shot", L["id"], flush=True)
            shot(L, out, fast)
        os.makedirs(out, exist_ok=True)
        with open(index_path, "w") as f:
            json.dump(index, f, indent=1)


if __name__ == "__main__":
    main()
