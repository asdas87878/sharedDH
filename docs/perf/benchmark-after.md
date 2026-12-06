# Performance benchmark: AFTER (NULLROOM o1, 2026-12-06)

The second half of [benchmark-before.md](benchmark-before.md): the same bench (`tools/perf/bench.luau`, `bench.py suite`),
the same heavy lobby (136 tank fish, 12 ridden ring fish, the Rainbow hero with its aura), the same cameras, the same
Studio and quality level, run again after the fixes below. Hugo's rule was **no visible drop in quality**.

## The short answer

- **The fixes are in and they change nothing on screen.** A frozen A/B of the same frame with the fixes off and on
  differs no more than two shots with the fixes on both times (below).
- **They also change nothing measurable at the bench's cameras.** Every row is within the run-to-run noise
  (about ±1 ms CPU a frame, ±2 FPS on the 1 % low). The before list's offender #1, the tank fish, still costs about
  26 ms of CPU a frame (48.6 → 22.5 with them switched off, against 48.8 → 22.5 before).
- **Why:** the cost sits in the engine. It moves and solves about 4,566 jointed parts every frame, and that is the same
  however the Lua gets there. The split below pins it down. The only invisible lever left (moving the parts while the
  roots stay still) is worth at most about 5 ms. It needs every reader of a tank fish's place changed, and it is not
  built (see "Not done").
- **The view cull is the one real win, and it pays where players spend their time: on the dock looking out to sea.**
  It pays nothing at the bench's five stops, which all look at the tanks. With the tanks behind the camera (on the
  dock, looking out to sea), the heavy scene costs **26.5 → 18.8 ms CPU a frame (-29 %), main thread 9.7 → 6.1 ms
  (-37 %)**. It does not pop: on each cut from there back to the tanks, all 136 fish were caught up before the frame
  was drawn, with stale 0 (table below).

## What changed (each a switch in `Config.Perf`; 0 puts back exactly what was there)

| Switch | What it does | Files |
|---|---|---|
| `TankOnePass` 1 | A tank fish's lap is placed in the same pre-physics pass that turns its joints (`TankRideController`), not in a second loop on Heartbeat (`AquariumController`). One loop over the fish instead of two, and the lap sums written once (`Lib/TankLap`). | `TankRideController`, `AquariumController`, `Lib/TankLap` |
| `TankBulk` 1 | All the roots placed in one `workspace:BulkMoveTo` instead of a `CFrame` set each | `TankRideController` |
| `TankCull` 1 | A fish whose whole lap (a sphere round it) is out of the camera's view, widened by `CullMargin` (20°) on every side, is neither placed nor turned. Just before the frame is drawn (`BindToRenderStep`, after every camera script), any fish left out that the real camera now sees is put on its lap at once. In Studio a check counts any fish a frame drew stale (`stale`, must be 0). | `TankRideController`, `Lib/ViewCull` |

The look of a fish is untouched. The lap is the same sum on the same clock, and the joints get the same keyed swim.
Nothing about parts, meshes, lights, particles or the map changed. The hosted mesh ids are untouched, and the place
was not rebuilt from Rojo: the five changed scripts were pushed into the open place with `push_scripts.py`.

## Before and after (heavy lobby, median of 3 heavy passes)

The CPU numbers are Studio's own process: the editor, the server and the client together, with `/proc` sampled per
thread. The FPS cap is 60, so compare CPU, 1 % low and p99.

| Row | Before | After | Change |
|---|---|---|---|
| FPS (average) | 54.2 | 54.3 | +0.2 % |
| FPS 1 % low | 43.0 | 41.5 | -3.5 % (noise: 41.5-44.1 across the after windows) |
| p99 frame ms | 22.3 | 22.5 | +0.9 % |
| CPU ms a frame (all threads) | 47.3 | 47.8 | +1.0 % |
| main thread ms | 15.0 | 15.3 | +2.0 % |
| render thread ms | 2.0 | 2.0 | 0 % |
| worker threads ms | 28.0 | 28.0 | 0 % |
| GPU ms a frame / util | 7.1 / 38 % | 7.0 / 38 % | -1.4 % / 0 |
| Heartbeat time (client) | 5.0 ms | 0.74 ms | -85 % (the lap moved out of Heartbeat: see below) |
| Physics step time | 5.6 ms | 9.5 ms | +69 % (the same work now counted here) |
| Moving primitives | 4,566 | 4,568 | 0 % |
| Primitives | 115.9k | 115.9k | 0 % |
| Instances (`Stats.InstanceCount`) | 259.9k | 260.0k | 0 % |
| Lights on (census) | 11 | 11 | 0 % |
| Particle emitters on / particles a second | 214 / 3,784 | 217 / 3,795 | +1.4 % / +0.3 % (bench auras are rolled at random: aura effects 428 → 460) |
| Beams / trails on | 40 / 32 | 42 / 32 | +5 % / 0 |
| Workspace instances (census) | 180,658 | 180,682 | 0 % |
| Server Heartbeat | not measured | not measured | no server code changed; see Limits |
| Script % | not measurable here | not measurable here | see Limits |

All stops (heavy, median of 3):

| Stop | CPU ms before → after | main | 1 % low | p99 ms |
|---|---|---|---|---|
| lobby | 47.3 → 47.8 (+1 %) | 15.0 → 15.3 | 43.0 → 41.5 | 22.3 → 22.5 |
| tanks | 44.2 → 45.7 (+3 %) | 14.4 → 14.7 | 43.5 → 42.4 | 21.7 → 22.3 |
| hero | 45.7 → 46.0 (+1 %) | 15.1 → 15.3 | 43.8 → 43.6 | 21.9 → 22.2 |
| glow | 17.0 → 17.0 (0) | 5.3 → 5.4 | 50.5 → 52.1 | 18.4 → 18.3 |
| orbit | 49.1 → 49.2 (0) | 15.5 → 15.8 | 41.1 → 41.8 | 22.8 → 22.6 |

**Heartbeat and physics:** before, `AquariumController` moved 136 anchored roots after the physics step (Heartbeat),
so the engine's follow-up landed in Heartbeat time. Now they move before the step, so the same work shows in the
physics step instead. Heartbeat plus physics is 10.6 ms before and 10.2 ms after: no real saving, only moved.

### Memory by tag (client, lobby, heavy median of 3)

| Tag | Before MB | After MB | Change |
|---|---|---|---|
| Total | 5793 | 4952 | -14.5 %: **not this change** (the empty lobby fell the same, 5773 → 4856; a fresh Studio session) |
| Internal | 3373 | 3009 | -10.8 %: same, session (empty 3340 → 2993) |
| LuaHeap | 884 | 888 | +0.5 % (GC noise, ±40) |
| BaseParts | 563.0 | 562.8 | 0 % |
| Script | 287.7 | 286.2 | -0.5 % |
| GraphicsTexture | 232.0 | 230.6 | -0.6 % |
| GraphicsParts | 171.6 | 171.5 | 0 % |
| Instances | 120.3 | 120.4 | 0 % |
| Signals | 94.7 | 94.5 | 0 % |
| Gui | 67.2 | 65.9 | -2 % |
| GraphicsSpatialHash | 22.1 | 21.7 | -2 % |
| GraphicsParticles | 17.4 | 17.4 | 0 % |
| GraphicsMeshParts | 6.3 | 6.3 | 0 % |

As the before doc says, quote the steady tags. None moved, and none was expected to: nothing was added or taken away.

### Switches at the lobby, after (each switched off for 12 s)

| Switched off | CPU ms on → off | main | 1 % low |
|---|---|---|---|
| Tank fish | 48.6 → 22.5 | 15.5 → 7.8 | 44.1 → 52.3 |
| Ring fish + hero | 47.9 → 45.3 | 15.3 → 13.5 | 41.4 → 47.2 |
| Auras | 47.1 → 46.4 | 15.3 → 14.0 | 44.5 → 41.8 |
| Emitters | 48.0 → 45.6 | 15.7 → 13.4 | 41.7 → 42.0 |
| The lane | 48.9 → 45.1 | 16.0 → 14.8 | 42.0 → 44.4 |

The other rows (trails, beams, shadows, bloom, textures, and the glow stop's four) are still within noise, as before.
Full tables: `python3 tools/perf/bench.py report --label after`.

## The cull at work (cameras facing away from the tanks)

The bench's own stops all look at the tanks, so three more cameras were held near the dock and within the 450 studs
the tanks swim to. Each was held 3 s to settle, then measured for 8 s, with the cut to the `tanks` camera straight
after. Heavy scene, same session, once each (`bench.luau` stops with `at`; the first sequence is in
`tools/perf/results/after/cull-cut.json`):

| Camera (eye → target) | Fixes off: CPU ms (main) | Cull off, one-pass and bulk on | All on: CPU ms (main) | Change | Culled / caught / stale |
|---|---|---|---|---|---|
| awaySea, dock looking out to sea (3000,30,150 → 3000,20,700) | 26.5 (9.7) | 26.5 (9.6) | **18.8 (6.1)** | **-29 % (main -37 %)** | 89,896 fish-frames / 0 / 0 |
| cut back to `tanks` | 44.7 (14.6) | 45.2 (14.8) | 43.7 (14.5) | within noise | 136 / **136** / **0** |
| awayLane, mid-tanks looking along the lane (3000,15,-60 → 3000,15,600) | 33.0 (12.5) | 33.3 (12.7) | 35.9 (12.6) | within noise (+9 %, workers) | 11,101 / 653 / 0 |
| awayEast, mid-tanks looking east (3000,40,-110 → 3400,10,-110) | 42.3 (14.5) | 41.5 (14.1) | 42.7 (14.0) | within noise | 1,841 / 17 / 0 |

Only the first camera has the tanks wholly behind it; from among the tanks some lap is always in view, so little is
left out. Before, the joints of a fish behind the camera were already left still, but its root was still moved every
frame; now neither is. The first sequence (seen in `cull-cut.json`) also cut sea → tanks → lane → lobby → east →
tanks: every cut back was caught up (136, 534, 17, 3) with stale 0.

## Offenders #2-#4 (ridden fish, particle emitters, auras): measured, left as they are

The task's tools for these were culling effects off screen or far away, and capping particle Rate where copies
stack. Before building either, each was switched off with the tanks, ring and hero all behind the camera (`awaySea`,
dock looking out to sea), to see what is left to win once they're off screen. 12 s windows, the heavy scene, raw lines
in `tools/perf/results/after/toggles-awaySea.txt`:

| Switched off | CPU ms on → off | main ms | At the lobby, on screen (after suite) |
|---|---|---|---|
| Particle emitters (#3) | 18.9 → 18.2 (-0.7, noise) | 6.1 → 5.8 | 48.0 → 45.6 (-2.4) |
| Auras (#4) | 18.4 → 17.8 (-0.6, noise) | 6.0 → 5.4 | 47.1 → 46.4 (-0.7) |
| Ring fish + hero (#2) | 18.2 → 15.6 (**-2.6**) | 5.9 → 4.5 | 47.9 → 45.3 (-2.6) |

- **#3 emitters, off screen:** they cost nothing measurable. The engine already skips particles it doesn't draw, so
  turning them off out of view (or far away) wins nothing. **On screen** is where the ~2 ms is, and there every
  particle is seen: a Rate cap where many copies stack (the Gold/Rainbow sparkles in a full tank, `Variants.sparkle`,
  8-24 a second each) means fewer sparkles on screen. That is a visible drop, so it isn't built. It is a design call
  for Hugo: for example, a cap of N sparkling fish per tank, or a lower Rate per fish when a tank holds more than M.
- **#4 auras:** these already have distance culling. `AuraController` takes an aura out of the world past
  `Auras.DrawRange` and thins it past `FewFrom` (130 studs). Off screen they cost nothing measurable. On screen,
  cutting more would show.
- **#2 ridden fish:** their cost stays when they are off screen (-2.6 ms either way), because it isn't drawing. It is
  the playtest's **server** moving 12 unanchored rigs by physics, plus the replication, in the same Studio process. No
  client-side switch can remove that without changing how other players' fish move. On a live client only the
  receiving and drawing are left, and drawing already stops off screen. Not built. A server-side cut (e.g. ridden fish
  as anchored, script-moved models) would change how riding works and belongs to the riding code, not a perf pass.

## Getting on a tank fish (the mount), checked

`tools/studio/b4_tank_ride_check.py` was run with the new scripts and, for comparison, with the scripts from before
this work (`df28a93d`) pushed into the same place. Logs are in `tools/perf/results/after/b4/`.

- `run`: **same behaviour with both.** Looking at each of the six fish picks the right one with the ring on. Letting go
  early doesn't mount. Another player's tank is refused (`NotYours`). Too far shows no mark. The joints of every
  fish turn ("swim" and "swim ridden" lines).
- **A full hold mounts:** the fish leaves the tank (shown 6 → 5) and the player is moved out in front of it. In `out`'s
  second ask: tank 2 → 1, hands 0 → 1, `mounted: true`, riding the ReefShark on land.
- The check's own riding lines read `riding=false`, and `out` passes 5 of 22, **with the old scripts too.** The check
  dates from before `Config.TankRide.Direct = 1` (commit `e41dfef6`, "tank fish ridden on land"): a tank fish is now
  taken out and ridden on land, not ridden inside the tank, so its in-tank expectations no longer hold. The check
  needs updating for Direct mode. That belongs to whoever owns the tank ride, not to this task.
- Setting `Direct = 0` for one playtest through the runner did not take: the runner's server context loads its own
  copy of Config. So the in-tank ride (the ridden fish's joints turned by the new pass) was not played.

## Where the tank fish's 26 ms goes (the split the before doc asked for)

Each a 12 s switch at the heavy lobby (`tools/perf/results/explore/`):

| State | CPU ms a frame | main | workers | physics ms | File |
|---|---|---|---|---|---|
| All on | 46.9-48.0 | 15.1 | 27-28 | 9.1-9.8 | all |
| Roots still, joints turning (temporary switch, removed) | **41.9** | 13.9 | 23.6 | 5.2 | `toggles-lobby-holdroots.json` |
| Joints still, roots moving (`cfg:TankRide.Swim=0`) | 40.4 | 14.7 | 21.6 | 1.3 | `toggles-lobby-split.json` |
| Both still (`cfg:Aquarium.SeeFrom=0`) | 28.9-29.1 | 9.6 | 15.7 | 1.3-1.5 | both |
| Tank fish gone | 22.7 | 7.9 | 11.2 | 0.9 | `toggles-lobby-split.json` |

So: moving the roots costs about 5 ms, turning the joints about 6-7 ms, and both together about 18 ms, because each
moves all 4,566 parts. The 136 fish just being there costs about 6 ms. The Lua loops themselves are a small part:
one-pass, bulk and cull don't show, each within ±1 ms (`toggles-lobby-flags.json`).

**Tried and taken out: kinematic parts.** Anchor every part on the client and place each from the joint sums with one
`BulkMoveTo`, no joints solved. It came out **worse**: CPU 46.9 → 51.5 ms, 1 % low 42 → 34, physics 9.8 → 16.0 ms
(`toggles-lobby-kin.json`). Moving 4,566 anchored parts costs the engine more than solving their joints. Don't try it
again.

## Proof nothing looks different

1. **Frozen A/B** (`bench.py ab`): the tank clock is held, particles are paused and the ring and hero hidden. The same
   camera is shot with the three fixes off, then on, and the two are diffed pixel by pixel
   (`tools/perf/results/after/ab.json`):

   | Camera | Pixels > 8 off vs on | Same, on vs on (noise floor) | What differs |
   |---|---|---|---|
   | lobby | 45,677 of 3.59 M (1.3 %) | 47,652 | the dive strip's moving water texture only |
   | tanks | **0** | | nothing |
   | side (inside the tanks) | 3,369 (0.09 %) | 3,032 | one fish's jaw (its open-and-shut runs on its own clock) and one small white spot |

   The off/on differences are no bigger than the noise floor, and they sit where the scene moves by itself, never on
   a fish's place or pose. The diff pictures are `ab-*-diff.png`.
2. **Stale count:** a fish the cull left out that the real camera could see when a frame was drawn is counted (Studio
   only). It was 0 in all 50 windows of the suite, but there the cull left nothing out, so those windows prove nothing
   about the cull. The proof is the facing-away runs above: 103,000+ fish-frames left out, 1,000+ caught up on cuts,
   and stale 0 in every window.
3. **The stills** from the before doc's cameras: `after-lobby.png`, `after-tanks.png`, `after-rainbow.png`,
   `after-glow.png`, side by side with the before ones in `compare.png`. Same look, same aura, same glow. The fish sit
   elsewhere in the lobby and tanks shots only because they swim (a different moment); the frozen A/B above is the
   pixel-for-pixel proof, not this sheet. The before glow shot had a Secret news line up; the after one has none.

All in `/home/hugo/Pictures/Ride a Fish/perf/`.

## Not done (options for Hugo, none built)

| Option | What it would win | Why not now |
|---|---|---|
| **Roots still, lap folded into the root joints** | Up to ~5 ms CPU at the lobby (the "roots still" row) | Every reader of a tank fish's place would point at the still root: the aim ring's adornee (`markOn`), `lookedAt`, `TankPanel.nearestTankFish`, saddles, the mount handover. Each needs changing and checking, so it is its own task. |
| Swim far tank fish every 2nd or 3rd frame (as `AnimController` does for wild fish) | A share of the joint cost | Can be seen in motion, and the rule is no visible drop |
| `StreamingEnabled` | ~325 MB of client memory (before doc, offender 6) | Map work; the lane would stream in, and that can pop |
| CanTouch / CanQuery off on 74k static decorative parts | Broadphase and memory, unmeasured | Map parts belong to the map owner; a wrong one breaks props or the herd's map read |
| Rate cap on stacked sparkles (offender #3) | Up to ~2 ms on screen | Fewer sparkles can be seen; see "Offenders #2-#4" |
| Ridden fish as script-moved models (offender #2) | ~2.6 ms, mostly the server's | Changes how riding works; riding code, not a perf pass |
| Fewer or smaller tank fish (`ShowMost`, size in tank) | The biggest lever (the 26 ms) | Changes what the player sees: a design call |

## Limits (read before quoting)

- Everything in [benchmark-before.md](benchmark-before.md)'s limits holds: one process, the 60 cap, QualityLevel1 only,
  no engine breakdown.
- **Memory totals** are from a fresh Studio session, about 900 MB lower than the before run in the empty scene too. Only
  the per-tag change between empty and heavy, or the steady tags, compare.
- **Server Heartbeat and script %:** no server script changed, so the server's share is the same by construction. It
  was not measured on its own: in a Studio playtest the server shares the process, `Stats.PerformanceStats` reads 0 in
  a playtest's server, and a game script can't read script activity % (`ScriptProfilerService` needs plugin rights,
  the MicroProfiler key presses).
- The cull's win is not in the suite's numbers (the bench never stands where tanks are out of view). It is in "The cull
  at work", from single 8 s windows.
- **Server Heartbeat:** the before doc has no server number, so there is no % change to give. No server code changed.
- Getting on a tank fish: see "Getting on a tank fish (the mount), checked". The land ride (Direct 1, what ships)
  works the same as before. The in-tank ride (Direct 0) was not played.

## How to run it again

```
python3 tools/perf/bench.py install && python3 tools/perf/bench.py play
python3 tools/perf/bench.py suite --label after      # ~20 min
python3 tools/perf/bench.py ab                       # the frozen A/B, fixes off vs on
python3 tools/perf/bench.py toggles --label explore --at lobby --only 'cfg:Perf.TankCull=0' --suffix=-x
python3 tools/perf/bench.py stop && python3 tools/perf/bench.py remove
```
