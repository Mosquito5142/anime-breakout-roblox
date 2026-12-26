--!strict
-- Match time: it stands still while a cutscene plays, so nobody's boost, stun or cooldown runs out during
-- somebody else's scene. Delayed skill hits are the one exception: they belong to a cast and keep running
-- through that cast's own scene (they are timed to the picture), but wait through everybody else's.
-- Lives in Shared because the practice street runs the same skills on the client.

type Task = { left: number, cast: number, fn: () -> () }

local MatchClock = {}
MatchClock.__index = MatchClock

function MatchClock.new()
	return setmetatable({
		time = 0, -- seconds of play
		frozen = 0, -- seconds of cutscene still to go
		cast = 0, -- the cast whose scene is playing, or that played last
		tasks = {} :: { Task },
	}, MatchClock)
end

function MatchClock.Now(self: any): number
	return self.time
end

function MatchClock.IsFrozen(self: any): boolean
	return self.frozen > 0
end

-- Holds the match for a cutscene and returns the id of the cast it belongs to.
function MatchClock.Freeze(self: any, duration: number): number
	self.cast += 1
	self.frozen = math.max(self.frozen, duration)
	return self.cast
end

-- Runs fn after `delay` seconds. `cast` ties it to that cast's scene; without one it follows play time only.
function MatchClock.After(self: any, delay: number, fn: () -> (), cast: number?)
	table.insert(self.tasks, { left = delay, cast = cast or 0, fn = fn })
end

function MatchClock.Clear(self: any)
	table.clear(self.tasks)
end

function MatchClock.Advance(self: any, dt: number)
	local scene = math.min(dt, self.frozen) -- this much of the step is cutscene, the rest is play
	local play = dt - scene
	self.frozen -= scene
	self.time += play
	if #self.tasks == 0 then
		return
	end
	local due: { Task } = {}
	for i = #self.tasks, 1, -1 do
		local t = self.tasks[i]
		t.left -= play + (t.cast ~= 0 and t.cast == self.cast and scene or 0)
		if t.left <= 1e-6 then
			table.remove(self.tasks, i)
			table.insert(due, t)
		end
	end
	table.sort(due, function(a, b)
		return a.left < b.left -- the most overdue first
	end)
	for _, t in due do
		-- one that breaks, say because somebody left mid-scene, must not take the others of this moment with it
		local ok, err = xpcall(t.fn, debug.traceback)
		if not ok then
			warn("[MatchClock] " .. tostring(err))
		end
	end
end

return MatchClock
