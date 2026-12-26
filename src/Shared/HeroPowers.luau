--!strict
-- What each hero's skill does to the match: one function per skill Id, plus the small hooks the
-- engine calls while a lasting power is active. x / z are arena coordinates, like in BreakoutEngine.
-- Runs on the server in a raid, and on the client against SkillPreview's practice street, so that what a
-- player sees before summoning is exactly what the skill does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))

local HeroPowers = {}
-- How much harder a skill hits a boss whom a pair's fusion has weakened. Server/FusionSpecials fills it in; the
-- practice street has no fusions and leaves it empty.
HeroPowers.GetFusionSkillMult = nil :: ((e: any) -> number)?
local function fusionMult(e: any): number
	local get = HeroPowers.GetFusionSkillMult
	return get and get(e) or 1
end
-- an engine with its own `emit` (the preview) keeps its effects to itself
local function emit(e: any, kind: string, d: any)
	if e.emit then
		e.emit(kind, d)
	else
		(Remotes.VFXEvent :: RemoteEvent):FireAllClients(kind, d)
	end
end
local rng = Random.new()
local BOSS = GameConfig.Boss.ShadowShogun.Position
local HALF = GameConfig.Boss.ShadowShogun.HitboxSize / 2
local abs, sqrt, floor, max, min = math.abs, math.sqrt, math.floor, math.max, math.min

type C = { e: any, pl: Player, sk: any, color: Color3, x: number, z: number, x0: number, z0: number, ball: any, pow: number, cast: number }

------------------------------------------------------------------ helpers
local function fx(c: C, kind: string, x: number, z: number, more: { [string]: any }?)
	local d: { [string]: any } = more or {}
	d.Kind, d.Color = kind, d.Color or c.color
	d.Mimic = (c :: any).mimic -- a copied technique: PowerFX tints it
	d.Position = Vector3.new(c.e.arenaOrigin.X + x, c.e.arenaOrigin.Y, c.e.arenaOrigin.Z + z)
	emit(c.e, "Power", d)
end
local function world(c: C, x: number, z: number): Vector3
	return Vector3.new(c.e.arenaOrigin.X + x, c.e.arenaOrigin.Y, c.e.arenaOrigin.Z + z)
end
local function later(c: C, t: number, fn: () -> ())
	c.e.clock:After(t, function()
		if c.e.running then
			fn()
		end
	end, c.cast)
end
-- What travels with the ball belongs to play, not to the picture: while the scene runs the ball stands still and
-- the client keeps play effects off the stage. Without a cast id the clock counts match time only, so this fires
-- the moment the freeze ends (and right away when there is no scene, as in a team's Q and E).
local RELEASE = 0.02
local function release(c: C, fn: () -> ())
	c.e.clock:After(RELEASE, function()
		if c.e.running and c.ball.part and c.ball.part.Parent then
			fn()
		end
	end)
end
-- the same for one effect at the ball. Launch = PowerFX waits for a scene that closes a frame late
local function launch(c: C, kind: string, more: { [string]: any }?)
	release(c, function()
		local d = more or {}
		d.Launch = true
		fx(c, kind, c.ball.x, c.ball.z, d)
	end)
end
-- lasting powers start counting when the cutscene lets go: match time stands still until then
local function untilT(c: C, dur: number): number
	return c.e.clock:Now() + dur
end
local function boss(c: C, amount: number)
	if c.e.running and amount > 0 then
		local st = c.e.playerStates and c.pl and c.e.playerStates[c.pl]
		local styleSkillMult = (st and st.style and st.style.SkillDmgMult) or 1.0
		local vulnMult = HeroPowers.GetBossVulnMult and HeroPowers.GetBossVulnMult(c.e) or 1.0
		c.e.callbacks.onBossDamaged(floor(amount * styleSkillMult * vulnMult * fusionMult(c.e) + 0.5), c.pl, BOSS + Vector3.new(0, 8, 0))
	end
end
local function ult(c: C, share: number?)
	boss(c, c.sk.BossDamage * (share or 1))
end
-- Techniques are aimed at the boss; widen the lane so wide/street skills break the blocks they visibly hit,
-- and anchor the lane start at mid-street when cast close to the boss so it matches the cutscene staging.
local LANE = 22
local function inLane(c: C, b: any): boolean
	local az = max(c.z0, 8)
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - c.x0, BOSS.Z - c.e.arenaOrigin.Z - az
	local k = math.clamp(((b.x - c.x0) * dx + (b.z - az) * dz) / max(0.01, dx * dx + dz * dz), 0, 1)
	return (b.x - c.x0 - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= LANE * LANE
end
local function hurt(c: C, b: any, dmg: number)
	if c.e.running and not b.destroyed and inLane(c, b) then
		c.e:DamageBlock(b, dmg, c.pl, true)
	end
end
local function where(c: C, dmg: number, test: (any) -> boolean): boolean
	return c.e:DamageWhere(c.pl, dmg, function(b)
		return inLane(c, b) and test(b)
	end)
end
local function circle(c: C, x: number, z: number, r: number, dmg: number): boolean
	return where(c, dmg, function(b)
		return (b.x - x) ^ 2 + (b.z - z) ^ 2 <= r * r
	end)
end
local function live(c: C): { any }
	local list = {}
	for _, b in c.e.blocks do
		if not b.destroyed then
			table.insert(list, b)
		end
	end
	return list
end
-- how far a block stands from the straight line between the ball and the boss
local function offPath(c: C, b: any): number
	local ax, az = c.ball.x, c.ball.z
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - ax, BOSS.Z - c.e.arenaOrigin.Z - az
	local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / max(0.01, dx * dx + dz * dz), 0, 1)
	return sqrt((b.x - ax - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2)
end
-- the n blocks most in the way of the boss, never a random pick
local function some(c: C, n: number): { any }
	local list = live(c)
	table.sort(list, function(a, b)
		return offPath(c, a) < offPath(c, b)
	end)
	return table.move(list, 1, min(n, #list), 1, {})
end
-- point k (0 = the ball, 1 = the boss) of the attack line
local function along(c: C, k: number): (number, number)
	return c.x0 + (BOSS.X - c.e.arenaOrigin.X - c.x0) * k, c.z0 + (BOSS.Z + 5 - c.e.arenaOrigin.Z - c.z0) * k
end
-- Powers may shove blocks about, but the street keeps its layout: call this before moving one and it
-- slides back home once the power lets go (see HeroPowers.Step).
function HeroPowers.Shove(e: any, b: any)
	if b.pinned then
		return -- บล็อกถูกมีด Golden Night Lord ปักไว้ ไม่รับผลัก
	end
	b.homeX, b.homeZ = b.homeX or b.x, b.homeZ or b.z
	b.shovedAt = e.clock:Now()
end
local function move(c: C, b: any, x: number, z: number)
	HeroPowers.Shove(c.e, b)
	b.x = math.clamp(x, -c.e.halfWidth + 3, c.e.halfWidth - 3)
	b.z = math.clamp(z, -c.e.halfDepth + 12, GameConfig.PADDLE_Z - 12)
	c.e:UpdateBlockCFrame(b)
end
-- everything closer than w to the segment a-b
local function cut(c: C, ax: number, az: number, bx: number, bz: number, w: number, dmg: number, style: string?): boolean
	fx(c, style or "line", ax, az, { To = world(c, bx, bz), Width = w })
	local dx, dz = bx - ax, bz - az
	local len = max(0.01, dx * dx + dz * dz)
	return where(c, dmg, function(b)
		local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / len, 0, 1)
		return (b.x - ax - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= (w + 1.6) ^ 2
	end)
end
local function boom(c: C, x: number, z: number, r: number, dmg: number): boolean
	fx(c, "boom", x, z, { Radius = r })
	return circle(c, x, z, r, dmg)
end
local function nearestTo(list: { any }, x: number, z: number): (any, number)
	local best, bd, bi = nil, math.huge, 0
	for i, b in list do
		local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
		if d < bd then
			best, bd, bi = b, d, i
		end
	end
	return best, bi
end
local function tint(b: any, color: Color3)
	if b.part and b.part.Parent then
		b.part:SetAttribute("PowerTint", color)
	end
end
-- kept per player: two people may run the same power side by side
local function lasting(c: C, key: string, dur: number, extra: { [string]: any }?): any
	local s: any = extra or {}
	s.untilT, s.c = untilT(c, dur), c
	c.e.powers[key .. c.pl.UserId] = s
	return s
end
local function transform(c: C, dur: number, speed: number, dmg: number)
	c.sk.Duration = dur
	c.e:BeginTransform(c.ball, c.pl, c.sk, c.color, speed, dmg)
end

local cast: { [string]: (C) -> () } = {}

------------------------------------------------------------------ shared shapes
-- the street in front of the ball, broken row after row on the way to the boss
local function rows(c: C, dmg: number, step: number, fn: ((number, number) -> ())?)
	for i = 1, 8 do
		later(c, (i - 1) * step, function()
			local x, z = along(c, i / 8)
			if fn then
				fn(x, z)
			end
			local half = abs(c.z0 - z) / i / 2 + 1.2
			where(c, dmg, function(b)
				return abs(b.z - z) <= half
			end)
		end)
	end
end
-- a modelled thing flying from one arena point to another
local function throw(c: C, mesh: string, ax: number, az: number, bx: number, bz: number, more: { [string]: any })
	more.Mesh, more.To = mesh, world(c, bx, bz)
	fx(c, "prop", ax, az, more)
end
local function chain(c: C, n: number, dmg: number, gap: number, kind: string)
	local path = some(c, n)
	table.sort(path, function(a, b)
		return a.z > b.z
	end)
	local x, z = c.x0, c.z0
	for i, b in path do
		later(c, i * gap, function()
			fx(c, kind, x, z, { To = world(c, b.x, b.z) })
			x, z = b.x, b.z
			hurt(c, b, dmg)
		end)
	end
	later(c, #path * gap + 0.08, function()
		local bx, bz = along(c, 1)
		fx(c, kind, x, z, { To = world(c, bx, bz) })
	end)
end
local function swarm(c: C, n: number, dur: number, spread: number)
	for i = 1, n do
		local b = c.e:CreateBall(c.ball.x, c.ball.z, (i - (n + 1) / 2) / n * spread, -0.8, true, c.pl, untilT(c, dur), c.color)
		if b then
			b.curl = true -- bends towards the boss, see Step
		end
	end
end
local BURN = Color3.fromHex("A8746A") -- the Polearm Fighter's steel in R
local BLUE, FIRE, INK = Color3.fromHex("41C3FF"), Color3.fromHex("FF7D23"), Color3.fromHex("1A1024")
local MINT = Color3.fromHex("9AF5D6") -- the chef's emerald fire

------------------------------------------------------------------ TriplePirate: three swords, then nine
function cast.BandanaTripleSlash(c)
	transform(c, 5, 1.75, 1.2)
	c.ball.transformHitsLeft, c.ball.piercing = 9, true
end
function cast.BladeCyclone(c)
	transform(c, 4.5, 0.95, 1.6)
	c.ball.transformRadius = 6
end
function cast.PhantomNineBlade(c)
	ult(c)
	if c.e.running then
		transform(c, 4.5, 1.3, 1.6)
		c.ball.piercing = true
		swarm(c, 6, 4.5, 2)
	end
end

------------------------------------------------------------------ Sun God: rubber
function cast.StretchPunchChain(c)
	transform(c, 4.5, 1.4, 1.5)
	c.ball.transformHitsLeft = 9
end
function cast.InflatedGiantForm(c)
	transform(c, 5, 0.9, 2)
	local b = c.ball
	b.transformRadius = 11
	b.radius = b.baseRadius * c.sk.RadiusMult
	b.part.Size = Vector3.one * b.radius * 2
	-- grow away from the rails so the first frame is not already a bounce
	b.x = math.clamp(b.x, -c.e.halfWidth + b.radius + 0.1, c.e.halfWidth - b.radius - 0.1)
	b.z = math.clamp(b.z, -c.e.halfDepth + b.radius + 0.1, GameConfig.PADDLE_Z - b.radius - 2)
	c.e:TriggerBalloonShockwave(b)
end
function cast.SkyfallGiantFist(c)
	-- the fist lands on the boss; only what stands under the shockwave goes with it
	if c.e:DamageWhere(c.pl, 3, function(b)
		return (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 <= 20 * 20
	end) then
		ult(c)
	end
end

------------------------------------------------------------------ BlindfoldMage: pull, push, erase
function cast.AzureVortex(c)
	local dur = 3.4
	local left = max(0, dur - c.e.clock.frozen) -- it opens during the scene, like its picture
	table.insert(c.e.singularities, { x = c.x, z = c.z, radius = 16, untilT = untilT(c, left), tickAt = 0, owner = c.pl })
	emit(c.e, "Singularity", { Position = world(c, c.x, c.z) + Vector3.new(0, 3, 0), Radius = 16, Duration = dur })
	for i = 1, 5 do -- it opens at the boss's feet, so he is crushed as well
		later(c, i * 0.4, function()
			boss(c, 14 * c.pow)
		end)
	end
end
function cast.CrimsonBurst(c)
	local thrown = {}
	for _, b in live(c) do
		local dx, dz = b.x - c.x, b.z - c.z
		local d = max(0.5, sqrt(dx * dx + dz * dz))
		if d <= 18 then
			local push = 14 * (1 - d / 18 * 0.6)
			move(c, b, b.x + dx / d * push, b.z + dz / d * push)
			table.insert(thrown, b)
		end
	end
	for _, b in thrown do
		c.e:DamageBlock(b, 2, c.pl, true)
	end
	boss(c, 140 * c.pow)
end
function cast.VioletErasure(c)
	-- the sphere erases the lane it really flies through: ball to boss
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - c.x0, BOSS.Z - c.e.arenaOrigin.Z - c.z0
	local len = max(0.01, dx * dx + dz * dz)
	if c.e:DamageWhere(c.pl, 99, function(b)
		local k = math.clamp(((b.x - c.x0) * dx + (b.z - c.z0) * dz) / len, 0, 1)
		return (b.x - c.x0 - dx * k) ^ 2 + (b.z - c.z0 - dz * k) ^ 2 <= 10 * 10
	end) then
		ult(c)
	end
end

------------------------------------------------------------------ Black Leg: kicks
function cast.BlazingHeelCrush(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 2.4, 3, "kick")
	for i = 1, 4 do
		later(c, i * 0.06, function()
			local fxX, fxZ = along(c, i / 5)
			fx(c, "flame", fxX, fxZ)
		end)
	end
	boss(c, 60 * c.pow)
end
function cast.BlueFlameSpinKick(c)
	for i = 0, 6 do -- a spiral that opens while it walks up the lane
		later(c, i * 0.1, function()
			local x, z = along(c, i / 7)
			local a = i * 1.7
			x += math.cos(a) * (2 + i * 0.6)
			z += math.sin(a) * 2
			fx(c, "flame", x, z, { Color = i % 2 == 0 and c.color or MINT })
			boom(c, x, z, 5, 2)
		end)
	end
	boss(c, 75 * c.pow)
end
function cast.BlueFirestormPillar(c)
	for i = 1, 5 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 5)
			fx(c, "pillar", x, z, { Radius = 4 + i })
			circle(c, x, z, 5 + i, 3)
			ult(c, i / 15)
		end)
	end
end

------------------------------------------------------------------ Blazing Fist Brother: fire
function cast.BlazingFist(c)
	local x, z = along(c, 1)
	throw(c, "GiantFist", c.x0, c.z0, x, z, { Time = 0.35, Size = 3.2, Fire = true, Tint = FIRE, Flip = true })
	rows(c, 2, 0.04)
	later(c, 0.33, function()
		boom(c, x, z, 8, 2)
		boss(c, 60 * c.pow)
	end)
end
function cast.FlameBulletVolley(c)
	swarm(c, 8, 5, 2.4)
	boss(c, 60 * c.pow)
end
function cast.MiniSunDrop(c)
	local x, z = along(c, 0.85)
	fx(c, "nova", x, z, { Radius = 26 })
	for i = 1, 3 do
		later(c, (i - 1) * 0.16, function()
			circle(c, x, z, i * 10, 3)
			ult(c, 0.25)
		end)
	end
	for i = 1, 3 do -- what is left keeps burning
		later(c, 0.6 + i * 0.45, function()
			for _, b in some(c, 6) do
				fx(c, "flame", b.x, b.z)
				hurt(c, b, 1)
			end
			ult(c, 0.25 / 3)
		end)
	end
end

------------------------------------------------------------------ Fox Spirit: clones, wind, the fox
function cast.MirrorCloneRush(c)
	swarm(c, 8, 7, 2.2)
	boss(c, 60 * c.pow)
end
function cast.SpiralBladeBurst(c)
	local x, z = along(c, 0.8)
	throw(c, "FX_Star", c.x0, c.z0, x, z, { Time = 0.3, Size = 4, Spin = 40, Tint = c.color, Glow = true })
	cut(c, c.x0, c.z0, x, z, 2.6, 2)
	for i = 1, 5 do
		later(c, 0.28 + i * 0.14, function()
			fx(c, "ring", x, z, { Radius = 3 + i * 2 })
			circle(c, x, z, 3 + i * 2, 2)
			boss(c, 18 * c.pow)
		end)
	end
end
function cast.FoxSpiritOrb(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 5, 5, "beam")
	later(c, 0.18, function()
		fx(c, "nova", x, z, { Radius = 22 })
		circle(c, x, z, 14, 4)
		ult(c)
	end)
end

------------------------------------------------------------------ Crimson Eye Avenger: lightning and black fire
function cast.ChainLightningArc(c)
	chain(c, 10, 4, 0.06, "bolt")
	boss(c, 60 * c.pow)
end
function cast.EverblackFlame(c)
	local set = some(c, 9)
	for _, b in set do
		tint(b, c.color)
	end
	for i = 0, 5 do
		later(c, i * 0.55, function()
			for _, b in set do
				if not b.destroyed then
					fx(c, "flame", b.x, b.z, { Color = i % 2 == 0 and INK or c.color })
					hurt(c, b, 1)
				end
			end
			boss(c, 16 * c.pow)
		end)
	end
end
function cast.StormforgedArrow(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 4.4, 5, "beam")
	for i = 1, 5 do
		later(c, 0.05 + i * 0.07, function()
			local px, pz = along(c, i / 5)
			fx(c, "sky", px, pz, { Radius = 4 + i })
			circle(c, px, pz, 4 + i, 2)
			ult(c, 0.2)
		end)
	end
end

------------------------------------------------------------------ Masked Book Ninja: lightning blade, spiral void
function cast.LightningBladeDash(c)
	transform(c, 5, 1.9, 0.6 * c.pow)
	c.ball.transformHitsLeft, c.ball.piercing = 6, true
end
function cast.SpiralVoidPull(c)
	local x, z = along(c, 0.45)
	fx(c, "vortex", x, z, { Radius = 9, Time = 0.75 })
	local list = {}
	for _, b in some(c, 9) do
		table.insert(list, { b = b, x = b.x, z = b.z })
	end
	for s = 1, 6 do
		later(c, s * 0.09, function()
			for _, q in list do
				if not q.b.destroyed then
					move(c, q.b, q.x + (x - q.x) * s / 6.5, q.z + (z - q.z) * s / 6.5)
				end
			end
		end)
	end
	later(c, 0.66, function() -- gone, not broken: nothing is left of them
		for _, q in list do
			hurt(c, q.b, 99)
		end
		boss(c, 70 * c.pow)
	end)
end
function cast.WarpingGiantShuriken(c)
	for i = 1, 8 do
		later(c, (i - 1) * 0.12, function()
			local x, z = along(c, i / 8)
			local side = i % 2 == 0 and 1 or -1
			x = math.clamp(x + side * 5 * (1 - i / 9), -c.e.halfWidth + 3, c.e.halfWidth - 3)
			throw(c, "FX_Star", c.x0 + side * 14, c.z0 + 6, x, z, { Time = 0.2, Size = 4.6, Spin = 34, Tint = c.color, Glow = true, High = 16 })
			later(c, 0.18, function()
				fx(c, "ring", x, z, { Radius = 6 })
				circle(c, x, z, 6, 3)
				ult(c, 1 / 8)
			end)
		end)
	end
end

------------------------------------------------------------------ Crimson Moon Legend: fire, wood, stone
function cast.GreatFireWave(c)
	fx(c, "inferno", 0, -16, { Time = 0.8 })
	rows(c, 2, 0.09)
	boss(c, 65 * c.pow)
end
function cast.TimberSerpent(c)
	local lx, lz = c.x0, c.z0
	for i = 1, 8 do
		later(c, (i - 1) * 0.1, function()
			local x, z = along(c, i / 8)
			x = math.clamp(x + math.sin(i * 1.6) * 6 * (1 - i / 9), -c.e.halfWidth + 3, c.e.halfWidth - 3)
			throw(c, "P_WoodDragon", lx, lz, x, z, { Time = 0.13, Size = 1, Body = true })
			lx, lz = x, z
			circle(c, x, z, 4.6, 3)
			boss(c, 11 * c.pow)
		end)
	end
end
function cast.TwinMeteorFall(c)
	for i, k in { 0.5, 1 } do -- the first lands on the street, the second on whoever is still standing
		later(c, (i - 1) * 0.75, function()
			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = i == 1 and 18 or 28 })
			fx(c, "breaker", x, z, { Radius = 13 })
			circle(c, x, z, 14, 4)
			ult(c, i == 1 and 0.4 or 0.6)
		end)
	end
end

------------------------------------------------------------------ Tattooed Curse Tyrant: cuts
function cast.InvisibleCrossCut(c)
	local x, z = along(c, 0.3)
	cut(c, x - 9, z + 5, x + 9, z - 5, 2, 3, "cut")
	later(c, 0.09, function()
		cut(c, x + 9, z + 5, x - 9, z - 5, 2, 3, "cut")
	end)
	later(c, 0.18, function()
		local bx, bz = along(c, 1)
		cut(c, c.x0, c.z0, bx, bz, 1.6, 3, "cut")
	end)
	boss(c, 65 * c.pow)
end
function cast.FlameArrowBlast(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 2, 3, "beam")
	later(c, 0.2, function()
		fx(c, "nova", x, z, { Radius = 17 })
		circle(c, x, z, 15, 3)
		boss(c, 85 * c.pow)
	end)
end
-- A storm of small hits: the cuts share the skill's BossDamage, so their number changes the look, not the
-- strength. 740 / 37 is a whole number, nothing gets lost in rounding.
local SHRINE_CUTS, SHRINE_MARCH, SHRINE_TIME = 37, 14, 3
function cast.CursedShrine(c)
	for i = 1, SHRINE_CUTS do -- faster and faster
		later(c, SHRINE_TIME * ((i - 1) / (SHRINE_CUTS - 1)) ^ 0.85, function()
			if i <= SHRINE_MARCH then -- down the street, through the blocks
				local x, z = along(c, (i - 0.5) / SHRINE_MARCH)
				local a = rng:NextNumber(-0.9, 0.9)
				local dx, dz = math.cos(a) * 11, math.sin(a) * 11
				cut(c, x - dx, z - dz, x + dx, z + dz, 1.2, 2, "cut")
			else -- then all of them on the boss
				local x, z = along(c, 1)
				fx(c, "slay", x, z, { Last = i == SHRINE_CUTS })
			end
			ult(c, 1 / SHRINE_CUTS)
		end)
	end
end

------------------------------------------------------------------ Black Flash: impact
function cast.DelayedEchoPunch(c)
	transform(c, 6, 1.15, 1.4 * c.pow)
	lasting(c, "divergent", 6)
	boss(c, 30 * c.pow)
end
function cast.DarkSparkCombo(c)
	for i = 1, 4 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 4)
			fx(c, "darkspark", x, z, { Radius = 4 + i * 1.2 })
			circle(c, x, z, 4 + i * 1.2, 1 + i)
			boss(c, (8 + i * 9) * c.pow)
		end)
	end
end
function cast.PerfectDarkStrike(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 4.6, 6, "crack")
	fx(c, "darkspark", c.x0, c.z0, { Radius = 10 })
	later(c, 0.16, function()
		fx(c, "darkspark", x, z, { Radius = 16 })
		circle(c, x, z, 13, 5)
		ult(c)
	end)
end

------------------------------------------------------------------ Shadow Beast Summoner: shikigami
function cast.TwinShadowWolves(c)
	for d = 0, 1 do
		local lx, lz = c.x0 + (d == 0 and -3 or 3), c.z0
		for i = 1, 5 do
			later(c, (i - 1) * 0.12 + d * 0.06, function()
				local x, z = along(c, i / 5)
				x += (d == 0 and -1 or 1) * (i % 2 == 0 and 4 or 1.5) * (1 - i / 6)
				throw(c, d == 1 and "P_WolfPale" or "P_Wolf", lx, lz, x, z, { Time = 0.13, Size = 1, Leap = 3 })
				lx, lz = x, z
				circle(c, x, z, 3.6, 3)
			end)
		end
	end
	later(c, 0.6, function()
		boss(c, 60 * c.pow)
	end)
end
function cast.ThunderbirdStrike(c)
	throw(c, "P_Thunderbird", c.x0, c.z0 + 6, BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z - 6, { Time = 0.95, Size = 2.2, High = 15, Low = 17 })
	for i = 1, 7 do
		later(c, i * 0.12, function()
			local x, z = along(c, i / 7)
			x += (i % 2 == 0 and 3 or -3) * (1 - i / 7)
			fx(c, "sky", x, z, { Radius = 5 })
			circle(c, x, z, 5, 2)
			boss(c, 13 * c.pow)
		end)
	end
end
function cast.EightTurnWheelGuardian(c)
	for i = 1, 8 do
		later(c, (i - 1) * 0.15, function()
			local x, z = along(c, i / 8)
			fx(c, "ring", x, z, { Radius = 3 + i })
			circle(c, x, z, 3 + i * 0.9, i < 5 and 1 or 3) -- it adapts: later turns hit harder
			ult(c, i / 36)
		end)
	end
end

------------------------------------------------------------------ Green Spark Heir
function cast.DarkTendrilPull(c)
	local x, z = along(c, 0.3)
	local list = {}
	for i, b in some(c, 7) do
		list[i] = { b = b, x = b.x, z = b.z }
		fx(c, "bolt", c.x0, c.z0, { To = world(c, b.x, b.z), Color = INK:Lerp(c.color, 0.4) })
	end
	for s = 1, 6 do
		later(c, 0.1 + s * 0.045, function()
			for _, q in list do
				if not q.b.destroyed then
					move(c, q.b, q.x + (x - q.x) * s / 7, q.z + (z - q.z) * s / 7)
				end
			end
		end)
	end
	later(c, 0.44, function()
		boom(c, x, z, 9, 4)
		boss(c, 45 * c.pow)
	end)
end
function cast.StoredPowerFingerFlick(c)
	for i = 0, 2 do
		later(c, i * 0.16, function()
			local x, z = along(c, 1)
			cut(c, c.x0, c.z0, x, z, 2 + i, 1 + i, "echo")
			boss(c, 18 * c.pow)
		end)
	end
end
function cast.FullPowerGalePunch(c)
	local x, z = along(c, 1)
	fx(c, "breaker", c.x0, c.z0, { Radius = 12 })
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 9 })
	rows(c, 4, 0.05)
	later(c, 0.36, function()
		fx(c, "nova", x, z, { Radius = 18 })
		ult(c)
	end)
end

------------------------------------------------------------------ Golden Smile Champion
function cast.UpdraftPunch(c)
	local x, z = along(c, 1)
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 6 })
	rows(c, 2, 0.035)
	later(c, 0.3, function()
		boss(c, 70 * c.pow)
	end)
end
function cast.CrossChopAirburst(c)
	local x, z = along(c, 0.6)
	cut(c, x - 10, z + 8, x + 10, z - 8, 2.4, 4, "cut")
	cut(c, x + 10, z + 8, x - 10, z - 8, 2.4, 4, "cut")
	later(c, 0.14, function()
		boom(c, x, z, 8, 3)
		boss(c, 75 * c.pow)
	end)
end
function cast.AllOutFinalPunch(c)
	local x, z = along(c, 1)
	throw(c, "GiantFist", x, z + 16, x, z, { Time = 0.22, Size = 6, High = 24, Tint = c.color, Fire = true, Flip = true })
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 12 })
	rows(c, 4, 0.05)
	later(c, 0.22, function()
		fx(c, "breaker", x, z, { Radius = 15 })
		fx(c, "nova", x, z, { Radius = 26 })
		circle(c, x, z, 14, 5)
		ult(c)
	end)
end

------------------------------------------------------------------ Blast Palm Hothead
function cast.ArmorPiercingBlast(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 1.8, 3, "beam")
	for i = 1, 4 do
		later(c, i * 0.06, function()
			local px, pz = along(c, i / 4)
			boom(c, px, pz, 4, 1)
		end)
	end
	boss(c, 55 * c.pow)
end
function cast.StunGrenade(c)
	for i, k in { 0.2, 0.9 } do
		later(c, (i - 1) * 0.22, function()
			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = 12 })
			circle(c, x, z, 11, 2)
			boss(c, 38 * c.pow)
		end)
	end
end
function cast.SpinningFirestormDive(c)
	for i = 1, 6 do
		later(c, (i - 1) * 0.1, function()
			local x, z = along(c, i / 6)
			boom(c, x + math.cos(i * 2) * 3, z, 4 + i, 2)
			ult(c, 0.08)
		end)
	end
	later(c, 0.62, function()
		local x, z = along(c, 1)
		fx(c, "nova", x, z, { Radius = 26 })
		circle(c, x, z, 15, 4)
		ult(c, 0.52)
	end)
end

------------------------------------------------------------------ Frostfire Prodigy
local ICE = Color3.fromHex("BDEFFF")
local function freeze(c: C, b: any)
	b.frozen = true
	tint(b, ICE)
	fx(c, "frost", b.x, b.z, { Color = ICE })
end
function cast.SkywardIceSpikes(c)
	for i = 1, 7 do
		later(c, (i - 1) * 0.05, function()
			local x, z = along(c, i / 7)
			fx(c, "spike", x, z, { Color = ICE, Radius = 3 + i * 0.6 })
			circle(c, x, z, 3, 1)
		end)
	end
	for _, b in some(c, 16) do
		freeze(c, b)
	end
	boss(c, 45 * c.pow)
end
function cast.SuddenHeatBurst(c)
	local any = false
	for _, b in live(c) do
		any = any or b.frozen
	end
	if not any then -- nothing frozen yet: chill the lane first
		for _, b in some(c, 9) do
			freeze(c, b)
		end
	end
	later(c, 0.3, function()
		local x, z = along(c, 0.5)
		fx(c, "nova", x, z, { Radius = 16 })
		for _, b in live(c) do
			if b.frozen then
				fx(c, "flame", b.x, b.z)
				hurt(c, b, 5)
			end
		end
		boss(c, 90 * c.pow)
	end)
end
function cast.FrostFlameFlash(c)
	for _, b in some(c, 24) do
		freeze(c, b)
	end
	for i = 1, 4 do
		later(c, i * 0.14, function()
			local x, z = along(c, i / 4)
			fx(c, "spike", x, z, { Color = ICE, Radius = 6 })
			fx(c, "flame", x + 3, z, { Color = i % 2 == 0 and BLUE or FIRE })
			circle(c, x, z, 6, 3)
			ult(c, 0.12)
		end)
	end
	later(c, 0.72, function()
		local x, z = along(c, 1)
		fx(c, "nova", x, z, { Radius = 24 })
		circle(c, x, z, 13, 4)
		ult(c, 0.52)
	end)
end


------------------------------------------------------------------ shared primitives (Batch 1A)
-- หาบล็อกที่ไกลที่สุดหรือใกล้ที่สุดในสนาม (ไม่จำกัด lane)
local function farthestOf(list: { any }, x: number, z: number): any
	local best, bd = nil, -1
	for _, b in list do
		if not b.destroyed then
			local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
			if d > bd then
				best, bd = b, d
			end
		end
	end
	return best
end

local function nearestBlock(e: any, x: number, z: number): any
	local best, bd = nil, math.huge
	for _, b in e.blocks do
		if not b.destroyed then
			local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
			if d < bd then
				best, bd = b, d
			end
		end
	end
	return best
end

-- หันทิศความเร็วของบอลไปหาจุด (tx, tz) โดยคงความเร็วเดิม (หรือคูณ speedMult)
local function aimBallToward(ball: any, tx: number, tz: number, speedMult: number?)
	local dx, dz = tx - ball.x, tz - ball.z
	local d = sqrt(dx * dx + dz * dz)
	if d < 0.05 then
		return
	end
	local spd = max(GameConfig.BALL_BASE_SPEED, sqrt(ball.vx * ball.vx + ball.vz * ball.vz)) * (speedMult or 1)
	ball.vx, ball.vz = dx / d * spd, dz / d * spd
end

-- the blocks between z and the boss: what a launch may aim at without turning back to the player
local function blocksAhead(e: any, z: number): { any }
	local list = {}
	for _, b in e.blocks do
		if not b.destroyed and b.z < z - 1.5 then
			table.insert(list, b)
		end
	end
	return list
end
-- Where a homing ball turns next: the nearest block further up the street, else the boss. Only once it is up
-- there with him may it come back down for what is left.
local function nextTarget(e: any, x: number, z: number): (number, number)
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	local b = nil
	if z <= bz + HALF.Z + 6 then
		b = nearestBlock(e, x, z)
	else
		b = nearestTo(blocksAhead(e, z), x, z)
	end
	if b then
		return b.x, b.z
	end
	return bx, bz + 5
end
-- The flight that follows every skill (see BeginStrike) first passes through this point, then goes on to the boss.
local function flyVia(c: C, x: number, z: number, arrive: (() -> ())?)
	c.ball.strikeVia = { x = x, z = z, arrive = arrive, at = c.e.clock:Now() }
end
-- the ball has something to do before that flight: hold it for `dur` seconds of play
local function holdStrike(c: C, dur: number)
	c.ball.strikeHold = untilT(c, dur)
end
-- a ball on its way down turns round before it is sent anywhere along its own path
local function faceUp(ball: any)
	if ball.vz > 0 then
		ball.vz = -ball.vz
	end
end

-- ปัดมุมสะท้อนให้เป็นมุมคมแบบซิกแซก แต่กันไม่ให้วิ่งแนวนอนค้าง (SilverAssassin E)
local function sharpenAngle(ball: any)
	local spd = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	if spd < 1 then
		return
	end
	local sx = ball.vx >= 0 and 1 or -1
	local sz = ball.vz >= 0 and 1 or -1
	local nx, nz = abs(ball.vx) / spd, abs(ball.vz) / spd
	-- ทำให้มุมชันหรือคมชัดขึ้น (สลับไปใกล้แนว 25-65 องศา โดยกัน nz ต่ำกว่า 0.34)
	if nx < 0.55 then
		nx = 0.78
		nz = sqrt(1 - nx * nx)
	else
		nx = 0.38
		nz = sqrt(1 - nx * nx)
	end
	nz = max(0.34, nz)
	local norm = sqrt(nx * nx + nz * nz)
	ball.vx, ball.vz = sx * (nx / norm) * spd, sz * (nz / norm) * spd
end

-- เพิ่มผู้ช่วยเดินเองในสนาม (ไม่นับเป็นลูกบอลใน MAX_TOTAL_BALLS)
local function addWalker(e: any, w: any)
	e.powers._walkers = e.powers._walkers or {}
	table.insert(e.powers._walkers, w)
end

-- ทำดาเมจบล็อกตามเส้นตรงไม่จำกัด lane (ใช้กับเส้นแสง / กองทัพเงา)
local function damageSegment(e: any, pl: Player, ax: number, az: number, bx: number, bz: number, halfW: number, dmg: number)
	local dx, dz = bx - ax, bz - az
	local len = max(0.01, dx * dx + dz * dz)
	e:DamageWhere(pl, dmg, function(b)
		local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / len, 0, 1)
		return (b.x - ax - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= (halfW + 1.6) ^ 2
	end)
end

------------------------------------------------------------------ Wall Scouts: SpinningCaptain
function cast.CableHookLaunch(c)
	-- ยิงสายเคเบิลเกาะบล็อกที่ไกลที่สุด (ถ้าไม่มีบล็อก เกาะบอสแทน) แล้วดีดตัวไป ×1.6 นานไม่เกิน 1.2 วิ
	-- เลือกเฉพาะบล็อกที่อยู่ข้างหน้า ไม่ดึงบอลย้อนกลับมาทางผู้เล่น แล้วพุ่งต่อไปหาบอส
	local target = farthestOf(blocksAhead(c.e, c.ball.z), c.ball.x, c.ball.z)
	local tx, tz = target and target.x or (BOSS.X - c.e.arenaOrigin.X), target and target.z or (BOSS.Z - c.e.arenaOrigin.Z + 5)
	launch(c, "wire", { To = world(c, tx, tz), Time = 0.7 })
	if target then
		flyVia(c, tx, tz)
	end
	c.ball.wire = {
		c = c, target = target, tx = tx, tz = tz,
		untilT = untilT(c, 1.2), speed = max(GameConfig.BALL_BASE_SPEED, c.ball.speed) * 1.6,
		hit = {},
	}
	aimBallToward(c.ball, tx, tz, 1.6)
end

function cast.SpinningSlash(c)
	-- หมุนเป็นใบมีด 5 วิ ความเร็ว ×1.2 ดาเมจ ×1.4 ทะลุบล็อก ชนผนังแล้วเลี้ยวหาบล็อกใกล้สุด (ดู WallBounce)
	transform(c, 5, 1.2, 1.4)
	c.ball.piercing = true
	launch(c, "ring", { Radius = 6 })
end

function cast.SpinningSlashBarrage(c)
	-- โหมดจริงจัง 4.5 วิ ความเร็ว ×1.5 ดาเมจ ×1.7 ทะลุบล็อก เลี้ยวหาบล็อกใกล้สุดทุก 0.6 วิ + ฟันบอส 10% ทุก 0.9 วิ
	transform(c, 4.5, 1.5, 1.7)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, 4.5)
	c.ball.homingNext = c.e.clock:Now() + 0.1
	c.ball.homingInterval = 0.6
	c.ball.homingFx = "wire"
	c.ball.homingColor = c.color
	launch(c, "wire", { To = world(c, along(c, 1)), Time = 0.45 })
	ult(c, 0.5)
	for i = 1, 5 do
		later(c, i * 0.9, function()
			local bx, bz = along(c, 1)
			fx(c, "cut", bx - 6, bz + 3, { To = world(c, bx + 6, bz - 3), Width = 1.6 })
			ult(c, 0.1)
		end)
	end
end

------------------------------------------------------------------ Wall Scouts: WallBreaker
function cast.LightningGiantForm(c)
	-- สายฟ้าแปลงร่างสีเหลือง บอลใหญ่ ×1.35 นาน 5 วิ ดาเมจ ×1.8 ความเร็ว ×0.9
	fx(c, "sky", c.ball.x, c.ball.z, { Radius = 8, Color = Color3.fromHex("F5D64A") })
	transform(c, 5, 0.9, 1.8)
	local b = c.ball
	b.radius = b.baseRadius * (c.sk.RadiusMult or 1.35)
	b.part.Size = Vector3.one * b.radius * 2
	b.x = math.clamp(b.x, -c.e.halfWidth + b.radius + 0.1, c.e.halfWidth - b.radius - 0.1)
	b.z = math.clamp(b.z, -c.e.halfDepth + b.radius + 0.1, GameConfig.PADDLE_Z - b.radius - 2)
end

function cast.Hardening(c)
	-- เกราะแข็ง 6 วิ บล็อกที่แตก รอยร้าวลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน ดาเมจ 2 (ดู BlockBroken)
	lasting(c, "hardening", 6)
	fx(c, "ring", c.ball.x, c.ball.z, { Radius = 6, Color = Color3.fromHex("C9A27E") })
end

function cast.ColossusMarch(c)
	-- ร่างยักษ์ในกำแพง 3 ตัว เดิน 3 แนว (กว้างแนวละ 10) ตัวละ 4 ก้าว รัศมีเหยียบ 7 ดาเมจ 4 แบ่ง BossDamage ครบ 12 ก้าว
	local lanes = { -16, 0, 16 }
	local startZ = GameConfig.PADDLE_Z - 12
	local endZ = BOSS.Z - c.e.arenaOrigin.Z + 6
	for idx, lx in lanes do
		for step = 1, 4 do
			later(c, (step - 1) * 0.45 + (idx - 1) * 0.08, function()
				local k = (step - 1) / 3
				local z = startZ + (endZ - startZ) * k
				fx(c, "stomp", lx, z, { Radius = 7, Color = c.color })
				c.e:DamageWhere(c.pl, 4, function(b)
					return (b.x - lx) ^ 2 + (b.z - z) ^ 2 <= 7 * 7
				end)
				ult(c, 1 / 12)
			end)
		end
	end
end

------------------------------------------------------------------ Trial Hunters: SpikyAngler
function cast.FistGameRock(c)
	-- ค้อน: ต่อยบอลพุ่งตรงไปหาบอส ความเร็ว ×1.7 นาน 2 วิ ดาเมจ ×1.6 (เด้งปกติ)
	transform(c, 2.0, 1.7, 1.6)
	local bx, bz = along(c, 1)
	aimBallToward(c.ball, bx, bz, 1.0)
	launch(c, "boom", { Radius = 6 })
	launch(c, "gale", { To = world(c, bx, bz), Width = 4.5 })
end

function cast.FistGameScissors(c)
	-- กรรไกร: ใบมีดพลังตัดเฉียงไขว้กันเป็นกากบาทกลางทางไปบอส เส้นละยาว 18 กว้าง 2.5 ดาเมจ 3 + บอส 70 × pow
	local mx, mz = along(c, 0.52)
	local half = 9 * 0.7071 -- ยาวรวม ~18 studs
	cut(c, mx - half, mz + half, mx + half, mz - half, 2.5, 3, "cut")
	later(c, 0.1, function()
		cut(c, mx + half, mz + half, mx - half, mz - half, 2.5, 3, "cut")
		boss(c, 70 * c.pow)
	end)
end

function cast.FistGamePaper(c)
	-- กระดาษ (ร่างผู้ใหญ่): ลูกพลังพุ่งไปหาบอส บดบล็อกในแนวกว้าง 8 แล้วระเบิดที่บอส รัศมี 14 ดาเมจ 4 + BossDamage เต็ม
	local bx, bz = along(c, 1)
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 5.5 })
	damageSegment(c.e, c.pl, c.x0, c.z0, bx, bz, 4.0, 4)
	later(c, 0.24, function()
		fx(c, "nova", bx, bz, { Radius = 14 })
		c.e:DamageWhere(c.pl, 4, function(b)
			return (b.x - bx) ^ 2 + (b.z - bz) ^ 2 <= 14 * 14
		end)
		ult(c)
	end)
end

------------------------------------------------------------------ Trial Hunters: SilverAssassin
function cast.AssassinsClaw(c)
	-- กรงเล็บ 5 วิ ดาเมจ ×1.1 ชนบล็อกแล้วฉีกบล็อกติดกัน 4 ทิศ ดาเมจ 1 (ดู BlockHit)
	transform(c, 5.0, 1.0, 1.1)
	lasting(c, "assassinclaw", 5.0)
	launch(c, "claw", { Radius = 5.5 })
end

function cast.LightningReflex(c)
	-- Lightning Reflex 4.5 วิ ความเร็ว ×1.8 ดาเมจ ×1.1 เด้งมุมคมซิกแซก (ดู WallBounce / AfterBounce)
	transform(c, 4.5, 1.8, 1.1)
	lasting(c, "lightningReflex", 4.5)
	sharpenAngle(c.ball)
	launch(c, "bolt", { To = world(c, along(c, 0.6)) }) -- the way the ball really leaves
end

function cast.LightningCrownRush(c)
	-- LightningCrownRush 4 วิ บอลเป็นสายฟ้า ความเร็ว ×2.0 ทะลุบล็อก เลี้ยวหักมุมหาบล็อกใกล้สุดทุก 0.35 วิ + BossDamage
	transform(c, 4.0, 2.0, 1.3)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, 4.0)
	c.ball.homingNext = c.e.clock:Now() + 0.08
	c.ball.homingInterval = 0.35
	c.ball.homingFx = "bolt"
	c.ball.homingColor = Color3.fromHex("A87CFF")
	launch(c, "bolt", { To = world(c, along(c, 1)), Time = 0.25, Color = Color3.fromHex("A87CFF") })
	ult(c)
end

------------------------------------------------------------------ Shadow Risers: Shadow Army Sovereign
function cast.ShadowStep(c)
	-- ก้าวเงา 6 วิ บอลทิ้งเงาทุก 0.4 วิ (สูงสุด 8 จุด) ตามเส้นทางช้ากว่า 0.6 วิ ผ่านบล็อกทำดาเมจ 1 (ดู Step)
	local s = lasting(c, "shadowstep", 6.0, {
		ball = c.ball, nextDrop = c.e.clock:Now() + 0.15,
		history = {}, shadows = {},
	})
	fx(c, "shadow", c.ball.x, c.ball.z, { Radius = 2.8 })
	local _ = s
end

function cast.RiseShadows(c)
	-- จงลุกขึ้น: ทหารเงา 3 ตนลุกใกล้ราง เดินไปตีบล็อกใกล้สุด ดาเมจ 2 ทุก 0.7 วิ นาน 7 วิ (ไม่มีบล็อกตีบอส 12 × pow)
	local now = c.e.clock:Now()
	for i = -1, 1 do
		local sx = math.clamp(c.x0 + i * 8, -c.e.halfWidth + 4, c.e.halfWidth - 4)
		local sz = GameConfig.PADDLE_Z - 6
		fx(c, "shadow", sx, sz, { Radius = 3.0, Time = 0.55 })
		addWalker(c.e, {
			mode = "seek", c = c, x = sx, z = sz, speed = 22,
			untilT = now + 7.0, nextHit = now + 0.35, hitGap = 0.7,
			nextFx = now + 0.25,
		})
	end
end

function cast.ShadowArmyMarch(c)
	-- ราชันแห่งเงา: กองทัพเงา 8 ตนโผล่ทั่วครึ่งล่างของสนาม บุกขึ้นหาบอสเป็นแถว กว้าง 3 ฟันบอส BossDamage / 8 ต่อตน
	local now = c.e.clock:Now()
	local bz = BOSS.Z - c.e.arenaOrigin.Z + 6
	for i = 1, 8 do
		local lx = -c.e.halfWidth + 5 + (i - 1) * ((c.e.halfWidth * 2 - 10) / 7)
		local sz = GameConfig.PADDLE_Z - 8 - (i % 2) * 5
		fx(c, "shadow", lx, sz, { Radius = 3.0, Time = 0.5, Quiet = i > 2 })
		addWalker(c.e, {
			mode = "march", c = c, x = lx, z = sz, tx = lx * 0.35, tz = bz,
			speed = 34, laneHalfW = 1.5, untilT = now + 3.0,
			nextFx = now + 0.12 * (i % 3), bossShare = 1 / 8, hit = {},
		})
	end
end

------------------------------------------------------------------ Shadow Risers: Golden Sword Dancer
function cast.SwordDance(c)
	-- ฟันโค้งรอบบอล รัศมี 7 มุมกวาด 200 องศาไปทางบอส ดาเมจ 3 + บอส 45 × pow ถ้าระยะถึง
	local x, z = c.ball.x, c.ball.z
	fx(c, "arc", x, z, { Radius = 7 })
	c.e:DamageWhere(c.pl, 3, function(b)
		local dx, dz = b.x - x, b.z - z
		if dx * dx + dz * dz > 7 * 7 then
			return false
		end
		-- 200 องศาหันขึ้นทางบอส (-Z): cos(100 deg) ≈ -0.1736
		local d = sqrt(dx * dx + dz * dz)
		return d < 0.1 or (-dz / d) >= -0.174
	end)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	if (bx - x) ^ 2 + (bz - z) ^ 2 <= 20 * 20 then
		boss(c, 85 * c.pow)
	else
		boss(c, 75 * c.pow) -- ถ้าอยู่ในแนวปะทะหลัง strike บอสรับดาเมจ
	end
end

function cast.SwiftStep(c)
	-- ก้าวเร็ว: ผู้เล่นทุกคนในทีมเดินเร็วขึ้น 30% นาน 8 วิ (PADDLE_MOVE_SPEED 24 -> 31.2) + ฟันลมเบาใส่แนวหน้า
	fx(c, "speedbuff", 0, GameConfig.PADDLE_Z, { Duration = 8.0, Mult = 1.3 })
	local bx, bz = along(c, 0.85)
	cut(c, c.x0, c.z0, bx, bz, 2.6, 2, "cut")
	boss(c, 55 * c.pow)
end

function cast.DanceOfLight(c)
	-- ระบำดาบแสง 5 วิ บอลทิ้งเส้นแสงทุกช่วงยาว 6 ค้าง 1.5 วิ แล้วตัดบล็อกที่พาดผ่านดาเมจ 3 + BossDamage
	transform(c, 5.0, 1.32, 1.3)
	lasting(c, "dancelight", 5.0, {
		ball = c.ball, lastX = c.ball.x, lastZ = c.ball.z,
	})
	ult(c)
end

------------------------------------------------------------------ ระบบกลางชุดที่ 2 (Time Stop, Pressure, Piercing Zone, Cluster/Row, Copy)
-- หยุดเวลา (ใช้ร่วมกันระหว่าง StarDelinquent R และ Golden Night Lord R): ถ้าซ้อนกันใช้เวลาที่ยาวกว่า ไม่บวกเพิ่ม
local function activateTimeStop(c: C, dur: number, tone: string)
	local endT = untilT(c, dur)
	c.e.powers._timeStopUntil = max(c.e.powers._timeStopUntil or 0, endT)
	fx(c, "timestop", 0, 0, { Duration = dur, Tone = tone })
end

-- หาจุดศูนย์กลางของกลุ่มบล็อกที่หนาแน่นที่สุดในรัศมี r (PolearmFighter Q)
local function densestCluster(list: { any }, r: number): (number?, number?)
	if #list == 0 then
		return nil, nil
	end
	local rSq = r * r
	local bestCount, bestX, bestZ = -1, list[1].x, list[1].z
	for _, a in list do
		local cnt, sx, sz = 0, 0, 0
		for _, b in list do
			if (b.x - a.x) ^ 2 + (b.z - a.z) ^ 2 <= rSq then
				cnt += 1
				sx += b.x
				sz += b.z
			end
		end
		if cnt > bestCount then
			bestCount = cnt
			bestX = sx / cnt
			bestZ = sz / cnt
		end
	end
	return bestX, bestZ
end

-- หาค่า z ของแถวที่มีบล็อกเหลือมากที่สุด (PolearmFighter E)
local function densestRowZ(e: any): number?
	local buckets: { [number]: { count: number, sumZ: number } } = {}
	local bestKey, bestCount = nil, 0
	for _, b in e.blocks do
		if not b.destroyed then
			local k = floor(b.z / 3.5 + 0.5)
			local g = buckets[k]
			if not g then
				g = { count = 0, sumZ = 0 }
				buckets[k] = g
			end
			g.count += 1
			g.sumZ += b.z
			if g.count > bestCount then
				bestCount = g.count
				bestKey = k
			end
		end
	end
	if bestKey ~= nil then
		local g = buckets[bestKey]
		return g.sumZ / g.count
	end
	return nil
end

------------------------------------------------------------------ Orb Seekers: Orange Gi Martial Artist
function cast.CrimsonPowerSurge(c)
	-- เร่งพลังสีแดง: แปลงบอลเป็นสีแดง 5 วิ ความเร็ว x1.6 ดาเมจ x1.5 (ไม่ทะลุ)
	transform(c, 5.0, 1.6, 1.5)
	launch(c, "boom", { Radius = 6, Color = Color3.fromHex("E0312B") })
	launch(c, "ring", { Radius = 8, Color = Color3.fromHex("E0312B") })
end

function cast.BlinkStep(c)
	-- เคลื่อนย้ายพริบตา: หายจากจุดเดิมไปโผล่หน้าบอส ชนบอส 90*pow + บล็อกรัศมี 5 โดน 3
	HeroPowers.EndStrike(c.ball)
	local ax, az = HeroPowers.Aim(c.e)
	local minSafeZ = BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + c.ball.radius + 1.5
	az = max(az, minSafeZ)
	fx(c, "warp", c.ball.x, c.ball.z, { To = world(c, ax, az), Color = Color3.fromHex("BFEFFF") })
	c.ball.x = math.clamp(ax, -c.e.halfWidth + c.ball.radius + 0.2, c.e.halfWidth - c.ball.radius - 0.2)
	c.ball.z = math.clamp(az, -c.e.halfDepth + c.ball.radius + 0.2, GameConfig.PADDLE_Z - c.ball.radius - 2)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	aimBallToward(c.ball, bx, bz, 1.0)
	c.e:DamageWhere(c.pl, 3, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= 5 * 5
	end)
	boss(c, 90 * c.pow)
end

function cast.GatheredWishesOrb(c)
	-- ลูกบอลคำอธิษฐาน: ตกลงที่ 70% ของทางไปบอส กลิ้งขึ้นบดแถบกว้าง 16 (ดาเมจ 5) + โบนัสเพื่อนร่วมทีมสูงสุด x1.3
	local sx, sz = along(c, 0.70)
	local bx, bz = along(c, 1.0)
	local alive = 0
	if c.e.playerStates then
		for _ in pairs(c.e.playerStates) do
			alive += 1
		end
	end
	local teammates = max(0, alive - 1)
	local teamMult = min(1.3, 1 + 0.1 * teammates)
	fx(c, "wishesorb", sx, sz, { To = world(c, bx, bz), Width = 16, Color = Color3.fromHex("8FE0F7") })
	damageSegment(c.e, c.pl, sx, sz, bx, bz, 8.0, 5)
	later(c, 0.45, function()
		ult(c, teamMult)
	end)
end

------------------------------------------------------------------ Sea Rovers: Crimson Hair Captain
function cast.KingsPressure(c)
	-- แรงกดดันราชา: 5 วิ บล็อกทั้งสนามรับดาเมจ x2 และ Armored แตกในครั้งเดียว
	c.e.powers._conquerorUntil = max(c.e.powers._conquerorUntil or 0, untilT(c, 5.0))
	c.e.powers._conquerorTinted = true
	local hakiTint = Color3.fromHex("C4202A")
	for _, b in c.e.blocks do
		if not b.destroyed then
			tint(b, hakiTint)
		end
	end
	fx(c, "pressure", c.ball.x, c.ball.z, { Radius = 42, Color = Color3.fromHex("7A0F14") })
end

function cast.TwinCrescentSlash(c)
	-- คลื่นดาบกริฟฟอน: สองเส้นโค้งซ้าย/ขวาไปบรรจบหน้าบอส กว้างเส้นละ 3 ดาเมจ 3 + บอส 80*pow
	local ax, az = c.x0, c.z0
	local bx, bz = along(c, 1.0)
	local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
	for _, side in { -1, 1 } do
		local cx, cz = mx + side * 12, mz
		local px, pz = ax, az
		for step = 1, 4 do
			local t = step / 4
			local u = 1 - t
			local nx = u * u * ax + 2 * u * t * cx + t * t * bx
			local nz = u * u * az + 2 * u * t * cz + t * t * bz
			damageSegment(c.e, c.pl, px, pz, nx, nz, 1.5, 3)
			fx(c, "cut", px, pz, { To = world(c, nx, nz), Width = 2.6, Color = Color3.fromHex("F1EEE6") })
			px, pz = nx, nz
		end
	end
	boss(c, 80 * c.pow)
end

function cast.SkySplittingDiagonal(c)
	-- คามุโซระ: ฟันทแยงกว้าง 10 พาดทั้งสนาม แตกหมดในแนว + บอส x1.2 ถ้าแนวผ่านตัวบอส
	local hw = c.e.halfWidth
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local flip = c.ball.x > 0 and -1 or 1
	local ax, az = -flip * (hw - 2), GameConfig.PADDLE_Z - 8
	local ex, ez = flip * (hw - 2), bz - 4
	damageSegment(c.e, c.pl, ax, az, ex, ez, 5.0, 99)
	fx(c, "cut", ax, az, { To = world(c, ex, ez), Width = 10, Color = Color3.fromHex("C4202A") })
	fx(c, "pressure", bx, bz, { Radius = 18, Color = Color3.fromHex("7A0F14") })
	local dx, dz = ex - ax, ez - az
	local len = max(0.01, dx * dx + dz * dz)
	local k = math.clamp(((bx - ax) * dx + (bz - az) * dz) / len, 0, 1)
	local distSq = (bx - ax - dx * k) ^ 2 + (bz - az - dz * k) ^ 2
	local mult = distSq <= (5 + HALF.X + 4) ^ 2 and 1.2 or 1.0
	ult(c, mult)
end

------------------------------------------------------------------ Sea Rovers: Spotted Hat Surgeon (Full Support Q/E + Damage R)
local function surgeonTargetCharge(e: any): number
	local count = 0
	if e.playerStates then
		for _ in pairs(e.playerStates) do
			count += 1
		end
	end
	return 120 + 45 * math.max(0, count - 1)
end

local function emitHealGauge(e: any, heal: any)
	local pct = math.clamp(math.floor(heal.charge / math.max(1, heal.target) * 100 + 0.5), 0, 100)
	emit(e, "SurgeonHeal", {
		Pct = pct,
		Ready = heal.charge >= heal.target,
	})
end

function HeroPowers.TryAutoHeal(e: any)
	if not e or not e.running or not e.powers then
		return
	end
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return
	end
	local now = e.clock:Now()
	if heal.charge >= heal.target and now >= (heal.nextHealAt or 0) and e.hearts and e.maxHearts and e.hearts < e.maxHearts and e.HealHeart then
		heal.charge = 0
		heal.nextHealAt = now + 35.0
		e:HealHeart(1)
		emitHealGauge(e, heal)
	end
end

function HeroPowers.AddHealCharge(e: any, amount: number, inDome: boolean?)
	if not e or not e.running or not e.powers or amount <= 0 then
		return
	end
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return
	end
	heal.target = surgeonTargetCharge(e)
	local gain = inDome and math.floor(amount * 1.6 + 0.5) or amount
	local prev = heal.charge
	heal.charge = math.min(heal.target, heal.charge + gain)
	if heal.charge ~= prev then
		emitHealGauge(e, heal)
	end
	HeroPowers.TryAutoHeal(e)
end

function cast.PositionSwap(c)
	-- ดีดนิ้วสลับมิติ (กดได้แม้โดนสตั้น):
	-- 1) ล้างสตั้น/สโลว์/กลับซ้ายขวา/เถาวัลย์ให้ทุกคนในทีม + กันสตั้น 2 วิ
	-- 2) วาร์ปบอลหลัก 1 ลูกที่ใกล้ตกที่สุด (Z > 22 กำลังลง) หรือบอลของตัวเอง ไปหน้าบอสแล้วพุ่งอัดบอสตรง ๆ (เร็ว x1.25 นาน 1.5 วิ)
	local now = c.e.clock:Now()
	local lav = Color3.fromHex("B9A6F0")
	if c.e.playerStates then
		for player, pState in pairs(c.e.playerStates) do
			local hadDebuff = (pState.stunUntil or 0) > now or (pState.slowUntil or 0) > now or pState.mirrorUntil ~= nil or pState.vineUntil ~= nil
			pState.stunUntil = 0
			pState.slowUntil = 0
			pState.mirrorUntil = nil
			pState.vineUntil = nil
			pState.cleanseImmuneUntil = math.max(pState.cleanseImmuneUntil or 0, now + 2.0)
			if hadDebuff then
				fx(c, "ring", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 6.5, Color = lav })
			end
			if player == c.pl and c.e.AddEnergy then
				c.e:AddEnergy(player, 10)
			end
		end
	end
	if c.e.AddTeamGauge then
		c.e:AddTeamGauge(8, c.pl)
	end

	-- เลือกบอลหลักเพียง 1 ลูกที่อันตรายที่สุด (ไม่โกงขึ้นตามจำนวนคนในทีม 3-4 คน)
	local rescueBall = c.ball
	local worstZ = -math.huge
	if c.e.balls then
		for _, b in ipairs(c.e.balls) do
			if not b.isClone and b.part and b.part.Parent and b.z > 22 and b.vz > 0 and b.z > worstZ then
				worstZ = b.z
				rescueBall = b
			end
		end
	end
	if rescueBall then
		HeroPowers.EndStrike(rescueBall)
		local oldX, oldZ = rescueBall.x, rescueBall.z
		local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
		local destX = math.clamp(oldX * 0.35, -10, 10)
		local destZ = bz + 11
		rescueBall.x, rescueBall.z = destX, destZ
		rescueBall.swapBoostUntil = now + 1.5
		if rescueBall.part then
			rescueBall.part.CFrame = CFrame.new(c.e.arenaOrigin.X + destX, c.e.arenaOrigin.Y + rescueBall.radius + 0.25, c.e.arenaOrigin.Z + destZ)
		end
		aimBallToward(rescueBall, bx, bz, 1.25)
		if rescueBall.owner and rescueBall.owner ~= c.pl and c.e.AddEnergy then
			c.e:AddEnergy(rescueBall.owner, 10)
		end
		release(c, function()
			fx(c, "warp", oldX, oldZ, { To = world(c, destX, destZ), Color = lav })
		end)
	end
end

function cast.PiercingZone(c)
	-- โดมห้องผ่าตัดครอบบอส (ระดับ Mythic สายซัพพอร์ตเต็มตัว):
	-- 1) กางโดมรัศมี 16 ครอบตัวบอส (0, -26) นาน 8.5 วิ: บอลทุกคนในทีมที่เข้าโดมเร็ว x1.45 เด้งรัวรอบบอส (ฮิตละ 55% ดาเมจ),
	--    ได้พลังงาน +30% และตี Armored แรง x2
	-- 2) เปิดระบบเกจฮีลหัวใจแบบไม่จำกัดเวลา (สะสมจากการตีบอส/ตีบล็อก/รับบอล/หลบพริบตา/เปิดโดมซ้ำ) เต็ม 100% ฮีลหัวใจทีม +1 ดวง!
	local rx, rz, rad = 0, -26, 16
	local lav = Color3.fromHex("C9BAF5")
	lasting(c, "piercezone", 8.5, { x = rx, z = rz, r = rad, c = c, pinball = true })
	if not c.e.powers._surgeonHeal then
		c.e.powers._surgeonHeal = {
			active = true,
			charge = 0,
			target = surgeonTargetCharge(c.e),
			nextHealAt = 0,
		}
	else
		c.e.powers._surgeonHeal.active = true
	end
	HeroPowers.AddHealCharge(c.e, 12, false)
	release(c, function()
		fx(c, "piercezone", rx, rz, { Radius = rad, Duration = 8.5, Color = lav })
	end)
end

function cast.LevitatingSlashZone(c)
	-- Levitating Slash Zone (อัลติทำดาเมจหนัก): ฟันประสาน 3 จังหวะ (รวม 6 ดาเมจ + เจาะ Armored)
	-- + โบนัสดาเมจบอสตามจำนวนบล็อกที่ฟัน + ทิ้งโดมครอบบอส 6 วิ และติดมาร์กบอสรับดาเมจ +20% นาน 6 วิ
	local midZ = -8
	local col = Color3.fromHex("9F88E6")
	local hw = c.e.halfWidth
	local slicedCount = 0
	fx(c, "cut", -hw, midZ + 12, { To = world(c, hw, midZ - 16), Width = 6, Color = col })
	for _, b in live(c) do
		slicedCount += 1
		local cfg = GameConfig.BlockTypes[b.typeId]
		local isArmored = (cfg and cfg.Kind or b.typeId) == "Armored"
		c.e:DamageBlock(b, isArmored and math.max(3, b.hp) or 2, c.pl, true)
	end
	ult(c, 0.35)
	later(c, 0.18, function()
		fx(c, "cut", hw, midZ + 12, { To = world(c, -hw, midZ - 16), Width = 6, Color = col })
		c.e:DamageWhere(c.pl, 2, function(_b)
			return true
		end)
		ult(c, 0.35)
	end)
	later(c, 0.36, function()
		fx(c, "cut", -hw, midZ, { To = world(c, hw, midZ), Width = 8, Color = Color3.fromHex("C9BAF5") })
		c.e:DamageWhere(c.pl, 2, function(_b)
			return true
		end)
		ult(c, 0.30)
		local bonus = math.min(100, slicedCount * 10) * c.pow
		if bonus > 0 then
			boss(c, bonus)
		end
	end)
	lasting(c, "piercezone", 6.0, { x = 0, z = -26, r = 18, c = c, pinball = true })
	c.e.powers._surgicalMarkUntil = untilT(c, 6.0)
	release(c, function()
		fx(c, "piercezone", 0, -26, { Radius = 18, Duration = 6.0, Color = col })
		fx(c, "ring", 0, BOSS.Z - c.e.arenaOrigin.Z + 4, { Radius = 11, Color = col })
	end)
end

------------------------------------------------------------------ Curse Wardens: Spectacles Polearm Fighter
function cast.ThreeSectionStaff(c)
	-- พลองสามท่อน: ตีบอลพุ่งไปกลุ่มบล็อกหนาแน่นที่สุด "ข้างหน้า" แล้วพุ่งต่อใส่บอส ความเร็ว x1.3 นาน 2.5 วิ
	-- ไม่มีบล็อกข้างหน้า = ตีตรงใส่บอส ลูกจริงกับเอฟเฟกต์ออกตอนคัตซีนปล่อย ไม่ซ้อนกับลูกในคัตซีน
	transform(c, 2.5, 1.3, 1.0)
	local grey = Color3.fromHex("C8D0C0")
	local cx, cz = densestCluster(blocksAhead(c.e, c.ball.z), 10)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local tx, tz = cx or bx, cz or bz
	aimBallToward(c.ball, tx, tz, 1.0)
	launch(c, "boom", { Radius = 5, Color = grey })
	launch(c, "gale", { To = world(c, tx, tz), Width = 3.5, Color = grey })
	if cx and cz then
		flyVia(c, cx, cz, function()
			fx(c, "boom", c.ball.x, c.ball.z, { Radius = 5, Color = grey })
			fx(c, "gale", c.ball.x, c.ball.z, { To = world(c, bx, bz), Width = 3.5, Color = grey })
		end)
	end
end

function cast.SoulCleavingBlade(c)
	-- ดาบวิญญาณแยก: ฟันแนวนอนทั้งแถวที่บล็อกเหลือมากที่สุด กว้างเต็มสนาม ดาเมจ 3 + บอส 50*pow
	local rowZ = densestRowZ(c.e)
	if not rowZ then
		local _, mz = along(c, 0.5)
		rowZ = mz
	end
	local hw = c.e.halfWidth
	fx(c, "cut", -hw, rowZ :: number, { To = world(c, hw, rowZ :: number), Width = 3.2, Color = Color3.fromHex("E6E6EA") })
	c.e:DamageWhere(c.pl, 3, function(b)
		return abs(b.z - (rowZ :: number)) <= 2.6
	end)
	boss(c, 50 * c.pow)
end

function cast.RicochetBladeDance(c)
	-- นักรบหอกร่างตื่น: ใบมีดหมุน 5 วิ ทะลุบล็อก เร็ว x1.4 พุ่งตรงใส่บอสทันที แล้วดีดไปมารอบตัวบอส (ดู stepBladeDance)
	-- ดาเมจบอสจากสกิล: 60% ตอนลง + โบนัสต่อครั้งที่เฉือน 16% ลดทีละ 0.6 เท่า (รวมไม่เกิน 40%) = BossDamage พอดี
	transform(c, 5.0, 1.4, 1.5)
	c.ball.piercing = true
	c.ball.polearmBossBonus = floor(c.sk.BossDamage * 0.16 + 0.5)
	c.ball.bladeDance = { c = c, out = false, side = c.ball.x > 0 and -1 or 1, slashes = 0, bounces = 0, tx = 0, tz = 0, untilT = 0, struck = false }
	aimBallToward(c.ball, BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z, 1.0)
	ult(c, 0.6)
	launch(c, "ring", { Radius = 8, Color = BURN })
end
-- the wheel turns off towards one side of the boss: at a block standing near him, or into the open next to him
local function danceOut(e: any, ball: any, bd: any, toBlock: boolean, but: any)
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	local best, bestD = nil, 24 * 24
	if toBlock then
		for _, b in e.blocks do
			local d = (b.x - bx) ^ 2 + (b.z - bz) ^ 2
			if not b.destroyed and b ~= but and (b.x - bx) * bd.side >= -2 and d < bestD then
				best, bestD = b, d
			end
		end
	end
	bd.out = true
	bd.untilT = e.clock:Now() + 0.55
	bd.tx = best and best.x or bx + bd.side * (HALF.X + 6)
	bd.tz = best and best.z or bz + HALF.Z + rng:NextNumber(1, 7)
	bd.side = -bd.side -- the other side next time, so its way back leads across him
	aimBallToward(ball, bd.tx, bd.tz, 1.0)
end
local function danceRing(e: any, ball: any, bd: any)
	fx(bd.c, "ring", ball.x, ball.z, { Radius = 3.5, Color = BURN })
end
-- in at the boss, a slash, out to a flank, and in again, for as long as the form lasts
local function stepBladeDance(e: any, ball: any, bd: any, now: number)
	if ball.transformBehavior ~= "RicochetBladeDance" then
		ball.bladeDance = nil
		return
	end
	if ball.strike then
		bd.struck = true -- the first blow is the flight every skill ends with
		return
	end
	ball.steerAt = now + 0.2
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	if bd.out then
		if now >= bd.untilT or (ball.x - bd.tx) ^ 2 + (ball.z - bd.tz) ^ 2 <= 2.2 ^ 2 then
			bd.out = false
			danceRing(e, ball, bd)
		else
			aimBallToward(ball, bd.tx, bd.tz, 1.0)
			return
		end
	end
	local nx, nz = math.clamp(ball.x, bx - HALF.X, bx + HALF.X), math.clamp(ball.z, bz - HALF.Z, bz + HALF.Z)
	if bd.struck or (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
		bd.struck = false
		bd.slashes += 1
		bd.bounces = 0
		local s, z = bd.side, bz + HALF.Z + 1
		fx(bd.c, "cut", bx - s * 9, z + 2.5, { To = world(bd.c, bx + s * 9, z - 1), Width = 1.7, Color = Color3.fromHex("E6E6EA") })
		danceOut(e, ball, bd, bd.slashes % 2 == 0, nil) -- every other time by way of a block
	else
		aimBallToward(ball, bx, bz, 1.0)
	end
end

------------------------------------------------------------------ Phantom Brawlers: Star Cap Delinquent
function cast.PhantomRushPunches(c)
	-- Rush Punch: ต่อยรัว 8 หมัดใน 0.8 วิ ใส่บล็อกในรัศมี 8 (ดาเมจ 2) ไม่มีบล็อกต่อยบอสถ้าอยู่ในระยะ 20 (8*pow)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	for i = 1, 8 do
		later(c, (i - 1) * 0.1, function()
			local x, z = c.ball.x, c.ball.z
			local nb = nearestBlock(c.e, x, z)
			if nb and (nb.x - x) ^ 2 + (nb.z - z) ^ 2 <= 8 * 8 then
				fx(c, "rushPunch", nb.x, nb.z, { Radius = 3.2, Color = Color3.fromHex("55B3AC") })
				c.e:DamageBlock(nb, 2, c.pl, true)
			elseif (bx - x) ^ 2 + (bz - z) ^ 2 <= 20 * 20 then
				fx(c, "rushPunch", bx, bz + 4, { Radius = 4.2, Color = Color3.fromHex("55B3AC") })
				boss(c, 8 * c.pow)
			else
				fx(c, "rushPunch", x, z - 4, { Radius = 3.0, Color = Color3.fromHex("55B3AC") })
			end
		end)
	end
end

function cast.PiercingFingerShot(c)
	-- Piercing Finger Shot: เส้นตรงจากบอลถึงบอส กว้าง 1.8 ทะลุบล็อกดาเมจ 4 + บอส 85*pow
	local bx, bz = along(c, 1.0)
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 1.8, Color = Color3.fromHex("9ED9D3") })
	damageSegment(c.e, c.pl, c.x0, c.z0, bx, bz, 0.9, 4)
	boss(c, 85 * c.pow)
end

function cast.FrozenMoment(c)
	-- หยุดเวลา 3 วิ: บอสและโปรเจกไทล์หยุด บอลทุกลูกทะลุบล็อก (99) และชนบอสได้ทุก 0.3 วิ + ต่อยบอส 6 หมัด
	activateTimeStop(c, 3.0, "invert")
	c.e.powers._timeStopPierceUntil = max(c.e.powers._timeStopPierceUntil or 0, untilT(c, 3.0))
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	for i = 1, 6 do
		later(c, i * 0.38, function()
			fx(c, "rushPunch", bx + rng:NextNumber(-4, 4), bz + 4 + rng:NextNumber(-2, 2), { Radius = 5.0, Color = Color3.fromHex("2F8F8A") })
			ult(c, 1 / 6)
		end)
	end
end

------------------------------------------------------------------ Phantom Brawlers: Golden Night Lord
function cast.KnifeThrow(c)
	-- ขว้างมีด 5 เล่มเป็นพัด 50 องศา ปักบล็อกแรกที่โดน (ดาเมจ 2, หยุดไม่รับผลัก, Energy ไม่ให้พลังงานเพิ่ม)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local baseAng = math.atan2(bx - c.ball.x, -(bz - c.ball.z))
	local spread = math.rad(50)
	for i = 0, 4 do
		local ang = baseAng + (i - 2) * (spread / 4)
		local dx, dz = math.sin(ang), -math.cos(ang)
		local bestBlock, bestDist = nil, 70
		for _, b in c.e.blocks do
			if not b.destroyed then
				local rx, rz = b.x - c.ball.x, b.z - c.ball.z
				local proj = rx * dx + rz * dz
				if proj > 0 and proj < bestDist then
					local perpSq = (rx - dx * proj) ^ 2 + (rz - dz * proj) ^ 2
					if perpSq <= 2.6 * 2.6 then
						bestDist = proj
						bestBlock = b
					end
				end
			end
		end
		if bestBlock then
			fx(c, "knife", c.ball.x, c.ball.z, { To = world(c, bestBlock.x, bestBlock.z), Color = Color3.fromHex("C9CED6") })
			bestBlock.pinned = true
			tint(bestBlock, Color3.fromHex("C9CED6"))
			c.e:DamageBlock(bestBlock, 2, c.pl, true)
		else
			local tx, tz = c.ball.x + dx * 48, c.ball.z + dz * 48
			fx(c, "knife", c.ball.x, c.ball.z, { To = world(c, tx, tz), Color = Color3.fromHex("C9CED6") })
			local rbx, rbz = bx - c.ball.x, bz - c.ball.z
			local proj = rbx * dx + rbz * dz
			if proj > 0 and (rbx - dx * proj) ^ 2 + (rbz - dz * proj) ^ 2 <= (HALF.X + 4) ^ 2 then
				boss(c, 12 * c.pow)
			end
		end
	end
end

function cast.PhantomBarrage(c)
	-- Stopped-Time Road Roller ต่อยรัว 6 หมัดใส่บล็อกขวางทาง (ดาเมจ 3) + ปิดท้ายใส่บอส 70*pow
	local targets = some(c, 6)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	for i = 1, 6 do
		later(c, (i - 1) * 0.1, function()
			local b = targets[i]
			if b and not b.destroyed then
				fx(c, "rushPunch", b.x, b.z, { Radius = 3.8, Color = Color3.fromHex("7A66B4") })
				c.e:DamageBlock(b, 3, c.pl, true)
			else
				fx(c, "rushPunch", bx + rng:NextNumber(-5, 5), bz + 6, { Radius = 3.8, Color = Color3.fromHex("7A66B4") })
			end
		end)
	end
	later(c, 0.65, function()
		fx(c, "boom", bx, bz + 4, { Radius = 7, Color = Color3.fromHex("7A66B4") })
		boss(c, 70 * c.pow)
	end)
end

function cast.StoppedTimeRoadRoller(c)
	-- Stopped-Time Road Roller: หยุดเวลา 2.5 วิ โปรยมีด 12 เล่มลอยค้าง พอเวลาเดินต่อมีดพุ่งลง (ดาเมจ 4) + รถบดถนนใส่บอส
	activateTimeStop(c, 2.5, "gold")
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local knives: { { x: number, z: number } } = {}
	for i = 1, 12 do
		local kx = rng:NextNumber(-c.e.halfWidth + 5, c.e.halfWidth - 5)
		local kz = rng:NextNumber(bz + 10, GameConfig.PADDLE_Z - 14)
		table.insert(knives, { x = kx, z = kz })
		fx(c, "knife", kx, kz, { To = world(c, kx, kz - 6), Hold = 2.5, Color = Color3.fromHex("C9CED6") })
	end
	later(c, 2.5, function()
		for _, k in knives do
			local nb = nearestBlock(c.e, k.x, k.z)
			if nb then
				fx(c, "knife", k.x, k.z, { To = world(c, nb.x, nb.z), Color = Color3.fromHex("E8C24A") })
				c.e:DamageBlock(nb, 4, c.pl, true)
			end
		end
		fx(c, "roadroller", bx, bz + 2, { Color = Color3.fromHex("E8C24A") })
		ult(c)
	end)
end

------------------------------------------------------------------ helpers สำหรับชุดที่ 3 (CheckeredBlade / SleepyThunder / Proud Royal Prince / OrangeReaper / SnowMaiden / Shouting Anti-Magic Boy / WindProdigy)
local function clampArenaX(e: any, x: number, pad: number?): number
	local p = pad or 3.0
	return math.clamp(x, -e.halfWidth + p, e.halfWidth - p)
end
local function clampArenaZ(e: any, z: number, padTop: number?, padBot: number?): number
	return math.clamp(z, -e.halfDepth + (padTop or 4.0), GameConfig.PADDLE_Z - (padBot or 4.0))
end

-- ทำดาเมจบล็อกตามแนวเส้นตรง (ไม่ถูกจำกัดด้วย LANE เพื่อให้ความกว้างตรงตามสเปกเป๊ะ)
local function stripBlocks(c: C, ax: number, az: number, bx: number, bz: number, halfW: number, dmg: number, antiMagic: boolean?, onHit: ((any) -> ())?)
	local dx, dz = bx - ax, bz - az
	local lenSq = max(0.01, dx * dx + dz * dz)
	if antiMagic then
		c.e._antiMagicHit = true
	end
	for _, b in live(c) do
		local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / lenSq, 0, 1)
		local px, pz = ax + dx * k, az + dz * k
		local distSq = (b.x - px) ^ 2 + (b.z - pz) ^ 2
		local r = halfW + max(b.halfW, b.halfD) * 0.55
		if distSq <= r * r then
			if onHit then
				onHit(b)
			end
			c.e:DamageBlock(b, dmg, c.pl, true)
			if not c.e.running then
				break
			end
		end
	end
	if antiMagic then
		c.e._antiMagicHit = false
	end
end

-- ระเบิดลูกพลัง Big Bang บนบล็อก (Proud Royal Prince E) จุดชนวนต่อกันได้สูงสุด 3 ลูก
local function detonateEnergyMine(e: any, block: any, radius: number, depth: number?)
	local bb = block.bigBang
	if not bb then
		return
	end
	block.bigBang = nil
	if block.part and block.part.Parent and not block.brittleUntil and not block.pinned then
		block.part:SetAttribute("PowerTint", nil)
	end
	local c = bb.c
	local bx, bz = block.x, block.z
	fx(c, "boom", bx, bz, { Radius = radius, Color = Color3.fromHex("B06CFF") })
	local toChain = {}
	for _, other in ipairs(e.blocks) do
		if not other.destroyed then
			local dSq = (other.x - bx) ^ 2 + (other.z - bz) ^ 2
			if dSq <= radius * radius then
				if other ~= block and other.bigBang and (depth or 1) < 3 then
					table.insert(toChain, other)
				end
				e:DamageBlock(other, 3, bb.owner, true)
				if not e.running then
					return
				end
			end
		end
	end
	for _, chained in ipairs(toChain) do
		detonateEnergyMine(e, chained, 7, (depth or 1) + 1)
	end
end

------------------------------------------------------------------ Blade Corps: Checkered Scar Swordsman
function cast.RipplingWaterSlash(c)
	-- Q: บอลกลายเป็นคลื่นน้ำ 5 วิ เร็ว x1.15 ดาเมจ x1.2 บิดซ้ายขวาทุก 0.25 วิ รัศมีเฉี่ยว +2.0
	transform(c, 5, 1.15, 1.2)
	c.ball.transformRadius = 2.0
	c.ball.wavePath = {
		untilT = untilT(c, 5),
		nextFlip = c.e.clock:Now() + 0.25,
		side = 1,
		hitCd = {},
		c = c,
	}
	launch(c, "water", { Radius = 5.5, Color = Color3.fromHex("3FA9F5") })
end

function cast.SunfireCircleDance(c)
	-- E: 6 วิ บอลหลักชนบล็อกแล้วทิ้งวงไฟรัศมี 4.5 นาน 3 วิ (สูงสุด 4 วง) เผาทุก 0.5 วิ + บัฟบอลเพื่อน x1.25 2 วิ
	lasting(c, "sunfire", 6)
	fx(c, "firering", c.x0, c.z0, { Radius = 4.5, Duration = 0.8, Color = Color3.fromHex("FF7A2A") })
end

function cast.FigureEightFlameWyrm(c)
	-- R: มังกรไฟพาบอลบินเป็นเลข 8 ขึ้นหาบอส 4.5 วิ ทะลุบล็อก เร็ว x1.3 ดาเมจ x1.6
	-- ทุกครึ่งรอบทำดาเมจ 2 รัศมี 6 · บอสได้ BossDamage เต็มครั้งแรก +15% ทุกครึ่งรอบ (รวมไม่เกิน 145%)
	transform(c, 4.5, 1.3, 1.6)
	c.ball.piercing = true
	c.ball.figure8 = {
		untilT = untilT(c, 4.5),
		startT = c.e.clock:Now(),
		startX = c.ball.x,
		startZ = c.ball.z,
		halfLoops = 0,
		bossHitFirst = false,
		bossBonusPct = 0,
		c = c,
	}
	fx(c, "firedragon", c.x0, c.z0, { Radius = 7, Color = Color3.fromHex("FFC04A") })
end

------------------------------------------------------------------ Blade Corps: Sleepy Thunder Blade
function cast.LightningLineDash(c)
	-- Q: พุ่งเส้นตรงขึ้นหาบอสระยะ 22 studs (หรือถึงบอส) กว้าง 3 ทะลุทำลายทันที (99) บอส 60*pow แล้วเด้งกลับลง
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + 1.5
	local ax, az = c.ball.x, c.ball.z
	local dx, dz = bx - ax, bz - az
	local dist = max(0.01, sqrt(dx * dx + dz * dz))
	local step = min(22, dist)
	local ex = clampArenaX(c.e, ax + dx / dist * step, c.ball.radius + 1)
	local ez = clampArenaZ(c.e, az + dz / dist * step, c.ball.radius + 2, 4)
	fx(c, "thunderdash", ax, az, { To = world(c, ex, ez), Width = 3, Color = Color3.fromHex("FFE45C") })
	stripBlocks(c, ax, az, ex, ez, 1.5, 99)
	if dist <= 24 then
		boss(c, 60 * c.pow)
	end
	c.ball.x, c.ball.z = ex, ez -- where his cutscene leaves him; from here he goes on at the boss
	aimBallToward(c.ball, bx, bz, 1.0)
	launch(c, "thunderdash", { To = world(c, bx, bz), Width = 3, Color = Color3.fromHex("FFE45C") })
end

function cast.SixfoldLightningDash(c)
	-- E: พุ่งตรง 6 ครั้ง ห่างกัน 0.18 วิ ยาว 14 studs เล็งไปทางบล็อกหนาแน่นสุดในกรวย 60° ข้างหน้า
	-- ลูกจริงเริ่มพุ่งตอนคัตซีนปล่อย (คัตซีนจบที่จุดเดิมของบอล) ครบแล้วค่อยพุ่งชนบอส
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + 1.5
	local free: C = table.clone(c)
	free.cast = 0 -- play time only
	holdStrike(c, RELEASE + 6 * 0.18)
	for i = 1, 6 do
		later(free, RELEASE + (i - 1) * 0.18, function()
			local ball = c.ball
			if not ball or not ball.part or not ball.part.Parent then
				return
			end
			local ax, az = ball.x, ball.z
			local toBossX, toBossZ = bx - ax, bz - az
			if toBossX ^ 2 + toBossZ ^ 2 < 9 * 9 then -- already there: cross in front of him, to and fro
				toBossX, toBossZ = i % 2 == 0 and 14 or -14, 5
			end
			local baseAngle = math.atan2(toBossZ, toBossX)
			-- หาทิศทางที่มีบล็อกหนาแน่นสุดในกรวย 60° (±30°)
			local bestAngle, bestCount = baseAngle, 0
			for a = -30, 30, 12 do
				local ang = baseAngle + math.rad(a)
				local dirX, dirZ = math.cos(ang), math.sin(ang)
				local cnt = 0
				for _, b in live(c) do
					local relX, relZ = b.x - ax, b.z - az
					local proj = relX * dirX + relZ * dirZ
					if proj > 0 and proj <= 16 then
						local perp = abs(relX * (-dirZ) + relZ * dirX)
						if perp <= 3.2 then
							cnt += 1
						end
					end
				end
				if cnt > bestCount then
					bestCount = cnt
					bestAngle = ang
				end
			end
			local ex = clampArenaX(c.e, ax + math.cos(bestAngle) * 14, ball.radius + 1)
			local ez = clampArenaZ(c.e, az + math.sin(bestAngle) * 14, ball.radius + 2, 4)
			fx(c, "thunderdash", ax, az, { To = world(c, ex, ez), Width = 2.6, Launch = true, Color = Color3.fromHex("FFD23A") })
			stripBlocks(c, ax, az, ex, ez, 1.4, 99)
			-- ตรวจว่าเส้นทางผ่านบอสไหม
			local segDx, segDz = ex - ax, ez - az
			local segLen = max(0.01, segDx * segDx + segDz * segDz)
			local k = math.clamp(((bx - ax) * segDx + (bz - az) * segDz) / segLen, 0, 1)
			if ((bx - ax - segDx * k) ^ 2 + (bz - az - segDz * k) ^ 2) <= (HALF.X + 3) ^ 2 then
				boss(c, 12 * c.pow)
			end
			ball.x, ball.z = ex, ez
		end)
	end
end

function cast.ThunderWyrmZigzag(c)
	-- R: มังกรสายฟ้า 3.5 วิ วิ่งขึ้นลงเป็นเส้นตรง ทะลุทุกบล็อก ความเร็ว x1.8
	-- บอสได้ BossDamage สูงสุด 3 ครั้ง (ครั้งที่ 1 เต็ม 100%, ครั้งที่ 2 และ 3 อย่างละ 35%)
	transform(c, 3.5, 1.8, 1.5)
	c.ball.piercing = true
	c.ball.vx = 0
	c.ball.vz = -abs(max(c.ball.speed, 24) * 1.8)
	c.ball.thunderVertical = {
		untilT = untilT(c, 3.5),
		bossHits = 0,
		nextBossHit = 0,
		c = c,
	}
	launch(c, "thunderdash", { To = world(c, along(c, 1)), Width = 4.5, Color = Color3.fromHex("F29A1F") })
end

------------------------------------------------------------------ Orb Seekers: Proud Royal Prince
function cast.VioletCrossBeam(c)
	-- Q: ลำแสงม่วง 2 เส้นเฉียงซ้ายขวาไขว้กันที่กลางทาง (50%) กว้าง 2.5 ดาเมจ 3 · จุดไขว้ระเบิดรัศมี 6 ดาเมจ 3 · บอส 55*pow
	local mx, mz = along(c, 0.5)
	local bx, bz = along(c, 1.0)
	local leftX, rightX = clampArenaX(c.e, c.x0 - 8, 2), clampArenaX(c.e, c.x0 + 8, 2)
	fx(c, "beam", leftX, c.z0, { To = world(c, mx, mz), Width = 2.5, Color = Color3.fromHex("9B4DFF") })
	fx(c, "beam", rightX, c.z0, { To = world(c, mx, mz), Width = 2.5, Color = Color3.fromHex("9B4DFF") })
	stripBlocks(c, leftX, c.z0, mx, mz, 1.25, 3)
	stripBlocks(c, rightX, c.z0, mx, mz, 1.25, 3)
	later(c, 0.12, function()
		fx(c, "beam", mx, mz, { To = world(c, bx, bz), Width = 3.2, Color = Color3.fromHex("9B4DFF") })
		fx(c, "boom", mx, mz, { Radius = 6, Color = Color3.fromHex("9B4DFF") })
		circle(c, mx, mz, 6, 3)
		boss(c, 55 * c.pow)
	end)
end

function cast.PlantedEnergyMine(c)
	-- E: ลูกพลังม่วง 3 ลูกติดบล็อกใกล้ทางไปบอสที่สุด นาน 8 วิ ชนแล้วระเบิดรัศมี 7 ดาเมจ 3 ต่อกันได้ (หมดเวลา 8 วิ ระเบิดรัศมี 5)
	local targets = some(c, 3)
	for _, b in ipairs(targets) do
		b.bigBang = {
			untilT = untilT(c, 8),
			owner = c.pl,
			c = c,
		}
		tint(b, Color3.fromHex("B06CFF"))
		fx(c, "bigbang", b.x, b.z, { Duration = 8, Color = Color3.fromHex("B06CFF") })
	end
end

function cast.GoldenWideBeam(c)
	-- R: ลำแสงทองกว้าง 14 (ครึ่งกว้าง 7) จากบอลตรงขึ้นหาบอส บล็อกในลำแสงแตกหมด (99) บอสได้ BossDamage เต็ม
	local bx, bz = c.x0, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 14, Color = Color3.fromHex("FFD23A") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 7.0, 99)
	ult(c)
end

------------------------------------------------------------------ Soul Wardens: Orange Spike Soul Reaper
function cast.CrescentMoonWave(c)
	-- Q: คลื่นเสี้ยวจันทร์เส้นตรงจากบอลหาบอส กว้าง 5 (ครึ่งกว้าง 2.5) ดาเมจ 3 · บอส 65*pow
	local bx, bz = along(c, 1.0)
	fx(c, "crescent", c.x0, c.z0, { To = world(c, bx, bz), Width = 5, Color = Color3.fromHex("56C8FF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.5, 3)
	boss(c, 65 * c.pow)
end

function cast.TripleBlinkDash(c)
	-- E: บอลวาร์ปไปข้างหน้าตามทิศเดิม 3 ครั้ง ห่างกัน 0.25 วิ ครั้งละ 9 studs ทะลุบล็อกระหว่างทาง (ดาเมจ 3) ทิศไม่เปลี่ยน
	-- "ข้างหน้า" = ขึ้นหาบอสเสมอ และเริ่มตอนคัตซีนปล่อย (คัตซีนจบที่จุดเดิมของบอล) ครบแล้วค่อยพุ่งชนบอส
	local free: C = table.clone(c)
	free.cast = 0 -- play time only
	faceUp(c.ball)
	holdStrike(c, RELEASE + 3 * 0.25)
	for i = 1, 3 do
		later(free, RELEASE + (i - 1) * 0.25, function()
			local ball = c.ball
			if not ball or not ball.part or not ball.part.Parent then
				return
			end
			local ax, az = ball.x, ball.z
			local mag = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
			local dx, dz = 0, -1
			if mag > 0.01 then
				dx, dz = ball.vx / mag, ball.vz / mag
			end
			local ex = clampArenaX(c.e, ax + dx * 9, ball.radius + 1)
			local ez = clampArenaZ(c.e, az + dz * 9, ball.radius + 2, 4)
			-- กันวาร์ปเข้าไปในตัวบอส
			local bossX, bossZ = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
			if abs(ex - bossX) < HALF.X + ball.radius and ez < bossZ + HALF.Z + ball.radius then
				ez = bossZ + HALF.Z + ball.radius + 1.0
			end
			fx(c, "tripleBlink", ax, az, { To = world(c, ex, ez), Launch = true, Color = Color3.fromHex("E8E8EE") })
			stripBlocks(c, ax, az, ex, ez, ball.radius + 0.8, 3)
			ball.x, ball.z = ex, ez
		end)
	end
end

function cast.BlackMoonEclipseSlash(c)
	-- R: คลื่นจันทร์เสี้ยวดำแดงยักษ์ ผ่าถนนจากบอลถึงบอส กว้าง 9 (ครึ่งกว้าง 4.5) บล็อกในแนวแตกหมด (99) · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	fx(c, "crescent", c.x0, c.z0, { To = world(c, bx, bz), Width = 9, Giant = true, Color = Color3.fromHex("1B2A6B") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 4.5, 99)
	ult(c)
end

------------------------------------------------------------------ Soul Wardens: Snow Dance Soul Maiden
function cast.FrostRingDance(c)
	-- Q: วงน้ำแข็งรัศมี 9 ที่จุดบอล บล็อกเปราะ 6 วิ (รับดาเมจ x1.5) และโดน 1 ทันที
	local dur = untilT(c, 6)
	fx(c, "icering", c.x0, c.z0, { Radius = 9, Color = Color3.fromHex("DDF4FF") })
	for _, b in live(c) do
		if (b.x - c.x0) ^ 2 + (b.z - c.z0) ^ 2 <= 81 then
			b.brittleUntil = dur
			tint(b, Color3.fromHex("DDF4FF"))
			c.e:DamageBlock(b, 1, c.pl, true)
			if not c.e.running then
				break
			end
		end
	end
end

function cast.GlacierWaveDance(c)
	-- E: คลื่นน้ำแข็งเส้นตรงจากบอลหาบอส กว้าง 4 (ครึ่งกว้าง 2) บล็อกเปราะ 6 วิ และโดน 2 · บอส 50*pow
	local bx, bz = along(c, 1.0)
	local dur = untilT(c, 6)
	fx(c, "icewave", c.x0, c.z0, { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("C4ECFF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.0, 2, false, function(b)
		b.brittleUntil = dur
		tint(b, Color3.fromHex("DDF4FF"))
	end)
	boss(c, 50 * c.pow)
end

function cast.AbsoluteZeroField(c)
	-- R: ทั้งสนามเป็นน้ำแข็ง บล็อกที่เปราะอยู่แล้วแตกทันที (99) ที่เหลือเปราะ 8 วิ และโดน 3 · บอสได้ BossDamage เต็ม
	local now = c.e.clock:Now()
	local dur = untilT(c, 8)
	fx(c, "icefield", 0, 0, { Radius = 36, Color = Color3.fromHex("EEF9FF") })
	for _, b in live(c) do
		local wasBrittle = b.brittleUntil ~= nil and now < b.brittleUntil
		b.brittleUntil = dur
		tint(b, Color3.fromHex("EEF9FF"))
		c.e:DamageBlock(b, wasBrittle and 99 or 3, c.pl, true)
		if not c.e.running then
			break
		end
	end
	ult(c)
end

------------------------------------------------------------------ Grimoire Knights: Shouting Anti-Magic Boy
function cast.ArmorBreakingBlackBlade(c)
	-- Q: แปลงบอลเป็นดาบดำ 5 วิ ทำลาย Armored ทันที · ดาเมจต่อโล่รูน Verdan x2 · ดาเมจทั่วไป x1.2
	transform(c, 5, 1.15, 1.2)
	c.ball.antiMagicUntil = untilT(c, 5)
	launch(c, "antimagic", { Radius = 6, Color = Color3.fromHex("8E1B1B") })
end

function cast.ReturnStrikeBlackBlade(c)
	-- E: 5 วิ สะท้อนการโจมตีของบอสที่ผ่านใกล้บอลหลักในรัศมี 8 กลับไปหาบอส (45*pow สูงสุด 3 ลูก)
	lasting(c, "antireflect", 5, { left = 3, ball = c.ball })
	fx(c, "antimagic", c.x0, c.z0, { Radius = 8, Ring = true, Color = Color3.fromHex("8E1B1B") })
end

function cast.GiantBlackBladeCharge(c)
	-- R: ดาบดำยักษ์พุ่งตรงหาบอส กว้าง 6 (ครึ่งกว้าง 3) ทะลุทุกบล็อก ลบเกราะ Armored และลดโล่รูน 50% ของ HP ที่เหลือ · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	fx(c, "antimagic", c.x0, c.z0, { To = world(c, bx, bz), Width = 6, Giant = true, Color = Color3.fromHex("3A0F12") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 3.0, 99, true)
	if c.e.bossAI and c.e.bossAI.shield and c.e.bossAI.Absorb then
		local cutHP = math.ceil(c.e.bossAI.shield.HP * 0.5)
		if cutHP > 0 then
			c.e.bossAI:Absorb(cutHP)
		end
	end
	ult(c)
end

------------------------------------------------------------------ Grimoire Knights: Wind Spirit Prodigy
function cast.ToweringTornado(c)
	-- Q: บอลโค้งเป็นวงรอบจุด 8 studs ข้างหน้า 1 รอบ (1.2 วิ) ชนบล็อกรอบวง แล้วเหวี่ยงขึ้นหาบอสเร็ว x1.4
	local ball = c.ball
	faceUp(ball)
	holdStrike(c, 1.2) -- once round first, then the loop throws it at the boss
	local mag = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local dx, dz = 0, -1
	if mag > 0.01 then
		dx, dz = ball.vx / mag, ball.vz / mag
	end
	local cx = clampArenaX(c.e, ball.x + dx * 8, 9)
	local cz = clampArenaZ(c.e, ball.z + dz * 8, 10, 10)
	ball.orbitLoop = {
		cx = cx,
		cz = cz,
		r = 8,
		startAngle = math.atan2(ball.z - cz, ball.x - cx),
		elapsed = 0,
		dur = 1.2,
		hitCd = {},
		c = c,
	}
	fx(c, "windloop", cx, cz, { Radius = 8, Duration = 1.2, Color = Color3.fromHex("DFF5E1") })
end

function cast.TailwindRescue(c)
	-- E: 20 วิ ครั้งแรกที่บอลหลักของผู้ร่ายหรือเพื่อนหลุดหลังแป้น (Z >= 37) ภูตลมจะพัดกลับขึ้นหาบอส (1 ครั้งต่อการร่าย)
	c.e.powers._sylphSaves = c.e.powers._sylphSaves or {}
	table.insert(c.e.powers._sylphSaves, {
		untilT = untilT(c, 20),
		used = false,
		c = c,
	})
	fx(c, "tailwind", 0, 37.5, { Radius = c.e.halfWidth, Duration = 20, Color = Color3.fromHex("A8E0B0") })
end

function cast.GaleArrowDive(c)
	-- R: ยิงธนูลมเส้นตรงจากบอลหาบอส กว้าง 4 (ครึ่งกว้าง 2) ทะลุบล็อก · บอลตามไป 4 วิ ทะลุบล็อก เร็ว x1.5 · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	launch(c, "windarrow", { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("7FBF8A") }) -- the ball rides behind it
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.0, 3)
	ult(c)
	if c.e.running then
		transform(c, 4.0, 1.5, 1.3)
		c.ball.piercing = true
		aimBallToward(c.ball, bx, bz, 1.5)
	end
end

------------------------------------------------------------------ Curse Wardens: Haunted Ring Swordsman (premium)
-- Q copies one Q or E of any other hero, E lays a domain of spectral swords that each hold such a copy,
-- R is the guardian spirit's beam. The pool is read from the roster, so a new hero joins it on its own.
local COPY_WINDUP, SWORD_WINDUP = 0.35, 0.18 -- the overlay, then the copied technique
local COPY_GAP, COPY_QUEUE = 0.6, 3 -- casts out of swords: seconds between two, and how many may wait
local DOMAIN_TIME, DOMAIN_FIRST, DOMAIN_CAP, DOMAIN_EXTRA, DOMAIN_MAX = 20, 6, 8, 2, 12
local DOMAIN_X, DOMAIN_Z, DOMAIN_R = 0, -4, 28
local SWORD_REACH = 1.6
local CURSE = Color3.fromHex("8A5BD6")
local AREA_SKILLS: { [string]: boolean } = { PiercingZone = true } -- opens a zone of its own: never out of a sword (or set Area = true in Roster)
local broken: { [string]: boolean } = {} -- a technique that has thrown an error is not copied again
local sourceOf: { [string]: any } = {} -- technique -> the hero it is copied from
local copyPool: { any }?, swordPool: { any }? = nil, nil

local function copyPools(): ({ any }, { any })
	if not copyPool or not swordPool then
		local all, plain = {}, {}
		for _, h in GameConfig.Heroes do
			if h.Skills.Q and h.Skills.Q.Id ~= "MimicCopy" then
				for _, key in { "Q", "E" } do
					local sk = h.Skills[key]
					if sk and type(cast[sk.Id]) == "function" then
						table.insert(all, sk)
						sourceOf[sk.Id] = h
						if not AREA_SKILLS[sk.Id] and not sk.Area then
							table.insert(plain, sk)
						end
					end
				end
			end
		end
		copyPool, swordPool = all, plain
	end
	return copyPool :: { any }, swordPool :: { any }
end
HeroPowers.CopyPools = copyPools

-- one per player: the last copy, and the copies the swords still owe them
local function mimicOf(e: any, pl: Player): any
	local q = e.powers.mimicQueue
	if not q then
		q = { untilT = 0, of = {} }
		e.powers.mimicQueue = q
	end
	local s = q.of[pl]
	if not s then
		s = { last = nil, pending = 0, nextAt = 0, dropAt = 0, pow = 1 }
		q.of[pl] = s
	end
	return s
end
local function mainBall(e: any, pl: Player): any
	for _, b in e.balls do
		if not b.isClone and b.owner == pl and b.part and b.part.Parent then
			return b
		end
	end
	return nil
end
local function pickCopy(s: any, pool: { any }): any
	local choices = {}
	for _, sk in pool do
		if sk.Id ~= s.last and not broken[sk.Id] then
			table.insert(choices, sk)
		end
	end
	local sk = choices[rng:NextInteger(1, #choices)]
	s.last = sk.Id
	return sk
end
-- shows what is coming, then runs it on the caster's own ball. `after` follows the technique
local function copyCast(c: any, pool: { any }, wait: number, after: (() -> ())?)
	local s = mimicOf(c.e, c.pl)
	local sk = table.clone(pickCopy(s, pool))
	sk.Power, sk.BossDamage, sk.Mimic = c.pow, sk.BossDamage or 0, true
	fx(c, "copycast", c.ball.x, c.ball.z, { SkillId = sk.Id, SkillKey = sk.Key, Name = sk.Name, Kanji = sk.Kanji, SkillColor = sk.Color, Sword = c.sword, UserId = c.pl.UserId, Color = CURSE })
	later(c, wait, function()
		local ball = c.ball
		if not ball.part or not ball.part.Parent then
			return
		end
		local e = c.e
		if c.sword and (e.clock:IsFrozen() or ball.strike or ball.heldUntil) then -- something else began meanwhile: back in the line
			s.pending = min(COPY_QUEUE, s.pending + 1)
			s.nextAt = max(s.nextAt, e.clock:Now() + 0.1)
			return
		end
		s.nextAt = max(s.nextAt, e.clock:Now() + COPY_GAP - (c.sword and wait or 0))
		ball.wire, ball.orbitLoop = nil, nil -- the last copy lets go of the ball
		-- the whole technique as its own hero does it: scene, title, effects, landing and flight at the boss
		if e.PlayCopied and e:PlayCopied(c.pl, sk, sourceOf[sk.Id], ball) then
			ball.strikeHold = nil
			return
		end
		-- a team raid has no scenes for Q and E, whoever casts them
		ball.strikeHold = nil -- the copy is here; it may set a hold of its own
		local ax, az = HeroPowers.Aim(c.e)
		local ok, err = pcall(cast[sk.Id], {
			e = c.e, pl = c.pl, sk = sk, color = sk.Color, x = ax, z = az, x0 = ball.x, z0 = ball.z,
			ball = ball, pow = c.pow, cast = c.cast, mimic = true,
		} :: any)
		if not ok then
			broken[sk.Id] = true
			warn("[Mimic] " .. sk.Id .. ": " .. tostring(err))
		end
		if after and c.e.running then
			after()
		end
	end)
end

function cast.MimicCopy(c)
	-- the strike waits for the copy, just as it follows every other technique
	c.ball.strikeHold = c.e.clock:Now() + max(0, COPY_WINDUP - c.e.clock.frozen) + 0.05
	copyCast(c, (copyPools()), COPY_WINDUP, function()
		c.ball.strike = nil -- not EndStrike: the copy may have set a hold or a way point for this flight
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
	end)
end

------------------------------------------------------------------ E: the sword domain
local function domainCap(e: any, d: any): number
	local n = 0
	for pl in d.casters do
		if not e.playerStates or e.playerStates[pl] then
			n += 1
		end
	end
	return min(DOMAIN_MAX, DOMAIN_CAP + DOMAIN_EXTRA * max(0, n - 1))
end
-- an open spot among the blocks, clear of the other swords and of the balls
local function swordSpot(e: any, d: any): (number, number)
	local x, z = 0, 0
	for try = 1, 60 do
		x = rng:NextNumber(-e.halfWidth + 6, e.halfWidth - 6)
		z = try <= 45 and rng:NextNumber(-22, 12) or rng:NextNumber(4, 18)
		local free = true
		for _, b in e.blocks do
			if not b.destroyed and abs(b.x - x) < b.halfW + 1 and abs(b.z - z) < b.halfD + 1 then
				free = false
				break
			end
		end
		for _, s in d.swords do
			free = free and (s.x - x) ^ 2 + (s.z - z) ^ 2 >= 6.5 ^ 2
		end
		for _, b in e.balls do
			free = free and (b.x - x) ^ 2 + (b.z - z) ^ 2 >= 7 ^ 2
		end
		if free then
			break
		end
	end
	return x, z
end
local function dropSwords(c: C, d: any, n: number): { any }
	local shown = {}
	for _ = 1, n do
		local x, z = swordSpot(c.e, d)
		d.nextId += 1
		table.insert(d.swords, { id = d.nextId, x = x, z = z, readyAt = c.e.clock:Now() + 0.4 })
		table.insert(shown, { Id = d.nextId, At = world(c, x, z) })
	end
	return shown
end
function cast.SwordDomain(c)
	local e = c.e
	local d = e.powers.swordDomain
	local op = "refresh"
	if not d or e.clock:Now() >= d.untilT then
		op = "open"
		d = { swords = {}, casters = {}, nextId = 0 }
		e.powers.swordDomain = d
	end
	-- one domain for everybody: a second caster joins it, a recast winds it up again
	d.c, d.casters[c.pl], d.untilT = c, c, untilT(c, DOMAIN_TIME)
	local want = op == "open" and DOMAIN_FIRST or domainCap(e, d)
	local fresh = dropSwords(c, d, max(0, want - #d.swords))
	fx(c, "sworddomain", DOMAIN_X, DOMAIN_Z, { Op = op, Radius = DOMAIN_R, Duration = DOMAIN_TIME, Swords = fresh, Alive = #d.swords })
end

-- the player's power on this hero, or nil if they play somebody else
local function hauntedPow(e: any, d: any, pl: Player): number?
	if d.casters[pl] then
		return d.casters[pl].pow
	end
	local st = e.playerStates and e.playerStates[pl]
	local sk = st and st.hero and st.hero.Skills.E
	return sk and sk.Id == "SwordDomain" and sk.Power or nil
end
local function stepDomain(e: any, now: number)
	local d = e.powers.swordDomain
	if d and now >= d.untilT then
		e.powers.swordDomain = nil
		fx(d.c, "sworddomain", DOMAIN_X, DOMAIN_Z, { Op = "close" })
	elseif d then
		for _, ball in e.balls do
			local pow = ball.owner and hauntedPow(e, d, ball.owner)
			if pow then
				for i = #d.swords, 1, -1 do
					local s = d.swords[i]
					if now >= s.readyAt and (s.x - ball.x) ^ 2 + (s.z - ball.z) ^ 2 <= (ball.radius + SWORD_REACH) ^ 2 then
						table.remove(d.swords, i)
						local m = mimicOf(e, ball.owner)
						local full = m.pending >= COPY_QUEUE -- the sword still breaks, it just owes nothing
						if not full then
							m.pending += 1
							m.pow = pow
						end
						m.dropAt = now + 6
						fx(d.c, "swordbreak", s.x, s.z, { Id = s.id, Full = full, Pending = m.pending, Alive = #d.swords })
					end
				end
			end
		end
	end
	local q = e.powers.mimicQueue
	if not q then
		return
	end
	for pl, m in q.of do
		if m.pending > 0 and now >= m.nextAt then
			local ball = mainBall(e, pl)
			if ball and not ball.strike and not ball.heldUntil then
				m.pending -= 1
				m.nextAt = now + COPY_GAP
				local _, plain = copyPools()
				copyCast({ e = e, pl = pl, color = CURSE, ball = ball, pow = m.pow, cast = 0, sword = true }, plain, SWORD_WINDUP)
			elseif not ball and now >= m.dropAt then
				m.pending = 0
			end
		end
	end
end

------------------------------------------------------------------ R: the ring vow
function cast.GuardianSpiritRampage(c)
	-- a beam 12 wide from the ball to the boss; then the spirit stays 4 s and slaps every 0.8 s
	local tx, tz = along(c, 1)
	fx(c, "cursebeam", c.x0, c.z0, { To = world(c, tx, tz), Width = 12 })
	stripBlocks(c, c.x0, c.z0, tx, tz, 6, 99)
	later(c, 0.5, function()
		ult(c)
	end)
	local stay: C = table.clone(c)
	stay.cast = 0 -- counts play time only: it starts when the scene lets go
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local side = c.x0 >= 0 and 1 or -1
	later(stay, 0.02, function()
		fx(stay, "guardian", bx + side * 14, bz + 7, { Duration = 4.3, UserId = c.pl.UserId })
	end)
	for i = 1, 5 do
		later(stay, i * 0.8, function()
			local nb = nearestBlock(c.e, bx, bz)
			fx(stay, "guardslap", nb and nb.x or bx, nb and nb.z or bz + 5, { UserId = c.pl.UserId })
			local far = not nb or (nb.x - bx) ^ 2 + (nb.z - bz) ^ 2 > 12 * 12
			if nb then
				c.e:DamageBlock(nb, 2, c.pl, true)
			end
			if far then
				boss(stay, 10 * c.pow)
			end
		end)
	end
end

------------------------------------------------------------------ engine hooks
HeroPowers.Cast = cast

function HeroPowers.Land(e: any, player: Player, skill: any, color: Color3, aimX: number, aimZ: number, ball: any, castId: number)
	-- When cast right next to the boss, anchor z0 at mid-street (matching cutscene stand()) so beams/waves sweep the blocks & boss cleanly
	local castZ0 = max(ball.z, 4)
	local c: any = { e = e, pl = player, sk = table.clone(skill), color = color, x = aimX, z = aimZ, x0 = ball.x, z0 = castZ0, ball = ball, pow = skill.Power, cast = castId, mimic = skill.Mimic }
	if skill.Mimic then
		local ok, err = pcall(cast[skill.Id], c)
		if not ok then
			broken[skill.Id] = true
			warn("[Mimic] " .. skill.Id .. ": " .. tostring(err))
		end
		return
	end
	cast[skill.Id](c)
end

------------------------------------------------------------------ the strike
-- Every skill ends the same way: from wherever the ball is, it flies straight at the boss. Nothing on the
-- street can stop it or turn it away - what stands in the lane breaks - and it only bounces once it has hit.
local STRIKE_SPEED = 62

-- Where area skills go off: on the street right in front of the boss (arena coordinates).
function HeroPowers.Aim(e: any): (number, number)
	return BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z + HALF.Z + 5
end

function HeroPowers.BeginStrike(e: any, ball: any, player: Player, skill: any, color: Color3)
	ball.strike = {
		player = player, color = color, skill = skill.Id,
		damage = 40 * (skill.Power or 1),
		from = max(e.clock:Now(), ball.strikeHold or 0),
	}
	local via = ball.strikeVia
	ball.strikeVia = nil
	if via and e.clock:Now() - via.at < 0.1 then -- set by this very cast, see flyVia
		ball.strike.via = via
	end
	if ball.transformUntil and ball.transformUntil > 0 then
		ball.transformUntil += 1 -- the flight does not eat into a lasting form
	end
	ball.part:SetAttribute("StrikeColor", color)
	ball.part:SetAttribute("Strike", true)
end

function HeroPowers.EndStrike(ball: any)
	ball.strike, ball.strikeVia, ball.strikeHold = nil, nil, nil
	if ball.part then
		ball.part:SetAttribute("Strike", nil)
	end
end

-- Moves a striking ball. Returns true while it owns the ball's movement this frame.
function HeroPowers.StepStrike(e: any, ball: any, now: number, dt: number): boolean
	local s = ball.strike
	if not s then
		return false
	end
	if now < s.from then
		return true -- hangs in place until the cutscene lets go
	end
	if not s.launched then
		s.launched = true
		emit(e, "SkillLaunch", { BallId = ball.id, Color = s.color, Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z), To = s.via and Vector3.new(e.arenaOrigin.X + s.via.x, BOSS.Y, e.arenaOrigin.Z + s.via.z) or BOSS })
	end
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	local dist = STRIKE_SPEED * dt
	local n = max(1, math.ceil(dist / 1.3))
	for _ = 1, n do
		local via = s.via
		if via and (via.x - ball.x) ^ 2 + (via.z - ball.z) ^ 2 <= 1.5 ^ 2 then
			s.via = nil
			if via.arrive then
				via.arrive()
			end
			via = nil
		end
		local dx, dz = (via and via.x or bx) - ball.x, (via and via.z or bz) - ball.z
		local d = max(0.01, sqrt(dx * dx + dz * dz))
		ball.vx, ball.vz = dx / d * STRIKE_SPEED, dz / d * STRIKE_SPEED
		ball.x += dx / d * dist / n
		ball.z += dz / d * dist / n
		for _, b in e.blocks do
			if not b.destroyed then
				local nx, nz = math.clamp(ball.x, b.x - b.halfW, b.x + b.halfW), math.clamp(ball.z, b.z - b.halfD, b.z + b.halfD)
				if (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
					e:DamageBlock(b, 99, s.player, false)
					if not e.running then
						return true
					end
				end
			end
		end
		local nx, nz = math.clamp(ball.x, bx - HALF.X, bx + HALF.X), math.clamp(ball.z, bz - HALF.Z, bz + HALF.Z)
		if (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
			HeroPowers.EndStrike(ball)
			local out = nx > bx and 1 or -1
			ball.z = max(ball.z, bz + HALF.Z + ball.radius + 0.1)
			ball.x = math.clamp(ball.x, -e.halfWidth + ball.radius, e.halfWidth - ball.radius)
			ball.vx, ball.vz = out * rng:NextNumber(0.25, 0.6) * ball.speed, 0.85 * ball.speed
			ball.steerAt, ball.lastBossHitAt = now + 0.4, now
			local at = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y + 5, e.arenaOrigin.Z + bz + HALF.Z)
			emit(e, "SkillStrike", { BallId = ball.id, Color = s.color, Position = at })
			e.callbacks.onBossDamaged(floor(s.damage * max(1, ball.transformDamageMult or 1) * fusionMult(e) + 0.5), s.player, at)
			return true
		end
	end
	return true
end

local function active(e: any, key: string, player: Player?): any
	local s = player and e.powers[key .. player.UserId]
	return s and e.clock:Now() < s.untilT and s or nil
end

-- คืนข้อมูลโดมผ่าตัดที่ครอบจุดของบอลอยู่ (ทำงานให้บอลของทุกคนในทีม!)
function HeroPowers.GetSurgeonDome(e: any, ball: any): any?
	if not e or not e.powers or not e.clock then
		return nil
	end
	local now = e.clock:Now()
	for k, s in pairs(e.powers) do
		if type(k) == "string" and string.sub(k, 1, 10) == "piercezone" and type(s) == "table" and now < (s.untilT or 0) then
			if (ball.x - s.x) ^ 2 + (ball.z - s.z) ^ 2 <= s.r * s.r then
				return s
			end
		end
	end
	return nil
end

-- ตรวจว่าบอลอยู่ในโดมผ่าตัดของ SpottedSurgeon (E/R) หรือไม่ (รองรับทั้งทีม)
function HeroPowers.InRoom(e: any, ball: any): boolean
	return HeroPowers.GetSurgeonDome(e, ball) ~= nil
end

-- ตัวคูณดาเมจที่บอสได้รับจากดีบัฟสกิล (SpottedSurgeon R: เครื่องหมายผ่าตัด +20% นาน 6 วิ)
function HeroPowers.GetBossVulnMult(e: any): number
	if e and e.powers and e.powers._surgicalMarkUntil and e.clock and e.clock:Now() < e.powers._surgicalMarkUntil then
		return 1.20
	end
	return 1.0
end

-- ตรวจการสะท้อนการโจมตีของบอสด้วยดาบล่าปีศาจ (Shouting Anti-Magic Boy E) รัศมี 8 จากบอลหลัก
function HeroPowers.CheckReflect(e: any, x: number, z: number): (boolean, number, Player?)
	local now = e.clock:Now()
	for k, s in pairs(e.powers) do
		if type(k) == "string" and string.sub(k, 1, 11) == "antireflect" and type(s) == "table" then
			if now < s.untilT and s.left > 0 and s.ball and s.ball.part and s.ball.part.Parent then
				local dx, dz = s.ball.x - x, s.ball.z - z
				if (dx * dx + dz * dz) <= 64 then
					s.left -= 1
					local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
					fx(s.c, "antimagic", x, z, { To = world(s.c, bx, bz), Width = 3.5, Color = Color3.fromHex("8E1B1B") })
					return true, floor(45 * s.c.pow + 0.5), s.c.pl
				end
			end
		end
	end
	return false, 0, nil
end

-- ตรวจว่าภูตลม (WindProdigy E) ช่วยพัดบอลหลักที่กำลังจะหลุดกลับขึ้นไปได้ไหม (ใช้ได้ 1 ครั้งต่อการร่าย)
function HeroPowers.CheckSylphSave(e: any, ball: any): boolean
	local saves = e.powers._sylphSaves
	if not saves then
		return false
	end
	local now = e.clock:Now()
	for i = #saves, 1, -1 do
		local s = saves[i]
		if s.used or now >= s.untilT then
			table.remove(saves, i)
		else
			s.used = true
			table.remove(saves, i)
			fx(s.c, "tailwind", ball.x, ball.z, { Radius = 7.5, Save = true, Color = Color3.fromHex("A8E0B0") })
			return true
		end
	end
	return false
end

function HeroPowers.Step(e: any, now: number, dt: number)
	stepDomain(e, now)
	-- ล้างสีแรงกดดันราชาเมื่อครบ 5 วิ
	if e.powers._conquerorTinted and (not e.powers._conquerorUntil or now >= e.powers._conquerorUntil) then
		e.powers._conquerorTinted = false
		for _, b in e.blocks do
			if not b.destroyed and b.part and b.part.Parent and not b.pinned then
				b.part:SetAttribute("PowerTint", nil)
			end
		end
	end
	-- วงไฟ CheckeredBlade E: เผาบล็อกในรัศมี 4.5 ทุก 0.5 วิ และบัฟบอลเพื่อน x1.25 นาน 2 วิ
	local rings = e.powers._fireRings
	if rings then
		for i = #rings, 1, -1 do
			local r = rings[i]
			if now >= r.untilT then
				table.remove(rings, i)
			else
				if now >= r.nextTick then
					r.nextTick = now + 0.5
					fx(r.c, "firering", r.x, r.z, { Radius = r.r, Duration = 0.52, Color = Color3.fromHex("FF7A2A") })
					for _, b in ipairs(e.blocks) do
						if not b.destroyed and ((b.x - r.x) ^ 2 + (b.z - r.z) ^ 2) <= r.r * r.r then
							e:DamageBlock(b, 1, r.owner, true)
							if not e.running then
								return
							end
						end
					end
				end
				for _, ball in ipairs(e.balls) do
					if ball.owner ~= r.owner and ((ball.x - r.x) ^ 2 + (ball.z - r.z) ^ 2) <= r.r * r.r then
						ball.fireBuffUntil = now + 2.0
					end
				end
			end
		end
	end
	-- ตรวจลูกพลัง Big Bang (Proud Royal Prince E) หมดเวลา 8 วิ -> ระเบิดเองรัศมี 5 และล้างสถานะเปราะ (SnowMaiden) เมื่อหมดเวลา
	for _, b in ipairs(e.blocks) do
		if not b.destroyed then
			if b.bigBang and now >= b.bigBang.untilT then
				detonateEnergyMine(e, b, 5, 1)
				if not e.running then
					return
				end
			end
			if b.brittleUntil and now >= b.brittleUntil then
				b.brittleUntil = nil
				if b.part and b.part.Parent and not b.pinned and not b.bigBang and not b.frozen then
					b.part:SetAttribute("PowerTint", nil)
				end
			end
		end
	end
	for _, ball in e.balls do
		if ball.curl then -- extra balls bend towards the boss
			local dx, dz = BOSS.X - e.arenaOrigin.X - ball.x, BOSS.Z - e.arenaOrigin.Z - ball.z
			local d = max(0.1, sqrt(dx * dx + dz * dz))
			ball.vx += dx / d * 60 * dt
			ball.vz += dz / d * 60 * dt
		end
		if ball.bladeDance then -- PolearmFighter R
			stepBladeDance(e, ball, ball.bladeDance, now)
		end
		-- คลื่นน้ำ CheckeredBlade Q: บิดทิศบอลซ้ายขวาสลับกันทุก 0.25 วิ และเฉี่ยวบล็อกรัศมี +2.0
		local wp = ball.wavePath
		if wp then
			if now >= wp.untilT then
				ball.wavePath = nil
			else
				if now >= wp.nextFlip then
					wp.nextFlip = now + 0.25
					wp.side = -wp.side
					local ang = math.rad(38 * wp.side)
					local ca, sa = math.cos(ang), math.sin(ang)
					local nvx = ball.vx * ca - ball.vz * sa
					local nvz = ball.vx * sa + ball.vz * ca
					ball.vx, ball.vz = nvx, nvz
					fx(wp.c, "water", ball.x, ball.z, { Radius = 3.2, Color = Color3.fromHex("3FA9F5") })
				end
				local grazeR = ball.radius + 2.0
				for _, b in ipairs(e.blocks) do
					if not b.destroyed and (now - (wp.hitCd[b.id] or 0)) >= 0.28 then
						if ((b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2) <= (grazeR + max(b.halfW, b.halfD) * 0.5) ^ 2 then
							wp.hitCd[b.id] = now
							e:DamageBlock(b, 1, wp.c.pl, false)
							if not e.running then
								return
							end
						end
					end
				end
			end
		end
		-- มังกรไฟเลข 8 CheckeredBlade R: บินเป็นเลข 8 ขึ้นหาบอส 4.5 วิ ครึ่งรอบทำดาเมจ 2 รัศมี 6 · บอส 100% + 15%/ครึ่งรอบ (สูงสุด 145%)
		local f8 = ball.figure8
		if f8 then
			if now >= f8.untilT then
				if not f8.bossHitFirst then
					f8.bossHitFirst = true
					ult(f8.c, 1.0)
				end
				ball.figure8 = nil
			else
				local elapsed = now - f8.startT
				local prog = math.clamp(elapsed / 4.5, 0, 1)
				local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z + HALF.Z + 2
				local baseZ = f8.startZ + (bz - f8.startZ) * prog
				local ampX = min(14, e.halfWidth - ball.radius - 4)
				local tx = clampArenaX(e, ampX * math.sin(elapsed * 2.8), ball.radius + 2)
				local tz = clampArenaZ(e, baseZ + 4.5 * math.sin(elapsed * 5.6), ball.radius + 2, 4)
				ball.vx = (tx - ball.x) / max(dt, 0.016)
				ball.vz = (tz - ball.z) / max(dt, 0.016)
				ball.x, ball.z = tx, tz
				local curHalf = floor(elapsed / 0.75)
				if curHalf > f8.halfLoops then
					f8.halfLoops = curHalf
					fx(f8.c, "firedragon", ball.x, ball.z, { Radius = 6, Color = Color3.fromHex("FFC04A") })
					circle(f8.c, ball.x, ball.z, 6, 2)
					if f8.bossHitFirst and f8.bossBonusPct < 0.45 then
						f8.bossBonusPct += 0.15
						ult(f8.c, 0.15)
					end
				end
				if not f8.bossHitFirst and abs(ball.z - bz) <= 6 then
					f8.bossHitFirst = true
					ult(f8.c, 1.0)
				end
			end
		end
		-- มังกรสายฟ้า SleepyThunder R: วิ่งขึ้นลงเป็นเส้นตรง สะท้อนบนล่างไม่เฉียง ชนบอสสูงสุด 3 ครั้ง (100% / 35% / 35%)
		local tv = ball.thunderVertical
		if tv then
			if now >= tv.untilT then
				ball.thunderVertical = nil
			else
				ball.vx = 0
				local bossX = BOSS.X - e.arenaOrigin.X
				ball.x += (bossX - ball.x) * min(1, 5 * dt) -- pull onto boss lane so edge casts visibly strike the boss
				local dir = ball.vz >= 0 and 1 or -1
				ball.vz = dir * max(ball.speed, 24) * 1.8
				local minZ = -e.halfDepth + ball.radius + 2
				local maxZ = GameConfig.PADDLE_Z - 4
				if ball.z <= minZ then
					ball.z = minZ
					ball.vz = abs(ball.vz)
				elseif ball.z >= maxZ then
					ball.z = maxZ
					ball.vz = -abs(ball.vz)
				end
				local bossZ = BOSS.Z - e.arenaOrigin.Z + HALF.Z
				if ball.z <= bossZ + ball.radius + 2 and now >= tv.nextBossHit and tv.bossHits < 3 then
					tv.bossHits += 1
					tv.nextBossHit = now + 0.45
					ult(tv.c, tv.bossHits == 1 and 1.0 or 0.35)
					fx(tv.c, "thunderdash", ball.x, bossZ, { To = world(tv.c, ball.x, maxZ), Width = 4, Color = Color3.fromHex("F29A1F") })
					ball.vz = abs(ball.vz)
				end
			end
		end
		-- พายุดาว WindProdigy Q: โค้งเป็นวงปิดรอบจุด 8 studs ข้างหน้า 1 รอบ (1.2 วิ) แล้วเหวี่ยงขึ้นหาบอสเร็ว x1.4
		local ol = ball.orbitLoop
		if ol then
			ol.elapsed += dt
			if ol.elapsed >= ol.dur then
				ball.orbitLoop = nil
				local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
				aimBallToward(ball, bx, bz, 1.4)
				fx(ol.c, "windloop", ball.x, ball.z, { Radius = 5, Color = Color3.fromHex("DFF5E1") })
			else
				local ang = ol.startAngle + (ol.elapsed / ol.dur) * math.pi * 2
				local tx = clampArenaX(e, ol.cx + math.cos(ang) * ol.r, ball.radius + 1)
				local tz = clampArenaZ(e, ol.cz + math.sin(ang) * ol.r, ball.radius + 2, 4)
				ball.vx = (tx - ball.x) / max(dt, 0.016)
				ball.vz = (tz - ball.z) / max(dt, 0.016)
				ball.x, ball.z = tx, tz
				for _, b in ipairs(e.blocks) do
					if not b.destroyed and (now - (ol.hitCd[b.id] or 0)) >= 0.25 then
						if ((b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2) <= (ball.radius + max(b.halfW, b.halfD) * 0.65) ^ 2 then
							ol.hitCd[b.id] = now
							e:DamageBlock(b, 2, ol.c.pl, false)
							if not e.running then
								return
							end
						end
					end
				end
			end
		end
		-- สายเคเบิล SpinningCaptain Q: ดีดไปหาบล็อกเป้า ทะลุระหว่างทาง (ดาเมจ 2) ถึงเป้าทำลาย (ดาเมจ 3)
		local w = ball.wire
		if w then
			local tx, tz = w.tx, w.tz
			if w.target and not w.target.destroyed then
				tx, tz = w.target.x, w.target.z
			end
			local dx, dz = tx - ball.x, tz - ball.z
			local d = sqrt(dx * dx + dz * dz)
			if now >= w.untilT or d <= ball.radius + 2.2 then
				if w.target and not w.target.destroyed then
					e:DamageBlock(w.target, 3, w.c.pl, true)
					fx(w.c, "boom", w.target.x, w.target.z, { Radius = 4.5 })
				elseif not w.target then
					boss(w.c, 45 * w.c.pow)
				end
				ball.wire = nil
			else
				ball.vx, ball.vz = dx / d * w.speed, dz / d * w.speed
				for _, b in e.blocks do
					if not b.destroyed and b ~= w.target and not w.hit[b] then
						if (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= (ball.radius + 2.5) ^ 2 then
							w.hit[b] = true
							e:DamageBlock(b, 2, w.c.pl, true)
						end
					end
				end
			end
		end
		-- ติดตามเป้าต่อเนื่อง (SpinningCaptain R ทุก 0.6 วิ / SilverAssassin R ทุก 0.35 วิ)
		if ball.homingUntil and now < ball.homingUntil then
			if now >= (ball.homingNext or 0) and not ball.strike then -- the opening flight at the boss comes first
				ball.homingNext = now + (ball.homingInterval or 0.6)
				local tx, tz = nextTarget(e, ball.x, ball.z)
				aimBallToward(ball, tx, tz, 1.0)
				if ball.homingFx then
					local col = ball.homingColor or Color3.new(1, 1, 1)
					emit(e, "Power", {
						Kind = ball.homingFx, Color = col,
						Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z),
						To = Vector3.new(e.arenaOrigin.X + tx, e.arenaOrigin.Y, e.arenaOrigin.Z + tz),
						Time = 0.25,
					})
				end
			end
		elseif ball.homingUntil then
			ball.homingUntil = nil
		end
	end
	-- อัปเดตเงาตามทาง (ShadowSovereign Q) และเส้นแสงตามทาง (Golden Sword Dancer R)
	for key, s in e.powers do
		if type(s) == "table" and s.untilT and now < s.untilT and s.ball then
			local ball = s.ball
			if key:sub(1, 10) == "shadowstep" and ball.part and ball.part.Parent then
				table.insert(s.history, { t = now, x = ball.x, z = ball.z })
				while #s.history > 90 do
					table.remove(s.history, 1)
				end
				if now >= s.nextDrop then
					s.nextDrop = now + 0.4
					if #s.shadows >= 8 then
						table.remove(s.shadows, 1)
					end
					table.insert(s.shadows, { delay = 0.6, hit = {}, nextFx = now })
				end
				for _, sh in s.shadows do
					local targetT = now - sh.delay
					local px, pz = nil, nil
					for i = #s.history, 1, -1 do
						if s.history[i].t <= targetT then
							px, pz = s.history[i].x, s.history[i].z
							break
						end
					end
					if px and pz then
						if now >= sh.nextFx then
							sh.nextFx = now + 0.35
							fx(s.c, "shadow", px, pz, { Radius = 1.9, Time = 0.32, Quiet = true })
						end
						for _, b in e.blocks do
							if not b.destroyed and not sh.hit[b] then
								if (b.x - px) ^ 2 + (b.z - pz) ^ 2 <= (ball.radius + 1.8) ^ 2 then
									sh.hit[b] = true
									e:DamageBlock(b, 1, s.c.pl, true)
								end
							end
						end
					end
				end
			elseif key:sub(1, 10) == "dancelight" and ball.part and ball.part.Parent then
				local dx, dz = ball.x - s.lastX, ball.z - s.lastZ
				if dx * dx + dz * dz >= 6 * 6 then
					local ax, az, bx, bz = s.lastX, s.lastZ, ball.x, ball.z
					s.lastX, s.lastZ = bx, bz
					fx(s.c, "lighttrail", ax, az, { To = world(s.c, bx, bz), Hold = 1.5 })
					later(s.c, 1.5, function()
						damageSegment(e, s.c.pl, ax, az, bx, bz, 2.0, 3)
					end)
				end
			end
		end
	end
	-- อัปเดตผู้ช่วยเดินเองในสนาม (ทหารเงา ShadowSovereign E/R)
	local walkers = e.powers._walkers
	if walkers and #walkers > 0 then
		for i = #walkers, 1, -1 do
			local w = walkers[i]
			if now >= w.untilT or not e.running then
				table.remove(walkers, i)
			elseif w.mode == "seek" then
				local nb = nearestBlock(e, w.x, w.z)
				local tx = nb and nb.x or (BOSS.X - e.arenaOrigin.X)
				local tz = nb and nb.z or (BOSS.Z - e.arenaOrigin.Z + 6)
				local dx, dz = tx - w.x, tz - w.z
				local d = sqrt(dx * dx + dz * dz)
				if d > 3.2 then
					local step = min(d, w.speed * dt)
					w.x += dx / d * step
					w.z += dz / d * step
				elseif now >= w.nextHit then
					w.nextHit = now + w.hitGap
					if nb and not nb.destroyed then
						fx(w.c, "cut", w.x - 2, w.z + 2, { To = world(w.c, nb.x + 2, nb.z - 2), Width = 1.2 })
						e:DamageBlock(nb, 2, w.c.pl, true)
					else
						fx(w.c, "cut", w.x - 3, w.z + 2, { To = world(w.c, tx + 3, tz - 2), Width = 1.5 })
						boss(w.c, 12 * w.c.pow)
					end
				end
				if now >= w.nextFx then
					w.nextFx = now + 0.35
					fx(w.c, "shadow", w.x, w.z, { Radius = 2.0, Time = 0.38, Quiet = true })
				end
			elseif w.mode == "march" then
				local dx, dz = w.tx - w.x, w.tz - w.z
				local d = sqrt(dx * dx + dz * dz)
				if d <= 2.5 then
					fx(w.c, "cut", w.x - 3, w.z + 2, { To = world(w.c, w.tx + 3, w.tz - 2), Width = 1.6 })
					ult(w.c, w.bossShare)
					table.remove(walkers, i)
				else
					local step = min(d, w.speed * dt)
					w.x += dx / d * step
					w.z += dz / d * step
					for _, b in e.blocks do
						if not b.destroyed and not w.hit[b] then
							if abs(b.x - w.x) <= w.laneHalfW + b.halfW and abs(b.z - w.z) <= 2.8 then
								w.hit[b] = true
								e:DamageBlock(b, 3, w.c.pl, true)
							end
						end
					end
					if now >= w.nextFx then
						w.nextFx = now + 0.28
						fx(w.c, "shadow", w.x, w.z, { Radius = 2.1, Time = 0.32, Quiet = true })
					end
				end
			end
		end
	end
	-- SpottedSurgeon E/R โดมครอบบอส: บอลที่อยู่ในโดมเด้งกลับเข้าหาบอสรัว ๆ สูงสุด 4 ครั้งต่อรอบการเข้าโดม
	if e.balls then
		local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
		for _, ball in ipairs(e.balls) do
			if ball.part and ball.part.Parent and not ball.strike then
				local dome = HeroPowers.GetSurgeonDome(e, ball)
				if dome and dome.pinball then
					local dx, dz = ball.x - dome.x, ball.z - dome.z
					local dist = sqrt(dx * dx + dz * dz)
					if dist >= dome.r * 0.72 and ball.vz > 0 and (ball._domeBounces or 0) < 4 and now >= (ball._domeBounceAt or 0) then
						ball._domeBounces = (ball._domeBounces or 0) + 1
						ball._domeBounceAt = now + 0.22
						local flankX = bx + ((ball._domeBounces % 2 == 0) and 4.5 or -4.5)
						aimBallToward(ball, flankX, bz + 2, 1.0)
						emit(e, "Power", {
							Kind = "ring",
							Color = Color3.fromHex("C9BAF5"),
							Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y + 2, e.arenaOrigin.Z + ball.z),
							Radius = 4.0,
						})
					end
				elseif ball._domeBounces and ball._domeBounces > 0 then
					ball._domeBounces = 0
				end
			end
		end
	end
	for _, b in e.blocks do -- shoved blocks slide back to where they stood
		if b.shovedAt and not b.destroyed and now > b.shovedAt + 0.5 then
			local dx, dz = b.homeX - b.x, b.homeZ - b.z
			if dx * dx + dz * dz < 0.02 then
				b.x, b.z = b.homeX, b.homeZ
				b.shovedAt, b.homeX, b.homeZ = nil, nil, nil
			else
				local k = 1 - math.exp(-7 * dt)
				b.x += dx * k
				b.z += dz * k
			end
			e:UpdateBlockCFrame(b)
		end
	end
end

-- a ball touched a block (called after the ball's own damage)
function HeroPowers.BlockHit(e: any, ball: any, block: any)
	-- กับระเบิดพลัง Proud Royal Prince E: บอลลูกใดก็ได้ชนบล็อกที่มีลูกพลัง -> ระเบิดรัศมี 7 ดาเมจ 3 และจุดชนวนต่อกัน
	if block.bigBang then
		detonateEnergyMine(e, block, 7, 1)
		if not e.running then
			return
		end
	end
	-- วงไฟ CheckeredBlade E: บอลหลักของผู้ร่ายชนบล็อก -> ทิ้งวงไฟรัศมี 4.5 นาน 3 วิ (สูงสุด 4 วง)
	local hk = not ball.isClone and active(e, "sunfire", ball.owner)
	if hk then
		e.powers._fireRings = e.powers._fireRings or {}
		local rings = e.powers._fireRings
		if #rings >= 4 then
			table.remove(rings, 1)
		end
		table.insert(rings, {
			x = block.x,
			z = block.z,
			r = 4.5,
			untilT = e.clock:Now() + 3.0,
			nextTick = e.clock:Now() + 0.5,
			owner = ball.owner,
			c = hk.c,
		})
		fx(hk.c, "firering", block.x, block.z, { Radius = 4.5, Duration = 3.0, Color = Color3.fromHex("FF7A2A") })
	end
	local d = not ball.isClone and active(e, "divergent", ball.owner)
	if d then -- the cursed energy arrives a moment after the fist
		local x, z = block.x, block.z
		later(d.c, 0.16, function()
			fx(d.c, "ring", x, z, { Radius = 5 })
			circle(d.c, x, z, 5, 2)
		end)
	end
	-- (SpottedSurgeon E/R: เกจฮีลและโบนัสในโดมถูกคำนวณใน BreakoutEngine)
	-- กรงเล็บ SilverAssassin Q: ฉีกบล็อกข้างเคียง 4 ทิศ ดาเมจ 1 ต่อก้อน
	local kl = not ball.isClone and not e._clawSpread and active(e, "assassinclaw", ball.owner)
	if kl then
		e._clawSpread = true
		fx(kl.c, "claw", block.x, block.z, { Radius = 4.5 })
		for _, b in e.blocks do
			if not b.destroyed and b ~= block then
				local dx, dz = abs(b.x - block.x), abs(b.z - block.z)
				local adjH = dx <= (block.halfW * 2 + 2.8) and dz <= 2.2
				local adjV = dz <= (block.halfD * 2 + 2.8) and dx <= 2.2
				if adjH or adjV then
					e:DamageBlock(b, 1, ball.owner, true)
					if not e.running then
						break
					end
				end
			end
		end
		e._clawSpread = false
	end
	-- PolearmFighter R (RicochetBladeDance): ระหว่างเฉือนบอสแต่ละครั้ง บล็อกแรกที่ชนดีดไปบล็อกข้างบอส บล็อกถัดไปดีดกลับเข้าบอสเสมอ
	local bd = ball.bladeDance
	if bd and not ball.strike and e.clock:Now() >= (bd.nextTurn or 0) then
		bd.nextTurn = e.clock:Now() + 0.18
		bd.bounces += 1
		danceRing(e, ball, bd)
		if bd.bounces == 1 then
			danceOut(e, ball, bd, true, block)
		else
			bd.out = false -- see stepBladeDance: straight back in
		end
	end
end

-- a frozen block splinters over its neighbours
function HeroPowers.BlockBroken(e: any, block: any, attacker: Player?)
	if block.frozen then
		for _, b in e.blocks do
			if not b.destroyed and (b.x - block.x) ^ 2 + (b.z - block.z) ^ 2 <= 30 then
				e:DamageBlock(b, 1, attacker, true)
				if not e.running then
					return
				end
			end
		end
	end
	-- เกราะแข็ง WallBreaker E: รอยแตกลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน ดาเมจ 2
	local hd = not e._hardeningSpread and active(e, "hardening", attacker)
	if hd then
		e._hardeningSpread = true
		local left, right = {}, {}
		for _, b in e.blocks do
			if not b.destroyed and b ~= block and abs(b.z - block.z) <= 2.5 then
				if b.x < block.x then
					table.insert(left, b)
				else
					table.insert(right, b)
				end
			end
		end
		table.sort(left, function(a, b) return a.x > b.x end)
		table.sort(right, function(a, b) return a.x < b.x end)
		for _, side in { left, right } do
			for i = 1, min(3, #side) do
				local b = side[i]
				if not b.destroyed then
					fx(hd.c, "crack", b.x, b.z, { To = world(hd.c, block.x, block.z), Width = 1.2, Color = Color3.fromHex("C9A27E") })
					e:DamageBlock(b, 2, attacker, true)
					if not e.running then
						break
					end
				end
			end
			if not e.running then
				break
			end
		end
		e._hardeningSpread = false
	end
end

-- หลังบอลชนผนัง (SpinningCaptain E เลี้ยวหาบล็อกใกล้สุด, SilverAssassin E เด้งมุมคม)
function HeroPowers.WallBounce(e: any, ball: any)
	local bd = ball.bladeDance
	if bd then
		bd.out = false -- off the rail and straight back into the boss
		danceRing(e, ball, bd)
	elseif ball.transformBehavior == "SpinningSlash" and (ball.transformUntil or 0) > e.clock:Now() then
		local tx, tz = nextTarget(e, ball.x, ball.z)
		aimBallToward(ball, tx, tz, 1.0)
		emit(e, "Power", {
			Kind = "ring", Color = ball.transformColor or Color3.fromHex("DDE3E8"),
			Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z),
			Radius = 3.5,
		})
	end
	if not ball.isClone and active(e, "lightningReflex", ball.owner) then
		sharpenAngle(ball)
	end
end

-- หลังบอลเด้งจากบล็อกแบบปกติ (SilverAssassin E เด้งมุมคม)
function HeroPowers.AfterBounce(e: any, ball: any)
	if not ball.isClone and active(e, "lightningReflex", ball.owner) then
		sharpenAngle(ball)
	end
end

return HeroPowers
