"""Awakening Wave 3: one-time patch of data, skills and engines (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def save(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])

a=F('Shared/Awakening.luau')
a.r('Awakening.WAVE = 2\n','Awakening.WAVE = 3\n')
a.r('''} :: { [string]: HeroSpec }
''','''	---------------------------------------------------------------- wave 3: Curse Wardens and Hero Academy
	BlindfoldMage = {
		Wave = 3, Color = hex("2E8BFF"), Core = hex("FF3347"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 3.4 → 3.9 วิ", 0.05, { VortexTime = 3.9 }),
			ability("Q บีบบอส +1 ครั้ง", "Q บอสถูกบีบ 5 → 6 ครั้ง", { VortexCrush = 6 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีผลัก 18 → 20", 0.11, { PushRadius = 20 }),
			ability("R ลบกว้างขึ้น", "R ความกว้างแนวลบ 10 → 12", { ErasureWidth = 12 }),
			stat("ดาเมจ +16% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · Q รัศมี 16 → 18", 0.16, { VortexRadius = 18 }),
			awakened("ไร้ขีดจำกัด", "ใช้ E ภายใน 6 วิหลัง Q พลังสีฟ้าจากหลุมกับสีแดงจากตัวเขาชนกันตรงกลาง ระเบิดรัศมี 12 ดาเมจ 4", { Limitless = 6, LimitlessRadius = 12, LimitlessDmg = 4 }),
		},
	},
	ShadowSummoner = {
		Wave = 3, Color = hex("7A4BD6"), Core = hex("1C1030"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมี 3.6 → 4.2", 0.05, { WolfRadius = 4.2 }),
			ability("Q หมาป่า +1 ก้าว", "Q หมาป่าก้าวตัวละ 5 → 6 ก้าว", { WolfSteps = 6 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมี 5 → 5.8", 0.10, { BirdRadius = 5.8 }),
			ability("R กงล้อ +2 รอบ", "R กงล้อ 8 → 10 รอบ (ดาเมจบอสรวมเท่าเดิม)", { WheelTurns = 10 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีรอบสุดท้าย +2", 0.15, { WheelLast = 2 }),
			awakened("อสูรเงาตัวที่สาม", "Q เรียกหมาป่าเงาเพิ่มเป็น 3 ตัว ตัวที่สามวิ่งผ่ากลางถนน", { ThirdBeast = true }),
		},
	},
	CurseTyrant = {
		Wave = 3, Color = hex("D3142C"), Core = hex("1A060C"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q ฟันไขว้ชุดที่สอง", "Q เพิ่มรอยฟันไขว้อีก 1 ชุดที่ 60% ของทางไปบอส", { SecondCross = 0.6 }),
			stat("ดาเมจ +11% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีระเบิด 15 → 17", 0.11, { ArrowBlast = 17 }),
			ability("R รอยฟันลงถนน +4", "R รอยฟันลงถนน 14 → 18 ครั้ง (ดาเมจบอสรวมเท่าเดิม)", { ShrineMarch = 18 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R ความกว้างรอยฟัน 1.2 → 1.5", 0.16, { ShrineWidth = 1.5 }),
			awakened("ศาลเจ้าต้องสาปเปิดเต็ม", "หลัง R จบ ฟันต่ออีก 6 ครั้งใส่บล็อกที่เหลือ ดาเมจ 2 ต่อครั้ง", { ShrineAfter = 6 }),
		},
	},
	PolearmFighter = {
		Wave = 3, Color = hex("C24A30"), Core = hex("F2E3D6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 2.5 → 3 วิ", 0.05, { StaffTime = 3 }),
			ability("Q แรงกระแทก", "Q บอลชนบล็อกแรกแล้วเกิดแรงกระแทกรัศมี 4 ดาเมจ 1", { StaffShock = 4 }),
			stat("ดาเมจ +10% · R นานขึ้น", "ดาเมจสกิลรวม +10% · R นาน 5 → 5.5 วิ", 0.10, { DanceTime = 5.5 }),
			ability("E ฟันเพิ่ม 1 แถว", "E ฟันแถวที่หนาแน่นรองลงมาอีก 1 แถว ดาเมจ 2", { SecondRow = 2 }),
			stat("ดาเมจ +15% · R แรงขึ้น", "ดาเมจสกิลรวม +15% · R ดาเมจ ×1.5 → ×1.65", 0.15, { DanceMult = 1.65 }),
			awakened("ร่างตื่นสามอาวุธ", "ระหว่าง R บอลเหวี่ยงไปถึงขอบถนน ทุกครั้งที่ดีดจากผนังมีใบมีดพุ่งหาบล็อกใกล้สุด ดาเมจ 2", { WallBlades = 2 }),
		},
	},
	BlastHothead = {
		Wave = 3, Color = hex("FF7A1C"), Core = hex("2A1D18"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q กว้าง 1.8 → 2.2", 0.05, { PierceWidth = 2.2 }),
			ability("Q ระเบิดเล็ก +2 จุด", "Q ระเบิดเล็กระหว่างทาง 4 → 6 จุด", { PierceBursts = 6 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมี 11 → 12.5", 0.10, { GrenadeRadius = 12.5 }),
			ability("E ระเบิด +1 จุด", "E ระเบิด 2 → 3 จุด (จุดที่สามอยู่กลางทาง)", { MidGrenade = 0.55 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิดใหญ่ 15 → 17", 0.15, { DiveRadius = 17 }),
			awakened("ระเบิดต่อเนื่อง", "บล็อกที่แตกด้วย Q/E/R ระเบิดต่อรัศมี 3 ดาเมจ 1 (ไม่ต่อลูกโซ่)", { ChainBurst = 3 }),
		},
	},
	FrostfireProdigy = {
		Wave = 3, Color = hex("63D2FF"), Core = hex("FF7A2A"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q แช่แข็ง +4 บล็อก", "Q แช่แข็ง 16 → 20 บล็อก", { IceBlocks = 20 }),
			stat("ดาเมจ +10% · E แรงขึ้น", "ดาเมจสกิลรวม +10% · E ดาเมจบล็อกแข็ง 5 → 6", 0.10, { HeatDmg = 6 }),
			ability("R แช่แข็งทั้งสนาม", "R แช่แข็ง 24 บล็อก → ทั้งสนาม", { FreezeAll = true }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิด 13 → 15", 0.15, { FlashRadius = 15 }),
			awakened("สองขั้วหลอมรวม", "บล็อกที่ E หรือ R จุดไฟ ระเบิดความเย็นต่อรัศมี 4 ดาเมจ 1 และแช่แข็งบล็อกข้างเคียง", { FrostBurst = 4 }),
		},
	},
	GoldenChampion = {
		Wave = 3, Color = hex("FFC21A"), Core = hex("FFF8DC"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q ลมกว้าง 6 → 7", 0.05, { GustWidth = 7 }),
			ability("E ระเบิดใหญ่ขึ้น", "E ระเบิดหลังฟันไขว้ รัศมี 8 → 10", { ChopBlast = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E เส้นฟันกว้าง 2.4 → 2.8", 0.11, { ChopWidth = 2.8 }),
			ability("R คลื่นกระแทกใหญ่ขึ้น", "R คลื่นกระแทกหลังหมัด รัศมี 14 → 17", { SmashRadius = 17 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R ลมกว้าง 12 → 14", 0.16, { SmashWidth = 14 }),
			awakened("รอยยิ้มสุดท้าย", "R ให้พลังงาน +15 กับทุกคนในทีม", { SmileEnergy = 15 }),
		},
	},
} :: { [string]: HeroSpec }
''')

h=F('Shared/HeroPowers.luau')
h.r('''-- one block hit by a skill. `chain` = false: a bomb broken by it goes off
''','''-- How far from its middle a block already feels something: small blasts reach it by its body, like `cut` does.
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
''')
h.r('''		c.e:DamageBlock(b, n, c.pl, chain ~= false)
	end
end
''','''		c.e:DamageBlock(b, n, c.pl, chain ~= false)
		if b.destroyed and c.e.running and aw(c).ChainBurst then
			chainBurst(c, b)
		end
	end
end
''')
h.r('''local function boss(c: C, amount: number)
	if c.e.running and amount > 0 then
		local st = c.e.playerStates and c.pl and c.e.playerStates[c.pl]
		local styleSkillMult = (st and st.style and st.style.SkillDmgMult) or 1.0
		local vulnMult = HeroPowers.GetBossVulnMult and HeroPowers.GetBossVulnMult(c.e) or 1.0
		c.e.callbacks.onBossDamaged(floor(amount * aw(c).SkillDmgMult * styleSkillMult * vulnMult * fusionMult(c.e) + 0.5), c.pl, BOSS + Vector3.new(0, 8, 0))
	end
end
''','''local function bossMult(c: C): number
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
''')
h.r('''-- Techniques are aimed at the boss; widen''','''-- One of many blows that share the skill's BossDamage: what lies between `from` and `to` (0 to 1) of it. What rounding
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
-- Techniques are aimed at the boss; widen''')
h.r('''	local stay: C = table.clone(c)
	stay.cast = 0 -- play time only
''','''	local stay = inPlay(c)
''')
# mage
h.r('''	local dur = 3.4
''','''	local dur, r = aw(c).VortexTime or 3.4, aw(c).VortexRadius or 16
''')
h.r('z = c.z, radius = 16, untilT','z = c.z, radius = r, untilT')
h.r('Radius = 16, Duration = dur })\n	for i = 1, 5 do','Radius = r, Duration = dur })\n	c.e.powers["awlimit" .. c.pl.UserId] = aw(c).Limitless and { x = c.x, z = c.z, at = c.e.clock:Now() } or nil\n	for i = 1, aw(c).VortexCrush or 5 do')
h.r('''function cast.CrimsonBurst(c)
	local thrown = {}
''','''-- Blue out of the vortex, red out of his hand: they meet halfway, and there is nothing left there.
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
''')
h.r('''		if d <= 18 then
			local push = 14 * (1 - d / 18 * 0.6)''','''		if d <= r then
			local push = 14 * (1 - d / r * 0.6)''')
h.r('''	boss(c, 140 * c.pow)
end
function cast.VioletErasure(c)
''','''	boss(c, 140 * c.pow)
	limitless(c)
end
function cast.VioletErasure(c)
	local wide = aw(c).ErasureWidth or 10
''')
h.r('(b.z - c.z0 - dz * k) ^ 2 <= 10 * 10','(b.z - c.z0 - dz * k) ^ 2 <= wide * wide')
# tyrant
i=h.t.index('function cast.InvisibleCrossCut(c)'); j=h.t.index('------------------------------------------------------------------ Black Flash: impact')
h.t=h.t[:i]+'''local function crossCut(c: C, k: number)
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

'''+h.t[j:]
# summoner
i=h.t.index('function cast.TwinShadowWolves(c)'); j=h.t.index('------------------------------------------------------------------ Green Spark Heir')
h.t=h.t[:i]+'''function cast.TwinShadowWolves(c)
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

'''+h.t[j:]
# champion
h.r('''	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 6 })
	rows(c, 2, 0.035)
''','''	local wide = aw(c).GustWidth or 6
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = wide });
	(c :: any).lane = LANE * wide / 6 -- a wider wind also reaches further to the sides
	rows(c, 2, 0.035)
''')
h.r('''	cut(c, x - 10, z + 8, x + 10, z - 8, 2.4, 4, "cut")
	cut(c, x + 10, z + 8, x - 10, z - 8, 2.4, 4, "cut")
	later(c, 0.14, function()
		boom(c, x, z, 8, 3)
''','''	local wide = aw(c).ChopWidth or 2.4
	cut(c, x - 10, z + 8, x + 10, z - 8, wide, 4, "cut")
	cut(c, x + 10, z + 8, x - 10, z - 8, wide, 4, "cut")
	later(c, 0.14, function()
		boom(c, x, z, aw(c).ChopBlast or 8, 3)
''')
h.r('''	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 12 })
	rows(c, 4, 0.05)
	later(c, 0.22, function()
		fx(c, "breaker", x, z, { Radius = 15 })
		fx(c, "nova", x, z, { Radius = 26 })
		circle(c, x, z, 14, 5)
		ult(c)
	end)
''','''	local wide, r = aw(c).SmashWidth or 12, aw(c).SmashRadius or 14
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
''')
# hothead
h.r('''	cut(c, c.x0, c.z0, x, z, 1.8, 3, "beam")
	for i = 1, 4 do
		later(c, i * 0.06, function()
			local px, pz = along(c, i / 4)
''','''	cut(c, c.x0, c.z0, x, z, aw(c).PierceWidth or 1.8, 3, "beam")
	local n = aw(c).PierceBursts or 4
	for i = 1, n do
		later(c, i * 0.24 / n, function()
			local px, pz = along(c, i / n)
''')
h.r('''	for i, k in { 0.2, 0.9 } do
		later(c, (i - 1) * 0.22, function()
			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = 12 })
			circle(c, x, z, 11, 2)
''','''	local r, mid = aw(c).GrenadeRadius or 11, aw(c).MidGrenade
	local spots = mid and { 0.2, mid, 0.9 } or { 0.2, 0.9 }
	for i, k in spots do
		later(c, (i - 1) * 0.22 / (#spots - 1), function()
			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = r + 1 })
			circle(c, x, z, r, 2)
''')
h.r('''		fx(c, "nova", x, z, { Radius = 26 })
		circle(c, x, z, 15, 4)
''','''		local r = aw(c).DiveRadius or 15
		fx(c, "nova", x, z, { Radius = r + 11 })
		circle(c, x, z, r, 4)
''')
# frostfire
h.r('''function cast.SkywardIceSpikes(c)
''','''-- Both poles at once: every block that was lit bursts into cold. Whoever stands next to one freezes and is hurt, once.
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
''')
h.r('some(c, 16)','some(c, aw(c).IceBlocks or 16)')
h.r('''		fx(c, "nova", x, z, { Radius = 16 })
		for _, b in live(c) do
			if b.frozen then
				fx(c, "flame", b.x, b.z)
				hurt(c, b, 5)
			end
		end
		boss(c, 90 * c.pow)
''','''		fx(c, "nova", x, z, { Radius = 16 })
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
''')
h.r('''	for _, b in some(c, 24) do
		freeze(c, b)
	end
''','''	for _, b in aw(c).FreezeAll and live(c) or some(c, 24) do
		freeze(c, b)
	end
	local lit, seen = {}, {}
''')
h.r('''			circle(c, x, z, 6, 3)
			ult(c, 0.12)
''','''			for _, b in live(c) do
				if not seen[b] and inLane(c, b) and (b.x - x) ^ 2 + (b.z - z) ^ 2 <= 6 * 6 then
					seen[b] = true
					table.insert(lit, b)
				end
			end
			circle(c, x, z, 6, 3)
			ult(c, 0.12)
''')
h.r('''		fx(c, "nova", x, z, { Radius = 24 })
		circle(c, x, z, 13, 4)
		ult(c, 0.52)
''','''		local r = aw(c).FlashRadius or 13
		fx(c, "nova", x, z, { Radius = r + 11 })
		circle(c, x, z, r, 4)
		ult(c, 0.52)
		frostBurst(c, lit)
''')
# polearm
h.r('''local function densestRowZ(e: any): number?
''','''-- `but`: ไม่นับแถวนี้ (ใช้หาแถวรองลงมา)
local function densestRowZ(e: any, but: number?): number?
''')
h.r('''		if not b.destroyed then
			local k = floor(b.z / 3.5 + 0.5)
''','''		if not b.destroyed and not (but and abs(b.z - but) <= 2.6) then
			local k = floor(b.z / 3.5 + 0.5)
''')
h.r('''	transform(c, 2.5, 1.3, 1.0)
''','''	transform(c, aw(c).StaffTime or 2.5, 1.3, 1.0)
	c.ball.awShock = aw(c).StaffShock and c or nil -- see staffShock
''')
h.r('''	local hw = c.e.halfWidth
	fx(c, "cut", -hw, rowZ :: number, { To = world(c, hw, rowZ :: number), Width = 3.2, Color = Color3.fromHex("E6E6EA") })
	sweep(c, 3, function(b)
		return abs(b.z - (rowZ :: number)) <= 2.6
	end)
''','''	local second = aw(c).SecondRow and densestRowZ(c.e, rowZ) or nil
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
''')
h.r('''	transform(c, 5.0, 1.4, 1.5)
	c.ball.piercing = true
	c.ball.polearm''','''	transform(c, aw(c).DanceTime or 5, 1.4, aw(c).DanceMult or 1.5)
	c.ball.piercing = true
	c.ball.polearm''')
h.r('''	bd.tz = best and best.z or bz + HALF.Z + rng:NextNumber(1, 7)
''','''	bd.tz = best and best.z or bz + HALF.Z + rng:NextNumber(1, 7)
	if not best and aw(bd.c).WallBlades then -- awakened, the open swing goes all the way to the rail, see WallBounce
		bd.tx, bd.untilT = bd.side * (e.halfWidth + 3), bd.untilT + 0.7
	end
''')
h.r('''------------------------------------------------------------------ engine hooks
''','''-- the first block the staff's ball breaks: the blow goes on into those around it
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
''')
h.r('''					e:DamageBlock(b, 99, s.player, false)
					if not e.running then
						return true
					end
''','''					e:DamageBlock(b, 99, s.player, false)
					if e.running then
						staffShock(e, ball, b)
					end
					if not e.running then
						return true
					end
''')
h.r('''function HeroPowers.BlockHit(e: any, ball: any, block: any)
''','''function HeroPowers.BlockHit(e: any, ball: any, block: any)
	staffShock(e, ball, block)
	if not e.running then
		return
	end
''')
h.r('''		bd.out = false -- off the rail and straight back into the boss
		danceRing(e, ball, bd)
''','''		bd.out = false -- off the rail and straight back into the boss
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
''')
e=F('Server/BreakoutEngine.luau')
e.r('	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh = nil, nil, nil, nil\n','	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh, ball.awShock = nil, nil, nil, nil, nil\n')
p=F('Client/SkillPreview.luau')
p.r('	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh = nil, nil, nil, nil\n','	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh, ball.awShock = nil, nil, nil, nil, nil\n')
p.r('''			ball.vx = -math.sign(ball.x) * math.abs(ball.vx)
''','''			ball.vx = -math.sign(ball.x) * math.abs(ball.vx)
			if ball.bladeDance then
				HeroPowers.WallBounce(self, ball)
			end
''')
for f in (a,h,e,p): f.save()
