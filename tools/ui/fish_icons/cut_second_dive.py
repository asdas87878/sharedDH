"""The second dive's 36 fish icons (NULLROOM m2, 2026-12-06): cut from the partner's own render sheets,
docs/attachments/voxel-trial<fish>.jpg (their Three-quarter panel, the same cut as tools/ui/fish_icons/cut.py), with
a dark outline drawn round each one like the drawn icons already in the game (FishIcons.Outlined is true for every
page, so UI.Portrait adds none).

    work/.venv/bin/python tools/ui/fish_icons/cut_second_dive.py

writes art/ui/fish_icons/upload/fish_icons_4.png (one 1024 page, 6 x 6 cells, lands 11 to 15 in order),
art/ui/fish_icons/second_dive_contact.png (on mid grey, to judge by eye) and prints the FishIcons.Icons rows for page 4.
It does not touch src/client/UI/FishIcons.luau (the rows are pasted there by hand, with the page's asset id).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import cut as base  # noqa: E402

ROOT = HERE.parents[2]
PAGE = 4
OUTLINE = 4  # pixels of dark outline in a 170 cell (the drawn icons' is about 2% of a square)
INK = (24, 22, 30)
# pages 1-3 (the drawn icons) show long creatures as a big head-forward bust; the partner's three-quarter panels are
# wider, so page 4 cuts a bust from a lower width over height than cut.py's LONG (2.15)
base.LONG = 1.45

LANDS = [
    ["GutLamprey", "Hallucigenia", "GulletChimaera", "HeartbeatRay", "GreatSwallower", "Veilwyrm", "Deepwhale"],
    ["StarMinnow", "MeteorCrab", "NebulaOrthocone", "EclipseManta", "CometOarfish", "ConstellationPlesiosaur", "RuneWhale", "Tidemare"],
    ["PixelFish", "WireShark", "LoadingEel", "BufferingRay", "ErrorAngler", "WireSerpent", "GlitchMegalodon", "GlitchMosasaur", "MissingWhale"],
    ["WindupMinnow", "BrassHorseshoeCrab", "ShearjawEdestus", "MainspringNautilus", "FurnaceLeedsichthys", "Maelstrom"],
    ["GoldFlakeFish", "IngotCowfish", "SolarThresher", "SunMola", "MoltenDunkleosteus", "Ruinback"],
]


def outlined(icon):
    """The icon with a dark ring OUTLINE pixels deep round its solid silhouette, the ring's colour bled under it."""
    h, w = icon.shape[:2]
    big = np.zeros((h + 2 * OUTLINE, w + 2 * OUTLINE, 4), np.float32)
    big[OUTLINE : OUTLINE + h, OUTLINE : OUTLINE + w] = icon
    solid = big[..., 3] > 110
    ring = ndimage.binary_dilation(solid, iterations=OUTLINE)
    a = big[..., 3:4] / 255
    out = np.zeros_like(big)
    out[..., :3] = big[..., :3] * a + np.array(INK, np.float32) * (1 - a)
    out[..., 3] = np.where(ring, 255, big[..., 3])
    # the clear pixels take the ink's colour (Roblox blends neighbours)
    out[..., :3] = np.where((out[..., 3] > 0)[..., None], out[..., :3], np.array(INK, np.float32))
    return out.clip(0, 255).astype(np.uint8)


def main():
    ids = [f for land in LANDS for f in land]
    assert len(ids) <= base.PER_PAGE
    page = Image.new("RGBA", (1024, 1024), (*INK, 0))
    contact = Image.new("RGB", (9 * 130, 4 * 150), (120, 124, 132))
    draw = ImageDraw.Draw(contact)
    rows = []
    for i, fish in enumerate(ids):
        path = base.SHEETS / f"voxel-trial{fish.lower()}.jpg"
        rgba, bust = base.cut(path, 0, long=base.is_long(fish))
        icon = outlined(base.shrink(rgba, base.CELL - 2 * OUTLINE))
        cy, cx = divmod(i, base.PER_ROW)
        h, w = icon.shape[:2]
        ox, oy = cx * base.CELL + (base.CELL - w) // 2, cy * base.CELL + (base.CELL - h) // 2
        page.paste(Image.fromarray(icon, "RGBA"), (ox, oy))
        rows.append((fish, ox, oy, w, h, bust))
        thumb = Image.fromarray(icon, "RGBA")
        thumb.thumbnail((120, 120))
        tx, ty = (i % 9) * 130 + 5, (i // 9) * 150 + 5
        contact.paste(thumb, (tx + (120 - thumb.width) // 2, ty + (120 - thumb.height) // 2), thumb)
        draw.text((tx, ty + 124), fish[:20] + (" [bust]" if bust else ""), fill=(255, 255, 255))
    out = ROOT / "art/ui/fish_icons/upload" / f"fish_icons_{PAGE}.png"
    page.save(out)
    contact.save(ROOT / "art/ui/fish_icons/second_dive_contact.png")
    print(out)
    for fish, x, y, w, h, b in rows:
        print(f"\t{fish} = {{ Page = {PAGE}, X = {x}, Y = {y}, W = {w}, H = {h}, Bust = {str(b).lower()} }},")


if __name__ == "__main__":
    main()
