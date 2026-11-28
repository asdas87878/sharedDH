"""Lays out Ride a Fish's game-page pictures from our own renders (tools/marketing/hero_render.py, shots in
tools/marketing/shots.json) and the painted touches in fx.py. The framing follows Ride a Dino's page (their composition,
camera and colour punch, never their art): docs/reference/ride-a-dino-page-art.md.

usage: python tools/marketing/compose.py <renders folder> <out folder> [names...]   (names: icon, thumb1 .. thumb4)"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fx  # noqa: E402

R, OUT = sys.argv[1], sys.argv[2]
ONLY = set(sys.argv[3:])
os.makedirs(OUT, exist_ok=True)


def load(name):
    return Image.open(os.path.join(R, name + ".png")).convert("RGBA")


def water_plate(name, size, sun=(0.6, -0.1), top="#0aa6ec", sand="#ffd98a", shafts=True, warm=0x7a):
    """a map render made loud: the open water deepened toward the top, the sand warmed, sunlight and shafts from the
    surface (the in-game water is paler than this; thumbnails are advertising, the colours are pushed as theirs are)"""
    w, h = size
    pl = load(name).convert("RGB").resize(size, Image.LANCZOS).convert("RGBA")
    pl = fx.punch(pl, sat=1.8, contrast=1.12).convert("RGBA")
    over = fx.gradient(size, [(0, top), (0.55, "#7fe3ff"), (1, "#ffffff")])
    pl = Image.blend(pl, Image.composite(over, pl, fx.gradient(size, [(0, "#d8d8d8"), (0.5, "#555555"), (0.62, "#000000"), (1, "#000000")]).convert("L")), 0.6)
    tint = Image.new("RGBA", size, (*fx.hexrgb(sand), 0))
    tint.putalpha(fx.gradient(size, [(0, "#000000"), (0.6, "#000000"), (1, "#%02x%02x%02x" % (warm, warm, warm))]).convert("L"))
    pl.alpha_composite(tint)
    pl.alpha_composite(fx.radial(size, (w * sun[0], h * sun[1]), max(w, h) * 0.8, "#ffffff", 0.7))
    if shafts:
        pl.alpha_composite(fx.shafts(size, (w * sun[0], h * (sun[1] - 0.1)), n=8, spread=75, alpha=85, seed=4,
                                     blur=max(w, h) // 70))
    return pl


def icon():
    """theirs: the player on one bright creature filling the lower 70%, a dramatic thing above, flat bright colour.
    ours: the Great White (reads best at tile size) charging toward the lower left, sunlight from the surface above."""
    S = 1024
    cv = water_plate("icon_plate", (S, S), sun=(0.62, -0.1))
    cv.alpha_composite(fx.bubbles((S, S), 18, seed=11, box=(600, 60, 1000, 560), rmin=6, rmax=28, alpha=170))
    hero = fx.place(cv, load("icon"), (S * 0.47, S * 0.575), width=S * 0.86)
    a = hero.getchannel("A")
    cv.alpha_composite(fx.puffs((S, S), [(S * 0.3, S * 0.93, 150, 26), (S * 0.75, S * 0.9, 120, 18)], seed=3, alpha=150))
    cv.alpha_composite(fx.glow(a, 24, "#ffffff", 1.1))
    cv.alpha_composite(fx.outline(a, 6, "#0b2350"))
    cv.alpha_composite(hero)
    cv.alpha_composite(fx.chunks((S, S), [(S * 0.2, S * 0.9, 70), (S * 0.8, S * 0.88, 60)], seed=6, n=6, smin=8, smax=18))
    cv.alpha_composite(fx.bubbles((S, S), 8, seed=12, box=(760, 480, 1010, 900), rmin=8, rmax=30, alpha=200))
    out = finish(cv, 0.2)
    out.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, "icon_512.png"))
    return out


W, H = 1920, 1080


def scene(name, sun, glow=18, line=5, under=(), over=(), **plate):
    """a thumbnail from a map render (<name>.png) and its creatures-only pass (<name>_hero.png, same camera): the
    water made loud behind, the creatures laid back on top with a soft light glow and a dark outline; `under` and
    `over` are extra layers (callables taking the canvas size) drawn below and above the creatures"""
    cv = water_plate(name, (W, H), sun=sun, **plate)
    hero = load(name + "_hero").resize((W, H), Image.LANCZOS)
    a = hero.getchannel("A")
    for f in under:
        cv.alpha_composite(f((W, H)))
    cv.alpha_composite(fx.glow(a, glow, "#ffffff", 0.9))
    cv.alpha_composite(fx.outline(a, line, "#0b2350"))
    cv.alpha_composite(hero)
    for f in over:
        cv.alpha_composite(f((W, H)))
    return cv


def finish(cv, vig):
    """the last colour punch: theirs measure saturation 0.45 to 0.68 and brightness 0.67 to 0.83 (HSV means)"""
    return fx.punch(fx.vignette(cv, vig), sat=1.3, contrast=1.08, bright=0.95)


def save_thumb(out, name):
    out.save(os.path.join(OUT, name + ".png"))


def thumb1():
    """theirs: the rider on their signature animal, low 3/4 side, the herd charging alongside, dust and rocks.
    ours: the rider on The Devourer in the Coral Reef, the Great White, Reef Shark and Clownfish with it."""
    cv = scene("thumb1", sun=(0.72, -0.12),
               under=[lambda s: fx.puffs(s, [(W * 0.42, H * 0.8, 230, 30), (W * 0.83, H * 0.78, 140, 16)], seed=5,
                                         alpha=150, blur=18, colour="#fff6e0")],
               over=[lambda s: fx.chunks(s, [(W * 0.36, H * 0.86, 120), (W * 0.62, H * 0.84, 90)], seed=7, n=5,
                                         smin=12, smax=26),
                     lambda s: fx.bubbles(s, 26, seed=21, box=(1250, 40, 1900, 600), rmin=8, rmax=36, alpha=180),
                     lambda s: fx.bubbles(s, 10, seed=22, box=(20, 60, 560, 500), rmin=8, rmax=28, alpha=160)])
    save_thumb(finish(cv, 0.2), "thumb1")


def thumb2():
    """theirs: the player from behind leaping down at a stampede, high camera.
    ours: the player diving into the Kelp Forest at a herd led by The Devourer: "go deeper"."""
    cv = scene("thumb2", sun=(0.45, -0.15),
               under=[lambda s: fx.speed_lines(s, (W * 0.58, H * 0.55), n=60, alpha=110, inner=0.36, seed=12),
                      lambda s: fx.puffs(s, [(W * 0.58, H * 0.3, 300, 30), (W * 0.42, H * 0.36, 160, 12),
                                             (W * 0.75, H * 0.34, 180, 12)], seed=9, alpha=150, blur=18,
                                         colour="#f4ffe8")],
               over=[lambda s: fx.bubbles(s, 30, seed=31, box=(80, 260, 760, 900), rmin=6, rmax=30, alpha=190),
                     lambda s: fx.bubbles(s, 10, seed=32, box=(1400, 60, 1900, 500), rmin=8, rmax=34, alpha=170)])
    save_thumb(finish(cv, 0.22), "thumb2")


def thumb3():
    """theirs: the rider charging straight at the camera, their signature animal roaring right behind, speed lines.
    ours: the rider on the Great White through the Shipwrecks, The Devourer behind."""
    cv = scene("thumb3", sun=(0.7, -0.12),
               under=[lambda s: fx.speed_lines(s, (W * 0.55, H * 0.6), n=80, alpha=150, inner=0.3, seed=13),
                      lambda s: fx.puffs(s, [(W * 0.55, H * 0.95, 300, 30)], seed=10, alpha=170, blur=16)],
               over=[lambda s: fx.chunks(s, [(W * 0.25, H * 0.92, 140), (W * 0.85, H * 0.9, 130)], seed=11, n=7,
                                         smin=14, smax=34),
                     lambda s: fx.bubbles(s, 22, seed=33, box=(1300, 40, 1900, 560), rmin=8, rmax=36, alpha=180)])
    save_thumb(finish(cv, 0.22), "thumb3")


CASH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "ui", "icons", "cash.png")


def thumb4():
    """theirs: the player cheering in front of their signature animal erupting gold coins: "it makes money".
    ours: the player cheering in the Shallows, The Devourer behind spewing the game's own cash."""
    mouth = (W * MOUTH4[0], H * MOUTH4[1])
    cash = Image.open(CASH).convert("RGBA")
    cv = scene("thumb4", sun=(0.55, -0.15), sand="#f0b04e", warm=0xb0,
               under=[lambda s: fx.radial(s, mouth, W * 0.3, "#fff2a8", 0.55),
                      lambda s: fx.burst(s, cash, mouth, n=16, seed=41, reach=(0.2, 0.5), smin=40, smax=80,
                                         spread=(180, 360))],
               over=[lambda s: fx.burst(s, cash, mouth, n=7, seed=44, reach=(0.04, 0.14), smin=50, smax=90,
                                         spread=(150, 390)),
                     lambda s: fx.burst(s, cash, mouth, n=22, seed=42, reach=(0.12, 0.5), smin=90, smax=200,
                                        spread=(190, 350)),
                     lambda s: fx.sparkles(s, 16, seed=43, box=(mouth[0] - 500, 40, mouth[0] + 500, mouth[1] + 300)),
                     lambda s: fx.bubbles(s, 12, seed=34, box=(40, 60, 600, 600), rmin=8, rmax=30, alpha=170)])
    save_thumb(finish(cv, 0.2), "thumb4")


MOUTH4 = (0.5, 0.3)  # where The Devourer's mouth is in thumb4's render, as fractions of the frame

JOBS = {"icon": icon, "thumb1": thumb1, "thumb2": thumb2, "thumb3": thumb3, "thumb4": thumb4}
for name, job in JOBS.items():
    if not ONLY or name in ONLY:
        job()
        print("made", name)
