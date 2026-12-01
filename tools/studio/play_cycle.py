"""One Studio playtest around a check that has install | run | remove (NULLROOM playtest, 2026-12-01; Hugo's PC,
studio-runner). Installs in Edit, Plays, waits for the player, runs the check, stops, removes it, puts the mouse and the
camera back. Refuses if a playtest is already running.
    python tools/studio/play_cycle.py <check.py> [run args ...]        e.g. play_cycle.py tools/studio/pen_click_check.py
    PREP="<luau run in Edit before install>", WAIT=<seconds after the player is in> and VERBS="fuse,texts" (the check's
    verbs to run in turn in place of "run", for a check without one) as environment, optional.
The check's output goes to stdout; the exit code is the run's.
"""
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

RUN = str(Path.home() / "Projects/studio-runner/studio-run.mjs")
RESET = r'''
local UserInputService = game:GetService("UserInputService")
task.delay(0.2, function()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Fixed
	end
end)
task.wait(0.6)
return tostring(UserInputService.MouseBehavior) .. " " .. tostring(workspace.CurrentCamera.CameraType)
'''


def run(args, timeout=180):
    r = subprocess.run(["node", RUN, *args], capture_output=True, text=True, timeout=timeout)
    return (r.stdout + r.stderr).strip()


def edit(code):
    with tempfile.NamedTemporaryFile("w", suffix=".luau", delete=False, dir=os.environ.get("TMPDIR")) as f:
        f.write(code)
    try:
        return run([f.name])
    finally:
        os.unlink(f.name)


def playing():
    try:
        return json.loads(run(["status"]))["connected"]["server"]
    except (ValueError, KeyError):
        return -1


def check(script, *args, timeout=3000):
    r = subprocess.run([sys.executable, script, *args], text=True, timeout=timeout)
    return r.returncode


def main():
    script, rest = sys.argv[1], sys.argv[2:]
    if playing() != 0:
        raise SystemExit("a playtest is already running (or Studio isn't answering): not starting another")
    if os.environ.get("PREP"):
        print("prep:", edit(os.environ["PREP"]))
    check(script, "install")
    print(run(["play"]))
    end = time.time() + 90
    while playing() < 1 and time.time() < end:
        time.sleep(1)
    end = time.time() + 60
    while time.time() < end:
        got = run(["--ctx", "server", "--code",
                   "local p = game:GetService('Players'):GetPlayers()[1] return p and p.Character and 'in' or 'no'"])
        if "in" in got.split():
            break
        time.sleep(1)
    time.sleep(float(os.environ.get("WAIT", "6")))
    code = 1
    try:
        code = 0
        for verb in os.environ.get("VERBS", "run").split(","):
            print(f"--- {verb}", flush=True)
            code = max(code, check(script, *verb.split(), *rest))
    finally:
        print(run(["stop"]))
        end = time.time() + 30
        while playing() != 0 and time.time() < end:
            time.sleep(1)
        time.sleep(3)
        check(script, "remove")
        print("reset:", edit(RESET))
    print("exit", code)
    sys.exit(code)


if __name__ == "__main__":
    main()
