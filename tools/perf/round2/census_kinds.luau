-- Census: every fish kind built as AquariumService.show builds a tank fish; parts vs joints
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Config = require(RS.Shared.Config)
local FishModel = require(SSS.Server.Lib.FishModel)
local Variants = require(RS.Shared.Variants)
local rows = {}
local n = 0
for _, kind in Config.Fish do
	n += 1
	local ok, model = pcall(FishModel.build, kind)
	if not ok then
		table.insert(rows, kind.Id .. "\tERR " .. tostring(model))
		continue
	end
	pcall(Variants.apply, model, "Rainbow")
	local root = model.PrimaryPart
	local parts, motors, rootMotors, welds = 0, 0, 0, 0
	local segs = {} -- jointed segment -> parts welded on it
	local partSet = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			partSet[d] = true
		elseif d:IsA("Motor6D") then
			motors += 1
			if d.Part0 == root then
				rootMotors += 1
			end
			if d.Part1 then
				segs[d.Part1] = segs[d.Part1] or 0
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("WeldConstraint") or d:IsA("Weld") then
			welds += 1
			local on = d.Part0
			if on and segs[on] ~= nil then
				segs[on] += 1
			end
		end
	end
	local list = {}
	local mn, mx, sum, c = math.huge, 0, 0, 0
	for _, w in segs do
		mn = math.min(mn, w); mx = math.max(mx, w); sum += w; c += 1
	end
	local rig = if model:GetAttribute("Rig") then "rig" elseif model:FindFirstChild("TailJoint", true) and not RS:FindFirstChild("FishModels") then "placeholder" else "template"
	table.insert(rows, string.format("%s\t%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%.2f", kind.Id, rig, tostring(kind.Tier), parts, motors, rootMotors, welds, c, c > 0 and mn or 0, c > 0 and sum / c or 0) .. "\t" .. tostring(mx))
	model:Destroy()
	if n % 10 == 0 then task.wait() end
end
return table.concat(rows, "\n")
