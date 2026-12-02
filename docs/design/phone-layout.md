# The phone layout

**The ask (the user, 2026-12-02, through the game-code chat):** "on a phone, the ui has quite a few overlaps, some stuff too
large and some stuff which overlaps with roblox ui for phone. could we try variations to fix this?"

## How it was measured

A phone is drawn inside Studio's window (`tools/studio/phone/sim.luau`): our screens are put into a phone-sized box (844 × 390
points, an iPhone 14 on its side with its notch margins of 47 and its home bar of 21), the HUD runs its phone layout, and
stand-ins mark where Roblox draws its own buttons: the top bar (58 high, the menu and chat buttons at the left), the jump
button (70 square, bottom right) and the thumbstick (bottom left). `measure.luau` then lists every piece's box,
its share of the screen, what it hits, and every word drawn over another word. One pass plays the game and shoots the dock,
each dock window and a ride (`pass.sh`; `layouts.sh` runs one pass per layout, `compare.py` makes the sheet).
The tools are in `tools/studio/phone/` (see its README).

Limits: the tags over wild fish and the rings follow the fish on Studio's whole window, so their place in the phone box is
not a real phone's (their size is). The HOP button stands in Roblox's jump button on purpose (the HUD hides that one while
riding), so that hit is not a fault.

## What is wrong today (844 × 390)

| # | Problem | Measured |
|---|---|---|
| 1 | **The dock windows run under Roblox's top bar.** Shop, Index, Sell, Auras, Sub and Fuse fill the whole height, so their title bars sit under Roblox's menu and chat buttons | Index hits the buttons over 23,000 px², Shop 11,000, Sell 10,000 |
| 2 | **The HUD is drawn too big.** Its scale never goes under 1, so on a 390-high phone it is about 1.4 times what its size was laid out for (it would want 0.70) | Land strip 395 × 86 (10–12 % of the screen); pack icon 142 × 178 |
| 3 | **The fish tags are too big and pile up.** Each wild fish's tag (rarity, name, the air it needs) is about 120 × 140 | Over the HOP button (10,600 px², "UNCOMMON" on "HOP"); tags over each other and over "1 CAUGHT" |
| 4 | **The Shop / Index / sound buttons sit where the left thumb rests** | 2,300 px² at 844 wide, 9,700 at 800 wide (no notch margin) |

## The variations

One dial, `Config.Phone.Layout`, changes only phones (a desktop is the same in every one). In Studio, a number in the
workspace attribute `PhoneLayout` overrides it for a test.

| Layout | What changes |
|---|---|
| **0: today** | Nothing |
| **1: smaller** | The HUD may go down to 0.8 (`Phone.HudMin`), the tags to 0.85 of that (`Phone.TagSize`), the windows to 0.85 of their size (`Phone.WindowSize`) |
| **2: clear** | The windows start under Roblox's top bar (`Phone.TopBar` 58, or Roblox's own measure); a tag that would enter the HOP button's corner is lifted above it (`Phone.HopClear` 118 points) |
| **3: both** | 1 and 2 together |

![The four layouts at 844 × 390: the dock, the Shop, the Index](../attachments/phone-layout/compare.jpg)

Rows: 0 today, 1 smaller, 2 clear, 3 both. The red box top left is Roblox's menu and chat buttons, the brown ring the
thumbstick at rest, the red ring bottom right the jump button (hidden while riding: HOP takes its place).

| Measured at 844 × 390 | 0 today | 1 smaller | 2 clear | 3 both |
|---|---|---|---|---|
| Shop window: share of the screen | 71 % | 51 % | 45 % | 45 % |
| Shop window over Roblox's top buttons | 11,400 px² | 260 | 0 | 0 |
| Index window over Roblox's top buttons | 23,400 px² | 4,000 | 0 | 0 |
| A window's foot in the home-bar strip (the bottom 21) | yes | no | no | no |
| Index window over the thumbstick | 118,000 px² | 57,000 | 44,000 | 44,000 |
| Land strip | 395 × 86 (10.4 %) | 316 × 69 (6.6 %) | as 0 | as 1 |
| Coin and air rows under Roblox's top bar | no | no | no | no |
| Shop / Index / sound buttons over the thumbstick | 2,300 px² | 2,100 | 2,300 | 2,100 |

(The window covering the thumbstick matters less: while a window is open the player is not moving.)

**The HOP corner (layouts 2 and 3):** checked by numbers in Play, riding, on Studio's whole window (1548 × 801): HOP's box
sits inside the corner the tags keep out of (`Phone.HopClear` 114 HUD points in from the safe area's edges, HOP's own reach
106 × 110 and a gap). No tag came over HOP in any layout there, so the lift itself was not seen working; a real phone (or
Studio's device emulator) shows it.

**Not checked:** the tank panel (its fit changed the same way as the windows', but it did not open in the test); any size
but 844 × 390 for layouts 1 to 3 (today's was also measured at 800 × 360: the same faults, the left buttons deeper in the
thumbstick); a real phone.

**Kept from shrinking:** in layouts 1 and 3 the Shop and Index buttons keep today's size (a thumb's target), and the coin
and air rows stay just under Roblox's top bar however small the HUD gets.

**Kept clear (2 and 3):** besides the top bar, the windows keep out of the notch at each side and the home bar at the foot
(the device's safe area). Keeping clear already makes the windows smaller, so "smaller" leaves them alone in 3 (both
together shrank them to 37 %, too small to read the Index's tabs); in 3, "smaller" is the HUD and the tags.

## To pick

- [ ] Which layout: 0, 1, 2 or 3
- [ ] The numbers if a layout is close but not right: HUD floor, tag size, window size
