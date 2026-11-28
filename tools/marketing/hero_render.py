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
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from map_scene import add_fog, build_map, r2b  # noqa: E402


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


LOOK = {"skin": "#f2c49b", "shirt": "#ffc21a", "legs": "#1f4fa8", "hair": "#7a4a22", "shoe": "#f4f4f4",
        "goggle": "#7ff0ff", "frame": "#ff5a3c", "tee": "#ffc21a"}
# Roblox's default "Man" look worn with the bacon hair: the Blue and Black Motorcycle Shirt (a black jacket over a blue
# front) and Dark Green Jeans (roblox.fandom.com, the default avatar); colours picked by eye, not sampled
BACON_OUTFIT = {"shirt": "#1d1e25", "tee": "#3f8fe6", "legs": "#34573b", "shoe": "#2a4630", "sleeve": 0.7}
# joint turns in degrees (x, y, z) per pose: shoulders R/L, hips R/L. +x on a limb swings it forward (+Y); y swings it
# sideways (for the right limb, negative is outward). R is +X (the player's right; they face +Y).
POSES = {
    "ride": {"armR": (-20, -155, 0), "armL": (80, 10, 0), "legR": (65, -28, 0), "legL": (65, 28, 0)},
    "ride2": {"armR": (-10, -160, 0), "armL": (-10, 160, 0), "legR": (65, -28, 0), "legL": (65, 28, 0)},
    "cheer": {"armR": (0, -158, 0), "armL": (0, 158, 0), "legR": (0, -4, 0), "legL": (0, 4, 0)},
    "leap": {"armR": (40, -105, 0), "armL": (40, 105, 0), "legR": (-35, -10, 0), "legL": (25, 10, 0)},
}


def limb(name, joint, size, turn, mats, root, splits=(0.4,)):
    """a Roblox limb hanging from a joint (its top at the joint), turned there; mats top to bottom split at `splits`
    (fractions of its length)"""
    j = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(j)
    j.location = joint
    j.parent = root
    length = size[2]
    cuts = [0.0, *splits, 1.0]
    for i, m in enumerate(mats):
        a, b = cuts[i] * length, cuts[i + 1] * length
        box((size[0], size[1], b - a), (0, 0, -(a + b) / 2), m, j, 0.05)
    j.rotation_euler = Euler([math.radians(t) for t in turn])
    return j


BACON = f"{REPO}/work/marketing/dl/bacon"  # Roblox's Pal Hair (catalog 63690008): see art/marketing/README.md


def bacon_hair(name, root, at, scale):
    """the default "bacon" hair, Roblox's own Pal Hair mesh and texture (converted by rbxmesh_to_obj.py); the OBJ
    importer's default axes turn Roblox's (x, y, z) into Blender's (x, -z, y), the same as the map"""
    before = set(bpy.data.objects)
    bpy.ops.wm.obj_import(filepath=f"{BACON}/pal_hair.obj")
    hair = [o for o in bpy.data.objects if o not in before][0]
    hair.name = name + "bacon"
    m = bpy.data.materials.new(name + "bacon")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.55
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(f"{BACON}/pal_hair.png", check_existing=True)
    nt.links.new(tex.outputs["Color"], b.inputs["Base Color"])
    hair.data.materials.clear()
    hair.data.materials.append(m)
    for p in hair.data.polygons:
        p.use_smooth = True
    # fit from the mesh's bounds: middle over the head (x, y), its top at `at` z
    bpy.context.view_layer.update()
    vs = [hair.matrix_world @ v.co for v in hair.data.vertices]  # the importer turns the object, not the mesh
    lo = [min(v[i] for v in vs) for i in range(3)]
    hi = [max(v[i] for v in vs) for i in range(3)]
    print("bacon bounds", [round(x, 2) for x in lo], [round(x, 2) for x in hi])
    hair.parent = root
    hair.scale = (scale, scale, scale)
    hair.location = (at[0] - (lo[0] + hi[0]) / 2 * scale, at[1] - (lo[1] + hi[1]) / 2 * scale, at[2] - hi[2] * scale)
    return hair


def avatar(name, look):
    """A Roblox-style block player (R6 proportions). With the bacon hair on disk it wears Roblox's default look
    (BACON_OUTFIT); without, our own outfit: yellow tee, blue trousers, dive goggles pushed up on the forehead. Hips at z = 0 (put that on the seat, or 2 studs up to stand), facing +Y."""
    bacon = look.get("bacon", os.path.exists(f"{BACON}/pal_hair.obj"))
    lk = {**LOOK, **(BACON_OUTFIT if bacon else {}), **look}
    M = {k: mat(name + k, lk[k], 0.6 if k != "goggle" else 0.15) for k in LOOK}
    ink = mat(name + "ink", "#17171c", 0.5)
    pose = POSES[lk.get("pose", "ride")]
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    box((2, 1, 2), (0, 0, 1.0), M["shirt"], root)  # torso
    if lk["tee"] != lk["shirt"]:
        box((0.8, 0.06, 1.94), (0, 0.5, 1.0), M["tee"], root, 0.02)  # the shirt's front showing between the jacket
    box((1.22, 1.22, 1.22), (0, 0, 2.62), M["skin"], root, 0.2)  # head
    if bacon:
        bacon_hair(name, root, lk.get("baconAt", (0, -0.12, 3.45)), lk.get("baconScale", 1.08))
    else:
        box((1.34, 1.34, 0.42), (0, -0.04, 3.2), M["hair"], root, 0.14)  # hair: top
        box((1.34, 0.42, 1.05), (0, -0.48, 2.78), M["hair"], root, 0.12)  # back
        box((0.3, 1.1, 0.7), (0.56, -0.08, 2.92), M["hair"], root, 0.1)  # sides
        box((0.3, 1.1, 0.7), (-0.56, -0.08, 2.92), M["hair"], root, 0.1)
        box((1.3, 0.14, 0.36), (0, 0.6, 3.1), M["frame"], root, 0.05)  # goggles, up on the forehead
    for sx in (-1, 1):
        if not bacon:
            box((0.42, 0.1, 0.26), (sx * 0.3, 0.68, 3.1), M["goggle"], root, 0.04)
        box((0.16, 0.06, 0.28), (sx * 0.27, 0.62, 2.7), ink, root, 0)  # eyes
        box((0.12, 0.06, 0.12), (sx * 0.31, 0.62, 2.4), ink, root, 0)  # smile corners
    box((0.5, 0.06, 0.1), (0, 0.62, 2.34), ink, root, 0)  # smile
    limb(name + "armR", (1.5, 0, 1.92), (1, 1, 2), pose["armR"], [M["shirt"], M["skin"]], root, (lk.get("sleeve", 0.4),))
    limb(name + "armL", (-1.5, 0, 1.92), (1, 1, 2), pose["armL"], [M["shirt"], M["skin"]], root, (lk.get("sleeve", 0.4),))
    limb(name + "legR", (0.5, 0, 0.05), (1, 1, 2), pose["legR"], [M["legs"], M["shoe"]], root, (0.78,))
    limb(name + "legL", (-0.5, 0, 0.05), (1, 1, 2), pose["legL"], [M["legs"], M["shoe"]], root, (0.78,))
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
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_x, scene.render.resolution_y = shot["size"]
    P = r2b if shot.get("space") == "roblox" else Vector
    world = bpy.data.worlds.new("w")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*lin(shot.get("ambient", "#5fc8ff")), 1)
    bg.inputs["Strength"].default_value = shot.get("ambientStrength", 0.9)

    map_objs = build_map(shot["map"]) if shot.get("map") else []
    for it in shot["objects"]:
        if "player" in it:  # a player on their own (standing, leaping)
            r = avatar("player%d" % len(bpy.data.objects), it["player"])
            k = it.get("scale", 1)
            r.scale = (k, k, k)
            r.rotation_euler = Euler([math.radians(a) for a in it.get("rot", (0, 0, 0))])
            r.location = P(it.get("loc", (0, 0, 0)))
            continue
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
            r.location = (sx, -sz + it.get("riderAlong", 0), sy + 0.5 + it.get("riderUp", 0))
            r.rotation_euler = Euler([math.radians(a) for a in it.get("riderRot", (0, 0, 0))])
            k = it.get("riderScale", 1.3)  # a touch bigger than true, so the player reads at thumbnail size
            r.scale = (k, k, k)
            r.parent = holder
        s = it.get("scale", 1)
        holder.scale = (s, s, s)
        holder.rotation_euler = Euler([math.radians(a) for a in it.get("rot", (0, 0, 0))])
        holder.location = P(it.get("loc", (0, 0, 0)))

    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = shot["camera"].get("lens", 35)
    cam_data.clip_end = 5000
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    look_at(cam, P(shot["camera"]["from"]), P(shot["camera"]["at"]))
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

    fog = shot.get("fog")
    if fog:
        for m in list(bpy.data.materials):
            if m.use_nodes:
                add_fog(m, fog["colour"], fog["start"], fog["end"])
    # the whole picture, then (with a map) the heroes alone on clear, for masks: glow, outline, bubbles in front
    scene.render.film_transparent = not map_objs
    scene.render.filepath = os.path.join(out_dir, shot["name"] + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", scene.render.filepath)
    if map_objs:
        for o in map_objs:
            o.hide_render = True
        scene.render.film_transparent = True
        scene.cycles.samples = max(8, scene.cycles.samples // 3)
        scene.render.filepath = os.path.join(out_dir, shot["name"] + "_hero.png")
        bpy.ops.render.render(write_still=True)
        print("rendered", scene.render.filepath)


for shot in json.load(open(shots_path)):
    if not only or shot["name"] in only:
        render_shot(shot)
