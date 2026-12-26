--!strict
-- Two-phase boss AI for Yomigura, the curse at the crossing (LV1), and what every boss shares: cadence, waves,
-- lanes, stuns, dodges and phases. The other stages build on it, see Shirogane.
-- Claw waves, rubble dropped on the players, cars thrown into the middle of the street that stay there as
-- obstacles, and a phase-2 mouth beam, with Stun / Energy Drain / Heart Loss and Perfect Dodge (+25 Energy)!

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))

local BossAI = {}
BossAI.__index = BossAI

local ESCAPE = 14 -- studs: falling debris always leaves everybody a safe spot this close. With the warning time that
-- is a brisk walk, no dash needed

export type BossCallbacks = {
	onBossDefeated: () -> (),
	onDodge: ((player: Player) -> ())?,
}

type SlashWaveObj = {
	part: BasePart,
	x: number,
	z: number,
	width: number,
	speed: number,
	resolvedPlayers: { [Player]: boolean },
	vx: number?, -- some drift sideways to where they were aimed
	onHit: ((player: Player, pState: any) -> ())?, -- instead of the usual stun
	cause: string?,
}

type MeteorObj = {
	part: BasePart,
	x: number,
	z: number,
	radius: number,
	elapsed: number,
	duration: number,
	startY: number,
	endY: number,
	met: { [Player]: boolean }?, -- shared by one volley: whom it has already hit, or who dashed through it
	-- cars only: thrown in an arc from the boss, parked where they land
	car: string?,
	fromX: number?,
	fromZ: number?,
	yaw: number?,
}

type PendingLaserObj = {
	centerX: number,
	worldCenterX: number,
	width: number,
	startZ: number,
	endZ: number,
	y: number,
	elapsed: number,
	duration: number,
}

local function getEffectsFolder(): Folder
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
	local effects = arena:FindFirstChild("Effects")
	if effects and effects:IsA("Folder") then
		return effects
	end
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = arena
	return folder
end

function BossAI.new(engine: any, playerStates: { [Player]: any }, callbacks: BossCallbacks, class: any?): any
	local self: any = setmetatable({}, class or BossAI)

	self.config = (GameConfig.Boss :: any)[engine.rules.Stage.Boss]
	self.engine = engine
	if engine then
		engine.bossAI = self
	end
	self.playerStates = playerStates
	self.callbacks = callbacks

	self.maxHP = engine.rules.BossHP
	self.hp = self.maxHP
	self.phase = 1
	self.running = false
	self.attackIndex = 0
	self.carsDue = 0 -- a throw of cars comes when this reaches 1
	self.nextAttackTimer = 2.5

	self.effectsFolder = getEffectsFolder()
	self.slashWaves = {} :: { SlashWaveObj }
	self.meteors = {} :: { MeteorObj }
	self.pendingLasers = {} :: { PendingLaserObj }
	self.heartbeatConn = nil :: RBXScriptConnection?

	return self
end

function BossAI:Start()
	if self.running then
		return
	end
	self.running = true
	self.nextAttackTimer = 2.5

	self.heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		if not self.running or self.hp <= 0 then
			return
		end
		-- Hold every timer and projectile while a cutscene plays or Time Stop is active (StarDelinquent / Golden Night Lord R)
		if self.engine and (self.engine:IsFrozen() or (self.engine.IsTimeStopped and self.engine:IsTimeStopped())) then
			return
		end
		local clampedDt = math.min(dt, 0.05)
		self:Step(clampedDt)
	end)
end

function BossAI:Stop()
	self.running = false
	if self.heartbeatConn then
		self.heartbeatConn:Disconnect()
		self.heartbeatConn = nil
	end
	self:ClearProjectiles()
end

function BossAI:ClearProjectiles()
	for _, wave in ipairs(self.slashWaves) do
		if wave.part and wave.part.Parent then
			wave.part:Destroy()
		end
	end
	table.clear(self.slashWaves)

	for _, meteor in ipairs(self.meteors) do
		if meteor.part and meteor.part.Parent then
			meteor.part:Destroy()
		end
	end
	table.clear(self.meteors)
	if self.engine then
		self.engine.carsInAir = 0
	end
	table.clear(self.pendingLasers)
end

function BossAI:TakeDamage(amount: number, _attacker: Player?, hitPos: Vector3?)
	if not self.running or self.hp <= 0 then
		return
	end

	self.hp = math.max(0, self.hp - math.floor(amount))

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	vfxEvent:FireAllClients("BossHit", {
		Position = hitPos or self.config.Position,
		Damage = math.floor(amount),
		BossHP = self.hp,
		BossMaxHP = self.maxHP,
	})

	if self.phase == 1 and self.hp > 0 and (self.hp / self.maxHP) <= self.config.Phase2Threshold then
		self.phase = 2
		FusionSpecials.OnBossPhaseChange(self.engine)
		self:OnPhase2()
	end

	if self.hp <= 0 then
		self.running = false
		self:ClearProjectiles()
		vfxEvent:FireAllClients("BossDefeated", {
			Position = self.config.Position,
			BossName = self.config.Name,
		})
		self.callbacks.onBossDefeated()
	end
end

function BossAI:OnPhase2()
	(Remotes.VFXEvent :: RemoteEvent):FireAllClients("BossPhase2", { Position = self.config.Position, BossName = self.config.Name })
end

function BossAI:GetActivePlayerXs(): { number }
	local xs: { number } = {}
	for _, pState in pairs(self.playerStates) do
		table.insert(xs, pState.x)
	end
	if #xs == 0 then
		table.insert(xs, 0)
	end
	return xs
end

local function standing(pState: any): Vector3
	local origin = GameConfig.ARENA_ORIGIN
	return Vector3.new(origin.X + pState.x, origin.Y + 2.5, origin.Z + GameConfig.PADDLE_Z)
end

-- True when this attack does nothing to them: dashed through (rewarded), or stunned only a moment ago. Nobody is
-- hit twice in a row, so there is always time to get back to the ball.
function BossAI:Spared(player: Player, pState: any): boolean
	local now = self.engine.clock:Now()
	if pState.isDashing or now < pState.dashIFramesUntil then
		local bonus = self.config.PerfectDodgeEnergy
		self.engine:AddEnergy(player, bonus)
		if HeroPowers.AddHealCharge then
			HeroPowers.AddHealCharge(self.engine, 10, false)
		end
		if self.callbacks.onDodge then
			self.callbacks.onDodge(player)
		end
		;(Remotes.VFXEvent :: RemoteEvent):FireAllClients("PerfectDodge", {
			Position = standing(pState),
			EnergyGain = bonus,
			PlayerName = player.Name,
			UserId = player.UserId,
		})
		return true
	end
	if now < (pState.cleanseImmuneUntil or 0) then
		return true
	end
	return now < (pState.stunUntil or 0) + self.config.StunGrace
end

-- `cause`: which attack it was, for the note on the player's screen (Client/HitNote)
function BossAI:ResolvePlayerHit(player: Player, pState: any, isHeavyLaser: boolean, cause: string?)
	if self:Spared(player, pState) then
		return
	end
	local now = self.engine.clock:Now()
	local pos = standing(pState)
	local vfxEvent = Remotes.VFXEvent :: RemoteEvent

	-- HIT! Stun and drain 15 Energy. The beam takes a heart instead of a long stun: with both, one mistake
	-- would cost the ball as well, and so a second heart. A boss with HeartOnHeavy = false keeps the short stun only.
	local takesHeart = isHeavyLaser and self.config.HeartOnHeavy ~= false
	local stunDur = isHeavyLaser and self.config.LaserStunDuration or self.config.StunDuration
	local drain = self.config.EnergyDrain or 15
	pState.stunUntil = math.max(pState.stunUntil or 0, now + stunDur)
	pState.energy = math.max(0, pState.energy - drain)

	vfxEvent:FireAllClients("PlayerStunned", {
		Position = pos,
		Duration = stunDur,
		EnergyDrain = drain,
		PlayerName = player.Name,
		UserId = player.UserId,
		Cause = cause,
		Heart = takesHeart,
	})

	if takesHeart and self.engine then
		self.engine:DeductHeart(1)
	end
end

function BossAI:Step(dt: number)
	local origin = GameConfig.ARENA_ORIGIN

	-- 1. Attack cadence timer
	self.nextAttackTimer -= dt / FusionSpecials.GetBossCadenceMult(self.engine) -- a slowed boss waits longer, also for the attack already due
	if self.nextAttackTimer <= 0 then
		local again: number? = self:ExecuteNextAttack() -- a boss who could not attack just now says when to ask again
		local cadence = (self.phase == 2) and (self.config.Phase2Cadence or 4.2) or (self.config.Phase1Cadence or 5.5)
		self.nextAttackTimer = again or cadence
	end

	-- What is in the air hangs there while a fusion holds time (StoppedBarrage); he himself goes on
	local held = FusionSpecials.IsTimeHeld(self.engine)
	if self.wasHeld and not held then
		self:WarnAgain()
	end
	self.wasHeld = held
	-- and falls and flies slower through a fusion's snow (EclipseSnow)
	local pace = FusionSpecials.GetProjectilePace(self.engine)
	if pace < (self.wasPace or 1) and not held then
		self:WarnAgain() -- the marks on the street would run out too early
	end
	self.wasPace = pace

	-- 2. Move visible 3D Dark Katana Slash Waves
	for i = held and 0 or #self.slashWaves, 1, -1 do
		local wave = self.slashWaves[i]
		wave.z += wave.speed * dt * pace
		wave.x += (wave.vx or 0) * dt * pace
		if wave.part and wave.part.Parent then
			wave.part.CFrame = CFrame.new(origin.X + wave.x, origin.Y + 2.0, origin.Z + wave.z)
		end

		-- ดาบล่าปีศาจ (Shouting Anti-Magic Boy E): สะท้อนคลื่นดาบหรือกระสุนบอสที่ผ่านใกล้บอลในรัศมี 8
		if self.engine and HeroPowers.CheckReflect then
			local reflected, refDmg, refOwner = HeroPowers.CheckReflect(self.engine, wave.x, wave.z)
			if reflected then
				if wave.part and wave.part.Parent then
					wave.part:Destroy()
				end
				table.remove(self.slashWaves, i)
				if self.engine.callbacks and self.engine.callbacks.onBossDamaged then
					self.engine.callbacks.onBossDamaged(refDmg, refOwner, Vector3.new(origin.X + wave.x, origin.Y + 4, origin.Z + wave.z))
				end
				continue
			end
		end

		if math.abs(wave.z - GameConfig.PADDLE_Z) <= 2.4 then
			for player, pState in pairs(self.playerStates) do
				if not wave.resolvedPlayers[player] then
					if math.abs(pState.x - wave.x) <= wave.width * 0.5 then -- what you see is what hits
						wave.resolvedPlayers[player] = true
						if wave.onHit then
							wave.onHit(player, pState)
						else
							self:ResolvePlayerHit(player, pState, false, wave.cause or "ClawWave")
						end
					end
				end
			end
		end

		if wave.z >= 38 then
			if wave.part and wave.part.Parent then
				wave.part:Destroy()
			end
			table.remove(self.slashWaves, i)
		end
	end

	-- 3. Move visible 3D Falling Shadow Meteors (Y = 38 -> Y = 2 over 1.6s)
	for i = held and 0 or #self.meteors, 1, -1 do
		local m = self.meteors[i]
		m.elapsed += dt * pace
		local alpha = math.clamp(m.elapsed / m.duration, 0, 1)
		local curY = m.startY + (m.endY - m.startY) * (alpha * alpha)
		if m.part and m.part.Parent then
			if m.car then
				local x = (m.fromX :: number) + (m.x - (m.fromX :: number)) * alpha
				local z = (m.fromZ :: number) + (m.z - (m.fromZ :: number)) * alpha
				local y = m.startY + (m.endY - m.startY) * alpha + math.sin(alpha * math.pi) * 20
				local spin = 1 - alpha -- tumbles, and comes down on its wheels
				m.part.CFrame = CFrame.new(origin.X + x, y, origin.Z + z) * CFrame.Angles(spin * 11, (m.yaw :: number) + spin * 5, spin * 3)
			else
				m.part.CFrame = CFrame.new(origin.X + m.x, curY, origin.Z + m.z) * CFrame.Angles(m.elapsed * 4, m.elapsed * 3, 0)
			end
		end

		-- ดาบล่าปีศาจ (Shouting Anti-Magic Boy E): สะท้อนอุกกาบาตบอสที่ตกใกล้บอลในรัศมี 8
		if not m.car and alpha >= 0.65 and self.engine and HeroPowers.CheckReflect then
			local reflected, refDmg, refOwner = HeroPowers.CheckReflect(self.engine, m.x, m.z)
			if reflected then
				if m.part and m.part.Parent then
					m.part:Destroy()
				end
				table.remove(self.meteors, i)
				if self.engine.callbacks and self.engine.callbacks.onBossDamaged then
					self.engine.callbacks.onBossDamaged(refDmg, refOwner, Vector3.new(origin.X + m.x, origin.Y + 4, origin.Z + m.z))
				end
				continue
			end
		end

		if m.elapsed >= m.duration then
			local impactPos = Vector3.new(origin.X + m.x, origin.Y + 1.0, origin.Z + m.z)
			if m.car then
				self.engine.carsInAir -= 1
				self.engine:LandCar(m.x, m.z, m.car, m.yaw :: number)
			else
				for player, pState in pairs(self.playerStates) do
					if math.abs(pState.x - m.x) <= m.radius and not m.met[player] then
						m.met[player] = true
						self:ResolvePlayerHit(player, pState, false, "Debris")
					end
				end
			end

			local vfxEvent = Remotes.VFXEvent :: RemoteEvent
			vfxEvent:FireAllClients("BossImpact", {
				Type = "DarkMeteor",
				Positions = { impactPos },
				Radius = m.radius,
			})

			if m.part and m.part.Parent then
				m.part:Destroy()
			end
			table.remove(self.meteors, i)
		end
	end

	-- 4. Resolve pending Phase 2 Heavy Shadow Lasers
	for i = #self.pendingLasers, 1, -1 do
		local laser = self.pendingLasers[i]
		laser.elapsed += dt
		if laser.elapsed >= laser.duration then
			-- ดาบล่าปีศาจ (Shouting Anti-Magic Boy E): สะท้อนลำแสงบอสถ้าผ่านใกล้บอลในรัศมี 8
			if self.engine and HeroPowers.CheckReflect then
				local reflected, refDmg, refOwner = HeroPowers.CheckReflect(self.engine, laser.centerX, GameConfig.PADDLE_Z - 4)
				if reflected then
					table.remove(self.pendingLasers, i)
					if self.engine.callbacks and self.engine.callbacks.onBossDamaged then
						self.engine.callbacks.onBossDamaged(refDmg, refOwner, Vector3.new(laser.worldCenterX, laser.y + 4, laser.endZ))
					end
					continue
				end
			end
			local halfW = laser.width * 0.5
			local heartsBefore = self.engine.hearts
			for player, pState in pairs(self.playerStates) do
				if math.abs(pState.x - laser.centerX) <= halfW then
					-- one shot costs the team one heart at most, however many it catches (none with HeartOnHeavy = false)
					self:ResolvePlayerHit(player, pState, self.engine.hearts == heartsBefore, self.config.LaserLook or "ShadowSlashLaser")
					if not self.running then
						return
					end
				end
			end

			local vfxEvent = Remotes.VFXEvent :: RemoteEvent
			vfxEvent:FireAllClients("BossImpact", {
				Type = self.config.LaserLook or "ShadowSlashLaser",
				CenterX = laser.worldCenterX,
				Width = laser.width,
				StartZ = laser.startZ,
				EndZ = laser.endZ,
				Y = laser.y + 0.8,
			})
			table.remove(self.pendingLasers, i)
		end
	end
end

-- The marks on the street ran out while time stood still, or will before it lands: whatever is still coming down gets a new one.
function BossAI:WarnAgain()
	local origin = GameConfig.ARENA_ORIGIN
	for _, m in self.meteors do
		(Remotes.BossAttackWarning :: RemoteEvent):FireAllClients({
			Type = "DarkMeteor",
			Positions = { Vector3.new(origin.X + m.x, origin.Y + 0.4, origin.Z + m.z) },
			Radius = m.radius,
			Duration = math.max(0.1, m.duration - m.elapsed) / FusionSpecials.GetProjectilePace(self.engine),
		})
	end
end

function BossAI:ExecuteNextAttack(): number?
	if not self.running then
		return nil
	end

	self.attackIndex += 1
	-- The opening layout never grows back. Every second attack the boss also throws cars into the open middle.
	if self.attackIndex % 2 == 0 then
		self.carsDue += 1 / FusionSpecials.GetSummonCadenceMult(self.engine) -- held back by a fusion, it is every second time only
	end
	if self.carsDue >= 1 then
		self.carsDue = 0
		self:ThrowCars((self.phase == 2 or self.engine:GetActiveBlockCount() < 14) and 2 or 1)
	end

	if self.phase == 1 then
		-- Phase 1 alternates Dark Katana Slash Wave and Falling Shadow Meteors
		if self.attackIndex % 2 == 1 then
			self:TriggerDarkKatanaSlashWave()
		else
			self:TriggerFallingMeteors()
		end
	else
		-- Phase 2 rotates Dark Katana Slash Wave -> Falling Meteors -> Heavy Shadow Laser
		local mod = self.attackIndex % 3
		if mod == 1 then
			self:TriggerDarkKatanaSlashWave()
		elseif mod == 2 then
			self:TriggerFallingMeteors()
		else
			self:TriggerHeavyShadowLaser()
		end
	end
	return nil
end

function BossAI:TriggerDarkKatanaSlashWave()
	local origin = GameConfig.ARENA_ORIGIN
	local playerXs = self:GetActivePlayerXs()
	local targetX = math.clamp(playerXs[math.random(1, #playerXs)], -self.engine.rules.ReachX + 2, self.engine.rules.ReachX - 2)
	local width = self.config.SlashWaveWidth or 10
	local speed = self.config.SlashWaveSpeed or 38

	local wavePart = Kit.FX_Slash:Clone() :: BasePart -- crescent claw wave, convex side toward the players
	wavePart.Name = "ClawWave"
	wavePart.Size = Vector3.new(width, 0.9, 5)
	wavePart.Material = Enum.Material.Neon
	wavePart.Color = Color3.fromRGB(255, 35, 60)
	wavePart.CFrame = CFrame.new(origin.X + targetX, origin.Y + 2.0, origin.Z - 30)
	wavePart.Parent = self.effectsFolder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 35, 60)
	light.Range = 20
	light.Brightness = 3.2
	light.Parent = wavePart

	local wave: SlashWaveObj = {
		part = wavePart,
		x = targetX,
		z = -30,
		width = width,
		speed = speed,
		resolvedPlayers = {},
	}
	table.insert(self.slashWaves, wave)

	local vfxEvent = Remotes.VFXEvent :: RemoteEvent
	vfxEvent:FireAllClients("BossSlashWave", {
		Position = wavePart.Position,
		Width = width,
	})
end

-- How far somebody at x has to go to stand clear of all these landing spots. math.huge: no safe spot at all.
function BossAI.Escape(x: number, spots: { number }, radius: number, reach: number): number
	local clear = radius + 0.5
	local function safe(at: number): boolean
		if math.abs(at) > reach then
			return false
		end
		for _, s in spots do
			if math.abs(at - s) < clear - 0.001 then
				return false
			end
		end
		return true
	end
	if safe(x) then
		return 0
	end
	local best = math.huge
	for _, s in spots do
		for _, at in { s - clear, s + clear } do
			if safe(at) then
				best = math.min(best, math.abs(at - x))
			end
		end
	end
	return best
end

-- Where one volley comes down: close to the players, but never so that somebody cannot get away.
function BossAI.Volley(playerXs: { number }, count: number, radius: number, reach: number): { number }
	local spots: { number } = {}
	for i = 1, count do
		local baseX = playerXs[((i - 1) % #playerXs) + 1]
		for _ = 1, 8 do
			local jitter = (i == 1) and math.random(-2, 2) or math.random(-14, 14)
			table.insert(spots, math.clamp(baseX + jitter, -reach, reach))
			local fair = true
			for _, x in playerXs do
				fair = fair and BossAI.Escape(x, spots, radius, reach) <= ESCAPE
			end
			if fair then
				break
			end
			table.remove(spots)
		end
	end
	return spots
end

function BossAI:TriggerFallingMeteors()
	local count = (self.phase == 2) and (self.config.MeteorCountP2 or 3) or (self.config.MeteorCountP1 or 2)
	count += self.engine.rules.ExtraMeteors
	local radius = self.config.MeteorRadius or 6.5
	local fallDuration = 1.6
	local origin = GameConfig.ARENA_ORIGIN
	local playerXs = self:GetActivePlayerXs()

	local positions: { Vector3 } = {}
	local met: { [Player]: boolean } = {}

	for i, targetX in BossAI.Volley(playerXs, count, radius, self.engine.rules.ReachX) do
		local targetZ = GameConfig.PADDLE_Z

		table.insert(positions, Vector3.new(origin.X + targetX, origin.Y + 0.4, origin.Z + targetZ))

		local prop = i % 2 == 1 and "RubbleB" or "RubbleA" -- cars are kept for the middle of the street
		local sphere = Kit[prop]:Clone() :: BasePart
		sphere.Name = "HurledDebris"
		sphere.Size *= prop == "RubbleB" and 0.8 or 1.2
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 11, 4
		fire.Color, fire.SecondaryColor = Color3.fromRGB(255, 90, 50), Color3.fromRGB(120, 20, 60)
		fire.Parent = sphere
		sphere.CFrame = CFrame.new(origin.X + targetX, 38, origin.Z + targetZ)
		sphere.Parent = self.effectsFolder

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 40, 50)
		light.Range = 22
		light.Brightness = 3.5
		light.Parent = sphere

		table.insert(self.meteors, {
			part = sphere,
			x = targetX,
			z = targetZ,
			radius = radius,
			elapsed = 0,
			duration = fallDuration,
			startY = 38,
			endY = origin.Y + 2.0,
			met = met,
		})
	end

	local warningRemote = Remotes.BossAttackWarning :: RemoteEvent
	warningRemote:FireAllClients({
		Type = "DarkMeteor",
		Positions = positions,
		Radius = radius,
		Duration = fallDuration / FusionSpecials.GetProjectilePace(self.engine),
	})
end

function BossAI:TriggerHeavyShadowLaser()
	local warningTime = self.config.LaserWarningTime or 1.6
	local laserWidth = self.config.LaserWidth or 10
	local origin = GameConfig.ARENA_ORIGIN
	local playerXs = self:GetActivePlayerXs()

	local targetX = math.clamp(playerXs[math.random(1, #playerXs)], -self.engine.rules.ReachX + 3, self.engine.rules.ReachX - 3)
	local worldCenterX = origin.X + targetX
	local startZ = origin.Z + GameConfig.BOSS_Z
	local endZ = origin.Z + GameConfig.LOSE_Z
	local y = origin.Y + 0.4

	local warningRemote = Remotes.BossAttackWarning :: RemoteEvent
	warningRemote:FireAllClients({
		Type = self.config.LaserLook or "ShadowSlashLaser",
		CenterX = worldCenterX,
		Width = laserWidth,
		StartZ = startZ,
		EndZ = endZ,
		Y = y,
		Duration = warningTime,
		IsHeavy = true,
	})

	table.insert(self.pendingLasers, {
		centerX = targetX,
		worldCenterX = worldCenterX,
		width = laserWidth,
		startZ = startZ,
		endZ = endZ,
		y = y,
		elapsed = 0,
		duration = warningTime,
	})
end

function BossAI:ThrowCars(count: number)
	local cfg = GameConfig.BlockTypes.Car
	local origin = GameConfig.ARENA_ORIGIN
	local flight = 1.5
	local positions: { Vector3 } = {}
	for i = 1, count do
		local x, z = self.engine:FindObstacleSpot(cfg.Size.X / 2, cfg.Size.Z / 2)
		-- two cars of one throw must not pick the same spot
		for _, m in ipairs(self.meteors) do
			if x and m.car and math.abs(m.x - x) < cfg.Size.X + 1 and math.abs(m.z - z) < cfg.Size.Z + 1 then
				x = nil
				break
			end
		end
		if not x then
			break -- the street is full; what is there stays there
		end
		local mesh = (self.attackIndex // 2 + i) % 2 == 0 and "Taxi" or "Wreck"
		local car = Kit[mesh]:Clone() :: BasePart
		car.Name = "HurledCar"
		car.Size *= GameConfig.CAR_SCALE
		car.CFrame = CFrame.new(origin.X, origin.Y + 14, origin.Z + GameConfig.BOSS_Z + 6)
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 7, 3
		fire.Color, fire.SecondaryColor = Color3.fromRGB(255, 120, 60), Color3.fromRGB(120, 20, 60)
		fire.Parent = car
		car.Parent = self.effectsFolder
		self.engine.carsInAir += 1
		table.insert(self.meteors, {
			part = car,
			x = x,
			z = z,
			radius = 5,
			elapsed = 0,
			duration = flight,
			startY = origin.Y + 14,
			endY = origin.Y + car.Size.Y / 2,
			car = mesh,
			fromX = (i % 2 == 0) and -6 or 6,
			fromZ = GameConfig.BOSS_Z + 6,
			yaw = (math.random() < 0.5 and 1 or -1) * math.pi / 2 + (math.random() - 0.5) * 0.3,
		})
		table.insert(positions, Vector3.new(origin.X + x, origin.Y + 0.4, origin.Z + z))
	end
	if #positions == 0 then
		return
	end
	(Remotes.BossAttackWarning :: RemoteEvent):FireAllClients({
		Type = "DarkMeteor",
		Positions = positions,
		Radius = 5,
		Duration = flight / FusionSpecials.GetProjectilePace(self.engine),
	})
end

return BossAI
