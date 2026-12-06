--!strict
-- The capture's look for the portal test (NULLROOM p1; docs/design/portal.md): the Underworld's water as the game's
-- water script makes it there (tools/map/water_look.luau with tools/map/water_zones.py's Underworld: fog the water's
-- colour from 80 to 1,200 studs, the tint), a lid of that colour far overhead so Edit's sky doesn't show, and the rider's
-- approach camera. MODE "on" saves what it changes on Lighting's attributes first; "off" puts it all back.
--   node ~/Projects/studio-runner/studio-run.mjs tools/map/portal_look.luau MODE='"on"' BACK=420 UP=70
local MODE = "on"
local BACK = 420 -- the camera this far before the portal
local UP = 70 -- and this high over the floor (a rider's camera, a little over the herd)
local SIDE = 0 -- and this far to the rider's right of the portal's middle

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local cam = Workspace.CurrentCamera
local folder = Workspace:FindFirstChild("PortalTest")
local cc = Lighting:FindFirstChild("LookColour") :: ColorCorrectionEffect?

if MODE == "off" then
	if Lighting:GetAttribute("PortalSaved") then
		Lighting.FogColor = Lighting:GetAttribute("PS_FogColor") :: Color3
		Lighting.FogStart = Lighting:GetAttribute("PS_FogStart") :: number
		Lighting.FogEnd = Lighting:GetAttribute("PS_FogEnd") :: number
		if cc and Lighting:GetAttribute("PS_Tint") then
			cc.TintColor = Lighting:GetAttribute("PS_Tint") :: Color3
			cc.Saturation = Lighting:GetAttribute("PS_Sat") :: number
			cc.Enabled = Lighting:GetAttribute("PS_CCOn") :: boolean
		end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = Lighting:GetAttribute("PS_Cam") :: CFrame
		cam.FieldOfView = Lighting:GetAttribute("PS_FOV") :: number
		for _, k in
			{
				"PortalSaved",
				"PS_FogColor",
				"PS_FogStart",
				"PS_FogEnd",
				"PS_Tint",
				"PS_Sat",
				"PS_CCOn",
				"PS_Cam",
				"PS_FOV",
			}
		do
			Lighting:SetAttribute(k, nil)
		end
	end
	if folder then
		folder:Destroy()
	end
	task.delay(0.2, function()
		game:GetService("UserInputService").MouseBehavior = Enum.MouseBehavior.Default
		cam.CameraType = Enum.CameraType.Fixed
	end)
	task.wait(0.5)
	return string.format(
		"off: fog %s %.0f..%.0f, camera %s at %s, PortalTest %s",
		tostring(Lighting.FogColor),
		Lighting.FogStart,
		Lighting.FogEnd,
		tostring(cam.CameraType),
		tostring(cam.CFrame.Position),
		tostring(Workspace:FindFirstChild("PortalTest"))
	)
end

assert(folder, "build a portal first")
if not Lighting:GetAttribute("PortalSaved") then
	Lighting:SetAttribute("PortalSaved", true)
	Lighting:SetAttribute("PS_FogColor", Lighting.FogColor)
	Lighting:SetAttribute("PS_FogStart", Lighting.FogStart)
	Lighting:SetAttribute("PS_FogEnd", Lighting.FogEnd)
	if cc then
		Lighting:SetAttribute("PS_Tint", cc.TintColor)
		Lighting:SetAttribute("PS_Sat", cc.Saturation)
		Lighting:SetAttribute("PS_CCOn", cc.Enabled)
	end
	Lighting:SetAttribute("PS_Cam", cam.CFrame)
	Lighting:SetAttribute("PS_FOV", cam.FieldOfView)
end
local WATER = Color3.fromRGB(112, 93, 195)
Lighting.FogColor, Lighting.FogStart, Lighting.FogEnd = WATER, 80, 1200
if cc then
	cc.Enabled, cc.TintColor, cc.Saturation = true, Color3.fromRGB(255, 228, 236), -0.1
end
local root: Model? = nil
for _, c in folder:GetChildren() do
	if c:IsA("Model") and string.sub(c.Name, 1, 6) == "Portal" then
		root = c
	end
end
assert(root, "no portal built")
local centre = root:GetAttribute("Centre") :: CFrame
local base = root:GetAttribute("Base") :: CFrame
local look = folder:FindFirstChild("Look")
if not look then
	look = Instance.new("Folder")
	look.Name = "Look"
	look.Parent = folder
	-- a lid of the water's colour overhead and a wall of it far behind the portal, past where the fog is whole (the
	-- game's own end of the view does this), in tiles: a part is at most 2,048 studs a side
	local function tile(name: string, cf: CFrame, size: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, false
		p.Size, p.CFrame = size, cf
		p.Color, p.Material = WATER, Enum.Material.SmoothPlastic
		p.Parent = look
	end
	for i = -2, 2 do
		for j = -2, 2 do
			tile("Lid", CFrame.new(centre.Position + Vector3.new(i * 2048, 1500, j * 2048)), Vector3.new(2048, 4, 2048))
		end
		for j = 0, 1 do
			tile("Far", centre * CFrame.new(i * 2048, -400 + j * 2048, -1500), Vector3.new(2048, 2048, 4))
		end
	end
end
-- the camera: on the lane's line, behind, looking at the portal's middle
local floorPos = base:ToObjectSpace(centre).Position
local eye = base * CFrame.new(floorPos.X + SIDE, 0, BACK)
-- UP over the ground under the camera (the floor climbs toward the rider there: the lane goes down into the portal)
local lane = Workspace.ClaudeBlockout.Lane
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { lane.Walls, lane.Ground, lane.Seabed } :: { Instance }
local below = Workspace:Raycast(eye.Position + Vector3.new(0, 1500, 0), Vector3.new(0, -3000, 0), ray)
local groundY = if below then below.Position.Y - base.Position.Y else ((root:GetAttribute("FloorY") :: number?) or 0)
eye = eye + Vector3.new(0, groundY + UP, 0)
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 70
cam.CFrame = CFrame.lookAt(eye.Position, centre.Position + Vector3.new(0, 40, 0))
return string.format(
	"on: camera at %s, %.0f from the portal",
	tostring(cam.CFrame.Position),
	(cam.CFrame.Position - centre.Position).Magnitude
)
