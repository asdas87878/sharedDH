"""What the Index is worth, land by land, to a typical free player (NULLROOM x3, 2026-12-07; docs/design/index-rewards.md).

usage:  python tools/balance/index_worth.py                          lands 1-10 (the live dive)
        python tools/balance/index_worth.py --lands live --version B --md   version B (index_versions.py), for the note
        python tools/balance/index_worth.py --lands live             lands 1-15 (the second dive as Config has it)
        python tools/balance/index_worth.py --set Index.SetOxygen=2 --set Index.FirstOxygen=0.1
                                                                     a version, for this run only (Config not changed)
        python tools/balance/index_worth.py --lands live --factor 3,7,17,48,90   other land factors (11 to 15)

It runs pacing_sim's typical player (24 seeds) twice, claiming every Index reward at once and never claiming, and
prints, per land:
  - what the land's Index pays: its kinds' first catches (Config.indexFirst, summed) and its whole set
    (Config.indexLand), in max Oxygen and coins, and that Oxygen as a share of the land's usual need (model.required);
  - when the typical player claims the set (median), and what the claims of that land are worth at the moment each is
    claimed: its Oxygen in minutes of the seahorse (the player's own training rate then, training share included) and
    its coins in minutes of the tank (the equipped fish's earnings then);
  - the share of all max Oxygen gained while in the land that came from the Index;
  - when the land is reached claiming and never claiming, and the time the Index saves (never less claiming).
"""
import argparse
import os
import statistics
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model as M  # noqa: E402
import pacing_sim as P  # noqa: E402


def big(v):
    for unit, d in (("T", 1e12), ("B", 1e9), ("M", 1e6), ("K", 1e3)):
        if abs(v) >= d:
            return f"{v / d:.3g}{unit}"
    return f"{v:.0f}"


def mins(s):
    return "-" if s is None else P.clock(s)


def med(v):
    return statistics.median(v) if v else None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lands", default="", help="live: lands 11 to 15 as Config has them")
    ap.add_argument("--factor", default="", help="with --lands live: the five land factors")
    ap.add_argument("--set", action="append", default=[], help="Config numbers for this run, as Index.SetOxygen=2")
    ap.add_argument("--hours", type=float, default=0)
    ap.add_argument("--profile", default="typical")
    ap.add_argument("--md", action="store_true", help="markdown tables")
    ap.add_argument("--version", default="", help="a version of index_versions.py (live, A, B, C): its Index numbers "
                    "and lands 11-15's LandFactor and LandIncome")
    a = ap.parse_args()
    if a.version:
        import index_versions as V
        cfg, ex = V.configure(a.version)
    else:
        cfg, ex = P.load()
        ex["AuraMults"] = list(ex["AuraMults"])[:len(cfg["AuraPrices"])]
    M.apply_sets(cfg, a.set)
    ladder = None
    if a.lands:
        ladder = dict(P.LADDERS[a.lands])
        if a.factor:
            cfg["LandFactor"] = {11 + i: float(x) for i, x in enumerate(a.factor.split(","))}
    W = P.World(cfg, ex, ladder)
    cfg = W.cfg
    hours = a.hours or (40 if a.lands else 14)
    train, catch = P.PROFILES[a.profile]
    ix = cfg["Index"]

    # what each land pays, whatever the player does (Config.indexFirst / indexLand)
    static = []
    for z in range(W.lands):
        kinds = [f for f in cfg["Fish"] if f["Home"] == z + 1 and f["Reach"] >= 0 and f["Tier"] != "Secret"]
        fo = sum(max(ix.get("FirstLeast", 100), round(M.need_of(cfg, f) * ix.get("FirstOxygen", 0.2))) for f in kinds)
        fc = sum(W.income(f) * ix.get("FirstCoinSeconds", 100) for f in kinds)
        so = max(ix.get("SetOxygen", 5) * W.goal[z], ix.get("SetLeast", 0) * len(kinds))
        sc = W.goal[z] * W.per * cfg.get("LandIncome", {}).get(z + 1, 1) * ix.get("SetCoinSeconds", 2500)
        static.append((len(kinds), fo, fc, so, sc))

    runs_ix, runs_no = [], []
    for seed in range(1, P.SEEDS + 1):
        claims = []
        reached, _ = P.play(W, train, catch, seed, hours, index=True, claims=claims)
        runs_ix.append((reached, claims))
        reached_no, _ = P.play(W, train, catch, seed, hours, index=False)
        runs_no.append(reached_no)

    def arrive(runs, z):
        return P.median_or_none([r[z] for r in runs if z in r], P.SEEDS)

    rows = []
    for z in range(W.lands):
        set_t, ox_min, co_min = [], [], []
        for reached, claims in runs_ix:
            mine = [c for c in claims if c[2] == z]
            for t, kind, _, o, c, orate, earn, _ in mine:
                if kind == "set":
                    set_t.append(t)
            ox_min.append(sum(o / max(orate, 1e-9) for _, _, _, o, _, orate, _, _ in mine) / 60)
            co_min.append(sum(c / max(earn, 1e-9) for _, _, _, _, c, _, earn, _ in mine if earn > 0) / 60)
        a_ix, a_no = arrive([r for r, _ in runs_ix], z), arrive(runs_no, z)
        rows.append((z, static[z], P.median_or_none(set_t, P.SEEDS), med(ox_min), med(co_min), a_ix, a_no))

    names = W.names
    if a.md:
        print("| Land | Usual need | Kinds | First catches: Oxygen | Set: Oxygen | Index Oxygen / usual need | "
              "Coins (firsts + set) | Set claimed | Worth: seahorse min | Worth: tank min | Reached, claiming | "
              "Reached, never | Saved |")
        print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    else:
        print(f"Index {ix}  profile {a.profile}  lands {a.lands or '1-10'}  factor {cfg.get('LandFactor')}")
    tot_saved = None
    for z, (k, fo, fc, so, sc), st, om, cm, ai, an in rows:
        saved = (an - ai) if (ai is not None and an is not None) else None
        cells = [names[z][:18], big(W.goal[z]), str(k), big(fo), big(so), f"x{(fo + so) / W.goal[z]:.1f}",
                 "$" + big(fc + sc), mins(st), f"{om:.0f}" if om is not None else "-",
                 f"{cm:.0f}" if cm is not None else "-", mins(ai), mins(an), mins(saved)]
        if a.md:
            print("| " + " | ".join(cells) + " |")
        else:
            print("".join(f"{c:>12}" if i else f"{c:<19}" for i, c in enumerate(cells)))
        tot_saved = saved
    under = W.under
    ai = arrive([r for r, _ in runs_ix], under)
    an = arrive(runs_no, under)
    print(f"\nUnderworld: claiming {mins(ai)}, never {mins(an)}")
    if W.lands > under + 1:
        last = W.lands - 1
        li, ln = arrive([r for r, _ in runs_ix], last), arrive(runs_no, last)
        print(f"Land {last + 1}: claiming {mins(li)} (+{mins(li - ai) if li and ai else '-'} on the Underworld), "
              f"never {mins(ln)} (+{mins(ln - an) if ln and an else '-'})")
        for z in range(under + 1, W.lands):
            t = arrive([r for r, _ in runs_ix], z)
            print(f"  {names[z][:18]:<19} +{mins(t - ai) if t and ai else '-'}")


if __name__ == "__main__":
    main()
