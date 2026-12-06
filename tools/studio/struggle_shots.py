"""Stills of one fish's red-zone struggle (NULLROOM f2, 2026-12-06): rides FISH in a playtest with no-fail on and the
meter at 2, so the fish is too strong and stays angry (the red pulse, its AngryStyles struggle) without a fail; takes
N stills a second apart, then puts every switch back, stops and removes the scripts.
    python tools/studio/struggle_shots.py FISH [N]     (from Edit, no playtest running; Studio free)
Stills: work/struggle/<FISH>_<i>.png (the game view, cropped as fail_capture.py crops). Also prints the client's
errors seen during the ride (the check's own LocalScript collects them).
"""
import sys
import time
from pathlib import Path

from PIL import Image

import fail_eat_check as E

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "work/struggle"
OUT.mkdir(parents=True, exist_ok=True)
CROP = (4, 178, 1984, 1205)


def main():
    fish = sys.argv[1]
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 3
    if E.playing():
        raise SystemExit("a playtest is running: stop it first")
    print("install:", E.install())
    try:
        print("play:", E.play(True))
        end = time.time() + 90
        while time.time() < end and not E.playing():
            time.sleep(1)
        time.sleep(6)
        end = time.time() + 60
        while time.time() < end and "FEReady" not in E.server(
                "return game:GetService('ReplicatedStorage'):GetAttribute('FEReady') and 'FEReady' or 'no'"):
            time.sleep(1)
        print(E.cmd(f"ride|{fish}|deep", 1.0))
        print("state:", E.wait_state({"Riding"}, 40))
        time.sleep(2)
        print(E.cmd("nofail|1|2", 0.5))
        time.sleep(4)
        for i in range(n):
            got = E.capture(OUT / f"_{fish}_{i}.png")
            if got:
                img = Image.open(got).convert("RGB")
                if img.width >= CROP[2]:
                    img = img.crop(CROP)
                dest = OUT / f"{fish}_{i}.png"
                img.save(dest)
                got.unlink(missing_ok=True)
                print("still:", dest)
            time.sleep(1)
        meta = E.js(E.do("meta", 0.6)) or {}
        print("client errors:", meta.get("Errors"))
    finally:
        print("restore:", E.restore())
        print("stop:", E.play(False))
        time.sleep(3)
        print("remove:", E.install(remove=True))


if __name__ == "__main__":
    main()
