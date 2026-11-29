# Ride a Dino's icon and thumbnails, how each is built

What their game page showed on 2026-11-25 (pulled by the strategy chat from Roblox's public thumbnail API; copies in the
gitignored `research/ride-a-dino/page/`, with a sheet of four neighbouring games). We copy the **framing** of these, never
their art, dinosaurs or characters (CLAUDE.md). Ours: [art/marketing](../../art/marketing/README.md).

## What all five share
- **No words at all.** No title, no numbers, no arrows. The picture alone says "ride a big animal" (the neighbours, Throw Food
  and Shoot Arrows, do put a name and a $/s figure on some).
- **Painted, not screenshots.** Smooth shading, soft dust, motion blur, debris: it reads as machine-made illustration of
  their blocky world *(inferred)*. Mean saturation 0.45 to 0.63, brightness 0.66 to 0.80: bright and loud.
- **One hero animal in all four thumbnails:** the red, black-barred Spinosaurus with a pink open mouth and teeth. The same
  animal again and again; the T-Rex in green is the "normal" one beside it.
- **A big default-style Roblox player** (brown "bacon" hair, black jacket, blue tee, white hands and shoes) and a lasso.
  The player is the second subject, a third to a half of the frame's height.
- **Their world behind:** a canyon of stepped green-topped sand walls, blue sky, a few clouds. Depth from haze and dust.

## One by one
| # | Subject and size | Camera | Background | Glow, outline, punch |
|---|---|---|---|---|
| Icon | Player with a lasso riding a blue electric dino, the two filling the lower 70%; an angry storm cloud with a lightning bolt hitting the dino's head fills the top | Level, 3/4 front, the dino running toward lower left | Flat blue sky, green grass, two small clouds | Cartoon (not blocky) style, thick dark outline on everything, yellow lightning and white sparks, dust puffs at the feet |
| 1 | Player with a raised lasso riding the red Spinosaurus, roaring to the right; the two take about 80% of the height | Low, 3/4 side | Canyon walls left and right; three smaller dinos (green T-Rex, brown T-Rex, one far) charging alongside | Dust cloud and flying rocks under the feet; no outline; the pink mouth is the brightest thing |
| 2 | Player seen from behind, leaping down with arms out toward a stampede, lasso flying | High, looking down into the canyon | A herd running toward camera in the dust, the red one in the middle | Strong depth (big player, tiny herd), dust trail, lasso curve leads the eye to the red one |
| 3 | Player riding the green T-Rex charging straight at the camera; the red Spinosaurus roaring just behind | Low, head-on | Canyon walls; more dinos far back | Speed lines from the edges, flying rocks, dust; two heads stacked: "this one now, that one next" |
| 4 | Player standing with both fists up, grinning, left of middle; behind a fence the red Spinosaurus erupting gold coins | Level, near the ground | Pen with fences, green grass, sky, a second player far right | Gold coins and sparkles burst from the animal: "it makes money" without a number |

## What it says about ours
- Our icon and thumbnails should follow this order: the hero rider on our one signature creature, the stampede, the
  head-on charge with the next creature looming, the money shot. The underwater version of their canyon is our stepped
  walls in blue water with light from the surface.
- No title text is needed to match them; Roblox prints the name under the tile.
- Their pictures are painted. Ours will be 3D renders of our own models with painted touches (dust becomes bubbles and
  sand, speed lines, coin bursts, a rim glow), so they will look cleaner and less "illustrated" than theirs.
