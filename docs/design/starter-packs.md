# Starter packs
Up: [Home](../../Home.md). Goes with [money](money.md) ("Selling") and [progression](progression.md). Drafted 2026-11-25.

The user: "get a chat to draft up some starter pack deals, id like there to be a great white remodel starter pack which shows
that. Then give them a lumpsum of cash, oxygen and a 1 hour x2 oxygen, cash and luck for the whole server."

**Decided (the user):** a starter pack with the Great White remodel as its hero; it holds a lump of cash, a lump of Oxygen, and
one hour of x2 Oxygen, cash and luck for the whole server. This reopens, for starter packs only, "Robux prices and the Shop are
left alone for now" (2026-11-24).
**Decided (the user, 2026-11-25): "Add luck later".** The pack launches with x2 Oxygen and x2 cash; x2 luck comes after launch.
What is marked *later* below is that second step.
**Decided (the user, 2026-11-25):** the Great White pack gives **+50K Oxygen and +$1M** ("make it +50k oxygen, +1M cash."), in
place of the draft's 100K and $5M. The card: a slight outline on the shark, all of it on screen, a stronger highlight behind it, studs
on the item blocks, louder text.
**Proposed (Claude), 2026-11-25:** every price and the other amounts below, the other three deals, and how the hour works. The
other three deals are replaced by Hugo's lineup of 2026-11-29 (next).
**Decided (Hugo, 2026-11-29): the pack lineup, in this order: Great White 49, Xiphactinus 79, Kraken 149, Devourer 199
Robux** (NULLROOM integrate-pa; rewards from the concept sheet, `~/Pictures/ride-a-fish/pack-concepts-2026-11-29/`). It replaces
the other three deals of the table below. **Live and on sale since 2026-11-29** (published 18:26:43 UTC, NULLROOM
launch-packs; cards, order and all four native prompts checked in the public game, nothing bought):

| Pack | Fish | Oxygen | Cash | Whole server x2 | Robux |
|---|---|---:|---:|---:|---:|
| Great White (product 3736313285, unchanged) | Colossal Great White | +50K | +$1M | 60 min | 49 |
| Xiphactinus (product 3737614150) | Colossal Xiphactinus | +250K | +$5M | 75 min | 79 |
| Kraken (product 3737614156) | Colossal Kraken + Normal plain Otodus | +1M | +$25M | 90 min | 149 |
| Devourer (product 3737614169) | Colossal The Devourer + Normal plain Molten Megalodon + Normal plain Bone Leviathan | +4M | +$100M | 120 min | 199 |

- Each is its own once-per-player developer product (`Products`, Keys `Xiphactinus`, `Kraken`, `Devourer`; owned is the
  player's `Pack` .. Key), through the Great White's receipt flow unchanged: reserve, saved, prompt, one receipt gives the
  whole pack (every fish into the tank with the cash, the Oxygen banked, the server's x2 added) or nothing.
- The bonus fish are Normal and plain (Hugo: their size and colour were open). The ride requirements are the fish's own, not
  changed: each pack's Oxygen is below what its Colossal hero needs (720K, 132M, 175.5B at plain colour).
- The cards are the Great White's big card in the pack's colour (Sea, Grape, Berry), the bonus fish as chips along the foot of
  the picture, the server's x2 in minutes when it is not whole hours. **Hidden while their Id is 0**: only Studio's
  `ShopPreview` shows them. Icons: `tools/robux/pack_icons.py` (`tools/robux/icons/pack-sheet.png`).
- Catalog, only these three: `python3 tools/robux/setup.py --dry-run --only packs` (output kept in
  `tools/robux/dry-run-packs.txt`), then `--apply --only packs` (creates them off sale, writes their Ids), publish,
  `--activate --only packs`. Checks: `tools/robux/pack_lineup_test.luau` (26), `tools/robux/test_setup.py`.

![The Great White pack's card](../attachments/starter-pack-greatwhite.png)
*Mock-up of the launch card, drawn by `tools/ui/starter_pack_card.py` from the model's own render. Later, with luck and its Odds
window: [the luck card](../attachments/starter-pack-greatwhite-luck.png).*

## The four deals
| | Reef Shark Pack | **Great White Pack** | Helicoprion Pack | Server Rush |
|---|---|---|---|---|
| Price, Robux | 39 | **149 drawn, 99 advised** (question 1) | 399 | 99 |
| Shark, biggest size | Colossal Reef Shark | **Colossal Great White** | Colossal Helicoprion | none |
| It needs / earns | 1,620 / $40/s | **29,700 / $742/s** | 2.43M / $60.8K/s | |
| Oxygen | 25K | **50K** (the user) | 5M | |
| Cash | $500K | **$1M** (the user) | $1B | |
| Server boost | none | **x2 Oxygen, cash, 1 h** (*later* luck) | the same, 1 h | the same, 30 min |
| The lumps at the Shop's own prices | about 54 (half of two rungs) | 108 (59 + 49) | 548 | |
| Shown | until land 4 is held | **until land 6 is held** | from land 5 until land 7 is held | always |
| Bought | once | **once** | once | again and again |

"Held" is the land's commonest fish's need. One pack's card at the top of Packs, the others under it.
The rule behind the two bigger packs: **the Oxygen holds the next land and not the one after**, so the shark is still worth riding. 50K holds land 4
(35K) and not land 5 (about 230K). (The Reef Shark is a first ride; its Oxygen passes it at once. Its lumps were 50K and $1M until the Great White
pack took those numbers.)

## The Great White Pack
**149 Robux on the card; 99 advised now the lumps are smaller** (question 1). Roblox keeps about 30%: a 149 sale is roughly $0.40 by
[money](money.md)'s rate, a 99 sale $0.26, a 199 sale $0.53.

**What it holds**
- A **Colossal Great White**, plain colours (a Rainbow would hide the remodel). Same model as everyone's since 2026-11-25; what is
  rare about it is the size: a Great White comes Colossal in about 0.3% of spawns. It is **not** exclusive, and the card must not
  say it is.
- **+50K Oxygen**, for good. **+$1M.**
- **x2 Oxygen and x2 cash for everyone in the server, 1 hour** (*later* x2 luck too).

**Which Great White.** `GreatWhite`: the remodel (from `TrialGreatWhite`) replaces the old one for everyone, uploaded 2026-11-25
([six creatures added](added-2026-11-25.md)). Land 3, Epic, needs 9,900 Normal, 52 studs; Colossal is x2.8 long, about 146 studs.
The creatures chat confirms the folder and that it replaces the plain one (same name and id: every player can tame this model); the old creature chat installed it and waits for the user's word on saving the place.

**What it's worth against playing free** (the tuning model in `tools/balance/`, read by a script that adds the pack in memory, the file itself untouched; five seeds, the middle one; without luck every row is the
same to a minute; today's
five new kinds are left out because the model has no base numbers for them yet):

| | land 4 | land 5 | land 6 | land 7 | land 8 |
|---|---|---|---|---|---|
| Free | 16 min | 29 min | 74 min | 2.5 h | 4.1 h |
| Bought at 3 min | 3 | 10 | 35 | 86 min | 3.2 h |
| Bought at 10 min | 10 | 15 | 41 | 91 min | 3.2 h |
| Bought at 20 min | (16) | 23 | 50 | 105 min | 3.6 h |
| Bought at 60 min | | | 70 | 112 min | 3.6 h |
| Bought at 3 min, no boost | 3 | 14 | 56 | 2.2 h | 3.9 h |

- **A new player's first land:** land 4, at once. **About 40 minutes of the first 74 saved.** After the hour it fades: a buyer at
  60 minutes saves 4 minutes to land 6 and about 38 to land 7, almost all of it the boost.
- **Most of the value is the boost**, not the lumps; the shark's own $742/s matters only in the first 15 minutes.
- **x2 luck saves no time.** It is for hunting colours and being thanked; don't sell it as progress.
- **Does it break the early game?** It skips lands 1 to 3 for a buyer at 3 minutes, and the "typical" player sees only about an
  hour, so it is a real skip. But the Shop's 59-Robux pack is the same 50K Oxygen, so the pack skips nothing the Shop doesn't.
  $1M buys the seahorse's levels 2 and 3 and the first three auras, with about $690K over, so every later cash job remains.
- On the shark at 50K Oxygen: about 7 seconds a full meter. It is a ride, not a long one.

**Is it good value?** In time saved, yes, even at 149. On its face, no longer clearly. Beside the Shop's own 149 pack, both bought at 3
minutes:

| | land 5 | land 6 | land 7 | land 8 |
|---|---|---|---|---|
| 500K Oxygen (the Shop's, 149) | 3 min | 37 min | 2.0 h | 3.9 h |
| The Great White Pack | 10 min | 35 min | 86 min | 3.2 h |

The pack's lumps are now exactly the Shop's two bottom rungs (59 + 49 = 108). What a buyer sees first at 149 is 50K Oxygen beside 500K
for the same price; the hour and the shark carry the rest (the hour alone is 198 at Server Rush's proposed price; the reference's
server luck alone is 99 for 15 minutes). At **99** the lumps alone cover the price and the shark and the hour come on top: that is the
"obvious yes" a starter pack is for. Bought after an hour of play the 500K pack is the better one for land 6 (62 minutes against 70),
the pack still for land 7 (112 minutes against 2.4 h).

**Limits:** a **developer product**, not a pass (`Products.luau`'s Starter row is a Pass today: change it), once per account, for good; a saved flag checks it. **No clock and no struck-out price**: the project's own rule
([menus](../reference/fast-food-menus.md), "never: timers, struck-out prices"), and children buy here. It is hidden once land 6 is
held, so it never shows to a player it does little for. If the flag and Roblox's receipt disagree, the pack is still given: the player
has paid.

**The moment they buy**
1. The Shop closes. On the dock the Great White is shown at full size with the catch show's look ("Great White, Colossal"); the
   Oxygen and cash meters count up.
2. Two buttons: **RIDE IT** (the shark goes to the ride slot) and **TO THE TANK** (it earns there). It is in the tank until they
   choose.
3. The banner for the whole server: "NAME turned on x2 OXYGEN and x2 CASH for everyone, 1 hour!" A small chip with the
   clock and NAME stays for everyone.
4. Bought in a dive: the boost starts at once for everyone; the Oxygen, cash and shark come at the dock, as bought Oxygen does.

## The other deals
- **Reef Shark Pack, 39.** The first purchase: about 54 of Shop rungs for 39, and a shark to ride from the first dive. 25K Oxygen holds
  land 3 at once; bought at 3 minutes it puts land 4 at 4 minutes and land 5 at 17 (free: 16 and 29). Or drop it: with the Great White
  pack at 99 the two sit close together. No boost, so no
  random-item rules even later. The weak shark is honest: "Colossal" is its real size, land 1. Breaks the early game less than the
  59 pack does.
- **Helicoprion Pack, 399.** 5M Oxygen and $1B are 548 of rungs; the boost and a Legendary on top. Bought at 29 minutes it puts a player
  in land 6 at once and land 7 at 48 minutes (free: 2.5 h). Too much for a new player (land 7 at 20 minutes if bought at 3), so
  it is hidden until land 5 is held (about 29 minutes free; a Great White buyer gets there at 10, and it is then the next thing to buy).
- **Server Rush, 99, 30 minutes.** The same boost without a shark, bought again and again: the packs sell once an account, and this is
  what sells after them. Needs nothing the Great White pack's boost did not already build.

## The server hour, exactly
- **x2 Oxygen** doubles what the seahorse trains, after the aura. Not the refill on landing (that is already the whole meter), not
  Index claims, not bought Oxygen and **not the pack's own lump**.
- **x2 cash** doubles the tank's income each tick. Not selling, Index cash, bought cash or the pack's own lump.
- ***Later:* x2 luck** doubles the odds of Silver, Gold and Rainbow on each **new** wild fish; fish already swimming keep theirs.

| Colour | Now | x2 luck |
|---|---|---|
| Plain | 93.83% | 87.67% |
| Silver | 5% (1 in 20) | 10% |
| Gold | 1% (1 in 100) | 2% |
| Rainbow | 0.17% (1 in 600) | 0.33% |

  Colours only, the same in every land: a table of four rows that adds to 100% and one function to change (`Config.rollVariant`).
  Rarer fish and bigger sizes are left out because they raise what a fish needs, which would fill a new player's sea with fish too
  strong to ride. How long until the sea has turned over is not measured: if it takes most of the hour, re-roll fish out of sight.
- **Two bought:** the clock adds an hour each time. It never multiplies: x2 stays x2. Cap the clock at 6 hours.
- **The buyer leaves:** the hour carries on for the server that has it. The buyer's own end time is saved, so a server they join
  within the hour turns on until then (and a closed server doesn't eat what they paid for). Rejoining never adds time.
- **Who is named:** the buyer, by display name, on the banner and the chip. Extending: "NAME added 1 hour".
- **Own passes:** a future Double Oxygen pass would multiply with it (x4 for that one player); two server boosts never do.

## Roblox's rules on luck (*later*)
The launch packs hold no luck and nothing random, so by these pages none of them is a paid random item: no odds window, no
policy check, no twins.

From Roblox's own pages, read 2026-11-25 ([paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items),
[Community Standards](https://about.roblox.com/community-standards),
[PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService)):
- "Luck boosts" are named as a probability modifier, a paid random item. **A pack holding one is a paid random item whole**, and so are
  the Great White Pack, the Helicoprion Pack and Server Rush would be, once luck is in them (not the Reef Shark Pack).
- Before the purchase the player must be able to see every outcome's odds as numbers adding to 100%, what the boost changes, and
  (while it runs) odds that match. A bare "i" isn't enough: the card has an **Odds** button.
- Where `PolicyService` says paid random items are restricted for a player, they must not be sold one: **a second product at the same
  price without luck** (x2 Oxygen and cash for 90 minutes), sharing the once-only flag. Three packs hold luck, so that is **three more products** and three more cards.
- The game's content questionnaire asks about paid random items: the user answers it again.
- **Not confirmed, ask Roblox before launch:** whether a restricted player may be in a server where another's luck runs; whether a
  free wild catch under paid luck counts; which countries are restricted; whether the odds must list kinds and sizes too. Whether a
  countdown on an offer is banned we did not find; we use none.

## Two steps
1. **Launch:** the packs with x2 Oxygen and x2 cash. Nothing here needs Roblox's random-item answers.
2. **Later: luck.** Its odds window, live odds, the policy check, the twins and the questionnaire. Cheapest way in: put luck in
   **Server Rush only**, so the once-only packs never become paid random items and one twin is enough, not three. Someone who bought
   a launch pack is not owed luck: the card they bought never said it.

## What would have to be built
| Part | Who |
|---|---|
| Robux products (four developer products). *Later:* the no-luck twins, the content questionnaire, asking Roblox the open points | The user |
| **Saving switched on** (a once-only pack needs it), a grant of several things in one receipt, the once-only flag, the boost's saved end times | Game code |
| The server boost (clock, extend, banner text, the two multipliers). *Later:* `FishService` rolling with luck, the policy check | Game code |
| The pack's card (a new tall kind: 424 high against the Shop's 128 and 168; gradient text with an outline; the item blocks' studs at about the strength drawn; the outlined shark is a picture baked from the render, so it needs one upload and the user's yes), the banner and clock chip, the purchase moment, the old Starter pass row replaced. *Later:* the odds window | UI |
| The Great White: save the place (templates are in the open Studio only), a slot picture for the new model, check a 146-stud shark on the dock, ridden on land and in a tank (none checked) | Creatures, then map |
| Amounts and prices, the boost's numbers in the balance model, the model's base numbers for the five new kinds | Tuning |

## Questions only the user can answer
1. **Prices:** 99 (recommended now), 149 (as drawn) or 199 for the Great White pack, and 39 / 399 / 99 for the others? The facts: the reference's starter
   pack was 99 with a 24-hour clock and is now 39 / 149 / 279; of players who pay, most spend 1 to 800 Robux in all; prices
   of 250 to 400 beat 650; a poor-value starter pack cut spending across the whole game ([videos](../reference/roblox-videos.md)).
   A 199 sale leaves about $0.53, a 149 sale $0.40, a 99 sale $0.26: 99 earns more than 149 only if it sells more than three for
   every two. If 149 stays, the pack should hold more.
2. Answered: luck is added later.
3. Answered: 50K Oxygen and $1M.
4. **Which Great White:** plain Colossal, or a version no one can catch (a new model or colour, more work, more pull)?
5. **Is the clock-free, once-per-account rule right for you?** The reference runs a 24-hour clock.
