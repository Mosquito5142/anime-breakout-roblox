	------------------------------------------------------------------ Q: a home run
	-- The swing in numbers, seen from above for a batter with the ball on her right: degrees, 0 = down the street, minus = her right.
	-- t, yaw = body, hh/hy/hr = where the hands are round the body, head/el = where the staff points, b1/b2 = fold of the chains
	-- (plus = the outer rods trail), low = knees, step = towards the target, lean, kick = front foot off the ground
	type Beat = { number }
	local function between(a: Beat, b: Beat, k: number): Beat
		local o = {}
		for i, x in a do o[i] = lerp(x, b[i], k) end
		return o
	end
	function scenes.ThreeSectionStaff(c)
		local p, S = begin(c)
		local home, hit = c.pos, c.data.HitAt
		local side = home.X > 0 and -1 or 1 -- the ball hangs on the open side of the street; right of the middle she bats left-handed
		local pos = V(clamp(home.X, -HALF + 8, HALF - 8), FLOOR, home.Z)
		c.pos = pos
		local goal = thickest()
		local way = (goal - pos) * V(1, 0, 1)
		local F = CFrame.new(pos) * A(0, clamp(math.atan2(-way.X, -way.Z), -1.15, 1.15), 0)
		local mid = OrbHero.STAND * S
		local show = clearing(c)
		local g, light = gear(c), backlight(c)
		local rim = inked(c, "SlashInk", WHITE) -- black lacquer against the night: a white line round the staff
		for _, q in g.staffParts do q.Parent = rim end
		local w, ball = paints(c), shot(c)
		local whirl = { brush(w, 20), brush(w, 14) }
		local arc, wide = brush(w, 40), brush(w, 34)
		local waves, lines = {}, {}
		for i = 1, 3 do waves[i] = brush(w, 14) end
		for i = 1, 4 do lines[i] = brush(w, 8) end
		local rings, seams = {}, {}
		local wrap = inked(c, "Chips", INK)
		for i = 1, 2 do rings[i], seams[i] = wire(wrap, 22, WHITE), wire(wrap, 18, INK) end
		FX.Mood(SPARK, -0.12, 0.25, -0.2)

		local CON = hit - 0.1 -- steel meets ball; then everything stands still until the server lets the ball go
		local LOAD, GO, END = CON - 0.48, CON - 0.23, CON + 0.15
		local HIGH = 3.2 -- of the strike zone
		local level = (HIGH - (mid - 0.3 * S)) / S -- of the hands at contact, seen from her middle
		local keys: { Beat } = {
			--  t,        yaw,  hh,   hy,    hr,   head,  el,  b1,    b2,    low,  step, lean, kick
			{ 0,          -30,  -70,  -0.2,  1.3,  -95,   -8,  0.9,   1.4,   0,    0,    0,    0 },
			{ 0.34,       -74,  -116, 0.5,   1.34, -212,  66,  0.5,   0.75,  0.75, 0,    -4,   0 },
			{ LOAD,       -78,  -120, 0.55,  1.34, -222,  60,  0.65,  0.9,   0.85, 0.12, -5,   0 },
			{ GO,         -82,  -126, 0.45,  1.34, -226,  42,  0.9,   1.2,   0.8,  -0.35, -4,  1 },
			{ CON,        -20,  -60,  level, 1.35, -90,   0,   0,     0,     1,    -0.95, -6,  0 },
			{ END,        78,   112,  0.6,   1.3,  154,   28,  -0.35, -0.5,  0.6,  -1.1, 3,    0 },
			{ END + 0.14, 56,   102,  0.7,   1.28, 168,   38,  -0.6,  -0.85, 0.45, -1.1, 4,    0 },
		}
		local curve = { 3, 1, 1.4, -2, 2, 2 } -- plus = quick start, minus = quick end
		local function beat(t: number): Beat
			for i = 1, #keys - 1 do
				local a, b = keys[i], keys[i + 1]
				if t < b[1] or i == #keys - 1 then
					local k, e = seg(t, a[1], b[1]), curve[i]
					return between(a, b, e < 0 and inn(k, -e) or out(k, e))
				end
			end
			return keys[1]
		end
		local function flat(deg: number): Vector3
			return V(-sin(rad(deg)) * side, 0, -cos(rad(deg)))
		end
		-- a beat as frames in F's space: body, hands, staff (out along -Z, folding towards +Y)
		local function frames(q: Beat): (CFrame, Vector3, CFrame)
			local bodyCf = CFrame.new(0, mid - 0.3 * S * q[10], q[11] * S) * A(0, rad(q[2]) * side, 0) * A(rad(q[12]), 0, 0)
			local hands = bodyCf.Position + (flat(q[3]) * q[5] + V(0, q[4], 0)) * S
			local dir = flat(q[6]) * cos(rad(q[7])) + V(0, sin(rad(q[7])), 0)
			local trail = flat(q[6] - 90)
			return bodyCf, hands, CFrame.fromMatrix(Vector3.zero, trail:Cross(-dir), trail, -dir)
		end
		local GRIP = 0.3
		-- the end of the last rod, or a point `short` of it: what the strokes are painted along
		local function tipAt(t: number, short: number?): Vector3
			local q = beat(t)
			local _, hands, rot = frames(q)
			local cf = CFrame.new(hands) * rot * CFrame.new(0, 0, -(ROD * (1 - GRIP) + GAP / 2) * S) * A(q[8], 0, 0)
			cf *= CFrame.new(0, 0, -(ROD + GAP) * S) * A(q[9], 0, 0)
			return cf * V(0, 0, -(ROD + GAP / 2 - (short or 0)) * S)
		end
		-- everything on her at one moment; tremble = the shiver of the hit-stop
		local function swing(t: number, tremble: number?)
			local q = beat(t)
			local bodyCf, hands, rot = frames(q)
			local shake = (tremble or 0) * sin(os.clock() * 150)
			p.cf = F * CFrame.new(shake * 0.12, 0, 0) * bodyCf
			brace(p, q[10], rad(q[12]))
			p.rf, p.lf = p.rf * A(0, -0.5 * side, 0), p.lf * A(0, -0.5 * side, 0)
			-- in the stance the feet stand one behind the other along the street, the front one lifts for the stride
			local lift = CFrame.new(-0.12 * side * q[13], 0.5 * q[13], -0.12 * q[13])
			if side > 0 then p.lf = lift * p.lf else p.rf = lift * p.rf end
			local inBody = bodyCf.Rotation:Inverse()
			local held = inBody * rot
			local at = bodyCf:PointToObjectSpace(hands) / S
			p.rh = CFrame.new(at) * held
			p.lh = CFrame.new(at + held * V(0, 0, 0.34)) * held -- both fists on the first rod
			g.stiff, g.grip, g.staffRot = 1e6, GRIP, held
			g.bend1, g.bend2 = q[8] + shake * 0.05, q[9] - shake * 0.08
		end

		-- the ball waits where the last rod comes through
		local BIG = 2
		local _, conHands = frames(beat(CON))
		local AT = F * V(conHands.X + 2.65 * S * side, HIGH, conHands.Z - BIG / 2 - 0.1)
		local fly = (goal + V(0, 1.6, 0) - AT)
		local far = fly.Magnitude
		local L = CFrame.lookAt(AT, AT + fly) -- down the flight
		local function wrapped(at: Vector3?, size: number, turn: number, power: number)
			ball(at, size, turn)
			for i = 1, 2 do
				if not at then rings[i](); seams[i]() continue end
				local cf = CFrame.new(at) * A(turn, 0, 0.4)
				seams[i](function(u) -- a line wound round it from pole to pole
					local e, a = lerp(-1.35, 1.35, u), u * 7 + i * pi
					return cf * (V(sin(e), cos(e) * cos(a), cos(e) * sin(a)) * size * 0.51)
				end, 0.07 * size)
				local r = size * (0.78 + 0.2 * i) * (1 + 0.06 * sin(turn * 2 + i))
				rings[i](power > 0.02 and circle(CFrame.new(at) * A(0, turn * 0.35 * (i == 1 and 1 or -1), 0) * A(i == 1 and 0.5 or -0.95, 0, 0), r) or nil, 0.075 * power)
			end
		end

		-- 1. into the box: the staff whips round behind her back shoulder
		local function spot(x: number, y: number, z: number): Vector3
			return F * V(x * side, y, z)
		end
		local eye1, look1 = spot(7.5, 3, -15), spot(3.3, 4.1, 0)
		run(c, LOAD, function(k, dt, t)
			face(p, "Open", "Smirk")
			swing(t)
			light(spot(-3, 7, 4), 1.2)
			wrapped(AT + V(0, 0.12 * sin(t * 7), 0), BIG * out(seg(t, 0, 0.16), 2), t * 9, 1)
			local dry = seg(t, 0.36, LOAD)
			local from = math.max(0, t - 0.3)
			whirl[1](t > 0.04 and function(u) return F * tipAt(lerp(from, t, u)) end or nil, V(0, 1, 0), 0.9 * (1 - dry), 0, 1, dry)
			whirl[2](t > 0.04 and function(u) return F * tipAt(lerp(from, t, u), 1.3) end or nil, V(0, 1, 0), 0.45 * (1 - dry), 0, 1, dry)
			if c.once("in") then FX.Sound("swing", 1.1, 1); FX.Sound("steel", 1.7, 0.5); FX.Sound("wind", 1.6, 0.4) end
			if t > 0.3 and c.once("plant") then
				FX.Sound("land", 1.1, 0.8); FX.Sound("steel", 1.3, 0.8); FX.Shake(0.5)
				FX.Puffs(pos + V(0, 0.4, 0), 5, 3.5, 0.7, DUST, 0.35, 0.7)
			end
			cam(eye1 + F:VectorToWorldSpace(V(-1 * side, 0, 1.4)) * smooth(k), look1, lerp(50, 45, k), side * lerp(5, 1, k))
		end)

		-- 2. the front foot lifts, the hips go, and the staff comes round level
		local eye2, look2 = spot(3.2, 8.2, -15), spot(3, 2.7, -1)
		local flatUp, backUp = F:VectorToWorldSpace(V(0, 0.55, -0.83)), F:VectorToWorldSpace(V(0, 0.75, 0.66)) -- strokes lean towards the lens
		local function sweep(t: number, short: number?): Path -- where the steel has been since it left her shoulder
			return function(u) return F * tipAt(lerp(GO + 0.05, t, u), short) end
		end
		-- the big one lies outside the staff: from far behind her across the whole picture, down onto the ball ...
		local function great(u: number): Vector3
			return F * (V(0, HIGH + 3.4 * (1 - u) ^ 1.3, -0.95 * S) + flat(lerp(-292, -94, u)) * lerp(5.8, 4, u) * S)
		end
		-- ... and on round her once it has gone
		local function past(u: number): Vector3
			return F * (V(0, HIGH + 2.2 * u, -0.95 * S) + flat(lerp(-94, 120, u)) * lerp(4, 4.6, u) * S)
		end
		run(c, CON, function(k, _, t)
			local go = seg(t, GO, CON)
			face(p, "Open", go > 0 and "Open" or "Smirk")
			swing(t)
			whirl[1](); whirl[2]()
			light(spot(-3, 7, 4), 1.2)
			wrapped(AT + V(0, 0.12 * sin(t * 7) * (1 - k), 0), BIG, t * 9, 1)
			arc(go > 0.25 and sweep(t) or nil, flatUp, 1.5, math.max(0, go - 0.8), 1)
			if c.once("load") then FX.Sound("charge", 1.5, 0.6) end
			if t > GO + 0.06 and c.once("go") then FX.Sound("swing", 0.65, 1.7); FX.Sound("slash", 0.85, 1.1); FX.SpeedLines(hit - t, WHITE) end
			cam(eye2 + F:VectorToWorldSpace(V(0, -0.8, 2)) * smooth(k), look2, lerp(56, 50, k), side * lerp(4, -4, k))
		end)

		-- 3. contact: the picture stands still
		FX.ImpactFrame(SPARK); FX.Shake(1.8)
		FX.Sound("punch", 0.75, 1.6); FX.Sound("steel", 0.8, 1.4); FX.Sound("thump", 1.3, 1)
		local touch = AT - L.LookVector * BIG * 0.5
		spark(touch + V(0, 0.3, 0), 4)
		local cone = A(pi / 2, 0, 0) -- lays a ring square across the flight
		hoop(L * CFrame.new(0, 0, -0.6) * cone, 1, 6, INK, 0.3); hoop(L * CFrame.new(0, 0, -0.7) * cone, 1, 5, WHITE, 0.26)
		hoop(L * CFrame.new(0, 0, -2.6) * cone, 1, 8.5, WHITE, 0.34)
		local chips = scatter(inked(c, "Chips", INK), 24, 0.36, 20, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return touch, L:VectorToWorldSpace(V(cos(a) * 15, sin(a) * 11 + 5, rng:NextNumber(-30, -8)))
		end)
		run(c, hit, function(k, _, t)
			swing(CON, 1 - k)
			local since = t - CON
			wrapped(AT + L.RightVector * sin(t * 170) * 0.14 * (1 - k), BIG * (1 + 0.14 * (1 - k)), CON * 9, 0)
			arc(sweep(CON), flatUp, 1.5, 0.2, 1)
			wide(great, flatUp, 2.6, 0, out(seg(k, 0, 0.5), 2) * 0.94 + 0.06)
			chips(since * 0.35)
			cam(eye2 + F:VectorToWorldSpace(V(0, -0.8, 2)), look2, 50, side * -4)
		end)

		-- 4. gone: over the far shoulder with the staff, and she watches it fly
		FX.Sound("blast", 1, 1.2); FX.Sound("swing", 0.5, 1.2); FX.Shake(2.2)
		show(function(at) return flatFar(at, pos) > 9 and flatFar(at, AT) > 5 end)
		FX.Puffs(V(AT.X, FLOOR + 0.4, AT.Z), 6, 5, 1, DUST, 0.4, 1)
		local eye3, look3 = spot(6.2, 6.6, 14.5), F * V(3 * side, 2.4, -far * 0.42)
		watch(c, function(k, t)
			local T = t - hit
			face(p, "Open", "Smirk")
			swing(CON + T)
			light(p.cf.Position + V(0, 4, 4), 1.2 * (1 - 0.7 * k))
			local go = inn(seg(T, 0, 0.28), 1.35)
			wrapped(go < 1 and L * V(0, 0, -far * go) or nil, BIG * (1.1 + 0.5 * go), CON * 9 - T * 40, 0)
			local dry = seg(T, 0.05, 0.19)
			arc(sweep(math.min(CON + T, END)), backUp, 1.1 * (1 - 0.5 * dry), 0.35 + 0.3 * dry, 1, dry)
			wide(past, backUp, 1.9 * (1 - 0.6 * dry), 0, out(seg(T, 0, 0.09), 2), dry)
			for i, q in lines do -- speed lines behind the ball
				local a = i * pi / 2 + 0.6
				local head = go * far - 1.5 -- they run outside the ball and end behind it, so it stays in the clear
				local tail = math.max(0, head - 15 - i * 2) + seg(T, 0.2, 0.36) * 14
				q(head - tail > 1 and T < 0.36 and function(u: number): Vector3
					return L * V(cos(a) * 2.3, sin(a) * 1.7, -lerp(tail, head, u))
				end or nil, L:VectorToWorldSpace(V(cos(a), sin(a), 0)), 0.55, 0, 1, seg(T, 0.24, 0.36))
			end
			for i, q in waves do -- the cone it drags along: three open rings, wider the further back
				local x = seg(T, 0.02 + (i - 1) * 0.05, 0.3 + (i - 1) * 0.03)
				local d, r = far * (0.12 + 0.24 * (i - 1)) + 5 * x, lerp(2, 6.4 - 0.6 * i, out(x, 2))
				q(x > 0 and x < 1 and function(u: number): Vector3
					return L * CFrame.new(0, 0, -d) * cone * V(cos(u * TAU + i) * r, 0, sin(u * TAU + i) * r)
				end or nil, L.LookVector, 0.4 * (1 - x), 0, 1, seg(x, 0.35, 0.9))
			end
			for i = 1, 3 do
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
	end

