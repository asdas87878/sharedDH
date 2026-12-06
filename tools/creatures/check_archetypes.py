# Checks Config.FishStats: every archetype id is a known one, and the rules (docs/design/archetypes.md):
#   2026-11-13 "Fewer abilities": Commons and Uncommons have none, a fish has two at most, Frenzy only with Predator;
#   2026-12-06 "More that fit" (Hugo): the caps of 10 Predators and 8 Breakers are gone; a fish with two is never its
#   land's fastest (a tie counts as the fastest).
# Prints every fish with a trait and a land-by-trait table. Run: python tools/creatures/check_archetypes.py
import collections
import re
import sys

ROOT = __file__.replace("\\", "/").rsplit("/tools/", 1)[0] + "/"
s = open(ROOT + "src/shared/Config.luau").read()
table = s[s.index("Config.FishStats = {") :]
table = table[: table.index("\n} ::")]
blk = s[s.index("Config.Archetype = {") :]
known = set(re.findall(r"^\t(\w+) = \{", blk[: blk.index("\n}")], re.M))
IDS = ["Predator", "Frenzy", "Breaker", "Tank", "Leaper", "Fast"]

rows = []  # (land, name, speed, ids, rarity)
land = 0
for line in table.split("\n"):
    m = re.match(r"\t-- land (\d+):", line)
    if m:
        land = int(m.group(1))
        continue
    m = re.match(r'\t(\w+) = \{ Speed = (\d+), Archetype = "([^"]*)"[^}]*\}, -- (\w+):', line)
    if m:
        rows.append((land, m.group(1), int(m.group(2)), [x for x in m.group(3).split(",") if x], m.group(4)))

bad = []
fastest = collections.defaultdict(int)
for ln, _, sp, _, _ in rows:
    fastest[ln] = max(fastest[ln], sp)
per = collections.defaultdict(collections.Counter)
plain = collections.Counter()
n = collections.Counter()
for ln, name, sp, ids, rar in rows:
    bad += [(name, i) for i in ids if i not in known]
    if "Frenzy" in ids and "Predator" not in ids:
        bad.append((name, "Frenzy without Predator"))
    if ids and rar in ("Common", "Uncommon"):
        bad.append((name, f"a {rar} with a trait"))
    if len(ids) > 2:
        bad.append((name, "more than two"))
    if len(ids) == 2 and sp >= fastest[ln]:
        bad.append((name, f"two traits and the fastest of land {ln} ({sp})"))
    n[len(ids)] += 1
    for i in ids:
        per[ln][i] += 1
        per[0][i] += 1
    if not ids:
        plain[ln] += 1
        plain[0] += 1
    if ids:
        print(f"  {ln:>2} {name:24} {rar:10} {sp:>4}  {','.join(ids)}")

print(f"\nfish: {len(rows)} | with none {n[0]}, one {n[1]}, two {n[2]}")
print("land " + "".join(f"{i[:5]:>7}" for i in IDS) + "   none  of")
lands = sorted({r[0] for r in rows})
for ln in lands + [0]:
    count = sum(1 for r in rows if r[0] == ln) if ln else len(rows)
    print(f"{ln if ln else 'all':>4} " + "".join(f"{per[ln][i]:>7}" for i in IDS) + f"   {plain[ln]:>4}  {count:>3}")
print("bad:", bad)
ok = not bad and len(rows) >= 82
print("RULES MET" if ok else "RULES NOT MET")
sys.exit(0 if ok else 1)
