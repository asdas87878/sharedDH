# Secret events

The user, 2026-12-03: "are the secret events in the game yet? id like to add those, and make sure the mobile ui for it
works". They weren't: the ten Secrets (one per land, [roster](roster.md)) were in the data and the economy but never
swam. The idea is Ride a Dino's (the [reference](../reference/ride-a-dino.md), "Secret and Eternal spawns are zone
events announced in chat to the whole server"); the look and words are our own.

## Built (2026-12-03, behind `Config.Secrets`)

- **The draw.** `First` seconds after the server starts (90), then every `Every` seconds (300), the Secrets left from the
  last draw leave, and each land rolls its own `Chance` (0.3 in lands 1 and 2, down to 0.1 in lands 9 and 10), the lands
  in a shuffled order, until `Most` (2) are in the sea. `On` 0: no draws, and no Secret ever swims (as before).
- **One fish for the whole server,** made in its land where no one sees it, held in its land: past the land's end, out
  of sight, it comes round to the land's start. A draw's leftovers leave out of sight too.
- **The first player to tame it and keep it has it.** Everyone is told, and the fish leaves the sea with them (it is
  gone when they let go of it). With a full hold (`Tame.Carry`, 100) the tame stops at 97% and says "Full" once, so the
  Secret isn't spent on someone with no room for it; they can drop a fish and come back for it.
- **The news,** a line under the land strip for 7 s (`News`) and a line in the chat (`Chat` 1), both for every player:
  "**SECRET!** A Kelp Wyrm swims in KELP FOREST" ("An Aurora Jelly", "The Devourer") and "Name tamed the **Secret**
  Phantom Whale!". A player who joins late gets a line for each Secret swimming then. The line waits while the
  first-minutes lesson runs, while the end-of-dive catch screen or the catch card is up, and while a new land's plate,
  a tame's "CAUGHT!" or a fail's words are up (they sit where the line goes). A line that would have shown meanwhile is
  dropped, and once the screen is clear the Secrets still swimming are told again, once for each set of them (a rider
  tames every few seconds; told again each time, the same line came back all event long), so nothing old is told late; the tamer sees their own
  Secret's "CAUGHT!" and the chat line, everyone else the news line. The chat line never waits. Both Roblox chats work
  (Hugo's place ran the old one on 2026-12-03).
- **What a Secret earns** is the same rule as every fish (`Config.incomeOf`): 2 to 12.5 times its land's next best,
  e.g. the Pearl Serpent 394/s against the Archelon's 49/s, the Galleon Whale 75,000/s against the Xiphactinus's
  6,000/s, The Devourer 1.46B/s against Totality's 475M/s. Not tuned here.
- **Fixed on the way:** the hunters' visit could send a Secret (The Devourer) into another land; Secrets never hunt now.

Code: `Services/SecretService` (the draw, the news), `FishService.putSecret`, `endSecret`, `takeSecret` (the fish),
`RideService.onTamed(hook)` (any number of listeners now; LessonService's too), `Controllers/SecretController` and
`UI/SecretNews` (the line). `Net.News` carries "Spawn" or "Tamed", the fish, its land and the tamer's name; `Net.Folder`'s
"Secrets" lists the ones swimming ("land:Id,...").

## Checked (Studio, by script, Hugo's place, 2026-12-03)

`tools/studio/secret_check.py` (install, play, `cmd now ID|draw|ride ID|tell ID|full N|home|state`,
`do show|rect|log|close|page NAME`); the phone: `tools/studio/phone/news_dock.sh` and `news_ride.sh`.

- All ten Secrets made in their own lands; a draw replaced the last one's; `Most` held; the timed draw fired by itself.
- One pushed past land 4's end came round to land 3's start out of sight; one left at the draw once out of sight.
- A Coral Dragon tamed and kept: marked taken, the client heard "Tamed", gone when the rider went home.
- With 100 carried: "Full" once at 97%, no tame, the fish stayed free.
- The line in the legacy chat log and on the HUD at once.
- A tame told on the live event fish (`tell`): marked taken, the fish gone, off the "Secrets" list, "Tamed" heard.
- A Kelp Wyrm carried home and put in the tank by the deposit; the Index opened with it owned; the console clean of our
  scripts.

**The phone** (844 x 390, an iPhone on its side, `tools/studio/phone/sim.luau` and `measure.luau`; the longest lines:
"SECRET! A Phantom Whale swims in BONE GRAVEYARD" and a 20-letter name taming the Phantom Whale), on the dock and riding,
in every `Phone.Layout` (0 to 3). Riding: one fresh ride a layout, the line shown and measured in one call, the rider
Riding before, during and after (`news_ride.sh`):

| Layout | Line (phone points) | Height | Overlaps |
|---|---|---|---|
| 0, 2 | 206-637 across, top 102 (dock) / 121 (riding) | 27, one line | none |
| 1, 3 | 254-589 across, top 81 (dock) / 96 (riding) | 21, one line | none |

Clear of Roblox's top bar, the notch margins and the controls. Five faults the sweeps found, all fixed: the line clipped
the strip's "You" marker in layouts 1 and 3 (it now goes under everything the strip draws); it wrapped at half the
screen's width (a centred pill in a full-width band now); it sat over "GREAT DIVE!", and the catch card covered it; at a
tame, "CAUGHT!" (283 x 156 at the top left) sat over it; a new land's plate (300 x 44 at 88 points) takes the same place.
All four now hold it (held off while up, the swimming Secrets told 2 s after; checked with a stand-in "Caught" frame and
the plate itself, in layout 0), and so do Banners' plain "GreatDive" and "Miss" plates and a fail's words (from the code).
Three holds in a row with one Secret swimming: the line came on twice, told and told again once. A dock window opened on purpose (the Shop, the Index) still covers it, as it covers the whole HUD.
Capture: [the line on the phone view](../attachments/secret-news-phone.jpg) (a real timed draw, the Galleon Whale).

**Not checked:** a second player hearing it (one Play has one player); a real phone; a Secret tamed by hand on the
phone view with the new hold (the test rider's hop kept grabbing a nearby fish instead, so the hold was checked with a
stand-in frame; a real Secret tame was seen under the old code, with "CAUGHT!" over the line); the holds in layouts 1
to 3; DockNotes (from its places in code: mid and low screen, away from the line).

**Seen, the UI chat's:** at any tame on the phone (layout 0) "CAUGHT!" sits over the land strip and the stat rows.

**Live at the next publish:** `Secrets.On` is 1 in Config, so the next publish turns it on for everyone (v54, live since
2026-12-03 15:42 UTC, has none of it).

## Open (the user's to set)

- The numbers are a draft: `Every` 300 s, `Chance` per land, `Most` 2, `First` 90 s. More often or more at once makes a
  Secret less special; less often and most players never see one.
- Ride a Dino has an Eternal tier above Secret, also announced; we have none.
- A mark on the land strip for a land with a Secret in it (not built).
