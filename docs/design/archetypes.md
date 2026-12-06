# Archetypes and speed per fish

What makes one fish different from another to ride: its own speed, and its passive archetypes. Hugo's request,
2026-11-12. **Built (2026-11-12):** the per-fish table (speed and archetypes), the `Archetype` attribute on every
fish, and all six passives with their feedback, measured by a scripted playtest in Studio
([the numbers](../playtests/2026-11-12-archetypes.md)). **Not done:** nobody has played them by hand yet, the
motion on a bite and a smash is a stand-in until the partner's animations ([Animation hooks](#animation-hooks)),
and the rules and numbers are still Claude's proposals for Hugo to confirm or change (`Config.Archetype`, and on
the sandbox's N panel).

**Fewer abilities (Hugo, 2026-11-13):** the table was handed out again. 51 of the 82 fish now have no ability, and
31 have one (three of those have two). How the six abilities work is unchanged. See
[Fewer abilities](#fewer-abilities-2026-11-13).

**More that fit (Hugo, 2026-12-06):** "give the fish special traits fitting their archetype if they fit it as well,
such as whales being breakers. Also why is infernal megalodon not predator? can you distribute better". The caps of
10 Predators and 8 Breakers are gone. 25 more fish in lands 1 to 10 have a trait and two more have a new one (rows
marked 2026-12-06 below), and 17 more in the second dive (in `Config.FishStats`). Every whale and colossus is now a Breaker, every angler and big-jawed hunter a
Predator (the Molten Megalodon, which is what "infernal megalodon" was read as, included), and the armoured fish and
slow giants are Tanks. Still kept: Commons and Uncommons have none, a fish has two at most, a fish with two is never
its land's fastest, Frenzy only comes with Predator, and no speed changed. The Void Whale went from Tank to Breaker (it
ties the Midnight's fastest, so it gets one only). Every land now has two or three eaters (one in lands 1, 11 and
14). `python tools/creatures/check_archetypes.py` checks the rules and prints a land-by-trait table. The rarity table
under [Who gets what](#who-gets-what) is the 2026-11-13 one.
**Open (say the word):** the Uncommons that fit, left without because Uncommons still have none: Stingray (Leaper),
Sea Turtle (Tank), Parrotfish (Breaker: it crunches coral), Lionfish (Predator), Sea Lion (Leaper), Barracuda (Fast),
Flying Fish (Leaper).
**What it changes besides the ride:** a Breaker gets Oxygen for every prop it breaks, so the 7 new Breakers in lands
1 to 10 mean more Oxygen on those rides. Wild Tanks and Breakers at least 40 long also break props as they swim
(`Config.breaks`).

Related: [riding feel](riding-feel.md), [progression](progression.md) ("What else makes a fish different": the eight
traits proposed earlier; this note takes four of them up), [the reference](../reference/ride-a-dino.md).

## Decided (Hugo, 2026-11-12)
- **Speed is set by hand, one number a fish.** No rarity formula, no home-land factor (the x1 to x1.90 by land of
  earlier the same day is removed, and so are the rarity multipliers and the species' 0.92 to 1.08).
- **Variants stay, smaller and the same for every fish:** Gold x1.1, Rainbow x1.2 (`Config.Speed.Gold`,
  `Config.Speed.Rainbow`). Hugo wrote "rainbow and gold 1.1x and 1.2x"; read as the rarer Rainbow getting the bigger
  one. To flip them, swap the two numbers.
- **The size roll stays out.**
- **Archetypes are passive:** no click and no ability button, they just happen while you ride. At least fast fish,
  predators that eat other fish, and breakers that smash props without losing speed.
- **Commons and Uncommons normally have none.** Exceptions are allowed, such as a few small, quite fast Rares.
  Higher rarities do cooler things or combine archetypes. **Changed 2026-11-13, see the next section:** a higher
  rarity no longer means an ability.
- Deeper fish may be faster on the whole, but only because each is set so.

## Fewer abilities (2026-11-13)
Hugo's feedback after the archetypes were built: too many fish had abilities.
- **Most fish have none**, and that includes Legendaries, Mythics and Secrets. A rare fish does not need one.
- **An ability only where it is the real animal's signature**, and only on the most fitting fish.
- **Fewer Predators and Breakers,** and fewer fish with two abilities. A couple may keep more than one.
- **A high-tier fish must not be overpowered.**
- No new archetypes, and the six work as built.

The targets (the boss chat's numbers) and what the table holds now:

| | Before | Target | Now |
|---|---|---|---|
| Fish with no ability | 20 | at least 45 | **51** |
| Predators | 39 | at most 10 | **10** |
| Breakers | 23 | at most 8 | **6** |
| Tanks | 20 | | **7** |
| Leapers | 17 | | **4** |
| Fast | 15 | | **5** |
| Frenzy | 6 | | **2** |
| Fish with one ability | 21 | | **28** |
| Fish with two | 25 | at most 6 | **3** |
| Fish with three | 15 | at most 2 | **0** |
| Fish with four | 1 | none | **0** |

How it was handed out (Claude's choices, for Hugo to change):
- **One eater a land, where the land has an obvious one:** Reef Shark, Dunkleosteus, Great White, Goliath Grouper,
  Orca, Liopleurodon, Mosasaurus, Megalodon, Hellfin Shark (lands 1 to 8 and 10), and The Devourer. The Bone
  Graveyard has none.
- **Breakers are the fish with a tool or the mass for it:** the Humphead Wrasse's bump, the Sawfish's saw, three
  whales (Blue, Galleon, Phantom) and the Kraken.
- **The three with two:** the Megalodon and The Devourer (Predator with Frenzy: a Frenzy only works with a
  Predator, so it always counts as two) and the Blue Whale (Tank and Breaker).
- **Not overpowered:** a fish with two abilities is never the fastest of its land. The Blue Whale (84) is the
  slowest Mythic by 20. The Megalodon (112) is slower than the Molten Megalodon (122), which has none.
  **The Devourer's speed is lowered from 150 to 128**, the only speed changed: it was the fastest fish and had
  four abilities. Now the Underworld's fastest is the Hellmaw (130, no ability), its eater is the Hellfin Shark
  (118), and the fastest fish of all is the Ember Serpent (138, Fast only).
- **Fast by its number only:** many quick fish lost Fast and kept their speed (Xiphactinus, Dakosaurus, the
  serpents). Fast stays on five: Swordfish, Giant Squid, Wraith Eel, Storm Serpent, Ember Serpent.

Each fish that keeps an ability has its one line of reasoning in the Why column of [Every creature](#every-creature).
`python tools/creatures/check_archetypes.py` checks the ids and these targets.

**Open from this pass:**
1. **Flying Fish as a Leaper?** It is the obvious leaper, but it is an Uncommon and Uncommons stay without. Left
   without. Say the word and it gets Leaper.
2. **One fish is the fastest of its land and has an ability:** the Mosasaurus (110, Predator; the Void Whale, a
   Secret, ties it). Left, as "the star of the deep". Lower it a little if it reads as too strong.
3. **The sandbox's F list** (`SandboxController`, `TRY_OUT`) still names the Giant Sea Bass as its Tank and the
   Dunkleosteus as its combo. Both ride fine, but the first now has no ability and the second only Predator.
   Steller's Sea Cow (Tank) and the Blue Whale (Tank, Breaker) would put that back. Not this pass's file.

## The single source
`Config.FishStats` in `src/shared/Config.luau`: one row a creature, `{ Speed = 70, Archetype = "Predator" }`.
- `Speed`: studs a second, ridden, no variant. A wild fish swims at 0.85 of it (`Herd.SpeedShare`), as before.
- `Archetype`: `""` for none; more than one comma-separated, no spaces (`"Predator,Breaker"`). The ids are the keys
  of `Config.Archetype`.
- `Config.speedOf(fish, variant)` reads it: the fish's number, times 1.1 for Gold or 1.2 for Rainbow. Nothing else.
- The server (`FishService`) writes each fish's archetypes on its model as the **`Archetype` attribute** (a string,
  `""` for none). This is the hook for the passives and for the partner's animations: read it with
  `Config.archetypeOf(model)`; `Config.archetypesOf(fish)` gives the list and `Config.hasArchetype(fish, id)` asks
  for one.
- A creature with no row warns in the output and swims at `Speed.Base` (45) with no archetype. A misspelt id warns.
- The table below is written from the same rows. Change a number in Config and change it here.

## The archetypes
Six ids. One rule for all: **none takes away steering or the hop, and none makes a fish worse to ride than a plain
one** apart from its own speed number.

How strong an archetype is comes from the animal, not from a rarity formula: a fast fish's speed is its own number,
a predator eats what is smaller than itself (so a bigger one eats more), a breaker's hole is as wide as its body.

### Fast
The sprinter. Sailfish, tuna, the torpedo shapes.
- Its speed is its own high number in the table: the fastest of its land and rarity.
- **On top:** the burst when you land on it is bigger and lasts longer. `Ride.Surge` x1.15 (1.25 becomes about
  1.44) for `Ride.SurgeTime` x2 (0.5 s becomes 1 s). Hopping onto one feels like a launch.
- **As built:** every landing first dips the fish to 0.8 of its speed (the landing's slow-down, kept). A plain
  fish eases back to its speed and no further; a Fast one goes on past it to the burst as it recovers (the peak
  is about 1.3 s after the landing) and settles. Measured on a Swordfish: 67 (x0.80), then 121 (x1.44), then 84.
- **Reads as:** you land and it takes off. Speed lines, the view kicks wider, a louder whoosh, "LAUNCH!".

### Predator
It eats other fish. Sharks, the orca, the sea reptiles, anglers.
- **When:** while you ride it (not in a hop), swimming into a wild fish that is **no longer than 0.7 of its own
  length** (`Prey`), within 3 studs of its nose (`Reach`).
- **Never:** a fish with a rider, a fish another player's hop is reserved on, a fish in a tank.
- **What happens:** the fish is gone in a burst of bubbles. It is not lost to the sea: the herd's top-up puts a new
  fish into the emptiest stretch of the lane within a couple of seconds, away from players, as it does today.
- **What eating gives:** a burst of speed, x1.25 for 1.5 s (fading out over the last third), and **10% of your max
  Oxygen back**. So a predator is the fish you stay on longer: steer through the small fish and the meter holds.
- **Cooldown:** 2.5 s between two eats. This is what stops a predator clearing the lane of fish to hop to.
- **As built:** the server looks ten times a second for a wild fish within reach of the ridden fish's nose
  (`RideService.checkEat`, `FishService.prey`); a fish too strong for you doesn't eat. You can't steer up or
  down, so what you can eat is what swims at your height: the herd's band is 8 studs deep and the reach covers
  most of it.
- **Reads as:** a chomp, bubbles and a ring where the fish was, the nose lunges, the view kicks wider, a lurch
  forward with speed lines, "CHOMP! +10% air" by the rider, the ring jumps up.

### Frenzy (always with Predator)
The twist for the great sharks and the last monsters: eats chain.
- Each eat within 6 s of the last adds a stack, up to 3. A stack adds 0.08 to the burst (three: x1.49) and 0.5 s to
  its length. The cooldown is 1.2 s in place of 2.5.
- **Reads as:** every bite makes the next one bigger ("FRENZY x2", "x3", "x4", the chomp pitched higher each
  time, the view kicking wider). Miss for 6 seconds and it is back to one.

### Breaker
It breaks props and comes out faster. The swordfish's cousin with the saw, the whales, the armoured ones.
- **It breaks every prop, whatever its size** (Hugo, 2026-11-18). Other fish break a prop only when they are bigger
  than it (below, "Who breaks props").
- **Free smashing:** a prop never slows it and costs it no Oxygen (another fish just bigger than a prop drops to
  0.5 of its speed: `Props.Slow`, `Props.Cost`).
- **A wider hole:** 5 studs more reach than the others (`Reach`), so more of the prop comes down.
- **What breaking gives:** **Oxygen for the ride, for every prop broken**: 4% of max for a prop, 1% for a small one
  (grass, stones: `Oxygen`, `SmallOxygen`); and a short push, x1.12 for 1 s, at most once every 1.5 s
  (`Cooldown`). So for a breaker the props are the best line through a land, not the thing to steer round.
- **Walls:** a crash into a wall costs it half the usual speed and Oxygen (`Crash`). It still stops at the wall.
- **As built:** only the map's loose props break (`Lane.Props`). The lane's walls and terraces still stop a
  Breaker, as they stop every fish.
- **Reads as:** you aim at the coral on purpose and come out the far side faster: a rumble, bubbles, the body
  shudders, the camera shakes, "SMASH! +4% air".

### Tank
The calm giant. Turtles, whales, the sea cow, the fish that wait.
- **Oxygen drains at 0.65 of the usual** for what the fish needs (`Drain`), so you sit on it a good half longer.
- **Angry later:** the red part of the meter, where a fish slows and pulses, starts at 0.18 of the meter in place
  of 0.3 (`AngryAt` x0.6).
- Its speed number is usually low for its rarity. That is the trade: slow, and the fish you rest on.
- **As built:** what it takes to hold a fish at all (the number on its tag, and "too strong") is that fish's own
  (since task e1, 2026-11-20: base x rarity x size x colour, never the land; `Config.requiredOf`), Tank or not; the
  Tank only drains slower once you hold it. No archetype changes what a fish needs: `Config.SpecialOxygen`, the
  list of the ones that would, is empty. The tag's "holds N s" and the ring's seconds
  are the Tank's own.
- **Props:** since 2026-11-18 a Tank no longer breaks every prop. Like any fish it breaks the ones smaller than
  itself (below); most Tanks are big, so they still break a lot.
- **Reads as:** the ring barely moves. It has no moment of its own: the tag and the line under the ring say TANK.

### Leaper
The hop off it goes higher and further. Dolphins, rays, the serpents.
- `Jump.Apex` x1.3, the glide 20% faster, and 0.3 s more glide (the window grows by the same, so the drop is as
  long as it was).
- **Reads as:** you press hop and get thrown: more bubbles, the view kicks wider, "BIG HOP!". It reaches fish a
  plain hop does not.

### Who breaks props (Hugo, 2026-11-18)
Hugo: "little objects like grass should be breakable by any fish, and not slow you down at all. For bigger objects
make fish bigger than the object be able to break it, if only slightly bigger get slowed down by more than when way
bigger, try to match with model sizes. Breakers should be able to break any prop while gaining oxygen for the
current ride, and not slowing down at all."

It is one function, `Config.propBreak`, the same on the server (`PropService.hit`) and on the rider's screen
(`PropController`). It compares two **sizes**: the cube root of a box's volume, in studs (`Config.boxSize`).
- **The fish's** is the ridden fish's real body: its model's box times its kind's `BaseScale` times its rolled size
  (Tiny 0.7 to Colossal 3).
- **The prop's** is its bounding box, measured once by the server and kept on it (the attribute `PropSize`).

The rule, for a ridden fish going at least `Crash.MinSpeed`:
- **Small props** (`Props.SmallSize` = 12 or less: sea grass, stones, floor tiles) break for any fish, with no
  slow-down and no Oxygen cost.
- **A bigger prop breaks for a fish bigger than it.** The fish is slowed the more the nearer the two sizes are:
  just bigger, its speed drops to `Props.Slow` (0.5) and it pays `Props.Cost` (3% of max Oxygen); the slow-down
  eases off as the ratio grows (`SlowCurve` 1.5) and is gone at `Props.ClearRatio` (2.5) times the prop's size.
  Ratio 1.13 keeps 0.56 of the speed, 1.5 keeps 0.73, 1.8 keeps 0.84, 2 keeps 0.90. When one hit breaks several
  props, the biggest slow-down counts, and there is one at most every `Crash.Cooldown`.
- **A fish no bigger than the prop goes through it**, as before: stunned against it first (`Props.Stun`), then
  see-through, no slow-down after, no Oxygen.
- **A Breaker breaks every prop**, never slowed, and gets Oxygen for each (above).
- **One fish can be set by hand:** `Breaks = true` (every prop, with the size slow-down) or `Breaks = false` (only
  the small ones) in its row of `Config.FishStats`. No row uses it yet.
- Every rider in the hop and the glide goes through every prop.

Sizes as measured in Studio (grey-box 15): floor tiles 3-5, stones 4-7, sea grass 5-9, table coral 15-21, crates
21-35, anchors, bone pillars and fan corals 22-40, boulders, sea stacks, pillar and brain corals, tube clusters 26-51,
coral trees, anemones, reef walls, masts and kelp 37-91, skulls and ribs 65-77, the hulls 80-91. Fish at Normal size:
a Blue Chromis 6, a Clownfish 8, a Sawfish 17, a Reef Shark 23, a Great White 30, a Megalodon 52, a Blue Whale 59.
So a small fish breaks only grass and stones; a Reef Shark breaks table corals and is slowed hard doing it; a
Megalodon breaks most things but the kelp, skulls, ribs and hulls; a Colossal one breaks everything without slowing.
Measured: [the playtest](../playtests/2026-11-18-props-by-size.md).

**Wild fish** keep the old rule (`Config.breaks`, in `FishService`): a Tank, a Breaker, or a giant (its exported box
`Props.GiantVolume` = 12,000 cubic studs or more: the Kraken, the megalodons, The Devourer, the Blue Whale, the
Aurora Jelly, the Abyssal Watcher, the Galleon Whale), and only one at least `Herd.BreakLength` (40) long, when it is
inside a prop (`Props.WildBreaks`, 1). It gets no reward. `python tools/creatures/check_breaks.py` lists them.

### How you know before you hop on
A fish's tag has a small line under its name naming its archetypes, each in its own colour ("PREDATOR · BREAKER");
the same line sits under the air ring while you ride it. Wording and colours: `src/shared/Archetypes.luau`.
`ArchetypeFeel.Tags` 0 hides both.

## Who gets what
Since 2026-11-13 rarity doesn't decide it: a fish has an ability only where its animal is known for it.

| Rarity | Fish | None | One | Two |
|---|---|---|---|---|
| Common | 7 | 7 | 0 | 0 |
| Uncommon | 10 | 10 | 0 | 0 |
| Rare | 10 | 7 | 3 (Swordfish Fast, Dolphin Leaper, Sawfish Breaker) | 0 |
| Epic | 14 | 6 | 8 | 0 |
| Legendary | 23 | 13 | 9 | 1 (Megalodon) |
| Mythic | 8 | 5 | 2 (Kraken, Abyssal Watcher) | 1 (Blue Whale) |
| Secret | 10 | 3 | 6 | 1 (The Devourer) |
| All | 82 | 51 | 28 | 3 |

How many fish carry each: Predator 10, Tank 7, Breaker 6, Fast 5, Leaper 4, Frenzy 2. (Before: Predator 39,
Breaker 23, Tank 20, Leaper 17, Fast 15, Frenzy 6, and 20 fish with none.)

## Speeds
From **40** (Pufferfish, Boxfish) to **138** (Ember Serpent); a Rainbow Ember Serpent does about 166. The Devourer
was 150 until 2026-11-13 and is 128 now (see [Fewer abilities](#fewer-abilities-2026-11-13)); no other speed changed.

| Rarity | Slowest | Fastest |
|---|---|---|
| Common | 40 | 48 |
| Uncommon | 44 | 64 |
| Rare | 42 | 84 |
| Epic | 56 | 90 |
| Legendary | 62 | 118 |
| Mythic | 84 | 130 |
| Secret | 96 | 138 |

| Land | Slowest | Fastest | Average |
|---|---|---|---|
| 1 Shallows | 40 | 100 | 52 |
| 2 Coral Reef | 46 | 108 | 62 |
| 3 Kelp Forest | 52 | 112 | 70 |
| 4 Shipwrecks | 60 | 104 | 74 |
| 5 Open Blue | 76 | 135 | 91 |
| 6 Twilight | 70 | 108 | 90 |
| 7 Midnight | 74 | 110 | 98 |
| 8 Vents | 72 | 138 | 103 |
| 9 Bone Graveyard | 92 | 126 | 111 |
| 10 The Underworld | 100 | 130 | 116 |

The Shallows' Commons stay where the hop was tuned (40 to 48; they were 41 to 47). The numbers are Claude's, set by
the real animal and by where it lives, and none has been played.

## Every creature
All 82 in the creature registry (`src/shared/Creatures/`), by home land, then rarity, then speed. The Bobbit Worm
has a row but is kept out of the herd, and no land's mix has a Secret yet, as before.

| Creature | Rarity | Home land | Speed | Archetypes | Why |
|---|---|---|---|---|---|
| Blue Chromis | Common | 1 Shallows | 48 | none | A small darting schooling fish: the quick Common, by its number only |
| Sergeant Major | Common | 1 Shallows | 46 | none | A bold, busy damselfish: the plain first fish |
| Yellow Tang | Common | 1 Shallows | 45 | none | A steady reef cruiser |
| Butterflyfish | Common | 1 Shallows | 44 | none | An ordinary reef fish |
| Clownfish | Common | 1 Shallows | 43 | none | Stays by its anemone, a wobbly swimmer |
| Boxfish | Common | 1 Shallows | 40 | none | A rigid box paddling with tiny fins |
| Pufferfish | Common | 1 Shallows | 40 | none | Round and slow: the slowest thing in the sea |
| Flying Fish | Uncommon | 1 Shallows | 58 | none | Built to burst out of the water: fast for an Uncommon, by its number only |
| Stingray | Uncommon | 1 Shallows | 48 | none | Glides low over the sand |
| Cuttlefish | Uncommon | 1 Shallows | 47 | none | Hovers on its skirt |
| Sea Turtle | Uncommon | 1 Shallows | 44 | none | An unhurried glider: slow by its number, no trait |
| Seahorse | Rare | 1 Shallows | 42 | none | The slowest swimmer there is: the Rare you catch for the tank, not the ride |
| Reef Shark | Epic | 1 Shallows | 70 | Predator | The Shallows' hunter: the first fish that eats, so the trait is met early |
| Archelon | Legendary | 1 Shallows | 62 | Tank | A giant turtle: calm to sit on, and the meter barely moves |
| Pearl Serpent | Secret | 1 Shallows | 100 | Fast | The first Secret: a long quick serpent: the launch (2026-12-06) |
| Parrotfish | Uncommon | 2 Coral Reef | 50 | none | An ordinary grazer |
| Angelfish | Uncommon | 2 Coral Reef | 48 | none | Tall and showy, not quick |
| Lionfish | Uncommon | 2 Coral Reef | 46 | none | Drifts with its fins spread |
| Moray Eel | Rare | 2 Coral Reef | 58 | Predator | A lunging ambusher with two sets of jaws: it eats (2026-12-06) |
| Octopus | Rare | 2 Coral Reef | 54 | none | Jets in pulses: a plain Rare |
| Humphead Wrasse | Epic | 2 Coral Reef | 60 | Breaker | It really does crush coral with the bump on its head |
| Dunkleosteus | Legendary | 2 Coral Reef | 76 | Predator, Tank | A bite that sheared through bone, in a suit of armour: it eats, and the meter barely moves (2026-12-06) |
| Coral Dragon | Secret | 2 Coral Reef | 108 | Breaker | A reef come alive: it goes through the reef (2026-12-06) |
| Sea Lion | Uncommon | 3 Kelp Forest | 58 | none | Agile and playful: quick for an Uncommon, by its number only |
| Garibaldi | Uncommon | 3 Kelp Forest | 52 | none | An ordinary kelp fish |
| Leopard Shark | Rare | 3 Kelp Forest | 62 | none | A small harmless shark: a plain Rare |
| Giant Sea Bass | Rare | 3 Kelp Forest | 54 | Tank | A heavy, slow, gentle giant: the meter barely moves (2026-12-06) |
| Great White | Epic | 3 Kelp Forest | 82 | Predator | The shark |
| Steller's Sea Cow | Epic | 3 Kelp Forest | 56 | Tank | A gentle floating giant: slow, and the meter barely moves |
| Whale Shark | Epic | 3 Kelp Forest | 60 | Breaker | The gentle giant of the sharks: the mass of a whale, it goes through things (2026-12-06) |
| Dakosaurus | Legendary | 3 Kelp Forest | 88 | Predator | A sea crocodile built for the chase: the Kelp Forest's second eater (2026-12-06) |
| Kelp Wyrm | Secret | 3 Kelp Forest | 112 | Fast | Winds through the kelp: the launch (2026-12-06) |
| Barracuda | Uncommon | 4 Shipwrecks | 64 | none | A torpedo: the fastest Uncommon, by its number only |
| Hammerhead Shark | Rare | 4 Shipwrecks | 68 | none | A strong schooling shark: a plain Rare |
| Sawfish | Rare | 4 Shipwrecks | 64 | Breaker | A saw for a nose |
| Electric Ray | Epic | 4 Shipwrecks | 62 | none | A sluggish disc that waits: slow by its number, no trait |
| Goliath Grouper | Epic | 4 Shipwrecks | 60 | Predator | A heavy lump that gulps fish whole: the slow eater |
| Xiphactinus | Legendary | 4 Shipwrecks | 96 | Predator | The "bulldog fish", found with a whole fish inside it: it eats (2026-12-06) |
| Galleon Whale | Secret | 4 Shipwrecks | 104 | Breaker | A whale carrying a ship: it rams through whatever is in the way |
| Swordfish | Rare | 5 Open Blue | 84 | Fast | One of the fastest fish alive (the small, fast Rare) |
| Dolphin | Rare | 5 Open Blue | 76 | Leaper | The leaper: small, quick and loved (a trait on a Rare) |
| Orca | Epic | 5 Open Blue | 90 | Predator | The top hunter: big enough to eat most of what swims by |
| Manta Ray | Epic | 5 Open Blue | 78 | Leaper | A flier: it breaches, and its hop is a long glide |
| Helicoprion | Legendary | 5 Open Blue | 92 | Predator | The buzz-saw shark: it eats (2026-12-06) |
| Ginsu Shark | Legendary | 5 Open Blue | 94 | Fast | A fast slicing shark: the launch (2026-12-06) |
| Elasmosaurus | Legendary | 5 Open Blue | 86 | none | A long-necked, unhurried paddler: a plain Legendary |
| Blue Whale | Mythic | 5 Open Blue | 84 | Tank, Breaker | The biggest and the calmest: nothing stops it and the meter crawls; the slowest Mythic by far, which is the trade |
| Storm Serpent | Secret | 5 Open Blue | 135 | Fast | Lightning: the launch, and nothing else |
| Viperfish | Rare | 6 Twilight | 70 | none | A deep ambusher, all teeth: a plain Rare |
| Giant Squid | Epic | 6 Twilight | 86 | Fast | Jet powered |
| Goblin Shark | Epic | 6 Twilight | 78 | Predator | Its jaws shoot out: it eats (2026-12-06) |
| Liopleurodon | Legendary | 6 Twilight | 98 | Predator | The Twilight's big four-flippered hunter |
| Shonisaurus | Legendary | 6 Twilight | 92 | Breaker | A whale-sized ichthyosaur with no teeth: the mass to go through things (2026-12-06) |
| Otodus | Legendary | 6 Twilight | 96 | Predator | The Megalodon's older cousin, nearly all jaws: it eats (2026-12-06) |
| Lantern Leviathan | Mythic | 6 Twilight | 108 | none | A long lit serpent: quick by its number only |
| Aurora Jelly | Secret | 6 Twilight | 96 | Tank | A drifting jelly: slow for a Secret, and the meter barely moves |
| Frilled Shark | Epic | 7 Midnight | 82 | none | An eel of a shark: a plain Epic |
| Anglerfish | Epic | 7 Midnight | 74 | Predator | A lure and a mouth: it eats (2026-12-06) |
| Mosasaurus | Legendary | 7 Midnight | 110 | Predator | The star of the deep: the Midnight's eater |
| Livyatan | Legendary | 7 Midnight | 104 | Predator, Breaker | The killer sperm whale: a whale (it goes through things) that eats (2026-12-06) |
| Basilosaurus | Legendary | 7 Midnight | 102 | Breaker | A serpent whale: a whale, it goes through things (2026-12-06) |
| Kraken | Mythic | 7 Midnight | 104 | Breaker | A mass of arms that drags ships down |
| Void Whale | Secret | 7 Midnight | 110 | Breaker | A whale, dark and calm: a whale, it goes through things (Tank until 2026-12-06; it ties the land's fastest, so one only) (2026-12-06) |
| Sea Scorpion | Epic | 8 Vents | 84 | none | A paddling hunter with claws: a plain Epic |
| Giant Isopod | Epic | 8 Vents | 72 | Tank | An armoured crawler: slow, and it lasts (2026-12-06) |
| Megalodon | Legendary | 8 Vents | 112 | Predator, Frenzy | The biggest shark that ever was: every bite makes the next one bigger |
| Kronosaurus | Legendary | 8 Vents | 108 | Predator | Huge jaws, strong flippers: it eats (2026-12-06) |
| Anomalocaris | Legendary | 8 Vents | 96 | Leaper | The first big hunter, flying on its side flaps: a glider (2026-12-06) |
| Bobbit Worm | Legendary | 8 Vents | 90 | none | Bursts out of the sand (not in the herd yet) |
| Molten Megalodon | Mythic | 8 Vents | 122 | Predator | A Megalodon on fire: it eats, like the Megalodon (no Frenzy: faster than it) (2026-12-06) |
| Ember Serpent | Secret | 8 Vents | 138 | Fast | A serpent of fire: the fastest fish there is, and the launch |
| Wraith Eel | Legendary | 9 Bone Graveyard | 114 | Fast | A quick ghost |
| Grave Ray | Legendary | 9 Bone Graveyard | 104 | Leaper | A ghostly glider |
| Skull Angler | Legendary | 9 Bone Graveyard | 98 | Predator | An angler, still: a lure and a mouth: it eats (2026-12-06) |
| Grave Turtle | Legendary | 9 Bone Graveyard | 92 | Tank | A turtle, still |
| Bone Leviathan | Mythic | 9 Bone Graveyard | 126 | none | A racing skeleton: the Graveyard's fastest, by its number only |
| Halfbone Megalodon | Mythic | 9 Bone Graveyard | 124 | Predator | Half a Megalodon: still all jaws: it eats (2026-12-06) |
| Phantom Whale | Secret | 9 Bone Graveyard | 120 | Breaker | A ghost whale: it goes straight through things |
| Hellfin Shark | Legendary | 10 The Underworld | 118 | Predator | A shark from the Underworld: the last land's eater |
| Brimstone Eel | Legendary | 10 The Underworld | 116 | Fast | An eel of fire: the launch (2026-12-06) |
| Cinder Ray | Legendary | 10 The Underworld | 108 | Leaper | A burning glider |
| Infernal Angler | Legendary | 10 The Underworld | 100 | Predator | An angler, still: a lure and a mouth: it eats (2026-12-06) |
| Hellmaw | Mythic | 10 The Underworld | 130 | Breaker | The last land's monster: the fastest thing in the Underworld, and nothing stops it (2026-12-06) |
| Abyssal Watcher | Mythic | 10 The Underworld | 112 | Tank | It watches; it doesn't hurry |
| The Devourer | Secret | 10 The Underworld | 128 | Predator, Frenzy | The end of the list: the one that chains bites down there, so it is not also the fastest (was 150) |

## What Ride a Dino does
Looked up 2026-11-12 (web search; the guide pages themselves could not be opened from here, so this is from search
summaries and from our own [breakdown](../reference/ride-a-dino.md) of Hugo's recordings).

**Confirmed:**
- Its dinos differ by rarity, home zone, the stamina a dino requires (the number on its nameplate), and what it
  earns in the pen. Jumping to another dino refills stamina. (Guides: bloxron, 9to5gaming, bloxrant; our recordings.)
- Mutations exist (guides list Silver, Golden, Rainbow, Magma, Spectral) and sizes (Tiny to Giant). One guide says
  the game's own page states that a mutation boosts speed. Sizes change the stamina needed and the value (our
  recordings: Tiny x0.8, Big x1.2, Giant x1.5 of the required stamina).
- Its props are built of loose pieces that collapse when a big dino hits them (our map study).

**Not confirmed, and not found anywhere:**
- Any passive ability by species or rarity: nothing on a dino that eats others, that breaks props better than
  another, or that is a sprinter by kind. No guide found lists per-dino speeds or per-mutation speed multipliers.
- Whether breaking a prop gives or costs anything there.

So the archetypes here are our own addition, not a copy. What is copied is what the reference is known to do:
rarity and land carry the progression, variants are a small flat bonus on speed, props collapse.

## Open, for Hugo
1. **Gold and Rainbow:** Gold x1.1 and Rainbow x1.2 as read, or the other way round?
2. **The six archetypes and their numbers (all six are built now; who has them was cut down 2026-11-13):** right set? Tank and Leaper are Claude's additions to the three asked
   for (fast, predator, breaker); Frenzy is the twist for the top sharks. Any of them can be dropped by clearing it
   from the rows.
3. **What eating gives:** speed and Oxygen (proposed), or only one of them?
4. **The speeds:** to play. The first thing to check is the hop between a slow and a fast fish of one land, now
   that speeds inside a land differ more (the Open Blue: 76 to 135).
5. **Props for plain fish:** answered 2026-11-13, then again 2026-11-18 (Hugo): every fish breaks the small ones,
   and a bigger prop when it is bigger than it; a Breaker breaks all ("Who breaks props").

## How it is built
- **The server decides everything** (`RideService`): the eat (`checkEat`), the prop reward and the cheaper wall
  (`checkCrash`), the Tank's drain and red part (`Config.drainOf`, `Config.low`), the Leaper's longer window
  (`jump`), and what speed it allows (`checkSpeed`: a Fast fish's burst, and an eat's or a smash's while it
  lasts). `FishService.prey` picks the fish, `FishService.eat` removes it, and the herd's top-up puts a new one
  in.
- **The rider's client plays it:** the burst of speed (`RideController.boost`, on the server's "Boost"), the
  Fast launch (`launchShare`), the Leaper's hop (`JumpController`, `Config.hopOf`), and the feedback
  (`Controllers/ArchetypeController`, numbers in `Config.ArchetypeFeel`).
- **Every number is in Config:** `Config.Archetype.<Id>` (also reachable as `Config.<Id>`) and
  `Config.ArchetypeFeel`, all on the sandbox's N panel. In the sandbox **F** rides the next fish of a try-out
  list (one of each archetype, a combo, a plain Common, a Gold and a Rainbow).
- **Unchanged:** steering, the hop, the landing's x0.8 slow-down, angry mode (a Tank only starts it later).

## Animation hooks
For the partner's animations, the same pattern as `AngryStyle` and `Angry.Motion`. The stand-in motion is one
marked block in `RideController.drive`; set `ArchetypeFeel.Motion` to 0 when an animation plays instead.

| Moment | What to read | Stand-in today |
|---|---|---|
| Which archetypes a fish has | the fish's `Archetype` attribute (`"Predator,Breaker"`, `""` for none) | none |
| A bite | the fish's `Bite` attribute counts up by one (listen for the change); for everyone also `Net.Fx` `"Eat", player, fish, where, stacks` | the nose lunges down and back (`Lunge`, `LungeTime`) |
| A Frenzy's chain | the fish's `Frenzy` attribute: 1 to 3 while the chain lasts, gone when it breaks or the rider leaves | none (the word and the sound's pitch) |
| A smash (a Breaker paid for a prop) | the fish's `Smash` attribute counts up by one; for everyone also `Net.Fx` `"Smash", player, fish, where, boxes` | the body shudders side to side (`Shudder`, `ShudderTime`) |
| A Fast fish's launch | `Net.Fx` `"Land", player, fish, count` on a fish whose `Archetype` has `Fast`; on the rider's own machine `State.Launched` fires as it takes off | none (speed only) |
| A Leaper's big hop | the rider's `State` attribute goes to `Jumping` off a fish whose `Archetype` has `Leaper`; on the rider's own machine `State.Leapt` fires | none (the hop itself) |
| A Tank | nothing happens; `Archetype` has `Tank` | none |
| Riding the ride fish on land (task e4, [land motion](land-motion.md)) | the land fish in `Workspace.LandFish` (its `LandRider`, `FishType`); its body type `Config.LandRide.Kinds`; set `AnimController.LandHook(fish, style, phase, move)` and return true to take its joints that frame | procedural, by body type (`Config.LandRide`) |

## Open, after building
- Nobody has played it by hand. The numbers are as designed; whether a bite every 2.5 s (1.2 s in a Frenzy)
  with 10% air each is too generous is the first thing to feel: a Megalodon let loose among small fish ate six in
  nine seconds in the test and its meter never dropped.
- Two players at once is untested (the rule that a ridden or a reserved fish is never eaten was checked by
  asking the server's own function, not with a second player).
- A wild fish that is a Breaker gets no reward and no wider hole: only ridden fish do.
