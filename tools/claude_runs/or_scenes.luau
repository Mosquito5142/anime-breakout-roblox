	------------------------------------------------------------------ Q: off the shoulder, down to the hip, and up through the street
	-- A moon flying from a to b, tipped towards whoever watches from `side`: its edge goes first, its horns and tongues follow
	local function flight(a: Vector3, b: Vector3, side: number, tip: number): (number) -> CFrame
		local way = CFrame.lookAt(a, b).Rotation * A(0, 0, -side * tip)
		return function(u: number): CFrame return CFrame.new(a:Lerp(b, u)) * way end
	end
	function scenes.CrescentMoonWave(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		CameraRig.Cap = SHAKE
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local mods = modsOf(c)
		local big = (mods.WaveWidth or 5) / 5
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		local moon, ink = crescent(c, "ReaperMoon", 32, ReaperFX.Moon), inked(c, "ReaperArc", INK, SKY, 0.75)
		local arc = ribbon(ink, 24, ARC)
		local wakes = { ribbon(ink, 14, WIND), ribbon(ink, 14, WIND) }
		FX.Mood(INDIGO, -0.08, 0.35, 0)

		-- 1. the weight comes down off the shoulder, both hands close on the grip, and the blade begins to burn
		local COIL_UP = 0.66
		local eye1, look1 = pos + mid + V(4.8, -0.7, -10.8), pos + mid + V(0.9, 0.25, 0)
		run(c, COIL_UP, function(k, dt, t)
			local drop = smooth(seg(k, 0.12, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(-3 - 11 * drop)
			p.swords = 1
			p.cf = body(pos, lerp(0.05, -0.55, drop), S, -0.42 * S * drop, lean)
			plant(p, 0.46 + 0.2 * drop, 0.42 * drop, 0.42 * drop, lean)
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(HIP), drop) + V(0.3, 0, -0.1) * sin(drop * pi)
			p.lh = second(p.rh, 0, reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1), V(-0.2, -0.15, 0)
			g.aura, g.squint, g.wind = 1.25 * smooth(seg(k, 0.3, 0.9)), 0.55 * drop + 0.2, 0.3
			g.coil = 1.35 * smooth(seg(k, 0.4, 0.95))
			breeze(c, dt, 0.03 + 0.05 * drop, 0.05 * sin(t * 14))
			light(pos + mid + V(-2.5, 3, 4.5), 2.2)
			if c.once("in") then FX.Sound("steel", 0.7, 1); FX.Sound("charge", 0.8, 1) end
			if drop > 0.75 and c.once("set") then
				FX.Sound("land", 0.8, 0.9); FX.Shake(0.5); FX.Puffs(pos + V(1.5, 0.3, 2.5), 5, 3.5, 0.9, DUST, 0.45, 1)
			end
			if k > 0.4 and every(t, dt, 12) then hoop(pos + V(0, 0.25, 0), 6, 1.5, floor(t * 12) % 2 == 0 and ROYAL or INK, 0.26) end
			if k > 0.88 and c.once("ting") then spark(g.tip, 2.2, FROST); FX.Sound("steel", 1.5, 0.9) end
			cam(eye1 + V(-0.6, 0, 1.7) * smooth(k), look1, lerp(48, 42, k), lerp(-5, -1, k))
		end)

		-- 2. up through it. The lens swings out over the lane, so that the moon crosses the picture edge first
		local from, to = V(pos.X, pos.Y + 3.4, pos.Z - 4), V(BOSS.X, FLOOR + 5, BOSS.Z + 5)
		local CUT0, CUT1, GO = COIL_UP + 0.05, COIL_UP + 0.22, COIL_UP + 0.17
		local side = pos.X > 0 and -1 or 1
		local eye2, look2 = pos + V(side * 7.5, 4.2, 8.5), pos + V(side * -0.4, 3.9, -6)
		local eye3 = V(clamp(pos.X + side * 21, -33, 33), FLOOR + 16, lerp(pos.Z, to.Z, 0.42) + 7)
		local on = flight(from, to, side, 0.72)
		local split = trench(c, V(from.X, FLOOR, from.Z), V(to.X, FLOOR, to.Z), ROYAL)
		local frame: CFrame? = nil
		local eyeNow, lookNow = eye2, look2
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return from:Lerp(to, u) + V((i == 1 and 2.6 or -2.6) + 0.3 * sin(u * 19 + i), i == 1 and -1.6 * side or 1.6 * side, 0) end, tail, head, w, 1.7)
			end
		end
		run(c, hit, function(_, dt, t)
			local s = smooth(seg(t, CUT0, CUT1))
			face(p, "Open", s > 0 and "Open" or "Smirk")
			local lean = rad(lerp(-14, 9, s))
			p.swords = 1
			p.cf = body(pos + V(0, 0, -1.4 * s), lerp(-0.62, 0.55, s), S, lerp(-0.42, 0.16, s) * S, lean)
			plant(p, 0.66, lerp(0.42, -0.35, s), lerp(0.42, 0.02, s), lean)
			p.rh = (s > 0 and slashHold(HIP, UP_L, s) or hold(HIP)):Lerp(hold(THROUGH, V(0, 0.3, 1)), smooth(seg(t, CUT1 + 0.02, CUT1 + 0.24)))
			p.lh = second(p.rh, smooth(seg(t, CUT0 - 0.05, CUT0 + 0.03)), reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.25, -0.2, -0.1) * (1 - s), V(-0.3, -0.15, -0.25)
			g.aura, g.coil, g.squint = 1.25 - 0.6 * seg(t, GO + 0.1, hit), 1.35 * (1 - s), 0.3
			breeze(c, dt, 0.09, -0.12 * (1 - s))
			light(pos + mid + V(-side * 4, 4, -5), 2.4)
			if s > 0 and c.once("cut") then
				frame = CFrame.new(pos + mid) * A(rad(-3), 0, 0)
				FX.Sound("swing", 0.6, 1.4); FX.Sound("slash", 0.8, 1.6); FX.Shake(1); FX.SpeedLines(0.22, PALE)
			end
			if frame then
				local tail = smooth(seg(t, GO, GO + 0.28))
				arc(tipLine(frame, S, HIP, UP_L, 2.6), tail, math.max(s, 0.02), 2.3 * (1 - 0.6 * tail), 1.2)
			end
			local u = seg(t, GO, hit) ^ 1.15
			if t >= GO then
				if c.once("go") then
					clear(false)
					FX.Sound("energyBlast", 0.8, 1.2); FX.Shake(1.2)
					hoop(CFrame.lookAt(from, to) * A(pi / 2, 0, 0), 0.8, 8, SKY, 0.3, INK, true)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 3.2, 0.4, -1.5), 3, 4.5, 1.1, DUST, 0.45, 1.3) end
				end
				local grown = out(seg(u, 0, 0.22))
				moon(on(u), 5.6 * big * lerp(0.6, 1, grown), 3.5 * big * lerp(0.5, 1, grown), 1.25)
				trail(math.max(0, u - 0.34), math.max(0, u - 0.05), 0.42)
				split(u, 1.5 * big)
				if every(t, dt, 22) then -- it carves the road on its way
					local at = from:Lerp(to, u)
					FX.Burst(V(at.X, FLOOR + 0.6, at.Z + 1), "spark", 8, FROST, SKY, 26, 1, 0.35, V(0, -30, 0))
					for x = -1, 1, 2 do FX.Puffs(V(at.X + x * 2.4, FLOOR + 0.5, at.Z + 2), 1, 2.6, 1, DUST, 0.4, 1.8) end
				end
			end
			local e = smooth(seg(t, CUT1, GO + 0.3))
			eyeNow, lookNow = eye2:Lerp(eye3, e), look2:Lerp(from:Lerp(to, math.min(1, 0.1 + u * 0.9)) + V(0, -1, -1), e)
			cam(eyeNow, lookNow, lerp(58, 52, e), side * lerp(-5, 2, e))
		end)

		-- 3. it arrives
		CameraRig.Hit(1.6); FX.ImpactFrame(SKY); FX.Shake(1.3)
		FX.Sound("cleave", 0.85, 1.6); FX.Sound("blast", 0.8, 1.2); FX.Sound("sub", 0.8, 1)
		local star = shockStar(c, "ReaperStar", INK, { INK, SKY, BONE }, 14)
		local under = V(to.X, FLOOR, to.Z)
		shock(under, 14, 0.42)
		FX.Burst(to + V(0, 2, 1), "spark", 15, FROST, ROYAL, 42, 1.3, 0.42); FX.Puffs(under + V(0, 0.5, 0), 8, 9, 1.5, BLUEDUST, 0.45, 1.8)
		local chunks = rubble(c, "ReaperRubble", 10, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return under + V(0, 0.4, 0), V(cos(a) * 12, rng:NextNumber(9, 17), sin(a) * 12)
		end)
		local eye4, look4 = eyeNow, lookNow
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0, 0.14)
			if x < 1 then moon(on(1 + 0.04 * x), (5.6 + 1.6 * x) * big, 3.5 * big * (1 - x), 1.25) else moon() end
			trail(lerp(0.62, 1, seg(T, 0, 0.2)), 1, 0.42 * (1 - seg(T, 0, 0.2)))
			split(1, 1.5 * big * (1 - smooth(seg(T, 0.05, 0.36))))
			arc()
			star(to + V(0, 3, 3), 9, seg(T, 0, 0.34)); chunks(T)
			local calm = smooth(seg(k, 0.12, 0.85))
			if T > 0.04 and T < 0.26 and every(t, 1 / 60, 24) then FX.Burst(g.tip:Lerp(g.root, rng:NextNumber(0, 0.6)), "spark", 3, FROST, ROYAL, 9, 0.7, 0.35) end
			face(p, "Open", "Smirk")
			local lean = rad(9 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.4)):Lerp(home, calm), 0.55 * (1 - calm), S, 0.16 * S * (1 - calm), lean)
			plant(p, lerp(0.66, 0.42, calm), -0.35 * (1 - calm), 0, lean)
			local down = smooth(seg(k, 0.1, 0.55))
			p.swords = k < 0.86 and 1 or 0
			p.rh = (hold(THROUGH, V(0, 0.3, 1)):Lerp(hold(SHOULDER, FLAT), down) + V(0, 0, -0.5) * sin(down * pi)):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(k, 0.84, 1)))
			p.lh = second(p.rh, 1 - smooth(seg(k, 0, 0.3)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1) * down * (1 - seg(k, 0.8, 1)), V(-0.3, -0.15, -0.25) * (1 - down)
			g.aura, g.coil, g.wind = 0.6 * (1 - smooth(seg(k, 0, 0.6))), 0, 0.1
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.14, 0.96), eye4, look4, 52, side * 2)
		end)
		star(); chunks(); split()
	end

	------------------------------------------------------------------ E: he is not where you look
	-- what stays in the air where he stood: his own silhouette, white skin and indigo cloth, frozen mid-stance
	-- cut out of him beforehand and kept out of sight, so the meshes are there when the picture is taken
	local function afterimage(c: any, name: string): (() -> (), (number, Vector3) -> ())
		local m = inked(c, name, SKY, WHITE, 0.88)
		local list: { any } = {}
		for _, d in c.rig.model:GetChildren() do
			if d:IsA("BasePart") and not d.Name:match("^Flame") and not d.Name:match("^Mouth") and not d.Name:match("^Point") then
				local q = d:Clone()
				local pale = d.Name == "Hair" or d.Name == "Cap" or d.Name:match("^Hand") or d.Name:match("^Blade")
				if q:IsA("MeshPart") then q.TextureID = "" end
				q.Color, q.Transparency, q.CastShadow, q.CFrame = pale and WHITE or d.Name:match("^Eyes") and INK or ROYAL, 0, false, AWAY
				cel(q).Parent = m
				table.insert(list, { p = q, from = d, cf = AWAY, late = rng:NextNumber(0, 0.35) })
			end
		end
		local hl = m:FindFirstChildOfClass("Highlight") :: Highlight
		local born = 0
		return function()
			born = os.clock()
			for _, q in list do
				q.p.Size, q.cf = q.from.Size, q.from.Transparency < 1 and q.from.CFrame or AWAY
				q.p.CFrame = q.cf
			end
		end, function(k: number, way: Vector3) -- 0 = crisp, 1 = gone with the wind
			hl.OutlineTransparency, hl.FillTransparency = smooth(seg(k, 0.35, 0.95)), lerp(0.88, 1, k)
			local thin = 0.3 * smooth(seg(os.clock() - born, 0.5, 0.9)) -- solid while the ink is wet (outlines skip glassy parts), then see-through
			for _, q in list do
				local e = inn(seg(k, q.late, 1), 1.6)
				q.p.Transparency = lerp(thin, 1, smooth(seg(k, q.late * 0.6, 0.95)))
				q.p.CFrame = q.cf + way * e
			end
		end
	end
	function scenes.TripleBlinkDash(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 18, 8, 31)
		CameraRig.Cap = SHAKE
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local n = modsOf(c).Blinks or 3 -- the awakened hand takes one more step
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 34)
		clear(true)
		p.bladeR = CFrame.new()
		local side = pos.X > 0 and -1 or 1
		-- a zigzag down the street: out to one side, across to the other, and in at the boss
		local spots: { Vector3 }, head: { number } = { pos }, { 0 }
		for i = 1, n do
			local x = i == n and pos.X * 0.55 or clamp(pos.X + (i % 2 == 1 and -side or side) * 9, -25, 25)
			local z = pos.Z - 27 * i / n
			spots[i + 1] = V(x, ground(x, z), z)
			local d = spots[i + 1] - spots[i]
			head[i + 1] = i == n and 0 or math.atan2(-d.X, -d.Z)
		end
		local beat = (hit - 0.5) / n
		local LAND: { number }, LEAVE: { number } = {}, {}
		for i = 1, n do
			LAND[i] = hit - (n - i) * beat
			LEAVE[i] = LAND[i] - beat * 0.42
		end
		local ink = inked(c, "ReaperWind", ROBE)
		local lines: { any } = {}
		for i = 1, 5 do lines[i] = ribbon(ink, 10, WIND) end
		local shoot: { any }, ghosts: { any } = {}, {}
		for i = 1, n do shoot[i], ghosts[i] = afterimage(c, "ReaperGhost" .. i) end
		local cyan, red = crescent(c, "ReaperCross", 18, ReaperFX.Moon), crescent(c, "ReaperCrossRed", 18, ReaperFX.Eclipse)
		FX.Mood(hex("9FB0D8"), -0.1, 0.25, 0)

		-- how each stop is held: coiled, then cuts from left and right in turn, and the last one up through the middle
		local function stance(i: number, k: number)
			p.swords = 1
			if i <= 1 then
				local lean = rad(-24 * k)
				p.cf = body(spots[1], head[2] * 0.5 * k, S, -0.52 * S * k, lean)
				plant(p, 0.42 + 0.16 * k, 0.72 * k, 0.52 * k, lean)
				p.rh = hold(REST):Lerp(hold(BACK), k)
				p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-0.72, -1.05, -1.05), k) -- fingertips on the asphalt
				g.bendR, g.bendL = V(0.15, 0.1, 0.1) * k, V(-0.2, 0, 0) * k
			else
				local last, left = i == n + 1, i % 2 == 0
				local a: Hold, b: Hold = left and BACK or LEFT, left and LEFT or OUT_R
				if last then a, b = BACK, UP_L end
				local lean = rad(last and -12 or -22)
				p.cf = body(spots[i] + V(0, not last and 0.9 or 0, 0), head[i] + (left and 0.5 or -0.45) * k, S, (last and -0.42 or -0.3) * S, lean)
				plant(p, 0.62, left and 0.6 or -0.6, last and 0.42 or 0.3, lean)
				p.rh, p.lh = slashHold(a, b, k), reach(-1.25, -0.1, 0.45)
				g.bendR, g.bendL = Vector3.zero, V(-0.12, 0, 0.1)
			end
		end

		-- 1. down on his fingertips; the air snaps round his sandals
		local eye1, look1 = pos + mid + V(-4.6, -1.7, -8.6), pos + mid + V(0.2, -0.45, 0)
		local GONE = LEAVE[1]
		run(c, GONE - 0.12, function(k, dt, t)
			local e = out(seg(k, 0, 0.6))
			face(p, "Open", "Smirk")
			stance(1, e)
			g.squint, g.wind, g.aura = 0.3 + 0.4 * e, 0.4, 0.7 * smooth(seg(k, 0.4, 0.9))
			breeze(c, dt, 0.08, 0.05 * sin(t * 17))
			light(pos + mid + V(2.5, 3, 4), 2)
			if c.once("in") then FX.Sound("wind", 1.5, 0.9, 0.4); FX.Sound("charge", 1.5, 0.7) end
			for i = 1, 3 do
				if k > 0.15 + i * 0.2 and c.once("snap" .. i) then
					hoop(pos + V(i == 2 and -0.9 or 0.9, 0.2 + i * 0.12, 0), 4.2, 1, i == 2 and ROYAL or PALE, 0.2, nil, true)
					FX.Sound("tick", 1.1 + i * 0.25, 0.9)
				end
			end
			cam(eye1 + V(0.5, 0.1, 1.2) * k, look1, lerp(50, 44, k), lerp(6, 2, k))
		end)

		-- 2. gone. and there. and there. and there
		local eye2, look2 = V(clamp(pos.X * 0.5 + side * 15, -33, 33), FLOOR + 19, pos.Z + 9), V(pos.X * 0.85, FLOOR + 1, pos.Z - 11)
		local eye3, look3 = eye2 + V(-side * 3, 0.5, -9), look2 + V(0, 0.5, -10)
		local model = c.rig.model
		local function streaks(t: number)
			for i, draw in lines do
				local on = false
				for j = 1, n do
					local a, b = LEAVE[j], LAND[j]
					if t >= a and t < b + 0.12 then
						on = true
						local from, to = spots[j] + mid, spots[j + 1] + mid
						local high = V(0.5 * sin(i * 2.4), (i - 3) * 0.95, 0)
						draw(function(u: number): Vector3 return from:Lerp(to, u) + high end, inn(seg(t, a + 0.05 + i * 0.008, b + 0.12), 1.4), math.max(0.02, out(seg(t, a, b), 1.6)), i == 3 and 1.3 or 0.55, 1.5)
					end
				end
				if not on then draw() end
			end
			-- the X that is left hanging where each cut fell, both moons opening the way he struck
			local j = 0
			for i = 1, n do
				if t >= LAND[i] then j = i end
			end
			local x = j > 0 and seg(t, LAND[j], LAND[j] + (j == n and 0.42 or math.min(0.34, beat))) or 1
			if x >= 1 then cyan(); red() return end
			local last = j == n
			local goal = last and V(BOSS.X, FLOOR + 5, BOSS.Z) or spots[j + 1] + V(0, mid.Y, -10)
			local at = spots[j + 1] + mid + V(0, 0.3, 0)
			local way = CFrame.lookAt(at, V(goal.X, at.Y + (last and 1 or 0), goal.Z)).Rotation
			local go = out(x, 3)
			local size, deep = (last and 10.5 or 8) * (0.6 + 0.4 * go), (last and 5 or 3.8) * (1 - x * x)
			local push = (last and 10 or 6) * go
			cyan((way + at) * A(0, 0, -side * 0.6) * CFrame.new(0, 0, -push), size, deep, 1.2)
			red((way + at) * A(0, 0, side * 0.5) * CFrame.new(0, 0, -push + 0.8), size * 0.94, deep * 0.9, 1.2)
		end
		local function images(t: number)
			for i, ghost in ghosts do
				if t < LEAVE[i] then continue end
				ghost(seg(t, hit + 0.06 + i * 0.03, hit + 0.34 + i * 0.03), V(0, 0.6, 5))
			end
		end
		run(c, hit, function(_, _, t)
			local at = 0
			for j = 1, n do
				if t >= LEAVE[j] and c.once("leave" .. j) then
					shoot[j]()
					local o = spots[j] + mid
					local d = (spots[j + 1] - spots[j]).Unit
					hoop(CFrame.lookAt(o, o + d) * A(pi / 2, 0, 0), 1, 7, PALE, 0.24, ROYAL, true)
					FX.Puffs(spots[j] + V(0, 0.3, 0.5), 5, 4.5, 0.9, DUST, 0.4, 0.9)
					FX.Sound("lunge", 1.5 + j * 0.12, 1.2); FX.Sound("slash", 1.7, 0.6)
				end
				if t >= LAND[j] then at = j end
			end
			local away = at < n and t >= LEAVE[at + 1]
			model.Parent = not away and FX.Folder or nil
			face(p, "Open", at > 0 and "Open" or "Smirk")
			stance(at + 1, at == 0 and 1 or out(seg(t, LAND[at] - 0.02, LAND[at] + 0.09)))
			g.squint, g.wind, g.aura = 0.3, 0.8, 0.8
			if at > 0 and at < n and c.once("land" .. at) then
				CameraRig.Hit(0.4)
				FX.Sound("slash", 1.1 + at * 0.12, 1.5); FX.Shake(0.8); spark(spots[at + 1] + mid + V(0, 0.4, -3), 3, PALE)
				hoop(spots[at + 1] + V(0, 0.25, 0), 1.5, 8, at % 2 == 1 and PALE or ROYAL, 0.28)
				FX.SpeedLines(0.12, PALE)
			end
			if c.once("open") then clear(false) end
			streaks(t); images(t)
			light(p.cf.Position + V(-side * 3, 4, 3), 2)
			local e = smooth(seg(t, GONE, hit))
			cam(eye2:Lerp(eye3, e), look2:Lerp(look3, e), lerp(60, 56, e), side * lerp(-5, 2, e))
		end)

		-- 3. the last one lands
		model.Parent = FX.Folder
		local last = spots[n + 1]
		CameraRig.Hit(1.6); FX.ImpactFrame(PALE); FX.Shake(1.3)
		FX.Sound("cleave", 1.1, 1.6); FX.Sound("slash", 0.9, 1.5); FX.Sound("sub", 1, 0.9)
		hoop(last + V(0, 0.3, 0), 2, 15, PALE, 0.42); hoop(last + V(0, 0.45, 0), 1.5, 11, ROYAL, 0.38); hoop(last + V(0, 0.6, 0), 1, 7, BONE, 0.32)
		FX.Burst(last + mid + V(0, 0, -3), "spark", 14, WHITE, SKY, 40, 1.1, 0.35); FX.Puffs(last + V(0, 0.4, 0), 8, 9, 1.3, DUST, 0.5, 1.4)
		watch(c, function(k, t)
			images(t); streaks(t)
			-- holds the landing, then one last step home while nobody is close enough to see it
			local back = k > 0.72
			if back and c.once("home") then hoop(home + V(0, 0.3, 0), 1, 7, PALE, 0.25) end
			local calm = smooth(seg(k, 0.72, 1))
			face(p, "Open", "Smirk")
			if back then
				p.cf = body(home, 0, S, -0.3 * S * (1 - calm), 0)
				plant(p, 0.42, 0, 0.3 * (1 - calm), 0)
				p.rh, p.lh = hold(REST):Lerp(reach(1.28, -0.3, -0.25), calm), reach(-1.28, -0.3, -0.25)
				p.swords = k < 0.9 and 1 or 0
			else
				stance(n + 1, 1)
			end
			p.squash = Vector3.one
			g.wind, g.squint, g.aura = 0.2, 0.25, 0.8 * (1 - seg(k, 0, 0.5))
			light(p.cf.Position + V(0, 4, 4), 2 * (1 - k))
			settle(seg(k, 0.3, 0.97), eye3, look3, 56, side * 2)
		end)
		cyan(); red()
	end

	------------------------------------------------------------------ R: the mask comes out
	-- red and black haze that rolls past behind him; how = 0..1 how thick
	local function haze(c: any, at: Vector3): (number, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = "ReaperHaze", 1, V(30, 5, 3), CFrame.new(at)
		local list: { ParticleEmitter } = {}
		for i, l in { { hex("8E1426"), hex("3A0712"), 0.12, 10 }, { hex("1A0610"), hex("0A0408"), 0.2, 7 }, { hex("D8263C"), hex("6A0E1C"), 0.3, 6 } } :: { any } do
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(l[1], l[2])
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, l[4] * 0.6), NumberSequenceKeypoint.new(1, l[4] * 1.7) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, l[3]), NumberSequenceKeypoint.new(0.7, l[3] + 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Speed, e.Lifetime, e.SpreadAngle = NumberRange.new(5, 11), NumberRange.new(0.8, 1.5), Vector2.new(14, 14)
			e.EmissionDirection = i == 2 and Enum.NormalId.Top or Enum.NormalId.Right
			e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
			e.LightEmission, e.LightInfluence, e.Brightness, e.Rate, e.Parent = i == 2 and 0 or 0.35, 0, 1.6, 0, q
			list[i] = e
		end
		return function(how: number, speed: number)
			for i, e in list do e.Rate, e.TimeScale = how * (i == 3 and 24 or 38), speed end
		end
	end
	local WIPE_IN: Hold, WIPE_OUT: Hold = { at = V(0.95, 0.42, -0.98), dir = V(-0.6, 0.7, -0.2) }, { at = V(-1.12, 0.02, -0.85), dir = V(-0.9, 0.2, 0.2) }
	local GRIP: Hold = { at = V(1.12, -0.1, -0.95), dir = V(0.06, 1, -0.04) } -- the black blade upright beside his face
	function scenes.BlackMoonEclipseSlash(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 8, 19)
		CameraRig.Cap = SHAKE
		local hit, last = c.data.HitAt, c.data.Duration
		local mods = modsOf(c)
		local big = (mods.EclipseWidth or 9) / 9
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -40)
		clear(true)
		local g = gear(c, true)
		p.bladeR = CFrame.new()
		local mask, _, dropMask = ReaperFX.MakeMask()
		keep(c, { Destroy = dropMask })
		local on, shine = 0, 0
		g.after = function(rig: any) mask(rig, on, shine) end -- it is posed right after he is
		local light = backlight(c, "ReaperRim", hex("FF8A8A"))
		local bolts = storm(c, "ReaperVolt", 6, 10, true)
		local fog = haze(c, pos + V(-6, 3.5, 9))
		fog(1, 1.4)
		local flip = G.X > 0 and -1 or 1
		FX.Mood(hex("B0182C"), -0.3, 0.3, -0.05)

		-- 1. his hand goes across his face, and there is something else on it
		local smear = inked(c, "ReaperSmear", hex("0A0408"), CRIMSON, 0.35)
		local streak = { ribbon(smear, 18, SMEAR), ribbon(smear, 14, SMEAR) }
		local PUT0, PUT1 = 0.44, 0.60
		local eye1, look1 = pos + mid + V(-1.9, -0.35, -10), pos + mid + V(-0.1, 0.35, 0)
		run(c, 1.4, function(k, dt, t)
			local raise, wipe = smooth(seg(k, 0.1, PUT0 - 0.03)), smooth(seg(k, PUT0, PUT1))
			local after = smooth(seg(k, PUT1 + 0.06, PUT1 + 0.26))
			on = smooth(seg(k, PUT0 + 0.07, PUT1 + 0.02))
			shine = 0.9 * seg(k, PUT1 + 0.04, PUT1 + 0.1) * (1 - 0.7 * seg(k, PUT1 + 0.12, PUT1 + 0.32))
			face(p, on < 0.5 and k > 0.16 and "Shut" or "Open", "Smirk")
			local lean = rad(lerp(-2, -9, raise) + 11 * after)
			p.swords = 0
			p.cf = body(pos, 0.12 * raise - 0.2 * wipe + 0.08 * after, S, 0.02 * S * sin(t * 5), lean)
			plant(p, 0.54, 0.08, 0, lean)
			local rh = reach(1.28, -0.35, -0.2):Lerp(hold(WIPE_IN), raise):Lerp(hold(WIPE_OUT), wipe) + V(0, 0, -0.42) * sin(wipe * pi)
			p.rh = rh:Lerp(reach(1.35, -0.5, -0.15), after)
			p.lh = reach(-1.32, -0.5, -0.05)
			g.bendR, g.bendL = V(0.32, -0.3, 0) * raise * (1 - after), V(-0.16, 0, 0.08)
			g.squint = 0.3
			g.coat, g.wind = out(seg(k, 0, 0.35), 2), 0.7 + 0.35 * wipe + 0.12 * sin(t * 6)
			breeze(c, dt, 0.05 + 0.05 * sin(t * 9), 0.15 + 0.1 * sin(t * 12))
			light(pos + mid + V(-3, 3, 4.5), 3 + 3 * wipe)
			if c.once("hush") then FX.Sound("wind", 0.5, 1.2, 1); FX.Sound("void", 0.5, 0.9, 1) end
			if wipe > 0.02 and c.once("wipe") then FX.Sound("swing", 0.7, 1.4); FX.Sound("fireWhoosh", 0.7, 1.2) end
			local tail = smooth(seg(k, PUT0 + 0.06, PUT1 + 0.16))
			for i, draw in streak do -- what his fingers drag across the picture
				if wipe < 0.03 or tail > 0.98 then draw() continue end
				draw(function(u: number): Vector3
					local h = hold(WIPE_IN):Lerp(hold(WIPE_OUT), u).Position + V(0, (i == 1 and 0.28 or -0.3) + 0.1 * sin(u * 9 + i), -0.42 * sin(u * pi) - 0.25)
					return p.cf * (h * S)
				end, tail, math.max(wipe, 0.05), (i == 1 and 1.5 or 0.9) * (1 - 0.5 * tail), 1.4)
			end
			if on > 0.95 and c.once("snap") then
				CameraRig.Hit(0.9); FX.Shake(1.2); FX.Flash(CRIMSON, 0.3, 0.2)
				FX.Sound("iceCrack", 0.7, 1.3); FX.Sound("thunder", 0.6, 1.2); FX.Sound("sub", 0.6, 1.2)
				FX.Burst(p.cf * (V(-0.5, 0.2, -1.2) * S), "spark", 12, ReaperFX.Bone, CRIMSON, 22, 0.9, 0.4)
				shock(pos, 16, 0.5, true)
			end
			local e = smooth(k)
			cam(eye1 + V(1.1, 0.25, 3.3) * e, look1 + V(0, 0.05, 0) * e, lerp(46, 40, e), lerp(-6, 3, e))
		end)
		for _, draw in streak do draw() end

		-- 2. the black blade. Everything round him has all the time in the world
		local flames = inked(c, "ReaperPillar", hex("0A0410"), hex("120C2A"), 0.55)
		local tongues: { any } = {}
		for i = 1, 40 do tongues[i] = { p = solid(flames, "spike", i % 4 == 0 and CRIMSON or i % 4 == 2 and INDIGO or hex("0C0A20")), a = i / 40 * pi * 2, r = i % 2 == 0 and 4.9 or 6.6, s = rng:NextNumber(0.7, 1.15) } end
		local function pillar(power: number, t: number)
			local lens = lensFrom(pos + mid)
			local flat = V(lens.X, 0, lens.Z).Unit
			for i, q in tongues do
				local a = q.a + t * 1.6
				local d = V(cos(a), 0, sin(a))
				local behind = smooth(seg(-d:Dot(flat), -0.2, 0.5)) -- never between him and the lens
				local h = power * q.s * lerp(1, 24, behind) * (0.8 + 0.3 * math.noise(i * 2.3, t * 8))
				if h < 0.15 then q.p.CFrame = AWAY continue end
				q.p.Size = V(math.min(2.6, 0.7 + h * 0.15), h, 0.9)
				q.p.CFrame = CFrame.lookAt(pos + d * q.r, pos + d * (q.r + 1)) * A(0.06, 0, 0.1 * sin(t * 13 + i)) * CFrame.new(0, h * 0.46, 0)
			end
		end
		local stones = inked(c, "ReaperStones", INK)
		local floats: { any } = {}
		for i = 1, 14 do -- bits of road that have forgotten to fall
			local a = lerp(-0.35, pi + 0.35, (i - 0.5) / 14) -- beside and behind him, never before his face
			floats[i] = { p = solid(stones, "box", i % 3 == 0 and INDIGO or ROAD), at = pos + V(cos(a) * (5.4 + i * 5 % 4), 0.3, sin(a) * (4.4 + i * 3 % 4) + 2.5), s = rng:NextNumber(0.25, 0.7), v = rng:NextNumber(2.2, 5.5) }
		end
		local function drift(T: number?)
			for i, q in floats do
				if not T then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s
				q.p.CFrame = CFrame.new(q.at + V(0, q.v * out(T, 2), 0)) * A(T * 0.8 + i, i, T * 0.6)
			end
		end
		local a2 = 0
		run(c, 2.8, function(k, dt, t)
			local slow = (t - 1.4) * 0.38 -- the picture runs at a third of its speed
			local rise, draw = out(seg(k, 0, 0.3), 2), smooth(seg(k, 0.02, 0.5))
			on, shine = 1, 0.2 + 0.15 * sin(t * 4)
			face(p, "Open", "Smirk")
			local lean = rad(lerp(2, -3, draw))
			p.swords = 0
			p.cf = body(pos, lerp(0.04, -0.16, draw), S, 0.02 * S * sin(slow * 9), lean)
			plant(p, 0.6, 0.12, 0, lean)
			p.rh = reach(1.35, -0.5, -0.15):Lerp(hold(OUT_R), smooth(seg(k, 0, 0.18))):Lerp(hold(GRIP, V(1, 0, -0.3)), smooth(seg(k, 0.14, 0.6)))
			p.lh = reach(-1.36, -0.5, 0.05)
			g.bendR, g.bendL = V(0.3, -0.22, 0.05) * draw, V(-0.12, 0, 0.1)
			g.katana, g.cleaver = out(seg(k, 0.04, 0.34)), 0
			g.aura, g.coil, g.squint = 1.2 * smooth(seg(k, 0.2, 0.6)), 1.5 * smooth(seg(k, 0.3, 0.75)), 0.35
			g.wind, g.pace = 0.85 + 0.15 * sin(slow * 8), 0.4
			breeze(c, dt, -0.06, 0.07 * sin(slow * 16))
			pillar(rise * (1 + 0.2 * smooth(k)), slow)
			drift((t - 1.4) / 1.4)
			fog(1, 0.45)
			light(pos + mid + V(3, 3.5, 4.5), 5)
			if c.once("erupt") then
				FX.Sound("void", 0.45, 1.6, 1); FX.Sound("blastBig", 0.55, 1.4); FX.Sound("draw", 0.5, 1.5); FX.Shake(1.3)
				shock(pos, 22, 0.8, true)
			end
			if every(t, dt, 5) then FX.Shake(0.55); hoop(pos + V(0, 0.3, 0), 2, 13, floor(t * 5) % 2 == 0 and CRIMSON or INK, 0.6) end
			for i = 1, 4 do
				local a = (i % 2 == 0 and 0 or pi) + 0.6 * sin(floor(t * 7) * 2.3 + i)
				bolts(i, pos + V(cos(a) * 4, 0.2, abs(sin(a)) * 3 + 2), pos + V(cos(a) * 8.5, 1 + 6 * abs(sin(a * 5 + i)), abs(sin(a)) * 6 + 3), 0.5 * rise, 0.9, t * 0.5)
			end
			if k > 0.62 and c.once("ting") then spark(g.tip, 2.6, CRIMSON); FX.Sound("steel", 0.8, 1.2) end
			local e = smooth(k)
			a2 = lerp(-0.62, 0.16, e)
			local far = lerp(14.5, 11.4, e)
			cam(pos + V(sin(a2) * far, lerp(1.6, 3.2, e), -cos(a2) * far), pos + mid + V(0.9 * e, lerp(1.7, 1.75, e), 0), lerp(56, 47, e), lerp(6, -2, e))
		end)

		-- 3. nothing moves. Then his eyes do
		for i = 1, 6 do bolts(i) end
		run(c, 3.3, function(k, _, t)
			on = 1
			local flare = seg(t, 3.1, 3.14) * (1 - 0.55 * seg(t, 3.16, 3.3))
			shine = 0.1 + 1.1 * flare
			face(p, "Open", "Smirk")
			g.pace, g.aura, g.coil = 0, 0.7, 0
			pillar(1.2, 0.53)
			fog(0.7, 0.03)
			light(pos + mid + V(3, 3.5, 4.5), 3)
			if t > 3.1 and c.once("glint") then
				for i = 1, 2 do spark(p.cf * (V(i == 1 and 0.36 or -0.36, 0.08, -1.25) * S), i == 1 and 1.7 or 2.5, ReaperFX.Gold) end
				FX.Sound("chime", 0.6, 1.2); FX.Sound("steel", 1.5, 1.3); FX.Flash(ReaperFX.Gold, 0.25, 0.16)
			end
			cam(p.cf * (V(-0.25, 0.22, -3.5) * S) + V(0, 0, 0.35 * k), p.cf * (V(0.16, 0.2, 0) * S), 40, -3)
		end)
		pillar(0, 0); drift()

		-- 4. down
		FX.Mood(hex("B0182C"), -0.16, 0.12, 0)
		local a0, b0 = V(G.X, FLOOR, G.Z - 3), V(BOSS.X, FLOOR, BOSS.Z + 4)
		local along = (b0 - a0).Unit
		local across = V(-along.Z, 0, along.X)
		local moon = crescent(c, "ReaperEclipse", 48, ReaperFX.Eclipse)
		local high = V(0, 8.4, 0)
		local fly = flight(a0 + high, b0 + high, flip, 1.02)
		local split, road = trench(c, a0, b0, CRIMSON), slabs(c, a0, b0, 5.5 * big, 34)
		local ink = inked(c, "ReaperArc", hex("0A0410"), CRIMSON, 0.6)
		local arc, wakes = ribbon(ink, 24, ARC_RED), { ribbon(ink, 16, SMEAR), ribbon(ink, 16, SMEAR), ribbon(ink, 16, SMEAR) }
		local star = shockStar(c, "ReaperStar", hex("0A0410"), { hex("0C0A20"), CRIMSON, BONE }, 16)
		local eye4, look4 = G + V(flip * 7, 2.6, -11.5), G + V(0, 4.6, 0) -- from the front, looking up at him
		local eye5 = V(clamp(G.X + flip * 27, -35, 35), FLOOR + 17, lerp(G.Z, b0.Z, 0.45) + 9)
		local eyeNow, lookNow = eye5, look4
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return a0:Lerp(b0, u) + across * ((i - 2) * 3.4 + 0.4 * sin(u * 17 + i)) + V(0, ({ 3.2, 14, 7 })[i], 0) end, tail, head, w, 1.7)
			end
		end
		local swing: CFrame? = nil
		local CUT0, CUT1, GO = 3.42, 3.56, 3.6
		run(c, hit, function(_, dt, t)
			local up = smooth(seg(t, 3.3, CUT0 - 0.02))
			local cut = inn(seg(t, CUT0, CUT1), 1.6)
			local sink = smooth(seg(t, CUT0 + 0.06, CUT1 + 0.1))
			on, shine = 1, 0.5
			face(p, "Open", "Open")
			local lean = rad(lerp(11 * up, -20, cut))
			p.swords = 0
			p.cf = body(pos + V(0, 0, -1.6 * cut), 0, S, lerp(0.12 * up, -0.46, sink) * S, lean)
			plant(p, 0.64, 0.62 * sink, 0.46 * sink, lean)
			p.rh = cut > 0 and slashHold(RAISE, DOWN, cut) or hold(GRIP, V(1, 0, -0.3)):Lerp(hold(RAISE, V(0.4, 0, -1)), up)
			p.lh = second(p.rh, up, reach(-1.36, -0.5, 0.05))
			g.bendR, g.bendL = V(0.32, -0.02, -0.1) * (1 - 0.5 * cut), V(-0.32, -0.02, -0.1) * (1 - 0.5 * cut)
			g.aura, g.coil, g.wind, g.pace = 1.6 - 0.8 * sink, 1.5 * (1 - cut), 0.7, 1
			breeze(c, dt, 0.14, 0.05 * sin(t * 23))
			light(p.cf.Position + V(-flip * 4, 5, 5), 4)
			fog(0.4, 1)
			if cut > 0 and c.once("cut") then
				swing = CFrame.new(p.cf.Position)
				FX.Sound("cleave", 0.6, 1.9); FX.Sound("lunge", 0.5, 1.5)
			end
			if cut >= 0.6 and c.once("ink") then -- one page of black, white and red
				FX.ImpactFrame(hex("FF5A6E"), 1); FX.Shake(1.3); FX.SpeedLines(hit - t + 0.06, hex("FFD6D6"))
			end
			star(p.cf.Position + V(0, 0, 4), 15, cut > 0.55 and seg(t, CUT1 - 0.05, CUT1 + 0.24) or 1)
			if swing then
				local tail = smooth(seg(t, CUT1, CUT1 + 0.26))
				arc(tipLine(swing, S * 1.15, RAISE, DOWN, 2.9), tail, math.max(cut, 0.02), 3.6 * (1 - 0.6 * tail), 1.15)
			end
			local u = seg(t, GO, hit) ^ 1.15
			if t >= GO then
				if c.once("roar") then
					clear(false)
					FX.Sound("blastBig", 0.7, 1.7); FX.Sound("void", 0.5, 1.5, 0.8)
					shock(pos + V(0, 0, -3), 18, 0.42, true)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 4, 0.5, -1), 5, 6, 1.7, BLUEDUST, 0.55, 2) end
				end
				local grown = out(seg(u, 0, 0.25))
				moon(fly(u), 10.5 * big * lerp(0.5, 1, grown), 6.6 * big * lerp(0.4, 1, grown), 1.25)
				trail(math.max(0, u - 0.45), math.max(0, u - 0.06), 0.9)
				split(u, 4.4 * big); road(u, min01(0.4 + u))
				for i = 1, 5 do
					local m = floor(t * 14) + i * 5
					local at = a0:Lerp(b0, clamp(u - 0.03 - 0.25 * ((m * 0.618) % 1), 0, 1))
					local d = (i % 2 == 0 and 1 or -1) * across
					bolts(i, at + d * 2 + V(0, 1 + i, 0), at + d * (7 + 4 * abs(math.noise(m * 1.3))) + V(0, 0.4 + i % 3 * 2, 0), 0.6, 1.3, t)
				end
				if every(t, dt, 18) then
					local at = a0:Lerp(b0, u)
					for s = -1, 1, 2 do FX.Puffs(at + across * s * 6 + V(0, 0.6, 1), 2, 4, 1.3, BLUEDUST, 0.5, 2.4) end
					FX.Burst(at + V(0, 3, 0), "spark", 6, hex("FFE3DC"), CRIMSON, 30, 1.3, 0.35); FX.Shake(1.3)
				end
			end
			-- in front of him for the blow, then out over the lane: the moon crosses the picture edge first
			local e = smooth(seg(t, GO - 0.02, GO + 0.2))
			eyeNow, lookNow = eye4:Lerp(eye5, e), look4:Lerp(a0:Lerp(b0, math.min(1, 0.12 + u * 0.88)) + V(0, 5, 0), e)
			cam(eyeNow, lookNow, lerp(60, 58, e), flip * lerp(-5, 2, e))
		end)

		-- 5. the road lies open from end to end
		CameraRig.Hit(1.9); FX.ImpactFrame(hex("FF5A6E")); FX.Shake(1.3)
		FX.Sound("blastBig", 0.55, 1.9); FX.Sound("cleave", 0.6, 1.7); FX.Sound("sub", 0.5, 1.6); FX.Sound("rock", 0.7, 1.3)
		for i = 1, 3 do shock(a0:Lerp(b0, i * 0.3 + 0.1), 14 + i * 3, 0.45 + i * 0.06, true) end
		FX.Burst(b0 + V(0, 8, 0), "spark", 15, hex("FFE3DC"), CRIMSON, 60, 1.7, 0.5)
		local chunks = rubble(c, "ReaperRubble", 36, function(i: number): (Vector3, Vector3)
			local s = i % 2 == 0 and 1 or -1
			return a0:Lerp(b0, clamp(i / 37 + rng:NextNumber(-0.02, 0.02), 0, 1)) + across * s * 1.5 + V(0, 0.5, 0), across * s * rng:NextNumber(4, 15) + V(0, rng:NextNumber(12, 26), 0) + along * rng:NextNumber(-3, 5)
		end)
		local halves: { any } = {} -- awakened: the moon breaks on the boss, and each half goes its own way, edge first
		if mods.TwinCrescents then
			for i = 1, 2 do halves[i] = crescent(c, "ReaperHalf" .. i, 20, ReaperFX.Eclipse) end
		end
		local eyeHit, lookHit = eyeNow, lookNow
		local eye6, look6 = V(G.X * 0.4 + flip * 6, FLOOR + 33, G.Z + 25), V(0, FLOOR + 2, -6)
		watch(c, function(_, t)
			local T = t - hit
			on, shine = 1, 0.5
			local gone = seg(T, 0, 0.3)
			if gone < 1 then moon(fly(1 + 0.05 * gone), (10.5 + 5 * out(gone)) * big, 6.6 * big * (1 - gone ^ 1.5), 1.25) else moon() end
			for i, half in halves do
				local x = seg(T, 0.12, 0.95)
				if x <= 0 or x >= 1 then half() continue end
				local s = i == 1 and -1 or 1
				local at = b0 + V(s * (3 + 25 * out(x, 1.6)), 4, 3 + 15 * x)
				local way = CFrame.lookAt(Vector3.zero, V(s * 25, 0, 11))
				half((way + at) * A(0, 0, s * 0.5), 5, 3.4 * math.min(1, x * 8) * (1 - x ^ 3), 1.25)
			end
			trail(lerp(0.55, 1, seg(T, 0, 0.35)), 1, 0.9 * (1 - seg(T, 0, 0.35)))
			arc()
			local shut = 1 - smooth(seg(T, 0.75, 1.25))
			split(1, 4.8 * big * shut); road(1, shut)
			star(b0 + V(0, 8, 4), 16, seg(T, 0, 0.46)); chunks(T)
			for i = 1, 6 do
				if T > 0.7 then bolts(i) continue end
				local m = floor(t * 13) + i * 5
				local o = a0:Lerp(b0, (m * 0.618) % 1)
				local d = (i % 2 == 0 and 1 or -1) * across
				bolts(i, o + V(0, 0.4, 0), o + d * (4 + 6 * abs(math.noise(m * 1.7))) + V(0, 1 + i % 3 * 2, 0), 1.1 * (1 - T / 0.72), 1.5, t)
			end
			if T < 0.6 and c.once("ash" .. floor(T * 14)) then
				local at = a0:Lerp(b0, (floor(T * 14) * 0.382 + 0.1) % 1)
				FX.Puffs(at + across * (floor(T * 14) % 2 == 0 and 7 or -7) + V(0, 0.6, 0), 4, 5, 1.7, BLUEDUST, 0.6, 3); FX.Burst(at + V(0, 2, 0), "spark", 5, hex("FFE3DC"), CRIMSON, 16, 1, 0.45, V(0, 8, 0))
				FX.Shake(1.3 * (1 - T))
			end
			fog(0, 1)
			-- the coat burns off on the way back to the ball. The mask does not
			local hop = smooth(seg(T, 0.6, 1.2))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-20 * (1 - hop))
			p.cf = body((pos + V(0, 0, -1.6)):Lerp(home, hop), 0, p.scale, -0.46 * S * (1 - hop) + 2.2 * sin(hop * pi), lean)
			plant(p, lerp(0.64, 0.42, hop), 0.62 * (1 - hop), 0.46 * (1 - hop), lean)
			p.squash = Vector3.one
			g.coat, g.katana = 1 - smooth(seg(T, 0.8, 1.22)), 1 - smooth(seg(T, 0.95, 1.26))
			if T > 0.95 and c.once("fold") then FX.Burst(p.cf.Position, "spark", 12, hex("FFE3DC"), CRIMSON, 18, 0.9, 0.35) end
			p.swords = 0
			p.rh = hold(DOWN):Lerp(hold(LOW_R), smooth(seg(T, 0.5, 0.85))):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(T, 1.15, 1.4)))
			p.lh = second(p.rh, 1 - smooth(seg(T, 0.45, 0.75)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			g.aura, g.coil, g.wind, g.squint = 0.8 * (1 - seg(T, 0.2, 0.8)), 0, lerp(1, 0.15, hop), 0.25
			light(p.cf.Position + V(0, 4, 5), 3 * (1 - seg(T, 0, 0.8)))
			local rise = smooth(seg(T, 0.05, 0.75))
			settle(seg(T, 0.85, last - hit - 0.03), eyeHit:Lerp(eye6, rise), lookHit:Lerp(look6, rise), lerp(58, 62, rise), flip * 2 * (1 - rise))
		end)
		moon(); split(); road(); star(); chunks()
		ReaperFX.Wear(c.rig) -- it stays on his face for a while
	end

	return scenes
end
