"""The next five areas, past the Underworld's portal: two or three options each, with their fish. Data for
docs/design/next-areas.md and for the concept renders (tools/blender/concept_kit.py builds them; tools/blender/
next_areas_sheet.py lays out the sheets). Concepts only: nothing here is in the game.

This file never imports bpy: the build functions get the kit (K) from bind(), so the sheet script can read the data."""

import math

K = None  # the concept kit, given by bind()


def bind(kit):
    global K
    K = kit


# ---------------------------------------------------------------- prop helpers (all boxes)
def sides(lane, rng, x0=20, x1=430, every=34, inner=0.72, outer=0.98):
    """places for props along both sides, in the outer third of the lane"""
    out = []
    x = x0
    while x < x1:
        for side in (1, -1):
            h = lane.half(x, side)
            y = side * h * rng.uniform(inner, outer)
            out.append((x + rng.uniform(-8, 8), y, lane.floor(x), side))
        x += every * rng.uniform(0.8, 1.2)
    return out


def sphere(S, c, R, col, glow=0.0, n=6, alpha=1.0):
    """a ball of a few big slices, each a plus of two boxes"""
    for k in range(n):
        z0 = -R + (k + 0.5) * 2 * R / n
        r = math.sqrt(max(R * R - z0 * z0, 0.01))
        h = 2 * R / n
        S.box((c[0], c[1], c[2] + z0), (2 * r, 2 * r * 0.72, h), col, glow=glow, alpha=alpha)
        S.box((c[0], c[1], c[2] + z0), (2 * r * 0.72, 2 * r, h), col, glow=glow, alpha=alpha)


def spire(S, x, y, z, h, w, col, tip=None, glow=0.0, lean=(0, 0)):
    """a pointed tower of three narrowing blocks and a point"""
    hs = [0.45, 0.33, 0.22]
    ws = [1.0, 0.72, 0.48]
    zz = z
    for k in range(3):
        S.box((x + lean[0] * zz * 0.0, y, zz + h * hs[k] / 2), (w * ws[k], w * ws[k], h * hs[k]), col, glow=glow)
        zz += h * hs[k]
    S.spike((x, y, zz - 0.2), (x + lean[0], y + lean[1], zz + h * 0.35), w * 0.24, tip or col, glow=glow)


def crystal(S, x, y, z, h, col, glow=1.5, n=5, rng=None, tip=None):
    """a cluster of crystals: turned blocks leaning out from one root, each with a point"""
    for k in range(n):
        a = 2 * math.pi * k / n + (rng.uniform(0, 1) if rng else 0)
        lean = 0.0 if k == 0 else 0.45
        hh = h * (1.0 if k == 0 else (0.55 + 0.3 * ((k * 37) % 10) / 10))
        w = h * 0.22 * (1.0 if k == 0 else 0.7)
        d = (math.cos(a) * lean, math.sin(a) * lean, 1.0)
        p0 = (x, y, z)
        p1 = (x + d[0] * hh, y + d[1] * hh, z + hh * 0.9)
        S.beam(p0, p1, w, w, col, glow=glow * 0.4)
        S.spike(p1, (p1[0] + d[0] * w * 1.2, p1[1] + d[1] * w * 1.2, p1[2] + w * 1.3), w * 0.5, tip or col, glow=glow)


def arch(S, x, y, z, span, h, thick, col, n=9, along="y", glow=0.0, col2=None):
    """an arch of n turned blocks, standing across the lane (along='y') or along it"""
    pts = []
    for k in range(n + 1):
        a = math.pi * k / n
        u = -math.cos(a) * span / 2
        v = math.sin(a) * h
        pts.append((x, y + u, z + v) if along == "y" else (x + u, y, z + v))
    for k in range(n):
        S.beam(pts[k], pts[k + 1], thick, thick * 1.2, col if (k % 2 == 0 or not col2) else col2, glow=glow)


def gear(S, c, r, col, teeth=10, thick=3.0, plane="xz", hub=None):
    """a gear standing up: a ring of blocks, teeth, a hub"""
    S.ring(c, r, (r * 0.6, thick, r * 0.35) if plane == "xz" else (thick, r * 0.6, r * 0.35), teeth, col, plane=plane)
    S.ring(c, r * 1.12, (r * 0.22, thick * 0.9, r * 0.25) if plane == "xz" else (thick * 0.9, r * 0.22, r * 0.25),
           teeth, col, plane=plane)
    if plane == "xz":
        S.box(c, (r * 0.9, thick * 0.8, r * 0.9), hub or col)
        S.box(c, (r * 0.35, thick * 1.4, r * 0.35), "#2a2a30")
    else:
        S.box(c, (thick * 0.8, r * 0.9, r * 0.9), hub or col)
        S.box(c, (thick * 1.4, r * 0.35, r * 0.35), "#2a2a30")


# ================================================================ AREA 1: through the portal (relief after the fire)
# ---- 1A Frostbite Rift
def props_1a(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=30):
        r = rng.random()
        if r < 0.55:
            spire(S, x, y, z, rng.uniform(18, 40), rng.uniform(5, 9), "#a8ecff", tip="#ffffff")
        elif r < 0.8:
            S.box((x, y, z + 3), (rng.uniform(8, 14), rng.uniform(8, 14), 6), "#f4fbff")
            S.box((x, y, z + 7), (6, 6, 3), "#dff6ff")
        else:
            crystal(S, x, y, z, rng.uniform(8, 14), "#7fe6ff", glow=0.8, n=4, rng=rng, tip="#ffffff")
    # the landmark: a giant frozen beast in a block of clear ice, a frozen fall behind it
    x, y = 205, 55
    z = lane.floor(x)
    S.box((x, y, z + 24), (60, 34, 48), "#bff2ff", alpha=0.45)
    with S.at((x, y, z + 22), (0, 8, 160), 1.0):
        K.shark(S, 44, {"main": "#2b3a6b", "belly": "#4f6aa8", "fin": "#22305a"}, eye_style="bead", teeth=True)
    S.box((x, y, z + 49), (62, 36, 3), "#ffffff")
    # icicles under an ice bridge over the lane
    bx = 330
    bz = lane.floor(bx) + 62
    S.box((bx, 0, bz), (16, 260, 8), "#cfefff")
    S.box((bx, 0, bz + 5), (16, 260, 2.5), "#ffffff")
    for k in range(-11, 12):
        hh = 6 + (k * 7919 % 11)
        S.spike((bx, k * 11, bz - 4), (bx, k * 11, bz - 4 - hh), 2.2, "#a8ecff")


def x_narwhal(S, L, c, info):
    S.beam((0.48 * L, 0, -0.02 * L), (0.98 * L, 0, 0.02 * L), 0.035 * L, 0.035 * L, "#e9fbff", glow=1.2)
    for k in range(5):
        S.box((0.55 * L + k * 0.085 * L, 0, -0.012 * L + k * 0.006 * L), (0.012 * L, 0.045 * L, 0.045 * L), "#9fe8ff",
              glow=1.5)


def x_nothosaur(S, L, c, info):
    for i in range(5):  # a frost ridge down the back
        p = (0.08 * L - i * 0.07 * L, 0, 0.08 * L)
        S.spike(p, (p[0] - 0.02 * L, 0, p[2] + 0.06 * L), 0.022 * L, "#e9fbff", glow=0.6)


def x_wyrm(S, L, c, info):
    pts = info["pts"]
    for i in (1, 3, 5, 7):  # icebergs riding its back
        a, b = pts[i], pts[i + 1]
        m = (a + b) / 2
        r = 0.09 * L * (1 - 0.62 * i / 10)
        S.box((m.x, m.y, m.z + r * 0.75), (r * 1.3, r * 0.9, r * 0.6), "#f4fbff")
        S.spike((m.x, m.y, m.z + r * 1.0), (m.x - r * 0.2, m.y, m.z + r * 2.1), r * 0.4, "#bff2ff", glow=0.6)
    hp = pts[0]
    for k in range(6):  # breath of snow
        S.box((hp.x + 0.16 * L + k * 0.035 * L, hp.y + (k % 2 - 0.5) * 0.02 * L, hp.z - 0.01 * L + (k % 3) * 0.01 * L),
              (0.02 * L, 0.02 * L, 0.02 * L), "#ffffff", glow=2.0)


OPT_1A = {
    "id": "1A", "name": "Frostbite Rift", "seed": 11,
    "theme": "Through the fire into ice: a frozen land under the Underworld, bright and cold after the dark heat.",
    "palette": {"floor": "#d4e8f4", "floor2": "#c4def0", "terrace": "#a8d4ec", "top": "#f4fbff", "wall": "#4f8fd6"},
    "swatches": ["#eaf7ff", "#a8ecff", "#4f8fd6", "#23305e", "#7fe6ff"],
    "look": {"fog": "#b4d8ee", "fog_start": 60, "fog_end": 720, "fog_most": 0.85, "ambient": "#a8c8e8", "sun": "#f2fbff",
             "sun_power": 3.4, "specks": "#ffffff", "card": "#8ab4d4"},
    "water": {"water": (198, 232, 248), "see": 1800, "thick": 0.5, "tint": (236, 250, 255), "glow": (127, 255, 240),
              "light": "white-blue daylight from nowhere, sharp shadows; snow drifting"},
    "near": "Coral Reef's sky blue; told apart by being nearly white",
    "landmarks": ["ice spires with white points", "a giant beast frozen in a block of clear ice",
                  "an ice bridge over the lane, hung with icicles", "snow caps on every terrace"],
    "fish": [
        {"name": "Frost Minnow", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a pale blue minnow whose fin tips are frosted white",
         "c": {"main": "#8fd3f4", "belly": "#e9fbff", "fin": "#ffffff", "accent": "#5fb6e6"}, "kw": {"stripes": (0.05,)}},
        {"name": "Glacier Narwhal", "rarity": "Epic", "archetype": "whale", "size": 14, "plan": "whale",
         "idea": "a speckled white whale with a long tusk of ice that glows",
         "c": {"main": "#b8c8d6", "belly": "#f7fbff", "fin": "#9fb2c4", "groove": "#c7d7e2"},
         "kw": {"flippers": 0.12, "grooves": False}, "extra": x_narwhal},
        {"name": "Icefang Nothosaur", "rarity": "Legendary", "archetype": "long-neck reptile", "size": 22, "plan": "longneck",
         "idea": "a long, low sea lizard (a real Triassic one) with crossed fangs and a ridge of frost; halo eyes",
         "c": {"main": "#3f6fb8", "belly": "#cfe9ff", "band": "#5a8ad0", "head": "#355fa0", "flipper": "#2f548f",
               "halo": "#bff7ff"}, "kw": {"neck": 0.32}, "extra": x_nothosaur},
        {"name": "Iceberg Wyrm", "rarity": "Mythic", "archetype": "serpent", "size": 42, "plan": "serpent",
         "idea": "a sea serpent with icebergs riding its back, breathing snow",
         "c": {"main": "#2e4f9a", "belly": "#bfe7ff", "head": "#284689", "ridge": "#e9fbff", "eye": "#7ff8ff"},
         "kw": {"eye_style": "glow", "ridge": False, "glow_line": "#7fe6ff", "thick": 0.12, "wave": 0.08}, "extra": x_wyrm},
    ],
    "props": props_1a,
}


# ---- 1B The Jewel Box
GEMS = ["#ff3b6b", "#2fd68a", "#3b7bff", "#ffc23b", "#b05cff"]


def props_1b(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=26):
        col = rng.choice(GEMS)
        if rng.random() < 0.7:
            crystal(S, x, y, z, rng.uniform(10, 22), col, glow=1.4, n=rng.choice((3, 5)), rng=rng)
        else:
            S.box((x, y, z + 4), (12, 12, 8), "#d9c4a4")
            crystal(S, x, y, z + 8, 7, col, glow=1.6, n=3, rng=rng)
    # the landmark: a cracked-open geode the lane passes through
    x = 230
    z = lane.floor(x)
    arch(S, x, 0, z, 190, 95, 22, "#cdb48f", n=11)
    arch(S, x + 2, 0, z + 2, 160, 80, 10, "#b05cff", n=11, glow=1.2, col2="#ff5fd2")
    for k in range(-4, 5):
        a = math.pi * (k + 5) / 10
        u, v = -math.cos(a) * 75, math.sin(a) * 70
        S.spike((x + 4, u, z + v), (x + 4, u * 0.82, z + v * 0.82), 3.5, GEMS[k % 5], glow=1.8)
    # a hanging chandelier of gems further on
    for k in range(5):
        crystal(S, 360 + k * 9, -20 + k * 10, lane.floor(360) + 8, 18 + 4 * k, GEMS[k], glow=1.6, n=5, rng=rng)


def x_guppy(S, L, c, info):
    S.spike((0.02 * L, 0, info["top"] - 0.02 * L), (-0.04 * L, 0, info["top"] + 0.35 * L), 0.09 * L, "#ff3b6b", glow=1.5)


def x_stetha(S, L, c, info):
    # the anvil on its back: a tower with a brush-like flat top, here cut from gem
    H = info["H"]
    S.box((-0.02 * L, 0, 0.62 * H), (0.08 * L, 0.06 * L, 0.35 * H), "#3a2f4a")
    S.box((-0.02 * L, 0, 0.95 * H), (0.16 * L, 0.1 * L, 0.3 * H), "#2fd68a", glow=1.3)
    for k in range(4):
        S.spike((-0.08 * L + k * 0.04 * L, 0, 1.1 * H), (-0.08 * L + k * 0.04 * L, 0, 1.3 * H), 0.015 * L, "#bfffe0",
                glow=2.0)


def x_bowhead(S, L, c, info):
    H = info["H"]
    # the crack down its flank, crystals glowing inside
    for k in range(6):
        x = 0.15 * L - k * 0.07 * L
        S.box((x, -0.155 * L, 0.05 * H + (k % 2) * 0.1 * H), (0.06 * L, 0.03 * L, 0.18 * H), "#2a1c34")
        S.spike((x, -0.16 * L, 0.05 * H + (k % 2) * 0.1 * H), (x, -0.22 * L, 0.12 * H + (k % 2) * 0.1 * H), 0.02 * L,
                GEMS[k % 5], glow=2.0)
    for k in range(4):
        S.spike((0.1 * L - k * 0.09 * L, 0, 0.5 * H), (0.08 * L - k * 0.09 * L, 0, 0.75 * H), 0.03 * L, GEMS[(k + 2) % 5],
                glow=1.6)


OPT_1B = {
    "id": "1B", "name": "The Jewel Box", "seed": 12,
    "theme": "Inside a geode the size of a mountain: cream rock cracked open, gems of every colour growing from it.",
    "palette": {"floor": "#efe2cc", "floor2": "#e4d3b8", "terrace": "#d9c4a4", "top": "#f7eedf", "wall": "#a88a66"},
    "swatches": ["#efe2cc", "#a88a66", "#ff3b6b", "#2fd68a", "#3b7bff", "#ffc23b"],
    "look": {"fog": "#ecd6be", "fog_start": 60, "fog_end": 680, "fog_most": 0.85, "ambient": "#d8bfc8", "sun": "#ffe9cf",
             "sun_power": 3.0, "specks": "#ffe6f2", "card": "#8a7058"},
    "water": {"water": (236, 214, 190), "see": 1800, "thick": 0.55, "tint": (255, 240, 236), "glow": (255, 95, 210),
              "light": "warm cream, the gems lighting their own patches in five colours"},
    "near": "no land is cream; the Shallows' sand floor is nearest",
    "landmarks": ["gem clusters in five colours", "a cracked-open geode the lane runs through",
                  "a hanging chandelier of crystals", "cream rock with gem veins"],
    "fish": [
        {"name": "Gemback Guppy", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a little fish with one big ruby growing out of its back",
         "c": {"main": "#f0e0c8", "belly": "#fff6ea", "fin": "#ff8fb0"}, "kw": {"tail": "fan", "big_tail": 1.2},
         "extra": x_guppy},
        {"name": "Ruby Ammonite", "rarity": "Rare", "archetype": "coiled shell", "size": 10, "plan": "coil",
         "idea": "a real prehistoric coiled-shell squid, its shell cut from ruby",
         "c": {"main": "#e8335f", "band": "#ff7a9a", "body": "#f3c9a8", "core": "#ffd0dc"}, "kw": {"glow_edge": 0.6}},
        {"name": "Anvilfin Shark", "rarity": "Legendary", "archetype": "shark", "size": 22, "plan": "shark",
         "idea": "Stethacanthus, the real shark with an anvil on its back; here the anvil is an emerald",
         "c": {"main": "#4a3f5c", "belly": "#d9cfe6", "fin": "#3a2f4a", "halo": "#bfffe0"},
         "kw": {"eye_style": "halo", "dorsal": False}, "extra": x_stetha},
        {"name": "Geode Bowhead", "rarity": "Mythic", "archetype": "whale", "size": 44, "plan": "whale",
         "idea": "a stone bowhead whale split down one side, crystals glowing in the crack",
         "c": {"main": "#5e4a3c", "belly": "#efe2cc", "chin": "#f4ead8", "fin": "#4a3a2e", "eye": "#ff5fd2"},
         "kw": {"head": "bow", "eye_style": "glow", "grooves": False}, "extra": x_bowhead},
    ],
    "props": props_1b,
}


# ---- 3C Glowshroom Grotto (first drawn as 1C; moved to area 3 on the look check)
def mushroom(S, x, y, z, h, cap, stem="#f2e6c8", glow_under="#5fffe0", spots="#fff4d6", rng=None):
    S.box((x, y, z + h * 0.4), (h * 0.18, h * 0.18, h * 0.8), stem)
    S.box((x, y, z + h * 0.82), (h * 0.85, h * 0.85, h * 0.16), cap)
    S.box((x, y, z + h * 0.96), (h * 0.6, h * 0.6, h * 0.14), cap)
    S.box((x, y, z + h * 1.06), (h * 0.3, h * 0.3, h * 0.08), cap)
    S.box((x, y, z + h * 0.73), (h * 0.7, h * 0.7, h * 0.03), glow_under, glow=2.5)
    for k in range(4):
        a = k * 1.6
        S.box((x + math.cos(a) * h * 0.25, y + math.sin(a) * h * 0.25, z + h * 1.035), (h * 0.1, h * 0.1, h * 0.03), spots)


def props_3c(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=28):
        r = rng.random()
        if r < 0.6:
            mushroom(S, x, y, z, rng.uniform(12, 30), rng.choice(["#ff7a3d", "#2fd6c0", "#ffb03b"]))
        elif r < 0.85:
            sphere(S, (x, y, z + 5), 5, "#c9f0a0", glow=0.3, n=4)
        else:
            for k in range(3):
                S.box((x + k * 3, y, z + 2 + k), (2, 2, 4 + 3 * k), "#5fffe0", glow=2.0)
    # the landmark: one colossal mushroom over the lane, spores falling from its gills
    x = 220
    z = lane.floor(x)
    mushroom(S, x, 40, z, 120, "#ff7a3d")
    for k in range(60):
        S.box((x + rng.uniform(-45, 45), 40 + rng.uniform(-45, 45), z + rng.uniform(10, 80)), (0.6, 0.6, 0.6), "#5fffe0",
              glow=3.0)
    # root arches
    for xx in (120, 330):
        arch(S, xx, 0, lane.floor(xx), 170, 70, 7, "#6b4a7a", n=9)


def x_blenny(S, L, c, info):
    H = info["H"]
    S.box((0.3 * L, 0, 0.55 * H), (0.32 * L, 0.32 * L, 0.12 * H), "#ff7a3d")
    S.box((0.3 * L, 0, 0.68 * H), (0.18 * L, 0.18 * L, 0.12 * H), "#ff7a3d")
    S.box((0.3 * L, 0, 0.47 * H), (0.26 * L, 0.26 * L, 0.03 * H), "#5fffe0", glow=2.5)



def x_sporemother(S, L, c, info):
    for k in range(5):  # little mushroom caps on its bell
        a = 2 * math.pi * k / 5
        S.box((math.cos(a) * 0.16 * L, math.sin(a) * 0.16 * L, 0.5 * L), (0.06 * L, 0.06 * L, 0.04 * L), "#ff7a3d")


OPT_3C = {
    "id": "3C", "name": "Glowshroom Grotto", "seed": 13,
    "theme": "A cave of giant mushrooms: plum water, orange and teal caps, glowing gills and spores drifting like snow.",
    "palette": {"floor": "#5b3f6e", "floor2": "#654878", "terrace": "#7a9a4a", "top": "#9fd06a", "wall": "#3d2850"},
    "swatches": ["#5b3f6e", "#3d2850", "#ff7a3d", "#2fd6c0", "#5fffe0", "#9fd06a"],
    "look": {"bloom": True, "fog": "#8c6aa0", "fog_start": 50, "fog_end": 620, "fog_most": 0.9, "ambient": "#8a6aa8", "sun": "#ffd9c0",
             "sun_power": 2.2, "specks": "#5fffe0", "card": "#e6dcef"},
    "water": {"water": (140, 96, 156), "see": 1500, "thick": 0.7, "tint": (240, 226, 255), "glow": (95, 255, 224),
              "light": "dim plum; the caps' gills and the spores are the light"},
    "near": "Twilight's lilac and, three lands up, the Underworld's indigo: warmer and with orange caps, but the nearest to an old land of any option",
    "landmarks": ["mushrooms in three sizes, gills glowing", "one colossal mushroom over the lane raining spores",
                  "root arches", "moss puffballs"],
    "phone": "leans on glow (gills, spores): on a weak phone it is a plum cave with orange caps",
    "fish": [
        {"name": "Capped Blenny", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a round-faced little blenny wearing an orange mushroom cap",
         "c": {"main": "#c9a0d8", "belly": "#f1e4f6", "fin": "#a77cc0"}, "kw": {"depth": 0.36}, "extra": x_blenny},
        {"name": "Lantern Trilobite", "rarity": "Epic", "archetype": "crawler", "size": 12, "plan": "crawler",
         "idea": "a real trilobite, lamps of glowing fungus along its shell",
         "c": {"main": "#6b4a7a", "dark": "#4b325a", "top": "#9fd06a", "eye": "#5fffe0", "eye_glow": 2.0},
         "kw": {"lamps": "#5fffe0"}},
        {"name": "Toadstool Henodus", "rarity": "Legendary", "archetype": "shelled", "size": 22, "plan": "shelled",
         "idea": "Henodus, a real flat-shelled Triassic reptile, its shell a spotted toadstool cap; halo eyes",
         "c": {"main": "#d9c8a8", "shell": "#b08a68", "flipper": "#c4b090", "head": "#d9c8a8", "halo": "#5fffe0"},
         "kw": {"square": True, "cap": "#ff7a3d", "spots": "#fff4d6", "eye_style": "halo"}},
        {"name": "Sporemother", "rarity": "Secret", "archetype": "jelly", "size": 34, "plan": "jelly",
         "idea": "a jellyfish that is half mushroom, raining glowing spores as it pulses",
         "c": {"main": "#2fd6c0", "inner": "#5fffe0", "arm": "#ff7a3d", "tent": "#5fffe0", "glow": 1.0},
         "extra": x_sporemother},
    ],
    "props": props_3c,
}


# ================================================================ AREA 2: something was built here
# ---- 2A Drowned Temple
def column(S, x, y, z, h, col="#e8c98a", band="#ffc83d", broken=False):
    S.box((x, y, z + 1.5), (9, 9, 3), col)
    hh = h * (0.6 if broken else 1.0)
    for k in range(4):
        S.box((x, y, z + 3 + hh * (k + 0.5) / 4), (6 - (k % 2) * 0.4, 6 - (k % 2) * 0.4, hh / 4), col)
    S.box((x, y, z + 3 + hh * 0.3), (6.4, 6.4, 1), band)
    if not broken:
        S.box((x, y, z + 3 + hh + 1.5), (9, 9, 3), col)
        S.box((x, y, z + 3 + hh + 0.2), (7.5, 7.5, 0.8), band)


def props_2a(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=24):
        r = rng.random()
        if r < 0.6:
            column(S, x, y, z, rng.uniform(18, 32), broken=rng.random() < 0.4)
        elif r < 0.8:
            for k in range(rng.randint(3, 7)):
                S.box((x + rng.uniform(-4, 4), y + rng.uniform(-4, 4), z + 0.4 + k * 0.3), (1.6, 1.6, 0.4), "#ffc83d",
                      glow=0.4)
        else:
            S.box((x, y, z + 2), (10, 8, 4), "#2fbf9a")
            S.box((x, y, z + 5), (8, 6, 2), "#ffc83d")
    # the landmark: a stepped temple with a giant stone fish head over its door
    x, y = 205, 44
    z = lane.floor(x)
    for k in range(5):
        w = 60 - k * 11
        S.box((x, y, z + 5 + k * 10), (w, w, 10), "#e8c98a" if k % 2 == 0 else "#d4b072")
    S.box((x, y, z + 58), (12, 12, 8), "#2fbf9a")
    S.box((x, y, z + 63), (14, 14, 2), "#ffc83d", glow=0.5)
    with S.at((x - 31, y, z + 14), (0, 0, 180), 1.0):  # the fish head over the door, facing the lane
        S.box((0, 0, 0), (24, 26, 26), "#d4b072")
        S.beam((10, 0, -2), (22, 0, -4), 14, 18, "#d4b072")
        S.box((22, 0, -9), (2, 14, 3), "#3a2a1a")
        for sg in (1, -1):
            S.box((6, sg * 13.2, 5), (6, 0.8, 6), "#2fbf9a", glow=1.0)
            S.box((7, sg * 13.6, 5), (3, 0.8, 3), "#1a1420")
        S.box((0, 0, 14), (20, 22, 3), "#ffc83d")
    # a gate of two columns and a lintel over the lane
    gx = 140
    gz = lane.floor(gx)
    for sg in (1, -1):
        column(S, gx, sg * 48, gz, 44)
    S.box((gx, 0, gz + 52), (12, 110, 7), "#e8c98a")
    S.box((gx, 0, gz + 56.5), (12.5, 112, 2), "#ffc83d")


def x_coelacanth(S, L, c, info):
    H, W = info["H"], info["W"]
    for k, (x, z) in enumerate([(0.1, 0.1), (-0.05, -0.1), (0.2, -0.2), (-0.15, 0.15), (0.0, 0.25), (-0.18, -0.05)]):
        for sg in (1, -1):
            S.box((x * L, sg * 0.51 * W, z * H), (0.04 * L, 0.03 * W, 0.04 * L), "#f2e8c8")


def x_pharaoh(S, L, c, info):
    # a striped headdress over its head
    for k in range(5):
        S.box((0.12 * L - k * 0.035 * L, 0, 0.06 * L), (0.03 * L, 0.3 * L - k * 0.03 * L, 0.03 * L),
              "#ffc83d" if k % 2 == 0 else "#2fbf9a", glow=0.3 if k % 2 == 0 else 0)
    S.box((0.17 * L, 0, 0.07 * L), (0.04 * L, 0.05 * L, 0.06 * L), "#2fbf9a", glow=1.2)


def x_idol(S, L, c, info):
    pts = info["pts"]
    hp = pts[0]
    for sg in (1, -1):  # a gold crown and gold cracks
        S.beam((hp.x - 0.02 * L, sg * 0.04 * L, hp.z + 0.05 * L), (hp.x - 0.08 * L, sg * 0.07 * L, hp.z + 0.12 * L), 0.015 * L,
               0.015 * L, "#ffc83d", glow=0.8)
    for i in (2, 4, 6):
        m = (pts[i] + pts[i + 1]) / 2
        r = 0.09 * L * (1 - 0.62 * i / 10)
        S.box((m.x, m.y, m.z + r * 0.51), (0.02 * L, r * 0.8, 0.005 * L), "#ffc83d", glow=1.5)


OPT_2A = {
    "id": "2A", "name": "Drowned Temple", "seed": 21,
    "theme": "A lost kingdom of sandstone and gold, half buried: columns, a stepped temple, coins in the sand.",
    "palette": {"floor": "#f0dca8", "floor2": "#e6cf94", "terrace": "#d4b072", "top": "#2fbf9a", "wall": "#b5653a"},
    "swatches": ["#f0dca8", "#d4b072", "#ffc83d", "#2fbf9a", "#b5653a"],
    "look": {"fog": "#5fbcb0", "fog_start": 60, "fog_end": 700, "fog_most": 0.85, "ambient": "#9ac8c0", "sun": "#ffe2a8",
             "sun_power": 3.4, "specks": "#ffe9a0", "card": "#e6efe8"},
    "water": {"water": (70, 178, 168), "see": 1800, "thick": 0.55, "tint": (230, 255, 240), "glow": (255, 200, 61),
              "light": "jade water, a warm gold sun on the stone"},
    "near": "Shipwrecks' teal, but greener, and with warm sandstone where the wrecks are brown",
    "landmarks": ["columns, whole and broken", "a stepped temple with a stone fish head over its door",
                  "a gate of two columns over the lane", "coins scattered in the sand"],
    "fish": [
        {"name": "Coin Carp", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a round gold carp with scales like coins; one coin missing",
         "c": {"main": "#ffc83d", "belly": "#fff0b0", "fin": "#e8a020", "accent": "#e8a020"},
         "kw": {"depth": 0.5, "stripes": (-0.05, 0.12)}},
        {"name": "Temple Coelacanth", "rarity": "Rare", "archetype": "plain fish (living fossil)", "size": 12, "plan": "fish",
         "idea": "the real living fossil with fins on stalks, its scales tiled like temple stone",
         "c": {"main": "#3c6f9a", "belly": "#6a9ac0", "fin": "#2e5a80"}, "kw": {"lobes": True, "depth": 0.34},
         "extra": x_coelacanth},
        {"name": "Pharaoh Ray", "rarity": "Legendary", "archetype": "flat", "size": 22, "plan": "ray",
         "idea": "a ray in a striped gold and jade headdress, a jewel on its brow",
         "c": {"main": "#c99a5a", "belly": "#f0dca8", "tail": "#ffc83d"}, "kw": {"spots": "#2fbf9a"}, "extra": x_pharaoh},
        {"name": "Jade Idol Serpent", "rarity": "Mythic", "archetype": "serpent", "size": 42, "plan": "serpent",
         "idea": "the temple's jade statue of a serpent, woken: gold crown, gold light in its cracks",
         "c": {"main": "#2fbf9a", "belly": "#9fe8c8", "head": "#22a080", "ridge": "#ffc83d", "eye": "#ffe066"},
         "kw": {"eye_style": "glow", "wave": 0.07}, "extra": x_idol},
    ],
    "props": props_2a,
}


# ---- 2B Clockwork Deep
def pipe(S, pts, r, col, joint="#8a5a2a"):
    for a, b in zip(pts, pts[1:]):
        S.beam(a, b, r, r, col)
        S.box(b, (r * 1.4, r * 1.4, r * 1.4), joint)


def props_2b(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=30):
        r = rng.random()
        if r < 0.45:
            rr = rng.uniform(7, 14)
            gear(S, (x, y, z + rr * 0.8), rr, rng.choice(["#d9a441", "#b8642f"]), teeth=rng.choice((8, 10, 12)))
        elif r < 0.75:
            pipe(S, [(x, y, z), (x, y, z + 14), (x + 10, y, z + 14), (x + 10, y - side * 12, z + 14)], 2.6, "#b8642f")
            S.box((x + 10, y - side * 12, z + 18), (2, 2, 6), "#f4f4f4", glow=0.6, alpha=0.6)
        else:
            S.box((x, y, z + 3), (8, 8, 6), "#3a3f4a")
            S.box((x, y, z + 6.5), (3, 3, 1), "#ffb13b", glow=3.0)
    # the landmark: a clock tower with a face of gears, half sunk
    x, y = 240, 58
    z = lane.floor(x)
    S.box((x, y, z + 40), (30, 30, 80), "#6a5038")
    S.box((x, y, z + 82), (34, 34, 4), "#d9a441")
    S.spike((x, y, z + 84), (x, y, z + 108), 16, "#2e8c8c")
    S.box((x - 15.5, y, z + 60), (1, 24, 24), "#f2e6c8", glow=0.6)
    gear(S, (x - 16.5, y, z + 60), 9, "#d9a441", teeth=12, plane="yz", thick=1.5)
    S.beam((x - 17.5, y, z + 60), (x - 17.5, y + 2, z + 68), 1.2, 1, "#2a2a30")
    S.beam((x - 17.5, y, z + 60), (x - 17.5, y + 6, z + 58), 1.2, 1, "#2a2a30")
    # a big gear rolling across the lane on an axle
    gx = 140
    gear(S, (gx, -20, lane.floor(gx) + 30), 28, "#d9a441", teeth=14, plane="yz", thick=4, hub="#b8642f")
    pipe(S, [(gx - 40, -110, lane.floor(gx) + 50), (gx - 40, 110, lane.floor(gx) + 50)], 4, "#b8642f")


def x_windup(S, L, c, info):
    H = info["H"]
    S.box((0.0, 0, 0.6 * H), (0.04 * L, 0.04 * L, 0.25 * H), "#d9a441")
    for sg in (1, -1):
        S.box((0.0, sg * 0.1 * L, 0.78 * H), (0.04 * L, 0.14 * L, 0.18 * H), "#d9a441")
    for x in (-0.1, 0.05, 0.2):
        for sg in (1, -1):
            S.box((x * L, sg * 0.125 * L, 0.0), (0.02 * L, 0.01 * L, 0.02 * L), "#6a5038")


def x_horseshoe(S, L, c, info):
    gear(S, (0.33 * L, 0, 0.13 * L), 0.08 * L, "#d9a441", teeth=8, plane="xy", thick=0.02 * L)


def x_edestus(S, L, c, info):
    H = info["H"]
    # the scissor jaws: a whorl of teeth sticking out above and below the mouth, as blades
    for k in range(5):
        S.spike((0.42 * L - k * 0.035 * L, 0, -0.3 * H), (0.47 * L - k * 0.035 * L, 0, -0.62 * H), 0.012 * L, "#e8e8f0")
        S.spike((0.42 * L - k * 0.035 * L, 0, -0.42 * H), (0.47 * L - k * 0.035 * L, 0, -0.1 * H), 0.012 * L, "#e8e8f0")
    for sg in (1, -1):  # pistons on the jaw
        S.beam((0.3 * L, sg * 0.1 * L, -0.15 * H), (0.42 * L, sg * 0.1 * L, -0.42 * H), 0.025 * L, 0.025 * L, "#b8642f")
        S.box((0.0, sg * 0.1 * L, 0.0), (0.2 * L, 0.01 * L, 0.6 * H), "#b8642f")
        for k in range(3):
            S.box((-0.06 * L + k * 0.06 * L, sg * 0.106 * L, 0.2 * H), (0.012 * L, 0.01 * L, 0.012 * L), "#d9a441")


def x_furnace(S, L, c, info):
    H, W = info["H"], info["W"]
    S.box((0.5 * L, 0, -0.08 * H), (0.03 * L, 0.5 * W, 0.4 * H), "#ff8a2a", glow=3.0)  # the furnace mouth
    for sg in (1, -1):
        S.box((0.5 * L, sg * 0.27 * W, -0.08 * H), (0.04 * L, 0.06 * W, 0.46 * H), "#d9a441")
    for k, x in enumerate((0.1, -0.05)):  # smokestacks
        S.box((x * L, 0, 0.75 * H), (0.06 * L, 0.06 * L, 0.5 * H), "#3a3f4a")
        S.box((x * L, 0, 1.02 * H), (0.075 * L, 0.075 * L, 0.04 * H), "#d9a441")
    for k in range(4):  # portholes
        for sg in (1, -1):
            S.box((0.25 * L - k * 0.1 * L, sg * 0.505 * W, 0.08 * H), (0.04 * L, 0.01 * L, 0.04 * L), "#ffd070", glow=2.5)


OPT_2B = {
    "id": "2B", "name": "Clockwork Deep", "seed": 22,
    "theme": "A drowned machine as big as a land: brass gears turning, copper pipes, a clock tower, steam and lamplight.",
    "palette": {"floor": "#6a6f78", "floor2": "#5c616b", "terrace": "#8a6a48", "top": "#d9a441", "wall": "#3a3f4a"},
    "swatches": ["#6a6f78", "#3a3f4a", "#d9a441", "#b8642f", "#2e8c8c", "#ffb13b"],
    "look": {"bloom": True, "fog": "#b8925a", "fog_start": 50, "fog_end": 660, "fog_most": 0.88, "ambient": "#a89070", "sun": "#ffd9a0",
             "sun_power": 3.0, "specks": "#ffd070", "card": "#eee4d6"},
    "water": {"water": (196, 150, 84), "see": 1800, "thick": 0.6, "tint": (255, 240, 214), "glow": (255, 177, 59),
              "light": "lamplight amber; brass glints, steam in the shafts"},
    "near": "the Vents' ember, but yellow and lighter: lamplight, not fire",
    "landmarks": ["gears half sunk in the floor", "copper pipes and steam valves", "a clock tower with a gear face",
                  "one giant gear standing over the lane"],
    "fish": [
        {"name": "Wind-up Minnow", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a tin fish with rivets and a wind-up key on its back",
         "c": {"main": "#9aa4b0", "belly": "#c8d0d8", "fin": "#d9a441"}, "extra": x_windup},
        {"name": "Brass Horseshoe Crab", "rarity": "Epic", "archetype": "crawler", "size": 12, "plan": "crawler",
         "idea": "the real living fossil rebuilt in brass plates, a gear on its brow, a long tail spike",
         "c": {"main": "#d9a441", "dark": "#b8642f", "top": "#e8c070", "eye": "#ffb13b", "eye_glow": 2.0},
         "kw": {"segs": 4, "dome": True, "tail_spike": 0.4, "antennae": False, "width": 0.62}, "extra": x_horseshoe},
        {"name": "Shear-jaw Edestus", "rarity": "Legendary", "archetype": "shark", "size": 24, "plan": "shark",
         "idea": "Edestus, the real 'scissor-tooth' shark; here its jaws are shears worked by pistons",
         "c": {"main": "#4a5560", "belly": "#a8b0b8", "fin": "#3a4450", "halo": "#ffd070"},
         "kw": {"eye_style": "halo", "teeth": False}, "extra": x_edestus},
        {"name": "Furnace Leedsichthys", "rarity": "Mythic", "archetype": "giant", "size": 46, "plan": "fish",
         "idea": "the biggest real fish ever, as a steam engine: a furnace for a mouth, smokestacks, portholes",
         "c": {"main": "#b8642f", "belly": "#d9a441", "fin": "#8a4a22", "eye": "#ffd070"},
         "kw": {"depth": 0.3, "width": 0.2, "eye_style": "glow"}, "extra": x_furnace},
    ],
    "props": props_2b,
}


# ---- 2C Toxic Trench
def barrel(S, x, y, z, col="#7a3fa0", tilt=0):
    S.box((x, y, z + 3), (4.5, 4.5, 6), col, rot=(tilt, 0, 0))
    for dz in (1.2, 4.8):
        S.box((x, y, z + dz), (4.8, 4.8, 0.5), "#2a2a30", rot=(tilt, 0, 0))
    S.box((x, y, z + 3), (4.7, 4.7, 1.0), "#ffd93b", rot=(tilt, 0, 0))


def props_2c(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=24):
        r = rng.random()
        if r < 0.45:
            for k in range(rng.randint(1, 3)):
                barrel(S, x + k * 5, y + rng.uniform(-3, 3), z + (6 if k == 2 else 0), tilt=rng.choice((0, 0, 70)))
            S.box((x + 2, y, z + 0.3), (14, 12, 0.6), "#7cff3a", glow=2.0)
        elif r < 0.75:
            S.box((x, y, z + 0.3), (rng.uniform(14, 24), rng.uniform(10, 18), 0.8), "#7cff3a", glow=2.2)
        else:
            pipe(S, [(x, y, z + 2), (x, y, z + 10), (x - side * 0, y - side * 14, z + 10)], 3, "#8a4b2a", joint="#5a3020")
            S.box((x, y - side * 16, z + 8), (2, 2, 6), "#7cff3a", glow=2.5)
    # the landmark: a cracked containment dome leaking green, hazard stripes round its base
    x, y = 185, 40
    z = lane.floor(x)
    sphere(S, (x, y, z + 4), 26, "#9aa090", n=7)
    S.box((x - 16, y + 8, z + 16), (6, 18, 16), "#7cff3a", glow=2.5)
    for k in range(12):
        a = 2 * math.pi * k / 12
        S.box((x + math.cos(a) * 28, y + math.sin(a) * 28, z + 2), (8, 8, 4), "#ffd93b" if k % 2 else "#1e2a1e",
              rot=(0, 0, math.degrees(a)))
    # a slime river along the lane's middle
    for k in range(30):
        xx = 40 + k * 12
        S.box((xx, 12 * math.sin(xx / 40.0), lane.floor(xx) + 0.3), (13, 16, 0.6), "#7cff3a", glow=1.6)



def x_twohead(S, L, c, info):
    H, W = info["H"], info["W"]
    # a second head, turned off to the side
    with S.at((0.18 * L, -0.22 * L, 0.02 * L), (0, 0, -28)):
        S.beam((0.05 * L, 0, 0), (0.24 * L, 0, -0.06 * H), 0.6 * H, 0.66 * W, c["main"])
        S.box((0.0, 0, 0), (0.16 * L, 0.9 * W, 0.9 * H), c["main"])
        K.eye(S, 0.12 * L, 0.36 * W, 0.12 * H, 0.14 * H, "plain")
        S.box((0.18 * L, 0, -0.38 * H), (0.12 * L, 0.5 * W, 0.08 * H), "#3a1a24")
    for k in range(3):
        S.box((0.0 - k * 0.1 * L, 0, 0.0), (0.04 * L, 1.04 * W, 0.2 * H), "#7cff3a", glow=1.5)


def x_opabinia(S, L, c, info):
    T = 0.12 * L
    # five eyes on stalks and a trunk ending in a claw
    for k, (dy, h) in enumerate([(0, 0.2), (0.07, 0.15), (-0.07, 0.15), (0.13, 0.1), (-0.13, 0.1)]):
        p0 = (0.4 * L, dy * L, T * 0.5)
        p1 = (0.42 * L, dy * L * 1.2, T * 0.5 + h * L)
        S.beam(p0, p1, 0.02 * L, 0.02 * L, "#c84a2a")
        S.box(p1, (0.05 * L, 0.05 * L, 0.05 * L), "#141018")
        S.box((p1[0] + 0.01 * L, p1[1], p1[2] + 0.005 * L), (0.03 * L, 0.055 * L, 0.03 * L), "#7cff3a", glow=2.0)
    S.beam((0.47 * L, 0, -0.02 * L), (0.75 * L, 0, -0.1 * L), 0.04 * L, 0.04 * L, "#c84a2a")
    for sg in (1, -1):
        S.beam((0.75 * L, 0, -0.1 * L), (0.82 * L, sg * 0.03 * L, -0.12 * L), 0.02 * L, 0.02 * L, "#ffd93b")
    for sg in (1, -1):  # the tail fan of three blades
        S.beam((-0.42 * L, 0, 0), (-0.58 * L, sg * 0.14 * L, 0.02 * L), 0.06 * L, 0.02 * L, "#ffd93b", flat="z")
    S.beam((-0.42 * L, 0, 0), (-0.6 * L, 0, 0.02 * L), 0.06 * L, 0.02 * L, "#ffd93b", flat="z")


def x_blob(S, L, c, info):
    B = info["H"]
    with S.at((-0.12 * L, 0.32 * L, 0.18 * L), (35, 0, 0), L / 30):
        barrel(S, 0, 0, -3)
    with S.at((0.05 * L, -0.33 * L, 0.05 * L), (-50, 0, 0), L / 30):
        barrel(S, 0, 0, -3, col="#3b7bff")
    for k in range(6):  # ooze dripping off it
        S.box((-0.2 * L + k * 0.08 * L, (k % 2 - 0.5) * 0.4 * B, -0.5 * B - (k % 3) * 0.04 * L),
              (0.04 * L, 0.04 * L, 0.08 * L + (k % 3) * 0.04 * L), "#7cff3a", glow=2.0)


OPT_2C = {
    "id": "2C", "name": "Toxic Trench", "seed": 23,
    "theme": "Where the world's barrels ended up: acid-green water, glowing slime rivers, a cracked dome, mutants.",
    "palette": {"floor": "#4a5e40", "floor2": "#43563a", "terrace": "#5a5a40", "top": "#8aa04a", "wall": "#2a3324"},
    "swatches": ["#3a4a34", "#2a3324", "#7cff3a", "#ffd93b", "#7a3fa0", "#8a4b2a"],
    "look": {"bloom": True, "fog": "#8ab44a", "fog_start": 50, "fog_end": 640, "fog_most": 0.88, "ambient": "#90a870", "sun": "#eaffc0",
             "sun_power": 2.8, "specks": "#b0ff70", "card": "#e6eedc"},
    "water": {"water": (150, 205, 60), "see": 1500, "thick": 0.65, "tint": (240, 255, 220), "glow": (124, 255, 58),
              "light": "acid green; slime pools light the floor from below"},
    "near": "no land is yellow-green; Kelp's mint is the nearest",
    "landmarks": ["leaking barrels (purple, yellow bands)", "glowing slime pools and a slime river",
                  "rusted pipes dripping", "a cracked containment dome with hazard stripes"],
    "overlap": "shares a look family with the 'radioactive-toxic' picture in Pictures/Ride a Fish",
    "fish": [
        {"name": "Glow Goby", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a little goby that glows green from eating slime",
         "c": {"main": "#7cff3a", "belly": "#d0ff90", "fin": "#4ac020"}, "kw": {"depth": 0.34, "stripes": (-0.1, 0.1)}},
        {"name": "Two-Head Shark", "rarity": "Epic", "archetype": "shark", "size": 14, "plan": "shark",
         "idea": "a mutant shark with two heads that never agree where to go",
         "c": {"main": "#6a7a8a", "belly": "#d0d8c8", "fin": "#5a6a78"}, "extra": x_twohead},
        {"name": "Five-Eye Opabinia", "rarity": "Legendary", "archetype": "crawler", "size": 20, "plan": "crawler",
         "idea": "Opabinia, a real Cambrian animal with five eyes on stalks and a claw on a trunk",
         "c": {"main": "#c84a2a", "dark": "#8a2a1a", "top": "#ff7a4a", "eye": "#141018"},
         "kw": {"legs": False, "antennae": False, "width": 0.3, "segs": 7}, "extra": x_opabinia},
        {"name": "Mega Blob", "rarity": "Mythic", "archetype": "bulbous", "size": 30, "plan": "bulbous",
         "idea": "a blobfish grown huge on slime, barrels stuck in its jelly, dripping glowing ooze",
         "c": {"main": "#f0a0b0", "belly": "#f8c8d0", "nose": "#e88a9c", "fin": "#e090a0", "eye": "#7cff3a"},
         "kw": {"droop": True, "eye_style": "glow"}, "extra": x_blob},
    ],
    "props": props_2c,
}


# ================================================================ AREA 3: the land is alive
# ---- 3A Gummy Deep
CANDY = ["#ff6fa8", "#6fffc8", "#ffe66f", "#a07bff", "#ff9a5a"]


def lollipop(S, x, y, z, h, col, stick="#fff4e0"):
    S.box((x, y, z + h / 2), (1.5, 1.5, h), stick)
    S.box((x, y, z + h + 5), (2, 12, 12), col)
    S.box((x, y, z + h + 5), (2.2, 8, 8), "#ffffff")
    S.box((x, y, z + h + 5), (2.4, 4, 4), col)


def props_3a(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=24):
        r = rng.random()
        col = rng.choice(CANDY)
        if r < 0.4:
            lollipop(S, x, y, z, rng.uniform(10, 22), col)
        elif r < 0.75:
            s = rng.uniform(6, 14)
            S.box((x, y, z + s / 2), (s, s, s), col, alpha=0.6, glow=0.3)
            S.box((x, y, z + s / 2), (s * 0.4, s * 0.4, s * 0.4), "#ffffff", glow=0.2)
        else:
            for k in range(4):  # a stack of jelly blocks, wobbling
                S.box((x + (k % 2) * 1.5, y, z + 3 + k * 5.5), (9 - k, 9 - k, 5.5), CANDY[(k + 1) % 5], alpha=0.7)
    # the landmark: a candy-striped arch and a wobbling jelly tower
    x = 200
    arch(S, x, 0, lane.floor(x), 180, 80, 12, "#ffffff", n=12, col2="#ff6fa8")
    tx, ty = 300, 55
    tz = lane.floor(tx)
    for k in range(7):
        S.box((tx + (k % 2) * 3, ty, tz + 6 + k * 12), (30 - k * 2.5, 30 - k * 2.5, 12), CANDY[k % 5], alpha=0.7, glow=0.3)
    S.box((tx, ty, tz + 92), (6, 6, 6), "#ff3b4a")  # a cherry on top
    for k in range(80):  # sprinkles on the floor
        xx = rng.uniform(20, 420)
        S.box((xx, rng.uniform(-60, 60), lane.floor(xx) + 0.3), (1.8, 0.5, 0.5), rng.choice(CANDY),
              rot=(0, 0, rng.uniform(0, 180)))


def x_sundae(S, L, c, info):
    H = info["H"]
    top = info["top"]
    S.box((0.0, 0, top + 0.02 * L), (0.4 * L, 0.32 * L, 0.06 * L), "#ff9ac4")  # frosting
    for k in range(3):
        sphere(S, (-0.08 * L + k * 0.09 * L, 0, top + 0.1 * L), 0.06 * L, CANDY[k], n=4)
    sphere(S, (0.02 * L, 0, top + 0.19 * L), 0.035 * L, "#ff3b4a", n=4)
    import random as _r
    rr = _r.Random(4)
    for _ in range(22):
        S.box((rr.uniform(-0.18, 0.18) * L, rr.uniform(-0.15, 0.15) * L, top + 0.052 * L), (0.025 * L, 0.008 * L, 0.008 * L),
              rr.choice(CANDY), rot=(0, 0, rr.uniform(0, 180)))



OPT_3A = {
    "id": "3A", "name": "Gummy Deep", "seed": 31,
    "theme": "A sea of sweets: lemon water, mint cliffs, see-through gummy blocks, lollipop coral, sprinkles on the floor.",
    "palette": {"floor": "#fff2c4", "floor2": "#ffe9a8", "terrace": "#a8f0d0", "top": "#ff9ac4", "wall": "#5fd0a8"},
    "swatches": ["#fff2c4", "#5fd0a8", "#ff8ab8", "#6fffc8", "#a07bff", "#ff3b4a"],
    "look": {"fog": "#fde49a", "fog_start": 60, "fog_end": 720, "fog_most": 0.82, "ambient": "#e8d0b0", "sun": "#fff4e0",
             "sun_power": 3.4, "specks": "#ffffff", "card": "#d8b860"},
    "water": {"water": (253, 228, 154), "see": 1800, "thick": 0.5, "tint": (255, 250, 236), "glow": (111, 255, 200),
              "light": "bright lemon, soft shadows; pink and mint gummies glow a little where light passes through"},
    "near": "no land is lemon; the Golden Core (5B) is the nearest option, but white-gold and dark-floored",
    "landmarks": ["lollipop coral", "see-through gummy blocks", "a wobbling jelly tower with a cherry",
                  "a candy-striped arch over the lane", "sprinkles scattered on the floor"],
    "fish": [
        {"name": "Gumdrop Fish", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a round see-through gummy fish in five flavours",
         "c": {"main": "#ff6fa8", "belly": "#ffb0d0", "fin": "#ff4a90"}, "kw": {"depth": 0.55, "tail": "fan"}},
        {"name": "Wobble Jelly", "rarity": "Rare", "archetype": "jelly", "size": 12, "plan": "jelly",
         "idea": "a mint jelly that wobbles like dessert, gummy worms for arms",
         "c": {"main": "#6fffc8", "inner": "#ffffff", "arm": "#ffe66f", "tent": "#ff6fa8", "glow": 0.6}},
        {"name": "Taffy Tanystropheus", "rarity": "Legendary", "archetype": "long-neck reptile", "size": 26, "plan": "longneck",
         "idea": "Tanystropheus, the real reptile whose neck was longer than its body, striped like stretched taffy",
         "c": {"main": "#ff8ab8", "band": "#ffffff", "belly": "#fff0f6", "head": "#ff6fa8", "flipper": "#ff6fa8",
               "halo": "#6fffc8"}, "kw": {"neck": 0.55}},
        {"name": "Sundae Beluga", "rarity": "Mythic", "archetype": "whale", "size": 38, "plan": "whale",
         "idea": "a beluga with pink frosting, three scoops and a cherry on its back, sprinkles everywhere",
         "c": {"main": "#fff4e8", "belly": "#ffffff", "fin": "#f0e0d0", "eye": "#ff6fa8"},
         "kw": {"head": "melon", "eye_style": "glow", "grooves": False}, "extra": x_sundae},
    ],
    "props": props_3a,
}


# ---- 3B Inside the Beast
def props_3b(S, lane, pal, rng):
    # giant ribs arching over the lane
    for x in range(40, 440, 52):
        arch(S, x, 0, lane.floor(x), 230, 120, 11, "#f2e8d0", n=10)
    for (x, y, z, side) in sides(lane, rng, every=26):
        r = rng.random()
        if r < 0.45:
            S.box((x, y, z + 0.3), (rng.uniform(12, 22), rng.uniform(10, 16), 0.7), "#b6ff3a", glow=1.6)
            for k in range(3):
                S.box((x + rng.uniform(-5, 5), y + rng.uniform(-5, 5), z + 2 + k * 3), (1, 1, 1), "#e0ff9a", glow=2.0)
        elif r < 0.8:
            h = rng.uniform(8, 18)
            S.box((x, y, z + h / 2), (4, 4, h), "#e86f7a")
            S.box((x, y, z + h + 1.5), (5, 5, 3), "#ff9aa8")
        else:
            S.box((x, y, z + 2), (9, 7, 4), "#8a1f3a")
    # the landmark: a ring of giant teeth (the way in) and a swallowed anchor
    x = 150
    z = lane.floor(x)
    for k in range(9):
        a = math.pi * (k + 0.5) / 9
        u, v = -math.cos(a) * 110, math.sin(a) * 100
        S.spike((x, u, z + v + 8), (x, u * 0.8, z + v * 0.72), 9, "#fffaf0")
    for k in range(7):
        u = -90 + k * 30
        S.spike((x, u, z - 2), (x, u * 0.95, z + 22), 7, "#fffaf0")
    ax, ay = 300, 50
    az = lane.floor(ax)
    S.box((ax, ay, az + 20), (4, 4, 40), "#5a5a66", rot=(0, 20, 0))
    S.box((ax - 7, ay, az + 2), (24, 4, 4), "#5a5a66", rot=(0, 20, 0))
    S.add_point((200, 0, lane.floor(200) + 30), "#ff8aa0", power=30000, radius=200)


def x_lamprey(S, L, c, info):
    hp = info["pts"][0]
    r = 0.09 * L * 1.0
    S.ring((hp.x + r * 1.25, 0, hp.z), r * 0.35, (r * 0.2, r * 0.2, r * 0.2), 8, "#ffe0e0", plane="yz")
    S.box((hp.x + r * 1.28, 0, hp.z), (r * 0.1, r * 0.4, r * 0.4), "#5a1020")
    for k in range(5):
        for sg in (1, -1):
            S.box((hp.x - r * 0.8 - k * r * 0.2, sg * r * 0.42, hp.z + r * 0.1), (r * 0.08, r * 0.05, r * 0.08), "#5a1020")


def x_hallucigenia(S, L, c, info):
    pts = info["pts"]
    for i in range(1, 9):
        m = (pts[i] + pts[i + 1]) / 2
        r = 0.07 * L * (1 - 0.62 * i / 10)
        for sg in (1, -1):
            S.spike((m.x, m.y + sg * r * 0.25, m.z + r * 0.4), (m.x - 0.02 * L, m.y + sg * r * 0.8, m.z + r + 0.12 * L),
                    r * 0.15, "#f2e8d0")
            S.beam((m.x, m.y + sg * r * 0.3, m.z - r * 0.3), (m.x + 0.01 * L, m.y + sg * r * 0.6, m.z - r - 0.08 * L), r * 0.2,
                   r * 0.2, "#e86f7a")


def x_chimaera(S, L, c, info):
    H = info["H"]
    S.spike((0.12 * L, 0, 0.5 * H), (0.1 * L, 0, 1.1 * H), 0.02 * L, "#f2e8d0")


def x_swallower(S, L, c, info):
    # the stretched stomach, see-through, a whole shark inside
    S.box((-0.02 * L, 0, -0.1 * L), (0.36 * L, 0.24 * L, 0.22 * L), "#e8a0b0", alpha=0.45)
    with S.at((-0.02 * L, 0, -0.1 * L), (0, 0, 180), 1.0):
        K.shark(S, 0.3 * L, {"main": "#6a7a8a", "belly": "#d0d8c8", "fin": "#5a6a78"}, teeth=False, gills=False)


OPT_3B = {
    "id": "3B", "name": "Inside the Beast", "seed": 32,
    "theme": "The lane runs through something that swallowed the sea: ribs overhead, a ring of teeth, acid pools.",
    "palette": {"floor": "#e86f7a", "floor2": "#d85f6c", "terrace": "#c04a5c", "top": "#ff9aa8", "wall": "#8a1f3a"},
    "swatches": ["#e86f7a", "#8a1f3a", "#f2e8d0", "#b6ff3a", "#ff9aa8"],
    "look": {"bloom": True, "fog": "#b04060", "fog_start": 50, "fog_end": 560, "fog_most": 0.9, "ambient": "#c07888", "sun": "#ffd0d8",
             "sun_power": 2.4, "specks": "#ffd0e0", "card": "#f4e0e4"},
    "water": {"water": (176, 64, 96), "see": 1300, "thick": 0.8, "tint": (255, 226, 232), "glow": (182, 255, 58),
              "light": "warm crimson from all round, no sun; the acid pools glow green"},
    "near": "the Vents' red, but pinker and softer: flesh, not fire",
    "landmarks": ["giant ribs arching over the lane", "a ring of teeth: the way in", "green acid pools",
                  "a swallowed ship's anchor", "fleshy bumps and stalks"],
    "fish": [
        {"name": "Gut Lamprey", "rarity": "Common", "archetype": "worm", "size": 6, "plan": "serpent",
         "idea": "a pink lamprey with a round sucker mouth full of little teeth",
         "c": {"main": "#e86f7a", "belly": "#ffc0c8", "head": "#d85f6c"},
         "kw": {"n": 7, "eye_style": "bead", "ridge": False, "jaw": False, "head": 1.0}, "extra": x_lamprey},
        {"name": "Hallucigenia", "rarity": "Rare", "archetype": "worm", "size": 12, "plan": "serpent",
         "idea": "a real Cambrian worm so strange it was first drawn upside down: spines on top, legs below",
         "c": {"main": "#ff9aa8", "belly": "#ffd0d8", "head": "#e86f7a"},
         "kw": {"thick": 0.07, "wave": 0.02, "ridge": False, "jaw": False, "eye_style": "bead", "head": 1.4},
         "extra": x_hallucigenia},
        {"name": "Gullet Chimaera", "rarity": "Legendary", "archetype": "plain fish (ghost shark)", "size": 20, "plan": "fish",
         "idea": "a ghost shark (a real chimaera): huge eyes, a whip tail, a venom spine; it lives in here",
         "c": {"main": "#d8c8d0", "belly": "#f2e8ec", "fin": "#b8a0b0", "halo": "#b6ff3a"},
         "kw": {"tail": "whip", "eye_style": "halo", "depth": 0.3, "dorsal": None}, "extra": x_chimaera},
        {"name": "Great Swallower", "rarity": "Mythic", "archetype": "invented (real base)", "size": 36, "plan": "fish",
         "idea": "the real black swallower eats fish bigger than itself; this one has a whole shark in its glass belly",
         "c": {"main": "#2a1a2a", "belly": "#4a2a3a", "fin": "#1a101a", "eye": "#ff6a8a"},
         "kw": {"eye_style": "glow", "depth": 0.3, "width": 0.2, "belly": False}, "extra": x_swallower},
    ],
    "props": props_3b,
}


# ================================================================ AREA 4: reality breaks
# ---- 4A Glitch Sea
def props_4a(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=22):
        r = rng.random()
        if r < 0.4:
            s = rng.uniform(5, 12)
            S.box((x, y, z + s / 2 + rng.uniform(0, 18)), (s, s, s), rng.choice(["#ff2bd6", "#3bff6e", "#3be8ff", "#16121c"]),
                  rot=(rng.uniform(0, 40), rng.uniform(0, 40), 0), glow=1.0)
        elif r < 0.7:
            with S.drawing("checker", cell=2.5):
                s = rng.uniform(8, 14)
                S.box((x, y, z + s / 2), (s, s, s), "#000000")
        else:
            with S.drawing("wire", t=0.4, colour="#3bff6e"):
                s = rng.uniform(10, 18)
                S.box((x, y, z + s / 2), (s, s, s), "#000000")
    # the landmark: a loading bar bridge and a giant frozen arrow cursor stuck in the floor
    bx = 200
    bz = lane.floor(bx) + 46
    S.box((bx, 0, bz), (10, 200, 6), "#2a2a3a")
    S.box((bx, -40, bz), (10.4, 120, 6.4), "#3bff6e", glow=2.0)
    cx, cy = 200, 36
    cz = lane.floor(cx)
    with S.at((cx, cy, cz + 20), (0, -25, 30)):
        S.prism([(0, 40), (0, -5), (10, 6), (22, 0)], -3, 3, "#ffffff")
        S.box((12, 0, 0), (4, 6.4, 14), "#ffffff", rot=(0, 30, 0))
    # a wireframe arch over the lane
    with S.drawing("wire", t=0.6, colour="#3be8ff"):
        arch(S, 120, 0, lane.floor(120), 170, 70, 8, "#000000", n=7)
    # a floor that drops out in squares
    for k in range(40):
        xx = rng.uniform(40, 400)
        S.box((round(xx / 10) * 10 + 5, round(rng.uniform(-50, 50) / 10) * 10 + 5, lane.floor(xx) + 0.2), (10, 10, 0.5),
              rng.choice(["#ff2bd6", "#16121c", "#3bff6e"]), glow=0.8)


def x_buffer(S, L, c, info):
    S.ring((0.0, 0, 0.25 * L), 0.16 * L, (0.06 * L, 0.06 * L, 0.03 * L), 10, "#5a5a6a", plane="xy", lit=(0, 1, 2),
           lit_col="#3be8ff")



OPT_4A = {
    "id": "4A", "name": "Glitch Sea", "seed": 41,
    "theme": "The sea stops loading: missing-texture checker rocks, wireframe arches, cubes hanging in the water, lag.",
    "palette": {"floor": "#4a3e5e", "floor2": "#544868", "terrace": "#3e3450", "top": "#3bff6e", "wall": "#2e2440"},
    "swatches": ["#4a3e5e", "#2e2440", "#ff2bd6", "#3bff6e", "#3be8ff"],
    "look": {"bloom": True, "fog": "#784696", "fog_start": 40, "fog_end": 600, "fog_most": 0.9, "ambient": "#806090", "sun": "#e8e0ff",
             "sun_power": 2.6, "specks": "#3bff6e", "card": "#2a2238"},
    "water": {"water": (120, 70, 150), "see": 1300, "thick": 0.8, "tint": (240, 226, 255), "glow": (59, 255, 110),
              "light": "violet-magenta; flat, harsh light like a screen; neon edges"},
    "near": "the Underworld's indigo at the same value, but redder: the neon is what tells it apart",
    "landmarks": ["magenta-and-black checker boulders (missing texture)", "green wireframe cubes", "a loading-bar bridge",
                  "a giant arrow cursor stuck in the floor", "floor squares that flicker"],
    "phone": "leans hardest on glow: on a weak phone the wireframes are thin green bars on near-black",
    "overlap": "the Cosmic 'Error' eel (cosmic.md #13) is in the same family; this land would be its home",
    "fish": [
        {"name": "Pixel Fish", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a fish of big pixels, some of them out of place",
         "c": {"main": "#ff8a3b", "belly": "#ffd03b", "fin": "#ff5a3b"}, "mode": ("glitch", {"cell": 0.7, "lose": 0.06})},
        {"name": "Wireframe Shark", "rarity": "Rare", "archetype": "shark", "size": 14, "plan": "shark",
         "idea": "a shark that never loaded: only its edges, in green light",
         "c": {"main": "#000000"}, "mode": ("wire", {"t": 0.22, "colour": "#3bff6e"})},
        {"name": "Buffering Ray", "rarity": "Legendary", "archetype": "flat", "size": 22, "plan": "ray",
         "idea": "a ray with a loading ring spinning over it; it stutters as it swims",
         "c": {"main": "#3a3a5a", "belly": "#8a8ab0", "tail": "#3be8ff", "spot_glow": 1.5}, "kw": {"spots": "#3be8ff"},
         "extra": x_buffer},
        {"name": "Missing Whale", "rarity": "Secret", "archetype": "whale", "size": 42, "plan": "whale",
         "idea": "a whale whose texture never arrived: all magenta and black checker",
         "c": {"main": "#000000"}, "mode": ("checker", {"cell": 3.0}), "kw": {"grooves": False}},
    ],
    "props": props_4a,
}


# ---- 4B Upside-Down Sea
def island(S, x, y, z, w, rng):
    """a floating island hanging upside down: grass underneath, earth on top, a palm hanging down"""
    S.box((x, y, z), (w, w * 0.8, 3), "#5ad05a")
    S.box((x, y, z + 4), (w * 0.85, w * 0.7, 5), "#b07a4a")
    S.box((x, y, z + 9), (w * 0.55, w * 0.45, 5), "#9a6a3a")
    S.spike((x, y, z + 11.5), (x, y, z + 11.5 + w * 0.5), w * 0.2, "#8a5a30")
    S.beam((x, y, z - 1), (x + 2, y, z - 14), 1.6, 1.6, "#a0703a")
    for k in range(5):
        a = 2 * math.pi * k / 5
        S.beam((x + 2, y, z - 14), (x + 2 + math.cos(a) * 7, y + math.sin(a) * 7, z - 12), 2.5, 0.6, "#3ab04a", flat="z")


def props_4b(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=30):
        r = rng.random()
        if r < 0.5:
            sphere(S, (x, y, z + 3), rng.uniform(4, 8), "#ffffff", n=4)  # clouds on the floor
            sphere(S, (x + 6, y + 2, z + 2), rng.uniform(3, 6), "#f4f8ff", n=4)
        elif r < 0.8:
            island(S, x, y, z + rng.uniform(40, 70), rng.uniform(12, 22), rng)
        else:
            S.box((x, y, z + 20), (3, 3, 40), "#9fe8ff", alpha=0.6, glow=0.4)  # a waterfall going up
            S.box((x, y, z + 0.4), (10, 10, 0.8), "#9fe8ff", glow=0.6)
    # the landmark: the sun, below the floor, seen through a hole; a big island hanging over the lane
    sx, sy = 140, 30
    sz = lane.floor(sx)
    S.box((sx, sy, sz + 0.2), (52, 52, 1.0), "#3a5a8a")  # the hole's dark rim
    S.box((sx, sy, sz + 0.5), (44, 44, 1.2), "#fff0a0", glow=3.5)
    S.box((sx, sy, sz + 0.8), (30, 30, 1.2), "#ffffff", glow=4.0)
    for k in range(8):  # its rays, shining UP out of the floor
        a = 2 * math.pi * k / 8
        S.beam((sx + math.cos(a) * 14, sy + math.sin(a) * 14, sz + 1), (sx + math.cos(a) * 22, sy + math.sin(a) * 22, sz + 26),
               3, 3, "#fff6c0", glow=2.5, alpha=0.6)
    island(S, 170, 20, lane.floor(170) + 70, 46, rng)
    # a rainbow arc
    cols = ["#ff5a5a", "#ffa04a", "#ffe066", "#5ad05a", "#5aa0ff", "#a07bff"]
    for k, col in enumerate(cols):
        arch(S, 360, 0, lane.floor(360) - 10, 240 - k * 8, 110 - k * 4, 4, col, n=12, glow=0.8)


def x_hatchet(S, L, c, info):
    for k in range(4):
        for sg in (1, -1):
            S.box((0.15 * L - k * 0.08 * L, sg * 0.125 * L, -0.33 * info["H"]), (0.03 * L, 0.01 * L, 0.03 * L), "#ffffff")
    for sg in (1, -1):  # cloud puffs for fins
        sphere(S, (0.02 * L, sg * 0.18 * L, -0.05 * info["H"]), 0.07 * L, "#ffffff", n=3)


def x_humpback(S, L, c, info):
    H = info["H"]
    for k in range(6):  # its back is a bank of cloud (it swims upside down)
        sphere(S, (0.2 * L - k * 0.08 * L, (k % 2 - 0.5) * 0.06 * L, -0.55 * H - (k % 3) * 0.02 * L), 0.06 * L, "#ffffff", n=4)
    for k in range(4):  # knobs on its head
        S.box((0.3 * L + k * 0.04 * L, 0, 0.52 * H), (0.025 * L, 0.03 * L, 0.025 * L), c["main"])


OPT_4B = {
    "id": "4B", "name": "Upside-Down Sea", "seed": 42,
    "theme": "Down here the sky is below you: clouds on the floor, islands hanging upside down, waterfalls flowing up.",
    "palette": {"floor": "#b8e2ff", "floor2": "#a8d8ff", "terrace": "#ffffff", "top": "#f4f8ff", "wall": "#7ab0e8"},
    "swatches": ["#b8e2ff", "#ffffff", "#ffc870", "#5ad05a", "#b07a4a"],
    "look": {"fog": "#ffd8b0", "fog_start": 60, "fog_end": 760, "fog_most": 0.8, "ambient": "#e8d0c0", "sun": "#fff0c8",
             "sun_power": 3.0, "sun_rot": (180 - 40, 0, 30), "specks": "#ffffff", "card": "#a8c8e8"},
    "water": {"water": (255, 214, 168), "see": 1800, "thick": 0.45, "tint": (255, 246, 232), "glow": (255, 240, 160),
              "light": "sunset peach; the light comes from BELOW, so shadows fall upward"},
    "near": "no land is peach; told apart at once by the light from below",
    "landmarks": ["clouds on the floor", "islands hanging upside down with palms pointing down",
                  "waterfalls flowing up", "the sun under the floor, seen through a hole", "a rainbow arc"],
    "fish": [
        {"name": "Cloud Hatchetfish", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a silver hatchetfish with cloud puffs for fins",
         "c": {"main": "#d8e8f4", "belly": "#ffffff", "fin": "#ffffff"}, "kw": {"depth": 0.7, "width": 0.18},
         "extra": x_hatchet},
        {"name": "Sky Eagle Ray", "rarity": "Epic", "archetype": "flat", "size": 14, "plan": "ray",
         "idea": "a spotted eagle ray, its wings a sky from day on top to sunset beneath",
         "c": {"main": "#5aa0ff", "belly": "#ffc870", "head": "#4a8ae8", "tail": "#2a5aa0"},
         "kw": {"pointy": True, "spots": "#ffffff", "tail": 0.9}},
        {"name": "Sunset Sailfish", "rarity": "Legendary", "archetype": "plain fish (sail)", "size": 22, "plan": "fish",
         "idea": "a sailfish whose great sail holds a sunset that glows; halo eyes",
         "c": {"main": "#2a4a8a", "belly": "#d8e8f4", "fin": "#2a4a8a", "sail": "#ff8a4a", "sail_glow": 0.8,
               "snout": "#1a3a6a", "halo": "#ffe0a0"},
         "kw": {"dorsal": "sail", "snout": 0.3, "depth": 0.24, "width": 0.16, "eye_style": "halo"}},
        {"name": "Cloud Humpback", "rarity": "Mythic", "archetype": "whale", "size": 46, "plan": "whale",
         "idea": "a humpback swimming belly-up, its long white flippers like wings, a cloud bank on its back",
         "c": {"main": "#3a4a6a", "belly": "#ffffff", "flipper": "#f4f8ff", "fin": "#2a3a5a", "groove": "#d0d8e8",
               "eye": "#ffe066"}, "kw": {"flippers": 0.42, "eye_style": "glow"}, "extra": x_humpback},
    ],
    "props": props_4b,
}


# ================================================================ AREA 5: the bottom of everything
# ---- 5A Starfall Trench
def props_5a(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=28):
        r = rng.random()
        if r < 0.45:
            s = rng.uniform(6, 12)
            S.box((x, y, z + s / 2), (s, s * 0.9, s * 0.8), "#4a3a6a", rot=(0, 0, rng.uniform(0, 90)))
            for k in range(3):
                S.box((x + rng.uniform(-s / 2, s / 2), y + rng.uniform(-s / 2, s / 2), z + s * 0.8), (1.2, 1.2, 1.2), "#ffffff",
                      glow=3.0)
        elif r < 0.75:
            crystal(S, x, y, z, rng.uniform(8, 14), "#8a5aff", glow=1.6, n=3, rng=rng, tip="#ffffff")
        else:
            sphere(S, (x, y, z + rng.uniform(25, 50)), rng.uniform(3, 6), rng.choice(["#ffb03b", "#3be8ff", "#ff5fd2"]),
                   glow=1.2, n=4)
    # the landmark: a fallen star in its crater; a ringed planet resting on the far terrace
    x, y = 210, 30
    z = lane.floor(x)
    for k in range(10):
        a = 2 * math.pi * k / 10
        S.box((x + math.cos(a) * 26, y + math.sin(a) * 26, z + 3), (12, 12, 6), "#3a2a5a", rot=(0, 0, math.degrees(a)))
    for d in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0.7, 0.7, 0.5), (-0.7, -0.7, 0.5)]:
        S.spike((x, y, z + 14), (x + d[0] * 20, y + d[1] * 20, z + 14 + d[2] * 20), 5, "#fff6c0", glow=4.0)
    sphere(S, (x, y, z + 14), 9, "#ffffff", glow=4.0, n=4)
    S.add_point((x, y, z + 20), "#fff0c0", power=40000, radius=160)
    px, py = 240, -40
    pz = lane.floor(px) + 34
    sphere(S, (px, py, pz), 22, "#e86a8a", n=7)
    for k in range(5):
        S.box((px, py, pz - 13 + k * 6), (45 - abs(k - 2) * 6, 45 - abs(k - 2) * 6, 2), "#ffb0c0")
    with S.at((px, py, pz), (0, 18, 0)):
        S.ring((0, 0, 0), 36, (8, 3.5, 1.3), 22, "#ffe0a0", plane="xy")
    # a comet streaking overhead
    S.beam((60, -60, lane.floor(60) + 90), (260, 40, lane.floor(260) + 120), 3, 3, "#bff7ff", glow=3.0)
    sphere(S, (60, -60, lane.floor(60) + 90), 5, "#ffffff", glow=4.0, n=4)


def x_starminnow(S, L, c, info):
    H, W = info["H"], info["W"]
    for (x, z) in [(0.1, 0.2), (-0.1, -0.1), (0.2, -0.15), (-0.2, 0.15)]:
        for sg in (1, -1):
            S.box((x * L, sg * 0.51 * W, z * H), (0.04 * L, 0.01 * L, 0.04 * L), "#ffffff", glow=3.0)


def x_meteorcrab(S, L, c, info):
    T = 0.12 * L
    for k in range(5):
        S.box((0.25 * L - k * 0.12 * L, (k % 2 - 0.5) * 0.12 * L, T * 0.95), (0.04 * L, 0.08 * L, 0.012 * L), "#ff8a2a",
              glow=3.0)
    for sg in (1, -1):  # claws
        S.beam((0.38 * L, sg * 0.24 * L, 0.0), (0.6 * L, sg * 0.34 * L, 0.04 * L), 0.1 * L, 0.08 * L, c["main"])
        S.box((0.64 * L, sg * 0.36 * L, 0.05 * L), (0.12 * L, 0.1 * L, 0.1 * L), c["main"])
        S.box((0.7 * L, sg * 0.3 * L, 0.05 * L), (0.1 * L, 0.03 * L, 0.05 * L), c["main"])


def x_oarfish(S, L, c, info):
    hp = info["pts"][0]
    r0 = 0.09 * L * 0.5
    for k in range(4):  # a burning comet crest
        S.beam((hp.x - k * r0 * 0.6, 0, hp.z + r0 * 0.5), (hp.x - r0 * (1.6 + k * 1.1), 0, hp.z + r0 * (2.6 - k * 0.3)),
               r0 * 0.4, r0 * 0.15, "#ff5a3a" if k % 2 == 0 else "#ffb03b", glow=3.0)


OPT_5A = {
    "id": "5A", "name": "Starfall Trench", "seed": 51,
    "theme": "The bottom of the sea opens onto space: nebula water, star sand, a fallen star in its crater, a planet.",
    "palette": {"floor": "#4a3a72", "floor2": "#43346a", "terrace": "#4a3a6a", "top": "#8a5aff", "wall": "#1e1438"},
    "swatches": ["#3a2a5a", "#1e1438", "#8a5aff", "#ff5fd2", "#fff6c0", "#3be8ff"],
    "look": {"bloom": True, "fog": "#7a3090", "fog_start": 50, "fog_end": 640, "fog_most": 0.88, "ambient": "#8a70b8", "sun": "#d8d0ff",
             "sun_power": 2.4, "specks": "#ffffff", "card": "#e6e0f0"},
    "water": {"water": (122, 48, 144), "see": 1500, "thick": 0.75, "tint": (246, 230, 255), "glow": (255, 246, 192),
              "light": "nebula magenta; the fallen star lights the land white-gold; stars in the water"},
    "near": "the Underworld's indigo, but magenta: told apart by the warm star-light",
    "landmarks": ["a fallen star in a crater (the land's light)", "a ringed planet resting on a terrace",
                  "star-studded rocks", "violet crystals", "a comet overhead"],
    "phone": "leans on glow (stars, the fallen star): on a weak phone it is a magenta land with a pale star shape",
    "overlap": "next to the Cosmic rarity's look (cosmic.md); this would be where Cosmics turn up",
    "fish": [
        {"name": "Star Minnow", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a little night-blue fish freckled with stars",
         "c": {"main": "#2a2a6a", "belly": "#4a4a9a", "fin": "#5a5aba"}, "extra": x_starminnow},
        {"name": "Meteor Crab", "rarity": "Epic", "archetype": "crawler", "size": 12, "plan": "crawler",
         "idea": "a crab whose shell is a meteorite, still glowing in its cracks",
         "c": {"main": "#4a3a3a", "dark": "#2a2020", "top": "#5a4a4a", "eye": "#ff8a2a", "eye_glow": 2.0},
         "kw": {"segs": 3, "width": 0.7, "antennae": False, "ridge": False}, "extra": x_meteorcrab},
        {"name": "Nebula Orthocone", "rarity": "Legendary", "archetype": "cone shell", "size": 24, "plan": "cone",
         "idea": "a real straight-shelled giant squid of the old seas, its shell full of a pink nebula",
         "c": {"main": "#5a2a8a", "band": "#ff5fd2", "body": "#d8b0e0", "halo": "#fff6c0"}, "kw": {"band_glow": 1.6}},
        {"name": "Comet Oarfish", "rarity": "Mythic", "archetype": "serpent (ribbon)", "size": 46, "plan": "serpent",
         "idea": "the real oarfish, the longest bony fish: a ribbon of night sky with a crest that burns like a comet",
         "c": {"main": "#1e1e4a", "belly": "#c0c8e8", "head": "#2a2a5a", "eye": "#fff6c0", "ribbon_glow": 2.5},
         "kw": {"thick": 0.06, "flat": 1.6, "wave": 0.05, "ridge": False, "eye_style": "glow", "fin_ribbon": "#ff5a3a",
                "jaw": False, "n": 12}, "extra": x_oarfish},
    ],
    "props": props_5a,
}


# ---- 5B The Golden Core
def props_5b(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=26):
        r = rng.random()
        if r < 0.45:
            h = rng.uniform(16, 34)
            S.box((x, y, z + h / 2), (6, 6, h), "#ffc23b")
            S.box((x, y, z + h + 1), (8, 8, 2), "#fff0b0", glow=1.0)
        elif r < 0.75:
            s = rng.uniform(4, 9)
            S.box((x, y, z + s + rng.uniform(8, 30)), (s, s, s), "#20160e", rot=(rng.uniform(0, 45), 0, rng.uniform(0, 45)))
        else:
            for k in range(rng.randint(3, 6)):
                S.box((x + k * 2.2, y + (k % 2) * 2, z + 0.8 + (k // 2) * 1.6), (4, 2, 1.6), "#ffd84a", glow=0.4)
    # the landmark: the Core itself, a white-gold sun far ahead, and rivers of gold
    cx = 460
    S.add_point((cx - 60, 0, lane.floor(cx) + 60), "#fff0c0", power=200000, radius=500)
    sphere(S, (cx, 10, lane.floor(cx) + 70), 70, "#fff8d0", glow=5.0, n=8)
    for k in range(8):
        a = 2 * math.pi * k / 8
        S.beam((cx, 10, lane.floor(cx) + 70), (cx - 20, 10 + math.cos(a) * 120, lane.floor(cx) + 70 + math.sin(a) * 120), 10,
               10, "#ffe066", glow=3.0)
    for k in range(34):
        xx = 30 + k * 11
        for sg in (1, -1):
            S.box((xx, sg * (34 + 10 * math.sin(xx / 30.0)), lane.floor(xx) + 0.3), (12, 8, 0.6), "#ffc23b", glow=2.0)


def x_goldflake(S, L, c, info):
    H, W = info["H"], info["W"]
    for (x, z) in [(0.1, 0.15), (-0.08, -0.1), (0.2, -0.15), (-0.15, 0.2), (0.0, 0.0)]:
        for sg in (1, -1):
            S.box((x * L, sg * 0.51 * W, z * H), (0.05 * L, 0.01 * L, 0.05 * L), "#fff0a0", glow=1.2)



OPT_5B = {
    "id": "5B", "name": "The Golden Core", "seed": 52,
    "theme": "At the bottom of the world, the planet's heart: a white-gold sun ahead, gold pillars, rivers of gold.",
    "palette": {"floor": "#3a2a1a", "floor2": "#33241a", "terrace": "#5a3a1a", "top": "#ffc23b", "wall": "#20160e"},
    "swatches": ["#3a2a1a", "#20160e", "#ffc23b", "#fff0b0", "#ff7a1f"],
    "look": {"fog": "#ffcc80", "fog_start": 60, "fog_end": 760, "fog_most": 0.85, "ambient": "#c8a070", "sun": "#fff0c8",
             "sun_power": 2.6, "sun_rot": (60, 0, -90), "specks": "#fff0a0", "card": "#8a6a4a"},
    "water": {"water": (255, 204, 128), "see": 1800, "thick": 0.5, "tint": (255, 246, 226), "glow": (255, 240, 176),
              "light": "white-gold from the Core ahead; every shadow points back up the lane"},
    "near": "the Vents' ember and the Clockwork Deep (2B) are warm too; this is the brightest, almost white",
    "landmarks": ["the Core: a white-gold sun at the end of the land", "gold pillars with glowing caps",
                  "rivers of gold along the floor", "black rocks floating in its pull", "gold bars in the sand"],
    "fish": [
        {"name": "Gold Flake Fish", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a little dark fish covered in flakes of gold leaf",
         "c": {"main": "#4a3a2a", "belly": "#8a6a4a", "fin": "#ffc23b"}, "extra": x_goldflake},
        {"name": "Ingot Cowfish", "rarity": "Epic", "archetype": "bulbous", "size": 10, "plan": "bulbous",
         "idea": "a cowfish that is a gold bar with fins, two little horns",
         "c": {"main": "#ffc23b", "belly": "#ffd86a", "fin": "#e8a020"}, "kw": {"horns": "#e8a020"}},
        {"name": "Solar Thresher", "rarity": "Legendary", "archetype": "shark", "size": 24, "plan": "shark",
         "idea": "a thresher shark whose tail is a whip of sunlight, twice its body long",
         "c": {"main": "#f0e0c0", "belly": "#ffffff", "fin": "#ffc23b", "halo": "#ffffff"},
         "kw": {"tail_long": 2.2, "eye_style": "halo"}},
        {"name": "Sun Mola", "rarity": "Mythic", "archetype": "disc", "size": 36, "plan": "mola",
         "idea": "the real ocean sunfish, as a sun: a great gold disc, its fins burning white",
         "c": {"main": "#ffc23b", "fin": "#fff0b0", "fin_glow": 2.2, "eye": "#ffffff"}, "kw": {"eye_style": "glow"}},
    ],
    "props": props_5b,
}


# ---- 5C The Void
def props_5c(S, lane, pal, rng):
    for (x, y, z, side) in sides(lane, rng, every=30):
        r = rng.random()
        if r < 0.5:
            s = rng.uniform(4, 12)
            S.box((x, y, z + s + rng.uniform(5, 40)), (s, s, s), "#141418", rot=(rng.uniform(0, 30), rng.uniform(0, 30), 0))
        elif r < 0.8:
            for k in range(5):  # stairs to nowhere
                S.box((x + k * 4, y, z + 1 + k * 3), (4, 8, 2), "#f0f0f4")
        else:
            S.box((x, y, z + 6), (2, 2, 12), "#141418")
            S.box((x, y, z + 12.5), (3, 3, 1), "#ff3b4a", glow=3.0)
    # the landmark: a giant closed eye in the floor, a red door standing alone
    x = 130
    z = lane.floor(x)
    S.box((x, 0, z + 0.3), (34, 100, 0.8), "#d8d8e2")  # the closed eye: a lid, a heavy lash line, lashes
    S.box((x, 0, z + 0.8), (4, 84, 1.4), "#141418")
    for k in range(-4, 5):
        S.box((x - 6, k * 9, z + 0.8), (10, 1.6, 1.4), "#141418", rot=(0, 0, 18 * (1 if k > 0 else -1)))
    dx, dy = 210, 34
    dz = lane.floor(dx)
    S.box((dx, dy, dz + 18), (2.5, 18, 36), "#ff3b4a")
    S.box((dx - 0.8, dy, dz + 17), (1.2, 13, 31), "#141418")


def x_paper(S, L, c, info):
    H = info["H"]
    S.box((0.05 * L, 0, 0.0), (0.005 * L, 0.26 * L, H * 1.01), "#c8c8d0")
    S.box((-0.17 * L, 0, 0.0), (0.005 * L, 0.2 * L, H * 0.71), "#c8c8d0")



OPT_5C = {
    "id": "5C", "name": "The Void", "seed": 53,
    "theme": "Past the last light, nothing: a white-out, black cubes floating, stairs to nowhere, one red door.",
    "palette": {"floor": "#f4f4f8", "floor2": "#ececf2", "terrace": "#e0e0e8", "top": "#ffffff", "wall": "#d0d0da"},
    "swatches": ["#f4f4f8", "#d0d0da", "#141418", "#ff3b4a"],
    "look": {"fog": "#f0f0f6", "fog_start": 50, "fog_end": 620, "fog_most": 0.92, "ambient": "#d8d8e4", "sun": "#ffffff",
             "sun_power": 2.4, "specks": "#141418", "card": "#c4c4ce"},
    "water": {"water": (240, 240, 246), "see": 1500, "thick": 0.8, "tint": (255, 255, 255), "glow": (255, 59, 74),
              "light": "a white-out from every side, no colour but black and one red"},
    "near": "nothing: the only white land",
    "landmarks": ["black cubes floating", "stairs to nowhere", "a giant closed eye in the floor",
                  "a red door standing alone", "red lamps on black posts"],
    "fish": [
        {"name": "Paper Fish", "rarity": "Common", "archetype": "plain fish", "size": 5, "plan": "fish",
         "idea": "a folded paper fish, creased down the middle",
         "c": {"main": "#ffffff", "belly": "#f0f0f4", "fin": "#e8e8ee"}, "extra": x_paper},
        {"name": "Origami Ray", "rarity": "Epic", "archetype": "flat", "size": 14, "plan": "ray",
         "idea": "a ray folded from one red sheet, its edges sharp",
         "c": {"main": "#ff3b4a", "belly": "#ffffff", "tail": "#d02a3a"}},
        {"name": "Shadow Xenacanthus", "rarity": "Legendary", "archetype": "serpent (eel-shark)", "size": 24, "plan": "serpent",
         "idea": "Xenacanthus, a real eel-shaped shark with a spine on its head, as a pure black shadow with white eyes",
         "c": {"main": "#141418", "belly": "#202026", "head": "#141418", "ridge": "#141418", "eye": "#ffffff"},
         "kw": {"thick": 0.08, "wave": 0.04, "eye_style": "glow", "fin_ribbon": "#141418", "ridge": False, "n": 9,
                "crest": "#141418"}},
        {"name": "The Dreamer", "rarity": "Secret", "archetype": "giant", "size": 50, "plan": "whale",
         "idea": "something vast and pale asleep in the white, its eye closed; the last thing at the bottom",
         "c": {"main": "#f8f8fc", "belly": "#ffffff", "fin": "#e8e8f0", "groove": "#e0e0e8"},
         "kw": {"eye_style": "closed", "flippers": 0.2}},
    ],
    "props": props_5c,
}


AREAS = [
    {"n": 1, "land": 11, "role": "Through the portal",
     "why": "the first thing past the fire: relief and surprise. Each option breaks hard from the Underworld's dark heat.",
     "options": [OPT_1A, OPT_1B]},
    {"n": 2, "land": 12, "role": "Someone built this",
     "why": "something made by hands (or machines) down here, older than the dive: ruins to ride through.",
     "options": [OPT_2A, OPT_2B, OPT_2C]},
    {"n": 3, "land": 13, "role": "The land is alive",
     "why": "the ground itself is soft and strange: you are riding through something, not over it.",
     "options": [OPT_3A, OPT_3B, OPT_3C]},
    {"n": 4, "land": 14, "role": "Reality breaks",
     "why": "this deep, the rules stop working: the world glitches or turns over.",
     "options": [OPT_4A, OPT_4B]},
    {"n": 5, "land": 15, "role": "The bottom of everything",
     "why": "the end of the game's world: a last land that feels like the end (or the start of space).",
     "options": [OPT_5A, OPT_5B, OPT_5C]},
]
