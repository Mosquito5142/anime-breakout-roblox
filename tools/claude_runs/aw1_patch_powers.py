import re
P='src/Shared/HeroPowers.luau'; s=open(P,encoding='utf-8',newline='').read()
CR='\r\n' in s; s=s.replace('\r\n','\n')
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
R('''local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
''','''local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local Awakening = require(ReplicatedStorage.Shared:WaitForChild("Awakening"))
''')
R('''type C = { e: any, pl: Player, sk: any, color: Color3, x: number, z: number, x0: number, z0: number, ball: any, pow: number, cast: number }

------------------------------------------------------------------ helpers
''','''type C = { e: any, pl: Player, sk: any, color: Color3, x: number, z: number, x0: number, z0: number, ball: any, pow: number, cast: number }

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
-- one block hit by a skill. `chain` = false: a bomb broken by it goes off
local function hit(c: any, b: any, dmg: number, chain: boolean?)
	local n = share(dmg, aw(c).SkillDmgMult * (c.sk and c.sk.BlockShare or 1))
	if n > 0 then
		c.e:DamageBlock(b, n, c.pl, chain ~= false)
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
''')
R('''floor(amount * styleSkillMult * vulnMult * fusionMult(c.e) + 0.5), c.pl''','''floor(amount * aw(c).SkillDmgMult * styleSkillMult * vulnMult * fusionMult(c.e) + 0.5), c.pl''')
R('''	return (b.x - c.x0 - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= LANE * LANE''','''	return (b.x - c.x0 - dx * k) ^ 2 + (b.z - az - dz * k) ^ 2 <= ((c :: any).lane or LANE) ^ 2''')
R('''		c.e:DamageBlock(b, dmg, c.pl, true)
	end
end
local function where''','''		hit(c, b, dmg)
	end
end
local function where''')
R('''	return c.e:DamageWhere(c.pl, dmg, function(b)
		return inLane(c, b) and test(b)''','''	return sweep(c, dmg, function(b)
		return inLane(c, b) and test(b)''')
R('''	c.e:BeginTransform(c.ball, c.pl, c.sk, c.color, speed, dmg)
''','''	c.e:BeginTransform(c.ball, c.pl, c.sk, c.color, speed, dmg)
	c.ball.skillMult = aw(c).SkillDmgMult -- for what the form itself does to the street, see SwordTornado
''')
s,n=re.subn(r'c\.e:DamageWhere\(c\.pl, ',r'sweep(c, ',s); print('sweep',n)
s=s.replace('damageSegment(c.e, c.pl, ','damageSegment(c, ').replace('damageSegment(e, s.c.pl, ','damageSegment(s.c, ')
R('local function damageSegment(e: any, pl: Player, ax','local function damageSegment(c: any, ax')
R('	e:DamageWhere(pl, dmg, function(b)','	sweep(c, dmg, function(b)')
# raw hits
a,b_=s.split('------------------------------------------------------------------ helpers\n',1)
b_,n=re.subn(r'\bc\.e:DamageBlock\((.+), c\.pl, true\)',r'hit(c, \1)',b_); print('raw',n)
for old,new in [('e:DamageBlock(other, 3, bb.owner, true)','hit(c, other, 3)'),('e:DamageBlock(b, 1, r.owner, true)','hit(r.c, b, 1)'),
 ('e:DamageBlock(b, 1, wp.c.pl, false)','hit(wp.c, b, 1, false)'),('e:DamageBlock(b, 2, ol.c.pl, false)','hit(ol.c, b, 2, false)'),
 ('e:DamageBlock(w.target, 3, w.c.pl, true)','hit(w.c, w.target, 3)'),('e:DamageBlock(b, 2, w.c.pl, true)','hit(w.c, b, 2)'),
 ('e:DamageBlock(b, 1, s.c.pl, true)','hit(s.c, b, 1)'),('e:DamageBlock(nb, 2, w.c.pl, true)','hit(w.c, nb, 2)'),
 ('e:DamageBlock(b, 3, w.c.pl, true)','hit(w.c, b, 3)'),('e:DamageBlock(b, 1, ball.owner, true)','hit(kl.c, b, 1)')]:
    assert b_.count(old)==1,(old,b_.count(old)); b_=b_.replace(old,new)
s=a+'------------------------------------------------------------------ helpers\n'+b_
R('''					e:DamageBlock(b, 2, attacker, true)''','''					hit(hd.c, b, 2)''')
R('owner = c.pl })','owner = c.pl, mult = aw(c).SkillDmgMult * (c.sk.BlockShare or 1) })')
R('return true, floor(45 * s.c.pow + 0.5), s.c.pl','return true, floor(45 * s.c.pow * aw(s.c).SkillDmgMult + 0.5), s.c.pl')

# ---- FlameChef
R('cut(c, c.x0, c.z0, x, z, 2.4, 3, "kick")','cut(c, c.x0, c.z0, x, z, aw(c).KickWidth or 2.4, 3, "kick")')
R('''	for i = 0, 6 do -- a spiral that opens while it walks up the lane
		later(c, i * 0.1, function()
			local x, z = along(c, i / 7)''','''	local n = aw(c).SpinBursts or 7
	for i = 0, n - 1 do -- a spiral that opens while it walks up the lane
		later(c, i * 0.6 / (n - 1), function()
			local x, z = along(c, i / n)''')
R('Color = i % 2 == 0 and c.color or MINT })\n			boom(c, x, z, 5, 2)','Color = i % 2 == 0 and c.color or aw(c).FxCore or MINT })\n			boom(c, x, z, aw(c).SpinRadius or 5, 2)')
R('''	for i = 1, 5 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 5)
			fx(c, "pillar", x, z, { Radius = 4 + i })
			circle(c, x, z, 5 + i, 3)
			ult(c, i / 15)''','''	-- however many there are, together they do the skill's BossDamage in the same time
	local n, wide = aw(c).Pillars or 5, aw(c).PillarRadius or 0
	for i = 1, n do
		later(c, (i - 1) * 0.64 / (n - 1), function()
			local x, z = along(c, i / n)
			fx(c, "pillar", x, z, { Radius = 4 + i + wide })
			circle(c, x, z, 5 + i + wide, 3)
			ult(c, i / (n * (n + 1) / 2))''')
# ---- BlazingBrother
R('''		boom(c, x, z, 8, 2)
		boss(c, 60 * c.pow)''','''		boom(c, x, z, aw(c).FistRadius or 8, 2)
		boss(c, 60 * c.pow)''')
R('	swarm(c, 8, 5, 2.4)','	swarm(c, aw(c).Bullets or 8, aw(c).BulletTime or 5, 2.4)')
R('''	fx(c, "nova", x, z, { Radius = 26 })
	for i = 1, 3 do
		later(c, (i - 1) * 0.16, function()
			circle(c, x, z, i * 10, 3)
			ult(c, 0.25)
		end)
	end
	for i = 1, 3 do -- what is left keeps burning''','''	local outer, burns = aw(c).SunOuter or 30, aw(c).SunBurns or 3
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
	for i = 1, burns do -- what is left keeps burning''')
R('ult(c, 0.25 / 3)','ult(c, 0.25 / burns)')
R('local RELEASE = 0.02\n','local RELEASE = 0.02\nlocal MID_Z = -10 -- the middle of the block field\n')
# ---- MaskedNinja
R('''	transform(c, 5, 1.9, 0.6 * c.pow)
	c.ball.transformHitsLeft, c.ball.piercing = 6, true''','''	transform(c, aw(c).DashTime or 5, 1.9, 0.6 * c.pow)
	c.ball.transformHitsLeft, c.ball.piercing = aw(c).DashHits or 6, true
	c.ball.awWarp = aw(c).WarpStrike and c or nil -- see HeroPowers.EndForm''')
R('	for _, b in some(c, 9) do\n		table.insert(list, { b = b','	for _, b in some(c, aw(c).VoidPull or 9) do\n		table.insert(list, { b = b')
R('''	for i = 1, 8 do
		later(c, (i - 1) * 0.12, function()
			local x, z = along(c, i / 8)
			local side = i % 2 == 0 and 1 or -1
			x = math.clamp(x + side * 5 * (1 - i / 9),''','''	local n, r = aw(c).Shuriken or 8, aw(c).ShurikenRadius or 6 -- more of them, in the same time and for the same BossDamage
	for i = 1, n do
		later(c, (i - 1) * 0.84 / (n - 1), function()
			local x, z = along(c, i / n)
			local side = i % 2 == 0 and 1 or -1
			x = math.clamp(x + side * 5 * (1 - i / (n + 1)),''')
R('''				fx(c, "ring", x, z, { Radius = 6 })
				circle(c, x, z, 6, 3)
				ult(c, 1 / 8)''','''				fx(c, "ring", x, z, { Radius = r })
				circle(c, x, z, r, 3)
				ult(c, 1 / n)''')
# ---- PinkBrawler
R('''	transform(c, 6, 1.15, 1.4 * c.pow)
	lasting(c, "divergent", 6)''','''	transform(c, aw(c).EchoTime or 6, 1.15, (aw(c).EchoMult or 1.4) * c.pow)
	lasting(c, "divergent", aw(c).EchoTime or 6)''')
R('''	for i = 1, 4 do
		later(c, (i - 1) * 0.16, function()
			local x, z = along(c, i / 4)
			fx(c, "darkspark"''','''	local n = aw(c).ComboHits or 4
	for i = 1, n do
		later(c, (i - 1) * 0.48 / (n - 1), function()
			local x, z = along(c, i / n)
			fx(c, "darkspark"''')
R('''		fx(c, "darkspark", x, z, { Radius = 16 })
		circle(c, x, z, 13, 5)''','''		local r = aw(c).StrikeRadius or 13
		fx(c, "darkspark", x, z, { Radius = r + 3 })
		circle(c, x, z, r, 5)''')
R('''			fx(d.c, "ring", x, z, { Radius = 5 })
			circle(d.c, x, z, 5, 2)
''','''			fx(d.c, "ring", x, z, { Radius = 5 })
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
''')
# ---- GreenHeir
R('for i, b in some(c, 7) do','for i, b in some(c, aw(c).TendrilPull or 7) do')
R('boom(c, x, z, 9, 4)','boom(c, x, z, aw(c).TendrilRadius or 9, 4)')
R('''	for i = 0, 2 do
		later(c, i * 0.16, function()
			local x, z = along(c, 1)
			cut(c, c.x0, c.z0, x, z, 2 + i, 1 + i, "echo")''','''	local n = aw(c).Flicks or 3
	for i = 0, n - 1 do
		later(c, i * 0.32 / (n - 1), function()
			local x, z = along(c, 1)
			cut(c, c.x0, c.z0, x, z, 2 + i + (aw(c).FlickWiden or 0), 1 + i, "echo")''')
R('''	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = 9 })
	rows(c, 4, 0.05)''','''	local wide = aw(c).GaleWidth or 9
	fx(c, "gale", c.x0, c.z0, { To = world(c, x, z), Width = wide });
	(c :: any).lane = LANE * wide / 9 -- a wider wind also reaches further to the sides
	rows(c, 4, 0.05)
	if aw(c).FullPowerTime then -- once the flight at the boss is over the fist stays
		c.ball.strikeAfter = function()
			transform(c, aw(c).FullPowerTime, 1.15, aw(c).FullPowerMult)
			fx(c, "awfist", c.ball.x, c.ball.z, { Radius = 7, BallId = c.ball.id })
		end
	end''')
# ---- HauntedSwordsman
R('''local COPY_GAP, COPY_QUEUE = 0.6, 3 -- casts out of swords: seconds between two, and how many may wait
local DOMAIN_TIME, DOMAIN_FIRST, DOMAIN_CAP, DOMAIN_EXTRA, DOMAIN_MAX = 20, 6, 8, 2, 12
''','''-- how many swords, for how long, the gap between two casts and how many may wait: Shared/Awakening, by level
local DOMAIN_EXTRA = 2 -- swords for every caster after the first
local ECHO_WAIT = 3 -- the second copy lets a form of the first run this long at most
''')
R('''			s.pending = min(COPY_QUEUE, s.pending + 1)
			s.nextAt = max(s.nextAt, e.clock:Now() + 0.1)''','''			if c.echo then
				s.echo = c.echo
			else
				s.pending = min(gear.SwordQueue, s.pending + 1)
			end
			s.nextAt = max(s.nextAt, e.clock:Now() + 0.1)''')
R('''local function copyCast(c: any, pool: { any }, wait: number, after: (() -> ())?)
	local s = mimicOf(c.e, c.pl)
	local sk = table.clone(pickCopy(s, pool))
	sk.Power, sk.BossDamage, sk.Mimic = c.pow, sk.BossDamage or 0, true
''','''local function copyCast(c: any, pool: { any }, wait: number, after: (() -> ())?)
	local s = mimicOf(c.e, c.pl)
	local gear = modsOf(c.e, c.pl)
	local sk = table.clone(pickCopy(s, pool))
	local part = c.echo and c.echo.share or 1 -- the second copy of an awakened ring
	sk.Power, sk.BossDamage, sk.Mimic, sk.BlockShare = c.pow * part, (sk.BossDamage or 0) * part, true, part
''')
R('s.nextAt = max(s.nextAt, e.clock:Now() + COPY_GAP - (c.sword and wait or 0))','s.nextAt = max(s.nextAt, e.clock:Now() + gear.SwordGap - (c.sword and wait or 0))')
R('ball = ball, pow = c.pow, cast = c.cast, mimic = true,','ball = ball, pow = sk.Power, cast = c.cast, mimic = true,')
R('''	c.ball.strikeHold = c.e.clock:Now() + max(0, COPY_WINDUP - c.e.clock.frozen) + 0.05
''','''	c.ball.strikeHold = c.e.clock:Now() + max(0, COPY_WINDUP - c.e.clock.frozen) + 0.05
	local second = aw(c).SecondCopy
	mimicOf(c.e, c.pl).echo = second and { share = second, pow = c.pow, from = untilT(c, COPY_WINDUP + 0.3), by = untilT(c, ECHO_WAIT) } or nil
''')
R('''local function domainCap(e: any, d: any): number
	local n = 0
	for pl in d.casters do
		if not e.playerStates or e.playerStates[pl] then
			n += 1
		end
	end
	return min(DOMAIN_MAX, DOMAIN_CAP + DOMAIN_EXTRA * max(0, n - 1))
end''','''local function domainCap(e: any, d: any): number
	local n, cap, most = 0, 0, 0
	for pl in d.casters do
		if not e.playerStates or e.playerStates[pl] then
			local gear = modsOf(e, pl) -- the furthest awakened of them sets the size
			n, cap, most = n + 1, max(cap, gear.DomainCap or 0), max(most, gear.DomainMax or 0)
		end
	end
	return min(most, cap + DOMAIN_EXTRA * max(0, n - 1))
end''')
R('''d.casters[c.pl], d.untilT = c, c, untilT(c, DOMAIN_TIME)
	local want = op == "open" and DOMAIN_FIRST or domainCap(e, d)''','''d.casters[c.pl] = c, c
	d.untilT = max(d.untilT or 0, untilT(c, aw(c).DomainTime))
	d.awake = d.awake or aw(c).Awake or nil
	local want = op == "open" and aw(c).DomainFirst or domainCap(e, d)''')
R('Radius = DOMAIN_R, Duration = DOMAIN_TIME, Swords = fresh, Alive = #d.swords })','Radius = DOMAIN_R, Duration = d.untilT - untilT(c, 0), Swords = fresh, Alive = #d.swords, Awake = d.awake })')
R('m.pending >= COPY_QUEUE','m.pending >= (modsOf(e, ball.owner).SwordQueue or 3)')
R('''	for pl, m in q.of do
		if m.pending > 0''','''	for pl, m in q.of do
		if m.echo then -- the second copy goes before the swords
			local ball = mainBall(e, pl)
			if not ball then
				m.echo = nil
			elseif now >= m.echo.from and now >= m.nextAt and not ball.strike and not ball.heldUntil and (not ball.transformBehavior or now >= m.echo.by) then
				local echo = m.echo
				m.echo = nil
				copyCast({ e = e, pl = pl, color = CURSE, ball = ball, pow = echo.pow, cast = 0, sword = true, echo = echo }, (copyPools()), SWORD_WINDUP)
			end
		elseif m.pending > 0''')
R('				m.nextAt = now + COPY_GAP\n','				m.nextAt = now + modsOf(e, pl).SwordGap\n')
R('{ Duration = 4.3, UserId = c.pl.UserId })','{ Duration = 4.3, UserId = c.pl.UserId, Awake = aw(c).Awake or nil })')
# ---- Land, strike, hooks
R('''cast = castId, mimic = skill.Mimic }
''','''cast = castId, mimic = skill.Mimic }
	if not skill.Mimic then
		c.color = aw(c).FxColor or color
	end
''')
R('''		damage = 40 * (skill.Power or 1),
''','''		damage = 40 * (skill.Power or 1) * modsOf(e, player).SkillDmgMult,
		after = ball.strikeAfter, -- what the skill does once the flight has hit
''')
R('''	local via = ball.strikeVia
	ball.strikeVia = nil
''','''	local via = ball.strikeVia
	ball.strikeVia, ball.strikeAfter = nil, nil
''')
R('ball.strike, ball.strikeVia, ball.strikeHold = nil, nil, nil','ball.strike, ball.strikeVia, ball.strikeHold, ball.strikeAfter = nil, nil, nil, nil')
R(''' * fusionMult(e) + 0.5), s.player, at)
			return true''',''' * fusionMult(e) + 0.5), s.player, at)
			if s.after and e.running then
				s.after()
			end
			return true''')
R('''local function active(e: any, key: string, player: Player?): any
	local s = player and e.powers[key .. player.UserId]
	return s and e.clock:Now() < s.untilT and s or nil
end
''','''local function active(e: any, key: string, player: Player?): any
	local s = player and e.powers[key .. player.UserId]
	return s and e.clock:Now() < s.untilT and s or nil
end

-- A form has run out by itself (not because something new was cast). An awakened Masked Book Ninja's ball then
-- steps out of a rip in front of the boss and strikes once more.
function HeroPowers.EndForm(e: any, ball: any)
	local c = ball.awWarp
	e:ClearBallTransform(ball)
	ball.awWarp = nil
	if not c or ball.isClone then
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
''')
R('''function HeroPowers.Step(e: any, now: number, dt: number)
	stepDomain(e, now)
''','''function HeroPowers.Step(e: any, now: number, dt: number)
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
''')
open(P,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if CR else s)
