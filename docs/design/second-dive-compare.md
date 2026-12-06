# The second dive: his areas vs our lands 11-15, and what to add from ours

**State: for Hugo to pick (2026-12-06).** Hugo chose the partner's second-dive map and his order (Inside the Beast,
Starfall Trench, Glitch Sea, Clockwork Deep, The Golden Core; one long dive, no portals between: `tools/map/areas.py`,
`AREA=second`, Handoff 3fc04bb5). Before building, he wanted it side by side with our lands 11-15
([new-lands](new-lands.md), `art/props/new-lands/lands.py`) so he can say what of ours to add.

**How to answer:** list the codes, e.g. "add C3, C5, X1". Nothing on this page is built or decided.

Sheets (in `~/Pictures/Ride a Fish/second-dive-compare/`, Hugo's PC; not in the repo): `overview.png`, then one per area,
his on the left and ours on the right: `beast.png`, `starfall.png`, `glitch.png`, `clockwork.png`, `core.png`. Each has
four rows: an overview from high up (the same camera offset on both), a view down the lane, the landmark, and props
close up (his in place in his map, ours as the kit cards with a yellow code on each one he lacks).

## The numbers

| area (his order) | his length (gen ≈ game studs) | his ride | his blocks built | his kit | our land | our length | our ride | our kit |
|---|---|---|---|---|---|---|---|---|
| B Inside the Beast | 3,100 ≈ 4,120 | 22.2 s | 8,519 (2,987 breakable, 233 set pieces) | 6 types, 48 bricks | 13 | 5,700 ≈ 7,576 | 40.8 s | 8 types, 54 bricks |
| S Starfall Trench | 2,400 ≈ 3,190 | 17.2 s | 7,517 (2,592 breakable, 267 set pieces) | 6 types, 47 bricks | 11 | 5,600 ≈ 7,443 | 40.1 s | 8 types, 77 bricks |
| G Glitch Sea | 2,400 ≈ 3,190 | 17.2 s | 8,436 (2,542 breakable, 1,419 set pieces) | 6 types, 38 bricks | 14 | 5,700 ≈ 7,576 | 40.8 s | 9 types, 66 bricks |
| C Clockwork Deep | 2,400 ≈ 3,190 | 17.2 s | 7,802 (3,129 breakable, 459 set pieces) | 6 types, 65 bricks | 12 | 5,600 ≈ 7,443 | 40.1 s | 9 types, 76 bricks |
| K The Golden Core | 2,400 ≈ 3,190 | 17.2 s | 6,807 (2,178 breakable, 228 set pieces) | 6 types, 35 bricks | 15 | 6,100 ≈ 8,108 | 43.7 s | 8 types, 54 bricks |
| **whole dive** | 12,700 ≈ 16,880 | **91 s** | 39,437 with the room | 233 bricks | 11-15 | 28,700 ≈ 38,147 | **206 s** | 327 bricks |

- Both are built by the same map generator, so generator studs compare directly. Game studs use the 1.33 factor from
  one land (the Underworld loop); seconds assume `LandPace` 116 × `Speed.Ride` 1.6 = 185.6 studs/s for both.
- His Beast includes its 500-stud Mouth. His blocks are every part his loader builds in that stretch (39,437 in all,
  rebuilt offline with his seed: the same count as his Handoff). Ours are not built into a map, so only the kits compare.
- **Each of his areas is about 17 s of riding (the Beast 22 s); each of ours is about 40 s.** His whole dive (91 s) is
  about two of our lands (80 s). That is X2 below, the biggest single difference.

## B: Inside the Beast (ours: land 13)

| code | add from ours | why / what his has |
|---|---|---|
| **B1** | Fang-row Mouth at the entry | rows of fangs up from the floor's edges AND down from the wall lips, so the entrance is a mouth; his Mouth has loose teeth (tooth_spike, tall_fang) but no framed jaw |
| **B2** | Ribs along both walls between the necks, glow-worms where they meet | his rib_arch spans each neck (5 of them); ours also lean in from the walls every 110 studs, so the ribcage never stops, and the meeting ribs carry glow-worm lights |
| **B3** | Swallowed anchor | half sunk at a tilt, acid eating its crown; nothing swallowed in his |
| **B4** | Swallowed gear | a Clockwork gear in the stomach; in HIS order Clockwork comes after the Beast, so it becomes a teaser of what is ahead, not an echo of the land above |
| **B5** | The Gullet: a steep 17 deg drop over the last 1,100 studs, walls closing to 360 *(idea)* | his Beast runs at 4.5 deg to the end; in his order the drop would land you in the Starfall Trench |
| **B6** | Acts: Mouth / Ribs / Stomach (the widest room, 1,000) / Gullet *(idea)* | his Beast is even rooms end to end |

Already in his: Acid pool (his bile_pool, bile_spring); Flesh stalk (his gut_polyp); Molar (his tooth_spike, great_tooth); Flesh bumps (his flesh_lump, flesh_mound).

## S: Starfall Trench (ours: land 11)

| code | add from ours | why / what his has |
|---|---|---|
| **S1** | One giant Fallen Star in the widest room | his falling_star is a side piece (3 copies, about 190 tall at the edge); ours is the land's one landmark, mid-lane, the lane passing on both sides, lighting its crater |
| **S2** | Ringed planet on the high terrace | a banded ball and a tilted ring of 8 slabs; nothing like it in his |
| **S3** | Star rock | a dark boulder with three little stars set in it; his rocks have no stars |
| **S4** | Star bunting at every neck | 8-point stars strung across the necks (the gold thread); his necks have the generator's plain flags |
| **S5** | Moon lamps on the terrace edges | a post with a pixel crescent; his terraces have no lamps |
| **S6** | The Fall: 16 deg down for the first 1,000 studs into the trench *(idea)* | his starts at 6 deg |
| **S7** | Crater rooms: each room a shallow crater round a meteor or crystal cluster *(idea)* |  |

Already in his: Crystal cluster (his star_crystal); Meteor (his meteor_rock); Comet (his comet (one, far off)).

## G: Glitch Sea (ours: land 14)

| code | add from ours | why / what his has |
|---|---|---|
| **G1** | Giant arrow cursor (landmark) | a tilted white pixel pointer stuck in the floor of the widest room, about 300 tall; his has no single landmark of this kind |
| **G2** | Half-loaded coral | a land-2 coral loading from the bottom: grey stand-ins below, wireframe above |
| **G3** | Low-detail kelp | a land-3 kelp at its lowest detail, one cube popped sideways |
| **G4** | Loading bar over the necks, filling 25 -> 99% | a gold fill that grows neck by neck; his necks have the cyan wire_arch and a buffer_ring hero, but nothing that counts up |
| **G5** | Torn floor | floor squares lifted off a black hole, hanging in the water; his lit_tile sits flat |
| **G6** | Error signs | a post and a board with a green !, on terraces and in the walls' gaps |
| **G7** | Stretched spike | a polygon pulled to the sky: two crossed slabs leaning |
| **G8** | Loading in: the first 200 studs keep the last area's colours, then the grid takes over *(idea)* | written for Beast pink -> Glitch; in his order it would be Starfall violet -> Glitch |
| **G9** | Screen-blue water (hue 226) *(idea)* | his Glitch haze is hue 257, the same hue as his Starfall's (255), only darker; ours keeps neighbours apart by hue |

Already in his: Checker boulder (his checker_stack, missing_block); Wire cube (his wire_cube).

## C: Clockwork Deep (ours: land 12)

| code | add from ours | why / what his has |
|---|---|---|
| **C1** | One big clock tower mid-lane | his clock_tower is a 160-tall side piece repeated 4 times; ours is ONE tower about 515 tall in the middle of the widest room, the lane passing on both sides |
| **C2** | Gears set into the walls, half over the top, meshing in pairs | his gear_wall is a stand-alone frame (4 copies) and great_gear a far piece; ours make the canyon walls themselves the machine |
| **C3** | One pipe along every wall top, valve wheels | his pipe_works are short floor pipes; ours is one continuous pipe the whole land |
| **C4** | Piston gates at every neck, amber lamps strung between | his gear_arch is one gate at the area's start |
| **C5** | Boilers on the terraces | octagonal tank, brass bands, three lit portholes; his furnace_stack is a brick chimney |
| **C6** | Lamp posts on the terrace rims | his terraces have no lamps |
| **C7** | Turntable gear flush in each room's floor | the floor is part of the machine; his cog_lump is a gear lying on a block |
| **C8** | Steam puffs from the floor grates | his ember_vent is the same grate with orange light; ours adds the loader's Smoke |
| **C9** | The one-machine rules: gears only in walls and floor (never loose), one pipe, one tower *(idea)* | his scatters gears, bolts and scrap |
| **C10** | Brass and verdigris teal, teal water (hue 177) *(idea)* | his is rust and copper in a brown-orange haze (hue 23), 19 deg from his Core's gold (42); teal would set it apart |

Already in his: Floor gear (his gear_stand).

## K: The Golden Core (ours: land 15)

| code | add from ours | why / what his has |
|---|---|---|
| **K1** | The Core: a half-sunk white-gold ball the lane ends at | his sun is a flat far piece hung high over the end (about 300 up); ours sits on the floor, about 780 across, and is the end wall itself |
| **K2** | Gold pillar avenue, in pairs down both rims | octagonal shafts with lit tops; his gold_spire_o / gold_obelisk are scattered, not an avenue |
| **K3** | Floating black rocks over the rims, undersides lit | nothing floats in his Core |
| **K4** | Gold crystals (Starfall's cluster in gold) | still works in his order: Starfall is two areas earlier |
| **K5** | Gold geysers | a ring on the floor with a column of light rising |
| **K6** | Diamond lines at the necks | gold diamonds on a line between two gold pillars |
| **K7** | The end opens out: slope eases to 1.5 deg, walls fall to 160, the lane opens to 1,250 *(idea)* | his Core keeps 9 deg and ends at a closed canyon wall |

Already in his: Gold river (his the molten river down the lane); Gold bars (his ingot_stack).

## X: the whole dive

| code | add from ours | note |
|---|---|---|
| **X1** | The gold thread: warm white-gold lights at every neck, growing area by area until the Core is all gold | in his order: glow-worms (Beast) -> star bunting (Starfall) -> loading bar (Glitch) -> piston lamps (Clockwork) -> the Core; still builds |
| **X2** | Length: about 40 s of riding per area (ours) instead of about 17 s (his; the Beast 22 s) | his whole dive is about 91 s, ours about 206 s; ours are each longer than the Underworld (39 s) |
| **X3** | Wider lanes: ours are 360-520 at the necks and 650-1,250 in the rooms, wall to wall | his areas are 179-601 wide wall to wall (path.json, past the Mouth) |
| **X4** | Movement: gears and turntables turning, pistons pumping, the loading bar filling, rocks drifting | not in either version yet; needs client code (tweens on loose parts) |

## Where our ideas depend on our order

Ours ran Starfall, Clockwork, Beast, Glitch, Core; his runs Beast, Starfall, Glitch, Clockwork, Core. Three of our ideas
were written for our order:
- **B4 Swallowed gear** was "the land above, inside this one". In his order Clockwork comes after the Beast, so the gear
  would be a teaser of what is ahead instead.
- **G8 Loading in** kept the Beast's pink for 200 studs; in his order it would keep the Starfall's violet.
- **B5 The Gullet** dropped you into the Glitch Sea; in his order it drops you into the Starfall Trench, which suits
  S6 (the Fall) if both are taken: pick one, or the two steep stretches meet.
- Still fine in his order: K4 gold crystals (Starfall is two areas earlier) and X1 the gold thread (it still builds
  to the Core).

## How the sheets were made (offline)

- His: `AREA=second GREYBOX_OUT=<scratch> python tools/map/greybox.py` (Blender's Python, for numpy), the same 39,437
  parts as his push; set pieces located by wrapping `setpieces.bricks_of`; renders through a scratch copy of
  `tools/blender/map_greybox_view.py` (`EXTRA_VIEWS` with a fog and field of view per view), with his water colours
  from `REGIONS`. The lane views are his own `art/map/areas/second/renders/land02-06.png`.
- Ours: `tools/blender/new_lands_kit.py` as it is (cards and shots), plus one high overview of each shot's scene with
  the same camera offset as his. No Studio, nothing in `src/`, nothing tracked changed except this note.
- Light and fog are Blender stand-ins on both sides.
