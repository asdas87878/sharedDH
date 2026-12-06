"""Perf round 2 (docs/perf/round2.md, section 5): a creature's game GLB as ONE skinned body and ONE skinned glow, for a
tank fish of 2 parts and a bone a part instead of a MeshPart and a Motor6D a part.

  blender --background --python tools/blender/skin_export.py -- <game.glb> <Creatures/<Id>.json> <out.glb>

In: the game mesh voxel_kit.py --export wrote (one object to a part, origin at its pivot, vertex colours, the glowing
faces split off as <Part>_Glow) and the creature's rig (src/shared/Creatures/<Id>.json: each part's parent and pivot,
which whole parts glow). Out, one GLB with:
  - an armature "Rig", a bone a jointed part, named as the part, its head at the part's pivot and pointing straight up
    (so in the GLB every joint is unturned: its place is the pivot, nothing else), parented as the rig's parts are;
  - "Body": every part that doesn't glow, joined;
  - "Glow": every object the rig's Glow lists (<Part>_Glow twins and whole glowing parts), joined (Neon in the game);
  - each corner weighted 1.0 to its own part's bone (a _Glow twin to its part's): never automatic weights, so every
    part stays exactly as rigid as the Motor6D rig's, and the look can't change.
The same export settings as voxel_kit.py's game GLB (Y up, vertex colours, no materials, no animation).
"""
import json
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1 :]
SRC, RIG, OUT = argv[0], argv[1], argv[2]
rig = json.load(open(RIG, encoding="utf-8"))
parts = [(row[0], row[1], row[2:5]) for row in rig["Parts"]]  # name, parent ("" = the root), pivot (+Y up, -Z head)
names = {p[0] for p in parts}
# what is Neon in the game: exactly the objects the rig's Glow lists (FishModel.fromRig), whole parts and _Glow twins
glowing = set(rig.get("Glow", []))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]


def owner(name):
    """The bone a mesh object rides on: its own part's, a _Glow twin its part's"""
    base = name[: -len("_Glow")] if name.endswith("_Glow") else name
    if base not in names:
        raise SystemExit("no rig part for mesh object " + name)
    return base


def to_blender(v):  # the GLB's +Y up, -Z forward -> Blender's +Z up (as the importer turns it)
    return (v[0], -v[2], v[1])


# the armature, every bone unturned (straight up in Blender = +Y in the GLB, the identity in the game)
arm_data = bpy.data.armatures.new("Rig")
arm = bpy.data.objects.new("Rig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
made = {}
for name, parent, pivot in parts:
    b = arm_data.edit_bones.new(name)
    h = to_blender(pivot)
    b.head = h
    b.tail = (h[0], h[1], h[2] + 0.5)
    b.roll = 0
    made[name] = b
for name, parent, _ in parts:
    if parent:
        made[name].parent = made[parent]
        made[name].use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")

# each mesh object: its transform applied (into the creature's space), a group for its bone, weight 1 everywhere
bodies, glows = [], []
for o in objs:
    o.parent = None if o.parent is None else o.parent
for o in objs:
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
for o in objs:
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.vertex_groups.clear()
    g = o.vertex_groups.new(name=owner(o.name))
    g.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    (glows if o.name in glowing else bodies).append(o)


def join(group, name):
    if not group:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in group:
        o.select_set(True)
    bpy.context.view_layer.objects.active = group[0]
    if len(group) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = name
    o.parent = arm
    mod = o.modifiers.new("Rig", "ARMATURE")
    mod.object = arm
    return o


body = join(bodies, "Body")
glow = join(glows, "Glow")
for o in list(bpy.context.scene.objects):
    if o.type == "EMPTY":
        bpy.data.objects.remove(o)

bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
for o in (body, glow):
    if o:
        o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_apply=False,
                          export_animations=False, export_vertex_color="ACTIVE", export_materials="NONE",
                          export_skins=True, export_def_bones=False)
print("SKIN_EXPORT", json.dumps({"out": OUT, "bones": len(parts), "body": len(bodies), "glow": len(glows),
                                 "bodyVerts": len(body.data.vertices) if body else 0,
                                 "glowVerts": len(glow.data.vertices) if glow else 0}))
