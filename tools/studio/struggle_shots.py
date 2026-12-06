"""Stills of one fish's red-zone struggle (NULLROOM f2, 2026-12-06): rides FISH in a playtest with a big test meter and
endless air (AdminEndlessAir: no strain, no drain, no fail), takes two calm frames, then forces the fish angry with the game's Studio switch Config.Angry.Test
(0.8 of the way through the red: the red pulse and its AngryStyles struggle) and takes the rest, about a second apart; then puts every switch back, stops and removes the scripts.
    python tools/studio/struggle_shots.py FISH [N]     (from Edit, no playtest running; Studio free; N: angry frames, 10)
Stills: work/struggle/<FISH>_<i>.png (N from the seat on, cropped to the game view) and <FISH>_struggle.gif; also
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
ANGRY = 0.8
AIR = "for _, p in game:GetService('Players'):GetPlayers() do p:SetAttribute('AdminEndlessAir', {}) end return 'air ok'"
# the helper: sets Config.Angry.Test from a workspace attribute, on the server (RideService marks the fish angry, and
# slows it) and on the client (AngryController's pulse), each a script in the game's own module cache (a runner job
# gets another copy)
HELPER = r'''local sps = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local old = sps:FindFirstChild("ZZStruggleTest")
if old then old:Destroy() end
local c = Instance.new("LocalScript")
c.Name = "ZZStruggleTest"
c.Source = [==[
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
workspace:GetAttributeChangedSignal("ZZAngryTest"):Connect(function()
	Config.Angry.Test = tonumber(workspace:GetAttribute("ZZAngryTest")) or 0
end)
]==]
c.Parent = sps
local sss = game:GetService("ServerScriptService")
old = sss:FindFirstChild("ZZStruggleTest")
if old then old:Destroy() end
local s = Instance.new("Script")
s.Name = "ZZStruggleTest"
s.Source = c.Source
s.Parent = sss
return "helper in"'''
UNHELPER = r'''for _, at in { game:GetService("StarterPlayer").StarterPlayerScripts, game:GetService("ServerScriptService") } do
	local old = at:FindFirstChild("ZZStruggleTest")
	if old then old:Destroy() end
end
return "helper out"'''


def main():
    fish = sys.argv[1]
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 10
    if E.playing():
        raise SystemExit("a playtest is running: stop it first")
    print("install:", E.install())
    print("helper:", E.edit(HELPER))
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
        # a meter big enough that the ride never strains (the ride verb lifts it to twice the fish's need), and the
        # struggle forced by the game's own Studio switch, Config.Angry.Test (client), through the helper LocalScript
        # (no-fail does not do it: a fish far over the meter lets you go, State Free)
        print(E.setw(TestMaxOxygen=10000000))
        # endless air for this rider (the admin switch, server-set): an angry fish drains the meter, and without it
        # the forced struggle drowns you at once (Config.Angry.Test is for the sandbox's endless air)
        print(E.server(AIR.format("true")))
        print(E.cmd(f"ride|{fish}|deep", 1.0))
        print("state:", E.wait_state({"Riding"}, 40))
        time.sleep(1.5)
        frames = []

        def shot(i):
            got = E.capture(OUT / f"_{fish}_{i:02d}.png")
            if got:
                img = Image.open(got).convert("RGB")
                if img.width >= CROP[2]:
                    img = img.crop(CROP)
                dest = OUT / f"{fish}_{i:02d}.png"
                img.save(dest)
                got.unlink(missing_ok=True)
                frames.append(img)
                print("still:", dest)

        # two calm frames, then angry (as if the meter were ANGRY of the way through its red part)
        for i in range(n):
            if i == 2:
                print(E.setw(ZZAngryTest=ANGRY))
                time.sleep(0.3)
            shot(i)
            print("  state:", E.cmd("state", 0.2))
        meta = E.js(E.do("meta", 0.6)) or {}
        print("client errors:", meta.get("Errors"))
        if frames:
            small = [f.resize((560, int(f.height * 560 / f.width)), Image.LANCZOS).quantize(colors=128) for f in frames]
            gif = OUT / f"{fish}_struggle.gif"
            small[0].save(gif, save_all=True, append_images=small[1:], duration=[450] * (len(small) - 1) + [1200],
                          loop=0)
            print("gif:", gif)
    finally:
        print("angry off:", E.setw(ZZAngryTest=None), E.server(AIR.format("nil")))
        print("restore:", E.restore())
        print("stop:", E.play(False))
        time.sleep(3)
        print("remove:", E.install(remove=True), E.edit(UNHELPER))


if __name__ == "__main__":
    main()
