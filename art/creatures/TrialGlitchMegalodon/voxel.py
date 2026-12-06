"""Missing Megalodon (trial): the Megalodon with its texture missing. Every cube is a square of the magenta and black
checker a game shows when a texture fails to load, three cubes to a square; each fin is a flat panel of one of the two; one
side fin has no texture at all and is plain grey; two strips of the body have slipped sideways. Only the teeth are
left. No new body: art/creatures/Megalodon/voxel.py is built, then painted by voxel_lib.glitch; the parts and the swim
are the Megalodon's. Twice its size (the cubes are twice as big: the squares want to be big)."""
import voxel_lib as vl

B = vl.base("Megalodon")
NAME, ZONE, RARITY = "Missing Megalodon (trial)", "NEW LANDS", "LEGENDARY"
SCALE = 2.0
U = B.U * SCALE
PALETTE = {"pink": "#FF2BE0", "black": "#121216", "none": "#8E8E96", "tooth": "#FFFFFF"}
GLOW = {"pink": 0.35}
SHADE, LIFT = 1.0, 1.0  # no tones: the checker is flat
SEAT = B.SEAT
FRAME, ORTHO, ORTHO_SWIM = B.FRAME * SCALE, B.ORTHO * SCALE, B.ORTHO_SWIM * SCALE
pose = B.pose


def build(m):
    B.build(m)
    vl.glitch(m, keep=("tooth",), plain=lambda name, mid: mid[1] > 7.5, check=3, tear=2, avoid=(SEAT[0] - 5, SEAT[0] + 5))
