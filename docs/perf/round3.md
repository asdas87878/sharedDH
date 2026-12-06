# Perf round 3: streaming, with the dive lane still visible from the lobby

Hugo (2026-12-06): stream the far map to save memory, but "I just want the player to still have a feel of how long the
dive lane is; it can fog out at the end but make sure it's visible from the lobby."

Before: `StreamingEnabled` off, every client loads the whole lane, 105,731 parts (benchmark-before, offender 6: the
lane out of the Workspace freed about 325 MB, GraphicsParts -159 MB).

**Status (2026-12-06, Wren, task s1): built and checked in Studio, NOT in the live place.** Streaming is a place switch,
`tools/perf/stream_map.luau` `apply` / `undo`. It was applied for the checks below and undone afterwards, so the cloud
place is exactly as published (v114). The code in `src/` does nothing while `StreamingEnabled` is off. To turn it on:
run `apply` in Edit, then save or publish (one step, see "Turning it on").

## The short of it

| | Streaming off (today) | Streaming on (1280 / 320) | Phone-size (320 / 320) |
|---|---|---|---|
| Map parts on the client, in the lobby | 106,658 | 6,391 | 3,328 |
| Map parts at mid-dive and the lane end | 106,197 / 106,790 | 15,078 / 15,332 | |
| GraphicsParts memory, start of a dive | 167 MB | 16 to 19 MB | 18 MB |
| GraphicsParts memory, lane end after a whole dive | 170 MB | 52 MB | 41 MB |
| Studio's memory, empty lobby (both runs) | 5,067 to 5,076 MB | 4,358 to 4,523 MB (about -600) | |
| Studio's memory, heavy lobby (136 tank fish) | 5,005 to 5,136 MB | 4,408 to 4,573 MB (about -550) | |
| The lobby still, from the dock down the lane | | the same as today | the same as today, see below |
| A whole dive (s 120 to 23,300) | 0 pops, 1 floor miss, 0 under | 0 pops, 1 floor miss, 0 under, 0 partial fish, 0 pauses | 40 to 44 "pops", all invisible barrier boxes, 72+ studs ahead; 0 misses, 0 under |
| Home to the dock after the dive | floor found | floor found | floor found |

The CPU cost of streaming needs care: see "Memory and CPU". The empty lobby is the same. The heavy lobby was 3 to 14 fps
lower in Studio's single process, in both streaming runs. The cause is not known.

Found on the way, not s1's: the cloud place has no `Workspace.FarView` (the later lands' silhouettes over the water,
which LookController looks for), so from the lobby the lane reads only as the canal to the fog's end, as before s1.

## What it is

| Piece | Where | What it does |
|---|---|---|
| The place switch | `tools/perf/stream_map.luau` (`MODE` status, apply, undo) | Turns `Workspace.StreamingEnabled` on with the radii. Makes Dock, Surface and Dive Persistent models. Groups the lane's loose parts into cell models with a far stand-in (`Model.LevelOfDetail` StreamingMesh). `undo` puts every piece back. |
| Streaming ahead | `src/server/Services/StreamService.luau`, `Config.Streaming.Ahead*` | Every 0.5 s, for anyone going 40+ studs/s, asks for the map 2.5 s ahead (`RequestStreamAroundAsync`). 115 to 156 asks per dive, 0 failed. |
| Whole creatures | `Lib/FishModel` finish, `Config.Streaming.Whole` | Every fish model is `Atomic`, so it never arrives a part at a time (0 partial fish in every dive). |
| The dock first | `src/client/Main.client.luau`, `Config.Streaming.DockWait` | In a streaming place the controllers start once the dock (Persistent) has arrived. |
| Chunks are not lane units | `Shared/Endless` (`Endless.Chunk`) | `Endless.folder` looks through a cell model, so the wall ride's sliver rule keeps working. `Endless.unit` skips one, so the Underworld's stretch and tail stay loose and are read as before. |
| The checks | `tools/perf/stream_dive.py`, `bench.py streamshots`, `bench.luau` `focus` | A whole dive, measured the same way with streaming on or off. The same-camera stills, with the player's streaming focused on the camera. |

What `apply` did to the place (2026-12-06):
- Dock (1,463 parts), Surface (52) and Dive (10) became Persistent models.
- 2,651 cell models: Ground 1,031, Walls 830, Seabed 508, Trim 282. Cells are 192 x 192 x 192 studs.
- 5,478 parts were left loose: the Underworld's stretch and tail.
- Barrier (1,699 invisible boxes) and Props (9,370 models, given LOD Disabled) were left as they were.

The whole place takes 3 seconds either way.

## The client reads of the map (step 1)

Every client script that reads the lane or map parts was read for "what if it isn't here yet":

| Reader | What it does | Under streaming |
|---|---|---|
| `Lib/Course` (floor and wall rays) | Rays, with the lane path's own floor (`laneFloor`) as the fallback. The filter is the Props and Surface folders. | Safe. `wallNormal` used the part's folder: fixed in `Endless.folder` to look through a cell model. |
| `PropController` | `GetPartBoundsInRadius` on the Props folder; a prop is `model.Parent == Props` | Safe: handles props arriving late. Props are left as direct children (not chunked). |
| FailController (1612, 1710), DiveController 2176, SubController 680, Lock, LessonPointer | Spatial queries or folder filters, or a look each second | Safe |
| `SubController.gateKelp` | Reads Dock.Gate | Safe: the Dock is Persistent |
| `EndlessController` | The Underworld's stretch and hold | Already streaming-aware |
| `LookController` | Watches FarView | FarView is not in the place now. It was Persistent when it was. |
| Keeper, SubStand | Look each second | Safe |
| Trailer controller and service | Already use `RequestStreamAroundAsync` | Safe |
| One-shot Dock readers: TankRide:457, Board:42, UpgradeSign:797, HubSigns:22, FusePanel:743, Trainer:100, Lesson:123, LessonBar:40, RiderGate:34, Stall:60 | Read the dock once at start | Covered by `Main` waiting for the Persistent dock |
| The water's `WaterLook` script (in Surface) | Waits for `WaterKit.Slab`, then makes the water's layers on the client | **Found in the dive:** streamed, the slab arrived only when the rider passed it, so the water's layers appeared late (9 "pops" at the rider). Fixed: Surface is Persistent. |
| Server: putTailAway, holdStretch, Stretch.make, RideService.boundary, LaneSurvey, Stream, PropService, SubService | The server has the whole map | Safe. Chunks are skipped as units. |

## Settings and why

- `StreamingTargetRadius` 1280. The hub's fog ends at about 1,100, and underwater the fog closes much sooner. Everything a
  player can see is inside the target on a desktop, so the stills match exactly.
- `StreamingMinRadius` 320. The client's floor and wall rays reach 260 to 300 (Lib/Course), so the ground under and
  around a rider is always there. It is also the radius a low-memory phone falls back to.
- `StreamOutBehavior` Opportunistic: nothing is dropped until memory is short, so a return to the dock is instant.
- `StreamingIntegrityMode` Disabled: a rider is never paused (0 pauses in every dive). `StreamService` asks ahead
  instead.
- `PredictiveStreamingMode` Enabled.
- The lane's cells use `LevelOfDetail` StreamingMesh: a coarse coloured stand-in shown past the radius. SLIM would look
  better but needs a place saved to Roblox and transcoded, and Team Create; left for later.
- Props: LOD Disabled, with their Models left whole (they are read by `model.Parent == Props`). No half-arrived prop was
  seen.

## Stills: today vs streaming

The same cameras (`bench.py streamshots`), with the player's streaming focused on the camera's eye. Top today, bottom
streaming. Files in `~/Pictures/Ride a Fish/perf/`:
- `round3-pair-lobby.png`: from the dock's gate down the lane. The same: the canal walls run off into the haze as
  today. (What the lobby shows of the lane is the canal above the water to the fog's end. The lane itself is under the
  water, as today.)
- `round3-pair-mid.png` (the Twilight) and `round3-pair-end.png` (the Underworld's last stretch): the same; only a news
  banner and a fish differ.
- `round3-pair-phone-lobby.png`: the lobby at the phone-size radius (320 / 320, a fresh join, 3,328 parts). The canal
  still reads to the haze. The farthest wall step on the left ends a little sooner: past 320 the walls are coarser
  stand-ins (or not there yet), but the canal's length still reads.

## The dive

`tools/perf/stream_dive.py`: EmberSerpent, mounted just past the gate with endless air and no fails, steered down the
lane's middle to s 23,300, then sent home. The test's steering sometimes jams the fish at a neck, with streaming off
too. When it is stuck for 6 s it is put on again 250 studs further on. There were 4 to 5 remounts per run, at different
places each run. The 4 s after a mount (a teleport) are not counted as pops.

| | Today | Streaming | Phone-size |
|---|---|---|---|
| Time, s 120 to the end | 127 s | 117 s | 76 s |
| Pops (map parts arriving within 250 studs, in front of the camera) | 0 | 0 | 40 to 44, all `Lane.Barrier` (Transparency 1), nearest 72 to 83 studs |
| Floor misses (no floor within 25 studs of the lane's floor, every 0.2 s) | 1 | 1 (s 21,157: a seabed dip 30 under, not a missing floor) | 0 |
| Under the floor | 0 | 0 | 0 |
| Fish without their PrimaryPart | 0 | 0 | 0 |
| Gameplay paused | 0 | 0 | 0 |
| Stream asks (failed) | | 156 (0) | 115 (0) |
| New warnings or errors | none | none | none (only the two known: AuraController's local pictures, one sky asset id) |

Logs: `work/stream_dive/today.log`, `stream.log`, `phone.log` (gitignored).

## Memory and CPU, before vs after

The bench, done as a short form of `suite`: an empty lobby, one pass of the stops, then the heavy lobby (136 tank fish),
one pass. Streaming was run twice, at the start and at the end. Results are in `tools/perf/results/r3-today`,
`r3-stream`, `r3-stream2`.

| Stop | Today: fps, 1% low, CPU ms, memory | Streaming run 1 | Streaming run 2 |
|---|---|---|---|
| Empty lobby | 60, 51, 18.3, 5,076 | 60, 51, 20.1, 4,393 | 60, 52, 17.8, 4,483 |
| Empty orbit | 60, 49, 17.7, 5,068 | 60, 46, 21.6, 4,523 | 60, 51, 17.6, 4,487 |
| Heavy lobby | 59.7, 44, 46.5, 5,005 | 52.6, 21, 52.9, 4,573 | 57.2, 43, 49.3, 4,408 |
| Heavy tanks | 59.9, 48, 43.3, 5,007 | 52.6, 31, 51.2, 4,446 | 56.9, 36, 45.3, 4,537 |
| Heavy hero | 59.7, 44, 43.5, 5,136 | 46.5, 8, 53.7, 4,449 | 54.2, 35, 48.8, 4,410 |
| Heavy orbit | 59.1, 42, 46.7, 5,010 | 49.5, 11, 55.1, 4,461 | 45.2, 24, 59.8, 4,540 |

- **Memory: about -550 to -650 MB** for the whole Studio process. That includes the server's copy, which streaming
  doesn't change, so it is all the client's. GraphicsParts fell from about 167 to 16 MB.
- **CPU: the same in the empty lobby, worse in the heavy lobby in Studio:** +3 to +13 ms of CPU, 3 to 14 fps lower,
  across both streaming runs.
  - The heavy lobby is CPU-bound on the tank fish, and Studio runs the server and the client in one process.
  - One possible cause, not measured: the server's streaming work for 136 moving models is counted here, and a player's
    machine never does it. The cause is not known.
  - The client side alone can't be read in Studio. It needs a live check: the same heavy lobby on a phone, streaming
    on vs off.
  - Until then, count this as a possible cost. If it is real on a device, the first thing to try is `Config.Streaming.Whole` 0 (tank
    fish not Atomic).

## Turning it on

1. In Edit, run `node ~/Projects/studio-runner/studio-run.mjs tools/perf/stream_map.luau MODE='"apply"'`. It checks itself:
   the report lists the Persistent folders, the cells and the workspace properties.
2. Sync `src/`, which has StreamService and the rest.
3. Save or publish.
4. To go back, run `MODE='"undo"'` and publish again.

A full map reload (`load_greybox.py`) rebuilds the dock as a Folder and the lane loose: run `apply` again after one.
`full_check` doesn't see `StreamingEnabled` or the Persistent models: read them with `MODE='"status"'`.

## Limits

- Everything was measured in a Studio playtest: one process, one player, a desktop. There was no live server and no
  real phone. The phone run is a stand-in: radius 320 / 320 on the desktop.
- Several players were not tried. Each one streams their own area, and the server's cost grows with them.
- The StreamingMesh stand-ins could not be seen on their own. On a desktop everything visible is inside the radius. At
  320 they are behind the haze. The phone lobby still is the evidence that the lane still reads.
- The dive's steering is the test's, not a player's. A neck jam is put right by a remount.
