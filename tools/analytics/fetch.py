"""Fetch Ride a Fish's analytics from Roblox Open Cloud into tools/analytics/out/ (gitignored).

    python tools/analytics/fetch.py            # everything the key allows
    python tools/analytics/fetch.py --days 14  # a shorter window

The key: an Open Cloud API key with `universe.analytics:read` (system `universe-analytics`), restricted to
Ride a Fish, made by the game's owner. It is read from the env var RIDEAFISH_ANALYTICS_KEY, or else from
~/.config/ride-a-fish/analytics-key (one line). It never goes in the repo and is never printed.
Without a key the script still writes every file: the public player count and visits, and "no data yet"
everywhere else. Nothing here is ever made up.

Each output file is {"rows": [...], "meta": [...]} for the viewer's datasets. How it all fits:
docs/design/analytics.md.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

UNIVERSE = os.environ.get("RIDEAFISH_UNIVERSE_ID", "10778557502")
KEY_FILE = Path.home() / ".config/ride-a-fish/analytics-key"
OUT = Path(__file__).resolve().parent / "out"
QUERY = "https://apis.roblox.com/analytics-query-api/"
BENCH = "https://apis.roblox.com/analytics-benchmark/v1/universes/{u}/benchmarks"
PUBLIC = "https://games.roblox.com/v1/games?universeIds={u}"
GAP = 2.1  # seconds between query posts: the limit is 30 a minute
AGENT = "ride-a-fish-analytics/1"

# The daily numbers that decide a Roblox game's fate. (column, metric, breakdown)
DAILY = [
    ("dau", "DailyActiveUsers", None),
    ("newUsers", "DailyActiveUsers", "IsNewUser"),
    ("visits", "Visits", None),
    ("sessionMin", "AverageSessionLengthMinutes", None),
    ("playMinPerDau", "AveragePlayTimeMinutesPerDAU", None),
    ("d1", "ForwardD1Retention", None),
    ("d7", "ForwardD7Retention", None),
    ("peakCcu", "PeakConcurrentPlayers", None),
    ("robux", "DailyRevenue", None),
    ("arpdau", "AverageRevenuePerUser", None),
    ("payers", "PayingUsers", None),
    ("payerRate", "PayingUsersCVR", None),
]
# Benchmarks shown beside our own numbers (what good looks like, live from Roblox).
BENCHMARKED = ["ForwardD1Retention", "ForwardD7Retention", "AverageSessionLengthMinutes", "PayingUsersCVR", "AverageRevenuePerUser"]
# Custom events the game sends (src/server/Services/Analytics.luau) and the field each is split by.
EVENTS = ["DeepestLand", "Fail", "ShopOpened", "Sold", "Bought"]


class NoKey(Exception):
    pass


def api_key() -> str | None:
    key = os.environ.get("RIDEAFISH_ANALYTICS_KEY", "").strip()
    if not key and KEY_FILE.is_file():
        key = KEY_FILE.read_text(encoding="ascii", errors="ignore").strip()
    if key and ("\n" in key or " " in key or len(key) > 8192):
        sys.exit("The analytics key file must hold one key on one line.")
    return key or None


def iso(d: datetime) -> str:
    return d.strftime("%Y-%m-%dT%H:%M:%SZ")


def request(url: str, key: str | None, body: dict | None = None) -> tuple[int, dict]:
    data = json.dumps(body).encode() if body is not None else None
    headers = {"Content-Type": "application/json", "User-Agent": AGENT}
    if key:
        headers["x-api-key"] = key
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if body is not None else "GET")
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            return e.code, json.loads(e.read() or b"{}")
        except ValueError:
            return e.code, {}


class Client:
    def __init__(self, key: str):
        self.key = key
        self.last = 0.0
        self.errors: list[str] = []
        self.worked = False  # a 401 before any success means the key itself is bad; after one, only that endpoint refused

    def post(self, url: str, body: dict, what: str) -> dict | None:
        wait = self.last + GAP - time.monotonic()
        if wait > 0:
            time.sleep(wait)
        for attempt in range(4):
            self.last = time.monotonic()
            status, out = request(url, self.key, body)
            if status in (500, 503) and attempt < 3:
                time.sleep(3 * (attempt + 1))
                continue
            break
        if status == 401 and not self.worked:
            raise NoKey("the key was refused (401): wrong, revoked, expired, or not allowed on this game")
        polls = 0
        while status in (200, 202) and out.get("done") is False and out.get("path") and polls < 40:
            time.sleep(1.5)
            status, out = request(QUERY + out["path"], self.key)
            polls += 1
        err = out.get("error")
        if status not in (200, 202) or err:
            msg = err.get("message") if isinstance(err, dict) else (err or "")
            self.errors.append(f"{what}: HTTP {status} {msg}".strip())
            return None
        self.worked = True
        return out

    def metric(self, metric: str, start: datetime, end: datetime, granularity="OneDay", breakdown=None, filters=None):
        body = {"metric": metric, "granularity": granularity, "startTime": iso(start), "endTime": iso(end)}
        if breakdown:
            body["breakdown"] = breakdown
        if filters:
            body["filter"] = [{"dimension": d, "values": v, "operation": "In"} for d, v in filters.items()]
        out = self.post(f"{QUERY}v1/universes/{UNIVERSE}/metrics", body, metric)
        return (out or {}).get("response", {}).get("values") if out else None

    def dimension(self, metric: str, dim: str, start: datetime, end: datetime) -> list[str] | None:
        body = {"metric": metric, "dimensions": [dim], "startTime": iso(start), "endTime": iso(end)}
        out = self.post(f"{QUERY}v1/universes/{UNIVERSE}/dimension-values", body, f"{dim} values")
        if not out:
            return None
        for entry in out.get("response", {}).get("values", []):
            if entry.get("dimension") == dim:
                return [v.get("value") for v in entry.get("values", []) if v.get("value") is not None]
        return []

    def benchmark(self, metric: str, start: datetime, end: datetime) -> dict | None:
        body = {"metric": metric, "startTime": iso(start), "endTime": iso(end)}
        return self.post(BENCH.format(u=UNIVERSE), body, f"benchmark {metric}")


def label(series: dict, dim: str, display: bool = False) -> str | None:
    for b in series.get("breakdowns") or series.get("breakdownValue") or []:
        if b.get("dimension") == dim:
            return str(b.get("displayValue") or b.get("value")) if display else str(b.get("value"))
    return None


def is_new(value: str | None) -> bool:
    # IsNewUser's raw values are not in the docs; accept the likely spellings of "new".
    return str(value).strip().lower() in ("true", "1", "yes", "new", "newuser", "new user")


def write(name: str, rows: list[dict], meta: list[dict]) -> None:
    OUT.mkdir(exist_ok=True)
    (OUT / f"{name}.json").write_text(json.dumps({"rows": rows, "meta": meta}, indent=1), encoding="utf-8")


def public_stats() -> dict:
    """Keyless: the game page's own numbers (players now, total visits, favourites)."""
    status, out = request(PUBLIC.format(u=UNIVERSE), None)
    game = (out.get("data") or [{}])[0] if status == 200 else {}
    return {
        "playingNow": game.get("playing"),
        "visitsAllTime": game.get("visits"),
        "favorites": game.get("favoritedCount"),
        "publicNote": None if game else f"public game page did not answer (HTTP {status})",
    }


def fetch_all(c: Client, days: int, now: datetime) -> dict[str, tuple[list, list]]:
    today = now.replace(hour=0, minute=0, second=0, microsecond=0)
    start = today - timedelta(days=days)
    files: dict[str, tuple[list, list]] = {}

    # Daily table: one row a day, one column a metric.
    byday: dict[str, dict] = {}
    for col, metric, breakdown in DAILY:
        span_start = max(start, today - timedelta(days=27)) if metric == "PeakConcurrentPlayers" else start
        values = c.metric(metric, span_start, today, breakdown=[breakdown] if breakdown else None)
        for series in values or []:
            if breakdown and not is_new(label(series, breakdown)):
                continue
            for p in series.get("dataPoints", []):
                row = byday.setdefault(p["time"][:10], {"date": p["time"][:10]})
                row[col] = p.get("value")
    files["daily"] = (sorted(byday.values(), key=lambda r: r["date"]), [{"label": "Window", "value": f"{iso(start)[:10]} to {iso(today)[:10]} (UTC days)"}])

    # The onboarding funnel (LessonService's nine steps, sent through LogOnboardingFunnelStepEvent).
    look = today - timedelta(days=90)
    names = c.dimension("FunnelUserTotalCount", "FunnelName", look, today) or []
    onboarding = next((n for n in names if "onboard" in n.lower()), names[0] if names else None)
    rows: list[dict] = []
    if onboarding:
        f = {"FunnelName": [onboarding]}
        steps: dict[str, dict] = {}
        for col, metric in (("users", "FunnelUserTotalCount"), ("stepRate", "FunnelUserStepCompletionRate"), ("churn", "FunnelUserChurnRate"), ("overall", "FunnelUserOverallCompletionRate")):
            for series in c.metric(metric, start, today, "None", ["FunnelStep"], f) or []:
                step = label(series, "FunnelStep")
                if step is None:
                    continue
                points = series.get("dataPoints") or [{}]
                row = steps.setdefault(step, {"step": step, "name": label(series, "FunnelStep", display=True)})
                row[col] = points[0].get("value")
        rows = sorted(steps.values(), key=lambda r: (len(r["step"]), r["step"]))
    files["funnel"] = (rows, [{"label": "Funnel", "value": onboarding or "none found"}, {"label": "Funnels seen", "value": ", ".join(names) or "none"}])

    # The economy: coins and Oxygen, where they come from and go, over the window.
    # (CurrencyType is filter-only for these metrics: one query per currency, its names from dimension-values)
    econ: dict[tuple, dict] = {}
    currencies = c.dimension("EconomyTransactionAmount", "CurrencyType", start, today) or ["Coins", "Oxygen"]
    for currency in currencies:
        for col, metric in (("amount", "EconomyTransactionAmount"), ("count", "EconomyTransactionCount")):
            rows_ = c.metric(metric, start, today, "None", ["FlowType", "TransactionType"], {"CurrencyType": [currency]})
            for series in rows_ or []:
                k = (currency, label(series, "FlowType"), label(series, "TransactionType"))
                points = series.get("dataPoints") or [{}]
                econ.setdefault(k, {"currency": k[0], "flow": k[1], "type": k[2]})[col] = points[0].get("value")
    files["economy"] = (sorted(econ.values(), key=lambda r: (str(r["currency"]), str(r["flow"]), -(r.get("amount") or 0))), [])

    # Custom events: how deep players get, where they fail, the shop, first sale and first purchase.
    # (CustomEventName is filter-only: one query per event, and only the events Roblox has seen)
    ev: dict[tuple, dict] = {}
    seen = c.dimension("CustomEventCount", "CustomEventName", start, today)
    names = [n for n in EVENTS if seen is None or n in seen]
    for name in names:
        for col, metric in (("count", "CustomEventCount"), ("users", "CustomEventCountUser")):
            rows_ = c.metric(metric, start, today, "None", ["CustomField1", "IsNewUser"], {"CustomEventName": [name]})
            for series in rows_ or []:
                k = (name, label(series, "CustomField1"), label(series, "IsNewUser"))
                points = series.get("dataPoints") or [{}]
                ev.setdefault(k, {"event": k[0], "field": k[1], "newUser": k[2]})[col] = points[0].get("value")
    files["events"] = (sorted(ev.values(), key=lambda r: (str(r["event"]), str(r["field"]))), [])

    # Benchmarks: Roblox's own comparison group for each metric, the median of the window's days.
    bench: list[dict] = []
    for metric in BENCHMARKED:
        out = c.benchmark(metric, start, today - timedelta(days=1))
        for series in (out or {}).get("result", {}).get("values", []):
            pts = [p.get("value") for p in series.get("dataPoints", []) if p.get("value") is not None]
            if not pts:
                continue
            kind = ((series.get("dataPoints") or [{}])[-1].get("metadata") or {}).get("benchmarkType", "")
            bench.append({"metric": metric, "percentile": label(series, "Percentile"), "value": sorted(pts)[len(pts) // 2], "type": kind.replace("BENCHMARK_TYPE_", "").lower(), "days": len(pts)})
    files["benchmarks"] = (bench, [{"label": "Source", "value": "Roblox Benchmarks API (Experimental), median of daily values"}])
    return files


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--days", type=int, default=30)
    args = ap.parse_args()
    now = datetime.now(timezone.utc)
    key = api_key()
    status = {"fetchedAt": iso(now), "universeId": UNIVERSE, "connected": False, "note": "", "errors": ""}
    status.update(public_stats())
    empty = ["daily", "funnel", "economy", "events", "benchmarks"]
    files: dict[str, tuple[list, list]] = {}
    if not key:
        status["note"] = "No data yet: no analytics key on this PC (docs/design/analytics.md says how to get one)."
    else:
        c = Client(key)
        try:
            files = fetch_all(c, args.days, now)
            status["connected"] = True
            status["note"] = "" if any(rows for rows, _ in files.values()) else "Connected, but Roblox has no data for this window yet."
        except NoKey as e:
            status["note"] = f"No data yet: {e}."
        status["errors"] = "; ".join(c.errors)
    for name in empty:
        rows, meta = files.get(name, ([], []))
        write(name, rows, meta + ([] if rows else [{"label": "State", "value": "no data yet"}]))
    write("status", [status], [])
    print(json.dumps({k: v for k, v in status.items() if k != "errors"}, indent=1))
    for name in empty:
        print(f"{name}: {len(files.get(name, ([], []))[0])} rows")
    if status["errors"]:
        print("errors:", status["errors"])


if __name__ == "__main__":
    main()
