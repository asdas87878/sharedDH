"""mcp.py <id> <verb> [arg]: state | play | stop | reset | lua <file> [Client|Server|Edit] | capture <out.png>"""
import base64, json, os, queue, subprocess, sys, threading, time
ID, VERB = sys.argv[1], sys.argv[2]
proc = subprocess.Popen(["cmd.exe", "/c", os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat")], stdin=subprocess.PIPE,
                        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8", bufsize=1)
out = queue.Queue()
threading.Thread(target=lambda: [out.put(l) for l in proc.stdout], daemon=True).start()
n = [0]
def req(method, params, timeout=120):
    n[0] += 1
    proc.stdin.write(json.dumps({"jsonrpc": "2.0", "id": n[0], "method": method, "params": params}) + "\n"); proc.stdin.flush()
    end = time.time() + timeout
    while time.time() < end:
        try: m = json.loads(out.get(timeout=max(0.1, end - time.time())))
        except (queue.Empty, ValueError): continue
        if m.get("id") == n[0]: return m
    raise TimeoutError(method)
def call(tool, save=None, **args):
    args["studio_id"] = ID
    r = req("tools/call", {"name": tool, "arguments": args}); r = r.get("result") or r
    for c in r.get("content", []):
        if c.get("type") == "image" and save:
            open(save, "wb").write(base64.b64decode(c["data"])); return "saved " + save
    return "\n".join(c.get("text", "") for c in r.get("content", [])) or json.dumps(r)
req("initialize", {"protocolVersion": "2026-07-28", "capabilities": {}, "clientInfo": {"name": "c", "version": "1"}})
proc.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n"); proc.stdin.flush()
if VERB == "state": print(call("get_studio_state"))
elif VERB == "play":
    s = call("get_studio_state")
    if "Mode: Edit" not in s: sys.exit("not in Edit: " + s[:100])
    print(call("start_stop_play", is_start=True))
elif VERB == "stop": print(call("start_stop_play", is_start=False))
elif VERB == "reset":
    print(call("execute_luau", datamodel_type="Edit", code='task.delay(0.5,function() game:GetService("UserInputService").MouseBehavior=Enum.MouseBehavior.Default workspace.CurrentCamera.CameraType=Enum.CameraType.Fixed end) return "q"'))
    time.sleep(2)
    print(call("execute_luau", datamodel_type="Edit", code='return tostring(game:GetService("UserInputService").MouseBehavior).." "..tostring(workspace.CurrentCamera.CameraType)'))
elif VERB == "lua":
    print(call("execute_luau", code=open(sys.argv[3], encoding="utf-8").read(), datamodel_type=(sys.argv[4] if len(sys.argv) > 4 else "Client")))
elif VERB == "capture": print(call("screen_capture", save=sys.argv[3], capture_id="phone"))
elif VERB == "console":
    c = call("get_console_output"); print(c[-int(sys.argv[3]) if len(sys.argv) > 3 else -3000:])
proc.kill()
