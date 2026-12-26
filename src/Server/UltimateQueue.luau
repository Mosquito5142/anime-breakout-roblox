--!strict
-- Whose big technique plays next. In a team several people press R at once: the scenes play one after
-- another in the order they were pressed, with a breather between them, and an unbroken row hits harder.
-- Only the rules live here; times are match time, which stands still during a scene.

-- one player's R, or a fusion with everybody who joined it
export type Entry = { player: Player?, skill: any?, team: { Player }? }

local UltimateQueue = {}
UltimateQueue.__index = UltimateQueue

local GAP = 1.0 -- play between two scenes, at least
local MAX_WAIT = 2.0 -- a ball still on its way to the boss may stretch that to here
local CHAIN_STEP, CHAIN_TOP = 0.15, 4

function UltimateQueue.new()
	return setmetatable({
		list = {} :: { Entry },
		endedAt = -math.huge, -- when the last scene let go of the match
		chain = 0, -- techniques played without the queue running dry
	}, UltimateQueue)
end

-- One booking each. Returns false when the player already has one.
function UltimateQueue.Add(self: any, player: Player, skill: any): boolean
	if not player or not skill then
		return false
	end
	for _, e in self.list do
		if e.player == player then
			return false
		end
	end
	table.insert(self.list, { player = player, skill = skill })
	return true
end

function UltimateQueue.AddTeam(self: any, team: { Player })
	if type(team) ~= "table" or #team == 0 then
		return
	end
	for _, e in self.list do
		if e.team then
			return
		end
	end
	table.insert(self.list, { team = team })
end

function UltimateQueue.Cancel(self: any, player: Player): Entry?
	for i, e in self.list do
		if e.player == player then
			return table.remove(self.list, i)
		end
	end
	return nil
end

function UltimateQueue.Clear(self: any)
	table.clear(self.list)
	self.chain = 0
end

-- Call while the match runs. Returns the technique that starts now, if any, and its place in the chain.
function UltimateQueue.Step(self: any, now: number, striking: boolean): (Entry?, number)
	local since = now - self.endedAt
	if since < GAP or (striking and since < MAX_WAIT) then
		return nil, 0
	end
	local entry = table.remove(self.list, 1)
	if not entry then
		self.chain = 0
		return nil, 0
	end
	self.chain += 1
	self.endedAt = now -- match time does not move during the scene
	return entry, self.chain
end

-- Damage factor of the n-th technique in a row.
function UltimateQueue.Bonus(chain: number): number
	return 1 + CHAIN_STEP * (math.clamp(chain, 1, CHAIN_TOP) - 1)
end

return UltimateQueue
