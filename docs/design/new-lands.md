# Lands 11-15: past the Underworld portal

**State: a proposal (2026-12-06), nothing in the game yet.** Five lands after the Underworld's end portal, in the order
Hugo picked from [next-areas](next-areas.md): **11 Starfall Trench (5A), 12 Clockwork Deep (2B), 13 Inside the Beast (3B),
14 Glitch Sea (4A), 15 The Golden Core (5B).** No new fish: every land spawns the Underworld's roster. Pacing and prices are
in [progression-2](progression-2.md); how a land is built is in [map-method](map-method.md); the dive's shape is in
[the-dive](the-dive.md).

Every number on this page comes from one file, `art/props/new-lands/lands.py` (lands, palettes, water, light, and every
prop as a list of boxes). Run it again after any change; it prints the tables below and writes `props.json`.

![The five lands](../../art/props/new-lands/new-lands.jpg)

## The short of it

- Each land is **about 40 seconds of riding** (the Core 44 s): ×1.03 to ×1.12 the extended Underworld (39 s), the longest
  land so far, and well past the longest of lands 1-9 (the Coral Reef, 32 s). So each new land is a little longer than
  any land before it, which is what Hugo asked for.
- They go down in one sequence: **magenta stars → teal machine → crimson body → blue screen → gold sun.** Warm and cool
  water take turns, and a **gold thread** (warm white-gold lights at every neck) grows stronger land by land until it is
  the whole sky at the Core.
- **Each land has one big idea, one landmark, and 8-9 prop types of 3-23 boxes each.** The detail comes from turned
  plates and glowing insets, not from many parts. All of it is boxes in Plastic and Neon, so the map loader can build it
  as it is.
- **Clockwork Deep gets one rule:** you ride *through* one machine. Gears sit only in the walls and the floor, one pipe
  runs along every wall top, there is one clock tower, and the colours are brass and verdigris only.

## Lengths

Ride pace is the Underworld's `Config.LandPace` 116 × `Speed.Ride` 1.6 = **185.6 studs/s**. Game length (`Lane.S`) is
about **1.33 ×** the generator's length (from the Underworld loop: 3,299 game studs over 2,482 in the generator).

The baseline (the Underworld was extended later, so it is now the longest land in both time and distance):

| | game studs | seconds |
|---|---|---|
| Lands 1-9, longest in time: Coral Reef | — | 32.3 (28.4 in generator studs) |
| Lands 1-9, longest in distance: Bone Graveyard | 3,837 | — |
| **Land 10, the Underworld, extended (the one to beat)** | 7,233 | 39.0 |

The five new lands:

| Land | generator studs | game studs | seconds at 185.6 | vs Coral Reef | vs Underworld | floor (m) | slope | necks | rooms (widest) | walls |
|---|---|---|---|---|---|---|---|---|---|---|
| 11 Starfall Trench | 5,600 | 7,443 | 40.1 | ×1.24 | ×1.03 | 2,700 → 3,606 | 8.5°, 16° for the first 1,000 | 440-500 | 850-1,000 (1,100) | 420-520 |
| 12 Clockwork Deep | 5,600 | 7,443 | 40.1 | ×1.24 | ×1.03 | 3,630 → 4,517 | 9° | 440-480 | 850-950 (1,050) | 380-440 |
| 13 Inside the Beast | 5,700 | 7,576 | 40.8 | ×1.26 | ×1.05 | 4,541 → 5,570 | 9.5°, 17° for the last 1,100 | 360-420 | 650-800 (1,000) | 300-380 |
| 14 Glitch Sea | 5,700 | 7,576 | 40.8 | ×1.26 | ×1.05 | 5,594 → 6,600 | 10° | 440-480 | 850-1,000 (1,050) | 400-480 |
| 15 The Golden Core | 6,100 | 8,108 | 43.7 | ×1.35 | ×1.12 | 6,624 → 7,481 | 8°, easing to 1.5° at the end | 480-520 | 900-1,050 (1,250) | 160-300 |

- **Widths and walls are measured wall to wall.** The Underworld runs 469-982 wide with walls 415-490 tall. So the new
  lands sit in the same range, a little wider in the rooms.
- **The Beast is the exception.** It is narrower and lower on purpose: you are inside something.
- **The Core's walls fall away** so the end opens out.
- **Depths** start at the Underworld portal's floor (2,668 m) plus a 32-stud step into land 11. There is a 24-stud step
  at each border.
- **The descent keeps steepening** (8.5 → 9 → 9.5 → 10°), with the two big drops, Starfall's opening fall and the Beast's
  gullet, about two lands apart. The Core then flattens out: it is the floor of the world.
- **If `LandPace` goes up for these lands, the seconds shrink in proportion.** At 130 × 1.6, for example, land 11 would
  be 35.8 s, still longer than the Coral Reef. Haru (b1) owns the pace; the lengths here assume 116.

![Plans](../../art/props/new-lands/new-lands-plans.jpg)

*Each plan strip is the lane seen from above, drawn to scale. It shows the acts, the necks (white), the steep stretch
(hatched) and the landmark (star).*

## How the five hang together

| Land | water hue | temperature | the gold thread | the shape that carries on |
|---|---|---|---|---|
| (10 Underworld) | 251° indigo | cool | — | — |
| 11 Starfall | 301° magenta | warm | star bunting at the necks | **crystals**, which come back in gold at the Core |
| 12 Clockwork | 177° teal | cool | amber lamps on the piston gates | **the gear**, which the Beast swallows |
| 13 Beast | 349° crimson | warm | glow-worms on the ribs that meet over the necks | **the gullet**: its steep drop lands you in the Glitch |
| 14 Glitch | 226° screen blue | cool | a loading bar whose gold fill grows neck by neck (25 → 99%) | **the earlier lands' shapes** (coral, kelp, boulders) half loaded |
| 15 Core | 36° gold | warm | everything: gold pillars, gold rivers, the Core | the end |

- **Neighbours are always far apart in hue.** The closest pair is the Underworld and the Glitch at 25°, but they are
  four lands apart. `python art/props/new-lands/lands.py` prints the hues again.
- The concept had the Glitch violet. It is **screen blue** here, so it can't be mistaken for the Starfall's magenta.
  Clockwork's water is **teal**, away from the Glitch's blue.
- **Lands are told apart by hue, not by darkness** ([map-method](map-method.md)). None of the five is darker than the
  Underworld, and the Core is the brightest land in the game.

## Where this moves off the concepts (needs Hugo's OK)

| land | concept ([overview](../../art/concepts/next-areas/overview.jpg)) | here | why |
|---|---|---|---|
| 11 Starfall | deep violet | lighter magenta (301°) | the concept's violet sits about 20° from the Underworld's indigo, and the two lands are next to each other |
| 12 Clockwork | warm copper and brown | brass and verdigris teal | the brief asked for brass-and-teal as the land's one idea; teal also keeps it apart from the warm Beast and Core |
| 14 Glitch | violet water, cyan wireframes | screen-blue water, green wireframes | violet would repeat the Starfall; cyan wireframes would vanish against blue water |
| 13 Beast, 15 Core | — | as the concepts | — |

There is one design per land, not several options: each land follows the concept Hugo picked.

## The kit rules (all five lands)

- **Loader-real.** Every prop is a list of boxes in the `tools/map/props.py` format: (name, centre, size, colour, axes),
  y up, foot at y = 0, front +z. Material is Plastic, or Neon for "Glow". The steam vent's puff is the loader's Smoke
  kind. There are no meshes, no unions and no uploads.
- **Detail without parts:**
  - two square plates at 45° make an 8-point star;
  - three plates at 0/30/60° make a 12-tooth gear;
  - three turned cubes make a ball;
  - a glowing inset gives a "light" for 1 part;
  - a dark backing plate behind a shape acts as its outline.
- **Sizes follow map-method:**
  - obstacles are 30-135 tall and 35-110 across, made of loose bricks so they can collapse;
  - landmarks are 2-5 times that;
  - "high" props hang 120+ over the terraces, never over the lane.
- **Nothing roofs the lane.** Arches (the Beast's meeting ribs, the Glitch's loading bar, Clockwork's lamp strings) only
  cross at necks, with their underside 160+ over the floor.
- Each land uses **one palette with fixed roles** (below). A prop takes its colours from its role, never at random, as
  in [colour](colour.md).

---

## 11 Starfall Trench (5A)

The sea floor cracks open onto space: a trench where stars fell. Everything grows from where a star hit: craters in the
floor, violet crystals on their rims, and one Fallen Star still burning.

**Layout (generator studs):**

| act | studs | what happens |
|---|---|---|
| The Fall | 0-1,000 | 16° down from the portal into the trench; the Fallen Star's glow is ahead |
| Crater Field | 1,000-2,600 | three rooms, each a shallow crater round a meteor or a crystal cluster; crystals on the rims |
| The Fallen Star | 2,600-3,700 | the widest room (1,100): the star sits off-centre in its crater and the lane passes on both sides; the ringed planet sits on the high terrace beyond |
| Comet Run | 3,700-5,600 | narrower rooms and star rocks; comets over the terraces point down the lane |

**Landmark:** the Fallen Star, at 3,150. It is an 8-point star stuck in its crater, with a white-hot core over it and
cracks of light across the floor. The Ringed planet is a second, quieter landmark on the terrace.

**Palette:**

| role | colour | what uses it |
|---|---|---|
| floor | `#b48ad8` | lilac ground |
| face | `#3a1458` | deep violet walls |
| top | `#e05cc0` | wall tops |
| main | `#a874ff` | crystals |
| soft | `#c9a6ff` | crystal tips, the planet |
| dark | `#2a1c48` | star rock, meteors |
| glow | `#fff2b0` | stars, the Fallen Star |
| accent | `#5ae8ff` | comet tails only |

**Water and light:**
- Nebula magenta water. The Fallen Star lights its crater white-gold. Star specks float in the water.
- Ambient `#7a4a8a`. Sun `#ffe6c0` at 1.6, turned (62, 0, 200).

**Prop kit:**

| prop | role | parts (glow) | size (w × h × d) | note |
|---|---|---|---|---|
| Fallen Star | landmark | 20 (9) | 221 × 83 × 221, placed at ×2.4 | an 8-point star in a crater, white core, light cracks |
| Ringed planet | landmark | 13 | 125 × 74 × 127, placed at ×2.4 | a banded ball and a tilted ring of 8 slabs |
| Crystal cluster | obstacle | 10 (1) | 83 × 68 × 59 | five diamond-turned crystals out of one rock, the tallest glowing inside |
| Star rock | obstacle | 8 (6) | 47 × 44 × 44 | a dark boulder with three little stars set in it |
| Meteor | obstacle | 7 (2) | 98 × 38 × 95 | a half-buried rock with glowing cracks and a splash ring |
| Comet | high | 5 (5) | 50 × 36 × 113 | a glowing ball head, a tail tapering in two steps (cyan, then a thin pink end); hangs 120+ over the terraces, pointing down the lane |
| Star bunting | neck | 10 (6) | 97 × 14 × 9 | the land's flags: a line of 8-point stars (the gold thread) |
| Moon lamp | terrace | 4 (3) | 34 × 51 × 34 | a post with a pixel crescent, along terrace edges |

![Starfall props](../../art/props/new-lands/land-11-starfall-props.jpg)
![Starfall shot](../../art/props/new-lands/land-11-starfall-shot.jpg)

---

## 12 Clockwork Deep (2B)

**The unifying idea: you ride THROUGH one machine.** The walls are its casing and the floor its deck. Hugo asked for
more cohesion here, so the land keeps five rules:

1. **Gears are only ever set into the walls or the floor.** They are never scattered loose. Wall gears sit half above
   the wall top and mesh in pairs; floor gears stand half sunk at a room's edge; a turntable lies flush in every room's
   middle.
2. **One verdigris pipe runs along every wall top for the whole land,** with a brass collar every 60 studs and a valve
   wheel every 200.
3. **One clock tower,** in the middle of the widest room. No second landmark.
4. **Two materials only: brass and verdigris teal.** Cream is used only for the clock face. The lamps are the light.
5. **Every neck is a piston gate:** a post on each wall top, with amber lamps strung between them, high over the lane.

**Layout:**

| act | studs | what happens |
|---|---|---|
| Intake | 0-1,200 | a piston gate; the pipe starts on both wall tops and runs the whole land |
| Gear Hall | 1,200-2,700 | floor gears in meshing pairs at the room edges, wall gears overhead, a turntable in each room's middle |
| The Clock Room | 2,700-3,800 | the widest room (1,050): the clock tower in its middle, the lane passing on both sides |
| Boiler Works | 3,800-5,600 | boilers and lamps on the terraces, steam marking the floor gears; the last piston gate opens onto the Beast's teeth |

**Landmark:** the Clock tower, at 3,250, placed at ×2.3 (about 515 tall). It has an octagonal brass shaft with
verdigris bands, a shadow-brass head, a cream face in a 12-tooth brass gear, and a lamp on top. The shaft is brass, not
teal, so the tower stands off the teal water and walls.

**Palette:**

| role | colour | what uses it |
|---|---|---|
| floor | `#8fb3ad` | pale verdigris deck |
| face | `#1f4a4f` | dark teal casing walls |
| top | `#d9a441` | brass wall tops |
| main | `#d9a441` | brass: gears, the tower's shaft, trim |
| soft | `#f6e7c1` | the clock face |
| dark | `#8a5a22` | shadow brass: hubs, hands, the tower's head |
| glow | `#ffc46b` | lamps, portholes |
| accent | `#3fb8a4` | verdigris: pipes, housings, the tower's bands |

**Water and light:**
- Verdigris teal water, warm lamplight on the brass, amber shafts.
- Ambient `#4f8f8a`. Sun `#ffd7a0` at 2.6, turned (50, 0, 150).

**Prop kit:**

| prop | role | parts (glow) | size | note |
|---|---|---|---|---|
| Clock tower | landmark | 23 (4) | 120 × 224 × 120, placed at ×2.3 | the one landmark: brass shaft, verdigris bands |
| Wall gear | wall | 6 | 64 × 64 × 64 | 3 plates = 12 teeth; pairs mesh and turn opposite ways |
| Floor gear | obstacle | 8 | 72 × 46 × 72 | half sunk at a room edge, dark cut-outs |
| Pipe and valve | wall | 7 | 120 × 66 × 120 | one pipe along every wall top (octagonal: 2 boxes), collars, a valve wheel |
| Piston gate | neck | 7 (1) | 50 × 90 × 50 | teal housing, a pumping rod, a brass head, a lamp |
| Boiler | terrace | 11 (3) | 44 × 71 × 44 | an octagonal tank in brass bands, three lit portholes, a chimney |
| Lamp post | terrace | 4 (1) | 40 × 46 × 40 | terrace rims and necks |
| Turntable | floor | 6 (1) | 60 × 31 × 60 | a flat gear flush in each room's middle |
| Steam vent | floor | 4 | 22 × 12 × 22 | a grate breathing Smoke, marking the floor gears |

![Clockwork props](../../art/props/new-lands/land-12-clockwork-props.jpg)
![Clockwork shot](../../art/props/new-lands/land-12-clockwork-shot.jpg)

---

## 13 Inside the Beast (3B)

Something swallowed the sea and you ride down its body. You go in through a mouth of teeth and along the ribs, then
through the stomach: acid, and the things it swallowed, a gear from Clockwork among them. You leave down the gullet,
the land's long steep slope.

**Layout:**

| act | studs | what happens |
|---|---|---|
| The Mouth | 0-500 | fangs up from the floor's edges and down from the wall lips; the narrowest neck (360) |
| The Ribs | 500-2,400 | ribs lean in from both walls every 110; at each neck two meet high overhead, hung with glow-worms; flesh stalks, molars |
| The Stomach | 2,400-4,600 | the widest room (1,000): acid pools and what the Beast swallowed (an anchor, a gear from Clockwork) |
| The Gullet | 4,600-5,700 | 17° down over 1,100; the walls close to 360 and the floor drops into the Glitch Sea |

**Landmark:** the Mouth, at 250: rows of fangs along both walls' lips and the floor's edges, so the landmark is the
land's entrance. The meeting ribs at every neck carry the look through the land.

**Palette:**

| role | colour | what uses it |
|---|---|---|
| floor | `#e8707c` | flesh pink |
| face | `#7e1c36` | deep crimson walls |
| top | `#ff9cad` | gum-pink tops |
| main | `#f2e8d0` | bone: ribs, teeth |
| soft | `#ffc2cc` | stalk tips, bumps |
| dark | `#b23a55` | flesh: gums, stalks |
| glow | `#9be22e` | acid |
| accent | `#fff0b0` | glow-worm bulbs (the gold thread) |

**Water and light:**
- Warm crimson light from all round and no sun to speak of. The acid pools glow green.
- Ambient `#a04a5a`. Sun `#ffd0d8` at 1.2, turned (70, 0, 180).

**Prop kit:**

| prop | role | parts (glow) | size | note |
|---|---|---|---|---|
| Fang row | landmark | 13 | 152 × 114 × 24 | four fangs on a gum, each about 5 times taller than its root (root, shank, a thin point), so they read as fangs, not pawns; 4 rows = 52 parts |
| Rib | wall | 4 | 73 × 172 × 163 | rises from a wall top, leans in over the terraces; two meet over a neck |
| Acid pool | floor | 7 (5) | 64 × 34 × 64 | a glowing green pool in a fleshy octagonal rim, three bubbles |
| Flesh stalk | obstacle | 5 (1) | 37 × 80 × 35 | two leaning stems, a pale bulb, a glow-worm tip |
| Swallowed anchor | obstacle | 8 (1) | 65 × 76 × 62 | half sunk at a tilt, acid eating its crown |
| Swallowed gear | obstacle | 7 (2) | 56 × 52 × 56 | Clockwork's gear, swallowed whole: the land above, inside this one |
| Molar | obstacle | 4 | 41 × 56 × 40 | crown, two cusps, a gum collar |
| Flesh bumps | terrace | 6 | 54 × 23 × 32 | three soft domes for terraces and room edges |

![Beast props](../../art/props/new-lands/land-13-beast-props.jpg)
![Beast shot](../../art/props/new-lands/land-13-beast-shot.jpg)

---

## 14 Glitch Sea (4A)

The sea's memory, half loaded. Every prop is a shape from lands 1-10 (a coral pillar, a kelp, a boulder) that never
finished loading: grey stand-ins, wireframe tops, missing-texture checker. The water is electric screen blue.

**Layout:**

| act | studs | what happens |
|---|---|---|
| Loading | 0-900 | the first 200 studs are still the Beast's flesh pink, then the grid takes over; a loading bar at 25% over the first neck |
| Wireframe Reef | 900-2,800 | half-loaded corals and low-detail kelp; floor squares flicker |
| The Cursor | 2,800-3,900 | the widest room (1,050): a giant arrow cursor stuck in the floor, wire cubes hanging round it |
| Missing Textures | 3,900-5,700 | checker boulders, torn floor, stretched spikes; the last bar at 99%; gold light in the far fog |

**Landmark:** the Arrow cursor, at 3,350, placed at ×2.2 (about 300 tall). It is a tilted pixel stair of white on a
black backing, stuck tip-down in the floor.

**Palette:**

| role | colour | what uses it |
|---|---|---|
| floor | `#a4acc4` | unloaded grey-blue |
| face | `#141830` | near-black walls |
| top | `#3bff6e` | wireframe-green wall edges |
| main | `#8c93a8` | grey stand-ins |
| soft | `#f4f6ff` | the cursor, frames |
| dark | `#16121c` | checker black, holes |
| glow | `#3bff6e` | wireframe green |
| accent | `#ff2bd6` | missing-texture magenta |

**Water and light:**
- Flat screen light: no shafts and no shadows to speak of, with neon edges.
- Ambient `#8090c8`. Sun `#ffffff` at 0.8, turned (20, 0, 90).

**Prop kit:**

| prop | role | parts (glow) | size | note |
|---|---|---|---|---|
| Arrow cursor | landmark | 14 (2) | 110 × 140 × 70, placed at ×2.2 | a giant pointer stuck in the floor |
| Half-loaded coral | obstacle | 10 (8) | 48 × 81 × 48 | land 2's coral pillar: grey below, green wireframe above |
| Checker boulder | obstacle | 8 (4) | 42 × 39 × 36 | 2×2×2 magenta and black cubes, one slipped |
| Low-detail kelp | obstacle | 4 | 30 × 94 × 22 | land 3's kelp: three cubes with gaps, one popped sideways |
| Wire cube | high | 12 (12) | 96 × 86 × 92 | a tilted green wireframe cube hanging over a terrace |
| Loading bar | neck | 6 (1) | 134 × 72 × 120 | across a neck, 160+ up: a white frame, a gold fill at 25/50/75/99% (the gold thread) |
| Torn floor | floor | 5 (1) | 24 × 34 × 24 | floor squares lifted off a black hole, one magenta |
| Error sign | terrace | 4 (2) | 26 × 46 × 26 | a post and a board with a green ! |
| Stretched spike | obstacle | 3 (1) | 111 × 110 × 111 | a polygon pulled to the sky, a magenta edge |

![Glitch props](../../art/props/new-lands/land-14-glitch-props.jpg)
![Glitch shot](../../art/props/new-lands/land-14-glitch-shot.jpg)

---

## 15 The Golden Core (5B)

The bottom of everything. An avenue of gold pillars and gold rivers runs down the floor toward a white-gold sun at the
end. The slope eases out to a plain and the lane ends at the Core itself.

**Layout:**

| act | studs | what happens |
|---|---|---|
| The Avenue | 0-2,000 | gold pillars in pairs on both rims; one gold river starts down the middle |
| Gold Fields | 2,000-4,000 | gold crystals (the Starfall's, in gold), geysers, gold bars on the terraces; black rocks float over the rims |
| The Core | 4,000-6,100 | the slope eases to 1.5°, the walls fall to 160, the lane opens to 1,250 and the rivers meet; the lane ends at the Core |

**Landmark:** the Core, at 6,000, placed at ×1.6 (about 780 across and 520 tall). It is a white-gold ball, half sunk,
with an 8-point sunburst behind it and 8 rays. It can be seen from the Avenue's start through the clear water
(see 1,800).

**Palette:**

| role | colour | what uses it |
|---|---|---|
| floor | `#6a4526` | dark bronze ground, so the gold reads |
| face | `#22170e` | near-black rock walls |
| top | `#ffc23b` | gold rims |
| main | `#ffc23b` | gold |
| soft | `#fff0b0` | pale gold, crystal tips |
| dark | `#2a2018` | black rock |
| glow | `#fff0b0` | the Core, river caps |
| accent | `#ff7a1f` | molten orange, sparingly |

**Water and light:**
- White-gold light from the Core ahead; every shadow points back up the lane.
- Ambient `#a07a4a`. Sun `#fff2c8` at 4.0, turned (78, 0, 270), low and from the far end.

**Prop kit:**

| prop | role | parts (glow) | size | note |
|---|---|---|---|---|
| The Core | landmark | 13 (13) | 489 × 324 × 320, placed at ×1.6 | the end of the lane and of the world |
| Gold pillar | obstacle | 9 (1) | 70 × 100 × 70 | in pairs down the avenue: octagonal, a dark band, a glowing cap |
| Gold river | floor | 3 (3) | 53 × 22 × 110 per piece | flat gold glow slabs meandering toward the Core, 3 per 100 studs |
| Floating rock | high | 3 (1) | 28 × 36 × 28 | black rocks over the terraces, undersides lit gold |
| Gold bars | terrace | 6 | 42 × 25 × 20 | a stack of six ingots |
| Gold crystals | obstacle | 10 (1) | 83 × 68 × 59 | the Starfall's crystal cluster, in gold |
| Gold geyser | obstacle | 5 (3) | 30 × 75 × 30 | a ring with a narrowing column of light |
| Diamond line | neck | 5 (2) | 89 × 14 × 9 | gold diamonds on a line between two gold pillars |

![Core props](../../art/props/new-lands/land-15-core-props.jpg)
![Core shot](../../art/props/new-lands/land-15-core-shot.jpg)

---

## Water zones (`tools/map/water_zones.py` format)

These go after the Underworld's row, in this order:

```python
    {"name": "Starfall Trench", "water": (158, 58, 156), "see": 1500, "thick": 0.75, "tint": (255, 232, 250), "vivid": 0.0, "shafts": 0.3,
     "specks": (255, 246, 192), "ceiling": (190, 124, 189), "glow": (255, 246, 192), "light": "nebula magenta; the Fallen Star lights its crater white-gold; star specks"},
    {"name": "Clockwork Deep", "water": (52, 132, 128), "see": 1600, "thick": 0.65, "tint": (255, 240, 214), "vivid": 0.05, "shafts": 0.55,
     "specks": (255, 214, 140), "ceiling": (113, 173, 170), "glow": (255, 196, 107), "light": "verdigris teal water, warm lamplight on the brass; amber shafts"},
    {"name": "Inside the Beast", "water": (186, 60, 84), "see": 1300, "thick": 0.8, "tint": (255, 226, 232), "vivid": 0.0, "shafts": 0.2,
     "specks": (255, 190, 205), "ceiling": (209, 125, 141), "glow": (182, 255, 58), "light": "warm crimson from all round, no sun; the acid pools glow green"},
    {"name": "Glitch Sea", "water": (40, 78, 200), "see": 1300, "thick": 0.8, "tint": (226, 236, 255), "vivid": 0.05, "shafts": 0.0,
     "specks": (59, 255, 110), "ceiling": (108, 134, 218), "glow": (59, 255, 110), "light": "flat screen light, no shafts, no shadows; neon edges"},
    {"name": "The Golden Core", "water": (255, 204, 128), "see": 1800, "thick": 0.5, "tint": (255, 246, 226), "vivid": 0.0, "shafts": 0.9,
     "specks": (255, 240, 176), "ceiling": (255, 221, 170), "glow": (255, 240, 176), "light": "white-gold from the Core ahead; every shadow points back up the lane"},
# GROUND += [(180, 138, 216), (143, 179, 173), (232, 112, 124), (164, 172, 196), (106, 69, 38)]
# FACES  += [(58, 20, 88), (31, 74, 79), (126, 28, 54), (20, 24, 48), (34, 23, 14)]
```

- **The fog works the same way as in the other lands:** linear, ending at see / thick (Starfall 2,000, Clockwork 2,460,
  Beast 1,625, Glitch 1,625, Core 3,600).
- **The Core's long view is on purpose:** the Core has to be seen from far up the Avenue.

## Rebuilding the pictures

```sh
python3 art/props/new-lands/lands.py                     # tables + props.json
heavy --mb 3000 -- blender --background --python tools/blender/new_lands_kit.py -- "$TMPDIR/nl"   # prop cards + shots (--only <land>, --fast)
python3 tools/blender/new_lands_sheet.py "$TMPDIR/nl" "/home/hugo/Pictures/Ride a Fish/new-lands" --repo-copies art/props/new-lands
```

- **The renders are stand-ins.** The lane is drawn at real scale from each land's numbers, with Underworld sharks and
  rays for the herd and a rider for scale. They show layout and colour, not the final map.
- **Every prop is drawn from the same boxes as `props.json`,** so what is on the cards is what a loader would build.

## Open, and risks for whoever builds it

- **Land 11's start depth is a guess.** The entry step is 32 studs below the portal floor (2,668), giving a 2,700 m
  start. Pip owns the transition (task pt) and was asked; every depth here moves with it.
- **Adding these lands to `greybox.py` widens every earlier land.** `grow()` = 1 + WIDER × at / TOTAL, and TOTAL is the
  sum of all lengths. Appending about 28,700 generator studs of land would re-scale every existing land's width. Pin
  TOTAL to its current value (or give the new lands their own widths, as here) before building, and diff against
  `art/map/greybox/parts.json`.
- **The 1.33 game/generator factor comes from one land (the Underworld loop).** Check it with `Lane.S` once a land is
  built.
- **The seconds assume `LandPace` 116.** Faster pace for the new lands shortens them in proportion (Haru, b1).
- **Movement isn't coded:** gears turning, turntables, piston rods, the loading bar's fill per neck, and floating rocks
  drifting are all marked in the notes, but none is in `src/`. All of it would be client-side tweens on loose parts.
- **The lane ends at 7,480 m.** Check that nothing in the game caps the depth readout or the camera below that.
- **The Beast is narrower (360-420 necks).** Watch the herd's crowding there with big creatures; widen to 420-460 if it
  jams.
