# The new fish: their own struggle and their own fail (DRAFT, 2026-12-06, NULLROOM f2)

Hugo (2026-12-06, through the Boss): every new fish (the partner's 36 Trial fish, [new-fish-log](new-fish-log.md))
gets its own red-zone animation and its own dying / losing-a-run animation, the same way today's fish do. Start with
**one fish as a prototype** and show it before doing all 36. **Nothing below is built yet.** It is the plan to check
against the prototype. (The three rider looks in [death-looks](death-looks.md) are set aside, all switches 0.)

## How today's fish get theirs
- **The red zone (the struggle):** `Shared/RideStyles` puts each fish in one of nine body styles. `Shared/AngryStyles`
  gives each style a slow-down shape (Drag, Wave, Zigzag, Stutter, Surge, Pulse, Fade) and a stand-in sine on its
  nose, turn and roll. The server writes it on the fish as `AngryStyle`, which is the name the partner's real
  animations key off. Any fish 68 studs or longer (`Angry.GiantLength`) gets the giant "Fade", whatever its body.
  The red pulse (`AngryController`) is the same Highlight on every fish.
- **The fail (at 0 Oxygen):** `Config.failOf` picks an outcome: by creature (`Fail.ByCreature`), by archetype, giant ->
  Roll, or by style. There are nine outcome motions in `FailController` (Throw, Chomp, Gulp, Wrap, Roll, Flip, Shell,
  Coil, Pin), each with its words, colour, placeholder sound and a `Hook` name for the partner's animations. An eater
  needs `MouthAt` / `EatMin` rows.

## What "its own" adds (to confirm on the prototype)
1. **Its own struggle row:** a row in `AngryStyles` for that creature, its own `Name` (= its `AngryStyle` hook) and
   numbers. It is looked up **before** the giant rule, since most of these fish are giants and would otherwise all get
   the same Fade. Each row keeps a cycle average between 0.70 and 0.78 of the fish's speed (as today) and stays in
   step with the Oxygen ticks (`thrashEvery`, `snapGap`).
2. **Its own fail:** one of today's nine motions, with the fish's own words, colour, sound and `Hook`
   (`Fail<Id>`), so the partner can drop in a real animation per fish later. A brand-new motion per fish (a new
   outcome the server times, with its own beats and shots in `FailController`) is much bigger. It is built only if
   Hugo asks for it after the prototype.

## The 36 (first guesses; the area is the partner's, the body from the log)
| Fish | Area | Its struggle (shape: idea) | Its fail (motion: words) |
|---|---|---|---|
| HeartbeatRay **(prototype)** | Inside the Beast | Stutter: two quick brakes a beat, lub-dub, the wings clench | Flip: "FLATLINED!" |
| GutLamprey | Inside the Beast | Wave: writhes, coiling | Chomp (sucker mouth): "LATCHED ON!" |
| Hallucigenia | Inside the Beast | Stutter: legs scrabble, judder | Pin: "SPIKED!" |
| GulletChimaera | Inside the Beast | Zigzag: whips its long tail side to side | Coil: "HOOKED OFF!" |
| GreatSwallower | Inside the Beast | Fade: gorged and heavy | Gulp: "SWALLOWED WHOLE!" |
| StarMinnow | Starfall Trench | Zigzag: twinkles, darting | Throw: "STARSTRUCK!" |
| MeteorCrab | Starfall Trench | Stutter: a grinding scuttle | Pin: "CRATERED!" |
| NebulaOrthocone | Starfall Trench | Pulse: a jet and a coast | Wrap: "PULLED INTO THE NEBULA!" |
| CometOarfish | Starfall Trench | Wave: a long ribbon swell | Coil: "TAIL-WHIPPED!" |
| EclipseManta | Starfall Trench | Wave: a slow wing shiver, darkening | Flip: "ECLIPSED!" |
| ConstellationPlesiosaur | Starfall Trench | Surge: lunges and stalls on its neck | Chomp: "STARGAZED!" |
| PixelFish | Glitch Sea | Stutter: freezes, frame-skips | Throw: "LAGGED OUT!" |
| BufferingRay | Glitch Sea | Stutter: stops dead, then catches up | Flip: "BUFFERING..." |
| MissingWhale | Glitch Sea | Fade: slows to a crawl, loading | Roll: "MISSING TEXTURE!" |
| LoadingEel | Glitch Sea | Surge: loads in bursts | Coil: "LOAD FAILED!" |
| ErrorAngler | Glitch Sea | Pulse: the warning sign flashes | Gulp: "FATAL ERROR!" |
| GlitchMegalodon (restyle) | Glitch Sea | Stutter: glitch-jitter, or the Megalodon's | Chomp: "CORRUPTED!" |
| GlitchMosasaur (restyle) | Glitch Sea | Stutter: glitch-jitter, or the Mosasaurus's | Chomp: "CORRUPTED!" |
| WindupMinnow | Clockwork Deep | Fade: winds down, tick by tick | Throw: "WOUND DOWN!" |
| BrassHorseshoeCrab | Clockwork Deep | Stutter: a ratchet | Shell: "CLANKED OFF!" |
| ShearjawEdestus | Clockwork Deep | Drag: the shear jaw grinds | Chomp: "SHEARED!" |
| FurnaceLeedsichthys | Clockwork Deep | Fade: the boiler stalls | Roll: "BLOWN OFF!" |
| MainspringNautilus | Clockwork Deep | Pulse: the spring lets go | Wrap: "SPRUNG!" |
| GoldFlakeFish | The Golden Core | Zigzag: flakes flying | Throw: "FLAKED OFF!" |
| IngotCowfish | The Golden Core | Wave: wobbles like a top, heavy | Shell: "BOXED OUT!" |
| SolarThresher | The Golden Core | Zigzag: the blade tail lashes | Coil: "THRESHED!" |
| SunMola | The Golden Core | Fade: a slow, heavy roll | Roll: "SUNBURNT!" |
| MoltenDunkleosteus | The Golden Core | Drag: the armour grinds | Chomp: "MELTED!" |
| WireShark (restyle) | (later zones) | Drag: the HellfinShark's, or its own | Chomp: "DISCONNECTED!" |
| WireSerpent (restyle) | (later zones) | Wave: the EmberSerpent's, or its own | Coil: "WIRED SHUT!" |
| Maelstrom | (user's idea) | Wave: spins up as it uncoils | Coil: "SWEPT AWAY!" |
| RuneWhale | (user's idea) | Fade: the runes dim | Roll: "RUNE-BOUND!" |
| Tidemare | (user's idea) | Surge: rears and gallops | Throw: "BUCKED OFF!" |
| Ruinback | (user's idea) | Fade: a drowned city's weight | Roll: "BURIED!" |
| Veilwyrm | (user's idea) | Wave: glass rings ripple | Coil: "SHATTERED!" |
| Deepwhale | (user's idea) | Fade: the deep pulls it down | Roll: "SWALLOWED BY THE DEEP!" |

## Open, for Hugo
- Should the four restyles keep the struggle and fail of the fish they restyle, or get their own?
- Is a flavour on today's motions enough for "its own fail" (words, colour, sound, hook)? Or does each fish need a
  brand-new motion?
- Blocked: none of the 36 is in the game yet (no `FISH`, `FishStats` or `OxygenBase` row, and no export into
  FishModels), so even the prototype can't be ridden. The Boss has been asked who puts the prototype fish in.
