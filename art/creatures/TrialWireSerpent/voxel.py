"""Wire Serpent (trial): the Ember Serpent shown as an editor's wireframe. Every slice of the long body is a box drawn
by its edges in bars of light one cube thick; the fins and the jaw are drawn by their own edges, anything thin on the
middle plane stays solid and dark, and the sparks that drift round it are loose pixels of the same light. No new body:
art/creatures/EmberSerpent/voxel.py is built, then redrawn by voxel_lib.wireframe; the parts and the swim are the
Ember Serpent's. Twice its size (the cubes are twice as big)."""
import voxel_lib as vl

B = vl.base("EmberSerpent")
NAME, ZONE, RARITY = "Wire Serpent (trial)", "NEW LANDS", "LEGENDARY"
SCALE = 2.0
U = B.U * SCALE
PALETTE = {"wire": "#A6FF3D", "fin": "#161B26"}
GLOW = {"wire": 1.0}
SEAT = B.SEAT
FLOATING = B.FLOATING
FRAME, ORTHO, ORTHO_SWIM = B.FRAME * SCALE, B.ORTHO * SCALE, B.ORTHO_SWIM * SCALE
pose = B.pose


def build(m):
    B.build(m)
    vl.wireframe(m, skip=FLOATING)
    for name in FLOATING:  # the drifting sparks: loose pixels of the wire's light
        part = m.parts[name]
        for cell in part.cells:
            part.cells[cell] = "wire"
        part.shapes[:] = [(verts, faces, "wire") for verts, faces, _ in part.shapes]
