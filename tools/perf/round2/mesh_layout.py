#!/usr/bin/env python3
"""Reads the head and blocks of Roblox mesh files ("version 4.0x"), to check rbxmesh_skin.py's layout against the
files Studio ships (content/models/*/*.mesh) and against what it wrote: the blocks must add up to the file's size.
  python3 tools/perf/round2/mesh_layout.py <file.mesh> ...
"""
import struct
import sys

for path in sys.argv[1:]:
    d = open(path, "rb").read()
    nl = d.index(b"\n")
    hs, lod_type, nv, nf, nlods, nb, names, ns, hq, _ = struct.unpack_from("<HHIIHHIHBB", d, nl + 1)
    at = nl + 1 + hs + nv * 40 + (nv * 8 if nb else 0) + nf * 12
    lods = struct.unpack_from("<%dI" % nlods, d, at)
    at += 4 * nlods + nb * 60 + names + ns * 72
    subsets = [struct.unpack_from("<5I", d, at - ns * 72 + i * 72) for i in range(ns)]
    print("%s: %s, %d verts, %d faces, lods %s, %d bones, %d subsets %s, blocks end %d of %d %s" % (
        path, d[:nl].decode(), nv, nf, list(lods), nb, ns, [s[4] for s in subsets], at, len(d),
        "OK" if at == len(d) else "MISMATCH"))
