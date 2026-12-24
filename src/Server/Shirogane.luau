--!strict
-- LV2: Shirogane, the demon king in white. He fights with arms he grows at will (a fist from above, a sweep over one
-- side, a lance down a lane that takes a heart) and snaps his fingers for helpers: Utsuro cuts shields short,
-- Yukihana lays ice, Dondoro drums and strikes balls back.
-- Helpers are blocks (GameConfig.BlockTypes, Actor), so balls and skills hit them like anything else in the street.
-- Fairness: whatever lands on the players comes at least GAP apart, and only one shield curse runs at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local BossAI = require(script.Parent:WaitForChild("BossAI"))

local Shirogane: any = setmetatable({}, { __index = BossAI })
Shirogane.__index = Shirogane

local GAP = 0.9 -- seconds between two things landing on the players' line
local WALL = GameConfig.ARENA_WIDTH / 2
local PADDLE_Z = GameConfig.PADDLE_Z
local SPOTS = { { -15, 9 }, { 15, 9 }, { 0, 10 }, { -8, 14 }, { 8, 14 } }
local PLAN = { { "Slam", "Sweep" }, { "Slam", "Lance", "Sweep" } } -- by phase

type Helper = { kind: string, block: any, nextAt: number, turn: number }
type Zone = {
	left: number,
	right: number,
	landsAt: number,
	time: number, -- 0: all of it at once; otherwise the arm crosses it in this time
	from: number, -- the side it comes from, -1 or 1
	met: { [Player]: boolean },
}

Shirogane.Cast = { "Utsuro", "Yukihana", "Dondoro" } -- the helpers he can call; another boss brings his own

function Shirogane.new(engine: any, playerStates: { [Player]: any }, callbacks: BossAI.BossCallbacks, class: any?): any
	local self = BossAI.new(engine, playerStates, callbacks, class or Shirogane)
	self.zones = {} :: { Zone }
	self.helpers = {} :: { Helper }
	self.arriving = 0
	self.nextHelperAt = 5
	self.nextKind = math.random(1, #self.Cast)
	self.landings = {} :: { number }
	self.curseUntil = 0 -- a shortened shield or ice on the floor, never both
	self.ice = nil :: { X: number, Width: number, Until: number }?
	return self
end

local function warn(d: any)
	(Remotes.BossAttackWarning :: RemoteEvent):FireAllClients(d)
end
local function show(kind: string, d: any)
	(Remotes.VFXEvent :: RemoteEvent):FireAllClients(kind, d)
end

function Shirogane:Now(): number
	return self.engine.clock:Now()
end

-- Asks for a moment, `delay` seconds from now, at which something may reach the players.
function Shirogane:Book(delay: number): boolean
	local now = self:Now()
	local at = now + delay
	for i = #self.landings, 1, -1 do
		if self.landings[i] < now - GAP then
			table.remove(self.landings, i)
		elseif math.abs(self.landings[i] - at) < GAP then
			return false
		end
	end
	table.insert(self.landings, at)
	return true
end

-- Runs fn later in match time, unless the fight is over by then.
function Shirogane:Later(delay: number, fn: () -> ())
	self.engine.clock:After(delay, function()
		if self.running then
			fn()
		end
	end)
end

function Shirogane:ClearProjectiles()
	BossAI.ClearProjectiles(self)
	table.clear(self.zones)
	self.ice = nil
end

function Shirogane:TakeDamage(amount: number, attacker: Player?, hitPos: Vector3?)
	local before = self.phase
	BossAI.TakeDamage(self, amount, attacker, hitPos)
	if self.phase ~= before then -- the hat is off: he calls for company at once
		self.nextHelperAt = 0
		self.nextAttackTimer = 2
	end
end

function Shirogane:Step(dt: number)
	BossAI.Step(self, dt)
	if self.running then
		self:StepZones()
	end
	if self.running then
		self:StepCurses()
		self:StepHelpers()
	end
end

------------------------------------------------------------------ arms
function Shirogane:StepZones()
	local now = self:Now()
	for i = #self.zones, 1, -1 do
		local z: Zone = self.zones[i]
		if now >= z.landsAt then
			local k = z.time > 0 and math.min(1, (now - z.landsAt) / z.time) or 1
			local reached = (z.right - z.left) * k
			for player, pState in pairs(self.playerStates) do
				local depth = z.from < 0 and pState.x - z.left or z.right - pState.x
				if not z.met[player] and depth >= 0 and depth <= reached then
					z.met[player] = true
					self:ResolvePlayerHit(player, pState, false)
				end
			end
			if k >= 1 then
				table.remove(self.zones, i)
			end
		end
	end
end

function Shirogane:ExecuteNextAttack(): number?
	if self:Snap() then
		return nil
	end
	local plan = PLAN[self.phase]
	local move = plan[self.attackIndex % #plan + 1]
	if not self[move](self) then
		return 0.25
	end
	self.attackIndex += 1
	return nil
end

function Shirogane:Slam(): boolean
	local cfg = self.config
	if not self:Book(cfg.SlamWarning) then
		return false
	end
	local half = cfg.SlamWidth / 2
	local fists = (self.phase == 2 or self.engine.rules.Players >= 3) and 2 or 1
	local met = {}
	local spots = BossAI.Volley(self:GetActivePlayerXs(), fists, half, self.engine.rules.ReachX)
	table.sort(spots) -- the left arm takes the left one
	for i, x in spots do
		table.insert(self.zones, { left = x - half, right = x + half, landsAt = self:Now() + cfg.SlamWarning, time = 0, from = -1, met = met })
		local arm = #spots == 2 and (i == 1 and -1 or 1) or (x < 0 and -1 or 1)
		warn({ Type = "ArmSlam", Left = x - half, Right = x + half, Side = arm, Duration = cfg.SlamWarning })
	end
	return true
end

function Shirogane:Sweep(): boolean
	local cfg = self.config
	if not self:Book(cfg.SweepWarning) then
		return false
	end
	local xs = self:GetActivePlayerXs()
	local aim = xs[math.random(1, #xs)]
	local side = aim < 0 and -1 or aim > 0 and 1 or (math.random() < 0.5 and -1 or 1)
	local furthest = 0
	for _, x in xs do
		furthest = math.max(furthest, x * side)
	end
	local edge = math.max(0, furthest - cfg.SweepWalk) -- everybody in it can walk out in time
	local left, right = side < 0 and -WALL or edge, side < 0 and -edge or WALL
	table.insert(self.zones, { left = left, right = right, landsAt = self:Now() + cfg.SweepWarning, time = cfg.SweepTime, from = side, met = {} })
	warn({ Type = "ArmSweep", Left = left, Right = right, Side = side, Duration = cfg.SweepWarning, Time = cfg.SweepTime })
	return true
end

function Shirogane:Lance(): boolean
	if not self:Book(self.config.LaserWarningTime) then
		return false
	end
	self:TriggerHeavyShadowLaser()
	return true
end

------------------------------------------------------------------ helpers
function Shirogane:HelperCap(): number
	return self.phase + (self.engine.rules.Players >= 3 and 1 or 0)
end

-- Calls as many helpers as are missing. False when he has no reason to.
function Shirogane:Snap(): boolean
	local missing = self:HelperCap() - #self.helpers - self.arriving
	if missing <= 0 or self:Now() < self.nextHelperAt then
		return false
	end
	local taken: { { number } } = {}
	for _ = 1, missing do
		local spot = self:HelperSpot(taken)
		if not spot then
			break
		end
		table.insert(taken, spot)
		local kind = self.Cast[self.nextKind]
		self.nextKind = self.nextKind % #self.Cast + 1
		self.arriving += 1
		self:Later(1.1, function()
			self.arriving -= 1
			local block = self.engine:Drop(kind, spot[1], spot[2])
			if block then
				table.insert(self.helpers, { kind = kind, block = block, nextAt = self:Now() + 2.5, turn = 0 })
			end
		end)
	end
	if #taken == 0 then
		return false
	end
	warn({ Type = "Snap", Spots = taken, Duration = 1.1 })
	return true
end

function Shirogane:HelperSpot(taken: { { number } }): { number }?
	local free = {}
	for _, s in SPOTS do
		local ok = true
		for _, t in taken do
			ok = ok and math.abs(t[1] - s[1]) > 12
		end
		for _, b in self.engine.blocks do
			ok = ok and (b.destroyed or math.abs(b.x - s[1]) > b.halfW + 4 or math.abs(b.z - s[2]) > b.halfD + 3)
		end
		for _, p in self.engine.portals or {} do
			ok = ok and (math.abs(p.x - s[1]) > 9 or math.abs(p.z - s[2]) > 7)
		end
		if ok then
			table.insert(free, s)
		end
	end
	return #free > 0 and free[math.random(1, #free)] or nil
end

function Shirogane:StepHelpers()
	local now = self:Now()
	for i = #self.helpers, 1, -1 do
		local h: Helper = self.helpers[i]
		if h.block.destroyed then
			table.remove(self.helpers, i)
			self.nextHelperAt = now + self.config.HelperGap
		elseif now >= h.nextAt then
			h.nextAt = now + (self[h.kind](self, h) or 0.3)
		end
	end
end

-- A wave from a helper to one spot on the players' line.
function Shirogane:HelperWave(h: Helper, targetX: number, width: number, speed: number, color: Color3, onHit: any?)
	local fromZ = h.block.z + 4
	local origin = GameConfig.ARENA_ORIGIN
	local part = Kit.FX_Slash:Clone() :: BasePart
	part.Name = "HelperWave"
	part.Size = Vector3.new(width, 0.9, 4)
	part.Material, part.Color = Enum.Material.Neon, color
	part.CFrame = CFrame.new(origin.X + h.block.x, origin.Y + 2, origin.Z + fromZ)
	part.Parent = self.effectsFolder
	table.insert(self.slashWaves, {
		part = part, x = h.block.x, z = fromZ, width = width, speed = speed,
		vx = (targetX - h.block.x) / ((PADDLE_Z - 2.4 - fromZ) / speed),
		resolvedPlayers = {}, onHit = onHit,
	})
end

function Shirogane:Act(h: Helper, act: string, wait: number, marks: { number }?, width: number?)
	show("HelperAct", { Part = h.block.part, Act = act, Duration = wait, Marks = marks, Width = width })
end

local UTSURO = { Draw = 1.1, Width = 10, Speed = 38 }
function Shirogane:Utsuro(h: Helper): number?
	local now = self:Now()
	local flight = (PADDLE_Z - h.block.z - 4) / UTSURO.Speed
	if now < self.curseUntil or not self:Book(UTSURO.Draw + flight) then
		return nil
	end
	self.curseUntil = now + UTSURO.Draw + flight + 0.3 -- no ice while the cut is on its way
	local xs = self:GetActivePlayerXs()
	local x = xs[math.random(1, #xs)]
	self:Act(h, "draw", UTSURO.Draw, { x }, UTSURO.Width)
	self:Later(UTSURO.Draw, function()
		if h.block.destroyed then
			return -- brought down with the sword half drawn
		end
		self:HelperWave(h, x, UTSURO.Width, UTSURO.Speed, Color3.fromHex("B57BFF"), function(player, pState)
			self:Shorten(player, pState)
		end)
	end)
	return 7
end

function Shirogane:Shorten(player: Player, pState: any)
	if self:Spared(player, pState) then
		return
	end
	local cfg = self.config
	pState.shortUntil = self:Now() + cfg.ShortTime
	self.curseUntil = math.max(self.curseUntil, pState.shortUntil)
	self.engine:SetShield(pState, cfg.ShortShield)
	show("ShieldCut", { UserId = player.UserId, Position = pState.paddlePart and pState.paddlePart.Position, Duration = cfg.ShortTime })
end

function Shirogane:StepCurses()
	local now = self:Now()
	for _, pState in pairs(self.playerStates) do
		if pState.shortUntil and now >= pState.shortUntil then
			pState.shortUntil = nil
			self.engine:SetShield(pState, 1)
		end
	end
	if self.ice and now >= self.ice.Until then
		self.ice = nil
	end
end

function Shirogane:Yukihana(h: Helper): number?
	local now = self:Now()
	local cfg = self.config
	h.turn += 1
	if h.turn % 2 == 1 and now >= self.curseUntil then
		local xs = self:GetActivePlayerXs()
		local half = cfg.IceWidth / 2
		local x = math.clamp(xs[math.random(1, #xs)] + math.random(-5, 5), half - WALL, WALL - half)
		self.curseUntil = now + 1.2 + cfg.IceTime
		self:Act(h, "ice", 1.2, { x }, cfg.IceWidth)
		self:Later(1.2, function()
			if not h.block.destroyed then
				self.ice = { X = x, Width = cfg.IceWidth, Until = self:Now() + cfg.IceTime }
			end
		end)
		return 8
	end
	local size = GameConfig.BlockTypes.IcePillar.Size
	local spots: { { number } } = {}
	for _ = 1, 2 do
		local x, z = self.engine:FindObstacleSpot(size.X / 2, size.Z / 2)
		if x and (#spots == 0 or math.abs(spots[1][1] - x) > size.X + 3) then
			table.insert(spots, { x, z :: number })
		end
	end
	if #spots == 0 then
		return 2 -- the street is full
	end
	self:Act(h, "pillars", 1)
	warn({ Type = "Pillars", Spots = spots, Duration = 1 })
	self:Later(1, function()
		for _, s in spots do
			self.engine:Drop("IcePillar", s[1], s[2])
		end
	end)
	return 7
end

local DONDORO = { Beat = 1, Width = 8.5, Speed = 42 }
function Shirogane:Dondoro(h: Helper): number?
	local flight = (PADDLE_Z - h.block.z - 4) / DONDORO.Speed
	if not self:Book(DONDORO.Beat + flight) then
		return nil
	end
	local waves = (self.phase == 2 or self.engine.rules.Players >= 3) and 2 or 1
	local spots = BossAI.Volley(self:GetActivePlayerXs(), waves, DONDORO.Width / 2, self.engine.rules.ReachX)
	self:Act(h, "drum", DONDORO.Beat, spots, DONDORO.Width)
	self:Later(DONDORO.Beat, function()
		if h.block.destroyed then
			return
		end
		for _, x in spots do
			self:HelperWave(h, x, DONDORO.Width, DONDORO.Speed, Color3.fromHex("5FC8FF"))
		end
	end)
	return 6.5
end

return Shirogane
