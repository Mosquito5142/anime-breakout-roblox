--!strict
-- Cutscenes of the fusions of wave 4: Hero Academy, ice and fire, Blade Corps. FusionShow hands over its kit and what
-- all fusion scenes share (`stage`, with the paint box FusionShowW2 put into it), and merges what this returns.
-- No Neon in any of them: `painted` turns everything a scene puts on the stage into flat paint, whoever made it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Fusion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fusion"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local P = require(script.Parent:WaitForChild("HauntedProps"))

local ORIGIN = GameConfig.ARENA_ORIGIN
local FLOOR = ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FRONT = Vector3.new(BOSS.X, FLOOR + 8, BOSS.Z + 8) -- where a body meets the boss
local FIELD = Vector3.new(0, FLOOR, ORIGIN.Z - 10) -- the middle of the block field
local HALF = GameConfig.ARENA_WIDTH / 2
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, floor = math.rad, math.sin, math.cos, math.pi, math.floor
local hex = Color3.fromHex
local WHITE, INK, BONE = Color3.new(1, 1, 1), hex("120C1E"), hex("F1EEE6")
local ORANGE, EMBER, HOT, GREEN = hex("FF7A28"), hex("FFA52E"), hex("FFE8A8"), hex("16C98A")
local ICE, FROST, DEEP = hex("CFF1FF"), hex("78D0FF"), hex("3F8FC8")
local WATER, FOAM, NAVY = hex("2FA5C8"), hex("E6F8FA"), hex("123A5C")
local GOLD, FLASH, RUST = hex("FFC22E"), hex("FFF0A0"), hex("E8872B")
local AWAY = CFrame.new(0, -160, 0)
local rng = FX.Rng

return function(kit: any, stage: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local prop, blaze, face, foot, every = kit.prop, kit.blaze, kit.face, kit.foot, kit.every
	local cam, who, stand, lunge, finish, scatter = stage.cam, stage.who, stage.stand, stage.lunge, stage.finish, stage.scatter
	local painted, box, span, hoop, gash, cracks, wave, hold, meet =
		stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.cracks, stage.wave, stage.hold, stage.meet
	local scenes: { [string]: (any) -> () } = {}

	local REST_R, REST_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	-- a cluster of fire in flat colours: ink behind, the hot heart nearest to the lens, wherever that is
	local function burst(at: Vector3, r: number, color: Color3, t: number?)
		local life = t or 0.45
		local eye = CFrame.lookAt(at, (Workspace.CurrentCamera :: Camera).CFrame.Position)
		for lobe = 0, 7 do
			local a = lobe * 2 * pi / 7 + rng:NextNumber(-0.25, 0.25)
			local far = lobe == 0 and 0 or r * rng:NextNumber(0.55, 0.75)
			local size = (lobe == 0 and 0.72 or rng:NextNumber(0.38, 0.52)) * r
			for i, l: any in { { 1, INK, 0.36 }, { 0.9, color, 0.48 }, { 0.66, EMBER, 0.46 }, { 0.42, HOT, 0.44 } } do
				local depth = -(i - 1) * size * 0.34
				local q = FX.Ball(at, size * 0.4, l[2], 0)
				FX.Tween(q, life * 0.35, { Size = V(2, 2, 2) * size * l[1], CFrame = eye * CFrame.new(cos(a) * far, sin(a) * far * 0.85, depth) }, "Quart")
				task.delay(life * l[3], FX.Fade, q, life * 0.38, { Size = V(0.1, 0.1, 0.1), Transparency = 0 }, "Quad", "In")
			end
		end
		FX.Star(CFrame.new(at + V(0, 0, r * 0.9)), r * 1.5, color, 0.3)
		FX.Puffs(at, 6, r * 1.5, r * 0.36, hex("5B4640"), 0.7, 3)
		FX.Ring(V(at.X, FLOOR + 0.4, at.Z), 1, r * 1.7, color, 0.4)
		FX.Sound("blast", 0.8 + rng:NextNumber(0, 0.3), 1.2)
		FX.Shake(math.min(1.1, r * 0.12)) -- a small one in a row of many only trembles
	end
	-- a painted band that follows a line; draw(line, head, tail, width), without a line it is put away
	local function ribbon(c: any, color: Color3, n: number): (((number) -> Vector3)?, number?, number?, number?) -> ()
		local rows = {}
		for i = 1, n do
			rows[i] = { box(c, INK), box(c, color), box(c, BONE) }
		end
		return function(line, head, tail, w)
			for i, row in rows do
				if not line or not head or not tail or not w or head - tail < 0.002 then
					for _, q in row do
						q.CFrame = AWAY
					end
					continue
				end
				local a, b = line(lerp(tail, head, (i - 1) / n)), line(lerp(tail, head, i / n))
				local thick = w * (0.2 + 0.8 * i / n)
				local over = (b - a).Unit * thick * 0.25
				for j, q in row do
					local lift = V(0, 0.06, 0.1) * (j - 1) * w
					span(q, a - over + lift, b + over + lift, thick * (j == 1 and 1.3 or j == 2 and 1 or 0.34), thick * (j == 1 and 0.3 or j == 2 and 0.7 or 0.8))
				end
			end
		end
	end
	-- ice that shoots out of the road: draw(i, 0..1). `spots`: { at, height, lean }
	local function crystals(c: any, spots: { { at: Vector3, h: number, cf: CFrame } }): (number, number, Vector3?) -> ()
		local list = {}
		for i, s in spots do
			list[i] = prop(c, "IceSpike", i % 3 == 0 and FROST or i % 3 == 1 and ICE or hex("A6DDF6"), 0)
		end
		return function(i, k, push)
			local s = spots[i]
			if k < 0.01 then
				list[i](AWAY, 0.01)
				return
			end
			local h = s.h * k
			list[i](CFrame.new(s.at + (push or Vector3.zero)) * s.cf * CFrame.new(0, h * 0.42, 0), V(s.h * 0.1, h * 0.1, s.h * 0.1))
		end
	end
	stage.burst, stage.ribbon = burst, ribbon -- for the waves after this one
	-- the half of the field the server is about to freeze: where more blocks stand
	local function busySide(): number
		local n = 0
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Y > FLOOR - 5 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				n += b.Position.X > ORIGIN.X and 1 or -1
			end
		end
		return n > 0 and 1 or -1
	end

	------------------------------------------------------------------ GreenHeir + BlastHothead: he lays them, the other one blows
	scenes.GaleBlast = painted(function(c)
		local st = c.pos
		local heir, hot = who(c, "GreenHeir"), who(c, "BlastHothead")
		local gp, bp = heir.pose, hot.pose
		local spotG, spotB = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("D8C0A0"), -0.1, 0.3)
		meet(c, heir, spotG, spotB, pi - 0.35, pi + 0.35)
		local marks = { V(9, FLOOR + 3.6, 0), V(-10, FLOOR + 3.6, -5), V(12, FLOOR + 3.6, -10), V(-9, FLOOR + 3.6, -15), V(3, FLOOR + 3.6, -20) }
		local bombs = {}
		for i = 1, #marks do
			local m = keep(c, P.Group("Charge", nil, 1, INK))
			bombs[i] = { shell = P.Solid(m, "ball", hex("2B2530")), band = P.Solid(m, "tube", ORANGE), neck = P.Solid(m, "tube", hex("5B5560")), ember = P.Solid(m, "ball", EMBER) }
		end
		local function bomb(i: number, s: number, t: number, heat: number)
			local b, at = bombs[i], marks[i]
			if s < 0.02 then
				b.shell.CFrame, b.band.CFrame, b.neck.CFrame, b.ember.CFrame = AWAY, AWAY, AWAY, AWAY
				return
			end
			local d = 3 * s * (1 + heat * 0.12 * sin(t * 60))
			b.shell.Size, b.shell.CFrame = V(d, d, d), CFrame.new(at)
			b.shell.Color = hex("2B2530"):Lerp(ORANGE, heat)
			b.band.Size, b.band.CFrame = V(0.7 * s, d * 1.03, d * 1.03), CFrame.new(at) * A(0, 0, pi / 2)
			b.neck.Size, b.neck.CFrame = V(0.6 * s, 1.1 * s, 1.1 * s), CFrame.new(at + V(0, d * 0.55, 0)) * A(0, 0, pi / 2)
			local e = (0.6 + 0.2 * sin(t * 24 + i) + heat) * s
			b.ember.Size, b.ember.CFrame = V(e, e * 1.3, e), CFrame.new(at + V(0, d * 0.55 + 0.6 * s, 0))
		end
		local start = bp.cf.Position
		run(c, 1.75, function(k, dt, t) -- five hops over the blocks, a present on each
			stand(heir)
			face(gp, "Open", "Smirk")
			gp.cf = body(spotG, 0.2, gp.scale)
			local u = math.min(k * 5.2, 5)
			local i = math.min(5, floor(u) + 1)
			local from = i == 1 and start or marks[i - 1] + V(0, 3.2, 0)
			local to = marks[i] + V(0, 3.2, 0)
			local at = from:Lerp(to, smooth(u - i + 1)) + V(0, sin(math.clamp(u - i + 1, 0, 1) * pi) * 4.5, 0)
			stand(hot)
			face(bp, "Open", "Grin")
			bp.cf = CFrame.lookAt(at, V(to.X, at.Y, to.Z - 0.01)) * A(rad(-20) - sin((u - i + 1) * pi) * 0.5, 0, 0)
			bp.rh, bp.lh = reach(0.9, 0.3, -1.2), reach(-0.9, 0.3, -1.2)
			for j = 1, 5 do
				bomb(j, out(math.clamp((u - j + 0.12) * 4, 0, 1)), t, 0)
				if u >= j - 0.06 and c.once("set" .. j) then
					FX.Ring(marks[j] + V(0, -1.2, 0), 0.6, 5, ORANGE, 0.3)
					FX.Star(CFrame.new(marks[j] + V(0, 2, 2)), 3, HOT, 0.25)
					FX.Sound("land", 1.3 + j * 0.1, 1.2)
					FX.Shake(0.4)
				end
			end
			if every(t, dt, 24) then
				FX.Fade(FX.Ball(at - V(0, 1, 0), 1.6, EMBER, 0), 0.3, { Size = V(0.1, 0.1, 0.1) })
			end
			cam(V(15 - k * 7, FLOOR + 14 - k * 2, 19 - k * 6), at:Lerp(V(0, FLOOR + 3, -9), 0.6), 60, 5 - k * 8)
		end)
		FX.SpeedLines(0.5, hex("BFFFE4"))
		FX.Sound("wind", 0.8, 1.5, 0.9)
		local loops = { hoop(c, GREEN), hoop(c, hex("6FFFC4")), hoop(c, BONE) }
		run(c, 2.7, function(k, dt, t) -- the fist goes back, and the air goes with it
			stand(hot)
			face(bp, k > 0.4 and "Shut" or "Open", "Grin")
			bp.cf = body(st + V(6.4, 0, -1.5), pi * 0.12, bp.scale, 0, rad(6))
			bp.rh, bp.lh = reach(0.42, -0.42, -1.12, 0, 80), reach(-0.42, -0.55, -1.08, 0, -80)
			stand(heir)
			face(gp, "Open", k > 0.6 and "Open" or "Smirk")
			local pull = out(k, 2)
			gp.cf = body(st + V(-1, 0, 0), 0.95 * pull, gp.scale, -0.25 * pull, rad(9 * pull)) + V(sin(t * 60) * 0.03 * k, 0, 0)
			gp.rh, gp.lh = REST_R:Lerp(reach(1.7, 1.2, 0.35, 60), pull), reach(-0.95, -0.6, -1.15)
			gp.rf, gp.lf = foot(0.62, -1.45, 0.75 * pull), foot(-0.52, -1.45, -0.65 * pull)
			gp.fist, gp.fire, gp.flow = 1 + pull * 1.1, 0.4 + k, V(0, 1, 0)
			local h = heir.rig:HandWorld()
			for i, draw in loops do
				local u = (t * 1.7 + i / 3) % 1 -- hoops of wind that close round the fist
				draw(CFrame.new(h.Position) * A(pi / 2 + 0.3 * sin(t * 5 + i), t * 6, 0.5 * i), lerp(7, 1.2, u) * out(k * 3))
			end
			for i = 1, 5 do
				bomb(i, 1, t, 0)
			end
			if every(t, dt, 12) then
				local a = rng:NextNumber(0, 6.28)
				FX.Puffs(st + V(cos(a) * 9, 0.4, 3 + sin(a) * 4), 1, 2, 1.1, hex("DDE8E0"), 0.5, 3)
				FX.Shake(0.2 + k * 0.3)
			end
			cam(st + V(-9.5 + k * 1.5, 2.6, -10.5 + k * 2), st + V(0.6, 3.8, 0), 56, -8 + k * 4)
		end)
		for _, draw in loops do
			draw()
		end
		local gusts = {}
		for i = 1, 9 do
			gusts[i] = { draw = gash(c, i % 3 == 0 and BONE or i % 3 == 1 and GREEN or hex("8CFFD2")), x = (i - 5) * 4.4, y = 2.5 + (i * 7 % 5) * 1.7, lag = rng:NextNumber(0, 0.12) }
		end
		local tunnel = { hoop(c, GREEN), hoop(c, BONE), hoop(c, hex("8CFFD2")) }
		FX.Star(CFrame.new(st + V(0, 4, -4)), 9, WHITE, 0.3)
		FX.ImpactFrame(GREEN)
		FX.Sound("boom", 0.6, 1.8)
		FX.Sound("wind", 0.6, 1.6, 1.2)
		FX.Shake(1.3)
		run(c, c.data.HitAt, function(k, dt, t) -- one punch of air; it lights every fuse it passes
			local go = out(k * 6)
			gp.cf = body(st + V(-1, 0, -2.4 * go), 0.95 - 1.2 * go, gp.scale, 0, rad(9 - 32 * go))
			gp.rh = reach(1.7, 1.2, 0.35, 60):Lerp(reach(0.1, 0.15, -2.2), go)
			gp.fist, gp.fire = 2.1, 1.3 * (1 - k)
			face(gp, "Open", "Open")
			stand(hot)
			face(bp, "Open", "Grin")
			bp.cf = body(st + V(6.4, 0, -1.5), 0.15, bp.scale, math.abs(sin(t * 12)) * 0.5)
			bp.rh = reach(1.25, 1.2, -0.4, 60)
			local z = lerp(st.Z - 4, BOSS.Z + 9, smooth(k * 1.04))
			for i, g in gusts do
				local head = z + g.lag * 40
				local a = V(g.x + sin(t * 9 + i) * 0.6, FLOOR + g.y, math.min(st.Z - 3, head + 13))
				g.draw(k < 0.97 and a or nil, V(g.x * 0.8, FLOOR + g.y, head), 0.5)
			end
			for i, draw in tunnel do
				draw(CFrame.new(0, FLOOR + 6, z + i * 3.4) * A(pi / 2, 0, 0) * A(0, t * 5, 0), 6 + i * 1.6 + k * 5)
			end
			for i, at in marks do
				local due = (st.Z - 4 - at.Z) / (st.Z - 4 - BOSS.Z - 9) * 0.92 + 0.05
				bomb(i, k < due and 1 or 0, t, out(seg(k, due - 0.22, due)))
				if k >= due and c.once("boom" .. i) then
					burst(at + V(0, 1, 0), 4.2 + i * 0.5, i % 2 == 0 and EMBER or ORANGE, 0.6)
					FX.Rubble(at - V(0, 2.8, 0), 6, 9, hex("4A3A36"))
				end
			end
			if every(t, dt, 16) then
				FX.Puffs(V(rng:NextNumber(-22, 22), FLOOR + 0.6, math.min(z, st.Z - 8)), 2, 5, 1.4, hex("E4DCD0"), 0.5, 3)
			end
			cam(V(-13 + k * 5, FLOOR + 9 + k * 2, st.Z + 13 - k * 13), V(0, FLOOR + 4.5, lerp(-4, BOSS.Z + 6, k)), 66, -5 + k * 8)
		end)
		for i = 1, 5 do
			bomb(i, 0, 0, 0)
		end
		for _, g in gusts do
			g.draw()
		end
		for _, draw in tunnel do
			draw()
		end
		burst(FRONT, 9, ORANGE, 0.7)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, GREEN)
		finish(ORANGE)
		scatter(c)
	end)

	------------------------------------------------------------------ FrostfireProdigy + BlastHothead: rivals who share one field
	scenes.FlashFreeze = painted(function(c)
		local st = c.pos
		local cold, hot = who(c, "FrostfireProdigy"), who(c, "BlastHothead")
		local fp, bp = cold.pose, hot.pose
		local side = busySide()
		local spotF, spotB = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("A8C8E0"), -0.12, 0.3)
		meet(c, cold, spotF, spotB, pi - 0.5, pi + 0.5)
		run(c, 1.2, function(k, _, t) -- neither of them looks at the other
			stand(cold)
			stand(hot)
			face(fp, k < 0.6 and "Shut" or "Open", "Smirk")
			face(bp, "Open", k < 0.5 and "Smirk" or "Grin")
			fp.cf, bp.cf = body(spotF, pi + 0.35, fp.scale), body(spotB, pi - 0.35, bp.scale, math.abs(sin(t * 11)) * 0.25)
			fp.rh = REST_R:Lerp(reach(1.25, 0.35, -0.8, 70), out(k * 1.6))
			bp.rh, bp.lh = reach(0.35, -0.75, -1.15), reach(-0.35, -0.68, -1.2)
			if k > 0.45 and c.once("cold") then
				local at = cold.rig:HandWorld().Position
				FX.Ring(CFrame.new(at) * A(pi / 2, 0, 0), 0.5, 5, FROST, 0.45, "FX_Ring")
				FX.Star(CFrame.new(at + V(0, 0.4, 1)), 3, WHITE, 0.35)
				FX.Sound("ice", 1.5, 1)
			end
			cam(st + V(1.6 - k * 3, 3, 13 - k * 1.6), st + V(0, 3.5, 0), 50, 4 - k * 5)
		end)
		-- the ice: out of his hand, over one half of the field, up to the boss
		local spots = {}
		for i = 1, 30 do
			local z = 5 - (i - 1) * 0.98
			local x = side * (2.5 + (i * 11 % 26))
			spots[i] = { at = V(x, FLOOR, z), h = rng:NextNumber(4, 7.5) + (i % 7 == 0 and 3 or 0), cf = A(0, rng:NextNumber(0, 6), 0) * A(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)) }
		end
		for i = 1, 7 do -- and round his feet
			local a = lerp(0.35, pi - 0.35, (i - 1) / 6)
			table.insert(spots, { at = V(cos(a) * 9, FLOOR, BOSS.Z + 3 + sin(a) * 6), h = 7 + (i % 2) * 4, cf = A(0, -a, 0) * A(0, 0, 0.35 * cos(a)) })
		end
		local ice = crystals(c, spots)
		local sheet, rim = box(c, ICE, 0.12), box(c, DEEP, 0)
		local centre = V(side * HALF / 2, FLOOR + 0.2, FIELD.Z)
		local function plate(k: number)
			local w, d = HALF * k, 30 * k
			rim.Size, rim.CFrame = V(w + 0.05, 0.08, d + 0.05), k > 0.01 and CFrame.new(centre) or AWAY
			sheet.Size, sheet.CFrame = V(w * 0.96 + 0.05, 0.12, d * 0.965 + 0.05), k > 0.01 and CFrame.new(centre + V(0, 0.05, 0)) or AWAY
		end
		local lead = ribbon(c, FROST, 14)
		FX.Sound("ice", 0.8, 1.8)
		FX.Sound("wind", 1, 1.2, 1.2)
		run(c, 2.35, function(k, dt, t) -- one hand on the road: everything on that side goes white
			stand(cold)
			stand(hot)
			face(fp, "Open", "Open")
			face(bp, "Shut", "Grin")
			local down = out(k * 5)
			fp.cf = body(st - V(1.5, 0, 0), side * -0.35, fp.scale, -0.55 * down, rad(-20 * down))
			fp.rh = REST_R:Lerp(reach(0.8, -1.1, -1.15, -60), down)
			bp.cf = body(st + V(-side * 8, 0, 1), side * -0.4, bp.scale)
			local from, to = V(st.X, FLOOR + 0.6, st.Z - 3), V(side * 12, FLOOR + 0.6, -24)
			lead(function(u)
				return from:Lerp(to, u) + V(sin(u * 11) * 2.2, 0, 0)
			end, out(k * 1.5), math.max(0, k * 1.3 - 0.35), 1.8 * (1 - inn(k)))
			plate(out(seg(k, 0.1, 0.7)))
			for i, s in spots do
				local due = i > 30 and 0.62 + (i - 30) * 0.025 or (st.Z - s.at.Z) / 48
				local e = seg(k, due, due + 0.14)
				ice(i, out(e) * (1 + 0.22 * sin(e * pi)))
				if e > 0 and i % 4 == 0 and c.once("up" .. i) then
					FX.Sound("ice", 0.9 + i * 0.02, 0.9)
					FX.Puffs(s.at + V(0, 0.6, 0), 3, 3, 1.1, WHITE, 0.5, 2)
					FX.Shake(0.6)
				end
			end
			FX.Mood(hex("C8E8FF"), -0.1 + 0.2 * k, 0.05, -0.15 * k)
			if every(t, dt, 14) then
				local q = FX.Box(CFrame.new(rng:NextNumber(-22, 22), FLOOR + rng:NextNumber(6, 14), rng:NextNumber(-22, 8)) * A(t, t * 2, 0), V(0.5, 0.5, 0.1), WHITE, 0)
				FX.Fade(q, 0.7, { CFrame = q.CFrame - V(2, 5, 0), Size = V(0.1, 0.1, 0.05) })
			end
			cam(V(-side * (10 - k * 6), FLOOR + 6 + k * 9, st.Z + 13 - k * 3), V(side * 5 * k, FLOOR + 2.5, lerp(st.Z - 6, -12, smooth(k))), 62, side * (4 - k * 6))
		end)
		lead()
		FX.Mood(hex("FFD0A0"), -0.12, 0.2)
		local high = V(side * 5, FLOOR + 21, 3)
		local palms = { blaze(c, ORANGE, HOT, 0), blaze(c, ORANGE, HOT, 0) }
		FX.Sound("jump", 0.7, 1.5)
		run(c, 3.35, function(k, dt, t) -- the other one is already in the air above it, laughing
			stand(cold)
			fp.cf = body(st - V(1.5, 0, 0), 0.2, fp.scale)
			stand(hot)
			face(bp, "Open", k < 0.5 and "Grin" or "Open")
			local at = high + V(0, -5 * (1 - out(k * 1.6)) + sin(t * 5) * 0.3, 0)
			bp.cf = CFrame.new(at) * A(0, pi - side * 0.25, 0) * A(rad(10 - 16 * k), 0, sin(t * 7) * 0.06)
			local wide = out(k * 1.8)
			bp.rh, bp.lh = reach(1.0, 0.2, -1.0):Lerp(reach(1.75, 0.7, -0.3, 50), wide), reach(-1.0, 0.2, -1.0):Lerp(reach(-1.75, 0.7, -0.3, 50), wide)
			bp.rf, bp.lf = foot(0.55, -1.25, 0.4, -30), foot(-0.55, -1.15, 0.7, -45)
			bp.fist = 1 + 0.4 * wide
			for i, draw in palms do
				local h = hot.rig:HandWorld(i == 2).Position
				draw(h + V(0, 0.2, -0.4), 1.6 * wide, 3.2 * wide + k * 1.5, t + i)
			end
			for i, s in spots do
				ice(i, 1)
				local _ = s
			end
			if every(t, dt, 9) then
				local h = hot.rig:HandWorld(floor(t * 9) % 2 == 0).Position
				FX.Star(CFrame.new(h + V(0, 0.6, 1.2)), 2.4 + k * 2, HOT, 0.2)
				FX.Sound("blast", 1.7 - k * 0.4, 0.6)
				FX.Shake(0.3 + k * 0.3)
			end
			cam(high + V(side * (4 - k * 3), -2.4, 12.5 - k * 3.4), high + V(0, 0.6, 0), 54, side * (-7 + k * 5))
		end)
		for _, draw in palms do
			draw(V(0, -160, 0), 0.02, 0.02, 0)
		end
		local from = bp.cf.Position
		local target = V(side * 12, FLOOR + 3, -9)
		FX.SpeedLines(0.8, hex("FFE0B0"))
		FX.Sound("lunge", 0.5, 1.8)
		local ripple = { hoop(c, ORANGE, 0, "FX_Shock"), hoop(c, WHITE, 0) }
		run(c, c.data.HitAt, function(k, dt, t) -- straight down into the white
			fp.cf = body(st - V(1.5, 0, 0), 0.15, fp.scale)
			face(fp, "Shut", "Smirk")
			local fall = inn(seg(k, 0, 0.36), 1.7)
			local rush = inn(seg(k, 0.5, 1), 1.8)
			local at = from:Lerp(target, fall)
			lunge(hot, at:Lerp(FRONT, rush), rush > 0 and BOSS or target - V(0, 4, 0.1))
			if every(t, dt, 30) then
				FX.Fade(FX.Ball(bp.cf.Position + V(0, 1, 1), 2.6, floor(t * 30) % 2 == 0 and EMBER or HOT, 0), 0.32, { Size = V(0.1, 0.1, 0.1) })
			end
			local shock = out(seg(k, 0.36, 0.9), 2) * 44
			if k >= 0.36 and c.once("down") then
				burst(target + V(0, 1.5, 0), 8, ORANGE, 0.7)
				FX.ImpactFrame(FROST)
				FX.Sound("ice", 0.55, 2)
				FX.Sound("boom", 0.6, 1.7)
				FX.Shake(1.25)
			end
			ripple[1](shock > 0.1 and CFrame.new(target.X, FLOOR + 0.6, target.Z) or nil, shock)
			ripple[2](shock > 0.1 and CFrame.new(target.X, FLOOR + 1.4, target.Z) or nil, shock * 0.86)
			plate(math.max(0, 1 - seg(k, 0.36, 0.6)))
			for i, s in spots do -- the ring of heat reaches them one by one
				local far = (V(s.at.X, 0, s.at.Z) - V(target.X, 0, target.Z)).Magnitude
				local hit = shock > far
				ice(i, hit and 0 or 1)
				if hit and c.once("crack" .. i) then
					for j = 1, 4 do
						local q = FX.Box(CFrame.new(s.at + V(0, s.h * j * 0.17, 0)) * A(j, i, j * 2), V(0.9, 0.5, rng:NextNumber(1.4, 2.8)), j % 2 == 0 and ICE or i % 2 == 0 and FROST or WHITE, 0)
						local way = V(s.at.X - target.X, 0, s.at.Z - target.Z)
						way = way.Magnitude > 0.5 and way.Unit or V(0, 0, 1)
						FX.Fade(q, 0.75, { CFrame = q.CFrame * A(4, 3, 2) + way * rng:NextNumber(5, 11) + V(0, rng:NextNumber(2, 8), 0), Size = V(0.15, 0.1, 0.3), Transparency = 0 }, "Quad")
					end
					if i % 5 == 0 then
						FX.Sound("ice", 0.8 + rng:NextNumber(0, 0.6), 1)
					end
				end
			end
			cam(V(-side * (12 - k * 6), FLOOR + 11 + k * 2, 24 - k * 7), V(side * 5, FLOOR + 4, lerp(-5, BOSS.Z + 6, smooth(seg(k, 0.4, 1)))), 64, side * (6 - k * 9))
		end)
		ripple[1]()
		ripple[2]()
		burst(FRONT, 8, ORANGE, 0.6)
		wave(V(0, FLOOR, BOSS.Z + 10), 26, FROST)
		finish(FROST)
		scatter(c)
	end)

	------------------------------------------------------------------ FrostfireProdigy + SnowMaiden: a dance for two temperatures
	scenes.ZeroFlameWaltz = painted(function(c)
		local st = c.pos
		local flame, snow = who(c, "FrostfireProdigy"), who(c, "SnowMaiden")
		local fp, sp = flame.pose, snow.pose
		local spotS, spotF = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("B8D0E8"), -0.15, 0.3)
		meet(c, snow, spotS, spotF, pi - 0.3, pi + 0.3)
		local flakes = {}
		for i = 1, 22 do
			flakes[i] = { q = box(c, i % 3 == 0 and FROST or WHITE), x = rng:NextNumber(-13, 13), y = rng:NextNumber(0, 12), z = rng:NextNumber(-8, 6), v = rng:NextNumber(1.5, 3.5) }
		end
		local function snowfall(t: number, k: number)
			for i, f in flakes do
				local y = (f.y - t * f.v) % 12
				local s = 0.42 * k * math.min(1, y, 12 - y)
				f.q.Size = V(s, s, 0.08) + V(0.01, 0.01, 0)
				f.q.CFrame = k > 0.02 and CFrame.new(st + V(f.x + sin(t * 1.4 + i) * 1.2, y, f.z)) * A(0, t * 2 + i, pi / 4) or AWAY
			end
		end
		local sash = ribbon(c, FROST, 18)
		run(c, 1.65, function(k, dt, t) -- one slow turn, the white blade drawing a circle in the air
			stand(flame)
			stand(snow)
			face(sp, k < 0.75 and "Shut" or "Open", "Smirk")
			face(fp, "Open", "Smirk")
			local turn = smooth(k)
			local yaw = pi - 0.2 + turn * 2 * pi
			sp.swords = 1
			sp.cf = body(spotS, yaw, sp.scale, 0.35 + sin(k * pi) * 0.7, rad(4))
			sp.rh = hold(V(1.45, 0.25 + 0.3 * sin(k * pi), -0.45), V(0.75, 0.35, -0.55))
			sp.lh = reach(-1.4, 0.45, -0.3, 0, 0, -30)
			sp.lf = foot(-0.42, -1.3, 0.35 * sin(k * pi), -30)
			fp.cf = body(spotF, pi - 0.35, fp.scale)
			local mid = spotS + V(0, 3.4, 0)
			sash(function(u)
				local a = u * 2 * pi
				return mid + V(sin(a + pi) * 5, 1.2 * sin(a * 1.5) + u * 1.2, cos(a + pi) * 5 * 0.9)
			end, turn, math.max(0, turn - 0.62), 0.8 * sin(k * pi) + 0.05)
			snowfall(t, out(k * 2))
			if every(t, dt, 6) then
				FX.Ring(spotS + V(0, 0.4, 0), 1.5, 8, floor(t * 6) % 2 == 0 and FROST or WHITE, 0.45, "FX_Ring")
				FX.Sound("ice", 1.5 + k * 0.4, 0.5)
			end
			cam(spotS + V(3 - k * 3.4, 3.2, 14 - k * 1.5), spotS + V(2 - k * 0.6, 3.8, 0), 56, 4 - k * 5)
		end)
		sash()
		local fire = blaze(c, hex("E8782A"), HOT, 0)
		local shards = {}
		for i = 1, 6 do
			shards[i] = { at = V(1.8 + i * 0.85, 0, -1.8 + i * 0.5), h = 2.6 + (i * 5 % 4), cf = A(0, i, 0) * A(0, 0, -0.18 * i) }
			shards[i].at += spotF - V(0, 0, 1)
		end
		local frost = crystals(c, shards)
		FX.Sound("fireWhoosh", 0.7, 1.7)
		FX.Mood(hex("E8C8A8"), -0.12, 0.2)
		run(c, 2.35, function(k, dt, t) -- half of him burns, the other half never has
			stand(flame)
			face(fp, k < 0.3 and "Shut" or "Open", k < 0.3 and "Smirk" or "Grin")
			face(sp, "Open", "Smirk")
			sp.swords = 1
			sp.cf = body(spotS + V(0.8, 0, 0), pi + 0.35, sp.scale)
			sp.rh = hold(V(1.4, -0.2, -0.4), V(0.5, 0.6, -0.4))
			fp.cf = body(spotF, pi, fp.scale, 0, rad(5))
			local wide = out(k * 2)
			fp.rh, fp.lh = REST_R:Lerp(reach(1.55, 0.45, -0.5, 60), wide), REST_L:Lerp(reach(-1.55, 0.45, -0.5, 60), wide)
			-- facing the lens, his left (the amber side) is on the right of the picture
			fire(spotF + V(3.2, 0, -1.2), 2.6 * wide, 7.5 * wide + sin(t * 20) * 0.4, t)
			for i, s in shards do
				s.at = V(spotF.X - 1.8 - i * 0.75, FLOOR, spotF.Z - 1.4 - i * 0.25)
				frost(i, out(seg(k, i * 0.05, i * 0.05 + 0.3)))
			end
			snowfall(t, 1 - k)
			if k > 0.28 and c.once("lit") then
				FX.Star(CFrame.new(fp.cf * (V(0.4, 0.2, -1.2) * fp.scale) + V(0, 0, 0.7)), 2.6, HOT, 0.3)
				FX.Ring(spotF + V(0, 0.4, 0), 2, 13, hex("E8782A"), 0.5)
				FX.Shake(1.2)
			end
			if every(t, dt, 11) then
				FX.Shake(0.3)
			end
			cam(spotF + V(-2 + k * 2, 2.6, 12.5 - k * 2), spotF + V(-0.4, 4, 0), 54, -5 + k * 3)
		end)
		snowfall(0, 0)
		fire(V(0, -160, 0), 0.02, 0.02, 0)
		for i = 1, 6 do
			frost(i, 0)
		end
		-- the dance: one figure eight, the two always opposite each other
		local bands = { ribbon(c, FROST, 34), ribbon(c, hex("F08A30"), 34) }
		local dancers = { snow, flame }
		local starts = { sp.cf.Position, fp.cf.Position }
		local function on(u: number): Vector3
			local x, z = Fusion.Waltz(u % 1)
			return V(ORIGIN.X + x, FLOOR + 5.2 + sin(u * 4 * pi) * 0.8, ORIGIN.Z + z)
		end
		FX.SpeedLines(0.8, ICE)
		FX.Sound("lunge", 0.8, 1.5)
		FX.Sound("wind", 1, 1.4, 1.2)
		FX.Mood(hex("D0D0E0"), -0.2, 0.2)
		run(c, 3.45, function(k, dt, t)
			local u = smooth(k) * 0.98
			for i, a in dancers do
				local half = (i - 1) * 0.5
				stand(a)
				local p = a.pose
				face(p, "Open", i == 1 and "Smirk" or "Grin")
				local at = starts[i]:Lerp(on(u + half), out(k * 5))
				local ahead = on(u + half + 0.01)
				p.cf = CFrame.lookAt(at, V(ahead.X, at.Y, ahead.Z) + V(0, 0, 0.001)) * A(rad(-14), 0, 0) * A(0, t * 9 * (i == 1 and 1 or -1), 0)
				p.rh, p.lh = reach(1.6, 0.15, 0), reach(-1.6, 0.15, 0)
				if i == 1 then
					p.swords, p.rh = 1, hold(V(1.5, 0.1, 0), V(1, 0.15, -0.1))
				else
					p.fire, p.flow = 1.1, V(0, 1, 0)
				end
				bands[i](function(v)
					return on(v + half) - V(0, 2.2, 0)
				end, u, math.max(0, u - 0.5), 1.35)
				if every(t, dt, 13) then
					FX.Ring(V(at.X, FLOOR + 0.5, at.Z), 1, 5, i == 1 and FROST or EMBER, 0.35)
					FX.Puffs(at - V(0, 3, 0), 1, 2, 1.1, i == 1 and WHITE or hex("F0B070"), 0.4, 2)
				end
			end
			if u > 0.47 and c.once("cross") then -- hot on cold: the middle of the field snaps
				FX.Star(CFrame.new(FIELD + V(0, 5, 3)), 7, WHITE, 0.35)
				wave(FIELD, 16, FROST)
				FX.Sound("ice", 0.6, 1.6)
				FX.Shake(1)
			end
			cam(V(sin(k * 3 - 1.5) * 8, FLOOR + 22 - k * 3, 21 - k * 3), V(0, FLOOR + 1, -8), 64, 5 - k * 10)
		end)
		local crack = cracks(c, FIELD + V(0, 0.2, 0), 27, ICE)
		local glow = cracks(c, FIELD + V(1.5, 0.3, 0), 24, ORANGE)
		local tops = { sp.cf.Position, fp.cf.Position }
		FX.ImpactFrame(ICE)
		FX.Sound("ice", 0.5, 1.8)
		FX.Sound("lunge", 0.55, 1.7)
		FX.Shake(1.2)
		local axis = CFrame.lookAt(FIELD + V(0, 9, 6), FRONT)
		local len = (FRONT - axis.Position).Magnitude
		run(c, c.data.HitAt, function(k, dt, t) -- it lets go behind them, they are already on their way
			crack(out(k * 1.8))
			glow(out(seg(k, 0.15, 0.9)))
			local go = inn(k, 1.5)
			for i, a in dancers do
				local function helix(u: number): Vector3
					local g = u * 3.4 * pi + i * pi
					local r = lerp(6, 0.8, u)
					return axis * V(cos(g) * r, sin(g) * r, -u * len)
				end
				local at = tops[i]:Lerp(helix(go), out(k * 3))
				lunge(a, at, helix(math.min(1, go + 0.06)) + V(0, 0, -0.5))
				if i == 1 then
					a.pose.swords, a.pose.fist = 1, 1
					a.pose.rh = hold(V(0.6, 0.5, -1.2), V(0, 0.1, -1))
				end
				bands[i](helix, go, math.max(0, go - 0.45), 1.3)
			end
			if every(t, dt, 14) then
				FX.Shake(0.4 + go * 0.2)
				FX.Puffs(FIELD + V(rng:NextNumber(-18, 18), 0.5, rng:NextNumber(-8, 8)), 2, 4, 1.4, floor(t * 14) % 2 == 0 and WHITE or hex("F0C8A0"), 0.6, 5)
			end
			cam(V(-14 + k * 7, FLOOR + 10, 15 - go * 11), axis * V(0, 0, -len * lerp(0.1, 0.9, go)), 64, -6 + k * 8)
		end)
		bands[1]()
		bands[2]()
		wave(V(0, FLOOR, BOSS.Z + 10), 26, ORANGE)
		finish(FROST)
		local lanes = { { box(c, DEEP), box(c, ICE) }, { box(c, DEEP), box(c, ICE) } }
		scatter(c, function(k)
			crack(1 - smooth(k * 1.6))
			glow(1 - smooth(k * 2))
			for i, l in lanes do -- and two slides stay behind, where the server lays them
				local x, e = i == 1 and -12 or 12, out(seg(k, 0.1, 0.75))
				local a, b = V(x, FLOOR + 0.26, 34), V(x, FLOOR + 0.26, lerp(34, -42, e))
				span(l[1], a, b, 5.5, 0.08)
				span(l[2], a + V(0, 0.05, 0), b + V(0, 0.05, 0), 5, 0.1)
			end
		end)
	end)

	------------------------------------------------------------------ the two wyrms
	-- a dragon along a line. draw(line, head, step, size, jaw): `line` maps a number to a place, the body hangs `step`
	-- behind itself from joint to joint. Without a line it is put away.
	local function wyrm(c: any, main: Color3, light: Color3, fin: Color3): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
		local m = keep(c, P.Group("Wyrm", nil, 1, INK))
		local N = 24
		local segs = {}
		for i = 1, N do
			segs[i] = { hide = P.Solid(m, "ball", i % 2 == 0 and main or main:Lerp(fin, 0.35)), belly = P.Solid(m, "ball", light), fin = P.Solid(m, "spike", i % 2 == 0 and fin or light) }
		end
		local head = {}
		local function piece(shape: string, color: Color3, size: Vector3, cf: CFrame, jaw: boolean?)
			table.insert(head, { p = P.Solid(m, shape, color), size = size, cf = cf, jaw = jaw })
		end
		local function point(color: Color3, a: Vector3, b: Vector3, w: number, jaw: boolean?) -- a spike from a to b
			local y = (b - a).Unit
			local x = y:Cross(V(0.02, 0.1, 1)).Unit
			piece("spike", color, V(w, (b - a).Magnitude, w), CFrame.fromMatrix((a + b) / 2, x, y), jaw)
		end
		-- the nose points along -Z, one unit = half as wide as the skull
		piece("ball", main, V(2.1, 1.7, 2.3), CFrame.new(0, 0.1, 0.1))
		piece("ball", main, V(1.4, 0.95, 2.5), CFrame.new(0, 0.05, -1.3))
		piece("box", light, V(0.62, 0.62, 2), CFrame.new(0, 0.3, -1.3) * A(rad(-7), 0, 0) * A(0, 0, pi / 4))
		piece("ball", fin, V(1.3, 0.65, 0.8), CFrame.new(0, 0.2, -2.25))
		piece("ball", INK, V(1.15, 0.6, 2.1), CFrame.new(0, -0.3, -0.95))
		piece("ball", main, V(1.15, 0.45, 2.2), CFrame.new(0, -0.22, -1), true)
		piece("box", light, V(0.5, 0.5, 1.6), CFrame.new(0, -0.34, -1) * A(0, 0, pi / 4), true)
		point(light, V(0, -0.3, -1.7), V(0, -1.5, -0.9), 0.55, true) -- a beard
		for s = -1, 1, 2 do
			piece("ball", INK, V(0.5, 0.8, 1.15), CFrame.new(s * 0.76, 0.42, -0.7) * A(0, 0, s * 0.35))
			piece("ball", WHITE, V(0.5, 0.5, 0.82), CFrame.new(s * 0.85, 0.4, -0.76) * A(rad(-14), 0, s * 0.35))
			piece("ball", INK, V(0.3, 0.34, 0.3), CFrame.new(s * 1.0, 0.4, -0.92))
			piece("box", fin, V(0.46, 0.3, 1.5), CFrame.new(s * 0.72, 0.86, -0.75) * A(rad(-22), 0, s * -0.35))
			point(WHITE, V(s * 0.52, -0.05, -2.05), V(s * 0.5, -0.8, -2.15), 0.3)
			point(WHITE, V(s * 0.5, -0.05, -1.5), V(s * 0.48, -0.55, -1.55), 0.26)
			point(BONE, V(s * 0.5, 0.7, 0.2), V(s * 1.3, 2.7, 2.1), 0.55) -- horns
			point(BONE, V(s * 0.8, 1.5, 0.9), V(s * 1.7, 2.1, 0.9), 0.32)
			point(fin, V(s * 0.85, 0, 0.1), V(s * 2.3, -0.3, 1.4), 0.75)
			point(light, V(s * 0.8, 0.35, 0.4), V(s * 1.9, 0.9, 2), 0.6)
			point(fin, V(s * 0.6, -0.5, 0.3), V(s * 1.5, -1.2, 1.7), 0.6)
			point(light, V(s * 0.62, 0, -2.2), V(s * 2.2, 0.5, -1.1), 0.16) -- whiskers
			point(light, V(s * 2.2, 0.5, -1.1), V(s * 2.7, 0.2, 1.3), 0.14)
		end
		point(fin, V(0, 0.7, 0.5), V(0, 2.1, 2.2), 0.8)
		return function(line, at, step, size, jaw)
			if not line or not at or not step or not size or size < 0.05 then
				for _, s in segs do
					s.hide.CFrame, s.belly.CFrame, s.fin.CFrame = AWAY, AWAY, AWAY
				end
				for _, q in head do
					q.p.CFrame = AWAY
				end
				return
			end
			local last = line(at)
			local face0 = (last - line(at - step))
			face0 = face0.Magnitude > 0.01 and face0.Unit or V(0, 0, -1)
			for i, s in segs do
				local here = line(at - i * step)
				local d = last - here
				if d.Magnitude < 0.02 then
					s.hide.CFrame, s.belly.CFrame, s.fin.CFrame = AWAY, AWAY, AWAY
					last = here
					continue
				end
				local u = i / N
				local r = size * (0.8 + 0.35 * sin(math.min(1, u * 1.6) * pi)) * (1 - 0.86 * u ^ 2.2)
				local cf = CFrame.lookAt((last + here) / 2, last, math.abs(d.Unit.Y) > 0.97 and V(0, 0, 1) or V(0, 1, 0))
				s.hide.Size, s.hide.CFrame = V(r * 2, r * 2, d.Magnitude * 1.9), cf
				s.belly.Size, s.belly.CFrame = V(r * 1.5, r * 1.2, d.Magnitude * 1.5), cf * CFrame.new(0, -r * 0.55, 0)
				local h = r * (i % 2 == 0 and 2 or 1.3)
				s.fin.Size, s.fin.CFrame = V(r * 0.55, h, r * 1.3), cf * CFrame.new(0, r * 0.75, 0) * A(rad(38), 0, 0) * CFrame.new(0, h * 0.4, 0)
				last = here
			end
			local H = size * 1.35
			local top = line(at)
			local cf = CFrame.lookAt(top + face0 * H * 0.4, top + face0 * H * 3, math.abs(face0.Y) > 0.97 and V(0, 0, 1) or V(0, 1, 0))
			local hinge = CFrame.new(0, -0.3, 0.1) * A(-(jaw or 0.35), 0, 0)
			for _, q in head do
				local rel = q.jaw and hinge * q.cf or q.cf
				q.p.Size, q.p.CFrame = q.size * H, cf * CFrame.new(rel.Position * H) * rel.Rotation
			end
		end
	end

	------------------------------------------------------------------ CheckeredBlade + SleepyThunder: water carries lightning
	scenes.ThunderWaterWyrm = painted(function(c)
		local st = c.pos
		local calm, sleeper = who(c, "CheckeredBlade"), who(c, "SleepyThunder")
		local cp, zp = calm.pose, sleeper.pose
		local spotC, spotZ = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("90A8C8"), -0.2, 0.3)
		meet(c, calm, spotC, spotZ, pi - 0.35, pi + 0.35)
		local bubble = keep(c, FX.Ball(V(0, -160, 0), 1, hex("BFE8F4"), 0.25))
		local shine = keep(c, FX.Ball(V(0, -160, 0), 1, WHITE, 0))
		run(c, 1.45, function(k, dt, t) -- asleep on his feet; the bubble grows, and pops
			stand(calm)
			stand(sleeper)
			local awake = k > 0.62
			face(cp, "Open", "Smirk")
			face(zp, awake and "Open" or "Shut", awake and "Open" or "Smirk")
			local nod = awake and 0 or sin(t * 5) * 0.12
			zp.swords = 0
			zp.cf = body(spotZ, pi, zp.scale, 0, rad(-7) + nod) * A(0, 0, nod * 0.6)
			zp.rh, zp.lh = REST_R, reach(-0.85, -0.75, -0.55)
			cp.cf = body(spotC, pi + 0.55, cp.scale)
			local nose = zp.cf * (V(0.35, -0.12, -1.12) * zp.scale)
			local d = awake and 0.05 or 0.4 + 1.3 * smooth(k / 0.62) + 0.08 * sin(t * 9)
			bubble.Size, bubble.CFrame = V(d, d, d), awake and AWAY or CFrame.new(nose + V(-d * 0.42, -d * 0.3, d * 0.42))
			shine.Size, shine.CFrame = V(d, d, d) * 0.2, awake and AWAY or CFrame.new(nose + V(-d * 0.6, -d * 0.02, d * 0.82))
			if awake and c.once("pop") then
				FX.Star(CFrame.new(nose + V(0, 0, 0.8)), 3.6, WHITE, 0.3)
				FX.Ring(CFrame.new(nose) * A(pi / 2, 0, 0), 0.5, 6, GOLD, 0.35)
				FX.ImpactFrame(GOLD)
				FX.Sound("tick", 1.8, 1.4)
				FX.Sound("thunder", 1.3, 1.1)
				FX.Shake(1)
			end
			if awake and every(t, dt, 20) then
				kit.crackle(spotZ + V(0, 3.4, 1.5), 4, floor(t * 20) % 2 == 0 and GOLD or FLASH, 2, 0.4)
			end
			cam(spotZ + V(-2 + k * 1.4, 3.1, 10.5 - k * 2.4), spotZ + V(-0.7 + k * 0.4, 3.6, 0), 48, -4 + k * 4)
		end)
		local stream = { ribbon(c, WATER, 20), ribbon(c, FOAM, 14) }
		FX.Sound("steel", 0.9, 1.3)
		FX.Sound("water", 0.9, 1.5)
		run(c, 2.15, function(k, dt, t) -- the blade level, and the water comes to it
			stand(calm)
			stand(sleeper)
			face(cp, k < 0.3 and "Shut" or "Open", "Smirk")
			face(zp, "Open", "Smirk")
			cp.swords, zp.swords = 1, 0
			cp.cf = body(spotC, pi + 0.25, cp.scale, -0.2 * out(k), rad(4))
			cp.rh = hold(V(1.05, -0.65, -1.05), V(-0.95, 0.12, -0.25))
			cp.lh = reach(-0.5, -0.75, -1.15, 0, 40)
			cp.rf, cp.lf = foot(0.7, -1.45, 0.25), foot(-0.7, -1.45, -0.3)
			zp.cf = body(spotZ, pi - 0.35, zp.scale, -0.3 * out(k), rad(-14))
			zp.rh, zp.lh = reach(-0.5, -0.55, -1.1, 0, 60), reach(-1.05, -0.65, -0.35)
			for i, draw in stream do
				draw(function(u)
					local a = u * 4 * pi + i * pi + t * 5
					return spotC + V(cos(a) * (5 - u * 1.2), 0.4 + u * 2, sin(a) * (5 - u * 1.2)) -- below his face
				end, out(k * 1.5), math.max(0, k * 1.2 - 0.6), i == 1 and 1.15 or 0.5)
			end
			if every(t, dt, 8) then
				FX.Ring(spotC + V(0, 0.4, 0), 2, 9, floor(t * 8) % 2 == 0 and WATER or FOAM, 0.4, "FX_Ring")
			end
			if k > 0.35 and every(t, dt, 14) then
				kit.crackle(spotZ + V(0, 2.4, 1.2), 4.5, GOLD, 2, 0.45)
				FX.Shake(0.4)
			end
			cam(spotC + V(3 + k * 2, 2.8, 12.5 + k * 1.5), spotC + V(1 + k * 2.6, 3.7, 0), 52, 4 - k * 4)
		end)
		for _, draw in stream do
			draw()
		end
		local water, thunder = wyrm(c, WATER, FOAM, hex("7FD8E8")), wyrm(c, GOLD, FLASH, RUST)
		local pool = { hoop(c, NAVY, 0, "FX_Shock"), hoop(c, WATER, 0) }
		FX.Sound("boom", 0.45, 1.5)
		FX.Sound("water", 0.55, 1.8)
		FX.Sound("thunder", 0.7, 1.4)
		FX.Mood(hex("88B8D0"), -0.28, 0.2, -0.05)
		FX.Shake(1.2)
		local back = st - V(0, 0, 6.5)
		local function coil(side: number): (number) -> Vector3 -- two strands of one rope, standing up out of the road
			return function(s)
				local a = s * 1.05 * pi + side * pi
				local r = 4.6 + math.max(0, s - 2.6) * 2.4
				return back + V(cos(a) * r, -5 + s * 5.4, sin(a) * r * 0.7 + math.max(0, s - 2.2) * 3)
			end
		end
		run(c, 3.05, function(k, dt, t) -- two dragons, one rope
			for i, a in { calm, sleeper } do
				stand(a)
				local s = i == 1 and -1 or 1
				face(a.pose, "Open", "Open")
				a.pose.cf = body((i == 1 and spotC or spotZ) + V(0, 0, 1), pi - s * 0.2, a.pose.scale)
				a.pose.swords = 1
				a.pose.rh = hold(V(1.35, 0.7 + 0.2 * sin(t * 3), -0.5), V(0.25, 0.95, -0.15))
			end
			local rise = out(k * 1.25, 2)
			water(coil(0), 3.15 * rise + 0.05 * sin(t * 6), 0.145, 1.35, 0.15 + 0.55 * seg(k, 0.45, 0.7))
			thunder(coil(1), 3.3 * rise + 0.05 * cos(t * 6), 0.145, 1.35, 0.15 + 0.55 * seg(k, 0.5, 0.75))
			pool[1](CFrame.new(back + V(0, 0.25, 0)), 9 * out(k * 3))
			pool[2](CFrame.new(back + V(0, 0.35, 0)) * A(0, t * 3, 0), (7 + sin(t * 8) * 0.6) * out(k * 3))
			if k > 0.5 and c.once("roar") then
				FX.Sound("thunder", 0.5, 1.8)
				FX.ImpactFrame(WATER)
				FX.SpeedLines(0.5, FOAM)
				FX.Shake(1.25)
			end
			if every(t, dt, 11) then
				FX.Puffs(back + V(rng:NextNumber(-6, 6), 0.6, 2), 2, 4, 1.2, FOAM, 0.5, 5)
				kit.crackle(back + V(0, 4 + k * 8, 2), 7, GOLD, 2, 0.5)
				FX.Shake(0.4)
			end
			cam(st + V(-4 + k * 6, 2 + k, 15.5 + k * 2.5), st + V(0, 5.5 + k * 2.6, -3), 62, -5 + k * 6)
		end)
		pool[1]()
		pool[2]()
		-- up the street along the water the server will leave there
		local wake = ribbon(c, WATER, 30)
		local top, foot0 = -26, math.min(st.Z + 4, Fusion.RIVER_REACH)
		local function river(z: number): Vector3
			return V(ORIGIN.X + (Fusion.River(z - ORIGIN.Z)) * (z > top and 1 or 0), FLOOR, z)
		end
		local function strand(side: number): (number) -> Vector3
			return function(s) -- s: studs up the street
				local z = foot0 - s
				local a = s * 0.3 + side * pi
				if z > top then
					return river(z) + V(cos(a) * 2.6, 5 + sin(a) * 2.4, 0)
				end
				local e = math.clamp((top - z) / (top - FRONT.Z + 14), 0, 1)
				return (river(top + 0.01) + V(cos(a) * 2.6, 5 + sin(a) * 2.4, 0)):Lerp(BOSS + V(0, 0, 3), e)
			end
		end
		local far = foot0 - top + 13
		FX.SpeedLines(1, FOAM)
		FX.Sound("lunge", 0.45, 2)
		FX.Sound("water", 0.7, 1.7)
		run(c, c.data.HitAt, function(k, dt, t)
			local go = lerp(5, far, inn(k, 1.35))
			water(strand(0), go, 1.35, 1.5, 0.7)
			thunder(strand(1), go + 1.5, 1.35, 1.5, 0.7)
			wake(function(u)
				return river(lerp(foot0, top, u)) + V(0, 0.35, 0)
			end, math.min(1, go / (foot0 - top)), 0, 3.4)
			for i, a in { calm, sleeper } do -- each rides his own
				stand(a)
				local p = a.pose
				face(p, "Open", "Open")
				local line = strand(i - 1)
				local at = line(go - 4.5)
				local ahead = line(go - 2)
				p.cf = CFrame.lookAt(at + V(0, 3.6, 0), ahead + V(0, 3.6, -0.01)) * A(rad(-14), 0, 0)
				p.swords = 1
				p.rh = hold(V(1.2, 0.6, -0.8), V(0.2, 0.6, -0.8))
				p.lh = reach(-1.45, 0.3, 0.3)
			end
			local z = foot0 - math.min(go, foot0 - top)
			if every(t, dt, 15) then
				local at = river(z)
				FX.Bolt(at + V(rng:NextNumber(-2, 2), 6, 0), at + V(rng:NextNumber(-13, 13), 0.6, rng:NextNumber(-5, 5)), floor(t * 15) % 2 == 0 and GOLD or FLASH, 0.22, 2, 0.7)
				FX.Puffs(at + V(0, 0.8, 1), 3, 6, 1.5, FOAM, 0.5, 4)
				FX.Sound("zap", 1 + k * 0.4, 0.8)
				FX.Shake(0.5 + k * 0.2)
			end
			local nose = strand(1)(go + 1.5)
			if k < 0.5 then -- ahead of them, eye to eye; then from behind, into him
				cam(V(-15 + k * 6, FLOOR + 6.5, nose.Z - 15 + k * 6), nose + V(1, 0.5, 4), 60, 7 - k * 8)
			else
				cam(V(-19 + k * 6, FLOOR + 18 - k * 2, z + 27 - k * 5), V(0, FLOOR + 5 + k * 2, lerp(z - 5, BOSS.Z, 0.35)), 66, 6 - k * 11)
			end
		end)
		water()
		thunder()
		for i = 1, 4 do
			FX.Bolt(FRONT + V((i - 2.5) * 7, 24, 0), FRONT + V((i - 2.5) * 2, -4, 2), i % 2 == 0 and GOLD or FLASH, 0.4, 3, 1.1)
		end
		FX.Sound("thunder", 0.6, 1.8)
		wave(V(0, FLOOR, BOSS.Z + 10), 28, WATER)
		finish(hex("40B8D8"))
		scatter(c, function(k)
			wake(function(u)
				return river(lerp(foot0, top, u)) + V(0, 0.35, 0)
			end, 1, 0, 3.4 * (1 - inn(k) * 0.4))
		end)
	end)

	return scenes
end
