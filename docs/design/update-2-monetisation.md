# Update 2: ways to earn from the second dive

Up: [money](money.md) ("Selling"), [starter packs](starter-packs.md), [progression 2](progression-2.md),
[the second dive](second-dive.md). Goes with [the launch plan](update-2-launch.md) (timing, ads) and
[the event images](update-2-images.md).

**State: ideas and numbers only (NULLROOM mission "update 2 prep", task p3, 2026-12-07). No product, price or Config
changed, and no Roblox API was called.** Every price and amount here is Claude's proposal. Hugo has the final say.

## The short of it

1. **Today's packs are first-session offers.** They still sell the early game well, but they give a player who is
   already at the Underworld almost nothing. The update's audience is exactly those returning, deeper players, and
   nothing in the Shop today is made for them. The one exception is the Devourer Pack's fish, which still earns at
   land 15's level.
2. **Top 5 for update 2:**

| # | Idea | Robux | Kind | What it does to land 15 (typical player, moderate / long) | Fairness risk | Effort |
|---|---|---:|---|---|---|---|
| 1 | **Portal Pack**: a Colossal land-11 Mythic, +10B Oxygen, +$5T, 2 h server x2 | **399** | once | 17h 57m -> **13h 48m** / 32h 41m -> **28h 09m** (bought at the Underworld) | medium | small |
| 2 | **x2 Cash pass**: the tank earns double, for good | **299** | pass | -> 15h 08m / 26h 39m (from the start); -> 16h 01m / 27h 34m (bought at the Underworld) | medium | small |
| 3 | **Server Rush**: 30 min of x2 Oxygen and cash for the whole server | **99** | again and again | about -30 min a buy (17h 27m / 32h 15m) | low | small |
| 4 | **Second Dive Launch Bundle**, 7 days only: a Golden Core look (no stat), +$10T, 2 h server x2 | **349** | once, limited | -> 15h 47m / 30h 28m | low | medium |
| 5 | **Two top rungs**: Oxygen 7 (+40B) and Cash 7 (+$400T) | **2,999 / 1,999** | again and again | -> 15h 00m / 31h 05m and 15h 05m / 30h 34m (bought at land 12; Oxygen 7's is optimistic: it passes the Cap) | high (whales) | tiny |

   Free typical today, with lands 11-15: land 15 at **17h 57m** (moderate) or **32h 41m** (long). How these were made
   and what they can't tell is under "How the numbers were made".
3. **Not now:** a Portal fast-pass (the land's Oxygen gate makes it pointless), Double Luck and a paid Secret
   summon (both need odds and fairness work first), and hour-scaled products (they go against the fixed-amounts
   decision). Cosmetic area auras are the best idea after the top 5, but they cost 5 VFX sets.

## What is on sale today

From `src/shared/Products.luau` and `tools/robux/README.md` (Roblox ids there):

- **The 15 first products**: the Great White Pack (49, once), Double Oxygen (pass, 249), Oxygen 1-6 (59 to 2,249 for
  +50K to +10B max Oxygen), Cash 1-6 (49 to 1,299 for $1M to $75T), Claim x3 (Welcome Back, 29).
- **The 3 newer packs** (live since 2026-11-29): Xiphactinus 79, Kraken 149, Devourer **299**, each once per player.
- **16 Robux upgrades**: seahorse levels 2-12 (25 to 799) and tank stages 1-5 (29 to 399).
- **Hidden, nothing built:** `Exclusive` and `DoubleLuck`.

**The Devourer's price lags in the notes.** `Products.luau` says 299 since commit e6c1a5d4 (2026-12-01, "price
Devourer Pack at 299 Robux"), and its tests check 299. [Decisions](../Decisions.md) (2026-11-29), [starter
packs](starter-packs.md) and the Robux README still say 199. Roblox's own price was not read for this note (no API
calls). The Shop shows Roblox's price, so the live card shows whatever is set on Roblox.

## Are the current packs still worth buying after the update?

**For a new player, yes, the same as before. For a player already deep, no, except the Devourer's fish.**

The pacing model with lands 11-15 (moderate), typical player who buys the pack in the first minutes:

| Pack | Robux | Its hero earns | Underworld | Land 15 | Land 15, time saved |
|---|---:|---:|---:|---:|---:|
| none (free) | | | 4h 54m | 17h 57m | |
| Great White | 49 | $742/s | 3h 57m | 16h 56m | 1h 01m |
| Xiphactinus | 79 | $18K/s | 3h 27m | 16h 25m | 1h 32m |
| Kraken | 149 | $3.3M/s | 2h 12m | 15h 16m | 2h 41m |
| Devourer | 299 | **$4.39B/s** | 38 min | 10h 20m | **7h 37m** |
| *Devourer bought at the Underworld* | 299 | $4.39B/s | 4h 54m | 14h 39m | 3h 18m |

For scale: the Underworld's usual fish (a Normal plain Hellfin Shark) earns **$116M/s**. Land 15's earns $3.72B/s
(moderate) or $28.2B/s (long).

- **Great White, Xiphactinus, Kraken:** a player at the Underworld holds ~5B Oxygen and earns hundreds of millions a
  second. Their +50K to +1M Oxygen, $1M to $25M and fish earning $742 to $3.3M a second are worth nothing then. Only
  their server x2 hour helps, a little. **But the Shop shows every pack to everyone** (the user, 2026-11-23: "show
  all"). So a deep player sees three packs that would do nothing for them. The first pack concept had "shown until land
  N is held" ([starter packs](starter-packs.md), "The four deals").
  - **Proposal:** hide a pack once its hero is no longer worth riding: Great White from land 6, Xiphactinus from
    land 7, Kraken from land 9 (its fish needs 132M to ride, so it stays a goal until then). Or keep all shown and put the truth on the card ("best before
    the Twilight").
  - Hiding needs Hugo's yes, since it reopens "show all".
- **Devourer:** still the strongest buy in the game. Its Colossal Devourer earns $4.39B/s from the first minute, more
  than land 15's usual fish in moderate. It needs 175.5B to ride, more than any moderate land asks, so it stays a
  goal through the whole second dive. Bought late, at the Underworld, it still brings land 15 3h 18m sooner. Its +4M
  Oxygen and $100M are nothing by then; the fish and the 2 hours of x2 do the work. In long, the Golden Core's fish
  pass it (land 15's usual earns $28.2B/s). It still saves 7h 46m from the start (24h 55m against 32h 41m).
- **Nothing in the current Shop is made for lands 11-15.** The top Oxygen rung (+10B, 2,249) holds land 11 (9.3B)
  and not land 12 (18.6B). The top Cash rung ($75T, 1,299) buys one of subs 10 to 13 in moderate, not sub 14 ($120T) or aura 14 ($400T).
  That gap is what ideas 1 and 5 fill.

## What comparable games sell

From guide sites, not Roblox's own pages, so prices may have moved. Treat them as ballpark.

| Game | What | Robux |
|---|---|---:|
| Ride a Dino (the reference) | Starter Pack: Rainbow Giant Raptor, cash, stamina, Silver Aura, once per account | 80 |
| Ride a Dino | Divine Aura (top aura, x4 stamina), also buyable for in-game cash | 499 |
| Ride a Dino | Magma Meteor Chest, paid random: 7.5% King Yeti; 3 for 200, 50 for 2,800 | 80 a roll |
| Ride a Dino | Grip boosts that stack (x2 to x256) | 3 to 240 |
| Steal a Brainrot | 2x Money pass | ~299 |
| Steal a Brainrot | Server luck x2 / x4, 15 min, whole server | 249 / 999 |
| Steal a Brainrot | VIP pass; Admin Commands | ~375-499; ~5,000-8,000 |
| Fisch | Event bundles (Winter, Volcanic), limited to a week or the event | 799 |
| Fisch | Valentine's bundle; rod skin, capped at 8,000 sold | 1,299; 1,499 |
| Pet Simulator 99 | Super Starter Pack | 240 |
| Pet Simulator 99 | Exclusive eggs (rotate every few updates) | 240 for 2, 950 for 8 |

What they share:
- **A pass that doubles the main currency** is standard: Steal a Brainrot's 2x Money at 299; we sell only x2 Oxygen.
- **Whole-server boosts** (Steal a Brainrot's server luck) sell again and again, and everyone in the server sees who
  bought them.
- **The update itself is the moment:** Fisch and PS99 put a new, time-limited bundle on each event or update.
- **Roblox's own advice** ([starter pack design](https://create.roblox.com/docs/production/game-design/starter-pack-design),
  [monetization](https://create.roblox.com/docs/production/monetization)): a starter pack should be one of the best
  deals in the game, with obvious value. It reports 2-10% more revenue for games that have one. Build "spend depth"
  (prices at every level), so payers keep buying. A time limit must be true: never say an offer is about to end if it
  isn't.

## The ideas

Each idea gives: what it is, price, why players buy it, effect on progression, fairness risk, effort. Hours are
typical, free otherwise, moderate / long (see "How the numbers were made").

### 1. Portal Pack (top pick)

- **What:** once per player, shown from the moment you reach the Underworld (the portal's land).
  - A **Colossal Mythic from land 11, Inside the Beast**: Deepwhale, Veilwyrm or Great Swallower. Modelled as an
    Underworld Mythic with land 11's x2: needs about 114B, earns about $2.85B/s.
  - Why a Mythic and not a Cosmic: Cosmic is still a draft rarity ([cosmic](cosmic.md); `CosmicTotality` is
    sketched there, nothing is built). The pack can take a Cosmic hero in a later update.
  - **+10B Oxygen**: holds land 11 (9.3B) and not land 12 (18.6B), the packs' rule that "the Oxygen holds the next
    land and not the one after", so the fish is still worth riding. It becomes rideable around land 14 (74B).
  - **+$5T**: half of sub 10's $10T.
  - **2 hours** of x2 Oxygen and cash for the whole server.
- **Price: 399.** Roblox's own advice is a pack with outsized value. Its Oxygen alone is today's 2,249 rung. The
  Devourer is 299 and helps a deep player far less (land 15: 14h 39m against 13h 48m).
- **Why they buy it:** it is the first offer made for the update, it appears at the portal when the player is most
  excited, and the hero is one of the update's new fish. Same pattern as the reference's starter pack and Fisch's
  event bundles.
- **Effect:** land 15 17h 57m -> **13h 48m** (-4h 09m) moderate; 32h 41m -> **28h 09m** (-4h 32m) long. Aura 13
  14h 31m -> 9h 49m (moderate). The Oxygen and cash do most of it: without the fish, land 15 is 14h 24m; the fish
  alone, 16h 54m.
  - A softer version (+5B, $5T, 1.5 h): land 15 at 14h 47m (-3h 10m).
  - Shown on reaching land 11 instead of at the Underworld: land 15 at 14h 10m.
- **Fairness: medium.** It skips about a quarter of the second dive. The hero must not be sold as exclusive: it is
  catchable in the wild, as the Great White's card rule says.
- **Effort: small.** A fifth entry in `Products` Packs (same receipt flow), an icon from `pack_icons.py`, one product
  via `setup.py --only packs`. One new rule: the card is shown only after the Underworld. The hero's land factor
  follows its Home (`Config.requiredOf`), so nothing new in the save. It only works once `SecondDive.On` is 1.

### 2. x2 Cash pass

- **What:** a pass; the tank earns twice as much, for good. It is the cash twin of the live Double Oxygen (249).
- **Price: 299**: Steal a Brainrot's 2x Money price, and a step above Double Oxygen, since late in the game coins
  come from the fish.
- **Why they buy it:** passes are kept for good, and doubling the main currency is the most-bought pass in the genre.
  Right now a player who wants "x2 cash" can only buy the timed server boost inside a pack.
- **Effect:** bought at the start, land 15 -> **15h 08m** (-2h 49m) moderate, 26h 39m (-6h 02m) long. Aura 14
  17h 06m -> 12h 39m. Bought at the Underworld: 16h 01m (-1h 56m) moderate, 27h 34m (-5h 07m) long.
  - For comparison, the existing Double Oxygen pass from the start gives land 15 at 11h 44m (-6h 13m). The new pass
    is the weaker of the two.
- **Fairness: medium.** It is a permanent edge. But it matches a pass we already sell, and it does not touch taming
  or Secret events.
- **Effort: small.** One pass, one multiplier where the tank's income is paid, the same check as Double Oxygen
  (`PackService.oxygenMult`).
  - Open: does it double offline rewards too? Proposed: yes, and say so on the card.

### 3. Server Rush (repeatable)

- **What:** 30 minutes of x2 Oxygen and x2 cash for **everyone in the server**, bought again and again. It is the
  "Server Rush" of the first pack draft ([starter packs](starter-packs.md)), using the boost the packs already give
  (`Config.Boost`; stacking ends at most 6 h ahead, `Boost.Most`). A server-wide line says who bought it.
- **Price: 99.** Cheaper than Steal a Brainrot's 249 for 15 min of server luck, because ours is smaller (x2, not luck).
- **Why they buy it:** it is cheap, it repeats, and the buyer is thanked in front of the server. Co-op servers are the
  game's plan from the start, and this rewards playing together.
- **Effect: about -30 min on land 15 per buy** (17h 27m moderate, -30 min; 32h 15m long, -26 min), for the buyer
  and everyone in the server.
- **Fairness: low.** Everyone in the server gets it.
- **Effort: small.** One developer product. The boost code already exists for packs; the server-wide line is new.

### 4. Second Dive Launch Bundle (7 days only)

- **What:** once per player, on sale for the update's **first 7 days only** (a real end, stated in UTC, gone after):
  - a **Golden Core look** for the aura: colour and particles only, no multiplier;
  - **+$10T** (sub 10's price);
  - **2 hours** of server x2.
- **Price: 349.** Fisch's event bundles are 799 to 1,299 for cosmetics; ours is mostly a cosmetic plus a nudge.
- **Why they buy it:** a returning player sees something they can only get during launch week. The look stays
  on show forever, which advertises the update in every server.
- **Effect:** bought at the Underworld, land 15 -> **15h 47m** (-2h 10m) moderate, 30h 28m (-2h 13m) long.
- **Fairness: low.** The lasting part is cosmetic. Roblox requires a true time limit: if the bundle comes back
  later, it must not have said "never again".
- **Effort: medium.** It needs a start-and-end window (new, in Config), the look (an aura variant, `look-check`), an
  icon and a product.
  - If the look can't be ready for launch: sell the Portal Pack at a launch price (299 for 7 days, then 399)
    instead. It is honest and needs only a price change on Roblox.

### 5. Two top rungs: Oxygen 7 and Cash 7

- **What:** one more rung on each ladder, fixed amounts (the user, 2026-11-23: "fixed amounts ... bulk deals"):
  - **Oxygen 7, "Abyss Tank", +40B max Oxygen, 2,999.** It holds land 13 in moderate (37.2B). **It passes
    `Oxygen.Cap` (50B):** a buyer at land 12 already holds 18.6B or more, so they end at about 58B+, where taming is
    1.5 times slower (`Tame.CapSlow`). A **+25B** version keeps a land-12 buyer near 44B, under the Cap (not
    modelled).
  - **Cash 7, "Sunken Vault", +$400T, 1,999.** It buys aura 14 ($400T) outright, or all five second-dive subs in
    moderate ($235T).
- **Why they buy it:** today's top rungs (+10B, $75T) stop mattering at land 12. Spend depth for the biggest spenders,
  who are also the deepest players.
- **Effect (bought on reaching land 12):** Oxygen 7: land 15 -> **15h 00m** (-2h 57m) moderate, 31h 05m (-1h 36m)
  long. That is optimistic: the model has no taming time, so it can't see the slower taming past the Cap. Cash 7: 15h 05m (-2h 52m) and 30h 34m (-2h 07m); aura 13 comes at once.
- **Fairness: high.** It is pay-to-skip for whales, the same as the rungs we already sell.
- **Effort: tiny.** Two `Products` entries, two icons, `setup.py`.

### After the top 5

| Idea | Robux | What and why | Effect | Fairness | Effort | Why not top 5 |
|---|---:|---|---|---|---|---|
| **Cosmetic area auras** | 149 each, 499 all five | An aura look per second-dive land (starfall sparks, gears, glitch pixels, gold), on top of the aura you have. Shows off depth, sells to collectors | none | none | high: 5 VFX sets, look-checks | Effort. Best as its own later update. **Never sell a stat aura for Robux**: our auras are multipliers, so that is pay-for-power. Ride a Dino does it (Divine 499); we shouldn't |
| **Robux subs 10-14** | 199 to 499 | The purple block on the sub stand, as on the seahorse sign. Skip the cash price of the next sub | small (it saves a catch slowdown, not Oxygen) | low | small to medium (same flow as `Products.Upgrades`) | Little revenue. Subs 10-14 are still a draft |
| **Hour-scaled boosts** ("+30 min of your seahorse") | 99 | Always fits the player's stage | strong: 30 min of seahorse at the Underworld puts land 15 at 16h 18m; 1 h at 15h 10m | medium | small | Against the fixed-amounts decision (2026-11-23). Needs Hugo's yes |
| **Double Luck pass** (hidden today) | 249-299 | More Big+ sizes and colours: Colossal Rainbows are the late-game goal | not modelled | medium | medium | Deferred until odds disclosures and eligibility are done ([Robux README](../../tools/robux/README.md)) |
| **Summon a Secret** | 149-199 | Calls a Secret event in the buyer's land; whole server can race for it (Steal a Brainrot's admin-abuse feel) | not modelled | **high**: the buyer has the Oxygen and the timing | medium: the second dive has no Secrets yet (`Config.Secrets` has lands 1-10) | Co-op fairness and a paid-random policy check first |
| **Seahorse 13-16 for Robux** | 999, 1,299 ... | Only if Hugo picks long: the same purple block | as the cash levels | as today's | small, part of building long | Only with long |
| **Premium perk** | (Premium payouts) | +10% seahorse Oxygen, or one free Server Rush a day, for Premium members. Roblox pays creators by Premium members' play time | tiny | low | small | No Robux sold. Worth a line in the launch work |
| **Portal fast-pass / Golden Core starter** | | Skip to land 11 or 15 | | high | | **Not recommended.** A land is gated by the Oxygen its fish need: skipping drops a player among fish they can't hold. The honest form is the Robux sub (above) or the Portal Pack |

## Fairness rules worth keeping

- **Server-wide boosts are the safest money** (ideas 3, 4): everyone gains, and the buyer is thanked.
- **Before a Secret event:** a Secret is one fish per server, first to tame keeps it. Anything bought right before
  one (Oxygen, luck, a summon) turns a co-op moment into a paid race. Keep luck and summons out until that is designed.
- **Anything random** (luck, chests, summons) needs odds shown before purchase ([paid random
  items](https://create.roblox.com/docs/production/monetization/paid-random-items)).
- **Limited means limited** (idea 4): a real end date, no fake countdown.
- **Not exclusive unless it is:** pack heroes are catchable in the wild; the cards must not say otherwise.
- **The Cap:** an Oxygen offer that lifts a player past 50B slows their taming (`Tame.CapSlow` 1.5). Size Oxygen
  offers under it (Oxygen 7 at +40B does not; +25B would), or say so on the card.

## How the numbers were made

- **The model:** `tools/balance/pacing_sim.py`, its typical player (20% of active time training, a fish every 37 s of
  diving), median of 16 runs, no Index claims, no offline pay. Offers were added by a small wrapper (appendix). It
  adds a one-time grant at a trigger, plus optional permanent multipliers. Config, Products and the sim were not
  changed.
- **The world is b1's, not the game's draft.** Lands 11-15 here are the Underworld's nine fish reused with a land
  factor:
  - moderate: x2 a land; subs $10T to $120T; auras 13/14 x14 $120T, x16 $400T;
  - long: x3 a land; plus seahorse 13-16 and aura 15.

  That is how [progression 2](progression-2.md) made its hours, and the free rows reproduce them (land 15: 17h 57m
  against b1's 17h 55m; 32h 41m against 32h 45m).
  - **Why not the game's draft:** run on today's Config, the 36 real second-dive kinds come into the model without
    their land factor (`model.need_of` does not read `Config.LandFactor`). Land 13 then showed a need of 4.95B, below
    land 12, so those kinds were filtered out.
  - **The order of the lands:** the sim prints b1's land names. The game's order is 11 Inside the Beast, 12 Starfall
    Trench, 13 Glitch Sea, 14 Clockwork Deep, 15 The Golden Core. `Config.LandFactor` is keyed by land number, so
    the numbers carry over; read "land 13" as the game's land 13.
- **`Config.SecondDive.On` is 0 on main** and moderate is a draft. Nothing for lands 11-15 can be sold until both
  are decided.
- **Headline numbers only:** land 15, aura 13 and aura 14. The per-land medians for lands 11-14 sometimes go
  backwards: a big grant skips a land, and the model then counts it as reached when a deeper one is. So this note
  doesn't quote them.
- **Not modelled:** taming time and riding seconds. That matters most past `Oxygen.Cap` (50B), where lands 14 and 15
  are (74B and 149B moderate). Real hours past the Cap run longer than shown, with or without a purchase.
- **A model, not play.** Nothing here has been played or sold.

## Questions for Hugo

1. The **Portal Pack** at 399 (+10B, $5T, 2 h, a Colossal land-11 Mythic): yes, softer, or no? Which fish
   (Deepwhale, Veilwyrm, Great Swallower)?
2. **x2 Cash pass** at 299: yes or no? Does it double offline rewards too?
3. **Server Rush** at 99, 30 min for the whole server: yes or no?
4. **Launch bundle** for 7 days at 349 with a cosmetic Golden Core look, or the simpler Portal Pack launch price
   (299 for a week)?
5. **Oxygen 7 / Cash 7** at 2,999 / 1,999?
6. **Old packs for deep players:** hide them past their lands, or keep "show all" with an honest card line?
7. The **Devourer's price**: 299 in code since 2026-12-01; should Decisions and the starter-packs note say 299?

## Appendix: making the numbers again

The wrapper lived in scratch (`$TMPDIR/mon/sim2.py`, deleted after). To rebuild it:

1. Import `tools/balance/pacing_sim.py`, take `inspect.getsource(play)`, and insert a hook before each tick's
   `slots = ...` line. The hook fires once, at the start or `delay` seconds after a land index is in `reached`. It:
   - adds `oxygen` + `rate_hours` x 3600 x the current seahorse rate to the max;
   - adds `coins` + `earn_hours` x 3600 x the equipped tank's income;
   - puts each `fish` (id, size, colour) into the tank by `W.income`;
   - extends the boost by `boost` seconds;
   - from then on, multiplies the seahorse rate by `om` and the tank's income by `cm`.
2. Build the world from `load()`. Keep `cfg["Fish"]` with Home <= 10. Add the ladder's auras (and, for long, its
   seahorse levels) as `main()` does. Then `World(cfg, ex, LADDERS[name])`.
3. 16 seeds; 26 hours (moderate), 40 (long).

Offers (land index 9 = the Underworld, 11 = land 12, 12 = land 13; delay 600 s):

```json
{
 "Devourer pack bought @Und": {"land": 9, "delay": 600, "oxygen": 4e6, "coins": 1e8, "boost": 7200,
   "fish": [["TheDevourer","Colossal",""],["MoltenMegalodon","Normal",""],["BoneLeviathan","Normal",""]]},
 "Portal Pack": {"land": 9, "delay": 600, "oxygen": 10e9, "coins": 5e12, "boost": 7200, "fish": [["Totality@11","Colossal",""]]},
 "Portal Pack, softer": {"land": 9, "delay": 600, "oxygen": 5e9, "coins": 5e12, "boost": 5400, "fish": [["Totality@11","Colossal",""]]},
 "x2 Cash pass from start": {"cm": 2},
 "x2 Cash pass @Und": {"land": 9, "delay": 600, "cm": 2},
 "Double Oxygen pass from start": {"om": 2},
 "Launch bundle": {"land": 9, "delay": 600, "coins": 10e12, "boost": 7200},
 "Server Rush": {"land": 9, "delay": 600, "boost": 1800},
 "Oxygen 7": {"land": 11, "delay": 600, "oxygen": 40e9},
 "Cash 7": {"land": 11, "delay": 600, "coins": 400e12},
 "Seahorse 30 min @Und": {"land": 9, "delay": 600, "rate_hours": 0.5}
}
```

The packs at the start use the sim's own `pack=` (read from `Products.luau`).

Sources: [Ride a Dino auras](https://allthings.how/ride-a-dino-every-aura-and-its-stamina-boost/),
[Ride a Dino chest and starter pack](https://allthings.how/ride-a-dino-magma-meteor-chest-odds-and-the-eternal-magma-king-yeti-roblox/),
[Steal a Brainrot game pass prices](https://buffget.com/news/steal-a-brainrot-game-pass-prices-robux-2026),
[Steal a Brainrot server luck](https://playgama.com/blog/game-faqs/how-much-does-4x-luck-cost-in-steal-a-brainrot/),
[Fisch Volcanic bundle](https://www.sportskeeda.com/roblox-news/is-fisch-volcanic-bundle-worth-buying),
[Fisch Valentine's bundles](https://progameguides.com/roblox/fisch-valentines-event-guide/),
[PS99 Super Starter Pack](https://progameguides.com/roblox/is-the-super-starter-pack-worth-it-in-pet-simulator-99-roblox/),
[PS99 exclusive shop](https://www.u7buy.com/blog/pet-simulator-99-exclusive-shop-guide/),
[Roblox: starter pack design](https://create.roblox.com/docs/production/game-design/starter-pack-design),
[Roblox: monetization](https://create.roblox.com/docs/production/monetization).
