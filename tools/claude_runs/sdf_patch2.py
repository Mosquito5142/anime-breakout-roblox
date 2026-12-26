"""sdf_patch2.py - SkillDeliveryFix r1: strike cleanup, and Q shot 4 / R shot 5 of the PolearmFighter."""
from sdf_patch_lib import patch
patch("src/Shared/HeroPowers.luau",[
('''		HeroPowers.EndStrike(c.ball)
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
''','''		c.ball.strike = nil -- not EndStrike: the copy may have set a hold or a way point for this flight
		HeroPowers.BeginStrike(c.e, c.ball, c.pl, c.sk, c.color)
'''),
('''	ball.strike = nil
	if ball.part then
''','''	ball.strike, ball.strikeVia, ball.strikeHold = nil, nil, nil
	if ball.part then
'''),
('''		local tx, tz = nextTarget(e, ball.x, ball.z)
		do
			aimBallToward(ball, tx, tz, 1.0)
			emit(e, "Power", {
				Kind = "ring", Color = ball.transformColor or Color3.fromHex("DDE3E8"),
				Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z),
				Radius = 3.5,
			})
		end
''','''		local tx, tz = nextTarget(e, ball.x, ball.z)
		aimBallToward(ball, tx, tz, 1.0)
		emit(e, "Power", {
			Kind = "ring", Color = ball.transformColor or Color3.fromHex("DDE3E8"),
			Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z),
			Radius = 3.5,
		})
'''),
])
patch("src/Client/AnimeScenesPolearmFighter.luau",[
('''	local function thickest(): Vector3
		local list, best, at = parkedBlocks(), 0, V(BOSS.X, FLOOR, BOSS.Z)
''','''	local function thickest(from: number): Vector3? -- only what stands further up the street than `from`
		local list, best, at = {}, 0, nil :: Vector3?
		for _, b in parkedBlocks() do
			if b.Position.Z < from - 1.5 then table.insert(list, b) end
		end
'''),
('''		local goal = thickest()
''','''		local target = V(BOSS.X, FLOOR + 6.5, BOSS.Z + 7) -- his chest: where every home run ends
		local cluster = thickest(c.data.BallPosition.Z)
		local goal = cluster or V(BOSS.X, FLOOR, BOSS.Z)
'''),
('''		local fly = (goal + V(0, 1.6, 0) - AT)
''','''		local first = cluster and cluster + V(0, 1.6, 0) or target
		local fly = first - AT
'''),
('''		local eye3, look3 = spot(6.2, 6.6, 14.5), F * V(3 * side, 2.4, -far * 0.42)
''','''		-- through the thickest of the blocks and on into the boss: the legs of the flight, and when each one ends
		local legs: { any } = { { from = AT, cf = L, far = far, t0 = 0, t1 = cluster and 0.2 or 0.32 } }
		if cluster then
			legs[2] = { from = first, cf = CFrame.lookAt(first, target), far = (target - first).Magnitude, t0 = 0.2, t1 = 0.36 }
		end
		local HOME = legs[#legs].t1
		local function orbAt(T: number): Vector3
			for i, q in legs do
				if T < q.t1 or i == #legs then
					local k = seg(T, q.t0, q.t1)
					return q.cf * V(0, 0, -q.far * (i == 1 and inn(k, 1.25) or k))
				end
			end
			return target
		end
		for _, q in legs do
			q.lines = {}
			for i = 1, 4 do q.lines[i] = brush(w, 8) end
		end
		local slam = { brush(w, 18), brush(w, 18) }
		local splinters = scatter(inked(c, "Chips", INK), 22, 0.6, 22, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return target, V(cos(a) * 24, sin(a) * 14 + 8, rng:NextNumber(4, 20))
		end)
		local eye3, look3 = spot(6.2, 6.6, 14.5), F * V(3 * side, 2.4, -far * 0.42)
		-- the lens runs after it, up the middle of the street
		local chase, there = V(lerp(pos.X, BOSS.X, 0.6) + 5 * side, FLOOR + 15, math.min(AT.Z - 6, 4)), V(BOSS.X, FLOOR + 5, BOSS.Z + 6)
'''),
('''			local go = inn(seg(T, 0, 0.28), 1.35)
			wrapped(go < 1 and L * V(0, 0, -far * go) or nil, BIG * (1.1 + 0.5 * go), CON * 9 - T * 40, 0)
''','''			local gone = T >= HOME
			wrapped(not gone and orbAt(T) or nil, BIG * (1.15 + 0.9 * seg(T, 0, HOME)), CON * 9 - T * 40, 0) -- bigger as it gets away, so it stays the same to the eye
'''),
('''			for i, q in lines do -- speed lines behind the ball
				local a = i * pi / 2 + 0.6
				local head = go * far - 1.5 -- they run outside the ball and end behind it, so it stays in the clear
				local tail = math.max(0, head - 15 - i * 2) + seg(T, 0.2, 0.36) * 14
				q(head - tail > 1 and T < 0.36 and function(u: number): Vector3
					return L * V(cos(a) * 2.3, sin(a) * 1.7, -lerp(tail, head, u))
				end or nil, L:VectorToWorldSpace(V(cos(a), sin(a), 0)), 0.55, 0, 1, seg(T, 0.24, 0.36))
			end
''','''			for _, leg in legs do
				local run2 = seg(T, leg.t0, leg.t1)
				local late = seg(T, leg.t1, leg.t1 + 0.16)
				for i, q in leg.lines do -- speed lines behind the ball
					local a = i * pi / 2 + 0.6
					local head = run2 * leg.far - 1.5 -- they run outside the ball and end behind it, so it stays in the clear
					local tail = math.max(0, head - 24 - i * 2) + late * 16
					q(run2 > 0 and head - tail > 1 and late < 1 and function(u: number): Vector3
						return leg.cf * V(cos(a) * 2.5, sin(a) * 1.9, -lerp(tail, head, u))
					end or nil, leg.cf:VectorToWorldSpace(V(cos(a), sin(a), 0)), 0.8, 0, 1, late)
				end
				for i = 1, 3 do
					if run2 > 0.25 * i and c.once(leg.t0 .. "cone" .. i) then hoop(leg.cf * CFrame.new(0, 0, -leg.far * 0.25 * i) * cone, 1, 6.5 + i, i == 2 and SPARK or WHITE, 0.32) end
				end
			end
'''),
('''			for i = 1, 3 do
				if go > 0.25 * i and c.once("cone" .. i) then hoop(L * CFrame.new(0, 0, -far * 0.25 * i) * cone, 1, 6 + i, i == 2 and SPARK or WHITE, 0.3) end
			end
			if go >= 1 and c.once("land") then
				local at = L * V(0, 0, -far)
				FX.Sound("boom", 1.1, 0.9); FX.Shake(1.2); spark(at, 3.5)
				hoop(V(at.X, FLOOR + 0.3, at.Z), 1, 9, WHITE, 0.3)
			end
			chips(0.035 + T)
			settle(seg(T, 0.29, c.data.Duration - hit), eye3, look3, 60, side * 5)
			if T > 0.24 and c.once("clear") then show() end
		end)
		chips(); arc(); wide()
''','''			if cluster and T >= legs[1].t1 and c.once("through") then
				FX.Sound("punch", 1.1, 1); FX.Shake(1.2); spark(first + V(0, 1, 0), 4)
				hoop(V(first.X, FLOOR + 0.3, first.Z), 1, 9, WHITE, 0.3); hoop(V(first.X, FLOOR + 0.2, first.Z), 1, 11, INK, 0.34)
				FX.Puffs(V(first.X, FLOOR + 0.5, first.Z), 6, 6, 1.2, DUST, 0.4, 1.2)
			end
			if gone and c.once("land") then -- square on the boss
				local front = CFrame.new(target) * cone
				CameraRig.Hit(1.2); FX.ImpactFrame(SPARK); FX.Shake(2.4)
				FX.Sound("boom", 0.9, 1.4); FX.Sound("steel", 0.7, 1.2); FX.Sound("blastBig", 1.1, 0.9)
				spark(target + V(0, 0, 1), 8)
				hoop(front, 1, 15, INK, 0.38); hoop(front * CFrame.new(0, 0.3, 0), 1, 13, WHITE, 0.34); hoop(front * CFrame.new(0, 0.6, 0), 1, 8, SPARK, 0.28)
				hoop(V(target.X, FLOOR + 0.3, target.Z), 2, 17, WHITE, 0.4)
				FX.Puffs(V(target.X, FLOOR + 0.6, target.Z), 9, 10, 1.6, DUST, 0.45, 2)
			end
			splinters(gone and T - HOME or nil)
			for i, q in slam do -- two strokes crossed over him
				local fade = seg(T, HOME + 0.08, HOME + 0.24)
				local cf = CFrame.new(target + V(0, 0, 1.5)) * A(0, 0, i == 1 and 0.7 or -0.7)
				q(gone and function(u: number): Vector3 return cf * V(lerp(-9, 9, u), 1.2 * sin(u * pi), 0) end or nil, V(0, 0, 1), 1.8, 0, out(seg(T, HOME, HOME + 0.06), 2), fade)
			end
			chips(0.035 + T)
			local z = smooth(seg(T, 0.05, HOME))
			local from, to = eye3:Lerp(chase, z), look3:Lerp(there, smooth(seg(T, 0, HOME * 0.8)))
			settle(seg(T, HOME + 0.1, c.data.Duration - hit), from, to, lerp(60, 52, z), side * lerp(5, 1, z))
			if T > 0.16 and c.once("clear") then show() end
		end)
		chips(); splinters(); arc(); wide()
'''),
('''		local waves, lines = {}, {}
		for i = 1, 3 do waves[i] = brush(w, 14) end
		for i = 1, 4 do lines[i] = brush(w, 8) end
''','''		local waves = {}
		for i = 1, 3 do waves[i] = brush(w, 14) end
'''),
# ---------------------------------------------------------------- R
('''		local GO, LEG, HOME = 0.14, 0.17, home + V(0, OrbHero.STAND * small, 0)
		local way = { AT, V(-24, FLOOR + 1.9, 7), V(23, FLOOR + 1.9, -3), V(-15, FLOOR + 1.9, 19), HOME }
		local trails: { any } = {}
		for i = 1, #way - 1 do trails[i] = { brush(w, 14), brush(w, 8) } end
''','''		local HOME = home + V(0, OrbHero.STAND * small, 0)
		-- straight up the street into the boss, from flank to flank across him, and home
		local function by(x: number, y: number, z: number): Vector3 return V(BOSS.X + x, FLOOR + y, BOSS.Z + z) end
		local way = { AT, by(0, 6, 6.5), by(12, 8, 3), by(-12, 4, 4), by(0, 7, 6), by(10, 11, 9), HOME }
		local WHEN = { 0.08, 0.27, 0.36, 0.46, 0.55, 0.64, 0.84 } -- T at each of them
		local trails: { any }, marks: { any } = {}, {}
		for i = 1, #way - 1 do trails[i] = { brush(w, 14), brush(w, 8) } end
		for i = 1, 4 do marks[i] = { brush(w, 16), brush(w, 16) } end
		local hitChips: { any } = {}
		for j = 1, 4 do
			hitChips[j] = scatter(chipsIn, 9, 0.6, 22, function(i: number): (Vector3, Vector3)
				local a = i * 2.4 + j
				return way[j + 1], V(cos(a) * 22, sin(a) * 14 + 7, rng:NextNumber(4, 18))
			end)
		end
		-- the lens drops in behind the orb and stays on the boss for the whole beating
		local chase, there = V(BOSS.X + 6, FLOOR + 15, BOSS.Z + 35), by(0, 5.5, 4)
'''),
('''			local n = math.max(0, (T - GO) / LEG)
			local i = math.min(#way - 1, floor(n) + 1)
			local u = clamp(n - (i - 1), 0, 1)
			local at = way[i]:Lerp(way[i + 1], u)
			local done = seg(T, GO + LEG * (#way - 1), 1.04) -- the wheel opens once round her and folds up
''','''			local i = 1
			while i < #way - 1 and T >= WHEN[i + 1] do i += 1 end
			local n = i - 1 + seg(T, WHEN[i], WHEN[i + 1])
			local at = way[i]:Lerp(way[i + 1], n - (i - 1))
			local done = seg(T, WHEN[#way], 1.04) -- the wheel opens once round her and folds up
'''),
('''				local gone = seg(T, GO + LEG * j - 0.02, GO + LEG * j + 0.32)
				local a, b = way[j], way[j + 1]
				local off = (b - a):Cross(V(0, 1, 0)).Unit * 2.7
				q[1](head > 0 and function(v) return a:Lerp(b, v) - V(0, 0.9, 0) end or nil, V(0, 1, 0), 3.4, 0, head, gone)
				q[2](head > 0 and function(v) return a:Lerp(b, lerp(0.1, 0.9, v)) - V(0, 1, 0) + off end or nil, V(0, 1, 0), 0.9, 0, head, gone)
				if n >= j and c.once("bounce" .. j) then
					FX.Sound("steel", 1.1 + j * 0.15, 1.2); FX.Sound(j == #trails and "land" or "slash", 1.2, 1); FX.Shake(1.2)
					spark(b + V(0, 1, 0), 4); hoop(V(b.X, FLOOR + 0.3, b.Z), 1, 7, WHITE, 0.24)
				end
			end
			settle(seg(T, 0.08, 0.6), eye4, look4, 54, -6)
			if T > 0.5 and c.once("clear") then show() end
		end)
		chips(); ring(); orbit(); ball()
''','''				local gone = seg(T, WHEN[j + 1] - 0.02, WHEN[j + 1] + (j == 1 and 0.2 or 0.26))
				local a, b = way[j], way[j + 1]
				local off = (b - a):Cross(V(0, 1, 0)).Unit * 2.7
				local up = j > 1 and j < #trails and V(0, 0.45, 0.9) or V(0, 1, 0) -- round the boss they turn to the lens
				local bow = j > 1 and j < #trails and 5 or 0 -- and bend round the front of him
				q[1](head > 0 and function(v) return a:Lerp(b, v) + V(0, -0.9, bow * sin(v * pi)) end or nil, up, bow > 0 and 2.6 or 3.4, 0, head, gone)
				q[2](head > 0 and function(v) return a:Lerp(b, lerp(0.1, 0.9, v)) + V(0, -1, bow * sin(v * pi)) + off end or nil, up, 0.9, 0, head, gone)
				if n >= j and c.once("bounce" .. j) then
					if j == #trails then
						FX.Sound("steel", 1.9, 1); FX.Sound("land", 1.2, 1); FX.Shake(0.8); hoop(V(b.X, FLOOR + 0.3, b.Z), 1, 7, WHITE, 0.24)
						continue
					end
					local heavy = j == 1 or j == 4 -- square on him; the others are flank cuts
					FX.Sound("steel", 1.05 + j * 0.13, 1.3); FX.Sound(heavy and "cleave" or "slash", heavy and 0.8 or 1.2, 1.2); FX.Shake(heavy and 2.2 or 1.3)
					spark(b + V(0, 0, 1.5), heavy and 8 or 5)
					local front = CFrame.new(b + V(0, 0, 1)) * A(pi / 2, 0, 0)
					hoop(front, 1, heavy and 14 or 8, INK, 0.3); hoop(front * CFrame.new(0, 0.3, 0), 1, heavy and 12.5 or 7, WHITE, 0.26)
					if heavy then
						CameraRig.Hit(1); FX.Sound("blastBig", 1.1, 1); hoop(V(b.X, FLOOR + 0.3, b.Z), 2, 17, WHITE, 0.36)
						FX.Puffs(V(b.X, FLOOR + 0.5, b.Z), 6, 9, 1.4, VAPOR, 0.4, 1.4)
					end
				end
			end
			for j, q in marks do -- what each pass leaves on him
				local s = T - WHEN[j + 1]
				hitChips[j](s)
				for x = 1, 2 do
					local cf = CFrame.new(by(0, 6.5, 7.2)) * A(0, 0, ({ 0.5, -0.25, 0.95, -0.7 })[j] + (x == 1 and 0 or pi / 2 + 0.2))
					local on = s > 0 and (x == 1 or j == 1 or j == 4)
					q[x](on and function(v) return cf * V(lerp(-10, 10, v), 1.6 * sin(v * pi), 0) end or nil, V(0, 0, 1), x == 1 and 2 or 1.5, 0, out(seg(s, 0, 0.05), 2), seg(s, 0.08, 0.26))
				end
			end
			local z = smooth(seg(T, 0.05, 0.27))
			settle(seg(T, 0.64, 1.02), eye4:Lerp(chase, z), look4:Lerp(there, smooth(seg(T, 0.04, 0.22))), lerp(54, 50, z), lerp(-6, 2, z))
			if T > 0.12 and c.once("clear") then show() end
		end)
		chips(); ring(); orbit(); ball()
		for _, q in hitChips do q() end
'''),
])
print("patched 2")
