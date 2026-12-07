---
name: game-code
description: "Ride a Fish's game code: RideService, FishService and the herd, JumpController and the hop, the aquarium, props, angry mode, archetypes, sizes and variants, Config.luau (every number) and the movement sandbox. Load it before reading, changing, reviewing or testing anything in src/, or tuning a number."
---

# The game code (what is built and where)

Moved here word for word from CLAUDE.md on 2026-11-22 (the token-saving setup, docs/AI setup.md), so only chats
doing this kind of work carry it. Keep it up to date HERE from now on, the way CLAUDE.md was kept.

- **The game code (2026-11-10):** riding is `RideService` (server: states Dock, Free, Riding, Jumping, Drowning; Oxygen)
  with `RideController` (the fish turns to where the camera looks; the camera), fish are `FishService` (a herd swimming
  straight down the lane; since 2026-11-13 down its own smooth line through the open water, `src/server/Lib/Stream.luau`,
  built once from the map at server start: [the herd](docs/design/herd.md); check a new map with
  `python tools/studio/herd_stream_test.py <studio_id> Edit`; since 2026-11-16 a wild fish swims at a share of its
  land's pace in one of three layers, the sea flows out of sight and fish are made only out of sight:
  [the herd, rethought](docs/design/herd-revamp.md); measure a ride with `tools/studio/ride_log.luau`), and going fish to fish is `JumpController`: Ride a Dino's jump, read from the
  user's recordings ([reference](docs/reference/ride-a-dino.md)). What is built, measured and still open:
  [riding feel](docs/design/riding-feel.md). Every number is in `src/shared/Config.luau`, read live. Every fish has its own
  speed and passive archetypes, set by hand in one table (`Config.FishStats`; `Config.speedOf` = that number x the variant's, Gold 1.1, Rainbow 1.2;
  no rarity or land formula; since 2026-11-13 every fish also rolls one of six sizes and four colours, 24 of each, with the
  reference's odds, and each kind has its own size multiplier, `Config.BaseScale`: [sizes](docs/design/sizes.md); size does not change speed; a catch is carried home, put in the player's own tank on the dock and earns coins
  (`AquariumService`, `Config.Aquarium`, [the aquarium](docs/design/aquarium.md); not saved yet); wild fish swim in character (plod, cruise, zoom, dart, and hunters that stoop from above:
  `Config.Pace`, `Config.FishPace`, [pace](docs/design/pace.md)); the `Archetype` attribute, "" or ids comma-separated; rules, numbers and all 82 rows in
  [archetypes](docs/design/archetypes.md); the passives are built: `RideService` decides, `ArchetypeController` and `Config.ArchetypeFeel` are the feedback, a fish's tag names them, sandbox key F rides a try-out fish; measured in [docs/playtests/2026-11-12-archetypes.md](docs/playtests/2026-11-12-archetypes.md), not played by hand; animation hooks at the end of the note) and now and then a
  variant (`Variant`; look in `Shared/Variants`); the camera stays under the surface once dived (`Camera.Submerge`). In Studio the game
  starts as the **movement sandbox** ([docs/sandbox.md](docs/sandbox.md): no fail, R reset, V side view, N a panel of every
  number): the user tunes there and pastes "Copy changes" for Claude to write into Config. Angry mode (Hugo, 2026-11-12): with the meter in its red part (`Oxygen.AngryAt`) the
  ridden fish pulses red (`AngryController`) and slows in its body type's own way (`Shared/AngryStyles`, `Config.Angry`;
  the server sets the fish's `Angry` and `AngryStyle`); its motion is a stand-in sine until the partner's animations. Props (Hugo, 2026-11-13; `Config.Props`, `PropService`, `PropController`): only a Tank, a Breaker or a giant (model box of `Props.GiantVolume` cubic studs or more; `Config.breaks`, 16 of 82, listed in archetypes.md) breaks a prop; every other fish and every rider in the hop goes straight through: a prop in their way looks solid until their fish touches it (one short camera shake, `Props.Shake`, then see-through to `Props.FadeTo` while inside), a prop passed close by (`Props.SideNear`) or between the camera and the player is see-through while it is, and a broken prop's loose boxes are see-through near the player (`Props.DebrisNear`), all on that player's screen only; the server keeps only which boxes are out (tag `PropOut`) and puts the prop back when no player has been near for a while, each machine throws and fades its own copies of the boxes; test driver `tools/studio/props_b1`. Since 2026-12-07 (NULLROOM w4) the breakable folders are one list, `Shared/PropFolders`: both dives' `Lane/Props`, and both dives' set pieces `Lane/Set` while `Props.SetBreaks` is 1 (every brick of a set piece counts, glow too: `server/Lib/PropBricks`; the rebuild restores each brick's own CanCollide); any new ray that should go through props skips `PropFolders.list()`, never `Lane.Props` alone; check `tools/props/set_break_test.luau`. The hop (Hugo, 2026-11-13; `Config.hopFrom`, `hopKept`, `hopSpeed`, `hopSink`, `reachOf`): it leaves at 0.85 of the fish's speed plus a kick (`Jump.Launch`, `HopBoost`), the speed is one curve easing to a stop (`SpeedHalf`, `SpeedTail`, `StopTime`) and the
  fall comes in along it (`FallSpeed`, `SinkCurve`); the hook's reach is by speed (`Jump.GrabNear` to `GrabRange`), counted the same by the server; the wait between fish is
  `Jump.Cooldown` 0.08 s from the touch ([docs/playtests/2026-11-13-hop-air-reach.md](docs/playtests/2026-11-13-hop-air-reach.md), not played by hand). What each push changed is in
  [Handoff](docs/Handoff.md); who has which files, [Sessions](docs/Sessions.md).
- **The dive leap (the user, 2026-11-23; `Config.Dive.Leap`, 1 in the file on the user's word the same day):** running off
  the strip's lip at the open water becomes a leap with its own camera move and a splash, client only
  (`Controllers/DiveController`, `Lib/Splash`, the pose in `AnimController`); the server's rule for being in the water
  is unchanged and the existing hop takes over with the leap's heading (`State.LeapHeading`, `LeapSplashed`). State,
  what is not known and the check (`tools/studio/dive_leap_check.py`): [the dive-in](docs/design/dive-in.md), "The leap".
- **The first minutes (2026-11-23; off: `Config.Lesson.On` 0):** `LessonService` (the player's `Lesson` step, the first-fish rule, the steps counted), `LessonController` with `UI/LessonPrompt` and `UI/LessonPointer`; hooks `RideService.FirstFish` and `OnTamed`, `Lock.Allow`, `HopButton.hold`, `DockNotes.words` and `lesson` (shown only after a respawn since 2026-11-25: `Lib/RespawnLine`, `Config.DockLine`), `FishService.put`. What is built and not checked: [first-minutes](docs/design/first-minutes.md), "Built"; check with `tools/studio/lesson_check.py` (`LessonTest` before Play). Lessons between dives (2026-11-30, NULLROOM lessons): the `LessonTip` attribute (Tank, Sell, Aura, Seahorse, Pen, Sub; one at a time, only while it can be done at the real price), `UI/LessonTip` (words and SKIP, Action "LessonSkip"), `AquariumService.Sold` hook, saved as the lesson part's `Tips`; check `tools/studio/lesson_tips_check.py`; first-minutes.md, "Lessons between dives".
- **Fails, the leap on a fish, riding out of the tank (2026-11-23), all OFF until played:** the eaten and drown fixes
  (`Config.Fail.MouthFromModel`, `Arrive`, `Smooth`, `EatSmall` with `EatMin`, `MouthAt`; `Config.Death.UnderWater`;
  `FailController`, `DeathController`, `Lib/Underwater`; [riding feel](docs/design/riding-feel.md), last section; check
  `tools/studio/fail_eat_check.py`, which refuses under 40 fps); the leap on a land fish (`Config.Dive.LeapMounted`,
  `DiveController`; [the dive-in](docs/design/dive-in.md)); riding a tank fish out through the gate (`Config.TankRide.Out`,
  `TankRideService.out`, `RideService.rideOut`; [equip](docs/design/equip.md)). A dial goes to 1 in the file only after its
  check has run at a real frame rate. **Bought Oxygen off the dock is banked** (`RideService.grantOxygen`, `Banked`) and
  joins the max at the dock: never raise the max mid-dive, the red line and the drain are shares of it.
- **The hub's new pieces (2026-11-24; NULLROOM h1 to h4):** the stalls open on their floor rings, the sub stand too
  (`StallController`: Sell, Auras, Sub, and Index, the lighthouse, where the map has that station; offline check `tools/index/ring_test.luau`; no ProximityPrompt; `SubPanel.toggle` is the Studio checks' door); a small
  copy of the equipped sub turns over the sub stand, on the player's own machine (`SubStandController`); **the Index**
  is `IndexService` (the server sees a catch in `RideService.carried` and `AquariumService.tankOf` every
  `Config.Index.Watch`; claims on the dock only, paid once; attributes `IndexFound`, `IndexClaims`; remote `Net.Index`)
  with `UI/IndexPanel` (the door; `IndexWindow` the window since 2026-11-25, `IndexOld` behind `Config.Index.Look` 0, `IndexBook`
  the sums, `LandBanners` the pictures; `python tools/index/look_picture.py` checks and draws it) and the Index button in `UI/HubButtons`; every `Config.Index` number is a DRAFT; **the
  keepers** behind the stands are data in `Shared/Keepers` built and moved by `KeeperController` on each player's own
  machine (plain parts in `workspace.Keepers`, no collision, no query). Design: [UI](docs/design/ui.md) (top
  section), [hub models](docs/design/hub-models.md) ("The keepers behind the stands"),
  [submarine](docs/design/submarine.md). One Studio check for all of it:
  `python tools/studio/h4_hub_check.py` (install, play, `run`, `stills`; its head says how). Offline:
  `tools/index/*.luau`, `tools/subs/stand_sub_check.luau`, `tools/keepers/check.py` (lune and python).
- **The air hop (2026-11-25; NULLROOM h1; `Config.Sub.AirHop` 1, 0 = the hop under water exactly as at tag
  `backup-underwater-hop-2026-11-25`; checked offline and in Studio, `tools/studio/air_hop_check.py`):** riding the ride fish with a sub and a land
  picked, the rider jumps off the leaping fish onto the seat of a sub that flies in. Everything is a pure sum of the trip:
  `Shared/SubAir` (plan, sub, hop, camera), `SubTrip` (the trip's `Air`, the fish's swim up, `joining`), `SubService`
  (`leaps`: the client's one message, Action `"SubLeap"`, checked), `Lib/AirHop` + `SubController` (screen), hooks in
  `DiveController` (`Began`, `Quiet`, `letGo`). Every number `Config.Sub.Air…`. Phases and seconds, limits, the check:
  [submarine](docs/design/submarine.md), "The air hop". After any change to it run `tools/subs/escort_check.luau` with
  the leaps and boxes (tools/subs/air_check.luau), and once with `AirHop` 0 against the tag.
  Made shorter, the camera steadier (one anchor, `SubAir.track`) and the trail weaker the same day (f1); the old numbers are in the note.
  The client's own camera is `SubAir.view`, which the check runs too: never write its sums a second time.
- **Offline rewards (2026-11-25; NULLROOM o1; offline only, not seen in Studio):** `OfflineService` (save part "Offline" in
  `Lib/SaveParts`; `Config.offlinePay`; remote "Offline"; attributes `OfflineOwed`, `OfflineSecs`), `OfflineController`,
  `UI/OfflinePanel`; dead while saving is off; Studio's `OfflineAway` fakes an absence; every `Config.Offline` number is a DRAFT.
  Owed and the coins must stay in one snapshot: never yield between them. [offline rewards](../../../docs/design/offline-rewards.md);
  checks `tools/offline/*_test.luau` (the real ProfileStore on pretend servers).
- **Saddles (2026-11-25; NULLROOM s1, s2; not seen in Studio):** a claimed land in the Index gives its saddle (owned = claimed, no second
  list); `IndexService` ask "Saddle" sets the player's attribute `Saddle` (a land, 0 none); `Controllers/SaddleController` hangs it on
  whatever they ride, on each machine (parts in `workspace.Saddles`, never in the fish); `UI/SaddlePage` and `SaddlePicture` in
  `IndexWindow`; data `Shared/Saddles` (written by `tools/saddles/to_luau.py`); `Config.Saddles` (`On`, one design a land in `Land`: Hugo's ten picks). Claims and the worn land
  are saved in the Index. [saddles](docs/design/saddles.md). Checks: `tools/saddles/saddle_test.luau`, `saddle_parity.luau`, `tools/index/panel_test.luau`.
- **Auras (2026-11-24; NULLROOM a1; seen in Studio 2026-11-25):** `AuraService` (server: Action "AuraBuy", tier; the next one
  only, on the dock near the stall, `Config.Aura.Prices`; attribute `Aura`; Ride "AuraBought"/"AuraDenied"; multiplies
  `TrainService.gain` only), `Config.Aura.Look`: 2 (2026-11-25, not seen
  in Studio yet) is the 3D look, `Shared/AuraVolume` (plain sums) and `Lib/AuraAround`, worn by `AuraController`: gone moving on foot, always there
  riding (a new kind of seat needs a row in its `WELDS`); 1 the flame (`Shared/AuraFlame`, `Lib/AuraBeams`); 0 draft 2; cards in `UI/AuraShop` (never a stand-in behind an
  icon). Hugo chose A (`Config.Aura.Small` 1). The six flame pictures have IDs in `Auras.Pictures`. The twelve
  3D sheets in `art/ui/aura_volume` have empty entries in `Auras.Sheets`. Live games use engine pictures, plain
  ribbon beams or omit layers until those IDs are set. See [auras](../../../docs/design/auras.md).
  Offline checks are `tools/auras/aura_test.luau` and `volume_test.luau`. Studio check is `tools/studio/aura_check.py`.
  **Tiers 13 Hadal and 14 Maelstrom (2026-12-06; NULLROOM a1; OFF):** `Config.Aura.More` 0/1 (read once at start: 1
  appends `Auras.More` to `Auras.Tiers` and `Config.Aura.MorePrices` to `Prices`; `Auras.All` always has all 14), and
  `Config.Aura.Look13` / `Look14` 1 or 2 (`AuraVolume.more`: tier 12's shape and size, 1 two-tone with `Auras.More`'s
  `Accent`, 2 a pattern; read when an aura is put on). Run both aura tests with More 0 and 1. Stills:
  `tools/studio/aura_more_shots.py`.
- **Fusing (2026-11-25; NULLROOM u1; not seen in Studio):** three of a kind become one a size bigger. Rules `Shared/Fuse` (plain sums);
  `FuseService` (Action "Fuse", three picks "T"key or "H"key; on the dock near `Dock.Stations.Fuse.Ring`; Ride "Fused"/"FuseDenied");
  the step is `AquariumService.fuse` (checks all, then `RideService.fuseCarried`, then the tank; **never put a wait in it**);
  `UI/FusePanel`; `Config.Fuse` (`On`, `Price`, `SameSize`, `Earning`). A ring the player is put down on opens nothing
  (`StallController`, every stall). Design: [fusing](docs/design/fusing.md). Checks: `tools/fuse/fuse_test.luau`, `panel_test.luau`, `picture.py`.
- **The leaderboards (2026-11-25; NULLROOM l1; not run in Studio):** `LeaderboardService` (who is on them: every player's
  where the number is saved and the store answers, else this server's, and it says which; `SaveService.keeps`; remote
  `Boards`, attributes `Board` + Id), `Lib/BoardSums` (order, ties, how a number past 2^53 is kept), `Shared/Boards` (the frame
  and the flat icons, as data), `BoardController` (builds them in `workspace.Boards`
  on each player's own machine), `UI/BoardPanel` (the list). A station that is replaced (`Boards.Replaces`) leaves the running game only.
  Design: [leaderboards](../../../docs/design/leaderboards.md). Checks: `tools/boards/*.luau` (lune on a built place).
- **Robux upgrades (2026-11-29; NULLROOM paid-upgrade; checked offline, not played):** the purple block on the seahorse
  and tank signs (`UI/UpgradeSign` `pressRobux`) asks Purchase "PromptUpgrade", kind; `PurchaseService` picks
  `Products.Upgrades` for the server's level, saves a hold (`PackService.reserve`, "Upgrade" .. kind,
  `Config.PaidUpgrade.Hold`) and prompts; while held, the cash upgrade is refused "Buying" (`PackService.upgradeHeld` in
  `TrainService` and `AquariumService`). A receipt is one level up from where the player is (`TrainService.paidUp`,
  `AquariumService.paidStage`: the cash path's own level-up), at the top the level's cash price as coins. Prices are
  `Config.Train.Robux` / `PlotUpgrades.Robux`, copied into the offers (`tools/robux/test_setup.py` checks). Catalog:
  `tools/robux/setup.py --only upgrades`. Check: `tools/robux/upgrade_test.luau`; [money](../../../docs/design/money.md).
- **The pack lineup (2026-11-29; NULLROOM integrate-pa; checked offline, not played):** `Products.Sections` "Packs":
  Great White (`Starter`, live) 49, `Xiphactinus` 79, `Kraken` 149, `Devourer` 199, each `Once` with its own `Pack` .. Key,
  through the same `PurchaseService` receipt (`givePack`: every fish of `Pack.Fish` into the tank in one step). A pack whose
  Id is 0 is not drawn (`ShopScreen`, Studio's `ShopPreview` excepted); bonus fish are chips on the big card. Catalog:
  `tools/robux/setup.py --only packs`. Check: `tools/robux/pack_lineup_test.luau`;
  [starter packs](../../../docs/design/starter-packs.md).
- **Lands 11-15's economy (2026-12-07; NULLROOM w5; off with `SecondDive.On`):** a kind's need is x `Config.LandFactor`
  and its earnings (`incomeOf`, so sale and Index coins too) x `Config.LandIncome`, both by its Home; 1 for lands 1-10.
  Numbers, hours and the Index caveat: [progression-2](docs/design/progression-2.md), "Lands 11-15, retuned"; re-run with
  `python tools/balance/pacing_sim.py --lands live`.
- **Big fish see-through (2026-12-07; NULLROOM w3; OFF, `Config.BigFade.On` 0; checked offline, not seen in Studio):**
  riding or in the hop, a part of a fish `MinLength` studs or longer that is in the way of the view fades on this machine
  only (`Controllers/BigFadeController`, sums `Lib/BigFade`). A part counts as in the way when the camera is in or near its
  box, or its box crosses the line from the camera to the head. Fish parts are CanQuery false, so it uses box sums, not
  rays. A part's `_Glow` and `_Clear` pieces go with it. It never takes over a part someone else has faded, and it lets go
  on a death. The Ruinback's city is in its Body, so the whole torso fades. Check: `tools/bigfade/sums_test.luau`
  (lune, the real export boxes from `boxes.py`); the Studio check is in Handoff, 2026-12-07.
