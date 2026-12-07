-- x2 (2026-12-07): take ONLY Workspace.ClaudeBlockout.Dock.Stations.Index out of the place (Hugo: "Remove Index
-- lighthouse"), kept in ServerStorage.HandMapBackup as tools/studio/hand_map.py keeps what it takes. Edit only. Not saved.
-- node ~/Projects/studio-runner/studio-run.mjs tools/studio/remove_index_station.luau            (says what it would do)
-- node ~/Projects/studio-runner/studio-run.mjs tools/studio/remove_index_station.luau CHECK=false (does it)
local CHECK = true -- true: only say what would change
if game:GetService("RunService"):IsRunning() then
	return "REMOVE stop Play first"
end
local root = workspace:FindFirstChild("ClaudeBlockout")
local dock = root and root:FindFirstChild("Dock")
local stations = dock and dock:FindFirstChild("Stations")
if not stations then
	return "REMOVE no Dock.Stations in this place"
end
local names = {}
for _, c in stations:GetChildren() do
	table.insert(names, c.Name)
end
table.sort(names)
local index = stations:FindFirstChild("Index")
local fuse = stations:FindFirstChild("Fuse")
local fuseAt = fuse and fuse:IsA("Model") and tostring(fuse:GetPivot().Position) or "none"
if not index then
	return "REMOVE no Stations.Index (already gone); stations: " .. table.concat(names, ",") .. "; Fuse at " .. fuseAt
end
local parts = 0
for _, d in index:GetDescendants() do
	parts += if d:IsA("BasePart") then 1 else 0
end
local at = index:IsA("Model") and tostring(index:GetPivot().Position) or "?"
if CHECK then
	return string.format(
		"REMOVE would take Stations.Index (%d parts, at %s); stations: %s; Fuse at %s",
		parts,
		at,
		table.concat(names, ","),
		fuseAt
	)
end
local storage = game:GetService("ServerStorage")
local backup = storage:FindFirstChild("HandMapBackup") or Instance.new("Folder")
backup.Name = "HandMapBackup"
backup.Parent = storage
index.Parent = backup
return string.format(
	"REMOVE took Stations.Index (%d parts, at %s) to ServerStorage.HandMapBackup; Fuse at %s (untouched)",
	parts,
	at,
	fuseAt
)
