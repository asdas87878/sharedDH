"""Writes a skinned Roblox mesh file ("version 4.00": vertex colours, bones, one weight set a corner), for perf round 2's
local prototype (docs/perf/round2.md, section 5): one MeshPart a fish whose parts are bones, shown from Studio's content
folder (rbxasset://...) with nothing uploaded, as tools/creatures/rbxmesh.py does for the plain parts.

  write(path, positions, normals, colours, triangles, corner_bones, bones)
    positions, normals [[x, y, z]...], colours [[r, g, b]...] (0..1), triangles [[a, b, c]...] (0-based corners,
    counter-clockwise seen from outside), corner_bones [bone index of each corner] (one bone a corner, weight 1: the
    parts stay rigid, as the Motor6D rig's are), bones [{"name", "parent" (index or None), "at" [x, y, z]}] (the
    bone's place in the mesh's own space, unturned).

The layout was checked against Studio's own 4.01 files (header and block order, tools/perf/round2/mesh_layout.py);
the bone and subset records are the community's description of the format:
  header (24 bytes): u16 header size, u16 lod type, u32 verts, u32 faces, u16 lods, u16 bones, u32 bone names'
    bytes, u16 subsets, u8 high-quality lods, u8 unused
  verts (40 bytes): 3f position, 3f normal, 2f uv, 4 i8 tangent, 4 u8 colour
  envelopes (8 bytes a vert, only with bones): 4 u8 bones (indices into the vert's subset's bone list), 4 u8 weights
    (summing to 255)
  faces (12 bytes): 3 u32; lod offsets: u32 each (0 and the face count: one level)
  bones (60 bytes): u32 name's offset in the names, u16 parent (0xFFFF none), u16 lod parent, f32 culling,
    9 f32 rotation (row by row), 3 f32 position
  bone names: each null-terminated; subsets (72 bytes): u32 faces begin, faces length, verts begin, verts length,
    bone count, 26 u16 bone indices (unused: 0xFFFF)
A subset holds at most 26 bones, so a longer rig is cut into subsets by bone, each with its own corners and faces.
"""
import struct

SUBSET_BONES = 26
NONE = 0xFFFF


def write(path, positions, normals, colours, triangles, corner_bones, bones):
    assert len(positions) == len(normals) == len(colours) == len(corner_bones)
    # each triangle lies on one bone (a rigid part): group the triangles by bone, the bones into subsets of 26
    by_bone = {}
    for t in triangles:
        b = corner_bones[t[0]]
        assert corner_bones[t[1]] == b and corner_bones[t[2]] == b, "a triangle across two bones"
        by_bone.setdefault(b, []).append(t)
    used = sorted(by_bone)
    groups = [used[i : i + SUBSET_BONES] for i in range(0, len(used), SUBSET_BONES)]

    verts, envs, faces, subsets = [], [], [], []
    for group in groups:
        local = {b: i for i, b in enumerate(group)}
        v0, f0 = len(verts), len(faces)
        remap = {}
        for b in group:
            for t in by_bone[b]:
                out = []
                for c in t:
                    if c not in remap:
                        remap[c] = len(verts)
                        verts.append(c)
                        envs.append(local[b])
                    out.append(remap[c])
                faces.append(out)
        subsets.append((f0, len(faces) - f0, v0, len(verts) - v0, group))

    names = b""
    offsets = []
    for b in bones:
        offsets.append(len(names))
        names += b["name"].encode() + b"\0"

    out = [b"version 4.00\n"]
    out.append(struct.pack("<HHIIHHIHBB", 24, 0, len(verts), len(faces), 2, len(bones), len(names), len(subsets), 0, 0))
    for c in verts:
        p, n, col = positions[c], normals[c], colours[c]
        out.append(struct.pack(
            "<3f3f2f4b4B", p[0], p[1], p[2], n[0], n[1], n[2], 0.0, 0.0, 0, 0, 0, 127,
            *(max(0, min(255, round(v * 255))) for v in col), 255,
        ))
    for local_bone in envs:
        out.append(struct.pack("<4B4B", local_bone, 0, 0, 0, 255, 0, 0, 0))
    for f in faces:
        out.append(struct.pack("<3I", *f))
    out.append(struct.pack("<2I", 0, len(faces)))
    for i, b in enumerate(bones):
        parent = NONE if b["parent"] is None else b["parent"]
        x, y, z = b["at"]
        out.append(struct.pack("<IHHf9f3f", offsets[i], parent, parent, 1.0, 1, 0, 0, 0, 1, 0, 0, 0, 1, x, y, z))
    out.append(names)
    for f0, fl, v0, vl, group in subsets:
        idx = list(group) + [NONE] * (SUBSET_BONES - len(group))
        out.append(struct.pack("<5I26H", f0, fl, v0, vl, len(group), *idx))
    with open(path, "wb") as fh:
        fh.write(b"".join(out))
    return {"verts": len(verts), "faces": len(faces), "subsets": len(subsets), "bones": len(bones)}
