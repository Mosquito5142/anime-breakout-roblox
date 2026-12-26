"""Awakening Wave 4: one-time patch of data, skills, engines and the skill price (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def save(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])

a=F('Shared/Awakening.luau')
a.r('Awakening.WAVE = 3\n','Awakening.WAVE = 4\n')
a.r('''} :: { [string]: HeroSpec }
''','''	---------------------------------------------------------------- wave 4: Blade Corps, Orb Seekers, Grimoire Knights, Phantom Brawlers
	CheckeredBlade = {
		Wave = 4, Color = hex("D9772B"), Core = hex("FFE3A0"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { WaterTime = 5.5 }),
			ability("E วงไฟ +1 วง", "E วงไฟสูงสุด 4 → 5 วง", { SunRings = 5 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E วงไฟอยู่ 3 → 3.5 วิ", 0.11, { SunRingTime = 3.5 }),
			ability("E วงไฟใหญ่ขึ้น", "E วงไฟรัศมี 4.5 → 5.5", { SunRingRadius = 5.5 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R นาน 4.5 → 5 วิ", 0.16, { WyrmTime = 5 }),
			awakened("ระบำเพลิงสุริยัน", "ระหว่าง R ทุกครึ่งรอบของเลข 8 ทิ้งวงไฟแบบ E ไว้ 1 วง", { SunDance = true }),
		},
	},
	SleepyThunder = {
		Wave = 4, Color = hex("FFD21F"), Core = hex("FFFBD6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q ไกลขึ้น", "ดาเมจสกิลรวม +5% · Q ระยะพุ่ง 22 → 25", 0.05, { DashRange = 25 }),
			ability("E พุ่ง +1 ครั้ง", "E พุ่ง 6 → 7 ครั้ง", { Dashes = 7 }),
			stat("ดาเมจ +10% · E ไกลขึ้น", "ดาเมจสกิลรวม +10% · E ระยะพุ่งแต่ละครั้ง 14 → 16", 0.10, { DashLength = 16 }),
			ability("R ชนบอส +1 ครั้ง", "R ชนบอสได้สูงสุด 3 → 4 ครั้ง (ครั้งที่ 4 แรง 35%)", { WyrmHits = 4 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 3.5 → 4 วิ", 0.15, { WyrmTime = 4 }),
			awakened("อัสนีเทพเจ้าสายฟ้า", "Q พุ่งถึงปลายทางแล้วผ่าสายฟ้าลงบล็อกใกล้สุด 2 ก้อน ดาเมจ 3", { Thunderbolts = 2 }),
		},
	},
	OrangeFighter = {
		Wave = 4, Color = hex("E01436"), Core = hex("FFD0C4"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { SurgeTime = 5.5 }),
			ability("E กว้างขึ้น", "E รัศมีรอบจุดวาร์ป 5 → 7", { BlinkRadius = 7 }),
			stat("ดาเมจ +11% · Q แรงขึ้น", "ดาเมจสกิลรวม +11% · Q ดาเมจร่าง ×1.5 → ×1.65", 0.11, { SurgeMult = 1.65 }),
			ability("R กว้างขึ้น", "R ความกว้างแถบ 16 → 19", { OrbWidth = 19 }),
			stat("ดาเมจ +16% · R พลังทีมแรงขึ้น", "ดาเมจสกิลรวม +16% · R โบนัสทีมสูงสุด ×1.3 → ×1.4", 0.16, { WishMax = 1.4 }),
			awakened("พลังเทพสีชาด", "ระหว่างร่าง Q บอลทะลุบล็อก", { GodPierce = true }),
		},
	},
	RoyalPrince = {
		Wave = 4, Color = hex("8E3BFF"), Core = hex("FFD94A"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · E นานขึ้น", "ดาเมจสกิลรวม +5% · E ลูกพลังอยู่ 8 → 9 วิ", 0.05, { MineTime = 9 }),
			ability("E ลูกพลัง +1 ลูก", "E ลูกพลัง 3 → 4 ลูก (ระเบิดต่อกันได้ครบทุกลูก)", { Mines = 4 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมีระเบิด 7 → 8", 0.10, { MineBlast = 8 }),
			ability("Q จุดไขว้ใหญ่ขึ้น", "Q จุดไขว้ระเบิดรัศมี 6 → 8", { CrossBlast = 8 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R กว้าง 14 → 16", 0.15, { BeamWidth = 16 }),
			awakened("ลำแสงราชวงศ์", "หลังลำแสงทองของ R มีลำแสงม่วงกว้าง 8 ยิงซ้ำแนวเดิม ดาเมจบอส +15%", { VioletBeam = 8, VioletShare = 0.15 }),
		},
	},
	AntiMagicBoy = {
		Wave = 4, Color = hex("E3192F"), Core = hex("150E16"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { BladeTime = 5.5 }),
			ability("E สะท้อน +1 ลูก", "E สะท้อนได้สูงสุด 3 → 4 ลูก", { Reflects = 4 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 5 → 6 วิ", 0.10, { ReflectTime = 6 }),
			ability("E สะท้อนไกลขึ้น", "E รัศมีสะท้อน 8 → 10", { ReflectRadius = 10 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R กว้าง 6 → 7", 0.15, { ChargeWidth = 7 }),
			awakened("ดาบสังหารเวท", "R ลดโล่รูน 50% → 70% ของที่เหลือ และบล็อกหินรูนที่โดนแตกทันที", { RuneCut = 0.7 }),
		},
	},
	WindProdigy = {
		Wave = 4, Color = hex("7FF0BE"), Core = hex("F6FFFA"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · R นานขึ้น", "ดาเมจสกิลรวม +5% · R บอลตามลูกธนู 4 → 4.5 วิ", 0.05, { FollowTime = 4.5 }),
			ability("Q วงกว้างขึ้น", "Q วนรอบจุดรัศมี 8 → 9.5", { OrbitRadius = 9.5 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E ม่านลมอยู่ 20 → 24 วิ", 0.10, { GuardTime = 24 }),
			ability("E ช่วยบอล +1 ครั้ง", "E ช่วยบอลได้ 1 → 2 ครั้งต่อการร่าย (ทีละครั้งต่อการหลุด)", { GuardSaves = 2 }),
			stat("ดาเมจ +15% · E ใช้พลังน้อยลง", "ดาเมจสกิลรวม +15% · E ใช้พลังงาน 75 → 68", 0.15, { CostE = 68 }),
			awakened("ภูตลมพิทักษ์", "บอลที่ม่านลม E ช่วยไว้ เร็ว ×1.3 นาน 2 วิ", { GuardSpeed = 1.3, GuardSpeedTime = 2 }),
		},
	},
	StarDelinquent = {
		Wave = 4, Color = hex("C9FFF6"), Core = hex("10202B"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q ต่อย +2 หมัด", "Q ต่อยรัว 8 → 10 หมัด", { RushHits = 10 }),
			stat("ดาเมจ +11% · Q ไกลขึ้น", "ดาเมจสกิลรวม +11% · Q รัศมีหาเป้า 8 → 9.5", 0.11, { RushReach = 9.5 }),
			ability("R หยุดเวลานานขึ้น", "R หยุดเวลา 3 → 3.5 วิ", { StopTime = 3.5 }),
			stat("ดาเมจ +16% · E กว้างขึ้น", "ดาเมจสกิลรวม +16% · E กว้าง 1.8 → 2.4", 0.16, { FingerWidth = 2.4 }),
			awakened("ช่วงเวลาที่หยุดนิ่ง", "เวลาหยุดของ R จบ หมัดที่ค้างอยู่ลงพร้อมกัน ดาเมจบอส +15%", { StoredFists = 0.15 }),
		},
	},
	GoldenNightLord = {
		Wave = 4, Color = hex("FFCB2E"), Core = hex("7D45D6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q มีด +2 เล่ม", "Q ขว้างมีด 5 → 7 เล่ม", { Knives = 7 }),
			stat("ดาเมจ +10% · E แรงขึ้น", "ดาเมจสกิลรวม +10% · E ดาเมจหมัด 3 → 4", 0.10, { BarrageDmg = 4 }),
			ability("R มีดลอย +3 เล่ม", "R มีดลอย 12 → 15 เล่ม", { FrozenKnives = 15 }),
			stat("ดาเมจ +15% · R หยุดเวลานานขึ้น", "ดาเมจสกิลรวม +15% · R หยุดเวลา 2.5 → 3 วิ", 0.15, { StopTime = 3 }),
			awakened("โลกหยุดหมุน", "มีดของ R ที่ไม่มีบล็อกให้ปัก พุ่งใส่บอสแทน เล่มละ 10 ดาเมจ", { SpareKnife = 10 }),
		},
	},
} :: { [string]: HeroSpec }
''')
a.r('''-- What two heroes' levels add''','''-- The energy a skill takes from a hero of this level: the server asks here, and so does every screen that shows the price.
function Awakening.SkillCost(heroId: string, level: number, skill: any): number
	return Awakening.GetMods(heroId, level)["Cost" .. tostring(skill.Key)] or skill.Cost
end

-- What two heroes' levels add''')

h=F('Shared/HeroPowers.luau')
# --- Orange Gi
h.r('''	transform(c, 5.0, 1.6, 1.5)
	launch(c, "boom", { Radius = 6, Color = Color3.fromHex("E0312B") })''','''	local dur = aw(c).SurgeTime or 5
	transform(c, dur, 1.6, aw(c).SurgeMult or 1.5)
	if aw(c).GodPierce then -- through the blocks, but he still bounces off the boss: see BreakoutEngine
		c.ball.piercing = true
		launch(c, "awgod", { Duration = dur, BallId = c.ball.id })
	end
	launch(c, "boom", { Radius = 6, Color = Color3.fromHex("E0312B") })''')
h.r('''	sweep(c, 3, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= 5 * 5
	end)''','''	local r = aw(c).BlinkRadius or 5
	sweep(c, 3, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= r * r
	end)''')
h.r('''	local teamMult = min(1.3, 1 + 0.1 * teammates)
	fx(c, "wishesorb", sx, sz, { To = world(c, bx, bz), Width = 16, Color = Color3.fromHex("8FE0F7") })
	damageSegment(c, sx, sz, bx, bz, 8.0, 5)''','''	local most, wide = aw(c).WishMax or 1.3, aw(c).OrbWidth or 16
	local teamMult = min(most, 1 + (most - 1) / 3 * teammates) -- a full team of four gives all of it
	fx(c, "wishesorb", sx, sz, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("8FE0F7") })
	damageSegment(c, sx, sz, bx, bz, wide / 2, 5)''')
# --- Star Cap
h.r('''	for i = 1, 8 do
		later(c, (i - 1) * 0.1, function()
			local x, z = c.ball.x, c.ball.z
			local nb = nearestBlock(c.e, x, z)
			if nb and (nb.x - x) ^ 2 + (nb.z - z) ^ 2 <= 8 * 8 then''','''	local n, reach = aw(c).RushHits or 8, aw(c).RushReach or 8
	for i = 1, n do
		later(c, (i - 1) * 0.8 / n, function() -- more of them in the same time
			local x, z = c.ball.x, c.ball.z
			local nb = nearestBlock(c.e, x, z)
			if nb and (nb.x - x) ^ 2 + (nb.z - z) ^ 2 <= reach * reach then''')
h.r('''	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 1.8, Color = Color3.fromHex("9ED9D3") })
	damageSegment(c, c.x0, c.z0, bx, bz, 0.9, 4)''','''	local wide = aw(c).FingerWidth or 1.8
	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = wide, Color = Color3.fromHex("9ED9D3") })
	damageSegment(c, c.x0, c.z0, bx, bz, wide / 2, 4)''')
h.r('''	activateTimeStop(c, 3.0, "invert")
	c.e.powers._timeStopPierceUntil = max(c.e.powers._timeStopPierceUntil or 0, untilT(c, 3.0))''','''	local stop = aw(c).StopTime or 3
	activateTimeStop(c, stop, "invert")
	c.e.powers._timeStopPierceUntil = max(c.e.powers._timeStopPierceUntil or 0, untilT(c, stop))''')
h.r('''			ult(c, 1 / 6)
		end)
	end
end
''','''			ult(c, 1 / 6)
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
''')
# --- Night Lord
h.r('''	local spread = math.rad(50)
	for i = 0, 4 do
		local ang = baseAng + (i - 2) * (spread / 4)''','''	local spread = math.rad(50)
	local n = aw(c).Knives or 5
	for i = 0, n - 1 do -- more knives, the same fan
		local ang = baseAng + (i / (n - 1) - 0.5) * spread''')
h.r('''				hit(c, b, 3)
			else
				fx(c, "rushPunch", bx + rng:NextNumber(-5, 5), bz + 6''','''				hit(c, b, aw(c).BarrageDmg or 3)
			else
				fx(c, "rushPunch", bx + rng:NextNumber(-5, 5), bz + 6''')
h.r('''	activateTimeStop(c, 2.5, "gold")
''','''	local stop, spare = aw(c).StopTime or 2.5, aw(c).SpareKnife
	activateTimeStop(c, stop, "gold")
''')
h.r('	for i = 1, 12 do\n		local kx','	for i = 1, aw(c).FrozenKnives or 12 do\n		local kx')
h.r('Hold = 2.5, Color = Color3.fromHex("C9CED6") })\n	end\n	later(c, 2.5, function()\n		for _, k in knives do','Hold = stop, Color = Color3.fromHex("C9CED6") })\n	end\n	later(c, stop, function()\n		local over = {} -- those with nothing left to stick in\n		for _, k in knives do')
h.r('''				hit(c, nb, 4)
			end
		end
''','''				hit(c, nb, 4)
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
''')
# --- mines
h.r("-- ระเบิดลูกพลัง Big Bang บนบล็อก (Proud Royal Prince E) จุดชนวนต่อกันได้สูงสุด 3 ลูก","-- ระเบิดลูกพลัง Big Bang บนบล็อก (Proud Royal Prince E) จุดชนวนต่อกันได้เท่าจำนวนลูกที่วาง (3 หรือ 4 ลูก)\n-- radius nil = รัศมีเต็มของผู้ร่าย")
h.r('local function detonateEnergyMine(e: any, block: any, radius: number, depth: number?)','local function detonateEnergyMine(e: any, block: any, size: number?, depth: number?)')
h.r('''	local c = bb.c
	local bx, bz = block.x, block.z
	fx(c, "boom", bx, bz, { Radius = radius, Color = Color3.fromHex("B06CFF") })''','''	local c = bb.c
	local radius: number = size or aw(c).MineBlast or 7
	local bx, bz = block.x, block.z
	fx(c, "boom", bx, bz, { Radius = radius, Color = Color3.fromHex("B06CFF") })''')
h.r('other.bigBang and (depth or 1) < 3 then','other.bigBang and (depth or 1) < (aw(c).Mines or 3) then')
h.r('detonateEnergyMine(e, chained, 7, (depth or 1) + 1)','detonateEnergyMine(e, chained, nil, (depth or 1) + 1)')
h.r('detonateEnergyMine(e, block, 7, 1)','detonateEnergyMine(e, block, nil, 1)')
# --- Checkered
h.r('''	transform(c, 5, 1.15, 1.2)
	c.ball.transformRadius = 2.0
	c.ball.wavePath = {
		untilT = untilT(c, 5),''','''	local dur = aw(c).WaterTime or 5
	transform(c, dur, 1.15, 1.2)
	c.ball.transformRadius = 2.0
	c.ball.wavePath = {
		untilT = untilT(c, dur),''')
h.r('''	fx(c, "firering", c.x0, c.z0, { Radius = 4.5, Duration = 0.8,''','''	fx(c, "firering", c.x0, c.z0, { Radius = aw(c).SunRingRadius or 4.5, Duration = 0.8,''')
h.r('''function cast.FigureEightFlameWyrm(c)
''','''-- one ring of fire on the street, the oldest goes out when there are too many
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

function cast.FigureEightFlameWyrm(c)
''')
h.r('''	transform(c, 4.5, 1.3, 1.6)
	c.ball.piercing = true
	c.ball.figure8 = {
		untilT = untilT(c, 4.5),''','''	local dur = aw(c).WyrmTime or 4.5
	transform(c, dur, 1.3, 1.6)
	c.ball.piercing = true
	c.ball.figure8 = {
		untilT = untilT(c, dur),
		dur = dur,''')
h.r('local prog = math.clamp(elapsed / 4.5, 0, 1)','local prog = math.clamp(elapsed / f8.dur, 0, 1)')
h.r('''					circle(f8.c, ball.x, ball.z, 6, 2)
''','''					circle(f8.c, ball.x, ball.z, 6, 2)
					if aw(f8.c).SunDance then
						fx(f8.c, "awdance", ball.x, ball.z, { Radius = aw(f8.c).SunRingRadius, Index = curHalf, Launch = true })
						dropFireRing(f8.c, ball.x, ball.z, ball.owner)
					end
''')
i=h.t.index('		e.powers._fireRings = e.powers._fireRings or {}\n'); j=h.t.index('	end\n	local d = not ball.isClone and active(e, "divergent", ball.owner)\n	if d then')
h.t=h.t[:i]+'		dropFireRing(hk.c, block.x, block.z, ball.owner)\n'+h.t[j:]
# --- Thunder
h.r('	local step = min(22, dist)\n','	local range = aw(c).DashRange or 22\n	local step = min(range, dist)\n')
h.r('''	if dist <= 24 then
		boss(c, 60 * c.pow)
	end
''','''	if dist <= range + 2 then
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
''')
h.r('''	holdStrike(c, RELEASE + 6 * 0.18)
	for i = 1, 6 do
		later(free,''','''	local n, long = aw(c).Dashes or 6, aw(c).DashLength or 14
	holdStrike(c, RELEASE + n * 0.18)
	for i = 1, n do
		later(free,''')
h.r('if proj > 0 and proj <= 16 then','if proj > 0 and proj <= long + 2 then')
h.r('ax + math.cos(bestAngle) * 14','ax + math.cos(bestAngle) * long')
h.r('az + math.sin(bestAngle) * 14','az + math.sin(bestAngle) * long')
h.r('''	transform(c, 3.5, 1.8, 1.5)
''','''	local dur = aw(c).WyrmTime or 3.5
	transform(c, dur, 1.8, 1.5)
''')
h.r('''		untilT = untilT(c, 3.5),
		bossHits = 0,''','''		untilT = untilT(c, dur),
		maxHits = aw(c).WyrmHits or 3, -- 100%, then 35% each
		bossHits = 0,''')
h.r('tv.bossHits < 3 then','tv.bossHits < tv.maxHits then')
# --- Prince
h.r('''		fx(c, "boom", mx, mz, { Radius = 6, Color = Color3.fromHex("9B4DFF") })
		circle(c, mx, mz, 6, 3)''','''		local r = aw(c).CrossBlast or 6
		fx(c, "boom", mx, mz, { Radius = r, Color = Color3.fromHex("9B4DFF") })
		circle(c, mx, mz, r, 3)''')
h.r('	local targets = some(c, 3)\n','	local targets, dur = some(c, aw(c).Mines or 3), aw(c).MineTime or 8\n')
h.r('			untilT = untilT(c, 8),\n','			untilT = untilT(c, dur),\n')
h.r('{ Duration = 8, Color','{ Duration = dur, Color')
h.r('''	fx(c, "beam", c.x0, c.z0, { To = world(c, bx, bz), Width = 14, Color = Color3.fromHex("FFD23A") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 7.0, 99)
	ult(c)
''','''	local wide, violet = aw(c).BeamWidth or 14, aw(c).VioletBeam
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
''')
# --- Anti-Magic
h.r('''	transform(c, 5, 1.15, 1.2)
	c.ball.antiMagicUntil = untilT(c, 5)''','''	local dur = aw(c).BladeTime or 5
	transform(c, dur, 1.15, 1.2)
	c.ball.antiMagicUntil = untilT(c, dur)''')
h.r('''	lasting(c, "antireflect", 5, { left = 3, ball = c.ball })
	fx(c, "antimagic", c.x0, c.z0, { Radius = 8, Ring''','''	local r = aw(c).ReflectRadius or 8
	lasting(c, "antireflect", aw(c).ReflectTime or 5, { left = aw(c).Reflects or 3, ball = c.ball, r = r })
	fx(c, "antimagic", c.x0, c.z0, { Radius = r, Ring''')
h.r('if (dx * dx + dz * dz) <= 64 then','if (dx * dx + dz * dz) <= s.r * s.r then')
h.r('''{ To = world(c, bx, bz), Width = 6, Giant = true, Color = Color3.fromHex("3A0F12") })
	stripBlocks(c, c.x0, c.z0, bx, bz, 3.0, 99, true)
''','''{ To = world(c, bx, bz), Width = aw(c).ChargeWidth or 6, Giant = true, Color = Color3.fromHex("3A0F12") })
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
''')
h.r('c.e.bossAI.shield.HP * 0.5)','c.e.bossAI.shield.HP * (aw(c).RuneCut or 0.5))')
# --- Wind
h.r('''	local cx = clampArenaX(c.e, ball.x + dx * 8, 9)
	local cz = clampArenaZ(c.e, ball.z + dz * 8, 10, 10)''','''	local r = aw(c).OrbitRadius or 8
	local cx = clampArenaX(c.e, ball.x + dx * r, r + 1)
	local cz = clampArenaZ(c.e, ball.z + dz * r, r + 2, r + 2)''')
h.r('		r = 8,\n		startAngle','		r = r,\n		startAngle')
h.r('"windloop", cx, cz, { Radius = 8,','"windloop", cx, cz, { Radius = r,')
h.r('''		untilT = untilT(c, 20),
		used = false,
		c = c,
	})
	fx(c, "tailwind", 0, 37.5, { Radius = c.e.halfWidth, Duration = 20,''','''		untilT = untilT(c, aw(c).GuardTime or 20),
		left = aw(c).GuardSaves or 1,
		saved = {}, -- ball id -> when
		c = c,
	})
	fx(c, "tailwind", 0, 37.5, { Radius = c.e.halfWidth, Duration = aw(c).GuardTime or 20,''')
h.r('''	launch(c, "windarrow",''','''	local dur = aw(c).FollowTime or 4
	launch(c, "windarrow",''')
h.r('		transform(c, 4.0, 1.5, 1.3)\n','		transform(c, dur, 1.5, 1.3)\n')
i=h.t.index('		if s.used or now >= s.untilT then\n'); j=h.t.index('	return false\nend\n',i)
h.t=h.t[:i]+'''		if now >= s.untilT then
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
'''+h.t[j:]
h.r('function HeroPowers.CheckSylphSave(','local SAVE_GAP = 1\nfunction HeroPowers.CheckSylphSave(')
h.r('(ใช้ได้ 1 ครั้งต่อการร่าย)\n','(1 ครั้งต่อการร่าย หรือ 2 เมื่อปลุกถึง A4)\n')

e=F('Server/BreakoutEngine.luau')
e.r('''	if pState.energy < skill.Cost then
''','''	local cost = self:SkillCost(player, skill)
	if pState.energy < cost then
''')
e.r('	pState.energy -= skill.Cost\n','	pState.energy -= cost\n')
e.r('pState.energy + skill.Cost)','pState.energy + self:SkillCost(player, skill))')
e.r('''function BreakoutEngine:Refund(''','''-- what this player pays: an awakened hero may cast for less
function BreakoutEngine:SkillCost(player: Player, skill: any): number
	local pState = self.playerStates[player]
	return pState and Awakening.SkillCost(pState.heroId or "", pState.awakenLevel or 0, skill) or skill.Cost
end

function BreakoutEngine:Refund(''')
e.r('''ball.transformBehavior == "PhantomNineBlades" then
					ball.steerAt''','''ball.transformBehavior == "PhantomNineBlades" or ball.transformBehavior == "CrimsonPowerSurge" then
					ball.steerAt''')
if 'local Awakening' not in e.t:
    e.r('local HeroPowers = require(','local Awakening = require(ReplicatedStorage.Shared:WaitForChild("Awakening"))\nlocal HeroPowers = require(')
u=F('Client/HUDController.client.luau')
u.r('''			card.Cost = skill.Cost
''','''			card.Cost = Awakening.SkillCost(hero.Id, Awakening.StatusOf(LobbyShow.Profile, hero.Id).Level, skill)
''')
u.r('			card.CostLabel.Text = tostring(skill.Cost)\n','			card.CostLabel.Text = tostring(card.Cost)\n')
u.r('local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))\n','local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))\nlocal Awakening = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Awakening"))\n')
l=F('Client/LobbyShow.luau')
l.r('sk.Cost .. " พลัง"\n','Awakening.SkillCost(h.Id, Awakening.StatusOf(LobbyShow.Profile, h.Id).Level, sk) .. " พลัง"\n')
for f in (a,h,e,u,l): f.save()
