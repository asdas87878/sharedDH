# The Underworld's end portal: three looks

Back to [progression 2](progression-2.md) (where the Underworld ends), [the endless Underworld](endless.md),
[the dive](the-dive.md).

Hugo, 2026-12-06: *"At the end design an animated portal (see reference for inspiration, don't try copying 1:1). Make
sure it fits along the borders though and is underwater themed."* The reference is a deep-teal whirlpool: strands of
water spiralling into a tunnel, a bright gold-white ring round a black core, gold motes and bubbles.

**State: three options built and filmed in Studio as a test; nothing in the game.** (NULLROOM mission "Ride a Fish
update", task p1.) They were built in the cloud place's Edit session under `Workspace.PortalTest`, filmed from the
rider's approach, then `portal_shots.py off` took the test out and put Lighting and the camera back. Nothing was saved
or published. Hugo picks one (or a mix); after that it goes into the game as a client script.

**Pictures**, all in `~/Pictures/Ride a Fish/portal/`: the options sheet `portal-options.png`, a still of each
(`portal-A.png`, `-B`, `-C`), a 5 s clip of each riding in (`portal-A.gif`, `-B`, `-C`), and `info.json` (the
builder's measurements and counts).

## The site, measured in the place

Built at the place's own copy of the neck that lap 2 ends at (lap 0: the neck's line of flags, its middle at world
(3,104, -1,960, 21,235)), standing **60 studs past the flags**, so the line of flags hangs in front of it like a gate.
Lap 2's copy is the same, two lap shifts on ([progression 2](progression-2.md), "Where the portal stands").

What the raycasts found there differs from the plan's numbers, which came from the generator's path line:

- **The lane runs nearly straight along +z there** (about 10 degrees toward -x), square to the flag line. The plan's
  "45 to 55 degrees off +z" was the path line's bend, not the canyon's.
- **The canyon is stepped, not walled.** The floor is **552 studs** across (the plan's 474 is its narrowest, at the
  flags), at y -1,967.8. From its edges the ground climbs in terraces (16 to 112 studs), then a ledge (208 to 264),
  then the cliff tops: **424 studs high on the rider's right, 472 on the left, 1,368 studs apart**. Past the left
  cliff top the map ends.
- So "fits along the borders" means the whole canyon. Every option closes it from the ground and the terraces up to a
  line between the two cliff tops (the **dam**). The dam's columns are 24 studs wide, and each starts 14 studs into
  the ground under it, so it meets the terraces step for step with no gap at any height. A strip of glowing blocks
  caps its top, so the line where it closes the canyon reads against the water from the approach. Nothing of the lap
  behind shows over it or round it.
- The portal itself stands on the floor's middle, its centre 200 to 214 studs up (A 205, B 200, C 214).

## The three options

All three are chunky voxel blocks in the map's own square-stud picture, in the Underworld's light (its fog from 80
to 1,200 studs, its tint). They move by spinning, swaying and pulsing only.

| | A. Whirlpool ring | B. Coral and bone arch | C. Kelp tunnel |
|---|---|---|---|
| The idea | The reference's tunnel of strands, in blocks | A gate of the sea floor round a spinning vortex | A tunnel you ride into |
| The dam | Sea-blue (28, 92, 132), six swirl arms winding in to the hole, a teal glowing cap | A reef wall: purple stone with coral clumps, a coral glowing cap | Purple rock, kelp leaves round a wide mouth, a kelp-green glowing cap |
| The middle | Five rings of strand blocks, each deeper and quicker inward (a funnel), a gold ring, a white rim turning back, the core | A spine arching over the hole, ribs curling in, a skull at its top with glowing eyes; coral clumps at its feet with glowing tips; in the hole two layers of spiral arms on a dark disc, a gold ring turning back, the core | 14 kelp strands from the mouth's rim spiralling 170 studs back to a gold ring and the core, a second dam closing it behind |
| What moves | the rings spin (0.10 to 0.9 rad/s), six light beams spiral in, the gold ring breathes gold to white, the halo turns slowly | the arms and the gold ring spin, the gold ring and the coral tips breathe, the halo turns slowly | the strands sway, the ring spins, four streaks of light (trails) run down the tunnel into the ring |
| Particles | gold motes drifting out of it, bubbles rising off the floor | gold motes, bubbles from both coral clumps | gold-green motes in the tunnel, bubbles |

**The core and the halo.** The core is a near-black disc, but the Underworld's fog colours everything by distance,
so from the approach it reads as dark fog-purple, not black; it only goes black up close. Taking the fog off the core
is not possible for parts (a SurfaceGui is fogged too, and a BillboardGui did not draw there). So each option gives
the core its contrast with a **halo** instead: three glowing rings (white, gold, orange-gold) just outside the gold
ring. The bright halo round the dark middle is what reads as "a hole" from far off.

### What each costs

The counts come from the filmed builds (`info.json`):

| | A | B | C |
|---|---|---|---|
| Seen parts | 527 | 783 | 529 |
| Of those, moving (anchored, moved by CFrame) | 308 | 170 | 308 |
| Lights (PointLight, no shadows) | 2 | 2 | 2 |
| Particles a second | 16 | 16 | 15 |
| Beams / trails | 6 / 0 | 0 / 0 | 0 / 4 |

For scale ([perf round 2](../perf/round2.md), [round 3](../perf/round3.md)): the lane is 105,731 parts and the tank
fish move about 4,566 jointed parts a frame. The portal adds well under 1% to the lane's parts. Its moving parts are
anchored and moved by one `BulkMoveTo` a frame, with no physics and no joints.

- **Drawn only near:** it lives on the player's machine only, built by a client script, and is taken out of the world
  while the camera is further than 1,400 studs from it (the Underworld's fog is whole at 1,200, so it is never seen
  going). Nothing of it is on the server, so it costs streaming nothing either.
- **Built-in looks only:** Parts, the map's own square-stud picture (tile3, `rbxassetid://80588427262742`, already
  hosted for the map: not a new upload), and the engine's own sparkle picture for the beams and particles
  (`rbxasset://textures/particles/sparkles_main.dds`, which ships with Roblox). No meshes, no new pictures.

## How it was filmed

`tools/map/portal_shots.py capture A B C`, with Studio in Edit and no playtest:

- `portal_options.luau` builds the option; `portal_look.luau` sets the Underworld's look (fog colour (112, 93, 195)
  from 80 to 1,200, the tint (255, 228, 236), saturation -0.1) and a lid and far wall of water tiles over the
  canyon, so the sky does not show. Before any of that it saves Lighting and the camera on Lighting's attributes.
- The camera is the rider's approach: on the floor's middle line, before the flags, 70 to 95 studs over the ground
  under it (the floor climbs toward the rider there), looking just over the portal's centre. The still is from 600
  studs before the portal; the clip rides in from 720 to 380.
- The clip is held frame by frame (60 frames at 12 a second): for each frame the clock is set, the last 0.4 s up to it
  run on the real clock so the trails draw, then one shot. Particles and beam pictures run on their own clock, so in
  the clip they move a little faster than in the game.
- `portal_shots.py off` puts Lighting and the camera back and removes `Workspace.PortalTest`. Only one capture runs at
  a time (a lock in the frames folder).

## Putting the chosen one in the game (not done)

- A client script builds it at lap 2's copy of the neck: the same code as `tools/map/portal_options.luau` with the
  lap shift added, and runs `tools/map/portal_animate.luau`'s loop on RenderStepped with the near rule.
- The dam doubles as the seen barrier behind the portal. The server needs only its own invisible wall across the
  canyon at the same line (the plan's "barrier to y 14"), since the dam is client-side.
- What touching it does is still Hugo's call ([progression 2](progression-2.md), question 3): a one-time reward, the
  way to the next areas, or nothing yet. A trigger on the hole is a few lines once that is decided.
- The end of the lane itself (`Config.Endless` `Laps` 2 and `EndAt`) is game-code work, in the plan.

## How to see it again

In Studio, Edit, no playtest (studio-runner):

```sh
node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_options.luau OPTION='"A"'   # or "B", "C"
node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_look.luau MODE='"on"' BACK=600 UP=85
node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_animate.luau DURATION=20     # watch it move
python tools/map/portal_shots.py off      # Lighting and the camera put back, Workspace.PortalTest removed
```

`python tools/map/portal_shots.py capture A B C` then `sheet` films them all again (delete the old gifs first: it
skips an option whose clip exists). Run `off` before anyone saves or publishes: the place is a Team Create place and
keeps whatever is left in it.

## Open

- Which option, or which mix (for example A's whirlpool inside B's arch).
- What the portal does (above).
