"""aw5_mktest.py : one-time - Wave 4 cases into aw1_unit.luau / aw1_unit.py (already applied - do not rerun)"""
import os
D=os.path.dirname(os.path.abspath(__file__))+'/'
t=open(D+'aw1_unit.luau',encoding='utf-8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
def r(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
r('OrangeFighter','OrangeReaper',t.count('OrangeFighter')) # the "later wave" hero is now one of wave 5
H=["CheckeredBlade","SleepyThunder","OrangeFighter","RoyalPrince","AntiMagicBoy","WindProdigy","StarDelinquent","GoldenNightLord"]
W=", ".join(f'"{h}"' for h in H)
r('"FrostfireProdigy", "GoldenChampion" } do\n		local cost','"FrostfireProdigy", "GoldenChampion", '+W+' } do\n		local cost')
r('ck("twenty are out: " .. n, n == 20)','ck("twenty-eight are out: " .. n, n == 28)')
N=dict(CheckeredBlade=(.93,1.09),SleepyThunder=(.94,1.09),OrangeFighter=(.92,1.08),RoyalPrince=(.94,1.09),AntiMagicBoy=(.94,1.09),WindProdigy=(.95,1.10),StarDelinquent=(.93,1.09),GoldenNightLord=(.94,1.09))
r('GoldenChampion = { 0.93, 1.09 } } do','GoldenChampion = { 0.93, 1.09 }, '+", ".join(f"{k} = {{ {a:.2f}, {b:.2f} }}" for k,(a,b) in N.items())+' } do')
r('	local ball\n	-- parks','	local ball\n	local extra -- runs once, after the test street is laid\n	-- parks')
r('		table.clear(log) table.clear(bossLog) table.clear(vfx)\n		ball.x, ball.z','		if extra then extra() end\n		table.clear(log) table.clear(bossLog) table.clear(vfx)\n		ball.x, ball.z')
r('	elseif part == "other" then\n','''	elseif part == "CheckeredBlade" then
		for l, w in { [0] = { 5, 4, 3, 4.5, 4.5 }, [2] = { 5.5, 5, 3, 4.5, 4.5 }, [4] = { 5.5, 5, 3.5, 5.5, 4.5 }, [6] = { 5.5, 5, 3.5, 5.5, 5 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.2f s, wave %.2f s", l, ball.transformUntil - now(), ball.wavePath.untilT - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25) and near(ball.wavePath.untilT - now(), w[1] - 0.3, 0.25))
			cast("E", 0.3) for i = 1, 7 do HP.BlockHit(e, ball, e.blocks[i * 4]) end local rg = e.powers._fireRings ck(string.format("A%d E rings %d of r %.1f for %.2f s", l, #rg, rg[1].r, rg[1].untilT - now()), #rg == w[2] and rg[1].r == w[4] and near(rg[1].untilT - now(), w[3], 0.05))
			table.clear(log) idle(1.2) ck("A" .. l .. " E burns " .. #log, #log > 0)
			local sk = cast("R", w[5] + 0.6, true) local full = sk.BossDamage * m(part, l) * sm local n = #(e.powers._fireRings or {})
			ck(string.format("A%d R half loops %d, rings dropped %d (%d left), boss %.0f of %.0f..%.0f", l, #kinds("firedragon"), #kinds("awdance"), n, sum(bossLog), full, full * 1.45), (#kinds("awdance") >= 3) == (l == 6) and (n > 0) == (l == 6) and sum(bossLog) >= full - 2 and ball.figure8 == nil)
			if l == 6 then idle(4) ck("A6 rings burn out", #e.powers._fireRings == 0) end
		end
	elseif part == "SleepyThunder" then
		for l, w in { [0] = { 22, 6, 14, 3, 3.5 }, [2] = { 25, 7, 14, 3, 3.5 }, [4] = { 25, 7, 16, 4, 3.5 }, [6] = { 25, 7, 16, 4, 4 } } do
			be(part, l) local sk = cast("Q", 0.6) local d = kinds("thunderdash")[1] local far = (d.To - d.Position) * Vector3.new(1, 0, 1) local th, n3 = kinds("awthunder"), 0 for _, h in log do n3 += h.d == 3 and 1 or 0 end
			ck(string.format("A%d Q dash %.1f, bolts %d, hits for 3: %d", l, far.Magnitude, th[1] and #th[1].Points or 0, n3), near(far.Magnitude, w[1], 0.1) and #th == (l == 6 and 1 or 0) and n3 == (l == 6 and 2 or 0))
			cast("E", 1.9, true) local n, long = 0, 0 for _, x in kinds("thunderdash") do if x.Width == 2.6 then n += 1 long = math.max(long, ((x.To - x.Position) * Vector3.new(1, 0, 1)).Magnitude) end end ck(string.format("A%d E dashes %d, longest %.1f", l, n, long), n == w[2] and near(long, w[3], 0.1))
			sk = cast("R", w[5] + 0.7, true) local full = sk.BossDamage * m(part, l) * sm ck(string.format("A%d R boss %d in %d blows of %.0f", l, sum(bossLog), #bossLog, full), #bossLog == w[4] and near(sum(bossLog), full * (1 + 0.35 * (w[4] - 1)), 3))
		end
		be(part, 6) extra = clear cast("Q", 0.6) extra = nil ck("A6 Q on an empty street", #(kinds("awthunder")[1].Points) == 0)
	elseif part == "OrangeFighter" then
		for l, w in { [0] = { 5, 5, 1.5, 16, 1.3 }, [2] = { 5.5, 7, 1.5, 16, 1.3 }, [4] = { 5.5, 7, 1.65, 19, 1.3 }, [6] = { 5.5, 7, 1.65, 19, 1.4 } } do
			be(part, l) local sk = cast("Q", 0.4) ck(string.format("A%d Q %.2f s x%.2f, pierces %s", l, ball.transformUntil - now(), ball.transformDamageMult, tostring(ball.piercing)), near(ball.transformUntil - now(), w[1] - 0.3, 0.25) and near(ball.transformDamageMult, w[3] * (sk.Power or 1), 0.01) and (ball.piercing == true) == (l == 6) and #kinds("awgod") == (l == 6 and 1 or 0))
			cast("E", 0.8) local ax, az = HP.Aim(e) local want = 0 for _, x in e.blocks do want += ((x.homeX or x.x) - ax) ^ 2 + ((x.homeZ or x.z) - az) ^ 2 <= w[2] ^ 2 and 1 or 0 end ck(string.format("A%d E hits %d, in reach of %d: %d", l, #log, w[2], want), #log == want and want > 0)
			sk = cast("R", 0.8) local full = sk.BossDamage * m(part, l) * sm ck(string.format("A%d R width %d, boss %d of %.1f", l, kinds("wishesorb")[1].Width, sum(bossLog), full), kinds("wishesorb")[1].Width == w[4] and near(sum(bossLog), full, 1))
			local team = { [p] = st } for i = 1, 3 do local mate = table.clone(st) mate.x = i * 7 team[{ UserId = -i, Name = "Mate" .. i }] = mate end
			task.defer(function() e.playerStates = team end) cast("R", 0.8) e.playerStates = { [p] = st } ck(string.format("A%d R with three mates x%.2f", l, sum(bossLog) / full), near(sum(bossLog), full * w[5], 1))
		end
		for _, l in { 5, 6 } do -- a real flight: through the street, and off the boss
			be(part, l) cast("Q", 0.3) table.clear(log) table.clear(bossLog) ball.x, ball.z, ball.vx, ball.vz = 0, 10, 0, -40 ball.steerAt = nil local up, t = 10, os.clock() local first repeat task.wait() if ball.vz > 0 and not first then first = ball.z end up = math.min(up, ball.z) until os.clock() - t > 1.1
			ck(string.format("A%d first turned back at z %.1f, blocks met %d, boss blows %d", l, first or -99, #log, #bossLog), l == 5 and first and first > -2 or l == 6 and #log >= 4 and #bossLog >= 1 and #bossLog <= 3)
		end
		idle(5.5) ck("A6 the form is over: pierces " .. tostring(ball.piercing), not ball.piercing and ball.transformBehavior == nil)
	elseif part == "RoyalPrince" then
		for l, w in { [0] = { 8, 3, 7, 6, 14 }, [2] = { 9, 4, 7, 6, 14 }, [4] = { 9, 4, 8, 8, 14 }, [6] = { 9, 4, 8, 8, 16 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q cross blast " .. kinds("boom")[1].Radius, kinds("boom")[1].Radius == w[4])
			cast("E", 0.3) local mines, one = 0, nil for _, x in e.blocks do if x.bigBang then mines += 1 one = one or x end end local left = one.bigBang.untilT - now() table.clear(vfx) HP.BlockHit(e, ball, one) local r0 = kinds("boom")[1].Radius
			ck(string.format("A%d E mines %d for %.1f s, one blow sets off %d of r %d", l, mines, left, #kinds("boom"), r0), mines == w[2] and near(left, w[1] - 0.2, 0.25) and #kinds("boom") == w[2] and r0 == w[3])
			local sk = cast("R", 0.9) local full = sk.BossDamage * m(part, l) * sm ck(string.format("A%d R width %d, boss %s of %.1f, violet %d", l, kinds("beam")[1].Width, table.concat(bossLog, "+"), full, #kinds("awroyal")), kinds("beam")[1].Width == w[5] and near(sum(bossLog), full * (l == 6 and 1.15 or 1), 1.1) and #kinds("awroyal") == (l == 6 and 1 or 0) and (l < 6 or kinds("awroyal")[1].Width == 8))
		end
	elseif part == "AntiMagicBoy" then
		for l, w in { [0] = { 5, 3, 5, 8, 6, 100 }, [2] = { 5.5, 4, 5, 8, 6, 100 }, [4] = { 5.5, 4, 6, 10, 6, 100 }, [6] = { 5.5, 4, 6, 10, 7, 140 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.2f s", l, ball.antiMagicUntil - now()), near(ball.antiMagicUntil - now(), w[1] - 0.3, 0.25))
			local sk = cast("E", 0.3) local s = e.powers["antireflect" .. p.UserId] local left = s.untilT - now() local miss = HP.CheckReflect(e, ball.x - w[4] - 0.4, ball.z) local n, dmg = 0, 0 for _ = 1, 8 do local ok, d = HP.CheckReflect(e, ball.x - w[4] + 0.2, ball.z) if ok then n += 1 dmg = d end end
			ck(string.format("A%d E %.1f s, sends back %d of %d dmg, further out %s", l, left, n, dmg, tostring(miss)), near(left, w[3] - 0.2, 0.25) and n == w[2] and not miss and near(dmg, 45 * (sk.Power or 1) * m(part, l), 0.51))
			local ai, cut, one = e.bossAI, 0, nil local ab = rawget(ai, "Absorb") ai.shield = { HP = 200, Max = 400 } ai.Absorb = function(_, x) cut += x return 0 end
			local real, broke = e.DamageBlock, false extra = function() one = e:CreateBlock("RuneStone", 0, 8) e:SetWard(one, true) end
			e.DamageBlock = function(z, bk, ...) if bk == one then getmetatable(e).__index.DamageBlock(z, bk, ...) broke = bk.destroyed return end return real(z, bk, ...) end
			sk = cast("R", 0.6) e.DamageBlock, extra, ai.shield, ai.Absorb = real, nil, nil, ab
			ck(string.format("A%d R width %d, shield of 200 loses %d, warded rune stone broken %s, boss %d, glyphs %d", l, kinds("antimagic")[1].Width, cut, tostring(broke), sum(bossLog), #kinds("awrune")), kinds("antimagic")[1].Width == w[5] and cut == w[6] and broke and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #kinds("awrune") == (l == 6 and 1 or 0) and (l < 6 or #(kinds("awrune")[1].Points) == 1))
		end
	elseif part == "WindProdigy" then
		for l, w in { [0] = { 4, 8, 20, 1, 75 }, [2] = { 4.5, 9.5, 20, 1, 75 }, [4] = { 4.5, 9.5, 24, 2, 75 }, [6] = { 4.5, 9.5, 24, 2, 68 } } do
			be(part, l) cast("R", 0.4) ck(string.format("A%d R rides %.2f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25) and ball.piercing)
			cast("Q", 0.3) local lp = ball.orbitLoop ck(string.format("A%d Q loop r %.1f at %.1f %.1f", l, kinds("windloop")[1].Radius, lp and lp.cx or 0, lp and lp.cz or 0), kinds("windloop")[1].Radius == w[2] and lp ~= nil and lp.r == w[2] and math.abs(lp.cx) + lp.r < e.halfWidth and lp.cz + lp.r < G.PADDLE_Z)
			cast("E", 0.3) ball.swapBoost, ball.swapBoostUntil = nil, nil local dur = kinds("tailwind")[1].Duration local got = {} for i = 1, 4 do got[i] = HP.CheckSylphSave(e, ball) and 1 or 0 if i ~= 1 then idle(1.1) end end
			-- 1st: saved, 2nd at once: not; 3rd and 4th a second later each
			ck(string.format("A%d E %d s, saves %s, ball then x%s, spirits %d", l, dur, table.concat(got, " "), tostring(ball.swapBoost), #kinds("awgale")), dur == w[3] and table.concat(got, " ") == (w[4] == 2 and "1 0 1 0" or "1 0 0 0") and ball.swapBoost == (l == 6 and 1.3 or nil) and #kinds("awgale") == (l == 6 and 2 or 0))
			ck("A" .. l .. " E costs " .. e:SkillCost(p, st.hero.Skills.E) .. ", Q " .. e:SkillCost(p, st.hero.Skills.Q), e:SkillCost(p, st.hero.Skills.E) == w[5] and e:SkillCost(p, st.hero.Skills.Q) == st.hero.Skills.Q.Cost)
		end
		-- the real key with 70 energy, and a real fall
		for _, l in { 4, 6 } do
			be(part, l) cast("Q", 0.2) idle(1.5) ballIn() st.energy = 70 local ok = e:TriggerUltimate(p, "E") local after = st.energy ck(string.format("A%d with 70 energy: %s, left %.0f", l, tostring(ok), after), ok == (l == 6) and near(after, l == 6 and 2 or 70, 0.5))
			if l == 6 then task.wait(3.5) ballIn() table.clear(vfx) local balls = #e.balls e:ClearBallTransform(ball) ball.x, ball.z, ball.vx, ball.vz = 28, 36.6, 0, 26 task.wait(0.35) ck(string.format("A6 a real fall: z %.1f vz %.1f, balls %d of %d, x%s for %.1f s", ball.z, ball.vz, #e.balls, balls, tostring(ball.swapBoost), (ball.swapBoostUntil or 0) - now()), ball.vz < 0 and #e.balls == balls and ball.swapBoost == 1.3 and #kinds("awgale") == 1) end
		end
		table.clear(e.powers)
	elseif part == "StarDelinquent" then
		for l, w in { [0] = { 8, 0, 3, 1.8 }, [2] = { 10, 0, 3, 1.8 }, [4] = { 10, 10, 3.5, 1.8 }, [6] = { 10, 10, 3.5, 2.4 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 24, 23) end cast("Q", 1.1) ck("A" .. l .. " Q near: punches " .. #log, #log == w[1])
			extra = function() clear() e:CreateBlock("Stall", 24, 20.1) end cast("Q", 1.1) extra = nil ck("A" .. l .. " Q 8.85 away: " .. #log, #log == w[2])
			local sk = cast("E", 0.6) ck("A" .. l .. " E width " .. kinds("beam")[1].Width .. ", hits " .. #log .. ", boss " .. sum(bossLog), kinds("beam")[1].Width == w[4] and near(sum(bossLog), 85 * (sk.Power or 1) * m(part, l) * sm, 1) and #log > 0)
			sk = cast("R", 0.3) local stop = e.powers._timeStopPierceUntil - now() idle(4) local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R stops time %.2f s, boss %s = %d of %.0f, hang %d, star %d", l, stop, table.concat(bossLog, "+"), sum(bossLog), full, #kinds("awstop"), #kinds("awstar")), near(stop, w[3] - 0.2, 0.25) and near(sum(bossLog), full * (l == 6 and 1.15 or 1), 4) and #kinds("awstop") == (l == 6 and 1 or 0) and #kinds("awstar") == (l == 6 and 1 or 0) and (l < 6 or near(bossLog[#bossLog], full * 0.15, 1)))
		end
	elseif part == "GoldenNightLord" then
		for l, w in { [0] = { 5, 3, 12, 2.5 }, [2] = { 7, 3, 12, 2.5 }, [4] = { 7, 4, 15, 2.5 }, [6] = { 7, 4, 15, 3 } } do
			be(part, l) cast("Q", 0.4) ck("A" .. l .. " Q knives " .. #kinds("knife"), #kinds("knife") == w[1])
			local sk = cast("E", 1) ck("A" .. l .. " E " .. dmgs(), #log == 6 and log[1].d == w[2] and near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", w[4] + 1.2) local hang = 0 for _, d in kinds("knife") do if d.Hold then hang += 1 ck("hold", d.Hold == w[4] or nil) out[#out] = nil end end local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R knives %d, stick %d, boss %d of %.1f, spare %d", l, hang, #log, sum(bossLog), full, #kinds("awspare")), hang == w[3] and #log == w[3] and near(sum(bossLog), full, 1) and #kinds("awspare") == 0)
			extra = clear cast("R", w[4] + 1.2) extra = nil local sp = kinds("awspare")[1] ck(string.format("A%d R on an empty street: boss %d of %.1f, spare %d", l, sum(bossLog), full, sp and #sp.Points or 0), near(sum(bossLog), full + (l == 6 and 150 or 0), 1) and (l == 6 and #sp.Points == 15 or l < 6 and sp == nil))
		end
	elseif part == "other" then
''')
open(D+'aw1_unit.luau','w',encoding='utf-8',newline='').write(t.replace('\n','\r\n') if crlf else t)
p=open(D+'aw1_unit.py',encoding='utf-8',newline='').read(); a='"GoldenChampion","other"'; assert p.count(a)==1
open(D+'aw1_unit.py','w',encoding='utf-8',newline='').write(p.replace(a,'"GoldenChampion",'+W.replace(' ','')+',"other"'))
