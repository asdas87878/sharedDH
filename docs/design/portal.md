# The Underworld's end portal: three looks

Back to [progression 2](progression-2.md) (where the Underworld ends), [the endless Underworld](endless.md),
[the dive](the-dive.md).

Hugo, 2026-12-06: *"At the end design an animated portal (see reference for inspiration, don't try copying 1:1). Make
sure it fits along the borders though and is underwater themed."* The reference is a deep-teal whirlpool: strands of
water spiralling into a tunnel, a bright gold-white ring round a black core, gold motes and bubbles.

**State (2026-12-06, NULLROOM pt): Hugo picked B. Its inside is redone as a deep swirl and it is in the game's code with
the way through it (the orange pull, the shake, the pop out), behind `Config.Portal.On` (0).** See "B, final" below.
Before that (task p1): three options built and filmed in Studio as a test. They were built in the cloud place's Edit session under `Workspace.PortalTest`, filmed from the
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

## B, final (NULLROOM pt, 2026-12-06)

Hugo on B: *"make inside of portal not so one dimensional, and equal distribution of orange to blue, not in this
separated way but swirls together (orange thicker and purple more on the outside and rim)."* And the way through:
*"When entering the portal your vision should get slowly faded to a light orange while the camera slowly starts shaking
more and more, until you pop out at the next area where the camera shakes for a last time as the light fades out."*

**The inside is a tunnel now.** Five layers of spiral arms, each deeper (f 16 to 162 studs behind the dam's face),
narrower (outer radius 206 down to 106) and quicker (0.11 to 0.62 radians a second, all the one way) than the one before.
In every layer orange arms and blue-purple arms lie between each other. Each arm is a strand of blocks laid end to end
along a log spiral (18 degrees off the round), so it reads as a strand winding in, not as rungs.
- **Orange thicker and inward:** the orange arms glow from the second layer in (deep oranges, 255,110,20 to 255,140,30:
  plain orange, shaded, read brick and mauve through the fog in the first Studio still), yellow at the inner tips of the
  deeper layers; the purple arms do not glow, so the two stay apart. Orange blocks are 22 studs wide to purple's 13; the purple arms stop part way in on the
  deeper layers (100%, 100%, 75%, 50%, 30% of the way) and the orange ones start part way in on the first two (30%, 10%).
- **Purple outside and on the rim:** a ring of 40 glowing violet and blue blocks just inside the hole's edge, turning
  slowly; the first layer's outer purple ends glow too. Both are brighter and bluer than the Underworld's fog
  (112, 93, 195), so the rim holds from the approach.
- **Even:** the swirl's face area is orange 36,700 to purple 35,800 studs² with the rim counted with purple (1.16 to 1
  without the rim's share in the middle). By radius: 60-100 studs 88% orange, 100-140 66%, 140-180 63%, 180-230 (the rim)
  0%. `tools/map/portal_sums_check.luau` checks these.
- **The dark core stays,** with a gold-white lip round it at the tunnel's end (two rings, turning back against the swirl,
  breathing gold to white): the reference's bright ring. The old three-ring halo at the front is gone: it was the
  "separated" orange.
- **Depth by hand:** each deeper layer is shaded darker (the fog barely changes over 200 studs), the inner ends of the
  deeper orange arms glow (the core's light), and a cone of 48 dark plates closes the tunnel from the hole's edge to the
  back, so no slanted look into the hole finds the water behind the dam.
- The arch, the skull, the reef dam and the coral clumps are as before.

**What it costs** (the build's own count, against caps in `Config.Portal`): 867 seen parts (cap 950), 301 of them moving
(cap 330: the five layers, the rim and the lip), 2 lights (cap 3), 16 particles a second (cap 16). Each turning group's
blocks are welded to one unseen anchored hub (`Build.weld`), so a frame sets seven CFrames, not 301: **0.42 ms a frame**
for the controller's whole step on Hugo's PC in a playtest with Studio's window not drawing, **1.24 ms (most 31)** with
it drawing on screen while the screen was being recorded (2026-12-06; moving every block was 3.3 ms, not drawing), the glow's
colours change 20 times a second. Once, as the camera first comes within 1,400 studs, the 867 parts go into the world in
one frame (10 to 11 ms on Hugo's PC: a dropped frame or two on a phone). Built on the player's machine only, 40 parts a frame, once the camera first comes
within 2,600 studs; in the world only while the camera is within 1,400 (the fog is whole at 1,200). Nothing on the
server.

**The way through** (`Controllers/PortalController`, numbers in `Config.Portal`):
1. **The pull.** From 2 s (at your speed toward it) before the dam's face, or 60 studs, anywhere across the canyon it
   closes: a light orange (255, 196, 140) fills the screen, slowly at first (its share is the pull's progress to the power
   1.6), the world under it turns warm (Lighting's colour correction, our machine only), and a rumble grows with it
   (`Shake.Presets.PortalPull`, to the power 1.5). It runs on the clock: 1.5 to 2 s, all orange as you reach the face (a
   fast fish), or after 2 s whatever (a slow one). Turned away in its first 35%, it fades back.
2. **The hold.** All orange. A hop in the air is the hop's own to move, so the cut waits for it to land (at most 1.5 s;
   past that it lets go). In a place that streams it also waits (same cap) for the ground where you come out.
3. **The cut.** The fish you ride (your machine holds it, and you are welded to it), or you floating, are carried there
   with your heading and speed; the camera's springs come too (`RideController.carry`), so there is no swoop.
4. **Out.** The orange stays whole until the frames are calm again (the place you come out at being drawn), then one
   last shake (`PortalPop`: the nose thrown down and back) as the orange fades over 0.8 s.
- Riding at speed, the ride goes on: same fish, same mode, Oxygen untouched (the server never hears of it; its speed check
  warns once). The herd is where you come out (stand-in below).
- **Reduced Motion** (the player's Roblox setting): no shakes, the orange the same. `Config.Shake.Amount` 0 turns them off
  too, and on a phone every shake is 0.7 of itself (`Shake.Touch`).
- **Phones:** the orange covers the notch and the bars (`ScreenInsets` None, `IgnoreGuiInset`).
- **Where you come out: a stand-in.** (2026-12-06, later: Hugo picked the partner's second-dive map, which has a
  `PortalLanding` for this portal; m1 set `Config.Portal.To` to the water past it whenever `Config.SecondDive.On` is 1.
  g2 is dropped.) With the second dive off, `To` is nil and you
  come out at the same place two laps back (lap 0's copy of the neck, 4,880 studs back, 708 higher), in the Underworld,
  so the ride and the herd go on. `To` is a CFrame (where, and the way on); the turn to its way is done.
- **For m1 (was g2: wiring `To` to the partner's `PortalLanding`):** in a place that streams, ask the server to stream
  round `To` (`player:RequestStreamAroundAsync`, server side) as the pull begins; `landed()` only looks for ground there
  and waits at most `HoldMost`, so without it a far landing is cut into before it has arrived. And: the dam is not solid (`CanCollide` false) and the lane still goes on past it (`Config.Endless.Laps` 44).
  The server needs its own unseen wall across the canyon at the face, and the lane's end, when the portal goes on.

**Measured in a playtest** (2026-12-06, `portal_check.py run 1600`, riding a HellfinShark at 175-186 studs a second,
in the middle and 160 off it): the pull began 1.93 s before the face (Lead 2), ran 1.7 to 1.95 s, held 0.02 s, full
orange at the cut; one cut, no cancels, no errors; after it the same fish, still Riding, 8 to 9 wild fish within 300
studs. The frame after the cut is long with the stand-in (0.34 s on Hugo's PC: the map's laps all move at once, two
laps' jump); the orange stays whole until a frame is calm (50 ms or less, at most 0.6 s), then the last shake and the
0.8 s fade (1.18 s from the cut to clear; 1.76 s while drawing and recording). Wild fish within 300 studs 3 s after:
8 to 9 in three rides, 0 in one.

**Why one ride had none** (read from `FishService`, 2026-12-06, review round 1): the water you come out in is empty until
you are there. The laps, and the second dive's lands too, are stocked only while a player is within `Spawn.LiveReach`
(1,500) of a slice along the stream (`readLive`; a slice nobody is near holds 0 and loses its fish). The server notices
the rider at its next top-up (`TopUpEvery` 2 s). After that, no fish is made within `SightClear` (500) of a player. The
one exception is the "come up" fish (`comeUp`), which start 170 behind the rider and pass them, and only once the
rider's tracked speed (zeroed by the jump) is back over 30. One comes about every 0.4 s, which is probably where the 8 to 9 came
from. So whether any fish are within 300 studs 3 s after the cut is a race. A second possible cause: the check counts
`workspace.Fish` on the player's own machine, and the place streams, so after a 4,880-stud jump the fish there may not have
reached that machine yet (the stand-in asks for no streaming ahead). All of this is read from the code, not measured.
It is not only the stand-in's two-lap jump: the real landing would do the same. **Fixed for the real landing by m1
(Kip, same day):** `FishService.stockFor(player, place, seconds)` stocks the slices round `To` without counting them as
anyone's sight (`keepFor` would), and `PortalService` calls it on "PortalStream" for 12 s, before streaming round `To`.
So the top-ups during the ~2 s pull fill the landing out of sight. Still to measure: herd within 300 studs 3 s after the
cut, with `FishService.stats()` Made and Came before and after.

**Pictures** (2026-12-06, `~/Pictures/Ride a Fish/portal/final/`): `before-B.png`/`.gif` (p1), `after-B.png`/`.gif` (this
build, `python tools/map/portal_shots.py capture B`), `ride-through-storyboard.gif`/`.png`: frames of a real ride
through it (`python tools/studio/portal_check.py film 4`: the way through stretched four times on the test machine,
because Studio's window shots come about every 2.5 s; a screen recording could not see Studio's window). Not a
real-time clip: the shake does not show in it. **The core still reads lavender** at the approach: the fog colours any
part there, and a black SurfaceGui on its face (tried) was fogged the same; left as it is. Hugo's call; untried, and
maybe what does it: a black `Highlight` on the core disc (fill black, opaque, no outline), which may draw over the fog.
**Drawing it:** put in the world within `Near` (1,400) and taken out only past `Near + Leave` (1,550), so a camera
hovering at 1,400 doesn't add and take away ~870 parts every frame (review round 1).

**Why a ride went straight through, and the net** (NULLROOM x1, 2026-12-07). In Hugo's playtest of the second dive he
once rode through the arch in the Underworld's second lap with no orange, no shake and no cut; other rides worked.
- **What the old rules were:** nothing looked at whether you actually crossed the face. The pull had to *begin* while
  you were between 1,500 studs before the face and 30 past it, and only on a frame when all of these held: not within
  the wait after a let-go (1 s after a turn-away, `Again` 6 s after a death or the dock), in the water (Riding, Jumping
  or Free), not drowning or failing, not in a sub's air hop (`State.SubAloft`). Once begun it let go for good on **one**
  frame heading away (a hop aimed back, a fish's swing) in its first 35%, and in a hop at the face it let go after
  1.5 s. Anything that kept the pull from beginning until you were 30 past the face, or let it go late, meant riding on
  into lap 3 with nothing, as the dam is not solid.
- **Which one it was for Hugo is not known** (no log of that ride). The offline test below shows the old rules letting a
  ride through in four of these ways; the Studio check (Handoff, x1) puts the net through the real game.
- **The fix** (`Controllers/PortalController/Gate`, plain sums; PortalController measures each frame and does what it
  says):
  - **The net:** crossing the dam's face forward inside the canyon, in the water and not dying, goes straight to the
    hold, all orange, and the cut, whatever the pull did or did not do (its waits and `SubAloft` don't count). It watches
    what the cut carries and our own root (on a big fish the rider is far from its middle). Not a crossing: a move of
    more than `Portal.Jump` (600) studs in one frame (a teleport, the cut itself), going back out, the second dive
    (outside the canyon), within `Again` of our own cut.
  - **A turn-away counts** only after `Portal.TurnedFor` (0.25 s) and never within `Close` of the face.
  - **In a hop** the hold waits up to `Portal.HopMost` (8 s, longer than a whole hop: `Jump.Window` 3.5 s plus the
    leap and the reel) for it to land (was 1.5).
  - The face is measured from the numbers (`Build.centre(site)`), built or not.
  - `PortalController.Stats` has `Nets` (holds the net began; `Cuts` says whether they went through), `LastSkip` and `Skips` (why a pull did not begin in its
    window: "again", "mode Dock", "dying", "aloft").

**Checks:** `lune run tools/map/portal_sums_check.luau` (where it stands, the face and canyon tests, the counts and the
shares), `lune run tools/portal/gate_test.luau` (the way through on scripted rides, the game's Gate beside the old
rules: plain rides, a let-go's wait, `SubAloft` left on, a frame over the face, hops back, a long hop at the face, a big
fish, and the ones that must not go through), `tools/map/portal_dump.luau` + `tools/map/portal_preview.py` (a rough
picture of the build without Studio), `python tools/studio/portal_check.py` (in a playtest: seated before the portal,
rides through; the times, the orange, the cut, the ride after, the herd, the frame cost; `run 1600 HellfinShark 0 1 net`
holds the pull off so the net alone must take you through).

## Putting the chosen one in the game (done for B, above; the old plan)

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
