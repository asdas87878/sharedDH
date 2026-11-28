# Blender: renders game-page heroes (our own creatures from their game GLBs, a blocky rider on the seat) on a clear
# background, for tools/marketing/compose.py to lay out. One shot per JSON entry.
# Run: blender -b --python tools/marketing/hero_render.py -- <shots.json> <outdir> [shot names...]
# Axes: Roblox (x, y, z) is Blender (x, -z, y); a fish as exported lies along +Y (its head), up is +Z.
import json
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

args = sys.argv[sys.argv.index("--") + 1:]
shots_path, out_dir, only = args[0], os.path.abspath(args[1]), set(args[2:])
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
os.makedirs(out_dir, exist_ok=True)


def lin(hex_colour):
    h = hex_colour.lstrip("#")
    return [(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)]


def mat(name, hex_colour, rough=0.75, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(hex_colour), 1)
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*lin(hex_colour), 1)
        b.inputs["Emission Strength"].default_value = emit
    return m


def box(size, loc, material, parent, bevel=0.06, rot=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel:
        b = o.modifiers.new("b", "BEVEL")
        b.width = bevel
        b.segments = 2
    if rot:
        o.rotation_euler = Euler([math.radians(r) for r in rot])
    o.data.materials.append(material)
    o.parent = parent
    return o


def avatar(name, look):
    """A Roblox-style block player, seated astride: hips at z = 0 (put that on the seat), facing +Y. look: colours and
    the arm pose ("cheer": right arm up)."""
    skin, shirt, legs, hair = (mat(name + k, look[k]) for k in ("skin", "shirt", "legs", "hair"))
    ink = mat(name + "ink", "#17171c", 0.5)
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    box((2, 1, 2), (0, 0, 1.0 + 0.15), shirt, root)  # torso, hips at 0
    box((1.25, 1.25, 1.25), (0, 0, 2.8), skin, root, 0.18)  # head
    box((1.4, 1.35, 0.45), (0, -0.05, 3.48), hair, root, 0.12)  # hair top
    box((1.4, 0.45, 1.0), (0, -0.5, 3.0), hair, root, 0.12)  # hair back
    box((1.36, 0.3, 0.32), (0, 0.52, 3.3), hair, root, 0.1)  # fringe
    for sx in (-1, 1):
        box((0.16, 0.06, 0.3), (sx * 0.27, 0.63, 2.92), ink, root, 0)  # eyes
        # legs forward-down either side of the back
        box((0.98, 1, 2), (sx * 0.95, 0.55, -0.4), legs, root, rot=(62, sx * 24, 0))
    box((0.55, 0.06, 0.1), (0, 0.63, 2.55), ink, root, 0)  # smile
    box((0.14, 0.06, 0.12), (-0.3, 0.63, 2.62), ink, root, 0)
    box((0.14, 0.06, 0.12), (0.3, 0.63, 2.62), ink, root, 0)
    pose = look.get("pose", "cheer")
    # left arm: forward, holding on
    box((1, 1, 2), (-1.5, 0.55, 1.15), skin if look.get("bare") else shirt, root, rot=(55, 0, 0))
    if pose == "cheer":
        box((1, 1, 2), (1.85, 0.1, 3.0), shirt, root, rot=(-10, 20, 0))  # right arm up and out
    else:
        box((1, 1, 2), (1.5, 0.55, 1.15), shirt, root, rot=(55, 0, 0))
    return root


def import_fish(name):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f"{REPO}/art/creatures/{name}/game/{name}.glb")
    made = [o for o in bpy.data.objects if o not in before]
    holder = bpy.data.objects.new(name + "_h", None)
    bpy.context.scene.collection.objects.link(holder)
    for o in made:
        if o.parent is None:
            o.parent = holder
    # the exporter writes sRGB numbers into COLOR_0 (Roblox reads them as they are): undo it here or everything is pale
    seen = set()
    for o in made:
        for slot in getattr(o, "material_slots", []):
            m = slot.material
            if not m or m.name in seen:
                continue
            seen.add(m.name)
            nt = m.node_tree
            b = nt.nodes.get("Principled BSDF")
            if b and b.inputs["Base Color"].is_linked:
                src = b.inputs["Base Color"].links[0].from_socket
                g = nt.nodes.new("ShaderNodeGamma")
                g.inputs["Gamma"].default_value = 2.2
                nt.links.new(src, g.inputs["Color"])
                nt.links.new(g.outputs["Color"], b.inputs["Base Color"])
                b.inputs["Roughness"].default_value = 0.7
    # glowing parts glow
    for o in made:
        if o.type == "MESH" and o.name.split(".")[0].endswith("_Glow"):
            for slot in o.material_slots:
                m = slot.material.copy()
                slot.material = m
                b = m.node_tree.nodes.get("Principled BSDF")
                if b:
                    b.inputs["Emission Strength"].default_value = 4.0
                    col = b.inputs["Base Color"]
                    if col.is_linked:
                        m.node_tree.links.new(col.links[0].from_socket, b.inputs["Emission Color"])
                    else:
                        b.inputs["Emission Color"].default_value = col.default_value
    return holder, made


def look_at(ob, src, dst):
    ob.location = src
    ob.rotation_euler = (Vector(dst) - Vector(src)).to_track_quat("-Z", "Y").to_euler()


def render_shot(shot):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = shot.get("samples", 48)
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_x, scene.render.resolution_y = shot["size"]
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*lin(shot.get("ambient", "#5fc8ff")), 1)
    bg.inputs["Strength"].default_value = shot.get("ambientStrength", 0.9)

    for it in shot["objects"]:
        holder, made = import_fish(it["fish"])
        meta = json.load(open(f"{REPO}/art/creatures/{it['fish']}/game/{it['fish']}.mesh.json"))
        bend = it.get("bend", 0)
        if bend:
            chain = meta["swim"]["chain"]
            byname = {o.name.split(".")[0]: o for o in made}
            for i, part in enumerate(chain[1:]):
                o = byname.get(part)
                if o:
                    o.rotation_mode = "XYZ"
                    o.rotation_euler.z += math.radians(bend / (len(chain) - 1))  # parented chain: adds up to `bend`
        if it.get("rider"):
            sx, sy, sz = meta["seat"]
            r = avatar(it["fish"] + "_rider", it.get("look", {}))
            r.location = (sx, -sz + it.get("riderAlong", 0), sy + 0.9 + it.get("riderUp", 0))
            r.rotation_euler = Euler([math.radians(a) for a in it.get("riderRot", (0, 0, 0))])
            k = it.get("riderScale", 1.3)  # a touch bigger than true, so the player reads at thumbnail size
            r.scale = (k, k, k)
            r.parent = holder
        s = it.get("scale", 1)
        holder.scale = (s, s, s)
        holder.rotation_euler = Euler([math.radians(a) for a in it.get("rot", (0, 0, 0))])
        holder.location = it.get("loc", (0, 0, 0))

    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = shot["camera"].get("lens", 35)
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    look_at(cam, shot["camera"]["from"], shot["camera"]["at"])
    scene.camera = cam

    def light(kind, rot, energy, colour, size=None):
        d = bpy.data.lights.new(kind + str(len(bpy.data.lights)), "SUN")
        d.energy = energy
        d.color = lin(colour)
        if size:
            d.angle = math.radians(size)
        o = bpy.data.objects.new(d.name, d)
        scene.collection.objects.link(o)
        o.rotation_euler = Euler([math.radians(a) for a in rot])

    for l in shot.get("lights", [
        ("key", (40, 0, 30), 3.2, "#fff6e6", 8),
        ("rim", (-60, 0, 200), 5.0, "#8ff3ff", 4),
        ("fill", (70, 0, -120), 0.8, "#6aa8ff", 20),
    ]):
        light(*l)

    scene.render.filepath = os.path.join(out_dir, shot["name"] + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", scene.render.filepath)


for shot in json.load(open(shots_path)):
    if not only or shot["name"] in only:
        render_shot(shot)
