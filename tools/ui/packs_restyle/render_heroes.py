"""The pack fish for the packs-restyle mock-ups (docs/design/packs-restyle.md), rendered in Blender from each creature's
game GLB (art/creatures/<Name>/game/<Name>.glb) on a clear background, then cut to their outline with the icons' dark
edge. Two parts in one file: run with plain Python, it starts Blender on itself and then outlines what Blender wrote.

    python3 tools/ui/packs_restyle/render_heroes.py <work>/renders [size]      (size 1024 by default)

Writes <work>/renders/<Name>.png (outlined, what build.py uses), <Name>_plain.png and raw/<Name>.png. The angles were
picked from a contact sheet: head to the left and a little from below, the Kraken from its arms' side. The creatures'
vertex colours are sRGB values, so they go through a 2.2 gamma before the shader (else everything comes out pale).
Blender is heavy on a small PC: on Hugo's, run it as `heavy --mb 1800 -- python3 ...`.
"""
import math
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
# Name: (yaw, pitch) of the camera about the fish, degrees
ANGLES = {
    "GreatWhite": (130, -6),
    "Xiphactinus": (140, 5),
    "Kraken": (240, 25),
    "TheDevourer": (140, -6),
    "Otodus": (135, -4),
    "MoltenMegalodon": (130, -4),
    "BoneLeviathan": (130, 5),
}

try:
    import bpy  # noqa: F401
    IN_BLENDER = True
except ImportError:
    IN_BLENDER = False


def blender_part(out: str, size: int) -> None:
    import bpy
    from mathutils import Vector

    def light(name, energy, rot, colour=(1, 1, 1)):
        d = bpy.data.lights.new(name, "SUN")
        d.energy, d.color = energy, colour
        o = bpy.data.objects.new(name, d)
        bpy.context.scene.collection.objects.link(o)
        o.rotation_euler = [math.radians(a) for a in rot]

    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    for name, (yaw, pitch) in ANGLES.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        scene = bpy.context.scene
        scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else "BLENDER_EEVEE_NEXT"
        scene.render.resolution_x = scene.render.resolution_y = size
        scene.render.film_transparent = True
        scene.view_settings.view_transform = "Standard"
        world = bpy.data.worlds.new("W")
        scene.world = world
        world.use_nodes = True
        bg = world.node_tree.nodes["Background"]
        bg.inputs[0].default_value = (0.85, 0.9, 1.0, 1)
        bg.inputs[1].default_value = 0.35
        bpy.ops.import_scene.gltf(filepath=str(ROOT / "art/creatures" / name / "game" / f"{name}.glb"))
        for m in bpy.data.materials:
            if not m.use_nodes:
                continue
            nt = m.node_tree
            vc = next((n for n in nt.nodes if n.type == "VERTEX_COLOR"), None)
            bs = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if vc and bs:
                g = nt.nodes.new("ShaderNodeGamma")
                g.inputs[1].default_value = 2.2
                nt.links.new(vc.outputs[0], g.inputs[0])
                nt.links.new(g.outputs[0], bs.inputs["Base Color"])
                bs.inputs["Roughness"].default_value = 0.75
        pts = [o.matrix_world @ Vector(c) for o in scene.objects if o.type == "MESH" for c in o.bound_box]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        centre, radius = (lo + hi) / 2, (hi - lo).length / 2
        cam_d = bpy.data.cameras.new("C")
        cam_d.lens = 85
        cam = bpy.data.objects.new("C", cam_d)
        scene.collection.objects.link(cam)
        scene.camera = cam
        dist = radius / math.tan(cam_d.angle / 2) * 1.02
        y, p = math.radians(yaw), math.radians(pitch)
        cam.location = centre + Vector((math.cos(p) * math.cos(y), math.cos(p) * math.sin(y), math.sin(p))) * dist
        cam.rotation_euler = (centre - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam_d.clip_end = dist * 4
        light("Key", 2.0, (50, 0, yaw + 50))
        light("Fill", 0.5, (70, 0, yaw + 160), (0.8, 0.9, 1.0))
        light("Rim", 3.0, (-60, 0, yaw + 270))
        scene.render.filepath = os.path.join(out, "raw", f"{name}.png")
        bpy.ops.render.render(write_still=True)


def outline_part(out: Path) -> None:
    from PIL import Image, ImageFilter

    for name in ANGLES:
        im = Image.open(out / "raw" / f"{name}.png").convert("RGBA")
        im = im.crop(im.getchannel("A").getbbox())
        pad = 40
        big = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad), (0, 0, 0, 0))
        big.paste(im, (pad, pad))
        edge = big.getchannel("A").point(lambda v: 255 if v > 40 else 0)
        edge = edge.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(1.2))
        ink = Image.new("RGBA", big.size, (22, 18, 38, 255))
        ink.putalpha(edge)
        ink.alpha_composite(big)
        ink.crop(ink.getchannel("A").getbbox()).save(out / f"{name}.png")
        big.crop(big.getchannel("A").getbbox()).save(out / f"{name}_plain.png")


if __name__ == "__main__":
    if IN_BLENDER:
        args = sys.argv[sys.argv.index("--") + 1:]
        blender_part(args[0], int(args[1]))
    else:
        out = Path(sys.argv[1])
        size = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
        (out / "raw").mkdir(parents=True, exist_ok=True)
        blender = os.environ.get("BLENDER") or shutil.which("blender")
        subprocess.run([blender, "-b", "--python", __file__, "--", str(out), str(size)], check=True)
        outline_part(out)
        print(f"{len(ANGLES)} fish in {out}")
