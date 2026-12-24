--!strict
-- Server-authoritative 60Hz analytical 2D-on-XZ Breakout physics engine (Plan v2).
-- Balls are plain spheres here; clients draw them as hero characters from the Hero/Mode attributes.
-- Every skill freezes the match for skill.CastTime while clients play its cutscene, then lands at HitAt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local HeroPowers = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HeroPowers"))

local BreakoutEngine = {}
BreakoutEngine.__index = BreakoutEngine

local MAX_TOTAL_BALLS = 50
local ENERGY_BLOCK_GAIN = 25
local BALL_RESPAWN_DELAY = 1.5
local BOSS_HIT_COOLDOWN = 0.16
local PIERCE_BLOCK_COOLDOWN = 0.18
local HITSTOP_TIMESCALE = 0.06
local BLOCK_FLIP = CFrame.Angles(0, math.pi, 0)

export type PlayerPaddleState = {
	player: Player,
	x: number,
	z: number,
	width: number,
	depth: number,
	energy: number,
	isDashing: boolean,
	dashIFramesUntil: number,
	dashCooldownUntil: number,
	slowUntil: number,
	stunUntil: number,
	style: any,
	heroId: string,
	hero: any,
	paddlePart: BasePart?,
	weaponModel: Model?,
}

export type EngineCallbacks = {
	onBossDamaged: (damage: number, attacker: Player?, hitPos: Vector3) -> (),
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
	lastHitBy: Player?,
	superchargedUntil: number,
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
}

local LEGACY_SKILL_KEY_MAP: { [string]: string } = {
	ShadowClone = "Q",
	Kamehameha = "E",
	GiantSpiritBomb = "R",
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

function BreakoutEngine.new(playerStates: { [Player]: PlayerPaddleState }, callbacks: EngineCallbacks)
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

	self.hearts = GameConfig.TEAM_MAX_HEARTS
	self.maxHearts = GameConfig.TEAM_MAX_HEARTS
	self.combo = 0
	self.teamGauge = 0
	self.pendingRespawnAt = nil :: number?
	self.hitstopUntil = 0
	self.pace = 0 -- extra ball speed earned by keeping the rally alive
	self.cutsceneFrozenUntil = 0
	self.singularities = {} :: { any }
	self.powers = {} :: { [string]: any } -- lasting roster powers, see HeroPowers

	return self
end

function BreakoutEngine:FreezeForCutscene(duration: number)
	local targetUntil = os.clock() + duration
	if targetUntil > self.cutsceneFrozenUntil then
		self.cutsceneFrozenUntil = targetUntil
	end
end

function BreakoutEngine:IsFrozen(): boolean
	return os.clock() < self.cutsceneFrozenUntil
end

function BreakoutEngine:ApplyHitstop(duration: number)
	local targetUntil = os.clock() + duration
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
	vfxEvent:FireAllClients("HeartLost", {
		Hearts = self.hearts,
		MaxHearts = self.maxHearts,
	})
	if self.hearts <= 0 then
		self.callbacks.onDefeat()
	end
end

function BreakoutEngine:Start()
	if self.running then
		return
	end
	self.running = true
	self.pace = 0

	self:ClearArenaObjects()
	self:SpawnInitialLayout()
	self:SpawnPrimaryBall()

	self.heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		if not self.running then
			return
		end
		local clampedDt = math.min(dt, 0.05)
		self:Step(clampedDt)
	end)
end

function BreakoutEngine:Stop()
	self.running = false
	if self.heartbeatConn then
		self.heartbeatConn:Disconnect()
		self.heartbeatConn = nil
	end
	self:ClearArenaObjects()
end

function BreakoutEngine:ClearBallTransform(ball: BallObj)
	ball.transformBehavior = nil
	ball.transformVfx = nil
	ball.transformUntil = 0
	ball.transformColor = nil
	ball.transformDamageMult = 1.0
	ball.transformSpeedMult = 1.0
	ball.transformRadius = 0
	ball.transformHitsLeft = 0
	ball.piercing = false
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

function BreakoutEngine:GetFirstActivePlayer(): Player?
	for player, _ in pairs(self.playerStates) do
		if player.Parent == Players then
			return player
		end
	end
	return nil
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
	local part = src:Clone()
	part.Name = string.format("Block_%s_%d", typeId, self.nextBlockId)
	part.CastShadow = true
	part.CFrame = CFrame.new(self.arenaOrigin.X + x, self.blockY, self.arenaOrigin.Z + z)
	local glowSrc = Kit:FindFirstChild("Block_" .. typeId .. "_Glow")
	local accent: BasePart? = nil
	if glowSrc then
		local glow = glowSrc:Clone() :: BasePart
		glow.Name = "Accent"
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
	if mesh then -- a prop standing in for a block: modelled at its own scale, resting on the ground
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
		if not b.destroyed and b.typeId == "Car" then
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

-- A thrown car has landed: from now on it is an obstacle like any other block.
function BreakoutEngine:LandCar(x: number, z: number, mesh: string, yaw: number)
	if not self.running then
		return
	end
	local cfg = GameConfig.BlockTypes.Car
	-- whatever it lands on is moved out of the way first: balls are never caught inside it
	for _, ball in ipairs(self.balls) do
		if math.abs(ball.x - x) < cfg.Size.X / 2 + ball.radius and math.abs(ball.z - z) < cfg.Size.Z / 2 + ball.radius then
			ball.z = z - cfg.Size.Z / 2 - ball.radius - 0.1
			ball.vz = -math.abs(ball.vz)
		end
	end
	self:CreateBlock("Car", x, z, mesh, yaw)
end

function BreakoutEngine:CreateBall(x: number, z: number, vx: number, vz: number, isClone: boolean, owner: Player?, expiresAt: number?, customColor: Color3?): BallObj?
	if #self.balls >= MAX_TOTAL_BALLS then
		return nil
	end

	local style = GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	if owner and self.playerStates[owner] and self.playerStates[owner].style then
		style = self.playerStates[owner].style
	end

	local baseRadius = GameConfig.BALL_RADIUS * (isClone and 0.68 or 1.0)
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

function BreakoutEngine:SpawnPrimaryBall(preferredOwner: Player?): BallObj?
	local owner = preferredOwner or self:GetFirstActivePlayer()
	local spawnX = 0
	if owner and self.playerStates[owner] then
		spawnX = self.playerStates[owner].x
	end

	local angle = math.rad(math.random(-24, 24))
	if math.abs(angle) < math.rad(8) then
		angle = math.rad(14)
	end
	local vx = math.sin(angle)
	local vz = -math.cos(angle)
	return self:CreateBall(spawnX, GameConfig.PADDLE_Z - 4.5, vx, vz, false, owner, nil, nil)
end

-- The ball a cast belongs to: the player's own, else any real ball in play. nil while none is.
function BreakoutEngine:GetPrimaryBall(player: Player): BallObj?
	local any: BallObj? = nil
	for _, b in ipairs(self.balls) do
		if not b.isClone then
			if b.lastHitBy == player then
				return b
			end
			any = any or b
		end
	end
	return any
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
		local spd = math.min(ball.speed * speedScale, GameConfig.BALL_MAX_SPEED * 1.25)
		ball.vx = (dx / dist) * spd
		ball.vz = (dz / dist) * spd
	end
end

function BreakoutEngine:AddEnergy(player: Player?, amount: number)
	if amount <= 0 then
		return
	end
	if player and self.playerStates[player] then
		local st = self.playerStates[player]
		local mult = (st.style and st.style.EnergyGainMult) or 1.0
		st.energy = math.min(GameConfig.ENERGY_MAX, st.energy + amount * mult)
	else
		for _, st in pairs(self.playerStates) do
			local mult = (st.style and st.style.EnergyGainMult) or 1.0
			st.energy = math.min(GameConfig.ENERGY_MAX, st.energy + amount * mult)
		end
	end
end

function BreakoutEngine:AddTeamGauge(amount: number)
	self.teamGauge = math.clamp(self.teamGauge + amount, 0, GameConfig.TEAM_SYNC_MAX)
end

function BreakoutEngine:DamageBlock(block: BlockObj, damage: number, attacker: Player?, fromBomb: boolean?)
	if block.destroyed then
		return
	end

	block.hp -= damage
	local worldPos = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z)
	local cfg = GameConfig.BlockTypes[block.typeId] or GameConfig.BlockTypes.Normal

	if block.hp <= 0 then
		block.destroyed = true
		if block.part then
			block.part:Destroy()
		end

		HeroPowers.BlockBroken(self, block, attacker)
		if not self.running then
			return
		end
		self.combo += 1
		local energyAward = (block.typeId == "Energy") and ENERGY_BLOCK_GAIN or (cfg.EnergyGain or 4)
		self:AddEnergy(attacker, energyAward)
		self:AddTeamGauge(cfg.TeamSyncGain or 2)

		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		vfxEvent:FireAllClients("BlockBreak", {
			Position = worldPos,
			Color = cfg.Color,
			Damage = damage,
			BlockType = block.typeId,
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
		self:UpdateBlockCFrame(block)
		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		vfxEvent:FireAllClients("BlockHit", {
			Position = worldPos,
			Color = cfg.AccentColor,
			Damage = damage,
		})
	end
end

function BreakoutEngine:TriggerBalloonShockwave(ball: BallObj)
	local shockRadius = ball.transformRadius > 0 and ball.transformRadius or 11
	local shockSq = shockRadius * shockRadius
	local worldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	vfxEvent:FireAllClients("GiantBalloon", {
		Position = worldPos,
		Radius = shockRadius,
		Color = ball.transformColor or Color3.fromRGB(255, 230, 120),
	})

	for _, other in ipairs(self.blocks) do
		if not other.destroyed then
			local dx = other.x - ball.x
			local dz = other.z - ball.z
			if (dx * dx + dz * dz) <= shockSq then
				self:DamageBlock(other, 2, ball.lastHitBy, true)
				if not self.running then
					return
				end
			end
		end
	end

	local bossCfg = GameConfig.Boss.ShadowShogun
	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - ball.x
	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - ball.z
	if (bdx * bdx + bdz * bdz) <= (shockRadius + 8) * (shockRadius + 8) then
		self.callbacks.onBossDamaged(45, ball.lastHitBy, worldPos)
	end
end

function BreakoutEngine:TriggerUltimate(player: Player, skillKeyOrId: string): boolean
	if not self.running or self:IsFrozen() then
		return false
	end
	local pState = self.playerStates[player]
	if not pState then
		return false
	end

	local now = os.clock()
	if now < pState.stunUntil then
		return false
	end

	local hero = pState.hero or GameConfig.HeroById[GameConfig.STARTER_HERO]
	local skill = resolveHeroSkill(hero, skillKeyOrId)
	if not skill then
		return false
	end

	if pState.energy < skill.Cost then
		return false
	end
	local primaryBall = self:GetPrimaryBall(player)
	if not primaryBall then
		return false -- nothing in play to cast from; the energy is kept
	end
	pState.energy -= skill.Cost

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
	self:FreezeForCutscene(castTime)

	cutsceneEvent:FireAllClients({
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
	})

	task.delay(hitAt, function()
		if self.running then
			self:LandSkill(player, skill, skillColor, aimX, aimZ, primaryBall)
		end
	end)
	return true
end

-- The one roster power that borrows the homing sprint physics.
local BALL_KIND = { Raikiri = "BandanaDashSlash" }

function BreakoutEngine:BeginTransform(ball: BallObj, player: Player, skill: any, color: Color3, speedMult: number, damageMult: number)
	self:ClearBallTransform(ball)
	local kind = BALL_KIND[skill.Behavior]
	ball.transformBehavior = kind or skill.Behavior
	ball.transformVfx = kind and "HeroRush" or nil
	ball.transformUntil = os.clock() + (skill.Duration or 4.5) + math.max(0, self.cutsceneFrozenUntil - os.clock())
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
	if ball.vz > 0 then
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
function BreakoutEngine:LandSkill(player: Player, skill: any, color: Color3, aimX: number, aimZ: number, ball: BallObj)
	local behavior: string = skill.Behavior
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	local bossPos = GameConfig.Boss.ShadowShogun.Position
	if not ball.part.Parent then
		return
	end
	-- the flight at the boss starts when the cutscene lets go, whatever else the skill does
	task.defer(function()
		if self.running and ball.part.Parent then
			HeroPowers.BeginStrike(self, ball, player, skill, color)
		end
	end)

	if behavior == "BandanaDashSlash" then
		self:BeginTransform(ball, player, skill, color, 1.75, 1.2)
		ball.transformHitsLeft = skill.DashHits or 9
		ball.piercing = true
	elseif behavior == "SwordTornado" then
		self:BeginTransform(ball, player, skill, color, 0.95, 1.6)
		ball.transformRadius = skill.Radius or 6
	elseif behavior == "RubberRicochet" then
		self:BeginTransform(ball, player, skill, color, 1.4, 1.5)
		ball.transformHitsLeft = skill.ChainHits or 9
	elseif behavior == "GiantBalloon" then
		self:BeginTransform(ball, player, skill, color, 0.9, 2.0)
		ball.transformRadius = skill.ShockRadius or 11
		ball.radius = ball.baseRadius * (skill.RadiusMult or 2.4)
		ball.part.Size = Vector3.one * ball.radius * 2
		-- grow away from the rails so the first frame is not already a bounce
		ball.x = math.clamp(ball.x, -self.halfWidth + ball.radius + 0.1, self.halfWidth - ball.radius - 0.1)
		ball.z = math.clamp(ball.z, -self.halfDepth + ball.radius + 0.1, GameConfig.PADDLE_Z - ball.radius - 2)
		self:TriggerBalloonShockwave(ball)
	elseif behavior == "GravityPull" then
		local dur = skill.Duration or 3.4
		table.insert(self.singularities, { x = aimX, z = aimZ, radius = skill.PullRadius or 16, untilT = os.clock() + dur, tickAt = 0, owner = player })
		vfxEvent:FireAllClients("Singularity", {
			Position = Vector3.new(self.arenaOrigin.X + aimX, self.arenaOrigin.Y + 3, self.arenaOrigin.Z + aimZ),
			Radius = skill.PullRadius or 16,
			Duration = dur,
		})
	elseif behavior == "RepulsionBlast" then
		self:Repulse(player, skill, aimX, aimZ)
	elseif behavior == "HollowPurple" then
		local half = (skill.LaneWidth or 17) / 2
		-- the sphere erases the lane it really flies through: ball to boss
		local dx, dz = bossPos.X - self.arenaOrigin.X - ball.x, bossPos.Z - self.arenaOrigin.Z - ball.z
		local len = math.max(0.01, dx * dx + dz * dz)
		if not self:DamageWhere(player, 99, function(b)
			local k = math.clamp(((b.x - ball.x) * dx + (b.z - ball.z) * dz) / len, 0, 1)
			return (b.x - ball.x - dx * k) ^ 2 + (b.z - ball.z - dz * k) ^ 2 <= (half + 1.5) ^ 2
		end) then
			return
		end
		self.callbacks.onBossDamaged(skill.BossDamage or 460, player, bossPos + Vector3.new(0, 8, 0))
	elseif behavior == "BajrangGun" then
		-- the fist lands on the boss; only what stands under the shockwave goes with it
		if not self:DamageWhere(player, 3, function(b)
			return (b.x - aimX) ^ 2 + (b.z - aimZ) ^ 2 <= 20 * 20
		end) then
			return
		end
		self.callbacks.onBossDamaged(skill.BossDamage or 480, player, bossPos + Vector3.new(0, 8, 0))
	elseif behavior == "AsuraBlades" then
		self.callbacks.onBossDamaged(skill.BossDamage or 300, player, bossPos + Vector3.new(0, 8, 0))
		if not self.running then
			return
		end
		-- keeps cutting: piercing sprint plus six spectral blades
		self:BeginTransform(ball, player, skill, color, 1.3, 1.6)
		ball.piercing = true
		local expires = ball.transformUntil
		for i = 1, 6 do
			local ang = (((i - 1) / 5) * 2 - 1) * math.rad(40)
			local blade = self:CreateBall(ball.x, ball.z, math.sin(ang), -math.cos(ang), true, player, expires, color)
			if blade then
				(blade :: any).curl = true -- the six blades bend in on the boss as well
			end
		end
	elseif HeroPowers.Cast[skill.Id] then
		HeroPowers.Land(self, player, skill, color, aimX, aimZ, ball)
	end
end

-- Reversal: everything around the point is thrown outward, then breaks.
function BreakoutEngine:Repulse(player: Player, skill: any, cx: number, cz: number)
	local blastRadius = skill.BlastRadius or 18
	local pushForce = skill.PushForce or 14
	local blasted: { BlockObj } = {}
	for _, block in ipairs(self.blocks) do
		if not block.destroyed then
			local dx, dz = block.x - cx, block.z - cz
			local dist = math.max(0.5, math.sqrt(dx * dx + dz * dz))
			if dist <= blastRadius then
				local push = pushForce * (1 - dist / blastRadius * 0.6)
				HeroPowers.Shove(block)
				block.x = math.clamp(block.x + dx / dist * push, -self.halfWidth + 3, self.halfWidth - 3)
				block.z = math.clamp(block.z + dz / dist * push, -self.halfDepth + 12, GameConfig.PADDLE_Z - 12)
				self:UpdateBlockCFrame(block)
				table.insert(blasted, block)
			end
		end
	end
	for _, block in ipairs(blasted) do
		self:DamageBlock(block, 2, player, true)
	end
	local bossPos = GameConfig.Boss.ShadowShogun.Position
	local near = math.abs(bossPos.Z - self.arenaOrigin.Z - cz) <= blastRadius + 14
	self.callbacks.onBossDamaged(math.floor((near and 140 or 80) * (skill.Power or 1)), player, bossPos + Vector3.new(0, 8, 0))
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
					HeroPowers.Shove(block)
					if dist > 0.4 then
						-- accelerate inward with a little swirl
						local pull = math.min(dist, (8 + 14 * (1 - dist / s.radius)) * dt)
						block.x += dx / dist * pull - dz / dist * pull * 0.45
						block.z += dz / dist * pull + dx / dist * pull * 0.45
						self:UpdateBlockCFrame(block)
					end
					if crush and dist <= 3.6 then
						self:DamageBlock(block, 2, s.owner, true)
						if not self.running then
							return
						end
					end
				end
			end
		end
	end
end

function BreakoutEngine:TriggerTeamSync(player: Player): boolean
	if not self.running or self:IsFrozen() then
		return false
	end
	if self.teamGauge < GameConfig.TEAM_SYNC_MAX then
		return false
	end

	self.teamGauge = 0
	self:ApplyHitstop(GameConfig.HITSTOP_ULTIMATE or 0.45)

	local ultCfg = GameConfig.Ultimates.TeamSync
	local bossDamage = ultCfg.BossDamage or 350

	for _, block in ipairs(self.blocks) do
		if not block.destroyed then
			self:DamageBlock(block, 2, player, true)
			if not self.running then
				return true
			end
		end
	end

	local bossPos = GameConfig.Boss.ShadowShogun.Position
	self.callbacks.onBossDamaged(bossDamage, player, bossPos)

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	vfxEvent:FireAllClients("TeamSync", {
		Position = bossPos,
		Damage = bossDamage,
		PlayerName = player.Name,
	})
	return true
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
						self:DamageBlock(block, 1, ball.lastHitBy, false)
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
				self.callbacks.onBossDamaged(22, ball.lastHitBy, worldPos)
				if not self.running then
					return
				end
			end
		end

	end
end

function BreakoutEngine:Step(dt: number)
	local now = os.clock()

	-- The whole match holds its breath while a cutscene plays
	if now < self.cutsceneFrozenUntil then
		return
	end

	local simDt = dt
	if now < self.hitstopUntil then
		simDt = dt * HITSTOP_TIMESCALE
	end

	if self.pendingRespawnAt and now >= self.pendingRespawnAt then
		self.pendingRespawnAt = nil
		if self.hearts > 0 and not self:HasPrimaryBall() then
			self:SpawnPrimaryBall()
		end
	end

	self:StepSingularities(now, simDt)
	HeroPowers.Step(self, now, simDt)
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

	-- The longer the rally, the faster every ball flies (capped at BALL_MAX_SPEED)
	if self:HasPrimaryBall() then
		self.pace = math.min(self.pace + GameConfig.BALL_PACE_PER_SEC * simDt, GameConfig.BALL_MAX_SPEED - GameConfig.BALL_BASE_SPEED)
	end

	for i = #self.balls, 1, -1 do
		local ball = self.balls[i]

		if ball.expiresAt and now >= ball.expiresAt then
			ball.part:Destroy()
			table.remove(self.balls, i)
			continue
		end

		-- Expire active ball transformation
		if ball.transformBehavior and ball.transformUntil > 0 and now >= ball.transformUntil then
			self:ClearBallTransform(ball)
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
		local targetSpeed = math.min(ball.speed + self.pace, GameConfig.BALL_MAX_SPEED) * (isSupercharged and GameConfig.ALLEY_OOP_SPEED_MULT or 1.0) * ball.transformSpeedMult
		targetSpeed = math.min(targetSpeed, GameConfig.BALL_MAX_SPEED * 1.25)

		local curMag = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
		if curMag > 0.001 then
			ball.vx = (ball.vx / curMag) * targetSpeed
			ball.vz = (ball.vz / curMag) * targetSpeed
		end

		if not ball.transformBehavior then
			ball.part.Color = isSupercharged and Color3.fromRGB(255, 225, 70) or (ball.customColor or ball.style.Color)
		end

		-- Transformed balls keep coming back at the boss for as long as the form lasts
		local homing = ball.transformBehavior == "BandanaDashSlash" and 11
			or ball.transformBehavior == "RubberRicochet" and 6
			or ball.transformBehavior == "SwordTornado" and 4
			or ball.transformBehavior == "AsuraBlades" and 4
			or ball.transformBehavior and 2.5
		if homing and now >= ball.steerAt then
			local tx, tz = bossLocalX, bossLocalZ
			local dx, dz = tx - ball.x, tz - ball.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d > 0.1 then
				local k = math.min(1, homing * simDt)
				ball.vx += (dx / d * targetSpeed - ball.vx) * k
				ball.vz += (dz / d * targetSpeed - ball.vz) * k
			end
		end

		local maxStepDist = math.max(0.6, ball.radius * 0.45)
		local totalDist = targetSpeed * simDt
		local substeps = math.clamp(math.ceil(totalDist / maxStepDist), 1, 4)
		local subDt = simDt / substeps

		local removed = false
		for _ = 1, substeps do
			ball.x += ball.vx * subDt
			ball.z += ball.vz * subDt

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
				if not self.running then
					return
				end
				if ball.transformBehavior == "GiantBalloon" then
					self:TriggerBalloonShockwave(ball)
					if not self.running then
						return
					end
				elseif ball.transformBehavior == "RubberRicochet" and ball.transformHitsLeft > 0 then
					ball.transformHitsLeft -= 1
					self:SnapBallTowardBoss(ball, 1.25)
					local vfxEvent = Remotes.VFXEvent :: RemoteEvent
					vfxEvent:FireAllClients("RubberRicochet", {
							BallId = ball.id,
						Position = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z),
						Color = ball.transformColor or Color3.fromRGB(245, 245, 255),
					})
					if ball.transformHitsLeft <= 0 then
						self:ClearBallTransform(ball)
					end
				end
			end

			-- Bottom Lose Boundary
			if ball.z > GameConfig.LOSE_Z then
					ball.part:Destroy()
				table.remove(self.balls, i)
				removed = true

				if not ball.isClone and not self:HasPrimaryBall() then
					self.pace *= GameConfig.BALL_PACE_KEEP
					self:DeductHeart(1)
					if not self.running then
						return
					end
					if self.hearts > 0 then
						self.pendingRespawnAt = now + BALL_RESPAWN_DELAY
					end
				end
				break
			end

			-- Player Paddles
			if ball.vz > 0 then
				for player, pState in pairs(self.playerStates) do
					local hit, _, _ = circleIntersectsAABB(
						ball.x,
						ball.z,
						ball.radius,
						pState.x,
						pState.z,
						pState.width * 0.5,
						pState.depth * 0.5
					)
					if hit then
						local relX = math.clamp((ball.x - pState.x) / (pState.width * 0.5), -1, 1)
						local bounceAngle = relX * math.rad(58)
						local nextSpeed = math.min(ball.speed + 0.5, GameConfig.BALL_MAX_SPEED)
						ball.speed = nextSpeed
						ball.vx = math.sin(bounceAngle) * nextSpeed
						ball.vz = -math.cos(bounceAngle) * nextSpeed
						ball.z = pState.z - pState.depth * 0.5 - ball.radius - 0.05

						if not ball.isClone then
							self:ApplyHitstop(GameConfig.HITSTOP_BOUNCE or 0.06)
						end

						local hitWorldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
						local vfxEvent = Remotes.VFXEvent :: RemoteEvent

						if ball.lastHitBy ~= nil and ball.lastHitBy ~= player then
							ball.superchargedUntil = now + GameConfig.ALLEY_OOP_DURATION
							self:AddTeamGauge(10)
							vfxEvent:FireAllClients("AlleyOop", {
								Position = hitWorldPos,
								PlayerName = player.Name,
							})
						elseif not ball.isClone then
							vfxEvent:FireAllClients("PaddleBounce", {
								BallId = ball.id,
								Position = hitWorldPos,
								HeroId = pState.heroId,
								Color = (pState.hero and pState.hero.Color) or ball.style.Color,
								PlayerName = player.Name,
							})
						end

						if ball.transformBehavior == "GiantBalloon" then
							self:TriggerBalloonShockwave(ball)
							if not self.running then
								return
							end
						elseif ball.transformBehavior == "RubberRicochet" and ball.transformHitsLeft > 0 then
							ball.transformHitsLeft -= 1
							self:SnapBallTowardBoss(ball, 1.25)
							vfxEvent:FireAllClients("RubberRicochet", {
							BallId = ball.id,
								Position = hitWorldPos,
								Color = ball.transformColor or Color3.fromRGB(245, 245, 255),
							})
						end

						ball.lastHitBy = player
						ball.part:SetAttribute("Hero", pState.heroId)
						if pState.style then
							ball.style = pState.style
						end
						self:AddEnergy(player, 4)
						self:AddTeamGauge(2)
						break
					end
				end
			end

			-- Destructible Blocks
			for _, block in ipairs(self.blocks) do
				if not block.destroyed then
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
						if ball.piercing then
							local lastHit = ball.pierceCooldowns[block.id] or 0
							if now - lastHit >= PIERCE_BLOCK_COOLDOWN then
								ball.pierceCooldowns[block.id] = now
								local pierceDmg = (ball.transformBehavior == "BandanaDashSlash") and 2 or 3
								self.slicing = ball.transformBehavior ~= nil
								self:DamageBlock(block, pierceDmg, ball.lastHitBy, false)
								self.slicing = false
								HeroPowers.BlockHit(self, ball, block)
								if not self.running then
									return
								end

								if ball.transformBehavior == "AsuraBlades" and not ball.isClone then
									(Remotes.VFXEvent :: RemoteEvent):FireAllClients(ball.transformVfx or "BandanaDashSlash", {
										BallId = ball.id,
										Position = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z),
										Color = ball.transformColor,
									})
								elseif ball.transformBehavior == "BandanaDashSlash" then
									ball.transformHitsLeft -= 1
									local vfxEvent = Remotes.VFXEvent :: RemoteEvent
									vfxEvent:FireAllClients(ball.transformVfx or "BandanaDashSlash", {
										BallId = ball.id,
										Position = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z),
										Color = ball.transformColor or Color3.fromRGB(45, 225, 115),
									})
									if ball.transformHitsLeft > 0 then
										self:SnapBallTowardBoss(ball, 1.75)
									else
										self:ClearBallTransform(ball)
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
							local dmg = (isSupercharged or styleMult >= 1.2 or ball.transformDamageMult >= 1.5) and 2 or 1
							self:DamageBlock(block, dmg, ball.lastHitBy, false)
							HeroPowers.BlockHit(self, ball, block)
							if not self.running then
								return
							end

							if ball.transformBehavior == "GiantBalloon" then
								self:TriggerBalloonShockwave(ball)
								if not self.running then
									return
								end
							elseif ball.transformBehavior == "RubberRicochet" and ball.transformHitsLeft > 0 then
								ball.transformHitsLeft -= 1
								self:SnapBallTowardBoss(ball, 1.25)
								local vfxEvent = Remotes.VFXEvent :: RemoteEvent
								vfxEvent:FireAllClients("RubberRicochet", {
							BallId = ball.id,
									Position = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z),
									Color = ball.transformColor or Color3.fromRGB(245, 245, 255),
								})
								if ball.transformHitsLeft <= 0 then
									self:ClearBallTransform(ball)
								end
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
				if not ball.piercing or ball.transformBehavior == "BandanaDashSlash" then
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

				if now - ball.lastBossHitAt >= BOSS_HIT_COOLDOWN then
					ball.lastBossHitAt = now
					local styleBossMult = (ball.style and ball.style.BossDmgMult) or 1.0
					local dmg = GameConfig.BALL_BASE_DAMAGE * styleBossMult * ball.transformDamageMult
					if isSupercharged then
						dmg *= GameConfig.ALLEY_OOP_DMG_MULT
					end
					if ball.isClone then
						dmg *= 0.45
					end
					dmg = math.max(8, math.floor(dmg + 0.5))

					self.combo += 1
					self:AddEnergy(ball.lastHitBy, ball.isClone and 3 or 7)
					self:AddTeamGauge(ball.isClone and 1 or 4)

					local hitPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
					self.callbacks.onBossDamaged(dmg, ball.lastHitBy, hitPos)
					if not self.running then
						return
					end

					if ball.transformBehavior == "GiantBalloon" then
						self:TriggerBalloonShockwave(ball)
						if not self.running then
							return
						end
					elseif ball.transformBehavior == "BandanaDashSlash" or ball.transformBehavior == "RubberRicochet" then
						ball.transformHitsLeft -= 1
						;(Remotes.VFXEvent :: RemoteEvent):FireAllClients(ball.transformVfx or ball.transformBehavior, { BallId = ball.id, Position = hitPos, Color = ball.transformColor })
						if ball.transformHitsLeft <= 0 then
							self:ClearBallTransform(ball)
						end
					end
				end
			end
		end

		if not removed then
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
		end
	end

	if #self.blocks > 0 then
		for j = #self.blocks, 1, -1 do
			if self.blocks[j].destroyed then
				table.remove(self.blocks, j)
			end
		end
	end
end

return BreakoutEngine
