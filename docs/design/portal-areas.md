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
  are free: the five areas as planned (3,100 + 4 × 2,400 = 12,700 of lane) fit, so keep the later areas at about 2,400.
- **Size so far:** room 240 wide, 200 deep; lane 96 wide at the room, growing to about 600; 5,500 studs of lane, 525 deep;
  16,242 boxes; 12 necks.

| Land | Area | Lane (studs) | Slope |
|---|---|---|---|
| Beast's Mouth | Inside the Beast | 0 to 500 | 2.5° |
| Inside the Beast | Inside the Beast | 500 to 3,100 | 4.5° |
| Starfall Trench | Starfall Trench | 3,100 to 5,500 | 6° |
| (to build) | Glitch Sea, Clockwork Deep, The Golden Core | about 2,400 each | steeper |

## The areas built
- **Inside the Beast (card 3B):** pink flesh floor, deep red walls, a deep red haze under the floor, bone teeth, a little
  yellow glow (bile). Props: tooth spikes, flesh mounds, glowing gut polyps, rows of teeth, tall fangs, bile pools. Set
  pieces: a solid bone **rib arch over every neck**, great teeth and a bile spring, a dark **far fish** over the side of
  its last room (no collision).
- **Starfall Trench (card 5A):** indigo floor, the darkest walls, a lit violet haze, pink-purple crystals well over the
  floor, white-gold stars, orange meteors. Props: crystal clusters, fallen meteors (dark crust, lit cracks), pale crystal
  steps, shard rows, scorched lumps, star dust. Set pieces: a **meteor gate** (two pale columns, a meteor falling between
  them, its trail streaming back), fallen stars in crystal craters, a crystal stair, a **comet** high over its last room.

Renders (Blender stand-ins for light and fog): `art/map/areas/second/renders/` (land02 the Beast, land03 Starfall,
border02 the join, whole from above).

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
- **A new area** is a region in `REGIONS` (colours, water, props, set pieces) and a land in the dive's list.

## Open
1. Not yet seen in Studio (Studio was closed on this PC). The light, fog and glow need a Studio look.
2. The dive's water zones (above).
3. Glitch Sea, Clockwork Deep and The Golden Core still to build.
4. **The main map's arches may have their pieces turned the wrong way.** `setpieces.arc` turns each block by −tang about z,
   which crossed the curve in the Beast's ribs (fixed there with +tang). Not checked in a render of the main map.
