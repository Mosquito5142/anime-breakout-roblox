"""Awakening Wave 2: one-time patch of data, skills and engines (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def w(s): return s
    def save(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])

a=F('Shared/Awakening.luau')
a.r('Awakening.WAVE = 1\n','Awakening.WAVE = 2\n')
a.r('''} :: { [string]: HeroSpec }
''','''	---------------------------------------------------------------- wave 2: Sea Rovers and Leaf Village
	RubberCaptain = {
		Wave = 2, Color = hex("FFD765"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q/E นานขึ้น", "ดาเมจสกิลรวม +5% · ร่างของ Q และ E นานขึ้น 0.5 วิ", 0.05, { FormTime = 0.5 }),
			ability("Q ต่อย +2 ครั้ง", "Q ต่อยต่อเนื่อง 9 → 11 ครั้ง", { PunchHits = 11 }),
			stat("ดาเมจ +11% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +11% · E ขนาด ×2.4 → ×2.55", 0.11, { GiantSize = 2.55 }),
			ability("E คลื่นกระแทก +30%", "คลื่นกระแทกของร่างยักษ์กว้างขึ้น 30% และผลักบล็อกที่เหลือกระเด็นออก", { GiantShock = 1.3 }),
			stat("ดาเมจ +16% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · R รัศมี 20 → 23", 0.16, { SkyRadius = 23 }),
			awakened("ร่างหัวเราะตื่น", "หลัง R บอลคงร่างยักษ์ต่ออีก 3 วิ ทุกครั้งที่ชนบล็อกมีคลื่นกระแทกรัศมี 6", { LaughTime = 3, LaughShock = 6 }),
		},
	},
	TriplePirate = {
		Wave = 2, Color = hex("A6F5B8"), Core = hex("F1FFF4"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { SlashTime = 5.5 }),
			ability("Q ทะลุ +3 ครั้ง", "Q ทะลุได้ 9 → 12 ครั้ง", { SlashHits = 12 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีหมุน 6 → 7", 0.11, { CycloneRadius = 7 }),
			ability("R ร่างแยกดาบ +2 ลูก", "R ร่างแยกดาบ 6 → 8 ลูก", { BladeClones = 8 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R ร่างแยกอยู่ 4.5 → 5 วิ", 0.16, { BladeTime = 5 }),
			awakened("เก้าดาบตื่น", "หลัง R จบ ดาบเงา 3 เล่มฟันลงใส่กลุ่มบล็อกที่หนาที่สุด ดาเมจ 3 ต่อเล่ม", { ShadowBlades = 3 }),
		},
	},
	SpottedSurgeon = { -- Q and E only help the team: his damage is R
		Wave = 2, Color = hex("B9A6F0"), Core = hex("5FE0A8"), Style = "spirit",
		Levels = {
			stat("ดาเมจ R +6% · Q กันสตั้นนานขึ้น", "ดาเมจสกิลรวม +6% · Q กันสตั้นทั้งทีม 2 → 2.5 วิ", 0.06, { CleanseTime = 2.5 }),
			ability("Q เร็วขึ้น คืนพลังงานเพิ่ม", "Q บอลที่สลับเร็ว ×1.25 → ×1.35 · คืนพลังงาน 10 → 14", { SwapSpeed = 1.35, SwapEnergy = 14 }),
			stat("ดาเมจ R +12% · E นานขึ้น", "ดาเมจสกิลรวม +12% · โดม E 8.5 → 9.5 วิ", 0.12, { DomeTime = 9.5 }),
			ability("E เด้ง +1 ครั้ง · ฮีลไวขึ้น", "บอลในโดม E เด้งกลับ 4 → 5 ครั้ง · เกจฮีลเพิ่มไวขึ้น 15%", { DomeBounces = 5, HealGain = 1.15 }),
			stat("ดาเมจ R +18% · ฮีลถี่ขึ้น", "ดาเมจสกิลรวม +18% · พักฮีลหัวใจ 35 → 28 วิ", 0.18, { HealCooldown = 28 }),
			awakened("ห้องผ่าตัดไร้พ่าย", "เมื่อ E ฮีลหัวใจ +1 ทั้งทีมได้พลังงาน +20 และกันสตั้น 3 วิ", { HealEnergy = 20, HealImmune = 3 }),
		},
	},
	CrimsonCaptain = {
		Wave = 2, Color = hex("C4202A"), Core = hex("FFE3DC"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { PressureTime = 5.5 }),
			ability("E คลื่นดาบเส้นที่ 3", "E เพิ่มคลื่นดาบเส้นกลาง ดาเมจ 2", { CenterWave = 2 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E คลื่นกว้าง 3 → 3.5", 0.11, { WaveWidth = 3.5 }),
			ability("R โบนัสบอสแรงขึ้น", "R โบนัสเมื่อแนวฟันผ่านบอส ×1.2 → ×1.35", { LineBonus = 1.35 }),
			stat("ดาเมจ +16% · Q นานขึ้น", "ดาเมจสกิลรวม +16% · Q นาน 5.5 → 6.5 วิ", 0.16, { PressureTime = 6.5 }),
			awakened("แรงกดดันราชัน", "ระหว่าง Q บอสรับดาเมจจากทุกคน +10%", { PressureVuln = 0.1 }),
		},
	},
	CrimsonAvenger = {
		Wave = 2, Color = hex("D8202E"), Core = hex("1C0A14"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q สายฟ้า +2 บล็อก", "Q สายฟ้าลูกโซ่ 10 → 12 บล็อก", { ChainBlocks = 12 }),
			stat("ดาเมจ +11% · E เผานานขึ้น", "ดาเมจสกิลรวม +11% · E เผา 6 → 7 รอบ", 0.11, { BurnTicks = 7 }),
			ability("E เผา +2 บล็อก", "E เผาบล็อก 9 → 11 บล็อก", { BurnBlocks = 11 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R กว้าง 4.4 → 5.2", 0.16, { ArrowWidth = 5.2 }),
			awakened("เนตรเพลิงดำ", "บล็อกที่โดน Q หรือ E รับดาเมจจากทุกแหล่ง +20% นาน 3 วิ", { BlackEye = 3, BlackEyeMult = 1.2 }),
		},
	},
	FoxRascal = {
		Wave = 2, Color = hex("FF9A1F"), Core = hex("FFE9A8"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q ร่างแยกอยู่ 7 → 7.5 วิ", 0.05, { CloneTime = 7.5 }),
			ability("Q ร่างแยก +2 ลูก", "Q ร่างแยก 8 → 10 ลูก", { Clones = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีวงนอก 13 → 15", 0.11, { SpiralWiden = 2 }),
			ability("R ระเบิดใหญ่ขึ้น", "R ระเบิดที่บอส รัศมี 14 → 17", { FoxBlast = 17 }),
			stat("ดาเมจ +16% · Q นานขึ้น", "ดาเมจสกิลรวม +16% · Q ร่างแยกอยู่ 7.5 → 8.5 วิ", 0.16, { CloneTime = 8.5 }),
			awakened("จิ้งจอกเก้าหางจำแลง", "ร่างแยกของ Q ที่หมดเวลาจะพุ่งชนบอส ตัวละ 8 ดาเมจ", { CloneRush = 8 }),
		},
	},
	CrimsonMoon = {
		Wave = 2, Color = hex("D92B3A"), Core = hex("FFD9C9"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("E มังกรไม้ +2 ท่อน", "E มังกรไม้ 8 → 10 ท่อน", { SerpentParts = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมี 4.6 → 5.4", 0.11, { SerpentRadius = 5.4 }),
			ability("R อุกกาบาตแยกสอง", "R อุกกาบาตลูกที่สองแยกเป็น 2 ลูก ลงขนาบบอส (ดาเมจบอสรวมเท่าเดิม)", { SplitMeteor = 9 }),
			stat("ดาเมจ +16% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · R รัศมี 14 → 16", 0.16, { MeteorRadius = 16 }),
			awakened("จันทราสีเลือด", "หลัง R อุกกาบาตเล็ก 3 ลูกตกใส่กลุ่มบล็อกที่เหลือ รัศมี 6 ดาเมจ 3", { MiniMeteors = 3 }),
		},
	},
} :: { [string]: HeroSpec }
''')

h=F('Shared/HeroPowers.luau')
# the cluster finder moves up to where every skill can see it
i=h.t.index('-- หาจุดศูนย์กลางของกลุ่มบล็อกที่หนาแน่นที่สุดในรัศมี r (PolearmFighter Q)'); j=h.t.index('-- หาค่า z ของแถวที่มีบล็อกเหลือมากที่สุด (PolearmFighter E)')
dense=h.t[i:j]; h.t=h.t[:i]+h.t[j:]
h.r('local cast: { [string]: (C) -> () } = {}\n',dense.replace('(PolearmFighter Q)','(PolearmFighter Q, TriplePirate and CrimsonMoon A6)').rstrip('\n')+'''

-- What an awakened R leaves for afterwards: `n` blows out of the air, each on a thick cluster of what still stands,
-- `first` seconds after the match runs on. `spread`: each on a cluster of its own, as long as there are any.
local function aftermath(c: C, kind: string, n: number, first: number, gap: number, fall: number, r: number, dmg: number, spread: boolean?)
	local stay: C = table.clone(c)
	stay.cast = 0 -- play time only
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
''')
h.r('''local function swarm(c: C, n: number, dur: number, spread: number)
''','''local function swarm(c: C, n: number, dur: number, spread: number, rush: boolean?)
''')
h.r('''			b.curl = true -- bends towards the boss, see Step
''','''			b.curl = true -- bends towards the boss, see Step
			b.awRush = rush and c or nil -- see HeroPowers.CloneExpired
''')
h.r('''------------------------------------------------------------------ TriplePirate: three swords, then nine
''','''-- the avenger's black fire: whatever it has touched is hurt more by everybody, see HeroPowers.MarkedHit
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
''')
h.r('''	transform(c, 5, 1.75, 1.2)
	c.ball.transformHitsLeft, c.ball.piercing = 9, true
''','''	transform(c, aw(c).SlashTime or 5, 1.75, 1.2)
	c.ball.transformHitsLeft, c.ball.piercing = aw(c).SlashHits or 9, true
''')
h.r('	c.ball.transformRadius = 6\n','	c.ball.transformRadius = aw(c).CycloneRadius or 6\n')
h.r('''		swarm(c, 6, 4.5, 2)
''','''		local time = aw(c).BladeTime or 4.5
		swarm(c, aw(c).BladeClones or 6, time, 2)
		if aw(c).ShadowBlades then -- once the last clone is gone
			aftermath(c, "awblade", aw(c).ShadowBlades, time + 0.1, 0.22, 0.26, 6, 3)
		end
''')
h.r('''	transform(c, 4.5, 1.4, 1.5)
	c.ball.transformHitsLeft = 9
end
function cast.InflatedGiantForm(c)
	transform(c, 5, 0.9, 2)
	local b = c.ball
	b.transformRadius = 11
	b.radius = b.baseRadius * c.sk.RadiusMult
''','''	transform(c, 4.5 + (aw(c).FormTime or 0), 1.4, 1.5)
	c.ball.transformHitsLeft = aw(c).PunchHits or 9
end
local function giant(c: C, time: number, shock: number, size: number)
	transform(c, time, 0.9, 2)
	local b = c.ball
	b.transformRadius = shock
	b.radius = b.baseRadius * size
''')
h.r('''	c.e:TriggerBalloonShockwave(b)
end
function cast.SkyfallGiantFist(c)
	-- the fist lands on the boss; only what stands under the shockwave goes with it
	if sweep(c, 3, function(b)
		return (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 <= 20 * 20
	end) then
''','''end
function cast.InflatedGiantForm(c)
	giant(c, 5 + (aw(c).FormTime or 0), 11 * (aw(c).GiantShock or 1), aw(c).GiantSize or c.sk.RadiusMult)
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
			giant(g, aw(c).LaughTime, aw(c).LaughShock, aw(c).GiantSize)
			c.ball.awLaugh = true -- a wave for each block, not for kerbs and the boss
			c.ball.z = max(c.ball.z, BOSS.Z - c.e.arenaOrigin.Z + HALF.Z + c.ball.radius + 0.1)
			fx(g, "awlaugh", c.ball.x, c.ball.z, { Radius = 8 })
		end
	end
	if sweep(c, 3, function(b)
		return (b.x - c.x) ^ 2 + (b.z - c.z) ^ 2 <= r * r
	end) then
''')
h.r('''	swarm(c, 8, 7, 2.2)
''','''	swarm(c, aw(c).Clones or 8, aw(c).CloneTime or 7, 2.2, aw(c).CloneRush ~= nil)
''')
h.r('''			fx(c, "ring", x, z, { Radius = 3 + i * 2 })
			circle(c, x, z, 3 + i * 2, 2)
''','''			local r = 3 + i * 2 + (aw(c).SpiralWiden or 0) * i / 5
			fx(c, "ring", x, z, { Radius = r })
			circle(c, x, z, r, 2)
''')
h.r('''		fx(c, "nova", x, z, { Radius = 22 })
		circle(c, x, z, 14, 4)
''','''		local r = aw(c).FoxBlast or 14
		fx(c, "nova", x, z, { Radius = 8 + r })
		circle(c, x, z, r, 4)
''')
h.r('''local function chain(c: C, n: number, dmg: number, gap: number, kind: string)
''','''local function chain(c: C, n: number, dmg: number, gap: number, kind: string, struck: ((any) -> ())?)
''')
h.r('''			x, z = b.x, b.z
			hurt(c, b, dmg)
''','''			x, z = b.x, b.z
			hurt(c, b, dmg)
			if struck then
				struck(b)
			end
''')
h.r('''	chain(c, 10, 4, 0.06, "bolt")
''','''	local n = aw(c).ChainBlocks or 10
	chain(c, n, 4, 0.6 / n, "bolt", function(b) -- more blocks in the same time
		blackEye(c, { b })
	end)
''')
h.r('''	local set = some(c, 9)
	for _, b in set do
		tint(b, c.color)
	end
	for i = 0, 5 do
''','''	local set = some(c, aw(c).BurnBlocks or 9)
	for _, b in set do
		tint(b, c.color)
	end
	for i = 0, (aw(c).BurnTicks or 6) - 1 do
''')
h.r('''			boss(c, 16 * c.pow)
''','''			blackEye(c, set)
			boss(c, 16 * c.pow)
''')
h.r('''	cut(c, c.x0, c.z0, x, z, 4.4, 5, "beam")
''','''	cut(c, c.x0, c.z0, x, z, aw(c).ArrowWidth or 4.4, 5, "beam")
''')
h.r('''	local lx, lz = c.x0, c.z0
	for i = 1, 8 do
		later(c, (i - 1) * 0.1, function()
			local x, z = along(c, i / 8)
			x = math.clamp(x + math.sin(i * 1.6) * 6 * (1 - i / 9), -c.e.halfWidth + 3, c.e.halfWidth - 3)
''','''	local lx, lz = c.x0, c.z0
	local n = aw(c).SerpentParts or 8
	for i = 1, n do
		later(c, (i - 1) * 0.7 / (n - 1), function() -- a longer one is no slower
			local x, z = along(c, i / n)
			x = math.clamp(x + math.sin(i * 1.6) * 6 * (1 - i / (n + 1)), -c.e.halfWidth + 3, c.e.halfWidth - 3)
''')
h.r('			circle(c, x, z, 4.6, 3)\n','			circle(c, x, z, aw(c).SerpentRadius or 4.6, 3)\n')
h.r('''			local x, z = along(c, k)
			fx(c, "nova", x, z, { Radius = i == 1 and 18 or 28 })
			fx(c, "breaker", x, z, { Radius = 13 })
			circle(c, x, z, 14, 4)
			ult(c, i == 1 and 0.4 or 0.6)
		end)
	end
''','''			local x, z = along(c, k)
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
''')
# captain
h.r('''	c.e.powers._conquerorUntil = max(c.e.powers._conquerorUntil or 0, untilT(c, 5.0))
''','''	local time = aw(c).PressureTime or 5
	c.e.powers._conquerorUntil = max(c.e.powers._conquerorUntil or 0, untilT(c, time))
	if aw(c).PressureVuln then -- and the boss himself bends, see HeroPowers.BossTakes
		c.e.powers._pressureVuln, c.e.powers._pressureVulnUntil = aw(c).PressureVuln, untilT(c, time)
		launch(c, "awpressure", { Duration = time, BallId = c.ball.id })
	end
''')
h.r('''	local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
	for _, side in { -1, 1 } do
''','''	local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
	local wide = aw(c).WaveWidth or 3
	if aw(c).CenterWave then
		damageSegment(c, ax, az, bx, bz, wide / 2, aw(c).CenterWave)
		fx(c, "cut", ax, az, { To = world(c, bx, bz), Width = 2.6 * wide / 3, Color = Color3.fromHex("F1EEE6") })
	end
	for _, side in { -1, 1 } do
''')
h.r('''			damageSegment(c, px, pz, nx, nz, 1.5, 3)
			fx(c, "cut", px, pz, { To = world(c, nx, nz), Width = 2.6, Color = Color3.fromHex("F1EEE6") })
''','''			damageSegment(c, px, pz, nx, nz, wide / 2, 3)
			fx(c, "cut", px, pz, { To = world(c, nx, nz), Width = 2.6 * wide / 3, Color = Color3.fromHex("F1EEE6") })
''')
h.r('(5 + HALF.X + 4) ^ 2 and 1.2 or 1.0','(5 + HALF.X + 4) ^ 2 and (aw(c).LineBonus or 1.2) or 1.0')
# surgeon
h.r('''		heal.nextHealAt = now + 35.0
		e:HealHeart(1)
		emitHealGauge(e, heal)
''','''		heal.nextHealAt = now + (heal.cooldown or 35)
		e:HealHeart(1)
		emitHealGauge(e, heal)
		local c = heal.blessing -- an awakened surgeon's heart comes with more, for everybody
		if c and e.playerStates then
			for _, pState in e.playerStates do
				pState.energy = min(GameConfig.ENERGY_MAX, pState.energy + aw(c).HealEnergy)
				pState.cleanseImmuneUntil = max(pState.cleanseImmuneUntil or 0, now + aw(c).HealImmune)
				fx(c, "awheal", pState.x or 0, GameConfig.PADDLE_Z, { Radius = 5, Time = aw(c).HealImmune })
			end
		end
''')
h.r('''	local gain = inDome and math.floor(amount * 1.6 + 0.5) or amount
''','''	local gain = (inDome and math.floor(amount * 1.6 + 0.5) or amount) * (heal.gain or 1)
''')
h.r('''	local now = c.e.clock:Now()
	local lav = Color3.fromHex("B9A6F0")
''','''	local now = c.e.clock:Now()
	local immune, refund, speed = aw(c).CleanseTime or 2, aw(c).SwapEnergy or 10, aw(c).SwapSpeed or 1.25
	local lav = Color3.fromHex("B9A6F0")
''')
h.r('pState.cleanseImmuneUntil = math.max(pState.cleanseImmuneUntil or 0, now + 2.0)','pState.cleanseImmuneUntil = math.max(pState.cleanseImmuneUntil or 0, now + immune)')
h.r('				c.e:AddEnergy(player, 10)\n','				c.e:AddEnergy(player, refund)\n')
h.r('			c.e:AddEnergy(rescueBall.owner, 10)\n','			c.e:AddEnergy(rescueBall.owner, refund)\n')
h.r('''		rescueBall.swapBoostUntil = now + 1.5
''','''		rescueBall.swapBoostUntil, rescueBall.swapBoost = now + 1.5, speed
''')
h.r('aimBallToward(rescueBall, bx, bz, 1.25)','aimBallToward(rescueBall, bx, bz, speed)')
h.r('''	lasting(c, "piercezone", 8.5, { x = rx, z = rz, r = rad, c = c, pinball = true })
''','''	local time = aw(c).DomeTime or 8.5
	lasting(c, "piercezone", time, { x = rx, z = rz, r = rad, c = c, pinball = true, bounces = aw(c).DomeBounces })
''')
h.r('''	HeroPowers.AddHealCharge(c.e, 12, false)
''','''	local heal = c.e.powers._surgeonHeal -- one gauge for the team: the best surgeon on it counts
	heal.gain = max(heal.gain or 1, aw(c).HealGain or 1)
	heal.cooldown = min(heal.cooldown or 35, aw(c).HealCooldown or 35)
	heal.blessing = aw(c).HealEnergy and c or heal.blessing
	HeroPowers.AddHealCharge(c.e, 12, false)
''')
h.r('fx(c, "piercezone", rx, rz, { Radius = rad, Duration = 8.5, Color = lav })','fx(c, "piercezone", rx, rz, { Radius = rad, Duration = time, Color = lav })')
h.r('(ball._domeBounces or 0) < 4 and','(ball._domeBounces or 0) < (dome.bounces or 4) and')
h.r('''-- Every hit of the ball itself asks here first:''','''-- A clone's time is up (the engines ask right before it goes): those of an awakened Fox Spirit Rascal do not just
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

-- Every hit of the ball itself asks here first:''')
h.r('-- ล้างสีแรงกดดันราชาเมื่อครบ 5 วิ','-- ล้างสีแรงกดดันราชาเมื่อหมดเวลา')

e=F('Server/BreakoutEngine.luau')
e.r('	ball.skillMult, ball.awWarp = nil, nil\n','	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh = nil, nil, nil, nil\n')
e.r('''		if ball.expiresAt and now >= ball.expiresAt then
''','''		if ball.expiresAt and now >= ball.expiresAt then
			HeroPowers.CloneExpired(self, ball)
''')
e.r('(ball.swapBoostUntil and now < ball.swapBoostUntil) and 1.25 or 1.0','(ball.swapBoostUntil and now < ball.swapBoostUntil) and (ball.swapBoost or 1.25) or 1.0')
e.r('self.rules.BallMax * (inSurgeonDome and 1.45 or 1.25))','self.rules.BallMax * (inSurgeonDome and 1.45 or math.max(1.25, swapSpeedMult)))')
e.r('''		damage *= 1.5
	end

	block.hp -= damage
''','''		damage *= 1.5
	end
	damage = HeroPowers.MarkedHit(self, block, damage)

	block.hp -= damage
''')
e.r('''	local bossCfg = GameConfig.Boss.ShadowShogun
	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - ball.x
	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - ball.z
	if (bdx * bdx + bdz * bdz) <= (shockRadius + 8)''','''	HeroPowers.ShockPush(self, ball, shockRadius)

	local bossCfg = GameConfig.Boss.ShadowShogun
	local bdx = (bossCfg.Position.X - self.arenaOrigin.X) - ball.x
	local bdz = (bossCfg.Position.Z - self.arenaOrigin.Z) - ball.z
	if (bdx * bdx + bdz * bdz) <= (shockRadius + 8)''')
e.r('''				if ball.transformBehavior == "InflatedGiantForm" then
					self:TriggerBalloonShockwave(ball)
					if not self.running then
						return
					end
				elseif''','''				if ball.transformBehavior == "InflatedGiantForm" then
					if not ball.awLaugh then
						self:TriggerBalloonShockwave(ball)
					end
					if not self.running then
						return
					end
				elseif''')
e.r('''					if ball.transformBehavior == "InflatedGiantForm" then
						self:TriggerBalloonShockwave(ball)
						if not self.running then
							return
						end
					elseif''','''					if ball.transformBehavior == "InflatedGiantForm" then
						if not ball.awLaugh then
							self:TriggerBalloonShockwave(ball)
						end
						if not self.running then
							return
						end
					elseif''')

m=F('Server/MatchManager.luau')
m.r('''			if currentBossAI and currentBossAI.Absorb then
				damage = currentBossAI:Absorb''','''			local takes = HeroPowers.BossTakes(currentEngine)
			if takes ~= 1 then
				damage = math.floor(damage * takes + 0.5)
			end
			if currentBossAI and currentBossAI.Absorb then
				damage = currentBossAI:Absorb''')
m.r('''			return currentBossAI and currentBossAI.hp or math.huge
''','''			-- in what a blow is worth before BossTakes: a fusion holds its last point back by this
			return currentBossAI and math.floor(currentBossAI.hp / HeroPowers.BossTakes(currentEngine)) or math.huge
''')

p=F('Client/SkillPreview.luau')
p.r('			self.bossDamage += amount\n','			amount = math.floor(amount * HeroPowers.BossTakes(self) + 0.5)\n			self.bossDamage += amount\n')
p.r('''	b.hp -= dmg
	if b.hp > 0 then''','''	dmg = HeroPowers.MarkedHit(self, b, dmg)
	b.hp -= dmg
	if b.hp > 0 then''')
p.r('''		return (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= ball.transformRadius ^ 2
	end)
end''','''		return (b.x - ball.x) ^ 2 + (b.z - ball.z) ^ 2 <= ball.transformRadius ^ 2
	end)
	HeroPowers.ShockPush(self, ball, ball.transformRadius)
end''')
p.r('	ball.skillMult, ball.awWarp = nil, nil\n','	ball.skillMult, ball.awWarp, ball.awPush, ball.awLaugh = nil, nil, nil, nil\n')
p.r('''		if ball.expiresAt and now > ball.expiresAt then
''','''		if ball.expiresAt and now > ball.expiresAt then
			HeroPowers.CloneExpired(self, ball)
''')

v=F('Client/BallView.client.luau')
v.r('mode == "SwordTornado" and not v.rig.puppet, 6, ','mode == "SwordTornado" and not v.rig.puppet, AwakeningFX.Mods(part).CycloneRadius or 6, ')
for f in (a,h,e,m,p,v): f.save()
