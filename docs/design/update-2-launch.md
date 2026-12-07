# Update 2 launch: how to advertise the Second Dive

Up: [the second dive in the game](second-dive.md), [the portal areas](portal-areas.md), [the metrics log](../metrics/ride-a-fish.md),
[the game page](../plans/game-page.md). Images: p1 (Fumi) is making the update's event images (its note `update-2-images.md` was not in the repo when this was written). NULLROOM mission
"Ride a Fish update 2 prep", task p2 (Wren), 2026-12-07.

**State: a plan and drafts only.** Nothing is posted, created, renamed or spent. Every money line is Hugo's call. The
copy-ready text is in `/home/hugo/Pictures/Ride a Fish/update-2/text/` (outside the repo):
`name-promo-event.txt`, `description.txt`, `update-log.md`, `social-posts.md`.

## The short of it
1. **Update 2 is a free moment, not a paid one.** Roblox's own free tools (an Event with Notify Me, an update
   announcement, the Promotional Text field, a short name tag, new thumbnails) plus three short videos carry it. No ad
   money goes in until the metrics log's stop line is cleared (section 5).
2. **It speaks to players who are already deep.** A typical player needs about 5 hours to reach the Underworld, which
   holds the portal ([progression 2](progression-2.md)), and only 1 to 8 players return a day (metrics log). A paid ad
   for the update still has to sell the first hour; the five new areas can only be the tease in it.
3. **Publishing it reverses the Handoff's PortalAreas rule.** Every publish so far had to delete
   `Workspace.PortalAreas`; this one has to ship it. That publish path isn't written yet (section 2).
4. **The ~$500 tier is an either/or:** pay to open the game to under-16s (if it isn't open yet) or buy ads. Not both.
5. **Timing rule:** the first Saturday after every gate is clear, published around 15:00 UTC with the Event starting at
   17:00 UTC. US school break starts around 19 December, which makes Saturday 19 December the natural target if the
   gates clear by then.

## 1. Who this update reaches (from our own numbers)

From the [metrics log](../metrics/ride-a-fish.md), entry 2026-12-02, the only entry so far:
- **Players come from paid ads:** 91% sponsored ads (490 of 540), friends 14, Home recommendations 13, search 2.
- **Almost nobody returns:** D1 is 2.6% against a genre median of 7.8%. Sessions last 4.1 to 5.0 min against 9.0.
- **Devices:** tablet 229, phone 202, console 88, computer 24. That is 79% touch. Console sessions average 2.1 min.
- **Countries:** US 250 (46%), then the Philippines, UK, Brazil and Thailand at 25 to 29 each.
- **The log's standing order:** "pause or cut the running one until a build with the deposit card has been measured …
  Then rerun the same ad at the same budget, so the cohorts compare." The deposit card went live on 2026-12-02 and v114
  on 2026-12-06. **No later entry has measured either build.**

What follows:
- The Ads Manager's **Lapsed Players** audience (people who played 30 to 180 days ago) needs 20,000 lapsed players.
  **Recent Players** needs 10,000 (official doc). We had about 560 players in all as of 2026-12-02, so neither is open to us. "Bring
  old players back" can only be done with free tools: the update announcement, an Event's Notify Me, and the name tag.
- Most of the free reach is people who already favourited the game or opted in, which is a small group today. The
  short videos are the only free route to new players.
- All video and creative should be **9:16 for socials** (79% of our players are on touch) and **16:9 for Roblox**.

## 2. The gates: what has to be true before any of this

### 2a. The update must be ready (copied from Handoff, 2026-12-06 f3 entry; each is a hard gate)
- [ ] Hugo picks the pacing ([progression 2](progression-2.md), question 4).
- [ ] Hugo OKs the 35 style rows and Heartbeat Ray's prototype ([new fish struggles](new-fish-struggles.md)).
- [ ] The live owner can load the 36 meshes (they were uploaded as Hugo's account).
- [ ] m1's open items: a server wall at the portal, and a check on the "PortalStream" ask. The land strip's five tiles
      are done.
- [ ] Saddles for lands 11-15 (`Config.Saddles.Land` has ten).
- [ ] The Index tabs fit on a phone (37 to 39 px now, against a 55 px minimum).
- [ ] The Maelstrom's uncoil (a stub now).
- [ ] **Not measured anywhere yet (added here):** the frame rate on a real phone with the 39,437 extra parts, and
      what that does with StreamingEnabled off. Every frame number so far is from Hugo's PC.

### 2b. The publish itself: two different paths
**(a) Any publish before update 2: the Handoff rule as written** (Handoff, 2026-12-07 t1 entry):
- delete `Workspace.PortalAreas`;
- run `tools/studio/greybox/98_water.luau` again;
- clear the Workspace attributes `SecondDiveOn`, `PortalOn` and `TestRich`;
- `full_check.py place` must show only the two known items (`HandMapBackup`, `__Rojo_SessionLock`);
- disconnect Rojo before publishing, so the session lock doesn't go out.

**(b) The update-2 publish: not defined yet, and not mine to define.** `FishService` builds lands 11-15 only when
`Workspace.PortalAreas.SecondDive.Dive` is in the place ([second dive](second-dive.md)). So this publish has to
**keep** the map that every earlier publish deleted. The game-code chat and Hugo must write the steps. At least these
are open:
- The map stays in (39k parts).
- The combined water has to be in. Its bake (`SECOND=1 python tools/map/water_luau.py`) writes over `98_water.luau`,
  which the Handoff says never to commit. Someone has to decide where the shipped bake lives.
- `Config.SecondDive.On` and `Config.Portal.On` go to 1 **on main**. The Workspace attributes are Studio-only.
- `TestRich` comes off.
- `full_check.py place` will no longer show "only the two known items", so it needs a new expected list.
- `HandMapBackup` stays or goes (Hugo's call, as before).

Until (b) is written, the launch checklist (section 7) points to it and doesn't invent it.

### 2c. The under-16 gate: unknown, ask first
Roblox's current doc ([Kids and Select](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/publishing/kids-and-select.md),
read 2026-12-07) says:
- A game reaches under-16s only after **100 unique plays by highly engaged, age-checked players within 60 days**.
- Or the owner pays the **50,000 Robux expedited review**. It can be asked back as Robux after 90 days if the game
  keeps 25 highly engaged players.
- Either way it needs ID verification, two-step sign-in, a full content questionnaire, and the 1,000 Robux publishing
  fee or a Plus/Premium subscription at least two months old.

Our [Findings](../Findings.md) (2026-11-16) gave 250 plays, and a June 2026 forum post gave 500. The doc of today says
100, so the bar has dropped. Whether Ride a Fish has passed is unknown; the metrics log asks the same question.
**This decides the ~$500 tier** (section 5).

## 3. The free tier: Roblox's own tools (do all of it)

All of it from the official docs (creator-docs repo, last change 2026-12-05) unless marked.

| Tool | What it does | Limits (official unless marked) | Our use |
|---|---|---|---|
| **Event** (Creator Hub > Engagement > Events & Updates) | An event page with a share link, a card in the game page's Events section, **Notify Me** before the start, then an inbox notification and an optional push at the start | At most 10 ongoing or upcoming events. Thumbnail optional (the game's own is used without one; a separate one "will help"). Title, subtitle, description, category, place, private/public | "The Second Dive opens". Make it Public 3 to 7 days before the start so Notify Me can gather. Draft: `name-promo-event.txt` |
| **Off-Platform Featuring** (a tick box on the Event) | Roblox's marketing team may feature it on the App Store, Google Play and its own channels, free | Submitted **7+ days before the start**, public, accurate. Chosen on DAU growth, playtime, retention and money | Tick it if the start is 7+ days away. Odds are low at our numbers, but it costs nothing. Don't edit the event after submitting |
| **Trending Events chart** | A chart of live events | Needs **1,000 RSVPs** | Out of reach; noted so nobody plans on it |
| **Update announcement** (the old updates form, linked from the same page) | One line to every player who opted in, with a join link | **60 characters, once every three days**. Its stats: views, visit rate, unfollow rate | Send at the publish. Draft (56 chars): "The Second Dive is open! 5 new areas, 36 new creatures 🌀" |
| **Promotional Text** (Game details, **beta**) | Secondary text shown with the name (Continue row and game page, reported; "placements may change") | Beta; length not stated | The update line, so the name tag can stay short and come off sooner |
| **Name** | | Roblox's advice: keep it consistent ("renaming too often reduces the chances that players can find it"); "one or two well-placed emojis isn't harmful". 50 characters (our game-page note) | A tag for launch week only, then back to "Ride a Fish 🐟". One creator reported `[UPDATE]` being moderated (devforum, cause disputed), hence fallback D |
| **Home thumbnails** (personalization) | Roblox tests 2+ active thumbnails per player group and moves traffic to the winners hourly | 16:9, ideally 1920×1080. Up to 10 on the game page | Add 1 or 2 update thumbnails beside the current winner; don't restart the test daily (Roblox's advice) |
| **Video thumbnail** | Shown first on the game page, can show on Home | Must be authentic gameplay. Music from Roblox's own catalogue only. **3 uploads a month**, rejected ones count | A 16:9 cut of the launch video once the update is live (not before: it must show what's in the game) |
| **Badges** | Shown on the game page; the event description may name them | **5 free per game per 24 h (GMT)**, then 100 Robux each. Icon 512×512, cropped to a circle | 5 badges, one per area, all created the same day for free. **Needs new server code** (below) |
| **Experience notifications** | Custom per-player notifications | Needs a package and code | Not for this update; later ("your tank is full") |

**Badges brief (for the game-code chat; nothing in `src/` uses BadgeService today):**
- The five badges:
  - **Into the Beast:** "Rode through the portal into Inside the Beast."
  - **Starfall:** "Reached the Starfall Trench."
  - **Glitch Sea:** "Reached the Glitch Sea."
  - **Clockwork Deep:** "Reached the Clockwork Deep."
  - **The Golden Core:** "Reached the bottom of the Second Dive."
- **Awarded on the server**, from its own land tracking (`Zones.locate` per dive), never on the client's word.
- **Farming risk:** second-dive open item 2 says a client teleport to x -12,000 isn't checked yet. Until the portal
  check exists, badges could be farmed. That is one more reason the portal wall is a gate.
- Icons are p1's area art, 512×512, safe inside the circle.

## 4. Social: TikTok first, then Shorts and Reels (the roblox-ad rules)

Binding: Hugo's [Ad guidelines] and [Ad sounds] in the vault "Roblox Games", Ads/, read 2026-12-07. The full plan,
with shot list, text, caption and hashtags, is in `social-posts.md`. In short:

| # | When | Recipe | Length | Sound family | Line |
|---|---|---|---|---|---|
| 1 | Launch day, 1 to 2 h after the publish (the game must be live when people click) | **C, map fly-through**: five areas with five colours is C's whole case | ~18 s, two spots per area so the place changes every 1.5 to 2.5 s | 5 (sad / nostalgic remix), alternates from 4 | "Would you ride into our second dive? 🌀" (C's line must be a question or invitation) |
| 2 | 2 to 3 days before, **only if the date is fixed** | **A, hype teaser** | ~12 s | 1 (hard edit / phonk) | "THE SECOND DIVE" / the real day |
| 3 | 3 to 5 days after | **F, devlog**: bohdev's format had the best share rate of the six references (2.7%) | ≤ 60 s | 3 (slowed vocal phonk) | "Can you reach the bottom of our second dive???" |
| — | Daily, first week | Everyday clip: one new creature tamed or throwing its rider | 8 to 15 s | any family | the creature's name |

Rules that bite here:
- **Real footage of the build that ships.** Lands 11-15 exist only in Studio today. Film them with the
  `trailer-record` route once the update-2 place is set up; Hugo's playtest on 2026-12-08 is a chance to film.
- **Sound rights:** add the sound in TikTok's own picker for normal posts. For anything **boosted, Spark or paid, use
  the Commercial Music Library only**. YouTube and Instagram have their own rights, and a TikTok sound doesn't carry
  over. The sound is picked on the day from what is rising, never from memory.
- No "best", no "coming today" unless true, no voice-over, no feature list. One idea per video: the update.
- Accounts: the team's two TikTok accounts (Decisions, 2026-11-17). Post the same cut from both a few hours apart, not
  at once.

The zero-budget playbook adds two points. First, keep every clip: the organic clips are the creative bank for any paid
boost later. Second, try one in-game share moment later (a "LAND 15 REACHED" card a player would screenshot); that
needs code, so it isn't for this update.

## 5. Paid: Roblox Ads Manager, and the budget tiers

### What the Ads Manager is today (official doc, read 2026-12-07)
- **One campaign runs on both Home and Search.** Placements aren't picked one by one, and running ads "does not affect
  how your game ranks in Recommended For You".
- **Objectives:** Plays, Earnings (limited rollout) and **Qualify for Kids and Select**. The last reaches age-checked
  highly engaged players whose plays count toward the under-16 gate, and stops itself at the threshold. Its CPP is
  higher. Roblox's advice: fund it apart from Plays.
- **Audiences:** All Players, New Players, Recent Players (10,000+ needed), Lapsed Players (20,000+ needed).
  **Advanced targeting:** location, age, gender, genre, **device type**. Geo-targeting raises the cost per play
  (staff, devforum, via search).
- **Bidding:** automatic from a daily or lifetime budget, with a start date, time and duration.
- **Payment:** a card (18+; a $1 hold, and first-time card users are charged $5 at submission toward the first bill),
  or Robux converted to ad credits (13+). The minimum purchase is 1 ad credit, and conversion can't be undone. Unused
  credits come back when a campaign ends.
- **Creatives:** up to 10 thumbnails per campaign, shown as 16:9, spread evenly across players.
- **Review and learning:** moderation "within 24 hours" (assets up to 48 h); the first 24 h live are **Learning**.
  Reports can lag 48 h.
- **Attribution:** a new player's plays and spend count to the ad for 30 days. A player returning after 7+ days counts
  as "resurrected", for 7 days.
- **Not stated in the doc:** a minimum campaign budget, the Robux value of one ad credit, and a CPP figure. Second-hand
  figures only:
  - Roblox staff benchmarks (Nov 2025): average CPP about $0.0073 for Plays and $0.0187 for new users.
  - A forum reply: a 10-credit campaign minimum.
  - Third-party guides: "$5" and "5,000 Robux a day for 7 days".
  - **Treat all of these as unconfirmed.** The Ads Manager shows the real minimum when a campaign is set up.
- **Our own past ad:** about 110 players a day, but its spend is in the Ads Manager and not in our data (metrics log:
  "ask Hugo").

### Targeting, from our metrics
- **Leave console out** (device targeting) until the gamepad's first five minutes are fixed. Console sessions average
  2.1 minutes.
- **Keep geography broad.** The US is our biggest market, but narrowing to it raises the CPP. Revisit once a
  US-only D1 can be read.
- **Creatives:** keep the current winning thumbnail and add the update thumbnails. Most clicks come from people who
  have never played, so at least one creative must sell the first hour (a rider on a big fish), not only the deep
  areas.

### The rule for every paid tier
1. **No ad money until the next metrics entry** reads the deposit-card build (v114 or later), with about 300 new
   players from the **same old ad at the same budget**. The log's proposed stop line: D1 under 4% after about 300
   players and two rounds of fixes means stop paying for ads.
2. **Rerun the old creative first, then the update creative.** Never change the build and the creative in the same
   window, or neither result can be read.
3. Every campaign gets a **lifetime budget** (a hard cap) and its stop-loss is written down before it starts.

### The tiers
| Tier | Money | What | When |
|---|---|---|---|
| **Free** | $0 | All of section 3, all of section 4, the description and log text | Always; it's the plan |
| **Small** | about $20 to $60 | **Step 1:** the old ad again, same budget and settings as before (the measurement the log asks for). **Step 2, only if D1 ≥ 4%:** a Plays campaign, All Players, console off, broad geo, the old winner plus two update thumbnails, a lifetime budget over 3 to 5 days. It starts only once the update is live (a creative must show what a player can do today, so no update thumbnails before the publish) | After the next metrics entry |
| **~$500** | about $500, **one of two** | **(A) If the under-16 gate isn't passed:** open the game to under-16s first, since our players are mostly under 16 and ads can't reach them until then. The cheap way is a capped **Qualify for Kids and Select** campaign toward the 100 highly engaged plays. The sure way is the **50,000 Robux expedited review** (about $500 in bought Robux; it comes back as Robux, not dollars, after 90 days if the game keeps 25 highly engaged players). ****Note: the user left the 50,000 Robux fee out on 2026-11-17 (Decisions: about $200 in all); it is listed only because this task asked for a ~$500 tier.** (B) If it is passed:** about $300 of Plays ads in three stages with a stop after each ($50, then $100, then $150; stop if that cohort's D1 is under 4%), about $100 to boost the best organic clip on TikTok (Commercial Music Library only), and about $100 kept back | Only on Hugo's word, and above the ~$200 total set on 2026-11-17 (Decisions) |

Not ours to spend on: Rewarded Video and the coming pre-roll ads are ways to **earn** (the monetisation task's
territory), not to advertise. Rewarded Video needs the content questionnaire and is only shown to players 13+.

## 6. Timing
- **Day:** Saturday. Roblox is busiest at weekends; one tracker puts the peak on Saturday evening UTC
  (third-party, via search). Big updates in the genre land on Saturdays at fixed UTC times (Ride a Pet's update 1:
  Saturday, 14:00 UTC).
- **Hour:** 46% of our players are in the US, and North America peaks about 20:00 to 02:00 UTC (third-party). So
  **publish around 15:00 UTC, and start the Event and send the announcement at 17:00 UTC** (noon US Eastern, 9:00
  Pacific, 17:00 UK). That leaves two hours to see live servers boot before anyone is told, and the US afternoon and
  evening to fill them. The Philippines and Thailand are asleep then (01:00 and 00:00); they come in on the Sunday.
- **Date:** not fixed. Hugo's playtest of lands 11-15 is 2026-12-08, and the gates in section 2 are open. The rule:
  **the first Saturday after every gate is clear.** Saturday 19 December, the start of most US winter breaks, is the
  natural target; Saturday 26 December is the fallback. Christmas to New Year has Roblox's biggest days (a commercial source, via search).
- **Don't publish on a Friday night and leave.** The doc recommends restarting servers after a publish, and somebody
  should watch the first hour.

## 7. Launch-day checklist

**T-7 to T-3 (once the date is fixed)**
- [ ] Every 2a gate is ticked, and the 2b publish path is written by game-code and Hugo.
- [ ] The five badges exist (created the same day, so all five are free), with their award code merged.
- [ ] The event is created (Private), with p1's thumbnail; tick Off-Platform Featuring if the start is 7+ days away.
      Featuring says not to change the event after submitting, and the Private-to-Public flip may count as a change.
      So for featuring, create it final and Public at T-8 or earlier. That commits to the date in public.
- [ ] Footage filmed from the update-2 place; videos 1 and 2 cut and checked against the Ad guidelines' "Done when"
      list; the sounds picked with their rights stated.
- [ ] Every line of the drafts checked against the build: the fish count in the Index, the saddles, the badges, and
      anything that didn't ship struck out.
- [ ] Hugo has said yes to: the name, the posts, and any money.

**T-3**
- [ ] Event → Public (Notify Me opens). Post video 2 (teaser) only if the date is certain.
- [ ] Optional: name tag E (countdown). Skip it if renaming twice in a week feels like too much (Roblox: keep the name
      consistent).

**Launch day (Saturday)**
- [ ] 13:00 UTC: Studio set up by the **2b path**; `full_check.py all` boots, dives, fails home, no errors; the portal
      ridden into land 11 once.
- [ ] Rojo disconnected (no `__Rojo_SessionLock`).
- [ ] Audience > Reach checked: if it asks for a fee or subscription to update for all ages, stop and ask Hugo (the
      doc says the fee or subscription is needed "when you publish a new game or update an existing one for all ages
      audiences").
- [ ] 15:00 UTC: **File > Publish** (not Publish As) from the cloud place; note the version and the exact time;
      restart servers.
- [ ] Join the live game from a phone: through the portal, land 11 loads, a fish is tamed, no console errors.
- [ ] Name → tag A; Promotional Text → the pick; description → `description.txt`; add the update thumbnails beside
      the winner.
- [ ] 17:00 UTC: the Event starts (scheduled); send the update announcement (56 characters).
- [ ] 17:00 to 19:00 UTC: post video 1 from both TikTok accounts a few hours apart, then on Shorts and Reels.
- [ ] Handoff entry: version, publish time and what shipped (the next metrics entry reads from that time).

**T+1 to T+7**
- [ ] A daily clip (one new creature a day).
- [ ] T+3 to T+5: video 3 (devlog). A second announcement is allowed after 3 days; send it only for something new.
- [ ] T+2 and T+7: a metrics entry: D1 and session length for the cohort from the publish time, how many returning
      players reached land 11, the Event's RSVPs, the announcement's visit rate.
- [ ] T+7: name back to "Ride a Fish 🐟"; Promotional Text stays while the Event runs (14 days).
- [ ] Only after the metrics entry: the small paid tier, step 1.

## 8. The drafts (copy-ready, in `/home/hugo/Pictures/Ride a Fish/update-2/text/`)
- **`name-promo-event.txt`:**
  - Names A to E, with A the pick: "[🌀 SECOND DIVE] Ride a Fish 🐟", 29 characters.
  - Promotional Text, three options.
  - The update announcement, 56 characters.
  - The event's title, subtitle, description and settings.
- **`description.txt`:** the game-page description with an "UPDATE 2" block on top, 877 characters (limit 1000). Its
  main-dive line is shortened from [the game page](../plans/game-page.md) to make room.
- **`update-log.md`:** the longer log for the event, Discord and video descriptions. Its lines for saddles and badges
  are marked "only if they ship".
- **`social-posts.md`:** videos 1 to 3, shot list, text, captions, hashtags, sound families.

Facts the drafts use, checked in the code and notes:
- 36 new kinds: 7 + 8 + 9 + 6 + 6 in `Config.FishStats` lands 11-15.
- The area names and order from [second dive](second-dive.md); [progression 2](progression-2.md)'s hours table uses
  an older order, and its land names weren't used.
- Depth 2,700 m to about 4,150 m.
- The portal stands in the Underworld's second lap, and the lane still runs on past it (`Config.Endless`; the planned end is in [progression 2](progression-2.md) and not built). So the drafts say "deep in the Underworld", never "its end".

The game's total creature count isn't stated anywhere in the drafts. `Config.FishStats` has 119 rows and the game page
says 84 before the update, so check the Index count on the day.

## 9. Sources, and how sure each is
**Official (Roblox's creator-docs repo on GitHub, the source of create.roblox.com; read 2026-12-07, last change
2026-12-05):**
- [Ads Manager](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/promotion/ads-manager.md)
- [Experience events and updates](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/promotion/experience-events.md)
- [Kids and Select](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/publishing/kids-and-select.md)
- [Publish games and places](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/publishing/publish-games-and-places.md)
  (name advice, Promotional Text, the fees)
- [Badges](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/publishing/badges.md)
- [Thumbnails](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/publishing/thumbnails.md)
- [Advertise](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/promotion/advertise.md)
- [Rewarded video](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/promotion/rewarded-video-ads.md)
- [Experience notifications](https://github.com/Roblox/creator-docs/blob/main/content/en-us/production/promotion/experience-notifications.md)

**Devforum, seen through search summaries only (WebFetch was refused for this task):**
- [Home + Search combined, benchmarks, classic flow sunset](https://devforum.roblox.com/t/ads-manager-updates-home-search-combined-new-benchmarks-and-sunsetting-the-classic-flow/4084863):
  the CPP benchmarks of Nov 2025, the 10-credit campaign minimum (a reply).
- [Promotional Text beta](https://devforum.roblox.com/t/beta-promotional-text/4973915): November 2026, where it shows.
- [Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717):
  June 2026, 500 highly engaged players then. The doc now says 100.
- [RDC26: what we announced](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880): discovery weighs
  retention over the first 28 days; pre-roll ads "coming soon"; developer push notifications late 2026.
- [Rewarded video for all ads-eligible creators](https://devforum.roblox.com/t/rewarded-video-ads-are-now-available-to-all-ads-eligible-creators/4063278).
- [Name tags and "[UPDATE]" moderated](https://devforum.roblox.com/t/game-name-filtering-out-even-though-being-updated-not-updating-on-game-page/3110096),
  [countdowns in names](https://devforum.roblox.com/t/dont-mark-games-as-updated-when-altering-metadata/4069658).

**Third party, through search only (indicative):**
- [When is Roblox busiest](https://rowatcher.com/news/when-is-roblox-busiest-we-mapped-every-hour-of-the-week): the
  Saturday-evening UTC peak.
- [rolearn timing](https://rolearn.dev/timing/how-it-works/): North America 20:00 to 02:00 UTC.
- [Ride a Pet update 1](https://allthings.how/ride-a-pet-update-1-release-time-and-countdown/): Saturday, 14:00 UTC.
- [rowatcher on ad minimums](https://rowatcher.com/news/roblox-ads-in-2026-the-minimum-budget-that-actually-works):
  not trusted.

**House rules (ours, not measured):**
- the 15:00 / 17:00 UTC split;
- the T-7 to T+7 plan;
- the tier amounts;
- posting the same cut from two accounts hours apart.

## 10. Open, for Hugo
1. Is the current Roblox ad paused, and what did it cost? (The metrics log asks too.)
2. Has the game passed the under-16 gate (Creator Hub > Publish Settings > Manage Audience)?
3. Who writes the 2b publish path, and where does the shipped combined water live?
4. Badges: yes to the five, and to the server code for them?
5. The date, once the gates are clear: 19 December, or later?
6. Any money at all for update 2, and which tier?
