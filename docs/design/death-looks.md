# Death looks: three to pick from (2026-12-06, NULLROOM f2)

**Set aside (Hugo, 2026-12-06, through the Boss):** "original": the rider's death stays as it is. What he meant was
each new fish's struggle and fail ([new-fish-struggles](new-fish-struggles.md)). These looks stay in the code, all
switched off and never filmed, in case they are wanted later.

Three trial looks for losing a run. Each has its own switch in `Config.DeathLooks` (`Drown`, `Miss`, `Eaten`), and every
switch is **0 in the file**, so the game is exactly as it was until Hugo picks. Set a switch to 1 to turn its look on.
Pictures: none. They were set aside before filming. `tools/studio/death_look_shots.py` would film them if they are
ever wanted. (`~/Pictures/Ride a Fish/death-anims/` holds the new fish's struggle and fail clips instead:
[new-fish-struggles](new-fish-struggles.md).)

| Switch | When | The look (1) | Today (0) |
|---|---|---|---|
| `Drown` | Out of Oxygen (thrown off, or drowning in open water) | **Iris**: a cartoon iris closes on your head. As it stops, one last big bubble rises out of the hole and pops, and the iris shuts just as the black comes. | The struggle and sink, the screen edges close in, then a fade to black. |
| `Miss` | A hop that came down on nothing ("MISSED THE FISH!") | **Whiff**: a white flash, the colour drains out of the screen, and a big yellow **?!** pops over your head and wobbles until the black. | The short drown, then a fade to black. |
| `Eaten` | Eaten: a **Chomp** or a **Gulp** (sharks, mosasaurs, anglers ...) | **Jaws**: red gums with rows of white teeth come in from the top and bottom of the screen, snap shut at the bite, shake, chew once and stay shut until the black. | The fish turns, bites and swallows you, then a fade to black. |

All three are drawn over the game, on the victim's screen only. Underneath, the fish, the body, the camera, the fail
words ("EATEN!", "OUT OF BREATH!", "MISSED THE FISH!") and the fade are today's. Friends watching see what they see
today. **Wrap** (dragged down) and **Pin** (pinned) also take you, but nothing eats you there, so they keep today's look.

## How it is built
- `src/client/Controllers/DeathLookController.luau` is new, and it is the only code for these looks. It is a ScreenGui
  under the black (DisplayOrder 14) and one ColorCorrection in Lighting for the whiff, both on the client only.
- It reads only what the server already sets on the player: `State`, `DeathAt`, `DeathThrown`, `DeathLoose`,
  `DeathQuick`, `FailKind` and `FailAt`. The server, `DeathController`, `FailController` and the partner's animation
  hooks (`Config.Fail.Outcomes[*].Hook`) are untouched.
- Every look ends inside the time the server already gives a death (`Death.DrownTime`, `MissTime`, and an outcome's
  `Time` + `Fail.TakenFade`), and no timing changed.
- Studio only, for captures: the workspace attributes `DeathLookDrown`, `DeathLookMiss` and `DeathLookEaten` override
  the switches, and `DeathClock` / `FailClock` hold the time.
- To capture the looks, run `python tools/studio/death_look_shots.py [drown|miss|eaten]` from Edit with no playtest
  running. The missed-fish frames are staged: a thrown drown with `DeathQuick` set by hand.

## The red zone on lands 11-15
The red zone never depends on the land. `RideService` decides it from what the fish needs
(`Config.strained(requiredOf(fish), max)`). It is the same on every land, including the red fish in a row
(`Oxygen.StrainTime`, `RedTimes`), the angry pulse (`AngryStyles.of`) and the HUD ring. A new fish only needs its rows:
- a `Config.OxygenBase` row. Without one it needs 1 and never goes red.
- a place in a `Shared/RideStyles` list. Without one it silently pulses like a shark (Cruiser).
- an outcome from `Config.failOf`.

`lune run tools/redzone/check.luau <place.rbxl>` checks all of this for every fish. Fish of land 11 and later must pass
in full.
