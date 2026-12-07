"""A free player's play-through on the game's real numbers: when each land, shop level and pack lands (2026-12-01).

usage:  python tools/balance/pacing_sim.py                       the typical, learning and quick free players, and packs
        python tools/balance/pacing_sim.py --rev e6c1a5d4        the same on Config as it was at that commit
        python tools/balance/pacing_sim.py --hours 16 --buys     also every purchase's median time (typical)
        python tools/balance/pacing_sim.py --json out.json       the numbers, for a note
        python tools/balance/pacing_sim.py --more-auras 15:200e12,18:800e12 --hours 30 --buys
                                                                 tiers past the last, multiplier:price each (a try-out,
                                                                 Config and Auras are not changed; docs/design/progression-2.md)
        python tools/balance/pacing_sim.py --lands long --hours 60 --buys
                                                                 lands 11 to 15 past the portal by a ladder in LADDERS:
                                                                 the Underworld's fish reused, x a land factor; its subs,
                                                                 seahorse levels and auras (a try-out; progression-2.md,
                                                                 "Lands 11-15"). --factor and --more-subs try others
        python tools/balance/pacing_sim.py --lands live --hours 30 --buys
                                                                 lands 11 to 15 as Config has them (the 36 kinds,
                                                                 LandFactor, LandIncome; travel past the portal in w1's
                                                                 riding seconds; progression-2.md, "Lands 11-15, retuned")

The rules (the variable-tuning proposal's, ~/Documents/RideAFish/Progression Proposal/variable-tuning-proposal.md,
rebuilt here because its script was not kept; this one reproduces its live numbers, see "Calibration" below):
  - Every number is read from src/shared/Config.luau (fish needs, income, sale seconds, seahorse rates and prices,
    auras, pen stages, subs) and the packs from src/shared/Products.luau. Aura multipliers from src/shared/Auras.luau.
  - A profile spends TRAIN of its active time on the seahorse (level Oxygen x aura x the beats' bonus, 1.14 on
    average, Config.Train.Bonus) and the rest diving; it banks one fish every CATCH seconds of diving.
  - It dives in the deepest land whose representative fish (model.required: the land's commonest rarity, the median
    Normal plain need) it can hold, and catches from that land's spawn mix what it can hold (size and colour rolled).
  - Travel: below the deepest land its sub reaches, each land of swimming costs TRAVEL more per catch.
  - The tank equips the best Config.earningOf fish; the rest are sold at once (Config.sellOf: SellSeconds of income).
  - It buys the cheapest next thing it is allowed (seahorse level, aura, pen stage, or the next sub once it can hold
    that sub's land) as soon as it has the coins.
  - OPEN seconds of lesson and handling are added before anything.
  - A land is reached when the player holds its representative need AND has caught two fish native to it.
  - Free means no Index claims (--index: every first catch and land set claimed at once), no offline pay, no Robux. A pack is bought at the start: its Oxygen, coins and fish at
    once, and its server boost (Config.Boost: x2 seahorse Oxygen and x2 tank cash) for its seconds.
24 seeded runs a profile; the tables show medians.

Calibration (2026-12-01): on the live Config of e6c1a5d4 (the variable-tuning release) this gives, typical, lands 2 to 10
at 5, 12, 21, 30, 43, 60, 85, 108 min and 2h 26m; learning 3h 07m; quick 2h 02m; Starter 1h 31m; Devourer 13 min. The
proposal said 5, 11, 21, 31, 43, 60, 85, 108 min, 2h 26m, 3h 02m, 2h 05m, 1h 30m and 13 min. TRAVEL (0.3) is the one
number fitted to it. On v27 (1f1b909d) it does NOT give the older proposal's 25 h: that one counted Index claims (a
land's set pays 5x its need in Oxygen), which free players here never claim; a capped travel term does not change it.
"""
import argparse
import bisect
import json
import math
import os
import random
import re
import statistics
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as M  # noqa: E402

ROOT = M.ROOT
PROFILES = {  # share of active time training, seconds of diving per banked fish
    "typical": (0.20, 37.0),
    "learning": (0.14, 55.0),
    "quick": (0.25, 25.0),
}
OPEN = 120.0  # seconds of the lesson and handling before the loop
TRAVEL = 0.3  # each land swum below what the sub reaches makes a catch take this much longer (calibrated: see the head)
TRAVEL_CAP = 99  # at most this many lands of swimming count
# a main-dive land's riding seconds, lands 2 to 10 on average (progression-2, section 1, the game's measure: 32.3 29.2
# 30.4 24.1 22.9 22.4 18.7 21.4 17.9): what one land of TRAVEL stands for when the second dive's travel is in seconds
LAND_S = 24.4
BONUS = 1.14  # Config.Train.Bonus on average (2% x4, 8% x2)
SEEDS = 24


# ---------------------------------------------------------------- reading what model.py does not

def _num(s):
    return float(s.replace("_", ""))


def read_extra(src_config, src_products, src_auras):
    c = M.strip_comments(src_config)
    train = M.block(c, r"Config\.Train\s*=")
    levels = M.block(train, r"\bLevels\s*=")
    seahorse = [(n, _num(o), _num(p)) for n, o, p in
                re.findall(r'Name\s*=\s*"(\w+)"\s*,\s*Oxygen\s*=\s*([\d_.e]+)\s*,\s*Price\s*=\s*([\d_.e]+)', levels)]
    bonus = re.findall(r"Mult\s*=\s*([\d.]+)\s*,\s*Chance\s*=\s*([\d.]+)", M.block(train, r"\bBonus\s*="))
    plot = M.block(c, r"Config\.PlotUpgrades\s*=")
    stages = [_num(p) for p in re.findall(r"Price\s*=\s*([\d_.e]+)", M.block(plot, r"\bStages\s*="))]
    slots = float(re.search(r"\bSlots\s*=\s*([\d.]+)", plot).group(1))
    boost = M.numbers_in(M.block(c, r"Config\.Boost\s*="))
    mults = [float(x) for x in re.findall(r"\bMult\s*=\s*([\d.]+)", M.strip_comments(src_auras))]
    packs = {}
    p = M.strip_comments(src_products)
    for key, body in re.findall(r'Key\s*=\s*"(\w+)"(.*?)\bLook\s*=', p, re.S):
        m = re.search(r"\bPack\s*=\s*\{", body)
        if not m:
            continue
        ox = re.search(r"Oxygen\s*=\s*([\d_]+)", body)
        co = re.search(r"Coins\s*=\s*([\d_]+)", body)
        bo = re.search(r"Boost\s*=\s*([\d_]+)", body)
        fish = re.findall(r'\{\s*"(\w+)"\s*,\s*"(\w+)"\s*,\s*"(\w*)"\s*\}', body)
        packs[key] = {"Oxygen": _num(ox.group(1)), "Coins": _num(co.group(1)), "Boost": _num(bo.group(1)),
                      "Fish": fish}
    return {"Seahorse": seahorse, "Bonus": bonus, "Stages": stages, "Slots": slots, "Boost": boost,
            "AuraMults": mults, "Packs": packs}


def load(rev=None):
    """cfg (model.read_config) and the extras, from the working tree or from a git revision."""
    files = ["src/shared/Config.luau", "src/shared/Products.luau", "src/shared/Auras.luau"]
    if rev:
        texts = [subprocess.run(["git", "show", f"{rev}:{f}"], cwd=ROOT, capture_output=True, text=True,
                                check=True).stdout for f in files]
        tmp = tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=os.environ.get("TMPDIR"))
        tmp.write(texts[0])
        tmp.close()
        old, M.CONFIG = M.CONFIG, tmp.name
        try:
            cfg = M.read_config()
        finally:
            M.CONFIG = old
            os.unlink(tmp.name)
    else:
        texts = [open(os.path.join(ROOT, f), encoding="utf-8").read() for f in files]
        cfg = M.read_config()
    return cfg, read_extra(*texts)


# ---------------------------------------------------------------- the world

def extend(cfg, ladder):
    """cfg with lands 11 to 15 added (a try-out; Config is not changed): each new land's fish are copies of the
    Underworld's own (Home 10), with their Id as "Megalodon@12", their home the new land and their OxygenBase x the land's
    Factor, so need, income, sale and the Index all scale with it (model.need_of, unchanged). The new lands' spawn mix
    is ladder["Mix"] (ZoneMix rows 11 to 15); spill between lands follows Config.ReachWeight as for lands 1 to 10."""
    cfg = dict(cfg, LandFactor={}, LandIncome={})  # (the copies carry their factor in their base)
    base = dict(cfg["OxygenBase"])
    fish = [f for f in cfg["Fish"] if f["Home"] <= 10]  # (b1's try-out: the second dive's own 36 kinds left out)
    under = [f for f in cfg["Fish"] if f["Home"] == 10]
    for i, factor in enumerate(ladder["Factor"]):
        land = 11 + i
        for f in under:
            copy = dict(f, Id=f"{f['Id']}@{land}", Home=land)
            base[copy["Id"]] = base.get(f["Id"], 1) * factor
            fish.append(copy)
    cfg["Fish"], cfg["OxygenBase"] = fish, base
    cfg["ZoneMix"] = list(cfg["ZoneMix"][:10]) + [dict(m) for m in ladder["Mix"]]
    cfg["SubPrices"] = list(cfg["SubPrices"]) + [float(p) for p in ladder.get("Subs", [])]
    cfg["LandPace"] = list(cfg["LandPace"]) + list(ladder.get("Pace", []))
    return cfg


SECOND_PATH = os.path.join(ROOT, "art", "map", "areas", "second", "path.json")
SECOND_MERGE = {"Beast's Mouth"}  # Config.SecondDive.Merge: part of the land after it
PORTAL_STUDS = 7233.0  # the Underworld's start to the portal (lap 2's first neck), game studs: progression-2, section 1


def second_lands():
    """The second dive's lands (lands 11 to 15) from its path.json as the generator built it (w1, 2026-12-07): name and
    true 3D length (the game's Lane.S measure), the Beast's Mouth joined to Inside the Beast, the Golden Core its built
    stretch only (it goes on in laps past that)."""
    j = json.load(open(SECOND_PATH, encoding="utf-8"))
    pts = j["Path"]
    true = [0.0]
    for a, b in zip(pts, pts[1:]):
        true.append(true[-1] + math.dist(a[1:4], b[1:4]))

    def at(s):
        for i in range(len(pts) - 1):
            if pts[i][0] <= s <= pts[i + 1][0]:
                u = (s - pts[i][0]) / max(pts[i + 1][0] - pts[i][0], 1e-9)
                return true[i] + (true[i + 1] - true[i]) * u
        return true[-1]

    marks = [(m["Name"], m["S0"]) for m in j["Lands"] if m["Name"] not in SECOND_MERGE]
    marks[0] = (marks[0][0], 0.0)
    ends = [s for _, s in marks[1:]] + [j["Loop"]["S1"] if j.get("Loop") else pts[-1][0]]
    return [(name, at(e) - at(s0)) for (name, s0), e in zip(marks, ends)]


class World:
    def __init__(self, cfg, ex, ladder=None):
        lane = M.read_lane()
        self.under = len(lane["Start"]) - 1  # the Underworld (land 10): its end is the portal
        self.ride = []  # seconds of riding through each land (lands 11 to 15, the live ladder): its travel
        if ladder and ladder.get("Live"):  # the second dive as Config has it: its own 36 kinds, LandFactor, LandIncome
            second = second_lands()
            pace = cfg["LandPace"]
            ride = cfg["Speed"].get("Ride", 1.6)
            self.ride = [length / (pace[min(10 + i, len(pace) - 1)] * ride) for i, (_, length) in enumerate(second)]
            self.portal_s = PORTAL_STUDS / (pace[self.under] * ride)
            lane = dict(lane, Names=list(lane["Names"]) + [n for n, _ in second],
                        Start=list(lane["Start"]) + [lane["End"][-1]] * len(second))
        elif ladder:
            cfg = extend(cfg, ladder)
            lane = dict(lane, Names=list(lane["Names"]) + list(ladder["Names"]),
                        Start=list(lane["Start"]) + [lane["End"][-1]] * len(ladder["Names"]))
        self.cfg, self.ex = cfg, ex
        w = M.world(cfg, lane)
        self.lands = w["lands"]
        self.names = w["name"]
        self.goal = [M.required(cfg, z, w["usual"][z]) for z in range(self.lands)]
        self.kinds = []
        for z in range(self.lands):
            pool, mix = w["pools"][z], w["mixes"][z]
            self.kinds.append([(f, share * wt / sum(x for _, x in pool[t])) for t, share in mix.items()
                               for f, wt in pool[t]])
        self.sizes = {t: M.size_odds(cfg, t) for t in cfg["TierOrder"]}
        self.colours = M.colour_odds(cfg)
        self.byid = {f["Id"]: f for f in cfg["Fish"]}
        a = cfg["Aquarium"]
        self.per, self.sell, self.earning = a["PerRequired"], a["SellSeconds"], int(a["Earning"])
        b = ex["Bonus"]
        self.bonus = 1 + sum((float(m) - 1) * float(ch) for m, ch in b) if b else 1

    def income(self, f, size="Normal", colour=""):
        return (M.need_of(self.cfg, f, size, colour) * self.per * self.cfg["VariantIncome"].get(colour, 1)
                * self.cfg.get("LandIncome", {}).get(int(f["Home"]), 1))

    def lands_swum(self, z, sub, travel_land_s):
        """How many lands of swimming a catch in land z (0-based) costs past where the sub drops you (the sim's
        TRAVEL). Lands 1 to 10: one a land below the sub's reach. Past the portal (the live ladder): the main dive's
        lands still to swim to the Underworld, then the Underworld to the portal and each second-dive land before z
        in riding seconds (w1's lengths / ride pace), counted as lands of travel_land_s seconds each."""
        if z <= self.under or not self.ride:
            return min(TRAVEL_CAP, max(0, z - sub))
        main = max(0, self.under - sub)
        secs = self.portal_s + sum(self.ride[: z - self.under - 1])
        return main + secs / travel_land_s


def play(W, train, catch, seed, hours=10.0, pack=None, dt=5.0, travel=TRAVEL, until_land=None, trace=None, index=False,
         portal=None, claims=None):
    """One run. Returns reached {land: t}, buys [(t, what, price)], and the state at a few marks.
    portal: (oxygen, coins, delay): a one-time reward that many seconds after the last land is reached (a try-out of
    the Underworld's end, docs/design/progression-2.md).
    claims: a list that gets every Index claim as (t, "first"|"set", land 0-based, oxygen, coins, seahorse Oxygen a
    second at that moment (training share included), tank coins a second, max Oxygen before it) (index_worth.py)."""
    cfg, ex = W.cfg, W.ex
    rng = random.Random(seed)
    sea, auras, stages, subs = ex["Seahorse"], cfg["AuraPrices"], ex["Stages"], cfg["SubPrices"]
    mults = ex["AuraMults"]
    t, mx, coins = OPEN, float(cfg["Oxygen"]["StartMax"]), 0.0
    level, aura, stage, sub = 0, 0, 0, 0
    tank = []  # incomes, ascending; the top earningOf are equipped
    boost_until = 0.0
    if pack:
        p = ex["Packs"][pack]
        mx += p["Oxygen"]
        coins += p["Coins"]
        for fid, size, colour in p["Fish"]:
            bisect.insort(tank, W.income(W.byid[fid], size, colour))
        boost_until = t + p["Boost"]
    bo, bc = ex["Boost"].get("Oxygen", 2), ex["Boost"].get("Cash", 2)
    native = [0] * W.lands
    ix = cfg["Index"]
    caught, sets = set(), set()
    home_set = {z: {f["Id"] for f in cfg["Fish"] if f["Home"] == z + 1 and f["Reach"] >= 0 and f["Tier"] != "Secret"}
                for z in range(W.lands)}
    reached, buys = {0: t}, []
    dive = 0.0
    end = hours * 3600
    portal_paid = portal is None
    while t < end:
        if not portal_paid and W.under in reached and t >= reached[W.under] + portal[2]:
            portal_paid = True
            mx += portal[0]
            coins += portal[1]
            buys.append((t, "portal", 0))
        slots = W.earning + int(ex["Slots"]) * stage
        boosted = t < boost_until
        rate = sea[level][1] * (mults[aura - 1] if aura else 1) * W.bonus * (bo if boosted else 1)
        mx += rate * train * dt
        earn = sum(tank[-slots:]) * (bc if boosted else 1)
        coins += earn * dt
        t += dt
        if trace is not None and int(t) % 900 == 0:
            trace.append((t, mx, earn, rate, level + 1, aura, stage, sub))
        # the deepest land the player holds
        z = 0
        while z + 1 < W.lands and mx >= W.goal[z + 1]:
            z += 1
        dive += (1 - train) * dt / (1 + travel * W.lands_swum(z, sub, LAND_S))
        while dive >= catch:
            dive -= catch
            ok = [(f, wt) for f, wt in W.kinds[z] if M.need_of(cfg, f) <= mx]
            if not ok:
                continue
            f = rng.choices([f for f, _ in ok], [wt for _, wt in ok])[0]
            s = rng.choices(list(W.sizes[f["Tier"]]), list(W.sizes[f["Tier"]].values()))[0]
            c = rng.choices(list(W.colours), list(W.colours.values()))[0]
            if M.need_of(cfg, f, s, c) > mx:
                s, c = "Normal", ""
            bisect.insort(tank, W.income(f, s, c))
            while len(tank) > slots:
                coins += max(1, math.floor(tank.pop(0) * W.sell + 0.5))
            home = f["Home"] - 1
            if index and f["Id"] not in caught:  # an Index claim, at once (the dock's claim; IndexService)
                caught.add(f["Id"])
                need = M.need_of(cfg, f)
                o = max(ix.get("FirstLeast", 100), ix.get("FirstOxygen", 0.2) * need)
                c = W.income(f) * ix.get("FirstCoinSeconds", 100)
                if claims is not None:
                    claims.append((t, "first", home, o, c, rate * train, earn, mx))
                mx += o
                coins += c
                if home not in sets and home_set[home] <= caught:
                    sets.add(home)
                    # (Config.indexLand: the land's usual need x SetOxygen; coins x LandIncome too, as incomeOf)
                    o = max(ix.get("SetOxygen", 5) * W.goal[home], ix.get("SetLeast", 0) * len(home_set[home]))
                    c = (W.goal[home] * W.per * cfg.get("LandIncome", {}).get(home + 1, 1)
                         * ix.get("SetCoinSeconds", 2500))
                    if claims is not None:
                        claims.append((t, "set", home, o, c, rate * train, earn, mx))
                    mx += o
                    coins += c
            if mx >= W.goal[home]:
                native[home] += 1
                if native[home] >= 2 and home not in reached:
                    reached[home] = t
        if until_land is not None and until_land in reached:
            break
        while True:
            opts = []
            if level + 1 < len(sea):
                opts.append((sea[level + 1][2], "seahorse"))
            if aura < len(auras):
                opts.append((auras[aura], "aura"))
            if stage < len(stages):
                opts.append((stages[stage], "pen"))
            if sub < min(len(subs), W.lands - 1) and mx >= W.goal[sub + 1]:
                opts.append((subs[sub], "sub"))
            if not opts:
                break
            price, what = min(opts)
            if coins < price:
                break
            coins -= price
            if what == "seahorse":
                level += 1
                buys.append((t, f"seahorse {level + 1}", price))
            elif what == "aura":
                aura += 1
                buys.append((t, f"aura {aura}", price))
            elif what == "pen":
                stage += 1
                buys.append((t, f"pen {stage}", price))
            else:
                sub += 1
                buys.append((t, f"sub {sub}", price))
    # a land a pack's Oxygen skipped counts as reached when a deeper one was
    for z in range(W.lands - 2, -1, -1):
        if z not in reached and z + 1 in reached:
            reached[z] = reached[z + 1]
    return reached, buys


def clock(s):
    if s is None:
        return "later"
    m = s / 60
    if m < 60:
        return f"{m:.0f} min"
    return f"{int(m // 60)}h {int(round(m % 60)):02d}m" if round(m % 60) < 60 else f"{int(m // 60) + 1}h 00m"


def median_or_none(vals, n):
    """The median over n runs, counting a run that never got there as never (None if more than half never did)."""
    if len(vals) * 2 <= n:
        return None
    vals = sorted(vals) + [math.inf] * (n - len(vals))
    v = statistics.median(vals)
    return None if v == math.inf else v


def gaps(buys, start, stop):
    ts = [t for t, _, _ in buys if start <= t <= stop]
    return [b - a for a, b in zip(ts, ts[1:])]


def run_profile(W, name, hours, pack=None, seeds=SEEDS, travel=TRAVEL, index=False, portal=None):
    train, catch = PROFILES[name]
    runs = [play(W, train, catch, seed, hours, pack=pack, travel=travel, index=index, portal=portal)
            for seed in range(1, seeds + 1)]
    lands = [median_or_none([r[z] for r, _ in runs if z in r], seeds) for z in range(W.lands)]
    buy_t = {}
    for _, buys in runs:
        for t, what, price in buys:
            buy_t.setdefault(what, []).append(t)
    buy_med = {k: median_or_none(v, seeds) for k, v in buy_t.items()}
    under, last = W.under, W.lands - 1
    g_early, g_late, g_after, g_new, g_end = [], [], [], [], []
    for r, buys in runs:
        u = r.get(under, hours * 3600)
        g_early += gaps(buys, 15 * 60, 60 * 60)
        g_late += gaps(buys, 60 * 60, u)
        g_after += gaps(buys, u, hours * 3600)
        if last > under:  # lands 11 to 15: the stretch from the Underworld to the last land, and after it
            e = r.get(last, hours * 3600)
            g_new += gaps(buys, u, e)
            g_end += gaps(buys, e, hours * 3600)
    q = lambda v, p: sorted(v)[int(p * (len(v) - 1))] if v else None  # noqa: E731
    stats = {"early_median": q(g_early, 0.5), "late_median": q(g_late, 0.5), "late_p90": q(g_late, 0.9),
             "late_max": max(g_late) if g_late else None, "after_median": q(g_after, 0.5),
             "late_over30": sum(1 for x in g_late if x > 1800) / max(len(g_late), 1),
             "new_median": q(g_new, 0.5), "new_p90": q(g_new, 0.9), "new_max": max(g_new) if g_new else None,
             "end_median": q(g_end, 0.5)}
    return {"lands": lands, "buys": buy_med, "gaps": stats}


LADDERS = {
    # the second dive as Config has it now (NULLROOM w5, 2026-12-07): its own 36 kinds (Shared/Creatures, Zone 11 to 15),
    # their OxygenBase x Config.LandFactor, Config.LandIncome, ZoneMix rows 11 to 15 and LandPace; the subs, seahorse
    # levels and auras Config sells (nothing added; --more-auras etc. try more). Travel past the portal is w1's
    # lengths in riding seconds (World.lands_swum)
    "live": {"Live": True},
    # docs/design/progression-2.md, "Lands 11-15". Both reuse the Underworld's fish in every new land, each land's
    # copies needing and paying Factor times the Underworld's; the five names are the mission's (2026-12-06); Mix is
    # the Underworld's own ZoneMix row in each; Pace is Config.LandPace for 11 to 15 (the doc's; the sim has no distance)
    "moderate": {
        "Names": ["Starfall Trench", "Clockwork Deep", "Inside the Beast", "Glitch Sea", "Golden Core"],
        "Factor": [2, 4, 8, 16, 32],
        "Pace": [120, 124, 128, 132, 136],
        "Mix": [{"Legendary": 88, "Mythic": 12}] * 5,
        "Subs": [10e12, 15e12, 30e12, 60e12, 120e12],
        "Seahorse": "",
        "Auras": "14:120e12,16:400e12",
    },
    "long": {
        "Names": ["Starfall Trench", "Clockwork Deep", "Inside the Beast", "Glitch Sea", "Golden Core"],
        "Factor": [3, 9, 27, 81, 243],
        "Pace": [120, 124, 128, 132, 136],
        "Mix": [{"Legendary": 88, "Mythic": 12}] * 5,
        "Subs": [10e12, 30e12, 100e12, 300e12, 1e15],
        "Seahorse": "2400000:250e12,3600000:600e12,5400000:1.5e15,8100000:4e15",
        "Auras": "14:120e12,16:400e12,18:1.5e15",
    },
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rev", help="read Config, Products and Auras from this git revision")
    ap.add_argument("--hours", type=float, default=10)
    ap.add_argument("--buys", action="store_true", help="every purchase's median time (typical)")
    ap.add_argument("--travel", type=float, default=TRAVEL)
    ap.add_argument("--json")
    ap.add_argument("--packs", default="Starter,Devourer")
    ap.add_argument("--index", action="store_true", help="also claim every Index reward at once (Config.Index)")
    ap.add_argument("--more-auras", default="", help="aura tiers after the last, as mult:price,mult:price (a try-out)")
    ap.add_argument("--more-seahorse", default="", help="seahorse levels after the last, as oxygen:price,... (a try-out)")
    ap.add_argument("--portal", default="", help="a one-time reward after the Underworld: oxygen:coins:delay seconds")
    ap.add_argument("--lands", default="", help="lands 11 to 15 past the portal, by a ladder in LADDERS (" +
                    ", ".join(LADDERS) + "): its land factors, subs, seahorse levels and auras (a try-out)")
    ap.add_argument("--set", action="append", default=[], help="a Config number for this run only, as Index.SetOxygen=2 "
                    "(model.apply_sets; repeat it). Config is not changed")
    ap.add_argument("--factor", default="", help="with --lands: the five land factors instead of the ladder's")
    ap.add_argument("--more-subs", default="", help="with --lands: sub prices 10 to 14 instead of the ladder's")
    a = ap.parse_args()
    cfg, ex = load(a.rev)
    M.apply_sets(cfg, a.set)
    ladder = None
    if a.lands:
        ladder = dict(LADDERS[a.lands])
        if a.factor and ladder.get("Live"):
            cfg["LandFactor"] = {11 + i: float(x) for i, x in enumerate(a.factor.split(","))}
        elif a.factor:
            ladder["Factor"] = [float(x) for x in a.factor.split(",")]
        if a.more_subs:
            ladder["Subs"] = [float(x) for x in a.more_subs.split(",")]
        if not a.more_auras:
            a.more_auras = ladder.get("Auras", "")
        if not a.more_seahorse:
            a.more_seahorse = ladder.get("Seahorse", "")
    # Shared/Auras may list tiers that Config.Aura.Prices does not sell yet (Aura.More 0): a try-out tier takes the
    # place after the last one on sale
    ex["AuraMults"] = list(ex["AuraMults"])[:len(cfg["AuraPrices"])]
    for pair in [x for x in a.more_auras.split(",") if x]:
        mult, price = pair.split(":")
        cfg["AuraPrices"] = list(cfg["AuraPrices"]) + [float(price)]
        ex["AuraMults"] = list(ex["AuraMults"]) + [float(mult)]
    for pair in [x for x in a.more_seahorse.split(",") if x]:
        ox, price = pair.split(":")
        ex["Seahorse"] = list(ex["Seahorse"]) + [("Extra", float(ox), float(price))]
    portal = tuple(float(x) for x in a.portal.split(":")) if a.portal else None
    W = World(cfg, ex, ladder)
    cfg = W.cfg
    out = {"rev": a.rev or "working tree", "ladder": ladder, "goal": W.goal, "names": W.names, "profiles": {},
           "packs": {}}
    for name in PROFILES:
        out["profiles"][name] = run_profile(W, name, a.hours, travel=a.travel, index=a.index, portal=portal)
    for pk in [p for p in a.packs.split(",") if p]:
        out["packs"][pk] = run_profile(W, "typical", a.hours, pack=pk, travel=a.travel, index=a.index, portal=portal)
    print(f"Config: {out['rev']}   (median of {SEEDS} runs; OPEN {OPEN / 60:g} min; travel {a.travel:g}"
          f"{'; Index claimed' if a.index else '; no Index'}{'; lands 11-15: ' + a.lands if a.lands else ''})")
    print(f"{'Land':<20}{'Needs':>19}" + "".join(f"{n:>11}" for n in out["profiles"]) +
          "".join(f"{p:>11}" for p in out["packs"]))
    for z in range(W.lands):
        row = f"{W.names[z][:19]:<20}{W.goal[z]:>19,}"
        row += "".join(f"{clock(v['lands'][z]):>11}" for v in out["profiles"].values())
        row += "".join(f"{clock(v['lands'][z]):>11}" for v in out["packs"].values())
        print(row)
    if W.lands > W.under + 1:
        print("On top of the Underworld (this land's median less the Underworld's median):")
        for z in range(W.under + 1, W.lands):
            row = f"{W.names[z][:19]:<20}{'':>19}"
            for v in list(out["profiles"].values()) + list(out["packs"].values()):
                t, u = v["lands"][z], v["lands"][W.under]
                row += f"{('+' + clock(t - u)) if t is not None and u is not None else 'later':>11}"
            print(row)
    for name, v in out["profiles"].items():
        g = v["gaps"]
        f = lambda x: "-" if x is None else f"{x / 60:.1f}"  # noqa: E731
        print(f"gaps {name:<9} 15-60 min median {f(g['early_median'])} | 1h-Underworld median {f(g['late_median'])}, "
              f"p90 {f(g['late_p90'])}, max {f(g['late_max'])}, >30 min {100 * g['late_over30']:.0f}% | "
              f"after Underworld median {f(g['after_median'])} (minutes)")
        if W.lands > W.under + 1:
            print(f"     {'':<9} Underworld-land {W.lands} median {f(g['new_median'])}, p90 {f(g['new_p90'])}, "
                  f"max {f(g['new_max'])} | after land {W.lands} median {f(g['end_median'])} (minutes)")
    if a.buys:
        b = out["profiles"]["typical"]["buys"]
        order = sorted(b, key=lambda k: (b[k] is None, b[k] or 0))
        for k in order:
            print(f"  {k:<14}{clock(b[k]):>10}")
        for k in ([f"seahorse {i}" for i in range(2, len(ex['Seahorse']) + 1)] + [f"aura {i}" for i in range(1, len(cfg["AuraPrices"]) + 1)]
                  + [f"pen {i}" for i in range(1, len(ex["Stages"]) + 1)]
                  + [f"sub {i}" for i in range(1, min(len(cfg["SubPrices"]), W.lands - 1) + 1)]):
            if k not in b:
                print(f"  {k:<14}{'later':>10}")
    if a.json:
        with open(a.json, "w") as fh:
            json.dump(out, fh, indent=1)


if __name__ == "__main__":
    main()
