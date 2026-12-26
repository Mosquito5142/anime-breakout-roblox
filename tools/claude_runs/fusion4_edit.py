"""fusion4_edit.py - the edits of Fusion Wave 4 to the existing scripts in src (each one must match exactly once)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/'
def edit(f,pairs):
    s=open(R+f,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(R+f,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s); print(f,len(pairs))
def pair(a,b,id,bonus,name,th,kanji,color,desc,kind,icon,text,params):
    return f'''	{{
		A = "{a}", B = "{b}", Id = "{id}", Scene = "{id}", Wave = 4, Bonus = {bonus},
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
("GreenHeir","BlastHothead","GaleBlast",80,"Gale Blast Combo","ลมหมัดระเบิดลูกโซ่","烈風爆破","FF7A28","วางระเบิดบนบล็อก 5 จุด แล้วลมหมัดพัดชนวนให้ระเบิดต่อกันเป็นทอด","ArmorBreak","爆","ระเบิดลูกโซ่สูงสุด 5 จุด รัศมี 7 studs ทำลายบล็อกและ Armored ทุกก้อนในรัศมีทันที","Blasts = 5, Radius = 7, Dmg = 3, Gap = 0.12"),
("FrostfireProdigy","BlastHothead","FlashFreeze",100,"Flash Freeze Burst","แช่แข็งระเบิดฉับพลัน","氷爆一閃","78D0FF","น้ำแข็งคลุมบล็อกครึ่งสนาม แล้วระเบิดความร้อนทำให้ทุกก้อนที่แข็งแตกพร้อมกัน","BossDebuff","凍","แช่แข็งบล็อกครึ่งสนาม (ฝั่งที่มีบล็อกมากกว่า) นาน 4 วิ แล้วแตกพร้อมกันรวม Armored + บอสเรียกลูกน้อง/สิ่งกีดขวางช้าลง 50% นาน 8 วิ","Seconds = 4, SummonSlow = 0.5, BossSeconds = 8"),
("FrostfireProdigy","SnowMaiden","ZeroFlameWaltz",120,"Zero Flame Waltz","ระบำเปลวไฟศูนย์องศา","零度炎舞","AEE4FF","บอลหนึ่งลุกไฟ อีกลูกเป็นน้ำแข็ง เต้นวนสลับกันเป็นเลขแปดทั่วสนาม","ArmorBreak","零","ช็อกอุณหภูมิทำลายบล็อกที่โดนทั้งน้ำแข็งและไฟทันทีรวม Armored + สร้างทางน้ำแข็งลื่น 2 เส้น บอลที่ผ่านเร็ว x1.25 นาน 6 วิ","Width = 5, LaneX = 12, LaneWidth = 5, Seconds = 6, SpeedMult = 1.25, SurgeSeconds = 0.6"),
("CheckeredBlade","SleepyThunder","ThunderWaterWyrm",120,"Thunder Water Wyrm","มังกรสายน้ำอัสนี","雷水龍","40B8D8","มังกรน้ำกับมังกรสายฟ้าพันกัน วิ่งซิกแซกจากล่างขึ้นบนของสนาม","Field","龍","ทางน้ำคดเคี้ยวกว้าง 5 studs นาน 8 วิ บอลที่ผ่านทางน้ำจะปล่อยสายฟ้ากระโดดใส่บล็อกใกล้สุด 3 ก้อน ก้อนละ 1 ดาเมจ","Width = 5, Seconds = 8, Bolts = 3, Dmg = 1, Cooldown = 0.45"),
]
edit('Shared/Fusion.luau',[
("Fusion.WAVE = 3 --","Fusion.WAVE = 4 --"),
("			Params = { Marks = 4, Seconds = 8, Reach = 5, Radius = 6, Dmg = 1, Cooldown = 0.4 },\n		},\n	},\n","			Params = { Marks = 4, Seconds = 8, Reach = 5, Radius = 6, Dmg = 1, Cooldown = 0.4 },\n		},\n	},\n	-- wave 4: Hero Academy, ice and fire, Blade Corps\n"+"".join(pair(*p) for p in P)),
('''-- How much of an element's effect there is: two of a kind make it half as big again.
''','''-- Two ways over the street that the server measures and the client draws, in arena coordinates.
-- ZeroFlameWaltz: once round a lying figure eight over the block field, u = 0..1, the right loop first.
function Fusion.Waltz(u: number): (number, number)
	local a = u * 2 * math.pi
	return 22 * math.sin(a), -10 - 8.5 * math.sin(2 * a)
end
-- ThunderWaterWyrm: the middle of the winding water at z, and how steeply it runs sideways there.
Fusion.RIVER_REACH = 30 -- from -30 to 30
function Fusion.River(z: number): (number, number)
	local a = (z + 10) * 0.16
	return 9 * math.sin(a), 9 * 0.16 * math.cos(a)
end

-- How much of an element's effect there is: two of a kind make it half as big again.
'''),
])
edit('Server/BreakoutEngine.luau',[
("	fusionSavedAt: number?, -- when a pair's wheel last caught it\n","	fusionSavedAt: number?, -- when a pair's wheel last caught it\n	fusionWetAt: number?, -- when it last let lightning out of a pair's water\n"),
])
edit('Server/BossAI.luau',[
("""	if self.attackIndex % 2 == 0 then
		self:ThrowCars(""","""	if self.attackIndex % 2 == 0 then
		self.carsDue += 1 / FusionSpecials.GetSummonCadenceMult(self.engine) -- held back by a fusion, it is every second time only
	end
	if self.carsDue >= 1 then
		self.carsDue = 0
		self:ThrowCars("""),
("	self.attackIndex = 0\n","	self.attackIndex = 0\n	self.carsDue = 0 -- a throw of cars comes when this reaches 1\n"),
])
edit('Server/Shirogane.luau',[
('local BossAI = require(script.Parent:WaitForChild("BossAI"))\n','local BossAI = require(script.Parent:WaitForChild("BossAI"))\nlocal FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))\n'),
("""	if self.running then
		self:StepCurses()
		self:StepScenes()
""","""	if self.running then
		self:HoldSummons(dt)
		self:StepCurses()
		self:StepScenes()
"""),
("------------------------------------------------------------------ props\n","""-- Frozen by a fusion (FlashFreeze), the next helper and the next props come closer more slowly than time passes.
function Shirogane:HoldSummons(dt: number)
	local held = dt * (1 - 1 / FusionSpecials.GetSummonCadenceMult(self.engine))
	if held > 0 then
		self.nextVisitAt += held
		self.nextSummonAt += held
		self.lastSummonAt += held
	end
end

------------------------------------------------------------------ props
"""),
])
edit('Client/FusionShow.luau',[
("""	for id, scene in require(script.Parent:WaitForChild("FusionShowW3"))(kit, stage) do
		scenes[id] = scene
	end
""","""	for id, scene in require(script.Parent:WaitForChild("FusionShowW3"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW4"))(kit, stage) do
		scenes[id] = scene
	end
"""),
])
edit('Server/FusionSpecials.luau',[
('local ECHO_DELAY = 0.22','local ICED = Color3.fromHex("A6E6FF") -- a block FlashFreeze holds\nlocal WALTZ_STEPS, WALTZ_STEP = 36, 0.025 -- the figure eight goes over the field in this many steps, seconds apart\nlocal ECHO_DELAY = 0.22'),
('''	Stagger = { color = Color3.fromHex("FFB833"), radius = 13 },
''','''	Stagger = { color = Color3.fromHex("FFB833"), radius = 13 },
	Summon = { color = Color3.fromHex("78D0FF"), radius = 14 },
'''),
('''	kind: string, -- "Lane" or "Field"
''','''	kind: string, -- "Lane", "Field" or "River" (the winding water, Fusion.River)
'''),
('''	surgeFor: number?,
	hurt: Hurt?,
''','''	surgeFor: number?,
	zap: { bolts: number, dmg: number, rest: number }?, -- a ball in here sends lightning into the nearest blocks, every `rest` seconds
	key: string?, -- stands in one place only: once more gives it more time instead of a second one
	hurt: Hurt?,
'''),
('''type Spot = {''','''type Ice = { id: string, side: number, blocks: { any }, untilT: number, color: Color3, hurt: Hurt }
type Spot = {'''),
('''-- Vuln, Slow, SkillVuln, Stagger
''','''-- Vuln, Slow, SkillVuln, Stagger, Summon
''') if False else ('''	bossDebuffs: { [string]: Slot }, -- Vuln, Slow, SkillVuln, Stagger
''','''	bossDebuffs: { [string]: Slot }, -- Vuln, Slow, SkillVuln, Stagger, Summon
	ices: { Ice }, -- FlashFreeze: halves of the field that will burst
'''),
('stands = {}, pulseAt = 0','stands = {}, ices = {}, pulseAt = 0'),
('''local function inside(zone: Zone, block: any): boolean
	if zone.kind == "Lane" then
		return math.abs(block.x - zone.x) < zone.size / 2 + block.halfW
	end
	return (block.x - zone.x) ^ 2 + (block.z - zone.z) ^ 2 <= zone.size ^ 2
end
''','''local function covers(zone: Zone, x: number, z: number, half: number): boolean
	if zone.kind == "Lane" then
		return math.abs(x - zone.x) < zone.size / 2 + half
	elseif zone.kind == "River" then
		local mid, slope = Fusion.River(z)
		return math.abs(z) <= Fusion.RIVER_REACH and math.abs(x - mid) <= zone.size / 2 * math.sqrt(1 + slope * slope) + half
	end
	return (x - zone.x) ^ 2 + (z - zone.z) ^ 2 <= zone.size ^ 2
end
local function inside(zone: Zone, block: any): boolean
	return covers(zone, block.x, block.z, block.halfW)
end
'''),
('''		fx(e, "fusionLane", zone.x, zone.z, zone.color, more)
	else
''','''		fx(e, zone.look or "fusionLane", zone.x, zone.z, zone.color, more)
	elseif zone.kind == "River" then
		more.Width = zone.size
		fx(e, zone.look or "fusionRiver", 0, 0, zone.color, more)
	else
'''),
('''local function addZone(e: any, st: State, zone: Zone)
''','''local function addZone(e: any, st: State, zone: Zone)
	for _, old in st.zones do
		if zone.key and old.key == zone.key and e.clock:Now() < old.untilT then
			old.untilT = math.max(old.untilT, zone.untilT)
			show(e, old)
			return
		end
	end
'''),
('''-- The fusion of `pair` has landed.''','''------------------------------------------------------------------ wave 4
-- Breaks a block whatever it is made of. A ward would swallow the whole blow, so it goes first.
local function shatter(e: any, block: any, hurt: Hurt)
	if block.destroyed then
		return
	end
	if block.ward then
		e:SetWard(block, false)
	end
	hurt(block, EVERYTHING)
end

-- The block whose blast is worth most: armour counts three times, for itself as well as round about it.
local function ripest(e: any, radius: number): any?
	local list = standing(e)
	local best: any, most = nil, 0
	for _, b in list do
		local worthIt = armored(b) and 3 or 0
		for _, o in list do
			if (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2 <= radius * radius then
				worthIt += armored(o) and 3 or 1
			end
		end
		if worthIt > most then
			best, most = b, worthIt
		end
	end
	return best
end

-- One after another, each where the most is left standing by then. No cast: they go off once the scene is over.
function acts.GaleBlast(e, _, pair, _, scale, hurt)
	local p = pair.Special.Params
	for i = 1, countOf(p.Blasts, scale) do
		e.clock:After((i - 1) * p.Gap, function()
			local at = e.running and ripest(e, p.Radius)
			if not at then
				return
			end
			local x, z = at.x, at.z
			fx(e, "fusionBoom", x, z, pair.Color, { Radius = p.Radius })
			for _, b in standing(e) do
				if (b.x - x) ^ 2 + (b.z - z) ^ 2 <= p.Radius ^ 2 then
					if armored(b) then
						shatter(e, b, hurt)
					else
						hurt(b, p.Dmg)
					end
				end
			end
		end)
	end
end

function acts.FlashFreeze(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local halves: { [number]: { any } } = { [-1] = {}, [1] = {} }
	for _, b in standing(e) do
		if not b.fusionIced then
			table.insert(halves[b.x > 0 and 1 or -1], b)
		end
	end
	local side = #halves[1] > #halves[-1] and 1 or -1
	if #halves[side] > 0 then
		for _, b in halves[side] do
			b.fusionIced = true
			tint(b, ICED)
		end
		st.nextId += 1
		local ice: Ice = { id = `Ice{st.nextId}`, side = side, blocks = halves[side], untilT = now + p.Seconds * scale, color = pair.Color, hurt = hurt }
		table.insert(st.ices, ice)
		fx(e, "fusionFrost", side * e.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, Width = e.halfWidth, Side = side })
	end
	raise(st.bossDebuffs, "Summon", p.SummonSlow, now, p.BossSeconds * scale)
end

-- All of it at the same moment.
local function burstIce(e: any, ice: Ice)
	local at = {}
	for _, b in ice.blocks do
		if not b.destroyed then
			table.insert(at, Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z))
		end
	end
	fx(e, "fusionShatter", ice.side * e.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, At = at, Radius = e.halfWidth / 2 })
	for _, b in ice.blocks do
		shatter(e, b, ice.hurt)
		if not e.running then
			return
		end
	end
end

function acts.ZeroFlameWaltz(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	local steps, near = countOf(WALTZ_STEPS, scale), (p.Width / 2) ^ 2
	for i = 1, steps do -- no cast: the street sees them dance past after the scene
		e.clock:After((i - 1) * WALTZ_STEP, function()
			if not e.running then
				return
			end
			if i == 1 then
				fx(e, "fusionWaltz", 0, MIDDLE_Z, pair.Color, { Share = steps / WALTZ_STEPS, Time = steps * WALTZ_STEP, Width = p.Width })
			end
			local x, z = Fusion.Waltz((i - 0.5) / WALTZ_STEPS)
			for _, b in standing(e) do
				local dx, dz = math.max(0, math.abs(b.x - x) - b.halfW), math.max(0, math.abs(b.z - z) - b.halfD)
				if dx * dx + dz * dz <= near then
					fx(e, "fusionGlint", b.x, b.z, pair.Color, { Radius = 3 })
					shatter(e, b, hurt)
				end
			end
		end)
	end
	for _, x in { -p.LaneX, p.LaneX } do
		addZone(e, st, {
			kind = "Lane", id = "", key = `IceLane{x}`, look = "fusionIceLane", x = x, z = e.halfDepth - 8, size = p.LaneWidth, color = pair.Color,
			untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, surge = p.SpeedMult, surgeFor = p.SurgeSeconds,
		})
	end
end

function acts.ThunderWaterWyrm(e, st, pair, _, scale, hurt)
	local p = pair.Special.Params
	addZone(e, st, {
		kind = "River", id = "", key = "River", x = 0, z = 0, size = p.Width, color = pair.Color,
		untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, hurt = hurt,
		zap = { bolts = countOf(p.Bolts, scale), dmg = p.Dmg, rest = p.Cooldown },
	})
end

-- Lightning from a wet ball into the blocks nearest to it. Never into the boss.
local function zap(e: any, zone: Zone, ball: any, now: number)
	local how, list = zone.zap, standing(e)
	if not how or not zone.hurt or #list == 0 or now < (ball.fusionWetAt or -math.huge) + how.rest then
		return
	end
	ball.fusionWetAt = now
	local x, z = ball.x, ball.z
	table.sort(list, function(a, b)
		local da, db = (a.x - x) ^ 2 + (a.z - z) ^ 2, (b.x - x) ^ 2 + (b.z - z) ^ 2
		return da ~= db and da < db or da == db and a.id < b.id
	end)
	for i = 1, math.min(how.bolts, #list) do
		local b = list[i]
		fx(e, "fusionBolt", x, z, zone.color, { To = Vector3.new(e.arenaOrigin.X + b.x, e.arenaOrigin.Y, e.arenaOrigin.Z + b.z), First = i == 1 })
		zone.hurt(b, how.dmg)
	end
end

-- The fusion of `pair` has landed.'''),
('''-- Cracks close when their time is up; `now` = math.huge closes all of them.
local function mend(''','''-- Cracks close when their time is up; `now` = math.huge closes all of them.
local function thaw(st: State) -- the ice goes without a burst
	for _, ice in st.ices do
		for _, b in ice.blocks do
			b.fusionIced = nil
			if not b.destroyed and b.part and b.part:GetAttribute("PowerTint") == ICED then
				b.part:SetAttribute("PowerTint", nil)
			end
		end
	end
	table.clear(st.ices)
end
local function mend('''),
('''					if (ball.x - zone.x) ^ 2 + (ball.z - zone.z) ^ 2 <= zone.size ^ 2 then
						ball.fireBuffUntil''','''					if covers(zone, ball.x, ball.z, 0) then
						ball.fireBuffUntil'''),
('''					if (ball.x - zone.x) ^ 2 + (ball.z - zone.z) ^ 2 <= zone.size ^ 2 then
						ball.fusionSurge, ball.fusionSurgeUntil = zone.surge, now + (zone.surgeFor or 0)
					end
				end
			end
''','''					if covers(zone, ball.x, ball.z, 0) then
						local live = ball.fusionSurgeUntil and now < ball.fusionSurgeUntil and ball.fusionSurge or 1
						ball.fusionSurge, ball.fusionSurgeUntil = math.max(live, zone.surge), now + (zone.surgeFor or 0)
					end
				end
			end
			if zone.zap then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						zap(engine, zone, ball, now)
					end
				end
				if not engine.running then
					return
				end
			end
'''),
('''	for key, stand in st.stands do
''','''	for i = #st.ices, 1, -1 do
		local ice = st.ices[i]
		if now >= ice.untilT then
			table.remove(st.ices, i)
			burstIce(engine, ice)
			if not engine.running then
				return
			end
		elseif pulse then
			fx(engine, "fusionFrost", ice.side * engine.halfWidth / 2, MIDDLE_Z, ice.color, { Id = ice.id, Width = engine.halfWidth, Side = ice.side })
			for _, b in ice.blocks do -- another power's colour may have come and gone
				if not b.destroyed and b.part:GetAttribute("PowerTint") == nil then
					tint(b, ICED)
				end
			end
		end
	end
	for key, stand in st.stands do
'''),
('''		mend(engine, math.huge)
		for''','''		mend(engine, math.huge)
		thaw(engine.fusionState)
		for'''),
('''ball.fusionSurgeUntil = nil, nil, nil
''','''ball.fusionSurgeUntil, ball.fusionWetAt = nil, nil, nil, nil
'''),
('''function FusionSpecials.IsCracked(''','''-- How many times as long he takes to call helpers, props and cars.
function FusionSpecials.GetSummonCadenceMult(engine: any): number
	return 1 / (1 - (read(engine, "bossDebuffs", "Summon") or 0))
end

function FusionSpecials.IsCracked('''),
])
