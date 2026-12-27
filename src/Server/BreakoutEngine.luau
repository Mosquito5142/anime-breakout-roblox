--!strict
-- Server-authoritative 60Hz analytical 2D-on-XZ Breakout physics engine (Plan v2).
-- Balls are plain spheres here; clients draw them as hero characters from the Hero/Mode attributes.
-- A skill with a cutscene freezes the match for skill.CastTime while clients play it, then lands at HitAt.
-- Solo that is every skill. In a team only R has one, and they queue up; Q and E land without stopping anybody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Fusion = require(Shared:WaitForChild("Fusion"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Awakening = require(ReplicatedStorage.Shared:WaitForChild("Awakening"))
local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local MatchClock = require(Shared:WaitForChild("MatchClock"))
local TeamRules = require(Shared:WaitForChild("TeamRules"))
local UltimateQueue = require(script.Parent:WaitForChild("UltimateQueue"))
local FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))
local TeamFusion = require(script.Parent:WaitForChild("TeamFusion"))

local BreakoutEngine = {}
BreakoutEngine.__index = BreakoutEngine

local MAX_TOTAL_BALLS = 50
local ENERGY_BLOCK_GAIN = 25
local BOSS_HIT_COOLDOWN = 0.16
local PIERCE_BLOCK_COOLDOWN = 0.18
local DANCE_HIT_COOLDOWN, DANCE_HIT_SHARE = 0.4, 0.3 -- PolearmFighter R comes back at the boss again and again: many small cuts
local HOMING_HIT_COOLDOWN = 0.9 -- a homing ball keeps coming back up to the boss: not every pass is a hit
local HITSTOP_TIMESCALE = 0.06
local QUICK_CAST = 0.25 -- a team's Q and E connect this long after the key
local BLOCK_FLIP = CFrame.Angles(0, math.pi, 0)

export type PlayerPaddleState = {
	player: Player,
	seat: number,
	x: number,
	z: number,
	width: number,
	depth: number,
	energy: number,
	isDashing: boolean,
	dashIFramesUntil: number,
	dashCooldownUntil: number,
	dashAllowance: number?,
	lastInputAt: number?,
	slowUntil: number,
	stunUntil: number,
	style: any,
	heroId: string,
	awakenLevel: number?, -- 0 .. 6, read from the save when the raid starts
	hero: any,
	paddlePart: BasePart?,
	weaponModel: Model?,
}

export type EngineCallbacks = {
	-- `team`: a fusion's damage belongs to all of them
	onBossDamaged: (damage: number, attacker: Player?, hitPos: Vector3, team: { Player }?) -> (),
	bossHP: (() -> number)?,
	-- somebody sent a friend's ball back up; ownerDistance: how far its owner's shield was from it
	onPass: ((player: Player, ownerDistance: number) -> ())?,
	onCount: ((player: Player, what: string) -> ())?, -- "casts" or "blocks", for the daily quests
	onDefeat: () -> (),
}

type BlockObj = {
	id: number,
	typeId: string,
	hp: number,
	maxHP: number,
	x: number,
	z: number,
	halfW: number,
	halfD: number,
	part: BasePart,
	accentPart: BasePart?,
	destroyed: boolean,
	brittleUntil: number?,
	brittleMult: number?, -- nil: x1.5. An awakened Snow Dance Soul Maiden: x1.75
	bigBang: any?,
	ward: boolean?, -- takes one hit for the block (LV3)
	onBreak: (() -> ())?,
}

type BallObj = {
	id: number,
	x: number,
	z: number,
	vx: number,
	vz: number,
	speed: number,
	radius: number,
	baseRadius: number,
	isClone: boolean,
	piercing: boolean,
	owner: Player?, -- whose hero it is; never changes
	lastHitBy: Player?, -- who gets the energy and the damage
	superchargedUntil: number,
	boostColor: Color3?, -- seat colour of whoever passed it
	expiresAt: number?,
	lastBossHitAt: number,
	pierceCooldowns: { [number]: number },
	part: BasePart,
	light: PointLight?,
	style: any,
	customColor: Color3?,
	-- Plan v2 Ball-Transform state
	transformBehavior: string?,
	transformVfx: string?,
	transformUntil: number,
	transformColor: Color3?,
	transformDamageMult: number,
	transformSpeedMult: number,
	transformRadius: number,
	transformHitsLeft: number,
	transformTickAt: number,
	transformVfxAt: number,
	steerAt: number,
	blinkAt: number?, -- the steam form: when it blinks on, see HeroPowers.BlinkReach
	blinkTo: any?, -- the block it goes for next, nil: the boss
	blinkRound: number?,
	blinkDive: boolean?, -- ต่อยบอสแล้วกำลังดิ่งลงหาไม้ ไม่เลี้ยวกลับจนกว่าจะรับทัน
	skipBlocks: boolean?, -- SpinningCaptain E/R: โหนสลิงข้ามบล็อก ไม่ชนบล็อกเลย
	giantFall: boolean?, -- WallBreaker Q: ต่อยบอสแล้วกำลังร่วงบดบล็อกลงหาไม้
	highRiskBuff: boolean?, -- ร่างบัฟเสี่ยงสูง: ขาลงเร็วขึ้น ดู HeroPowers.RiskSpeed
	catchBoostMult: number?, -- รับบอลบัฟทันแล้ว: ดาเมจบอลคูณเท่านี้จนจบร่าง
	heldUntil: number?, -- waiting inside a gate (LV3)
	gateAt: number?, -- when it last went through one
	fireBuffUntil: number?,
	fusionFireUntil: number?, -- lit by a pair's hearth: +1 to blocks, see FusionSpecials
	fusionPierceUntil: number?, -- goes through blocks after a pair's fusion
	fusionSurge: number?, -- faster after a pair's crater, until fusionSurgeUntil
	fusionSurgeUntil: number?,
	fusionSavedAt: number?, -- when a pair's wheel last caught it
	fusionWetAt: number?, -- when it last let lightning out of a pair's water
	fusionArmorUntil: number?, -- flung by a pair's reel: goes through armour and breaks it
	fusionLeader: any?, -- a pair's shadow: the ball it runs after, see FusionSpecials.StepShadow
	fusionTrack: any?, -- where that ball has been
	noTeamGauge: boolean?, -- nothing it does fills the team's gauge
	fusionBlockDmg: number?, -- a pair's clone: always this much to a block, whatever its owner's orb does
	antiMagicUntil: number?,
	wavePath: any?,
	figure8: any?,
	thunderVertical: any?,
	orbitLoop: any?,
	skillMult: number?, -- the awakening of whoever cast its form, for what the form does to the street
	awWarp: any?, -- strikes once more when its form has run out, see HeroPowers.EndForm
}

local VALID_SKILL_SLOTS: { [string]: boolean } = {
	Q = true,
	E = true,
	R = true,
}

local LEGACY_SKILL_KEY_MAP: { [string]: string } = {
	MirrorCloneBarrage = "Q",
	SolarWaveBeam = "E",
	GatheredStarOrb = "R",
}

local function getOrCreateArenaFolder(name: string): Folder
	local world = Workspace:FindFirstChild("World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "World"
		world.Parent = Workspace
	end

	local arena = world:FindFirstChild("Arena")
	if not arena then
		arena = Instance.new("Folder")
		arena.Name = "Arena"
		arena.Parent = world
	end

	local folder = arena:FindFirstChild(name)
	if folder and folder:IsA("Folder") then
		return folder
	end

	local newFolder = Instance.new("Folder")
	newFolder.Name = name
	newFolder.Parent = arena
	return newFolder
end

local function circleIntersectsAABB(cx: number, cz: number, r: number, bx: number, bz: number, halfW: number, halfD: number): (boolean, number, number)
	local closestX = math.clamp(cx, bx - halfW, bx + halfW)
	local closestZ = math.clamp(cz, bz - halfD, bz + halfD)
	local dx = cx - closestX
	local dz = cz - closestZ
	local distSq = dx * dx + dz * dz
	return distSq <= r * r, dx, dz
end

local function resolveHeroSkill(hero: any, skillKeyOrId: string): any?
	if not hero or not hero.Skills then
		return nil
	end

	if hero.Skills[skillKeyOrId] then
		return hero.Skills[skillKeyOrId]
	end

	local mappedKey = LEGACY_SKILL_KEY_MAP[skillKeyOrId]
	if mappedKey and hero.Skills[mappedKey] then
		return hero.Skills[mappedKey]
	end

	for _, key in ipairs({ "Q", "E", "R" }) do
		local sk = hero.Skills[key]
		if sk and sk.Id == skillKeyOrId then
			return sk
		end
	end

	return nil
end

function BreakoutEngine.new(playerStates: { [Player]: PlayerPaddleState }, callbacks: EngineCallbacks, rules: TeamRules.Rules)
	local self = setmetatable({}, BreakoutEngine)

	self.playerStates = playerStates
	self.callbacks = callbacks
	self.running = false
	self.heartbeatConn = nil :: RBXScriptConnection?

	self.blocksFolder = getOrCreateArenaFolder("Blocks")
	self.ballsFolder = getOrCreateArenaFolder("Balls")
	self.effectsFolder = getOrCreateArenaFolder("Effects")

	self.arenaOrigin = GameConfig.ARENA_ORIGIN
	self.halfWidth = GameConfig.ARENA_WIDTH * 0.5
	self.halfDepth = GameConfig.ARENA_DEPTH * 0.5
	self.ballY = self.arenaOrigin.Y + GameConfig.BALL_RADIUS + 0.25
	self.blockY = self.arenaOrigin.Y + 1.3

	self.blocks = {} :: { BlockObj }
	self.balls = {} :: { BallObj }

	self.carsInAir = 0
	self.nextBlockId = 1
	self.nextBallId = 1

	self.rules = rules
	self.hearts = rules.Hearts
	self.maxHearts = rules.Hearts
	self.combo = 0
	self.teamGauge = 0
	self.pendingBalls = {} :: { [Player]: number } -- match time at which a player's ball comes (back) into play
	self.hitstopUntil = 0
	self.pace = 0 -- extra ball speed earned by keeping the rally alive
	self.clock = MatchClock.new() -- every gameplay timer runs on this, never on os.clock
	self.singularities = {} :: { any }
	self.powers = {} :: { [string]: any } -- lasting roster powers, see HeroPowers
	self.queue = UltimateQueue.new() -- a team's R techniques
	self.heldKeys = {} :: { [Player]: string } -- Q or E pressed during somebody's scene, used when it ends
	self.landing = 0 -- quick casts between key and impact
	self.fusion = TeamFusion.new(self) -- the F technique
	self.watchers = {} :: { [Player]: boolean } -- people in the lobby who asked to look on, see MatchManager
	self.fusionState = nil :: any -- what a pair's special left behind, see FusionSpecials

	return self
end

-- Scenes, effects and warnings of the match go to the people in it. Never FireAllClients: the others on this server
-- are standing in the lobby. Those who chose to watch get the effects and warnings, never a cutscene.
function BreakoutEngine:FireMatch(remote: RemoteEvent, ...: any)
	for player in pairs(self.playerStates) do
		if player.Parent == Players then
			remote:FireClient(player, ...)
		end
	end
	if remote == Remotes.CutsceneEvent then
		self.scene = (...) -- its name is all a watcher is told
		return
	end
	for player in self.watchers do
		if player.Parent == Players and not self.playerStates[player] then
			remote:FireClient(player, ...)
		end
	end
end

function BreakoutEngine:FreezeForCutscene(duration: number): number
	return self.clock:Freeze(duration)
end

function BreakoutEngine:IsFrozen(): boolean
	return self.clock:IsFrozen()
end

-- ตรวจว่าอยู่ในช่วงหยุดเวลา (StarDelinquent R / Golden Night Lord R) หรือไม่: หยุดเฉพาะบอสกับโปรเจกไทล์ บอลยังวิ่งต่อ
function BreakoutEngine:IsTimeStopped(): boolean
	return self.powers._timeStopUntil ~= nil and self.clock:Now() < self.powers._timeStopUntil
end

-- No technique of the players is on its way, waiting for its turn, or only just over.
function BreakoutEngine:IsCalm(): boolean
	if self.landing > 0 or #self.queue.list > 0 or self.clock:Now() - self.queue.endedAt < 1.2 then
		return false
	end
	for _, ball in self.balls do
		if ball.strike ~= nil then
			return false
		end
	end
	return true
end

function BreakoutEngine:ApplyHitstop(duration: number)
	local targetUntil = self.clock:Now() + duration
	if targetUntil > self.hitstopUntil then
		self.hitstopUntil = targetUntil
	end
end

function BreakoutEngine:GetActiveBlockCount(): number
	local count = 0
	for _, b in ipairs(self.blocks) do
		if not b.destroyed then
			count += 1
		end
	end
	return count
end

function BreakoutEngine:DeductHeart(amount: number)
	if not self.running or amount <= 0 then
		return
	end
	self.hearts = math.max(0, self.hearts - amount)
	self.combo = 0
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	self:FireMatch(vfxEvent, "HeartLost", {
		Hearts = self.hearts,
		MaxHearts = self.maxHearts,
	})
	if self.hearts <= 0 then
		self.callbacks.onDefeat()
	elseif HeroPowers.TryAutoHeal then
		self.clock:After(0.35, function()
			if self.running then
				HeroPowers.TryAutoHeal(self)
			end
		end)
	end
end

function BreakoutEngine:HealHeart(amount: number)
	if not self.running or amount <= 0 or self.hearts >= self.maxHearts then
		return
	end
	self.hearts = math.min(self.maxHearts, self.hearts + amount)
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	self:FireMatch(vfxEvent, "HeartRestored", {
		Hearts = self.hearts,
		MaxHearts = self.maxHearts,
	})
	self:FireMatch(vfxEvent, "Power", {
		Kind = "ring",
		Position = Vector3.new(self.arenaOrigin.X, self.arenaOrigin.Y + 2, self.arenaOrigin.Z),
		Radius = 18,
		Color = Color3.fromRGB(92, 238, 172),
	})
end

function BreakoutEngine:Start()
	if self.running then
		return
	end
	self.running = true
	self.pace = 0

	self:ClearArenaObjects()
	self:SpawnInitialLayout()
	for player, pState in pairs(self.playerStates) do
		if pState.seat == 1 then
			self:SpawnPrimaryBall(player)
		else
			self.pendingBalls[player] = (pState.seat - 1) * TeamRules.LAUNCH_GAP
		end
	end

	self.heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		if not self.running then
			return
		end
		self:Step(dt)
	end)
end

-- Somebody left mid-match: their ball and shield go with them, and it costs the team nothing.
function BreakoutEngine:RemovePlayer(player: Player)
	self.pendingBalls[player] = nil
	self.heldKeys[player] = nil
	self.queue:Cancel(player)
	self.fusion:Remove(player)
	for i = #self.balls, 1, -1 do
		if self.balls[i].owner == player then
			self.balls[i].part:Destroy()
			table.remove(self.balls, i)
		end
	end
end

function BreakoutEngine:Stop()
	self.running = false
	if self.heartbeatConn then
		self.heartbeatConn:Disconnect()
		self.heartbeatConn = nil
	end
	self.clock:Clear()
	self.queue:Clear()
	self.fusion:Clear()
	self:ClearArenaObjects()
end

-- `ended`: ร่างจบเองตามเวลา/ครบจำนวนฟัน (HeroPowers.EndForm) ไม่ใช่ล้างเพื่อเริ่มท่าใหม่ -> ส่งบอลลงมาหาไม้
function BreakoutEngine:ClearBallTransform(ball: BallObj, ended: boolean?)
	ball.transformBehavior = nil
	ball.transformVfx = nil
	ball.transformUntil = 0
	ball.transformColor = nil
	ball.transformDamageMult = 1.0
	ball.transformSpeedMult = 1.0
	ball.transformRadius = 0
	ball.transformHitsLeft = 0
	ball.piercing = false
	ball.wavePath = nil
	ball.figure8 = nil
	ball.thunderVertical = nil
	ball.bladeDance = nil
	ball.highRiskBuff, ball.catchBoostMult, ball.blinkDive = nil, nil, nil
	ball.giantFall = nil
	ball.skipBlocks = ended and ball.skipBlocks or nil -- สลิงหมดกลางดงบล็อก: ร่วงพ้นลงมาถึงไม้ก่อนค่อยชนบล็อกได้อีก
	ball.blinkAt, ball.blinkTo, ball.blinkRound = nil, nil, nil -- ร่างไอน้ำจบแล้วต้องไม่เหลือสถานะวาร์ปค้าง
	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh, ball.awShock = nil, nil, nil, nil, nil
	ball.radius = ball.baseRadius
	ball.part:SetAttribute("Mode", "")

	if ball.part and ball.part.Parent then
		ball.part.Size = Vector3.new(ball.radius * 2, ball.radius * 2, ball.radius * 2)
		local restoreColor = ball.customColor or ball.style.Color
		ball.part.Color = restoreColor
		if ball.light then
			ball.light.Color = restoreColor
			ball.light.Range = ball.isClone and 12 or 20
			ball.light.Brightness = ball.isClone and 1.6 or 2.8
		end
	end
	if ended then
		HeroPowers.DropToPaddle(ball)
	end
end

function BreakoutEngine:ClearArenaObjects()
	for _, block in ipairs(self.blocks) do
		if block.part then
			block.part:Destroy()
		end
	end
	table.clear(self.blocks)

	for _, ball in ipairs(self.balls) do
		if ball.part then
			ball.part:Destroy()
		end
	end
	table.clear(self.balls)
	table.clear(self.singularities)
	table.clear(self.powers)

	self.blocksFolder:ClearAllChildren()
	self.ballsFolder:ClearAllChildren()
end

function BreakoutEngine:UpdateBlockCFrame(block: BlockObj)
	if not block.part or not block.part.Parent then
		return
	end
	local extra = block :: any
	local cf = CFrame.new(self.arenaOrigin.X + block.x, (extra.baseY or self.blockY) + (extra.lift or 0), self.arenaOrigin.Z + block.z)
	if extra.turn then
		cf *= extra.turn
	end
	local worn = 1 - block.hp / block.maxHP -- battered blocks sit crooked
	block.part.CFrame = cf * CFrame.Angles(0, worn * 0.22, worn * 0.16)
	if block.accentPart and block.accentPart.Parent then
		block.accentPart.CFrame = cf * BLOCK_FLIP * CFrame.new(block.accentPart:GetAttribute("C") :: Vector3) * BLOCK_FLIP
	end
end

function BreakoutEngine:CreateBlock(typeId: string, x: number, z: number, mesh: string?, yaw: number?): BlockObj
	local cfg = GameConfig.BlockTypes[typeId] or GameConfig.BlockTypes.Normal
	local size: Vector3 = cfg.Size

	local src = (mesh and Kit:FindFirstChild(mesh) or Kit:FindFirstChild("Block_" .. typeId) or Kit.Block_Normal) :: BasePart
	local part: BasePart
	if cfg.Actor then
		part = Instance.new("Part")
		part.Size, part.Transparency = size, 1
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
		part:SetAttribute("Actor", typeId)
		part:SetAttribute("HP", cfg.MaxHP)
		part:SetAttribute("MaxHP", cfg.MaxHP)
	else
		part = src:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end
	part.Name = string.format("Block_%s_%d", typeId, self.nextBlockId)
	part.CastShadow = not cfg.Actor
	part.CFrame = CFrame.new(self.arenaOrigin.X + x, self.blockY, self.arenaOrigin.Z + z)
	local glowSrc = Kit:FindFirstChild("Block_" .. typeId .. "_Glow")
	local accent: BasePart? = nil
	if glowSrc then
		local glow = glowSrc:Clone() :: BasePart
		glow.Name = "Accent"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanTouch = false
		glow.CanQuery = false
		glow.CFrame = part.CFrame
		glow.Parent = part
		accent = glow
	end
	part.Parent = self.blocksFolder

	local block: BlockObj = {
		id = self.nextBlockId,
		typeId = typeId,
		hp = cfg.MaxHP,
		maxHP = cfg.MaxHP,
		x = x,
		z = z,
		halfW = size.X * 0.5,
		halfD = size.Z * 0.5,
		part = part,
		accentPart = accent,
		destroyed = false,
	}
	if cfg.Actor then
		(block :: any).baseY = self.arenaOrigin.Y + size.Y / 2
	elseif mesh then -- a prop standing in for a block: modelled at its own scale, resting on the ground
		part.Size = src.Size * GameConfig.CAR_SCALE
		;(block :: any).turn = CFrame.Angles(0, yaw or 0, 0)
		;(block :: any).baseY = self.arenaOrigin.Y + part.Size.Y / 2
	end
	self.nextBlockId += 1
	table.insert(self.blocks, block)
	self:UpdateBlockCFrame(block)
	return block
end

function BreakoutEngine:SpawnInitialLayout()
	local cols = 8
	local spacingX = 6.4
	local startX = -((cols - 1) * spacingX) * 0.5
	local rowDefs = {
		{ z = -19, pattern = { "Armored", "Armored", "Bomb", "Armored", "Armored", "Bomb", "Armored", "Armored" } },
		{ z = -14.5, pattern = { "Normal", "Energy", "Normal", "Armored", "Armored", "Normal", "Energy", "Normal" } },
		{ z = -10, pattern = { "Normal", "Normal", "Bomb", "Normal", "Normal", "Bomb", "Normal", "Normal" } },
		{ z = -5.5, pattern = { "Energy", "Normal", "Normal", "Energy", "Energy", "Normal", "Normal", "Energy" } },
		{ z = -1, pattern = { "Normal", "Normal", "Normal", "Normal", "Normal", "Normal", "Normal", "Normal" } },
	}

	for _, row in ipairs(rowDefs) do
		for c = 1, cols do
			local x = startX + (c - 1) * spacingX
			local blockType = row.pattern[c] or "Normal"
			self:CreateBlock(blockType, x, row.z)
		end
	end
end

-- A free spot in the open middle of the street for something the boss throws, or nil.
function BreakoutEngine:FindObstacleSpot(halfW: number, halfD: number): (number?, number?)
	local cars = 0
	for _, b in ipairs(self.blocks) do
		if not b.destroyed and GameConfig.BlockTypes[b.typeId].Obstacle then
			cars += 1
		end
	end
	cars += self.carsInAir
	if cars >= GameConfig.CAR_MAX then
		return nil, nil
	end
	for _ = 1, 24 do
		local x = math.random(-20, 20)
		local z = math.random() * (GameConfig.CAR_MAX_Z - GameConfig.CAR_MIN_Z) + GameConfig.CAR_MIN_Z
		local free = true
		for _, b in ipairs(self.blocks) do
			if not b.destroyed and math.abs(b.x - x) < b.halfW + halfW + 0.8 and math.abs(b.z - z) < b.halfD + halfD + 0.8 then
				free = false
				break
			end
		end
		if free then
			return x, z
		end
	end
	return nil, nil
end

-- Props a boss calls in stand between the boss and the open middle, where cars, ice and gates go.
local PROP_MIN_Z, PROP_MAX_Z, PROP_GAP, PROP_LANE = -20, 7, 1.1, 9
function BreakoutEngine:PropFits(x: number, z: number, size: Vector3): boolean
	for _, b in self.blocks do
		if not b.destroyed and math.abs(b.x - x) < b.halfW + size.X / 2 + PROP_GAP and math.abs(b.z - z) < b.halfD + size.Z / 2 + PROP_GAP then
			return false
		end
	end
	for _, g in (self :: any).portals or {} do
		if math.abs(g.x - x) < 5 + size.X / 2 and math.abs(g.z - z) < 5 + size.Z / 2 then
			return false
		end
	end
	return true
end

-- Free spots for these block types, { type, x, z }; fewer when there is no room. One lane from the players to the
-- boss is never built over: the one with the least in it, so once a lane is open one always stays open.
function BreakoutEngine:FindPropSpots(types: { string }): { { any } }
	local lane, least = 0, math.huge
	for _ = 1, 16 do
		local x = math.random(-25, 25)
		local n = 0
		for _, b in self.blocks do
			if not b.destroyed and math.abs(b.x - x) < b.halfW + PROP_LANE / 2 then
				n += 1
			end
		end
		if n < least then
			lane, least = x, n
		end
	end
	local spots: { { any } } = {}
	for _, id in types do
		local size: Vector3 = GameConfig.BlockTypes[id].Size
		for _ = 1, 30 do
			local reach = self.halfWidth - size.X / 2 - 0.6
			local x = math.random() * reach * 2 - reach
			local z = math.random() * (PROP_MAX_Z - PROP_MIN_Z) + PROP_MIN_Z
			local free = math.abs(x - lane) >= (PROP_LANE + size.X) / 2 and self:PropFits(x, z, size)
			for _, s in spots do
				local other: Vector3 = GameConfig.BlockTypes[s[1]].Size
				free = free and (math.abs(s[2] - x) >= (size.X + other.X) / 2 + PROP_GAP or math.abs(s[3] - z) >= (size.Z + other.Z) / 2 + PROP_GAP)
			end
			if free then
				table.insert(spots, { id, x, z })
				break
			end
		end
	end
	return spots
end

-- A thrown car has landed: from now on it is an obstacle like any other block.
function BreakoutEngine:LandCar(x: number, z: number, mesh: string, yaw: number)
	self:Drop("Car", x, z, mesh, yaw)
end

-- What is left of somebody's shield: 1 is all of it.
function BreakoutEngine:SetShield(pState: PlayerPaddleState, share: number)
	local width = self.rules.PaddleWidth * share
	local stretch = Vector3.new(width / pState.width, 1, 1)
	pState.width = width
	local bar = (pState :: any).paddlePart
	if bar then
		bar.Size *= stretch
		bar.Glow.Size *= stretch
	end
end

-- Puts a block into a running match.
function BreakoutEngine:Drop(typeId: string, x: number, z: number, mesh: string?, yaw: number?): BlockObj?
	if not self.running then
		return nil
	end
	local cfg = GameConfig.BlockTypes[typeId]
	-- whatever it lands on is moved out of the way first: balls are never caught inside it
	for _, ball in ipairs(self.balls) do
		if math.abs(ball.x - x) < cfg.Size.X / 2 + ball.radius and math.abs(ball.z - z) < cfg.Size.Z / 2 + ball.radius then
			ball.z = z - cfg.Size.Z / 2 - ball.radius - 0.1
			ball.vz = -math.abs(ball.vz)
		end
	end
	return self:CreateBlock(typeId, x, z, mesh, yaw)
end

function BreakoutEngine:CreateBall(x: number, z: number, vx: number, vz: number, isClone: boolean, owner: Player?, expiresAt: number?, customColor: Color3?): BallObj?
	if #self.balls >= MAX_TOTAL_BALLS then
		return nil
	end

	local style = GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	if owner and self.playerStates[owner] and self.playerStates[owner].style then
		style = self.playerStates[owner].style
	end

	local baseRadius = GameConfig.BALL_RADIUS * (isClone and 0.68 or (style.RadiusMult or 1.0))
	local baseSpeed = GameConfig.BALL_BASE_SPEED * (style.SpeedMult or 1.0)
	local ballColor = customColor or style.Color

	local mag = math.sqrt(vx * vx + vz * vz)
	if mag < 0.001 then
		vx = 0.25
		vz = -1
		mag = math.sqrt(vx * vx + vz * vz)
	end
	vx = (vx / mag) * baseSpeed
	vz = (vz / mag) * baseSpeed

	local part = Instance.new("Part")
	part.Name = isClone and ("CloneOrb_" .. tostring(self.nextBallId)) or ("PrimaryOrb_" .. tostring(self.nextBallId))
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(baseRadius * 2, baseRadius * 2, baseRadius * 2)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = ballColor
	part.Transparency = isClone and 0.15 or 0
	part.CFrame = CFrame.new(self.arenaOrigin.X + x, self.arenaOrigin.Y + baseRadius + 0.25, self.arenaOrigin.Z + z)
	local ownerState = owner and self.playerStates[owner]
	part:SetAttribute("BallId", self.nextBallId)
	part:SetAttribute("Hero", ownerState and ownerState.heroId or GameConfig.STARTER_HERO)
	part:SetAttribute("Mode", "")
	if owner and ownerState then
		part:SetAttribute("OwnerId", owner.UserId)
		part:SetAttribute("OwnerName", owner.DisplayName)
		part:SetAttribute("Seat", ownerState.seat)
		if not isClone then
			part:SetAttribute("Awaken", ownerState.awakenLevel or 0)
		end
	end

	part.Parent = self.ballsFolder

	local light = Instance.new("PointLight")
	light.Color = ballColor
	light.Range = isClone and 10 or 14
	light.Brightness = isClone and 0.8 or 1.2
	light.Parent = part

	local ball: BallObj = {
		id = self.nextBallId,
		x = x,
		z = z,
		vx = vx,
		vz = vz,
		speed = baseSpeed,
		radius = baseRadius,
		baseRadius = baseRadius,
		isClone = isClone,
		piercing = false,
		owner = owner,
		lastHitBy = owner,
		superchargedUntil = 0,
		expiresAt = expiresAt,
		lastBossHitAt = 0,
		pierceCooldowns = {},
		part = part,
		light = light,
		style = style,
		customColor = customColor,
		transformBehavior = nil,
		transformVfx = nil,
		transformUntil = 0,
		transformColor = nil,
		transformDamageMult = 1.0,
		transformSpeedMult = 1.0,
		transformRadius = 0,
		transformHitsLeft = 0,
		transformTickAt = 0,
		transformVfxAt = 0,
		steerAt = 0,
	}
	self.nextBallId += 1
	table.insert(self.balls, ball)
	return ball
end

function BreakoutEngine:SpawnPrimaryBall(owner: Player): BallObj?
	local spawnX = self.playerStates[owner].x

	local angle = math.rad(math.random(-24, 24))
	if math.abs(angle) < math.rad(8) then
		angle = math.rad(14)
	end
	local vx = math.sin(angle)
	local vz = -math.cos(angle)
	return self:CreateBall(spawnX, GameConfig.PADDLE_Z - 4.5, vx, vz, false, owner, nil, nil)
end

-- The ball a cast belongs to: always the player's own, whoever touched it last. nil while it is not in play.
function BreakoutEngine:GetPrimaryBall(player: Player): BallObj?
	for _, b in ipairs(self.balls) do
		if not b.isClone and b.owner == player then
			return b
		end
	end
	return nil
end

-- Shields may overlap: the ball goes to the one whose middle is closest, and to its owner on a tie.
function BreakoutEngine:FindReceiver(ball: BallObj): Player?
	local best: Player?, bestDist = nil, math.huge
	for player, pState in pairs(self.playerStates) do
		if circleIntersectsAABB(ball.x, ball.z, ball.radius, pState.x, pState.z, pState.width * 0.5, pState.depth * 0.5) then
			local dist = math.abs(ball.x - pState.x)
			if dist < bestDist - 0.01 or (dist <= bestDist + 0.01 and player == ball.owner) then
				best, bestDist = player, dist
			end
		end
	end
	return best
end

function BreakoutEngine:FindNearestBlock(x: number, z: number, excludeBlockId: number?): BlockObj?
	local best: BlockObj? = nil
	local bestDistSq = math.huge
	for _, block in ipairs(self.blocks) do
		if not block.destroyed and block.id ~= excludeBlockId then
			local dx = block.x - x
			local dz = block.z - z
			local dSq = dx * dx + dz * dz
			if dSq < bestDistSq then
				bestDistSq = dSq
				best = block
			end
		end
	end
	return best
end

function BreakoutEngine:SnapBallTowardBoss(ball: BallObj, speedScale: number)
	local bossPos = GameConfig.Boss.ShadowShogun.Position
	local dx = bossPos.X - self.arenaOrigin.X - ball.x
	local dz = bossPos.Z - self.arenaOrigin.Z - ball.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist > 0.01 then
		local spd = math.min(ball.speed * speedScale, self.rules.BallMax * 1.25)
		ball.vx = (dx / dist) * spd
		ball.vz = (dz / dist) * spd
	end
end

-- บอลหลักของผู้เล่นกำลังบินเองในร่างสกิล (ไม่ต้องรับด้วยไม้): เกจผู้เล่นและเกจทีมได้แค่ 25% · เล่นปกติได้เต็ม 100%
-- ระหว่างหยุดเวลา (StarDelinquent R / GoldenNightLord R) ทุกคนได้แค่ 5% กันใช้เวลาหยุดฟาร์มเกจวน
local FLIGHT_GAIN, TIME_STOP_GAIN = 0.25, 0.05
function BreakoutEngine:FlightGain(player: Player?): number
	if self:IsTimeStopped() then
		return TIME_STOP_GAIN
	elseif not player then
		return 1
	end
	local ball = self:GetPrimaryBall(player)
	return ball and HeroPowers.AutoFlight(ball, self.clock:Now()) and FLIGHT_GAIN or 1
end

-- Balls a skill has thrown in never fill the gauges: they would pay for the next cast on their own.
function BreakoutEngine:AddEnergy(player: Player?, amount: number)
	if amount <= 0 or self.helperTurn then
		return
	end
	if player and self.playerStates[player] then
		local st = self.playerStates[player]
		local mult = ((st.style and st.style.EnergyGainMult) or 1.0) * self:FlightGain(player)
		st.energy = math.min(GameConfig.ENERGY_MAX, st.energy + amount * mult)
	else
		for other, st in pairs(self.playerStates) do
			local mult = ((st.style and st.style.EnergyGainMult) or 1.0) * self:FlightGain(other)
			st.energy = math.min(GameConfig.ENERGY_MAX, st.energy + amount * mult)
		end
	end
end

function BreakoutEngine:AddTeamGauge(amount: number, player: Player?)
	if self.helperTurn or self.gaugeMuted then
		return
	end
	local styleMult = 1.0
	if player and self.playerStates[player] and self.playerStates[player].style then
		styleMult = self.playerStates[player].style.TeamSyncMult or 1.0
	end
	styleMult *= self:FlightGain(player)
	self.teamGauge = math.clamp(self.teamGauge + amount * self.rules.GaugeMult * styleMult, 0, GameConfig.TEAM_SYNC_MAX)
end

-- A ward takes one hit, whatever its strength, and is gone. The client draws it from the attribute.
function BreakoutEngine:SetWard(block: BlockObj, on: boolean)
	block.ward = on or nil
	block.part:SetAttribute("Ward", block.ward)
end

function BreakoutEngine:DamageBlock(block: BlockObj, damage: number, attacker: Player?, fromBomb: boolean?)
	if block.destroyed then
		return
	end
	local cfg = GameConfig.BlockTypes[block.typeId] or GameConfig.BlockTypes.Normal
	local kind = cfg.Kind or block.typeId
	if block.ward and not self._antiMagicHit then
		self:SetWard(block, false)
		self:AddEnergy(attacker, cfg.HitEnergy or 0)
		return
	end

	-- แรงกดดันราชา (Crimson Hair Captain Q): บล็อกทั้งสนามรับดาเมจ x2 และบล็อก Armored แตกในครั้งเดียว
	if self.powers._conquerorUntil and self.clock:Now() < self.powers._conquerorUntil then
		if kind == "Armored" then
			damage = math.max(damage * 2, block.hp)
		else
			damage *= 2
		end
	end

	-- พลังต้านเวท (Shouting Anti-Magic Boy Q/R): ทำลายบล็อก Armored ทันทีไม่สน HP ที่เหลือ
	if self._antiMagicHit and kind == "Armored" then
		damage = math.max(damage, block.hp)
	end

	-- บล็อกเปราะ (SnowMaiden Q/E/R): รับดาเมจจากทุกแหล่ง x1.5 (ทำงานร่วมกับ frozen ได้ไม่ชนกัน)
	if block.brittleUntil and self.clock:Now() < block.brittleUntil then
		damage *= block.brittleMult or 1.5
	end
	damage = HeroPowers.MarkedHit(self, block, damage)

	block.hp -= damage
	if kind == "Armored" and FusionSpecials.IsCracked(self, block) then
		block.hp = math.min(block.hp, 1) -- cracked armour is gone with the first hit
	end
	local worldPos = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z)

	if block.hp <= 0 then
		block.destroyed = true
		if block.part then
			block.part:Destroy()
		end

		HeroPowers.BlockBroken(self, block, attacker)
		if not self.running then
			return
		end
		if block.onBreak then
			block.onBreak()
		end
		self.combo += 1
		if attacker and self.callbacks.onCount then
			self.callbacks.onCount(attacker, "blocks")
		end
		-- บล็อก Energy ที่ถูกมีดของ Golden Night Lord ปักไว้จะไม่ให้พลังงานเพิ่ม
		local energyAward = (kind == "Energy") and (block.pinned and 0 or ENERGY_BLOCK_GAIN) or (cfg.EnergyGain or 4)
		local inDomeBlk = HeroPowers.GetSurgeonDome and HeroPowers.GetSurgeonDome(self, block) ~= nil or false
		self:AddEnergy(attacker, energyAward * (inDomeBlk and 1.3 or 1.0) * FusionSpecials.GetEnergyDropMult(self))
		FusionSpecials.OnBlockBroken(self, block)
		self:AddTeamGauge(cfg.TeamSyncGain or 2, attacker)
		if HeroPowers.AddHealCharge then
			HeroPowers.AddHealCharge(self, 3, inDomeBlk)
		end

		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		self:FireMatch(vfxEvent, "BlockBreak", {
			Position = worldPos,
			Color = cfg.Color,
			Damage = damage,
			BlockType = kind,
			IsBomb = block.typeId == "Bomb",
			Sliced = self.slicing == true,
		})

		if block.typeId == "Bomb" and not fromBomb then
			local blastRadius = cfg.BlastRadius or 10
			local blastDmg = cfg.BlastDamage or 2
			local blastRadiusSq = blastRadius * blastRadius

			for _, other in ipairs(self.blocks) do
				if not other.destroyed and other.id ~= block.id then
					local dx = other.x - block.x
					local dz = other.z - block.z
					if (dx * dx + dz * dz) <= blastRadiusSq then
						self:DamageBlock(other, blastDmg, attacker, true)
					end
				end
			end

			local bossPos = GameConfig.Boss.ShadowShogun.Position
			local bdx = (bossPos.X - self.arenaOrigin.X) - block.x
			local bdz = (bossPos.Z - self.arenaOrigin.Z) - block.z
			if (bdx * bdx + bdz * bdz) <= (blastRadius + 8) * (blastRadius + 8) then
				self.callbacks.onBossDamaged(50, attacker, worldPos)
				if not self.running then
					return
				end
			end
		end
	else
		self:AddEnergy(attacker, cfg.HitEnergy or 0)
		self:UpdateBlockCFrame(block)
		if cfg.Actor then
			block.part:SetAttribute("HP", block.hp)
		end
		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		self:FireMatch(vfxEvent, "BlockHit", {
			Position = worldPos,
			Color = cfg.AccentColor,
			Damage = damage,
		})
	end
end

-- `at`: the block it goes out from; without one, the ball
function BreakoutEngine:TriggerBalloonShockwave(ball: BallObj, at: BlockObj?)
	local cx, cz = at and at.x or ball.x, at and at.z or ball.z
	local shockRadius = ball.transformRadius > 0 and ball.transformRadius or 11
	local shockSq = shockRadius * shockRadius
	local worldPos = Vector3.new(self.arenaOrigin.X + cx, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + cz)

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	self:FireMatch(vfxEvent, "InflatedGiantForm", {
		Position = worldPos,
		Radius = shockRadius,
		Color = ball.transformColor or Color3.fromRGB(255, 230, 120),
	})

	for _, other in ipairs(self.blocks) do
		if not other.destroyed then
			local dx = other.x - cx
			local dz = other.z - cz
			if (dx * dx + dz * dz) <= shockSq then
				self:DamageBlock(other, HeroPowers.Share(2, ball.skillMult or 1), ball.lastHitBy, true)
				if not self.running then
					return
				end
			end
		end
	end

	HeroPowers.ShockPush(self, ball, shockRadius)

	local bossCfg = GameConfig.Boss.ShadowShogun
	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - cx
	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - cz
	if (bdx * bdx + bdz * bdz) <= (shockRadius + 8) * (shockRadius + 8) then
		self.callbacks.onBossDamaged(math.floor(45 * (ball.skillMult or 1) + 0.5), ball.lastHitBy, worldPos)
	end
end

-- Returns true when the technique was cast or, for a team's R, booked.
function BreakoutEngine:TriggerUltimate(player: Player, skillKeyOrId: string): boolean
	local team = self.rules.Team
	if not self.running or (self:IsFrozen() and not team) then
		return false
	end
	if type(skillKeyOrId) ~= "string" or not VALID_SKILL_SLOTS[skillKeyOrId] then
		return false
	end
	local pState = self.playerStates[player]
	if not pState then
		return false
	end

	local hero = pState.hero or GameConfig.HeroById[GameConfig.STARTER_HERO]
	local skill = resolveHeroSkill(hero, skillKeyOrId)
	if not skill then
		return false
	end
	if self:IsFrozen() and skill.Key ~= "R" then
		self.heldKeys[player] = skill.Key
		return false
	end

	if self.clock:Now() < pState.stunUntil and not skill.CastWhileStunned then
		return false
	end

	local cost = self:SkillCost(player, skill)
	if pState.energy < cost then
		return false
	end
	local primaryBall = self:GetPrimaryBall(player)
	if not primaryBall then
		return false -- nothing in play to cast from; the energy is kept
	end
	if team and skill.Key == "R" and not self.queue:Add(player, skill) then
		return false
	end
	pState.energy -= cost
	if skill.Key == "R" and self.callbacks.onCount then
		self.callbacks.onCount(player, "casts")
	end
	if not team then
		self:PlayScene(player, skill, primaryBall, 1)
	elseif skill.Key ~= "R" then
		self:QuickCast(player, skill, primaryBall)
	end
	return true
end

-- what this player pays: an awakened hero may cast for less
function BreakoutEngine:SkillCost(player: Player, skill: any): number
	local pState = self.playerStates[player]
	return pState and Awakening.SkillCost(pState.heroId or "", pState.awakenLevel or 0, skill) or skill.Cost
end

function BreakoutEngine:Refund(player: Player, skill: any)
	local pState = self.playerStates[player]
	if pState then
		pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + self:SkillCost(player, skill))
	end
end

-- A team's Q or E: no scene, the match runs on.
function BreakoutEngine:QuickCast(player: Player, skill: any, ball: BallObj)
	local pState = self.playerStates[player]
	local color: Color3 = skill.Color or pState.hero.Color
	self:FireMatch(Remotes.VFXEvent, "TeamCast", HeroPowers.Mark(self, player, {
		Position = ball.part.Position,
		BallId = ball.id,
		Color = color,
		HeroId = pState.hero.Id,
		Seat = pState.seat,
		Name = skill.Name,
	}))
	self.landing += 1
	self.clock:After(QUICK_CAST, function()
		self.landing -= 1
		if not self.running then
			return
		end
		if not ball.part.Parent then
			self:Refund(player, skill) -- it fell in that quarter second
			return
		end
		self:ClearBallTransform(ball)
		HeroPowers.EndStrike(ball)
		local aimX, aimZ = HeroPowers.Aim(self)
		self:LandSkill(player, skill, color, aimX, aimZ, ball, 0)
	end)
end

-- Team only: keys that waited for a scene to end, then the next booked technique.
function BreakoutEngine:StepCasts(now: number)
	local held = self.heldKeys
	self.heldKeys = {}
	for player, key in held do
		self:TriggerUltimate(player, key)
	end
	self.fusion:Step(now)
	if self.landing > 0 then
		return -- a quick cast is about to connect, let it
	end
	local striking = false
	for _, ball in self.balls do
		striking = striking or ball.strike ~= nil
	end
	local entry, chain = self.queue:Step(now, striking)
	if entry and entry.team then
		if not self.fusion:Start(entry.team, chain) then
			self.queue.chain -= 1 -- nothing was played
		end
		return
	end
	local ball = entry and self:GetPrimaryBall(entry.player)
	if entry and ball then
		self:PlayScene(entry.player, entry.skill, ball, chain)
	end
end

-- Holds the match for the skill's cutscene; it lands at HitAt. `chain`: how many techniques in a row this makes.
-- A technique the Haunted Ring Swordsman copied, staged just as `source` casts it. False in a team raid, where a
-- Q or E has no scene.
function BreakoutEngine:PlayCopied(player: Player, skill: any, source: any, ball: BallObj): boolean
	if self.rules.Team or not source or not self.playerStates[player] then
		return false
	end
	self:PlayScene(player, skill, ball, 1, source)
	return true
end

-- `source`: the hero a copied technique belongs to
function BreakoutEngine:PlayScene(player: Player, skill: any, primaryBall: BallObj, chain: number, source: any?)
	local hero = source or self.playerStates[player].hero
	if chain > 1 then
		local bonus = UltimateQueue.Bonus(chain)
		skill = table.clone(skill)
		skill.BossDamage = skill.BossDamage and skill.BossDamage * bonus
		skill.Power = (skill.Power or 1) * bonus
	end

	local behavior: string = skill.Behavior or ""
	local skillColor: Color3 = skill.Color or hero.Color
	local cutsceneEvent = Remotes.CutsceneEvent :: RemoteEvent

	local targetBossPos = GameConfig.Boss.ShadowShogun.Position

	self:ClearBallTransform(primaryBall) -- a new technique always starts from the normal form
	HeroPowers.EndStrike(primaryBall)
	-- the ball stays exactly where it is: the performer acts there and the technique leaves from there
	local ballWorldPos = Vector3.new(self.arenaOrigin.X + primaryBall.x, self.arenaOrigin.Y + primaryBall.radius + 0.25, self.arenaOrigin.Z + primaryBall.z)

	local castTime: number = skill.CastTime or 1.6
	local hitAt: number = skill.HitAt or castTime
	local aimX, aimZ = HeroPowers.Aim(self)
	local castId = self:FreezeForCutscene(castTime)

	self:FireMatch(cutsceneEvent, HeroPowers.Mark(self, player, {
		HeroId = hero.Id,
		HeroName = hero.Name,
		SkillKey = skill.Key,
		SkillId = skill.Id,
		Behavior = behavior,
		Name = skill.Name,
		Kanji = skill.Kanji,
		Duration = castTime,
		HitAt = hitAt,
		RadiusMult = skill.RadiusMult,
		BallId = primaryBall.id,
		BallPosition = ballWorldPos,
		AimPosition = Vector3.new(self.arenaOrigin.X + aimX, self.arenaOrigin.Y, self.arenaOrigin.Z + aimZ),
		BossPosition = targetBossPos,
		Color = skillColor,
		SecondaryColor = hero.SecondaryColor,
		PlayerName = player.Name,
		UserId = player.UserId,
		Chain = chain,
		Mimic = source ~= nil or nil,
	}))

	self.clock:After(hitAt, function()
		if self.running then
			self:LandSkill(player, skill, skillColor, aimX, aimZ, primaryBall, castId)
		end
	end, castId)
end

-- The one roster power that borrows the homing sprint physics.
local BALL_KIND = { LightningBladeDash = "BandanaDashSlash" }

function BreakoutEngine:BeginTransform(ball: BallObj, player: Player, skill: any, color: Color3, speedMult: number, damageMult: number)
	self:ClearBallTransform(ball)
	local kind = BALL_KIND[skill.Behavior]
	ball.transformBehavior = kind or skill.Behavior
	ball.transformVfx = kind and "HeroRush" or nil
	ball.transformUntil = self.clock:Now() + (skill.Duration or 4.5)
	ball.transformColor = color
	ball.transformSpeedMult = speedMult
	ball.transformDamageMult = damageMult
	ball.lastHitBy = player
	ball.steerAt = 0
	ball.part:SetAttribute("Mode", skill.Behavior)
	if ball.light then
		ball.light.Color = color
		ball.light.Range = 26
		ball.light.Brightness = 2.4
	end
	if ball.vz > 0 and not HeroPowers.PastPaddle(ball) then -- เลยไม้ไปแล้ว ร่างสกิลห้ามพลิกบอลกลับขึ้น
		ball.vz = -ball.vz -- never hand the ball back already falling
	end
end

-- Damages every block the test accepts. Returns false once the match has ended.
function BreakoutEngine:DamageWhere(player: Player, damage: number, test: (BlockObj) -> boolean): boolean
	for _, block in ipairs(self.blocks) do
		if not block.destroyed and test(block) then
			self:DamageBlock(block, damage, player, true)
			if not self.running then
				return false
			end
		end
	end
	return true
end

-- Applies a skill's gameplay effect once its cutscene connects.
function BreakoutEngine:LandSkill(player: Player, skill: any, color: Color3, aimX: number, aimZ: number, ball: BallObj, castId: number)
	if not ball.part.Parent then
		return
	end
	-- the flight at the boss starts when the cutscene lets go, whatever else the skill does
	self.clock:After(0, function()
		if self.running and ball.part.Parent then
			HeroPowers.BeginStrike(self, ball, player, skill, color)
		end
	end, castId)

	HeroPowers.Land(self, player, skill, color, aimX, aimZ, ball, castId)
end

function BreakoutEngine:StepSingularities(now: number, dt: number)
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
		for _, block in ipairs(self.blocks) do
			if not block.destroyed then
				local dx, dz = s.x - block.x, s.z - block.z
				local dist = math.sqrt(dx * dx + dz * dz)
				if dist <= s.radius then
					HeroPowers.Shove(self, block)
					if dist > 0.4 then
						-- accelerate inward with a little swirl
						local pull = math.min(dist, (8 + 14 * (1 - dist / s.radius)) * dt)
						block.x += dx / dist * pull - dz / dist * pull * 0.45
						block.z += dz / dist * pull + dx / dist * pull * 0.45
						self:UpdateBlockCFrame(block)
					end
					if crush and dist <= 3.6 then
						self:DamageBlock(block, HeroPowers.Share(2, s.mult or 1), s.owner, true)
						if not self.running then
							return
						end
					end
				end
			end
		end
	end
end

-- F: alone it plays at once, in a team it opens or joins the fusion window.
function BreakoutEngine:TriggerTeamSync(player: Player): boolean
	return self.fusion:Press(player)
end

-- LV3: self.portals is a pair of gates, { {x, z}, {x, z} }, while they are open. Into one, out of the other.
local GATE_HOLD, GATE_REST = 0.45, 1.2 -- seconds inside, and before the same ball can go through again
function BreakoutEngine:PassGate(ball: BallObj, now: number): boolean
	if now - (ball.gateAt or -99) < GATE_REST then
		return false
	end
	local r = GameConfig.Boss.Verdan.GateRadius
	for i, g in self.portals do
		if (ball.x - g.x) ^ 2 + (ball.z - g.z) ^ 2 < r * r then
			local out = self.portals[3 - i]
			ball.x, ball.z, ball.gateAt, ball.heldUntil = out.x, out.z, now, now + GATE_HOLD
			self:FireMatch(Remotes.VFXEvent, "GatePass", { From = i, BallId = ball.id })
			return true
		end
	end
	return false
end

function BreakoutEngine:HasPrimaryBall(): boolean
	for _, ball in ipairs(self.balls) do
		if not ball.isClone then
			return true
		end
	end
	return false
end

function BreakoutEngine:StepBallTransformAura(ball: BallObj, now: number, simDt: number)
	local behavior = ball.transformBehavior
	if not behavior then
		return
	end

	local worldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent

	if behavior == "SwordTornado" then
		-- Shred all blocks within tornado vortex radius every 0.16s
		local vortexR = ball.transformRadius > 0 and ball.transformRadius or 6.0
		local vortexSq = (vortexR + 2.2) * (vortexR + 2.2)

		if now >= ball.transformTickAt then
			ball.transformTickAt = now + 0.16
			for _, block in ipairs(self.blocks) do
				if not block.destroyed then
					local dx = block.x - ball.x
					local dz = block.z - ball.z
					if (dx * dx + dz * dz) <= vortexSq then
						self:DamageBlock(block, HeroPowers.Share(1, ball.skillMult or 1), ball.lastHitBy, false)
						if not self.running then
							return
						end
					end
				end
			end

			local bossCfg = GameConfig.Boss.ShadowShogun
			local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - ball.x
			local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - ball.z
			if (bdx * bdx + bdz * bdz) <= (vortexR + 8) * (vortexR + 8) then
				self.callbacks.onBossDamaged(math.floor(22 * (ball.skillMult or 1) + 0.5), ball.lastHitBy, worldPos)
				if not self.running then
					return
				end
			end
		end

	end
end

function BreakoutEngine:Step(dt: number)
	-- The whole match holds its breath while a cutscene plays
	self.clock:Advance(dt)
	if not self.running or self.clock:IsFrozen() then
		return
	end
	local now = self.clock:Now()
	dt = math.min(dt, 0.05)
	if self.rules.Team then
		self:StepCasts(now)
		if self.clock:IsFrozen() then
			return
		end
	end

	local simDt = dt
	if now < self.hitstopUntil then
		simDt = dt * HITSTOP_TIMESCALE
	end

	for player, at in pairs(self.pendingBalls) do
		if now >= at then
			self.pendingBalls[player] = nil
			if self.playerStates[player] and not self:GetPrimaryBall(player) then
				self:SpawnPrimaryBall(player)
			end
		end
	end

	self:StepSingularities(now, simDt)
	HeroPowers.Step(self, now, simDt)
	if not self.running then
		return
	end
	FusionSpecials.Step(self, now, simDt)
	if not self.running then
		return
	end

	local bossCfg = GameConfig.Boss.ShadowShogun
	local bossLocalX = bossCfg.Position.X - self.arenaOrigin.X
	local bossLocalZ = bossCfg.Position.Z - self.arenaOrigin.Z
	local bossHalfW = bossCfg.HitboxSize.X * 0.5
	local bossHalfD = bossCfg.HitboxSize.Z * 0.5

	local minX = -self.halfWidth
	local maxX = self.halfWidth
	local minZ = -self.halfDepth

	-- The longer the rally, the faster every ball flies (up to the stage's limit)
	if self:HasPrimaryBall() then
		self.pace = math.min(self.pace + GameConfig.BALL_PACE_PER_SEC * simDt, self.rules.BallMax - GameConfig.BALL_BASE_SPEED)
	end

	for i = #self.balls, 1, -1 do
		local ball = self.balls[i]
		self.helperTurn = ball.curl == true
		self.gaugeMuted = ball.noTeamGauge == true

		if ball.expiresAt and now >= ball.expiresAt then
			HeroPowers.CloneExpired(self, ball)
			ball.part:Destroy()
			table.remove(self.balls, i)
			continue
		end

		-- Expire active ball transformation
		if ball.transformBehavior and ball.transformUntil > 0 and now >= ball.transformUntil then
			HeroPowers.EndForm(self, ball)
		end

		-- Held in the gate it has come out of, so that everybody sees where it is before it flies on
		if ball.heldUntil then
			if now < ball.heldUntil then
				continue
			end
			ball.heldUntil = nil
		end

		-- A pair's shadow goes where its ball went
		if FusionSpecials.StepShadow(self, ball, now) then
			if not self.running then
				return
			end
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			continue
		end

		if ball.vz <= 0 then -- รับด้วยไม้แล้ว (หรือกลับเป็นขาขึ้น) จบช่วงร่วงพิเศษ
			ball.giantFall = nil
			if not ball.transformBehavior then
				ball.skipBlocks = nil
			end
		end

		-- A cast sends the ball straight at the boss before normal play resumes
		if HeroPowers.StepStrike(self, ball, now, simDt) then
			if not self.running then
				return
			end
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			continue
		end

		-- Step continuous aura behaviors (GravityPull, SwordTornado)
		self:StepBallTransformAura(ball, now, simDt)
		if not self.running then
			return
		end

		local isSupercharged = now < ball.superchargedUntil
		local inSurgeonDome = HeroPowers.GetSurgeonDome and HeroPowers.GetSurgeonDome(self, ball) ~= nil or false
		local swapSpeedMult = (ball.swapBoostUntil and now < ball.swapBoostUntil) and (ball.swapBoost or 1.25) or 1.0
		local domeSpeedMult = inSurgeonDome and 1.45 or 1.0
		-- a fusion's team buff, on top of whatever else already strengthens this ball
		local boosts = (isSupercharged and GameConfig.ALLEY_OOP_DMG_MULT or 1) * (ball.fireBuffUntil and now < ball.fireBuffUntil and 1.25 or 1)
		local teamDmg = FusionSpecials.GetTeamBallDmgMult(self, boosts)
		local targetSpeed = math.min(ball.speed + self.pace, self.rules.BallMax) * (isSupercharged and GameConfig.ALLEY_OOP_SPEED_MULT or 1.0) * ball.transformSpeedMult * swapSpeedMult * domeSpeedMult * FusionSpecials.GetBallSpeedMult(self, ball)
		targetSpeed = math.min(targetSpeed, self.rules.BallMax * (inSurgeonDome and 1.45 or math.max(1.25, swapSpeedMult)))
		targetSpeed = HeroPowers.RiskSpeed(ball, targetSpeed, self.rules.BallMax)

		local curMag = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
		if curMag > 0.001 then
			ball.vx = (ball.vx / curMag) * targetSpeed
			ball.vz = (ball.vz / curMag) * targetSpeed
		end

		if ball.boostColor and not isSupercharged then
			ball.boostColor = nil
			ball.part:SetAttribute("BoostColor", nil)
		end
		if not ball.transformBehavior then
			ball.part.Color = ball.boostColor or ball.customColor or ball.style.Color
		end

		-- The steam form and the giant go from place to place instead of rolling. Only the last stretch to the shields is rolled
		local blink = HeroPowers.BlinkReach(ball, now, targetSpeed)
		if blink == 0 and not (ball.vz > 0 and self:FindReceiver(ball)) then
			continue
		end
		local fromX, fromZ = ball.x, ball.z
		local met: string?, strong = nil, false

		-- เลี้ยวหาบอสเฉพาะท่าที่ตั้ง homing ไว้ตามธีมเท่านั้น ร่างอื่นเป็นบอลปกติที่ต้องรับด้วยไม้
		-- พายุดาบกับเก้าดาบช่วยเลี้ยวเบา ๆ เฉพาะขาขึ้น ขาลงตกตามฟิสิกส์จริง
		local homing = ball.transformBehavior == "BandanaDashSlash" and 3.5
			or blink and 1
			or ball.vz < 0 and (ball.transformBehavior == "SwordTornado" and 1.2 or ball.transformBehavior == "PhantomNineBlades" and 1.8)
		if homing and now >= ball.steerAt and blink ~= 0 and not ball.blinkDive and not HeroPowers.PastPaddle(ball) then -- เลยไม้แล้วไม่เลี้ยวกลับ
			local tx, tz, turn = bossLocalX, bossLocalZ, nil
			if blink then
				tx, tz, turn = HeroPowers.BlinkAim(self, ball)
			end
			local dx, dz = tx - ball.x, tz - ball.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d > 0.1 then
				local k = turn or math.min(1, homing * simDt)
				ball.vx += (dx / d * targetSpeed - ball.vx) * k
				ball.vz += (dz / d * targetSpeed - ball.vz) * k
			end
		end
		if blink then -- how far it goes is up to the blink, not to how sharply it has just turned
			local mag = math.max(0.01, math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz))
			ball.vx, ball.vz = ball.vx / mag * targetSpeed, ball.vz / mag * targetSpeed
		end

		local maxStepDist = math.max(0.6, ball.radius * 0.45)
		local totalDist = blink or targetSpeed * simDt
		local substeps = math.clamp(math.ceil(totalDist / maxStepDist), 1, blink and 32 or 4)
		local subDt = (blink and blink / targetSpeed or simDt) / substeps

		local removed = false
		for _ = 1, substeps do
			ball.x += ball.vx * subDt
			ball.z += ball.vz * subDt

			if self.portals and self:PassGate(ball, now) then
				break
			end

			-- Left / Right Walls
			local bouncedWall = false
			if ball.x - ball.radius < minX then
				ball.x = minX + ball.radius
				ball.vx = math.abs(ball.vx)
				bouncedWall = true
			elseif ball.x + ball.radius > maxX then
				ball.x = maxX - ball.radius
				ball.vx = -math.abs(ball.vx)
				bouncedWall = true
			end

			-- Top Wall
			if ball.z - ball.radius < minZ then
				ball.z = minZ + ball.radius
				ball.vz = math.abs(ball.vz)
				bouncedWall = true
			end

			if bouncedWall then
				if blink then
					met = "wall"
				end
				if ball.transformBehavior == "InflatedGiantForm" then
					if not ball.awLaugh then
						self:TriggerBalloonShockwave(ball)
					end
					if not self.running then
						return
					end
				end
				if HeroPowers.WallBounce then
					HeroPowers.WallBounce(self, ball)
				end
			end

			-- a pair's colossus sits behind the shields: every ball comes back, copies too
			local walled = FusionSpecials.IsWalled(self)
			if walled and ball.vz > 0 and ball.z >= Fusion.WALL_Z then
				FusionSpecials.WallBounce(self, ball)
			end

			-- ภูตลมช่วย (WindProdigy E) / ม่านมิติรองกันตก (MaskedNinja E): บอลหลักที่หลุดหลังแป้น (Z >= 37) ก่อนเส้นแพ้
			if not walled and not ball.isClone and ball.vz > 0 and ball.z >= 37 and ball.z <= GameConfig.LOSE_Z then
				if HeroPowers.CheckVoidSave and HeroPowers.CheckVoidSave(self, ball) then
					break
				end
				if HeroPowers.CheckSylphSave and HeroPowers.CheckSylphSave(self, ball) then
					ball.z = math.min(ball.z, 36.5)
					self:SnapBallTowardBoss(ball, 1.1)
					break
				end
				if FusionSpecials.CheckSave(self, ball) then
					ball.z = math.min(ball.z, 36.5)
					self:SnapBallTowardBoss(ball, 1.1)
					break
				end
			end

			-- Bottom Lose Boundary
			if ball.z > GameConfig.LOSE_Z then
					ball.part:Destroy()
				table.remove(self.balls, i)
				removed = true

				if not ball.isClone then -- every hero that falls costs the team a heart
					self.pace *= GameConfig.BALL_PACE_KEEP
					self:DeductHeart(1)
					if not self.running then
						return
					end
					if ball.owner and self.playerStates[ball.owner] then
						self.pendingBalls[ball.owner] = now + self.rules.RespawnDelay
						local booked = self.queue:Cancel(ball.owner)
						if booked then
							self:Refund(ball.owner, booked.skill)
						end
					end
				end
				break
			end

			-- Player Paddles
			if ball.vz > 0 then
				do
					local player = self:FindReceiver(ball)
					if player then
						local pState = self.playerStates[player]
						local relX = math.clamp((ball.x - pState.x) / (pState.width * 0.5), -1, 1)
						local bounceAngle = relX * math.rad(58)
						local nextSpeed = math.min(ball.speed + 0.5, self.rules.BallMax)
						ball.speed = nextSpeed
						ball.vx = math.sin(bounceAngle) * nextSpeed
						ball.vz = -math.cos(bounceAngle) * nextSpeed
						ball.z = pState.z - pState.depth * 0.5 - ball.radius - 0.05

						if not ball.isClone and self.rules.BounceHitstop then
							self:ApplyHitstop(GameConfig.HITSTOP_BOUNCE or 0.06)
						end

						local hitWorldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
						local vfxEvent = Remotes.VFXEvent :: RemoteEvent

						local seatColor = TeamRules.Seats[pState.seat].Color
						if not ball.isClone and player ~= ball.owner and player ~= ball.lastHitBy then
							-- a pass: somebody new sends a friend's hero back up. The face stays, the glow is the passer's
							ball.superchargedUntil = now + GameConfig.ALLEY_OOP_DURATION
							ball.boostColor = seatColor
							ball.part:SetAttribute("BoostColor", seatColor)
							self:AddTeamGauge(10)
							local ownerState = self.playerStates[ball.owner]
							if self.callbacks.onPass and ownerState then
								self.callbacks.onPass(player, math.abs(ownerState.x - ball.x))
							end
							self:FireMatch(vfxEvent, "AlleyOop", {
								BallId = ball.id,
								Position = hitWorldPos,
								Color = seatColor,
								PlayerName = player.Name,
							})
						elseif not ball.isClone then
							self:FireMatch(vfxEvent, "PaddleBounce", {
								BallId = ball.id,
								Position = hitWorldPos,
								HeroId = ball.part:GetAttribute("Hero"),
								Color = self.rules.Team and seatColor or (pState.hero and pState.hero.Color) or ball.style.Color,
								PlayerName = player.Name,
							})
						end

						if ball.transformBehavior == "InflatedGiantForm" then
							self:TriggerBalloonShockwave(ball)
							if not self.running then
								return
							end
						end
						if blink then
							met = "paddle"
						end
						if ball.highRiskBuff then -- รับบอลบัฟทัน: ดาเมจแรงขึ้นจนจบร่าง
							ball.catchBoostMult = HeroPowers.CATCH_BOOST
							self:FireMatch(vfxEvent, "Power", {
								Kind = "ring",
								Catch = true, -- เสียงรับแรง ๆ ดู PowerFX
								Position = hitWorldPos,
								Radius = 6,
								Color = ball.transformColor or seatColor,
							})
						end

						ball.lastHitBy = player
						self:AddEnergy(player, 4)
						self:AddTeamGauge(2, player)
						if HeroPowers.AddHealCharge then
							HeroPowers.AddHealCharge(self, 2, false)
						end
					end
				end
			end

			-- Destructible Blocks
			for _, block in ipairs(self.blocks) do
				if not block.destroyed and not ball.skipBlocks then
					local hit, dx, dz = circleIntersectsAABB(
						ball.x,
						ball.z,
						ball.radius,
						block.x,
						block.z,
						block.halfW,
						block.halfD
					)
					if hit then
						local timeStopHit = self.powers._timeStopPierceUntil ~= nil and now < self.powers._timeStopPierceUntil
						local inRoom = HeroPowers.InRoom and HeroPowers.InRoom(self, ball) or false
						local fusionPierce = ball.fusionPierceUntil ~= nil and now < ball.fusionPierceUntil
						local fusionArmor = FusionSpecials.PiercesArmor(self, ball, block)
						if ball.piercing or ball.giantFall or timeStopHit or inRoom or fusionPierce or fusionArmor then
							local lastHit = ball.pierceCooldowns[block.id] or 0
							if now - lastHit >= PIERCE_BLOCK_COOLDOWN then
								ball.pierceCooldowns[block.id] = now
								local styleMult = (ball.style and ball.style.BlockDmgMult) or 1.0
								local baseBlock = (isSupercharged or ball.transformDamageMult >= 1.5) and 2 or 1
								local rawStyle = baseBlock * styleMult
								local normalDmg = math.floor(rawStyle) + ((math.random() < (rawStyle - math.floor(rawStyle))) and 1 or 0)
								local pierceDmg = (timeStopHit or fusionArmor) and 99 or (inRoom and not ball.piercing) and math.max(2, normalDmg * 2) or (fusionPierce and not ball.piercing) and normalDmg or ((ball.giantFall or ball.transformBehavior == "BandanaDashSlash") and 2 or 3)
								if ball.fireBuffUntil and now < ball.fireBuffUntil then
									pierceDmg = pierceDmg * 1.25
								end
								pierceDmg = HeroPowers.Share(pierceDmg * teamDmg * HeroPowers.BallHitMult(self, ball), ball.catchBoostMult or 1) + FusionSpecials.GetBallDamageBonus(self, block, ball)
								self._antiMagicHit = ball.antiMagicUntil ~= nil and now < ball.antiMagicUntil
								self.slicing = ball.transformBehavior ~= nil
								if not FusionSpecials.KeepHit(self, block, pierceDmg, ball.lastHitBy) then
									self:DamageBlock(block, pierceDmg, ball.lastHitBy, false)
								end
								self.slicing = false
								self._antiMagicHit = false
								HeroPowers.BlockHit(self, ball, block)
								if not self.running then
									return
								end

								if ball.transformBehavior == "PhantomNineBlades" and not ball.isClone then
									self:FireMatch(Remotes.VFXEvent, ball.transformVfx or "BandanaDashSlash", {
										BallId = ball.id,
										Position = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z),
										Color = ball.transformColor,
									})
								elseif ball.transformBehavior == "BandanaDashSlash" then
									ball.transformHitsLeft -= 1
									local vfxEvent = Remotes.VFXEvent :: RemoteEvent
									self:FireMatch(vfxEvent, ball.transformVfx or "BandanaDashSlash", {
										BallId = ball.id,
										Position = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z),
										Color = ball.transformColor or Color3.fromRGB(45, 225, 115),
									})
									if ball.transformHitsLeft > 0 then
										self:SnapBallTowardBoss(ball, 1.75)
									else
										HeroPowers.EndForm(self, ball)
										break -- ฟันครบแล้ว เฟรมนี้ไม่ชนบล็อกอื่นต่อ บอลลงหาไม้
									end
								end
							end
						else
							local overlapX = (block.halfW + ball.radius) - math.abs(ball.x - block.x)
							local overlapZ = (block.halfD + ball.radius) - math.abs(ball.z - block.z)
							if overlapX < overlapZ then
								ball.vx = (dx >= 0) and math.abs(ball.vx) or -math.abs(ball.vx)
								ball.x += (ball.x >= block.x) and overlapX or -overlapX
							else
								ball.vz = (dz >= 0) and math.abs(ball.vz) or -math.abs(ball.vz)
								ball.z += (ball.z >= block.z) and overlapZ or -overlapZ
							end

							local styleMult = (ball.style and ball.style.BlockDmgMult) or 1.0
							local baseBlock = (isSupercharged or ball.transformDamageMult >= 1.5) and 2 or 1
							local rawStyle = baseBlock * styleMult
							local dmg = ball.fusionBlockDmg or math.floor(rawStyle) + ((math.random() < (rawStyle - math.floor(rawStyle))) and 1 or 0)
							if HeroPowers.AfterBounce then
								HeroPowers.AfterBounce(self, ball)
							end
							if ball.fireBuffUntil and now < ball.fireBuffUntil then
								dmg = dmg * 1.25
							end
							dmg = HeroPowers.Share(dmg * teamDmg * HeroPowers.BallHitMult(self, ball), ball.catchBoostMult or 1) + FusionSpecials.GetBallDamageBonus(self, block, ball)
							self._antiMagicHit = ball.antiMagicUntil ~= nil and now < ball.antiMagicUntil
							if not FusionSpecials.KeepHit(self, block, dmg, ball.lastHitBy) then
								self:DamageBlock(block, dmg, ball.lastHitBy, false)
							end
							self._antiMagicHit = false
							HeroPowers.BlockHit(self, ball, block)
							if not self.running then
								return
							end

							if ball.transformBehavior == "InflatedGiantForm" then
								self:TriggerBalloonShockwave(ball, ball.awLaugh and block or nil)
								if not self.running then
									return
								end
							end
							if blink then
								met, strong = "block", HeroPowers.BlinkBlow(ball)
							end
							break
						end
					end
				end
			end

			-- Boss Hitbox Collision
			local hitBoss, bdx, bdz = circleIntersectsAABB(
				ball.x,
				ball.z,
				ball.radius,
				bossLocalX,
				bossLocalZ,
				bossHalfW,
				bossHalfD
			)
			if hitBoss then
				if blink then
					met = "boss"
				end
				-- piercing goes through blocks, not through him: inside, it would hit again and again
				if not ball.piercing or ball.skipBlocks or ball.transformBehavior == "BandanaDashSlash" or ball.transformBehavior == "PhantomNineBlades" or ball.transformBehavior == "CrimsonPowerSurge" then
					ball.steerAt = now + 0.4 -- let the rebound breathe before homing again
					local overlapX = (bossHalfW + ball.radius) - math.abs(ball.x - bossLocalX)
					local overlapZ = (bossHalfD + ball.radius) - math.abs(ball.z - bossLocalZ)
					if overlapX < overlapZ then
						ball.vx = (bdx >= 0) and math.abs(ball.vx) or -math.abs(ball.vx)
						ball.x += (ball.x >= bossLocalX) and overlapX or -overlapX
					else
						ball.vz = (bdz >= 0) and math.abs(ball.vz) or -math.abs(ball.vz)
						ball.z += (ball.z >= bossLocalZ) and overlapZ or -overlapZ
					end
				end

				if ball.z >= bossLocalZ then
					HeroPowers.GiantFall(ball)
				end

				local timeStopBoss = self.powers._timeStopPierceUntil ~= nil and now < self.powers._timeStopPierceUntil
				local dancing = ball.transformBehavior == "RicochetBladeDance"
				local homingBall = ball.homingUntil ~= nil and now < ball.homingUntil
				local bossCd = timeStopBoss and 0.3 or inSurgeonDome and 0.26 or dancing and DANCE_HIT_COOLDOWN or homingBall and HOMING_HIT_COOLDOWN or BOSS_HIT_COOLDOWN
				if now - ball.lastBossHitAt >= bossCd then
					ball.lastBossHitAt = now
					local styleBossMult = (ball.style and ball.style.BossDmgMult) or 1.0
					local dmg = GameConfig.BALL_BASE_DAMAGE * styleBossMult * ball.transformDamageMult
					if inSurgeonDome then
						dmg *= 0.55 -- โดมหมอเด้งรัวมาก ลดดาเมจต่อฮิตลงเพื่อสมดุล
					end
					local isCrit = false
					if not ball.isClone and ball.style and ball.style.CritChance and ball.style.CritChance > 0 and math.random() < ball.style.CritChance then
						dmg *= 1.5
						isCrit = true
					end
					if isSupercharged then
						dmg *= GameConfig.ALLEY_OOP_DMG_MULT
					end
					if ball.fireBuffUntil and now < ball.fireBuffUntil then
						dmg *= 1.25
					end
					if ball.isClone then
						dmg *= 0.45
					end
					-- PolearmFighter R (RicochetBladeDance): ชนบอสระหว่างร่างตื่นเสริมดาเมจจากสกิล
					if dancing then
						dmg = dmg * DANCE_HIT_SHARE + (ball.polearmBossBonus or 0)
						ball.polearmBossBonus = math.floor((ball.polearmBossBonus or 0) * 0.6)
					end
					local vulnMult = HeroPowers.GetBossVulnMult and HeroPowers.GetBossVulnMult(self) or 1.0
					dmg *= teamDmg * FusionSpecials.GetBossDamageMult(self, false) * vulnMult * HeroPowers.BallHitMult(self, ball) * (ball.catchBoostMult or 1)
					dmg = math.max(8, math.floor(dmg + 0.5))

					self.combo += 1
					local small = ball.isClone or dancing
					local domeEnergy = inSurgeonDome and 1.3 or 1.0
					self:AddEnergy(ball.lastHitBy, (small and 3 or 7) * domeEnergy)
					self:AddTeamGauge(small and 1 or 4, ball.lastHitBy)
					if HeroPowers.AddHealCharge then
						HeroPowers.AddHealCharge(self, 3, inSurgeonDome)
					end

					local hitPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
					if isCrit then
						local vfxCrit = Remotes.VFXEvent :: RemoteEvent
						self:FireMatch(vfxCrit, "Power", {
							Kind = "ring",
							Position = hitPos,
							Radius = 6.5,
							Color = Color3.fromRGB(255, 224, 92),
						})
					end
					-- พลังต้านเวท (Shouting Anti-Magic Boy Q): ดาเมจต่อโล่รูนของ Verdan x2
					if ball.antiMagicUntil and now < ball.antiMagicUntil and self.bossAI and self.bossAI.shield and self.bossAI.Absorb then
						self.bossAI:Absorb(dmg)
					end
					self.callbacks.onBossDamaged(dmg, ball.lastHitBy, hitPos)
					if not self.running then
						return
					end
					FusionSpecials.OnBossHit(self, ball, hitPos)

					if ball.transformBehavior == "InflatedGiantForm" then
						if not ball.awLaugh then
							self:TriggerBalloonShockwave(ball)
						end
						if not self.running then
							return
						end
					end
					if blink then
						strong = HeroPowers.BlinkBlow(ball)
					elseif ball.transformBehavior == "BandanaDashSlash" then
						ball.transformHitsLeft -= 1
						self:FireMatch(Remotes.VFXEvent, ball.transformVfx or ball.transformBehavior, { BallId = ball.id, Position = hitPos, Color = ball.transformColor })
						if ball.transformHitsLeft <= 0 then
							HeroPowers.EndForm(self, ball)
						end
					end
				end
			end
			if met then
				break -- a blink ends at the first thing it meets
			end
		end

		if blink and not removed and ball.transformBehavior and not ball.heldUntil then -- a gate shows its own picture
			HeroPowers.BlinkDone(self, ball, now, fromX, fromZ, met, strong)
		end
		if not removed then
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
		end
	end

	self.helperTurn, self.gaugeMuted = false, false

	if #self.blocks > 0 then
		for j = #self.blocks, 1, -1 do
			if self.blocks[j].destroyed then
				table.remove(self.blocks, j)
			end
		end
	end
end

return BreakoutEngine
