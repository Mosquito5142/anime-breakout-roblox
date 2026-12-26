--!strict
-- LV2: Shirogane, the demon king in white. He fights with arms he grows at will: a fist from above, fists marching
-- over the whole street, a sweep over one side, both arms closing in, a lance down a lane that takes a heart.
-- Now and then a helper bursts in with a scene, does one heavy technique and leaps away again (Visit): Utsuro cuts
-- shields short, Yukihana freezes the street, Dondoro drums three volleys.
-- Whenever the street runs empty he calls props onto it (Summon), so that the ball always has something to hit.
-- Fairness: whatever lands on the players comes at least GAP apart and can be walked out of; he waits while a helper
-- is there, and only one curse runs at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local BossAI = require(script.Parent:WaitForChild("BossAI"))
local FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))

local Shirogane: any = setmetatable({}, { __index = BossAI })
Shirogane.__index = Shirogane

local GAP = 0.9 -- seconds between two things landing on the players' line
local WALL = GameConfig.ARENA_WIDTH / 2
local PADDLE_Z = GameConfig.PADDLE_Z
local PLAN = { { "Slam", "Sweep", "March" }, { "Slam", "Lance", "March", "Close", "Sweep" } } -- by phase
local SCENE, RAGE_SCENE = 2.7, 3 -- seconds of cutscene: a helper coming in, the boss letting go
local STRIPS = 6 -- a march covers the whole line in this many steps

-- somebody passing through; x and z are where they stand while they do it
type Helper = { kind: string, x: number, z: number }
type Zone = {
	left: number,
	right: number,
	landsAt: number,
	time: number, -- 0: all of it at once; otherwise the arm crosses it in this time
	from: number, -- the side it comes from, -1 or 1
	met: { [Player]: boolean },
	cause: string, -- what the player is told it was
}

Shirogane.Cast = { "Utsuro", "Yukihana", "Dondoro" } -- the helpers he can call; another boss brings his own
Shirogane.Plan = PLAN
Shirogane.SweepsProps = true

function Shirogane.new(engine: any, playerStates: { [Player]: any }, callbacks: BossAI.BossCallbacks, class: any?): any
	local self = BossAI.new(engine, playerStates, callbacks, class or Shirogane)
	self.zones = {} :: { Zone }
	self.nextKind = math.random(1, #self.Cast)
	self.nextVisitAt = self.config.FirstVisit
	self.rageDue = false
	self.landings = {} :: { number }
	self.nextSummonAt, self.lastSummonAt = self.config.Summon.First, 0
	self.propsComing = 0
	self.drawn = math.random(0, #self.config.Summon.Deck - 1) -- cards drawn from the deck so far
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
	self.propsComing = 0
end

function Shirogane:OnPhase2()
	self.rageDue = true -- its scene waits until nothing else is going on
end

-- Holds the match for a scene of the boss's side.
function Shirogane:Scene(seconds: number, d: any)
	self.engine:FreezeForCutscene(seconds)
	self.engine.queue.endedAt = self:Now() -- the players' next technique keeps its distance to this too
	d.Duration = seconds
	;(Remotes.CutsceneEvent :: RemoteEvent):FireAllClients(d)
end

-- Nothing of his is in the air and no technique of the players is about to land or play.
function Shirogane:Calm(): boolean
	return self.propsComing == 0 and #self.zones == 0 and #self.slashWaves == 0 and #self.pendingLasers == 0 and self.engine:IsCalm()
end

function Shirogane:StepScenes()
	if self.rageDue and self:Calm() then
		self.rageDue = false
		self.nextAttackTimer = 1.2
		self.nextVisitAt = math.max(self.nextVisitAt, self:Now() + 7)
		local cfg = self.config
		self:Scene(RAGE_SCENE, { Boss = cfg.Id, Kanji = cfg.RageKanji, Name = cfg.RageName, Color = cfg.RageColor })
		show("BossPhase2", { Position = cfg.Position, BossName = cfg.Name })
	elseif self:VisitDue() and self:Calm() then
		self:Visit()
	end
end

function Shirogane:Step(dt: number)
	BossAI.Step(self, dt)
	if self.running then
		self:StepZones()
	end
	if self.running then
		self:HoldSummons(dt)
		self:StepCurses()
		self:StepScenes()
		self:StepSummon()
	end
end

-- Frozen by a fusion (FlashFreeze), the next helper and the next props come closer more slowly than time passes.
function Shirogane:HoldSummons(dt: number)
	local held = dt * (1 - 1 / FusionSpecials.GetSummonCadenceMult(self.engine))
	if held > 0 then
		self.nextVisitAt += held
		self.nextSummonAt += held
		self.lastSummonAt += held
	end
end

------------------------------------------------------------------ props
function Shirogane:StepSummon()
	local cfg = self.config.Summon
	local now = self:Now()
	if self.propsComing > 0 or self.gatesComing or self.engine:IsFrozen() then
		return
	end
	local live = self.engine:GetActiveBlockCount()
	local low = live < cfg.Low
	if now < self.nextSummonAt and not (low and now >= self.lastSummonAt + cfg.Rush) then
		return
	end
	if live >= 10 and (self.rageDue or self:VisitDue()) then
		return -- a scene comes first, unless the street is nearly empty
	end
	-- a technique can wipe the whole street: then it takes as many as get it back to LowTo
	local count = math.min(low and math.clamp(cfg.LowTo[self.phase] - live, cfg.Count[self.phase], cfg.Most) or cfg.Count[self.phase], cfg.Max - live)
	if count >= 2 then
		self:Summon(count)
	end
end

-- Nothing of this touches the players: the props land far above their line and are marked on the floor first.
function Shirogane:Summon(count: number)
	local cfg = self.config.Summon
	local now = self:Now()
	self.lastSummonAt, self.nextSummonAt = now, now + cfg.Every[self.phase]
	local types = {}
	for i = 1, count do
		types[i] = cfg.Deck[(self.drawn + i - 1) % #cfg.Deck + 1]
	end
	self.drawn += count
	local spots = self.engine:FindPropSpots(types)
	if #spots == 0 then
		return
	end
	self.propsComing = #spots
	local warning = cfg.Warning / FusionSpecials.GetProjectilePace(self.engine) -- through a fusion's snow they come down slower
	-- enraged and with his arms free he wipes them in from one side instead
	local sweep = self.phase == 2 and #self.zones == 0 and #self.pendingLasers == 0 and self.SweepsProps
	if sweep then
		self.nextAttackTimer = math.max(self.nextAttackTimer, warning + 0.7)
	end
	warn({ Type = "Props", Spots = spots, Duration = warning, Act = sweep and "sweep" or "snap", Side = math.random() < 0.5 and -1 or 1 })
	self:Later(warning, function()
		self.propsComing = 0
		for _, s in spots do
			if self.engine:PropFits(s[2], s[3], GameConfig.BlockTypes[s[1]].Size) then -- a skill may have pushed something there
				self:PropLanded(self.engine:Drop(s[1], s[2], s[3]))
			end
		end
	end)
end

function Shirogane:PropLanded(_block: any) end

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
					self:ResolvePlayerHit(player, pState, false, z.cause)
				end
			end
			if k >= 1 then
				table.remove(self.zones, i)
			end
		end
	end
end

-- A move answers how long he has to leave the players alone after it (0: his usual pace), or nil when it cannot come now.
function Shirogane:ExecuteNextAttack(): number?
	if self.rageDue or self:VisitDue() then
		return 0.25 -- the stage belongs to a scene
	end
	local plan = self.Plan[self.phase]
	local hold = self[plan[self.attackIndex % #plan + 1]](self)
	if not hold then
		return 0.25
	end
	self.attackIndex += 1
	return math.max(hold, self:Cadence())
end

function Shirogane:Cadence(): number
	return self.phase == 2 and self.config.Phase2Cadence or self.config.Phase1Cadence
end

function Shirogane:Slam(): number?
	local cfg = self.config
	if not self:Book(cfg.SlamWarning) then
		return nil
	end
	local half = cfg.SlamWidth / 2
	local fists = (self.phase == 2 or self.engine.rules.Players >= 3) and 2 or 1
	local met = {}
	local spots = BossAI.Volley(self:GetActivePlayerXs(), fists, half, self.engine.rules.ReachX)
	table.sort(spots) -- the left arm takes the left one
	for i, x in spots do
		table.insert(self.zones, { left = x - half, right = x + half, landsAt = self:Now() + cfg.SlamWarning, time = 0, from = -1, met = met, cause = "ArmSlam" })
		local arm = #spots == 2 and (i == 1 and -1 or 1) or (x < 0 and -1 or 1)
		warn({ Type = "ArmSlam", Left = x - half, Right = x + half, Side = arm, Duration = cfg.SlamWarning })
	end
	return 0
end

function Shirogane:Sweep(): number?
	local cfg = self.config
	if not self:Book(cfg.SweepWarning) then
		return nil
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
	table.insert(self.zones, { left = left, right = right, landsAt = self:Now() + cfg.SweepWarning, time = cfg.SweepTime, from = side, met = {}, cause = "ArmSweep" })
	warn({ Type = "ArmSweep", Left = left, Right = right, Side = side, Duration = cfg.SweepWarning, Time = cfg.SweepTime })
	return 0
end

function Shirogane:Lance(): number?
	if not self:Book(self.config.LaserWarningTime) then
		return nil
	end
	self:TriggerHeavyShadowLaser()
	return 0
end

-- The whole line, strip after strip from one wall to the other. Every strip is shown at once and fills up until its
-- blow: the way out is into a strip that has already been hit.
function Shirogane:March(): number?
	return self:Strips("FistMarch", self.config.MarchWarning, self.config.MarchStep)
end

function Shirogane:Strips(kind: string, warning: number, step: number): number?
	if not self:Book(warning) then
		return nil
	end
	local from = math.random() < 0.5 and -1 or 1
	local width = 2 * WALL / STRIPS
	local met = {} -- one march hits nobody twice
	local spots = {}
	for i = 1, STRIPS do
		local x = from * (WALL - (i - 0.5) * width)
		spots[i] = x
		table.insert(self.zones, { left = x - width / 2, right = x + width / 2, landsAt = self:Now() + warning + (i - 1) * step, time = 0, from = -1, met = met, cause = kind })
	end
	warn({ Type = kind, Spots = spots, Width = width, Duration = warning, Step = step })
	return warning + STRIPS * step
end

-- Both walls come in at once and leave one gap, close enough for everybody. A team too far apart gets something else.
function Shirogane:Close(): number?
	local cfg = self.config
	return self:Gap("ArmClose", cfg.SweepWarning, cfg.SweepTime) or self:Sweep()
end

function Shirogane:Gap(kind: string, warning: number, time: number): number?
	local cfg = self.config
	local low, high = math.huge, -math.huge
	for _, x in self:GetActivePlayerXs() do
		low, high = math.min(low, x), math.max(high, x)
	end
	local half = cfg.GapWidth / 2
	if (high - low) / 2 - half > cfg.SweepWalk - 3 or not self:Book(warning) then
		return nil
	end
	local reach = self.engine.rules.ReachX - half + 2
	local at = math.clamp((low + high) / 2 + math.random(-3, 3), -reach, reach)
	local met = {}
	table.insert(self.zones, { left = -WALL, right = at - half, landsAt = self:Now() + warning, time = time, from = -1, met = met, cause = kind })
	table.insert(self.zones, { left = at + half, right = WALL, landsAt = self:Now() + warning, time = time, from = 1, met = met, cause = kind })
	warn({ Type = kind, Left = at - half, Right = at + half, Duration = warning, Time = time })
	return 0
end

------------------------------------------------------------------ helpers
function Shirogane:VisitDue(): boolean
	local now = self:Now()
	return now >= self.nextVisitAt and now >= self.curseUntil
end

function Shirogane:VisitGap(): number
	return self.config.VisitGap * (self.phase == 2 and 0.75 or 1)
end

-- A helper crashes in with a scene of their own, does their technique (self[kind], which answers how long it takes)
-- and is gone. Nobody can hit them and they block nothing.
function Shirogane:Visit()
	local kind = self.Cast[self.nextKind]
	self.nextKind = self.nextKind % #self.Cast + 1
	local h: Helper = { kind = kind, x = self:VisitSpot(), z = 13 }
	local look = GameConfig.Helpers[kind]
	self:Scene(SCENE, { Helper = kind, X = h.x, Z = h.z, Kanji = look.Kanji, Name = look.Name, Color = look.Color })
	local stay = self[kind](self, h)
	self:Later(stay, function()
		show("HelperLeave", { Kind = kind })
	end)
	self.nextAttackTimer = stay + 0.8
	self.nextSummonAt = math.max(self.nextSummonAt, self:Now() + stay + 0.3)
	self.lastSummonAt = math.max(self.lastSummonAt, self:Now() + stay + 0.3 - self.config.Summon.Rush)
	self.nextVisitAt = self:Now() + stay + self:VisitGap()
end

function Shirogane:VisitSpot(): number
	local free = {}
	for _, x in { -11, 0, 11 } do
		local ok = true
		for _, b in self.engine.blocks do
			ok = ok and (b.destroyed or math.abs(b.x - x) > b.halfW + 3.5 or math.abs(b.z - 13) > b.halfD + 3)
		end
		if ok then
			table.insert(free, x)
		end
	end
	return #free > 0 and free[math.random(1, #free)] or 0
end

function Shirogane:Act(h: Helper, act: string, wait: number, flight: number, marks: { number }?, width: number?)
	show("HelperAct", { Kind = h.kind, Act = act, Duration = wait, Flight = flight, Marks = marks, Width = width })
end

-- `count` waves side by side, `delay` seconds from now plus the wind-up. Returns when they arrive.
function Shirogane:HelperVolley(h: Helper, act: string, delay: number, count: number, look: { Wind: number, Width: number, Speed: number }, cause: string, onHit: any?): number
	local flight = (PADDLE_Z - 2.4 - h.z - 4) / look.Speed
	local function cast()
		local spots = BossAI.Volley(self:GetActivePlayerXs(), count, look.Width / 2, self.engine.rules.ReachX)
		self:Act(h, act, look.Wind, flight, spots, look.Width)
		self:Later(look.Wind, function()
			local met = {}
			for _, x in spots do
				self:HelperWave(h, x, look.Width, look.Speed, cause, met, onHit)
			end
		end)
	end
	if delay > 0 then
		self:Later(delay, cast)
	else
		cast()
	end
	return delay + look.Wind + flight
end

-- A wave from a helper to one spot on the players' line.
function Shirogane:HelperWave(h: Helper, targetX: number, width: number, speed: number, cause: string, met: { [Player]: boolean }, onHit: any?)
	local fromZ = h.z + 4
	local origin = GameConfig.ARENA_ORIGIN
	local part = Kit.FX_Slash:Clone() :: BasePart
	part.Name = "HelperWave"
	part.Size = Vector3.new(width, 0.9, 5)
	part.Material, part.Color = Enum.Material.Neon, GameConfig.Helpers[h.kind].Color
	part.CFrame = CFrame.new(origin.X + h.x, origin.Y + 2, origin.Z + fromZ)
	part.Parent = self.effectsFolder
	table.insert(self.slashWaves, {
		part = part, x = h.x, z = fromZ, width = width, speed = speed,
		vx = (targetX - h.x) / ((PADDLE_Z - 2.4 - fromZ) / speed),
		resolvedPlayers = met, onHit = onHit, cause = cause,
	})
end

-- How many more waves a volley gets.
function Shirogane:Crowd(): number
	return (self.phase == 2 and 1 or 0) + (self.engine.rules.Players >= 3 and 1 or 0)
end

-- Two cuts, one after the other. Whoever is caught keeps a short shield for a while.
local UTSURO = { Wind = 1.1, Width = 11, Speed = 40 }
function Shirogane:Utsuro(h: Helper): number
	local function cut(player, pState)
		self:Shorten(player, pState)
	end
	self:HelperVolley(h, "draw", 0, 1 + self:Crowd(), UTSURO, "Utsuro", cut)
	return self:HelperVolley(h, "draw", UTSURO.Wind + 0.2, 1 + self:Crowd(), UTSURO, "Utsuro", cut)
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

-- Half the line turns to ice, and pillars shoot up in the middle of the street.
local YUKIHANA = 1.3
function Shirogane:Yukihana(h: Helper): number
	local cfg = self.config
	local xs = self:GetActivePlayerXs()
	local half = cfg.IceWidth / 2
	local x = math.clamp(xs[math.random(1, #xs)] + math.random(-5, 5), half - WALL, WALL - half)
	local size = GameConfig.BlockTypes.IcePillar.Size
	local spots: { { number } } = {}
	for _ = 1, 12 do
		local px, pz = self.engine:FindObstacleSpot(size.X / 2, size.Z / 2)
		local ok = px ~= nil and #spots < cfg.IcePillars
		for _, s in spots do
			ok = ok and math.abs(s[1] - px) > size.X + 3
		end
		if ok then
			table.insert(spots, { px, pz :: number })
		end
	end
	self.curseUntil = self:Now() + YUKIHANA + cfg.IceTime
	self:Act(h, "ice", YUKIHANA, 0, { x }, cfg.IceWidth)
	warn({ Type = "Pillars", Spots = spots, Duration = YUKIHANA })
	self:Later(YUKIHANA, function()
		self.ice = { X = x, Width = cfg.IceWidth, Until = self:Now() + cfg.IceTime }
		for _, s in spots do
			self.engine:Drop("IcePillar", s[1], s[2])
		end
	end)
	return YUKIHANA + 0.6
end

-- Three beats, each one a volley that stuns.
local DONDORO = { Wind = 0.95, Width = 9, Speed = 42 }
function Shirogane:Dondoro(h: Helper): number
	local stay = 0
	for beat = 0, 2 do
		stay = self:HelperVolley(h, "drum", beat * DONDORO.Wind, 1 + math.min(beat, 1) + self:Crowd(), DONDORO, "Dondoro")
	end
	return stay
end

return Shirogane
