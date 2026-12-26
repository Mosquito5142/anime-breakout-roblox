--!strict
-- LV3: Verdan, the sorcerer of the ruined castle. He cannot be brought down: the match lasts until the hearts are
-- gone and the score is the damage dealt. Every step of it (TeamRules.Step) he attacks more often and hides behind
-- a rune shield that has to be broken first.
-- He throws bolts, fans them over the whole line, closes a cage of roots with one way out, lets thorns burst out of
-- a lane (a short stun, never a heart: here only a lost ball costs one) and opens two gates that swap balls.
-- His witches: Carmine mirrors left and right, Mauve drains energy and sends false balls, Fern ties shields down.
-- What he lets grow out of the floor (Summon) includes rune stones: his shield wards them, and each one broken
-- takes a piece of it along.
-- Their visits, landing times and curses work as in Shirogane, which this builds on.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local BossAI = require(script.Parent:WaitForChild("BossAI"))
local Shirogane = require(script.Parent:WaitForChild("Shirogane"))
local FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))

local Verdan: any = setmetatable({}, { __index = Shirogane })
Verdan.__index = Verdan
Verdan.Cast = { "Carmine", "Mauve", "Fern" }
Verdan.SweepsProps = false

local ORIGIN = GameConfig.ARENA_ORIGIN
local WALL = GameConfig.ARENA_WIDTH / 2
local PADDLE_Z = GameConfig.PADDLE_Z
Verdan.Plan = {
	{ "Bolts", "Gates", "Fan", "Thorns" },
	{ "Bolts", "Thorns", "Fan", "Gates", "Cage", "Bolts", "Thorns" },
}
local GHOST_R = 2.2

type Ghost = { part: BasePart, x: number, z: number, vx: number, vz: number }

function Verdan.new(engine: any, playerStates: { [Player]: any }, callbacks: BossAI.BossCallbacks): any
	local self = Shirogane.new(engine, playerStates, callbacks, Verdan)
	self.dealt = 0
	self.level = 0 -- whole steps of damage taken so far
	self.shield = nil :: { HP: number, Max: number }?
	self.ghosts = {} :: { Ghost }
	return self
end

local function warn(d: any)
	(Remotes.BossAttackWarning :: RemoteEvent):FireAllClients(d)
end
local function show(kind: string, d: any)
	(Remotes.VFXEvent :: RemoteEvent):FireAllClients(kind, d)
end

function Verdan:ClearProjectiles()
	Shirogane.ClearProjectiles(self)
	for _, g in self.ghosts do
		g.part:Destroy()
	end
	table.clear(self.ghosts)
	self.engine.portals = nil
end

------------------------------------------------------------------ taking damage
-- The rune shield takes its part first. Returns what gets through to him, which is all that counts as score.
function Verdan:Absorb(amount: number): number
	local s = self.shield
	if not s or not self.running then
		return amount
	end
	local took = math.min(s.HP, amount)
	s.HP -= took
	if s.HP <= 0 then
		self.shield = nil
		self:WardStones(false)
		self.nextAttackTimer = math.max(self.nextAttackTimer, 2) -- a moment to enjoy it
		show("RuneBreak", {})
	else
		show("RuneHit", { Share = s.HP / s.Max })
	end
	return amount - took
end

function Verdan:TakeDamage(amount: number, _attacker: Player?, hitPos: Vector3?)
	if not self.running then
		return
	end
	amount = math.floor(amount)
	self.dealt += amount
	show("BossHit", { Position = hitPos or self.config.Position, Damage = amount })
	local level = self.dealt // self.engine.rules.Step
	if level > self.level then
		self.level = level
		local hp = math.floor(self.config.RuneHP * self.engine.rules.Step / self.engine.rules.Stage.Step + 0.5)
		self.shield = { HP = hp, Max = hp }
		show("RuneShield", { Level = level })
		self:WardStones(true)
		if level >= 2 and self.phase == 1 then
			self.phase = 2
			FusionSpecials.OnBossPhaseChange(self.engine)
			self:OnPhase2()
		end
	end
end

function Verdan:WardStones(on: boolean)
	for _, b in self.engine.blocks do
		if b.typeId == "RuneStone" and not b.destroyed then
			self.engine:SetWard(b, on)
		end
	end
end

function Verdan:PropLanded(block: any)
	if not block or block.typeId ~= "RuneStone" then
		return
	end
	if self.shield then
		self.engine:SetWard(block, true)
	end
	block.onBreak = function()
		if self.shield then
			self:Absorb(math.ceil(self.shield.Max * self.config.Summon.RuneCut))
		end
	end
end

------------------------------------------------------------------ attacks
function Verdan:Cadence(): number
	local cfg = self.config
	return math.max(cfg.CadenceMin, cfg.Cadence * cfg.CadenceStep ^ self.level)
end

function Verdan:VisitGap(): number
	local cfg = self.config
	return math.max(cfg.VisitGapMin, cfg.VisitGap * cfg.CadenceStep ^ self.level)
end

-- Bolts out of his book, one to each spot. They leave together and land together.
function Verdan:Bolts(): number?
	local cfg = self.config
	local fromZ = GameConfig.BOSS_Z + 9
	local flight = (PADDLE_Z - 2.4 - fromZ) / cfg.BoltSpeed
	if not self:Book(cfg.BoltWarning + flight) then
		return nil
	end
	local n = cfg.Bolts + self.phase - 1 + self.engine.rules.ExtraMeteors
	local spots = BossAI.Volley(self:GetActivePlayerXs(), n, cfg.BoltWidth / 2, self.engine.rules.ReachX)
	warn({ Type = "Bolts", Spots = spots, Width = cfg.BoltWidth, Duration = cfg.BoltWarning + flight, Charge = cfg.BoltWarning })
	self:Later(cfg.BoltWarning, function()
		local met = {} -- one volley hits nobody twice
		for _, x in spots do
			local part = Kit.FX_Slash:Clone() :: BasePart
			part.Name = "RuneBolt"
			part.Size = Vector3.new(cfg.BoltWidth, 0.9, 4)
			part.Material, part.Color = Enum.Material.Neon, Color3.fromHex("5CFF9E")
			part.CFrame = CFrame.new(ORIGIN.X, ORIGIN.Y + 2, ORIGIN.Z + fromZ)
			part.Parent = self.effectsFolder
			table.insert(self.slashWaves, { part = part, x = 0, z = fromZ, width = cfg.BoltWidth, speed = cfg.BoltSpeed, vx = x / flight, resolvedPlayers = met, cause = "Bolts" })
		end
	end)
	return 0
end

function Verdan:Thorns(): number?
	if not self:Book(self.config.LaserWarningTime) then
		return nil
	end
	self:TriggerHeavyShadowLaser()
	return 0
end

-- Two gates in the open middle. A ball that goes into one is held for a moment in the other, then flies on.
function Verdan:Gates(): number?
	local cfg = self.config
	local r = cfg.GateRadius
	if self.engine.portals or self.gatesComing or self.propsComing > 0 then
		return self:Bolts()
	end
	local spots: { { x: number, z: number } } = {}
	for _, side in { -1, 1 } do
		for _ = 1, 12 do
			local x, z = self.engine:FindObstacleSpot(r + 0.5, r + 0.5)
			if x and x * side >= 7 and z <= 12 then
				table.insert(spots, { x = x, z = z :: number })
				break
			end
		end
	end
	if #spots < 2 then
		return self:Bolts() -- no room
	end
	self.gatesComing = true
	warn({ Type = "Gates", Spots = spots, Radius = r, Duration = cfg.GateWarning, Time = cfg.GateTime })
	self:Later(cfg.GateWarning, function()
		self.gatesComing = false
		self.engine.portals = spots
		self.gatesUntil = self:Now() + cfg.GateTime
	end)
	return 0
end

-- A fan of bolts from one wall to the other.
function Verdan:Fan(): number?
	return self:Strips("BoltFan", self.config.MarchWarning, self.config.MarchStep)
end

-- Roots shoot up everywhere but in one gap.
function Verdan:Cage(): number?
	return self:Gap("Cage", self.config.CageWarning, 0) or self:Bolts()
end

------------------------------------------------------------------ witches
-- One volley of a witch: whoever it catches carries her curse for `curse` seconds.
function Verdan:Spell(h: any, act: string, delay: number, more: number, curse: number, onHit: (Player, any) -> ()): number
	local cfg = self.config
	return self:HelperVolley(h, act, delay, more + self:Crowd(), { Wind = cfg.SpellWarning, Width = cfg.SpellWidth, Speed = cfg.SpellSpeed }, h.kind, function(player, pState)
		if not self:Spared(player, pState) then
			self.curseUntil = math.max(self.curseUntil, self:Now() + curse)
			onHit(player, pState)
		end
	end)
end

local function tell(kind: string, player: Player, pState: any, duration: number)
	show(kind, { UserId = player.UserId, Position = Vector3.new(ORIGIN.X + pState.x, ORIGIN.Y + 2.5, ORIGIN.Z + PADDLE_Z), Duration = duration })
end

function Verdan:Carmine(h: any): number
	local cfg = self.config
	return self:Spell(h, "mirror", 0, 2, cfg.MirrorTime, function(player, pState)
		pState.mirrorUntil = self:Now() + cfg.MirrorTime
		tell("Mirrored", player, pState, cfg.MirrorTime)
	end)
end

function Verdan:Fern(h: any): number
	local cfg = self.config
	return self:Spell(h, "vines", 0, 2, cfg.VineTime, function(player, pState)
		pState.vineUntil = self:Now() + cfg.VineTime
		pState.slowUntil = pState.vineUntil
		tell("Tied", player, pState, cfg.VineTime)
	end)
end

-- A dash tears the vines, whatever its cooldown says. True when there were any.
function Verdan:TearVines(player: Player, pState: any): boolean
	if not pState.vineUntil then
		return false
	end
	pState.vineUntil, pState.slowUntil = nil, 0
	tell("VinesTorn", player, pState, 0)
	return true
end

-- False balls first, then the moths that drink energy.
function Verdan:Mauve(h: any): number
	local cfg = self.config
	self:Act(h, "ghosts", 0.8, 0)
	self:Later(0.8, function()
		for k = 1, cfg.Ghosts do
			self:SendGhost(h.x, h.z + 4, k * 2 - 1 - cfg.Ghosts)
		end
	end)
	return self:Spell(h, "drain", 1.1, 1, 0, function(player, pState)
		self:Drain(player, pState, cfg.Drain)
	end)
end

function Verdan:Drain(player: Player, pState: any, amount: number, ghost: boolean?)
	pState.energy = math.max(0, pState.energy - amount)
	show("Drained", { UserId = player.UserId, Amount = amount, Ghost = ghost, Position = Vector3.new(ORIGIN.X + pState.x, ORIGIN.Y + 2.5, ORIGIN.Z + PADDLE_Z) })
end

-- A false ball: see-through and violet. Letting it pass is right and costs nothing; catching it costs energy.
function Verdan:SendGhost(x: number, z: number, lean: number)
	local part = Instance.new("Part")
	part.Name, part.Shape = "GhostBall", Enum.PartType.Ball
	part.Size = Vector3.one * GHOST_R * 2
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material, part.Color, part.Transparency = Enum.Material.Neon, Color3.fromHex("C58BFF"), 0.55
	part.CFrame = CFrame.new(ORIGIN.X + x, ORIGIN.Y + GHOST_R + 0.3, ORIGIN.Z + z)
	part.Parent = self.effectsFolder
	local a = math.rad(lean * 22 + math.random(-8, 8))
	local speed = self.config.GhostSpeed
	table.insert(self.ghosts, { part = part, x = x, z = z, vx = math.sin(a) * speed, vz = math.cos(a) * speed })
end

function Verdan:StepGhosts(dt: number)
	for i = #self.ghosts, 1, -1 do
		local g: Ghost = self.ghosts[i]
		g.x += g.vx * dt
		g.z += g.vz * dt
		if math.abs(g.x) > WALL - GHOST_R then
			g.x = math.sign(g.x) * (WALL - GHOST_R)
			g.vx = -g.vx
		end
		g.part.CFrame = CFrame.new(ORIGIN.X + g.x, ORIGIN.Y + GHOST_R + 0.3, ORIGIN.Z + g.z)
		local gone = g.z > GameConfig.LOSE_Z
		if math.abs(g.z - PADDLE_Z) < 1.6 then
			for player, pState in pairs(self.playerStates) do
				if not gone and math.abs(pState.x - g.x) <= pState.width / 2 then
					gone = true
					if self:Now() >= pState.dashIFramesUntil then
						self:Drain(player, pState, self.config.GhostDrain, true)
					end
				end
			end
		end
		if gone then
			g.part:Destroy()
			table.remove(self.ghosts, i)
		end
	end
end

function Verdan:Step(dt: number)
	Shirogane.Step(self, dt)
	if not self.running then
		return
	end
	if not FusionSpecials.IsTimeHeld(self.engine) then
		self:StepGhosts(dt * FusionSpecials.GetProjectilePace(self.engine))
	end
	local now = self:Now()
	if self.engine.portals and now >= self.gatesUntil then
		self.engine.portals = nil
	end
	for _, pState in pairs(self.playerStates) do
		if pState.vineUntil and now >= pState.vineUntil then
			pState.vineUntil = nil
		end
	end
end

return Verdan
