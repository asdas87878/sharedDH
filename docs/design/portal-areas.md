# The second dive: the portal areas

Up: [the map method](map-method.md), [props and landmarks](props-and-landmarks.md). The user's cards:
[art/concepts/areas](../../art/concepts/areas/README.md).

The user (via the main chat, 2026-12-06): "we need to make new areas. they are going to be in a seperate area, you will go
through a portal (hugo is building portal, dw bout that yet)... lets start with beast, then starfall, then glitch, then
clockwork, then golden core." Then, asked whether they are separate: **"one long second dive, 5 seperate areas, not
seperated by portals. they are just distinct. But its one large area they are connected".**

## What it is
- **One portal (Hugo's) into one small room, then one long dive**, the five areas in a row and joined the way the main
  dive's lands join: Inside the Beast, Starfall Trench, Glitch Sea, Clockwork Deep, The Golden Core. Each keeps its own
  colours, water, props and set pieces; the lane, walls, necks and flags run straight on from one to the next. A gate
  marks each area's start. The dive ends in a closed canyon end.
- **Where:** from **x −12,000** (the room at (−12000, 0, 0)), running toward +z: 5,000 studs clear of the main map's cliffs
  (x −1,000 to 7,000), so neither shows in the other's fog or streams to a player in the other. About 13,000 studs of +z
  were thought free (no reason found written down): since w1 the built dive reaches z 15,470 and its laps go on to
  z 91,000 (below SplitZ, 100,000), drifting 62 studs toward −x a lap, away from the main map; the Underworld's laps
  (x 3,000 − 224 a lap, from z 20,600) never come near.
- **Size (w1, 2026-12-07, after Hugo's playtest: "Make each segment a little longer, from areas 11-15, make land overall
  a little wider, add infinite loop to last segment"):** areas 11-15 each 2,900 of lane (Inside the Beast 3,200), about
  20% longer than the 2,400 (2,600) before; the lane about 19% wider (`Wide` 1.6 → 1.9 in `tools/map/areas.py`: 96 at
  the room, as before, so the portal's landing is unchanged, growing to about 715 where it was 600); 15,300 studs of lane
  to the loop's end and 478 more built past it (the tail), about 1,925 deep, reaching z about 15,470; 52,818 boxes
  (39,437 before); 30 necks. Loader: 91 files, about 6.6 MB. Lands 1-10 are unchanged ("land overall" read as the
  second dive's). Boxes within 1,200 studs, the most anywhere in each land, before → after: Beast's Mouth 4,125 → 4,370,
  Inside the Beast 7,011 → 7,811, Starfall 8,221 → 7,891, Glitch Sea 8,308 → 8,592, Clockwork Deep 7,869 → 8,560,
  Golden Core 7,208 → 8,336 (Clockwork Deep had frames over 33 ms before: m3).

| Land | Area | Lane (studs) | Slope |
|---|---|---|---|
| Beast's Mouth | Inside the Beast | 0 to 500 | 2.5° |
| Inside the Beast | Inside the Beast | 500 to 3,700 | 4.5° |
| Starfall Trench | Starfall Trench | 3,700 to 6,600 | 6° |
| Glitch Sea | Glitch Sea | 6,600 to 9,500 | 7° |
| Clockwork Deep | Clockwork Deep | 9,500 to 12,400 | 8° |
| The Golden Core | The Golden Core | 12,400 on, endless from 13,537 | 9° |

- **The endless Golden Core (w1, 2026-12-07; Hugo's Endless rules, as the Underworld's: seamless, no teleport, the
  cheapest, the same fish and Oxygen, sizes and colours a little better the further):** the Core's last three rooms
  (lane 13,537 to 15,300) are the stretch, shown again lap after lap (44 at most, `Config.SecondDive.Loop`), each lap
  62 studs over and 279 lower. The generator makes the seam: the stretch's rooms turn so it heads −3° on average,
  both sides pinch at its start and end, its sides and the river wander repeat exactly, and the far sun stands in its
  last room, so it is there every lap. `path.json` "Loop" holds the numbers Config must have; one more room is built
  past the stretch (the tail: the server puts it away). The game: `Shared/Endless` is a class, `Endless.Second` beside
  the Underworld's `Endless.Main`, picked by `Dives.of` (`Endless.of`, `Endless.fold`); `Lib/Stretch.Second`,
  `EndlessController.Second` (attribute `EndlessLaps2`), Course's `getLane2`, FishService's second stream. Offline:
  `lune run tools/creatures/second_loop_check.luau <place>`. Not seen in Studio yet (w6).

## The areas built
- **Inside the Beast (card 3B):** pink flesh floor, deep red walls, a deep red haze under the floor, bone teeth, a little
  yellow glow (bile). Props: tooth spikes, flesh mounds, glowing gut polyps, rows of teeth, tall fangs, bile pools. Set
  pieces: a solid bone **rib arch over every neck**, great teeth and a bile spring, a dark **far fish** over the side of
  its last room (no collision).
- **Starfall Trench (card 5A):** indigo floor, the darkest walls, a lit violet haze, pink-purple crystals well over the
  floor, white-gold stars, orange meteors. Props: crystal clusters, fallen meteors (dark crust, lit cracks), pale crystal
  steps, shard rows, scorched lumps, star dust. Set pieces: a **meteor gate** (two pale columns, a meteor falling between
  them, its trail streaming back), fallen stars in crystal craters, a crystal stair, a **comet** high over its last room.
- **Glitch Sea:** dark violet floor and walls, a deep violet haze, neon green, pink and cyan. Props: checker stacks,
  wireframe cubes, pixel towers, glitch slabs, floating bits, lit tiles. Set pieces: a **cyan wire arch over every neck**,
  a missing-picture block (pink and black checks), a loading ring (lit and dark blocks), a checker **whale** over the side
  of its last room.
- **Clockwork Deep:** rust floor, dark brown walls, a brown haze, brass, copper, iron and ember. Props: standing gears,
  pipe works, furnace stacks, bolt piles, cog lumps, ember vents, chimneys. Set pieces: a **gear arch** gate, a clock
  tower, a gear wall, a **great gear** standing face on over its last room.
- **The Golden Core:** dark brown floor, gold walls, a pale gold haze, gold, molten orange and a white sun. Props: gold
  heaps, ingot stacks, veined rock, gold spires, nugget piles, molten pools, obelisks. Set pieces: a **gold gate**, a molten
  fall, a hoard, a **molten river** down the lane (lit strips, 22 wide, wandering either side of the middle, no collision:
  the dive's biggest Neon surface), and the **sun** straight ahead over the dive's end.

Renders (Blender stand-ins for light and fog): `art/map/areas/second/renders/` (land02 the Beast, land03 Starfall,
land04 Glitch, land05 Clockwork, land06 the Golden Core, border02 a join, whole from above).

## For other chats
- **Studio:** `tools/studio/areas/second/*.luau`, run in order with `run_luau.js`, builds
  `Workspace.PortalAreas.SecondDive` and touches nothing else (it never replaces `ClaudeBlockout`). The room's folder is
  **Room**, not Dock, so the game's Dock lookups don't find it.
- **The portal (Hugo):** the marker **PortalLanding** (14 by 14, see-through, non-solid, in the room) is where a player
  lands.
- **Game code:** the dive's path for the herd is `art/map/areas/second/path.json`, in the main map's format, its lands
  named. Nothing in `src/` reads `PortalAreas` yet: the herd, riding, oxygen and the water need to learn about it.
- **Water:** `water_look.luau` picks a land by the main lane's line, so in the dive it would show the main map's colours.
  The dive needs its own zones (the haze colours are in `REGIONS` in `tools/map/areas.py`) before a Play check.
- **Rebuild:** `AREA=second python tools/map/greybox.py`, then `AREA=second python tools/map/greybox_luau.py`. Without AREA
  both build the main map exactly as before (checked byte for byte against the commit before, with and without PROPS2).
- **A new area** is a region in `REGIONS` (colours, water, props, set pieces) and a land in the dive's list. Optional
  keys: `FarSide` (0 = straight ahead, else 1 or -1; default alternates by land), `FarFlat` (the far piece faces the
  rider instead of side on), `FarUp` (its height over the floor, default 150), `River` (a colour: a lit river down the
  lane), `GateEveryNeck` (the gate over every neck, not only the area's first).

## Open
1. Not yet seen in Studio (Studio was closed on this PC). The light, fog and glow need a Studio look, and the Neon load
   (the Golden Core's river most of all) a frame-rate check.
2. The dive's water zones (above).
3. **The main map's arches may have their pieces turned the wrong way.** `setpieces.arc` turns each block by −tang about z,
   which crossed the curve in the Beast's ribs (fixed there with +tang). Not checked in a render of the main map.
