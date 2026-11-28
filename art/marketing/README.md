# Game-page pictures (icon and thumbnails)

Made 2026-11-28 for the Ride a Fish game page. The framing follows Ride a Dino's page (their composition, camera and
colour punch; how each of theirs is built: [docs/reference/ride-a-dino-page-art.md](../../docs/reference/ride-a-dino-page-art.md)).
Everything in the pictures is ours (our creature models, our real map from the greybox parts) except the rider's
look, which is Roblox's own default "bacon": the free Pal Hair (catalog 63690008, its real mesh and texture) with the
default Man bundle's colours, a black jacket over a blue shirt and dark green jeans (colours picked by eye). It is the
player every Roblox kid recognises, and the one Ride a Dino's pictures use too.

| File | Size | What it shows |
|---|---|---|
| `icon_512.png` | 512x512 | The rider on the Great White, charging out of the Shallows, sunlight from the surface |
| `thumb_1.png` | 1920x1080 | The rider on The Devourer in the Coral Reef, the Great White, Reef Shark and Clownfish with it |
| `thumb_2.png` | 1920x1080 | The player diving down into the Kelp Forest toward a herd: "go deeper" |
| `thumb_3.png` | 1920x1080 | The rider on the Great White charging head-on through the Shipwrecks, The Devourer right behind |
| `thumb_4.png` | 1920x1080 | The money shot: the player cheering, a creature, cash flying |
| `contact_sheet.jpg` | | All five together, and each at the size Roblox shows it |

**No words on purpose.** Ride a Dino's icon and thumbnails carry no title or numbers; Roblox prints the name under the
tile. If you want to test a title on one thumbnail, add it as a second version, not by replacing these.

## Uploading (Hugo)
- **Uploads go on the live page and need the user's word first.** Nothing here has been uploaded.
- Roughly: Creator Hub > the experience > its configuration pages, where the icon and the thumbnails are set (the menu
  names move; not checked). Put the thumbnails in the order 1 to 4. Roblox may take a while to moderate each.
- If Ads Manager runs a thumbnail test, put thumb_1 and thumb_3 head to head first: they are the two most different hooks.
- Please send back the numbers after a few days: impressions, thumbnail click rate (CTR), and D1 retention, from
  Creator Hub > Analytics, and the per-thumbnail report from Ads Manager if it runs.

## Remaking them
- Renders: `blender -b --python tools/marketing/hero_render.py -- <shots.json> <out> [names]` (Blender 5.2). Each shot
  is a camera, lights, a slice of the real map (`art/map/greybox/parts.json`) with Roblox-style fog, and creatures from
  `art/creatures/<Name>/game/<Name>.glb`, with the rider on the seat. A shot with a map also writes `<name>_hero.png`,
  the creatures alone, for the glow and outline.
- Layout and painted touches (water colour, shafts, bubbles, sand, speed lines, cash): `python tools/marketing/compose.py
  <renders> <out> [icon thumb1 ...]`, helpers in `tools/marketing/fx.py`.
- The shots are in `tools/marketing/shots.json`.
- The bacon hair is not in the repo (it is Roblox's asset). To fetch it again: download
  `https://assetdelivery.roblox.com/v1/asset/?id=83293901` (the mesh) and `?id=6858317867` (the texture) into
  `work/marketing/dl/bacon/`, then `python tools/marketing/rbxmesh_to_obj.py <mesh> work/marketing/dl/bacon/pal_hair.obj`
  and save the texture as `pal_hair.png` there. Without it, set `"bacon": false` in a shot's look for our own block hair.
