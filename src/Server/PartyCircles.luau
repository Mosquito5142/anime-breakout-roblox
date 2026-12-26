--!strict
-- The gathering circles in the lobby: whoever stands in one when its time runs out plays together.
-- Only the rules live here. MatchManager tells it where everybody stands and sends off the team it hands over.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))

export type Circle = {
	id: number,
	at: Vector3,
	members: { Player }, -- in order of arrival; the first one leads
	size: number,
	stage: number, -- what they will play; back to 1 whenever somebody else leads
	left: number, -- seconds to go
	since: number, -- when the first of them stepped in
}

local PartyCircles = {}
PartyCircles.__index = PartyCircles

PartyCircles.RADIUS = 6
PartyCircles.MAX = 4
local COUNTDOWN = 20
local FULL_COUNTDOWN = 5

function PartyCircles.new(spots: { Vector3 })
	local self = setmetatable({ circles = {} :: { Circle }, time = 0 }, PartyCircles)
	for i, at in spots do
		self.circles[i] = { id = i, at = at, members = {}, size = PartyCircles.MAX, stage = 1, left = COUNTDOWN, since = 0 }
	end
	return self
end

local function within(c: Circle, p: Vector3): boolean
	return (p.X - c.at.X) ^ 2 + (p.Z - c.at.Z) ^ 2 <= PartyCircles.RADIUS ^ 2 and math.abs(p.Y - c.at.Y) < 14
end

-- Does this spot lie in a specific circle?
function PartyCircles.IsStandingIn(_self: any, c: Circle, p: Vector3): boolean
	return within(c, p)
end

-- Does this spot lie in any of the circles?
function PartyCircles.Covers(self: any, p: Vector3): boolean
	for _, c in self.circles do
		if within(c, p) then
			return true
		end
	end
	return false
end

function PartyCircles.Of(self: any, player: Player): Circle?
	for _, c in self.circles do
		if table.find(c.members, player) then
			return c
		end
	end
	return nil
end

-- Immediately remove a leaving player from any circle they belong to.
function PartyCircles.Remove(self: any, player: Player)
	for _, c in self.circles do
		local idx = table.find(c.members, player)
		if idx then
			local wasLeader = idx == 1
			table.remove(c.members, idx)
			if wasLeader then
				c.stage = 1
			end
			if #c.members == 0 then
				c.size, c.left, c.since = PartyCircles.MAX, COUNTDOWN, self.time
			end
		end
	end
end

-- Only the leader decides, and never below the number already standing there.
function PartyCircles.SetSize(self: any, player: Player, size: number)
	if type(size) ~= "number" or size ~= size or math.abs(size) == math.huge or size ~= math.floor(size) then
		return
	end
	if size < 1 or size > PartyCircles.MAX then
		return
	end
	local c = self:Of(player)
	if c and c.members[1] == player then
		c.size = math.clamp(size, #c.members, PartyCircles.MAX)
	end
end

-- Only the leader decides. Whether they may play that stage is checked by the caller.
function PartyCircles.SetStage(self: any, player: Player, stage: number)
	if type(stage) ~= "number" or stage ~= stage or math.abs(stage) == math.huge or stage ~= math.floor(stage) then
		return
	end
	if stage < 1 or stage > #Stages.List then
		return
	end
	local c = self:Of(player)
	if c and c.members[1] == player then
		c.stage = stage
	end
end

-- `where` holds everybody who may join, with their position. Returns the circle whose team plays now, if any.
function PartyCircles.Step(self: any, dt: number, where: { [Player]: Vector3 }): Circle?
	self.time += dt
	local function inside(c: Circle, player: Player): boolean
		local p = where[player]
		return p ~= nil and within(c, p)
	end

	local ready: Circle? = nil
	for _, c in self.circles do
		local leader = c.members[1]
		for i = #c.members, 1, -1 do
			if not inside(c, c.members[i]) then
				table.remove(c.members, i)
			end
		end
		if c.members[1] ~= leader then
			c.stage = 1
		end
		local wasEmpty = #c.members == 0
		if wasEmpty then
			c.size, c.left, c.since = PartyCircles.MAX, COUNTDOWN, self.time
		end
		for player in where do
			if #c.members < c.size and inside(c, player) and not table.find(c.members, player) then
				table.insert(c.members, player)
			end
		end
		if #c.members > 0 then
			if not wasEmpty then
				c.left = math.max(0, c.left - dt)
			end
			if #c.members >= c.size then
				c.left = math.min(c.left, FULL_COUNTDOWN)
			end
			if c.left < 0.001 and (not ready or c.since < ready.since) then
				ready = c -- several at once: whoever has waited longest
			end
		end
	end
	return ready
end

return PartyCircles
