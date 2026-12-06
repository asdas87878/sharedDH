--!strict
-- Moves the portal test built by tools/map/portal_options.luau (NULLROOM p1, 2026-12-06; docs/design/portal.md).
--   node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_animate.luau T=2.5          (set the clock: one frame)
--   node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_animate.luau DURATION=20   (run on the real clock)
-- The builder leaves every moving piece in a group (a Model) that says how it moves:
--   Spin  every part turns about the group's pivot (its LookVector: the portal's axis), Rate radians a second
--   Sway  every part drifts round where it sits by its own Amp, at its own Phase (the kelp)
--   Run   trail heads ride a spiral from the mouth (R0) to the ring (R1, Depth in), one lap per Rate seconds
--   Pulse (or a group with PulseA/PulseB) its glowing parts breathe between the two colours
-- It is the same work a client script would do in the game: anchored parts, one BulkMoveTo a frame, nothing on the
-- server, and nothing at all while the camera is further than NEAR (then the portal is taken out of the world).
local T = -1
local DURATION = 0
local NEAR = 1400
local PREROLL = 0 -- with T: run the last this many seconds up to T on the real clock

local Workspace = game:GetService("Workspace")
local folder = Workspace:FindFirstChild("PortalTest")
assert(folder, "no Workspace.PortalTest: build one with tools/map/portal_options.luau")
local root: Model? = nil
for _, c in folder:GetChildren() do
	if c:IsA("Model") and string.sub(c.Name, 1, 6) == "Portal" then
		root = c
	end
end
assert(root, "no portal in Workspace.PortalTest")

type Mover = { part: BasePart, rel: CFrame, amp: number, phase: number }
type Group = { kind: string, pivot: CFrame, rate: number, parts: { Mover }, model: Model }
local groups: { Group } = {}
local pulses: { { part: BasePart, a: Color3, b: Color3, swap: boolean } } = {}
for _, m in root:GetChildren() do
	local kind = m:GetAttribute("Kind")
	-- (a model that only breathes, Kind "Pulse", has no pivot: its glow is done below)
	if m:IsA("Model") and typeof(kind) == "string" and typeof(m:GetAttribute("Pivot")) == "CFrame" then
		local g: Group = {
			kind = kind,
			pivot = m:GetAttribute("Pivot") :: CFrame,
			rate = m:GetAttribute("Rate") :: number,
			parts = {},
			model = m,
		}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local rel = p:GetAttribute("Rel")
				table.insert(g.parts, {
					part = p,
					rel = if typeof(rel) == "CFrame" then rel else g.pivot:ToObjectSpace(p.CFrame),
					amp = (p:GetAttribute("Amp") :: number?) or 0,
					phase = (p:GetAttribute("Phase") :: number?) or (p:GetAttribute("A0") :: number?) or 0,
				})
			end
		end
		table.insert(groups, g)
	end
	local a, b = m:GetAttribute("PulseA"), m:GetAttribute("PulseB")
	if typeof(a) == "Color3" and typeof(b) == "Color3" then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
				local base = p:GetAttribute("Colour0")
				if typeof(base) ~= "Color3" then
					base = p.Color
					p:SetAttribute("Colour0", base)
				end
				local swap = (base :: Color3):ToHex() == b:ToHex()
				table.insert(pulses, { part = p, a = a, b = b, swap = swap })
			end
		end
	end
end

local function pose(t: number)
	local parts, cfs = {}, {}
	for _, g in groups do
		if g.kind == "Spin" then
			local turn = g.pivot * CFrame.Angles(0, 0, -g.rate * t)
			for _, mv in g.parts do
				table.insert(parts, mv.part)
				table.insert(cfs, turn * mv.rel)
			end
		elseif g.kind == "Sway" then
			for _, mv in g.parts do
				local w = t * g.rate * 2 + mv.phase
				local off = Vector3.new(math.sin(w) * mv.amp, math.cos(w * 0.8) * mv.amp * 0.6, 0)
				table.insert(parts, mv.part)
				table.insert(cfs, g.pivot * CFrame.new(off) * CFrame.Angles(0, 0, 0.03 * math.sin(t * 0.7)) * mv.rel)
			end
		elseif g.kind == "Run" then
			local depth = g.model:GetAttribute("Depth") :: number
			local r0, r1 = g.model:GetAttribute("R0") :: number, g.model:GetAttribute("R1") :: number
			for _, mv in g.parts do
				local p = mv.part
				local u = (t / g.rate + ((p:GetAttribute("Phase") :: number?) or 0)) % 1
				local last = p:GetAttribute("U")
				if typeof(last) == "number" and u < last then -- (back to the mouth: no streak across the tunnel)
					for _, tr in p:GetChildren() do
						if tr:IsA("Trail") then
							tr:Clear()
						end
					end
				end
				p:SetAttribute("U", u)
				local e = 1 - (1 - u) ^ 1.6
				local r = r0 + (r1 - r0) * e
				local a = mv.phase + 2.6 * u
				table.insert(parts, p)
				table.insert(cfs, g.pivot * CFrame.new(math.cos(a) * r, math.sin(a) * r, -depth * u))
			end
		end
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local s = 0.5 + 0.5 * math.sin(t * 2 * math.pi * 0.6)
	for _, pl in pulses do
		local from, to = if pl.swap then pl.b else pl.a, if pl.swap then pl.a else pl.b
		pl.part.Color = from:Lerp(to, s)
	end
end

if T >= 0 then
	-- (a short run up to T on the real clock first, so trails and anything else that draws from its own past show)
	if PREROLL > 0 then -- (from wherever the last frame left them: no streak across)
		pose(T - PREROLL)
		for _, d in root:GetDescendants() do
			if d:IsA("Trail") then
				d:Clear()
			end
		end
	end
	local start = os.clock()
	while PREROLL > 0 and os.clock() - start < PREROLL do
		pose(T - PREROLL + (os.clock() - start))
		task.wait()
	end
	pose(T)
	return string.format("posed %s at t %.2f", root.Name, T)
end
-- the real clock, with the near rule
local centre = (root:GetAttribute("Centre") :: CFrame).Position
local start = os.clock()
local frames, hidden = 0, 0
while os.clock() - start < DURATION do
	local far = (Workspace.CurrentCamera.CFrame.Position - centre).Magnitude > NEAR
	if far then
		if root.Parent then
			root.Parent = nil
		end
		hidden += 1
	else
		if not root.Parent then
			root.Parent = folder
		end
		pose(os.clock() - start)
	end
	frames += 1
	task.wait()
end
root.Parent = folder
return string.format(
	"ran %s for %.0f s: %d frames, %d hidden (camera further than %d)",
	root.Name,
	DURATION,
	frames,
	hidden,
	NEAR
)
