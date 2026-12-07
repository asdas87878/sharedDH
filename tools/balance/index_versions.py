"""The Index versions A, B and C side by side with the live numbers (NULLROOM x3, 2026-12-07; docs/design/index-rewards.md).

usage:  python tools/balance/index_versions.py                    every version: lands 1-10 and 11-15, three profiles
        python tools/balance/index_versions.py --only B --md      one version, markdown tables for the note
        python tools/balance/index_versions.py --search B         search lands 11-15's LandFactor for version B's Index
                                                                  (prints the factors; paste them into VERSIONS)

A version is Config.Index's five reward numbers and, for lands 11-15 (the second dive), its own Config.LandFactor and
Config.LandIncome. LandIncome is always w5's earnings rule kept: LandFactor x LandIncome stays what it is in Config
(earnings x1.5 a land), so only the needs move. Config is not changed: every number is set on the sim's copy.

Per version it prints, for the typical, learning and quick players claiming every Index reward at once (pacing_sim's
--index), when each land is reached, the stay in each land of 1-10 and its step on the one before (Hugo's cap x1.8),
the buy gaps (pacing_sim's), and lands 11-15 on top of the Underworld; and what each land's claims are worth at the
moment they are claimed, in minutes of the typical player's own seahorse (index_worth.py's measure).
"""
import argparse
import os
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as M  # noqa: E402
import pacing_sim as P  # noqa: E402

LIVE_PRODUCT = None  # LandFactor x LandIncome in Config, filled on load

VERSIONS = {
    # what Config has (v114 for lands 1-10; w5's second dive)
    "live": {"Index": {}, "Factor": None},
    # A, a small trim: first catches pay half, a land's set 2 times its usual need (was 5)
    "A": {"Index": {"FirstOxygen": 0.1, "SetOxygen": 2},
          "Factor": [2.7, 6.1, 12.2, 30, 52]},
    # B, recommended: the claiming player on the 2026-12-01 curve (the Underworld in its 4h45m-5h15m band); a set pays
    # 23 times a first catch at the same share of need, so no set pays less than one of its own kinds; and at least 100
    # a kind (Index.SetLeast, new in B: the Shallows' and the Coral Reef's sets, under their kinds' 100 least without it)
    "B": {"Index": {"FirstOxygen": 0.015, "SetOxygen": 0.35, "FirstCoinSeconds": 50, "SetCoinSeconds": 1000,
                    "SetLeast": 100},
          "Factor": [2.25, 4.45, 7.9, 13.4, 22.4]},
    # C, strong: the Index's Oxygen is the first-minutes bump only (100 a kind); coins a token
    "C": {"Index": {"FirstOxygen": 0, "SetOxygen": 0, "FirstCoinSeconds": 30, "SetCoinSeconds": 500},
          "Factor": [2.2, 4.2, 7.4, 11.8, 19.8]},
}


def configure(name, factor=None):
    cfg, ex = P.load()
    ex["AuraMults"] = list(ex["AuraMults"])[:len(cfg["AuraPrices"])]
    v = VERSIONS[name]
    cfg["Index"] = dict(cfg["Index"], **v["Index"])
    product = {k: cfg["LandFactor"][k] * cfg["LandIncome"].get(k, 1) for k in cfg["LandFactor"]}
    f = factor or v["Factor"]
    if f:
        cfg["LandFactor"] = {11 + i: float(x) for i, x in enumerate(f)}
        cfg["LandIncome"] = {k: product[k] / cfg["LandFactor"][k] for k in cfg["LandFactor"]}
    return cfg, ex


def world(cfg, ex, lands):
    return P.World(cfg, ex, dict(P.LADDERS["live"]) if lands else None)


def arrivals(W, profile, hours, seeds=P.SEEDS, until=None):
    train, catch = P.PROFILES[profile]
    runs = [P.play(W, train, catch, s, hours, index=True, until_land=until)[0] for s in range(1, seeds + 1)]
    return [P.median_or_none([r[z] for r in runs if z in r], seeds) for z in range(W.lands)]


def search(name, hours=40, seeds=12):
    """Each of lands 11 to 15 in turn: the factor whose land comes its share of +11 h after the land before (typical,
    claiming), by bisection on a log scale. The shares grow a little a land, as w5's did."""
    want = [1.5, 2.0, 2.3, 2.5, 2.7]  # hours in each of lands 10 to 14 before the next: +11 h in all
    cfg, ex = configure(name)
    factors = [cfg["LandFactor"][11 + i] for i in range(5)]
    prev = None
    for i in range(5):
        lo, hi = (factors[i - 1] * 1.4 if i else 1.2), factors[i] * 4
        for _ in range(14):
            mid = (lo * hi) ** 0.5
            trial = factors[:i] + [mid] + [mid * 1000] * (4 - i)  # (later lands out of reach)
            cfg2, ex2 = configure(name, trial)
            W = world(cfg2, ex2, True)
            a = arrivals(W, "typical", hours, seeds, until=W.under + 1 + i)
            t, before = a[W.under + 1 + i], a[W.under + i]
            if t is None or before is None or t - before > want[i] * 3600:
                hi = mid
            else:
                lo = mid
        factors[i] = round((lo * hi) ** 0.5, 2)
        print(f"  land {11 + i}: factor {factors[i]}", flush=True)
    return factors


def stays_and_steps(lands):
    stays = [None] + [(b - a) if a is not None and b is not None else None for a, b in zip(lands, lands[1:])]
    steps = [None, None] + [(s / r) if s and r else None for r, s in zip(stays[1:], stays[2:])]
    return stays, steps


def report(name, md):
    cfg, ex = configure(name)
    print(f"\n=== {name}: Index {dict((k, cfg['Index'][k]) for k in ('FirstOxygen', 'FirstLeast', 'FirstCoinSeconds', 'SetOxygen', 'SetCoinSeconds'))}")
    print(f"    LandFactor {cfg['LandFactor']}")
    print(f"    LandIncome { {k: round(v, 4) for k, v in cfg['LandIncome'].items()} }")
    for lands, hours in ((False, 14), (True, 40)):
        W = world(cfg, ex, lands)
        res = {p: P.run_profile(W, p, hours, index=True) for p in P.PROFILES}
        typ = res["typical"]["lands"]
        stays, steps = stays_and_steps(typ)
        if not lands:
            print("    Land                 typical   learning   quick    stay(typ)  step")
            for z in range(W.lands):
                print(f"    {W.names[z][:19]:<20}" + "".join(f"{P.clock(res[p]['lands'][z]):>10}" for p in P.PROFILES)
                      + f"{(P.clock(stays[z]) if stays[z] is not None else ''):>10}"
                      + f"{('x%.2f' % steps[z]) if steps[z] else '':>8}")
            for p in P.PROFILES:
                g = res[p]["gaps"]
                print(f"    gaps {p:<9} 15-60 min {g['early_median'] / 60:.1f} | 1h-Underworld median "
                      f"{g['late_median'] / 60:.1f}, max {g['late_max'] / 60:.1f} (min)")
        else:
            u = W.under
            print("    On top of the Underworld:  typical   learning   quick")
            for z in range(u + 1, W.lands):
                cells = []
                for p in P.PROFILES:
                    t, b = res[p]["lands"][z], res[p]["lands"][u]
                    cells.append(("+" + P.clock(t - b)) if t is not None and b is not None else "later")
                print(f"    {W.names[z][:19]:<22}" + "".join(f"{c:>10}" for c in cells))
            g = res["typical"]["gaps"]
            print(f"    gaps typical Underworld-land 15 median {g['new_median'] / 60 if g['new_median'] else 0:.0f} min")
    # what the claims are worth when they are claimed (typical, lands 1-15)
    W = world(cfg, ex, True)
    train, catch = P.PROFILES["typical"]
    worth = {z: [] for z in range(W.lands)}
    for s in range(1, P.SEEDS + 1):
        claims = []
        P.play(W, train, catch, s, 40, index=True, claims=claims)
        per = {z: 0.0 for z in range(W.lands)}
        for _, _, z, o, _, orate, _, _ in claims:
            per[z] += o / max(orate, 1e-9) / 60
        for z in per:
            worth[z].append(per[z])
    print("    claims worth, minutes of seahorse (typical, median a run): " +
          ", ".join(f"{z + 1}: {statistics.median(worth[z]):.0f}" for z in range(W.lands)))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    ap.add_argument("--search", default="")
    ap.add_argument("--md", action="store_true")
    a = ap.parse_args()
    if a.search:
        print(search(a.search))
        return
    for name in ([a.only] if a.only else VERSIONS):
        report(name, a.md)


if __name__ == "__main__":
    main()
