# Update 2 images: the pick list

Up: [the second dive](second-dive.md), [portal](portal.md). NULLROOM task p1, 2026-12-07 (overnight). **Hugo picks.**
Nothing was uploaded.

Images to announce update 2 (the second dive behind the portal: Inside the Beast, Starfall Trench, Glitch Sea,
Clockwork Deep, The Golden Core; the partner's 36 new fish), in four styles. Each style has a game-page thumbnail,
an Event / Update image, a social square and an icon.

**Overview:** `~/Pictures/Ride a Fish/update-2/images/overview.png` (every image, plus each icon at 150 px and
100 px with rounded corners, the sizes Roblox shows it at). The files sit in the same folder.

## The four styles

| | Style | Thumbnail (1920x1080) | Event image (1920x1080) | Social (1080x1080) | Icon (512x512) |
|---|---|---|---|---|---|
| **A** | **Bold cartoon**: a sunburst, the portal's swirl, a rider on the Error Angler bursting out, huge yellow outlined text | "THE SECOND DIVE!", "36 NEW FISH!", "UPDATE 2" | "UPDATE 2 / THE SECOND DIVE / THROUGH THE PORTAL: 5 NEW AREAS", a rider on the Maelstrom in the swirl, one fish of each land round it | "RIDE A FISH", the title, both counts | The Error Angler's face with a rider, the swirl behind, a red "2" |
| **B** | **Cinematic deep**: the Starfall render sunk in dark water, light from above, a giant out of the dark, small spaced type | The Deepwhale looming, "THE SECOND DIVE", "5 NEW AREAS · 36 NEW FISH" | The Ruinback rising in Golden Core light, "FROM 2,700 M DOWN TO THE GOLDEN CORE" | The Deepwhale and the title | The Great Swallower's jaws in red murk |
| **C** | **Collector cards**: each fish on a card in its rarity's colours (the game's Rare blue, Epic purple, Legendary gold, Mythic ember) over its land's colour | A fan of five cards (Rare to Mythic), "36 NEW FISH!" | "COLLECT ALL 36": all 36 as small cards in land order, half shown, half as "???" silhouettes | Six Mythic and Legendary cards | One Maelstrom Mythic card |
| **D** | **Map reveal**: the partner's five area renders as slices, numbered 11-15, a dive path through them with one fish of each land | Five slanted slices, "5 NEW AREAS!" | "NEW MAP: THE SECOND DIVE": the portal, then the five lands as a level path going down | The five lands as bands going down, with a depth ruler from 2,700 m | A rider on the Molten Dunkleosteus over the slices, a "2" |

**My pick:** **A** for the thumbnail and icon, because they read best small (look at the 400 px and 150 px copies in
the overview). **C's "COLLECT ALL 36"** for the event image: Roblox advises an event image unlike the game-page
thumbnails, and C's is. **B** is the strongest single picture but the weakest small: its type disappears at 400 px.
**Icon:** A's and D's icons carry a "2", so they are for the update only and need swapping back later. **B's Great
Swallower** has no text and reads best of the four at 100 px: the pick if the icon should stay after the update.
Roblox can rotate several home-page thumbnails (personalization, 2 to 5 active), so A, C and D's thumbnails can all
run together and Roblox will learn which wins.

## Which file is which
`images/<Style>_thumbnail.png`, `_event.png`, `_social.png`, `_icon.png`. Styles: `A-bold`, `B-cinematic`,
`C-cards`, `D-map`.

**Cosmic variants:** `<Style>_thumbnail_cosmic.png` adds a "+ COSMIC TIER" tag. **Use them only if update 2 really
ships a Cosmic (or Exotic) tier.** Today none exists in the code, and all 36 new fish are Rare to Mythic
([Handoff](../Handoff.md), the 36's rarities). Roblox's event rules ask for images that are "complete, accurate, and
aligned" with the event, so the plain files make no tier claim. p3's monetisation note (pushed tonight) agrees: "Cosmic is still a draft rarity
... nothing is built", and the Portal Pack's hero is a Mythic.

## Roblox's rules, as checked (2026-12-07)
From Roblox's Creator Hub docs (read from Roblox's own `creator-docs` repo: `production/publishing/thumbnails.md`,
`production/publishing/experience-icons.md`, `production/promotion/experience-events.md`):
- **Thumbnail:** "16:9 aspect ratio and ideally 1920×1080 pixels"; `.jpg .gif .png .tga .bmp`; home-page uploads must
  be "under 3 MB and 1920×1080 pixels" (every file here is a PNG of 0.2 to 1.3 MB). "Avoid placing any essential
  text or elements at the bottom of the thumbnail, as it may potentially be covered by metadata like the player
  count": every headline and badge here is in the top 80%. Other-ratio uploads get stretched to 16:9.
- **Icon:** "square and at least 512×512 pixels"; "icons scale down to smaller sizes like 150×150 pixels", so check
  them small (the overview does). The docs mark "ambiguous graphic in top-right corner" as bad: none here.
  Icons pass moderation before others see them.
- **Event / Update:** the docs give no size for an event's thumbnail. It is uploaded on the same Creator Dashboard
  page, so these use the thumbnail's 1920x1080 (my inference). Without one, the game's main thumbnail is shown;
  "a unique event thumbnail that is different from your experience thumbnails will help to increase player
  engagement". At most 10 ongoing or upcoming events at a time. Featuring needs submitting 7 days ahead.
- **Update announcement:** text only, **60 characters at most**, once every three days. Drafts (counted):
  1. `UPDATE 2: The Second Dive! 5 new areas + 36 new fish` (52)
  2. `The portal is open: ride 36 new fish through 5 new areas!` (57)
  3. `The Second Dive: dive past 2,700 m into 5 new areas!` (52)
- **Social square:** off Roblox, 1080x1080; it carries the game's name, as the thumbnails don't need to (Roblox
  prints the title under them).
- Video thumbnails have stricter rules (no added claims such as "50% off"); none of these images is a video, and none
  makes a price or reward claim.

## How they were made (offline, nothing paid)
- **Fish:** each of the 36 `art/creatures/Trial*/voxel.py` built by the voxel kit in headless Blender, with my own
  cameras framed to the model's bounds (hero 3/4, low, head-on, side) on a transparent background. Six also have a
  blocky Roblox-style rider on the model's own seat (`SEAT`), drawn about 2.6 times avatar scale so it reads.
- **Areas:** the partner's renders in `art/map/areas/second/renders/` (land02 Beast, land03 Starfall, join04 Glitch,
  join05 Clockwork, end06 Golden Core). **Portal:** Pip's still `~/Pictures/Ride a Fish/portal/final/after-B.png`.
- **Type:** Roblox's own fonts (Luckiest Guy, the game's; Fredoka One; Montserrat), from the Roblox client's font
  folder.
- PIL composites everything. The scripts are in `~/Pictures/Ride a Fish/update-2/make/` (`style_a.py` to
  `style_d.py`, `overview.py`; the renders are made again with `render_all.sh` and `rider_render.py`).

## Open
- Hugo's pick, and the Cosmic question above.
- The fish are the trial builds as built today. If one changes before release, re-render it and run its style again.
- The area renders are 1280x720, so the B and D backgrounds are upscaled (B blurs them on purpose; D's slices are
  cropped narrow, which keeps them sharp).
