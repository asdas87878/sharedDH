"""Lays out the next-areas concept renders (tools/blender/concept_kit.py) as one labelled sheet per area and one
overview, for Hugo to pick from (docs/design/next-areas.md).

    python3 tools/blender/next_areas_sheet.py <renders folder> <sheets folder> [--repo-copies art/concepts/next-areas]

Writes area-N-options.png (N = 1..5) and overview.png into <sheets folder>; with --repo-copies, also smaller JPEGs
for the vault (the doc links those). Plain Python with Pillow: no Blender needed."""

import importlib.util
import os
import sys
import textwrap

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
AREAS_PY = os.path.join(REPO, "art", "concepts", "next-areas", "areas.py")

FONT_DIRS = ["/usr/share/fonts/TTF", "/usr/share/fonts/truetype/dejavu", "C:/Windows/Fonts"]


def font(size, bold=False):
    names = ["DejaVuSans-Bold.ttf", "arialbd.ttf"] if bold else ["DejaVuSans.ttf", "arial.ttf"]
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return ImageFont.truetype(p, size)
    return ImageFont.load_default()


# the game's rarity colours (src/shared/Config.luau, Config.Tiers)
TIER = {"Common": (200, 200, 200), "Uncommon": (90, 220, 90), "Rare": (70, 150, 255), "Epic": (180, 90, 255),
        "Legendary": (255, 190, 40), "Mythic": (255, 70, 90), "Secret": (20, 20, 20)}

BG = (24, 26, 33)
PANEL = (34, 37, 46)
INK = (236, 238, 244)
SOFT = (170, 176, 192)


def hexrgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def bloom(im, threshold=225, radius=10, strength=0.55):
    """a light glow round the brightest parts (a phone without bloom won't have it: kept light on purpose)"""
    im = im.convert("RGB")
    lum = im.convert("L").point(lambda v: 255 if v > threshold else 0)
    bright = Image.composite(im, Image.new("RGB", im.size, (0, 0, 0)), lum)
    glow = bright.filter(ImageFilter.GaussianBlur(radius))
    glow = glow.point(lambda v: int(v * strength))
    return ImageChops.add(im, glow)


def vignette(renders, opt):
    im = Image.open(os.path.join(renders, opt["id"], "vignette.png")).convert("RGB")
    return bloom(im) if opt["look"].get("bloom") else im


def pill(d, xy, text, tier, f):
    x, y = xy
    w = d.textlength(text, font=f) + 24
    h = f.size + 12
    col = TIER.get(tier, (200, 200, 200))
    d.rounded_rectangle((x, y, x + w, y + h), radius=h // 2, fill=col, outline=(255, 255, 255) if tier == "Secret" else None,
                        width=2)
    lumi = 0.3 * col[0] + 0.59 * col[1] + 0.11 * col[2]
    d.text((x + 12, y + 5), text, font=f, fill=(20, 20, 24) if lumi > 140 else (255, 255, 255))
    return w


def wrap(d, xy, text, f, width, fill=INK, gap=6):
    x, y = xy
    for line in textwrap.wrap(text, width=width):
        d.text((x, y), line, font=f, fill=fill)
        y += f.size + gap
    return y


def option_column(opt, renders, colw):
    """one option: its letter and name, the vignette, the four fish, the words"""
    pad = 28
    vh = int(colw * 9 / 16)
    fw = colw // 2
    fh = int(fw * 2 / 3)
    col = Image.new("RGB", (colw, 3000), PANEL)
    d = ImageDraw.Draw(col)
    fL, fN, fT, fS, fB = font(96, True), font(44, True), font(25), font(22), font(24, True)
    # the header: the pick letter is the biggest thing on the sheet
    d.text((pad, 14), opt["id"], font=fL, fill=INK)
    lw = d.textlength(opt["id"], font=fL)
    d.text((pad + lw + 26, 34), opt["name"], font=fN, fill=INK)
    for k, h in enumerate(opt["swatches"]):
        d.rectangle((pad + lw + 26 + k * 46, 94, pad + lw + 26 + k * 46 + 38, 112), fill=hexrgb(h))
    y = 132
    v = vignette(renders, opt).resize((colw, vh), Image.LANCZOS)
    col.paste(v, (0, y))
    y += vh
    for n, f in enumerate(opt["fish"]):
        im = Image.open(os.path.join(renders, opt["id"], "fish_%d.png" % (n + 1))).convert("RGB")
        im = im.resize((fw, fh), Image.LANCZOS)
        x0, y0 = (n % 2) * fw, y + (n // 2) * (fh + 92)
        col.paste(im, (x0, y0))
        d.rectangle((x0, y0 + fh, x0 + fw, y0 + fh + 92), fill=(28, 30, 38))
        pw = pill(d, (x0 + 14, y0 + fh + 10), f["rarity"], f["rarity"], fS)
        d.text((x0 + 24 + pw, y0 + fh + 10), f["name"], font=fB, fill=INK)
        d.text((x0 + 14, y0 + fh + 50), f["archetype"] + "  ·  " + str(f["size"]) + " studs", font=fS, fill=SOFT)
    y += 2 * (fh + 92) + 20
    y = wrap(d, (pad, y), opt["theme"], fT, 70, INK) + 10
    w = opt["water"]
    y = wrap(d, (pad, y), "Light: " + w["light"] + ".", fS, 80, SOFT)
    y = wrap(d, (pad, y), "Water %s, see %d, thick %.2f; glow %s. Nearest land: %s." % (
        "rgb" + str(tuple(w["water"])), w["see"], w["thick"], "rgb" + str(tuple(w["glow"])), opt["near"]), fS, 80, SOFT)
    y += 8
    d.text((pad, y), "Landmarks", font=fB, fill=INK)
    y += 34
    for lm in opt["landmarks"]:
        y = wrap(d, (pad + 18, y), "• " + lm, fS, 78, INK, gap=4)
    y += 8
    for f in opt["fish"]:
        y = wrap(d, (pad + 18, y), "%s (%s): %s" % (f["name"], f["rarity"], f["idea"]), fS, 78, SOFT, gap=4)
    for key, label in (("phone", "On a phone"), ("overlap", "Overlap")):
        if opt.get(key):
            y += 6
            y = wrap(d, (pad, y), label + ": " + opt[key] + ".", fS, 80, (255, 200, 120))
    return col.crop((0, 0, colw, y + pad))


def area_sheet(area, renders, colw=1000):
    cols = [option_column(o, renders, colw) for o in area["options"]]
    gap = 30
    head = 170
    W = gap + len(cols) * (colw + gap)
    H = head + max(c.height for c in cols) + gap
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    letters = ", ".join(o["id"] for o in area["options"])
    d.text((gap, 22), "Area %d  (land %d): %s" % (area["n"], area["land"], area["role"]), font=font(64, True), fill=INK)
    d.text((gap, 104), "Pick one: %s.   %s" % (letters, area["why"][0].upper() + area["why"][1:]), font=font(28),
           fill=SOFT)
    for k, c in enumerate(cols):
        sheet.paste(c, (gap + k * (colw + gap), head))
    d.text((W - 820, H - 26), "Ride a Fish · next areas · concept renders, not game models · 2026-12-06", font=font(18),
           fill=(110, 116, 132))
    return sheet


def overview(areas, renders, tw=620):
    th = int(tw * 9 / 16)
    gap = 18
    lab = 96
    rowh = th + lab + gap
    left = 330
    W = left + 3 * (tw + gap) + gap
    H = 150 + len(areas) * rowh + 40
    sheet = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    d.text((gap + 10, 26), "Ride a Fish: the next five areas, past the Underworld portal", font=font(56, True), fill=INK)
    d.text((gap + 10, 96), "Pick one option per area (for example 1B, 2A, 3A, 4B, 5A). Full sheets: area-1-options.png "
           "to area-5-options.png.", font=font(26), fill=SOFT)
    for r, area in enumerate(areas):
        y = 150 + r * rowh
        d.text((gap + 10, y + 10), "Area %d" % area["n"], font=font(50, True), fill=INK)
        d.text((gap + 10, y + 72), "land %d" % area["land"], font=font(24), fill=SOFT)
        y2 = wrap(d, (gap + 10, y + 110), area["role"], font(28, True), 18, INK)
        for k, o in enumerate(area["options"]):
            x = left + k * (tw + gap)
            v = vignette(renders, o).resize((tw, th), Image.LANCZOS)
            sheet.paste(v, (x, y))
            d.rectangle((x, y + th, x + tw, y + th + lab), fill=PANEL)
            d.text((x + 14, y + th + 6), o["id"], font=font(50, True), fill=INK)
            d.text((x + 100, y + th + 8), o["name"], font=font(30, True), fill=INK)
            names = [f["name"] for f in o["fish"]]
            d.text((x + 100, y + th + 46), " · ".join(names[:2]), font=font(19), fill=SOFT)
            d.text((x + 100, y + th + 70), " · ".join(names[2:]), font=font(19), fill=SOFT)
    return sheet


def main():
    renders, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
    copies = sys.argv[sys.argv.index("--repo-copies") + 1] if "--repo-copies" in sys.argv else None
    spec = importlib.util.spec_from_file_location("areas", AREAS_PY)
    A = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(A)
    os.makedirs(out, exist_ok=True)
    made = []
    for area in A.AREAS:
        s = area_sheet(area, renders)
        p = os.path.join(out, "area-%d-options.png" % area["n"])
        s.save(p)
        made.append((p, s))
    o = overview(A.AREAS, renders)
    p = os.path.join(out, "overview.png")
    o.save(p)
    made.append((p, o))
    for p, s in made:
        print(p, s.size)
        if copies:
            os.makedirs(copies, exist_ok=True)
            small = s.copy()
            small.thumbnail((2400, 2400), Image.LANCZOS)
            q = os.path.join(copies, os.path.basename(p).replace(".png", ".jpg"))
            small.save(q, quality=84, optimize=True)
            print("  ->", q, os.path.getsize(q) // 1024, "KB")


if __name__ == "__main__":
    main()
