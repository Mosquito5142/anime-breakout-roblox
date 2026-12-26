--!strict
-- Cutscenes of the F technique, for one to four heroes at once. SkillShow runs them; c.crew holds everybody
-- who takes part: { rig, pose, home = the ground under their ball, hero }. They meet in the open part of the
-- street and each one ends back over their own ball. c.beats: the seconds at which the server's hits land.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FRONT = Vector3.new(BOSS.X, FLOOR + 8, BOSS.Z + 8) -- where a body meets the boss
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local hex = Color3.fromHex
local WHITE, INK, GOLD = Color3.new(1, 1, 1), hex("120C1E"), hex("FFD75A")
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local prop, statue, blaze, crackle, face, foot, every = kit.prop, kit.statue, kit.blaze, kit.crackle, kit.face, kit.foot, kit.every
	local scenes: { [string]: (any) -> () } = {}

	local function cam(from: Vector3, to: Vector3, fov: number, roll: number?)
		CameraRig.Look(from, to, fov, roll or 0)
	end
	local function who(c: any, id: string): any
		for _, a in c.crew do
			if a.hero.Id == id then
				return a
			end
		end
		return c.crew[1]
	end
	local function stand(a: any)
		local p = a.pose
		p.squash, p.limb, p.fist, p.fire, p.swords, p.armWidth, p.point = Vector3.one, 1, 1, 0, 0, 0.13, false
		p.rh, p.lh = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
		p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
	end
	local function mote(at: Vector3, color: Color3, size: number)
		FX.Fade(FX.Ball(at, size, color, 0.25), 0.32, { Size = V(0.1, 0.1, 0.1) })
	end
	-- fist first at something
	local function lunge(a: any, at: Vector3, to: Vector3)
		local p = a.pose
		face(p, "Open", "Open")
		p.cf = CFrame.lookAt(at, to + V(0, 0, 0.001)) * A(rad(-30), 0, 0)
		p.squash = V(0.92, 0.92, 1.16)
		p.rf, p.lf = foot(0.38, -1.3, 0.7, -50), foot(-0.38, -1.2, 0.95, -60)
		if a.hero.Id == "TriplePirate" then
			p.swords, a.rig.bandana = 3, true
			p.rh, p.lh = reach(-0.35, 0.7, -1.3, 0, 55), reach(0.35, 0.7, -1.3, 0, -55)
		else
			p.fist, p.fire = 1.6, 1.1
			p.rh, p.lh = reach(0.4, 0.7, -1.6, 45), reach(-1.25, -0.4, 0.7)
		end
	end
	local function blow(color: Color3, size: number)
		FX.Star(CFrame.new(FRONT + V(rng:NextNumber(-3, 3), rng:NextNumber(-2, 3), 1)), 4 * size, WHITE, 0.3)
		FX.Ring(CFrame.new(FRONT) * A(pi / 2, 0, 0), 2, 9 * size, color, 0.4)
		FX.Cut(CFrame.new(FRONT) * A(0, 0, rng:NextNumber(-0.9, 0.9)), 14 * size, color, 0.3, 0.7 * size)
		FX.Burst(FRONT, "spark", math.floor(24 * size), WHITE, color, 44, 2, 0.6)
		FX.Sound("boom", 1.35 - size * 0.25, 0.8 + size * 0.4)
		FX.Shake(0.8 * size)
	end
	local function finish(color: Color3)
		FX.ImpactFrame(color)
		FX.Flash(WHITE, 0.8, 0.35)
		blow(color, 2.4)
		FX.Ring(V(0, FLOOR + 0.4, BOSS.Z + 8), 3, 40, color, 0.9)
		FX.Puffs(V(0, FLOOR + 1, BOSS.Z + 9), 12, 20, 3.4, hex("E8E0EC"), 1, 5)
		FX.Mood()
	end
	-- everybody jumps from their own ball to a spot of the stage. yaw: which way each one looks on landing
	local function gather(c: any, untilT: number, spots: { Vector3 }, yaws: { number })
		local st = c.pos
		FX.Sound("jump", 0.8, 1.2)
		run(c, untilT, function(k, dt, t)
			for i, a in c.crew do
				stand(a)
				local p = a.pose
				face(p, "Open", "Grin")
				local at = a.home:Lerp(spots[i], smooth(k))
				p.cf = body(at, lerp(0, yaws[i], smooth(k)), p.scale, sin(k * pi) * 7)
				if every(t, dt, 26) then
					mote(p.cf.Position, a.hero.Color, 2)
				end
			end
			cam(st + V(4 - k * 4, 8 - k * 3, 23 - k * 4), st + V(0, 4.5, 0), 62, 3 - 3 * k)
		end)
		for i, a in c.crew do
			FX.Ring(spots[i] + V(0, 0.3, 0), 1, 7, a.hero.Color, 0.4)
		end
		FX.Sound("land", 0.8, 1.2)
	end

	------------------------------------------------------------------ the shared middle: several heroes become one ball
	-- one sphere with a face for everybody in it; two faces sit side by side, so that one look shows both
	local function giant(c: any, at: Vector3, scale: number, yaw: number)
		local n = #c.crew
		for i, a in c.crew do
			local p = a.pose
			face(p, "Open", "Grin")
			p.scale, p.squash, p.limb, p.fire, p.fist, p.swords, p.armWidth = scale, Vector3.one, 0.66, 0, 1, 0, 0.1
			p.rh, p.lh = reach(1.0, -0.62, -0.62), reach(-1.0, -0.62, -0.62)
			p.rf, p.lf = foot(0.4, -1.1, -0.35, 30), foot(-0.4, -1.1, -0.35, 30)
			local turn = n == 2 and (i - 1.5) * 1.2 or (i - 1) * 2 * pi / n
			p.cf = CFrame.new(at) * A(0, yaw + turn, 0) * CFrame.new(0, 0, (n > 2 and -0.42 or -0.9) * scale)
		end
	end
	local function halo(c: any): (Vector3, number, number) -> ()
		local rings = {}
		for i = 1, 2 do
			local m = keep(c, FX.Mesh("FX_Ring", CFrame.new(0, -120, 0), 1, i == 1 and c.data.Color or WHITE, 0.1))
			rings[i] = { m = m, base = m.Size }
		end
		return function(at: Vector3, r: number, t: number)
			for i, q in rings do
				local w = math.max(0.02, r * (1.5 + i * 0.16))
				q.m.Size = q.base * V(w, 4, w)
				q.m.CFrame = CFrame.new(at) * A(0.35 * sin(t * 3 + i), t * 4, 0.4 * cos(t * 2.4 + i * 2))
			end
		end
	end
	local function merge(c: any, untilT: number, peak: Vector3) -- a spiral of everybody, tighter and faster
		local n = #c.crew
		local from = {}
		for i, a in c.crew do
			from[i] = a.pose.cf.Position
		end
		FX.Sound("wind", 0.7, 1.4, untilT - (os.clock() - c.t0))
		run(c, untilT, function(k, dt, t)
			local r = lerp(8, 0.6, inn(k, 1.6))
			for i, a in c.crew do
				stand(a)
				local p = a.pose
				face(p, k > 0.75 and "Shut" or "Open", "Smirk")
				local ang = (i - 1) * 2 * pi / n + inn(k, 1.7) * 17
				local orbit = V(c.pos.X, lerp(FLOOR + 5, peak.Y, smooth(k)), c.pos.Z) + V(cos(ang) * r, 0, sin(ang) * r)
				local at = from[i]:Lerp(orbit, math.min(1, k * 3.5))
				p.cf = CFrame.new(at) * A(0, -ang, 0) * A(rad(-20), 0, 0)
				if every(t, dt, 40) then
					mote(at, a.hero.Color, 2.6)
				end
			end
			if every(t, dt, 12) then
				FX.Shake(0.3 + k * 0.8)
			end
			cam(c.pos + V(0, 3 + k * 3, 21), V(c.pos.X, lerp(FLOOR + 5, peak.Y, smooth(k)), c.pos.Z), 60, k * 6)
		end)
		FX.Flash(WHITE, 1, 0.35)
		FX.ImpactFrame(c.data.Color)
		for _, a in c.crew do
			FX.Ring(CFrame.new(peak) * A(pi / 2, 0, 0), 2, rng:NextNumber(13, 20), a.hero.Color, 0.6)
		end
		FX.Burst(peak, "spark", 60, WHITE, c.data.Color, 60, 2.6, 0.8)
		FX.Sound("boom", 0.6, 1.8)
		FX.Shake(2.2)
	end
	local function reveal(c: any, untilT: number, peak: Vector3, size: number, ring: any) -- turns so that every face gets its look into the lens
		local n = #c.crew
		run(c, untilT, function(k, _, t)
			local pop = 1 + math.exp(-k * 7) * sin(k * 26) * 0.25
			local yaw = n == 2 and pi + out(k * 1.7) * 2 * pi + 0.2 * sin(k * 5) or pi + smooth(k) * 2 * pi * (1 - 1 / (2 * n))
			giant(c, peak, size * pop, yaw)
			ring(peak, size, t)
			cam(peak + V(sin(k * 2 - 1) * 5, 0.5 + k, size * (n == 2 and 4.6 or 3.4) - k * 2), peak, 56, 5 - k * 10)
		end)
	end
	local function dive(c: any, peak: Vector3, size: number, ring: any)
		FX.SpeedLines(0.7, c.data.Color)
		FX.Sound("lunge", 0.45, 1.8)
		run(c, c.data.HitAt, function(k, dt, t)
			local go = inn(seg(k, 0.25, 1), 2)
			local at = (peak + V(0, 2 * out(seg(k, 0, 0.3)), 3 * out(seg(k, 0, 0.3)))):Lerp(FRONT, go)
			giant(c, at, size, t * 26)
			ring(at, size, t * 2)
			if every(t, dt, 34) then
				mote(at, c.crew[1 + math.floor(t * 34) % #c.crew].hero.Color, size * 1.6)
			end
			cam(peak + V(9, 2 - go * 3, 17 - go * 9), at:Lerp(BOSS, 0.4), 64, -6 * go)
		end)
		finish(c.data.Color)
	end
	-- thrown clear of the hit, everybody comes down where their ball is
	local function scatter(c: any, more: ((number, number) -> ())?)
		local from, sizes = {}, {}
		for i, a in c.crew do
			from[i], sizes[i] = a.pose.cf.Position, a.pose.scale
		end
		run(c, c.data.Duration, function(k, _, t)
			for i, a in c.crew do
				stand(a)
				local p = a.pose
				local j = smooth(seg(k, 0, 0.85))
				face(p, k > 0.5 and "Happy" or "Open", "Grin")
				p.scale = lerp(sizes[i], a.size, out(seg(k, 0, 0.45)))
				local at = from[i]:Lerp(a.home + V(0, 1.645 * a.size, 0), j)
				p.cf = CFrame.new(at + V(0, sin(j * pi) * 9, 0)) * A(-j * 2 * pi, 0, 0)
			end
			if more then
				more(k, t)
			end
			cam(V(10 - k * 4, FLOOR + 15 + k * 6, 27 + k * 5), V(0, FLOOR + 4, -10), 66, 3 * (1 - k))
		end)
	end

	------------------------------------------------------------------ 1: the hero's own three skills in one breath
	function scenes.Solo(c)
		local a = c.crew[1]
		local p, home = a.pose, a.home
		local q, e, r = a.hero.Skills.Q.Color, a.hero.Skills.E.Color, a.hero.Skills.R.Color
		FX.Mood(q, 0, 0.2)
		stand(a)
		run(c, c.beats[1], function(k, dt, t) -- a look over the shoulder, then he is gone
			if k < 0.5 then
				stand(a)
				face(p, "Open", "Smirk")
				p.cf = body(home, pi - 0.5, p.scale, 0, rad(8 * out(k * 2)))
				cam(home + V(2.5, 3.2, 9.5 - k * 3), home + V(0, 3.3, 0), 48, 4)
				return
			end
			if c.once("go") then
				FX.SpeedLines(0.4, q)
				FX.Sound("lunge", 1.1)
			end
			local at = (home + V(0, 4, 0)):Lerp(FRONT, inn(seg(k, 0.5, 1), 1.5))
			lunge(a, at, BOSS)
			if every(t, dt, 40) then
				mote(at, q, 3)
			end
			cam(home + V(8, 7, 13), at:Lerp(BOSS, 0.4), 62, -4)
		end)
		blow(q, 1.2)
		FX.Mood(e, 0, 0.15)
		local wind = keep(c, FX.Mesh("FX_Tornado", CFrame.new(0, -120, 0), 1, e, 0.25))
		local windBase = wind.Size
		run(c, c.beats[2], function(k, dt, t) -- circles the boss, winding a storm round it
			local ang = pi / 2 + out(k, 1.4) * pi * 3
			local rr = lerp(11, 9, k)
			local at = V(BOSS.X + cos(ang) * rr * 1.5, FLOOR + 5 + k * 9, BOSS.Z + 6 + sin(ang) * rr * 0.6)
			lunge(a, at, at + V(-sin(ang), 0.1, cos(ang)) * 5)
			wind.Size = windBase * V(11 * out(k), 17 * out(k) + 0.1, 11 * out(k))
			wind.CFrame = CFrame.new(BOSS.X, FLOOR + wind.Size.Y / 2, BOSS.Z + 3) * A(0, -t * 19, 0)
			if every(t, dt, 40) then
				mote(at, e, 3.2)
			end
			if every(t, dt, 10) then
				FX.Slash(CFrame.lookAt(at, BOSS), 6, e, 0.25)
				FX.Sound("slash", 0.9 + k * 0.5, 0.7)
			end
			cam(V(-13 + k * 8, FLOOR + 6 + k * 4, BOSS.Z + 30), V(BOSS.X, FLOOR + 8, BOSS.Z), 62, 6 - k * 8)
		end)
		wind.Transparency = 1
		blow(e, 1.5)
		FX.Mood(r, -0.15, 0.12, -0.1)
		local sky = V(BOSS.X, FLOOR + 27, BOSS.Z + 21)
		local charge = kit.orb(c, r, 1)
		run(c, c.beats[3], function(k, dt, t) -- up, everything into one hand, straight down
			if k < 0.6 then
				local j = k / 0.6
				stand(a)
				face(p, "Open", "Open")
				local at = FRONT:Lerp(sky, out(j))
				p.cf = CFrame.new(at) * A(0, pi - 0.3, 0) * A(rad(-12), 0, 0)
				p.rh, p.lh = reach(0.75, 1.55, -0.2), reach(-1.4, 0.1, -0.3)
				charge(at + V(-1, 5.5, 0) , 0.6 + out(j) * 5)
				if every(t, dt, 20) then
					crackle(at + V(-1, 5.5, 0), 5, r, 2)
				end
				cam(sky + V(4, -4, 13), sky + V(0, 1.5, 0), 56, -6)
				return
			end
			if c.once("dive") then
				FX.SpeedLines(0.4, r)
				FX.Sound("lunge", 0.5, 1.6)
			end
			local at = sky:Lerp(FRONT, inn(seg(k, 0.6, 1), 1.7))
			lunge(a, at, BOSS)
			charge(at:Lerp(BOSS, 0.12) + V(0, -1, 0), 5.6)
			cam(V(-12, FLOOR + 7, BOSS.Z + 32), at:Lerp(BOSS, 0.5), 62, 5)
		end)
		charge(V(0, -90, 0), 0.1)
		finish(r)
		scatter(c)
	end

	------------------------------------------------------------------ 2: any two
	local QUARTER = 3 * pi / 4 -- half towards the partner, half towards the lens
	function scenes.Duo(c)
		local st = c.pos
		FX.Mood(hex("C4BEDC"), 0, 0.3)
		gather(c, 0.7, { st - V(5, 0, 0), st + V(5, 0, 0) }, { -QUARTER, QUARTER })
		run(c, 1.35, function(k) -- knuckles
			for i, a in c.crew do
				local s = i == 1 and -1 or 1
				stand(a)
				local p = a.pose
				local j = out(seg(k, 0.15, 0.6))
				face(p, "Open", "Grin")
				p.cf = body(st + V(s * (5 - j * 1.3), 0, 0), s * lerp(QUARTER, pi / 2 + 0.7, j), p.scale)
				local hand = p.cf:PointToObjectSpace(st + V(s * 0.55, 3.6, 0.6)) / p.scale
				if i == 1 then
					p.rh = reach(1.28, -0.3, -0.25):Lerp(CFrame.new(hand), j)
				else
					p.lh = reach(-1.28, -0.3, -0.25):Lerp(CFrame.new(hand), j)
				end
			end
			if k > 0.45 and c.once("bump") then
				FX.Star(CFrame.new(st + V(0, 3.6, 1.2)), 4, WHITE, 0.35)
				FX.Ring(CFrame.new(st + V(0, 3.6, 0)) * A(pi / 2, 0, 0), 1, 9, c.crew[1].hero.Color, 0.5)
				FX.Ring(CFrame.new(st + V(0, 3.6, 0.3)) * A(pi / 2, 0, 0), 1, 6, c.crew[2].hero.Color, 0.5)
				FX.Sound("land", 0.6, 1.8)
				FX.Shake(1)
			end
			cam(st + V(0, 4, 14 - k * 3), st + V(0, 3.6, 0), 50)
		end)
		local peak = st + V(0, 14, 0)
		local ring = halo(c)
		merge(c, 2.2, peak)
		reveal(c, 3.35, peak, 5, ring)
		dive(c, peak, 5, ring)
		ring(V(0, -90, 0), 0.1, 0)
		scatter(c)
	end

	------------------------------------------------------------------ 3 and 4: one after another, then all as one
	function scenes.Team(c)
		local st = c.pos
		local n = #c.crew
		local podium = st + V(0, 5, 0)
		FX.Mood(hex("C4BEDC"), 0, 0.2)
		local function wait(i: number) -- out of the picture, behind the lens
			local p = c.crew[i].pose
			stand(c.crew[i])
			p.cf = body(st + V((i - (n + 1) / 2) * 7, 0, 22), 0, p.scale)
		end
		for i, a in c.crew do
			local color = a.hero.Color
			FX.Flash(color, 0.35, 0.2)
			FX.Sound("draw", 0.8 + i * 0.12, 1)
			run(c, c.beats[i], function(k, dt, t)
				for j = 1, n do
					if j ~= i then
						wait(j)
					end
				end
				local p = a.pose
				local s = i % 2 == 0 and -1 or 1
				if k < 0.5 then -- the face
					stand(a)
					face(p, "Open", "Grin")
					p.cf = CFrame.new(podium + V(s * (1 - out(k * 3)) * 7, 0, 0)) * A(0, pi - s * 0.35, 0) * A(0, 0, s * rad(8))
					p.rh, p.lh = reach(1.35, 0.35, -0.5, 30), reach(-1.35, 0.1, -0.4)
					if c.once("ring" .. i) then
						FX.Ring(CFrame.new(podium - V(0, 0, 3)) * A(pi / 2, 0, 0), 2, 12, color, 0.6)
						FX.SpeedLines(0.35, color)
					end
					cam(podium + V(s * 1.5, 0.6, 9 - k * 2), podium + V(0, 0.2, 0), 50, s * 5)
					return
				end
				if c.once("go" .. i) then
					FX.Sound("lunge", 0.8 + i * 0.1, 1.2)
				end
				local j = inn(seg(k, 0.5, 1), 1.4)
				local at = podium:Lerp(FRONT, j) + V(s * sin(j * pi) * 7, sin(j * pi) * 3, 0)
				lunge(a, at, BOSS)
				if every(t, dt, 40) then
					mote(at, color, 3.2)
				end
				cam((podium + V(-s * 7, 4, 13)):Lerp(FRONT + V(-s * 9, 5, 17), j * 0.7), at:Lerp(BOSS, 0.5), 62, -s * 4)
			end)
			blow(color, 1.3)
		end
		local from = c.beats[n]
		local peak = st + V(0, 15, 0)
		local ring = halo(c)
		merge(c, from + 0.95, peak)
		reveal(c, c.data.HitAt - 0.7, peak, 6, ring)
		dive(c, peak, 6, ring)
		ring(V(0, -90, 0), 0.1, 0)
		scatter(c)
	end

	------------------------------------------------------------------ RubberCaptain + TriplePirate: nine blades on the end of a giant fist
	function scenes.NineSwordFist(c)
		local st = c.pos
		local captain, pirate = who(c, "RubberCaptain"), who(c, "TriplePirate")
		local first = c.crew[1] == captain
		local lp, zp = captain.pose, pirate.pose
		local green = pirate.hero.Color
		local spotL, spotZ = st - V(5, 0, 0), st + V(5, 0, 0)
		FX.Mood(hex("A8C8B4"), -0.2, 0.3, -0.1)
		gather(c, 0.7, first and { spotL, spotZ } or { spotZ, spotL }, first and { -QUARTER, QUARTER } or { QUARTER, -QUARTER })
		if not first then
			spotL, spotZ = spotZ, spotL
		end
		local blades = {}
		for i = 1, 6 do
			blades[i] = prop(c, i % 3 == 0 and "Sword_BladeM" or i % 3 == 1 and "Sword_BladeR" or "Sword_BladeL")
		end
		-- the six extra swords stand in a ring around `cf`, points along its front
		local function fan(cf: CFrame, r: number, size: number, tilt: number)
			for i, set in blades do
				set(cf * A(0, 0, i / 6 * 2 * pi) * CFrame.new(0, r, -size * 0.9) * A(rad(-tilt), 0, 0) * FX.FLIP, size)
			end
		end
		captain.rig:SetForm("RubberAwakened")
		FX.Puffs(spotL + V(0, 2, 0), 7, 7, 1.6, WHITE, 0.6, 3)
		FX.Sound("boom", 0.8, 1)
		run(c, 1.6, function(k, dt, t) -- one laughs, the other draws nine
			stand(captain)
			stand(pirate)
			face(lp, "Happy", "Grin")
			lp.cf = body(spotL, pi + sin(t * 14) * 0.15, lp.scale, math.abs(sin(t * 14)) * 0.8)
			lp.rh, lp.lh = reach(1.4, 0.7, -0.2), reach(-1.4, 0.7, -0.2)
			face(zp, "Open", "Smirk")
			pirate.rig.bandana, zp.swords = true, 3
			zp.cf = body(spotZ, pi, zp.scale, 0, rad(-6))
			zp.rh, zp.lh = reach(1.4, 0.1, -0.6, 20, -30), reach(-1.4, 0.1, -0.6, 20, 30)
			fan(CFrame.new(spotZ + V(0, 3.6, -1.6)) * A(rad(90), 0, 0) * A(rad(-90), pi, 0), 0.6 + out(k) * 2.6, 0.2 + out(k) * 1.2, 68)
			if every(t, dt, 11) then
				FX.Sound("draw", 0.9 + k * 0.6, 0.8)
			end
			cam(st + V(0, 3.2, 15 - k * 2), st + V(0, 4.2, 0), 54, -3 + k * 6)
		end)
		local fist = prop(c, "GiantFist")
		local cone = keep(c, FX.Mesh("FX_Tornado", CFrame.new(0, -120, 0), 1, green, 0.35))
		local coneBase = cone.Size
		local tip = st + V(0, 8, -5)
		local feet = st + V(0, 0, 3)
		local function throw(zoroAt: Vector3, fistAt: Vector3, size: number, spin: number, t: number)
			local aim = CFrame.lookAt(zoroAt, BOSS)
			face(zp, "Open", "Open")
			zp.swords, pirate.rig.bandana = 3, true
			zp.cf = aim * A(0, 0, spin) * A(rad(-70), 0, 0)
			zp.rh, zp.lh = reach(0.5, 1.35, -0.5, 80), reach(-0.5, 1.35, -0.5, 80)
			fan(aim * A(0, 0, spin * 1.3), 2.6, 1.7, -14)
			cone.Size = coneBase * V(4.6, 7, 4.6)
			cone.CFrame = aim * CFrame.new(0, 0, -1.5) * A(rad(90), 0, 0) * A(0, t * 24, 0)
			local f = CFrame.lookAt(fistAt, zoroAt - V(0, 0, 0.01))
			fist(f * FX.FLIP, size)
			lp.rh = CFrame.new(lp.cf:PointToObjectSpace((f * CFrame.new(0, 0, 1.7 * size)).Position) / lp.scale)
			lp.armWidth = 0.34
		end
		run(c, 3.15, function(k, dt, t) -- the arm goes back a whole street; the drill winds up in front of it
			stand(captain)
			stand(pirate)
			face(lp, "Open", "Grin")
			lp.cf = body(feet, 0.5 * out(k), lp.scale, 0, rad(10 * k))
			lp.lh = reach(-0.7, 0.2, -1.3)
			local at = (spotZ + V(0, 4, 0)):Lerp(tip, out(k * 2.4)) + V(0, sin(math.min(1, k * 2.4) * pi) * 4, 0)
			throw(at, st + V(1.5 + k * 1.5, 7 + k * 2, 6 + out(k) * 9), 0.6 + out(k) * 3.2, inn(k, 1.6) * 34, t)
			if every(t, dt, 13) then
				FX.Sound("slash", 0.8 + k, 0.5)
				FX.Shake(0.2 + k * 0.5)
			end
			cam(st + V(-27 + k * 3, 8, 2), st + V(0, 6.5, 2.5), 62, -5)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- contact, and the whole thing leaves
			stand(captain)
			stand(pirate)
			face(lp, "Open", "Open")
			lp.cf = body(feet, 0.5 - 0.9 * out(k * 3), lp.scale, 0, rad(-14))
			local go = inn(seg(k, 0.3, 1), 1.7)
			local at = tip:Lerp(FRONT, go)
			local back = st + V(3, 9, 15)
			throw(at, k < 0.3 and back:Lerp(tip + V(0, 0, 6), inn(k / 0.3)) or at + V(0, 0, 6), 3.8, 34 + t * 30, t)
			if k > 0.3 and c.once("push") then
				FX.Star(CFrame.new(tip + V(0, 0, 3)), 7, WHITE, 0.3)
				FX.Ring(CFrame.new(tip) * A(pi / 2, 0, 0), 2, 14, green, 0.4)
				FX.SpeedLines(0.7, hex("D8FFE8"))
				FX.Sound("boom", 0.7, 1.6)
				FX.Shake(1.8)
			end
			if go > 0 and every(t, dt, 34) then
				mote(at, green, 4)
			end
			cam(st + V(-24 + go * 4, 9 + go * 3, 3 - go * 14), at:Lerp(BOSS, 0.3), 64, 6 - go * 10)
		end)
		finish(green)
		fist(CFrame.new(0, -120, 0), 0.1)
		cone.Transparency = 1
		fan(CFrame.new(0, -120, 0), 1, 0.1, 0)
		scatter(c)
		captain.rig:SetForm("RubberCaptain")
	end

	------------------------------------------------------------------ Leaf Village + CrimsonAvenger: a fox spirit orb for an arrowhead
	function scenes.FoxSpiritArrow(c)
		local st = c.pos
		local fox, avenger = who(c, "FoxRascal"), who(c, "CrimsonAvenger")
		local np, sp = fox.pose, avenger.pose
		local violet, orange = hex("8A4DFF"), hex("FFA52E")
		local spotN, spotS = st + V(-6, 0, 0), st + V(6, 0, 0)
		local first = c.crew[1] == fox
		FX.Mood(hex("A894D0"), -0.3, 0.35, -0.15)
		gather(c, 0.7, first and { spotN, spotS } or { spotS, spotN }, { 0, 0 })
		local fox, giantS = prop(c, "P_Fox", orange, 0.12), prop(c, "P_CrimsonArmor", violet, 0.38)
		local auraN, auraS = blaze(c, hex("FF7823"), hex("FFE27A"), 0.62), blaze(c, violet, hex("C9A6FF"), 0.66)
		local bow = prop(c, "FX_Slash", hex("C9A6FF"), 0.05, true)
		local shaft = keep(c, FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), WHITE, 0))
		local glow = keep(c, FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), violet, 0.5))
		local bomb = kit.orb(c, hex("6A2AB8"), 1)
		local headN, chest = st + V(-10, 12, 7), st + V(8, 12, 8)
		local grip = st + V(0, 12, -5)
		local function beasts(up: number, t: number, flame: number?)
			local fl = up * (flame or 1)
			fox(CFrame.new(headN - V(0, (1 - up) * 15, 0)) * A(rad(6 * sin(t * 3)), rad(-12), 0), 1.35 * math.max(0.01, up))
			giantS(CFrame.new(chest - V(0, (1 - up) * 15, 0)) * A(0, rad(8), 0), 1.3 * math.max(0.01, up))
			auraN(spotN + V(0, 0, 3), 5 * fl, 7 * fl, t)
			auraS(spotS + V(0, 0, 3), 5 * fl, 7 * fl, t)
		end
		local function arrow(nock: Vector3, to: Vector3, len: number, head: number, t: number)
			local look = CFrame.lookAt(nock, to)
			shaft.Size, shaft.CFrame = V(0.8, 0.8, len), look * CFrame.new(0, 0, -len / 2)
			glow.Size, glow.CFrame = V(2, 2, len) * (1 + 0.1 * sin(t * 40)), shaft.CFrame
			bomb((look * CFrame.new(0, 0, -len)).Position, head)
		end
		FX.Sound("boom", 0.45, 1.6)
		FX.Shake(1.4)
		run(c, 1.65, function(k, dt, t) -- the fox and the warrior stand up behind them
			for _, a in c.crew do
				stand(a)
			end
			face(np, "Open", "Open")
			face(sp, "Open", "Smirk")
			np.cf, sp.cf = body(spotN, 0, np.scale, k), body(spotS, 0, sp.scale, k)
			np.rh, np.lh = reach(1.4, 0.4, -0.4), reach(-1.4, 0.4, -0.4)
			beasts(out(k * 1.3), t)
			if every(t, dt, 12) then
				crackle(chest, 8, hex("C9A6FF"), 2, 0.3)
				FX.Shake(0.5)
			end
			cam(st + V(5 - k * 4, 4 + k * 4, -22), st + V(0, 6 + k * 3, 4), 66, 5 - k * 5)
		end)
		run(c, 3.2, function(k, dt, t) -- he bends the bow, the fox feeds the tip
			beasts(1, t)
			face(np, "Open", "Open")
			face(sp, "Open", "Smirk")
			np.cf, sp.cf = body(spotN, 0, np.scale, 1), body(spotS, 0.3, sp.scale, 1)
			np.rh, np.lh = reach(0.5, 1.2, -1), reach(-0.5, 1.2, -1)
			sp.lh, sp.rh = reach(-0.3, 0.4, -1.5), reach(1.3, 0.3, 0.2 + k * 0.6)
			local d = smooth(seg(k, 0.2, 0.95))
			bow(CFrame.new(grip) * A(0, 0, pi / 2) * FX.FLIP, V(9, 6, 7 + d * 3) * math.max(0.01, seg(k, 0, 0.2)))
			local nock = grip + V(0, 0, 3 + d * 8)
			arrow(nock, grip - V(0, 0, 30), 14 * seg(k, 0.1, 0.4) + 0.2, 0.3 + d * 5.5, t)
			if d > 0 and every(t, dt, 26) then
				local head = nock - V(0, 0, 14)
				local m = FX.Ball(headN + V(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), -6), 1.2, math.floor(t * 26) % 2 == 0 and hex("FF4A4A") or hex("6FD0FF"), 0)
				FX.Fade(m, 0.3, { CFrame = CFrame.new(head) }, "Quad", "In")
			end
			if every(t, dt, 9) then
				FX.Sound("wind", 0.8 + k * 0.7, 0.7, 0.3)
				FX.Shake(0.3 + d * 0.7)
			end
			cam(st + V(-25 + k * 4, 11, -17 + k * 6), st + V(0, 10, -3), 66, -6 + k * 3)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- held; loosed; the lane is gone
			beasts(1, t, 0) -- the lens looks right through where the flames were
			local go = inn(seg(k, 0.4, 1), 1.6)
			bow(CFrame.new(grip) * A(0, 0, pi / 2) * FX.FLIP, V(9, 6, 10 - math.min(1, go * 8) * 4))
			local nock = (grip + V(0, 0, 11)):Lerp(BOSS + V(0, 0, 20), go)
			arrow(nock, BOSS, 14, 5.8 + go * 3, t)
			if go > 0 then
				if c.once("loose") then
					FX.Sound("lunge", 0.4, 2)
					FX.SpeedLines(0.6, hex("E2CCFF"))
					FX.Shake(2.6)
				end
				if every(t, dt, 30) then
					mote(nock, orange, 3.4)
				end
			end
			cam(st + V(6, 17, 1 - go * 5), BOSS + V(0, 1, 6), 62, 5 - k * 5)
		end)
		finish(violet)
		bomb(V(0, -90, 0), 0.1)
		shaft.Transparency, glow.Transparency = 1, 1
		bow(CFrame.new(0, -120, 0), 0.1)
		scatter(c, function(k, t)
			beasts(1 - out(k * 1.6), t)
		end)
	end

	------------------------------------------------------------------ BlindfoldMage + CurseTyrant: two domains, one street
	function scenes.DomainClash(c)
		local st = c.pos
		local blindfold, tyrant = who(c, "BlindfoldMage"), who(c, "CurseTyrant")
		local gp, kp = blindfold.pose, tyrant.pose
		local purple, red = hex("9A35FF"), hex("E0202E")
		local spotG, spotK = st + V(-6, 0, 0), st + V(6, 0, 0)
		local first = c.crew[1] == blindfold
		FX.Mood(hex("B088B8"), -0.25, 0.3)
		gather(c, 0.7, first and { spotG, spotK } or { spotK, spotG }, { pi, pi })
		-- the picture splits down the middle: his side, the other's side
		local set: { BasePart } = {}
		local function piece(p: BasePart): BasePart
			table.insert(set, p)
			return keep(c, p)
		end
		local backZ = st.Z - 13
		local wallL, wallR = piece(FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), hex("2A1060"), 0)), piece(FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), hex("5E0A14"), 0))
		wallL.Material, wallR.Material = Enum.Material.SmoothPlastic, Enum.Material.SmoothPlastic
		local seam = piece(FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), WHITE, 0))
		local hole = piece(FX.Ball(V(0, -120, 0), 1, Color3.new(0, 0, 0), 0, Enum.Material.SmoothPlastic))
		local rim = piece(FX.Mesh("FX_Shock", CFrame.new(0, -120, 0), 1, hex("D8C8FF"), 0))
		local rimBase = rim.Size
		for i = 1, 26 do
			piece(FX.Ball(V(-rng:NextNumber(2, 34), FLOOR + rng:NextNumber(1, 30), backZ + 0.8), rng:NextNumber(0.15, 0.5), i % 3 == 0 and hex("8FC4FF") or WHITE, 1)).Name = "Star"
		end
		local shrine = statue(c, "CursedShrine")
		FX.Sound("boom", 0.4, 1.8)
		FX.Shake(1.8)
		run(c, 2.75, function(k, dt, t)
			local e = out(k * 2.6)
			wallL.Size, wallL.CFrame = V(44 * e, 60, 0.4), CFrame.new(-22 * e, FLOOR + 22, backZ)
			wallR.Size, wallR.CFrame = V(44 * e, 60, 0.4), CFrame.new(22 * e, FLOOR + 22, backZ)
			seam.Size, seam.CFrame = V(0.5 + 0.25 * sin(t * 50), 60, 0.5), CFrame.new(0, FLOOR + 22, backZ + 0.6)
			for _, p in set do
				if p.Name == "Star" then
					p.Transparency = 1 - e * (0.6 + 0.4 * sin(t * 5 + p.Position.X * 3))
				end
			end
			local eye = V(-13, FLOOR + 13, backZ + 3)
			hole.Size, hole.CFrame = V(7, 7, 7) * e, CFrame.new(eye)
			rim.Size, rim.CFrame = rimBase * V(6 * e, 3, 6 * e), CFrame.new(eye) * A(pi / 2 + 0.25, 0, 0) * A(0, t * 5, 0)
			shrine(CFrame.new(13, FLOOR + 8 - (1 - out(k * 1.8)) * 18, backZ + 6) * A(0, pi, 0), 0.6)
			for _, a in c.crew do
				stand(a)
			end
			local sign = smooth(seg(k, 0.1, 0.4))
			face(gp, "Open", "Smirk")
			gp.fold = sign
			gp.point = true
			gp.cf = body(spotG, pi - 0.25, gp.scale, 0.4 * sign)
			gp.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.35, 0.05, -1.35, 80), sign)
			face(kp, k < 0.35 and "Shut" or "Open", "Grin")
			kp.point = true
			kp.cf = body(spotK, pi + 0.25, kp.scale, 0.4 * sign)
			kp.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.17, -0.28, -1.22, 88, 0, 12), sign)
			kp.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-0.17, -0.28, -1.22, 88, 0, -12), sign)
			if every(t, dt, 12) then
				FX.Bolt(V(0, FLOOR + 0.5, backZ + 2), V(0, FLOOR + 26, backZ + 2), math.floor(t * 12) % 2 == 0 and purple or red, 0.2, 2.4, 0.6)
				FX.Shake(0.4)
			end
			cam(st + V(0, 4.6 - k, 17 - k * 3), st + V(0, 5.4, 0), 60)
		end)
		FX.Flash(WHITE, 1, 0.3)
		for _, p in set do
			p.Transparency = 1
		end
		shrine(CFrame.new(0, -200, 0), 0.1)
		gp.fold = 0
		local domes = {}
		for i, color in { purple, red } do
			domes[i] = { keep(c, FX.Ball(V(0, -120, 0), 1, color, 0.6)), keep(c, FX.Ball(V(0, -120, 0), 1, i == 1 and hex("14062E") or hex("2E0408"), 0, Enum.Material.SmoothPlastic)) }
		end
		local function dome(i: number, x: number, r: number, t: number)
			local at = V(x, FLOOR + 6, BOSS.Z + 4)
			domes[i][1].Size, domes[i][1].CFrame = V(r, r, r) * (1.06 + 0.02 * sin(t * 30 + i)), CFrame.new(at)
			domes[i][2].Size, domes[i][2].CFrame = V(r, r, r) * 0.9, CFrame.new(at)
		end
		run(c, c.data.HitAt, function(k, dt, t) -- and the boss stands exactly where they meet
			for i, a in { blindfold, tyrant } do
				stand(a)
				local s = i == 1 and -1 or 1
				local p = a.pose
				face(p, "Open", "Open")
				p.cf = body(i == 1 and spotG or spotK, s * 0.5 * (1 - k), p.scale, 0.6)
				p.rh, p.lh = reach(1.0, 0.5, -1.2 - k * 0.4), reach(-1.0, 0.5, -1.2 - k * 0.4)
			end
			local close = inn(k, 1.8)
			local r = 6 + out(k) * 18
			dome(1, lerp(-34, -10.5, close), r, t)
			dome(2, lerp(34, 10.5, close), r, t)
			if every(t, dt, 16) then
				local y = rng:NextNumber(1, 14)
				FX.Bolt(V(lerp(-22, -1, close), FLOOR + y, BOSS.Z + 13), V(lerp(22, 1, close), FLOOR + y + rng:NextNumber(-3, 3), BOSS.Z + 13), rng:NextNumber() < 0.5 and purple or red, 0.18, 2, 0.6)
				FX.Shake(0.4 + close * 1.4)
				FX.Sound("slash", 0.6 + k, 0.6)
			end
			cam(st + V(0, 9 + k * 2, 15 - k * 5), V(0, FLOOR + 6, BOSS.Z), 66, sin(k * 5) * 3)
		end)
		for i, d in domes do
			FX.Fade(d[1], 0.4, { Size = V(40, 40, 40) })
			d[2].Transparency = 1
			FX.Ring(V(0, FLOOR + 0.4 + i, BOSS.Z + 6), 4, 30 + i * 8, i == 1 and purple or red, 0.8)
		end
		finish(c.data.Color)
		scatter(c)
	end

	------------------------------------------------------------------ GreenHeir + GoldenChampion: the same punch, twice, at once
	function scenes.DoubleSmash(c)
		local st = c.pos
		local heir, might = who(c, "GreenHeir"), who(c, "GoldenChampion")
		local green, gold = heir.hero.Color, might.hero.Color
		local spots = { st + V(-4.5, 0, 0), st + V(4.5, 0, 0) }
		local pair = { heir, might }
		FX.Mood(hex("D8CC94"), -0.18, 0.3, -0.1)
		gather(c, 0.7, c.crew[1] == heir and spots or { spots[2], spots[1] }, { 0, 0 })
		local wind = {}
		for i = 1, 2 do
			local m = keep(c, FX.Mesh("FX_Tornado", CFrame.new(0, -120, 0), 1, i == 1 and green or gold, 0.7))
			wind[i] = { m = m, base = m.Size }
		end
		local function storm(r: number, t: number)
			for i, w in wind do
				local q = math.max(0.02, r)
				w.m.Size = w.base * V(q, q * 1.5, q)
				w.m.CFrame = CFrame.new(spots[i] + V(0, q * 0.6, 0)) * A(0, (i == 1 and -15 or 13) * t, 0)
			end
		end
		run(c, 1.6, function(k) -- pupil and teacher, shoulder to shoulder
			for i, a in pair do
				stand(a)
				local p = a.pose
				face(p, "Open", i == 2 and "Grin" or "Smirk")
				p.cf = body(spots[i], (i == 1 and -1 or 1) * 0.35 * (1 - k), p.scale)
				local up = out(seg(k, 0.2, 0.6))
				p.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.95, 0.35, -1.15, 60), up)
			end
			if k > 0.55 and c.once("fists") then
				for i, a in pair do
					FX.Star(CFrame.new(a.rig:HandWorld().Position - V(0, 0, 1)), 2.6, i == 1 and green or gold, 0.35)
				end
				FX.Sound("land", 0.6, 1.8)
				FX.Shake(0.8)
			end
			cam(st + V(3 - k * 3, 2.6, -13.5 + k * 2), st + V(0, 3.8, 0), 52, 4 - k * 4)
		end)
		FX.Ring(st + V(0, 0.4, 0), 2, 20, gold, 0.6)
		FX.Sound("boom", 0.6, 1.4)
		run(c, 3.25, function(k, dt, t) -- both arms go back, the air goes with them
			local pull = out(k, 1.6)
			for i, a in pair do
				stand(a)
				local p = a.pose
				face(p, "Open", "Open")
				p.cf = body(spots[i], 0.9 * pull, p.scale, 0, rad(9 * pull)) + V(0, 0, sin(t * 60 + i) * 0.03)
				p.rh, p.lh = reach(1.45, 0.1, 0.3 + pull * 1.1), reach(-0.6, 0.1, -1.35)
				p.fist, p.armWidth, p.fire, p.flow = 1 + pull * 1.6, 0.13 + pull * 0.17, k * 1.2, V(0, 1, 0)
			end
			storm(3 + pull * 3, t)
			if every(t, dt, 13) then
				crackle(spots[1] + V(0, 4, 0), 5, green, 2)
				local ang = rng:NextNumber(0, 6.28)
				FX.Puffs(st + V(cos(ang) * 11, 0.4, sin(ang) * 9), 1, 2, 1.6, hex("E4DCE8"), 0.6, 4)
				FX.Sound("wind", 0.8 + k * 0.6, 0.7, 0.3)
				FX.Shake(0.3 + k * 0.8)
			end
			cam(st + V(-11 + k * 3, 2.4 + k * 2, -13 + k), st + V(0, 4.4, 0.5), 58, -8 + k * 5)
		end)
		local fists = { prop(c, "GiantFist", green, 0.05), prop(c, "GiantFist", gold, 0.05) }
		run(c, c.data.HitAt, function(k, dt, t) -- SMASH
			local go = out(seg(k, 0.12, 0.3), 2)
			local f = inn(seg(k, 0.28, 1), 1.5)
			for i, a in pair do
				local p = a.pose
				face(p, "Open", "Open")
				p.cf = body(spots[i] - V(0, 0, go * 2.4), 0.9 - go * 1.2, p.scale, 0, rad(9 - 34 * go))
				p.rh = reach(1.45, 0.1, 1.4):Lerp(reach(0.1, 0.15, -2.2), go)
				local from = spots[i] + V(0, 5, -4)
				local at = from:Lerp(BOSS + V(i == 1 and -3 or 3, 0, 7), f)
				fists[i](CFrame.lookAt(at, BOSS) * FX.FLIP, f > 0 and 1.6 + f * 2.6 or 0.02)
			end
			storm(7 * (1 - go * 0.7), t)
			if go > 0 and c.once("smash") then
				FX.SpeedLines(0.8, hex("FFF3C8"))
				FX.Sound("boom", 0.5, 1.9)
				FX.Shake(2.4)
			end
			if f > 0 and every(t, dt, 22) then -- the wind sweeps the street from rail to rail
				local z = lerp(st.Z - 4, BOSS.Z + 8, f)
				FX.Ring(CFrame.new(0, FLOOR + 5, z) * A(pi / 2, 0, 0), 5, 15 + f * 14, math.floor(t * 22) % 2 == 0 and green or gold, 0.4, "FX_Ring")
				FX.Puffs(V(rng:NextNumber(-24, 24), FLOOR + 0.6, z), 3, 7, 2, hex("E4DCE8"), 0.6, 3)
			end
			cam(st + V(0, 9 + f * 2, 16 - f * 6), V(0, FLOOR + 6, BOSS.Z), 64, 4 - k * 8)
		end)
		for _, f in fists do
			f(CFrame.new(0, -120, 0), 0.1)
		end
		finish(gold)
		scatter(c, function(k, t)
			storm(2 * (1 - out(k * 2)), t)
		end)
	end

	-- the later waves have modules of their own and borrow what every scene here shares; W2 adds its paint to `stage`
	local stage = { cam = cam, who = who, stand = stand, lunge = lunge, gather = gather, finish = finish, scatter = scatter }
	for id, scene in require(script.Parent:WaitForChild("FusionShowW2"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW3"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW4"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW5"))(kit, stage) do
		scenes[id] = scene
	end
	for id, scene in require(script.Parent:WaitForChild("FusionShowW6"))(kit, stage) do
		scenes[id] = scene
	end
	return scenes
end
