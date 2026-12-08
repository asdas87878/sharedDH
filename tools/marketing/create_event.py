#!/usr/bin/env python3
"""Create the Update 2 event ("The Second Dive opens") on Ride a Fish's game page (the Events section).

Open Cloud, virtual-events v3 (EXPERIMENTAL in Roblox's openapi.json, 2026-12-08):
  POST https://apis.roblox.com/virtual-events/v3/universes/{universeId}/game-events
The API key needs the scope `universe.event:write` (and `universe.event:read` for --list) on universe 10778557502.
The key in ~/Projects/roll-and-surf/.env.local (ROBLOX_OPEN_CLOUD_KEY) only had asset scopes on 2026-12-08 ("Scope not
authorized"): add the two event scopes to it in Creator Hub > Open Cloud > API Keys, or put a new key in
ROBLOX_EVENTS_KEY in the same file.

Usage: python3 tools/marketing/create_event.py --dry     print the request
       python3 tools/marketing/create_event.py --list    list the game's events
       python3 tools/marketing/create_event.py           create it (Public, from now for 14 days)
Delete: DELETE https://apis.roblox.com/virtual-events/v3/game-events/{eventId}, or Creator Hub > Events & Updates.
"""
import datetime as dt
import json
import os
import sys
import urllib.error
import urllib.request

UNIVERSE = 10778557502
PLACE = 94178868733665
# Image assets on Hugo's account, both moderation Approved (g1, 2026-12-07): whale, then the sea dragon (style B).
THUMBS = [74190178711970, 108035308974292]
ENV = os.path.expanduser("~/Projects/roll-and-surf/.env.local")

DESCRIPTION = """The Second Dive is here! 🌀
Ride deep into the Underworld and through its portal into one long new dive, five areas deep:
👹 Inside the Beast: ribs, teeth and bile
⭐ Starfall Trench: crystals, meteors and a comet
👾 Glitch Sea: a sea that hasn't finished loading
⚙️ Clockwork Deep: gears, furnaces and a giant clock
🌞 The Golden Core: gold, molten rivers and the sun
36 new creatures to tame, from the Gut Lamprey to the Ruinback.
Join now and dive through the portal!"""


def key():
    vals = {}
    with open(ENV) as f:
        for line in f:
            if "=" in line and not line.lstrip().startswith("#"):
                k, v = line.strip().split("=", 1)
                vals[k] = v.strip().strip("\"'")
    return vals.get("ROBLOX_EVENTS_KEY") or vals["ROBLOX_OPEN_CLOUD_KEY"]


def body():
    start = dt.datetime.now(dt.timezone.utc).replace(microsecond=0) + dt.timedelta(minutes=2)
    end = start + dt.timedelta(days=14)
    iso = lambda t: t.strftime("%Y-%m-%dT%H:%M:%S.000Z")
    return {
        "title": "The Second Dive opens",
        "subtitle": "5 new areas behind the Underworld's portal",
        "description": DESCRIPTION,
        "startTime": iso(start),
        "endTime": iso(end),
        "visibility": "public",
        "placeId": PLACE,
        "categories": [{"category": "newLocation", "rank": 0}, {"category": "newContent", "rank": 1}],
        "thumbnails": [{"mediaId": m, "rank": i} for i, m in enumerate(THUMBS)],
    }


def call(method, url, data=None):
    req = urllib.request.Request(url, method=method, headers={"x-api-key": key(), "Content-Type": "application/json"},
                                 data=None if data is None else json.dumps(data).encode())
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()


def main():
    base = f"https://apis.roblox.com/virtual-events/v3/universes/{UNIVERSE}/game-events"
    if "--dry" in sys.argv:
        print("POST", base)
        print(json.dumps(body(), indent=2, ensure_ascii=False))
        return 0
    if "--list" in sys.argv:
        code, text = call("GET", base)
        print(code, text)
        return 0 if code == 200 else 1
    code, text = call("POST", base, body())
    print(code, text)
    return 0 if code in (200, 201) else 1


if __name__ == "__main__":
    sys.exit(main())
