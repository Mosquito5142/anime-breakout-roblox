--!strict
-- Server-authoritative 60Hz analytical 2D-on-XZ Breakout physics engine (Plan v3: 16 Heroes / 48 Skills).
-- ZERO Enum.Material.Neon (uses SmoothPlastic + Highlight ink outlines).
-- Implements all 32 Q/E Ball-Transform & Strike behaviors + all 16 R 2.5s Cutscenes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BreakoutEngine = {}
BreakoutEngine.__index = BreakoutEngine

local MAX_TOTAL_BALLS = 50
local ENERGY_BLOCK_GAIN = 25
local BALL_RESPAWN_DELAY = 1.5
local BOSS_HIT_COOLDOWN = 0.16
local PIERCE_BLOCK_COOLDOWN = 0.18
local HITSTOP_TIMESCALE = 0.06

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
	highlight: Highlight?,
	style: any,
	customColor: Color3?,
	-- Ball-Transform state
	transformBehavior: string?,
	transformUntil: number,
	transformColor: Color3?,
	transformDamageMult: number,
	transformSpeedMult: number,
	transformRadius: number,
	transformHitsLeft: number,
	transformTickAt: number,
	transformVfxAt: number,
	transformSpin: number,
	attachments: { BasePart },
}

local LEGACY_SKILL_KEY_MAP: { [string]: string } = {
	ShadowClone = "Q",
	Kamehameha = "E",
	GiantSpiritBomb = "R",
}

local CUTSCENE_BEHAVIORS: { [string]: boolean } = {
	BajrangGun = true,
	AsuraBlades = true,
	HellMemories = true,
	EnteiSun = true,
	TailedBeastBomb = true,
	IndraArrow = true,
	KamuiShuriken = true,
	TengaiShinsei = true,
	HollowPurple = true,
	MalevolentShrine = true,
	SoulBlackFlash = true,
	MahoragaWheel = true,
	OfaFullSmash = true,
	UnitedStatesSmash = true,
	HowitzerImpact = true,
	PhosphorNova = true,
}

local DASH_PIERCE_BEHAVIORS: { [string]: boolean } = {
	BandanaDashSlash = true,
	FlameKickDash = true,
	FireFistPunch = true,
	LightningPierce = true,
	ShadowHounds = true,
	ApShotPierce = true,
}

local CHAIN_SNAP_BEHAVIORS: { [string]: boolean } = {
	RubberRicochet = true,
	ChidoriChain = true,
	BlackFlashChain = true,
}

local PULL_VORTEX_BEHAVIORS: { [string]: boolean } = {
	GravityPull = true,
	KamuiWarp = true,
	BlackwhipPull = true,
}

local AURA_SHRED_BEHAVIORS: { [string]: boolean } = {
	SwordTornado = true,
	Rasenshuriken = true,
	BlackFlames = true,
	WoodDragonCoil = true,
	BlueFlameBurst = true,
}

local CLONE_SPLIT_BEHAVIORS: { [string]: boolean } = {
	ShadowCloneSplit = true,
	FlameBarrage = true,
}

local BLAST_PUSH_BEHAVIORS: { [string]: boolean } = {
	RepulsionBlast = true,
	AirForceBlast = true,
	DivineFlameArrow = true,
	CrossWindBlast = true,
	StunExplosion = true,
	SteamExplosion = true,
	DismantleSlash = true,
}

local WAVE_SWEEP_BEHAVIORS: { [string]: boolean } = {
	FireWaveSweep = true,
	WindWaveSweep = true,
}

local MULTI_STRIKE_BEHAVIORS: { [string]: boolean } = {
	NueThunder = true,
	IceSpikes = true,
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

local function addInkHighlight(target: Instance, fillColor: Color3, fillTransparency: number?): Highlight
	local hl = Instance.new("Highlight")
	hl.Name = "CelOutline"
	hl.FillColor = fillColor
	hl.FillTransparency = fillTransparency or 0.78
	hl.OutlineColor = Color3.fromRGB(16, 18, 28)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = target
	return hl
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

	self.nextBlockId = 1
	self.nextBallId = 1

	self.hearts = GameConfig.TEAM_MAX_HEARTS
	self.maxHearts = GameConfig.TEAM_MAX_HEARTS
	self.combo = 0
	self.teamGauge = 0
	self.pendingRespawnAt = nil :: number?
	self.hitstopUntil = 0
	self.cutsceneFrozenUntil = 0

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

function BreakoutEngine:ClearBallAttachments(ball: BallObj)
	for _, att in ipairs(ball.attachments) do
		if att and att.Parent then
			att:Destroy()
		end
	end
	table.clear(ball.attachments)
end

function BreakoutEngine:ClearBallTransform(ball: BallObj)
	self:ClearBallAttachments(ball)
	ball.transformBehavior = nil
	ball.transformUntil = 0
	ball.transformColor = nil
	ball.transformDamageMult = 1.0
	ball.transformSpeedMult = 1.0
	ball.transformRadius = 0
	ball.transformHitsLeft = 0
	ball.piercing = false
	ball.radius = ball.baseRadius

	if ball.part and ball.part.Parent then
		ball.part.Size = Vector3.new(ball.radius * 2, ball.radius * 2, ball.radius * 2)
		local restoreColor = ball.customColor or ball.style.Color
		ball.part.Color = restoreColor
		if ball.highlight then
			ball.highlight.FillColor = restoreColor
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
		self:ClearBallAttachments(ball)
		if ball.part then
			ball.part:Destroy()
		end
	end
	table.clear(self.balls)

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
	local cf = CFrame.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z)
	block.part.CFrame = cf
	if block.accentPart and block.accentPart.Parent then
		block.accentPart.CFrame = cf * CFrame.new(0, block.part.Size.Y * 0.5 + 0.15, 0)
	end
end

function BreakoutEngine:CreateBlock(typeId: string, x: number, z: number): BlockObj
	local cfg = GameConfig.BlockTypes[typeId] or GameConfig.BlockTypes.Normal
	local size: Vector3 = cfg.Size

	local part = Instance.new("Part")
	part.Name = string.format("Block_%s_%d", typeId, self.nextBlockId)
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Studs
	part.BottomSurface = Enum.SurfaceType.Inlet
	part.Color = cfg.Color
	part.CFrame = CFrame.new(self.arenaOrigin.X + x, self.blockY, self.arenaOrigin.Z + z)
	part.Parent = self.blocksFolder

	local accent = Instance.new("Part")
	accent.Name = "Accent"
	accent.Size = Vector3.new(size.X - 0.6, 0.35, 0.55)
	accent.Anchored = true
	accent.CanCollide = false
	accent.CanTouch = false
	accent.CanQuery = false
	accent.Material = Enum.Material.SmoothPlastic
	accent.Color = cfg.AccentColor
	accent.CFrame = part.CFrame * CFrame.new(0, size.Y * 0.5 + 0.15, 0)
	accent.Parent = part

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
	self.nextBlockId += 1
	table.insert(self.blocks, block)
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

function BreakoutEngine:SpawnArmoredRow(zPos: number?)
	local targetZ = zPos or -23.5
	local cols = 7
	local spacingX = 7.0
	local startX = -((cols - 1) * spacingX) * 0.5

	for c = 1, cols do
		local x = startX + (c - 1) * spacingX
		local occupied = false
		for _, b in ipairs(self.blocks) do
			if not b.destroyed and math.abs(b.x - x) < 4.5 and math.abs(b.z - targetZ) < 2.5 then
				occupied = true
				break
			end
		end
		if not occupied then
			self:CreateBlock("Armored", x, targetZ)
		end
	end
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
	part.Transparency = isClone and 0.12 or 0
	part.CFrame = CFrame.new(self.arenaOrigin.X + x, self.arenaOrigin.Y + baseRadius + 0.25, self.arenaOrigin.Z + z)
	part.Parent = self.ballsFolder

	local hl = addInkHighlight(part, ballColor, 0.72)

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
		highlight = hl,
		style = style,
		customColor = customColor,
		transformBehavior = nil,
		transformUntil = 0,
		transformColor = nil,
		transformDamageMult = 1.0,
		transformSpeedMult = 1.0,
		transformRadius = 0,
		transformHitsLeft = 0,
		transformTickAt = 0,
		transformVfxAt = 0,
		transformSpin = 0,
		attachments = {},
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

function BreakoutEngine:GetOrSpawnPrimaryBall(player: Player): BallObj?
	for _, b in ipairs(self.balls) do
		if not b.isClone and b.lastHitBy == player then
			return b
		end
	end
	for _, b in ipairs(self.balls) do
		if not b.isClone then
			return b
		end
	end
	return self:SpawnPrimaryBall(player)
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

function BreakoutEngine:SnapBallTowardNearestTarget(ball: BallObj, excludeBlockId: number?, speedScale: number)
	local targetX: number
	local targetZ: number
	local nearest = self:FindNearestBlock(ball.x, ball.z, excludeBlockId)
	if nearest then
		targetX = nearest.x
		targetZ = nearest.z
	else
		local bossPos = GameConfig.Boss.ShadowShogun.Position
		targetX = bossPos.X - self.arenaOrigin.X
		targetZ = bossPos.Z - self.arenaOrigin.Z
	end

	local dx = targetX - ball.x
	local dz = targetZ - ball.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist > 0.01 then
		local spd = math.min(ball.speed * speedScale, GameConfig.BALL_MAX_SPEED * 1.25)
		ball.vx = (dx / dist) * spd
		ball.vz = (dz / dist) * spd
	end
end

function BreakoutEngine:AttachBandanaAndKatanasToBall(ball: BallObj, bladeColor: Color3)
	self:ClearBallAttachments(ball)

	local bandana = Instance.new("Part")
	bandana.Name = "BallBandana"
	bandana.Shape = Enum.PartType.Cylinder
	bandana.Size = Vector3.new(1.1, ball.radius * 2.15, ball.radius * 2.15)
	bandana.Color = Color3.fromRGB(16, 85, 42)
	bandana.Material = Enum.Material.SmoothPlastic
	bandana.Anchored = true
	bandana.CanCollide = false
	bandana.CanTouch = false
	bandana.CanQuery = false
	bandana.Parent = self.ballsFolder
	addInkHighlight(bandana, Color3.fromRGB(16, 85, 42), 0.85)
	table.insert(ball.attachments, bandana)

	for idx = 1, 3 do
		local blade = Instance.new("Part")
		blade.Name = "BallKatana_" .. tostring(idx)
		blade.Size = Vector3.new(0.28, 0.45, 5.2)
		blade.Color = bladeColor
		blade.Material = Enum.Material.SmoothPlastic
		blade.Anchored = true
		blade.CanCollide = false
		blade.CanTouch = false
		blade.CanQuery = false
		blade.Parent = self.ballsFolder
		addInkHighlight(blade, bladeColor, 0.75)
		table.insert(ball.attachments, blade)
	end
end

function BreakoutEngine:AttachOrbitBladesToBall(ball: BallObj, bladeColor: Color3, count: number, length: number)
	self:ClearBallAttachments(ball)
	for idx = 1, count do
		local blade = Instance.new("Part")
		blade.Name = "OrbitBlade_" .. tostring(idx)
		blade.Size = Vector3.new(0.35, 0.75, length)
		blade.Color = bladeColor
		blade.Material = Enum.Material.SmoothPlastic
		blade.Transparency = 0.1
		blade.Anchored = true
		blade.CanCollide = false
		blade.CanTouch = false
		blade.CanQuery = false
		blade.Parent = self.ballsFolder
		addInkHighlight(blade, bladeColor, 0.75)
		table.insert(ball.attachments, blade)
	end
end

function BreakoutEngine:UpdateBallAttachments(ball: BallObj, dt: number)
	if #ball.attachments == 0 then
		return
	end
	ball.transformSpin += dt * 14
	local center = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)

	if ball.transformBehavior == "BandanaDashSlash" then
		local bandana = ball.attachments[1]
		if bandana and bandana.Parent then
			bandana.CFrame = CFrame.new(center + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, ball.transformSpin * 0.3, math.rad(90))
		end
		for idx = 2, #ball.attachments do
			local blade = ball.attachments[idx]
			if blade and blade.Parent then
				local angle = ball.transformSpin + (idx - 2) * (math.pi * 2 / 3)
				local ox = math.cos(angle) * (ball.radius + 1.8)
				local oz = math.sin(angle) * (ball.radius + 1.8)
				blade.CFrame = CFrame.new(center + Vector3.new(ox, 0, oz)) * CFrame.Angles(0, -angle, 0)
			end
		end
	else
		local r = math.max(ball.radius + 1.5, ball.transformRadius * 0.65)
		for idx, blade in ipairs(ball.attachments) do
			if blade and blade.Parent then
				local angle = ball.transformSpin * 1.4 + (idx - 1) * (math.pi * 2 / #ball.attachments)
				local ox = math.cos(angle) * r
				local oz = math.sin(angle) * r
				blade.CFrame = CFrame.new(center + Vector3.new(ox, 0.3, oz)) * CFrame.Angles(0, -angle, math.rad(15))
			end
		end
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
		local ratio = math.clamp(block.hp / block.maxHP, 0.25, 1)
		if block.part then
			block.part.Color = cfg.Color:Lerp(Color3.fromRGB(255, 255, 255), (1 - ratio) * 0.45)
		end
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

function BreakoutEngine:ExecuteBlastBehavior(behavior: string, player: Player, ball: BallObj, skill: any, skillColor: Color3)
	local blastRadius = skill.BlastRadius or skill.Radius or 16
	local pushForce = skill.PushForce or 0
	local blastSq = blastRadius * blastRadius
	local ballWorldPos = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
	local targetBossPos = GameConfig.Boss.ShadowShogun.Position

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	vfxEvent:FireAllClients(behavior, {
		Position = ballWorldPos,
		Radius = blastRadius,
		Color = skillColor,
	})

	local minBlockX = -self.halfWidth + 3
	local maxBlockX = self.halfWidth - 3
	local minBlockZ = -self.halfDepth + 12
	local maxBlockZ = GameConfig.PADDLE_Z - 8

	local hitBlocks: { BlockObj } = {}
	for _, block in ipairs(self.blocks) do
		if not block.destroyed then
			local dx = block.x - ball.x
			local dz = block.z - ball.z
			local distSq = dx * dx + dz * dz
			if distSq <= blastSq then
				if pushForce > 0 then
					local dist = math.max(0.5, math.sqrt(distSq))
					local nx = dx / dist
					local nz = (behavior == "AirForceBlast") and -1.0 or (dz / dist)
					block.x = math.clamp(block.x + nx * pushForce, minBlockX, maxBlockX)
					block.z = math.clamp(block.z + nz * pushForce, minBlockZ, maxBlockZ)
					self:UpdateBlockCFrame(block)
				end
				table.insert(hitBlocks, block)
			end
		end
	end

	for _, block in ipairs(hitBlocks) do
		if not block.destroyed then
			self:DamageBlock(block, 2, player, true)
			if not self.running then
				return
			end
			if pushForce > 0 then
				for _, neighbor in ipairs(self.blocks) do
					if not neighbor.destroyed and neighbor.id ~= block.id then
						if math.abs(neighbor.x - block.x) < 5.2 and math.abs(neighbor.z - block.z) < 3.2 then
							self:DamageBlock(neighbor, 1, player, true)
							if not self.running then
								return
							end
						end
					end
				end
			end
		end
	end

	local bdx = (targetBossPos.X - self.arenaOrigin.X) - ball.x
	local bdz = (targetBossPos.Z - self.arenaOrigin.Z) - ball.z
	if (bdx * bdx + bdz * bdz) <= (blastRadius + 14) * (blastRadius + 14) then
		self.callbacks.onBossDamaged(145, player, ballWorldPos)
	else
		self.callbacks.onBossDamaged(80, player, targetBossPos)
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
	pState.energy -= skill.Cost

	local behavior: string = skill.Behavior or ""
	local skillColor: Color3 = skill.Color or hero.Color
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	local cutsceneEvent = Remotes.CutsceneEvent :: RemoteEvent

	local heroWorldPos = Vector3.new(self.arenaOrigin.X + pState.x, self.arenaOrigin.Y + 3.2, self.arenaOrigin.Z + GameConfig.PADDLE_Z + 1.5)
	local targetBossPos = GameConfig.Boss.ShadowShogun.Position

	local primaryBall = self:GetOrSpawnPrimaryBall(player)
	local ballWorldPos = primaryBall
		and Vector3.new(self.arenaOrigin.X + primaryBall.x, self.arenaOrigin.Y + primaryBall.radius + 0.25, self.arenaOrigin.Z + primaryBall.z)
		or heroWorldPos

	-- Fire HeroUltimate for HUD Kanji Cut-In Banner + Procedural Hero Pose
	vfxEvent:FireAllClients("HeroUltimate", {
		HeroId = hero.Id,
		HeroName = hero.Name,
		SkillKey = skill.Key,
		SkillId = skill.Id,
		Behavior = behavior,
		Kanji = skill.Kanji,
		Name = skill.Name,
		Origin = ballWorldPos,
		HeroOrigin = heroWorldPos,
		Target = targetBossPos,
		Radius = skill.Radius or skill.PullRadius or skill.BlastRadius or skill.ShockRadius or 8,
		Duration = skill.Duration or 4.5,
		Color = skillColor,
		SecondaryColor = hero.SecondaryColor,
		PlayerName = player.Name,
		UserId = player.UserId,
	})

	-- ===== ALL 16 R CUTSCENE ULTIMATES (2.5s Full World Freeze + CutsceneEvent) =====
	if CUTSCENE_BEHAVIORS[behavior] then
		local cutsceneDur = skill.CutsceneDuration or 2.5
		self:FreezeForCutscene(cutsceneDur)

		cutsceneEvent:FireAllClients({
			HeroId = hero.Id,
			HeroName = hero.Name,
			Behavior = behavior,
			SkillId = skill.Id,
			Name = skill.Name,
			Kanji = skill.Kanji,
			Duration = cutsceneDur,
			HeroPosition = heroWorldPos,
			BallPosition = ballWorldPos,
			BossPosition = targetBossPos,
			Color = skillColor,
			SecondaryColor = hero.SecondaryColor,
			PlayerName = player.Name,
			UserId = player.UserId,
		})

		task.delay(cutsceneDur, function()
			if not self.running then
				return
			end
			local afterNow = os.clock()
			local ball = self:GetOrSpawnPrimaryBall(player)

			if behavior == "AsuraBlades" then
				if ball then
					self:ClearBallTransform(ball)
					ball.transformBehavior = "AsuraBlades"
					ball.transformUntil = afterNow + (skill.Duration or 6.5)
					ball.transformColor = skillColor
					ball.transformDamageMult = skill.DamageMult or 3.2
					ball.transformSpeedMult = 1.15
					ball.piercing = true
					ball.radius = ball.baseRadius * 1.9
					ball.lastHitBy = player
					ball.part.Size = Vector3.new(ball.radius * 2, ball.radius * 2, ball.radius * 2)
					ball.part.Color = skillColor
					if ball.highlight then
						ball.highlight.FillColor = skillColor
					end
					if ball.vz > 0 then
						ball.vz = -math.abs(ball.vz)
					end
					self:AttachOrbitBladesToBall(ball, skillColor, 4, 6.8)

					for i = 1, 6 do
						local spread = ((i - 1) / 5) * 2 - 1
						local ang = spread * math.rad(48)
						self:CreateBall(ball.x, ball.z, math.sin(ang), -math.cos(ang), true, player, afterNow + 5.5, skillColor)
					end
				end
			elseif behavior == "HollowPurple" then
				if ball then
					self:ClearBallTransform(ball)
					local rMult = skill.RadiusMult or 2.8
					ball.transformBehavior = "HollowPurple"
					ball.transformUntil = afterNow + (skill.Duration or 7.0)
					ball.transformColor = skillColor
					ball.transformDamageMult = skill.DamageMult or 3.8
					ball.transformSpeedMult = 0.65
					ball.piercing = true
					ball.radius = ball.baseRadius * rMult
					ball.lastHitBy = player
					local bossLocalX = targetBossPos.X - self.arenaOrigin.X
					local bossLocalZ = targetBossPos.Z - self.arenaOrigin.Z
					local dx = bossLocalX - ball.x
					local dz = bossLocalZ - ball.z
					local d = math.sqrt(dx * dx + dz * dz)
					if d > 0.1 then
						ball.vx = (dx / d) * ball.speed
						ball.vz = (dz / d) * ball.speed
					else
						ball.vx = 0
						ball.vz = -ball.speed
					end
					ball.part.Size = Vector3.new(ball.radius * 2, ball.radius * 2, ball.radius * 2)
					ball.part.Color = skillColor
					if ball.highlight then
						ball.highlight.FillColor = skillColor
					end
				end
			else
				-- All 14 Cinematic Board-Wide Finisher Cutscenes (BajrangGun, TengaiShinsei, MalevolentShrine, MahoragaWheel, etc.)
				local blockDmg = (behavior == "TengaiShinsei" or behavior == "MalevolentShrine" or behavior == "UnitedStatesSmash") and 4 or 3
				for _, block in ipairs(self.blocks) do
					if not block.destroyed then
						self:DamageBlock(block, blockDmg, player, true)
						if not self.running then
							return
						end
					end
				end

				local bossDmg = skill.BossDamage or 460
				self.callbacks.onBossDamaged(bossDmg, player, targetBossPos)
				if not self.running then
					return
				end

				if behavior == "BajrangGun" then
					vfxEvent:FireAllClients("BajrangImpact", {
						Position = targetBossPos,
						Damage = bossDmg,
						Color = skillColor,
					})
				end
				vfxEvent:FireAllClients("CutsceneImpact", {
					Behavior = behavior,
					HeroId = hero.Id,
					Position = targetBossPos,
					Damage = bossDmg,
					Color = skillColor,
				})
			end
		end)
		return true
	end

	-- ===== ALL 32 Q & E BEHAVIORS =====
	self:ApplyHitstop(GameConfig.HITSTOP_ULTIMATE or 0.45)

	if not primaryBall then
		return true
	end

	if DASH_PIERCE_BEHAVIORS[behavior] then
		self:ClearBallTransform(primaryBall)
		primaryBall.transformBehavior = behavior
		primaryBall.transformUntil = now + (skill.Duration or 4.5)
		primaryBall.transformColor = skillColor
		primaryBall.transformDamageMult = 2.0
		primaryBall.transformSpeedMult = 1.38
		primaryBall.transformHitsLeft = skill.DashHits or 3
		primaryBall.piercing = true
		primaryBall.lastHitBy = player
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		if behavior == "BandanaDashSlash" then
			self:AttachBandanaAndKatanasToBall(primaryBall, skillColor)
		end
		self:SnapBallTowardNearestTarget(primaryBall, nil, 1.38)
		vfxEvent:FireAllClients(behavior, { Position = ballWorldPos, Color = skillColor })
	elseif CHAIN_SNAP_BEHAVIORS[behavior] then
		self:ClearBallTransform(primaryBall)
		primaryBall.transformBehavior = behavior
		primaryBall.transformUntil = now + (skill.Duration or 4.5)
		primaryBall.transformColor = skillColor
		primaryBall.transformDamageMult = (behavior == "BlackFlashChain") and 2.5 or 1.6
		primaryBall.transformSpeedMult = 1.28
		primaryBall.transformHitsLeft = skill.ChainHits or 5
		primaryBall.lastHitBy = player
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		self:SnapBallTowardNearestTarget(primaryBall, nil, 1.28)
		vfxEvent:FireAllClients(behavior, { Position = ballWorldPos, Color = skillColor })
	elseif PULL_VORTEX_BEHAVIORS[behavior] then
		self:ClearBallTransform(primaryBall)
		primaryBall.transformBehavior = behavior
		primaryBall.transformUntil = now + (skill.Duration or 4.5)
		primaryBall.transformColor = skillColor
		primaryBall.transformRadius = skill.PullRadius or 16
		primaryBall.transformSpeedMult = 0.8
		primaryBall.lastHitBy = player
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		vfxEvent:FireAllClients(behavior, { Position = ballWorldPos, Radius = primaryBall.transformRadius, Color = skillColor })
	elseif AURA_SHRED_BEHAVIORS[behavior] then
		self:ClearBallTransform(primaryBall)
		primaryBall.transformBehavior = behavior
		primaryBall.transformUntil = now + (skill.Duration or 4.5)
		primaryBall.transformColor = skillColor
		primaryBall.transformRadius = skill.Radius or 10
		primaryBall.transformDamageMult = 1.6
		primaryBall.transformSpeedMult = 0.95
		primaryBall.lastHitBy = player
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		if behavior == "SwordTornado" or behavior == "Rasenshuriken" then
			self:AttachOrbitBladesToBall(primaryBall, skillColor, 4, 6.8)
		end
		vfxEvent:FireAllClients(behavior, { Position = ballWorldPos, Radius = primaryBall.transformRadius, Color = skillColor })
	elseif CLONE_SPLIT_BEHAVIORS[behavior] then
		local count = math.min(skill.CloneCount or 8, math.max(0, MAX_TOTAL_BALLS - #self.balls))
		local expiresAt = now + (skill.Duration or 7.0)
		for i = 1, count do
			local spread = ((i - 1) / math.max(1, count - 1)) * 2 - 1
			local angle = spread * math.rad(58)
			self:CreateBall(primaryBall.x, primaryBall.z, math.sin(angle), -math.cos(angle), true, player, expiresAt, skillColor)
		end
		vfxEvent:FireAllClients(behavior, { Position = ballWorldPos, Count = count, Color = skillColor })
	elseif BLAST_PUSH_BEHAVIORS[behavior] then
		self:ExecuteBlastBehavior(behavior, player, primaryBall, skill, skillColor)
	elseif WAVE_SWEEP_BEHAVIORS[behavior] then
		local waveHalfW = (skill.Width or 26) * 0.5
		local centerX = pState.x
		vfxEvent:FireAllClients(behavior, {
			Position = heroWorldPos,
			Target = targetBossPos,
			Width = skill.Width or 26,
			Color = skillColor,
		})
		for _, block in ipairs(self.blocks) do
			if not block.destroyed and math.abs(block.x - centerX) <= waveHalfW and block.z >= -16 then
				self:DamageBlock(block, 2, player, true)
				if not self.running then
					return true
				end
			end
		end
		self.callbacks.onBossDamaged(95, player, targetBossPos)
	elseif MULTI_STRIKE_BEHAVIORS[behavior] then
		local strikeCount = skill.StrikeCount or 6
		local targets: { BlockObj } = {}
		for _, block in ipairs(self.blocks) do
			if not block.destroyed then
				table.insert(targets, block)
			end
		end
		local strikePositions: { Vector3 } = {}
		for _ = 1, math.min(strikeCount, #targets) do
			local pickIdx = math.random(1, #targets)
			local chosen = table.remove(targets, pickIdx)
			if chosen and not chosen.destroyed then
				table.insert(strikePositions, Vector3.new(self.arenaOrigin.X + chosen.x, self.blockY, self.arenaOrigin.Z + chosen.z))
				self:DamageBlock(chosen, 2, player, true)
				if not self.running then
					return true
				end
			end
		end
		table.insert(strikePositions, targetBossPos)
		self.callbacks.onBossDamaged(110, player, targetBossPos)
		vfxEvent:FireAllClients(behavior, {
			Position = ballWorldPos,
			Positions = strikePositions,
			Color = skillColor,
		})
	elseif behavior == "GiantBalloon" then
		self:ClearBallTransform(primaryBall)
		local rMult = skill.RadiusMult or 2.4
		primaryBall.transformBehavior = "GiantBalloon"
		primaryBall.transformUntil = now + (skill.Duration or 5.0)
		primaryBall.transformColor = skillColor
		primaryBall.transformRadius = skill.ShockRadius or 11
		primaryBall.transformDamageMult = 2.0
		primaryBall.transformSpeedMult = 0.9
		primaryBall.radius = primaryBall.baseRadius * rMult
		primaryBall.lastHitBy = player
		primaryBall.part.Size = Vector3.new(primaryBall.radius * 2, primaryBall.radius * 2, primaryBall.radius * 2)
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		self:TriggerBalloonShockwave(primaryBall)
	elseif behavior == "DoubleImpact" then
		-- Yuji Q: Divergent Fist (every bounce/hit triggers a delayed 2nd cursed strike!)
		self:ClearBallTransform(primaryBall)
		primaryBall.transformBehavior = "DoubleImpact"
		primaryBall.transformUntil = now + (skill.Duration or 5.0)
		primaryBall.transformColor = skillColor
		primaryBall.transformDamageMult = 1.8
		primaryBall.transformSpeedMult = 1.15
		primaryBall.lastHitBy = player
		primaryBall.part.Color = skillColor
		if primaryBall.highlight then
			primaryBall.highlight.FillColor = skillColor
		end
		vfxEvent:FireAllClients("DoubleImpact", { Position = ballWorldPos, Color = skillColor })
	end

	return true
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

	if PULL_VORTEX_BEHAVIORS[behavior] then
		local pullR = ball.transformRadius > 0 and ball.transformRadius or 16
		local pullRSq = pullR * pullR
		local crushDist = ball.radius + 2.4
		local canCrushTick = now >= ball.transformTickAt
		if canCrushTick then
			ball.transformTickAt = now + 0.28
		end

		for _, block in ipairs(self.blocks) do
			if not block.destroyed then
				local dx = ball.x - block.x
				local dz = ball.z - block.z
				local distSq = dx * dx + dz * dz
				if distSq <= pullRSq and distSq > 0.04 then
					local dist = math.sqrt(distSq)
					local pullSpeed = 16.5 * simDt
					block.x += (dx / dist) * math.min(pullSpeed, dist)
					block.z += (dz / dist) * math.min(pullSpeed, dist)
					self:UpdateBlockCFrame(block)

					if canCrushTick and dist <= crushDist then
						local dmg = (behavior == "KamuiWarp") and 3 or 2
						self:DamageBlock(block, dmg, ball.lastHitBy, false)
						if not self.running then
							return
						end
					end
				end
			end
		end

		if now >= ball.transformVfxAt then
			ball.transformVfxAt = now + 0.45
			vfxEvent:FireAllClients(behavior, {
				Position = worldPos,
				Radius = pullR,
				Color = ball.transformColor or Color3.fromRGB(55, 165, 255),
			})
		end
	elseif AURA_SHRED_BEHAVIORS[behavior] then
		local vortexR = ball.transformRadius > 0 and ball.transformRadius or 10.0
		local vortexSq = (vortexR + 2.2) * (vortexR + 2.2)

		if now >= ball.transformTickAt then
			ball.transformTickAt = now + 0.18
			for _, block in ipairs(self.blocks) do
				if not block.destroyed then
					local dx = block.x - ball.x
					local dz = block.z - ball.z
					if (dx * dx + dz * dz) <= vortexSq then
						self:DamageBlock(block, 1, ball.lastHitBy, false)
						if behavior == "WoodDragonCoil" then
							self:AddEnergy(ball.lastHitBy, 3)
						end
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
				self.callbacks.onBossDamaged(24, ball.lastHitBy, worldPos)
				if not self.running then
					return
				end
			end
		end

		if now >= ball.transformVfxAt then
			ball.transformVfxAt = now + 0.38
			vfxEvent:FireAllClients(behavior, {
				Position = worldPos,
				Radius = vortexR,
				Color = ball.transformColor or Color3.fromRGB(60, 255, 165),
			})
		end
	end
end

function BreakoutEngine:Step(dt: number)
	local now = os.clock()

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

	local bossCfg = GameConfig.Boss.ShadowShogun
	local bossLocalX = bossCfg.Position.X - self.arenaOrigin.X
	local bossLocalZ = bossCfg.Position.Z - self.arenaOrigin.Z
	local bossHalfW = bossCfg.HitboxSize.X * 0.5
	local bossHalfD = bossCfg.HitboxSize.Z * 0.5

	local minX = -self.halfWidth
	local maxX = self.halfWidth
	local minZ = -self.halfDepth

	for i = #self.balls, 1, -1 do
		local ball = self.balls[i]

		if ball.expiresAt and now >= ball.expiresAt then
			self:ClearBallAttachments(ball)
			ball.part:Destroy()
			table.remove(self.balls, i)
			continue
		end

		if ball.transformBehavior and ball.transformUntil > 0 and now >= ball.transformUntil then
			self:ClearBallTransform(ball)
		end

		self:StepBallTransformAura(ball, now, simDt)
		if not self.running then
			return
		end

		local isSupercharged = now < ball.superchargedUntil
		local targetSpeed = ball.speed * (isSupercharged and GameConfig.ALLEY_OOP_SPEED_MULT or 1.0) * ball.transformSpeedMult
		targetSpeed = math.min(targetSpeed, GameConfig.BALL_MAX_SPEED * 1.25)

		local curMag = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
		if curMag > 0.001 then
			ball.vx = (ball.vx / curMag) * targetSpeed
			ball.vz = (ball.vz / curMag) * targetSpeed
		end

		if not ball.transformBehavior then
			local col = isSupercharged and Color3.fromRGB(255, 225, 70) or (ball.customColor or ball.style.Color)
			ball.part.Color = col
			if ball.highlight then
				ball.highlight.FillColor = col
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

			if ball.z - ball.radius < minZ then
				ball.z = minZ + ball.radius
				ball.vz = math.abs(ball.vz)
				bouncedWall = true
			end

			if bouncedWall then
				if ball.transformBehavior == "GiantBalloon" then
					self:TriggerBalloonShockwave(ball)
					if not self.running then
						return
					end
				elseif ball.transformBehavior and CHAIN_SNAP_BEHAVIORS[ball.transformBehavior] and ball.transformHitsLeft > 0 then
					ball.transformHitsLeft -= 1
					self:SnapBallTowardNearestTarget(ball, nil, 1.28)
					local vfxEvent = Remotes.VFXEvent :: RemoteEvent
					vfxEvent:FireAllClients(ball.transformBehavior, {
						Position = Vector3.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z),
						Color = ball.transformColor or Color3.fromRGB(245, 245, 255),
					})
					if ball.transformHitsLeft <= 0 then
						self:ClearBallTransform(ball)
					end
				end
			end

			if ball.z > GameConfig.LOSE_Z then
				self:ClearBallAttachments(ball)
				ball.part:Destroy()
				table.remove(self.balls, i)
				removed = true

				if not ball.isClone and not self:HasPrimaryBall() then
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
					local hit, _, _ = circleIntersectsAABB(ball.x, ball.z, ball.radius, pState.x, pState.z, pState.width * 0.5, pState.depth * 0.5)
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
						elseif ball.transformBehavior and CHAIN_SNAP_BEHAVIORS[ball.transformBehavior] and ball.transformHitsLeft > 0 then
							ball.transformHitsLeft -= 1
							self:SnapBallTowardNearestTarget(ball, nil, 1.28)
							vfxEvent:FireAllClients(ball.transformBehavior, {
								Position = hitWorldPos,
								Color = ball.transformColor or Color3.fromRGB(245, 245, 255),
							})
						end

						ball.lastHitBy = player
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
					local hit, dx, dz = circleIntersectsAABB(ball.x, ball.z, ball.radius, block.x, block.z, block.halfW, block.halfD)
					if hit then
						if ball.piercing then
							local lastHit = ball.pierceCooldowns[block.id] or 0
							if now - lastHit >= PIERCE_BLOCK_COOLDOWN then
								ball.pierceCooldowns[block.id] = now
								local isDash = ball.transformBehavior and DASH_PIERCE_BEHAVIORS[ball.transformBehavior]
								local pierceDmg = isDash and 2 or 3
								self:DamageBlock(block, pierceDmg, ball.lastHitBy, false)
								if not self.running then
									return
								end

								if isDash and ball.transformBehavior then
									ball.transformHitsLeft -= 1
									local vfxEvent = Remotes.VFXEvent :: RemoteEvent
									vfxEvent:FireAllClients(ball.transformBehavior, {
										Position = Vector3.new(self.arenaOrigin.X + block.x, self.blockY, self.arenaOrigin.Z + block.z),
										Color = ball.transformColor or Color3.fromRGB(45, 225, 115),
									})
									if ball.transformHitsLeft > 0 then
										self:SnapBallTowardNearestTarget(ball, block.id, 1.38)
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
							if not self.running then
								return
							end

							if ball.transformBehavior == "DoubleImpact" then
								-- Divergent Fist delayed 2nd cursed impact!
								local capturedBlock = block
								local attacker = ball.lastHitBy
								local cColor = ball.transformColor or Color3.fromRGB(65, 165, 245)
								task.delay(0.18, function()
									if not self.running then
										return
									end
									if not capturedBlock.destroyed then
										self:DamageBlock(capturedBlock, 2, attacker, true)
									end
									local vfx = Remotes.VFXEvent :: RemoteEvent
									vfx:FireAllClients("DoubleImpact", {
										Position = Vector3.new(self.arenaOrigin.X + capturedBlock.x, self.blockY, self.arenaOrigin.Z + capturedBlock.z),
										Color = cColor,
									})
								end)
							elseif ball.transformBehavior == "GiantBalloon" then
								self:TriggerBalloonShockwave(ball)
								if not self.running then
									return
								end
							elseif ball.transformBehavior and CHAIN_SNAP_BEHAVIORS[ball.transformBehavior] and ball.transformHitsLeft > 0 then
								ball.transformHitsLeft -= 1
								self:SnapBallTowardNearestTarget(ball, block.id, 1.28)
								local vfxEvent = Remotes.VFXEvent :: RemoteEvent
								vfxEvent:FireAllClients(ball.transformBehavior, {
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
			local hitBoss, bdx, bdz = circleIntersectsAABB(ball.x, ball.z, ball.radius, bossLocalX, bossLocalZ, bossHalfW, bossHalfD)
			if hitBoss then
				if not ball.piercing then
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

					if ball.transformBehavior == "DoubleImpact" then
						local attacker = ball.lastHitBy
						local delayedDmg = math.floor(dmg * 0.75)
						task.delay(0.18, function()
							if self.running then
								self.callbacks.onBossDamaged(delayedDmg, attacker, hitPos)
							end
						end)
					elseif ball.transformBehavior == "GiantBalloon" then
						self:TriggerBalloonShockwave(ball)
						if not self.running then
							return
						end
					end
				end
			end
		end

		if not removed then
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			self:UpdateBallAttachments(ball, simDt)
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
