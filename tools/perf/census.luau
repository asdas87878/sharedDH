--!nocheck
-- Ride a Fish perf census: counts what costs CPU, GPU and memory in a place, in one pass, and returns it as JSON.
-- Runs anywhere a script can (Edit through studio-runner, a playtest's server with --ctx server, or required by the
-- client probe in bench.luau). Touches nothing.
--   node ~/Projects/studio-runner/studio-run.mjs tools/perf/census.luau [ROOT='"Workspace"'] [DEPTH=2]
-- ROOT: "Workspace" (the world) or "Game" (everything that replicates as well: ReplicatedStorage, Lighting...).
-- DEPTH: how many levels under workspace to group the numbers by (2 = workspace.X.Y).
local ROOT = "Workspace"
local DEPTH = 2
local HttpService = game:GetService("HttpService")

local function groupOf(inst: Instance): string
	local chain = {}
	local p = inst
	while p and p ~= workspace and p ~= game do
		table.insert(chain, 1, p.Name)
		p = p.Parent
	end
	if p ~= workspace then
		local top = inst
		while top.Parent and top.Parent ~= game do
			top = top.Parent
		end
		return top.ClassName
	end
	local out = {}
	for i = 1, math.min(DEPTH, #chain - 1) do
		table.insert(out, chain[i])
	end
	return if #out > 0 then table.concat(out, ".") else "(workspace)"
end

local total = {
	instances = 0,
	baseParts = 0,
	meshParts = 0,
	parts = 0,
	unions = 0,
	anchored = 0,
	unanchored = 0,
	canCollide = 0,
	canTouch = 0,
	canQuery = 0,
	castShadow = 0,
	transparentPartial = 0, -- 0 < Transparency < 1: drawn in the blended pass, sorted, overdraw
	invisible = 0,
	neon = 0,
	neonArea = 0, -- total surface of Neon parts, studs^2
	glass = 0,
	forcefield = 0,
	reflective = 0,
	pointLights = 0,
	spotLights = 0,
	surfaceLights = 0,
	lightsEnabled = 0,
	lightsShadows = 0,
	lightRangeSum = 0,
	particleEmitters = 0,
	particleEnabled = 0,
	particleRateSum = 0, -- enabled emitters only, particles per second
	particleLiveEstimate = 0, -- rate x mean lifetime, enabled emitters
	particleLightEmissive = 0,
	beams = 0,
	trails = 0,
	trailsEnabled = 0,
	highlights = 0,
	fire = 0,
	smoke = 0,
	sparkles = 0,
	decals = 0,
	textures = 0,
	surfaceAppearances = 0,
	surfaceGuis = 0,
	billboardGuis = 0,
	scripts = 0,
	localScripts = 0,
	moduleScripts = 0,
	welds = 0,
	motor6ds = 0,
	constraints = 0,
	attachments = 0,
	models = 0,
	sounds = 0,
	soundsPlaying = 0,
}
local groups = {}
local function g(name)
	local t = groups[name]
	if not t then
		t = {
			instances = 0,
			parts = 0,
			unanchored = 0,
			collideDecor = 0,
			neon = 0,
			neonArea = 0,
			lights = 0,
			emitters = 0,
			rate = 0,
			beams = 0,
			trails = 0,
			transparent = 0,
			shadows = 0,
			highlights = 0,
			guis = 0,
		}
		groups[name] = t
	end
	return t
end

local root = if ROOT == "Game" then game else workspace
local list = root:GetDescendants()
for i, d in list do
	if i % 20000 == 0 then
		task.wait()
	end
	total.instances += 1
	local grp = g(groupOf(d))
	grp.instances += 1
	if d:IsA("BasePart") then
		total.baseParts += 1
		grp.parts += 1
		if d:IsA("MeshPart") then
			total.meshParts += 1
		elseif d:IsA("UnionOperation") then
			total.unions += 1
		else
			total.parts += 1
		end
		if d.Anchored then
			total.anchored += 1
		else
			total.unanchored += 1
			grp.unanchored += 1
		end
		if d.CanCollide then
			total.canCollide += 1
			if d.Transparency >= 1 or d.Material == Enum.Material.Neon then
				grp.collideDecor += 1
			end
		end
		if d.CanTouch then
			total.canTouch += 1
		end
		if d.CanQuery then
			total.canQuery += 1
		end
		if d.CastShadow and d.Transparency < 1 then
			total.castShadow += 1
			grp.shadows += 1
		end
		if d.Transparency >= 1 then
			total.invisible += 1
		elseif d.Transparency > 0 then
			total.transparentPartial += 1
			grp.transparent += 1
		end
		local m = d.Material
		if m == Enum.Material.Neon and d.Transparency < 1 then
			local s = d.Size
			local area = 2 * (s.X * s.Y + s.Y * s.Z + s.X * s.Z)
			total.neon += 1
			total.neonArea += area
			grp.neon += 1
			grp.neonArea += area
		elseif m == Enum.Material.Glass then
			total.glass += 1
		elseif m == Enum.Material.ForceField then
			total.forcefield += 1
		end
		if d.Reflectance > 0 then
			total.reflective += 1
		end
	elseif d:IsA("Light") then
		if d:IsA("PointLight") then
			total.pointLights += 1
		elseif d:IsA("SpotLight") then
			total.spotLights += 1
		else
			total.surfaceLights += 1
		end
		if d.Enabled then
			total.lightsEnabled += 1
			total.lightRangeSum += d.Range
			if d.Shadows then
				total.lightsShadows += 1
			end
		end
		grp.lights += 1
	elseif d:IsA("ParticleEmitter") then
		total.particleEmitters += 1
		grp.emitters += 1
		if d.Enabled then
			total.particleEnabled += 1
			total.particleRateSum += d.Rate
			grp.rate += d.Rate
			total.particleLiveEstimate += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
			if d.LightEmission > 0 then
				total.particleLightEmissive += 1
			end
		end
	elseif d:IsA("Beam") then
		total.beams += 1
		grp.beams += 1
	elseif d:IsA("Trail") then
		total.trails += 1
		grp.trails += 1
		if d.Enabled then
			total.trailsEnabled += 1
		end
	elseif d:IsA("Highlight") then
		total.highlights += 1
		grp.highlights += 1
	elseif d:IsA("Fire") then
		total.fire += 1
	elseif d:IsA("Smoke") then
		total.smoke += 1
	elseif d:IsA("Sparkles") then
		total.sparkles += 1
	elseif d:IsA("Decal") then
		if d:IsA("Texture") then
			total.textures += 1
		else
			total.decals += 1
		end
	elseif d:IsA("SurfaceAppearance") then
		total.surfaceAppearances += 1
	elseif d:IsA("SurfaceGui") then
		total.surfaceGuis += 1
		grp.guis += 1
	elseif d:IsA("BillboardGui") then
		total.billboardGuis += 1
		grp.guis += 1
	elseif d:IsA("LocalScript") then
		total.localScripts += 1
	elseif d:IsA("Script") then
		total.scripts += 1
	elseif d:IsA("ModuleScript") then
		total.moduleScripts += 1
	elseif d:IsA("Motor6D") then
		total.motor6ds += 1
	elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") then
		total.welds += 1
	elseif d:IsA("Constraint") then
		total.constraints += 1
	elseif d:IsA("Attachment") then
		total.attachments += 1
	elseif d:IsA("Model") then
		total.models += 1
	elseif d:IsA("Sound") then
		total.sounds += 1
		if d.Playing then
			total.soundsPlaying += 1
		end
	end
end
total.neonArea = math.floor(total.neonArea)

-- the groups worth reading: the 25 biggest by instances, plus any with lights, neon or emitters
local rows = {}
for name, t in groups do
	t.neonArea = math.floor(t.neonArea)
	table.insert(rows, { name = name, n = t })
end
table.sort(rows, function(a, b)
	return a.n.instances > b.n.instances
end)
local keep = {}
for i, r in rows do
	if i <= 25 or r.n.lights > 0 or r.n.neon > 0 or r.n.emitters > 0 or r.n.highlights > 0 then
		keep[r.name] = r.n
	end
end

local lighting = game:GetService("Lighting")
local env = {
	technology = (pcall(function() return lighting.Technology.Name end) and lighting.Technology.Name) or "?",
	globalShadows = lighting.GlobalShadows,
	shadowSoftness = lighting.ShadowSoftness,
	fogEnd = lighting.FogEnd,
	streaming = workspace.StreamingEnabled,
	effects = {},
}
for _, e in lighting:GetChildren() do
	if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") or e:IsA("Clouds") then
		table.insert(env.effects, e.ClassName .. (if e:IsA("PostEffect") and not e.Enabled then "(off)" else ""))
	end
end
local terrain = workspace:FindFirstChildOfClass("Terrain")
if terrain then
	env.terrainDecoration = terrain.Decoration
	env.waterWaveSize = terrain.WaterWaveSize
end

return HttpService:JSONEncode({ root = ROOT, total = total, groups = keep, env = env })
