--!strict
-- Practice street: a private, client-only copy of the raid rules, just big enough to show what a skill does.
-- Its blocks and ball are local parts in the real arena folders, so the usual view scripts dress them, and the
-- skill itself runs through the same HeroPowers the server uses. LobbyShow owns the camera and the buttons.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fusion = require(Shared:WaitForChild("Fusion"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local MatchClock = require(Shared:WaitForChild("MatchClock"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V = Vector3.new
local BALL_ID, PARTNER_ID = -1, 0 -- never used by the server
local FLIP = CFrame.Angles(0, math.pi, 0)
local TURN_Z = 21 -- an unseen, perfect paddle
local ROWS = {
	{ z = -19, "Armored", "Armored", "Bomb", "Armored", "Armored", "Bomb", "Armored", "Armored" },
	{ z = -14.5, "Normal", "Energy", "Normal", "Armored", "Armored", "Normal", "Energy", "Normal" },
	{ z = -10, "Normal", "Normal", "Bomb", "Normal", "Normal", "Bomb", "Normal", "Normal" },
	{ z = -5.5, "Energy", "Normal", "Normal", "Energy", "Energy", "Normal", "Normal", "Energy" },
	{ z = -1, "Normal", "Normal", "Normal", "Normal", "Normal", "Normal", "Normal", "Normal" },
}

local Engine = {}
Engine.__index = Engine

function Engine.emit(kind: string, d: any)
	if kind == "Power" then
		local fn = (FX :: any).Powers and (FX :: any).Powers[d.Kind]
		if fn then
			fn(d.Position, d.Color, d)
		end
	else
		local fn = (FX :: any).World and (FX :: any).World[kind]
		if fn then
			fn(d, d.Position or GameConfig.ARENA_ORIGIN)
		end
	end
end

local function newEngine(arena: any, heroId: string, awakenLevel: number?): any
	local self: any = setmetatable({}, Engine)
	self.arena, self.heroId, self.awakenLevel = arena, heroId, awakenLevel or 0
	self.arenaOrigin = GameConfig.ARENA_ORIGIN
	self.halfWidth, self.halfDepth = GameConfig.ARENA_WIDTH * 0.5, GameConfig.ARENA_DEPTH * 0.5
	self.blockY = self.arenaOrigin.Y + 1.3
	self.blocks, self.balls, self.powers, self.singularities = {}, {}, {}, {}
	self.clock, self.settledAt, self.running = MatchClock.new(), 0, true
	self.nextId = 1
	self.broken, self.bossDamage = 0, 0
	self.callbacks = {
		onBossDamaged = function(amount: number, _, at: Vector3)
			amount = math.floor(amount * HeroPowers.BossTakes(self) + 0.5)
			self.bossDamage += amount
			Engine.emit("BossHit", { Damage = amount, Position = at })
		end,
	}
	return self
end

function Engine:UpdateBlockCFrame(b: any)
	local cf = CFrame.new(self.arenaOrigin.X + b.x, self.blockY + (b.lift or 0), self.arenaOrigin.Z + b.z)
	local worn = 1 - b.hp / b.maxHP
	b.part.CFrame = cf * CFrame.Angles(0, worn * 0.22, worn * 0.16)
	if b.accent then
		b.accent.CFrame = cf * FLIP * CFrame.new(b.accent:GetAttribute("C") :: Vector3) * FLIP
	end
end
function Engine:Layout()
	for _, b in self.blocks do
		b.destroyed = true
		b.part:Destroy()
	end
	table.clear(self.blocks)
	table.clear(self.powers)
	table.clear(self.singularities)
	self.broken, self.bossDamage = 0, 0
	for _, row in ROWS do
		for i, id in ipairs(row :: any) do
			local cfg = GameConfig.BlockTypes[id]
			local part = (Kit:FindFirstChild("Block_" .. id) or Kit:WaitForChild("Block_Normal")):Clone() :: BasePart
			part.Name = "PracticeBlock"
			part:SetAttribute("Practice", true)
			local glow = Kit:FindFirstChild("Block_" .. id .. "_Glow")
			local accent = glow and glow:Clone() :: any
			if accent then
				accent.Name, accent.Parent = "Accent", part
			end
			local b = { id = self.nextId, typeId = id, hp = cfg.MaxHP, maxHP = cfg.MaxHP, x = (i - 4.5) * 6.4, z = row.z, halfW = cfg.Size.X / 2, halfD = cfg.Size.Z / 2, part = part, accent = accent, destroyed = false }
			self.nextId += 1
			table.insert(self.blocks, b)
			self:UpdateBlockCFrame(b)
			part.Parent = self.arena.Blocks
		end
	end
end
function Engine:CreateBall(x: number, z: number, vx: number, vz: number, isClone: boolean, _, expiresAt: number?, color: Color3?): any
	local r = GameConfig.BALL_RADIUS * (isClone and 0.68 or 1)
	local speed = GameConfig.BALL_BASE_SPEED * 1.25
	local m = math.max(0.01, math.sqrt(vx * vx + vz * vz))
	local part = Instance.new("Part")
	part.Name, part.Shape = isClone and "CloneOrb_P" .. self.nextId or "PrimaryOrb_P", Enum.PartType.Ball
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Size, part.Color = Vector3.one * r * 2, color or GameConfig.HeroById[self.heroId].Color
	part:SetAttribute("BallId", isClone and -1 - self.nextId or BALL_ID)
	part:SetAttribute("Practice", true)
	part:SetAttribute("Hero", self.heroId)
	part:SetAttribute("Mode", "")
	if not isClone then
		part:SetAttribute("Awaken", self.awakenLevel)
	end
	self.nextId += 1
	local ball = {
		id = part:GetAttribute("BallId"), owner = Players.LocalPlayer, x = x, z = z, vx = vx / m * speed, vz = vz / m * speed, speed = speed, radius = r, baseRadius = r,
		isClone = isClone, expiresAt = expiresAt, part = part, hitAt = 0,
		transformBehavior = nil, transformUntil = 0, transformSpeedMult = 1, transformDamageMult = 1, piercing = false,
	}
	part.Position = V(self.arenaOrigin.X + x, self.arenaOrigin.Y + r + 0.25, self.arenaOrigin.Z + z)
	table.insert(self.balls, ball)
	part.Parent = self.arena.Balls
	return ball
end
function Engine:FindNearestBlock(x: number, z: number, exclude: number?): any
	local best, bd = nil, math.huge
	for _, b in self.blocks do
		local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
		if not b.destroyed and b.id ~= exclude and d < bd then
			best, bd = b, d
		end
	end
	return best
end
function Engine:SnapBallTowardBoss(ball: any, scale: number)
	local dx, dz = -ball.x, GameConfig.BOSS_Z - ball.z
	local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
	local spd = math.min(ball.speed * scale, GameConfig.BALL_MAX_SPEED * 1.25)
	ball.vx, ball.vz = dx / d * spd, dz / d * spd
end
function Engine:DamageBlock(b: any, dmg: number, who: any, fromBomb: boolean?)
	if b.destroyed then
		return
	end
	local cfg = GameConfig.BlockTypes[b.typeId]
	local at = V(self.arenaOrigin.X + b.x, self.blockY, self.arenaOrigin.Z + b.z)
	dmg = HeroPowers.MarkedHit(self, b, dmg)
	b.hp -= dmg
	if b.hp > 0 then
		self:UpdateBlockCFrame(b)
		Engine.emit("BlockHit", { Position = at, Color = cfg.AccentColor, Damage = dmg })
		return
	end
	b.destroyed = true
	b.part:Destroy()
	self.broken += 1
	HeroPowers.BlockBroken(self, b, who)
	Engine.emit("BlockBreak", { Position = at, Color = cfg.Color, Damage = dmg, BlockType = b.typeId, IsBomb = b.typeId == "Bomb" })
	if b.typeId == "Bomb" and not fromBomb then
		local r = cfg.BlastRadius or 10
		self:DamageWhere(who, cfg.BlastDamage or 2, function(o)
			return (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2 <= r * r
		end)
	end
end
function Engine:DamageWhere(who: any, dmg: number, test: (any) -> boolean): boolean
	for _, b in self.blocks do
		if not b.destroyed and test(b) then
			self:DamageBlock(b, dmg, who, true)
		end
	end
	return self.running
end
function Engine:TriggerBalloonShockwave(ball: any, at: any?)
	local cx, cz = at and at.x or ball.x, at and at.z or ball.z
	Engine.emit("InflatedGiantForm", { Position = V(self.arenaOrigin.X + cx, ball.part.Position.Y, self.arenaOrigin.Z + cz), Radius = ball.transformRadius })
	self:DamageWhere(ball.owner, HeroPowers.Share(2, ball.skillMult or 1), function(b)
		return (b.x - cx) ^ 2 + (b.z - cz) ^ 2 <= ball.transformRadius ^ 2
	end)
	HeroPowers.ShockPush(self, ball, ball.transformRadius)
end
function Engine:ClearBallTransform(ball: any)
	ball.radius = ball.baseRadius
	ball.part.Size = Vector3.one * ball.radius * 2
	ball.transformBehavior, ball.transformUntil, ball.bladeDance = nil, 0, nil
	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh, ball.awShock = nil, nil, nil, nil, nil
	ball.transformSpeedMult, ball.transformDamageMult, ball.piercing = 1, 1, false
	ball.skipBlocks, ball.giantFall = nil, nil
	ball.blinkAt, ball.blinkTo, ball.blinkRound, ball.blinkDive, ball.highRiskBuff = nil, nil, nil, nil, nil
	ball.part:SetAttribute("Mode", "")
end
function Engine:BeginTransform(ball: any, _, skill: any, _, speed: number, dmg: number)
	self:ClearBallTransform(ball)
	ball.transformBehavior = skill.Behavior
	ball.transformUntil = self.clock:Now() + (skill.Duration or 4.5)
	ball.transformSpeedMult, ball.transformDamageMult = speed, dmg
	ball.piercing = skill.Behavior == "LightningBladeDash"
	ball.part:SetAttribute("Mode", skill.Behavior)
	ball.vz = -math.abs(ball.vz)
end
-- One blink of the steam form, by the rules of BreakoutEngine: small steps, all in this tick, up to the first thing it meets.
function Engine:Blink(ball: any, now: number, reach: number)
	local fromX, fromZ = ball.x, ball.z
	local met: string?, strong = nil, false
	local m = math.max(0.01, math.sqrt(ball.vx ^ 2 + ball.vz ^ 2))
	if now >= (ball.steerAt or 0) and not ball.blinkDive then
		local tx, tz, turn = HeroPowers.BlinkAim(self, ball)
		local dx, dz = tx - ball.x, tz - ball.z
		local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
		ball.vx, ball.vz = ball.vx / m * (1 - turn) + dx / d * turn, ball.vz / m * (1 - turn) + dz / d * turn
		m = math.max(0.01, math.sqrt(ball.vx ^ 2 + ball.vz ^ 2))
	end
	ball.vx, ball.vz = ball.vx / m, ball.vz / m
	local steps = math.max(1, math.ceil(reach / 1.1))
	local front = GameConfig.BOSS_Z + GameConfig.Boss.ShadowShogun.HitboxSize.Z / 2
	for _ = 1, steps do
		local wasX, wasZ = ball.x, ball.z
		ball.x += ball.vx * reach / steps
		ball.z += ball.vz * reach / steps
		if math.abs(ball.x) + ball.radius > self.halfWidth then
			ball.x = math.clamp(ball.x, -self.halfWidth + ball.radius, self.halfWidth - ball.radius)
			ball.vx, met = -ball.vx, "wall"
		elseif ball.z > TURN_Z then
			ball.z, ball.vz, met = TURN_Z, -math.abs(ball.vz), "paddle"
		elseif ball.z - ball.radius < front and math.abs(ball.x) < GameConfig.Boss.ShadowShogun.HitboxSize.X / 2 + ball.radius then
			ball.z, ball.vz, ball.steerAt = front + ball.radius, math.abs(ball.vz), now + 0.4
			met, strong = "boss", HeroPowers.BlinkBlow(ball)
			self.callbacks.onBossDamaged(GameConfig.BALL_BASE_DAMAGE * (strong and 1.5 or 1), ball.owner, V(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + 5, self.arenaOrigin.Z + front))
		elseif ball.z - ball.radius < -self.halfDepth + 6 then
			ball.z, ball.vz, met = -self.halfDepth + 6 + ball.radius, math.abs(ball.vz), "wall"
		else
			for _, b in self.blocks do
				local nx, nz = math.clamp(ball.x, b.x - b.halfW, b.x + b.halfW), math.clamp(ball.z, b.z - b.halfD, b.z + b.halfD)
				if not b.destroyed and (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
					if math.abs(ball.x - nx) > math.abs(ball.z - nz) then
						ball.vx = (ball.x < b.x and -1 or 1) * math.abs(ball.vx)
					else
						ball.vz = (ball.z < b.z and -1 or 1) * math.abs(ball.vz)
					end
					ball.x, ball.z = wasX, wasZ -- in front of it, not in it
					met, strong = "block", HeroPowers.BlinkBlow(ball)
					self:DamageBlock(b, (strong and 2 or 1) * HeroPowers.BallHitMult(self, ball), Players.LocalPlayer)
					HeroPowers.BlockHit(self, ball, b)
					if ball.transformBehavior == "InflatedGiantForm" then
						self:TriggerBalloonShockwave(ball)
					end
					break
				end
			end
		end
		if met then
			break
		end
	end
	HeroPowers.BlinkDone(self, ball, now, fromX, fromZ, met, strong)
end
function Engine:Standing(): number
	local n = 0
	for _, b in self.blocks do
		n += b.destroyed and 0 or 1
	end
	return n
end
function Engine:Busy(): boolean -- something of the last skill is still going on
	local now = self.clock:Now()
	if self.clock:IsFrozen() or now < self.settledAt or #self.singularities > 0 or #self.balls > 1 then
		return true
	end
	for _, s in self.powers do
		if type(s) == "table" and s.untilT and now < s.untilT then -- powers also holds plain numbers and lists
			return true
		end
	end
	return self.balls[1].strike ~= nil or now < self.balls[1].transformUntil
end

function Engine:Step(dt: number)
	self.clock:Advance(dt)
	if not self.running or self.clock:IsFrozen() then
		return
	end
	local now = self.clock:Now()
	dt = math.min(dt, 1 / 20)
	for i = #self.singularities, 1, -1 do
		local s = self.singularities[i]
		if now >= s.untilT then
			table.remove(self.singularities, i)
			continue
		end
		local crush = now >= s.tickAt
		if crush then
			s.tickAt = now + 0.25
		end
		for _, b in self.blocks do
			local dx, dz = s.x - b.x, s.z - b.z
			local d = math.sqrt(dx * dx + dz * dz)
			if not b.destroyed and d <= s.radius then
				if d > 0.4 then
					local pull = math.min(d, (8 + 14 * (1 - d / s.radius)) * dt)
					b.x += dx / d * pull - dz / d * pull * 0.45
					b.z += dz / d * pull + dx / d * pull * 0.45
					self:UpdateBlockCFrame(b)
				end
				if crush and d <= 3.6 then
					self:DamageBlock(b, HeroPowers.Share(2, s.mult or 1), s.owner, true)
				end
			end
		end
	end
	HeroPowers.Step(self, now, dt)
	for i = #self.balls, 1, -1 do
		local ball = self.balls[i]
		if ball.expiresAt and now > ball.expiresAt then
			HeroPowers.CloneExpired(self, ball)
			ball.part:Destroy()
			table.remove(self.balls, i)
			continue
		end
		if ball.transformBehavior and now > ball.transformUntil then
			HeroPowers.EndForm(self, ball)
		end
		if ball.transformBehavior == "SwordTornado" and now >= ball.hitAt and not ball.strike then
			ball.hitAt = now + 0.16
			self:DamageWhere(ball.owner, HeroPowers.Share(1, ball.skillMult or 1), function(b)
				return (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= (ball.transformRadius + 2.2) ^ 2
			end)
		end
		if HeroPowers.StepStrike(self, ball, now, dt) then
			ball.part.Position = V(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			continue
		end
		local reach = HeroPowers.BlinkReach(ball, now, ball.speed * ball.transformSpeedMult)
		if reach then
			if reach > 0 then
				self:Blink(ball, now, reach)
			end
			ball.part.Position = V(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			continue
		end
		local m = math.max(0.01, math.sqrt(ball.vx ^ 2 + ball.vz ^ 2))
		local v = ball.speed * ball.transformSpeedMult * dt / m
		ball.x += ball.vx * v
		ball.z += ball.vz * v
		if math.abs(ball.x) + ball.radius > self.halfWidth then
			ball.x = math.clamp(ball.x, -self.halfWidth + ball.radius, self.halfWidth - ball.radius)
			ball.vx = -math.sign(ball.x) * math.abs(ball.vx)
			if ball.bladeDance then
				HeroPowers.WallBounce(self, ball)
			end
		end
		if ball.z - ball.radius < -self.halfDepth + 6 then
			ball.z, ball.vz = -self.halfDepth + 6 + ball.radius, math.abs(ball.vz)
		end
		if ball.z > TURN_Z then
			ball.z, ball.vz = TURN_Z, -math.abs(ball.vz)
		end
		for _, b in self.blocks do
			if not b.destroyed and not ball.skipBlocks and now >= ball.hitAt then
				local nx, nz = math.clamp(ball.x, b.x - b.halfW, b.x + b.halfW), math.clamp(ball.z, b.z - b.halfD, b.z + b.halfD)
				if (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
					ball.hitAt = now + 0.05
					if ball.piercing then
						self:SnapBallTowardBoss(ball, 1)
					elseif math.abs(ball.x - nx) > math.abs(ball.z - nz) then
						ball.vx = (ball.x < b.x and -1 or 1) * math.abs(ball.vx)
					else
						ball.vz = (ball.z < b.z and -1 or 1) * math.abs(ball.vz)
					end
					self:DamageBlock(b, (ball.transformDamageMult >= 1.5 and 2 or 1) * HeroPowers.BallHitMult(self, ball), Players.LocalPlayer)
					HeroPowers.BlockHit(self, ball, b)
					if ball.transformBehavior == "InflatedGiantForm" then
						self:TriggerBalloonShockwave(ball, ball.awLaugh and b or nil)
					end
					break
				end
			end
		end
		ball.part.Position = V(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
	end
end

local SkillPreview = {}

-- Opens the practice street for one hero as awakened as the player's own, or for the two of a fusion. Returns nil when the arena is not there to be used.
function SkillPreview.Open(heroId: string, partnerId: string?, awakenLevel: number?): any
	local world = Workspace:FindFirstChild("World")
	local arena = world and world:FindFirstChild("Arena") :: any
	if not arena or not arena:FindFirstChild("Blocks") or not arena:FindFirstChild("Balls") or not arena:FindFirstChild("Effects") or CameraRig.Preview then
		return nil
	end
	CameraRig.Preview = true
	local e = newEngine(arena, heroId, awakenLevel)
	e:Layout()
	local ball = e:CreateBall(5, 16, 0.3, -1, false, nil, nil, nil)
	if partnerId then
		e.heroId = partnerId
		local other = e:CreateBall(-5, 16, -0.3, -1, false, nil, nil, nil)
		e.heroId, other.id = heroId, PARTNER_ID
		other.part:SetAttribute("BallId", PARTNER_ID)
	end
	local current: any = nil
	-- a raid that is really going on stays out of the picture
	local hidden: { [BasePart]: boolean } = {}
	local function veil(on: boolean)
		for _, folder in { arena.Blocks, arena.Effects } do
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") and not d:GetAttribute("Practice") and not (d.Parent :: Instance):GetAttribute("Practice") then
					if on or hidden[d] then
						d.LocalTransparencyModifier = on and 1 or 0
						hidden[d] = on or nil
					end
				end
			end
		end
	end
	local conn = RunService.Heartbeat:Connect(function(dt)
		veil(true)
		e:Step(dt)
	end)

	local function perform(skill: any, hero: any, mimic: boolean)
		e:ClearBallTransform(ball)
		HeroPowers.EndStrike(ball)
		ball.curl = nil
		local ax, az = HeroPowers.Aim(e)
		local castId = e.clock:Freeze(skill.CastTime)
		e.settledAt = e.clock:Now() + 0.6
		current = {
			HeroId = hero.Id, HeroName = hero.Name, SkillKey = skill.Key, SkillId = skill.Id, Behavior = skill.Behavior, Name = skill.Name, Kanji = skill.Kanji,
			Duration = skill.CastTime, HitAt = skill.HitAt, BallId = BALL_ID, BallPosition = ball.part.Position,
			AimPosition = V(e.arenaOrigin.X + ax, e.arenaOrigin.Y, e.arenaOrigin.Z + az), BossPosition = GameConfig.Boss.ShadowShogun.Position,
			Color = skill.Color, SecondaryColor = hero.SecondaryColor, PlayerName = "", UserId = 0, Mimic = mimic or nil,
		}
		HeroPowers.Mark(e, nil, current)
		local mine = current
		task.spawn((FX :: any).PlayCutscene, mine)
		e.clock:After(skill.HitAt, function()
			if e.running and current == mine then
				HeroPowers.Land(e, Players.LocalPlayer, skill, skill.Color, ax, az, ball, castId)
				HeroPowers.BeginStrike(e, ball, Players.LocalPlayer, skill, skill.Color)
			end
		end, castId)
	end
	function e.PlayCopied(_, _, skill: any, source: any, _): boolean -- see BreakoutEngine: a copied technique, staged as its own hero does it
		perform(skill, source, true)
		return true
	end

	local handle: any = { Engine = e }
	function handle.Cast(key: string): boolean
		if SkillShow.Active or e.clock:IsFrozen() or not e.running then
			return false
		end
		local hero = GameConfig.HeroById[heroId]
		local skill = hero.Skills[key]
		for i = #e.balls, 2, -1 do
			e.balls[i].part:Destroy()
			table.remove(e.balls, i)
		end
		if e:Standing() < 14 then -- the last few skills cleared the street: set it up again for this one
			e:Layout()
		end
		perform(skill, hero, false)
		return true
	end
	-- The scene of a pair's fusion, for a street opened with both of them. `over` runs when it has ended or was cut off.
	function handle.Fuse(pair: Fusion.FusionPair, over: () -> ())
		local heroes = { GameConfig.HeroById[pair.A], GameConfig.HeroById[pair.B] }
		local hitAt, duration = 4.1, 5
		local members = {}
		for i, b in { e.balls[1], e.balls[2] } do
			members[i] = { HeroId = heroes[i].Id, Seat = i, BallId = b.id, BallPosition = b.part.Position }
		end
		local move: any = { Tier = 2, Hits = { { At = hitAt } }, Kanji = pair.Kanji, Name = pair.Name, Color = pair.Color }
		current = {
			Fusion = { Id = pair.Scene or pair.Id, Tier = 2, Beats = { hitAt }, Members = members },
			Titles = Fusion.Titles(move, heroes), HeroId = pair.A, SkillKey = "F", SkillId = pair.Id, Name = pair.Name, Kanji = pair.Kanji,
			Duration = duration, HitAt = hitAt, BallId = members[1].BallId, BallPosition = members[1].BallPosition,
			BossPosition = GameConfig.Boss.ShadowShogun.Position, Color = pair.Color, SecondaryColor = heroes[1].SecondaryColor,
			PlayerName = "", UserId = 0, Chain = 1,
		}
		e.clock:Freeze(duration)
		task.spawn(function()
			(FX :: any).PlayCutscene(current)
			over()
		end)
	end
	function handle.InCutscene(): boolean
		return CameraRig.Override ~= nil
	end
	function handle.Close()
		if not e.running then
			return
		end
		e.running = false
		if current then
			current.Stop = true -- the scene lets go of the camera on its next frame
		end
		conn:Disconnect()
		veil(false)
		for _, b in e.blocks do
			b.destroyed = true
			b.part:Destroy()
		end
		for _, b in e.balls do
			b.part:Destroy()
		end
		CameraRig.Preview = false
		FX.Settle()
	end
	return handle
end

return SkillPreview