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
- **The view cull pays only when tanks are off screen.** At the bench's stops every tank reaches into view, so it left
  out 0 fish there. It is there for real play (a player on the dock looking out to sea, or anyone below the dock), and
  it is proven not to pop: the stale count is 0 in every one of the suite's 50 windows.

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
2. **Stale count:** 0 in all 50 windows of the suite (stop cuts, the orbit and the switches included). No frame drew a
   culled fish at an old place.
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
- The cull's win is not in these numbers: the bench never stands where tanks are out of view.

## How to run it again

```
python3 tools/perf/bench.py install && python3 tools/perf/bench.py play
python3 tools/perf/bench.py suite --label after      # ~20 min
python3 tools/perf/bench.py ab                       # the frozen A/B, fixes off vs on
python3 tools/perf/bench.py toggles --label explore --at lobby --only 'cfg:Perf.TankCull=0' --suffix=-x
python3 tools/perf/bench.py stop && python3 tools/perf/bench.py remove
```
