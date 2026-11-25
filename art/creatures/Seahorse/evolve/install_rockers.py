"""Puts the evolved rockers (levels 2 to 12) into the open Studio place, as tiers/install_tiers.py does for level 1 and the old
levels: local mesh files (rbxasset://ridefish/Rocker<n>/<Part>.mesh, nothing uploaded; a folder of their own, so the old levels'
files, and the meshes uploaded under Trainer<n>/, are never mistaken for these) and ReplicatedStorage.TrainerModels.T<n> over the
old one. Attributes as install_tiers.py's (Level, Title, Foot, StandTop, SpringAt, SeatAt, in the export's studs) and, in the
hub's studs, the level's own numbers, which TrainService and TrainerController read (RideStyles.trainer): Rocker (true),
SpringLength, CoilRadius, CoilWire, Swing, Pad (half its side), Side, Top, Ahead, Behind.

usage: python art/creatures/Seahorse/evolve/install_rockers.py [runner|<studio_id>] [--files-only] [--only 2,12]
  (build_evolve.py first; level 1 is tiers/install_tiers.py --only 1). Back to the old levels: tiers/install_tiers.py.
"""
import json
import os
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "tiers"))
import install_tiers as old  # noqa: E402  (it puts tools/creatures on the path)
import glb_meshes  # noqa: E402
import local_meshes  # noqa: E402
import rbxmesh  # noqa: E402

U = old.U
LEVELS = range(2, 13)


def rows_file():
    return json.load(open(os.path.join(HERE, "game", "rockers.json"), encoding="utf-8"))


def row_of(n, rows):
    row = rows[str(n)]
    stem = os.path.join(HERE, "game", f"T{n}", row["name"])
    info = json.load(open(stem + ".mesh.json", encoding="utf-8"))
    parts = [p for p in glb_meshes.parts(stem + ".glb") if p["triangles"]]
    glow, toy_names = set(info["glowParts"]), set(row["toyParts"])
    pivots = {p["name"]: p["pivot"] for p in info["parts"]}
    keep = {tuple(round(v * 255) for v in old.hexrgb(c)) for name, c in info["paletteCells"].items()
            if name.rstrip("+-") in row["keep"]}
    toy = [p for p in parts if p["name"] in toy_names]
    zlo = min(p["origin"][2] + v[2] for p in toy for v in p["positions"])
    zhi = max(p["origin"][2] + v[2] for p in toy for v in p["positions"])
    length = max(zhi - zlo, 0.01)
    folder = os.path.join(old.content_folder(), local_meshes.FOLDER, f"Rocker{n}")
    os.makedirs(folder, exist_ok=True)
    out = []
    for p in parts:
        pos = p["positions"]
        lo = [min(v[i] for v in pos) for i in range(3)]
        hi = [max(v[i] for v in pos) for i in range(3)]
        mid = [(lo[i] + hi[i]) / 2 for i in range(3)]
        centred = [[v[i] - mid[i] for i in range(3)] for v in pos]
        path = os.path.join(folder, p["name"] + ".mesh")
        if row["rainbow"] and p["name"] in toy_names and p["name"] not in glow:
            z0 = p["origin"][2] + mid[2]
            vs, ns, cs, ts = [], [], [], []
            for a, b, c in p["triangles"]:
                base, normal = p["colours"][a], p["normals"][a]
                kept = tuple(round(v * 255) for v in base) in keep
                for poly in local_meshes.cut([centred[a], centred[b], centred[c]], zlo - z0, length / local_meshes.SLICES):
                    start = len(vs)
                    for v in poly:
                        vs.append(v)
                        ns.append(normal)
                        cs.append(base if kept else local_meshes.rainbow(base, (z0 + v[2] - zlo) / length))
                    for k in range(1, len(poly) - 1):
                        ts.append([start, start + k, start + k + 1])
            rbxmesh.write(path, vs, ns, cs, ts)
        else:
            rbxmesh.write(path, centred, p["normals"], p["colours"], p["triangles"])
        out.append({"name": p["name"], "centre": [p["origin"][i] + mid[i] for i in range(3)],
                    "size": [max(hi[i] - lo[i], 0.01) for i in range(3)], "glow": p["name"] in glow,
                    "stand": p["name"] not in toy_names, "pivot": pivots.get(p["name"])})
    foot = row["foot"]  # the kit's (0, 0, 0)
    lights = []
    for name, (x, y, z), colour, watts, _ in row["lights"]:
        for side in ((1, -1) if y else (1,)):
            lights.append({"on": name, "at": [round(y * side * U + foot[0], 4), round(z * U + foot[1], 4), round(x * U + foot[2], 4)],
                           "colour": colour, "range": round(min(16, max(4, watts * 0.3)), 2), "bright": 1.2})
    g = row["game"]
    return {
        "level": n, "title": row["title"], "parts": out, "foot": foot, "standTop": row["standTop"], "springAt": row["springAt"],
        "seat": row["seat"], "lights": lights,
        "more": {"Rocker": True, "SpringLength": row["springLength"], "CoilRadius": row["coilRing"], "CoilWire": row["coilWire"],
                 "Swing": row["swing"], "Pad": row["pad"], "Side": max(g["left"], g["right"]), "Top": g["top"],
                 "Ahead": g["ahead"], "Behind": g["behind"]},
    }


LUAU = old.LUAU.replace("/Trainer\" .. tier.level", "/Rocker\" .. tier.level").replace(
    'model:SetAttribute("Local", true)',
    'model:SetAttribute("Local", true)\n\t\tfor name, value in tier.more do\n\t\t\tmodel:SetAttribute(name, value)\n\t\tend')
assert "/Rocker" in LUAU and "tier.more" in LUAU


def main():
    args = sys.argv[1:]
    studio = args[0] if args and not args[0].startswith("--") else "runner"
    only = [int(v) for v in args[args.index("--only") + 1].split(",")] if "--only" in args else list(LEVELS)
    rows = [row_of(n, rows_file()) for n in only]
    print("mesh files written to", os.path.join(old.content_folder(), local_meshes.FOLDER), flush=True)
    if "--files-only" in args:
        return 0
    failed = 0
    for n in range(0, len(rows), 2):
        source = LUAU.replace("__ROWS__", json.dumps(rows[n : n + 2])).replace("__FOLDER__", local_meshes.FOLDER)
        path = os.path.join(tempfile.gettempdir(), "install_rockers.luau")
        open(path, "w", encoding="utf-8").write(source)
        if studio == "runner":
            command = ["node", os.path.expanduser("~/Projects/studio-runner/studio-run.mjs"), path]
        else:
            command = ["node", os.path.join(old.ROOT, "tools", "studio", "run_luau.js"), studio, path]
        done = subprocess.run(command, capture_output=True, text=True)
        text = (done.stdout[-3000:] or done.stderr[-2000:]).strip()
        print(text, flush=True)
        failed += 0 if done.returncode == 0 and "FAILED" not in text and "ERROR" not in text else 1
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
