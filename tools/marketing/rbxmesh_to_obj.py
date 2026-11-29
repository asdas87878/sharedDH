"""Converts a Roblox text mesh (version 1.00/1.01) to OBJ. Used once for the Pal Hair (the default "bacon" hair,
Roblox catalog 63690008) worn by the rider in the game-page pictures. usage: rbxmesh_to_obj.py <in.mesh> <out.obj>"""
import re
import sys

src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="latin-1").read().splitlines()
ver = lines[0].strip()
scale = 0.5 if ver == "version 1.00" else 1.0  # 1.00 meshes are stored at twice their size
vecs = [tuple(map(float, m.split(","))) for m in re.findall(r"\[([^\]]+)\]", lines[2])]
with open(dst, "w") as f:
    for i in range(0, len(vecs), 3):
        p, n, uv = vecs[i], vecs[i + 1], vecs[i + 2]
        f.write("v %f %f %f\nvn %f %f %f\nvt %f %f\n" % (p[0] * scale, p[1] * scale, p[2] * scale, *n, uv[0], 1 - uv[1]))
    for t in range(len(vecs) // 9):
        a = t * 3 + 1
        f.write("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % (a, a, a, a + 1, a + 1, a + 1, a + 2, a + 2, a + 2))
print(ver, len(vecs) // 9, "triangles")
