# Ride a Fish: where we are (metrics log)

Newest first. Each entry: the numbers against Roblox's own live benchmarks, one decision, at most three actions, and when
to look again. Data: Roblox's Analytics Query API and Benchmarks API through `tools/analytics/fetch.py` (Hugo's read-only
key), viewer: [Ride a Fish analytics](https://claude.ai/artifact/Y3Sgm7eBZnUcARQZPa3arx); the shareable write-up of each entry: [where we are](https://claude.ai/artifact/LPS7rkzrPP3nidmgrg2FdK). How it is read:
[analytics](../design/analytics.md). The actions are proposals until the user or Hugo says yes.

## 2026-12-02 · live since 2026-11-26 · 540 new players · source: 91% sponsored ads · geo: 46% US

**Decision: ITERATE. Don't add ad money yet.** The ads bring players (about 110 a day), but almost none come back: 2.6% the
next day against 7.8% for the median game of the genre. Every extra Robux of ads now buys players who leave. Fix the first
session, then rerun the same ad and compare.

| Metric | Ours | Genre median / top 10% (Roblox, Nov 24 to Dec 1) | Status |
|---|---|---|---|
| D1 retention (pooled, Nov 26 to 30) | 2.6% (11 of 422) | 7.8% / 15.5% | **Weak: a third of the median** |
| D7 retention | not yet (first cohort reaches day 7 on Dec 3) | 0.6% / 2.4% | — |
| Session length | 4.1 to 5.0 min (last 4 days) | 9.0 / 19.2 min | **Weak: half the median** |
| Playtime per player a day | 4.3 to 6.0 min | — | — |
| Paying share | 0.36% (2 of about 560) | 0.5% / 2.1% | Too few to read |
| Robux per player a day | 0.13 (70 Robux in 6 days) | 0.31 / 2.8 | Too few to read |
| Most players at once | 1 to 2 | — | Servers are nearly always solo |

Where the players come from (Nov 22 to Dec 2, players by source): sponsored ads 490, other 21, friends 14, Roblox home
recommendations 13, search 2. Devices: tablet 229, phone 202, console 88, computer 24 (79% touch, 16% console). Countries: US
250, then the Philippines, UK, Brazil and Thailand at 25 to 29 each.

**The first weak stage: retention, and it starts in the first session.** The onboarding funnel (540 new players):

| Step | Players | Of the step before | Of all |
|---|---|---|---|
| 1 Joined | 540 | | 100% |
| 2 Left the dock | 506 | 94% | 94% |
| 3 First landing | 503 | 99% | 93% |
| 4 First tame | 503 | 100% | 93% |
| 5 First dive ended | 484 | 96% | 90% |
| **6 First deposit** | **299** | **62%** | 55% |
| 7 Rode the seahorse | 265 | 89% | 49% |
| 8 Second dive | 236 | 89% | 44% |
| **9 Tamed a Coral Reef fish** | **105** | **44%** | 19% |

The start works: 90% get through a whole first dive. Two places lose most players:
- **After the first dive, 38% never put their catch in the tank** (185 players), the biggest single drop.
- **Of those who dive a second time, 55% never tame a Coral Reef fish.** The game's own events (Dec 1, about 118 new players)
  agree: fails pile up in the first two lands (46 players failed in the Shallows, 49 in the Coral Reef, 19 in the Kelp
  Forest, 10 in the Shipwrecks).

Also from Dec 1: 16 of about 118 new players sold a fish (14%), 31 opened the Shop (26%; 21 of them at the packs), none
bought.

**Actions, by expected effect for the effort:**
1. **The first deposit (step 6).** After the first dive, put the catch in the tank for them, or point at the tank the
   moment they are back and make it one press. 185 of 484 players stop here. (Game-code and UI chats; LessonService is
   where the step lives.)
2. **The Coral Reef wall (step 9).** Make the first two lands kinder in the first sessions: more Oxygen or easier fish
   for a new player until they have tamed in the Coral Reef. (Tuning chat's numbers; check against the fails by land.)
3. **Check the first five minutes on a tablet and a phone.** 79% play on touch, tablets most of all, and the last publish
   note says the tablet was not covered. A layout or control problem there would explain short sessions on its own. Console
   (16%) needs a gamepad pass too.

Then, with 1 and 2 published, **rerun the same ad** at the same budget, so the next cohort compares with this one.

**Data caveats**
- 540 players, 91% from one ad: a direction, not a verdict, and it says nothing yet about players Roblox recommends.
- The ad side (spend, impressions, click rate, cost a player) is in the Ads Manager, not in this API: needed before any
  call on whether the ad itself works.
- The coins and Oxygen totals are almost all the owners' own accounts (returning players: 614B of 615B coins in). Leave
  owner and tester accounts out of the analytics before reading the economy.
- The custom events have one day of data (live Dec 1). DeepestLand undercounts: 25 players are recorded reaching the Coral
  Reef but 49 failed in it. BestService only sends it when the depth gauge sets a new best, which likely misses lands
  entered at a shallower depth. Read Fail for depth until that is fixed.
- 2 purchases in 6 days: nothing about prices can be read.

**Next check:** when the fixes for 1 and 2 are live and about 300 new players have come through the same ad (about three
days at today's rate). Compare D1, session length and funnel steps 6 and 9 with this entry; D7 for the Nov 26 to 28 cohorts
from Dec 3.
