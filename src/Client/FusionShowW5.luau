--!strict
-- Cutscenes of the fusions of wave 5: Orb Seekers, Grimoire Knights, Phantom Brawlers. FusionShow hands over its kit
-- and what all fusion scenes share (`stage`, with the paint boxes of waves 2 and 4), and merges what this returns.
-- No Neon in any of them: `painted` turns everything a scene puts on the stage into flat paint, whoever made it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local P = require(script.Parent:WaitForChild("HauntedProps"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local ORIGIN = GameConfig.ARENA_ORIGIN
local FLOOR = ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FRONT = Vector3.new(BOSS.X, FLOOR + 8, BOSS.Z + 8) -- where a body meets the boss
local FIELD = Vector3.new(0, FLOOR, ORIGIN.Z - 10) -- the middle of the block field
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, floor = math.rad, math.sin, math.cos, math.pi, math.floor
local hex = Color3.fromHex
local WHITE, INK, BONE = Color3.new(1, 1, 1), hex("120C1E"), hex("F1EEE6")
local GOLD, HOT, ORANGE, CRIMSON = hex("FFC22E"), hex("FFF0A8"), hex("FF7A28"), hex("E8304A")
local MINT, BREEZE, STEEL = hex("5CE0A8"), hex("CFFBE6"), hex("8E96AA")
local TEAL, VIOLET, NIGHT, LILAC = hex("3FA79F"), hex("7852E0"), hex("2A1A4C"), hex("C9A8FF")
local AWAY = CFrame.new(0, -160, 0)
local rng = FX.Rng

return function(kit: any, stage: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local prop, blaze, face, foot, every = kit.prop, kit.blaze, kit.face, kit.foot, kit.every
	local cam, who, stand, lunge, finish, scatter = stage.cam, stage.who, stage.stand, stage.lunge, stage.finish, stage.scatter
	local painted, box, span, hoop, gash, wave, hold, meet, burst, ribbon =
		stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.wave, stage.hold, stage.meet, stage.burst, stage.ribbon
	local punch = stage.punch
	local scenes: { [string]: (any) -> () } = {}

	local REST_R, REST_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	-- every layer a step nearer to the lens than the one round it: ink rim, colour, hot, white. { width, step }
	local LAYERS = { { 1.14, -0.2 }, { 1, 0 }, { 0.72, 0.2 }, { 0.42, 0.39 } }
	local function eye(at: Vector3): Vector3
		local d = (Workspace.CurrentCamera :: Camera).CFrame.Position - at
		return d.Magnitude > 0.1 and d.Unit or V(0, 0, 1)
	end
	-- a painted ball of power; draw(at, diameter), draw() hides it
	local function sun(c: any, color: Color3, hot: Color3?): (Vector3?, number?) -> ()
		local list = {}
		for i, tone in { INK, color, hot or HOT, WHITE } do
			list[i] = keep(c, FX.Ball(AWAY.Position, 1, tone, 0))
		end
		return function(at: Vector3?, d: number?)
			for i, q in list do
				if not at or not d or d < 0.05 then
					q.CFrame = AWAY
				else
					q.Size, q.CFrame = V(1, 1, 1) * d * LAYERS[i][1], CFrame.new(at + eye(at) * d * LAYERS[i][2])
				end
			end
		end
	end
	-- a painted beam; draw(a, b, width), draw() hides it
	local function ray(c: any, color: Color3, hot: Color3?): (Vector3?, Vector3?, number?) -> ()
		local list = {}
		for i, tone in { INK, color, hot or HOT, WHITE } do
			list[i] = P.Solid(FX.Folder, "tube", tone)
			keep(c, list[i])
		end
		return function(a: Vector3?, b: Vector3?, w: number?)
			for i, q in list do
				if not a or not b or not w or w < 0.05 or (b - a).Magnitude < 0.1 then
					q.CFrame = AWAY
					continue
				end
				local along = (b - a).Unit
				local side = eye((a + b) / 2)
				side -= along * side:Dot(along)
				local step = (side.Magnitude > 0.05 and side.Unit or V(0, 1, 0)) * w * LAYERS[i][2]
				P.Tube(q, a + step, b + step, w * LAYERS[i][1])
			end
		end
	end
	-- fists as large as cars, painted, all of them inside one ink line. fist(group, colour) -> draw(at, to, size), draw() hides it
	local function fistGroup(c: any): Model
		return keep(c, P.Group("GreatFists", nil, 1, INK))
	end
	local function fist(m: Model, color: Color3): (Vector3?, Vector3?, number?) -> ()
		local set: { any } = {}
		local function add(shape: string, tone: Color3, size: Vector3, at: CFrame)
			table.insert(set, { q = P.Solid(m, shape, tone), size = size, at = at })
		end
		local light, dark = color:Lerp(WHITE, 0.35), color:Lerp(INK, 0.35)
		add("box", color, V(2.5, 2.1, 1.7), CFrame.new(0, 0, 0.35))
		add("ball", light, V(2.7, 1.1, 2.1), CFrame.new(0, 0.85, 0.1))
		for i = 1, 4 do -- the fingers, curled, a dark line between them
			local x = (i - 2.5) * 0.66
			add("tube", i % 2 == 0 and color or light, V(1.75, 0.64, 1.05), CFrame.new(x, -0.05, -0.75) * A(0, 0, pi / 2))
			add("ball", light, V(0.62, 0.6, 0.6), CFrame.new(x, 0.75, -0.85))
		end
		add("box", dark, V(2.4, 0.16, 0.2), CFrame.new(0, -0.15, -1.2))
		add("tube", light, V(1.9, 0.72, 0.72), CFrame.new(0.2, -0.85, -0.95) * A(0, 0, 0.18)) -- the thumb across them
		add("tube", BONE, V(0.5, 1.7, 1.7), CFrame.new(0, 0, 1.4) * A(0, pi / 2, 0))
		add("tube", dark, V(0.7, 1.35, 1.35), CFrame.new(0, 0, 1.75) * A(0, pi / 2, 0))
		return function(at: Vector3?, to: Vector3?, size: number?)
			for _, e in set do
				if not at or not to or not size or size < 0.02 then
					e.q.CFrame = AWAY
				else
					e.q.Size = e.size * size
					e.q.CFrame = CFrame.lookAt(at, to + V(0, 0, 0.001)) * CFrame.new(e.at.Position * size) * e.at.Rotation
				end
			end
		end
	end
	local function flecks(c: any, n: number, paint: { Color3 }): { BasePart }
		local list = {}
		for i = 1, n do
			list[i] = box(c, paint[i % #paint + 1])
		end
		return list
	end

	stage.sun, stage.ray, stage.flecks = sun, ray, flecks -- for the wave after this one

	------------------------------------------------------------------ OrangeFighter + RoyalPrince: one asks everybody, the other asks nobody
	scenes.WishBeam = painted(function(c)
		local st = c.pos
		local fighter, prince = who(c, "OrangeFighter"), who(c, "RoyalPrince")
		local op, rp = fighter.pose, prince.pose
		local spotO, spotR = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("E8D090"), -0.2, 0.3)
		meet(c, fighter, spotO, spotR, pi - 0.25, pi + 0.35)
		local wish, motes = sun(c, GOLD), flecks(c, 30, { GOLD, HOT, WHITE })
		local ring = { hoop(c, GOLD), hoop(c, BONE) }
		-- what the whole street gives flies into it
		local function give(at: Vector3, far: number, k: number, t: number)
			for i, q in motes do
				local u = (t * 0.95 + i / 30) % 1
				local a, tilt = i * 2.4 + u * 1.6, sin(i * 1.7) * 0.7
				local s = 0.6 * k * sin(u * pi)
				q.Size = V(s, s, s) + V(0.01, 0.01, 0.01)
				q.CFrame = k > 0.02 and CFrame.new(at + V(cos(a) * cos(tilt), sin(tilt) - 0.25, sin(a) * cos(tilt)) * far * (1 - u) ^ 1.3) * A(t * 5, a, 0) or AWAY
			end
		end
		FX.Sound("charge", 0.7, 1.5)
		local over = spotO + V(0, 10.5, 0)
		run(c, 2, function(k, dt, t) -- both hands up: lend me a little of yours
			stand(fighter)
			stand(prince)
			face(op, k < 0.55 and "Shut" or "Open", k < 0.55 and "Smirk" or "Open")
			face(rp, k < 0.4 and "Shut" or "Open", "Smirk")
			op.cf = body(spotO, pi - 0.15, op.scale, 0, rad(-7))
			local up = out(k * 3)
			op.rh, op.lh = REST_R:Lerp(reach(0.95, 1.5, -0.2, 90), up), REST_L:Lerp(reach(-0.95, 1.5, -0.2, 90), up)
			rp.cf = body(spotR, pi + 0.3, rp.scale) -- arms crossed: he will not be asked
			rp.rh, rp.lh = reach(0.35, -0.25, -1.2, 0, 0, 80), reach(-0.35, -0.42, -1.18, 0, 0, -80)
			wish(over, 6.2 * out(k * 1.2, 2) * (1 + 0.04 * sin(t * 26)))
			give(over, 15, out(k * 3), t)
			for i, draw in ring do
				draw(CFrame.new(over) * A(0.4 * sin(t * 2 + i), 0, 0.5 * (i * 2 - 3)) * A(0, t * 4, 0), (4.4 + i * 0.7) * out(k * 1.2, 2))
			end
			if every(t, dt, 9) then
				FX.Ring(spotO + V(0, 0.4, 0), 8, 1.5, floor(t * 9) % 2 == 0 and GOLD or HOT, 0.4, "FX_Ring")
				FX.Sound("charge", 1 + k * 0.7, 0.4)
				FX.Shake(0.15 + k * 0.3)
			end
			cam(st + V(1.5 - k * 2.5, 2.6, 14.5 - k), st + V(-0.6, 5.4, 0), 60, 4 - k * 5)
		end)
		local spark, palm = sun(c, GOLD), Vector3.zero
		local mid = V(0, FLOOR + 6.5, st.Z - 9)
		FX.SpeedLines(0.7, HOT)
		FX.Sound("jump", 0.9, 1.2)
		run(c, 2.95, function(k, dt, t) -- the wish is thrown; he already has both palms behind it
			local go = smooth(k * 1.15)
			stand(fighter)
			face(op, "Open", "Grin")
			local throw = out(k * 3)
			op.cf = body(spotO - V(1.5 * go, 0, 0), 0.25 * throw + (pi - 0.15) * (1 - throw), op.scale, sin(k * pi) * 1.2, rad(-14 * throw))
			op.rh, op.lh = reach(0.95, 1.5, -0.2, 90):Lerp(reach(0.7, 0.5, -1.5), throw), reach(-0.95, 1.5, -0.2, 90):Lerp(reach(-0.7, 0.5, -1.5), throw)
			wish(over:Lerp(mid, go) + V(0, sin(go * pi) * 3, 0), 6.2 + 1.4 * k)
			give(over:Lerp(mid, go), 10, 1 - k, t)
			for _, draw in ring do
				draw()
			end
			stand(prince)
			face(rp, "Open", k > 0.5 and "Open" or "Smirk")
			rp.cf = body(spotR + V(0, 0, 1), pi + 0.3 - (pi - 0.25) * out(k * 3), rp.scale, 0, rad(8 * k))
			rp.rh, rp.lh = REST_R:Lerp(reach(0.42, 0.05, -1.5, 80), out(k * 2)), REST_L:Lerp(reach(-0.42, 0.05, -1.5, 80), out(k * 2))
			palm = rp.cf * (V(0, 0.05, -1.95) * rp.scale)
			spark(palm, 2.6 * out(k * 1.4) * (1 + 0.12 * sin(t * 60)))
			if every(t, dt, 14) then
				local a = rng:NextNumber(0, 6.28)
				local q = FX.Box(CFrame.new(palm + V(cos(a), sin(a), 0) * 5), V(0.5, 0.5, 0.5), HOT, 0)
				FX.Fade(q, 0.25, { CFrame = CFrame.new(palm), Size = V(0.1, 0.1, 0.1) }, "Quad", "In")
				FX.Shake(0.2 + k * 0.3)
			end
			cam(st + V(12 - k * 2.5, 3 + k, -11 + k * 2), st + V(1, 4.4, -1), 58, 8 - k * 5)
		end)
		local thin, wide = ray(c, GOLD), ray(c, GOLD)
		local bands = { hoop(c, BONE), hoop(c, GOLD), hoop(c, HOT), hoop(c, BONE) }
		FX.ImpactFrame(GOLD)
		FX.Flash(HOT, 0.15, 0.2)
		FX.Sound("energyBlast", 0.6, 2)
		FX.Sound("boom", 0.7, 1.6)
		FX.Shake(1.3)
		run(c, c.data.HitAt, function(k, dt, t) -- a line of gold into it, a river of gold out of it
			local jit = 1 + 0.05 * sin(t * 70)
			local far = inn(seg(k, 0.12, 0.62), 1.4)
			local head = mid:Lerp(FRONT, far)
			rp.cf = body(spotR + V(0, 0, 1 + 0.8 * out(k * 5)), 0.35, rp.scale, 0, rad(12))
			palm = rp.cf * (V(0, 0.05, -1.95) * rp.scale)
			face(op, "Open", "Open")
			op.cf = body(spotO - V(1.5, 0, 0), -0.15, op.scale, math.abs(sin(t * 11)) * 0.5)
			op.rh = reach(1.2, 1.3, -0.5, 60)
			spark(palm, 3.4 * jit)
			thin(palm, mid, 1.9 * jit)
			wish(mid, (7.6 + 2.6 * out(k * 5)) * jit)
			wide(mid, far > 0.01 and head or nil, 7.4 * jit * out(k * 4))
			for i, draw in bands do
				local u = (t * 1.9 + i / 4) % 1
				draw(far > 0.05 and CFrame.lookAt(mid:Lerp(head, u), FRONT) * A(pi / 2, 0, 0) or nil, 5.6 + u * 1.6)
			end
			if far > 0.05 and every(t, dt, 18) then
				local at = mid:Lerp(head, rng:NextNumber(0.2, 1))
				FX.Puffs(V(at.X + rng:NextNumber(-7, 7), FLOOR + 0.6, at.Z), 2, 4, 1.5, hex("F0E0B8"), 0.5, 3)
				FX.Rubble(V(at.X, FLOOR + 0.3, at.Z), 2, 9, hex("4A4660"))
				FX.Shake(0.8)
			end
			if far >= 1 and every(t, dt, 9) then
				burst(FRONT + V(rng:NextNumber(-5, 5), rng:NextNumber(-3, 4), 0), 4.5, GOLD, 0.4)
			end
			cam(V(-13 + k * 4, FLOOR + 11 + k * 2, st.Z + 11 - k * 9), V(1, FLOOR + 5, lerp(4, BOSS.Z + 10, smooth(k))), 64, -5 + k * 8)
		end)
		wish()
		spark()
		thin()
		wide()
		for _, draw in bands do
			draw()
		end
		burst(FRONT, 9, GOLD, 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, GOLD)
		finish(GOLD)
		scatter(c)
	end)

	------------------------------------------------------------------ OrangeFighter + CrimsonMoon: two legends, one star
	scenes.TwinLegend = painted(function(c)
		local st = c.pos
		local fighter, moon = who(c, "OrangeFighter"), who(c, "CrimsonMoon")
		local op, mp = fighter.pose, moon.pose
		local spotO, spotM = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("E0A898"), -0.2, 0.3)
		meet(c, fighter, spotO, spotM, pi - 0.6, pi + 0.6)
		local fires = { blaze(c, ORANGE, HOT, 0), blaze(c, CRIMSON, hex("FFB0A0"), 0) }
		run(c, 1.75, function(k, dt, t) -- back to back; neither has to say anything
			stand(fighter)
			stand(moon)
			face(op, k < 0.4 and "Shut" or "Open", k < 0.7 and "Smirk" or "Open")
			face(mp, k < 0.55 and "Shut" or "Open", "Smirk")
			local close = smooth(k * 1.6)
			local shiver = V(sin(t * 70) * 0.05 * k, 0, 0)
			op.cf = body(spotO:Lerp(st - V(2.7, 0, 0), close) + shiver, pi - 0.55, op.scale, 0, rad(5))
			mp.cf = body(spotM:Lerp(st + V(2.7, 0, 0), close) - shiver, pi + 0.55, mp.scale, 0, rad(5))
			op.rh, op.lh = reach(1.15, -0.75, -0.55), reach(-1.15, -0.75, -0.55)
			mp.rh, mp.lh = reach(1.2, 0.1, -0.6, 60), reach(-1.2, -0.6, -0.4)
			op.fist, mp.fist = 1 + 0.4 * k, 1 + 0.4 * k
			for i, draw in fires do
				local a = i == 1 and op or mp
				draw(V(a.cf.X * 1.25, FLOOR + 0.1, st.Z - 6.5), 2.7 * out(k * 2), 7 * out(k * 1.6) + k * 2, t + i)
			end
			if every(t, dt, 10) then
				local left = floor(t * 10) % 2 == 0
				FX.Ring(st + V(left and -2.7 or 2.7, 0.4, 0), 1, 9, left and ORANGE or CRIMSON, 0.4)
				FX.Rubble(st + V(left and -3 or 3, 0.3, 1), 2, 6, hex("4A4660"))
				FX.Shake(0.25 + k * 0.3)
			end
			cam(st + V(sin(k * 2 - 1) * 5, 2.4, 13.6 - k * 2.4), st + V(0, 4, 0), 56, -5 + k * 9)
		end)
		for _, draw in fires do
			draw(V(0, -160, 0), 0.02, 0.02, 0)
		end
		local stars = { sun(c, ORANGE), sun(c, CRIMSON, hex("FF9A8A")) }
		local tails = { ribbon(c, ORANGE, 16), ribbon(c, CRIMSON, 16) }
		local heart = FIELD + V(0, 11, 0)
		local from = { op.cf.Position, mp.cf.Position }
		local sizes = { op.scale, mp.scale }
		-- where star i is at u 0..1 of the dance
		local function orbit(u: number, i: number): Vector3
			local a = u ^ 1.6 * 5.4 * pi + (i == 1 and pi or 0)
			local r = lerp(15, 2.6, smooth(u))
			local at = heart + V(cos(a) * r, sin(a * 0.5 + i) * 2.4 * (1 - u), sin(a) * r * 0.75)
			return from[i]:Lerp(at, smooth(u * 4))
		end
		FX.SpeedLines(0.6, hex("FFD8C8"))
		FX.Sound("lunge", 0.7, 1.4)
		FX.Sound("charge", 0.6, 1.6)
		FX.Shake(1.2)
		run(c, 3.15, function(k, dt, t) -- two stars, round and round, closer and closer
			for i, a in { fighter, moon } do
				local p = a.pose
				stand(a)
				face(p, "Open", "Open")
				p.scale = lerp(sizes[i], 0.3, out(k * 5))
				local at = orbit(k, i)
				p.cf = CFrame.new(at) * A(t * 9, t * 6, 0)
				stars[i](at, 6 * out(k * 4) * (1 + 0.05 * sin(t * 40 + i)))
				tails[i](function(u)
					return orbit(u, i)
				end, k, math.max(0, k - 0.2), 2.2)
			end
			if every(t, dt, 11) then
				FX.Ring(V(heart.X, FLOOR + 0.5, heart.Z), 16 - k * 10, 3, floor(t * 11) % 2 == 0 and ORANGE or CRIMSON, 0.35, "FX_Ring")
				FX.Sound("wind", 0.9 + k, 0.7, 0.3)
				FX.Shake(0.2 + k * 0.3)
			end
			cam(V(sin(k * 2.2) * 13, FLOOR + 15 - k * 4, st.Z + 9 - k * 6), heart + V(0, -2 + k * 1.5, 0), 62, -7 + k * 14)
		end)
		for i = 1, 2 do
			tails[i]()
			stars[i]()
		end
		local nova = sun(c, hex("FF6B5A"))
		local shocks = { hoop(c, INK, 0, "FX_Shock"), hoop(c, hex("FF6B5A"), 0, "FX_Shock"), hoop(c, GOLD, 0, "FX_Shock"), hoop(c, BONE, 0) }
		local rays = {}
		for i = 1, 18 do
			rays[i] = { ink = box(c, INK), q = box(c, i % 2 == 0 and GOLD or hex("FF6B5A")), a = i / 18 * 2 * pi + rng:NextNumber(-0.12, 0.12), far = rng:NextNumber(0.65, 1) }
		end
		FX.Sound("sub", 0.6, 2)
		run(c, c.data.HitAt, function(k, dt, t) -- one point of light, one breath, and the sky is gone
			op.cf, mp.cf = CFrame.new(heart) * A(t * 8, 0, 0), CFrame.new(heart) * A(0, t * 8, 0)
			local hush, open = seg(k, 0, 0.26), out(seg(k, 0.26, 0.85), 2.4)
			local d = open > 0 and 3 + 25 * open or lerp(8, 2.4, inn(hush, 2))
			nova(heart - V(0, 2 * open, 0), d * (1 + 0.03 * sin(t * 50)))
			if open > 0 and c.once("nova") then
				FX.ImpactFrame(hex("FF6B5A"))
				FX.Flash(HOT, 0.15, 0.2)
				FX.SpeedLines(0.8, HOT)
				FX.Sound("blast", 0.5, 2)
				FX.Sound("boom", 0.45, 2)
				FX.Shake(1.35)
				FX.Rubble(FIELD + V(0, 0.4, 0), 18, 16, hex("4A4660"))
				FX.Puffs(FIELD + V(0, 1, 0), 14, 18, 3, hex("E8D8D0"), 0.9, 4)
			end
			for i, draw in shocks do
				draw(open > 0 and CFrame.new(FIELD + V(0, 0.4 + i * 0.25, 0)) or nil, open * ({ 37, 35.5, 26, 17 })[i])
			end
			for _, r in rays do -- they stand out of the ball like needles
				local way = V(cos(r.a), sin(r.a) * 0.8, 0.12)
				local a, b = heart + way * d * 0.46, heart + way * (d * 0.46 + 17 * r.far * open * (1.15 - open * 0.75))
				span(r.ink, a, open > 0 and b or a, 1.5 * (1 - open) + 0.35, 1.5 * (1 - open) + 0.35)
				span(r.q, a + V(0, 0, 0.8), (open > 0 and b or a) + V(0, 0, 0.8), 0.9 * (1 - open) + 0.2, 0.9 * (1 - open) + 0.2)
			end
			if open > 0.1 and every(t, dt, 13) then
				local a = rng:NextNumber(0, 6.28)
				burst(FIELD + V(cos(a) * 20 * open, 2, sin(a) * 13 * open), 3.6, floor(t * 13) % 2 == 0 and ORANGE or CRIMSON, 0.45)
			end
			cam(V(9 - k * 9, FLOOR + 9 + open * 9, st.Z + 7 + open * 15), heart - V(0, 2 + 3 * open, 0), 58 + 10 * open, 7 - k * 9)
		end)
		nova()
		for _, draw in shocks do
			draw()
		end
		for _, r in rays do
			r.ink.CFrame, r.q.CFrame = AWAY, AWAY
		end
		burst(FRONT, 9, hex("FF6B5A"), 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 30, GOLD)
		finish(hex("FF6B5A"))
		scatter(c)
	end)

	------------------------------------------------------------------ AntiMagicBoy + WindProdigy: a storm, and the sword that goes through it
	scenes.BlackBladeGale = painted(function(c)
		local st = c.pos
		local boy, wind = who(c, "AntiMagicBoy"), who(c, "WindProdigy")
		local bp, wp = boy.pose, wind.pose
		local spotB, spotW = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("A8D8C4"), -0.18, 0.3)
		meet(c, boy, spotB, spotW, pi - 0.35, pi + 0.35)
		local loops = { hoop(c, MINT), hoop(c, BREEZE), hoop(c, BONE) }
		FX.Sound("wind", 0.9, 1.2, 1.1)
		run(c, 1.6, function(k, dt, t) -- eyes shut, one finger up, and the air listens
			stand(boy)
			stand(wind)
			face(wp, k < 0.62 and "Shut" or "Open", "Smirk")
			face(bp, "Open", "Grin")
			wp.cf = body(spotW, pi + 0.25, wp.scale, 0.5 * smooth(k))
			wp.rh, wp.lh = REST_R:Lerp(reach(0.85, 1.05, -0.75, 90), out(k * 2)), reach(-1.1, -0.2, 0.5)
			wp.point = k > 0.2
			bp.swords = 1
			bp.cf = body(spotB, pi - 0.2, bp.scale, 0, rad(-3))
			bp.rh = hold(V(1.35, 0.05, -0.75), V(0.35, 1, 0.25))
			bp.lh = reach(0.75, -0.35, -1.05)
			for i, draw in loops do
				local u = (t * 0.9 + i / 3) % 1
				draw(CFrame.new(spotW + V(0, 0.5 + u * 7, 0)) * A(0.18 * sin(t * 4 + i), t * 7, 0.16), (2.6 + 2.2 * sin(u * pi)) * out(k * 2.5) * math.min(1, (1 - u) * 5))
			end
			if every(t, dt, 9) then
				local a = rng:NextNumber(0, 6.28)
				FX.Puffs(spotW + V(cos(a) * 4, 0.4, sin(a) * 3), 1, 1.5, 0.9, BREEZE, 0.5, 4)
			end
			cam(st + V(2.6 - k * 3.4, 2.8, 13.4 - k * 1.4), st + V(0.4, 3.8, 0), 54, 5 - k * 7)
		end)
		for _, draw in loops do
			draw()
		end
		-- the storm over the field: shells that widen upwards, in two halves so that a sword can part them
		local base = (Kit:WaitForChild("FX_Tornado") :: BasePart).Size
		local shells = {}
		for i = 1, 5 do
			shells[i] = prop(c, "FX_Tornado", i % 2 == 0 and BREEZE or MINT, i == 5 and 0.35 or 0.12)
		end
		local girth = 1 / math.max(base.X, base.Z, 0.01)
		local function storm(k: number, t: number, part: number)
			for i, draw in shells do
				if k < 0.02 then
					draw(AWAY, 0.01)
					continue
				end
				local w, h = (7 + i * 3.4) * k, 5.6 * k
				local side = part * (i % 2 == 0 and 1 or -1)
				draw(CFrame.new(FIELD + V(side * 13 + sin(t * 3 + i) * 0.7, (i - 0.5) * 3.9 * k, 0)) * A(0, -t * (15 - i * 1.6) + i, side * -0.35), V(w * girth, h / math.max(base.Y, 0.01), w * girth))
			end
		end
		local wrecks = {}
		for i = 1, 20 do
			wrecks[i] = { ink = box(c, INK), q = box(c, ({ STEEL, hex("FF9A3C"), hex("4FA8E8"), hex("D83A48") })[i % 4 + 1]), a = i * 2.399, y = 1.5 + (i * 7 % 17), r = 9 + (i * 5 % 9), spin = rng:NextNumber(2, 6) }
		end
		local function whirl(k: number, t: number, fling: number)
			for i, w in wrecks do
				local a = w.a + t * (6.5 - w.y * 0.12)
				local r = lerp(w.r + 12, w.r * 0.62 + w.y * 0.24, k) + fling * (16 + i % 5 * 3)
				local cf = k > 0.02 and CFrame.new(FIELD + V(cos(a) * r, w.y * k + 0.8 + fling * 5, sin(a) * r * 0.75)) * A(t * w.spin, a, t * w.spin * 0.6) or AWAY
				local s = math.max(0.02, out(k * 3) * (1 - fling))
				w.q.Size, w.q.CFrame = V(3.2, 1.5, 1.7) * s, cf
				w.ink.Size, w.ink.CFrame = V(3.6, 1.15, 2.1) * s, cf
			end
		end
		FX.SpeedLines(0.6, BREEZE)
		FX.Sound("wind", 0.55, 2, 1.8)
		run(c, 2.75, function(k, dt, t) -- the finger comes down: everything on the street goes up
			stand(boy)
			stand(wind)
			face(wp, "Open", k > 0.4 and "Open" or "Smirk")
			local down = out(k * 4)
			wp.cf = body(spotW, 0.3, wp.scale, 0.5 + k, rad(-6))
			wp.rh, wp.lh = reach(0.85, 1.05, -0.75, 90):Lerp(reach(0.55, 0.35, -1.5), down), reach(-1.35, 0.35, 0.1)
			wp.point = true
			face(bp, "Open", "Grin")
			bp.swords = 1
			bp.cf = body(spotB, -0.25, bp.scale, 0, rad(6 * k))
			bp.rh, bp.lh = hold(V(1.3, -0.1, 0.45), V(0.4, 0.35, 1)), reach(-1.1, 0.1, -0.7)
			storm(out(k * 1.5, 2), t, 0)
			whirl(out(k * 1.4), t, 0)
			if every(t, dt, 16) then
				local a = rng:NextNumber(0, 6.28)
				FX.Puffs(FIELD + V(cos(a) * 18, 0.6, sin(a) * 13), 2, 4, 1.6, hex("DDE8E0"), 0.6, 5)
				FX.Shake(0.3 + k * 0.3)
			end
			cam(V(-9 + k * 7, FLOOR + 5 + k * 3, st.Z + 12.5 - k * 2), FIELD + V(0, 6.5, 6), 62, -5 + k * 7)
		end)
		-- his own sword, as long as the street is wide; black on a black night, so it gets a pale edge
		local src = Kit:WaitForChild("AntiMagicBoy_Blade") :: BasePart
		local rims = keep(c, P.Group("GreatBlade", hex("4A4660"), 0.45, BREEZE))
		local huge = src:Clone()
		huge.Anchored, huge.CanCollide, huge.CanTouch, huge.CanQuery, huge.CastShadow = true, false, false, false, false
		huge.CFrame, huge.Parent = AWAY, rims
		local centre = src:GetAttribute("C") :: Vector3
		local thinX = src.Size.X < src.Size.Y
		local FULL = 21 / math.max(src.Size.X, src.Size.Y, src.Size.Z)
		-- grip, where the point is, scale
		local function great(at: Vector3?, way: Vector3?, s: number?)
			if not at or not way or not s or s < 0.02 then
				huge.CFrame = AWAY
				return
			end
			local lens = V(0, 0, 1)
			local cf = CFrame.lookAt(at, at + way, thinX and way:Cross(lens) or lens)
			huge.Size, huge.CFrame = src.Size * s * (thinX and V(1, 1.35, 1) or V(1.35, 1, 1)), cf * CFrame.new(centre * s)
		end
		local air = V(9, FLOOR + 15, FIELD.Z + 14)
		local start = bp.cf.Position
		local cut, flying = gash(c, MINT), gash(c, MINT)
		FX.Sound("jump", 0.8, 1.4)
		FX.Sound("draw", 0.6, 1.6)
		run(c, c.data.HitAt, function(k, dt, t) -- up over it, and straight down through the middle
			local rise, chop = out(seg(k, 0, 0.34), 2), inn(seg(k, 0.42, 0.58), 2)
			stand(boy)
			face(bp, "Open", "Open")
			local at = start:Lerp(air, rise) - V(5 * chop, 7 * chop, 4 * chop)
			local lean = lerp(0.35, -0.75, chop)
			bp.cf = CFrame.new(at) * A(lean, 0, 0)
			bp.rh, bp.lh = reach(0.35, 1.15, -0.65):Lerp(reach(0.3, 0.05, -1.5), chop), reach(-0.35, 1.05, -0.6):Lerp(reach(-0.3, -0.05, -1.45), chop)
			bp.rf, bp.lf = foot(0.5, -1.3, 0.45, -30), foot(-0.5, -1.15, 0.75, -50)
			local grip = bp.cf * (bp.rh.Position * bp.scale)
			-- up and to the right first, then through the storm to the ground on the left
			local turn = lerp(rad(38), rad(-122), chop)
			great(grip, V(sin(turn), cos(turn), -0.18).Unit, FULL * out(seg(k, 0.06, 0.32)) * (1 - inn(seg(k, 0.82, 0.95))))
			stand(wind)
			face(wp, "Open", "Grin")
			wp.cf = body(spotW, 0.3, wp.scale, 1.5 + 0.3 * sin(t * 5))
			wp.rh, wp.lh = reach(1.3, 0.8, -0.5, 60), reach(-1.3, 0.8, -0.5, 60)
			local after = seg(k, 0.56, 0.92)
			storm(1 - inn(after, 2), t, out(after, 2))
			whirl(1, t, out(after, 2))
			if chop > 0.1 then
				local w = 2.6 * (1 - seg(k, 0.62, 0.85))
				cut(V(17, FLOOR + 25, FIELD.Z + 7), V(17, FLOOR + 25, FIELD.Z + 7):Lerp(V(-17, FLOOR + 0.5, FIELD.Z + 7), chop), w)
			end
			if chop >= 1 and c.once("cut") then
				FX.ImpactFrame(MINT)
				FX.Sound("cleave", 0.6, 2)
				FX.Sound("boom", 0.6, 1.7)
				FX.Shake(1.3)
				FX.SpeedLines(0.6, BREEZE)
				FX.Rubble(FIELD + V(0, 0.4, 4), 14, 13, hex("4A4660"))
				wave(FIELD, 30, MINT)
				FX.Puffs(FIELD + V(0, 1, 4), 10, 9, 2.6, hex("DDE8E0"), 0.8, 5)
			end
			local go = inn(seg(k, 0.6, 1), 1.3) -- what is left of the cut runs on to the boss
			local z = lerp(FIELD.Z, FRONT.Z, go)
			flying(go > 0 and V(-8, FLOOR + 1, z) or nil, V(8, FLOOR + 14, z), 2.2)
			cam(V(-11 + 7 * rise + k * 2, FLOOR + 7 + 5 * rise - 2 * chop, st.Z + 15 - k * 4), V(0, FLOOR + 6 + 7 * rise * (1 - chop), lerp(FIELD.Z + 6, BOSS.Z + 8, smooth(seg(k, 0.55, 1)))), 64, -7 + k * 10)
		end)
		great()
		storm(0, 0, 0)
		whirl(0, 0, 0)
		cut()
		flying()
		burst(FRONT, 8, MINT, 0.6)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, MINT)
		finish(MINT)
		scatter(c)
	end)

	------------------------------------------------------------------ StarDelinquent + GoldenNightLord: a fight that takes no time at all
	scenes.StoppedBarrage = painted(function(c)
		local st = c.pos
		local star, lord = who(c, "StarDelinquent"), who(c, "GoldenNightLord")
		local sp, lp = star.pose, lord.pose
		local spotS, spotL = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("D8C890"), -0.15, 0.3)
		meet(c, star, spotS, spotL, pi - 0.3, pi + 0.3)
		local clock = P.Clock(keep(c, P.Group("GreatClock")), TEAL, GOLD)
		local dial = CFrame.new(st + V(0, 8.2, -7)) * A(pi / 2, 0, 0)
		local dust = {}
		for i, q in flecks(c, 26, { WHITE, TEAL, GOLD }) do
			local s = rng:NextNumber(0.25, 0.55)
			q.Size = V(s, s, 0.1)
			dust[i] = { q = q, at = V(rng:NextNumber(-20, 20), FLOOR + rng:NextNumber(1, 13), rng:NextNumber(-24, st.Z + 4)), v = rng:NextNumber(3, 7), turn = rng:NextNumber(0, 6) }
		end
		local held = 0
		local function drift(t: number) -- it falls, until it does not
			for i, d in dust do
				d.q.CFrame = CFrame.new(d.at - V(0, (t * d.v) % 5, 0)) * A(t * 3 + i, d.turn, 0)
			end
		end
		run(c, 1.65, function(k, dt, t) -- he lifts one hand. The hand of the clock has no choice
			stand(star)
			stand(lord)
			face(lp, k < 0.35 and "Shut" or "Open", "Grin")
			face(sp, "Open", "Smirk")
			lp.cf = body(spotL, pi + 0.2, lp.scale, 0, rad(-7 * smooth(k)))
			lp.rh, lp.lh = REST_R:Lerp(reach(1.45, 1.0, -0.55, 70), out(k * 2)), reach(-1.3, 0.15, -0.35)
			sp.cf = body(spotS, pi - 0.2, sp.scale)
			sp.rh, sp.lh = reach(1.1, -0.85, 0.15), reach(-0.3, 0.95, -0.95) -- one hand in the pocket, one at the cap
			local stop = seg(k, 0, 0.66)
			clock(dial, 8.6 * out(k * 2.6), 6.1 * out(stop, 2) * pi)
			if stop < 1 then
				held = t
				if every(t, dt, 12) then
					FX.Sound("tick", 1.6 - stop * 0.8, 1)
				end
			elseif c.once("stop") then
				FX.ImpactFrame(TEAL)
				FX.Sound("tick", 0.4, 2.4)
				FX.Sound("sub", 0.5, 1.8)
				FX.Ring(CFrame.new(st + V(0, 6, -4)) * A(pi / 2, 0, 0), 1, 30, GOLD, 0.5)
				FX.Mood(hex("9AB4B8"), -0.1, 0.12, -0.75)
				FX.Shake(1.1)
			end
			drift(held)
			cam(st + V(-1.6 + k * 2, 2.7, 14.6 - k * 1.8), st + V(0, 5, 0), 58, -4 + k * 5)
		end)
		clock()
		-- fists that hang in the air where they were thrown, each a stride away from what it will hit
		local marks = {
			{ V(-5.5, 4, 3), V(-5, 2, -4) }, { V(6, 5, 1), V(5, 2, -7) }, { V(-9, 5, -8), V(-6, 2, -15) }, { V(9, 6, -10), V(6, 2.5, -16) }, { V(0, 7, -3), V(0, 2, -9) },
			{ V(-8, 9, BOSS.Z + 13), BOSS - V(0, FLOOR, 0) }, { V(8, 11, BOSS.Z + 13), BOSS - V(0, FLOOR, 0) }, { V(-3, 14, BOSS.Z + 13), BOSS - V(0, FLOOR - 3, 0) }, { V(4, 5, BOSS.Z + 14), BOSS - V(0, FLOOR + 3, 0) }, { V(-11, 4, BOSS.Z + 14), BOSS - V(0, FLOOR + 2, 0) },
		}
		local fists, fistsIn = {}, fistGroup(c)
		for i, m in marks do
			fists[i] = { draw = fist(fistsIn, i % 2 == 0 and GOLD or TEAL), at = V(m[1].X, FLOOR + m[1].Y, m[1].Z), to = V(m[2].X, FLOOR + m[2].Y, m[2].Z), size = i > 5 and 1.7 or 1.25 }
		end
		local BEATS = #marks / 2
		run(c, 3.05, function(k, dt, t) -- jump cuts: here, there, everywhere, and not a second has gone by
			local u = k * BEATS
			local beat = math.min(BEATS, floor(u) + 1)
			local e = out(math.min(1, (u - beat + 1) * 2.6))
			for side, a in { star, lord } do
				local f = fists[(beat - 1) * 2 + side]
				local p = a.pose
				local dir = (f.to - f.at).Unit
				stand(a)
				lunge(a, f.at - dir * (6.4 - 1.5 * e) + V(0, 0.4, 0), f.to)
				p.fist, p.fire = 1.2, 0
			end
			for i, f in fists do
				local mine = math.ceil(i / 2)
				local s = mine < beat and 1 or mine == beat and e or 0
				f.draw(f.at - (f.to - f.at).Unit * 2.5 * (1 - s), f.to, f.size * s)
			end
			if c.once("beat" .. beat) then
				for i = beat * 2 - 1, beat * 2 do
					local f = fists[i]
					FX.Star(CFrame.new(f.at + V(0, 0, 2.4)), 4.5, i % 2 == 0 and GOLD or WHITE, 0.25)
				end
				FX.Sound("punch", 1.3 + beat * 0.08, 0.9)
				FX.Sound("tick", 1.2, 0.8)
				FX.Shake(0.5)
			end
			drift(held)
			local a, b = fists[beat * 2 - 1], fists[beat * 2]
			local mid = (a.at + b.at) / 2
			local side = beat % 2 == 0 and 1 or -1
			local back = beat > 2 and 18 or 21
			cam(mid + V(side * (9 - e * 1.5), 5 + beat * 0.5, back - e), mid - V(0, 0.8, 4), 62, side * (6 - e * 2))
		end)
		run(c, 3.45, function(k) -- they are back. One of them looks for his cap
			for i, a in { star, lord } do
				stand(a)
				a.pose.cf = body(i == 1 and spotS or spotL, i == 1 and pi - 0.25 or pi + 0.25, a.pose.scale)
			end
			face(sp, "Shut", "Smirk")
			face(lp, "Open", "Grin")
			sp.rh, sp.lh = reach(1.1, -0.85, 0.15), reach(-0.3, 0.95, -0.95)
			lp.rh, lp.lh = reach(1.45, 1.0, -0.55, 70), reach(-1.3, 0.15, -0.35)
			drift(held)
			clock(dial, 8.6, 6.1 * pi + (k > 0.6 and 0.12 or 0))
			cam(st + V(0.6 - k, 3.4, 14.6), st + V(0, 5, -2), 60, 2 - k * 2)
		end)
		FX.Mood(hex("FFE0A0"), 0, 0.1)
		FX.ImpactFrame(GOLD)
		FX.Sound("tick", 0.7, 2.2)
		FX.Sound("boom", 0.6, 1.6)
		run(c, c.data.HitAt, function(k, _, t) -- and now it all happens at once
			for i, f in fists do
				local due = 0.05 + (i - 1) * 0.055
				local go = inn(seg(k, due, due + 0.16), 2)
				f.draw(go < 1 and f.at:Lerp(f.to, go) or nil, f.to, f.size)
				if go >= 1 and c.once("hit" .. i) then
					burst(i > 5 and f.to + V(0, 0, 6) or f.to, i > 5 and 5 or 4.4, i % 2 == 0 and GOLD or TEAL, 0.5)
					FX.Sound("punch", 0.7 + i * 0.04, 1.2)
				end
			end
			face(sp, k > 0.5 and "Open" or "Shut", "Smirk")
			lp.rh = reach(1.45, 1.0, -0.55, 70):Lerp(REST_R, out(k * 4))
			for i, d in dust do
				d.q.CFrame = CFrame.new(d.at + V(d.at.X * k * 0.8, k * 8 - (held * d.v) % 5, k * 18)) * A(t * 9 + i, d.turn, 0)
			end
			clock(k < 0.5 and dial or nil, 8.6 + k * 9, 6.1 * pi + k * k * 60)
			cam(st + V(-0.4 + k * 1.4, 3.4 + k * 3.5, 14.6 + k * 2), st + V(0, 5 + k, -4), 60 + k * 5, k * 3)
		end)
		clock()
		for _, f in fists do
			f.draw()
		end
		for _, d in dust do
			d.q.CFrame = AWAY
		end
		burst(FRONT, 9, TEAL, 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, GOLD)
		finish(TEAL)
		scatter(c)
	end)

	------------------------------------------------------------------ StarDelinquent + ShadowSovereign: he brought friends
	scenes.ShadowLegion = painted(function(c)
		local st = c.pos
		local star, king = who(c, "StarDelinquent"), who(c, "ShadowSovereign")
		local sp, kp = star.pose, king.pose
		local spotS, spotK = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("A890D8"), -0.25, 0.3)
		meet(c, star, spotS, spotK, pi - 0.3, pi + 0.3)
		local army = {}
		for i = 1, 9 do
			local row = i <= 5 and 1 or 2
			local x = row == 1 and (i - 3) * 5.8 or (i - 7.5) * 6.4
			army[i] = { draw = P.Soldier(keep(c, P.Group("ShadowSoldier", nil, 1, VIOLET))), x = x, z = row == 1 and -6.5 or -12, beat = rng:NextNumber(0, 3), from = CFrame.identity }
		end
		local pool, edge = keep(c, FX.Mesh("FX_Ring", AWAY, 1, VIOLET, 0)), P.Solid(FX.Folder, "tube", hex("241640"))
		keep(c, edge)
		local ringSize = pool.Size
		local smoke = { blaze(c, VIOLET, LILAC, 0), blaze(c, NIGHT, VIOLET, 0) }
		FX.Sound("sub", 0.8, 1.6)
		run(c, 2, function(k, dt, t) -- "Rise."
			stand(star)
			stand(king)
			face(kp, k < 0.3 and "Shut" or "Open", k > 0.45 and k < 0.75 and "Open" or "Smirk")
			face(sp, "Open", k > 0.6 and "Grin" or "Smirk")
			local up = out(seg(k, 0.25, 0.6))
			kp.cf = body(spotK, pi + 0.22, kp.scale)
			kp.rh, kp.lh = reach(1.15, -0.6, -0.85):Lerp(reach(1.35, 0.75, -0.85, 70), up), REST_L
			sp.cf = body(spotS, pi - 0.22, sp.scale)
			sp.rh, sp.lh = reach(0.32, -0.3, -1.25, 0, 60), reach(-0.32, -0.3, -1.25, 0, -60) -- cracks his knuckles
			local wide = 19 * out(k * 2)
			edge.Size, edge.CFrame = V(0.1, wide * 1.9, wide * 1.9), CFrame.new(st + V(0, 0.12, -8)) * A(0, 0, pi / 2)
			pool.Size, pool.CFrame = ringSize * V(wide, 3, wide), CFrame.new(st + V(0, 0.3, -8)) * A(0, t, 0)
			for i, s in army do
				local e = out(seg(k, 0.3 + (i - 1) * 0.045, 0.62 + (i - 1) * 0.045), 2)
				s.from = CFrame.new(st + V(s.x, -11 * (1 - e), s.z)) * A(0, pi - s.x * 0.015, 0)
				s.draw(e > 0 and s.from or nil, 1.6, t + s.beat, 0) -- they tower over the two of them
				if e > 0 and c.once("rise" .. i) then
					FX.Puffs(st + V(s.x, 0.6, s.z), 4, 3, 1.5, NIGHT, 0.6, 4)
					FX.Sound("rock", 0.8 + i * 0.04, 0.6)
					FX.Shake(0.35)
				end
			end
			smoke[1](spotK + V(0.6, 0, -4.4), 1.9 * up, 5.5 * up, t)
			smoke[2](spotK + V(0.6, 0, -5), 2.4 * up, 7 * up, t + 2)
			cam(st + V(1.8 - k * 3, 2.2 + k * 1.2, 13 + k * 1.6), st + V(0, 4 + k * 1.4, -2), 62, 4 - k * 5)
		end)
		for _, draw in smoke do
			draw(V(0, -160, 0), 0.02, 0.02, 0)
		end
		edge.CFrame, pool.CFrame = AWAY, AWAY
		FX.SpeedLines(0.9, LILAC)
		FX.Sound("lunge", 0.7, 1.5)
		FX.Shake(1)
		run(c, 3, function(k, dt, t) -- a street full of black armour, and one boy in front of it with his fist up
			local z = lerp(st.Z - 3, FIELD.Z + 1, smooth(k))
			stand(star)
			face(sp, "Open", "Open")
			sp.cf = body(V(-1, FLOOR, z - 5), 0.15, sp.scale, math.abs(sin(t * 15)) * 0.9, rad(-16))
			sp.rh, sp.lh = reach(1.15, 1.05, -0.5, 60), reach(-1.05, -0.3, 0.6 * sin(t * 15))
			sp.rf, sp.lf = foot(0.42, -1.35, sin(t * 15) * 0.9), foot(-0.42, -1.35, -sin(t * 15) * 0.9)
			sp.fist = 1.35
			stand(king)
			face(kp, "Open", "Smirk")
			kp.cf = body(spotK + V(3, 0, 1), 0.2, kp.scale)
			kp.rh = reach(0.8, 0.45, -1.4)
			for i, s in army do
				local turn = out(k * 5)
				local at = V(s.x * 0.95, FLOOR, z + s.z * 0.55 + 6.5 + sin(s.beat * 3) * 0.8)
				s.draw(CFrame.new(at) * A(0, lerp(pi, 0, turn), 0), lerp(1.6, 1.2, turn), t + s.beat, turn)
				if every(t + i * 0.05, dt, 7) then
					FX.Puffs(at + V(0, 0.5, 1.5), 1, 1.5, 1.1, NIGHT, 0.45, 2)
				end
			end
			if every(t, dt, 9) then
				FX.Sound("land", 0.9 + rng:NextNumber(0, 0.3), 0.6)
				FX.Shake(0.4)
			end
			cam(V(-13 + k * 4, FLOOR + 3 + k * 3, z - 16), V(0.5, FLOOR + 3.6, z), 60, -8 + k * 6)
		end)
		local big = fist(fistGroup(c), hex("8E6CF0"))
		local cuts = {}
		for i = 1, 9 do
			cuts[i] = gash(c, i % 2 == 0 and LILAC or VIOLET)
		end
		local starFrom = sp.cf.Position
		local lines = {}
		for i, s in army do
			lines[i] = V(s.x * 0.95, FLOOR, FIELD.Z + 7.5 + s.z * 0.55)
		end
		FX.Sound("jump", 0.8, 1.4)
		run(c, c.data.HitAt, function(k, dt, t) -- they leap, one after the other. The last blow is his
			for i, s in army do
				local due = (i * 4 % 9) * 0.045
				local go = seg(k, due, due + 0.3)
				local to = FRONT + V(((i * 4 % 9) - 4) * 2.1, (i % 3) * 2.6 - 4, 0)
				local at = lines[i]:Lerp(to, go) + V(0, sin(go * pi) * 6, 0)
				s.draw(go < 1 and CFrame.lookAt(at, V(BOSS.X, at.Y - 2 * go, BOSS.Z - 1)) or nil, 1.08, t + s.beat, 1)
				local w = 1.7 * (1 - seg(k, due + 0.3, due + 0.5))
				if go >= 1 then
					local lean = i % 2 == 0 and 1 or -1
					cuts[i](to + V(-6, 5 * lean, 1), to + V(6, -5 * lean, 1), w)
					if c.once("stab" .. i) then
						FX.Puffs(to, 4, 4, 1.8, NIGHT, 0.6, 3)
						FX.Star(CFrame.new(to + V(0, 0, 2)), 4, LILAC, 0.25)
						FX.Sound("slash", 0.9 + i * 0.05, 1)
						FX.Shake(0.8)
					end
				end
			end
			local rise, rush = out(seg(k, 0.15, 0.55), 2), inn(seg(k, 0.62, 1), 1.6)
			local high = V(-1, FLOOR + 15, FIELD.Z + 1)
			stand(star)
			lunge(star, starFrom:Lerp(high, rise):Lerp(FRONT + V(-0.5, 2, 9), rush), BOSS)
			local wind = out(seg(k, 0.3, 0.6))
			sp.rh = reach(1.4, 0.9, 1.1, 45):Lerp(reach(0.4, 0.7, -1.6, 45), out(rush * 3))
			local at = sp.cf.Position + V(1.6, 2.2, 3.4 * (1 - rush) - 5 * rush)
			big(wind > 0 and at or nil, BOSS, 0.5 + 1.7 * wind + rush)
			if rush > 0 and c.once("rush") then
				FX.SpeedLines(0.6, LILAC)
				FX.Sound("lunge", 0.5, 1.9)
			end
			if wind > 0 and every(t, dt, 20) then
				FX.Fade(FX.Ball(at + V(rng:NextNumber(-2, 2), rng:NextNumber(-2, 2), 2), 2.2, floor(t * 20) % 2 == 0 and VIOLET or NIGHT, 0), 0.35, { Size = V(0.1, 0.1, 0.1) })
			end
			kp.cf = body(spotK + V(3, 0, 1), 0.2, kp.scale)
			cam(V(11 - k * 7, FLOOR + 7 + rise * 6, FIELD.Z + 25 - k * 5), V(0, FLOOR + 7 + rise * 2, BOSS.Z + 8), 62, 6 - k * 9)
		end)
		big()
		for _, draw in cuts do
			draw()
		end
		for _, s in army do
			s.draw()
		end
		burst(FRONT, 9, VIOLET, 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, VIOLET)
		punch(FRONT, VIOLET, 1.05)
		finish(VIOLET)
		scatter(c)
	end)

	return scenes
end
