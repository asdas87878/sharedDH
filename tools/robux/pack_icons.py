"""Draws the store icons of the pack lineup after the Great White (Hugo, 2026-11-29: Xiphactinus, Kraken, Devourer): one
512 px PNG per offer in src/shared/Products.luau, named by its Key, in tools/robux/icons/ (what setup.py uploads), and a
sheet of the four packs, tools/robux/icons/pack-sheet.png. Drawn as the Great White Pack's (tools/ui/store_icons.py):
the hero fish's render on its card's colour (Products.Looks) with the sunburst, sparkles and PACK. The Great White's own
icon is not drawn again.

    python3 tools/robux/pack_icons.py
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/ui"))
import store_icons as kit  # noqa: E402

OUT = ROOT / "tools/robux/icons"
RENDERS = ROOT / "art/ui/fish_icons/renders"
kit.LOOKS["Grape"] = ((190, 120, 255), (110, 54, 220))
kit.LOOKS["Berry"] = ((255, 108, 176), (196, 40, 120))

# Key: (the hero's render, the card's Look, how wide the fish is drawn, degrees it is turned: the Kraken's render
# stands upright, so it is laid along the icon as the others swim)
PACKS = {
    "Xiphactinus": ("Xiphactinus", "Sea", 400, 0),
    "Kraken": ("Kraken", "Grape", 420, 62),
    "Devourer": ("TheDevourer", "Berry", 380, 0),
}


def main() -> None:
    icons = {}
    for key, (fish, look, wide, turn) in PACKS.items():
        im = kit.background(look, 1.0)
        art = kit.cut_white(RENDERS / f"{fish}.png")
        if turn:
            art = art.rotate(turn, resample=Image.BICUBIC, expand=True)
            art = art.crop(art.getchannel("A").getbbox())
        kit.shadowed(im, kit.fit(art, wide), 262, 200)
        for x, y, r in [(110, 110, 24), (400, 95, 18), (330, 330, 12)]:
            kit.sparkle(im, x, y, r)
        kit.label(im, "PACK", 400, 104)
        icons[key] = im.convert("RGB")
        icons[key].save(OUT / f"{key}.png")

    # the four side by side, the Great White's as it is
    tile, pad = 256, 16
    keys = ["Starter", *icons]
    sheet = Image.new("RGB", (len(keys) * (tile + pad) + pad, tile + 2 * pad + 26), (32, 32, 40))
    d = ImageDraw.Draw(sheet)
    for i, key in enumerate(keys):
        icon = icons.get(key) or Image.open(OUT / f"{key}.png").convert("RGB")
        x = pad + i * (tile + pad)
        sheet.paste(icon.resize((tile, tile), Image.LANCZOS), (x, pad))
        d.text((x + tile / 2, pad + tile + 13), key, font=kit.font(18), anchor="mm", fill=(230, 230, 230))
    sheet.save(OUT / "pack-sheet.png")
    print(f"{len(icons)} icons in {OUT}")


if __name__ == "__main__":
    main()
