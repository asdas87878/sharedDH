# The new fish: their struggle and their fail (2026-12-06, NULLROOM f2)

Hugo (2026-12-06, through the Boss): each of the partner's 36 new fish ([new-fish-log](new-fish-log.md)) gets
**one of today's struggles and one of today's fail animations**, whichever fits it best, assigned **the way today's
fish get theirs**. There are no new motions. The four restyles keep their base fish's. The rider's own death stays
as it is (the trial looks in [death-looks](death-looks.md) stay off). **Prototype: Heartbeat Ray**, shown to Hugo
before the other 35.

## How a fish gets them (today's way, nothing new)
- **Its struggle in the red zone:** its place in a body-style list in `Shared/RideStyles` (`MEMBERS`). The style's
  angry row in `Shared/AngryStyles` is its struggle. Any fish 68 studs or longer in the game (`Angry.GiantLength`)
  struggles as a giant, "Fade" (slow and heavy), whatever its style. It is the same for today's big fish.
- **Its fail at 0 Oxygen:** a `Config.Fail.ByCreature` row naming one of the nine outcomes. A Common or Uncommon fish
  only ever throws you off (`Fail.LowTiers`). An eater (Chomp or Gulp) also wants a `Fail.MouthAt` row once its model
  is in.
- **The red zone itself** (going red, the pulse, red fish in a row) needs only its `OxygenBase` row.
  `lune run tools/redzone/check.luau <place>` fails any of the 36 that lacks a row, a style or an outcome.

## The 36
Struggle: Zigzag (Darter), Drag (Cruiser), Coil (Snake), Buck (Galloper), Flutter (Glider), Balk (Paddler), Pulse
(Jetter), Wobble (Bobber), Dig (Crawler). Fail: Throw (thrown off), Chomp (eaten), Gulp (swallowed), Wrap (dragged
down), Roll (rolled off), Flip (flipped off), Shell (shaken off), Coil (flung off), Pin (pinned). The "like" column is
today's fish it copies.

| Fish | Area | Style -> struggle | Fail | Like | Why |
|---|---|---|---|---|---|
| **HeartbeatRay** (prototype) | Inside the Beast | Glider -> Flutter | Flip | MantaRay | a ray: wing shiver, flips you off |
| GutLamprey | Inside the Beast | Snake -> Coil | Chomp | MorayEel | an eel body, latches on with its sucker |
| Hallucigenia | Inside the Beast | Crawler -> Dig | Pin | SeaScorpion | legs and spines, a crawler |
| GulletChimaera | Inside the Beast | Cruiser -> Drag | Chomp | GoblinShark | a ghost shark |
| GreatSwallower | Inside the Beast | Bobber -> Wobble | Gulp | Anglerfish | a swollen stomach, swallows whole |
| StarMinnow | Starfall Trench | Darter -> Zigzag | Throw | Garibaldi | a small minnow |
| MeteorCrab | Starfall Trench | Crawler -> Dig | Pin | GiantIsopod | a crab |
| NebulaOrthocone | Starfall Trench | Jetter -> Pulse | Wrap | GiantSquid | a squid in a shell, arms |
| CometOarfish | Starfall Trench | Snake -> Coil | Coil | PearlSerpent | a ribbon fish |
| EclipseManta | Starfall Trench | Glider -> Flutter | Flip | MantaRay | a manta |
| ConstellationPlesiosaur | Starfall Trench | Paddler -> Balk | Roll | Elasmosaurus | long neck, four paddles |
| PixelFish | Glitch Sea | Darter -> Zigzag | Throw | YellowTang | a small fish |
| BufferingRay | Glitch Sea | Glider -> Flutter | Flip | ElectricRay | a ray |
| MissingWhale | Glitch Sea | Galloper -> Buck | Roll | BlueWhale | a whale |
| LoadingEel | Glitch Sea | Snake -> Coil | Coil | WraithEel | an eel |
| ErrorAngler | Glitch Sea | Bobber -> Wobble | Gulp | SkullAngler | an angler with a lure |
| WindupMinnow | Clockwork Deep | Bobber -> Wobble | Throw | Pufferfish | a wind-up toy, wobbles |
| BrassHorseshoeCrab | Clockwork Deep | Crawler -> Dig | Shell | Archelon (fail) | a crawler under a shell |
| ShearjawEdestus | Clockwork Deep | Cruiser -> Drag | Chomp | Helicoprion | a shark with a shear jaw |
| FurnaceLeedsichthys | Clockwork Deep | Cruiser -> Drag | Roll | WhaleShark | a huge filter feeder |
| MainspringNautilus | Clockwork Deep | Jetter -> Pulse | Wrap | Octopus | a nautilus with arms |
| GoldFlakeFish | The Golden Core | Darter -> Zigzag | Throw | Clownfish | a small fish |
| IngotCowfish | The Golden Core | Bobber -> Wobble | Shell | Pufferfish, Ringbearer | a boxy, armoured body |
| SolarThresher | The Golden Core | Cruiser -> Drag | Chomp | Otodus | a shark |
| SunMola | The Golden Core | Bobber -> Wobble | Roll | AbyssalWatcher | a round giant that rolls |
| MoltenDunkleosteus | The Golden Core | Cruiser -> Drag | Chomp | Dunkleosteus | its base fish |
| Maelstrom | (the user's idea) | Snake -> Coil | Coil | StormSerpent | a serpent |
| RuneWhale | (the user's idea) | Galloper -> Buck | Roll | VoidWhale | a whale |
| Tidemare | (the user's idea) | Galloper -> Buck | Throw | SeaLion | a sea horse of myth that rears |
| Ruinback | (the user's idea) | Galloper -> Buck | Roll | GalleonWhale | a whale's body carrying a city |
| Veilwyrm | (the user's idea) | Snake -> Coil | Coil | LanternLeviathan | a wyrm |
| Deepwhale | (the user's idea) | Galloper -> Buck | Roll | PhantomWhale | a whale |
| WireShark (restyle) | (later zones) | Cruiser -> Drag | Chomp | **HellfinShark** | keeps its base fish's |
| WireSerpent (restyle) | (later zones) | Snake -> Coil | Coil | **EmberSerpent** | keeps its base fish's |
| GlitchMegalodon (restyle) | (later zones) | Cruiser -> Drag | Chomp | **Megalodon** | keeps its base fish's |
| GlitchMosasaur (restyle) | (later zones) | Cruiser -> Drag | Chomp | **Mosasaurus** | keeps its base fish's |

Most of these fish are big. Any that ends up 68 studs or longer in the game struggles as a giant ("Fade") whatever its
style, as today's Megalodon and whales do. Its fail stays the one in the table.

## Built
- **Heartbeat Ray** (`9d3139d5`): in the `Glider` list with today's rays, and `Fail.ByCreature HeartbeatRay = "Flip"`.
  `tools/redzone/check.luau` passes for it. In the game it is **73.5 studs long** (56.5 wide), so by today's rule it
  struggles as a giant, **"Fade"** (slows hard and stays slow, red pulse), not the rays' Flutter. The MantaRay (45.6
  long) flutters. If Hugo wants the flutter on it, that is a different rule (a giant exception, or a smaller ray), not a
  row. Its fail is Flip, as planned.
- **Filmed in Studio** (2026-12-06, the place on main):
  - `~/Pictures/Ride a Fish/death-anims/heartbeat-ray-struggle.gif`: two calm frames, then the red zone (its red
    pulse; the Fade's slowdown doesn't show in stills). The struggle was forced with `Config.Angry.Test` and endless
    air, so the HUD's Oxygen is a test number. The command is `python tools/studio/struggle_shots.py HeartbeatRay 12`.
  - `~/Pictures/Ride a Fish/death-anims/heartbeat-ray-flip.gif`: its fail at 0. Live, the game picked Flip
    (`failOf`). The frames are a replay held frame by frame (`tools/studio/fail_capture.py HeartbeatRay`), so the
    HUD shows 100.
  - No client errors during the ride. The DeathLooks controller (all off) loads clean.
  - On a red fish the red pulse barely shows: Heartbeat Ray is red already, so only its dark edges turn red
    (`heartbeat-ray-struggle-calm-vs-angry.png`: calm on the left, angry on the right).
- **All 36 have their rows (2026-12-07, NULLROOM t2, Rei; Hugo OKed the table through the Boss):** each is in its
  style's `MEMBERS` list in `Shared/RideStyles` and has its `Config.Fail.ByCreature` row, exactly as the table above.
  - **The Maelstrom now Coils** (flung off, a held move, 1.9 s), not the plain throw f3 saw. Its uncoil while swimming
    (`Config.Uncoil`) is a separate stub, untouched.
  - **Five throw on purpose:** StarMinnow, PixelFish, WindupMinnow, GoldFlakeFish, Tidemare have `"Throw"` rows, the
    plain throw (no held move). Without the row the giants among them would Roll.
  - **The four restyles** get exactly what their base fish gets today (Chomp, Coil, Chomp, Chomp; Cruiser, Snake,
    Cruiser, Cruiser): the check compares them to the base fish, not only to the table.
  - **Checks:** `lune run tools/redzone/check.luau <place>` 642 of 642; `tools/redzone/new_fish_rows.luau <place>`
    (new: each fish's style and fail against this table, the restyles against their base, the Maelstrom's fail held)
    154 of 154. Struggles in the game: 27 Fade (giants, as below), the other 9 their style's (Maelstrom Coil, Tidemare
    and RuneWhale Buck, MeteorCrab Dig, MainspringNautilus Pulse, StarMinnow Zigzag, WireShark Drag, WindupMinnow
    Wobble, BufferingRay Flutter).
  - **Not added:** `Fail.MouthAt` rows for the new eaters (only read with `Fail.MouthFromModel` 1, which is 0).
- **Before t2:** the other 35 were in the game (task m2: Ids, OxygenBase, FishStats). Their red zone works:
  `tools/redzone/check.luau` on main (2026-12-06) passes every red-zone check for all 36, and fails only "is in a ride
  style by name" for the 35. Those 35 style lines and `Fail.ByCreature` rows (the table above) wait for Hugo's OK on
  the prototype. Until then each does what `AngryStyles.of` and `Config.failOf` give a fish with no rows (main,
  2026-12-06). The 26 giants other than Heartbeat Ray struggle Fade, and the other 9 Drag (Cruiser). For the fail,
  Predators Chomp (10), the other giants Roll (17), and the rest Throw (8).

## For Hugo: 27 of the 36 are giants in the game
By today's rule (`Config.Angry.GiantLength` 68 studs, set for lands 1-10) **27 of the 36 struggle as giants, "Fade"**,
whatever the table gives them. Only 9 would show their style's struggle. Lengths come from main's Config, 2026-12-06:
- **Their own style (9):** Maelstrom 46.6, Tidemare 49.2, MeteorCrab 51.6, RuneWhale 53.4, MainspringNautilus 59.2,
  StarMinnow 63.5, WireShark 63.9, WindupMinnow 64.0, BufferingRay 66.0.
- **Fade (27):** BrassHorseshoeCrab 69, Hallucigenia 69, SunMola 70.5, EclipseManta 72.5, GoldFlakeFish 73.5,
  HeartbeatRay 73.5, IngotCowfish 80.5, GlitchMegalodon 83.9, GlitchMosasaur 86, PixelFish 86, ErrorAngler 88.5,
  WireSerpent 89.1, ShearjawEdestus 90, GulletChimaera 91, GutLamprey 91.3, Ruinback 96.9, Veilwyrm 102.4,
  ConstellationPlesiosaur 104, LoadingEel 104.5, NebulaOrthocone 105.3, GreatSwallower 107, MoltenDunkleosteus 107,
  FurnaceLeedsichthys 108.8, SolarThresher 111, MissingWhale 111.3, Deepwhale 112.1, CometOarfish 113.2.

Small Rare fish (GoldFlakeFish, PixelFish, GutLamprey) count as giants too, because the second dive's fish are bigger
all round. The fail is never affected: each keeps the one in the table. The choices:
- **(a) Keep the rule.** 27 Fade, as today's whales and Megalodon do. Nothing to do.
- **(b) The style wins for the new fish.** The 36 skip the giant check, so each shows its table struggle. This is one
  check in `AngryStyles.of`.
- **(c) A higher giant line for lands 11-15** (for example 100 studs). The 11 over 100 (the whales, the oarfish, the
  big sharks ...) Fade, and the rest show their style. This is one number in Config.
