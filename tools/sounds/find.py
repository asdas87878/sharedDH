"""Find sounds in Roblox's own licensed catalogue (Pro Sound Effects, APM Music), so nothing has to be uploaded.

    python tools/sounds/find.py "water impact" [more queries ...] [--n 15] [--all]

One line a sound: id, length in seconds, category / subcategory, title. Only the licensed creators unless --all.
The public Creator Store search (no sign-in); one request at a time. Nobody hears them here: pick by name, then listen.
"""

import json
import sys
import time
import urllib.parse
import urllib.request

LICENSED = {"ProSoundEffects", "APM Music", "Roblox"}
URL = "https://apis.roblox.com/toolbox-service/v2/assets:search"


def search(query: str, n: int, everyone: bool):
    params = urllib.parse.urlencode({"searchCategoryType": "Audio", "query": query, "maxPageSize": 50})
    req = urllib.request.Request(f"{URL}?{params}", headers={"User-Agent": "sound-finder"})
    with urllib.request.urlopen(req, timeout=20) as r:
        data = json.load(r)
    out = []
    for item in data.get("creatorStoreAssets", []):
        creator = item.get("creator", {}).get("name", "")
        a = item.get("asset", {})
        if a.get("audioType") != "SoundEffect":
            continue
        if not everyone and creator not in LICENSED:
            continue
        out.append(
            f"{a.get('id')}  {a.get('durationSeconds', '?')}s  {a.get('category', '')}/{a.get('subcategory', '')}  "
            f"{a.get('title') or a.get('name')}"
        )
        if len(out) >= n:
            break
    return out


def main():
    args = sys.argv[1:]
    n, everyone, queries = 15, False, []
    i = 0
    while i < len(args):
        if args[i] == "--n":
            n = int(args[i + 1])
            i += 2
            continue
        if args[i] == "--all":
            everyone = True
        else:
            queries.append(args[i])
        i += 1
    for q in queries:
        print(f"== {q}")
        for line in search(q, n, everyone):
            print(line)
        time.sleep(0.5)


if __name__ == "__main__":
    main()
