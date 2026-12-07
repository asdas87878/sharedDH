# The second dive in the game (lands 11-15)

Up: [the portal areas](portal-areas.md) (the map), [portal](portal.md) (Portal B). NULLROOM task m1, 2026-12-06.
Hugo, 2026-12-06: the partner's map and order as is: no merge with our planned lands 11-15.

**Switch:** `Config.SecondDive.On`, **0 on main**. Off, nothing is read, built or published, and the game is the one dive
it was (the Zones attribute is byte for byte the same: a zone's `Dive` is only written when it isn't 1).

## What it is in the game
- **Lands 11-15**, after the main ten: 11 Inside the Beast (the map's Beast's Mouth marker is its start,
  `SecondDive.Merge`), 12 Starfall Trench, 13 Glitch Sea, 14 Clockwork Deep, 15 The Golden Core. One long dive, no
  portals between them.
- **Which dive a place is in:** `Shared/Dives`: x under `SecondDive.SplitX` (-6,000) is the second dive.
- **Depth:** studs below the surface + `SecondDive.MetresAdd` (2,654): 2,700 m at the Beast's Mouth floor, going on from
  the Underworld's portal depth.
- **Server (FishService):** with On 1 and `Workspace.PortalAreas.SecondDive.Dive` there, it builds the dive's own lane
  (LaneSurvey of its Path) and herd stream, kept at s past `SecondDive.Offset` (1,000,000), so every s-based rule picks
  the right one (`St` in FishService). Its lands follow the main ten in the zone list; `FishService.zones()` stays the
  main ten (subs, lessons, admin), `allZones()` has all. Its slices are stocked only while a player is near (the
  endless laps' way): nobody there, no fish there.
- **Fish:** a land with no kinds of its own (Config.Fish Home = that land, Reach ≥ 0) swims stand-ins: copies of the
  Underworld's kinds with Home that land (the same Id, so model, save and Index are the kind's). Aki's (m2) kinds take
  a land over as soon as it has some.
- **Progression (draft, b1's numbers in his order):** `Config.LandFactor` {11: 2, 12: 4, 13: 8, 14: 16, 15: 32}
  multiplies a kind's need (`Config.requiredOf`, by the kind's own Home, so stand-ins don't get it); income, sale and
  Index follow the need. The "Long" option is ×3 a land (3, 9, 27, 81, 243). `Config.ZoneMix` rows 11-15 (Rare 4,
  Epic 14, Legendary 72, Mythic 10), `Config.LandPace` 116. The Index lists 11-15 only while On (`Config.indexLands`).
  Not built: subs to lands 11-15, more seahorse levels or auras for the long option.
- **Client:** Course keeps a second lane from the server's `LanePath2` and picks by `Dives.of`; the HUD, land banner and
  strip read lands 11-15 (names, colours in `Kit.Lands`/`LandShort`/`LandGlows`, "LAND n OF 15").
- **Water:** `SECOND=1 python tools/map/water_luau.py` bakes the dive's water into the water script (each area's haze,
  its glow as the specks); without SECOND the bake is byte for byte the main one. With SECOND both dives' endless
  laps are in its line too (w1), so a lap gets its own land's water, never the other dive's.
- **Portal:** with On 1, `Config.Portal.To` is `SecondDive.Landing`, (-12000, -24, 50) facing +z: the ridden fish's
  root in the water just past the room's strip (the room's PortalLanding marker is on its dry floor, a spot on foot).
  When the pull begins the client asks "PortalStream" and `Services/PortalService` streams that place to the player
  and stocks the herd there for 12 s (`FishService.stockFor`: live as if the player were there, not where they see
  from, so fish are made there unseen before the cut; Pip found the landing empty in 1 ride of 4 without it).

## Open
1. The land strip shows the main ten tiles; in the second dive its marker stays at the end of tile 10 (no crash). It
   needs the dive's own five tiles and pictures.
2. No server wall at the portal's face, and no check that a player at x -12,000 came through the portal (best depth
   +2,654 m from a client teleport).
3. The second dive's props are not breakable (PropService reads ClaudeBlockout only); Course skips them as it does the main map's.
4. Studio (2026-12-06, cloud place, Hugo's PC at 60 fps): `second_dive_check.py tour 12` rode each of lands 11-15 for
   12 s from a sandbox seat at its start (no join between lands ridden, the end not reached), Riding
   all through, HUD land and metres right (2,670 to 4,150 m), 2 to 7 wild fish within 300 studs, worst frame 44.5 ms
   in the Golden Core; `portal_check.py run 1600` cut into the second dive with the same fish, 4 fish near 3 s after.
   Not measured on a phone.
5. Ridden in one go (2026-12-06, `second_dive_check.py through 150`, a quiet Studio, endless air, HellfinShark):
   11 to 15 with no fail, each join crossed Riding (15 s, 14 s, 13 s, 14 s a land; 2,670 m to 4,152 m), worst frame
   26 ms, none over 33 ms, no errors. At the dive's end (s 15,034 of 15,092) the fish stopped and held there,
   still Riding, 7 or 8 wild fish near. Since w1 (2026-12-07) the Golden Core goes on endlessly instead
   ([portal areas](portal-areas.md), "The endless Golden Core"), and the five areas are longer and wider: this ride
   was on the old map.
   Not looked at: the banner and the water blend at a join (numbers only).
6. With the portal on, a client can ask "PortalStream" every `Config.Portal.Again` and keep the second dive stocked
   without going: `PortalService` should check the player is near Portal B first.
7. The Index window with 15 lands has not been looked at.
