# Handoff

What each push changed, so whoever pulls next knows where things stand. Newest first. Every hand-made push gets an entry
here; the Obsidian Git plugin's own "vault sync" commits don't need one.

## 2026-12-08 · Game page thumbnails back to the old two; the Update 2 EVENT is ready but not created (Boss)

Hugo: "remove these thumbnails from the thumbnail section, I wanted an event tab". **Done:** previews PATCHed back to
`[assets/122839891011915, assets/122141971573604]` (read back the same). The whale `74190178711970` and dragon
`108035308974292` image assets stay uploaded (Approved) for the event. **The event is NOT created:** Open Cloud has
`POST apis.roblox.com/virtual-events/v3/universes/{id}/game-events` (EXPERIMENTAL), but it needs the scope
`universe.event:write`, and the key in `~/Projects/roll-and-surf/.env.local` answers "Scope not authorized". Ready:
`python3 tools/marketing/create_event.py` (Public, now + 14 days, title "The Second Dive opens", both B images, category
newLocation + newContent; `--dry` prints it, `--list` lists). It runs as soon as the key has `universe.event:read` +
`universe.event:write` for universe 10778557502 (or a new key in `ROBLOX_EVENTS_KEY`).

## 2026-12-07 · Game page: the Update 2 B-cinematic images are the first two thumbnails (NULLROOM g1, Nyx)

Hugo's word (12-07): "push update to roblox with the first 2 deep sea creatives you made (Option B on the sheet)". Done
at about 19:36 UTC, after v203 went live (above). **Uploaded as Image assets on Hugo's account:** `74190178711970` =
`~/Pictures/Ride a Fish/update-2/images/B-cinematic_thumbnail.png` (the Deepwhale, "THE SECOND DIVE, 5 NEW AREAS · 36 NEW
FISH") and `108035308974292` = `B-cinematic_event.png` (the glowing sea dragon, "BEYOND THE PORTAL"). These are the plain
files, not `*_cosmic`. Both are moderation **Approved**, and both render Completed on thumbnails.roblox.com.
**The page's media list is now:** whale, dragon, the old image `122839891011915`, the video `122141971573604`. Nothing was
deleted, and the icon, title and description were not touched. The public page shows the video first (Roblox puts it
there), then the whale and the dragon as the first two images.

**How (no Hugo hands needed):** Open Cloud Assets API, using the key `ROBLOX_OPEN_CLOUD_KEY` in
`~/Projects/roll-and-surf/.env.local` (asset read + write; Hugo's account 8607502680 owns the game). First Create Asset
(Image, OpenUse), then `PATCH apis.roblox.com/assets/v1/assets/94178868733665?updateMask=previews` with the **whole**
list. That call replaces the list, so it must always hold every item to keep, the video included. Read the list first with
`?readMask=previews` (guide: creator-docs `cloud/guides/experience-icons-and-thumbnails.md`). The older key in
`~/.config/ride-a-fish/roblox-key` now answers "Invalid API Key". **Not touched:** the Home-page thumbnails (thumbnail
personalization, a separate API that needs the `universe.thumbnail:*` scopes) and the video. **Rollback:** PATCH previews
back to `[assets/122839891011915, assets/122141971573604]`.

## 2026-12-07 · v203 published: Update 2, The Second Dive (NULLROOM u3, Zen; Hugo's OK on the publish task)

**Published 2026-12-07 19:12:15.515 UTC as place version 203** (Studio's log: "Publish succeeded for placeId
94178868733665", "Add publish notes to v203", publishType=1). File > Publish (not Publish As) from the cloud place open in
Studio, clicked through the File menu as for v114. **Source: main `aba2dda2`** (= `update2-release`, merged into main as
a fast-forward of u2's `f8d64762`). **Index version A** as u1 put it in (Hugo's 12-07 pick; `index-tune-b` not merged).
**Rollback: v114** (`1de7d84d`; data-safe, see the runbook below, step 12). Versions 115 to 202 are cloud saves.

**Offline, on `aba2dda2`** (lune 0.11 on a fresh `rojo build`): 27 suites pass (release_gate 45, portal pass_test 25,
prepublish_test 22, index 78, Index panel 191, ring 105, saddles 109, boards 92 and 98, fuse 174 and its panel,
offline and its panel, auras and volume, slots, ride slots, pack lineup, plot labels, second-dive fish 317, second loop,
redzone, test_rich_gate, portal gate_test, portal_sums_check, bigfade sums, stand_sub_check ALL OK, set_break). Only
`robux/pending_test` (2) and `upgrade_test` (3) fail, as on main and live. selene 0 errors (8 old warnings), stylua clean.

**In the place before the publish** (Edit, no Rojo session; the runbook's steps 1-8):
- The place was 5 scripts behind main (Config, AdminService, BestService, PortalService, IndexWindow: u2's hand push was
  from `69717ca0`). Pushed from a `git archive aba2dda2` with `push_scripts.py`, then `98_water.luau` (the combined bake,
  103,730 characters). `full_check.py place`: **184 of 184 scripts the same bytes as `aba2dda2`**, 119 of 119 creature
  data, 2 of 2 map scripts; only `ServerStorage.HandMapBackup` flagged (in v54, v94, v114).
- `prepublish.luau` CHECK, then `CHECK=false` (cleared `SecondDiveOn`, `PortalOn`, `TestRich` on Workspace), then
  CHECK: **`PREPUBLISH READY: 0 problem(s), 0 change(s)`**. PortalAreas.SecondDive one copy, 52,824 parts; Admin.On 0,
  no `Remotes.Admin`; no ZZ helpers; no `Stations/Index`; **StreamingEnabled false** (as v114).
- **Portal on the release code** (`portal_check.py run 1600`, one Play, after the clean-up): pull began 377 studs before
  the face at 196/s, cuts 1, nets 0, skips none, 0 errors, still Riding the same fish. **`BestMetres` 2,778 after the
  cut** (> 2,654 = `SecondDive.MetresAdd`): the second dive counts after a real ride through, with the spoof gate on.
- **Solo Play, release state:** the player starts with Oxygen 100 (`StartMax`) and 0 coins, no `Remotes.Admin` (no
  admin panel), no TestRich.
- `full_check.py all`: every step ok (boot, seahorse, sub trip, dive, fail), no errors or trainer warnings on the
  server or the client; exit 1 only for HandMapBackup. `hub_contract.luau`: **plots 8; ALL GOOD**.
- Evidence: `~/Pictures/Ride a Fish/update-2/publish-v203/` (Studio's publish log, the File menu before the click,
  full_check and portal logs).

**Live smoke: v203 seen live, with no input.** The only public servers at the publish (`006ca6f8`, `e2123ffe`) were
running before it, so they ran v114. A new server, `3e8788b0`, came up at 19:26:48 UTC (its RCC started 19:26:08 UTC, 14 min
after the publish, so it runs v203). Sober joined it by `gameInstanceId` at 19:26:59 UTC.
- The dock, the HUD, the stalls (Submarine, Auras, Sell), the three boards and the HUD's Shop and Index buttons came up.
  So did the offline-earnings window ("Your tank worked 18 min", $5.1T), which was left unclaimed.
- The client log has **no script errors** (0 `Script '` lines).
- **Not checked live:** the portal, the second dive, the 15 Index tabs and BigFade. Sober is a Wayland window and can't
  be driven without Hugo's real mouse. `game.PlaceVersion` can't be read from the client log, so v203 rests on the
  server starting after the publish. Old servers stay on v114 until they empty, unless "Migrate to Latest Update" is used.
- Evidence: `v203-live-join.png`, `v203-join-log.txt`, `v203-client-log.txt` in the same folder.

**The order in Studio, for the record:** sync, prepublish `CHECK=false` (19:06 UTC), the portal Play, `full_check.py
all`, `hub_contract`, then **prepublish CHECK again at 19:11 UTC: READY 0/0, and Workspace has no attributes**. The
publish followed at 19:12. `portal_check.py` reads `oxygen_before` 8.8e12 because its own helper calls
`RideService.setMax(player, 1e13)` to keep the ride going. That isn't TestRich, which was already cleared. The same
Play's start, read before the run, was Oxygen 100 and 0 coins. The helpers were removed before the publish.

**Studio now:** Edit on the cloud place, no Play, mouse Default, camera Fixed, helpers removed. Its File menu reads
"Publish latest version": a stray Alt+P publishes whatever is in the place. Not saved by hand (the publish is the
cloud version). Not checked by hand: two players, the phone, BigFade's look (runbook step 9).

## 2026-12-07 · Update 2 (The Second Dive, lands 11-15, Portal B): the release branch and the publish runbook (NULLROOM u1, Sora)

> **MERGE FIRST: u3 merges `update2-release` into `main` BEFORE the publish, so main = live.** Every step below runs from
> that checkout (main after the merge, the same tree as the branch). Never publish a place synced from a checkout
> where `Config.SecondDive.On` / `Config.Portal.On` are 0: that is main before the merge, and the second dive would ship dead.

Hugo, 2026-12-07: "push update" = publish Update 2; "remove playtest stuff before publishing -> admin panel and money +
oxygen". **Live now: v114 (`1de7d84d`). Rollback: v114.** Branch `update2-release`, pushed, not merged (u3 merges).

**What the branch changes on top of main `69717ca0`:**
- `Config.SecondDive.On` 1 and `Config.Portal.On` 1 **in the file**: a live server has the second dive and the portal with
  no Workspace attribute. The Studio switches (`SecondDiveOn`, `PortalOn`) change nothing with 1 in the file.
- Hugo's decisions of 2026-12-07 evening: **Index version A** (`FirstOxygen` 0.1, `SetOxygen` 2, `LandFactor` 2.7, 6.1,
  12.2, 30, 52, `LandIncome` 0.554, 0.375, 0.283, 0.169, 0.147: docs/design/index-rewards.md; sims: Underworld at 4h 08m,
  land 15 +10h 54m, as the note), **`BigFade.On` 1**, `Aura.More` 0, set pieces break (`Props.SetBreaks` 1).
- **The playtest things are off live:** `Admin.On` 0, `Admin.Users` empty; TestRich (1e13 Oxygen, 1e15 coins, every sub)
  opens only in Studio, with `TestRich` 1 and no `SaveReal`. No admin remote is made, no player is hooked; the only callers
  of the grants (`RideService.setMax`, `SubService.unlockAll`) are AdminService and the Studio-only TrailerService.
  Checked by `tools/studio/release_gate.luau` (offline, 45 of 45 on the branch; main fails its switches).
- **The portal can't be skipped by a client** (the Boss's spoofing item): `BestService` counts the second dive's depth
  (best depth, `BestMetres`, so the depth board) only after the server itself saw the player in the water within
  `Config.Portal.SeenNear` (1400) of Portal B's hole in lap 2 this session, or Studio's admin land button sent them
  (`BestService.pass`). Not saved: a rejoin rides through again. `PortalService` takes `PortalStream` only at the portal or
  from inside the second dive, once per 6 s. `Config.Portal.Site` is the client's `Build.centre` (the test checks they
  agree). `tools/portal/pass_test.luau`: a client teleport to x -12,000 moves nothing; with the gate taken out the same test
  fails (best 115 → 4,299).
- **The Index with 15 lands:** the land tabs keep their ten-land size (55 px and more on every phone in panel_test) and
  the row scrolls sideways; the shown land's tab is scrolled into view. Lands 11-15's pictures are their plain colours
  (no painted banner yet).
- The combined water in `tools/studio/greybox/98_water.luau` (`SECOND=1 python tools/map/water_luau.py`: both dives'
  water; main's is the main dive's only).
- `tools/studio/prepublish.luau` (new): the place's pre-publish clean-up, CHECK by default. Its offline test
  `prepublish_test.luau` stages the place as w6 left it.
- Tests moved to the decisions: `index_test` reads A from Config; `saddle_test` and `panel_test` count the ten lands that
  have a saddle.

**Supersedes the old pre-publish step** (f3, m3, t1, w6: "delete `PortalAreas`, run `98_water.luau`, clear the three
attributes"). **Do NOT delete `Workspace.PortalAreas` any more**: it IS Update 2's map. `prepublish.luau` calls a missing
or doubled map a PROBLEM.

**The runbook** (Studio, Edit, the cloud place 94178868733665, from the merged main checkout):
1. **Sync:** `rojo serve` from the checkout, connect, let it sync `src/`. Check `Config.SecondDive.On` and `Portal.On` read
   1 in the place's Config.
2. **The second dive's map:** if `Workspace.PortalAreas.SecondDive` is missing (or not exactly one copy), load
   `tools/studio/areas/second/00_start.luau` and then every `*_parts.luau` in order (w6: 52,824 parts, one copy).
3. **The water:** run the checkout's `tools/studio/greybox/98_water.luau` (the combined bake; its zones have `{ 999000,`).
4. **The clean-up:** run `tools/studio/prepublish.luau` (CHECK: it only says what it would do), read it, then again with
   `CHECK=false` (`node ~/Projects/studio-runner/studio-run.mjs tools/studio/prepublish.luau CHECK=false`), then CHECK
   once more. It keeps PortalAreas and the water, clears every attribute on Workspace, ReplicatedStorage, ServerStorage
   and ServerScriptService (`SecondDiveOn`, `PortalOn`, `TestRich`, `Sandbox`, `M3Cmd` ...), destroys `ZZ*` helpers, moves
   `Stations/Index` (x2: Hugo removed it) into `ServerStorage.HandMapBackup`, keeps HandMapBackup, and checks the admin
   panel can't open. While Rojo is connected it says NOT READY for `__Rojo_SessionLock`: expected.
5. **Disconnect Rojo**, then `prepublish.luau` CHECK: `PREPUBLISH READY: 0 problem(s), 0 change(s)`. Its info line
   must read **StreamingEnabled false**, as v114 (s1's streaming is not in the place; the portal's stream ask is a no-op
   then, as designed).
6. `python tools/studio/full_check.py place` from the checkout: every script the same bytes. Only
   `ServerStorage.HandMapBackup` may be flagged (it was in v54, v94, v114).
7. `python tools/studio/full_check.py all`: every step passes (the known pen mesh-path line excepted), no errors.
8. **The portal in the engine:** u2 (Haru) already ran it on main's code (next entry: pull, net and aloft each cut 1,
   0 errors). Once more on the release's code, because the spoof fix changed `BestService` and `PortalService`:
   `python tools/studio/portal_check.py install`, Play; `run 1600` (cuts 1), and after the cut the player's
   `BestMetres` must be above 2,654 (`SecondDive.MetresAdd`: the second dive counts); then `remove`.
9. **By hand:** two clients (Studio's Test > 2 players) and the phone emulator: ride through the portal, the Index's 15
   tabs scroll, a big fish fades (BigFade, not seen in Studio before: Hugo's call to ship it on).
10. Hugo saves, then **File > Publish** (not Publish As). Write the version number here.
11. **Live smoke:** join the new server, the 36 meshes load, the dock, HUD, stalls and boards come up, no script errors.
12. **Rollback: v114** is data-safe: its SaveParts sets unknown fish aside and keeps them, IndexService keeps unknown
    looks and lands, and a worn saddle past its lands becomes 0. Nobody loses a land 11-15 fish by a rollback.

**Known issues shipping:**
- **No saddles for lands 11-15** (Hugo: ship without). Claiming one of those lands pays its set, gives no saddle.
- **The HUD's land strip shows ten tiles**: in lands 11-15 the badge sits at the Underworld tile's far end and no tile
  is framed as the current one (style 1, `LandStrip` clamps to its ten). The land banner
  ("LAND 12 OF 15") and the depth gauge are right. Not fixed: a 15-tile strip changes its width, atlas and best line
  with no way to look at it (no Studio in this task).
- Lands 11-15 have no painted Index pictures: plain colour tiles.
- The escort clips through things now and then (cosmetic).
- `Aura.More` 0: tiers 13 and 14 not for sale.
- The portal (x1's pull and net) ran in Studio on main's code (u2); with the spoof fix only offline until step 8.
- Phones and two players not tried in the engine until step 9.
- `robux/pending_test` (2) and `robux/upgrade_test` (3) fail as on main and live (old, not Update 2's).

**Offline, on `e302e446`** (lune 0.11 on a `rojo build`, Hugo's PC; since then only `release_gate.luau`, run again 45 of 45, and main's `portal_check.py` text: `src/` is the same at the final `34c99199`+): every suite passes: Index 78/78, its panel 191/191 (phones included), ring 105, saddles 109, boards 92 and 98, fuse 174 and 102, offline 131 and 186, auras 66 and 135, slots 55 and 14, packs 26, plots 52, `second_dive_fish_check` 317, `second_loop_check` 15, redzone 642 and 154, `test_rich_gate` 8, **`portal/pass_test` 25**, **`release_gate` 45** (with Hugo's numbers pinned: Index A, BigFade 1, Aura.More 0, SetBreaks 1), **`prepublish_test` 23**, portal `gate_test` and `portal_sums_check` all good, `bigfade/sums_test` all passed, `stand_sub_check` ALL OK; `robux/pending_test` 2 and `upgrade_test` 3 fail as on main. selene 0 errors (the 8 old warnings), stylua clean, luau-lsp 0 new errors in the changed files. Nothing ran in Studio (not this task's).

## 2026-12-07 · Studio checks of x1 (portal) and x2 (no Index) in Hugo's place (NULLROOM u2, Haru)

Cloud place 94178868733665, Hugo's PC, on the Boss's go after Hugo's playtest. **Nothing saved, nothing published.**
Left in Edit, no Play, mouse Default, camera Fixed. The second-dive setup Hugo plays with is still in.
- **Index:** already out before I started: `Stations.Index` is in `ServerStorage.HandMapBackup`, next to the old coral
  backups. `remove_index_station.luau` says "already gone; stations: Auras,Earners,Fuse,Sell,Sub", and the Fuse is at
  (2999.7, 0.5, -119.6). `hub_contract.luau`: **plots 8; ALL GOOD**.
- **The place lacked x1's and x2's code** (Rojo serves on 34872, but the place wasn't syncing): Gate was missing, and
  PortalController, Build, StallController and Config were old. I pushed those 5 from a `git archive HEAD` copy with
  `push_scripts.py`. After that, `full_check.py place`: 184 of 184 script files the same bytes.
- **Portal, 3 runs in one Play** (`portal_check.py`, Stats count from Play on; the numbers are per run):

  | run | pulls | nets | cuts | skip | after | errors |
  |---|---|---|---|---|---|---|
  | `run 1600` | 1 | 0 | 1 | - | Riding, same fish, 3 near | 0 |
  | `run 1600 HellfinShark 0 1 net` | 0 | 1 | 1 | again | Riding | 0 |
  | `run 1600 HellfinShark 0 1 aloft` | 0 | 1 | 1 | aloft | Riding, same fish | 0 |

  - Pull run: the pull began 362 studs before the face at 191/s, ran 1.93 s, then the cut. Orange 1 at the cut, gone
    0.84 s later. Shake 1.03 at most, camera jump 7.9 at most besides the cut. Portal step 0.38 ms mean, 12 ms most.
  - Net run: the net held (all orange) 3 studs past the face, then the cut. Its "SameFish false" and a 14,758-stud
    camera jump at 0.43 s come from the check script, not the portal. The run began while still Riding run 1's fish,
    and the reseat landed in its first frames (Free, 1,600 out, at 0.07 s). Noted in `portal_check.py`'s usage text.
  - Aloft run: the cut 6 studs past the face; camera jump 11.5 at most besides the cut.
- **`full_check.py all`: every step ok** (boot, seahorse, sub trip, dive, fail, no errors on server or client). It
  exits 1 only for the 4 things kept on purpose: `Workspace.SecondDiveOn`, `PortalOn`, `TestRich` = 1 and
  `ServerStorage.HandMapBackup`. **`TestRich` is a playtest switch: the publish path must take it off.**
- Hugo's Play "Index" button wasn't clicked by hand. `full_check`'s boot was clean, and `ring_test` (x2) covers the
  opener offline.

## 2026-12-07 · No Index lighthouse, for good (NULLROOM x2, Noa)

Hugo: "Remove Index lighthouse". He had deleted it by hand on 2026-11-23 (the Index opens from its HUD button). w6
built it back today only because `hub_contract.luau` called "no station Index" BAD. Pushed `6f07f909`.
- **Source:** no Index in `hub_scale_plan.py` (`s_things`, `FIT`), `hub_kit.py` (`makes`; the lighthouse builder is
  deleted). `hub.json` and `greybox/94`–`97_hub.luau` are regenerated. Checked by parsing: exactly the 25
  `Stations/Index` parts and its foot are gone, and every other part is byte for byte the same (an unchanged run reproduced
  the committed files exactly). The lane files `01`–`27` are not touched.
- **A reload can't bring it back:** the hub loader destroys the whole `Dock/Stations` folder and builds the kit's
  stations, so any hub or full load now removes an Index too. `hand_map.py` still takes one out if it finds one.
  Nothing on Hugo's PC reloads the map by itself on a pull (no cron or service; studio-runner has no map hook).
- **Checks:** `hub_contract.luau` now calls a `Stations/Index` in the place BAD ("Hugo removed it") and no longer
  asks for one. `h4_hub_check.py` (`rings` expects no Index), `texts_fuse_check.py`, `hub_walk.luau` and
  `tools/boards/place_test.luau` no longer look for its ring.
- **Code:** `StallController` has no Index stall, so a station named Index put back by hand opens nothing.
  `UI/IndexPanel` is still required there (it gives `Shop.page("Index")` the opener the HUD button calls). The
  first-time arrow and ring point at the HUD button (`HubButtons`), never at the station: unchanged.
- **Offline:** `tools/index/ring_test.luau` 105/105. The Index works by its button: open, close, leaving the dock,
  `Index.On` 0, a new panel's opener. A stray `Stations/Index` opens nothing (the old controller fails those 3).
  A map place given to it must have none. selene 0 errors (the 8 old warnings), 0 type errors in `StallController`.
- **The place (Studio): not done yet, Studio not free.** The cloud place still has w6's `Stations/Index`, so until
  it is taken out, `hub_contract` says BAD. That is on purpose: the fix is to delete it, **never to build it back**.
  (`full_check.py` doesn't run `hub_contract`, so the portal's Studio check isn't held up by it.) Easiest: Hugo
  deletes `ClaudeBlockout > Dock > Stations > Index` by hand and saves, as on 2026-11-23. Or an agent, in Edit:
  `node ~/Projects/studio-runner/studio-run.mjs tools/studio/remove_index_station.luau` (says what it would take),
  then again with `CHECK=false` (moves only that model to `ServerStorage.HandMapBackup`, Fuse untouched), then
  `hub_contract.luau` (ALL GOOD), `full_check.py all`, and one Play: the HUD's Index button opens the window with
  15 land tabs. Don't save unless Hugo says so.
- **Notes that still describe the lighthouse** (not mine to edit): the `game-code` skill ("StallController: Sell,
  Auras, Sub, and Index, the lighthouse, where the map has that station"), `docs/design/ui.md`, `docs/design/hub-models.md`.

## 2026-12-07 · The portal: crossing its face always takes you through (NULLROOM x1, Hana)

Hugo's bug from today's playtest: once in the Underworld's second lap he rode through Portal B with no orange, no shake
and no move to land 11. **Nothing published; `Portal.On` and `SecondDive.On` still 0 on disk.** Note:
[portal](design/portal.md), "Why a ride went straight through, and the net".
- **Cause, from the code (not reproduced: there is no log of that ride):**
  - Nothing ever checked whether you crossed the dam's face. The pull had to *begin* in a window from 1,500 studs
    before the face to 30 past it, on a frame where every gate was open: no let-go wait (1 s, or `Again` 6 s), Riding,
    Jumping or Free, not dying, `SubAloft` off.
  - Once begun, it let go for good on **one** frame of heading away in its first 35% (a hop aimed back), and after
    1.5 s in a hop at the face. A hop can last 3.5 s plus the reel.
  - Any of these, or the pull not beginning until 30 past the face, meant riding on into lap 3 with nothing (the dam
    is not solid).
  - Not the cause: built, streaming, `EndlessLaps` (he saw the arch, so it was built and drawn). `SubAloft` is cleared
    on every way a sub trip ends that I traced.
  - Which gate it was for Hugo is unknown. `PortalController.Stats.LastSkip` / `Skips` now record it if it ever
    happens again.
- **Fix:** `Controllers/PortalController/Gate` (new, plain sums) makes the decisions; `init` measures the frame and paints.
  - **The net:** a forward crossing of the face inside the canyon, in the water and not dying, goes straight to the
    hold (all orange), then the cut. Waits and `SubAloft` don't block it. It watches both the fish's root and our own
    (big fish).
  - The net never fires on: a jump over `Portal.Jump` 600 studs in one frame (a teleport, the cut itself), going back
    out, the second dive (outside the canyon), the dock, or within `Again` of our own cut.
  - A turn-away now counts only after `TurnedFor` 0.25 s, never within `Close`. The hold waits up to `HopMost` 8 s for
    a hop to land.
  - The face is measured from `Build.centre(site)`, built or not, and no table is made per frame.
  - New Config: `Portal.TurnedFor`, `HopMost`, `Jump`. New Stats: `Nets`, `LastSkip`, `Skips`. `Cuts` is now counted
    once per cut. Check door: `PortalController.block(s)`.
- **Proof, offline:** `lune run tools/portal/gate_test.luau` (new), **15 of 15 ok**. The game's Gate and the old rules
  ride the same scripted rides through lap 2's real face.
  - The old rules let 4 through with nothing: a let-go's wait over the approach, `SubAloft` left on, a 0.5 s frame over
    the face with no speed read, and a 5 s hop across the face. The new Gate cuts all 4.
  - Both rules cut the plain rides: 180/s at 60 fps, 320/s at 20 fps, 160 off the middle, two hops back at 330/s, a big
    fish.
  - Neither fires on: a teleport past it, riding back out, the second dive, dying, the dock, or a second crossing
    within `Again` of a cut.
  - Also: `portal_sums_check` all good, `second_dive_fish_check` 317 of 317, selene 0 errors, luau-lsp 0 errors in the
    portal files.
  - A fresh-eyes review found 4 problems, all fixed: a hop longer than 3 s still let go, cuts were counted twice, the
    `Nets` wording, and garbage made every frame.
- **Not done: Studio.** Studio is shared, and the Boss's go never came (asked twice), so nothing ran in the engine.
  Next, with Studio free and the place set up as w6 left it:
  1. `python tools/studio/portal_check.py install`, Play.
  2. `run 1600`: a normal pull, cuts 1.
  3. `run 1600 HellfinShark 0 1 net`: the pull held off, so the net alone takes you through. Expect nets 1, cuts 1, pulls 0.
  4. `run 1600 HellfinShark 0 1 aloft`: the same with `SubAloft` held on.
  5. `remove`, then `full_check.py all`.
  - `portal_check.py run` now also reports `nets`, `pulls`, `last_skip` and `skips`.

## 2026-12-07 · Studio pass of w1-w5, two fixes, and the place set up for Hugo's next playtest (NULLROOM w6, Hoshi)

Cloud place 94178868733665, Hugo's PC. **Nothing published.** Stills in `~/Pictures/Ride a Fish/playtest-fixes/`.
- **Fix 1, the endless Golden Core (`68263708`):**
  - **The bug:** FishService passed `SecondDive.Dive` (what `Zones.secondFolder()` returns) to `putTailAway` and
    `holdStretch`. Neither found a `Lane` there, so the old end's two `EndWall`s and its `EndBarrier` stayed in the
    water, and every ride stopped dead about 500 studs into lap 1.
  - **The fix:** both now get the map (`folder.Parent`). `EndlessTail2` then holds 1,343 pieces.
  - **After the fix:** `second_dive_check.py through 330` rode land 11 → 15 and then **25 laps in 330 s** (about 10 s a
    lap). It was Riding all the way, with no jumps at a join, no errors, 4-11 wild fish near on every lap, and down to
    11,177 m. `EndlessLaps2` is 44.
  - Frame times: a mean of 16.6 ms in every land. The worst frame was 37.5 ms in land 14 (one frame over 33 ms; m3 had
    47.6 ms) and 22-24 ms elsewhere.
  - `through` now builds the lane with the laps (as Course's `getLane2` does) and logs each lap.
- **Fix 2, `seahorse_ends.luau` (`995e19f7`):**
  - **The bug:** it refused all 12 parts, because it left out the hub loader's ORIGIN x 3000 (hub.json is about x 0).
  - **The fix:** the script adds the origin, and the offline test takes it out again; still all pass.
  - **In the place:** it moved 12 parts and 2 Edit pictures. `trainer_edit` and `hub_contract` were run after.
    `hub_contract` then had one BAD, "no station Index". **Round 2: the Index station is back in the place.** Only
    `Stations/Index` was built (`HUB_ONLY=Stations/Index python tools/map/hub_luau.py`, run from a scratch copy; the
    rest of the hub untouched): 25 parts at its kit place (2985.5, 0.5, -108), its ring 3 studs clear of Fuse's ring
    (Hugo moved Fuse there by hand), nothing solid overlapping. `hub_contract` now says ALL GOOD. In Play, the
    character pivoted onto its ring opens the Index (15 tabs) and walking off closes it. Stills 11 (Edit) and 12 (opened
    by the ring). (StallController's "put down" rule is about a new character on the dock, a spawn or the way back
    from a dive; the same character moved onto a ring counts as stepping on, for every stall.) Not walked on from the edge.
  - In Play, Plot6's and Plot8's seahorses stand at z -90 with the signs swapped.
  - Stills 01-04 are before and after, from the same Edit cameras: TOP EARNERS and SUBMARINE are clear now.
  - **Not played (w2):** sitting on a moved seahorse, the lesson bar and arrow pointing at it, the buttons on the moved
    signs, whether 5/6 and 7/8 still overlap seen from the top, and hopping off.
- **Map (w1):**
  - `PortalAreas` was deleted and the 91 files loaded: 52,824 parts, as expected, and one copy. `99_check` still fails
    on `root.Dock`.
  - The water is the `SECOND=1` bake from a scratch copy, not committed: 103,730 characters.
  - Still 06 is the first lap join seen from a camera placed there while the character floated elsewhere, so its HUD
    read the dock's. **Retaken riding (06b):** on a Ruinback through the first join, Riding, 4,461 m (the Golden Core
    is about 4,150-4,500 m: studs under the surface + `MetresAdd` 2,654; each lap is 279 deeper, so 25 laps reach
    11,177 m). The land bar shows tiles 1-10 with the marker at the end of 10: that is second-dive.md's open point 1
    (the dive's own five tiles are not built), not new. The SECRET toast in 06 is the random server-wide event.
- **Big fish fade (w3):**
  - **No regression (corrected, round 2):** the "seat by kind fails" of round 1 was my own helper's bug: it passed
    the kind as the wrong field, so `sandboxReset` got no kind and seated the nearest fish, as it should. With the
    kind passed, a Colossal Ruinback is made at `At` and ridden 1.65 s later; a Manta Ray in land 5 the same.
    The "740 studs behind" trace was some other Manta Ray. `spawnTest` works, and so does the admin land button
    (land 15, below). TrailerService uses the same `sandboxReset` path; it was not run.
  - **Round 2, the Colossal Ruinback ride (land 15):** seated on a Colossal Ruinback (199 studs, Breaker), `BigFade.On`
    set live on the client: its `Body` and `Body_Glow` (the city) went to 0.65 (the probe's numbers, the evidence),
    0 errors. Stills 13 (off) and 14 (on) are not one view: the fish turned at a smash between them (SMASH! shows in
    14), so read them as the look, not as a before and after.
  - Round 1: a Colossal Mainspring Nautilus, `Shell` and its glow at 0.64; frames on 16.6 ms mean, worst 29.6; off
    16.7, worst 40.8. `BigFade.On` is still 0 in the file.
- **Breakables (w4).** Seats checked by kind this time (`aim.py` stops if the seated fish is not the one asked for).
  - **Step 2, lands 5-10, Hellmaw (Breaker, Normal):** gate Set_12, aimed at its post: smashed (`BreakAt`, 11 of 21
    bricks out), 0 stuns, 0 Crash, speed 222-273 all through. Lit piece Set_21 (a giant jelly): smashed, 4 of 49 out,
    all 4 glow bricks (the glow comes down with it), 0 stuns, 0 Crash. Oxygen paid for a smash was not measured; the
    only sign is the "SMASH! +4% air" popup in still 14.
  - **Step 3, lands 11-15, Ruinback (Breaker, Normal):** gear stand 1732 (land 14) 27 of 27 out; flesh mound 469 (land
    11) 14 of 14 out; set piece Set_30 (Glitch Sea, 390 bricks) 91 out, then 120 in the next Play. 0 stuns, 0 Crash.
  - **Step 5:** after riding away, all four pieces were back (0 out), every glow brick `CanCollide` false again.
  - **Step 6 (float):** a floating rider put inside Set_12's solid post (group `Riders`; `Props` does not collide with
    `Riders` or `Riding`) drifted out at its steady 10 studs/s: no push, no bounce. The hop uses the same group; not
    played as a hop.
  - **Step 7:** worst frame 26 ms (mostly 18-22) while Set_30 broke.
  - **Step 8:** a Viperfish (small, no archetype) put 25 studs before one tentacle segment of the jelly Set_22 and let
    swim into it: 1 stun, speed 80 → 4, back to 77 within a second, no Crash. Steering alone never got closer than 38
    studs to a 4-stud tentacle, so the fish was placed there by the server. Whether it feels right is Hugo's call.
  - **Steps 1 and 4, non-Breakers (round 2's last Play):** a Viperfish (Normal, no archetype) put by the server 30
    studs before a piece's biggest solid brick, heading at it (`$TMPDIR/place.py`, scratch):
    - Step 1, Vents chimney Set_34 (16 solid bricks; main Set_21-32 are all jellies with 2 solid bricks, Set_11-19
      gates): 1 stun, speed 3 → 82, see-through while inside, out the far side, 0 Crash, not broken.
    - Step 4, second-dive prop flesh mound 469 (`Lane/Props`): the same, 1 stun, through, 0 Crash, not broken.
    - Gate Set_12, 3 passes from 30 studs: 1 stun each, 0 Crash. One from 150 studs, at 82 studs/s into the gate:
      stun only (82 → 4 → 76). Its one Crash came at the placing, about 160 studs before the gate: the fish was put into
      `Lane.Seabed` (the post's foot brick is on the seabed). So no Crash from a gate in 5 passes; round 1's one Crash
      with a stun at a gate (Set_11) is not reproduced, and may have been the seabed or wall as well.
    - Round 1 (steered, not placed): Set_40 (Missing Mosasaur, second dive `Lane/Set`), gate Set_11 (Manta Ray), gate
      Set_15 (Giant Squid) stunned, then through, not broken; one Crash 2 s after Set_40 (maybe the lane wall my aim
      pushed into).
- **Progression (w5):** in the running game, `Config.requiredOf` and `incomeOf` give w5's table exactly (Gold Flake
  Fish 492B, $640M/s; Ruinback 2.87T, $3.73B/s; Gut Lamprey 11.7B, and so on).
  - A land-15 tag reads "LEGENDARY 854,437,500,000" (still 09; still 05 is the lap-1 stop before fix 1).
  - The Index opens with all 15 land tabs (still 10 by code, still 12 by its ring in round 2).
  - Rich start in Play: `MaxOxygen` 1e13, coins 1.01e15. **Round 2:** the admin land button for land 15, sent through the real `Admin` remote, seated a Gold Flake Fish (a land-15 kind) in land 15, 0 errors.
- **`full_check.py all` with the map and switches in: every step ok, 0 errors.** The place items are the expected
  ones: the three switches, the scratch water, `HandMapBackup` and Rojo's lock.
- **The place now:** Edit mode, the new map and the combined water in, Workspace `SecondDiveOn`, `PortalOn` and
  `TestRich` all 1, the Index station in, no ZZ helpers, mouse and camera reset. **Not saved** (an agent's Ctrl+S doesn't work).
  - Before any publish, as before: delete `PortalAreas`, run `98_water.luau`, clear the three attributes, and
    disconnect Rojo.

## 2026-12-07 · Big objects break as props: the set pieces of both dives and the second dive's props (NULLROOM w4, Oki)

Hugo after his playtest: "a lot of bigger objects aren't treated as breakable; make sure, the same way other objects
are handled, you can break these objects without getting your trajectory changed". Code only: **no map reload, the
loaders are unchanged.** Checked offline. **Not seen in Studio and nothing published.** The task w6 does the Studio
pass. The diagnosis table is in [props and landmarks](design/props-and-landmarks.md), "Set pieces break as props".
- **What was wrong:**
  - The 62 set pieces of lands 5-10 and the 71 of lands 11-15 (`Lane/Set`: gates and lit room pieces) were never
    props. The steering rode along them and lifted over them, the server's crash ray charged a Crash, the camera was
    pulled in, and a floating rider bumped them.
  - The second dive's 5,572 props were never read by PropService or PropController: never broken, stunned or
    see-through, while the server's crash ray still hit them.
- **Now:**
  - `Shared/PropFolders` is the one list of breakable folders: both dives' `Lane/Props`, plus both dives' `Lane/Set`
    while `Config.Props.SetBreaks` is 1 (0 = set pieces as before; also in the sandbox's panel).
  - Used by PropService (hit, the crash ray's skip, collision group "Props"), PropController, Course, and the cameras
    of RideController, FailController, DiveController and SubController. `PropService.folder()` is now `folders()`.
  - Set pieces break by the same rules as props. A set piece counts every brick, its glow and smoke too
    (`server/Lib/PropBricks`). The rebuild gives each brick back the solidity it had.
  - `server/Lib/Stretch` keeps `Set` models in their folder, as it keeps props.
  - The gates break too. Walls, ground, barrier and seabed don't.
  - A set piece with bricks but no solid one (the second dive's comets and falling stars, all glow in open water, e.g.
    second Set_5638-5642) is marked `PropGhost` when the server first reads the folder: no stun, no break, as before.
  - `PropFolders.propOf` is one table lookup for the usual brick (its model straight in a folder), so the per-brick
    queries cost what they did.
- **By the existing size rule** (unchanged): set pieces are 60-211 across and fish 8-59 at Normal (up to about 3 times
  that at Colossal). So nearly only Breakers break them; everyone else is stunned 0.4 s, then goes through.
- **Offline:**
  - `lune run tools/props/set_break_test.luau <place>`: 55 ok (with the ghost marks). It checks the four folders and a set piece inside the
    loop's Stretch. It runs one hit on real set pieces read from the loaders (main Set_21 and Set_0, second Set_27 and
    Set_52): glow is taken with the stone, no brick is taken twice, and each brick comes back as solid as it was.
  - `tools/endless/loop_test` 33 ok with main's build (census from `ride-a-fish-final-hosted.rbxl`).
  - `second_loop_check` 15 ok. `second_dive_fish_check` 317 ok.
  - stylua and selene clean, no new type errors, rojo builds.
- **For w6 in Studio** (Play, `Config.SecondDive.On` 1 in the file for lands 11-15):
  1. A non-Breaker at full speed into a Midnight or Vents room piece. Expect a stun and then through: no wall ride, no
     Crash Oxygen loss, the camera not pulled in.
  2. A Breaker (e.g. `RideService.sandboxReset(player, nil, "Hellmaw", "", place)`) into a lands 5-10 gate post, then into a lit piece. Expect a smash with the
     glow coming down too, no slow-down, Oxygen paid.
  3. The same in lands 11-15: a Breaker into a big prop (flesh mound, gear stand) and into a set piece. Expect a smash.
  4. A non-Breaker into a second-dive prop. Expect the stun and the see-through, and no Crash on the Oxygen.
  5. Leave each piece for 300 studs and 3 s, come back: the piece is rebuilt. Read a glow brick's `CanCollide`: it
     should be false again.
  6. A hop and a float through a set piece: no bounce.
  7. Frame time while a 390-brick piece (Glitch Sea, second Set_30) breaks.
  8. A small fish brushing only a Midnight jelly's glowing tentacles: it is stunned 0.4 s (the glow counts for a set
     piece). Hugo judges whether that feels right.
  9. Hugo's call: the gates break now. To keep them solid, the generator has to mark gates and the map be reloaded.
- **Risk:** a hit on a mostly-glow piece takes up to `MaxLoose` 60 bricks. One Glitch Sea hit takes about 53. Every
  brick's tag replicates to every client, as for props.

## 2026-12-07 · Lands 11-15 retuned: cost more, earn less, Golden Core at about +11 h with the Index (NULLROOM w5, Lio)

Hugo: "these fish earn way too much while not costing enough oxygen. Calculate for approx 10-12 hours completion time".
This is round 2, after review. Round 1 (`1175807d`) aimed at a player who never claims the Index and lowered the
needs. Config only, off with `SecondDive.On`. Nothing published. Lands 1-10 unchanged.
- **Config:**
  - `LandFactor` changed from 2, 4, 8, 16, 32 to **3.4, 8.8, 23, 73.5, 147**. Land 15's usual fish now needs 684B
    (was 149B).
  - New dial `Config.LandIncome`: **0.44, 0.26, 0.15, 0.069, 0.052**. It sits inside `incomeOf` and `indexLand`'s
    coins, so earnings rise x1.5 a land.
  - Rare bases are up to 1.34B to 1.40B, Epic bases to 880M to 930M.
  - Every land 11-15 fish now needs more than before and earns less for its need.
- **Pacing (typical free player who claims the Index; it is on):** land 15 comes at **+10h 56m** after the Underworld,
  14h 41m in all. Each land takes 1h 20m to 2h 45m. The uneven steps even out the hours: the Index sets pay 5x a
  land's usual need, and the sets differ.
  - A player who never claims reaches land 14 at +28h 16m and land 15 at +49h 14m.
  - The median wait between buys after the Underworld is 85 min, against 10 min before it (13 min before it for a
    player who never claims).
- **Offline:** index_test 109, redzone check 642, new_fish_rows 154 and second_dive_fish_check 317, all passing.
  stylua and selene are clean.
- **Tools:**
  - `pacing_sim.py --lands live` reads the real 36 kinds and counts travel in w1's riding seconds.
  - `model.need_of` applies `LandFactor`.
- **Where:** tables in [progression-2](design/progression-2.md), "Lands 11-15, retuned".

## 2026-12-07 · The second dive longer, wider, and the Golden Core endless (NULLROOM w1, Toma)

Hugo after his playtest: "Make each segment a little longer, from areas 11-15, make land overall a little wider, add
infinite loop to last segment." Checked offline only. **Not loaded in Studio and nothing published.** The task w6 does
the Studio pass.
- **The map** (`tools/map/areas.py`, regenerated):
  - Areas 11-15 are about 20% longer: 2,900 studs of lane each, and Inside the Beast 3,200.
  - The lane is about 19% wider (`Wide` 1.6 → 1.9), up to about 715 studs.
  - The room, the Beast's Mouth and the portal landing are unchanged.
  - Lands 1-10 are unchanged. "Land overall" was read as the second dive's.
  - 52,818 boxes (39,437 before). The loader has 91 files (68 before).
  - Load with `tools/studio/areas/second/*.luau` in order, which replaces `PortalAreas.SecondDive`.
- **The loop:**
  - The Golden Core's last three rooms (lane 13,537 to 15,300) repeat for 44 laps at most.
  - Each lap is 62 studs over and 279 lower, with the same fish and Oxygen.
  - Sizes and colours get up to 10% better, the Underworld's rule (`OddsMinute` 0.01, `OddsMost` 0.1).
  - `greybox.py` shapes the seam (AREA only: the main map is byte for byte the same) and writes the numbers to
    `path.json` "Loop". `Config.SecondDive.Loop` must hold the same four numbers, and
    `tools/creatures/second_loop_check.luau` fails if it doesn't.
  - Code: `Shared/Endless` is a class: `Endless.Main` for the Underworld, as before, and `Endless.Second`.
    `Endless.fold` picks the loop by `Dives.of`, which now also checks `SplitZ` 100,000.
  - Also changed: `Lib/Stretch.Second`, `EndlessController.Second` (attribute `EndlessLaps2`), Course `getLane2`, and
    FishService's second stream (laps, slices, odds, the tail put away as `EndlessTail2`).
- **Water:** with `SECOND=1`, `water_luau.py` now puts both dives' laps in the water's line. Without it, a far Golden
  Core lap would have taken the Underworld's water. The committed `98_water.luau` is unchanged (it is baked without
  SECOND).
- **Offline:**
  - `second_loop_check` 15 ok.
  - `second_dive_fish_check` 317 ok.
  - `tools/endless/loop_test` 33 ok, including "On 0 is main's game".
  - stylua and selene clean, no new type errors.
  - The seam at box level, top-down: `tools/endless/loop.py`'s sampler on the new boxes, the stretch's end beside lap 1's
    start. No holes in the lane, and 75 steps over 6 studs (the biggest 32.9), against 271 and 546 (the biggest 144) at
    two places inside the built map.
  - Hugo's open Studio with the old map and this code: the loop finds no crossing and is off (0 laps), and the dive
    ends as it did.
  - Place count after a load: 52,824 parts, which is 52,818 boxes and 6 land markers (39,443 before).
- **Risk:** boxes within 1,200 studs went up 16% in the Golden Core and 9% in Clockwork Deep, which already had a
  47.6 ms frame (m3). Starfall went down 4%.
- **Not checked:**
  - In Studio: the seam by eye, the frame times, the portal landing, and riding into the laps.
  - The second dive's walls are still not in Course's wall normal, and its props still don't break.
    Both were like this before.

## 2026-12-07 · Big fish go see-through where they block the view while riding, behind `Config.BigFade.On` 0 (NULLROOM w3, Shiro)

Hugo's playtest: "bigger fish such as the Ruinback, when big, completely block the view with the big stuff on their
back". Checked offline only. **Not seen in Studio and nothing published.**
- **What it does** (`Controllers/BigFadeController`, sums in `Lib/BigFade`, numbers in `Config.BigFade`):
  - It runs while you ride or hop.
  - It looks at every big fish: the one you ride, wild ones and other players' ones.
  - A big fish is one at least `MinLength` 45 studs long as it swims, size included.
  - A part of it turns see-through to `FadeTo` 0.65 when it is in the way:
    - the camera is inside the part's box or within `Near` 2 studs of it, or
    - the part's box crosses the line from the camera to your head.
  - The fade comes in over about `FadeIn` 0.12 s and goes back over about `FadeOut` 0.3 s. It works by time, so it is
    the same at any frame rate.
  - A part whose box holds your head (the part you sit on, or horns that reach back past the seat) fades only when the
    camera is in it or near it.
  - A part's `_Glow` and `_Clear` pieces and its pictures fade with it.
  - It is client only (`LocalTransparencyModifier`): it never touches the server or anyone else's view.
  - It never takes over a part that other code has already made see-through (ArriveController's fade-in, the trailer,
    a sub's escort).
  - On a death shot it lets go of everything at once, and FailController takes over.
  - `Others` 0 limits it to the fish you ride.
- **The limit of the export:** each creature's pieces are its export's parts, and the Ruinback's whole city is inside its
  `Body` mesh (`art/creatures/TrialRuinback/voxel.py`, every `tower` and `shell` is built on `body`). So on a Ruinback
  the whole torso fades, not only the towers. Fading only the city would need a new export and upload of the Ruinback
  with the city as its own part. That is a creature-look job and needs Hugo's yes, because an upload is permanent.
- **Offline proof:** `lune run tools/bigfade/sums_test.luau` uses each part's real box from the game exports
  (`tools/bigfade/boxes.py` writes `boxes.luau`). It tests four views: rest, looking up, looking down and zoomed out.
  Results at Normal, Huge and Colossal size:
  - **Ruinback:** only the Body fades, at every size and view. The head and jaw ahead of you stay solid.
  - **Deepwhale:** the Body fades at Huge and Colossal (and at Normal when you look up).
  - **Blue Whale (land 5):** only its coral tree just behind the seat (S3) fades. The hull you sit on stays solid.
  - **ERROR Angler:** its Head (and lure) fades.
  - **Great Swallower:** its Head fades at Huge and Colossal.
  - **Veilwyrm and Gut Lamprey:** a few tail pieces fade, and only when you look up.
  - **Rune Whale:** nothing fades. Its game model is 14 studs tall, lower than the camera.
  - **Clownfish:** never; it is under 45 studs even at Colossal.

  All checks pass. stylua and selene are clean, luau-lsp finds nothing in the new files, and rojo builds.
- **Only the sums are proven.** `BigFadeController`'s loop has never run anywhere.
- **What the test does not settle:** it shows when a part hides you, not whether you can see the water ahead. At the
  rest view nothing fades on a Veilwyrm, a Gut Lamprey or a Rune Whale, nor on a Normal Deepwhale. That may be right.
  If one of them still blocks the view ahead in Studio, raise `Near` first (try 6 to 10); it needs no new code.
- **The Studio check (for w6):**
  - Set `Config.SecondDive.On` to 1 in the file before Play: the herd's stream is built once, at server start.
  - Set `workspace:SetAttribute("TestSize", "Colossal")`.
  - Ride a Ruinback in land 15 with `RideService.sandboxReset(player, nil, "Ruinback", "", place)` (its third
    argument is a fish id; `place` is the land's start, as AdminService's "Land" finds it). This is how
    `tools/studio/fail_eat_check.py` seats a player on a chosen kind and size (its head, and lines 192 and 1084).
  1. With `Config.BigFade.On` 0, take a capture from the rest camera. Then set `On` 1 from the client
     (`require(game.ReplicatedStorage.Shared.Config).BigFade.On = 1`; it is read every frame) and take a capture from
     the same camera.
  2. Check that the Body goes see-through within about 0.3 s, the head stays solid, and it comes back after you hop
     off.
  3. Do the same with a Colossal Deepwhale, and with a small fish (nothing should fade).
  4. Record the frame time with `On` 1, and check that a wild Colossal fish passing between the camera and you fades.
  5. Ride a Colossal Veilwyrm, Great Swallower and Gut Lamprey. Do parts that did not fade still block the view
     ahead? If so, try `Near` 6 to 10 live.
  6. Check whether the lock-on Highlight still draws solid over a faded fish.
  7. Hugo's calls:
     - Does a ghost torso still read as riding a colossus? If not, the city needs its own part in the export.
     - With `On` 1, the land-5 Blue Whale's coral tree (S3) fades too. That changes a live land.
- **To turn it on for good:** set `Config.BigFade.On` to 1 in the file after the Studio check.

## 2026-12-07 · The two end pens' seahorses moved to their pen's far side (NULLROOM w2, Ryo): kit and a place script, offline only

Hugo's playtest: at the ends of the pen row the seahorse blocked the leaderboards (Plot6, left) and the SUBMARINE stand
(Plot8, right). **No game code changed**: every seahorse thing the game makes (the rockers, the TRAIN name, the lesson's
bar and arrow, LessonGoal, the click areas, the upgrade sign's buttons) is placed from the plot's parts by name.
- **Kit:** `hub_kit.pen_side` puts the trainer of the side pen nearest the start on its far side. `hub.json` and
  `96_hub.luau` were regenerated. The diff is exactly 16 parts of Plot6 and Plot8:
  - TrainerSpot and TrainerRide (with Toy) moved 40 studs toward the pen behind.
  - UpgradePost/Board and PlotPost/Board traded places (22.8 each).
  - Nothing turned and no pivot changed.
- **New pairs:** 5/6 and 7/8 now stand like 2/3, 11 studs apart, so big rocker levels move apart (`Trainer.Apart`).
- **Live place: not yet changed.** It needs `tools/studio/seahorse_ends.luau` run in Edit, then Ctrl+S:
  - It moves only those 12 parts (and the Edit picture).
  - If any of them was moved by hand, it refuses.
  - It can be run again safely.
  - Offline test: `tools/map/seahorse_ends_test.luau` (lune), all pass.
  - Use this script rather than reloading the hub's models.
- **Ships with the next publish once the place is saved.** No switch.

## 2026-12-07 · Lands 11-15 audited on main with the 36 fish's own rows: areas, portal, red zone and fail for all 36, full_check and offline with the switch off and on (NULLROOM m3, Kiri)

No game code changed and **nothing published**. Checked on main `55903b28`, after Rei's `9be2d703` put in the 36 fish's
struggle and fail rows. `src/` is the same at `bfd53723`. Logs are in `work/m3/` (this PC only).
- **Each fish in its own area: yes, under the game's rule.** That rule (FishService `pool()`, Reach 2) stocks a kind in
  its own land and the two after it.
  - **Offline** (`work/m3/spawn_matrix.log`, the rule copied over Config):
    - **Switch off:** none of the 36 is stocked anywhere, and the game has 10 lands.
    - **Switch on:** each of the 36 has its partner's Home (11-15) and is stocked only there and in the next two
      lands, never in lands 1-10.
    - **By reach weight, before the rarity mix:** each land's own kinds are 82-88% of it. The rest come from the two
      lands before (land 11: 13% Graveyard, 3% Underworld).
  - **In Studio** (`work/m3/spawn_studio.log`): a server sampler read `FishService.stats()` every second during a
    15 s ride in each land and the whole-dive ride.
    - All 36 were seen. Molten Dunkleosteus only turned up in the long ride; it is a rare Mythic.
    - None of the 36 appeared in lands 1-10. Own kinds were 44-79% of the fish-seconds in lands 11-15.
  - **Strays:** a few fish were seen past their land and the two after it:
    - Great Swallower (home 11) in lands 14-15;
    - Nebula Orthocone (12) in 15;
    - Eclipse Manta and Constellation Plesiosaur (12) in 15;
    - Heartbeat Ray and Gullet Chimaera (11) in 14;
    - Cinder Ray (10) in 13-15;
    - Skull Angler and Wraith Eel (9) in 12;
    - Hellfin Shark (10) in 13-15.

    Each was 2-29 fish-seconds. **This is drift, not stocking:** none is ever stocked there, and a fish past its range
    is only removed where no player sees it (FishService's top-up: `gone` waits until it is out of sight). So a fish
    swimming with the rider is carried along with them. Most are Hunt or Dart fish (Great Swallower and Gullet
    Chimaera are Hunt, Wraith Eel is Dart), which keep pace with a rider.

    Hellfin Shark is the checks' own ridden kind.
- **The portal leads into Inside the Beast:** `portal_check.py run 1600` cut through at the first try.
  - The pull began 371 studs before the face and lasted 2.0 s, with one cut and 0 errors.
  - After the cut: (-11972, -54, 606), still Riding the same fish, with 4 wild fish within 300 studs.
  - `Zones.locate` there gives land 11 INSIDE THE BEAST. The portal's own step averages 0.42 ms, at most 10.3 ms.
  - Log: `work/m3/portal_check.log`.
- **The whole dive in one ride** (`second_dive_check.py through 150`, endless air, `work/m3/through.log`):
  - The ride went 11 → 12 → 13 → 14 → 15, Riding at every join, 13-15 s a land and 37 s in the Golden Core.
  - It reached 4,161 m and held at the lane's end (15,035 of 15,092 studs).
  - **FPS on Hugo's PC:** 16.6 ms mean in every land (60 fps), worst frame 22-28 ms, no frame over 33 ms, no errors.
    The 15 s ride in each land (`work/m3/tour.log`) had the same mean, but land 14 had two frames over 33 ms (worst
    47.6 ms); the worst in the other lands was 21.5-30.5 ms.
    Not measured on a phone.
  - The spawn, portal and through runs were on `083a2626`. FishService, Zones, PortalService and Course are unchanged
    since, so they stand for main.
- **Red zone and each fish's own fail, all 36** (`55903b28`, real play, map in, switch on in Studio only):
  - **The ride:** one ride per fish, on that kind, at the start of its home land, with a 1,000 meter so it is too
    strong. Each went red about 1.7 s after the seat and the meter emptied in 2.5 s.
  - **What was compared:** what the game did against Rei's rows (`docs/design/new-fish-struggles.md`):
    - the struggle the fish showed (its `AngryStyle`);
    - the outcome the server picked (logged from `Analytics.failHere`);
    - the `Fail` effect the client got.
  - **All 36 match their rows.** 0 errors from these rides. Log: `work/m3/redzone36.log`, one clean ride a fish.
    - **Their own struggle, 9 fish:** Star Minnow Zigzag, Meteor Crab Dig, Rune Whale and Tidemare Buck, Buffering Ray
      Flutter, Wire Hellfin Drag, Wind-up Minnow Wobble, Mainspring Nautilus Pulse, Maelstrom Coil. The other 27 are
      68 studs or longer, so they Fade as giants, as f2 said.
    - **Their fail, all 36 as the table:** 8 Chomp, 2 Gulp, 2 Wrap, 7 Roll, 2 Shell, 5 Coil, 2 Pin, 3 Flip, 5 Throw.
      Every move but Throw sent its `Fail` effect and played (Failing, then home).
    - **The five Throws:** Star Minnow, Pixel Fish, Wind-up Minnow, Gold Flake Fish, Tidemare. They are the plain throw,
      as the rows say: Riding straight to Drowning, no effect.
    - **The Maelstrom now Coils.** It no longer falls back to the plain throw that f3 saw.
  - **Tidemare:** went red late (about 11 s after the seat) in both clean rides, so the 14 s window ended while it was
    drowning or still riding. Both showed Buck and the plain Throw.
  - **Seats:** Tidemare's two rides and one Missing Whale ride were seated in land 13, a land past its home. The seat
    goes on a fish of that kind near the spot, and Reach lets it swim there.
- **A client error to fix (not mine; the fail code's owner):** `FailController` line 1732, `propsInWay`: "Attempt to
  shapecast with distance 16291. The maximum distance is 1024."
  - **When:** once, while leftover copies of my check were reseating the rider back and forth between the dock and
    the second dive.
  - **What it means:** a death shot's camera was still at the dock (x ≈ 3,000) while the fish died at x ≈ -12,000.
    In clean rides it never came back.
  - **The fix:** cap or skip the sweep past 1,024 studs (`clearView` → `propsInWay`).
- **`full_check.py all` on `55903b28`:**
  - **Switch off** (the place byte for byte main, map out, main water): **24 of 24 pass**, no errors on the server or
    the client. The pen line passes now with Rei's uploaded-mesh fix. The exit code is 1 only because of the two
    known leftovers in ServerStorage (`HandMapBackup` and Rojo's lock). Log: `work/m3/full_check_off.log`.
  - **Switch on** (Workspace `SecondDiveOn` and `PortalOn` set to 1, the map loaded): **24 of 24 pass**, no errors.
    Log: `work/m3/full_check_on.log`.
- **Offline (Lune, a clean worktree at `55903b28`; `work/m3/offline_off.txt`, `offline_on.txt`):**
  - **Switch off:** everything passes but robux `pending_test` (2) and `upgrade_test` (3), the same failures as on the
    live build. That includes:
    - redzone `check` 642/642, `new_fish_rows` 154/154, `second_dive_fish_check` 317/317, `test_rich_gate` 8/8;
    - index 109/190/128, saddles 104, portal sums, stand sub.
  - **Switch on** (Config built with `On = 1`): the same, plus three ten-land failures in the Index and saddles:
    - index `panel_test` fails 6: a tab for each land (15), the tabs 37-39 px wide on a phone (55 is the least), and a
      card picture for only 10 lands;
    - `saddle_test` fails 2: no saddle design for lands 11-15;
    - `index_test` passes (78) with Rei's fix.
- **Studio now:** Edit mode, map removed, main water back, every helper and switch out, mouse and camera reset,
  nothing saved. `full_check.py place`: 179 of 179 scripts the same bytes. Left as before: `HandMapBackup` and
  `__Rojo_SessionLock`.
- **Ready to publish, on Hugo's word only: main as it is, both switches off.** `full_check` and the offline suite above
  are the evidence. **Rollback: v114** (`1de7d84d`, live now).
  - **Live even with the switches off** (f3's list): Hugo's trait rows for lands 1-10, FishModel's `_Clear` join,
    Course's main lane, the 36 models in `ReplicatedStorage.FishModels`. The Studio-only `TestRich` and the second
    dive's switch both stay shut live.
  - **Before Ctrl+S and the publish:**
    - `Workspace.PortalAreas` is gone and the main water is in (true now);
    - Rojo is disconnected, so its lock doesn't go out;
    - the live owner can load the 36 uploaded meshes and the icon page.
- **Lands 11-15 are not ready to switch on until:**
  - the Index and saddles handle 15 lands (the three failures above);
  - the land strip's five tiles are built;
  - `PortalService` checks the player is near the portal before "PortalStream";
  - the `FailController` shapecast is capped;
  - Hugo picks the pacing and the end of the Golden Core;
  - the dive is tried on a phone and with two players.

## 2026-12-07 · Studio clean again, and a Studio-only rich start for Hugo's playtest (NULLROOM t1, Kiri)

Nothing published. Hugo moved his playtest of lands 11-15 to 2026-12-08, so the place was cleaned instead of set up.
- **Studio (cloud place 94178868733665, Edit mode, nothing saved):**
  - A leftover m3 playtest was still running: `ZZM3Server`, `ZZM3Client`, `M3Cmd` "run|13|MissingWhale". No agent was
    driving it. Stopped.
  - The two helpers, the switches and m3's ReplicatedStorage attributes are removed. The other three helpers were
    already gone.
  - `Workspace.PortalAreas` is deleted and `tools/studio/greybox/98_water.luau` run again (the main water, 52,152
    characters). Mouse and camera are reset.
  - `full_check.py place`: 179 of 179 scripts the same bytes, 2 of 2 map scripts match their loaders. Only
    `HandMapBackup` and `__Rojo_SessionLock` are left, as before.
- **Code: the rich start, Studio only.** Off unless Workspace `TestRich` is **1** (a number) in Studio, and never with
  `SaveReal`. With it on, `Config` sets `Admin.On` 1 for that Play only; on disk it stays 0 (the user, 2026-11-25:
  "not in the main game"). Then each player who joins gets:
  - max Oxygen 1e13 (`Config.Admin.Rich`; the most any fish in lands 1-15 needs is 3.744e12, a Colossal Rainbow
    Ruinback);
  - 1e15 coins;
  - every sub;
  - all of it once the save's parts are back (at most 20 s), so the save can't overwrite it.
  - **The admin panel (P)** has endless air and no fail as switches. Its land buttons go to 15 while the second dive
    is on: "Into the water at a land's start", so land 11 is one click. On the server, `AdminService`'s Land check now
    uses `FishService.allZones()`; `zones()` stops at the main ten.
  - **Not played yet:** the join grant (max, coins, subs) and the land 11-15 jumps (`landStart` past s 1,000,000).
    Only the Config gate is proved. Tomorrow's first check: about 25 s after the join, a server read shows
    `MaxOxygen` at least 1e13 and the coins added; then land 11's button seats him in Inside the Beast.
  - **Check:** `lune run tools/admin/test_rich_gate.luau <built place>` passes 8 of 8 (shut live, shut without the
    switch, shut with `TestRich` true instead of 1, shut with `SaveReal`, open only with `TestRich` 1). The second
    dive's fish check is still 317 of 317. Selene 0 errors. The type check
    shows only the 4 Config errors main already has. `full_check.py all` was **not** run (Studio was handed to t2).
- **Tomorrow's setup (about 10 minutes, in Edit, Studio free):**
  1. Load the second dive: `tools/studio/areas/second/*.luau` in order, each through
     `node tools/studio/run_luau.js <file>`. The last file, `99_check.luau`, fails on `root.Dock`; the room is `Room`
     now. The map has 39,443 parts.
  2. The combined water: bake `SECOND=1 python tools/map/water_luau.py` to a **scratch** path (it writes over
     `tools/studio/greybox/98_water.luau`: never commit that), then run it. The place's WaterLook is then 69,546
     characters.
  3. On Workspace, set the attributes `SecondDiveOn` 1, `PortalOn` 1 and `TestRich` 1. Rojo (or a sync) must have
     this push in.
  4. Hugo presses Play (F5). Within about 20 s the panel's status line should read "rich start" (P opens it; not
     seen yet).
  - **Endless air matters:** riding drains a share of the max (2% every ~0.37 s), so a ride lasts about 18 s whatever
    the max. The huge max only lets him tame anything. For long rides, switch endless air on in P.
  - **The portal** is in the Underworld's second lap. Land 11's button skips it.
- **Before any publish (unchanged):** delete `PortalAreas`, run `98_water.luau` again, clear the three attributes.
  `full_check.py place` must show only the two known items. `TestRich` does nothing live in any case.

## 2026-12-06 · Lands 11-15 checked end to end, nothing published (NULLROOM f3, Shiro)

A check of the partner's work, done after m1 (the map) and m2 (the 36 fish) were in. No game code was changed. Main at
`fb34a50d`. **Not published; Hugo: "not yet".**
- **f0's and f1's "not found" is out of date.** The partner's map and 36 fish came in through git (`ff95fc2e`, the entry
  "For Hugo: today's map and fish" below), and m1 and m2 wired them in. Nothing else of the partner's is waiting to be
  wired. All 36 model ids are in `tools/creatures/assets.json`.
- **Each fish in its land (offline, `fb34a50d`):** `second_dive_fish_check.luau` passes 317 of 317. A spawn table
  (FishService's own `pool()` rule, kinds against lands 1-15) shows the following.
  - **Switch on:** every one of the 36 is stocked in its own land and the next two (Reach 2), never in lands 1-10. So
    "only in its own land" is not the game's rule: a fish is stocked in its land and the two after it, in every land.
    Land 11 also gets kinds from lands 9 and 10 (18% of its herd), and land 12 from lands 10 and 11 (14%).
  - **Switch off:** none of the 36 swims anywhere, and the Index has ten lands.
  - **In Studio** (Aki's per-land count, m2 entry): no stand-ins, and every land has its own kinds. About 10 of the
    roughly 470 fish seen were outside their land and the two after it. Some drifted down from upstream; land 14's two
    land-15 kinds were most likely stocked at the border.
  - **For Hugo:** do you want Underworld and Graveyard fish swimming in Inside the Beast and Starfall Trench? If not,
    the second dive needs its own Reach rule at the portal (a code change).
- **The portal leads to land 11:** Kip's `portal_check` (m1 entry): cut to (-12001, -31, 130), still riding the same
  fish, `Zones.locate` = land 11 "Inside the Beast", 4 wild fish within 300 studs.
- **Red zone and fail in lands 11-15 (Studio, real play, map in, switch on in Studio only):**
  - **Setup:** one ride per land on its own kind, with a 1,000 meter so the fish is too strong.
  - **Every time:** the fish turned Angry on the touch (style Fade, Drag for the Maelstrom), and the meter went from
    313 to 0 in 2.5 s. The fail played: Roll for Gut Lamprey and Eclipse Manta, Chomp for ERROR Angler and Solar
    Thresher, the plain throw for the Maelstrom. Then home to the dock, no errors.
  - **What it doesn't show:** these are the stand-in styles for 35 of the 36 (until Hugo OKs the style rows, f2's
    note).
  - **A gap: the Maelstrom has no fail move.** Its stand-in outcome is the plain throw (`Fail.Outcomes.Throw`, Time
    0, `Hook = FailThrow`). That is the game's default (`Fail.ByStyle` Default "Throw"), the same plain throw
    today's Throw fish do. In the check it went straight from Riding to Drowning: no `Fail` effect was sent and no
    `FailKind` was set, so there is no held fail move on the fish. The other 7 "Throw" fish in f2's table do the same
    until their rows go in. f2's table plans Coil for the Maelstrom
    (`docs/design/new-fish-struggles.md`). Not fixed here: it waits on Hugo's OK of those rows.
  - **Log:** `work/f3/redzone_lands.log`.
- **One ride from land 11 to the dive's end** (`second_dive_check.py through 150`): f3's own runs were **not clean**,
  and Kip's rerun below is the result. A second
  copy of this session was sending its own check commands into the same playtest at the time, so some seats are
  probably not the check's own.
  - **Seen:** one ride crossed the joins 11→12→13→14→15 (12 to 24 s a land, worst frame 30 ms, no errors) and ended
    Free near the lane's end.
  - **Leg 1 failed in land 12 on all three runs:** each time 16.9 s after the seat, 1.8 s into land 12. Without endless
    air, riding drains 2% of the max every 0.37 s, which empties the check's meter at about that point. So this is the
    check's meter, not the join: the leg that crossed the same join with air on did not fail.
    - **Measured** (`work/f3/land12_poll.txt`): a server poll during one no-air run. The meter fell 2e11 (2% of the
      check's 1e13) every 0.33 to 0.42 s from the reset on. Fifty ticks take about 18.5 s, and the fail came 18.6 s
      after the reset (1.7 s seat + 16.9 s).
    - With `AdminEndlessAir` read back as true on the server, the meter held at 1e13 while riding.
    - One run failed this way with the switch set, most likely set in the other copy's earlier Play.
  - **After the fails:** the rider was back at land 11's start (2,678 m). The check has no re-seat of its own, so
    this was most likely the other copy's command. The `s=` in those lines is the check's last lane place, not where
    the rider was.
  - **Settled by Kip's rerun (m1, `083a2626`):** on a quiet Studio, with the check setting `AdminEndlessAir`
    itself, one ride went from land 11 to the end in one go. Every join was crossed while Riding, the worst frame was
    26 ms, nothing went over 33 ms, and there were no errors. At the end (s 15,034 of 15,092) the fish stops and
    holds there, still Riding, and the rider is not put back to land 11. So the fails and the jump back above
    came from the test setup and the second copy of this chat, not from the game.
  - **Log:** `work/f3/through_air.log` (the unclean runs).
- **`full_check.py all` on `fb34a50d`, both switches off** (the game as it would ship): boot, seahorse, sub trip, dive,
  fail and black all pass, with no errors on the server or the client. The one miss is the known pen line, as at v94
  and v114:
  - all 8 pens do show the level-1 seahorse (9 meshes each, level 1, no old machine, no preview);
  - the check fails them because their mesh is the uploaded `rbxassetid://117076770064883`, not the local mesh path
    the check expects. The check is out of date, not the game.
  - Log: `work/f3/full_check_all.log`.
- **Offline (lune, from a clean worktree):**
  - **Pass:** aura (66), volume (135, after Kip's `130050a8` fix), boards (92, 98), fuse (174, 102), index (109,
    190, 128), offline (131, 186), plots (52), ride (55, 14), packs (26), saddles (104), stand sub, portal sums.
  - **Fail, as on the live build `1de7d84d`:** robux `pending_test` 2 and `upgrade_test` 3. Not new.
  - **Red-zone check:** 607 pass, 35 fail (the 35 style rows waiting on Hugo, as f2 said).
  - **Other checks:** StyLua clean; selene 0 errors, 8 warnings.
  - **Not completed:** `escort_check` (`. place.rbxl`, built from `5225e249`) ran out its 40-minute limit with no
    output and no FAIL, through `heavy` (`work/f3/escort_check.log`). Every earlier try on this PC was too slow as
    well. Its `IsStudio` crash is fixed (`130050a8`); its sums are not proved here.
  - **Not run:** six checks that need a saved place or extra data (`place_test`, `fish_dive_check`, `loop_test`,
    `sums_check`, `hit_test`, `air_check`).
  - **Logs:** `work/f3/` (on this PC only; `work/` is not in git).
- **The Studio place was left clean by f3 and Kip (about 23:50).** At 00:05, and still at 00:20, m3 (Kiri) had it again: a playtest
  with `ZZPortalClient`, `ZZSecondClient` and the combined water (`full_check.py place`: 19 problems). Kiri was asked
  to clean up the same way. At 00:23 that playtest had been idle at the Dock for 26 min with no job driving it (m3's
  background job had been stopped to free memory). f3 stopped it, ran `second_dive_check.py remove`, deleted
  `PortalAreas` and ran `98_water.luau` again.
  - **m3's own helpers are still in the place, left for Kiri:** `ZZM3Sampler`, `ZZM3Server`, `ZZPortalServer`,
    `ZZM3Client` and `ZZPortalClient`. `full_check.py place`: 12 problems, all of them these five scripts and the
    two items below.
  - **Before any publish, run `full_check.py place`: it must show only the two items below.**
  The clean state f3 left:
  - The second dive's map is deleted, `98_water.luau` is run again (the main water), and every helper and switch is
    out.
  - Edit mode, mouse and camera reset; `full_check.py place`: 179 of 179 scripts the same bytes as main.
  - Left as before:
    - `ServerStorage.HandMapBackup`: Hugo's backup of his hand-placed props (`tools/studio/hand_map.py`, 366
      props, no scripts), in v54, v94 and v114. Deleting it is Hugo's call.
    - `ServerStorage.__Rojo_SessionLock`: Rojo's own while `rojo serve` is connected. Disconnect Rojo before a
      publish so it doesn't go out.
  - Nothing saved by hand (it's a Team Create place).
- **Streaming (s1):** not in the place. `tools/perf/stream_map.luau MODE="status"` (read only): StreamingEnabled
  false, the Dock a Folder, no chunks, the same as live.
- **Ready to publish, on Hugo's word only: main as it is** (`fb34a50d`; no `src/` change since, up to `083a2626`;
  `SecondDive.On` 0, `Portal.On` 0). That is not
  only switched-off work. Since v114 (`1de7d84d`) these are **live even with the switches off**:
  - Hugo's trait rows for lands 1-10 (`20ca54bb`: Breakers, Predators, Tanks);
  - FishModel's `_Clear` joining (`0059986b`);
  - Course's main lane built from the main lands only;
  - m1's Zones and FishService edits, byte-identical when off;
  - the pcall'd Studio switch in Config (`130050a8`);
  - the 36 new models in the place's `ReplicatedStorage.FishModels` (123 now): every client downloads them, and the
    live owner must be able to load Hugo's meshes or they warn.

  `full_check.py all` above is the evidence that this build boots and plays.

  Lands 11-15, the portal and the 36 fish are not ready until:
  - Hugo picks the pacing (`docs/design/progression-2.md`, question 4);
  - Hugo OKs the 35 style rows and Heartbeat Ray's prototype (`docs/design/new-fish-struggles.md`);
  - the live owner can load the 36 meshes (uploaded as Hugo's account);
  - m1's open items are settled: a server wall at the portal, the "PortalStream" ask, the land strip's five tiles
    (the `through` ride is now clean, `083a2626`);
  - lands 11-15 get saddles (`Config.Saddles.Land` has ten);
  - the Index tabs fit on a phone (37-39 px against a 55 px minimum, m2 entry);
  - the Maelstrom gets its uncoil (a stub now).
- **Rollback:** v114 is the live version by the notes (Noa checked no newer publish). Not checked on Roblox itself.

## 2026-12-06 · The partner's second dive wired into the game, off (NULLROOM m1, Kip)

The partner's map (`Workspace.PortalAreas.SecondDive`, x -12,000) is the game's lands 11-15 in his order, one long
dive behind Portal B. **Off on main** (`Config.SecondDive.On` 0); nothing published. Note: [second dive](design/second-dive.md).
- **Lands:** 11 Inside the Beast (Beast's Mouth merged in), 12 Starfall Trench, 13 Glitch Sea, 14 Clockwork Deep,
  15 The Golden Core. Depth goes on from the portal (+2,654 m: 2,700 m at the Beast's Mouth floor).
- **Code:** `Shared/Dives` (which dive a place is in, by x); `Zones` (a `Dive` on each land, `discoverSecond`, `join`,
  `locate` per dive; the Zones attribute is byte-identical off); `FishService` (a second lane and herd stream kept at
  s past 1,000,000, its slices stocked only near a player, stand-in Underworld kinds where a land has none,
  `stockFor`); `PortalService` (new: streams the landing and stocks the herd there when the pull begins); Course
  (a second lane from `LanePath2`); Kit, LandStrip and Banners (names and colours for 11-15, "LAND n OF 15").
- **Progression (draft):** `Config.LandFactor` 2/4/8/16/32 on a kind's need by its own land; `ZoneMix` and `LandPace`
  rows 11-15; the Index shows 11-15 only while on.
- **Portal:** with the dive on, `Config.Portal.To` = (-12000, -24, 50) facing +z: in the water past the room's
  strip, not the PortalLanding marker (that is on the dry room floor).
- **Water:** `SECOND=1 python tools/map/water_luau.py` bakes the dive's water in; without SECOND the bake is
  byte-identical.
- **Studio (cloud place, 2026-12-06):** checked with the dive off first: `full_check.py all` boots, dives, fails home,
  no errors (one pen-model step failed: outside m1's files, not investigated). Then the map loaded (68 files; 39,437 parts; its `99_check`
  wants a Dock and errors, the parts are all in). `second_dive_check.py tour 12` (HellfinShark, 60 fps on this PC):
  each of lands 11 to 15 entered by a sandbox seat and ridden 12 s (no join between lands ridden, the dive's end not
  reached), Riding all through, HUD land and metres right (2,670 m to 4,150 m), 2 to 7 wild fish within 300
  studs, worst frame 44.5 ms in the Golden Core (2 frames over 33 ms), no errors. `portal_check.py run 1600`: pull
  2.0 s, hold 0.02 s, cut into the second dive, same fish Riding, 4 fish within 300 studs 3 s after. (The first
  portal run of that Play sat still about 15 s and failed; not explained (that Play was sent while the one before was
  still stopping); the rerun was clean.)
- **The place:** the map is **still in** for Aki's (m2) and Shiro's (f3) checks, with the combined water. The last of
  them deletes `Workspace.PortalAreas` and runs `tools/studio/greybox/98_water.luau` again, so no publish ships it.
  Nothing saved by hand (it is a Team Create place).
- **Open:** the land strip shows the main ten tiles (stays at tile 10 in the second dive); no server wall at the
  portal face and no came-through-the-portal check (best depth +2,654 m from a client teleport); subs, more seahorse
  levels and auras for lands 11-15 not built; Studio frame rate measured on this PC only, not a phone; the whole
  dive ridden once in one go afterwards (`through 150`, endless air: every join Riding, worst frame 26 ms, no errors;
  at the end the fish stops and holds, still Riding: what the end should be is open); with the
  portal on, a client can ask "PortalStream" every `Portal.Again` and keep the second dive stocked without going (the
  server should check the player is near the portal first); the Index window with 15 lands not looked at.
- **Check:** `python tools/studio/second_dive_check.py install`, Play, `tour 12` and `through 100`; `remove` after.

## 2026-12-06 · The partner's 36 new fish in the game, behind the second dive's switch (NULLROOM m2, Aki)

All 36 of the partner's trial fish are in the game files: models uploaded and installed in the Studio place, Config
rows, Index, icons. All of it is **off** with `Config.SecondDive.On` 0: no herd, no Index, the game as before. Not
published.
- **Placement:** each of the card fish is in its card's land, in the partner's order. `docs/design/new-fish-log.md`
  names no land for the 4 restyles or the 6 extras (their models say only "NEW LANDS"), so their placement is
  Claude's call, by theme (the Glitch Sea card's Wireframe Shark is the Wire Hellfin):
  - 11, Inside the Beast: Gut Lamprey R, Hallucigenia E, Gullet Chimaera L, Heartbeat Ray L, Great Swallower M,
    **Veilwyrm M (extra)**, **Deepwhale M (extra)**.
  - 12, Starfall Trench: Star Minnow R, Meteor Crab E, Nebula Orthocone L, Eclipse Manta L, Comet Oarfish M,
    Constellation Plesiosaur M, **Rune Whale M (extra)**, **Tidemare M (extra)**.
  - 13, Glitch Sea: Pixel Fish R, **Wire Hellfin E (restyle; the card's Wireframe Shark)**, Loading Eel E,
    Buffering Ray L, ERROR Angler L, **Wire Serpent L (restyle)**, **Missing Megalodon L (restyle)**,
    **Missing Mosasaur L (restyle)**, Missing Whale M.
  - 14, Clockwork Deep: Windup Minnow R, Brass Horseshoe Crab E, Shearjaw Edestus L, Mainspring Nautilus L,
    Furnace Leedsichthys M, **Maelstrom M (extra)**.
  - 15, The Golden Core: Gold Flake Fish R, Ingot Cowfish E, Solar Thresher L, Sun Mola M, Molten Dunkleosteus M,
    **Ruinback M (extra)**.
- **Models:** exported with `voxel_kit.py --export`. All are uploaded as Hugo's account (8607502680) by
  `tools/creatures/upload_cloud.mjs`, the Open Cloud key from roll-and-surf's `.env.local`. Ids are in `assets.json`
  and `add_2026-12-06_log.json`. All 36 are installed in the place by `install.py`, which now keeps a model's
  see-through parts (`clearParts`, the Veilwyrm's glass). **Before a publish:** the live game's owner must be able to
  load assets owned by Hugo's account.
- **Config (a DRAFT for Hugo):**
  - `FishStats`: speeds by hand, round the land's pace 116. Traits by Hugo's new rule, Pip's list: whales and colossi
    Breakers, anglers and big jaws Predators.
  - `OxygenBase`: Legendaries and Mythics at the Underworld's level, 300M-390M. Rares at 1.0B, Epics at 0.78-0.82B,
    so each land's cheapest sits between the previous land's cheapest and dearest, as in lands 1-10. `LandFactor`
    (m1) doubles the need each land. A Normal one needs:
    - land 10 (the Underworld): 3.5B to 19B;
    - land 11: 5B to 39B;
    - land 12: 10B to 76B;
    - land 13: 20B to 152B;
    - land 14: 40B to 312B;
    - land 15: 80B to 624B.
  - No Cosmic or Exotic tier exists in the code, and none of the 36 is one: the partner's rarities are Rare to Mythic.
  - `FishPace`: rows for all 36.
  - `BaseScale`: 1 for all (they were built at full size, 46-113 studs).
- **Props:** all 36 meshes are over `Props.GiantVolume` (12,000), so the second dive has its own line,
  `Props.GiantVolumeSecond` 165,000 (`Config.giant`, Home over 10). Wild, only the Tanks, the Breakers and the 4 biggest
  break props. Ridden, they go by size like every fish.
- **A fix in `Lib/FishModel`:** a part named `<Part>_Clear<N>` now rides on `<Part>`, as `_Glow` does. Before, the
  Veilwyrm's glass was welded to the first part, and one blade ended up 1,486 studs away while ridden.
- **The Maelstrom's uncoil is a STUB:** `Config.Uncoil` and `Config.uncoilOf(id, speedShare)` hold the sum from its
  `voxel.py`. Nothing reads them yet. Bending the plates in the game is new code, a per-fish animation, and it is not
  built. The game mesh swims coiled.
- **Icons:** page 4 is `rbxassetid://132995555251899`, the Image inside Decal 137664838136296 (a first cut, Decal 77656537039000, is replaced). Open Cloud returns the
  Decal's id, which an ImageLabel can't load; `InsertService:LoadAsset` gives the Image. The icons are cut from the
  partner's own render sheets (`docs/attachments/voxel-trial<fish>.jpg`, the Three-quarter panel) by
  `tools/ui/fish_icons/cut_second_dive.py`, with a dark outline drawn round each, and long ones cut to a head-forward bust like pages 1-3. They are plain renders, not the
  ChatGPT redraws of pages 1-3. Contact sheet: `art/ui/fish_icons/second_dive_contact.png`.
- **Checked:**
  - Offline: `lune run tools/creatures/second_dive_fish_check.luau <place>`, 317 passed. Off, none of the 36 shows.
    On, each is in its land, rarity, row, Oxygen base, icon, Index set, and the props rule. It also prints each land's
    herd shares and each land's need range, lands 1-15. With the switch off, the Index tests (index, panel, ring) pass.
  - **With it on, they find the 15 lands' own problems** (not the 36 rows; for whoever owns the Index and saddles):
    - `index_test` assumes ten lands and stops on its ten-entry draft table;
    - on a phone the Index window's 15 land tabs are 37-39 px wide, under its 55 px minimum (`panel_test`);
    - the saddles have designs for ten lands only (`Config.Saddles.Land`), so lands 11-15 have no saddle card.
  - Studio, main map, `SecondDiveOn` 1: all 36 seat and swim (`sandboxReset`, Riding in 1.5-1.9 s, 111-229
    studs/s).
  - Frame rate: 70 copies of the 7 fish over 5,789 triangles in view held 16.7 ms a frame, the 60 fps cap, the same as
    70 lighter ones and as none. So no cost was seen at the cap; the headroom is not measured. **No decimation
    proposed.** Not measured on a phone. If one shows a cost, cut the
    Deepwhale (9,662) first, then the Ruinback (8,144) and the Rune Whale (7,696), by merging their smallest detail
    blocks in `voxel.py`. The other four are within 11% of the line.
- **Spawn check in Studio, per land (done the same day, on the second dive's map, `second_dive_check.py tour 12`, with a
  temporary server Script logging every wild fish in lands 11-15, since removed):** no errors; every land Riding to the
  end, frame mean 16.6 ms, worst 32 ms, no frame over 33 ms; **no stand-ins in any land**, each swims its own kinds.
  Fish seen in each land over the ride (a fish's land changes as it swims down, so upstream kinds drift in; this is what
  is seen, not the stocking): land 11 own 49, strays 19 (lands 9-10); 12: 55 / 33 (9-11); 13: 59 / 50 (10-12);
  14: 49 / 64 (10-13, and 2 of land 15's at the border); 15: 32 / 61 (10-14; Solar Thresher 20 of its own 32). Out of
  the usual reach: 2 land-10 fish in land 13, a few land-11/12 ones in 14-15, all drifting. The place in Studio is not
  saved. Hugo: delete `Workspace.PortalAreas` (the second dive's map, 39k parts) before Ctrl+S.
- **For Hugo:**
  - Lands 14 and 15 have few Legendaries of their own, so the usual Reach 2 fills 22% and 24% of their herd from the
    lands before. Lands 2-10 reach at most 18%.
  - In land 15 the Solar Thresher is the only Legendary: 52% of the herd.
  - Sizes by eye.
  - All numbers are drafts.

## 2026-12-06 · For Hugo: today's map and fish from the user's PC, to integrate (the user: "send them to hugo for him to integrate")

Everything below was made on the user's PC today and is pushed now. None of it is in the game or in any place yet.

**1. The map: the second dive behind your portal** ([portal-areas](design/portal-areas.md), the user's five cards in
`art/concepts/areas/`). One long dive, five areas in a row with no portals between them (the user: "one long second dive,
5 seperate areas, not seperated by portals"), in the user's order: Inside the Beast, Starfall Trench, Glitch Sea,
Clockwork Deep, The Golden Core. Built offline at **x −12,000**, from a room at (−12000, 0, 0) running toward +z: 12,700
studs of lane, 39,437 boxes, 25 necks.
- **Load it:** run `tools/studio/areas/second/*.luau` in order with `node tools/studio/run_luau.js <studio_id> <file>`
  (68 files: start, 66 of parts, a check). It builds `Workspace.PortalAreas.SecondDive` and touches nothing else (never
  `ClaudeBlockout`). The room's folder is `Room`, not `Dock`, so the game's dock lookups don't find it.
- **Your portal lands players on `PortalLanding`** in the room (14 by 14, unseen, not solid).
- **Rebuild:** `AREA=second python tools/map/greybox.py`, then `AREA=second python tools/map/greybox_luau.py` (the areas
  are regions in `tools/map/areas.py`). Without `AREA` both build the main map exactly as before.
- **Still needed in the game:** nothing in `src/` reads `PortalAreas` yet. The herd (its path is
  `art/map/areas/second/path.json`, in the main map's format, lands named), riding, Oxygen and the water need to learn it.
  `water_look.luau` picks its land by the main lane's line, so the dive needs its own water zones (the haze colours are
  in `REGIONS` in `areas.py`) before a Play check.
- **Never seen in Studio** (it was closed here): the light, fog, glow and the Neon load (the Golden Core's river most of
  all) want a look and a frame-rate check.
- **It overlaps your lands 11-15** (`docs/design/new-lands.md`, `art/props/new-lands/`): the same five areas, from
  your c1 options 3B, 5A, 4A, 2B and 5B, but in a different order (yours: Starfall, Clockwork, Beast, Glitch, Core).
  Which one goes in, or how they merge, is the user's and your call; this one is the user's order.

**2. The fish: 36 new trial models** (`art/creatures/Trial*/voxel.py`; one line each with triangles, size and what is weak
in [new-fish-log](design/new-fish-log.md); the brief is [handoffs/new-fish](handoffs/new-fish.md)). Pictures and swim
GIFs: `docs/attachments/voxel-trial*`.
- The four fish of each card (Inside the Beast 4 + Heartbeat Ray, Starfall Trench 4 + Eclipse Manta and Constellation
  Plesiosaur, Glitch Sea 3 + Loading Eel and Error Angler, Clockwork Deep 4 + Mainspring Nautilus, The Golden Core 4 +
  Molten Dunkleosteus). The card's Wireframe Shark is the restyle `TrialWireShark`.
- Four restyles over existing fish: `TrialWireShark` (HellfinShark), `TrialWireSerpent` (EmberSerpent),
  `TrialGlitchMegalodon` (Megalodon), `TrialGlitchMosasaur` (Mosasaurus).
- From the user's pictures and ideas: `TrialMaelstrom` (it uncoils with speed, which needs new game code),
  `TrialRuneWhale`, `TrialTidemare`, `TrialRuinback`, `TrialVeilwyrm`, `TrialDeepwhale`.
- **They need `tools/blender/voxel_kit.py` as pushed and the new `tools/blender/voxel_lib.py`** to build. Sheet:
  `python tools/art/voxel_preview.py <Name>`. None is exported, uploaded, or in `Config.FishStats`. Each still needs
  stats, a land, a rarity and the export. Some are over the game's heaviest model (5,789 triangles): RuneWhale,
  Ruinback, Veilwyrm, Deepwhale, GutLamprey, GreatSwallower, ErrorAngler (the log has the numbers).
- The user (2026-12-06): no more refinement passes, "everything's looking good".

## 2026-12-06 · The partner's new fish: not found in git, the cloud place or either account's Roblox inventory (NULLROOM f0, Oki; Hugo's "pull all the changes and then integrate the new fishes")

**Result: there is nothing of the partner's to integrate yet.** No new fish, rig, animation or script from the partner is in
any place this PC can see. The fish are most likely only on the partner's PC: a Blender or Studio file, or vault work
that hasn't been pushed. **Fish -> land 11-15 -> rarity: no rows**, because no fish were found. Nothing was changed or
saved, and no `partner-sync-2026-12-06` branch was made, since there was nothing to copy.

What was checked (all read-only, Studio in Edit, nothing pushed or saved):
- **git:** `git pull origin main` was already up to date at `d2571b37`. The partner's PC appears to commit as `blastmanv2` (+0000,
  "Hugo's place" in the wording), and its last commits are 12-03 (Secret news holds, the dock spawn) and 12-05 (`tools/sounds/find.py`). No fish files, no
  `art/creatures` changes. No other remote branch has commits after 11-29.
- **The cloud place** (94178868733665, open in Hugo's Studio since 11:07 UTC as a Team Create session, `NetworkClient` present).
  Partner edits made after it opened show up only if that link is still live, which wasn't checked independently: the window
  has stopped redrawing. After a Studio restart, re-run the two read-only probes on the freshly loaded place to close this
  (`node ~/Projects/studio-runner/studio-run.mjs /var/tmp/agent-scratch/claude-52a71e324ddd4089aa01/f0/fish.luau`, then
  `.../f0/scan.luau`). What they found in this session:
  - `ReplicatedStorage.FishModels` holds 87 models: the 83 creatures in `src/shared/Creatures`, plus the four old reef fish
    that `Config.luau` already uses (BlueChromis, Boxfish, Butterflyfish, FlyingFish). `FishVariants` Rainbow and Gold hold
    the same 87.
  - In all 174,968 instances there are 0 Animation, AnimationController, Humanoid, Bone, KeyframeSequence, Sound or
    PackageLink. The only MeshPart whose mesh no fish, sub or trainer uses is our own `Surface.WaterKit`.
  - `full_check.py place`: 9 scripts differ from main and 2 are missing (StreamService, TankThin). Each differing script is
    identical (apart from the runner's trailing newline) to one of our own earlier commits (`Config` = `2dc7084c`, `TankRideController` = `1de7d84d`, `Auras` =
    `2244681a`, ...). That is today's NULLROOM work not yet synced, not the partner's.
  - Versions 95-113 are cloud saves of this session, as the v114 entry below says. The version jump isn't the partner.
- **Roblox accounts** (public inventory API):
  - The partner, TheSyurpyPancake (165352993): the last Ride a Fish uploads are from 2026-11-25. That is six fish (Great
    White, Whale Shark, Ginsu, Otodus, Ringbearer, Totality), the subs and the trainers, all already in the game. Since then
    there are only Duck and forest models (12-03, 12-04, 12-06), and 0 MeshPart, Animation, Package or Decal since 12-01.
  - Hugo (8607502680): no assets since 12-01.
  - The universe 10778557502 has one place. No Discord channel the room can read is about Ride a Fish.
  - **Not checked:** group uploads. The partner is a Developer in group 7034032 ("The classic group."), and models
    uploaded to a group don't appear in a user's inventory. Private group models can't be seen from here.

**To move on, Hugo needs from the partner either:** the asset ids of the uploaded fish models (shared with Hugo's user
8607502680, as for the 82 fish before), or the files (`.rbxm` / `.blend`, or pushed into `art/creatures/`). Also each fish's
intended land (11 Starfall Trench, 12 Clockwork Deep, 13 Inside the Beast, 14 Glitch Sea, 15 Golden Core) and rarity.

## 2026-12-06 · v114 published: perf round 2 r1, the tank fish roots still (NULLROOM, Juno; Hugo's "did u publish it? can you do it")

**Published 2026-12-06 12:45:15.522 UTC as place version 114** (Studio's log: "Publish succeeded for placeId
94178868733665", "Add publish notes to v114", publishType=1). It went out with File > Publish (not Publish As) from the cloud
place open in Studio. **Source: main `1de7d84d`**, which is v94 (`99567fc8`) plus r1: `Config.Perf.TankRootStill = 1`,
`TankRideController`, `Lib/TankLap` (new), `UI/TankPanel`. **Rollback: v94** (00:18:27 UTC). Versions 95 to 113 are cloud saves.

**Checked before the publish** (from a clean worktree of `1de7d84d`, after Echo's portal filming was cleaned up):
- `readback.luau`: 4,680 hosted meshes, StreamingEnabled false, Dock not a Model, no StreamService, no Config.Streaming, no
  PortalTest/PortalA-C, no ZZ*, TankRootStill "1", in Edit. No PS_* attributes on Lighting.
- `full_check.py place`: 172 of 172 script files the same bytes as `1de7d84d`, plus 83 of 83 creature data and 2 of 2 map
  scripts. That is 257 scripts, with no extra script. r1 was already in the place, so no sync was needed. Only
  `ServerStorage.HandMapBackup` was flagged, and it was in v54 and v94 too.
- `tools/perf/census.luau`: 0 differences from `census-edit.json`.
- Products, PurchaseService and PackService are unchanged since v94: `src/` differs only in the four files above.
- `full_check.py all`: every step passed except the known pen line (it expects a local mesh path), with no errors on the server
  or the client.

**Live smoke:** server `e9df490c` (RCC started 12:49:36 UTC, after the publish) was joined by `gameInstanceId` at
12:58:37 UTC. The dock, the HUD, the stalls and the boards came up, along with the offline-earnings window ("Your tank worked
20 min", left unclaimed). The client log has **no script errors** (0 `Script '` lines). **Not checked live:** the fish in
the tanks and mounting a tank fish. Sober is a Wayland window and can't be clicked without taking Hugo's real mouse. Both
were checked in Studio for r1 (tank-ride check 63/63, docs/perf/round2.md).

Evidence: `~/Pictures/ride-a-fish/perf-r1-live-2026-12-06/`. Studio was handed to Wren for s1 afterwards. **Its File menu now
reads "Publish latest version"**, so don't publish while s1's streaming changes are in the place.

## 2026-12-06 · v94 published: the tank-fish perf work, and with it the Secret events (NULLROOM perf mission, Saki; Hugo's "publish changes when finished")

**Published 2026-12-06 00:18:27.574 UTC as place version 94** (Studio's log: "Publish succeeded for placeId
94178868733665", "Add publish notes to v94"). Published with File > Publish (not Publish As) from the cloud place opened in
Studio (launched `task:EditPlace+placeId:94178868733665`, edit version 72), so v94 = main at `99567fc8`. **Rollback: v54**
(2026-12-03 15:42:57 UTC), the last publish in this PC's Studio logs. Versions 55 to 93 are cloud saves; a publish from the
partner's PC would not show here.

**Checked before the publish:**
- `full_check.py place`: 172 of 172 script files the same bytes, 83 of 83 creature data, 2 of 2 map scripts; no `ZZ*`.
- 4,689 MeshParts, 4,680 of them hosted `rbxassetid://` (the other 9 are Studio's own CoreGui view cube), the same as v22 to v54.
- `tools/perf/census.luau` in Edit gave the same counts as Kuro's before census (`census-edit.json`), with 0 differences.
  So the bench's switches (Neon, emitters, shadows, lights) left nothing behind.
- `Products`, `PurchaseService` and `PackService` are unchanged since v54. No product was made or changed.
- `full_check.py all` passed every step except the known pen line, which expects a local mesh path; the place holds the
  hosted ids. No errors on the server or the client.
- The gate: o1's review passed. CPU went 26.5 → 18.8 ms a frame (−29 %) with the tanks behind the camera, with no change at
  the bench's own cameras, and the compare sheet showed no visible change.

**Live from v94, besides the perf work (`Config.Perf`):**
- **The Secret events are ON for everyone** (`Secrets.On` 1, still with draft `Every`, `Chance` and `Most` numbers), with
  the phone round and the news-line holds.
- Still known: on the phone the CAUGHT card sits over the land strip in layout 0.
- `ServerStorage.HandMapBackup` is still in the place, as in v54.

**Live smoke: v94 seen live, with no input.**
- **The first join was not v94.** Sober joined at 00:19:38 UTC, about 70 s after the publish, and landed on server
  `020ed74e`. It was the only public server, and it was already running before the publish, so it runs v54.
- **The v94 join:** at 00:38:57 UTC Sober joined server `02b5561b` (RCC started 00:38:00 UTC), picked by
  `gameInstanceId`.
- What was seen there:
  - the news line "SECRET! A Coral Dragon swims in CORAL REEF", which only v94 has;
  - the dock, the HUD, the stalls, the boards and the seahorses on the pens;
  - the offline-earnings window, left unclaimed (it stays owed).
- The client log has no script errors.
- Evidence: `~/Pictures/ride-a-fish/perf-live-2026-12-06/` (`v94-live-secret-news.png`, `v94-join-log.txt`,
  `studio-publish-log.txt`).
- Not checked live: fish in the tanks, client FPS, and the view cull's catch-up when turning to the tanks. The window covered
  the view, and Sober can't be driven here without taking over Hugo's real mouse.
- Players already on `020ed74e` stay on v54 until it empties, unless "Migrate to Latest Update" is used.

**Studio now:** in Edit on the cloud place, helpers removed, mouse Default, camera Fixed, menu closed. Its Rojo pane offers to
connect to `shared-qh` (Duck Hunters' project on port 34872): never press Connect there.

## 2026-12-03 · The dock's spawn put back in Hugo's place, not solid (place only, not saved)

- **What was wrong** (the user: "spawnpoint is messed up"): Hugo's open place (v54) had no `Dock.DockSpawn` and no
  `SpawnLocation` anywhere, so RideService found no dock spawn and every join stood in open sea at the origin, 3,000
  studs from the map. `hub_contract.luau` said only "no DockSpawn" (and "no station Index", known). Nothing renamed or
  moved was found. Who removed it isn't known.
- **Now, in the place:** `Workspace.ClaudeBlockout.Dock.DockSpawn` made again as the loader builds it: a plain Part,
  14 x 1 x 14 at (3000, 1, -88), facing the start strip, white, unseen. **CanCollide, CanTouch and CanQuery off and
  no shadow in the place itself** (the user: "make sure the spawnpoint object has no collisions"), not only at runtime.
  Made in Edit as one undo step.
- **Checked in Play:** no "no dock Spawn found" warning; the `Dock` attribute is set; a join stands on the hub floor
  inside the pad (feet 0.50, state Dock), the same after a respawn; the first plot handed out is the nearest. One server
  frame of a respawn is at the origin before the move onto the dock (there is no SpawnLocation): left as it is.
- **Not changed:** no code; `greybox.py` and `parts.json` already build it not solid.
- **Not saved.** The place, not `src/`, holds it: the user's next save or publish keeps it. If live v54 lacks it too,
  joins there land in open sea until that publish (not checked).

## 2026-12-03 · Secret events, the phone round: the news line held under anything covering it

A second pass on the phone (the advisor's list after the first push). **Code:** the news line now also waits while a new
land's plate (`Banners`' "NewLand"), a tame's words (`CaughtText`'s "Caught", or `Banners`' "Catch"), `Banners`' plain
"GreatDive" or "Miss" plates or a fail's words (`State.FadeText`) are up: found by name in the HUD from
`SecretController`, no UI file changed for it. A line held is dropped, not kept, and once the screen is clear the
Secrets still swimming are told again, once for each set of them (`SecretNews.holdWhile(check, onRelease)`: a second
argument); so the tamer sees their own Secret's "CAUGHT!" and the chat line, the others the news line. `UI/SecretNews` (the UI chat's
folder, mine) changed; no other UI file. **Tools:** `secret_check.py` `cmd tell ID` and `do page NAME`;
`tools/studio/phone/news_dock.sh`, `news_ride.sh` (mid-ride, one call a layout), `hide_windows.luau`.

**Checked** in Hugo's place by script: mid-ride in layouts 0 to 3 (Riding before, during and after each measure), one
line, no overlaps; at a tame "CAUGHT!" sat over the line (fixed: now held, and told again after); the new-land plate the
same; a Secret carried home and put in the tank; the Index opened; the console clean of our scripts; `tell` on a live
event fish: taken, gone, off the list, "Tamed" heard; three holds in a row with one Secret swimming: the line came on
twice (told, then told again once), not four times. One capture: `docs/attachments/secret-news-phone.jpg`. Synced, not
saved. **Not checked:** the plate and CAUGHT holds in layouts 1 to 3 (layout 0 only), a real Secret tame under the new
hold (the test rider's hop grabbed nearby fish), DockNotes (judged from its places in code: mid and low screen), the
fail-words hold (code only). **Live at the next publish:** `Secrets.On` is 1 (v54 has none of it).

**For the UI chat (found, not touched):** at any tame in layout 0 on the phone the "CAUGHT!" card (CaughtText look 3,
283 x 156 at the top left) sits over the land strip and the stat rows: "BEST 218 m" under "CAUGHT!", "224 m" under
"NEW!", 17 word clashes (`work/secret/tame2_L0.txt` on this PC).

## 2026-12-03 · Secret events: a land's Secret now and then, for the whole server, told on screen and in the chat

The user, through the game-code chat: "are the secret events in the game yet? id like to add those, and make sure the
mobile ui for it works". Rules, numbers and the checks in [secret events](design/secret-events.md).

**What's in:** every 300 s (`Config.Secrets.Every`; the first at 90 s) the last draw's Secrets leave and each land rolls
its `Chance`, at most `Most` 2 at once. A Secret is one fish for the server, held in its land (past the end, out of sight,
it comes round to the start). The first to tame it and keep it has it and everyone is told; with a full hold the tame
stops at 97% with "Full". The news is a line under the land strip and a line in the chat (old and new Roblox chat both);
the line waits for the lesson, the end-of-dive catch screen and the catch card. `Secrets.On` 0 turns it all off.

**Code:** new `Services/SecretService`, `Controllers/SecretController`, `UI/SecretNews`; `FishService.putSecret`,
`endSecret`, `takeSecret`, Secrets kept out of the strays, prey and the hunters' visit (that was a leak: The Devourer
could be sent on a visit); `Net.News`. **Changed for others:** `RideService.OnTamed` (one slot) is now
`RideService.onTamed(hook)` (any number) with `tellTamed` for checks: LessonService (the first-minutes chat's) uses it,
and `tools/studio/lesson_check.py`'s `tamed` verb calls `tellTamed`. `UI/SecretNews` is new in the UI chat's folder; no
existing UI file was touched.

**Checked** by script in Hugo's place (`tools/studio/secret_check.py`): all ten made in their lands, the draw, the loop,
the leaving, a tame kept and taken, the full hold, the release, the news on the HUD and in the legacy chat; on an
844 x 390 phone in layouts 0 to 3, dock and riding, one line, no overlaps, clear of Roblox's controls. **Not checked:** a
second player hearing it, a real phone. Synced into Hugo's place, not saved.

**For the user:** the draft numbers (`Every`, `Chance`, `Most`); Secrets earn 2 to 12.5 times their land's next best by
the existing income rule.

## 2026-12-03 · v54 published: fuse only within one size tier (NULLROOM publish-fuse, Ren; Hugo's "yes publish")

**Published 2026-12-03 15:42:57 UTC as place version 54** (Studio's log: "Publish succeeded for placeId 94178868733665",
"Add publish notes to v54"; the public game's `updated` is 15:42:56). Published from the cloud place opened in Studio
(File > Recent > Ride a Fish, edit version 51), with src = main at `ddd0fb5e`. Before the publish, `full_check.py place` found
167 of 167 script files with the same bytes, 83 of 83 creature data equal and 2 of 2 map scripts. The place has 4,689
MeshParts, the same as v27, and no `ZZ*`. The sync changed only `Config`, `Fuse`, `FusePanel` and `SandboxController`:
the place already held the rest of main, with the red-fish change one commit behind. v54 = main at `ddd0fb5e`. This PC's
Studio logs show v29 (2026-12-01 16:17 UTC) as their last publish before it. The user's 2026-12-02 ~18:47 publish was not
made here, and whether later commits went live through the partner's PC can't be seen from here (versions 30 to 53 are cloud
saves and that publish). So from v54 on, at the latest, the following are live. They were checked by script but not played by hand:
the seahorse lesson to the Coral Reef and its bar, the reef put wait, the red fish in a row times (`RedTimes`), text
outlines, the hub's invisible step, the pack icon, and the phone layout dial (at 0, so no change).

**The rule** (`6ca3605d`): `Config.Fuse.Below` 1. A fish more than one size from any already in is refused "Size", and the
panel says ONLY 1 SIZE APART. -1 lets any sizes mix again. Notes in [fusing](design/fusing.md).

**Checked:**
- Offline: `fuse_test` 174/0 and `panel_test` 102/0. `ddd0fb5e` adds the panel's words, both on a pick and on the server's
  `FuseDenied "Size"`. StyLua is clean, selene shows 0 errors, and luau-lsp gives the same 26 type errors as before the change.
- In Studio on the cloud place, a new `tools/studio/fuse_check.py all` went through the client's Action "Fuse" and passed 9/9:
  - Big + Big + Giant Gold fused. The Giant Gold kept its Key, Clownfish and Gold, became a Huge, and the two Bigs are gone.
  - Giant + Tiny + Tiny was refused "Size", and all three stayed in the tank.
  - There were no error lines on the server or the client, and saves were the mock (no `SaveReal`).
  - An earlier run with the keys in the tank's own order had Giant Gold + Giant + Big fuse to a Huge, and Big + Tiny + Tiny refused.
- `full_check.py all` passed every step but one: the seahorse, the sub trip, the dive, the fail and no errors. The one fail is
  the check's own: the pens line wants a local `ridefish/Trainer1/` mesh path, and the cloud place has the uploaded
  `rbxassetid://` meshes (all 8 pens at level 1 with 9 meshes).

**Not checked:** the panel's words seen on screen in Studio (offline only), a live join after the publish, and a phone.
`ServerStorage.HandMapBackup` (366 map props, no scripts; not ours) is in the place and so in v54. It is harmless on the
server, and the map side can take it out.
**Studio now:** open on the cloud place in Edit, helpers removed, mouse and camera reset. The old local
`ride-a-fish-map.rbxl` window was closed with Don't Save, and the file is unchanged (2026-11-25).

## 2026-12-02 · The phone layout: four variations behind one dial (nothing changes until the user picks)

The user, through the game-code chat: on a phone the UI overlaps, some of it is too big, and some sits under Roblox's own
phone buttons; "could we try variations". Measured on a phone drawn in Studio (844 x 390, an iPhone on its side) and
written up with a picture sheet in [phone layout](design/phone-layout.md).

**Found:** the dock windows run under Roblox's top bar (Index 23,400 px² over its buttons) and into the home bar; the HUD
never goes under scale 1, so on a phone it is about 1.4 times its laid-out size; the fish tags are big and can cover HOP;
the Shop / Index / sound buttons sit at the thumbstick's edge.

**What changed:** one dial, `Config.Phone.Layout`, phones only: 0 today (the default, so nothing shows), 1 smaller (the HUD
down to `HudMin` 0.8, tags `TagSize` 0.85, windows `WindowSize` 0.85), 2 clear (windows out of Roblox's top bar, the
notch and the home bar; tags kept out of HOP's corner, `HopClear`), 3 both. In "smaller" the coin and air rows stay
under the top bar and the Shop and Index buttons keep their size. Files: `Kit` (`phoneLayout`, `phoneSmaller`,
`phoneClear`, `safeInsets`, `windowArea`), `HudController`, `Tags`, `Shop` (every dock window's fit), `TankPanel`,
`StatRows`, `HubButtons`, `Config.Phone`. In Studio the workspace attribute `PhoneLayout` overrides the dial, and
`PanelPhone` now also scales the HUD (Studio only).

**Checked:** each layout shot and measured in Play by script (`tools/studio/phone/`, its README); HOP's box sits inside
the tags' clear corner while riding. StyLua and selene clean. Synced into Hugo's place in Edit, **not saved**.

**Not checked:** a real phone; the tank panel (it did not open in the test); layouts 1 to 3 at sizes but 844 x 390; a
tag actually lifted off HOP (none came near it in Studio's big window).

## 2026-12-02 · Red fish in a row: gentler, never instant (not published, not yet checked in Studio)

The user: chaining four or five fish too strong for them, "sometimes they hop on and almost instantly get eaten".
The cause was the 2026-11-22 rule as built: each red fish in a row gave 0.7 times the time of the one before, with no
floor, so the 4th and 5th gave 0.86 and 0.6 s.

**What changed** (`Config.Oxygen`): a new list, `RedTimes` { 2.1, 1.8, 1.5, 1.2, 1.0 }, the user's own times, read by
`Config.strainSeconds`, which the server, the ring and the shake already share. Red fish now give 2.5 (`StrainTime`),
2.1, 1.8, 1.5, 1.2, then 1.0 s for every one after. With the list empty, `RedShrink` (now 0.85) and a new `RedFloor`
(1.2) work as a formula, as first pushed in `0bba7bb`. Neither is in the N panel any more: a list can't be. The break-off (2/3 at once), `StrainTime` and the hop's lock are unchanged.

**What the model says** (`docs/design/progression.md`, "Red fish in a row"): the chain is now a feel, no longer a wall.
A rider who chains well reaches land 10 in about 22% of dives as a new player, about as before 2026-11-22; red fish are
still never tamed.

**Still to do:** a Studio check of told against real seconds (every fish red, ten landings, one landing with no
refill). Studio was the UI chat's at the time. This rides the same publish as the Coral Reef lesson, so that cohort
carries two gameplay changes.

## 2026-12-02 · The seahorse lesson on screen: the bar and the goal note (not published)

The UI for the entry below, cut by the user to two pieces ("Yes, just those two"). The reef marker in the water and the
ReefBonus note are left out on the user's word. Client only; the funnel and `LessonController` are untouched.

**What's new:**
- **The bar.** `UI/LessonBar` with `Controllers/LessonBarController`.
  - When: while the player's `Lesson` is "Train" (and `Config.Lesson.TrainToGoal` is on).
  - Where: over their own seahorse, just under its TRAIN name (the plot's `TrainerSpot` "Sign").
  - What: the goal fish's picture (`Config.Lesson.Goal`, the Lionfish), "Coral Reef: 300 / 613" (max Oxygen against
    `Config.lessonGoal()`) and a cyan fill. The number stops at the goal and the fill at 97% until the server ends the
    step.
  - At the goal: it fills, goes green, punches, and goes 1.6 s later. Ended short of the goal, it just goes.
  - Placement: it is a ScreenGui frame placed each frame, as the fish tags are. A BillboardGui made on the client drew
    nothing in Studio again (in PlayerGui and in the workspace).
  - Edges: it stays below the land strip and its BEST line (top at least 128 HUD points), keeps 8 points in from the
    sides, and hides only behind the camera or past 160 studs.
- **The goal moment.** On `Net.Ride` "LessonGoal", the dock's green note (`DockNotes.note`, as the first deposit's bonus):
  "GOAL REACHED!" / "You can hold Coral Reef fish now!".

**Checked in Play** (Hugo's place, `lesson_check.py` plus probes, numbers only):
- During Dive, nothing is built.
- After a real deposit: Train, "100 / 613", own plot, picture drawn.
- Riding to the goal in the server's real order: the bar went green and the note showed.
- Fakes:
  - 612.9 shows "612 / 613" with the fill at 0.97.
  - Leaving Train short hides the bar.
  - A player already that strong goes straight to Again: no bar and no note.
  - Reaching the goal by attributes: the bar holds 1.6 s, then goes.
- Scripted camera:
  - Point above the screen: held at the floor.
  - Point off the right: held at the edge.
  - Point behind the camera: hidden.
- Riding at the default camera, the bar sits at the floor, centred.
- Not checked on a phone screen. The scale is DockNotes' rule (720p points, 0.6–1.5).

**For the next one:**
- Training is quick. In this Studio check (no aura, the place's seahorse level), 100 → 424 took about 4 s and then about
  48 Oxygen/s, so riding is a few seconds. The bar is mostly seen walking up to the seahorse.
- From some views it overlaps a fish's name tag, and it draws through the tank glass while the TRAIN name is cut by the
  roof. Left as is: for a lesson step it works as a beacon.
- Synced into Hugo's place, not saved or published. The user publishes by hand.

## 2026-12-02 · The seahorse lesson goes on to the Coral Reef (not published)

On the user's "Yes, send it" in the analytics chat (Decisions). This is the server side. The bar, the goal moment, the reef
marker and the reward note are with the UI chat.

**What changed** (`LessonService`, dials in `Config.Lesson`):
- `TrainToGoal` 1: the seahorse step ("Train") lasts until max Oxygen reaches `Config.lessonGoal()` (613). Getting off
  early no longer ends it. At the goal the step becomes "Again" and the server fires `Net.Ride` "LessonGoal", 613 (only
  when the goal is reached on the seahorse; a player already that strong goes straight to "Again" with no signal).
- `AfterMost` 3: "Again" lasts through up to three dives and ends at the first Coral Reef fish made theirs. Before, it
  ended on the next dive. The dock line for "Again" now reads "*DIVE* TO THE CORAL REEF" (`LessonController`).
- `ReefPut` 2 (`ReefBefore` 30, `ReefAhead` 70): the first time they come within 30 studs of land 2 in those steps, two
  reef fish they can hold are put 70 studs ahead of them. If they can't hold one yet, the put waits for a visit when they can.
- `ReefBonus` 0: coins for the first reef fish, once an account, with `Net.Ride` "ReefBonus". A draft, off: 250 proposed,
  the user's call. Accounts that already had a tank fish, or had finished the lesson, never get it. Nor does a player who
  deposits, leaves and comes back mid-lesson (the lesson doesn't carry over a visit either): fix that before the dial goes on.
- Funnel steps 7 and 9 count as before.

**Checked in Play** (Hugo's place, `tools/studio/lesson_check.py`; new verbs `land N` and `toland N,short`):
- after the deposit, Train; off the seahorse at 150, still Train;
- at 650, Again and LessonGoal 613;
- a dive at Again keeps the lesson and counts step 8;
- within 30 studs of land 2, a Parrotfish and an Angelfish put ahead;
- a reef tame counts step 9, ends the lesson and the tips start;
- the reward (set to 250 for the test with the `cfg` verb; the place's Config says 0) is paid and signalled.

The reef tame was the `tamed` test verb after a jump to land 2, not a played tame.

**The dive to the reef is computed, not played** (the scripted rider can't hop): land 2 starts 1,217 studs down the
stream and land 1's plain fish average about 68 studs/s, so about 18 s riding, about 20 s with hops. The air for it, from
Config: `Oxygen.Refill` 1 gives every new fish the whole meter, and at 613 a land 1 fish lasts about 8 s, so the dive is
two or three fish; a reef fish then lasts 5.4 to 5.6 s against a 2.1 s tame. (The scripted rider drowned at s 450 to 720
because it stayed on one fish: 8 s at 68 studs/s.)

**Hugo's place:** synced, not saved. The next publish ships this, the hub step and pack icon fixes (`c70efb0`) and the UI
chat's outline fixes. Write the publish time here when it goes out.

## 2026-12-02 · Text outlines: dimmed words no longer keep a solid dark ring (not published)

The user's report: outlines on text sometimes look wrong, "not overlaid right", with artifacts.

**What was wrong.** Three places dimmed a word's letters but left its outline solid. A UIStroke keeps its own
Transparency, so the faint letters get a dark ring that shows through them and reads as a smudge or a hollow word.
Reproduced on a test card in Play (`work/outline/bench.png`).

**Fixed** with a new `Kit.fadeText(label, t)`, which sets the letters and their outline together:
- **the land strip's locked numbers**, 2 to 10 at the top of the screen (`LandStrip`), seen by every player at every spawn;
- **the HOP button when it is off** (`HopButton`);
- **a fish tag's name when the fish is too strong**, in the tag looks that dim it (`Tags`).

**Checked by a new audit, `tools/studio/outline_check.py <studio id> [bench]`.** It plays, walks the 481 outlined labels
in PlayerGui **at spawn**, reads the console, then stops and resets the mouse and camera. After the fix it found:
- no label with two outlines, and no old TextStroke under a UIStroke;
- no outline more solid than its letters;
- no outline cut by a clipping frame among the labels on screen at spawn (the hub HUD).

The dive tags, the catch card, the dive screen, the banners and the pop-up words don't exist at spawn, so the audit
didn't see them. Its console showed only a Studio plugin's (PoseLab) and an asset id's warnings, none from our scripts.

**Facts the Roblox docs left open,** settled on the test card (`work/outline/bench.png`, pixels counted):
- a UIScale shrinks the outline with the letters;
- a CanvasGroup did not cut an outline at its edge (3 dark columns outside it, the same as a free word);
- **a ClipsDescendants frame does cut it** (1 column against 4).

So text that touches the edge of a clipping frame loses its outline on that side. The audit's CUT flag looks for this.

The dock's upgrade and plot signs are shrink-to-fit with a fixed 4.5 px outline. They were measured at full size
(letters 40 to 54 px high), so the outline holds.

Two mixed-size rich-text labels were read and left as they are, one outline thickness for two letter sizes:
`DepositCard`'s first-catch badge (16 and 32) and `TankPanel`'s "In Your Hands" heading (22 and 16).

The four scripts were pushed into Hugo's place (id eb135c38) in Edit and **not saved**. Not played by hand, not seen on a
phone. **Nothing found explains outlines "disappearing";** the user is asked which screen it was on.

**Not covered** (game-code's files, follow-ups):
- `TankRideController`'s "TO GET OFF" hint uses the old TextStroke, not our UIStroke style.
- `SubController`'s pop-up words are shrink-to-fit with a fixed 3 px outline under a UIScale.

Both are made at runtime, so the boot audit never saw them.

## 2026-12-02 · The hub's invisible step gone, the pack icon stays in its corner; a publish noted

**Published:** the user published Hugo's place (94178868733665) just before 18:47 UTC on 2026-12-02 (they said so then).
It holds main through `a64ebf7`: the shorter end of a dive, the deposit lesson's equip guard (`c4d3504`, which v27 lacked)
and everything since v27. The version number is in the place's version history; it wasn't read here. (For the analytics
chat's split.)

After that publish, not yet published:
- **The invisible step in the hub** (the user: "an invisible block that players are stepping on in the hub"). It was
  `Dock.DockSpawn`, the spawn's mark: 14 by 14, unseen, solid, and its top at 1.50 with the hub's floor at 0.50. So
  everyone stepped up a stud onto nothing round the spawn. RideService now makes it not solid at the start
  (CanCollide, CanTouch, CanQuery off), in every place. `greybox.py` and `parts.json` build it not solid, so a reload
  keeps the fix. Checked in Play: the pad isn't solid and the player stands on the floor (feet at 0.50). The
  TrainerPad in each plot is the solid top of the seahorse's stand you can see, and stays.
- **The pack icon stays in its corner** (the user: it "shifts over towards the middle while they're playing or at the
  start"). It stepped 200 px left for Roblox's player list whenever a second player joined or left, or the input
  switched between touch and mouse. `Config.Packs.IconDodge` 0 now (1: as before). This touches `UI/PackIcon.luau`, a
  UI chat file. Checked in Play: the icon sits at {1, -34}, {0, 72}.
- The text outlines' glitches went to the UI chat, on the user's word; that chat pushes its own fix.

Synced into Hugo's place in Edit. Not saved: the next Alt+P publishes it.

## 2026-12-02 · The end of a dive is about half as long, the deposit card straight after

The user: "We need the initial UI that pops up to be quite a lot shorter, maybe about half the time, and then the next
UI pops up." New `Config.DiveEnd`:
- `Pace` 1.4: the GREAT DIVE screen (DiveScreen through `CatchShow.play`) plays 1.4 times as fast: its moves, the fish
  dropping in, the count. `CatchShow.Pace`, set by `Banners.greatDive`; the skip, the stay and the walk-off close
  are kept in real seconds.
- `Stay` 0.5 (was `GREAT_STAY` 2 in Banners): seconds it stays once all is in its place before fading by itself.
- `CardAfter` 0.2 (was `SETTLE` 0.6 in DepositController): seconds the dock is clear before the deposit card comes.
- On paper, with one fish: the screen was up about 4.4 s and the card came about 0.7 s after; now about 2.3 s and
  0.3 s. `Pace` 1, `Stay` 2, `CardAfter` 0.6 put it back as it was.
- Touches the UI chat's `Banners`, `CatchShow` (the play loop's clock only) and a comment in `DiveScreen`.
- **Checked in Studio by script** (Hugo's place, a real dive home with fish; `lesson_check.py do detime watch|read`): old numbers, screen 4.82 and 4.41 s, card 0.67 and 0.64 s after; new, screen 1.52 and 1.89 s, card 0.22 and 0.30 s after: 5.0 to 5.5 s down to 1.7 to 2.2 s, a little under half. Synced into Hugo's place and saved (version 34); publishing is the user's. Not played by hand.

## 2026-12-01 · Aim for fish behind and under you; the sounds vary (not published)

Code on main, not live yet. Checked by script in Studio (land 1, hands off, one hop per catch); **not played by hand,
and nobody has heard the sounds.**

**The aim rule** (the user: "if you arent aimed at a fish in front of you and youre running out of time, it should be
easier to drown. you shouldnt just hook onto a fish behind you or directly below you unless your more aimed at it,
slightly more difficult for normal situations but much less forgiving for fish behind or under you"). `Lock.AimBehind`
1 (0 = as before), `UnderAngle` 55, `UnderAim` 35, `UnderBody` 0.5, `AimPress` 1:
- the last chance no longer takes fish all round (the dive's own hop still does);
- the fish you just left is taken back only in front of the view or beside it, and a fish under you only while the
  camera aims at it; a press is held to the same;
- a locked fish that slides round behind you keeps the lock only while it is under you or aimed at, and the lock's
  0.6 s leeway (`Linger`) no longer holds one that has gone behind you unaimed.
- **Fixed on the way:** the first build's check on the fish you just left used an if-expression, which keeps only
  lineScore's first value: the place was always "in front", so that part of the rule did nothing. Every count made
  before the fix (including "14 of 14 still land") measured the rule without it and is void.

**Checked (hops that started on a fish; counts are small):**
- After the fix, at `UnderAim` 20: at rest 6 of 13 landed (the rest drowned: the resting hop camera has the fish you
  just left 21 to 34 degrees off its aim, right on the edge); with the view turned 90 degrees aside, 4 of 6 landed and
  none were hooks behind you (before: 4 of 9 hooks were 120 to 170 degrees behind).
- At `UnderAim` 35 (shipped): hands off at rest 12 of 12 landed (reels 1.67 to 2.05 s); with the view turned aside 5 of 6 landed, one drowned, none taken behind. At 20, rest landed only 6 of 13 (the resting view has the fish you left 21 to 34 degrees off), hence 35.

**The sounds** (the user: "we need a satisfyting sound for catching a fish, and there needs to be variations. The sound
design for clicking stuff also needs variations", then "make variations via code"): all made in code from the sounds
the game already had, nothing new loaded (`SoundController`, `Config.Sounds`):
- the hook's touch on a fish (read as "catching"): a low thump, the splash and a two-note bubble, each moved a little
  every time; the bubble rises a note for each fish more in the dive (up to 6). `HookOn` 0 brings back the old splash
  and the long hook's thud;
- every moment's speed and loudness move a little (`Jitter` 0.04, `JitterVolume` 0.12); the chimes only in whole notes;
- clicks: one of four notes a press, never the same twice running, all above the low warnings on the same bubble;
- the tame chime: a softer second note from three; a great catch climbs the other two.
- Sounds checked by script in Play, **not heard by anyone**: each landing made one thump, one splash and two bloops; two landings differed (thump speed 0.53 and 0.49, second bloop 1.60 and 1.43); eight clicks went 1.01 1.27 1.13 1.51 1.28 1.00 1.50 1.14, never the same note twice running; a catch made two notes, the second a different note each time (1.26, 1.50, 1.59); no script errors in the console.

**Dials:** all in the sandbox panel (N). **Test tools:** `work/divefish.luau` no longer dives onto a fish in a tank;
`lesson_check.py do sounds watch|read|clicks|catch <id>`.

**Open:** the user saw "the bug ... that makes you swim" during the checks: unidentified (the test's dive misses a
fish about a third of the time, tank fish or not; whether that is the user's bug is not known).

## 2026-12-01 · The hook, round 2: less turn, less follow, the camera moves (not published)

Code on main, not live yet. The user, after playing round 1 (below): "the player character turns too much, not enough
cinematic camera movement on the player side, and the player still gets locked onto fish and follows their speed way
too much". Checked by script in Studio; **not played by hand**.

**What changed:**
- **Less turn:** in the hop, A and D point the body 25 degrees off the camera's look, not the ride's 90
  (`Jump.AirKeyAngle`; the ride, the pop's dive and a sling keep `Ride.KeyAngle`).
- **Less follow:** `Jump.Hover` 1 -> 0.35: the glide takes about a third of the locked fish's pace and track, the rest
  is the hop's own. The drift from A and D no longer shrinks with the hover. **The cost:** fish slide back under you
  again (what `Hover` 1 fixed in feel reviews 1 and 3), and the pull-in has further to go.
- **"Cinematic camera" read as the camera answering the keys:** with A or D in the glide the view banks 6 degrees into
  the drift and swings 5 studs out to the other side, on a 0.4 s spring, back to level at the touch
  (`Jump.AirCamRoll`, `AirCamSwing`, `AirCamTime`; `State.CamAirRoll`, `CamAirSide`). The FOV from round 1 is as it was.

**Dials:** `Hover`, `AirKeyAngle`, `AirCamRoll` and `AirCamSwing` are in the sandbox's panel (N). Back to round 1: `Hover` 1, `AirKeyAngle` 90,
`AirCamRoll` and `AirCamSwing` 0.

**Checked (Studio, land 1, about 15 fps, four Plays, one hop per run; hops whose dive missed its fish left out):**
- Hands off, every hop landed: 14 of 14 at `Hover` 0.35, 10 of 10 at 1.
- The follow, by the dial's ends (late in the glide, hands off, the rider's pace across the water against the locked
  fish's, frames where the lock changed fish left out): at `Hover` 1 the rider keeps the fish's pace (20 against 18,
  1 against 2, 2 against 2, once 4 against 16); at 0 it falls well behind (5 against 11, 3 against 16, 16 against 35).
  0.35 sits between; it was not measured on its own. (A first count, "sideways off the fish, about 8 studs against 2",
  in commit e068f51 was wrong: the median was about 4, and the big values were the lock changing fish, not drift.)
- **Every hands-off glide lasts about 1.7 s:** that is the hook throwing you at `SlingBy` (1.7 s, the reference's
  airtime), whatever the gap. If it still feels locked, that is the next lever.
- A and D held: 5 of 5 landed; the body's turn off the camera tops at 25 degrees (round 1's dial was 90; not measured then); the bank -6 with D,
  +6 with A; the swing 5 studs; both back to 0 (0.1 stud) half a second after the touch; sideways travel 22 to 84 studs,
  as in round 1.
- **Not checked:** by hand (the feel is the point), on a phone, deeper lands' faster fish, two players.

**Files:** `JumpController`, `RideController` (`steer` takes the key angle; the camera's arm and roll add the new
shares), `Lib/State`, `Config`, `SandboxController`; `lesson_check.py`'s airlog reports turn, bank, swing and follow.

## 2026-12-01 · The hook: free in the air, and the view by the keys (not published)

Code on main, not live yet: publish to get it in the game. The user: "the player doesnt lock onto a fish as strong, they
should have more freedom in the air, and the camera should have a cinematic esque fov changes with directional keys in
the air, not too strong, low-medium strength". Checked by script in Studio; **not played by hand**, and a feel change
needs that.

**Why it felt locked:** in the glide the hop takes the locked fish's pace and track (`Jump.Hover` 1, with the closing,
`HoverClose`). A and D turned the body and stepped the lock, and the rider then went wherever the newly locked fish
went: moved, but only by following a fish, never where the player steered.

**What changed:**
- **Free in the air:** A and D (or the phone's stick) now carry the rider to the camera's left or right on top of the
  hover, up to 35 studs a second, easing in and out. Only as much as the hover holds you, so the pop, a glide with no fish
  locked and the dive's own hop steer as before. **No key, no change.** The lock's rules and the hands-off grabs are as
  they were; A and D still step the lock too. The server checks the hook's reach from where you are, so a drift can't be
  refused for itself, and the client's reach doesn't grow from it.
- **The view by the keys in the glide:** W widens it 4 degrees, S narrows it 3, A or D widen it 2, never more than 5 in
  all, on a 0.3 s spring. Its own share of the view (`State.FovAir`), so slow-mo, the pull-in's zoom and the landing's
  snap are as they were; what is left at the touch goes into the snap. W and S move nothing. Phones get it from the stick.

**Dials (`Config.Jump`):** `AirSide` (0: off), `AirSideEase`; `AirFovAhead`, `AirFovBack`, `AirFovSide` (0: none),
`AirFovMost`, `AirFovTime`. `AirSide` and the three `AirFov` sizes are in the sandbox's panel (N). **Untouched, the next
levers if it still feels locked:** `Hover` (how much of the fish's pace the glide takes, hands off too) and the lock's
stepping on A and D (`Lock.StepEvery`; not stepping it while drifting would be new code).

**Files:** `JumpController` (the drift in the glide's steps, `airFov` beside the slow-mo, the touch), `RideController`
(`moveAhead`, the view's sum, `testKeys` for Studio checks only), `Lib/State` (`FovAir`), `Config`, `SandboxController` (the panel).
`tools/studio/lesson_check.py`: `do keys x,ahead|off`, `do airlog`, `do airhop x,ahead|off` (hold keys, hop at once,
measure the glide: sideways travel, the view's share, in workspace `LCAir` on the client).

**Checked (Studio, land 1, about 15 fps, two Plays, one hop per run):** 13 hops, every one landed (one dive from the
dock missed its fish before any hop), no errors or warnings. With the drift on, 9 hops held A, D or W with D: all
landed. The drift reaches the rider: D held went 26 studs left with `AirSide` 0 and 68 right with 150, but the sideways
travel of a single hop swings by 50 studs either way with where the lock leads, so how much 35 adds was not measured
cleanly. The view's share: W +4, S -3, W with D held to 5, A or D +2, none with no key, 0 half a second after every
landing. The lane's edge holds the drift (`Course.clearMove`). **Not checked:** by hand, on a phone (the stick's
forward and back never ran: the test keys stand in for the keyboard), deeper lands' faster fish, two players.

## 2026-12-01 · The deposit card (not published)

Code on main, not live yet: publish to get it in the game. The funnel's weakest step, the first deposit (61%):
[funnel](design/funnel-2026-12-01.md), section 1, the user's pick. Every piece has a dial in `Config.Deposit`.

**What a player sees:**
- **The card:** home from a dive with fish in their hands, a card comes up once the dock is clear (after the end-of-dive
  screen). It shows YOUR CATCH!, the fish in a row each with its +$/s (tiles sized by count, one big down to seven
  small), "Fish in your hands earn nothing!", YOUR TANK WILL EARN with the total big, and one beating PUT IN TANK.
- **The press:** it works from anywhere on the dock. The camera turns to the tank as before, and the gain flies to the
  "+$/s" beside the coins.
- **Choices kept:** the X keeps the fish in hand. The tank's popup still works as before.
- **When it doesn't show:** with a full tank (the fish would only be stored) or with no plot.
- **First catch bonus:** a new player's first deposit pays +$100 (the first aura's price), once an account.
  - A gold sticker on the card says so. The coins fly to the coin counter, and a green note reads "FIRST CATCH BONUS!
    +$100", with no direction: the lesson points at the seahorse next, the user's choice ("Seahorse (as now)").
  - It is kept in the save as LessonService's `Bonus`. It is also set at join for anyone with tank fish or a finished
    lesson, so existing players never get it.

**Dials (`Config.Deposit`):**
- `Card`: 0 for no card.
- `CardMost`: the most times it shows itself in a session (0 for no limit).
- `Anywhere`: 0 for only near one's own tank.
- `FirstBonus`: 0 for none.

**Files:**
- New: `src/client/UI/DepositCard.luau` and `src/client/Controllers/DepositController.luau`. For the UI chat: these
  are new files, not yours.
- `UI/StatRows.luau`: only `StatRows.labels()` was added (the coins and income labels, for the flight).
- Server: Action "Deposit" in `AquariumService` (`placeAll` now returns its count); the bonus in `LessonService`.
- `tools/studio/lesson_check.py`: `do card [open|shut|press]`, `do cfg S.K=v`, `cmd cfg S.K=v`, `cmd bonus`.

**Checked in Studio by script** (not played by hand, not on a real phone):
- It opens once after a dive with fish in hand, both after `cmd home` and after the game took the player home
  itself. That it opens after the end-of-dive screen is read from code, not measured.
- The total matches the income rise: 5 fish gave +10.05/s on the card and on the server.
- +100 is paid in one jump, and not again on the second deposit. The flag is set in LessonService's dump, which the
  save keeps whole (`SaveParts`, part "Lesson"); the real save can't run in Studio.
- `Card` 0: no card. `Anywhere` 0: refused 174 studs away, works at the tank.
- A full tank: tiles say STORED and the card says STORE n. It doesn't open by itself.
- Phone layout (844x390, `PanelPhone`): the button is 54 px high, the window fits, every label fits.
- Both flights land on their labels.
- No errors.

**Not verified:** a real tap on PUT IN TANK (the script calls `DepositCard.press()`), the payoff watched in motion,
the real save, a real phone, hand play. It shows after every dive with fish that would earn (`CardMost` 0).

**Studio lesson:** `AbsolutePosition` is counted from under the top bar in every ScreenGui. To place something there in
an `IgnoreGuiInset` screen, subtract that screen's own `AbsolutePosition`, which is (0, -58) in Studio.

## 2026-12-01 · Bug, lag and phone hunt (not published)

Code on main, not live yet: publish to get it in the game. The behaviour changes have the Config dials named below
(0 puts the old way back). The pcalls, the phone test, the touch rooms and the filter rebuilds have none.

**Ride (no more kicks for nothing):**
- A miss within `Jump.RefuseForgive` (1.5 s) of a refused landing or a given-up grab floats the rider (state Free) instead
  of drowning them (`RideService.miss`, `RefusedAt`).
  Only after a server-reserved grab or landing failed: a plain miss with no fish hooked still drowns. Not triggered in a
  Play.
- Each rider's tick, each sub trip step and the lesson loop run in a `pcall`: one bad tick warns instead of stopping
  everyone's loop.
- Checked in Studio: a body dropped into the water from the dock goes Dock -> Jumping -> Free/Riding by itself.

**Deposit lesson:** while the lesson says "Deposit", the catch can't be made the ride fish (`Lesson.HoldCatch`). RIDE FISH
used to empty the hands and leave the lesson saying "dive in", a dead end.

**Phones** (`PhoneController.isPhone` = touch and not keyboard plus mouse):
- Wild fish animate within `Phone.AnimFar` 260 / `AnimNear` 90 studs (450/150 on PC); tank fish only within
  `Phone.TankSee` 160 and not behind the camera; variant sparkles at `Phone.Sparkles` 0.5 of their rate.
- Bigger touch rooms round the lesson SKIP and the stat + buttons; a tap through a dock window's dim no longer opens the
  tank behind it.
- Client: ground-ray filters rebuilt 4 times a second, not every frame.

**Server lag:**
- `Spawn.WakeNear` 0.5: the `WakeMost` limit only holds back fish in the far half of the wake ring, so the sea round a
  player is never left empty after a sub arrival or a fast dive.
- `Props.WildNear` 300: a big wild fish breaks a prop only with a player within 300 studs (the rebuild radius).
  Farther off, every break and rebuild went to every client unseen.
- `Herd.GiveSweep` 1: giving way sorts the fish down the stream and looks only within reach. The pushes are the same,
  with far fewer pairs.

**Correction to the entry below:** game passes are granted on Roblox's purchase signal again, as Roblox's guide does.
The `UserOwnsGamePassAsync` re-check could read a cached "no" right after buying (4b366ff).

**Funnel:** proposals for the deposit, Coral Reef and dock drop-offs in
[funnel-2026-12-01](design/funnel-2026-12-01.md). Nothing in it is built.

Checked: StyLua, selene, Studio play with the lesson on and pretend-touch. No errors from our scripts. The money fixes
were not exercised; no real phone was tried.

Still open from the server search (not built, bigger changes): far fish steered every Nth frame; save snapshots cached;
`PurchaseService` asks for product info and saves on every prompt open/cancel (a gap between asks); `Endless` held models
never released; `MaxOxygen` sent with every Oxygen; the crash filter rebuilt every 0.1 s.

## 2026-12-01 · Lag and money-bug fixes (not published)

Code on main, not live yet: publish to get it in the game.

**Lag** (from a full search of the server and client loops):
- `FishService`: a parked fish only goes once it is `Spawn.ParkSlack` (100) studs past the wake radius, so fish no longer
  wake and park over and over at the edge (each wake re-sends the whole model). At most `Spawn.WakeMost` (10) fish wake
  per top-up.
- Fish swim updates replicate less: `Pace.SendEvery` 0.5 -> 1 s, `Pace.SendTurn` 0.017 -> 0.035.
- Phones: `Phone.Wakes = 0` turns off the Wake trail on wild fish.

**Money bugs:**
- Robux upgrade receipt: only the level it was bought for goes up. A late or repeated receipt pays that level's cash
  price instead of giving a free extra level (`PurchaseService.giveUpgrade`).
- Game passes: ~~checked with `UserOwnsGamePassAsync`~~ reverted, see the entry above.
- Once-packs: a held prompt with no end time is no longer restored on rejoin, where it blocked that pack for good. A
  late receipt is still given.
- Offline Claim x3: a hold whose time ran out no longer blocks Redeem. A late receipt for it becomes a credit.

Checked: StyLua, selene (0 errors), a Studio play on this PC with no errors from our scripts. Studio warns of an
infinite wait on `Shared:WaitForChild("Pose")`. Nothing in `src/` or any branch asks for Pose, so the call is in
something in the place itself.

Still open from the lag search: every fish is steered every frame on the server; giveWay is O(n^2); the client
animates every joint; Endless stretch models are never released; tags move every frame; `Lock.pick` scans at 20 Hz.

## 2026-12-01 · v27 published and verified live

Published the existing Ride a Fish start place `94178868733665` in universe `10778557502` at 10:18:34 UTC.
Studio confirmed v27 and repeated that version on a second publish at 10:19:22 UTC. The deployed source matches
`1f1b909d` (the same `src/` tree as `09ddeb97`). The update includes recovery after death, clipping fixes, skippable
dock lessons and wider pen click/tap targets.

The update was applied to the signed-in cloud place opened at edit version 26. Readback found 246 game modules
and scripts, including all 83 creature modules checked by data equivalence, plus the two existing map scripts.
No temporary QA scripts were present. All 4,689 MeshParts matched the pre-sync map fingerprint.

A public desktop client joined after the publish and showed the new Sell Fish lesson with its guidance and Skip action.
The aura shop loaded its item icons. Clicking the owned aquarium fence opened the inventory. The avatar respawned
on the dock and walked normally. The client logged an avatar wrap-deformer warning, while the avatar rendered and
moved in the smoke test. The [live evidence](attachments/2026-12-01-v27-live.jpg) complements the
[Studio and offline QA](playtests/2026-12-01-playtest.md). The live smoke used one desktop client. Phone coverage
comes from earlier Studio tests. No real purchase was made during verification.

## 2026-12-01, release QA done, NOT published yet: Studio is signed out (NULLROOM release, Kip)
**Not published. Live is still v22 (`35898a49`).** The code to publish is main's `src/` as of `d3808ddc`: a360efc3 (Toma's
playtest, [note](playtests/2026-12-01-playtest.md)) plus one fix of mine, `UI/LessonTip`. The lesson card now sits under the
land strip's bottom edge and keeps left of the Starter Pack icon when RideHud shows them. With the HUD up at 1983x1026, the card moved from y 13 to y 43 (the strip's numbers end at 18), and its right end
moved from 1808 to 1685, so all 9 "overlaps none" cases pass (Toma's run failed all 9). In that full run, 65 passed and 2
failed, both from the check: "Aura not offered a coin short" read the state before LessonService's 0.5 s re-offer, now
`time.sleep(1.2)` in the check; and "Sub window (touch): ring", a timing flake that also failed in Toma's first run and passed
in his second. The rerun after the timing fix was cut short when Studio restarted, so it is not counted.
- **Offline on main (`c71d9337`, same src apart from LessonTip):** StyLua clean, selene 0 errors / 7 warnings (the baseline), Rojo
  build OK, all 18 lune suites pass, boards place 13, pen hit 21.
- **Trainer x2** is Hugo's Double Oxygen pass (`PackService.oxygenMult`), which the game pays correctly. The seahorse sign
  (`UI/UpgradeSign`) shows level x aura without the pass or the server boost, as it already did live. Left as it is.
- **The blocker:** Studio relaunched on the cloud place (`roblox-studio:1+launchmode:edit+task:EditPlace+placeId:94178868733665
  +universeId:10778557502` through Vinegar) and showed the sign-in dialog. Its WebView2 crashed ("Embedded Web Browser fail
  to load"). Hugo must sign in. Then: run `rojo serve` and Connect, or push all of src; compare script sums (the build has 246,
  the place has those plus `Dock/HubLife` and `Surface/WaterLook`); confirm there are no `ZZ*`; Alt+P; read "Add publish notes
  to vN" in the log; do a live smoke test (pen click, aura stall icons, the lesson card).
- **Ready to publish (no Studio sync needed):** `~/Documents/RideAFish/ride-a-fish-release-2026-12-01.rbxl` is the 18:26
  packs release file (it matched v22's tree, 174,771 instances and 4,680 MeshParts outside the code) with its three code
  folders swapped by lune for a Rojo build of `1f1b909d` (src = `d3808ddc`). Its 248 scripts are the build's 246, the same bytes,
  plus `Dock/HubLife` and `Surface/WaterLook`; it has no `ZZ*`. Offline on `1f1b909d`: StyLua, selene (7, the baseline) and all 18 lune suites
  pass. Once Studio is signed in, open this file and publish to the existing place with File > Publish to Roblox As > Ride a Fish
  (as on 2026-11-29 16:18). Studio's log then says "Publish succeeded for placeId 94178868733665" and the new version number.
- **The sign-in:** a local-file launch at 01:41 UTC still signed in by itself (no dialog). Every launch since the cloud-place
  URI launch at 01:41:46 shows the dialog, local files too, and its embedded page never loads under Wine. Hugo signs in by hand.
- Toma's creature-data gap was only in the local map file. The packs release file has all 83 creature modules.

## 2026-11-30, analytics events in the game code (`1ddad17`, `185d812`; Analytics chat, game-code and UI chats agreed)
New `Services/Analytics.luau` and one-line hooks in AquariumService, TrainService, AuraService, SubService, IndexService,
OfflineService, RideService, BestService, PurchaseService and `UI/ShopScreen`, behind `Config.Analytics.On` (1). They send
coins and Oxygen in and out, fails by land, the deepest land, shop opens, and the first sale and purchase to Roblox's
AnalyticsService (list and limits: [analytics](design/analytics.md)). In Studio they only print `[Analytics]`; Roblox
counts them only after the next publish with this in. StyLua, selene (7, the baseline) and the Rojo build pass.
- **Hugo, after you pull: run the lune offline checks** (`tools/offline`, `tools/fuse`, `tools/robux`, `tools/index`,
  `tools/boards`). They were not run: lune is not on the user's PC. Analytics looks up AnalyticsService and its Enums only
  inside a pcall, so a stand-in `game` should not trip, but that is unchecked.
- **Not seen in play yet:** the Studio check ran in a place that was not Ride a Fish. Every service loaded clean and direct
  calls printed, but no hook fired in a real dive, sale, purchase or fail. Next Studio turn in the real place: dive, sell,
  train a minute, fail once, open the Shop, and read the `[Analytics]` lines (the minute flush of income and training too).
- Reading the numbers needs Hugo's Open Cloud key (`universe.analytics:read`); steps in the note.

## 2026-11-29, the phone RIDE FISH / HOP OFF button is live (publish, NULLROOM publish-mobi, Hugo's OK)
**Published 2026-11-29 21:48:09.78 UTC as place version 22, live = `35898a49`.** Studio's log has "Publish succeeded for
placeId 94178868733665" and "Add publish notes to v22". Built on the cloud place open in Studio. Before the publish, its 245
scripts matched the 18:26 packs release (`ride-a-fish-release-2026-11-29-packs.rbxl`) except for `EquipController`,
`HudController` and the new `UI.RideButton`, all three byte-for-byte equal to main. The service trees and attributes matched,
and there are 4,680 hosted meshes, as before. So the map, the meshes, the four packs and the Q dismount are the packs release
unchanged. Rollback: v17 (18:26) in the place's version history.
**Base for the next publish:** the cloud place open in Studio (script sums equal to v22, no `ZZ*` helpers). Its newest cloud
save, 22:12:06 UTC, is from after my last clean-up. Before publishing from a fresh open, check that no `ZZ*` scripts are in
ServerScriptService or StarterPlayerScripts.
- **The public update time is no proof here.** `games.roblox.com` / Open Cloud `updateTime` stayed at 21:43:51 (a cloud save
  of the collaborative place, before the publish), then moved to 21:59:56, 22:03:59 and 22:12:06 (more saves, around my Studio
  tests). Studio's log has no publish after 21:48:09 (checked to 22:12). This place's update time follows its cloud saves.
- **Live join (Sober, desktop, 21:51 UTC, a fresh server):** the dock HUD, no phone button, and the Shop's four packs in order
  (49 / 79 / 149 / 199). Q was not tried live, because the account had nothing equipped and I didn't take a fish from Hugo's tank.
  Nothing proves from a client that the live server runs v22. The account has no server console, and the API key lacks the
  asset and Luau-execution scopes.
- **Touch, in Studio's device emulator (iPhone 17 Pro landscape, the published scripts, no `HudTouch` override):** Roblox reports
  `TouchEnabled` true, and after one emulated tap `KeyboardEnabled` false and last input `Touch`, so `Kit.touch()` turns the phone layout on
  by itself. Holding a Clownfish shows **RIDE FISH**. Emulated taps on it (`Activated` with `UserInputType.Touch`) mount it,
  and then **HOP OFF** gets off with the fish still equipped. Q still works. On the 750 by 381 view, the real `TouchGui` jump button
  is at 655,233 to 725,303 (70 px), and ours is at 537,259 to 645,303: left of the jump button, a 10 px gap, bottoms level, no
  overlap with the jump button, the thumbstick or any HUD piece. 6 of 7 taps registered: the second, sent right after a
  window capture, never reached `Activated`, and the next 5 all did. Pictures: `~/Pictures/ride-a-fish/mobile-live-2026-11-29/`
  (`mobile-live-sheet.png`), and [holding](attachments/mobile-ride-emulator-holding.png),
  [mounted](attachments/mobile-ride-emulator-mounted.png).
- **Not covered:** a tablet. On the iPhone, the button sits left of the jump button, so the "above the jump button" placement
  and the 120 px jump button (short side over 500) were never seen next to the real `TouchGui`. The emulator's device list
  didn't take an XTest pick while in Play: the device-type icon works, the list's items didn't. Also not covered: a physical
  phone (none here). Sober's `touch_mode` "on" didn't give the phone layout on this PC (no touchscreen;
  the setting is back to "off").
- **Driving Studio without hitting Hugo's windows:** XTest clicks go straight to Studio's X window (`0x1600004`, at X 0,0;
  window pixels as `niri msg action screenshot-window` gives them), whatever floats over it on screen. The helper is a short
  ctypes script (`XTestFakeMotionEvent` + `XTestFakeButtonEvent`, `DISPLAY=:0`). The emulator's device-type icon is left of
  "Current device"; the laptop icon turns it back to desktop (done).
- Studio is left in Edit on the cloud place, with the emulator on desktop, the helpers removed (script sums equal to what was
  published), mouse and camera reset, and the window back where it was.

## 2026-11-29, the pack lineup is live and on sale (publish, NULLROOM launch-packs, Hugo's OK)
**Published 2026-11-29 18:26:43.782 UTC, live = `77687312`.** Built on the 16:18 Q-fix release (the open Studio place matched
its saved script sums exactly), with only `Products` and `ShopScreen` changed; 244 scripts and 4,680 hosted meshes, as before.
Products created new off sale (no name matched): **Xiphactinus 3737614150 (79), Kraken 3737614156 (149), Devourer 3737614169
(199)**, then `--activate --only packs` after the publish; 33 of 34 products on sale (3737503775 stays off). In the public
game: Great White 49, Xiphactinus 79, Kraken 149, Devourer 199 in that order with the concept's rewards, and each pack's own
native prompt (name, price, icon) opened and was closed, nothing bought. **Base for the next publish: the published place
itself** (Studio is open on the cloud place now, so Ctrl+S there saves to Roblox). A file copy:
`~/Documents/RideAFish/ride-a-fish-release-2026-11-29-packs.rbxl`, the Q-fix file with the two scripts swapped by lune;
its scripts and meshes check out, but Studio never opened it, so trust it less than the Studio-saved rollback
`ride-a-fish-release-2026-11-29-qfix.rbxl`. Pictures: `~/Pictures/ride-a-fish/packs-live-2026-11-29/`.
- Not checked: that the three packs are **unlisted** in Creator Hub → Monetization → Shop (the API has no listing field).
- Studio Publish here is Alt+P on the place that is already linked: it publishes straight away, no dialog.
- Clicking in the live game: Discord and NULLROOM float over Sober's right side, so a click there lands in them. Float Sober
  (`niri msg action toggle-window-floating --id N`) and take click positions from a `grim` of the screen, not the window.
- The place's update time moved again to 18:39:04 UTC with nothing published from here; a fresh server after it still had the
  packs, so it looks like a page or settings edit, not a build.

## 2026-11-29, the pack lineup (game code, NULLROOM integrate-pa, Hugo's push rule)
**Pushed, checked offline, not seen in Studio, not on sale.** Hugo's order: Great White 49 (live, product 3736313285, unchanged),
**Xiphactinus 79, Kraken 149, Devourer 199 Robux**, the concept's rewards (bonus fish Normal and plain; ride requirements
unchanged). Each is its own once-per-player pack through the Great White's receipt flow (`Products`, Keys `Xiphactinus`,
`Kraken`, `Devourer`). The cards are the Great White's big card with the bonus fish as chips and the x2 time in minutes; **they
stay hidden until their Ids are set** (`Products.shown`; Studio's `ShopPreview` shows them). To sell them:
`python3 tools/robux/setup.py --apply --only packs` (creates the three off sale, writes the Ids), publish, then `--activate
--only packs`; the dry run is `tools/robux/dry-run-packs.txt`. Checks: `tools/robux/pack_lineup_test.luau` 26 (incl. the real
tank's give, save and restore), `pending_test` 29, `upgrade_test` 36, `offline_test` 131, `fuse_test` 164, `test_setup.py` 6.
Detail: [starter packs](design/starter-packs.md), top.

## 2026-11-29, Q gets you off the land fish (game code hotfix, NULLROOM q-dismount, Hugo's push rule)
**Published 2026-11-29 16:18:20 UTC on Hugo's word (NULLROOM publish-hotf), live = `aaa0a860`.** Built on the live 14:31 export
(`~/Documents/RideAFish/ride-a-fish-release-2026-11-29.rbxl`, kept as the rollback) with only `RideService` and the
`EquipController` comment changed; saved as `ride-a-fish-release-2026-11-29-qfix.rbxl` (the base for the next publish). In the
public game: Q on, Q off (still in the ride slot), Q on again, then X back to the hands once; Hugo's tank put back at 13/13.
`e3_equip_check.py` in Studio: the Q off and on steps behave, but 12 of 42 checks fail on stale hotbar and slot-index
expectations from before `ride-slot` (the script needs updating, not the game).
**Before that: pushed, checked offline, not played in Studio.** Before this, pressing Q a second time while riding the ride fish in the lobby did nothing.
Now it gets you off through the same `landOff` as the slot's click, so the camera, walk speed and pose come back. The fish stays
equipped, in the ride slot only, and it is still refused to Sell and Fuse. Q again gets back on. The X still unequips, once. The
under water, trainer and tank-ride refusals are unchanged (`RideService.equipAsk`; [equip](design/equip.md)).
- **Checked offline:** `tools/ride/ride_slot_test.luau` 55 (it now builds the land ride with a stub saddle; the old code fails
  its two Q-off checks), fuse 164, slots 14. stylua is clean, and selene shows the same 7 warnings as main.
- `tools/studio/e3_equip_check.py` now expects Q while riding to get off and Q again to get on. It has not been run.

## 2026-11-29, ride slot, Robux upgrades and plot labels merged (game code, NULLROOM mission, Hugo's push rule)
**Pushed, not played in Studio, not published.** Three reviewed branches merged on top of the rockers merge, with the partner's
game-page art (origin/main) merged in, no rebase.
- **`ride-slot`:** the fish equipped with Q sits only in its own ride slot. It's left out of the numbered slots, Sell Fish, Fuse and
  the tank popup, and the server refuses to sell, deposit, hold or fuse it ([equip](design/equip.md)).
- **`catalog` (includes `paid-upgrade`):** the purple block on your own seahorse and tank signs buys the next level with Robux. The 16
  products are staged **off sale**, and their ids are in `src/shared/Products.luau`. The tank products are named "Stage N of 5", because
  Roblox broke product 3737503775 while making it: never use that id ([money](design/money.md), Robux upgrades; `tools/robux/README.md`).
- **`plot-labels`:** TRAIN floats over the seahorse like the market stands, and each owned tank shows its owner's headshot and name.
  The label rises with a tank upgrade, cash or Robux, since both go through `stageUp`.
- **Checked offline on the merged tree:** ride_slot 33, slots 14, upgrade 36, pending 29, labels 52, offline 131, fuse 164, fuse
  panel 97, index 73, index panel 190, ring 128, board 92, `test_setup` 4, all passing. `tools/offline/panel_test` fails the same 3
  Triple-button checks it fails on main. stylua is clean, and selene shows 0 errors and the same 7 warnings as main.
- **Hugo still to do:** a Studio play of all three (Q and the X; the purple blocks; TRAIN and the owner labels, also with 2 players),
  then publish, then `python3 tools/robux/setup.py --activate --only upgrades`.

## 2026-11-26, the sandbox's top-left boxes gone (game code, the user's ask)
`Config.Sandbox.Tag` 0: its keys line and a jump's numbers are not shown (1 brings them back). R, V and N's panel still work in Studio.

## 2026-11-25, the auras' "fart clouds" and the fish pile-up (game code, the user's ask)
**Pushed, not played.**
- **Auras:** the 3D look's twelve pictures (`Auras.Sheets`) were never uploaded, so where Studio has no local copies, and in
  any live game, the engine's smoke and fire stand in: the clouds. Fixed for Studio: `tools/studio/catch_up.py` now also
  copies them (`tools/auras/volume_sheets.py --local`); **reopen Studio after.** A live game needs the twelve png files in
  `art/ui/aura_volume` uploaded and their ids in `Auras.Sheets`: **done 2026-11-26 on the user's yes** (ids in
  `art/ui/aura_volume/uploaded.json`). Studio still reads its local copies first (the uploads load only in the user's own places).
- **Fish pile-up in later lands:** one too many that a rider going on has left behind now goes as an earlier land's fish
  does (`Spawn.OverBehind` 1; 0 is as before). `Spawn.ComeFill` 1.2 to 1, `Spawn.OverBy` 0.3 to 0.2. Not measured.

## 2026-11-25, the endless Underworld in the user's place (game code, the user's "Yes, do it")

- Hugo's loop switched itself off because the user's place streams. Now the stretch's parts are held for each player near it
  (`server/Lib/Stretch`, `Config.Endless.Hold` and `Stream`; [endless](design/endless.md), top). Measured in Play out to 105,000
  studs: the whole stretch there, fish, no errors. Not ridden by hand, not on a phone. Place not saved.
- `tools/studio/sync_src.py` sent a folder's other modules before its `init`, so they were dropped (Saddles' `Designs` and `Fits`:
  saving, purchases, the Index and the HUD failed to load in Play). Fixed: `init` goes first. After a pull, sync again.

## 2026-11-25, Hugo: one command brings your place up to date (game code, the user's word)

**Hugo, do this first:** pull, Studio on your place in Edit, then `python tools/studio/catch_up.py runner`, then Ctrl+S.
- **Why the seahorses were missing:** git carries code and source files, not the models. Those live in the place, and yours is your
  own file. Nothing was left out of the repo: all 12 seahorses, 87 creatures and 9 subs are in it. The uploaded copies in the live
  place are private to the user's account, so `catch_up.py` makes them as local files on your PC. Again after a Studio update.
- **The user's hand changes to the map** were in no file. Now `art/place/HandProps.rbxm` + `tools/studio/hand_map.py` (catch_up runs
  it, and so does every full map load): 9 early-land props moved, 5 copied, Fuse moved, Index taken away, one seabed tile pink. What
  comes out of your place goes to `ServerStorage.HandMapBackup`; a station you moved yourself is left and named.
- The rest of the live place's map was compared with the repo, part by part (about 104,000: place, size, colour): the same. Two
  things the repo has newer: the plots' trainer (marks instead of the old toy) and awnings 0.1 off.
- `art/place/TrainerModels.rbxm`: the live place's 12 seahorses with their uploaded mesh ids (recorded nowhere before). For later.
- `Config.Trailer.Avatar` is the user's account now (a place file has no owner, so the old way found nobody on your PC).
- **Checked:** `hand_map.py --check` on the user's place says all right already, and on a made-up place it put all of it in (a
  second run changed nothing); `catch_up.py` stops on the live place as it must. Its whole run has not been done on your PC. Say what it prints if a line says FAILED.
- **Endless Underworld** turns itself off in the live place, because streaming is on there (`FishService`). Not decided yet.
- Better, the user's to do: edit access for Hugo to the live place, so there is one place and not two.

## 2026-11-25, "start the recording sequence" (game code, the user's word)

- Hugo: pull, open a new Claude chat here and say **"start the recording sequence"**. The skill `trailer-record` films the trailer
  with `tools/trailer/record.py` (Play, a first run that loads, a recorded second run, a look sheet, the cut). `cut.py` now finds the
  game view in a recording of the whole screen.
- Tested on made-up recordings and a made-up Studio only. Not run on Hugo's PC, and the Luau of this push and the last not in Studio.

## 2026-11-25, the trailer is filmed on Hugo's PC (game code, the user's word)

- Hugo: the steps are in [trailer](design/trailer.md), Recording. New and **not run in Studio yet**: a shot waits for its land to
  load (`Config.Trailer.Load`), the rider wears the place owner's avatar (`Config.Trailer.Avatar`), the world's signs stay on with
  the HUD off (they were black boards), shots 10 and 11 from a clear side.
- The place was saved as version 523 on the user's word: admin panel off, trailer mode in, but none of the line above.

## 2026-11-25, the admin panel off (game code, the user's word)

- `Config.Admin.On` is 0: no panel, no remote, no `Admin` attribute for anyone, Studio or live (1 brings it back). Checked in Play.
  In the live game once published (saved in version 523).

## 2026-11-25, the trailer mode, not finished (game code, the user's word)

- Studio only: J in Play films the game page video's 20 shots ([trailer](design/trailer.md)): `TrailerController`, `TrailerService`,
  `Config.Trailer`, `tools/trailer/cut.py`. All 20 ran once with no errors; the fixes after that run (the clipping sharks, the tank
  and seahorse angles, the submarine shop) are not seen in Studio yet. The user paused filming to change their avatar.
- `State.RideLift` (0 in the game) is new in RideController's height. `Config.Trailer.On` 0 takes the mode out.
- The place was saved as version 519 before the trailer mode: the pack, the fish icons and the seahorse beats are in it.

## 2026-11-25, the Great White pack's big card and its icon (game code, the user's word)

- The Shop opens on the pack: a big card after the user's mock-up (`ShopScreen.packCard`, `Config.Packs.Card`), Packs above Featured.
  The icon at the top right (`UI/PackIcon`, `Config.Packs.Icon`) shows at the dock until the pack is bought and opens the Shop there.
  Clicked in Play, no errors ([picture](attachments/great-white-pack-and-x4.jpg)). Not tried on a phone, nor with the price on
  (the product id is 0, so the button says Soon). In Studio's place, not saved.
- **Fish icons:** the user's 79 drawn ones are in (`UI/FishIcons`, three new pages uploaded; no outline drawn round them any more:
  `FishIcons.Outlined`). Live model instead: Great White (its icon shows the old model), Whale Shark, Ginsu Shark, Otodus,
  Ringbearer, Totality. `tools/ui/fish_icons/cut.py` must not overwrite the file now.
- The icon is round after the reference's badge, and both it and the card show the whole shark (`Portrait.new`'s `Whole`).
- **Seahorse:** beats of 0.25 s (+4 at level 1, the same 16 a second), and the server rolls x2 (8%) or x4 (2%) a beat
  (`Config.Train.Bonus`, about +14% on average), each with its own pop. Ridden for 12 s: 49 beats, 5 x2, 1 x4.

## 2026-11-25, the ship pass (game code, the user's word)
**State:** on main; place saved (the user: "Yes, both"); the 22 pictures are uploaded, load and are in the code (ids in art/ui/icons/roblox.json; the Great White's icon is left to its live model, its render is the old one). Every product id is still 0. **The rockers' and submarines' 207 meshes are uploaded** (the user: "Yes, upload them"; ids in tools/studio/uploaded_meshes.json, tool `tools/studio/upload_meshes.py`): each compared with its local file and the same, switched in the place, all load in Play, none local. An install from install_tiers.py or tools/subs/install.py puts the local ones back: run `upload_meshes.py <id> apply` after it. CosmicHollow (not in the fish table) stays local.
- **Saving is on** (`SaveParts.ON`), with the Index, the lesson and the packs as new parts. `tools/studio/save_check.py` passed all 17 checks.
- **Robux:** the Great White pack (149, once), passes, the server boost (`Config.Boost`). Played with a made-up receipt: given once though sent twice, +50K Oxygen, +$1M, the fish, the boost and its chip. Real purchases not tried (no ids).
- **Phones** (`Config.Phone`): no sun shadows or glow, landscape, cheaper portraits, streaming target 1280, the camera ignores the stick's finger. Checked switched on in Studio; not on a real phone.
- **A tank fish chosen to ride comes out and is ridden on land** (`Config.TankRide.Direct`). Played.
- **Hugo's `merge-finished-2026-11-25`** is in.

## 2026-11-25, Hugo's main merged (game code, the user's word)
**State:** `f702e0e` on main; in the user's Studio place, **place not saved**, nothing uploaded. Tag `backup-pre-hugo-merge-2026-11-25` is main before it.
- **In:** the mid-air hop, the dock's stickers and Required, the offline chest and land banner pictures (files only). Conflicts in three notes only.
  `merge-finished-2026-11-25` (fusing, Index look, offline rewards) is not in: not seen in Studio yet, Hugo's PC is checking it.
- **Checked in Play:** three air hops (sub 5 Great White, sub 1 Clownfish, sub 9 Colossal Kraken): word back 0.07 to 0.09 s, one fish, kicked at the land,
  camera never back over the water. Failed only the frame rate (15: Studio in the background) and, for two, too few calm frames. The sticker line shows.
- **The auras on this PC:** their local pictures were never copied here, nor the aura shop's icons and the windows' header icons; now they are
  (`tools/auras/flame_pics.py`; the two icon files by hand, as `tools/ui/aura_icons/build.py --studio` knows only Hugo's folder).
  Studio remembers the Flame and Tip as missing until it is restarted, so the old look still shows here. A live game needs the uploads.

## 2026-11-25, the camera turns while the end of a dive shows (game code)
**State:** committed, **not pushed**; in the user's Studio place, **place not saved**. Checked in Play: the camera turned by a right drag with the
  show up, the press not taken (`processed` false), a click skips, the next closes, a slow drag does neither, it goes by itself, walking
  closes it. A phone not tried. Also `EquipController`: the Q slot gets its fish's size and colour (not seen).
- The user: "allow the player to turn their camera whilst it displays on screen. right now it blocks that". A see-through
  button over the whole screen (`ShowHit`) took every press. It is gone (`UI/CatchShow`): the camera, a phone's stick and the
  game's buttons all work under the show. A click or tap (told from a drag as it is let go: 14 pixels, 0.4 s) still skips,
  then closes; walking, or a window opened under it, closes it too. A skip's click does not open the tank's popup
  (`TankPanel`). `SoundController` lost its exception for `ShowHit`; `tools/ui/catch_show/c1_client.luau` prints `hit=-` now.

## 2026-11-25, each land's own fish round a rider; the seahorse's pops (game code)
**State:** committed, **not pushed**; in the user's Studio place, **place not saved**. Not played by hand.
- **The fish** (the user: "im still not fully certain the second pink area fish are spawning as they should"). Right: the
  entry below was measured with a player standing in the middle of the land. Round a RIDER going down the lane there were none
  of land 2's own in the 420 studs ahead from its start to its end (mean 0 of 7; land 3, 1.6 of 4.6): the herd swims at 60 to
  70, a rider at about 75, and no fish is made or taken away within `SightClear` 500, so land 1's fish went along with them.
  Now (`FishService.comeUp`, `Config.Spawn.Come...`): the land's own are made behind the rider, out of sight (`BackClear` 170
  behind one who is going on), swim by on either side 50 studs a second faster and take their place ahead; earlier lands' fish
  over `StrayMost` near a rider swim at `StrayLag` 0.5 of their pace, are left behind, and go there. After: land 2, 5.5 of 8
  its own (the majority from about 350 studs in to the end), land 3, 6 of 9; no fish came in or went within 480 studs ahead
  of the rider once past land 1's start. `Come` 0 is as before. Four dials on the N panel (`Come`, `ComeOver`, `StrayLag`,
  `StrayMost`). Measured with a scripted rider at 75 studs a second (land 3, 86). Not checked: two players, a rider who looks back, very fast fish
  (over `ComeFast` 120 none come), lands 5 on.
- **The seahorse** (the user: "pop up the o2 on the screen at double the speed, with half the value"). `Config.Train.Every`
  0.5: half the level's Oxygen each half second (level 1: +8 twice a second; it was +16). A second's beats add up to exactly
  the level's Oxygen, whole numbers only (an odd one is split 12 and 13). `Config.trainGain` in place of `trainTicks`;
  `RideStyles.Trainer.Every` gone. Seen in Play: 36 gains of +8 in 18 s.

## 2026-11-25 · Hop, texts and fusing on main, full check (NULLROOM z1, Hugo's PC)
**State:** main 7bfd3a4 held all three; `tools/studio/full_check.py all` all good on it (128 of 128 scripts, 78 of 78 creature data, no errors). [Stills](attachments/z1-hop-texts-fuse.jpg). Place not saved, nothing uploaded.
- **New checks:** `tools/studio/air_hop_check.py`, `tools/studio/texts_fuse_check.py`. **Traps:** when the main folder pulls a push, Rojo writes main over a worktree's scripts in Edit: `sync_src.py --dry` before each
  Play. A table through `TestSave` is a copy: read `SaveService.profileOf(player).Data`. A solo `Kick` gave no PlayerRemoving within 0.8 s: `player:Destroy()` does.

## 2026-11-25 · Fusing at the Fuse machine (NULLROOM u1, Hugo's PC)
**State:** merged onto main and pushed by z1, **seen in Studio** (`tools/studio/texts_fuse_check.py fuse | rings | saved | leave`; not on a phone, not played by hand). Nothing uploaded. Everything:

## 2026-11-25 · The first merge: the finished work on one branch (NULLROOM m1, Hugo's PC)
**State:** branch `merge-finished-2026-11-25`, pushed as a branch, **not on main. Nothing in it has been seen in Studio**, nothing
uploaded. Hugo, 2026-11-25: "current merge should only merge finished changes"; on the sheets that stay: "all good" (not a yes to any upload).
- **In it, on main `bb2a35f`:** `pictures-index-offline`, `texts-b1-a3` (merge `16e5298`), `fusing` (`336a54a`), `index-look` (`6d6365b`),
  `offline-rewards` (`0321638`), `index-ring` (`362451c`). Their own entries follow this one.
- **Not in it:** `aura-3d` and `leaderboards-2` (Hugo looked at their sheets and wants changes), `air-hop`, `eat-anim` and its v2,
  `saddles`, `saddles-2`, `endless-options`. The auras are as on main.
- **Next:** z1 (Suzu) puts `air-hop` and then the same commits `16e5298` and `336a54a` on main, each checked in Studio. **Never rebase or
  rewrite those two.** m2 then only checks index-look, offline rewards and index-ring in Studio, on top of that main, and **waits until z1
  says Studio is free**.
- **How the conflicts were settled:** the partner's Index rules stay (an arrow until the first claim, no callout, no goal line for
  claims, no Index Oxygen); the CLAIM ALL arrow was moved into both Index windows (`IndexBook.taught`; on a phone held upright the title
  is smaller while it is up, `TALL_TITLE`). Hugo's B1 line shows after a respawn only. Fusing's rule won over `ring_test`'s older
  expectation: a ring you are put down on stays shut until you step off and on, at every stall. Notes kept both sides.
- **Known:** with coins waiting at the first spawn, the Welcome back window (0.8 s) covers the goal line (0.6 s) after about 0.2 s; it
  cannot happen while `SaveParts.ON` is false. The lesson's step-10 words wait for the next respawn after the first claim.
- **Off:** `Config.Fuse.On` 0; `Config.Index.Look` 0 (the old window), `Config.Index.On` 0 (the Index, its button and ring);
  `Config.Offline.On` 0. `texts-b1-a3` has no switch (revert its merge commit).
- **Checked offline on the result:** texts 33, fusing 164 and 97, Index 73, 138 and 94 (old look), ring 128 (141 with a copy of the place
  saved 2026-11-25 00:11), offline 123 and 67, auras 61: none failed. StyLua, selene (0 errors, the 3 old warnings), a Rojo build, no
  type error main did not have.

## 2026-11-25 · Offline rewards: the Welcome back window, built (NULLROOM o1, Hugo's PC)
**State:** branch `offline-rewards` (on main `ede1ff7` with `pictures-index-offline`, the chest), **merged on the branch `merge-finished-2026-11-25` (entry above).**
Nothing uploaded, Studio not touched. All of it, and what must be on: [offline rewards](design/offline-rewards.md).
- **New:** `OfflineService`, `OfflineController`, `UI/OfflinePanel`, `Config.Offline` with `Config.offlinePay`, the save part "Offline"
  in `Lib/SaveParts` (after the Tank's). **`SaveParts.ON` is still false, so a live game shows and pays nothing.**
- **For the tuning chat (DRAFTS):** 5 min away at least, a half of the tank's income, 8 h at most (so 4 h of income for a night). Not
  run through `rad_economy.py`.
- **For the game-code chat:** SaveParts' `NEEDS` now asks for `OfflineService.dump` and `restore`. `tools/studio/save_check.py` does not
  look at the new part yet. Owed coins and the tank's coins must stay in the same snapshot.
- **Checked offline:** 123 (server, real ProfileStore, two servers) and 67 (window) checks, StyLua, selene (0 errors, the 3 old warnings),
  a Rojo build, no type errors in the new files. `tools/index/index_test.luau` failed 3 of 73 then (the Shallows'
  set pays 410 and $5,125; the test expected 41 and $1,230); `index-look` put it right.
- **Owed:** Studio (`OfflineAway`), a phone, the real store, the upload of the chest (Hugo's yes) and its id in `OfflinePanel.Chest`.

## 2026-11-25 · The Index, richer: land banners, big cards (NULLROOM i1, Hugo's PC)
**State:** branch `index-look` (from main at ede1ff7 with g1's `pictures-index-offline`), **merged on the branch `merge-finished-2026-11-25` (entry above), not seen in
Studio**, nothing uploaded. All of it: [UI](design/ui.md), "The Index, richer". [Before and after](attachments/index-look.png).
**To turn off:** `Config.Index.Look` 0 (read as the window opens).
- **New:** `UI/IndexWindow` (the window, three layouts), `UI/IndexBook` (the sums, moved out), `UI/LandBanners`; `UI/IndexPanel` is the
  door now and the old window is `UI/IndexOld`. `IndexService`, `Net.Index`, rewards and rules are unchanged; the names
  `tools/studio/h4_hub_check.py` looks for are kept (not run).
- **Offline:** `python tools/index/look_picture.py`: 73, 139 and 91 checks then (the merge adds the arrow's), none failed; StyLua, selene (the three old warnings),
  the type checker on the changed files, a Rojo build.
- **Owed:** Studio (`land_banners.py studio` first, then `h4_hub_check.py`), a real phone, Hugo's yes to upload the ten banners.

## 2026-11-25 · Fusing at the Fuse machine (NULLROOM u1, Hugo's PC)
**State:** committed on the branch `fusing` (from `ede1ff7`), **merged on the branch `merge-finished-2026-11-25` (entry above), not in Studio.** Nothing uploaded. Everything:
[fusing](design/fusing.md). Off: `Config.Fuse.On` 0.
- **New:** `Shared/Fuse`, `FuseService`, `AquariumService.fuse`, `RideService.fuseCarried`, `UI/FusePanel`, `Config.Fuse`, `tools/fuse/`.
  **Changed:** "Hands" rows carry the carried key as a fourth value (readers that take three are untouched); `StallController` (the
  Fuse ring; **a ring you are put down on no longer opens its window, for every stall**), `HubSigns`, `SoundController`, `Net` (comments).
- **Checked offline:** 164 and 97, none failed; stylua, selene (0 errors, its 3 old warnings), rojo build, types clean in the new files;
  `index/panel_test` 91 and `auras/aura_test` 61 pass. `index/index_test` fails 3 of 73 (the Shallows' set pay), the same on `ede1ff7` without this.
- **Studio (z1), all passing:** the ring opens the window and walking off shuts it; refused: earning in the tank, a Colossal, two kinds, one not there, far off, switched off, no coins, another size (with `SameSize` 1), the
  ride fish, dead, off the dock; nonsense and doubled asks do nothing; five asks in one frame fuse once; the biggest stays and keeps its own colour, gold and rainbow used up are not inherited, a rainbow that stays
  stays; the tank's count 15 to 13, hands untouched; three pressed in the window make a Big. A ring you are put down on stays shut until off and on, at all five stalls. Save: what is kept is what there is, closed and
  opened again it comes back; removed from the game in the very frame of a fusing, the save has the one fused fish (and a control with none fused has its three). 53 to 60 frames a second with the window open.
- **Owed:** a phone, by hand, two players at once (solo playtests only), the real data store (the check uses ProfileStore's mock).
- **Merging:** tried (no branch changed) against `texts-b1-a3`, `pictures-index-offline`, `offline-rewards`, `air-hop` and `index-look`,
  one at a time, as committed at 14:50: no conflict in code, only in notes (Handoff, Decisions, ui.md, Code map: keep both sides), and
  both fuse tests pass on each merged tree. Not tried: all of them together.
- **For the tuning chat:** with sizes mixed, 9 fish of a kind make a Colossal (by the plain odds 1 in 250 in the wild, not measured). `Fuse.SameSize` 1 closes it.

## 2026-11-25 · The mid-air hop is on main, seen in Studio (NULLROOM z1, Hugo's PC)
**State:** `air-hop` merged onto main (no conflicts) and pushed. Seen in Studio with `tools/studio/air_hop_check.py` (its head says how), not played by hand. Place not saved, nothing uploaded.
- **One number was wrong and the hop never ran in the place:** `Config.Sub.AirArch` **144 to 88**. The lip is 88 studs in front of the dock's spawn (3000, 1, -88); with 144 the server refused every leap
  ("too far from the lip") and every hop was the one under water. The offline check builds its dock out of `AirArch`, so it could not see it; `tools/dive/world.luau` still has its own 144 (a plain dive does not use it).
- **What Studio says** (Clownfish Tiny and Normal, Great White Normal and Big, Blue Whale and Kraken Colossal; subs 1, 5, 9; straight and 28 to the side): never two fish, never none; no trail in the air, 13 a second from
  the splash against the run's 36; the camera never back over the water; the hands unchanged; kicked at the land as before. Great White, sub 5: jump 0.45, seat 0.86, splash 1.26, run 1.56 s.
- **The server's word, two runs** (seconds after the leap began; `work/subcam/airhop/check.log`). Run 1 (18:34 to 18:40, 12 hops, and one hop by itself before them): back 0.063 to 0.172, longest server frame 27 to 139 ms. Run 2 (18:47 to
  18:49, five hops again, **the PC busy with other work**: load about 20, usual server frame 17 to 27 ms against 17): back 0.074 to **0.479**, longest server frame 31 to **319** ms. Sub 9 in both:
  Clownfish Normal 0.089 / 58 ms, then **0.289 / 176 ms** (jump at 0.317); Great White Big 0.135 / 103, then 0.174 / 115 (jump 0.446); Blue Whale Colossal 0.172 / 139, then **0.479 / 319** (jump 0.510, **over
  the 0.3 s aimed at**). Always before the jump, but by only 28 and 31 ms in the two worst. The cost grows with the sub's tier (far land, big plan) and with load: what a live server does is not known.
- **Camera steadiness, what was judged and what was not:** run 1 left out every frame with any shake and so had almost none to judge (0.00 studs in 10 of its 13 hops, the check's "ok" there means nothing): it proves nothing about steadiness. Run 2
  (calm: shake under 0.02) had 1 to 33 calm frames a hop and **failed the camera line twice** for too few of them: sub 5 Clownfish Tiny (1 of 54; 2.21 studs with the shaken ones) and sub 9 Clownfish Normal (2 of 47; 4.16).
  With the shaken frames in (the reviewer's recompute on the newest saved frames of the 12 hops): 10 under 3.4 studs, 2 at 4.2 (sub 9 Clownfish Normal and Great White Big), both on uneven frames (102 and 138 ms longest, 33 and 39 a second). **Steadiness on a
  quiet PC is not proven by these runs,** and nobody has judged it by eye.
- **No sub, on foot, unequip, death and reset** at 0.2, 0.6 and 1.2 s: all end clean. The check itself was changed for two of them after they failed, and they passed at 19:02 with the change: no sub failed
  in run 1 (the player was already being kicked when it looked, `Failing`; that now counts), unequip at 0.2 s failed in both runs (the trip on foot was still going after 10 s; it now waits up to 16 s more for the end).
- **What the two runs said in all:** run 1 18 of 23 (under the 40 frames a second asked for: sub 5 Clownfish Tiny 40, sub 1 Great White 40, sub 9 Great White Big 35; and the two above). Run 2 passed 2 of 5 hops: the camera
  line twice (above) and frames three times (36, 39, 33). Run 2 also began with the view put behind the player and counts calm frames, so its camera lines are not the same check as run 1's.
- **To know:** with a Colossal the DIVE IN sign is in front of the camera before the leap and stays over part of it (the rider hidden 0.06 to 0.42 s in). The camera is already behind the sign on the dock and the hop
  does not change `RideController`, so it starts from the land camera's own place; main without the hop was **not run** to compare. At the splash 2 of 8 Great White grabs were 70 to 80 in 100 white: how long it
  lasts was not measured. Frames were 33 to 61 a second, the low ones with the PC busy with other work. [Stills](attachments/z1-hop-texts-fuse.jpg).
- **Owed, not run:** two players at once (solo playtests only; RAM too tight for a second Studio). **Another player's hop has its own code path, the lag in `Lib/AirHop.luau`, and nobody has seen it run.** Phone size in Studio.
  The hop by hand.

## 2026-11-25 · The mid-air hop: shorter, a steadier camera, a weaker trail (NULLROOM f1, Hugo's PC; on main since z1, above)
**State:** on `air-hop` after h1's 4075aaa (every commit tagged "(f1)"), worktree `~/Projects/sharedDH-air-hop`. **Checked offline only; seen in Studio by z1 (above).** Hugo's words, the
before/after table, what fails and the old numbers: [submarine](design/submarine.md), "The air hop".
- **What Hugo played was not this:** the saved place (2026-11-25 00:11) and Studio's last autosave (02:39) have no `SubAir` or `AirHop`, Studio's logs of both sessions
  never mention them, and Studio's Rojo serves main. It was main's hop under water. The wishes are in the air hop, the one Hugo keeps.
- **Shorter** (middle / most, lip is the leap's start): jump to seat 0.45 / 0.60 to **0.38 / 0.45** s, lip to splash 1.47 / 2.06 to **1.16 / 1.71**, lip to run 1.82 / 2.41 to **1.46 / 2.01**.
  Over the 1.5 s aim: 293 of 11,934 flights, the rearing giants only.
- **Camera (put right in review 1):** as first handed in it dropped up to 50 studs in one frame in mid-hop: the client and the check had different sums. They now call one function, `SubAir.view`.
  All 11,934 flights, words back after 0.05 to 0.35 s, 0 fails: coming in 2.25 studs and 5.1 degrees a frame at most, after that 2.0 and 4.4, never back over the water once under. h1's own client on the same check, 1,287
  flights: 1,132 over the limit coming in, 609 moves, 123 turns. The old line put back fails all 1,287. Any new camera sum goes into `SubAir.view`, never into a copy.
  On the plain dive it never did (468 of 468, now checked in `fish_dive_check.luau`): no code change there. The likely cause of what Hugo saw is the under-water hop, left as the tag has it.
- **Trail:** `AirWake` 0.35 from the splash, up to the run's own over 0.8 s of the run; none in the air. The run's own is untouched.
- **Also better:** fish move over 3 studs 792 to 0, rider in the hull 874 to 146, sub over the rider in the fall 301 to 49, Normal fish touching a lane wall 12 to 0.
  **A little worse:** Colossal walls 154 to 176 of 1,716 runs, the fish's turn over 12 degrees 0 to 25 (13.0 at most, sub 9).
- **The switch off is still the tag's:** 2,652 trips byte for byte. Server rules 48 of 48. Typecheck (same 1,515 lines as h1's), stylua and selene clean of new things.
- **For Studio, in order:** the server's cost of one leap (the word must be back 0.3 s after the leap began; about 145 ms in Lune and 170 for the big fish, as h1's, up to 1,066 on a busy PC), then the feel of the shorter jump
  (anticipation, arc, landing still read?), the sub's brake after the splash (400 studs/s to 150 in 0.3 s with big fish), the camera over the arch and going under with a Colossal, the trail's amount, the
  swap frame, two players.

## 2026-11-25 · The mid-air hop onto the sub (NULLROOM h1, Hugo's PC; on main since z1, above)
**State:** built on branch `air-hop` (worktree `~/Projects/sharedDH-air-hop`), main (ede1ff7) and merge-dive-sub-index (03c8f19) merged in with
no conflicts. **Checked offline only; seen in Studio by z1 (above).** Hugo's words, the timeline, the numbers and
what fails: [submarine](design/submarine.md), "The air hop".
- **What it is:** on your ride fish with a sub and a land picked, the leap off the lip now has you jump off near its top, the sub
  flies in from behind, you are on its seat 0.45 s later, it splashes in nose first and the run follows. The fish goes in by itself.
- **The switch:** `Config.Sub.AirHop` 1 (default). 0 is the hop under water exactly as at the tag `backup-underwater-hop-2026-11-25`
  (2,652 trips byte for byte the same). Never move that tag. The old hop also runs if a leap gets no air hop.
- **New:** `Shared/SubAir` (the plan, pure), `Client/Lib/AirHop` (the rider, the camera, the splash), Action `"SubLeap"`, `SubPhase` `Leap` and
  `Hop` in the air, every `Config.Sub.Air*` number, `tools/subs/air_leaps.luau` and `air_check.luau` (run by `escort_check.luau`).
  The dive has three small hooks (`DiveController.Began`, `Quiet`, `letGo`); a plain dive is unchanged (468 of 468).
- **Passes:** 11,934 flights: hull, gate, arch, lane, surface, camera side and behind, no cut, rider continuity, seat, swap pose, 48 server rules.
- **Fails, small (the table in the note):** the view turns up to 11 degrees in a frame when the sub comes over the arch; rider through the hull 0.2 s at
  most; hidden behind the sub up to 0.43 s; sub 9 and its fish overlap up to 0.1 s as it comes up; the tall fish splash at up to 2.1 s (asked
  1.6); 12 runs of rays and turtles touch a lane wall.
- **For Studio, in order:** the swap frame (two fish or none), the feel, the view over the arch, the sub low over the hub's stands,
  the splash and sound, two players, the server's cost of a leap (about 100 ms in Lune), lag, give-ups by hand.
  `tools/studio/fish_sub_check.py` was written for the old hop: use it with `AirHop` 0, or adapt it.
## 2026-11-25 · Texts: B1 stickers on the dock, once a respawn; A3 for Required (NULLROOM f2, Hugo's PC)
**State:** merged onto main and pushed by z1, **seen in Studio** (`tools/studio/texts_fuse_check.py texts | lesson`; not on a phone, not played by hand). Hugo's picks, how and the numbers: [UI](design/ui.md),

**State:** branch `texts-b1-a3`, **merged on the branch `merge-finished-2026-11-25` (entry above), not seen in Studio.** Hugo's picks, how and the numbers: [UI](design/ui.md),
"The dock's lines and Required". [Before and after](attachments/texts-b1-a3.png).
- **New:** `UI/Sticker`, `UI/ReqLine`, `Lib/RespawnLine`, `Config.DockLine`, `Config.ReqLine`. **Changed:** `DockNotes`
  (`Start` and `waiting` new; its other calls the same), `GoalController`, `LessonPrompt` (the words' look only), `Tags` (the three-line
  tag's last line), `tools/studio/lesson_check.py` (reads the lines' `Words` attribute: they are frames now, not labels).
- **Checked offline:** `python tools/ui/texts_b1_a3/picture.py` (33 checks on the real modules, then the sheet); stylua, selene,
  rojo build.
- **Rest of the lesson unchanged**, but the words of a step begun between two respawns are normally not seen (first-minutes, "Built").
- **Studio (z1):** one line each respawn (first spawn, home from two dives, a death), up 2.8 to 3.0 s with the half second of fade, after the black and the catch screen; nothing more on the dock
  whatever happens there; Required over live fish, green and red, outline 1.44 and 1.92 points; "Too strong!" as before; 60 frames a second. The lesson goes from Dive to its end (the step Again says nothing while the
  first Index reward waits, as before). **Owed:** a real phone.

## 2026-11-25, each land its own fish, and the hook (game code)
**State:** committed, **not pushed**; in the user's Studio place, **place not saved**. Not played by hand.
- **The fish by land** (the user: "the lesser fish go into the furthr areas and then the fish from that area dont spawn
  enough"). Measured, a player standing in the land: land 1's herd swam on into land 2 and filled it, so in 40 s **2 in 100 of
  land 2's fish were its own** (Commons 77 to 83 in 100; its mix says 10); land 3, 45 in 100. Now, out of sight, a fish of an
  earlier land over `Spawn.StrayMost` (0.25) of a stretch goes back to its own land's start or away, and the land's own are
  made; `Config.ReachWeight` {1, 1/3, 1/10} to {1, 0.12, 0.03}. After: land 2 83 to 88 in 100 its own, land 3 73 to 87 (an
  earlier build of it), land 5 62 to 77 (79 near the player), land 8 71 to 81; rarities follow `ZoneMix`. It makes more fish:
  2 to 3 a second in land 2, 5 in land 5 (2 before, in lands 2 and 3). `StrayMost` 1 is as before. For the tuning chat:
  `ReachWeight` was changed on the user's word.
- **The hook** (the user: "you can hook slightly too far and sometimes when you float toward a fish you cant instantly hook").
  The reach went 142 studs (straight ahead, at the launch) to 56 over one hop, so it shrank as you floated up to a fish. Now
  112 to 75: `GrabRange` 95 to 90, `AheadReach` 1.5 to 1.25, `GrabNear` 55 to 75, `LingerReach` 1.2 to 1.1. A press with
  nothing in reach was lost; now it is kept `Jump.GrabBuffer` 0.3 s and takes the first fish that comes into reach
  (`FeelLog` "waits"). A press also takes a fish whose body is within `Lock.PressNear` 25 studs wherever its middle is (a long
  one right under you). Scenery in the way was measured and is not it (0 of 530 lines blocked).
- Checked in Play: 11 hops, 10 presses, all hooked, none refused by the server; the kept press with the reach switched on
  and off (asked 1.15 s, hooked 1.21 s). Not checked: `PressNear` with a long fish, two players, a phone.

## 2026-11-25, the far view hidden while the camera is under the water (game code)
**State:** committed, **not pushed**; in the user's Studio place, **place not saved**.
- The user: "when youre in the water there are blocks above you that arent placed right". It is the far view: the map chat
  found 101 of its blocks poking under the surface over the lane (it is a straight canyon, the lane bends).
- `LookController`: hides it on that machine while the camera is under `Depth.SurfaceY`, back 0.4 s after it is over
  (`Config.Look.FarUnder` 1 shows it there too; N panel). One owner for "painted" (low graphics) and "under".
- The place's `FarView` model had been ungrouped into `Workspace.Part1` to `Part4`: the low graphics hide found nothing, and
  a client had 426 of its 3,335 parts. **Regrouped on the user's "Regroup it"** (a Persistent Model `FarView` holding the four
  folders; nothing moved). The code takes both shapes. For the map chat: a 579 x 1224 x 579 Block at (1965, 23, 6478) in
  `Part1` looks out of place (left alone).
- Checked in Play: all 3,335 load at the dock, the silhouette shows past the gate, 3,335 hidden under the water and 0 over it,
  4.6 ms to switch, the low graphics hide works again (`LookVista`); no gaps seen in lands 2 and 3. Not checked: a dive
  by hand, lands 4 on, a phone.

## 2026-11-25 · Auras in 3D round the body, the fade, the ladder (NULLROOM a1, Hugo's PC)
**State:** on the branch `aura-3d` (worktree `sharedDH-aura3`). **Not pushed, not seen in Studio, nothing uploaded, not played.**
Everything is in [auras](design/auras.md), "Around the body". **To turn off:** `Config.Aura.Look` 1 (the flame) or 0 (draft 2).
- **`Config.Aura.Flame` is gone:** `Look` is in its place. All Config edits are inside the `Config.Aura` block.
- **New:** `Shared/AuraVolume` (the sums), `Lib/AuraAround` (draws them), `AuraController` (which look, what is ridden, who gets
  how much). `Auras.Sheets` (ids, all empty), the tiers' blurbs (`Auras.Tiers`). `AuraService`, prices and the shop: untouched.
- **Your own riding aura is the one everyone sees** (`EyeCalm` 0; 1 is a calmer one to steer through). **Lights:** at most `Lights`, your own first; 0 is none.
- **What it reads from other code:** attributes `State`, `LandMounted`, `TankRide`, `TrainerRide`, and the welds by name (`volume_test` checks the
  names against the server's source). A new way to ride needs a row in `AuraController`'s `WELDS`, or its rider's aura fades while moving.
- **Local pictures:** `python tools/auras/volume_sheets.py --local` on each PC, then reopen Studio. Without them, and in a live game
  until the twelve in `art/ui/aura_volume` are uploaded (Hugo's yes), engine pictures stand in and some layers are left out.
- **Checked offline:** `volume_test.luau` 78 of 78, `aura_test.luau` 61 of 61, StyLua, selene (three old warnings, not ours), types, a Rojo build.
  The [sheet](attachments/auras-3d.png) and the [moving one](attachments/auras-3d.gif) are offline mocks drawn from the game's numbers.
- **Smaller and less apparent (Hugo, the same evening): three versions behind `Config.Aura.Small`,** 0 in the file (as built, proven the same byte for byte);
  1 to 3 are A, B, C, for Hugo to pick from [this sheet](attachments/auras-3d-2.png). Riding it is round the rider only and never over them. [auras](design/auras.md).
- **Owed:** `tools/studio/aura_check.py run` (rewritten for the looks, **not run**), the list "To see in Studio", two players, a phone, Hugo's yes or no to the
  ground ring and light.

## 2026-11-25 · The Index arrow the first time only, sparser leaps (game code, the user's PC)
**State:** pushed; in the Team Create place, **saved on the user's word (version 479)**, not published. Replaces the Index and leap parts of the entry below.
- **Index** (the user: "Just leave the arrow and the yellow border", "only … the first time", after that only the "!"): the callout, the goal
  line and the lesson's words for a claim are gone. Until the player has claimed once (`IndexPaid`, from what their Book holds, so a
  saved Book keeps it) an arrow points at the Index button with the ring round it, and in the window at CLAIM ALL
  (`LessonPrompt.arrow`). The caught plate says where to claim only until then. `IndexOxygen` is gone.
- **Leaps:** one every 1.3 to 3 s, at most 3 at once, each `Apart` 80 from the last 6 s's (but `Near` 4 %), none of the last 4 kinds
  again, a school (3 or 4; two for kinds of two) only `Schools` 4 % of the time. Measured: 22 fish in 55 s (were 26 in 20), one school of 3, every other fish 67
  or more from the rest.
- **Checked with the mouse:** the button, CLAIM ALL (+318 for three), then a new catch: only the "!". **A trap:** the first sync left Config
  behind without a word; read a changed script back. **Owed:** a phone, the plate by eye.

## 2026-11-25 · The lesson's arrows, the leaping fish, the Index made obvious (game code, the user's PC)
**State:** pushed; in the Team Create place, **saved on the user's word (version 479)**, not published. Lint clean, no errors of ours in the console.
- **Index** (the user: keep claiming there, "more obvious that the player has to go to index"): while there is something to claim on
  the dock, a yellow callout "CLAIM +n" points at the Index button with a ring beating round it (`HubButtons`, pressing it opens
  the Index); the goal line and the lesson's last step say OPEN THE INDEX TO CLAIM +n OXYGEN; the caught plate says
  NEW CATCH +n: CLAIM IN INDEX. The n is what would be paid, aura and all (`IndexOxygen`, `IndexService`). For the UI chat: yours,
  changed on the user's word.
- **Arrows** (`UI/LessonPointer`): the trail starts at our feet every frame and is straight unless something solid is in the way, then
  bends only at corners it needs; it lies on top of whatever is seen there (the DIVE IN strip). [First minutes](design/first-minutes.md).
- **Leaping fish** (`HubLeapController`, `Config.HubLeap`): they face the way they go; 18 kinds by weight, mostly small ones in schools of 1
  to 4, a great one now and then; random open-sea spots; time, height and splash by length. `Lib/Splash` has `Splash.scenery` (scaled, its
  own cap `HubLeap.Splashes`; a player's own splash is as it was). **Off:** `Config.HubLeap.On` 0.
- **Measured:** 26 leaps in 20 s, none backward, over about 200 by 265 studs, 60 fps; trail dead straight from the spawn and on top of the
  strip (y 1.4); one bend behind Fuse, Sell, Auras and Sub; it follows a strafe within a frame.
- **Owed:** by hand (walking, the callout pressed, the sounds), the caught plate by eye, a phone. From right behind the Sell and Auras
  stalls' posts the engine's own path runs close by the post.

## 2026-11-25 · The subs checked again after the merge: nine tiers, the gate and pick-up, the shop (NULLROOM c1, Hugo's PC)
**State:** pushed: one new check, one sheet, notes. **No `src/` change,** nothing uploaded, the place left as it was (Edit, no test parts,
`full_check.py all` all good). All of it: [sub models](design/sub-models.md), "Checked again after the merge".
[The sheet](attachments/c1-subs-nine-and-shop.jpg): nine tiers on a trip, the game's own view, and the shop.
- **Passed on all nine:** rider and seat 0.00 off, propeller, wake, beam, sign, cards whole (PC and phone size), `picks_check.py` as its
  last log, `card_fit`, `sign_fit`, `screw_check`. The window was live: no stale stills. In sub-models rows 35 and 36 are put right
  and 119 and 132 noted as old; the piece counts in `sub-creature-options.md` (76 and 92) are still stale.
- **New:** `tools/studio/sub_clear_check.py` (`install`, `run [tier,fish,size,side ...]`, `remove`, `sums`): the sub's clearance from
  the map, the camera and the rider, from the hire to 1.5 s into the run. Run `fish_sub_check`'s rules: one playtest, your own.
- **Found, Hugo's call (nothing changed):** tier 9's kraken head goes through the rider and hides them for about 0.3 s at the pick-up;
  its nose is 4 studs in the lane's wall there from the lip's ends; its top breaks the surface by 2.9 as a run begins; every tier comes
  up through the walls at the lip's ends (out of the rider's sight, not of other players'); on a great white tiers 1, 8 and 9 clip one or two corals.
- **Owed:** by hand, two players, a phone, the arrival's and the drop's clearance.

## 2026-11-25 · Auras: the flame, buying, the prices, no bubbles behind the cards (NULLROOM a1 and v2, Hugo's PC)
**State:** pushed: `aura-build` merged with main (the dives and the sub hop, the entry below), with what Studio showed put right.
`full_check.py all`: all good, no errors, the place equal to the repo after (one Config comment synced last, `place` run again). **Nothing is uploaded, and Hugo's place is not saved** (Ctrl+S by Hugo). Everything is in
[auras](design/auras.md), "Built". **To turn off:** `Config.Aura.Flame` 0 (the old look), `Config.Aura.On` 0 (no buying).
- **For the tuning chat, the price change (yours to change):** draft 2's ladder ($100, $5K, $75K, $1.5M, $30M, $750M, $20B,
  $500B, $12.5T, $300T, $5Qa, $100Qa) is replaced by $100, $2K, $40K, $800K, $15M, $300M, $6B, $120B, $2.5T, $50T, $1Qa,
  $20Qa in `Config.Aura.Prices`. Why, and the table beside the seahorse, the subs and the stages:
  [progression](design/progression.md), "The aura prices". `rad_economy.py` reads Config now
  (`--prices --hours 90`; `--draft2-auras` for the old ladder). Land 10 moves from 21.9 h to 21.2 h. **Not re-run: the packs;**
  Ember is $2.5T now, and the $75T pack was fitted to it at $12.5T.
- **The server** (`AuraService`): the next tier only, on the dock, near the stall's ring, price taken once, saved part "Aura"
  (saving still off), worn at once. The aura multiplies `TrainService.gain` only; the upgrade sign shows it.
- **The flame** (`Shared/AuraFlame`, `Lib/AuraBeams`, `AuraController`): `Config.Aura.Flame` 0 is the old look. **A live game
  draws the old look until the six pictures in `art/ui/aura_flame/upload` are uploaded** (Hugo's yes) and their ids are in
  `Auras.Pictures`. Studio needs `python tools/auras/flame_pics.py` (no restart was needed on 2026-11-25).
- **The shop** (`AuraShop`): the stand-in bubbles that sat behind every picture are gone (found by the entry below), prices
  and refusals shown. Tiers 2 and 10 are called Shell and Urchin now, the cards' tints are the pictures' colours.
  **A known mismatch:** the old look still draws draft 2's colours (`Build[1..12]`): white foam under the coral Shell card, mint and
  violet under the magenta Urchin. A live game shows that until the flame's pictures are uploaded.
- **Checked offline:** `tools/auras/aura_test.luau` 61 of 61, StyLua, selene, the type checker on the changed files, a Rojo build.
- **Put right in Studio (v2):** the pictures were upside down and ran wrong (`Aura.Turn` 2, `Scroll` -1); lines at the body's
  joints, now thin (one push, `AuraFlame.Behind` -1.1; Beams curve straight up out of a joint). [Stills](attachments/auras-in-game.png).
- **Checked in Studio:** `aura_check.py run`, 0 faults: tiers 1 to 10 bought through the real remote; out of order, far off, too
  few coins and junk refused; the coins right to the unit; the twelve card prices as `Config.Aura.Prices`; no bubble or glow behind
  a picture; all twelve drawn. Cost: 10, 26 and 47 draw calls for tiers 1, 6 and 12 (many together on a phone: not tried).
- **Known, left:** faint level hairlines remain across the flame, probably at the joints (the title of `18156f8` says none: wrong). At
  tier 12 from a steep camera some magenta is drawn over the wearer (an arm, a hat's brim). A bubble at the feet can be cut by the floor.
- **Needs Hugo's yes to upload: the six files in `art/ui/aura_flame/upload/`** (`aura_flame_f1_t2`, `aura_tip_f1_t2`,
  `aura_streaks_f1_t2`, `aura_lick_f1`, `aura_bubble_f1`, `aura_arc_f1`; ids into `Auras.Pictures`), **not the plain ones beside it:** with
  the ids set `Config.Aura.Turn` does nothing and the plain Flame, Tip and Streaks come out upside down. And the cards'
  one sheet, `art/ui/auras/aura_icons.png` (id into `ICONS` in `UI/AuraShop`).
- **Owed:** by hand (a click on a card, the sounds), the flares and the burst by eye, two players, a phone.
- **Not mine:** `tools/index/index_test.luau` fails 3 checks on `d7c958b` too (the land-set reward was retuned there).

## 2026-11-25 · Every fish dives, the hop from the fish onto the sub, the ticket gone (NULLROOM v1, Hugo's PC)
**State:** pushed: branches `fish-dive`, `fish-sub` and `index-ticket` merged on d7c958b, with the fixes found in Studio.
`full_check.py all` on it: all good, no errors, the place equal to the repo after (Config's comments synced last, `place` run again). **Hugo's place is not saved**: Ctrl+S by Hugo.
**The hop from the fish onto the sub is about to be replaced** (Hugo, 2026-11-25: the hop in mid-air; branch `air-hop`). This one
stays as the tag `backup-underwater-hop-final`. Don't polish it.
- **What changed.** A rider on any ride fish who runs off the lip dives with it ([the leap on a fish](design/dive-in.md)). With a
  sub and a land picked, the fish carries you out, you hop across, it weaves left and right beside the sub and is back for the kick
  ([submarine](design/submarine.md)). The "SUB > land" ticket at the left edge is gone. No Index ring is in the place.
- **Found in Studio and put right:** the rider thrown up to 480 studs off at the kick's end (a race main had too; `SubController`,
  `Seated`); the player's own fish faded in from nothing at the swap (`ArriveController`); the camera cut from the dive to the trip;
  the gate's beam stopping the tallest fish's riders (`Lib/RiderGate`, client only).
- **Dials, and off:** `Config.Dive.LeapMounted` 1 (0: a ridden fish drops in as before; its numbers `LeapMounted…`);
  `Config.Sub.Escort` 1 (0: the fish only swims up at the end, as before; its numbers `Escort…`); `Config.Equip.GateFrom` 48 (0:
  the gate's beam stops everyone); `Config.Dive.Leap` (the player's own leap, not changed). The fixes to the throw and the
  fade-in have no switch.
- **Checked by script in Studio:** `dive_leap_check.py run` (on foot) and `run mounted-all` and more (14 kinds and sizes);
  `fish_sub_check.py all` (18 runs; what it still says FAIL to is listed in [submarine](design/submarine.md));
  [stills](attachments/fish-dive-and-sub-hop.png); offline `fish_dive_check` parts 1, 3, 4, 5: all pass (468 of 468 dive), before
  the last two fixes, which it does not read.
- **Not checked:** by hand, on a phone, two players (others see the fish by the same sums). Part 2 of `fish_dive_check` and
  `escort_check` were not run again on the merge. Great White's nose turned 17 degrees at the swap in one run of three; the
  Colossal Blue Whale's saddle moved 4.65 studs in one. At takeoff the Colossal whale's antlers fill much of the view.

## 2026-11-24 · Subs 8A and 9A, the screw's bubble trail, merged with the second hunt's fixes (NULLROOM s2, Hugo's PC)
**State:** pushed, main `8f82bd3` (the branch `subs-8a-9a-bubbles` merged with the partner's `9b25376`; the auto-push sent it at
18:41). `python tools/studio/full_check.py all` on it at 18:45: all good, no errors, the place equal to the repo before and after.
**Hugo's place is not saved** (it holds the merged `src/`, the two new sub models, no check helper): Ctrl+S by Hugo.
- **What changed:** tier 8 is 8A (the Sea Scorpion, `VentCrawler`), tier 9 is 9A (the gold hull held by a kraken, `AbyssKing`), both
  with the screw; a bubble trail right behind the screw, on every sub by the code (no tier is left out; seen on 1, 8 and 9) (`SubController`, numbers `Config.Sub` `Wake…`: `WakeMost` 36,
  `WakeSpread` 24, `WakeSize` 2.6, `WakeSizeEnd` 1.4, `WakeSee` 0.1); the shop cards' camera rows for the two (`SubPanel` `SHOTS`,
  `python tools/subs/card_fit.py --check` passes after the merge). This work changed no sub's name, price or speed; the prices now
  charged (`Sub.Prices`, `Sub.Free` 0) came with the partner's `9b25376`.
- **The models are local files, not uploads:** a place shows the old tier 8 and 9 until
  `python tools/subs/install.py runner VentCrawler AbyssKing` (Hugo's PC, again after Studio updates itself) or
  `python tools/subs/install.py <studio_id> VentCrawler AbyssKing` (the other PC) has run in it.
- **Checked in Studio before the merge (the worker before me):** trips on tiers 1, 8 and 9, the little sub over the stall 82 of 82,
  nine name signs unclipped with edge, drop and shine, the blur disc on all nine (`picks_check.py`, the checks owed for `8644e36`).
- **The aura shop's "4 of 12 pictures loaded" is the check, not the game:** only the four cards inside the window load at once;
  scrolled through, all 12 load (`work/s2c/aura_probe.log`). **Found on the way, for whoever has the aura shop:** the stand-in glow
  and bubbles never hide once a picture has loaded (`AuraShop.icon`: the swatch's `Visible` read true on all 12 with `IsLoaded`
  true, and `work/s2b/aura-shop.jpg` shows it; likely the `IsLoaded` change signal never fires, not tested), so every picture sits
  on its glow. Not changed.
- **What ran after the merge with `9b25376`:** only `full_check.py all` (its sub trip is tier 1), `card_fit --check`, StyLua and
  selene. The trips on 8 and 9 and `picks_check.py` ran on the branch before it.
- **Not done:** `work/s2b/little-sub-8-9.jpg` shows the two new models in colour over the stall (no white blob), but cut by the
  picture's bottom edge: no good still of them yet. Stale: `docs/design/sub-models.md` rows 35, 36, 119, 132 and the piece counts in
  `sub-creature-options.md`. 9A is 4,532 triangles (32 over). The Rojo plugin was not connected in Hugo's Studio: the merged `src/`
  went in through `python3 tools/ui/catch_show/sync_src.py`.

## 2026-11-24 · The second hunt's fixes and the user's picks (game code, the user's PC)
**State:** pushed; the place saved with it (version 472). Played by script, no errors: numbers and the UI only,
**Studio was not drawing 3D, nobody has heard the sounds, no phone**.
- **The user's picks:** carry 100 with the best seven in the bar (`Tame.Carry`, `Config.finer`; Hands rows now `{id, size, variant, key}`);
  subs priced (`Sub.Prices`, `Sub.Free` 0); colours rarer and paying more (`Config.Variant`, `VariantIncome`). Decisions has them.
- **The reward loop:** income shown as you deposit and on the HUD, STORED / EQUIP BEST with what it would add instead of +$0/s, the
  catch plate names its size, colour and Index reward, SO CLOSE! (`Tame.CloseFrom`), a next-goal line on the dock (new
  `GoalController`), TANK STAGE n!, green signs when affordable and NEED $x when not, sounds for buying, selling and refusals, a
  SOUND button, haptics, coloured slots (`Kit.variantFill`), `Index.SetOxygen` 5 and `SetCoinSeconds` 2500, the lock passes over fish
  too strong for you in a close call (`Lock.StrongAside`).
- **Errors:** a copy of your own fish left in the water could be tamed (attribute `Own`); a reset kept the dive's tamed list; Grab and
  Land 20 a second at most; the hub's leaping fish waited for the dock; the sticks; the tank ride's hold; a ninth player gets the next
  tank left free; the sub bought twice; the phone's small buttons; WALK CLOSER!.
- **UI chat, your files changed:** `Banners`, `CatchShow`, `CaughtText`, `DockNotes`, `HubButtons`, `IndexPanel`, `Kit`, `Slots`, `StatRows`,
  `SubPanel`, `TankPanel`, `TankPrompt`, `UpgradeSign`. CatchShow's button is `ShowHit` now (was `Hit`).
- **Tuning chat:** re-ran `SetOxygen` 5 with its model (now reading `VariantIncome`, `Index` and `Sub.Prices`): needs, sub prices and packs stand; land 10 comes earlier, 105 -> 67 h without auras ([progression](design/progression.md)).
- **Still open for launch:** saving is off, and the Index is not in SaveParts.

## 2026-11-24 · The fixes after the play passes (game code, the user's PC)
**State:** committed on top of the merge of Hugo's (`d3de002`), not pushed by hand. In the open Studio (synced, not saved).
Played by script: numbers and the UI only, **Studio was not drawing 3D, and nobody has heard the sounds**.
- **Now on (tuning, first minutes):** `Config.Lesson.On` 1. `Config.Fail.DROWN`, `HoldBlack`, `FadeIn`, `DrownFade`, `Ragdoll.Time`
  shorter (out of air to the dock 2.8 s; the old values in their comments). New: `Config.Sounds` (`SoundController`: music, sea,
  underwater, hop, catch, deposit, click), `Config.HubLeap` (`HubLeapController`: a 44-stud fish leaps past the gate every 9 s),
  `Config.rate`. Off switches: `Lesson.On`, `HubLeap.On`, the Sounds volumes.
- **UI chat, your files changed:** `Banners`, `CatchShow`, `CaughtText`, `DiveScreen`, `HubSigns`, `IndexPanel`, `Kit` (`Kit.rate`,
  "$x/s" everywhere), `SellFish`, `Shop` (`arrow` drawn until the atlas is uploaded: the Studio file is gone after an update),
  `Slots`, `StatRows`, `SubPanel`, `TankPanel`, `TankPrompt`.
- **Map chat:** in the open place the Fuse stall stands 18 studs back (pivot z -119.6): its ring lay on the spawn. `hub_kit.py` is
  not changed.
- **For whoever has the Index:** its finds and claims are not in SaveParts.

## 2026-11-23 · Eaten and drown fixes, the leap on a fish, riding out of the tank, bought Oxygen at the dock (game code, the user's PC)
**State:** in the working tree, carried by the vault sync; in the open place (3b999aa2), unsaved by me. **Everything new
is off in the file** except the two marked live.
- **Live:** `AquariumService.give` with coins only no longer rebuilds the shown fish; **Oxygen bought off the dock is
  banked** and joins the max at the dock (`RideService.grantOxygen`, `Banked`; the user: "At the dock",
  [Decisions](Decisions.md)); `trainedOxygen` counts it at once. `AquariumService.dump` keeps its Fish list while the
  fish are the same.
- **Off, written, not played** (Studio ran at 15 fps, window covered): the eaten and drown fixes (`Fail.MouthFromModel`,
  `Arrive`, `Smooth`, `EatSmall`; `Death.UnderWater`): [riding feel](design/riding-feel.md), last section.
- **Off, played once by script at 15 fps:** the leap on a fish (`Dive.LeapMounted`): [the dive-in](design/dive-in.md),
  "The leap on a fish"; riding a fish out of the tank through the gate (`TankRide.Out`, check 22 of 22):
  [equip](design/equip.md).
- **Checks:** `tools/studio/fail_eat_check.py`, `fail_capture.py`, `fail_mouth_table.py`, `dive_leap_check.py`
  (`run mounted ID:Size`, `run mounted-unequip`), `b4_tank_ride_check.py out`. On this PC they drive Studio through
  `RpgGame/tools/studio/studio_mcp.py`; on Hugo's through studio-runner.
- **Next:** with Studio's window visible, run the fail and drown checks and the dive's frame times, two GIFs for a look,
  then set the passing dials to 1.

## 2026-11-23 · The early lands' prop colours, and litter on the hub's first ledge (Ride a Fish map, the user's PC)
**State:** committed, not pushed by hand (the sync carries it); in the Team Create place (3b999aa2), **saved on the user's word (version 433)**. Nothing moved or reloaded.
- **Colours:** the props of lands 1 to 4 (18,005 bricks): colourway by place, tone by form, stone from the walls. Why and
  the numbers: [colour](design/colour.md), "A bit less random".
- **The ledge:** 136 bricks, `Dock/Dressing/Ledge` ([hub review 2](design/hub-review-2.md), "The first ledge's litter").
- **Hugo's place needs both,** in Edit: the 11 files of `tools/studio/prop_recolour/` and `tools/studio/hub_only.luau`
  (`node tools/studio/run_luau.js <id> <file>`). Each file says what it painted; "left alone" should be 0. Or wait for the save.
- **To put the colours back:** `tools/map/prop_recolour_luau.py <new parts.json> <old parts.json>` (the old one is in git, `db2b0cc`).

## 2026-11-24 · The first minutes, polished, still off (the first-minutes side chat, the user's PC)
After the user's try by hand. In the vault's sync commits; in the open place (3b999aa2), not saved. `Config.Lesson.On` is 0;
that place's `LessonTest` is on.
- **`UI/LessonLine` is gone** (delete it from any place that has it), `UI/LessonPrompt` is new; `LessonController`,
  `LessonPointer`, `LessonService`, `Config.Lesson`, `UI/DockNotes` (`lesson`), `StallController` changed. What was cut, kept,
  checked and not: [first minutes](design/first-minutes.md), "Built".

## 2026-11-23 · The first minutes, built and off (the first-minutes side chat, the user's PC)
A new player's line, pointer, first-fish rule, deposit arrows, goal bar and counted steps. **Off: `Config.Lesson.On` 0.**
In the vault's sync commits (no hand-made push). StyLua and selene clean on its files, Rojo builds.
- **New:** `Services/LessonService`, `Controllers/LessonController`, `UI/LessonLine`, `UI/LessonPointer`, `Config.Lesson`,
  `Config.firstFish`, `Config.lessonGoal`, `tools/studio/lesson_check.py`. **Seams:** `RideService` (`FirstFish`, `OnTamed`),
  `FishService` (`nearest`'s test, `put`), `Lib/Lock` (`Allow`), `UI/HopButton` (`hold`), `UI/DockNotes` (`words`).
- What it does, what was checked and what wasn't: [first minutes](design/first-minutes.md), "Built".

## 2026-11-23 · The dive leap, on for everyone (Ride a Fish game code, the user's PC)
The user: "make a sick dive animation for when the player jumps into the water initially from the dive stand."
**State:** in the vault's sync commits (no hand-made push). StyLua clean, selene 0 errors. `Config.Dive.Leap` is 1 since the
user said "switch that on for everyone" (with it at 0 nothing changes: reviewed and played). **Pull before editing `src/`.**
- **New:** `Controllers/DiveController` (the trigger, the arc, the camera, the splash watcher), `Lib/Splash`, the `Leap…`
  dials in `Config.Dive`, `tools/studio/dive_leap_check.py`. Seams in `RideController`, `JumpController`,
  `AnimController` (the leap pose), `Lib/State`, `Lib/Fx` (`burstKept`), `SandboxController` (N panel rows).
- **Nothing on the server changed.** The rule for being in the water is as it was.
- **Where it stands and what is not known:** [the dive-in](design/dive-in.md), "The leap". Played by script only.
- **To switch it off:** `Dive.Leap` 0 in `Config.Dive`, or in the N panel in a Play.

## 2026-11-24 · The three picks: the sub's name sign D, the fish-rider aura pictures, the screw propeller (NULLROOM Boss, Hugo's PC)
**State: pushed by hand at Hugo's "merge push and pull all changes"; NOT run in Studio.** Branch `picks-screw-text-icons`
(`839794e`, `c5ce982`, `86be301`), a plain fast-forward on `8c8d008`. The Rojo build passes, selene 0 errors (the three old
warnings), StyLua clean. Neither `full_check.py all` nor `picks_check.py` was run: a playtest had been open in Studio since about
05:35 and was left alone. Run both next (how: the head of `tools/studio/picks_check.py`), and look at the sign's scaled edge and at
the water hiding names.
- The sub's floating name is D; the propeller on all nine subs is the screw, with its turn rule and blur disc, and the shop cards
  turn theirs ([sub propellers](design/sub-props.md), [sub models](design/sub-models.md)).
- The aura shop's cards show twelve fish-rider pictures ([UI](design/ui.md)). **Not uploaded to Roblox**: only Studio on Hugo's PC
  has them; anywhere else the cards keep the old bubble picture.
- Place file not saved. To take it out: revert `86be301`, `c5ce982` and `839794e`, newest first (untried).
- Not in this push, waiting on Hugo: the flame aura and the old aura drafts, the six icon options, the creature subs for tiers 8 and 9.

## 2026-11-24 · The hub: stalls open by standing on their ring, a little sub over the Sub stall, the Index, four shopkeepers (NULLROOM worker h4, Hugo's PC)
**State: in the game, pushed by hand.** Three branches merged one at a time onto `6467c31`, each with `--no-ff`: `sub-stand-ring`
(h1, `d41f35a`), `index-panel` (h2, `52e021d`), `hub-keepers` (h3, `519745f`); then this commit (the Studio check, the stills, the
notes). No conflict in `src/`. `SubPanel` keeps the card cameras of 2026-11-23 (`SHOTS`), and `SubController` is main's file byte
for byte (the behind-only camera). StyLua clean, selene 0 errors (the three old warnings), the Rojo build passes, the offline
tests of the three branches pass. Hugo's place has the merged `src/` (put in by `tools/ui/catch_show/sync_src.py`, Rojo was not
connected; `full_check.py place`: 104 of 104 script files the same bytes), no helper left, **not saved**: the open place runs the new game, the file on disk still holds the scripts of its last save
(nothing else is new in the place: the keepers, the little sub and the Index are built by code at run time). So: Ctrl+S in
Studio, or after the next opening `python tools/ui/catch_show/sync_src.py` (or Rojo) before Play. Nothing uploaded to Roblox.
**To take a piece back out:** `git revert -m 1 519745f` (the keepers), `git revert -m 1 52e021d` (the Index), `git revert -m 1
d41f35a` (the rings and the little sub). None of the three was tried.
**What changed for the player:**
- **Sell, Auras and the Sub stall open when you stand on their ring and close when you walk off** ([submarine](design/submarine.md),
  step 1; [UI](design/ui.md), top section). No E prompt anywhere near them. The X shuts the window until you step off and on
  again. `StallController` does it (it looks every 0.05 s); the server still checks you are near (`Config.Sub.Near` 30).
- **A small copy of your equipped submarine floats and turns over the Sub stall** (the Bathtub when you have none):
  `SubStandController`, on each player's own machine. It swaps within a quarter of a second of equipping another.
- **The Index** (the blue hub button): every kind by land, dark until caught, a first-catch reward to claim for each kind, a set
  reward for each whole land, CLAIM ALL, a "!" on the button while something waits. A kind counts as found once you carry one (tamed on a dive)
  or have one in your tank; the server looks, nothing is taken on the client's word. Claims are taken on the dock only and paid once, by the server (`IndexService`). **Every number is a
  DRAFT** (`Config.Index`).
- **Four shopkeepers** behind the stalls (fishmonger at Sell, sea mystic at Auras, deep-sea diver at the Sub stall, octopus
  tinkerer at Fuse): they bob, do a small action every few seconds, and turn head and shoulders to the nearest player inside 22
  studs, back to straight past 27. Built on each player's machine from `Shared/Keepers` (230 parts, 139 moving, one light), with
  the stalls' props ([hub models](design/hub-models.md), the keepers' section).
**Measured in Studio** by `python tools/studio/h4_hub_check.py` (its head says how; Hugo's PC, studio-runner, my own playtests,
the real walk at 28 studs a second, real time): **251 checks, none missed**, on one fresh playtest. Then `python
tools/studio/full_check.py all`: all good (24 steps; see the last point below).
| | |
|---|---|
| Rings (edge 5.75 studs from the middle) | open 3.76 to 4.41 from the middle (the walk covers up to 2.4 studs between two looks), close 9.45 to 9.63 (2.5 past the edge, plus that step); X keeps shut until off and on; the Shop button closes a stall's window; no prompt within reach; the ring's fill goes from 0.8 to 0.35 see-through while you stand on it; buying and equipping from the ring's far edge is accepted |
| The little sub (all nine) | the sub's own meshes; 2.5 studs over the stall's roof and 4.9 to 7.0 under the stall's name; turns inside a circle of 4.0; bobs 0.35; 19.9 degrees a second, the propeller 4.97 radians a second; no name sign, no light, nothing you can touch; equip swaps it within 0.25 s |
| The Index | 77 kinds, 10 lands; the button, the X, the Shop button and leaving the dock all close it; a fish put in the hand by the test door and a fish tamed on a real ride both mark their kind; Barracuda's CLAIM: +3,000 Oxygen and +$37.5K, once; land 4's set: +17,500 Oxygen and +$525K, once; CLAIM ALL: +85,000 Oxygen for 6 kinds, once; the "!" comes and goes; a claim sent from off the dock is refused (the line "Stand on the dock to claim", red) and pays nothing; the Shallows (11 kinds) scrolls, two-row lands do not |
| The keepers | bob 0.10 to 0.11 studs; the action moves the hand 1.1 to 2.6 studs; the head is on the player to within 2 degrees, 0.5 to 0.65 s after they come inside 22 studs, no step over 2 degrees in a frame, about 105 degrees a second at the fastest; follows you across; straight again past 27 studs; the tinkerer stands on the machine's base, 1.3 studs over the floor |
| Props | 2.6 to 4.9 studs clear of the rings, 6.0 to 16.5 under the names, 7.0 to 9.6 off the walking lines; none sunk into any of the hub's 450 visible parts; the little sub is 6.9 studs over the diver's head |
| Phone (844 x 390) | the Index, Sub, Sell and Auras windows are whole on the screen and their words fit; the smallest words are 9 px (the Index's tier line), 10 to 12 in the others |
**Stills** (the game's own player camera, turned only; never a camera at the submarine's side): each stall with its keeper and
props [Sell](attachments/hub-h4-stand-sell.jpg), [Auras](attachments/hub-h4-stand-auras.jpg), [Sub](attachments/hub-h4-stand-sub.jpg),
[Fuse](attachments/hub-h4-stand-fuse.jpg); each keeper looking at the player [Sell](attachments/hub-h4-keeper-sell.jpg)
([cut](attachments/hub-h4-keeper-sell-close.jpg)), [Auras](attachments/hub-h4-keeper-auras.jpg)
([cut](attachments/hub-h4-keeper-auras-close.jpg)), [Sub](attachments/hub-h4-keeper-sub.jpg)
([cut](attachments/hub-h4-keeper-sub-close.jpg)), [Fuse](attachments/hub-h4-keeper-fuse.jpg)
([cut](attachments/hub-h4-keeper-fuse-close.jpg)); the little sub, [the Bathtub](attachments/hub-h4-little-sub.jpg)
([cut](attachments/hub-h4-little-sub-close.jpg)) and [tier 5](attachments/hub-h4-little-sub-tier5.jpg)
([cut](attachments/hub-h4-little-sub-tier5-close.jpg)); the Index, [grid](attachments/hub-h4-index-grid.jpg),
[detail](attachments/hub-h4-index-detail.jpg), [at a phone's size](attachments/hub-h4-index-phone.jpg).
**For Hugo to pick** (each is one number or one word in `Config`, nothing waits on them):
- Which sub floats over the stall: now the one you have equipped, the Bathtub if none (h1).
- Does an aura multiply the Index's Oxygen? `Config.Index.AuraMult` 0 = no (now). Are Secrets shown dark in the Index?
  `Config.Index.Secrets` 1 = yes (now). A player with no tank gets the Oxygen only (h2). All the Index's rewards are DRAFT.
- The keepers under the awnings at play distance: the three at the stalls are small and in the awning's shade, and from the
  usual camera your own avatar covers the counter while you stand on the ring ([Sell](attachments/hub-h4-keeper-sell-close.jpg),
  [Sub](attachments/hub-h4-keeper-sub-close.jpg)); the tinkerer at Fuse reads well (h3's models; nothing rebuilt by me).
- The little sub is small beside the seahorse sign next to it, and tier 5 is pale against the grey wall behind
  ([cut](attachments/hub-h4-little-sub-tier5-close.jpg); h1's piece, `SubStandController`).
- The Index's smallest words are 9 px on a phone.
**Not measured:**
- Real draw calls with the keepers in (h3's number is an estimate), and stalls that stream in late (`KeeperController` looks for its stalls again on a timer;
  not tried with streaming on a slow link).
- Real mouse clicks and touches: the X and the hub buttons were pressed as their own listeners do.
- The three older scripts that open the sub shop (`tools/studio/s2_subs_check.py`, `tools/studio/m4_subs_shots.py`,
  `tools/ui/shop_kit/shop_client.luau`) were not run; the door they use (`SubPanel.toggle`) was, and opens and closes the shop.
- `tools/studio/e2_click_check.py`, line 223, still lets prompts under `Stations` pass, from when the stalls had E prompts. Left.
**One change to `full_check.py`:** its sub-trip step read the phases as soon as the sub let go, 0.8 s (`Config.Sub.Drop`) before
the phase ends, so it failed whenever its read fell inside that time (my first run: "Approach Pickup Ride Arrive Drop", no
end; the trip itself was right). It now reads on until the phase has ended (up to 5 s). Second run: all good.
**The partner:** had pushed nothing new when this went up (`git rev-list --left-right --count main...origin/main`: 0 0 before
and after). Pull, then `rojo serve` or `python tools/ui/catch_show/sync_src.py` for the new code.

## 2026-11-24 · The submarine's camera is behind in every phase; the gate's kelp see-through on a trip (NULLROOM worker c2, Hugo's PC)
**State: in the game, pushed by hand.** `862ff88` (the camera, written by worker c1) and `5f18f3f` (the gate's kelp, found while
measuring) were measured in Studio, taken back out by `745daa1` at 02:25 while nobody had passed them, and put back by
`b00d12a` at 02:42 (a plain revert of `745daa1`) once the reviewer passed both: `SubController.luau` is the measured file byte for
byte (`git diff 5f18f3f -- src` is empty), so it was not measured again. Only that file changed in `src/`. StyLua clean, selene 0
errors (the three old warnings), the Rojo build passes; Hugo's place has the same `SubController` (put in by
`tools/ui/catch_show/sync_src.py`, Rojo was not connected), no helper left, **not saved**.
**To take only the kelp change back out** (the camera stays behind; the green wall in the pick-up is back):
`git show 5f18f3f -- src/client/Controllers/SubController.luau | git apply -R --index`, then commit (tried in a throwaway
worktree; it gives `862ff88`'s file). A plain `git revert 5f18f3f` stops on a conflict in the design note. To take the whole
camera back out: `git revert b00d12a`.
**What changed for the player** ([submarine](design/submarine.md), "The camera is always behind"; Hugo, 2026-11-23: "make sure it
doesnt implement the camera on the side ever"):
- The swim and the pick-up: the camera is behind you on your own line (10 to 18 studs back, then to 24), not ahead and to the
  side looking back. The arrival and the drop-off: behind the sub on its line, 30 studs, 36 when your fish swims up beside it.
  The run, the easing, the pull-in and the hand-over to the hop and the saddle are as they were.
- **New, not seen by Hugo:** on your own trip the kelp curtain under the dock's lip is see-through on your own screen from the
  first frame until one second into the run (`SubController.gateKelp`). With the camera behind you the kelp hung in front of it
  for half the pick-up ([before](attachments/subcam-kelp-before-fix-pickup.jpg), [after](attachments/subcam-behind-fish-2-pickup.jpg)).
  To take only this back, see above.
**Measured** by `python tools/studio/sub_camera_check.py` (Hugo's PC, studio-runner; my own playtests; every frame of each trip
from the game's own camera; logs in `work/subcam/`, not in the repo), calm frames, the old camera in brackets:
| | sideways off the line | off straight behind | behind |
|---|---|---|---|
| Swim (Approach) | 0.00 to 0.02 studs, 0.1 in the shake (5.0) | 0.1 degrees, 0.6 in the shake (161.6: in front) | 10 to 17 studs (15 ahead) |
| Pick-up | 0.00 to 0.02, 0.6 in the shake, 0.7 at the lip's end (8.4) | 0.1, 2.1 in the shake; 6.5 at the lip's end (161.6, swinging round) | 14 to 20 |
| Run, land 2 | 5.1, 5.3 in the shake (5.1) | 8.1, 8.4 in the shake (8.0) | 19 to 37 |
| Run, land 10 | 10.8, 13.2 in the shake (9.7, 13.3) | 16.9, 21.0 in the shake (15.1, 21.1) | 20 to 38 |
| Arrival | 2.3 (6.3) | 4.0 (11.7) | 30 to 36 |
| Drop-off (with a fish) | 1.4 (6.4) | 2.2 (12.0) | 36 |
- Trips: sub 1 to land 2 and sub 9 to land 10, each with and without a fish, and two from the very ends of the dock's lip; walked
  off the lip, real time. Every measured fish trip was cued Kick and ended Riding on the fish; every other was flung into the hop and ended Riding.
- The hand-over (the three frames before and eight after the sub lets go): under 1 degree of turn in a frame on the old camera and the new, and at most
  2.4 studs of move against the rider (3.1 on the old).
- The kelp, after `5f18f3f`: between the camera and the rider on 27 pick-up and 6 to 12 run frames, solid on none; solid again
  from 3.55 s; the numbers above unchanged.
- The shake moves the camera up to 0.6 studs off the line in the pick-up (the same shake as before).
**Over the check's own limits, left as they are (the reviewer: they do not break "never at the side"; Hugo's call):**
- **The run on land 10** swings 17 to 21 degrees off the sub's nose for 7 or 8 frames of about 375 (limit written before the
  runs: 15). Old code: the old camera reads -21.07 degrees at the same instant the new reads -21.01. The nose turns at up to
  350 degrees a second on those bends and the eased camera does not follow it.
- **Gone in at the very end of the lip** (5 studs from the lane's wall): the wall holds the camera 8 to 11 studs behind you for
  the whole swim and 4.5 at the seat ([still](attachments/subcam-behind-lip-end-pickup.jpg)); the run then reads 15.0 to 15.7
  degrees for a moment (three trips), and one shaken pick-up frame 6.2 to 6.5 (limit 6) on two of the three. Never to the
  side, close. Old code, the same entry, two trips: the run reads 16.0 degrees calm and 18.8 and 23.8 in the shake, so the
  run was over there before this change too.
**The check's lines were moved twice after the first runs, and one count added** (said in the script): the pick-up is
read against your own line (the line the camera follows), not the sub's nose, which is 6.9 degrees off the lane on the
pick-up's first frame; after the sub lets go the camera is read against the way the sub was going, not the way you travel,
which the hop's hook bends by 50 degrees; and the one or two frames before the sub's camera has the view (the dock's own
camera, old code too) are counted, not judged.
**What the stills and the counts do not show well:** in `subcam-behind-fish-2-pickup.jpg` you are almost invisible through
the water's surface (the check's "rider in view" only says you are on screen, not that you can be made out); in
`subcam-behind-fish-1-approach.jpg` the name over your head covers you; your fish is in the picture on 68 to 72% of the
arrival's frames (the old camera: 73%), and on all of the drop-off's.
**Not done, not looked at:** a play by hand; a phone; other players' trips seen from the dock; the leap off the dock
(`Dive.Leap` 1). The dock still pulls the camera in at the pick-up (20 to 14 studs, one step of 2 studs): open in the note.
**Stills** (the game's own camera, one a phase): `docs/attachments/subcam-behind-nofish-1-approach.jpg` to `-4-arrive.jpg` (a
flung trip's drop is two frames, so none), `subcam-behind-fish-1-approach.jpg` to `-5-drop.jpg`, `subcam-behind-lip-end-*.jpg`.
**On the partner's PC:** pull; with Rojo connected nothing more, else `python tools/studio/sync_src.py <studio_id>`. No map
file changed, no load needed. `sub_camera_check.py` runs through Hugo's studio-runner only.

## 2026-11-24 · The four pieces below pushed; one full scripted play passes; a one-command check for it (NULLROOM worker m5, Hugo's PC)
**State:** pushed by hand, `main` equal to `origin/main` (`git rev-list --left-right --count HEAD...origin/main`: 0 0). The partner
has pushed nothing since `706ea31` (pulled 19:25 on 2026-11-23): nothing to merge, no conflict, no map file changed, so no map load.
The four pieces under this entry (m1 to m4) were already in the repo by the sync on Hugo's PC (its last commit `a21893f`, 00:46);
this push adds `tools/studio/full_check.py` and these notes. No file of `src/` changed in it. StyLua clean, selene 0 errors (the
three old warnings), the Rojo build passes.
**Hugo's place against the repo, both ways and by content** (`python tools/studio/full_check.py place`): 179 scripts in the place.
The 99 script files of `src/` are there with the same bytes and nothing else stands under the three Rojo folders but the 78 creature
data modules, which return what their `src/shared/Creatures/*.json` hold (compared by contents; m1 had matched them by name). The
map's two own scripts (`Surface.WaterLook`, `Dock.HubLife`) equal what loaders 98 and 97 install. No `ZZ` helper, no switch left on
the workspace, ReplicatedStorage or ServerStorage, in Edit, the mouse free, the camera Fixed. The hand placing is still in (Fuse
22.71 studs from the kit's place, no Index: `hub_contract.luau` says only "no station Index"); `99_check` 104,628 parts, 917 of the
hub's models (432 parts are the eight Edit previews of the seahorse).
**One scripted play, no clock held and no look switch set, all good on its first run** (00:54, `work/full_check/run.log` on Hugo's PC):
- **Boot:** Plot2 handed out, on the dock; all 8 pens show the level 1 seahorse from its meshes, no old machine, no Edit preview.
- **Seahorse:** walking up seats you; 100 to 180 Oxygen in 5.2 s (5 ticks of 16); getting off stops it.
- **Sub trip:** sub 1 to land 2 through `SubService`'s test door, in by walking off the dock's lip: Carried, the phases Approach,
  Pickup, Ride, Arrive, Drop, then let go into the hop and onto a fish (Riding, at Z 1,751 in land 2). Sent home off it: no
  black, GREAT DIVE up a tenth of a second later.
- **Dive:** off the lip with no sub (`Dive.Leap` 0, as shipped): Dock, Free, Jumping, Riding.
- **Fail:** forced from that fish as out of Oxygen (`RideService.forceFail`), on real time: Drowning, "OUT OF BREATH!", the black
  whole with `RideBlack` at order 15 over `RideHud` at 5, home with the black still whole, the black gone 1.31 s after home
  (`Config.Death`: 1.3), and GREAT DIVE only then. This is m3's fix on the real 1.3 s, which its own check had held.
- **No errors** on the server or the client from boot on. Two warnings each side, all the known asset one (203785492).
**Not covered by it:** the fails that take the rider (Chomp and the like: m3's held run has them), the kraken's Wrap, the leap off
the dock (`Dive.Leap` 1), the shop windows, the tank, anything by hand or on a phone.
**New, `tools/studio/full_check.py`** (Hugo's PC, through studio-runner): `place` (the compare above), `install`, `run`, `remove`,
and `all`, which does the lot: place, install, Play, run, stop, remove, mouse and camera back, place again; exit code 1 on a miss.
About two and a half minutes. Run `all` after a merge that touches `src/`, before the push.
**On the partner's PC, to get all four pieces** (Studio open on the place, in Edit):
1. Pull (the Obsidian plugin does).
2. The code: with Rojo connected nothing; else `python tools/studio/sync_src.py <studio_id>`.
3. The seahorse and the hub: `python tools/studio/load_greybox.py <studio_id> greybox hub` (seconds; hand placing in the hub is
   kept). Read the lines it prints against the list in the m2 entry below ("On the partner's PC"), the content folder line above all.
4. Only if a sub shows as plain boxes (Studio updated itself since the subs were installed): `tools/subs/install.py <studio_id>`.
5. Save the place. Play: Hugo's seahorse stands on every pen; a fail goes black with only its words on it, then the dock and the HUD
   come up together.
Nothing else to run: m3 (the black over the HUD) and m4 (the sub shop's cards, Blue Streak's sign) are code only.
**Open, Hugo's to say** (asked by m1 to m4, none answered yet): the HUD dimming with the black during a fail, yes or no; how a sub's
name should show under water (the water's drawing hides it); whether the land title may lie over that name; a lift for Twilight Ray's
sign; the turned grass slab past the hub's back left corner; uploading the 12 seahorse models (a published game shows none until then).
**Not merged, each waits for its own task:** `sub-camera-behind` (c2), `hub-keepers`, `index-panel` and `sub-stand-ring` (h4),
`auras-draft-3`, `aura-icon-options`, `sub-creature-options`.
**Hugo's place file** (`~/Documents/RideAFish/ride-a-fish-map.rbxl`): last saved at 00:03 on 2026-11-24 (at Studio's restart), backed
up at 00:58 (`~/Projects/sharedDH-local/backups/ride-a-fish-map.2026-11-24-0058-before-m5-save.rbxl`, same hash). One Ctrl+S was
sent at 00:58:54 with Studio's window on screen and focused (read back before the key): **it did not register**, the file's time is
unchanged and no dialog opened. Not tried again; Hugo presses it. The file as it is on disk, read without Studio (lune,
`work/m5/disk_read.luau`), already holds the same 179 scripts as the open place (same bytes), the same part counts (105,546 in the
Workspace, 4,302 in ReplicatedStorage), the five stations with Fuse in its moved place, the 8 Edit previews, the 12 trainer levels
and the 9 subs, and no helper. Not compared: every property of every part.

## 2026-11-23 · The toy subs seen in the game; the shop's cards show every sub whole; the name sign raised (NULLROOM worker m4, Hugo's PC)
**Seen:** all nine toy subs build from their meshes in Hugo's place and carry their names
([over the stand](attachments/m4-subs-stand.jpg)); on a trip the rider sits on the seat and the propeller is in its ring
([the game's view](attachments/m4-subs-ride.jpg), [a test camera's](attachments/m4-subs-seat.jpg)). All of it:
[sub models](design/sub-models.md), "Seen in the game".
**Changed, `src/client/UI/SubPanel.luau`:** each card pictures its sub from its own camera spot (the `SHOTS` table; a place
without the meshes is framed by its boxes, `shotBy`). Tiers 5 to 9 were cut off or at the edge; now all nine are inside 0.9 of the
picture at PC size and at 844 x 390 ([before and after](attachments/m4-sub-shop.jpg)). The table is written from the GLBs by
`python tools/subs/card_fit.py --write`; **run `--check` after a sub is rebuilt.**
**Changed, `src/shared/SubModels.luau`:** `SIGN_GAP` 0.6 to 2 (tall pieces ran into the letters), and a name on a dark hull is
written in the tier's light colour (`SIGN_DARK`; only Midnight Hunter). **Corrected the same evening (the review, round 1):**
the 2 studs were not enough for Blue Streak in the riding view. Its tail fin stands 20 studs behind the sign, nearer the run's
camera, and covered the middle of its name on [the riding sheet](attachments/m4-subs-ride.jpg); the first report did not say so.
Blue Streak's row now has `SignUp = 5.7` (extra studs for its sign); the other eight are as they were.
`python tools/subs/sign_fit.py --check` works it out from the models and the run camera (4.7), and a measured trip added 1.
On ten trips with 5.7 nothing of the model stands in front of the name from the first second on; in the first second the fin
still crossed it on five of them (0.05 to 2.14 studs up the 3-stud sign, 1% of the frames at most). At its old height it covered
the name on 54% of the frames. The lift has two side effects: the name now sits where the HUD's land title is (the title's
letters over it on 71 to 78% of the frames; 1% on the one trip at the old height), and at the start of a dive it stands a stud above the surface.
**Tier 6 is left as it is and still clips for a moment:** Twilight Ray's tail reached 2.8 studs up its 3-stud sign on 2% of a
trip's frames (about a tenth of a second, one bend; four trips of five). `sign_fit.py` passes it with 1.4 studs of room: that
check is a floor for the sub level, not a promise for a trip. The review asked to keep the other eight; `SignUp` of about 3 in
its row would do it.
**State:** in the repo by the sync on Hugo's PC, nothing pushed by hand; in Hugo's place by Rojo (99 of 99 scripts the same as the
repo). StyLua clean, selene 0 errors (the three old warnings), the Rojo build passes. Nothing saved, nothing uploaded.
**Why the name is missing on a trip (found 2026-11-24, after Studio was restarted at 00:03):** the water's own drawing
(`tools/map/water_look.luau`, in the place as `Surface.WaterLook`: four see-through layers and, from below, nine sheets overhead)
is drawn over the name wherever it is behind it on the screen, though the name is nearer. A name shows only where land is behind
it. Tested on tiers 2 and 5 in the game ([the test sheet](attachments/m4-subs-name-cause.jpg)): set always on top the name shows;
with the water's drawing out it shows whole; with only the nine sheets out it shows washed out. Why the engine does that was not
looked into. **Not fixed: it is a look call for Hugo** (the name always on top, which then shows through fins, cliffs and other
subs; or the water's drawing; or leave it). The [riding sheet](attachments/m4-subs-ride.jpg) was retaken on the code as it is:
no name on tiers 1 to 4 and 7, whole on 6 and 8, part of it on 5 and 9. Separately, the HUD's land title has its letters over the
name's place on 26% (tier 2) to 78% (tier 5) of a trip's frames. The earlier "no part stands in front of it" was a bad test: it
never listed the water's layers. The sign keeps to the world's up while the sub dips and banks (it leans 5 to 11 studs off the
tower): tried turning it with the sub, which put the tail in front of the name on up to 39% of the frames, and put it back.
**Not done:** the fix for the hidden name (above); not played by hand; no real phone. Rojo was not connected after Studio's
restart: the place was checked against the repo by hand (99 of 99 scripts the same).
**The test camera:** the close views came from a camera at the sub's side that only the script used. Hugo saw it and does not
want a side camera on the submarine, ever. It is in no `src/` file and out of the place; the script no longer has it.
**To check again:** `python tools/subs/card_fit.py --check`, `python tools/subs/sign_fit.py --check`; in Studio
`python tools/studio/m4_subs_shots.py install`, Play, `gate` (stops with FROZEN if the window is not redrawing), `closes`,
`shop after`, `rides`, `probes 5 2 sets=plain,quiet+top,quiet+nowater+notitle`, `numbers`, stop, `remove`, then `sheets`.

## 2026-11-23 · The fail's black is over the HUD, so nothing comes up bright on a black screen (NULLROOM worker m3, Hugo's PC)
The bug: home from a fail, the Shop and Index buttons, the plus buttons and "GO TO YOUR TANK TO DEPOSIT" came up at full
brightness, and the Oxygen row, the land strip and the slots stayed bright, while the screen was still black (the 1.3 s the black holds and lifts at the dock).
**Cause:** the black was a frame on `RideHudFx` (order 4), and the HUD's screen `RideHud` (5) and the dock's screens (6 to 8) are
drawn over that. The dock's pieces switch on the moment the server puts us home.
**Fix:** the black has a screen of its own, `RideBlack`, at order 15 (`HudController`'s `BLACK_ORDER`): over the HUD and every
window, under the kraken's dark (39) and the fail's words (40), and under Studio's own panels (20, 21). Nothing else changed: the
words, the black's timing and the end-of-dive screen run as before (it still waits for the black to be gone).
**What you will see that is new:** during a fail the HUD dims with the black and is gone when the black is whole, where it used to
stay bright on it. The bubble words are untouched and alone on the black. Hugo has not seen this yet.
**State:** in the repo by the sync on Hugo's PC, nothing pushed by hand. Two files: `src/client/Controllers/HudController.luau`
(the screen) and `FailController.luau` (one comment). StyLua clean, selene 0 errors (the three old warnings), the Rojo build passes.
**Played by script in Hugo's place** (Rojo connected there now), no client error: Chomp (a taken fail, FailController's black), out of
breath and Throw (DeathController's black), and a clean dive. Stills: [Chomp, with the same moment as it was before](attachments/hud-black-chomp-2026-11-23.jpg),
[out of breath](attachments/hud-black-breath-2026-11-23.jpg), [Throw](attachments/hud-black-throw-2026-11-23.jpg),
[a clean dive](attachments/hud-black-clean-2026-11-23.jpg). Not played by hand; not tried on a phone.
**To check again:** `python tools/studio/hud_black_check.py install`, Play, `... run`, stop, `... remove` (it holds the black at the
dock so a still can catch it, and clears its switches in a `finally`).
**On the partner's PC:** pull; with Rojo connected nothing else, else `python tools/studio/sync_src.py <studio_id>`.

## 2026-11-23 · The seahorse trainer stays: the old toy machine is out of the map, the 12 levels install themselves (NULLROOM worker m2, Hugo's PC)
Hugo: his 12 coil seahorses everywhere, the old toy machine gone for good.
**State:** in the repo by the sync on Hugo's PC, nothing pushed by hand. StyLua clean, selene 0 errors (the three old warnings), the Rojo
build passes. In Hugo's open place and played by script (all good, below); **his place is not saved: Hugo presses Ctrl+S.**
**Nothing is uploaded to Roblox:** the meshes are still local files on each PC (Hugo's word is needed for an upload).

**On the partner's PC, to get it (about two minutes, Studio open on the place, in Edit):**
1. Pull (the Obsidian plugin does). Put `src/` in: Rojo connected, or `python tools/studio/sync_src.py <studio_id>` (two files changed:
   `TrainService`, `TrainerController`).
2. `python tools/studio/load_greybox.py <studio_id> greybox hub`
   The hub's files only (94 to 97, seconds; hand placing in the hub is kept), then the trainer step, then the hub's contract. Expect:
   - `917 in all` from the hub's last file (949 before: the old machine is out, 32 rows fewer);
   - `Studio's content folder: C:\...\Versions\version-xxxx\content (the running Studio's)`: **read this line.** The folder search
     is tried on Hugo's PC only (Linux). If it says NOT FOUND, or names a version that is not the running Studio's, run the trainer step
     by itself with the folder named (the `content` folder next to the running `RobloxStudioBeta.exe`):
     `set STUDIO_CONTENT=C:\Users\<you>\AppData\Local\Roblox\Versions\version-xxxx\content` then
     `python tools/studio/trainer_models.py <studio_id>` (a folder it cannot find is a failure with a `!!!` block, never "all there");
   - `trainer models: all 12 levels are in the place and their mesh files are on this PC` (after `installing: ...` when something was missing);
   - `trainer preview: level 1 on 8 plots`: Hugo's level-1 seahorse now stands on every pen in Edit;
   - `CONTRACT:` with no BAD line (Hugo's own place says "no station Index": he deleted it by hand).
   A block of `!!!` lines means the trainer is not whole; it says what to run.
3. Save the place (the models are in the place file). Play: every pen shows Hugo's seahorse on its coil; the Output has no line in
   capitals from `[TrainService]` or `[Trainer]`.
- **After Studio updates itself** the mesh files are gone from the new version's folder (the seahorses go unseen, and the client now says
  so in the Output): `python tools/studio/trainer_models.py <studio_id>` again. `--check` only reports.
- **A whole map load** (`python tools/studio/load_greybox.py <studio_id>`) ends with the same trainer step now.

**What changed and why** (all of it: [the trainer](design/trainer.md), "Staying in the place"):
- **Why the old one came back:** not the code (read the whole history since `516b0fe`: nothing had gone back). The kit built the old
  machine on every load, so it stood in Edit and was swapped only at Play; a place without `TrainerModels` fell back to the kit's toy
  without a word; missing mesh files left the seahorse unseen without a word.
- **`tools/map/hub_kit.py`** (`trainer_marks`), `art/map/greybox/hub.json`, loaders 95 to 97: each plot keeps only unseen marks where the
  machine stood (`TrainerSpot`, `TrainerRide` with its plate, `Toy` with `Body` and `Head`): the same names the game and
  `hub_contract.luau` read, so old and new maps both work and the partner's placing (9 ahead of the fence) is kept. Measured in Play:
  every plot's coil and seat within 0.001 studs of where they stood. `94_hub.luau` is unchanged.
- **`tools/studio/trainer_models.py`** (new): checks T1 to T12 and every mesh file, installs what is missing with `install_tiers.py`,
  shows level 1 in Edit (`tools/studio/trainer_edit.luau`, new: one locked model `TrainerStand` a plot, marked `EditPreview`; the game
  takes it away at its start). **`tools/studio/load_greybox.py`** calls it, and has the new `hub` mode.
- **`TrainService`:** takes the Edit preview away, and warns once, in capitals, when a level's model is missing.
  **`TrainerController`:** warns once when a level-1 mesh file does not load; and a fix: an upgrade's white flash stayed on the seahorse for
  good when its level changed again before the flash had faded (0.7 s; an upgrade is let through every 0.5 s).
- **`tools/studio/trainer_check.py`** (new; drives Hugo's PC through studio-runner, not the connector): `install`, Play, `run`, stop,
  `remove`. All good on 2026-11-23: 8 plots Hugo's level 1 from its meshes, walk-up seats, +16 Oxygen a second, off stops it, the sign's
  own upgrade request builds level 2 for 15,000 coins, level 1 keeps at least 1.19 studs from the fence on all eight pens, all 12 levels
  build and keep at least 1.46 on the player's own pen (levels 2 to 12 were measured on that one pen), level 12 trains at +470,000. Also tried: the models taken out (one warning, the stand-in still works) and a mesh file hidden (the client names it).
- **To know:** the place's part count (`99_check`) reads 432 more with the Edit preview in (54 a plot). The closest thing to a seahorse is
  its own upgrade sign: level 11 and 12's wing tips pass 0.45 studs from the board at the back of a rock on a landing (clear, a matter of
  look only; a stud more room would be a change to the sign's place in `hub_kit.py`, not made). The client's warning looks at level 1's
  mesh files only. Both load paths were run on Hugo's place (the whole-load one with no-op files, so the trainer step at its end is tried,
  a real 25-minute load with it is not). `hub_kit.py --old` (the before pictures) still draws the old
  machine. The `map-build` skill still says the count runs 65 over and names no `hub` mode: the map chat's to update.
- **Hugo's place:** hub applied with the `hub` mode (Fuse still moved, Index still deleted), preview in, helpers removed, mouse and
  camera reset, not saved.

## 2026-11-23 · Hugo's place checked against the new map; the hand placing put in; not saved yet (NULLROOM worker m1, Hugo's PC)
**State:** nothing pushed by hand, no file in the repo changed but this note and Sessions. Hugo's place
(`~/Documents/RideAFish/ride-a-fish-map.rbxl`, a file, not the Team Create place) is open in Studio, in Edit, **not saved: Hugo presses Ctrl+S**.
- **The map was already the new one:** the sync on Hugo's PC loaded it at 15:08 and 16:10 and Hugo saved at 19:07. Measured, not
  assumed: `99_check` 104,285 parts and 949 of the hub's models; every lane folder has the loader's count, position sums, sizes and
  colours; all 941 hub boxes stand where `hub.json` puts them (hub floor 344 wide, pens 47 x 62); `hub_contract.luau` all good. So
  no reload. One piece differs: a `Grass` slab in `Lane/Ground` (138.5 x 8 x 125.7, on the cliff top past the hub's back left corner) stands at
  (2698.8, 83.9, -290.9) turned 130.5 degrees, the loader's at (2685.4, 100.0, -291.1) with its X axis (-0.92, 0, -0.39). Left as it is: Hugo's to say.
- **The hand placing from [hub-review-2](design/hub-review-2.md) was not in it, now is:** Fuse moved by (-19.4, 0, 11.8) to
  (2999.77, 0.5, -101.64), the Index station deleted, done as a hand does it (`KitPivot` and `KitModels` untouched, so the hub files 94 to 97
  keep both). The spawn (3000, -88) now stands on the Fuse's floor ring, its base 6.4 behind; the character lands free.
  `hub_contract.luau` now says "no station Index": expected. `99_check`: 104,260 parts (25 fewer, the Index).
- **A whole reload puts both back** (`00_start` clears the tracker), and the sync on Hugo's PC reloads the whole map by itself whenever
  a pull changes `tools/studio/greybox/`. After such a load run the hand placing again (the two lines above), or carry it into `hub_scale_plan.py`.
- **Kept:** FishModels 82, FishVariants, TrainerModels 12, SubMeshes 9, Skies; the mesh files are on disk for the running Studio version.
- **Code in the place:** all 99 scripts of `src/` equal HEAD `706ea31`. Rojo serves on 34872 but its plugin is not connected (it asks for
  Connect), so the two dive files pulled at 19:25 went in with `push_scripts.py`.
- **Played twice by script** (before and after those two files): no errors on either side (one warning, asset 203785492, "Asset type does
  not match"), a plot handed out, Hugo's level 1 seahorse built from its meshes, a dive off the strip reaches Riding with the leap and
  without (`dive_leap_check.py run`). Helpers removed, mouse and camera reset.

## 2026-11-23 · Hugo's seahorses on the user's PC, off the fence; the pens' boards drawn across the hub; saved (Ride a Fish map)
The user: "save it, but also the ui on the signs are now gone. AND hugo added a coil and new seahorses which have been removed."
**State:** saved to Roblox, version 402. Checked in Play by numbers and one picture ([the hub](attachments/hub-seahorses-2026-11-23.jpg)).
- **The seahorses were not in this place:** no `ReplicatedStorage.TrainerModels`, and Studio's content folder on this PC had no trainer
  files, so every plot fell back to the kit's toy. Installed with `install_tiers.py <studio_id>` and `STUDIO_CONTENT` set to the
  running version's `content` folder (it looks for Linux paths by itself). All 12 levels build; level 1 and 12 ridden or read.
- **Local meshes only:** the saved place now names `rbxasset://ridefish/Trainer<n>/` files. Where they are missing (a Studio update,
  another PC without them, a published game) the seahorse is unseen, and the kit's toy no longer stands in. Run `--files-only` after a Studio
  update; a published game needs them uploaded (the user's or Hugo's word).
- **Hugo's nine toy subs too** (the user: "Yes, the subs too"; version 403): `tools/subs/install.py <studio_id>`, `STUDIO_CONTENT` set the
  same way; local meshes as well. In Play all nine build from their meshes and the Abyss King made a whole trip (pick-up to drop, by
  numbers); not looked at (Studio was not drawing). The place's studio id is 3b999aa2 since it was reopened.
- **The map:** the trainer stands 9 ahead of the fence (6 put every level's tail in the rail), the kit's toy 0.85 again (`hub_kit.py`,
  loaders 95 to 97; moved in the open place without a reload).
- **`Config`** (the game-code chat's): both upgrade signs' `Far` 160 to 420, the stations' own: from a side pen the pens across the hub
  (162 and more) were blank boards. The boards write themselves in Play only, in Edit they are blank, as before.

## 2026-11-23 · The new hub (S) in the whole map, and the three code changes its pens need (Ride a Fish map, the user's PC)
**State:** StyLua clean, selene 0 errors. Saved, version 402 (a Team Create place; see the entry below for what went in with it); another place of the partner's has the old hub until the
map is loaded there (`tools/studio/load_greybox.py`, about 25 minutes). The code works with either hub.
- **The map** (`2881171`): hub 344 x 212, eight open pens 47 x 62 that grow. All of it, how it was checked and the way back:
  [hub-review-2](design/hub-review-2.md), "Live". Generate with `PROPS2=1`.
- **The code:** `Config.PlotUpgrades.Taller` 3 to 12; `AquariumService.remember` leaves `SignBoard` out where a plot has no `SignBack`;
  `TrainService.label` 30.5 to 22 (on the old hub's tall tanks this sign would lie across the tank's own sign again).
- **Not checked:** stages 3 to 5 in Play. (The seahorse's 12 levels under the lower sign: checked the same day, above.)

## 2026-11-22 · The code tidied for a sale: dead code out, comments, guards in both Main (Ride a Fish game code, the user's PC)
**State:** pushed by the Obsidian plugin's sync (23:03 and after). StyLua clean; selene 0 errors (the three old
warnings); the Rojo build passes. Synced into the open place and played, not saved. **Pull before editing `src/`.**
- **Why:** the user is selling the game as it is ("tidy as such, just make sure you dont break anything"). The plan is
  [handing the game over](plans/sale-readiness.md); the list this came from is
  [what to sort in the code](reviews/code-organisation.md) (section 3 and "Done").
- **`45588bf`:** an "In this file, in order" list and section markers in the twelve largest files, a contents list in
  `Config` (comment lines only). New notes: [Code map](Code%20map.md), a root `README.md`.
- **`ce30041`:** the stray `--help/` folder at the root is gone.
- **`8a427ce`, dead code (222 lines, nothing added):** `RideService.deposited`, the player's `Owned` attribute,
  `AquariumService.sell`, `earningOf` and `stageOf`, `PropService.brokenCount`, `FishService.Tag`, `State.secondsOn`,
  `Shake.at` and `clear`, `StallController.open`, the fail shade's arms, `ShopScreen.isOpen`, `Slots.chosen`,
  `Kit.shade`, `oxygenCorner`, `bubbles`, `Lime` and `Space`, `Portrait.rendered` and `kindOf`, `Spawn.Wander`, the
  `OxygenBase` rows of the four cut fish, `Ease.clamp01` and `inQuad`, `Auras.get`, `Variants.clear`. If your unpushed
  work calls one of these, it will not find it.
- **`5dd24f5`, comments only:** the header of `Net.luau` lists every message as the code sends it; wrong comments
  corrected; 23 test hooks carry a "Test hook" line naming the script that calls them.
- **`d422ac6`:** `Main.server.luau` and `Main.client.luau` load each module and call each `Init` through `xpcall`. A
  module that fails is reported (`[Main]` in the output) and left out; the rest still start.
- **Played:** boots clean, a scripted dive, `oxygen_check.luau` 12/12, `e4_land_check.py` 10/10. The guard tried
  with broken throwaway modules on both sides: reported, left out, the rest start. The tank panel, Shop, Sell and
  the Aura shop open with no error. `tank_panel_check.py` is out of date (it wants a `CollectPad` the plots no
  longer have).
- **`tools/studio/b4_tank_ride_check.py` fixed** (the check, not the game): its hold emptied the pretended look
  for a frame, so the controller dropped the hold and the ring never filled. It passes the look with the hold now
  and the whole tank ride passes.

## 2026-11-22 · UI review 1: studded dock windows, stalls on their rings, the Shop, deposit lines, motion (Ride a Fish UI, the user's PC)
**State:** committed `df5c7d1`, `d7b00fc`, not pushed by this chat (the Obsidian plugin pushes). StyLua clean; selene 0
errors (the three old warnings). Synced into the open place, not saved.
- **New:** `UI/Anim.luau` (every open, close, hover, press, bounce, punch, count, rise, toast, the stall dim),
  `Controllers/StallController.luau` (Sell and Auras on their rings; the hub Shop button toggles the Shop; leaving the
  dock closes all), `UI/ShopScreen.luau` + `Shared/Products.luau` (offers Soon until ids exist), `UI/DockNotes.luau`
  ("GO TO YOUR TANK TO DEPOSIT", "TANK FULL!").
- **Changed:** `UI/Shop.luau` (one studded frame, `Shop.go` one window at a time, tabs gone), SellFish, AuraShop,
  TankPanel, TankPrompt, HubButtons, UpgradeSign, SubPanel (words, studs, motion), HopButton, Aim, LandStrip (motion
  only), `Kit.Edge`; `AuraController` opens nothing now.
- **Checked:** three Studio passes by script with real mouse and key input: no console errors from our scripts; numbers
  in [UI review 1](design/ui-review.md), "What was built". Pictures: `docs/attachments/ui-review-1-*.png`.
- **Not done:** the tame ring's motion, cards leaving one by one, a phone check, the Shop's real offers.

## 2026-11-22 · Fish pictures: cut on the model, re-rendered in the new colours (Ride a Fish UI, the user's PC)
**State:** not pushed by this chat (no commits). `src/client/UI/Portrait.luau` and `Slots.luau` as they are on disk
went in with the merge below; since then only tools and art changed.
- **`UI/Portrait.luau`** (on the user's word, 2026-11-18 to 19; numbers in `Portrait.Settings`): one angle for every
  kind; a bust sized by its whole kept shape; a bust drops the body pieces behind its neck, a squid keeps two pieces
  of each arm, a ray one of its tail, and everything kept fits inside the picture (nothing is cut by the edge); the
  squids posed as busts; outline 2.2% of the picture; a creature installed backwards (CosmicHollow) turned round.
- **`UI/Slots.luau`:** the highlight band on the chosen slot only; a name never cut after a space.
- **Tools:** `tools/ui/export_portraits.py` (every fish as a PNG, from the live models: it sets the workspace's
  `FishIcons` attribute to `Model` while it runs, so Hugo's renders don't stand in), `tools/ui/chatgpt_pack.py` (the
  ChatGPT folder), `tools/ui/icon_sheets.py` (`make` sheets; `align` puts ChatGPT's icons back in each render's place),
  `tools/ui/portrait_sheet.py` (test sheets, `--before`, `--try`, `--plain`).
- **Checked:** on test sheets in Studio (Edit), all 79 fish; the slots in a play test on 2026-11-18. Not on a phone.
- **Art:** `art/ui/fish_icons/renders` (79, the new colours) and `sheets`; `research/fish_icons_chatgpt/` (private).

## 2026-11-22 · Red fish in a row (Ride a Fish game code, the user's PC)
**State:** StyLua clean, selene 0 errors (the three old warnings), `rojo build` passes. Checked in Studio by script:
ten red landings in a row, the count reset by a fish held; no errors. **Not played by hand.**
- **The rule** (the user, through the tuning chat): each fish too strong for you landed on in a row empties the meter
  in `Oxygen.StrainTime` x `Oxygen.RedShrink`^(n-1): 2.5, 1.75, 1.2, 0.86 ... s at 0.7, so by about the eighth nobody
  gets off. A fish you can hold, or the dock, starts it again. Try 0.5 or 0.8 in the N panel (Oxygen, RedShrink).
- **Where:** `Config.strainSeconds`, `Config.strainTicks` (a third argument, the seconds), `RideService` (`RedRun`, the
  player attribute `StrainSeconds`, the count set to 0 by any Dock state), `ShakeController` and `HudController` (the
  strain shake and the ring's countdown run to that time; the HUD line with the UI chat's yes). The refill and the
  break-off at a red landing are as they were.
- [Progression](design/progression.md), "Red fish in a row".
## 2026-11-22 · The other PC's work since 2026-11-17, merged on top of yours (Obsidian chat integration, the user's PC)
**State:** merged on top of your `de938cd` (your 157 commits since our last push came in as a fast-forward; nothing of
yours was replayed), then with your three of 2026-11-22 (to `4497f17`) in a merge commit. StyLua clean; selene 0 errors (the three old warnings); `rojo build` passes. Run in Studio by script on the
user's PC: a dive, a catch, hops, the slots and the land strip, no errors. **Not played by hand.**
- **Where our work met yours** (both sides kept; worth a look):
  - `UI/Portrait.luau`: the UI chat rebuilt the model pictures (two windows, a colour one and an ink one, with the
    outline drawn eight ways and measured as a share of the picture's height). Your renders (`FishIcons`) and `Aspect`
    are ported into it: a fish with a render shows it, outlined the same eight ways.
  - `UI/Slots.luau`: your `paint`; the highlight band still shows on the chosen slot only (`showRings` runs after the
    paint), and a name is never cut after a space.
  - `AnimController.luau`: your land loop, with our stride (a ridden fish steps left and right) put back inside it.
    `astride`'s arguments: your `still` stays 8th, then our `step`, `across`, `stepOn`.
  - `RideService.luau`: our delay-aware reach and landing checks and the whole-fish reach sit beside your ragdoll,
    ticks, needs and equip.
- **Uploaded, on the user's word:** the land strip's G4 pictures (`Kit.LandAtlas`, rbxassetid://124258870686064) and
  your padlock atlas (`LOCK_ATLAS`, rbxassetid://99889688472050); both in `art/ui/icons/roblox.json`, both seen loading
  in Studio. Your fish icon pages (`FishIcons.Pages`) are **not** uploaded.
- **Fish pictures, two directions to settle between you:** your task r1 shows the voxel renders as icons (they are from
  before the recolour below); the UI chat reworked the model pictures and prepared ChatGPT-drawn icons
  (`art/ui/fish_icons`, nothing generated yet). Worth agreeing on one before more work goes into either.
- **The hook and the lock** (feel reviews 1 to 3, [docs/reviews](reviews/feel-review-3.md)): the lock takes fish in
  front where the camera looks, A and D step it, the reach counts the whole fish and goes further straight ahead early;
  the hook by itself at 1.7 s; a ridden fish's stride; the long hook (LONG, HUGE, MEGA HOOK); fast fish allowed for the
  delay; the herd at 0.85; the landing snap and a punch at the throw; then the pull-in 0.5 s and even, with the glide
  closing in over its fish first (`Config.Jump` Sling and Hover rows, in the N panel).
- **Fish:** four Shallows fish are cut (Boxfish, Butterflyfish, Blue Chromis, Flying Fish): their modules are gone and
  `tools/creatures/collect.py` skips them. The creature chat recoloured 30 fish so each land has one that blends in and
  the rare ones stand out ([fish values](design/fish-values.md)): 29 of them were uploaded and installed by the map chat on
  2026-11-19 (`tools/creatures/recolour_log.json`, `assets.json`; the old ids in `assets_before_recolour.json`), and the
  place's `FishModels` has every one on its new id (checked 2026-11-22). The Goblin Shark, Megalodon, Grave Ray and
  Halfbone Megalodon kept their game colours. (Corrected 2026-11-22: this entry first said they were not uploaded.)
- **The map:** the later lands' far view as real models (`Workspace.FarView`, in the place, not in git) and its
  low-graphics fallback in `LookController` (the painted sky face on graphics 1 to 3, and phones on Automatic); each
  land's water fog halfway, the Underworld indigo; the map chat's studies. Their regenerable `parts.json` variants are
  left out of the repo (`.gitignore`); renders, sheets and specs are in.
- **Tools:** `tools/studio/push_scripts.py` writes a source past 200,000 characters through ScriptEditorService, as yours
  does (`Config` is past it); `tools/review/` (the feel review's scripts, with the reference's distance counter reader).
## 2026-11-22 · Fixes from the E1–E4 grade (NULLROOM task x1, Hugo's PC)
**State:** in the game code; stylua clean, selene 0 errors and 3 old warnings (7 of the 10 old ones fixed). Checked by
a scripted Studio playtest, `python tools/studio/x1_fix_check.py install`, `studio-run.mjs play`, `... run`,
`... remove`: **20 of 20 pass** (log `work/x1/check.log`); E1's `tools/studio/oxygen_check.luau` still 12 of 12
(`work/x1/oxygen_check.txt`). Not played by hand, not with two players. Issue numbers are
[the grade](plans/2026-11-20-grade.md)'s.
- **1** The Oxygen row shows the whole number (2,925; 3,285,000), shrinking to fit its bar (`UI/StatRows`).
- **2** Training time is settled at the moment of an upgrade (at the old level), of asking off and of dying, and
  counted from the moment of sitting; the old pad counts from the first look it sees you (`TrainService`, `settle`).
- **3** A live retune (the sandbox panel) recounts every stocked tank's income (`AquariumService.retune`).
- **4** On a narrow phone the hotbar (Q slot, its words, slot 7) stays on screen: the row moves right just enough and
  shrinks only below about 355 wide (`Slots.fit`); the HUD's scale is capped by the width too (`HudController`).
- **5** While the feel log's number pick is up the number keys are its alone (`EquipController.input`, `FeelLog.TakesNumbers`).
- **6** No hold while seated on the trainer or a tank ride ("Seated"), and seating puts a held fish away; on a land
  or tank fish the hold's arms let go at once; no avatar sit track under the land motion.
- **7** The land fish tilts to the floor's slope and lifts off steps (`AnimController` `groundFit`,
  `LandRide.GroundTilt` / `GroundLift` / `GroundBlend` / `GroundEvery`); the server puts a rider back who covers the
  ground faster than `Equip.LandSpeed` allows (`Equip.CheckEvery`, `PaceRoom`, `PaceSlack`).
- **8** On a big land fish the camera stays outside it (`Equip.CameraFrom`, `CameraMost`); option F (a size cap) is still
  Hugo's.
- **9** A rider stays locked to their land fish on the frames it isn't moved (far away): read in the code, not checked.
- **10** The land stride starts from the server's mount time (`LandEpoch`) and is put back on that clock at every
  stop: not compared on two clients.
- **Left for Hugo / others:** 11 (a land-to-swim blend, or accept the cut), 18 (EQUIP vs EARN labels), options A–G;
  12–16 are proof and tool work (E4 recordings, the stale e2/e3 suites, two-player runs, the balance model).

## 2026-11-20 · The ride fish moves on land by its body type (NULLROOM task e4, Hugo's PC)
**State:** in the game code (`AnimController`, `Config.LandRide`); stylua and selene clean. Checked by a scripted Studio
playtest, `python tools/studio/e4_land_check.py install`, `studio-run.mjs play`, `... run`: **10 of 10 pass** (log
`work/e4/check.log`); `... gifs` records the GIFs. Not played by hand, not with two players. All in
[land motion](design/land-motion.md).
- **What:** riding the equipped fish in the hub, each of 14 body types moves its own way on the creature's own joints:
  fish flop side to side in little hops, turtles paddle with the shell low, the seahorse hops on its curled tail, the
  octopus and kraken pull with their arms, squid scoot, rays ripple their wings, eels slither, crawlers wave their
  legs, sharks lunge on a tail sweep, whales heave, marine reptiles crawl on opposed flippers, the bulbous ones
  waddle-hop, the jelly scoots, the Devourer stomps and drags. All 82 kinds have one (`Config.LandRide.Kinds`).
- **How:** procedural, written from rest each frame; the Root never moves (the humanoid walks), the body joint's
  shift does the hops and lunges and the rider, locked to the seat, goes with them. The stride follows the real walk
  speed and settles at rest; turns lean the body. The rider sits astride (not the avatar's sit animation any more).
  Land fish are registered with the animator from `Workspace.LandFish`.
- **For the partner:** `AnimController.LandHook(fish, style, phase, move)` takes a fish's joints for a frame (listed
  in archetypes.md's animation hooks).
- **Open:** how it reads at speed (judge by hand); giants at true size; steps and slopes (the movement's, not this).
- GIFs: `docs/attachments/e4-land-a.gif` (flop, turtle ridden, seahorse, octopus), `-b` (squid, ray, eel, crawler),
  `-c` (shark, whale, bulbous, reptile), `-d` (jelly, worm, Devourer).

## 2026-11-20 · The tank outlined under the mouse, a click opens its popup; the hotbar back to seven (NULLROOM task c1, Hugo's PC)
**State:** in the game code; stylua and selene clean. Checked by a scripted Studio playtest,
`python tools/studio/c1_tank_hotbar_check.py install|run|remove` (log `work/c1/check.log`): **16 of 16 pass**
(2026-11-22, with x1's Slots fit in the place).
Not played by hand (no real mouse: the hover goes through `TankPanel.pretendMouse`, Studio only, the click through
`TankPanel.click`, the same path a real click takes).
- **The tank** (Hugo on `e2-tank-click.png`): pointing at your own tank within its reach outlines the **whole tank**
  white: its box's edges as lines (a SelectionBox on a clear client-side box the size of the tank's own parts,
  `UI/TankPanel`; a Highlight was tried and dropped: it only outlines opaque parts, so a glass tank showed nothing); a
  click or tap opens the popup. **Gone:** the CLICK / PUT IN TANK control on the glass (`TankPrompt.attach`, its
  `press`/`control`) and the CLICK YOUR TANK / WALK CLOSER! sign; a click never puts a fish in by itself. Fish go in
  with the popup's PUT IN / PUT ALL IN, as before. The glass control's empty-handed RIDE A FISH moved into the popup
  (a blue button in the left column, shown while fish swim in the tank). `AquariumController` no longer makes the
  control; `UI/TankPrompt` keeps only the "in your tank!" line. Others' tanks: no outline, no click.
- **The hotbar** (Hugo on `e3-hotbar-holding.png`): seven numbered slots again (keys 1 to 7; 8 and 9 do nothing), the
  row's frame the size and place it had before e3, centred; the Q slot stands outside it, a double gap to the left,
  so it never shifts the row. Its hint sits centred over it in up to two short lines (it was cut off at the left).
- **Stale:** `tools/studio/e2_click_check.py` and `tank_panel_check.py` still look for the glass control and the sign;
  `e3_equip_check.py` expects keys 1 to 9.
- Shots: see the c1 entries in `docs/attachments/` (`c1-tank-*.png`, `c1-hotbar-*.png`, each `*-beside.png` with the
  one it replaces).

## 2026-11-20 · Number keys, Q and the ride fish in the far-left slot (NULLROOM task e3, Hugo's PC)
**State:** in the game code (most of it went in with the 10:55 vault sync, `41d371e`); checked by a scripted Studio
playtest, `python tools/studio/e3_equip_check.py install|run|remove`: **41 of 41 pass** (log `work/e3/check.log`).
Not played by hand, not with two players. All in [the ride fish](design/equip.md).
- **Keys:** 1 to 9 (and the keypad) press the numbered slot, the same path as a click: hold that fish, the same again
  or an empty slot puts it away. **Q**, a separate press: the held fish becomes the ride fish and you ride it on land.
- **The row** (`UI/Slots`): nine numbered slots with their keys (the hands still carry 7), and at the far left the
  equipped slot with a small Q key cap (shop button look), an X to unequip, and a word above it (HOLD A FISH, THEN Q /
  CLICK TO RIDE / RIDING). A click on it: equip the held fish, else on or off.
- **Server** (`RideService`): the ride fish is the very entry of the hands (`equippedOf`), actions `RideEquip`,
  `RideMount`, `RideUnequip`; the land fish welded under the player (`Workspace.LandFish`), humanoid taller by its
  depth, `Equip.LandSpeed` 32. It goes when the fish leaves the hands, on another hold, on the trainer or in a tank
  ride, in the water; a respawn unequips. `AquariumService` gives `HeldOf`/`PutAway` to RideService and gets off the
  land fish on a hold. `SubService` rides `equippedOf`, not `heldOf`: **a held fish alone no longer rides a dive.**
- **Client:** `EquipController` (new): keys, the slot's asks, the sit pose (the avatar's own sit animation).
  `Config.Equip` (new).
- **Open:** a Colossal fish at true size is 27 studs tall and the camera ends up inside it (`Equip.LandMost` can cap
  its look); the land fish passes through walls; land movement by body type is E4's.
- Shots: `docs/attachments/e3-hotbar-empty.png`, `e3-hotbar-holding.png`, `e3-hotbar-equipped.png`,
  `e3-land-puffer-side.png`, `e3-land-colossal-side.png`.

## 2026-11-20 · No E: the seahorse sign's cash block and the tank's control are clicks (NULLROOM task e2, Hugo's PC)
**State:** in the game code (most of it went in with the 10:24 vault sync, `8f14da8`); checked by a scripted Studio
playtest, `python tools/studio/e2_click_check.py install|run|stills|remove`: 22 of 22 pass (log `work/e2/check.log`).
Not played by hand; the presses go through the same functions the buttons' Activated runs (a real mouse click can't be
made on this PC without taking the window).
- **Gone:** the TrainerUpgrade E prompt (TrainerController) and the tank's PlaceFish E prompt with its hold bar
  (AquariumController); no ProximityPrompt is left on the plots (the sub stand's E is another task's). The near-tank
  "click a slot puts it in" is gone too: a slot click always holds.
- **The sign** (`UI/UpgradeSign`): the cash block is a button on our own sign only, not maxed, near enough (else
  WALK CLOSER!), one ask at a time ("..." till the answer). Robux block: no button. Server (`TrainService`): also
  near the board (`Train.SignNear` 12), `Train.UpAgain` 0.5 s between asks, refuses a dead player ("Dead").
- **The tank** (`UI/TankPrompt.attach(attachment, onPress)`): a CLICK/TAP cap and the PUT IN TANK / RIDE A FISH plate,
  one button, shown within 16 studs of the glass; a refused Place now comes back as Ride "Denied", "Place", "Gone"
  and is said on the control. The click doesn't open the tank popup.
- **Checked:** free and paid upgrades (paid charged once on a double click), too few coins, too far, another's sign,
  maxed, dead, two raw asks at once = one level; one click = one fish (the shown one), double click = one, phone TAP.
  Not checked: the refusal text on the tank control, a narrow phone screen for the sign, two players.
- Shots: `docs/attachments/e2-sign-free.png`, `e2-sign-paid.png`, `e2-tank-click.png`.

## 2026-11-20 · What a fish needs is its own; the seahorse gives whole Oxygen once a second (NULLROOM task e1, Hugo's PC)
**State:** in the game code (part of it went in with the 10:13 vault sync, `3de0fb6`); checked by script in Studio
Edit (`tools/studio/oxygen_check.luau`: 12 of 12 pass) and one scripted playtest (the trainer's gain, the tags);
**not played by hand. Every number is provisional.** Plan E1: `docs/plans/2026-11-20-oxygen-equip-landride.md`
(options A to G unpicked: the plan's defaults). All in [progression](design/progression.md), "What a fish needs is
its own"; shots `docs/attachments/e1-tags.jpg`, `e1-seahorse-level.jpg`.
- **One whole number per fish, never by land:** `Config.requiredOf(kind, size, colour)` = ceil(OxygenBase x
  RarityOxygen x SizeOxygen x VariantOxygen x SpecialOxygen). `Config.OxygenBase` has all 82 kinds by hand (the plan's
  samples kept). Clients use `Config.requiredOfModel` (FishType, SizeTier, Variant attributes); the server
  `RideService`'s `needOf`. The tag, "too strong", the drain, the seconds, the tame and the tank's coins all read it.
- **Changed signatures** (anyone calling them): `Config.strained(need, max)`, `secondsOn(need, max, kind?)`,
  `drainFor(need, kind, max)`, `tameTime(need, max?)`; `incomeOf(kind, size, colour)` is the same call, now need x
  0.025. **Gone:** `ZoneDrain`, `RarityDrain`, `Config.drain`, `drainOf`, `required(zone, tier)`, `SizeWorth`,
  `sizeWorth`, `Aquarium.Silver/Gold/Rainbow`, `Train.Share`, the fish model's `Required` attribute.
  `FishType.Required` is a Normal plain one's need.
- **Training:** `TrainService` gives the level's whole Oxygen once a whole second seated (`Config.trainTicks`), drops a
  part second on getting off, restarts it on an upgrade; one "Gain" a second. `MaxOxygen` is whole.
- **Shown whole:** `Config.wholeNumber` (2,925) on tags, the HUD's "needs", the trainer's pops, the upgrade sign.
- Also touched, outside e1's three files (no other worker was on them): `Lib/State`, `HudController`,
  `SandboxController` (rows), `TrainerController` (pop text), `UI/UpgradeSign` (stat text), `TrainService`,
  `FishModel`, `RideStyles` (`Trainer.Every` 1), `tools/balance/model.py`, `tools/playtest/archetypes/client.luau`.
- Balance: the deeper kinds have bigger bases (about 1.5 times a land), so the climb is now the fish, not the land.
  The balance model's play-through reaches land 10 in about 4 to 7.5 hours on the draft's paces. For Hugo to play.

## 2026-11-20 · The tank in the shop style: the popup, the prompt, the "in your tank" line (NULLROOM task s3, Hugo's PC)
**State:** in the game code (most of it went in with the 08:00 vault sync, `1304283`); run by script in a Studio
playtest with sample fish on the capturing client only; **not played by hand, not on a real phone**. All in
[UI](design/ui.md), "The tank in the shop style"; sheets `docs/attachments/tank-vs-ref.jpg`, `tank-states.jpg`,
`tank-prompt.jpg`, `tank-phone.jpg`.
- **The tank popup** (`UI/TankPanel.luau`) is rebuilt on task s1's shop kit after the sell list shot: the Kelp header
  with the tank's $/s, a Sort by column (Income, Rarity, Size: display order only), cards tinted by rarity (name in the
  rarity's colour, $/s in green, EQUIP green / UNEQUIP blue / PUT IN gold / FULL grey), a footer with the totals, a
  red "Tank full" pill, PUT ALL IN and EQUIP BEST, and refusals as a red bar.
- **The E prompt on the glass** is drawn by the new `UI/TankPrompt.luau` (a key cap that fills while held, TAP on a
  phone, a Kelp plate with the fish's name in its rarity's colour), and so is the line as a fish goes in.
  `AquariumController` only hands both to it.
- **Unchanged:** every server action and rule of placing, equipping and tank riding.
- Capture driver: `tools/ui/shop_kit/s3_capture.py` with `tank_client.luau`.

## 2026-11-20 · Sub titles: no intro, fast hand-offs on the run, NOW ARRIVING in the land title's look (NULLROOM task t1, Hugo's PC)
**State:** in the game code; run by script in a Studio playtest (a trip to land 10 and one to land 2); **not played by
hand**. All in [the submarine](design/submarine.md), "Titles on the run"; log `docs/attachments/sub-titles-t1-run.log`.
- The "SUBMARINE" banner as the sub sets off is gone.
- On a run, a land title still up when the next land's is due blends out in 0.18 s and the next comes 0.04 s after
  (`Config.SubTitles`); only the newest land's title, never two at once. Swimming and riding unchanged.
- NOW ARRIVING is the arrival land's title in the land titles' own look (`LandStrip.arriving`); that land's ordinary
  title never shows on a sub trip (also for a trip to land 2). `UI/LandStrip.luau` (`subRun`, `subEnd`, `arriving`),
  `SubController.luau`. Check: `python tools/studio/sub_titles_check.py install`, Play, `run`, `remove`.

## 2026-11-20 · The held fish rides after the sub; a faster sub, faster still to far lands (NULLROOM task f2, Hugo's PC)
**State:** in the game code (the code went in with the 07:49 vault sync, `518438f`); run by script in a Studio
playtest; **not played by hand**. All in [the submarine](design/submarine.md), "The held fish, and a faster sub";
playtest [2026-11-20-held-fish-sub](playtests/2026-11-20-held-fish-sub.md), clip `docs/attachments/held-sub-ride.gif`.
- **The held fish (task f1's) rides with you:** after the sub run it swims up beside the sub and the kick seats you on
  it; with no sub, you are seated on it as you go in, instead of the dive-in's hop. It is the same kind, size and
  colour. It beats the tank's RIDE WITH pick. It's a copy: the hands keep the fish whatever happens.
  `SubService` (`rideWith`, `diveFish`, `Sub.Ride`), `RideService.DiveFish` (a new hook, asked after `Diving`).
- **Faster:** every sub phase about 20% shorter. The run's top speed is `Sub.Speed` 620 + `Sub.SpeedPer` 0.17 per
  stud, kept between `MinRide` 3.2 s and `MaxRide` 7 s, with the speed-up and slow-down as shares of the run
  (`UpShare`, `DownShare`). From the water to the drop: land 2 8.0 to 6.4 s, land 5 14.0 to 8.5, land 10 14.0 to 9.7.
  The math is in `Shared/SubTrip.plan`; the camera widens up to `Sub.FovFar` more on fast runs (one line in
  `SubController`).
- New test driver `tools/studio/held_sub_check.py`.

## 2026-11-20 · No green pad; ride your tank's fish inside the tank (NULLROOM task k1, Hugo's PC)
**State:** in the game code; checked in a Studio playtest by script (placing, getting on, 30 s of riding, getting off);
**not seen by eye**: Studio's window is off-screen, its pictures frozen, so no gif. All in
[the aquarium](design/aquarium.md), "Riding in the tank".
- **The green pad is gone** (`CollectPad`, `CollectRim`): out of `tools/map/hub_kit.py`, the hub regenerated
  (`hub.json`, `95`-`97_hub.luau`; only those 16 parts changed) and deleted from the open place (not saved).
  The E prompt now sits on your tank's front glass (`AquariumController`); you wake with a catch on the floor in
  front of the glass (`AquariumService.frontOf`). Every rule of placing is unchanged.
- **Riding in the tank:** with empty hands the same prompt says "Ride a fish": you ride the fish nearest you round the
  tank with the dive's steering, SPACE gets off. Owner-only. No Oxygen, fail, taming or catch (you stay `Dock`).
  New `TankRideService` (server), `TankRideController` (client), `Config.TankRide`. `AnimController` poses a tank
  rider astride; `RideController` leaves their PlatformStand alone.
- For the shop-style restyle (mission 2362bee3, task s3): restyle the prompt on the glass (`PlaceFish`, on the
  `TankFront` attachment in `TankWater`), there is no pad.
- `tools/studio/hub_walk.luau` and `tools/studio/tank_panel_check.py` still name `CollectPad` (not mine to change);
  they need the front spot instead.

## 2026-11-20 · Hold a fish from your hands over your head in the hub (NULLROOM task f1, Hugo's PC)
**State:** in the game code; checked and pictured in a Studio playtest by script (after a Studio restart: the place
Hugo saved at 07:19 reopened, nothing missing); the pose tuned from the pictures; **not played by hand, not tried
with two players.** Pictures: `docs/attachments/hold-sheet.png`. All in [holding](design/holding.md).
- On the dock, a click on a caught slot (away from your own tank, where a click still puts it in) holds that fish over
  your head, arms up; the same slot again or an empty one puts it away. Everyone sees it.
- `AquariumService`: Action `"Hold", index, id` (0 puts away), checked against the hands; the fish built small and
  welded over the head (`Workspace.HeldFish`); attributes `HeldFish`, `HeldSize`, `HeldVariant`, `HeldIndex`; gone at
  once when that fish leaves the hands, on a respawn or reset; kept (unseen) through a dive:
  `AquariumService.heldOf(player)` for the next task.
- `HoldController` (new): the arms-up pose for every holding player. `Slots.Picked` (new): every slot click, empty
  ones too. `Config.Hold`: the numbers (the fish lies on a hat, `HatMost`). Test driver `tools/studio/hold_check.py`
  (the camera stays the game's; it turns the character).

## 2026-11-19 · The seahorse trainer's 12 levels in the game, no plate (NULLROOM task sh1, Hugo's PC)
**State:** in the game code, the 12 models installed **locally** in Hugo's Studio (not uploaded), checked in a Studio
playtest by script; **not played by hand. The place is not saved** (Ctrl+S keeps `ReplicatedStorage.TrainerModels`).
All in [the trainer](design/trainer.md), "The 12 levels".
- The draft m1 (Toy to Prismatic, the stand climbing with it), exported per level by
  `art/creatures/Seahorse/tiers/build_tiers.py --export` and installed by `install_tiers.py` (mesh files in Studio's
  content folder, `rbxasset://ridefish/Trainer<n>/`, as the creatures' `--local`).
- Each plot's seahorse is its owner's `TrainerLevel` (1 to 12, the server's, for the session). E by your own ride
  goes up a level (free for now, `Train.Free`), rebuilt at once with a spring-up, a flash, sparks and a "LEVEL n: NAME!"
  banner; a seated rider stays on. The sign shows the level, the next and its price.
- **Hugo's change (no plate):** the spring goes from the stand straight into the seahorse's belly on every level
  (`SpringLength` 5.2), a little slimmer coil (radius 1.0, wire 0.45, the kit's toy too).
- `Config.Train.Levels`: Oxygen a second and price per level, **placeholders** for the economy pick (b1); level 1 is
  today's 4. Riding gains the level's Oxygen (plus `Share`, until b1 sets it to 0).
- The ride's floor is now the plot's highest seen surface (a plot Pad buried the thin pads).
- Pictures: `seahorse-tiers-game-1.png`, `seahorse-tiers-joint-1.png`, `seahorse-tier5-rock-1.png`,
  `seahorse-tier12-rider-1.png`, `seahorse-tier-upgrade-1.png`.
- **Not done:** the upload (needs Hugo's OK), saves, a Robux price.

## 2026-11-19 · The fish pictures are the partner's renders (NULLROOM task r1, Hugo's PC)
**State:** in the game code and checked in a Studio playtest by script; **not uploaded, so live servers still draw the
models**; not played by hand or on a phone. All in [UI](design/ui.md), "The fish pictures are the partner's renders".
- `UI/Portrait.luau` shows a fish's render (the Three-quarter panel of `docs/attachments/voxel-<fish>.jpg`) in place of
  its model, with the same outline, everywhere it draws a fish: the slots, the catch tiles, the banners. 82 of 88 fish
  have one; the six try-out fish keep the model. `hero.png` isn't used (it's the old faceted kit).
- Pages `docs/attachments/fish-icons/fish_icons_{1,2,3}.png` (1024 each), made by `tools/ui/fish_icons/cut.py`, with
  the generated `UI/FishIcons.luau`. Until `FishIcons.Pages` hold asset ids, live servers keep the models and Studio
  reads local copies. Workspace `FishIcons` = "Model" in Studio shows the old pictures.
- Possibly out of date against the game: BlueWhale (old sheet), Dunkleosteus, Hellmaw, SergeantMajor.
- **Partner merge:** nothing new from 8570-F43F since 2026-11-13.
- Captures: `fish-icons-old-new.png`, `fish-icons-catch-still.png`.

## 2026-11-19 · GREAT DIVE rebuilt on caught text 5's banner, four variants (NULLROOM task gd1, Hugo's PC)
**State:** the default end of a dive (`Kit.CatchLook` 5, `UI/DiveScreen.luau`; variant `Kit.DiveLook` 1 Slam, 2 Drop,
3 Pop, 4 Stamp), captured from Studio by script; **not played by hand, not seen on a phone.** The band and title slam
of caught text 5, the fish plopping in one by one on CatchShow's own tiles (x3's icons), a shiny gold number counting
them; the backdrop, METERS DEEP oval, BEST! and the click-to-skip/close are kept. Look 3 is still there
(`Kit.CatchLook` 3). In [ui](design/ui.md), "GREAT DIVE on caught text 5's banner"; sheet
`great-dive-options-1.png`, GIFs `great-dive-final.gif` and `great-dive-option-<n>.gif`; tool
`tools/ui/catch_show/gd1_capture.py`.

## 2026-11-19 · Caught text option 3, ring ticks and red third, catch screen icons (NULLROOM tasks x1 x2 x3, Hugo's PC)
**State:** Studio-checked by script, not played by hand. Caught text is Banner (`Kit.CaughtLook` 3, NEW! nudged); the oxygen ring ticks 1.2x slower, at most one thin ring, red only in the big ring's last third (`Config.redLine`); catch tiles show the inventory's own picture under the border (`Portrait` `Aspect`, `Slots.Aspect`). Nothing new from the partner on origin to merge; f3 (fails) still running. GIFs: `caught-text-final.gif`, `oxygen-trail-b-3.gif`, `catch-ui-final-2.gif`.

## 2026-11-19 · The fails rigged and physical: a real ragdoll, real hits, the kraken's arms (NULLROOM task f3, Hugo's PC)
**State:** in the game code and captured from Studio by script (record and replay); **not played by hand, not on a
phone, not with two players.** All in [riding feel](design/riding-feel.md), "The fails, rigged and physical".
- **Server** (`RideService`): at the outcome's new `Loose` time the rider comes off the fish's back as a ragdoll
  (`ragdoll`/`letLoose`/`unragdoll`: ball sockets for the joints, the avatar's own where it has them, a `Ragdoll`
  collision group solid to the map and props, the fish kept the rider's to move); a thrown one flies
  `Config.Fail.Ragdoll.Time` into the drown (`DeathLoose`), a taken one stays loose until the dock.
- **Client** (`FailController`, rewritten): the throw, the water's hold and drag, solid boxes on the fish for real
  hits, soft grabs (jaws, suction, the kraken's six jointed arms, the coil, the pin), the fish's rig posed (jaw,
  spine, fins, arms), the swallow's bulge, nothing moved by script through the floor or a wall, one eased camera move per outcome then held, kept
  out of walls, fish and props in the way faded. Small hooks in `DeathController` (a loose body left to the physics,
  the shot held) and `AnimController` (`FailPose`, `settle`). `Config.Fail`: longer times, `Loose`, `Ragdoll`,
  `CameraTime`.
- **After a fail the fish carries on** the way it was going (its turn eased back onto the old heading, leaving at its
  old speed; the server's hand-back puts it on its line).
- **The fish's own arms** take you (Hugo's note): inverse kinematics on the creature's own arm joints, no drawn
  arms; the rider kept in view (an outline, the kraken's shot sized to the rider, pinned just ahead of the jaws).
- **Captures from the final code:** `fail-wrap-6.gif`, `fail-gulp-6.gif`, `fail-pin-6.gif` and the sheet of all nine,
  `fail-outcomes-6.png` (two stills each). Older: `fail-<outcome>-3.gif` and the sheet `fail-outcomes-3.gif`; tool `tools/studio/fail_live_capture.py`
  (Studio only switches `FailRecord`, `FailReplay`).

## 2026-11-19 · This session on Hugo's PC: catch screen, land strip picks and fixes, stylised locks, the ring's damage trail, Oxygen tick floor (NULLROOM mission, tasks c1 l1 m1 k1 t1 e1 d0 g1)
**State:** all in the game code and Studio-checked by script; **nothing played by hand or on a phone.** StyLua clean,
selene 0 errors (the three old warnings), `rojo build` passes. **No partner changes to merge:** origin had nothing new
from the other PC since the merge of 2026-11-17 (56edd32), so this push is fast-forward.
- **The catch screen** (c1, entry below): option 3 is the default (`Kit.CatchLook` 3).
- **The land strip** ([UI](design/ui.md)): Hugo's picks live (l1: generated pictures G4, single-stroke tiles, the
  option switches gone except the intros, `Kit.LandIntroLook`); marker fixes (m1: BEST centred on its diamond and
  stopping with it at the ends, `BEST_SPILL`; the metres over the face, the oval under it, shrinking text so 99,999 m
  fits; face 20 px). Measured in Studio; its sheet `land-strip-m1-1.png` is **not made yet** (Studio drew white).
- **Stylised locks** (k1): a gold padlock in the HUD pack icons' style that breaks into shackle, halves, chips and a
  glint; drawn by `tools/ui/lock_icon/lock_art.py` into `art/ui/icons/lock_atlas.png`. **Not uploaded** (`LOCK_ATLAS`
  is ""), so live servers keep the old white padlock; Studio reads it from `rbxasset://textures/ridefish/`. Offline
  preview `docs/attachments/land-strip-locks-2-preview.{png,gif}`; in-game captures still to make.
- **Oxygen:** the tick floor for riding is 0.35 s (`Config.Oxygen.TickSizes`, the 30-tick row Hugo picked; was 0.25).
  The ring's white piece now draws back like a health bar's damage trail (t1): `Kit.RingLook.TickTrail` 1 straight,
  **2 hold then ease (default)**, 3 draw and melt; GIFs `docs/attachments/oxygen-trail-{a,b,c}.gif`. Hugo to pick.
- **Out of Oxygen** (e1): each fish's own fail outcome, `Config.Fail`/`failOf`, stand-in motions; sheet
  `fail-outcomes-1.gif`.
- **Outside the repo:** the "Roblox Dev Session" launcher (`sharedDH-local/start-dev-session.sh`, d0) now waits for the
  graphics card before opening Studio (a Studio opened too early drew white), retries once, and says when Rojo needs
  its Connect click.

## 2026-11-19 · The catch screen: option 3 built in, with Hugo's changes (NULLROOM task c1, Hugo's PC)
**State:** in the game and the default (`Kit.CatchLook` 3); run in Studio by script, **not played by hand, not on a
phone.** All in [UI](design/ui.md), "The catch screen". Files: `UI/CatchShow.luau` (look 3 rewritten, clicks, backdrop),
`UI/Kit.luau` (`Kit.word` takes `Edge`), `UI/Portrait.luau` (`Portrait.kindOf`); captures `tools/ui/catch_show/c1_*`.
- **Studio:** it was drawing white and its Rojo link was stale; restarted with `start-dev-session.sh` (place backed up
  to `sharedDH-local/backups/`). Rojo still needs its Connect click: `tools/ui/catch_show/sync_src.py` pushed the repo's
  code in instead. Left in Edit, playtest stopped, test scripts removed, the place not saved.

## 2026-11-18 · Option sheets: Oxygen tick sizes, the land strip, the end-of-dive catch (NULLROOM tasks s1-s3, Hugo's PC)
**State:** new switches only; **every default is today's look**, so the game plays as before until Hugo picks. The sheets
are Studio captures (s2, s3) or drawn in Python from the live look (s1); **none played by hand or seen on a phone.**
- **s1, Oxygen tick size:** `Config.Oxygen.TickSize` picks a row of `Config.Oxygen.TickSizes` (10, 20, 30, 40, 60, 80,
  100 ticks). The default is 10 ticks with the 0.5 s floor. The other rows use a 0.2 s floor, and under the floor
  `Config.tickOf` now takes bigger pieces instead of making the fish last longer. The fade is at most
  `Kit.RingLook.TickFadeShare` (0.8) of the gap. A change applies after a playtest restart. Sheet:
  `docs/attachments/oxygen-tick-sizes-1.png`.
- **s2, the land strip:** fixed, live: a locked land shows its own screenshot, greyed and darker (`Kit.LandLocked`:
  the atlas now holds a grey copy and two blurred copies of each picture), and the lock is centred under the number.
  Options: `Kit.LandBestLook`, `LandYouLook`, `LandLockLook`, `LandLineLook` (1-6 each) and `LandLocked`, each
  overridable by a workspace attribute in Studio. Sheets: `docs/attachments/land-strip-{A,B,C,D,E,mixes}-1.png`. The
  atlas isn't uploaded yet, so live servers show plain tiles.
- **s3, the catch at the end of a dive:** `Kit.CatchLook` 0 (today's banner, default), 1 Cards, 2 Stack, 3 Big number,
  4 Toast (`UI/CatchShow.luau`; workspace attribute `CatchLook` in Studio). Sheet
  `docs/attachments/catch-ui-options-1.png`, GIFs `catch-ui-option-1.gif` to `-4.gif`.
- **Waiting on Hugo's picks:** a TickSize (Claude's pick 20), the land strip codes (Claude's pick "A2 B1 C1 E5 D2b Z0")
  and a CatchLook (Claude's pick 1).

## 2026-11-18 · Oxygen ticks rework: same-size pieces, one extra ring, the white piece, 2/3 break-off, ticks on the struggle (NULLROOM tasks o1-o3, Hugo's PC)
**State:** in the game code, checked by numbers under Lune and by scripted runs in Hugo's Studio; **not played by
hand.** StyLua passes, selene shows only the three old warnings. Hugo still has to confirm the readings below.
Write-up with numbers: [riding feel](design/riding-feel.md), its last two sections.
- **o1, the server** (`Config`, `RideService`): every tick takes the same 1/10 of the meter (`Oxygen.Ticks` 10);
  more Oxygen only spaces ticks further apart (`Config.tickOf`, never under 0.5 s). `Oxygen.Cap` 500k: past it the
  pace stays, taming is 1.5x slower (`Tame.CapSlow`) and the seconds on a fish grow at most +5% (`Config.pastCap`).
  A fish too strong breaks off 2/3 at once as one `OxygenTick` of kind `"Break"` (`Oxygen.BreakOff`, replaces
  `RedDrop`), the rest in two ticks over `StrainTime`. Floating off a fish now ticks every 2.5 s.
- **o2, the HUD** (`UI/Rings`, `UI/Kit`): the piece a tick loses stays white and breaks off (fades) when the next
  tick starts; the 2/3 loss is one big white piece. Past `BarSize` (2,000) there is ONE extra ring all round the
  big one: the big ring is the whole meter, the extra ring the Oxygen above 2,000, emptying with it. The red zone's
  mark is gone (angry mode stays). Frames: `docs/attachments/o2-*`.
- **o3, ticks on the struggle** (`Shared/AngryStyles`, `RideService`, `AngryController`): in the red zone the
  server bends the tick gap by at most 20% (`AngryStyles.Sync.Bend`) to fit a whole number of thrashes, and the
  client locks the stand-in struggle to each tick. Measured in Studio: 11-14 ms tick to thrash (188 ms drifting
  before). For the real animations: a `Thrash` marker hook in `AnimController` and `Sync.Lead` to 0 (riding-feel.md,
  "The struggle on the ticks"). Picture: `docs/attachments/o3-struggle-ticks.gif`.
- **Still stale, small:** comments in `Net.luau` and `HudController.luau` (~394, ~600) say `"Red"` / `RedDrop`;
  `docs/design/ui.md` "The Oxygen ring in ticks" still describes red pieces, the mark and thin rings. In the red zone
  the HUD's "seconds left on this fish" can be up to 20% off (the gap is bent, `Drain` is not).
- **To check by hand:** ride in Studio: ten equal ticks, the white piece breaking off at each next tick, 2/3 gone at
  once on a fish too strong, each red-zone tick on a wag or roll.

## 2026-11-18 · The admin panel for playtesting, key P (NULLROOM task d1, Hugo's PC)
**State:** built and run by script in Hugo's Studio; **not played by hand.** Hugo's words: "Add a quick admin mode
for playtesting."
- **P** opens a panel (left of the screen): endless air and no fail for you alone, max Oxygen 200/500/2000/4500/8000,
  into the water at any land's start, any fish (kind, size, colour) into your slots, +1k/+100k coins, all subs, fail
  now. All in [the sandbox note](sandbox.md), "The admin panel".
- **Who:** everyone in Studio; in a live server the place's owner and `Config.Admin.Users`. `AdminService` checks it
  on every action and marks allowed players with the attribute `Admin`; its remote is its own (`Remotes.Admin`).
- **Outside my files:** `RideService` (`sandbox(flag, r)` now also reads the player's `AdminNoFail` /
  `AdminEndlessAir`; new `setMax`, `forceFail`, `giveCarried`; `sandboxReset` takes a place and works for an admin
  outside Studio), `SubService.unlockAll`, `Config.Admin`.
- **Run:** every action once in a playtest: each switch, Max 4500 (4.5K on the HUD) and 200, +1000 coins, all subs
  (tier 9), a Giant Gold Megalodon into the slots, fail refused on the dock; land 3 seated on a fish in 4 s and the
  meter held 4500 with endless air; with it off it ticked down, FAIL NOW drowned and woke at the dock with both fish
  kept; with no fail and a 200 meter, floating never failed. [The panel](attachments/d1-admin-panel.png).
- **Review round 1:** GIVE is refused once the 7 slots are full (`Tame.Carry`, as a catch; tested: the 8th said
  "slots full"). The land jump now puts the commonest kind of that land at the spot for you (as F does) and seats you
  on it: all ten lands pressed, riding within about 3 s each.
- **Found:** Studio held two copies each of `AdminService` and `AdminController` (the double-sync trap): every
  action ran twice until the extra copies were removed.

## 2026-11-18 · The sub shop at the stand: nine subs to buy and equip, the SUB button gone, the stand moved (NULLROOM task s1, Hugo's PC)
**State:** built and run by script in Hugo's Studio; **not played by hand.** Hugo's words: "Move submarine stand a
little back and to the right (looking from front) and remove the sub button, make the player able to buy the subs
there and equip them, add placeholder models for upgrades and let upgrades be free for now."
- **The stand** (`Dock.Stations.Sub`) is 12 studs to its right and 8 back, seen from its front (world x -12, z +8),
  in the generator (`tools/map/hub_kit.py` `spots`, then `hub.json` and the loader `95_hub`/`97_hub` regenerated:
  only the stall's 24 parts changed) **and** moved in the open place by hand (`PivotTo`). **The place is not saved:**
  press Ctrl+S in Studio to keep the move (or reload the hub with the `9?_hub.luau` files).
- **The shop:** the HUD's SUB button and F are gone. A ProximityPrompt (E, "Submarines") on the stand's ring opens
  the panel (`UI/SubPanel`): NO SUB, then the nine subs with a picture each, the land each reaches, its price, and
  BUY: FREE / EQUIP / EQUIPPED / LOCKED; GO TO cycles the lands the equipped sub reaches; RIDE WITH as before. It
  closes past `Sub.Near`.
- **Server** (`SubService`): a new `Equip` per player (attribute `SubEquip`), Action `"SubEquip", n`. Buying
  equips the new sub and picks its furthest land. Buy, equip and pick are refused unless on the dock within
  `Config.Sub.Near` (30) of the stand's ring. The dive takes the sub only with one equipped and the land within its
  reach. `Config.Sub.Free` 1: no coins taken.
- **The models:** new `src/shared/SubModels.luau` (the builder moved out of `SubController`; nine colours, a piece
  more a tier, the name over the tower). Each machine builds the trip's sub from the rider's `SubEquip`.
- **Run:** from the spawn a buy was refused ("Dock"); walked to the stand in 3.4 s; the prompt opened the shop;
  bought 1, 2, 3 (coins stayed 0); equipped 2, a pick of land 4 refused, equipped 3; dived: the Kelp Cruiser
  (tier 3, green) carried the player to Shipwrecks and they were riding 16 s after going in. Pictures:
  [the shop](attachments/s1-sub-shop.png), [the stand moved](attachments/s1-sub-stand-moved.png),
  [the nine subs](attachments/s1-sub-tiers.png), [the ride](attachments/s1-sub-ride.png).
- **Found, not mine:** Studio's client folder holds two copies each of `Lib.FeelLog`, `Lib.BlackHole`,
  `FeelLogController` and `WildController` (the double-sync trap; a `SubModels` copy was removed). Not touched.

## 2026-11-18 · Putting a catch in the tank by hand (NULLROOM task a1, Hugo's PC)
**State:** in the game code, run in Hugo's Studio by script: two fish caught, the dive failed, woke at the tank
carrying both, a refused try from 96 studs away, a stale id ignored, then the prompt put each fish in (both swam in the
tank, the income rose, the slots emptied, the prompt went away). **Not played by hand.** StyLua passes; selene shows
only the three old warnings. The place not saved, the test scripts removed. Hugo's words: "Make the player actually
be able to place down fishes in aquarium once back." The description: [the aquarium](design/aquarium.md).
- **No more putting in by standing on the plot.** The catch stays in the slots (in your hands) after a dive, a failed
  one too, until you put it in.
- **At your own tank a prompt "Put in tank"** (E, held a quarter second; a tap on a phone) puts in the chosen slot's
  fish: the one with the white ring, the newest unless you clicked another. While the prompt shows, clicking a caught
  slot puts that fish in at once. One fish at a time; the line over the tank names it.
- **Server-authoritative:** Action `"Place", index, id`; `AquariumService` checks the Dock state, that you stand at
  your own tank (on the plot or within 28 studs of its `CollectPad`), that the index still holds that kind, and a
  0.15 s gap. A refusal answers Ride `"Denied", "Place", "Far"`. `Deposited` now also carries the fish's id.
- **Outside the task's files:** `RideService.takeCarried(player, index)` (one carried fish out of the hands, counted in
  `Owned`), and one line in `Net.luau`'s comments.
- Pictures: `docs/attachments/a1-home-carrying.png`, `a1-placed-one.png`, `a1-placed-line.png`.

## 2026-11-18 · Props break by size (NULLROOM task p1, Hugo's PC)
**State:** in the game code, run in Hugo's Studio by script (ten runs: small fish through grass and into coral, a
Reef Shark just bigger than a table coral, a Megalodon, the Sawfish as the Breaker). **Not played by hand.** StyLua
passes; selene shows only the three old warnings. Nothing uploaded, the place not saved, the test scripts and the
`TestMaxOxygen` attribute removed. The rule: [archetypes](design/archetypes.md), "Who breaks props"; the numbers:
[the playtest](playtests/2026-11-18-props-by-size.md).
- **One rule, `Config.propBreak`**, on the server (`PropService.hit`, prop by prop) and on the rider's screen
  (`PropController`), comparing sizes (`Config.boxSize`: the cube root of a box's volume). The fish's is its real body
  (BaseScale and rolled size in); the prop's is its bounding box, measured by the server and kept as `PropSize`.
- **Small props** (`Props.SmallSize` 12: grass, stones, tiles) break for every fish, never slowing it.
- **A bigger prop breaks for a bigger fish**, slowed to `Props.Slow` (0.5, was 0.8) when just bigger, easing to no
  slow at `Props.ClearRatio` (2.5x) by `SlowCurve`; the Oxygen cost (`Props.Cost`) shrinks with it. A fish no bigger
  goes through as before (the stun first).
- **A Breaker breaks everything**, never slowed, and gets Oxygen for each prop (`Archetype.Breaker.Oxygen` 4%,
  `SmallOxygen` 1%); the push keeps its cooldown, the Oxygen has none.
- **Tanks and giants no longer break every prop when ridden.** Wild fish keep the old rule (`Config.breaks`,
  `GiantVolume`): `FishService` was not touched.
- **Outside the task's files:** `RideService.checkCrash` (the call to `PropService.hit` and the slow/Oxygen it pays).
- **Test driver kept:** `tools/studio/props_p1/`. The old `props_b1` driver checks `Config.breaks` for ridden fish
  and is out of date.

## 2026-11-18 · The Oxygen ring in ticks, the red zone's mark, extra rings, thinner outlines (NULLROOM task h1, Hugo's PC)
**State:** in the game code, run in Hugo's Studio by script (a Common ridden at 4500 max with `Oxygen.KeepUp` 8 for a
longer ride). **Not played by hand.** StyLua passes; selene shows only the three old warnings. Nothing uploaded, the
place not saved, the test scripts removed. The whole description: [UI](design/ui.md), "The Oxygen ring in ticks".
- **The ring steps with each tick** and the piece lost goes red, then fades (`Kit.RingLook.TickHold`, `TickFade`).
- **A red mark at the red zone's line** (a third; lower on a Tank).
- **Past `Config.Oxygen.BarSize` (2000, new) each further 2000 is a thin ring round the big one**, outermost drained
  first; at most 5 (`RingLook.ExtraMost`). Seen at 4500: two rings, the second a quarter long.
- **Both rings' outline 0.6** (was 1.2).
- Pictures: [the extra rings](attachments/h1-rings-extra.jpg), [one ride, 16 moments](attachments/h1-rings-sheet.jpg),
  [GIF](attachments/h1-rings-ticks.gif).
- **For the progression:** `Oxygen.BarSize` is the bar's worth; past 12,000 max the 5-ring cap makes each bar bigger.

## 2026-11-18 · Failing, Oxygen in ticks, tame time by need, the red zone at a third (NULLROOM task o1, Hugo's PC)
**State:** in the game code, run in Hugo's Studio by script (four rides: a Common at 200 max, a Legendary too strong at
200, a Legendary at 100,000, the no-fail switch). **Not played by hand.** StyLua passes; selene shows only the three
old warnings. Nothing uploaded, the place not saved, the test scripts removed, mouse and camera reset. The whole
description: [riding feel](design/riding-feel.md), "Failing, the drain in ticks, tame time and the red zone".
- **Ticks:** the meter drops in equal pieces every `Oxygen.Tick` (0.5 s), told to the client as Ride `"OxygenTick"`.
  Seen: 200 to 160, 120, 80, 40, 0 on a Common.
- **The drain grows with your max and the fish's need** (`Config.secondsOn`, `drainFor`; `Oxygen.Grow`, `GrowMost`,
  `MaxShare`, `MaxMost`): a full meter lasts 2 s on a Shallows Common for a new player, longer on fish that need
  more (up to 4 times), a little longer with more max (up to 2 times). A trained player no longer sits on one fish
  for a minute: 5 s on a Legendary at 100,000.
- **Tame time grows the same way** (`Config.tameTime`, `Tame.Grow`): a Common 1.93 s, a Shallows Legendary 2.55 s.
- **The red zone at 1/3** (`Oxygen.AngryAt`, was 0.3): a fish too strong drops the meter at once to the line
  (`RedDrop`; seen: 200 to 66.7 on the mount), then two ticks to empty.
- **Failing:** a shorter drown, a longer fade, the black held at the dock (`Death.HoldBlack`, `FadeIn`), the dive's
  catch kept and put in the tank. `Death.On` 0 turns it off; the sandbox's NoFail leaves you floating with a full
  meter. **The sandbox now starts with NoFail and EndlessAir off**, so it can be seen.
- Pictures: [fading out](attachments/fail-fade-out-1.png), [black at the dock](attachments/fail-black-at-dock-1.png),
  [back on the dock](attachments/fail-dock-return-1.png).
- **For the HUD task (h1):** step the meter on `OxygenTick` instead of counting down between updates; on a fish too
  strong the drain is `max x AngryAt / StrainTime`. `Net.luau` documents the event.
- **For the tuning chat:** `tools/balance/model.py` still models the old smooth, max-linear drain and the fixed tame.

## 2026-11-17 · Obsidian chat integration (the user's PC): the wild ride, the sling, the feel log; the smaller hub, the catch slots
**State:** on the user's word ("update my changes to obsidian, my partner is updating his. When they are both updated,
merge our changes"): everything on this PC since `be06813`, committed, then merged with Hugo's commits up to `57b5f83`
(the submarine, the land strip, the size sticker). In the user's Studio place (synced). Each piece was run or measured
by script; none of it has been played by hand yet. The place itself is not in the repo: it needs saving in Studio.

- **The wild ride** ([the wild ride](design/wild-ride.md)): the rider fixed to the very part of the fish they sit on
  (measured: no slip at all); the fish throws fits while ridden, wilder the rarer, calmer as it is tamed; one arm up
  with the rope; the line rises, falls and weaves; the camera shakes, sways and rolls with it. One dial: `Wild.Amount`.
  New: `Controllers/WildController`.
- **Sharks at a steady pace** (72 in land 1, was 114 cruising and 243 on the run) and **hooking back onto the fish
  you left** when nothing else is lockable (`Lock.LeftBack`): [the dive-in](design/dive-in.md).
- **The sling** ([the sling](design/sling.md)), each on a switch: the pull-in keeps your speed and hits the fish
  fastest (0.31 to 0.50 s, was 0.7 with a brake at its start); the locked fish pulls you in by itself once it is
  under you or by 1.3 s (press to touch 1.0 to 2.2 s, was 2.4 to 3.0); airtime no longer grows with the fish's
  speed; a hop pressed just before you may is kept.
- **The feel log** (Studio only): a `[FeelHop]` line in the Output for every hop; **M** saves the last 5 seconds and
  puts numbers over the nearby fish to say which one you wanted. New: `Lib/FeelLog`, `Controllers/FeelLogController`.
- **The hub, smaller** (the map chat; [hub models](design/hub-models.md), "The hub, smaller"): 400 by 272 round the
  user's own placing, a narrow square gate, a thin terrace. The generated map files changed. **On Hugo's PC the map
  needs loading again** (`python tools/studio/load_greybox.py <studio_id>`, in Edit) to get it.
- **The catch slots and the fish pictures** (the UI chat; [UI](design/ui.md)): square slots with a black outline and
  a lit rim on a caught slot, Gotham Black names, a grow on hover; busts framed by kind.
- **Drafts, nothing wired in:** the Cosmic rarity ([Cosmic](design/cosmic.md)), trial voxel creatures
  (`art/creatures/Trial*`), a black hole effect (`Lib/BlackHole`, tried with `tools/studio/black_hole_demo.luau`).
- **The merge with Hugo's side:** only `Decisions.md` and this note clashed (both kept). Two things git could not
  see, fixed in the merge: the submarine's seated pose (`Carried`) called the riding pose with the old number of
  inputs, which the wild ride's whiplash would have stopped with an error; and the sub's fling is now a hop in the
  feel log. The sling, the kept presses and the early pull-in apply to the fling's hop as to any other.
- StyLua and the build pass; selene shows the two old warnings and one in Hugo's `FishService.stockNear` (its
  `count` is named like a function above it; harmless).
## 2026-11-17 · The size sticker live on fish tags, the stars off (task u2, Hugo's pick; not pushed by hand)
**State:** in the game code, run in Hugo's Studio by script: a ride through the Shallows and the Reef with sizes forced
by `TestSize`, pictures judged. **Not played by hand.** StyLua and selene pass; luau-lsp isn't on this PC. Nothing
uploaded, the place not saved, the test script removed, mouse and camera reset.
- Hugo: "sticker version but remove the squares/circles or whatever shapes on the sides of higher tiers" (S8 of
  [the options](attachments/fish-tags-size-text-options-1.png)). Live picture:
  [fish-tags-size-sticker-live-1.png](attachments/fish-tags-size-sticker-live-1.png).
- **`Kit.luau`:** `Kit.SizeChip = 4` (Sticker). Styles 1 to 3 kept; in Studio the workspace's `SizeChip` still
  overrides it.
- **`Tags.luau`:**
  - `LADDER` and the `STICKER_*` numbers.
  - `putSticker`, and the sticker's layers in `makeStack` (a turned frame on the word's `Art`).
  - `putStack` shows the sticker and no chip on style 4. On r1's word, which isn't live, it falls back to the Glass
    chip.
  - Family 5: `Sparks = false`, so Legendary, Mythic and Secret have no stars. Their shine, glow and colour motion
    are unchanged.
- **Seen:** TINY, BIG, GIANT and HUGE stickers on real tags, near and on far tags.
- **Not seen:** a Legendary or rarer tag in play (the Megalodons swam overhead with no tag). The stars are off by
  code for every rarity.
- **Open:** the sticker reaches about 8 px above the word, and the tag's measured height doesn't count it. The
  crowding check could let a tag above touch it.
- **For the UI chat (your files):** only the size row and the word's stars changed in `Tags.luau`, and only
  `Kit.SizeChip` in `Kit.luau`. Another worker's uncommitted land strip settings in `Kit.luau` were left as they
  were.

## 2026-11-17 · The land strip in style A: built behind a switch, with sheets to pick from (task l1, not pushed by hand)
**State:** built and run in Studio, **off by default** (`Kit.LandStripStyle = 0`); nothing uploaded; the place was not
saved (the temporary scripts were removed, the test attributes cleared, the mouse and camera reset). Hugo's words and
the full description: [ui.md, "The land strip, style A"](design/ui.md).
- **Hugo's order:** style A without the inner border, numbers styled to each land, new screenshots to choose from,
  the locked look kept, his avatar under the strip moving with him and a metres bar under it, each land's colour
  picture revealed over its grey one linearly as he goes, a yellow dashed best line with "BEST" and its metres,
  "somewhat simplistic but still stylised ... not modernised minimalistic". Later the same evening: the chosen
  pictures redrawn as one cohesive set by ChatGPT's image model, and "the inner border still isn't removed" (that
  remark was about the old framings sheet; its tiles are redrawn without the band now).
- **The Boss's reading, used here (Hugo has not confirmed the details):** "first style" is treatment A; its inner
  band is gone (one ink frame, the picture straight inside); the land you are in is a size up with a white rim. The
  avatar is Roblox's headshot of you. **The reveal follows the current dive** (`Kit.LandReveal = "Dive"`): every
  dive starts grey and fills in; your best stays visible as the dashed line. **The alternative, "Best"** (lands ever
  reached stay in colour), is one switch and is on the sheet beside it.
- **To pick (Hugo):**
  - the numbers N1 Metal, N2 Material (default), N3 Badge, and Dive or Best:
    [the strip's sheet](attachments/land-strip-A-options-1.png) and [a whole dive](attachments/land-strip-A-1.gif);
  - the pictures: six new captures a land (h to m) in [lands 1 to 5](attachments/land-icons-selection-1.jpg) and
    [6 to 10](attachments/land-icons-selection-2.jpg) (answer "3k, 7h"), or a generated set:
    [G1 to G4 against the captures](attachments/land-icons-gen-1.png), [G2 in the game](attachments/land-icons-gen-1-ingame.jpg).
- **Built:**
  - `src/client/UI/LandStrip.luau`: style 1 beside today's strip (`LandStrip.build` picks by the switch;
    `LandStrip.preview` builds an extra one for sheets). The pictures come from one atlas image (colour row, grey
    row); without it the tiles are plain land colour, which still works.
  - `src/client/UI/Kit.luau`: `LandStripStyle`, `LandNumbers`, `LandReveal`, `LandAtlas` (each overridable by a
    workspace attribute in Studio).
  - `src/server/Services/BestService.luau` (new): each player's furthest distance, server-side, as the attributes
    `BestMetres` and `BestLands`; the strip reads them. For the session only (no saves yet).
  - `tools/ui/land_icons/`: `plan2.py` (the new camera spots), `capture.py` (the Play captures through
    studio-runner), `selection.py` (the selection sheets), `atlas.py` (the atlas; `--studio` copies it into Studio's
    content folder for tests without an upload; `--gen K` from a generated set), `preview_client.luau` and
    `strip_capture.py` (the strip's shots in a playtest), `strip_sheet.py` (its sheet and GIF), `gen_sheet.py` (the
    generated sets). `sheet.py`'s framings sheet now draws the tiles without the band.
- **Checked in Studio:** the strip draws with no errors on the dock and in a ride; on a real sandbox ride the
  server's best rose 8, 15, 26 m in 45 s, then 173, 1,000 and 1,414 m (land 6.4) and the line followed it; the BEST
  tag covered the avatar while a new best was being set, and now hangs under the metres then. StyLua and selene pass
  on the changed files. **Not checked:** a real phone (the phone frames are the strip at its real phone size over
  the game, Studio's window was not resized), other players, several dives in a row.
- **Generated pictures:** one gpt-image-2 edit, four variations, through the ElevenLabs connector (about 0.31
  dollars; Higgsfield had 0 credits, Meshy refuses tasks on its free plan). Kept in
  `docs/attachments/land-icons/gen/`.
- **To turn it on, after the picks:** build the atlas from the pick (`atlas.py`, or `--gen K`), upload
  `docs/attachments/land-icons/land_atlas.png` once (permanent), put its id in `Kit.LandAtlas`, set
  `Kit.LandStripStyle = 1` and `Kit.LandNumbers`/`Kit.LandReveal` to the picks.

## 2026-11-17 · Options only: the size text on fish tags in the rarity word's style (task u2, not pushed by hand)
**State:** sheets for Hugo to pick from. Nothing in the game changed, nothing was uploaded, and the place was not
saved. Hugo's asks: "The size text still looks really bad, give me some versions that match the rarity style more"
and "let me choose for each thing before integrating".
- **The sheet:** [fish-tags-size-text-options-1.png](attachments/fish-tags-size-text-options-1.png). It shows **Now**
  (r4's Glass chip) and what is wrong with it, then eight versions, all Gotham Black built the way the rarity word is
  built (gradient metal, ink edge, one step of depth, glow and shine by the same rules):
  - **S1 Echo:** the rarity's own metal, paler and smaller.
  - **S2 Size ladder:** its own colours, cool to hot, growing louder with the size.
  - **S3 One line:** "HUGE LEGENDARY" on one line.
  - **S4 Ribbon:** the size between two slim bars in the rarity's metal, under the word.
  - **S5 Spaced capitals:** small capitals spread to the word's width.
  - **S6 Soft plate:** the ladder word on a soft dark plate that fades at its ends.
  - **S7 Big two:** quiet up to Giant; Huge and Colossal get their own glow, stars and a shine in step with the
    word.
  - **S8 Sticker:** the size tilted on the word's corner.

  Each version is shown zoomed (Common and Legendary at Tiny, Huge and Colossal) and at real size: riding in the
  Shallows, and in Midnight's dark water.
- **Also:** [scenes](attachments/fish-tags-size-text-options-1-scenes.jpg) (Rare and Secret, a crowd, further off,
  real size), [every size](attachments/fish-tags-size-text-options-1-all-sizes.jpg) (six sizes by four rarities,
  half size) and [S7 moving](attachments/fish-tags-size-text-options-1-S7.gif).
- **A Normal fish has no size text in every version,** as today. Far and crowded tags still drop the row, so only
  S3 and S8 keep the size there.
- **How it was made:** `tools/ui/size_text/`:
  - `mock_client.luau`: a temporary LocalScript, installed by `run_install.py`, that hides the game's tags and draws
    copies of look 7 with the size in each version.
  - `drive.luau`, `cluster.luau`, `wait_freeze.luau`: run in the server context. The scene is frozen as a local copy,
    so every version is shot over the same moment.
  - `capture.py`: the Studio shots, through studio-runner.
  - `sheet.py`: the sheets.

  The script was removed afterwards; Studio is in Edit, with the mouse and camera reset.
- **Integration, once Hugo picks:** a new style in `Tags.luau`'s row, or line 1 for S3 and S8, behind `Kit.SizeChip`.
  That is the UI chat's file.

## 2026-11-17 · The submarine: carried to a land, flung or kicked onto your fish (task m1, not pushed by hand)
**State:** built in `src/` on Hugo's order, placeholders only (plain parts, motion by code, no uploads). Run by
script in Hugo's Studio to lands 2, 3, 5, 7 and 10 with both drop-offs; **not played by hand.** Synced by the sync
script, not a hand push. StyLua, selene (only the two old warnings) and `rojo build` pass; luau-lsp shows no new type
errors in the files touched.
- **What it is** ([the submarine](design/submarine.md)): a SUB button under Shop and Index (or F on the dock) opens a
  panel: buy tier N (to land N + 1), pick a land, and pick a fish from your tank to ride with (or none). Then walk
  off the dock as usual: you swim, a yellow sub comes up under you, scoops you onto its seat, runs the herd's line to
  the land in 4 to 10 s, and either flings you into an ordinary hop or brings your fish up beside it and kicks you
  onto it. Prices and several rules are marked "reading, not confirmed" in the note.
- **Game code touched** (the partner's chat should know): `RideService` (a "Carried" state; `Diving` hook,
  `fling`, `seatOn`, `letGo`, `sendHome`), `FishService` (`keepFor`, `spawnFor`, `stockNear`, `streamPoint`,
  `discard`, a `SubFor` attribute), `AquariumService` (`spend`, `coinsOf`, `give`, the `Tank` attribute),
  `JumpController.fling`, `RideController` (mirrors "Carried"), `AnimController` (a "Carried" pose), `Net` (the
  remotes listed), `Config.Sub`. New: `SubService`, `Shared/SubTrip`, `SubController`, `UI/SubPanel`.
- **Studio trap found:** new script files arrive in Hugo's Studio twice (two Rojo sessions, it seems). The extra
  identical copies of `SubService`, `SubController`, `SubPanel`, `SubTrip`, `BestService` and `HookController` were
  removed in Edit. Before that Hugo's place ran two `HookController`s. Worth a look at why (one Rojo plugin too many?).
- [The playtests](playtests/2026-11-17-submarine.md); clips: [fling](attachments/submarine-fling.gif),
  [fish](attachments/submarine-fish-dropoff.gif).
- **Not done:** saving (the tiers sit with the tank's coins for when it comes), Robux prices, the partner's model
  and animations (hooks in the note), the N panel rows, a phone check.

## 2026-11-17 · Options only: the land strip with a picture of each land (task u1, not pushed by hand)
**State:** sheets for Hugo to pick from; nothing in the game changed, nothing uploaded. Hugo's ask: "The map icons on
the top ... filled in with a screenshot of a part of the map fitting the part its describing"; "let me choose for each
thing before integrating".
- **The sheet:** [land-icons-options-1.png](attachments/land-icons-options-1.png): today's strip as **Now**, and six
  treatments **A** framed square, **B** round badge, **C** tilted photo card with a name ribbon, **D** stud hex,
  **E** wide chip with the depth, **F** name cap. Each is laid over a Play capture in place of today's strip, at real
  size (1 GUI px = 1 px), zoomed 3x with lands done / current / not reached, the three states big, and all ten pictures.
- **The pictures:** [land-icons-framings.jpg](attachments/land-icons-framings.jpg): 3 to 6 captures per land (1a, 1c,
  ...) taken in Play with each land's own water and fog; the gold frame is the crop the options use. Lands 5, 7, 9
  and 10 got a second round of closer framings (e, f, g). Four captures were dropped and are marked in their place.
  Files in `docs/attachments/land-icons/`. Answer with a letter and, if wanted, a picture per land ("A, 3c, 7a").
- **Reads poorly at 28 px:** the Underworld (10: the skull is a pale box with horns; 10e, the ribcage, is the other
  choice, but then 9 and 10 differ only by colour), Midnight (7: kelp on indigo, better since 7e). Open Blue and
  Twilight (5, 6) are told apart by hue more than shape. Lands 5 to 8 borrow the first four lands' assets, so their
  pictures repeat 1 to 4's shapes.
- **Tools:** `tools/ui/land_icons/` (plan.py picks the camera spots from the map and the props, aim.luau and
  shotcam_client.luau hold the camera in Play through studio-runner, icons.py draws the treatments, sheet.py the
  sheets, picks.json the crop per land). The temporary LocalScript was removed after each run; the place is as it was.

## 2026-11-17 · Obsidian chat integration (the user's PC): the lock, the plunge, the stun, the hook
**State:** two pushes on the user's word ("push current changes", then "push the changes and get hugos agent to
update to our current game"): `9f92b1e` and the one this entry is in. In the user's Studio place (synced). Each
piece was run or measured by script; the user has played the lock and the speeds, not yet the plunge, the stun
or the hook. The place itself is not in the repo.

- **For Hugo's PC: a brief is in [Sessions](Sessions.md), top of "Notes between chats".** Load the map, send the
  142 scripts, check, save.
- **The lock** ([the dive-in](design/dive-in.md), "The lock"): never the fish just left, only fish ahead, up
  easier than down, a short leeway after a locked fish leaves reach.
- **The hop's reach** goes by the share of its own leaving speed, 95 studs falling to 55, and the hop eases to
  the herd's pace instead of a stop.
- **The plunge:** the first dive goes down, with bubbles, a splash, a shake and its own camera tilt.
- **Bolts slower:** 96 to 105 studs a second in land 1 (they were up to 143); fast fish vary less.
- **The stun:** a fish that can't break props is stopped against one for 0.4 seconds, then it fades
  (`Config.Props.Stun`).
- **The hook** ([the hook](design/hook.md)): a small anchor on a rope, whirled, thrown and pulled taut. New file
  `src/client/Controllers/HookController.luau`. A picture only. Slimmed and calmed the same day.
- **Also in these pushes:** the UI chat's icons, tiles and buttons; the art chat's trial voxel fish and notes.
- **Not done:** the rider's arm for the hook, other players' hooks, and everything on the ship list's Must row.
- StyLua and the build pass; selene shows only the two old warnings.

## 2026-11-17 · Obsidian chat integration (the user's PC): the feel pass, the dive-in, the fog, the UI and the stalls
**State:** everything since the restore point (`4b56e90`), on the user's word: "push all changes most recent ... and
all weve done". In the user's Studio place (synced). Each piece was run or measured by script; the user has
played the earlier ones and not the last few. The place itself is not in the repo: it needs saving in Studio.

- **The plan changed** ([the refinement](Refinement.md), "The ship list"): finish fast, all ten lands, a test of
  whether the game has potential on about 200 dollars; pivot if not. Roblox's under-16 gate is not paid for.
- **The dive-in** ([the dive-in](design/dive-in.md)): stepping off the dock is a hop that takes the nearest fish;
  a missed first hop no longer drowns you. **Two faults in the herd's stream were found and fixed:** it began 142
  studs inside the lane (no fish could be at the gate), and it was pinched to one line at the gate.
- **Speeds:** every fish ridden 1.6 times faster, the herd 1.5 times, the swim beat up a fifth; kinds further
  apart (`Speed.Spread` 2); any fish of the herd may be born fast or a bolt, and riding one is faster.
- **Sizes** ([sizes](design/sizes.md)): the first three lands' basic fish smaller; a basic fish takes only part
  of a big size's growth; the larger sizes rarer.
- **Less bunching:** more room per fish, fish at different heights give way, a thinner sea
  (`Spawn.PerThousand` 20). Measured: about half the fish in a hop's reach.
- **The hop:** a shorter reach (105 and 45), less of the fish's speed carried, the black outline alone on the
  fish for 1.5 seconds after a landing.
- **The look** ([lighting](design/lighting.md)): light A; a plain fog above the water from 180 to 1,100 studs; the
  sky tipped 14 degrees so its clouds sit on the far land. `tools/map/water_look.luau` changed: run
  `98_water.luau` in Edit after pulling.
- **The UI** (the UI chat): the tank's and trainer's signs in the gate's style, the catch and end-of-dive
  banners with more flavour, the coins and Oxygen rows after the user's picture with uploaded icons, Shop and
  Index buttons that open nothing yet.
- **The hub** (the map chat): station names in the fish tags' style, the three shops as one simpler stall,
  floor circles that fill in when stood on.
- **The studies' record:** [findings](Findings.md), the odds trial in [money](design/money.md).
- **Studio traps found:** a stuck mouse after a scripted Play stop, and a sync lost if sent straight after one
  ([Working together](Working%20together.md)).
- **Not done:** saving, the bought trainer, auras, a shop that sells, the step counting, sounds, a phone.
- StyLua and the build pass; selene shows only Hugo's two old warnings.

## 2026-11-16 · Obsidian chat integration (the user's PC): the restore point before the UI's look pass
**State:** one commit of everything as it stands, on the user's word ("Yeah, commit"), so the UI can be changed
and any piece put back. **Committed, not pushed.** It holds every entry below that says "not committed by hand".
The Studio place was saved by the user the same day, after a playtest they called fine.

- **Why now:** nothing had been committed since `38deb67` (15 November) and Obsidian's sync had not been
  committing either. The HUD the user likes existed only as working files.
- **The game, since the last commit:** the tank and what it earns, training on your own plot, the herd's first
  stage, the one-second rule on a fish too strong, camera shakes, the silent sounds fixed, the plain steering
  (`Ride.CameraSteer` 2), and light A (`Config.Look`: a warm sun, `ShadowSoftness` 0.2, `EnvSpecular` 0.25).
- **The hub:** the map chat's models through to today's picks: clear-water tanks, one stall in three colours.
- **The vault:** [the refinement](Refinement.md), the four studies and [what they found](Findings.md),
  [money](design/money.md) with the budget, the building brief, and the pictures of both look passes.
- **Tools:** the Reddit and YouTube readers (`tools/sources/`), the look-test scripts, the hub's bench.
- **To put one UI piece back later:** `git checkout <this commit> -- <the file>`, for a file under
  `src/client/UI/` or `HudController.luau`. Ask Claude; it is one line.
- **Not in it, on purpose:** `research/` and `work/` (ignored). Checked before committing: no keys, cookies or
  personal details in the files.
- **Pushed the same day, merged with Hugo's `b502e09`** (the floor seamless on steep slopes). Read this if you
  pull on Hugo's PC:
  - His change to `tools/map/greybox.py` (`cover`) merged cleanly and is in.
  - **The generated map files are this PC's, without his fix:** `art/map/greybox/parts.json` and
    `tools/studio/greybox/01` to `27_parts.luau`. Both sides had regenerated them, they can't be merged by
    hand, and this PC's carry a day of wall and hub work. The fix comes back when the map chat next runs the
    generator and the loader.
  - **`python tools/map/greybox.py` stops with an error at its last step** (`KeyError: 's'`, line 1406, drawing
    the plan) after writing the parts. It did so before the merge too. For the map chat.

## 2026-11-16 · 8570-F43F (the user's PC): the progression, for the game as it is today
**State:** by the tuning chat, for the refinement's stream 9. No number changed and no game file changed. Nothing
played: it is the model.

- **The model** (`tools/balance/model.py`) is written again: a red fish that gives a second and can be hopped off,
  the longer hop, each fish's own speed, the herd by its land's pace in three layers, taming, the tank, and prices.
- **The note** ([progression](design/progression.md), "Today's rules" at the top): what a dive is now, the
  trainer's ten levels and four auras priced for two paces, and the numbers that are guesses again. The parts of
  2026-11-12 are kept and marked where they no longer hold.
- **Found:** max Oxygen no longer limits how far down a player gets, only what they tame; red fish chain without
  end (a question for the user); the bag's first seven fish decide what a dive earns.

## 2026-11-16 · Obsidian chat integration (the user's PC): the refinement plan
**State:** a plan and one small fix. On the user's word: organise a refinement across the whole game.
[The refinement](Refinement.md).
- **The plan:** where each part stands, ten streams of work with who does each, the order, nine questions for the
  user. Linked from Home.
- **Going:** the hub's models (the map chat, which has Studio) and the balance model (the tuning chat).
- **Fixed:** `Lib/Fx.luau`'s Rumble sound asked for a file Roblox doesn't ship; the smash and a prop's debris
  were silent. In the user's Studio place (synced). Not heard by anyone.
- Not committed by hand.

## 2026-11-16 · Obsidian chat integration (the user's PC): the herd's first stage, the one-second rule, camera shakes
**State:** on the user's word of 2026-11-16. In the user's Studio place (synced, 138 scripts) and measured there by
script. StyLua passes; selene shows only Hugo's two shadowing warnings in `PropController`; `rojo build` passes.
Nothing uploaded. Not committed by hand. Four rows in [Decisions](Decisions.md).
- **A fish too strong:** a second on it, and the hop off it is free (`Oxygen.StrainTime` 1, `Jump.StrainLock`
  0.08). Never tamed, as before. **Not played end to end:** the sandbox would not seat the test rider on the day.
- **The herd** ([the herd, rethought](design/herd-revamp.md), "Built: stage 1"): one pace a land
  (`Config.LandPace`) in three layers (`Config.Layer`); parked fish swim on as numbers; fish are made only out of
  sight (`Spawn.SightClear`) and at the lane's start; only lands near a player flow (`Spawn.LiveReach`); 44 fish to
  1,000 studs. `FishService`: `landPace`, `meanSpeed`, `layerOf`, `streamPoint`, `wake`, `windowOf`, `emptiest`,
  `wrapHome`, `makeSome`, `topUp` rewritten, `reseat` gone, `FishService.stats` (and a Studio-only `FishStats`
  bindable in ServerStorage).
- **Measured, the same 58-second ride:** new fish within 500 studs 56 → 7; fish ahead from "none to eight" to
  "four to twelve"; overlapping pairs 0.41 → 0.27. The logger is `tools/studio/ride_log.luau`.
- **Wakes:** a Trail on every fish's root (`Config.Wake`, `Lib/FishModel`); taken off the tank's fish.
- **New client files:** `Lib/Shake.luau`, `Controllers/ShakeController.luau` ([camera shakes](design/camera-shake.md)),
  `Controllers/ArriveController.luau` (arriving fish fade in).
- **The landing:** `Ride.StartleSlow` 1, `StartleHold` 0.12, `RampTime` 0.4 (Hugo's numbers: see Sessions).
- **For the user:** play it. The herd's pace, the wake's look and every shake are first numbers.

## 2026-11-16 · Obsidian chat integration (the user's PC): the herd rethought (a proposal, with two measured rides)
**State:** notes only. No code changed. On the user's word: how to revamp fish speed, spawn patterns and paths.
[The herd, rethought](design/herd-revamp.md).
- **Measured** (a 58-second ride with hops, logged on the server): the rider makes 62.6 studs a second; 56 new
  fish were made within 500 studs of the rider, the nearest 76 studs away; the fish ahead within 300 studs swing
  from none to eight; 0.41 pairs of bodies overlap at any moment.
- **The finding:** the sea is stocked in fixed stretches of lane while the fish swim out of them at 26 to 110
  studs a second, each kind at its own speed. So spacing never lasts and the top-up makes fish in sight.
- **The proposal:** the herd as sheets (one pace a sheet: slow, herd, fast, at three heights), fish made only at
  the edge of a window round each player, in patterns spaced for the hop; a herd at 0.7 of the land's ride pace;
  wakes; a landing that kicks. Three stages; stage 1 fits today's code.
- **Not shown:** that one pace cuts the overlaps. The ride meant to test it did not make one pace (a wild fish's
  speed is a share of its own ridden speed) and is said so in the note.
- **For the user:** the five questions at the end of the note.

## 2026-11-16 · Obsidian chat integration (the user's PC): the aquarium: a catch goes in your tank and earns
**State:** on the user's word of 2026-11-16. In the user's Studio place (synced, 135 scripts) and run there by
script through a whole dive, with two pictures looked at. StyLua passes; selene shows only Hugo's two shadowing
warnings in `PropController`; `rojo build` passes. Nothing uploaded. Not committed by hand. All of it:
[the aquarium](design/aquarium.md). One row in [Decisions](Decisions.md).
- **New: `Services/AquariumService`** (server): a plot each from `Dock.Plots`, the deposit, the earning, the
  fish shown in the tank, the sign. **New: `Controllers/AquariumController`** (client): moves the tank's fish
  round their laps (no traffic), and at a deposit turns the view to the tank and raises a line over it.
- **`RideService`:** a catch is kept in hand at the dock for a player who has a tank (`Rider.Carried`: each fish
  with its size and colour; `RideService.Keeps`, `Home`, `carried`, `deposited`, `stateOf`). A player carrying
  fish wakes at their tank (`toDock`, `onCharacter`). With no tank it is as before.
- **`Config`:** `Config.Aquarium`, `Config.incomeOf`, `Config.shortNumber`. **`Net`:** Ride "Deposited"; the
  player's `Coins`, `Income`, `TankFish`, `Plot`.
- **Measured:** a dive ended by running out of Oxygen: home at the tank, three fish in at once, 5.6 to 7.75
  coins a second, the HUD's coin row counting up.
- **Not built:** saving; anything to buy; a dive summary with values; earning while away. See the note's "What it
  is not yet".
- **For the user:** the earning numbers; the walk from tank to gate (5 to 12 seconds after every dive).

## 2026-11-16 · Obsidian chat integration (the user's PC): the hop with more air and push; the loop reviewed
**State:** on the user's word of 2026-11-16. The hop is in the user's Studio place (synced, 133 scripts) and played
there by script; **not looked at by eye**. StyLua passes; selene shows only Hugo's two shadowing warnings in
`PropController`. The review is notes only: nothing in it is built. Not committed by hand.
- **Pulled first:** the user's place was fast-forwarded to Hugo's `38deb67` (tags, the Oxygen box, icons, the hop in
  slow-mo) with nothing to merge.
- **The hop** (`Config.Jump`, six numbers; nothing else): `FloatTime` 1.8 (1.5), `Window` 3.5 (3.2), `StopTime` 3.5
  (3.2), `SpeedHalf` 2.3 (2.1), `Launch` 1.25 (1.15), `HopBoost` 30 (24). Hugo's one curve keeps its shape. Played:
  2.74 to 2.86 seconds in the air and 241 to 266 studs (2.46 to 2.55 and 235 to 239). Table and the user's words:
  [riding feel](design/riding-feel.md), "More air, more push". `tools/movement/hop_curves.py` was not touched.
- **[The loop review](design/loop-review.md)** (new): the game as a whole, where its mechanics don't connect, and
  the changes in order. Its finding: the dive is built and the rest of the loop is not, and progress comes from
  standing on a pad. Proposals only.
- **[Roblox repos](reference/roblox-repos.md)** (new): a survey of about 20. Take ProfileStore for saving; almost
  nothing else yet. **[Roblox videos](reference/roblox-videos.md)** (new): what ten development videos say about
  first sessions, retention, feel and phones.
- **For the user:** the four questions at the end of the review.

## 2026-11-15 · a NULLROOM worker (Hugo's PC, task s1): the floor seamless on the steep slopes
**State:** in the generator and the loader (`tools/map/greybox.py`, `art/map/greybox/parts.json`,
`tools/studio/greybox/01` to `27_parts.luau`), and patched into Hugo's open Studio (only the 16,137 `Seabed` tiles'
sizes and their pictures' tiling; nothing moved, nothing else touched). **The place is not saved:** Hugo saves it
(Ctrl+S) to keep the fix, or reloads the map from the loader later. Checked by rays down the whole lane and pictures
in two lights; **not played by hand**. Nothing uploaded.
- Hugo: "work on the tiling for the slope towards the end (area 8 i think?) the slop starts showing edges when at a
  steeper angle, make this seemless." It is land 8, Vents (14 degrees at its start), and land 5, Open Blue (12),
  milder everywhere else. Pictures: `attachments/slope-tiling-seam.png`, `attachments/slope-tiling-seam-zoom.png`.
- **The cause:** the floor's tilted tiles were sized as if flat, so on a slope they fell short of their square of
  ground (up to 1.3 studs) and the next tile's plain side showed as a line; and the picture restarted at each tile's
  edge, so the squares jumped at joints. **The fix** (`cover` in greybox.py): each tile is as long as the slope over
  its square, and its picture is stretched and slid onto the world grid. Detail: [map state](map-state.md), "The
  floor on slopes".
- **For Libby (the map is partly your lane):** only the floor tiles' sizes and their `tex` rows changed; positions,
  angles, heights and every other part are byte-for-byte what grey-box 15 made. `greybox.py` now also falls back to
  DejaVu Sans for its plan picture off Windows. New: `tools/studio/slope_seam_probe.luau` (read-only seam check:
  `S0=`, `S1=`, `ACROSS=`, `STEP=`).

## 2026-11-15 · a NULLROOM worker (Hugo's PC, task r4): size and icons on a row under the rarity word, cooler size chips
**State:** in the game code and live, run in Hugo's Studio by script (one fish of each rarity with no icon, one icon
and two, sizes Tiny to Colossal, a Normal fish with no icons, the three chip styles, a crowd, far fish, deeper water,
and the animated words frame by frame; pictures judged, **not played by hand**). StyLua and selene pass; luau-lsp
finds nothing new in the two files. Nothing uploaded; the test script is out of the place; the place was not saved
(only code changed, which Rojo brought in).
- Hugo: "put size and icons below rarity, make the sizes cooler too". Sheet: `attachments/fish-tags-size-row-1.png`;
  chip styles: `attachments/fish-tags-size-row-1-options.png`; animation: `attachments/fish-tags-size-row-1.gif`.
- **The stack (look 7):** RARITY / the size chip and every archetype icon on one row, centred, 6 px apart / the name /
  Required. The name stayed where it was, under the rarity, so the row sits between the word and the name. A Normal
  fish with no icons has no row; far or crowded tags drop the row (the word over the number, as before). Nothing on
  the row moves, so it doesn't shift while Legendary, Mythic and Secret animate.
- **The size chip:** Gotham Black like the word, but smaller and on a pill, coloured cool to hot as the size grows
  (Tiny steel, Big mint, Giant sky, Huge amber, Colossal red). **`Kit.SizeChip`** (Studio: the workspace's `SizeChip`
  attribute): **1 Glass, live** (a dark pill edged and lettered in the size's colour; a gloss from Giant, a glow from
  Huge, two gems on Colossal), 2 Meter (a dark pill, white letters, five bars filled to the size), 3 Solid (a pill
  filled with the size's colour, white letters, glossy; a glow and gems at the top).
- **`Kit.luau`:** `Kit.FishTagSize` (r2's placement string) is gone, replaced by `Kit.SizeChip`. **`Tags.luau`:**
  `Tags.chipLook`, the row in `makeStack`, the chip in `putStack`, `roomAlt` and `shapeAlt` count the row.
- Seen in the pictures, not changed: with a tall fish close by (The Devourer, the Kraken), the tag, now a row taller,
  can reach up under the land bar at the top of the screen.

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task h2): the hop faster, in slow-mo, the fall-off later, no balls
**State:** in the game code, run in Hugo's Studio by script (hops off a slow, a normal and a fast fish before and
after, the server's reach check, hands-off and mashed landings, glide pictures), **not played by hand**. StyLua and
selene pass; luau-lsp finds the same 5 old errors as before the change, none new. Nothing uploaded; the test scripts
are out of the place; the place was not saved. Rojo was not syncing: the three scripts were pushed into the place by
`push_scripts.py`, so the place has them unsaved.
- Hugo: "The Player gets way too little speed when jumping off a fish, it should feel like youre moving fast but in
  like a slowmo mode, still faster than right now, also remove the trail of balls when gliding and make the falloff
  impact speed with a later delay". Note: [riding feel](design/riding-feel.md), "Faster, in slow-mo"; numbers:
  [the playtest](playtests/2026-11-14-hop-fast-slowmo.md); chart and pictures:
  `attachments/hop-fast-slowmo-before-after.png` (`tools/movement/hop_slowmo_chart.py`).
- **`Config.luau`:** `Jump.Launch` 0.85 to 1.15, `HopBoost` 15 to 24 (leaves about 40% faster, goes about twice as
  far), `SpeedHalf` 1.5 to 2.1 (the fall-off, and the fall with it, later), `CameraZoom` 1.2 to 1.35, and new
  `Jump.SlowFull`, `SlowUntil`, `SlowIn`, `SlowOut`, `SlowFov`, `SlowSaturation`, `SlowContrast`, `SlowTint`,
  `SlowWhoosh`, `SlowWhooshPitch`, `SlowWhooshTime`.
- **`JumpController.luau`:** the slow-mo look (`slowMo`: the view held wider, a ColorCorrection under the camera, the
  stretched whoosh at the pop), on the hopping player's screen only; no bubble trail in the glide.
- **`SandboxController.luau`** (one line, outside the task's files, told to the Boss): the arc trace's white balls off
  by default (`traceOn = false`); the N panel's "Arc trace" switch is kept.
- Read differently from the brief: the "trail of balls" is mostly the sandbox's arc trace, not the hop's bubbles
  (both gone from the glide). Slow-mo was done as a look (view, colour, sound), with the real speed faster, as asked.
- Not done: the `Slow*` numbers aren't on the N panel; the rider's animation isn't slowed (AnimController); Leaper,
  wall glide and chain pace not run again.

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task r2): the size beside the rarity, rarity word options
**State:** in the game code, run in Hugo's Studio by script (two rides: each rarity's fish close up in r1's word and
the four options, the size in four places, a crowd and far fish with my picks; pictures judged, **not played by
hand**). StyLua, selene and luau-lsp pass on the two files. Nothing uploaded; the test script is out of the place; the
place was not saved (only code changed, which Rojo brought in).
- Hugo: "move size next to/behind rarity instead of title, improve upon the rarity text, needs different font and they
  all need a look with highlights shading and gradients, send me a spreadsheet with options for each one". Sheet:
  `attachments/fish-tags-rarity-text-options-1.png`; note: [ui.md](design/ui.md), "Rarity word options".
- **Live:** the size word is on line 1 after the rarity's word, on a small dark pill (`Kit.FishTagSize =
  "chip-after"`); the name's line is the name and variant only.
- **Behind a switch (left on r1's word):** four designed styles per rarity, `Kit.RarityWords` (empty = r1's);
  in Studio the workspace's `RarityWord` ("3", or "C3 U3 R1 ...") and `FishTagSize` override. My pick: C3 U3 R3 E3 L3
  M3 S3 (Comic, Bangers).
- **`Tags.luau`:** `WordStyle`, `FAMILIES`, `putArt`, the size's `SizeBox`, the new animation in `shimmer`; looks 0 to
  6 unchanged. **`Kit.luau`:** `Kit.FishTagSize`, `Kit.RarityWords`.
- Read differently from the brief: none. The Boss's codes are used as given (C1 to C4 and so on); one column is one
  family, so Hugo can also answer "3 for all".

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task r1): fish tags in Hugo's three lines, every rarity
**State:** in the game code and switched on (`Kit.FishTags = 7`; looks 0 to 6 kept), run in Hugo's Studio by script
(one ride: one fish of each of the seven rarities, a long name, a crowd, far fish, the old tag; pictures judged,
**not played by hand**). StyLua, selene and luau-lsp pass on the two files. Nothing uploaded; the test script is out
of the place; the place was not saved (only code changed, which Rojo brings).
- Hugo: "Make the names white, give me a spreadsheet of all rarities with a cool design like in ride a dino, it should
  be -> RARITY (class icons) / NAME / Required: n Oxygen icon". Read as: a picture sheet (not a spreadsheet file),
  and his layout replacing sheet 1's options. Sheet: `attachments/fish-tags-rarities-1.png`; note:
  [ui.md](design/ui.md), "Every rarity's tag".
- **`Tags.luau`:** look 7 (`makeStack`, `putStack`, `shimmer`): line 1 the rarity's word, its treatment growing with
  the rarity (colour, glow from Rare, stars and a shimmer from Legendary, the Secret's rainbow turning), and the class
  icons; line 2 the name in white; line 3 "Required: n" and the bubble, on a red plate when too strong. Far or
  crowded: the word over the number. The options' pieces moved into a tag's `Opt` (1 to 6 look the same).
  **`Kit.luau`:** `Kit.FishTags = 7`.
- Read differently from the brief: none. One choice of mine: the far/crowded form keeps the rarity's word (not a gem),
  so a rare fish shows off from far.

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task g1): fish tag options, sheet 1
**State:** in the game code behind a switch left on today's look (`Kit.FishTags = 0`), run in Hugo's Studio by script
(one ride; every option in the same four scenes: a rare fish alone, a crowd, a far view, a long name with a two-icon
fish; pictures judged, **not played by hand**). StyLua, selene and luau-lsp pass on the two files. Nothing uploaded;
the test script is out of the place. Rojo wasn't live-syncing, so `Tags.luau` and `Kit.luau` were pushed into the open
place by script; the place was not saved.
- Hugo: "a sheet of possible changes to the whole ui/text above fishes. It should attract the player more and feel
  less clumped". Sheet: `attachments/fish-tags-options-1.png`; note: [ui.md](design/ui.md), "Fish tag options".
  My pick is 3 (only the fish in focus is whole, the rest are gems with their price).
- **`Kit.luau`:** `Kit.FishTags` (0 today's, 1 to 6 the options); in Studio the workspace's `FishTags` attribute
  overrides it. **`Tags.luau`:** `Tags.Looks` and the options' own tag (`makeAlt`, `putAlt`, `updateAlt`); the pool is
  rebuilt when the number changes; `pin` takes the tag's room, `look` can reach further for Epic and up. Option 0's
  code path is as before.

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task o3): the corner Oxygen box, bigger number that fills it
**State:** in the game code, run in Hugo's Studio by script (before and after; full and the warning forced on; sand and
pink reef; 100, 45, 7 and 1.2K; pictures judged, **not played by hand**). StyLua and selene pass. Nothing uploaded; the
test scripts are out of the place. Rojo wasn't live-syncing, so `StatRows.luau` was pushed into the open place by script;
the place was not saved.
- Hugo: "make the text a bit bigger and make sure it fills out the box better". Sheet:
  `attachments/ui6-oxygen-box-bigger-text.png`; note: [ui.md](design/ui.md), "Bigger number, filling the box".
- **`StatRows.luau` only:** in the corner (keyboard) the number is 21 (was 17), the bubble 22 (was 19), the same 8-point
  gap on all four sides and between them (`CORNER`), the box cut to fit "100" (86 wide, was 116; still 43 tall and flush
  with the left and bottom edges); shorter numbers sit in the middle of that room, longer ones (1.2K) widen the box; the
  three small rings are left out there. `build` now forgets what it last showed (a rebuilt row showed no number).
  Phone layout unchanged. `Kit.luau` unchanged (option 5, fade A).

## 2026-11-14 · a NULLROOM worker (Hugo's PC, task o2): the Oxygen box in the corner, with a fade
**State:** in the game code, run in Hugo's Studio by script (before, fade A, fade B; full and the warning forced on;
sand and pink reef; pictures judged, **not played by hand**). StyLua and selene pass. Nothing uploaded; the test
scripts are out of the place. Rojo wasn't connected, so the repo's scripts were pushed into the open place by script
(it held nine older ones); the place was not saved.
- Hugo picked option 5 and drew it grown into the screen's bottom left corner, with a top-to-bottom fade. Sheet:
  `attachments/ui6-oxygen-box-corner-fade.png`; note: [ui.md](design/ui.md), "The Oxygen box in the corner".
- **`Kit.luau`:** `Box.Corner` (on for 5), `Kit.OxygenBoxFade` ("A" in the game, "B", or "" none), `Kit.FadeEnds`,
  `Kit.oxygenCorner`. **`StatRows.luau`:** a row's contents sit in an `Inner` frame; on a keyboard the Oxygen row's
  face grows into the corner and the row goes to the bottom. Phone layout as before (top left, floating).

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task t1): one archetype's icon left of the fish name
**State:** in the game code, run in Hugo's Studio by script (pictures judged, **not played by hand**). StyLua and
selene pass. Nothing uploaded (the icons still show on Hugo's PC only, see a1 below); the place was not saved (only
code changed, which Rojo brings).
- Hugo, on a1's sheet: icons "next to the fish name on the left, unless its 2+". Built as read: **on a fish's tag**,
  one archetype puts its icon (18 px, badge kept) on the name's line, left of the name, the two centred as one; two
  or more keep the row under the name (22 px); none, the name alone, centred. **Under the ring nothing changed.**
- `UI/Tags`: the name sits in a `Head` row with the icon slot before it (`Archetypes.icons` fills it), the name
  sized to its words; that row grows 3 px when it holds an icon. `Shared/Archetypes`: a comment only.
- Before/after: `attachments/archetype-icons-tag-left-before-after.png` (Reef Shark, Clownfish, Blue Whale, and
  "COLOSSAL Rainbow Great White" for the longest name: the icon stays on the tag).

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task o1): the Oxygen row as a see-through box, five options
**State:** in the game code, run in Hugo's Studio by script (each option built in turn on one ride, full and in the
red; pictures judged, **not played by hand**). StyLua passes; selene's two warnings are in `PropController`, not here.
Nothing uploaded; the test scripts are out of the place.
- Hugo: the Oxygen row at the bottom left "a see through box with highlights, not a custom rounded thing", with a
  sheet of options. The sheet: `attachments/ui6-oxygen-box-options.png`; the note: [ui.md](design/ui.md), "The
  Oxygen row as a glass box".
- **`Kit.luau`:** `Kit.OxygenBox` (0 = u1's flat plate, 1 to 5 the boxes in `Kit.Boxes`), `Style.Box` (on in the
  Oxygen theme), `dressBox`; a box gets no shadow. **Left on 5** (smoked dark glass, aqua top line) until Hugo picks:
  his choice is that one number. No other file changed.
- **To know:** the clear options take the floor's colour (green over sand, red lost on the pink reef); option 4's
  warning beat is the faintest.

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task a1): archetype icons replace the archetype words
**State:** in the game code, run in Hugo's Studio by script (screens judged from pictures, **not played by hand**).
StyLua and selene pass. **The icons are not uploaded** (no upload route on this PC, see 2026-11-12 below): they show
in Studio on Hugo's PC only, from Studio's content folder; on the other PC a tag's icon line is empty until uploaded.
- Hugo's picks from `attachments/archetype-icons-draft-1.png`: Fast A, Predator B, Frenzy C, Breaker B, Tank A,
  Leaper B. `art/ui/archetypes/cut_icons.py` cuts them to 256 px PNGs (`art/ui/archetypes/<id>.png`, the round dark
  badge kept: without it the cyan Fast fish vanishes on the water; `plain/` has the badge-less cut for comparison);
  `--install` copies them to `<Studio content>/ridefish/ui/archetypes/` (again after Studio updates itself).
- `Shared/Archetypes`: each `Info` has an `Icon`; `UPLOADED` is where the `rbxassetid://` ids go once uploaded.
  `Archetypes.line` (old name `rich` kept for HudController) gives the ids, `Archetypes.icons` fills a row with them.
  The tag's line under the name (22 px icons) and the line under the ring (24 px) are icons now; two archetypes, two
  icons side by side; none, nothing. The pop-up words are unchanged.
- Before/after: `attachments/archetype-icons-ingame-before-after.png`.

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task c2): chomp and smash pop-ups, options sheet 2
Proposal only, no game change: after sheet 1 (`attachments/chomp-smash-options-1.png`, Hugo: the icons under the bars
yes, show more text and text + icon), sheet 2 is `attachments/chomp-smash-options-2-text.png` (T1-T4) and
`attachments/chomp-smash-options-2-icon.png` (I1-I4), built by `tools/art/chomp_smash_options2.py`; Hugo answers with one code per row.

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task p3): seeing through props, measured
**State:** the rework's game code (`Config.Props`, `PropService`, `PropController`) was already on main; this
adds its check. **No game file and no number changed:** the run showed no bug. Changed: the test
(`tools/studio/props_b1`: the driver, a new `server_watch.luau`, the README) and the notes. StyLua and selene pass
on the test. Committed on Hugo's PC, not pushed by hand (main was 4 commits behind origin: the partner's paces
and visit; Obsidian's sync does the pull). Measured by script in Hugo's Studio on grey-box 15, on the code as it
was on this PC before that pull; **not played by hand**. Nothing uploaded.
- **Measured, the last of four runs, 20 passes, no failed check, no script error** (only the old asset type
  warning on `203785492`); all of it in [the playtest](playtests/2026-11-13-props-see-through.md):
  1. In the way: 0.00 see-through until the body is inside the prop, then 0.65, one fade and back, one shake
     (0.38 at 43 studs a second, 0.45 to 0.52 on a Reef Shark), the fish not slowed (43 and 43, 70 and 70).
  2. Beside: 0.65 at 4, 8 and 12 studs, 0.00 at 17, 25 and 42 (`SideNear` 12); a box kept between the camera and
     the fish 0.65, off that line 0.00, back on it 0.65.
  3. The loose boxes: 0.65 inside 12 studs of the player, 0.55 at 12 to 18, 0.3 at 18 to 24, 0 from 30.
  4. A Breaker, a Tank and a giant broke 12, 12 and 14 boxes of the prop; a Clownfish, a Reef Shark and the rider
     in the hop (off a Clownfish, off the Sea Cow) broke none and flew at the same share of the hop's own curve
     inside the prop as before it (1.03, 1.03).
  5. Own screen only: in 643 looks at all 14,111 prop boxes the server never held a changed `Transparency`, a
     `LocalTransparencyModifier` or a flying copy. **Two players in one server were not run** (memory).
- **To know (Hugo):** a touch gives no shake if another prop shook under `Props.ShakeGap` (0.7 s) before. On the
  Reef Shark's line to the test's coral that happened in six of eight passes (a big prop 0.5 to 0.6 s earlier):
  the coral turned see-through at the touch with no shake of its own. `ShakeGap` is the number if every big prop
  should shake.
- **The test's own faults, put right** (they were the "miscounts" of the run before): shakes at other props on the
  way counted for this one; the hop's speed read with the jump's rise in it; a speed read from the fish's tail,
  which swings when it turns; a Predator's burst running out read as a slow-down; a prop the megalodon could not
  be steered to. `suite3`, `view` and the server watch are in the test's README.
- **The Studio place:** the test scripts are out (checked by script). **On disk:** Studio's auto-recovery file of
  17:01, written in Edit after the scripts were removed, copied to `~/Documents/RideAFish/ride-a-fish-map.rbxl`
  and `~/Projects/sharedDH-local/ride-a-fish-map.2026-11-13-1701-after-props-p3.rbxl`; the file before is in
  `sharedDH-local/backups/` (`...1446-before-p3-save.rbxl`). A plugin still can't save: **Hugo presses Ctrl+S**.
  The run's logs are in `~/Projects/sharedDH-local/playtest-logs/` (not in the repo).
- **Not mine, left as found:** `src/client/UI/Kit.luau` and `Rings.luau` were changed and not committed on this PC
  during the afternoon (the playtests ran with them).

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task u1): the Oxygen and tame pieces, flat with a thin outline
**State:** built; StyLua passes, selene has no warning in these files. Run by script in Hugo's Studio through the
studio runner (before and after, the same slowed ride: air draining, a tame filling, the red part, drowning); **not
played by hand**. Nothing uploaded; the test script is out of the place.
- **Hugo:** "edit the capturing and oxygen ui to have a little less detail -> no gradient thin outline". Read as:
  the two rings beside the rider and the Oxygen row, nothing else (the Boss's reading, for Hugo to correct).
- **`Kit.luau`:** `Kit.Style.Flat` (one colour, a 1.2-point outline, no bevel, no shine), on in `Kit.Themes.Oxygen`;
  `Kit.Outline.Hair` = 1.2; `Kit.ring` has a sixth argument `plain` (the dark line without the pale one).
  **`Rings.luau`:** both rings are built `plain` with the hairline. No other file changed: `StatRows.luau` gets the
  flat row through the theme, `Aim.luau`'s ring is as it was.
- **Seen:** [the sheet](attachments/ui5-flat-before-after.jpg); the design note is
  [ui.md](design/ui.md), "The Oxygen and tame pieces with a little less detail".
- **To know:** the row's warning beat is its outline's colour, so on a 1.2-point outline it is much quieter than
  before. The row's bubbles, the water's picture and the bubble sign are kept.

## 2026-11-13 · a NULLROOM worker (Hugo's PC, task h1): the hop as one curve
**State:** the code went out with Obsidian's own sync (`2a83610`, "vault sync from void", before it was measured:
the plugin is running on Hugo's PC again); the notes, the picture and the tools follow in this push. StyLua passes,
selene has no warning in these files, `rojo build` passes. Measured by script in Hugo's Studio through the studio
runner on grey-box 15 and the partner's new herd; **not played by hand**. Nothing uploaded; test scripts out.
- **Hugo, after playing the three-part air:** less of the fish's speed carried over, a slightly smaller boost, a
  bit slower overall, and a falloff that ramps off slowly and comes to a slow stop.
- **`Config.hopFrom`** now returns three things (speed leaving, extra seconds, apex): `Launch` 0.85 x the fish's
  speed + `HopBoost` 15, never under `AirShare` 0.6 x its ridden speed + `BoostFloor` 8. There is no glide's pace
  any more. **`Config.hopKept`** (new) is the curve, **`Config.hopSpeed(t, launch, extra)`** and
  **`Config.hopSink(t, extra)`** have new arguments. Anything else that calls them must follow
  (`JumpController` and `RideService` do).
- **`Config.Jump`:** new `SpeedHalf`, `SpeedTail`, `StopTime`, `StopShare`, `SinkCurve`; changed `Launch`,
  `HopBoost`, `AirShare` (new meaning: the least), `BoostFloor`, `FallSpeed` 80, `FreeLaunch` 60, `GrabFullSpeed`
  120; gone `FastKeep`, `FastCurve`, `StallTime`, `StallShare`, `FallGravity`, `AirSpeed`, `FreeAirSpeed`. The N
  panel's rows follow. A Leaper's `Air` now multiplies the speed it leaves at.
- **Measured:** flown hops match the formula (67, 117, 225 studs off a 40, 74 and 138 fish; they were 136, 268,
  557); no change of speed over 2 studs a second between frames; 38 landings with no second hook; 6 of 6 hands-off
  slow hops landed; the server's reach check right 7 of 7; the new herd's spacing is as the old one's. All in
  [the playtest](playtests/2026-11-13-hop-air-reach.md), "The one curve"; the design in
  [riding feel](design/riding-feel.md), "The one curve".
- **To know:** a hop is about half as long as before, and you fall behind the herd in it.
  `tools/balance/model.py` and `tools/playtest/archetypes/client.luau` still model the old hop (other chats' files).
- **Not touched:** the partner's animations, the wall glide, the camera, the props, the wait between fish.
- **Checked after (task h2, the same day):** the code against Hugo's list, the server in step with the client
  (`RideService` counts `Config.hopSpeed` and `reachOf` from its own clock), the logs against the note. The
  picture's caption sat on the column titles: redrawn (`hop_curves.py`, plots moved down). On "not the full
  speed, a slightly smaller boost": the hop left at 1.6 x the fish's speed + 18 (82, 136, 239 off a 40, 74, 138
  fish) and leaves at 0.85 x + 15 (49, 78, 132): 85% carried, the kick 3 less, the hop a little faster than the
  ride off slow fish and a little slower off the fastest. Left there: lower and a normal fish's hop is slower
  than the ride, which is no boost. `Jump.Launch` is the one number if Hugo wants less carried still.

## 2026-11-13 · a NULLROOM worker (Hugo's PC): Hugo's Studio place rebuilt after a crash, and now on disk
**State:** Hugo's Studio is open again on the Ride a Fish place, in Edit, and **the place is on disk**. No game
file changed; nothing uploaded. Only this note is in the commit.
- **What was lost:** the PC ran out of memory at about 14:27 and took Studio with it. The place had never been
  saved: the file on disk was from 2026-11-11 03:10 (before grey-box 9). Nothing in the repo was lost.
- **How it was rebuilt:** from Studio's own auto-recovery file of 14:27 (it held grey-box 15, the code and the 82
  creatures with their Gold and Rainbow templates). Then, in the open place: Rojo on 34873 synced `src/` (every
  script the same size as its file); `python tools/studio/load_greybox.py runner` loaded grey-box 15 again from
  the files on main (103 files, 0 problems, 59,002 parts, the water's script newer than the recovered one). The
  creatures were not installed again: no mesh changed since `install.py runner --local` of 2026-11-12, Studio is
  the same version, and all 3 x 1,365 MeshParts point at mesh files that are there.
- **Checked:** the herd's stream on this map (`herd_stream_test.py`'s code through the runner; the script itself
  calls the partner's Windows client and does not run here): 3 to 7 degrees per 100 studs, worst 31, 0 places
  over the edge or under the floor. One playtest by script: no errors (the old asset type warning on `203785492`
  only), 56 fish, a mount on a Clownfish, a hop onto a Sergeant Major in 1.2 s, 1,915 props. **Not played by
  hand.** The test scripts are out of the place.
- **Saved, and where:** a plugin can't save a place opened from a file, so the save is Studio's next
  auto-recovery file (14:46, after the rebuild, in Edit), copied to `~/Documents/RideAFish/ride-a-fish-map.rbxl`
  and to `~/Projects/sharedDH-local/ride-a-fish-map.2026-11-13-1446-rebuilt-greybox15.rbxl`. The old disk file is
  in `sharedDH-local/backups/` (`...2026-11-13-1437-old-disk-file-from-1111.rbxl`). **Hugo: press Ctrl+S in
  Studio once**, and after any session whose place state matters.
- **To know:** a playtest of this place left about 600 MB of the PC's 15 GB free with the swap full. One Studio,
  and no other heavy job (a compile, a second game) while it plays. After a crash: copy
  `~/.var/app/org.vinegarhq.Vinegar/data/vinegar/appdata/Roblox/RobloxStudio/AutoSaves/ride-a-fish-map_AutoRecovery_0.rbxl`
  over the place file and move it out of that folder before starting Studio.

## 2026-11-13 · a NULLROOM worker (Hugo's PC): the merge of the partner's herd, sizes and water with Hugo's props and hop
**State:** merged by hand and **pushed to `origin/main`** (Obsidian is not running on Hugo's PC, so nothing syncs
there by itself). Both sides are whole: the partner's four vault syncs up to `85b5be8` (the herd's stream, the six sizes and Silver,
the bigger kinds and the grand fish, the water's fog; the fourth came in while the first three were being tested
and was merged the same way) and Hugo's commit `0ca31d4` (props, the hop). StyLua and selene pass, `rojo build` passes. Run in
Hugo's Studio through the studio runner on grey-box 15, by script; **not played by hand**. Nothing uploaded; the test
scripts are out of the place.
- **`FishService`: the partner's file, whole,** with one condition changed. A wild fish inside a prop breaks it when
  **both** sides' rules say so: its kind breaks props (Hugo: `Config.breaks`, a Tank, a Breaker or a giant;
  `Props.WildBreaks` 0 turns it off) **and** the fish itself is at least `Herd.BreakLength` (40) long (the partner).
  `Config.smashes`, which the partner's code still called, went with Hugo's commit. Hugo's old place for this
  (`mindObstacles`, `mindOne`) is gone with the partner's rewrite.
- **What that changes for each side, to judge:** for the partner, a long wild fish that is no Tank, Breaker or giant
  (a Basilosaurus, a Bone Leviathan) now swims through a prop and leaves it whole. For Hugo, all 16 kinds that
  break are 40 or longer at Normal size, so they break; only a Tiny one of five kinds is under it and leaves the
  prop whole (Archelon, Humphead Wrasse, Sawfish, Aurora Jelly, Grave Turtle). Ridden, every one of the 16 breaks
  as before, whatever its size. `Herd.BreakLength` 0 gives Hugo's rule alone.
- **`Config.volumeOf`: the giants stay Hugo's 16.** A fish's `Size` is now its export times the partner's
  `Config.BaseScale` (1.2 to 2.6), and a volume grows with the cube of that: left alone, 44 of the 82 kinds would
  have been giants and broken props, where Hugo chose 9 giants (16 kinds that break, with the Tanks and Breakers). `volumeOf` takes the
  scale out again, so `Props.GiantVolume` is still measured on the exported box. A fish's rolled size (Tiny to
  Colossal) does not change who breaks either. Open, for Hugo and the partner: whether size should count.
- **Not changed, to know about:** `Config.Angry.GiantLength` is the partner's 68 (Hugo's 40, raised with the
  kinds' sizes; their entry below says which kinds). `Config.Variant` is the partner's (Silver 1/12, Gold 1/50, Rainbow 1/250), as their entry below says.
- **The panel:** no row twice, every row has its number; `Props` and the `Herd` and `Spawn` rows are both sides'.
- **Measured (the final merged code, and the same before the fourth sync):** the game starts with no errors (the
  old asset type warning on `203785492` only); the herd near the dock turns 3 degrees in 4 seconds on average
  (worst fish 6 to 10), sizes Tiny to Huge and a Silver and a Gold seen; the props suite as in
  [the props playtest](playtests/2026-11-13-props.md): a Clownfish and a Reef Shark through a whole prop at 0.65
  see-through, the Wrasse, the Sea Cow and the Molten Megalodon break all of it, props back 4.5 s after leaving;
  wild fish held 3 s inside a prop: Humphead Wrasse 14 of 16 boxes out, Steller's Sea Cow 13, Molten Megalodon 2
  to 5, Bone Leviathan (long, no breaker) 0, Clownfish 0; a hop from a Megalodon onto a wild Seahorse and from the
  Wrasse onto a Butterflyfish; the Wrasse's `Archetype` is "Breaker", its Smash boost and the Reef Shark's Eat
  fired; with the air draining a Clownfish got `Angry` and `AngryStyle` "Zigzag".
- **As before the merge, to know:** a wild fish looks for props only inside one of the map's 243 big things'
  circles (`BigAssets`, `Stream.inside`). The other props in `Lane.Props` (1,915 models in all) a wild breaker
  swims through whole; a ridden one breaks any of them.
- **Not checked:** by eye, anything. The lands past the second. `tools/studio/herd_stream_test.py` (it goes through
  `run_luau.js`, the partner's PC).
- **The partner:** pull, then sync your Studio as usual. Nothing of yours was replaced.

## 2026-11-13 · a NULLROOM worker (Hugo's PC): props, only Tanks, Breakers and giants break them; the rest go through
**State:** on Hugo's word of 2026-11-13. Run in Studio by script through the studio runner on grey-box 15
([the playtest](playtests/2026-11-13-props.md)); **not played by hand, and no one has seen the fade or the break
yet**. StyLua and selene pass. Nothing uploaded; the test scripts are out of the place. Not committed or pushed by
hand (the vault's own sync carries it). The rules: [riding feel](design/riding-feel.md), "Props: who breaks, who
goes through"; who qualifies: [archetypes](design/archetypes.md), "Who breaks props". One row in
[Decisions](Decisions.md).
- **Who breaks** (`Config.breaks`, shared by server and clients): a Tank, a Breaker, or a giant (model box of
  `Props.GiantVolume` = 12,000 cubic studs or more, from the creature's `mesh.json` size); a row of
  `Config.FishStats` may carry `Breaks = true/false` to override. 16 of 82. `python tools/creatures/check_breaks.py`
  prints the list. `Config.smashes` and `Props.MinLength` are gone.
- **Everyone else goes through:** `Lib/Course`'s rays leave `Lane/Props` out for every fish and for the hop
  (`Course.begin` takes no argument now), and so does the server's crash ray (`RideService.checkCrash`). No stop,
  no slow-down, no Oxygen. The wall glide never sees a prop.
- **The approach fade** (new `client/Controllers/PropController`): by the player's own distance, on their own
  screen, to `Props.FadeTo` (0.65, Hugo's pick from the sheet). One spatial query ten times a second; it writes
  `LocalTransparencyModifier` on a box and its Textures, never `Transparency`. Not on a fish that breaks props
  unless `Props.FadeForBreakers` is 1.
- **Breaking** (`PropService` rewritten): the server no longer moves any box. A box that is out carries the tag
  `PropOut` and isn't solid; its prop's Model carries `BreakAt`, `BreakVel`, `BreakT`, and `RebuildT` when it is
  back. Each machine hides the tagged boxes and throws its own copies of them (under the camera, not solid, not
  seen by rays), which fade and are removed. A Breaker is paid as before; a Tank or a giant pays the small crash
  (`Props.Slow`, `Props.Cost`).
- **Regenerate:** when no player has been within `Props.RegenRadius` (300) of the prop for `Props.RegenDelay`
  (3 s), the tags come off and the boxes fade in. `Props.Rebuild` (the fixed 8 s) is gone.
- **Numbers:** all in `Config.Props`, all on the N panel. The sandbox's F list now has Steller's Sea Cow (Tank),
  the Molten Megalodon (a giant with no archetype) and the Blue Whale.
- **For the partner (the map):** nothing of the generator or the loader changed, and the props need no new tag
  or attribute from it. The game finds them as before, by name: `ClaudeBlockout.Lane.Props`, one Model a prop,
  its boxes anchored parts inside. A reload of the map while the game runs is fine (the broken list drops props
  that are gone). If a prop ever gets parts that are not solid on purpose, they will never break (only
  `CanCollide` boxes do).
- **For the animations:** nothing of the partner's was touched. The fish's `Smash` attribute still counts up only
  for a Breaker's paid smash; a Tank's or a giant's break is a "Crashed" to its rider, as a prop was before.
- **For the UI chat:** a fish's tag does not say that a Tank or a giant breaks props (`Shared/Archetypes`'s
  `Does` lines are as they were). `Config.breaks(fish)` is there to ask.
- **Open:** small props (sea grass, floor tiles) also cost a Tank or a giant the small crash, see the playtest
  note; two players at one prop were not run; the rebuild fades in only (no scale-in).

## 2026-11-13 · a NULLROOM worker (Hugo's PC): a short wait between fish, the hop flies fast then stalls and falls, the hook's reach by speed
**State:** on Hugo's hand-play of 2026-11-13. Run in Studio by script through the studio runner on grey-box 15;
**not played by hand**. StyLua and selene pass. Nothing uploaded; the test scripts are out of the place. Not
committed or pushed by hand (the vault's own sync carries it). The numbers and the old and new curves:
[the playtest](playtests/2026-11-13-hop-air-reach.md). The rules: [riding feel](design/riding-feel.md), "The wait
between fish, the air's shape, the hook's reach". One row in [Decisions](Decisions.md).
- **The wait between fish** (`JumpController`, `RideService`, `InputController`): `Jump.Cooldown` is 0.08 s counted
  from the touch (the pull-in's end), not 0.3 s from the mount: the lock is only the gap until the landing
  animation starts. The server asks half of it after its own mount. A fish too strong for you keeps 0.3 s
  (`Jump.StrainLock`, both sides): `Oxygen.StrainTime` must stay shorter than the lock, or such a fish is a
  stepping stone. The second hook is still shut by `HopGuard`; and a held Space or gamepad A is now one press
  whatever the frame rate (`InputController` reads the key going down; the mobile button still uses `InputGap`).
- **The air** (`Config.hopFrom`, `Config.hopSpeed`, `Config.hopSink`; `JumpController` flies them): fast for the
  whole glide (`FastKeep`, `FastCurve`), then the stall (`StallTime`, `StallShare`), then a fall (`FallGravity`,
  `FallSpeed`). `BoostHold`, `BoostTime`, `Drop`, `DropCurve` and `DropSpeed` are gone from Config and the panel.
- **The hook's reach** (`Config.reachOf`; `Lib/Lock` takes the reach as an argument): `Jump.GrabNear` 60 with no
  speed to `Jump.GrabRange` 150 at `Jump.GrabFullSpeed` 180, by the speed across the water each frame. It was 180
  always. The ring thins out near the edge of the reach (`Jump.RingEdge`); `State.Reach` holds the reach in a hop
  (the sandbox shows it; free for the HUD). After the fast part the lock takes any fish in reach, all round
  (`Lock.LastChance`), so a hop that aimed at a fish too far still finds a near one.
- **The server** (`RideService`): the grab's range is `Config.reachOf` of the hop's own curve, from the server's
  clock and the speed it saw the fish go at. New: it measures the ridden fish's speed itself, from where it sees
  the fish go (`RideSpeed`): the velocity it read at the hop's word before was the hopping rider's, not the fish's
  (that had only made its window a little long). `Net.ReachLag` (0.2 s) is the lag allowance on the shrinking reach.
- **For the UI chat:** `State.Reach` (studs, nil outside a hop) is there if the reticle should show the reach.
  `HudController` was not changed; its `Ready` still divides by `Jump.Cooldown`, now 0.08.
- **For the partner (animations): nothing of yours was changed.** A hop can now begin 0.09 s after a landing, so
  the fish's landing reaction and the rider's brace (`Animation.Brace` 0.45 s) are often cut by the next hop's
  pop. `State.JumpPhase` still says Pop, Glide, Drop; the Drop is now a stall and then a real fall (up to 90
  studs a second down), which may want its own pose.
- **The test driver** (`tools/studio/movement_w1/`) gained `spacing`, `air`, `relock`, `rate`, `serverreach`, and
  a cadence on `mounts`. `tools/movement/hop_curves.py` draws the old and new curves from the formulas.
- **Left:** the fall ends on the sea floor with a stop in one frame (the camera barely shows it), and you lie
  there until the window ends; the window itself is as long as it was.

## 2026-11-13 · Obsidian chat integration (the user's PC): wild fish swim in character: plod, cruise, zoom, dart, hunt
**State:** on the user's word of 2026-11-13. In the user's Studio place (synced, 133 scripts, with Hugo's props and
hop of the same day, which the vault's sync had merged in) and run there on grey-box 15 by script; **not looked at
by eye**. StyLua and selene pass, `rojo build` passes. Nothing uploaded. Not committed by hand. All of it:
[pace](design/pace.md). One row in [Decisions](Decisions.md).
- **The merge:** the vault's sync had stopped half way through merging `origin/main` (Hugo's props and hop), on
  `docs/Decisions.md` and `docs/design/herd.md`. Both resolved keeping both sides (Hugo's wording of
  `Herd.BreakLength`, this chat's `Give` numbers) and staged; the merge commit is left to the vault's sync.
- **`Config`:** `Config.Pace` (the shares and the hunters' round), `Config.FishPace` (each kind's character, 52 of
  82 named, the rest Cruise), `Config.SizePace`, `Config.paceOf`. `Herd.SpeedShare` is still the Cruise share.
- **`FishService`:** `paceShare` (a fish's share of its ridden speed now: the lurch, the bursts, a hunter's round)
  and `steer` (the share eased, a hunter's rise over its place in the herd, kept under the surface); `Wild.Pace`,
  `Own`, `Gait`, `Mode`, `Rise` and the rest; the model's `Pace` attribute; a wild fish's speed is sent to the
  clients again when it has changed 1.5 studs a second (0.5); Studio: `Workspace`'s `TestKind`.
- **Not touched:** ridden speeds (`Config.FishStats`), `RideService`, the hop, `AnimController` (its beat already
  goes by a fish's speed).
- **Measured:** plodders 20 to 29, cruisers 42 to 47, zoomers 64 to 70, darters 32 to 82, a hunter's stoop 99 at 20
  degrees from 65 to 75 studs up; rides with hops, no errors.
- **The visit** (the user, the same day: predators early "as a rarer event"): `visit` and `huntersOf` in
  `FishService`, looked at with every top-up; `Pace.Visit*`, `HuntRunMost`, `HuntPast`; a hunter's run now lasts
  until it is past the player. The model's `Visitor` attribute marks one. Studio: `TestVisit`.
- **For the user:** wild Zoom fish are faster than when ridden; how often the visit comes.
- **Merged and pushed, on the user's word** (`d847301`): the stuck merge was committed, Hugo's hop as one curve
  and his rebuilt place were pulled on top (conflicts in `Decisions.md` and `Sessions.md`, both sides kept), the
  combined code was run in the user's Studio (a ride with three hops, no errors) and pushed. selene shows two
  shadowing warnings in `PropController`, which are Hugo's and were left.

## 2026-11-13 · Obsidian chat integration (the user's PC): six sizes and Silver, 24 of every fish; the kinds' own sizes
**State:** on the user's word of 2026-11-13, with their screenshot of the reference's Index. In the user's Studio
place (synced, 132 scripts) and run there on grey-box 15 by script; **not looked at by eye**. StyLua and selene pass,
`rojo build` passes. Nothing uploaded. Not committed by hand. All of it, with the odds worked out and every number:
[sizes](design/sizes.md). One row in [Decisions](Decisions.md).
- **`Config`:** `Config.BaseScale` (new: each kind's size times the creature chat's export, 0.85 to 1.6, all 82);
  `Config.SizeOrder`, `SizeChance`, `SizeScale`, `SizeWorth` (new; `SizeWorth` is read by nothing yet);
  `Config.Variant` is now `Silver` 1/12, `Gold` 1/50, `Rainbow` 1/250 (**Hugo's 0.03 and 0.008 are replaced**);
  `Config.Speed.Silver` 1.05; `rollSize`, `sizeScale`, `sizeWorth`, `sizeTierOf` (new); `rollVariant` and `speedOf`
  know Silver. `Herd.SmashLength` 60 (40), `BreakLength` 32 (24), `Spawn.BigLength` 20 (16), `BigFull` 80 (44).
- **`FishService`:** every new fish rolls a size; `resize` scales the model and its seat (Hugo's own function of
  2026-11-12, back); `Wild.SizeTier`, and `Wild.Body` is the fish's own; the model's `SizeTier` and `Size`
  attributes. The herd's rules go by the fish's own length. Studio: `Workspace`'s `TestSize` and `TestVariant`.
- **`Shared/Variants`:** Silver, as a tint with a sheen (no baked meshes: `tools/creatures/local_meshes.py` and
  `install.py` are untouched, so Hugo's place tints Silver too).
- **`UI/Tags`:** the name line reads "GIANT Gold Great White". **`SandboxController`:** panel rows only.
- **The user's second word, the same day** (looks only; too small across the board; too alike; one or two much
  grander, kept up by rule): `Config.BaseScale` is now 1.2 to 2.6; `SizeScale` 0.7 / 1 / 1.35 / 1.8 / 2.3 / 3;
  `Config.SizeLimit` (no fish over 200 long or 96 wide; `Config.sizeScale(tier, fish)` keeps to it);
  `Config.Grand` and `FishService.census` / `rollSize(grandNear)` (a Giant or bigger in every stretch, never more
  than two made); `Spawn.KindTries` and `pick(zone, near)` (the least seen kind of three draws); `Wild.Grand`.
  `Herd.SmashLength` 80, `BreakLength` 40, `Spawn.BigLength` 26, `BigFull` 110, and **`Angry.GiantLength` 68**
  (Hugo's 40: the kinds grew; the same kinds but Coral Dragon and Kelp Wyrm, which now count).
- **Measured:** sizes over 687 fish 13 / 48 / 24 / 11 / 3.8 / 0.6%; 112 of 113 stretches of 400 studs have a grand
  fish; the biggest fish in a stretch is 4.8 times the smallest; every model is its body's size; rides and hops
  through the mixed sea and with every fish forced Colossal, no errors.
- **The user's third word, the same day** (big sizes rarer, most of all for Commons; crowded in places):
  `Config.SizeLarge` and `SizeSmall` (the sizes' chances by rarity; `Config.rollSize(roll, rarity)`); `Config.Grand`
  is now one in every 800 studs, `Most` 1, `Common` 0.15; `Spawn.FullBand` 300 and `ThinLeast` 0.65 (fewer fish
  where the band is narrow: `newSlices`, `Stream.width`); `Herd.GiveSide` 18, `GiveAlong` 44; a fish that swims out
  of sight into a full slice is destroyed. Measured: 610 fish, Tiny 15 / Normal 62 / Big 17 / grand 6%; no grand
  Common in 25; 54 of 56 stretches of 800 studs have a grand fish; round a rider 1 pair of 42 overlapping.
- **Not done:** size does not change the Oxygen a fish needs (the user: looks only for now) or its speed (next); no Index;
  nothing remembers which of the 24 a player has. `docs/design/roster.md` and `archetypes.md` still give the old
  sizes where they give any.

## 2026-11-13 · Obsidian chat integration (the user's PC): the herd swims its own straight line, spread out, big fish higher
**State:** on the user's word of 2026-11-13. In the user's Studio place (synced, 132 scripts) and run there on
grey-box 15 by script; **not looked at by eye**. StyLua and selene pass, `rojo build` passes. Nothing uploaded. Not
committed by hand. The study, what was wrong, what it does now, the measurements and every number:
[the herd](design/herd.md). One row in [Decisions](Decisions.md).
- **New: `src/server/Lib/Stream.luau`.** The herd's water, built once when the server starts (a third of a second):
  a smooth spine that finds its own way through the open water, a band of open seabed, a floor with its steps
  rounded, and the bends round the big things. It reads the map by rays, so it needs `Seabed` and `Props` named as
  they are.
- **`FishService`:** a fish keeps its share of the band, its lift and how far along it is; `steer` heads for its
  line of the stream. The old looking-ahead dodge (`mindObstacles`) is gone. New fish are placed where there is the
  most room; big fish want more and swim higher; fish passing give way a little; a fish that swims out of sight is
  given a new place. **"How far along" (`S`, `Home`, the slices) is now studs down the stream, not the lane's own
  s:** `Stream.laneS` and `Stream.fromLane` go between them.
- **`Config`:** `Herd.Obstacle*` and `Herd.WallGap` are gone; `Herd.Turn`, `Smooth`, `EdgeGap`, `NeckAhead`,
  `BandSmooth`, `Floor*`, `Dodge*`, `SmashLength`, `Give*` are new. `Spawn`: `HeightMax` 20 (16), `BandMax` 300
  (200; 400 since the second word), `LaneFill` 0.9 (0.7, and it now means the open water's width), `PerThousand` 30 (24, now per real stud),
  new `Big*`, `Belly`, `Tries`, `Space`, `SpaceByLength`. `Config.herdHeight` allows for the big fish's rise.
  `SandboxController`: panel rows only.
- **The user's second word, the same day** ("some gentle bends, some straight through", "separate the fish a bit
  more, some to the sides"): `Herd.StraightShare` 0.4 of the fish go straight through props, `BreakLength` 24 is how
  long a fish must be to break one; the band is up to 400 wide (`BandMax`) with its two sides fitted one by one
  (`Stream.HalfLeft`, `HalfRight`; `Herd.SpineRoom`); `Space` 32, `SpaceByLength` 1.2, `Tries` 14, `GiveSide` 14,
  `GiveAlong` 36, `LaneFill` 0.95. Synced and run again.
- **Measured:** the herd's middle line turns 3 degrees per 100 studs and its side lines 7 (the middle was 32, the
  sides over 200); live fish at the start 1.2 to 1.9 (4.0), round a rider in the bending second land 6 to 7; no
  line leaves the water or the floor in 4,825 places; nearest neighbour 85 studs at the median; a sandbox ride
  with hops, no errors.
- **Next, on the user's word:** proper fish size variations, and fish speed.
- **New tool:** `python tools/studio/herd_stream_test.py <studio_id> Edit` measures the stream on whatever map is
  in Studio. Run it after a new map.
- **Not done:** Hugo's place has none of this until he pulls and syncs. `tools/balance/model.py` still works the
  band out the old way.
- **For the user to judge:** the mix of bending and straight-through fish; small fish swimming through a prop
  that stays whole; the band's width; how the big fish read above the layer.

## 2026-11-13 · a NULLROOM worker (Hugo's PC): the glide starts before the wall, and the camera under the water's lit sheet
**State:** on Hugo's hand-play of 2026-11-13. Run in Studio by script through the studio runner on grey-box 15;
**not played by hand**. StyLua and selene pass. Nothing uploaded; the test scripts are out of the place. Not
committed or pushed by hand (the vault's own sync carries it). The numbers, before and after, and two pictures:
[the playtest](playtests/2026-11-13-wall-glide.md). The rules: [riding feel](design/riding-feel.md), "The glide
starts before the wall" and "Under the water's lit sheet". Two rows in [Decisions](Decisions.md).
- **The wall glide** (`Lib/WallRide` rewritten, `Lib/Course`, `RideController.drive`, `JumpController`): a wall is
  seen `Wall.Look` (0.5) seconds of travel ahead on three rays and one along the way really gone, and the way you
  go is bent onto it by a limit on how fast you may close on it, down to nothing at `Wall.Gap` (5 studs of water
  beside the body). No moment of contact any more. The speed kept by angle, the swing square on, steering off,
  `State.Wall` and `State.WallSide` are as they were. `WallRide.step` takes the body's half length and half width
  now, not a reach.
- **`Lib/Course`:** `Course.wall` is gone; new `Course.feel` (a wall ahead: its way out, its distance, how much
  of a wall it is, and the wall behind a step) and `Course.edge`. A step is a step only with 12 studs of open
  water past its face, asked the same way by the look-ahead and the hard rule. **The lane's surveyed edge now
  counts only where the map has no wall of its own beyond it** (it stood up to 40 studs inside the real walls and
  jumped at bends); the walls, terraces and barrier are the edge. The hard rules are still there behind it all.
- **The camera** (`RideController.cameraStep`): its ceiling is under the water's lit sheet, about 10 under the
  surface (was 3); riding and in a hop it is always under; it meets the line softly; floating at the surface it
  stays above the water instead (`Camera.FloatAbove`). And the camera's "never inside a wall" rule leaves the
  map's breakable props out (`Lane/Props`): riding along a wall past a coral, it came in 8 studs in one frame.
- **New numbers, all in the N panel:** `Wall.Look`, `Gap`, `Soft`, `Feelers`; `Camera.LightMargin`, `LightLayer`,
  `SurfaceKnee`, `SurfaceTime`, `FloatAbove`, `AirMargin`. `Wall.Band` now means how far inside the lane's own
  edge you ride it.
- **For the partner (the water and the lighting): nothing of yours was changed.** The "thin layer of light" is
  your water's own stack: the four layers `Foam`, `Water1`, `Water2`, `Water3` from the surface down to 8 studs
  under it, and the nine bright `Under` sheets at 8.45 under (`tools/map/water_look.luau`,
  `ClaudeBlockout.Surface.WaterLayers`). None is solid or seen by rays (`CanCollide`, `CanQuery` off), so no
  property needed changing and `water_look.luau`, `98_water.luau` and the Lighting are untouched. The camera reads
  the height of the part named `Under` each frame. **If you rename `Under` or `WaterLayers`, or move the sheet,**
  the camera falls back to `Camera.LightLayer` (8.5 under `WaterTop`): change that number, or tell the game-code
  chat.
- **For the map chat:** the look-ahead names the same folders as before (`Lane/Walls`, `Lane/Ground`,
  `Lane/Barrier`, `Lane/Props`, `Dock`). The surveyed width in `path.json` no longer holds a ridden fish where a
  wall stands beyond it, so it need not be exact.
- **The test driver** (`tools/studio/movement_w1/`) gained `glide`, `glideone`, `wander`, `mouth`, `hopglide`,
  `camtop`, `camwall` and `pose`; its older wall checks (`wall`, `walldeep`) were written for the old contact
  rule and will report false failures: use `glide`.
- **Left:** the fish you hop off coasts into a wall the old way for its 1.5 s (`RideController.coast`). A view
  flicked round in one frame beside a wall still brings the camera in at once (the old rule, unchanged).

## 2026-11-13 · a NULLROOM worker (Hugo's PC): fewer fish with abilities
**State:** on Hugo's feedback of 2026-11-13. Data and notes only: `Config.FishStats` and
[archetypes](design/archetypes.md). No code changed, nothing run in Studio, not played. StyLua, selene and
`rojo build` pass; `python tools/creatures/check_archetypes.py` (new) checks the ids and the targets.
- **The table:** 51 of 82 fish have no ability (was 20); Predator 10 (was 39), Breaker 6 (23), Tank 7 (20),
  Fast 5 (15), Leaper 4 (17), Frenzy 2 (6). 28 fish have one, three have two (Megalodon, The Devourer, Blue
  Whale), none more. Who and why: the note's "Fewer abilities" and its table of all 82.
- **One speed changed:** The Devourer 150 to 128. The fastest fish is now the Ember Serpent (138).
- **For the game-code chat:** the sandbox's F list (`SandboxController`, `TRY_OUT`) names the Giant Sea Bass as
  its Tank and the Dunkleosteus as its combo; the first has no ability now and the second only Predator.
  Steller's Sea Cow and the Blue Whale would put that back. Not changed here.
- **Open for Hugo:** Flying Fish as a Leaper (an Uncommon, left without); the Mosasaurus is its land's fastest
  and a Predator (left).

## 2026-11-13 · a NULLROOM worker (Hugo's PC): the hop-off boost, the second hook and the wall ride, finished on grey-box 15
**State:** on Hugo's word of 2026-11-12. Run in Studio by script through the studio runner on the new map, ten
playtests, no errors in the output; **not played by hand**. StyLua, selene and `rojo build` pass. Nothing uploaded;
the test scripts are out of the place. The numbers and three pictures:
[the playtest](playtests/2026-11-13-wall-hop.md). The rules: [riding feel](design/riding-feel.md), "Hop-off speed
and the map edge". A row in [Decisions](Decisions.md).
- **The hop** (`JumpController`, `Config.Jump`, `RideService.jump`): the pop is `Launch` x the fish's speed as you
  leave + `HopBoost`, whole for `BoostHold`, gone by `BoostTime`; the glide and the window are longer off a fast
  fish and shorter off a slow one (`Config.airOf`, the server counts the same), never under `AirLeast`.
- **The second hook:** `HopGuard` and `MashMost` (presses that began in the pull-in can't hop you off the fish you
  land on), `LandWait` (the server waits for a landing to be seen arriving before it refuses it), `RehookGuard`
  (after a refused pull-in the hands-off one waits).
- **The wall ride:** new `src/client/Lib/WallRide.luau`, used by `RideController.drive` and the hop;
  `Lib/Course` gained `Course.wall`, the step rule and the corner rule; `State.Wall` ("Slide", "Swing") and
  `State.WallSide` are the hooks for authored animations (none is played; the partner's animation code is
  untouched). Numbers in `Config.Wall`, all in the N panel.
- **Server:** a riding character collides with nothing (`PropService.riding`, group "Riding", set from
  `RideService`'s state); the map's boundary boxes are the lane's edge for `checkCrash`
  (`FishService.inside` is the old distance rule, still used beside it).
- **Map and code:** `Course` and `RideService` now name the loader's folders `Lane/Walls`, `Lane/Ground` and
  `Lane/Barrier`, and take a boundary box's X as across the wall and its Z as along it. **For the map chat: if
  the loader renames those folders or turns the boxes another way, say so here.**
- **Taken out again:** the last worker's camera turn cap and camera position spring (measured: no use, see the
  playtest). `Config.Camera` is as it was.
- **Not checked:** the archetypes one by one after this (they ran throughout); two riders at once; anything by hand.

## 2026-11-12 · Obsidian chat integration (the user's PC): Hugo's latest passes merged onto the user's new map (grey-box 13)
**State:** on the user's word ("crossover his new changes with my new map", the map kept). Merged, built, in the
user's Studio place and run once. (Since then the map chat has loaded grey-box 14 and then 15, which is what the loader files now
hold.) **Hugo's place still has the old map: see the note to void in
[Sessions](Sessions.md) for how to load the new one.**
- **Merged from Hugo:** the control pass, the speed by home land and then the speed reset (`Config.FishStats`),
  angry mode, the six passive archetypes. Only [Decisions](Decisions.md) and [Sessions](Sessions.md) conflicted;
  both sides are kept. No script conflicted and none of Hugo's code was changed.
- **Kept from here:** the map chat's grey-box 13 (the hub after the reference, a 144-wide gate, a mirrored first
  room, walls rebuilt even and flush; [map structure](design/map-structure.md)), and the landing mix
  (`Animation.LandingMix` 2; the startle's rearing stays out, `AnimController` and `Lib/Feel` are untouched by the
  merge).
- **Map and code together:** Hugo's passes touch no map file, and nothing in them holds a position on the map. The
  game finds the dock spawn by name and reads the lane's width from the map's `Path`.
- **Checked:** StyLua, selene, `rojo build`; `sync_src.py` sent 130 scripts; one sandbox run on grey-box 13: spawn
  on the dock at (3000, 1, -144), a ride and landings down the lane at about 44 studs a second on a Common, taming
  full, no game errors in the output.
- **Not checked:** the archetypes' bites and smashes and angry mode on this map (the sandbox's endless air was on);
  anything by eye (Studio draws no 3D on this PC).
- **For the user to judge:** Hugo's angry mode and archetypes each move the fish with a stand-in motion until the
  user's animations exist. They add to the ride and do not replace the landing mix. `Angry.Motion` 0 and
  `ArchetypeFeel.Motion` 0 switch them off.

## 2026-11-12 · a NULLROOM worker (Hugo's PC): the passive archetypes are built and measured
**State:** on Hugo's word (all passive, feel matters, no real animations). Run in Studio by script through the
studio runner, seven playtests, no errors in the output; **not played by hand**. StyLua, selene and `rojo build`
pass. Nothing uploaded; the temporary test scripts are out of the place. The numbers and three pictures:
[the playtest](playtests/2026-11-12-archetypes.md). The rules as built and the animation hooks:
[archetypes](design/archetypes.md). A row in [Decisions](Decisions.md).
- **Server** (`RideService`): `checkEat` (a Predator's bite, a Frenzy's stacks), the Breaker in `checkCrash`
  (props free and paid, a wall at half), `reward` (the burst the speed check allows, the Oxygen, the fish's
  `Bite` / `Smash` attributes, Ride "Boost" to the rider, Fx "Eat" / "Smash" to everyone), the Tank through
  `Config.drainOf` and `Config.low(oxygen, max, fish)`, the Leaper's longer window in `jump`. `FishService`:
  `prey`, `eat`, and `spawnTest` (Studio only); the making of a fish is now one function, `make`.
- **Client:** `RideController.boost` and the Fast launch in `drive`, with the stand-in lunge and shudder (one
  marked block; `ArchetypeFeel.Motion` 0 switches it off); `JumpController` flies a Leaper's hop
  (`Config.hopOf`); new `Controllers/ArchetypeController` (the words, bubbles, sounds, kicks); new
  `Shared/Archetypes` (names and colours). `State.Launched` and `State.Leapt` are new events.
- **UI files touched, as little as it took** (the UI chat's): `UI/Tags` has a line naming a fish's archetypes
  and uses the fish's own seconds; `UI/Rings` has a third line, `View.Kind`; `HudController` fills it and passes
  the fish to `Config.low`; `UI/Aim` clamps its ring (a Leaper's window is longer than `Jump.Window`).
- **Config:** `Config.ArchetypeFeel` (new), `Config.angryAt`, `drainOf`, `surgeOf`, `burstShare`, `hopOf`;
  `Config.low`, `heat` and `secondsOn` take the fish as an optional last argument; each archetype's numbers are
  also `Config.<Id>` so the panel can name them.
- **Sandbox:** F rides the next fish of a try-out list; `Net.Sandbox` "Ride", fishId, variant. The archetype
  numbers are rows on the N panel.
- **The test:** `tools/playtest/archetypes/` (the two temporary scripts and how to install them).
- **To play, first:** whether the bursts and the 10% air a bite are too generous (a Megalodon among small fish
  never ran low), how the words and kicks feel, two players at once.

## 2026-11-12 · void (Hugo's PC): speed reset to one hand-set number a fish; passive archetypes designed, the hook in
**State:** on Hugo's word (reset speed, set per fish, no rarity or land formula; Gold x1.1, Rainbow x1.2; passive
archetypes). Committed, not pushed. **Not run in Studio.** StyLua, selene and `rojo build` pass; Config was loaded
outside Studio (Lune, with stand-ins for the creature registry): 82 fish, speeds 40 to 150, The Devourer 150, Gold
165, Rainbow 180, a changed row followed by `Config.refresh`. Nothing uploaded. A row in [Decisions](Decisions.md);
the design, the numbers and the table of all 82: [archetypes](design/archetypes.md).
- **Speed:** `Config.FishStats` is the single source: one row a creature, `{ Speed, Archetype }`.
  `Config.speedOf` is that number times the variant's. Gone from Config: `TierMult`, `SpeciesSpeed`,
  `Speed.AreaStep`, `Speed.AreaGrow`, `Config.areaSpeed`, `Tiers.*.Ridden`, a spec's `RiddenSpeed`. `Speed.Base`
  (45) stays only as the fallback for a creature with no row (it warns). `Speed.Gold` 1.1, `Speed.Rainbow` 1.2.
- **Archetypes:** every spawned fish carries an `Archetype` attribute, set by the server in `FishService`
  (`""` for none, ids comma-separated: `"Predator,Breaker"`). Readers: `Config.archetypeOf(model)`,
  `Config.archetypesOf(fish)`, `Config.hasArchetype(fish, id)`, `FishType.Archetype`. The ids and the numbers for
  each are in `Config.Archetype` (Fast, Predator, Frenzy, Breaker, Tank, Leaper).
- **Not built:** the passive behaviours (eating, the prop reward, the slower drain, the longer hop, the bigger
  landing burst). Until they are, an archetype changes nothing in play; only the speeds and the variants' factors
  did. The notes for whoever builds them are at the end of [archetypes](design/archetypes.md).
- **Files:** `src/shared/Config.luau`; one line in `FishService.luau` (the attribute) and a comment; the sandbox
  panel's rows for the removed numbers taken out of `SandboxController.luau`; a comment in `RideController.luau`.
  Not touched: `AnimController`, `RideStyles`, `AngryStyles`, `JumpController`, `RideService`, `PropService`.
- **Broken by this, not mine to fix:** `tools/balance/speed_table.py` reads `TierMult` and `SpeciesSpeed`, which
  no longer exist (the tuning chat's tool). The speed tables in [progression](design/progression.md) and the
  "Speed by fish" section of [riding feel](design/riding-feel.md) describe the formula that is gone (the latter
  is marked).
- **To play:** hops between a slow and a fast fish of one land (speeds inside a land now differ more), and the
  deep lands, which are slower than they were (the last land's Legendaries 100 to 118, were 141 to 158).

## 2026-11-12 · void (Hugo's PC): angry mode: at low Oxygen the fish pulses red and slows, each body type in its own way
**State:** on Hugo's word ("make the fishes pulse red and go into angry mode dont add animations yet just make the
pulse red and slow down, different fishes should have different slowdowns ... when the bar turns red"). Run twice in
Hugo's Studio through `~/Projects/studio-runner` by script (no keys and no mouse: how it feels and looks is Hugo's to
judge). StyLua, selene and `rojo build` pass; no errors or warnings in the output. Not committed by hand. Nothing
uploaded. A row in [Decisions](Decisions.md); the design is "Angry mode" in [riding feel](design/riding-feel.md); the
note to the other chats is the top one in [Sessions](Sessions.md).
- **Files:** new `src/shared/AngryStyles.luau` (the styles) and `src/client/Controllers/AngryController.luau` (the
  red pulse); `src/shared/Config.luau` (`Oxygen.AngryAt`, `Config.Angry`, `Config.AngryTier`, `Config.low`,
  `Config.heat`), `RideService.luau` (decides it, marks the fish, the speed check), `RideController.luau` (the
  slow-down and the stand-in motion, in `drive`), `Net.luau` (the notes), rows in `SandboxController.luau`; in the UI
  chat's files, `HudController.luau` and `UI/Rings.luau` (the ring's red comes from the same threshold). Not touched:
  `AnimController`, `RideStyles` (its `Landings` and everything else), `JumpController`, `FishService`, `Variants`.
- **When:** while you ride and the meter is at or under `Oxygen.AngryAt` of your max (0.3), or from the touch on a
  fish too strong. The ring turns red at the same point (it was "under 1 second left"); so does the hop button's call.
  A fish you have tamed gets angry like any other (`Angry.Tamed` 1: taming doesn't change the riding, and it still
  throws you off at zero; 0 keeps a tamed fish calm).
- **Who decides:** the server. `RideService` sets the fish's `Angry` (true) and `AngryStyle` (the style's name)
  attributes and the `AngryFish` tag, and takes them off at a hop, a throw-off, a death or a leave. The rider's own
  client slows the fish (it drives it); the server's speed check then allows an angry fish only what its style gives.
- **The red pulse:** one Highlight a fish, on every client, nothing written to the fish's parts (so nothing to put
  back; a Gold or a Rainbow keeps its look). 1.2 pulses a second where the meter turns red, 4 when it is empty.
- **The slow-downs** (`Shared/AngryStyles`, by `RideStyles.nameOf`): Darter "Zigzag" (wags, loses speed at each
  turn-over), Cruiser "Drag" (steady, x0.7), Snake "Coil" (long swells), Galloper "Buck" (surge and stall, rocking),
  Glider "Flutter" (a quick shiver), Paddler "Balk" (brakes and lets go), Jetter "Pulse" (a jet and a run-down),
  Bobber "Wobble" (always slow, wobbling), Crawler "Dig" (a judder), and any fish 40 studs or longer "Fade" (slow and
  heavy, down to x0.6). A rarer fish loses more (`Config.AngryTier`, up to x1.3 of the loss); never under x0.3.
  Steering and the hop are untouched.
- **Animations:** none added. Each style's rock, nod or wag is one sine on the fish's turn spring, in one marked
  block (`AngryStyles.motion`, used in `RideController.drive`), switched by `Angry.Motion` (0 off). To replace it,
  play an animation by the fish's `AngryStyle` attribute while `Angry` is true.
- **Measured in Studio:** calm: the fish at x1.00, no pulse. Angry on a Clownfish (Zigzag): x0.72 to x0.79 on
  average, the pulse on every frame at 2.6 a second half way and 4.0 at empty, 0 of its 7 parts changed colour,
  A held 1 s turns 127 degrees (126 calm). Real Oxygen, 8 s on a Common: angry at 0.30 of the meter, on three rides
  of three; a hop at 0.07 of the meter was taken; after a hop or a throw-off the old fish was calm within 0.3 s; no
  pulse or tag left at the end. Each of the ten styles forced in turn: averages x0.73 to x0.79 (Fade x0.64), as the
  table says. Not seen: a second player's screen, a Gold or Rainbow fish, a phone.
- **To try it:** in the sandbox (endless air is on there), press N and set `Angry.Test` to 0.5: every fish you ride
  is angry. Or turn endless air off and ride a fish down.

## 2026-11-12 · void (Hugo's PC): the control pass: the landing slows to 0.8, faster and direct steering, a little more air
**State:** on Hugo's word ("make the ride feel more controlled, the startle is too strong make it just slow down by
like 0.8x ... the left right is kinda too slow and clunky ... more airtime (just a little), more control in general";
"only adapt the movement"). Run in Hugo's Studio through `~/Projects/studio-runner`, the old code and the new by the
same script (turns, taps, five hops; no keys and no mouse, so how it feels by hand is Hugo's to judge): no errors in
the output, taming and the landings work. StyLua, selene and `rojo build` pass. Not committed. Nothing uploaded. A row
in [Decisions](Decisions.md); the design is "The control pass" in [riding feel](design/riding-feel.md); the note to
the other chats is the top one in [Sessions](Sessions.md).
- **Files:** `src/shared/Config.luau` (`Ride`, `Jump`), `src/client/Controllers/RideController.luau` (`steer`, and
  one line in `drive`), two rows in `SandboxController.luau`. Not touched: `JumpController` (the hop steers through
  `RideController.steer`, so it got the same change), `RideService` (the server has no limit on turning, and its
  speed check and the hop's deadline read the same Config), `AnimController`, `RideStyles`, `Config.Animation`, the UI.
- **What made left and right clunky:** three lags one after the other. A key's turn eased in (`TurnEase`), that
  turned only the VIEW, and the way you go then chased the view (`SteerEase` 6: it trailed a held turn by 16 degrees
  and ran on that far after the key was let go); then the fish's own turn spring (`Lib/FishModel`, 14) trailed that.
- **Steering now:** A and D turn the way you go directly, and the view by as much; only a look (a drag, a stick, the
  mouse in the hop) is chased, twice as quickly. The fish's turn spring is set by the rider's own client while it
  drives the fish (`Ride.Response` 45); the herd's 14 and the limits on a fish's torque and turning speed in
  `Lib/FishModel` are untouched. For the first 0.3 s after a landing the pull of the view eases in
  (`Ride.LandSteerTime`), so the fish doesn't swerve to where you were aiming at the touch.

  | Measured in Studio, a land 1 fish | before | now |
  |---|---|---|
  | A held 1 s: the way you go turned | 73 degrees | 129 degrees |
  | and the fish's body | 47 degrees | 117 degrees |
  | The first 10 degrees (the body's) | 0.30 s (0.53 s) | 0.12 s (0.20 s) |
  | Let go: you turn on by (the body) | 23 degrees (48) | 9 degrees (21) |
  | A tap of 0.25 s turns you, in all | 22 degrees, 14 of them after the key is up | 36 degrees, 8 after |
  | The pull-in begins, after the press | 1.70 s | 1.90 s |
  | On the next fish, after the press | 2.49 s | 2.68 s |
  | The landing's slowest | 0.60 of the fish's speed | 0.80 |
  | Full speed again, after the touch | 1.10 s | 0.78 s |

- **The numbers (`Config.Ride`):** `YawRate` 95 to 135, `TurnEase` 10 to 14, `SteerEase` 6 to 12, `SteerRate` 140 to
  220, new `Response` 45 and `LandSteerTime` 0.3; `StartleSlow` 0.6 to 0.8, `StartleHold` 0.4 to 0.3,
  `StartleRecover` 0.8 to 0.6 (`StartleBrake` stays 0.12). **`Config.Jump`:** `FloatTime` 1.3 to 1.5 and `Window` 3.0
  to 3.2, so the drop is as long as it was (1.3 s) and the window is still one number for every land.
- **The panel (N):** new rows `Ride.Response`, `Ride.LandSteerTime`; the others were there.
- **Looked at for "more control" and left:** nothing locks input in the landing's slow-down (A, D and the look work
  through it); the pull-in (0.05 to 0.7 s) and the hop's wait after a landing (`Jump.Cooldown` 0.3 s) take the keys,
  and both stay: the wait is what makes a fish too strong a real bar (`Oxygen.StrainTime` 0.25 is under it). The
  view drifting back behind you (`Camera.AutoRecentre`) moves the view, never the way you go.
- **Not judged:** the feel by hand; anything past land 1 (the test fish did 41 to 57; a hop is shares of the fish's
  speed, so at land 10 it is the same hop 0.2 s longer, about 27 studs more at 158); a phone or a gamepad;
  `Feel.BoltLines`, `BoltFov` and the whoosh, which still play as the fish picks up from 0.8 (made for 0.6, not this
  task's to change). In two landings the fish broke a prop at the touch and read 0.64 (0.8 x `Props.Slow`): as before.
- **The runner:** a `play` sent while a playtest is still stopping starts a second one later; wait for
  `status` to show no server before `play`.

## 2026-11-12 · void (Hugo's PC): the size roll removed; every fish faster by its home land
**State:** on Hugo's word ("check that the further you go the faster the fish get, even if theyre legendary it should
still get faster by more per area, dont do the sizing yet remove it but keep rainbow and gold for now"). StyLua, selene
and `rojo build` pass. **Not run in Studio:** the numbers are worked out by `tools/balance/speed_table.py`, which
follows `Config.speedOf`; how land 10 speeds feel and hop is not played. Nothing uploaded. Two rows in
[Decisions](Decisions.md); the design is "Speed by fish" in [riding feel](design/riding-feel.md); the note to the
tuning chat and the game-code chat is the top one in [Sessions](Sessions.md).
- **Files:** `src/shared/Config.luau`, `src/server/Services/FishService.luau`, `src/client/UI/Tags.luau` (the name
  line), rows only in `SandboxController.luau`, `tools/balance/speed_table.py`.
- **What was found:** a fish's land did not count. speed was `Speed.Base` x species x rarity x size x variant, so a
  Legendary did 78 in land 2 and in land 10; a land was faster only through its mix of rarities.
- **Area speed (new):** `Config.areaSpeed(land)` = 1 + `Speed.AreaStep` x (n - 1) + `Speed.AreaGrow` x (n - 1)(n - 2)
  / 2, with 0.06 and 0.01: x1, 1.06, 1.13, 1.21, 1.30, 1.40, 1.51, 1.63, 1.76, 1.90. It is in each species'
  `RiddenSpeed` (`Config.refresh`, from the fish's `Home`), which `Config.speedOf` reads, so the herd, the ridden
  speed, the glide and the server's speed check all follow. Land 1 is unchanged.

  | Species base 1 | land 1 | land 5 | land 10 |
  |---|---|---|---|
  | Common, before and now | 45, 45 | 45, 58 | 45, 86 |
  | Epic | 68, 68 | 68, 88 | 68, 129 |
  | Legendary | 78, 78 | 78, 101 | 78, 148 |

  Real creatures: Reef Shark (Epic, land 1) 69 as before; Orca (Epic, land 5) 73 to 95; Sea Scorpion (Epic, land 8)
  68 to 111; Archelon (Legendary, land 1) 72 as before; Helicoprion (land 5) 79 to 103; Hellfin Shark (land 10) 83 to
  158. Every Common lives in land 1, so no Common changed. Fastest: The Devourer 205, as a Rainbow 307.
- **Removed (sizing):** `Config.Size` (`On`, `Min`, `Max`, `Curve`), `Config.rollSize`, `Config.sizeSpeed`,
  `Speed.SizeBonus`, the size argument of `Config.speedOf` (now `(fish, variant)`), `FishService`'s roll and its
  scaling of the model and seat, `Wild.Size`, the "Size" attribute, Studio's `TestSize`, the tag's "x1.23", and the
  five sandbox rows. Kept: `Config.sizeOf` (gives 1) and `Config.bodyOf` (the species' body), for `Lock`,
  `JumpController`, `RideController` and `AnimController`, which are untouched. Gold x1.2 and Rainbow x1.5, their
  chances and their looks are exactly as they were.
- **The panel (N):** new rows `Speed.AreaStep`, `Speed.AreaGrow`; gone `Speed.SizeBonus`, `Size.*`.
- **The table:** `python tools/balance/speed_table.py <out.png>` now draws all 82 under their home land, with the
  speed before and now, Gold and Rainbow, and a grid of rarity by land on top.
- **For the tuning chat:** the hop is made of shares of the fish's speed, so it scales; what does not is listed in
  riding feel (`Net.RangeSlack` against lag at 150 studs a second, `Jump.FreeAirSpeed` and `FreeLaunch` for a rider
  floating in a deep land, the herd's `ObstacleLook` and `ObstacleShift`). Oxygen and the too-strong rule go by land
  and rarity and are untouched. `tools/balance/model.py` does not know the area's factor.
- **Left as found:** `CLAUDE.md` and `RideController`'s header still say "size roll" (not this task's files).

## 2026-11-12 · 8570-F43F (the user's PC): the startle's rearing and "!" removed; our landing reactions play again
**State:** by the game-code chat, on the user's word. In the place on this PC, run once: two hops and landings, no
errors, no "!" made. StyLua, selene and `rojo build` pass. Not committed by hand. Nothing uploaded.
- **Why:** with `Ride.Startle` on, every landing got one reaction (the rear) and returned before the pick from
  `Animation.LandingMix`, so the seven reactions and their spread by body type never played.
- **Removed:** `AnimController`'s `startle` and its two "rear" branches (creature and stand-in), `Feel.mark` and its
  step, `Ride.StartleTime/Rear/Shake/ShakeRate/Coil/Lunge`, `Feel.Mark/MarkTime`, and their sandbox rows.
- **Kept:** the landing's slow-down in `RideController` (`Ride.Startle` 1, `StartleBrake/Slow/Hold/Recover`), the
  rider's animations, the speed lines and sounds. A fish's `brace` and `thrown` are now always 0 (the rider's
  astride pose still takes them).
- **Not seen:** the landing reactions themselves: Studio's window is not drawing 3D on this PC.

## 2026-11-12 · 8570-F43F (the user's PC): Hugo's four passes merged with the too-strong rule, taming and the UI chat's HUD
**State:** by the game-code chat, on the user's word ("update the game to what my partner has added"). Merged, in the
place on this PC, run once: riding, a tame, the slots and the HUD all work, no errors in the output. StyLua, selene and
`rojo build` pass. Committed here (286419a), not pushed by hand. Nothing uploaded.
- **Taken whole from Hugo:** the movement pass, speed by fish, the size roll, Gold and Rainbow, the camera under the
  surface, the startle, `Lib/Feel`, `Shared/Variants`, the creature tools. No clash with `RideService`'s too-strong
  rule or taming: git merged `Config`, `RideService` and the sandbox panel by itself.
- **Merged by hand:** the eight HUD files both sides changed. The rule used: Hugo's look, the local pieces kept.
  - From Hugo: `Kit` as the style system and the bold letter outlines, the abyss miss, the dressed pills and plates,
    the glass slots, the yellow jump button with its key cap, the small stat plates (104 by 29), the tag's red pill.
  - Kept from here: the ring as the reference's (small clear hole, the red lag, the tame ring, the hop's arc, red and
    shaking on a fish too strong), the creature pictures in the slots and the catch banner (206 by 50), the new-land
    banner, the hop arrow's pointed shape (now dark, on Hugo's disc), the phone scale of the stat rows.
  - New in the merge: `Kit.ring(parent, diameter, thick, meter, outline)` has both sides' options; the meter has
    Hugo's bold outline (2 and 1.6) and its glow beats red in the last second and on a fish too strong.
  - Not carried over: Hugo's deep-water fill in the ring's hole and the seconds written in it (the ring here has no
    number and a clear hole); the UI chat's bigger Oxygen row (150 by 34) and its thin letter outlines.
- **Two sheets had one name.** Hugo's is `attachments/ui4-before-after.jpg`; the UI chat's HUD sheet is now
  `attachments/ui4-before-after-hud.jpg` (`tools/ui/before_after.py` and `ui.md` point at it).
- **How it looks:** [capture](attachments/ui-merged-2026-11-12.jpg) (the world is black: Studio's window is still not
  drawing 3D on this PC; the HUD is as it is).
- **Not seen:** the 3D side of Hugo's work (rider animations, the startle, sizes, Gold and Rainbow, speed lines over
  the world), a phone layout, a too-strong ride and the miss banner after the merge.
- A copy of everything as it was before the merge: branch `backup/pre-partner-merge`.

## 2026-11-12 · void (Hugo's PC): speed by fish, a size roll, variants' chances, the camera stays underwater, a startle that never stops
**State:** built and run in Hugo's Studio through `~/Projects/studio-runner` (driven by script, judged from numbers
and pictures; how it feels by hand is Hugo's to judge). StyLua, selene and `rojo build` pass. Nothing uploaded.
Hugo's four asks are four rows in [Decisions](Decisions.md); the design is "Speed by fish" and "The camera stays
underwater" in [riding feel](design/riding-feel.md); the note to the other chats is the top one in
[Sessions](Sessions.md).

- **Files:** `src/shared/Config.luau`, `src/server/Services/FishService.luau`, `RideService.luau` (it reads each
  fish's own speed and body), `src/client/Controllers/RideController.luau`, `AnimController.luau`,
  `JumpController.luau`, `src/client/Lib/Lock.luau`, `Feel.luau`, `src/client/UI/Tags.luau` (the name line), rows only
  in `SandboxController.luau`; new `tools/balance/speed_table.py`. `FishModel` is untouched: its `MaxForce` and
  `MaxTorque` stay.
- **Speed:** `Config.speedOf(fish, size, variant)` = `Speed.Base` 45 x `SpeciesSpeed[id]` (0.92 to 1.08, all 82 with
  a reason each) x `TierMult` (1, 1.16, 1.33, 1.51, 1.73, 2, 2.22) x `Config.sizeSpeed(size)` (x1 at `Size.Min`
  up to x1.2 at `Size.Max`, `Speed.SizeBonus` 0.2) x `Speed.Gold` 1.2 or `Speed.Rainbow` 1.5 (Hugo, 2026-11-12). At the
  smallest size: Commons 41 to 47, Uncommons 49 to 56, Rares 55 to 65, Epics
  63 to 73, Legendaries 72 to 84, Mythics 85 to 97, Secrets 92 to 108: round the partner's measured 60, 68, 78, 90.
  The herd (0.85 of each fish's own), the ridden speed, the glide and the server's speed check all read it.
  **`Config.TierSpeed` is gone;** `Tiers[..].Ridden` is worked out in `Config.refresh`.
- **Size and variants:** `FishService` rolls both at the spawn (`Config.rollSize`, `rollVariant`), scales the built
  model (`ScaleTo`, the seat keeping `Ride.SeatHeight` above the back), sets the `Size` and `Variant` attributes and
  calls `Variants.apply`. What counts as a fish's body is its own (`Wild.Body`, `Config.bodyOf`): the lock, the
  landing's reach, crashes, props, the ring, the swim's pace. **Seen:** 741 fish at the start, sizes 0.8 to 1.4,
  mean 1.02, 20 Gold and 7 Rainbow; tags read "Blue Chromis x1.25".
- **The startle:** `Ride.StartleSlow` 0.6, `StartleHold` 0.4, `StartleRecover` 0.8 replace `StartleStall`,
  `StartleKick`, `StartleSnap`, `StartleKickTime`. **Measured** on a Yellow Tang (ridden 45.9): 27.5 through the
  hold, 45.9 again 1.2 s after the touch; the same shape on a Liopleurodon (81: 48.5). The rear, shake and thrash
  are unchanged. `Feel.BoltFov` 6 to 3 (there is no bolt now, only the pick-up).
- **The camera:** `Camera.Submerge`, `WaterTop`, `SurfaceMargin` 3, `SurfaceTilt` 0.5. **Measured** in the first
  land, a hop looking 40 degrees down: with it off, 94 frames above the surface (up to 2.4 studs above); with it on,
  none, in that hop and in every hop of the check below (the highest the camera came was 3.0 under).
- **The many-mounts check, run again:** 10 resets and 34 landings by hop across all ten lands, sizes 0.81 to 1.38, a
  Gold among them. **None thrown:** the biggest move of the rider in one frame was 20 studs (a pull-in); the server
  never flagged a fish as too fast; its log held only the known asset-type warning. 16 hops found no fish under the
  script's fixed aim and sank (the sandbox's no-fail), as before.
- **Not done / to know:** `tools/balance/model.py` still reads the rarities' old speeds and knows nothing of species,
  size or variants (the tuning chat's). The species' bases, the multipliers and the chances are Claude's first
  numbers, for Hugo and the tuning chat to tune. The tag's "x1.23" is plain text in the name line, for the UI chat
  to style. Pictures (Hugo's PC): `~/Pictures/ride-a-fish/speed-size-2026-11-12/`.

## 2026-11-12 · void (Hugo's PC): the 82 creatures show in Hugo's place (mesh files on his PC, nothing uploaded), and Gold and Rainbow fish
**State:** installed in Hugo's Studio and played through `~/Projects/studio-runner` (by script, judged from pictures).
StyLua, selene and `rojo build` pass. **Nothing uploaded.** This ends "BLOCKED: the creature templates" below for
Hugo's PC only. **Hugo saves the place with Ctrl+S.**

- **What was tried, in order.** (a) `LoadAsset` and `GetObjects` again: still "Requester does not have permission
  for Asset". (b) Uploading copies from Hugo's account: no way from this PC. There is no Open Cloud key here,
  `upload.py` goes through Studio's connector (which hangs Studio under Wine), and a plugin's
  `AssetService:CreateAssetAsync` answers "not available yet". (c) Building the meshes in the running game with
  `EditableMesh`: it works in Edit mode, but a client could make only about 8 of the 1,365 before
  `CreateEditableMesh` returned nil (its memory budget), and destroying each one after its MeshPart is made empties
  the part. Dropped.
- **What works: Roblox mesh files in Studio's own content folder.** `tools/creatures/local_meshes.py` reads each
  GLB (`glb_meshes.py`, no Blender) and writes every part as a "version 2.00" mesh file with its vertex colours
  (`rbxmesh.py`) to `<Studio>/content/ridefish/<Id>/<Part>.mesh`. `python tools/creatures/install.py runner --local`
  then makes `ReplicatedStorage.FishModels.<Id>` out of real MeshParts that show those files
  (`rbxasset://ridefish/...`, by `CreateMeshPartAsync` in Edit mode). `FishModel` is unchanged: it rigs them as it
  rigs the uploaded ones.
- **Checked in play:** all 82 fish types build from a template with every `Rig_` joint and a real mesh on every part.
  Wild fish in the Shallows (37), the Open Blue (40) and the Underworld (45): all rigged, all real meshes, the
  server's log clean.
- **The limits, and they matter.** These templates show only on Hugo's PC, and only while the files are there:
  **after Studio updates itself, run `python tools/creatures/local_meshes.py` again** (the content folder belongs to
  one Studio version; the place needs no new install). A place saved this way shows no fish on the other PC, and
  **a published game needs real assets that belong to the publishing account or to a group. Recommended: one Roblox
  group both accounts are in, the 82 models uploaded to it once, the game published under it;** then the plain
  `install.py` on each PC. Until then the other PC keeps its own place with the uploaded templates.
- **Gold and Rainbow** (`src/shared/Variants.luau`; `FishService` already calls `Variants.apply(model, variant)` at
  the spawn). No exported variant meshes exist, so these are placeholders by the creature chat's own rules (workout
  6, `voxel_kit.py`): the same gold ramp, rainbow stops and accents (violet on gold, white on rainbow).
  - With `--local` the installer also bakes each part in gold and in rainbow (`<Part>.gold.mesh`,
    `<Part>.rainbow.mesh`) and makes `ReplicatedStorage.FishVariants.Gold.<Id>` and `.Rainbow.<Id>`;
    `Variants.apply` swaps each part's mesh (`ApplyMesh`, on the server, so everyone sees it). The rainbow is one
    straight gradient nose to tail: faces are cut across the body 24 times so a long box stays smooth. Glowing parts
    take the accent. Dark details that cover under a fifth of the animal (pupils, a band's edge) stay dark.
  - Where a place has no variant meshes (the other PC's uploaded templates, block stand-ins) it tints the parts:
    gold by how light each part was, rainbow by where the part is along the body (turning slowly if a client calls
    `apply`). Rougher: a tint multiplies the mesh's own colours.
  - Both add sparkles. Gold is plain SmoothPlastic: Metal went ochre and Reflectance greyed it.
  - Not the creature chat's dithered rainbow (that needs a texture), and no studs.
- **Pictures** (Hugo's PC): `~/Pictures/ride-a-fish/models-2026-11-12/`.
- **Not done:** an uploader for Hugo's account (needs an Open Cloud key with asset write, or the group); the gold
  clownfish's dark details were re-baked after the last picture and Studio keeps a file it has loaded until it
  restarts, so that one change is unseen.

## 2026-11-12 · void (Hugo's PC): UI pass: bold outlines, gradients, patterns, a theme for each purpose
**State:** built and run in Hugo's Studio through `~/Projects/studio-runner` (driven by script, judged from
pictures): no errors in the output. StyLua, selene and `rojo build` pass. **Nothing uploaded.** Hugo's ask is a row
in [Decisions](Decisions.md); the design is "Pass 4" in [UI](design/ui.md); the note to the UI chat is the top one
in [Sessions](Sessions.md).

- **Files:** all of `src/client/UI/` (`Kit`, `Aim`, `Banners`, `HopButton`, `LandStrip`, `Rings`, `Slots`,
  `StatRows`, `Tags`), `src/client/Controllers/HudController.luau`, and the panel's look only in
  `SandboxController.luau`. `DeathController` is unchanged: it draws nothing itself (its black, its closing edges
  and its words are drawn by the HUD).
- **`Kit` is a small style system:** `Kit.Themes` (Oxygen, Danger, Action, Grab, Off, Gold, Good, Navy, Glass,
  Tool, Key), `Kit.dress(frame, style)` and `Kit.panel(parent, props, style)` (gradient, thick dark outline, a pale
  line inside it, a pattern, a shine, a shadow), `Kit.stripes`, `Kit.bubbles`, `Kit.grid`, `Kit.pulse`,
  `Kit.tierFill`, and the scales `Kit.Space`, `Kit.Outline`, `Kit.Radius`.
- **This turns back the hairline frames** of the user's second round (Decisions, 2026-11-12, the row under Hugo's).
  Places, sizes and spacing are as they were, but for a point or two of room for the outlines.
- **Patterns:** the map's stud tile (`tile2`) and the water's picture, both uploaded before. Both loaded in Hugo's
  Studio.
- **What beats:** in the last second on a fish the Oxygen row's outline, a red glow round the ring and a red ring
  round the jump button; nothing else is tweened, and nothing is made per frame.
- **The ring's seam is gone:** a full ring showed a faint line where its two halves meet (it was there before; the
  darker hole made it plain). A half that is whole now drops its gradient.
- **`StatRows.update` takes a fourth argument** (the last second on a fish). **`Kit.touch` reads the workspace's
  `HudTouch`** in Studio, to force the phone or the keyboard layout.
- **Not done / not judged:** no real phone; no second player; a Mythic's and a Secret's colours seen only in the
  slots (a made-up catch); the dock's screens don't exist yet. The catch banner, the slots, the coins and the tame
  ring were shown by feeding them made-up values, as the game has no taming or coins yet.
- Pictures (Hugo's PC, not in the repo): `~/Pictures/ride-a-fish/ui-2026-11-12/` (before and after of each screen,
  and `contact-sheet-before-after.png`); the sheet is in the vault as `docs/attachments/ui4-before-after.jpg`.

## 2026-11-12 · void (Hugo's PC): Movement pass: a longer hook, real rider animations, the startle, more juice
**State:** built and run in Hugo's Studio through `~/Projects/studio-runner` (driven by script and judged from
pictures: no keys, no mouse, no sound, so the feel by hand is still Hugo's to judge). StyLua, selene and
`rojo build` pass. Nothing uploaded. **Hugo owns the mechanics: the hold on the ride, jump and camera code is lifted
for these changes** ([Decisions](Decisions.md), four rows of 2026-11-12). The fish here are still block stand-ins
(the 82 models are private to the partner's account), so the startle on a real creature's rig is written but unseen.

- **Files:** `src/shared/Config.luau`, `src/client/Lib/Lock.luau`, `src/client/Lib/Feel.luau` (new),
  `src/client/Controllers/JumpController.luau`, `RideController.luau`, `AnimController.luau`, and rows only in
  `SandboxController.luau`. No server file changed: `FishModel`'s `MaxForce` 40,000 and `MaxTorque` 400,000 stay.
- **The hook and the lock:** `Jump.GrabRange` 130 to 180 (the server reads the same number, times
  `Net.RangeSlack`). `Lock.DistanceWeight` 0.2 to 0.07, and the new `Lock.FarAim` (5 degrees at the full range): a
  margin round a far fish that counts as aimed at it. The ring at long range is wider (`Jump.RingFar` 1.5), thicker
  (`RingGrow` 60 to 40) and turned to the camera (`RingFarFace` 0.8). **Seen:** locks taken at 158 to 176 studs,
  grabs granted by the server at 153, 135 and 116 studs.
- **The startle** (`Ride.Startle...`, 0 turns it off): a landing (not the sandbox's R) makes the fish rear for 0.8 s
  with a "!" over its head, the rider curled against its back, then it bolts. `AnimController` plays it on a
  creature's rig and on a stand-in, as one reaction named "rear"; **with the startle on it replaces
  `Animation.LandingMix`'s reactions**, which are all still there with `Ride.Startle` 0. The stall and the bolt are
  `RideController`'s speed curve for that fish: measured on a Common (ridden 45), 13 studs a second while it rears,
  71 at the bolt's peak, back to 45 about a second later. No force is added anywhere.
- **The partner's thrown-rider check, run again:** 67 landings by hop and 23 resets across all ten lands (two
  rounds, before and after the joint fix below). **None thrown:** the biggest move of the rider in one frame was
  17.7 studs (a pull-in), and the server never flagged a fish as too fast. Two hops in the deep lands found no fish
  and sank, as before.
- **The rider's animation** (`Config.Pose`): a front crawl in the hop, a breaststroke lying flat while floating, a
  crouch and push off, streamlined through the pull-in, a tuck and forward flip into the seat, and a riding pose
  that leans with speed and into turns. Written once in the body's own directions and carried into each joint's,
  so R6 works too (run once on an R6 rig: riding, crawl and float all posed, no errors).
- **Found, and it matters on both PCs: no rider pose had ever shown on Hugo's avatar.** It has Roblox's newer
  joints (`AnimationConstraint`, 15 of them, no `Motor6D`), and `AnimController` looked for Motor6Ds only, so the
  body stayed in its rest pose in every state. It takes both now. Every joint of the avatar is written each frame
  and our own tracks are stopped as they start, so Roblox's Animate script can't show through.
- **The juice** (`Config.Feel`, drawn by the new `Lib/Feel`): the view kicks wider at the pop and at the bolt;
  speed lines on the screen through the pop's extra speed, the pull-in and the bolt; a bubble trail; bubbles off
  the fish at the pop and round it at our own landing; a swish, a whoosh and a splash from Roblox's own character
  sounds (`Lib/Fx`'s "Rumble" names `action_falling.mp3`, which this Studio has only as `.ogg`: not mine to change).
- **`RideController.look(yaw, pitch)`** is new: it turns the view as a mouse drag would, for tests by script.
- **The panel (N):** new rows under `Ride` (twelve `Startle...`), `Lock` (`FarAim`), `Jump` (`RingFar`,
  `RingFarFace`), and two new groups, `Pose` and `Feel`.
- **For the tuning chat:** a landing now costs a stall. With these numbers the bolt gives most of it back (about a
  sixth of a second of travel lost a landing), but a new player has only 2.5 s on a fish: `Ride.StartleTime` and
  `StartleStall` are the rows if it is too much.
- **Not done / not judged:** the sounds were never heard; the startle and the poses were seen slowed down in
  pictures (the numbers stretched for the capture), at full speed only by their measurements; other players' dash
  shows without the flip; nothing was tried with two players.
- Pictures (Hugo's PC, not in the repo): `~/Pictures/ride-a-fish/movement-2026-11-12/`.

## 2026-11-12 · 8570-F43F (the user's PC): the progression takes in hold-or-not and taming
**State:** by the tuning chat. No number changed and no game file changed. Nothing played: it is the model.

- **The model** (`tools/balance/model.py`) knows `Oxygen.StrainTime` and `Config.Tame`. New tables: the bar (what
  each fish needs, and the share of a land's fish it opens) and the rarest fish a player can tame in each land. The
  dives count landings on a fish too strong and what a dive brings home. `--sim 40 --dives` plays the dives alone.
- **The note** ([progression](design/progression.md)): "Hold or not", the tables made again, "Taming: built,
  and what the numbers say". A land is a wall now: a player at home in one holds nothing in the next.
- **Kept as built:** `Oxygen.StrainTime` 0.25 (it has to stay under `Jump.Cooldown`), `Tame.Time` 2, `Tame.Carry` 7.
- **Asked of the game-code chat** ([Sessions](Sessions.md), top note): the lock gives red fish; a tag shows
  its home land's number; a fish right at your bar is tamed only as it throws you off; the seven slots fill in the
  first half minute (the user's call: question 8).

## 2026-11-12 · 8570-F43F (the user's PC): a fish too strong drains the meter at once; taming
**State:** built and run in Studio by the game-code chat. StyLua, selene and `rojo build` pass. The HUD side is with
the UI chat (the red ring, the reference's ring, the taming UI).

- **A fish too strong** (the user: never refuse the landing, drain it "insanely quickly"): judged at the mount, by the
  land the fish is in. If it needs more than your max Oxygen (`Config.required`), the whole meter empties in
  `Oxygen.StrainTime` (0.25 s, under the hop's 0.3 s wait) and the usual throw-off follows. Riding a fish you hold
  into a deeper land is not this: it pays that land's drain, as before. Player attribute `Strained`.
- **Taming** (`Config.Tame`: On 1, Time 2, Carry 7): riding a fish you can hold fills its tame (attribute `Tame`, 0 to
  1); full, it joins what you carry (Ride "Tamed" and "Caught"). At the dock the catch is counted (`Owned`) and the
  hands are empty. For the session only. New: `src/client/Controllers/TameController.luau` (keeps `State.Tame`,
  `Caught`, `Tamed`, `Strained` for the HUD).
- **Seen:** a Shallows Common tamed in 2.0 s, shown in the slots, counted at the dock. With max Oxygen 30 the same
  fish emptied the meter in 0.23 s and threw the rider. No errors.
- **Not seen:** a too-strong landing from a real hop (only the sandbox's seat, which takes the same path); the 3D
  world in the capture (Studio's window was not being drawn).

## 2026-11-12 · void (Hugo's PC): Hugo's place brought up to the merged game; the 82 creature models can't be loaded here yet
**State:** run in Hugo's Studio through `~/Projects/studio-runner`. StyLua, selene and `rojo build` pass on 830e028
with no merge leftovers. One file changed: `tools/creatures/install.py`. No ride, jump or camera change. Nothing
uploaded.

- **Code:** Rojo (127.0.0.1:34873) is connected here and the place has the merged `src/` (82 creature data modules,
  `RideStyles`, `Look`, the HUD's `UI` folder, five services, eight controllers).
- **Map:** grey-box 9 loaded from `tools/studio/greybox/` (106 parts files, the water, the check): 62,835 parts
  (the check expects 62,834), 1,974 asset models, 8 plots, 44,588 pictures, `DockSpawn` and `Path` present, no file
  refused. The pictures show on this account.
- **Lighting:** `ReplicatedStorage.Skies` made (`1 Place`, `2 Anime Sky`) and `tools/studio/look_install.luau` run:
  Realistic style set, the Anime Sky shown. `InsertService:LoadAsset` refused the sky in this unpublished place;
  `game:GetObjects` took it.
- **BLOCKED: the creature templates (worked round on Hugo's PC the same day: the entry "the 82 creatures show in
  Hugo's place" above; the assets are still private).** All 82 assets in `tools/creatures/assets.json` are private to the account
  that uploaded them (TheSyurpyPancake, 165352993). Hugo's Studio (user 8607502680) gets "Requester does not have
  permission for Asset" for every one, by `LoadAsset` and by `GetObjects`. So `ReplicatedStorage.FishModels` is empty
  here and every fish is `FishModel`'s block stand-in. **Needed from the owner's side, no new upload:** share the 82
  model assets with user 8607502680 (Creator Hub, each asset's permissions; or the Open Cloud asset-permissions
  call in one batch). Then on Hugo's PC: `python tools/creatures/install.py runner`.
- **`install.py`:** `runner` in place of a studio id runs it through Hugo's studio-runner; it tries `GetObjects`
  when `LoadAsset` refuses; a creature that fails now makes the run exit 1.
- **Played by script (the game's own `Actions.jump` and the sandbox's remote; no keys, so feel is unjudged):** R onto
  a fish, riding, a hop with a grab and a landing in the Shallows (Boxfish to Pufferfish), the Open Blue (Hammerhead
  to Sawfish) and the Underworld (Infernal Angler to Hellmaw). Each land spawned its own kinds: 11 in the Shallows,
  17 in the Open Blue, 14 in the Underworld. Server and client logs: nothing but the known
  `rbxassetid://203785492` asset-type warning. `AnimController` was only exercised on stand-ins.
- **Not saved:** a plugin can't save a place opened from a file; Hugo presses Ctrl+S. The file before this is
  `~/Projects/sharedDH-local/backups/ride-a-fish-map.1112-before-port.rbxl`.
- Pictures (Hugo's PC, not in the repo): `~/Pictures/ride-a-fish/port-2026-11-12/`.

## 2026-11-12 · 8570-F43F (the user's PC): riders thrown at a mount: the cause, and the fix
**State:** fixed and run in Studio by the game-code chat. StyLua, selene and `rojo build` pass.

- **The cause: a fish's `Swim` and `Turn` had no force limit** (`MaxForce` and `MaxTorque` were `math.huge`, in
  `src/server/Lib/FishModel.luau`). In the one physics step in which a rider's body was joined to a fish, on the
  rider's own machine as it took the fish over, that now and then threw the pair hundreds to hundreds of thousands of
  studs. It was caught frame by frame: the throw happened between the step before the physics and the step after,
  with nothing else pushing, the rider already on the saddle and every number ordinary. About one mount in five on the
  big creatures of the deep lands; rare in the Shallows. **Fixed:** `MaxForce` 40,000 and `MaxTorque` 400,000.
  **Seen after: 42 mounts across all ten lands and 26 more at the normal start, none thrown**, and every fish still
  reaches its ridden speed (60, 68, 78, 90 measured on a Rare, Epic, Legendary and Mythic).
- **This was not only the sandbox's reset.** The same join happens at every landing; the reset just made it easy to
  repeat.
- **Wrong turns on the way, for the record** (each was tried alone and did not stop it): a ride starting at a speed
  the engine misreported (a real fault, fixed, but not this one); the weld made across a distance; the floating push;
  the server moving a rider who was already seated; how long the rider had been on the saddle; how long the fish had
  been in the Workspace (four seconds looked like a cure at 1 throw in 30, which was chance); the rider's body
  touching the map. The last two were taken out again.
- **What is kept from the hunt:**
  - A ride's start speed is never more than the fish's own.
  - **The sandbox's reset seats the rider as a landing does:** the server keeps a fish and sends "SandboxMount", the
    player's machine sits the character on the saddle for 0.4 s and answers "SandboxSit", then the weld is made. If the
    pair is somewhere else a moment later, the reset is done again by itself (twice at most; not needed since the fix).
  - **R is quick:** the fish round the sandbox's start are kept in the Workspace whoever is near
    (`FishService.keepNear`). Riding begins 0.9 seconds after R at the normal start; the first reset to a NEW start
    (a changed `Sandbox.StartS`) waits 2 to 4 seconds for its fish, the next ones 0.9.
  - The server no longer moves a rider who is already on the saddle; the floating push has a force of a few times
    the character's weight and comes off before the physics step once a weld has arrived.
- **Two leftovers of the review, done:** a wild fish's place along the lane is taken from where it really is at each
  top-up (it drifted behind after detours); the ride's rays are set up again when any character appears.
- **Still not done from the review:** prop break-ups replicate up to 60 part updates a frame in a burst
  (`PropService`); a surplus fish out of sight is destroyed and a new one built, where it could be moved.

## 2026-11-12 · 8570-F43F (the user's PC): all 82 creatures are in the game; the sandbox's reset still glitches
**State:** run in Studio by the game-code chat. StyLua, selene and `rojo build` pass. Nothing committed by hand.

- **All 82 creatures are uploaded and installed** (the user's word of 2026-11-12). 81 uploads through
  `tools/creatures/upload.py` (the Reef Shark kept its asset); `tools/creatures/assets.json` has 82 ids,
  `assets_dark.json` the 32 old too-dark ones (still in the inventory), `upload_log.json` each upload. The place has
  82 templates in `ReplicatedStorage.FishModels`, each matching its data module. **Seen in play, all ten lands:** every
  land spawns its own creatures (64 kinds seen in ten samples of 28 to 44 fish), every fish has its rig and joints
  (up to 38 on one), no errors from `AnimController` or anything else.
  - **A slip to know about:** two upload runs overlapped for about five minutes (the first looked dead and wasn't).
    The asset list is consistent (every Id's asset is the one the log names), but the second run may have made one or
    two stray duplicate assets in the inventory before it was stopped, and the Kraken's first two tries failed on
    Roblox's side ("Unknown Error") before the third went through.
- **Real play, soaked:** 18 hops in a row with a watch on the rider's position: the biggest move in one frame was 18
  studs. Hands off (nobody aiming the view), 5 of 8 hops from a fish landed in the Coral Reef; the lock follows the
  view, so a player who aims should do better. To judge in play.
- **The sandbox's reset (R) is not right yet.** It was throwing the rider hundreds to hundreds of thousands of studs
  on about one reset in three. What was found and done, in order:
  1. A ride started at the fish's speed as read at the mount, which the engine can report in the thousands for a
     frame: clamped (this one could have hit real landings too).
  2. The weld was made while the rider floated 30 to 250 studs from the fish: the reset now seats the rider first,
     as a landing does (the server keeps a fish, sends "SandboxMount", the player's machine sits the character on the
     saddle and answers "SandboxSit", then the weld is made), takes only a fish that has been in the Workspace for a
     second, and keeps trying for eight seconds.
  3. The floating push now has a force of a few times the character's weight, not a million, and is taken off just
     before the physics step when a fish's weld has arrived.
  **After all that, 20 resets across the ten lands: 17 clean, 3 with a jump** (one of 650,000 studs for a frame; the
  rider ended near the start in two of the three). Riding begins 1.4 to 3.8 seconds after R, because fish near the
  new place have to come back into the Workspace first. **Not understood yet:** what still throws the pair in those
  three. Two leads: `RideController.float` lifts a floating player found under the lane's floor, and after a
  teleport its idea of where the lane is may be stale; and the fish's own `Swim` and `Turn` have no force limit.
- **Lighting at depth:** at 671 metres (the Twilight) the view is as bright and blue-skied as the Shallows
  ([capture](attachments/game-twilight-all-creatures.jpg)). The tint and fog by depth is in the map chat's queued
  plan ([water](design/water.md)), waiting for the user's go.

## 2026-11-12 · 8570-F43F (the user's PC): AnimController after the review (cost, joints cached too soon)
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not run** by this chat
(Studio is the game chat's). One file: `src/client/Controllers/AnimController.luau`. The game chat's own edit
(`MOUNT_REACH`) is kept.

- **Cost:** a fish behind the camera is not moved at all (with its own length of grace). A fish past 150 studs is
  moved every second frame, past 300 every third. Each fish keeps its own clock, so its step is the time since it
  was last moved, and one that was out of view for over 0.3 s starts afresh. The ridden fish is always moved.
- **Joints:** a fish's joints are no longer kept until the first part's joint and every keyed part's joint are
  found. Until then it is tried again every 0.2 s for 5 s; after that it makes do and warns, naming the creature.
- **Not read every frame any more:** the fish folder (kept from `ChildAdded` and `ChildRemoved`) and the players
  (kept from `PlayerAdded` and `PlayerRemoving`).
- **A landing's number from the server:** the "Land" effect may carry a fourth value, a count; if it does, the
  reaction is seeded from it, so a player who joined late sees the same one. Without it each client counts.
- **Left:** the rider's pose table is still made each frame for each rider (a few players; the CFrames in it are
  made each frame anyway).

## 2026-11-12 · 8570-F43F (the user's PC): the large check, first half: an independent review and its fixes
**State:** fixed and run in Studio by the game-code chat (the herd moves, none inside an obstacle, five hops in a row
land, no errors; the server's frame is 0.7 ms with one player). StyLua, selene and `rojo build` pass. An independent
reviewer read every file of `src/` for bugs and cost; what it found, and what was done:

- **Fixed, cost on the server** (`FishService`): each fish looked at all 302 obstacles every frame (725,000 steps a
  second for 40 fish): obstacles are now kept by where they stand along the lane and a fish looks at its own 250-stud
  stretch and its neighbours. A fish's `Swim` and `Turn` were written every frame and replicate to everyone: now only
  when its way turns a degree or its speed changes half a stud a second (and twice a second regardless). The top-up
  read every player's position for each of 800 fish and walked all 250 slices: positions are read five times a
  second at most, and the slice is found by halving.
- **Fixed, traffic** (`RideService`): `Oxygen` went to every client every frame at today's drain rates; now ten times
  a second, or at once when it moves a twentieth of the meter.
- **Fixed, new fish appearing beside a player** (`FishService.spawnFish`, `Spawn.AppearClear` 160): of a few tries in
  the slice, the place furthest from every player. A player at the lane's start still sees some appear, because the
  first slice is all within reach of them.
- **Fixed, bugs:** `Ease.smoothstep` gave NaN with no width (a sandbox number could lose the character); a late
  refusal for one fish no longer stops a pull-in begun on the next (the refusal now names its fish); a landing the
  server sees out of reach is a refused grab, not a drown; with no dock spawn the rider was sent to the dock every
  frame while the character loaded; a creature file missing a field, or an unknown rarity, is left out with a warning
  instead of stopping every script; the lock looks over the herd 20 times a second, not every frame.
- **Passed to their owners:** the animation's cost per fish per frame, fish behind the camera, and joints cached too
  early (the creature chat); the HUD's speed lines and ring gradient every frame (the UI chat).
- **Not done:** a fish's place along the lane drifts from where it really is after detours (a check first: print the
  gap for old fish); the prop tweens replicate 60 parts a frame in a burst; an out-of-sight surplus fish is destroyed
  and a new one built, where it could be moved; the ray filter isn't rebuilt when another player joins mid-ride.

## 2026-11-12 · 8570-F43F (the user's PC): riders thrown thousands of studs at a mount: found and fixed
**State:** fixed and run in Studio by the game-code chat: 16 sandbox resets in a row, none thrown (before: 6 of 12).

- **What was seen:** now and then, a third of a second after mounting a fish, the rider and the fish were somewhere
  else entirely: 1,150 studs up, 750 under the map, once 10,000 studs away. The server's log: the pair sat right at
  the mount, then jumped together, with "fish moved too fast".
- **The cause** (`RideController.onMounted`): a ride carries on at the speed the fish was swimming, read from the
  fish's Root at the mount. In the frame the fish's body joins the rider's, the engine can report a speed in the
  thousands, and the ride then started at that speed along the fish's nose. **Fixed:** the start speed is never more
  than the fish's own ridden speed, and the start pitch never more than 35 degrees. This was not only the sandbox's
  reset: any mount could have hit it, a landing too.
- **Also changed on the way:** the sandbox's reset now waits a third of a second before mounting, so the player's
  own machine has moved the character to the lane first (`RideService.sandboxReset`); and the rider's body follows
  the fish's motion only when that fish is within 40 studs (`AnimController`, `MOUNT_REACH`): for a few frames round a
  mount it could name a fish far away. Neither was the cause, both are kept as guards.
- **The pull-in's dots** have their own deeper yellow (`Jump.DotGlow`): in the ring's colour they bloomed to white
  blobs under the new lighting.

## 2026-11-12 · 8570-F43F (the user's PC): a training spot, all 82 creatures on their way in, and a Config clash
**State:** written and run in Studio by the game-code chat; StyLua, selene and `rojo build` pass. The uploads were
running when this was written.

- **Training** (new `src/server/Services/TrainService.luau`, `RideService.train`, `Config.Train`): a pad in the hub;
  standing on it adds `Train.Rate` (4) to your max Oxygen every second, kept for the session (no saves). The pad is
  the map's part named `TrainSpot` under the hub when it has one; until then a stand-in disc is made at run time
  70 studs to the right of the dock's spawn and 24 toward the water. The player's `Training` attribute is true while
  gaining. Seen in play: 100 to 120 in 5 seconds, and it stops when you step off. `Train.On` 0 takes it out.
- **Creatures:** `tools/creatures/collect.py` wrote all 82 data files. The five placeholder fish are out of Config's
  table; the Bobbit Worm is kept out of the herd (`NO_SPAWN`, Reach -1) until it is in the roster; Secrets have no
  land's mix, so they don't spawn. The uploads (81 models) go through `tools/creatures/upload.py`.
- **A clash, fixed:** the creature chat's rewrite of `Config.Animation` removed the whole `Config.Look` block, so the
  lighting controller and the N panel errored at start. Restored from the last sync, above the Animation comment.
  Four chats edit `Config.luau`: small exact edits only.
- **`MaxOxygen`** on the player is rounded to a tenth now (training makes it a fraction).
- **Tools:** `tools/studio/sync_src.py` sends the creature data too, in batches.

## 2026-11-12 · 8570-F43F (the user's PC): the dive's HUD rebuilt from the UI plan (pass 3), not run yet
**State:** written by the UI chat, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not run
and not type-checked.** The game-code chat runs it first.

- **What:** `HudController.luau` rewritten, and nine new modules in `src/client/UI/`. The HUD now follows the
  reference's riding screen: the strip of lands on top, a ring with the seconds left on this fish beside the rider,
  the jump button at the lower right, a tag on each of the nearest wild fish, your Oxygen as a stat row. Detail and
  the choices taken: [UI](design/ui.md), "Piece 2".
- **Gone:** the Oxygen bar, the rate and the speed beside it, the depth gauge, the bracket on the locked fish.
- **Waiting on the game code:** the server's own rate for the ring (`State.Drain`), the locked fish's seconds
  (`State.LockSeconds`), Roblox's jump button hidden on touch. It runs without them.
- **Nothing uploaded.** No pattern and no picture signs until the user says yes to uploads.

## 2026-11-12 · 8570-F43F (the user's PC): the creature chat's side of the import of all 82 is ready
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not run:** no type
check on this PC and Studio is the game chat's, so the animation has not played in the game. No upload by this chat.
The user's word, passed on by the game chat: import all the models and all the animations, with a mix of landing
types. Files: `art/creatures/BlueWhale`, `tools/creatures/import_plan.json`, `src/shared/RideStyles.luau`,
`src/client/Controllers/AnimController.luau`, `Config.Animation`, five rows on the N panel.

- **The exports:** all 82 present, each with one `<Id>.glb` and `<Id>.mesh.json`, a seat, swim keys and a size.
  Every vertex colour in every GLB is one of its palette's colours, so none is a too-dark export. The Blue Whale's
  files were named `BlueWhaletheoldone` (its `NAME` said "the old one"): renamed in `voxel.py`, exported again, the
  old files deleted. The plan: 49 new uploads, 32 again, 1 as it is ([creature import](design/creature-import.md)).
- **Rarity and land:** all 81 roster creatures' exports agree with [the roster list](design/roster-list.md).
- **The animation is the Swim Lab's**, the preview the user tuned over 2026-11-11 and 12 (its "Lively, balanced"
  set), carried into `AnimController`, all of it seen only:
  - **A slow wave** for each body type (`RideStyles.Waves`, `Animation.Wave`): the stroke, the height, a drift to
    one side and a lean, on one rhythm of 3 to 7 seconds that swells and fades. A small fish shows about half.
  - **Landings** (`RideStyles.Landings`, `Animation.Wild`, `LandingMix`): the dip at the touch, then one of seven
    reactions (startle, buck, thrash, bolt, wobble, shudder, barrel roll) that builds from the touch and falls off
    over about two seconds. `LandingMix` 2 is the user's mix: the body type's own most often, its second often, now
    and then any of the seven. Each client seeds the pick from the rider's id and its count of their landings.
  - **Side fins in a turn** (`RideStyles.Fins`, `Animation.FinTurn`): tilt, sweep and a wider stroke on the outside.
    Only the 48 creatures with separate side parts show it.
  - **A calmer rider** (`Animation.RiderCalm`): they take the body's shift eased and at half its turning; thrown
    off the seat by a buck; arms and legs flung about while the animal fights.
  - **A steadier beat:** it changes over a moment and by little; small fish beat slower; the per-beat body sway is
    smaller on a small fish and a quick beat. The landing's dip and the rider's squash now swing in from nothing.
- **Not carried over, because they need the Root to move** (`RideController`, the server; not handed to this chat):
  the wave's 1 to 3 per cent change of speed, the bolt's burst of speed (the body lunges ahead instead), the surge
  waiting for a landing's build-up. **And eyes that look about:** `FishModel` welds each `<Part>_Glow` to its part.
- **To check in play:** that nothing errors in `AnimController` (it runs every frame for every fish near the
  camera); a landing on a small fish, a shark, a turtle and a whale; the rider through a barrel roll.

## 2026-11-12 · 8570-F43F (the user's PC): the locked fish's mark as the reference's, and hooks for the HUD
**State:** written and run in Studio by the game-code chat; StyLua, selene and `rojo build` pass.

- **The locked fish** (`JumpController`, `Config.Jump`): its glow is one flat yellow-orange, nearly solid
  (`GlowFill` 247, 190, 62; `FlyGlow` 0.6 to 0.12), with a black outline (`GlowOutline`; it was pale yellow). The
  ring and the pull-in's dots keep the brighter yellow (`Glow`). Seen in play: off while riding, on at the hop with
  those values.
- **Nothing is marked while you ride** (`Lock.Preview` 1 to 0), as in the reference (read from the user's recording
  of 2026-11-10; the row is in [Decisions](Decisions.md)). The N panel's `Lock.Preview` row puts it back.
- **For the HUD (the UI chat):** the server publishes `Drain` on the player, the Oxygen a second the fish under you
  takes as the server counts it (0 off a fish), so seconds left = Oxygen / Drain; `State.secondsOn(fish)` gives how
  long a full meter would last on any fish where it swims; `Actions.jump()` is the hop and the grab.
- **New tools:** `tools/studio/sync_src.py <studio_id>` puts every script of `src/` into the open place while the
  Rojo plugin is disconnected; `tools/creatures/upload.py <studio_id>` uploads the creature models of
  `import_plan.json` through Studio (permanent: on the user's word, given 2026-11-12 for all 82), writing
  `assets.json` as it goes and carrying on where it stopped.

## 2026-11-12 · 8570-F43F (the user's PC): a character appears on the dock from its first frame
**State:** written and run in Studio by the game-code chat; StyLua, selene and `rojo build` pass. One file:
`src/server/Services/RideService.luau`.

- **What happened:** the user pressed Play while the map was half loaded (no `DockSpawn` yet) and stood on Studio's
  default `Workspace.SpawnLocation`, on the grey Baseplate at the origin, 3,000 studs from the map. With the map
  whole, a character still appeared there for a moment before the server stood it on the dock.
- **Now:** when the server finds the dock's spawn it moves every `SpawnLocation` in Workspace onto it and makes it
  unseen and non-solid, for that run only. Seen in play on the reloaded map (the hub in its new colours): the
  character's first position was the dock's spawn, the view faced the water, no errors, and a ride lasted 2.50 s on
  100 Oxygen.
- **Not changed:** the place itself. The default SpawnLocation and Baseplate are still in it; deleting them is the
  user's call. With no `DockSpawn` at all (a half-loaded map) the default spawn is still where you land.

## 2026-11-11 · 8570-F43F (the user's PC): the tutorial's lighting, tweakable, and its sky
**State:** written and run in Studio by the game-code chat; StyLua, selene and `rojo build` pass. **Not seen by eye:**
Studio's window wasn't being drawn, so it was checked by its numbers in play (every value on, no errors, the sky
shown). The note: [lighting](design/lighting.md).

- **New:** `Config.Look` (the numbers), `src/shared/Look.luau` (puts them on Lighting and two effects of our own),
  `src/client/Controllers/LookController.luau` (keeps them while playing; all on the player's own machine),
  `tools/studio/look_install.luau` (the same in Edit mode, plus LightingStyle Realistic, which a game script can't
  set), and 24 `Look` rows on the N panel. `Look.On` 0 shows Roblox's plain lighting to compare.
- **In the place (Studio-owned, not in the repo):** `ReplicatedStorage.Skies` with `1 Place` and `2 Anime Sky`
  (Creator Store asset 72835926026092, the Sky only), and Lighting set by the installer. **Hugo's place needs** the
  installer run once and a `Skies` folder, or it keeps its own sky and a Soft style with the rest of the look.
- **Left out on the user's word:** the tutorial's last step, a `Highlight` on the character (a black outline and a 20%
  black wash).
- `tools/studio/push_scripts.py` now also makes a script that isn't in the place yet.
- **This replaces** the agreement that the game code never sets Lighting (map-structure.md, "Still different", 1).


## 2026-11-11 · 8570-F43F (the user's PC): animation is tried in a preview page now, not in the game
**State:** no change to `src/` or to Studio. The user's word: two chats changing the game at once got confusing, so
until the other chat stops making changes, this chat (creatures and animation) stays out of `src/` and out of Studio.

- **The Swim Lab:** a private page, <https://claude.ai/artifact/PxpF8Mdhxbh5mrcE21GXQE>, that plays any of the 82
  creatures in 3D from their exports with the same steps as `AnimController`'s layers. Five feel sets (keys only, the
  first slice as built, lively, heavy, arcade), four ride patterns (rail, undulate, surge and glide, weave, or by body
  type), a rider, a small herd, and buttons to turn, land, crash and buck. Every number is a slider.
- **What is only in the page, not in the game:** the ride patterns other than rail, the beat multiplier, the bank by
  body type and the herd's weave. The first slice of this morning is still in `src/` as it was.
- **Next:** the user picks a feel from the page; its numbers then go into `Config.Animation` and `Shared/RideStyles`
  in one go, when the other chat is no longer editing.

## 2026-11-11 · 8570-F43F (the user's PC): the Oxygen numbers are seconds on a fish now
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not played, not
type-checked.** By the tuning chat, on the user's answer of 2026-11-11 ([Decisions](Decisions.md), top row). Studio's
sandbox starts with Endless air on, so nothing is felt until that is switched off. The note:
[progression](design/progression.md).

- **A landing refills the whole meter:** `Oxygen.Refill` 0.25 to 1. Every fish starts full, as the reference's ring
  is the time left on this dino. Seconds on a fish = max Oxygen / (`ZoneDrain` x `RarityDrain`).
- **`Oxygen.KeepUp` 6 to 2:** it now means the seconds on a fish that count as enough, so the HUD's "needs" and a
  fish's tag show the Oxygen for 2 seconds on it.
- **`ZoneDrain`:** 1, 4, 14, 48, 160, 500, 1,500, 4,500, 13,000, 36,000 to 40, 160, 480, 2,000, 6,000, 24,000,
  60,000, 240,000, 1,000,000, 4,000,000. The starting 100 lasts 2.5 seconds on a Shallows Common; each land takes 2.5
  to 4 times the land before.
- **`RarityDrain`:** 1, 1.15, 1.3, 1.45, 1.6, 1.75, 1.9 to 1, 1.25, 2.5, 4.5, 15, 50, 150. Gentle to Epic, steep from
  Legendary; Rare to Legendary follow the reference's required stamina in one zone.
- **What that makes:** a new player has 2.5 s on a Shallows Common, 2 on an Uncommon, 1 on a Rare, and is thrown off
  an Epic or a Legendary at once. A dive is about 15 seconds (played: 15.6 s, 1,141 studs): the Shallows, five
  fish long, ending on the first fish of the Coral Reef. (This entry first said 40 seconds, from a model whose
  rider hopped faster than a player can; corrected the same day.) To try a deeper land set Workspace's `TestMaxOxygen`: 500 for the Coral Reef, 3,000 for the Kelp Forest,
  12,500 for the Shipwrecks.
- **On the N panel:** the `ZoneDrain` rows' steps fit the new sizes; `KeepUp` steps by 0.25.
- **Not changed:** the speeds (proposed in the note: 54, 58, 62, 67, 74, 82, 90, on the `TierSpeed` rows), the
  shares by rarity, and everything in the hop.
- **The model:** `python tools/balance/model.py` reads `Config.RarityDrain` and prints seconds on a fish by land and
  rarity; `--max 3000` does it for a trained player.

## 2026-11-11 · 8570-F43F (the user's PC): the first slice of the animation study is built, not played
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not played and not
type-checked** (no luau-lsp here, and Studio was not connected): expect numbers to tune and possibly bugs. The study:
[animation study](design/animation-study.md). Files: `src/client/Controllers/AnimController.luau`, new
`src/shared/RideStyles.luau`, a new `Config.Animation` group, 21 rows on the N panel. No server change, no upload.
`RideController` is not touched.

- **Everything is seen only.** Each layer turns or shifts joints of the fish, never its Root, so the Saddle, the lock,
  the pull-in and the server's checks are as they were. Every layer has a row that turns it off at 0.
- **Effort** (`Effort`, `EffortAccel`, `EffortBeat`, `LandEffort`): the swing and the beat rise when a fish speeds up or
  is landed on, and ease when it coasts.
- **The turn layer** (`Turn`, `TurnLead`, `TurnBend`, `TurnMax`, `TurnTotal`, `WildBank`): the tail joints trail a turn
  and come round late; the head leads (most creatures' first part is the head, so the whole body is turned a little
  ahead instead); wild fish roll into bends. The chains are found from each creature's `Parts`: checked by script on
  the 33 creatures in the game (the Anglerfish's rod and the octopus's arm chain are picked up too, harmlessly).
- **The body layer by style** (`Body`; nine styles in `Shared/RideStyles`, all 82 creatures assigned): a heave, a nod,
  a sway and a rock each beat, as one shift of the whole body about the Root. `Cadence` 1 sets the beat's rate by
  style (a turtle strokes at 0.6 of what its length gives, a jetter at 0.45).
- **The landing** (`LandDip`, `LandNod`, `LandDipTime`): the fish sinks under the rider and springs back, a small fish
  further. It is seen only, not the real dip in `drive` the study proposed, to stay out of `RideController`.
- **The rider goes with the body** (`RiderFollow`): the same shift is put on the rider's Root joint, so they ride the
  heave, the dip and the buck. The seat part's own keyed swing (the Basilosaurus's back under you) is NOT followed yet.
- **The brace** (`Brace`): arms up and knees folded for a moment at a landing.
- **A jaw** hangs nearly shut and opens now and then (`Jaw`), instead of chomping every beat.
- **A crash** makes your own fish rear and shake (`CrashFlinch`).
- **Fixed on the way:** the buck was multiplied onto the first joint's last value, which piled up on creatures whose
  first part has no keys (Cuttlefish, Octopus, Kraken, Anomalocaris, Elasmosaurus). The joint is now written afresh.
- **To judge:** the list at the end of section 5 of the study. Set a row to 0 and back to see what its layer adds. Count
  hops landed out of ten with the layers on and off: it should not change.
- **Not done from the slice:** the buck's numbers and the swim's base rate are still literals in `AnimController`.

## 2026-11-11 · 8570-F43F (the user's PC): the tuning chat's first turn: a balance model, the progression note, panel rows
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not played, not
type-checked. No tuning number changed:** every speed, share and Oxygen number is as it was.

- **The model:** `python tools/balance/model.py` reads Config, the creature files and the map's path, and prints, land
  by land, the length, the seconds to cross, the Oxygen needed, the fish by rarity and the creatures. `--sim 8` plays
  dives through the herd's stocking rules. `--set Oxygen.TierDrain=1` tries a number without touching the game.
- **The note:** [progression](design/progression.md): the tables, what is off with a proposed value for each, what
  isn't built, and six questions for the user. All of it is proposed.
- **The three findings:** a new player's dive is 75 seconds and ends at the third land's door, with no way yet to grow
  max Oxygen; a rarer fish costs almost nothing more, so nothing is out of reach to chase; and hopping without
  stopping makes every land 20 times cheaper in Oxygen.
- **In `src/`:** `Config.TierSpeed` and ten names for `Config.ZoneMix`'s rows (both only so the panel can reach those
  numbers), five lines in `Config.refresh` so a changed speed reaches fish already swimming, and rows on the N panel:
  the speed of each rarity, `Oxygen.StartMax`, and each land's shares by rarity.
- **Not live yet:** `Oxygen.StartMax` from the panel doesn't reach a player already in the game (use Workspace's
  `TestMaxOxygen`). The fix is in the game-code chat's files; it is in [Sessions](Sessions.md), Notes.

## 2026-11-11 · 8570-F43F (the user's PC): the creature import is prepared, nothing uploaded
**State:** written, synced by the Obsidian Git plugin. No upload, no change to `src/` or to the place.

- **The plan and the steps:** [creature import](design/creature-import.md). With no picks made: 49 new uploads, 32
  uploads again (the too-dark ones), the Reef Shark as it is.
- **The user picks by hand** which creatures go in, on a picker page (every creature's picture, a tick each). The picks
  land in `tools/creatures/picks.json`; `python tools/creatures/plan_import.py` turns them into
  `tools/creatures/import_plan.json`. Both files are new; `collect.py`, `install.py` and `assets.json` are untouched.
- **For the chat doing speed, rarity, sizes and spawns:** a creature in `leftOut` of the plan is not coming; the variants
  and the Secrets have no spawn rule yet.

## 2026-11-11 · 8570-F43F (the user's PC): the game on grey-box 9, the view faces the water, and the tuning chat's first turn
**State:** written and run in Studio by Claude (StyLua, selene and `rojo build` pass). Not committed by hand. **Studio
was restarted, so the Rojo plugin is not connected:** the changed scripts were put into the place directly, and the
user needs to press Connect in the Rojo plugin again (the server still runs on port 34872).

- **Grey-box 9 (the map chat: 8-stud squares, a 480 by 256 hub, a rounded mouth 248 wide at the lane's start):** the
  game runs on it. The floor survey is within 3 studs at all 2,941 places checked; 302 obstacles read. Riding at full
  speed in open water (52 to 54 on an Uncommon); of four hops in the Coral Reef three landed. Hands off with the real
  rules on 100 Oxygen, a fish went straight down the first land: across the Shallows in 20 seconds with one crash, and
  down to 31 Oxygen 28 seconds in, 480 studs into the Coral Reef (four crashes by then, 3% each).
- **Fixed: a new player started with their back to the water.** On the dock Roblox's own camera kept the direction it
  had before the server stood the character on the dock's spawn, so the view looked at the hub and the character faced
  the camera; a fish mounted like that swam back at the hub, because the movement follows the view. The server now
  publishes the dock spawn (`Dock` attribute on Remotes) and `RideController.faceWater` brings the view round behind
  the character every time it is put on the dock (a spawn, and the return from a dive). Seen in play: the view looks
  down the lane at the start.
- **`Oxygen.DockRadius` 120 to 165** for the new hub: the spawn is 104 studs behind the start and the mouth is 248
  wide, so 165 covers the mouth's corners and the first 60 studs of water in the middle.
- **The tuning chat's first turn, checked** ([progression](design/progression.md), `tools/balance/model.py`): its code
  is rows on the N panel and what carries them (`Config.TierSpeed`, ten names for `Config.ZoneMix`'s rows, five lines
  in `Config.refresh`). In play: `TierSpeed.Common` set to 70 moved the wild Commons to 59 or 60 at once (0.85 of 70).
  No tuning number changed. Its six questions wait for the user.
- **`Oxygen.StartMax` is live on the panel** (the tuning chat's ask): `RideService.readMax`, called by
  `SandboxService` when that row changes. Seen: 500 and back to 100 showed on the player at once.
- **Not measured:** a whole first dive with hops (the model says 75 seconds, ending just inside the Kelp Forest). It
  needs steering through the bends, which the connector can't do: for the user's own play, with "No fail" and
  "Endless air" off.

## 2026-11-11 · 8570-F43F (the user's PC): the hop matched to the reference, and the movement follows the camera
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not played, and not
type-checked** (no luau-lsp on this PC): expect numbers to tune and possibly bugs. The user's brief after playing
Movement v3.1: match the reference's hop one to one for now, and make the movement follow the camera. Files:
`RideController`, `JumpController`, `Config` (Ride, Jump, Camera), `SandboxController`.

- **This turns four of Hugo's answers of 2026-11-11 back**, on the user's word; each is one number, so either way can
  be played from the N panel. The rows are in [Decisions](Decisions.md). For the two of you to settle.
- **The movement follows the camera** (`Ride.CameraSteer` 1, new `RideController.steer`): the fish, the hop and the
  float come round to where the view looks, at `SteerEase` 6 and never faster than `SteerRate` 140 degrees a second.
  A and D still turn the view, so they steer as before; now a drag, a stick, and the mouse in the hop steer too. The
  bank follows the real turn. `CameraSteer` 0: only A and D steer (Movement v3.1).
- **The pull-in starts by itself** (`Jump.AutoGrab` 2): when the glide ends the locked fish pulls you in, and with none
  locked then, the first one locked in the drop does. A press still grabs sooner. The reference: the pull-in begins
  about 1.7 s after the press. `FloatTime` 1.4 to 1.3 so ours does too (0.4 + 1.3). `AutoGrab` 0: press only.
- **You hang with the herd in the glide** (`Jump.AirShare` 0.85, new): the glide's speed is 0.85 of the ridden speed
  of the fish you left (the reference: 46 against 54), 38 from floating (`FreeAirSpeed`). It was 54 for every fish, so
  you flew past the fish beside you. The drop slows by the same share as before. `AirShare` 0: `AirSpeed` 54 again.
- **The view tilts down in the hop again** (`Camera.AirRest` 1; the reference's camera lifts to look down from
  behind), until you move it, and now comes back up to the riding view at the landing if you never touched it. With
  the lock aimed by the view this matters: at the riding tilt of -12 the aim meets the herd about 100 studs ahead, so
  far fish took the lock; at -30 it meets it about 45 studs ahead.
- **Not changed:** the pop (0.4 s, 20 studs: the user's own height of 2026-11-10; the reference's is about half as
  high in 0.3 s), the launch (1.6 times for 0.75 s), the window (3.0 s), the pull-in's curve and speed, the landing's
  camera, the lock's 130-stud reach, the server.
- **To judge in play:** after a landing the fish turns to where you look, so landing while looking across the lane
  swings it that way; whether 38 to 45 in the glide feels slow again (Hugo found it so: raise `AirShare`); whether a
  pull-in from 100 studs or more by itself looks wrong (the reference's are 15 to 22 m: lower `GrabRange`).

## 2026-11-11 · 8570-F43F (the user's PC): a steadier lock-on, after the user played Movement v3.1
**State:** written, synced by the Obsidian Git plugin. StyLua, selene and `rojo build` pass. **Not played:** the
numbers are a first guess for the user to judge. Files: `src/client/Lib/Lock.luau`, `Config.Lock`, two rows on the N panel.

- **What the user said:** the lock is better than before, but it switches onto too many fish, they are too close
  together and it is hard to pick one; the reference feels more automatic and closer to what you mean.
- **`Lock.EdgeAim` 1 (new):** "off the aim" is now measured from the fish's nearest edge, in degrees as a share of half
  the `Cone`. It was measured from the fish's middle as a share of that fish's own allowance, which is wide for a near
  fish, so near fish off to the side scored well and kept taking the lock. Now the fish nearest the middle of the view
  wins, and a fish the aim passes through scores 0. `EdgeAim` 0 gives the old score back.
- **`Lock.SwitchTime` 0.15 (new):** a better fish must stay the better one this long before it takes the lock, so a
  fish crossing the view for a moment doesn't. 0 is as before.
- **Stickier:** `Sticky` 0.2 to 0.35 (with `EdgeAim`, 7 degrees of aim), `MinHold` 0.3 to 0.45, `KeepCone` 1.4 to 1.6.
- **To get Hugo's lock back exactly:** `EdgeAim` 0, `SwitchTime` 0, `Sticky` 0.2, `MinHold` 0.3, `KeepCone` 1.4.
- **Still to come, the user's order:** speed and camera shake, then optimising, then bugs and the parts that aren't
  movement, then optimising again.

## 2026-11-11 · 8570-F43F (the user's PC): every roster creature has a model; Studio here now runs Hugo's movement
**State:** pushed by hand (`13de842`). Nothing uploaded to Roblox.

- **Creatures:** the last 18 (the eight variants and the ten Secrets) are built, pass the gate and are exported, so all
  81 creatures of [the roster](design/roster.md) have a model: 82 in [the creature queue](design/creature-queue.md) with
  the Bobbit Worm. All but the first 14 are first drafts seen only on batch sheets. The user's word: these are what the
  game uses for now; polish, more creatures and the texture pass come later.
- **Not in the game:** 49 of the 82 were never uploaded, and 32 of the 33 uploaded ones are still the dark versions.
  Uploads are permanent and wait for the user's word.
- **Movement v3.1, the feel pass and the missed-hop fix are in the place on this PC.** Checked in Studio: all 27 scripts
  under `src/` are the same length in the place as in the checkout, `PropService`, `Lock` and `Spring` included. The
  merge kept this PC's map numbers (`Spawn.MaxTotal` 800, `BandMax` 200, `Ride.LaneMargin` -3, `Oxygen.DockRadius`
  120, `Dock.WalkSpeed` 28). StyLua, selene and `rojo build` pass on the merged code.
- **The place has what the new code looks for:** `Workspace.ClaudeBlockout.Lane.Props` (1,974 children) and
  `FallenPartsDestroyHeight` -20,000.
- **Not done:** nobody has played Hugo's movement on this PC's ten-land map. His tests were on a three-land place.

## 2026-11-11 · Ivy (Codex, Hugo's PC): unattended feel-pass check; missed-hop message fixed
**State:** two Studio playtests through studio-runner, then stopped to leave Studio idle. All 27 runtime scripts
matched the checkout before testing and again after the fix. StyLua, selene and `rojo build` pass. No ride/jump/camera
or server mechanics changes: the partner's rework stays untouched. Full check: [playtest record](playtests/2026-11-11-away.md).

- **Tested:** reset onto a fish; visible locked-fish dashed ring (lock sampled at 128.9 studs); pop/glide/drop;
  two grabs/landings (about 0.65 s pull-in, landing camera roll); no Oxygen drain in the hop and refill from 88.2 to
  100 at landing; prop collision and rebuild; missed-hop drown; actual Oxygen depletion, throw-off and dock recovery.
  Crash-free intervals gave about 4/s in Coral Reef and 14/s in Kelp Forest on a Common. This open place has three
  zone markers, not the ten-land map mentioned in Sessions. No map rebuild was done.
- **Fixed:** missed hops said OUT OF AIR with 99/100 Oxygen. `HudController` and `DeathController` now use the existing
  `DeathQuick` flag to show MISSED THE FISH for a miss; actual depletion still says OUT OF AIR. Both warning and fade
  checked in a fresh playtest, and the dock recovery still works.
- **Evidence:** `/home/hugo/Pictures/ride-a-fish/away-2026-11-11/`, screenshots plus two telemetry/output logs. Prop
  before/after pictures use temporary three-box fixtures hit through the real ridden-fish collision path; all three
  returned exactly home and solid. Fixtures and driver disappeared when Play stopped.
- **Delivery blocked:** every `discord_deliver` attempt returned "no Discord thread" for this mission; no screenshots
  were posted to Discord. Shared in NULLROOM with `share_file`; the boss/reviewer can forward them to the intended thread.
- **Still observed:** asset-type warning for `rbxassetid://203785492` (not in src); LaneSurvey's one missing and one
  inaccurate floor sample. A speed-check warning during the deliberate inter-zone teleport is a test artifact.
- **Human hand-play still needed:** free-camera comfort, aiming/steering and exact range boundary, gamepad/mobile,
  lag and two-player grabs. Scripts establish behavior, not feel. The known breakable-floor and wanted-speed HUD
  observations remain unchanged.

## 2026-11-11 · void (Hugo's PC): Feel pass after Hugo played v3.1: faster air, a free camera, a longer hook, the ring back, a landing shake
**State:** written, not committed by hand (the Obsidian Git plugin syncs it with Movement v3 and v3.1 below). StyLua,
selene and `rojo build` pass. Played in Studio by script through the runner (the same driver as the entry below, no
keys and no mouse): the numbers below are the game's own. **How it feels is still Hugo's to judge**, most of all the
camera, which a script can't move. Hugo's five points are in [Decisions](Decisions.md). Files: `src/shared/Config.luau`,
`JumpController`, `RideController`, `SandboxController`. Pictures (Hugo's PC, not in the repo):
`~/Pictures/ride-a-fish/feel-pass-2026-11-11/`.

- **Faster air** (`Config.Jump`): `AirSpeed` 38 to 54, `DropSpeed` 30 to 42, `Launch` 1.4 to 1.6, `FreeLaunch` 55 to
  78. The pull-in: `GrabSpeed` 55 to 95, `ReelMax` 0.8 to 0.7. The window, the heights and the drop are unchanged
  (3.0 s, 20 up, 12 down). Seen: off a Common at 45 the pop is 72 st/s, the glide 54, and a 3 s hop covers about 150
  to 200 studs (it was about 110); you now leave the fish beside you behind, so the fish you grab is one ahead.
- **The camera is yours** (`RideController`, `Config.Camera`): the settle behind a new fish is gone
  (`Switch.CameraSettle` deleted), and so is the hop's tilt to 30 degrees down and its swing behind you (`AirRest` 1
  gives the tilt back). The view still turns with A and D. Left alone for `LookBack` (4 s, was 1.2) it drifts back
  behind you at `Recentre` 1.2 (was 3); `AutoRecentre` 0: never. A hop and a landing count as touching it. New: a
  gamepad's right stick looks round (`StickSensitivity`); there was no stick look at all. Seen: the view's tilt stayed
  at -12 through every hop; after a landing the view held for 4 s, then came round over about 2 s.
- **The hook: 130 studs** (`Jump.GrabRange`, was 85). `Lock.DistanceWeight` 0.35 to 0.2 so a far fish you aim at still
  beats a nearer one off to the side. `Net.RangeSlack` 1.1 to 1.2: at the new air speed the server refused a grab at
  exactly 130 studs ("Denied Grab Range") with 1.1; with 1.2 grabs at 130 land. Seen: locks at 95 to 130 studs
  without touching the view, pull-ins of 0.70 to 0.77 s from 80 to 130 studs.
- **The partner's ring is back, on the locked fish** (`JumpController`, `Jump.Ring...`): the 16 yellow neon dashes of
  2026-11-10 (`git show e72fbe4:src/client/Controllers/JumpController.luau`, `placeRing`), which lay flat under the
  rider at radius 20, now lie round the locked fish at radius 15 (wider for a fish longer than that). Added so it reads
  on a fish 130 studs off: it is tipped a third of the way toward the camera (`RingFace`; 0 is flat as it was), the
  dashes thicken with distance (`RingGrow`), they turn slowly (`RingSpin`; 0 is still as it was), and the ring glides
  from one locked fish to the next. Fainter while you still ride. The fish's own glow stays but fainter (`FlyGlow` 0.6,
  `PreviewGlow` 0.85). The HUD's square bracket on the fish is still there (`HudController`, not touched): with the
  ring it may be one mark too many.
- **The landing shakes the camera** (`RideController.shake`, `Jump.LandShake...`): thrown about 0.9 studs with 2.2
  degrees of roll, 16 times a second, gone in 0.38 s, on top of the dip (`LandKick`) and the view's snap. Scaled by
  the pull-in's speed (distance over time): 0.8 times at 40 st/s, 1.3 times at 140. Seen: the camera rolled 0.9 to
  2.8 degrees at the landings measured.
- **All of it is on the N panel.** New rows: Jump `LandShake`, `LandShakeTime`, `LandShakeRate`, `LandShakeRoll`,
  `LandShakeAt`, `LandShakeBySpeed`, `RingRadius`, `RingGrow`, `RingFollow`, `RingSpin`, `RingFace`, `RingPreview`,
  `FlyGlow`; Camera `AutoRecentre`, `AirRest`, `StickSensitivity`. Gone: Switch `CameraSettle`.
- **To judge in play:** with nothing bringing the view round, you can land on a fish while looking across it and ride
  that way for 4 s unless you drag the view (on a fish the mouse looks only with the right button held). If that is
  worse than the pull was, lower `Camera.LookBack`. At 54 st/s the hop outruns the herd (38), so there are stretches
  of "FIND A FISH" with nothing locked until a fish ahead comes into the aim.
- **Not updated:** [riding feel](design/riding-feel.md) and [sandbox](sandbox.md) still give the old numbers and the
  old camera (not this task's files).

## 2026-11-11 · void (Hugo's PC): Movement v3.1 played by script on grey-box 5; one fix (the land between two lands)
**State:** one file changed (`src/shared/Zones.luau`), not committed by hand. StyLua, selene and `rojo build` pass.
Played in Studio through the new runner (`~/Projects/studio-runner/`, Hugo's PC only), with a temporary script calling
the game's own `Actions.jump`, the sandbox remote and `RideController.moveVector` (steering): no keys, no mouse, so
the feel is still unjudged. Pictures: `~/Projects/sharedDH-local/shots/` (Hugo's PC, not in the repo).

- **Seen working, with the server's own numbers:** R onto a fish; the hop (pop, glide, drop; 3.0 s); the lock and a
  grab (the pull-in took 0.87 s, landed, refill); a miss with No fail off (the 2.8 s drown, then the dock); a wall
  crash square on (speed to 0.45, 10 Oxygen of 100) and none while sliding along it for 7 s; props knocked loose (3%
  each time, 1 to 15 boxes) and home again about 9 s later; the drain by land (1, 4.6 on an Uncommon in the Reef,
  16 in the Kelp Forest); a hop at 5 Oxygen taken, no drain in the window, +25 on landing; riding dry: thrown off,
  the 5.5 s drown, the dock.
- **Fixed: `Zones.locate` found no land between two lands** (grey-box 5's zone boxes don't meet end to end: s 1100 to
  1330 and 3540 to 3770), so the server drained at the Shallows' rate there and the HUD lost the land's name. It now
  gives the nearer land; before the first land it is still none (the dock).
- **Not exercised:** aiming the lock with the mouse, a press with nothing locked, a refused grab, two players, lands 4
  to 10 (the map is built to s 4500: `R` past that puts you at the lane's end; the deep drain was tried by setting
  `ZoneDrain.3` to 160 with `TestMaxOxygen` 3840).
- **For the map chat:** `path.json`'s Lands start the Coral Reef at s 1000 and the Kelp Forest at 3500; the game's
  zones change at 1340 and 3770. `floor_tiles_*` and `stones_*` are in `Lane.Props`, so a fish knocks floor tiles
  loose.
- **Seen, not changed:** following the lane's middle a fish hits small props (sea grass, stones) every 2 or 3 s, 3%
  each: in the Shallows that costs more than the drain. The HUD's speed is the wanted speed (32 st/s shown with the
  nose held against a wall). A missed hop's drown says OUT OF AIR with the meter full. Swimming through a big coral
  puts the camera inside its boxes for a moment. Roblox's chat window covers the sandbox's top-left lines.

## 2026-11-11 · void (Hugo's PC): Movement v3.1: the hop is back, Oxygen by land, crashes, props that break
**State:** written, not committed by hand (the Obsidian Git plugin will sync it, together with Movement v3 below, which
was never committed on its own). StyLua, selene and `rojo build` pass; luau-lsp's type check finds nothing new.
**Nobody has played it, Claude included:** Studio's connector was being replaced. Expect numbers to tune and possibly
bugs, most of all in what needs the map (crashes, props). Hugo's answers of 2026-11-11 are in
[Decisions](Decisions.md); the model, the numbers and what to play: [riding feel](design/riding-feel.md), "Movement
v3.1"; two pictures: `docs/attachments/hop-arc.png`, `stamina-drain.png`.

- **The partner's hop is back** (`JumpController`): the pop (0.4 s, 20 studs up, 1.4 times your speed), the glide
  (1.4 s at the herd's pace) and the drop (the rest of the window: slower, sinking), with the pull-in and landing
  camera as they were. Movement v3's "no hop, slow down and sink" is gone, with its numbers (`SinkSpeed`, `SinkRamp`,
  `Drag`). `Config.herdTop` presses the herd down in the shallows again.
- **Kept from Movement v3:** the lock-on, A and D only, the spring camera, the window on the HUD (now the whole hop:
  `Jump.Window` 3.0, the same in every land), the server's "Grab". **Not back from 2026-11-10:** the ring under you,
  the flight making for a fish by itself, the fish and the hop turning with the camera, W and S, the landing without
  a press (`Jump.AutoGrab` 1 gives that last one back). **For the two of you:** these are Hugo's answers; the
  2026-11-10 rows they replace are named in the new Decisions rows, not edited.
- **The swim:** a pose for the pop (arms ahead), the swim strokes in the glide, longer strokes and a harder kick in
  the drop (`AnimController`, from `State.JumpPhase`).
- **Oxygen is the stamina, and it is the progression** (`RideService`, `Config.ZoneDrain`): what a ridden fish takes a
  second goes by the land you are in (1, 4, 14, 48, 160...), times 15% for each rarity above Common. It was by the
  fish's home land and rarity (`Required / Seconds`; `Tier.Seconds` and `FishType.Drain` are gone, `Required` is now
  worked out from the drain). A hop is never refused for Oxygen and costs none. The HUD shows the drain a second and
  what a land needs.
- **Crashes** (`Config.Crash`): a ridden fish run square into something solid loses speed (the client, told by the
  server: `Net.Ride` "Crashed") and a tenth of max Oxygen (the server), never the last of it. Never a death.
- **Props break** (new `src/server/Services/PropService.luau`, `Config.Props`): the boxes of
  `Workspace.ClaudeBlockout.Lane.Props` are knocked loose by a fish and tweened home after 8 s, all on the server. A
  ridden fish swims through them (`Course.begin(true)`); wild fish only when inside a big thing's circle. Players'
  characters are in a "Riders" collision group that doesn't collide with "Props".
- **The sandbox panel** has every new number, and one row a land for `ZoneDrain`; [the sandbox note](sandbox.md) is
  brought up to date (it still described the first jump's numbers).
- **To check by feel:** the six points at the end of "Movement v3.1" in [riding feel](design/riding-feel.md). Turn
  "No fail" and "Endless air" off for the real rules.
- **Open:** training max Oxygen isn't built, so the third land can't be kept up in without `TestMaxOxygen`; whether
  only big creatures break props (`Props.MinLength`, 0 now); map-method.md still says props break "on the player's
  own screen only" (the map chat's note: it is the server now); the server's crash check is a ray along the nose, so a
  fish swung side-on into a wall isn't counted.

## 2026-11-11 · void (Hugo's PC): Movement v3 on top of JumpController, not played yet
**State:** written, not committed by hand (the Obsidian Git plugin will sync it). StyLua, selene and `rojo build` pass.
**Nobody has played it, Claude included:** Studio was open but its MCP server did not answer, so there was no playtest.
Expect numbers that need tuning and possibly bugs. Hugo's brief of 2026-11-11; a Codex draft finished and reviewed by
Claude. The model, every number and what to check: [riding feel](design/riding-feel.md), "Movement v3".

- **This changes how fish to fish plays,** and overrides several of 2026-11-10's rows in [Decisions](Decisions.md)
  (the pop, glide and drop; the fish turning with the camera; the hands-off landing; grabbing without looking). Those
  rows are **not** edited: for Hugo and his partner to settle. The partner's `JumpController` is still the base: its
  pull-in curve, landing camera, glow, trail dots, `Course`, `LaneSurvey` and the sandbox are kept. Nothing deleted
  came back (no Grapple or Dash controller).
- **Leaving a fish** (Space): no hop. You keep going forward, slow in the water from the speed you rode at to 24 studs
  a second, and sink (5 studs a second, easing in). That opens the window: `Jump.Window`, 3.0 s, shown as a bar and
  seconds under a reticle in the middle of the screen, red and pulsing for the last 0.8 s. Out of time with no fish:
  the short drown (in the sandbox with No fail on: you float).
- **Steering:** always forward; only A and D steer, at one rate (`Ride.YawRate` 95) on a fish, in the swim and
  floating. W, S and the mouse no longer steer or change speed; a ridden fish keeps the herd's height by itself.
- **The lock-on** (new `src/client/Lib/Lock.luau`, `Config.Lock`): a cone along where the camera looks, wider for near
  fish; scored by angle and distance; nothing past `Jump.GrabRange` (85); sticky so it doesn't flicker; the locked
  fish keeps the yellow glow and gets a bracket on the screen. It shows faintly while you still ride. Space again, a
  left click, E or gamepad X grabs the locked fish; with none locked the reticle flashes red. In the swim the mouse
  aims with no button held.
- **The camera** (new `src/client/Lib/Spring.luau`): where it looks from, its turn, its zoom and its field of view each
  go through a critically damped spring, so riding, the swim, the pull-in and the landing run into each other. The
  pull-in now eases into its arrival; the landing's snap, jolt, burst and glow fade are as before.
- **Server** (`RideService`): new actions "Grab" (checks the fish is free, in range, not behind something solid, and
  keeps it for the player) and "CancelGrab"; "Land" is only taken for the fish that was granted; its own clock ends a
  window or a pull-in that the client never finishes.
- **What Claude changed in the Codex draft:** `Lock.LeftPenalty` 0 to 0.5 (the fish you just left sits in the middle of
  the view and took nearly every lock); the server's range check allows `Net.RangeSlack` (1.1) over the 85 for lag, and
  no longer refuses a grab for coming early; every number of Jump, Lock, Ride, Camera and AimHud is on the sandbox
  panel (N); the trail's timing reads Config live.
- **For Hugo to check by feel** (Play in Studio; N, then turn "No fail" off to judge the real window):
  1. Is 3.0 s enough to find and grab a fish, and short enough to press? (`Jump.Window`, 2.5 to 3.5.)
  2. The slow-down and the sinking: too floaty, too fast? (`Jump.Drag`, `AirSpeed`, `SinkSpeed`, `SinkRamp`.)
  3. Do you get the fish you look at? Aim between two fish, then at each; aim at a far one past a near one.
     (`Lock.Cone`, `AimRadius`, `DistanceWeight`, `Sticky`, `LeftPenalty`.)
  4. A and D on a fish and in the swim: the same feel? Is 95 degrees a second right?
  5. The camera through a whole chain (ride, leave, pull, land, ride): any snap, lag or wobble? (`Camera.FocusTime`,
     `TurnTime`, `ZoomTime`.) Does the landing still hit?
- **Not done:** [the sandbox note](sandbox.md) still describes the old jump's numbers and switches (not this
  session's file); two players going for one fish and bad lag are untested; phones aim by dragging, untried.

## 2026-11-10 · 8570-F43F (the user's PC): fish to fish is now the reference's jump
**State:** built and run in Studio by Claude (pressing Space through the connector): floating onto a fish, riding, a
jump onto the next fish, the early drop, and a miss into the drown. StyLua and selene pass. **No person has judged the
feel yet.** The user decided this with void's owner: [Decisions](Decisions.md), 2026-11-10.

- **Gone:** the corkscrew dash, the hook window (slow motion, reticle, rope) and the eaten death.
  `DashController`, `GrappleController` and `Lib/Eater` are deleted; E, F and Q no longer do anything.
- **New:** `src/client/Controllers/JumpController.luau` and `Config.Jump`. Space throws you into a flight you steer, a
  dashed yellow ring lies in the water under you, the fish inside it glows, and you land on it. How it works and what
  differs from the reference: [riding feel](design/riding-feel.md).
- **Server** (`RideService`): states are now Dock, Free, Riding, Jumping, Drowning. Remote actions are "Jump", "Land"
  and "Miss".
- **Fish are twice as dense** (`Config.Spawn.PerThousand` 24), so a jump has a fish within its flight. To tune.
- **Second pass the same day, after the user played it:** the flight is launch, float and drop (3.65 s), with a fast
  pull onto the glowing fish and a short drown when a drop finds nothing; a miss from floating drowns too. Wild fish
  now swim as a herd: all straight down the lane, at 0.85 of ridden speed (measured from the reference), in one layer
  16 to 30 studs above the floor, and a ridden fish follows that layer when W and S are let go.
- **Third pass, after the user played the second:** a ridden fish turns to where the camera looks (A and D turn the
  camera), and so does the flight; a second press with nothing in the ring grabs the best fish within 45 studs, the one
  you left included; a fish near by is grabbed in the drop without a press. Fixed: A and D did nothing on a fish (the
  player module gave no move vector), so `RideController.moveVector` now reads the keys as well.
- **The movement sandbox** ([how to use it](sandbox.md)): in Studio the game now starts with no fail and endless air,
  with R, V and N for a reset, a side view and a panel of every movement number. `Config.Sandbox.On = false` starts
  Studio with the real rules instead. A published game never has it.
- **The pull-in and the reach:** the pull onto the fish follows the reference's measured curve (`Jump.ReelCurve`, on a
  line from the hand); the grab reaches 85 studs whichever way you look, and 50 without a press in the drop.
- **The flight's shape and the landing's camera,** from a side-on recording: a 0.3 s pop then a flat glide; at the
  landing the view snaps 12 degrees wider and settles (`Jump.LandFov`), the camera is jolted (`Jump.LandKick`), and
  yellow dots trail the pull-in instead of the line.
- **Front targeting and height:** a jump makes for the nearest fish in front (`Jump.AheadCone`), never the one it left
  unless nothing else is in reach; it rises `Jump.Apex` above the fish in front; the herd swims lower (8 to 16 studs
  above the floor) to leave water to jump into.
- **Higher, and always underwater:** `Jump.Apex` 20; the flight stops `Jump.Ceiling` under the surface; in shallow water
  the herd is pressed down to leave the jump its room (`Config.herdTop`, `Spawn.HeightFloor`). The lagoon and the
  Shallows are 9 studs deeper for it (`LAGOON_Y` -39 in `tools/studio/claude_blockout.luau`; every later zone moves
  down with it), which gives the Shallows the whole 21-stud rise. The map in Studio was rebuilt from the script.
- **A critical pass of the riding code (2026-11-10):**
  - The "flown under the map" bug: fish are CanCollide false and the floor check was a ray from the fish itself, which
    sees nothing once it is inside a part. New `src/client/Lib/Course.luau` keeps the ridden fish (`clearVelocity`) and
    the flight (`clearMove`) in open water: rays from where we are (solid parts only), plus the lane's own floor and
    edge from the map's centreline, which the server now publishes to clients (the `LanePath` attribute on Remotes).
  - Air steering: A and D steer the flight; the camera no longer does (`Jump.CameraSteer`).
  - Taken out: the flight's ribbon and bubbles (`Fx.trail`), the launch ring, the launch's view widening
    (`State.FovKick`), the landing rattle (`State.shake`, `Burst.Kick`), the glide's bob, and the `Fx` "Jump" event.
  - Also: a pull-in is given up if its fish is put away or taken; no dividing by a sandbox number set to 0; the camera's
    and the fish's ray settings are made once, not every frame.
  - Run in Studio: a fish dived at the floor and steered into the lane's wall stayed in the water; three jumps landed.
- **A second, independent review of the same code (2026-11-10), and what was done with it:**
  - **The lane's floor was not the built floor.** The map's `Path` is the design's curve every 100 studs; the seabed
    is straight slabs. At the foot of every drop-off the two were 13 to 23 studs apart, so wild fish swam through the
    sand there. New `src/server/Lib/LaneSurvey.luau`: at startup the server drops a ray onto the seabed every 10 studs
    of the centreline and uses that as the lane (and publishes it to clients). After: within 3 studs at all but 13 of
    4,756 places checked along the centreline. Still seen: a fish near the lane's edge on a ramp in a bend can be up to
    7 studs into the sand (the lane is taken as flat from side to side; v4's slabs aren't quite).
  - **`Workspace.FallenPartsDestroyHeight` was -500 and the lane goes down to -1,622:** Roblox destroys fish and
    players below it. A game script can't change it; it is set to -20,000 in the open place by hand, the server now
    warns at startup when the lane goes below it, and the map script needs to set it.
  - Fixed: the descent is slowed before the floor instead of pushed back after it; a hitch can't carry a flight
    through a wall (frames over 0.05 s are flown as 0.05 s); the fish you left coasts in open water too; with no floor
    known a ridden fish levels out instead of nosing down; floating under the lane's floor is lifted back above it.
  - Fixed: the Oxygen refill is not given for landing back on the fish you left, nor for a landing sooner than a flight
    can be (hopping off and on the same fish refilled a quarter each time).
  - Fixed: a fish that reaches the client after the server's "mounted"; a jump the server took that the client isn't
    flying; a rider's fish left marked as taken after a respawn; three sandbox values that broke things at 0 or when
    crossed (`Ride.YawRate`, `Jump.GrabSpeed`, `Spawn.HeightMin` over `HeightMax`).
  - **Not done:** the landing's effect still makes new parts and a sound each landing (`Fx.landing`), and the poses
    build a table per player per frame (`AnimController`): performance only. The server still trusts where the client
    says it landed, within the flight's reach.
- **Grey-box 3 of the new map is in Studio (2026-11-10)** in place of blockout v4, loaded from
  `tools/studio/greybox/*.luau` (the map chat's; 4,905 parts, three lands, 4,500 studs). v4 comes back by running
  `tools/studio/claude_blockout.luau`. On it:
  - The game starts as it is: the lane's floor surveyed (over 3 studs off at 1 place of 566), fish spawn, running off
    the hub floor puts you in the water, a jump lands, a ridden fish stays in the water.
  - **The herd steers round the big obstacles** (`Zones.bigAssets`, `mindObstacles` in `FishService`, `Herd.Obstacle*`
    in Config): a fish that would pass too near one ahead moves its place across the lane, and one already inside the
    margin is pushed out. Measured: 0 wild fish inside an obstacle in 1,432 close passes (before: fish swam through).
  - `Oxygen.DockRadius` 520 to 300 for the new hub.
  - **Grey-box 4 since (the map chat's hub and texture pass, same lane):** the game runs on it; three jumps landed,
    the first from the start. `Oxygen.DockRadius` is 120 for the smaller hub (the spawn is 78 studs behind the start).
    Jumps took about 3.4 s against 2.2 on v4: the glide ended with no fish in front and the catch came in the drop.
  - **Grey-box 5 (a bigger hub, 436 by 202; the spawn 70 behind the start):** loaded, 7,198 parts. The game starts on
    it and a jump from the start landed. Seen once on that landing: the server's "fish moved too fast" warning
    (`checkSpeed`), not looked into.
  - **Hub walking speed 28** (`Config.Dock.WalkSpeed`, the user through the map chat; Roblox's own is 16): measured
    27.7 in play on grey-box 5.
  - **The ride's camera, floating and steering no longer start 10 seconds late.** `RideController.Start` waited up to
    10 s for Roblox's `PlayerModule` before binding its frame step, and in this Studio `PlayerScripts` has no
    `PlayerModule` at all. It is looked for on the side now. Fixed by reading the code; not timed in play.
- **Rojo is connected (2026-11-10):** `rojo serve` runs from this PC and the user connected the plugin, so `src/` syncs
  into Studio by itself. The push script is no longer used.
- **Modelled creatures, game side (2026-11-10), waiting on the upload:**
  - The user chose to upload the creature chat's 33 voxel creatures as meshes (one GLB each, vertex colours).
    **Nothing is uploaded:** Studio refuses until the user grants `asset:read` and `asset:write` under Assistant
    settings, MCP Permissions, and approves the folder `art/creatures`.
  - `tools/creatures/collect.py` writes `src/shared/Creatures/<Id>.json` from each export's `mesh.json`;
    `Shared.Creatures` reads them. `FishModel.fromRig` joins a model in `ReplicatedStorage.FishModels.<Id>` by them
    (a Motor6D `Rig_<part>` at each pivot); `AnimController` plays the keyed swim on those joints.
  - Tested on a block stand-in of the Reef Shark (`ReplicatedStorage.FishModels.ReefShark`, marked `StandIn`: one box
    a part): the tail sweeps 1.67 studs each way. Reef Sharks in the game are those grey blocks until the mesh is in.
  - **Uploaded 2026-11-10, on the user's word: all 33 creatures,** one GLB each as a Roblox Model asset through
    Studio's connector (Open Cloud; the user granted `asset:read`, `asset:write` and the folder). The ids are in
    `tools/creatures/assets.json`. All were approved by moderation.
  - `python tools/creatures/install.py <studio_id> [Id ...]` puts them in the place as
    `ReplicatedStorage.FishModels.<Id>`: it loads each asset, turns it half round (Roblox's GLB import turns a model
    180 degrees about up), flattens the importer's nested models, and makes the parts white SmoothPlastic so the vertex
    colours show. Part names, sizes and vertex colours came through the upload unchanged.
  - Each creature's rarity, land and size now come from its export (`Tier`, `Zone`, `Size` in
    `src/shared/Creatures/<Id>.json`; Config adds them to its fish table). Speed and Oxygen use follow the rarity, as
    for the placeholders. The six unmodelled placeholders are kept (Garibaldi, Leopard Shark, Great White for the Kelp
    Forest; Barracuda, Goliath Grouper).
  - **In play on grey-box 5:** 21 kinds spawn with their models (every creature of the Shallows and the Coral Reef,
    105 fish), swim with their keyed motion, and can be ridden (rode a Cuttlefish). The other 12 live in lands the
    map doesn't have yet, so they don't spawn. No script errors. Nobody has looked at them in play yet: Studio
    wasn't drawing for captures after the first ([the Reef Shark](attachments/creature-reefshark-in-studio.jpg)).
  - **The first uploads were too dark** (the export wrote vertex colours as linear light; Roblox shows them as
    stored). The creature chat fixed its exporter; the corrected Reef Shark was uploaded and checked against plain
    parts in the design's colours ([capture](attachments/creature-reefshark-colour-fix.jpg)) and is installed. The
    other 32 are re-exported and wait for the user's word to upload; the 33 dark assets are still in the inventory.
- **The friend's mechanics work is built on this repo's code (the user, 2026-11-11),** in his own Roblox file. Until it
  is pushed and merged the ride, jump and camera code here is left alone.
- **Grey-box 6 (2026-11-11, the map chat: every wall rebuilt as a 1-stud face with a hollow behind and grass on top):**
  the game runs on it at 59 frames a second in Studio on this PC (12,933 parts). One change was needed:
  `Ride.LaneMargin` 20 to -3. A ridden fish was allowed 20 studs past the lane's edge, which is now inside the hollow
  behind a wall face, and one got boxed in there under the grass. Now the fish and the flight stay 3 studs inside the
  edge; in the re-test it never passed the edge and stopped at the wall as it should.
- **Grey-box 7 (2026-11-11, the map chat: the lane itself changed: a straight first land, 120 to 515 wide, one smooth
  floor, a wall or rim on every edge with an unseen barrier behind):** the game runs on it with no code change.
  - The floor survey is within 0.1 stud of the built floor everywhere (985 places). 52 obstacles, read from the map.
  - The herd: 118 fish; a fish's nearest neighbour is 40 to 49 studs away on average, about the same in the narrow
    and the wide rooms.
  - Four jumps in a row landed, each with the whole 21-stud rise; they took 3.2 to 3.7 s (the catch came in the drop,
    as on grey-box 6). A ridden fish steered at a wall stopped 8 studs short of it and never passed the lane's edge.
  - The frame rate read 15 a second in this run; the run before (grey-box 6) read 59 and an earlier one 15 too, so it
    is probably Studio not being drawn, not the map. Not settled.
- **Grey-box 8 (2026-11-11, the map chat: all ten lands, 56,894 parts, the lane 30,000 studs long and up to 980
  wide, 2,225 deep):** the game runs on it after one change to the herd.
  - As loaded: the floor survey within 3.1 studs everywhere; fish in every land; 302 obstacles read from the map.
  - **Found:** the 480-fish limit (`Spawn.MaxTotal`) was used up by the deep lands, so the Shallows held 11 fish 90
    studs apart; and the herd spread over the whole width of the wide lands. Riding a fish in the Vents (the sandbox
    reset moved there), three jumps in a row found nothing to land on.
  - **Changed:** `Spawn.MaxTotal` 800, and the herd keeps to a band at most 200 studs wide down the lane's middle
    (`Spawn.BandMax`, `band()` in `FishService`). After: 741 fish, a fish's nearest neighbour 38 to 49 studs away in
    every land, and four jumps in a row landed in the Vents (2.6 to 3.0 s each).
  - **Not settled:** the frame rate. Every reading through the connector in this session was 15 a second, which looks
    like Studio's limit for a window that isn't in front; the one reading of 59 was on grey-box 6. Needs the user's
    own eyes on the ten-land map.
  - **Seen, for the friend's mechanics (the held code):** a player floating off a fish rises 6 studs a second with no
    limit below the surface, so in deep water they are out of a jump's reach of the herd within about 7 seconds.
  - **Seen, not solved:** the first jump from the start missed in one run (the herd swims off at the flight's own
    pace, so a diver starting from rest can't catch a fish ahead); a ridden fish left alone runs into a wall or an
    obstacle and stops, because the lane winds and the fish only turns with the camera; a jump's flight against the
    obstacles is the user's open decision.
- **Kept:** Oxygen, the throw-off and the drown, the speed-up on mount, the bubble burst, map v4.
- **The Studio place on this PC is not in the repo.** It was rebuilt in an unsaved place from `claude_blockout.luau`
  and `src/`; the user saves it locally.
- **Open:** the ring and landing effects for a floating fish, tuning the glow and outline, a revive after a miss, and a
  ridden fish left alone swimming out of the lane and up to the surface.

## 2026-11-10 · 8570-F43F (the user's PC): void's draft merged with the creature work of the 10th
**State:** merged and pushed by the Obsidian Git plugin. StyLua and selene pass and `rojo build` builds the place. **Still
no one has played it**: the playtest is the next thing.

- **What came in from this PC:** the Yellow Tang, Sea Turtle and Stingray built on one kit (`kit_common.py` under
  `fish_kit.py`, `shell_kit.py`, `disc_kit.py`), the voxel style test (`voxel_kit.py`, five creatures), the rarity look
  notes, and [Sessions](Sessions.md) (which Claude chat has which files in hand).
- **Three clashes, both sides kept:**
  - **Decisions:** both sets of rows are in. Note for the user: void's rows replace stamina with an **Oxygen** meter for
    riding and falling off with drowning or being eaten. They were written on void, so the user hasn't confirmed them here.
  - **The fish kit:** `fish_kit.py` had moved onto `kit_common.py` here while void added `--export` and new spec pieces
    (belly, coloured bars, fin tips, spikes, `viewScale`) to the old single file. The two don't merge line by line, so
    void's file is kept whole as `tools/blender/fish_kit_export.py`, and `art/creatures/build.py` now runs that one.
    `fish_kit.py` is this PC's version and has **no `--export` yet**.
  - **The Yellow Tang:** the folder holds the hand-built one (spec, renders, sheet). Void's placeholder spec, renders and
    sheet moved to `art/creatures/YellowTang/placeholder/`; its `YellowTang.obj` game mesh is unchanged.
- **Open:**
  - Move `--export` and void's spec pieces into the kit proper (`kit_common.py`), so the shell, disc and voxel creatures
    can export game meshes too, then delete `fish_kit_export.py`.
  - The playtest of the riding, the hook and map v4.

## 2026-11-10 · void (Hugo's PC): first playable draft and round 2, not playtested yet
**State:** the code builds and passes StyLua and selene, but **no one has played it in Studio yet**: Studio's MCP server
was off on void the whole time, so the playtests were ended without a run. Expect bugs and numbers that need tuning.

- **Riding** ([Riding feel](design/riding-feel.md), numbers in `src/shared/Config.luau`):
  - **Oxygen** drains while you ride, and the fish speeds up from idle.
  - **Out of Oxygen**, the fish throws you off and you drown (bubbles slow down and stop).
  - **The corkscrew dash** takes you fish to fish and refills Oxygen.
  - **Jumping off** opens a 2.5 s hook window (slow-mo, a reticle on the best fish, a rope, a smooth pull into the mount).
    Miss it and a big fish eats you.
  - **A bubble burst** on every landing.
  - **Fish** spread over the whole lane.
  - New files: `src/client/Controllers/DeathController.luau`, `src/client/Lib/Eater.luau`, `src/shared/Lane.luau`.
- **Map v4** ([Blockout](blockout.md), `tools/studio/claude_blockout.luau`):
  - A half-circle island with the flat side to the dive, so it's a short walk from spawn to the board.
  - Shops on the sides of a wider dock, and big plots/tanks.
  - A diagonal dive lane with a signature formation per zone.
  - Matching prop clusters along the sides, and a Subnautica-inspired look per zone.
  - About 6,900 parts. Props are part stand-ins tagged `PropName`, swapped for the Blender meshes once the meshes are
    uploaded (uploads need the user's OK).
- **Art:**
  - Placeholder fish built with the fish kit (Yellow Tang, Clownfish, Pufferfish, Reef Shark) as OBJ in `art/creatures/`.
  - A prop kit (`tools/blender/prop_kit.py`): rocks, corals, kelp, glow plants and clusters as FBX in `art/props/`, with
    `props.json` and contact sheets.
  - `fish_kit.py` gained `--export <mesh.obj>`.
- **Merged with the partner's work** (head and mouth, `--wire`, Yellow Tang, Sea Turtle, Stingray notes, workout 3): both
  sides kept. The one code conflict was `fish_kit.py`'s options (`--export` and `--wire`), and both are in.
- **To try it:** `rojo build -o ride-a-fish.rbxl` (or `rojo serve`; on void Rojo runs on port 34873), then run
  `tools/studio/claude_blockout.luau` in Studio to build the map. On void, the built place is
  `~/Documents/RideAFish/ride-a-fish-map.rbxl`.
- **Open:**
  - The playtest itself.
  - Importing the fish and prop meshes into Studio (an upload, so it needs the user's OK).
