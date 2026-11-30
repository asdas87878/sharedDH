# Analytics: how Claude reads the game's numbers, and what the game sends

The user, 2026-11-30: "make a ride a fish game analytics viewer, how can i hook you up to game analytics for ride a fish
aswell". Checked against Roblox's own docs the same day (Open Cloud Analytics Query API, Benchmarks API, AnalyticsService).

**State (2026-11-30):** the viewer page exists ([Ride a Fish analytics](https://claude.ai/artifact/Y3Sgm7eBZnUcARQZPa3arx),
private until the user shares it) and shows "no data yet" plus the public page's numbers. `tools/analytics/fetch.py` works
without a key. **Waiting on Hugo for the key.** `src/server/Services/Analytics.luau` and its hooks are in (the game-code and
UI chats said yes, 2026-11-30), behind `Config.Analytics.On` (1; 0 sends and prints nothing). Roblox counts nothing until a
publish. **Checked so far (2026-11-30):** StyLua, selene (no new warnings), the Rojo build; one Studio turn, but in a place
that was not Ride a Fish ("Place1", no plots or water): every hooked service loaded without error, direct calls to the
module printed, both throttles held, and the shop's remote reached the server from ShopScreen. **Not seen yet:** any hook
firing in play (sale, income, training, a fail, the deepest land, a purchase), the land a fail finds, the page a shop
open carries (the print showed `{fields}` then; it now prints them), and the trickle's minute flush. The offline lune
checks were not run (lune is not on this PC); Analytics looks up AnalyticsService and its Enums only inside the guarded
send, so a stand-in `game` should not trip on it. Next Studio turn, in the real place: dive, sell, train a minute, fail
once, open the Shop at a page, and read the `[Analytics]` lines. Nothing here is live until then, except the onboarding funnel, which LessonService
already sends (`Config.Lesson.On` 1, `Lesson.Count` 1).

## The way in (recommended): an Open Cloud key from the game's owner

The game (universe 10778557502, "[🦈]Ride a Fish") is on **Hugo's account** (user 8607502680), so Hugo makes the key. Once:

1. Hugo: [Creator Dashboard → Open Cloud → API Keys](https://create.roblox.com/dashboard/credentials) → **Create API Key**.
2. Name it "Ride a Fish analytics (read)". Under **Access Permissions** pick the system **universe-analytics**, add
   **Ride a Fish** as the experience, and tick only the operation **`universe.analytics:read`**. Nothing else.
3. Leave IP restrictions empty (or add the two PCs' addresses), set no expiry or a long one, and save. Copy the key once.
4. Give it to the user privately (not in the repo, not in a chat with Claude, not in Discord's public channels).
5. On each PC that should read it, the user saves it as one line in `~/.config/ride-a-fish/analytics-key`
   (`C:\Users\<you>\.config\ride-a-fish\analytics-key`), or sets the env var `RIDEAFISH_ANALYTICS_KEY`. That file is outside
   the repo, so it never syncs.
6. Run `python tools/analytics/fetch.py`. It prints what it got. Then ask Claude to "update the analytics viewer": Claude
   uploads the files in `tools/analytics/out/` (gitignored) to the page.

A key that is not used for 60 days stops working by itself; a refused key shows on the page as "the key was refused (401)".
To cut it off, Hugo deletes it on the same page. The key can only read analytics of this one game.

Why this way: it is the only official read path for the Creator Dashboard's numbers (retention, revenue, funnels, economy,
custom events, benchmarks), it is read-only, and the data never leaves Roblox except into our own private page. The
Studio connector's `open_cloud_invoke` could do the same with an OAuth grant, but it needs Studio open and a scope granted
in Assistant Settings, and it failed here (no scope granted): a fallback only.

Hand exports: the Creator Dashboard's CSV export is the fallback if a key is never made. Whether it holds anything the API lacks was not checked.

## What the viewer shows

Players a day (new, peak at once), D1 and D7 retention, session minutes and playtime per player, Robux a day and per daily
player, the payer share, each against Roblox's own benchmarks (median and top 10% of comparable games, the Benchmarks
API: "what good looks like" comes from Roblox live, never from memory), the onboarding funnel's drop-off per step, how deep
players get and where they fail (by land), and where coins and Oxygen come from and go. Public numbers (players now,
visits all time, favourites) come from the game page without a key. Every empty part says "No data yet"; no number on it is
made up. It shows the last fetch: no timer, no live connection. Not known until the first keyed fetch: whether retention and
the payer share come as a fraction or a percent (the page reads above 1 as a percent), and the raw values of `IsNewUser`
(fetch.py accepts true/1/new). Check the first real numbers against the Creator Dashboard.

## What the game sends (AnalyticsService, server only)

`src/server/Services/Analytics.luau`, one call per event, no other service required, every call spawned and pcall'd. In
Studio nothing is sent (Roblox only counts a published game); each call prints `[Analytics]`. No player names: Roblox keys
events to the player itself.

- **Onboarding funnel** (already live, LessonService): 1 Joined, 2 Left the dock, 3 First landing, 4 First tame, 5 First
  dive ended, 6 First deposit, 7 Rode the seahorse, 8 Second dive, 9 Tamed a Coral Reef fish. Not changed.
- **Economy**, currencies `Coins` and `Oxygen` (max Oxygen; the meter is not counted):
  - Coin sources: sell (`Gameplay`, `Sell`), tank income (`Gameplay`, `TankIncome`, added up and sent once a minute a
    player), the Index (`Gameplay`, `Index`), offline claim (`TimedReward`), Robux purchases (`IAP`, the product key).
  - Coin sinks (`Shop`): trainer level, aura, sub, plot stage, fuse.
  - Oxygen sources: training (`Gameplay`, `Training`, added up a minute), the Index, Robux purchases (`IAP`).
- **Custom events**: `DeepestLand` (a new personal deepest land; value the land number, field 1 "03 Kelp"), `Fail` (value
  the land, field 1 the land, field 2 how: the fail kind, "Drown" or "Miss"), `ShopOpened` (at most once in 30 s a
  player), `Sold` and `Bought` (once a player a server; read with "new players" for the share who sell or buy in their first
  session).

Roblox's limits, checked: 120 + 20 × players-now requests a minute across all kinds (more are dropped silently), 10
currencies, 10 funnels, 100 custom event names, 3 fields with 8,000 combinations, the top 20 kinds and top 100 items
kept, 90 days kept from the last event, charts about 24 hours after the first events. Check after a publish: Creator
Dashboard → the game → Analytics → View Events (and its Error Report).

Where the hooks are (2026-11-30, each one line or a small block, every one through `Analytics`):
- AquariumService: the sale (`Sell`, and `Sold` once), tank income (trickle), fuse, plot stage (`Plot<n>`).
- TrainService: training Oxygen (trickle, after `RideService.train` took it), a trainer level (`Trainer<n>`).
- AuraService (`Aura<n>`), SubService (`Sub<n>`): after the coins are spent.
- IndexService: a claim's Oxygen and coins. OfflineService: the claim (`TimedReward`), a redeemed credit and the triple
  (`IAP`).
- RideService: `Analytics.failHere` for a drown with no fish, a fish's own fail (its kind) and a miss; never when the fail
  is soft (sandbox, no-fail). The land comes from where the player is (`Zones.locate` on the folded position, from Net's
  "Zones"), so an endless lap is never past the last land. BestService: a new deepest land.
- PurchaseService (UI chat's): inside the receipt block after `SaveService.gave`, pcall'd, so a repeat receipt never counts
  twice and analytics never fail a grant. A new handler takes Purchase "ShopOpened": the page only if it is a real section
  title (40 characters at most), else "Other". ShopScreen (UI chat's): `open` sends it on a real open, with the page
  `goTo` asked for.

## What can't be known until the game has players

Everything but the public page: retention needs a day (D1) or a week (D7) of new players; money needs purchases; the
funnel, depth and economy need a publish with the hooks in and about a day for Roblox to show them; benchmarks need our
own numbers for the same days. With few players the numbers are noisy: under a few hundred new players a day, read them
as a direction, not a verdict.

## Privacy (not verified from a primary source)

The Roblox docs pages read here (HttpService, the analytics guides) say nothing on it. The design keeps everything inside
Roblox's own tools: no HttpService to anyone else, no names, no chat text. Roblox's Creator Analytics terms and its rules
for under-13 players were seen only through secondary sources; read them before sending anything outside Roblox.
