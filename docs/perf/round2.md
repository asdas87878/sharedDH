# Perf round 2: fewer moving pieces per tank fish (NULLROOM r1, 2026-12-06)

Round 1 ([benchmark-after.md](benchmark-after.md)) found that the tank fish cost about 26 ms of CPU a frame. That cost is
the engine moving and solving about 4,566 parts each frame. The Lua is under 1 ms. This round counts what those parts
are, and builds the one invisible lever round 1 left: **roots still, lap folded into the root joints**
(`Config.Perf.TankRootStill`).

**Result:** with the tanks in view on the heavy bench, CPU is about 5 ms a frame lighter (-10 %). The engine's physics
step goes 10 → 6 ms, and fps 50 → 59. A frozen pixel A/B, with every Root 4 studs from its fish on average, shows nothing visible. The tank ride check passes 63/63.
`TankRootStill` is 1 in the file. A tank fish is still ~28 parts (16 jointed, 11 welded glow twins), and the only
lever left on that is a skinned mesh (art work, section 1).

## 1. The census: parts against joints, per tank fish

Every one of the 83 kinds was built in Studio (Edit, the cloud place) the way `AquariumService.show` builds a tank fish
(`FishModel.build`, then `Variants.apply`). Every part was then counted. Scaling (`ScaleTo`, the size tier) adds or
removes no parts, so the count is per kind. The live count of the bench's own 136 tank fish, by size tier, is below.

**What a tank fish is made of.** All 83 kinds are rigs. Each one has:
- an invisible 1-stud **Root**, anchored in a tank;
- **exactly one Motor6D off the Root**, to the first segment;
- the other segments, each on its own Motor6D (`Rig_<part>`) off its parent segment;
- some **welded pieces**, each a WeldConstraint onto one segment.

Nothing else is welded to the Root.

| | Parts a fish | Jointed segments (Motor6D) | Welded pieces | Welded share | Welded pieces per segment |
|---|---|---|---|---|---|
| All 83 kinds | 17.9 avg (4-55) | 13.4 avg (3-41) | 3.5 avg (0-24) | 19 % | min 0, avg 0.26, **max 1** |
| The bench's 14 kinds (the biggest) | **27.7** avg (11-53) | **16.1** avg (8-28) | **10.6** avg (1-24) | **38 %** | min 0, max 1 |

Parts = 1 Root + segments + welded pieces.

The bench's kinds, parts / segments / welded:

| Kind | Parts | Segments | Welded |
|---|---|---|---|
| EmberSerpent | 53 | 28 | 24 |
| Kraken | 51 | 26 | 24 |
| LanternLeviathan | 44 | 24 | 19 |
| Mosasaurus | 42 | 24 | 17 |
| StormSerpent | 41 | 21 | 19 |
| BoneLeviathan | 24 | 16 | 7 |
| VoidWhale | 22 | 12 | 9 |
| BlueWhale | 21 | 14 | 6 |
| MoltenMegalodon | 18 | 9 | 8 |
| PhantomWhale | 16 | 12 | 3 |
| TheDevourer | 15 | 8 | 6 |
| GalleonWhale | 15 | 13 | 1 |
| HalfboneMegalodon | 15 | 9 | 5 |
| Megalodon | 11 | 9 | 1 |

**What the welded pieces are:** every one of them (289 across the roster, 149 on the bench's kinds) is a `<Part>_Glow`
twin in **Neon**, riding on its own segment. No piece falls back onto the first part. Only 18 of the 1,114 jointed
segments are Neon themselves (5 of 225 on the bench's kinds).

### What this decides

- **Merging the welded pieces into their segments is not the next step.** A part has one material, and each welded
  piece is the Neon glow on a non-Neon segment. Merging them would take the glow off (a visible drop). Even if it could
  be done invisibly, it caps at **-38 % of parts on the bench's mix** and **-19 % roster-wide**.
- **The floor without skinning is about 16 jointed segments a fish** on the bench's mix (13 roster-wide). Each one is
  really jointed and keyed by the swim, so nothing more can be welded together.
- **A skinned mesh is the lever that moves the count:** one skinned body MeshPart, plus one skinned Neon glow MeshPart
  where the kind has glow. Bones are not parts. That is **2 parts a fish instead of ~28** on the bench's mix (about 270
  moving parts for 136 fish instead of ~3,770). It is art work (re-export every rig skinned, the swim keys driven on
  bones), so it is its own task. The look must be checked kind by kind.
- **The Root fold (below) needs no art change:** with one Motor6D off the Root, the fold is one `Transform` a fish.

**The bench's own 136 tank fish, live** (the heavy lobby built in a playtest, counted on the server; raw in
`tools/perf/results/round2/census-tankfish.json`). The size tiers come out even, and a tier adds no parts:

| Size tier | Fish | Parts | Motor6Ds | Welds | Parts a fish |
|---|---|---|---|---|---|
| Big | 34 | 914 | 533 | 347 | 26.9 |
| Huge | 34 | 996 | 566 | 396 | 29.3 |
| Giant | 34 | 974 | 561 | 379 | 28.6 |
| Colossal | 34 | 940 | 546 | 360 | 27.6 |
| **All** | **136** | **3,824** | **2,206** | **1,482** | **28.1** (16.2 jointed, 10.9 welded, 1 Root) |

Every one of the 136 has exactly one Motor6D off its Root. Round 1's "4,566 moving primitives" is the engine's
count for the whole heavy scene, against 325 empty. Of the 4,241 the build adds, the tank fish are 3,824 (90 %); the
ring fish and the hero are the rest. The bench's kinds are all Legendary, Mythic or Secret, the biggest rigs in the
game, so the bench is the worst case. Parts a fish by rarity, over the whole roster (one of each kind):

| Rarity | Kinds | Parts a fish, avg (range) |
|---|---|---|
| Common | 4 | 6.2 (4-7) |
| Uncommon | 9 | 9.1 (6-13) |
| Rare | 10 | 13.3 (8-27) |
| Epic | 15 | 13.0 (6-39) |
| Legendary | 25 | 20.2 (10-42) |
| Mythic | 10 | 25.1 (14-51) |
| Secret | 10 | 29.6 (15-55) |

(To run it again: `tools/perf/round2/census_kinds.luau` and `census_welds.luau`, each a studio-runner job in Edit, and
the live count with `tools/perf/round2/bench_round2.py census` in a playtest with the bench built. Its head says how.)

## 2. Roots still, the lap folded into the root joint (`Config.Perf.TankRootStill`)

**What it does.** With `TankRootStill` 1, the one-pass loop (`TankRideController`, `TankOnePass` 1) no longer moves a
tank fish's anchored Root round its lap. The Root stays where it is, and the lap goes into the one Motor6D off the Root:

`Transform = offset * key`, where `offset = C0⁻¹ · Root⁻¹ · lap · C0` and `key` is the swim's own turn of that joint.

The first segment then sits exactly where it would on a Root placed on the lap
(`Root · C0 · offset · key · C1⁻¹ = lap · C0 · key · C1⁻¹`), and so does everything jointed or welded below it. The
Root is read live each frame, so a Root moved by anyone (the server, round 1's path, the switch going off) is still
right. 0 puts back round 1 exactly, and it only works with `TankOnePass` 1.

**Where each case goes** (all in `TankRideController`; the fold record is `Lib/TankLap.Fold`):

| Case | What happens |
|---|---|
| A fish placed this pass (in reach, in view) | folded at its lap place, with the joint's last swim turn. This holds even when the swim doesn't turn it: the clock held (the frozen A/B), `TankRide.Swim` 0, between a phone's `TankSee` and `SeeFrom`, its rig not all arrived |
| Its joint turned by the swim | the turn is kept as `key`, and the fold is put back on top of it (`turnJoint`) |
| Left out as unseen (`TankCull`) | the fold is taken off **in place**: the Root is put where the fish showed and the joint gets its own turn back. So the catch-up before a frame is drawn only ever moves Roots, as in round 1. A Transform set there would only be solved after the frame is drawn |
| Out of reach (past `SeeFrom`) | left as it is, folded: nothing moves it, as before |
| No joint off the Root, or more than one | never folded: its Root is placed as in round 1 (the census found exactly one on every kind) |
| Switched to 0 at run time (the bench's toggles) | every fold is taken off in place, then the Roots are placed again |
| Tag taken away (the in-tank ride, `TankRide.Direct` 0: the server places the Root itself) | the fold comes off at once, the Root left to the server; `mounted` makes sure again |
| The model gone | its record is dropped |

**Every reader of a tank fish's place** now asks `Lib/TankLap.placeOf(model)` (the Root, or where its folded joint
takes it):

- `lookedAt`, the ray against each fish's box: around `placeOf`.
- `markOn`, the ring over the fish: with a fold on, the ring hangs on an attachment (`TankRideMarkAt`) on the first
  segment, at `C1 · key⁻¹ · C0⁻¹`, which is where the Root would be. It moves with the fish as drawn. Unfolded: the
  Root as before. The outline (`Highlight`) is on the model and needs nothing.
- `TankPanel.nearestTankFish` (RIDE A FISH in the popup): the distance to `placeOf`.
- **Saddles** (`SaddleController`) only dress a fish with a rider (`Rider`, `LandRider`, `TankRider`). A tank fish
  gets `TankRider` only after the server has taken its tag away, which takes the fold off. So a saddle never sits on a
  folded fish, and it is welded to a segment anyway (it moves with it).
- **The mount handover:** with `Direct` 1 (what ships) the server works out where the fish is from the lap itself
  (`TankRideService.lapOf`), takes it out of the tank, builds the tank again and builds a land fish. No client code
  reads the tank model's Root on the way. With `Direct` 0 the tag goes first (fold off), and then `TankMounted`.
- The server never moves tank fish and reads only the lap's attributes, so nothing on the server changes.

## 3. The tank ride check (`tools/studio/b4_tank_ride_check.py run`): 63/63

Updated for what ships, `TankRide.Direct` 1 (a full hold takes the fish out of the tank and it is ridden on land). It
runs every in-tank check twice, with `TankRootStill` 0 and 1 (set on the client, verb `perf|n`), and aims at the
fish **as drawn** (its first segment, back through the root joint), never at its Root:

- **Places** (verb `places`, one second of each fish of our tank): it is drawn moving round its lap; it is drawn where
  `TankLap.placeOf` says (within 2 studs, or 15 % of its length for the long ones, whose first segment swings); and
  `placeOf` is where the lap is now (2 studs). With 1, every Root is still (moved 0.000) and every fish folded. With
  0, every Root moves and none is folded.
- **Swim:** every fish's joints turn.
- **Looks:** the sky picks nothing. Each fish looked at is picked (or a fish nearer the camera, in front of it: the aim
  takes the first box its ray meets), and the ring sits on it (the ring's adornee within 0.5 studs of `placeOf`).
- **The tank built again while the ring shows** (server verb `reshow`, `AquariumService.reshow`, as a plot upgrade,
  a fish put in or taken out, or a ride out does): no error from the controller, and a look picks a new fish with the
  ring on it.
- **The looked-at fish's model destroyed on this machine alone** (client verb `dropfish`, as a model streamed out
  is): no error, and the next fish looked at has the ring on it.
- **Hold E for 0.25 s and let go:** not on, tank and hands unchanged.
- **Another tank's fish:** never picked; asked for outright, refused `NotYours`.
- **90 studs away:** nothing picked.
- **The real thing, with 1:** look at fish 3 and hold E. The tank has one fewer, the hands one more, it is ridden on land
  with no tank ride, and the land fish is the one looked at (kind, size, colour).
- **After the take-out** (the tank built again): places with 1 again. Then **switched back to 0** at run time: places
  with 0 (every fold taken off, Roots moving).

Result, a fresh playtest, the cloud place with this round's scripts pushed: **53/53 PASS** before the review; 63/63 with the two steps below
(`work/b4/check.log`). The placing gaps with 1: lap 0.00 studs for every fish; drawn against `placeOf` 0.00 to 0.10
studs for fish up to 30 studs long, 0.5 for the 94-stud Dunkleosteus and 2.0 for the 200-stud Mosasaurus (its first
segment's own swing). The ring's gap is 0.00 to 0.05 studs.

Two of the check's old bars were out of date (they fail the same way with 0 and 1), and one of this round's new ones was set too high:
- **"The sky"** was the pixel (40, 40) of the view on the tank. A tank's fish goes real size now (b4,
  `Aquarium.ShowShare` 1), and a 200-stud Mosasaurus's aim box takes in that whole view. The sky is now looked at
  straight up from 120 studs over the player, with a camera of its own (the player's camera script puts back any other
  each frame).
- **"Another tank's fish is never picked"** wanted nothing picked. But the ray to the other plot's tank crosses our
  own tank's fish, and the aim rightly picks those. The bar is now that the decoy itself is never picked.
- **"Every Root moving"** (new this round) wanted 0.3 studs a second. The 200-stud Mosasaurus laps slower than that on purpose
  (`TankLap.of`: a fish longer than its lap is wide comes round slower), at 0.12. The bar is now 0.05.

**The ring across a rebuild (review, round 1).** With a fold on, the ring hangs on an attachment inside the fish's
model, and one attachment was reused from fish to fish. A destroyed instance's Parent is locked, so once that model was
destroyed, every later frame failed to move the attachment and the ring never came back. Now `dropMark` destroys the
attachment whenever the ring isn't on a fold, `Destroying` forgets it, and one that can't be moved is replaced by a
fresh one. Measured with the two new steps:

| Controller | Tank built again by the server | Fish destroyed on this machine (RootStill 1) |
|---|---|---|
| before the fix (`3ca1982f`) | passes: the client's copy of the attachment is not locked, it moves to the new fish | **fails: the ring is gone** (`mark=false`) |
| fixed | passes | passes, ring on the next fish (gap 0.00) |

So in today's engine a server rebuild doesn't break it, but a model removed on the client does, and streaming
(round 3) does exactly that. Run: **63/63 PASS** with the fix.

And one flake: two fish crossing, the nearer one picked over the one looked at. That is the aim's rule, now allowed when
the picked fish is the nearer (`nearer=true`). Also, the check's `target` reply could carry an `[Analytics]` console
line, which broke its JSON. It now takes the list alone.

## 4. The bench: RootStill 0 against 1

Same session, the heavy lobby (`tools/perf/bench.py`'s build: 136 tank fish, the ring and the hero), Studio on Hugo's
PC. `TankRootStill` was switched at run time on the client (the bench's `cfg:` switches). The driver,
`tools/perf/round2/bench_round2.py` (its head says how to run each part), reuses `bench.py`'s `cmd`, `save` and `shot`.
Its JSON is in `tools/perf/results/round2/`.

**The stops** (`stops-still{0,1}-{1,2}.json`). Two passes of all five stops with each setting, in alternating order
(1 then 0, then 0 then 1), 20 s windows. Means of the two passes:

| Stop | CPU ms a frame | main | workers | physics step ms | moving primitives | fps | 1 % low | frame p50 / p95 ms |
|---|---|---|---|---|---|---|---|---|
| lobby | 52.0 → **46.6** (-10 %) | 16.2 → 15.7 | 31.0 → 26.6 | 10.2 → **6.1** | 4,576 → 4,435 | 50.7 → **59.1** | 38.5 → 42.6 | 19.5 / 22.5 → 16.7 / 19.7 |
| tanks | 49.4 → **44.6** (-10 %) | 15.6 → 15.1 | 29.5 → 25.5 | 10.0 → **6.0** | 4,653 → 4,505 | 50.3 → **59.3** | 37.1 → 41.7 | 19.6 / 23.1 → 16.7 / 19.4 |
| hero | 49.1 → **44.1** (-10 %) | 16.1 → 15.8 | 28.5 → 24.2 | 10.1 → **6.0** | 4,656 → 4,501 | 50.5 → **59.1** | 39.4 → 42.8 | 19.6 / 22.6 → 16.7 / 19.7 |
| orbit | 53.3 → **47.4** (-11 %) | 16.9 → 16.2 | 31.6 → 26.8 | 10.4 → **6.0** | 4,615 → 4,456 | 48.9 → **57.8** | 35.2 → 41.6 | 20.0 / 24.4 → 17.0 / 20.5 |
| glow (no tank in reach) | 18.0 → 17.9 | 5.7 → 5.6 | 9.2 → 9.1 | 1.2 → 1.2 | 577 → 555 | 60.0 → 60.0 | 51.0 → 50.5 | 16.6 / 17.7 → 16.6 / 17.8 |

The passes don't overlap. Lobby CPU was 51.2 and 52.7 with 0, against 46.8 and 46.4 with 1. Tanks was 48.4 and 50.4
against 44.2 and 45.0. All of the win is the engine's physics step (-4 ms, on the worker threads). The Lua didn't move
(main within 0.5 ms). The moving count drops by about the 136 Roots. Every window: stale 0, every fish placed folded
(`folded` = `placed`).

**The toggles** (`toggles-{lobby,tanks,hero,awaySea}.json`). 0 then 1, three times at each camera, 12 s windows:

| Camera | fps with 0 (three windows) | fps with 1 | frame ms 0 → 1 |
|---|---|---|---|
| lobby | 48.5, 51.1, 51.8 | 58.2, 59.2, 59.1 | 19.8 → 17.0 |
| tanks | 51.4, 49.0, 51.0 | 58.3, 59.2, 58.6 | 19.8 → 17.0 |
| hero | 49.5, 48.4, 47.9 | 57.9, 57.1, 59.3 | 20.6 → 17.2 |
| awaySea (all tanks behind the camera) | 60, 60, 60 | 60, 60, 60 | 16.67 → 16.67 (CPU 19.2 → 19.7, noise) |

At awaySea every fish is left out by the view cull with either setting, so there is nothing to win there. That's the
control. (The bench keys its engine CPU by window name, so the three repeats of a toggle share one CPU figure. The
fps and frame times above are each window's own.)

**The catch-up** (`cut-still{0,1}.json`): awaySea, then straight to tanks, then awaySea, then lobby. With 1, the
cuts back caught up 133 and 136 fish, stale 0 in every window, as with 0.

**No visible change: the frozen A/B with the Roots displaced** (`ab-displaced.json`, pictures in
`~/Pictures/Ride a Fish/perf/r2-ab2-*`). A fresh playtest with `TankRootStill` 1 from the start, so each Root stayed
where the server built it while its lap moved on. After 75 s the tank clock was frozen (the tank clock held, particles
paused, the ring and the hero hidden). At that time the Roots were **0.7 to 7.6 studs (mean 3.9, median 3.8) away
from where their lap puts the fish**, so the fold carried every fish that far through its joint. (Measured on the
server's copy of the Roots. With 1 the client never moves a Root, except to unfold a culled fish in place.) Round 1's
three A/B cameras were each shot with 1, with 1 again (the noise floor), and only then with 0. Switching to 0 unfolds
every fish in place, after which a 1 would show nothing. Pixels differing by more than 8 of 255:

| Camera | 1 against 1 again (noise) | 1 against 0 | Where 1 against 0 differs beyond the noise |
|---|---|---|---|
| lobby | 166,454 | 169,964 | the water surface's moving texture under the tanks (a patch at the bottom, different in all three shots) and the HUD |
| tanks | **0** | 515 | the Shop button's pulsing "!" ring in the HUD (494), and 21 scattered pixels |
| side | 3,877 (all HUD) | 4,857 (4,844 HUD) | the HUD ring at another moment, and 13 scattered pixels |

Every fish was 4 studs on average from where its Root would put it, and is drawn exactly where 0 draws it. A fish
drawn even a stud off would change thousands of pixels in one place. What is left (21 and 13 pixels out of 3.07
million) is edge anti-aliasing: the same place reached through a different chain of CFrame sums.

(A first A/B, `ab.json` and `r2-ab-*`, ran straight after a pass with 0, with the clock frozen. Every Root already sat
on its lap, so the fold had nothing to carry and that test showed nothing either way. Kept only as a record.)

### What this decides

- **`Config.Perf.TankRootStill` is 1 in the file.** -10 % CPU and 50 → 59 fps wherever tanks are in view on the heavy
  bench, nothing visible, every reader checked (63/63). 0 is round 1 exactly, if it is ever needed.
- Round 1 measured "roots still" as worth about 5 ms (`benchmark-after.md`, the split: roots ~5 ms, joints ~6-7). It
  came in at 4-6 ms, so the Roots were most of it. The fish's parts still all move round the lap through the joint, so
  the joints' share (~6-7 ms) is still there. Less of it needs fewer parts a fish: the skinned mesh of section 1, an
  art task.

## 5. The skinned tank fish prototype (NULLROOM r2, local only, nothing uploaded)

**Merge or skin?** Skin. Section 1's census settles it: no segment carries more than one welded piece, and every welded
piece is a Neon `_Glow` twin on a segment that isn't Neon. A part has one material, so merging the welded pieces into
their segments would take the glow off. The jointed segments (16 a fish on the bench's mix) are each really keyed by the
swim, so the count only moves if the parts become bones.

**What a skinned tank fish is:** the invisible Root (anchored in the tank, as now) → **one Motor6D** `Rig_<first part>`
→ **Body** (one skinned MeshPart, SmoothPlastic, the vertex colours) holding **one Bone a jointed part**, named as the
part, at its pivot, parented as the rig's parts; and **Glow** (one skinned MeshPart, Neon) welded to Body, moved by the
same bones. **3 parts a fish instead of ~28** on the bench's mix. The one Motor6D off the Root is kept on purpose: r1's
lap fold and the first part's swim key still go through it, so `TankRideController` needs no change for the lap.

**The pipeline (all on Hugo's PC, nothing uploaded):**
1. `tools/blender/skin_export.py` (headless Blender 5.2): the creature's game GLB (`art/creatures/<Id>/game/`, the file
   the live meshes were uploaded from) → one GLB with an armature (a bone a rig part, unturned, at the rig's pivots), a
   joined **Body** and a joined **Glow** (exactly the objects the rig's `Glow` lists, as `FishModel` makes Neon). Every
   corner is weighted 1.0 to its own part's bone (a `_Glow` twin to its part's): no automatic weights, so each part
   stays as rigid as it is on a Motor6D. Same export settings as `voxel_kit.py --export`.
2. `tools/perf/round2/skin_meshes.py` reads that GLB back and **checks it against the game GLB, triangle by triangle**:
   place, normal, colour and bone of every corner. Then it writes Roblox's own skinned mesh files
   (`tools/perf/round2/rbxmesh_skin.py`, "version 4.00": vertex colours, bones, one weight a corner, subsets of at most
   26 bones) into Studio's content folder, `rbxasset://ridefish_skin/<Id>/{Body,Glow}{,.gold,.rainbow}.mesh`, the
   variants baked by `local_meshes.py`'s own rules (gold by lightness; the rainbow cut across the body by the same
   planes). The layout of the files was checked against Studio's own 4.01 files (`tools/perf/round2/mesh_layout.py`).
3. In Studio, `AssetService:CreateMeshPartAsync(Content.fromUri("rbxasset://ridefish_skin/..."))` gives the MeshPart,
   and the bench's script (`tools/perf/round2/skin_bench.luau`) adds the Bones.

**Results so far:**
- **All 83 kinds** go through steps 1-2 in **about 2 minutes in all** (1.5 s a kind). In every one, the worst gap
  against the game mesh is **0.0000 studs in place, 0.0001 in a normal, 0 in colour**. Blender's round trip moves a
  colour by up to one step in 255 (its colours pass through bytes in sRGB); step 2 puts back the game mesh's own colour,
  each being the nearest of the creature's dozen or so. Every bone comes out unturned.
- Roster: **131 meshes** (83 bodies, 48 glows), 1,403 parts today, 1,114 bones in all. Three kinds have more than 26
  bones (up to 41) and two (AuroraJelly, GiantSquid) need a second subset in a mesh. The writer does this.
- **Studio, Edit (spike):** a local version-4.00 skinned mesh loads **skinned**: `HasSkinnedMesh` is true on the body and
  on the glow made from `rbxasset://`, and no Bones come with it (the script makes them).

### The bench: today's 136 tank fish against their skinned twins

`tools/perf/round2/skin_bench.py` (its head says how to run each part) on `bench.py`'s heavy lobby: the same 136 tank
fish (the bench's 14 kinds, Big to Colossal, Gold and Rainbow alternating), each swapped in place for its skinned twin
(same kind, size, variant, lap and Root place), and back. The rigid ones are kept aside while the twins show, so both
sides are the very same fish. Variants are baked on both sides (the bench's rigid fish take this PC's local baked meshes,
`Baked`; the twins take `ridefish_skin/*.gold|.rainbow.mesh`). `TankRootStill` 1 (in the place) on both sides. The bones
swim through the bench's client script (the controller's keys, beat, jaw, reach and view cull, still on a held clock),
the root joint through the controller as always. Checked live: all 136 twins set up, about 900,000 bone turns written
in one stretch, the largest 28°. Raw JSON in `tools/perf/results/round2/skin-*.json`.

**Census of the 136 tank fish** (`skin-census.json`):

| | Parts | Motor6Ds | Welds | Bones |
|---|---|---|---|---|
| today | 3,824 | 2,206 | 1,482 | 0 |
| skinned | **408** (136 × Root, Body, Glow) | **136** | 136 | 2,206 |

**The stops** (`skin-stops-{rigid,skin}-{1,2}.json`; two passes of all five stops each way, in alternating order, 20 s
windows; means of the two passes):

| Stop | CPU ms a frame | main | workers | physics ms | moving primitives | GPU ms a frame | fps | 1 % low | frame p95 ms |
|---|---|---|---|---|---|---|---|---|---|
| lobby | 47.5 → **30.3** (-36 %) | 15.8 → 9.9 | 27.4 → 16.5 | 7.2 → 4.7 | 4,438 → **1,013** | 4.9 → 6.1 | 58.2 → 59.9 | 35.3 → 42.2 | 19.8 → 18.4 |
| tanks | 44.8 → **26.7** (-40 %) | 14.8 → 9.0 | 26.0 → 14.2 | 7.0 → 4.4 | 4,502 → 1,068 | 5.3 → 6.2 | 58.3 → 60.0 | 36.0 → 47.3 | 20.2 → 18.2 |
| hero | 43.7 → **28.8** (-34 %) | 15.1 → 9.8 | 24.5 → 15.3 | 6.8 → 4.5 | 4,507 → 1,077 | 4.7 → 6.1 | 59.4 → 60.0 | 36.3 → 43.1 | 19.2 → 18.3 |
| orbit | 48.6 → **30.3** (-38 %) | 16.1 → 10.1 | 28.2 → 16.4 | 7.1 → 4.5 | 4,456 → 1,053 | 5.0 → 6.2 | 57.1 → 60.0 | 35.4 → 46.6 | 20.9 → 18.4 |
| glow (no tank in reach) | 17.8 → 18.2 | 5.7 → 5.6 | 9.1 → 9.6 | 1.4 → 1.5 | 570 → 572 | 5.8 → 6.2 | 60 → 60 | 49.3 → 51.4 | 17.8 → 17.8 |

The passes don't overlap: lobby CPU 46.3 and 48.8 rigid, 31.1 and 29.5 skinned. **About 17 ms of CPU a frame goes**
wherever the tanks are in view: the main thread loses about 6 ms (fewer parts to move and draw-prepare each frame) and
the worker threads about 11 ms (the physics step 7 → 4.5 ms, and the engine's per-part work: moving primitives 4,440 →
1,050). **The GPU pays about 1.2 ms a frame** (5 → 6 ms) for the skinning. That is the only cost, and the GPU here has
room. The Lua heap doesn't move (about 880 MB either way). With nothing to win at the glow stop, it is the control.

**The toggles** (`skin-toggles-*.json`; rigid then skinned, three times at each camera, 12 s windows), CPU ms a frame:

| Camera | rigid (three windows) | skinned | 1 % low fps, mean |
|---|---|---|---|
| lobby | 45.8, 46.4, 46.3 | 29.0, 29.6, 29.2 | 38.8 → 48.6 |
| tanks | 44.9, 41.2, 45.1 | 27.4, 26.1, 26.9 | 40.8 → 45.5 |
| hero | 44.0, 42.7, 44.3 | 28.7, 28.2, 27.8 | 42.2 → 48.3 |
| awaySea (all tanks behind the camera, the control) | 17.8, 17.9, 18.0 | 18.6, 17.9, 19.9 | 50.5 → 50.3 |

**Read this with one caveat.** Studio's window had stopped redrawing during this run (the known trap: every capture
was one stale frame; it needs a Studio restart). The engine still stepped and rendered, and both sides ran under the
same condition in the same session, so the comparison holds. But the fps sit near 60 on both sides (round 2's own
rigid-side fps was 59 with the window drawing, so this is close), and the absolute GPU figures may be low. The
CPU, physics and part counts are the solid numbers. To confirm, rerun `stops` once Studio draws again.

### What would still look different (to confirm with the stills below)

The triangles are proven the same (above), and each part stays as rigid as it is now, so the shape and colour of a
still fish can't change. These can:
1. **Gold and Rainbow in the live game.** Only the base meshes are uploaded. In the published game a variant is a
   **tint per part** (`Variants.apply`: gold by each part's lightness; the rainbow a hue per part along the body, turning
   slowly on each client). A one-mesh fish has one Color, so a tint would turn the whole fish one colour. A skinned
   roster therefore needs **baked Gold and Rainbow meshes uploaded** too (`skin_meshes.py` already bakes them, by
   `local_meshes.py`'s rules, as Hugo's PC shows them today). And the live rainbow's slow turn goes: a baked
   gradient stands still. **Silver** has no baked mesh anywhere yet (always a tint): it needs a bake rule and its own
   uploads, or it goes one flat grey.
2. **The variants' sparkles** go on the biggest part (`Variants` `sparkle`, a box emitter on its surface). Today that is
   the biggest segment; on a skinned fish it is the whole Body, so the sparkles spread over the whole fish's box
   instead of one segment. Same rate. Fixable by sizing the emitter (or an attachment's) to the old biggest segment.
3. **Culling by box:** a skinned part is culled by its own box, which may not follow its bones as a long serpent curls.
   That would show as a fish popping at the screen's edge. To check by eye on the serpents (EmberSerpent, Mosasaurus).
4. **Code that reads parts by name** (all outside the tank's swim): the saddle welds to a segment (only on ridden
   fish), and AnimController drives wild and ridden rigs by Motor6D. The prototype is tank fish only. A tank fish that
   becomes a ridden land fish is rebuilt rigid by the server today, so that path is untouched.

### The whole roster: cost estimate

| | Count | Time |
|---|---|---|
| Kinds to convert | 83 (all pass the exact check today) | **2 min** for all, by `skin_meshes.py` (Blender headless + check + local files) |
| Meshes | 131 (83 bodies, 48 glows; 1,114 bones; 3 kinds over 26 bones, handled) | (in the above) |
| Uploads, base only | **83** model uploads (one skinned GLB a kind: Body + Glow + armature) | about 1-2 min each by the connector on the Windows PC: **2-3 h** |
| Uploads with baked Gold and Rainbow (needed, point 1) | **249** (83 × 3) | **6-8 h**, or about an hour with an Open Cloud key (none yet) |
| ... and baked Silver | **332** | **8-10 h** by hand |
| Game code: a skinned template path in `FishModel`, the tank swim and AnimController setting `Bone.Transform` (their `joint()` takes a Motor6D only), `Variants` per mesh, the sparkle box | about 1 day | then the tank-ride check (63 steps) and a full check |
| Look check, kind by kind | 83 solo A/Bs by script (`skin_bench.py solo`) | **2-3 h**, unattended |

So the first step, **tank fish only, base meshes, variants baked**, comes to about **2-3 days of agent work plus 6-8 h of
uploads** on the account that owns the place. Wild and ridden fish could follow with the same meshes (AnimController
needs the same Bone path). Every changed creature after that needs its skinned upload again (×3 with the variants).

**Uploading the skinned GLB is untested here.** The local files are Roblox's own mesh format, written by script. The
upload path is Studio's 3D importer (or Open Cloud) taking the skinned GLB. It should give the same skinned MeshParts
with Bones, but that wasn't tried: an import uploads for good, and this task was local only. The first real upload
should be one kind, checked against its local twin by the solo A/B.

### The ownership snag

From `tools/creatures/install.py`: *"The assets are private to the account that uploaded them (the user's, 165352993).
Another account's Studio gets 'Requester does not have permission for Asset' for every one until the owner shares them
with it"*, and *"A published game needs real assets (owned by the publishing account, or a Roblox group both accounts
are in)"*. And from `docs/Handoff.md`: *"Recommended: one Roblox group both accounts are in, the 82 models uploaded to it
once, the game published under it."* Hugo's PC can't upload at all today (no Open Cloud key, the plugin's
`CreateAssetAsync` "not available yet"), so the skinned uploads, 83 to 332 of them, would go through the Windows PC's
account. **Decide the owner before the first upload** (the account that publishes, or a group both are in), because
uploads can't be moved to another owner afterwards, and 249+ is a lot to redo.

### Not done yet: the stills and the frozen A/B

Studio's window stopped redrawing before any picture could be taken (every capture the same old frame, for hours),
and only a Studio restart has fixed that before. So there are **no pictures yet** in `~/Pictures/Ride a Fish/perf/round2/`,
and "nothing visible changes" is so far only the triangle-by-triangle proof above, not a picture. After a restart, all
of it is one sitting (about 60 min):

    python3 tools/perf/round2/skin_meshes.py            # only if Studio updated itself (the content folder is per version)
    python3 tools/perf/bench.py install && python3 tools/perf/round2/skin_bench.py install
    python3 tools/perf/bench.py play && python3 tools/perf/bench.py cmd '{"kind":"build"}'
    python3 tools/perf/round2/skin_bench.py stills      # lobby / tanks / side, frozen, every joint and bone at one key:
                                                         # rigid, skinned, rigid again (the noise floor), diffs beside them
    python3 tools/perf/round2/skin_bench.py solo        # Megalodon, EmberSerpent (Rainbow), Kraken (Gold), BlueWhale:
                                                         # close side and front stills at three keys, both ways, diffs
    python3 tools/perf/round2/skin_bench.py stops       # the numbers again with the window drawing (fps, GPU)
    python3 tools/perf/bench.py stop && python3 tools/perf/round2/skin_bench.py remove && python3 tools/perf/bench.py remove
