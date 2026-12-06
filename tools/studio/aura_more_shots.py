"""Auras 13 Hadal and 14 Maelstrom, each in its two versions (NULLROOM a1, 2026-12-06): stills in a playtest, beside
Leviathan (12), on a ridden fish and at the Auras stall, and the options sheet.
    python tools/studio/aura_more_shots.py push        (in Edit: keeps the place's Auras, AuraVolume, Config, AuraShop in
                                                         ServerStorage.ZZA1Backup, then puts the repo's in with Config.Aura.More 1)
    python tools/studio/s2_subs_check.py install ; python tools/studio/aura_check.py install     (in Edit)
    node ~/Projects/studio-runner/studio-run.mjs play
    python tools/studio/aura_more_shots.py shots [ride|stall|shop ...]   (in the playtest; frames to work/aura_more/)
    node ~/Projects/studio-runner/studio-run.mjs stop
    python tools/studio/aura_check.py remove ; python tools/studio/s2_subs_check.py remove
    python tools/studio/aura_more_shots.py restore     (in Edit: the place's own four scripts back, the backup gone)
    python tools/studio/aura_more_shots.py sheet [out.png]
The versions are switched with aura_check's `dial` (Config.Aura.Look13 / Look14 on the client) and the aura rebuilt by
wearing nothing for a moment (AuraController rebuilds on a change of tier only).
"""
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import aura_check as ac  # noqa: E402
import s2_subs_check as s2  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/aura_more"
OUT.mkdir(parents=True, exist_ok=True)
SHEET = Path.home() / "Pictures/Ride a Fish/auras/aura-13-14-options.png"
MINE = {
    "src/shared/Auras.luau": "ReplicatedStorage.Shared.Auras",
    "src/shared/AuraVolume.luau": "ReplicatedStorage.Shared.AuraVolume",
    "src/shared/Config.luau": "ReplicatedStorage.Shared.Config",
    "src/client/UI/AuraShop.luau": "StarterPlayer.StarterPlayerScripts.Client.UI.AuraShop",
}
# (tier, version, label): Leviathan first, the one to beat
LOOKS = [
    (12, 0, "12 Leviathan (today's top)"),
    (13, 1, "13 Hadal, version 1: two-tone"),
    (13, 2, "13 Hadal, version 2: double helix"),
    (14, 1, "14 Maelstrom, version 1: two-tone"),
    (14, 2, "14 Maelstrom, version 2: whirl"),
]
FISH = "GreatWhite"


def backup_and_push():
    names = ", ".join(f'"{p}"' for p in MINE.values())
    said = s2.job(f"""local SS = game:GetService("ServerStorage")
if SS:FindFirstChild("ZZA1Backup") then return "a backup is there already: restore first" end
local box = Instance.new("Folder")
box.Name = "ZZA1Backup"
for _, path in {{ {names} }} do
	local at: Instance = game
	for _, part in string.split(path, ".") do
		at = if at == game then game:GetService(part) else at:FindFirstChild(part)
	end
	-- (a copy of the script itself: a StringValue holds at most 200,000 characters, Config is more)
	local v = at:Clone()
	v.Name = path
	v.Parent = box
end
box.Parent = SS
return "kept " .. #box:GetChildren()
""")
    print(said)
    if not said.startswith("kept"):
        raise SystemExit("no backup: nothing pushed")
    # the repo's files, with the stall selling 13 and 14 (only the copy pushed; the file stays 0)
    tmp = Path(subprocess.run(["bash", "-c", "echo $TMPDIR"], capture_output=True, text=True).stdout.strip()) / "a1push"
    shutil.rmtree(tmp, ignore_errors=True)
    for rel in MINE:
        (tmp / rel).parent.mkdir(parents=True, exist_ok=True)
        text = (ROOT / rel).read_text(encoding="utf-8")
        if rel.endswith("Config.luau"):
            text, n = re.subn(r"\n\tMore = 0,", "\n\tMore = 1,", text, count=1)
            assert n == 1, "Config.Aura.More not found"
        if rel.endswith("AuraShop.luau") and "ICON_COLS * 3" not in text:
            # (the icon sheet has twelve cells: for the stills only, 13 and 14 show their colour's glow, not an empty well)
            text, n = re.subn(r"if missing then\n", "if missing or tier.Id > ICON_COLS * 3 then\n", text, count=1)
            assert n == 1, "AuraShop.icon not found"
        (tmp / rel).write_text(text, encoding="utf-8")
    out = tmp / "push.luau"
    subprocess.run([sys.executable, str(ROOT / "tools/studio/push_scripts.py"), str(tmp), str(out),
                    *[f"{k}={v}" for k, v in MINE.items()]], check=True)
    print(s2.run([str(out)]))
    print(s2.server('return "More=" .. tostring(require(game.ReplicatedStorage.Shared.Config).Aura.More)'))


def push_head():
    """The four scripts as they are in git HEAD (when there is no backup)."""
    tmp = Path(subprocess.run(["bash", "-c", "echo $TMPDIR"], capture_output=True, text=True).stdout.strip()) / "a1head"
    shutil.rmtree(tmp, ignore_errors=True)
    for rel in MINE:
        (tmp / rel).parent.mkdir(parents=True, exist_ok=True)
        text = subprocess.run(["git", "-C", str(ROOT), "show", "HEAD:" + rel], capture_output=True, text=True, check=True).stdout
        (tmp / rel).write_text(text, encoding="utf-8")
    out = tmp / "push.luau"
    subprocess.run([sys.executable, str(ROOT / "tools/studio/push_scripts.py"), str(tmp), str(out),
                    *[f"{k}={v}" for k, v in MINE.items()]], check=True)
    print(s2.run([str(out)]))


def restore():
    print(s2.job("""local SS = game:GetService("ServerStorage")
local box = SS:FindFirstChild("ZZA1Backup")
if not box then return "no backup" end
local n = 0
for _, v in box:GetChildren() do
	local at: Instance = game
	for _, part in string.split(v.Name, ".") do
		at = if at == game then game:GetService(part) else at:FindFirstChild(part)
	end
	(at :: any).Source = (v :: any).Source
	n += 1
end
box:Destroy()
local mouse = game:GetService("UserInputService")
task.delay(0.2, function()
	mouse.MouseBehavior = Enum.MouseBehavior.Default
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
end)
return "restored " .. n
"""))


def shot(name):
    path = OUT / (name + ".png")
    path.unlink(missing_ok=True)
    out = s2.run(["shot", str(path)], timeout=60)
    size, end = -1, time.time() + 10
    while time.time() < end:
        now = path.stat().st_size if path.exists() else -1
        if now > 0 and now == size:
            break
        size = now
        time.sleep(0.15)
    else:
        raise SystemExit("no shot: " + out)
    print("shot", path)
    return path


def wear(tier, version):
    """Nothing for a moment, then the tier in that version (so the controller builds it anew)."""
    if tier > 12:
        print(ac.do(f"dial|Look{tier}|{version}", 1))
    print(ac.do("drawn|0", 1.6))


def shots(which):
    print(ac.do("bare|1", 1))
    if "stall" in which:
        print(ac.do("free", 1), ac.do("stall|on", 1.5))
        for tier, version, _ in LOOKS:
            wear(tier, version)
            print(ac.do(f"land|{tier}|14|60", 3.5))
            time.sleep(2.5)
            shot(f"stall-{tier}-{version}")
        print(ac.do("free", 1))
    if "ride" in which:
        for tier, version, _ in LOOKS:
            wear(tier, version)
            print(ac.do(f"ride|{FISH}|{tier}", 6))
            time.sleep(2.5)
            shot(f"ride-{tier}-{version}")
    if "shop" in which:
        print(ac.do("drawn|0", 1), ac.do("free", 1), ac.do("bare|0", 1), ac.do("stall|on", 1.5))
        print(ac.do("shop", 5))
        print(ac.do("scroll|1", 2.5))
        shot("shop")
        print(ac.do("bare|1", 1))


def font(size):
    for f in ("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", "/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf"):
        if Path(f).exists():
            return ImageFont.truetype(f, size)
    return ImageFont.load_default()


def sheet(out, crop):
    """Five columns (12, 13 v1, 13 v2, 14 v1, 14 v2), a row riding and a row at the stall; the shop's cards under them."""
    cw, ch = 560, 400
    pad, head = 16, 70
    rows = [("ride", "Riding a Great White"), ("stall", "Standing at the stall (and a second player)")]
    shop = OUT / "shop.png"
    shop_im = Image.open(shop).convert("RGB").crop(crop) if shop.exists() else None
    shop_h = 0
    width = pad + len(LOOKS) * (cw + pad)
    if shop_im:
        shop_h = int(shop_im.height * (width - 2 * pad) / shop_im.width)
    height = head + len(rows) * (ch + 48 + pad) + (shop_h + 48 + pad if shop_im else 0) + pad
    im = Image.new("RGB", (width, height), (24, 26, 34))
    d = ImageDraw.Draw(im)
    d.text((pad, 18), "Auras 13 Hadal ($120T, x14) and 14 Maelstrom ($400T, x16): two versions each, beside Leviathan",
           font=font(30), fill=(255, 255, 255))
    y = head
    for key, title in rows:
        d.text((pad, y + 6), title, font=font(24), fill=(200, 205, 220))
        y += 40
        for i, (tier, version, label) in enumerate(LOOKS):
            x = pad + i * (cw + pad)
            p = OUT / f"{key}-{tier}-{version}.png"
            if p.exists():
                frame = Image.open(p).convert("RGB").crop(crop)
                # the middle of the view, as wide as the cell's shape
                fw, fh = frame.size
                want = cw / ch
                if fw / fh > want:
                    nw = int(fh * want)
                    frame = frame.crop(((fw - nw) // 2, 0, (fw - nw) // 2 + nw, fh))
                else:
                    nh = int(fw / want)
                    frame = frame.crop((0, (fh - nh) // 2, fw, (fh - nh) // 2 + nh))
                im.paste(frame.resize((cw, ch), Image.LANCZOS), (x, y))
            d.rectangle((x, y + ch - 34, x + cw, y + ch), fill=(0, 0, 0))
            d.text((x + 8, y + ch - 30), label, font=font(20), fill=(255, 255, 255))
        y += ch + pad + 8
    if shop_im:
        d.text((pad, y + 6), "The stall's cards (13 and 14 at the end; their icons are the colour glow until icons are made)",
               font=font(24), fill=(200, 205, 220))
        y += 40
        im.paste(shop_im.resize((width - 2 * pad, shop_h), Image.LANCZOS), (pad, y))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    im.save(out)
    print("sheet", out)


def zoomed(args):
    """One offline tile: the view drawn with the aura, cropped round the aura's middle `zoom` times closer."""
    import numpy as np
    sys.path.insert(0, str(ROOT / "tools/auras"))
    import volume_shots as vs
    folder, scene, view, w, h, zoom = args
    V = vs.render(folder, scene, view, 2.0, 0)
    sh = scene["Shape"]
    px, py, _ = V.project(np.array(sh["At"]) + np.array([0, sh["Height"] * 0.45, 0]))
    full = V.out(V.w, V.h)
    cw = V.w / zoom
    ch = cw * h / w
    x0 = min(max(px - cw / 2, 0), V.w - cw)
    y0 = min(max(py - ch / 2, 0), V.h - ch)
    return full.crop((int(x0), int(y0), int(x0 + cw), int(y0 + ch))).resize((w, h), Image.LANCZOS)


def mock(dump, shots, out):
    """Until Studio can take stills: the same five, drawn offline from the game's own numbers (tools/auras/volume_shots.py:
    a mock of Roblox's particles and Beams over Blender's avatar and fish; tools/auras/volume_dump.luau ... 1 more)."""
    import json
    from concurrent.futures import ProcessPoolExecutor
    scenes = {x["Name"]: x for x in json.load(open(dump))}
    tags = ["12", "13v1", "13v2", "14v1", "14v2"]
    adds = ["two great serpents and a crown of flames",
            "emerald and chartreuse, two-tone serpents", "two serpents coil opposite ways, a double helix",
            "deep gold and platinum, a quicker beat", "all whirls one way, faster, white-hot heads"]
    cw = 400
    rows = [
        ("Standing", "foot{}", "foot_front", 1.0, 520),
        ("Riding a Hammerhead, as another player sees it (close up)", "HammerheadShark{}", "HammerheadShark_other", 2.6, 300),
        ("Riding a Hammerhead, from the rider's own camera (close up)", "HammerheadShark{}own", "HammerheadShark_own", 2.2, 260),
        ("Riding a Livyatan, as another player sees it (close up)", "Livyatan{}", "Livyatan_other", 2.6, 300),
    ]
    jobs = [(shots, scenes[name.format(t)], view, cw, h, zoom) for _, name, view, zoom, h in rows for t in tags]
    with ProcessPoolExecutor(4) as ex:
        tiles = list(ex.map(zoomed, jobs))
    pad, head = 14, 96
    width = pad + len(tags) * (cw + pad)
    height = head + 64 + sum(h + 40 + pad for *_, h in rows)
    im = Image.new("RGB", (width, height), (24, 26, 34))
    d = ImageDraw.Draw(im)
    d.text((pad, 14), "Auras 13 Hadal ($120T, x14) and 14 Maelstrom ($400T, x16): two versions each, beside Leviathan",
           font=font(28), fill=(255, 255, 255))
    d.text((pad, 52), "Offline mock from the game's own numbers (Config.Aura.Small A), not a Studio capture. "
           "All five are the same size; the helix and the whirl are motion a still can't show.",
           font=font(19), fill=(255, 200, 120))
    y = head
    for i, (_, _, label) in enumerate(LOOKS):
        x = pad + i * (cw + pad)
        d.rectangle((x, y, x + cw, y + 56), fill=(0, 0, 0))
        d.text((x + 6, y + 4), label, font=font(19), fill=(255, 255, 255))
        d.text((x + 6, y + 30), adds[i], font=font(15), fill=(190, 195, 210))
    y += 64
    k = 0
    for title, _, _, _, h in rows:
        d.text((pad, y + 6), title, font=font(22), fill=(200, 205, 220))
        y += 40
        for i in range(len(tags)):
            im.paste(tiles[k], (pad + i * (cw + pad), y))
            k += 1
        y += h + pad
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    im.save(out)
    print("mock sheet", out)


if __name__ == "__main__":
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "push":
        backup_and_push()
    elif what == "restore":
        restore()
    elif what == "head":
        push_head()
    elif what == "shots":
        shots(rest or ["stall", "ride", "shop"])
    elif what == "mock":
        mock(rest[0], rest[1], rest[2] if len(rest) > 2 else str(SHEET))
    elif what == "sheet":
        sheet(rest[0] if rest else str(SHEET), ac.CROP if hasattr(ac, "CROP") else (0, 125, 1985, 1210))
