#!/usr/bin/env python3
"""Ride a Fish perf bench driver (tools/perf/README.md). Hugo's Linux PC, Studio through ~/Projects/studio-runner.

  python3 tools/perf/bench.py install          # Edit: put the two ZZPerfBench scripts in the open place
  python3 tools/perf/bench.py play             # start a playtest, wait for the bench to come up
  python3 tools/perf/bench.py suite --label before   # the whole measured run (about 20 minutes), JSON per step
  python3 tools/perf/bench.py shots --prefix before  # the fixed-camera stills
  python3 tools/perf/bench.py report --label before  # markdown tables from the saved JSON
  python3 tools/perf/bench.py stop             # end the playtest
  python3 tools/perf/bench.py remove           # Edit: take the scripts out again, reset mouse and camera
  python3 tools/perf/bench.py cmd '{"kind":"stops","stops":["lobby"],"sample":10}'   # one command by hand
  python3 tools/perf/bench.py ab               # the A/B stills: each camera, the Perf fixes off then on, frozen, diffed

Never save the place with the scripts in (it is the published cloud place): `remove` before anything else.
"""
import argparse
import json
import os
import statistics
import subprocess
import sys
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
RUNNER = Path.home() / "Projects/studio-runner/studio-run.mjs"
RESULTS = HERE / "results"
SHOTS = Path.home() / "Pictures/Ride a Fish/perf"
SCRATCH = Path(os.environ.get("TMPDIR", HERE / ".work"))

STOPS = ["lobby", "tanks", "hero", "glow", "orbit"]
LOBBY_TOGGLES = [
    "tankFish",
    "ringFish",
    "auras",
    "emitters",
    "trails",
    "beams",
    "fishShadows",
    "globalShadows",
    "bloom",
    "textures",
    "lane",
]
GLOW_TOGGLES = ["glowHidden", "glowPlastic", "bloom", "textures"]


def runner(*args, timeout=200):
    p = subprocess.run(
        ["node", str(RUNNER), *args], capture_output=True, text=True, timeout=timeout + 30
    )
    if p.returncode != 0:
        raise SystemExit(f"studio-run {' '.join(args[:3])} failed:\n{p.stdout}\n{p.stderr}")
    return p.stdout.strip()


def status():
    return json.loads(runner("status"))


def long_string(s: str) -> str:
    eq = "=" * 6
    assert f"]{eq}]" not in s
    return f"[{eq}[{s}]{eq}]"


def install():
    src = (HERE / "bench.luau").read_text()
    job = SCRATCH / "perf_install.luau"
    job.parent.mkdir(parents=True, exist_ok=True)
    job.write_text(
        f"""local SRC = {long_string(src)}
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, p in {{ SSS, SPS }} do
	local old = p:FindFirstChild("ZZPerfBench")
	if old then old:Destroy() end
end
local s = Instance.new("Script")
s.Name = "ZZPerfBench"
s.Source = SRC
s.Parent = SSS
local l = Instance.new("LocalScript")
l.Name = "ZZPerfBench"
l.Source = SRC
l.Parent = SPS
return #SSS.ZZPerfBench.Source, #SPS.ZZPerfBench.Source
"""
    )
    print("installed (bytes server, client):", runner(str(job)))


def remove():
    print(
        runner(
            "--code",
            """
local n = 0
for _, p in { game:GetService("ServerScriptService"), game:GetService("StarterPlayer").StarterPlayerScripts,
	game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), workspace } do
	for _, c in p:GetChildren() do
		if c.Name:sub(1, 11) == "ZZPerfBench" then c:Destroy() n += 1 end
	end
end
for _, a in { "PerfBenchCmd", "PerfBenchWindow", "PerfBenchServer" } do workspace:SetAttribute(a, nil) end
task.delay(0.2, function()
	game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
end)
task.wait(0.5)
local left = 0
for _, d in game:GetDescendants() do
	local ok, name = pcall(function() return d.Name end)
	if ok and name:sub(1, 11) == "ZZPerfBench" then left += 1 end
end
return "removed " .. n .. ", left " .. left .. ", mouse " .. game:GetService("UserInputService").MouseBehavior.Name
	.. ", camera " .. workspace.CurrentCamera.CameraType.Name
""",
        )
    )


def play():
    st = status()
    if st["connected"]["server"]:
        raise SystemExit("a playtest is already running (Hugo's?): not driving it")
    runner("play")
    for _ in range(90):
        time.sleep(2)
        if status()["connected"]["server"]:
            break
    else:
        raise SystemExit("no playtest server came up")
    for _ in range(60):
        out = runner("--ctx", "server", "--code", 'return tostring(workspace:GetAttribute("PerfBenchServer"))')
        if out.endswith("true"):
            print("playtest up, bench ready")
            time.sleep(8)  # the client joins and settles
            return
        time.sleep(2)
    raise SystemExit("the bench did not come up in the playtest (installed?)")


def stop():
    runner("stop")
    for _ in range(30):
        time.sleep(2)
        if not status()["connected"]["server"]:
            print("stopped")
            return
    print("stop sent, server still listed")


CLK = os.sysconf("SC_CLK_TCK")


def studio_pid():
    for d in Path("/proc").iterdir():
        if d.name.isdigit():
            try:
                cmdline = (d / "cmdline").read_bytes().split(b"\0")[0].decode(errors="ignore")
            except OSError:
                continue
            if cmdline.endswith("RobloxStudioBeta.exe") and "/versions/" in cmdline:
                return int(d.name)
    raise SystemExit("Studio is not running")


def thread_group(name: str) -> str:
    name = name.strip()
    if name == "Main":
        return "main"
    if name.startswith("dxvk"):
        return "render"  # DXVK's command-stream and submit threads: the D3D11 render calls on the CPU
    if name.startswith("RBX Worker"):
        return "workers"  # physics, parallel Luau, render prep, streaming
    if name == "HttpClient":
        return "http"  # the studio-runner plugins' long polls: the bench's own overhead
    return "other"


class Sampler:
    """Samples Studio's CPU time per thread group, its RSS, and the GPU (nvidia-smi) four times a second."""

    def __init__(self):
        import threading

        self.pid = studio_pid()
        self.rows = []  # (t, {group: cpu seconds}, rss MB, gpu util %, gpu MB)
        self.gpu = (0.0, 0.0, 0.0)
        self.alive = True
        self.smi = subprocess.Popen(
            ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,power.draw", "--format=csv,noheader,nounits", "-lms", "250"],
            stdout=subprocess.PIPE, text=True,
        )
        threading.Thread(target=self._gpu, daemon=True).start()
        threading.Thread(target=self._cpu, daemon=True).start()

    def _gpu(self):
        for line in self.smi.stdout:
            try:
                u, m, w = (float(x) for x in line.split(","))
                self.gpu = (u, m, w)
            except ValueError:
                pass

    def _cpu(self):
        while self.alive:
            t = time.time()
            groups = {}
            for task_dir in Path(f"/proc/{self.pid}/task").iterdir():
                try:
                    comm = (task_dir / "comm").read_text()
                    f = (task_dir / "stat").read_text().rsplit(")", 1)[1].split()
                    ticks = int(f[11]) + int(f[12])
                except (OSError, IndexError, ValueError):
                    continue
                g = thread_group(comm)
                groups[g] = groups.get(g, 0) + ticks / CLK
            rss = 0
            try:
                for line in Path(f"/proc/{self.pid}/status").read_text().splitlines():
                    if line.startswith("VmRSS:"):
                        rss = int(line.split()[1]) / 1024
            except OSError:
                pass
            self.rows.append((t, groups, rss, *self.gpu))
            time.sleep(0.25)

    def stop(self):
        self.alive = False
        self.smi.terminate()

    def window(self, t0: float, t1: float, frames: int):
        """CPU ms a frame per thread group, GPU busy %, RSS over [t0, t1] (seconds since the epoch)."""
        inside = [r for r in self.rows if t0 <= r[0] <= t1]
        before = [r for r in self.rows if r[0] <= t0]
        after = [r for r in self.rows if r[0] >= t1]
        if len(inside) < 2:
            return {}
        a = before[-1] if before else inside[0]
        b = after[0] if after else inside[-1]
        span = b[0] - a[0]
        out = {"gpuUtil": statistics.mean(r[3] for r in inside), "gpuMemMb": statistics.mean(r[4] for r in inside),
               "gpuWatts": statistics.mean(r[5] for r in inside), "rssMb": statistics.mean(r[2] for r in inside)}
        per_frame = 1000 / max(frames / max(t1 - t0, 1e-3), 1e-3)  # ms of wall time a frame
        total = 0
        for g in ("main", "render", "workers", "http", "other"):
            used = b[1].get(g, 0) - a[1].get(g, 0)
            share = used / span  # cores busy
            out[f"cpu_{g}"] = share * per_frame  # CPU ms spent a frame
            total += share
        out["cpuCores"] = total
        out["cpuMsFrame"] = total * per_frame
        # the GPU's busy time a frame, from its load at the frame cap (the clock varies; a guide, not a timer)
        out["gpuMsFrame"] = out["gpuUtil"] / 100 * per_frame
        return out


def cmd(c: dict, wait=900):
    c.setdefault("id", f"c{int(time.time() * 1000)}")
    sampler = Sampler()
    try:
        out = runner(
            "--ctx",
            "server",
            "--timeout",
            str(wait + 30),
            str(HERE / "drive.luau"),
            f"CMD={long_string(json.dumps(c))}",
            f"WAIT={wait}",
            timeout=wait + 30,
        )
    finally:
        sampler.stop()
    client = json.loads(out.splitlines()[-1])
    if isinstance(client, dict) and client.get("error"):
        raise SystemExit(f"bench error: {client['error']}")
    engine = {}
    for w in client.get("windows", []) if isinstance(client, dict) else []:
        if "t0" in w:
            engine[w["label"]] = sampler.window(w["t0"] / 1000, w["t1"] / 1000, w.get("frames", 0))
    return {"client": client, "engine": engine}


def save(label: str, name: str, data):
    d = RESULTS / label
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{name}.json").write_text(json.dumps(data, indent=1))
    print(f"  saved {d / (name + '.json')}")


def line(w, eng):
    e = eng.get(w["label"], {})
    return (
        f"  {w['label']:<20} fps {w.get('fps', 0):5.1f}  1%low {w.get('low1Fps', 0):5.1f}  "
        f"frame {w.get('frameMs', 0):5.2f} ms  "
        f"cpu {e.get('cpuMsFrame', 0):5.1f} (main {e.get('cpu_main', 0):4.1f} render {e.get('cpu_render', 0):4.1f} "
        f"workers {e.get('cpu_workers', 0):4.1f})  gpu {e.get('gpuUtil', 0):3.0f}% {e.get('gpuMsFrame', 0):4.1f} ms  "
        f"lua {w['memory'].get('LuaHeap', 0):.0f}  mem {w['memory']['Total']:.0f} MB  rss {e.get('rssMb', 0):.0f}"
        + (
            f"  tank placed {w['tank'].get('placed', 0)} culled {w['tank'].get('culled', 0)} "
            f"caught {w['tank'].get('caught', 0)} stale {w['tank'].get('stale', 0)}"
            if w.get("tank")
            else ""
        )
    )


def show(data):
    for w in data["client"].get("windows", []):
        print(line(w, data["engine"]))


def suite(label: str, sample: int, repeats: int):
    print("profiler access:", json.dumps(cmd({"kind": "profiler"}, 60)["client"]))
    print("clear + census (empty lobby)")
    cmd({"kind": "clear"}, 60)
    save(label, "census-empty", cmd({"kind": "hold", "at": "lobby"}, 60)["client"])
    print("empty lobby, one pass of the stops")
    data = cmd({"kind": "stops", "stops": STOPS, "settle": 5, "sample": sample})
    show(data)
    save(label, "stops-empty", data)
    print("build the heavy lobby")
    print(" ", cmd({"kind": "build"}, 300)["client"])
    save(label, "census-heavy", cmd({"kind": "hold", "at": "lobby", "settle": 10}, 60)["client"])
    for r in range(1, repeats + 1):
        print(f"heavy lobby, pass {r}")
        data = cmd({"kind": "stops", "stops": STOPS, "settle": 5, "sample": sample})
        show(data)
        save(label, f"stops-heavy-{r}", data)
    toggles(label)


def toggles(label: str, only=None, at_only=None, name_suffix=""):
    # in groups of three: one runner call must end within about 300 s (its HTTP timeout)
    for at, names in (("lobby", LOBBY_TOGGLES), ("glow", GLOW_TOGGLES)):
        if at_only and at != at_only:
            continue
        if only:
            # (a "cfg:Section.Key=value" switch sets the client's Config for the window: bench.luau's cfgToggle)
            names = [n for n in only if n in names or n.startswith("cfg:")]
        print(f"toggles at the {at}")
        merged = {"client": {"windows": []}, "engine": {}}
        for i in range(0, len(names), 3):
            data = cmd({"kind": "toggles", "at": at, "list": names[i : i + 3], "settle": 3, "sample": 12}, 280)
            show(data)
            merged["client"]["windows"] += data["client"]["windows"]
            merged["engine"].update(data["engine"])
        save(label, f"toggles-{at}{name_suffix}", merged)
    cmd({"kind": "release"}, 30)


def shot(path: Path):
    path.parent.mkdir(parents=True, exist_ok=True)
    raw = SCRATCH / "perf_shot_raw.png"
    if raw.exists():
        raw.unlink()
    runner("shot", str(raw))
    last = -1
    for _ in range(40):
        time.sleep(0.5)
        if raw.exists() and raw.stat().st_size > 0 and raw.stat().st_size == last:
            break
        last = raw.stat().st_size if raw.exists() else -1
    from PIL import Image

    im = Image.open(raw).convert("RGB")
    box = viewport_box(im)
    im.crop(box).save(path)
    print(f"  {path} {box}")


def viewport_box(im):
    """The 3D view inside Studio's window (fixed layout on Hugo's PC, a 3440 x 1440 window)."""
    w, h = im.size
    # in a playtest the 3D view is 3023 x 1186 at the window's left (Studio's Explorer and Properties on the right)
    return (2, 181, 3025, 1367) if (w, h) == (3440, 1440) else (0, 0, w, h)


# (name, camera, hero alone); the cameras as CFrame.lookAt(eye, target), the same as bench.luau's SHOTS and STOPS
SHOT_LIST = [
    ("lobby", [3000, 170, 90, 3000, 0, -120], False),
    ("rainbow", [3075, 55, -45, 2950, 22, -100], True),
    ("glow", [2700, -840, 13150, 2900, -920, 13450], False),
    ("tanks", [3000, 75, -95, 3000, 8, -192], False),
]


def shots(prefix: str, only: str | None = None):
    for name, cf, solo in SHOT_LIST:
        if only and name not in only.split(","):
            continue
        info = cmd({"kind": "hold", "cf": cf, "settle": 8, "solo": solo}, 60)
        shot(SHOTS / f"{prefix}-{name}.png")
        save(prefix, f"census-shot-{name}", info["client"])
    cmd({"kind": "release"}, 30)


def lane_camera(s: float, back: float, up: float, ahead: float):
    """A camera over the lane's middle (art/map/greybox/path.json, map coordinates + (3000, 0, 0) = Studio's): `back`
    studs before s along the lane and `up` over it, looking at the middle `ahead` studs after s."""
    data = json.loads((HERE.parent.parent / "art" / "map" / "greybox" / "path.json").read_text())
    path = data["Path"]

    def at(t):
        t = max(0.0, min(t, path[-1][0]))
        for a, b in zip(path, path[1:]):
            if a[0] <= t <= b[0]:
                u = (t - a[0]) / max(b[0] - a[0], 1e-6)
                return [a[i] + (b[i] - a[i]) * u for i in (1, 2, 3)]
        return path[-1][1:4]

    eye, look = at(s - back), at(s + ahead)
    return [eye[0] + 3000, eye[1] + up, eye[2], look[0] + 3000, look[1], look[2]]


# (perf round 3, docs/perf/round3.md) the streaming stills: one camera each, the same before and after. The player's
# streaming is focused on the camera's eye (bench.luau "focus"), as a player standing there would be.
STREAM_SHOTS = [
    # the lobby: from the dock's gate down the lane, a player's eye height over the hub floor
    ("lobby", [3000, 40, -60, 3000, -40, 1400]),
    # mid-dive: the Twilight, over the lane
    ("mid", None, (11500, 300, 60, 900)),
    # the lane's end: the Underworld, looking down its last stretch
    ("end", None, (22300, 300, 60, 900)),
]


def streamshots(prefix: str, only: str | None = None, settle: int = 12):
    for row in STREAM_SHOTS:
        name, cf = row[0], row[1]
        if only and name not in only.split(","):
            continue
        if cf is None:
            cf = lane_camera(*row[2])
        focus = cf[0:3]
        info = cmd({"kind": "hold", "cf": cf, "settle": settle, "focus": focus}, 90)
        shot(SHOTS / f"{prefix}-stream-{name}.png")
        save(prefix, f"census-stream-{name}", info["client"])
    cmd({"kind": "release"}, 30)


# The Config.Perf switches the A/B stills turn off and on (bench.luau's cfgToggle syntax)
PERF_OFF = "cfg:Perf.TankOnePass=0;Perf.TankBulk=0;Perf.TankCull=0"
PERF_ON = "cfg:Perf.TankOnePass=1;Perf.TankBulk=1;Perf.TankCull=1"
AB_LIST = [s for s in SHOT_LIST if s[0] in ("lobby", "tanks")] + [
    # looking away from most tanks, so the cull leaves many out and the catch-up has work: the east tanks at the edge
    ("side", [3000, 40, -100, 3117, 10, -96], False),
]


def ab():
    """Each camera shot twice in one frozen scene (tank clock held, particles paused, ring and hero hidden): with the
    Perf fixes off, then on. Any pixel that differs is a real change. Diff images and numbers in SHOTS/ab-*."""
    from PIL import Image, ImageChops

    rows = []
    for name, cf, _solo in AB_LIST:
        pair = []
        for state, cfg in (("off", PERF_OFF), ("on", PERF_ON)):
            cmd({"kind": "hold", "cf": cf, "settle": 6, "freeze": True, "tanksOnly": True, "cfg": cfg}, 60)
            path = SHOTS / f"ab-{name}-{state}.png"
            shot(path)
            pair.append(Image.open(path).convert("RGB"))
        diff = ImageChops.difference(pair[0], pair[1])
        px = diff.load()
        w, h = diff.size
        changed = sum(1 for y in range(0, h) for x in range(0, w) if max(px[x, y]) > 8)
        worst = max(max(c) for c in diff.getdata())
        diff.point(lambda v: min(255, v * 8)).save(SHOTS / f"ab-{name}-diff.png")
        rows.append({"shot": name, "pixels": w * h, "changed_gt8": changed, "worst": worst})
        print(f"  ab {name}: {changed} of {w * h} pixels differ by more than 8 (worst {worst})")
    cmd({"kind": "release"}, 30)
    save("after", "ab", rows)


def report(label: str):
    d = RESULTS / label

    def load(n):
        p = d / f"{n}.json"
        return json.loads(p.read_text()) if p.exists() else None

    heavy = [x for x in (load(f"stops-heavy-{r}") for r in range(1, 6)) if x]
    empty = load("stops-empty")
    print(f"### Stops ({label}): median of {len(heavy)} heavy passes; the empty lobby once\n")
    print("| Stop | Scene | FPS | 1% low | p99 frame ms | CPU ms/frame | main | render | workers | GPU % | GPU ms/frame | Lua heap MB | Client mem MB | Studio RSS MB |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for stop_name in STOPS:
        for scene, runs in (("empty", [empty] if empty else []), ("heavy", heavy)):
            ws = [
                (w, r["engine"].get(stop_name, {}))
                for r in runs
                for w in r["client"]["windows"]
                if w["label"] == stop_name
            ]
            if not ws:
                continue

            def med(f):
                return statistics.median(f(w, e) for w, e in ws)

            print(
                f"| {stop_name} | {scene} | {med(lambda w, e: w['fps']):.1f} | {med(lambda w, e: w['low1Fps']):.1f} | "
                f"{med(lambda w, e: w['p99Ms']):.1f} | {med(lambda w, e: e.get('cpuMsFrame', 0)):.1f} | "
                f"{med(lambda w, e: e.get('cpu_main', 0)):.1f} | {med(lambda w, e: e.get('cpu_render', 0)):.1f} | "
                f"{med(lambda w, e: e.get('cpu_workers', 0)):.1f} | {med(lambda w, e: e.get('gpuUtil', 0)):.0f} | "
                f"{med(lambda w, e: e.get('gpuMsFrame', 0)):.1f} | {med(lambda w, e: w['memory'].get('LuaHeap', 0)):.0f} | "
                f"{med(lambda w, e: w['memory']['Total']):.0f} | {med(lambda w, e: e.get('rssMb', 0)):.0f} |"
            )
    for name in ("toggles-lobby", "toggles-lobby-2", "toggles-glow"):
        t = load(name)
        if not t:
            continue
        print(f"\n### {name}: each switch on, then off (12 s each after 3 s to settle)\n")
        print("| Switched off | 1% low FPS on -> off | p99 ms on -> off | CPU ms on -> off | main ms on -> off | GPU % on -> off | Lua heap MB on -> off |")
        print("|---|---|---|---|---|---|---|")
        ws = {w["label"]: w for w in t["client"]["windows"]}
        eng = t["engine"]
        for key in [k[:-3] for k in ws if k.endswith(":on")]:
            on, off = ws[key + ":on"], ws[key + ":off"]
            eon, eoff = eng.get(key + ":on", {}), eng.get(key + ":off", {})
            print(
                f"| {key} | {on['low1Fps']:.1f} -> {off['low1Fps']:.1f} | {on['p99Ms']:.1f} -> {off['p99Ms']:.1f} | "
                f"{eon.get('cpuMsFrame', 0):.1f} -> {eoff.get('cpuMsFrame', 0):.1f} | "
                f"{eon.get('cpu_main', 0):.1f} -> {eoff.get('cpu_main', 0):.1f} | "
                f"{eon.get('gpuUtil', 0):.0f} -> {eoff.get('gpuUtil', 0):.0f} | "
                f"{on['memory'].get('LuaHeap', 0):.0f} -> {off['memory'].get('LuaHeap', 0):.0f} |"
            )


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("verb", choices=["install", "remove", "play", "stop", "suite", "toggles", "shots", "report", "cmd", "ab", "streamshots"])
    ap.add_argument("arg", nargs="?")
    ap.add_argument("--label", default="before")
    ap.add_argument("--prefix", default="before")
    ap.add_argument("--sample", type=int, default=30)
    ap.add_argument("--repeats", type=int, default=3)
    ap.add_argument("--only", help="toggles: a comma list of switches; shots: a comma list of shots")
    ap.add_argument("--at", help="toggles: lobby or glow only")
    ap.add_argument("--suffix", default="", help="toggles: saved as toggles-<at><suffix>.json")
    a = ap.parse_args()
    if a.verb == "install":
        install()
    elif a.verb == "remove":
        remove()
    elif a.verb == "play":
        play()
    elif a.verb == "stop":
        stop()
    elif a.verb == "suite":
        suite(a.label, a.sample, a.repeats)
    elif a.verb == "toggles":
        toggles(a.label, a.only.split(",") if a.only else None, a.at, a.suffix)
    elif a.verb == "shots":
        shots(a.prefix, a.only)
    elif a.verb == "report":
        report(a.label)
    elif a.verb == "ab":
        ab()
    elif a.verb == "streamshots":
        streamshots(a.prefix, a.only)
    elif a.verb == "cmd":
        data = cmd(json.loads(a.arg))
        if data["client"].get("windows"):
            show(data)
        print(json.dumps(data, indent=1)[:4000])


if __name__ == "__main__":
    sys.exit(main())
