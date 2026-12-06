"""Perf round 2 (docs/perf/round2.md, section 5): the skinned prototype's mesh files, local only (nothing uploaded).

  python3 tools/perf/round2/skin_meshes.py [Id ...]     (no Ids: the bench's 14 kinds)

For each creature:
  1. headless Blender joins its game GLB into one skinned Body and one skinned Glow (tools/blender/skin_export.py),
  2. that GLB is read back and checked against the game GLB, part by part: every corner's place, normal and colour,
     and every corner on its own part's bone at weight 1 (the look can't change if this holds),
  3. Roblox mesh files with bones are written into Studio's content folder, as tools/creatures/local_meshes.py writes
     the plain parts: rbxasset://ridefish_skin/<Id>/{Body,Glow}{,.gold,.rainbow}.mesh, the variants' colours baked
     by local_meshes.py's own rules (gold by lightness, the rainbow cut across the body with the same planes),
  4. tools/perf/round2/skin_meshes.json: per creature, each mesh's centre and size and the bones (name, parent, pivot),
     what the Studio install (skin_install.luau) places.
The content folder belongs to one Studio version: after Studio updates itself, run this again.
"""
import json
import os
import struct
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "tools", "creatures"))
sys.path.insert(0, HERE)
import glb_meshes  # noqa: E402
import local_meshes as lm  # noqa: E402
import rbxmesh_skin  # noqa: E402

FOLDER = "ridefish_skin"
BENCH = ["EmberSerpent", "Kraken", "LanternLeviathan", "Mosasaurus", "StormSerpent", "BoneLeviathan", "VoidWhale",
         "BlueWhale", "MoltenMegalodon", "PhantomWhale", "TheDevourer", "GalleonWhale", "HalfboneMegalodon", "Megalodon"]
SCRATCH = os.environ.get("TMPDIR", "/var/tmp")
FORMATS = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def glb_of(cid):
    folder = os.path.join(ROOT, "art", "creatures")
    for name in os.listdir(folder):
        game = os.path.join(folder, name, "game")
        if os.path.isdir(game):
            for f in os.listdir(game):
                if f.endswith(".glb") and name == cid:
                    return os.path.join(game, f)
    raise SystemExit("no game GLB for " + cid)


def load(path):
    data = open(path, "rb").read()
    n = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20 : 20 + n])
    blob = data[20 + n + 8 :]

    def read(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        fmt, width = FORMATS[acc["componentType"]], WIDTHS[acc["type"]]
        size = struct.calcsize(fmt) * width
        stride = view.get("byteStride") or size
        at = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        rows = [struct.unpack_from("<%d%s" % (width, fmt), blob, at + i * stride) for i in range(acc["count"])]
        if acc.get("normalized"):
            top = {"B": 255.0, "H": 65535.0}[fmt]
            rows = [tuple(v / top for v in row) for row in rows]
        return rows

    return doc, read


def mat_mul(a, b):  # 4x4, column-major lists as glTF stores them
    return [sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4)) for c in range(4) for r in range(4)]


def node_matrix(node):
    if "matrix" in node:
        return list(node["matrix"])
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    sx, sy, sz = node.get("scale", [1, 1, 1])
    tx, ty, tz = node.get("translation", [0, 0, 0])
    r = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w),
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w),
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y)]
    return [r[0] * sx, r[1] * sx, r[2] * sx, 0, r[3] * sy, r[4] * sy, r[5] * sy, 0,
            r[6] * sz, r[7] * sz, r[8] * sz, 0, tx, ty, tz, 1]


def apply(m, v, w=1.0):
    return [m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12] * w,
            m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13] * w,
            m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14] * w]


def skinned(path):
    """The skinned GLB read back at rest: bones (name, parent, world place, turned?) and per mesh the corners in the
    creature's space with the bone of each"""
    doc, read = load(path)
    nodes = doc["nodes"]
    parent_of = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent_of[c] = i
    world = {}

    def world_of(i):
        if i not in world:
            m = node_matrix(nodes[i])
            world[i] = m if i not in parent_of else mat_mul(world_of(parent_of[i]), m)
        return world[i]

    skin = doc["skins"][0]
    joints = skin["joints"]
    ibm = read(skin["inverseBindMatrices"])
    jset = set(joints)
    bones = []
    for k, j in enumerate(joints):
        m = world_of(j)
        p = parent_of.get(j)
        turned = max(abs(m[0] - 1), abs(m[5] - 1), abs(m[10] - 1), abs(m[1]), abs(m[2]), abs(m[4]), abs(m[6]),
                     abs(m[8]), abs(m[9]))
        bones.append({"name": nodes[j]["name"], "parent": joints.index(p) if p in jset else None,
                      "at": [m[12], m[13], m[14]], "turned": turned})
    meshes = {}
    for i, n in enumerate(nodes):
        if "mesh" not in n:
            continue
        P, N, C, B, T = [], [], [], [], []
        for prim in doc["meshes"][n["mesh"]]["primitives"]:
            a = prim["attributes"]
            base = len(P)
            js, ws = read(a["JOINTS_0"]), read(a["WEIGHTS_0"])
            for pos, nor, jj, ww in zip(read(a["POSITION"]), read(a["NORMAL"]), js, ws):
                top = max(range(4), key=lambda q: ww[q])
                assert abs(ww[top] - 1) < 1e-3 and sum(ww) - ww[top] < 1e-3, "a corner on more than one bone"
                b = jj[top]
                skin_m = mat_mul(world_of(joints[b]), list(ibm[b]))
                P.append(apply(skin_m, pos))
                N.append(apply(skin_m, nor, 0.0))
                B.append(b)
            C.extend([list(c[:3]) for c in read(a["COLOR_0"])] if "COLOR_0" in a else [[1, 1, 1]] * len(js))
            flat = [r[0] + base for r in read(prim["indices"])]
            T.extend([flat[q : q + 3] for q in range(0, len(flat), 3)])
        meshes[n["name"]] = {"positions": P, "normals": N, "colours": C, "bones": B, "triangles": T}
    return bones, meshes


def check(cid, bones, meshes, game_parts, glow):
    """Every game part's corners against the skinned meshes' corners on its bone: the worst gap in place, normal and
    colour, and the counts"""
    names = [b["name"] for b in bones]

    # every triangle's corners as rows (place, normal, colour): the files may share corners differently, the triangles
    # they draw must be the same
    def rows_of(P, N, C, tris):
        return [list(P[c]) + list(N[c]) + list(C[c]) for t in tris for c in t]

    want, got = {}, {}
    for p in game_parts:
        owner = p["name"][: -len("_Glow")] if p["name"].endswith("_Glow") else p["name"]
        where = "Glow" if p["name"] in glow else "Body"
        P = [[p["origin"][i] + v[i] for i in range(3)] for v in p["positions"]]
        want.setdefault((where, owner), []).extend(rows_of(P, p["normals"], p["colours"], p["triangles"]))
    for where, m in meshes.items():
        for t in m["triangles"]:
            got.setdefault((where, names[m["bones"][t[0]]]), []).extend(
                rows_of(m["positions"], m["normals"], m["colours"], [t]))
    assert set(want) == set(got), "parts differ: %s vs %s" % (sorted(want), sorted(got))
    worst = [0.0, 0.0, 0.0]
    corners = 0
    for k in want:
        w, g = want[k], got[k]
        assert len(w) == len(g), "%s: %d triangle corners against %d" % (k, len(w), len(g))
        corners += len(w)
        # each wanted corner matched to the nearest one left (by place, then normal and colour)
        buckets = {}
        for i, r in enumerate(g):
            buckets.setdefault(tuple(round(x, 1) for x in r[:3]), []).append(i)
        used = set()
        for r in w:
            near = tuple(round(x, 1) for x in r[:3])
            cands = [i for dx in (-0.1, 0, 0.1) for dy in (-0.1, 0, 0.1) for dz in (-0.1, 0, 0.1)
                     for i in buckets.get((round(near[0] + dx, 1), round(near[1] + dy, 1), round(near[2] + dz, 1)), [])
                     if i not in used]
            assert cands, "%s: a corner with nothing near it: %s" % (k, r)
            best = min(cands, key=lambda i: sum((g[i][q] - r[q]) ** 2 for q in range(9)))
            used.add(best)
            for s, (lo, hi) in enumerate(((0, 3), (3, 6), (6, 9))):
                worst[s] = max(worst[s], max(abs(g[best][q] - r[q]) for q in range(lo, hi)))
    return {"corners": corners, "worstPlace": worst[0], "worstNormal": worst[1], "worstColour": worst[2],
            "worstBoneTurn": max(b["turned"] for b in bones)}


def variant_rules(game_parts, glow):
    """local_meshes.write's own preamble (kept the same): the body's length and the colours that stay as they are"""
    parts = [p for p in game_parts if p["triangles"]]
    zlo = min(p["origin"][2] + v[2] for p in parts for v in p["positions"])
    zhi = max(p["origin"][2] + v[2] for p in parts for v in p["positions"])
    length = max(zhi - zlo, 0.01)
    area, total = {}, 0.0
    for p in parts:
        for a, b, c in p["triangles"]:
            u = [p["positions"][b][i] - p["positions"][a][i] for i in range(3)]
            w = [p["positions"][c][i] - p["positions"][a][i] for i in range(3)]
            size = 0.5 * sum(x * x for x in (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2],
                                             u[0] * w[1] - u[1] * w[0])) ** 0.5
            key = tuple(p["colours"][a])
            area[key] = area.get(key, 0.0) + size
            total += size
    keep = {k for k, v in area.items() if lm.light(k) < lm.DETAIL_DARK and v < lm.DETAIL_SHARE * total}
    lights = [lm.light(c) for p in parts if p["name"] not in glow for c in p["colours"]
              if lm.light(c) >= lm.DARK and tuple(c) not in keep]
    low, high = (min(lights), max(lights)) if lights else (0, 1)
    return zlo, length, keep, low, high


def variant_mesh(m, variant, lit_mesh, rules):
    """One mesh's corners in a variant's colours (local_meshes.write's rules, on the whole mesh)"""
    zlo, length, keep, low, high = rules
    P, N, C, B, T = m["positions"], m["normals"], m["colours"], m["bones"], m["triangles"]
    if variant == "":
        return P, N, C, B, T
    if lit_mesh or variant == "gold":
        cs = [lm.lit(variant, c) if lit_mesh else c if tuple(c) in keep else lm.gold(c, low, high) for c in C]
        return P, N, cs, B, T
    # the rainbow: every face cut by the planes z = zlo + k * length / SLICES (the same planes local_meshes cuts each
    # part by: its own planes are these, shifted to its middle), each corner the hue of its place
    vs, ns, cs, bs, ts = [], [], [], [], []
    for a, b, c in T:
        base, normal = C[a], N[a]
        for poly in lm.cut([P[a], P[b], P[c]], zlo, length / lm.SLICES):
            start = len(vs)
            for v in poly:
                vs.append(v)
                ns.append(normal)
                bs.append(B[a])
                cs.append(base if tuple(base) in keep else lm.rainbow(base, (v[2] - zlo) / length))
            for k in range(1, len(poly) - 1):
                ts.append([start, start + k, start + k + 1])
    return vs, ns, cs, bs, ts


def build(cid, out_root):
    game = glb_of(cid)
    rig_path = os.path.join(ROOT, "src", "shared", "Creatures", cid + ".json")
    rig = json.load(open(rig_path, encoding="utf-8"))
    glow = set(rig.get("Glow", []))
    skin_glb = os.path.join(SCRATCH, "skin", cid + ".skin.glb")
    os.makedirs(os.path.dirname(skin_glb), exist_ok=True)
    run = subprocess.run(["blender", "--background", "--python", os.path.join(ROOT, "tools", "blender", "skin_export.py"),
                          "--", game, rig_path, skin_glb], capture_output=True, text=True)
    if run.returncode != 0 or "SKIN_EXPORT" not in run.stdout:
        raise SystemExit("blender failed for %s:\n%s\n%s" % (cid, run.stdout[-2000:], run.stderr[-2000:]))
    bones, meshes = skinned(skin_glb)
    game_parts = [p for p in glb_meshes.parts(game) if p["triangles"]]
    # Blender's round trip moves a colour by up to one step in 255 (its colours go through bytes in sRGB): each corner
    # takes back the game mesh's own colour nearest it (the creature has a dozen or so; a gap over 0.01 is an error)
    palette = sorted({tuple(c) for p in game_parts for c in p["colours"]})
    snapped = 0.0
    for m in meshes.values():
        for q, c in enumerate(m["colours"]):
            best = min(palette, key=lambda k: sum((k[i] - c[i]) ** 2 for i in range(3)))
            gap = max(abs(best[i] - c[i]) for i in range(3))
            assert gap < 0.01, "%s: a colour %s nowhere near the game's" % (cid, c)
            snapped = max(snapped, gap)
            m["colours"][q] = list(best)
    report = check(cid, bones, meshes, game_parts, glow)
    report["colourSnap"] = snapped
    rules = variant_rules(game_parts, glow)
    folder = os.path.join(out_root, cid)
    os.makedirs(folder, exist_ok=True)
    entry = {"bones": [{"name": b["name"], "parent": b["parent"], "pivot": b["at"]} for b in bones], "meshes": {},
             "check": report, "segments": len(rig["Parts"]), "parts": len(game_parts)}
    for name, m in meshes.items():
        lo = [min(v[i] for v in m["positions"]) for i in range(3)]
        hi = [max(v[i] for v in m["positions"]) for i in range(3)]
        mid = [(lo[i] + hi[i]) / 2 for i in range(3)]
        mb = [{"name": b["name"], "parent": b["parent"], "at": [b["at"][i] - mid[i] for i in range(3)]} for b in bones]
        for variant in lm.VARIANTS:
            P, N, C, B, T = variant_mesh(m, variant, name == "Glow", rules)
            centred = [[v[i] - mid[i] for i in range(3)] for v in P]
            info = rbxmesh_skin.write(os.path.join(folder, name + ("." + variant if variant else "") + ".mesh"),
                                      centred, N, C, T, B, mb)
            if variant == "":
                entry["meshes"][name] = {"centre": mid, "size": [max(hi[i] - lo[i], 0.01) for i in range(3)],
                                         "triangles": info["faces"], "subsets": info["subsets"]}
    return entry


def main(ids):
    out_root = os.path.join(lm.content_folder(), FOLDER)
    index_path = os.path.join(HERE, "skin_meshes.json")
    index = json.load(open(index_path)) if os.path.exists(index_path) else {}
    for cid in ids:
        entry = build(cid, out_root)
        index[cid] = entry
        c = entry["check"]
        print("%-18s parts %2d -> bones %2d, meshes %s; corners %d, worst place %.4f normal %.4f colour %.4f "
              "(Blender's colour gap %.4f, put back), bone turn %.4f"
              % (cid, entry["parts"], len(entry["bones"]), "+".join(entry["meshes"]), c["corners"], c["worstPlace"],
                 c["worstNormal"], c["worstColour"], c["colourSnap"], c["worstBoneTurn"]))
    json.dump(index, open(index_path, "w"), indent=1, sort_keys=True)
    print("written to", out_root)


if __name__ == "__main__":
    main(sys.argv[1:] or BENCH)
