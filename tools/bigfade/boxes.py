"""Each part's box (centre and size, creature studs, the model's middle at 0) of the given exported creatures, from
their game GLB, written as a Luau table for tools/bigfade/sums_test.luau. Parts are chained (a node's translation is
from its parent's pivot; no rotations in these exports), so the boxes are summed down the chain.

    python tools/bigfade/boxes.py Ruinback Deepwhale BlueWhale Clownfish > tools/bigfade/boxes.luau
"""
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def boxes(name):
    folder = ROOT / "art" / "creatures" / name / "game"
    (glb,) = folder.glob("*.glb")  # (one a creature; the ERROR Angler's is ERRORAngler.glb)
    raw = glb.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    g = json.loads(raw[20 : 20 + size])
    meta = json.loads(glb.with_suffix(".mesh.json").read_text())
    nodes = g["nodes"]
    parent = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    for n in nodes:
        assert "rotation" not in n and "scale" not in n, f"{name}: a node is turned or scaled"

    def at(i):
        t = nodes[i].get("translation", [0, 0, 0])
        if i in parent:
            p = at(parent[i])
            return [t[0] + p[0], t[1] + p[1], t[2] + p[2]]
        return list(t)

    out = []
    for i, n in enumerate(nodes):
        if n.get("mesh") is None:
            continue
        acc = g["accessors"][g["meshes"][n["mesh"]]["primitives"][0]["attributes"]["POSITION"]]
        o = at(i)
        lo = [acc["min"][k] + o[k] for k in range(3)]
        hi = [acc["max"][k] + o[k] for k in range(3)]
        out.append((n["name"], [(lo[k] + hi[k]) / 2 for k in range(3)], [hi[k] - lo[k] for k in range(3)]))
    # the model's middle (the game builds round the middle of the whole box)
    lo = [min(c[k] - s[k] / 2 for _, c, s in out) for k in range(3)]
    hi = [max(c[k] + s[k] / 2 for _, c, s in out) for k in range(3)]
    mid = [(lo[k] + hi[k]) / 2 for k in range(3)]
    full = [hi[k] - lo[k] for k in range(3)]
    for k in range(3):
        assert abs(full[k] - meta["size"][k]) < 0.6, f"{name}: box {full} against mesh.json {meta['size']}"
    return meta, [(p, [c[k] - mid[k] for k in range(3)], s) for p, c, s in out]


def num(v):
    return f"{v:.3f}".rstrip("0").rstrip(".")


def main():
    print("-- written by tools/bigfade/boxes.py: each part's box, creature studs round the model's middle")
    print("return {")
    for name in sys.argv[1:]:
        meta, parts = boxes(name)
        print(f"\t{name} = {{")
        print(f"\t\tSize = {{ {', '.join(num(v) for v in meta['size'])} }},")
        print(f"\t\tSeat = {{ {', '.join(num(v) for v in meta['seat'])} }},")
        print("\t\tParts = {")
        for p, c, s in parts:
            print(f'\t\t\t{{ "{p}", {", ".join(num(v) for v in c)}, {", ".join(num(v) for v in s)} }},')
        print("\t\t},")
        print("\t},")
    print("}")


main()
