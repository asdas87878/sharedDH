"""Contact sheet of the game-page pictures: the icon and four thumbnails big, then each at the size Roblox shows it
(icon 150 px, thumbnail tile about 256x144). With --ref <folder> (Ride a Dino's, gitignored research/ only) it adds their
row beneath for comparison; never commit that version.

usage: python tools/marketing/sheet.py <pictures folder> <out.jpg> [--ref <their folder>]"""
import os
import sys

from PIL import Image, ImageDraw

src, out = sys.argv[1], sys.argv[2]
ref = sys.argv[sys.argv.index("--ref") + 1] if "--ref" in sys.argv else None


def row(icon, thumbs, big=True):
    """one band: icon then thumbs, at sheet size (big) or tile size"""
    ih, tw, th = (432, 768, 432) if big else (150, 256, 144)
    pad = 16
    band = Image.new("RGB", (pad + ih + pad + (tw + pad) * len(thumbs), ih + pad * 2), "#13213a")
    band.paste(icon.convert("RGB").resize((ih, ih), Image.LANCZOS), (pad, pad))
    for i, t in enumerate(thumbs):
        band.paste(t.convert("RGB").resize((tw, th), Image.LANCZOS), (pad * 2 + ih + i * (tw + pad), pad))
    return band


ours_icon = Image.open(os.path.join(src, "icon_512.png"))
ours = [Image.open(os.path.join(src, f"thumb_{i}.png")) for i in range(1, 5)]
bands = [row(ours_icon, ours[:2]), row(Image.new("RGB", (8, 8), "#13213a"), ours[2:]), row(ours_icon, ours, False)]
if ref:
    theirs = [Image.open(os.path.join(ref, f"thumbnail_{i}.png")) for i in range(1, 5)]
    bands.append(row(Image.open(os.path.join(ref, "icon.png")), theirs, False))
W = max(b.width for b in bands)
sheet = Image.new("RGB", (W, sum(b.height for b in bands)), "#13213a")
y = 0
for b in bands:
    sheet.paste(b, (0, y))
    y += b.height
d = ImageDraw.Draw(sheet)
d.text((W - 260, sheet.height - 20), "Ride a Fish: icon + thumbnails 1-4" + (" | below: theirs" if ref else ""),
       fill="#9fb6d8")
sheet.save(out, quality=90)
print("sheet", sheet.size, out)
