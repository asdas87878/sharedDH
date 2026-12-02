"""Text outline audit: plays, walks every label in the client's PlayerGui and lists what makes outlines go wrong.
usage: outline_check.py <studio id> [bench] [keep]
  (none)  play, audit, stop, reset mouse and camera. Refuses unless Studio is in Edit.
  bench   also builds a test card (half-see-through letters, a UIScale, a CanvasGroup's edge) and saves one capture
          to work/outline/bench.png, to settle what the docs leave unsaid.
  keep    leave Play running (for a look by hand); nothing is reset.
Flags per label (only real UIStrokes on TextLabel/TextButton/TextBox count as outlines):
  TWO      more than one UIStroke at the same ZIndex (which draws on top is undefined)
  LEGACY   the old TextStroke on as well as a UIStroke
  SCALED   TextScaled with a fixed-pixel stroke (the outline does not shrink with the letters)
  RICH     RichText with a font size tag (one outline thickness over two letter sizes)
  FADE     the outline more solid than its letters (a dark ring round faint letters; a fainter glow is fine)
  CUT      the outline reaches past a ClipsDescendants frame or a CanvasGroup it sits in (visible labels only)
"""
import base64, json, os, queue, subprocess, sys, threading, time

ID = sys.argv[1]
BENCH = "bench" in sys.argv[2:]
KEEP = "keep" in sys.argv[2:]
os.makedirs("work/outline", exist_ok=True)
proc = subprocess.Popen(["cmd.exe", "/c", os.path.expandvars(r"%LOCALAPPDATA%\Roblox\mcp.bat")], stdin=subprocess.PIPE,
                        stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf-8", bufsize=1)
out = queue.Queue()
threading.Thread(target=lambda: [out.put(l) for l in proc.stdout], daemon=True).start()
n = [0]


def req(method, params, timeout=90):
    n[0] += 1
    proc.stdin.write(json.dumps({"jsonrpc": "2.0", "id": n[0], "method": method, "params": params}) + "\n")
    proc.stdin.flush()
    end = time.time() + timeout
    while time.time() < end:
        try:
            m = json.loads(out.get(timeout=max(0.1, end - time.time())))
        except (queue.Empty, ValueError):
            continue
        if m.get("id") == n[0]:
            return m
    raise TimeoutError(method)


def call(tool, **args):
    args["studio_id"] = ID
    m = req("tools/call", {"name": tool, "arguments": args})
    r = m.get("result") or m
    for c in r.get("content", []):
        if c.get("type") == "image":
            open("work/outline/bench.png", "wb").write(base64.b64decode(c["data"]))
            return "image saved: work/outline/bench.png"
    return "\n".join(c.get("text", "") for c in r.get("content", [])) or json.dumps(r)


def lua(code, dm="Client"):
    return call("execute_luau", code=code, datamodel_type=dm)


AUDIT = r'''
local gui = game.Players.LocalPlayer.PlayerGui
local found, counts, total = {}, {}, 0
local function path(o)
	local bits = {}
	while o and o ~= gui do table.insert(bits, 1, o.Name) o = o.Parent end
	return table.concat(bits, ".")
end
local function shown(o)
	while o and o ~= gui do
		if o:IsA("GuiObject") and not o.Visible then return false end
		if o:IsA("LayerCollector") and not o.Enabled then return false end
		o = o.Parent
	end
	return true
end
local function flag(kind, o, note)
	counts[kind] = (counts[kind] or 0) + 1
	if counts[kind] <= 12 then table.insert(found, kind .. "  " .. path(o) .. "  " .. note) end
end
for _, o in gui:GetDescendants() do
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		local strokes = {}
		for _, c in o:GetChildren() do
			if c:IsA("UIStroke") and c.Enabled and c.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then table.insert(strokes, c) end
		end
		if #strokes > 0 then
			total += 1
			local s = strokes[1]
			local z = {}
			for _, t in strokes do
				local ok, zi = pcall(function() return t.ZIndex end)
				zi = if ok then zi else 0
				if z[zi] then flag("TWO", o, #strokes .. " strokes at ZIndex " .. tostring(zi)) end
				z[zi] = true
			end
			if o.TextStrokeTransparency < 1 then flag("LEGACY", o, string.format("TextStroke %.2f", o.TextStrokeTransparency)) end
			if o.TextScaled then
				local ok, mode = pcall(function() return s.StrokeSizingMode end)
				if not ok or mode ~= Enum.StrokeSizingMode.ScaledSize then
					flag("SCALED", o, string.format("stroke %.1f px, letters %d px high (box %dx%d)", s.Thickness, o.TextBounds.Y, o.AbsoluteSize.X, o.AbsoluteSize.Y))
				end
			end
			if o.RichText and string.find(o.Text, "<font[^>]-size") then flag("RICH", o, string.format("stroke %.1f px, TextSize %d", s.Thickness, o.TextSize)) end
			if o.TextTransparency < 1 and s.Transparency < o.TextTransparency - 0.05 then
				flag("FADE", o, string.format("letters %.2f, outline %.2f", o.TextTransparency, s.Transparency))
			end
			if shown(o) and o.Text ~= "" and o.TextTransparency < 1 then
				local p = o.Parent
				local pad = s.Thickness
				local lo, hi = o.AbsolutePosition, o.AbsolutePosition + o.AbsoluteSize
				local bounds = o.TextBounds
				-- where the letters themselves sit inside the box
				local x0 = lo.X + (if o.TextXAlignment == Enum.TextXAlignment.Left then 0 elseif o.TextXAlignment == Enum.TextXAlignment.Right then o.AbsoluteSize.X - bounds.X else (o.AbsoluteSize.X - bounds.X) / 2)
				local y0 = lo.Y + (if o.TextYAlignment == Enum.TextYAlignment.Top then 0 elseif o.TextYAlignment == Enum.TextYAlignment.Bottom then o.AbsoluteSize.Y - bounds.Y else (o.AbsoluteSize.Y - bounds.Y) / 2)
				local ink0, ink1 = Vector2.new(x0 - pad, y0 - pad), Vector2.new(x0 + bounds.X + pad, y0 + bounds.Y + pad)
				while p and p ~= gui and not p:IsA("LayerCollector") do
					if p:IsA("GuiObject") and (p.ClipsDescendants or p:IsA("CanvasGroup")) and p.Rotation == 0 then
						local a, b = p.AbsolutePosition, p.AbsolutePosition + p.AbsoluteSize
						local over = math.max(a.X - ink0.X, a.Y - ink0.Y, ink1.X - b.X, ink1.Y - b.Y)
						-- only a sliver cut off (a word cut on purpose shows far more than its outline past the edge)
						if over > 0.5 and over <= pad + 1 then
							flag("CUT", o, string.format("%.1f px past %s %s", over, p.ClassName, p.Name))
						end
						break
					end
					p = p.Parent
				end
			end
		end
	end
end
local keys = {}
for k, v in counts do table.insert(keys, k .. "=" .. v) end
table.sort(keys)
return "outlined labels: " .. total .. "   flags: " .. (if #keys > 0 then table.concat(keys, " ") else "none") .. "\n" .. table.concat(found, "\n")
'''

BENCH_BUILD = r'''
local pg = game.Players.LocalPlayer.PlayerGui
local old = pg:FindFirstChild("OutlineBench") if old then old:Destroy() end
local sg = Instance.new("ScreenGui") sg.Name = "OutlineBench" sg.DisplayOrder = 1000 sg.IgnoreGuiInset = true sg.Parent = pg
local back = Instance.new("Frame") back.Size = UDim2.fromOffset(760, 300) back.Position = UDim2.fromOffset(40, 120)
back.BackgroundColor3 = Color3.fromRGB(40, 110, 170) back.Parent = sg
local function word(parent, text, x, y, size, thick)
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Font = Enum.Font.LuckiestGuy l.TextSize = size
	l.TextColor3 = Color3.new(1, 1, 1) l.Text = text l.Size = UDim2.fromOffset(170, size + 6) l.Position = UDim2.fromOffset(x, y)
	local s = Instance.new("UIStroke") s.Thickness = thick s.Color = Color3.fromRGB(10, 12, 22) s.LineJoinMode = Enum.LineJoinMode.Round s.Parent = l
	l.Parent = parent return l, s
end
-- 1: letters 0.55 over a solid outline, then both 0.55
local a = word(back, "HOP", 10, 20, 40, 3) a.TextTransparency = 0.55
local b, bs = word(back, "HOP", 190, 20, 40, 3) b.TextTransparency = 0.55 bs.Transparency = 0.55
word(back, "HOP", 370, 20, 40, 3)
-- 2: the same word under a UIScale of 0.4 and of 1 (does the outline shrink?)
local holder = Instance.new("Frame") holder.BackgroundTransparency = 1 holder.Size = UDim2.fromOffset(170, 60) holder.Position = UDim2.fromOffset(10, 110) holder.Parent = back
word(holder, "SCALE", 0, 0, 40, 4) local sc = Instance.new("UIScale") sc.Scale = 0.4 sc.Parent = holder
word(back, "SCALE", 190, 110, 16, 4)
-- 3: a word touching a CanvasGroup's edge, and one touching a ClipsDescendants frame's edge
local cg = Instance.new("CanvasGroup") cg.BackgroundTransparency = 1 cg.Size = UDim2.fromOffset(170, 46) cg.Position = UDim2.fromOffset(10, 200) cg.Parent = back
local c1 = word(cg, "EDGE", 0, 0, 40, 4) c1.Size = UDim2.fromOffset(170, 46) c1.TextXAlignment = Enum.TextXAlignment.Left
local clip = Instance.new("Frame") clip.BackgroundTransparency = 1 clip.ClipsDescendants = true clip.Size = UDim2.fromOffset(170, 46) clip.Position = UDim2.fromOffset(190, 200) clip.Parent = back
local c2 = word(clip, "EDGE", 0, 0, 40, 4) c2.Size = UDim2.fromOffset(170, 46) c2.TextXAlignment = Enum.TextXAlignment.Left
word(back, "EDGE", 380, 200, 40, 4).TextXAlignment = Enum.TextXAlignment.Left
return "bench up"
'''

RESET = r'''
task.delay(0.5, function()
	game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
end)
return "reset queued"
'''
READBACK = 'return tostring(game:GetService("UserInputService").MouseBehavior) .. " " .. tostring(workspace.CurrentCamera.CameraType)'

req("initialize", {"protocolVersion": "2026-07-28", "capabilities": {}, "clientInfo": {"name": "c", "version": "1"}})
proc.stdin.write(json.dumps({"jsonrpc": "2.0", "method": "notifications/initialized"}) + "\n")
proc.stdin.flush()
state = call("get_studio_state")
if "Mode: Edit" not in state:
    sys.exit("not in Edit (never stop a Play you did not start): " + state[:120])
print(call("start_stop_play", is_start=True))
time.sleep(12)
report = lua(AUDIT)
print(report)
c = call("get_console_output")
bad = [l for l in c.splitlines() if "error" in l.lower() or "Stack" in l]
print("console errors:", "\n".join(bad)[:1500] if bad else "none")
open("work/outline/audit.txt", "w", encoding="utf-8").write(report)
if BENCH:
    print(lua(BENCH_BUILD))
    time.sleep(2)
    print(call("screen_capture", capture_id="outlinebench"))
if not KEEP:
    print(call("start_stop_play", is_start=False))
    time.sleep(4)
    print(lua(RESET, dm="Edit"))
    time.sleep(2)
    print(lua(READBACK, dm="Edit"))
proc.kill()
