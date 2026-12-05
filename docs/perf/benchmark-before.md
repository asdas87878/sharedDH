# Benchmark: before (2026-12-05)

The BEFORE numbers for the "Ride a Fish performance" mission: a heavy lobby (many big Rainbow and Gold fish with auras,
trails and sparkles) measured in a Studio playtest of the **published cloud place**, with the same scene, cameras and
switches that the AFTER run will use. The bench and how to run it: [tools/perf/README.md](../../tools/perf/README.md).
Raw numbers: `tools/perf/results/before/*.json`.

## In short

- **The heavy lobby costs CPU, not GPU.** Studio's CPU time a frame goes from 17.8 ms (empty lobby) to 47.3 ms (heavy
  lobby), and FPS drops from the 60 cap to 54 (1% low 51 → 43, p99 frame 18.4 → 22.3 ms). The GPU stays flat at 38-39 %.
- **Nearly 90 % of that is the tank fish** (26.3 of the 29.5 ms added). Hiding the 136 tank fish takes CPU from 48.8 to 22.5 ms a frame and the 1% low
  from 38 to 52 FPS. The engine's physics step goes from 0.7 ms to 5.6 ms and moving parts from 325 to 4,566 when the
  tanks are full and in view.
- **The VFX are a small share:** auras about 1.5 ms of main thread, particle emitters about 1.9 ms, trails and beams
  nothing measurable.
- **The glowing blocks cost nothing measurable** at Hugo's quality level under the 60 FPS cap: hiding them, or turning
  them from Neon into plastic, changed nothing (5.5 ms main, 39 % GPU either way). They are all 2,000+ studs from the dock,
  in the lane.
- **Memory:** the heavy scene adds little that this bench can see: parts +24 MB, engine internal +33, textures +12,
  graphics parts +7, signals +5, particles +2 (medians of three passes). Total and Lua heap swing by ±130 MB between
  identical windows (garbage collection), so they can't show it. The lane, loaded on every client because streaming is
  off, holds at least 325 MB: taking it out of the Workspace freed 159 MB of render geometry and 145 MB of engine memory.

## Method

| | |
|---|---|
| Place | The cloud place (universe 10778557502, start place 94178868733665), opened in Studio from the cloud: PlaceVersion 72, the latest cloud save, which may be newer than the build players have. Not saved, not published. |
| Studio | Roblox Studio on Hugo's Linux PC under Vinegar (Wine + DXVK), NVIDIA GPU |
| Run | Studio solo Play: the editor, the server and the client in one process |
| Frame cap | 60 FPS, from Hugo's Vinegar FFlag `DFIntTaskSchedulerTargetFps = 60` (left as it is) |
| Quality | Hugo's saved graphics quality, `QualityLevel1` (read back, never set from a script) |
| Viewport | 3023 x 1186 |
| Windows | 5 s to settle, then 30 s sampled at each camera stop. Three passes of the heavy scene (the median is given), one of the empty lobby. Switches: 3 s to settle, 12 s on, 3 s, 12 s off. |
| Client numbers | Each frame's `dt` (FPS, 1% low = mean FPS of the slowest 1 % of frames, p99), `Stats:GetMemoryUsageMbForTag` for every tag, instance, primitive, moving and contact counts, Heartbeat and physics ms |
| CPU and GPU | Sampled from Linux and matched to each window by wall clock: Studio's CPU per thread group from `/proc` (`main` = the engine's main thread, `render` = DXVK, `workers` = RBX Worker threads: physics, parallel work and render prep) and `nvidia-smi` (GPU %, at the cap roughly GPU ms a frame) |

### The heavy scene (`tools/perf/bench.luau`)

- **Tanks:** all 8 plots full, 17 shown fish each (`Config.Aquarium.Show`), **136 fish**, built the way
  `AquariumService.show` builds them, so the game's own `AquariumController` swims them. They are the 14 biggest kinds in
  Huge, Giant, Colossal and Big, Rainbow and Gold alternating.
- **The ring:** 12 Huge, Giant and Colossal fish ridden in a 75-stud ring round the dock, moved by their own Swim and
  Turn movers from the server, wakes and all. Each carries a rider stand-in with a tier 9-12 aura, drawn by the game's
  own `AuraController`.
- **The hero:** a Rainbow Huge Molten Megalodon held still beside the dock with a tier 12 aura.
- **The glow blocks:** the map's own `Glow` Neon parts in the lane.

In all: 4,207 bench parts (about 28 a fish), 275 particle emitters (214 on, 3,784 particles/s), 32 trails, 40 beams,
428 aura effect instances, 13 aura rigs.

### The cameras

| Stop | Camera (eye → target) | Shows |
|---|---|---|
| lobby | (3000, 70, 40) → (3000, 5, -130) | The dock from above the gate |
| tanks | (3000, 24, -130) → (3000, 8, -192) | The four south tanks, close |
| hero | (3045, 40, -30) → (2950, 20, -100) | The hero fish and its aura |
| glow | (2700, -840, 13150) → (2900, -920, 13450) | The densest glow in the lane |
| orbit | A lap of radius 120, 45 up, round (3000, 0, -110), during the sample | Moving camera |

## Results by stop

Median of 3 heavy passes; the empty lobby once. CPU columns are Studio's CPU ms a frame (all threads; `main`, `render`
and `workers` are parts of it).

| Stop | Scene | FPS | 1% low | p99 frame ms | CPU ms/frame | main | render | workers | GPU % | Lua heap MB | Client mem MB |
|---|---|---|---|---|---|---|---|---|---|---|---|
| lobby | empty | 60.0 | 51.1 | 18.4 | 17.8 | 5.8 | 1.5 | 8.5 | 39 | 906 | 5773 |
| lobby | **heavy** | **54.2** | **43.0** | **22.3** | **47.3** | 15.0 | 2.0 | 28.0 | 38 | 884 | 5793 |
| tanks | empty | 60.0 | 50.3 | 18.4 | 15.5 | 5.1 | 1.3 | 7.2 | 39 | 906 | 5779 |
| tanks | **heavy** | **55.5** | **43.5** | **21.7** | **44.2** | 14.4 | 1.6 | 26.0 | 38 | 889 | 5793 |
| hero | empty | 60.0 | 49.9 | 18.3 | 16.4 | 5.5 | 1.4 | 7.5 | 39 | 910 | 5779 |
| hero | **heavy** | **54.0** | **43.8** | **21.9** | **45.7** | 15.1 | 1.9 | 26.3 | 38 | 894 | 5794 |
| glow | empty | 60.0 | 51.7 | 18.0 | 14.0 | 4.4 | 1.2 | 6.7 | 39 | 913 | 5778 |
| glow | **heavy** | **60.0** | **50.5** | **18.4** | **17.0** | 5.3 | 1.2 | 8.6 | 39 | 902 | 5791 |
| orbit | empty | 60.0 | 50.1 | 18.3 | 17.0 | 5.7 | 1.5 | 8.0 | 39 | 915 | 5779 |
| orbit | **heavy** | **52.7** | **41.1** | **22.8** | **49.1** | 15.5 | 1.9 | 29.3 | 38 | 909 | 5798 |

Engine numbers at the lobby, empty → heavy:

| | Empty | Heavy |
|---|---|---|
| Heartbeat time | 0.52 ms | 5.0 ms |
| Physics step time | 0.68 ms | 5.6 ms |
| Moving primitives | 325 | 4,566 |
| Primitives | 111.6k | 115.9k |
| Instances (`Stats.InstanceCount`) | 250k | 260k |
| Instances in the client's Workspace | 171k | 181k |
| Contacts | 2 | 2 |

At the `glow` stop, far from the dock, the heavy scene costs almost nothing (moving primitives 569, physics 1.3 ms): the
tank fish are only swum within `Config.Aquarium.SeeFrom` (450 studs) of the camera.

## Memory by tag (client, lobby stop)

Heavy is the median of the three heavy passes, with their range; empty is one pass.

| Tag | Empty MB | Heavy MB (median) | Heavy range | Change |
|---|---|---|---|---|
| Total | 5773 | 5793 | 5793-5890 | +20 (noise, see below) |
| Internal | 3340 | 3373 | 3373-3375 | +33 |
| LuaHeap | 906 | 884 | 871-924 | -22 (noise) |
| BaseParts | 540 | 563 | 563-564 | +24 |
| Script | 288 | 288 | 288 | 0 |
| GraphicsTexture | 220 | 232 | 229-232 | +12 |
| GraphicsParts | 165 | 172 | 172 | +7 |
| Instances | 118 | 120 | 120 | +2.5 |
| Signals | 90 | 95 | 95 | +5 |
| Gui | 71 | 67 | 62-71 | -4 |
| GraphicsSpatialHash | 22 | 22 | 22 | 0 |
| GraphicsParticles | 15.5 | 17.4 | 17.4-17.5 | +2 |
| Sounds | 7 | 7 | 7-7.5 | 0 |
| Animation | 7.5 | 7.5 | 7.5 | 0 |
| GraphicsMeshParts | 5.8 | 6.3 | 6.3-6.5 | +0.5 |

- **Total and LuaHeap are noisy:** across all 15 heavy windows Total reads 5790-5921 MB and LuaHeap 871-948 MB, in
  jumps, as the Lua garbage collector runs. Quote the steady tags (BaseParts, GraphicsParts, GraphicsTexture,
  GraphicsParticles, Signals, Internal) for before and after.
- **The lane:** switched out of the Workspace (the lane switch, below), within 30 s: GraphicsParts 173 → 14 MB,
  Internal 3401 → 3257, Signals 96 → 80, GraphicsSpatialHash 23 → 15, Total 5662 → 5336 (-325 MB). The switch keeps the
  lane's instances alive for its undo (BaseParts only 563 → 557), so streaming it out would free more than this.
- A Studio playtest is one process, so these totals include the editor and the server (Studio's RSS ≈ 5.8 GB). Read
  the change, not the totals. A phone client holds much less than this.

## What the place holds (Edit census, `tools/perf/census.luau`)

| | Count |
|---|---|
| Workspace instances | 169,402 |
| Parts / MeshParts | 105,731 / 81 (all anchored) |
| CanCollide / CanTouch on | 74,692 / 74,692 |
| CastShadow on | 82,516 (GlobalShadows is off) |
| Texture instances | 54,002 |
| Neon parts / Neon area | 9,661 / 1.37 million stud² |
| Lights | 3 PointLights (no shadows) |
| Emitters, trails, beams | 0 (all made at runtime) |
| Models | 9,496 |
| StreamingEnabled | **false**: the whole map is loaded on every client |

| Folder | Parts | Neon | Note |
|---|---|---|---|
| Lane.Props | 54,795 | 6,210 | 2,388 collidable decorative parts |
| Lane.Seabed | 16,137 | | |
| Lane.Ground | 13,584 | | |
| Lane.Walls | 10,679 | | |
| Lane.Trim | 4,658 | 2,186 | |
| Lane.Set | 2,352 | 1,254 (921k stud², the biggest glow area) | |
| Lane.Barrier | 2,081 | | all collidable decor |
| Dock (the lobby) | 1,463 | 11 | 3 lights |

All 9,650 Glow parts are in the lane, 2,000+ studs from the dock. Within 250 studs of the dock there are 1,928 parts and
11 Neon parts.

## Attribution: switches at the lobby (heavy scene)

Each thing switched off on the client for 12 s, compared with the 12 s before it. A single on/off pair is noisy by
about ±0.5 ms on `main`.

| Switched off | 1% low FPS | p99 ms | CPU ms/frame | main ms | GPU % | Other |
|---|---|---|---|---|---|---|
| **Tank fish** (136) | 38.0 → **52.1** | 23.4 → 18.2 | 48.8 → **22.5** | 15.8 → **8.0** | 38 → 39 | workers 28.5 → 10.9 ms |
| Ring fish + hero (13) | 39.9 → 46.5 | 22.7 → 20.6 | 48.0 → 45.2 | 15.4 → 13.6 | 38 → 39 | |
| Auras (run 1 / run 2) | 41.3 → 44.6 / 44.5 → 43.3 | 23.8 → 21.3 / 22.0 → 21.3 | 47.9 → 46.4 / 47.8 → 45.3 | 15.5 → 14.0 / 14.7 → 13.2 | 38 | Lua heap -17 MB (run 1) |
| Particle emitters | 43.6 → 43.8 | 21.8 → 21.3 | 47.2 → 45.2 | 14.9 → 13.0 | 38 | |
| Trails | 45.7 → 43.5 | 21.2 → 21.4 | 46.5 → 48.3 | 14.9 → 14.8 | 38 | nothing measurable |
| Beams | 39.8 → 43.8 | 21.7 → 22.3 | 47.6 → 47.4 | 15.1 → 14.7 | 38 | within noise |
| Fish CastShadow | 41.8 → 43.2 | 23.5 → 22.4 | 48.2 → 48.7 | 15.6 → 15.4 | 38 | nothing |
| GlobalShadows | 42.1 → 42.0 | 23.2 → 23.0 | 48.9 → 49.1 | 15.5 → 15.7 | 38 | nothing (already off live) |
| Bloom and colour effects | 42.9 → 42.4 | 23.0 → 23.1 | 48.8 → 48.5 | 15.7 → 15.6 | 38 | nothing |
| Textures (54k made clear) | 42.9 → 41.4 | 22.5 → 23.2 | 48.5 → 48.4 | 15.5 → 15.8 | 38 | nothing |
| The whole lane (as if streamed out) | 42.2 → 42.8 | 22.9 → 22.6 | 48.6 → 46.8 | 15.9 → 14.9 | 38 → 36 | client memory 5662 → 5336 MB (**-326 MB**) |

The emitters, trails and beams rows are from a second run (`toggles-lobby-2.json`). In the first run
(`toggles-lobby.json`) the switch itself rescanned 260k instances every half second, which made its own OFF windows
stutter (1% low 9 FPS); those three rows of the first run are invalid. The switch was fixed and the three re-run.

## Attribution: the glow blocks (glow stop, heavy scene)

| Switched off | 1% low FPS | p99 ms | CPU ms/frame | main ms | GPU % |
|---|---|---|---|---|---|
| Glow parts hidden | 51.8 → 51.5 | 18.0 → 18.4 | 17.2 → 17.0 | 5.5 → 5.6 | 39 → 39 |
| Glow Neon → SmoothPlastic | 53.1 → 52.8 | 18.1 → 18.1 | 17.2 → 17.2 | 5.6 → 5.5 | 39 → 39 |
| Bloom and colour effects | 52.2 → 52.8 | 18.3 → 18.3 | 17.3 → 17.1 | 5.7 → 5.4 | 39 → 39 |
| Textures | 50.7 → 51.1 | 18.5 → 18.4 | 17.3 → 17.1 | 5.6 → 5.5 | 39 → 39 |

The glow blocks are not a measurable cost here. They may still cost something on a weak phone GPU or at a higher
quality level (where Neon glows), which this PC under the 60 cap at QualityLevel1 can't show.

## The top 10 offenders

| # | What | Evidence | Cost (heavy lobby) |
|---|---|---|---|
| 1 | **Tank fish swum every frame.** 136 shown fish, each a ~28-part rig on Motor6Ds round an anchored root that `AquariumController` moves every Heartbeat for every fish within 450 studs; `AnimController` turns every joint too. | Tank fish off: CPU 48.8 → 22.5 ms, main 15.8 → 8.0, workers 28.5 → 10.9, 1% low 38 → 52. Moving primitives 325 → 4,566, physics step 0.7 → 5.6 ms. Far from the dock (glow stop) the cost vanishes. | **~26 ms CPU a frame, ~8 ms of it on the main thread** |
| 2 | **Ridden fish** (12 in the ring + the hero): unanchored rigs moved by server physics and replicated, with wakes. | Ring off: main 15.4 → 13.6 ms, 1% low 39.9 → 46.5, p99 22.7 → 20.6 | ~2-3 ms CPU, ~1.8 ms main |
| 3 | **Particle emitters**: 214 on, 3,784 particles/s (aura particles and the Rainbow/Gold sparkles), from 11 and 12/s in the empty lobby. | Emitters off: main 14.9 → 13.0 ms, CPU 47.2 → 45.2 | ~2 ms CPU |
| 4 | **Auras** (`AuraController`, 428 effect instances on 13 rigs) | Auras off: main -1.5 ms in both runs, CPU -1.5 to -2.5 ms; overlaps with #3 (auras own some emitters) | ~1.5 ms main |
| 5 | **Tank fish shown at full size** (`ShowMost` 1000): a Colossal fish is ~190 studs in a 57-stud tank. | Seen in the stills (`before-tanks.png`, `before-lobby.png`); bigger fish mean more parts on screen and in the spatial hash | Part of #1 and of the GPU's load |
| 6 | **StreamingEnabled off:** every client loads the whole lane, 100k+ parts. | Lane out of the Workspace: GraphicsParts -159 MB, Internal -145 MB, Signals -16 MB, main -1 ms, GPU 38 → 36 %. The instances stayed alive, so BaseParts (~540 MB in this process, nearly all lane) is on top. | **325 MB RAM or more** |
| 7 | **74,692 collidable, touchable static parts**, 4,469 of them decoration in the lane | Census; cost is in the physics broadphase and memory (BaseParts 540 MB in this process) | Not separately measured |
| 8 | **54,002 Texture instances** | Census; made clear: no frame cost seen | No frame cost seen; memory not measured (making them clear frees none) |
| 9 | **~55 per-frame client connections** (controllers and UI on RenderStepped/Heartbeat) | Code read; Heartbeat time 0.5 ms in the empty lobby | Small; part of the 5.8 ms main in the empty lobby (which also holds the editor and the server) |
| 10 | **Glow blocks** (9,650 Neon parts, 1.37 million stud²) | Hidden or made plastic: no change at all | **None measurable** |

Also found: the Rainbow colour cycle in `Variants.apply` only runs when `RunService:IsClient()`, but `Variants.apply`
runs on the server, so live Rainbow fish never cycle and that loop costs nothing. 82,516 parts still have CastShadow on
while GlobalShadows is off (no cost now; a cost if shadows are ever turned on).

## The stills (quality reference)

Taken with the heavy scene up, from fixed cameras, Studio viewport only (3023 x 1186):

| File | Camera (eye → target) | Shows |
|---|---|---|
| `/home/hugo/Pictures/Ride a Fish/perf/before-lobby.png` | (3000, 170, 90) → (3000, 0, -120) | The whole dock with full tanks and the ring |
| `/home/hugo/Pictures/Ride a Fish/perf/before-rainbow.png` | (3075, 55, -45) → (2950, 22, -100), tanks and ring hidden | The Rainbow Huge Molten Megalodon with its tier 12 aura and sparkles |
| `/home/hugo/Pictures/Ride a Fish/perf/before-glow.png` | (2700, -840, 13150) → (2900, -920, 13450) | The densest glow blocks in the lane |
| `/home/hugo/Pictures/Ride a Fish/perf/before-tanks.png` | (3000, 75, -95) → (3000, 8, -192) | The south tanks, overflowing with full-size fish |

The AFTER stills come from the same cameras (`bench.py shots --prefix after`).

## Limits (read before quoting)

- **The 60 FPS cap hides headroom:** the empty lobby reads 60 FPS whatever it costs. Compare CPU ms a frame, 1% low,
  p99 and memory, not average FPS.
- **One process:** the editor, the server and the client share Studio's CPU and memory, so the server's share of the
  ridden fish and the tank build counts in `main` here. A live client runs only its own share.
- **No engine CPU/GPU breakdown, draw calls or triangles:** `Stats.PerformanceStats` and `RenderBreakdown` read 0 in a
  playtest's server, a game script may not read them on the client, `ScriptProfilerService` needs plugin rights, and
  the MicroProfiler needs key presses. `/proc` and `nvidia-smi` stand in.
- **GPU % is system-wide** (the desktop shares it) and was flat at 38-39 % throughout: this PC is not GPU-bound here. A
  phone GPU may be, which these numbers can't show.
- **Quality level 1 only** (Hugo's saved setting). Higher levels turn on more effects, Neon glow among them.
- **The tank fish's cost is not split** between `AquariumController` moving the roots, `AnimController` turning the
  joints and the physics that follows. Switching the tank fish off removes all three at once. The next step is to
  switch each alone.
- **Riders are stand-ins** with an aura, not avatars with accessories.
- **The glow stop moves the camera only:** the player stays on the dock, so that land's own fog and look may not be on.
