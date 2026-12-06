# Portal areas: where they sit and how they are built

Up: [the map method](map-method.md), [props and landmarks](props-and-landmarks.md).

The user (via the main chat, 2026-12-06): "we need to make new areas. they are going to be in a seperate area, you will go
through a portal (hugo is building portal, dw bout that yet)... lets start with beast, then starfall, then glitch, then
clockwork, then golden core."

## Where and how big
- **Away from the main dive.** The main map with its cliffs spans x −1,000 to 7,000, z −2,000 to 26,000. The areas start
  at **x −12,000** (Inside the Beast at (−12000, 0, 0)), 5,000 studs clear of the main cliffs, so neither shows in the
  other's fog. About 13,000 studs of +z are free there.
- **Each area is a short dive of its own**: a small arrival room (240 wide, 200 deep: the portal lands you here), then a
  lane by the main dive's rules (narrow, wide, narrow; sides waving against each other; flags at each neck; walls, hills
  and rims; a barrier behind every edge), ending in a closed end wall.
- **Inside the Beast:** two lands, Beast's Mouth (0 to 500) and Inside the Beast (500 to 3,100). The lane is 96 wide at the
  room and grows to about 600; the floor drops 272 studs over the run. 8,726 boxes, 44 big props, 7 necks.

## What is in the Beast
- Colours: pink flesh floor, deep red walls, bone teeth, yellow glow (bile) used sparingly.
- Props (loose boxes, break groups as on the main map): tooth spikes, flesh mounds, glowing gut polyps, rows of teeth, tall
  fangs, bile pools, flesh bits.
- Set pieces: a **rib arch** over every neck, a **great tooth** and a **bile spring** as the heroes, and a dark **far fish**
  silhouette near the end wall (no collision).

## For other chats
- **Studio:** `tools/studio/areas/beast/*.luau`, run in order with `run_luau.js`, builds
  `Workspace.PortalAreas.InsideTheBeast` and touches nothing else (it never replaces `ClaudeBlockout`). The arrival room's
  folder is **Room**, not Dock, so the game's Dock lookups don't find it.
- **The portal (Hugo):** the marker **PortalLanding** (a 14 by 14 see-through, non-solid plate in the room) is where a
  player should land.
- **Game code:** the area's path for the herd is `art/map/areas/beast/path.json`, in the main map's format. Nothing in
  `src/` reads `PortalAreas` yet: the herd, riding, oxygen and the water need to learn about it.
- **Water:** `water_look.luau` picks a land by the main lane's line, so in the area it shows the main map's colours. The
  area needs its own zone in `water_zones.py` before a Play check.
- **Rebuild:** `AREA=beast python tools/map/greybox.py`, then `AREA=beast python tools/map/greybox_luau.py`. Without AREA
  both build the main map exactly as before (checked byte for byte).
- **A new area** is one more entry in `AREAS` in `tools/map/areas.py`: its lands, colours, props and set pieces.

## Open
1. **One second dive or five areas?** Five separate areas, each with its own portal room (built this way), or one long second
   dive with the five lands in a row (Beast, Starfall, Glitch, Clockwork, Golden Core). Either fits at x −12,000.
2. Not yet seen in Studio (Studio was closed). Shape and palette checked in a render only (`art/map/areas/beast/renders/`): the fog was moved well under the floor (deep red, as on the card) and the rib arches made solid. The light, fog and glow need a Studio look, and the area has no water zone yet.
3. Starfall, Glitch, Clockwork and Golden Core still to build.
