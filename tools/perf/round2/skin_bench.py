#!/usr/bin/env python3
"""Perf round 2, section 5 (docs/perf/round2.md): today's tank fish against the skinned prototype, on the heavy bench.
Hugo's Linux PC, Studio through ~/Projects/studio-runner, the cloud place open in Edit (nothing saved).

  python3 tools/perf/round2/skin_meshes.py            # the meshes, into Studio's content folder (no upload)
  python3 tools/perf/bench.py install && python3 tools/perf/round2/skin_bench.py install
  python3 tools/perf/bench.py play
  python3 tools/perf/bench.py cmd '{"kind":"build"}'  # the heavy lobby (136 tank fish, rigid)
  python3 tools/perf/round2/skin_bench.py census       # parts / joints / bones of the tank fish, rigid then skinned
  python3 tools/perf/round2/skin_bench.py stops        # the five stops, rigid and skinned, alternating, two passes
  python3 tools/perf/round2/skin_bench.py toggles      # rigid / skinned three times at lobby, tanks, hero, awaySea
  python3 tools/perf/round2/skin_bench.py stills       # the bench's stills and three tank cameras, both ways, frozen
  python3 tools/perf/round2/skin_bench.py solo         # close stills of single fish, both ways, three poses
  python3 tools/perf/round2/skin_bench.py swap skin|rigid
  python3 tools/perf/bench.py stop && python3 tools/perf/round2/skin_bench.py remove && python3 tools/perf/bench.py remove
Results in tools/perf/results/round2/skin-*.json, pictures in ~/Pictures/Ride a Fish/perf/round2/.
"""
import json
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
sys.path.insert(0, str(REPO / "tools/perf"))
import bench  # noqa: E402

LABEL = "round2"
PICS = Path.home() / "Pictures/Ride a Fish/perf/round2"
AWAY = [3000, 30, 150, 3000, 20, 700]


def install():
    src = (HERE / "skin_bench.luau").read_text()
    data = json.loads((HERE / "skin_meshes.json").read_text())
    slim = {k: {"bones": v["bones"], "meshes": {m: {"centre": x["centre"], "size": x["size"]}
                                                 for m, x in v["meshes"].items()}} for k, v in data.items()}
    src = src.replace("local DATA = {} -- (filled in by skin_bench.py install)",
                      "local DATA = game:GetService(\"HttpService\"):JSONDecode(" + bench.long_string(json.dumps(slim)) + ")")
    job = bench.SCRATCH / "skin_install.luau"
    job.parent.mkdir(parents=True, exist_ok=True)
    job.write_text(
        f"""local SRC = {bench.long_string(src)}
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, p in {{ SSS, SPS }} do
	local old = p:FindFirstChild("ZZSkinBench")
	if old then old:Destroy() end
end
local s = Instance.new("Script")
s.Name = "ZZSkinBench"
s.Source = SRC
s.Parent = SSS
local l = Instance.new("LocalScript")
l.Name = "ZZSkinBench"
l.Source = SRC
l.Parent = SPS
return #SSS.ZZSkinBench.Source, #SPS.ZZSkinBench.Source
"""
    )
    print("installed (bytes server, client):", bench.runner(str(job)))


def remove():
    print(bench.runner("--code", """
local n = 0
for _, p in { game:GetService("ServerScriptService"), game:GetService("StarterPlayer").StarterPlayerScripts } do
	local old = p:FindFirstChild("ZZSkinBench")
	if old then old:Destroy() n += 1 end
end
return n"""))


def skin_cmd(c: dict, wait=300):
    c.setdefault("id", f"s{int(time.time() * 1000)}")
    code = f"""
local HttpService = game:GetService("HttpService")
local result = game:GetService("ServerStorage"):WaitForChild("ZZSkinBenchResult", 10)
assert(result, "ZZSkinBench is not running in this playtest (skin_bench.py install, then play)")
local cmd = {bench.long_string(json.dumps(c))}
result:SetAttribute("Done", nil)
workspace:SetAttribute("SkinBenchCmd", cmd)
local t0 = os.clock()
while result:GetAttribute("Done") ~= "{c['id']}" do
	if os.clock() - t0 > {wait} then error("no answer") end
	task.wait(0.2)
end
return result.Value"""
    out = bench.runner("--ctx", "server", "--timeout", str(wait + 30), "--code", code, timeout=wait + 30)
    data = json.loads(out.splitlines()[-1])
    if isinstance(data, dict) and data.get("error"):
        raise SystemExit("skin bench error: " + data["error"])
    return data


def server_attr(name, value):
    v = "nil" if value is None else json.dumps(value)
    bench.runner("--ctx", "server", "--code", f'workspace:SetAttribute("{name}", {v}) return true')


def swap(to):
    out = skin_cmd({"kind": "swap", "to": to})
    print("swap", to, json.dumps(out))
    return out


def census():
    out = {"rigid": skin_cmd({"kind": "count"})}
    out["skin"] = swap("skin")
    swap("rigid")
    bench.save(LABEL, "skin-census", out)
    print(json.dumps(out, indent=1))


def stops(reps=2, sample=20):
    """The five stops, rigid and skinned, two passes in alternating order (as round 2's RootStill stops)"""
    for r in range(1, reps + 1):
        for to in (("skin", "rigid") if r % 2 else ("rigid", "skin")):
            print(f"stops, {to}, pass {r}")
            swap(to)
            data = bench.cmd({"kind": "stops", "stops": bench.STOPS, "settle": 5, "sample": sample})
            bench.show(data)
            bench.save(LABEL, f"skin-stops-{to}-{r}", data)
    swap("rigid")


def toggles(sample=12):
    """rigid, skinned, three times, at each camera (awaySea: every tank behind the camera, the control)"""
    for cam in ["lobby", "tanks", "hero", "awaySea"]:
        rows = []
        for rep in range(3):
            for to in ("rigid", "skin"):
                swap(to)
                c = {"kind": "stops", "stops": [cam], "settle": 4, "sample": sample}
                if cam == "awaySea":
                    c["at"] = {"awaySea": AWAY}
                data = bench.cmd(c)
                w = data["client"]["windows"][0]
                e = data["engine"].get(cam, {})
                print(f"  {cam} {to} {rep}: fps {w['fps']:.1f}, CPU {e.get('cpuMsFrame', 0):.1f} ms")
                rows.append({"to": to, "rep": rep, "data": data})
        bench.save(LABEL, f"skin-toggles-{cam}", rows)
    swap("rigid")


# the frozen A/B cameras: round 2's (bench.py AB_LIST) and two close tank views
AB_CAMS = [
    ("lobby", [3000, 170, 90, 3000, 0, -120]),
    ("tanks", [3000, 75, -95, 3000, 8, -192]),
    ("side", [3000, 40, -100, 3117, 10, -96]),
]
POSES = [1, 4, 7]


def diff(a_path, b_path, out_path):
    from PIL import Image, ImageChops

    a, b = Image.open(a_path).convert("RGB"), Image.open(b_path).convert("RGB")
    d = ImageChops.difference(a, b)
    px = d.load()
    w, h = d.size
    changed = sum(1 for y in range(h) for x in range(w) if max(px[x, y]) > 8)
    d.point(lambda v: min(255, v * 8)).save(out_path)
    return {"pixels": w * h, "changed_gt8": changed, "worst": max(max(c) for c in d.getdata())}


def stills(cams=None):
    """Each camera frozen (tank clock held, particles paused and the variants' sparkles off, ring and hero hidden),
    every joint and bone at one key: rigid, skinned, rigid again (the noise floor). Diffs beside the pictures."""
    PICS.mkdir(parents=True, exist_ok=True)
    rows = []
    for name, cf in AB_CAMS:
        if cams and name not in cams:
            continue
        for k in POSES[:2] if name != "tanks" else POSES:
            bench.cmd({"kind": "hold", "cf": cf, "settle": 4, "freeze": True, "tanksOnly": True}, 60)
            server_attr("SkinBenchPose", k)
            paths = {}
            for tag, to in (("rigid", "rigid"), ("skin", "skin"), ("rigid2", "rigid")):
                swap(to)
                time.sleep(4)
                paths[tag] = PICS / f"ab-{name}-k{k}-{tag}.png"
                bench.shot(paths[tag])
            noise = diff(paths["rigid"], paths["rigid2"], PICS / f"ab-{name}-k{k}-diff-noise.png")
            real = diff(paths["rigid"], paths["skin"], PICS / f"ab-{name}-k{k}-diff-skin.png")
            print(f"  {name} key {k}: rigid/rigid {noise['changed_gt8']}, rigid/skin {real['changed_gt8']} "
                  f"of {real['pixels']} (worst {real['worst']})")
            rows.append({"cam": name, "key": k, "noise": noise, "skin": real})
    server_attr("SkinBenchPose", None)
    bench.cmd({"kind": "release"}, 30)
    swap("rigid")
    bench.save(LABEL, "skin-ab", rows)


# close single fish: (kind, variant, size), shot from the side and from front-above, at three keys
SOLO_FISH = [("Megalodon", "", "Big"), ("EmberSerpent", "Rainbow", "Huge"), ("Kraken", "Gold", "Big"),
             ("BlueWhale", "", "Colossal")]
SOLO_AT = [3000, 400, 2000, 0]


def solo(fish=None):
    PICS.mkdir(parents=True, exist_ok=True)
    rows = []
    x, y, z = SOLO_AT[:3]
    for kind, variant, size in SOLO_FISH:
        if fish and kind not in fish:
            continue
        out = skin_cmd({"kind": "solo", "id": kind, "variant": variant, "size": size, "at": SOLO_AT, "which": "rigid"})
        length = float(out["solo"].split()[2])
        d = length * 1.15
        cams = {"side": [x + d, y + 0.15 * d, z, x, y, z], "front": [x - 0.45 * d, y + 0.5 * d, z - 0.8 * d, x, y, z]}
        for cam, cf in cams.items():
            bench.cmd({"kind": "hold", "cf": cf, "settle": 3, "freeze": True, "solo": True}, 60)
            for k in POSES:
                server_attr("SkinBenchPose", k)
                paths = {}
                for tag, which in (("rigid", "rigid"), ("skin", "skin"), ("rigid2", "rigid")):
                    skin_cmd({"kind": "solo", "id": kind, "variant": variant, "size": size, "at": SOLO_AT,
                              "which": which})
                    time.sleep(3)
                    paths[tag] = PICS / f"solo-{kind}-{cam}-k{k}-{tag}.png"
                    bench.shot(paths[tag])
                noise = diff(paths["rigid"], paths["rigid2"], PICS / f"solo-{kind}-{cam}-k{k}-diff-noise.png")
                real = diff(paths["rigid"], paths["skin"], PICS / f"solo-{kind}-{cam}-k{k}-diff-skin.png")
                print(f"  {kind} {cam} key {k}: rigid/rigid {noise['changed_gt8']}, rigid/skin {real['changed_gt8']}"
                      f" (worst {real['worst']})")
                rows.append({"fish": kind, "variant": variant, "size": size, "cam": cam, "key": k, "noise": noise,
                             "skin": real})
    skin_cmd({"kind": "solo", "which": "none"})
    server_attr("SkinBenchPose", None)
    bench.cmd({"kind": "release"}, 30)
    bench.save(LABEL, "skin-solo", rows)


if __name__ == "__main__":
    verb = sys.argv[1] if len(sys.argv) > 1 else ""
    if verb == "install":
        install()
    elif verb == "remove":
        remove()
    elif verb == "swap":
        swap(sys.argv[2])
    elif verb == "census":
        census()
    elif verb == "stops":
        stops()
    elif verb == "toggles":
        toggles()
    elif verb == "stills":
        stills(sys.argv[2].split(",") if len(sys.argv) > 2 else None)
    elif verb == "solo":
        solo(sys.argv[2].split(",") if len(sys.argv) > 2 else None)
    elif verb == "cmd":
        print(json.dumps(skin_cmd(json.loads(sys.argv[2])), indent=1))
    elif verb == "pose":
        server_attr("SkinBenchPose", None if sys.argv[2] == "none" else int(sys.argv[2]))
    else:
        print(__doc__)
