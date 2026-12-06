"""Lays out the renders of lands 11 to 15 (tools/blender/new_lands_kit.py) as labelled pictures, with each land's plan
strip drawn from its numbers in art/props/new-lands/lands.py (docs/design/new-lands.md).

    python3 tools/blender/new_lands_sheet.py <renders folder> "<pictures folder>" [--repo-copies art/props/new-lands]

Writes into <pictures folder>: land-NN-<id>-props.png (the kit, each prop with its part count), land-NN-<id>-shot.png
(the establishing shot, its plan strip and numbers), new-lands-plans.png (the five plan strips in order) and the
sheet new-lands.png. With --repo-copies, JPEG copies of the sheet, the plans and the prop sheets go there for the doc."""
import importlib.util
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
_spec = importlib.util.spec_from_file_location("lands", os.path.join(REPO, "art", "props", "new-lands", "lands.py"))
LD = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(LD)

FONT_DIRS = ["/usr/share/fonts/TTF", "/usr/share/fonts/truetype/dejavu", "C:/Windows/Fonts"]
BG, PANEL, INK, DIM = (22, 24, 30), (32, 34, 42), (236, 238, 244), (160, 164, 178)
ROLE = {"landmark": "landmark", "obstacle": "obstacle", "terrace": "terrace", "wall": "in the wall", "floor": "in the floor",
        "neck": "neck marker", "high": "hangs high"}


def font(size, bold=False):
    names = ["DejaVuSans-Bold.ttf", "arialbd.ttf"] if bold else ["DejaVuSans.ttf", "arial.ttf"]
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def wrap(d, text, f, width):
    words, lines, line = text.split(), [], ""
    for w in words:
        t = (line + " " + w).strip()
        if d.textlength(t, font=f) > width and line:
            lines.append(line)
            line = w
        else:
            line = t
    if line:
        lines.append(line)
    return lines


def swatches(d, x, y, pal, s=22):
    for i, k in enumerate(("floor", "face", "top", "main", "soft", "dark", "glow", "accent")):
        d.rectangle([x + i * (s + 4), y, x + i * (s + 4) + s, y + s], fill=LD.rgb(pal[k]), outline=(0, 0, 0))
    return x + 8 * (s + 4)


def plan_strip(L, w, h):
    """the land from above: the lane's two waving sides, its acts, the landmark, the steep stretch"""
    im = Image.new("RGB", (w, h), PANEL)
    d = ImageDraw.Draw(im)
    gen = L["gen"]
    pad = 40
    sx = (w - 2 * pad) / gen
    mid = h / 2 + 8
    ys = (h - 70) / 2 / 650.0  # 650 studs from the line to the strip's edge
    R = 560.0
    neck, bulge = L["neck"][0] / 2, (L["room"][1] - L["neck"][0]) / 2
    big_at, big_w = L["landmark_at"], L["big_room"]

    def half(s, side):
        off = 0.0 if side > 0 else 0.36 * R
        ph = ((s - off) / R) % 1.0
        b = bulge
        if abs(s - big_at) < 550:
            b += (big_w - L["room"][1]) / 2 * math.cos(math.pi * (s - big_at) / 1100)
        return neck + b * math.sin(math.pi * ph) ** 1.25

    face, floor = LD.rgb(L["pal"]["face"]), LD.rgb(L["pal"]["floor"])
    d.rectangle([pad, 30, w - pad, h - 10], fill=face)
    top_pts, bot_pts = [], []
    for i in range(0, 401):
        s = gen * i / 400
        top_pts.append((pad + s * sx, mid - half(s, 1) * ys))
        bot_pts.append((pad + s * sx, mid + half(s, -1) * ys))
    d.polygon(top_pts + bot_pts[::-1], fill=floor)
    if L.get("steep"):
        a, n, where = L["steep"]
        s0, s1 = (0, n) if where == "start" else (gen - n, gen)
        for x in range(int(pad + s0 * sx), int(pad + s1 * sx), 9):
            d.line([(x, 34), (x + 14, h - 14)], fill=(0, 0, 0), width=1)
        d.text((pad + s0 * sx + 4, h - 26), "%d deg" % a, font=font(13, True), fill=INK)
    for k in range(int(R), gen, int(R)):  # necks (one side's pinch)
        x = pad + k * sx
        d.line([(x, mid - half(k, 1) * ys), (x, mid + half(k, -1) * ys)], fill=LD.rgb(L["pal"]["glow"]), width=2)
    f = font(13, True)
    prev_end = -1e9
    for (a, b, name, _) in L["acts"]:
        xa = pad + a * sx
        d.line([(xa, 30), (xa, h - 10)], fill=(255, 255, 255), width=1)
        x = max(xa + 5, prev_end + 12)
        d.text((x, 6), name, font=f, fill=INK)
        prev_end = x + d.textlength(name, font=f)
    lx = pad + L["landmark_at"] * sx
    r = 11
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((lx + rr * math.cos(ang), mid + rr * math.sin(ang)))
    d.polygon(pts, fill=(255, 230, 90), outline=(0, 0, 0))
    d.text((pad + 4, 34), "%s gen studs" % format(gen, ","), font=font(12), fill=INK)
    return im


def props_sheet(L, idx, rdir):
    cards = idx[L["id"]]["props"]
    cw, ch = 540, 405
    cols = 5 if len(cards) > 8 else 4
    rows = math.ceil(len(cards) / cols)
    lab = 92
    W = cols * (cw + 12) + 12
    H = 110 + rows * (ch + lab + 12) + 12
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    d.text((16, 12), "Land %d: %s  -  prop kit" % (L["n"], L["name"]), font=font(40, True), fill=INK)
    total = sum(c["parts"] for c in cards)
    d.text((18, 66), "Hugo's pick %s. Every prop is loose bricks (Plastic, Neon for glow), the map loader's own kinds. "
                     "Part count under each; a rider (5 studs) beside each for scale." % L["pick"], font=font(17), fill=DIM)
    swatches(d, W - 8 * 26 - 16, 20, L["pal"])
    for i, c in enumerate(cards):
        x = 12 + (i % cols) * (cw + 12)
        y = 110 + (i // cols) * (ch + lab + 12)
        card = Image.open(os.path.join(rdir, c["file"])).convert("RGB").resize((cw, ch))
        im.paste(card, (x, y))
        d.rectangle([x, y + ch, x + cw, y + ch + lab], fill=PANEL)
        d.text((x + 10, y + ch + 6), c["name"], font=font(21, True), fill=INK)
        tag = "%d parts" % c["parts"] + (" (%d glow)" % c["glow"] if c["glow"] else "")
        tw = d.textlength(tag, font=font(19, True))
        d.text((x + cw - tw - 10, y + ch + 7), tag, font=font(19, True), fill=(255, 214, 110))
        d.text((x + 10, y + ch + 34), "%s  ·  about %d x %d tall x %d" % (ROLE[c["role"]], c["size"][0], c["size"][1], c["size"][2]),
               font=font(14), fill=DIM)
        for k, line in enumerate(wrap(d, c["note"], font(13), cw - 20)[:2]):
            d.text((x + 10, y + ch + 54 + k * 17), line, font=font(13), fill=DIM)
    d.text((W - 260, H - 0 - 2 - 16), "total %d parts for %d props" % (total, len(cards)), font=font(13), fill=DIM)
    return im


def shot_page(L, rdir, nums):
    shot = Image.open(os.path.join(rdir, L["id"], "shot.png")).convert("RGB")
    sw, sh = shot.size
    strip = plan_strip(L, sw, 190)
    W, H = sw, 120 + sh + 190 + 150
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 14), "Land %d: %s" % (L["n"], L["name"]), font=font(44, True), fill=INK)
    for k, line in enumerate(wrap(d, L["idea"], font(17), W - 300)[:3]):
        d.text((22, 68 + k * 21), line, font=font(17), fill=DIM)
    swatches(d, W - 8 * 26 - 16, 24, L["pal"])
    im.paste(shot, (0, 120 + 12))
    im.paste(strip, (0, 132 + sh))
    n = nums
    wz = L["water"]
    lines = [
        "Length %s generator studs, about %s game studs (Lane.S): %.1f s at the Underworld's ride pace (185.6 studs/s). "
        "Floor %s m to %s m, slope %.1f deg%s." % (format(L["gen"], ","), format(round(n["game"], -1), ",.0f"), n["secs"],
                                                  format(round(n["top"]), ","), format(round(n["bottom"]), ","), L["slope"],
                                                  (", %d deg over %d at its %s" % (L["steep"][0], L["steep"][1], L["steep"][2])) if L["steep"] else ""),
        "Necks %d to %d wide, rooms %d to %d, the widest %d; walls %d to %d over the floor.  Water %s, see %d, thick %.2f, glow %s."
        % (L["neck"][0], L["neck"][1], L["room"][0], L["room"][1], L["big_room"], L["walls"][0], L["walls"][1],
           str(wz["water"]), wz["see"], wz["thick"], str(wz["glow"])),
        "Shot: the game's scale and fog (linear, end = see / thick); the Underworld's fish stand in for the herd (no new fish).",
    ]
    for k, line in enumerate(lines):
        for j, l2 in enumerate(wrap(d, line, font(16), W - 40)):
            pass
    y = 132 + sh + 190 + 10
    for line in lines:
        for l2 in wrap(d, line, font(16), W - 40):
            d.text((20, y), l2, font=font(16), fill=INK if y < 132 + sh + 190 + 60 else DIM)
            y += 21
    return im


def main():
    argv = sys.argv[1:]
    rdir, pdir = os.path.abspath(argv[0]), os.path.abspath(argv[1])
    repo = argv[argv.index("--repo-copies") + 1] if "--repo-copies" in argv else None
    os.makedirs(pdir, exist_ok=True)
    idx = json.load(open(os.path.join(rdir, "index.json")))
    nums = {r["n"]: r for r in LD.numbers()}
    made = []
    for L in LD.LANDS:
        base = "land-%d-%s" % (L["n"], L["id"])
        p = props_sheet(L, idx, rdir)
        p.save(os.path.join(pdir, base + "-props.png"))
        s = shot_page(L, rdir, nums[L["n"]])
        s.save(os.path.join(pdir, base + "-shot.png"))
        made.append((L, p, s))
        if repo:
            p.convert("RGB").save(os.path.join(REPO, repo, base + "-props.jpg"), quality=84)
            s.convert("RGB").save(os.path.join(REPO, repo, base + "-shot.jpg"), quality=84)
    # the five plan strips in order
    pw = 1800
    plans = Image.new("RGB", (pw, 90 + 5 * 236), BG)
    d = ImageDraw.Draw(plans)
    d.text((16, 14), "Lands 11 to 15 from above, in the order you ride them (the lane runs left to right, each strip to its own length)",
           font=font(26, True), fill=INK)
    gmax = max(L["gen"] for L in LD.LANDS)
    for i, L in enumerate(LD.LANDS):
        w = int(200 + (pw - 220) * L["gen"] / gmax)
        st = plan_strip(L, w - 200, 200)
        y = 70 + i * 236
        d.text((16, y + 70), "%d" % L["n"], font=font(40, True), fill=INK)
        d.text((16, y + 120), L["name"], font=font(15, True), fill=DIM)
        plans.paste(st, (200, y))
    plans.save(os.path.join(pdir, "new-lands-plans.png"))
    if repo:
        plans.save(os.path.join(REPO, repo, "new-lands-plans.jpg"), quality=84)
    # the sheet: one row a land: the shot, its plan strip, four props, the numbers
    tw, th = 960, 540
    row = th + 150
    W = 30 + tw + 20 + 4 * 300 + 30
    sheet = Image.new("RGB", (W, 120 + 5 * (row + 20)), BG)
    d = ImageDraw.Draw(sheet)
    d.text((30, 20), "Ride a Fish: lands 11 to 15, past the Underworld portal", font=font(48, True), fill=INK)
    d.text((32, 80), "Starfall Trench, Clockwork Deep, Inside the Beast, Glitch Sea, The Golden Core: each about 40 s at the "
                     "Underworld's pace (the Core 44 s), the hues turning every land; a gold light at every neck leads down to the Core.",
           font=font(18), fill=DIM)
    for i, (L, p, s) in enumerate(made):
        y = 120 + i * (row + 20)
        shot = Image.open(os.path.join(rdir, L["id"], "shot.png")).convert("RGB").resize((tw, th))
        sheet.paste(shot, (30, y))
        sheet.paste(plan_strip(L, tw, 130), (30, y + th + 10))
        x0 = 30 + tw + 20
        d.text((x0, y), "%d  %s" % (L["n"], L["name"]), font=font(34, True), fill=INK)
        n = nums[L["n"]]
        d.text((x0, y + 46), "%.0f s  ·  %s game studs  ·  %s to %s m" % (n["secs"], format(round(n["game"], -1), ",.0f"),
                                                                           format(round(n["top"]), ","), format(round(n["bottom"]), ",")),
               font=font(18), fill=(255, 214, 110))
        swatches(d, x0, y + 78, L["pal"], 26)
        for k, line in enumerate(wrap(d, L["idea"], font(16), 4 * 300 - 20)[:4]):
            d.text((x0, y + 116 + k * 20), line, font=font(16), fill=DIM)
        cards = idx[L["id"]]["props"]
        pick = [c for c in cards if c["role"] == "landmark"][:1] + [c for c in cards if c["role"] != "landmark"][:7]
        for j, c in enumerate(pick):
            cx, cy = x0 + (j % 4) * 300, y + 210 + (j // 4) * 238
            im = Image.open(os.path.join(rdir, c["file"])).convert("RGB").resize((290, 218))
            sheet.paste(im, (cx, cy))
            d.rectangle([cx, cy + 196, cx + 290, cy + 218], fill=(0, 0, 0))
            d.text((cx + 6, cy + 199), "%s  ·  %d parts" % (c["name"], c["parts"]), font=font(14, True), fill=INK)
    sheet.save(os.path.join(pdir, "new-lands.png"))
    if repo:
        sheet.convert("RGB").resize((sheet.width // 2, sheet.height // 2)).save(os.path.join(REPO, repo, "new-lands.jpg"), quality=86)
    print("wrote", pdir)


if __name__ == "__main__":
    main()
