--!strict
-- What each hero's skill does to the match: one function per skill Id, plus the small hooks the
-- engine calls while a lasting power is active. x / z are arena coordinates, like in BreakoutEngine.
-- Runs on the server in a raid, and on the client against SkillPreview's practice street, so that what a
-- player sees before summoning is exactly what the skill does.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local Awakening = require(ReplicatedStorage.Shared:WaitForChild("Awakening"))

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
		e:FireMatch(Remotes.VFXEvent, kind, d)
	end
end
local rng = Random.new()
local BOSS = GameConfig.Boss.ShadowShogun.Position
local HALF = GameConfig.Boss.ShadowShogun.HitboxSize / 2
local abs, sqrt, floor, max, min = math.abs, math.sqrt, math.floor, math.max, math.min

type C = { e: any, pl: Player, sk: any, color: Color3, x: number, z: number, x0: number, z0: number, ball: any, pow: number, cast: number }

------------------------------------------------------------------ awakening
-- What the caster's own awakening gives. A copied technique goes by the level of whoever copied it, and since the
-- upgrades of another hero are not in there, it runs with that hero's plain numbers.
local function modsOf(e: any, pl: any): { [string]: any }
	local st = e.playerStates and pl and e.playerStates[pl]
	if st then
		return Awakening.GetMods(st.heroId or "", st.awakenLevel or 0)
	end
	return Awakening.GetMods(e.heroId or "", e.awakenLevel or 0) -- the practice street
end
local function aw(c: any): { [string]: any }
	if not c.aw then
		c.aw = modsOf(c.e, c.pl)
	end
	return c.aw
end
HeroPowers.ModsOf = modsOf
-- Tells the screens how awakened the caster is: Client/AwakeningFX adds the look of that level.
local function mark(e: any, pl: any, d: any): any
	local mods = modsOf(e, pl)
	if (mods.Level or 0) > 0 then
		local st = e.playerStates and pl and e.playerStates[pl]
		d.Awaken, d.AwakenHero = mods.Level, st and st.heroId or e.heroId
	end
	return d
end
HeroPowers.Mark = mark
-- Blocks have whole hit points: the part of a hit behind the point becomes a chance, so that -5% is really 5% less
-- and does not leave every block standing with a sliver.
local function share(dmg: number, mult: number): number
	if mult == 1 or dmg >= 50 then -- 50 and up means "gone", whatever stands there
		return dmg
	end
	local x = dmg * mult
	local whole = floor(x + 1e-6)
	return whole + (rng:NextNumber() < x - whole and 1 or 0)
end
HeroPowers.Share = share
-- How far from its middle a block already feels something: small blasts reach it by its body, like `cut` does.
local BODY = 1.6
-- The awakened hothead's blocks do not just break. What this bursts does not burst again.
local function chainBurst(c: any, b: any)
	local e, r = c.e, aw(c).ChainBurst
	if not c.pops then -- one picture for everything that breaks in the same moment, once the scene lets go
		local points = {}
		c.pops = points
		e.clock:After(0, function()
			c.pops = nil
			if e.running then
				emit(e, "Power", { Kind = "awpop", Color = c.color, Radius = r, Points = points, Position = points[1], Launch = true })
			end
		end)
	end
	table.insert(c.pops, Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z))
	for _, o in ipairs(e.blocks) do
		if not o.destroyed and (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2 <= (r + BODY) ^ 2 then
			e:DamageBlock(o, 1, c.pl, true)
			if not e.running then
				return
			end
		end
	end
end
-- one block hit by a skill. `chain` = false: a bomb broken by it goes off
local function hit(c: any, b: any, dmg: number, chain: boolean?)
	local n = share(dmg, aw(c).SkillDmgMult * (c.sk and c.sk.BlockShare or 1))
	if n > 0 then
		c.e:DamageBlock(b, n, c.pl, chain ~= false)
		if b.destroyed and c.e.running and aw(c).ChainBurst then
			chainBurst(c, b)
		end
	end
end
-- the chef's indigo fire: stays on a block, see HeroPowers.Step
local function ignite(c: any, list: { any })
	local now = c.e.clock:Now()
	local points = {}
	for _, b in list do
		if not b.destroyed then
			if not b.awBurn then
				b.awBurn = { at = now + 1, pl = c.pl }
				table.insert(points, Vector3.new(c.e.arenaOrigin.X + b.x, c.e.arenaOrigin.Y, c.e.arenaOrigin.Z + b.z))
			end
			b.awBurn.left = aw(c).BlockBurn
			c.e.powers._awBurning = true
		end
	end
	if #points > 0 then
		emit(c.e, "Power", { Kind = "awburn", Color = aw(c).FxColor, Core = aw(c).FxCore, Time = aw(c).BlockBurn, Points = points, Position = points[1], Launch = true })
	end
end
-- every block the test accepts. False once the match has ended
local function sweep(c: any, dmg: number, test: (any) -> boolean): boolean
	local lit: { any }? = aw(c).BlockBurn and {} or nil
	for _, b in ipairs(c.e.blocks) do
		if not b.destroyed and test(b) then
			hit(c, b, dmg)
			if not c.e.running then
				return false
			end
			if lit then
				table.insert(lit, b)
			end
		end
	end
	if lit then
		ignite(c, lit)
	end
	return true
end

------------------------------------------------------------------ helpers
local function fx(c: C, kind: string, x: number, z: number, more: { [string]: any }?)
	local d: { [string]: any } = more or {}
	d.Kind, d.Color = kind, d.Color or c.color
	d.Mimic = (c :: any).mimic -- a copied technique: PowerFX tints it
	d.Position = Vector3.new(c.e.arenaOrigin.X + x, c.e.arenaOrigin.Y, c.e.arenaOrigin.Z + z)
	emit(c.e, "Power", mark(c.e, c.pl, d))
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
local MID_Z = -10 -- the middle of the block field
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
local function bossMult(c: C): number
	local st = c.e.playerStates and c.pl and c.e.playerStates[c.pl]
	local styleSkillMult = (st and st.style and st.style.SkillDmgMult) or 1.0
	local vulnMult = HeroPowers.GetBossVulnMult and HeroPowers.GetBossVulnMult(c.e) or 1.0
	return aw(c).SkillDmgMult * styleSkillMult * vulnMult * fusionMult(c.e)
end
local function boss(c: C, amount: number)
	if c.e.running and amount > 0 then
		c.e.callbacks.onBossDamaged(floor(amount * bossMult(c) + 0.5), c.pl, BOSS + Vector3.new(0, 8, 0))
	end
end
local function ult(c: C, share: number?)
	boss(c, c.sk.BossDamage * (share or 1))
end
-- One of many blows that share the skill's BossDamage: what lies between `from` and `to` (0 to 1) of it. What rounding
-- takes from one blow the next one gets, so their number changes the look and never the sum.
local function ultPart(c: C, from: number, to: number)
	if c.e.running then
		local whole = c.sk.BossDamage * bossMult(c)
		local n = floor(whole * to + 0.5) - floor(whole * from + 0.5)
		if n > 0 then
			c.e.callbacks.onBossDamaged(n, c.pl, BOSS + Vector3.new(0, 8, 0))
		end
	end
end
-- the same cast, but on match time: for what is only done and seen once the scene has let go
local function inPlay(c: C): C
	local stay: C = table.clone(c)
	stay.cast = 0
	return stay
end
-- Techniques are aimed at the boss; widen the lane so wide/street skills break the blocks they visibly hit,
-- and anchor the lane start at mid-street when cast close to the boss so it matches the cutscene staging.
local LANE = 22
local function inLane(c: C, b: any): boolean
	local az = max(c.z0, 8)
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - c.x0, BOSS.Z - c.e.arenaOrigin.Z - az
	local k = math.clamp(((b.x - c.x0) * dx + (b.z - az) * dz) / max(0.01, dx * dx + dz * dz), 0, 1)
	return (b.x - c.x0 - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= ((c :: any).lane or LANE) ^ 2
end
local function hurt(c: C, b: any, dmg: number)
	if c.e.running and not b.destroyed and inLane(c, b) then
		hit(c, b, dmg)
	end
end
local function where(c: C, dmg: number, test: (any) -> boolean): boolean
	return sweep(c, dmg, function(b)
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
	c.ball.skillMult = aw(c).SkillDmgMult -- for what the form itself does to the street, see SwordTornado
end

-- ท่าบัฟบอลแบบเสี่ยงสูงรางวัลสูง: ขาลงเร็วขึ้น 25% รับทันได้ดาเมจบอล +45% จนจบร่าง (ดู BreakoutEngine)
HeroPowers.RISK_FALL, HeroPowers.RISK_FALL_CAP, HeroPowers.CATCH_BOOST = 1.25, 1.15, 1.45
local function riskBuff(c: C, dur: number, speed: number, dmg: number)
	transform(c, dur, speed, dmg)
	c.ball.highRiskBuff = true
end
-- ความเร็วของบอลขาลงระหว่างบัฟ: เพดานคือ BallMax ของด่าน x1.15 แต่ไม่ช้ากว่าความเร็วเดิมของท่า
function HeroPowers.RiskSpeed(ball: any, speed: number, ballMax: number): number
	if not ball.highRiskBuff or ball.vz <= 0 then
		return speed
	end
	return max(speed, min(speed * HeroPowers.RISK_FALL, ballMax * HeroPowers.RISK_FALL_CAP))
end

-- หาจุดศูนย์กลางของกลุ่มบล็อกที่หนาแน่นที่สุดในรัศมี r (PolearmFighter Q, TriplePirate and CrimsonMoon A6)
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

-- What an awakened R leaves for afterwards: `n` blows out of the air, each on a thick cluster of what still stands,
-- `first` seconds after the match runs on. `spread`: each on a cluster of its own, as long as there are any.
local function aftermath(c: C, kind: string, n: number, first: number, gap: number, fall: number, r: number, dmg: number, spread: boolean?)
	local stay = inPlay(c)
	lasting(stay, "aftermath", first + gap * n + fall)
	local taken: { [any]: boolean } = {}
	for i = 1, n do
		later(stay, RELEASE + first + (i - 1) * gap, function()
			local list = live(stay)
			local fresh = {}
			for _, b in list do
				if not taken[b] then
					table.insert(fresh, b)
				end
			end
			local x, z = densestCluster(spread and #fresh > 0 and fresh or list, r)
			if not x or not z then
				return -- a clean street
			end
			for _, b in list do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= r * r then
					taken[b] = true
				end
			end
			fx(stay, kind, x, z, { Radius = r, Time = fall, Index = i, Launch = true })
			later(stay, fall, function()
				for _, b in live(stay) do
					if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= r * r then
						c.e:DamageBlock(b, dmg, c.pl, true)
						if not c.e.running then
							return
						end
					end
				end
			end)
		end)
	end
end

local cast: { [string]: (C) -> () } = {}

------------------------------------------------------------------ กติกาบอลเลยไม้ / บินเอง / ม่านกันตก
-- ท่าสายเซฟโดยตรง มีแค่สามท่านี้ที่ดึงบอลซึ่งเลยไม้ไปแล้วกลับขึ้นมาได้
local SAVERS: { [string]: boolean } = { TailwindRescue = true, SpiralVoidPull = true, PositionSwap = true }
local PAST_Z = GameConfig.PADDLE_Z + 1
-- บอลเลยไม้ไปแล้วและกำลังตก
function HeroPowers.PastPaddle(ball: any): boolean
	return ball.z > PAST_Z and ball.vz > 0
end

-- ร่างที่ตั้ง homing ไว้ตรง ๆ ใน BreakoutEngine
local HOMING_FORMS: { [string]: boolean } = { BandanaDashSlash = true, SwordTornado = true, PhantomNineBlades = true, StretchPunchChain = true, InflatedGiantForm = true }
-- โหนสลิงข้ามบล็อก (skipBlocks) และบอลยักษ์ที่กำลังร่วงหลังต่อยบอส (giantFall) ก็นับว่าบินเอง
-- บอลบินเอง / ล็อกเส้นทาง ผู้เล่นไม่ต้องใช้ไม้รับ (ร่างบัฟที่ยังต้องรับเองไม่นับ)
function HeroPowers.AutoFlight(ball: any, now: number): boolean
	return ball.strike ~= nil or ball.wire ~= nil or ball.orbitLoop ~= nil or ball.figure8 ~= nil
		or ball.thunderVertical ~= nil or ball.bladeDance ~= nil
		or ball.skipBlocks == true or ball.giantFall == true and ball.vz > 0
		or ball.homingUntil ~= nil and now < ball.homingUntil
		or HOMING_FORMS[ball.transformBehavior] == true
end

-- ร่างสกิลจบ: คงความเร็วเดิมแต่หันบอลลงหาไม้ ให้ลงจริงไม่วิ่งขวาง
local DROP_DOWN = 0.7 -- สัดส่วนความเร็วแนวดิ่งขั้นต่ำ
function HeroPowers.DropToPaddle(ball: any)
	local spd = max(1, sqrt(ball.vx * ball.vx + ball.vz * ball.vz))
	local down = max(abs(ball.vz), spd * DROP_DOWN)
	ball.vx = (ball.vx < 0 and -1 or 1) * sqrt(max(0, spd * spd - down * down))
	ball.vz = down
end

-- WallBreaker Q: บอลยักษ์โดนบอสแล้วร่วงบดบล็อกลงมาจนถึงไม้ ไม่เด้งค้างอยู่ในซอกหน้าบอส
function HeroPowers.GiantFall(ball: any)
	if ball.transformBehavior == "LightningGiantForm" then
		HeroPowers.DropToPaddle(ball)
		ball.giantFall = true
	end
end

-- ม่านกันตกของผู้ร่ายหนึ่งคนมีได้ทีละอัน: ร่ายซ้ำต่อเวลาและเติมจำนวนเซฟได้ไม่เกินเพดานเดิม ไม่ซ้อน
local function raiseGuard(c: C, key: string, dur: number, cap: number)
	local saves = c.e.powers[key] or {}
	c.e.powers[key] = saves
	local now, till = c.e.clock:Now(), untilT(c, dur)
	for i = #saves, 1, -1 do
		local s = saves[i]
		if now >= s.untilT then
			table.remove(saves, i)
		elseif s.c.pl == c.pl then
			s.untilT, s.left, s.c = max(s.untilT, till), cap, c
			return
		end
	end
	table.insert(saves, { untilT = till, left = cap, saved = {}, c = c }) -- saved: ball id -> when
end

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
local function chain(c: C, n: number, dmg: number, gap: number, kind: string, struck: ((any) -> ())?)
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
			if struck then
				struck(b)
			end
		end)
	end
	later(c, #path * gap + 0.08, function()
		local bx, bz = along(c, 1)
		fx(c, kind, x, z, { To = world(c, bx, bz) })
	end)
end
local function swarm(c: C, n: number, dur: number, spread: number, rush: boolean?)
	for i = 1, n do
		local b = c.e:CreateBall(c.ball.x, c.ball.z, (i - (n + 1) / 2) / n * spread, -0.8, true, c.pl, untilT(c, dur), c.color)
		if b then
			b.curl = true -- bends towards the boss, see Step
			b.awRush = rush and c or nil -- see HeroPowers.CloneExpired
		end
	end
end
local BURN = Color3.fromHex("A8746A") -- the Polearm Fighter's steel in R
local BLUE, FIRE, INK = Color3.fromHex("41C3FF"), Color3.fromHex("FF7D23"), Color3.fromHex("1A1024")
local MINT = Color3.fromHex("9AF5D6") -- the chef's emerald fire

-- the avenger's black fire: whatever it has touched is hurt more by everybody, see HeroPowers.MarkedHit
local function blackEye(c: C, list: { any })
	local time = aw(c).BlackEye
	if not time then
		return
	end
	local now, points = c.e.clock:Now(), {}
	for _, b in list do
		if not b.destroyed then
			b.awEyeUntil, b.awEyeMult = now + time, aw(c).BlackEyeMult
			if now >= (b.awEyeShown or 0) then
				b.awEyeShown = now + time
				table.insert(points, world(c, b.x, b.z))
			end
		end
	end
	if #points > 0 then
		emit(c.e, "Power", { Kind = "aweye", Color = c.color, Time = time, Points = points, Position = points[1], Launch = true })
	end
end

------------------------------------------------------------------ TriplePirate: three swords, then nine
function cast.BandanaTripleSlash(c)
	-- ฟันครบ 3 เป้า (หรือหมด 2.5 วิ) แล้วจบร่างทันที บอลร่วงลงหาไม้ ดู BreakoutEngine
	transform(c, aw(c).SlashTime or 2.5, 1.75, 1.2)
	c.ball.transformHitsLeft, c.ball.piercing = aw(c).SlashHits or 3, true
end
function cast.BladeCyclone(c)
	transform(c, 4.5, 0.95, 1.6)
	c.ball.transformRadius = aw(c).CycloneRadius or 6
end
function cast.PhantomNineBlade(c)
	ult(c)
	if c.e.running then
		transform(c, 4.5, 1.3, 1.6)
		c.ball.piercing = true
		local time = aw(c).BladeTime or 4.5
		swarm(c, aw(c).BladeClones or 6, time, 2)
		if aw(c).ShadowBlades then -- once the last clone is gone
			aftermath(c, "awblade", aw(c).ShadowBlades, time + 0.1, 0.22, 0.26, 6, 3)
		end
	end
end

------------------------------------------------------------------ Sun God: rubber
local BLINK_REST = 0.15 -- seconds he stands after a blow, see "the blink form"
-- Steam pumped: until the form ends the ball does not roll, it blinks from one blow to the next (see "the blink form").
-- The flight at the boss is the first blink. `transformHitsLeft` blows land with the form's strength, later ones plain.
function cast.StretchPunchChain(c)
	transform(c, 4 + (aw(c).FormTime or 0), 1.4, 1.5)
	c.ball.transformHitsLeft, c.ball.blinkAt, c.ball.blinkTo, c.ball.blinkRound = aw(c).PunchHits or 9, c.e.clock:Now() + BLINK_REST, nil, 0 -- it waits for its first blow
end
local function giant(c: C, time: number, shock: number, size: number, speed: number)
	transform(c, time, speed, 2)
	local b = c.ball
	b.transformRadius = shock
	b.radius = b.baseRadius * size
	b.part.Size = Vector3.one * b.radius * 2
	-- grow away from the rails so the first frame is not already a bounce
	b.x = math.clamp(b.x, -c.e.halfWidth + b.radius + 0.1, c.e.halfWidth - b.radius - 0.1)
	b.z = math.clamp(b.z, -c.e.halfDepth + b.radius + 0.1, GameConfig.PADDLE_Z - b.radius - 2)
end
function cast.InflatedGiantForm(c)
	-- บอลยักษ์วาร์ปฉับไวจังหวะเดียวกับ Q (ดู "the blink form") เร็วเท่ากัน แต่ลูกใหญ่กว่าจึงรับง่ายกว่า
	giant(c, 5 + (aw(c).FormTime or 0), 11 * (aw(c).GiantShock or 1), aw(c).GiantSize or c.sk.RadiusMult, 1.4)
	c.ball.blinkAt, c.ball.blinkTo, c.ball.blinkRound = c.e.clock:Now() + BLINK_REST, nil, 0
	c.ball.awPush = aw(c).GiantShock ~= nil -- see HeroPowers.ShockPush
	c.e:TriggerBalloonShockwave(c.ball)
end
function cast.SkyfallGiantFist(c)
	-- the fist lands on the boss; only what stands under the shockwave goes with it
	local r = aw(c).SkyRadius or 20
	if aw(c).LaughTime then -- the flight at the boss is over: he stays a giant, laughing
		c.ball.strikeAfter = function()
			local g: C = table.clone(c)
			g.sk = table.clone(c.sk)
			g.sk.Behavior, g.color = "InflatedGiantForm", Awakening.Heroes.RubberCaptain.Color
			giant(g, aw(c).LaughTime, aw(c).LaughShock, aw(c).GiantSize, 0.9)
			c.ball.awLaugh = true -- a wave for each block, not for kerbs and the boss
			c.ball.z = max(c.ball.z, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + c.ball.radius + 0.1)
			fx(g, "awlaugh", c.ball.x, c.ball.z, { Radius = 8 })
		end
	end
	if sweep(c, 3, function(b)
		return (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 <= r * r
	end) then
		ult(c)
	end
end

------------------------------------------------------------------ BlindfoldMage: pull, push, erase
function cast.AzureVortex(c)
	local dur, r = aw(c).VortexTime or 3.4, aw(c).VortexRadius or 16
	local left = max(0, dur - c.e.clock.frozen) -- it opens during the scene, like its picture
	table.insert(c.e.singularities, { x = c.x, z = c.z, radius = r, untilT = untilT(c, left), tickAt = 0, owner = c.pl, mult = aw(c).SkillDmgMult * (c.sk.BlockShare or 1) })
	emit(c.e, "Singularity", { Position = world(c, c.x, c.z) + Vector3.new(0, 3, 0), Radius = r, Duration = dur })
	c.e.powers["awlimit" .. c.pl.UserId] = aw(c).Limitless and { x = c.x, z = c.z, at = c.e.clock:Now() } or nil
	for i = 1, aw(c).VortexCrush or 5 do -- it opens at the boss's feet, so he is crushed as well
		later(c, i * 0.4, function()
			boss(c, 14 * c.pow)
		end)
	end
end
-- Blue out of the vortex, red out of his hand: they meet halfway, and there is nothing left there.
local function limitless(c: C)
	local key = "awlimit" .. c.pl.UserId
	local blue = c.e.powers[key]
	c.e.powers[key] = nil
	if not blue or not aw(c).Limitless or c.e.clock:Now() - blue.at > aw(c).Limitless then
		return
	end
	local stay, fly = inPlay(c), 0.36
	later(stay, RELEASE, function()
		local x, z, r = (blue.x + c.x0) / 2, (blue.z + c.z0) / 2, aw(c).LimitlessRadius
		fx(stay, "awlimit", x, z, { From = world(c, c.x0, c.z0), To = world(c, blue.x, blue.z), Radius = r, Time = fly, Launch = true })
		later(stay, fly, function()
			for _, b in live(stay) do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= r * r then
					c.e:DamageBlock(b, aw(c).LimitlessDmg, c.pl, true)
					if not c.e.running then
						return
					end
				end
			end
		end)
	end)
end
function cast.CrimsonBurst(c)
	local thrown = {}
	local r = aw(c).PushRadius or 18
	for _, b in live(c) do
		local dx, dz = b.x - c.x, b.z - c.z
		local d = max(0.5, sqrt(dx * dx + dz * dz))
		if d <= r then
			local push = 14 * (1 - d / r * 0.6)
			move(c, b, b.x + dx / d * push, b.z + dz / d * push)
			table.insert(thrown, b)
		end
	end
	for _, b in thrown do
		hit(c, b, 2)
	end
	boss(c, 140 * c.pow)
	limitless(c)
end
function cast.VioletErasure(c)
	local wide = aw(c).ErasureWidth or 10
	-- the sphere erases the lane it really flies through: ball to boss
	local dx, dz = BOSS.X - c.e.arenaOrigin.X - c.x0, BOSS.Z - c.e.arenaOrigin.Z - c.z0
	local len = max(0.01, dx * dx + dz * dz)
	if sweep(c, 99, function(b)
		local k = math.clamp(((b.x - c.x0) * dx + (b.z - c.z0) * dz) / len, 0, 1)
		return (b.x - c.x0 - dx * k) ^ 2 + (b.z - c.z0 - dz * k) ^ 2 <= wide * wide
	end) then
		ult(c)
	end
end

------------------------------------------------------------------ Black Leg: kicks
function cast.BlazingHeelCrush(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, aw(c).KickWidth or 2.4, 3, "kick")
	for i = 1, 4 do
		later(c, i * 0.06, function()
			local fxX, fxZ = along(c, i / 5)
			fx(c, "flame", fxX, fxZ)
		end)
	end
	boss(c, 60 * c.pow)
end
function cast.BlueFlameSpinKick(c)
	local n = aw(c).SpinBursts or 7
	for i = 0, n - 1 do -- a spiral that opens while it walks up the lane
		later(c, i * 0.6 / (n - 1), function()
			local x, z = along(c, i / n)
			local a = i * 1.7
			x += math.cos(a) * (2 + i * 0.6)
			z += math.sin(a) * 2
			fx(c, "flame", x, z, { Color = i % 2 == 0 and c.color or aw(c).FxCore or MINT })
			boom(c, x, z, aw(c).SpinRadius or 5, 2)
		end)
	end
	boss(c, 75 * c.pow)
end
function cast.BlueFirestormPillar(c)
	-- however many there are, together they do the skill's BossDamage in the same time
	local n, wide = aw(c).Pillars or 5, aw(c).PillarRadius or 0
	for i = 1, n do
		later(c, (i - 1) * 0.64 / (n - 1), function()
			local x, z = along(c, i / n)
			fx(c, "pillar", x, z, { Radius = 4 + i + wide })
			circle(c, x, z, 5 + i + wide, 3)
			ult(c, i / (n * (n + 1) / 2))
		end)
	end
end

------------------------------------------------------------------ Blazing Fist Brother: fire
function cast.BlazingFist(c)
	local x, z = along(c, 1)
	throw(c, "GiantFist", c.x0, c.z0, x, z, { Time = 0.35, Size = 3.2, Fire = true, Tint = FIRE, Flip = true })
	rows(c, 2, 0.04)
	later(c, 0.33, function()
		boom(c, x, z, aw(c).FistRadius or 8, 2)
		boss(c, 60 * c.pow)
	end)
end
function cast.FlameBulletVolley(c)
	swarm(c, aw(c).Bullets or 8, aw(c).BulletTime or 5, 2.4)
	boss(c, 60 * c.pow)
end
function cast.MiniSunDrop(c)
	local x, z = along(c, 0.85)
	local outer, burns = aw(c).SunOuter or 30, aw(c).SunBurns or 3
	fx(c, "nova", x, z, { Radius = outer - 4 })
	for i = 1, 3 do
		later(c, (i - 1) * 0.16, function()
			circle(c, x, z, i == 3 and outer or i * 10, 3)
			ult(c, 0.25)
		end)
	end
	if aw(c).SecondSun then -- a small one stays over the middle of the blocks and burns in play time
		local stay: C = table.clone(c)
		stay.cast = 0
		local time, r = aw(c).SecondSun, aw(c).SecondSunRadius
		later(stay, RELEASE, function()
			fx(stay, "awsun", 0, MID_Z, { Radius = r, Duration = time, Launch = true })
		end)
		for second = 1, time do
			later(stay, RELEASE + second, function()
				for _, b in live(stay) do
					if b.x ^ 2 + (b.z - MID_Z) ^ 2 <= r * r then
						c.e:DamageBlock(b, 1, c.pl, true)
						if not c.e.running then
							return
						end
					end
				end
			end)
		end
	end
	for i = 1, burns do -- what is left keeps burning
		later(c, 0.6 + i * 0.45, function()
			for _, b in some(c, 6) do
				fx(c, "flame", b.x, b.z)
				hurt(c, b, 1)
			end
			ult(c, 0.25 / burns)
		end)
	end
end

------------------------------------------------------------------ Fox Spirit: clones, wind, the fox
function cast.MirrorCloneRush(c)
	swarm(c, aw(c).Clones or 8, aw(c).CloneTime or 7, 2.2, aw(c).CloneRush ~= nil)
	boss(c, 60 * c.pow)
end
function cast.SpiralBladeBurst(c)
	local x, z = along(c, 0.8)
	throw(c, "FX_Star", c.x0, c.z0, x, z, { Time = 0.3, Size = 4, Spin = 40, Tint = c.color, Glow = true })
	cut(c, c.x0, c.z0, x, z, 2.6, 2)
	for i = 1, 5 do
		later(c, 0.28 + i * 0.14, function()
			local r = 3 + i * 2 + (aw(c).SpiralWiden or 0) * i / 5
			fx(c, "ring", x, z, { Radius = r })
			circle(c, x, z, r, 2)
			boss(c, 18 * c.pow)
		end)
	end
end
function cast.FoxSpiritOrb(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, 5, 5, "beam")
	later(c, 0.18, function()
		local r = aw(c).FoxBlast or 14
		fx(c, "nova", x, z, { Radius = 8 + r })
		circle(c, x, z, r, 4)
		ult(c)
	end)
end

------------------------------------------------------------------ Crimson Eye Avenger: lightning and black fire
function cast.ChainLightningArc(c)
	local n = aw(c).ChainBlocks or 10
	chain(c, n, 4, 0.6 / n, "bolt", function(b) -- more blocks in the same time
		blackEye(c, { b })
	end)
	boss(c, 60 * c.pow)
end
function cast.EverblackFlame(c)
	local set = some(c, aw(c).BurnBlocks or 9)
	for _, b in set do
		tint(b, c.color)
	end
	for i = 0, (aw(c).BurnTicks or 6) - 1 do
		later(c, i * 0.55, function()
			for _, b in set do
				if not b.destroyed then
					fx(c, "flame", b.x, b.z, { Color = i % 2 == 0 and INK or c.color })
					hurt(c, b, 1)
				end
			end
			blackEye(c, set)
			boss(c, 16 * c.pow)
		end)
	end
end
function cast.StormforgedArrow(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, aw(c).ArrowWidth or 4.4, 5, "beam")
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
	-- First strike the boss directly with a lightning blade cut, clearing blocks along the narrow cut line
	local bx, bz = along(c, 1.0)
	fx(c, "bolt", c.x0, c.z0, { To = world(c, bx, bz) })
	fx(c, "ring", bx, bz, { Radius = 7 })
	for _, b in ipairs(c.e.blocks) do
		if not b.destroyed then
			local dx, dz = bx - c.x0, bz - c.z0
			local lenSq = dx * dx + dz * dz
			if lenSq > 1 then
				local t = math.clamp(((b.x - c.x0) * dx + (b.z - c.z0) * dz) / lenSq, 0, 1)
				local px, pz = c.x0 + dx * t, c.z0 + dz * t
				if (b.x - px) ^ 2 + (b.z - pz) ^ 2 <= 4.5 * 4.5 then
					hurt(c, b, 2)
				end
			end
		end
	end
	boss(c, 55 * c.pow)
	-- จากนั้นวาร์ปฟันซิกแซก 3 จังหวะ (หรือหมด 2.5 วิ) แล้วจบร่างทันที บอลร่วงลงหาไม้
	transform(c, aw(c).DashTime or 2.5, 1.9, 0.6 * c.pow)
	c.ball.transformHitsLeft, c.ball.piercing = aw(c).DashHits or 3, true
	c.ball.awWarp = aw(c).WarpStrike and c or nil -- see HeroPowers.EndForm
end
function cast.SpiralVoidPull(c)
	local x, z = along(c, 0.45)
	fx(c, "vortex", x, z, { Radius = 8, Time = 0.85 })
	-- Open a 20s bottom-line Kamui Warp Net behind the paddle (Z = 37.5):
	-- When any main ball (yours or a teammate's) slips past the paddle, it warps straight to in front of the Boss!
	raiseGuard(c, "_voidSaves", 20, 1)
	fx(c, "voidnet", 0, 37.5, { Radius = c.e.halfWidth, Duration = 20, Color = c.color })
	local list = {}
	for _, b in some(c, aw(c).VoidPull or 9) do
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
	local n, r = aw(c).Shuriken or 8, aw(c).ShurikenRadius or 6 -- more of them, in the same time and for the same BossDamage
	for i = 1, n do
		later(c, (i - 1) * 0.84 / (n - 1), function()
			local x, z = along(c, i / n)
			local side = i % 2 == 0 and 1 or -1
			x = math.clamp(x + side * 5 * (1 - i / (n + 1)), -c.e.halfWidth + 3, c.e.halfWidth - 3)
			throw(c, "FX_Star", c.x0 + side * 14, c.z0 + 6, x, z, { Time = 0.2, Size = 4.6, Spin = 34, Tint = c.color, Glow = true, High = 16 })
			later(c, 0.18, function()
				fx(c, "ring", x, z, { Radius = r })
				circle(c, x, z, r, 3)
				ult(c, 1 / n)
			end)
		end)
	end
end

------------------------------------------------------------------ Crimson Moon Legend: fire, the armored fox, stone
-- The wave runs down one lane, from the ball to the boss. What it passes burns there for BURN_TICKS beats: a block that
-- still stands (a point each beat), or the road where one stood. On each beat a flame lights the nearest block this fire
-- has not had yet, but the whole fire only BURN_BEAT of them a beat and BURN_MOST in all, no more than BURN_STEPS blocks
-- away from the lane, and nothing after BURN_SPREAD seconds. So it creeps outwards and always leaves the edges standing.
-- Client/CrimsonFX draws the flames: on every block with the attribute MoonBurn, and on the road for each "moonember".
local LANE_HALF = 6.5 -- of the lane, from its middle
local BURN_TICKS, BURN_GAP, BURN_REACH, BURN_SPREAD = 4, 0.85, 6.5, 4
local BURN_BEAT, BURN_MOST, BURN_STEPS = 3, 10, 2
-- drawn for one beat and a little more, so a flame on the road never outlives this one, whatever pauses the match
local function showEmber(flame: any)
	fx(flame.fire.c, "moonember", flame.x, flame.z, { Time = BURN_GAP * 1.3 })
end
local function addFlame(e: any, fire: any, x: number, z: number, steps: number, b: any?): any
	local flame = { b = b, x = x, z = z, at = e.clock:Now() + BURN_GAP, left = BURN_TICKS, steps = steps, fire = fire }
	e.powers._moonFlames = e.powers._moonFlames or {}
	table.insert(e.powers._moonFlames, flame)
	if not b then
		showEmber(flame)
	end
	return flame
end
local function catchFire(e: any, b: any, fire: any, steps: number)
	b.moonFire = fire
	b.moonBurn = addFlame(e, fire, b.x, b.z, steps, b)
	if b.part and b.part.Parent then
		b.part:SetAttribute("MoonBurn", true)
	end
end
local function spreadFire(e: any, flame: any, now: number)
	local fire = flame.fire
	if now >= fire.untilT or flame.steps >= BURN_STEPS or fire.lit >= BURN_MOST then
		return
	end
	if now >= fire.beatAt then
		fire.beatAt, fire.beatLeft = now + BURN_GAP * 0.95, BURN_BEAT
	elseif fire.beatLeft <= 0 then
		return
	end
	local best, bd = nil, BURN_REACH * BURN_REACH
	for _, o in ipairs(e.blocks) do
		local d = (o.x - flame.x) ^ 2 + (o.z - flame.z) ^ 2
		if d <= bd and not o.destroyed and not o.moonBurn and o.moonFire ~= fire then
			best, bd = o, d
		end
	end
	if best then
		fire.beatLeft -= 1
		fire.lit += 1
		catchFire(e, best, fire, flame.steps + 1)
	end
end
local function stepMoonFire(e: any, now: number)
	local flames = e.powers._moonFlames
	e.powers._moonFlames = nil -- whoever still burns signs in again
	for _, flame in flames do
		local b = flame.b
		if b and (b.destroyed or b.moonBurn ~= flame) then
			continue
		elseif b then
			flame.x, flame.z = b.x, b.z
		end
		local beat = now >= flame.at
		if beat then
			flame.at += BURN_GAP
			flame.left -= 1
			spreadFire(e, flame, now)
		end
		if flame.left > 0 then
			e.powers._moonFlames = e.powers._moonFlames or {}
			table.insert(e.powers._moonFlames, flame)
			if beat and not b then
				showEmber(flame)
			end
		elseif b then
			b.moonBurn = nil
			if b.part and b.part.Parent then
				b.part:SetAttribute("MoonBurn", nil)
			end
		end
		if beat and b then
			e:DamageBlock(b, 1, flame.fire.c.pl, true)
			if not e.running then
				return
			end
		end
	end
end
function cast.GreatFireWave(c)
	local bx, bz = along(c, 1)
	fx(c, "moonwave", c.x0, c.z0, { To = world(c, bx, bz), Time = 0.72, Wide = LANE_HALF * 2 })
	local fire = lasting(c, "moonfire", BURN_SPREAD)
	fire.lit, fire.beatAt, fire.beatLeft = 0, 0, 0
	local dx, dz = bx - c.x0, bz - c.z0
	local long = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / long, dz / long
	local met = {}
	for i = 1, 8 do
		later(c, (i - 1) * 0.09, function()
			local hit = {}
			for _, b in ipairs(c.e.blocks) do
				local x, z = b.x - c.x0, b.z - c.z0
				local ahead = x * dx + z * dz
				if not b.destroyed and not met[b] and ahead >= 0 and ahead <= long * i / 8 and abs(x * dz - z * dx) <= LANE_HALF then
					met[b] = true
					table.insert(hit, b)
				end
			end
			for _, b in hit do
				if b.destroyed then -- a bomb beside it was quicker
					continue
				end
				c.e:DamageBlock(b, 1, c.pl, true)
				if not c.e.running then
					return
				elseif b.destroyed then
					addFlame(c.e, fire, b.x, b.z, 0)
				else
					catchFire(c.e, b, fire, 0)
				end
			end
		end)
	end
	boss(c, 65 * c.pow)
end
-- the nine-tailed fox in its armor charges down the lane: one cut of its twin blades per step
function cast.TimberSerpent(c)
	local lx, lz = c.x0, c.z0
	local n, r = aw(c).SerpentParts or 8, aw(c).SerpentRadius or 4.6
	for i = 1, n do
		later(c, (i - 1) * 0.7 / (n - 1), function() -- a longer one is no slower
			local x, z = along(c, i / n)
			x = math.clamp(x + math.sin(i * 1.6) * 6 * (1 - i / (n + 1)), -c.e.halfWidth + 3, c.e.halfWidth - 3)
			fx(c, "foxslash", lx, lz, { To = world(c, x, z), Radius = r, Index = i, Last = i == n })
			lx, lz = x, z
			circle(c, x, z, r, 3)
			boss(c, 11 * c.pow)
		end)
	end
end
local METEOR_GAP = 1.9 -- seconds between the two: Client/AnimeScenesCrimsonMoon shows him asking about the second one
function cast.TwinMeteorFall(c)
	for i, k in { 0.5, 1 } do -- the first lands on the street, the second on whoever is still standing
		later(c, (i - 1) * METEOR_GAP, function()
			local x, z = along(c, k)
			local r = aw(c).MeteorRadius or 14
			local off = i == 2 and aw(c).SplitMeteor or 0
			for _, side in off > 0 and { -1, 1 } or { 0 } do -- split, it comes down on both sides of the boss
				fx(c, "nova", x + side * off, z, { Radius = (i == 1 and 4 or side == 0 and 14 or 8) + r })
				fx(c, "breaker", x + side * off, z, { Radius = r - 1 })
				circle(c, x + side * off, z, r, 4)
				ult(c, i == 1 and 0.4 or side == 0 and 0.6 or 0.3)
			end
		end)
	end
	if aw(c).MiniMeteors then
		aftermath(c, "awmeteor", aw(c).MiniMeteors, 0.5, 0.35, 0.5, 6, 3, true)
	end
end

------------------------------------------------------------------ Tattooed Curse Tyrant: cuts
local function crossCut(c: C, k: number)
	local x, z = along(c, k)
	cut(c, x - 9, z + 5, x + 9, z - 5, 2, 3, "cut")
	later(c, 0.09, function()
		cut(c, x + 9, z + 5, x - 9, z - 5, 2, 3, "cut")
	end)
end
function cast.InvisibleCrossCut(c)
	crossCut(c, 0.3)
	if aw(c).SecondCross then
		later(c, 0.12, function()
			crossCut(c, aw(c).SecondCross)
		end)
	end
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
		local r = aw(c).ArrowBlast or 15
		fx(c, "nova", x, z, { Radius = r + 2 })
		circle(c, x, z, r, 3)
		boss(c, 85 * c.pow)
	end)
end
-- A storm of small hits: `march` of them down the street, then SHRINE_BOSS on the boss.
local SHRINE_BOSS, SHRINE_TIME = 23, 3
function cast.CursedShrine(c)
	local march, wide = aw(c).ShrineMarch or 14, aw(c).ShrineWidth or 1.2
	local n = march + SHRINE_BOSS
	for i = 1, n do -- faster and faster
		later(c, SHRINE_TIME * ((i - 1) / (n - 1)) ^ 0.85, function()
			if i <= march then -- down the street, through the blocks
				local x, z = along(c, (i - 0.5) / march)
				local a = rng:NextNumber(-0.9, 0.9)
				local dx, dz = math.cos(a) * 11, math.sin(a) * 11
				cut(c, x - dx, z - dz, x + dx, z + dz, wide, 2, "cut")
			else -- then all of them on the boss
				local x, z = along(c, 1)
				fx(c, "slay", x, z, { Last = i == n })
			end
			ultPart(c, (i - 1) / n, i / n)
		end)
	end
	local more = aw(c).ShrineAfter
	if more then -- the shrine stands open until the last of its cuts, and a few more
		local first = max(0, SHRINE_TIME - c.e.clock.frozen) + 0.15
		launch(c, "awdomain", { Duration = first + more * 0.17 + 0.5 })
		aftermath(c, "awshrine", more, first, 0.17, 0.12, 5, 2, true)
	end
end

------------------------------------------------------------------ Black Flash: impact
function cast.DelayedEchoPunch(c)
	riskBuff(c, aw(c).EchoTime or 6, 1.15, (aw(c).EchoMult or 1.4) * c.pow)
	lasting(c, "divergent", aw(c).EchoTime or 6)
	boss(c, 30 * c.pow)
end
function cast.DarkSparkCombo(c)
	local n = aw(c).ComboHits or 4
	for i = 1, n do
		later(c, (i - 1) * 0.48 / (n - 1), function()
			local x, z = along(c, i / n)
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
		local r = aw(c).StrikeRadius or 13
		fx(c, "darkspark", x, z, { Radius = r + 3 })
		circle(c, x, z, r, 5)
		ult(c)
	end)
end

------------------------------------------------------------------ Shadow Beast Summoner: shikigami
function cast.TwinShadowWolves(c)
	local n, r = aw(c).WolfSteps or 5, aw(c).WolfRadius or 3.6
	for d = 0, 1 do
		local lx, lz = c.x0 + (d == 0 and -3 or 3), c.z0
		for i = 1, n do
			later(c, (i - 1) * 0.48 / (n - 1) + d * 0.06, function() -- more steps in the same time
				local x, z = along(c, i / n)
				x += (d == 0 and -1 or 1) * (i % 2 == 0 and 4 or 1.5) * (1 - i / (n + 1))
				throw(c, d == 1 and "P_WolfPale" or "P_Wolf", lx, lz, x, z, { Time = 0.13, Size = 1, Leap = 3 })
				lx, lz = x, z
				circle(c, x, z, r, 3)
			end)
		end
	end
	later(c, 0.6, function()
		boss(c, 60 * c.pow)
	end)
	if aw(c).ThirdBeast then -- out of his shadow as the match runs on, right through the middle
		local stay, step = inPlay(c), 0.11
		later(stay, RELEASE, function()
			local points = { world(c, c.x0, c.z0) }
			for i = 1, n do
				local x, z = along(c, i / n)
				points[i + 1] = world(c, x, z)
				later(stay, i * step, function()
					circle(stay, x, z, r, 3)
				end)
			end
			fx(stay, "awwolf", c.x0, c.z0, { Points = points, Step = step, Radius = r, Launch = true })
		end)
	end
end
function cast.ThunderbirdStrike(c)
	local r = aw(c).BirdRadius or 5
	throw(c, "P_Thunderbird", c.x0, c.z0 + 6, BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z - 6, { Time = 0.95, Size = 2.2, High = 15, Low = 17 })
	for i = 1, 7 do
		later(c, i * 0.12, function()
			local x, z = along(c, i / 7)
			x += (i % 2 == 0 and 3 or -3) * (1 - i / 7)
			fx(c, "sky", x, z, { Radius = r })
			circle(c, x, z, r, 2)
			boss(c, 13 * c.pow)
		end)
	end
end
function cast.EightTurnWheelGuardian(c)
	local n = aw(c).WheelTurns or 8
	for i = 1, n do
		later(c, (i - 1) * 1.05 / (n - 1), function()
			local x, z = along(c, i / n)
			local turn = i * 8 / n -- of the eight: more turns are finer, not longer
			local more = i == n and aw(c).WheelLast or 0
			fx(c, "ring", x, z, { Radius = 3 + turn + more })
			circle(c, x, z, 3 + turn * 0.9 + more, turn < 5 and 1 or 3) -- it adapts: later turns hit harder
			ultPart(c, i * (i - 1) / (n * (n + 1)), i * (i + 1) / (n * (n + 1)))
		end)
	end
end

------------------------------------------------------------------ Green Spark Heir
function cast.DarkTendrilPull(c)
	local x, z = along(c, 0.3)
	local list = {}
	for i, b in some(c, aw(c).TendrilPull or 7) do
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
		boom(c, x, z, aw(c).TendrilRadius or 9, 4)
		boss(c, 45 * c.pow)
	end)
end
function cast.StoredPowerFingerFlick(c)
	local n = aw(c).Flicks or 3
	for i = 0, n - 1 do
		later(c, i * 0.32 / (n - 1), function()
			local x, z = along(c, 1)
			cut(c, c.x0, c.z0, x, z, 2 + i + (aw(c).FlickWiden or 0), 1 + i, "echo")
			boss(c, 18 * c.pow)
		end)
	end
end
function cast.FullPowerGalePunch(c)
	local x, z = along(c, 1)
	fx(c, "breaker", c.x0, c.z0, { Radius = 12 })
	local wide = aw(c).GaleWidth or 9
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = wide });
	(c :: any).lane = LANE * wide / 9 -- a wider wind also reaches further to the sides
	rows(c, 4, 0.05)
	if aw(c).FullPowerTime then -- once the flight at the boss is over the fist stays
		c.ball.strikeAfter = function()
			transform(c, aw(c).FullPowerTime, 1.15, aw(c).FullPowerMult)
			fx(c, "awfist", c.ball.x, c.ball.z, { Radius = 7, BallId = c.ball.id })
		end
	end
	later(c, 0.36, function()
		fx(c, "nova", x, z, { Radius = 18 })
		ult(c)
	end)
end

------------------------------------------------------------------ Golden Smile Champion
function cast.UpdraftPunch(c)
	local x, z = along(c, 1)
	local wide = aw(c).GustWidth or 6
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = wide });
	(c :: any).lane = LANE * wide / 6 -- a wider wind also reaches further to the sides
	rows(c, 2, 0.035)
	later(c, 0.3, function()
		boss(c, 70 * c.pow)
	end)
end
function cast.CrossChopAirburst(c)
	local x, z = along(c, 0.6)
	local wide = aw(c).ChopWidth or 2.4
	cut(c, x - 10, z + 8, x + 10, z - 8, wide, 4, "cut")
	cut(c, x + 10, z + 8, x - 10, z - 8, wide, 4, "cut")
	later(c, 0.14, function()
		boom(c, x, z, aw(c).ChopBlast or 8, 3)
		boss(c, 75 * c.pow)
	end)
end
function cast.AllOutFinalPunch(c)
	local x, z = along(c, 1)
	throw(c, "GiantFist", x, z + 16, x, z, { Time = 0.22, Size = 6, High = 24, Tint = c.color, Fire = true, Flip = true })
	local wide, r = aw(c).SmashWidth or 12, aw(c).SmashRadius or 14
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = wide });
	(c :: any).lane = LANE * wide / 12
	rows(c, 4, 0.05)
	later(c, 0.22, function()
		fx(c, "breaker", x, z, { Radius = r + 1 })
		fx(c, "nova", x, z, { Radius = r + 12 })
		circle(c, x, z, r, 5)
		ult(c)
	end)
	if aw(c).SmileEnergy then -- nobody has to be afraid any more
		local stay = inPlay(c)
		later(stay, RELEASE + 0.1, function()
			for _, pState in c.e.playerStates or {} do
				pState.energy = min(GameConfig.ENERGY_MAX, pState.energy + aw(c).SmileEnergy)
				fx(stay, "awsmile", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 5, Launch = true })
			end
			if not c.e.playerStates then -- the practice street has no shields
				fx(stay, "awsmile", c.ball.x, c.ball.z, { Radius = 5, Launch = true })
			end
		end)
	end
end

------------------------------------------------------------------ Blast Palm Hothead
function cast.ArmorPiercingBlast(c)
	local x, z = along(c, 1)
	cut(c, c.x0, c.z0, x, z, aw(c).PierceWidth or 1.8, 3, "beam")
	local n = aw(c).PierceBursts or 4
	for i = 1, n do
		later(c, i * 0.24 / n, function()
			local px, pz = along(c, i / n)
			boom(c, px, pz, 4, 1)
		end)
	end
	boss(c, 55 * c.pow)
end
function cast.StunGrenade(c)
	local r, mid = aw(c).GrenadeRadius or 11, aw(c).MidGrenade
	local spots = mid and { 0.2, mid, 0.9 } or { 0.2, 0.9 }
	for i, k in spots do
		later(c, (i - 1) * 0.22 / (#spots - 1), function()
			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = r + 1 })
			circle(c, x, z, r, 2)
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
		local r = aw(c).DiveRadius or 15
		fx(c, "nova", x, z, { Radius = r + 11 })
		circle(c, x, z, r, 4)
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
-- Both poles at once: every block that was lit bursts into cold. Whoever stands next to one freezes and is hurt, once.
local function frostBurst(c: C, lit: { any })
	local r = aw(c).FrostBurst
	if not r or #lit == 0 then
		return
	end
	local stay = inPlay(c)
	later(stay, RELEASE + 0.05, function()
		local points, cold = {}, {}
		for _, a in lit do
			table.insert(points, world(c, a.x, a.z))
		end
		for _, b in live(stay) do
			for _, a in lit do
				if a ~= b and (b.x - a.x) ^ 2 + (b.z - a.z) ^ 2 <= (r + BODY) ^ 2 then
					table.insert(cold, b)
					break
				end
			end
		end
		fx(stay, "awfrost", 0, 0, { Points = points, Radius = r, Launch = true })
		for _, b in cold do
			if not b.destroyed then
				if not b.frozen then
					freeze(stay, b)
				end
				c.e:DamageBlock(b, 1, c.pl, true)
				if not c.e.running then
					return
				end
			end
		end
	end)
end
function cast.SkywardIceSpikes(c)
	for i = 1, 7 do
		later(c, (i - 1) * 0.05, function()
			local x, z = along(c, i / 7)
			fx(c, "spike", x, z, { Color = ICE, Radius = 3 + i * 0.6 })
			circle(c, x, z, 3, 1)
		end)
	end
	for _, b in some(c, aw(c).IceBlocks or 16) do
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
		local lit = {}
		for _, b in live(c) do
			if b.frozen then
				fx(c, "flame", b.x, b.z)
				if not b.destroyed and inLane(c, b) then
					table.insert(lit, b)
				end
				hurt(c, b, aw(c).HeatDmg or 5)
			end
		end
		boss(c, 90 * c.pow)
		frostBurst(c, lit)
	end)
end
function cast.FrostFlameFlash(c)
	for _, b in aw(c).FreezeAll and live(c) or some(c, 24) do
		freeze(c, b)
	end
	local lit, seen = {}, {}
	for i = 1, 4 do
		later(c, i * 0.14, function()
			local x, z = along(c, i / 4)
			fx(c, "spike", x, z, { Color = ICE, Radius = 6 })
			fx(c, "flame", x + 3, z, { Color = i % 2 == 0 and BLUE or FIRE })
			for _, b in live(c) do
				if not seen[b] and inLane(c, b) and (b.x - x) ^ 2 + (b.z - z) ^ 2 <= 6 * 6 then
					seen[b] = true
					table.insert(lit, b)
				end
			end
			circle(c, x, z, 6, 3)
			ult(c, 0.12)
		end)
	end
	later(c, 0.72, function()
		local x, z = along(c, 1)
		local r = aw(c).FlashRadius or 13
		fx(c, "nova", x, z, { Radius = r + 11 })
		circle(c, x, z, r, 4)
		ult(c, 0.52)
		frostBurst(c, lit)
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
-- SpinningCaptain R: ปลายสลิงเส้นถัดไป สลับระหว่างตึกข้างทาง (ซ้าย/ขวา) กับตัวบอส
local function odmTarget(e: any, ball: any): (number, number)
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	ball.odmOut = not ball.odmOut
	if not ball.odmOut then
		return bx, bz
	end
	ball.odmSide = -(ball.odmSide or (ball.vx > 0 and -1 or 1))
	return ball.odmSide * (e.halfWidth - ball.radius - 1), bz + HALF.Z + 14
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
local function damageSegment(c: any, ax: number, az: number, bx: number, bz: number, halfW: number, dmg: number)
	local dx, dz = bx - ax, bz - az
	local len = max(0.01, dx * dx + dz * dz)
	sweep(c, dmg, function(b)
		local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / len, 0, 1)
		return (b.x - ax - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= (halfW + 1.6) ^ 2
	end)
end

-- The same line as an awakening draws it: exactly `dmg`, on each block in the moment the head of it gets there.
local function segment(c: C, ax: number, az: number, bx: number, bz: number, halfW: number, dmg: number, fly: number)
	local dx, dz = bx - ax, bz - az
	local len = max(0.01, dx * dx + dz * dz)
	for _, b in live(c) do
		local k = math.clamp(((b.x - ax) * dx + (b.z - az) * dz) / len, 0, 1)
		if (b.x - ax - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= (halfW + BODY) ^ 2 then
			later(c, fly * k, function()
				if not b.destroyed then
					c.e:DamageBlock(b, dmg, c.pl, true)
				end
			end)
		end
	end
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
		untilT = untilT(c, aw(c).HookTime or 1.2), speed = max(GameConfig.BALL_BASE_SPEED, c.ball.speed) * 1.6,
		hit = {},
	}
	aimBallToward(c.ball, tx, tz, 1.6)
	-- he rides the wire into the boss himself
	local bx, bz = along(c, 1.0)
	boss(c, 60 * c.pow)
	fx(c, "cut", bx - 5, bz + 2, { To = world(c, bx + 5, bz - 2), Width = 2.0 })
end

-- awakened: blades of shadow go round the ball for as long as this form lasts, see HeroPowers.Step
local function twinBlades(c: C, dur: number)
	local r = aw(c).TwinBlades
	if r then
		c.ball.twinBlades = { c = c, r = r, mode = c.ball.transformBehavior, nextTick = c.e.clock:Now() + 0.5 }
		launch(c, "awtwin", { Radius = r, Duration = dur, BallId = c.ball.id })
	end
end

function cast.SpinningSlash(c)
	-- หมุนเป็นใบมีด 5 วิ ความเร็ว ×1.2 ดาเมจ ×1.4 โหนสลิงข้ามบล็อก ชนผนังแล้วยิงสลิงดึงตัวเข้าหาบอส (ดู WallBounce)
	local dur = aw(c).SpinTime or 5
	transform(c, dur, 1.2, aw(c).SpinMult or 1.4)
	c.ball.piercing, c.ball.skipBlocks = true, true
	twinBlades(c, dur)
	launch(c, "ring", { Radius = 6 })
	local bx, bz = along(c, 1.0)
	launch(c, "wire", { To = world(c, bx, bz), Time = 0.5 })
	boss(c, 75 * c.pow)
	fx(c, "cut", bx - 6, bz + 3, { To = world(c, bx + 6, bz - 3), Width = 2.2 })
end

function cast.SpinningSlashBarrage(c)
	-- โหมดจริงจัง 4.5 วิ ความเร็ว ×1.5 ดาเมจ ×1.7 โหนสลิงข้ามบล็อก สลับปักตึกซ้ายขวากับบอสทุก 0.6 วิ (ดู odmTarget) + ฟันบอส 10% ทุก 0.9 วิ
	local dur = aw(c).BarrageTime or 4.5
	transform(c, dur, 1.5, 1.7)
	c.ball.piercing, c.ball.skipBlocks, c.ball.odmSide, c.ball.odmOut = true, true, nil, nil
	twinBlades(c, dur)
	c.ball.homingUntil = untilT(c, dur)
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
			ult(c, aw(c).BossSlice or 0.1)
		end)
	end
end

------------------------------------------------------------------ Wall Scouts: WallBreaker
function cast.LightningGiantForm(c)
	-- สายฟ้าแปลงร่างสีเหลือง บอลใหญ่ ×1.35 นาน 5 วิ ดาเมจ ×1.8 ความเร็ว ×0.9
	transform(c, aw(c).GiantTime or 5, 0.9, 1.8)
	local b = c.ball
	b.radius = b.baseRadius * (aw(c).GiantSize or c.sk.RadiusMult or 1.35)
	b.part.Size = Vector3.one * b.radius * 2
	-- บอลอยู่หน้าบอสตรงจุดที่ไททันต่อย ไม่กลับไปที่เดิม (แบบเดียวกับ BlinkStep)
	HeroPowers.EndStrike(b)
	local bossX, bossZ = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	b.x = math.clamp(bossX, -c.e.halfWidth + b.radius + 0.2, c.e.halfWidth - b.radius - 0.2)
	b.z = math.clamp(bossZ + HALF.Z + b.radius + 1.5, -c.e.halfDepth + b.radius + 0.2, GameConfig.PADDLE_Z - b.radius - 2)
	b.part.Position = c.e.arenaOrigin + Vector3.new(b.x, b.radius + 0.25, b.z)
	aimBallToward(b, bossX, bossZ, 1.0)
	fx(c, "sky", b.x, b.z, { Radius = 8, Color = Color3.fromHex("F5D64A") })
	-- หมัดไททันเข้าบอสตรงๆ
	local bx, bz = along(c, 1.0)
	boss(c, 65 * c.pow)
	fx(c, "ring", bx, bz, { Radius = 10, Color = Color3.fromHex("F5D64A") })
end

function cast.Hardening(c)
	-- เกราะแข็ง 6 วิ บล็อกที่แตก รอยร้าวลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน ดาเมจ 2 (ดู BlockBroken)
	lasting(c, "hardening", aw(c).HardenTime or 6)
	fx(c, "ring", c.ball.x, c.ball.z, { Radius = 6, Color = Color3.fromHex("C9A27E") })
	-- หินยักษ์ที่ไททันทุ่ม: บดบล็อกหน้าบอสรัศมี 9 ดาเมจ 3 แล้วกระแทกบอส
	local bx, bz = along(c, 1.0)
	circle(c, bx, bz, 9, 3)
	boss(c, 85 * c.pow)
	fx(c, "boom", bx, bz, { Radius = 11, Color = Color3.fromHex("C9A27E") })
end

function cast.ColossusMarch(c)
	-- ร่างยักษ์ในกำแพง 3 ตัว เดิน 3 แนว (กว้างแนวละ 10) ตัวละ 4 ก้าว รัศมีเหยียบ 7 ดาเมจ 4 แบ่ง BossDamage เท่ากันทุกก้าว
	-- more steps take the same time, and however many there are, the boss takes the same in all
	local lanes = { -16, 0, 16 }
	local steps, fourth = aw(c).ColossusSteps or 4, aw(c).FourthColossus
	local gap = 0.45 * 3 / (steps - 1)
	local startZ = GameConfig.PADDLE_Z - 12
	local endZ = BOSS.Z - c.e.arenaOrigin.Z + 6
	local blows, n = steps * (fourth and 4 or 3), 0
	-- แรงสั่นสะเทือนจังหวะกระทืบพร้อมกันครั้งแรกอัดบอสทันที 34% ที่เหลือ 66% แบ่งลงทุกก้าว (รวม BossDamage 100% เท่าเดิม)
	ultPart(c, 0, 0.34)
	local function step(t: number, x: number, k: number, giant: boolean)
		later(c, t, function()
			local z = startZ + (endZ - startZ) * k
			fx(c, "stomp", x, z, { Radius = 7, Color = c.color })
			if giant then
				fx(c, "awcolossus", x, z, { Radius = 7 })
			end
			sweep(c, 4, function(b)
				return (b.x - x) ^ 2 + (b.z - z) ^ 2 <= 7 * 7
			end)
			n += 1
			ultPart(c, 0.34 + 0.66 * (n - 1) / blows, 0.34 + 0.66 * n / blows)
		end)
	end
	for i = 1, steps do
		for idx, x in lanes do
			step((i - 1) * gap + (idx - 1) * 0.08, x, (i - 1) / (steps - 1), false)
		end
		if fourth then -- half a stride behind, on the ground the one before him stepped over
			step((i - 0.5) * gap, 0, (i - 0.5) / steps, true)
		end
	end
end

------------------------------------------------------------------ Trial Hunters: SpikyAngler
function cast.FistGameRock(c)
	-- ค้อน: ต่อยบอลพุ่งตรงไปหาบอส ความเร็ว ×1.7 นาน 2 วิ ดาเมจ ×1.6 (เด้งปกติ)
	riskBuff(c, aw(c).RockTime or 2, 1.7, aw(c).RockMult or 1.6)
	local bx, bz = along(c, 1)
	aimBallToward(c.ball, bx, bz, 1.0)
	launch(c, "boom", { Radius = 6 })
	launch(c, "gale", { To = world(c, bx, bz), Width = 4.5 })
end

function cast.FistGameScissors(c)
	-- กรรไกร: ใบมีดพลังตัดเฉียงไขว้กันเป็นกากบาทกลางทางไปบอส เส้นละยาว 18 กว้าง 2.5 ดาเมจ 3 + บอส 70 × pow
	local mx, mz = along(c, 0.52)
	local half = (aw(c).ScissorsLength or 18) / 2 * 0.7071 -- ยาวรวม ~18 studs
	cut(c, mx - half, mz + half, mx + half, mz - half, 2.5, 3, "cut")
	later(c, 0.1, function()
		cut(c, mx + half, mz + half, mx - half, mz - half, 2.5, 3, "cut")
		boss(c, 70 * c.pow)
	end)
end

function cast.FistGamePaper(c)
	-- กระดาษ (ร่างผู้ใหญ่): ลูกพลังพุ่งไปหาบอส บดบล็อกในแนวกว้าง 8 แล้วระเบิดที่บอส รัศมี 14 ดาเมจ 4 + BossDamage เต็ม
	local bx, bz = along(c, 1)
	local wide, r = aw(c).PaperWidth or 8, aw(c).PaperBlast or 14
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 5.5 * wide / 8 })
	damageSegment(c, c.x0, c.z0, bx, bz, wide / 2, 4)
	later(c, 0.24, function()
		fx(c, "nova", bx, bz, { Radius = r })
		sweep(c, 4, function(b)
			return (b.x - bx) ^ 2 + (b.z - bz) ^ 2 <= r * r
		end)
		ult(c)
	end)
end

------------------------------------------------------------------ Trial Hunters: SilverAssassin
function cast.AssassinsClaw(c)
	-- กรงเล็บ 5 วิ ดาเมจ ×1.1 ชนบล็อกแล้วฉีกบล็อกติดกัน 4 ทิศ ดาเมจ 1 (ดู BlockHit)
	local dur = aw(c).ClawTime or 5
	riskBuff(c, dur, 1.0, 1.1)
	lasting(c, "assassinclaw", dur)
	launch(c, "claw", { Radius = 5.5 })
end

function cast.LightningReflex(c)
	-- Lightning Reflex 4.5 วิ ความเร็ว ×1.8 ดาเมจ ×1.1 เด้งมุมคมซิกแซก (ดู WallBounce / AfterBounce)
	local dur = aw(c).ReflexTime or 4.5
	riskBuff(c, dur, 1.8, 1.1)
	lasting(c, "lightningReflex", dur)
	sharpenAngle(c.ball)
	launch(c, "bolt", { To = world(c, along(c, 0.6)) }) -- the way the ball really leaves
end

function cast.LightningCrownRush(c)
	-- LightningCrownRush 4 วิ บอลเป็นสายฟ้า ความเร็ว ×2.0 ทะลุบล็อก เลี้ยวหักมุมหาบล็อกใกล้สุดทุก 0.35 วิ + BossDamage
	local dur = aw(c).RushTime or 4
	transform(c, dur, 2.0, 1.3)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, dur)
	c.ball.homingNext = c.e.clock:Now() + 0.08
	c.ball.homingInterval = aw(c).RushGap or 0.35
	c.ball.homingBolt = aw(c).AssassinBolt and { c = c, mode = c.ball.transformBehavior } or nil
	c.ball.homingFx = "bolt"
	c.ball.homingColor = Color3.fromHex("A87CFF")
	launch(c, "bolt", { To = world(c, along(c, 1)), Time = 0.25, Color = Color3.fromHex("A87CFF") })
	ult(c)
end

------------------------------------------------------------------ Shadow Risers: Shadow Army Sovereign
function cast.ShadowStep(c)
	-- ก้าวเงา 6 วิ บอลทิ้งเงาทุก 0.4 วิ (สูงสุด 8 จุด) ตามเส้นทางช้ากว่า 0.6 วิ ผ่านบล็อกทำดาเมจ 1 (ดู Step)
	local s = lasting(c, "shadowstep", aw(c).StepTime or 6, {
		ball = c.ball, nextDrop = c.e.clock:Now() + 0.15,
		history = {}, shadows = {},
	})
	fx(c, "shadow", c.ball.x, c.ball.z, { Radius = 2.8 })
	local _ = s
end

function cast.RiseShadows(c)
	-- จงลุกขึ้น: ทหารเงา 3 ตนลุกใกล้ราง เดินไปตีบล็อกใกล้สุด ดาเมจ 2 ทุก 0.7 วิ นาน 7 วิ (ไม่มีบล็อกตีบอส 12 × pow)
	local now = c.e.clock:Now()
	local n, dur = aw(c).Soldiers or 3, aw(c).SoldierTime or 7
	for i = -(n - 1) / 2, (n - 1) / 2 do
		local sx = math.clamp(c.x0 + i * 8, -c.e.halfWidth + 4, c.e.halfWidth - 4)
		local sz = GameConfig.PADDLE_Z - 6
		fx(c, "shadow", sx, sz, { Radius = 3.0, Time = 0.55 })
		addWalker(c.e, {
			mode = "seek", c = c, x = sx, z = sz, speed = 22,
			untilT = now + dur, nextHit = now + 0.35, hitGap = 0.7,
			nextFx = now + 0.25,
		})
	end
end

function cast.ShadowArmyMarch(c)
	-- ราชันแห่งเงา: กองทัพเงา 8 ตนโผล่ทั่วครึ่งล่างของสนาม บุกขึ้นหาบอสเป็นแถว กว้าง 3 ฟันบอส BossDamage / 8 ต่อตน
	local now = c.e.clock:Now()
	local bz = BOSS.Z - c.e.arenaOrigin.Z + 6
	local n = aw(c).Army or 8
	for i = 1, n do
		local lx = -c.e.halfWidth + 5 + (i - 1) * ((c.e.halfWidth * 2 - 10) / (n - 1))
		local sz = GameConfig.PADDLE_Z - 8 - (i % 2) * 5
		fx(c, "shadow", lx, sz, { Radius = 3.0, Time = 0.5, Quiet = i > 2 })
		addWalker(c.e, {
			mode = "march", c = c, x = lx, z = sz, tx = lx * 0.35, tz = bz,
			speed = 34, laneHalfW = 1.5, untilT = now + 3.0,
			nextFx = now + 0.12 * (i % 3), share = { (i - 1) / n, i / n }, hit = {},
		})
	end
end

------------------------------------------------------------------ Shadow Risers: Golden Sword Dancer
function cast.SwordDance(c)
	-- ฟันโค้งรอบบอล รัศมี 7 มุมกวาด 200 องศาไปทางบอส ดาเมจ 3 + บอส 45 × pow ถ้าระยะถึง
	local x, z = c.ball.x, c.ball.z
	local r = aw(c).DanceRadius or 7
	fx(c, "arc", x, z, { Radius = r })
	sweep(c, 3, function(b)
		local dx, dz = b.x - x, b.z - z
		if dx * dx + dz * dz > r * r then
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
	c.e.paddleBuffMult = aw(c).TeamSpeed or 1.3 -- so that the server lets the shields go that fast
	c.e.paddleBuffUntil = os.clock() + (aw(c).SwiftTime or 8) + 1 -- the screens count it in real time, too
	fx(c, "speedbuff", 0, GameConfig.PADDLE_Z, { Duration = aw(c).SwiftTime or 8, Mult = aw(c).TeamSpeed or 1.3 })
	local bx, bz = along(c, 0.85)
	cut(c, c.x0, c.z0, bx, bz, 2.6, 2, "cut")
	boss(c, 55 * c.pow)
end

function cast.DanceOfLight(c)
	-- ระบำดาบแสง 5 วิ บอลทิ้งเส้นแสงทุกช่วงยาว 6 ค้าง 1.5 วิ แล้วตัดบล็อกที่พาดผ่านดาเมจ 3 + BossDamage
	local dur = aw(c).LightTime or 5
	riskBuff(c, dur, 1.32, 1.3)
	lasting(c, "dancelight", dur, {
		ball = c.ball, lastX = c.ball.x, lastZ = c.ball.z,
	})
	if aw(c).LightCross then
		lasting(c, "aftermath", dur + 2.5) -- the practice street waits for the last mirrored line
	end
	ult(c)
end

------------------------------------------------------------------ ระบบกลางชุดที่ 2 (Time Stop, Pressure, Piercing Zone, Cluster/Row, Copy)
-- หยุดเวลา (ใช้ร่วมกันระหว่าง StarDelinquent R และ Golden Night Lord R): ถ้าซ้อนกันใช้เวลาที่ยาวกว่า ไม่บวกเพิ่ม
local function activateTimeStop(c: C, dur: number, tone: string)
	local endT = untilT(c, dur)
	c.e.powers._timeStopUntil = max(c.e.powers._timeStopUntil or 0, endT)
	fx(c, "timestop", 0, 0, { Duration = dur, Tone = tone })
end

-- หาค่า z ของแถวที่มีบล็อกเหลือมากที่สุด (PolearmFighter E)
-- `but`: ไม่นับแถวนี้ (ใช้หาแถวรองลงมา)
local function densestRowZ(e: any, but: number?): number?
	local buckets: { [number]: { count: number, sumZ: number } } = {}
	local bestKey, bestCount = nil, 0
	for _, b in e.blocks do
		if not b.destroyed and not (but and abs(b.z - but) <= 2.6) then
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
local FISTS, FIST_DMG, FIST_BOSS = 5, 4, 12 -- a fist without a block to go for hits the boss for FIST_BOSS * pow
local FIST_FLY, FIST_GAP = 0.2, 0.06 -- seconds in the air, and between two impacts
-- the five blocks nearest to the ball, one fist each. They go for them the moment the match runs on
local function crimsonFists(c: C)
	local list = live(c)
	local bx, bz = c.ball.x, c.ball.z
	table.sort(list, function(a, b)
		return (a.x - bx) ^ 2 + (a.z - bz) ^ 2 < (b.x - bx) ^ 2 + (b.z - bz) ^ 2
	end)
	local points = {}
	for i = 1, FISTS do
		local b = list[i]
		points[i] = b and world(c, b.x, b.z) or BOSS + Vector3.new((i - 3) * 2.2, 7 + i % 2 * 2, HALF.Z)
		c.e.clock:After(FIST_FLY + (i - 1) * FIST_GAP, function()
			if not c.e.running then
				return
			elseif not b then
				boss(c, FIST_BOSS * c.pow)
			elseif not b.destroyed then
				hit(c, b, FIST_DMG)
			end
		end)
	end
	fx(c, "crimsonfists", bx, bz, { Points = points, Time = FIST_FLY, Gap = FIST_GAP, Launch = true })
end

function cast.CrimsonPowerSurge(c)
	-- เร่งพลังสีแดง: แปลงบอลเป็นสีแดง 5 วิ ความเร็ว x1.6 ดาเมจ x1.5 (ไม่ทะลุ) + หมัดพลัง 5 นัดใส่บล็อกใกล้บอล
	local dur = aw(c).SurgeTime or 5
	riskBuff(c, dur, 1.6, aw(c).SurgeMult or 1.5)
	if aw(c).GodPierce then -- through the blocks, but he still bounces off the boss: see BreakoutEngine
		c.ball.piercing = true
		launch(c, "awgod", { Duration = dur, BallId = c.ball.id })
	end
	launch(c, "boom", { Radius = 6, Color = Color3.fromHex("E0312B") })
	launch(c, "ring", { Radius = 8, Color = Color3.fromHex("E0312B") })
	holdStrike(c, FIST_FLY + FISTS * FIST_GAP) -- the ball flies after its fists, or it would break their blocks first
	release(c, function()
		crimsonFists(c)
	end)
end

local CANNON_HALF, CANNON_BACK = 1.4, 6 -- half the width of the beam that counts, and how far behind the ball it starts. Narrow, so that BlinkRadius still tells
function cast.BlinkStep(c)
	-- ชาร์จแล้ววาร์ปไปจ่อหน้าบอส ยิงลำแสง: บอส 90*pow + กวาดบล็อกในรัศมี BlinkRadius และในแนวลำแสงสั้นๆ
	HeroPowers.EndStrike(c.ball)
	local ax, az = HeroPowers.Aim(c.e)
	local minSafeZ = BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + c.ball.radius + 1.5
	az = max(az, minSafeZ)
	local r = aw(c).BlinkRadius or 5
	fx(c, "warpcannon", c.ball.x, c.ball.z, { To = world(c, ax, az), Radius = r, Color = Color3.fromHex("BFEFFF") })
	c.ball.x = math.clamp(ax, -c.e.halfWidth + c.ball.radius + 0.2, c.e.halfWidth - c.ball.radius - 0.2)
	c.ball.z = math.clamp(az, -c.e.halfDepth + c.ball.radius + 0.2, GameConfig.PADDLE_Z - c.ball.radius - 2)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	aimBallToward(c.ball, bx, bz, 1.0)
	sweep(c, 99, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= r * r or b.z <= az + CANNON_BACK and abs(b.x - ax) <= CANNON_HALF + BODY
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
	local most, wide = aw(c).WishMax or 1.3, aw(c).OrbWidth or 16
	local teamMult = min(most, 1 + (most - 1) / 3 * teammates) -- a full team of four gives all of it
	fx(c, "wishesorb", sx, sz, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("8FE0F7") })
	damageSegment(c, sx, sz, bx, bz, wide / 2, 5)
	later(c, 0.95, function() -- he holds against it for a moment, then it goes off: see the scene
		ult(c, teamMult)
	end)
end

------------------------------------------------------------------ Sea Rovers: Crimson Hair Captain
function cast.KingsPressure(c)
	-- แรงกดดันราชา: 5 วิ บล็อกทั้งสนามรับดาเมจ x2 และ Armored แตกในครั้งเดียว
	local time = aw(c).PressureTime or 5
	c.e.powers._conquerorUntil = max(c.e.powers._conquerorUntil or 0, untilT(c, time))
	if aw(c).PressureVuln then -- and the boss himself bends, see HeroPowers.BossTakes
		c.e.powers._pressureVuln, c.e.powers._pressureVulnUntil = aw(c).PressureVuln, untilT(c, time)
		launch(c, "awpressure", { Duration = time, BallId = c.ball.id })
	end
	-- his glare alone finishes whatever has one point left
	if not sweep(c, 1, function(b) return b.hp <= 1 end) then
		return
	end
	c.e.powers._conquerorTinted = true
	local hakiTint = Color3.fromHex("C4202A")
	for _, b in c.e.blocks do
		if not b.destroyed then
			tint(b, hakiTint)
		end
	end
	fx(c, "pressure", c.ball.x, c.ball.z, { Radius = 42, Color = Color3.fromHex("7A0F14") })
	local bx, bz = along(c, 1.0)
	fx(c, "ring", bx, bz, { Radius = 11, Color = Color3.fromHex("C4202A") })
	boss(c, 65 * c.pow)
end

function cast.TwinCrescentSlash(c)
	-- คลื่นดาบกริฟฟอน: สองเส้นโค้งซ้าย/ขวาไปบรรจบหน้าบอส กว้างเส้นละ 3 ดาเมจ 3 + บอส 95*pow
	local ax, az = c.x0, c.z0
	local bx, bz = along(c, 1.0)
	local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
	local wide = aw(c).WaveWidth or 3
	if aw(c).CenterWave then
		damageSegment(c, ax, az, bx, bz, wide / 2, aw(c).CenterWave)
		fx(c, "awcrescent", ax, az, { To = world(c, bx, bz), Width = wide })
	end
	for _, side in { -1, 1 } do
		local cx, cz = mx + side * 12, mz
		local px, pz = ax, az
		for step = 1, 4 do
			local t = step / 4
			local u = 1 - t
			local nx = u * u * ax + 2 * u * t * cx + t * t * bx
			local nz = u * u * az + 2 * u * t * cz + t * t * bz
			damageSegment(c, px, pz, nx, nz, wide / 2, 3)
			fx(c, "cut", px, pz, { To = world(c, nx, nz), Width = 2.6, Color = Color3.fromHex("F1EEE6") })
			px, pz = nx, nz
		end
	end
	fx(c, "ring", bx, bz, { Radius = 9, Color = Color3.fromHex("C4202A") })
	fx(c, "ring", bx, bz, { Radius = 6, Color = Color3.fromHex("12060A") })
	boss(c, 95 * c.pow)
end

function cast.SkySplittingDiagonal(c)
	-- คามุโซระ: ฟันทแยงกว้าง 10 พาดทั้งสนาม แตกหมดในแนว + บอส x1.2 ถ้าแนวผ่านตัวบอส
	local hw = c.e.halfWidth
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local flip = c.ball.x > 0 and -1 or 1
	local ax, az = -flip * (hw - 2), GameConfig.PADDLE_Z - 8
	local ex, ez = flip * (hw - 2), bz - 4
	damageSegment(c, ax, az, ex, ez, 5.0, 99)
	fx(c, "cut", ax, az, { To = world(c, ex, ez), Width = 10, Color = Color3.fromHex("C4202A") })
	fx(c, "pressure", bx, bz, { Radius = 18, Color = Color3.fromHex("7A0F14") })
	local dx, dz = ex - ax, ez - az
	local len = max(0.01, dx * dx + dz * dz)
	local k = math.clamp(((bx - ax) * dx + (bz - az) * dz) / len, 0, 1)
	local distSq = (bx - ax - dx * k) ^ 2 + (bz - az - dz * k) ^ 2
	-- the edge of the slash comes within 6 studs of him; kerb to kerb his middle is 18.4 from the line
	local mult = distSq <= (5 + HALF.X + 6) ^ 2 and (aw(c).LineBonus or 1.2) or 1.0
	ult(c, mult)
end

------------------------------------------------------------------ Sea Rovers: Spotted Hat Surgeon (Full Support Q/E + Damage R)
-- One gauge for the whole team, however many surgeons are on it. Each heart it gives makes the next one dearer.
local HEAL_CHARGE, HEAL_CHARGE_EACH = 360, 120 -- alone, and for every teammate (their balls charge it too)
local HEAL_DEARER = 0.35 -- per heart already given in this match
local HEAL_LOCK = 30 -- วินาทีพักหลังฮีลหนึ่งดวง ระหว่างนี้ไม่ชาร์จและไม่ฮีล (ปลุกพลังขั้น 5 เหลือ 24)
local HEAL_MAX = 3 -- ฮีลได้สูงสุดต่อแมตช์ ทั้งทีมรวมกัน
local function surgeonTargetCharge(e: any): number
	local count = 0
	if e.playerStates then
		for _ in pairs(e.playerStates) do
			count += 1
		end
	end
	local heal = e.powers._surgeonHeal
	return (HEAL_CHARGE + HEAL_CHARGE_EACH * max(0, count - 1)) * (1 + HEAL_DEARER * (heal and heal.used or 0))
end

-- What the screens show of the gauge, nil until a surgeon has opened it. Goes out with the match state.
function HeroPowers.HealGauge(e: any): { Pct: number, Ready: boolean, Rest: number, RestMax: number }?
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return nil
	end
	local rest = max(0, (heal.lockedUntil or 0) - e.clock:Now())
	if (heal.used or 0) >= HEAL_MAX and rest <= 0 then
		return nil -- ใช้ครบโควตาแล้ว เก็บเกจออกจากจอ
	end
	return {
		Pct = math.clamp(floor(heal.charge / max(1, heal.target) * 100), 0, 100),
		Ready = heal.charge >= heal.target,
		Rest = rest,
		RestMax = heal.cooldown or HEAL_LOCK,
	}
end

function HeroPowers.TryAutoHeal(e: any)
	if not e or not e.running or not e.powers then
		return
	end
	local heal = e.powers._surgeonHeal
	if not heal or not heal.active then
		return
	end
	if (heal.used or 0) >= HEAL_MAX then
		return
	end
	local now = e.clock:Now()
	if heal.charge >= heal.target and now >= (heal.nextHealAt or 0) and e.hearts and e.maxHearts and e.hearts < e.maxHearts and e.HealHeart then
		heal.charge = 0
		heal.used = (heal.used or 0) + 1
		heal.target = surgeonTargetCharge(e)
		heal.nextHealAt = now + (heal.cooldown or HEAL_LOCK)
		heal.lockedUntil = heal.nextHealAt
		e:HealHeart(1)
		local c = heal.blessing -- an awakened surgeon's heart comes with more, for everybody
		if c and e.playerStates then
			for _, pState in e.playerStates do
				pState.energy = min(GameConfig.ENERGY_MAX, pState.energy + aw(c).HealEnergy)
				pState.cleanseImmuneUntil = max(pState.cleanseImmuneUntil or 0, now + aw(c).HealImmune)
				fx(c, "awheal", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 5, Time = aw(c).HealImmune })
			end
		end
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
	if (heal.used or 0) >= HEAL_MAX or e.hearts and e.maxHearts and e.hearts >= e.maxHearts then
		return -- ครบโควตา หรือหัวใจทีมเต็มอยู่: ไม่สะสมเกจ
	end
	if e.clock:Now() >= (heal.lockedUntil or 0) then
		heal.target = surgeonTargetCharge(e)
		local gain = (inDome and floor(amount * 1.6 + 0.5) or amount) * (heal.gain or 1)
		heal.charge = min(heal.target, heal.charge + gain)
	end
	HeroPowers.TryAutoHeal(e)
end

function cast.PositionSwap(c)
	-- ดีดนิ้วสลับมิติ (กดได้แม้โดนสตั้น):
	-- 1) ล้างสตั้น/สโลว์/กลับซ้ายขวา/เถาวัลย์ให้ทุกคนในทีม + กันสตั้น 2 วิ
	-- 2) วาร์ปบอลหลัก 1 ลูกที่ใกล้ตกที่สุด (Z > 22 กำลังลง) หรือบอลของตัวเอง ไปหน้าบอสแล้วพุ่งอัดบอสตรง ๆ (เร็ว x1.25 นาน 1.5 วิ)
	local now = c.e.clock:Now()
	local immune, refund, speed = aw(c).CleanseTime or 2, aw(c).SwapEnergy or 10, aw(c).SwapSpeed or 1.25
	local lav = Color3.fromHex("B9A6F0")
	if c.e.playerStates then
		for player, pState in pairs(c.e.playerStates) do
			local hadDebuff = (pState.stunUntil or 0) > now or (pState.slowUntil or 0) > now or pState.mirrorUntil ~= nil or pState.vineUntil ~= nil
			pState.stunUntil = 0
			pState.slowUntil = 0
			pState.mirrorUntil = nil
			pState.vineUntil = nil
			pState.cleanseImmuneUntil = math.max(pState.cleanseImmuneUntil or 0, now + immune)
			if hadDebuff then
				fx(c, "ring", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 6.5, Color = lav })
			end
			if player == c.pl and c.e.AddEnergy then
				c.e:AddEnergy(player, refund)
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
		rescueBall.swapBoostUntil, rescueBall.swapBoost = now + 1.5, speed
		if rescueBall.part then
			rescueBall.part.CFrame = CFrame.new(c.e.arenaOrigin.X + destX, c.e.arenaOrigin.Y + rescueBall.radius + 0.25, c.e.arenaOrigin.Z + destZ)
		end
		aimBallToward(rescueBall, bx, bz, speed)
		if rescueBall.owner and rescueBall.owner ~= c.pl and c.e.AddEnergy then
			c.e:AddEnergy(rescueBall.owner, refund)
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
	local time = aw(c).DomeTime or 8.5
	local fresh = HeroPowers.SurgeonDome(c.e) == nil -- a second dome on top of a standing one charges nothing
	lasting(c, "piercezone", time, { x = rx, z = rz, r = rad, c = c, pinball = true, bounces = aw(c).DomeBounces })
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
	local heal = c.e.powers._surgeonHeal -- one gauge for the team: the best surgeon on it counts
	heal.gain = max(heal.gain or 1, aw(c).HealGain or 1)
	heal.cooldown = min(heal.cooldown or HEAL_LOCK, aw(c).HealCooldown or HEAL_LOCK)
	heal.blessing = aw(c).HealEnergy and c or heal.blessing
	if fresh then
		HeroPowers.AddHealCharge(c.e, 12, false)
	end
	release(c, function()
		fx(c, "piercezone", rx, rz, { Radius = rad, Duration = time, Color = lav })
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
		hit(c, b, isArmored and math.max(3, b.hp) or 2)
	end
	ult(c, 0.35)
	later(c, 0.18, function()
		fx(c, "cut", hw, midZ + 12, { To = world(c, -hw, midZ - 16), Width = 6, Color = col })
		sweep(c, 2, function(_b)
			return true
		end)
		ult(c, 0.35)
	end)
	later(c, 0.36, function()
		fx(c, "cut", -hw, midZ, { To = world(c, hw, midZ), Width = 8, Color = Color3.fromHex("C9BAF5") })
		sweep(c, 2, function(_b)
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
	riskBuff(c, aw(c).StaffTime or 2.5, 1.3, 1.0)
	c.ball.awShock = aw(c).StaffShock and c or nil -- see staffShock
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
	local second = aw(c).SecondRow and densestRowZ(c.e, rowZ) or nil
	local hw = c.e.halfWidth
	local function slash(z: number, dmg: number)
		fx(c, "cut", -hw, z, { To = world(c, hw, z), Width = 3.2, Color = Color3.fromHex("E6E6EA") })
		sweep(c, dmg, function(b)
			return abs(b.z - z) <= 2.6
		end)
	end
	slash(rowZ :: number, 3)
	if second then
		later(c, 0.14, function()
			slash(second, aw(c).SecondRow)
		end)
	end
	boss(c, 50 * c.pow)
end

function cast.RicochetBladeDance(c)
	-- นักรบหอกร่างตื่น: ใบมีดหมุน 5 วิ ทะลุบล็อก เร็ว x1.4 พุ่งตรงใส่บอสทันที แล้วดีดไปมารอบตัวบอส (ดู stepBladeDance)
	-- ดาเมจบอสจากสกิล: 60% ตอนลง + โบนัสต่อครั้งที่เฉือน 16% ลดทีละ 0.6 เท่า (รวมไม่เกิน 40%) = BossDamage พอดี
	transform(c, aw(c).DanceTime or 5, 1.4, aw(c).DanceMult or 1.5)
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
	if not best and aw(bd.c).WallBlades then -- awakened, the open swing goes all the way to the rail, see WallBounce
		bd.tx, bd.untilT = bd.side * (e.halfWidth + 3), bd.untilT + 0.7
	end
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
	local n, reach = aw(c).RushHits or 8, aw(c).RushReach or 8
	for i = 1, n do
		later(c, (i - 1) * 0.8 / n, function() -- more of them in the same time
			local x, z = c.ball.x, c.ball.z
			local nb = nearestBlock(c.e, x, z)
			if nb and (nb.x - x) ^ 2 + (nb.z - z) ^ 2 <= reach * reach then
				fx(c, "rushPunch", nb.x, nb.z, { Radius = 3.2, Color = Color3.fromHex("55B3AC") })
				hit(c, nb, 2)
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
	local wide = aw(c).FingerWidth or 1.8
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("9ED9D3") })
	damageSegment(c, c.x0, c.z0, bx, bz, wide / 2, 4)
	boss(c, 85 * c.pow)
end

function cast.FrozenMoment(c)
	-- หยุดเวลา 3 วิ: บอสและโปรเจกไทล์หยุด บอลทุกลูกทะลุบล็อก (99) และชนบอสได้ทุก 0.3 วิ + ต่อยบอส 6 หมัด
	local stop = aw(c).StopTime or 3
	activateTimeStop(c, stop, "invert")
	c.e.powers._timeStopPierceUntil = max(c.e.powers._timeStopPierceUntil or 0, untilT(c, stop))
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	for i = 1, 6 do
		later(c, i * 0.38, function()
			fx(c, "rushPunch", bx + rng:NextNumber(-4, 4), bz + 4 + rng:NextNumber(-2, 2), { Radius = 5.0, Color = Color3.fromHex("2F8F8A") })
			ult(c, 1 / 6)
		end)
	end
	local stored = aw(c).StoredFists
	if stored then -- fists hang in the air for as long as time stands still, and land in the moment it runs again
		local stay = inPlay(c)
		lasting(stay, "aftermath", stop + 0.5) -- the practice street waits for them
		later(stay, RELEASE, function()
			fx(stay, "awstop", bx, bz, { Duration = stop - RELEASE, Launch = true })
		end)
		later(stay, stop, function()
			fx(stay, "awstar", bx, bz, { Radius = 12, Launch = true })
			ult(stay, stored)
		end)
	end
end

------------------------------------------------------------------ Phantom Brawlers: Golden Night Lord
function cast.KnifeThrow(c)
	-- ขว้างมีด 5 เล่มเป็นพัด 50 องศา ปักบล็อกแรกที่โดน (ดาเมจ 2, หยุดไม่รับผลัก, Energy ไม่ให้พลังงานเพิ่ม)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local baseAng = math.atan2(bx - c.ball.x, -(bz - c.ball.z))
	local spread = math.rad(50)
	local n = aw(c).Knives or 5
	for i = 0, n - 1 do -- more knives, the same fan
		local ang = baseAng + (i / (n - 1) - 0.5) * spread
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
			hit(c, bestBlock, 2)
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
				hit(c, b, aw(c).BarrageDmg or 3)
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
	local stop, spare = aw(c).StopTime or 2.5, aw(c).SpareKnife
	activateTimeStop(c, stop, "gold")
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local knives: { { x: number, z: number } } = {}
	for i = 1, aw(c).FrozenKnives or 12 do
		local kx = rng:NextNumber(-c.e.halfWidth + 5, c.e.halfWidth - 5)
		local kz = rng:NextNumber(bz + 10, GameConfig.PADDLE_Z - 14)
		table.insert(knives, { x = kx, z = kz })
		fx(c, "knife", kx, kz, { To = world(c, kx, kz - 6), Hold = stop, Color = Color3.fromHex("C9CED6") })
	end
	later(c, stop, function()
		local over = {} -- those with nothing left to stick in
		for _, k in knives do
			local nb = nearestBlock(c.e, k.x, k.z)
			if nb then
				fx(c, "knife", k.x, k.z, { To = world(c, nb.x, nb.z), Color = Color3.fromHex("E8C24A") })
				hit(c, nb, 4)
				if not c.e.running then
					return
				end
			elseif spare then
				table.insert(over, world(c, k.x, k.z))
			end
		end
		if #over > 0 then -- awakened: they turn round to the boss
			local fly, gap = 0.26, 0.03
			local stay = inPlay(c)
			lasting(stay, "aftermath", fly + gap * #over)
			fx(stay, "awspare", bx, bz, { Points = over, Time = fly, Gap = gap, Launch = true })
			for i in over do
				later(stay, fly + gap * (i - 1), function()
					c.e.callbacks.onBossDamaged(spare, c.pl, BOSS + Vector3.new(rng:NextNumber(-4, 4), 6, 0))
				end)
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
			hit(c, b, dmg)
			if not c.e.running then
				break
			end
		end
	end
	if antiMagic then
		c.e._antiMagicHit = false
	end
end

-- ระเบิดลูกพลัง Big Bang บนบล็อก (Proud Royal Prince E) จุดชนวนต่อกันได้เท่าจำนวนลูกที่วาง (3 หรือ 4 ลูก)
-- radius nil = รัศมีเต็มของผู้ร่าย
local function detonateEnergyMine(e: any, block: any, size: number?, depth: number?)
	local bb = block.bigBang
	if not bb then
		return
	end
	block.bigBang = nil
	if block.part and block.part.Parent and not block.brittleUntil and not block.pinned then
		block.part:SetAttribute("PowerTint", nil)
	end
	local c = bb.c
	local radius: number = size or aw(c).MineBlast or 7
	local bx, bz = block.x, block.z
	fx(c, "boom", bx, bz, { Radius = radius, Color = Color3.fromHex("B06CFF") })
	local toChain = {}
	for _, other in ipairs(e.blocks) do
		if not other.destroyed then
			local dSq = (other.x - bx) ^ 2 + (other.z - bz) ^ 2
			if dSq <= radius * radius then
				if other ~= block and other.bigBang and (depth or 1) < (aw(c).Mines or 3) then
					table.insert(toChain, other)
				end
				hit(c, other, 3)
				if not e.running then
					return
				end
			end
		end
	end
	for _, chained in ipairs(toChain) do
		detonateEnergyMine(e, chained, nil, (depth or 1) + 1)
	end
end

------------------------------------------------------------------ Blade Corps: Checkered Scar Swordsman
function cast.RipplingWaterSlash(c)
	-- Q: บอลกลายเป็นคลื่นน้ำ 5 วิ เร็ว x1.15 ดาเมจ x1.2 บิดซ้ายขวาทุก 0.25 วิ รัศมีเฉี่ยว +2.0
	local dur = aw(c).WaterTime or 5
	riskBuff(c, dur, 1.15, 1.2)
	c.ball.transformRadius = 2.0
	c.ball.wavePath = {
		untilT = untilT(c, dur),
		nextFlip = c.e.clock:Now() + 0.25,
		side = 1,
		hitCd = {},
		c = c,
	}
	launch(c, "water", { Radius = 5.5, Color = Color3.fromHex("3FA9F5") })
end

-- one ring of fire on the street, the oldest goes out when there are too many
local function dropFireRing(c: C, x: number, z: number, owner: any)
	local rings = c.e.powers._fireRings or {}
	c.e.powers._fireRings = rings
	if #rings >= (aw(c).SunRings or 4) then
		table.remove(rings, 1)
	end
	local now, r, stay = c.e.clock:Now(), aw(c).SunRingRadius or 4.5, aw(c).SunRingTime or 3
	table.insert(rings, { x = x, z = z, r = r, untilT = now + stay, nextTick = now + 0.5, owner = owner, c = c })
	fx(c, "firering", x, z, { Radius = r, Duration = stay, Color = Color3.fromHex("FF7A2A") })
end

function cast.SunfireCircleDance(c)
	-- E: 6 วิ บอลหลักชนบล็อกแล้วทิ้งวงไฟรัศมี 4.5 นาน 3 วิ (สูงสุด 4 วง) เผาทุก 0.5 วิ + บัฟบอลเพื่อน x1.25 2 วิ
	-- ลงดาบทันที: ฟันรอบตัว 3 รัศมี 8.5 · บอส 75*pow · ทิ้งวงไฟหน้าบอส 1 วง
	lasting(c, "sunfire", 6)
	fx(c, "firering", c.x0, c.z0, { Radius = aw(c).SunRingRadius or 4.5, Duration = 0.8, Color = Color3.fromHex("FF7A2A") })
	circle(c, c.x0, c.z0, 8.5, 3)
	local bx, bz = along(c, 1.0)
	boss(c, 75 * c.pow)
	fx(c, "boom", bx, bz, { Radius = 8, Color = Color3.fromHex("FF7A2A") })
	dropFireRing(c, bx, bz + 4, c.pl)
end

function cast.FigureEightFlameWyrm(c)
	-- R: มังกรไฟพาบอลบินเป็นเลข 8 ขึ้นหาบอส 4.5 วิ ทะลุบล็อก เร็ว x1.3 ดาเมจ x1.6
	-- ทุกครึ่งรอบทำดาเมจ 2 รัศมี 6 · บอสได้ BossDamage 50% ทันที + 50% ตอนมังกรถึงตัว +15% ทุกครึ่งรอบ (รวมไม่เกิน 145%)
	ult(c, 0.5)
	local dur = aw(c).WyrmTime or 4.5
	transform(c, dur, 1.3, 1.6)
	c.ball.piercing = true
	c.ball.figure8 = {
		untilT = untilT(c, dur),
		dur = dur,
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
	local range = aw(c).DashRange or 22
	local step = min(range, dist)
	local ex = clampArenaX(c.e, ax + dx / dist * step, c.ball.radius + 1)
	local ez = clampArenaZ(c.e, az + dz / dist * step, c.ball.radius + 2, 4)
	fx(c, "thunderdash", ax, az, { To = world(c, ex, ez), Width = 3, Color = Color3.fromHex("FFE45C") })
	stripBlocks(c, ax, az, ex, ez, 1.5, 99)
	if dist <= range + 2 then
		boss(c, 60 * c.pow)
	end
	local bolts = aw(c).Thunderbolts
	if bolts then -- where he stops, the sky answers
		local stay, fall = inPlay(c), 0.1
		later(stay, RELEASE + 0.04, function()
			local list = live(stay)
			table.sort(list, function(a, b)
				return (a.x - ex) ^ 2 + (a.z - ez) ^ 2 < (b.x - ex) ^ 2 + (b.z - ez) ^ 2
			end)
			local struck, points = table.move(list, 1, min(bolts, #list), 1, {}), {}
			for i, b in struck do
				points[i] = world(c, b.x, b.z)
			end
			fx(stay, "awthunder", ex, ez, { Points = points, Time = fall, Launch = true })
			later(stay, fall, function()
				for _, b in struck do
					if not b.destroyed and c.e.running then
						c.e:DamageBlock(b, 3, c.pl, true)
					end
				end
			end)
		end)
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
	local n, long = aw(c).Dashes or 6, aw(c).DashLength or 14
	holdStrike(c, RELEASE + n * 0.18)
	for i = 1, n do
		later(free, RELEASE + (i - 1) * 0.18, function()
			local ball = c.ball
			if not ball or not ball.part or not ball.part.Parent or (c :: any).fell then -- fell: ร่ายตอนบอลเลยไม้ ไม่พาบอลกลับขึ้นไป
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
					if proj > 0 and proj <= long + 2 then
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
			local ex = clampArenaX(c.e, ax + math.cos(bestAngle) * long, ball.radius + 1)
			local ez = clampArenaZ(c.e, az + math.sin(bestAngle) * long, ball.radius + 2, 4)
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
	local dur = aw(c).WyrmTime or 3.5
	transform(c, dur, 1.8, 1.5)
	c.ball.piercing = true
	c.ball.vx = 0
	c.ball.vz = -abs(max(c.ball.speed, 24) * 1.8)
	c.ball.thunderVertical = {
		untilT = untilT(c, dur),
		maxHits = aw(c).WyrmHits or 3, -- 100%, then 35% each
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
		local r = aw(c).CrossBlast or 6
		fx(c, "boom", mx, mz, { Radius = r, Color = Color3.fromHex("9B4DFF") })
		circle(c, mx, mz, r, 3)
		boss(c, 55 * c.pow)
	end)
end

function cast.PlantedEnergyMine(c)
	-- E: ลูกพลังม่วง 3 ลูกติดบล็อกใกล้ทางไปบอสที่สุด นาน 8 วิ ชนแล้วระเบิดรัศมี 7 ดาเมจ 3 ต่อกันได้ (หมดเวลา 8 วิ ระเบิดรัศมี 5)
	local targets, dur = some(c, aw(c).Mines or 3), aw(c).MineTime or 8
	for _, b in ipairs(targets) do
		b.bigBang = {
			untilT = untilT(c, dur),
			owner = c.pl,
			c = c,
		}
		tint(b, Color3.fromHex("B06CFF"))
		fx(c, "bigbang", b.x, b.z, { Duration = dur, Color = Color3.fromHex("B06CFF") })
	end
end

function cast.GoldenWideBeam(c)
	-- R: ลำแสงทองกว้าง 14 (ครึ่งกว้าง 7) จากบอลตรงขึ้นหาบอส บล็อกในลำแสงแตกหมด (99) บอสได้ BossDamage เต็ม
	local bx, bz = c.x0, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z
	local wide, violet = aw(c).BeamWidth or 14, aw(c).VioletBeam
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("FFD23A") })
	stripBlocks(c, c.x0, c.z0, bx, bz, wide / 2, 99)
	ult(c)
	if violet then -- the house's own colour follows down the same line
		local stay, fly = inPlay(c), 0.16
		later(stay, RELEASE + 0.05, function()
			fx(stay, "awroyal", c.x0, c.z0, { To = world(c, bx, bz), Width = violet, Time = fly, Launch = true })
			later(stay, fly, function()
				stripBlocks(stay, c.x0, c.z0, bx, bz, violet / 2, 99)
				ult(stay, aw(c).VioletShare)
			end)
		end)
	end
end

------------------------------------------------------------------ Soul Wardens: Orange Spike Soul Reaper
function cast.CrescentMoonWave(c)
	-- Q: คลื่นเสี้ยวจันทร์เส้นตรงจากบอลหาบอส กว้าง 5 (ครึ่งกว้าง 2.5) ดาเมจ 3 · บอส 65*pow
	local bx, bz = along(c, 1.0)
	fx(c, "crescent", c.x0, c.z0, { To = world(c, bx, bz), Width = aw(c).WaveWidth or 5, Color = Color3.fromHex("56C8FF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, (aw(c).WaveWidth or 5) / 2, aw(c).WaveDmg or 3)
	boss(c, 65 * c.pow)
end

function cast.TripleBlinkDash(c)
	-- E: บอลวาร์ปไปข้างหน้าตามทิศเดิม 3 ครั้ง ห่างกัน 0.25 วิ ครั้งละ 9 studs ทะลุบล็อกระหว่างทาง (ดาเมจ 3) ทิศไม่เปลี่ยน
	-- "ข้างหน้า" = ขึ้นหาบอสเสมอ และเริ่มตอนคัตซีนปล่อย (คัตซีนจบที่จุดเดิมของบอล) ครบแล้วค่อยพุ่งชนบอส
	local free: C = table.clone(c)
	free.cast = 0 -- play time only
	faceUp(c.ball)
	local n, long = aw(c).Blinks or 3, aw(c).BlinkStep or 9
	holdStrike(c, RELEASE + n * 0.25)
	for i = 1, n do
		later(free, RELEASE + (i - 1) * 0.25, function()
			local ball = c.ball
			if not ball or not ball.part or not ball.part.Parent or (c :: any).fell then -- fell: ร่ายตอนบอลเลยไม้ ไม่พาบอลกลับขึ้นไป
				return
			end
			local ax, az = ball.x, ball.z
			local mag = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
			local dx, dz = 0, -1
			if mag > 0.01 then
				dx, dz = ball.vx / mag, ball.vz / mag
			end
			local ex = clampArenaX(c.e, ax + dx * long, ball.radius + 1)
			local ez = clampArenaZ(c.e, az + dz * long, ball.radius + 2, 4)
			local bossX, bossZ = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
			local frontZ = bossZ + HALF.Z + ball.radius + 1.0
			if i == n then
				-- จังหวะวาร์ปครั้งสุดท้ายพุ่งฟันไขว้เข้าบอสตรงๆ ทำดาเมจตรง!
				ex = clampArenaX(c.e, bossX + math.clamp(ax - bossX, -8, 8) * 0.35, ball.radius + 1)
				ez = frontZ
			elseif abs(ex - bossX) < HALF.X + ball.radius and ez < bossZ + HALF.Z + ball.radius then
				ez = frontZ
			end
			fx(c, "tripleBlink", ax, az, { To = world(c, ex, ez), Launch = true, Color = Color3.fromHex("E8E8EE") })
			stripBlocks(c, ax, az, ex, ez, ball.radius + 0.8, 3)
			ball.x, ball.z = ex, ez
			if i == n then
				fx(c, "ring", bossX, bossZ + HALF.Z, { Radius = 11, Launch = true, Color = Color3.fromHex("FF2A3C") })
				boss(c, 85 * c.pow)
			end
		end)
	end
end

function cast.BlackMoonEclipseSlash(c)
	-- R: คลื่นจันทร์เสี้ยวดำแดงยักษ์ ผ่าถนนจากบอลถึงบอส กว้าง 9 (ครึ่งกว้าง 4.5) บล็อกในแนวแตกหมด (99) · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	fx(c, "crescent", c.x0, c.z0, { To = world(c, bx, bz), Width = aw(c).EclipseWidth or 9, Giant = true, Color = Color3.fromHex("1B2A6B") })
	stripBlocks(c, c.x0, c.z0, bx, bz, (aw(c).EclipseWidth or 9) / 2, 99)
	ult(c)
	local small = aw(c).TwinCrescents
	if small then -- the moon breaks on the boss: one half to the left, one to the right, back down over the street
		local stay, fly = inPlay(c), 0.5
		lasting(stay, "aftermath", RELEASE + 0.1 + fly)
		later(stay, RELEASE + 0.08, function()
			local ends = {}
			for i, side in { -1, 1 } do
				local ex, ez = side * (c.e.halfWidth - 4), bz + 24
				ends[i] = world(c, ex, ez)
				segment(stay, bx, bz, ex, ez, small / 2, 3, fly)
			end
			fx(stay, "awmoons", bx, bz, { Points = ends, Width = small, Time = fly, Launch = true })
		end)
	end
end

------------------------------------------------------------------ Soul Wardens: Snow Dance Soul Maiden
-- Until when a block takes more from everybody, and how much more: x1.5, or x1.75 once she has awakened. The rule itself
-- stands in BreakoutEngine:DamageBlock.
local function brittle(c: C, b: any, till: number)
	b.brittleUntil, b.brittleMult = till, aw(c).BrittleMult
end

function cast.FrostRingDance(c)
	-- Q: วงน้ำแข็งรัศมี 9 ที่จุดบอล บล็อกเปราะ 6 วิ (รับดาเมจ x1.5) และโดน 1 ทันที
	local dur, r = untilT(c, aw(c).RingBrittle or 6), aw(c).RingRadius or 9
	fx(c, "icering", c.x0, c.z0, { Radius = r, Color = Color3.fromHex("DDF4FF") })
	for _, b in live(c) do
		if (b.x - c.x0) ^ 2 + (b.z - c.z0) ^ 2 <= r * r then
			brittle(c, b, dur)
			tint(b, Color3.fromHex("DDF4FF"))
			hit(c, b, 1)
			if not c.e.running then
				break
			end
		end
	end
end

function cast.GlacierWaveDance(c)
	-- E: คลื่นน้ำแข็งเส้นตรงจากบอลหาบอส กว้าง 4 (ครึ่งกว้าง 2) บล็อกเปราะ 6 วิ และโดน 2 · บอส 50*pow
	local bx, bz = along(c, 1.0)
	local dur, wide = untilT(c, aw(c).WaveBrittle or 6), aw(c).WaveWidth or 4
	fx(c, "icewave", c.x0, c.z0, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("C4ECFF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, wide / 2, 2, false, function(b)
		brittle(c, b, dur)
		tint(b, Color3.fromHex("DDF4FF"))
	end)
	boss(c, 50 * c.pow)
end

function cast.AbsoluteZeroField(c)
	-- R: ทั้งสนามเป็นน้ำแข็ง บล็อกที่เปราะอยู่แล้วแตกทันที (99) ที่เหลือเปราะ 8 วิ และโดน 3 · บอสได้ BossDamage เต็ม
	local now = c.e.clock:Now()
	local stay = aw(c).FieldBrittle or 8
	local dur = untilT(c, stay)
	fx(c, "icefield", 0, 0, { Radius = 36, Color = Color3.fromHex("EEF9FF") })
	for _, b in live(c) do
		local wasBrittle = b.brittleUntil ~= nil and now < b.brittleUntil
		brittle(c, b, dur)
		tint(b, Color3.fromHex("EEF9FF"))
		hit(c, b, wasBrittle and 99 or 3)
		if not c.e.running then
			break
		end
	end
	if aw(c).BrittleMult then -- awakened: it snows for as long as the ice holds
		launch(c, "awsnow", { Duration = stay, BallId = c.ball.id })
	end
	ult(c)
end

------------------------------------------------------------------ Grimoire Knights: Shouting Anti-Magic Boy
function cast.ArmorBreakingBlackBlade(c)
	-- Q: แปลงบอลเป็นดาบดำ 5 วิ ทำลาย Armored ทันที · ดาเมจต่อโล่รูน Verdan x2 · ดาเมจทั่วไป x1.2
	local dur = aw(c).BladeTime or 5
	riskBuff(c, dur, 1.15, 1.2)
	c.ball.antiMagicUntil = untilT(c, dur)
	launch(c, "antimagic", { Radius = 6, Color = Color3.fromHex("8E1B1B") })
end

function cast.ReturnStrikeBlackBlade(c)
	-- E: 5 วิ สะท้อนการโจมตีของบอสที่ผ่านใกล้บอลหลักในรัศมี 8 กลับไปหาบอส (45*pow สูงสุด 3 ลูก)
	local r = aw(c).ReflectRadius or 8
	lasting(c, "antireflect", aw(c).ReflectTime or 5, { left = aw(c).Reflects or 3, ball = c.ball, r = r })
	fx(c, "antimagic", c.x0, c.z0, { Radius = r, Ring = true, Color = Color3.fromHex("8E1B1B") })
end

function cast.GiantBlackBladeCharge(c)
	-- R: ดาบดำยักษ์พุ่งตรงหาบอส กว้าง 6 (ครึ่งกว้าง 3) ทะลุทุกบล็อก ลบเกราะ Armored และลดโล่รูน 50% ของ HP ที่เหลือ · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	fx(c, "antimagic", c.x0, c.z0, { To = world(c, bx, bz), Width = aw(c).ChargeWidth or 6, Giant = true, Color = Color3.fromHex("3A0F12") })
	local runes = {}
	stripBlocks(c, c.x0, c.z0, bx, bz, (aw(c).ChargeWidth or 6) / 2, 99, true, function(b)
		if b.typeId == "RuneStone" then -- his blade never asks whether a ward still holds
			table.insert(runes, world(c, b.x, b.z))
		end
	end)
	if not c.e.running then
		return
	end
	if aw(c).RuneCut then
		launch(c, "awrune", { From = world(c, c.x0, c.z0), To = world(c, bx, bz), Width = aw(c).ChargeWidth, Points = runes })
	end
	if c.e.bossAI and c.e.bossAI.shield and c.e.bossAI.Absorb then
		local cutHP = math.ceil(c.e.bossAI.shield.HP * (aw(c).RuneCut or 0.5))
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
	local r = aw(c).OrbitRadius or 8
	local cx = clampArenaX(c.e, ball.x + dx * r, r + 1)
	local cz = clampArenaZ(c.e, ball.z + dz * r, r + 2, r + 2)
	ball.orbitLoop = {
		cx = cx,
		cz = cz,
		r = r,
		startAngle = math.atan2(ball.z - cz, ball.x - cx),
		elapsed = 0,
		dur = 1.2,
		hitCd = {},
		c = c,
	}
	fx(c, "windloop", cx, cz, { Radius = r, Duration = 1.2, Color = Color3.fromHex("DFF5E1") })
end

function cast.TailwindRescue(c)
	-- E: 13 วิ ครั้งแรกที่บอลหลักของผู้ร่ายหรือเพื่อนหลุดหลังแป้น (Z >= 37) ภูตลมจะพัดกลับขึ้นหาบอส (1 ครั้งต่อการร่าย)
	raiseGuard(c, "_sylphSaves", aw(c).GuardTime or 13, aw(c).GuardSaves or 1)
	fx(c, "tailwind", 0, 37.5, { Radius = c.e.halfWidth, Duration = aw(c).GuardTime or 13, Color = Color3.fromHex("A8E0B0") })
end

function cast.GaleArrowDive(c)
	-- R: ยิงธนูลมเส้นตรงจากบอลหาบอส กว้าง 4 (ครึ่งกว้าง 2) ทะลุบล็อก · บอลตามไป 2.4 วิ ทะลุบล็อก เร็ว x1.5 แล้วตกลงหาไม้เอง ไม่เลี้ยวกลับหาบอส · บอสได้ BossDamage เต็ม
	local bx, bz = along(c, 1.0)
	local dur = aw(c).FollowTime or 2.4
	launch(c, "windarrow", { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("7FBF8A") }) -- the ball rides behind it
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.0, 3)
	ult(c)
	if c.e.running then
		transform(c, dur, 1.5, 1.3)
		c.ball.piercing = true
		aimBallToward(c.ball, bx, bz, 1.5)
	end
end

------------------------------------------------------------------ Curse Wardens: Haunted Ring Swordsman (premium)
-- Q copies one Q or E of any other hero, E lays a domain of spectral swords that each hold such a copy,
-- R is the guardian spirit's beam. The pool is read from the roster, so a new hero joins it on its own.
local COPY_WINDUP, SWORD_WINDUP = 0.35, 0.18 -- the overlay, then the copied technique
-- how many swords, for how long, the gap between two casts and how many may wait: Shared/Awakening, by level
local DOMAIN_EXTRA = 2 -- swords for every caster after the first
local ECHO_WAIT = 3 -- the second copy lets a form of the first run this long at most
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
	local gear = modsOf(c.e, c.pl)
	local sk = table.clone(pickCopy(s, pool))
	local part = c.echo and c.echo.share or 1 -- the second copy of an awakened ring
	sk.Power, sk.BossDamage, sk.Mimic, sk.BlockShare = c.pow * part, (sk.BossDamage or 0) * part, true, part
	fx(c, "copycast", c.ball.x, c.ball.z, { SkillId = sk.Id, SkillKey = sk.Key, Name = sk.Name, Kanji = sk.Kanji, SkillColor = sk.Color, Sword = c.sword, UserId = c.pl.UserId, Color = CURSE })
	later(c, wait, function()
		local ball = c.ball
		if not ball.part or not ball.part.Parent then
			return
		end
		local e = c.e
		if c.sword and (e.clock:IsFrozen() or ball.strike or ball.heldUntil) then -- something else began meanwhile: back in the line
			if c.echo then
				s.echo = c.echo
			else
				s.pending = min(gear.SwordQueue, s.pending + 1)
			end
			s.nextAt = max(s.nextAt, e.clock:Now() + 0.1)
			return
		end
		s.nextAt = max(s.nextAt, e.clock:Now() + gear.SwordGap - (c.sword and wait or 0))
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
			ball = ball, pow = sk.Power, cast = c.cast, mimic = true,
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
	local second = aw(c).SecondCopy
	mimicOf(c.e, c.pl).echo = second and { share = second, pow = c.pow, from = untilT(c, COPY_WINDUP + 0.3), by = untilT(c, ECHO_WAIT) } or nil
	copyCast(c, (copyPools()), COPY_WINDUP, function()
		c.ball.strike = nil -- not EndStrike: the copy may have set a hold or a way point for this flight
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
	end)
end

------------------------------------------------------------------ E: the sword domain
local function domainCap(e: any, d: any): number
	local n, cap, most = 0, 0, 0
	for pl in d.casters do
		if not e.playerStates or e.playerStates[pl] then
			local gear = modsOf(e, pl) -- the furthest awakened of them sets the size
			n, cap, most = n + 1, max(cap, gear.DomainCap or 0), max(most, gear.DomainMax or 0)
		end
	end
	return min(most, cap + DOMAIN_EXTRA * max(0, n - 1))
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
	d.c, d.casters[c.pl] = c, c
	d.untilT = max(d.untilT or 0, untilT(c, aw(c).DomainTime))
	d.awake = d.awake or aw(c).Awake or nil
	local want = op == "open" and aw(c).DomainFirst or domainCap(e, d)
	local fresh = dropSwords(c, d, max(0, want - #d.swords))
	fx(c, "sworddomain", DOMAIN_X, DOMAIN_Z, { Op = op, Radius = DOMAIN_R, Duration = d.untilT - untilT(c, 0), Swords = fresh, Alive = #d.swords, Awake = d.awake })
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
						local full = m.pending >= (modsOf(e, ball.owner).SwordQueue or 3) -- the sword still breaks, it just owes nothing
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
		if m.echo then -- the second copy goes before the swords
			local ball = mainBall(e, pl)
			if not ball then
				m.echo = nil
			elseif now >= m.echo.from and now >= m.nextAt and not ball.strike and not ball.heldUntil and (not ball.transformBehavior or now >= m.echo.by) then
				local echo = m.echo
				m.echo = nil
				copyCast({ e = e, pl = pl, color = CURSE, ball = ball, pow = echo.pow, cast = 0, sword = true, echo = echo }, (copyPools()), SWORD_WINDUP)
			end
		elseif m.pending > 0 and now >= m.nextAt then
			local ball = mainBall(e, pl)
			if ball and not ball.strike and not ball.heldUntil then
				m.pending -= 1
				m.nextAt = now + modsOf(e, pl).SwordGap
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
		fx(stay, "guardian", bx + side * 14, bz + 7, { Duration = 4.3, UserId = c.pl.UserId, Awake = aw(c).Awake or nil })
	end)
	for i = 1, 5 do
		later(stay, i * 0.8, function()
			local nb = nearestBlock(c.e, bx, bz)
			fx(stay, "guardslap", nb and nb.x or bx, nb and nb.z or bz + 5, { UserId = c.pl.UserId })
			local far = not nb or (nb.x - bx) ^ 2 + (nb.z - bz) ^ 2 > 12 * 12
			if nb then
				hit(c, nb, 2)
			end
			if far then
				boss(stay, 10 * c.pow)
			end
		end)
	end
end

-- the first block the staff's ball breaks: the blow goes on into those around it
local function staffShock(e: any, ball: any, block: any)
	local c = ball.awShock
	if not c then
		return
	end
	ball.awShock = nil
	local r = aw(c).StaffShock
	fx(c, "awstaff", block.x, block.z, { Radius = r + BODY, Launch = true })
	sweep(c, 1, function(b)
		return b ~= block and (b.x - block.x) ^ 2 + (b.z - block.z) ^ 2 <= (r + BODY) ^ 2
	end)
end

------------------------------------------------------------------ engine hooks
HeroPowers.Cast = cast

-- The awakened Green Spiky Angler plays one long game of fists: once Rock, Scissors and Paper have all been thrown in a
-- match, his next technique wins it. That one hits harder, its flight at the boss too, and the count starts again.
local function fistGame(c: any)
	local win = aw(c).WinGame
	if not win then
		return
	end
	c.e.fistGame = c.e.fistGame or {}
	local thrown = c.e.fistGame[c.pl.UserId] or {}
	local won = thrown.Q and thrown.E and thrown.R
	if won then
		thrown = {}
		c.aw = table.clone(aw(c))
		c.aw.SkillDmgMult *= win
		c.ball.strikeMult = win
	else
		thrown[c.sk.Key] = true
	end
	c.e.fistGame[c.pl.UserId] = thrown
	launch(c, "awhands", { Key = c.sk.Key, Won = won and true or nil, Ready = thrown.Q and thrown.E and thrown.R and true or nil })
end

-- ท่าที่ลงตอนบอลเลยไม้ไปแล้ว: ดาเมจ/ภาพยังออกครบ แต่บอลตกต่อจากจุดเดิมด้วยทิศเดิม ร่างและเส้นทางบินถูกถอดทิ้ง
-- MimicCopy ไม่ถูกห่อ เพราะแค่ถือบอลรอท่าที่ลอกมา แล้วท่านั้นเข้ากติกานี้เองตามชนิดของมัน
for id, fn in table.clone(cast) do
	if not SAVERS[id] and id ~= "MimicCopy" then
		cast[id] = function(c: C)
			local ball = c.ball
			if not HeroPowers.PastPaddle(ball) then
				fn(c)
				return
			end
			local x, z, vx, vz = ball.x, ball.z, ball.vx, ball.vz
			local at = ball.part and ball.part.CFrame;
			(c :: any).fell = true
			fn(c)
			if not c.e.running or not ball.part or not ball.part.Parent then
				return
			end
			c.e:ClearBallTransform(ball)
			HeroPowers.EndStrike(ball)
			ball.wire, ball.orbitLoop, ball.homingUntil, ball.homingBolt = nil, nil, nil, nil
			ball.x, ball.z, ball.vx, ball.vz = x, z, vx, vz
			ball.part.CFrame = at
		end
	end
end

function HeroPowers.Land(e: any, player: Player, skill: any, color: Color3, aimX: number, aimZ: number, ball: any, castId: number)
	-- When cast right next to the boss, anchor z0 at mid-street (matching cutscene stand()) so beams/waves sweep the blocks & boss cleanly
	local castZ0 = max(ball.z, 4)
	local c: any = { e = e, pl = player, sk = table.clone(skill), color = color, x = aimX, z = aimZ, x0 = ball.x, z0 = castZ0, ball = ball, pow = skill.Power, cast = castId, mimic = skill.Mimic }
	if not skill.Mimic then
		c.color = aw(c).FxColor or color
	end
	if skill.Mimic then
		local ok, err = pcall(cast[skill.Id], c)
		if not ok then
			broken[skill.Id] = true
			warn("[Mimic] " .. skill.Id .. ": " .. tostring(err))
		end
		return
	end
	fistGame(c)
	cast[skill.Id](c)
end

------------------------------------------------------------------ the blink form
-- The ball stands still, is somewhere else, and stands still again. One blink covers the same ground, in the same small
-- steps and past the same walls, blocks, boss and shields as rolling would, only all of it in one tick, and it ends at
-- the first thing it meets. The engines (BreakoutEngine and the practice street) do the walking.
local BLINK_FORM = "StretchPunchChain"
local BLINK_GAP = 0.11 -- seconds between two blinks
local BLINK_REACH = 15 -- studs, on the way up
local BLINK_LEAP = 7 -- the next block he goes for is at least this far away, or nobody would see him go
local BLINK_ROUND = 3 -- blocks between two blows at the boss
HeroPowers.BLINK_TURN = 0.7 -- how far one blink bends towards the boss

-- ร่างที่เคลื่อนที่แบบวาร์ป: Q ทั้งร่าง และ E บอลยักษ์ (ร่างหัวเราะหลัง R ยังกลิ้งตามปกติ)
local function blinkForm(ball: any): boolean
	return ball.transformBehavior == BLINK_FORM or ball.transformBehavior == "InflatedGiantForm" and not ball.awLaugh
end

-- nil: the ball is not in the form, or it is on the last stretch to the shields and rolls. 0: it stands. Otherwise how
-- far it may go in this very tick.
function HeroPowers.BlinkReach(ball: any, now: number, speed: number): number?
	if not blinkForm(ball) then
		return nil
	end
	local down = ball.vz / max(0.01, sqrt(ball.vx * ball.vx + ball.vz * ball.vz))
	if ball.blinkDive and down <= 0 then -- รับทันแล้ว (หรือท่าเซฟดึงกลับ): พุ่งกลับขึ้นหาบอสต่อ
		ball.blinkDive, ball.blinkTo, ball.blinkRound, ball.steerAt = nil, nil, 0, now
	end
	-- ขาลงเร็วเต็มที่ของร่าง ช่วงสุดท้ายหน้าไม้พุ่งลงต่อเนื่องไม่หยุดรอ: รับไม่ทันคือตกจริง
	local reach = speed * BLINK_GAP
	if down > 0 and down * reach >= GameConfig.PADDLE_Z - GameConfig.PADDLE_DEPTH / 2 - ball.radius * 0.5 - ball.z then
		return nil
	end
	if now < (ball.blinkAt or 0) then
		return 0
	end
	ball.blinkAt = now + BLINK_GAP
	return down > 0 and reach or BLINK_REACH
end

-- One blow of the form at a block or the boss. True while the blow was one of the strong ones.
function HeroPowers.BlinkBlow(ball: any): boolean
	if ball.transformBehavior ~= BLINK_FORM then
		return true -- บอลยักษ์แรงเท่ากันทุกครั้งจนจบร่าง ไม่นับจำนวนหมัด
	end
	if ball.transformHitsLeft <= 0 then
		return false
	end
	ball.transformHitsLeft -= 1
	if ball.transformHitsLeft == 0 then
		ball.transformDamageMult = 1
	end
	return true
end

-- Whom he goes for next: from the boss or a block to another block, and after a few of them back to the boss. With the
-- street swept clean there is only the rebound, which bends back to the boss by itself.
-- ต่อยบอสแล้วพุ่งดิ่งลงหาไม้ (blinkDive) ไม่เลี้ยวกลับเอง ต้องรับให้ทันก่อนจึงได้ขึ้นไปต่อยรอบใหม่
-- `first`: หมัดเปิดร่าง ไล่บล็อกต่อได้หนึ่งรอบก่อนดิ่งลง
local function blinkNext(e: any, ball: any, now: number, met: string, first: boolean?)
	if ball.blinkDive then
		if met == "block" then
			ball.vz = abs(ball.vz) -- บล็อกที่ขวางขาลงโดนต่อยทะลุไป
		end
		return
	end
	ball.blinkTo = nil
	ball.blinkRound = met == "block" and (ball.blinkRound or 0) + 1 or 0
	if met ~= "boss" then
		ball.steerAt = now -- not the rebound off a wall or the shields: straight back at it
	end
	if (met == "boss" and first or met == "block") and ball.blinkRound < BLINK_ROUND then
		local far = math.huge
		for _, b in e.blocks do
			local d = (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2
			if not b.destroyed and d >= BLINK_LEAP * BLINK_LEAP and d < far then
				far, ball.blinkTo, ball.steerAt = d, b, now
			end
		end
	end
	if met == "block" and not ball.blinkTo then
		ball.blinkRound = 0
	end
	if met == "boss" and not ball.blinkTo then
		ball.blinkDive = true
		HeroPowers.DropToPaddle(ball)
	end
end
-- Where the ball is bending to at the moment, and how sharply (1 = straight there).
function HeroPowers.BlinkAim(e: any, ball: any): (number, number, number)
	local b = ball.blinkTo
	if b and not b.destroyed then
		return b.x, b.z, 1
	end
	return BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z, HeroPowers.BLINK_TURN
end

-- The blink is over: the screens get one picture for all of it. `met`: "wall", "paddle", "block", "boss" or nothing.
function HeroPowers.BlinkDone(e: any, ball: any, now: number, fromX: number, fromZ: number, met: string?, strong: boolean?, first: boolean?)
	if met then
		ball.blinkAt = now + BLINK_REST
		blinkNext(e, ball, now, met, first)
	end
	if not met and (ball.x - fromX) ^ 2 + (ball.z - fromZ) ^ 2 < 0.25 then
		return
	end
	local o = e.arenaOrigin
	emit(e, "Power", mark(e, ball.owner, {
		Kind = "steamblink", BallId = ball.id, Color = ball.transformColor or Color3.fromHex("FF8896"), Met = met, Strong = strong or nil, First = first, Launch = first,
		Position = Vector3.new(o.X + fromX, o.Y, o.Z + fromZ), To = Vector3.new(o.X + ball.x, o.Y, o.Z + ball.z), Radius = ball.radius,
	}))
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
	-- บอลเลยไม้ไปแล้ว: ไม่ใช่ท่าเซฟก็ไม่มีการพุ่งขึ้นหาบอส (MimicCopy ระหว่างรอท่าที่ลอกมายังถือบอลไว้ได้)
	if HeroPowers.PastPaddle(ball) and not SAVERS[skill.Id] and not (skill.Id == "MimicCopy" and (ball.strikeHold or 0) > e.clock:Now()) then
		HeroPowers.EndStrike(ball)
		return
	end
	if not ball.transformBehavior then
		ball.skipBlocks = nil -- ท่าใหม่ที่ไม่ใช่ร่างโหนสลิง ชนบล็อกตามปกติ
	end
	ball.strike = {
		player = player, color = color, skill = skill.Id,
		damage = 40 * (skill.Power or 1) * modsOf(e, player).SkillDmgMult * (ball.strikeMult or 1),
		after = ball.strikeAfter, -- what the skill does once the flight has hit
		from = max(e.clock:Now(), ball.strikeHold or 0),
		blink = skill.Behavior == BLINK_FORM or nil, -- he does not fly there, he is there
	}
	local via = ball.strikeVia
	ball.strikeVia, ball.strikeAfter, ball.strikeMult = nil, nil, nil
	if via and e.clock:Now() - via.at < 0.1 then -- set by this very cast, see flyVia
		ball.strike.via = via
	end
	if ball.strike.blink then
		return -- no flight, no comet
	end
	if ball.transformUntil and ball.transformUntil > 0 then
		ball.transformUntil += 0.3 -- ชดเชยช่วงพุ่งหาบอสเล็กน้อย ไม่แถมเวลาร่างเกินจริง
	end
	ball.part:SetAttribute("StrikeColor", color)
	ball.part:SetAttribute("Strike", true)
end

function HeroPowers.EndStrike(ball: any)
	ball.strike, ball.strikeVia, ball.strikeHold, ball.strikeAfter, ball.strikeMult = nil, nil, nil, nil, nil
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
	local fromX, fromZ = ball.x, ball.z
	if not s.launched and not s.blink then
		s.launched = true
		emit(e, "SkillLaunch", mark(e, s.player, { BallId = ball.id, Color = s.color, Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z), To = s.via and Vector3.new(e.arenaOrigin.X + s.via.x, BOSS.Y, e.arenaOrigin.Z + s.via.z) or BOSS }))
	end
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
	local dist = s.blink and 140 or STRIKE_SPEED * dt -- longer than the street: a blink arrives in the tick it starts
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
			if not b.destroyed and not ball.skipBlocks then -- โหนสลิงข้ามหัวบล็อกไปหาบอส
				local nx, nz = math.clamp(ball.x, b.x - b.halfW, b.x + b.halfW), math.clamp(ball.z, b.z - b.halfD, b.z + b.halfD)
				if (ball.x - nx) ^ 2 + (ball.z - nz) ^ 2 <= ball.radius ^ 2 then
					e:DamageBlock(b, 99, s.player, false)
					if e.running then
						staffShock(e, ball, b)
					end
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
			HeroPowers.GiantFall(ball)
			local at = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y + 5, e.arenaOrigin.Z + bz + HALF.Z)
			if s.blink then
				HeroPowers.BlinkDone(e, ball, now, fromX, fromZ, "boss", true, true)
			else
				emit(e, "SkillStrike", mark(e, s.player, { BallId = ball.id, Color = s.color, Position = at }))
				if blinkForm(ball) then -- บอลยักษ์เปิดร่างด้วยการบินใส่บอส จากนั้นวาร์ปต่อ
					ball.blinkAt = now + BLINK_REST
					blinkNext(e, ball, now, "boss", true)
				end
			end
			e.callbacks.onBossDamaged(floor(s.damage * max(1, ball.transformDamageMult or 1) * fusionMult(e) + 0.5), s.player, at)
			if s.after and e.running then
				s.after()
			end
			return true
		end
	end
	return true
end

local function active(e: any, key: string, player: Player?): any
	local s = player and e.powers[key .. player.UserId]
	return s and e.clock:Now() < s.untilT and s or nil
end

-- A form has run out by itself (not because something new was cast). An awakened Masked Book Ninja's ball then
-- steps out of a rip in front of the boss and strikes once more.
function HeroPowers.EndForm(e: any, ball: any)
	local c = ball.awWarp
	e:ClearBallTransform(ball, true) -- จบเอง: บอลลงมาหาไม้
	ball.awWarp = nil
	if not c or ball.isClone or HeroPowers.PastPaddle(ball) then -- เลยไม้แล้วไม่วาร์ปกลับไปหน้าบอส
		return
	end
	e.clock:After(RELEASE, function()
		if not e.running or not ball.part or not ball.part.Parent or ball.strike or ball.transformBehavior or ball.heldUntil then
			return
		end
		local fromX, fromZ = ball.x, ball.z
		ball.x = math.clamp(BOSS.X - e.arenaOrigin.X, -e.halfWidth + ball.radius, e.halfWidth - ball.radius)
		ball.z = BOSS.Z - e.arenaOrigin.Z + HALF.Z + ball.radius + 9
		fx(c, "awwarp", fromX, fromZ, { To = world(c, ball.x, ball.z) })
		HeroPowers.BeginStrike(e, ball, c.pl, c.sk, c.color)
	end)
end

-- A clone's time is up (the engines ask right before it goes): those of an awakened Fox Spirit Rascal do not just
-- vanish, they throw themselves at the boss.
function HeroPowers.CloneExpired(e: any, ball: any)
	local c = ball.awRush
	if not c then
		return
	end
	c.rushed = (c.rushed or 0) + 1
	local fly = 0.35 + (c.rushed % 5) * 0.06 -- not all in one instant
	fx(c, "awfox", ball.x, ball.z, { To = BOSS, Time = fly, Launch = true })
	e.clock:After(fly, function()
		if e.running then
			e.callbacks.onBossDamaged(aw(c).CloneRush, c.pl, BOSS + Vector3.new(rng:NextNumber(-3, 3), 6, 0))
		end
	end)
end

-- What the boss takes from everybody at the moment, skills, balls and fusions alike: an awakened Crimson Hair
-- Captain's pressure weighs on him too. Whoever books the damage (MatchManager, the practice street) asks here.
function HeroPowers.BossTakes(e: any): number
	local p = e and e.powers
	return p and p._pressureVulnUntil and e.clock:Now() < p._pressureVulnUntil and 1 + p._pressureVuln or 1
end

-- A block under the awakened avenger's black fire takes more, from whatever source.
function HeroPowers.MarkedHit(e: any, b: any, dmg: number): number
	return b.awEyeUntil and e.clock:Now() < b.awEyeUntil and share(dmg, b.awEyeMult) or dmg
end

-- The awakened giant's wave throws what is still standing outwards; it slides back home later.
function HeroPowers.ShockPush(e: any, ball: any, r: number)
	if not ball.awPush then
		return
	end
	for _, b in e.blocks do
		local dx, dz = b.x - ball.x, b.z - ball.z
		local d = max(0.5, sqrt(dx * dx + dz * dz))
		if not b.destroyed and not b.pinned and d <= r then
			HeroPowers.Shove(e, b)
			local push = 5 * (1 - 0.6 * d / r)
			b.x = math.clamp(b.x + dx / d * push, -e.halfWidth + 3, e.halfWidth - 3)
			b.z = math.clamp(b.z + dz / d * push, -e.halfDepth + 12, GameConfig.PADDLE_Z - 12)
			e:UpdateBlockCFrame(b)
		end
	end
end

-- Every hit of the ball itself asks here first: an awakened Pink Fist Brawler lands a perfect one now and then.
function HeroPowers.BallHitMult(e: any, ball: any): number
	local d = not ball.isClone and active(e, "divergent", ball.owner)
	local every = d and aw(d.c).FlashEvery
	if not every then
		return 1
	end
	d.hits = (d.hits or 0) + 1
	if d.hits % every ~= 0 then
		return 1
	end
	fx(d.c, "awflash", ball.x, ball.z, { Radius = 5 })
	return aw(d.c).FlashMult
end

-- คืนข้อมูลโดมผ่าตัดที่ครอบจุดของบอลอยู่ (ทำงานให้บอลของทุกคนในทีม!)
-- Never more than one: domes standing in each other do not add up, the widest around the ball counts.
local function domes(e: any): { any }
	local list = {}
	local now = e.clock:Now()
	for k, s in pairs(e.powers) do
		if type(k) == "string" and string.sub(k, 1, 10) == "piercezone" and type(s) == "table" and now < (s.untilT or 0) then
			table.insert(list, s)
		end
	end
	return list
end
function HeroPowers.GetSurgeonDome(e: any, ball: any): any?
	if not e or not e.powers or not e.clock then
		return nil
	end
	local best: any = nil
	for _, s in domes(e) do
		if (ball.x - s.x) ^ 2 + (ball.z - s.z) ^ 2 <= s.r * s.r then
			if not best or s.r > best.r or (s.r == best.r and (s.bounces or 4) > (best.bounces or 4)) then
				best = s
			end
		end
	end
	return best
end

-- The dome as the screens draw it: as wide as the widest that stands, until the last one ends. `Left` is match time,
-- which waits through cutscenes, so it goes out with every match state. nil the moment none works any more.
function HeroPowers.SurgeonDome(e: any): { X: number, Z: number, R: number, Left: number }?
	local now, out = e.clock:Now(), nil :: any
	for _, s in domes(e) do
		out = out or { X = e.arenaOrigin.X + s.x, Z = e.arenaOrigin.Z + s.z, R = 0, Left = 0 }
		out.R, out.Left = max(out.R, s.r), max(out.Left, s.untilT - now)
	end
	return out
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
				if (dx * dx + dz * dz) <= s.r * s.r then
					s.left -= 1
					local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
					fx(s.c, "antimagic", x, z, { To = world(s.c, bx, bz), Width = 3.5, Color = Color3.fromHex("8E1B1B") })
					return true, floor(45 * s.c.pow * aw(s.c).SkillDmgMult + 0.5), s.c.pl
				end
			end
		end
	end
	return false, 0, nil
end

-- ตรวจว่าภูตลม (WindProdigy E) ช่วยพัดบอลหลักที่กำลังจะหลุดกลับขึ้นไปได้ไหม (1 ครั้งต่อการร่าย หรือ 2 เมื่อปลุกถึง A4)
local SAVE_GAP = 1
function HeroPowers.CheckSylphSave(e: any, ball: any): boolean
	local saves = e.powers._sylphSaves
	if not saves then
		return false
	end
	local now = e.clock:Now()
	for i = #saves, 1, -1 do
		local s = saves[i]
		if now >= s.untilT then
			table.remove(saves, i)
		elseif now - (s.saved[ball.id] or -1) >= SAVE_GAP then -- one fall, one save: never the same ball twice in a row
			s.left -= 1
			s.saved[ball.id] = now
			fx(s.c, "tailwind", ball.x, ball.z, { Radius = 7.5, Save = true, Color = Color3.fromHex("A8E0B0") })
			if s.left <= 0 then
				table.remove(saves, i)
			elseif s.untilT - now > 1 then -- the save has taken the curtain down: hang it up again for what is left
				fx(s.c, "tailwind", 0, 37.5, { Radius = e.halfWidth, Duration = s.untilT - now, Color = Color3.fromHex("A8E0B0") })
			end
			local fast = aw(s.c).GuardSpeed
			if fast then
				ball.swapBoostUntil, ball.swapBoost = now + aw(s.c).GuardSpeedTime, fast -- the engine's own passing boost
				fx(s.c, "awgale", ball.x, ball.z, { Duration = aw(s.c).GuardSpeedTime, BallId = ball.id })
			end
			return true
		end
	end
	return false
end

-- MaskedNinja E (Kamui Warp Net): catches a falling main ball behind the paddle (Z >= 37) and warps it straight to in front of the Boss!
function HeroPowers.CheckVoidSave(e: any, ball: any): boolean
	local saves = e.powers._voidSaves
	if not saves then
		return false
	end
	local now = e.clock:Now()
	for i = #saves, 1, -1 do
		local s = saves[i]
		if now >= s.untilT then
			table.remove(saves, i)
		elseif now - (s.saved[ball.id] or -1) >= SAVE_GAP then
			s.left -= 1
			s.saved[ball.id] = now
			local bx = BOSS.X - e.arenaOrigin.X
			local minSafeZ = BOSS.Z - e.arenaOrigin.Z + HALF.Z + 3.5
			local tx = math.clamp(bx + (rng:NextNumber() - 0.5) * 8, -e.halfWidth + ball.radius + 2, e.halfWidth - ball.radius - 2)
			local tz = minSafeZ + ball.radius
			local fromX, fromZ = ball.x, ball.z
			ball.x, ball.z = tx, tz
			ball.vx = math.clamp((bx - tx) * 1.4, -18, 18)
			ball.vz = -math.max(math.abs(ball.vz), 38)
			ball.swapBoostUntil, ball.swapBoost = now + 2.0, 1.15
			if ball.part and ball.part.Parent then
				ball.part.Position = Vector3.new(e.arenaOrigin.X + tx, ball.part.Position.Y, e.arenaOrigin.Z + tz)
			end
			fx(s.c, "voidnet", fromX, fromZ, {
				Save = true,
				To = Vector3.new(e.arenaOrigin.X + tx, e.arenaOrigin.Y, e.arenaOrigin.Z + tz),
				Color = s.c.color,
			})
			if s.left <= 0 then
				table.remove(saves, i)
			elseif s.untilT - now > 1 then
				fx(s.c, "voidnet", 0, 37.5, { Radius = e.halfWidth, Duration = s.untilT - now, Color = s.c.color })
			end
			return true
		end
	end
	return false
end

-- An awakened sovereign's soldier has reached the boss: his shadow goes up. Those of E fight on afterwards.
local function shadowBurst(w: any)
	local r = aw(w.c).ShadowBurst
	if not r or w.burst then
		return
	end
	w.burst = true
	fx(w.c, "awshade", w.x, w.z, { Radius = r })
	for _, b in live(w.c) do
		if not b.destroyed and w.c.e.running and (b.x - w.x) ^ 2 + (b.z - w.z) ^ 2 <= (r + BODY) ^ 2 then
			w.c.e:DamageBlock(b, 2, w.c.pl, true)
		end
	end
end

function HeroPowers.Step(e: any, now: number, dt: number)
	stepDomain(e, now)
	if e.powers._awBurning then -- blocks an awakened Flame Kick Chef has lit
		e.powers._awBurning = false
		for _, b in ipairs(e.blocks) do
			local f = b.awBurn
			if f and not b.destroyed then
				if now >= f.at then
					f.at += 1
					f.left -= 1
					if f.left <= 0 then
						b.awBurn = nil
					end
					e:DamageBlock(b, 1, f.pl, true)
					if not e.running then
						return
					end
				end
				e.powers._awBurning = e.powers._awBurning or b.awBurn ~= nil
			end
		end
	end
	if e.powers._moonFlames then -- blocks the Crimson Moon Legend's fire wave has lit
		stepMoonFire(e, now)
		if not e.running then
			return
		end
	end
	-- ล้างสีแรงกดดันราชาเมื่อหมดเวลา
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
							hit(r.c, b, 1)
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
							hit(wp.c, b, 1, false)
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
					ult(f8.c, 0.5)
				end
				ball.figure8 = nil
				HeroPowers.DropToPaddle(ball) -- จบเลข 8 มังกรส่งบอลลงหาไม้
			else
				local elapsed = now - f8.startT
				local prog = math.clamp(elapsed / f8.dur, 0, 1)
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
					if aw(f8.c).SunDance then
						fx(f8.c, "awdance", ball.x, ball.z, { Radius = aw(f8.c).SunRingRadius, Index = curHalf, Launch = true })
						dropFireRing(f8.c, ball.x, ball.z, ball.owner)
					end
					if f8.bossHitFirst and f8.bossBonusPct < 0.45 then
						f8.bossBonusPct += 0.15
						ult(f8.c, 0.15)
					end
				end
				if not f8.bossHitFirst and abs(ball.z - bz) <= 6 then
					f8.bossHitFirst = true
					ult(f8.c, 0.5)
				end
			end
		end
		-- มังกรสายฟ้า SleepyThunder R: วิ่งขึ้นลงเป็นเส้นตรง สะท้อนบนล่างไม่เฉียง ชนบอสสูงสุด 3 ครั้ง (100% / 35% / 35%)
		local tv = ball.thunderVertical
		if tv then
			if now >= tv.untilT then
				ball.thunderVertical = nil
				HeroPowers.DropToPaddle(ball) -- จบสายฟ้าขึ้นลง บอลต้องลงให้ผู้เล่นรับ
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
				elseif ball.z >= maxZ or (tv.turnAt and now >= tv.turnAt) then
					ball.z = min(ball.z, maxZ)
					ball.vz = -abs(ball.vz)
					tv.turnAt = nil
				end
				local bossZ = BOSS.Z - e.arenaOrigin.Z + HALF.Z
				if ball.z <= bossZ + ball.radius + 2 and now >= tv.nextBossHit and tv.bossHits < tv.maxHits then
					tv.bossHits += 1
					tv.nextBossHit = now + 0.45
					ult(tv.c, tv.bossHits == 1 and 1.0 or 0.35)
					fx(tv.c, "thunderdash", ball.x, bossZ, { To = world(tv.c, ball.x, maxZ), Width = 4, Color = Color3.fromHex("F29A1F") })
					ball.vz = abs(ball.vz)
					local more = tv.maxHits - tv.bossHits
					if aw(tv.c).WyrmHits and more > 0 then -- awakened: he turns back early enough for every strike he has left
						tv.turnAt = now + max(0.5, (tv.untilT - now - 0.15) / more) / 2
					end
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
							hit(ol.c, b, 2, false)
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
					hit(w.c, w.target, 3)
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
							hit(w.c, b, 2)
						end
					end
				end
			end
		end
		-- ติดตามเป้าต่อเนื่อง (SpinningCaptain R ทุก 0.6 วิ / SilverAssassin R ทุก 0.35 วิ)
		if ball.homingUntil and now < ball.homingUntil then
			if now >= (ball.homingNext or 0) and not ball.strike and not HeroPowers.PastPaddle(ball) then -- the opening flight at the boss comes first
				ball.homingNext = now + (ball.homingInterval or 0.6)
				local hb = ball.homingBolt
				if hb and hb.mode == ball.transformBehavior and hb.last then -- awakened: lightning into the block he leaves behind
					local b = hb.last.destroyed and nearestBlock(e, hb.last.x, hb.last.z) or hb.last
					if b and not b.destroyed then
						fx(hb.c, "awbolt", ball.x, ball.z, { To = world(hb.c, b.x, b.z) })
						e:DamageBlock(b, aw(hb.c).AssassinBolt, hb.c.pl, true)
						if not e.running then
							return
						end
					end
				end
				local tx, tz
				if ball.skipBlocks then
					tx, tz = odmTarget(e, ball)
				else
					tx, tz = nextTarget(e, ball.x, ball.z)
				end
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
			ball.homingUntil, ball.homingBolt = nil, nil
		end
		-- ใบมีดคู่หมุน SpinningCaptain A6: เฉี่ยวบล็อกรอบบอลทุก 0.5 วิ ตลอดร่าง E / R
		local tw = ball.twinBlades
		if tw then
			if ball.transformBehavior ~= tw.mode or now >= ball.transformUntil then
				ball.twinBlades = nil
			elseif now >= tw.nextTick then
				tw.nextTick = now + 0.5
				for _, b in ipairs(e.blocks) do
					if not b.destroyed and (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= (tw.r + BODY) ^ 2 then
						e:DamageBlock(b, 1, tw.c.pl, true)
						if not e.running then
							return
						end
					end
				end
			end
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
					if #s.shadows >= (aw(s.c).Shadows or 8) then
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
									hit(s.c, b, 1)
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
					local hold, cross = aw(s.c).TrailHold or 1.5, aw(s.c).LightCross
					fx(s.c, "lighttrail", ax, az, { To = world(s.c, bx, bz), Hold = hold })
					later(s.c, hold, function()
						damageSegment(s.c, ax, az, bx, bz, 2.0, 3)
						if cross and e.running then -- awakened: the light breaks and runs on across itself
							local mx, mz, far = (ax + bx) / 2, (az + bz) / 2, max(0.01, sqrt((bx - ax) ^ 2 + (bz - az) ^ 2))
							local ox, oz = -(bz - az) / far * 6, (bx - ax) / far * 6
							fx(s.c, "awlight", mx - ox, mz - oz, { To = world(s.c, mx + ox, mz + oz), Time = 0.22 })
							later(s.c, 0.22, function()
								segment(s.c, mx - ox, mz - oz, mx + ox, mz + oz, 2, cross, 0)
							end)
						end
					end)
				end
			end
		end
	end
	-- อัปเดตผู้ช่วยเดินเองในสนาม (ทหารเงา ShadowSovereign E/R) ปลุก A6: ถึงบอสแล้วระเบิดเงา 1 ครั้งต่อตน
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
						hit(w.c, nb, 2)
					else
						fx(w.c, "cut", w.x - 3, w.z + 2, { To = world(w.c, tx + 3, tz - 2), Width = 1.5 })
						shadowBurst(w)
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
					table.remove(walkers, i)
					shadowBurst(w)
					ultPart(w.c, w.share[1], w.share[2])
				else
					local step = min(d, w.speed * dt)
					w.x += dx / d * step
					w.z += dz / d * step
					for _, b in e.blocks do
						if not b.destroyed and not w.hit[b] then
							if abs(b.x - w.x) <= w.laneHalfW + b.halfW and abs(b.z - w.z) <= 2.8 then
								w.hit[b] = true
								hit(w.c, b, 3)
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
					if dist >= dome.r * 0.72 and ball.vz > 0 and (ball._domeBounces or 0) < (dome.bounces or 4) and now >= (ball._domeBounceAt or 0) then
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
	staffShock(e, ball, block)
	if not e.running then
		return
	end
	-- กับระเบิดพลัง Proud Royal Prince E: บอลลูกใดก็ได้ชนบล็อกที่มีลูกพลัง -> ระเบิดรัศมี 7 ดาเมจ 3 และจุดชนวนต่อกัน
	if block.bigBang then
		detonateEnergyMine(e, block, nil, 1)
		if not e.running then
			return
		end
	end
	-- วงไฟ CheckeredBlade E: บอลหลักของผู้ร่ายชนบล็อก -> ทิ้งวงไฟรัศมี 4.5 นาน 3 วิ (สูงสุด 4 วง)
	local hk = not ball.isClone and active(e, "sunfire", ball.owner)
	if hk then
		dropFireRing(hk.c, block.x, block.z, ball.owner)
	end
	local d = not ball.isClone and active(e, "divergent", ball.owner)
	if d then -- the cursed energy arrives a moment after the fist
		local x, z = block.x, block.z
		later(d.c, 0.16, function()
			fx(d.c, "ring", x, z, { Radius = 5 })
			circle(d.c, x, z, 5, 2)
			for _ = 1, aw(d.c).EchoSplash or 0 do -- and on to the nearest one it did not reach
				local near, best = nil, 12 * 12
				for _, b in live(d.c) do
					local far = (b.x - x) ^ 2 + (b.z - z) ^ 2
					if far > 5 * 5 and far < best then
						near, best = b, far
					end
				end
				if near then
					fx(d.c, "ring", near.x, near.z, { Radius = 2.6 })
					hit(d.c, near, 2)
				end
			end
		end)
	end
	-- (SpottedSurgeon E/R: เกจฮีลและโบนัสในโดมถูกคำนวณใน BreakoutEngine)
	if ball.homingBolt then
		ball.homingBolt.last = block -- SilverAssassin R: the one he has just passed
	end
	-- กรงเล็บ SilverAssassin Q: ฉีกบล็อกข้างเคียง 4 ทิศ ดาเมจ 1 ต่อก้อน (ปลุก A2: แต่ละก้อนที่โดนฉีกต่ออีก 1 ชั้น)
	local kl = not ball.isClone and not e._clawSpread and active(e, "assassinclaw", ball.owner)
	if kl then
		e._clawSpread = true
		fx(kl.c, "claw", block.x, block.z, { Radius = 4.5 })
		local torn, edge = { [block] = true }, { block }
		for layer = 0, aw(kl.c).ClawChain or 0 do
			local list = {} -- all of a layer first: what it breaks must not hide the next one
			for _, from in edge do
				for _, b in e.blocks do
					if not b.destroyed and not torn[b] then
						local dx, dz = abs(b.x - from.x), abs(b.z - from.z)
						local adjH = dx <= (from.halfW * 2 + 2.8) and dz <= 2.2
						local adjV = dz <= (from.halfD * 2 + 2.8) and dx <= 2.2
						if adjH or adjV then
							torn[b] = true
							table.insert(list, b)
						end
					end
				end
			end
			if layer > 0 and #list > 0 then
				local points = {}
				for n, b in list do
					points[n] = world(kl.c, b.x, b.z)
				end
				fx(kl.c, "awclaw", block.x, block.z, { Points = points })
			end
			for _, b in list do
				if not b.destroyed then -- a bomb of this layer may have taken it already
					hit(kl.c, b, 1)
				end
				if not e.running then
					break
				end
			end
			if not e.running then
				break
			end
			edge = list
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
	-- เกราะแข็ง WallBreaker E: รอยแตกลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน (ปลุก A2: 4) ดาเมจ 2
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
			for i = 1, min(aw(hd.c).CrackSpread or 3, #side) do
				local b = side[i]
				if not b.destroyed then
					fx(hd.c, "crack", b.x, b.z, { To = world(hd.c, block.x, block.z), Width = 1.2, Color = Color3.fromHex("C9A27E") })
					hit(hd.c, b, 2)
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

-- หลังบอลชนผนัง (SpinningCaptain E ยิงสลิงดึงตัวเข้าหาบอส, SilverAssassin E เด้งมุมคม)
function HeroPowers.WallBounce(e: any, ball: any)
	local bd = ball.bladeDance
	if bd then
		bd.out = false -- off the rail and straight back into the boss
		danceRing(e, ball, bd)
		local dmg = aw(bd.c).WallBlades
		local b = dmg and nearestBlock(e, ball.x, ball.z)
		if b then -- and one of his blades goes its own way
			local fly = 0.2
			fx(bd.c, "awknife", ball.x, ball.z, { To = world(bd.c, b.x, b.z), Time = fly, Launch = true })
			e.clock:After(fly, function()
				if e.running and not b.destroyed then
					e:DamageBlock(b, dmg, bd.c.pl, true)
				end
			end)
		end
	elseif ball.transformBehavior == "SpinningSlash" and (ball.transformUntil or 0) > e.clock:Now() and not HeroPowers.PastPaddle(ball) then
		local tx, tz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
		aimBallToward(ball, tx, tz, 1.0)
		emit(e, "Power", {
			Kind = "wire", Color = ball.transformColor or Color3.fromHex("DDE3E8"),
			Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z),
			To = Vector3.new(e.arenaOrigin.X + tx, e.arenaOrigin.Y, e.arenaOrigin.Z + tz),
			Time = 0.45,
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
