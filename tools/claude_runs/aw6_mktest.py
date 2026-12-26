"""aw6_mktest.py : one-time - Wave 5 cases and the audit of all 36 into aw1_unit.luau / aw1_unit.py (already applied - do not rerun)"""
import os,re
D=os.path.dirname(os.path.abspath(__file__))+'/'
t=open(D+'aw1_unit.luau',encoding='utf-8',newline='').read(); crlf='\r\n' in t; t=t.replace('\r\n','\n')
def r(a,b,n=1):
    global t
    assert t.count(a)==n,(t.count(a),a[:80]); t=t.replace(a,b)
H=["OrangeReaper","SnowMaiden","SpinningCaptain","WallBreaker","SpikyAngler","SilverAssassin","ShadowSovereign","GoldenDancer"]
W=", ".join(f'"{h}"' for h in H)
r('"StarDelinquent", "GoldenNightLord" } do\n		local cost','"StarDelinquent", "GoldenNightLord", '+W+' } do\n		local cost')
# there is no later wave any more: these checks turn the clock back to wave 4 for a moment
r('	q = call(D.ConvertDupeToShards, s, "OrangeReaper", 1) ck(','	A.WAVE = 4 q = call(D.ConvertDupeToShards, s, "OrangeReaper", 1) A.WAVE = 5 ck(')
r('	q = call(D.AwakenHero, later, "OrangeReaper") ck(','	A.WAVE = 4 q = call(D.AwakenHero, later, "OrangeReaper") A.WAVE = 5 ck(')
r('		ck("later wave: neutral, no nerf"','		A.WAVE = 4 ck("later wave: neutral, no nerf"')
r('next(A.GetMods("OrangeReaper", 0), "SkillDmgMult") == nil)\n','next(A.GetMods("OrangeReaper", 0), "SkillDmgMult") == nil) A.WAVE = 5\n')
r('		be("OrangeReaper", 0) local sk = cast("R", 3) ck(','		A.WAVE = 4 be("OrangeReaper", 0) local sk = cast("R", 3) A.WAVE = 5 ck(')
r('ck("twenty-eight are out: " .. n, n == 28)','''ck("thirty-six are out: " .. n, n == 36)
		local roster, order = 0, { "Stat", "Ability", "Stat", "Ability", "Stat", "Awakened" }
		for id, h in G.HeroById do -- the audit: every hero of the roster, every level
			roster += 1
			local spec, bad, last, seen = A.Heroes[id], {}, 0, {}
			if not A.IsReleased(id) or not spec or #spec.Levels ~= 6 then table.insert(bad, "not out") else
				for l, v in spec.Levels do
					if v.Kind ~= order[l] or #v.Title == 0 or #v.Desc == 0 then table.insert(bad, "A" .. l .. " " .. v.Kind) end
					if l % 2 == 1 then if (v.Dmg or 0) <= last then table.insert(bad, "A" .. l .. " dmg") end last = v.Dmg or 0 elseif next(v.Mods or {}) == nil then table.insert(bad, "A" .. l .. " empty") end
					local a, b2 = A.GetMods(id, l - 1), A.GetMods(id, l) local new = false for k, x in b2 do if k ~= "Level" and k ~= "Awake" and a[k] ~= x then new = true end end if not new then table.insert(bad, "A" .. l .. " changes nothing") end
				end
				if A.CostToTop(h.Rarity, 0) ~= ({ Common = 24, Rare = 20, Epic = 9, Legendary = 8, Mythic = 7, Prism = 6 })[h.Rarity] then table.insert(bad, "cost") end
			end
			ck("audit " .. id .. " " .. h.Rarity .. " wave " .. (spec and spec.Wave or "-") .. " " .. table.concat(bad, ", "), #bad == 0)
		end
		ck("roster of " .. roster .. ", all audited", roster == 36)''')
N=dict(OrangeReaper=(.92,1.08),SnowMaiden=(.95,1.10),SpinningCaptain=(.93,1.09),WallBreaker=(.93,1.09),SpikyAngler=(.94,1.09),SilverAssassin=(.94,1.09),ShadowSovereign=(.92,1.08),GoldenDancer=(.95,1.10))
r('GoldenNightLord = { 0.94, 1.09 } } do','GoldenNightLord = { 0.94, 1.09 }, '+", ".join(f"{k} = {{ {a:.2f}, {b:.2f} }}" for k,(a,b) in N.items())+' } do')
r('	elseif part == "other" then\n','''	elseif part == "OrangeReaper" then
		for l, w in { [0] = { 5, 3, 3, 9, 9 }, [2] = { 6, 3, 4, 9, 9 }, [4] = { 6, 3, 4, 10, 11 }, [6] = { 6, 4, 4, 10, 11 } } do
			be(part, l) local sk = cast("Q", 0.6) local x, fits = w[2] * m(part, l), #log > 0 for _, h in log do fits = fits and (h.d == math.floor(x) or h.d == math.ceil(x)) end
			ck(string.format("A%d Q width %d, %s, boss %d", l, kinds("crescent")[1].Width, dmgs(), sum(bossLog)), kinds("crescent")[1].Width == w[1] and fits and near(sum(bossLog), 65 * (sk.Power or 1) * m(part, l) * sm, 1))
			cast("E", 1.3, true) local far = {} for _, d in kinds("tripleBlink") do table.insert(far, math.floor(((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude * 10 + 0.5) / 10) end ck("A" .. l .. " E blinks " .. table.concat(far, " "), #far == w[3] and far[1] == w[4] and far[3] == w[4])
			sk = cast("R", 1.2) local n3, sides = 0, {} for _, h in log do if h.d == 3 then n3 += 1 sides[h.b.x > 0] = true end end local mo = kinds("awmoons")
			ck(string.format("A%d R width %d, boss %d, moons %d hit %d for 3", l, kinds("crescent")[1].Width, sum(bossLog), #mo, n3), kinds("crescent")[1].Width == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #mo == (l == 6 and 1 or 0) and (l == 6 and n3 >= 6 and sides[true] and sides[false] and mo[1].Width == 4 and #mo[1].Points == 2 or l < 6 and n3 == 0))
		end
	elseif part == "SnowMaiden" then
		local real = getmetatable(e).__index.DamageBlock
		for l, w in { [0] = { 6, 9, 6, 4, 8, 1.5 }, [2] = { 7, 11, 6, 4, 8, 1.5 }, [4] = { 7, 11, 7, 5, 8, 1.5 }, [6] = { 7, 11, 7, 5, 9, 1.75 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 28, 19.5) e:CreateBlock("Stall", 28, 17.8) end cast("Q", 0.2) extra = nil
			local n, one = 0, nil for _, x in e.blocks do if x.brittleUntil then n += 1 one = x end end
			ck(string.format("A%d Q r %d reaches %d, brittle %.2f s", l, kinds("icering")[1].Radius, n, one.brittleUntil - now()), kinds("icering")[1].Radius == w[2] and n == (l >= 2 and 2 or 1) and near(one.brittleUntil - now(), w[1] - 0.15, 0.2))
			one.maxHP, one.hp = 100, 100 e.powers._conquerorUntil = nil real(e, one, 4, p, true) ck(string.format("A%d a blow of 4 takes %.2f", l, 100 - one.hp), near(100 - one.hp, 4 * w[6]))
			local sk = cast("E", 0.3) one = nil for _, x in e.blocks do if x.brittleUntil then one = x end end ck(string.format("A%d E width %d, brittle %.2f s, boss %d", l, kinds("icewave")[1].Width, one.brittleUntil - now(), sum(bossLog)), kinds("icewave")[1].Width == w[4] and near(one.brittleUntil - now(), w[3] - 0.25, 0.2) and near(sum(bossLog), 50 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", 0.3) n = 0 for _, x in e.blocks do n += x.brittleUntil and (x.brittleMult or 1.5) == w[6] and 1 or 0 end ck(string.format("A%d R brittle %d of %d for %.2f s, snow %d, boss %d", l, n, #e.blocks, e.blocks[1].brittleUntil - now(), #kinds("awsnow"), sum(bossLog)), n == #e.blocks and near(e.blocks[1].brittleUntil - now(), w[5] - 0.25, 0.2) and #kinds("awsnow") == (l == 6 and 1 or 0) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local b0 = e.blocks[1] b0.brittleUntil = now() - 0.01 b0.maxHP, b0.hp = 100, 100 real(e, b0, 4, p, true) ck("A" .. l .. " thawed: 4 takes " .. 100 - b0.hp, near(b0.hp, 96))
		end
	elseif part == "SpinningCaptain" then
		for l, w in { [0] = { 5, 1.2, 1.4, 0.10, 4.5 }, [2] = { 5.5, 1.6, 1.4, 0.10, 4.5 }, [4] = { 5.5, 1.6, 1.55, 0.12, 4.5 }, [6] = { 5.5, 1.6, 1.55, 0.12, 5 } } do
			be(part, l) cast("Q", 0.15) ck(string.format("A%d Q hook %.2f s", l, ball.wire and ball.wire.untilT - now() or -1), ball.wire ~= nil and near(ball.wire.untilT - now(), w[2] - 0.1, 0.15)) ball.wire = nil
			extra = function() clear() e:CreateBlock("Normal", 22.5, 28) e:CreateBlock("Normal", 17, 28) end cast("E", 0.3) extra = nil local left = ball.transformUntil - now() local mult = ball.transformDamageMult idle(1.5)
			local hits, odd = 0, 0 for _, h in log do if h.b.x > 22 and h.d == 1 then hits += 1 elseif h.b.x < 22 or h.d ~= 3 then odd += 1 end end
			ck(string.format("A%d E %.2f s x%.2f, blades graze %d times, others %d", l, left, mult, hits, odd), near(left, w[1] - 0.25, 0.25) and near(mult, w[3], 0.01) and (l == 6 and hits >= 3 and hits <= 4 or l < 6 and hits == 0) and odd == 0 and #kinds("awtwin") == (l == 6 and 1 or 0))
			local sk = cast("R", 0.3) left = ball.transformUntil - now() idle(4.9) local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R %.2f s, boss %s of %.1f", l, left, table.concat(bossLog, "+"), full), near(left, w[5] - 0.25, 0.25) and near(sum(bossLog), full * (0.5 + 5 * w[4]), 3) and #bossLog == 6)
			table.clear(log) idle(0.8) ck("A" .. l .. " the blades go with the form", ball.twinBlades == nil and ball.transformBehavior == nil and #log == 0)
		end
	elseif part == "WallBreaker" then
		for l, w in { [0] = { 5, 3, 6, 4, 1.35 }, [2] = { 5.5, 4, 6, 4, 1.35 }, [4] = { 5.5, 4, 7, 5, 1.35 }, [6] = { 5.5, 4, 7, 5, 1.45 } } do
			be(part, l) cast("Q", 0.3) ck(string.format("A%d Q %.2f s, size x%.2f", l, ball.transformUntil - now(), ball.radius / ball.baseRadius), near(ball.transformUntil - now(), w[1] - 0.25, 0.25) and near(ball.radius / ball.baseRadius, w[5], 0.001))
			local mid extra = function() clear() for x = -5, 5 do local z = e:CreateBlock("Stall", x * 5, 8) if x == 0 then mid = z end end end cast("E", 0.3) extra = nil local s = e.powers["hardening" .. p.UserId] local left = s.untilT - now() table.clear(vfx) HP.BlockBroken(e, mid, p)
			ck(string.format("A%d E %.2f s, cracks %d", l, left, #kinds("crack")), near(left, w[3] - 0.25, 0.25) and #kinds("crack") == w[2] * 2)
			local sk = cast("R", 2.4) local full, giants = sk.BossDamage * m(part, l) * sm, l == 6 and 4 or 3 ck(string.format("A%d R steps %d, boss %d of %.1f in %d, the fourth %d", l, #kinds("stomp"), sum(bossLog), full, #bossLog, #kinds("awcolossus")), #kinds("stomp") == giants * w[4] and near(sum(bossLog), full, 0.51) and #bossLog == giants * w[4] and #kinds("awcolossus") == (l == 6 and 5 or 0))
		end
	elseif part == "SpikyAngler" then
		local three = function() clear() e:CreateBlock("Stall", 19.6, -3.2) end
		for l, w in { [0] = { 2, 18, 1.6, 8, 14 }, [2] = { 2.5, 22, 1.6, 8, 14 }, [4] = { 2.5, 22, 1.75, 10, 14 }, [6] = { 2.5, 22, 1.75, 10, 16 } } do
			be(part, l) e.fistGame = nil cast("Q", 0.3) ck(string.format("A%d Q %.2f s x%.2f", l, ball.transformUntil - now(), ball.transformDamageMult), near(ball.transformUntil - now(), w[1] - 0.25, 0.25) and near(ball.transformDamageMult, w[3], 0.01))
			local sk = cast("E", 0.6) local d = kinds("cut")[1] ck(string.format("A%d E cuts %.1f long, boss %d", l, ((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude, sum(bossLog)), near(((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude, w[2], 0.1) and near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
			extra = three sk = cast("R", 0.8) extra = nil ck(string.format("A%d R blast %d, a block 6.2 beside it hit %d times, boss %d", l, kinds("nova")[1].Radius, #log, sum(bossLog)), kinds("nova")[1].Radius == w[5] and (#log > 0) == (l >= 4) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local hand = kinds("awhands")[1] ck("A" .. l .. " all three thrown: ready " .. tostring(hand and hand.Ready), l == 6 and hand.Ready and not hand.Won or l < 6 and hand == nil)
			sk = cast("E", 0.6) local win = l == 6 and 1.25 or 1 hand = kinds("awhands")[1] ck(string.format("A%d the next one: boss %d, x%.2f", l, sum(bossLog), sum(bossLog) / (70 * (sk.Power or 1) * m(part, l) * sm)), near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm * win, 1) and (l < 6 or hand.Won and not hand.Ready))
			sk = cast("E", 0.6) ck("A" .. l .. " and the one after that is plain again: " .. sum(bossLog), near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
		end
		be(part, 6) for _, order in { { "R", "Q", "E" }, { "E", "E", "R", "R", "Q" } } do e.fistGame = nil local got = {} for _, k in order do cast(k, 0.3) got[#got + 1] = kinds("awhands")[1].Ready and "ready" or "-" end ck(table.concat(order) .. " " .. table.concat(got, " "), table.concat(got) == string.rep("-", #order - 1) .. "ready") end
		local sk = cast("R", 1.8, true) local full = sk.BossDamage * m(part, 6) * sm * 1.25 local fly = math.floor(40 * (sk.Power or 1) * m(part, 6) * 1.25 + 0.5) ck(string.format("a won R with its flight: %s, want %.0f and %d", table.concat(bossLog, "+"), full, fly), near(bossLog[1], full, 1) and table.find(bossLog, fly) ~= nil and ball.strikeMult == nil)
		sk = cast("R", 1.8, true) fly = math.floor(40 * (sk.Power or 1) * m(part, 6) + 0.5) ck(string.format("the next flight is plain: %s, want %d", table.concat(bossLog, "+"), fly), table.find(bossLog, fly) ~= nil) e.fistGame = nil
	elseif part == "SilverAssassin" then
		for l, w in { [0] = { 5, 2, 4.5, 0.35, 4 }, [2] = { 5.5, 4, 4.5, 0.35, 4 }, [4] = { 5.5, 4, 5, 0.28, 4 }, [6] = { 5.5, 4, 5, 0.28, 4.5 } } do
			local mid be(part, l) extra = function() clear() for x = -4, 4 do local z = e:CreateBlock("Stall", x * 6, 8) if x == 0 then mid = z end end end cast("Q", 0.3) extra = nil local left = ball.transformUntil - now() table.clear(log) for _ = 1, 40 do HP.BlockHit(e, ball, mid) end local far = 0 for _, h in log do far = math.max(far, math.abs(h.b.x)) end
			ck(string.format("A%d Q %.2f s, tears %.2f of %d, up to %d away", l, left, #log / 40, w[2], far), near(left, w[1] - 0.25, 0.25) and near(sum(log) / 40, w[2] * m(part, l), 0.45) and far == w[2] * 3 and #kinds("awclaw") == (l >= 2 and 40 or 0))
			cast("E", 0.3) ck(string.format("A%d E %.2f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[3] - 0.25, 0.25) and near(e.powers["lightningReflex" .. p.UserId].untilT - now(), w[3] - 0.25, 0.25))
			local sk = cast("R", 0.3) left = ball.homingUntil - now() ck(string.format("A%d R %.2f s, turns every %.2f, boss %d", l, left, ball.homingInterval, sum(bossLog)), near(left, w[5] - 0.25, 0.25) and ball.homingInterval == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local one = e.blocks[10] HP.BlockHit(e, ball, one) table.clear(log) table.clear(vfx) idle(1.4) local on1 = 0 for _, h in log do on1 += h.b == one and h.d == 1 and 1 or 0 end ck(string.format("A%d R lightning %d, on the block just passed %d", l, #kinds("awbolt"), on1), l == 6 and #kinds("awbolt") >= 4 and on1 == #kinds("awbolt") or l < 6 and #kinds("awbolt") == 0 and on1 == 0)
			if l == 6 then one.destroyed = true table.clear(log) idle(0.4) ck("A6 that one is gone: the next to it is struck, " .. (log[1] and math.floor(math.sqrt((log[1].b.x - one.x) ^ 2 + (log[1].b.z - one.z) ^ 2) * 10) / 10 or "-") .. " away", log[1] and log[1].b ~= one and near(log[1].b.z, one.z, 5.1)) end
			idle(4) ck("A" .. l .. " R is over", ball.homingUntil == nil and ball.homingBolt == nil)
		end
	elseif part == "ShadowSovereign" then
		for l, w in { [0] = { 6, 3, 7, 8, 8 }, [2] = { 6.5, 4, 7, 8, 8 }, [4] = { 6.5, 4, 8, 10, 8 }, [6] = { 6.5, 4, 8, 10, 10 } } do
			be(part, l) cast("Q", 0.3) local s = e.powers["shadowstep" .. p.UserId] local left = s.untilT - now() idle(4.6) ck(string.format("A%d Q %.2f s, shadows %d", l, left, #s.shadows), near(left, w[1] - 0.25, 0.25) and #s.shadows == w[5])
			cast("E", 0.3) local n, till = 0, 0 for _, x in e.powers._walkers do n += 1 till = x.untilT - now() end ck(string.format("A%d E soldiers %d for %.2f s", l, n, till), n == w[2] and near(till, w[3] - 0.25, 0.25))
			extra = clear local sk = cast("E", 4.4) extra = nil ck(string.format("A%d E at the boss: blows %d, shadows go up %d", l, #bossLog, #kinds("awshade")), #bossLog > w[2] and near(bossLog[1], 12 * (sk.Power or 1) * m(part, l) * sm, 1) and #kinds("awshade") == (l == 6 and 4 or 0))
			extra = function() clear() e:CreateBlock("Stall", 0, -24) end sk = cast("R", 2.8) extra = nil local n2 = 0 for _, h in log do n2 += h.d == 2 and 1 or 0 end local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R blows %d, boss %d of %.1f, shadows %d hurt the block %d times", l, #bossLog, sum(bossLog), full, #kinds("awshade"), n2), #bossLog == w[4] and near(sum(bossLog), full, 0.51) and #kinds("awshade") == (l == 6 and 10 or 0) and (l == 6 and n2 >= 4 or l < 6 and (n2 == 0 or m(part, l) < 1)))
		end
	elseif part == "GoldenDancer" then
		for l, w in { [0] = { 7, 1.3, 8, 1.5, 5 }, [2] = { 8, 1.4, 8, 1.5, 5 }, [4] = { 8, 1.4, 9, 2, 5 }, [6] = { 8, 1.4, 9, 2, 5.5 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 28, 20.5) end cast("Q", 0.4) extra = nil ck("A" .. l .. " Q r " .. kinds("arc")[1].Radius .. ", a block 7.5 away hit " .. #log, kinds("arc")[1].Radius == w[1] and #log == (l >= 2 and 1 or 0))
			local sk = cast("E", 0.4) local d = kinds("speedbuff")[1] ck(string.format("A%d E team x%.1f for %d s, boss %d", l, d.Mult, d.Duration, sum(bossLog)), d.Mult == w[2] and d.Duration == w[3] and near(sum(bossLog), 55 * (sk.Power or 1) * m(part, l) * sm, 1))
			extra = function() clear() e:CreateBlock("Stall", 20, 22) end sk = cast("R", 0.3) extra = nil for _ = 1, 30 do if #kinds("lighttrail") > 0 then break end ball.x, ball.z = 12, 28 task.wait() end local left, hold = ball.transformUntil - now(), kinds("lighttrail")[1].Hold idle(2.5) local n2 = 0 for _, h in log do n2 += h.d == 2 and 1 or 0 end
			ck(string.format("A%d R %.2f s, trail stays %.1f, boss %d, mirrored %d, hits for 2: %d of %d", l, left, hold, sum(bossLog), #kinds("awlight"), n2, #log), near(left, w[5] - 0.25, 0.25) and hold == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #kinds("awlight") == (l == 6 and #kinds("lighttrail") or 0) and (l == 6 and n2 == #kinds("awlight") or n2 == 0) and #log == n2)
		end
	elseif part == "other" then
''')
open(D+'aw1_unit.luau','w',encoding='utf-8',newline='').write(t.replace('\n','\r\n') if crlf else t)
p=open(D+'aw1_unit.py',encoding='utf-8',newline='').read(); a='"GoldenNightLord","other"'; assert p.count(a)==1
open(D+'aw1_unit.py','w',encoding='utf-8',newline='').write(p.replace(a,'"GoldenNightLord",'+W.replace(' ','')+',"other"'))
