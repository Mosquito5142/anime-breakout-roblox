--!strict
-- The F technique in a match: the full gauge opens a short window for friends to join, then the fusion waits
-- its turn in the same queue as R. Alone there is no window. x / z are arena coordinates, like in BreakoutEngine.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fusion = require(Shared:WaitForChild("Fusion"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UltimateQueue = require(script.Parent:WaitForChild("UltimateQueue"))

local TeamFusion = {}
TeamFusion.__index = TeamFusion

local BOSS = GameConfig.Boss.ShadowShogun.Position
local MIDDLE_Z = -10 -- the middle of the block field

function TeamFusion.new(engine: any)
	return setmetatable({
		e = engine,
		untilT = nil :: number?, -- match time at which the open window closes
		joined = {} :: { Player }, -- the queue holds this same list, so somebody leaving is gone from both
		booked = false, -- closed, waiting in the queue
	}, TeamFusion)
end

-- Somebody pressed F: opens the window or joins it.
function TeamFusion.Press(self: any, player: Player): boolean
	local e = self.e
	if not e.running or not e.playerStates[player] then
		return false
	end
	if self.untilT then
		if table.find(self.joined, player) then
			return false
		end
		table.insert(self.joined, player)
		return true
	end
	if e.teamGauge < GameConfig.TEAM_SYNC_MAX or self.booked then
		return false
	end
	if not e.rules.Team then
		if e:IsFrozen() or not e:GetPrimaryBall(player) then
			return false
		end
		e.teamGauge = 0
		self:Play({ player }, 1)
		return true
	end
	e.teamGauge = 0
	self.joined = { player }
	self.untilT = e.clock:Now() + Fusion.WINDOW
	return true
end

-- Call while the match runs. Closes the window when its time is up, or as soon as everybody with a ball in play is in.
function TeamFusion.Step(self: any, now: number)
	local e = self.e
	if not self.untilT then
		return
	end
	local inPlay, missing = 0, 0
	for player in e.playerStates do
		if e:GetPrimaryBall(player) then
			inPlay += 1
			if not table.find(self.joined, player) then
				missing += 1
			end
		end
	end
	if now >= self.untilT or (inPlay > 0 and missing == 0) then
		self.untilT, self.booked = nil, true
		e.queue:AddTeam(self.joined)
	end
end

-- Its turn in the queue. Only those whose ball is in play take part; with nobody left the gauge comes back.
function TeamFusion.Start(self: any, members: { Player }, chain: number): boolean
	local e = self.e
	self.booked = false
	local ready: { Player } = {}
	for _, player in members do
		if e.playerStates[player] and e:GetPrimaryBall(player) then
			table.insert(ready, player)
		end
	end
	if #ready == 0 then
		e.teamGauge = GameConfig.TEAM_SYNC_MAX
		return false
	end
	table.sort(ready, function(a, b)
		return e.playerStates[a].seat < e.playerStates[b].seat
	end)
	self:Play(ready, chain)
	return true
end

function TeamFusion.Remove(self: any, player: Player)
	local i = table.find(self.joined, player)
	if i then
		table.remove(self.joined, i)
		if self.untilT and #self.joined == 0 then
			self.untilT = nil
			self.e.teamGauge = GameConfig.TEAM_SYNC_MAX
		end
	end
end

function TeamFusion.Clear(self: any)
	self.untilT, self.booked, self.joined = nil, false, {}
end

-- What the title card says, and when.
local function titles(move: Fusion.Move, heroes: { any }): { any }
	local list = {}
	if move.Tier == 1 then
		for i, key in { "Q", "E", "R" } do
			local skill = heroes[1].Skills[key]
			table.insert(list, { At = i == 1 and 0 or move.Hits[i - 1].At + 0.1, Kanji = skill.Kanji, Name = skill.Name, Color = skill.Color })
		end
		return list
	end
	for i, hero in heroes do
		local at = move.Tier == 2 and (i - 1) * 0.85 or (i - 1) * 0.8
		table.insert(list, { At = at, Kanji = hero.Skills.R.Kanji, Name = hero.Name, Color = hero.Color })
	end
	table.insert(list, { At = move.Tier == 2 and 2.0 or move.Tier * 0.8 + 0.4, Kanji = move.Kanji, Name = move.Name, Color = move.Color })
	return list
end

-- Holds the match for the scene; the hits land when the picture says so.
function TeamFusion.Play(self: any, members: { Player }, chain: number)
	local e = self.e
	local ids, heroes, cast = {}, {}, {}
	for i, player in members do
		local st, ball = e.playerStates[player], e:GetPrimaryBall(player)
		ids[i], heroes[i] = st.hero.Id, st.hero
		e:ClearBallTransform(ball)
		HeroPowers.EndStrike(ball)
		ball.lastHitBy = player
		ball.vx, ball.vz = ball.vx * 0.35, -math.max(math.abs(ball.vz), ball.speed * 0.8) -- afterwards it leaves upwards
		cast[i] = {
			HeroId = st.hero.Id,
			Seat = st.seat,
			BallId = ball.id,
			BallPosition = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y + ball.radius + 0.25, e.arenaOrigin.Z + ball.z),
		}
	end
	local move = Fusion.Pick(ids)
	local bonus = UltimateQueue.Bonus(chain)
	local last = #move.Hits
	local beats, left = {}, 0
	for i, hit in move.Hits do
		beats[i] = hit.At
		left += hit.Boss * bonus
	end
	local castId = e:FreezeForCutscene(move.Duration)
	;(Remotes.CutsceneEvent :: RemoteEvent):FireAllClients({
		Fusion = { Id = move.Id, Tier = move.Tier, Beats = beats, Members = cast },
		Titles = titles(move, heroes),
		HeroId = ids[1],
		SkillKey = "F",
		SkillId = move.Id,
		Name = move.Name,
		Kanji = move.Kanji,
		Duration = move.Duration,
		HitAt = beats[last],
		BallId = cast[1].BallId,
		BallPosition = cast[1].BallPosition,
		BossPosition = BOSS,
		Color = move.Color,
		SecondaryColor = heroes[1].SecondaryColor,
		PlayerName = members[1].Name,
		UserId = members[1].UserId,
		Chain = chain,
	})

	for i, hit in move.Hits do
		e.clock:After(hit.At, function()
			if not e.running then
				return
			end
			local amount = left
			if i < last then
				-- the finish belongs to the last blow, or the match would end in the middle of the scene
				local hp = e.callbacks.bossHP and e.callbacks.bossHP() or math.huge
				amount = math.clamp(math.floor(hit.Boss * bonus), 0, math.max(0, hp - 1))
				left -= amount
			elseif not self:Land(move, members, castId) then
				return
			end
			if amount > 0 then
				e.callbacks.onBossDamaged(math.floor(amount + 0.5), members[1], BOSS + Vector3.new(0, 8, 0), members)
			end
		end, castId)
	end
end

------------------------------------------------------------------ what it does to the street
local function fx(e: any, kind: string, x: number, z: number, color: Color3, more: { [string]: any }?)
	local d: { [string]: any } = more or {}
	d.Kind, d.Color = kind, color
	d.Position = Vector3.new(e.arenaOrigin.X + x, e.arenaOrigin.Y, e.arenaOrigin.Z + z)
	;(Remotes.VFXEvent :: RemoteEvent):FireAllClients("Power", d)
end

-- Everybody who joined and is still here gets their share of the energy the blocks give back.
local function breaker(e: any, members: { Player }): (block: any, damage: number) -> ()
	local turn = 0
	return function(block, damage)
		if not e.running or block.destroyed then
			return
		end
		local here = {}
		for _, p in members do
			if e.playerStates[p] then
				table.insert(here, p)
			end
		end
		turn += 1
		e:DamageBlock(block, damage, here[(turn - 1) % math.max(1, #here) + 1], true)
	end
end

local function standing(e: any): { any }
	local list = {}
	for _, b in e.blocks do
		if not b.destroyed then
			table.insert(list, b)
		end
	end
	return list
end

type Hurt = (any, number) -> ()
local effect: { [string]: (e: any, hurt: Hurt, color: Color3, boost: boolean, castId: number, owner: Player) -> () } = {}

function effect.Fire(e, hurt, color, boost)
	local list = standing(e)
	table.sort(list, function(a, b)
		return a.x ^ 2 + (a.z - MIDDLE_Z) ^ 2 < b.x ^ 2 + (b.z - MIDDLE_Z) ^ 2
	end)
	local burning = table.move(list, 1, math.min(#list, Fusion.Size(8, boost)), 1, {})
	for _, b in burning do
		fx(e, "flame", b.x, b.z, color)
	end
	for second = 1, 3 do
		e.clock:After(second, function() -- no cast: it burns in match time, after the scene
			for _, b in burning do
				if e.running and not b.destroyed then
					fx(e, "flame", b.x, b.z, color)
					hurt(b, 1)
				end
			end
		end)
	end
end

function effect.Lightning(e, hurt, color, boost, castId)
	local list = standing(e)
	local x, z = HeroPowers.Aim(e)
	for jump = 1, math.min(#list, Fusion.Size(10, boost)) do
		local best, bestD = 1, math.huge
		for i, b in list do
			local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
			if d < bestD then
				best, bestD = i, d
			end
		end
		local b = table.remove(list, best) :: any
		local fromX, fromZ = x, z
		x, z = b.x, b.z
		e.clock:After(jump * 0.05, function()
			if e.running then
				fx(e, "bolt", fromX, fromZ, color, { To = Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z) })
				hurt(b, 2)
			end
		end, castId)
	end
end

local LANE = 5
function effect.Slash(e, hurt, color, boost)
	local lanes = Fusion.Size(3, boost)
	local gap = 2 * e.halfWidth / lanes
	for i = 1, lanes do
		local x = (i - (lanes + 1) / 2) * gap
		fx(e, "cut", x, e.halfDepth - 8, color, { To = Vector3.new(e.arenaOrigin.X + x, e.arenaOrigin.Y, e.arenaOrigin.Z - e.halfDepth), Width = LANE / 2 })
		for _, b in standing(e) do
			if math.abs(b.x - x) < LANE / 2 + b.halfW then
				hurt(b, 99)
			end
		end
	end
end

function effect.Punch(e, hurt, color, boost)
	local r = Fusion.Size(20, boost)
	local x, z = HeroPowers.Aim(e)
	fx(e, "breaker", x, z, color, { Radius = r })
	for _, b in standing(e) do
		if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= r * r then
			hurt(b, 3)
		end
	end
end

function effect.Energy(e, _, color, boost, _, owner)
	local r, seconds = Fusion.Size(16, boost), 3
	table.insert(e.singularities, { x = 0, z = MIDDLE_Z, radius = r, untilT = e.clock:Now() + seconds, tickAt = 0, owner = owner })
	;(Remotes.VFXEvent :: RemoteEvent):FireAllClients("Singularity", {
		Position = Vector3.new(e.arenaOrigin.X, e.arenaOrigin.Y + 3, e.arenaOrigin.Z + MIDDLE_Z),
		Radius = r,
		Duration = seconds + e.clock.frozen, -- the picture already turns while the scene ends
		Color = color,
	})
end

-- The last blow reaches the street. Returns false once the match has ended.
function TeamFusion.Land(self: any, move: Fusion.Move, members: { Player }, castId: number): boolean
	local e = self.e
	local hurt = breaker(e, members)
	if move.Blocks > 0 then
		local x, z = HeroPowers.Aim(e)
		fx(e, "nova", x, z, move.Color, { Radius = move.Tier == 1 and 14 or 26 })
		for _, b in standing(e) do
			hurt(b, move.Blocks)
		end
	end
	for i, el in move.Elements do
		effect[el.Kind](e, hurt, GameConfig.HeroById[el.Hero].Color, el.Boost, castId, members[i])
	end
	return e.running
end

return TeamFusion
