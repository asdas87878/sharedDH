"""The Underworld end portal's three options: stills, short clips and the options sheet, from Studio (NULLROOM p1,
2026-12-06; docs/design/portal.md). Needs Studio open in Edit with the studio-runner plugin, and no playtest.

    python tools/map/portal_shots.py capture A B C   (each: build it, the Underworld's look and the rider's approach
                                                      camera, one still, then a 5 s clip held frame by frame)
    python tools/map/portal_shots.py sheet           (the options sheet from the stills)
    python tools/map/portal_shots.py off             (Lighting and the camera put back, Workspace.PortalTest removed)

The clips are held frame by frame (the clock set for each frame, then one shot, about 2 s a frame), as
tools/studio/fail_capture.py does; each frame runs its last 0.4 s on the real clock first so the trails draw.
The camera rides in from 720 to 380 studs out over the clip. Particles and beam pictures run on their own clock,
so they move a little faster in the clip than in the game.
Out: ~/Pictures/Ride a Fish/portal/ (portal-<X>.png, portal-<X>.gif, portal-options.png, info.json).
"""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")
OUT = Path.home() / "Pictures/Ride a Fish/portal"
FRAMES = Path(os.environ.get("TMPDIR") or ROOT / "work") / "portal_frames"
CROP = (790, 260, 1880, 1090)  # the game view inside the Studio window's shot (2400 x 1280), without the panels
NAMES = {"A": "Whirlpool ring", "B": "Coral and bone arch", "C": "Kelp tunnel"}
FPS, SECONDS = 12, 5


def job(*args, timeout=180):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    if r.returncode != 0:
        raise SystemExit(f"studio job failed: {args}\n{r.stdout}\n{r.stderr}")
    return r.stdout.strip()


def luau(name, **params):
    return job(str(ROOT / "tools/map" / name), *[f"{k}={v}" for k, v in params.items()])


def shot(out: Path):
    raw = FRAMES / "raw.png"
    raw.unlink(missing_ok=True)
    job("shot", str(raw))
    last = -1
    for _ in range(60):  # (shot returns before the file is written)
        size = raw.stat().st_size if raw.exists() else 0
        if size > 1000 and size == last:
            break
        last = size
        time.sleep(0.15)
    Image.open(raw).convert("RGB").crop(CROP).save(out)


def capture(option: str):
    FRAMES.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    if (OUT / f"portal-{option}.gif").exists():
        return
    info = luau("portal_options.luau", OPTION=f'"{option}"')
    print(info)
    if not (OUT / f"portal-{option}.png").exists():
        luau("portal_look.luau", MODE='"on"', BACK=600, UP=85)
        time.sleep(6)
        luau("portal_animate.luau", T=2.0, PREROLL=0.4)
        shot(OUT / f"portal-{option}.png")
    n = FPS * SECONDS
    paths = []
    first = True
    for k in range(n):
        p = FRAMES / f"{option}_{k:03d}.png"
        paths.append(p)
        if p.exists():  # (a capture cut short goes on where it stopped: a frame depends only on its time)
            continue
        u = k / (n - 1)
        luau("portal_look.luau", MODE='"on"', BACK=round(720 - 340 * u), UP=round(95 - 25 * u))
        if k == 0 or not (FRAMES / f"{option}_{k - 1:03d}.png").exists() or k == len(paths) - 1 and first:
            time.sleep(4)
        first = False
        luau("portal_animate.luau", T=round(k / FPS, 3), PREROLL=0.4)
        shot(p)
    frames = [Image.open(p).resize((640, 487), Image.LANCZOS) for p in paths]
    frames[0].save(OUT / f"portal-{option}.gif", save_all=True, append_images=frames[1:], duration=round(1000 / FPS), loop=0, optimize=True)
    store = OUT / "info.json"
    data = json.loads(store.read_text()) if store.exists() else {}
    data[option] = info
    store.write_text(json.dumps(data, indent=1))
    for p in paths:
        p.unlink()


def sheet():
    data = json.loads((OUT / "info.json").read_text())
    bold = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans-Bold.ttf", 30)
    font = ImageFont.truetype("/usr/share/fonts/TTF/DejaVuSans.ttf", 19)
    w, h, pad = 760, 579, 24
    opts = [o for o in "ABC" if (OUT / f"portal-{o}.png").exists()]
    canvas = Image.new("RGB", (pad + len(opts) * (w + pad), 96 + h + 110), (20, 16, 40))
    d = ImageDraw.Draw(canvas)
    d.text((pad, 22), "Underworld end portal: three options, from the rider's approach (Studio, the Underworld's fog; clips beside this sheet)", font=bold, fill=(240, 236, 255))
    for i, o in enumerate(opts):
        x = pad + i * (w + pad)
        canvas.paste(Image.open(OUT / f"portal-{o}.png").resize((w, h), Image.LANCZOS), (x, 80))
        d.text((x, 80 + h + 14), f"{o}  {NAMES[o]}", font=bold, fill=(255, 214, 120))
        line = data.get(o, "")
        counts = line.split("; parts ")[-1] if "; parts " in line else ""
        d.text((x, 80 + h + 56), "parts " + counts, font=font, fill=(200, 196, 230))
    canvas.save(OUT / "portal-options.png")
    print(OUT / "portal-options.png")


if __name__ == "__main__":
    verb = sys.argv[1] if len(sys.argv) > 1 else ""
    if verb == "capture":
        FRAMES.mkdir(parents=True, exist_ok=True)
        lock = FRAMES / "capture.pid"  # (one capture at a time: two would fight over Studio's camera)
        if lock.exists():
            try:
                os.kill(int(lock.read_text()), 0)
                raise SystemExit(f"a capture is already running (pid {lock.read_text()})")
            except (ProcessLookupError, ValueError):
                pass
        lock.write_text(str(os.getpid()))
        for o in sys.argv[2:] or ["A", "B", "C"]:
            capture(o)
    elif verb == "sheet":
        sheet()
    elif verb == "off":
        print(luau("portal_look.luau", MODE='"off"'))
    else:
        print(__doc__)
