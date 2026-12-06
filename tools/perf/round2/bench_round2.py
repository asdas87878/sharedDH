#!/usr/bin/env python3
"""Perf round 2 (docs/perf/round2.md): Config.Perf.TankRootStill 0 against 1, on top of tools/perf/bench.py's
cmd/save/shot. Hugo's Linux PC, Studio through ~/Projects/studio-runner, the cloud place open in Edit.

  python3 tools/perf/bench.py install && python3 tools/perf/bench.py play
  python3 tools/perf/bench.py cmd '{"kind":"build"}'           # the heavy lobby (136 tank fish)
  python3 tools/perf/round2/bench_round2.py census              # the live count of the tank fish, by size tier
  python3 tools/perf/round2/bench_round2.py stops toggles cut   # the stops (0/1 alternating), toggles, catch-up cut
  python3 tools/perf/round2/bench_round2.py ab2                 # the frozen pixel A/B with the Roots displaced: in a
      # FRESH playtest with TankRootStill 1 in the place's Config, after the build and a minute or more of swimming
  python3 tools/perf/bench.py stop && python3 tools/perf/bench.py remove
(`ab` is the first, empty A/B, kept as a record: it ran after a pass with 0, so every Root already sat on its lap.)
Results in tools/perf/results/round2/, pictures in ~/Pictures/Ride a Fish/perf/r2-ab*.

The kind census (section 1) is two Edit-mode jobs:
  node ~/Projects/studio-runner/studio-run.mjs tools/perf/round2/census_kinds.luau   # parts / segments / welds a kind
  node ~/Projects/studio-runner/studio-run.mjs tools/perf/round2/census_welds.luau   # what the welded pieces are
"""
import json
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "tools/perf"))
import bench  # noqa: E402

LABEL = "round2"
STILL = {v: f"cfg:Perf.TankRootStill={v}" for v in (0, 1)}
AWAY = [3000, 30, 150, 3000, 20, 700]


def mem():
    for l in open("/proc/meminfo"):
        if l.startswith("MemAvailable"):
            return int(l.split()[1]) // 1024


def census():
    code = r'''
local f = workspace:FindFirstChild("ZZPerfBench")
local tanks = f and f:FindFirstChild("Tanks")
if not tanks then return "no tanks" end
local by = {}
local all = {fish = 0, parts = 0, motors = 0, welds = 0, rootMotors = 0}
for _, m in tanks:GetDescendants() do
	if m:IsA("Model") and m.PrimaryPart and m:GetAttribute("FishType") then
		local tier = tostring(m:GetAttribute("SizeTier") or "?")
		local t = by[tier] or {fish = 0, parts = 0, motors = 0, welds = 0}
		by[tier] = t
		local p, mo, w, rm = 0, 0, 0, 0
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then p += 1
			elseif d:IsA("Motor6D") then mo += 1; if d.Part0 == m.PrimaryPart then rm += 1 end
			elseif d:IsA("WeldConstraint") or d:IsA("Weld") then w += 1 end
		end
		t.fish += 1; t.parts += p; t.motors += mo; t.welds += w
		all.fish += 1; all.parts += p; all.motors += mo; all.welds += w; all.rootMotors += rm
	end
end
return game:GetService("HttpService"):JSONEncode({all = all, by = by})
'''
    out = bench.runner("--ctx", "server", "--code", code)
    data = json.loads(out.splitlines()[-1])
    bench.save(LABEL, "census-tankfish", data)
    print(json.dumps(data, indent=1))


def hold_still(v, at="lobby", settle=5):
    return bench.cmd({"kind": "hold", "at": at, "settle": settle, "cfg": STILL[v]}, 60)


def stops(reps=2, sample=20):
    for r in range(1, reps + 1):
        for v in ((1, 0) if r % 2 else (0, 1)):
            print(f"stops, RootStill {v}, pass {r} (avail {mem()} MB)")
            hold_still(v)
            data = bench.cmd({"kind": "stops", "stops": bench.STOPS, "settle": 5, "sample": sample})
            bench.show(data)
            bench.save(LABEL, f"stops-still{v}-{r}", data)


def toggles():
    hold_still(0)
    cams = [("lobby", "lobby"), ("tanks", "tanks"), ("hero", "hero"), ("awaySea", AWAY)]
    for name, at in cams:
        print(f"toggles RootStill 0 -> 1 at {name} (avail {mem()} MB)")
        data = bench.cmd(
            {"kind": "toggles", "at": at, "list": [STILL[1]] * 3, "settle": 3, "sample": 12}, 280
        )
        bench.show(data)
        bench.save(LABEL, f"toggles-{name}", data)


def cut():
    # the catch-up: tanks wholly behind the camera, then straight to the tanks (RootStill 1)
    for v in (1, 0):
        hold_still(v, at="lobby", settle=3)
        data = bench.cmd(
            {
                "kind": "stops",
                "stops": ["awaySea", "tanks", "awaySea", "lobby"],
                "at": {"awaySea": AWAY},
                "settle": 3,
                "sample": 8,
            }
        )
        print(f"cut, RootStill {v}")
        bench.show(data)
        bench.save(LABEL, f"cut-still{v}", data)


def ab():
    from PIL import Image, ImageChops

    rows = []
    shots = bench.SHOTS
    for name, cf, _solo in bench.AB_LIST:
        imgs = {}
        for state, v in (("still0", 0), ("still1", 1), ("still1b", 1)):
            bench.cmd({"kind": "hold", "cf": cf, "settle": 6, "freeze": True, "tanksOnly": True, "cfg": STILL[v]}, 60)
            path = shots / f"r2-ab-{name}-{state}.png"
            bench.shot(path)
            imgs[state] = Image.open(path).convert("RGB")
        for a, b in (("still0", "still1"), ("still1", "still1b")):
            diff = ImageChops.difference(imgs[a], imgs[b])
            data = diff.getdata()
            changed = sum(1 for c in data if max(c) > 8)
            worst = max(max(c) for c in data)
            diff.point(lambda x: min(255, x * 8)).save(shots / f"r2-ab-{name}-{a}-vs-{b}.png")
            rows.append({"shot": name, "a": a, "b": b, "pixels": len(data), "changed_gt8": changed, "worst": worst})
            print(f"  ab {name} {a} vs {b}: {changed} of {len(data)} pixels differ by more than 8 (worst {worst})")
    bench.cmd({"kind": "release"}, 30)
    bench.save(LABEL, "ab", rows)

DIST = r'''
-- fix the tank clock (TankLap's Studio "TankClock", replicated to the client) and measure, for every bench tank fish,
-- how far its Root (the server's copy: with TankRootStill 1 from the start the client never moves it, unless it was
-- culled and unfolded in place) is from where its lap puts it at that time
local T = workspace:GetServerTimeNow()
workspace:SetAttribute("TankClock", T)
local Config = require(game.ReplicatedStorage.Shared.Config)
local f = workspace:FindFirstChild("ZZPerfBench")
local tanks = f and f:FindFirstChild("Tanks")
local ds, n, sum, max = {}, 0, 0, 0
for _, m in tanks:GetDescendants() do
	if m:IsA("Model") and m.PrimaryPart and m:GetAttribute("FishType") then
		local centre, reach = m:GetAttribute("TankCentre"), m:GetAttribute("TankReach")
		local phase, pace = m:GetAttribute("TankPhase"), m:GetAttribute("TankPace")
		if typeof(centre) == "Vector3" then
			local kind = Config.FishById[tostring(m:GetAttribute("FishType"))]
			local long = if kind then kind.Size.Z * Config.sizeScale(Config.sizeTierOf(m), kind) else 0
			pace *= math.min(1, math.max((reach.X + reach.Z) / 2, 1) / math.max(long / 2, 1))
			local angle = phase + T * pace
			local at = centre + Vector3.new(math.cos(angle) * reach.X, math.sin(T * 0.6 + phase) * reach.Y, math.sin(angle) * reach.Z)
			local d = (m.PrimaryPart.Position - at).Magnitude
			n += 1; sum += d; max = math.max(max, d)
			table.insert(ds, d)
		end
	end
end
table.sort(ds)
return game:GetService("HttpService"):JSONEncode({ T = T, fish = n, mean = sum / math.max(n, 1), median = ds[math.ceil(#ds / 2)], min = ds[1], max = max })
'''


def ab2():
    """The A/B with the Roots displaced: played with TankRootStill 1 from the start, so the Roots stay where the
    server built them while the laps move on. Every camera is shot with 1 twice first (the noise floor), and only then
    with 0 (which unfolds every fish in place, after which a 1 would be trivial again)."""
    from PIL import Image, ImageChops

    out = bench.runner("--ctx", "server", "--code", DIST)
    dist = json.loads(out.splitlines()[-1])
    print("Root to lap at the frozen time:", dist)
    shots = bench.SHOTS
    plan = [(n, cf, st, v) for st, v in (("still1", 1), ("still1b", 1)) for n, cf, _ in bench.AB_LIST]
    plan += [(n, cf, "still0", 0) for n, cf, _ in bench.AB_LIST]
    for name, cf, state, v in plan:
        bench.cmd({"kind": "hold", "cf": cf, "settle": 6, "freeze": True, "tanksOnly": True, "cfg": STILL[v]}, 60)
        bench.shot(shots / f"r2-ab2-{name}-{state}.png")
    rows = [{"rootToLap": dist}]
    for name, _cf, _ in bench.AB_LIST:
        imgs = {st: Image.open(shots / f"r2-ab2-{name}-{st}.png").convert("RGB") for st in ("still0", "still1", "still1b")}
        for a, b in (("still1", "still1b"), ("still1", "still0")):
            diff = ImageChops.difference(imgs[a], imgs[b])
            data = list(diff.getdata())
            w, h = diff.size
            changed = sum(1 for c in data if max(c) > 8)
            # the HUD (the Shop button's pulsing ring) sits left, x < 400, y 300-1000
            hud = sum(1 for i, c in enumerate(data) if max(c) > 8 and (i % w) < 400 and 300 < (i // w) < 1000)
            worst = max(max(c) for c in data)
            diff.point(lambda x: min(255, x * 8)).save(shots / f"r2-ab2-{name}-{a}-vs-{b}.png")
            rows.append({"shot": name, "a": a, "b": b, "pixels": len(data), "changed_gt8": changed, "hud": hud, "worst": worst})
            print(f"  ab2 {name} {a} vs {b}: {changed} of {len(data)} differ by more than 8 ({hud} in the HUD), worst {worst}")
    bench.cmd({"kind": "release"}, 30)
    bench.save(LABEL, "ab-displaced", rows)


if __name__ == "__main__":
    for step in sys.argv[1:]:
        {"census": census, "stops": stops, "toggles": toggles, "cut": cut, "ab": ab, "ab2": ab2}[step]()
        print(f"== {step} done (avail {mem()} MB)")
