--!strict
-- What each hero's skill does to the match: one function per skill Id, plus the small hooks the
-- engine calls while a lasting power is active. x / z are arena coordinates, like in BreakoutEngine.
-- Runs on the server in a raid, and on the client against SkillPreview's practice street, so that what a
-- player sees before summoning is exactly what the skill does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))

local HeroPowers = {}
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
local abs, sqrt, floor, max, min = math.abs, math.sqrt, math.floor, math.max, math.min

type C = { e: any, pl: Player, sk: any, color: Color3, x: number, z: number, x0: number, z0: number, ball: any, pow: number, cast: number }

------------------------------------------------------------------ helpers
local function fx(c: C, kind: string, x: number, z: number, more: { [string]: any }?)
	local d: { [string]: any } = more or {}
	d.Kind, d.Color = kind, d.Color or c.color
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
-- lasting powers start counting when the cutscene lets go: match time stands still until then
local function untilT(c: C, dur: number): number
	return c.e.clock:Now() + dur
end
local function boss(c: C, amount: number)
	if c.e.running and amount > 0 then
		c.e.callbacks.onBossDamaged(floor(amount + 0.5), c.pl, BOSS + Vector3.new(0, 8, 0))
	end
end
local function ult(c: C, share: number?)
	boss(c, c.sk.BossDamage * (share or 1))
end
-- Techniques are aimed at the boss, so they only wreck the way there: blocks further than LANE from the
-- line between the cast point and the boss stay standing, whatever the technique.
local LANE = 11
local function inLane(c: C, b: any): boolean
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - c.x0, BOSS.Z - c.e.arenaOrigin.Z - c.z0
	local k = math.clamp(((b.x - c.x0) * dx + (b.z - c.z0) * dz) / max(0.01, dx * dx + dz * dz), 0, 1)
	return (b.x - c.x0 - dx * k) ^ 2 + (b.z - c.z0 - dz * k) ^ 2 <= LANE * LANE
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
local BLUE, FIRE, INK = Color3.fromHex("41C3FF"), Color3.fromHex("FF7D23"), Color3.fromHex("1A1024")

------------------------------------------------------------------ Santoryu: three swords, then nine
function cast.OniGiri(c)
	transform(c, 5, 1.75, 1.2)
	c.ball.transformHitsLeft, c.ball.piercing = 9, true
end
function cast.DragonTwister(c)
	transform(c, 4.5, 0.95, 1.6)
	c.ball.transformRadius = 6
end
function cast.AsuraNineBlades(c)
	ult(c)
	if c.e.running then
		transform(c, 4.5, 1.3, 1.6)
		c.ball.piercing = true
		swarm(c, 6, 4.5, 2)
	end
end

------------------------------------------------------------------ Sun God: rubber
function cast.RubberRicochet(c)
	transform(c, 4.5, 1.4, 1.5)
	c.ball.transformHitsLeft = 9
end
function cast.GiantBalloon(c)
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
function cast.BajrangGun(c)
	-- the fist lands on the boss; only what stands under the shockwave goes with it
	if c.e:DamageWhere(c.pl, 3, function(b)
		return (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 <= 20 * 20
	end) then
		ult(c)
	end
end

------------------------------------------------------------------ Infinity: pull, push, erase
function cast.LapseBlue(c)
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
function cast.ReversalRed(c)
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
function cast.HollowPurple(c)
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
function cast.DiableConcasse(c)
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
function cast.IfritBoeufBurst(c)
	for i = 0, 6 do -- a spiral that opens while it walks up the lane
		later(c, i * 0.1, function()
			local x, z = along(c, i / 7)
			local a = i * 1.7
			x += math.cos(a) * (2 + i * 0.6)
			z += math.sin(a) * 2
			fx(c, "flame", x, z, { Color = i % 2 == 0 and BLUE or FIRE })
			boom(c, x, z, 5, 2)
		end)
	end
	boss(c, 75 * c.pow)
end
function cast.HellMemories(c)
	for i = 1, 5 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 5)
			fx(c, "pillar", x, z, { Radius = 4 + i })
			circle(c, x, z, 5 + i, 3)
			ult(c, i / 15)
		end)
	end
end

------------------------------------------------------------------ Flame Emperor: fire
function cast.HikenFireFist(c)
	local x, z = along(c, 1)
	throw(c, "GiantFist", c.x0, c.z0, x, z, { Time = 0.35, Size = 3.2, Fire = true, Tint = FIRE, Flip = true })
	rows(c, 2, 0.04)
	later(c, 0.33, function()
		boom(c, x, z, 8, 2)
		boss(c, 60 * c.pow)
	end)
end
function cast.HiganFireGun(c)
	swarm(c, 8, 5, 2.4)
	boss(c, 60 * c.pow)
end
function cast.DaiEnkaiEntei(c)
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

------------------------------------------------------------------ Nine-Tails: clones, wind, the fox
function cast.ShadowClone(c)
	swarm(c, 8, 7, 2.2)
	boss(c, 60 * c.pow)
end
function cast.Rasenshuriken(c)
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
function cast.TailedBeastBomb(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 5, 5, "beam")
	later(c, 0.18, function()
		fx(c, "nova", x, z, { Radius = 22 })
		circle(c, x, z, 14, 4)
		ult(c)
	end)
end

------------------------------------------------------------------ Eternal Sharingan: lightning and black fire
function cast.ChidoriStream(c)
	chain(c, 10, 4, 0.06, "bolt")
	boss(c, 60 * c.pow)
end
function cast.Amaterasu(c)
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
function cast.IndraArrow(c)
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

------------------------------------------------------------------ Copy Ninja: lightning blade, Kamui
function cast.Raikiri(c)
	transform(c, 5, 1.9, 0.6 * c.pow)
	c.ball.transformHitsLeft, c.ball.piercing = 6, true
end
function cast.KamuiVortex(c)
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
function cast.KamuiShuriken(c)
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

------------------------------------------------------------------ Uchiha Legend: fire, wood, stone
function cast.MajesticFlame(c)
	fx(c, "inferno", 0, -16, { Time = 0.8 })
	rows(c, 2, 0.09)
	boss(c, 65 * c.pow)
end
function cast.WoodDragon(c)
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
function cast.TengaiShinsei(c)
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

------------------------------------------------------------------ King of Curses: cuts
function cast.Dismantle(c)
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
function cast.DivineFlame(c)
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
function cast.MalevolentShrine(c)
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
function cast.DivergentFist(c)
	transform(c, 6, 1.15, 1.4 * c.pow)
	lasting(c, "divergent", 6)
	boss(c, 30 * c.pow)
end
function cast.BlackFlashChain(c)
	for i = 1, 4 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 4)
			fx(c, "blackflash", x, z, { Radius = 4 + i * 1.2 })
			circle(c, x, z, 4 + i * 1.2, 1 + i)
			boss(c, (8 + i * 9) * c.pow)
		end)
	end
end
function cast.SoulBlackFlash(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 4.6, 6, "crack")
	fx(c, "blackflash", c.x0, c.z0, { Radius = 10 })
	later(c, 0.16, function()
		fx(c, "blackflash", x, z, { Radius = 16 })
		circle(c, x, z, 13, 5)
		ult(c)
	end)
end

------------------------------------------------------------------ Ten Shadows: shikigami
function cast.DivineDogs(c)
	for d = 0, 1 do
		local lx, lz = c.x0 + (d == 0 and -3 or 3), c.z0
		for i = 1, 5 do
			later(c, (i - 1) * 0.12 + d * 0.06, function()
				local x, z = along(c, i / 5)
				x += (d == 0 and -1 or 1) * (i % 2 == 0 and 4 or 1.5) * (1 - i / 6)
				throw(c, "P_Wolf", lx, lz, x, z, { Time = 0.13, Size = 1, Tint = d == 1 and Color3.fromHex("E8ECF4") or nil, Leap = 3 })
				lx, lz = x, z
				circle(c, x, z, 3.6, 3)
			end)
		end
	end
	later(c, 0.6, function()
		boss(c, 60 * c.pow)
	end)
end
function cast.NueLightning(c)
	throw(c, "P_Nue", c.x0, c.z0 + 6, BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z - 6, { Time = 0.95, Size = 2.2, High = 15, Low = 17 })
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
function cast.Mahoraga(c)
	for i = 1, 8 do
		later(c, (i - 1) * 0.15, function()
			local x, z = along(c, i / 8)
			fx(c, "ring", x, z, { Radius = 3 + i })
			circle(c, x, z, 3 + i * 0.9, i < 5 and 1 or 3) -- it adapts: later turns hit harder
			ult(c, i / 36)
		end)
	end
end

------------------------------------------------------------------ One For All
function cast.Blackwhip(c)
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
		boss(c, 65 * c.pow)
	end)
end
function cast.DelawareSmash(c)
	for i = 0, 2 do
		later(c, i * 0.16, function()
			local x, z = along(c, 1)
			cut(c, c.x0, c.z0, x, z, 2 + i, 1 + i, "echo")
			boss(c, 24 * c.pow)
		end)
	end
end
function cast.DetroitSmash(c)
	local x, z = along(c, 1)
	fx(c, "breaker", c.x0, c.z0, { Radius = 12 })
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 9 })
	rows(c, 4, 0.05)
	later(c, 0.36, function()
		fx(c, "nova", x, z, { Radius = 18 })
		ult(c)
	end)
end

------------------------------------------------------------------ Symbol of Peace
function cast.TexasSmash(c)
	local x, z = along(c, 1)
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 6 })
	rows(c, 2, 0.035)
	later(c, 0.3, function()
		boss(c, 70 * c.pow)
	end)
end
function cast.CarolinaSmash(c)
	local x, z = along(c, 0.6)
	cut(c, x - 10, z + 8, x + 10, z - 8, 2.4, 4, "cut")
	cut(c, x + 10, z + 8, x - 10, z - 8, 2.4, 4, "cut")
	later(c, 0.14, function()
		boom(c, x, z, 8, 3)
		boss(c, 75 * c.pow)
	end)
end
function cast.UnitedStatesSmash(c)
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

------------------------------------------------------------------ Explosion King
function cast.ApShot(c)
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
function cast.HowitzerImpact(c)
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

------------------------------------------------------------------ Half-Cold Half-Hot
local ICE = Color3.fromHex("BDEFFF")
local function freeze(c: C, b: any)
	b.frozen = true
	tint(b, ICE)
	fx(c, "frost", b.x, b.z, { Color = ICE })
end
function cast.IceWall(c)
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
function cast.FlashfreezeHeatwave(c)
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
function cast.PhosphorAegir(c)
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

------------------------------------------------------------------ engine hooks
HeroPowers.Cast = cast

function HeroPowers.Land(e: any, player: Player, skill: any, color: Color3, aimX: number, aimZ: number, ball: any, castId: number)
	cast[skill.Id]({ e = e, pl = player, sk = table.clone(skill), color = color, x = aimX, z = aimZ, x0 = ball.x, z0 = ball.z, ball = ball, pow = skill.Power, cast = castId })
end

------------------------------------------------------------------ the strike
-- Every skill ends the same way: from wherever the ball is, it flies straight at the boss. Nothing on the
-- street can stop it or turn it away - what stands in the lane breaks - and it only bounces once it has hit.
local STRIKE_SPEED = 62
local HALF = GameConfig.Boss.ShadowShogun.HitboxSize / 2

-- Where area skills go off: on the street right in front of the boss (arena coordinates).
function HeroPowers.Aim(e: any): (number, number)
	return BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z + HALF.Z + 5
end

function HeroPowers.BeginStrike(e: any, ball: any, player: Player, skill: any, color: Color3)
	ball.strike = {
		player = player, color = color, skill = skill.Id,
		damage = 40 * (skill.Power or 1),
		from = e.clock:Now(),
	}
	if ball.transformUntil and ball.transformUntil > 0 then
		ball.transformUntil += 1 -- the flight does not eat into a lasting form
	end
	ball.part:SetAttribute("StrikeColor", color)
	ball.part:SetAttribute("Strike", true)
end

function HeroPowers.EndStrike(ball: any)
	ball.strike = nil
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
		emit(e, "SkillLaunch", { BallId = ball.id, Color = s.color, Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z), To = BOSS })
	end
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	local dist = STRIKE_SPEED * dt
	local n = max(1, math.ceil(dist / 1.3))
	for _ = 1, n do
		local dx, dz = bx - ball.x, bz - ball.z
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
			e.callbacks.onBossDamaged(floor(s.damage * max(1, ball.transformDamageMult or 1) + 0.5), s.player, at)
			return true
		end
	end
	return true
end

local function active(e: any, key: string, player: Player?): any
	local s = player and e.powers[key .. player.UserId]
	return s and e.clock:Now() < s.untilT and s or nil
end

function HeroPowers.Step(e: any, now: number, dt: number)
	for _, ball in e.balls do
		if ball.curl then -- extra balls bend towards the boss
			local dx, dz = BOSS.X - e.arenaOrigin.X - ball.x, BOSS.Z - e.arenaOrigin.Z - ball.z
			local d = max(0.1, sqrt(dx * dx + dz * dz))
			ball.vx += dx / d * 60 * dt
			ball.vz += dz / d * 60 * dt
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
	local d = not ball.isClone and active(e, "divergent", ball.owner)
	if d then -- the cursed energy arrives a moment after the fist
		local x, z = block.x, block.z
		later(d.c, 0.16, function()
			fx(d.c, "ring", x, z, { Radius = 5 })
			circle(d.c, x, z, 5, 2)
		end)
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
end

return HeroPowers
