"""of_scene.py : writes the new Q and E and the climax of R into AnimeScenesOrangeFighter (from the version before the rework)"""
import subprocess
F='src/Client/AnimeScenesOrangeFighter.luau'
s=subprocess.run(['git','show','HEAD:'+F],capture_output=True).stdout.decode('utf-8').replace('\r\n','\n')
def sub(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:80]); s=s.replace(a,b)
def cut(a,b,new):
    global s
    i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
sub('local OrbHero = require(script.Parent:WaitForChild("OrbHero"))\n','local OrbHero = require(script.Parent:WaitForChild("OrbHero"))\nlocal OrangeFX = require(script.Parent:WaitForChild("OrangeFX"))\n')
sub('-- His power is painted in flat tones with an ink rim: crimson tongues of flame, thin cyan warp rings, and one enormous\n-- faceted ball of everybody\'s light.','-- His power is painted in flat tones with an ink rim: crimson tongues of flame and fists, a cyan cannon fired from an arm\'s\n-- length, and one enormous faceted ball of everybody\'s light.')
sub('local RED_INK, BLUE_INK =','local FROST, CYAN, DEEPSEA, SEA_INK = hex("DDF8FF"), hex("7FDDF7"), hex("3AA9E6"), hex("0E2038") -- the cannon of E\nlocal RED_INK, BLUE_INK =')
sub('	local THREAD: { any } = { { SKY, 1 }, { WHITE, 0.5 } }\n','	local THREAD: { any } = { { SKY, 1 }, { WHITE, 0.5 } }\n	local WISP: { any } = { { CYAN, 1 }, { WHITE, 0.5 } }\n')
Q='''	function scenes.CrimsonPowerSurge(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, -6, 30)
		local ball: Vector3 = c.data.BallPosition
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local flames = aura(c, 13)
		local split = cracks(c, 9, SURGE)
		local clear = clearing(c, -30)
		local fist, drop = OrangeFX.MakeFists(5)
		local ghost, dropGhost = OrangeFX.MakeFists(4)
		keep(c, { Destroy = drop }); keep(c, { Destroy = dropGhost })
		local yaw0 = pi - 0.3
		local SIDE_R, SIDE_L = reach(1.2, -0.72, -0.12), reach(-1.2, -0.72, -0.12)
		-- fists up beside the shoulders, elbows out at a right angle
		local WIDE_R, WIDE_L = reach(1.86, 0.4, -0.42, 78), reach(-1.86, 0.4, -0.42, 78)
		local BEND = V(0.34, -0.52, 0.12)
		local ERUPT, THROW = 0.34, 0.64

		-- 1. everything pulled in
		local eye1, look1 = pos + mid + V(2.8, -1.7, 11.8), pos + mid + V(0, 0.7, 0)
		FX.Mood(hex("E0705A"), -0.1, 0.3, -0.12)
		run(c, ERUPT, function(k, dt, t)
			local e = out(seg(k, 0, 0.5))
			face(p, "Shut", "Grin") -- teeth clenched
			local lean = rad(-17 * e)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.04 * S, yaw0, S, -0.3 * S * e, lean)
			plant(p, 0.42 + 0.28 * e, 0, 0.3 * e, lean)
			p.squash = V(1 + 0.05 * e, 1 - 0.07 * e, 1 + 0.05 * e)
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(SIDE_R, e), reach(-1.28, -0.3, -0.25):Lerp(SIDE_L, e)
			g.bendR, g.bendL = V(0.3, 0.05, 0.12) * e, V(0.3, 0.05, 0.12) * e
			flames(pos, 1.35 * S, 2.6 + 1.6 * k, 0.55 * smooth(k), t)
			if c.once("in") then FX.Sound("charge", 1, 1.2) end
			if every(t, dt, 11) then hoop(pos + V(0, 0.25, 0), 8.5, 2.4, floor(t * 11) % 2 == 0 and SURGE or CORAL, 0.2) end
			cam(eye1 - V(0, 0, 1.4) * k, look1, 47, -4)
		end)

		-- 2. and out: the blaze stands up round him
		FX.Sound("blast", 0.9, 1.4); FX.Sound("fireBlast", 1.1, 1.2); FX.Shake(2); FX.SpeedLines(0.3, CORAL)
		CameraRig.Hit(0.8)
		for i = 0, 2 do hoop(pos + V(0, 0.3 + i * 0.12, 0), 2, 20 - i * 5, i == 0 and DEEP or i == 1 and SURGE or CORAL, 0.42 - i * 0.05, i == 0 and RED_INK or nil) end
		FX.Rubble(pos + V(0, 0.1, 0), 8, 10, ROAD)
		for x = -1, 1, 2 do FX.Puffs(pos + V(x * 5.5, 0.4, -1), 4, 5, 1.1, hex("C9B4B0"), 0.5, 1.2) end
		run(c, THROW, function(k, dt, t)
			local e = out(seg(k, 0, 0.35), 4)
			face(p, "Open", "Open")
			local lean = rad(lerp(-17, 12, e))
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.04 * S, yaw0, S, lerp(-0.3, -0.14, e) * S, lean)
			plant(p, 0.7, 0, lerp(0.3, 0.14, e), lean)
			p.squash = V(1, 1 + 0.05 * e, 1)
			p.rh, p.lh = SIDE_R:Lerp(WIDE_R, e), SIDE_L:Lerp(WIDE_L, e)
			g.bendR, g.bendL = V(0.3, 0.05, 0.12):Lerp(BEND, e), V(0.3, 0.05, 0.12):Lerp(BEND, e)
			flames(pos, (1.45 + 0.4 * e) * S, lerp(4.2, 17, e), 0.55 + 0.45 * e, t)
			split(pos, 9, 0.7 * e, 0.55)
			breeze(c, dt, 0.13, 0.06 * sin(t * 25))
			cam(eye1 - V(0, 0, 1.4) + V(1.5, 1.6, 3.6) * out(k), look1 + V(0, 1.6, 0) * out(k), lerp(47, 56, out(k)), lerp(-4, 3, k))
		end)

		-- 3. seen from up the street: five punches, five fists of fire past the lens
		clear(true)
		local eye2, look2 = pos + mid + V(-4.6, -1.2, -12.5), pos + mid + V(0.4, 0.5, 0)
		local COCK_R, COCK_L = reach(1.3, -0.02, 0.45), reach(-1.3, -0.02, 0.45)
		local OUT_R, OUT_L = reach(0.42, 0.12, -1.95), reach(-0.42, 0.12, -1.95)
		local GAP = (hit - THROW) / 5
		local from: { Vector3 } = {}
		cam(eye2, look2, 58, 5)
		run(c, hit, function(k, dt, t)
			local T = math.min(k * 5, 4.999)
			local n, u = floor(T), T % 1
			local right = n % 2 == 0
			local jab = u < 0.4 and out(u / 0.4) or 1 - 0.55 * smooth((u - 0.4) / 0.6)
			face(p, "Open", "Open")
			local lean = rad(-15)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.03 * S, (right and 0.34 or -0.34) * jab, S, -0.16 * S, lean)
			plant(p, 0.62, 0.4, 0.16, lean)
			p.squash = V(1, 1, 1 + 0.07 * jab)
			p.rh = COCK_R:Lerp(OUT_R, right and jab or 0)
			p.lh = COCK_L:Lerp(OUT_L, right and 0 or jab)
			g.bendR, g.bendL = V(0.35, -0.2, 0.2) * (right and 1 - jab or 1), V(0.35, -0.2, 0.2) * (right and 0 or 1) + V(0.35, -0.2, 0.2) * (right and 1 or -jab)
			if c.once("punch" .. n) then
				from[n + 1] = (p.cf * CFrame.new(V(right and 0.42 or -0.42, 0.1, -2.1) * S)).Position
				spark(from[n + 1], 3.4, EMBER, RED_INK)
				hoop(CFrame.new(from[n + 1]) * A(pi / 2, 0, 0), 0.6, 5, n % 2 == 0 and SURGE or CORAL, 0.24, RED_INK, true)
				FX.Sound("punch", 1 + n * 0.08, 1.2); FX.Sound("fireWhoosh", 1.2 + n * 0.08, 0.7); FX.Shake(1)
				if n == 0 then FX.SpeedLines(hit - t, CORAL) end
			end
			for i = 1, 5 do -- out of his fist, wider and wider, past the lens
				local age = from[i] and (T - (i - 1)) / 1.7 or -1
				if age < 0 or age > 1 then fist(i) continue end
				local s = i - 3
				local side = i % 2 == 1 and 1 or -1 -- the lens stands on his left: that side bows out wider
				local bow = V(side > 0 and 5.5 or -9.5, 1.4 + 1.3 * abs(s), -7)
				local goal = pos + mid + V(side > 0 and 7 or -15, 3 + 2 * abs(s), -20)
				local e = age ^ 1.15
				local at = from[i]:Lerp(from[i] + bow, e):Lerp((from[i] + bow):Lerp(goal, e), e)
				fist(i, CFrame.lookAt(at, from[i] + bow * 1.6), 1.25 + 0.75 * age, t)
			end
			for i = 1, 4 do -- the ones the eye only thinks it sees
				local r = floor(t * 24) * 7 + i * 13
				local x, y = sin(r * 1.7) * 1.7, cos(r * 2.3) * 0.9
				x += x < 0 and -1.1 or 1.1 -- to both sides of his face
				local at = p.cf * (V(x, 0.1 + y, -1.5 - 0.5 * sin(r)) * S)
				ghost(i, CFrame.lookAt(at, at + V(x * 0.12, 0, -1)), 0.8, t)
			end
			flames(pos, 1.8 * S, 16, 1, t)
			split(pos, 9, 0.8, 0.55)
			breeze(c, dt, 0.1, 0.08 * sin(t * 25))
			cam(eye2 + V(1.2, 0.3, -1.6) * k, look2, 58 + 5 * k, 5 - 3 * k)
		end)
		for i = 1, 4 do ghost(i) end
		clear(false)

		-- 4. from behind him: they hang over the ball in a fan, and wait for the word
		CameraRig.Hit(1.2); FX.ImpactFrame(CORAL); FX.Shake(2.2)
		FX.Sound("blastBig", 1.1, 1.2); FX.Sound("sub", 0.9, 1.1)
		hoop(pos + V(0, 0.3, 0), 2, 17, SURGE, 0.45, RED_INK); hoop(pos + V(0, 0.5, 0), 1.5, 12, CORAL, 0.38)
		FX.Burst(pos + V(0, 3, 0), "spark", 20, EMBER, SURGE, 24, 1.1, 0.5, V(0, 14, 0))
		local home = ball - V(0, ball.Y - pos.Y, 0)
		local eye3, look3 = V(home.X * 0.8 + 7, FLOOR + 17, home.Z + 19), V(home.X, FLOOR + 3, home.Z - 9)
		watch(c, function(k, t)
			local calm = smooth(seg(k, 0.35, 0.9))
			face(p, "Open", calm > 0.4 and "Smirk" or "Open")
			local lean = rad(lerp(-20, -5, calm))
			p.squash = Vector3.one
			p.cf = body(home, 0.2 * (1 - calm), S, -0.14 * S, lean)
			plant(p, lerp(0.62, 0.42, calm), 0.4, 0.14, lean)
			p.rh, p.lh = OUT_R:Lerp(GUARD_R, calm), COCK_L:Lerp(GUARD_L, calm)
			g.bendR, g.bendL = GUARD_BR * calm, V(0.35, -0.2, 0.2):Lerp(GUARD_BL, calm)
			local left = 1 - smooth(seg(k, 0.1, 0.7))
			flames(home, lerp(1.3, 1.8, left) * S, lerp(3.4, 14, left), k < 0.96 and lerp(0.5, 1, left) * (1 - smooth(seg(k, 0.7, 0.96))) or 0, t)
			split(pos, 9, 1, 0.6 * (1 - smooth(seg(k, 0.4, 0.9))))
			local come = out(seg(k, 0, 0.4))
			for i = 1, 5 do
				local rest = OrangeFX.FistRest(ball, i)
				local far = rest + V((i - 3) * 1.5, 1.5, -9)
				fist(i, far:Lerp(rest, come) + V(0, 0.18 * sin(t * 13 + i * 1.7), 0), OrangeFX.FIST, t)
			end
			settle(seg(k, 0.16, 1), eye3, look3, 60, 2)
		end)
		flames()
	end

'''
cut('	function scenes.CrimsonPowerSurge(c)','	------------------------------------------------------------------ E: here',Q)
sub('for i = 1, n do rows[i] = ribbon(m, 5, THREAD) end','for i = 1, n do rows[i] = ribbon(m, 5, WISP) end')
sub('local m = inked(c, "BlinkSlices", BLUE_INK)','local m = inked(c, "BlinkSlices", SEA_INK)')
E='''	-- the charge between his palms: a cyan ball with a white heart turned to the lens, two bands round it, and the wind
	-- that runs into it from all sides
	local function charge(c: any): (Vector3?, number?, number?, number?) -> ()
		local shell, glow = inked(c, "CannonCharge", SEA_INK, CYAN, 0.25), inked(c, "CannonChargeHeart", nil, WHITE, 0.05)
		local air = inked(c, "CannonWind", SEA_INK, FROST, 0.4)
		local skin, heart = solid(shell, "ball", CYAN), solid(glow, "ball", WHITE)
		local bands, winds = {}, {}
		for i = 1, 2 do bands[i] = ribbon(air, 14, WISP) end
		for i = 1, 9 do winds[i] = { draw = ribbon(air, 7, WISP), a = i * 2.4, off = (i * 0.618) % 1, tilt = -0.5 + (i * 0.37) % 1 } end
		return function(at: Vector3?, d: number?, t: number?, pull: number?)
			if not at or not d or not t or d < 0.05 then
				skin.CFrame, heart.CFrame = AWAY, AWAY
				for _, draw in bands do draw() end
				for _, q in winds do q.draw() end
				return
			end
			local beat = 1 + 0.06 * sin(t * 37)
			local look = CFrame.lookAt(at, at + lensFrom(at))
			skin.Size, skin.CFrame = Vector3.one * d * beat, CFrame.new(at)
			heart.Size, heart.CFrame = V(0.66, 0.66, 0.2) * d / beat, look * CFrame.new(0, 0, -0.5 * d)
			for i, draw in bands do
				local tilt = look * A(0, 0, i * 1.5 + t * 2) * A(0.4, 0, 0)
				local r = d * (0.78 + 0.1 * i)
				draw(function(u: number): Vector3
					local a = t * (i == 1 and 13 or -11) + u * 4.6
					return tilt * V(cos(a) * r, 0, sin(a) * r)
				end, 0, 1, 0.16 + d * 0.08, 1)
			end
			for _, q in winds do
				local u = pull and pull > 0.05 and (t * 2.6 + q.off) % 1.2 or 2
				if u >= 1.15 then q.draw() continue end
				q.draw(function(s: number): Vector3
					local r = d * 0.5 + 6.5 * (1 - s) ^ 1.4
					local a = q.a + s * 2.6
					return look * V(cos(a) * r, sin(a) * r, q.tilt * r * 0.6)
				end, math.max(0, u - 0.35), math.min(1, u), 0.4 * (pull or 0), 1.4)
			end
		end
	end
	function scenes.BlinkStep(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local cut, back = slices(c, 7), slices(c, 7)
		local power = charge(c)
		local beam, dropBeam = OrangeFX.MakeBeam()
		keep(c, { Destroy = dropBeam })
		local P = V(BOSS.X, 0, BOSS.Z + 13.5)
		P = V(P.X, ground(P.X, P.Z), P.Z)
		local air = V(BOSS.X, FLOOR + 7.2, BOSS.Z + 16) -- in his face, off the ground
		local CHARGE, GONE = 0.7, 0.85

		-- 1. both hands back at the hip, and everything runs together between them
		local yaw0 = pi - 0.95
		local HIP = V(1.5, -0.42, -1.05)
		local HOLD_R, HOLD_L = CFrame.new(HIP + V(0.3, -0.46, 0.34)) * A(0.35, 0.5, 0), CFrame.new(HIP + V(-0.42, 0.5, 0.3)) * A(-0.45, 0.4, pi)
		local BACK_R, BACK_L = V(0.35, -0.05, 0.35), V(-0.1, -0.5, -0.4)
		local eye1, look1 = pos + mid + V(-3.8, -0.9, 13), pos + mid + V(-1.4, 0.2, 0)
		FX.Mood(hex("7FC8F0"), -0.2, 0.3, -0.1)
		run(c, CHARGE, function(k, dt, t)
			local e = out(seg(k, 0, 0.34))
			face(p, k < 0.25 and "Shut" or "Open", k > 0.55 and "Open" or "Grin")
			local lean = rad(-12 * e)
			local j = V(sin(t * 61), 0, cos(t * 53)) * 0.035 * k * S
			p.cf = body(pos + j, lerp(pi - 0.3, yaw0, e), S, -0.24 * S * e, lean)
			plant(p, 0.42 + 0.26 * e, 0.3 * e, 0.24 * e, lean)
			p.squash = V(1 + 0.03 * e, 1 - 0.05 * e, 1 + 0.03 * e)
			g.palmR, g.palmL = e > 0.3, e > 0.3
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(HOLD_R, e), reach(-1.28, -0.3, -0.25):Lerp(HOLD_L, e)
			g.bendR, g.bendL = BACK_R * e, BACK_L * e
			local at: Vector3 = p.cf * (HIP * S)
			local d = 2.3 * out(seg(k, 0.2, 1), 2)
			power(at, d, t, smooth(seg(k, 0.12, 0.4)))
			breeze(c, dt, 0.06 + 0.05 * k, 0.05 * sin(t * 21))
			if c.once("in") then FX.Sound("charge", 1.1, 1.4); FX.Sound("wind", 1.3, 0.9, 0.7) end
			if every(t, dt, 9) then
				hoop(pos + V(0, 0.25, 0), 9, 2.2, floor(t * 9) % 2 == 0 and CYAN or FROST, 0.26, nil, true)
				if k > 0.25 then hoop(toLens(at), 4.4, 1, floor(t * 9) % 2 == 0 and WHITE or CYAN, 0.2, nil, true) end
				FX.Shake(0.3 + 0.7 * k); FX.Sound("tick", 1 + k, 0.6)
			end
			if k > 0.86 and c.once("full") then spark(at, 4, WHITE, SEA_INK); FX.Sound("chime", 1.5, 0.9) end
			cam(eye1 + V(0.7, 0.2, -2.6) * smooth(k), look1, lerp(50, 44, k), lerp(-5, 1, k))
		end)

		-- 2. gone, and there
		FX.Sound("pop", 1.2, 1.6); FX.Sound("zap", 1.9, 1); FX.Shake(1)
		local centre = pos + mid
		for i = -1, 1 do hoop(centre + V(0, i * 1.9, 0), 1.2, 7.5 - abs(i) * 2, i == 0 and WHITE or CYAN, 0.24, SEA_INK, true) end
		spark(centre, 4.4, WHITE, SEA_INK)
		FX.SpeedLines(0.32, FROST); FX.Flash(FROST, 0.3, 0.12)
		run(c, GONE, function(k)
			local e = out(seg(k, 0, 0.3), 2)
			p.squash = V(1 - 0.9 * e, 1 + 0.6 * e, 1 - 0.9 * e)
			p.cf = e < 0.97 and body(pos, yaw0, S, 0, 0) or AWAY
			power()
			cut(centre, S, 0.12 + 0.7 * k) -- what the eye keeps of him
			cam(eye1 + V(0.7, 0.4, -2.6 + 1.6 * k), look1, 46, 1)
		end)
		cut()

		local eye2, look2 = V(BOSS.X + 18, FLOOR + 6.4, BOSS.Z + 25), V(BOSS.X, FLOOR + 9.6, BOSS.Z + 9)
		local face0 = air + mid
		cam(eye2, look2, 62, -6)
		FX.Sound("pop", 1.5, 1.5); FX.Shake(1.2)
		hoop(CFrame.new(face0) * A(0, 0, pi / 2), 1, 7, FROST, 0.3, SEA_INK, true); hoop(face0, 1, 6.5, CYAN, 0.3, SEA_INK, true)
		local YAW = -0.3
		local THRUST_R, THRUST_L = reach(0.36, 0.06, -1.86) * A(rad(80), 0, -0.25), reach(-0.36, 0.06, -1.86) * A(rad(80), 0, 0.25)
		run(c, hit, function(k, dt, t)
			local pop, go = out(seg(k, 0, 0.22)), inn(seg(k, 0.62, 1), 2)
			face(p, "Open", "Open")
			local lean = rad(lerp(10 * pop, -16, go))
			p.squash = V(0.12 + 0.88 * pop, 1.5 - 0.5 * pop, 0.12 + 0.88 * pop)
			p.cf = body(air, lerp(YAW - 0.75, YAW, go), S, 0, lean)
			plant(p, 0.5, 0.6, 0.2, lean)
			g.palmR, g.palmL = true, true
			p.rh, p.lh = HOLD_R:Lerp(THRUST_R, go), HOLD_L:Lerp(THRUST_L, go)
			g.bendR, g.bendL = BACK_R * (1 - go), BACK_L * (1 - go)
			back(face0, S, k < 0.6 and 0.3 + k or nil)
			power(p.cf * (HIP:Lerp(V(0, 0.05, -2.25), go) * S), 2.5 + 1.1 * go, t, 0.6)
			breeze(c, dt, 0.12, 0)
			if go > 0 and c.once("go") then FX.Sound("lunge", 1.2, 1.3) end
			cam(eye2 - V(1.6, 0, 1.6) * k, look2, 62 - 5 * k, -6)
		end)
		back(); power()

		-- 3. from an arm's length
		CameraRig.Hit(1.6); FX.ImpactFrame(FROST, 0.6); FX.Shake(3); FX.SpeedLines(0.5, WHITE)
		FX.Sound("energyBlast", 0.8, 1.7); FX.Sound("blastBig", 0.9, 1.4); FX.Sound("sub", 0.8, 1.3)
		local muzzle: Vector3 = p.cf * (V(0, 0.05, -2.2) * S)
		local chest = V(BOSS.X, FLOOR + 10.4, BOSS.Z + 6)
		local goal = V(BOSS.X, FLOOR + 14, BOSS.Z - 26)
		local way = (goal - muzzle).Unit
		spark(muzzle, 8, WHITE, SEA_INK)
		for i = 0, 2 do hoop(P + V(0, 0.3 + i * 0.12, 0), 2, 24 - i * 6, i == 1 and CYAN or i == 0 and DEEPSEA or WHITE, 0.5 - i * 0.06, i == 0 and SEA_INK or nil) end
		FX.Puffs(P + V(0, 0.4, 0), 10, 11, 1.5, DUST, 0.55, 1.6)
		local STOP, OUT = 0.5, 0.68
		watch(c, function(k, t)
			local T = t - hit
			local shut = smooth(seg(T, STOP, OUT))
			if T < OUT then
				local open = out(seg(T, 0, 0.08))
				beam(muzzle, muzzle:Lerp(goal, open), 3.5 * out(seg(T, 0, 0.1), 2) * (1 - shut), t, shut * 0.7)
			else
				beam()
			end
			local n = floor(T * 12)
			if T < STOP and c.once("ring" .. n) then -- one shock after another, round the beam and along the street
				OrangeFX.Splash(chest + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0), way, 4 + 0.7 * n)
				if n % 2 == 0 then
					hoop(CFrame.lookAt(muzzle, muzzle + way) * CFrame.new(0, 0, -1) * A(pi / 2, 0, 0), 2, 9, WHITE, 0.3, SEA_INK, true)
					hoop(P + V(0, 0.4, -4), 4, 15 + 3 * n, CYAN, 0.36, SEA_INK)
				end
				FX.Shake(1.4)
			end
			local calm = smooth(seg(T, OUT, OUT + 0.35))
			local jolt = (1 - shut) * 0.12
			face(p, "Open", calm > 0.3 and "Smirk" or "Open")
			local lean = rad(-16 * (1 - calm))
			p.squash = Vector3.one
			-- the recoil shoves him back, then he drops to the street
			local slide = 1.8 * out(seg(T, 0, OUT))
			p.cf = body(air:Lerp(P, calm) + V(sin(t * 67) * jolt, cos(t * 59) * jolt, slide * (1 - calm)), YAW * (1 - calm), S, 0, lean)
			plant(p, 0.46, 0.6 - 0.35 * calm, 0.2 * (1 - calm), lean)
			g.palmR, g.palmL = calm < 0.35, calm < 0.35
			p.rh, p.lh = THRUST_R:Lerp(GUARD_R, calm), THRUST_L:Lerp(GUARD_L, calm)
			g.bendR, g.bendL = GUARD_BR * calm, GUARD_BL * calm
			settle(seg(T, OUT - 0.1, c.data.Duration - hit), eye2 - V(1.6, 0, 1.6) + V(1, 0.6, 2) * out(seg(T, 0, 0.5)), look2, 57 + 5 * out(seg(T, 0, 0.3)), -6)
		end)
		beam()
	end

'''
cut('	function scenes.BlinkStep(c)','	------------------------------------------------------------------ R:',E)
# R
HANDS='''	-- two hands of shadow that hold against the ball from the other side, on arms that reach back to the boss
	local function shadowHands(c: any): (Vector3?, number?, number?) -> ()
		local m = inked(c, "BossGrip", hex("B07CFF"), hex("1C1030"), 0.12)
		local list: { any } = {}
		for _, side in { -1, 1 } do
			local h: any = { side = side, arm = solid(m, "ball", hex("1C1030")), bits = {} }
			local function add(size: Vector3, at: CFrame) table.insert(h.bits, { p = solid(m, "ball", hex("1C1030")), size = size, at = at }) end
			add(V(5.4, 5.2, 2.2), CFrame.new())
			for i = 1, 4 do add(V(1.5, 5, 1.5), CFrame.new((i - 2.5) * 1.5, 3.6 - abs(i - 2.5) * 0.4, -0.7) * A(-0.35, 0, (2.5 - i) * 0.16)) end
			add(V(1.6, 4, 1.6), CFrame.new(-side * 3.1, 0.6, -0.6) * A(-0.25, 0, side * 0.95))
			table.insert(list, h)
		end
		return function(at: Vector3?, r: number?, k: number?)
			for _, h in list do
				if not at or not r or not k or k < 0.03 then
					h.arm.CFrame = AWAY
					for _, q in h.bits do q.p.CFrame = AWAY end
					continue
				end
				local dir = V(h.side * 0.62, 0.22, -0.75).Unit
				local palm = at + dir * (r + 0.6 + 7 * (1 - k))
				local cf = CFrame.lookAt(palm, at)
				for _, q in h.bits do q.p.Size, q.p.CFrame = q.size * k, cf * CFrame.new(q.at.Position * k) * q.at.Rotation end
				local root = V(BOSS.X + h.side * 5, FLOOR + 13, BOSS.Z)
				h.arm.Size, h.arm.CFrame = V(2.6 * k, 2.6 * k, (root - palm).Magnitude + 2), CFrame.lookAt((root + palm) / 2, palm)
			end
		end
	end
	function scenes.GatheredWishesOrb(c)
'''
sub('	function scenes.GatheredWishesOrb(c)\n',HANDS)
R='''		-- 5. up the road and into the boss. He holds it, for a moment
		local STOP = V(BOSS.X, FLOOR + R, BOSS.Z + 16.5)
		local N = V(BOSS.X, FLOOR, BOSS.Z + 9)
		local blast, grip = dome(c), shadowHands(c)
		local ROLL0, ROLL1, BOOM = 0.12, 0.5, 0.95
		local eye5, look5 = V(G.X * 0.5 + 10, FLOOR + 22, G.Z + 20), V(0, FLOOR + 6, -16)
		local eye6, look6 = V(BOSS.X + 33, FLOOR + 8, BOSS.Z + 8), V(BOSS.X, FLOOR + 12, BOSS.Z + 7.5)
		local touch = STOP + V(0, 0.5, -R)
		local rays = {}
		local flare = inked(c, "WishFlare", BLUE_INK, ICE, 0.5)
		for i = 1, 14 do rays[i] = { draw = ribbon(flare, 4, i % 3 == 0 and WISP or THREAD), a = i / 14 * pi * 2, off = (i * 0.618) % 1 } end
		watch(c, function(_, t)
			local T = t - hit
			local go = seg(T, ROLL0, ROLL1) ^ 1.35
			local at = L:Lerp(STOP, go)
			local push = seg(T, ROLL1, BOOM)
			if T < ROLL1 then
				orb(at, R * 2, A(-1.6 - go * (L - STOP).Magnitude / R * 1.6, 0.4, 0), t, 0.6 * (1 - go))
				local n = floor(go * 7)
				if go > 0 and c.once("roll" .. n) then
					local foot = V(at.X, FLOOR + 0.4, at.Z)
					for x = -1, 1, 2 do FX.Puffs(foot + V(x * 6, 0, 2), 3, 6, 1.9, DUST, 0.45, 2.4) end
					hoop(foot, 6, 16, n % 2 == 0 and ICE or WHITE, 0.3)
					FX.Rubble(foot, 4, 10, ROAD); FX.Shake(1.6); FX.Sound("rock", 0.7 + n * 0.05, 0.8)
				end
			elseif T < BOOM then
				if c.once("meet") then
					clear = clearing(c, -30)
					clear(true)
					cam(eye6, look6, 66, -5) -- before the ball turns its heart to the lens
					CameraRig.Hit(1); FX.Shake(2.6); FX.SpeedLines(BOOM - ROLL1, WHITE)
					FX.Sound("rock", 0.5, 1.6); FX.Sound("charge", 0.7, 1.5); FX.Sound("sub", 0.8, 1.2)
					spark(touch + V(4, 0, 0), 8, WHITE, BLUE_INK)
				end
				-- shoved back a little, squeezed, and then it wins ground again
				local shove = 2.6 * sin(math.min(1, push / 0.62) * pi) - 2.4 * inn(seg(push, 0.62, 1), 2)
				local shake = V(sin(t * 71), sin(t * 83), sin(t * 97)) * (0.12 + 0.3 * push)
				local ball = STOP + V(0, 0, shove) + shake
				local d = R * 2 * (1 - 0.1 * sin(math.min(1, push / 0.75) * pi) + 0.1 * inn(seg(push, 0.75, 1), 2))
				orb(ball, d, A(-1.6 - (L - STOP).Magnitude / R * 1.6 - T * 2.4, 0.4, 0), t, 0)
				grip(ball, d / 2, out(seg(push, 0, 0.18)) * (1 - 0.7 * inn(seg(push, 0.78, 1), 2)))
				touch = ball + V(0, 0.5, -d / 2)
				for i, q in rays do -- what is squeezed out between the two of them
					local u = (T * 5.5 + q.off) % 1
					local dir = V(0.5 * cos(q.a), sin(q.a), 0.55 * sin(i * 2.2)).Unit
					q.draw(function(s: number): Vector3 return touch + dir * (7 + (13 + 5 * push) * s) end, math.max(0, u - 0.45), u, 1.5 * (1 - u * 0.6), 1.3)
				end
				local n = floor(push * 6)
				if c.once("wind" .. n) then
					hoop(CFrame.new(touch) * A(pi / 2, 0, 0), 8, 17 + 2 * n, n % 2 == 0 and WHITE or SKY, 0.28, nil, true)
					hoop(V(BOSS.X, FLOOR + 0.4, touch.Z), 5, 20 + 2 * n, n % 2 == 0 and ICE or CYAN, 0.34)
					for x = -1, 1, 2 do FX.Puffs(V(BOSS.X + x * 9, FLOOR + 0.5, touch.Z), 3, 7, 1.6, DUST, 0.4, 2) end
					FX.Burst(touch, "spark", 14, WHITE, SKY, 60, 1.5, 0.4); FX.Rubble(V(BOSS.X, FLOOR + 0.1, touch.Z + 3), 3, 12, ROAD)
					FX.Shake(1.4 + 1.6 * push); FX.Sound("wind", 0.8 + 0.2 * n, 0.8, 0.2)
				end
			elseif c.once("boom") then
				orb(); grip(); clear(false)
				for _, q in rays do q.draw() end
				CameraRig.Hit(2); FX.ImpactFrame(ICE, 1)
				FX.Sound("energyBlast", 0.6, 1.8); FX.Sound("blastBig", 0.6, 1.9); FX.Sound("sub", 0.5, 1.6); FX.Shake(4); FX.SpeedLines(0.4, WHITE)
				spark(N + V(5, 11, 9), 14, WHITE, BLUE_INK)
				FX.Burst(N + V(0, 6, 4), "spark", 40, WHITE, SKY, 80, 2, 0.7); FX.Puffs(N + V(0, 0.6, 3), 14, 28, 2.4, DUST, 0.7, 3)
				FX.Rubble(N + V(0, 0.1, 4), 7, 13, ROAD)
			end
			-- ring after ring: flat along the street, and standing round the boss
			for i = 1, 5 do
				if T > BOOM + (i - 1) * 0.06 and c.once("blast" .. i) then
					local color = i % 3 == 1 and ICE or i % 3 == 2 and CYAN or WHITE
					hoop(N + V(0, 0.3 + i * 0.14, 0), 6, 46 - i * 5, color, 0.6)
					local core = N + V(0, 11, 0)
					hoop(toLens(core + lensFrom(core) * 21), 3, 25 - i * 2.4, i % 2 == 0 and CYAN or i == 3 and WHITE or DEEPSEA, 0.5, i == 1 and SEA_INK or nil, true)
				end
			end
			blast(T >= BOOM and N or nil, 20, seg(T, BOOM, BOOM + 0.72))
			-- he stays in the throw, then comes home
			local hop = smooth(seg(T, 1.1, 1.6))
'''
cut('		-- 5. up the road and through the boss\n','			p.scale = lerp(S, small, hop)\n',R)
sub('''			settle(seg(T, 0.6, last - hit - 0.03), eye4:Lerp(eye5, low), look4:Lerp(look5, low), lerp(60, 64, low), 3 * (1 - low))
''','''			if T < ROLL1 then
				cam(eye4:Lerp(eye5, low), look4:Lerp(look5, low), lerp(60, 64, low), 3 * (1 - low))
			else -- from the side, where both of them can be seen; it pushes in on the struggle and is blown back by the end of it
				local off = out(seg(T, BOOM, BOOM + 0.3))
				settle(seg(T, BOOM + 0.34, last - hit - 0.03), eye6 + V(-3 * push + 5 * off, 5 * off, 7 * off), look6, lerp(66, 60, push) + 8 * off, lerp(-5, 3, push) * (1 - off))
			end
''')
open(F,'w',encoding='utf-8',newline='\n').write(s)
