"""fusion2_edit.py - the edits of Fusion Wave 2 to the existing scripts in src (each one must match exactly once)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/'
def edit(f,pairs):
    s=open(R+f,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(R+f,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s); print(f,len(pairs))
def pair(a,b,id,bonus,name,th,kanji,color,desc,kind,icon,text,params):
    return f'''	{{
		A = "{a}", B = "{b}", Id = "{id}", Scene = "{id}", Wave = 2, Bonus = {bonus},
		Name = "{name}", NameEn = "{name}", NameTh = "{th}", Kanji = "{kanji}", Color = hex("{color}"),
		Desc = "{desc}",
		Special = {{
			Kind = "{kind}", Icon = "{icon}",
			Text = "{text}",
			Params = {{ {params} }},
		}},
	}},
'''
P=[("GoldenChampion","CrimsonCaptain","GoldenPressure",140,"Golden Pressure Smile","รอยยิ้มแรงกดดันทอง","黄金威圧笑","FFB833","บอลของ Golden Smile Champion ทุบลงจากฟ้าพร้อมแรงกดดันของ Crimson Hair Captain กดบล็อกทั้งสนาม","BossDebuff","威","บล็อกทุกก้อนในสนามติดรอยร้าว 8 วิ รับดาเมจบอล +1 (Armored เสียเกราะทันทีเมื่อโดนครั้งแรก) และบอสชะงัก 1.5 วิ","BonusBlockDmg = 1, Seconds = 8, Stagger = 1.5"),
("RubberCaptain","CrimsonCaptain","TwinCaptains",140,"Twin Captains' Command","คำสั่งสองกัปตัน","双船長号令","E84855","บอลทั้งสองพุ่งสวนกันเป็นกากบาทกลางสนาม ปล่อยคลื่นแรงกดดันสองกัปตันคลุมทั้งสนาม","ArmorBreak","覇","บล็อกทั้งสนามรับดาเมจจากบอล x2 นาน 8 วิ และบล็อก Armored แตกในครั้งเดียวตลอดช่วงนั้น","Mult = 2, Seconds = 8"),
("TriplePirate","SpottedSurgeon","OpRoomBlades",100,"Operating Room Blades","สามดาบห้องผ่าตัด","手術三刀","9E86F0","วงผ่าตัดกางคลุมครึ่งบนสนาม บอลทั้งสองสลับตำแหน่งฟันเป็นตาราง","Field","術","สลับตำแหน่งบล็อกพลังงานและบล็อก HP ต่ำลงมาแถวล่าง 6 ก้อน และบอลของทั้งคู่ทะลุบล็อกได้ 5 วิ","Blocks = 6, Seconds = 5"),
("FlameChef","BlazingBrother","BlueFlameFeast",80,"Blue Flame Feast","งานเลี้ยงเปลวไฟคราม","蒼炎宴","2ED1A0","บอลทั้งสองลุกเป็นไฟวิ่งวนรอบกลางสนาม 3 รอบ จุดเตาไฟกลางสนาม","Field","炎","วงไฟรัศมี 14 studs กลางสนามนาน 10 วิ เผาบล็อก 1/วิ และบอลทุกคนที่ผ่านวงติดไฟ 4 วิ (+1 ดาเมจบล็อก)","Radius = 14, TickDmg = 1, Seconds = 10, BallSeconds = 4, BonusBlockDmg = 1"),
("CrimsonCaptain","SpottedSurgeon","RedDiagnosis",100,"Red-Haired Diagnosis","วินิจฉัยผมแดง","紅髪診断","D93B4E","ทำเครื่องหมายจุดอ่อนบนบล็อก 6 ก้อน แล้วฟันเฉียงผ่านทุกเป้าพร้อมกัน","BossDebuff","診","ทำลายบล็อกที่ถูกมาร์ก 6 ก้อนทันที (เลือก Armored ก่อน) และบอสรับดาเมจจากสกิล +20% นาน 8 วิ","Blocks = 6, SkillVuln = 0.20, Seconds = 8")]
edit('Shared/Fusion.luau',[("Fusion.WAVE = 1 --","Fusion.WAVE = 2 --"),("} :: { FusionPair }\n","	-- wave 2: Sea Rovers and leaders\n"+"".join(pair(*p) for p in P)+"} :: { FusionPair }\n")])
edit('Shared/HeroPowers.luau',[
("local HeroPowers = {}\n","local HeroPowers = {}\n-- How much harder a skill hits a boss whom a pair's fusion has weakened. Server/FusionSpecials fills it in; the\n-- practice street has no fusions and leaves it empty.\nHeroPowers.GetFusionSkillMult = nil :: ((e: any) -> number)?\nlocal function fusionMult(e: any): number\n	local get = HeroPowers.GetFusionSkillMult\n	return get and get(e) or 1\nend\n"),
("floor(amount * styleSkillMult * vulnMult + 0.5)","floor(amount * styleSkillMult * vulnMult * fusionMult(c.e) + 0.5)"),
("floor(s.damage * max(1, ball.transformDamageMult or 1) + 0.5)","floor(s.damage * max(1, ball.transformDamageMult or 1) * fusionMult(e) + 0.5)")])
edit('Server/BreakoutEngine.luau',[
("	fireBuffUntil: number?,\n","	fireBuffUntil: number?,\n	fusionFireUntil: number?, -- lit by a pair's hearth: +1 to blocks, see FusionSpecials\n	fusionPierceUntil: number?, -- goes through blocks after a pair's fusion\n"),
("	block.hp -= damage\n	local worldPos","	block.hp -= damage\n	if kind == \"Armored\" and FusionSpecials.IsCracked(self, block) then\n		block.hp = math.min(block.hp, 1) -- cracked armour is gone with the first hit\n	end\n	local worldPos"),
("						if ball.piercing or timeStopHit or inRoom then","						local fusionPierce = ball.fusionPierceUntil ~= nil and now < ball.fusionPierceUntil\n						if ball.piercing or timeStopHit or inRoom or fusionPierce then"),
("math.max(2, normalDmg * 2) or (ball.transformBehavior","math.max(2, normalDmg * 2) or (fusionPierce and not ball.piercing) and normalDmg or (ball.transformBehavior"),
("pierceDmg * teamDmg + FusionSpecials.GetBallDamageBonus(self, block)","pierceDmg * teamDmg + FusionSpecials.GetBallDamageBonus(self, block, ball)"),
("dmg = dmg * teamDmg + FusionSpecials.GetBallDamageBonus(self, block)","dmg = dmg * teamDmg + FusionSpecials.GetBallDamageBonus(self, block, ball)")])
edit('Server/FusionSpecials.luau',[
('local BOSS = GameConfig.Boss.ShadowShogun.Position\n','''local BOSS = GameConfig.Boss.ShadowShogun.Position
local SAME_SIZE = 0.5 -- blocks trade places only when they are this close in size, or they would overlap their neighbours
local PRESSED, CRACKED, FLAME = Color3.fromHex("C4202A"), Color3.fromHex("E0A02C"), Color3.fromHex("2ED1A0")
-- how a weakened boss is marked: colour and width of the ring at his feet
local MARKS: { [string]: { color: Color3, radius: number } } = {
	Vuln = { color = Color3.fromHex("5CF0A0"), radius = 10 },
	Slow = { color = Color3.fromHex("E0489A"), radius = 12 },
	SkillVuln = { color = Color3.fromHex("D93B4E"), radius = 11 },
	Stagger = { color = Color3.fromHex("FFB833"), radius = 13 },
}
'''),
('	tickAt: number,\n	hurt: Hurt?,\n','	tickAt: number,\n	breaks: boolean?, -- its ticks break armour outright\n	ignite: number?, -- seconds a ball burns after it was in here\n	look: string?, -- the picture, when it is not the plain one of its kind\n	hurt: Hurt?,\n'),
('-- Slow\n','-- Slow, SkillVuln, Stagger\n') if False else ('	bossDebuffs: { [string]: Slot }, -- Vuln, Slow\n','	bossDebuffs: { [string]: Slot }, -- Vuln, Slow, SkillVuln, Stagger\n'),
('		fx(e, "fusionField", zone.x','		fx(e, zone.look or "fusionField", zone.x'),
('tick = p.TickDmg, tickAt = now + 1, hurt = hurt,\n','tick = p.TickDmg, tickAt = now + 1, breaks = true, hurt = hurt,\n'),
('-- The fusion of `pair` has landed.','''local function tint(block: any, color: Color3)
	if block.part and block.part.Parent and not (block.pinned or block.bigBang or block.frozen) then
		block.part:SetAttribute("PowerTint", color)
	end
end
local function countOf(n: number, scale: number): number
	return math.max(1, math.floor(n * scale + 0.5))
end

function acts.GoldenPressure(e, st, pair, _, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	fx(e, "fusionCracks", 0, MIDDLE_Z, pair.Color, { Radius = 30 })
	for _, b in standing(e) do
		b.crackedUntil = math.max(b.crackedUntil or 0, now + p.Seconds * scale)
		tint(b, CRACKED)
	end
	raise(st.bossDebuffs, "Stagger", 1, now, p.Stagger * scale)
end

-- The Crimson Hair Captain's own pressure (HeroPowers, KingsPressure), longer and at once for everybody.
function acts.TwinCaptains(e, _, pair, _, scale)
	local p = pair.Special.Params
	e.powers._conquerorUntil = math.max(e.powers._conquerorUntil or 0, e.clock:Now() + p.Seconds * scale)
	e.powers._conquerorTinted = true -- HeroPowers.Step takes the colour off again
	fx(e, "fusionBlast", 0, MIDDLE_Z, pair.Color, { Radius = 34 })
	for _, b in standing(e) do
		tint(b, PRESSED)
	end
end

-- Energy first, then whatever breaks soonest.
local function worth(block: any): number
	local cfg = GameConfig.BlockTypes[block.typeId]
	return (cfg and cfg.Kind or block.typeId) == "Energy" and 0 or block.hp
end
local function home(block: any): (number, number) -- where it belongs, also while a skill has shoved it away
	return block.homeX or block.x, block.homeZ or block.z
end
local function settle(e: any, block: any, x: number, z: number)
	block.x, block.z = x, z
	block.homeX, block.homeZ, block.shovedAt = nil, nil, nil
	e:UpdateBlockCFrame(block)
end

function acts.OpRoomBlades(e, _, pair, members, scale)
	local p = pair.Special.Params
	local movable = {}
	for _, b in standing(e) do
		if not (b.pinned or b.bigBang or b.frozen) then
			local x, z = home(b)
			table.insert(movable, { b = b, x = x, z = z, worth = worth(b), used = false })
		end
	end
	local low = table.clone(movable) -- the nearest rows first
	table.sort(low, function(a, b)
		return a.z ~= b.z and a.z > b.z or a.z == b.z and a.b.id < b.b.id
	end)
	table.sort(movable, function(a, b) -- the best block, the furthest away first
		if a.worth ~= b.worth then
			return a.worth < b.worth
		end
		return a.z ~= b.z and a.z < b.z or a.z == b.z and a.b.id < b.b.id
	end)
	local left = countOf(p.Blocks, scale)
	for _, up in movable do
		if left == 0 then
			break
		end
		if up.used then
			continue
		end
		for _, down in low do
			if not down.used and down.worth > up.worth and down.z > up.z + 1
				and math.abs(down.b.halfW - up.b.halfW) <= SAME_SIZE and math.abs(down.b.halfD - up.b.halfD) <= SAME_SIZE then
				up.used, down.used = true, true
				settle(e, up.b, down.x, down.z)
				settle(e, down.b, up.x, up.z)
				fx(e, "fusionGlint", down.x, down.z, pair.Color, { Radius = 4 })
				fx(e, "fusionGlint", up.x, up.z, pair.Color, { Radius = 3 })
				left -= 1
				break
			end
		end
	end
	local now = e.clock:Now()
	for _, player in members do
		local ball = e:GetPrimaryBall(player)
		if ball then
			ball.fusionPierceUntil = math.max(ball.fusionPierceUntil or 0, now + p.Seconds * scale)
			fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end

function acts.BlueFlameFeast(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	addZone(e, st, {
		kind = "Field", id = "", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionHearth",
		untilT = now + p.Seconds * scale, bonus = 0, tick = p.TickDmg, tickAt = now + 1, ignite = p.BallSeconds * scale, hurt = hurt,
	})
end

function acts.RedDiagnosis(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local list = standing(e)
	table.sort(list, function(a, b) -- armour first, then the toughest, then the ones nearest to the boss
		local aa, ab = armored(a), armored(b)
		if aa ~= ab then
			return aa
		elseif a.hp ~= b.hp then
			return a.hp > b.hp
		end
		return a.z ~= b.z and a.z < b.z or a.z == b.z and a.id < b.id
	end)
	for i = 1, math.min(#list, countOf(p.Blocks, scale)) do
		local b = list[i]
		if b.destroyed then
			continue
		end
		fx(e, "cut", b.x - 4, b.z + 3, pair.Color, { To = Vector3.new(e.arenaOrigin.X + b.x + 4, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z - 3), Width = 1.2 })
		if b.ward then
			e:SetWard(b, false)
		end
		hurt(b, EVERYTHING)
	end
	raise(st.bossDebuffs, "SkillVuln", p.SkillVuln * scale, e.clock:Now(), p.Seconds * scale)
end

-- The fusion of `pair` has landed.'''),
('zone.hurt(b, armored(b) and EVERYTHING or zone.tick)','zone.hurt(b, zone.breaks and armored(b) and EVERYTHING or zone.tick)'),
('''		elseif pulse then
			show(engine, zone)
		end
	end
''','''		else
			if zone.ignite then
				for _, ball in engine.balls do
					if (ball.x - zone.x) ^ 2 + (ball.z - zone.z) ^ 2 <= zone.size ^ 2 then
						ball.fireBuffUntil = math.max(ball.fireBuffUntil or 0, now + zone.ignite)
						ball.fusionFireUntil = math.max(ball.fusionFireUntil or 0, now + zone.ignite)
					end
				end
			end
			if pulse then
				show(engine, zone)
			end
		end
	end
	mend(engine, now)
'''),
('''		for key in st.bossDebuffs do
			fx(engine, "fusionMark", BOSS.X - engine.arenaOrigin.X, BOSS.Z - engine.arenaOrigin.Z, Color3.fromHex(key == "Vuln" and "5CF0A0" or "E0489A"), { Id = "Boss" .. key, Radius = key == "Vuln" and 10 or 12 })
		end
''','''		for key in st.bossDebuffs do
			local mark = MARKS[key]
			fx(engine, "fusionMark", BOSS.X - engine.arenaOrigin.X, BOSS.Z - engine.arenaOrigin.Z, mark.color, { Id = "Boss" .. key, Radius = mark.radius })
		end
		for _, ball in engine.balls do
			if ball.fusionFireUntil and now < ball.fusionFireUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, FLAME, { Radius = 2.6 })
			elseif ball.fusionPierceUntil and now < ball.fusionPierceUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("9E86F0"), { Radius = 2.6 })
			end
		end
'''),
('------------------------------------------------------------------ while the match runs\n','''------------------------------------------------------------------ while the match runs
-- Cracks close when their time is up; `now` = math.huge closes all of them.
local function mend(e: any, now: number)
	for _, b in e.blocks do
		if b.crackedUntil and now >= b.crackedUntil then
			b.crackedUntil = nil
			if not b.destroyed and b.part and b.part:GetAttribute("PowerTint") == CRACKED then -- another power's colour stays
				b.part:SetAttribute("PowerTint", nil)
			end
		end
	end
end

'''),
('		fitBalls(engine, 1)\n','		fitBalls(engine, 1)\n		mend(engine, math.huge)\n		for _, ball in engine.balls do\n			ball.fusionFireUntil, ball.fusionPierceUntil = nil, nil\n		end\n'),
('''-- Balls hit a weakened boss harder; skills and fusions do not profit.
function FusionSpecials.GetBossDamageMult(engine: any, isSkill: boolean): number
	return 1 + (not isSkill and read(engine, "bossDebuffs", "Vuln") or 0)
end

-- How many times as long the boss waits between two attacks.
function FusionSpecials.GetBossCadenceMult(engine: any): number
''','''-- A boss is weakened either for balls or for skills, never for both by the same special. Fusions do not profit.
function FusionSpecials.GetBossDamageMult(engine: any, isSkill: boolean): number
	return 1 + (read(engine, "bossDebuffs", isSkill and "SkillVuln" or "Vuln") or 0)
end
HeroPowers.GetFusionSkillMult = function(engine: any): number
	return FusionSpecials.GetBossDamageMult(engine, true)
end

-- How many times as long the boss waits between two attacks. Staggered, the wait stands still; what he has already
-- begun goes on.
function FusionSpecials.GetBossCadenceMult(engine: any): number
	if read(engine, "bossDebuffs", "Stagger") then
		return math.huge
	end
'''),
('''-- Extra damage for a ball that hits this block. Zones do not add up.
function FusionSpecials.GetBallDamageBonus(engine: any, block: any): number
''','''function FusionSpecials.IsCracked(engine: any, block: any): boolean
	return block.crackedUntil ~= nil and engine.clock:Now() < block.crackedUntil
end

-- Extra damage for a ball that hits this block: a burning lane, a crack, a ball on fire. They do not add up.
function FusionSpecials.GetBallDamageBonus(engine: any, block: any, ball: any?): number
'''),
('''				bonus = zone.bonus
			end
		end
''','''				bonus = zone.bonus
			end
		end
		if FusionSpecials.IsCracked(engine, block) or ball and ball.fusionFireUntil and now < ball.fusionFireUntil then
			bonus = math.max(bonus, 1)
		end
'''),
])
edit('Client/SkillShow.luau',[('DomainClash = "Energy", DoubleSmash = "Punch",\n','DomainClash = "Energy", DoubleSmash = "Punch",\n	GoldenPressure = "Punch", TwinCaptains = "Punch", OpRoomBlades = "Slash", BlueFlameFeast = "Fire", RedDiagnosis = "Slash",\n')])
edit('Client/FusionShow.luau',[('''	return scenes
end''','''	-- wave 2 has a module of its own and borrows what every scene here shares
	local stage = { cam = cam, who = who, stand = stand, lunge = lunge, gather = gather, finish = finish, scatter = scatter }
	for id, scene in require(script.Parent:WaitForChild("FusionShowW2"))(kit, stage) do
		scenes[id] = scene
	end
	return scenes
end''')])
edit('Client/PowerFX.client.luau',[('''	function kinds.fusionCheer(at, color, d)''','''	function kinds.fusionGlint(at, color, d) -- small and silent: a block changed places, a ball still carries something
		celRing(CFrame.new(up(at, 2.6)), 0.4, d.Radius, color, 0.4)
		celStar(up(at, 3.4), d.Radius * 0.35, color:Lerp(WHITE, 0.5))
	end

	function kinds.fusionCracks(at, color, d) -- the whole street gives way under one blow
		local c = up(at, 0.25)
		for i = 1, 14 do
			local a, from = i / 14 * math.pi * 2 + rng:NextNumber(-0.12, 0.12), c
			for step = 1, 5 do
				a += rng:NextNumber(-0.4, 0.4)
				local far = c + V(math.cos(a), 0, math.sin(a) * 0.72) * d.Radius * step / 5
				local mid, len, w, start = (from + far) / 2, (far - from).Magnitude, 0.95 - step * 0.14, from
				for j, l in { { 1.8, EDGE }, { 0.8, color } } do
					local p = FX.Box(CFrame.lookAt(start, far), V(0.05, 0.1, 0.05), l[2] :: Color3, 0)
					p.Material, p.Name = PAINT, "FusionFX"
					task.delay((step - 1) * 0.05, function()
						FX.Tween(p, 0.09, { Size = V(w * (l[1] :: number), 0.1, len + w), CFrame = CFrame.lookAt(mid + V(0, j * 0.05, 0), far + V(0, j * 0.05, 0)) })
					end)
					task.delay(0.9, function()
						FX.Fade(p, 0.6, { Size = V(0.05, 0.1, len) }, "Quad", "In")
					end)
				end
				from = far
			end
		end
		kinds.fusionBlast(at, color, { Radius = d.Radius * 0.8 })
	end

	function kinds.fusionHearth(at, color, d) -- a stove as wide as the street
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.28), d.Radius
			local EMBER, PALE = Color3.fromHex("FF8A3C"), color:Lerp(WHITE, 0.55)
			local floor = box(bag, EDGE, 0.5)
			floor.Shape = Enum.PartType.Cylinder
			local ink, rim, coil = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", color, 0), mesh(bag, "FX_Ring", EMBER, 0.1)
			local fires = {}
			for i = 1, 20 do
				local a = i / 20 * math.pi * 2
				local wide = i % 4 == 0 and 0.45 or 0.95 -- most of them stand on the rim
				fires[i] = {
					at = c + V(math.cos(a), 0, math.sin(a)) * r * wide, h = rng:NextNumber(1.6, 2.8) * (wide < 0.9 and 0.7 or 1), beat = rng:NextNumber(0, 6),
					outer = mesh(bag, "FX_Flame", i % 5 == 0 and EMBER or color, 0.12), heart = mesh(bag, "FX_Flame", PALE, 0.05),
				}
			end
			return function(k, e)
				floor.Size, floor.CFrame = V(0.1, r * 2 * k + 0.05, r * 2 * k + 0.05), CFrame.new(c) * A(0, 0, math.pi / 2)
				hoop(ink, c + V(0, 0.05, 0), r * k * 1.04, -e)
				hoop(rim, c + V(0, 0.12, 0), r * k, e)
				hoop(coil, c + V(0, 0.16, 0), r * k * (0.62 + 0.03 * math.sin(e * 5)), -e * 2)
				for _, f in fires do
					local h = math.max(0.03, f.h * k * (1 + 0.2 * math.sin(e * 12 + f.beat)))
					f.outer.Size = FLAME * V(0.9 * k + 0.02, h, 0.9 * k + 0.02)
					f.outer.CFrame = CFrame.new(f.at + V(0, f.outer.Size.Y * 0.48, 0)) * A(0, e * 5 + f.beat, 0)
					f.heart.Size = FLAME * V(0.45 * k + 0.02, h * 0.6, 0.45 * k + 0.02)
					f.heart.CFrame = CFrame.new(f.at + V(0, f.heart.Size.Y * 0.48, 0.7)) * A(0, -e * 6 + f.beat, 0)
				end
			end
		end)
	end

	function kinds.fusionCheer(at, color, d)''')])
