--!strict
-- Cutscenes of the last fusions, wave 6: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers. FusionShow hands over
-- its kit and what all fusion scenes share (`stage`, with the paint boxes of the waves before), and merges what this
-- returns. No Neon in any of them: `painted` turns everything a scene puts on the stage into flat paint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local P = require(script.Parent:WaitForChild("HauntedProps"))

local ORIGIN = GameConfig.ARENA_ORIGIN
local FLOOR = ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FRONT = Vector3.new(BOSS.X, FLOOR + 8, BOSS.Z + 8) -- where a body meets the boss
local FIELD = Vector3.new(0, FLOOR, ORIGIN.Z - 10) -- the middle of the block field
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, floor = math.rad, math.sin, math.cos, math.pi, math.floor
local hex = Color3.fromHex
local WHITE, INK, BONE, BLACK = Color3.new(1, 1, 1), hex("120C1E"), hex("F1EEE6"), hex("08060F")
local ICE, FROST, INDIGO = hex("78B4F0"), hex("DDF2FF"), hex("6672B8")
local GOLD, HOT, FIRE, EMBER = hex("F2C85B"), hex("FFF0A8"), hex("FF7A2A"), hex("E8481E")
local TEAL, FOAM, TAN, DUST = hex("38B8A8"), hex("DDFBF2"), hex("C9A27E"), hex("D8C8B4")
local VIOLET, LILAC, NIGHT = hex("A87CFF"), hex("C2A8FF"), hex("2A1A4C")
local AWAY = CFrame.new(0, -160, 0)
local rng = FX.Rng

return function(kit: any, stage: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local face, foot, every = kit.face, kit.foot, kit.every
	local cam, who, stand, lunge, finish, scatter = stage.cam, stage.who, stage.stand, stage.lunge, stage.finish, stage.scatter
	local painted, box, span, hoop, gash, wave, hold, meet, burst, ribbon =
		stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.wave, stage.hold, stage.meet, stage.burst, stage.ribbon
	local sun, ray, flecks, double, pool = stage.sun, stage.ray, stage.flecks, stage.double, stage.pool
	local punch = stage.punch
	local scenes: { [string]: (any) -> () } = {}

	local REST_R, REST_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	-- the end every one of them has: the blow, and the way home
	local function land(c: any, color: Color3, more: ((number, number) -> ())?)
		burst(FRONT, 9, color, 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, color)
		finish(color)
		scatter(c, more)
	end
	-- a moon that goes out: a bright disc, a black one that slides over it, and a rim of `color` that stays.
	-- draw(at, diameter, cover 0..1), draw() hides it
	local function eclipse(c: any, color: Color3): (Vector3?, number?, number?) -> ()
		local rim, disc, dark = keep(c, FX.Ball(AWAY.Position, 1, color, 0)), keep(c, FX.Ball(AWAY.Position, 1, WHITE:Lerp(color, 0.15), 0)), keep(c, FX.Ball(AWAY.Position, 1, BLACK, 0))
		return function(at, d, cover)
			if not at or not d or not cover or d < 0.05 then
				rim.CFrame, disc.CFrame, dark.CFrame = AWAY, AWAY, AWAY
				return
			end
			rim.Size, rim.CFrame = V(1, 1, 1) * d * lerp(1, 1.17, cover), CFrame.new(at - V(0, 0, d * 0.3))
			disc.Size, disc.CFrame = V(1, 1, 1) * d, CFrame.new(at)
			dark.Size, dark.CFrame = V(1, 1, 1) * d * 0.99, CFrame.new(at + V((1 - cover) * d * 1.15, (1 - cover) * d * 0.35, d * 0.35 * cover))
			if cover < 0.02 then
				dark.CFrame = AWAY
			end
		end
	end
	-- a crescent of black light with an edge of `color`: draw(cf, radius, half its opening, width). It lies flat in cf,
	-- its back towards cf's front; draw() hides it
	local function crescent(c: any, color: Color3): (CFrame?, number?, number?, number?) -> ()
		local rows, N = {}, 30
		for i = 1, N do
			rows[i] = { box(c, color), box(c, BLACK), box(c, BONE) }
		end
		return function(cf, r, open, w)
			for i, row in rows do
				for j, q in row do
					if not cf or not r or not open or not w or w < 0.02 then
						q.CFrame = AWAY
						continue
					end
					local a, b = open * (2 * (i - 1) / N - 1), open * (2 * i / N - 1)
					local thick = w * sin((i - 0.5) / N * pi)
					local rr = j == 3 and r + thick * 0.42 or r
					local p, z = cf * V(sin(a) * rr, j * 0.1, -cos(a) * rr), cf * V(sin(b) * rr, j * 0.1, -cos(b) * rr)
					q.Size = V(math.max(0.02, thick * ({ 1.35, 1, 0.14 })[j]), 0.24, (z - p).Magnitude * 1.25 + 0.02)
					q.CFrame = CFrame.lookAt((p + z) / 2, z, cf.UpVector)
				end
			end
		end
	end
	-- a rope between two places that hangs through a little; draw(a, b, slack, width), draw() hides it
	local function rope(c: any, color: Color3, n: number): (Vector3?, Vector3?, number?, number?) -> ()
		local rows = {}
		for i = 1, n do
			rows[i] = { box(c, INK), box(c, color) }
		end
		return function(a, b, slack, w)
			for i, row in rows do
				if not a or not b then
					row[1].CFrame, row[2].CFrame = AWAY, AWAY
					continue
				end
				local function on(u: number): Vector3
					return a:Lerp(b, u) - V(0, (slack or 0) * 4 * u * (1 - u), 0)
				end
				local p, z, thick = on((i - 1) / n), on(i / n), w or 0.2
				span(row[1], p, z, thick * 1.7)
				span(row[2], p + V(0, 0.03, thick * 0.6), z + V(0, 0.03, thick * 0.6), thick)
			end
		end
	end
	-- snow, or sparks, or petals of light: every fleck keeps to its own way down
	local function drift(list: { BasePart }, centre: Vector3, wide: Vector3, k: number, t: number, speed: number)
		for i, q in list do
			local u = (t * speed + i * 0.618) % 1
			local s = (0.24 + (i % 5) * 0.07) * k
			q.Size = V(s, s, s * 0.3) + V(0.01, 0.01, 0.01)
			q.CFrame = k > 0.02 and CFrame.new(centre + V(((i * 0.381) % 1 - 0.5) * wide.X + sin(t * 2 + i) * 0.6, (0.5 - u) * wide.Y, ((i * 0.727) % 1 - 0.5) * wide.Z)) * A(t * 2 + i, i, t) or AWAY
		end
	end
	-- one figure of a sword dance: round and round, the blade held out, one leg up. turn = how far round, in radians
	local function twirl(p: any, at: Vector3, turn: number, hop: number, high: number)
		p.swords = 1
		p.cf = body(at, turn, p.scale, hop, rad(6 * sin(turn)))
		p.rh = hold(V(1.45, lerp(0.05, 1.1, high), -0.35), V(0.9, lerp(0.15, 0.9, high), -0.45))
		p.lh = reach(-1.4, lerp(0.35, 0.9, 1 - high), 0.15)
		p.rf, p.lf = foot(0.4, -1.45, 0), foot(-0.5, -1.05, 0.45, -35)
	end

	------------------------------------------------------------------ OrangeReaper + SnowMaiden: the moon goes out, and it snows black
	scenes.EclipseSnow = painted(function(c)
		local st = c.pos
		local reaper, maiden = who(c, "OrangeReaper"), who(c, "SnowMaiden")
		local op, sp = reaper.pose, maiden.pose
		local spotO, spotS = st - V(4.4, 0, 0), st + V(4.4, 0, 0)
		FX.Mood(hex("A8C4E8"), -0.2, 0.3)
		meet(c, reaper, spotO, spotS, pi - 0.3, pi + 0.3)
		local moon, snow = eclipse(c, ICE), flecks(c, 64, { WHITE, FROST, ICE })
		local rings = { hoop(c, ICE), hoop(c, BONE), hoop(c, FROST) }
		local high = st + V(0, 14.5, -17)
		FX.Sound("ice", 0.8, 1.2)
		FX.Sound("sub", 0.7, 1.2)
		run(c, 2, function(k, dt, t) -- she dances, and the light goes out behind her
			stand(reaper)
			stand(maiden)
			face(sp, k < 0.7 and "Shut" or "Open", "Smirk")
			face(op, k < 0.45 and "Shut" or "Open", "Smirk")
			twirl(sp, spotS + V(sin(k * pi * 2) * 0.8, 0, cos(k * pi * 2) * 0.8 - 0.8), pi + 0.3 + smooth(k) * 4 * pi, math.abs(sin(k * 2 * pi)) * 0.9, smooth(k))
			op.swords = 1
			op.cf = body(spotO, pi - 0.25, op.scale)
			op.rh, op.lh = hold(V(1.3, -0.45, -0.55), V(0.55, -0.75, -0.35)), reach(-0.5, 0.95, -0.95, 80) -- a hand at the rim of the hat
			moon(high, 12.5 * out(k * 2.4), smooth(seg(k, 0.15, 0.9)))
			drift(snow, st + V(0, 6, -3), V(34, 15, 18), out(k * 2), t, 0.32)
			for i, draw in rings do
				local u = (t * 0.8 + i / 3) % 1
				draw(CFrame.new(spotS + V(0, 0.4 + u * 1.2, 0)), (1.5 + 5 * u) * math.min(1, (1 - u) * 4))
			end
			if every(t, dt, 5) then
				FX.Sound("chime", 0.9 + k * 0.5, 0.5)
			end
			cam(st + V(2.2 - k * 3.6, 2.3, 14.8 - k * 1.2), st + V(0, 5.4 + k * 1.2, 0), 62, 4 - k * 6)
		end)
		for _, draw in rings do
			draw()
		end
		local black, echo = crescent(c, ICE), crescent(c, INDIGO)
		local air = high + V(-1, -3.5, 8.5)
		local from = op.cf.Position
		FX.SpeedLines(0.5, FROST)
		FX.Sound("jump", 0.8, 1.3)
		run(c, 2.95, function(k, dt, t) -- up in front of the black moon: one stroke
			local rise, cut = out(seg(k, 0, 0.5), 2), out(seg(k, 0.56, 0.78), 2)
			stand(reaper)
			face(op, "Open", "Open")
			op.swords = 1
			op.cf = CFrame.new(from:Lerp(air, rise)) * A(0, lerp(pi - 0.25, pi + 0.35, rise) - cut * 1.1, 0) * A(rad(-8), 0, rad(-16 + 30 * cut))
			op.rh = hold(V(0.9, 1.35, 0.1), V(0.5, 1, 0.5)):Lerp(hold(V(0.35, -0.5, -1.45), V(-0.8, -0.55, -0.4)), cut)
			op.lh = reach(-1.2, 0.6, -0.5)
			moon(high, 12.5 * (1 + 0.02 * sin(t * 9)), 1)
			local open = 0.3 + 1.05 * cut
			local cf = CFrame.new(air + V(0, 0, 1.6)) * A(0, 0, rad(-38)) * A(-pi / 2, 0, 0) -- stands up, its face to the lens
			black(cf, cut > 0 and 4.2 + 2 * cut or nil, open, 2.6 * (1 - seg(k, 0.88, 1)))
			echo(cf * CFrame.new(0, -0.4, 0), cut > 0.3 and 6 + 2 * cut or nil, open * 0.9, 1.5 * (1 - seg(k, 0.88, 1)))
			stand(maiden)
			face(sp, "Open", "Open")
			sp.swords = 1
			sp.cf = body(spotS, pi + 0.3, sp.scale)
			sp.rh = hold(V(1.1, 1.15, -0.4), V(0.1, 1, -0.05))
			drift(snow, st + V(0, 7, -3), V(34, 18, 18), 1, t, 0.32 * (1 - 0.7 * cut)) -- even the snow stops to look
			if cut > 0 and c.once("cut") then
				FX.Sound("cleave", 0.7, 1.7)
				FX.Sound("void", 0.9, 1.2)
				FX.ImpactFrame(ICE)
				FX.Shake(1.1)
			end
			if every(t, dt, 24) and rise < 1 then
				FX.Puffs(op.cf.Position - V(0, 2, 0), 1, 1.5, 1, FROST, 0.4, 2)
			end
			cam(st + V(-3 + k * 4, 2.2 + k * 1.5, 14.5 - k), st + V(0, 6.6 + rise * 3.2, 0), 62, -5 + k * 8)
		end)
		local spikes = {}
		for i = 1, 44 do
			local row = floor((i - 1) / 4)
			spikes[i] = { q = P.Solid(FX.Folder, "spike", i % 3 == 0 and ICE or i % 3 == 1 and FROST or WHITE), x = ((i - 1) % 4 - 1.5) * 9.5 + rng:NextNumber(-3, 3), u = (row + rng:NextNumber(0, 0.9)) / 11, h = rng:NextNumber(3, 6.5), tilt = rng:NextNumber(-0.3, 0.3) }
			keep(c, spikes[i].q)
		end
		FX.SpeedLines(0.8, FROST)
		FX.Sound("wind", 0.7, 1.8, 1.2)
		FX.Sound("ice", 0.6, 1.8)
		local z0, z1 = st.Z - 2, BOSS.Z + 9
		run(c, c.data.HitAt, function(k, dt, t) -- the whole field goes under one black wave, and behind it everything is white
			local go = inn(k, 1.35)
			local z = lerp(z0, z1, go)
			black(CFrame.new(0, FLOOR + 5 + 2 * go, z + 14) * A(rad(20), 0, 0), 14 + 6 * go, 1.05, 5 * out(k * 5))
			echo(CFrame.new(0, FLOOR + 3.6, z + 18.5) * A(rad(12), 0, 0), 14 + 6 * go, 0.95, 2.2 * out(k * 4))
			for _, s in spikes do
				local e = out(seg(go, s.u * 0.95 + 0.02, s.u * 0.95 + 0.14), 3)
				s.q.Size = V(1.5, s.h, 1.5) * math.max(e, 0.01)
				s.q.CFrame = e > 0 and CFrame.new(s.x, FLOOR + s.h * e * 0.4, lerp(z0 - 2, z1, s.u)) * A(-0.35, s.x, s.tilt) or AWAY
			end
			moon(V(0, FLOOR + 25, BOSS.Z - 12), 15, 1)
			drift(snow, V(0, FLOOR + 9, z + 10), V(46, 18, 30), 1.6, t, 0.55)
			op.cf = CFrame.new(air:Lerp(V(-5, FLOOR + 6, st.Z - 4), smooth(k))) * A(0, 0.2, 0) * A(rad(-14), 0, 0)
			sp.cf = body(spotS + V(0, 0, -2), -0.2, sp.scale, sin(k * pi))
			if every(t, dt, 15) then
				FX.Puffs(V(rng:NextNumber(-20, 20), FLOOR + 0.8, z + 3), 3, 6, 2.2, WHITE, 0.6, 4)
				FX.Sound("iceCrack", 0.9 + rng:NextNumber(0, 0.4), 0.7)
				FX.Shake(0.4 + go * 0.2)
			end
			cam(V(-10 + k * 7, FLOOR + 13 + k * 3, st.Z + 13 - k * 9), V(0, FLOOR + 6, lerp(st.Z - 16, BOSS.Z + 4, smooth(k))), 64, -6 + k * 9)
		end)
		black()
		echo()
		moon()
		land(c, ICE, function(k, t)
			drift(snow, V(0, FLOOR + 10, -10), V(56, 22, 44), 1.7 * (1 - seg(k, 0.6, 1)), t, 0.3)
			for _, s in spikes do
				s.q.Size = V(1.5, s.h, 1.5) * math.max(0.01, 1 - out(k * 1.6))
			end
		end)
	end)

	------------------------------------------------------------------ OrangeReaper + GoldenDancer: a dance with six cuts in it
	scenes.GoldenEclipse = painted(function(c)
		local st = c.pos
		local reaper, dancer = who(c, "OrangeReaper"), who(c, "GoldenDancer")
		local op, gp = reaper.pose, dancer.pose
		local spotG, spotO = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("E0C898"), -0.15, 0.3)
		meet(c, dancer, spotG, spotO, pi - 0.3, pi + 0.3)
		local floorRings, dust = { hoop(c, GOLD), hoop(c, BONE), hoop(c, INDIGO) }, flecks(c, 40, { GOLD, HOT, hex("8A8FE8") })
		FX.Sound("chime", 0.8, 1.2)
		run(c, 1.75, function(k, dt, t) -- one starts; the other knows the tune
			stand(dancer)
			stand(reaper)
			face(gp, k < 0.35 and "Shut" or "Open", "Smirk")
			face(op, k < 0.5 and "Shut" or "Open", k > 0.5 and "Grin" or "Smirk")
			local turn = smooth(k) * 4 * pi
			twirl(gp, spotG + V(k * 1.2, 0, 0), pi - 0.3 + turn, math.abs(sin(k * 3 * pi)) * 0.8, smooth(seg(k, 0.2, 0.8)))
			local join = seg(k, 0.5, 1)
			if join > 0 then
				twirl(op, spotO - V(join * 1.2, 0, 0), pi + 0.3 - smooth(join) * 2 * pi, sin(join * pi) * 0.9, smooth(join))
			else
				op.swords = 1
				op.cf = body(spotO, pi + 0.25, op.scale, math.abs(sin(k * 6 * pi)) * 0.25) -- nods along
				op.rh = hold(V(1.35, -0.35, -0.55), V(0.45, -0.7, -0.35))
			end
			for i, draw in floorRings do
				local at = i == 3 and spotO or spotG
				draw(CFrame.new(at + V(0, 0.3 + i * 0.05, 0)) * A(0, t * 3, 0), (i == 3 and 4 * out(join * 2) or (3.4 + i * 0.7) * out(k * 2)))
			end
			drift(dust, st + V(0, 5, 0), V(20, 9, 8), out(k * 2), -t, 0.4)
			if every(t, dt, 6) then
				FX.Sound("chime", 1 + floor(t * 6) % 3 * 0.2, 0.6)
				FX.Ring((floor(t * 6) % 2 == 0 and spotG or spotO) + V(0, 0.4, 0), 1, 6, floor(t * 6) % 2 == 0 and GOLD or INDIGO, 0.35, "FX_Ring")
			end
			cam(st + V(-3 + k * 5, 2.6, 13.6 - k), st + V(0, 3.9, 0), 56, -4 + k * 7)
		end)
		for _, draw in floorRings do
			draw()
		end
		local trails, cuts, moon = { ribbon(c, GOLD, 18), ribbon(c, INDIGO, 18) }, {}, eclipse(c, GOLD)
		for i = 1, 6 do
			cuts[i] = gash(c, i % 2 == 0 and INDIGO or GOLD)
		end
		local starts, heart = { gp.cf.Position, op.cf.Position }, FIELD + V(0, 7, 1)
		-- the two of them on one ring over the field, always across from each other
		local function step(u: number, i: number): Vector3
			local a = pi / 2 + (i == 1 and pi or 0) + u * 4.2 * pi
			local r = 13 - 6 * u
			return starts[i]:Lerp(heart + V(cos(a) * r, sin(a * 1.5) * 2 + u * 3, sin(a) * r * 0.7), smooth(u * 4))
		end
		local sky = V(0, FLOOR + 22, BOSS.Z - 10)
		FX.SpeedLines(0.6, HOT)
		FX.Sound("lunge", 0.8, 1.3)
		run(c, 3.2, function(k, dt, t) -- gold, black, gold, black: every step is a cut across the street
			for i, a in { dancer, reaper } do
				local p = a.pose
				stand(a)
				face(p, "Open", "Grin")
				local at = step(k, i)
				twirl(p, V(at.X, at.Y - 1.645 * p.scale, at.Z), t * 13 * (i == 1 and 1 or -1), 0, 0.3)
				trails[i](function(u)
					return step(u, i)
				end, k, math.max(0, k - 0.22), 1.5)
			end
			moon(sky, 16 * out(k * 1.5), smooth(seg(k, 0.1, 0.9)))
			for i, draw in cuts do
				local e = (k - 0.12 - (i - 1) * 0.14) / 0.24
				if e > 0 and e < 1 then
					local z, lean = FIELD.Z + ({ 8, -6, 3, -11, 0, -3 })[i], i % 2 == 0 and 1 or -1
					local a, b = V(-27 * lean, FLOOR + 3 + (i % 3) * 2.2, z), V(27 * lean, FLOOR + 6 - (i % 3), z - 2)
					draw(a, a:Lerp(b, out(e * 2.4)), 1.5 * (1 - e * e))
					if c.once("row" .. i) then
						FX.Sound("slash", 0.9 + i * 0.07, 1.1)
						FX.Star(CFrame.new(a:Lerp(b, 0.5) + V(0, 0, 1)), 5, i % 2 == 0 and hex("8A8FE8") or HOT, 0.3)
						FX.Shake(0.7)
					end
				else
					draw()
				end
			end
			drift(dust, heart, V(40, 16, 24), 1.3, -t, 0.5)
			cam(V(sin(k * 2.4 - 1) * 9, FLOOR + 11 - k * 3, st.Z + 10 - k * 5), heart + V(0, 1 + k * 3, -4), 62, -6 + k * 12)
		end)
		for i = 1, 6 do
			cuts[i]()
		end
		trails[1]()
		trails[2]()
		local ground, cross = V(0, FLOOR + 9.5, FIELD.Z + 7), { gash(c, GOLD), gash(c, INDIGO) }
		FX.Sound("charge", 0.9, 1)
		run(c, c.data.HitAt, function(k, dt, t) -- back to back under the black sun. Then both, crosswise
			local go = inn(seg(k, 0.5, 0.86), 1.8)
			moon(sky, 16 + 2 * k, 1)
			for i, a in { dancer, reaper } do
				local p, side = a.pose, i == 1 and -1 or 1
				stand(a)
				p.swords = 1
				if go <= 0 then
					face(p, k < 0.25 and "Shut" or "Open", "Smirk")
					p.cf = CFrame.new(ground + V(side * 2.7, sin(t * 5 + i) * 0.15, 0)) * A(0, pi - side * 0.65, 0)
					p.rh, p.lh = hold(V(1.25, 0.75, -0.55), V(0.25, 1, -0.2)), reach(-1.15, -0.2, -0.6)
				else
					lunge(a, (ground + V(side * 2.7, 0, 0)):Lerp(FRONT + V(-side * 7, -3, 0), go) + V(side * sin(go * pi) * 5, 0, 0), BOSS)
					p.swords, p.fist, p.fire = 1, 1, 0
					p.rh = hold(V(0.5, 0.6, -1.35), V(-0.7 * side, 0.2, -1))
				end
				local w = seg(k, 0.72, 0.8) * 2.3
				cross[i](go > 0.6 and FRONT + V(side * 13, 9, 1) or nil, FRONT + V(side * 13, 9, 1) - V(side * 26, 18, 0) * out(seg(k, 0.72, 0.92)), w)
			end
			if go > 0 and c.once("go") then
				FX.SpeedLines(0.5, HOT)
				FX.Sound("lunge", 0.6, 1.7)
				FX.Sound("cleave", 0.8, 1.4)
			end
			drift(dust, ground, V(24, 12, 12), 1.2, -t, 0.8)
			cam(ground + V(3 - k * 5, -2.5 + 2 * go, 14.5 - go * 7), ground:Lerp(FRONT, 0.25 + 0.6 * go) + V(0, 1.6 * (1 - go), 0), 60, 5 - k * 9)
		end)
		cross[1]()
		cross[2]()
		moon()
		punch(FRONT, GOLD, 1.05)
		land(c, GOLD, function(k, t)
			drift(dust, V(0, FLOOR + 9, -10), V(50, 18, 36), 1.5 * (1 - seg(k, 0.6, 1)), t, 0.35)
		end)
	end)

	------------------------------------------------------------------ SpinningCaptain + WallBreaker: a wall on the end of a wire
	scenes.ColossusSpin = painted(function(c)
		local st = c.pos
		local captain, breaker = who(c, "SpinningCaptain"), who(c, "WallBreaker")
		local cp, wp = captain.pose, breaker.pose
		local spotC, spotW = st - V(4.4, 0, 0), st + V(4.4, 0, 0)
		FX.Mood(hex("D8C0A0"), -0.15, 0.3)
		meet(c, captain, spotC, spotW, pi - 0.35, pi + 0.35)
		local ropes = { rope(c, hex("AEB6C8"), 5), rope(c, hex("AEB6C8"), 5) }
		local giant, column = P.Colossus(keep(c, P.Group("Colossus", nil, 1, INK))), ray(c, GOLD, HOT)
		run(c, 1.55, function(k, dt, t) -- two hooks into the road; two fists clenched
			stand(captain)
			stand(breaker)
			face(cp, "Open", "Smirk")
			face(wp, k < 0.5 and "Shut" or "Open", k > 0.5 and "Open" or "Smirk")
			cp.swords = 2
			cp.cf = body(spotC, pi - 0.35, cp.scale, 0, rad(-5 * k))
			cp.rh, cp.lh = hold(V(1.35, -0.15, -0.5), V(0.7, 0.35, -0.7)), hold(V(-1.35, -0.15, -0.5), V(-0.7, 0.35, -0.7))
			local shot = out(seg(k, 0.12, 0.35), 2)
			for i, draw in ropes do
				local a = cp.cf * (V(i == 1 and 0.8 or -0.8, -0.5, -0.4) * cp.scale)
				local b = spotW + V(i == 1 and 2.2 or -2.2, 0.3, 1.6)
				draw(shot > 0 and a or nil, a:Lerp(b, shot), (1 - shot) * 1.5 + 0.2, 0.16)
			end
			if shot > 0 and c.once("fire") then
				FX.Sound("steel", 1.3, 1.1)
				FX.Sound("zap", 1.4, 0.7)
			elseif shot >= 1 and c.once("bite") then
				FX.Rubble(spotW + V(0, 0.4, 1.6), 5, 6, hex("6C6256"))
				FX.Sound("rock", 1.2, 0.9)
				FX.Shake(0.4) -- 1: the hooks bite
			end
			local up = smooth(seg(k, 0.4, 0.8))
			local shiver = sin(t * 75) * 0.05 * up
			wp.cf = body(spotW + V(shiver, 0, 0), pi + 0.3, wp.scale, 0, rad(-9 * up))
			wp.rh, wp.lh = reach(1.15, -0.5, -0.6):Lerp(reach(0.85, 1.45, -0.2, 80), up), reach(-1.15, -0.5, -0.6)
			wp.fist = 1 + 0.5 * up
			if up > 0 and every(t, dt, 14) then
				local a = rng:NextNumber(0, 6.28)
				FX.Bolt(spotW + V(cos(a) * 3, 0.5, sin(a) * 2), spotW + V(cos(a) * 5, rng:NextNumber(3, 7), sin(a) * 2), GOLD, 0.18, 2, 0.4)
			end
			cam(st + V(3 - k * 4, 2.6, 13.8 - k * 1.6), st + V(0.4, 4, 0), 56, 4 - k * 6)
		end)
		local stageAt = V(0, FLOOR, FIELD.Z + 5)
		local S = 1.45
		FX.Flash(HOT, 0.15, 0.2)
		FX.ImpactFrame(GOLD)
		FX.Sound("thunder", 0.8, 2)
		FX.Sound("rock", 0.5, 1.8)
		FX.Shake(1.25) -- 2: the giant stands; 3 is his fist, in `finish`
		local capFrom = cp.cf.Position
		local function wrist(x: number, y: number): Vector3
			return V(x * 5.4, y, -0.6)
		end
		run(c, 3.15, function(k, dt, t) -- lightning, and a giant stands there; then the wire goes tight
			local rise, whirl = out(seg(k, 0, 0.2), 2), inn(seg(k, 0.26, 1), 1.6)
			local spin = whirl * 5 * pi
			column(k < 0.16 and stageAt + V(0, 34, 0) or nil, stageAt, 5 * (1 - seg(k, 0.04, 0.16)))
			local wide = smooth(seg(k, 0.22, 0.4))
			local cf = CFrame.new(stageAt) * A(0, pi + spin, 0)
			local r, l = V(3.4, 8.4, -0.8):Lerp(wrist(1, 8.4), wide), V(-3.4, 8.4, -0.8):Lerp(wrist(-1, 8.4), wide)
			giant(cf, S * lerp(0.35, 1, rise), { r = r, l = l, lean = -0.12 * (1 - wide), jaw = 1 - 0.6 * wide, step = spin * 2 })
			wp.cf = AWAY -- he is in there
			-- the captain hangs on the other end and flies round with it
			local a = pi / 2 - spin
			local orbit = stageAt + V(cos(a) * 15, 11 + sin(spin * 0.5) * 2, sin(a) * 11)
			stand(captain)
			face(cp, "Open", "Open")
			cp.swords = 2
			local at = capFrom:Lerp(orbit, smooth(seg(k, 0.1, 0.4)))
			cp.cf = CFrame.lookAt(at, at + V(sin(a), 0.1, -cos(a) * 0.73)) * A(rad(-25), 0, t * 14)
			cp.rh, cp.lh = hold(V(1.35, 0.1, -0.4), V(1, 0.1, -0.3)), hold(V(-1.35, 0.1, -0.4), V(-1, 0.1, -0.3))
			ropes[1](at, cf * (r * S), 0.6 * (1 - wide), 0.45)
			ropes[2](at, cf * (l * S), 0.6 * (1 - wide), 0.45)
			if whirl > 0.05 and every(t, dt, 8 + whirl * 8) then
				FX.Ring(CFrame.new(stageAt + V(0, 11, 0)) * A(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)), 7, 13, floor(t * 12) % 2 == 0 and TAN or BONE, 0.3, "FX_Ring")
				FX.Puffs(stageAt + V(rng:NextNumber(-10, 10), 0.6, rng:NextNumber(-7, 7)), 2, 5, 2, DUST, 0.6, 4)
				FX.Sound("swing", 0.6 + whirl * 0.5, 1)
			end
			cam(V(9 - k * 14, FLOOR + 5 + k * 6, st.Z + 13), stageAt + V(0, 8.5, 0), 64, 6 - k * 10)
		end)
		ropes[1]()
		ropes[2]()
		column()
		local away = cp.cf.Position
		FX.SpeedLines(0.8, HOT)
		FX.Sound("lunge", 0.5, 1.8)
		run(c, c.data.HitAt, function(k, dt, t) -- all of the swing goes into one fist
			local slide, blow = smooth(seg(k, 0, 0.75)), inn(seg(k, 0.35, 0.85), 2)
			local cf = CFrame.new(stageAt:Lerp(V(0, FLOOR, BOSS.Z + 17), slide)) * A(0, pi * 2 * out(seg(k, 0, 0.45)) - 0.5 * (1 - blow), 0)
			local fist = V(6, 9.5, 3.2):Lerp(V(0.6, 6, -5.6), blow)
			giant(cf, S, { r = fist, l = V(-3.4, 7, -3.2):Lerp(V(-4, 5, 1.6), blow), lean = 0.1 + 0.35 * blow, jaw = 0.9, step = k * 14 })
			stand(captain)
			face(cp, "Open", "Grin")
			cp.swords = 2
			cp.cf = CFrame.new(away:Lerp(V(-9, FLOOR + 14, BOSS.Z + 22), smooth(k))) * A(0, -0.4, 0) * A(rad(-20), 0, 0)
			cp.rh, cp.lh = hold(V(1.35, 0.3, -0.4), V(0.8, 0.8, -0.2)), hold(V(-1.35, 0.3, -0.4), V(-0.8, 0.8, -0.2))
			if every(t, dt, 9) then
				FX.Puffs(cf.Position + V(rng:NextNumber(-4, 4), 0.6, 3), 3, 5, 2.2, DUST, 0.6, 4)
				FX.Rubble(cf.Position + V(0, 0.4, 0), 3, 9, hex("6C6256"))
				FX.Sound("thump", 0.8, 1)
			end
			cam(V(17 - k * 4, FLOOR + 6 + k * 2, FIELD.Z + 21 - k * 11), V(0, FLOOR + 8.5, lerp(FIELD.Z, BOSS.Z + 9, smooth(k))), 62, -5 + k * 8)
		end)
		local seat = V(0, FLOOR, 21)
		local giantFrom = V(0, FLOOR, BOSS.Z + 17)
		wp.cf = CFrame.new(giantFrom + V(0, 9, 0))
		land(c, TAN, function(k, t) -- one step back over the whole street, and he sits down behind everybody
			local j, down = smooth(seg(k, 0.12, 0.6)), smooth(seg(k, 0.5, 0.72))
			giant(CFrame.new(giantFrom:Lerp(seat, j) + V(0, sin(j * pi) * 15, 0)), lerp(S, 1.15, j), { r = V(5.2, 1.4, -3), l = V(-5.2, 1.4, -3), lean = 0.1, sit = down, step = j < 1 and j * 9 or 0 })
			if down >= 1 and c.once("sit") then
				FX.Puffs(seat + V(0, 0.8, -3), 10, 14, 2.6, DUST, 0.8, 4)
				FX.Sound("rock", 0.6, 1.5)
				FX.Shake(0.8) -- 4: he sits down
			end
		end)
		giant()
	end)

	------------------------------------------------------------------ SpinningCaptain + CheckeredBlade: fire on one side of the wheel, water on the other
	scenes.FlameWheel = painted(function(c)
		local st = c.pos
		local captain, boy = who(c, "SpinningCaptain"), who(c, "CheckeredBlade")
		local cp, bp = captain.pose, boy.pose
		local spotC, spotB = st - V(6.4, 0, 0), st + V(6.4, 0, 0)
		FX.Mood(hex("A8D0C8"), -0.15, 0.3)
		meet(c, captain, spotC, spotB, -pi / 2 - 0.5, pi / 2 + 0.5)
		local streaks = { gash(c, hex("AEB6C8")), gash(c, TEAL) }
		run(c, 1.6, function(k, dt, t) -- past each other, close enough to feel it
			local crouch, dash = smooth(seg(k, 0, 0.35)), out(seg(k, 0.42, 0.62), 2)
			for i, a in { captain, boy } do
				local p, side = a.pose, i == 1 and -1 or 1
				local home, there = i == 1 and spotC or spotB, i == 1 and spotB or spotC
				stand(a)
				face(p, "Open", dash > 0 and "Open" or "Smirk")
				p.swords = i == 1 and 2 or 1
				local at = home:Lerp(there, dash) + V(0, 0, side * -1.6 * sin(dash * pi) - side * 1.2 * dash)
				local yaw = side * (pi / 2 + lerp(0.5, 0.25, dash))
				p.cf = body(at, yaw, p.scale, 0, rad(-6 - 16 * crouch * (1 - seg(k, 0.7, 1))))
				p.rh = hold(V(1.2, -0.1, 0.4), V(0.7, 0, 0.8)):Lerp(hold(V(1.2, 0.25, -0.9), V(0.9, 0.35, -0.5)), dash)
				p.lh = i == 1 and hold(V(-1.2, -0.1, 0.4), V(-0.7, 0, 0.8)):Lerp(hold(V(-1.2, 0.25, -0.9), V(-0.9, 0.35, -0.5)), dash) or reach(-0.9, 0, -0.9)
				local w = 0.9 * (1 - seg(k, 0.6, 0.95))
				streaks[i](dash > 0 and home + V(0, 3.2 + side * 0.7, 0) or nil, at + V(0, 3.2 + side * 0.7, 0), w)
			end
			if dash > 0 and c.once("dash") then
				FX.SpeedLines(0.35, FOAM)
				FX.Sound("lunge", 0.9, 1.4)
			end
			if dash > 0.45 and c.once("clash") then
				FX.Star(CFrame.new(st + V(0, 3.6, 1.5)), 6, WHITE, 0.35)
				FX.Burst(st + V(0, 3.6, 0), "spark", 22, WHITE, FIRE, 34, 1.6, 0.5)
				FX.Sound("steel", 1, 1.6)
				FX.Shake(1.2)
			end
			cam(st + V(1.5 - k * 3, 2.8, 15.5 - k * 2), st + V(0, 3.6, 0), 58, 5 - k * 9)
		end)
		streaks[1]()
		streaks[2]()
		local paint = { { FIRE, HOT }, { TEAL, FOAM } }
		local arcs = {}
		for i, tone in paint do
			arcs[i] = { ribbon(c, tone[1], 14), ribbon(c, tone[2], 12) }
		end
		local tongues = {}
		for i = 1, 12 do
			tongues[i] = keep(c, FX.Mesh("FX_Flame", AWAY, 1, i % 2 == 0 and FIRE or EMBER, 0))
		end
		local FLAME = tongues[1].Size
		local drops = flecks(c, 26, { TEAL, FOAM, WHITE })
		-- the wheel itself: hub, its plane (turns round +Z of cf), radius, how far it has turned
		local function wheel(cf: CFrame?, r: number, turn: number)
			for i, pair in arcs do
				local base = turn + (i == 1 and 0 or pi)
				for j, draw in pair do
					if not cf then
						draw()
						continue
					end
					local rr = r * (j == 1 and 1 or 0.76)
					draw(function(u)
						local a = base - (1 - u) * pi * 0.92
						return cf * V(cos(a) * rr, sin(a) * rr, 0)
					end, 1, 0, r * (j == 1 and 0.3 or 0.15))
				end
			end
			for i, q in tongues do
				if not cf then
					q.CFrame = AWAY
					continue
				end
				local a = turn - (i / #tongues) * pi * 0.9
				local at = cf * V(cos(a) * r, sin(a) * r, 0)
				q.Size = FLAME * V(0.16, 0.24 - i * 0.008, 0.16) * r
				q.CFrame = CFrame.lookAt(at, cf * V(cos(a) * r * 2, sin(a) * r * 2, 0), cf.LookVector) * A(-pi / 2, 0, 0) * CFrame.new(0, q.Size.Y * 0.4, 0)
			end
			for i, q in drops do
				local u = (os.clock() * 1.7 + i * 0.618) % 1
				local a = turn + pi - (i / #drops) * pi * 0.95
				q.Size = V(1, 1, 1) * (cf and r * 0.09 * (1 - u) or 0) + V(0.01, 0.01, 0.01)
				q.CFrame = cf and cf * CFrame.new(V(cos(a), sin(a), 0) * r * (1.08 + u * 0.5)) * A(u * 5, i, 0) or AWAY
			end
		end
		local function riders(cf: CFrame, r: number, turn: number, t: number)
			for i, a in { boy, captain } do
				local p, ang = a.pose, turn + (i == 1 and 0 or pi)
				stand(a)
				face(p, "Open", "Open")
				p.swords = i == 1 and 1 or 2
				local at = cf * V(cos(ang) * r, sin(ang) * r, 0)
				p.cf = CFrame.lookAt(at, cf * V(cos(ang + 0.5) * r * 1.1, sin(ang + 0.5) * r * 1.1, 0), cf.LookVector) * A(0, 0, t * (i == 1 and 6 or 15))
				p.rh = hold(V(1.2, 0.2, -0.8), V(0.8, 0.2, -0.7))
				p.lh = i == 2 and hold(V(-1.2, 0.2, -0.8), V(-0.8, 0.2, -0.7)) or reach(-0.6, 0.2, -1.1)
			end
		end
		local starts = { bp.cf, cp.cf }
		FX.Sound("fireWhoosh", 0.8, 1.6)
		FX.Sound("water", 0.8, 1.5)
		run(c, 3.05, function(k, dt, t) -- blade to blade, round and round, once about the whole field
			local open = out(k * 3.5)
			local a = pi / 2 - smooth(k) * 2 * pi
			local hub = V(cos(a) * 14, FLOOR + 7, FIELD.Z + 4 + sin(a) * 10)
			local cf = CFrame.new(hub) * A(0, sin(a * 1) * 0.35 - 0.2, rad(8 * cos(a)))
			local r, turn = lerp(2.5, 6.2, open), -t * 13
			wheel(cf, r, turn)
			riders(cf, r, turn, t)
			if k < 0.12 then
				bp.cf, cp.cf = starts[1]:Lerp(bp.cf, k / 0.12), starts[2]:Lerp(cp.cf, k / 0.12)
			end
			if every(t, dt, 16) then
				local wet = floor(t * 16) % 2 == 0
				FX.Puffs(V(hub.X, FLOOR + 0.6, hub.Z), 2, 4, 1.7, wet and FOAM or hex("FFC9A0"), 0.5, 4)
				FX.Ring(V(hub.X, FLOOR + 0.4, hub.Z), 1, 6, wet and TEAL or FIRE, 0.35)
				FX.Shake(0.5)
			end
			if every(t, dt, 5) then
				FX.Sound("swing", 0.9 + k * 0.4, 0.9)
			end
			cam(V(-4 + k * 8, FLOOR + 9 + 3 * sin(k * pi), st.Z + 14), V(hub.X * 0.55, FLOOR + 6, FIELD.Z + 2), 64, 6 - k * 12)
		end)
		-- the pool it leaves: four arms that run down into the middle
		local bowl, arms = { hoop(c, INK, 0, "FX_Shock"), hoop(c, TEAL, 0, "FX_Shock"), hoop(c, FIRE, 0) }, {}
		local deep = pool(c, hex("14505A"))
		for i = 1, 4 do
			arms[i] = ribbon(c, i % 2 == 0 and TEAL or FOAM, 12)
		end
		local mid = FIELD + V(0, 0, 3)
		FX.Sound("water", 0.55, 2)
		run(c, c.data.HitAt, function(k, dt, t) -- it lies down, the street begins to turn, and out of the middle it goes for the boss
			local lie, go = smooth(seg(k, 0, 0.3)), inn(seg(k, 0.52, 1), 1.8)
			local hub = V(0, lerp(7, 3.5, lie) + FLOOR + 6 * smooth(seg(k, 0.4, 0.6)), FIELD.Z + 4):Lerp(FRONT, go)
			local cf = CFrame.new(hub) * A(-pi / 2 * lie * (1 - smooth(seg(k, 0.42, 0.62))), 0, 0)
			local r, turn = 6.2 + 2.6 * lie - 2.4 * go, -t * (13 + 9 * k)
			wheel(cf, r, turn)
			riders(cf, r, turn, t)
			local wide = 15 * out(seg(k, 0.05, 0.4)) * (1 - 0.5 * go)
			deep(mid, wide)
			for i, draw in bowl do
				draw(CFrame.new(mid + V(0, 0.25 + i * 0.08, 0)) * A(0, -t * 4, 0), wide * (i == 1 and 1.05 or i == 2 and 1 or 1.12))
			end
			for i, draw in arms do
				draw(wide > 1 and function(u: number): Vector3
					local a = i / 4 * 2 * pi - t * 6 + u * 3.4
					return mid + V(cos(a) * wide * (0.12 + 0.82 * u), 0.5, sin(a) * wide * (0.12 + 0.82 * u))
				end or nil, 1, 0, 1.2)
			end
			if go > 0 and c.once("go") then
				FX.SpeedLines(0.5, FOAM)
				FX.Sound("lunge", 0.55, 1.8)
				FX.Sound("fireBlast", 0.7, 1.6)
				FX.Shake(1)
			end
			if every(t, dt, 14) then
				local a = rng:NextNumber(0, 6.28)
				FX.Puffs(mid + V(cos(a) * wide, 0.6, sin(a) * wide), 2, 4, 1.6, FOAM, 0.5, 5)
				FX.Shake(0.4 + k * 0.2)
			end
			cam(V(8 - k * 11, FLOOR + 17 - k * 5, st.Z + 10 - go * 8), V(0, FLOOR + 3 + 5 * go, lerp(FIELD.Z + 3, BOSS.Z + 8, go)), 62, -6 + k * 9)
		end)
		wheel(nil, 1, 0)
		deep(V(0, -160, 0), 0)
		for _, list in { bowl, arms } do
			for _, draw in list :: any do
				draw()
			end
		end
		punch(FRONT, TEAL, 1)
		land(c, TEAL)
	end)

	------------------------------------------------------------------ SpikyAngler + SilverAssassin: the best bait in the world
	scenes.LightningReel = painted(function(c)
		local st = c.pos
		local angler, killer = who(c, "SpikyAngler"), who(c, "SilverAssassin")
		local ap, kp = angler.pose, killer.pose
		local spotA, spotK = st - V(4.6, 0, 0), st + V(4.6, 0, 0)
		FX.Mood(hex("C0B0E8"), -0.18, 0.3)
		meet(c, angler, spotA, spotK, pi - 0.35, pi + 0.3)
		local pole = { rope(c, hex("6A4326"), 4), rope(c, hex("8C5A30"), 4) }
		local line, hook, reel = rope(c, BONE, 10), hoop(c, VIOLET), box(c, hex("D9DEE8"))
		-- the rod in his right hand: where it is held, where it points, how far it bends. Returns its tip
		local function rod(way: Vector3, bow: number): Vector3
			local grip = ap.cf * (ap.rh.Position * ap.scale)
			local dir = way.Unit
			local mid, tip = grip + dir * 3.6 + V(0, bow * 0.4, 0), grip + dir * 7.4 - V(0, bow, 0)
			pole[1](grip - dir * 1.1, mid, 0, 0.3)
			pole[2](mid, tip, 0, 0.18)
			reel.Size, reel.CFrame = V(0.7, 0.7, 0.5), CFrame.new(grip + dir * 0.9 - V(0, 0.45, 0)) * A(os.clock() * 9, 0, 0)
			return tip
		end
		local function crackle(at: Vector3, n: number, r: number)
			for _ = 1, n do
				local a, b = rng:NextNumber(0, 6.28), rng:NextNumber(-1, 1)
				FX.Bolt(at + V(cos(a), b, sin(a)) * r * 0.5, at + V(cos(a), b, sin(a)) * r * 1.3, rng:NextNumber() < 0.5 and VIOLET or FROST, 0.14, 2, 0.32)
			end
		end
		FX.Sound("zap", 1.2, 0.8)
		run(c, 1.65, function(k, dt, t) -- a cast. He lets it happen, hands in his pockets
			stand(angler)
			stand(killer)
			face(ap, "Open", k > 0.5 and "Open" or "Grin")
			face(kp, k < 0.35 and "Shut" or "Open", "Smirk")
			local back, whip = smooth(seg(k, 0, 0.35)), out(seg(k, 0.4, 0.55), 2)
			ap.cf = body(spotA, pi - 0.55, ap.scale, 0, rad(10 * back - 18 * whip))
			ap.rh, ap.lh = REST_R:Lerp(reach(1.05, 1.2, 0.3), back):Lerp(reach(0.7, 0.35, -1.35), whip), reach(0.35, -0.2, -1.1)
			local tip = rod(V(0.1, 0.9, 0.4):Lerp(V(-0.55, 1, 0.35), back):Lerp(V(0.75, 0.75, 0.2), whip), 0.9 * whip * (1 - whip) * 4)
			kp.cf = body(spotK, pi + 0.25, kp.scale)
			kp.rh, kp.lh = reach(1.0, -0.75, 0.25), reach(-1.0, -0.75, 0.25)
			local fly = out(seg(k, 0.46, 0.72), 1.6)
			local goal = kp.cf * (V(0, -0.35, -0.6) * kp.scale)
			local bait = (tip - V(0, 1.6, 0)):Lerp(goal, fly) + V(0, sin(fly * pi) * 3, 0)
			line(tip, bait, 1.6 * (1 - fly) + 1.2 * sin(fly * pi) + 0.15, 0.09)
			if fly >= 1 then
				hook(CFrame.new(kp.cf.Position - V(0, 0.3 * kp.scale, 0)) * A(0.12 * sin(t * 12), t * 8, 0.1), 1.3 * kp.scale)
				if c.once("hooked") then
					FX.Star(CFrame.new(goal + V(0, 0, 1.4)), 3.4, WHITE, 0.3)
					FX.Sound("steel", 1.6, 1)
					FX.Sound("thunder", 1.4, 0.8)
					FX.Shake(0.7)
				end
			end
			if whip > 0 and c.once("whip") then
				FX.Sound("swing", 1.2, 1.4)
			end
			if every(t, dt, 6 + k * 14) then
				crackle(kp.cf.Position, 1, 2.6)
			end
			cam(st + V(-2 + k * 4, 2.7, 14.4 - k * 1.8), st + V(0.2, 4.2, 0), 57, -4 + k * 7)
		end)
		local trail = ribbon(c, VIOLET, 20)
		local away = kp.cf.Position
		local ground = V(-1.5, FLOOR, st.Z - 1)
		local over = ground + V(0, 9, 0)
		local function swing(u: number): Vector3 -- once, twice, faster, over his head
			local a = -0.2 - (0.35 * u + 0.65 * u * u) * 5 * pi
			return away:Lerp(over + V(cos(a) * 10, 1.5 + sin(a) * 1.5, sin(a) * 7), smooth(u * 3.4))
		end
		FX.SpeedLines(0.6, LILAC)
		FX.Sound("zap", 0.8, 1.2)
		run(c, 2.9, function(k, dt, t) -- everything he has, twice round his head
			local at = swing(k)
			stand(killer)
			face(kp, "Open", "Grin")
			kp.swords = 2
			kp.cf = CFrame.lookAt(at, swing(math.min(1, k + 0.02)) + V(0, 0, 0.001)) * A(rad(-60), 0, t * 7)
			kp.rh, kp.lh = hold(V(1.2, 0.6, -0.6), V(0.4, 1, -0.2)), hold(V(-1.2, 0.6, -0.6), V(-0.4, 1, -0.2))
			stand(angler)
			face(ap, "Open", "Open")
			local way = at - over
			ap.cf = body(ground, math.atan2(-way.X, -way.Z), ap.scale, 0, rad(-6))
			ap.rh, ap.lh = reach(0.5, 1.1, -0.9), reach(-0.3, 0.75, -1.05)
			local tip = rod(V(way.X * 0.6, 7, way.Z * 0.6), 0.8 + k)
			line(tip, at, 0, 0.12)
			hook(CFrame.new(at) * A(t * 9, 0, t * 5), 1.35 * kp.scale)
			trail(swing, k, math.max(0, k - 0.2 - 0.1 * k), 1.8)
			if every(t, dt, 18) then
				crackle(at, 2, 3)
				FX.Shake(0.3 + k * 0.3)
			end
			if every(t, dt, 6) then
				FX.Sound("swing", 0.8 + k * 0.7, 1)
				FX.Ring(ground + V(0, 0.4, 0), 2, 8 + k * 5, floor(t * 6) % 2 == 0 and VIOLET or BONE, 0.35, "FX_Ring")
			end
			cam(V(7 - k * 12, FLOOR + 6 + k * 3, st.Z + 19 - k * 2), over + V(0, -1.6, -1), 62, 7 - k * 13)
		end)
		trail()
		local throwFrom, far = kp.cf.Position, V(0, FLOOR + 8, BOSS.Z - 9)
		local bolt, back = ray(c, VIOLET, LILAC), ray(c, FROST, WHITE)
		FX.Flash(LILAC, 0.15, 0.2)
		FX.Sound("thunder", 0.9, 2)
		FX.Sound("lunge", 0.5, 1.7)
		FX.Shake(1.2)
		run(c, c.data.HitAt, function(k, dt, t) -- straight through. And back again
			local go, pull = inn(seg(k, 0.04, 0.34), 1.5), inn(seg(k, 0.6, 1), 2)
			local at = throwFrom:Lerp(far, go):Lerp(V(0, FLOOR + 10, BOSS.Z + 18), pull)
			stand(killer)
			face(kp, "Open", "Open")
			kp.swords = 2
			kp.cf = CFrame.lookAt(at, at + V(0, 0, pull > 0 and 1 or -1)) * A(rad(-50), 0, t * 18)
			kp.rh, kp.lh = hold(V(0.7, 0.9, -1), V(0.3, 1, -0.3)), hold(V(-0.7, 0.9, -1), V(-0.3, 1, -0.3))
			stand(angler)
			face(ap, "Open", pull > 0 and "Open" or "Grin")
			ap.cf = body(ground, 0.12, ap.scale, 0, rad(lerp(-20, 22, smooth(seg(k, 0.5, 0.75)))))
			ap.rh, ap.lh = reach(0.5, 0.3, -1.4):Lerp(reach(0.6, 1.1, -0.4), smooth(seg(k, 0.5, 0.75))), reach(-0.1, 0.05, -1.3)
			local heave = smooth(seg(k, 0.5, 0.75))
			local tip = rod(V(0.05, 0.4, -1):Lerp(V(0.1, 1.2, 0.25), heave), 2.2 * heave)
			line(tip, at, 2 * seg(k, 0.36, 0.5) * (1 - heave), 0.13)
			hook(CFrame.new(at) * A(pi / 2, t * 9, 0), 1.4 * kp.scale)
			bolt(go > 0.02 and throwFrom or nil, throwFrom:Lerp(far, go), 3 * (1 - seg(k, 0.34, 0.6)) * (1 + 0.1 * sin(t * 70)))
			back(pull > 0.02 and far or nil, at, 3.4 * (1 + 0.1 * sin(t * 80)))
			if go >= 1 and c.once("through") then
				burst(FRONT, 6, VIOLET, 0.45)
				FX.Sound("punch", 0.8, 1.5)
			end
			if pull > 0 and c.once("pull") then
				FX.SpeedLines(0.5, FROST)
				FX.Sound("steel", 0.9, 1.3)
				FX.Sound("lunge", 0.8, 1.6)
			end
			if every(t, dt, 20) then
				crackle(at, 2, 3.4)
				FX.Shake(0.6)
			end
			cam(V(lerp(13, 11, k), FLOOR + 7 + 3 * smooth(k), st.Z + 15 - 5 * smooth(k)), V(0, FLOOR + 6.5, lerp(FIELD.Z + 4, BOSS.Z + 9, smooth(k * 1.6))), 62, 5 - k * 9)
		end)
		for _, draw in { bolt, back, line, hook, pole[1], pole[2] } :: any do
			draw()
		end
		reel.CFrame = AWAY
		land(c, VIOLET)
	end)

	------------------------------------------------------------------ ShadowSovereign + GoldenDancer: what the light does, the shadow does too
	scenes.ShadowLightDuet = painted(function(c)
		local st = c.pos
		local king, dancer = who(c, "ShadowSovereign"), who(c, "GoldenDancer")
		local kp, gp = king.pose, dancer.pose
		local spotG, spotK = st - V(4.4, 0, 0), st + V(4.4, 0, 0)
		FX.Mood(hex("C4B4E0"), -0.22, 0.3)
		meet(c, dancer, spotG, spotK, pi - 0.3, pi + 0.3)
		local shade = double(c, dancer)
		local sp, hl = shade.pose, shade.rig.highlight
		if hl then -- the same body, all of it black, with a rim of light
			hl.FillColor, hl.FillTransparency, hl.OutlineColor = hex("1B1236"), 0.08, LILAC
		end
		local halfLight, halfDark = hoop(c, GOLD, 0, "FX_Shock"), hoop(c, VIOLET, 0, "FX_Shock")
		local spill, dust = pool(c, hex("7852E0")), flecks(c, 44, { GOLD, LILAC, HOT, hex("7852E0") })
		local risen = spotG + V(4.4, 0, 0)
		FX.Sound("void", 0.8, 1.2)
		run(c, 1.85, function(k, dt, t) -- a hand is raised, and the shadow on the road gets up
			stand(dancer)
			stand(king)
			stand(shade)
			face(gp, k < 0.5 and "Shut" or "Open", "Smirk")
			face(kp, "Open", k > 0.4 and k < 0.7 and "Open" or "Smirk")
			local up = out(seg(k, 0.2, 0.5))
			kp.cf = body(spotK + V(1.4 * smooth(k), 0, 0), pi + 0.3, kp.scale)
			kp.rh, kp.lh = reach(1.15, -0.6, -0.85):Lerp(reach(1.35, 0.85, -0.8, 70), up), REST_L
			gp.swords = 1
			gp.cf = body(spotG - V(1.2 * smooth(k), 0, 0), pi - 0.25, gp.scale)
			gp.rh, gp.lh = hold(V(1.3, lerp(-0.3, 0.75, smooth(k)), -0.55), V(0.35, 1, -0.1)), reach(-1.25, 0.1, -0.35)
			local rise = out(seg(k, 0.35, 0.85), 2)
			spill(gp.cf.Position:Lerp(risen, smooth(seg(k, 0.1, 0.4))), 3.4 * out(k * 3) * (1 - seg(k, 0.88, 1)))
			face(sp, "Open", "Smirk")
			sp.swords = 1
			sp.cf = rise > 0 and body(risen - V(0, 6.5 * (1 - rise), 0), pi + 0.05, sp.scale) or AWAY
			sp.rh, sp.lh = gp.rh, gp.lh
			halfLight(CFrame.new(gp.cf.X, FLOOR + 0.3, gp.cf.Z), 3.6 * out(k * 2))
			halfDark(CFrame.new(kp.cf.X, FLOOR + 0.3, kp.cf.Z), 3.6 * out(k * 2))
			drift(dust, st + V(0, 4.5, 0), V(24, 9, 8), out(k * 2), -t, 0.35)
			if rise > 0 and c.once("rise") then
				FX.Puffs(risen + V(0, 0.8, 0), 7, 4, 1.6, NIGHT, 0.6, 4)
				FX.Sound("sub", 0.9, 1.4)
				FX.Shake(0.7)
			end
			shade.rig:Render()
			cam(st + V(-2.4 + k * 4, 2.6, 14.6 - k * 1.2), st + V(0.2, 4, 0), 57, -4 + k * 6)
		end)
		spill(V(0, -160, 0), 0)
		halfLight()
		halfDark()
		local trails = { ribbon(c, GOLD, 18), ribbon(c, hex("8E6CF0"), 18) }
		local from = { gp.cf.Position, sp.cf.Position }
		local heart = V(0, FLOOR + 6, FIELD.Z + 9)
		local function step(u: number, i: number): Vector3 -- a figure of eight, and the same one in the mirror
			local a, side = u * 3 * pi, i == 1 and -1 or 1
			return from[i]:Lerp(heart + V(side * (4 + 9 * math.abs(sin(a))), 1.5 * sin(a * 2) + 4 * u, cos(a) * 7), smooth(u * 4))
		end
		FX.SpeedLines(0.6, HOT)
		FX.Sound("lunge", 0.8, 1.3)
		run(c, 3.25, function(k, dt, t) -- one turns left, one turns right
			stand(king)
			face(kp, "Open", "Grin")
			local beat = sin(t * 9) -- he conducts
			kp.cf = body(spotK + V(1.4, 0, 0.5), 0.35, kp.scale)
			kp.rh, kp.lh = reach(1.2, 0.8 + 0.4 * beat, -0.9, 60), reach(-1.2, 0.8 - 0.4 * beat, -0.9, 60)
			for i, a in { dancer, shade } do
				local p = a.pose
				local u = math.max(0, k - (i - 1) * 0.025) -- never quite at the same moment
				stand(a)
				face(p, "Open", "Grin")
				local at = step(u, i)
				twirl(p, at - V(0, 1.645 * p.scale, 0), t * 12 * (i == 1 and 1 or -1), 0, 0.35)
				trails[i](function(v)
					return step(v, i)
				end, u, math.max(0, u - 0.24), 1.5)
			end
			drift(dust, heart, V(34, 14, 20), 1.3, -t, 0.5)
			if every(t, dt, 7) then
				local left = floor(t * 7) % 2 == 0
				local at = step(k, left and 1 or 2)
				FX.Slash(CFrame.lookAt(at, at + V(left and -1 or 1, 0, 1)), 5, left and GOLD or LILAC, 0.25)
				FX.Sound("chime", 1 + (floor(t * 7) % 3) * 0.2, 0.6)
				FX.Sound("slash", 1.2, 0.5)
				FX.Shake(0.3)
			end
			shade.rig:Render()
			cam(V(sin(k * 2.2 - 1.1) * 7, FLOOR + 7 + k * 2, st.Z + 14 - k * 5), heart + V(0, 1 + k * 2, 0), 62, 5 - k * 10)
		end)
		trails[1]()
		trails[2]()
		local wings = { V(-11, FLOOR + 14, FIELD.Z + 6), V(11, FLOOR + 14, FIELD.Z + 6) }
		local starts = { gp.cf.Position, sp.cf.Position }
		local cross = { gash(c, GOLD), gash(c, hex("8E6CF0")) }
		FX.Sound("charge", 0.9, 1)
		run(c, c.data.HitAt, function(k, dt, t) -- from both sides at once, one cut made of two
			local set, go = out(seg(k, 0, 0.35), 2), inn(seg(k, 0.42, 0.82), 1.8)
			for i, a in { dancer, shade } do
				local p, side = a.pose, i == 1 and -1 or 1
				stand(a)
				if go <= 0 then
					face(p, k < 0.2 and "Shut" or "Open", "Smirk")
					p.swords = 1
					p.cf = CFrame.new(starts[i]:Lerp(wings[i], set)) * A(0, pi - side * 0.5 + (1 - set) * 2 * pi * side, 0)
					p.rh, p.lh = hold(V(1.2, 0.8, -0.5), V(0.3, 1, -0.2)), reach(-1.2, 0.2, -0.5)
				else
					lunge(a, wings[i]:Lerp(FRONT + V(-side * 7, -4, 0), go), BOSS)
					p.swords, p.fist, p.fire = 1, 1, 0
					p.rh = hold(V(0.5, 0.6, -1.35), V(-0.7 * side, 0.2, -1))
				end
				cross[i](go > 0.5 and FRONT + V(side * 13, 10, 1) or nil, FRONT + V(side * 13, 10, 1) - V(side * 26, 19, 0) * out(seg(k, 0.68, 0.9)), 2.4 * seg(k, 0.66, 0.76))
			end
			kp.cf = body(spotK + V(1.4, 0, 0.5), 0.35, kp.scale)
			kp.rh = reach(0.8, 0.45, -1.4)
			if go > 0 and c.once("go") then
				FX.SpeedLines(0.5, LILAC)
				FX.Sound("lunge", 0.6, 1.7)
				FX.Sound("cleave", 0.8, 1.5)
			end
			drift(dust, heart + V(0, 6, 0), V(30, 12, 14), 1.2, -t, 0.8)
			shade.rig:Render()
			cam(V(-3 + k * 5, FLOOR + 9 + 2 * set, FIELD.Z + 23 - go * 5), V(0, FLOOR + 11 - 3 * go, lerp(FIELD.Z, BOSS.Z + 8, go)), 62, -4 + k * 7)
		end)
		cross[1]()
		cross[2]()
		sp.cf = AWAY -- and the shadow is a shadow again
		shade.rig:Render()
		FX.Puffs(FRONT + V(-7, -4, 2), 8, 5, 2, NIGHT, 0.7, 4)
		punch(FRONT, LILAC, 1)
		land(c, LILAC, function(k, t)
			drift(dust, V(0, FLOOR + 9, -10), V(50, 18, 36), 1.5 * (1 - seg(k, 0.6, 1)), t, 0.35)
		end)
	end)

	return scenes
end
