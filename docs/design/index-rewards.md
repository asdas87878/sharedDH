# The Index's rewards against progression (x3, 2026-12-07)

Hugo, 2026-12-07: *"progression is slightly messed up already, people gain a lot from indexes. Make sure this amount
lines up with progression and that everything is fine tuned right."*

NULLROOM x3. A model of what each Index reward is worth, and three versions to pick from (A, B, C). Per Hugo's rule,
nothing is in the game until he picks: **version B is ready on the branch `index-tune-b` (`9aaa2475`), not merged.**
Lands 1-10 use the live numbers (v114, the same as main). Lands 11-15 use w5's new numbers
([progression-2](progression-2.md), "Lands 11-15, retuned"). The second dive is still off (`SecondDive.On` 0).

## The short of it

- **The Index takes about 1h 10m off the time to reach the Underworld** (typical player: 3h 45m claiming everything,
  4h 54m never claiming). The 2026-12-01 pacing aimed at 5h and was tuned **without** the Index. So everyone who
  claims, and the game points them at it, runs about 23% ahead of the curve Hugo signed off.
- **Why:** the Index's numbers (`Config.Index`) were set on 2026-11-24 for an older, much slower economy (31 h to
  land 10), where the Index *was* the late game's Oxygen. The 12-01 retune changed the seahorse and prices and left
  the Index alone.
- **Most of it is the first catches, not the sets.** A new kind pays a fifth of its own need. The kinds you catch
  for the first time are the ones you have only just become able to hold, so each one adds about 20% to your max on
  the spot. A land has 6 to 9 of them.
- **Past the portal the Index is almost all the progress.** w5 tuned lands 11-15 to about +11 h for a player who
  claims. A player who never claims needs **+49 h**. The two kinds of player are on completely different games.
- **B (recommended)** puts a claiming player back on the 12-01 curve: the Underworld at **4h 46m** (in its
  4h 45m-5h 15m band), and land 15 at **+10h 56m** after it. A player who never claims is only a little slower
  (4h 54m, +11h 51m). The catch: the Index's Oxygen becomes a small bonus. What the Index is for in B is the
  collection, the saddles and some coins.

## What the Index gives now (the code)

Read from `IndexService` (`pay`), `Config.indexFirst`, `Config.indexLand` and `Config.Index`:

| Reward | When it can be claimed | Max Oxygen | Coins | Other |
|---|---|---|---|---|
| A kind's first catch | as soon as one is carried or in the tank, on the dock | `FirstOxygen` 0.2 x its Normal plain need, at least `FirstLeast` 100 | `FirstCoinSeconds` 100 s of a Normal plain one's earnings | none |
| A land's whole set (every kind that lives there, no Secrets) | once every kind of the land has been found, on the dock | `SetOxygen` 5 x the land's usual need (`indexGoal`: the middle need of its commonest rarity) | `SetCoinSeconds` 2,500 s of that usual fish's earnings (x `LandIncome` in 11-15) | that land's saddle |

- Each reward is paid once. The Oxygen goes into the trained max (`RideService.train`), the same pot as the seahorse.
- An aura does **not** multiply it (`AuraMult` 0).
- **Saddles are cosmetic.** Nothing in `src/server` reads the worn saddle except to show it, so they give no stat.
- There is no other multiplier and no per-rarity bonus. "Claim all" is the same sums added up.

### Per land, live numbers (typical player, claiming at once)

"Index Oxygen / usual need" is everything the land's Index pays in Oxygen (all first catches and the set) over its
usual fish's need. "Worth" is what the land's claims are worth at the moment each is claimed. For Oxygen that is
minutes of the player's own seahorse (their training rate then, as a share of play). For coins it is minutes of their
tank's earnings then. "Saved" is never claiming minus claiming, cumulative. Median of 24 runs.

| Land | Usual need | Kinds | First catches: Oxygen | Set: Oxygen | Index Oxygen / usual need | Worth: seahorse min | Worth: tank min | Reached, claiming | Reached, never | Saved |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 Shallows | 82 | 10 | 1.3K | 410 | x20.8 | 0 | 0 | 2 min | 2 min | 0 |
| 2 Coral Reef | 588 | 7 | 3.87K | 2.94K | x11.6 | 1 | 14 | 5 min | 5 min | 0 |
| 3 Kelp Forest | 4.25K | 8 | 14.1K | 21.2K | x8.3 | 1 | 4 | 10 min | 12 min | 2 min |
| 4 Shipwrecks | 35K | 6 | 87.9K | 175K | x7.5 | 4 | 4 | 19 min | 21 min | 3 min |
| 5 Open Blue | 225K | 8 | 1.29M | 1.12M | x10.7 | 8 | 3 | 32 min | 37 min | 5 min |
| 6 Twilight | 1.71M | 7 | 9.94M | 8.55M | x10.8 | 18 | 3 | 55 min | 1h 03m | 8 min |
| 7 Midnight | 12.2M | 6 | 17.5M | 60.8M | x6.4 | 23 | 2 | 1h 20m | 1h 31m | 12 min |
| 8 Vents | 88.5M | 6 | 128M | 442M | x6.4 | 81 | 4 | 2h 01m | 2h 17m | 17 min |
| 9 Bone Graveyard | 645M | 6 | 1.41B | 3.23B | x7.2 | 115 | 3 | 2h 40m | 3h 24m | 43 min |
| 10 The Underworld | 4.65B | 8 | 17.9B | 23.2B | x8.9 | 119 | 1 | 3h 45m | 4h 54m | 1h 09m |
| 11 Inside the Beast | 16.3B | 7 | 49.8B | 81.6B | x8.1 | 308 | 1 | 5h 06m | 7h 42m | 2h 36m |
| 12 Starfall Trench | 42.2B | 8 | 158B | 211B | x8.8 | 750 | 1 | 7h 10m | 11h 44m | 4h 34m |
| 13 Glitch Sea | 109B | 9 | 249B | 543B | x7.3 | 3,387 | 1 | 9h 55m | 17h 38m | 7h 43m |
| 14 Clockwork Deep | 353B | 6 | 808B | 1.76T | x7.3 | 9,791 | 1 | 12h 16m | 33h 11m | 20h 55m |
| 15 The Golden Core | 684B | 6 | 2.01T | 3.42T | x7.9 | 20,680 | 1 | 14h 41m | 54h 08m | 39h 27m |

How to read it:
- **A land's Index pays 6 to 20 times its own usual need.** The lands step about x7 in need. So one land's Index alone
  is roughly the next land's entry ticket.
- **Land 9's claims are worth about 2 hours of seahorse** (115 min) to a player whose stay there is 40 to 60 minutes.
  The Underworld's are worth another 2 hours.
- **Past the portal the seahorse is maxed out** and gives at most about 16B an hour. So a single first catch there is
  worth hours, and lands 13-15's claims are worth days of training.
- **Coins are not the problem.** The coins are worth 1 to 14 minutes of the tank each land. Without them the
  Underworld comes 4 minutes later (3h 51m against 3h 45m). Without the Oxygen it comes 65 minutes later (4h 50m).
- **The sets are claimed late or not at all, in the model.** The modelled player only dives in the deepest land they
  can hold, so they rarely go back for a land's last rare kind. That is a limit of the model, not of the game. Sets
  7-9 are done at 2-4 h. Sets 1-6 are done in 1 to 4 runs of 24, set 10 never within 40 h, and sets 11-12 in 1-2 runs.
  A player who does go back gets the set's 5x land need on top. For land 10 that is 23B, when they hold about 20B:
  it doubles their max.

### The time it saves, lands 1-10 (whole profiles)

| Underworld reached | typical | learning | quick |
|---|---|---|---|
| Never claiming (the 12-01 model's own player) | 4h 54m | 6h 17m | 4h 07m |
| Claiming everything (live) | 3h 45m | 4h 55m | 3h 01m |
| Saved | **1h 09m (23%)** | 1h 22m (22%) | 1h 06m (27%) |

It also breaks the 12-01 ramp. The time in Vents (land 8, 40 min) comes out shorter than the time in Midnight (land 7,
41 min), and a purchase comes every 9.6 min instead of the 13 Hugo's tune aimed at.

## Three versions

Each version changes only `Config.Index`'s five reward numbers for lands 1-10. For lands 11-15 it also changes
`Config.LandFactor`: when the Index pays less, the second dive's needs have to come down to keep land 15 at about
+11 h. The factors were searched per version (`tools/balance/index_versions.py --search X`): each land's hours were
set in turn to 1.5, 2.0, 2.3, 2.5 and 2.7.

`Config.LandIncome` moves with them so that **LandFactor x LandIncome stays w5's** (within 0.2% after rounding).
Every fish of lands 11-15 then earns what it does under w5 (earnings x1.5 a land). Only its need moves.

### The numbers

| | Live | A: small trim | **B: recommended** | C: strong |
|---|---|---|---|---|
| `Index.FirstOxygen` | 0.2 | 0.1 | **0.015** | 0 |
| `Index.FirstLeast` | 100 | 100 | **100** | 100 |
| `Index.FirstCoinSeconds` | 100 | 100 | **50** | 30 |
| `Index.SetOxygen` | 5 | 2 | **0.35** | 0 |
| `Index.SetCoinSeconds` | 2,500 | 2,500 | **1,000** | 500 |
| `Index.SetLeast` (new: a set pays at least this a kind) | (none) | (none) | **100** | (none) |
| `LandFactor` 11-15 | 3.4, 8.8, 23, 73.5, 147 | 2.7, 6.1, 12.2, 30, 52 | **2.25, 4.45, 7.9, 13.4, 22.4** | 2.2, 4.2, 7.4, 11.8, 19.8 |
| `LandIncome` 11-15 | 0.44, 0.26, 0.15, 0.069, 0.052 | 0.554, 0.375, 0.283, 0.169, 0.147 | **0.665, 0.514, 0.437, 0.378, 0.341** | 0.68, 0.545, 0.466, 0.430, 0.386 |
| Usual need, lands 11-15 | 16.3B, 42.2B, 109B, 353B, 684B | 13.0B, 29.3B, 57.6B, 144B, 242B | **10.8B, 21.4B, 37.3B, 64.3B, 104B** | 10.6B, 20.2B, 35.0B, 56.6B, 92.1B |

`FirstLeast` 100 is kept in every version. It is the first-minutes bump: the Shallows' kinds each pay 100 when the
start max is 100, and it brings the Kelp Forest 2 minutes earlier. It costs nothing later.

### Lands 1-10 (claiming every reward; median of 24 runs)

| Land reached, typical | 12-01 target | Never claiming | Live | A | **B** | C |
|---|---|---|---|---|---|---|
| 2 Coral Reef | 5 min | 5 min | 5 min | 5 min | **5 min** | 5 min |
| 3 Kelp Forest | 12 min | 12 min | 10 min | 10 min | **10 min** | 10 min |
| 4 Shipwrecks | 24 min | 21 min | 19 min | 19 min | **20 min** | 20 min |
| 5 Open Blue | 40 min | 37 min | 32 min | 34 min | **36 min** | 36 min |
| 6 Twilight | 1h 03m | 1h 03m | 55 min | 57 min | **1h 00m** | 1h 01m |
| 7 Midnight | 1h 36m | 1h 31m | 1h 20m | 1h 23m | **1h 28m** | 1h 30m |
| 8 Vents | 2h 22m | 2h 17m | 2h 01m | 2h 07m | **2h 13m** | 2h 16m |
| 9 Bone Graveyard | 3h 28m | 3h 24m | 2h 40m | 2h 54m | **3h 18m** | 3h 21m |
| 10 The Underworld | **5h 00m** (4h 45m-5h 15m) | 4h 54m | 3h 45m | 4h 08m | **4h 46m** | 4h 53m |
| Underworld, learning | | 6h 17m | 4h 55m | 5h 22m | **6h 04m** | 6h 15m |
| Underworld, quick | | 4h 07m | 3h 01m | 3h 33m | **3h 57m** | 4h 05m |
| Time in land 8, then 9 (min) | 66, 92 | 67, 90 | 39, 65 | 47, 74 | **65, 88** | 65, 92 |
| A buy every (1h to Underworld, median / longest, min) | 13 / under 20 | 13.3 / 19.8 | 9.6 / 18.2 | 11.1 / 19.2 | **12.9 / 19.2** | 13.3 / 20.0 |

### Lands 11-15 (on top of the Underworld)

| Land reached, typical | Live | A | **B** | C |
|---|---|---|---|---|
| 11 Inside the Beast | +1h 20m | +1h 30m | **+1h 28m** | +1h 30m |
| 12 Starfall Trench | +3h 25m | +3h 29m | **+3h 29m** | +3h 31m |
| 13 Glitch Sea | +6h 10m | +5h 56m | **+5h 46m** | +5h 49m |
| 14 Clockwork Deep | +8h 30m | +8h 32m | **+8h 14m** | +8h 15m |
| 15 The Golden Core | **+10h 56m** | +10h 54m | **+10h 56m** | +10h 57m |
| Land 15, learning / quick | +14h 56m / +8h 43m | +14h 18m / +9h 13m | **+14h 11m / +9h 21m** | +14h 08m / +9h 19m |
| Land 15, typical, **never claiming** | +49h 14m | +20h 58m | **+11h 51m** | +10h 58m |
| The whole game to land 15, typical claiming | 14h 41m | 15h 02m | **15h 42m** | 15h 50m |
| A buy every (Underworld to land 15, median) | 85 min | 100 min | **112 min** | 115 min |

### B's needs against the ones Hugo played

Hugo's playtest of lands 11-15 was before w5: the land factors were b1's 2, 4, 8, 16, 32 (`21834c33`), and he
said those fish were *"not costing enough oxygen"*. **B's raw needs for lands 13-15 are at or below those.** That
looks like going back, so here is the comparison, with the Index as each build pays it (B's own Index for B, the
live Index for the other two). Needs are a Normal plain fish, in billions; "max on arrival" is the typical player's
max Oxygen at the first quarter hour after arriving, over the land's usual need.

| Land | b1, played: usual / cheapest / dearest | w5 (live) | **B** | Reached after the Underworld: b1 / w5 / **B** | Max on arrival, x usual need: b1 / w5 / **B** |
|---|---|---|---|---|---|
| 11 Inside the Beast | 9.6 / 5.0 / 39 | 16.3 / 11.7 / 66 | **10.8 / 7.8 / 44** | +7 min / +1h 21m / **+1h 28m** | 1.6 / 1.6 / **1.1** |
| 12 Starfall Trench | 19.2 / 10.0 / 76 | 42.2 / 30.6 / 167 | **21.4 / 15.5 / 85** | +50 min / +3h 25m / **+3h 29m** | 1.6 / 1.6 / **1.1** |
| 13 Glitch Sea | 37.8 / 20.0 / 152 | 109 / 78 / 437 | **37.3 / 26.9 / 150** | +1h 56m / +6h 10m / **+5h 46m** | 1.8 / 1.8 / **1.1** |
| 14 Clockwork Deep | 76.8 / 40.0 / 312 | 353 / 257 / 1,433 | **64.3 / 46.9 / 261** | +2h 12m / +8h 31m / **+8h 14m** | 1.6 / 1.6 / **1.06** |
| 15 The Golden Core | 149 / 80 / 624 | 684 / 492 / 2,866 | **104 / 75 / 437** | +3h 34m / +10h 56m / **+10h 56m** | 1.25 / 1.4 / **1.06** |

**Why the hours matter now, not the raw need:**
- What Hugo felt in b1 was the *live* Index paying out. A claiming player went through all five lands in 3.5 hours,
  and reached land 11 seven minutes after the Underworld. They arrived in each land already holding 1.6 to 1.8 times
  its usual fish, so most of its fish were tameable the moment they got there. That is "not costing enough oxygen".
- w5 answered by multiplying the needs about 4.6 times. That kept pace with the big Index but did not change the
  feel on arrival: still 1.6 to 1.8 times.
- B takes the big Index away. The player's max past the portal now comes almost only from the seahorse, so a
  lower need is still a long way off. Each land takes the same hours as w5 (+10h 56m to land 15, against b1's
  +3h 34m). And the player arrives just holding the land's usual fish (1.06 to 1.1 times): its dearest fish need
  about 4 times their max.
- So in B every fish costs **more** of the player's Oxygen at the moment they meet it than in b1 or w5. The raw
  number is lower only because the player's own number is lower.

**What Hugo should look for if he plays B:**
- **On a fresh save, or with the admin panel set to land X's usual need x 1.1** (for example 41B for the Glitch Sea),
  he should be able to tame the land's usual fish and the ones below it, and find its dearest fish far out of reach
  (about 4 times). If most of the land's fish are tameable at that max, the needs are too low: raise `LandFactor`
  and re-run the search.
- **Skipping ahead with lots of Oxygen will feel cheap in any build.** The admin land button, or a save with a big max
  from before B, makes the second dive feel as cheap as b1 did. The fish are tuned for the max a player has when they
  get there.
- **Time:** about 1.5 hours in Inside the Beast, then 2 to 2.7 hours per land, with a buy about every two hours
  (median 112 minutes).

### What a claim is worth at the moment (typical; minutes of their own seahorse, all of a land's claims)

| Land | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
|---|---|---|---|---|---|---|---|---|---|---|
| Live | 18 | 23 | 81 | 115 | 119 | 308 | 750 | 3,387 | 9,791 | 20,680 |
| A | 9 | 8 | 31 | 48 | 52 | 98 | 242 | 833 | 1,771 | 3,197 |
| **B** | **1** | **2** | **5** | **6** | **7** | **12** | **12** | **89** | **136** | **226** |
| C | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

### What each one means

- **A, a small trim.** First catches pay half, a set twice its land's need. The Index still saves about 45 minutes
  to the Underworld (4h 08m), and the ramp's Vents and Bone Graveyard stays are still short. Past the portal a player
  who never claims needs +21 h against +11 h. In the Shallows and the Coral Reef the set pays a little less than the
  land's Legendary (164 against 195, 1,176 against 1,275). Choose A if the Index should stay a big, felt jump and the
  12-01 times may slip by about 15%.
- **B, recommended.** A new kind pays 1.5% of its need, about 1.5% of your max when you catch it. A set pays 0.35
  times the land's usual need: 23 times a first catch's share, so a land's set never pays less than one of its own
  kinds. That was why `SetOxygen` was raised from 0.5 on 2026-11-24; a first try at B (0.02 and 0.25) broke it for
  Open Blue and Twilight. Coins are about halved.
  - **A set pays at least 100 a kind** (`Index.SetLeast`, new, and the one line of code in B: `Config.indexLand`
    takes the bigger of the two). Without it the Shallows' whole set paid 29 Oxygen while each of its kinds pays the
    100 least, so on the panel a full set looked worth less than one fish. It changes only the Shallows (29 to
    1,000) and the Coral Reef (206 to 700). No time moves: those sets are hardly ever done in the first minutes.
  - The claiming player sits on the 12-01 curve: from Twilight on, every land within 5% of the 12-01 tune as built
    (the never-claiming column), the Underworld in the band, and a buy every 12.9 min. Only the Kelp Forest comes 2
    minutes early, from the 100-a-kind bump.
  - Past the portal, claiming or not changes land 15 by only an hour. So the second dive's hours no longer hang on
    players claiming, an assumption nobody has tested.
  - In B the Index is a collection with a nice extra (saddles, coins, a little Oxygen), not a second seahorse. It is
    still the 100-a-kind bump in the first minutes.
- **C, strong.** A land's set pays no Oxygen, and each new kind only the 100 least, plus token coins. Claiming
  makes no difference to pacing. The cleanest numbers, but deep in the game a land's set claim says "+0 Oxygen"
  and a new kind "+100", next to a 4.65B need. That looks broken. Not recommended for that reason alone.

**Why B over A:** Hugo's 12-01 curve had no room in it for an Index bonus. Any version that keeps the Index big
(A) is a version where the 12-01 times are wrong for everyone who claims. If Hugo wants the Index to stay a big
reward, the other way is to slow the base game (the seahorse) so that base plus Index lands on the curve. That is a
wider retune, of the numbers he already approved, and is not done here.

## Anything else in progression that looks off

1. **w5's reasoning about lands 11-15 is wrong in one place.** progression-2 and the `Config.LandFactor` comment say
   the set rewards are the main Oxygen past the portal and explain the uneven steps by them. In the model the sets of
   lands 11 and 12 are done in only 1-2 runs of 24, and those of 13-15 at 15 to 44 h, after land 15 is reached. It is the
   **first catches** that carry those hours. The +10h 56m itself is right. (A note is added in progression-2.)
2. **The live second dive depends on players claiming.** With w5's factors a non-claimer needs +49 h to land 15. B
   and C fix this; A halves it.
3. **The sim paid a set's coins without `LandIncome`** (`pacing_sim.py`; Config's own sum has it). Fixed. It changed
   no time, because past the portal coins only buy the six remaining things.
4. **Past the Underworld, a buy comes only every 1.5-2 hours** (85 min live, 112 in B). Only six things are left to
   buy (sub 9, seahorse 10-12, aura 11-12). Auras 13 and 14 (`Aura.More`, off) would fill it. Hugo's pick from
   progression-2, question 2.
5. **Earnings past the portal in B.** B keeps w5's coins per second for every fish and lowers the needs. So a fish's
   earnings per point of need are higher than w5's (land 15's usual fish: $889M/s for 104B, against 684B). The
   coins over time are the same as w5's, and that is what paces the shop. But if Hugo's "these fish earn way too
   much" meant against their need, say so: `LandIncome` can be lowered on its own without touching the hours much.
6. **Oxygen.Cap 50B.** In B only lands 14 and 15's usual fish and the Mythics from land 12 on need more than the cap
   (in w5 it was from land 13 on). Past the cap taming is x1.5 slower (`Tame.CapSlow`), which the sim does not
   model, so the real hours run a little longer. B is less affected than live.
7. **B's needs still climb land to land** ("fish progressing in oxygen in each area"). Each land's cheapest fish
   needs about 1.2 to 1.7 times the land before's usual fish (in w5 it was 1.4 to 2.5). But lands 13-15's raw needs
   are at or below the b1 ones Hugo called too cheap. See "B's needs against the ones Hugo played" above: the player
   meets them with far less Oxygen, so they cost more.
8. **The model is a model.** It claims every reward the moment it is earned (the game: on the dock, a few minutes
   later). It never goes back for a set. Nothing here has been played.

## How to make these numbers again

```
python tools/balance/index_worth.py --lands live --hours 60 --version live --md   # the per-land table (live)
python tools/balance/index_versions.py                     # every version: lands 1-10 and 11-15, three profiles
python tools/balance/index_versions.py --only B            # one version
python tools/balance/index_versions.py --search B          # search lands 11-15's factors for a version's Index
python tools/balance/pacing_sim.py --hours 14 --packs "" --index --set Index.SetOxygen=1   # any try-out
```

On the branch `index-tune-b`, `pacing_sim.py --lands live --index` reads B from Config: Underworld 4h 46m, land 15
+10h 56m.

## For Hugo

Pick **A**, **B** or **C**, or say "B, but ..." with any number. B is on the branch `index-tune-b`. It touches
`Config.Index` (with the new `SetLeast`), the set sum in `Config.indexLand`, `Config.LandFactor`,
`Config.LandIncome`, the Index's test and the sims. Offline checks pass: index 109,
panel 190, ring 128, saddles 104, second-dive fish 317, second-dive loop 15. Old saves keep the Oxygen they already
claimed (claims are saved only as "claimed", nothing to move). The branch starts from main at `c1d21d1a`: if
Config moves on main before the pick, its lines are rebased by hand. The saddles' parity check (`saddle_parity.luau`)
was not run: it needs `to_luau.py parts F` first and reads no Index number.
