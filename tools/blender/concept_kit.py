"""Concept renders for areas and their fish, built roughly from boxes in the voxel kit's language (big blocks, slopes as
turned blocks, fins as two or three angled boxes). Made for docs/design/next-areas.md: these are sketches to pick from,
not gate-passed models, and nothing here goes into the game.

    blender --background --python tools/blender/concept_kit.py -- <areas.py> <out folder> [--only 1A,2B] [--fast]

<areas.py> (art/concepts/next-areas/areas.py) holds the options as data plus a few small build functions; it never
imports bpy, so the sheet script can read the same file. For every option this writes
<out>/<id>/vignette.png (a stretch of lane with its props, its fish and a rider) and <out>/<id>/fish_<n>.png (each fish
alone, three-quarter view).

Fog is Roblox's classic linear fog done in the shader (each surface fades to the fog colour between FogStart and FogEnd
from the camera), with no Atmosphere, as the game does underwater (tools/studio/depth_look_test.luau)."""

import importlib.util
import math
import os
import random
import sys
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit_common as kc  # noqa: E402  (the voxel kit's colour handling)


def rgb(h):
    """'#rrggbb' or (r, g, b) 0-255 -> linear (r, g, b, 1)"""
    if isinstance(h, str):
        return kc.hex_rgba(h)
    return tuple(kc.srgb_to_linear(c / 255) for c in h) + (1.0,)


# ================================================================ the scene: boxes batched into one mesh per material
class Scene:
    def __init__(self, fog=None, ambient="#9090a0", sky=None, sun=None, samples=32):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.scene = bpy.context.scene
        for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
            try:
                self.scene.render.engine = engine
                break
            except TypeError:
                pass
        self.scene.view_settings.view_transform = "Standard"
        self.scene.view_settings.look = "None"
        try:
            self.scene.eevee.taa_render_samples = samples
        except AttributeError:
            pass
        self.fog = fog  # (colour, start, end, most) or None
        self.batches = {}  # material key -> bmesh
        self.mats = {}
        self.stack = [Matrix.Identity(4)]
        self.track = None  # world points recorded while framing one fish
        self.mode = None  # None, "wire", "checker", "glitch": how box() draws
        self.mode_args = {}
        self.rng = random.Random(7)
        self._world(sky or (fog[0] if fog else "#808080"), ambient)
        if sun:
            self.add_sun(*sun)

    # ------------------------------------------------ world and light
    def _world(self, sky, ambient):
        w = bpy.data.worlds.new("World")
        self.scene.world = w
        w.use_nodes = True
        nt = w.node_tree
        nt.nodes.clear()
        out = nt.nodes.new("ShaderNodeOutputWorld")
        cam_bg = nt.nodes.new("ShaderNodeBackground")
        cam_bg.inputs["Color"].default_value = rgb(sky)
        amb = nt.nodes.new("ShaderNodeBackground")
        amb.inputs["Color"].default_value = rgb(ambient)
        lp = nt.nodes.new("ShaderNodeLightPath")
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(lp.outputs["Is Camera Ray"], mix.inputs[0])
        nt.links.new(amb.outputs[0], mix.inputs[1])
        nt.links.new(cam_bg.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])

    def add_sun(self, colour, energy=3.0, rot=(50, 10, 30)):
        d = bpy.data.lights.new("Sun", "SUN")
        d.color = rgb(colour)[:3]
        d.energy = energy
        d.angle = math.radians(8)
        o = bpy.data.objects.new("Sun", d)
        o.rotation_euler = Euler([math.radians(a) for a in rot])
        self.scene.collection.objects.link(o)

    def add_point(self, loc, colour, power=2000, radius=40):
        d = bpy.data.lights.new("Lamp", "POINT")
        d.color = rgb(colour)[:3]
        d.energy = power
        d.shadow_soft_size = 2
        try:
            d.use_custom_distance = True
            d.cutoff_distance = radius
        except AttributeError:
            pass
        o = bpy.data.objects.new("Lamp", d)
        o.location = self.stack[-1] @ Vector(loc)
        self.scene.collection.objects.link(o)

    # ------------------------------------------------ materials (fog in the shader)
    def mat(self, colour, glow=0.0, alpha=1.0):
        key = (str(colour), round(glow, 2), round(alpha, 2))
        if key in self.mats:
            return key
        m = bpy.data.materials.new("m%d" % len(self.mats))
        m.use_nodes = True
        nt = m.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        out = nt.nodes.get("Material Output")
        c = rgb(colour)
        bsdf.inputs["Base Color"].default_value = c
        bsdf.inputs["Roughness"].default_value = 0.8
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.15
        if glow:
            bsdf.inputs["Emission Color"].default_value = c
            bsdf.inputs["Emission Strength"].default_value = glow
        if alpha < 1:
            bsdf.inputs["Alpha"].default_value = alpha
            try:
                m.surface_render_method = "BLENDED"
            except AttributeError:
                pass
        surface = bsdf.outputs[0]
        if self.fog:
            fcol, start, end, most = self.fog
            cd = nt.nodes.new("ShaderNodeCameraData")
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.clamp = True
            mr.inputs["From Min"].default_value = start
            mr.inputs["From Max"].default_value = end
            mr.inputs["To Min"].default_value = 0.0
            mr.inputs["To Max"].default_value = most * (0.55 if glow >= 1.5 else 1.0)
            nt.links.new(cd.outputs["View Distance"], mr.inputs["Value"])
            em = nt.nodes.new("ShaderNodeEmission")
            em.inputs["Color"].default_value = rgb(fcol)
            mix = nt.nodes.new("ShaderNodeMixShader")
            nt.links.new(mr.outputs[0], mix.inputs[0])
            nt.links.new(surface, mix.inputs[1])
            nt.links.new(em.outputs[0], mix.inputs[2])
            surface = mix.outputs[0]
        nt.links.new(surface, out.inputs["Surface"])
        self.mats[key] = m
        return key

    # ------------------------------------------------ transforms
    @contextmanager
    def at(self, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
        s = scale if isinstance(scale, (tuple, list)) else (scale, scale, scale)
        m = Matrix.LocRotScale(Vector(loc), Euler([math.radians(a) for a in rot]), Vector(s))
        self.stack.append(self.stack[-1] @ m)
        try:
            yield
        finally:
            self.stack.pop()

    @contextmanager
    def drawing(self, mode, **args):
        old, old_args = self.mode, self.mode_args
        self.mode, self.mode_args = mode, args
        try:
            yield
        finally:
            self.mode, self.mode_args = old, old_args

    # ------------------------------------------------ primitives
    def _bm(self, key):
        if key not in self.batches:
            self.batches[key] = bmesh.new()
        return self.batches[key]

    def _poly(self, pts_world, faces, key):
        bm = self._bm(key)
        vs = [bm.verts.new(p) for p in pts_world]
        for f in faces:
            try:
                bm.faces.new([vs[i] for i in f])
            except ValueError:
                pass
        if self.track is not None:
            self.track.extend(pts_world)

    BOX_FACES = ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))

    def box(self, c, s, col, rot=None, glow=0.0, alpha=1.0, _raw=False):
        """a box centred on c, size s, turned by rot (degrees) about its own centre"""
        if not _raw and self.mode:
            return self._box_mode(c, s, col, rot, glow, alpha)
        m = self.stack[-1] @ Matrix.LocRotScale(
            Vector(c), Euler([math.radians(a) for a in (rot or (0, 0, 0))]), Vector((abs(s[0]), abs(s[1]), abs(s[2])))
        )
        pts = [m @ Vector((x, y, z)) for x in (-0.5, 0.5) for y in (-0.5, 0.5) for z in (-0.5, 0.5)]
        self._poly(pts, self.BOX_FACES, self.mat(col, glow, alpha))

    def _box_mode(self, c, s, col, rot, glow, alpha):
        if self.mode == "wire":  # only the edges, as thin glowing bars
            t = self.mode_args.get("t", 0.25)
            wc = self.mode_args.get("colour", col)
            with self.at(c, rot or (0, 0, 0)):
                hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2
                for y in (-hy, hy):
                    for z in (-hz, hz):
                        self.box((0, y, z), (s[0] + t, t, t), wc, glow=2.5, _raw=True)
                for x in (-hx, hx):
                    for z in (-hz, hz):
                        self.box((x, 0, z), (t, s[1] + t, t), wc, glow=2.5, _raw=True)
                    for y in (-hy, hy):
                        self.box((x, y, 0), (t, t, s[2] + t), wc, glow=2.5, _raw=True)
            return
        # checker / glitch: the box cut into cubes of a set size
        cell = self.mode_args.get("cell", 1.0)
        n = [max(1, round(abs(v) / cell)) for v in s]
        d = [s[i] / n[i] for i in range(3)]
        with self.at(c, rot or (0, 0, 0)):
            for i in range(n[0]):
                for j in range(n[1]):
                    for k in range(n[2]):
                        if 0 < i < n[0] - 1 and 0 < j < n[1] - 1 and 0 < k < n[2] - 1:
                            continue  # inside: never seen
                        p = [-s[0] / 2 + (i + 0.5) * d[0], -s[1] / 2 + (j + 0.5) * d[1], -s[2] / 2 + (k + 0.5) * d[2]]
                        colour, g = col, glow
                        if self.mode == "checker":
                            if (i + j + k) % 2:
                                colour, g = self.mode_args.get("a", "#ff2bd6"), 1.2
                            else:
                                colour = self.mode_args.get("b", "#16121c")
                        else:  # glitch: a few cubes pushed out, some lost, some lit
                            r = self.rng.random()
                            if r < self.mode_args.get("lose", 0.08):
                                continue
                            if r < 0.22:
                                p[1] += self.rng.choice((-1, 1)) * d[1] * 0.6
                                p[0] += self.rng.choice((-1, 1)) * d[0] * 0.4
                            if r > 0.9:
                                colour, g = self.rng.choice(self.mode_args.get("lit", ["#3bff6e", "#3be8ff", "#ff2bd6"])), 2.0
                        self.box(p, d, colour, glow=g, alpha=alpha, _raw=True)

    def beam(self, p0, p1, w, t, col, flat="y", glow=0.0, alpha=1.0, roll=0.0):
        """a whole block turned to run from p0 to p1: w across, t thick. flat='y': its thin side faces sideways (a fin
        seen from the side); flat='z': its thin side faces up (a flipper, a wing)"""
        p0, p1 = Vector(p0), Vector(p1)
        along = p1 - p0
        L = along.length
        if L < 1e-6:
            return
        x = along.normalized()
        up = Vector((0, 0, 1)) if flat == "y" else Vector((0, 1, 0))
        if abs(x.dot(up)) > 0.98:
            up = Vector((1, 0, 0))
        y = up.cross(x).normalized() if flat == "y" else x.cross(up).normalized()
        z = x.cross(y).normalized()
        if roll:
            q = Matrix.Rotation(math.radians(roll), 3, x)
            y, z = q @ y, q @ z
        if flat == "y":  # thin along y, wide along z
            sy, sz = t, w
        else:  # thin along z (the turned 'up'), wide along y
            sy, sz = w, t
        rotm = Matrix((x, y, z)).transposed().to_4x4()
        m = self.stack[-1] @ Matrix.Translation((p0 + p1) / 2) @ rotm @ Matrix.Diagonal((L, sy, sz, 1))
        if self.mode == "wire":
            # draw the turned block's 12 edges
            pts = [m @ Vector((a, b, cc)) for a in (-0.5, 0.5) for b in (-0.5, 0.5) for cc in (-0.5, 0.5)]
            tt = self.mode_args.get("t", 0.25)
            wc = self.mode_args.get("colour", col)
            for i, j in ((0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)):
                self._edge(pts[i], pts[j], tt, wc)
            return
        pts = [m @ Vector((a, b, cc)) for a in (-0.5, 0.5) for b in (-0.5, 0.5) for cc in (-0.5, 0.5)]
        self._poly(pts, self.BOX_FACES, self.mat(col, glow, alpha))

    def _edge(self, a, b, t, col):
        old = self.stack
        self.stack = [Matrix.Identity(4)]
        mode = self.mode
        self.mode = None
        self.beam(a, b, t, t, col, glow=2.5)
        self.mode = mode
        self.stack = old

    def spike(self, base, apex, r, col, glow=0.0, square=True):
        """a four-sided point: a square base of half-size r round `base`, its tip at `apex`"""
        base, apex = Vector(base), Vector(apex)
        x = (apex - base).normalized()
        up = Vector((0, 0, 1)) if abs(x.z) < 0.9 else Vector((1, 0, 0))
        y = up.cross(x).normalized()
        z = x.cross(y)
        m = self.stack[-1]
        corners = [base + (y * a + z * b) * r for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        pts = [m @ p for p in corners] + [m @ apex]
        self._poly(pts, ((0, 1, 2, 3), (0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)), self.mat(col, glow))

    def prism(self, outline, y0, y1, col, glow=0.0, alpha=1.0):
        """a flat plate: the convex polygon outline [(x, z), ...] pushed from y0 to y1 (a fin, a sail)"""
        m = self.stack[-1]
        n = len(outline)
        pts = [m @ Vector((x, y0, z)) for x, z in outline] + [m @ Vector((x, y1, z)) for x, z in outline]
        faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
        faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self._poly(pts, faces, self.mat(col, glow, alpha))

    def ring(self, c, radius, size, n, col, glow=0.0, plane="yz", lit=None, lit_col=None):
        """n blocks round a circle (a halo, a loading ring, a porthole)"""
        for i in range(n):
            a = 2 * math.pi * i / n
            if plane == "yz":
                p = (c[0], c[1] + radius * math.cos(a), c[2] + radius * math.sin(a))
                rot = (math.degrees(a), 0, 0)
            elif plane == "xz":
                p = (c[0] + radius * math.cos(a), c[1], c[2] + radius * math.sin(a))
                rot = (0, -math.degrees(a), 0)
            else:
                p = (c[0] + radius * math.cos(a), c[1] + radius * math.sin(a), c[2])
                rot = (0, 0, math.degrees(a))
            colour, g = col, glow
            if lit is not None and i in lit:
                colour, g = lit_col or col, 3.0
            self.box(p, size, colour, rot=rot, glow=g)

    # ------------------------------------------------ out
    def flush(self):
        for i, (key, bm) in enumerate(self.batches.items()):
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            me = bpy.data.meshes.new("b%d" % i)
            bm.to_mesh(me)
            bm.free()
            me.materials.append(self.mats[key])
            ob = bpy.data.objects.new("b%d" % i, me)
            self.scene.collection.objects.link(ob)
        self.batches = {}

    def camera(self, loc, target, lens=28, ortho=None):
        cam = bpy.data.cameras.new("Cam")
        cam.clip_end = 6000
        if ortho:
            cam.type = "ORTHO"
            cam.ortho_scale = ortho
        else:
            cam.lens = lens
        o = bpy.data.objects.new("Cam", cam)
        self.scene.collection.objects.link(o)
        o.location = loc
        d = Vector(target) - Vector(loc)
        o.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        self.scene.camera = o
        return o

    def render(self, path, w, h):
        self.flush()
        r = self.scene.render
        r.resolution_x, r.resolution_y = w, h
        r.resolution_percentage = 100
        r.filepath = os.path.abspath(path)
        r.image_settings.file_format = "PNG"
        os.makedirs(os.path.dirname(r.filepath), exist_ok=True)
        bpy.ops.render.render(write_still=True)


# ================================================================ eyes, the shared touch
def eye(S, x, y, z, size, style="plain", c=None):
    """a pair of eyes on the sides at ±y. plain: white and a black pupil; halo: a dark pupil with a thin soft glow round
    it (the Legendaries); glow: the whole eye lit (a few Mythics); none-white: a dark bead"""
    c = c or {}
    for sg in (1, -1):
        yy = sg * y
        if style == "glow":
            S.box((x, yy, z), (size, size * 0.3, size), c.get("eye", "#fff27a"), glow=4.0)
        elif style == "halo":
            S.box((x, yy, z), (size * 1.25, size * 0.2, size * 1.25), c.get("halo", "#9ff7ff"), glow=2.5)
            S.box((x, yy + sg * size * 0.1, z), (size * 0.8, size * 0.25, size * 0.8), "#141018")
        elif style == "bead":
            S.box((x, yy, z), (size, size * 0.3, size), c.get("eye", "#141018"))
        elif style == "closed":
            S.box((x, yy, z), (size * 1.4, size * 0.2, size * 0.18), "#2a2430")
        else:
            S.box((x, yy, z), (size, size * 0.24, size), "#ffffff")
            S.box((x + size * 0.12, yy + sg * size * 0.08, z), (size * 0.55, size * 0.25, size * 0.6), "#141018")


def C(c, k, d):
    return c.get(k, c.get(d, "#888888")) if isinstance(d, str) and not d.startswith("#") else c.get(k, d)


# ================================================================ body plans (head toward +X, up +Z, centred)
def fish(S, L, c, depth=0.42, width=0.24, tail="fork", eye_style="plain", stripes=(), dorsal="tri", lobes=False,
         snout=0.0, big_tail=1.0, belly=True):
    H, W = L * depth, L * width
    main, fin = c["main"], C(c, "fin", "main")
    S.box((0.3 * L, 0, -0.02 * H), (0.22 * L, 0.86 * W, 0.84 * H), main)  # head
    S.box((0.44 * L, 0, -0.1 * H), (0.08 * L, 0.6 * W, 0.5 * H), C(c, "head", "main"))  # face
    if snout:
        S.beam((0.46 * L, 0, -0.08 * H), (0.46 * L + snout * L, 0, -0.1 * H), 0.16 * H, 0.3 * W, C(c, "snout", "main"))
    S.box((0.05 * L, 0, 0), (0.3 * L, W, H), main)  # middle
    S.box((-0.17 * L, 0, 0.03 * H), (0.16 * L, 0.74 * W, 0.7 * H), main)  # back of the body
    S.box((-0.3 * L, 0, 0.05 * H), (0.12 * L, 0.42 * W, 0.34 * H), main)  # stem
    if belly:
        S.box((0.12 * L, 0, -0.39 * H), (0.5 * L, 1.04 * W * 0.9, 0.24 * H), C(c, "belly", "main"))
    for x in stripes:
        S.box((x * L, 0, 0.02 * H), (0.05 * L, W * 1.04, H * 1.02), C(c, "accent", "main"))
    tl = big_tail
    if tail == "fork":
        S.beam((-0.32 * L, 0, 0.08 * H), (-0.5 * L * tl, 0, 0.5 * H * tl), 0.34 * H, 0.14 * W, fin)
        S.beam((-0.32 * L, 0, 0.0), (-0.5 * L * tl, 0, -0.4 * H * tl), 0.34 * H, 0.14 * W, fin)
        if lobes:  # the coelacanth's little third lobe
            S.beam((-0.34 * L, 0, 0.05 * H), (-0.5 * L, 0, 0.05 * H), 0.14 * H, 0.1 * W, fin)
    elif tail == "fan":
        S.prism([(-0.34 * L, 0.2 * H), (-0.34 * L, -0.1 * H), (-0.5 * L * tl, -0.45 * H * tl), (-0.5 * L * tl, 0.6 * H * tl)],
                -0.05 * W, 0.05 * W, fin)
    elif tail == "whip":
        S.beam((-0.33 * L, 0, 0.05 * H), (-0.62 * L, 0, 0.0), 0.08 * H, 0.08 * W, fin)
        S.beam((-0.6 * L, 0, 0.0), (-0.85 * L, 0, -0.05 * H), 0.04 * H, 0.05 * W, fin)
    if dorsal == "tri":
        S.prism([(0.16 * L, 0.48 * H), (-0.12 * L, 0.48 * H), (-0.08 * L, 0.88 * H)], -0.05 * W, 0.05 * W, fin)
    elif dorsal == "sail":
        S.prism([(0.26 * L, 0.45 * H), (-0.2 * L, 0.4 * H), (-0.1 * L, 1.7 * H), (0.12 * L, 1.85 * H)], -0.04 * W, 0.04 * W,
                C(c, "sail", "fin"), glow=c.get("sail_glow", 0.0))
    for sg in (1, -1):  # side fins
        root = (0.17 * L, sg * 0.45 * W, -0.18 * H)
        S.beam(root, (0.04 * L, sg * 0.8 * W, -0.38 * H), 0.2 * H, 0.06 * L, fin, flat="z")
        if lobes:  # fins on fleshy stalks
            S.beam((-0.02 * L, sg * 0.38 * W, -0.38 * H), (-0.14 * L, sg * 0.6 * W, -0.62 * H), 0.1 * H, 0.06 * L, fin,
                   flat="z")
    eye(S, 0.36 * L, 0.43 * W, 0.12 * H, 0.15 * H, eye_style, c)
    S.box((0.485 * L, 0, -0.2 * H), (0.02 * L, 0.4 * W, 0.06 * H), "#2a1c24")  # mouth line
    return {"top": 0.5 * H, "L": L, "H": H, "W": W}


def shark(S, L, c, depth=0.22, width=0.2, eye_style="plain", tail_long=1.0, dorsal=True, gills=True, teeth=True):
    H, W = L * depth, L * width
    main, fin = c["main"], C(c, "fin", "main")
    S.beam((0.32 * L, 0, 0.0), (0.5 * L, 0, -0.06 * H), 0.62 * H, 0.66 * W, C(c, "snout", "main"))  # snout, turned
    S.box((0.24 * L, 0, -0.02 * H), (0.18 * L, 0.92 * W, 0.9 * H), main)
    S.box((0.04 * L, 0, 0), (0.26 * L, W, H), main)
    S.box((-0.16 * L, 0, 0.04 * H), (0.16 * L, 0.72 * W, 0.68 * H), main)
    S.box((-0.29 * L, 0, 0.06 * H), (0.12 * L, 0.4 * W, 0.34 * H), main)
    S.box((0.14 * L, 0, -0.38 * H), (0.5 * L, 0.94 * W, 0.26 * H), C(c, "belly", "main"))
    S.beam((-0.32 * L, 0, 0.1 * H), (-0.32 * L - 0.26 * L * tail_long, 0, 0.1 * H + 0.9 * H * min(tail_long, 1.6)),
           0.22 * H, 0.1 * W, fin)
    S.beam((-0.32 * L, 0, 0.0), (-0.47 * L, 0, -0.5 * H), 0.2 * H, 0.1 * W, fin)
    if dorsal:
        S.prism([(0.12 * L, 0.48 * H), (-0.08 * L, 0.48 * H), (-0.07 * L, 1.25 * H)], -0.05 * W, 0.05 * W, fin)
    for sg in (1, -1):
        S.beam((0.16 * L, sg * 0.42 * W, -0.32 * H), (0.0, sg * 1.15 * W, -0.75 * H), 0.3 * H, 0.06 * L, fin, flat="z")
        if gills:
            for i in range(3):
                S.box((0.2 * L - i * 0.025 * L, sg * 0.47 * W, -0.05 * H), (0.008 * L, 0.04 * W, 0.4 * H), "#2a2a36")
    eye(S, 0.34 * L, 0.36 * W, 0.12 * H, 0.14 * H, eye_style, c)
    S.box((0.44 * L, 0, -0.38 * H), (0.12 * L, 0.5 * W, 0.08 * H), "#3a1a24")  # mouth
    if teeth:
        for i in range(4):
            for sg in (1, -1):
                S.spike((0.4 * L + i * 0.022 * L, sg * 0.18 * W, -0.36 * H), (0.4 * L + i * 0.022 * L, sg * 0.18 * W, -0.47 * H),
                        0.012 * L, "#ffffff")
    return {"top": 0.5 * H, "L": L, "H": H, "W": W}


def whale(S, L, c, depth=0.28, width=0.3, head="block", eye_style="bead", flippers=0.25, grooves=True):
    H, W = L * depth, L * width
    main, fin = c["main"], C(c, "fin", "main")
    hz = 0.05 * H if head != "melon" else 0.12 * H
    hh = 0.95 * H if head != "melon" else 1.15 * H
    if head == "bow":  # the bowhead's great arched mouth
        S.box((0.3 * L, 0, 0.1 * H), (0.32 * L, 0.95 * W, 1.15 * H), main)
        S.box((0.32 * L, 0, -0.3 * H), (0.28 * L, 0.98 * W, 0.4 * H), C(c, "chin", "belly"))
    else:
        S.box((0.3 * L, 0, hz), (0.3 * L, 0.92 * W, hh), main)
    if head == "melon":
        S.box((0.45 * L, 0, 0.05 * H), (0.08 * L, 0.7 * W, 0.7 * H), main)
    S.box((0.03 * L, 0, 0), (0.26 * L, W, H), main)
    S.box((-0.17 * L, 0, 0.06 * H), (0.16 * L, 0.7 * W, 0.66 * H), main)
    S.box((-0.3 * L, 0, 0.1 * H), (0.12 * L, 0.42 * W, 0.36 * H), main)
    S.box((0.15 * L, 0, -0.4 * H), (0.55 * L, 0.96 * W, 0.24 * H), C(c, "belly", "main"))
    if grooves:
        for i in range(4):
            S.box((0.15 * L, (i - 1.5) * 0.2 * W, -0.525 * H), (0.48 * L, 0.03 * W, 0.03 * H), C(c, "groove", "#c8c0c0"))
    for sg in (1, -1):  # flukes, flat
        S.beam((-0.35 * L, 0, 0.1 * H), (-0.48 * L, sg * 0.3 * W * 1.6, 0.12 * H), 0.16 * L, 0.05 * H, fin, flat="z")
        S.beam((0.18 * L, sg * 0.45 * W, -0.25 * H), (0.18 * L - flippers * 0.6 * L, sg * (0.5 * W + flippers * L * 0.7),
               -0.55 * H), 0.08 * L, 0.04 * H, C(c, "flipper", "fin"), flat="z")
    S.prism([(-0.12 * L, 0.48 * H), (-0.22 * L, 0.4 * H), (-0.2 * L, 0.72 * H)], -0.04 * W, 0.04 * W, fin)
    eye(S, 0.36 * L, 0.47 * W, -0.12 * H, 0.08 * H, eye_style, c)
    S.box((0.42 * L, 0, -0.22 * H), (0.2 * L, 0.95 * W, 0.03 * H), "#2a1c24")  # mouth line
    return {"top": 0.5 * H + (0.1 * H if head == "bow" else 0), "L": L, "H": H, "W": W}


def serpent(S, L, c, n=10, thick=0.09, wave=0.06, eye_style="halo", ridge=True, belly=True, glow_line=None, head=1.3,
            jaw=True, crest=None, flat=1.0, fin_ribbon=None):
    seg = L / n
    pts = []
    for i in range(n + 1):
        x = 0.5 * L - i * seg
        y = wave * L * math.sin(i * 0.9)
        pts.append(Vector((x, y, 0.0)))
    for i in range(n):
        a, b = pts[i], pts[i + 1]
        r = thick * L * (1.0 - 0.62 * i / n)
        mid = (a + b) / 2
        yaw = math.degrees(math.atan2((a - b).y, (a - b).x))
        S.box(mid, (seg * 1.15, r, r * flat), c["main"], rot=(0, 0, yaw))
        if belly:
            S.box(mid + Vector((0, 0, -r * flat * 0.38)), (seg * 1.05, r * 1.04, r * flat * 0.3), C(c, "belly", "main"),
                  rot=(0, 0, yaw))
        if ridge and i % 1 == 0 and i < n - 1:
            S.spike(mid + Vector((0, 0, r * flat * 0.45)), mid + Vector((-seg * 0.3, 0, r * flat * 0.45 + r * 0.7)), r * 0.18,
                    C(c, "ridge", "main"), glow=c.get("ridge_glow", 0.0))
        if glow_line:
            S.box(mid + Vector((0, 0, r * flat * 0.05)), (seg * 1.1, r * 1.06, r * 0.1), glow_line, rot=(0, 0, yaw), glow=2.5)
        if fin_ribbon:
            S.box(mid + Vector((0, 0, r * flat * 0.5 + r * 0.25)), (seg * 1.1, r * 0.12, r * 0.6), fin_ribbon,
                  rot=(0, 0, yaw), glow=c.get("ribbon_glow", 0.0))
    r0 = thick * L * head
    hp = pts[0] + Vector((r0 * 0.5, 0, 0))
    S.box(hp, (r0 * 1.2, r0 * 0.85, r0 * 0.75 * flat), C(c, "head", "main"))
    S.beam(hp + Vector((r0 * 0.4, 0, -0.05 * r0)), hp + Vector((r0 * 1.2, 0, -0.12 * r0)), r0 * 0.45, r0 * 0.6,
           C(c, "head", "main"))
    if jaw:
        S.beam(hp + Vector((0, 0, -0.35 * r0)), hp + Vector((r0 * 1.05, 0, -0.45 * r0)), r0 * 0.22, r0 * 0.55,
               C(c, "belly", "main"))
    if crest:
        for k in range(3):
            S.beam(hp + Vector((-r0 * 0.2 * k, 0, r0 * 0.35)), hp + Vector((-r0 * (0.6 + 0.5 * k), 0, r0 * (1.2 + 0.25 * k))),
                   r0 * 0.25, r0 * 0.12, crest, glow=c.get("crest_glow", 0.0))
    eye(S, hp.x + r0 * 0.3, r0 * 0.43, hp.z + r0 * 0.15, r0 * 0.3, eye_style, c)
    return {"top": thick * L * 0.5, "L": L, "H": thick * L, "W": thick * L, "pts": pts}


def ray(S, L, c, eye_style="plain", pointy=False, spots=None, tail=0.6, span=1.0):
    main, belly = c["main"], C(c, "belly", "main")
    T = 0.09 * L
    S.box((0.02 * L, 0, 0), (0.46 * L, 0.26 * L, T), main)
    S.box((0.02 * L, 0, -T * 0.55), (0.44 * L, 0.24 * L, T * 0.2), belly)
    steps = [(0.2, 0.36, 0.15, 0.75), (0.32, 0.24, 0.12, 0.55), (0.42, 0.13, 0.1, 0.38)]
    for yf, xs, ys, tf in steps:
        for sg in (1, -1):
            S.box((0.0 - yf * 0.12 * L, sg * yf * L * span, 0), (xs * L, ys * L * span, T * tf), main)
    if pointy:
        S.beam((0.2 * L, 0, 0.0), (0.36 * L, 0, -0.02 * L), 0.08 * L, 0.12 * L, C(c, "head", "main"))
    S.beam((-0.2 * L, 0, 0.0), (-0.2 * L - tail * L, 0, 0.02 * L), 0.03 * L, 0.03 * L, C(c, "tail", "main"))
    for sg in (1, -1):
        S.box((0.18 * L, sg * 0.06 * L, T * 0.55), (0.05 * L, 0.05 * L, 0.04 * L), "#ffffff")
        S.box((0.19 * L, sg * 0.06 * L, T * 0.62), (0.03 * L, 0.03 * L, 0.04 * L), "#141018")
    if spots:
        rr = random.Random(3)
        for _ in range(14):
            sx, sy = rr.uniform(-0.25, 0.2) * L, rr.uniform(-0.38, 0.38) * L * span
            S.box((sx, sy, T * (0.4 if abs(sy) < 0.15 * L else 0.25)), (0.035 * L, 0.035 * L, 0.02 * L), spots,
                  glow=c.get("spot_glow", 0.0))
    return {"top": T * 0.5, "L": L, "H": T, "W": L}


def jelly(S, L, c, arms=4, tent=8, alpha=0.7):
    W = 0.62 * L
    g = c.get("glow", 1.2)
    for i, (f, h) in enumerate([(1.0, 0.13), (0.86, 0.13), (0.62, 0.12), (0.34, 0.08)]):
        S.box((0, 0, 0.2 * L + sum([0.13, 0.13, 0.12, 0.08][:i]) * L), (W * f, W * f, h * L), c["main"], glow=g * 0.5,
              alpha=alpha)
    S.box((0, 0, 0.18 * L), (W * 0.7, W * 0.7, 0.06 * L), C(c, "inner", "main"), glow=g)
    for k in range(arms):
        a = 2 * math.pi * k / arms + 0.4
        p = Vector((math.cos(a) * W * 0.12, math.sin(a) * W * 0.12, 0.17 * L))
        q = p + Vector((math.cos(a) * W * 0.12, math.sin(a) * W * 0.12, -0.35 * L))
        r = q + Vector((-math.cos(a) * W * 0.1, -math.sin(a) * W * 0.1, -0.3 * L))
        S.beam(p, q, 0.08 * L, 0.04 * L, C(c, "arm", "main"), glow=g * 0.6)
        S.beam(q, r, 0.06 * L, 0.035 * L, C(c, "arm", "main"), glow=g * 0.6)
    for k in range(tent):
        a = 2 * math.pi * k / tent
        p = Vector((math.cos(a) * W * 0.45, math.sin(a) * W * 0.45, 0.17 * L))
        q = p + Vector((0.04 * L * math.sin(k), 0, -0.4 * L))
        r = q + Vector((-0.04 * L * math.sin(k), 0, -0.35 * L))
        S.beam(p, q, 0.015 * L, 0.015 * L, C(c, "tent", "main"), glow=g)
        S.beam(q, r, 0.012 * L, 0.012 * L, C(c, "tent", "main"), glow=g)
    return {"top": 0.66 * L, "L": L, "H": L, "W": W}


def crawler(S, L, c, segs=6, width=0.5, legs=True, antennae=True, tail_spike=0.0, eye_style="bead", ridge=True,
            dome=False, lamps=None):
    W = L * width
    T = 0.12 * L
    main, dark = c["main"], C(c, "dark", "main")
    # head shield
    S.box((0.33 * L, 0, 0), (0.3 * L, W, T), main)
    S.box((0.33 * L, 0, T * 0.6), (0.2 * L, W * 0.5, T * 0.4), C(c, "top", "main"))
    if dome:
        S.box((0.3 * L, 0, T * 0.95), (0.14 * L, W * 0.3, T * 0.35), C(c, "top", "main"))
    for i in range(segs):
        f = 1.0 - 0.55 * (i / segs)
        x = 0.16 * L - i * (0.5 * L / segs)
        S.box((x, 0, 0), (0.5 * L / segs * 0.88, W * f, T * 0.85), main if i % 2 == 0 else dark)
        if ridge:
            S.box((x, 0, T * 0.5), (0.5 * L / segs * 0.9, W * f * 0.3, T * 0.35), C(c, "top", "main"))
        if lamps and i % 2 == 0:
            for sg in (1, -1):
                S.box((x, sg * W * f * 0.38, T * 0.55), (0.03 * L, 0.03 * L, 0.04 * L), lamps, glow=3.0)
        if legs:
            for sg in (1, -1):
                S.beam((x, sg * W * f * 0.4, -T * 0.4), (x + 0.02 * L, sg * W * f * 0.62, -T * 1.3), 0.025 * L, 0.02 * L,
                       dark)
    S.box((-0.38 * L, 0, 0), (0.12 * L, W * 0.35, T * 0.6), main)  # tail plate
    if tail_spike:
        S.beam((-0.42 * L, 0, 0), (-0.42 * L - tail_spike * L, 0, -0.02 * L), 0.04 * L, 0.04 * L, dark)
    if antennae:
        for sg in (1, -1):
            S.beam((0.47 * L, sg * 0.12 * W, 0.0), (0.72 * L, sg * 0.35 * W, 0.08 * L), 0.02 * L, 0.02 * L, dark)
    for sg in (1, -1):
        S.box((0.38 * L, sg * 0.24 * W, T * 0.75), (0.06 * L, 0.06 * L, 0.06 * L), C(c, "eye", "#141018"),
              glow=c.get("eye_glow", 0.0))
    return {"top": T, "L": L, "H": T, "W": W}


def bulbous(S, L, c, eye_style="plain", spikes=None, lure=None, horns=None, droop=False):
    B = 0.68 * L
    main = c["main"]
    if droop:  # the blobfish: wider than tall, sagging forward, a nose hanging over a sad mouth
        S.box((0.0, 0, 0), (B, B * 0.95, B * 0.62), main)
        S.box((0.12 * L, 0, -0.22 * B), (B * 0.8, B * 0.9, B * 0.3), C(c, "belly", "main"))
        S.box((0.34 * L, 0, 0.0), (0.14 * L, 0.26 * L, 0.2 * L), C(c, "nose", "main"))
        S.box((0.36 * L, 0, -0.14 * L), (0.12 * L, 0.18 * L, 0.12 * L), C(c, "nose", "main"))
        S.box((0.43 * L, 0, -0.24 * L), (0.04 * L, 0.3 * L, 0.04 * L), "#4a2630")
    else:
        S.box((0.02 * L, 0, 0), (B, B * 0.85, B * 0.9), main)
        S.box((0.06 * L, 0, -0.33 * B), (B * 0.9, B * 0.8, B * 0.26), C(c, "belly", "main"))
        S.box((0.37 * L, 0, -0.12 * B), (0.04 * L, 0.36 * B, 0.12 * B), "#2a1c24")
    S.prism([(-0.32 * L, 0.18 * B), (-0.32 * L, -0.18 * B), (-0.52 * L, -0.3 * B), (-0.52 * L, 0.3 * B)], -0.03 * L, 0.03 * L,
            C(c, "fin", "main"))
    for sg in (1, -1):
        S.beam((0.1 * L, sg * 0.42 * B, -0.1 * B), (-0.02 * L, sg * 0.62 * B, -0.2 * B), 0.12 * L, 0.03 * L,
               C(c, "fin", "main"), flat="z")
    eye(S, 0.24 * L, 0.43 * B, 0.18 * B, 0.17 * B, eye_style, c)
    if spikes:
        for (a, b) in [(0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1), (0.5, 0), (-0.5, 0)]:
            p = Vector((a * 0.25 * L, b * 0.43 * B * 0.85, 0.2 * B))
            S.spike(p, p + Vector((0, b * 0.15 * L, 0.12 * L)), 0.05 * L, spikes)
        for a in (-0.25, 0.0, 0.25):
            p = Vector((a * L, 0, 0.45 * B))
            S.spike(p, p + Vector((0, 0, 0.18 * L)), 0.05 * L, spikes)
    if horns:
        for sg in (1, -1):
            S.beam((0.3 * L, sg * 0.25 * B, 0.35 * B), (0.55 * L, sg * 0.3 * B, 0.48 * B), 0.06 * L, 0.06 * L, horns)
    if lure:
        S.beam((0.25 * L, 0, 0.45 * B), (0.5 * L, 0, 0.95 * B), 0.04 * L, 0.04 * L, C(c, "fin", "main"))
        S.box((0.55 * L, 0, 0.92 * B), (0.12 * L, 0.12 * L, 0.12 * L), lure, glow=4.0)
    return {"top": 0.45 * B, "L": L, "H": B, "W": B}


def shelled(S, L, c, eye_style="plain", square=False, cap=None, spots=None):
    """a turtle or a placodont: a shell of a few wide plateaus, a head, four flippers"""
    W = 0.62 * L
    main, shell = c["main"], C(c, "shell", "main")
    S.box((0.0, 0, 0), (0.62 * L, W, 0.14 * L), shell)
    S.box((0.0, 0, 0.1 * L), (0.5 * L, W * 0.8, 0.1 * L), shell)
    S.box((-0.02 * L, 0, 0.18 * L), (0.32 * L, W * 0.52, 0.08 * L), C(c, "shell_top", "shell"))
    S.box((0.0, 0, -0.08 * L), (0.56 * L, W * 0.86, 0.05 * L), C(c, "belly", "main"))
    if cap:  # a mushroom cap for a shell: wider, rounder, spotted
        S.box((0.0, 0, 0.1 * L), (0.68 * L, W * 1.0, 0.11 * L), cap)
        S.box((0.0, 0, 0.19 * L), (0.5 * L, W * 0.78, 0.09 * L), cap)
        S.box((0.0, 0, 0.26 * L), (0.28 * L, W * 0.48, 0.07 * L), cap)
        rr = random.Random(5)
        for _ in range(10):
            S.box((rr.uniform(-0.28, 0.28) * L, rr.uniform(-0.4, 0.4) * W, 0.16 * L), (0.07 * L, 0.07 * L, 0.03 * L),
                  spots or "#ffffff")
    S.beam((0.28 * L, 0, 0.0), (0.42 * L, 0, 0.03 * L), 0.12 * L, 0.14 * L, main)  # neck
    hs = 0.17 * L if square else 0.14 * L
    S.box((0.47 * L, 0, 0.04 * L), (hs, hs * 0.9, hs * 0.75), C(c, "head", "main"))
    eye(S, 0.5 * L, hs * 0.46, 0.06 * L, 0.04 * L, eye_style, c)
    for sg in (1, -1):
        S.beam((0.16 * L, sg * 0.3 * W, -0.02 * L), (0.0, sg * 0.95 * W, -0.06 * L), 0.12 * L, 0.03 * L,
               C(c, "flipper", "main"), flat="z")
        S.beam((-0.22 * L, sg * 0.3 * W, -0.02 * L), (-0.34 * L, sg * 0.62 * W, -0.05 * L), 0.09 * L, 0.03 * L,
               C(c, "flipper", "main"), flat="z")
    S.beam((-0.3 * L, 0, 0.0), (-0.45 * L, 0, -0.02 * L), 0.05 * L, 0.04 * L, main)
    return {"top": (0.3 if cap else 0.24) * L, "L": L, "H": 0.3 * L, "W": W}


def longneck(S, L, c, neck=0.5, eye_style="halo", teeth=True, spikes=None):
    """a long-necked sea reptile (Tanystropheus, a nothosaur): a body, a neck of blocks, a small toothy head"""
    main = c["main"]
    bL = (1 - neck) * L
    x0 = 0.5 * L - neck * L  # where the neck meets the body
    S.box((x0 - 0.22 * bL, 0, 0), (0.42 * bL, 0.2 * L, 0.15 * L), main)
    S.box((x0 - 0.22 * bL, 0, -0.06 * L), (0.4 * bL, 0.19 * L, 0.05 * L), C(c, "belly", "main"))
    nseg = 5
    for i in range(nseg):
        a = x0 + neck * L * i / nseg
        b = x0 + neck * L * (i + 1) / nseg
        r = 0.08 * L * (1 - 0.35 * i / nseg)
        S.beam((a, 0, 0.02 * L * i), (b + 0.01 * L, 0, 0.02 * L * (i + 1)), r, r, main if i % 2 == 0 else C(c, "band", "main"))
    hp = Vector((0.5 * L + 0.04 * L, 0, 0.1 * L))
    S.box(hp, (0.08 * L, 0.06 * L, 0.05 * L), C(c, "head", "main"))
    S.beam(hp + Vector((0.03 * L, 0, -0.005 * L)), hp + Vector((0.12 * L, 0, -0.01 * L)), 0.03 * L, 0.035 * L,
           C(c, "head", "main"))
    if teeth:
        for i in range(3):
            for sg in (1, -1):
                S.spike(hp + Vector((0.06 * L + i * 0.018 * L, sg * 0.016 * L, -0.02 * L)),
                        hp + Vector((0.06 * L + i * 0.018 * L, sg * 0.02 * L, -0.045 * L)), 0.004 * L, "#ffffff")
    eye(S, hp.x + 0.01 * L, 0.031 * L, hp.z + 0.012 * L, 0.02 * L, eye_style, c)
    for sx in (x0 - 0.05 * bL, x0 - 0.38 * bL):
        for sg in (1, -1):
            S.beam((sx, sg * 0.09 * L, -0.03 * L), (sx - 0.1 * L, sg * 0.26 * L, -0.07 * L), 0.06 * L, 0.02 * L,
                   C(c, "flipper", "main"), flat="z")
    tx = x0 - 0.42 * bL
    S.beam((tx, 0, 0.0), (tx - 0.2 * L, 0, -0.01 * L), 0.07 * L, 0.06 * L, main)
    S.beam((tx - 0.19 * L, 0, -0.01 * L), (tx - 0.36 * L, 0, -0.02 * L), 0.04 * L, 0.035 * L, main)
    if spikes:
        for i in range(4):
            p = Vector((x0 - 0.05 * bL - i * 0.1 * bL, 0, 0.075 * L))
            S.spike(p, p + Vector((-0.02 * L, 0, 0.06 * L)), 0.02 * L, spikes, glow=c.get("spike_glow", 0.0))
    return {"top": 0.075 * L, "L": L, "H": 0.15 * L, "W": 0.2 * L, "seat_x": x0 - 0.2 * bL}


def coil(S, L, c, eye_style="plain", glow_edge=0.0):
    """an ammonite: a tall flat disc of stacked plateaus (each smaller and a little proud), the spiral drawn as a band
    on the flat faces, the arms out of a mouth block at the front-bottom (+X)"""
    cx, cz = -0.06 * L, 0.06 * L
    main, band = c["main"], C(c, "band", "main")
    for (w, t) in ((0.74, 0.22), (0.56, 0.27), (0.34, 0.32)):
        S.box((cx, 0, cz), (w * L * 0.86, t * L, w * L), main)
        S.box((cx, 0, cz), (w * L, t * L, w * L * 0.86), main)
    S.box((cx, 0, cz), (0.14 * L, 0.36 * L, 0.14 * L), C(c, "core", "main"), glow=c.get("core_glow", 0.0))
    # the spiral: a band on each flat face, a few turned blocks winding in
    pts = []
    for k in range(15):
        a = math.radians(-60 + k * 52)
        r = 0.36 * L * (1 - k / 17.0)
        pts.append((cx + math.cos(a) * r, cz + math.sin(a) * r, k))
    for sg in (1, -1):
        for (x0, z0, k), (x1, z1, _) in zip(pts, pts[1:]):
            y = sg * (0.115 if k < 4 else 0.14 if k < 9 else 0.165) * L
            S.beam((x0, y, z0), (x1, y, z1), 0.035 * L, 0.012 * L, band, glow=glow_edge, flat="y")
    mouth = (cx + 0.36 * L, 0, cz - 0.2 * L)
    S.box(mouth, (0.12 * L, 0.2 * L, 0.2 * L), C(c, "body", "main"))
    for k in range(5):
        y = (k - 2) * 0.04 * L
        S.beam((mouth[0] + 0.05 * L, y, mouth[2] - 0.04 * L),
               (mouth[0] + 0.3 * L, y * 1.4, mouth[2] - 0.12 * L - 0.02 * L * abs(k - 2)), 0.03 * L, 0.03 * L,
               C(c, "body", "main"))
    eye(S, mouth[0] + 0.02 * L, 0.105 * L, mouth[2] + 0.05 * L, 0.05 * L, eye_style, c)
    return {"top": cz + 0.37 * L, "L": L, "H": 0.74 * L, "W": 0.3 * L}


def cone(S, L, c, eye_style="halo", band_glow=0.0):
    """an orthocone: a long straight shell, rings of colour, arms out of the open end (+X)"""
    n = 6
    for i in range(n):
        f = 1 - 0.13 * i
        x = 0.25 * L - i * 0.13 * L
        S.box((x, 0, 0), (0.13 * L, 0.2 * L * f, 0.2 * L * f), c["main"])
        S.box((x + 0.05 * L, 0, 0), (0.025 * L, 0.205 * L * f, 0.205 * L * f), C(c, "band", "main"), glow=band_glow)
    S.beam((0.25 * L - n * 0.13 * L + 0.07 * L, 0, 0), (-0.5 * L, 0, 0.0), 0.06 * L, 0.06 * L, c["main"])
    S.box((0.34 * L, 0, 0), (0.05 * L, 0.16 * L, 0.16 * L), C(c, "body", "main"))
    for k in range(6):
        a = 2 * math.pi * k / 6
        p = Vector((0.36 * L, math.cos(a) * 0.05 * L, math.sin(a) * 0.05 * L))
        S.beam(p, p + Vector((0.18 * L, math.cos(a) * 0.06 * L, math.sin(a) * 0.06 * L - 0.02 * L)), 0.025 * L, 0.025 * L,
               C(c, "body", "main"))
    eye(S, 0.33 * L, 0.085 * L, 0.04 * L, 0.04 * L, eye_style, c)
    return {"top": 0.1 * L, "L": L, "H": 0.2 * L, "W": 0.2 * L}


def mola(S, L, c, eye_style="halo"):
    """an ocean sunfish: a tall flat disc, a tall fin up and one down at the back, a frill for a tail"""
    main = c["main"]
    S.box((0.02 * L, 0, 0), (0.62 * L, 0.24 * L, 0.7 * L), main)
    S.box((0.02 * L, 0, 0), (0.48 * L, 0.26 * L, 0.86 * L), main)
    S.box((0.34 * L, 0, -0.02 * L), (0.08 * L, 0.2 * L, 0.42 * L), main)
    S.prism([(-0.12 * L, 0.38 * L), (-0.28 * L, 0.3 * L), (-0.3 * L, 0.92 * L), (-0.16 * L, 0.9 * L)], -0.03 * L, 0.03 * L,
            C(c, "fin", "main"), glow=c.get("fin_glow", 0.0))
    S.prism([(-0.12 * L, -0.38 * L), (-0.16 * L, -0.9 * L), (-0.3 * L, -0.92 * L), (-0.28 * L, -0.3 * L)], -0.03 * L,
            0.03 * L, C(c, "fin", "main"), glow=c.get("fin_glow", 0.0))
    for z in (-0.25, -0.08, 0.08, 0.25):
        S.box((-0.33 * L, 0, z * L), (0.08 * L, 0.1 * L, 0.15 * L), C(c, "frill", "fin"), glow=c.get("fin_glow", 0.0) * 0.6)
    S.box((0.39 * L, 0, -0.05 * L), (0.03 * L, 0.08 * L, 0.06 * L), "#3a2020")
    eye(S, 0.27 * L, 0.13 * L, 0.06 * L, 0.07 * L, eye_style, c)
    for sg in (1, -1):
        S.beam((0.14 * L, sg * 0.12 * L, -0.04 * L), (0.06 * L, sg * 0.2 * L, 0.02 * L), 0.06 * L, 0.02 * L, C(c, "fin", "main"))
    return {"top": 0.43 * L, "L": L, "H": 0.86 * L, "W": 0.26 * L}


def rider(S, top, shirt="#e0453a", skin="#f5c89a", pants="#2c3d6b"):
    """a blocky rider sitting on a fish, facing +X"""
    z = top
    S.box((0, 0, z + 1.0), (1.0, 2.0, 2.0), shirt)  # torso
    S.box((0, 0, z + 2.6), (1.2, 1.2, 1.2), skin)  # head
    S.box((0.62, 0, z + 2.7), (0.05, 0.7, 0.25), "#2a1c24")
    for sg in (1, -1):
        S.beam((0.0, sg * 0.5, z + 0.1), (0.9, sg * 1.2, z - 0.7), 0.9, 0.9, pants)  # legs astride
        S.beam((0.1, sg * 1.45, z + 1.8), (0.9, sg * 1.3, z + 0.8), 0.8, 0.8, shirt)  # arms
    S.box((0.25, 0, z + 3.3), (1.3, 1.3, 0.35), "#3a2a1a")  # hair


PLANS = {"fish": fish, "shark": shark, "whale": whale, "serpent": serpent, "ray": ray, "jelly": jelly, "crawler": crawler,
         "bulbous": bulbous, "shelled": shelled, "longneck": longneck, "coil": coil, "cone": cone, "mola": mola}


# ================================================================ the lane
class Lane:
    """a stretch of the dive: a floor of 10-stud squares sloping down, its two sides waving against each other, terraces
    and a cliff behind each side"""

    def __init__(self, x0=-60, x1=700, step=10, slope=0.07, seed=1):
        self.x0, self.x1, self.step, self.slope = x0, x1, step, slope
        self.seed = seed

    def floor(self, x):
        drop = 0.0
        if x > 260:
            drop = 12.0  # a step at a border
        return -self.slope * x - drop

    def half(self, x, side):
        return 62 + 26 * math.sin(x / 85.0 + (0 if side > 0 else math.pi)) + 6 * math.sin(x / 31.0)

    def build(self, S, pal):
        f1, f2 = pal["floor"], pal.get("floor2", pal["floor"])
        t1, wall = pal.get("terrace", pal["floor"]), pal["wall"]
        top = pal.get("top", t1)
        s = self.step
        for xi in range(int(self.x0 // s), int(self.x1 // s)):
            x = xi * s + s / 2
            fz = self.floor(x)
            for side in (1, -1):
                h = self.half(x, side)
                for yi in range(0, int((h + 120) // s) + 1):
                    y = side * (yi * s + s / 2)
                    ay = abs(y)
                    if ay < h:
                        col = f1 if (xi + yi) % 2 == 0 else f2
                        S.box((x, y, fz - 4), (s, s, 8), col)
                    elif ay < h + 30:
                        S.box((x, y, fz - 4 + 5), (s, s, 18), t1 if (xi + yi) % 2 else top)
                    elif ay < h + 60:
                        S.box((x, y, fz + 10), (s, s, 38), wall)
                        S.box((x, y, fz + 30), (s, s, 2), top)
                    else:
                        hh = 70 + 25 * math.sin(x / 47.0 + side)
                        S.box((x, y, fz + hh / 2 - 6), (s, s, hh), wall)
                        S.box((x, y, fz + hh - 6), (s, s, 2.5), top)


# ================================================================ one option
def render_option(opt, out, fast=False):
    pal = opt["palette"]
    look = opt["look"]
    fog = (look["fog"], look["fog_start"], look["fog_end"], look.get("fog_most", 0.92))
    S = Scene(fog=fog, ambient=look["ambient"], sky=look.get("sky", look["fog"]),
              sun=(look["sun"], look.get("sun_power", 3.0), look.get("sun_rot", (48, 8, 25))), samples=16 if fast else 48)
    lane = Lane(seed=opt.get("seed", 1))
    lane.build(S, pal)
    S.rng = random.Random(opt.get("seed", 1))
    opt["props"](S, lane, pal, S.rng)
    # the fish in the vignette: a school of Commons near, the rarer one coming, the ridden Legendary, the big one beyond
    fishes = opt["fish"]
    slots = [
        dict(x=38, y=-20, up=12, yaw=200, school=True),
        dict(x=66, y=30, up=14, yaw=215),
        dict(x=24, y=3, up=7, yaw=-15, ride=True),
        dict(x=88, y=-30, up=22, yaw=100),
    ]
    for f, sl in zip(fishes, slots):
        fz = lane.floor(sl["x"]) + sl["up"]
        size = f["size"]
        if sl.get("school"):
            for k, (dx, dy, dz) in enumerate([(0, 0, 0), (7, 5, 3), (-6, 6, -2), (4, -6, 4), (12, -1, -3)]):
                with S.at((sl["x"] + dx, sl["y"] + dy, fz + dz), (0, 0, sl["yaw"] + 6 * k)):
                    build_fish(S, f, size)
        else:
            with S.at((sl["x"], sl["y"], fz), (0, f.get("pitch", 0), sl["yaw"])):
                info = build_fish(S, f, size)
                if sl.get("ride"):
                    sx = info.get("seat_x", 0.05 * size)
                    with S.at((sx, 0, 0)):
                        rider(S, info["top"])
            if f.get("light"):
                S.add_point((sl["x"], sl["y"], fz + 4), f["light"], power=f.get("light_power", 6000), radius=60)
    # specks drifting in the water
    sp = look.get("specks", "#ffffff")
    for _ in range(220):
        x = S.rng.uniform(-20, 420)
        y = S.rng.uniform(-90, 90)
        z = lane.floor(x) + S.rng.uniform(2, 70)
        S.box((x, y, z), (0.35, 0.35, 0.35), sp, glow=2.0)
    for lp in opt.get("lamps", []):
        S.add_point(*lp)
    S.camera((-22, -6, lane.floor(-22) + 21), (130, 2, lane.floor(130) + 10), lens=24)
    w, h = (960, 540) if fast else (1600, 900)
    S.render(os.path.join(out, opt["id"], "vignette.png"), w, h)

    # each fish alone, three-quarter, framed to its own size
    for n, f in enumerate(fishes, 1):
        S = Scene(fog=None, ambient=look["ambient"], sky=look.get("card", "#e8e8f0"),
                  sun=(look.get("card_sun", "#fff4e0"), 3.2, (50, 0, 35)), samples=16 if fast else 48)
        S.track = []
        info = build_fish(S, f, f["size"], card=True)
        pts = S.track
        S.track = None
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        mid = (lo + hi) / 2
        d = Vector(f.get("view", (0.85, -1.0, 0.42))).normalized()
        cam = S.camera(mid + d * 400, mid, ortho=10)
        # fit: project the points on the camera's own axes
        rot = cam.rotation_euler.to_matrix()
        ax, ay = rot.col[0], rot.col[1]
        us = [(p - mid).dot(ax) for p in pts]
        vs = [(p - mid).dot(ay) for p in pts]
        cw, ch = 720, 480
        span = max((max(us) - min(us)), (max(vs) - min(vs)) * cw / ch) * 1.12
        cam.data.ortho_scale = span
        cam.location = mid + d * 400 + ax * (max(us) + min(us)) / 2 + ay * (max(vs) + min(vs)) / 2
        cam.data.clip_end = 2000
        S.render(os.path.join(out, opt["id"], "fish_%d.png" % n), cw, ch)


def build_fish(S, f, size, card=False):
    plan = PLANS[f["plan"]]
    kw = dict(f.get("kw", {}))
    mode = f.get("mode")
    if mode:
        with S.drawing(mode[0], **mode[1]):
            info = plan(S, size, f["c"], **kw)
            if f.get("extra"):
                f["extra"](S, size, f["c"], info)
    else:
        info = plan(S, size, f["c"], **kw)
        if f.get("extra"):
            f["extra"](S, size, f["c"], info)
    return info


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    areas_path, out = os.path.abspath(argv[0]), os.path.abspath(argv[1])
    only = None
    if "--only" in argv:
        only = set(argv[argv.index("--only") + 1].split(","))
    fast = "--fast" in argv
    spec = importlib.util.spec_from_file_location("areas", areas_path)
    A = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(A)
    A.bind(sys.modules[__name__])
    for area in A.AREAS:
        for opt in area["options"]:
            if only and opt["id"] not in only:
                continue
            print("== rendering", opt["id"], opt["name"], flush=True)
            render_option(opt, out, fast)


if __name__ == "__main__":
    main()
