# Progression 2: a longer Underworld with an end, auras 13 and 14, lands 11-15

Back to [progression](progression.md), [the endless Underworld](endless.md), [auras](auras.md), [the dive](the-dive.md).

Hugo, 2026-12-06: *"we need bigger progression, add 2 more auras. In the underworld it should last a little longer than
all the stages, now having an end. At the end design an animated portal."*

**State: numbers only, nothing in the game changed.** Every number below is Claude's proposal (NULLROOM mission
"Ride a Fish update", task d1), worked out from the game's own Config and from the map. Hugo has the final say. No
existing price changes. The portal's look is another task's work; this note only says where it stands and how much room
it has there.

## The short of it

1. **The Underworld:** it gets about 2.2 times longer and ends at a neck, with the portal standing across it. The lane
   runs 7,230 studs (about 39 s of riding), where the longest stage today is the Coral Reef at 32 s. That is
   **1.2 times the longest stage** in riding time. The endless loop stops after its second lap, at that lap's first
   neck. The loop's code stays in, and two dials bring endless back.
2. **Auras 13 and 14:** **Hadal x14** (emerald) and **Maelstrom x16** (gold), costing **$120T** and **$400T**. A
   typical free player buys them at about **16.5 h and 24.5 h**. Today the last thing they can buy is seahorse 12, at
   13.5 h.
3. **Nothing else has to grow.** Each landing refills the meter, so a longer Underworld costs riding seconds and hops,
   not Oxygen, and no hour moves. There are two optional extras with their pacing effects: a one-time reward at the
   portal, and seahorse levels 13 and 14. Claude would leave out the second unless lands 11-15 come (the long
   option there includes them).
4. **The portal site:** the Underworld's first neck, as it stands in lap 2. It is **474 studs wall to wall** (469 at
   the narrowest point), the walls stand **about 415 to 490 studs over the floor**, and the floor is at **2,668 m**.
   The closing barrier behind the portal must reach the surface height (y 14), the same as the side barriers.
5. **Lands 11-15, retuned (w5, 2026-12-07):** needs x3.4, 2.6, 2.6, 3.2, 2.0 a land (land 15's usual fish 684B, was
   149B), earnings x1.5 a land, land 15 at **+10h 56m** on top of the Underworld (14h 41m in all) for a typical free
   player who claims the Index. See the section of that name. The original b1 text follows.
   **Lands 11-15** (task b1, its own section below): the Underworld's fish, reused past the portal, with each land's fish
   needing and paying a land factor more. There are two options. **Moderate** (x2 a land, subs 10 to 14) puts land 15
   at **17h 55m** for a typical free player, **+13 h** on top of the Underworld. **Long** (x3 a land, plus seahorse 13
   to 16 and aura 15) puts it at **32h 45m**, **+28 h**.

## 1. The Underworld's new length and its end

### Every stage today

There are two ways to measure a stage, and the answer changes with the one used. The map generator lays each land
out with a fixed length (`tools/map/greybox.py`, `LANDS`). The game measures the lane along its true middle in 3D
(`Lane.luau` adds up the distances between the path's points, so slopes and bends count). That second measure is
`Lane.S`, the one the herd and the loop use. Riding seconds = length / the land's ride pace (`Config.LandPace` x
`Speed.Ride` 1.6, which is the middle of the land's ridden speeds). "Last" means seconds, so both seconds columns are
given:

| Land | Generator length | Lane length (game, `Lane.S`) | Ride pace, studs/s | Seconds (generator) | Seconds (game) | Floor depth, m |
|---|---|---|---|---|---|---|
| 1 Shallows | 1,000 | 1,001 | 73.6 | 13.6 | 13.6 | 46 to 80 |
| 2 Coral Reef | 2,500 | 2,844 | 88.0 | **28.4** | **32.3** | 80 to 189 |
| 3 Kelp Forest | 2,500 | 2,807 | 96.0 | 26.0 | 29.2 | 189 to 320 |
| 4 Shipwrecks | 2,500 | 3,160 | 104.0 | 24.0 | 30.4 | 320 to 496 |
| 5 Open Blue | 2,500 | 3,168 | 131.2 | 19.1 | 24.1 | 496 to 739 |
| 6 Twilight | 2,500 | 3,295 | 144.0 | 17.4 | 22.9 | 739 to 957 |
| 7 Midnight | 2,500 | 3,581 | 160.0 | 15.6 | 22.4 | 957 to 1,219 |
| 8 Vents | 2,500 | 3,120 | 166.4 | 15.0 | 18.7 | 1,219 to 1,564 |
| 9 Bone Graveyard | 2,500 | **3,837** | 179.2 | 14.0 | 21.4 | 1,564 to 1,870 |
| 10 The Underworld, as built | 2,500 | 3,318 | 185.6 | 13.5 | 17.9 | 1,870 to 2,224 |

The longest stage in riding time is the **Coral Reef: 28.4 s by the generator's length, 32.3 s by the game's**. Its
fish are the slowest after the Shallows. The longest in distance is the Bone Graveyard, at 3,837 game studs. The
Underworld as built is the shortest of lands 2 to 10 in time. Its fish are the fastest, so its 2,500 studs pass in
13.5 to 18 s.

### Where the loop could stop

The loop (`Config.Endless`) repeats the Underworld's stretch from z 20,628 to z 23,068: 2,482 generator studs, 3,299
game studs per lap. Each lap is shifted (-224, -354.1, +2,440) from the one before. The Underworld has three inner necks
(its narrow places between rooms), at generator s 21,617, 22,354 and 22,842. Each of them, and the end of each lap, is
a place the lane could end:

| Where it ends | Generator length | Seconds | Game length | Seconds | Against the Coral Reef (time) |
|---|---|---|---|---|---|
| Today, loop off (the built end) | 2,500 | 13.5 | 3,318 | 17.9 | 0.48 / 0.55 |
| Lap 1, first neck | 3,099 | 16.7 | 3,934 | 21.2 | 0.59 / 0.66 |
| Lap 1, second neck | 3,837 | 20.7 | 4,967 | 26.8 | 0.73 / 0.83 |
| **B: the end of lap 1** (`Laps` 1, no new code) | 4,973 | 26.8 | 6,607 | 35.6 | 0.94 / 1.10 |
| **A: lap 2, first neck (chosen)** | **5,582** | **30.1** | **7,233** | **39.0** | **1.06 / 1.21** |
| Lap 2, second neck | 6,319 | 34.0 | 8,266 | 44.5 | 1.19 / 1.38 |
| The end of lap 2 | 7,456 | 40.2 | 9,906 | 53.4 | 1.42 / 1.65 |

**Chosen: A, the end at lap 2's first neck.** It is the shortest end that is longer than every stage under both
measures, by 6% and 21% in time, which reads as "a little longer". It is also the narrowest neck in the Underworld,
469 studs at its narrowest, so a portal fills it best. And it has the fewest props near it: 13 within 60 studs, where
the other necks have 113 and 184.

**B, the end of lap 1, is the cheaper fallback.** It needs only `Laps` 1, with the loop's code as it is. But it is 6%
*shorter* than the Coral Reef by the generator's measure (10% longer by the game's). Its end is 592 wide and flares to
625 just before, so it is not a clean neck. **B still ends in the open:** the built end wall (the map's tail past z
23,068) is put away in lap 0 while the loop is on (`FishService` `putTailAway`), and nothing goes into the last lap. So
B needs the same unseen barrier and back wall as A. All it saves is the lane cut.

### The end point (A)

- Lap 0 numbers, where the server folds every place back to (`Endless.fold`): lane middle (3,062.3, -1,959.8,
  21,227.3), generator s 21,616.7.
- In the world (lap 2 = lap 0 plus 2 shifts): **(2,614.3, -2,668.0, 26,107.3)**. Its depth on the gauge is **2,668 m**.
  Today's deepest is about 2,224 m.
- From the Underworld's start that is 7,233 game studs. The lap's start blends over 400 studs (`Blend`) and the neck is
  599 past it in z, so the blend does not move the end.
- The lowest floor on the way is -2,668. That is far above `FallenPartsDestroyHeight` (-20,000) and its `Spare`.

### What replaces the endless loop

The loop's code stays and only its numbers change. `Config.Endless.On` stays 1.

- **`Laps` 44 -> 2.** This dial already exists: "at most this many laps ... and the lane ends as it does today".
- **A new dial, say `EndAt` = 21,227:** the lap-0 z of the neck where the last lap stops. With 0, the last lap runs
  whole to `To`, which is today's behaviour. Behind this one number, the code must cut three things at that z in the
  last lap:
  - the lane (`Endless.lane`), so the herd's stream and `Lane.Length` stop at the portal;
  - the copies a player's machine shows (`Endless.copies` and `nearest`), so nothing of lap 2 shows past the portal;
  - the flags.
- **Endless comes back with `Laps` 44 and `EndAt` 0.**
- The odds ramp (`OddsMinute` 1% a minute past the built end) stays. At the portal it has reached only about +0.4%
  (3,900 studs past the built end at 175 studs/s). Nothing to change.
- Fallback B needs `Laps` 1 and the closing pieces (above). Its end point is (2,776.2, -2,577.3, 25,508.0), 2,577 m.

## 2. Auras 13 and 14

The live curve, from `Config.Aura.Prices` and `Shared/Auras`. The x20 table in [auras](auras.md) is older than the
2026-12-01 tuning.

| Tier | Name | Multiplier | Price | Step |
|---|---|---|---|---|
| 9 | Ember | x7 | $100B | x2.5 |
| 10 | Urchin | x8 | $350B | x3.5 |
| 11 | Abyss | x10 | $15T | x42.9 |
| 12 | Leviathan | x12 | $50T | x3.33 |
| **13** | **Hadal** | **x14** | **$120T** | **x2.4** |
| **14** | **Maelstrom** | **x16** | **$400T** | **x3.33** |

- **Multipliers:** today's steps are +0.5 (tiers 1 to 6), +1 (7 to 10) and +2 (11, 12). The next two continue
  the last step: x14, x16. Another option is x15, x18, a +3 step for a bigger feel at the top. In the model it changes
  no hour, because late in the game coins come from the fish. **Past `Oxygen.Cap` (50B; the typical player passes
  it at about 12.5 h, before aura 13):**
  - taming is 1.5 times slower from the Cap on (`Tame.CapSlow`), with or without the new auras;
  - more max adds at most 5% seconds on a fish (`Config.pastCap`).

  So auras 13 and 14 make neither worse. What their Oxygen buys is holding the biggest catches sooner: a Colossal
  Rainbow of the Underworld's top fish needs up to 351B, and the typical player has about 100B at 16 h and 230B at
  24 h. The sim does not model taming or seconds on a fish.
- **Prices:** 14 takes the last step again (x3.33), and 13 is a little gentler (x2.4). The waits for a typical player:
  - aura 13 comes **2h 56m** after seahorse 12;
  - aura 14 comes **8h 04m** after that;
  - the late game's waits today are 1.6 to 2.2 h between buys from aura 11 on.

  $100T / $300T would make those waits 2h 28m and 6h 10m. The two new tiers are meant as the long goals after
  everything else.
- **Colours:** no tier today is green, and none is a deep gold.

| Tier | Name | Main | Second (40% toward white) | Blurb (for `Tier.Blurb`, a placeholder) |
|---|---|---|---|---|
| 13 | Hadal | `#00E676` (0, 230, 118), emerald | (102, 240, 173) | "a deep green glow wells up from below" |
| 14 | Maelstrom | `#FFC400` (255, 196, 0), gold | (255, 220, 102) | "a whirlpool of light turns round you" |

  The gold sits between Lantern (orange, 255, 110, 0) and Storm (yellow, 247, 255, 0). It needs checking beside both on
  the green hub. If it reads too close to either, Maelstrom could cycle through all twelve tier colours instead. That
  would be new code, and the call is Hugo's after a look-check.

**When they are bought** (`tools/balance/pacing_sim.py`, median of 24 runs, free, no Index):

| Profile | Underworld | Aura 12 | Seahorse 12 | **Aura 13** | **Aura 14** |
|---|---|---|---|---|---|
| typical | 4h 54m | 11h 21m | 13h 34m | **16h 30m** | **24h 34m** |
| learning | 6h 17m | 13h 39m | 16h 00m | 19h 13m | 28h 14m |
| quick | 4h 07m | 9h 54m | 11h 59m | 14h 45m | 22h 22m |
| Starter pack | 3h 54m | 10h 16m | 12h 25m | 15h 25m | 23h 33m |
| Devourer pack | 38 min | 3h 01m | 4h 47m | 7h 09m | 13h 52m |

Nothing before aura 13 moves: every land and every other buy lands where it does today. The other price pairs tried
(typical):

| Aura 13 / 14 prices | Aura 13 | Aura 14 |
|---|---|---|
| $100T / $300T | 16h 02m | 22h 12m |
| **$120T / $400T (chosen)** | **16h 30m** | **24h 34m** |
| $150T / $450T | 17h 08m | 26h 04m |
| $165T / $550T (x3.33 both) | 17h 27m | 28h 11m |

**What else has a row a tier** (for whoever builds it):

- `Auras.Tiers`;
- `Config.Aura.Prices`;
- `Auras.Sheets` and `Auras.Pictures`, with an empty entry each;
- the shop's cards;
- `AuraVolume`'s ramps, which run "from the tier a thing comes in to tier 12". Tiers 13 and 14 need a top of their
  own, or the ramps clamped at 12 plus one new piece each. That is a look question for the look-check.

## 3. Other numbers: the minimum, and two options

**Nothing has to grow.** The sim has no distance: it reaches a land when the player holds its fish. In the game,
every landing refills the whole meter (`Oxygen.Refill` 1). So a longer Underworld costs riding seconds and hops, never
more Oxygen, and the hours above do not move with it.

The fish stay as they are, as Hugo asked on 2026-11-25: no stronger fish, no different Oxygen, the same roster
the whole way down. No existing price changes.

| Option | The numbers | Pacing effect (typical, with auras 13/14 as chosen) | Claude's take |
|---|---|---|---|
| **O1. A one-time reward at the portal** | 4,650,000,000 Oxygen (1 x the Underworld's commonest need: a fifth of what a land's Index set pays, `Index.SetOxygen` 5), no coins. Once per player, so it needs a saved flag (one more field in a save part) | Modelled 10 min after reaching the Underworld (5h 04m). Every later buy comes 7 to 49 min sooner: seahorse 10 6h 35m (from 6h 42m), seahorse 12 12h 46m (from 13h 34m), aura 13 15h 41m (from 16h 30m), aura 14 23h 58m (from 24h 34m). Half the reward (2.33B) moves them about half as much (seahorse 12 13h 07m, aura 13 16h 01m) | Only if the portal leads nowhere yet. If it opens the next areas (Lands 11-15, below), the next area is the reward |
| **O2. Seahorse levels 13 and 14** | 2.4M/s for $250T, 3.6M/s for $800T. Each also needs a `Train.Robux` price (today's last is 799: say 999 and 1,299), a `CoinFallback` (x20 on: about 10Qi and 200Qi) and a Robux product in `Products.Upgrades` | Aura 13 16h 30m, seahorse 13 21h 37m, aura 14 29h 07m, seahorse 14 41h 42m. The gap after the Underworld grows from a median of 107 to 131 min | Not now. It stretches the last buy from about 24 h to about 42 h and adds Robux products, for Oxygen that buys nothing new once the Underworld is held. **With lands 11-15 it does buy something: part of the long option there** |
| O3. Better odds deeper in | `OddsMinute` up from 1% | At the portal the ramp gives +0.4%. Even x10 gives about +4% on Big and up and on the colours, about +0.4% on income | Leave as is |

## 4. Where the portal stands

At A, lap 2's first neck. All the lap-0 numbers below were read off the saved place's parts, and each one is the same
in lap 2 plus the two shifts.

- **Lane middle:** lap 0 (3,062.3, -1,959.8, 21,227.3); world (2,614.3, -2,668.0, 26,107.3). The lane heads toward
  -x and +z there, about 45 to 55 degrees off +z. It bends, so take the facing from the lane's line in the game,
  not from this note.
- **Width:** **474 studs wall face to wall face** (the generator's path width; 469.4 at its narrowest, 8 studs further
  on). The place's parts cut along a z line agree with this, give or take 50 depending on the heading used. Check it in
  Studio with a raycast across the lane before placing.
- **Walls:** on the rider's right (the low-x side), the tops are about 416 studs over the floor. On the left, about 488.
  The side barriers stand a few studs behind each face and reach **y 14**, so they are 2,680 tall at this site.
- **Room for the portal:** a ring of about 300 studs outside and 230 inside, standing on the floor with its middle
  about 160 over it. That leaves about 85 studs to each wall and 100+ to the lower wall top. Riders and fish pass at the
  herd's heights, well inside 230.
- **What closes the lane behind it:**
  - an unseen barrier across the neck, about 480 wide (into both walls), from under the floor to y 14;
  - a seen back wall from the floor to the wall tops, so the empty lap behind does not show through.
- **Flags:** the neck already has a line of flags (lap 0 z 21,190 to 21,270), and they are copied into lap 2. Either the
  portal stands 40 to 80 studs past them (the flags as its gate), or the last lap leaves them out.
- **Fallback B:** at the end of lap 1, (2,776.2, -2,577.3, 25,508.0), 592 wide, flaring to 625 30 studs before. Walls
  are about 415 and 470 over the floor.

## Lands 11-15

Hugo, 2026-12-06: *"bigger progression"*. Five lands follow the portal: **11 Starfall Trench, 12 Clockwork Deep, 13
Inside the Beast, 14 Glitch Sea, 15 Golden Core.** Numbers only (NULLROOM task b1). Nothing in the game changed, and no
live number moves. Every number here is Claude's proposal, from `tools/balance/pacing_sim.py --lands`. Hugo picks one of
the two options, or neither.

### How a new land is gated

The rules are the same as for lands 1 to 10. There is no new reward type (Hugo, 2026-12-01).

- **A land is reached** when you hold its usual fish (the median Normal plain need of its commonest rarity) and have
  caught two of its own fish. Oxygen comes from the seahorse and the aura, the same as now.
- **The sub** (tier N carries you to land N + 1) needs tiers 10 to 14. Without the sub, each land swum past its reach
  makes a catch 30% slower (the sim's `TRAVEL`).
- **The fish are the Underworld's nine, reused**: Brimstone Eel, Cinder Ray, Hellfin Shark and Infernal Angler
  (Legendary), Abyssal Watcher, Hellmaw, Ringbearer and Totality (Mythic), and The Devourer (Secret, not spawned). The
  mix is the Underworld's own, Legendary 88 and Mythic 12. Each new land has its own copies of them.
- **The land factor is the one new dial.** A fish caught in land N needs and pays **Factor x** what it does in the
  Underworld. Income is need x 0.025 a second, so its income, sale price and Index reward all follow it. The dial
  could be `Config.LandOxygen`, a list with 1 for lands 1 to 10. It partly undoes e1's "the land costs nothing
  itself", but only past the portal. **A tamed fish must remember its land's factor in the save**, the way it
  remembers its size and colour.

Lands 2 to 10 step about x7.2 a land in need, with seahorse levels and auras keeping up. Past the Underworld the seahorse
ladder is nearly flat (1M, then 1.6M a second), so a x7 step does not work: run with x7.2 a land and nothing else
new, the typical player reaches land 12 at 22h 18m, land 13 at 93 h, and land 14 not within 120 h. The two options
take smaller steps.

### The two options

| | **Moderate** | **Long** |
|---|---|---|
| Land factor, lands 11 to 15 | **x2 a land**: 2, 4, 8, 16, 32 | **x3 a land**: 3, 9, 27, 81, 243 |
| Subs 10 to 14 | $10T, $15T, $30T, $60T, $120T | $10T, $30T, $100T, $300T, $1Qa |
| Seahorse levels | none new | **13 to 16**: 2.4M/s $250T, 3.6M/s $600T, 5.4M/s $1.5Qa, 8.1M/s $4Qa |
| Auras | 13 and 14 as above (x14 $120T, x16 $400T) | 13, 14 and **15: x18, $1.5Qa** |
| Land 15 reached (typical, free) | **17h 55m** (+13h 01m on the Underworld) | **32h 45m** (+27h 51m) |
| Median wait between buys, Underworld to land 15 (typical) | 57 min (worst 2h 46m) | 83 min (worst 4h 24m) |
| New rows to build | fewer | more: 4 seahorse levels with Robux products, 1 aura |

The sub prices are about 45 minutes of the tank's income at the moment the player can first hold the sub's land, the
same kind of rule as `Config.Sub`'s comment gives for tiers 1 to 6, a little dearer (there 23 to 41 minutes). The new seahorse levels continue O2's x1.5 Oxygen step, at
about x2.5 in price.

**Needs and what the fish give** (the usual fish is a Normal plain Hellfin Shark's 4.65B; income per second for a
Normal plain fish):

| Land | Moderate: needs | Hellfin Shark pays | Long: needs | Hellfin Shark pays |
|---|---|---|---|---|
| 10 The Underworld (today) | 4.65B | $116M/s | 4.65B | $116M/s |
| 11 Starfall Trench | 9.3B | $233M/s | 14.0B | $349M/s |
| 12 Clockwork Deep | 18.6B | $465M/s | 41.9B | $1.05B/s |
| 13 Inside the Beast | 37.2B | $930M/s | 126B | $3.14B/s |
| 14 Glitch Sea | 74.4B | $1.86B/s | 377B | $9.42B/s |
| 15 Golden Core | 149B | $3.72B/s | 1.13T | $28.2B/s |

The Mythics (17B to 19B in the Underworld) scale the same way. A Colossal Rainbow Devourer, the hardest catch, needs
351B in the Underworld, 11.2T in the moderate Golden Core and 85T in the long one.

### Hours to reach each land

Median of 24 runs, no Index, no offline pay. *Free* means three free players: typical, learning (slower) and quick.
*Paid* means the typical player who buys a pack at the start: Starter or Devourer. Lands 1 to 10 are the same as today
in both options (the Underworld at 4h 54m typical).

**Moderate (x2):**

| Land | Needs | typical | learning | quick | Starter (paid) | Devourer (paid) |
|---|---|---|---|---|---|---|
| 10 The Underworld | 4.65B | 4h 54m | 6h 17m | 4h 07m | 3h 54m | 38 min |
| 11 Starfall Trench | 9.3B | 6h 05m | 7h 58m | 5h 03m | 5h 05m | 1h 07m |
| 12 Clockwork Deep | 18.6B | 8h 11m | 10h 43m | 6h 49m | 7h 11m | 1h 54m |
| 13 Inside the Beast | 37.2B | 10h 54m | 14h 07m | 9h 06m | 9h 53m | 3h 50m |
| 14 Glitch Sea | 74.4B | 13h 56m | 17h 49m | 11h 42m | 12h 53m | 6h 29m |
| 15 Golden Core | 149B | **17h 55m** | 23h 14m | 15h 02m | 16h 54m | 10h 20m |
| *Land 15, on top of the Underworld* | | **+13h 01m** | +16h 57m | +10h 56m | +12h 59m | +9h 43m |

**Long (x3):**

| Land | Needs | typical | learning | quick | Starter (paid) | Devourer (paid) |
|---|---|---|---|---|---|---|
| 10 The Underworld | 4.65B | 4h 54m | 6h 17m | 4h 07m | 3h 54m | 38 min |
| 11 Starfall Trench | 14.0B | 7h 11m | 9h 26m | 5h 57m | 6h 11m | 1h 30m |
| 12 Clockwork Deep | 41.9B | 11h 18m | 14h 41m | 9h 27m | 10h 19m | 4h 17m |
| 13 Inside the Beast | 126B | 16h 28m | 21h 05m | 13h 52m | 15h 30m | 8h 55m |
| 14 Glitch Sea | 377B | 23h 13m | 30h 02m | 19h 47m | 22h 16m | 15h 35m |
| 15 Golden Core | 1.13T | **32h 45m** | 41h 54m | 27h 38m | 31h 42m | 24h 59m |
| *Land 15, on top of the Underworld* | | **+27h 51m** | +35h 37m | +23h 32m | +27h 47m | +24h 21m |

Each land on top of the Underworld (typical): moderate +1h 11m, +3h 17m, +5h 59m, +9h 01m, +13h 01m; long +2h 16m,
+6h 23m, +11h 34m, +18h 19m, +27h 51m. A pack helps less the deeper you go. Past the Underworld, Oxygen comes from
hours on the seahorse, and a pack's boost is long over by then.

### What gets bought, and when (typical)

| Moderate | | Long | |
|---|---|---|---|
| sub 9 | 5h 26m | sub 9 | 5h 26m |
| sub 10 | 6h 24m | seahorse 10 | 6h 42m |
| seahorse 10 | 7h 08m | sub 10 | 7h 26m |
| aura 11 | 7h 54m | aura 11 | 8h 03m |
| sub 11 | 8h 32m | seahorse 11 | 9h 25m |
| seahorse 11 | 9h 41m | aura 12 | 10h 51m |
| sub 12 | 10h 56m | sub 11 | 11h 29m |
| aura 12 | 11h 18m | seahorse 12 | 12h 33m |
| seahorse 12 | 12h 34m | aura 13 | 13h 53m |
| sub 13 | 13h 56m | seahorse 13 | 16h 01m |
| aura 13 | 14h 28m | sub 12 | 16h 44m |
| aura 14 | 17h 03m | aura 14 | 18h 22m |
| sub 14 | 17h 54m | seahorse 14 | 20h 24m |
| | | sub 13 | 23h 11m |
| | | aura 15 | 24h 25m |
| | | seahorse 15 | 26h 24m |
| | | seahorse 16 | 30h 35m |
| | | sub 14 | 32h 44m |

- **Today, live**, the last buy is seahorse 12 at 13h 34m. With auras 13 and 14 as proposed, it is aura 14 at 24h 34m.
  The new lands pay more, so in both options auras 13 and 14 come sooner than that (moderate 14h 28m and 17h 03m).
- **Moderate ends its list at about 18 h**: land 15 and sub 14 come together. That is sooner than auras 13 and 14
  alone would end it (24h 34m), but it has five lands in it, not one more aura. **Long ends at about 33 h.**
- **The waits:** today, after the Underworld, the median wait between buys is 107 min. The new lands fill that space:
  moderate 57 min, long 83 min. Long's worst wait is about 4.4 h, just before land 15.
- **After land 15** neither option has anything left to buy. What is left is the Golden Core's big sizes and colours
  (11.2T or 85T for a Colossal Rainbow Devourer), and the Index.
- In moderate, sub 10 comes before seahorse 10, so seahorse 10 moves from 6h 42m to 7h 08m. Nothing before the
  Underworld moves in either option.

### Ride pace

Today's `Config.LandPace` ends 104, 112, 116, and it goes on by 4 a land. It is the
same in both options, because pace is not what sets the hours. Ride pace = LandPace x `Speed.Ride` 1.6:

| Land | LandPace | Ride pace, studs/s | Seconds per 1,000 studs | Seconds for 2,500 generator studs |
|---|---|---|---|---|
| 10 The Underworld (today) | 116 | 185.6 | 5.4 | 13.5 |
| 11 Starfall Trench | 120 | 192.0 | 5.2 | 13.0 |
| 12 Clockwork Deep | 124 | 198.4 | 5.0 | 12.6 |
| 13 Inside the Beast | 128 | 204.8 | 4.9 | 12.2 |
| 14 Glitch Sea | 132 | 211.2 | 4.7 | 11.8 |
| 15 Golden Core | 136 | 217.6 | 4.6 | 11.5 |

The lands' lengths are g1's work (`docs/design/new-lands.md`, not written yet as this goes in). Their seconds are
length / ride pace, as in the table in section 1. A fish's speed comes from its home land's pace
(`Config.LandPace[fish.Home]`). So a reused Underworld fish swims at 116 unless the game gives it the pace of the land
it swims in. That is the same code question as the land factor.

### What each option needs built (rows, for whoever builds it)

- **Both:**
  - the land factor (`Config.LandOxygen` or similar), and a saved field on each tamed fish;
  - `Config.LandPace` 11 to 15;
  - `Config.ZoneMix` rows 11 to 15 (Legendary 88, Mythic 12);
  - `Config.Sub.Prices` 10 to 14, plus the sub's land titles and stand cards;
  - the roster's spawn for lands 11 to 15, which today is by each fish's `Home`;
  - auras 13 and 14 switched on (`Config.Aura.More` 1).
- **Long, as well:**
  - seahorse levels 13 to 16 in `Config.Train.Levels`, each with a `Train.Robux` price, a `CoinFallback` and a
    product in `Products.Upgrades`, as O2 lists;
  - aura 15 (x18, $1.5Qa): its row in `Auras.Tiers`, its price, its sheets and pictures, its shop card, its
    `AuraVolume` ramp and a colour.

### Things to know

- **`Oxygen.Cap` (50B):** moderate's lands 14 and 15 need more than the Cap, and long's lands 13 to 15 do (land 12 is
  just under it, at 41.9B). A fish that needs more than the Cap still lasts its full base seconds: `Config.secondsOn`
  floors the "more max" bonus at 1, the same as the Underworld's Colossal Rainbows today. There is no bonus for holding
  more than it needs. Taming is 1.5 times slower for anyone at or past the Cap (`Tame.CapSlow`). **The sim models
  neither riding seconds nor taming**, so the real hours past the Cap could run a little longer.
- **Paid** here means packs only. Robux seahorse levels (`Train.Robux`) are not modelled.
- **Section 3, updated:**
  - O1 (a portal reward) is not needed if the portal leads to land 11: the next land is the reward.
  - O2 (seahorse 13 and 14) said "not now" because the extra Oxygen bought nothing new. With lands 11 to 15 it does
    buy something, and it is part of the long option, with 15 and 16.
- **A pacing sim, not play.** Nothing here has been played.

## Lands 11-15, retuned (w5, 2026-12-07)

> **Correction and options (x3, 2026-12-07; [index-rewards](index-rewards.md)):** the hours below hang on the Index's
> **first catches** (`Index.FirstOxygen`), not on its sets. In the sim the sets of lands 11 and 12 are hardly ever
> done, and those of 13-15 come after land 15. The +10h 56m stands. A player who never claims needs +49 h. Version B
> of index-rewards (branch `index-tune-b`, not merged) trims the Index and refits `LandFactor` to 2.25, 4.45, 7.9,
> 13.4, 22.4: +10h 56m claiming, +11h 51m never claiming.

Hugo after his playtest: *"Progression for fish in these areas isn't right: these fish earn way too much while not
costing enough oxygen. Calculate for approx 10-12 hours completion time, with fish progressing in oxygen in each
area."* NULLROOM w5, second round, after review. The change is in `Config.luau`, a DRAFT like every second-dive number,
and it is off with `Config.SecondDive.On`, so nothing live moves. Lands 1 to 10 are unchanged.

**How "10-12 h" was read:** from reaching the Underworld (the portal is at its end) to reaching land 15. That is a
typical free player who **claims the Index**: the Index is on (`Config.Index.On` 1), and its set rewards are the main
Oxygen past the portal. A land's whole set pays 5 times its usual fish's need. **Result: +10h 56m.** The whole game
to land 15 is **14h 41m**. If Hugo meant the whole game in 10-12 h, say so, and the factors come down.

"Reaching" a land is the sim's gate: you hold its usual fish (the median Normal plain need of its commonest rarity,
here a Legendary) and have caught two of its own fish. The Golden Core goes on for ever, so "finishing" it can only
mean reaching it. Holding its dearest fish is a separate column.

(The first round, pushed as `1175807d`, aimed at a player who never claims the Index. With claims it gave +1h 41m,
and it lowered the needs. The review sent it back.)

### What changed (Config only)

| | Before (b1's Moderate, on main until w5) | Now |
|---|---|---|
| `Config.LandFactor` (what a land's fish need) | 2, 4, 8, 16, 32 | **3.4, 8.8, 23, 73.5, 147** (steps x3.4, 2.6, 2.6, 3.2, 2.0) |
| `Config.LandIncome` (what they earn, as a share of what the need would bring) | (none: 1) | **0.44, 0.26, 0.15, 0.069, 0.052**: earnings x1.5 a land |
| Rare bases (`OxygenBase`), as a share of the land's usual need | 1B each: 0.52 | 1.34B to 1.40B: **about 0.72** |
| Epic bases, as a share of the land's usual need | 780M to 820M: 0.73 to 0.78 | 880M to 930M: **about 0.84 to 0.89** |
| Land 15's usual fish needs | 149B | **684B** (x4.6) |
| Ruinback (land 15's dearest) needs | 624B | **2.87T** |
| Land 15 reached, typical, claiming the Index | 7h 19m (+3h 34m) | **14h 41m (+10h 56m)** |
| Land 15 reached, typical, never claiming | 18h 16m (+13h 22m) | 54h 08m (+49h 14m) |

- **Every fish of lands 11 to 15 now needs more than before,** from about x1.7 in land 11 up to x4.6 in land 15. Each
  land's cheapest fish needs 1.4 to 2.5 times the land before's usual fish. Before, it was 1.04 to 1.08.
- **Why the steps are uneven:** each land's set pays 5 times its usual need, and the lands' sets differ: land 13 has
  9 kinds and one Mythic, land 14 has 6. The steps were searched (coordinate search, `--index`, earnings x1.5) so
  that the **hours** per land come out even and land 15 comes at about +11 h. Equal steps (x2.8 a land) gave land
  14 in 1h 22m and land 15 in 4 h.
- **Earnings:** each land's fish earn 1.5 times the land before's fish of the same rank (before: 2 times), against
  needs about 2.7 times. So every fish earns far less for what it needs. Land 15's usual fish earns $889M/s for a
  684B need; before, $3.72B/s for 149B.
- **`LandIncome` is the one new name.** It is a tuning dial inside the one income sum (`Config.incomeOf`), not a new
  reward. Income was need x `PerRequired` for every fish, so no existing number could lower these lands' earnings
  without lowering their needs too. Sale prices, the tank, the HUD and the Index's coins (first catch and set) all go
  through it. **Hugo to confirm** this against his "tune existing variables" rule.

### Hours to reach each land (claiming the Index)

Median of 24 runs, with every Index reward claimed at once, no offline pay and no Robux. *Paid* means a typical
player who buys that pack at the start.

| Land | Needs (usual fish) | typical | learning | quick | Starter (paid) | Devourer (paid) |
|---|---|---|---|---|---|---|
| 10 The Underworld | 4.65B | 3h 45m | 4h 55m | 3h 01m | 2h 44m | 32 min |
| 11 Inside the Beast | 16.3B | 5h 06m | 6h 57m | 4h 09m | 4h 10m | 1h 12m |
| 12 Starfall Trench | 42.2B | 7h 10m | 9h 40m | 5h 52m | 6h 07m | 2h 07m |
| 13 Glitch Sea | 109B | 9h 55m | 13h 32m | 8h 08m | 9h 07m | 4h 45m |
| 14 Clockwork Deep | 353B | 12h 16m | 16h 11m | 9h 50m | 11h 20m | 6h 41m |
| 15 The Golden Core | 684B | **14h 41m** | 19h 51m | 11h 44m | 14h 06m | 8h 42m |
| *Land 15, on top of the Underworld* | | **+10h 56m** | +14h 56m | +8h 43m | +11h 23m | +8h 10m |

Each land on top of the land before (typical): 1h 20m, 2h 04m, 2h 45m, 2h 21m, 2h 25m.

**A player who never claims the Index** (the sim's old "free" player) is much slower: land 11 at +2h 47m, 12 at
+6h 50m, 13 at +12h 44m, 14 at +28h 16m and 15 at **+49h 14m** (54h 08m in all). Past the portal the seahorse and
the aura give at most about 16B an hour, and the Index's sets give far more. The Index's claim is free and the game
points at it, so the claiming player is the target here.

### Each land's fish (Normal plain, claiming the Index)

"Earns" is coins a second in the tank. "Held" is when the typical player first holds that fish's need.

| Land | Cheapest | Needs | Earns | Usual fish needs | Dearest | Needs | Earns | Held (typical) |
|---|---|---|---|---|---|---|---|---|
| 10 The Underworld | Cinder Ray (Legendary) | 3.45B | $86M/s | 4.65B | Totality (Mythic) | 19.0B | $475M/s | 5h 15m |
| 11 Inside the Beast | Gut Lamprey (Rare) | 11.7B | $129M/s | 16.3B | Deepwhale (Mythic) | 66.3B | $729M/s | 7h 30m |
| 12 Starfall Trench | Star Minnow (Rare) | 30.6B | $199M/s | 42.2B | Tidemare (Mythic) | 167B | $1.09B/s | 10h 00m |
| 13 Glitch Sea | Pixel Fish (Rare) | 78.2B | $293M/s | 109B | Missing Whale (Mythic) | 437B | $1.64B/s | 12h 22m |
| 14 Clockwork Deep | Wind-up Minnow (Rare) | 257B | $444M/s | 353B | Maelstrom (Mythic) | 1.43T | $2.47B/s | 30h 30m |
| 15 The Golden Core | Gold Flake Fish (Rare) | 492B | $640M/s | 684B | Ruinback (Mythic) | 2.87T | $3.73B/s | after 40 h |

Before this change, land 11's cheapest fish needed 5B and earned $125M/s. Land 15's cheapest needed 80B and earned
$2B/s. Land 15's Ruinback needed 624B and earned $15.6B/s.

The Mythics of lands 14 and 15 are held long after the land is reached. They are the Golden Core's long tail, as its
loop is.

### What gets bought after the Underworld (typical, claiming the Index)

| Buy | Time |
|---|---|
| sub 9 | 4h 22m |
| seahorse 10 | 5h 22m |
| aura 11 | 6h 17m |
| seahorse 11 | 8h 14m |
| aura 12 | 9h 57m |
| seahorse 12 | 11h 50m |

The last buy is about 3 h before land 15.

**Waits between buys get long after the Underworld.** For the claiming player, the median wait from the Underworld to
land 15 is **85 minutes**. Between the first hour and the Underworld it is 10 minutes. For a player who never claims,
it is 135 minutes after the Underworld, against 13 minutes before. Only six things are left to buy past the portal.
The new lands themselves are the progress there.

### Riding times (w1's longer lands)

The sim now counts riding past the portal in seconds. Each catch in a land costs the ride from the sub's drop: to the
portal (7,233 studs of the Underworld, 39 s), then through each land before it. A land of riding counts as one land of
the sim's `TRAVEL`, which is 24.4 s, the average of lands 2 to 10. Lane lengths come from
`art/map/areas/second/path.json` after w1, measured as the game measures them (3D). The pace is `LandPace` 116 x
`Speed.Ride` 1.6 = 185.6 studs/s:

| Land | Lane, game studs | Riding seconds |
|---|---|---|
| 11 Inside the Beast (with the Beast's Mouth) | 4,519 | 24.3 |
| 12 Starfall Trench | 3,692 | 19.9 |
| 13 Glitch Sea | 3,449 | 18.6 |
| 14 Clockwork Deep | 3,545 | 19.1 |
| 15 The Golden Core (built stretch; each loop lap is 2,048 more) | 3,484 | 18.8 |

### Things to know

- **The hours now hang on the Index's rewards**, its first catches most (`Index.FirstOxygen` 0.2; x3's correction above). If that number changes, these
  lands' hours change with it. Re-run the sim.
- **`Oxygen.Cap` (50B):** the Mythics of lands 11 and 12, and every fish from land 13 on, need more than the Cap. Taming is 1.5 times
  slower past it (`Tame.CapSlow`), and the sim does not model that, so the real hours may run a little longer.
- **Shared bases:** some second-dive kinds share a base with another kind (for example Hellfin Shark and ERROR
  Angler, both 310M). That is from m2 and unchanged. Their Normal plain needs all differ, because the land factor
  differs, and the Luau cross-check found no two of the 119 kinds alike.
- **A pacing sim, not play.** The sim assumes every Index reward is claimed the moment it is earned.

### How to make these numbers again

```
python tools/balance/pacing_sim.py --hours 40 --buys --lands live --index    # the target: claiming the Index
python tools/balance/pacing_sim.py --hours 120 --buys --lands live           # never claiming
python tools/balance/pacing_sim.py --hours 40 --lands live --index --rev 21834c33   # before w5
python tools/balance/pacing_sim.py --hours 40 --lands live --index --factor 2.8,7.84,22,61.5,172   # other factors (LandIncome stays Config's)
```

`--lands live` reads the second dive from Config as it stands:
- the 36 kinds (Zone 11 to 15);
- `LandFactor` and `LandIncome`;
- ZoneMix rows 11 to 15;
- the subs, seahorse levels and auras that are actually sold;
- travel past the portal in riding seconds.

`model.need_of` applies `LandFactor`, as `Config.requiredOf` does.

## Not known

- The map numbers come from the census of `~/Documents/RideAFish/ride-a-fish-map.rbxl`, saved 2026-11-25 00:11
  (`~/.cache/e1/census/`). `Config.Endless` was measured on that place too. If the Team Create place has changed since,
  the loop's own check (`Near`) turns the loop off. In Studio, see that `EndlessLaps` on Net's folder is non-zero
  before trusting any number here.
- The seconds are ride pace only. Real dives add hops and red fish. The ratios between stages hold, but the seconds
  do not.
- The pacing is a model (`pacing_sim`), not play. Nothing here has been played.

## Questions for Hugo

1. The end: **A** (about 39 s, 1.2 times the longest stage, needs a small cut in the loop's code) or **B** (about
   36 s by the game's measure, 27 s by the generator's; no cut in the loop's code, the same closing pieces)?
2. Auras 13 and 14: **Hadal x14, $120T, emerald** and **Maelstrom x16, $400T, gold**? Or x15 / x18?
3. What does the portal do when you reach it: a reward once (O1), the way to the next areas, or nothing yet?
4. Lands 11-15: **moderate** (x2 a land, land 15 at about 18 h, nothing new but subs) or **long** (x3 a land, land 15
   at about 33 h, with 4 more seahorse levels and aura 15)? *(Superseded 2026-12-07 by Hugo's "10-12 hours": see
   "Lands 11-15, retuned".)*

## How to make the numbers again

```
python tools/balance/pacing_sim.py --hours 48 --buys --more-auras 14:120e12,16:400e12
python tools/balance/pacing_sim.py --hours 48 --buys --packs "" --more-auras 14:120e12,16:400e12 --portal 4650000000:0:600
python tools/balance/pacing_sim.py --hours 48 --buys --packs "" --more-auras 14:120e12,16:400e12 --more-seahorse 2400000:250e12,3600000:800e12
python tools/balance/pacing_sim.py --hours 40 --buys --lands moderate
python tools/balance/pacing_sim.py --hours 60 --buys --lands long
```

`--lands moderate|long` adds lands 11 to 15 from the sim's `LADDERS` (factors, subs, seahorse levels, auras).
`--factor` and `--more-subs` try other factors and sub prices. Without `--lands`, nothing changes.
`--more-auras mult:price,...` adds tiers past the last. `--more-seahorse oxygen:price,...` adds seahorse levels.
`--portal oxygen:coins:delay` gives a one-time reward that many seconds after the Underworld is reached. None of them
changes Config. Without these flags the sim gives exactly what it did before (Underworld 4h 54m, seahorse 12 13h 34m).
The lane lengths and the site come from the census's `Dive.Path` (s, x, y, z, w) and `parts.tsv`. They were added up
with a few lines of Python: plain sums over those two files, not kept.
