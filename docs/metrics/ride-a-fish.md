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
recommendations 13, search 2. Devices: tablet 229, phone 202, console 88, computer 24 (79% touch, 16% console); average session computer 7.1 min,
phone 4.4, tablet 4.3, console 2.1. Countries: US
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

**Actions, by expected effect for the effort** (the team's own plan for both leaks: [funnel](../design/funnel-2026-12-01.md)):
1. **Publish the deposit card (step 6).** It is on main since 2026-12-01 and not live (Handoff, "The deposit card"): home
   with fish in hand, a card shows what the tank will earn, one press, a first-deposit bonus. 185 of 484 players stop here.
   How many had nothing to deposit is unknown. In live v27 (10:18 UTC 2026-12-01) a player can equip their only catch on
   the dock at the Deposit step and then gets no card; main closes it (`Config.Lesson.HoldCatch`, c4d3504, 17:09 UTC the
   same day), so it ends with the next publish (the game-code chat, 2026-12-02).
2. **The road to the Coral Reef (step 9).** The first reef fish takes about 5 minutes of play (pacing sim) against
   4 to 5 minute sessions, and the Train lesson ends after any Oxygen gained, so a player can leave the seahorse at about
   150 and dive for reef fish that need 525+ (funnel note, 0b). Keep the Train step to `Config.lessonGoal()` and show the
   number on the seahorse; then section 2's shorter road and a NEXT: CORAL REEF line.
3. **The controller.** Average session by device (Nov 26 to Dec 2): computer 7.1 min (24 players), phone 4.4, tablet 4.3,
   console 2.1 (88 players). Play the first five minutes with a gamepad first; touch next (the 2026-11-29 publish note:
   tablet not covered).

**Split by date (2026-12-02, through Dec 2):** players who joined from Dec 1 (v27; 243, still counting) deposit at 70%
and tame in the Coral Reef at 58%, against 61% and 40% for Nov 26 to 29 (312). Both steps are still the weakest.

**Attribution:** the next publish bundles the deposit card (and its faster timing, f84c0b5) with hook rounds 1 and 2,
the sounds, lag and money fixes and the phone UI (Hugo's place, saved as version 34, not published). The next check reads
the bundle; write the publish time in Handoff.

**The ad:** pause or cut the running one until a build with the deposit card has been measured. Six days earned 70 Robux
against a spend this data doesn't show (ask Hugo). Then rerun the same ad at the same budget, so the cohorts compare.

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
- Builds changed inside the window (packs and the phone ride button live 2026-11-29, v27 2026-12-01): the numbers pool
  them. D1 by device isn't offered by the API, so the console finding rests on session length alone.

**Everything else that's weak** (funnel order; measured unless marked):
- Discovery: 91% paid; Roblox recommendations 13, search 2, friends 14. At this D1 and session length Roblox won't
  recommend it. Unknown: whether the under-16 gate ([Findings](../Findings.md) 1) has been passed; ask the user and Hugo.
- Coming back: 1 to 8 returning players a day, our own accounts among them. Nothing waits for tomorrow: no daily
  reward or streak, and nothing at join shows what the tank earned offline (team's notes).
- Session: US 3.6 min (250 players, our biggest market); iOS 4.0, Android 4.8, Windows 7.2, Xbox 2.8, PlayStation 1.9.
- Money: 2 buyers; on Dec 1, 31 new players opened the Shop, 21 at the packs, none bought. Not the bottleneck yet; the
  funnel note's rule fits (no Robux offer before the first deposit).
- Servers: 1 to 2 at once, nearly always solo, so no social pull. Max players against the 8 plots: not checked (notes).
- Measurement: no quit event, nothing after step 9, DeepestLand undercounts, our accounts in the data. D1 by device or
  source isn't offered by the API.
- Releases: main far ahead of live, the live version and publish times unrecorded, the next publish bundles many changes.
- Phones: about 59,000 parts, tablet not covered at the last publish (notes, not measured).

**A proposed stop line (the user's call):** if players on the new build still return under 4% the next day after about
300 of them and two rounds of fixes, stop paying for ads and decide whether to pivot (Decisions, 2026-11-17).

**Published 2026-12-02, just before 18:47 UTC** (Handoff, c70efb0): main through a64ebf7, the deposit card with its
shorter wait, the deposit-step equip guard and everything since v27. The next cohort counts from that time; a second small
publish (spawn step, pack icon) follows.

**Next check:** when the deposit card (and, if ready, the reef fix) is live and about 300 new players have come through the same ad (about three
days at today's rate). Compare D1, session length and funnel steps 6 and 9 with this entry; D7 for the Nov 26 to 28 cohorts
from Dec 3.
