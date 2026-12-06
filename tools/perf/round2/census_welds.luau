local RS = game:GetService("ReplicatedStorage")
local Config = require(RS.Shared.Config)
local FishModel = require(game:GetService("ServerScriptService").Server.Lib.FishModel)
local BENCH = { TheDevourer=1, Kraken=1, BoneLeviathan=1, MoltenMegalodon=1, Megalodon=1, Mosasaurus=1, PhantomWhale=1, VoidWhale=1, EmberSerpent=1, LanternLeviathan=1, GalleonWhale=1, StormSerpent=1, HalfboneMegalodon=1, BlueWhale=1 }
local t = { all = { glow = 0, glowNeon = 0, other = 0, otherNeon = 0, jointNeon = 0, joints = 0 }, bench = { glow = 0, glowNeon = 0, other = 0, otherNeon = 0, jointNeon = 0, joints = 0 } }
local others = {}
local n = 0
for _, kind in Config.Fish do
	local ok, model = pcall(FishModel.build, kind)
	if not ok then continue end
	local root = model.PrimaryPart
	for _, d in model:GetDescendants() do
		local buckets = { t.all }
		if BENCH[kind.Id] then table.insert(buckets, t.bench) end
		if d:IsA("WeldConstraint") and d.Part1 then
			local neon = d.Part1.Material == Enum.Material.Neon
			for _, b in buckets do
				if string.find(d.Part1.Name, "_Glow$") then
					b.glow += 1; if neon then b.glowNeon += 1 end
				else
					b.other += 1; if neon then b.otherNeon += 1 end
				end
			end
			if not string.find(d.Part1.Name, "_Glow$") then table.insert(others, kind.Id .. ":" .. d.Part1.Name .. "->" .. tostring(d.Part0 and d.Part0.Name)) end
		elseif d:IsA("Motor6D") and d.Part1 then
			for _, b in buckets do
				b.joints += 1
				if d.Part1.Material == Enum.Material.Neon then b.jointNeon += 1 end
			end
		end
	end
	model:Destroy()
	n += 1
	if n % 10 == 0 then task.wait() end
end
local out = {}
for k, b in t do
	table.insert(out, string.format("%s: welded _Glow %d (neon %d), welded other %d (neon %d); jointed %d (neon %d)", k, b.glow, b.glowNeon, b.other, b.otherNeon, b.joints, b.jointNeon))
end
table.insert(out, "others: " .. table.concat(others, ", "))
return table.concat(out, "\n")
