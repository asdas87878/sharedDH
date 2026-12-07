# Packs restyle: cooler packs in four styles

Up: [starter packs](starter-packs.md) (the four packs, their contents and what was decided),
[update 2 monetisation](update-2-monetisation.md) (are the packs still worth it after the update; the Portal Pack).
NULLROOM mission "Ride a Fish update 2 prep", task p4 (Oki), 2026-12-07.

**State: mock-ups and proposals only (Proposed, Claude).** No game code changed, nothing uploaded, no product touched.
The live icons (`tools/robux/icons/`) and `tools/robux/pack_icons.py` are as they were. Every look and every contents
change below needs Hugo's yes.

Pictures (full size on Hugo's PC, outside the repo): `/home/hugo/Pictures/Ride a Fish/update-2/packs/`
- `overview.png`: the four styles side by side (the Kraken Pack's icon and card in each, all four icons small, today's icons)
- `style-A-glossy-premium.png`, `style-B-neon-deep-sea.png`, `style-C-treasure-chest.png`, `style-D-comic-burst.png`:
  one style each: the 4 store icons at 512 px and at 150 and 64 px (how Roblox's prompt and lists show them), the
  Great White's popup and corner icon, and the Shop's big card for all 4 packs
- `icons/<style>-<Key>.png`: the 16 store icons by themselves, 512 px

![The four styles](../attachments/packs-restyle-overview.jpg)
*The four styles. Smaller copies of each style's sheet: [A](../attachments/packs-restyle-A.jpg),
[B](../attachments/packs-restyle-B.jpg), [C](../attachments/packs-restyle-C.jpg), [D](../attachments/packs-restyle-D.jpg).*

## The short of it
1. **Four styles, each one whole system:** store icon, Shop card, popup and corner icon in one look.
   - **A Glossy premium:** a gold-rimmed glossy tile in the hero's rarity colours, a sunburst, a red value starburst.
     It is today's Shop look, made richer. **Recommended as the default:** closest to the live game and the easiest to build.
   - **B Neon deep-sea:** a dark abyss, neon rims and a glowing fish in its rarity colour. **Runner-up:** it fits a game
     about diving deeper best and makes the dark heroes (Kraken, Devourer) pop. It needs glow images (see Building it).
   - **C Treasure chest:** the fish bursting out of an open chest, every reward spilling out in sight. Warm and loud, but
     a chest hints at a loot box, so it must never hide anything (see Fair play).
   - **D Comic burst:** halftone dots, a starburst, a white sticker edge on the fish, a stamped badge. The loudest; the
     busiest at 64 px.
2. **Rarity frames:** each pack wears its hero's rarity (Epic, Legendary, Mythic, Secret = rainbow), from the Index's own
   tag colours (`src/client/UI/Tags.luau`). That replaces today's card colours (Gold, Sea, Grape, Berry), and so it
   **moves the Great White off the Gold the user chose** (2026-11-25) onto Epic purple. Hugo's call; keeping each card's
   current colour with only a rarity ribbon on it works in all four styles too.
3. **One big badge per icon, and every one is true** (next section): Great White **2X VALUE**, Xiphactinus **+250K O₂**,
   Kraken **2 FISH!**, Devourer **3 FISH!**. The fish's name is left off the icon: Roblox's prompt prints the product
   name beside it, and at 64 px a name is only noise.
4. **The fish are rendered in Blender** from their game models (`tools/ui/packs_restyle/render_heroes.py`): head to the
   left and a little from below, the Kraken now from its arms' side, so it reads as a kraken and not as a log (today's
   Kraken icon is its side view laid flat).

## Value framing (doc only)
The rule (the corner icon's, `UI/PackIcon.luau`: "Every word is true when shown"): no timer, no struck-out "was" price,
no "LIMITED", no "EXCLUSIVE" (pack heroes are caught in the wild too), no made-up percentages.

**What the same Oxygen and Cash would cost in the Shop.** For each pack, the cheapest way to get **at least** its Oxygen
and its Cash from the Shop's own rungs (`Products.luau`: Oxygen 1-3 are 50K/59, 500K/149, 5M/349; Cash 1-3 are $1M/49,
$25M/99, $1B/199; both can be bought again). The fish and the server's x2 come on top, at no price.

| Pack | Robux | Oxygen: cheapest Shop route | Cash: cheapest Shop route | Shop total | x the price |
|---|---:|---|---|---:|---:|
| Great White | 49 | 50K = Oxygen 1, **59** | $1M = Cash 1, **49** | **108** | **2.2x** |
| Xiphactinus | 79 | 250K: Oxygen 2 (500K), **149** (5x Oxygen 1 is 295) | $5M: Cash 2 ($25M), **99** (5x Cash 1 is 245) | 248 | 3.1x |
| Kraken | 149 | 1M = 2x Oxygen 2, **298** | $25M = Cash 2, **99** | 397 | 2.7x |
| Devourer | 299 | 4M: Oxygen 3 (5M), **349** | $100M: Cash 3 ($1B), **199** (4x Cash 2 is 396) | 548 | 1.8x |

- **Only the Great White's line is exact** (its lumps are exactly one rung each), so only it says "2X VALUE" on the icon.
  For the others the Shop route buys *more* than the pack gives, so "worth 248 R$" would overstate. The honest wording is
  "**the same Oxygen and Cash cost at least 248 R$ in the Shop**", on the card, not on the icon.
- **The fish is the real value**, and the only honest selling line for three of the four: only the Great White's
  Oxygen covers its hero's ride need (29.7K against +50K). The Xiphactinus needs 720K, the Kraken 132M and The
  Devourer 175.5B ([starter packs](starter-packs.md)). So no card or icon may say "ride it now" except the Great White's.
  What every card can say is what the hero earns in the tank ($742/s, $18K/s, $3.3M/s, $4.39B/s; the live card works it
  out from Config).

Per pack (suggestions, none built):

| Pack | Icon badge (mock-ups) | Card tag (mock-ups) | Line worth adding to the card | Contents idea (Hugo's call) |
|---|---|---|---|---|
| Great White, 49 | 2X VALUE | 2X VALUE | "Ride it right away!" (true: its Oxygen covers the ride) | none: it is the best deal and should stay so |
| Xiphactinus, 79 | +250K O₂ | LEGENDARY FISH | "Earns 24x the Great White" ($18K/s against $742/s) | its weakest point is the fish it can't ride (720K). Either keep "a goal to ride" in its copy, or give it +500K O₂ (exactly the Oxygen 2 rung, so "the same Oxygen as Oxygen 2" is exact). Check against the packs' rule "the Oxygen holds the next land, not the one after" |
| Kraken, 149 | 2 FISH! | 2 FISH | "2 fish: a Colossal Kraken and an Otodus" | the bonus Otodus is Normal and plain; a Gold or Big Otodus would make the second fish feel like a prize (it changes what it earns and needs: the tuning chat checks) |
| Devourer, 299 | 3 FISH! | 3 FISH | "Earns $4.39B/s: more than land 15's usual fish" (true in moderate, per [update 2 monetisation](update-2-monetisation.md)) | its Oxygen and Cash are its weakest part (1.8x); its fish carries it. "STRONGEST" was drawn first and dropped: it stops being true if the Portal Pack (399) ships |

Not repeated here: hiding old packs from deep players and the Portal Pack are in
[update 2 monetisation](update-2-monetisation.md) (its questions 1 and 6). Whatever lands there, these styles take a
fifth pack with no new design (the generator takes a pack and draws it).

## Fair play
- Every reward is shown on the card (fish, bonus fish as chips, Oxygen, Cash, the server's x2 and how long), as today.
- **Treasure chest (C):** it stays a fixed-contents pack drawn as an open chest with everything spilling out. No closed
  chest, no "?", no "open to see", no "chest" in its name; the popup says "STARTER PACK!" (drawn first as "STARTER
  CHEST!" and changed). Roblox's paid-random-items rules don't apply to a fixed pack, but the art must not suggest one.
- "One per player" stays under the button in every style.

## Building it (if Hugo picks one)
Fonts: all from Roblox's built-in set (Fredoka One in A, Fredoka One with Sarpanch Bold labels in B, Luckiest Guy in C,
Bangers in D), so every style can be built as drawn.
The Shop card's fish is a `Portrait` (`UI/Portrait.luau`): the fish's render from `UI.FishIcons` once those pages are
uploaded, else a live ViewportFrame. **Neither takes a glow or an edge in Roblox UI** (no CSS-like drop shadows), so a
fish halo or sticker edge means a baked PNG per hero, which is an upload (Hugo).

| Style | With what Roblox UI has | Needs uploaded images |
|---|---|---|
| A Glossy | gradient tile (UIGradient), gold rim (UIStroke with a UIGradient), the sheen (a white frame fading out), the sunburst the Shop already has, the starburst badge (one image) | 1 starburst; optional: the 4 heroes with a light edge |
| B Neon | dark gradient, neon rims (UIStroke in the rarity colour), dots (small frames) | 1 soft glow sprite (9-slice, tinted by ImageColor3) for the rims and pills; the 4 heroes with their glow baked in |
| C Chest | parchment rows, wood bars, gold button (UIGradient + UIStroke) | 1 chest image (or one built from frames), the 4 heroes with a warm edge |
| D Comic | flat panels with thick black UIStroke and offset shadow frames | 1 halftone tile (tiled), 1 starburst, the 4 heroes with a white sticker edge |

- **Store icons** (what Roblox's purchase prompt shows): the chosen style's 4 PNGs replace `tools/robux/icons/{Starter,
  Xiphactinus,Kraken,Devourer}.png` and go up with `setup.py`'s icon replace (an upload: Hugo, per the Robux README).
  The Great White's icon was drawn by `tools/ui/store_icons.py`, the other three by `pack_icons.py`; the chosen style
  would replace both for these four.
- **In game:** build behind a Config switch that is off (`Config.Packs`), touching no product: a chat with Studio and the
  `game-code` skill.

## Making the pictures again
```sh
heavy --mb 1800 -- python3 tools/ui/packs_restyle/render_heroes.py "$TMPDIR/packs/renders"   # Blender, the 7 fish
heavy --mb 1500 -- python3 tools/ui/packs_restyle/build.py "$TMPDIR/packs" "$HOME/Pictures/Ride a Fish/update-2/packs"
```
`build.py` writes each part as an HTML page and takes its picture with headless Chromium, using Roblox's own fonts (from
the Vinegar install), the Shop's O₂ and cash icons (`art/ui/icons/`) and Roblox's Robux mark. The packs' numbers are
written into its `PACKS` table from `Products.luau` (2026-12-07): if a pack changes, change it there too.

## Questions for Hugo
1. Which style: A (recommended), B, C, D, or a mix (for example A's cards with B's icons)?
2. Rarity frames (the Great White goes purple) or keep each card's current colour with a rarity ribbon?
3. The badges and lines above: yes, or which to drop?
4. Any contents change (Xiphactinus +500K, a Gold or Big Otodus in the Kraken Pack)? Each needs the tuning chat first.
5. The popup on the sheets is new: today the corner icon opens the Shop at the Great White's card (the user,
   2026-11-25). Should the corner icon open its own popup (drawn) instead, yes or no?
