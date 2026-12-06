# Perf bench

A repeatable heavy-lobby benchmark for Ride a Fish, run in a Studio playtest on Hugo's Linux PC (Studio under Vinegar,
driven through `~/Projects/studio-runner`). The same scene, the same cameras and the same switches every time, so a
before and an after can be compared. The first results are in [benchmark-before](../../docs/perf/benchmark-before.md).

## Files

- `bench.luau` is the bench. `bench.py install` puts it in the open place twice:
  - `ServerScriptService.ZZPerfBench` builds the scene.
  - `StarterPlayerScripts.ZZPerfBench` drives the camera, measures and reports.

  Both wait for a command and do nothing outside Studio.
- `drive.luau` is the runner job (`--ctx server`). It hands one command to the bench and waits for the answer.
- `bench.py` is the driver. It also samples, from Linux, Studio's CPU time per thread group (`/proc`) and the GPU's
  load (`nvidia-smi`). Each sample is matched to the window being measured by wall-clock time.
- `census.luau` counts what a place holds: parts, Neon, lights, emitters, textures, shadows, collisions and so on,
  grouped by folder. It touches nothing.
- `results/<label>/*.json` holds the raw numbers of each run.

## The scene (fixed in `bench.luau`)

- **Tanks:** all 8 plots' tanks are full: 17 shown fish each (`Config.Aquarium.Show`), 136 in all. They are built the
  way `AquariumService.show` builds them: `FishModel.build`, `Variants.apply` on the server, scaled, anchored and tagged
  `TankFish`, so the game's own `AquariumController` swims them. They are the 14 biggest kinds in Huge, Giant,
  Colossal and Big, with Rainbow and Gold alternating.
- **The ring:** 12 Huge, Giant and Colossal fish ridden in a 75-stud ring round the dock. They are unanchored and
  their own Swim and Turn movers are driven by the server, the way wild fish are, wakes and all. Each carries a rider
  stand-in tagged `AuraRig` with a tier 9 to 12 aura, riding. That is the game's Studio hook, so the game's own
  `AuraController` draws the auras.
- **The hero:** a Rainbow Huge Molten Megalodon held still beside the dock with a tier 12 rider, for the stills.
- **The glow blocks** are the map's own: the `Glow` Neon parts in `Workspace.ClaudeBlockout.Lane`. The `glow` camera
  looks at their densest patch.

## The cameras

| Stop | What it shows |
|---|---|
| `lobby` | The whole dock from above the gate |
| `tanks` | The four south tanks, close |
| `hero` | The hero fish, its aura and its sparkles |
| `glow` | The lane at (2900, -920, 13450), the densest glow |
| `orbit` | Moving: one lap round the dock at 120 studs, 45 up, during the sample |

The camera is held Scriptable at `RenderPriority.Last + 1`, and any drift is logged (`cameraDrift`).

The stills (`bench.py shots`, the quality reference) use their own cameras, set in `SHOT_LIST` in `bench.py`, because
the measuring cameras sit behind the gate's top bar or inside a giant fish. `rainbow` is taken with the tanks and the
ring hidden (`solo`), so only the hero shows:

| Still | Camera (eye -> target) |
|---|---|
| `lobby` | (3000, 170, 90) -> (3000, 0, -120) |
| `rainbow` | (3075, 55, -45) -> (2950, 22, -100), solo |
| `glow` | (2700, -840, 13150) -> (2900, -920, 13450) |
| `tanks` | (3000, 75, -95) -> (3000, 8, -192) |

## Measured, per window (5 s to settle, then 30 s)

- **On the client:** every frame's `dt`, giving FPS, 1% low (the slowest 1% of frames), p50, p95, p99 and the worst
  frame. Also `Stats:GetMemoryUsageMbForTag` for every `DeveloperMemoryTag`, the total, and the instance, primitive,
  moving and contact counts. Heartbeat and physics ms are averaged each second.
- **From Linux:** Studio's CPU ms a frame by thread group:
  - `main` is the engine's main thread: scripts, the server and the client together.
  - `render` is DXVK's D3D11 threads.
  - `workers` is RBX Worker: physics, parallel work and render prep.
  - `http` is the runner's own polling.

  Also the GPU's load in %, which at the frame cap is roughly GPU ms a frame, and Studio's RSS.
- **Switches** (attribution): at a stop, each switch is measured on for 12 s and then off for 12 s, with 3 s to settle
  before each. The switches are:

  | Switch | What goes off |
  |---|---|
  | `tankFish` | The tank fish |
  | `ringFish` | The ring and the hero |
  | `auras` | Every aura rig's aura |
  | `emitters` | Every ParticleEmitter |
  | `trails` | Every Trail |
  | `beams` | Every Beam |
  | `fishShadows` | CastShadow on the bench's fish |
  | `globalShadows` | `Lighting.GlobalShadows` |
  | `bloom` | Every PostEffect |
  | `textures` | All Texture instances, made clear |
  | `lane` | The whole lane, as if streamed out |
  | `glowHidden` | Glow parts made clear (LocalTransparencyModifier) |
  | `glowPlastic` | Glow parts turned from Neon to SmoothPlastic |

  All switches are client-side and undone after.

## Running it

Only one agent in Studio at a time. Open the published cloud place, not the local `ride-a-fish-map.rbxl`, which is
stale:

```sh
flatpak run org.vinegarhq.Vinegar 'roblox-studio:1+launchmode:edit+task:EditPlace+placeId:94178868733665+universeId:10778557502'
```

Don't connect Rojo to it. Then:

```sh
python3 tools/perf/bench.py install
python3 tools/perf/bench.py play
python3 tools/perf/bench.py suite --label after        # ~20 min; prints each window
python3 tools/perf/bench.py shots --prefix after       # ~/Pictures/Ride a Fish/perf/after-*.png
python3 tools/perf/bench.py stop
python3 tools/perf/bench.py remove                     # must say "left 0"
python3 tools/perf/bench.py report --label after       # markdown tables
```

Parts of a run on their own (the playtest up, the bench installed):

```sh
python3 tools/perf/bench.py toggles --label after --at lobby --only auras,emitters --suffix=-2   # toggles-lobby-2.json
python3 tools/perf/bench.py shots --prefix after --only tanks
python3 tools/perf/bench.py cmd '{"kind":"census"}'
# any Config number as a switch: "cfg:Section.Key=value;Section.Key=value" (set while "off", put back after)
python3 tools/perf/bench.py toggles --label explore --at lobby --only 'cfg:Perf.TankCull=0' --suffix=-x
# the frozen A/B: each camera with the Config.Perf fixes off, then on (tank clock held, particles paused), diffed
# a camera of your own as a stop (the tank counts show the cull: culled, caught, stale)
python3 tools/perf/bench.py cmd '{"kind":"stops","sample":8,"stops":["awaySea","tanks"],"at":{"awaySea":[3000,30,150,3000,20,700]}}'
python3 tools/perf/bench.py ab        # ab-<camera>-off/on/diff.png in the stills folder, numbers in results/after/ab.json
```

`--suffix` takes `--suffix=-x` (a value that starts with "-" is read as an option otherwise). The window lines also
show the tank counts from `TankRideController.perfCounts` (placed, culled, caught, stale; stale must stay 0). To know
what the A/B's noise floor is, shoot one camera twice with the fixes on: the moving water and a jaw differ by
themselves (about 47k pixels at the lobby, 3k at `side`).

`report` reads `toggles-lobby`, `toggles-lobby-2` and `toggles-glow`. Each runner call is kept under the runner's
~300 s HTTP limit, so the switches go three at a time.

Never save or publish while `ZZPerfBench` is in the place: `remove` reads back that none is left. A census of the
place in Edit:

```sh
node ~/Projects/studio-runner/studio-run.mjs tools/perf/census.luau DEPTH=3
```

## Limits (read before quoting a number)

- **Studio is capped at 60 FPS** by Hugo's Vinegar FFlag (`DFIntTaskSchedulerTargetFps = 60`, set to save RAM and
  CPU). So FPS reads 60 until a frame runs over. The numbers to compare are the CPU ms a frame, the GPU %, the 1% low
  and p99, and memory.
- **The client runs at Hugo's saved graphics quality**, read in the census (`quality`). Don't change it from a script:
  a playtest saves it into his settings.
- **A Studio playtest is one process:** the editor, the server and the client together. Studio's RSS and the `main`
  thread include the server and the editor, so read heavy minus empty for the scene's own cost. `GetTotalMemoryUsageMb`
  is that process too.
- **No draw calls, triangles or engine CPU/GPU ms:** `Stats.PerformanceStats` and `RenderBreakdown` read 0 in a
  playtest's server, and a game script may not read them on the client. The MicroProfiler needs key presses, which
  agents don't send here. The `nvidia-smi` and `/proc` numbers stand in for them.
- **The ring's riders are stand-ins** (an invisible root carrying the aura), not avatars. Real players add their
  character's parts and accessories on top.
- **The `glow` stop moves the camera only:** the player stays on the dock, so that land's own fog and look may not be
  on.
