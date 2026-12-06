--!strict
-- Loads every ModuleScript in Controllers/: Init on all of them first (setup, must not yield), then Start each in its
-- own thread. A module that fails to load, or whose Init fails, is reported in the output ("[Main]", with where it
-- failed) and left out, so one broken module does not stop the ones after it.
local controllers = script.Parent:FindFirstChild("Controllers")
if not controllers then
	return
end

-- Calls f(...). True and what it returned, or false after warning what went wrong and where.
local function guarded(what: string, f: (...any) -> ...any, ...: any): (boolean, any)
	return xpcall(f, function(problem: any)
		warn(`[Main] {what} failed: {debug.traceback(tostring(problem), 2)}`)
	end, ...)
end

-- In a place that streams the dock is a Persistent model (tools/perf/stream_map.luau): it comes whole, but just after
-- joining, and many controllers look for it once as they start. So they start when it is here (or after DockWait).
if workspace.StreamingEnabled then
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")) :: any
	local most = (Config.Streaming and Config.Streaming.DockWait) or 20
	local began = os.clock()
	local map = workspace:WaitForChild("ClaudeBlockout", most)
	local dock = map and map:WaitForChild("Dock", math.max(most - (os.clock() - began), 0.1))
	if not dock then
		warn(`[Main] no dock after {most} s: the controllers start without it`)
	end
end

local loaded: { { Name: string, Module: any } } = {}
for _, module in controllers:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, controller = guarded(`loading {module.Name}`, require :: any, module)
		if ok then
			table.insert(loaded, { Name = module.Name, Module = controller })
		end
	end
end
local ready = {}
for _, entry in loaded do
	local init = entry.Module.Init
	if not init or guarded(`{entry.Name}.Init`, init) then
		table.insert(ready, entry.Module)
	end
end
for _, controller in ready do
	if controller.Start then
		task.spawn(controller.Start)
	end
end
