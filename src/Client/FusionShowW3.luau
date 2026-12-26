--!strict
-- Cutscenes of the fusions of wave 3: Leaf Village and Curse Wardens. FusionShow hands over its kit and what all
-- fusion scenes share (`stage`, with the paint box FusionShowW2 put into it), and merges what this returns.
-- No Neon in any of them: `painted` turns everything a scene puts on the stage into flat paint, whoever made it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local P = require(script.Parent:WaitForChild("HauntedProps"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FRONT = Vector3.new(BOSS.X, FLOOR + 8, BOSS.Z + 8) -- where a body meets the boss
local FIELD = Vector3.new(0, FLOOR, GameConfig.ARENA_ORIGIN.Z - 10) -- the middle of the block field
local HALF = GameConfig.ARENA_WIDTH / 2
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, floor = math.rad, math.sin, math.cos, math.pi, math.floor
local hex = Color3.fromHex
local WHITE, INK, BONE, BLACK = Color3.new(1, 1, 1), hex("120C1E"), hex("F1EEE6"), hex("08060C")
local ORANGE, AZURE, BLOOD, EMBER = hex("FF9838"), hex("4AA8FF"), hex("C42847"), hex("FF7A2A")
local VIOLET, ORCHID, LILAC, RED = hex("7A3DF0"), hex("B45CFF"), hex("B9A2EC"), hex("D6384C")
local AWAY = CFrame.new(0, -160, 0)
local rng = FX.Rng

return function(kit: any, stage: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local prop, statue, blaze, crackle, face, foot, every = kit.prop, kit.statue, kit.blaze, kit.crackle, kit.face, kit.foot, kit.every
	local cam, who, stand, lunge, finish, scatter = stage.cam, stage.who, stage.stand, stage.lunge, stage.finish, stage.scatter
	local painted, box, span, hoop, gash, cracks, wave, hold, meet =
		stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.cracks, stage.wave, stage.hold, stage.meet
	local punch = stage.punch
	local scenes: { [string]: (any) -> () } = {}

	local REST_R, REST_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	-- a second body of the same hero, for this scene only. Its owner draws it: a.rig:Render()
	local function double(c: any, src: any): any
		local rig = OrbHero.new(src.hero.Id)
		rig.puppet = true
		keep(c, { Destroy = function() rig:Destroy() end })
		rig.pose.scale, rig.pose.cf = src.pose.scale, AWAY
		return { rig = rig, pose = rig.pose, hero = src.hero }
	end
	local function sign(p: any, t: number) -- the hand seal
		local j = sin(t * 30) * 0.02
		p.rh, p.lh, p.point = reach(0.2, -0.1 + j, -1.25, 85), reach(-0.2, -0.22 + j, -1.2, 0, 0, -80), true
	end
	-- a pool of dark paint on the road; draw(at, radius)
	local function pool(c: any, color: Color3): (Vector3, number) -> ()
		local rim, ink = hoop(c, color, 0, "FX_Shock"), keep(c, FX.Ball(V(0, -160, 0), 1, BLACK, 0))
		ink.Shape = Enum.PartType.Cylinder
		return function(at, r)
			r = math.max(r, 0.05)
			ink.Size, ink.CFrame = V(0.1, r * 1.9, r * 1.9), CFrame.new(at.X, FLOOR + 0.16, at.Z) * A(0, 0, pi / 2)
			rim(CFrame.new(at.X, FLOOR + 0.12, at.Z), r * 1.04)
		end
	end

	stage.double, stage.pool = double, pool -- for the waves after this one

	------------------------------------------------------------------ MaskedNinja + FoxRascal: teacher and pupil, twice each
	scenes.TwinSpiral = painted(function(c)
		local st = c.pos
		local ninja, fox = who(c, "MaskedNinja"), who(c, "FoxRascal")
		local np, fp = ninja.pose, fox.pose
		local spotN, spotF = st - V(3.4, 0, 0), st + V(3.4, 0, 0)
		local copies = { double(c, ninja), double(c, fox) }
		FX.Mood(hex("D8B090"), -0.12, 0.3)
		meet(c, ninja, spotN, spotF, pi - 0.3, pi + 0.3)
		run(c, 1.4, function(k, dt, t) -- the same seal, a beat apart
			stand(ninja)
			stand(fox)
			face(np, k < 0.45 and "Shut" or "Open", "Smirk")
			face(fp, k < 0.3 and "Shut" or "Open", "Grin")
			np.cf, fp.cf = body(spotN, pi - 0.3, np.scale), body(spotF, pi + 0.3, fp.scale, math.abs(sin(k * pi)) * 0.4)
			sign(np, t)
			if k > 0.25 then
				sign(fp, t)
			end
			if every(t, dt, 6) then
				FX.Ring(st + V(0, 0.4, 0), 9, 1.5, floor(t * 6) % 2 == 0 and AZURE or ORANGE, 0.35, "FX_Ring")
				FX.Sound("wind", 1.2 + k * 0.5, 0.5, 0.2)
			end
			cam(st + V(3 - k * 5, 3, 12.5 - k * 2), st + V(0, 3.4, 0), 48, 4 - k * 5)
		end)
		for i, a in { ninja, fox } do -- and there are four of them
			local at = st + V(i == 1 and -8.6 or 8.6, 0, 1)
			FX.Puffs(at + V(0, 2.4, 0), 9, 6, 1.9, WHITE, 0.6, 3)
			FX.Ring(at + V(0, 0.4, 0), 1, 8, a.hero.Color, 0.45)
			FX.Sound("land", 1.3 + i * 0.15, 1.3)
		end
		FX.ImpactFrame(ORANGE)
		FX.Shake(1)
		run(c, 2.15, function(k, _, t)
			for i, a in { ninja, fox, copies[1], copies[2] } do
				stand(a)
				local p, s = a.pose, i % 2 == 1 and -1 or 1
				local far = i > 2 and 8.6 or 3.4
				face(p, "Open", s < 0 and "Smirk" or "Grin")
				p.cf = body(st + V(s * far, 0, i > 2 and 1 or 0), pi + s * 0.25, p.scale, math.abs(sin(t * 8 + i)) * 0.5)
				p.rh = REST_R:Lerp(reach(0.85, 1.3, -0.5, 70), out(k * 1.6)) -- one palm up, the spiral starts in it
				if k > 0.35 then
					p.fire, p.flow = 0.9 * out(seg(k, 0.35, 0.8)), V(0, 1, 0)
				end
			end
			copies[1].rig:Render()
			copies[2].rig:Render()
			cam(st + V(0, 3.4 + k, 17 - k * 1.5), st + V(0, 3.8, 0), 58, -2 + k * 2)
		end)
		-- two ribbons wind up the street round one line
		local N = 34
		local ribbons = {}
		for i = 1, 2 do
			local list = {}
			for j = 1, N do
				list[j] = { ink = box(c, INK), hot = box(c, i == 1 and AZURE or ORANGE) }
			end
			ribbons[i] = list
		end
		local from, to = st + V(0, 5.5, -2), FRONT
		local axis = CFrame.lookAt(from, to)
		local len = (to - from).Magnitude
		local function helix(u: number, side: number): Vector3
			local r = lerp(6.2, 1.1, u * u)
			local a = u * 5.2 * pi + side * pi
			return axis * V(cos(a) * r, sin(a) * r, -u * len)
		end
		local function wind(head: number, tail: number)
			for i, list in ribbons do
				for j, q in list do
					local a, b = lerp(tail, head, (j - 1) / N), lerp(tail, head, j / N)
					local w = head - tail < 0.01 and 0 or 0.35 + 0.9 * j / N
					if w == 0 then
						q.ink.CFrame, q.hot.CFrame = AWAY, AWAY
					else
						local p0, p1 = helix(a, i - 1), helix(b, i - 1)
						span(q.ink, p0, p1, w * 1.5, w * 0.7)
						span(q.hot, p0 + V(0, 0.12, 0.2), p1 + V(0, 0.12, 0.2), w, w * 0.8)
					end
				end
			end
		end
		FX.SpeedLines(1.4, hex("FFE0C0"))
		FX.Sound("lunge", 0.6, 1.8)
		FX.Sound("wind", 0.7, 1.4, 1.6)
		FX.Mood(hex("C89A8C"), -0.25, 0.2)
		local starts = { ninja.pose.cf.Position, fox.pose.cf.Position, copies[1].pose.cf.Position, copies[2].pose.cf.Position }
		run(c, c.data.HitAt, function(k, dt, t)
			local go = inn(k, 1.5)
			wind(go, math.max(0, go - 0.55))
			for i, a in { ninja, fox, copies[1], copies[2] } do
				local u = math.max(0, go - (i > 2 and 0.13 or 0))
				local side = i % 2 == 1 and 0 or 1
				local at = starts[i]:Lerp(helix(u, side), math.min(1, k * 5))
				lunge(a, at, helix(math.min(1, u + 0.06), side) + V(0, 0, -0.5))
				a.pose.cf *= A(0, 0, t * 14 * (side == 0 and 1 or -1))
			end
			copies[1].rig:Render()
			copies[2].rig:Render()
			if every(t, dt, 11) then
				FX.Ring(axis * CFrame.new(0, 0, -go * len) * A(pi / 2, 0, 0), 2, 9, floor(t * 11) % 2 == 0 and AZURE or ORANGE, 0.35, "FX_Ring")
				FX.Sound("slash", 0.8 + k * 0.6, 0.6)
				FX.Shake(0.3 + k * 0.3)
			end
			cam(st + V(-17 + k * 9, 9 + k * 2, 15 - go * 9), axis * V(0, 0, -len * lerp(0.15, 0.8, go)), 64, -7 + k * 9)
		end)
		wind(0, 0)
		wave(V(0, FLOOR, BOSS.Z + 10), 26, AZURE)
		finish(ORANGE)
		local fall = { V(-9, FLOOR, -2), V(10, FLOOR, 1) } -- the copies stay behind on the street
		scatter(c, function(k, _)
			for i, a in copies do
				stand(a)
				face(a.pose, "Happy", "Grin")
				local j = smooth(seg(k, 0, 0.8))
				a.pose.cf = CFrame.new(FRONT:Lerp(fall[i] + V(0, 1.645 * a.pose.scale, 0), j) + V(0, sin(j * pi) * 10, 0)) * A(j * 2 * pi, 0, 0)
				a.rig:Render()
			end
		end)
	end)

	------------------------------------------------------------------ CrimsonMoon + CrimsonAvenger: the moon lets go of two stones
	scenes.CrimsonMoonfall = painted(function(c)
		local st = c.pos
		local legend, avenger = who(c, "CrimsonMoon"), who(c, "CrimsonAvenger")
		local lp, ap = legend.pose, avenger.pose
		local spotL, spotA = st - V(4.4, 0, 0), st + V(4.4, 0, 0)
		local shell = keep(c, P.Group("CrimsonMoon", BLOOD, 0.12, INK)) -- painted over, so it stays red in the night
		local disc = P.Solid(shell, "ball", BLOOD)
		local seas = {}
		local dark = keep(c, P.Group("MoonSeas", hex("8A1730"), 0.1))
		for i = 1, 5 do
			seas[i] = P.Solid(dark, "ball", hex("8A1730"))
		end
		local crown = hoop(c, hex("FF6A5A"), 0.15)
		local function moon(at: Vector3, d: number)
			disc.Size, disc.CFrame = V(d, d, 2), CFrame.new(at)
			for i, q in seas do
				local a = i * 2.4
				local s = d * (0.1 + 0.035 * i)
				q.Size, q.CFrame = V(s, s * 0.8, 1), CFrame.new(at + V(cos(a) * d * 0.27, sin(a) * d * 0.24, 0.8))
			end
			crown(CFrame.new(at - V(0, 0, 1)) * A(pi / 2, 0, 0), d * 0.56)
		end
		FX.Mood(hex("C86A70"), -0.15, 0.4)
		meet(c, legend, spotL, spotA, pi - 0.25, pi + 0.25)
		local high = V(0, FLOOR + 30, BOSS.Z - 10)
		FX.Sound("sub", 0.6, 1.6)
		run(c, 1.55, function(k, dt, t) -- it rises behind them, and everything is red
			stand(legend)
			stand(avenger)
			face(lp, k < 0.5 and "Shut" or "Open", "Smirk")
			face(ap, k < 0.65 and "Shut" or "Open", "Smirk")
			lp.cf, ap.cf = body(spotL, pi - 0.25, lp.scale, 0, rad(5)), body(spotA, pi + 0.25, ap.scale)
			lp.rh, lp.lh = reach(-0.35, -0.42, -1.12, 0, 80), reach(0.35, -0.55, -1.08, 0, -80) -- arms folded
			moon(high - V(0, (1 - out(k * 1.2)) * 24, 0), 25)
			FX.Mood(hex("D85A60"), -0.15 - 0.15 * k, 0.05)
			for i, p in { lp, ap } do
				if k > 0.45 + i * 0.15 and c.once("eye" .. i) then
					FX.Star(CFrame.new(p.cf * (V(0.4, 0.15, -1.15) * p.scale) + V(0, 0, 0.6)), 2.2, hex("FF4A5A"), 0.35)
					FX.Sound("draw", 0.5 + i * 0.1, 1.2)
				end
			end
			cam(st + V(0, 1.7, 15 - k * 2), st + V(0, 7.4, 0), 62, 3 - k * 3)
		end)
		local stones = { statue(c, "TwinMeteor"), statue(c, "TwinMeteor") }
		local tails = { blaze(c, BLOOD, EMBER, 0.05), blaze(c, BLOOD, EMBER, 0.05) }
		local marks = { FIELD + V(-7, 2, 1), FIELD + V(7, 2, -4) }
		local tops = { high + V(-9, 9, 5), high + V(10, 5, 5) }
		local function drop(i: number, e: number, size: number, t: number)
			local at = tops[i]:Lerp(marks[i], e)
			stones[i](CFrame.new(at) * A(t * 1.1 + i, t * 0.7, 0), size)
			tails[i](at + V(0, size * 6, -1), size * 7, size * 15, t)
		end
		FX.Sound("boom", 0.4, 1.7)
		FX.Shake(0.9) -- 1: the sky answers
		run(c, 2.6, function(k, dt, t) -- one finger up: the sky answers
			stand(legend)
			stand(avenger)
			face(lp, "Open", "Grin")
			face(ap, "Open", "Smirk")
			lp.point = true
			lp.cf, ap.cf = body(spotL, 0.35, lp.scale, 1.2 * out(k)), body(spotA, -0.3, ap.scale, 0, rad(6))
			lp.rh = REST_R:Lerp(reach(0.75, 1.7, -0.3, 90), out(k * 2))
			moon(high, 25)
			for i = 1, 2 do
				drop(i, 0.08 * inn(k), 0.62 * out(seg(k, i * 0.16, i * 0.16 + 0.45)) + 0.004, t)
				if k > i * 0.16 and c.once("come" .. i) then
					FX.Ring(CFrame.new(tops[i]) * A(pi / 2, 0, 0), 3, 15, EMBER, 0.6)
					FX.Sound("boom", 0.6 + i * 0.1, 1.3)
				end
			end
			if every(t, dt, 9) then
				FX.Puffs(st + V(rng:NextNumber(-10, 10), 0.3, rng:NextNumber(-4, 4)), 2, 3, 0.9, hex("8A6468"), 0.6, 6)
			end
			cam(st + V(-3 + k * 4, 1.6, 16 + k), st + V(0, 11 + k * 3, -12), 68, 5 - k * 3)
		end)
		run(c, 3.3, function(k, dt, t) -- the other one holds the thunder ready
			stand(avenger)
			moon(high, 25)
			for i = 1, 2 do
				drop(i, 0.08 + 0.12 * k, 0.62, t)
			end
			lp.cf = body(spotL, 0.35, lp.scale, 1.2)
			face(ap, "Open", "Open")
			ap.cf = body(spotA, pi + 0.45, ap.scale, 0, rad(9 * k))
			ap.rh, ap.lh = reach(0.95, 1.45, -0.4, 80), reach(-1.35, -0.2, -0.3)
			ap.fire, ap.flow = 1.2 * out(k * 1.6), V(0, 1, 0)
			local palm = avenger.rig:HandWorld().Position
			if every(t, dt, 18) then
				crackle(palm, 3 + k * 3, floor(t * 18) % 2 == 0 and hex("7FC4FF") or BLACK, 2, 0.42)
				FX.Sound("slash", 1.5 + k * 0.4, 0.35)
			end
			if every(t, dt, 6) then
				FX.Bolt(palm, palm + V(rng:NextNumber(-3, 3), 16, -3), hex("A8D8FF"), 0.2, 2.4, 0.6)
			end
			cam(spotA + V(2.4 - k, 2, 10.5 - k * 1.5), spotA + V(-0.6, 5, 0), 54, -7)
		end)
		FX.SpeedLines(0.8, hex("FFB0A0"))
		FX.Sound("lunge", 0.35, 2)
		run(c, c.data.HitAt, function(k, dt, t)
			moon(high, 25)
			stand(legend)
			stand(avenger)
			lp.cf, ap.cf = body(spotL, 0, lp.scale, 1.2), body(spotA, 0, ap.scale)
			lp.rh, ap.rh = reach(0.75, 1.7 - 1.7 * k, -0.3 - k * 1.3, 90 - 90 * k), reach(0.95, 1.45 - 1.4 * k, -0.4 - k * 1.2)
			drop(1, 0.2 + 0.8 * inn(seg(k, 0, 0.72), 2), k < 0.72 and 0.62 or 0.004, t)
			drop(2, 0.2 + 0.8 * inn(seg(k, 0.1, 1), 2), 0.7, t)
			if k > 0.72 and c.once("first") then
				wave(marks[1] - V(0, 2, 0), 24, EMBER)
				FX.Puffs(marks[1], 9, 15, 2.8, hex("6A4A50"), 0.8, 6)
				FX.Rubble(marks[1] - V(0, 2, 0), 10, 14, hex("3B2A32"))
				FX.Sound("boom", 0.6, 1.8)
				FX.Shake(1.1) -- 2: the first stone; 3 is the second one, in `finish`
			end
			cam(V(-22 + k * 6, FLOOR + 8 + k * 7, 26 - k * 2), V(0, FLOOR + 14 - k * 9, -14), 70, 6 - k * 4)
		end)
		for i = 1, 2 do
			stones[i](AWAY, 0.004)
			tails[i](V(0, -160, 0), 0.02, 0.02, 0)
		end
		moon(V(0, -200, 0), 1)
		crown()
		local scar = cracks(c, FIELD + V(0, 0.2, 0), 22, EMBER)
		wave(FIELD, 38, BLOOD)
		FX.Rubble(FIELD, 16, 18, hex("3B2A32"))
		FX.Puffs(FIELD + V(0, 1, 0), 12, 20, 3.2, hex("7A565C"), 1, 6)
		punch(V(0, FLOOR + 9, BOSS.Z + 10), EMBER, 1.1)
		finish(BLOOD)
		local pyre = blaze(c, BLOOD, EMBER, 0.05)
		scatter(c, function(k, t)
			scar(out(k * 3) * (1 - inn(seg(k, 0.7, 1))))
			pyre(FIELD, 7 * (1 - inn(k)), 8 * (1 - inn(k)), t)
			for i = 1, 4 do -- the thunder comes down on the same spot, late
				if k > i * 0.11 and c.once("thunder" .. i) then
					local at = FIELD + V(rng:NextNumber(-5, 5), 0.5, rng:NextNumber(-4, 4))
					FX.Bolt(at + V(rng:NextNumber(-7, 7), 34, -4), at, i % 2 == 0 and hex("3B6BFF") or hex("A8D8FF"), 0.3, 3, 1.1)
					FX.Ring(at, 1, 9, hex("7FC4FF"), 0.35)
					FX.Sound("slash", 0.6 + i * 0.08, 1.3)
					if i == 4 then
						FX.Shake(0.6) -- 4: the last of the thunder
					end
				end
			end
		end)
	end)

	------------------------------------------------------------------ BlindfoldMage + PinkBrawler: one punch, marked by the teacher
	scenes.PerfectLesson = painted(function(c)
		local st = c.pos
		local mage, brawler = who(c, "BlindfoldMage"), who(c, "PinkBrawler")
		local mp, bp = mage.pose, brawler.pose
		local spotM, spotB = st + V(4.6, 0, 2.4), st - V(2.6, 0, 1.4)
		FX.Mood(hex("B8A0D0"), -0.12, 0.3)
		meet(c, mage, spotM, spotB, pi + 0.5, pi - 0.3)
		local function watching(k: number) -- hands in the pockets, a smile under the blindfold
			stand(mage)
			face(mp, "Open", k > 0.5 and "Grin" or "Smirk")
			mp.rh, mp.lh = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30)
		end
		run(c, 1.35, function(k, _, t) -- the pupil bounces on his toes, the teacher has all day
			watching(k)
			mp.cf = body(spotM, pi + 0.5, mp.scale, 0, rad(7))
			stand(brawler)
			face(bp, "Open", "Smirk")
			local b = sin(t * 14) * 0.06
			bp.cf = body(spotB + V(sin(t * 9) * 0.5, 0, 0), pi - 0.35, bp.scale, math.abs(sin(t * 9)) * 0.5)
			bp.rh, bp.lh = reach(0.55, -0.05 + b, -1.15, 20), reach(-0.6, 0.02 - b, -1.3, 20)
			cam(st + V(-3 + k * 2, 3, 12 - k), st + V(0.6, 3.5, 0), 50, -4 + k * 3)
		end)
		run(c, 2.25, function(k, dt, t) -- the fist goes back, and black sparks climb the arm
			watching(1)
			mp.cf = body(spotM, 0.5, mp.scale, 0, rad(5))
			stand(brawler)
			face(bp, "Open", k > 0.6 and "Open" or "Smirk")
			local pull = out(k, 2)
			bp.cf = body(spotB, 0.95 * pull, bp.scale, -0.25 * pull, rad(8 * pull))
			bp.rh, bp.lh = reach(1.35 + sin(t * 70) * 0.03 * k, -0.05, 0.5 + pull * 0.9), reach(-0.5, 0.1, -1.4)
			bp.rf, bp.lf = foot(0.6, -1.45, 0.7 * pull), foot(-0.5, -1.45, -0.6 * pull)
			bp.fist, bp.fire, bp.flow = 1 + k * 0.7, 0.4 + k * 0.8, V(0, 1, 0)
			local h = brawler.rig:HandWorld().Position
			if every(t, dt, 12 + k * 12) then
				crackle(h, 2 + k * 4, ORCHID, 2, 0.4)
				crackle(h, 1.6 + k * 3, BLACK, 2, 0.7)
				FX.Sound("slash", 1.8 - k * 0.6, 0.35)
				FX.Shake(0.2 + k * 0.3)
			end
			cam(st + V(-9.4 + k, 2.6, -10 + k * 1.5), st + V(0, 3.6, 0), 56, -7)
		end)
		FX.SpeedLines(0.5, hex("F0D0FF"))
		FX.Sound("lunge", 0.7, 1.7)
		local from = bp.cf.Position
		local hitAt = FRONT + V(-1.5, -1, 2)
		run(c, 2.75, function(k, dt, t) -- the whole street in one step
			local go = inn(k, 1.8)
			watching(1)
			mp.cf = body(spotM, 0.3, mp.scale)
			local at = from:Lerp(hitAt, go)
			lunge(brawler, at, BOSS)
			bp.fist = 1.9
			if every(t, dt, 40) then
				FX.Fade(FX.Ball(at, 3, floor(t * 40) % 2 == 0 and BLACK or ORCHID, 0.1), 0.3, { Size = V(0.1, 0.1, 0.1) })
			end
			cam(st + V(-10 + go * 3, 6, 11 - go * 20), at:Lerp(BOSS, 0.25), 64, 5 - k * 8)
		end)
		-- the black flash: the picture stops on the contact
		FX.ImpactFrame(BLACK)
		FX.Mood(hex("D090F0"), -0.45, 0.02, -0.9)
		FX.Sound("boom", 0.7, 1.9)
		FX.Sound("slash", 0.5, 1.4)
		FX.Shake(1.3)
		local knuckle = hitAt + V(0.8, 1.2, -3)
		FX.Ring(CFrame.new(knuckle + V(0, 0, 3)) * A(pi / 2, 0, 0), 1, 13, ORCHID, 0.5)
		run(c, 3.2, function(k, dt, t)
			lunge(brawler, hitAt + V(0, 0, sin(t * 60) * 0.06), BOSS)
			bp.fist = 1.9
			face(bp, "Open", "Open")
			watching(1)
			mp.cf = body(spotM, 0.3, mp.scale)
			if every(t, dt, 26) then
				crackle(knuckle + V(0, 0, 3), 10, BLACK, 3, 1.2)
				crackle(knuckle + V(0, 0, 3.6), 9, ORCHID, 2, 0.6)
			end
			cam(hitAt + V(10 - k * 2, 2, 11), knuckle, 50, 9)
		end)
		FX.Mood(hex("A888D8"), -0.3, 0.15, -0.1)
		-- and the lesson is underlined
		local red, blue = keep(c, FX.Ball(V(0, -160, 0), 1, hex("F0405A"), 0)), keep(c, FX.Ball(V(0, -160, 0), 1, hex("4A8CFF"), 0))
		local core, skin = keep(c, FX.Ball(V(0, -160, 0), 1, hex("F0D8FF"), 0)), keep(c, FX.Ball(V(0, -160, 0), 1, VIOLET, 0.35))
		local halo = { hoop(c, ORCHID, 0.1), hoop(c, INK, 0) }
		local trail = gash(c, VIOLET)
		run(c, c.data.HitAt, function(k, dt, t)
			stand(mage)
			face(mp, "Open", "Grin")
			mp.fold = smooth(seg(k, 0, 0.25)) -- the blindfold goes up for this one
			mp.point = true
			local go = inn(seg(k, 0.52, 1), 1.7)
			mp.cf = body(spotM, lerp(pi + 0.35, 0.1, smooth(seg(k, 0.36, 0.56))), mp.scale, 0.5, rad(4 - 12 * go))
			mp.rh = REST_R:Lerp(reach(0.7, 0.5, -1.4, 40), out(k * 3))
			lunge(brawler, hitAt:Lerp(hitAt + V(-15, 9, 6), out(seg(k, 0.6, 1))), BOSS) -- clear of what is coming
			local tip = mp.cf * (V(0.7, 0.75, -2.2) * mp.scale)
			local near = 1 - out(seg(k, 0.05, 0.34))
			for i, q in { red, blue } do
				local a = t * 9 + i * pi
				local d = near > 0.02 and 1.6 or 0.05
				q.Size, q.CFrame = V(d, d, d), near > 0.02 and CFrame.new(tip + V(cos(a), sin(a), 0) * near * 5) or AWAY
			end
			local at = tip:Lerp(BOSS + V(0, 0, 6), go)
			local d = 2.4 * out(seg(k, 0.26, 0.42)) + go * 8
			if d > 0.05 then
				core.Size, core.CFrame = V(d, d, d) * 0.6, CFrame.new(at)
				skin.Size, skin.CFrame = V(d, d, d) * (1 + 0.05 * sin(t * 40)), CFrame.new(at)
				halo[1](CFrame.new(at) * A(0.5, t * 6, 0), d * 0.72)
				halo[2](CFrame.new(at) * A(-0.6, t * -5, 0.4), d * 0.8)
			end
			trail(go > 0.02 and tip - V(0, 1.4, 0) or nil, at - V(0, 1.4, 0), 1.5 * go)
			if k > 0.3 and c.once("join") then
				FX.ImpactFrame(VIOLET)
				FX.Ring(CFrame.new(tip) * A(pi / 2, 0, 0), 1, 8, ORCHID, 0.4)
				FX.Sound("boom", 1, 1.4)
			end
			if go > 0 and c.once("fire") then
				FX.SpeedLines(0.5, hex("E0C8FF"))
				FX.Sound("lunge", 0.4, 2)
				FX.Shake(1.25)
			end
			if every(t, dt, 14) then
				FX.Shake(0.3 + go * 0.3)
			end
			if k < 0.5 then
				cam(spotM + V(-3.2, 3.2, 10 - k * 2), spotM + V(-0.4, 4, 0), 50, -4)
			else
				cam(spotM + V(-9 + go * 3, 7 + go * 3, 13 - go * 7), at:Lerp(BOSS, 0.3), 64, 4 - go * 5)
			end
		end)
		mp.fold = 0
		for _, q in { red, blue, core, skin } do
			q.CFrame = AWAY
		end
		halo[1]()
		halo[2]()
		trail()
		finish(ORCHID)
		scatter(c)
	end)

	------------------------------------------------------------------ BlindfoldMage + HauntedSwordsman: a ring, a domain, six swords
	scenes.RingCovenant = painted(function(c)
		local st = c.pos
		local mage, ringed = who(c, "BlindfoldMage"), who(c, "HauntedSwordsman")
		local mp, hp = mage.pose, ringed.pose
		local spotM, spotH = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("A898D0"), -0.15, 0.3)
		meet(c, mage, spotM, spotH, pi - 0.4, pi + 0.4)
		run(c, 1.4, function(k) -- the hand with the ring comes up between them
			stand(mage)
			stand(ringed)
			face(mp, "Open", "Smirk")
			face(hp, k < 0.5 and "Shut" or "Open", "Smirk")
			mp.cf, hp.cf = body(spotM, pi - 0.45, mp.scale, 0, rad(5)), body(spotH, pi + 0.15, hp.scale)
			mp.rh, mp.lh = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30)
			hp.swords = 0
			hp.lh = REST_L:Lerp(reach(-0.75, 0.95, -1.25, 60), out(k * 1.7))
			if k > 0.5 and c.once("ring") then
				local at = ringed.rig:HandWorld(true).Position
				P.Glint(at + V(0, 0.2, 0.8), 3.2, 0.4)
				P.Hoop(CFrame.new(at) * A(pi / 2, 0, 0), 0.5, 7, LILAC, 0.45)
				FX.Sound("tick", 1.5, 1.6)
				FX.Sound("void", 1.3, 1, 0.5)
			end
			cam(spotH + V(-3.4 + k, 3.6, 11 - k * 2.5), spotH + V(-1.4 + k * 0.6, 3.8, 0), 50, 5 - k * 3)
		end)
		-- the domain: a dark floor, hoops that climb into a dome, wards that turn with it
		local heart = FIELD + V(0, 0, 4)
		local plane = keep(c, FX.Ball(V(0, -160, 0), 1, hex("1C1038"), 0.12))
		plane.Shape = Enum.PartType.Cylinder
		local ribs = {}
		for i = 1, 6 do
			ribs[i] = hoop(c, i % 2 == 1 and hex("8B6CE8") or LILAC, i == 1 and 0 or 0.2)
		end
		local spokes = {}
		for i = 1, 8 do
			spokes[i] = box(c, i % 2 == 0 and LILAC or hex("8B6CE8"))
		end
		local function domain(at: Vector3, r: number, t: number)
			plane.Size, plane.CFrame = V(0.1, r * 2, r * 2), CFrame.new(at.X, FLOOR + 0.12, at.Z) * A(0, 0, pi / 2)
			for i, rib in ribs do
				local lat = (i - 1) * rad(16)
				rib(CFrame.new(at.X, FLOOR + 0.3 + sin(lat) * r * 0.7, at.Z) * A(0, t * (i % 2 == 0 and 1.6 or -1.6), 0), cos(lat) * r)
			end
			for i, q in spokes do
				local a = i / 8 * 2 * pi + t * 0.5
				local b = a + 2 * pi * 3 / 8
				span(q, V(at.X + cos(a) * r * 0.96, FLOOR + 0.24, at.Z + sin(a) * r * 0.96), V(at.X + cos(b) * r * 0.96, FLOOR + 0.24, at.Z + sin(b) * r * 0.96), 0.3, 0.08)
			end
		end
		FX.ImpactFrame(LILAC)
		FX.Sound("void", 0.7, 1.4, 1)
		FX.Sound("sub", 0.7, 1.5)
		FX.Mood(hex("8A78C8"), -0.32, 0.25, -0.1)
		run(c, 2.25, function(k, dt, t) -- two fingers crossed, and the street belongs to them
			stand(mage)
			stand(ringed)
			face(mp, "Open", "Grin")
			face(hp, "Open", "Open")
			mp.fold, mp.point = out(k * 2), true
			mp.cf, hp.cf = body(spotM, pi - 0.2, mp.scale, 0.5), body(spotH, pi + 0.2, hp.scale, 0.3)
			mp.rh = REST_R:Lerp(reach(0.35, 0.05, -1.35, 80), out(k * 2.4))
			hp.lh = reach(-0.75, 0.95, -1.25, 60)
			hp.swords = 1
			hp.rh, hp.bladeR = reach(1.4, 0.2, -0.5), A(rad(40), 0, 0)
			domain(st:Lerp(heart, smooth(seg(k, 0.3, 1))), 1 + out(k * 1.1) * 27, t)
			if every(t, dt, 7) then
				FX.Ring(st + V(0, 0.5, 0), 4, 22, LILAC, 0.45, "FX_Ring")
				FX.Shake(0.6)
			end
			cam(st + V(-4 + k * 5, 3 + k * 5, 15 + k * 7), st + V(0, 4.5, -k * 5), 60, -5 + k * 5)
		end)
		local swords, falls = {}, {}
		local rack = keep(c, P.Group("CovenantSwords", nil, 1, INK))
		for i, q in { { -8, 8 }, { 8, 8 }, { -18, 14 }, { 18, 14 }, { -25, -6 }, { 25, -6 } } do -- where the server will stand them
			swords[i] = P.Sword(rack)
			falls[i] = V(q[1], FLOOR, q[2])
		end
		run(c, 3.2, function(k, dt, t) -- they come down one by one
			domain(heart, 28, t)
			mp.cf, hp.cf = body(spotM, 0.2, mp.scale), body(spotH, -0.2, hp.scale)
			mp.rh, hp.rh = reach(0.9, 1.3, -0.9, 100), reach(0.9, 1.5, -0.6)
			hp.bladeR = CFrame.identity
			for i, draw in swords do
				local e = seg(k, (i - 1) * 0.12, (i - 1) * 0.12 + 0.24)
				local lean = A(0, i * 1.7, 0) * A(0.14, 0, 0)
				draw(e > 0 and CFrame.new(falls[i] + V(0, 5.8 + 34 * (1 - e * e), 0)) * lean * A(-pi / 2, 0, 0) or nil, 2.7)
				if e >= 1 and c.once("down" .. i) then
					wave(falls[i], 7, hex("8B6CE8"))
					FX.Puffs(falls[i] + V(0, 0.5, 0), 5, 4, 1.1, hex("8C86A6"), 0.45, 1.5)
					FX.Sound("steel", 0.9 + i * 0.07, 1.2)
					FX.Sound("land", 0.8, 1)
					FX.Shake(0.9)
				end
			end
			cam(V(-12 + k * 14, FLOOR + 15 - k * 2, 37 - k * 3), V(0, FLOOR + 5, 2), 62, 4 - k * 6)
			local _ = dt
		end)
		local spirit = P.Spirit()
		keep(c, { Destroy = function() spirit.Destroy() end })
		local slash = gash(c, hex("8B6CE8"))
		FX.Sound("boom", 0.5, 1.5)
		FX.Sound("void", 0.6, 1.3, 0.7)
		FX.Shake(1.2)
		run(c, c.data.HitAt, function(k, dt, t) -- the guardian stands up behind them and cuts across the boss
			domain(heart, 28, t)
			local up, cut = out(k * 2.2), inn(seg(k, 0.5, 0.86), 1.6)
			local root = CFrame.new(V(1, FLOOR, 4 - cut * 13))
			local hand = V(9 - 17 * cut, 14 - 9 * cut, -3 - 5 * sin(cut * pi))
			spirit.Draw(root, 1.25, t, { rise = up, handR = hand, handL = V(-6, 8, -3), jaw = seg(k, 0.2, 0.6), spread = 1, lean = 0.05 + 0.3 * cut })
			for i, draw in swords do
				draw(CFrame.new(falls[i] + V(0, 5.8, 0)) * A(0, i * 1.7, 0) * A(0.14, 0, 0) * A(-pi / 2, 0, 0), 2.7)
			end
			local a, b = BOSS + V(17, 10, 9), BOSS + V(-17, -5, 9)
			slash(cut > 0.05 and a or nil, a:Lerp(b, cut), 2.6 * (1 - 0.5 * seg(k, 0.86, 1)))
			mp.cf, hp.cf = body(spotM, 0, mp.scale), body(spotH, 0, hp.scale, 0, rad(-12 * cut))
			hp.rh = reach(0.9, 1.5, -0.6):Lerp(reach(-0.4, 0.1, -1.5), cut)
			if k > 0.25 and c.once("roar") then
				FX.Sound("thunder", 0.6, 1.2)
				FX.Shake(1)
			end
			if cut > 0 and c.once("cut") then
				FX.SpeedLines(0.4, LILAC)
				FX.Sound("cleave", 0.6, 1.8)
				FX.Shake(1.25)
			end
			cam(V(-15 + k * 8, FLOOR + 10, 33 - k * 5), V(0, FLOOR + 10, -8 - k * 6), 66, -5 + k * 7)
			local _ = dt
		end)
		spirit.Destroy()
		slash()
		finish(hex("8B6CE8"))
		scatter(c, function(k, t)
			mp.fold = 0
			domain(heart, 28 * (1 - inn(k)), t)
			for i, draw in swords do
				draw(k < 0.9 and CFrame.new(falls[i] + V(0, 5.8, 0)) * A(0, i * 1.7, 0) * A(0.14, 0, 0) * A(-pi / 2, 0, 0) or nil, 2.7)
			end
		end)
	end)

	------------------------------------------------------------------ HauntedSwordsman + ShadowSummoner: the night parade
	scenes.SpiritParade = painted(function(c)
		local st = c.pos
		local ringed, caller = who(c, "HauntedSwordsman"), who(c, "ShadowSummoner")
		local hp, sp = ringed.pose, caller.pose
		local spotH, spotS = st + V(4.4, 0, 0), st - V(4.4, 0, 0)
		local PALE = hex("9682E0")
		local dark = pool(c, PALE)
		local pack = { prop(c, "P_Wolf"), prop(c, "P_WolfPale"), prop(c, "P_Wolf"), prop(c, "P_WolfPale") }
		local bird = prop(c, "P_Thunderbird")
		FX.Mood(hex("8E92C0"), -0.22, 0.35, -0.15)
		meet(c, ringed, spotH, spotS, pi + 0.35, pi - 0.35)
		run(c, 1.45, function(k, dt, t) -- a dog, made of two hands, and then a dog
			stand(ringed)
			stand(caller)
			face(sp, k < 0.5 and "Shut" or "Open", "Smirk")
			face(hp, "Shut", "Smirk")
			sp.cf, hp.cf = body(spotS, pi - 0.2, sp.scale), body(spotH, pi + 0.35, hp.scale)
			sp.rh, sp.lh = reach(0.3, 0.05, -1.25, 20, 60), reach(-0.12, 0.05, -1.3, 0, -60)
			dark(spotS, 7 * out(k))
			for i = 1, 2 do
				local s = i == 1 and -1 or 1
				local up = out(seg(k, 0.35 + i * 0.1, 0.9))
				pack[i](CFrame.new(spotS + V(s * 4.4, -4 + up * 6.2, 1.5)) * A(0, pi + s * 0.3, 0), 1.2)
			end
			if every(t, dt, 7) then
				FX.Puffs(spotS + V(rng:NextNumber(-5, 5), 0.3, rng:NextNumber(-3, 3)), 2, 2, 0.9, INK, 0.5, 3)
				FX.Sound("sub", 0.9, 0.7)
				FX.Shake(0.3)
			end
			cam(spotS + V(2.5 - k * 2, 3, 12.5 - k * 1.5), spotS + V(0.8, 3.3, 0), 52, -4)
		end)
		local spirit = P.Spirit()
		keep(c, { Destroy = function() spirit.Destroy() end })
		FX.Sound("boom", 0.55, 1.4)
		FX.Sound("void", 0.7, 1.2, 0.6)
		FX.Shake(1.1)
		P.Hoop(spotH + V(0, 0.4, 4), 2, 16, PALE, 0.5)
		run(c, 2.2, function(k, _, t) -- the other one only opens his hand
			face(hp, "Open", "Smirk")
			face(sp, "Open", "Grin")
			hp.swords = 1
			hp.cf, sp.cf = body(spotH, pi + 0.1, hp.scale, 0, rad(5)), body(spotS, pi - 0.2, sp.scale)
			hp.lh = REST_L:Lerp(reach(-1.35, 0.85, -0.7, 30), out(k * 2))
			hp.rh, hp.bladeR = reach(1.35, -0.6, -0.3), A(rad(-30), rad(-30), 0)
			dark(st + V(0, 0, 1), 7 + 10 * out(k))
			for i = 1, 2 do
				pack[i](CFrame.new(spotS + V((i == 1 and -1 or 1) * 4.4, 2.2, 1.5)) * A(0, pi + (i == 1 and -0.3 or 0.3), 0), 1.2)
			end
			local e = out(k * 1.5, 3)
			spirit.Draw(CFrame.new(st + V(3, 0, -7)) * A(0, pi, 0), 1, t, { rise = e, handR = V(6.4, 5 + e * 7, -1.5), handL = V(-6.4, 5 + e * 7, -1.5), jaw = seg(k, 0.4, 0.8), spread = 1 })
			if k > 0.4 and c.once("roar") then
				FX.Sound("thunder", 0.6, 1.1)
				FX.ImpactFrame(PALE)
				FX.Shake(1)
			end
			cam(st + V(-4 + k * 3, 2.6, 17 + k), st + V(0.6, 6.6, 0), 62, 5 - k * 4)
		end)
		-- the procession, nose to tail, up the whole street
		local START, STOP = 27, BOSS.Z + 9
		local lanterns = {}
		for i = 1, 8 do
			lanterns[i] = { q = keep(c, FX.Ball(V(0, -160, 0), 1.1, i % 2 == 0 and hex("BFD0FF") or PALE, 0.05)), flame = prop(c, "FX_Flame", i % 2 == 0 and hex("BFD0FF") or PALE, 0.15) }
		end
		local HIT = c.data.HitAt
		FX.SpeedLines(1, hex("D0C8FF"))
		FX.Sound("lunge", 0.55, 1.8)
		run(c, HIT, function(k, dt, t)
			local go = lerp(0, 1.12, inn(k, 1.35))
			local function along(back: number, x: number, hop: number): Vector3
				local u = math.clamp(go - back, 0, 1)
				return V(x + sin(u * 7 + back * 9) * 1.4, FLOOR + hop, lerp(START, STOP, u))
			end
			for i, w in pack do
				local back = 0.02 + ((i - 1) // 2) * 0.13
				local gait = t * 13 + i * 1.6
				local at = along(back, (i % 2 == 0 and 1 or -1) * (6 + ((i - 1) // 2) * 4), 2.6 + math.abs(sin(gait)) * 2)
				w(CFrame.new(at) * A(cos(gait) * 0.3, 0, 0), 1.35)
				if every(t, dt, 12) then
					FX.Puffs(V(at.X, FLOOR + 0.3, at.Z + 2), 1, 2, 1.1, INK, 0.4, 1.5)
				end
			end
			spirit.Draw(CFrame.new(along(0.12, 0, 0.6)), 1.05, t, { handR = V(5.5, 9 + sin(t * 11) * 2.4, -6), handL = V(-5.5, 9 - sin(t * 11) * 2.4, -6), jaw = 1, spread = 1, lean = 0.45 })
			bird(CFrame.new(along(0, 0, 20 + sin(t * 8))) * A(rad(-62), 0, sin(t * 9) * 0.3), 1.5) -- the model stands; in the air it lies on its belly
			hp.cf = CFrame.new(along(0, 2.6, 5 + sin(t * 10) * 0.5)) * A(rad(-22), 0, 0)
			sp.cf = CFrame.new(along(0, -2.6, 5 + cos(t * 10) * 0.5)) * A(rad(-22), 0, 0)
			face(hp, "Open", "Open")
			face(sp, "Open", "Grin")
			hp.rh, hp.bladeR = hold(V(1.3, 0.5, -0.5), V(0.2, 0.7, -0.8)), CFrame.identity
			sp.rh, sp.lh = reach(0.9, 0.3, -1.4), reach(-0.9, 0.3, -1.4)
			for i, l in lanterns do
				local at = along(0.04 + i * 0.045, (i % 2 == 0 and 1 or -1) * (12 + i % 3 * 2), 6 + sin(t * 5 + i) * 1.4)
				l.q.CFrame = CFrame.new(at)
				l.flame(CFrame.new(at + V(0, 1, 0)) * A(0, t * 6 + i, 0), V(0.6, 1.2 + 0.2 * sin(t * 15 + i), 0.6))
			end
			dark(V(0, 0, lerp(START, STOP, math.min(1, go))), 11)
			if every(t, dt, 9) then
				FX.Sound("sub", 0.8 + k * 0.4, 0.8)
				FX.Shake(0.5 + k * 0.2)
			end
			-- it comes past the lens, then the lens looks after it
			local turn = smooth(seg(k, 0.35, 0.75))
			cam(V(lerp(-17, -11, turn), FLOOR + lerp(4.5, 13, turn), lerp(3, 19, turn)), V(0, FLOOR + 6, lerp(lerp(START, STOP, math.min(1, go)), BOSS.Z, turn * 0.5)), 66, lerp(7, -3, turn))
		end)
		spirit.Destroy()
		for _, w in pack do
			w(AWAY, 0.02)
		end
		for _, l in lanterns do
			l.q.CFrame = AWAY
			l.flame(AWAY, 0.02)
		end
		bird(AWAY, 0.02)
		dark(V(0, 0, -160), 0.05)
		finish(PALE)
		local wheel = statue(c, "EightTurnWheel")
		scatter(c, function(k, t) -- the wheel comes down before the shields and clicks into place
			local e = out(seg(k, 0, 0.7))
			local n = floor(k * 5)
			local at = V(0, FLOOR + lerp(17, 1.4, e), lerp(-6, 13, e))
			wheel(CFrame.new(at) * A(0, (n + math.min(1, (k * 5 - n) * 3)) * pi / 4, 0), 0.085 * out(k * 3))
			if n > 0 and c.once("click" .. n) then
				FX.Sound("tick", 0.5 + n * 0.08, 1.6)
				FX.Ring(CFrame.new(at), 3, 10, PALE, 0.35, "FX_Ring")
			end
			local _ = t
		end)
	end)

	------------------------------------------------------------------ CurseTyrant + PolearmFighter: two blades between two walls
	scenes.RicochetCross = painted(function(c)
		local st = c.pos
		local tyrant, spear = who(c, "CurseTyrant"), who(c, "PolearmFighter")
		local tp, pp = tyrant.pose, spear.pose
		local spotT, spotP = st + V(4.4, 0, 0), st - V(4.4, 0, 0)
		local STEEL = hex("E6E6EA")
		FX.Mood(hex("C89090"), -0.15, 0.3)
		meet(c, tyrant, spotT, spotP, pi + 0.4, pi - 0.4)
		run(c, 1.4, function(k, dt, t) -- the weapon goes round once
			stand(tyrant)
			stand(spear)
			face(tp, "Shut", "Smirk")
			face(pp, k < 0.3 and "Shut" or "Open", "Smirk")
			local spin = out(seg(k, 0.1, 0.85), 1.6)
			tp.cf, pp.cf = body(spotT, pi + 0.4, tp.scale, 0, rad(6)), body(spotP, pi - 0.35 + spin * 2 * pi, pp.scale, sin(spin * pi) * 1.4)
			tp.rh, tp.lh = reach(-0.35, -0.42, -1.12, 0, 80), reach(0.35, -0.55, -1.08, 0, -80)
			pp.swords = 1
			pp.rh = hold(V(1.45, 0.1, -0.5), V(0.9, 0.3, -0.4))
			if spin > 0.05 and spin < 0.95 and every(t, dt, 16) then
				FX.Slash(CFrame.new(pp.cf.Position) * A(0, spin * 2 * pi, rad(8)), 5.5, STEEL, 0.3)
				FX.Sound("slash", 1 + k * 0.4, 0.8)
			end
			cam(spotP + V(2.6 - k * 2, 2.8, 12 - k * 1.5), spotP + V(1, 3.5, 0), 52, -5)
		end)
		run(c, 2.15, function(k, dt, t) -- the other one only spreads his fingers
			stand(tyrant)
			face(tp, k < 0.35 and "Shut" or "Open", "Grin")
			pp.cf = body(spotP, pi - 0.2, pp.scale)
			tp.cf = body(spotT, pi + 0.15, tp.scale, 0, rad(-5 * out(k)))
			tp.rh, tp.lh = REST_R:Lerp(reach(1.35, 0.7, -0.75, 40, -20), out(k * 2)), REST_L:Lerp(reach(-1.35, 0.7, -0.75, 40, 20), out(k * 2))
			tp.fist = 1 + out(k) * 0.35
			if k > 0.35 and c.once("eye") then
				FX.Star(CFrame.new(tp.cf * (V(0.4, 0.15, -1.15) * tp.scale) + V(0, 0, 0.6)), 2.4, RED, 0.35)
				FX.ImpactFrame(RED)
				FX.Sound("draw", 0.45, 1.5)
			end
			if k > 0.35 and every(t, dt, 13) then -- the air round him is already cut
				FX.Cut(CFrame.new(spotT + V(rng:NextNumber(-6, 6), rng:NextNumber(1, 9), -1.5)) * A(0, 0, rng:NextNumber(-1.2, 1.2)), 9, rng:NextNumber() < 0.5 and RED or BONE, 0.25, 0.4)
				FX.Sound("slash", rng:NextNumber(1.1, 1.7), 0.5)
				FX.Shake(0.4)
			end
			cam(spotT + V(-2.4 + k * 1.4, 2.8, 11.5 - k * 2), spotT + V(-0.6 + k * 0.5, 3.6, 0), 50, 6 - k * 3)
		end)
		-- two zigzags up the street, mirror images; every wall takes four hits of each side
		local WALL, LOW, HIGH = HALF - 2, 24, BOSS.Z + 10
		local TURNS = 8
		local function corner(i: number, side: number): Vector3
			if i == 0 then
				return V(side * 4.4, FLOOR + 3.4, st.Z)
			end
			return V((i % 2 == 1 and side or -side) * WALL, FLOOR + 3.4, lerp(LOW, HIGH, i / TURNS))
		end
		local trails: { { any } } = { {}, {} }
		for j = 1, 2 do
			for i = 1, TURNS do
				trails[j][i] = { ink = box(c, INK), hot = box(c, j == 1 and RED or STEEL) }
			end
		end
		local crescents = { prop(c, "FX_Slash", RED, 0), prop(c, "FX_Slash", STEEL, 0) }
		FX.SpeedLines(1.2, hex("FFD0D0"))
		FX.Sound("lunge", 0.7, 1.7)
		local pair = { tyrant, spear }
		run(c, 3.45, function(k, _, t)
			local u = lerp(0, TURNS, inn(k, 1.15))
			for j, a in pair do
				local side = j == 1 and 1 or -1
				local i = math.min(TURNS - 1, floor(u))
				local p0, p1 = corner(i, side), corner(i + 1, side)
				local at = p0:Lerp(p1, u - i)
				for n, q in trails[j] do
					local a0, a1 = corner(n - 1, side), corner(n, side)
					local e = seg(u, n - 1, n)
					local w = e <= 0 and 0 or 0.9 * (1 - 0.6 * seg(u, n, n + 2.5))
					if w <= 0 then
						q.ink.CFrame, q.hot.CFrame = AWAY, AWAY
					else
						local low = V(0, 3 - j * 0.12, 0)
						span(q.ink, a0 - low, a0:Lerp(a1, e) - low, w * 1.8, 0.1)
						span(q.hot, a0 - low + V(0, 0.07, 0), a0:Lerp(a1, e) - low + V(0, 0.07, 0), w, 0.1)
					end
				end
				local p = a.pose
				face(p, "Open", "Open")
				p.squash = V(1.06, 0.92, 1.06)
				p.cf = CFrame.lookAt(at, p1 + V(0, 0, -0.01)) * A(0, t * 26 * side, 0)
				p.rh, p.lh = reach(1.6, 0, 0, 0, -90), reach(-1.6, 0, 0, 0, 90)
				crescents[j](CFrame.new(at) * A(0, t * -30 * side, 0), V(4.4, 5, 4.4))
				if i > 0 and c.once("wall" .. j .. "_" .. i) then
					FX.Star(CFrame.new(p0 - V(math.sign(p0.X), 0, -1)), 4, j == 1 and RED or WHITE, 0.25)
					FX.Ring(CFrame.new(p0) * A(0, 0, pi / 2), 1, 6, j == 1 and RED or STEEL, 0.3)
					FX.Sound("steel", 1 + i * 0.08, 0.9)
					FX.Shake(0.6)
				end
			end
			cam(V(sin(k * 3) * 4, FLOOR + 27 - k * 4, 34 - k * 5), V(0, FLOOR + 2, -2 - k * 6), 66, 4 - k * 8)
		end)
		for j = 1, 2 do
			crescents[j](AWAY, 0.02)
		end
		-- the crossings stay open for a breath, then all of them go at once
		local spots = { V(-13, FLOOR + 3, -2), V(13, FLOOR + 3, -2), V(-13, FLOOR + 3, -12), V(13, FLOOR + 3, -12) }
		local crosses = {}
		for i = 1, 5 do
			crosses[i] = { gash(c, RED), gash(c, i == 5 and hex("7A1424") or RED) }
		end
		local function cross(i: number, at: Vector3, l: number, w: number)
			local on = w > 0.02
			crosses[i][1](on and at + V(-l, l * 0.75, 0) or nil, at + V(l, -l * 0.75, 0), w)
			crosses[i][2](on and at + V(l, l * 0.75, 0.5) or nil, at + V(-l, -l * 0.75, 0.5), w)
		end
		run(c, c.data.HitAt, function(k, _, t)
			for j, a in pair do -- both land with their backs to it
				stand(a)
				local s = j == 1 and 1 or -1
				face(a.pose, "Shut", "Smirk")
				a.pose.cf = body(V(s * 5, FLOOR, 13), pi + s * 0.3, a.pose.scale, 0, rad(-6))
				a.pose.swords = j == 2 and 1 or 0
				if j == 2 then
					a.pose.rh = hold(V(1.4, -0.4, -0.2), V(0.7, -0.5, 0.5))
				end
			end
			for j = 1, 2 do
				for _, q in trails[j] do
					if k > 0.2 then
						q.ink.CFrame, q.hot.CFrame = AWAY, AWAY
					end
				end
			end
			for i, at in spots do
				local e = out(seg(k, i * 0.09, i * 0.09 + 0.2), 2)
				cross(i, at, 4.6 * e, e > 0 and 0.9 * (1 + 0.12 * sin(t * 40 + i)) or 0)
				if e > 0 and c.once("mark" .. i) then
					FX.Sound("slash", 0.9 + i * 0.1, 1.2)
					FX.Shake(0.7)
				end
			end
			local big = out(seg(k, 0.55, 0.8), 2)
			cross(5, BOSS + V(0, 0, 8), 13 * big, 2.4 * big)
			if big > 0 and c.once("big") then
				FX.ImpactFrame(RED)
				FX.Sound("cleave", 0.6, 1.9)
				FX.Shake(1.25)
			end
			cam(V(4 - k * 4, FLOOR + 6 + k * 3, 29 - k * 2), V(0, FLOOR + 5.5, 0), 60, -4 + k * 4)
		end)
		for i, at in spots do
			cross(i, at, 1, 0)
			FX.Ring(V(at.X, FLOOR + 0.5, at.Z), 1, 8, RED, 0.45)
			FX.Puffs(V(at.X, FLOOR + 0.8, at.Z), 4, 5, 1.5, hex("D8C4C8"), 0.6, 3)
		end
		cross(5, BOSS, 1, 0)
		finish(RED)
		scatter(c)
	end)

	return scenes
end
