"""Wire Hellfin (trial): the Hellfin Shark shown as an editor's wireframe. The body is a row of boxes drawn by their
edges in bars of light one cube thick, the paired fins and the jaw are drawn by their own edges, and the back fin and the
tail's blades stay solid and dark. No new body: art/creatures/HellfinShark/voxel.py is built, then redrawn by
voxel_lib.wireframe; the parts and the swim are the Hellfin's. Twice its size (the cubes are twice as big: the bars
want to be thick)."""
import voxel_lib as vl

B = vl.base("HellfinShark")
NAME, ZONE, RARITY = "Wire Hellfin (trial)", "NEW LANDS", "EPIC"
SCALE = 2.0
U = B.U * SCALE
PALETTE = {"wire": "#3DF2FF", "fin": "#161B26"}
GLOW = {"wire": 1.0}
SEAT = B.SEAT
FRAME, ORTHO, ORTHO_SWIM = B.FRAME * SCALE, B.ORTHO * SCALE, B.ORTHO_SWIM * SCALE
SWIM = B.SWIM


def build(m):
    B.build(m)
    vl.wireframe(m)
