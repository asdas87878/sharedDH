# Blender helpers for tools/marketing/hero_render.py: a slice of the real map and Roblox-style fog.
# The map is art/map/greybox/parts.json (Roblox studs, one entry per part: middle p, axes x y z, size s, colour c, kind k).
import json
import os

import bmesh
import bpy
from mathutils import Vector

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
_PARTS = None


def lin(hex_colour):
    h = hex_colour.lstrip("#")
    return [(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]


def r2b(v):
    """Roblox (x, y, z) to Blender (x, -z, y)"""
    return Vector((v[0], -v[2], v[1]))


def _tile_material(name, glow):
    """the part's colour with the game's stud tile (tile3.png, a grey overlay with alpha) over it, world-aligned at 16
    studs to a tile as in the game"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.85
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    scale = nt.nodes.new("ShaderNodeVectorMath")
    scale.operation = "SCALE"
    scale.inputs["Scale"].default_value = 1 / 16
    nt.links.new(geo.outputs["Position"], scale.inputs[0])
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(f"{REPO}/art/style/map_tiles/roblox/tile3.png", check_existing=True)
    tex.projection = "BOX"
    tex.projection_blend = 0.0
    nt.links.new(scale.outputs["Vector"], tex.inputs["Vector"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    nt.links.new(tex.outputs["Alpha"], mix.inputs["Factor"])
    nt.links.new(attr.outputs["Color"], mix.inputs[6])
    nt.links.new(tex.outputs["Color"], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs["Base Color"])
    if glow:
        nt.links.new(attr.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 2.0
    return m


def build_map(cfg):
    """Boxes for every part whose middle is inside cfg["window"] (Roblox x0 x1 y0 y1 z0 z1). Returns the objects."""
    global _PARTS
    if _PARTS is None:
        _PARTS = json.load(open(f"{REPO}/art/map/greybox/parts.json"))["parts"]
    x0, x1, y0, y1, z0, z1 = cfg["window"]
    skip = set(cfg.get("skip", ["barrier", "core", "water"]))
    tint = cfg.get("tint", {})  # optional: part name -> hex colour
    meshes = {}
    for p in _PARTS:
        c = p["p"]
        if p["k"] in skip or not (x0 <= c[0] <= x1 and y0 <= c[1] <= y1 and z0 <= c[2] <= z1):
            continue
        kind = "glow" if "glow" in p["k"] else "solid"
        if kind not in meshes:
            bm = bmesh.new()
            meshes[kind] = (bm, bm.loops.layers.float_color.new("Col"))
        bm, col = meshes[kind]
        ctr = r2b(c)
        ax = [r2b(p["x"]) * (p["s"][0] / 2), r2b(p["y"]) * (p["s"][1] / 2), r2b(p["z"]) * (p["s"][2] / 2)]
        vs = [bm.verts.new(ctr + i * ax[0] + j * ax[1] + k * ax[2]) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
        hexc = tint.get(p["n"]) or "#%02x%02x%02x" % tuple(p["c"])
        rgb = (*lin(hexc), 1.0)
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            try:
                face = bm.faces.new([vs[i] for i in f])
            except ValueError:
                continue
            for lp in face.loops:
                lp[col] = rgb
    made = []
    for kind, (bm, _) in meshes.items():
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        me = bpy.data.meshes.new("map_" + kind)
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("map_" + kind, me)
        bpy.context.scene.collection.objects.link(ob)
        me.materials.append(_tile_material("map_" + kind, kind == "glow"))
        made.append(ob)
    return made


def add_fog(m, colour, start, end):
    """mix toward the water's colour with distance from the camera, like Roblox's classic fog"""
    nt = m.node_tree
    out = next((n for n in nt.nodes if n.bl_idname == "ShaderNodeOutputMaterial"), None)
    if not out or not out.inputs["Surface"].is_linked:
        return
    surf = out.inputs["Surface"].links[0].from_socket
    cam = nt.nodes.new("ShaderNodeCameraData")
    mr = nt.nodes.new("ShaderNodeMapRange")
    mr.inputs["From Min"].default_value = start
    mr.inputs["From Max"].default_value = end
    nt.links.new(cam.outputs["View Distance"], mr.inputs["Value"])
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*lin(colour), 1)
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(mr.outputs["Result"], mx.inputs["Fac"])
    nt.links.new(surf, mx.inputs[1])
    nt.links.new(em.outputs["Emission"], mx.inputs[2])
    nt.links.new(mx.outputs["Shader"], out.inputs["Surface"])
