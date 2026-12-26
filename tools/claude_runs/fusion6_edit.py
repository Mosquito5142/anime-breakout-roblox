"""fusion6_edit.py - Wave 6: data in Shared/Fusion, server specials, hooks in the engine and the bosses. Run once on the Wave 5 sources."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/'
files={}
def rep(f,a,b,n=1):
    s=files.get(f) or open(R+f,encoding='utf8',newline='').read()
    crlf='\r\n' in s; s=s.replace('\r\n','\n')
    assert s.count(a)==n,(f,s.count(a),a[:80]); s=s.replace(a,b); files[f]=s.replace('\n','\r\n') if crlf else s
F='Shared/Fusion.luau'
rep(F,'Fusion.WAVE = 5 --','Fusion.WAVE = 6 --')
def pair(a,b,i,bonus,en,th,kj,col,desc,kind,icon,text,params):
    return f'''	{{
		A = "{a}", B = "{b}", Id = "{i}", Scene = "{i}", Wave = 6, Bonus = {bonus},
		Name = "{en}", NameEn = "{en}", NameTh = "{th}", Kanji = "{kj}", Color = hex("{col}"),
		Desc = "{desc}",
		Special = {{
			Kind = "{kind}", Icon = "{icon}",
			Text = "{text}",
			Params = {{ {params} }},
		}},
	}},
'''
new='	-- wave 6: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers\n'+''.join([
pair("OrangeReaper","SnowMaiden","EclipseSnow",140,"Eclipse Snow Moon","จันทราดับแดนหิมะ","月蝕雪月","78B4F0","พระจันทร์ดับดวงขึ้นเหนือสนาม หิมะตก แล้วคลื่นจันทร์เสี้ยวสีดำกวาดผ่าน","Field","雪","แดนหิมะจันทรา 8 วิ ชะลอสิ่งกีดขวาง/ท่าบอส และบอลทุกคนทำดาเมจบล็อกเพิ่ม +1","Seconds = 8, Slow = 0.3, BonusBlockDmg = 1"),
pair("OrangeReaper","GoldenDancer","GoldenEclipse",120,"Golden Eclipse Dance","ระบำจันทราสีทอง","黄金月蝕舞","F2C85B","สองลูกเต้นเป็นวง ฟันเป็นเส้นแสงสีทองสลับดำทั่วสนาม","Field","舞","ทุก 1.5 วิ นาน 9 วิ เกิดเส้นแสงฟันตัดแถวที่มีบล็อกมากที่สุด (ดาเมจ 3) และแต่ละบล็อกที่โดนคืนพลังงาน 2 ให้เจ้าของท่าคู่","Seconds = 9, Every = 1.5, Dmg = 3, Energy = 2"),
pair("SpinningCaptain","WallBreaker","ColossusSpin",140,"Colossus Cable Spin","สลิงหมุนร่างยักษ์","巨壁鋼線旋","C9A27E","สายเคเบิลเกี่ยวร่างยักษ์ให้หมุนกลางสนาม ร่างยักษ์กวาดแขนเป็นวง","TeamBuff","壁","ร่างยักษ์นั่งเป็นกำแพงกันตกด้านหลังโล่ 10 วิ (รับบอลเด้งกลับไม่จำกัดครั้ง) แล้วลุกขึ้นทุบบอสปิดท้ายอีก 100 ดาเมจ","Seconds = 10, Slam = 100"),
pair("SpinningCaptain","CheckeredBlade","FlameWheel",120,"Whirlpool Flame Wheel","กงล้อเพลิงน้ำวน","渦炎車輪","38B8A8","สองลูกหมุนรอบกันเป็นวงล้อไฟและน้ำ วิ่งเป็นวงรอบสนาม","Field","渦","น้ำวนกลางสนามรัศมี 14 studs นาน 5 วิ บล็อกที่แตกดรอปพลังงาน x2 และบอลที่ผ่านน้ำวนโค้งพุ่งเข้าหาบอส","Radius = 14, Seconds = 5, EnergyMult = 2, Turn = 1.7"),
pair("SpikyAngler","SilverAssassin","LightningReel",100,"Lightning Reel Hunt","เบ็ดสายฟ้าล่าสังหาร","雷釣暗殺","A87CFF","เบ็ดเกี่ยวบอลของ Silver Hair Heir Assassin เหวี่ยงเป็นเส้นตรงด้วยความเร็วสูง แล้วกระชากกลับ","Refund","釣","ตลอด 8 วิ บล็อกที่แตกมีโอกาสดรอปลูกพลังงานเล็ก (เก็บได้ +6 พลังงาน สูงสุด 10 ลูก) และบอลที่ถูกเหวี่ยงทะลุ Armored","Seconds = 8, Orbs = 10, Chance = 0.5, Energy = 6, Reel = 2"),
pair("ShadowSovereign","GoldenDancer","ShadowLightDuet",120,"Shadow Light Duet","ระบำคู่แสงและเงา","影光二重奏","C2A8FF","เงาของ Golden Sword Dancer เต้นตามทุกการเคลื่อนที่ของบอลจริง เกิดเป็นบอลคู่แสงและเงา","TeamBuff","影","บอลของทั้งคู่มีบอลเงาวิ่งตามหลัง 8 วิ ทำดาเมจบล็อกครึ่งหนึ่งของบอลจริง ไม่เสียหัวใจเมื่อตก และไม่เติมเกจทีม","Seconds = 8, BlockDmg = 1"),
])
rep(F,'} :: { FusionPair }\n',new+'} :: { FusionPair }\n')
rep(F,'-- How much of an element','''-- ColossusSpin: the line behind the shields that he sits on. A ball that comes to it goes back up the street.
Fusion.WALL_Z = 37.5

-- How much of an element''')

S='Server/FusionSpecials.luau'
rep(S,'local SAVE_REST = 1 --','''local SHADOW_BEHIND = 0.18 -- the shadow is where its ball was this long ago
local SHADOW_REACH, SHADOW_REST = 0.35, 0.3 -- how much closer it comes to a block than its ball, and seconds before the same block again
local MOTE_FALL, MOTE_REACH, MOTE_GRACE = 9, 1.3, 0.25 -- the reel's little orbs: studs a second towards the shields, radius, seconds until one can be taken
local SLAM_DELAY = 0.35 -- the colossus gets up, then his fist comes down
local SAVE_REST = 1 --''')
rep(S,'	surgeFor: number?,\n','	surgeFor: number?,\n	curve: number?, -- how sharply a rising ball bends towards the boss in here, radians a second\n	yield: number?, -- blocks that break while it is there give this many times the energy\n')
rep(S,'type State = {\n','''type Snow = { untilT: number, slow: number, bonus: number, color: Color3 } -- EclipseSnow
type Dance = { untilT: number, nextAt: number, gap: number, dmg: number, energy: number, members: { Player }, hurt: Hurt, color: Color3 } -- GoldenEclipse
type Wall = { untilT: number, slam: number, members: { Player }, color: Color3 } -- ColossusSpin
type Mote = { id: string, x: number, z: number, readyAt: number, dueAt: number, energy: number, members: { Player }, color: Color3 }
type Reel = { untilT: number, left: number, chance: number, energy: number, reel: number, members: { Player }, color: Color3 } -- LightningReel
type State = {
	snow: Snow?,
	dance: Dance?,
	wall: Wall?,
	reel: Reel?,
	motes: { Mote }, -- what the reel has got out of the blocks and nobody has taken yet
''')
rep(S,'stands = {}, ices = {}, pulseAt','stands = {}, ices = {}, motes = {}, pulseAt')
rep(S,'-- The fusion of `pair` has landed.','''------------------------------------------------------------------ wave 6
-- Those who made it and are still in the match, each of them once.
local function present(e: any, members: { Player }): { Player }
	local here = {}
	for _, player in members do
		if e.playerStates[player] and not table.find(here, player) then
			table.insert(here, player)
		end
	end
	return here
end
local function feed(e: any, player: Player?, energy: number)
	local pState = player and e.playerStates[player]
	if pState then
		pState.energy = math.min(GameConfig.ENERGY_MAX, pState.energy + energy)
	end
end

function acts.EclipseSnow(e, st, pair, _, scale)
	local p = pair.Special.Params
	local snow: Snow = st.snow or { untilT = 0, slow = p.Slow, bonus = p.BonusBlockDmg, color = pair.Color }
	snow.untilT = math.max(snow.untilT, e.clock:Now() + p.Seconds * scale)
	st.snow = snow
	fx(e, "fusionSnow", 0, 0, snow.color, { Id = "SnowMoon", Width = e.halfWidth * 2, Depth = e.halfDepth * 2 })
end

function acts.GoldenEclipse(e, st, pair, members, scale, hurt)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local old = st.dance
	if old then -- the rhythm goes on, only longer
		old.untilT = math.max(old.untilT, now + p.Seconds * scale)
		return
	end
	st.dance = { untilT = now + p.Seconds * scale, nextAt = now + p.Every, gap = p.Every, dmg = p.Dmg, energy = p.Energy, members = members, hurt = hurt, color = pair.Color }
end

-- One line of light through the row with the most blocks in it; of two that are as full, the one nearer to the shields.
local function danceStep(e: any, dance: Dance)
	local list = standing(e)
	local row: { any }, rowZ = {}, -math.huge
	for _, from in list do
		local hit = {}
		for _, b in list do
			if math.abs(b.z - from.z) < b.halfD then
				table.insert(hit, b)
			end
		end
		if #hit > #row or #hit == #row and from.z > rowZ then
			row, rowZ = hit, from.z
		end
	end
	if #row == 0 then
		return
	end
	local left, right = Vector3.new(e.arenaOrigin.X - e.halfWidth, e.arenaOrigin.Y, e.arenaOrigin.Z + rowZ), Vector3.new(e.arenaOrigin.X + e.halfWidth, e.arenaOrigin.Y, e.arenaOrigin.Z + rowZ)
	fx(e, "fusionDance", 0, rowZ, dance.color, { From = left, To = right })
	local here = present(e, dance.members)
	for _, player in here do
		feed(e, player, dance.energy * #row / #here)
	end
	for _, b in row do
		dance.hurt(b, dance.dmg)
		if not e.running then
			return
		end
	end
end

function acts.ColossusSpin(e, st, pair, members, scale)
	local p = pair.Special.Params
	local wall: Wall = st.wall or { untilT = 0, slam = 0, members = members, color = pair.Color }
	wall.untilT = math.max(wall.untilT, e.clock:Now() + p.Seconds * scale)
	wall.slam = math.max(wall.slam, math.floor(p.Slam * scale + 0.5))
	st.wall = wall
	fx(e, "fusionWall", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", Width = e.halfWidth * 2 })
end
-- He gets up, and there is one more blow in him.
local function slam(e: any, wall: Wall)
	fx(e, "fusionSlam", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", To = BOSS, Time = SLAM_DELAY })
	e.clock:After(SLAM_DELAY, function() -- no cast: it waits through a cutscene
		if e.running then
			local here = present(e, wall.members)
			e.callbacks.onBossDamaged(wall.slam, here[1], BOSS + Vector3.new(0, 8, 0), here)
		end
	end)
end

function acts.FlameWheel(e, st, pair, _, scale)
	local p = pair.Special.Params
	addZone(e, st, {
		kind = "Field", id = "", key = "Whirl", x = 0, z = MIDDLE_Z, size = p.Radius, color = pair.Color, look = "fusionWhirl",
		untilT = e.clock:Now() + p.Seconds * scale, bonus = 0, tick = 0, tickAt = math.huge, curve = p.Turn, yield = p.EnergyMult,
	})
end
-- Only a rising ball is bent, and never past the boss: what falls falls through, so nothing goes round in here.
local function bend(e: any, ball: any, turn: number)
	if ball.vz >= 0 or ball.strike or ball.heldUntil or ball.fusionLeader then
		return
	end
	local x, z = BOSS.X - e.arenaOrigin.X - ball.x, BOSS.Z - e.arenaOrigin.Z - ball.z
	if z >= -1 then
		return
	end
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local now, want = math.atan2(ball.vx, -ball.vz), math.atan2(x, -z) -- 0 = straight up the street
	local to = now + math.clamp(want - now, -turn, turn)
	ball.vx, ball.vz = math.sin(to) * speed, -math.cos(to) * speed
end

function acts.LightningReel(e, st, pair, members, scale)
	local p = pair.Special.Params
	local now = e.clock:Now()
	local untilT, n = now + p.Seconds * scale, countOf(p.Orbs, scale)
	local old = st.reel
	st.reel = {
		untilT = math.max(untilT, old and old.untilT or 0), left = math.max(n, old and old.left or 0),
		chance = p.Chance, energy = p.Energy, reel = p.Reel, members = members, color = pair.Color,
	}
	for _, player in present(e, members) do
		local ball = e:GetPrimaryBall(player)
		if ball then
			ball.fusionArmorUntil = math.max(ball.fusionArmorUntil or 0, untilT)
			fx(e, "fusionCheer", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end
-- Taken by a ball or a shield, or wound in by the one who holds the rod.
local function takeMote(e: any, mote: Mote, player: Player?)
	feed(e, player, mote.energy)
	local pState = player and e.playerStates[player]
	fx(e, "fusionMoteTaken", mote.x, mote.z, mote.color, {
		Id = mote.id, To = pState and Vector3.new(e.arenaOrigin.X + pState.x, e.arenaOrigin.Y, e.arenaOrigin.Z + pState.z) or nil,
	})
end
local function stepMotes(e: any, st: State, now: number, dt: number)
	for i = #st.motes, 1, -1 do
		local mote = st.motes[i]
		mote.z = math.min(mote.z + MOTE_FALL * dt, GameConfig.PADDLE_Z)
		local taker: Player? = nil
		if now >= mote.readyAt then
			for _, ball in e.balls do
				if ball.owner and (ball.x - mote.x) ^ 2 + (ball.z - mote.z) ^ 2 <= (ball.radius + MOTE_REACH) ^ 2 then
					taker = ball.owner
					break
				end
			end
			for player, pState in e.playerStates do
				if not taker and math.abs(pState.x - mote.x) <= pState.width / 2 + MOTE_REACH and math.abs(pState.z - mote.z) <= pState.depth / 2 + MOTE_REACH then
					taker = player
				end
			end
		end
		if taker or now >= mote.dueAt then
			table.remove(st.motes, i)
			takeMote(e, mote, taker or present(e, mote.members)[1])
		end
	end
end

function acts.ShadowLightDuet(e, _, pair, members, scale)
	local p = pair.Special.Params
	local untilT = e.clock:Now() + p.Seconds * scale
	for _, player in present(e, members) do
		local ball = e:GetPrimaryBall(player)
		if not ball then
			continue
		end
		local shadow = nil
		for _, other in e.balls do
			if other.fusionLeader == ball then
				shadow = other -- one shadow to a ball
			end
		end
		if shadow then
			shadow.expiresAt = math.max(shadow.expiresAt or 0, untilT)
			continue
		end
		shadow = e:CreateBall(ball.x, ball.z, ball.vx, ball.vz, true, player, untilT, pair.Color)
		if shadow then
			shadow.fusionLeader, shadow.fusionTrack = ball, {}
			shadow.fusionBlockDmg, shadow.noTeamGauge = p.BlockDmg, true
			shadow.part:SetAttribute("Painted", true)
			shadow.part:SetAttribute("Shadow", true) -- BallView: dark, with a rim of light
			fx(e, "fusionShade", ball.x, ball.z, pair.Color, { Radius = 6 })
		end
	end
end

-- The fusion of `pair` has landed.''')
rep(S,'''			if zone.zap then
''','''			if zone.curve then
				for _, ball in engine.balls do
					if covers(zone, ball.x, ball.z, 0) then
						bend(engine, ball, zone.curve * dt)
					end
				end
			end
			if zone.zap then
''')
rep(S,'function FusionSpecials.Step(engine: any, now: number, _dt: number)','function FusionSpecials.Step(engine: any, now: number, dt: number)')
rep(S,'''	local echo, guard, gale = st.echo, st.guard, st.gale
	if echo and''','''	local snow, dance, wall, reel = st.snow, st.dance, st.wall, st.reel
	if snow then
		if now >= snow.untilT then
			st.snow = nil
		elseif pulse then
			fx(engine, "fusionSnow", 0, 0, snow.color, { Id = "SnowMoon", Width = engine.halfWidth * 2, Depth = engine.halfDepth * 2 })
		end
	end
	if dance then
		while dance.nextAt <= math.min(now, dance.untilT + 1e-6) do
			dance.nextAt += dance.gap
			danceStep(engine, dance)
			if not engine.running then
				return
			end
		end
		if now >= dance.untilT then
			st.dance = nil
		end
	end
	if wall then
		if now >= wall.untilT then
			st.wall = nil
			slam(engine, wall)
		elseif pulse then
			fx(engine, "fusionWall", 0, Fusion.WALL_Z, wall.color, { Id = "Colossus", Width = engine.halfWidth * 2 })
		end
	end
	if reel and now >= reel.untilT then
		st.reel = nil -- what is still on the street can be taken
	end
	stepMotes(engine, st, now, dt)
	if pulse then
		for _, mote in st.motes do
			fx(engine, "fusionMote", mote.x, mote.z, mote.color, { Id = mote.id, Fall = MOTE_FALL })
		end
	end
	local echo, guard, gale = st.echo, st.guard, st.gale
	if echo and''')
rep(S,'''				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("9E86F0"), { Radius = 2.6 })
''','''				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("9E86F0"), { Radius = 2.6 })
			elseif ball.fusionArmorUntil and now < ball.fusionArmorUntil then
				fx(engine, "fusionGlint", ball.x, ball.z, Color3.fromHex("A87CFF"), { Radius = 2.6 })
''')
rep(S,'ball.fusionSurgeUntil, ball.fusionWetAt = nil, nil, nil, nil\n','ball.fusionSurgeUntil, ball.fusionWetAt, ball.fusionArmorUntil = nil, nil, nil, nil, nil\n			if ball.fusionLeader then\n				ball.expiresAt = 0\n			end\n')
rep(S,'-- What a player asked for while a wish','''-- How fast everything flies and falls that the boss has thrown or called in: slower through the snow of EclipseSnow.
function FusionSpecials.GetProjectilePace(engine: any): number
	local snow = engine.fusionState and engine.fusionState.snow
	return snow and engine.clock:Now() < snow.untilT and 1 - snow.slow or 1
end

-- The colossus sits behind the shields: no other save is needed, and none is used up.
function FusionSpecials.IsWalled(engine: any): boolean
	local wall = engine.fusionState and engine.fusionState.wall
	return wall ~= nil and engine.clock:Now() < wall.untilT
end
-- A ball has come to his arms: back up the street, never flat along them.
function FusionSpecials.WallBounce(engine: any, ball: any)
	local speed = math.sqrt(ball.vx * ball.vx + ball.vz * ball.vz)
	local up = math.max(math.abs(ball.vz), speed * 0.6)
	ball.z = Fusion.WALL_Z - 0.05
	ball.vx, ball.vz = math.sign(ball.vx) * math.sqrt(math.max(0, speed * speed - up * up)), -up
	fx(engine, "fusionWallHit", ball.x, Fusion.WALL_Z, engine.fusionState.wall.color, { Radius = 7 })
end

-- Flung by the reel: armour is no obstacle for it, and does not survive it.
function FusionSpecials.PiercesArmor(engine: any, ball: any, block: any): boolean
	return ball.fusionArmorUntil ~= nil and engine.clock:Now() < ball.fusionArmorUntil and armored(block)
end

-- How many times its usual energy a block gives that breaks now.
function FusionSpecials.GetEnergyDropMult(engine: any): number
	local mult = 1
	local st: State? = engine.fusionState
	if st then
		for _, zone in st.zones do
			if zone.yield and engine.clock:Now() < zone.untilT then
				mult = math.max(mult, zone.yield)
			end
		end
	end
	return mult
end

-- A block is gone, whoever broke it: the reel may have hooked something in it.
function FusionSpecials.OnBlockBroken(engine: any, block: any)
	local st: State? = engine.fusionState
	local reel = st and st.reel
	local now = engine.clock:Now()
	if not st or not reel or reel.left <= 0 or now >= reel.untilT or math.random() >= reel.chance then
		return
	end
	reel.left -= 1
	st.nextId += 1
	local mote: Mote = {
		id = `Mote{st.nextId}`, x = block.x, z = block.z, readyAt = now + MOTE_GRACE, dueAt = now + reel.reel,
		energy = reel.energy, members = reel.members, color = reel.color,
	}
	table.insert(st.motes, mote)
	fx(engine, "fusionMote", mote.x, mote.z, mote.color, { Id = mote.id, Fall = MOTE_FALL })
end

-- A shadow does what its ball did a moment ago and touches what it touched. True: this was its whole step. Once its
-- ball is lost it is on its own, an ordinary copy that costs nothing when it falls.
function FusionSpecials.StepShadow(engine: any, shadow: any, now: number): boolean
	local ball = shadow.fusionLeader
	if not ball then
		return false
	elseif not ball.part.Parent then
		shadow.fusionLeader, shadow.fusionTrack = nil, nil
		return false
	end
	local track = shadow.fusionTrack
	table.insert(track, { t = now, x = ball.x, z = ball.z, vx = ball.vx, vz = ball.vz })
	while #track > 1 and track[2].t <= now - SHADOW_BEHIND do
		table.remove(track, 1)
	end
	local at = track[1]
	shadow.x, shadow.z, shadow.vx, shadow.vz = at.x, at.z, at.vx, at.vz
	for _, b in standing(engine) do
		local dx, dz = math.max(0, math.abs(b.x - at.x) - b.halfW), math.max(0, math.abs(b.z - at.z) - b.halfD)
		if dx * dx + dz * dz <= (ball.radius + SHADOW_REACH) ^ 2 and now - (shadow.pierceCooldowns[b.id] or -math.huge) >= SHADOW_REST then
			shadow.pierceCooldowns[b.id] = now
			local dmg = shadow.fusionBlockDmg + FusionSpecials.GetBallDamageBonus(engine, b, shadow)
			if not FusionSpecials.KeepHit(engine, b, dmg, shadow.owner) then
				engine:DamageBlock(b, dmg, shadow.owner, false)
			end
			if not engine.running then
				return true
			end
		end
	end
	return true
end

-- What a player asked for while a wish''')
rep(S,'''		if FusionSpecials.IsCracked(engine, block) or ball and''','''		if st.snow and now < st.snow.untilT then
			bonus = math.max(bonus, st.snow.bonus)
		end
		if FusionSpecials.IsCracked(engine, block) or ball and''')
rep(S,'-- Extra damage for a ball that hits this block: a burning lane, a crack, a ball on fire.','-- Extra damage for a ball that hits this block: a burning lane, a crack, a ball on fire, the snow.')

E='Server/BreakoutEngine.luau'
rep(E,'	fusionBlockDmg: number?,','''	fusionArmorUntil: number?, -- flung by a pair's reel: goes through armour and breaks it
	fusionLeader: any?, -- a pair's shadow: the ball it runs after, see FusionSpecials.StepShadow
	fusionTrack: any?, -- where that ball has been
	noTeamGauge: boolean?, -- nothing it does fills the team's gauge
	fusionBlockDmg: number?,''')
rep(E,'''function BreakoutEngine:AddTeamGauge(amount: number, player: Player?)
	if self.helperTurn then''','''function BreakoutEngine:AddTeamGauge(amount: number, player: Player?)
	if self.helperTurn or self.gaugeMuted then''')
rep(E,'self:AddEnergy(attacker, energyAward * (inDomeBlk and 1.3 or 1.0))','self:AddEnergy(attacker, energyAward * (inDomeBlk and 1.3 or 1.0) * FusionSpecials.GetEnergyDropMult(self))\n		FusionSpecials.OnBlockBroken(self, block)')
rep(E,'		self.helperTurn = ball.curl == true\n','		self.helperTurn = ball.curl == true\n		self.gaugeMuted = ball.noTeamGauge == true\n')
rep(E,'		-- A cast sends the ball straight at the boss before','''		-- A pair's shadow goes where its ball went
		if FusionSpecials.StepShadow(self, ball, now) then
			if not self.running then
				return
			end
			ball.part.CFrame = CFrame.new(self.arenaOrigin.X + ball.x, self.arenaOrigin.Y + ball.radius + 0.25, self.arenaOrigin.Z + ball.z)
			continue
		end

		-- A cast sends the ball straight at the boss before''')
rep(E,'''			-- ภูตลมช่วย (WindProdigy E)''','''			-- a pair's colossus sits behind the shields: every ball comes back, copies too
			local walled = FusionSpecials.IsWalled(self)
			if walled and ball.vz > 0 and ball.z >= Fusion.WALL_Z then
				FusionSpecials.WallBounce(self, ball)
			end

			-- ภูตลมช่วย (WindProdigy E)''')
rep(E,'if not ball.isClone and ball.vz > 0 and ball.z >= 37 and','if not walled and not ball.isClone and ball.vz > 0 and ball.z >= 37 and')
rep(E,'local Remotes = require(Shared:WaitForChild("Remotes"))\n','local Fusion = require(Shared:WaitForChild("Fusion"))\nlocal Remotes = require(Shared:WaitForChild("Remotes"))\n')
rep(E,'						if ball.piercing or timeStopHit or inRoom or fusionPierce then','						local fusionArmor = FusionSpecials.PiercesArmor(self, ball, block)\n						if ball.piercing or timeStopHit or inRoom or fusionPierce or fusionArmor then')
rep(E,'local pierceDmg = timeStopHit and 99 or','local pierceDmg = (timeStopHit or fusionArmor) and 99 or')
rep(E,'	self.helperTurn = false\n','	self.helperTurn, self.gaugeMuted = false, false\n')

B='Server/BossAI.luau'
rep(B,'	self.wasHeld = held\n','''	self.wasHeld = held
	-- and falls and flies slower through a fusion's snow (EclipseSnow)
	local pace = FusionSpecials.GetProjectilePace(self.engine)
	if pace < (self.wasPace or 1) and not held then
		self:WarnAgain() -- the marks on the street would run out too early
	end
	self.wasPace = pace
''')
rep(B,'''		wave.z += wave.speed * dt
		wave.x += (wave.vx or 0) * dt''','''		wave.z += wave.speed * dt * pace
		wave.x += (wave.vx or 0) * dt * pace''')
rep(B,'		m.elapsed += dt\n','		m.elapsed += dt * pace\n')
rep(B,'-- The marks on the street ran out while time stood still: whatever is still coming down gets a new one.','-- The marks on the street ran out while time stood still, or will before it lands: whatever is still coming down gets a new one.')
rep(B,'Duration = math.max(0.1, m.duration - m.elapsed),','Duration = math.max(0.1, m.duration - m.elapsed) / FusionSpecials.GetProjectilePace(self.engine),')
rep(B,'		Duration = fallDuration,\n','		Duration = fallDuration / FusionSpecials.GetProjectilePace(self.engine),\n')
rep(B,'		Duration = flight,\n','		Duration = flight / FusionSpecials.GetProjectilePace(self.engine),\n')
rep('Server/Verdan.luau','		self:StepGhosts(dt)','		self:StepGhosts(dt * FusionSpecials.GetProjectilePace(self.engine))')
H='Server/Shirogane.luau'
rep(H,'''	self.propsComing = #spots
''','''	self.propsComing = #spots
	local warning = cfg.Warning / FusionSpecials.GetProjectilePace(self.engine) -- through a fusion's snow they come down slower
''')
rep(H,'math.max(self.nextAttackTimer, cfg.Warning + 0.7)','math.max(self.nextAttackTimer, warning + 0.7)')
rep(H,'Spots = spots, Duration = cfg.Warning, Act','Spots = spots, Duration = warning, Act')
rep(H,'''	self:Later(cfg.Warning, function()
		self.propsComing = 0''','''	self:Later(warning, function()
		self.propsComing = 0''')
W='Client/FusionShow.luau'
rep(W,'''("FusionShowW5"))(kit, stage) do
		scenes[id] = scene
	end
''','''("FusionShowW5"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW6"))(kit, stage) do
		scenes[id] = scene
	end
''')
V='Client/BallView.client.luau'
rep(V,'''		local b = FX.Mesh("FX_Slash", CFrame.new(part.Position), Vector3.new(2.4, 5, 2.4), part.Color, 0.1)
''','''		local shadow = part:GetAttribute("Shadow") -- of a fusion too: a dark ball with a rim of light
		local b = shadow and FX.Ball(part.Position, GameConfig.BALL_RADIUS * 1.7, Color3.fromHex("171026"), 0) or FX.Mesh("FX_Slash", CFrame.new(part.Position), Vector3.new(2.4, 5, 2.4), part.Color, 0.1)
		if shadow then
			local rim = Instance.new("Highlight")
			rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 1, part.Color, 0
			rim.DepthMode, rim.Parent = Enum.HighlightDepthMode.Occluded, b
		end
''')
rep('../tools/claude_runs/fusion_push.py' if False else 'Client/BallView.client.luau','if part:GetAttribute("Painted") then','if part:GetAttribute("Painted") then')
for f,s in files.items(): open(R+f,'w',encoding='utf8',newline='').write(s); print(f,len(s))
