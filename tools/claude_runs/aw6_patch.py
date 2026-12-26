"""Awakening Wave 5: one-time patch of data, skills and the brittle rule (already applied - do not rerun).
File numbers run one ahead of the waves: aw5_* belongs to Wave 4, aw6_* to Wave 5."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def save(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])

a=F('Shared/Awakening.luau')
a.r('Awakening.WAVE = 4\n','Awakening.WAVE = 5\n')
a.r('''} :: { [string]: HeroSpec }
''','''	---------------------------------------------------------------- wave 5: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers
	OrangeReaper = {
		Wave = 5, Color = hex("2B49C8"), Core = hex("E5243F"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q กว้าง 5 → 6", 0.05, { WaveWidth = 6 }),
			ability("E วาร์ป +1 ครั้ง", "E วาร์ป 3 → 4 ครั้ง", { Blinks = 4 }),
			stat("ดาเมจ +11% · E ไกลขึ้น", "ดาเมจสกิลรวม +11% · E วาร์ปครั้งละ 9 → 10", 0.11, { BlinkStep = 10 }),
			ability("R กว้างขึ้น", "R กว้าง 9 → 11", { EclipseWidth = 11 }),
			stat("ดาเมจ +16% · Q แรงขึ้น", "ดาเมจสกิลรวม +16% · Q ดาเมจเส้น 3 → 4", 0.16, { WaveDmg = 4 }),
			awakened("จันทราคราสดับ", "หลัง R คลื่นเสี้ยวจันทร์เล็ก 2 ลูกแยกออกซ้ายขวาจากจุดที่ R จบ กว้าง 4 ดาเมจ 3", { TwinCrescents = 4 }),
		},
	},
	SnowMaiden = {
		Wave = 5, Color = hex("8FD8FF"), Core = hex("FFFFFF"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q เปราะนานขึ้น", "ดาเมจสกิลรวม +5% · Q บล็อกเปราะ 6 → 7 วิ", 0.05, { RingBrittle = 7 }),
			ability("Q วงกว้างขึ้น", "Q รัศมีวง 9 → 11", { RingRadius = 11 }),
			stat("ดาเมจ +10% · E เปราะนานขึ้น", "ดาเมจสกิลรวม +10% · E บล็อกเปราะ 6 → 7 วิ", 0.10, { WaveBrittle = 7 }),
			ability("E กว้างขึ้น", "E ความกว้าง 4 → 5", { WaveWidth = 5 }),
			stat("ดาเมจ +15% · R เปราะนานขึ้น", "ดาเมจสกิลรวม +15% · R บล็อกเปราะ 8 → 9 วิ", 0.15, { FieldBrittle = 9 }),
			awakened("ระบำศูนย์สัมบูรณ์", "บล็อกที่เปราะจากสกิลของเธอรับดาเมจ ×1.5 → ×1.75", { BrittleMult = 1.75 }),
		},
	},
	SpinningCaptain = {
		Wave = 5, Color = hex("AEBBCB"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · E นานขึ้น", "ดาเมจสกิลรวม +5% · E นาน 5 → 5.5 วิ", 0.05, { SpinTime = 5.5 }),
			ability("Q ดีดตัวนานขึ้น", "Q สายเคเบิลดีดตัวได้นานสุด 1.2 → 1.6 วิ", { HookTime = 1.6 }),
			stat("ดาเมจ +11% · E แรงขึ้น", "ดาเมจสกิลรวม +11% · E ดาเมจ ×1.4 → ×1.55", 0.11, { SpinMult = 1.55 }),
			ability("R ฟันบอสแรงขึ้น", "R ฟันบอสระหว่างหมุน 10% → 12% ต่อครั้ง", { BossSlice = 0.12 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R นาน 4.5 → 5 วิ", 0.16, { BarrageTime = 5 }),
			awakened("ใบมีดคู่หมุน", "ระหว่าง E และ R ใบมีดเงาหมุนรอบบอล เฉี่ยวบล็อกในรัศมี 4 ดาเมจ 1 ทุก 0.5 วิ", { TwinBlades = 4 }),
		},
	},
	WallBreaker = {
		Wave = 5, Color = hex("FFC93A"), Core = hex("FFF6DC"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { GiantTime = 5.5 }),
			ability("E รอยร้าว +1 ก้อน", "E รอยร้าวลามข้างละ 3 → 4 ก้อน", { CrackSpread = 4 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E นาน 6 → 7 วิ", 0.11, { HardenTime = 7 }),
			ability("R ยักษ์ +1 ก้าว", "R ยักษ์ก้าวตัวละ 4 → 5 ก้าว (ดาเมจบอสรวมเท่าเดิม)", { ColossusSteps = 5 }),
			stat("ดาเมจ +16% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · Q ขนาด ×1.35 → ×1.45", 0.16, { GiantSize = 1.45 }),
			awakened("เสียงคำรามทลายกำแพง", "R ยักษ์ตัวที่ 4 เดินตามมากลางถนน เหยียบช่องว่างที่ตัวอื่นข้าม (ดาเมจบอสรวมเท่าเดิม แบ่งเป็น 4 ตัว)", { FourthColossus = true }),
		},
	},
	SpikyAngler = {
		Wave = 5, Color = hex("5CC94A"), Core = hex("FFE27A"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 2 → 2.5 วิ", 0.05, { RockTime = 2.5 }),
			ability("E กรรไกรยาวขึ้น", "E เส้นตัดยาว 18 → 22", { ScissorsLength = 22 }),
			stat("ดาเมจ +10% · Q แรงขึ้น", "ดาเมจสกิลรวม +10% · Q ดาเมจ ×1.6 → ×1.75", 0.10, { RockMult = 1.75 }),
			ability("R กว้างขึ้น", "R แถบกว้าง 8 → 10", { PaperWidth = 10 }),
			stat("ดาเมจ +15% · R ระเบิดใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิด 14 → 16", 0.15, { PaperBlast = 16 }),
			awakened("เป่ายิ้งฉุบครบสามตา", "ใช้ Q, E และ R ครบทั้งสามท่าในแมตช์ (ไม่ต้องติดกัน) สกิลถัดไป \\"ชนะเกม\\" ดาเมจสกิล +25% แล้วเริ่มนับใหม่", { WinGame = 1.25 }),
		},
	},
	SilverAssassin = {
		Wave = 5, Color = hex("A77BFF"), Core = hex("EEF2FF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { ClawTime = 5.5 }),
			ability("Q กรงเล็บลามต่อ", "Q ฉีกบล็อกติดกันแล้วลามต่ออีก 1 ชั้น ดาเมจ 1", { ClawChain = 1 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 4.5 → 5 วิ", 0.10, { ReflexTime = 5 }),
			ability("R เลี้ยวถี่ขึ้น", "R เลี้ยวหาบล็อกทุก 0.35 → 0.28 วิ", { RushGap = 0.28 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 4 → 4.5 วิ", 0.15, { RushTime = 4.5 }),
			awakened("สายฟ้านักฆ่า", "ระหว่าง R ทุกครั้งที่บอลเลี้ยว สายฟ้าฟาดบล็อกที่เพิ่งผ่าน (ถ้าแตกแล้ว ฟาดก้อนที่ใกล้ที่สุดตรงนั้น) ดาเมจ 1", { AssassinBolt = 1 }),
		},
	},
	ShadowSovereign = {
		Wave = 5, Color = hex("6A35D9"), Core = hex("B79BFF"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 6 → 6.5 วิ", 0.05, { StepTime = 6.5 }),
			ability("E ทหารเงา +1 ตน", "E ทหารเงา 3 → 4 ตน", { Soldiers = 4 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E นาน 7 → 8 วิ", 0.11, { SoldierTime = 8 }),
			ability("R กองทัพเงา +2 ตน", "R กองทัพเงา 8 → 10 ตน (ดาเมจบอสรวมเท่าเดิม)", { Army = 10 }),
			stat("ดาเมจ +16% · Q เงาเพิ่ม", "ดาเมจสกิลรวม +16% · Q เงาสูงสุด 8 → 10 จุด", 0.16, { Shadows = 10 }),
			awakened("จอมราชันเงา", "ทหารเงาจาก E และ R เมื่อถึงบอสจะระเบิดเงา รัศมี 5 ดาเมจบล็อก 2", { ShadowBurst = 5 }),
		},
	},
	GoldenDancer = {
		Wave = 5, Color = hex("FFD23F"), Core = hex("FFFBE6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมี 7 → 8", 0.05, { DanceRadius = 8 }),
			ability("E ทีมเดินเร็วขึ้นอีก", "E ทั้งทีมเดินเร็วขึ้น 30% → 40%", { TeamSpeed = 1.4 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 8 → 9 วิ", 0.10, { SwiftTime = 9 }),
			ability("R เส้นแสงค้างนานขึ้น", "R เส้นแสงค้าง 1.5 → 2 วิ", { TrailHold = 2 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 5 → 5.5 วิ", 0.15, { LightTime = 5.5 }),
			awakened("ระบำแสงทอง", "เส้นแสงของ R เมื่อหมดเวลา สะท้อนเป็นเส้นที่สองตั้งฉาก ดาเมจ 2", { LightCross = 2 }),
		},
	},
} :: { [string]: HeroSpec }
''')

h=F('Shared/HeroPowers.luau')
# ---- Spinning Blade Captain
h.r('		untilT = untilT(c, 1.2), speed = max(','		untilT = untilT(c, aw(c).HookTime or 1.2), speed = max(')
h.r('''function cast.SpinningSlash(c)
''','''-- awakened: blades of shadow go round the ball for as long as this form lasts, see HeroPowers.Step
local function twinBlades(c: C, dur: number)
	local r = aw(c).TwinBlades
	if r then
		c.ball.twinBlades = { c = c, r = r, mode = c.ball.transformBehavior, nextTick = c.e.clock:Now() + 0.5 }
		launch(c, "awtwin", { Radius = r, Duration = dur, BallId = c.ball.id })
	end
end

function cast.SpinningSlash(c)
''')
h.r('''	transform(c, 5, 1.2, 1.4)
	c.ball.piercing = true
''','''	local dur = aw(c).SpinTime or 5
	transform(c, dur, 1.2, aw(c).SpinMult or 1.4)
	c.ball.piercing = true
	twinBlades(c, dur)
''')
h.r('''	transform(c, 4.5, 1.5, 1.7)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, 4.5)
''','''	local dur = aw(c).BarrageTime or 4.5
	transform(c, dur, 1.5, 1.7)
	c.ball.piercing = true
	twinBlades(c, dur)
	c.ball.homingUntil = untilT(c, dur)
''')
h.r('''			ult(c, 0.1)
		end)
''','''			ult(c, aw(c).BossSlice or 0.1)
		end)
''')
# ---- Roaring Wall Breaker
h.r('''	transform(c, 5, 0.9, 1.8)
	local b = c.ball
	b.radius = b.baseRadius * (c.sk.RadiusMult or 1.35)''','''	transform(c, aw(c).GiantTime or 5, 0.9, 1.8)
	local b = c.ball
	b.radius = b.baseRadius * (aw(c).GiantSize or c.sk.RadiusMult or 1.35)''')
h.r('	lasting(c, "hardening", 6)\n','	lasting(c, "hardening", aw(c).HardenTime or 6)\n')
i=h.t.index('	-- ร่างยักษ์ในกำแพง 3 ตัว'); j=h.t.index('------------------------------------------------------------------ Trial Hunters: SpikyAngler')
h.t=h.t[:i]+'''	-- ร่างยักษ์ในกำแพง 3 ตัว เดิน 3 แนว (กว้างแนวละ 10) ตัวละ 4 ก้าว รัศมีเหยียบ 7 ดาเมจ 4 แบ่ง BossDamage เท่ากันทุกก้าว
	-- more steps take the same time, and however many there are, the boss takes the same in all
	local lanes = { -16, 0, 16 }
	local steps, fourth = aw(c).ColossusSteps or 4, aw(c).FourthColossus
	local gap = 0.45 * 3 / (steps - 1)
	local startZ = GameConfig.PADDLE_Z - 12
	local endZ = BOSS.Z - c.e.arenaOrigin.Z + 6
	local blows, n = steps * (fourth and 4 or 3), 0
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
			ultPart(c, (n - 1) / blows, n / blows)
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

'''+h.t[j:]
# ---- Green Spiky Angler
h.r('''	transform(c, 2.0, 1.7, 1.6)
''','''	transform(c, aw(c).RockTime or 2, 1.7, aw(c).RockMult or 1.6)
''')
h.r('	local half = 9 * 0.7071 -- ยาวรวม ~18 studs\n','	local half = (aw(c).ScissorsLength or 18) / 2 * 0.7071 -- ยาวรวม ~18 studs\n')
h.r('''	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 5.5 })
	damageSegment(c, c.x0, c.z0, bx, bz, 4.0, 4)
	later(c, 0.24, function()
		fx(c, "nova", bx, bz, { Radius = 14 })
		sweep(c, 4, function(b)
			return (b.x - bx) ^ 2 + (b.z - bz) ^ 2 <= 14 * 14
''','''	local wide, r = aw(c).PaperWidth or 8, aw(c).PaperBlast or 14
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 5.5 * wide / 8 })
	damageSegment(c, c.x0, c.z0, bx, bz, wide / 2, 4)
	later(c, 0.24, function()
		fx(c, "nova", bx, bz, { Radius = r })
		sweep(c, 4, function(b)
			return (b.x - bx) ^ 2 + (b.z - bz) ^ 2 <= r * r
''')
# ---- Silver Hair Heir Assassin
h.r('''	transform(c, 5.0, 1.0, 1.1)
	lasting(c, "assassinclaw", 5.0)
''','''	local dur = aw(c).ClawTime or 5
	transform(c, dur, 1.0, 1.1)
	lasting(c, "assassinclaw", dur)
''')
h.r('''	transform(c, 4.5, 1.8, 1.1)
	lasting(c, "lightningReflex", 4.5)
''','''	local dur = aw(c).ReflexTime or 4.5
	transform(c, dur, 1.8, 1.1)
	lasting(c, "lightningReflex", dur)
''')
h.r('''	transform(c, 4.0, 2.0, 1.3)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, 4.0)
	c.ball.homingNext = c.e.clock:Now() + 0.08
	c.ball.homingInterval = 0.35
''','''	local dur = aw(c).RushTime or 4
	transform(c, dur, 2.0, 1.3)
	c.ball.piercing = true
	c.ball.homingUntil = untilT(c, dur)
	c.ball.homingNext = c.e.clock:Now() + 0.08
	c.ball.homingInterval = aw(c).RushGap or 0.35
	c.ball.homingBolt = aw(c).AssassinBolt and { c = c, mode = c.ball.transformBehavior } or nil
''')
h.r('''	-- กรงเล็บ SilverAssassin Q: ฉีกบล็อกข้างเคียง 4 ทิศ ดาเมจ 1 ต่อก้อน
''','''	if ball.homingBolt then
		ball.homingBolt.last = block -- SilverAssassin R: the one he has just passed
	end
	-- กรงเล็บ SilverAssassin Q: ฉีกบล็อกข้างเคียง 4 ทิศ ดาเมจ 1 ต่อก้อน (ปลุก A2: แต่ละก้อนที่โดนฉีกต่ออีก 1 ชั้น)
''')
i=h.t.index('		for _, b in e.blocks do\n			if not b.destroyed and b ~= block then\n				local dx, dz = abs(b.x - block.x)'); j=h.t.index('		e._clawSpread = false\n')
h.t=h.t[:i]+'''		local torn, edge = { [block] = true }, { block }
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
'''+h.t[j:]
h.r('''				local tx, tz = nextTarget(e, ball.x, ball.z)
				aimBallToward(ball, tx, tz, 1.0)
				if ball.homingFx then
''','''				local hb = ball.homingBolt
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
				local tx, tz = nextTarget(e, ball.x, ball.z)
				aimBallToward(ball, tx, tz, 1.0)
				if ball.homingFx then
''')
h.r('''		elseif ball.homingUntil then
			ball.homingUntil = nil
		end
''','''		elseif ball.homingUntil then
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
''')
# ---- Shadow Army Sovereign
h.r('	local s = lasting(c, "shadowstep", 6.0, {\n','	local s = lasting(c, "shadowstep", aw(c).StepTime or 6, {\n')
h.r('					if #s.shadows >= 8 then','					if #s.shadows >= (aw(s.c).Shadows or 8) then')
h.r('''	for i = -1, 1 do
		local sx = math.clamp(c.x0 + i * 8,''','''	local n, dur = aw(c).Soldiers or 3, aw(c).SoldierTime or 7
	for i = -(n - 1) / 2, (n - 1) / 2 do
		local sx = math.clamp(c.x0 + i * 8,''')
h.r('			untilT = now + 7.0, nextHit','			untilT = now + dur, nextHit')
h.r('''	for i = 1, 8 do
		local lx = -c.e.halfWidth + 5 + (i - 1) * ((c.e.halfWidth * 2 - 10) / 7)''','''	local n = aw(c).Army or 8
	for i = 1, n do
		local lx = -c.e.halfWidth + 5 + (i - 1) * ((c.e.halfWidth * 2 - 10) / (n - 1))''')
h.r('bossShare = 1 / 8, hit = {},','share = { (i - 1) / n, i / n }, hit = {},')
h.r('''	-- อัปเดตผู้ช่วยเดินเองในสนาม (ทหารเงา ShadowSovereign E/R)
''','''	-- อัปเดตผู้ช่วยเดินเองในสนาม (ทหารเงา ShadowSovereign E/R) ปลุก A6: ถึงบอสแล้วระเบิดเงา 1 ครั้งต่อตน
''')
h.r('''					else
						fx(w.c, "cut", w.x - 3, w.z + 2, { To = world(w.c, tx + 3, tz - 2), Width = 1.5 })
						boss(w.c, 12 * w.c.pow)
''','''					else
						fx(w.c, "cut", w.x - 3, w.z + 2, { To = world(w.c, tx + 3, tz - 2), Width = 1.5 })
						shadowBurst(w)
						boss(w.c, 12 * w.c.pow)
''')
h.r('''					ult(w.c, w.bossShare)
					table.remove(walkers, i)
''','''					table.remove(walkers, i)
					shadowBurst(w)
					ultPart(w.c, w.share[1], w.share[2])
''')
h.r('function HeroPowers.Step(e: any, now: number, dt: number)\n','''-- An awakened sovereign's soldier has reached the boss: his shadow goes up. Those of E fight on afterwards.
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
''')
# ---- Golden Sword Dancer
h.r('''	fx(c, "arc", x, z, { Radius = 7 })
''','''	local r = aw(c).DanceRadius or 7
	fx(c, "arc", x, z, { Radius = r })
''')
h.r('		if dx * dx + dz * dz > 7 * 7 then\n','		if dx * dx + dz * dz > r * r then\n')
h.r('{ Duration = 8.0, Mult = 1.3 }','{ Duration = aw(c).SwiftTime or 8, Mult = aw(c).TeamSpeed or 1.3 }')
h.r('''	transform(c, 5.0, 1.32, 1.3)
	lasting(c, "dancelight", 5.0, {
		ball = c.ball, lastX = c.ball.x, lastZ = c.ball.z,
	})
''','''	local dur = aw(c).LightTime or 5
	transform(c, dur, 1.32, 1.3)
	lasting(c, "dancelight", dur, {
		ball = c.ball, lastX = c.ball.x, lastZ = c.ball.z,
	})
	if aw(c).LightCross then
		lasting(c, "aftermath", dur + 2.5) -- the practice street waits for the last mirrored line
	end
''')
h.r('''					fx(s.c, "lighttrail", ax, az, { To = world(s.c, bx, bz), Hold = 1.5 })
					later(s.c, 1.5, function()
						damageSegment(s.c, ax, az, bx, bz, 2.0, 3)
					end)
''','''					local hold, cross = aw(s.c).TrailHold or 1.5, aw(s.c).LightCross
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
''')
h.r('''------------------------------------------------------------------ Wall Scouts: SpinningCaptain
''','''-- The same line as an awakening draws it: exactly `dmg`, on each block in the moment the head of it gets there.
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
''')
# ---- Orange Spike Soul Reaper
h.r('''{ To = world(c, bx, bz), Width = 5, Color = Color3.fromHex("56C8FF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.5, 3)
''','''{ To = world(c, bx, bz), Width = aw(c).WaveWidth or 5, Color = Color3.fromHex("56C8FF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, (aw(c).WaveWidth or 5) / 2, aw(c).WaveDmg or 3)
''')
h.r('''	holdStrike(c, RELEASE + 3 * 0.25)
	for i = 1, 3 do
''','''	local n, long = aw(c).Blinks or 3, aw(c).BlinkStep or 9
	holdStrike(c, RELEASE + n * 0.25)
	for i = 1, n do
''')
h.r('ax + dx * 9, ball.radius + 1)','ax + dx * long, ball.radius + 1)')
h.r('az + dz * 9, ball.radius + 2, 4)','az + dz * long, ball.radius + 2, 4)')
h.r('''{ To = world(c, bx, bz), Width = 9, Giant = true, Color = Color3.fromHex("1B2A6B") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 4.5, 99)
	ult(c)
''','''{ To = world(c, bx, bz), Width = aw(c).EclipseWidth or 9, Giant = true, Color = Color3.fromHex("1B2A6B") })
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
''')
# ---- Snow Dance Soul Maiden
h.r('''	local dur = untilT(c, 6)
	fx(c, "icering", c.x0, c.z0, { Radius = 9, Color''','''	local dur, r = untilT(c, aw(c).RingBrittle or 6), aw(c).RingRadius or 9
	fx(c, "icering", c.x0, c.z0, { Radius = r, Color''')
h.r('''(b.z - c.z0) ^ 2 <= 81 then
			b.brittleUntil = dur
''','''(b.z - c.z0) ^ 2 <= r * r then
			brittle(c, b, dur)
''')
h.r('''	local dur = untilT(c, 6)
	fx(c, "icewave", c.x0, c.z0, { To = world(c, bx, bz), Width = 4, Color = Color3.fromHex("C4ECFF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 2.0, 2, false, function(b)
		b.brittleUntil = dur
''','''	local dur, wide = untilT(c, aw(c).WaveBrittle or 6), aw(c).WaveWidth or 4
	fx(c, "icewave", c.x0, c.z0, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("C4ECFF") })
	stripBlocks(c, c.x0, c.z0, bx, bz, wide / 2, 2, false, function(b)
		brittle(c, b, dur)
''')
h.r('	local dur = untilT(c, 8)\n	fx(c, "icefield"','	local stay = aw(c).FieldBrittle or 8\n	local dur = untilT(c, stay)\n	fx(c, "icefield"')
h.r('''		b.brittleUntil = dur
		tint(b, Color3.fromHex("EEF9FF"))''','''		brittle(c, b, dur)
		tint(b, Color3.fromHex("EEF9FF"))''')
h.r('''		hit(c, b, wasBrittle and 99 or 3)
		if not c.e.running then
			break
		end
	end
	ult(c)
''','''		hit(c, b, wasBrittle and 99 or 3)
		if not c.e.running then
			break
		end
	end
	if aw(c).BrittleMult then -- awakened: it snows for as long as the ice holds
		launch(c, "awsnow", { Duration = stay, BallId = c.ball.id })
	end
	ult(c)
''')
h.r('''function cast.FrostRingDance(c)
''','''-- Until when a block takes more from everybody, and how much more: x1.5, or x1.75 once she has awakened. The rule itself
-- stands in BreakoutEngine:DamageBlock.
local function brittle(c: C, b: any, till: number)
	b.brittleUntil, b.brittleMult = till, aw(c).BrittleMult
end

function cast.FrostRingDance(c)
''')
h.r('รอยแตกลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน','รอยแตกลามซ้ายขวาในแถวเดียวกัน สูงสุดข้างละ 3 ก้อน (ปลุก A2: 4)')
h.r('for i = 1, min(3, #side) do','for i = 1, min(aw(hd.c).CrackSpread or 3, #side) do')
# ---- the third hand
h.r('''		return
	end
	cast[skill.Id](c)
end
''','''		return
	end
	fistGame(c)
	cast[skill.Id](c)
end
''')
h.r('''function HeroPowers.Land(e: any,''','''-- The awakened Green Spiky Angler plays one long game of fists: once Rock, Scissors and Paper have all been thrown in a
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

function HeroPowers.Land(e: any,''')
h.r('''		damage = 40 * (skill.Power or 1) * modsOf(e, player).SkillDmgMult,
''','''		damage = 40 * (skill.Power or 1) * modsOf(e, player).SkillDmgMult * (ball.strikeMult or 1),
''')
h.r('	ball.strikeVia, ball.strikeAfter = nil, nil\n','	ball.strikeVia, ball.strikeAfter, ball.strikeMult = nil, nil, nil\n')
h.r('ball.strike, ball.strikeVia, ball.strikeHold, ball.strikeAfter = nil, nil, nil, nil','ball.strike, ball.strikeVia, ball.strikeHold, ball.strikeAfter, ball.strikeMult = nil, nil, nil, nil, nil')

e=F('Server/BreakoutEngine.luau')
e.r('''		damage *= 1.5
	end
	damage = HeroPowers.MarkedHit''','''		damage *= block.brittleMult or 1.5
	end
	damage = HeroPowers.MarkedHit''')
e.r('	brittleUntil: number?,\n','	brittleUntil: number?,\n	brittleMult: number?, -- nil: x1.5. An awakened Snow Dance Soul Maiden: x1.75\n')
for f in (a,h,e): f.save()
