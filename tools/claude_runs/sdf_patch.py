"""sdf_patch.py - SkillDeliveryFix r1: edits to HeroPowers, BreakoutEngine, PowerFX and Roster (run once on a clean src)."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def patch(path,edits):
    raw=open(f"{R}/{path}",encoding="utf8",newline="").read(); crlf="\r\n" in raw; s=raw.replace("\r\n","\n")
    for a,b in edits:
        assert s.count(a)==1,(path,s.count(a),a[:90]); s=s.replace(a,b)
    open(f"{R}/{path}","w",encoding="utf8",newline="").write(s.replace("\n","\r\n") if crlf else s)

H=[]
def e(a,b): H.append((a,b))
e('''-- lasting powers start counting when the cutscene lets go''','''-- What travels with the ball belongs to play, not to the picture: while the scene runs the ball stands still and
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
-- lasting powers start counting when the cutscene lets go''')
# shared aim helpers
e('''-- ปัดมุมสะท้อนให้เป็นมุมคมแบบซิกแซก''','''-- the blocks between z and the boss: what a launch may aim at without turning back to the player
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

-- ปัดมุมสะท้อนให้เป็นมุมคมแบบซิกแซก''')
# SpinningCaptain
e('''	local target = farthestBlock(c.e, c.ball.x, c.ball.z)
	local tx, tz''','''	-- เลือกเฉพาะบล็อกที่อยู่ข้างหน้า ไม่ดึงบอลย้อนกลับมาทางผู้เล่น แล้วพุ่งต่อไปหาบอส
	local target = farthestOf(blocksAhead(c.e, c.ball.z), c.ball.x, c.ball.z)
	local tx, tz''')
e('''	fx(c, "wire", c.ball.x, c.ball.z, { To = world(c, tx, tz), Time = 0.7 })
''','''	launch(c, "wire", { To = world(c, tx, tz), Time = 0.7 })
	if target then
		flyVia(c, tx, tz)
	end
''')
e('''local function farthestBlock(e: any, x: number, z: number): any
	local best, bd = nil, -1
	for _, b in e.blocks do
''','''local function farthestOf(list: { any }, x: number, z: number): any
	local best, bd = nil, -1
	for _, b in list do
''')
e('''	c.ball.piercing = true
	fx(c, "ring", c.ball.x, c.ball.z, { Radius = 6 })
''','''	c.ball.piercing = true
	launch(c, "ring", { Radius = 6 })
''')
e('''	c.ball.homingColor = c.color
	ult(c, 0.5)
''','''	c.ball.homingColor = c.color
	launch(c, "wire", { To = world(c, along(c, 1)), Time = 0.45 })
	ult(c, 0.5)
''')
# SpikyAngler
e('''	fx(c, "boom", c.ball.x, c.ball.z, { Radius = 6 })
	fx(c, "gale", c.ball.x, c.ball.z, { To = world(c, bx, bz), Width = 4.5 })
''','''	launch(c, "boom", { Radius = 6 })
	launch(c, "gale", { To = world(c, bx, bz), Width = 4.5 })
''')
# SilverAssassin
e('''	fx(c, "claw", c.ball.x, c.ball.z, { Radius = 5.5 })
''','''	launch(c, "claw", { Radius = 5.5 })
''')
e('''	fx(c, "bolt", c.ball.x, c.ball.z, { To = world(c, c.ball.x + c.ball.vx * 0.25, c.ball.z + c.ball.vz * 0.25) })
''','''	launch(c, "bolt", { To = world(c, along(c, 0.6)) }) -- the way the ball really leaves
''')
e('''	c.ball.homingColor = Color3.fromHex("BFE6FF")
''','''	c.ball.homingColor = Color3.fromHex("BFE6FF")
	launch(c, "bolt", { To = world(c, along(c, 1)), Time = 0.25, Color = Color3.fromHex("BFE6FF") })
''')
# densest cluster ahead
e('''local function densestCluster(e: any, r: number): (number?, number?)
	local list = {}
	for _, b in e.blocks do
		if not b.destroyed then
			table.insert(list, b)
		end
	end
''','''local function densestCluster(list: { any }, r: number): (number?, number?)
''')
# OrangeFighter Q
e('''	fx(c, "boom", c.ball.x, c.ball.z, { Radius = 6, Color = Color3.fromHex("E0312B") })
	fx(c, "ring", c.ball.x, c.ball.z, { Radius = 8, Color = Color3.fromHex("E0312B") })
''','''	launch(c, "boom", { Radius = 6, Color = Color3.fromHex("E0312B") })
	launch(c, "ring", { Radius = 8, Color = Color3.fromHex("E0312B") })
''')
# PolearmFighter Q
e('''	-- พลองสามท่อน: ตีบอลพุ่งไปกลุ่มบล็อกหนาแน่นที่สุด ความเร็ว x1.3 นาน 2.5 วิ
	transform(c, 2.5, 1.3, 1.0)
	local cx, cz = densestCluster(c.e, 10)
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z
	local tx, tz = cx or bx, cz or bz
	aimBallToward(c.ball, tx, tz, 1.0)
	fx(c, "boom", c.ball.x, c.ball.z, { Radius = 5, Color = Color3.fromHex("C8D0C0") })
	fx(c, "gale", c.ball.x, c.ball.z, { To = world(c, tx, tz), Width = 3.5, Color = Color3.fromHex("C8D0C0") })
''','''	-- พลองสามท่อน: ตีบอลพุ่งไปกลุ่มบล็อกหนาแน่นที่สุด "ข้างหน้า" แล้วพุ่งต่อใส่บอส ความเร็ว x1.3 นาน 2.5 วิ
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
''')
# PolearmFighter R
e('''	-- นักรบหอกร่างตื่น: ใบมีดหมุน 5 วิ ทะลุบล็อก เร็ว x1.4 ดาเมจ x1.5 ชนผนังหรือบล็อกดีดหาบล็อกใกล้สุด + BossDamage
	transform(c, 5.0, 1.4, 1.5)
	c.ball.piercing = true
	c.ball.makiBossBonus = floor(c.sk.BossDamage * 0.4 + 0.5)
	ult(c, 0.6)
	fx(c, "ring", c.ball.x, c.ball.z, { Radius = 8, Color = Color3.fromHex("A8746A") })
end
''','''	-- นักรบหอกร่างตื่น: ใบมีดหมุน 5 วิ ทะลุบล็อก เร็ว x1.4 พุ่งตรงใส่บอสทันที แล้วดีดไปมารอบตัวบอส (ดู stepBladeDance)
	-- ดาเมจบอสจากสกิล: 60% ตอนลง + โบนัสต่อครั้งที่เฉือน 16% ลดทีละ 0.6 เท่า (รวมไม่เกิน 40%) = BossDamage พอดี
	transform(c, 5.0, 1.4, 1.5)
	c.ball.piercing = true
	c.ball.makiBossBonus = floor(c.sk.BossDamage * 0.16 + 0.5)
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
''')
e('''local BLUE, FIRE, INK = Color3''','''local BURN = Color3.fromHex("A8746A") -- the Polearm Fighter's steel in R
local BLUE, FIRE, INK = Color3''')
# CheckeredBlade Q
e('''	fx(c, "water", c.x0, c.z0, { Radius = 5.5, Color = Color3.fromHex("3FA9F5") })
''','''	launch(c, "water", { Radius = 5.5, Color = Color3.fromHex("3FA9F5") })
''')
# SleepyThunder
e('''	c.ball.x, c.ball.z = ex, ez
	local spd = max(c.ball.speed, 24)
	c.ball.vx = (dx / dist) * spd * 0.35
	c.ball.vz = abs(spd * 0.94)
end
''','''	c.ball.x, c.ball.z = ex, ez -- where his cutscene leaves him; from here he goes on at the boss
	aimBallToward(c.ball, bx, bz, 1.0)
	launch(c, "thunderdash", { To = world(c, bx, bz), Width = 3, Color = Color3.fromHex("FFE45C") })
end
''')
e('''	-- E: พุ่งตรง 6 ครั้ง ห่างกัน 0.18 วิ ยาว 14 studs เล็งไปทางบล็อกหนาแน่นสุดในกรวย 60° ข้างหน้า
	local bx, bz = BOSS.X - c.e.arenaOrigin.X, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + 1.5
	for i = 1, 6 do
		later(c, (i - 1) * 0.18, function()
			local ball = c.ball
			if not ball or not ball.part or not ball.part.Parent then
				return
			end
''','''	-- E: พุ่งตรง 6 ครั้ง ห่างกัน 0.18 วิ ยาว 14 studs เล็งไปทางบล็อกหนาแน่นสุดในกรวย 60° ข้างหน้า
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
''')
e('''			local toBossX, toBossZ = bx - ax, bz - az
			local baseAngle = math.atan2(toBossZ, toBossX)
''','''			local toBossX, toBossZ = bx - ax, bz - az
			if toBossX ^ 2 + toBossZ ^ 2 < 9 * 9 then -- already there: cross in front of him, to and fro
				toBossX, toBossZ = i % 2 == 0 and 14 or -14, 5
			end
			local baseAngle = math.atan2(toBossZ, toBossX)
''')
e('''			fx(c, "thunderdash", ax, az, { To = world(c, ex, ez), Width = 2.6, Color = Color3.fromHex("FFD23A") })
''','''			fx(c, "thunderdash", ax, az, { To = world(c, ex, ez), Width = 2.6, Launch = true, Color = Color3.fromHex("FFD23A") })
''')
e('''	fx(c, "thunderdash", c.x0, c.z0, { To = world(c, c.x0, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z), Width = 4.5, Color = Color3.fromHex("F29A1F") })
''','''	launch(c, "thunderdash", { To = world(c, along(c, 1)), Width = 4.5, Color = Color3.fromHex("F29A1F") })
''')
# OrangeReaper E
e('''	-- E: บอลวาร์ปไปข้างหน้าตามทิศเดิม 3 ครั้ง ห่างกัน 0.25 วิ ครั้งละ 9 studs ทะลุบล็อกระหว่างทาง (ดาเมจ 3) ทิศไม่เปลี่ยน
	for i = 1, 3 do
		later(c, (i - 1) * 0.25, function()
''','''	-- E: บอลวาร์ปไปข้างหน้าตามทิศเดิม 3 ครั้ง ห่างกัน 0.25 วิ ครั้งละ 9 studs ทะลุบล็อกระหว่างทาง (ดาเมจ 3) ทิศไม่เปลี่ยน
	-- "ข้างหน้า" = ขึ้นหาบอสเสมอ และเริ่มตอนคัตซีนปล่อย (คัตซีนจบที่จุดเดิมของบอล) ครบแล้วค่อยพุ่งชนบอส
	local free: C = table.clone(c)
	free.cast = 0 -- play time only
	faceUp(c.ball)
	holdStrike(c, RELEASE + 3 * 0.25)
	for i = 1, 3 do
		later(free, RELEASE + (i - 1) * 0.25, function()
''')
e('''			fx(c, "tripleBlink", ax, az, { To = world(c, ex, ez), Color''','''			fx(c, "tripleBlink", ax, az, { To = world(c, ex, ez), Launch = true, Color''')
# AntiMagicBoy Q
e('''	fx(c, "antimagic", c.x0, c.z0, { Radius = 6, Color = Color3.fromHex("8E1B1B") })
''','''	launch(c, "antimagic", { Radius = 6, Color = Color3.fromHex("8E1B1B") })
''')
# WindProdigy
e('''	local ball = c.ball
	local mag = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local dx, dz = 0, -1
	if mag > 0.01 then
		dx, dz = ball.vx / mag, ball.vz / mag
	end
	local cx =''','''	local ball = c.ball
	faceUp(ball)
	holdStrike(c, 1.2) -- once round first, then the loop throws it at the boss
	local mag = sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local dx, dz = 0, -1
	if mag > 0.01 then
		dx, dz = ball.vx / mag, ball.vz / mag
	end
	local cx =''')
e('''	fx(c, "windarrow", c.x0, c.z0, { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("7FBF8A") })
''','''	launch(c, "windarrow", { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("7FBF8A") }) -- the ball rides behind it
''')
# mimic: a copy may set its own hold
e('''		HeroPowers.EndStrike(c.ball)
		c.ball.strikeHold = nil
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
''','''		HeroPowers.EndStrike(c.ball)
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
''')
e('''		-- a team raid has no scenes for Q and E, whoever casts them
		local ax''','''		-- a team raid has no scenes for Q and E, whoever casts them
		ball.strikeHold = nil -- the copy is here; it may set a hold of its own
		local ax''')
# strike
e('''		from = max(e.clock:Now(), ball.strikeHold or 0),
	}
''','''		from = max(e.clock:Now(), ball.strikeHold or 0),
	}
	local via = ball.strikeVia
	ball.strikeVia = nil
	if via and e.clock:Now() - via.at < 0.1 then -- set by this very cast, see flyVia
		ball.strike.via = via
	end
''')
e('''To = BOSS })
	end
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
''','''To = s.via and Vector3.new(e.arenaOrigin.X + s.via.x, BOSS.Y, e.arenaOrigin.Z + s.via.z) or BOSS })
	end
	local bx, bz = BOSS.X - e.arenaOrigin.X, BOSS.Z - e.arenaOrigin.Z
''')
e('''		local dx, dz = bx - ball.x, bz - ball.z
		local d = max(0.01, sqrt(dx * dx + dz * dz))
		ball.vx, ball.vz = dx / d * STRIKE_SPEED''','''		local via = s.via
		if via and (via.x - ball.x) ^ 2 + (via.z - ball.z) ^ 2 <= 1.5 ^ 2 then
			s.via = nil
			if via.arrive then
				via.arrive()
			end
			via = nil
		end
		local dx, dz = (via and via.x or bx) - ball.x, (via and via.z or bz) - ball.z
		local d = max(0.01, sqrt(dx * dx + dz * dz))
		ball.vx, ball.vz = dx / d * STRIKE_SPEED''')
# Step hooks
e('''		-- คลื่นน้ำ CheckeredBlade Q: บิดทิศบอล''','''		if ball.bladeDance then -- PolearmFighter R
			stepBladeDance(e, ball, ball.bladeDance, now)
		end
		-- คลื่นน้ำ CheckeredBlade Q: บิดทิศบอล''')
e('''			if now >= (ball.homingNext or 0) then
				ball.homingNext = now + (ball.homingInterval or 0.6)
				local nb = nearestBlock(e, ball.x, ball.z)
				local tx = nb and nb.x or (BOSS.X - e.arenaOrigin.X)
				local tz = nb and nb.z or (BOSS.Z - e.arenaOrigin.Z + 5)
''','''			if now >= (ball.homingNext or 0) and not ball.strike then -- the opening flight at the boss comes first
				ball.homingNext = now + (ball.homingInterval or 0.6)
				local tx, tz = nextTarget(e, ball.x, ball.z)
''')
# BlockHit
e('''	-- PolearmFighter R (RicochetBladeDance): ชนบล็อกแล้วดีดไปหาบล็อกใกล้สุดถัดไป (มีคูลดาวน์สั้นๆ กันวนติดมุม)
	if ball.transformBehavior == "RicochetBladeDance" and (ball.transformUntil or 0) > e.clock:Now() then
		local now = e.clock:Now()
		if now >= (ball._makiNextRedirect or 0) then
			ball._makiNextRedirect = now + 0.18
			local best, bestD = nil, math.huge
			for _, b in e.blocks do
				if not b.destroyed and b ~= block then
					local d = (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2
					if d < bestD then
						best, bestD = b, d
					end
				end
			end
			if best then
				aimBallToward(ball, best.x, best.z, 1.0)
			end
		end
	end
''','''	-- PolearmFighter R (RicochetBladeDance): ระหว่างเฉือนบอสแต่ละครั้ง บล็อกแรกที่ชนดีดไปบล็อกข้างบอส บล็อกถัดไปดีดกลับเข้าบอสเสมอ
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
''')
e('''	if (ball.transformBehavior == "SpinningSlash" or ball.transformBehavior == "RicochetBladeDance") and (ball.transformUntil or 0) > e.clock:Now() then
		local nb = nearestBlock(e, ball.x, ball.z)
		if nb then
			aimBallToward(ball, nb.x, nb.z, 1.0)
''','''	local bd = ball.bladeDance
	if bd then
		bd.out = false -- off the rail and straight back into the boss
		danceRing(e, ball, bd)
	elseif ball.transformBehavior == "SpinningSlash" and (ball.transformUntil or 0) > e.clock:Now() then
		local tx, tz = nextTarget(e, ball.x, ball.z)
		do
			aimBallToward(ball, tx, tz, 1.0)
''')
patch("src/Shared/HeroPowers.luau",H)

patch("src/Server/BreakoutEngine.luau",[
('''	ball.thunderVertical = nil
''','''	ball.thunderVertical = nil
	ball.bladeDance = nil
'''),
('''local PIERCE_BLOCK_COOLDOWN = 0.18
''','''local PIERCE_BLOCK_COOLDOWN = 0.18
local DANCE_HIT_COOLDOWN, DANCE_HIT_SHARE = 0.4, 0.3 -- PolearmFighter R comes back at the boss again and again: many small cuts
'''),
('''				local bossCd = jotaroStopBoss and 0.3 or BOSS_HIT_COOLDOWN
''','''				local dancing = ball.transformBehavior == "RicochetBladeDance"
				local bossCd = jotaroStopBoss and 0.3 or dancing and DANCE_HIT_COOLDOWN or BOSS_HIT_COOLDOWN
'''),
('''					if ball.transformBehavior == "RicochetBladeDance" and ball.makiBossBonus and ball.makiBossBonus > 0 then
						dmg += ball.makiBossBonus
						ball.makiBossBonus = math.floor(ball.makiBossBonus * 0.6)
					end
''','''					if dancing then
						dmg = dmg * DANCE_HIT_SHARE + (ball.makiBossBonus or 0)
						ball.makiBossBonus = math.floor((ball.makiBossBonus or 0) * 0.6)
					end
'''),
('''					self:AddEnergy(ball.lastHitBy, ball.isClone and 3 or 7)
					self:AddTeamGauge(ball.isClone and 1 or 4)
''','''					local small = ball.isClone or dancing
					self:AddEnergy(ball.lastHitBy, small and 3 or 7)
					self:AddTeamGauge(small and 1 or 4)
'''),
])
patch("src/Client/SkillPreview.luau",[('''	ball.transformBehavior, ball.transformUntil = nil, 0
''','''	ball.transformBehavior, ball.transformUntil, ball.bladeDance = nil, 0, nil
''')])
patch("src/Client/PowerFX.client.luau",[('''FX.Powers = kinds; -- the skill preview plays them directly
''','''-- A launch leaves the moment the match runs on, and the scene on this screen may close a frame or two later: it
-- waits for that instead of being taken for something that would stand in the picture (see HeroPowers, launch).
for kind, fn in table.clone(kinds) do
	kinds[kind] = function(at, color, d)
		if not (d and d.Launch and SkillShow.Active) then
			fn(at, color, d)
			return
		end
		task.spawn(function()
			local from = os.clock()
			while SkillShow.Active and os.clock() - from < 0.6 do task.wait() end
			if not SkillShow.Active then fn(at, color, d) end
		end)
	end
end

FX.Powers = kinds; -- the skill preview plays them directly
''')])
patch("src/Shared/Roster.luau",[
('Kanji = "三節棍", Cast = 1.6, Hit = 1.2, Color = "C8D0C0", Blurb = "ตีบอลให้พุ่งไปทางที่บล็อกเหลือมากที่สุด"','Kanji = "三節棍", Cast = 1.9, Hit = 1.2, Color = "C8D0C0", Blurb = "หวดบอลผ่านกลุ่มบล็อกที่หนาที่สุด แล้วพุ่งใส่บอส"'),
('Blurb = "ใบมีดหมุน ดีดหาบล็อกที่ใกล้ที่สุด"','Blurb = "ใบมีดหมุนพุ่งใส่บอส แล้วดีดเฉือนไปมารอบตัว"'),
])
print("patched")
