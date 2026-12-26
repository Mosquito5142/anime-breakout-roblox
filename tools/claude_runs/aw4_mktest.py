"""aw4_mktest.py : one-time - Wave 3 cases into aw1_unit.luau / aw1_unit.py (already applied - do not rerun)"""
import os
D=os.path.dirname(os.path.abspath(__file__))+'/'
t=open(D+'aw1_unit.luau',encoding='utf-8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
def r(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
W3='"BlindfoldMage", "ShadowSummoner", "CurseTyrant", "PolearmFighter", "BlastHothead", "FrostfireProdigy", "GoldenChampion"'
r('"FoxRascal", "CrimsonMoon" } do\n		local cost','"FoxRascal", "CrimsonMoon", '+W3+' } do\n		local cost')
r('ck("thirteen are out: " .. n, n == 13)','ck("twenty are out: " .. n, n == 20)')
r('CrimsonMoon = { 0.92, 1.08 } } do','CrimsonMoon = { 0.92, 1.08 }, BlindfoldMage = { 0.92, 1.08 }, ShadowSummoner = { 0.95, 1.10 }, CurseTyrant = { 0.92, 1.08 }, PolearmFighter = { 0.95, 1.10 }, BlastHothead = { 0.95, 1.10 }, FrostfireProdigy = { 0.94, 1.09 }, GoldenChampion = { 0.93, 1.09 } } do')
r('	elseif part == "other" then\n','''	elseif part == "BlindfoldMage" then
		for l, w in { [0] = { 3.4, 5, 16, 18, 10 }, [2] = { 3.9, 6, 16, 18, 10 }, [4] = { 3.9, 6, 16, 20, 12 }, [6] = { 3.9, 6, 18, 20, 12 } } do
			be(part, l) local sk = cast("Q", 0.3) local s = e.singularities[1] ck(string.format("A%d Q hole r %d for %.1f s", l, s.radius, s.untilT - now()), s.radius == w[3] and near(s.untilT - now(), w[1] - 0.3, 0.2))
			idle(2.6) ck("A" .. l .. " Q crushes " .. #bossLog .. " x " .. bossLog[1], #bossLog == w[2] and near(bossLog[1], 14 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("E", 0.8) local ax, az = HP.Aim(e) local far = 0 for _, h in log do far = math.max(far, math.sqrt((h.b.homeX or h.b.x) ^ 2 * 0 + ((h.b.homeX or h.b.x) - ax) ^ 2 + ((h.b.homeZ or h.b.z) - az) ^ 2)) end ck(string.format("A%d E pushed %d, furthest %.1f", l, #log, far), #log > 0 and far <= w[4] and #kinds("awlimit") == 0)
			cast("R", 0.4) far = 0 for _, h in log do far = math.max(far, math.abs(h.b.x)) end ck("A" .. l .. " R erased " .. #log .. ", side " .. far, far <= w[5] and #log > 0 and near(sum(bossLog), st.hero.Skills.R.BossDamage * m(part, l) * sm, 1))
		end
		for _, x in { { 5, 0, 0 }, { 6, 0, 1 }, { 6, 7, 0 } } do -- level, seconds since Q, blasts
			be(part, x[1]) task.defer(function() if A.GetMods(part, x[1]).Limitless then local ax, az = HP.Aim(e) e.powers["awlimit" .. p.UserId] = { x = ax, z = az, at = now() - x[2] } end end)
			cast("E", 1) local n = 0 for _, h in log do n += h.d == 4 and 1 or 0 end ck(string.format("A%d Q then E after %d s: blasts %d, hit for 4: %d", x[1], x[2], #kinds("awlimit"), n), #kinds("awlimit") == x[3] and (n > 0) == (x[3] == 1))
		end
		be(part, 6) cast("Q", 0.3) ck("A6 Q leaves its mark", e.powers["awlimit" .. p.UserId] ~= nil)
	elseif part == "ShadowSummoner" then
		for l, w in { [0] = { 5, 8, 5, 11 }, [2] = { 6, 8, 5, 11 }, [4] = { 6, 10, 5.8, 11 }, [6] = { 6, 10, 5.8, 13 } } do
			be(part, l) cast("Q", 1.6) ck("A" .. l .. " Q steps " .. #kinds("prop") .. ", beasts " .. #kinds("awwolf") .. ", hits " .. #log, #kinds("prop") == 2 * w[1] and #kinds("awwolf") == (l == 6 and 1 or 0) and #bossLog == 1 and #log > 0)
			if l == 6 then ck("third beast " .. #kinds("awwolf")[1].Points - 1 .. " leaps, r " .. kinds("awwolf")[1].Radius, #kinds("awwolf")[1].Points == 7 and kinds("awwolf")[1].Radius == 4.2) end
			cast("E", 1.2) ck("A" .. l .. " E r " .. kinds("sky")[1].Radius .. " x" .. #kinds("sky"), kinds("sky")[1].Radius == w[3] and #kinds("sky") == 7)
			local sk = cast("R", 1.4) local rg = kinds("ring") ck(string.format("A%d R turns %d, last r %.1f, boss %d of %.1f", l, #rg, rg[#rg].Radius, sum(bossLog), sk.BossDamage * m(part, l) * sm), #rg == w[2] and near(rg[#rg].Radius, w[4], 0.01) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 0.51))
		end
	elseif part == "CurseTyrant" then
		for l, w in { [0] = { 3, 17, 14, 1.2 }, [2] = { 5, 17, 14, 1.2 }, [4] = { 5, 19, 18, 1.2 }, [6] = { 5, 19, 18, 1.5 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q cuts " .. #kinds("cut"), #kinds("cut") == w[1])
			cast("E", 0.6) ck("A" .. l .. " E blast " .. kinds("nova")[1].Radius - 2, kinds("nova")[1].Radius == w[2])
			local sk = cast("R", 3.15) local cuts = #kinds("cut") ck(string.format("A%d R %d cuts of width %.1f down the street, %d on the boss, boss %d of %.1f", l, cuts, kinds("cut")[1].Width, #kinds("slay"), sum(bossLog), sk.BossDamage * m(part, l) * sm), cuts == w[3] and kinds("cut")[1].Width == w[4] and #kinds("slay") == 23 and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 0.51))
			table.clear(log) idle(1.5) local only = true for _, h in log do only = only and h.d == 2 end ck("A" .. l .. " after R: cuts " .. #kinds("awshrine") .. ", hits " .. dmgs() .. ", sign " .. #kinds("awdomain"), #kinds("awshrine") == (l == 6 and 6 or 0) and only and (#log > 0) == (l == 6) and #kinds("awdomain") == (l == 6 and 1 or 0))
		end
	elseif part == "PolearmFighter" then
		for l, w in { [0] = { 2.5, 5, 1.5, 1 }, [2] = { 3, 5, 1.5, 1 }, [4] = { 3, 5.5, 1.5, 2 }, [6] = { 3, 5.5, 1.65, 2 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.1f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25))
			HP.BlockHit(e, ball, e.blocks[10]) HP.BlockHit(e, ball, e.blocks[20]) local ones = #log for _, h in log do if h.d ~= 1 and h.d ~= 2 then ck("shock of " .. h.d, false) end end ck("A" .. l .. " Q first block: shocks " .. #kinds("awstaff") .. ", neighbours " .. ones, #kinds("awstaff") == (l >= 2 and 1 or 0) and (l < 2 or ones >= 1))
			cast("E", 0.5) local rows = {} for _, h in log do rows[h.b.z] = h.d end local n = 0 for _ in rows do n += 1 end ck("A" .. l .. " E rows " .. n .. " " .. dmgs(), n == w[4])
			cast("R", 0.4) ck(string.format("A%d R %.1f s x%.2f", l, ball.transformUntil - now(), ball.transformDamageMult), near(ball.transformUntil - now(), w[2] - 0.3, 0.25) and ball.transformDamageMult == w[3])
			table.clear(log) table.clear(vfx) HP.WallBounce(e, ball) task.wait(0.4) ck("A" .. l .. " off the wall: blades " .. #kinds("awknife") .. ", " .. dmgs(), #kinds("awknife") == (l == 6 and 1 or 0) and (l < 6 or (function() for _, h in log do if h.d == 2 then return true end end end)()))
		end
		-- the whole dance, left alone: how often the rail is met, and what it does to the boss
		for _, l in { 5, 6 } do
			be(part, l) cast("R", 0.12, true) local t = os.clock() while os.clock() - t < 6.5 do e.hearts = e.maxHearts or e.hearts task.wait() end
			ck(string.format("A%d a real dance: boss %d in %d blows, rail blades %d, slashes %d", l, sum(bossLog), #bossLog, #kinds("awknife"), #kinds("cut")), (#kinds("awknife") >= 2) == (l == 6))
		end
		-- the staff's flight breaks the first block itself
		be(part, 6) cast("Q", 1.2, true) ck("A6 the flight's first block: shocks " .. #kinds("awstaff"), #kinds("awstaff") == 1)
	elseif part == "BlastHothead" then
		for l, w in { [0] = { 1.8, 4, 11, 2, 26 }, [2] = { 2.2, 6, 11, 2, 26 }, [4] = { 2.2, 6, 12.5, 3, 26 }, [6] = { 2.2, 6, 12.5, 3, 28 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q width " .. kinds("beam")[1].Width .. ", bursts " .. #kinds("boom"), kinds("beam")[1].Width == w[1] and #kinds("boom") == w[2])
			cast("E", 0.6) ck("A" .. l .. " E blasts " .. #kinds("nova") .. " r " .. kinds("nova")[1].Radius - 1, #kinds("nova") == w[4] and kinds("nova")[1].Radius - 1 == w[3])
			local sk = cast("R", 1) ck("A" .. l .. " R big blast " .. kinds("nova")[1].Radius - 11 .. ", boss " .. sum(bossLog), kinds("nova")[1].Radius == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 4) and #kinds("awpop") == 0)
		end
		-- real blocks: three in a row 4.5 apart, the middle one is broken by the skill
		local stub = e.DamageBlock
		for _, l in { 5, 6 } do
			be(part, l) cast("Q", 0.4) clear() local a, b, c, d = e:CreateBlock("Stall", 0, -14.5), e:CreateBlock("Normal", 0, -10), e:CreateBlock("Stall", 0, -5.5), e:CreateBlock("Stall", 9, -10)
			for _, x in { a, c, d } do x.hp, x.maxHP = 50, 50 end b.hp = 1 e.DamageBlock = nil table.clear(vfx)
			local cc = { e = e, pl = p, sk = st.hero.Skills.Q, color = Color3.new(1, 1, 1), x = 0, z = -24, x0 = 0, z0 = 8, ball = ball, pow = 1, cast = 0 }
			local seen = {} e.DamageBlock = function(s, bk, dm, ...) seen[bk] = (seen[bk] or 0) + 1 return getmetatable(e).__index.DamageBlock(s, bk, dm, ...) end
			local hp = { a.hp, c.hp, d.hp } HP.Cast.ArmorPiercingBlast(cc) local first = { hp[1] - a.hp, hp[2] - c.hp, hp[3] - d.hp } task.wait(0.5)
			ck(string.format("A%d a block broken by Q: its neighbours lost %d %d, the far one %d, hit %d times, pictures %d of %d", l, first[1], first[2], first[3], seen[a], #kinds("awpop"), #kinds("awpop") > 0 and #kinds("awpop")[1].Points or 0), b.destroyed and first[3] == 0 and #kinds("awpop") == (l == 6 and 1 or 0))
			e.DamageBlock = stub
		end
		-- a full street with its real blocks: no chain without end, no error
		be(part, 6) cast("Q", 0.3) clear() e:SpawnInitialLayout() e.DamageBlock = nil local n0 = e:GetActiveBlockCount() ball = ballIn() local ax, az = HP.Aim(e) table.clear(vfx) HP.Land(e, p, st.hero.Skills.R, Color3.new(1, .5, 0), ax, az, ball, 0) task.wait(1.6) ck("A6 R on a real street: " .. n0 .. " -> " .. e:GetActiveBlockCount() .. ", pictures " .. #kinds("awpop"), #kinds("awpop") >= 1) e.DamageBlock = stub
	elseif part == "FrostfireProdigy" then
		for l, w in { [0] = { 16, 5, 24, 24 }, [2] = { 20, 5, 24, 24 }, [4] = { 20, 6, 35, 24 }, [6] = { 20, 6, 35, 26 } } do
			be(part, l) cast("Q", 0.6) local ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " Q froze " .. ice, ice == w[1])
			cast("E", 1) local top, ones = 0, 0 for _, h in log do top = math.max(top, h.d) ones += h.d == 1 and 1 or 0 end ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " E hits " .. dmgs() .. ", frozen " .. ice .. ", cold " .. #kinds("awfrost"), (top == w[2] or top == w[2] + 1) and #kinds("awfrost") == (l == 6 and 1 or 0) and (ones > 0) == (l == 6) and (l == 6 and ice > 9 or l < 6 and ice == 9))
			local sk = cast("R", 1.5) ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " R froze " .. ice .. " of " .. #e.blocks .. ", blast " .. kinds("nova")[1].Radius - 11 .. ", boss " .. sum(bossLog) .. ", cold " .. #kinds("awfrost"), ice == w[3] and kinds("nova")[1].Radius == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 3) and #kinds("awfrost") == (l == 6 and 1 or 0))
		end
	elseif part == "GoldenChampion" then
		for l, w in { [0] = { 6, 8, 2.4, 14, 12 }, [2] = { 7, 10, 2.4, 14, 12 }, [4] = { 7, 10, 2.8, 17, 12 }, [6] = { 7, 10, 2.8, 17, 14 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q wind " .. kinds("gale")[1].Width .. ", hits " .. #log, kinds("gale")[1].Width == w[1] and #log > 0)
			cast("E", 0.6) ck("A" .. l .. " E lines " .. kinds("cut")[1].Width .. ", blast " .. kinds("boom")[1].Radius, kinds("cut")[1].Width == w[3] and kinds("boom")[1].Radius == w[2])
			st.energy = 0 local sk = cast("R", 1) ck("A" .. l .. " R wave " .. kinds("breaker")[1].Radius - 1 .. ", wind " .. kinds("gale")[1].Width .. ", boss " .. sum(bossLog) .. ", energy " .. st.energy .. ", smiles " .. #kinds("awsmile"), kinds("breaker")[1].Radius == w[4] + 1 and kinds("gale")[1].Width == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and st.energy == (l == 6 and 15 or 0) and #kinds("awsmile") == (l == 6 and 1 or 0))
		end
		-- two on the team, one of them nearly full
		local mate = table.clone(st) mate.energy, mate.x = G.ENERGY_MAX - 5, 9 local fakeP = { UserId = -5, Name = "Mate" } st.energy = 0 be(part, 6) cast("Q", 0.2)
		task.defer(function() e.playerStates = { [p] = st, [fakeP] = mate } end) st.energy = 0 cast("R", 0.5) e.playerStates = { [p] = st } ck("team smile: " .. st.energy .. " and " .. mate.energy .. " of " .. G.ENERGY_MAX, st.energy == 15 and mate.energy == G.ENERGY_MAX and #kinds("awsmile") == 2)
	elseif part == "other" then
''')
r('#kinds("awwolf")[1].Points','#(kinds("awwolf")[1].Points)',2); r('#kinds("awpop")[1].Points','#(kinds("awpop")[1].Points)')
open(D+'aw1_unit.luau','w',encoding='utf-8',newline='').write(t.replace('\n','\r\n') if crlf else t)
p=open(D+'aw1_unit.py',encoding='utf-8',newline='').read()
a='"FoxRascal","CrimsonMoon","other"'; assert p.count(a)==1
open(D+'aw1_unit.py','w',encoding='utf-8',newline='').write(p.replace(a,'"FoxRascal","CrimsonMoon",'+W3.replace(', ',',')+',"other"'))
