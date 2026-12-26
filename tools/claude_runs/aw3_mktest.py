"""aw3_mktest.py : one-time - Wave 2 cases into aw1_unit.luau / aw1_unit.py (already applied - do not rerun)"""
import os
D=os.path.dirname(os.path.abspath(__file__))+'/'
t=open(D+'aw1_unit.luau',encoding='utf-8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
def r(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
r('"HauntedSwordsman", "RubberCaptain" }, Awaken = { FlameChef = 6 }, Dupes = { FlameChef = 5, BlazingBrother = 20, MaskedNinja = 9, RubberCaptain = 2 }','"HauntedSwordsman", "OrangeFighter" }, Awaken = { FlameChef = 6 }, Dupes = { FlameChef = 5, BlazingBrother = 20, MaskedNinja = 9, OrangeFighter = 2 }')
r('D.ConvertDupeToShards, s, "RubberCaptain", 1) ck("later wave neither", not q.Success and q.Profile.Dupes.RubberCaptain == 2)','D.ConvertDupeToShards, s, "OrangeFighter", 1) ck("later wave neither", not q.Success and q.Profile.Dupes.OrangeFighter == 2)')
r('local later = fake({ UnlockedHeroes = { "RubberCaptain" }, Dupes = { RubberCaptain = 9 } })','local later = fake({ UnlockedHeroes = { "OrangeFighter" }, Dupes = { OrangeFighter = 9 } })')
r('D.AwakenHero, later, "RubberCaptain") ck("later wave: " .. tostring(q.Message), not q.Success and q.Profile.Dupes.RubberCaptain == 9)','D.AwakenHero, later, "OrangeFighter") ck("later wave: " .. tostring(q.Message), not q.Success and q.Profile.Dupes.OrangeFighter == 9)')
r('"MaskedNinja", "HauntedSwordsman" } do\n		local cost','"MaskedNinja", "HauntedSwordsman", "RubberCaptain", "TriplePirate", "SpottedSurgeon", "CrimsonCaptain", "CrimsonAvenger", "FoxRascal", "CrimsonMoon" } do\n		local cost')
r('A.GetMods("RubberCaptain", 6).SkillDmgMult == 1 and not A.IsReleased("RubberCaptain") and next(A.GetMods("RubberCaptain", 0)','A.GetMods("OrangeFighter", 6).SkillDmgMult == 1 and not A.IsReleased("OrangeFighter") and next(A.GetMods("OrangeFighter", 0)')
r('ck("six are out", n == 6)','ck("thirteen are out: " .. n, n == 13)')
r('HauntedSwordsman = { 0.92, 1.08 } } do','HauntedSwordsman = { 0.92, 1.08 }, RubberCaptain = { 0.92, 1.08 }, TriplePirate = { 0.92, 1.08 }, SpottedSurgeon = { 0.90, 1.08 }, CrimsonCaptain = { 0.92, 1.08 }, CrimsonAvenger = { 0.93, 1.09 }, FoxRascal = { 0.92, 1.08 }, CrimsonMoon = { 0.92, 1.08 } } do')
r('	local function m(id, l) return A.GetMods(id, l).SkillDmgMult end\n','''	local function m(id, l) return A.GetMods(id, l).SkillDmgMult end
	local function purge() for i = #e.balls, 1, -1 do if e.balls[i].isClone then e.balls[i].part:Destroy() table.remove(e.balls, i) end end end
	local function clones() local n, till = 0, 0 for _, x in e.balls do if x.isClone then n += 1 till = x.expiresAt - now() end end return n, till end
	local function idle(secs) local t = os.clock() while os.clock() - t < secs do if ball.part.Parent and not ball.strike then ball.x, ball.z, ball.vx, ball.vz = 28, 28, 0, -0.1 end e.hearts = e.maxHearts or e.hearts task.wait() end end
	local sm = st.style.SkillDmgMult or 1
	local function dmgs() local t = {} for _, x in log do t[tostring(x.d)] = (t[tostring(x.d)] or 0) + 1 end return game.HttpService:JSONEncode(t) end
''')
r('''	elseif part == "other" then
''','''	elseif part == "RubberCaptain" then
		for l, w in { [0] = { 9, 4.5, 2.4, 11, 5, 20 }, [2] = { 11, 5, 2.4, 11, 5.5, 20 }, [4] = { 11, 5, 2.55, 14.3, 5.5, 20 }, [6] = { 11, 5, 2.55, 14.3, 5.5, 23 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q hits %d, %.1f s", l, ball.transformHitsLeft, ball.transformUntil - now()), ball.transformHitsLeft == w[1] and near(ball.transformUntil - now(), w[2] - 0.3, 0.25))
			cast("E", 0.4) ck(string.format("A%d E size x%.2f, wave %.1f, %.1f s", l, ball.radius / ball.baseRadius, ball.transformRadius, ball.transformUntil - now()), near(ball.radius / ball.baseRadius, w[3], 0.01) and near(ball.transformRadius, w[4], 0.01) and near(ball.transformUntil - now(), w[5] - 0.3, 0.25))
			local pushed = 0 for _, bk in e.blocks do if bk.shovedAt then pushed += 1 end end ck("A" .. l .. " E pushed " .. pushed, (pushed > 0) == (l >= 4))
			local sk = cast("R", 1.2) local far, ax, az = 0, HP.Aim(e) for _, h in log do far = math.max(far, math.sqrt((h.b.x - ax) ^ 2 + (h.b.z - az) ^ 2)) end
			ck(string.format("A%d R boss %d, %d blocks, furthest %.1f", l, sum(bossLog), #log, far), near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 2) and far <= w[6] and #log > 0)
		end
		for _, l in { 5, 6 } do
			be(part, l) cast("R", 1.6, true) ck(string.format("A%d after R: %s, wave %.0f, %.1f s, x%.2f", l, tostring(ball.transformBehavior), ball.transformRadius, ball.transformUntil - now(), ball.radius / ball.baseRadius), l == 5 and ball.transformBehavior == nil or l == 6 and ball.transformBehavior == "InflatedGiantForm" and ball.transformRadius == 6 and ball.awLaugh and ball.transformUntil - now() <= 3 and #kinds("awlaugh") == 1)
		end
		table.clear(log) local waves = 0 local tb = e.TriggerBalloonShockwave e.TriggerBalloonShockwave = function(...) waves += 1 return tb(...) end
		ball.x, ball.z, ball.vx, ball.vz = 0, 9, 0, -30 local t = os.clock() while os.clock() - t < 0.8 and waves == 0 do task.wait() end e.TriggerBalloonShockwave = nil
		ck("A6 giant hits a block: waves " .. waves .. ", " .. #log .. " hits", waves >= 1 and #log > 1) idle(3.2) ck("A6 giant over", ball.transformBehavior == nil and near(ball.radius, ball.baseRadius))
	elseif part == "TriplePirate" then
		for l, w in { [0] = { 9, 5, 6, 6, 4.5 }, [2] = { 12, 5.5, 6, 6, 4.5 }, [4] = { 12, 5.5, 7, 8, 4.5 }, [6] = { 12, 5.5, 7, 8, 5 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q hits %d, %.1f s", l, ball.transformHitsLeft, ball.transformUntil - now()), ball.transformHitsLeft == w[1] and near(ball.transformUntil - now(), w[2] - 0.3, 0.25))
			cast("E", 0.4) ck("A" .. l .. " E radius " .. ball.transformRadius, ball.transformRadius == w[3])
			local sk = cast("R", 0.4) local n, till = clones() ck(string.format("A%d R clones %d for %.1f s, boss %s", l, n, till, tostring(bossLog[1])), n == w[4] and near(till, w[5] - 0.3, 0.25) and near(bossLog[1], sk.BossDamage * m(part, l) * sm, 1))
			purge() table.clear(log) idle(w[5] + 1) ck("A" .. l .. " shadow blades " .. #kinds("awblade") .. ", hits " .. dmgs(), #kinds("awblade") == (l == 6 and 3 or 0) and (#log > 0) == (l == 6))
			for _, h in log do if h.d ~= 3 then ck("blade hit of " .. h.d, false) end end
		end
	elseif part == "SpottedSurgeon" then
		for l, w in { [0] = { 2, 1.25, 10, 8.5, 4, 1, 35, 0 }, [2] = { 2.5, 1.35, 14, 8.5, 4, 1, 35, 0 }, [4] = { 2.5, 1.35, 14, 9.5, 5, 1.15, 35, 0 }, [6] = { 2.5, 1.35, 14, 9.5, 5, 1.15, 28, 20 } } do
			be(part, l) st.cleanseImmuneUntil = 0 st.energy = 0 cast("Q", 0.25)
			ck(string.format("A%d Q immune %.1f s, speed x%.2f, energy %.0f", l, st.cleanseImmuneUntil - now(), ball.swapBoost or 0, st.energy), near(st.cleanseImmuneUntil - now(), w[1] - 0.15, 0.2) and ball.swapBoost == w[2] and near(st.energy, w[3] * (st.style.EnergyGainMult or 1), 0.01))
			cast("E", 0.25) local dome, heal = e.powers["piercezone" .. p.UserId], e.powers._surgeonHeal
			ck(string.format("A%d E %.1f s, bounces %s, gauge %.1f x%.2f, rest %d", l, dome.untilT - now(), tostring(dome.bounces or 4), heal.charge, heal.gain, heal.cooldown), near(dome.untilT - now(), w[4] - 0.15, 0.2) and (dome.bounces or 4) == w[5] and near(heal.charge, 12 * w[6], 0.01) and heal.cooldown == w[7])
			st.energy, st.cleanseImmuneUntil, e.hearts = 30, 0, e.maxHearts - 1 heal.charge = 0 HP.AddHealCharge(e, 1e4, false)
			ck(string.format("A%d heal: hearts %d/%d, energy %d, immune %.1f, next %.1f, lamps %d", l, e.hearts, e.maxHearts, st.energy, math.max(0, st.cleanseImmuneUntil - now()), heal.nextHealAt - now(), #kinds("awheal")), e.hearts == e.maxHearts and st.energy == 30 + w[8] and near(math.max(0, st.cleanseImmuneUntil - now()), l == 6 and 3 or 0) and near(heal.nextHealAt - now(), w[7]) and #kinds("awheal") == (l == 6 and 1 or 0))
			-- the bounces inside the dome, counted with a ball that always runs for its edge
			ball._domeBounces, ball._domeBounceAt = 0, 0 local n = 0 for _ = 1, 9 do ball.x, ball.z, ball.vx, ball.vz = 0, -13, 0, 10 local v0 = ball.vz ball._domeBounceAt = 0 HP.Step(e, now(), 0) if ball.vz < 0 then n += 1 end end ck("A" .. l .. " dome sends it back " .. n .. " times", n == w[5])
			local sk = cast("R", 1) local pow = sk.Power or 1 ck("A" .. l .. " R boss " .. sum(bossLog), near(sum(bossLog), (sk.BossDamage * (0.35 + 0.65 * 1.2) + 100 * pow * 1.2) * m(part, l) * sm, 3))
		end
	elseif part == "CrimsonCaptain" then
		for l, w in { [0] = { 5, 0, 1.2 }, [2] = { 5.5, 1, 1.2 }, [4] = { 5.5, 1, 1.35 }, [6] = { 6.5, 1, 1.35 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.1f s, boss takes x%.2f", l, e.powers._conquerorUntil - now(), HP.BossTakes(e)), near(e.powers._conquerorUntil - now(), w[1] - 0.3, 0.25) and near(HP.BossTakes(e), l == 6 and 1.1 or 1) and #kinds("awpressure") == (l == 6 and 1 or 0))
			if e.bossAI then local hp = e.bossAI.hp hurt(100, p, Vector3.zero) local lost = hp - e.bossAI.hp ck("A" .. l .. " a blow of 100 costs him " .. lost, lost == (l == 6 and 110 or 100)) ck("what a fusion may hold back: " .. e.callbacks.bossHP(), e.callbacks.bossHP() == math.floor(e.bossAI.hp / HP.BossTakes(e))) end
			if l == 6 then idle(6.6) ck("A6 pressure over x" .. HP.BossTakes(e), HP.BossTakes(e) == 1) end
			local sk = cast("E", 0.6) ck("A" .. l .. " E middle wave " .. #kinds("awcrescent") .. ", curves " .. #kinds("cut") .. ", " .. #log .. " hits " .. dmgs() .. ", boss " .. sum(bossLog), #kinds("awcrescent") == w[2] and #kinds("cut") == 8 and near(sum(bossLog), 80 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", 0.6) ck("A" .. l .. " R boss " .. sum(bossLog), near(sum(bossLog), sk.BossDamage * w[3] * m(part, l) * sm, 1))
		end
	elseif part == "CrimsonAvenger" then
		for l, w in { [0] = { 10, 6, 9, 4.4 }, [2] = { 12, 6, 9, 4.4 }, [4] = { 12, 7, 11, 4.4 }, [6] = { 12, 7, 11, 5.2 } } do
			be(part, l) cast("Q", 1) ck("A" .. l .. " Q bolts " .. #kinds("bolt") .. ", eyes " .. #kinds("aweye"), #kinds("bolt") == w[1] + 1 and (#kinds("aweye") > 0) == (l == 6))
			if l == 6 then
				local marked for _, bk in e.blocks do if bk.awEyeUntil then marked = bk end end local plain = 0 for _ = 1, 20000 do plain += HP.MarkedHit(e, marked, 1) end ck("A6 marked block takes x" .. plain / 20000 .. " for " .. marked.awEyeUntil - now(), near(plain / 20000, 1.2, 0.02) and marked.awEyeUntil - now() <= 3)
				local log2 = e.DamageBlock e.DamageBlock = nil marked.hp, marked.maxHP = 1e5, 1e5 for _ = 1, 400 do e:DamageBlock(marked, 1, nil, true) end local lost = 1e5 - marked.hp ck("A6 400 real hits of 1: " .. lost, lost > 420 and lost < 540) e.DamageBlock = log2
				idle(3.1) ck("A6 mark over", HP.MarkedHit(e, marked, 1) == 1)
			end
			cast("E", 4.5) local pow = st.hero.Skills.E.Power or 1 ck("A" .. l .. " E flames " .. #kinds("flame") .. ", boss " .. #bossLog .. " times " .. tostring(bossLog[1]), #kinds("flame") == w[2] * w[3] and #bossLog == w[2] and near(bossLog[1], 16 * pow * m(part, l) * sm, 1))
			local sk = cast("R", 1) ck("A" .. l .. " R width " .. kinds("beam")[1].Width .. " boss " .. sum(bossLog), kinds("beam")[1].Width == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 4))
		end
	elseif part == "FoxRascal" then
		for l, w in { [0] = { 8, 7, 13, 22 }, [2] = { 10, 7.5, 13, 22 }, [4] = { 10, 7.5, 15, 25 }, [6] = { 10, 8.5, 15, 25 } } do
			be(part, l) purge() cast("Q", 0.4) local n, till = clones() ck(string.format("A%d Q clones %d for %.1f s", l, n, till), n == w[1] and near(till, w[2] - 0.3, 0.25))
			for _, x in e.balls do if x.isClone then x.x, x.z, x.vx, x.vz, x.expiresAt = 20, 12, 0, 1, now() end end table.clear(bossLog) idle(1) ck("A" .. l .. " clones over: foxes " .. #kinds("awfox") .. ", boss " .. table.concat(bossLog, ","), clones() == 0 and #kinds("awfox") == (l == 6 and 10 or 0) and sum(bossLog) == (l == 6 and 80 or 0))
			cast("E", 1.6) local rings = kinds("ring") ck("A" .. l .. " E rings " .. #rings .. " up to " .. rings[#rings].Radius, #rings == 5 and near(rings[5].Radius, w[3]) and #bossLog == 5)
			local sk = cast("R", 0.8) ck("A" .. l .. " R blast " .. kinds("nova")[1].Radius - 8 .. " boss " .. sum(bossLog), kinds("nova")[1].Radius == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
		end
		purge()
	elseif part == "CrimsonMoon" then
		for l, w in { [0] = { 8, 2, 13 }, [2] = { 10, 2, 13 }, [4] = { 10, 3, 13 }, [6] = { 10, 3, 15 } } do
			be(part, l) cast("E", 1.2) ck("A" .. l .. " E parts " .. #kinds("prop") .. ", " .. #log .. " hits, boss " .. sum(bossLog), #kinds("prop") == w[1] and #bossLog == w[1])
			local sk = cast("R", 1.05) ck("A" .. l .. " R meteors " .. #kinds("nova") .. " radius " .. kinds("breaker")[1].Radius + 1 .. " boss " .. table.concat(bossLog, "+"), #kinds("nova") == w[2] and kinds("breaker")[1].Radius == w[3] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 2))
			table.clear(log) idle(2) local mm = kinds("awmeteor") local apart = true for i = 2, #mm do apart = apart and (mm[i].Position - mm[i - 1].Position).Magnitude > 3 end ck("A" .. l .. " small meteors " .. #mm .. ", hits " .. dmgs(), #mm == (l == 6 and 3 or 0) and apart and (#log > 0) == (l == 6))
		end
		-- nothing left standing: they stay away
		be(part, 6) cast("R", 0.3) clear() table.clear(vfx) idle(2.5) ck("A6 clean street, meteors " .. #kinds("awmeteor"), #kinds("awmeteor") == 0)
	elseif part == "other" then
''')
r('or A.IsReleased','or A.IsReleased',0)
open(D+'aw1_unit.luau','w',encoding='utf-8',newline='').write(t.replace('\n','\r\n') if crlf else t)
p=open(D+'aw1_unit.py',encoding='utf-8',newline='').read()
a='"HauntedSwordsman","other"'; assert p.count(a)==1
p=p.replace(a,'"HauntedSwordsman","RubberCaptain","TriplePirate","SpottedSurgeon","CrimsonCaptain","CrimsonAvenger","FoxRascal","CrimsonMoon","other"')
open(D+'aw1_unit.py','w',encoding='utf-8',newline='').write(p)
