# The next five areas: options to pick from

Up: [Home](../../Home.md). Written 2026-12-06 (NULLROOM task c1, for Hugo). **Concepts only: nothing is in the game,
nothing was uploaded, and the creatures are rough concept builds, not gate-passed models.** These are the lands behind
the new Underworld end portal ([progression-2](progression-2.md)), going deeper and stranger. They follow
[Findings](../Findings.md) (lands told apart by hue, not darkness; chunky, bright, cheap) and the
[style workouts](../style/Style%20workouts.md). Nothing here copies Ride a Dino's models.

## How to pick

**Pick one letter per area, for example `1B, 2A, 3C, 4B, 5A`.** Each area has a role (the order of the dive), and each
option is a different answer to it. Options are free to move between areas if a pick leaves a gap (the Glowshroom Grotto
was first 1C and moved to 3C).

- Overview of all 13 options: [overview.jpg](../../art/concepts/next-areas/overview.jpg)
- One sheet per area, with every fish: [area 1](../../art/concepts/next-areas/area-1-options.jpg),
  [area 2](../../art/concepts/next-areas/area-2-options.jpg), [area 3](../../art/concepts/next-areas/area-3-options.jpg),
  [area 4](../../art/concepts/next-areas/area-4-options.jpg), [area 5](../../art/concepts/next-areas/area-5-options.jpg)
- Full-size PNGs on Hugo's PC: `~/Pictures/Ride a Fish/next-areas/`

| Area | Role | Options |
|---|---|---|
| 1 (land 11) | Through the portal | 1A Frostbite Rift, 1B The Jewel Box |
| 2 (land 12) | Someone built this | 2A Drowned Temple, 2B Clockwork Deep, 2C Toxic Trench |
| 3 (land 13) | The land is alive | 3A Gummy Deep, 3B Inside the Beast, 3C Glowshroom Grotto |
| 4 (land 14) | Reality breaks | 4A Glitch Sea, 4B Upside-Down Sea |
| 5 (land 15) | The bottom of everything | 5A Starfall Trench, 5B The Golden Core, 5C The Void |

## What the pictures are (and are not)

- **The vignette** is one stretch of lane in the map's own build (10-stud squares, waving sides, terraces and a drop),
  with the land's landmarks and its four fish: the school, the Rare/Epic, the one being ridden, the Mythic or Secret.
- **The fog in the vignette is scaled to the picture**, so the land reads in one frame. It is not the game's numbers.
  The game's numbers are the **Water** line of each option, in the format of `tools/map/water_zones.py` (water, see,
  thick, tint, glow), ready to add as a land when one is picked.
- **The fish are rough concept builds** in a quick parametric kit, to show the idea, size and colour. A picked fish gets
  built properly in the voxel kit by the creature brief, and passes the gate, like every other creature.
- **Bloom** is added only on the options that lean on glow (2B, 2C, 3B, 3C, 4A, 5A), and kept light, because weak phones
  lose it. Those options carry an "On a phone" note where the glow carries the look.
- **Rarities:** each option spreads its four fish from Common to Mythic or Secret, as the task asked. The real rarity
  mix past the portal (does the ladder start again, or does every land past it sit higher?) is Echo's call in
  [progression-2](progression-2.md); the fish can be re-ranked without changing the looks.
- **Names** were checked against every creature in the game, the [roster list](roster-list.md), the 24
  [Cosmic](cosmic.md) concepts and the leviathan and seahorse workouts: none collides. Most fish are real prehistoric or
  real living animals with one twist, as the roster does.

## Area 1 (land 11): Through the portal

The first thing past the fire: relief and surprise. Each option breaks hard from the Underworld's dark heat. **Pick one: 1A, 1B.** Sheet: [area-1-options.jpg](../../art/concepts/next-areas/area-1-options.jpg).

### 1A: Frostbite Rift

Through the fire into ice: a frozen land under the Underworld, bright and cold after the dark heat.

- **Palette:** floor `#d4e8f4`, floor2 `#c4def0`, terrace `#a8d4ec`, top `#f4fbff`, wall `#4f8fd6`; accents `#eaf7ff`, `#a8ecff`, `#4f8fd6`, `#23305e`, `#7fe6ff`.
- **Light:** white-blue daylight from nowhere, sharp shadows; snow drifting.
- **Water** (water_zones format): water (198, 232, 248), see 1800, thick 0.50, tint (236, 250, 255), glow (127, 255, 240).
- **Nearest land:** Coral Reef's sky blue; told apart by being nearly white.
- **Landmarks:** ice spires with white points; a giant beast frozen in a block of clear ice; an ice bridge over the lane, hung with icicles; snow caps on every terrace.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Frost Minnow | plain fish | 5 | a pale blue minnow whose fin tips are frosted white |
| Epic | Glacier Narwhal | whale | 14 | a speckled white whale with a long tusk of ice that glows |
| Legendary | Icefang Nothosaur | long-neck reptile | 22 | a long, low sea lizard (a real Triassic one) with crossed fangs and a ridge of frost; halo eyes |
| Mythic | Iceberg Wyrm | serpent | 42 | a sea serpent with icebergs riding its back, breathing snow |

### 1B: The Jewel Box

Inside a geode the size of a mountain: cream rock cracked open, gems of every colour growing from it.

- **Palette:** floor `#efe2cc`, floor2 `#e4d3b8`, terrace `#d9c4a4`, top `#f7eedf`, wall `#a88a66`; accents `#efe2cc`, `#a88a66`, `#ff3b6b`, `#2fd68a`, `#3b7bff`, `#ffc23b`.
- **Light:** warm cream, the gems lighting their own patches in five colours.
- **Water** (water_zones format): water (236, 214, 190), see 1800, thick 0.55, tint (255, 240, 236), glow (255, 95, 210).
- **Nearest land:** no land is cream; the Shallows' sand floor is nearest.
- **Landmarks:** gem clusters in five colours; a cracked-open geode the lane runs through; a hanging chandelier of crystals; cream rock with gem veins.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Gemback Guppy | plain fish | 5 | a little fish with one big ruby growing out of its back |
| Rare | Ruby Ammonite | coiled shell | 10 | a real prehistoric coiled-shell squid, its shell cut from ruby |
| Legendary | Anvilfin Shark | shark | 22 | Stethacanthus, the real shark with an anvil on its back; here the anvil is an emerald |
| Mythic | Geode Bowhead | whale | 44 | a stone bowhead whale split down one side, crystals glowing in the crack |

## Area 2 (land 12): Someone built this

Something made by hands (or machines) down here, older than the dive: ruins to ride through. **Pick one: 2A, 2B, 2C.** Sheet: [area-2-options.jpg](../../art/concepts/next-areas/area-2-options.jpg).

### 2A: Drowned Temple

A lost kingdom of sandstone and gold, half buried: columns, a stepped temple, coins in the sand.

- **Palette:** floor `#f0dca8`, floor2 `#e6cf94`, terrace `#d4b072`, top `#2fbf9a`, wall `#b5653a`; accents `#f0dca8`, `#d4b072`, `#ffc83d`, `#2fbf9a`, `#b5653a`.
- **Light:** jade water, a warm gold sun on the stone.
- **Water** (water_zones format): water (70, 178, 168), see 1800, thick 0.55, tint (230, 255, 240), glow (255, 200, 61).
- **Nearest land:** Shipwrecks' teal, but greener, and with warm sandstone where the wrecks are brown.
- **Landmarks:** columns, whole and broken; a stepped temple with a stone fish head over its door; a gate of two columns over the lane; coins scattered in the sand.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Coin Carp | plain fish | 5 | a round gold carp with scales like coins; one coin missing |
| Rare | Temple Coelacanth | plain fish (living fossil) | 12 | the real living fossil with fins on stalks, its scales tiled like temple stone |
| Legendary | Pharaoh Ray | flat | 22 | a ray in a striped gold and jade headdress, a jewel on its brow |
| Mythic | Jade Idol Serpent | serpent | 42 | the temple's jade statue of a serpent, woken: gold crown, gold light in its cracks |

### 2B: Clockwork Deep

A drowned machine as big as a land: brass gears turning, copper pipes, a clock tower, steam and lamplight.

- **Palette:** floor `#6a6f78`, floor2 `#5c616b`, terrace `#8a6a48`, top `#d9a441`, wall `#3a3f4a`; accents `#6a6f78`, `#3a3f4a`, `#d9a441`, `#b8642f`, `#2e8c8c`, `#ffb13b`.
- **Light:** lamplight amber; brass glints, steam in the shafts.
- **Water** (water_zones format): water (196, 150, 84), see 1800, thick 0.60, tint (255, 240, 214), glow (255, 177, 59).
- **Nearest land:** the Vents' ember, but yellow and lighter: lamplight, not fire.
- **Landmarks:** gears half sunk in the floor; copper pipes and steam valves; a clock tower with a gear face; one giant gear standing over the lane.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Wind-up Minnow | plain fish | 5 | a tin fish with rivets and a wind-up key on its back |
| Epic | Brass Horseshoe Crab | crawler | 12 | the real living fossil rebuilt in brass plates, a gear on its brow, a long tail spike |
| Legendary | Shear-jaw Edestus | shark | 24 | Edestus, the real 'scissor-tooth' shark; here its jaws are shears worked by pistons |
| Mythic | Furnace Leedsichthys | giant | 46 | the biggest real fish ever, as a steam engine: a furnace for a mouth, smokestacks, portholes |

### 2C: Toxic Trench

Where the world's barrels ended up: acid-green water, glowing slime rivers, a cracked dome, mutants.

- **Palette:** floor `#4a5e40`, floor2 `#43563a`, terrace `#5a5a40`, top `#8aa04a`, wall `#2a3324`; accents `#3a4a34`, `#2a3324`, `#7cff3a`, `#ffd93b`, `#7a3fa0`, `#8a4b2a`.
- **Light:** acid green; slime pools light the floor from below.
- **Water** (water_zones format): water (150, 205, 60), see 1500, thick 0.65, tint (240, 255, 220), glow (124, 255, 58).
- **Nearest land:** no land is yellow-green; Kelp's mint is the nearest.
- **Landmarks:** leaking barrels (purple, yellow bands); glowing slime pools and a slime river; rusted pipes dripping; a cracked containment dome with hazard stripes.
- **Overlap:** shares a look family with the 'radioactive-toxic' picture in Pictures/Ride a Fish.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Glow Goby | plain fish | 5 | a little goby that glows green from eating slime |
| Epic | Two-Head Shark | shark | 14 | a mutant shark with two heads that never agree where to go |
| Legendary | Five-Eye Opabinia | crawler | 20 | Opabinia, a real Cambrian animal with five eyes on stalks and a claw on a trunk |
| Mythic | Mega Blob | bulbous | 30 | a blobfish grown huge on slime, barrels stuck in its jelly, dripping glowing ooze |

## Area 3 (land 13): The land is alive

The ground itself is soft and strange: you are riding through something, not over it. **Pick one: 3A, 3B, 3C.** Sheet: [area-3-options.jpg](../../art/concepts/next-areas/area-3-options.jpg).

### 3A: Gummy Deep

A sea of sweets: lemon water, mint cliffs, see-through gummy blocks, lollipop coral, sprinkles on the floor.

- **Palette:** floor `#fff2c4`, floor2 `#ffe9a8`, terrace `#a8f0d0`, top `#ff9ac4`, wall `#5fd0a8`; accents `#fff2c4`, `#5fd0a8`, `#ff8ab8`, `#6fffc8`, `#a07bff`, `#ff3b4a`.
- **Light:** bright lemon, soft shadows; pink and mint gummies glow a little where light passes through.
- **Water** (water_zones format): water (253, 228, 154), see 1800, thick 0.50, tint (255, 250, 236), glow (111, 255, 200).
- **Nearest land:** no land is lemon; the Golden Core (5B) is the nearest option, but white-gold and dark-floored.
- **Landmarks:** lollipop coral; see-through gummy blocks; a wobbling jelly tower with a cherry; a candy-striped arch over the lane; sprinkles scattered on the floor.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Gumdrop Fish | plain fish | 5 | a round see-through gummy fish in five flavours |
| Rare | Wobble Jelly | jelly | 12 | a mint jelly that wobbles like dessert, gummy worms for arms |
| Legendary | Taffy Tanystropheus | long-neck reptile | 26 | Tanystropheus, the real reptile whose neck was longer than its body, striped like stretched taffy |
| Mythic | Sundae Beluga | whale | 38 | a beluga with pink frosting, three scoops and a cherry on its back, sprinkles everywhere |

### 3B: Inside the Beast

The lane runs through something that swallowed the sea: ribs overhead, a ring of teeth, acid pools.

- **Palette:** floor `#e86f7a`, floor2 `#d85f6c`, terrace `#c04a5c`, top `#ff9aa8`, wall `#8a1f3a`; accents `#e86f7a`, `#8a1f3a`, `#f2e8d0`, `#b6ff3a`, `#ff9aa8`.
- **Light:** warm crimson from all round, no sun; the acid pools glow green.
- **Water** (water_zones format): water (176, 64, 96), see 1300, thick 0.80, tint (255, 226, 232), glow (182, 255, 58).
- **Nearest land:** the Vents' red, but pinker and softer: flesh, not fire.
- **Landmarks:** giant ribs arching over the lane; a ring of teeth: the way in; green acid pools; a swallowed ship's anchor; fleshy bumps and stalks.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Gut Lamprey | worm | 6 | a pink lamprey with a round sucker mouth full of little teeth |
| Rare | Hallucigenia | worm | 12 | a real Cambrian worm so strange it was first drawn upside down: spines on top, legs below |
| Legendary | Gullet Chimaera | plain fish (ghost shark) | 20 | a ghost shark (a real chimaera): huge eyes, a whip tail, a venom spine; it lives in here |
| Mythic | Great Swallower | invented (real base) | 36 | the real black swallower eats fish bigger than itself; this one has a whole shark in its glass belly |

### 3C: Glowshroom Grotto

A cave of giant mushrooms: plum water, orange and teal caps, glowing gills and spores drifting like snow.

- **Palette:** floor `#5b3f6e`, floor2 `#654878`, terrace `#7a9a4a`, top `#9fd06a`, wall `#3d2850`; accents `#5b3f6e`, `#3d2850`, `#ff7a3d`, `#2fd6c0`, `#5fffe0`, `#9fd06a`.
- **Light:** dim plum; the caps' gills and the spores are the light.
- **Water** (water_zones format): water (140, 96, 156), see 1500, thick 0.70, tint (240, 226, 255), glow (95, 255, 224).
- **Nearest land:** Twilight's lilac and, three lands up, the Underworld's indigo: warmer and with orange caps, but the nearest to an old land of any option.
- **Landmarks:** mushrooms in three sizes, gills glowing; one colossal mushroom over the lane raining spores; root arches; moss puffballs.
- **On a phone:** leans on glow (gills, spores): on a weak phone it is a plum cave with orange caps.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Capped Blenny | plain fish | 5 | a round-faced little blenny wearing an orange mushroom cap |
| Epic | Lantern Trilobite | crawler | 12 | a real trilobite, lamps of glowing fungus along its shell |
| Legendary | Toadstool Henodus | shelled | 22 | Henodus, a real flat-shelled Triassic reptile, its shell a spotted toadstool cap; halo eyes |
| Secret | Sporemother | jelly | 34 | a jellyfish that is half mushroom, raining glowing spores as it pulses |

## Area 4 (land 14): Reality breaks

This deep, the rules stop working: the world glitches or turns over. **Pick one: 4A, 4B.** Sheet: [area-4-options.jpg](../../art/concepts/next-areas/area-4-options.jpg).

### 4A: Glitch Sea

The sea stops loading: missing-texture checker rocks, wireframe arches, cubes hanging in the water, lag.

- **Palette:** floor `#4a3e5e`, floor2 `#544868`, terrace `#3e3450`, top `#3bff6e`, wall `#2e2440`; accents `#4a3e5e`, `#2e2440`, `#ff2bd6`, `#3bff6e`, `#3be8ff`.
- **Light:** violet-magenta; flat, harsh light like a screen; neon edges.
- **Water** (water_zones format): water (120, 70, 150), see 1300, thick 0.80, tint (240, 226, 255), glow (59, 255, 110).
- **Nearest land:** the Underworld's indigo at the same value, but redder: the neon is what tells it apart.
- **Landmarks:** magenta-and-black checker boulders (missing texture); green wireframe cubes; a loading-bar bridge; a giant arrow cursor stuck in the floor; floor squares that flicker.
- **On a phone:** leans hardest on glow: on a weak phone the wireframes are thin green bars on near-black.
- **Overlap:** the Cosmic 'Error' eel (cosmic.md #13) is in the same family; this land would be its home.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Pixel Fish | plain fish | 5 | a fish of big pixels, some of them out of place |
| Rare | Wireframe Shark | shark | 14 | a shark that never loaded: only its edges, in green light |
| Legendary | Buffering Ray | flat | 22 | a ray with a loading ring spinning over it; it stutters as it swims |
| Secret | Missing Whale | whale | 42 | a whale whose texture never arrived: all magenta and black checker |

### 4B: Upside-Down Sea

Down here the sky is below you: clouds on the floor, islands hanging upside down, waterfalls flowing up.

- **Palette:** floor `#b8e2ff`, floor2 `#a8d8ff`, terrace `#ffffff`, top `#f4f8ff`, wall `#7ab0e8`; accents `#b8e2ff`, `#ffffff`, `#ffc870`, `#5ad05a`, `#b07a4a`.
- **Light:** sunset peach; the light comes from BELOW, so shadows fall upward.
- **Water** (water_zones format): water (255, 214, 168), see 1800, thick 0.45, tint (255, 246, 232), glow (255, 240, 160).
- **Nearest land:** no land is peach; told apart at once by the light from below.
- **Landmarks:** clouds on the floor; islands hanging upside down with palms pointing down; waterfalls flowing up; the sun under the floor, seen through a hole; a rainbow arc.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Cloud Hatchetfish | plain fish | 5 | a silver hatchetfish with cloud puffs for fins |
| Epic | Sky Eagle Ray | flat | 14 | a spotted eagle ray, its wings a sky from day on top to sunset beneath |
| Legendary | Sunset Sailfish | plain fish (sail) | 22 | a sailfish whose great sail holds a sunset that glows; halo eyes |
| Mythic | Cloud Humpback | whale | 46 | a humpback swimming belly-up, its long white flippers like wings, a cloud bank on its back |

## Area 5 (land 15): The bottom of everything

The end of the game's world: a last land that feels like the end (or the start of space). **Pick one: 5A, 5B, 5C.** Sheet: [area-5-options.jpg](../../art/concepts/next-areas/area-5-options.jpg).

### 5A: Starfall Trench

The bottom of the sea opens onto space: nebula water, star sand, a fallen star in its crater, a planet.

- **Palette:** floor `#4a3a72`, floor2 `#43346a`, terrace `#4a3a6a`, top `#8a5aff`, wall `#1e1438`; accents `#3a2a5a`, `#1e1438`, `#8a5aff`, `#ff5fd2`, `#fff6c0`, `#3be8ff`.
- **Light:** nebula magenta; the fallen star lights the land white-gold; stars in the water.
- **Water** (water_zones format): water (122, 48, 144), see 1500, thick 0.75, tint (246, 230, 255), glow (255, 246, 192).
- **Nearest land:** the Underworld's indigo, but magenta: told apart by the warm star-light.
- **Landmarks:** a fallen star in a crater (the land's light); a ringed planet resting on a terrace; star-studded rocks; violet crystals; a comet overhead.
- **On a phone:** leans on glow (stars, the fallen star): on a weak phone it is a magenta land with a pale star shape.
- **Overlap:** next to the Cosmic rarity's look (cosmic.md); this would be where Cosmics turn up.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Star Minnow | plain fish | 5 | a little night-blue fish freckled with stars |
| Epic | Meteor Crab | crawler | 12 | a crab whose shell is a meteorite, still glowing in its cracks |
| Legendary | Nebula Orthocone | cone shell | 24 | a real straight-shelled giant squid of the old seas, its shell full of a pink nebula |
| Mythic | Comet Oarfish | serpent (ribbon) | 46 | the real oarfish, the longest bony fish: a ribbon of night sky with a crest that burns like a comet |

### 5B: The Golden Core

At the bottom of the world, the planet's heart: a white-gold sun ahead, gold pillars, rivers of gold.

- **Palette:** floor `#3a2a1a`, floor2 `#33241a`, terrace `#5a3a1a`, top `#ffc23b`, wall `#20160e`; accents `#3a2a1a`, `#20160e`, `#ffc23b`, `#fff0b0`, `#ff7a1f`.
- **Light:** white-gold from the Core ahead; every shadow points back up the lane.
- **Water** (water_zones format): water (255, 204, 128), see 1800, thick 0.50, tint (255, 246, 226), glow (255, 240, 176).
- **Nearest land:** the Vents' ember and the Clockwork Deep (2B) are warm too; this is the brightest, almost white.
- **Landmarks:** the Core: a white-gold sun at the end of the land; gold pillars with glowing caps; rivers of gold along the floor; black rocks floating in its pull; gold bars in the sand.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Gold Flake Fish | plain fish | 5 | a little dark fish covered in flakes of gold leaf |
| Epic | Ingot Cowfish | bulbous | 10 | a cowfish that is a gold bar with fins, two little horns |
| Legendary | Solar Thresher | shark | 24 | a thresher shark whose tail is a whip of sunlight, twice its body long |
| Mythic | Sun Mola | disc | 36 | the real ocean sunfish, as a sun: a great gold disc, its fins burning white |

### 5C: The Void

Past the last light, nothing: a white-out, black cubes floating, stairs to nowhere, one red door.

- **Palette:** floor `#f4f4f8`, floor2 `#ececf2`, terrace `#e0e0e8`, top `#ffffff`, wall `#d0d0da`; accents `#f4f4f8`, `#d0d0da`, `#141418`, `#ff3b4a`.
- **Light:** a white-out from every side, no colour but black and one red.
- **Water** (water_zones format): water (240, 240, 246), see 1500, thick 0.80, tint (255, 255, 255), glow (255, 59, 74).
- **Nearest land:** nothing: the only white land.
- **Landmarks:** black cubes floating; stairs to nowhere; a giant closed eye in the floor; a red door standing alone; red lamps on black posts.

| Rarity | Fish | Archetype | Size | Idea |
|---|---|---|---|---|
| Common | Paper Fish | plain fish | 5 | a folded paper fish, creased down the middle |
| Epic | Origami Ray | flat | 14 | a ray folded from one red sheet, its edges sharp |
| Legendary | Shadow Xenacanthus | serpent (eel-shark) | 24 | Xenacanthus, a real eel-shaped shark with a spine on its head, as a pure black shadow with white eyes |
| Secret | The Dreamer | giant | 50 | something vast and pale asleep in the white, its eye closed; the last thing at the bottom |

## Rebuilding the pictures

All in the repo; Blender 5.2 headless (Eevee), no paid generation.

- The options (themes, palettes, water, landmarks, fish, props): `art/concepts/next-areas/areas.py`. Change an option
  there and rebuild.
- The renders (about two minutes for all 13 at full size on a GTX 1650; `--fast` for quick 960x540 tries, `--only 2A,4B` for some):
  `blender --background --python tools/blender/concept_kit.py -- art/concepts/next-areas/areas.py <renders folder>`.
  On Hugo's PC run it through `heavy --mb 3000`. The kit is `tools/blender/concept_kit.py` (boxes batched per colour,
  the lane, the body plans, the fog in the shader with no Atmosphere, as in workout 1).
- The sheets: `python3 tools/blender/next_areas_sheet.py <renders folder> "<sheets folder>" --repo-copies art/concepts/next-areas`
  (writes the five area sheets and the overview as PNGs, and the JPEG copies linked above).
