"""Draws the store icons of the Robux upgrades (paid-upgrade, 2026-11-29): one 512 px PNG per product in
src/shared/Products.luau's Upgrades, named by its Key, in tools/robux/icons/ (what setup.py uploads), and a sheet of
them all, tools/robux/icons/upgrade-sheet.png. The seahorse of each level is cut from the game's own render of the
twelve (docs/attachments/seahorse-evolution.jpg); the tank is drawn here, as tall as its stage makes it, like the
little tank in the sign's well. The purple of the sign's Robux block (Products.Looks.Grape) behind them, the store
icons' sunburst, font and outline (tools/ui/store_icons.py).

    python3 tools/robux/upgrade_icons.py
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/ui"))
import store_icons as kit  # noqa: E402

OUT = ROOT / "tools/robux/icons"
RENDER = ROOT / "docs/attachments/seahorse-evolution.jpg"
kit.LOOKS["Grape"] = ((190, 120, 255), (110, 54, 220))

# Each level's box in the render (2503 x 1221), above its label; the cut keeps what is not the cream backdrop
BOXES = {
    1: (60, 210, 245, 470),
    2: (250, 140, 450, 470),
    3: (465, 140, 670, 470),
    4: (685, 175, 1005, 470),
    5: (1020, 120, 1295, 470),
    6: (1310, 105, 1620, 470),
    7: (1635, 20, 2030, 470),
    8: (2045, 20, 2440, 470),
    9: (20, 650, 560, 1175),
    10: (570, 720, 1115, 1175),
    11: (1125, 620, 1780, 1175),
    12: (1795, 530, 2490, 1175),
}
BACKDROP = (255, 248, 240)


def seahorse(level: int) -> Image.Image:
    """The level's seahorse on its spring, the backdrop joined to the box's edge made clear."""
    im = Image.open(RENDER).convert("RGB").crop(BOXES[level])
    w, h = im.size
    marked = im.copy()
    key = (255, 0, 255)
    for x, y in [(x, 0) for x in range(0, w, 6)] + [(x, h - 1) for x in range(0, w, 6)] + \
            [(0, y) for y in range(0, h, 6)] + [(w - 1, y) for y in range(0, h, 6)]:
        r, g, b = marked.getpixel((x, y))
        if abs(r - BACKDROP[0]) + abs(g - BACKDROP[1]) + abs(b - BACKDROP[2]) < 40:
            ImageDraw.floodfill(marked, (x, y), key, thresh=28)
    mask = Image.new("L", im.size, 255)
    mp, kp = mask.load(), marked.load()
    for y in range(h):
        for x in range(w):
            if kp[x, y] == key:
                mp[x, y] = 0
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out.crop(mask.getbbox())


def tank(stage: int) -> Image.Image:
    """A glass tank in a few flat boxes, seen from the front and a little above; taller for each stage."""
    S = 600
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    wide, deep = 360, 120  # the front's width, how far the top's back edge goes up and right
    high = 130 + 34 * stage  # water and posts, stage 0 to 5
    ox, oy = 70, S - 60  # the front's bottom left
    dx, dy = deep * 0.55, -deep * 0.5
    ink = kit.INK

    def quad(points, fill, width=8):
        d.polygon(points, fill=fill)
        d.line(points + [points[0]], fill=ink + (255,), width=width, joint="curve")

    base = 26
    # the base: a dark slab under it all
    quad([(ox - 10, oy), (ox + wide + 10, oy), (ox + wide + 10 + dx, oy + dy), (ox + wide + 10 + dx, oy + dy - base),
          (ox + wide + 10, oy - base), (ox - 10, oy - base)], (70, 82, 110, 255))
    quad([(ox - 10, oy - base), (ox + wide + 10, oy - base), (ox + wide + 10 + dx, oy + dy - base),
          (ox - 10 + dx, oy + dy - base)], (96, 110, 146, 255))
    y0 = oy - base
    # the water: the back and the right side first, see-through blue, then the sand and the front
    quad([(ox + dx, y0 + dy - high), (ox + wide + dx, y0 + dy - high), (ox + wide + dx, y0 + dy), (ox + dx, y0 + dy)],
         (90, 190, 255, 255), 6)
    quad([(ox + wide, y0), (ox + wide + dx, y0 + dy), (ox + wide + dx, y0 + dy - high), (ox + wide, y0 - high)],
         (60, 160, 240, 255), 6)
    quad([(ox, y0), (ox + wide, y0), (ox + wide, y0 - 22), (ox, y0 - 22)], (240, 220, 160, 255), 6)
    front = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(front)
    fd.rectangle([ox, y0 - high, ox + wide, y0 - 22], fill=(110, 205, 255, 200))
    # a shine down the glass
    fd.polygon([(ox + 40, y0 - high + 10), (ox + 80, y0 - high + 10), (ox + 30, y0 - 30), (ox + 10, y0 - 30)],
               fill=(255, 255, 255, 90))
    im.alpha_composite(front)
    d.rectangle([ox, y0 - high, ox + wide, y0], outline=ink + (255,), width=8)
    # the top: the water's surface
    quad([(ox, y0 - high), (ox + wide, y0 - high), (ox + wide + dx, y0 + dy - high), (ox + dx, y0 + dy - high)],
         (170, 230, 255, 255), 6)
    # the white corner posts and the rim
    post = (238, 242, 250, 255)
    for x in (ox, ox + wide):
        d.rectangle([x - 12, y0 - high - 12, x + 12, y0], fill=post, outline=ink + (255,), width=6)
    d.rectangle([ox - 12, y0 - high - 14, ox + wide + 12, y0 - high + 8], fill=post, outline=ink + (255,), width=6)
    # a few bubbles
    for bx, by, r in [(ox + wide * 0.62, y0 - high * 0.55, 16), (ox + wide * 0.72, y0 - high * 0.75, 10),
                      (ox + wide * 0.55, y0 - high * 0.3, 11)]:
        d.ellipse([bx - r, by - r, bx + r, by + r], fill=(235, 250, 255, 255), outline=ink + (255,), width=4)
    return im.crop(im.getchannel("A").getbbox())


def icon(art: Image.Image, size: int, text: str, tier: float) -> Image.Image:
    im = kit.background("Grape", 0.55 + 0.45 * tier)
    kit.shadowed(im, kit.fit(art, size), 250, 200)
    for i, (x, y, r) in enumerate([(110, 110, 22), (405, 105, 18), (415, 300, 13), (95, 300, 12)]):
        if i < 1 + round(tier * 3):
            kit.sparkle(im, x, y, r)
    # an up arrow in the corner: an upgrade
    d = ImageDraw.Draw(im)
    ax, ay = 400, 290
    arrow = [(ax, ay - 52), (ax + 44, ay - 8), (ax + 18, ay - 8), (ax + 18, ay + 40), (ax - 18, ay + 40),
             (ax - 18, ay - 8), (ax - 44, ay - 8)]
    d.polygon(arrow, fill=(120, 255, 96), outline=kit.INK, width=8)
    kit.label(im, text, 400, 100)
    return im


def main() -> None:
    icons: dict[str, Image.Image] = {}
    for level in range(2, 13):
        icons[f"UpSeahorse{level}"] = icon(seahorse(level), 340, f"LV {level}", (level - 2) / 10)
    for stage in range(1, 6):
        icons[f"UpTank{stage}"] = icon(tank(stage), 290, f"STAGE {stage}", (stage - 1) / 4)
    for key, im in icons.items():
        im.convert("RGB").save(OUT / f"{key}.png")
    cols, tile, pad = 6, 200, 14
    keys = list(icons)
    rows = math.ceil(len(keys) / cols)
    sheet = Image.new("RGB", (cols * (tile + pad) + pad, rows * (tile + pad + 24) + pad), (32, 32, 40))
    d = ImageDraw.Draw(sheet)
    for i, key in enumerate(keys):
        x, y = pad + (i % cols) * (tile + pad), pad + (i // cols) * (tile + pad + 24)
        sheet.paste(icons[key].convert("RGB").resize((tile, tile), Image.LANCZOS), (x, y))
        d.text((x + tile / 2, y + tile + 12), key, font=kit.font(16), anchor="mm", fill=(230, 230, 230))
    sheet.save(OUT / "upgrade-sheet.png")
    print(f"{len(icons)} icons in {OUT}")


if __name__ == "__main__":
    main()
