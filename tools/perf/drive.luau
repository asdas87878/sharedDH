--!nocheck
-- The bench's driver job, run in a playtest's server by bench.py (studio-runner --ctx server): hands one command to
-- tools/perf/bench.luau (workspace "PerfBenchCmd") and waits for the client's answer. Returns its JSON.
-- (The engine's PerformanceStats CPU/GPU read 0 in a playtest's server and a game script may not read them on the
-- client, so bench.py samples the CPU and GPU from Linux instead: /proc for Studio's threads, nvidia-smi.)
local CMD = "{}"
local WAIT = 900
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local cmd = HttpService:JSONDecode(CMD)
cmd.id = cmd.id or tostring(os.clock())
local result = ServerStorage:WaitForChild("ZZPerfBenchResult", 10)
assert(result, "ZZPerfBench is not running in this playtest (bench.py install, then play)")
result:SetAttribute("Done", nil)
workspace:SetAttribute("PerfBenchCmd", HttpService:JSONEncode(cmd))

local t0 = os.clock()
while result:GetAttribute("Done") ~= cmd.id do
	if os.clock() - t0 > WAIT then
		error("the bench did not answer command " .. cmd.id .. " in " .. WAIT .. " s")
	end
	task.wait(0.25)
end
return result.Value
