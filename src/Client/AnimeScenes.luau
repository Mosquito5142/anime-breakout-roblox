--!strict
-- Cutscenes for the thirteen anime heroes: thirty-nine scenes, one per skill Id.
-- The strike itself is drawn by PowerFX when the server lands the skill at HitAt, so a scene stages the
-- build-up and has the camera on the street by then. Everybody performs right where the ball is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")
local Statues = ReplicatedStorage:WaitForChild("BlenderWeapons") -- the shrine, the meteor and the wheel

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FIELD = Vector3.new(0, FLOOR, -16)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, floor, abs = math.rad, math.sin, math.cos, math.pi, math.clamp, math.floor, math.abs
local hex = Color3.fromHex
local WHITE, INK, ICE = Color3.new(1, 1, 1), hex("120C1E"), hex("BDEFFF")
local HOT, FIRE, BLUE = hex("FFE27A"), hex("FF7A2A"), hex("41C3FF")
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, orb, body, reach = kit.run, kit.keep, kit.orb, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg

	local function prop(c: any, name: string, color: Color3?, tr: number?, glow: boolean?): (CFrame, number | Vector3) -> ()
		local src = Kit:WaitForChild(name) :: BasePart
		local p = keep(c, src:Clone())
		p.Anchored, p.CastShadow, p.CanQuery = true, false, false
		if color then
			if p:IsA("MeshPart") then p.TextureID = "" end
			p.Material, p.Color = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic, color
		end
		p.Transparency, p.CFrame, p.Parent = tr or 0, CFrame.new(0, -120, 0), FX.Folder
		return function(cf: CFrame, size: number | Vector3)
			local s = typeof(size) == "Vector3" and size or V(1, 1, 1) * math.max(size :: number, 0.01)
			p.Size, p.CFrame = src.Size * s, cf
		end
	end
	local function statue(c: any, name: string): (CFrame, number) -> ()
		local src = Statues:WaitForChild(name) :: Model
		local centre = CFrame.new((src:GetBoundingBox()).Position)
		local parts = {}
		for _, d in src:GetDescendants() do
			if d:IsA("BasePart") then
				local p = keep(c, d:Clone())
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.CFrame, p.Parent = CFrame.new(0, -200, 0), FX.Folder
				table.insert(parts, { p = p, size = d.Size, rel = centre:ToObjectSpace(d.CFrame) })
			end
		end
		return function(cf: CFrame, scale: number)
			scale = math.max(scale, 0.004)
			for _, q in parts do
				q.p.Size = q.size * scale
				q.p.CFrame = cf * CFrame.new(q.rel.Position * scale) * q.rel.Rotation
			end
		end
	end
	local function blaze(c: any, c1: Color3, c2: Color3, tr: number?): (Vector3, number, number, number) -> ()
		local list = {}
		for i = 1, 3 do
			local m = keep(c, FX.Mesh("FX_Flame", CFrame.new(0, -120, 0), 1, i == 1 and c2 or i == 2 and c1:Lerp(c2, 0.4) or c1, (tr or 0.25) + i * 0.08))
			list[i] = { m = m, base = m.Size }
		end
		return function(at: Vector3, w: number, h: number, t: number)
			for i, f in list do
				local r = math.max(0.02, w * (0.55 + i * 0.2))
				local y = math.max(0.02, h * (1.15 - i * 0.12 + 0.08 * sin(t * 19 + i * 2)))
				f.m.Size = f.base * V(r, y, r)
				f.m.CFrame = CFrame.new(at + V(0, f.m.Size.Y * 0.48, 0)) * A(0, t * (i % 2 == 0 and 7 or -5) + i, 0)
			end
		end
	end
	local function every(t: number, dt: number, rate: number): boolean
		return floor(t * rate) ~= floor((t - dt) * rate)
	end
	local function foot(x: number, y: number, z: number, rx: number?): CFrame
		return CFrame.new(x, y, z) * A(rad(rx or 0), 0, 0)
	end
	local function face(p: any, eyes: string, mouth: string)
		p.eyes, p.mouth = "Eyes" .. eyes, "Mouth" .. mouth
	end
	local function cam(from: Vector3, to: Vector3, fov: number, roll: number?)
		CameraRig.Look(from, to, fov, roll or 0)
	end
	local function begin(c: any, scale: number?): (any, number, Vector3, Color3, Color3)
		local p = c.pose
		if scale then p.scale, c.S = scale, scale end
		p.squash, p.limb = Vector3.one, 1
		p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
		p.rh, p.lh = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
		return p, c.S, c.pos, c.data.Color, c.data.SecondaryColor or WHITE
	end
	local function watch(c: any, fn: (number, number) -> ())
		run(c, c.data.Duration, function(k: number, _: number, t: number) fn(k, t) end)
	end
	local function street(c: any, k: number, side: number?)
		local s = side or 1
		cam(c.pos + V(s * (9 - k * 3), 13 + k * 5, 19 + k * 2), V(c.pos.X * 0.4, FLOOR + 3, (c.pos.Z + BOSS.Z) / 2), 66, s * 3 * (1 - k))
	end
	local function slam(color: Color3, shake: number)
		FX.ImpactFrame(color); FX.Sound("boom", 0.55, 1.6); FX.Shake(shake)
	end
	local function crackle(at: Vector3, r: number, color: Color3, n: number?, w: number?)
		for _ = 1, n or 1 do
			local a, b = rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28)
			FX.Bolt(at + V(cos(a), sin(b) * 0.7, sin(a)) * r * 0.4, at + V(cos(a + 1), sin(b + 1), sin(a + 1)) * r, color, 0.14, r * 0.22, w or 0.22)
		end
	end
	local function glint(at: Vector3, size: number, color: Color3?)
		FX.Star(CFrame.new(at), size, color or WHITE, 0.3); FX.Sound("tick", 2, 1)
	end
	-- FusionShow stages its scenes with the same crew
	kit.prop, kit.statue, kit.blaze, kit.crackle, kit.face, kit.foot, kit.every = prop, statue, blaze, crackle, face, foot, every

	local scenes: { [string]: (any) -> () } = {}

	local function pockets(p: any)
		p.rh, p.lh = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30)
	end
	function scenes.BlazingHeelCrush(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k, dt, t)
			pockets(p); face(p, "Shut", "Smirk")
			p.cf = body(pos, pi - 0.5, S, 0, rad(6))
			p.rf = foot(0.55, -1.4, -0.25 + sin(t * 26) * 0.25)
			p.kick, p.fire, p.flow = true, seg(k, 0.5, 0.8) * 1.1, V(0, 1, 0)
			if every(t, dt, 20) then FX.Burst(pos + V(1, 0.4, 1), "spark", 4, HOT, color, 14, 0.8, 0.35) end
			cam(pos + V(3.6, 1.3, 7.6 - k), pos + V(0.4, 2.2, 0), 50, -6)
		end)
		FX.Sound("boom", 1.5, 0.7)
		run(c, c.data.HitAt, function(k, _, t)
			pockets(p); face(p, "Open", "Open")
			local spin = out(k, 1.6)
			p.cf = body(pos, 0, S, sin(k * pi) * 4) * A(-spin * pi * 2, 0, 0)
			p.rf, p.lf = foot(0.42, -1.3 + sin(k * pi) * 0.2, -1.1 * sin(k * pi), 60), foot(-0.42, -1.2, 0.5)
			p.boot, p.fire, p.flow = 1 + k, 1.5, V(0, 0.4, 1)
			if c.once("lines") then FX.SpeedLines(0.5, HOT); FX.Sound("lunge", 0.9) end
			cam(pos + V(10, 4 + k * 2, 3), pos + V(0, 5, -1.5), 60, 10 - k * 6)
			local _ = t
		end)
		watch(c, function(k)
			pockets(p); face(p, "Shut", "Smirk")
			p.boot, p.fire = 1, 1 - k
			p.rf = foot(0.42, -1.1, -1.4, 75)
			p.cf = body(pos, 0, S, 0, rad(12 * (1 - k)))
			cam(pos + V(5, 7, 13), pos + V(0, 2, -8), 62, 3)
		end)
	end
	function scenes.BlueFlameSpinKick(c)
		local p, S, pos, color, warm = begin(c)
		local fire = blaze(c, color, WHITE)
		run(c, c.data.HitAt, function(k, dt, t)
			pockets(p); face(p, k < 0.3 and "Shut" or "Open", "Smirk")
			p.kick, p.fire, p.flow = true, 0.5 + k, V(0, 0.6, 0.6)
			p.rf, p.lf = foot(1.25, -0.6, -0.2, 40), foot(-0.1, -1.55, 0)
			p.cf = body(pos, pi + inn(k, 1.8) * 26, S, k * 1.2, rad(-6))
			fire(pos, 3.2 * out(k), 5 + k * 5, t * 1.6)
			if every(t, dt, 13) then
				local a = t * 14
				FX.Slash(CFrame.new(pos + V(0, 1 + k * 5, 0)) * A(0, a, rad(10)), 4 + k * 3, floor(t * 13) % 2 == 0 and color or warm, 0.3)
				FX.Sound("slash", 0.8 + k * 0.6, 0.5)
			end
			local a = lerp(0.3, 1.6, smooth(k))
			cam(pos + V(sin(a) * 13, 2.4 + k * 6, cos(a) * 13), pos + V(0, 4, 0), 56, -6)
		end)
		slam(color, 1.4)
		watch(c, function(k, t)
			pockets(p); face(p, "Open", "Grin")
			p.cf, p.fire = body(pos, 0.3, S), 1 - k
			p.rf = foot(0.42, -1.45, 0)
			fire(pos, 3.2 * (1 - k), 10 * (1 - k), t)
			cam(pos + V(8, 9, 14), pos + V(0, 2, -9), 64)
		end)
	end
	function scenes.BlueFirestormPillar(c)
		local p, S, pos, color = begin(c, 2.3)
		local fire = blaze(c, color, WHITE)
		FX.Mood(hex("6E86C8"), -0.3, 0.4, -0.3)
		run(c, 1.1, function(k, dt, t)
			pockets(p); face(p, "Shut", k < 0.5 and "Smirk" or "Blow")
			p.cf = body(pos, pi - 0.25, S, 0, rad(8 * smooth(k)))
			p.kick, p.fire, p.flow = true, seg(k, 0.45, 0.7) * 1.3, V(0, 1, 0)
			if k > 0.5 and every(t, dt, 9) then FX.Puffs(p.cf * (V(0, -0.3, -1.4) * S), 1, 1, 0.5, hex("DDE4F4"), 0.8, 2) end
			if k > 0.45 and c.once("lit") then FX.Sound("boom", 1.2, 1); FX.Flash(color, 0.4, 0.3); FX.Ring(pos + V(0, 0.3, 0), 1, 10, color, 0.5) end
			cam(pos + V(-3, 2.4, 11 - k * 2.5), pos + V(0, 3.6, 0), 46, -4)
		end)
		run(c, 2.3, function(k, dt, t)
			pockets(p); face(p, "Open", "Open")
			p.rf, p.fire = foot(1.3, -0.5, 0, 30), 1.6
			p.cf = body(pos, pi + inn(k, 1.6) * 34, S, k * 2.5)
			fire(pos, 4.6 * out(k), 8 + k * 12, t * 2)
			if every(t, dt, 11) then FX.Ring(pos + V(0, rng:NextNumber(1, 9), 0), 2, 8 + k * 4, color, 0.3, "FX_Ring"); FX.Sound("wind", 1.1 + k, 0.6, 0.3); FX.Shake(0.4 + k * 0.5) end
			cam(pos + V(sin(k * 2) * 15, 2 + k * 4, cos(k * 2) * 15), pos + V(0, 5 + k * 3, 0), 60, 7)
		end)
		FX.Sound("jump", 0.6, 1.5)
		run(c, c.data.HitAt, function(k, dt, t)
			pockets(p)
			local fall = inn(seg(k, 0.62, 1), 2)
			local at = pos + V(0, 16 * out(seg(k, 0, 0.5)) - 13 * fall, -4 * fall)
			face(p, k < 0.55 and "Shut" or "Open", "Open")
			p.cf = body(at, 0, S, 0, rad(18 - 50 * fall))
			p.boot, p.fire, p.flow = 2, 2.2, V(0, 1, 0.3)
			p.rf = foot(0.5, 1.9 - fall * 2.6, -0.5 - fall * 1.6, 170 - fall * 100)
			fire(pos, 4.6 * (1 - k), 20 * (1 - k), t)
			if every(t, dt, 20) then FX.Burst(p.cf * (p.rf.Position * S), "spark", 6, WHITE, color, 20, 1.8, 0.5) end
			cam(pos + V(9, 4 + k * 3, 9), p.cf.Position + V(0, 1.5, 0), 60, -10 + k * 8)
		end)
		slam(color, 3); FX.Mood(color:Lerp(WHITE, 0.5), -0.05, 0.3, 0)
		watch(c, function(k)
			pockets(p); face(p, "Shut", "Smirk")
			p.boot, p.fire, p.rf = 1, 1.2 * (1 - k), foot(0.42, -1.45, 0)
			p.cf = body(pos, 0, S); street(c, k)
		end)
	end
	function scenes.BlazingFist(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k, _, t)
			face(p, k < 0.5 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi - 0.35, S, 0, rad(5))
			p.lh = reach(-0.75, 1.1, -0.75, 30)
			p.rh = reach(1.35, 0.1 + sin(t * 9) * 0.05, -0.7)
			p.fire, p.flow = out(seg(k, 0.35, 0.7)) * 1.2, V(0, 1, 0)
			if k > 0.35 and c.once("lit") then FX.Sound("boom", 1.5, 0.7); FX.Burst(c.rig:HandWorld().Position, "spark", 26, HOT, color, 18, 1.2, 0.5, V(0, 12, 0)) end
			cam(pos + V(2.4, 2.4, 8.4 - k), pos + V(0.6, 3.4, 0), 48, 5)
		end)
		run(c, c.data.HitAt, function(k)
			face(p, "Open", "Open")
			local pull, go = out(seg(k, 0, 0.55)), inn(seg(k, 0.6, 1), 2)
			p.cf = body(pos, lerp(0.9 * pull, -0.35, go), S, 0, rad(10 * pull - 28 * go))
			p.rh = reach(1.3, 0, 0.6 + pull * 0.8):Lerp(reach(0.35, 0.05, -2.1), go)
			p.lh = reach(-1.2, 0, -0.9):Lerp(reach(-1.3, -0.2, 0.6), go)
			p.fist, p.fire, p.flow = 1.2 + k * 1.4, 1.4 + k, V(0, 0.4, 1)
			if go > 0 and c.once("go") then FX.SpeedLines(0.4, HOT); FX.Sound("lunge", 0.7, 1.3) end
			cam(pos + V(-6.5, 3, -7.5 + k * 2), pos + V(0, 3.2, 0), 56, -7)
		end)
		watch(c, function(k)
			face(p, "Open", "Grin"); p.rh = reach(0.35, 0.05, -2.1)
			p.cf, p.fist, p.fire = body(pos, -0.35, S, 0, rad(-18 * (1 - k))), 1.4, 1.2 * (1 - k)
			cam(pos + V(6, 7, 14), pos + V(0, 2, -9), 64)
		end)
	end
	function scenes.FlameBulletVolley(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k)
			face(p, "Shut", "Blow"); p.point = true
			p.cf = body(pos, pi, S, 0, rad(4))
			p.rh, p.lh = reach(0.62, 0.05, -1.15, 70), reach(-0.62, 0.05, -1.15, 70)
			p.fire, p.flow = k * 0.5, V(0, 1, 0)
			cam(pos + V(0, 3.1, 8 - k), pos + V(0, 3.2, 0), 46)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			face(p, "Open", "Grin"); p.point = true
			p.cf = body(pos, pi * (1 - out(k * 2.2)), S, 0, rad(-6))
			local kick = (k * 6) % 1
			p.rh, p.lh = reach(0.9, 0.15 + (1 - kick) * 0.25, -1.45 + (1 - kick) * 0.3), reach(-0.9, 0.15 + kick * 0.25, -1.45 + kick * 0.3)
			p.fire = 0
			if k > 0.35 and every(t, dt, 14) then
				local right = floor(t * 14) % 2 == 0
				local from = c.rig:HandWorld(not right).Position
				local b = FX.Ball(from, 1.4, HOT, 0)
				FX.Fade(b, 0.4, { CFrame = CFrame.new(from + V(rng:NextNumber(-8, 8), 9, -16)), Size = V(0.4, 0.4, 0.4) }, "Quad")
				FX.Star(CFrame.new(from), 1.6, color, 0.15); FX.Sound("boom", 2, 0.4); FX.Shake(0.25)
			end
			cam(pos + V(5.5 - k, 4, 9), pos + V(0, 3.6, -3), 58, 5)
		end)
		watch(c, function(k)
			face(p, "Happy", "Grin"); p.cf = body(pos, 0, S, abs(sin(k * pi * 2)) * 0.6)
			cam(pos + V(5, 7, 14), pos + V(0, 3, -9), 64)
		end)
	end
	function scenes.MiniSunDrop(c)
		local p, S, pos, color = begin(c, 2.3)
		local sun = orb(c, color, 1); local corona = blaze(c, color, HOT, 0.4)
		FX.Mood(hex("FF9A6A"), -0.3, 0.4, -0.1)
		local palm = pos + V(0, 9.5, 0)
		run(c, 1.2, function(k, dt, t)
			face(p, "Shut", "Smirk"); p.cf = body(pos, pi, S, 0, rad(6))
			p.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.7, 1.75, -0.2, 90), out(k * 1.6))
			p.lh = reach(-0.8, 1.0, -0.7, 30); p.fire, p.flow = 0.6 + k * 0.6, V(0, 1, 0)
			if every(t, dt, 16) then
				local a = rng:NextNumber(0, 6.28)
				FX.Fade(FX.Ball(pos + V(cos(a) * 11, 0.6, sin(a) * 11), 0.8, HOT, 0), 0.55, { CFrame = CFrame.new(palm) }, "Quad", "In")
			end
			sun(palm, 0.3 + inn(k, 2) * 2.4)
			cam(pos + V(0, 2 + k, 14 - k * 2), pos + V(0, 4.4 + k * 1.5, 0), 50)
		end)
		FX.Sound("boom", 0.6, 1.3)
		run(c, 2.7, function(k, dt, t)
			face(p, "Open", "Grin"); p.cf = body(pos, pi, S, 0, rad(12))
			p.rh, p.lh = reach(0.7, 1.75, -0.2, 90), reach(-0.7, 1.75, -0.2, 90); p.fire = 0
			local d = 2.7 + out(k, 1.6) * 13; local at = palm + V(0, d * 0.52 + k * 3, 0)
			sun(at, d); corona(at - V(0, d * 0.5, 0), d * 0.52, d * 0.75, t)
			if every(t, dt, 9) then FX.Ring(CFrame.new(at) * A(rng:NextNumber(0, 3), 0, rng:NextNumber(0, 3)), d * 0.5, d * 1.1, HOT, 0.4, "FX_Ring"); FX.Shake(0.4 + k * 0.8) end
			cam(pos + V(7 + k * 4, 1.4, 16 + k * 5), pos + V(0, 6 + k * 9, 0), 62, -7)
		end)
		local from = palm + V(0, 11.5, 0); FX.Sound("lunge", 0.4, 1.8)
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Open", "Open"); local e = inn(k, 2)
			p.cf = body(pos, pi * (1 - out(k * 3)), S, 0, rad(12 - 36 * e))
			p.rh, p.lh = reach(0.7, 1.75 - e * 1.7, -0.2 - e * 1.4), reach(-0.7, 1.75 - e * 1.7, -0.2 - e * 1.4)
			local at = from:Lerp(V(BOSS.X, FLOOR + 5, BOSS.Z + 12), e)
			sun(at, 15.7); corona(at - V(0, 6, 0), 8, 13, t)
			cam(pos + V(11, 4 + k * 8, 22), at:Lerp(pos, 0.35), 66, -7 + k * 9)
		end)
		sun(V(0, -90, 0), 0.1); slam(color, 3)
		watch(c, function(k, t)
			corona(V(BOSS.X, FLOOR, BOSS.Z + 11), 9 * (1 - k), 16 * (1 - k), t)
			face(p, "Happy", "Grin"); p.cf, p.lh = body(pos, 0.4, S), reach(-0.75, 1.1, -0.75, 30); p.rh = reach(1.28, -0.3, -0.25); street(c, k)
		end)
	end
	local function seal(p: any, t: number)
		local j = sin(t * 30) * 0.02
		p.rh, p.lh = reach(0.2, -0.1 + j, -1.25, 85, 0, 0), reach(-0.2, -0.22 + j, -1.2, 0, 0, -80); p.point = true
	end
	function scenes.MirrorCloneRush(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k, _, t)
			face(p, k < 0.4 and "Shut" or "Open", "Grin"); seal(p, t); p.cf = body(pos, pi, S)
			cam(pos + V(0, 3, 8 - k * 1.6), pos + V(0, 3.3, 0), 46, 4)
		end)
		local hair, suit, eyes = {}, {}, {}
		for i = 1, 6 do hair[i], suit[i], eyes[i] = prop(c, "FoxRascal_Hair"), prop(c, "FoxRascal_Body"), prop(c, "Puff_EyesOpen") end
		local C1, C2, C3 = Kit.FoxRascal_Hair:GetAttribute("C") :: Vector3, Kit.FoxRascal_Body:GetAttribute("C") :: Vector3, Kit.Puff_EyesOpen:GetAttribute("C") :: Vector3
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Happy", "Open"); seal(p, t); p.cf = body(pos, pi, S, abs(sin(k * pi)) * 0.8)
			for i = 1, 6 do
				local side, row = i % 2 == 0 and 1 or -1, floor((i + 1) / 2)
				local on = seg(k, row * 0.16, row * 0.16 + 0.14); local at = pos + V(side * row * 4.6, 0, row * -1.6)
				if on > 0 and c.once("pop" .. i) then FX.Puffs(at + V(0, 2, 0), 6, 4, 1.4, WHITE, 0.5, 2); FX.Sound("land", 1.4 + row * 0.15, 0.9) end
				local z = S * out(on); local cf = body(at, pi, S, abs(sin(t * 9 + i)) * 0.8)
				hair[i](cf * CFrame.new(C1 * z) * FX.FLIP, z); suit[i](cf * CFrame.new(C2 * z) * FX.FLIP, z); eyes[i](cf * CFrame.new(C3 * z) * FX.FLIP, z)
			end
			cam(pos + V(0, 3.5 + k * 2, 8 + k * 9), pos + V(0, 3.2, 0), 54, 4 - k * 4)
		end)
		for i = 1, 6 do hair[i](CFrame.new(0, -150, 0), 0.02); suit[i](CFrame.new(0, -150, 0), 0.02); eyes[i](CFrame.new(0, -150, 0), 0.02) end
		FX.Puffs(pos + V(0, 2, 0), 12, 13, 2, WHITE, 0.6, 3)
		watch(c, function(k)
			p.point = false; face(p, "Open", "Grin"); p.cf, p.rh = body(pos, pi * (1 - out(k * 2)), S), reach(1.0, 0.7, -1.0); local _ = color
			cam(pos + V(5, 8, 15), pos + V(0, 2, -9), 64)
		end)
	end
	function scenes.SpiralBladeBurst(c)
		local p, S, pos, color = begin(c)
		local core = orb(c, color, 1); local blade = prop(c, "FX_Star", WHITE, 0.15, true)
		local function disc(at: Vector3, d: number, t: number) core(at, d); blade(CFrame.new(at) * A(rad(12), t * 26, 0), V(d * 1.5, 3, d * 1.5)) end
		run(c, 0.85, function(k, dt, t)
			face(p, "Open", k > 0.5 and "Open" or "Grin"); p.cf = body(pos, pi - 0.2, S, 0, rad(8 * k))
			p.rh, p.lh = reach(1.0, 1.35, -0.35, 80), reach(-1.3, -0.2, -0.4)
			disc(c.rig:HandWorld().Position + V(0, 1.2 + k, 0), 0.4 + out(k) * 2.2, t)
			if every(t, dt, 12) then FX.Sound("wind", 1.4 + k, 0.5, 0.2); FX.Ring(pos + V(0, 0.4, 0), 1, 8, color, 0.35) end
			cam(pos + V(-3.4, 2, 10 - k), pos + V(0.6, 4.6, 0), 52, -5)
		end)
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Open", "Open"); local e = inn(k, 1.8)
			p.cf = body(pos, (pi - 0.2) * (1 - out(k * 2.4)), S, sin(k * pi) * 2.4, rad(10 - 34 * e))
			p.rh = reach(1.0, 1.35, -0.35, 80):Lerp(reach(0.5, 0.1, -1.8), e)
			disc(c.rig:HandWorld().Position + V(0, 1.4, -e * 2), 2.6 + k, t)
			cam(pos + V(9, 4, 5 + k * 3), pos + V(0, 4.5, -2), 60, 8)
		end)
		core(V(0, -90, 0), 0.1); blade(CFrame.new(0, -120, 0), 0.02); FX.SpeedLines(0.3, color)
		watch(c, function(k) face(p, "Open", "Grin"); p.cf = body(pos, 0, S, 0, rad(-18 * (1 - k))); cam(pos + V(7, 9, 14), pos + V(0, 2, -10), 64) end)
	end
	function scenes.FoxSpiritOrb(c)
		local p, S, pos, color = begin(c, 2)
		local fox = prop(c, "P_Fox", hex("FFA52E"), 0.12); local aura = blaze(c, color, HOT, 0.35); local bomb = orb(c, hex("5A2A9E"), 1)
		FX.Mood(hex("FFB36A"), -0.25, 0.4, -0.1)
		run(c, 1.2, function(k, dt, t)
			face(p, k < 0.6 and "Shut" or "Open", "Smirk"); seal(p, t); p.cf = body(pos, pi, S, 0.3 * k); aura(pos, 3 * out(k), 7 * out(k), t)
			if every(t, dt, 10) then FX.Ring(pos + V(0, 0.4, 0), 9, 1, HOT, 0.35); FX.Sound("wind", 0.9 + k * 0.5, 0.6, 0.3) end
			cam(pos + V(0, 2.6, 13 - k * 4), pos + V(0, 3.4, 0), 46)
		end)
		slam(color, 1.5); FX.Sound("boom", 0.4, 1.4)
		local head = pos + V(0, 13, 3); local muzzle = head + V(0, -1.5, -10)
		run(c, 2.9, function(k, dt, t)
			face(p, "Open", "Open"); p.point = false; p.cf = body(pos, 0, S, 0.6); p.rh, p.lh = reach(1.4, 0.4, -0.4), reach(-1.4, 0.4, -0.4)
			local up = out(k * 2.2); fox(CFrame.new(head - V(0, (1 - up) * 14, 0)) * A(rad(8 * sin(t * 3)), 0, 0), 1.55 * up)
			aura(pos - V(0, 0, -3), 5.5 * up, 9, t); local g = seg(k, 0.35, 1); bomb(muzzle, 0.2 + g * 7)
			if g > 0 and every(t, dt, 26) then
				local a, b = rng:NextNumber(0, 6.28), rng:NextNumber(-1, 1)
				FX.Fade(FX.Ball(muzzle + V(cos(a) * 12, b * 9, sin(a) * 6), 1.1, floor(t * 26) % 2 == 0 and hex("FF4A4A") or hex("6FD0FF"), 0), 0.3, { CFrame = CFrame.new(muzzle) }, "Quad", "In")
			end
			if every(t, dt, 8) then FX.Shake(0.4 + g) end
			cam(pos + V(17 - k * 4, 5 + k * 2, -19 + k * 3), head:Lerp(muzzle, 0.5) - V(0, 2, 0), 62, 6)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			local squeeze, go = seg(k, 0, 0.5), inn(seg(k, 0.6, 1), 1.6)
			fox(CFrame.new(head + V(0, 0, squeeze * 1.5 - go * 3)) * A(rad(-10 * squeeze + 14 * go), 0, 0), 1.55)
			aura(pos, 5.5, 9, t); bomb(muzzle:Lerp(V(BOSS.X, FLOOR + 8, BOSS.Z + 6), go), 7.2 - squeeze * 4.6 + go * 5)
			if go > 0 and c.once("fire") then FX.Sound("boom", 0.45, 1.8); FX.SpeedLines(0.5, HOT); FX.Shake(2.4) end
			cam(pos + V(13, 9 + k * 3, 23), pos + V(0, 8, -12), 66, -5); local _ = dt
		end)
		bomb(V(0, -90, 0), 0.1); slam(hex("A060FF"), 3)
		watch(c, function(k, t)
			fox(CFrame.new(head) * A(rad(6 * sin(t * 4)), 0, 0), 1.55 * (1 - inn(k))); aura(pos, 5.5 * (1 - k), 9 * (1 - k), t)
			face(p, "Open", "Grin"); p.cf = body(pos, 0, S); street(c, k)
		end)
	end
	function scenes.ChainLightningArc(c)
		local p, S, pos, color = begin(c)
		run(c, c.data.HitAt, function(k, dt, t)
			face(p, k < 0.3 and "Shut" or "Open", "Smirk"); local dash = inn(seg(k, 0.62, 1), 2)
			p.cf = body(pos - V(0, 0, dash * 3), lerp(pi - 0.6, 0, smooth(seg(k, 0.4, 0.65))), S, -0.3 * out(k), rad(-10 - 22 * dash))
			p.rh = reach(1.35, -0.85, 0.5):Lerp(reach(0.4, 0, -1.9), dash); p.lh = reach(0.5, -0.65, -0.9, 0, 0, -40); p.fire, p.flow = 0.5 + k * 0.5, V(0, 0.3, 1)
			local h = c.rig:HandWorld().Position
			if every(t, dt, 24) then crackle(h, 2 + k * 2.4, color, 2); FX.Sound("slash", 2 + rng:NextNumber(0, 0.6), 0.25) end
			if dash > 0 and c.once("dash") then FX.SpeedLines(0.4, ICE); FX.Sound("lunge", 1.1, 1.2) end
			cam(pos + V(4.8 + k, 1.6 + k * 1.6, 8 - k * 2), pos + V(0, 2.8, -dash * 3), 52, 8 - k * 4)
		end)
		watch(c, function(k) p.fire = 1 - k; p.cf = body(pos, 0, S, 0, rad(-20 * (1 - k))); cam(pos + V(-6, 8, 14), pos + V(0, 2, -10), 64, -3) end)
	end
	function scenes.EverblackFlame(c)
		local p, S, pos, color = begin(c)
		FX.Mood(hex("8A7AB0"), -0.3, 0.3, -0.5)
		run(c, 0.95, function(k, dt, t)
			local open = k > 0.55; face(p, open and "Open" or "Shut", "Smirk")
			p.cf = body(pos, pi, S, 0, rad(-4)); p.lh = reach(-1.25, -0.4, 0); p.rh = reach(0.62, 0.5, -1.05, 60)
			if open and c.once("open") then glint(p.cf * (V(0.42, 0.18, -1.1) * S), 2.2, hex("FF3344")); FX.Sound("draw", 0.5, 1.4); FX.ImpactFrame(hex("FF3344")) end
			if open and every(t, dt, 18) then FX.Fade(FX.Ball(p.cf * (V(0.42, -0.05, -1.02) * S), 0.24, hex("8A0F22"), 0), 0.4, { CFrame = CFrame.new(p.cf * (V(0.42, -0.6, -0.9) * S)) }) end
			cam(pos + V(-0.7, 3.5, 7.4 - out(k) * 2.6), pos + V(-0.4, 3.5, 0), 40, 3)
		end)
		local fires = {}; for i = 1, 4 do fires[i] = blaze(c, INK, color, 0.05) end
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Open", "Smirk"); p.cf = body(pos, pi * (1 - out(k * 2)), S)
			for i, f in fires do f(V(pos.X + (i - 2.5) * 5, FLOOR, pos.Z - 7 - (i % 2) * 5), 2.4 * out(k), 5 * out(k), t + i) end
			cam(pos + V(5, 5 + k * 3, 11 + k * 3), pos + V(0, 2, -8), 60, 3)
		end)
		watch(c, function(k, t)
			for i, f in fires do f(V(pos.X + (i - 2.5) * 5, FLOOR, pos.Z - 7 - (i % 2) * 5), 2.4 * (1 - k), 5 * (1 - k), t + i) end
			cam(pos + V(5, 8 + k, 14), pos + V(0, 2, -9), 62)
		end)
		FX.Mood()
	end
	function scenes.StormforgedArrow(c)
		local p, S, pos, color, sky = begin(c, 2)
		local giant = prop(c, "P_CrimsonArmor", hex("8A4DFF"), 0.38)
		local bow, shaft = prop(c, "FX_Slash", hex("C9A6FF"), 0.05, true), keep(c, FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), WHITE, 0))
		local glow = keep(c, FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), sky, 0.5))
		local tip = prop(c, "FX_Flame", sky, 0.1, true); local aura = blaze(c, color, sky, 0.5)
		FX.Mood(hex("9A86D8"), -0.32, 0.4, -0.25)
		run(c, 1.1, function(k, dt, t)
			face(p, k < 0.45 and "Shut" or "Open", "Smirk"); p.cf = body(pos, pi, S, k * 0.8); p.rh, p.lh = reach(1.2, -0.5, 0), reach(-1.2, -0.5, 0)
			aura(pos, 4 * out(k), 9 * out(k), t)
			if every(t, dt, 12) then crackle(pos + V(0, 4, 0), 6, color, 2, 0.3); FX.Shake(0.4) end
			cam(pos + V(1.5, 2.6, 11 - k * 3.4), pos + V(0, 3.7, 0), 44, 4)
		end)
		FX.Sound("boom", 0.5, 1.6); FX.Shake(1.6)
		local chest = pos + V(0, 12, 6)
		run(c, 3.05, function(k, dt, t)
			face(p, "Open", "Smirk"); local up = out(k * 1.9); p.cf = body(pos, 0, S, 1.2)
			p.lh, p.rh = reach(-0.3, 0.3, -1.5), reach(1.3, 0.3, 0.2 + k * 0.6)
			giant(CFrame.new(chest - V(0, (1 - up) * 13, 0)), 1.35 * up); aura(pos + V(0, 0, 5), 8 * up, 12 * up, t)
			local d = seg(k, 0.35, 0.95); local grip = chest + V(0, 1, -13)
			bow(CFrame.new(grip) * A(0, 0, pi / 2) * FX.FLIP, V(9, 6, 7 + d * 3) * math.max(0.01, seg(k, 0.25, 0.45)))
			local nock = grip + V(0, 0, 4 + d * 9); local len = 20 * seg(k, 0.3, 0.6) + 0.1
			shaft.Size, shaft.CFrame = V(0.6, 0.6, len), CFrame.new(nock - V(0, 0, len / 2))
			glow.Size, glow.CFrame = V(1.5, 1.5, len) * (1 + 0.1 * sin(t * 40)), shaft.CFrame
			tip(CFrame.new(nock - V(0, 0, len)) * A(-pi / 2, t * 12, 0), V(1, 1.8, 1) * (0.4 + d))
			if d > 0 and every(t, dt, 18) then crackle(nock - V(0, 0, len * 0.7), 5 + d * 4, sky, 2, 0.35); FX.Sound("slash", 1.7, 0.3); FX.Shake(0.3 + d * 0.6) end
			cam(pos + V(-22 + k * 5, 7 + k * 3, -17 + k * 10), chest - V(0, 3, 6), 64, -6)
		end)
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Open", "Open"); local go = inn(seg(k, 0.55, 1), 1.5)
			giant(CFrame.new(chest), 1.35); aura(pos + V(0, 0, 5), 8, 12, t)
			local grip = chest + V(0, 1, -13); local from, to = grip + V(0, 0, 3), V(BOSS.X, BOSS.Y, BOSS.Z); local head = from:Lerp(to, go)
			bow(CFrame.new(grip) * A(0, 0, pi / 2) * FX.FLIP, V(9, 6, 10 - go * 4))
			local look = CFrame.lookAt(head, to - V(0, 0, 1))
			shaft.Size, shaft.CFrame = V(0.8, 0.8, 22), look; glow.Size, glow.CFrame = V(2.4, 2.4, 22), look
			tip(look * CFrame.new(0, 0, -11) * A(-pi / 2, t * 12, 0), V(1.8, 2.8, 1.8))
			if go > 0 and c.once("loose") then FX.Sound("lunge", 0.4, 2); FX.SpeedLines(0.5, sky); FX.Shake(2.6) end
			cam(chest + V(6 - go * 2, 3, 8), BOSS + V(0, 0, 4), 58, 5 - k * 5)
		end)
		for _, q in { shaft, glow } do q.CFrame = CFrame.new(0, -120, 0) end
		tip(CFrame.new(0, -120, 0), 0.02); bow(CFrame.new(0, -120, 0), 0.02); slam(color, 3)
		watch(c, function(k, t)
			giant(CFrame.new(chest), 1.35 * (1 - inn(k))); aura(pos + V(0, 0, 5), 8 * (1 - k), 12 * (1 - k), t)
			face(p, "Shut", "Smirk"); p.cf = body(pos, 0, S); street(c, k, -1)
		end)
	end
	function scenes.LightningBladeDash(c)
		local p, S, pos, color = begin(c)
		run(c, 0.8, function(k, dt, t)

			face(p, k < 0.35 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi - 0.3, S, -0.35 * out(k), rad(-14 * k))
			p.rh, p.lh = reach(0.9, -1.0, -0.7, -40), reach(0.55, -0.7, -0.95, 0, 0, -50)
			p.fire, p.flow = k * 0.9, V(0, 1, 0)
			local h = c.rig:HandWorld().Position
			if every(t, dt, 22) then
				crackle(h, 1.5 + k * 3.5, color, 2)
				FX.Bolt(h, V(h.X + rng:NextNumber(-5, 5), FLOOR, h.Z + rng:NextNumber(-4, 4)), color, 0.15, 1, 0.2)
				FX.Sound("slash", 1.9 + rng:NextNumber(0, 0.5), 0.3)
			end
			cam(pos + V(3.2, 1.2, 8.6 - k), pos + V(0.2, 2.6, 0), 48, -7)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- runs a circle around the ball's spot, scoring the ground
			face(p, "Open", "Smirk")
			local a = k * pi * 2
			local at = pos + V(sin(a) * 5, 0, cos(a) * 5 - 5)
			p.cf = CFrame.new(at + V(0, 3.2, 0)) * A(0, a - pi / 2, 0) * A(rad(-26), 0, 0)
			p.rh, p.lh = reach(1.4, -0.9, 0.7), reach(-1.1, 0, -0.6)
			p.rf, p.lf = foot(0.42, -1.3, sin(t * 40) * 0.8), foot(-0.42, -1.3, -sin(t * 40) * 0.8)
			p.fire, p.flow = 1.2, V(0, 0.3, 1)
			if every(t, dt, 26) then
				crackle(c.rig:HandWorld().Position, 2.6, color, 2)
				FX.Puffs(at, 1, 1.5, 0.8, hex("CFC9D6"), 0.4)
			end
			cam(pos + V(9, 8, 8), pos + V(0, 2.5, -4), 60, 6)
		end)
		watch(c, function(k)
			p.fire = 1.2
			p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
			p.cf = body(pos, 0, S, 0, rad(-26))
			cam(pos + V(5, 7 + k, 13), pos + V(0, 2, -9), 64)
		end)
	end
	function scenes.SpiralVoidPull(c)
		local p, S, pos, color = begin(c)
		local swirl = prop(c, "FX_Tornado", color, 0.1, true)
		local swirl2 = prop(c, "FX_Tornado", WHITE, 0.35, true)
		FX.Mood(hex("A8A0D8"), -0.15, 0.3, -0.35)
		run(c, 0.85, function(k) -- lifts the headband; the picture bends around the eye
			face(p, k < 0.5 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh = reach(0.62, 0.72, -1.0, 60)
			if k > 0.5 and c.once("eye") then
				glint(p.cf * (V(-0.4, 0.15, -1.1) * S), 2, hex("FF3344"))
				FX.Sound("draw", 0.6, 1.2)
			end
			cam(pos + V(0.5, 3.5, 7.6 - out(k) * 2.4), pos + V(0.3, 3.5, 0), 42 - k * 6, k * 22)
		end)
		run(c, c.data.HitAt, function(k, _, t)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi * (1 - out(k * 2.4)), S)
			p.rh, p.lh = reach(0.9, 0.2, -1.4), reach(-1.2, -0.4, 0)
			local at = pos + V(0, 4, -13)
			local r = out(k) * 6
			swirl(CFrame.new(at) * A(pi / 2, 0, 0) * A(0, -t * 18, 0), V(r, 1, r))
			swirl2(CFrame.new(at) * A(pi / 2, 0, 0) * A(0, -t * 12, 0), V(r * 0.6, 1.4, r * 0.6))
			if c.once("w") then FX.Sound("wind", 0.6, 1.4, 0.8) end
			cam(pos + V(5, 5, 11), pos + V(0, 3.4, -9), 58, 14 * (1 - k))
		end)
		swirl(CFrame.new(0, -120, 0), 0.02)
		swirl2(CFrame.new(0, -120, 0), 0.02)
		watch(c, function(k)
			cam(pos + V(6, 9 + k, 14), pos + V(0, 1.5, -9), 62)
		end)
		FX.Mood()
	end
	function scenes.WarpingGiantShuriken(c)
		local p, S, pos, color = begin(c, 2)
		local giant = prop(c, "P_CrimsonArmor", hex("4AA8FF"), 0.42)
		local stars = {}
		for i = 1, 4 do
			stars[i] = prop(c, "FX_Star", i % 2 == 0 and WHITE or color, 0.05, true)
		end
		FX.Mood(hex("88B4E8"), -0.28, 0.4, -0.3)
		run(c, 1.0, function(k) -- both eyes, for once
			face(p, k < 0.5 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.3, -0.5, -1.15, 80), reach(-0.3, -0.5, -1.15, 80)
			if k > 0.5 and c.once("eyes") then
				glint(p.cf * (V(-0.4, 0.15, -1.1) * S), 1.9, hex("FF3344"))
				glint(p.cf * (V(0.4, 0.15, -1.1) * S), 1.9, hex("FF3344"))
				FX.ImpactFrame(hex("FF3344"))
				FX.Sound("draw", 0.5, 1.4)
			end
			cam(pos + V(0, 3.6, 9 - k * 2.4), pos + V(0, 3.6, 0), 42, k * 10)
		end)
		local chest = pos + V(0, 11, 5)
		local function ring(i: number, t: number, r: number): Vector3
			local a = i * pi / 2 + t * 2.2
			return chest + V(cos(a) * r, 2 + sin(a) * r * 0.55, -8)
		end
		FX.Sound("boom", 0.6, 1.4)
		run(c, 2.6, function(k, dt, t) -- the blue giant; four blades start to turn around it
			local up = out(k * 2)
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0, S, 1)
			p.rh, p.lh = reach(1.4, 0.5, -0.5), reach(-1.4, 0.5, -0.5)
			giant(CFrame.new(chest - V(0, (1 - up) * 12, 0)), 1.25 * up)
			for i, s in stars do
				local on = out(seg(k, 0.25 + i * 0.1, 0.45 + i * 0.1))
				s(CFrame.new(ring(i, t, 11)) * A(rad(60), t * 20, 0), V(1, 3, 1) * math.max(0.02, 4.4 * on))
				if on > 0 and c.once("s" .. i) then
					FX.Sound("draw", 0.7 + i * 0.12, 1)
					FX.Shake(0.5)
				end
			end
			if every(t, dt, 14) then
				FX.Sound("slash", 1.3, 0.25)
			end
			cam(pos + V(20 - k * 6, 6, -16 + k * 4), chest - V(0, 2, 2), 62, 5)
		end)
		run(c, c.data.HitAt, function(k, _, t) -- thrown one after another
			giant(CFrame.new(chest) * A(rad(-10 * k), 0, 0), 1.25)
			p.rh, p.lh = reach(0.8, 0.6 - k, -1.4), reach(-0.8, 0.6 - k, -1.4)
			for i, s in stars do
				local go = inn(seg(k, (i - 1) * 0.16, (i - 1) * 0.16 + 0.5), 1.6)
				s(CFrame.new(ring(i, t, 11):Lerp(V(BOSS.X + (i - 2.5) * 4, FLOOR + 4, BOSS.Z + 8), go)) * A(rad(60 * (1 - go)), t * 30, 0), V(1, 3, 1) * math.max(0.02, 4.4 * (go < 1 and 1 or 0)))
				if go > 0 and c.once("go" .. i) then
					FX.Sound("lunge", 0.8 + i * 0.1, 1.2)
				end
			end
			cam(pos + V(12, 9 + k * 3, 21), pos + V(0, 6, -12), 66, -4)
		end)
		for _, s in stars do
			s(CFrame.new(0, -120, 0), 0.02)
		end
		slam(color, 2.4)
		watch(c, function(k)
			giant(CFrame.new(chest), 1.25 * (1 - inn(k)))
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------------------------------- CRIMSON MOON LEGEND
	-- arms folded unless it is worth his while
	local function folded(p: any)
		p.rh, p.lh = reach(-0.35, -0.42, -1.12, 0, 80), reach(0.35, -0.55, -1.08, 0, -80)
	end
	function scenes.GreatFireWave(c)
		local p, S, pos, color = begin(c)
		local fires = {}
		for i = 1, 5 do
			fires[i] = blaze(c, color, HOT, 0.1)
		end
		run(c, 0.7, function(k, _, t) -- breathes in; keeps breathing in
			face(p, "Shut", "Blow")
			seal(p, t)
			p.squash = V(1 + k * 0.18, 1 + k * 0.1, 1 + k * 0.22)
			p.cf = body(pos, pi - 0.5, S, 0, rad(12 * k))
			if c.once("in") then FX.Sound("wind", 1.5, 0.9, 0.7) end
			cam(pos + V(2, 3, 8.6 - k), pos + V(0, 3.4, 0), 46, 4)
		end)
		FX.Sound("boom", 0.7, 1.2)
		run(c, c.data.HitAt, function(k, dt, t)
			face(p, "Open", "Open")
			p.squash = V(1.18 - k * 0.2, 1.1 - k * 0.12, 1.1)
			p.cf = body(pos, 0, S, 0, rad(-14))
			local mouth = pos + V(0, 2.4, -2.4)
			for i, f in fires do
				local e = out(seg(k, i * 0.06, i * 0.06 + 0.7))
				f(mouth:Lerp(V(pos.X + (i - 3) * 6, FLOOR, pos.Z - 10), e), 1 + 3.2 * e, 1.5 + 6 * e, t * 1.4 + i)
			end
			if every(t, dt, 20) then
				FX.Burst(mouth, "spark", 6, HOT, color, 40, 2, 0.5)
				FX.Shake(0.6)
			end
			cam(pos + V(9, 4 + k * 3, 6 + k * 5), pos + V(0, 3, -6), 60, 6)
		end)
		for i, f in fires do
			f(V(0, -140 - i, 0), 0.02, 0.02, 0)
		end
		watch(c, function(k)
			p.point = false
			folded(p)
			p.squash = Vector3.one
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S)
			cam(pos + V(7, 9 + k, 15), pos + V(0, 2, -10), 66)
		end)
	end
	function scenes.TimberSerpent(c)
		local p, S, pos, color = begin(c)
		local head = prop(c, "P_WoodDragon")
		local neck = {}
		for i = 1, 14 do
			neck[i] = keep(c, FX.Ball(V(0, -120, 0), 1, hex("8A5E30"), 0, Enum.Material.Wood))
		end
		local function path(s: number): Vector3 -- coils up around him, then leans out over the street
			local a = s * 9
			local r = 5.5 - s * 1.2
			return pos + V(sin(a) * r, s * 11, cos(a) * r - math.max(0, s - 0.7) * 26)
		end
		run(c, 0.5, function(k, _, t)
			face(p, "Shut", "Smirk")
			seal(p, t)
			p.cf = body(pos, pi, S)
			if c.once("rumble") then
				FX.Sound("boom", 0.5, 0.9)
				FX.Shake(1)
				FX.Puffs(pos, 8, 7, 1.6, hex("8A6A48"), 0.8, 2)
			end
			cam(pos + V(0, 2.6, 9 - k), pos + V(0, 3.2, 0), 48)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			face(p, "Open", "Smirk")
			folded(p)
			p.point = false
			p.cf = body(pos, pi * (1 - out(k)), S)
			local s = out(k, 1.6)
			local at, ahead = path(s), path(s + 0.03)
			head(CFrame.lookAt(at, ahead + V(0, 0, -0.05)), 0.75 * math.min(1, k * 5))
			for i, n in neck do
				local q = s - i * 0.055
				local d = q > 0 and 3.1 - i * 0.12 or 0.05
				n.Size, n.CFrame = V(d, d, d), CFrame.new(q > 0 and path(q) or V(0, -120, 0)) * A(i, i * 2, 0)
			end
			if every(t, dt, 12) then
				FX.Puffs(V(at.X, FLOOR + 0.4, at.Z), 2, 2, 1, hex("8A6A48"), 0.6, 1)
			end
			cam(pos + V(13, 4 + k * 5, 14), pos + V(0, 5 + k * 2, -2), 62, -5)
		end)
		head(CFrame.new(0, -120, 0), 0.02)
		watch(c, function(k)
			for i, n in neck do
				n.Transparency = math.min(1, k * 2 + i * 0.02)
			end
			cam(pos + V(7, 10, 15), pos + V(0, 2, -10), 64)
			local _ = color
		end)
	end
	function scenes.TwinMeteorFall(c)
		local p, S, pos, color = begin(c, 2)
		local first, second = statue(c, "TwinMeteor"), statue(c, "TwinMeteor")
		local trail = blaze(c, color, HOT, 0.3)
		FX.Mood(hex("D88A6A"), -0.25, 0.5, -0.2)
		run(c, 1.2, function(k, dt, t) -- one finger, straight up
			face(p, k < 0.4 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi, S, k * 1.5)
			p.point = true
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(reach(0.75, 1.7, -0.3, 90), out(k * 1.8)), reach(-0.4, -0.42, -1.1, 0, -80)
			if every(t, dt, 9) then
				FX.Puffs(pos + V(0, 0.3, 0), 3, 6, 0.8, hex("CFC0BC"), 0.7, 5)
				FX.Shake(0.3)
			end
			cam(pos + V(1.5, 2.2 + k, 11 - k * 2), pos + V(0, 4.2 + k, 0), 46, -4)
		end)
		FX.Sound("boom", 0.35, 1.6)
		local high = V(pos.X * 0.4, FLOOR + 95, -42)
		run(c, 2.6, function(k, dt, t) -- the camera follows the finger: the sky is coming down
			local e = inn(k, 1.4)
			first(CFrame.new(high:Lerp(V(high.X, FLOOR + 38, -26), e)) * A(t * 0.5, t * 0.3, 0), 1.5)
			second(CFrame.new(high + V(10, 40, -14)) * A(t * 0.3, 1, 0), 0.01)
			p.cf = body(pos, 0, S, 1.5)
			trail(high:Lerp(V(high.X, FLOOR + 48, -26), e), 9, 26, t)
			if every(t, dt, 10) then
				FX.Shake(0.5 + k)
			end
			cam(pos + V(5, 1.4, 13), pos:Lerp(high:Lerp(V(high.X, FLOOR + 38, -26), e), 0.5) + V(0, 5, 0), 70, 5)
		end)
		run(c, 3.2, function(k, _, t) -- cut to him: "And how will you stop the second one?"
			face(p, "Open", "Grin")
			p.point = false
			folded(p)
			p.cf = body(pos, pi, S, 1.5, rad(6))
			first(CFrame.new(high.X, FLOOR + 38 - k * 8, -26) * A(t * 0.5, t * 0.3, 0), 1.5)
			second(CFrame.new(high.X + 13, FLOOR + 62 - k * 8, -36) * A(t * 0.3, 1, 0), 1.9)
			trail(V(0, -160, 0), 0.02, 0.02, 0)
			if c.once("face") then
				FX.Sound("draw", 0.5, 1.4)
			end
			cam(pos + V(-2, 2.2, 8.4 - k), pos + V(1.2, 5.6, 0), 56, -8)
		end)
		FX.Sound("wind", 0.5, 1.8, 1.4)
		run(c, c.data.HitAt, function(k, _, t)
			local e = inn(k, 2)
			p.cf = body(pos, 0, S, 1.5)
			first(CFrame.new(V(high.X, FLOOR + 30, -26):Lerp(V(pos.X * 0.5, FLOOR + 4, (pos.Z + BOSS.Z) / 2), e)) * A(t * 0.6, t * 0.4, 0), 1.5 - e * 0.7)
			second(CFrame.new(high.X + 13, FLOOR + 54 - k * 6, -36) * A(t * 0.3, 1, 0), 1.9)
			trail(V(high.X, FLOOR + 40, -26):Lerp(V(pos.X * 0.5, FLOOR + 12, (pos.Z + BOSS.Z) / 2), e), 8, 24, t)
			cam(pos + V(16, 6 + k * 7, 25), pos + V(0, 12 - k * 8, -14), 70, 4)
		end)
		slam(color, 3)
		local from2 = V(high.X + 13, FLOOR + 48, -36)
		watch(c, function(k, t) -- the first breaks up as the second arrives
			first(CFrame.new(0, -160, 0), 0.01)
			local e = inn(seg(k, 0, 0.58), 2)
			second(CFrame.new(from2:Lerp(V(BOSS.X, FLOOR + 4, BOSS.Z + 6), e)) * A(t * 0.6, 1, 0), e < 1 and 1.9 - e * 0.8 or 0.01)
			trail(e < 1 and from2:Lerp(V(BOSS.X, FLOOR + 12, BOSS.Z + 6), e) or V(0, -160, 0), 9, 26, t)
			face(p, "Open", "Grin")
			p.cf = body(pos, 0, S, 1.5 * (1 - k))
			street(c, k)
		end)
	end

	------------------------------------------------------------------------------------------- TATTOOED CURSE TYRANT
	-- bored, then delighted
	function scenes.InvisibleCrossCut(c)
		local p, S, pos, color = begin(c)
		run(c, 0.75, function(k) -- looks at his nails
			face(p, "Shut", "Smirk")
			p.cf = body(pos, pi - 0.45, S, 0, rad(7))
			p.rh, p.lh = reach(0.75, 0.05, -1.1, 70, 30), reach(-1.1, -0.65, 0.1)
			cam(pos + V(1.8, 3, 8 - k * 1.2), pos + V(0.2, 3.3, 0), 44, 4)
		end)
		run(c, c.data.HitAt, function(k) -- one lazy flick
			face(p, "Open", "Grin")
			local f = out(seg(k, 0.35, 0.7))
			p.point = true
			p.cf = body(pos, (pi - 0.45) * (1 - out(k * 2.6)), S)
			p.rh = reach(-0.5, 0.5, -1.2):Lerp(reach(1.5, 0.15, -0.9), f)
			if f > 0 and c.once("flick") then
				for i = -1, 1 do
					FX.Cut(CFrame.new(pos + V(0, 3.5 + i * 1.4, -4)) * A(0, 0, rad(i * 34 + 12)), 17, i == 0 and WHITE or color, 0.4, 0.6)
				end
				FX.Sound("slash", 0.7, 1.6)
				FX.Sound("slash", 1.1, 1)
				FX.ImpactFrame(color)
				FX.Shake(1.2)
			end
			cam(pos + V(-5.5, 3.4, 8), pos + V(0, 3.2, -3), 54, -6)
		end)
		watch(c, function(k)
			p.point = false
			p.cf = body(pos, 0, S, 0, rad(6))
			cam(pos + V(5, 8, 14), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.FlameArrowBlast(c)
		local p, S, pos, color = begin(c)
		local shaft = keep(c, FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), HOT, 0))
		local fire = blaze(c, color, HOT, 0.1)
		local tip = prop(c, "FX_Flame", HOT, 0.05, true)
		FX.Mood(hex("FFA27A"), -0.2, 0.3, -0.1)
		run(c, 0.6, function(k, _, t) -- opens the furnace between two palms
			face(p, "Open", "Grin")
			p.cf = body(pos, pi, S, 0, rad(3))
			local gap = 0.25 + out(k) * 0.9
			p.rh, p.lh = reach(gap, -0.1, -1.25, 0, 80), reach(-gap, -0.1, -1.25, 0, -80)
			local at = p.cf * (V(0, -0.1, -1.35) * S)
			fire(at - V(0, 0.8, 0), 0.9 * k, 2.2 * k, t)
			shaft.Size, shaft.CFrame = V(gap * S * 1.9, 0.35, 0.35), CFrame.new(at)
			if c.once("lit") then FX.Sound("boom", 1.4, 0.8) end
			cam(pos + V(0, 3, 9 - k * 2), pos + V(0, 3.1, 0), 46)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- draws it like a bow with no bow
			face(p, "Open", "Open")
			local d = out(k * 1.3)
			p.cf = body(pos, 0, S, 0, rad(5 * d))
			p.lh, p.rh = reach(-0.15, 0.25, -1.7), reach(0.35, 0.25, -1.0 + d * 1.7)
			local a, b = p.cf * (V(0.3, 0.25, -1.0 + d * 1.7) * S), p.cf * (V(-0.05, 0.25, -2.6) * S)
			shaft.Size, shaft.CFrame = V(0.4, 0.4, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b)
			tip(CFrame.lookAt(b, b + (b - a)) * A(-pi / 2, t * 11, 0), V(0.9, 1.6, 0.9) * (0.6 + d))
			fire(b - V(0, 1.4, 0), 1.2 * d, 3.4 * d, t)
			if every(t, dt, 22) then
				FX.Burst(b, "spark", 4, HOT, color, 16, 1.2, 0.4, V(0, 16, 0))
			end
			cam(pos + V(7.5, 3.6, -3 + k * 9), pos + V(0, 3.6, -1.5), 54, 6)
		end)
		shaft.CFrame = CFrame.new(0, -120, 0)
		tip(CFrame.new(0, -120, 0), 0.02)
		fire(V(0, -160, 0), 0.02, 0.02, 0)
		FX.SpeedLines(0.3, HOT)
		FX.Sound("lunge", 0.6, 1.6)
		watch(c, function(k)
			p.rh, p.lh = reach(1.5, 0.3, 0.2), reach(-1.2, 0.3, -1)
			p.cf = body(pos, 0, S, 0, rad(-6))
			cam(pos + V(6, 9, 14), pos + V(0, 2, -11), 64)
			local _ = k
		end)
	end
	function scenes.CursedShrine(c)
		local p, S, pos, color = begin(c, 2)
		local shrine = statue(c, "CursedShrine")
		local pool = keep(c, FX.Mesh("FX_Shock", CFrame.new(pos), 0.1, hex("5A0A16"), 0.1))
		local base = pool.Size / 0.1
		run(c, 1.25, function(k) -- the sign, close enough to count the rings under his eyes
			face(p, k < 0.55 and "Shut" or "Open", k < 0.55 and "Smirk" or "Grin")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.17, -0.28, -1.22, 88, 0, 12), reach(-0.17, -0.28, -1.22, 88, 0, -12)
			p.point = true
			FX.Mood(hex("C87078"), -0.55 * smooth(k), 0.05, -0.5 * k)
			if k > 0.55 and c.once("open") then
				glint(p.cf * (V(0.42, 0.15, -1.1) * S), 1.6, hex("FF3344"))
				FX.Sound("draw", 0.45, 1.6)
			end
			cam(pos + V(0, 3.2, 8.6 - out(k) * 3), pos + V(0, 3.3, 0), 40, 3 - k * 3)
		end)
		slam(color, 2)
		FX.Sound("boom", 0.35, 1.8)
		local seat = pos + V(0, 13.5, 13)
		run(c, 2.9, function(k, dt, t) -- red water spreads; the shrine climbs out of it behind him
			local e = out(k, 2)
			local r = e * 40
			pool.Size, pool.CFrame = base * V(r, 1, r), CFrame.new(pos.X, FLOOR + 0.12, pos.Z)
			shrine(CFrame.new(seat - V(0, (1 - out(k * 1.3)) * 28, 0)) * A(0, sin(t * 40) * 0.004, 0), 1)
			face(p, "Open", "Grin")
			p.cf = body(pos, 0, S, k)
			p.point = false
			p.rh, p.lh = reach(1.5, 0.1 + k * 0.3, -0.2), reach(-1.5, 0.1 + k * 0.3, -0.2)
			if every(t, dt, 10) then
				FX.Shake(0.7)
				FX.Puffs(V(pos.X + rng:NextNumber(-12, 12), FLOOR + 0.4, pos.Z + 9), 2, 4, 2, hex("5A2A34"), 0.7, 3)
			end
			cam(pos + V(-15 + k * 9, 3 + k * 4, -21 + k * 4), pos + V(0, 5 + k * 5, 4), 64, -7 + k * 7)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- first the sound of one blade. Then all of them.
			shrine(CFrame.new(seat), 1)
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S, 1)
			if k > 0.3 and every(t, dt, 9 + k * 16) then
				local at = V(pos.X + rng:NextNumber(-12, 12), FLOOR + rng:NextNumber(2, 9), pos.Z - rng:NextNumber(4, 18))
				FX.Cut(CFrame.new(at) * A(0, rng:NextNumber(-0.5, 0.5), rng:NextNumber(-1.2, 1.2)), 15, rng:NextNumber() < 0.5 and WHITE or color, 0.3, 0.5)
				FX.Sound("slash", rng:NextNumber(0.8, 1.7), 0.7)
				FX.Shake(0.4)
			end
			cam(pos + V(9 * k, 10 + k * 2, -23 + k * 2), seat:Lerp(pos, 0.45), 66, 3)
		end)
		slam(color, 2.6)
		watch(c, function(k, t)
			local hold = 1 - inn(seg(k, 0.6, 1))
			shrine(CFrame.new(seat - V(0, (1 - hold) * 26, 0)), 1)
			pool.Transparency = 0.1 + (1 - hold) * 0.9
			p.cf = body(pos, 0, S, 1)
			local _ = t
			-- the lens stands at the shrine's gate, next to him, and watches the street come apart
			cam(pos + V(7, 12 + k * 5, 7 + k * 4), V(pos.X * 0.4, FLOOR + 2, (pos.Z + BOSS.Z) / 2), 68, 3 * (1 - k))
		end)
		FX.Mood()
	end

	------------------------------------------------------------------------------------------- BLACK FLASH
	-- a boxer: guard up, weight on his toes
	local function guard(p: any, t: number)
		local b = sin(t * 14) * 0.06
		p.rh, p.lh = reach(0.55, -0.05 + b, -1.15, 20), reach(-0.6, 0.02 - b, -1.3, 20)
	end
	function scenes.DelayedEchoPunch(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k, _, t)
			face(p, "Open", "Smirk")
			guard(p, t)
			p.cf = body(pos + V(sin(t * 9) * 0.6, 0, 0), pi - 0.3, S, abs(sin(t * 9)) * 0.5)
			p.fire, p.flow = seg(k, 0.5, 1) * 0.9, V(0, 1, 0)
			cam(pos + V(-2, 2.8, 8.4), pos + V(0, 3.2, 0), 48, -3)
		end)
		run(c, c.data.HitAt, function(k) -- the fist, and a beat later the energy
			face(p, "Open", "Open")
			local go = out(seg(k, 0.25, 0.5), 2)
			p.cf = body(pos - V(0, 0, go * 1.5), 0.7 * (1 - go), S, 0, rad(-20 * go))
			p.rh, p.lh = reach(1.2, -0.1, 0.8):Lerp(reach(0.2, 0.05, -2), go), reach(-0.9, 0, -0.9)
			p.fist, p.fire, p.flow = 1 + go * 0.8, 1, V(0, 0.4, 1)
			local h = c.rig:HandWorld().Position
			for i, at in { 0.5, 0.82 } do
				if k > at and c.once("hit" .. i) then
					FX.Star(CFrame.new(h + V(0, 0, -1)), i == 1 and 2.4 or 4.6, i == 1 and WHITE or color, 0.3)
					FX.Ring(CFrame.new(h) * A(pi / 2, 0, 0), 0.5, i == 1 and 4 or 9, i == 1 and WHITE or color, 0.35, "FX_Ring")
					FX.Sound("land", i == 1 and 1.3 or 0.7, 1.4)
					FX.Shake(i == 1 and 0.6 or 1.4)
				end
			end
			cam(pos + V(7.5, 3, -3), pos + V(0, 3, -2.4), 54, 6)
		end)
		watch(c, function(k)
			p.fist, p.fire = 1, 1 - k
			p.cf = body(pos, 0, S)
			cam(pos + V(6, 7, 14), pos + V(0, 2, -9), 62)
		end)
	end
	function scenes.DarkSparkCombo(c)
		local p, S, pos, color = begin(c)
		run(c, c.data.HitAt, function(k, dt, t) -- left, right, left, right: every one of them lands on the spark
			local n = math.min(3, floor(k * 4))
			local f = k * 4 - n
			local side = n % 2 == 0 and 1 or -1
			face(p, "Open", f > 0.4 and "Open" or "Smirk")
			local go = f < 0.45 and inn(f / 0.45, 1.6) or 1 - (f - 0.45) * 0.6
			p.cf = body(pos, side * lerp(0.7, -0.3, go), S, 0, rad(-16 * go))
			local fist, rest = reach(side * 0.25, 0.05, -1.95), reach(side * -0.8, 0, -0.8)
			if side > 0 then
				p.rh, p.lh = reach(1.2, 0, 0.7):Lerp(fist, go), rest
			else
				p.lh, p.rh = reach(-1.2, 0, 0.7):Lerp(fist, go), rest
			end
			if f > 0.42 and c.once("bf" .. n) then
				local h = c.rig:HandWorld(side < 0).Position
				crackle(h, 4 + n, color, 4, 0.5)
				crackle(h, 3 + n, Color3.new(0, 0, 0), 3, 0.8)
				FX.Star(CFrame.new(h - V(0, 0, 1)), 2.6 + n, color, 0.25)
				FX.Sound("boom", 1.5 - n * 0.15, 1)
				FX.Sound("slash", 0.6, 0.8)
				FX.Shake(0.8 + n * 0.4)
				if n == 3 then
					FX.ImpactFrame(color)
				end
			end
			cam(pos + V(side * 6.5, 3 + n * 0.3, -7.5 + n * 0.4), pos + V(0, 3.1, -1), 56, side * -6)
			local _ = dt
			local _ = t
		end)
		watch(c, function(k)
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S, 0, rad(-10 * (1 - k)))
			cam(pos + V(6, 8, 14), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.PerfectDarkStrike(c)
		local p, S, pos, color = begin(c, 2.2)
		FX.Mood(hex("B8909A"), -0.3, 0.4, -0.5)
		run(c, 1.2, function(k, dt, t) -- breath, focus; everything that is not him goes quiet
			face(p, "Shut", "Smirk")
			p.cf = body(pos, pi, S, 0, rad(-5 * k))
			p.rh, p.lh = reach(1.1, -0.65, -0.45), reach(-1.1, -0.65, -0.45)
			if every(t, dt, 5) then
				FX.Ring(pos + V(0, 0.4, 0), 10, 1, WHITE, 0.5)
				FX.Sound("tick", 0.6, 1.2)
			end
			cam(pos + V(0, 2.8 + k * 0.4, 12 - k * 4.5), pos + V(0, 3.6, 0), 42)
		end)
		run(c, 2.5, function(k, dt, t) -- the fist goes back; black sparks climb the arm
			face(p, "Open", k > 0.6 and "Open" or "Smirk")
			local pull = out(k, 2)
			local shiver = sin(t * 70) * 0.03 * k
			p.cf = body(pos, 0.95 * pull, S, -0.3 * pull, rad(8 * pull))
			p.rh, p.lh = reach(1.35 + shiver, -0.05, 0.5 + pull * 0.9), reach(-0.5, 0.1, -1.4)
			p.rf, p.lf = foot(0.6, -1.45, 0.7 * pull), foot(-0.5, -1.45, -0.6 * pull)
			p.fist, p.fire, p.flow = 1 + k * 0.7, 0.4 + k * 0.9, V(0, 1, 0)
			local h = c.rig:HandWorld().Position
			if every(t, dt, 12 + k * 14) then
				crackle(h, 2 + k * 4, color, 2, 0.35)
				crackle(h, 1.6 + k * 3, Color3.new(0, 0, 0), 2, 0.6)
				FX.Sound("slash", 1.8 - k * 0.6, 0.35)
				FX.Shake(0.2 + k * 0.6)
			end
			cam(pos + V(-7.4 + k, 2.4, -7.5 + k * 1.5), pos + V(0.4, 3.4, 0.6), 54, -8)
		end)
		run(c, c.data.HitAt, function(k, _, t) -- time stops just before it lands
			local go = k < 0.25 and out(k / 0.25) * 0.82 or k < 0.8 and 0.82 + k * 0.03 or lerp(0.85, 1, seg(k, 0.8, 1))
			face(p, "Open", "Open")
			p.cf = body(pos - V(0, 0, go * 3), 0.95 - go * 1.25, S, 0, rad(8 - 32 * go))
			p.rh, p.lh = reach(1.35, -0.05, 1.4):Lerp(reach(0.15, 0.1, -2.3), go), reach(-1.2, -0.1, 0.5)
			p.fist, p.fire = 2, 1.3 * (1 - go)
			local h = c.rig:HandWorld().Position
			if k > 0.25 and c.once("stop") then
				FX.Mood(hex("FF6070"), -0.5, 0.02, -1)
				FX.Sound("draw", 0.4, 1.8)
			end
			if k > 0.25 and floor(t * 24) % 2 == 0 then
				crackle(h - V(0, 0, 1.4), 5.5, color, 1, 0.5)
			end
			cam(pos + V(5.5 - k * 1.2, 2.6, -11.5), h + V(0, 0.2, 1.4), 50, 9)
		end)
		FX.Mood(color:Lerp(WHITE, 0.6), 0, 0.1, 0)
		slam(color, 3)
		crackle(pos + V(0, 4, -8), 14, color, 8, 0.9)
		watch(c, function(k)
			face(p, "Open", "Open")
			p.fist = 2 - k
			p.cf = body(pos - V(0, 0, 3), -0.3, S, 0, rad(-24 * (1 - k)))
			street(c, k)
		end)
	end

	------------------------------------------------------------------------------------------- SHADOW BEAST SUMMONER
	-- shadow puppets: the hands make the animal, the ground gives it up
	local function puddle(c: any): (Vector3, number) -> ()
		local m = keep(c, FX.Mesh("FX_Shock", CFrame.new(0, -120, 0), 0.1, hex("05060C"), 0.05))
		m.Material = Enum.Material.SmoothPlastic
		local base = m.Size / 0.1
		return function(at: Vector3, r: number)
			m.Size, m.CFrame = base * V(math.max(r, 0.02), 0.6, math.max(r, 0.02)), CFrame.new(at.X, FLOOR + 0.15, at.Z)
		end
	end
	function scenes.TwinShadowWolves(c)
		local p, S, pos, color = begin(c)
		local pool = puddle(c)
		local dogs = { prop(c, "P_Wolf"), prop(c, "P_Wolf", hex("E8ECF4")) }
		run(c, 0.65, function(k) -- the dog, made of two hands
			face(p, "Shut", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.3, 0.05, -1.25, 20, 60), reach(-0.12, 0.05, -1.3, 0, -60)
			pool(pos, 6 * out(k))
			cam(pos + V(0, 3, 8.4 - k), pos + V(0, 3.2, 0), 46, -3)
		end)
		run(c, c.data.HitAt, function(k) -- both leap out of the dark at once
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi * (1 - out(k * 2)), S)
			p.rh = reach(1.0, 0.25, -1.3)
			pool(pos, 6)
			for i, d in dogs do
				local side = i == 1 and -1 or 1
				local e = seg(k, 0.1 * i, 0.85 + 0.05 * i)
				local at = pos + V(side * (2 + e * 3), sin(e * pi * 0.9) * 4 + 1.6 - (1 - math.min(1, e * 4)) * 4, 2 - e * 11)
				d(CFrame.new(at) * A(rad(24 - 52 * e), side * -0.1, 0), 1.15)
				if e > 0 and c.once("dog" .. i) then
					FX.Sound("lunge", 0.8 + i * 0.2, 1)
					FX.Puffs(pos + V(side * 2, 0.4, 2), 4, 3, 1.1, INK, 0.5, 2)
				end
			end
			cam(pos + V(8 - k * 2, 2.4, -7 + k * 2), pos + V(0, 3, -2), 58, 7)
		end)
		for _, d in dogs do
			d(CFrame.new(0, -120, 0), 0.02)
		end
		watch(c, function(k)
			pool(pos, 6 * (1 - k))
			p.cf = body(pos, 0, S)
			local _ = color
			cam(pos + V(6, 9, 14), pos + V(0, 2, -9), 64)
		end)
	end
	function scenes.ThunderbirdStrike(c)
		local p, S, pos, color = begin(c)
		local pool = puddle(c)
		local bird = prop(c, "P_Thunderbird")
		run(c, 0.65, function(k) -- wings, made of two hands
			face(p, "Shut", "Smirk")
			p.cf = body(pos, pi, S)
			local flap = sin(k * 14) * 0.18
			p.rh, p.lh = reach(0.55, 0.2 + flap, -1.15, 0, 90, 20), reach(-0.55, 0.2 + flap, -1.15, 0, -90, -20)
			pool(pos + V(0, 0, 2), 7 * out(k))
			cam(pos + V(0, 3, 8.6 - k), pos + V(0, 3.2, 0), 46, 3)
		end)
		FX.Sound("wind", 1.2, 1.2, 0.8)
		run(c, c.data.HitAt, function(k, dt, t) -- it rises over his shoulders and takes the light with it
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0, S)
			p.rh, p.lh = reach(1.1, 0.9, -0.8), reach(-1.1, 0.9, -0.8)
			pool(pos + V(0, 0, 2), 7 * (1 - k))
			local e = out(k, 2)
			local beat = sin(t * 16)
			local at = pos + V(0, 1 + e * 12 + beat * 0.5, 3 - k * 2)
			bird(CFrame.new(at) * A(rad(18 - 14 * e), 0, beat * 0.05), 2.1 * math.min(1, k * 4))
			if every(t, dt, 13) then
				crackle(at, 6, color, 2, 0.3)
				FX.Sound("boom", 2.2, 0.3)
				FX.Shake(0.4)
			end
			cam(pos + V(9 - k * 3, 2.4, -14), pos + V(0, 4 + e * 5, 0), 62, -6)
		end)
		bird(CFrame.new(0, -120, 0), 0.02)
		watch(c, function(k)
			cam(pos + V(7, 10 + k * 2, 16), pos + V(0, 4, -10), 66)
		end)
	end
	function scenes.EightTurnWheelGuardian(c)
		local p, S, pos, color = begin(c, 2)
		local wheel = statue(c, "EightTurnWheel")
		local pool = puddle(c)
		local wolves = { prop(c, "P_Wolf"), prop(c, "P_Wolf") }
		FX.Mood(hex("8A90B8"), -0.4, 0.5, -0.5)
		run(c, 1.3, function(k, dt, t) -- "With this treasure, I summon"
			face(p, "Shut", k > 0.4 and "Open" or "Smirk")
			p.cf = body(pos, pi, S, 0, rad(-6))
			p.rh, p.lh = reach(0.25, -0.15, -1.3, 0, 70), reach(-0.4, 0.15, -1.15, 0, -70)
			pool(pos, 14 * out(k))
			for i, w in wolves do
				local side = i == 1 and -1 or 1
				w(CFrame.new(pos + V(side * 6, -4 + out(seg(k, 0.3, 0.9)) * 6, 2)) * A(0, pi + side * 0.3, 0), 1.3)
			end
			if every(t, dt, 6) then
				FX.Shake(0.4)
				FX.Sound("boom", 0.6, 0.4)
			end
			cam(pos + V(0, 2.6, 15 - k * 4), pos + V(0, 3.6, 0), 48)
		end)
		local n = -1
		local turn = 0
		run(c, c.data.HitAt, function(k, dt, t) -- the wheel comes up over his head; it clicks, and clicks
			local up = out(k * 2.2)
			face(p, "Open", k > 0.5 and "Grin" or "Smirk")
			p.cf = body(pos, pi, S, k)
			p.rh, p.lh = reach(1.35, 0.7, -0.2), reach(-1.35, 0.7, -0.2)
			pool(pos, 14)
			for i, w in wolves do
				local side = i == 1 and -1 or 1
				w(CFrame.new(pos + V(side * 6, 2 - k * 6, 2)) * A(0, pi + side * 0.3, 0), 1.3)
			end
			local step = floor(seg(k, 0.35, 1) * 5)
			if step ~= n then
				n = step
				if n > 0 then
					FX.Sound("tick", 0.5 + n * 0.08, 2)
					FX.Sound("boom", 0.8 + n * 0.1, 0.8)
					FX.Ring(CFrame.new(pos + V(0, 11, 0)), 3, 12, color, 0.4, "FX_Ring")
					FX.Shake(0.8 + n * 0.2)
				end
			end
			turn += (n * pi / 4 - turn) * math.min(1, dt * 22)
			wheel(CFrame.new(pos + V(0, 3 + up * 8, 0)) * A(rad(-14), 0, 0) * A(0, turn, 0), 0.09 * up)
			cam(pos + V(sin(k * 1.4 - 0.7) * 16, 2 + k * 3, cos(k * 1.4 - 0.7) * 16), pos + V(0, 6.5, 0), 56, 5)
			local _ = t
		end)
		slam(color, 2)
		FX.Mood(color:Lerp(WHITE, 0.6), -0.1, 0.3, -0.1)
		local from = pos + V(0, 11, 0)
		watch(c, function(k, t) -- it rolls out over the street and turns once for every blow
			local e = seg(k, 0, 0.85)
			wheel(CFrame.new(from:Lerp(V(BOSS.X, FLOOR + 13, BOSS.Z + 6), smooth(e))) * A(rad(-14), 0, 0) * A(0, floor(t / 0.15) * pi / 4, 0), 0.09 + e * 0.1)
			pool(pos, 14 * (1 - k))
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
		FX.Mood()
	end

	------------------------------------------------------------------------------------------- GOLDEN SMILE CHAMPION
	-- chest out, smile first
	local function proud(p: any)
		p.rh, p.lh = reach(1.12, -0.55, -0.1, 0, 0, 40), reach(-1.12, -0.55, -0.1, 0, 0, -40)
		p.squash = V(1.06, 1.08, 1.0)
	end
	function scenes.UpdraftPunch(c)
		local p, S, pos, color = begin(c)
		run(c, 0.55, function(k)
			face(p, "Happy", "Grin")
			proud(p)
			p.cf = body(pos, pi, S, 0, rad(8 * out(k)))
			if k > 0.35 and c.once("teeth") then
				glint(p.cf * (V(0.2, -0.35, -1.15) * S), 1.8)
			end
			cam(pos + V(0, 2, 8.6 - k), pos + V(0, 3.5, 0), 48)
		end)
		run(c, c.data.HitAt, function(k) -- the arm grows on the way back
			face(p, "Open", "Grin")
			local pull, go = out(seg(k, 0, 0.6)), out(seg(k, 0.72, 0.95), 2)
			p.squash = Vector3.one
			p.cf = body(pos, 0.9 * pull * (1 - go) - 0.3 * go, S, 0, rad(8 * pull - 26 * go))
			p.rh, p.lh = reach(1.4, 0, 0.3 + pull):Lerp(reach(0.2, 0.1, -2.1), go), reach(-0.8, 0.1, -1.1)
			p.fist, p.armWidth = 1 + pull * 1.3, 0.13 + pull * 0.14
			if go > 0 and c.once("go") then
				FX.SpeedLines(0.35, WHITE)
				FX.Sound("lunge", 0.5, 1.8)
				FX.Ring(CFrame.new(pos + V(0, 3.4, -4)) * A(pi / 2, 0, 0), 1, 10, WHITE, 0.4, "FX_Ring")
				FX.Shake(1.4)
			end
			cam(pos + V(-7.4, 2.6, -6), pos + V(0, 3.2, -0.6), 56, -7)
			local _ = color
		end)
		watch(c, function(k)
			p.fist = 2.3 - k * 1.3
			p.cf = body(pos, -0.3 * (1 - k), S, 0, rad(-18 * (1 - k)))
			cam(pos + V(6, 8, 15), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.CrossChopAirburst(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k) -- a running start on the spot
			face(p, "Open", "Grin")
			p.cf = body(pos, 0.2, S, 0, rad(-12))
			local s = sin(k * 30)
			p.rf, p.lf = foot(0.42, -1.35, s * 0.8), foot(-0.42, -1.35, -s * 0.8)
			p.rh, p.lh = reach(1.25, 0, -s * 0.8), reach(-1.25, 0, s * 0.8)
			cam(pos + V(7, 2.4, -6.5), pos + V(0, 3, 0), 52, 6)
		end)
		FX.Sound("jump", 0.7, 1.3)
		run(c, c.data.HitAt, function(k) -- arms crossed over his chest like two blades; opens them mid-air
			face(p, "Open", "Open")
			local open = out(seg(k, 0.55, 0.8), 2)
			p.rf, p.lf = foot(0.4, -1.2, 0.7, -50), foot(-0.4, -1.1, 0.9, -60)
			p.cf = body(pos - V(0, 0, k * 3), 0, S, sin(k * pi) * 5, rad(-34))
			p.rh = reach(-0.55, 0.3, -1.3, 0, 60):Lerp(reach(1.75, 0.5, -0.5), open)
			p.lh = reach(0.55, 0.3, -1.3, 0, -60):Lerp(reach(-1.75, 0.5, -0.5), open)
			p.fist = 1.3
			if open > 0 and c.once("cross") then
				for i = -1, 1, 2 do
					FX.Slash(CFrame.lookAt(p.cf.Position, p.cf.Position - V(0, 0.2, 1)) * A(0, 0, rad(i * 45)), 8, i == 1 and color or HOT, 0.4, 6)
				end
				FX.Sound("slash", 0.6, 1.6)
				FX.Shake(1.3)
			end
			cam(pos + V(6.5, 4, -11), p.cf.Position + V(0, 0, 1), 58, -8)
		end)
		watch(c, function(k)
			p.fist = 1
			p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
			proud(p)
			p.cf = body(pos, 0, S, 3 * (1 - out(k * 2)))
			cam(pos + V(6, 9, 15), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.AllOutFinalPunch(c)
		local p, S, pos, color, blue = begin(c, 2.2)
		local wind = {}
		for i = 1, 4 do
			local m = keep(c, FX.Mesh("FX_Tornado", CFrame.new(0, -120, 0), 1, i % 2 == 0 and WHITE or color, 0.35))
			wind[i] = { m = m, base = m.Size }
		end
		local function storm(at: Vector3, r: number, t: number)
			for i, w in wind do
				local q = math.max(0.02, r * (0.5 + i * 0.22))
				w.m.Size = w.base * V(q, math.max(0.02, r * 0.8), q)
				w.m.CFrame = CFrame.new(at + V(0, (i - 1) * r * 0.7, 0)) * A(0, -t * (17 - i * 2) + i, 0)
			end
		end
		FX.Mood(hex("E8C88A"), -0.2, 0.4, -0.35)
		run(c, 1.2, function(k, dt, t) -- steam, a cough, a small tired smile
			face(p, "Shut", "Smirk")
			p.squash = V(0.94, 0.97, 0.94)
			p.cf = body(pos, pi - 0.15, S, 0, rad(-12 * (1 - k)))
			p.rh, p.lh = reach(1.15, -0.8, -0.1), reach(-1.15, -0.8, -0.1)
			if every(t, dt, 9) then
				FX.Puffs(pos + V(rng:NextNumber(-2, 2), 2, 0), 1, 1.5, 0.9, WHITE, 0.9, 6)
			end
			cam(pos + V(1.4, 2.8, 10.5 - k * 1.5), pos + V(0, 3.5, 0), 44, -3)
		end)
		FX.Sound("boom", 0.6, 1.5)
		FX.Ring(pos + V(0, 0.4, 0), 2, 16, color, 0.6)
		run(c, 2.9, function(k, dt, t) -- everything goes into the right arm
			face(p, "Open", "Grin")
			local pull = out(k, 1.6)
			p.squash = V(1.06, 1.08, 1.04)
			p.cf = body(pos, 1.0 * pull, S, 0, rad(10 * pull) + sin(t * 60) * 0.006)
			p.rh, p.lh = reach(1.45, 0.1, 0.3 + pull * 1.1), reach(-0.6, 0.1, -1.35)
			p.fist, p.armWidth = 1 + pull * 2, 0.13 + pull * 0.2
			p.fire, p.flow = k * 1.2, V(0, 1, 0)
			storm(pos, 4 + pull * 3.4, t)
			if every(t, dt, 13) then
				local a = rng:NextNumber(0, 6.28)
				FX.Puffs(pos + V(cos(a) * 9, 0.4, sin(a) * 9), 1, 2, 1.6, hex("E4DCE8"), 0.6, 4)
				FX.Sound("wind", 0.8 + k * 0.6, 0.7, 0.3)
				FX.Shake(0.4 + k * 0.7)
			end
			cam(pos + V(-10 + k * 2, 2 + k * 1.4, -11 + k), pos + V(0.6, 4, 0.8), 58, -9 + k * 4)
		end)
		local fist = prop(c, "GiantFist", color, 0.05)
		run(c, c.data.HitAt, function(k, dt, t) -- UNITED - STATES - OF -
			local go = out(seg(k, 0.55, 0.72), 2)
			face(p, "Open", "Open")
			p.cf = body(pos - V(0, 0, go * 2.4), 1.0 - go * 1.35, S, 0, rad(10 - 38 * go))
			p.rh = reach(1.45, 0.1, 1.4):Lerp(reach(0.1, 0.15, -2.2), go)
			p.fist, p.fire = 3, 1.4
			storm(pos, 7.4 * (1 - go * 0.6), t)
			local f = inn(seg(k, 0.7, 1), 1.6) -- the shape of the punch leaves the punch
			fist(CFrame.lookAt((pos + V(0, 5, -4)):Lerp(BOSS + V(0, 2, 6), f), BOSS) * FX.FLIP, f > 0 and 1.6 + f * 4.4 or 0.02)
			for i, at in { 0.05, 0.25, 0.45 } do
				if k > at and c.once("w" .. i) then
					FX.Sound("land", 0.9 - i * 0.12, 1.8)
					FX.Star(CFrame.new(c.rig:HandWorld().Position), 2 + i, i == 2 and WHITE or i == 1 and blue or color, 0.3)
					FX.Shake(0.8 + i * 0.3)
				end
			end
			if go > 0 and c.once("smash") then
				FX.SpeedLines(0.6, WHITE)
				FX.Sound("lunge", 0.4, 2)
				FX.Shake(2.6)
			end
			cam(pos + V(11, 5 + k * 5, 6 + k * 13), pos + V(0, 5, -5 - f * 8), 64, 7 - k * 7)
			local _ = dt
		end)
		fist(CFrame.new(0, -120, 0), 0.02)
		storm(V(0, -160, 0), 0.02, 0)
		slam(color, 3)
		watch(c, function(k) -- one fist stays up
			face(p, "Happy", "Grin")
			p.squash = Vector3.one
			p.fist, p.armWidth, p.fire = 1.4, 0.15, 0
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.9, 1.6, -0.2, 90), reach(-1.12, -0.55, -0.1)
			street(c, k)
		end)
	end

	------------------------------------------------------------------------------------------- BLAST PALM HOTHEAD
	-- both hands are weapons and his face is a third
	function scenes.ArmorPiercingBlast(c)
		local p, S, pos, color = begin(c)
		run(c, c.data.HitAt, function(k, dt, t) -- a circle of thumb and finger; light through the hole
			face(p, "Open", k > 0.5 and "Open" or "Grin")
			p.cf = body(pos, 0.25 * (1 - k), S, 0, rad(-6))
			p.rh, p.lh = reach(0.3, 0.2, -1.7), reach(0.0, 0.15, -1.35)
			local h = c.rig:HandWorld().Position
			if every(t, dt, 20) then
				FX.Burst(h, "spark", 5, HOT, color, 14, 1, 0.3)
				FX.Sound("tick", 1 + k, 0.8)
			end
			if k > 0.72 and c.once("bang") then
				FX.Star(CFrame.new(h - V(0, 0, 1)), 4.5, HOT, 0.3)
				FX.SpeedLines(0.35, HOT)
				FX.Sound("boom", 1.4, 1.2)
				FX.Shake(1.2)
			end
			cam(pos + V(-3.4 + k * 0.8, 3.8, -8.4 + k), pos + V(0.2, 3.5, -0.6), 48 - k * 6, 8)
		end)
		watch(c, function(k)
			face(p, "Open", "Grin")
			p.cf = body(pos + V(0, 0, 1.2 * (1 - k)), 0, S, 0, rad(12 * (1 - k)))
			cam(pos + V(6, 8, 14), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.StunGrenade(c)
		local p, S, pos, color = begin(c)
		local ball = orb(c, color, 1)
		run(c, 0.8, function(k, dt, t) -- squeezes light between two gauntlets
			face(p, "Open", "Grin")
			p.cf = body(pos, pi, S, 0, rad(-8 * k))
			local gap = 0.7 - k * 0.25 + sin(t * 50) * 0.02
			p.rh, p.lh = reach(gap, -0.1, -1.2, 0, 80), reach(-gap, -0.1, -1.2, 0, -80)
			ball(p.cf * (V(0, -0.1, -1.35) * S), 0.4 + k * 1.6)
			if every(t, dt, 16) then
				FX.Sound("boom", 2.2, 0.25)
				FX.Burst(p.cf * (V(0, -0.1, -1.4) * S), "spark", 6, WHITE, color, 18, 1, 0.3)
			end
			cam(pos + V(0, 2.6, 8.6 - k * 1.8), pos + V(0, 3.2, 0), 46, -4)
		end)
		run(c, c.data.HitAt, function(k) -- turns, throws it down
			face(p, "Shut", "Open")
			local e = out(k * 1.5)
			p.cf = body(pos, pi * (1 - e), S, sin(k * pi) * 2)
			p.rh, p.lh = reach(0.5, 1.1 - k * 1.6, -1.3), reach(-0.5, 1.1 - k * 1.6, -1.3)
			ball(p.cf * (V(0, 1.1 - k * 1.8, -1.7 - k) * S), 2)
			cam(pos + V(6, 4, 9), pos + V(0, 3, -4), 58, 4)
		end)
		ball(V(0, -90, 0), 0.1)
		watch(c, function(k)
			face(p, "Open", "Grin")
			p.cf = body(pos, 0, S)
			cam(pos + V(6, 9, 15), pos + V(0, 2, -9), 64)
			local _ = k
		end)
	end
	function scenes.SpinningFirestormDive(c)
		local p, S, pos, color = begin(c, 2.2)
		local storm = {}
		for i = 1, 5 do
			local m = keep(c, FX.Mesh("FX_Tornado", CFrame.new(0, -120, 0), 1, i % 2 == 0 and HOT or color, 0.15))
			storm[i] = { m = m, base = m.Size }
		end
		FX.Mood(hex("FFB07A"), -0.2, 0.4, -0.1)
		run(c, 0.9, function(k, dt, t) -- cracks his knuckles; sparks fall out
			face(p, "Open", "Grin")
			p.cf = body(pos, pi + 0.2, S, 0, rad(-6))
			p.rh, p.lh = reach(0.3, -0.35, -1.2, 0, 80), reach(-0.3, -0.35, -1.2, 0, -80)
			if every(t, dt, 9) then
				FX.Burst(p.cf * (V(0, -0.4, -1.4) * S), "spark", 10, HOT, color, 16, 1.2, 0.5, V(0, -30, 0))
				FX.Sound("boom", 2, 0.4)
			end
			cam(pos + V(-1.2, 2.2, 9.4 - k * 1.4), pos + V(0, 3.4, 0), 46, 5)
		end)
		local top = pos + V(0, 24, 2)
		run(c, 2.1, function(k, dt, t) -- flies on recoil: left, right, left, right
			local n = floor(k * 6)
			local side = n % 2 == 0 and 1 or -1
			local at = pos:Lerp(top, out(k, 1.5)) + V(sin(k * pi * 6) * 2.4, 0, 0)
			face(p, "Open", "Open")
			p.cf = body(at, pi, S, 0, 0) * A(0, 0, rad(side * -16))
			p.rh = side > 0 and reach(1.4, -1.0, 0.1, -80) or reach(1.3, 0.2, -0.5)
			p.lh = side < 0 and reach(-1.4, -1.0, 0.1, -80) or reach(-1.3, 0.2, -0.5)
			if c.once("b" .. n) then
				local h = at + V(side * 2.6, 1, 0)
				FX.Star(CFrame.new(h), 3.4, HOT, 0.25)
				FX.Puffs(h, 5, 3.4, 1.3, hex("5A4A48"), 0.6, 0)
				FX.Sound("boom", 1.5 + n * 0.05, 0.9)
				FX.Shake(0.8)
			end
			cam(pos + V(5, 2 + k * 10, 17), at + V(0, 3, 0), 60, side * 4)
			local _ = dt
			local _ = t
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- spins until the smoke is a drill, and drops
			local e = inn(seg(k, 0.35, 1), 2)
			local goal = V(pos.X, FLOOR + 2, pos.Z - 4)
			local at = top:Lerp(goal, e)
			face(p, "Open", "Open")
			p.cf = CFrame.new(at + V(0, 3, 0)) * A(rad(-60 - 40 * e), 0, 0) * A(0, 0, t * 30)
			p.rh, p.lh = reach(1.5, 0.7, -0.6), reach(-1.5, 0.7, -0.6)
			for i, s in storm do
				local r = (1.2 + i * 1.1) * math.min(1, k * 3)
				s.m.Size = s.base * V(math.max(r, 0.02), 3.6, math.max(r, 0.02))
				s.m.CFrame = CFrame.new(at + V(0, 1 + i * 2.6, 0)) * A(0, -t * (22 - i * 2), 0)
			end
			if every(t, dt, 22) then
				FX.Burst(at + V(0, 4, 0), "spark", 10, HOT, color, 34, 2.2, 0.5)
				FX.Shake(0.6 + k)
			end
			if c.once("spin") then FX.Sound("wind", 0.8, 1.8, 1.4) end
			if e > 0 and c.once("dive") then FX.SpeedLines(0.8, HOT) FX.Sound("lunge", 0.5, 1.8) end
			cam(pos + V(13 - k * 3, 9 + (1 - e) * 9, 18), at + V(0, 3, 0), 64, -8 + k * 6)
		end)
		for _, s in storm do
			s.m.CFrame = CFrame.new(0, -160, 0)
		end
		slam(color, 3)
		watch(c, function(k)
			face(p, "Open", "Grin")
			p.cf = body(pos, 0, S)
			p.rh, p.lh = reach(1.4, -0.2, -0.5), reach(-1.4, -0.2, -0.5)
			street(c, k)
		end)
	end

	------------------------------------------------------------------------------------------- FROSTFIRE PRODIGY
	-- the right side first; the left side when he means it
	local function shards(c: any, n: number): { any }
		local list = {}
		for i = 1, n do
			local w = keep(c, Instance.new("WedgePart"))
			w.Anchored, w.CanCollide, w.CanTouch, w.CanQuery = true, false, false, false
			w.Material, w.Color, w.Transparency = Enum.Material.Glass, i % 3 == 0 and WHITE or ICE, 0.1
			w.CFrame, w.Parent = CFrame.new(0, -120, 0), FX.Folder
			list[i] = w
		end
		return list
	end
	local function grow(w: any, root: CFrame, h: number, wide: number)
		h = math.max(h, 0.05)
		w.Size, w.CFrame = V(wide, h, wide), root * CFrame.new(0, h * 0.46, 0)
	end
	function scenes.SkywardIceSpikes(c)
		local p, S, pos, color = begin(c)
		local ice = shards(c, 14)
		run(c, 0.6, function(k) -- a breath that hangs in the air
			face(p, "Shut", "Blow")
			p.cf = body(pos, pi - 0.3, S)
			p.rh, p.lh = reach(1.2, -0.6, -0.2), reach(-1.2, -0.6, 0)
			if c.once("breath") then
				FX.Puffs(p.cf * (V(0, -0.4, -1.5) * S), 3, 1.6, 0.6, WHITE, 0.8, 1)
				FX.Sound("wind", 1.8, 0.6, 0.5)
			end
			cam(pos + V(-1.6, 2.8, 8 - k), pos + V(0, 3.2, 0), 46, -3)
		end)
		run(c, c.data.HitAt, function(k) -- the right foot, and the street stands up
			face(p, "Open", "Smirk")
			local st = out(k * 3)
			p.cf = body(pos, (pi - 0.3) * (1 - out(k * 2.4)), S, 0, rad(-6))
			p.rf = foot(0.55, -1.45, -0.7 * st)
			p.rh = reach(1.2, -0.6 + st, -1.0)
			for i, w in ice do
				local row = floor((i - 1) / 2)
				local e = out(seg(k, 0.15 + row * 0.09, 0.4 + row * 0.09), 2)
				local side = i % 2 == 0 and 1 or -1
				grow(w, CFrame.new(pos.X + side * (1.4 + row * 0.35), FLOOR, pos.Z - 4 - row * 2.6) * A(rad(-16), i * 1.7, rad(-side * 14)), (3 + row * 1.3) * e, 1.8 + row * 0.2)
				if e > 0 and i % 2 == 0 and c.once("i" .. i) then
					FX.Sound("draw", 1.6 - row * 0.1, 0.7)
					FX.Shake(0.4)
				end
			end
			cam(pos + V(9, 3 + k * 4, 4 + k * 5), pos + V(0, 3, -9), 60, 6)
			local _ = color
		end)
		watch(c, function(k)
			for _, w in ice do
				w.Transparency = 0.1 + k * 0.9
			end
			cam(pos + V(7, 9, 14), pos + V(0, 2, -10), 64)
		end)
	end
	function scenes.SuddenHeatBurst(c)
		local p, S, pos, color = begin(c)
		local ice, fire = shards(c, 6), blaze(c, FIRE, HOT, 0.1)
		run(c, 0.85, function(k, _, t) -- frost up one arm, fire up the other
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(1.4, 0.15, -0.5), reach(-1.4, 0.15, -0.5)
			local r, l = c.rig:HandWorld().Position, c.rig:HandWorld(true).Position
			for i, w in ice do
				grow(w, CFrame.new(r) * A(i * 1.1, i, i * 0.7), 1.8 * out(k), 0.6)
			end
			fire(l - V(0, 0.6, 0), 1.2 * out(k), 3 * out(k), t)
			if c.once("s") then FX.Sound("wind", 1.5, 0.8, 0.8) FX.Sound("boom", 1.6, 0.6) end
			cam(pos + V(0, 2.8, 9.4 - k * 1.4), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k, _, t) -- brings them together
			face(p, "Open", "Open")
			local e = inn(k, 1.6)
			p.cf = body(pos, pi * (1 - out(k * 2)), S, 0, rad(-8))
			p.rh, p.lh = reach(1.4 - e * 1.1, 0.15, -0.5 - e), reach(-1.4 + e * 1.1, 0.15, -0.5 - e)
			local r, l = c.rig:HandWorld().Position, c.rig:HandWorld(true).Position
			for i, w in ice do
				grow(w, CFrame.new(r) * A(i * 1.1, i, i * 0.7), 1.8, 0.6)
			end
			fire(l - V(0, 0.6, 0), 1.2, 3, t)
			cam(pos + V(7, 4, 7), pos + V(0, 3.2, -3), 56, 6)
		end)
		for _, w in ice do
			w.CFrame = CFrame.new(0, -120, 0)
		end
		fire(V(0, -160, 0), 0.02, 0.02, 0)
		FX.Puffs(pos + V(0, 2, -4), 14, 13, 2.6, WHITE, 1, 5) -- steam, all at once
		slam(color, 1.6)
		watch(c, function(k)
			cam(pos + V(7, 9 + k * 2, 15), pos + V(0, 3, -9), 66)
		end)
	end
	function scenes.FrostFlameFlash(c)
		local p, S, pos, color, warm = begin(c, 2.2)
		local ice, fire = shards(c, 16), blaze(c, warm, HOT, 0.12)
		local cold, hot, both = orb(c, ICE, 1), orb(c, warm, 1), orb(c, color, 1)
		FX.Mood(hex("A8C8E8"), -0.25, 0.4, -0.2)
		run(c, 1.3, function(k, dt, t) -- half the picture freezes, the other half burns
			face(p, k < 0.4 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(1.3, -0.1 + k * 0.3, -0.4), reach(-1.3, -0.1 + k * 0.3, -0.4)
			for i, w in ice do -- his right is the camera's left
				local a = rad(10 + i * 10)
				local e = out(seg(k, 0.2 + i * 0.03, 0.5 + i * 0.03), 2)
				grow(w, CFrame.new(pos - V(sin(a) * (4 + i % 3), 0, cos(a) * 4)) * A(0, i, rad(24)), (3 + (i % 4) * 1.6) * e, 1.7)
			end
			fire(pos + V(5, 0, -0.5), 3.4 * out(k), 8 * out(k), t)
			if every(t, dt, 9) then FX.Shake(0.4) FX.Sound("draw", 1.5, 0.4) end
			cam(pos + V(0, 2.6, 15 - k * 3), pos + V(0, 4.2, 0), 50)
		end)
		run(c, 2.9, function(k, dt, t) -- the two powers circle, closer and closer, over a crossed chest
			face(p, "Open", k > 0.6 and "Open" or "Smirk")
			p.cf = body(pos, pi, S, k * 1.6)
			p.rh, p.lh = reach(-0.3, 0.05, -1.15, 0, 60), reach(0.3, -0.1, -1.15, 0, -60)
			local at = p.cf.Position + V(0, 6, 1)
			local r, a = 5 * (1 - inn(k, 1.6)), t * (5 + k * 10)
			cold(at + V(cos(a) * r, sin(a) * r * 0.6, 0), 2 * (1 - inn(k, 4)))
			hot(at - V(cos(a) * r, sin(a) * r * 0.6, 0), 2 * (1 - inn(k, 4)))
			both(at, inn(seg(k, 0.6, 1), 2) * 5)
			fire(pos + V(5, 0, -0.5), 3.4, 8, t)
			if every(t, dt, 12) then
				FX.Ring(CFrame.new(at) * A(pi / 2, 0, 0), 6 * (1 - k) + 1, 0.4, k > 0.5 and color or WHITE, 0.3, "FX_Ring")
				FX.Sound("wind", 1 + k, 0.5, 0.3)
				FX.Shake(0.3 + k * 0.6)
			end
			cam(pos + V(sin(k * 1.2) * 12, 2.4 + k * 2, cos(k * 1.2) * 12), pos + V(0, 6, 0), 56, -5)
		end)
		cold(V(0, -90, 0), 0.1)
		hot(V(0, -90, 0), 0.1)
		run(c, c.data.HitAt, function(k, _, t) -- a cross of cold light, thrown with both hands
			face(p, "Open", "Open")
			local e = inn(seg(k, 0.35, 1), 1.8)
			p.cf = body(pos, pi * (1 - out(k * 3)), S, 1.6 * (1 - e), rad(-22 * e))
			p.rh, p.lh = reach(0.45, 0.9 - e, -0.7 - e), reach(-0.45, 0.9 - e, -0.7 - e)
			both((pos + V(0, 12, 0)):Lerp(V(BOSS.X, FLOOR + 7, BOSS.Z + 8), e), 5 + e * 3)
			fire(pos + V(5, 0, -0.5), 3.4 * (1 - k), 8 * (1 - k), t)
			if e > 0 and c.once("go") then FX.SpeedLines(0.5, ICE) FX.Sound("lunge", 0.6, 1.8) end
			cam(pos + V(11, 8 + k * 4, 20), pos + V(0, 7, -10), 64, 5 - k * 5)
		end)
		both(V(0, -90, 0), 0.1)
		slam(color, 3)
		watch(c, function(k)
			for _, w in ice do
				w.Transparency = 0.1 + k * 0.9
			end
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Wall Scouts: SpinningCaptain
	do -- everything he throws off is painted, never lit: steel cable, white gas, ink-edged blade arcs
		local EDGE, STEEL, SILVER, GAS, CLOAK = hex("1A1A1D"), hex("7C868F"), hex("C5CBD1"), hex("F4F6F8"), hex("3E5236")
		local AWAY = CFrame.new(0, -120, 0)
		local function cel(q: any): any
			q.Material = Enum.Material.SmoothPlastic
			return q
		end
		local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
			local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
			cel(FX.Ring(cf, r0 * 1.05, r1 * 1.05, EDGE, t * 1.1))
			cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
		end
		local function spark(at: Vector3, size: number, color: Color3?)
			local q = cel(FX.Mesh("FX_Star", CFrame.new(at) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size, color or WHITE, 0))
			FX.Fade(q, 0.3, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.4, 0) }, "Quint")
			FX.Sound("tick", 2, 1)
		end
		-- one cut: white edge, silver body, ink rim; it thins out instead of glowing away
		local function swipe(cf: CFrame, r: number, t: number, way: number?)
			for i, l in { { 0.95, WHITE, 0.7 }, { 1, SILVER, 0.85 }, { 1.07, EDGE, 1 } } do
				local z = r * (l[1] :: number)
				local function at(turn: number): CFrame
					return cf * A(0, turn * (way or 1), 0) * CFrame.new(0, -0.07 * (i - 1), -0.57 * z)
				end
				local q = cel(FX.Mesh("FX_Slash", at(-1), V(z, 2, z), l[2] :: Color3, 0))
				FX.Fade(q, t * (l[3] :: number), { CFrame = at(0.5) * FX.FLIP, Size = q.Size * V(1.12, 0.4, 0.1), Transparency = 0.1 }, "Quart")
			end
		end
		-- the pair of ribbons both blades drag around while he spins
		local function saw(c: any): (CFrame, number, number, number) -> ()
			local list = {}
			for i, l in { { 1.06, EDGE, 0.1 }, { 1, STEEL, 0.3 }, { 0.93, SILVER, 0.14 }, { 0.8, WHITE, 0 } } do
				for side = 0, 1 do
					table.insert(list, { set = prop(c, "FX_Slash", l[2] :: Color3), r = l[1], lag = l[3], y = i * 0.07, turn = side * pi - pi / 2 })
				end
			end
			return function(cf: CFrame, r: number, ang: number, power: number)
				for _, q in list do
					local z = r * q.r * power
					q.set(power < 0.03 and AWAY or cf * A(0, ang + q.turn - q.lag, 0) * CFrame.new(0, q.y, -0.57 * z) * FX.FLIP, V(z, 1.4, z))
				end
			end
		end
		-- steel cable with a barbed anchor on the end; width 0 puts it away
		local function cables(c: any): { (Vector3, Vector3, number) -> () }
			local m = keep(c, Instance.new("Model"))
			m.Name, m.Parent = "Cables", FX.Folder
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = 1, EDGE, Enum.HighlightDepthMode.Occluded, m
			local list = {}
			for i = 1, 2 do
				local rope, head, barb = cel(FX.Box(AWAY, V(0.1, 0.1, 0.1), SILVER, 0)), cel(FX.Box(AWAY, V(0.34, 0.34, 1.5), STEEL, 0)), cel(FX.Box(AWAY, V(1.3, 0.22, 0.4), STEEL, 0))
				rope.Parent, head.Parent, barb.Parent = m, m, m
				list[i] = function(a: Vector3, b: Vector3, w: number)
					local len = (b - a).Magnitude
					if w <= 0.01 or len < 0.2 then
						rope.CFrame, head.CFrame, barb.CFrame = AWAY, AWAY, AWAY
						return
					end
					local cf = CFrame.lookAt(a, b)
					rope.Size, rope.CFrame = V(w, w, len), cf * CFrame.new(0, 0, -len / 2)
					head.CFrame, barb.CFrame = cf * CFrame.new(0, 0, -len), cf * CFrame.new(0, 0, 0.2 - len)
				end
			end
			return list
		end
		-- pressurised gas out of both canisters on the belt
		local function jets(c: any): (Vector3?, number?) -> ()
			local p = c.pose
			local hub = keep(c, FX.Ball(c.pos, 0.1, WHITE, 1, Enum.Material.SmoothPlastic))
			local nozzles = {}
			for i = 1, 2 do
				local a = Instance.new("Attachment")
				a.Parent = hub
				local e = Instance.new("ParticleEmitter")
				e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(WHITE, SILVER)
				e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.35, 1.7), NumberSequenceKeypoint.new(1, 2.9) })
				e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
				e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.25, 0.5), NumberRange.new(20, 30), 4, Vector2.new(8, 8)
				e.Rotation, e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-90, 90), 0.25, 0
				e.Rate, e.Enabled, e.Parent = 80, false, a
				nozzles[i] = { a = a, e = e, x = i == 1 and 1.2 or -1.2 }
			end
			return function(dir: Vector3?, pop: number?)
				hub.CFrame = CFrame.new(p.cf.Position)
				for _, n in nozzles do
					n.e.Enabled = dir ~= nil and pop == nil
					if dir then
						local at = p.cf * (V(n.x, -0.8, 0.35) * p.scale)
						n.a.WorldCFrame = CFrame.lookAt(at, at + dir + V(0, 0, 0.001)) * A(-pi / 2, 0, 0)
						if pop then n.e:Emit(pop) end
					end
				end
			end
		end
		-- both fists at once. turn: 0 = blades ahead, 90 = out to the side, 180 = swept back; dip lowers the tips
		local function grip(side: number, x: number, y: number, z: number, turn: number, dip: number?): CFrame
			return CFrame.new(side * x, y, z) * A(0, 0, rad(-side * (dip or 0))) * A(0, rad(-side * turn), 0)
		end
		local function arms(p: any, x: number, y: number, z: number, turn: number, dip: number?)
			p.rh, p.lh = grip(1, x, y, z, turn, dip), grip(-1, x, y, z, turn, dip)
		end
		-- feet that stay on the street while the body leans and drops (drop in body radii)
		local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
			local up = A(-lean, 0, 0)
			p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
		end
		local function tuck(p: any, k: number)
			p.rf = foot(0.42, -1.45, 0):Lerp(foot(0.36, -0.95, -0.7, 38), k)
			p.lf = foot(-0.42, -1.45, 0):Lerp(foot(-0.36, -1.1, -0.45, 20), k)
		end
		-- from wherever the scene ended up, one unbroken move back to the street view
		local function settle(c: any, k: number, from: Vector3, to: Vector3, fov: number, roll: number, raid: boolean?)
			local e = smooth(k)
			local eye, look = c.pos + V(6, 18, 21), V(c.pos.X * 0.4, FLOOR + 3, (c.pos.Z + BOSS.Z) / 2)
			if raid then -- all the way out to where the raid is played from
				eye, look = V(0, FLOOR + 61, 50), V(0, FLOOR, 4)
			end
			cam(from:Lerp(eye, e), to:Lerp(look, e), lerp(fov, raid and 60 or 66, e), roll * (1 - e))
		end
		local function streak(at: Vector3, dir: Vector3, len: number)
			local q = cel(FX.Box(CFrame.lookAt(at, at + dir), V(0.1, 0.1, len), WHITE, 0))
			FX.Fade(q, 0.22, { Size = V(0.02, 0.02, len * 1.5), CFrame = q.CFrame * CFrame.new(0, 0, len), Transparency = 0.2 }, "Quad")
		end

		function scenes.CableHookLaunch(c)
			local p, S, pos, color = begin(c)
			local gas, wire = jets(c), cables(c)
			local coil, far = pos + V(0, 0, 1.8), pos + V(0, 2.4, -6.5)
			local hookR, hookL = pos + V(3.4, 6, -30), pos + V(-3.4, 6, -30)
			p.swords = 2
			run(c, 0.3, function(k) -- sinks into a crouch, both handles drawn back
				local e = out(k)
				face(p, "Open", "Smirk")
				p.cf = body(pos:Lerp(coil, e), 0, S, -0.36 * S * e, rad(-30 * e))
				p.squash = V(1 + 0.07 * e, 1 - 0.1 * e, 1 + 0.07 * e)
				plant(p, 0.56, 0.42 * e, 0.36 * e, rad(-30 * e))
				arms(p, 1.28, -0.15, -0.25 + 1.15 * e, 90 + 70 * e, 8)
				cam(pos + V(7.4 - e * 0.8, 3.6, -7 + e * 0.6), pos + V(0, 2.7, 0), 54 - 7 * e, -4 * e)
			end)
			run(c, 0.5, function(k) -- both hooks away; the lines snap taut and he hangs on them for a beat
				local shot, recoil = out(seg(k, 0, 0.5), 2), sin(seg(k, 0, 0.6) * pi)
				p.cf = body(coil + V(0, 0, recoil * 0.5), 0, S, -0.36 * S, rad(-30 + 10 * recoil))
				plant(p, 0.56, 0.42, 0.36, rad(-30 + 10 * recoil))
				arms(p, 0.7, 0.35, -1.55, 55)
				local r, l = c.rig:HandWorld().Position, c.rig:HandWorld(true).Position
				local w = 0.16 + 0.12 * sin(seg(k, 0.5, 1) * pi)
				wire[1](r, r:Lerp(hookR, shot), w); wire[2](l, l:Lerp(hookL, shot), w)
				if c.once("fire") then
					gas(V(0, 0.25, 1), 14)
					for side = -1, 1, 2 do FX.Puffs(coil + V(side * 2.2, 1.6, 4.2), 4, 2.2, 0.8, GAS, 0.45, 1) end
					FX.Sound("slash", 1.8, 0.9); FX.Sound("wind", 1.6, 0.8, 0.4); FX.Shake(0.3)
				end
				if k > 0.5 and c.once("bite") then FX.Sound("draw", 1.7, 0.9) end
				cam(pos + V(6.6 + k * 1.6, 3.6, -6.4 + k * 3.4), pos + V(0, 2.8, -k), 47 + 4 * k, -4)
			end)
			run(c, c.data.HitAt, function(k, dt, t) -- the reels bite: flat out along the cables
				local e, cut = inn(k, 1.45), inn(seg(k, 0.74, 1), 2)
				local lean = rad(lerp(-34, -66, out(k * 2.4)) + 30 * cut)
				p.squash = V(0.94, 1.1, 0.94)
				p.cf = body(coil:Lerp(far, e), 0, S, sin(k * pi) * 1.5, lean) * A(0, 0, rad(7 * sin(k * 9)))
				p.rf, p.lf = foot(0.34, -1.68, 0.22 + 0.12 * sin(t * 31), -38), foot(-0.34, -1.5, 0.42 - 0.12 * sin(t * 31), -52)
				p.rh = grip(1, 0.78, 1.15, -0.65, 112):Lerp(grip(1, -0.4, 0.7, -1.35, -35), cut)
				p.lh = grip(-1, 0.78, 1.15, -0.65, 112):Lerp(grip(-1, -0.4, 0.55, -1.35, -35), cut)
				local w = 0.16 * (1 - cut)
				wire[1](c.rig:HandWorld().Position, hookR, w); wire[2](c.rig:HandWorld(true).Position, hookL, w)
				gas(k < 0.8 and V(0, 0.1, 1) or nil)
				if c.once("go") then
					FX.SpeedLines(c.data.HitAt - t, color); FX.Sound("lunge", 1, 1.2)
					FX.Puffs(coil + V(0, 0.6, 2.4), 7, 4.5, 1.2, GAS, 0.5, 1); hoop(coil + V(0, 0.3, 0), 1, 6, SILVER, 0.35)
				end
				if every(t, dt, 26) then
					streak(p.cf.Position + V(rng:NextNumber(-4, 4), rng:NextNumber(-2, 3), 2), V(0, 0, -1), rng:NextNumber(3, 6))
				end
				if cut > 0 and c.once("cut") then FX.Sound("slash", 1.2, 1) end
				cam(pos + V(8.2 + 2.6 * out(k), 3.6 + 1.6 * k, -3 + 9 * smooth(k)), p.cf.Position + V(0, 0, -2.4), 51 + 15 * out(k), -4 + 9 * k)
			end)
			gas()
			for i = 1, 2 do wire[i](pos, pos, 0) end
			local mark = far + V(0, 2.4, -3.4)
			swipe(CFrame.new(mark + V(0, 0, 2.6)) * A(rad(18), 0, rad(38)), 5.2, 0.3); swipe(CFrame.new(mark + V(0, 0, 2.6)) * A(rad(18), 0, rad(-38)), 5.2, 0.34, -1)
			spark(mark, 5); FX.ImpactFrame(color); FX.Sound("slash", 0.8, 1.2); FX.Shake(0.9)
			watch(c, function(k) -- one light hop back onto his mark
				local e = smooth(k * 1.2)
				face(p, "Open", "Smirk")
				p.squash = Vector3.one
				p.cf = body(far:Lerp(pos, e), 0, S, sin(e * pi) * 0.9, rad(-22 * (1 - e)))
				tuck(p, sin(e * pi)); arms(p, 1.3, -0.25, 0.1, lerp(-20, 125, out(k * 1.6)), 14)
				settle(c, k, pos + V(10.8, 5.2, 6), far + V(0, 3.3, -2.4), 66, 5)
			end)
		end

		function scenes.SpinningSlash(c)
			local p, S, pos = begin(c)
			local gas, disc = jets(c), saw(c)
			p.swords = 2
			run(c, 0.4, function(k, _, t) -- reversed grip, blades laid back along the arms, wound up tight
				local e = out(k * 1.5)
				face(p, "Open", "Smirk")
				local lean = rad(-16 * e)
				p.cf = body(pos, pi - 0.95 * e + sin(t * 60) * 0.012 * k, S, -0.34 * S * e, lean)
				p.squash = V(1 + 0.08 * e, 1 - 0.11 * e, 1 + 0.08 * e)
				plant(p, 0.42 + 0.26 * e, 0.3 * e, 0.34 * e, lean)
				arms(p, 1.28 + 0.2 * e, -0.05, -0.3, 90 + 45 * e, -6)
				if c.once("draw") then FX.Sound("draw", 1.3, 0.9) end
				if k > 0.6 and c.once("glint") then spark(c.rig:HandWorld() * V(0, 0.3, -S * 1.9), 2.4) end
				cam(pos + V(3.8 - k * 0.8, 3, 11.2 - out(k) * 2.2), pos + V(0, 2.9, 0), 52 - 5 * e, 5 * e)
			end)
			FX.Sound("lunge", 1.2, 1.1); FX.Sound("wind", 1.5, 1, 0.9)
			FX.Puffs(pos + V(0, 0.5, 0), 8, 5.5, 1.3, GAS, 0.5, 1.2)
			run(c, c.data.HitAt, function(k, dt, t) -- knees in, blades out: a buzzsaw
				local power, down = out(k * 2.2), inn(seg(k, 0.72, 1), 2)
				local lift = 2.7 * out(seg(k, 0, 0.45)) * (1 - down)
				face(p, "Open", "Smirk")
				local ang = pi - 0.95 + (pi * 12 + 0.6) * inn(k, 1.35) + 0.35 * k
				local mid = CFrame.new(body(pos, 0, S, lift).Position) * A(rad(11 * power * (1 - down)), 0, rad(-19 * sin(k * pi)))
				p.cf, p.squash = mid * A(0, ang, 0), V(1 + 0.05 * power, 1 - 0.07 * power, 1 + 0.05 * power)
				tuck(p, power * (1 - down)); arms(p, 1.2, 0, -0.15, 82)
				disc(mid, S * 3.45, t * 19, power)
				gas(p.cf.LookVector)
				if every(t, dt, 9) then
					local a = t * 11
					swipe(mid * CFrame.new(0, rng:NextNumber(-1.2, 1.6), 0) * A(rad(rng:NextNumber(-9, 9)), a, 0), S * lerp(2.6, 4, k), 0.24)
					FX.Puffs(mid.Position + V(cos(a) * 4, -1.6, sin(a) * 4), 2, 2.4, 1, GAS, 0.4, 0.8)
					FX.Sound("slash", 1.2 + k * 0.6, 0.55); FX.Shake(0.15 + k * 0.35)
				end
				if k > 0.3 and c.once("lines") then FX.SpeedLines(c.data.HitAt - t, SILVER) end
				local a = lerp(0.28, 1.35, k * k * (2 - k))
				local far = lerp(10, 17.5, out(k, 2))
				cam(pos + V(sin(a) * far, lerp(3, 8.5, smooth(k)), cos(a) * far), pos + V(0, 3 + lift * 0.5, 0), lerp(48, 60, k), lerp(5, -8, smooth(k)))
			end)
			gas(V(0, 0, 1), 10); gas()
			disc(AWAY, 1, 0, 0)
			FX.ImpactFrame(SILVER); FX.Sound("boom", 1.1, 0.9); FX.Shake(1.5)
			for i = 0, 1 do swipe(CFrame.new(pos + V(0, 2.8 + i * 0.5, 0)) * A(rad(-5), i * pi + 0.4, 0), 8.6, 0.36) end
			hoop(pos + V(0, 0.3, 0), 2, 11, SILVER, 0.45); FX.Puffs(pos + V(0, 0.5, 0), 9, 8, 1.5, GAS, 0.55, 1.4)
			watch(c, function(k) -- stops dead: low, wide, both edges out
				face(p, "Open", "Smirk")
				local rise = smooth(seg(k, 0.45, 1))
				p.cf, p.squash = body(pos, pi - 0.35, S, -0.3 * S * (1 - rise), rad(-12 * (1 - rise))), Vector3.one
				plant(p, lerp(0.74, 0.44, rise), 0.25 * (1 - rise), 0.3 * (1 - rise), rad(-12 * (1 - rise)))
				arms(p, 1.5, 0.05, -0.2, lerp(78, 105, rise), 6)
				settle(c, inn(k, 1.5), pos + V(17.1, 8.5, 3.9), pos + V(0, 3, 0), 60, -8)
			end)
		end

		function scenes.SpinningSlashBarrage(c)
			local small = c.S
			local p, S, pos, color = begin(c, 2.1)
			local gas, wire, disc, over = jets(c), cables(c), saw(c), saw(c)
			local vortex = { prop(c, "FX_Tornado", GAS, 0.45), prop(c, "FX_Tornado", SILVER, 0.6) }
			local shell, band = keep(c, FX.Ball(V(0, -120, 0), 1, SILVER, 0, Enum.Material.SmoothPlastic)), prop(c, "FX_Ring", CLOAK)
			local top = pos + V(0, 15, 0)
			local size = GameConfig.BALL_RADIUS * 2
			p.swords = 2
			FX.Mood(hex("9FB0BC"), -0.18, 0.3, -0.35)
			-- 1. looks down on it all, a thumb on each trigger
			run(c, 0.9, function(k, _, t)
				local lift = smooth(seg(k, 0.35, 0.7))
				face(p, k < 0.22 and "Shut" or "Open", "Smirk")
				p.cf = body(pos, pi - 0.12, S, 0, rad(-15 + 5 * lift))
				local squeeze = seg(k, 0.72, 0.85)
				arms(p, 0.98, -0.62 + 0.1 * lift, -0.95 + 0.12 * squeeze + 0.008 * sin(t * 50), 118, 22)
				if k > 0.3 and c.once("glint") then spark(p.cf * (V(0.46, 0.1, -1.25) * S), 2.2) end
				if squeeze > 0 and c.once("click") then FX.Sound("draw", 1.9, 0.8); gas(V(0, -0.2, -1), 5) end
				cam(pos + V(1.5 - 1.2 * k, 2.3, 8.8 - 2.5 * out(k, 1.6)), pos + V(0, 3.35, 0), 42 - 5 * k, -3 + 2 * k)
			end)
			-- 2. two hooks into the sky, and the street drops away
			local hookR, hookL = pos + V(-9, 42, -5), pos + V(9, 42, -5) -- he faces the lens: his right is on our left
			FX.Sound("slash", 1.9, 1); FX.Sound("wind", 1.5, 1.4, 0.9)
			run(c, 1.8, function(k, dt, t)
				local shot, go = out(seg(k, 0, 0.24), 2), seg(k, 0.24, 1)
				local e, dip = out(go, 2.1), sin(seg(k, 0, 0.3) * pi)
				face(p, "Open", "Smirk")
				p.cf = body(pos:Lerp(top, e), pi - 0.12 - 0.3 * go, S, -0.34 * S * dip, rad(-10 + 24 * smooth(go * 2)))
				if go > 0 then tuck(p, out(go * 1.6)) else plant(p, 0.5, 0, 0.34 * dip, rad(-10)) end
				arms(p, 0.82, 1.3, -0.45, 105, 10)
				local r, l = c.rig:HandWorld().Position, c.rig:HandWorld(true).Position
				local w = 0.2 * (1 - seg(k, 0.86, 0.98))
				wire[1](r, r:Lerp(hookR, shot), w); wire[2](l, l:Lerp(hookL, shot), w)
				gas(k < 0.9 and V(0, -1, 0.15) or nil)
				if go > 0 and c.once("launch") then
					FX.Puffs(pos + V(0, 0.8, 0), 12, 8, 1.9, GAS, 0.7, 2.4); hoop(pos + V(0, 0.3, 0), 1.5, 13, SILVER, 0.5)
					FX.Sound("jump", 0.8, 1.2); FX.Sound("lunge", 1.1, 1.2); FX.Shake(1); FX.SpeedLines(0.5, SILVER)
				end
				local d = size * out(seg(go, 0.05, 0.3)) + 0.02 -- the ball he leaves behind
				shell.Size, shell.CFrame = V(d, d, d), CFrame.new(pos + V(0, d / 2, 0))
				band(CFrame.new(pos + V(0, d / 2, 0)) * A(rad(20), t, 0), V(d / 2 * 1.05, 6, d / 2 * 1.05))
				if go > 0 and every(t, dt, 22) then streak(p.cf.Position + V(rng:NextNumber(-5, 5), 2, rng:NextNumber(-3, 1)), V(0, 1, 0.01), rng:NextNumber(3, 7)) end
				cam(pos + V(5.5, 1.6 + 11 * smooth(go), 10.5 + 3 * go), p.cf.Position + V(0, 0.6 + 2.2 * shot * (1 - go), 0), 50 + 9 * go, 7 * smooth(k))
			end)
			for i = 1, 2 do wire[i](pos, pos, 0) end
			-- 3. a top with two edges
			FX.SpeedLines(1.15, WHITE); FX.Sound("wind", 1.7, 1.3, 1.2)
			run(c, 3.0, function(k, dt, t)
				local power = out(k * 2.6)
				face(p, "Open", "Smirk")
				local mid = CFrame.new(body(top, 0, S, 0.5 * sin(k * pi)).Position) * A(rad(10 * sin(t * 6)), 0, rad(9 * cos(t * 6)))
				p.cf, p.squash = mid * A(0, pi - 0.42 + pi * 15 * inn(k, 1.3), 0), V(0.95, 1.06, 0.95)
				tuck(p, 1 - 0.4 * power); arms(p, 1.22, 0.05, -0.1, 86)
				disc(mid, S * 3.5, t * 21, power)
				over(mid * CFrame.new(0, 1.9, 0) * A(rad(7), 0, 0), S * 2.5, -t * 0.5 + t * 17, inn(seg(k, 0.15, 0.6), 1.5))
				for i, v in vortex do
					local r = (1.7 + i * 0.7) * power
					v(CFrame.new(mid.Position - V(0, 9.5, 0)) * A(0, -t * (15 - i * 3), 0), V(r, 6, r))
				end
				gas(k < 0.75 and p.cf.LookVector * 0.6 - V(0, 1, 0) or nil)
				if every(t, dt, 9) then
					local a = t * 9
					swipe(mid * CFrame.new(0, rng:NextNumber(-2.2, 2.6), 0) * A(rad(rng:NextNumber(-14, 14)), a, 0), S * rng:NextNumber(2.8, 4.4), 0.26)
					FX.Puffs(mid.Position + V(cos(a) * 5.5, -4.5, sin(a) * 5.5), 1, 2.4, 0.9, GAS, 0.4, -1)
					FX.Sound("slash", 1.3 + k * 0.5, 0.5); FX.Shake(0.2 + k * 0.5)
				end
				local a = lerp(1.5, -1.55, smooth(k)) -- half a turn, always on the open side of the street
				cam(top + V(sin(a) * 16, lerp(4.5, 11, smooth(k)), cos(a) * 16), top + V(0, 3, 0), 56, 10 * sin(k * pi * 1.5))
			end)
			for _, v in vortex do v(AWAY, 0.01) end
			disc(AWAY, 1, 0, 0); over(AWAY, 1, 0, 0); gas()
			-- 4. hangs for a breath, then straight down through the ball
			local high = pos + V(-6, 17, 1)
			local face4 = -pi / 2 - 0.55
			run(c, c.data.HitAt, function(k, dt, t)
				local hang, fall = out(seg(k, 0, 0.24), 2), inn(seg(k, 0.27, 1), 1.55)
				local land = inn(seg(k, 0.88, 1), 2)
				face(p, "Open", "Smirk")
				p.squash = V(1 - 0.08 * fall, 1 + 0.16 * fall, 1 - 0.08 * fall)
				p.cf = body(top:Lerp(high, hang):Lerp(pos, fall), face4, S, 0, rad(lerp(16 * hang, -118, smooth(seg(k, 0.2, 0.46))) + 80 * land))
				tuck(p, 1 - seg(k, 0.3, 0.5)); if fall > 0 then p.rf, p.lf = foot(0.3, -1.65, 0.2, -30), foot(-0.3, -1.5, 0.42, -48) end
				p.rh = grip(1, 0.7, 1.4, 0.15, 150):Lerp(CFrame.new(0.42, 1.55, -0.55) * A(rad(80), 0, rad(-8)), smooth(seg(k, 0.2, 0.42)))
				p.lh = grip(-1, 0.7, 1.4, 0.15, 150):Lerp(CFrame.new(-0.42, 1.55, -0.55) * A(rad(80), 0, rad(8)), smooth(seg(k, 0.2, 0.42)))
				if hang >= 1 and c.once("dive") then
					FX.SpeedLines(c.data.HitAt - t, WHITE); FX.Sound("lunge", 0.7, 1.6)
					hoop(CFrame.new(high) * A(0, 0, rad(-20)), 1, 8, SILVER, 0.35); FX.Puffs(high + V(-2, 3.5, -4), 5, 4, 1.1, GAS, 0.4, 1.5)
				end
				gas(fall > 0 and fall < 0.9 and V(-0.35, 1, 0) or nil)
				if fall > 0 and every(t, dt, 40) then streak(p.cf.Position + V(rng:NextNumber(-3, 3), 3, rng:NextNumber(-3, 3)), V(0.35, -1, 0), rng:NextNumber(4, 9)) end
				shell.CFrame = CFrame.new(pos + V(0, size / 2, 0)); band(shell.CFrame * A(rad(20), t, 0), V(size / 2 * 1.05, 6, size / 2 * 1.05))
				cam(pos + V(9 + 2 * fall, 1.9 + 1.6 * fall, 14.5 - 1.5 * fall), pos + V(-2 * (1 - fall), lerp(14.5, 3.2, fall), 0), lerp(50, 62, fall), lerp(-9, 4, k))
			end)
			gas()
			shell.CFrame = AWAY; band(AWAY, 0.01)
			CameraRig.Hit(1.7); slam(WHITE, 3)
			local cut = CFrame.new(pos + V(0, 3, 0))
			swipe(cut * A(0, 0.4, 0) * A(0, 0, rad(62)), 10, 0.42); swipe(cut * A(0, 0.4, 0) * A(0, 0, rad(-48)), 9, 0.36, -1)
			spark(pos + V(0, 3, 2.5), 8); FX.Sound("slash", 0.7, 1.4)
			for i = 1, 3 do hoop(pos + V(0, 0.2 + i * 0.12, 0), 1.5, 8 + i * 6, i == 2 and STEEL or i == 1 and WHITE or color, 0.35 + i * 0.13) end
			FX.Puffs(pos + V(0, 0.4, -1), 12, 14, 1.4, GAS, 0.55, 1); FX.Rubble(pos + V(0, 0.2, 0), 8, 9, STEEL)
			FX.Mood(SILVER, -0.04, 0.3, 0)
			-- 5. what is left on the street is nothing but edges
			watch(c, function(k, t)
				local up, power = out(k * 3), out(k * 4)
				p.scale, p.squash = lerp(S, small, smooth(k)), Vector3.one
				face(p, "Open", "Smirk")
				local mid = CFrame.new(body(pos, 0, p.scale, 0.8 * sin(up * pi)).Position) * A(rad(8), 0, 0)
				p.cf = mid * A(0, face4 + 22 * (t - c.data.HitAt), 0)
				tuck(p, 0.5 * up); arms(p, 1.3, 0.05, -0.1, 90)
				disc(mid, p.scale * 3.5, t * 21, power * (1 - inn(seg(k, 0.86, 1), 2)))
				if k > 0.12 and c.once("again") then hoop(pos + V(0, 0.4, 0), 2, 12, SILVER, 0.5); FX.Sound("wind", 1.6, 0.9, 0.7) end
				settle(c, seg(k, 0.08, 1), pos + V(11, 3.5, 13), pos + V(0, 3.2, 0), 62, 4, true)
			end)
		end
	end

	-- Shadow Risers, the Green Spark Heir, the Roaring Wall Breaker, the Spiky Angler, the Silver Assassin, the Golden Sword Dancer, the Orange Gi Martial Artist, the Proud Royal Prince, the Crimson Hair Captain, the Orange Spike Soul Reaper and the Checkered Scar Swordsman: modules of their own
	kit.begin, kit.watch, kit.cam, kit.street, kit.slam, kit.glint = begin, watch, cam, street, slam, glint
	for _, name in { "AnimeScenesShadow", "AnimeScenesHeir", "AnimeScenesWallBreaker", "AnimeScenesSpikyAngler", "AnimeScenesSilverAssassin", "AnimeScenesGoldenDancer", "AnimeScenesOrangeFighter", "AnimeScenesRoyalPrince", "AnimeScenesCrimsonCaptain", "AnimeScenesOrangeReaper", "AnimeScenesCheckeredBlade" } do
		for id, scene in (require(script.Parent:WaitForChild(name)) :: any)(kit) do
			scenes[id] = scene
		end
	end

	------------------------------------------------------------------ Sea Rovers: Spotted Hat Surgeon
	function scenes.PositionSwap(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.6, 0.65, -1.2)
			if k > 0.5 and c.once("snap") then FX.Ring(pos + V(0, 2.5, 0), 0.6, 9, color, 0.3); FX.Sound("zap", 1.7, 0.9) end
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.PiercingZone(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.5, 0.75, -1.3)
			if c.once("rm") then FX.Ring(pos + V(0, 0.5, 0), 1, 20, color, 0.55); FX.Sound("void", 1.4, 1.0, 0.5) end
			cam(pos + V(5 + k * 4, 4 + k * 4, 9 + k * 6), pos + V(0, 3, 0), 54)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			cam(pos + V(11, 9, 17), pos + V(0, 3, -8), 62)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.LevitatingSlashZone(c)
		local p, S, pos, color = begin(c, 2.0)
		FX.Mood(hex("6FC4FF"), -0.15, 0.35, -0.15)
		local dome = FX.Ball(pos + V(0, 3, 0), 1.5, color, 0.78, Enum.Material.SmoothPlastic)
		keep(c, dome)
		run(c, 1.0, function(k) -- 0.0-1.0: ถือดาบบนบ่า ยกมือซ้ายกางนิ้ว
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(1.2, 0.55, 0.2), reach(-0.7, 0.75 * k, -1.1)
			cam(pos + V(3.8, 3.8, 8), pos + V(0, 3.5, 0), 46)
		end)
		run(c, 2.2, function(k) -- 1.0-2.2: โดม Piercing Zone ขยายคลุมสนาม กล้องถอยออก
			local e = out(k, 2)
			p.swords = 1
			p.cf = body(pos, pi, S)
			dome.Size = V(1, 1, 1) * (2 + e * 56)
			if c.once("expand") then FX.Sound("void", 1.1, 1.2, 0.8); FX.Shake(1.0) end
			cam(pos + V(5 + e * 9, 5 + e * 9, 10 + e * 14), pos + V(0, 3, -6), 54 + e * 12)
		end)
		run(c, 3.0, function(k) -- 2.2-3.0: กำมือแล้วยกขึ้น บล็อกลอย
			p.swords = 1
			p.cf = body(pos, 0, S)
			p.lh = reach(-0.6, 1.35, -0.8)
			cam(pos + V(14, 14, 24), V(0, FLOOR + 5, -8), 66)
		end)
		run(c, c.data.HitAt, function(k) -- 3.0-3.6 (Hit): ฟันดาบครั้งเดียว
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-20))
			p.rh = reach(-0.7, 0.1, -1.6, 0, 75)
			if c.once("kslice") then slam(color, 2.4); FX.SpeedLines(0.45, color) end
			cam(pos + V(12, 10, 20), V(0, FLOOR + 3, -10), 64)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Curse Wardens: Haunted Ring Swordsman
	function scenes.MimicCopy(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.4, 0.5, -1.1)
			if k > 0.45 and c.once("cp") then FX.Ring(pos + V(0, 2.5, 0), 1, 10, color, 0.35); FX.Sound("void", 1.5, 0.9, 0.35) end
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-16))
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.SummonGuardianSpirit(c)
		local p, S, pos, color = begin(c)
		run(c, 0.75, function(k)
			face(p, "Open", "Open")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.5, 0.7, -1.1)
			if k > 0.45 and c.once("guardian") then FX.Ring(pos + V(0, 0.5, 0), 1, 14, color, 0.45); FX.Sound("void", 0.8, 1.1, 0.55) end
			cam(pos + V(5, 4.2, 9.5), pos + V(0, 3.5, 0), 52)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			cam(pos + V(10, 7, 15), pos + V(0, 3, -8), 62)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.GuardianSpiritRampage(c)
		local p, S, pos, color = begin(c, 2.0)
		FX.Mood(hex("B9D8F0"), -0.22, 0.35, -0.2)
		local guardian = FX.Ball(pos + V(0, 1, 5), 1, hex("D8D6CF"), 0.18, Enum.Material.SmoothPlastic)
		keep(c, guardian)
		run(c, 1.0, function(k) -- 0.0-1.0: นักดาบแหวนกุมแหวนที่คอ หลับตา
			face(p, "Closed", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.2, 0.35, -0.8)
			cam(pos + V(2.8, 3.8, 7.2 - k), pos + V(0, 3.6, 0), 44)
		end)
		run(c, 2.2, function(k) -- 1.0-2.2: เงาขยาย วิญญาณผู้พิทักษ์โผล่ขึ้น กล้องเงยตาม
			local e = out(k, 2)
			face(p, "Open", "Open")
			p.swords = 1
			p.cf = body(pos, pi, S)
			guardian.Size = V(1, 1, 1) * (2 + e * 11)
			guardian.Position = pos + V(0, 2 + e * 7, 4.5)
			if c.once("manifest") then FX.Ring(pos + V(0, 0.5, 4), 2, 18, color, 0.55); FX.Sound("void", 0.6, 1.4, 0.8); FX.Shake(1.6) end
			cam(pos + V(6 + e * 5, 4 + e * 5, 11 + e * 8), guardian.Position, 56)
		end)
		run(c, 3.0, function(k) -- 2.2-3.0: วิญญาณผู้พิทักษ์ยกแขนทั้งสองขึ้น
			p.swords = 1
			p.cf = body(pos, 0, S)
			guardian.Position = pos + V(0, 9.5 + k * 2.5, 2)
			cam(pos + V(11, 10, 19), guardian.Position, 62)
		end)
		run(c, c.data.HitAt, function(k) -- 3.0-3.6 (Hit): ทุบพื้นครั้งแรก
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-18))
			guardian.Position = (pos + V(0, 12, 2)):Lerp(pos + V(0, 4, -8), out(k, 2))
			if c.once("slam1") then slam(color, 2.5); FX.SpeedLines(0.45, color) end
			cam(pos + V(11, 9, 18), pos + V(0, 3, -10), 64)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Curse Wardens: Spectacles Polearm Fighter
	function scenes.ThreeSectionStaff(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S, 0, rad(-12))
			p.rh = reach(1.3, 0.3, -0.7, 0, -50)
			cam(pos + V(4.5, 3.6, 8.5), pos + V(0, 3.2, 0), 50)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-22))
			p.rh = reach(-0.5, 0.1, -1.5, 0, 60)
			if c.once("staff") then FX.Ring(pos + V(0, 2, 0), 1, 10, color, 0.3); FX.Sound("hit", 1.2, 1.1); FX.Shake(1.0) end
			cam(pos + V(8, 5.5, 12), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.SoulCleavingBlade(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(1.4, 0.2, -0.6, 0, -70)
			cam(pos + V(4.8, 3.8, 8.8), pos + V(0, 3.2, 0), 50)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-18))
			p.rh = reach(-0.8, 0.2, -1.5, 0, 85)
			if c.once("ssk") then FX.Ring(pos + V(0, 2, 0), 1, 14, color, 0.35); FX.Sound("slash", 1.5, 1.2); FX.Shake(1.2) end
			cam(pos + V(10, 6.5, 14), pos + V(0, 3, -6), 62)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.RicochetBladeDance(c)
		local p, S, pos, color = begin(c, 2.0)
		FX.Mood(hex("A8746A"), -0.18, 0.35, -0.15)
		run(c, 1.0, function(k) -- 0.0-1.0: ถอดแว่นทิ้งลงพื้น
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.3, 0.65 - k * 0.4, -0.9)
			cam(pos + V(3.2, 3.8, 7.4 - k), pos + V(0, 3.5, 0), 44)
		end)
		run(c, 2.2, function(k) -- 1.0-2.2: กล้องหมุนรอบตัว ไอพลังสีขาว
			local ang = k * pi * 1.5
			p.swords = 1
			p.cf = body(pos, pi, S)
			if k > 0.4 and c.once("awake") then FX.Ring(pos + V(0, 0.5, 0), 1, 16, WHITE, 0.45); FX.Sound("wind", 1.3, 1.1, 0.5) end
			cam(pos + V(sin(ang) * 8.5, 4.2, math.cos(ang) * 8.5), pos + V(0, 3.4, 0), 50)
		end)
		run(c, 3.0, function(k) -- 2.2-3.0: พุ่งเข้ากลางสนาม หมุนอาวุธ
			p.swords = 1
			p.cf = body(pos + V(0, 0, -k * 6), k * pi * 3, S, 0, rad(-20))
			cam(pos + V(9, 6, 14), pos + V(0, 3, -6), 60)
		end)
		run(c, c.data.HitAt, function(k) -- 3.0-3.5 (Hit): ฟาดบอลกลายเป็นใบมีดหมุน
			p.swords = 1
			p.cf = body(pos + V(0, 0, -6), 0, S, 0, rad(-26))
			p.rh = reach(-0.6, 0.2, -1.6, 0, 75)
			if c.once("makiR") then slam(color, 2.4); FX.SpeedLines(0.45, WHITE) end
			cam(pos + V(10, 7, 15), pos + V(0, 3, -8), 62)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Phantom Brawlers: Star Cap Delinquent
	do -- him and the fighter behind him. Everything is painted, never lit: flat purple, lavender-white hits, ink edges
		local EDGE, DEEP, SKIN, LILAC, PALE = hex("150F26"), hex("4A3390"), hex("6A4BB5"), hex("8E74D8"), hex("E8DEFF")
		local GOLD, LEATHER, MANE = hex("E5C158"), hex("7B5233"), hex("17171B")
		local AWAY = CFrame.new(0, -120, 0)
		local AHEAD = V(0, 0, -1)
		local function cel(q: any): any
			q.Material = Enum.Material.SmoothPlastic
			return q
		end
		local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
			local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
			cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1))
			cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
		end
		-- a hoop that stands across `dir` instead of lying on the street
		local function across(at: Vector3, dir: Vector3): CFrame
			return CFrame.lookAt(at, at + dir) * A(-pi / 2, 0, 0)
		end
		local function spark(at: Vector3, size: number, color: Color3?)
			for i, l in { { 1.25, EDGE }, { 1, color or WHITE } } do
				local z = size * (l[1] :: number)
				local q = cel(FX.Mesh("FX_Star", CFrame.new(at + V(0, 0, i * 0.12)) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * z, l[2] :: Color3, 0))
				FX.Fade(q, 0.26, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
			end
			FX.Sound("tick", 2, 1)
		end
		local function inked(c: any, name: string): Model
			local m = keep(c, Instance.new("Model"))
			m.Name, m.Parent = name, FX.Folder
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, EDGE, 0, Enum.HighlightDepthMode.Occluded, m
			return m
		end
		local function quiet(q: any, color: Color3, into: Instance): any
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
			q.Color, q.CFrame, q.Parent = color, AWAY, into
			return cel(q)
		end
		local function dyed(m: Instance, name: string, color: Color3): any
			local q = Kit:WaitForChild(name):Clone()
			if q:IsA("MeshPart") then q.TextureID = "" end
			return quiet(q, color, m)
		end
		local function solid(m: Instance, shape: string, color: Color3): any
			local q = Instance.new("Part")
			if shape == "tube" then
				q.Shape = Enum.PartType.Cylinder
			elseif shape == "ball" then -- a sphere mesh stretches, a ball part does not
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
			return quiet(q, color, m)
		end
		local FIST = (Kit:WaitForChild("GiantFist") :: BasePart).Size
		-- afterimages: whole fists that shoot on and thin out
		local function ghosts(c: any): (Vector3, Vector3, number, Color3, number, number) -> any
			local m = inked(c, "Afterimages")
			return function(at: Vector3, dir: Vector3, size: number, color: Color3, t: number, travel: number)
				local q, cf = dyed(m, "GiantFist", color), CFrame.lookAt(at, at + dir)
				size *= 0.3
				q.Size, q.CFrame = FIST * size, cf * CFrame.new(0, 0, 1.1 * size) * FX.FLIP
				if t > 0 then
					FX.Fade(q, t, { CFrame = cf * CFrame.new(0, 0, 1.1 * size - travel) * FX.FLIP, Size = FIST * size * V(0.3, 0.3, 1.25), Transparency = 0.1 }, "Quart")
				end
				return q
			end
		end

		-- The Phantom Fighter. Its own body, posed in chest units (chest centre = 0, front = -Z):
		-- pose = { rh, lh = where the fists are; twist, lean, nod; finger = length of the two pointing fingers; yell }
		local function phantom(c: any): any
			local m = inked(c, "PhantomFighter")
			local set: { any } = {}
			local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame, more: any?): any
				local q = more or {}
				q.p = shape == "spike" and dyed(m, "IceSpike", color) or solid(m, shape, color)
				q.joint, q.size, q.at, q.spike = joint, size, at, shape == "spike"
				table.insert(set, q)
				return q
			end
			-- torso: a broad wedge down to a narrow waist
			add("chest", "ball", SKIN, V(2.35, 1.6, 1.3), CFrame.new(0, 0.05, 0))
			add("chest", "ball", DEEP, V(1.7, 0.75, 0.95), CFrame.new(0, 0.78, 0.12))
			add("chest", "ball", SKIN, V(1.5, 1.7, 0.98), CFrame.new(0, -0.95, 0.02))
			add("chest", "ball", DEEP, V(0.62, 0.75, 0.62), CFrame.new(0, 1.0, 0))
			for x = -1, 1, 2 do
				add("chest", "ball", LILAC, V(1.12, 0.82, 0.5), CFrame.new(x * 0.5, 0.2, -0.5) * A(0, rad(-x * 14), rad(x * 8)))
				add("chest", "ball", DEEP, V(0.6, 1.45, 0.9), CFrame.new(x * 0.86, -0.4, 0.08) * A(0, 0, rad(-x * 16)))
				for i = 0, 2 do
					add("chest", "ball", LILAC, V(0.44 - i * 0.03, 0.3, 0.2), CFrame.new(x * 0.23, -0.52 - i * 0.32, -0.47 + i * 0.015))
				end
				-- pauldrons: two sculpted plates over a gold rim
				add("chest", "ball", GOLD, V(1.24, 0.3, 1.22), CFrame.new(x * 1.32, 0.46, 0) * A(0, 0, rad(-x * 24)))
				add("chest", "ball", LILAC, V(1.14, 0.92, 1.12), CFrame.new(x * 1.34, 0.6, 0) * A(0, 0, rad(-x * 24)))
				add("chest", "ball", SKIN, V(0.86, 0.56, 0.86), CFrame.new(x * 1.46, 0.88, 0) * A(0, 0, rad(-x * 24)))
				add("chest", "ball", GOLD, V(0.26, 0.26, 0.2), CFrame.new(x * 1.42, 0.62, -0.54))
			end
			add("chest", "ball", GOLD, V(1.24, 0.24, 1.04), CFrame.new(0, -1.62, 0.02))
			add("chest", "box", GOLD, V(0.4, 0.34, 0.14), CFrame.new(0, -1.62, -0.5))
			add("tail1", "box", LEATHER, V(0.58, 1.1, 0.1), CFrame.new(0, -0.1, -0.52) * A(rad(6), 0, 0))
			-- no legs: it trails off into the one it belongs to
			for i, s in { V(1.2, 1.15, 0.96), V(0.94, 1.1, 0.76), V(0.66, 1.05, 0.54), V(0.36, 1.0, 0.3) } do
				add("tail" .. i, "ball", i % 2 == 1 and SKIN or DEEP, s, CFrame.identity)
			end
			-- head
			local H = 1.28
			local function face3(shape: string, color: Color3, size: Vector3, x: number, y: number, z: number, roll: number?, more: any?): any
				return add("head", shape, color, size * H, CFrame.new(V(x, y, z) * H) * A(0, 0, rad(roll or 0)), more)
			end
			face3("ball", LILAC, V(0.84, 0.98, 0.9), 0, 0.46, 0)
			face3("ball", LILAC, V(0.62, 0.46, 0.62), 0, 0.16, -0.12)
			face3("ball", SKIN, V(0.12, 0.26, 0.16), 0, 0.38, -0.46)
			face3("ball", MANE, V(0.96, 0.74, 0.98), 0, 0.74, 0.08)
			face3("ball", GOLD, V(0.98, 0.2, 1.04), 0, 0.68, -0.02)
			face3("box", PALE, V(0.15, 0.15, 0.08), 0, 0.68, -0.53, 45)
			for x = -1, 1, 2 do
				face3("ball", EDGE, V(0.32, 0.2, 0.1), x * 0.19, 0.46, -0.4, x * 14)
				face3("ball", WHITE, V(0.27, 0.13, 0.1), x * 0.19, 0.455, -0.425, x * 14)
				face3("ball", EDGE, V(0.08, 0.13, 0.06), x * 0.165, 0.455, -0.47)
				face3("box", MANE, V(0.33, 0.075, 0.12), x * 0.2, 0.56, -0.44, x * 20)
			end
			local mouth = face3("ball", EDGE, V(0.28, 0.05, 0.1), 0, 0.14, -0.41)
			-- the mane: rows of spikes swept up and back
			for _, r in { { 5, 46, 22, 0.86, 0.36, 0.86, 0.02 }, { 5, 62, 58, 1.2, 0.44, 0.8, 0.22 }, { 5, 70, 96, 1.35, 0.44, 0.52, 0.32 } } do
				for i = 1, r[1] do
					local fan = (i - (r[1] + 1) / 2) / ((r[1] - 1) / 2) * r[2]
					local len = r[4] * (1 - abs(fan) / 260) * (i % 2 == 0 and 1.14 or 1)
					local base = V(sin(rad(fan)) * 0.34, r[6] - abs(fan) * 0.0022, r[7]) * H
					add("head", "spike", MANE, V(r[5], len, r[5]) * H, CFrame.new(base) * A(0, 0, rad(-fan)) * A(rad(r[3]), 0, 0), { n = i + r[3] })
				end
			end
			for x = -1, 1, 2 do -- sideburns
				add("head", "spike", MANE, V(0.2, 0.5, 0.26) * H, CFrame.new(V(x * 0.41, 0.6, -0.12) * H) * A(pi, 0, 0), { n = x })
			end
			-- arms are solved every frame: shoulder, elbow, fist
			local limbs = {}
			for _, x in { 1, -1 } do
				limbs[x] = {
					upper = solid(m, "ball", SKIN), elbow = solid(m, "ball", DEEP), fore = solid(m, "ball", SKIN),
					guard = solid(m, "tube", LEATHER), rimA = solid(m, "tube", GOLD), rimB = solid(m, "tube", GOLD),
					fist = dyed(m, "GiantFist", LILAC), plate = solid(m, "ball", LEATHER), f1 = solid(m, "tube", LILAC), f2 = solid(m, "tube", LILAC),
				}
			end
			local self = { model = m, ink = m:FindFirstChildOfClass("Highlight"), tip = Vector3.zero, fist = Vector3.zero, chest = CFrame.new(), scale = 1 }
			local list, cfs = {}, {}
			local function put(p: BasePart, cf: CFrame, size: Vector3)
				if (p.Size - size).Magnitude > 0.004 then
					p.Size = size
				end
				table.insert(list, p)
				table.insert(cfs, cf)
			end
			function self.Away()
				for _, d in m:GetChildren() do
					if d:IsA("BasePart") then d.CFrame = AWAY end
				end
			end
			function self.Set(cf: CFrame, s: number, q: any, t: number)
				if CameraRig.Held() and self.drawn then
					return -- the blow lands: it hangs with everybody else
				end
				self.drawn = true
				table.clear(list)
				table.clear(cfs)
				local chest = cf * A(0, q.twist or 0, 0) * A(q.lean or 0, 0, 0)
				local joints: { [string]: CFrame } = {
					chest = chest,
					head = chest * CFrame.new(0, 1.12 * s, -0.04 * s) * A(0, -(q.twist or 0) * 0.85, 0) * A((q.nod or 0) - (q.lean or 0) * 0.7, 0, 0),
				}
				for i = 1, 4 do
					local bend = 0.06 * i * i * 0.5
					joints["tail" .. i] = chest * CFrame.new(V(sin(t * 5 - i * 0.9) * bend, -1.5 - i * 0.56, bend * 1.5 + cos(t * 4 - i) * bend * 0.4) * s) * A(rad(-5 * i), 0, 0)
				end
				mouth.size = V(0.28, 0.05 + 0.2 * (q.yell or 0), 0.12) * H
				for _, e in set do
					local at = joints[e.joint] * CFrame.new(e.at.Position * s) * e.at.Rotation
					if e.spike then
						at *= A(sin(t * 7 + e.n) * 0.06, 0, cos(t * 6 + e.n * 2) * 0.05) * CFrame.new(0, e.size.Y * 0.42 * s, 0)
					end
					put(e.p, at, e.size * s)
				end
				for x, l in limbs do
					local sh = chest * (V(x * 1.26, 0.42, 0) * s)
					local to = cf * ((x == 1 and q.rh or q.lh) * s)
					local d = to - sh
					local len = math.max(d.Magnitude, 0.05)
					local u = d / len
					local far = math.max(1, len / (2.28 * s))
					local l1, l2 = 1.14 * s * far, 1.16 * s * far
					local along = clamp((l1 * l1 - l2 * l2 + len * len) / (2 * len), -l1, l1)
					local pole = cf:VectorToWorldSpace(V(x * 0.9, -0.75, 0.3))
					local side = pole - u * pole:Dot(u)
					local el = sh + u * along + (side.Magnitude > 0.01 and side.Unit or cf.RightVector) * math.sqrt(math.max(0, l1 * l1 - along * along))
					local up = cf.UpVector
					local a, b = CFrame.lookAt((sh + el) / 2, el, up), CFrame.lookAt(el, to, up)
					put(l.upper, a, V(0.74, 0.78, (el - sh).Magnitude / s * 1.3) * s)
					put(l.elbow, CFrame.new(el), V(0.52, 0.52, 0.52) * s)
					local reachL = (to - el).Magnitude
					put(l.fore, b * CFrame.new(0, 0, -reachL * 0.42), V(0.66, 0.68, reachL / s * 1.1) * s)
					put(l.guard, b * CFrame.new(0, 0, -reachL * 0.56) * A(0, pi / 2, 0), V(reachL / s * 0.52, 0.74, 0.74) * s)
					put(l.rimA, b * CFrame.new(0, 0, -reachL * 0.3) * A(0, pi / 2, 0), V(0.12, 0.84, 0.84) * s)
					put(l.rimB, b * CFrame.new(0, 0, -reachL * 0.82) * A(0, pi / 2, 0), V(0.12, 0.8, 0.8) * s)
					local fist = CFrame.new(to) * b.Rotation
					local big = 0.52 * s * (q.fist or 1)
					put(l.fist, fist * CFrame.new(0, 0, 0.7 * big) * FX.FLIP, FIST * big * V(1, 1, 0.68))
					put(l.plate, fist * CFrame.new(0, 0.86 * big, 0.2 * big), V(1.2, 0.4, 1.3) * big)
					local f = x == 1 and (q.finger or 0) or 0
					for i, tube in { l.f1, l.f2 } do
						put(tube, f > 0.02 and fist * CFrame.new(V((i - 1.5) * 0.25, 0.12, -0.42 - f / 2) * s) * A(0, pi / 2, 0) or AWAY, V(math.max(f, 0.05), 0.22, 0.22) * s)
					end
					if x == 1 then
						self.tip, self.fist = fist * (V(0, 0.12, -0.42 - f) * s), to
					end
				end
				self.chest, self.scale = cf, s
				workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			self.Away()
			return self
		end
		-- one fist of a flurry, 0 = guard, 1 = arm at full length, below 0 = drawn back
		local GUARD, LONG = V(0.78, 0.0, -1.0), V(0.3, 0.12, -3.0)
		local function jab(x: number, e: number): Vector3
			local v = GUARD:Lerp(LONG, e)
			return V(v.X * x, v.Y, v.Z)
		end
		-- pose while punch number i is on its way
		local function flurry(right: boolean, e: number): any
			return {
				rh = jab(1, right and e or -0.12), lh = jab(-1, right and -0.12 or e),
				twist = (right and 0.55 or -0.55) * e, lean = rad(-14), nod = rad(4), yell = 1, fist = 1.12,
			}
		end
		local function poof(at: Vector3, s: number, n: number)
			FX.Puffs(at, n, s * 2.6, s * 0.75, LILAC, 0.5, 2)
			FX.Puffs(at + V(0, s * 0.8, 0), math.ceil(n * 0.6), s * 1.8, s * 0.55, PALE, 0.4, 2.5)
		end
		local function planted(p: any, wide: number, stride: number, drop: number, lean: number)
			local up = A(-lean, 0, 0)
			p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
		end
		local function settle(c: any, k: number, from: Vector3, to: Vector3, fov: number, roll: number, raid: boolean?)
			local e = smooth(k)
			local eye, look = c.pos + V(6, 18, 21), V(c.pos.X * 0.4, FLOOR + 3, (c.pos.Z + BOSS.Z) / 2)
			if raid then
				eye, look = V(0, FLOOR + 61, 50), V(0, FLOOR, 4)
			end
			cam(from:Lerp(eye, e), to:Lerp(look, e), lerp(fov, raid and 60 or 66, e), roll * (1 - e))
		end
		local POINT = reach(0.42, 0.32, -1.7, 4)

		function scenes.PhantomRushPunches(c)
			local p, S, pos, color = begin(c)
			local ph, ghost = phantom(c), ghosts(c)
			local side = pos.X > 8 and -1 or 1 -- the lens takes the open side of the street
			local W, hit = 1.7, c.data.HitAt
			local home, stand = pos + V(0, 4, 0.6), pos + V(-2.4 * side, 7.4, -0.6)
			run(c, 0.3, function(k) -- weight back, then the arm snaps out
				local e, snap = out(k * 1.8), out(seg(k, 0.35, 0.75), 4)
				face(p, "Open", "Smirk")
				local lean = rad(9 * e - 19 * snap)
				p.cf = body(pos + V(0, 0, 0.7 * e - 0.9 * snap), -side * 0.3 * e * (1 - snap), S, -0.14 * S * e, lean)
				planted(p, 0.5, -0.3 * e, 0.14 * e, lean)
				p.point = snap > 0
				p.rh, p.lh = reach(1.3, -0.1 + 0.35 * e, 0.6 * e):Lerp(POINT, snap), reach(-1.05, -0.62, 0.1, 0, 0, -30)
				if snap > 0 and c.once("snap") then
					hoop(pos + V(0, 0.3, 0), 1, 10, color, 0.45); hoop(pos + V(0, 0.5, 0), 0.5, 6.5, PALE, 0.35)
					FX.Puffs(pos + V(0, 0.4, 0), 7, 5, 1, LILAC, 0.45, 2.4)
					FX.Sound("swing", 1.2, 1); FX.Sound("sub", 1.2, 0.7); FX.Shake(0.5)
				end
				cam(pos + V(side * (6.6 - k * 0.6), 3.6, -7.6 + k * 0.5), pos + V(0, 3.2, -0.6), 52 - 5 * snap, -5 * e)
			end)
			FX.SpeedLines(hit - 0.45, PALE)
			local T0, BEAT = 0.44, 0.1 -- seven quick ones, and the eighth takes its time
			run(c, hit, function(k, _, t)
				local up = out(seg(t, 0.28, 0.46), 2)
				local i = clamp(floor((t - T0) / BEAT) + 1, 0, 8)
				local f, last = clamp((t - T0) / BEAT - (i - 1), 0, 1), seg(t, T0 + 7 * BEAT, hit)
				local e = i == 0 and -0.3 or f < 0.4 and out(f / 0.4, 2) or 1 - 0.9 * smooth((f - 0.4) / 0.6)
				if i == 8 then e = last < 0.5 and -0.55 * out(last / 0.5) or lerp(-0.55, 1.2, inn(seg(last, 0.5, 1), 1.7)) end
				local at = home:Lerp(stand, up) + V(0, 0, -1.3 * seg(t, T0, hit) - 1.2 * (i == 8 and math.max(e, 0) or 0))
				ph.Set(CFrame.new(at), W * lerp(0.3, 1, up), flurry(i % 2 == 0, e), t)
				if c.once("rise") then poof(home, W, 7); FX.Sound("void", 1.3, 0.9, 0.3) end
				if i >= 1 and i < 8 and c.once("p" .. i) then
					local x = i % 2 == 0 and 0.35 or -0.35
					local mark = at + V(x * W, rng:NextNumber(-0.5, 0.6), -3.4 * W)
					for n = 1, 3 do
						ghost(at + V(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.2, 1.3), rng:NextNumber(-1.8, -1)) * W, AHEAD, W * rng:NextNumber(1.7, 2.6), n == 1 and WHITE or n == 2 and PALE or LILAC, 0.2, rng:NextNumber(5, 8))
					end
					hoop(across(mark, AHEAD), 0.5, 2.2 + i * 0.25, i % 2 == 0 and PALE or LILAC, 0.2)
					FX.Sound("punch", 1.25 + i * 0.05, 0.6); FX.Shake(0.2 + i * 0.09)
				end
				if i == 8 and c.once("wind") then FX.Sound("swing", 0.8, 1.1) end
				face(p, "Open", "Smirk")
				p.point, p.rh, p.lh = true, POINT, reach(-1.05, -0.62, 0.1, 0, 0, -30)
				p.cf = body(pos + V(0, 0, -0.2), 0, S, -0.1 * S, rad(-10))
				planted(p, 0.5, -0.3, 0.1, rad(-10))
				cam(pos + V(side * lerp(8.4, 14, out(k * 1.6)), lerp(4, 6.4, smooth(k)), lerp(-9, -5.5, smooth(k))), pos + V(-side * 1.1, lerp(4.4, 5.6, out(k * 2)), lerp(-1.4, -3.6, k)), lerp(54, 58, k), lerp(-5, 5, smooth(k)))
			end)
			local mark = ph.fist + V(0, 0, -1.6)
			CameraRig.Hit(1.3); FX.ImpactFrame(color)
			for i = 1, 3 do hoop(across(mark + V(0, 0, -i * 0.8), AHEAD), 0.8, 3.4 + i * 1.9, i == 2 and LILAC or i == 1 and WHITE or color, 0.26 + i * 0.07) end
			spark(mark + V(0, 0, 1), 6, PALE); ghost(mark + V(0, 0, 1), AHEAD, W * 4, PALE, 0.32, 9)
			FX.Sound("punch", 0.75, 1.3); FX.Sound("boom", 1.1, 0.8); FX.Shake(1.7)
			watch(c, function(k, t) -- it folds back into him; his hands go back where they live
				local gone, e = inn(seg(k, 0.12, 0.42), 2), smooth(seg(k, 0.15, 0.7))
				if gone < 1 then
					ph.Set(CFrame.new((stand + V(0, 0, -2.5)):Lerp(home, gone)), W * lerp(1, 0.25, gone), flurry(true, lerp(1.2, 0, gone)), t)
				elseif c.once("fold") then
					ph.Away()
				end
				if gone > 0.25 and c.once("poof") then poof(stand + V(0, -1.5, -1.5), W, 9); FX.Sound("wind", 1.5, 0.6, 0.3) end
				face(p, e > 0.4 and "Shut" or "Open", "Smirk")
				p.point = e < 0.3
				p.rh, p.lh = POINT:Lerp(reach(1.0, -0.72, 0.12, 0, 0, 30), e), reach(-1.0, -0.72, 0.12, 0, 0, -30)
				p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
				p.cf = body(pos, 0, S, 0, rad(-10 * (1 - e)))
				settle(c, seg(k, 0.1, 1), pos + V(side * 14, 6.4, -5.5), pos + V(-side * 1.1, 5.6, -3.6), 58, 5)
			end)
		end

		-- the two fingers at full stretch: a clear purple shell around two pale cores, with a point on the end
		local function spear(c: any): (Vector3, Vector3, number) -> ()
			local m = inked(c, "FingerSpear")
			local shell, tip = solid(m, "tube", LILAC), dyed(m, "IceSpike", PALE)
			local cores = { solid(m, "tube", WHITE), solid(m, "tube", PALE) }
			shell.Transparency = 0.5
			return function(a: Vector3, b: Vector3, w: number)
				local len = (b - a).Magnitude
				if w < 0.03 or len < 0.1 then
					shell.CFrame, tip.CFrame, cores[1].CFrame, cores[2].CFrame = AWAY, AWAY, AWAY, AWAY
					return
				end
				local cf = CFrame.lookAt((a + b) / 2, b)
				shell.Size, shell.CFrame = V(len, w * 1.7, w * 1.7), cf * A(0, pi / 2, 0)
				for i, q in cores do
					q.Size, q.CFrame = V(len, w * 0.56, w * 0.56), cf * CFrame.new((i - 1.5) * w * 0.62, 0, 0) * A(0, pi / 2, 0)
				end
				tip.Size = V(w * 1.9, w * 4.4, w * 1.9)
				tip.CFrame = CFrame.lookAt(b, b + (b - a)) * A(-pi / 2, 0, 0) * CFrame.new(0, w * 1.9, 0)
			end
		end

		function scenes.PiercingFingerShot(c)
			local p, S, pos, color = begin(c)
			local ph, lance = phantom(c), spear(c)
			local side = pos.X > 8 and -1 or 1
			local W, hit = 1.7, c.data.HitAt
			local home, stand = pos + V(-1.6 * side, 3, 1.4), pos + V(-3.4 * side, 7, 0.6)
			local finger2 = solid(inked(c, "Finger"), "tube", hex("E8BE98"))
			local focus = keep(c, FX.Ball(V(0, -120, 0), 0.4, PALE, 0, Enum.Material.SmoothPlastic))
			local function brace(e: number, lean: number)
				p.cf = body(pos, 0, S, -0.32 * S * e, lean)
				p.squash = V(1 + 0.06 * e, 1 - 0.08 * e, 1 + 0.06 * e)
				planted(p, 0.42 + 0.24 * e, 0.4 * e, 0.32 * e, lean)
				p.lh = reach(-1.25, -0.35, 0.35 * e)
			end
			local function digits(on: boolean) -- his middle finger lies along the index
				local h = c.rig:HandWorld()
				finger2.Size, finger2.CFrame = V(0.42, 0.13, 0.13) * S, on and h * CFrame.new(V(-0.1, 0.06, -0.38) * S) * A(0, pi / 2, 0) or AWAY
			end
			run(c, 0.4, function(k, _, t) -- low, arm cocked; it climbs out of his shadow
				local e, snap, up = out(k * 1.6), out(seg(k, 0.6, 0.9), 4), out(seg(k, 0.1, 0.95), 2)
				face(p, "Open", "Smirk")
				brace(e, rad(-8 * e - 6 * snap))
				p.point = snap > 0.2
				p.rh = reach(1.28, -0.3, -0.25):Lerp(reach(1.35, 0.15, 1.0), e):Lerp(POINT, snap)
				digits(p.point)
				ph.Set(CFrame.new(home:Lerp(stand, up)), W * lerp(0.35, 1, up), {
					rh = V(1.6, -0.3, 0.6):Lerp(V(1.2, -0.2, -1.7), snap), lh = V(-1.2, -0.5, -0.7), twist = -0.5 * (1 - snap), lean = rad(-8), finger = 0.55 * snap,
				}, t)
				if c.once("rise") then poof(home, W, 6); hoop(pos + V(0, 0.3, 0), 1, 8, color, 0.4); FX.Sound("charge", 1.3, 0.9, 0.7) end
				if snap > 0 and c.once("snap") then FX.Sound("swing", 1.4, 0.9); FX.Shake(0.35) end
				cam(pos + V(side * (8.4 + k), 4.4, -11.4), pos + V(-side * 1.5, 5.4, -0.5), 56 - 3 * k, 5 * e)
			end)
			local goal = BOSS + V(0, 0.5, 5.6)
			run(c, 0.78, function(k, dt, t) -- everything it has, drawn into two fingertips
				face(p, "Open", "Smirk"); brace(1, rad(-14)); p.point, p.rh = true, POINT; digits(true)
				local cf = CFrame.lookAt(stand, V(goal.X, stand.Y, goal.Z))
				ph.Set(cf, W, { rh = V(1.2, -0.2, -1.7 + 0.3 * k + 0.012 * sin(t * 90)), lh = V(-1.2, -0.5, -0.4 - 0.2 * k), twist = 0.12 - 0.3 * k, lean = rad(-8), finger = 0.55 }, t)
				local d = 0.5 + 0.7 * k + 0.12 * sin(t * 50)
				focus.Size, focus.CFrame = V(d, d, d), CFrame.new(ph.tip)
				if every(t, dt, 14) then hoop(across(ph.tip, goal - ph.tip), 3.6 - 1.4 * k, 0.5, k < 0.5 and LILAC or PALE, 0.17); FX.Sound("tick", 1.2 + k, 0.8) end
				local e = smooth(k)
				cam(pos + V(side * lerp(9.4, 5.6, e), lerp(4.4, 6.6, e), lerp(-11.4, -11.8, e)), (pos + V(-side * 1.5, 5.4, -0.5)):Lerp(ph.tip:Lerp(ph.chest.Position, 0.45) + V(0, 0.8, 0), e), 53 - 9 * e, 5)
			end)
			focus.CFrame = AWAY
			FX.SpeedLines(hit - 0.78, PALE); FX.Sound("lunge", 1.2, 1.3); FX.Sound("zap", 1.4, 0.9); FX.Shake(0.7)
			local from: Vector3 = ph.tip
			local aim = (goal - from).Unit
			local len = (goal - from).Magnitude
			hoop(across(from, aim), 0.6, 5.5, WHITE, 0.3)
			local eye, look = pos + V(side * 8, 11, 14), from:Lerp(goal, 0.55)
			local rings = 0
			run(c, hit, function(k, _, t) -- and the fingers simply keep going
				face(p, "Open", "Open"); brace(1, rad(-16)); p.point, p.rh = true, POINT; digits(true)
				local cf = CFrame.lookAt(stand, V(goal.X, stand.Y, goal.Z))
				ph.Set(cf, W, { rh = V(0.95, 0.1, -2.15), lh = V(-1.2, -0.4, 0.1), twist = 0.32, lean = rad(-14), finger = 0.55, yell = 1 }, t)
				local e = inn(k, 1.5)
				local tip = from + aim * math.max(1, (len - 3) * e)
				lance(ph.tip, tip, 0.62 + 0.05 * sin(t * 70))
				while rings < floor(len * e / 5) do
					rings += 1
					hoop(across(from + aim * (rings * 5), aim), 0.9, 3.6 + rings * 0.22, rings % 2 == 0 and PALE or LILAC, 0.36)
				end
				local m = smooth(k * 1.25)
				cam((pos + V(side * 5.6, 6.6, -11.8)):Lerp(eye, m), ph.tip:Lerp(look, m), lerp(46, 64, m), lerp(5, -4, m))
			end)
			CameraRig.Hit(1.4); FX.ImpactFrame(color)
			spark(goal + V(0, 0, 1.5), 8, WHITE)
			for i = 1, 3 do hoop(across(goal + V(0, 0, i), aim), 1, 4 + i * 3, i == 2 and LILAC or i == 1 and WHITE or color, 0.28 + i * 0.08) end
			FX.Sound("punch", 0.7, 1.3); FX.Sound("energyBlast", 1.2, 0.8); FX.Shake(1.8)
			watch(c, function(k, t) -- the fingers snap home
				local back, gone, e = inn(seg(k, 0.05, 0.4), 1.6), inn(seg(k, 0.4, 0.68), 2), smooth(seg(k, 0.3, 0.85))
				if back < 1 then lance(ph.tip, (goal - aim * 3):Lerp(ph.tip, back), 0.62 * (1 - 0.5 * back)) else lance(pos, pos, 0) end
				if gone < 1 then
					ph.Set(CFrame.new(stand:Lerp(home, gone)), W * lerp(1, 0.25, gone), { rh = V(0.95, 0.1, -2.15):Lerp(V(1.1, 0.7, -0.5), back), lh = V(-1.2, -0.4, -0.2), twist = 0.32 - 0.7 * back, lean = rad(-14 + 20 * back), finger = 0.55 * (1 - gone) }, t)
				elseif c.once("fold") then
					ph.Away()
				end
				if gone > 0.3 and c.once("poof") then poof(stand + V(0, -1.6, 0), W, 8) end
				face(p, "Open", "Smirk"); brace(1 - e, rad(-16 + 22 * back) * (1 - e))
				p.point = e < 0.2; digits(p.point)
				p.rh = POINT:Lerp(reach(1.0, -0.72, 0.12, 0, 0, 30), e)
				p.lh = reach(-1.25, -0.35, 0.3):Lerp(reach(-1.0, -0.72, 0.12, 0, 0, -30), e)
				settle(c, seg(k, 0.05, 1), eye, look, 64, -4)
			end)
		end

		function scenes.FrozenMoment(c)
			local small = c.S
			local p, S, pos, color = begin(c, 2.1)
			local hit = c.data.HitAt
			local side = pos.X > 8 and -1 or 1
			local ph, ghost = phantom(c), ghosts(c)
			-- the cap turns on his head; whatever happens to the scene, it is put back
			local hat = c.rig.parts.Hair
			local hatC, hatTurn = hat and hat.c, hat and hat.turn
			local function cap(a: number)
				if hat then
					local r = A(-a, 0, 0)
					hat.c, hat.turn = r * hatC, r * hatTurn
				end
			end
			keep(c, { Destroy = function() cap(0) end })
			-- the colour of stopped time belongs to the scene: it goes with the trash even if the scene is cut short
			local grade = keep(c, Instance.new("ColorCorrectionEffect"))
			grade.Name, grade.Parent = "TimeStopScene", game:GetService("Lighting")
			local calm = game:GetService("GuiService").ReducedMotionEnabled
			local function frozen(age: number)
				if age < 0.17 and not calm then -- one negative, then ink and violet
					grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = -2, -0.25, 0, PALE
				else
					local e = out((age - 0.17) / 0.3)
					grade.Contrast, grade.Saturation, grade.Brightness = lerp(1, 0.42, e), lerp(-1, -0.72, e), -0.03
					grade.TintColor = hex("C4B2FF")
				end
			end
			-- splinters of aura. They run on their own clock, so they can stop dead in the air
			local crowd = inked(c, "Shards")
			local shards = {}
			for i = 1, 24 do
				local ang, r = i * 2.4, rng:NextNumber(4.2, 11)
				shards[i] = { p = dyed(crowd, "IceSpike", i % 3 == 0 and PALE or i % 3 == 1 and LILAC or DEEP), x = cos(ang) * r, z = sin(ang) * r * 0.8 - 2, y = rng:NextNumber(0, 15), v = rng:NextNumber(7, 15), s = rng:NextNumber(0.35, 0.95), n = i }
			end
			local clock = 0
			local function drift(dt: number, power: number)
				clock += dt
				for _, q in shards do
					local y = (q.y + clock * q.v) % 15
					local z = q.s * power * math.min(1, y / 2, (15 - y) / 2)
					q.p.Size = V(0.5, 1.9, 0.5) * math.max(z, 0.02)
					q.p.CFrame = z < 0.02 and AWAY or CFrame.new(pos + V(q.x, y, q.z)) * A(clock * 2 + q.n, q.n, clock * 1.4)
				end
			end
			FX.Mood(LILAC, -0.22, 0.4, -0.25)

			-- 1. two fingers on the brim. Down over the eyes, and up again
			run(c, 1.0, function(k, _, t)
				local grab, pull, up = smooth(seg(k, 0, 0.24)), smooth(seg(k, 0.24, 0.5)), out(seg(k, 0.6, 0.84), 3)
				local down = pull * (1 - up)
				face(p, (pull > 0.5 and up < 0.12) and "Shut" or "Open", "Smirk")
				p.cf = body(pos, pi - 0.16 + 0.1 * up, S, -0.03 * S * down, rad(-6 * down + 3 * up))
				cap(rad(15 * down + 2 * up))
				p.rh = reach(1.1, -0.5, -0.5):Lerp(reach(0.64, 0.36 - 0.3 * down, -1.5, 62, 20), grab)
				p.lh = reach(-1.0, -0.72, 0.12, 0, 0, -30)
				if pull > 0 and c.once("tug") then FX.Sound("land", 1.7, 0.5) end
				if up > 0 and c.once("glare") then
					spark(p.cf * (V(-0.36, 0.05, -1.25) * S), 1.3, WHITE); FX.Sound("sub", 0.9, 1); FX.Sound("draw", 0.7, 0.7); FX.Shake(0.4)
				end
				local e = smooth(k)
				cam(pos + V(1.7 - 1.3 * e, 2.9 - 0.4 * e, 10 - 2.6 * e), pos + V(-0.1, 3.8 + 0.2 * e, 0), 44 - 4 * e, -4 + 5 * e)
				local _ = t
			end)

			-- 2. it stands up behind him, and both of them point at you
			local BIG, back = 2.2, pos + V(0, 9.6, -3.6)
			run(c, 2.2, function(k, dt, t)
				local rise, aim = out(seg(k, 0.04, 0.5), 2.4), out(seg(k, 0.6, 0.74), 4)
				if c.once("rise") then poof(pos + V(0, 4, -7), BIG, 12); hoop(pos + V(0, 0.3, -1), 1.5, 15, color, 0.6); FX.Sound("void", 0.8, 1.4, 0.8); FX.Sound("charge", 0.7, 1, 0.9); FX.Shake(1.1) end
				face(p, "Open", aim > 0 and "Open" or "Smirk")
				p.cf = body(pos, pi - 0.06, S, 0, rad(9 - 17 * aim)); cap(rad(-3))
				p.point = aim > 0
				p.rh = reach(0.64, 0.36, -1.5, 62, 20):Lerp(reach(1.35, 0.2, 0.5), seg(k, 0.3, 0.55)):Lerp(reach(0.98, -0.05, -1.75), aim)
				local cross = seg(k, 0.36, 0.58)
				ph.Set(CFrame.new((pos + V(0, 3, -3.6)):Lerp(back + V(0, 0.16 * sin(t * 5), 0), rise)) * A(0, pi, 0), BIG * lerp(0.4, 1, rise), {
					rh = V(1.75, -0.9, -0.5):Lerp(V(1.7, 0.4, 0.5), cross):Lerp(V(1.45, -0.15, -2.15), aim), lh = V(-1.75, -0.9, -0.5):Lerp(V(-1.35, -0.75, -0.6), aim),
					twist = -0.3 * cross + 0.6 * aim, lean = rad(-6 * aim), finger = 0.6 * aim, yell = aim, fist = 1.05,
				}, t)
				drift(dt * (1 + 1.4 * rise), rise)
				if aim > 0 and c.once("aim") then
					FX.SpeedLines(0.4, PALE); FX.Sound("swing", 0.8, 1.3); FX.Sound("sub", 0.8, 1.2); FX.Shake(1.2)
					hoop(across(p.cf * (V(0.5, 0.2, -2.3) * S), V(0, 0, 1)), 0.4, 3, PALE, 0.3); hoop(pos + V(0, 0.4, 0), 2, 12, PALE, 0.4)
				end
				local e = out(k * 1.2, 2)
				cam(pos + V(lerp(0.4, 4.6, e), lerp(2.5, 3, e), lerp(7.4, 18, e)), pos + V(lerp(-0.1, 0, e), lerp(4, 7.6, e), 0), lerp(40, 57, e), lerp(1, -5, e))
			end)

			-- 3. and the world stops
			FX.Mood(nil, nil, 0.1)
			local dome = {}
			for i, l in { { LILAC, 0.55 }, { PALE, 0.7 }, { DEEP, 0.6 } } do dome[i] = keep(c, FX.Ball(V(0, -120, 0), 1, l[1] :: Color3, l[2] :: number, Enum.Material.SmoothPlastic)) end
			local stopAt = 2.2 + 0.16
			local eye3, look3 = pos + V(side * 14, 12, 18), V(pos.X * 0.35, FLOOR + 5.5, lerp(pos.Z, BOSS.Z, 0.42))
			run(c, 3.0, function(k, dt, t)
				local age = t - stopAt
				local burst = out(seg(t, 2.2, stopAt + 0.06), 3)
				face(p, "Open", "Open")
				p.cf, p.point = body(pos, 0, S, 0, rad(-6)), false
				p.rh, p.lh = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30)
				local live = math.min(t, stopAt + 0.1)
				ph.Set(CFrame.new(pos + V(0, 9, -2.6)), BIG, { rh = V(0.7, 0.4, -1):Lerp(V(2.1, 0.75, -0.35), burst), lh = V(-0.7, 0.4, -1):Lerp(V(-2.1, 0.75, -0.35), burst), lean = rad(10 * burst), nod = rad(8 * burst), yell = burst, fist = 1.15 }, live)
				if age < 0 then
					drift(dt * 3, 1)
				else
					if c.once("stop") then
						ph.ink.OutlineColor = PALE
						FX.Sound("void", 0.5, 1.6, 0.9); FX.Sound("boom", 0.5, 1.2); FX.Shake(1.8); CameraRig.Hit(0.6)
						for i = 1, 4 do task.delay((i - 1) * 0.07, hoop, pos + V(0, 0.3 + i * 0.1, 0), 2, 16 + i * 13, i % 2 == 0 and PALE or color, 0.5 + i * 0.06) end
					end
					frozen(age)
					for i, q in dome do
						local r = 150 * inn(seg(age, (i - 1) * 0.07, 0.42 + (i - 1) * 0.07), 1.6)
						q.Size, q.CFrame = V(1, 1, 1) * math.max(r, 0.1), r > 149 and AWAY or CFrame.new(pos + V(0, 3, 0))
					end
					for i = 0, 2 do -- a clock running down
						if age > 0.2 + i * 0.16 and c.once("tick" .. i) then FX.Sound("tick", 0.9 - i * 0.22, 1.6) end
					end
				end
				cam(eye3:Lerp(eye3 + V(-side * 1.5, -1, -2), k), look3, 62, side * 4)
			end)
			for _, q in dome do q.CFrame = AWAY end

			-- 4. nobody moves but the two of them. Every fist it throws stays hanging where it was thrown
			local front = V(0, FLOOR + 8.6, BOSS.Z + 13.6)
			local hung = {}
			local G0, STEP, PUNCHES = 3.18, 0.058, 8
			local cuts = { -- over its shoulder, into its face, then the whole blow from the side
				{ 3.34, V(9.5, FLOOR + 14, -5), V(-0.5, FLOOR + 8.8, -25), 60, 8 },
				{ 3.55, V(-13.5, FLOOR + 5.5, -29), V(1, FLOOR + 9.5, -21), 60, -11 },
				{ 9, V(20.5, FLOOR + 8, -14.5), V(-0.5, FLOOR + 9, -25), 58, 6 },
			}
			FX.Sound("lunge", 0.7, 1.5); FX.SpeedLines(hit - 3.0, PALE)
			hoop(across(pos + V(0, 9, -4), AHEAD), 1, 9, PALE, 0.3)
			local last = 0
			run(c, hit, function(_, _, t)
				frozen(t - stopAt)
				face(p, "Open", "Smirk")
				p.cf, p.point = body(pos, 0, S), true
				p.rh, p.lh = reach(0.5, 0.2, -1.75), reach(-1.0, -0.72, 0.12, 0, 0, -30)
				if t < G0 then
					local e = inn(seg(t, 3.0, G0), 1.5)
					local at = (pos + V(0, 9, -2.6)):Lerp(front, e)
					ph.Set(CFrame.new(at), BIG, { rh = V(1.5, -0.1, 0.9), lh = V(-0.7, 0.1, -1.2), twist = -0.5, lean = rad(-38), nod = rad(12), fist = 1.15 }, t)
					cam(at + V(side * 5.5, 3.2, 12 - 3 * e), at + V(0, -0.4, -9), 66 + 8 * e, -side * 6)
					return
				end
				local i = clamp(floor((t - G0) / STEP) + 1, 1, PUNCHES + 1)
				local f = clamp((t - G0) / STEP - (i - 1), 0, 1)
				local e = f < 0.45 and out(f / 0.45, 2) or 1 - 0.85 * smooth((f - 0.45) / 0.55)
				local right = i % 2 == 0
				if i > PUNCHES then -- the last one is wound all the way up
					local w = seg(t, G0 + PUNCHES * STEP, hit)
					right, e = true, w < 0.42 and -0.7 * out(w / 0.42) or lerp(-0.7, 1.25, inn(seg(w, 0.42, 1), 1.8))
				end
				local pose = flurry(right, e)
				pose.lean = rad(-18)
				ph.Set(CFrame.new(front + V(0, 0, -math.max(0, i > PUNCHES and e or 0) * 1.4)), BIG, pose, t)
				if i > last and i <= PUNCHES then
					last = i
					for n = 1, 2 do
						local at = front + V(rng:NextNumber(-2.4, 5.4), rng:NextNumber(-4, 4), rng:NextNumber(-8.6, -6.4))
						local dir = (BOSS + V(rng:NextNumber(-2, 2), rng:NextNumber(-3, 4), 0) - at).Unit
						local size = rng:NextNumber(2.5, 4)
						table.insert(hung, { p = ghost(at, dir, size, n == 1 and (i % 2 == 0 and WHITE or PALE) or LILAC, 0, 0), at = at, dir = dir, size = size })
						hoop(across(at + dir * 1.6, dir), 0.6, 3.2 + i * 0.2, n == 1 and PALE or LILAC, 0.26)
					end
					FX.Sound("punch", 1 + i * 0.05, 0.75); FX.Shake(0.45 + i * 0.1)
				end
				if i > PUNCHES and c.once("wind") then FX.Sound("swing", 0.6, 1.4) end
				for n, q in cuts do
					if t < q[1] then
						if c.once("cut" .. n) then FX.Shake(0.8) end
						cam(q[2] + (q[3] - q[2]).Unit * (t - G0) * 3, q[3], q[4], q[5])
						break
					end
				end
			end)
			local mark = V(0, FLOOR + 9, BOSS.Z + 6)
			ph.ink.OutlineColor = EDGE
			CameraRig.Hit(1.7); slam(WHITE, 3)
			spark(mark + V(0, 0, 2), 9, WHITE); FX.Sound("punch", 0.6, 1.5)
			hoop(across(mark, AHEAD), 1, 9, PALE, 0.35)

			-- 5. time comes back, and everything lands at once
			grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0, 0, 0, WHITE -- at once: the impact frame has its own grade, and two of them turn it green
			local cut = cuts[3]
			local eye5 = cut[2] + (cut[3] - cut[2]).Unit * (hit - G0) * 3
			watch(c, function(k, t)
				local age = t - hit
				if age > 0.12 and c.once("land") then
					for n, q in hung do
						task.delay((n % 5) * 0.018, function()
							if q.p.Parent then
								local to = q.at + q.dir * 6
								FX.Fade(q.p, 0.2, { CFrame = CFrame.lookAt(to, to + q.dir) * FX.FLIP, Size = q.p.Size * V(0.4, 0.4, 1.4), Transparency = 0.1 }, "Quart", "In")
							end
						end)
					end
				end
				if age > 0.24 and c.once("wave") then
					for i = 1, 4 do
						hoop(across(mark + V(0, 0, i * 1.2), AHEAD), 2, 9 + i * 6, i % 2 == 0 and LILAC or PALE, 0.4 + i * 0.09)
						hoop(V(0, FLOOR + 0.3 + i * 0.1, BOSS.Z + 6), 3, 14 + i * 10, i % 2 == 0 and color or PALE, 0.45 + i * 0.1)
					end
					FX.Puffs(V(0, FLOOR + 1, BOSS.Z + 8), 14, 22, 2.8, PALE, 0.7, 4); FX.Puffs(mark, 8, 9, 2, LILAC, 0.55, 3)
					FX.Rubble(V(0, FLOOR + 0.2, BOSS.Z + 9), 10, 13, DEEP); spark(mark + V(0, 0, 3), 12, PALE)
					FX.Sound("boom", 0.45, 1.8); FX.Sound("blastBig", 0.9, 1); FX.Shake(3)
				end
				-- the splinters remember they were falling
				for _, q in shards do
					local z = 1 - seg(age, 0.05, 0.4)
					if z > 0 then q.p.Size *= 0.93; q.p.CFrame -= V(0, 40 * age * 0.016, 0) else q.p.CFrame = AWAY end
				end
				local gone = inn(seg(age, 0.34, 0.62), 2)
				if gone < 1 then
					ph.Set(CFrame.new(front + V(0, 3 * gone, 1.6 * out(seg(age, 0.2, 0.5)) - 1.4)), BIG * (1 - 0.75 * gone), flurry(true, lerp(1.25, 0.2, gone)), t)
				elseif c.once("fold") then
					ph.Away(); poof(front + V(0, 2, 0), BIG, 10)
				end
				p.scale, p.point = lerp(S, small, smooth(k)), false
				cap(0); face(p, k > 0.5 and "Shut" or "Open", "Smirk"); pockets(p)
				p.cf = body(pos, 0, p.scale)
				settle(c, seg(k, 0.26, 1), eye5, cut[3], cut[4], cut[5], true)
			end)
		end
	end

	------------------------------------------------------------------ Phantom Brawlers: Golden Night Lord
	function scenes.KnifeThrow(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(1.2, 0.6, -0.5)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-16))
			p.rh = reach(0.3, 0.3, -1.6)
			if c.once("knives") then FX.Ring(pos + V(0, 2.5, -2), 0.8, 10, color, 0.3); FX.Sound("slash", 1.8, 1.0) end
			cam(pos + V(8, 5.5, 12), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.PhantomBarrage(c)
		local p, S, pos, color = begin(c)
		run(c, 0.7, function(k)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.7, 0.1, -0.7), reach(-0.7, 0.1, -0.7)
			cam(pos + V(4.8, 3.8, 8.8), pos + V(0, 3.3, 0), 50)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			p.cf = body(pos, 0, S, 0, rad(-14))
			local alt = sin(t * 48)
			p.rh = reach(0.8, 0.2, -1.1 - math.max(0, alt) * 0.6)
			p.lh = reach(-0.8, 0.2, -1.1 - math.max(0, -alt) * 0.6)
			if every(t, dt, 16) then FX.Burst(pos + V(0, 3, -4), "spark", 5, WHITE, color, 26, 0.9, 0.25); FX.Sound("hit", 1.35, 0.7) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.StoppedTimeRoadRoller(c)
		local p, S, pos, color = begin(c, 2.1)
		local aura = blaze(c, hex("9A7010"), hex("E8C24A"), 0.28)
		FX.Mood(hex("E8C24A"), -0.18, 0.4, -0.25)
		run(c, 1.0, function(k) -- 0.0-1.0: Golden Night Lord หันหลัง ค่อยๆ หันมายิ้ม
			face(p, "Open", "Smirk")
			p.cf = body(pos, k * pi, S)
			p.rh, p.lh = reach(1.2, -0.2, 0), reach(-1.2, -0.2, 0)
			if k > 0.65 and c.once("grin") then glint(pos + V(0.4, 4.1, -1.6), 3.2, hex("E8C24A")) end
			cam(pos + V(3.2, 3.8, 7.8 - k * 1.2), pos + V(0, 3.6, 0), 44)
		end)
		run(c, 2.0, function(k, dt, t) -- 1.0-2.0: Stopped-Time Road Roller โผล่ ฉากเปลี่ยนโทนทอง
			local e = out(k, 2)
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(1.4, 1.1 * e, -0.2), reach(-1.4, 1.1 * e, -0.2)
			aura(pos, 4.5 * e, 11 * e, t)
			if c.once("toki") then
				FX.Ring(pos + V(0, 2, 0), 2, 42, color, 0.65)
				FX.Sound("void", 0.5, 1.5, 0.9); FX.Shake(1.8)
			end
			cam(pos + V(6 + e * 5, 5 + e * 4, 11 + e * 8), pos + V(0, 3.5, 0), 54)
		end)
		run(c, 2.8, function(k, dt, t) -- 2.0-2.8: มีดหลายเล่มลอยค้าง กล้องลอยผ่าน
			p.cf = body(pos, 0, S)
			p.rh, p.lh = reach(1.3, 1.2, -0.3), reach(-1.3, 1.2, -0.3)
			if every(t, dt, 10) then
				FX.Star(CFrame.new(pos + V(rng:NextNumber(-10, 10), 4, rng:NextNumber(-12, 0))), 3.5, hex("C9CED6"), 0.45)
			end
			cam(pos + V(10 - k * 6, 8, 16 - k * 6), pos + V(0, 3.5, -10), 60)
		end)
		run(c, c.data.HitAt, function(k) -- 2.8-3.8 (Hit): มีดพุ่งลง + รถบดถนนตกลงบนบอส
			p.cf = body(pos, 0, S, 0, rad(-18))
			p.rh = reach(0.5, 0.2, -1.6)
			if c.once("roller") then slam(color, 3.0); FX.SpeedLines(0.55, color) end
			cam(pos + V(12, 11, 20), c.data.BossPosition + V(0, 5, 0), 64)
		end)
		watch(c, function(k)
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Blade Corps: Sleepy Thunder Blade
	function scenes.LightningLineDash(c)
		local p, S, pos, color = begin(c)
		run(c, 0.55, function(k)
			face(p, "Closed", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S, -0.5, rad(20))
			p.rh = reach(-0.4, -0.2, -0.6)
			cam(pos + V(4.2, 3.2, 7.8), pos + V(0, 2.8, 0), 46)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-26))
			p.rh = reach(1.3, 0.1, 0.8)
			if c.once("zenq") then FX.Ring(pos + V(0, 2, -2), 0.8, 12, color, 0.3); FX.Sound("zap", 1.7, 1.1); FX.Shake(1.2) end
			cam(pos + V(8, 5.5, 12), pos + V(0, 3, -10), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.SixfoldLightningDash(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k)
			face(p, "Closed", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S, -0.5, rad(18))
			p.rh = reach(-0.4, -0.2, -0.6)
			cam(pos + V(4.5, 3.4, 8.2), pos + V(0, 3.0, 0), 48)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-24))
			if every(t, dt, 10) then FX.Burst(pos + V(rng:NextNumber(-5, 5), 2.5, -5), "spark", 8, WHITE, color, 34, 1.1, 0.25); FX.Sound("zap", 1.8, 0.8) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -8), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.ThunderWyrmZigzag(c)
		local p, S, pos, color = begin(c, 2.1)
		local aura = blaze(c, hex("F29A1F"), hex("FFE45C"), 0.26)
		FX.Mood(hex("FFE45C"), -0.22, 0.45, -0.3)
		run(c, 1.0, function(k) -- 0.0-1.0: นั่งคุกเข่าหลับตา มือจับด้าม ฉากหลังมืดลง
			face(p, "Closed", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S, -0.6, rad(22))
			p.rh = reach(-0.4, -0.2, -0.6)
			cam(pos + V(3.5, 3.2, 7.2 - k * 1.2), pos + V(0, 2.8, 0), 42)
		end)
		run(c, 1.6, function(k) -- 1.0-1.6: ประกายไฟที่ด้ามดาบ ตาเปิด
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S, -0.5, rad(24))
			if c.once("zenspark") then glint(pos + V(0.5, 3.4, -1.6), 3.6, hex("FFE45C")); FX.Sound("zap", 1.9, 1.0) end
			cam(pos + V(3.2, 3.0, 6.0), pos + V(0, 2.9, 0), 44)
		end)
		run(c, 2.6, function(k, dt, t) -- 1.6-2.6: พุ่งออกไปเร็วมาก เหลือแค่เส้นแสง
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-28))
			p.rh = reach(1.3, 0.1, 0.9)
			aura(pos, 4.5, 11, t)
			if every(t, dt, 12) then FX.Burst(pos + V(0, 2.5, -4 - k * 18), "spark", 10, WHITE, hex("FFE45C"), 38, 1.2, 0.3) end
			cam(pos + V(9, 6, 13 - k * 12), pos + V(0, 3, -12 - k * 12), 62)
		end)
		run(c, c.data.HitAt, function(k) -- 2.6-3.4 (Hit): มังกรสายฟ้าผ่าทั้งถนนถึงบอส
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-22))
			if c.once("zenhit") then slam(color, 2.8); FX.SpeedLines(0.55, hex("FFE45C")) end
			cam(pos + V(11, 9, 18), c.data.BossPosition + V(0, 5, 0), 64)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Soul Wardens: Snow Dance Soul Maiden
	function scenes.FrostRingDance(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(0.4, 1.4, -0.3)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.4, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, -0.2)
			p.rh = reach(0.2, -0.4, -1.2)
			if c.once("frostRing") then FX.Ring(pos + V(0, 0.6, 0), 1, 14, color, 0.45); FX.Sound("zap", 1.6, 0.9) end
			cam(pos + V(9, 6.5, 13), pos + V(0, 3, -4), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.GlacierWaveDance(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(-1.1, 0.2, -0.8)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-12))
			p.rh = reach(1.1, 0.2, -1.4)
			if c.once("glacierWave") then FX.Ring(pos + V(0, 2, -3), 1, 11, color, 0.35); FX.Sound("slash", 1.4, 1.0) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -8), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.AbsoluteZeroField(c)
		local p, S, pos, color = begin(c, 2.1)
		local aura = blaze(c, hex("8FBED6"), hex("EEF9FF"), 0.28)
		FX.Mood(hex("DDF4FF"), -0.1, 0.3, -0.15)
		run(c, 1.0, function(k) -- 0.0-1.0: ปักดาบลงพื้น
			face(p, "Closed", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.3, -0.3, -0.9), reach(-0.3, -0.3, -0.9)
			cam(pos + V(3.8, 3.6, 8.0 - k * 1.2), pos + V(0, 3.4, 0), 44)
		end)
		run(c, 2.2, function(k, dt, t) -- 1.0-2.2: น้ำแข็งลามจากดาบขึ้นตามตัว
			face(p, "Open", "Smirk")
			local e = out(k, 2)
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(0.3, 1.3 * e, -0.5)
			aura(pos, 4.8 * e, 11 * e, t)
			if c.once("hakkaice") then FX.Ring(pos + V(0, 0.8, 0), 1.5, 22, hex("DDF4FF"), 0.6); FX.Sound("zap", 1.5, 1.1) end
			cam(pos + V(7 * sin(k * 1.8), 4.5 + e * 2, 8 * cos(k * 1.8)), pos + V(0, 3.5, 0), 52)
		end)
		run(c, 3.0, function(k) -- 2.2-3.0: อุณหภูมิลด ไอเย็นคลุมสนาม
			p.swords = 1
			p.cf = body(pos, 0, S)
			p.rh = reach(0.2, 1.5, -0.3)
			cam(pos + V(11, 9, 17), pos + V(0, 3, -8), 60)
		end)
		run(c, c.data.HitAt, function(k) -- 3.0-3.6 (Hit): น้ำแข็งคลุมทั้งสนาม บล็อกเป็นผลึก
			p.swords = 1
			p.cf = body(pos, 0, S)
			if c.once("hakkahit") then slam(color, 2.6); FX.SpeedLines(0.5, WHITE) end
			cam(pos + V(12, 11, 20), c.data.BossPosition + V(0, 4, 0), 64)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Grimoire Knights: Shouting Anti-Magic Boy
	function scenes.ArmorBreakingBlackBlade(c)
		local p, S, pos, color = begin(c)
		run(c, 0.55, function(k)
			face(p, "Open", "Roar")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh, p.lh = reach(0.3, 1.5, -0.4), reach(-0.3, 1.5, -0.4)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.4, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, -0.3, rad(-18))
			p.rh, p.lh = reach(0.2, 0.1, -1.6), reach(-0.2, 0.1, -1.6)
			if c.once("astacut") then FX.Ring(pos + V(0, 2, -2), 1, 11, hex("8E1B1B"), 0.35); FX.Sound("slash", 0.8, 1.1); FX.Shake(1.2) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.ReturnStrikeBlackBlade(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k)
			face(p, "Open", "Smirk")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(-0.6, 0.4, -1.1)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(-12))
			p.rh = reach(1.2, 0.4, -1.3)
			if c.once("astadeflect") then FX.Ring(pos + V(0, 2.5, -2), 1, 12, color, 0.35); FX.Sound("hit", 0.85, 1.1) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.GiantBlackBladeCharge(c)
		local p, S, pos, color = begin(c, 2.1)
		local aura = blaze(c, hex("1A0A0C"), hex("8E1B1B"), 0.28)
		FX.Mood(hex("8E1B1B"), -0.28, 0.5, -0.35)
		run(c, 1.0, function(k) -- 0.0-1.0: ยืนถือดาบ ตะโกน
			face(p, "Open", "Roar")
			p.swords = 1
			p.cf = body(pos, pi, S)
			p.rh = reach(1.1, 0.8, 0.3)
			cam(pos + V(3.8, 3.8, 8.0 - k * 1.2), pos + V(0, 3.6, 0), 44)
		end)
		run(c, 2.2, function(k, dt, t) -- 1.0-2.2: พลังต้านเวทสีดำพุ่งขึ้น กล้องหมุนรอบ
			local e = out(k, 2)
			p.swords = 1
			p.cf = body(pos, pi, S, 0.3 * e)
			p.rh, p.lh = reach(1.4, 0.7, -0.3), reach(-1.4, 0.7, -0.3)
			aura(pos, 5.2 * e, 12 * e, t)
			if c.once("blackform") then FX.Ring(pos + V(0, 1.5, 0), 2, 24, hex("8E1B1B"), 0.6); FX.Sound("void", 0.6, 1.4, 0.8); FX.Shake(1.8) end
			cam(pos + V(9 * sin(k * 2.4), 4.5 + e * 2, 9 * cos(k * 2.4)), pos + V(0, 3.5, 0), 54)
		end)
		run(c, 3.2, function(k) -- 2.2-3.2: ยกดาบขึ้นเหนือหัว
			p.swords = 1
			p.cf = body(pos, 0, S)
			p.rh, p.lh = reach(0.3, 1.65, -0.3), reach(-0.3, 1.65, -0.3)
			cam(pos + V(8, 6.5, 13), pos + V(0, 4, -3), 56)
		end)
		run(c, c.data.HitAt, function(k) -- 3.2-3.7 (Hit): ฟาดดาบลงพื้น คลื่นดำยักษ์พุ่งไปหาบอส
			p.swords = 1
			p.cf = body(pos, 0, S, -0.4, rad(-24))
			p.rh, p.lh = reach(0.2, 0.0, -1.8), reach(-0.2, 0.0, -1.8)
			if c.once("blackhit") then slam(hex("8E1B1B"), 3.0); FX.SpeedLines(0.55, hex("8E1B1B")) end
			cam(pos + V(11, 9, 18), c.data.BossPosition + V(0, 5, 0), 64)
		end)
		watch(c, function(k)
			p.swords = 1
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	------------------------------------------------------------------ Grimoire Knights: Wind Spirit Prodigy
	function scenes.ToweringTornado(c)
		local p, S, pos, color = begin(c)
		run(c, 0.65, function(k)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh = reach(0.8, 1.3, -0.3)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.4, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.cf = body(pos, 0, S)
			p.rh = reach(0.9 * cos(k * 6.28), 1.3, -0.6 + 0.5 * sin(k * 6.28))
			if c.once("tornado") then FX.Ring(pos + V(0, 2, -2), 1, 12, color, 0.4); FX.Sound("slash", 1.5, 0.9) end
			cam(pos + V(9, 6, 13), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.TailwindRescue(c)
		local p, S, pos, color = begin(c)
		run(c, 0.6, function(k)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.lh = reach(-0.8, 0.4, -1.2)
			cam(pos + V(4.5, 3.8, 8.5), pos + V(0, 3.3, 0), 48)
		end)
		run(c, c.data.HitAt, function(k)
			p.cf = body(pos, 0, S)
			p.lh = reach(-0.5, 0.5, -1.5)
			if c.once("sylphcast") then FX.Ring(pos + V(0, 2.5, -2), 1, 10, color, 0.35); FX.Sound("zap", 1.6, 0.9) end
			cam(pos + V(8, 5.5, 12), pos + V(0, 3, -6), 60)
		end)
		watch(c, function(k)
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end
	function scenes.GaleArrowDive(c)
		local p, S, pos, color = begin(c, 2.1)
		local aura = blaze(c, hex("7FBF8A"), hex("DFF5E1"), 0.28)
		FX.Mood(hex("A8E0B0"), -0.1, 0.32, -0.18)
		run(c, 1.0, function(k) -- 0.0-1.0: ยกมือ ภูตลมบินวนรอบ
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi, S)
			p.rh = reach(0.8, 1.1, -0.5)
			cam(pos + V(4.0, 3.8, 8.2 - k * 1.2), pos + V(0, 3.6, 0), 44)
		end)
		run(c, 2.2, function(k, dt, t) -- 1.0-2.2: ภูตลมรวมร่าง กางปีกลม กล้องหมุน
			local e = out(k, 2)
			p.cf = body(pos, pi, S, 0.4 * e)
			p.rh, p.lh = reach(1.5, 0.8, -0.2), reach(-1.5, 0.8, -0.2)
			aura(pos, 4.8 * e, 11 * e, t)
			if c.once("galedive") then FX.Ring(pos + V(0, 2, 0), 1.5, 22, hex("DFF5E1"), 0.6); FX.Sound("slash", 1.35, 1.1) end
			cam(pos + V(8 * sin(k * 2.2), 4.5 + e * 2, 8 * cos(k * 2.2)), pos + V(0, 3.6, 0), 54)
		end)
		run(c, 3.0, function(k) -- 2.2-3.0: ขึ้นธนูลม เล็งไปทางบอส
			p.cf = body(pos, 0, S)
			p.lh = reach(-0.4, 0.4, -1.6)
			p.rh = reach(0.8, 0.45, -0.4)
			cam(pos + V(7, 5.5, 12), c.data.BossPosition + V(0, 4, 0), 56)
		end)
		run(c, c.data.HitAt, function(k) -- 3.0-3.5 (Hit): ปล่อยลูกธนูลม กล้องตามลูกธนู
			p.cf = body(pos, 0, S, 0, rad(-14))
			p.lh = reach(-0.4, 0.4, -1.6)
			p.rh = reach(1.2, 0.45, 0.2)
			if c.once("yunohit") then slam(color, 2.5); FX.SpeedLines(0.5, hex("DFF5E1")) end
			cam(pos + V(10, 8, 16), c.data.BossPosition + V(0, 5, 0), 62)
		end)
		watch(c, function(k)
			p.cf = body(pos, 0, S)
			street(c, k)
		end)
	end

	return scenes
end