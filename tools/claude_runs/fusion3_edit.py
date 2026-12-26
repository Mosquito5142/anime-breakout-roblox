"""fusion3_edit.py - the edits of Fusion Wave 3 to the existing scripts in src (each one must match exactly once)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/'
def edit(f,pairs):
    s=open(R+f,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(R+f,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s); print(f,len(pairs))
def pair(a,b,id,bonus,name,th,kanji,color,desc,kind,icon,text,params):
    return f'''	{{
		A = "{a}", B = "{b}", Id = "{id}", Scene = "{id}", Wave = 3, Bonus = {bonus},
		Name = "{name}", NameEn = "{name}", NameTh = "{th}", Kanji = "{kanji}", Color = hex("{color}"),
		Desc = "{desc}",
		Special = {{
			Kind = "{kind}", Icon = "{icon}",
			Text = "{text}",
			Params = {{ {params} }},
		}},
	}},
'''
P=[
("MaskedNinja","FoxRascal","TwinSpiral",120,"Twin Spiral Barrage","เกลียวคู่ร่างแยก","双螺旋乱舞","FF9838","อาจารย์กับศิษย์แยกร่างเป็นสี่ แล้วหมุนเป็นเกลียวคู่พุ่งขึ้นไปหาบอส","TeamBuff","分","หลังคัตซีนสร้างบอลโคลน 2 ลูกอยู่ในสนาม 8 วิ ทำดาเมจบล็อก 1 และไม่เสียหัวใจเมื่อตก","Clones = 2, Seconds = 8, BlockDmg = 1"),
("CrimsonMoon","CrimsonAvenger","CrimsonMoonfall",200,"Crimson Moonfall","อุกกาบาตจันทราสีเลือด","紅月天墜","C42847","อุกกาบาตสองลูกตกลงกลางสนาม แล้วสายฟ้าฟาดซ้ำลงมาที่จุดตก","Field","月","หลุมอุกกาบาตไฟรัศมี 12 studs นาน 7 วิ บอลทุกคนที่ผ่านเร็ว x1.3 และบล็อกในหลุมรับดาเมจ 1/วิ","Radius = 12, TickDmg = 1, Seconds = 7, SpeedMult = 1.3, SurgeSeconds = 0.6"),
("BlindfoldMage","PinkBrawler","PerfectLesson",100,"Perfect Lesson","บทเรียนสมบูรณ์แบบ","完璧の教え","B45CFF","ศิษย์ชกบอสจนเกิดประกายดำ แล้วพลังม่วงของอาจารย์ซ้ำลงที่จุดเดิม","TeamBuff","黒","ทุกครั้งที่บอลของใครก็ตามชนบอสภายใน 8 วิ เกิดหมัดสะท้อนใส่บอสเพิ่ม 60 ดาเมจ (สูงสุด 8 ครั้ง)","Seconds = 8, Hits = 8, Dmg = 60"),
("BlindfoldMage","HauntedSwordsman","RingCovenant",160,"Ring Domain Covenant","พันธสัญญาอาณาเขตแหวน","指輪領域盟約","8B6CE8","อาณาเขตสีม่วงคลุมสนาม ดาบวิญญาณหกเล่มปักลงพื้น วิญญาณผู้พิทักษ์ฟันผ่านบอส","Refund","剣","ดาบวิญญาณ 6 เล่มปักสนามนาน 12 วิ บอลของทุกคนเก็บได้ เล่มละ 50 ดาเมจบอส + คืนพลังงาน 10 ให้คนเก็บ","Swords = 6, Seconds = 12, Reach = 4, Dmg = 50, Energy = 10"),
("HauntedSwordsman","ShadowSummoner","SpiritParade",120,"Spirit Parade","ขบวนร้อยอสูร","百鬼夜行","9682E0","วิญญาณและสัตว์เงาวิ่งเป็นขบวนจากล่างขึ้นบนของสนาม กวาดทางไปถึงบอส","TeamBuff","輪","กงล้อผู้พิทักษ์เฝ้าหน้าโล่ 10 วิ ช่วยรับบอลที่กำลังจะตกได้ 2 ครั้งแล้วส่งกลับขึ้นไป","Seconds = 10, Saves = 2"),
("CurseTyrant","PolearmFighter","RicochetCross",140,"Ricochet Cross Slash","ฟันไขว้ใบมีดสะท้อน","跳刃十字斬","D6384C","ทั้งสองกลายเป็นใบมีด กระดอนระหว่างกำแพงสนามข้างละสี่ครั้ง ทิ้งรอยฟันไขว้ไว้","Field","斬","รอยฟันไขว้ 4 จุดค้างบนสนาม 8 วิ บอลที่ผ่านจุดรอยฟันจะฟันบล็อกรอบตัวรัศมี 6 studs ดาเมจ 1","Marks = 4, Seconds = 8, Reach = 5, Radius = 6, Dmg = 1, Cooldown = 0.4"),
]
edit('Shared/Fusion.luau',[
("Fusion.WAVE = 2 --","Fusion.WAVE = 3 --"),
("			Params = { Blocks = 6, SkillVuln = 0.20, Seconds = 8 },\n		},\n	},\n","			Params = { Blocks = 6, SkillVuln = 0.20, Seconds = 8 },\n		},\n	},\n	-- wave 3: Leaf Village and Curse Wardens\n"+"".join(pair(*p) for p in P)),
])

edit('Server/FusionSpecials.luau',[
('local PRESSED, CRACKED, FLAME = Color3.fromHex("C4202A"), Color3.fromHex("E0A02C"), Color3.fromHex("2ED1A0")\n',
'''local PRESSED, CRACKED, FLAME = Color3.fromHex("C4202A"), Color3.fromHex("E0A02C"), Color3.fromHex("2ED1A0")
local ECHO_DELAY = 0.22 -- the echo punch lands this long after the ball
local SAVE_REST = 1 -- seconds before the wheel catches the same ball again: one save for one drop
-- where swords and slashes stand; with fewer of them the first ones are used
local SWORD_SPOTS = { { -8, 8 }, { 8, 8 }, { -18, 16 }, { 18, 16 }, { -27, -8 }, { 27, -8 } } -- the open street and the lanes beside the blocks
local MARK_SPOTS = { { -13, -2 }, { 13, -12 }, { 13, -2 }, { -13, -12 } } -- among the blocks
'''),
('''	look: string?, -- the picture, when it is not the plain one of its kind
	hurt: Hurt?,
}
''','''	look: string?, -- the picture, when it is not the plain one of its kind
	surge: number?, -- how much faster a ball flies that was in here, for `surgeFor` seconds
	surgeFor: number?,
	hurt: Hurt?,
}
type Spot = { id: string, x: number, z: number, readyAt: number }
-- something that stands on several spots until its time is up; `use` returns true when a spot is used up
type Stand = { spots: { [number]: Spot }, untilT: number, reach: number, kind: string, color: Color3, use: (spot: Spot, ball: any, now: number) -> boolean }
'''),
('''	pulseAt: number,
	nextId: number,
}
''','''	echo: { untilT: number, left: number, dmg: number, color: Color3 }?, -- PerfectLesson
	guard: { untilT: number, left: number, color: Color3 }?, -- SpiritParade
	stands: { [string]: Stand }, -- RingCovenant, RicochetCross
	pulseAt: number,
	nextId: number,
}
'''),
('bossDebuffs = {}, pulseAt = 0','bossDebuffs = {}, stands = {}, pulseAt = 0'),
('''-- The fusion of `pair` has landed. `baseScale`''','''------------------------------------------------------------------ wave 3
-- Two copies thrown in from the balls of those who made them. Losing one costs nothing.
function acts.TwinSpiral(e, _, pair, members, scale)
	local p = pair.Special.Params
	local n = countOf(p.Clones, scale)
	for i = 1, n do
		local owner = members[(i - 1) % #members + 1]
		local from = e:GetPrimaryBall(owner)
		local side = i % 2 == 1 and -1 or 1
		local x = math.clamp((from and from.x or 0) + side * 4, -e.halfWidth + 3, e.halfWidth - 3)
		local z = math.clamp(from and from.z or 16, -e.halfDepth + 3, GameConfig.PADDLE_Z - 6)
		local clone = e:CreateBall(x, z, side * 0.45, -1, true, owner, e.clock:Now() + p.Seconds * scale, pair.Color)
		if clone then
			clone.fusionBlockDmg = p.BlockDmg
			fx(e, "fusionClone", x, z, pair.Color, { Radius = 6 })
		end
	end
end

function acts.CrimsonMoonfall(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	addZone(e, st, {
		kind = "Field", id = "", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionCrater",
		untilT = now + p.Seconds * scale, bonus = 0, tick = p.TickDmg, tickAt = now + 1, surge = p.SpeedMult, surgeFor = p.SurgeSeconds, hurt = hurt,
	})
end

function acts.PerfectLesson(e, st, pair, _, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local old = st.echo
	local live = old and now < old.untilT and old or { untilT = 0, left = 0, dmg = 0, color = pair.Color }
	st.echo = {
		untilT = math.max(live.untilT, now + p.Seconds * scale), left = math.max(live.left, countOf(p.Hits, scale)),
		dmg = math.max(live.dmg, math.floor(p.Dmg * scale + 0.5)), color = pair.Color,
	}
	for _, ball in e.balls do
		fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
	end
end

-- Puts something on the first `n` places, or keeps what still stands there and gives it more time.
local function setStand(e: any, st: State, key: string, places: { { number } }, n: number, stand: Stand)
	local old = st.stands[key]
	if old and e.clock:Now() < old.untilT then
		stand.spots, stand.untilT = old.spots, math.max(old.untilT, stand.untilT)
	end
	st.stands[key] = stand
	for i = 1, math.min(n, #places) do
		if not stand.spots[i] then
			st.nextId += 1
			stand.spots[i] = { id = key .. st.nextId, x = places[i][1], z = places[i][2], readyAt = 0 }
		end
	end
	for _, spot in stand.spots do
		fx(e, stand.kind, spot.x, spot.z, stand.color, { Id = spot.id })
	end
end

function acts.RingCovenant(e, st, pair, _, scale)
	local p = pair.Special.Params
	local dmg, energy = math.floor(p.Dmg * scale + 0.5), math.floor(p.Energy * scale + 0.5)
	setStand(e, st, "Sword", SWORD_SPOTS, countOf(p.Swords, scale), {
		spots = {}, untilT = e.clock:Now() + p.Seconds * scale, reach = p.Reach, kind = "fusionSword", color = pair.Color,
		use = function(spot, ball)
			local pState = ball.owner and e.playerStates[ball.owner]
			if pState then
				pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + energy)
			end
			fx(e, "fusionSwordCut", spot.x, spot.z, pair.Color, { Id = spot.id, To = BOSS })
			e.callbacks.onBossDamaged(dmg, ball.owner, BOSS + Vector3.new(0, 8, 0))
			return true
		end,
	})
end

function acts.SpiritParade(e, st, pair, _, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local old = st.guard
	local live = old and now < old.untilT and old or { untilT = 0, left = 0 }
	st.guard = { untilT = math.max(live.untilT, now + p.Seconds * scale), left = math.max(live.left, countOf(p.Saves, scale)), color = pair.Color }
end

function acts.RicochetCross(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	setStand(e, st, "Mark", MARK_SPOTS, countOf(p.Marks, scale), {
		spots = {}, untilT = e.clock:Now() + p.Seconds * scale, reach = p.Reach, kind = "fusionSlashMark", color = pair.Color,
		use = function(spot, ball, now)
			spot.readyAt = now + p.Cooldown
			local x, z = ball.x, ball.z
			fx(e, "fusionCross", x, z, pair.Color, { Radius = p.Radius })
			for _, b in standing(e) do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= p.Radius ^ 2 then
					hurt(b, p.Dmg)
				end
			end
			return false
		end,
	})
end

-- The fusion of `pair` has landed. `baseScale`'''),
('''			if pulse then
				show(engine, zone)
			end
		end
	end
	mend(engine, now)
''','''			if zone.surge then
				for _, ball in engine.balls do
					if (ball.x - zone.x) ^ 2 + (ball.z - zone.z) ^ 2 <= zone.size ^ 2 then
						ball.fusionSurge, ball.fusionSurgeUntil = zone.surge, now + (zone.surgeFor or 0)
					end
				end
			end
			if pulse then
				show(engine, zone)
			end
		end
	end
	for key, stand in st.stands do
		if now >= stand.untilT or next(stand.spots) == nil then
			st.stands[key] = nil
			continue
		end
		for i, spot in stand.spots do
			for _, ball in engine.balls do
				if now >= spot.readyAt and (ball.x - spot.x) ^ 2 + (ball.z - spot.z) ^ 2 <= stand.reach ^ 2 then
					local spent = stand.use(spot, ball, now)
					if not engine.running then
						return
					elseif spent then
						stand.spots[i] = nil
						break
					end
				end
			end
			if pulse and stand.spots[i] then
				fx(engine, stand.kind, spot.x, spot.z, stand.color, { Id = spot.id })
			end
		end
	end
	local echo, guard = st.echo, st.guard
	if echo and (now >= echo.untilT or echo.left <= 0) then
		st.echo, echo = nil, nil
	end
	if guard and (now >= guard.untilT or guard.left <= 0) then
		st.guard, guard = nil, nil
	end
	if pulse and echo then
		fx(engine, "fusionMark", BOSS.X - engine.arenaOrigin.X, BOSS.Z - engine.arenaOrigin.Z, echo.color, { Id = "BossEcho", Radius = 9 })
	end
	if pulse and guard then
		fx(engine, "fusionWheel", 0, GameConfig.LOSE_Z - 1.5, guard.color, { Id = "GuardWheel", Width = engine.halfWidth * 2, Left = guard.left })
	end
	mend(engine, now)
'''),
('''			ball.fusionFireUntil, ball.fusionPierceUntil = nil, nil
''','''			ball.fusionFireUntil, ball.fusionPierceUntil, ball.fusionSurgeUntil = nil, nil, nil
'''),
('''-- How many times as long the boss waits''','''-- A ball has hit the boss: after PerfectLesson a second fist follows it, for as long as there are any left.
function FusionSpecials.OnBossHit(engine: any, ball: any, hitPos: Vector3)
	local st: State? = engine.fusionState
	local echo = st and st.echo
	if not echo or echo.left <= 0 or engine.clock:Now() >= echo.untilT then
		return
	end
	echo.left -= 1
	local dmg, color, attacker = echo.dmg, echo.color, ball.lastHitBy
	engine.clock:After(ECHO_DELAY, function() -- no cast: it waits through a cutscene
		if engine.running then
			fx(engine, "fusionEcho", hitPos.X - engine.arenaOrigin.X, hitPos.Z - engine.arenaOrigin.Z, color, { Radius = 7 })
			engine.callbacks.onBossDamaged(dmg, attacker, hitPos)
		end
	end)
end

-- A ball is about to be lost behind the shields: true when SpiritParade's wheel catches it. The engine sends it back up.
function FusionSpecials.CheckSave(engine: any, ball: any): boolean
	local st: State? = engine.fusionState
	local guard = st and st.guard
	local now = engine.clock:Now()
	if not guard or guard.left <= 0 or now >= guard.untilT or ball.fusionSavedAt and now - ball.fusionSavedAt < SAVE_REST then
		return false
	end
	guard.left -= 1
	ball.fusionSavedAt = now
	fx(engine, "fusionWheelSave", ball.x, ball.z, guard.color, { Radius = 9, Last = guard.left <= 0 })
	return true
end

-- A ball that came through the crater flies faster for a moment; the engine keeps its own limit on top.
function FusionSpecials.GetBallSpeedMult(engine: any, ball: any): number
	return ball.fusionSurgeUntil and engine.clock:Now() < ball.fusionSurgeUntil and ball.fusionSurge or 1
end

-- How many times as long the boss waits'''),
])

edit('Server/BreakoutEngine.luau',[
('''	fusionPierceUntil: number?, -- goes through blocks after a pair's fusion
''','''	fusionPierceUntil: number?, -- goes through blocks after a pair's fusion
	fusionSurge: number?, -- faster after a pair's crater, until fusionSurgeUntil
	fusionSurgeUntil: number?,
	fusionSavedAt: number?, -- when a pair's wheel last caught it
	fusionBlockDmg: number?, -- a pair's clone: always this much to a block, whatever its owner's orb does
'''),
('* ball.transformSpeedMult * swapSpeedMult * domeSpeedMult\n','* ball.transformSpeedMult * swapSpeedMult * domeSpeedMult * FusionSpecials.GetBallSpeedMult(self, ball)\n'),
('''					self:SnapBallTowardBoss(ball, 1.1)
					break
				end
''','''					self:SnapBallTowardBoss(ball, 1.1)
					break
				end
				if FusionSpecials.CheckSave(self, ball) then
					ball.z = math.min(ball.z, 36.5)
					self:SnapBallTowardBoss(ball, 1.1)
					break
				end
'''),
('''							local dmg = math.floor(rawStyle) + ((math.random() < (rawStyle - math.floor(rawStyle))) and 1 or 0)
							if HeroPowers.AfterBounce''','''							local dmg = ball.fusionBlockDmg or math.floor(rawStyle) + ((math.random() < (rawStyle - math.floor(rawStyle))) and 1 or 0)
							if HeroPowers.AfterBounce'''),
('''					self.callbacks.onBossDamaged(dmg, ball.lastHitBy, hitPos)
					if not self.running then
						return
					end

					if ball.transformBehavior == "InflatedGiantForm" then''','''					self.callbacks.onBossDamaged(dmg, ball.lastHitBy, hitPos)
					if not self.running then
						return
					end
					FusionSpecials.OnBossHit(self, ball, hitPos)

					if ball.transformBehavior == "InflatedGiantForm" then'''),
])

edit('Client/FusionShow.luau',[
('''	-- wave 2 has a module of its own and borrows what every scene here shares
''','''	-- the later waves have modules of their own and borrow what every scene here shares; W2 adds its paint to `stage`
'''),
('''		scenes[id] = scene
	end
	return scenes
''','''		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW3"))(kit, stage) do
		scenes[id] = scene
	end
	return scenes
'''),
])
edit('Client/FusionShowW2.luau',[
('''	------------------------------------------------------------------ GoldenChampion + CrimsonCaptain: two leaders''','''	-- the paint box, for the waves after this one
	stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.cracks, stage.wave, stage.hold, stage.meet = painted, box, span, hoop, gash, cracks, wave, hold, meet

	------------------------------------------------------------------ GoldenChampion + CrimsonCaptain: two leaders'''),
])

edit('Client/PowerFX.client.luau',[
('''	function kinds.fusionCheer(at, color, d) -- somebody got something out of it
''','''	------------------------------------------------------------------ wave 3
	local Haunted = require(script.Parent:WaitForChild("HauntedProps"))
	local BONE = Color3.fromHex("F1EEE6")
	-- a stroke of paint on the ground or in the air: ink edge, colour, bone-white heart. draw(a, b, w)
	local function stroke(bag: { BasePart }, color: Color3): (Vector3, Vector3, number) -> ()
		local rows = { { box(bag, EDGE, 0), 1.55 }, { box(bag, color, 0), 1 }, { box(bag, BONE, 0), 0.34 } }
		return function(a, b, w)
			for i, l in rows do
				local p, mid = l[1] :: BasePart, V(0, i * 0.05, 0)
				p.Size = V(math.max(0.03, w * (l[2] :: number)), 0.08, (b - a).Magnitude * (1.04 - i * 0.04) + 0.05)
				p.CFrame = CFrame.lookAt((a + b) / 2 + mid, b + mid)
			end
		end
	end
	local function flash(life: number, make: ({ BasePart }) -> ((number) -> ())) -- draw(0..1), then gone
		local bag: { BasePart } = {}
		local draw = make(bag)
		play(life, function(k)
			draw(k)
		end, function()
			for _, p in bag do
				p:Destroy()
			end
		end)
	end

	function kinds.fusionClone(at, color, d) -- a copy steps out of the smoke
		FX.Puffs(up(at, 2), 6, 4, 1.5, WHITE, 0.5, 2)
		celRing(CFrame.new(up(at, 0.5)), 0.6, d.Radius, color, 0.45)
		celStar(up(at, 3), 2.4, WHITE)
		FX.Sound("land", 1.5, 0.9)
	end

	function kinds.fusionCrater(at, color, d) -- where the moon came down
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.26), d.Radius
			local ASH, EMBER, HOT = Color3.fromHex("2A1016"), Color3.fromHex("FF7A2A"), Color3.fromHex("FFD9A0")
			local bowls = { box(bag, ASH, 0.15), box(bag, color:Lerp(EDGE, 0.55), 0.1), box(bag, EMBER, 0.15) }
			for _, q in bowls do
				(q :: Part).Shape = Enum.PartType.Cylinder
			end
			local ink, rim = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", color, 0)
			local stones, fires, rays = {}, {}, {}
			for i = 1, 16 do -- a wall of broken road round it
				local a = i / 16 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
				local q = box(bag, i % 3 == 0 and Color3.fromHex("5A4148") or Color3.fromHex("3B2A32"), 0)
				q.Size = V(rng:NextNumber(1.6, 3), rng:NextNumber(0.8, 1.7), rng:NextNumber(1, 1.7))
				stones[i] = { q = q, cf = CFrame.new(c + V(math.cos(a), 0, math.sin(a)) * r) * A(0, -a + math.pi / 2, 0) * A(rng:NextNumber(0.3, 0.7), 0, rng:NextNumber(-0.2, 0.2)) }
			end
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2 + 0.3
				rays[i] = { draw = stroke(bag, EMBER), dir = V(math.cos(a), 0, math.sin(a)) }
			end
			for i = 1, 10 do
				local a, far = i / 10 * math.pi * 2, i % 2 == 0 and 0.72 or 0.42
				fires[i] = {
					at = c + V(math.cos(a), 0, math.sin(a)) * r * far, h = rng:NextNumber(1.1, 1.9), beat = rng:NextNumber(0, 6),
					outer = mesh(bag, "FX_Flame", i % 3 == 0 and EMBER or color, 0.1), heart = mesh(bag, "FX_Flame", HOT, 0.05),
				}
			end
			return function(k, e)
				for i, q in bowls do
					local w = r * 2 * ({ 1, 0.72, 0.3 + 0.03 * math.sin(e * 5) })[i] * k + 0.05
					q.Size, q.CFrame = V(0.08, w, w), CFrame.new(c + V(0, i * 0.04, 0)) * A(0, 0, math.pi / 2)
				end
				hoop(ink, c + V(0, 0.16, 0), r * k * 1.05, 0.2)
				hoop(rim, c + V(0, 0.22, 0), r * k * 0.97, 0.2)
				for _, s in stones do
					s.q.CFrame = s.cf - V(0, (1 - k) * 2.4, 0)
				end
				for _, q in rays do
					q.draw(c + q.dir * r * 0.18 + V(0, 0.18, 0), c + q.dir * r * (0.2 + 0.65 * k) + V(0, 0.18, 0), 0.34 * k)
				end
				for _, f in fires do
					local h = math.max(0.03, f.h * k * (1 + 0.22 * math.sin(e * 12 + f.beat)))
					f.outer.Size = FLAME * V(0.75 * k + 0.02, h, 0.75 * k + 0.02)
					f.outer.CFrame = CFrame.new(f.at + V(0, f.outer.Size.Y * 0.48, 0)) * A(0, e * 5 + f.beat, 0)
					f.heart.Size = FLAME * V(0.38 * k + 0.02, h * 0.6, 0.38 * k + 0.02)
					f.heart.CFrame = CFrame.new(f.at + V(0, f.heart.Size.Y * 0.48, 0.6)) * A(0, -e * 6 + f.beat, 0)
				end
			end
		end)
	end

	function kinds.fusionEcho(at, color, d) -- the same fist once more, black this time
		local c = up(at, 8)
		flash(0.34, function(bag)
			local arms = {}
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
				arms[i] = { ink = box(bag, BLACK, 0), hot = box(bag, color, 0), way = V(math.cos(a), math.sin(a), 0), bend = rng:NextNumber(-0.7, 0.7) }
			end
			return function(k)
				local far, w = d.Radius * (0.4 + 0.6 * (1 - (1 - k) ^ 3)), 1 - k
				for i, q in arms do
					local a, b = c + q.way * far * 0.25 + V(0, 0, 4), c + (q.way + V(q.bend * -q.way.Y, q.bend * q.way.X, 0)) * far + V(0, 0, 4)
					local cf, len = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
					q.ink.Size, q.ink.CFrame = V(1.1 * w + 0.02, 1.1 * w + 0.02, len), cf
					q.hot.Size, q.hot.CFrame = V(0.42 * w + 0.02, 0.42 * w + 0.02, len * 1.05), cf + V(0, 0, 0.6)
				end
			end
		end)
		celRing(CFrame.new(c + V(0, 0, 3)) * A(math.pi / 2, 0, 0), 1, d.Radius, color, 0.32)
		celStar(c + V(0, 0, 5), d.Radius * 0.55, BLACK)
		celStar(c + V(0, 0, 5.6), d.Radius * 0.36, color:Lerp(WHITE, 0.6))
		FX.Sound("punch", 0.75, 1.1)
		FX.Shake(0.7)
	end

	function kinds.fusionSword(at, color, d) -- one of the covenant's swords, waiting for a ball
		lasting(d.Id, function(bag)
			local m = Instance.new("Model")
			m.Name, m.Parent = "FusionFX", FX.Folder
			table.insert(bag, m :: any)
			local draw = Haunted.Sword(m)
			local ink, rim = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0)
			local c = up(at, 0.3)
			local lean = A(0, rng:NextNumber(0, 6), 0) * A(0.14, 0, 0)
			return function(k, e)
				local drop = math.max(0, 1 - e / 0.22)
				draw(CFrame.new(c + V(0, 5.4 + 24 * drop - 5 * (1 - k) * (e > 0.4 and 1 or 0), 0)) * lean * A(-math.pi / 2, 0, 0), 2.5)
				local r = 2.6 * k * (1 + 0.07 * math.sin(e * 5))
				hoop(ink, c, r * 1.12, -e * 1.5)
				hoop(rim, c + V(0, 0.08, 0), r, e * 1.5)
			end
		end)
	end
	local function out(id: string) -- used up: its picture does not wait
		if seen[id] then
			seen[id] = -math.huge
		end
	end
	function kinds.fusionSwordCut(at, color, d) -- picked up: it leaves for the boss
		out(d.Id)
		local a, b: Vector3 = up(at, 3), up(d.To, 9) + V(0, 0, 6)
		flash(0.4, function(bag)
			local m = Instance.new("Model")
			m.Name, m.Parent = "FusionFX", FX.Folder
			table.insert(bag, m :: any)
			local draw, slash = Haunted.Sword(m), stroke(bag, color)
			return function(k)
				local go = math.min(1, k / 0.45)
				local tip = a:Lerp(b, go * go)
				draw(k < 0.45 and CFrame.lookAt(tip, b + V(0, 0, -0.01)) or nil, 2.6)
				local w = k < 0.45 and 0 or 1.5 * (1 - (k - 0.45) / 0.55)
				slash(b + V(-8, 5, 0), b + V(8, -5, 0) * (w > 0 and 1 or 0), w)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 0.6, 6, color, 0.35)
		celStar(up(at, 3.4), 2.6, BONE)
		FX.Sound("steel", 1.3, 0.9)
		task.delay(0.18, FX.Sound, "slash", 1, 1)
	end

	function kinds.fusionSlashMark(at, color, d) -- a cut that has not closed
		lasting(d.Id, function(bag)
			local c = up(at, 0.32)
			local one, two = stroke(bag, color), stroke(bag, color)
			local ring = mesh(bag, "FX_Ring", color, 0.35)
			return function(k, e)
				local w, l = 0.75 * k * (1 + 0.14 * math.sin(e * 9)), 4.4 * k
				one(c + V(-l, 0, -l * 0.7), c + V(l, 0, l * 0.7), w)
				two(c + V(l, 0.05, -l * 0.7), c + V(-l, 0.05, l * 0.7), w)
				hoop(ring, c, 4.9 * k, e)
			end
		end)
	end
	function kinds.fusionCross(at, color, d) -- and what comes out of it
		local c = up(at, 3.2)
		flash(0.3, function(bag)
			local one, two = stroke(bag, color), stroke(bag, color)
			return function(k)
				local l, w = d.Radius * (0.7 + 0.5 * k), 1.2 * (1 - k * k)
				one(c + V(-l, 0, -l * 0.8), c + V(l, 0, l * 0.8), w)
				two(c + V(l, 0.1, -l * 0.8), c + V(-l, 0.1, l * 0.8), w)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius, color, 0.3)
		FX.Sound("slash", 1.1 + rng:NextNumber(0, 0.3), 0.9)
		FX.Shake(0.3)
	end

	local function wheelAt(bag: { BasePart }, color: Color3): (Vector3, number, number) -> () -- eight spokes, lying flat
		local ink, rim, hub = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0), mesh(bag, "FX_Ring", BONE, 0)
		local spokes, knobs = {}, {}
		for i = 1, 4 do
			spokes[i] = stroke(bag, color)
		end
		for i = 1, 8 do
			knobs[i] = box(bag, i % 2 == 0 and BONE or color, 0)
		end
		return function(c, r, turn)
			hoop(ink, c, r * 1.05, turn)
			hoop(rim, c + V(0, 0.1, 0), r * 0.97, turn)
			hoop(hub, c + V(0, 0.34, 0), r * 0.3, -turn)
			for i, draw in spokes do
				local a = turn + i / 4 * math.pi
				local way = V(math.cos(a), 0, math.sin(a)) * r * 0.98
				draw(c - way + V(0, 0.12, 0), c + way + V(0, 0.12, 0), 0.075 * r)
			end
			for i, q in knobs do
				local a = turn + i / 8 * math.pi * 2
				q.Size = V(0.2, 0.09, 0.2) * r
				q.CFrame = CFrame.new(c + V(math.cos(a), 0.05, math.sin(a)) * r * 1.08) * A(0, -a + math.pi / 4, 0)
			end
		end
	end
	function kinds.fusionWheel(at, color, d) -- the guardian behind the shields: a line that will not let a ball through
		lasting(d.Id, function(bag)
			local c, half = up(at, 0.35), d.Width / 2
			local line, wheel = stroke(bag, color), wheelAt(bag, color)
			return function(k, e)
				line(c - V(half * k, 0, 0), c + V(half * k, 0, 0), 0.4 * k)
				local step = math.floor(e / 0.6) + math.min(1, (e % 0.6) / 0.14) -- it clicks round, an eighth at a time
				wheel(c + V(0, 0.2, 0), 3.4 * k, step * math.pi / 4)
			end
		end)
	end
	function kinds.fusionWheelSave(at, color, d)
		if d.Last then
			out("GuardWheel")
		end
		flash(0.55, function(bag)
			local wheel = wheelAt(bag, color)
			return function(k)
				wheel(up(at, 1), d.Radius * (0.35 + 0.65 * (1 - (1 - k) ^ 3)) * (1 - math.max(0, k - 0.7) / 0.3), k * math.pi)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius * 1.2, color, 0.45)
		celStar(up(at, 4), d.Radius * 0.4, WHITE)
		FX.Sound("tick", 0.6, 1.8)
		FX.Sound("steel", 0.8, 1)
		FX.Shake(0.8)
	end

	function kinds.fusionCheer(at, color, d) -- somebody got something out of it
'''),
])
