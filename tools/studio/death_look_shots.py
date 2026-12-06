"""Stills and short GIFs of the three trial death looks (NULLROOM f2, 2026-12-06; Controllers/DeathLookController,
Config.DeathLooks; the sheet: docs/design/death-looks.md), each beside today's look at the same moment.
    python tools/studio/death_look_shots.py            (the one command, from Edit with no playtest running: installs
        fail_eat_check.py's scripts, plays, then for each look: a fail held frame by frame (FailClock / DeathClock, the
        server's waits stretched by FailSlow), the look switched on by the Studio-only workspace attribute
        (DeathLookDrown, DeathLookMiss, DeathLookEaten), and one frame with it off; then puts every switch back,
        stops and removes the scripts. Nothing is saved in the place.)
    python tools/studio/death_look_shots.py drown|miss|eaten   (only that one)
Out: "~/Pictures/Ride a Fish/death-anims/" (a GIF a look, its frames, and sheet.png: today against the look).
The missed fish is STAGED: a thrown drown (its wait stretched by FailSlow) with the player's DeathQuick set by hand,
which is what a real miss sets (RideService's miss); a real missed hop needs the client to jump at nothing.
Needs Studio open with this place and Rojo serving this repo (or src/ synced), as fail_capture.py.
"""
import sys
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fail_eat_check as E  # noqa: E402  (the transport, both ways, and the check's own server verbs)

OUT = Path.home() / "Pictures/Ride a Fish/death-anims"
FRAMES = OUT / "frames"
WIDTH = 640
EATER = "GreatWhite"  # a Chomp (forced: fail|Chomp)
THROWER = "SergeantMajor"


def lua(v):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    return "[==[" + str(v) + "]==]"


def setw(**kw):
    return E.setw(**kw)


def player_attr(name, value):
    return E.server(
        f"local p = game:GetService('Players'):GetPlayers()[1] if p then p:SetAttribute({lua(name)}, {lua(value)}) end "
        "return 'ok'"
    )


def player_num(name):
    said = E.last_line(
        E.server(f"local p = game:GetService('Players'):GetPlayers()[1] return tostring(p and p:GetAttribute({lua(name)}))")
    )
    try:
        return float(said)
    except ValueError:
        return None


def label(im, text):
    d = ImageDraw.Draw(im)
    d.text((10, 8), text, fill="white", font=ImageFont.load_default(size=20), stroke_width=2, stroke_fill="black")
    return im


def grab(name, text):
    got = E.capture(FRAMES / f"{name}.png")
    if not got:
        raise SystemExit(f"no capture: {name}")
    im = Image.open(got).convert("RGB")
    if not E.DIRECT:
        # (studio-run's shot is the whole window: the game view, as fail_capture.py crops it)
        im = im.crop((4, 142, 1984, 1205))
    im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
    return label(im, text)


def gif(frames, times, dest):
    durations = [max(80, min(500, round((b - a) * 3000))) for a, b in zip(times, times[1:])] + [1400]
    pal = [f.quantize(colors=160, method=Image.MEDIANCUT, dither=Image.NONE) for f in frames]
    pal[0].save(dest, save_all=True, append_images=pal[1:], duration=durations, loop=0, optimize=True)
    print(dest)


def drown_times():
    """The drown's length and the start of its fade, as DeathController counts them (Config.Death)"""
    throw, struggle, weak, still, fade = 0.8, 0.7, 0.4, 0.35, 0.7  # (Config.Death's DROWN table and DrownFade)
    thrown = E.last_line(
        E.server("local p = game:GetService('Players'):GetPlayers()[1] return tostring(p and p:GetAttribute('DeathThrown'))")
    )
    loose = player_num("DeathLoose")
    throw_t = (loose if loose is not None else throw) if thrown == "true" else 0
    total = throw_t + struggle + weak + still
    return total, total - 0.15 - fade


def shoot(name, attr, times, clock, text, today_at):
    """Frames at `times` (held on `clock`) with the look on, then one with it off at `today_at`"""
    frames = []
    setw(**{attr: 1})
    for i, t in enumerate(times):
        setw(**{clock: t})
        time.sleep(0.25)
        frames.append(grab(f"{name}_{i:02d}", f"{text}   t {t:4.2f} s"))
        print(f"\r{name} {i + 1}/{len(times)}", end="", flush=True)
    print()
    setw(**{attr: 0, clock: today_at})
    time.sleep(0.25)
    today = grab(f"{name}_today", f"today (look off)   t {today_at:4.2f} s")
    setw(**{attr: None})
    gif(frames, times, OUT / f"{name}.gif")
    return frames, today


def look_drown():
    setw(TestMaxOxygen=10000000, FailSlow=40, FailClock=-1, DeathClock=0, CatchLook=0)
    print(E.cmd(f"ride|{THROWER}|deep", 1.0))
    E.wait_state({"Riding"}, 30)
    time.sleep(1.5)
    print(E.cmd("fail|Throw", 0.3))
    E.wait_state({"Drowning"}, 30)
    total, fade_from = drown_times()
    a = max(0.0, fade_from - 0.65)
    times = [round(a + (total - a) * i / 13, 3) for i in range(14)]
    return shoot("drown_iris", "DeathLookDrown", times, "DeathClock", "Drown 1: iris", fade_from - 0.1)


def look_miss():
    setw(TestMaxOxygen=10000000, FailSlow=40, FailClock=-1, DeathClock=0, CatchLook=0)
    # (the thrown drown, as its wait is stretched by FailSlow: the unthrown one, `miss`, is over in 1.45 s whatever is
    # held, too short for a frame a second)
    print(E.cmd(f"ride|{THROWER}|deep", 1.0))
    E.wait_state({"Riding"}, 30)
    time.sleep(1.5)
    print(E.cmd("fail|Throw", 0.3))
    E.wait_state({"Drowning"}, 30)
    player_attr("DeathQuick", True)  # (staged: what RideService's miss sets)
    times = [0.0, 0.04, 0.08, 0.12, 0.17, 0.22, 0.3, 0.4, 0.55, 0.7, 0.85, 1.0]
    return shoot("miss_whiff", "DeathLookMiss", times, "DeathClock", "Miss 1: whiff (staged)", 0.3)


def look_eaten():
    setw(TestMaxOxygen=10000000, FailSlow=40, FailClock=0, DeathClock=-1, CatchLook=0)
    print(E.cmd(f"ride|{EATER}|deep", 1.0))
    E.wait_state({"Riding"}, 30)
    time.sleep(1.5)
    said = E.cmd("fail|Chomp", 0.3)
    print(said)
    if "Chomp" not in said:
        raise SystemExit("no Chomp: " + said)
    bite = 1.27
    times = [round(bite - 0.5 + 1.5 * i / 15, 3) for i in range(16)]
    return shoot("eaten_jaws", "DeathLookEaten", times, "FailClock", "Eaten 1: jaws (Chomp)", bite + 0.1)


def sheet(rows):
    """One row a look: today, then three frames of the look"""
    cols = 4
    w = WIDTH
    h = rows[0][1][0].height
    im = Image.new("RGB", (w * cols, h * len(rows)), (20, 20, 28))
    for r, (name, (frames, today)) in enumerate(rows):
        picks = [frames[round(len(frames) * f)] for f in (0.35, 0.6, 0.85)]
        for c, frame in enumerate([today] + picks):
            im.paste(frame, (c * w, r * h))
    dest = OUT / "sheet.png"
    im.save(dest)
    print(dest)


LOOKS = {"drown": look_drown, "miss": look_miss, "eaten": look_eaten}


def main():
    which = [a for a in sys.argv[1:] if a in LOOKS] or list(LOOKS)
    FRAMES.mkdir(parents=True, exist_ok=True)
    if E.editing() is not True:
        raise SystemExit("refused: Studio's Edit place does not answer")
    if E.playing() is not False:
        raise SystemExit("refused: a playtest is running: stop it, then run again")
    print("install:", E.install())
    started = False
    rows = []
    try:
        print("play:", E.play(True))
        started = True
        end = time.time() + 90
        while "true" not in E.last_line(E.server("return tostring(game:GetService('ReplicatedStorage'):GetAttribute('FEReady'))")):
            if time.time() > end:
                raise SystemExit("the playtest's server Script never came up")
            time.sleep(1)
        print("home:", E.home())
        for name in which:
            rows.append((name, LOOKS[name]()))
            setw(FailClock=-1, DeathClock=-1, FailSlow=1)
            print("home:", E.home())
            time.sleep(2)
    finally:
        if started:
            for what, job in (
                ("clocks", lambda: setw(FailClock=-1, DeathClock=-1, FailSlow=1, DeathLookDrown=None,
                                        DeathLookMiss=None, DeathLookEaten=None)),
                ("restore", E.restore), ("home", E.home), ("stop", lambda: E.play(False))):
                try:
                    print(f"{what}:", job())
                except BaseException as e:  # (each step tried: a switch left on changes every later dive)
                    print(f"{what} failed:", e)
        print("remove:", E.install(True))
    if rows:
        sheet(rows)


if __name__ == "__main__":
    main()
