--!strict
-- The way through's decisions, frame by frame (PortalController; docs/design/portal.md, "Why a ride went straight
-- through"). Plain sums, no services and no Instances, so lune runs it on scripted rides (tools/portal/gate_test.luau).
-- PortalController measures the frame (where the rider is against the dam's face, the mode) and does what this says:
-- the orange, the shake, the cut.
--
-- The pull begins ahead of the face, as before (Portal.Lead seconds at our speed toward it, or Portal.Close studs).
-- The net (x1, 2026-12-07; Hugo rode through once with nothing): the dam closes the canyon, so whoever crosses its face
-- inside the canyon, in the water, goes through. Whatever the pull's own rules missed or let go of (a cooldown, a
-- turn-away that kept going, a frame jumping the window, a hop past the hold's limit), crossing the face goes straight
-- to the hold, all orange, and the cut. It watches the thing the cut carries (the fish we ride, or us) and our own root
-- (on a big fish the rider is far from its middle), and only a crossing forward, by no more than Portal.Jump in a
-- frame (a teleport is not a crossing), and not within Portal.Again of our own cut.
local Gate = {}

export type Phase = "Idle" | "Pull" | "Hold" | "Out"

-- One frame, as PortalController measured it. D: what the cut carries, studs before the face (+) or past it (-); nil
-- when there is nothing to carry. Rd: our own root, the same. Across: in the canyon the dam closes. Toward: speed on
-- into the portal, studs a second
export type Frame = {
	Now: number,
	Ready: boolean, -- the portal is on and stands in this game (Config.Portal.On, the laps)
	Mode: string, -- State.Mode
	Dying: boolean,
	Aloft: boolean, -- State.SubAloft
	D: number?,
	Across: boolean,
	Toward: number,
	Rd: number?,
	RAcross: boolean,
	Landed: boolean, -- the place we come out at is here (a place that streams)
}

export type Settings = {
	Lead: number,
	Close: number,
	Pull: number,
	Least: number,
	Turned: number,
	TurnedFor: number?,
	HoldMost: number,
	HopMost: number?,
	Again: number,
	Jump: number?,
}

export type Stats = {
	Pulls: number,
	Cuts: number,
	Cancels: number,
	Nets: number,
	LastPull: number,
	LastHold: number,
	LastSkip: string,
	Skips: { [string]: number },
	[string]: any,
}

export type State = {
	Phase: Phase,
	Began: number,
	Length: number,
	D0: number,
	Forced: boolean,
	U: number, -- the pull's progress, 0 to 1
	ReadyAt: number,
	CutAt: number,
	AfterCut: boolean, -- this Out is the way out after a cut (not a let-go)
	AwaySince: number?,
	PrevD: number?,
	PrevRd: number?,
	Skipping: string?,
	Stats: Stats,
}

local WINDOW_PAST = -30 -- the pull may still begin this far past the face (studs)
local WINDOW_AHEAD = 1500 -- and from this far before it

function Gate.new(stats: Stats?): State
	return {
		Phase = "Idle",
		Began = 0,
		Length = 2,
		D0 = 1,
		Forced = false,
		U = 0,
		ReadyAt = 0,
		CutAt = -math.huge,
		AfterCut = false,
		AwaySince = nil,
		PrevD = nil,
		PrevRd = nil,
		Skipping = nil,
		Stats = stats or {
			Pulls = 0,
			Cuts = 0,
			Cancels = 0,
			Nets = 0,
			LastPull = 0,
			LastHold = 0,
			LastSkip = "",
			Skips = {},
		},
	}
end

local function inWater(mode: string): boolean
	return mode == "Riding" or mode == "Jumping" or mode == "Free"
end

-- Crossed the face forward since last frame, inside the canyon
local function crossed(prev: number?, now: number?, across: boolean, jump: number): boolean
	return prev ~= nil and now ~= nil and across and prev > 0 and now <= 0 and prev - now <= jump
end

local function cancel(s: State, now: number, wait: number)
	s.Stats.Cancels += 1
	s.ReadyAt = now + wait
	s.Phase = "Out"
	s.AfterCut = false
	s.AwaySince = nil
end

local function hold(s: State, now: number)
	if s.Phase == "Pull" then
		s.Stats.LastPull = now - s.Began
	end
	s.Phase = "Hold"
	s.Began = now
	s.U = 1
	s.AwaySince = nil
end

-- Why the pull did not begin, with the rider in its window (for the checks: Stats.LastSkip and Stats.Skips)
local function skip(s: State, why: string?)
	if why and why ~= s.Skipping then
		s.Stats.LastSkip = why
		s.Stats.Skips[why] = (s.Stats.Skips[why] or 0) + 1
	end
	s.Skipping = why
end

-- One frame. Returns what PortalController does now: "Pull" (it began: ask for the landing), "Net" (crossed the face
-- with no pull running: all orange now, and ask for the landing), "Cut" (carry us now, then Gate.cut), "Cancel" (let
-- go: fade out), or nil
function Gate.step(s: State, f: Frame, c: Settings): string?
	local now = f.Now
	local jump = c.Jump or 600
	local prevD, prevRd = s.PrevD, s.PrevRd
	s.PrevD, s.PrevRd = if f.Ready then f.D else nil, if f.Ready then f.Rd else nil
	if not f.Ready then
		skip(s, nil)
		if s.Phase ~= "Idle" then
			s.Phase = "Idle"
			s.U = 0
			return "Cancel"
		end
		return nil
	end
	local water = inWater(f.Mode)
	local through = crossed(prevD, f.D, f.Across, jump) or crossed(prevRd, f.Rd, f.RAcross, jump)

	-- the net: through the face with nothing running (or only the fade of a let-go)
	if
		through
		and (s.Phase == "Idle" or (s.Phase == "Out" and not s.AfterCut))
		and water
		and not f.Dying
		and now - s.CutAt >= c.Again
	then
		skip(s, nil)
		s.Stats.Nets += 1
		hold(s, now)
		return "Net"
	end

	if s.Phase == "Idle" then
		local d = f.D
		if d == nil or d < WINDOW_PAST or d > WINDOW_AHEAD or not f.Across then
			skip(s, nil)
			return nil
		end
		local why = if now < s.ReadyAt
			then "again"
			elseif not water then "mode " .. f.Mode
			elseif f.Dying then "dying"
			elseif f.Aloft then "aloft"
			else nil
		if why then
			-- (only while it would have begun: in its window ahead, or close)
			if d <= c.Close or (f.Toward > 5 and d / f.Toward <= c.Lead) then
				skip(s, why)
			end
			return nil
		end
		skip(s, nil)
		if d <= c.Close or (f.Toward > 5 and d / f.Toward <= c.Lead) then
			s.Phase = "Pull"
			s.Began = now
			s.D0 = math.max(d, 1)
			s.Forced = false
			s.U = 0
			s.AwaySince = nil
			s.Length = math.clamp(if f.Toward > 5 then d / f.Toward else c.Pull, c.Least, c.Pull)
			s.Stats.Pulls += 1
			return "Pull"
		end
		return nil
	elseif s.Phase == "Pull" then
		local u = math.clamp((now - s.Began) / s.Length, 0, 1)
		if f.Dying or f.Mode == "Dock" then
			cancel(s, now, c.Again)
			return "Cancel"
		end
		if not s.Forced and f.D ~= nil then
			u = math.max(u, math.clamp(1 - f.D / s.D0, 0, 1))
			if through then
				u = 1
			end
			-- turned away early: let go, once it has held for TurnedFor (a hop's first frame, or a fish's swing, is not a
			-- turn), and never this near the face
			local away = f.Toward < 0 or not f.Across
			if away and u < c.Turned and f.D > c.Close then
				s.AwaySince = s.AwaySince or now
				if now - (s.AwaySince :: number) >= (c.TurnedFor or 0) then
					cancel(s, now, 1)
					return "Cancel"
				end
			else
				s.AwaySince = nil
			end
		end
		s.U = u
		if u >= 1 then
			hold(s, now)
		end
		return nil
	elseif s.Phase == "Hold" then
		local held = now - s.Began
		if f.Dying or f.Mode == "Dock" then
			cancel(s, now, c.Again)
			return "Cancel"
		end
		local can = f.Mode == "Riding" or f.Mode == "Free"
		if can and (f.Landed or held >= c.HoldMost) then
			s.Stats.LastHold = held
			return "Cut"
		end
		-- (in a hop the hop's controller moves us: wait for it to land, as long as a whole hop can last (its window and
		-- the reel); any other mode (a sub has us) lets go as before)
		local most = if f.Mode == "Jumping" then math.max(c.HoldMost, c.HopMost or c.HoldMost) else c.HoldMost
		if not can and held >= most then
			s.Stats.LastHold = held
			cancel(s, now, c.Again)
			return "Cancel"
		end
		return nil
	end
	return nil
end

-- After a "Cut": whether it carried us
function Gate.cut(s: State, now: number, ok: boolean, c: Settings)
	if ok then
		s.Stats.Cuts += 1
		s.CutAt = now
	else
		s.Stats.Cancels += 1
	end
	s.ReadyAt = now + c.Again
	s.Phase = "Out"
	s.AfterCut = ok
	s.AwaySince = nil
	-- (the carry is not a crossing)
	s.PrevD, s.PrevRd = nil, nil
end

-- The checks' pull (PortalController.pullNow): by the clock only, wherever we are
function Gate.force(s: State, now: number, c: Settings): boolean
	if s.Phase ~= "Idle" then
		return false
	end
	s.Phase = "Pull"
	s.Began = now
	s.D0 = 1
	s.Forced = true
	s.U = 0
	s.Length = c.Pull
	s.Stats.Pulls += 1
	return true
end

-- Nothing running: the portal taken down, or not in this game
function Gate.reset(s: State)
	s.Phase = "Idle"
	s.U = 0
	s.AwaySince = nil
	s.PrevD, s.PrevRd = nil, nil
end

-- The fade out is done
function Gate.faded(s: State)
	if s.Phase == "Out" then
		s.Phase = "Idle"
		s.U = 0
	end
end

return Gate
