--!strict
-- Wall Scouts. The Spinning Blade Captain: CableHookLaunch, SpinningSlash and SpinningSlashBarrage.
-- Steel cable from the hip, white gas from the back, and always straight down the line of the wire.
-- Everything is painted, never lit: SmoothPlastic, ink edges, silver and white.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs
local hex = Color3.fromHex
local WHITE, INK = Color3.new(1, 1, 1), hex("141518")
local STEEL, DARK, SILVER, GAS, DUST = hex("7C868F"), hex("454D56"), hex("C5CBD1"), hex("F4F6F8"), hex("CFCBD0")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

local SIZE = 2.1 -- how big he is while the lens is close
local CHEST = V(BOSS.X, FLOOR + 8.5, BOSS.Z + 4)
local SHOULDER = { V(BOSS.X + 6.4, FLOOR + 12, BOSS.Z + 0.6), V(BOSS.X - 6.4, FLOOR + 12, BOSS.Z + 0.6) } -- his right hand, his left hand
local LEFT, RIGHT = -43.6, 64.6 -- where the house fronts stand

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, prop = kit.run, kit.keep, kit.body, kit.prop
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, foot, every = kit.begin, kit.watch, kit.cam, kit.face, kit.foot, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function cel(q: any): any
		q.Material = Enum.Material.SmoothPlastic
		return q
	end
	local function toLens(at: Vector3): CFrame -- lies flat against the picture, normal along Y
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return CFrame.lookAt(at, at + (d.Magnitude > 0.05 and d or V(0, 0, 1))) * A(-pi / 2, 0, 0)
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		cel(FX.Ring(cf, r0 * 1.05, r1 * 1.05, INK, t * 1.1))
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
	end
	local function spark(at: Vector3, size: number)
		for i, color in { INK, WHITE } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * 0.12, 0), V(0.1, 1, 0.1) * size * (1.45 - 0.3 * i), color, 0))
			FX.Fade(q, 0.3, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.2, 0) }, "Quint")
		end
	end
	-- the hook bites
	local function clink(at: Vector3, size: number)
		spark(at, size)
		FX.Burst(at, "spark", 9, WHITE, SILVER, 22, 0.8, 0.35)
		FX.Sound("steel", 1.7, 1.1); FX.Sound("tick", 1.5, 1)
	end
	-- one crescent: white edge, silver body, ink rim; it thins out instead of glowing away
	local function swipe(cf: CFrame, r: number, t: number, way: number?)
		for i, l in { { 0.95, WHITE, 0.7 }, { 1, SILVER, 0.85 }, { 1.08, INK, 1 } } do
			local z = r * (l[1] :: number)
			local function at(turn: number): CFrame
				return cf * A(0, turn * (way or 1), 0) * CFrame.new(0, -0.1 * (i - 1), -0.57 * z)
			end
			local q = cel(FX.Mesh("FX_Slash", at(-1), V(z, 2, z), l[2] :: Color3, 0))
			FX.Fade(q, t * (l[3] :: number), { CFrame = at(0.5) * FX.FLIP, Size = q.Size * V(1.12, 0.4, 0.1), Transparency = 0.1 }, "Quart")
		end
	end
	-- one straight cut across the picture, pointed at both ends
	local function slit(at: Vector3, roll: number, len: number, wide: number, t: number)
		for i, color in { INK, WHITE } do
			local q = cel(FX.Box(toLens(at) * A(0, roll, 0) * CFrame.new(0, i * 0.25, 0), V(len, 0.12, wide * (i == 1 and 1.9 or 1)), color, 0))
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			FX.Fade(q, t * (i == 1 and 1.15 or 1), { Size = V(len * 1.25, 0.08, 0.05) }, "Quart", "In")
		end
	end
	local function streak(at: Vector3, dir: Vector3, len: number)
		local q = cel(FX.Box(CFrame.lookAt(at, at + dir), V(0.1, 0.1, len), WHITE, 0))
		FX.Fade(q, 0.2, { Size = V(0.02, 0.02, len * 1.5), CFrame = q.CFrame * CFrame.new(0, 0, len), Transparency = 0.2 }, "Quad")
	end
	-- a comic-book star, flat against the picture
	local function starburst(at: Vector3, r: number, t: number)
		for i, l in { { 1, INK }, { 0.8, SILVER }, { 0.55, WHITE } } do
			for j = 1, 8 do
				local len = r * (l[1] :: number) * (j % 2 == 0 and 1.3 or 2) * rng:NextNumber(0.85, 1.1)
				local q = cel(FX.Box(toLens(at) * A(0, j / 8 * pi + 0.2, 0) * CFrame.new(0, i * 0.3 - 1.5, 0), V(len * 0.5, 0.1, r * 0.3 * (l[1] :: number)), l[2] :: Color3, 0))
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
				FX.Fade(q, t, { Size = V(len, 0.08, 0.04) }, "Quart")
			end
		end
	end

	------------------------------------------------------------------ the gear
	-- dark steel cable with a lit strand and a barbed anchor; width 0 puts it away
	local function cables(c: any, n: number): { (Vector3, Vector3, number) -> () }
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = "CaptainCables", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = 1, INK, Enum.HighlightDepthMode.Occluded, m
		local list = {}
		for i = 1, n do
			local set = {
				cel(FX.Box(AWAY, V(0.1, 0.1, 0.1), DARK, 0)), cel(FX.Box(AWAY, V(0.1, 0.1, 0.1), WHITE, 0)),
				cel(FX.Box(AWAY, V(0.42, 0.42, 1.8), STEEL, 0)), cel(FX.Box(AWAY, V(1.7, 0.26, 0.45), STEEL, 0)), cel(FX.Box(AWAY, V(0.26, 1.7, 0.45), STEEL, 0)),
			}
			for _, q in set do q.Parent = m end
			list[i] = function(a: Vector3, b: Vector3, w: number)
				local len = (b - a).Magnitude
				if w <= 0.01 or len < 0.2 then
					for _, q in set do q.CFrame = AWAY end
					return
				end
				local cf = CFrame.lookAt(a, b)
				set[1].Size, set[1].CFrame = V(w, w, len), cf * CFrame.new(0, 0, -len / 2)
				set[2].Size, set[2].CFrame = V(w * 0.55, w * 0.55, len), cf * CFrame.new(0, w * 0.5, -len / 2)
				set[3].CFrame = cf * CFrame.new(0, 0, -len)
				set[4].CFrame, set[5].CFrame = cf * CFrame.new(0, 0, 0.3 - len), cf * CFrame.new(0, 0, 0.3 - len)
			end
		end
		return list
	end
	local function hip(p: any, side: number): Vector3
		return p.cf * (V(side * 0.95, -0.55, -0.1) * p.scale)
	end
	-- pressurised gas: soft jets at the belt, and round white clouds that stay behind along the way
	local function gear(c: any): any
		local p = c.pose
		for _, a in c.crew do -- the soft swing ribbons read as glass next to painted steel
			if a.motion and a.motion.ribbons then
				for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
			end
		end
		local hub = keep(c, FX.Ball(c.pos, 0.1, WHITE, 1, Enum.Material.SmoothPlastic))
		local nozzles = {}
		for i = 1, 2 do
			local a = Instance.new("Attachment")
			a.Parent = hub
			local e = Instance.new("ParticleEmitter")
			e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(WHITE, SILVER)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.35, 1.8), NumberSequenceKeypoint.new(1, 3) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) })
			e.Lifetime, e.Speed, e.Drag, e.SpreadAngle = NumberRange.new(0.25, 0.5), NumberRange.new(20, 30), 4, Vector2.new(8, 8)
			e.Rotation, e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-90, 90), 0.2, 0
			e.Rate, e.Enabled, e.Parent = 90, false, a
			nozzles[i] = { a = a, e = e, x = i == 1 and 1 or -1 }
		end
		local clouds: { any } = {}
		for i = 1, 46 do clouds[i] = { p = keep(c, cel(FX.Ball(V(0, -120, 0), 1, i % 3 == 0 and SILVER or GAS, 0))), born = -9, at = Vector3.zero, v = Vector3.zero, s = 1 } end
		local nxt, last = 1, nil :: Vector3?
		local g = {}
		-- dir = which way the gas blows, nil = valves shut
		function g.jet(dir: Vector3?, pop: number?)
			hub.CFrame = CFrame.new(p.cf.Position)
			for _, n in nozzles do
				n.e.Enabled = dir ~= nil and pop == nil
				if dir then
					local at = p.cf * (V(n.x, -0.6, 0.75) * p.scale)
					n.a.WorldCFrame = CFrame.lookAt(at, at + dir + V(0, 0, 0.001)) * A(-pi / 2, 0, 0)
					if pop then n.e:Emit(pop) end
				end
			end
		end
		function g.cloud(at: Vector3, v: Vector3, s: number, t: number)
			local q = clouds[nxt]
			nxt = nxt % #clouds + 1
			q.at, q.v, q.s, q.born = at, v, s, t
		end
		-- one cloud for every few studs of flight
		function g.trail(at: Vector3, t: number, gap: number, s: number)
			local from = last or at
			local d = at - from
			local n = math.min(10, math.floor(d.Magnitude / gap))
			for i = 1, n do
				g.cloud(from + d.Unit * gap * i + V(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5)), V(0, 1.5, 0) - d.Unit * 4, s * rng:NextNumber(0.7, 1.25), t)
			end
			if n > 0 or not last then last = at end
		end
		function g.cut() last = nil end
		function g.burst(at: Vector3, t: number, n: number, s: number, dir: Vector3?)
			for i = 1, n do
				local a = i / n * pi * 2
				g.cloud(at, V(cos(a) * 11, rng:NextNumber(1, 5), sin(a) * 11) + (dir or Vector3.zero), s * rng:NextNumber(0.7, 1.3), t)
			end
		end
		function g.step(t: number)
			for _, q in clouds do
				local x = (t - q.born) / 0.5
				if x < 0 or x >= 1 then q.p.CFrame = AWAY continue end
				local d = math.max(0.05, 0.62 * q.s * (0.35 + 0.65 * out(x * 3)) * (1 - inn(x, 2)))
				local lens = CameraRig.Override
				if lens then d = math.max(0.05, d * smooth(seg((q.at - lens.Position).Magnitude, 5, 12))) end
				q.p.Size, q.p.CFrame = V(d, d, d), CFrame.new(q.at + q.v * 0.5 * out(x, 2))
			end
		end
		return g
	end
	-- the pair of ribbons both blades drag around, in the XZ plane of cf
	local function saw(c: any): (CFrame, number, number, number) -> ()
		local list = {}
		for i, l in { { 1.08, INK, 0.1 }, { 1, STEEL, 0.3 }, { 0.93, SILVER, 0.14 }, { 0.8, WHITE, 0 } } do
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
	-- three saws on one axle: small at the head, wide at the feet
	local function drill(c: any): (CFrame, number, number, number) -> ()
		local set = { saw(c), saw(c), saw(c) }
		return function(cf: CFrame, S: number, t: number, power: number)
			for i, draw in set do
				draw(cf * CFrame.new(0, S * (1.9 - i * 0.95), 0), S * (0.75 + 0.62 * i), t * (30 - i * 3) + i * 1.1, power)
			end
		end
	end

	------------------------------------------------------------------ the body
	-- both fists at once. turn: 0 = blades ahead, 90 = out to the side, 180 = reversed along the arm; dip lowers the tips
	local function grip(side: number, x: number, y: number, z: number, turn: number, dip: number?): CFrame
		return CFrame.new(side * x, y, z) * A(0, 0, rad(-side * (dip or 0))) * A(0, rad(-side * turn), 0)
	end
	local function arms(p: any, x: number, y: number, z: number, turn: number, dip: number?)
		p.rh, p.lh = grip(1, x, y, z, turn, dip), grip(-1, x, y, z, turn, dip)
	end
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	local function legsBack(p: any, t: number)
		p.rf, p.lf = foot(0.34, -1.68, 0.22 + 0.12 * sin(t * 31), -38), foot(-0.34, -1.5, 0.42 - 0.12 * sin(t * 31), -52)
	end
	local function tuck(p: any)
		p.rf, p.lf = foot(0.36, -0.95, -0.7, 38), foot(-0.36, -1.1, -0.45, 20)
	end
	-- along a line: lie 0 = upright, 1 = flat out, head first; roll = the corkscrew
	local function along(at: Vector3, dir: Vector3, lie: number, roll: number): CFrame
		return CFrame.lookAt(at, at + dir) * A(-pi / 2 * lie, 0, 0) * A(0, roll, 0)
	end

	------------------------------------------------------------------ the street
	local function ground(x: number, z: number): number
		local top = FLOOR
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				local half = b.ExtentsSize / 2
				if abs(b.Position.X - x) < half.X + 0.6 and abs(b.Position.Z - z) < half.Z + 0.6 then
					top = math.max(top, b.Position.Y + half.Y)
				end
			end
		end
		return top
	end
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then c.pos = V(x, ground(x, z), z) end
		return c.pos
	end
	-- what is parked on the stage steps out of the picture for the close shots
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(parked, b)
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, d) end
				end
			end
		end
		local function set(on: boolean)
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked) end
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- a lens on a spring: it whips round after him instead of being nailed to him
	local function chaser(): (Vector3, Vector3, number, number, number, number) -> (Vector3, Vector3)
		local eye, look = nil :: Vector3?, nil :: Vector3?
		return function(e: Vector3, l: Vector3, fov: number, roll: number, dt: number, stiff: number): (Vector3, Vector3)
			e = V(clamp(e.X, -36, 36), math.max(FLOOR + 1.4, e.Y), clamp(e.Z, -39, 49))
			local f = 1 - math.exp(-dt * stiff)
			local e1, l1 = eye and eye:Lerp(e, f) or e, look and look:Lerp(l, math.min(1, f * 1.5)) or l
			eye, look = e1, l1
			cam(e1, l1, fov, roll)
			return e1, l1
		end
	end
	local function rush(at: Vector3, dir: Vector3, t: number, dt: number)
		if every(t, dt, 34) then
			streak(at + V(rng:NextNumber(-5, 5), rng:NextNumber(-3, 4), rng:NextNumber(-3, 3)), dir, rng:NextNumber(3, 8))
		end
	end

	------------------------------------------------------------------ Q: down the wire like a drill
	function scenes.CableHookLaunch(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, SIZE)
		pos = stand(c, 20, 4, 30)
		local hit = c.data.HitAt
		local side = pos.X > 0 and -1 or 1
		local mid = V(0, OrbHero.STAND * S, 0)
		local g, wire, bore = gear(c), cables(c, 2), drill(c)
		local clear = clearing(c)
		clear(true)
		local hooks = { CHEST + V(1.7, 0.8, -1), CHEST + V(-1.7, 0.8, -1) }
		local coil = pos + mid + V(0, -0.36 * S, 0.8)
		local finish = CHEST + V(0, 0, 3.4)
		local dir = (finish - coil).Unit
		local FIRE, BITE, GO = 0.36, 0.52, 0.68
		p.swords = 2

		-- 1. sinks into a crouch, eyes on the far end of the street
		run(c, FIRE, function(k, _, t)
			local e = out(k * 1.3)
			local lean = rad(-20 * e)
			face(p, "Open", "Smirk")
			p.cf = body(pos + V(0, 0, 0.8 * e), 0.12 * side, S, -0.36 * S * e, lean)
			p.squash = V(1 + 0.07 * e, 1 - 0.1 * e, 1 + 0.07 * e)
			plant(p, 0.62, 0.42 * e, 0.36 * e, lean)
			arms(p, 1.36, -0.25, -0.35 + 0.5 * e, 60 + 90 * e, 10)
			if k > 0.35 and c.once("in") then FX.Sound("draw", 1.6, 1); spark(p.cf * (V(-side * 1.3, -0.1, -1.1) * S), 1.6) end
			g.step(t)
			cam(pos + V(side * (4.6 - 0.8 * k), 1.5, -9.2 + 1.2 * k), pos + mid + V(0, -0.3, 0), 48 - 5 * k, side * -6)
		end)

		-- 2. both hooks away, taut; the valves open; flat out down the line of the cables
		local chase = chaser()
		local eyeB, lookB = V(side * 15, FLOOR + 10.5, BOSS.Z + 21), CHEST + V(0, 0.6, 2)
		run(c, hit, function(_, dt, t)
			local shot = out(seg(t, FIRE, BITE), 1.6)
			local u = inn(seg(t, GO, hit), 1.5)
			local at = coil:Lerp(finish, u)
			face(p, "Open", u > 0 and "Open" or "Smirk")
			if u <= 0 then
				local kick = sin(seg(t, FIRE, BITE) * pi)
				p.cf = body(pos + V(0, 0, 0.8 + 0.5 * kick), 0, S, -0.36 * S, rad(-20 + 9 * kick - 14 * seg(t, BITE, GO)))
				plant(p, 0.62, 0.42, 0.36, rad(-20))
				arms(p, 1.3, -0.1, 0.3, 160, 4)
			else
				p.squash = V(0.94, 1.12, 0.94)
				p.cf = along(at, dir, smooth(seg(t, GO - 0.02, GO + 0.1)), (t - GO) * 34)
				legsBack(p, t); arms(p, 1.28, 0.15, -0.1, 88)
			end
			for i = 1, 2 do
				local a = hip(p, i == 1 and 1 or -1)
				if u > 0 then a = at + V(i == 1 and 0.8 or -0.8, 0, 0) * (1 - u) end
				wire[i](a, a:Lerp(hooks[i], shot), 0.36 + 0.16 * sin(seg(t, BITE, GO) * pi))
			end
			if c.once("fire") then
				FX.Sound("slash", 1.8, 1); FX.Sound("wind", 1.6, 0.9, 0.4); FX.Shake(0.6); g.burst(hip(p, 1), t, 5, 1.6); g.burst(hip(p, -1), t, 5, 1.6)
			end
			if t >= BITE and c.once("bite") then clink(hooks[1], 2.6); clink(hooks[2], 2.6); FX.Shake(0.7) end
			if u > 0 then
				if c.once("go") then
					FX.Sound("lunge", 1, 1.4); FX.Sound("jump", 0.8, 1.1); FX.Shake(1.1); FX.SpeedLines(hit - t, WHITE)
					g.burst(coil, t, 12, 3.6, V(0, 0, 10)); hoop(CFrame.new(coil) * A(pi / 2, 0, 0), 1.5, 9, SILVER, 0.35)
				end
				bore(p.cf, S, t, smooth(seg(t, GO, GO + 0.16)))
				g.jet(-dir); g.trail(at - dir * 3, t, 1.7, 2.3); rush(at, dir, t, dt)
			end
			g.step(t)
			local z = smooth(seg(t, hit - 0.27, hit))
			local eye, look = (at + V(side * 7.5, 2.6, 11)):Lerp(eyeB, z), (at + dir * 9):Lerp(lookB, z)
			chase(eye, look, lerp(56, 68, seg(t, GO, GO + 0.3)) - 8 * z, side * lerp(-6, 5, z), dt, 16)
		end)

		-- 3. straight into the chest; he kicks off and is back on his mark
		CameraRig.Hit(1.2); FX.ImpactFrame(SILVER, 0.5); FX.Shake(1.25)
		FX.Sound("cleave", 1, 1.5); FX.Sound("slash", 0.7, 1.4); FX.Sound("steel", 0.9, 1.2)
		g.jet(); g.cut()
		starburst(CHEST + V(0, 0.4, 2.5), 11, 0.34)
		swipe(toLens(CHEST + V(0, 0, 4)) * A(rad(12), 0.7, 0), 8, 0.36); swipe(toLens(CHEST + V(0, 0, 4)) * A(rad(-10), 3.6, 0), 8, 0.32, -1)
		FX.Burst(CHEST + V(0, 0, 2), "spark", 14, WHITE, SILVER, 48, 1.2, 0.4)
		hoop(V(CHEST.X, FLOOR + 0.3, CHEST.Z + 3), 2, 14, SILVER, 0.4); FX.Puffs(V(CHEST.X, FLOOR + 0.5, CHEST.Z + 3), 8, 9, 1.4, DUST, 0.5, 1.6)
		local base = home + V(0, OrbHero.STAND * small, 0)
		watch(c, function(k, t)
			local e = smooth(k * 1.25)
			p.scale, p.squash = lerp(S, small, e), Vector3.one
			face(p, "Open", "Smirk")
			for i = 1, 2 do wire[i](finish, hooks[i], 0) end
			p.cf = CFrame.new(finish:Lerp(base, e) + V(0, sin(e * pi) * 6, 0)) * A(pi * 2 * smooth(seg(e, 0, 0.8)), 0, 0)
			bore(p.cf, p.scale, t, 1 - seg(k, 0.02, 0.2))
			if e < 0.8 then tuck(p) else plant(p, 0.5, 0, 0, 0) end
			arms(p, 1.3, -0.1, -0.1, lerp(90, 150, e), 10)
			if k > 0.12 and c.once("slit") then slit(CHEST + V(0, 0, 5), 0.6, 22, 0.9, 0.3); FX.Sound("slash", 1.3, 1) end
			if k > 0.35 and c.once("clear") then clear(false) end
			g.step(t)
			settle(seg(k, 0.22, 1), eyeB, lookB, 60, side * 5)
		end)
	end

	------------------------------------------------------------------ E: wall, wall, boss
	-- the point on the line from a to an anchor where x is reached: he never leaves the wire
	local function reachX(a: Vector3, hook: Vector3, x: number): Vector3
		return a:Lerp(hook, (x - a.X) / (hook.X - a.X))
	end
	function scenes.SpinningSlash(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, SIZE)
		pos = stand(c, 14, 10, 28)
		local hit = c.data.HitAt
		local g, wire, bore, disc = gear(c), cables(c, 4), drill(c), saw(c)
		local clear = clearing(c)
		clear(true)
		local start = pos + V(0, (OrbHero.STAND - 0.3) * S, 0)
		local hookL = V(LEFT, FLOOR + 24, pos.Z - 14)
		local w1 = reachX(start, hookL, -23)
		local hookR = V(RIGHT, FLOOR + 26, w1.Z - 24)
		local w2 = reachX(w1, hookR, 21)
		local finish = CHEST + V(1.5, 0.5, 4)
		local hooks = { CHEST + V(2.6, 1.4, -1), CHEST + V(-2.6, 1.4, -1) }
		local GO1, IN1, GO2, IN2, GO3 = 0.24, 0.6, 0.7, 1.06, 1.22
		local legs = { { start, w1, GO1, IN1 }, { w1, w2, GO2, IN2 }, { w2, finish, GO3, hit } } :: { any }
		local chase = chaser()
		local eyeB, lookB = V(-13, FLOOR + 12, BOSS.Z + 22), CHEST + V(0, 0.4, 2)
		p.swords = 2
		run(c, hit, function(_, dt, t)
			local at, dir, pull, n = start, (w1 - start).Unit, 0, 1
			for i, l in legs do
				if t >= l[3] then
					local u = seg(t, l[3], l[4])
					n, pull = i, u < 1 and sin(math.min(u * 1.4, 1) * pi / 2) or 0
					at, dir = l[1]:Lerp(l[2], i == 3 and inn(u, 1.5) or smooth(u) * 0.45 + u * 0.55), (l[2] - l[1]).Unit
				end
			end
			local gap = n < 3 and seg(t, legs[n][4], legs[n + 1][3]) or 0 -- hanging in the air between two wires
			if n < 3 and gap > 0 then
				dir = dir:Lerp((legs[n + 1][2] - legs[n + 1][1]).Unit, smooth(gap)) + V(0, 0, -0.01)
				at += V(0, sin(gap * pi) * 0.7, 0)
			end
			face(p, "Open", n == 3 and "Open" or "Smirk")
			if t < GO1 then
				local e = out(t / 0.16)
				p.cf = body(pos, lerp(0, 0.75, e), S, -0.3 * S * e, rad(-16 * e))
				plant(p, 0.62, 0.35, 0.3 * e, rad(-16 * e)); arms(p, 1.3, -0.05, 0.1, 60 + 100 * e, 6)
			else
				local spin = n == 3 and (t - GO3) * 36 or n < 3 and gap > 0 and gap * pi * 2 or (n == 1 and -1 or 1) * 0.5 * sin(pull * pi)
				p.squash = V(1 - 0.06 * pull, 1 + 0.12 * pull, 1 - 0.06 * pull)
				p.cf = along(at, dir, lerp(0.45, n == 3 and 1 or 0.78, pull), spin)
				if gap > 0 then tuck(p) else legsBack(p, t) end
				if n == 3 then arms(p, 1.28, 0.15, -0.1, 88) else arms(p, 1.22, 0.1, 0.35, 150, 6) end
			end
			-- cables: left house, right house, then the pair into the boss
			local w = 0.4
			wire[1](hip(p, 1), hip(p, 1):Lerp(hookL, out(seg(t, 0.08, 0.2), 1.6)), t < IN1 and w or w * (1 - seg(t, IN1, IN1 + 0.08)))
			wire[2](hip(p, -1), hip(p, -1):Lerp(hookR, out(seg(t, IN1 - 0.04, IN1 + 0.08), 1.6)), t < IN2 and w or w * (1 - seg(t, IN2, IN2 + 0.08)))
			for i = 1, 2 do
				local a = hip(p, n == 3 and 0 or i == 1 and 1 or -1)
				wire[2 + i](a, a:Lerp(hooks[i], out(seg(t, IN2, IN2 + 0.12), 1.6)), w)
			end
			for i, b in { { 0.2, hookL }, { IN1 + 0.08, hookR } } do
				if t >= (b[1] :: number) and c.once("bite" .. i) then clink(b[2] :: Vector3, 3.4); FX.Shake(0.5) end
			end
			if t >= IN2 + 0.12 and c.once("bite3") then clink(hooks[1], 2.8); clink(hooks[2], 2.8); FX.Shake(0.8) end
			for i, l in legs do
				if t >= l[3] and c.once("go" .. i) then
					FX.Sound("lunge", 0.9 + i * 0.1, 1.2); FX.Sound("wind", 1.4 + i * 0.1, 1, 0.5); FX.Shake(0.9)
					FX.SpeedLines(0.22, WHITE); g.burst(at, t, 9, 3, -dir * 12); g.cut()
					hoop(CFrame.lookAt(at, at + dir) * A(pi / 2, 0, 0), 1.2, 7, SILVER, 0.3)
					swipe(toLens(at) * A(0, i * 2, 0), 6.5, 0.28, i == 2 and -1 or 1)
				end
			end
			if pull > 0 then g.jet(-dir); g.trail(at - dir * 2.6, t, 1.8, 2.2); rush(at, dir, t, dt) else g.jet() end
			bore(p.cf, S, t, n == 3 and smooth(seg(t, GO3, GO3 + 0.12)) or 0)
			g.step(t)
			local z = smooth(seg(t, hit - 0.24, hit))
			local open = smooth(seg(t, 0.05, 0.4))
			local eye = (at + V(-at.X * 0.42, lerp(1.6, -1.5, open), lerp(9, 14, open))):Lerp(eyeB, z)
			chase(eye, (at + dir * 4 * open + V(0, 0.6, 0)):Lerp(lookB, z), lerp(54, 66, open) - 6 * z, (n == 1 and 7 or n == 2 and -8 or 4) * open, dt, 13)
		end)

		-- cross cut on the boss, and the spin goes on
		CameraRig.Hit(1.3); FX.ImpactFrame(SILVER, 0.5); FX.Shake(1.25)
		FX.Sound("cleave", 0.9, 1.6); FX.Sound("slash", 0.8, 1.4); FX.Sound("steel", 0.8, 1.2)
		g.jet(); g.cut()
		local front = CHEST + V(0, 0, 4.5)
		starburst(CHEST + V(0, 0.4, 2), 10, 0.32)
		slit(front, 0.72, 27, 1.5, 0.4); slit(front, -0.72, 27, 1.5, 0.44)
		swipe(toLens(front) * A(0, 0.8, 0), 9, 0.38); swipe(toLens(front) * A(0, 0.8 + pi, 0), 9, 0.38)
		FX.Burst(front, "spark", 14, WHITE, SILVER, 50, 1.2, 0.4)
		hoop(V(CHEST.X, FLOOR + 0.3, CHEST.Z + 3), 2, 15, SILVER, 0.42); FX.Puffs(V(CHEST.X, FLOOR + 0.5, CHEST.Z + 3), 8, 9, 1.4, DUST, 0.5, 1.6)
		local base = home + V(0, OrbHero.STAND * small, 0)
		watch(c, function(k, t)
			local e = smooth(k * 1.3)
			p.scale, p.squash = lerp(S, small, e), Vector3.one
			face(p, "Open", "Smirk")
			for i = 1, 4 do wire[i](finish, finish, 0) end
			local at = finish:Lerp(base, e) + V(0, sin(e * pi) * 5, 0)
			local flat = CFrame.new(at) * A(rad(14 * (1 - e)), 0, rad(-10 * sin(e * pi)))
			p.cf = flat * A(0, (t - hit) * 26, 0)
			bore(p.cf, S, t, 1 - seg(k, 0, 0.12))
			disc(flat, p.scale * 3.3, t * 21, smooth(seg(k, 0.02, 0.18)))
			tuck(p); arms(p, 1.28, 0.05, -0.1, 88)
			if e < 0.97 then g.trail(at, t, 3, 1.8) end
			if every(t, 1 / 60, 9) then FX.Sound("slash", 1.5, 0.5) end
			if k > 0.35 and c.once("clear") then clear(false) end
			g.step(t)
			settle(seg(k, 0.22, 1), eyeB, lookB, 60, 4)
		end)
	end

	------------------------------------------------------------------ R: the razor storm
	function scenes.SpinningSlashBarrage(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, SIZE)
		pos = stand(c, 12, 12, 24)
		local hit = c.data.HitAt
		local flip = pos.X > 0 and -1 or 1
		local mid = V(0, OrbHero.STAND * S, 0)
		local g, wire, bore, disc = gear(c), cables(c, 4), drill(c), saw(c)
		local clear = clearing(c)
		clear(true)
		p.swords = 2
		FX.Mood(hex("9FB0BC"), -0.16, 0.3, -0.35)

		-- 1. ice-cold: the eyes open, both blades turn over in his fists
		local GAZE = 0.9
		run(c, GAZE, function(k, _, t)
			local turn = smooth(seg(t, 0.32, 0.64))
			face(p, t < 0.2 and "Shut" or "Open", "Smirk")
			local lean = rad(-7 * smooth(k))
			p.cf = body(pos, 0.1 * flip, S, -0.06 * S * turn, lean)
			p.squash = Vector3.one
			plant(p, 0.5 + 0.1 * turn, 0.12 * turn, 0.06 * turn, lean)
			arms(p, lerp(1.2, 1.02, turn), lerp(-0.75, -0.5, turn) + 0.14 * sin(turn * pi), lerp(-0.6, -1, turn), lerp(35, 155 + 360, turn), lerp(0, 18, turn))
			if t > 0.2 and c.once("eyes") then FX.Sound("tick", 1.2, 1.2) end
			if turn > 0 and c.once("flip") then FX.Sound("swing", 1.6, 1.1); FX.Sound("draw", 1.5, 1) end
			if t > 0.62 and c.once("glint") then
				spark(c.rig:HandWorld() * V(0, 0.2, -S * 0.8), 2.2); spark(c.rig:HandWorld(true) * V(0, 0.2, -S * 0.8), 2.2); FX.Sound("steel", 1.8, 1.1)
			end
			g.step(t)
			cam(pos + V(flip * lerp(3.2, 0.8, smooth(k)), mid.Y + lerp(-1, 0.1, k), lerp(-10.4, -8.6, out(k, 2))), pos + mid + V(0, 0.25, 0), lerp(46, 41, k), flip * lerp(-7, 2, k))
		end)

		-- 2. left house, right house, up and over
		local start = pos + mid
		local GO1, IN1, GO2, IN2, TOP = 1.06, 1.46, 1.56, 1.96, 2.35
		local hookL = V(LEFT, FLOOR + 27, pos.Z - 16)
		local w1 = reachX(start, hookL, -23)
		local hookR = V(RIGHT, FLOOR + 32, w1.Z - 14)
		local w2 = reachX(w1, hookR, 18)
		local peak = V(flip * 2, FLOOR + 31, 8)
		local chase = chaser()
		local eye0, look0 = Vector3.zero, Vector3.zero
		run(c, TOP, function(_, dt, t)
			local at, dir, pull = start, (w1 - start).Unit, 0
			local vault = seg(t, IN2, TOP)
			if t < IN1 + 0.1 then
				local u = seg(t, GO1, IN1)
				at, pull = start:Lerp(w1, smooth(u) * 0.4 + u * 0.6), u > 0 and u < 1 and 1 or 0
				dir = dir:Lerp((w2 - w1).Unit, smooth(seg(t, IN1, GO2))) + V(0, 0, -0.01)
			elseif t < IN2 then
				local u = seg(t, GO2, IN2)
				at, dir, pull = w1:Lerp(w2, smooth(u) * 0.4 + u * 0.6), (w2 - w1).Unit, 1
			else
				local over = V(w2.X + 5, peak.Y - 1, w2.Z)
				local e = out(vault, 1.8)
				at, dir = w2:Lerp(over, e):Lerp(over:Lerp(peak, e), e), V(-0.2 * vault, 1 - 0.9 * vault, -0.4 - vault)
			end
			face(p, "Open", "Smirk")
			if t < GO1 then
				local e = out(seg(t, GAZE, GAZE + 0.1))
				p.cf = body(pos, 0.8 * e, S, -0.32 * S * e, rad(-20 * e))
				plant(p, 0.62, 0.4, 0.32 * e, rad(-20 * e)); arms(p, 1.25, -0.1, 0.3, 155, 6)
			elseif vault > 0 then
				p.cf = CFrame.lookAt(at, at + V(-0.05, 0, -1)) * A(-pi * 2 * smooth(vault) - 0.3, 0, 0) -- one somersault
				tuck(p); arms(p, 1.3, 0.1, 0.1, 110, 6)
			else
				local spin = (t < IN1 and -1 or 1) * 0.35 + (t >= IN1 and t < GO2 and seg(t, IN1, GO2) * pi * 2 or 0)
				p.squash = V(1 - 0.06 * pull, 1 + 0.12 * pull, 1 - 0.06 * pull)
				p.cf = along(at, dir, 0.45 + 0.33 * pull, spin)
				legsBack(p, t); arms(p, 1.22, 0.1, 0.35, 150, 6)
			end
			local w = 0.44
			wire[1](hip(p, 1), hip(p, 1):Lerp(hookL, out(seg(t, 0.92, 1.03), 1.6)), t < IN1 and w or w * (1 - seg(t, IN1, IN1 + 0.08)))
			wire[2](hip(p, -1), hip(p, -1):Lerp(hookR, out(seg(t, IN1 - 0.05, IN1 + 0.07), 1.6)), t < IN2 and w or w * (1 - seg(t, IN2, IN2 + 0.1)))
			if t >= 1.03 and c.once("bite1") then clink(hookL, 3.6); FX.Shake(0.6) end
			if t >= IN1 + 0.07 and c.once("bite2") then clink(hookR, 4); FX.Shake(0.6) end
			for i, T in { GO1, GO2, IN2 } do
				if t >= T and c.once("go" .. i) then
					FX.Sound("lunge", 0.8 + i * 0.12, 1.3); FX.Sound(i == 1 and "jump" or "wind", i == 1 and 0.8 or 1.5, 1.2); FX.Shake(1)
					FX.SpeedLines(0.3, WHITE); g.burst(at, t, 12, 3.8, -dir.Unit * 12); g.cut()
					hoop(i == 1 and pos + V(0, 0.3, 0) or CFrame.lookAt(at, at + dir) * A(pi / 2, 0, 0), 1.5, 9, SILVER, 0.4)
				end
			end
			if pull > 0 or (vault > 0 and vault < 0.7) then
				g.jet(-dir.Unit); g.trail(at - dir.Unit * 3, t, 1.8, 2.7); rush(at, dir, t, dt)
			else
				g.jet()
			end
			g.step(t)
			-- behind his shoulder, looking where the wire goes
			local d = dir.Unit
			local back = vault > 0 and V(flip * 5, lerp(-5, 2, vault), 13) or V(-d.X * 9, 0.6, 9.5)
			eye0, look0 = chase(at + back, at + d * lerp(6, 1, vault), lerp(60, 68, pull), t < IN1 and 9 or lerp(-11, 0, vault), dt, 11)
		end)
		g.jet(); g.cut()

		-- 3. he hangs; two hooks drop onto the shoulders; and for a breath nothing moves at all
		local SHOOT, BITE, STILL = 2.72, 2.9, 3.27
		local DIVE = 3.45
		local finish = CHEST + V(0, 2.5, 5)
		local dir = (finish - peak).Unit
		local eyeA, lookA = peak + V(flip * 15, 5, 13), peak:Lerp(CHEST, 0.52) + V(flip * 3, 2, 0)
		local eye1, look1 = peak + V(flip * 13.5, 4.6, 11), lookA
		run(c, DIVE, function(_, dt, t)
			local live = math.min(t, STILL)
			local float = V(0, 0.8 * sin(seg(live, TOP, STILL) * pi), 0)
			local wind = smooth(seg(live, BITE, STILL))
			face(p, "Open", "Smirk")
			p.squash = Vector3.one
			p.cf = CFrame.lookAt(peak + float, peak + float + V(0, 0, -1)) * A(-0.3 - 0.75 * wind, 0.5 * wind, 0)
			p.rf, p.lf = foot(0.4, -1.3, 0.2, -20), foot(-0.4, -1.05, -0.35, 15)
			arms(p, lerp(1.35, 1.1, wind), lerp(0.25, 0.6, wind), lerp(-0.1, 0.3, wind), lerp(110, 150, wind), 8)
			for i = 1, 2 do
				local a = hip(p, i == 1 and 1 or -1)
				wire[2 + i](a, a:Lerp(SHOULDER[i], out(seg(live, SHOOT, BITE), 1.4)), 0.42)
			end
			if t < SHOOT and c.once("hush") then FX.Sound("wind", 0.6, 0.9, 0.5) end
			if t >= SHOOT and c.once("shoot") then FX.Sound("slash", 1.8, 1.2); FX.Shake(0.6); g.burst(hip(p, 1), t, 5, 1.8); g.burst(hip(p, -1), t, 5, 1.8) end
			if t >= BITE and c.once("bite3") then clink(SHOULDER[1], 4.4); clink(SHOULDER[2], 4.4); FX.Shake(1) end
			g.step(live)
			local z, push = smooth(seg(live, TOP, SHOOT + 0.05)), smooth(seg(live, BITE, STILL))
			cam(eye0:Lerp(eyeA, z):Lerp(eye1, push), look0:Lerp(lookA, z), lerp(68, 60, z) - 5 * push, flip * lerp(0, -5, z))
		end)

		-- 4. down both cables at once, a buzzsaw with a man in it
		local eyeB, lookB = V(flip * 17, FLOOR + 12, BOSS.Z + 23), CHEST + V(0, 1.6, 1)
		FX.Mood(nil, 0, 0.2, 0) -- so the impact frame is pure black and white
		FX.SpeedLines(0.7, WHITE); FX.Sound("lunge", 0.7, 1.7); FX.Sound("jump", 0.6, 1.3); FX.Sound("wind", 1.8, 1.4, 0.7); FX.Shake(1.2)
		run(c, hit, function(k, dt, t)
			local u = inn(k, 1.4)
			local at = peak:Lerp(finish, u)
			if c.once("roar") then g.burst(peak, t, 14, 4.6, -dir * 10); hoop(CFrame.lookAt(peak, peak + dir) * A(pi / 2, 0, 0), 2, 12, SILVER, 0.35) end
			face(p, "Open", "Open")
			p.squash = V(0.94, 1.12, 0.94)
			p.cf = along(at, dir, smooth(k * 5), t * 38)
			legsBack(p, t); arms(p, 1.28, 0.15, -0.1, 88)
			bore(p.cf, S * 1.15, t, smooth(k * 4))
			for i = 1, 2 do wire[2 + i](at, SHOULDER[i], 0.42) end
			g.jet(-dir); g.trail(at - dir * 3.5, t, 1.7, 3); rush(at, dir, t, dt); g.step(t)
			local z = smooth(k)
			cam(eye1:Lerp(eyeB, z), look1:Lerp(lookB, z), lerp(56, 62, z), flip * lerp(-5, 6, z))
		end)
		CameraRig.Hit(1.5); FX.ImpactFrame(WHITE, 0.8); FX.Shake(1.3)
		FX.Sound("cleave", 0.8, 1.8); FX.Sound("boom", 0.7, 1.4); FX.Sound("sub", 0.6, 1.3)
		g.jet(); g.cut()
		local heart = CHEST + V(0, 2, 4.5)
		starburst(CHEST + V(0, 2, 2), 15, 0.36)
		FX.Burst(heart, "spark", 15, WHITE, SILVER, 60, 1.4, 0.45)
		local under = V(CHEST.X, FLOOR, CHEST.Z + 3)
		hoop(under + V(0, 0.3, 0), 3, 20, SILVER, 0.45); hoop(under + V(0, 0.5, 0), 2, 13, WHITE, 0.38)
		FX.Puffs(under + V(0, 0.5, 0), 10, 12, 1.7, DUST, 0.5, 2); FX.Rubble(under + V(0, 0.2, 0), 8, 9, STEEL)
		local SHRED = hit + 0.35
		run(c, SHRED, function(k, dt, t) -- round and round him, from every side
			local n = math.floor(k * 7)
			local a = k * pi * 4
			local at = heart + V(sin(a) * 7.5, cos(a * 1.5) * 4, 2.5)
			p.cf = CFrame.new(at) * A(sin(a), 0, cos(a)) * A(0, t * 38, 0)
			tuck(p); arms(p, 1.28, 0.05, -0.1, 88)
			bore(AWAY, 1, 0, 0); disc(CFrame.new(at) * A(sin(a) * 0.9 + 0.5, 0, cos(a) * 0.9), S * 2.7, t * 26, 1)
			for i = 1, 4 do wire[i](at, at, 0) end
			if c.once("cut" .. n) then
				slit(heart + V(rng:NextNumber(-2, 2), rng:NextNumber(-2, 2), 1), n * 1.9 + 0.5, 24, 1.1, 0.26)
				swipe(toLens(heart) * A(rad(rng:NextNumber(-14, 14)), n * 2.3, 0), 7 + n * 0.5, 0.28, n % 2 == 0 and 1 or -1)
				FX.Sound("slash", 0.9 + n * 0.09, 1.1); FX.Shake(1)
			end
			g.step(t)
			cam(eyeB + V(-flip * 1.5, 0, -1.5) * k, lookB, 62 - 5 * k, flip * lerp(6, 2, k))
		end)

		-- 5. from above: wire after wire across the street, and he is on every one of them
		FX.Mood(SILVER, -0.04, 0.3, 0)
		local base = home + V(0, OrbHero.STAND * small, 0)
		local web = cables(c, 9)
		local y = FLOOR + 4.5
		local turns = { heart + V(0, 0, 2), V(-23, y, -16), V(23, y, -7), V(-21, y, 5), V(17, y, 14), base }
		local lines: { any } = {}
		for i = 1, #turns - 1 do -- the ones he rides, run on into the walls
			local d = (turns[i + 1] - turns[i]).Unit
			table.insert(lines, { turns[i], i < 5 and turns[i + 1] + d * 7 or turns[i + 1], (i - 1) * 0.13 })
		end
		for i, q in { { -30, 12, 30, -20 }, { 30, 18, -30, -10 }, { -30, -4, 30, 16 }, { 30, -22, -30, 10 } } do
			table.insert(lines, { V(q[1], y + 3, q[2]), V(q[3], y + 1, q[4]), 0.06 + i * 0.13 })
		end
		local eyeH, lookH = V(flip * 16, FLOOR + 40, 36), V(0, FLOOR, -5)
		watch(c, function(k, t)
			local T = t - SHRED
			local x = clamp(T / 0.13, 0, #turns - 1)
			local i = math.min(math.floor(x), #turns - 2)
			local at = turns[i + 1]:Lerp(turns[i + 2], x - i)
			p.scale = lerp(S, small, smooth(seg(T, 0.45, 0.75)))
			face(p, "Open", "Smirk")
			local rest = smooth(seg(T, 0.8, 1.05))
			local flat = CFrame.new(at) * A(0.2 * (1 - rest), 0, 0.25 * sin(x * pi) * (1 - rest))
			p.cf, p.squash = flat * A(0, t * 26, 0), Vector3.one
			tuck(p); arms(p, 1.28, 0.05, -0.1, 88)
			disc(flat, p.scale * 3.2, t * 24, 1)
			if x < #turns - 1 then g.trail(at, t, 2.4, 3) end
			if c.once("corner" .. i) and i > 0 then
				local q = turns[i + 1]
				clink(q, 3); swipe(CFrame.new(q) * A(0, i * 2.2, 0), 9, 0.36); hoop(V(q.X, FLOOR + 0.4, q.Z), 1.5, 9, SILVER, 0.36)
				FX.Sound("slash", 0.9 + i * 0.1, 1.1); FX.Shake(0.9)
			end
			for j, l in lines do
				local s = T - l[3]
				web[j](l[1], l[1]:Lerp(l[2], out(s / 0.09, 1.6)), s > 0 and 0.34 * (1 - smooth(seg(s, 0.32, 0.55))) or 0)
				if j > 5 and s > 0.09 and c.once("web" .. j) then swipe(CFrame.new(l[1]:Lerp(l[2], 0.5)) * A(0, j * 1.7, 0), 7, 0.32, -1); FX.Sound("steel", 1.5 + j * 0.05, 0.8) end
			end
			if T > 0.3 and c.once("clear") then clear(false) end
			g.step(t)
			local up, back = smooth(seg(T, 0, 0.36)), smooth(seg(T, 0.5, 1.02))
			cam((eyeB + V(-flip * 1.5, 0, -1.5)):Lerp(eyeH, up):Lerp(V(0, FLOOR + 61, 50), back), lookB:Lerp(lookH, up):Lerp(V(0, FLOOR, 4), back), lerp(57, 60, up), flip * lerp(2, -7, up) * (1 - back))
		end)
	end

	return scenes
end
