--!strict
-- The Crimson Moon Legend: GreatFireWave, TimberSerpent and TwinMeteorFall.
-- He breathes a street full of fire; he calls the nine-tailed fox, puts it in armor (SpiritFoxRig + SpiritFoxArmor) and
-- has it cut its way to the boss; and he lets a stone fall out of the sky, and then the second one.
-- Flat tones, ink rims and see-through shells on SmoothPlastic: nothing in this file glows by material.
-- SkillShow hands over the kit. What the server does lands at HitAt; the pictures below are timed to that.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local CrimsonFX = require(script.Parent:WaitForChild("CrimsonFX"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local SpiritFoxArmor = require(script.Parent:WaitForChild("SpiritFoxArmor"))
local SpiritFoxRig = require(script.Parent:WaitForChild("SpiritFoxRig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")
local Statues = ReplicatedStorage:WaitForChild("BlenderWeapons") -- the meteor

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local BLOOD, FLAME, GOLD, SOOT, FIRE_INK = CrimsonFX.Blood, CrimsonFX.Flame, CrimsonFX.Gold, CrimsonFX.Smoke, CrimsonFX.Ink
local COBALT, TRIM, SEA_INK, PALE = CrimsonFX.Cobalt, CrimsonFX.Trim, CrimsonFX.SeaInk, hex("DCEBFF")
local CRIMSON, CREAM, NIGHT = hex("FF2338"), hex("FFF0DC"), hex("16090F")
local ROAD, DUST, CLOUD, CLOUD_DEEP = hex("4A4650"), hex("B9A79E"), hex("8E1F2C"), hex("4E1222")
local AWAY = CFrame.new(0, -120, 0)
local SHAKE = 1.35 -- nothing in these scenes shakes harder than that
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every, foot = kit.begin, kit.watch, kit.cam, kit.face, kit.every, kit.foot
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function cel(q: any): any
		q.Material = Enum.Material.SmoothPlastic
		return q
	end
	-- a group with one ink outline round all of it; fill = flat paint over the shading, 1 = none
	local function inked(c: any, name: string, ink: Color3?, paint: Color3?, fill: number?): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint or WHITE, fill or 1
		hl.OutlineColor, hl.OutlineTransparency = ink or WHITE, ink and 0 or 1
		hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- box, ball (stretches), tube (along X), ring (flat, radius 1 at size 2); spike stands up along +Y
	local function solid(m: Instance, shape: string, color: Color3, see: number?): any
		local q: any
		if shape == "spike" or shape == "ring" then
			q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "FX_Ring"):Clone()
		else
			q = Instance.new("Part")
			if shape == "tube" then
				q.Shape = Enum.PartType.Cylinder
			elseif shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
		end
		q.Name = "MoonPaint"
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Transparency, q.Color, q.CFrame = see or 0, color, AWAY
		cel(q).Parent = m
		return q
	end
	local function loose(c: any, shape: string, color: Color3, see: number?): any
		return keep(c, solid(FX.Folder, shape, color, see))
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, crisp: boolean?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		local mesh = crisp and "FX_Ring" or "FX_Shock"
		if ink then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, ink, t * 1.1, mesh)) end
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	local function toLens(at: Vector3): CFrame -- lies flat against the picture, normal along Y
		return CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
	end
	local function across(at: Vector3, dir: Vector3): CFrame -- a ring that something flies through
		return CFrame.lookAt(at, at + dir) * A(pi / 2, 0, 0)
	end
	local function spark(at: Vector3, size: number, color: Color3, ink: Color3)
		for i, l in { { 1.25, ink }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); even = the same width all along
	local function ribbon(m: Instance, n: number, set: { any }, even: boolean?): (((number) -> Vector3)?, number?, number?, number?) -> ()
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, "box", l[1]) end
		end
		local shown = true
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?)
			if not at or not tail or not head or not w or head - tail < 0.004 or w < 0.03 then
				if shown then
					shown = false
					for _, r in rows do
						for _, q in r do q.CFrame = AWAY end
					end
				end
				return
			end
			shown = true
			local prev = at(tail)
			for i, r in rows do
				local nxt = at(lerp(tail, head, i / n))
				local len = (nxt - prev).Magnitude
				if len < 0.01 then
					for _, q in r do q.CFrame = AWAY end
				else
					local mid, dir = (prev + nxt) / 2, (nxt - prev) / len
					local see = lensFrom(mid)
					local flat = see - dir * see:Dot(dir)
					flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 1, 0)
					local z = even and w or w * math.max(0.05, sin(pi * (i - 0.5) / n) ^ 0.8)
					for j, q in r do
						local wide = z * set[j][2]
						local lift = flat * j * (0.05 + w * 0.02)
						q.Size = V(wide, 0.06, len + wide * 0.16)
						q.CFrame = CFrame.lookAt(mid + lift, nxt + lift, flat)
					end
				end
				prev = nxt
			end
		end
	end
	-- a spike with its foot at `at`, pointing along dir
	local function stab(q: any, at: Vector3, dir: Vector3, len: number, wide: number)
		q.Size = V(wide, math.max(0.05, len), wide)
		q.CFrame = CFrame.lookAt(at + dir * len * 0.46, at + dir * (len + 1), abs(dir.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)) * A(-pi / 2, 0, 0)
	end
	-- `n` directions spread evenly over a ball
	local function spread(n: number, i: number): Vector3
		local y = 1 - 2 * (i - 0.5) / n
		local r, a = math.sqrt(1 - y * y), i * 2.39996
		return V(cos(a) * r, y, sin(a) * r)
	end
	------------------------------------------------------------------ the street
	-- every block on it, so that a shot can take some of them out of the picture. set(test) hides those the test accepts
	local function bricks(c: any): ((((Vector3) -> boolean)?) -> ())
		local list: { any } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				local set: { BasePart } = { b }
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(set, d) end
				end
				table.insert(list, { at = b.Position, set = set, off = false })
			end
		end
		table.clear(c.glass) -- this scene decides alone what is seen of them
		keep(c, { Destroy = function()
			for _, e in list do
				for _, d in e.set do d.LocalTransparencyModifier = 0 end
			end
		end })
		return function(test: ((Vector3) -> boolean)?)
			for _, e in list do
				local off = test ~= nil and test(e.at)
				if off ~= e.off then
					e.off = off
					for _, d in e.set do d.LocalTransparencyModifier = off and 1 or 0 end
				end
			end
		end
	end
	local function calm(a: any) -- the see-through ribbons that follow every hand stay off
		for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
	end
	local function cut(c: any, eye: Vector3, look: Vector3, fov: number, roll: number?) -- another shot: nobody turns round in the picture
		for _, a in c.crew do a.motion.shown, a.motion.from = nil, nil end
		c.rig.swayFrom = nil
		cam(eye, look, fov, roll)
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	local function heading(from: Vector3, to: Vector3): (Vector3, Vector3, number) -- ahead, the side with more room, yaw
		local flat = V(to.X - from.X, 0, to.Z - from.Z)
		local fwd = flat.Magnitude > 1 and flat.Unit or V(0, 0, -1)
		return fwd, V(-fwd.Z, 0, fwd.X) * (from.X > 0 and -1 or 1), math.atan2(-fwd.X, -fwd.Z)
	end

	------------------------------------------------------------------ the legend
	local function plain(p: any)
		p.squash, p.point, p.fire = Vector3.one, false, 0
		p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
	end
	-- arms folded unless it is worth his while
	local function folded(p: any)
		p.rh, p.lh = reach(-0.35, -0.42, -1.12, 0, 80), reach(0.35, -0.55, -1.08, 0, -80)
	end
	-- three seals, one after another
	local SEALS = { { 0.16, -0.12, 85, 0.1 }, { 0.2, -0.5, 20, -70 }, { 0.12, 0.12, 100, 60 } }
	local function seal(p: any, n: number, t: number)
		local s = SEALS[n % #SEALS + 1]
		local j = 0.03 * sin(t * 44)
		p.point = n % 2 == 0
		p.rh, p.lh = reach(s[1], s[2] + j, -1.26, s[3], 0, s[4]), reach(-s[1], s[2] - 0.12 - j, -1.22, s[3] - 40, 0, -s[4])
	end
	-- his eyes: a red gleam over each, and a line of it drawn outwards. k = 0 none .. 1 full
	local function glare(c: any): (number) -> ()
		local m, hot = inked(c, "MoonGlare", hex("7A0014"), CRIMSON, 0), inked(c, "MoonGlareHeart", nil, hex("FFE3DE"), 0)
		local bits: { any } = {}
		for s = -1, 1, 2 do
			for i = 1, 4 do bits[#bits + 1] = { p = solid(m, "spike", CRIMSON), s = s, a = i * pi / 2, long = i % 2 == 0 and 0.62 or 0.4 } end
			bits[#bits + 1] = { p = solid(hot, "ball", CREAM), s = s }
		end
		return function(k: number)
			local p = c.pose
			for _, e in bits do
				if k < 0.04 then e.p.CFrame = AWAY continue end
				local at: Vector3 = p.cf * (V(e.s * 0.36, 0.1, -1.08) * p.scale)
				local see = lensFrom(at)
				local flat = CFrame.lookAt(at + see * 0.35, at + see)
				if e.a then
					stab(e.p, flat.Position, flat:VectorToWorldSpace(V(cos(e.a), sin(e.a), 0)), e.long * p.scale * 0.62 * k, 0.13 * p.scale * k)
				else
					e.p.Size, e.p.CFrame = V(0.12, 0.12, 0.05) * p.scale * k, flat * CFrame.new(0, 0, -0.12)
				end
			end
		end
	end
	-- chips of fire that rise round a place
	local function embers(c: any, count: number, color: Color3?): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "MoonEmbers", FIRE_INK, color or FLAME, 0.05)
		local list: { any } = {}
		for i = 1, count do list[i] = { p = solid(m, "box", color or FLAME), a = i * 2.4, off = (i * 0.618) % 1, r = 0.45 + 0.55 * ((i * 0.37) % 1), d = rng:NextNumber(0.1, 0.24) } end
		return function(at: Vector3?, r: number?, tall: number?, t: number?)
			for i, e in list do
				if not at or not r or not tall or not t then e.p.CFrame = AWAY continue end
				local u = (t * (0.5 + 0.3 * e.r) + e.off) % 1
				local a = e.a + u * 1.6
				e.p.Size = V(0.8, 2.2, 0.5) * math.max(0.03, e.d * sin(pi * u))
				e.p.CFrame = CFrame.new(at + V(cos(a) * r * e.r, u * tall, sin(a) * r * e.r)) * A(t * 5 + i, i, t * 4)
			end
		end
	end
	-- a page of ink for a few frames. centre = where the strokes run to; shade(true / false) paints whoever stands in it
	local function page(c: any, eye: Vector3, look: Vector3, centre: Vector3, far: number, paper: Color3, open: number, shade: ((boolean) -> ())?)
		if GuiService.ReducedMotionEnabled then return end
		local sheet, blot = inked(c, "MoonPage", nil, paper, 0), inked(c, "MoonBlot", nil, NIGHT, 0)
		local see = (look - eye).Unit
		local plane = CFrame.lookAt(eye + see * far, eye)
		local wall = solid(sheet, "box", paper)
		wall.Size, wall.CFrame = V(far * 9, far * 7, 0.5), plane * CFrame.new(0, 0, 2)
		local way = centre - eye
		local mid = plane:PointToObjectSpace(eye + way * (far / way:Dot(see)))
		for i = 1, 32 do
			local a = i / 32 * pi * 2 + rng:NextNumber(-0.08, 0.08)
			local long = far * rng:NextNumber(1.3, 2.6)
			local q = solid(blot, "spike", NIGHT)
			q.Size = V(far * rng:NextNumber(0.08, 0.28), long, 0.4)
			q.CFrame = plane * CFrame.new(mid.X, mid.Y, 0) * A(0, 0, a) * CFrame.new(0, -(open + long / 2), 0)
		end
		if shade then shade(true) end
		task.delay(0.15, function()
			sheet:Destroy(); blot:Destroy()
			if shade then shade(false) end
		end)
	end

	------------------------------------------------------------------ Q: the street is on fire
	function scenes.GreatFireWave(c)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local G = V(clamp(home.X, -13, 13), FLOOR, clamp(home.Z, -4, 26))
		local hide = bricks(c)
		hide(function(at) return (at - G).Magnitude < 17 or at.Z > G.Z - 4 end)
		local gleam, chips = glare(c), embers(c, 26)
		local wall, dropWall = CrimsonFX.MakeWall()
		keep(c, { Destroy = dropWall })
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local LOOKS, FULL = 0.68, 1.02 -- the seals are done; his chest is full

		-- 1. low before him: he opens his eyes, and his hands are already moving
		FX.Mood(hex("E8A088"), -0.24, 0.3, -0.05)
		FX.Sound("fireWhoosh", 0.6, 0.8); FX.Sound("sub", 0.9, 0.8)
		local eye, look = mid + V(-2.6, -1.9, 10.2), mid + V(0.1, 0.5, 0)
		cut(c, eye, look, 45, -5)
		run(c, LOOKS, function(k, dt, t)
			plain(p)
			p.cf = body(G, pi + 0.12, S, 0, rad(-3))
			local n = floor(clamp((t - 0.14) / 0.17, 0, 2.99))
			seal(p, n, t)
			if t > 0.14 and c.once("seal" .. n) then FX.Sound("tick", 0.8 + n * 0.15, 1.3); FX.Sound("swing", 1.4 + n * 0.1, 0.6); hoop(toLens(mid + V(0, -0.6, 2.6)), 0.6, 3.4 + n, n % 2 == 0 and FLAME or GOLD, 0.2, nil, true) end
			face(p, t < 0.12 and "Shut" or "Open", "Smirk")
			if t > 0.13 and c.once("eyes") then FX.Sound("steel", 1.5, 1.2) end
			gleam(out(seg(t, 0.12, 0.2)) * (1 - 0.45 * smooth(seg(t, 0.32, 0.6))))
			chips(G, 7.5, 9, t + 2)
			if every(t, dt, 8) then hoop(G + V(0, 0.25, 0), 7.5, 1.5, floor(t * 8) % 2 == 0 and FLAME or BLOOD, 0.26) end
			cam(eye + V(1.1, 0.35, -1.5) * smooth(k), look, 45, lerp(-5, 2, k))
		end)

		-- 2. from the side: all the air of the street, and then all of it back
		gleam(0)
		local mouthAt = V(0, -0.36, -1.05)
		local gulp = inked(c, "MoonGulp", FIRE_INK, CREAM, 0.1)
		local drafts: { any } = {}
		for i = 1, 9 do drafts[i] = ribbon(gulp, 8, { { i % 3 == 0 and GOLD or CREAM, 1 } }) end
		local low, high, deep = inked(c, "MoonBreath", FIRE_INK, FLAME, 0.1), inked(c, "MoonBreathHeart", nil, GOLD, 0.08), inked(c, "MoonBreathEdge", FIRE_INK, BLOOD, 0.1)
		local jet: { any } = {}
		for i = 1, 45 do -- balls of flame, and tongues in two tones that fly off its edge
			local n = i % 3
			jet[i] = { p = solid(n == 0 and high or n == 1 and low or deep, n == 1 and "ball" or "spike", n == 0 and GOLD or n == 1 and FLAME or BLOOD), off = (i * 0.618) % 1, a = i * 2.4, d = 0.7 + 0.5 * ((i * 0.37) % 1), tongue = n ~= 1, n = n }
		end
		local function breathe(from: Vector3?, dir: Vector3?, long: number?, wide: number?, t: number?)
			for _, e in jet do
				if not from or not dir or not long or not wide or not t or long < 0.5 then e.p.CFrame = AWAY continue end
				local u = (t * 3.2 + e.off) % 1
				local r = wide * u ^ 0.8
				local side = CFrame.lookAt(Vector3.zero, dir)
				if e.tongue then
					local off = V(cos(e.a), sin(e.a) * 0.85, 0)
					local foot3 = from + dir * long * u * 0.92 + side:VectorToWorldSpace(off * r * (e.n == 0 and 0.62 or 0.5))
					stab(e.p, foot3, dir + side:VectorToWorldSpace(off * 0.45), (1.2 + r * 1.5) * e.d, 0.35 + r * 0.5)
					continue
				end
				local d = (0.5 + r * 0.95) * e.d
				e.p.Size = V(d, d * 0.9, d * 1.35)
				e.p.CFrame = CFrame.new(from + dir * long * u) * side * CFrame.new(cos(e.a) * r * 0.4, sin(e.a) * r * 0.34, 0) * A(0, 0, e.a)
			end
		end
		local eye2, look2 = mid + V(12.5, 0.6, -7.5), mid + V(0, 0.7, -3)
		cut(c, eye2 + V(-1.6, 0, 1.4), look2 + V(0, 0, 2), 50, 4)
		FX.Sound("wind", 1.5, 1.2, 0.5); FX.Sound("charge", 0.7, 0.8)
		run(c, hit, function(_, dt, t)
			local fill, blow = smooth(seg(t, LOOKS, FULL)), out(seg(t, FULL, FULL + 0.1), 3)
			plain(p)
			p.cf = body(G, 0, S, 0.25 * fill * (1 - blow), rad(15 * fill * (1 - blow) - 17 * blow))
			local fat = 0.2 * fill * (1 - blow)
			p.squash = V(1 + fat, 1 + fat * 0.6, 1 + fat * 1.2)
			p.rh, p.lh = reach(0.16, -0.12 - 0.3 * blow, -1.26, 85), reach(-1.15, -0.4, -0.4 + 0.7 * blow)
			p.point = blow <= 0
			p.rf, p.lf = foot(0.5, -1.45, -0.5 * blow), foot(-0.5, -1.45, 0.7 * blow)
			face(p, blow > 0 and "Open" or "Shut", blow > 0 and "Open" or "Blow")
			chips(G, 8 - 4 * fill, 8, t + 2)
			local mouth: Vector3 = p.cf * (mouthAt * S)
			for i, draw in drafts do -- streaks that run into his mouth
				local u0 = (t * 3.4 + i / 9) % 1
				local a = i * 2.4
				draw(blow <= 0 and fill > 0.02 and function(u: number): Vector3
					local r = 7.5 * (1 - u) ^ 1.3
					return mouth + V(cos(a + u * 2) * r, sin(a + u * 2) * r * 0.7, -9 * (1 - u))
				end or nil, math.max(0, u0 - 0.35), u0, 0.34)
			end
			if blow > 0 then
				if c.once("blow") then
					CameraRig.Hit(0.7); FX.Shake(1); FX.Sound("fireBlast", 0.55, 1.9); FX.Sound("blastBig", 0.9, 1.1); FX.SpeedLines(0.35, GOLD)
					hoop(across(mouth, V(0, 0, -1)), 0.8, 9, GOLD, 0.3, FIRE_INK, true); FX.Puffs(G + V(0, 0.4, 0), 8, 8, 1.4, DUST, 0.5, 1.4)
				end
				local go = out(seg(t, FULL, hit), 2)
				breathe(mouth, V(0, -0.1, -1).Unit, 24 * go, 7.5 * go, t)
				wall(CFrame.new(G + V(0, 0, -5 - 9 * go)), 6 + 4 * go, 8.5 * go, t)
				FX.Shake(0.7)
			end
			if every(t, dt, 20) and blow > 0 then FX.Burst(mouth + V(0, 0, -8), "spark", 6, GOLD, FLAME, 32, 1.6, 0.5, V(0, 14, 0)) end
			-- the lens steps back from his breath
			local e = smooth(seg(t, LOOKS, hit))
			cam(eye2 + V(-1.6, 0, 1.4) + V(4.5, 1.6, 0.6) * e, look2 + V(0, 0.6 * e, 2 - 5 * e), 50 + 9 * e, 4 - 6 * e)
		end)

		-- 3. behind it, down the whole street. The front stands where the server's row is
		breathe()
		chips()
		hide(function(at) return at.Z > G.Z - 3 end)
		local z0 = math.max(home.Z, 4)
		local A0, B0 = V(home.X, FLOOR, z0), V(BOSS.X, FLOOR, BOSS.Z + 5)
		local way = CFrame.lookAt(A0, B0).Rotation
		local ARRIVE = hit + 0.63
		local function front(t: number): (Vector3, number)
			local k = 0.125 + 0.875 * seg(t, hit, ARRIVE)
			return A0:Lerp(B0, k), k
		end
		local eye3, look3 = V(clamp(G.X * 0.6 + 7, -20, 20), FLOOR + 11, math.min(math.max(G.Z, z0) + 22, 46)), V(G.X * 0.5, FLOOR + 7, math.max(G.Z, z0) - 14)
		cut(c, eye3, look3, 64, -4)
		FX.Sound("fireBlast", 0.7, 1.6); FX.Sound("rock", 0.7, 0.8)
		local track = inked(c, "MoonAsh", nil, NIGHT, 0.3) -- the road it has been over
		local ash = solid(track, "box", NIGHT)
		watch(c, function(_, t)
			local at, k = front(t)
			local sink = smooth(seg(t, ARRIVE, ARRIVE + 0.2))
			local wide = lerp(10, 13, seg(k, 0.1, 0.4)) -- LANE_HALF * 2 in HeroPowers: it burns what it covers
			wall(way + at, wide, lerp(9, 15, seg(k, 0.1, 0.5)) * (1 - sink), t)
			local len = (at - A0).Magnitude
			local fade = 1 - smooth(seg(t, ARRIVE - 0.05, last - 0.08))
			ash.Size, ash.CFrame = V(13 * fade + 0.05, 0.08, math.max(0.1, len)), fade > 0.03 and (way + (A0:Lerp(at, 0.5) + V(0, 0.1, 0))) or AWAY
			plain(p)
			local back = seg(t, ARRIVE, last)
			local g = G:Lerp(home, smooth(back))
			p.cf = body(g, 0, S, 0, rad(-14 * (1 - back)))
			p.rh, p.lh = reach(1.2, -0.35, 0.1), reach(-1.2, -0.35, 0.1)
			face(p, "Open", "Open")
			if back > 0.3 then folded(p); face(p, "Shut", "Smirk") end
			if k < 1 and every(t, 1 / 60, 16) then
				local x = rng:NextNumber(-0.45, 0.45) * wide
				FX.Burst(at + V(x, 6, 0), "spark", 8, GOLD, FLAME, 34, 1.8, 0.7, V(0, 20, 0))
				FX.Puffs(at + V(-x, 0.6, 5), 2, 5, 1.7, SOOT, 0.45, 4)
			end
			if t < ARRIVE then FX.Shake(0.75) end
			if t >= ARRIVE - 0.04 and c.once("land") then
				CameraRig.Hit(1); FX.ImpactFrame(FLAME, 0.2); FX.Shake(SHAKE)
				FX.Sound("blastBig", 0.8, 1.5); FX.Sound("fireBlast", 0.5, 1.6)
				local foe = V(BOSS.X, FLOOR + 8, BOSS.Z + 7)
				for i = 0, 2 do hoop(across(foe, V(0, 0, -1)), 3, 22 - i * 5, i == 1 and GOLD or i == 0 and FLAME or BLOOD, 0.42 + i * 0.05, i == 0 and FIRE_INK or nil, i == 1) end
				hoop(V(BOSS.X, FLOOR + 0.4, BOSS.Z + 7), 3, 26, GOLD, 0.5, FIRE_INK)
				FX.Burst(foe, "spark", 28, GOLD, FLAME, 50, 2, 0.6, V(0, 14, 0)); FX.Puffs(foe - V(0, 7, 0), 10, 18, 2.2, SOOT, 0.6, 5)
				FX.Mood()
			end
			settle(seg(t, ARRIVE - 0.12, last - 0.02), eye3:Lerp(eye3 + V(0, 2, -6), seg(k, 0, 1)), look3:Lerp(V(0, FLOOR + 3, -24), smooth(k)), 64, -4)
		end)
	end

	------------------------------------------------------------------ E: nine tails, one suit of armor, two blades
	-- a crescent of steel and fire that flies upright. draw(cf, r, thin): cf looks where it goes, turned about its way
	local function crescent(c: any): (CFrame?, number?, number?) -> ()
		local N = 13
		local coat, steel, fire = inked(c, "MoonCrescent", SEA_INK, COBALT, 0.08), inked(c, "MoonCrescentEdge", nil, PALE, 0.05), inked(c, "MoonCrescentFire", FIRE_INK, FLAME, 0.12)
		local list: { any } = {}
		for i = 1, N do list[i] = { solid(coat, "box", COBALT), solid(steel, "box", PALE), solid(fire, "spike", i % 2 == 0 and GOLD or FLAME) } end
		return function(cf: CFrame?, r: number?, thin: number?)
			for i, q in list do
				if not cf or not r or not thin or thin < 0.04 then
					for _, b in q do b.CFrame = AWAY end
					continue
				end
				local function on(u: number): Vector3
					local a = (u - 0.5) * 2.7
					return V(sin(a) * r, 0, (1 - cos(a)) * r * 0.75)
				end
				local a, b = on((i - 1) / N), on(i / N)
				local w = r * 0.42 * sin(pi * (i - 0.5) / N) ^ 0.8 * thin + 0.05
				local at = cf * CFrame.lookAt((a + b) / 2, b, V(0, 1, 0)) -- X: outwards and inwards
				local long = (b - a).Magnitude * 1.2
				q[1].Size, q[1].CFrame = V(w, 0.5 * thin + 0.05, long), at * CFrame.new(w * 0.36, 0, 0)
				q[2].Size, q[2].CFrame = V(w * 0.3, 0.8 * thin + 0.05, long), at * CFrame.new(-w * 0.02, 0, 0)
				local back = cf * ((a + b) / 2 + V(0, 0, w * 0.7))
				stab(q[3], back, cf:VectorToWorldSpace(V(sin(i * 2.1) * 0.3, 0, 1)), r * (0.35 + 0.2 * ((i * 0.618) % 1)) * thin, 1.3 * thin + 0.05)
			end
		end
	end
	function scenes.TimberSerpent(c)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local G = V(clamp(home.X, -8, 8), FLOOR, clamp(home.Z, 6, 24))
		local hide = bricks(c)
		hide(function() return true end)
		local fox = SpiritFoxRig.new(FX.Folder)
		local armor = SpiritFoxArmor.new(fox)
		keep(c, { Destroy = function() armor:Destroy(); fox:Destroy() end })
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local SUIT = 1.3 -- by then it is in armor
		local Slots = SpiritFoxArmor.Slots

		-- 1. from behind him, looking up at what stands up out of the road
		FX.Mood(hex("9FA8E8"), -0.22, 0.3, 0.02)
		FX.Sound("fireBlast", 0.6, 1.5); FX.Sound("sub", 0.7, 1.2); FX.Sound("rock", 0.6, 1.1)
		local Z = 1.75
		local lair = G + V(0, 0, -25)
		local flames = embers(c, 30)
		for i = 0, 2 do hoop(lair + V(0, 0.3 + i * 0.1, 0), 4, 32 - i * 8, i == 0 and BLOOD or i == 1 and FLAME or GOLD, 0.6 - i * 0.06, i == 0 and FIRE_INK or nil) end
		FX.Puffs(lair + V(0, 1, 6), 12, 26, 1.8, DUST, 0.7, 2); FX.Rubble(lair + V(0, 0.1, 8), 10, 14, ROAD)
		local eye, look = G + V(3.4, 1.5, 19), G + V(-0.6, 14.5, -20)
		cut(c, eye, look, 68, 3)
		run(c, SUIT, function(k, dt, t)
			plain(p)
			folded(p)
			p.cf = body(G, 0.06, S)
			face(p, "Open", "Smirk")
			c.rig.swayV += V(0.05, 0, 0.09 * sin(t * 23)) * 380 * math.min(dt, 0.05)
			local up = out(seg(t, 0, 0.5), 3)
			local suit = seg(t, 0.42, 1.2)
			local howl = sin(pi * seg(t, 0.2, 0.6))
			fox:Pose(CFrame.new(lair - V(0, 25 * (1 - up), 0)) * A(0, pi, 0), Z * lerp(0.8, 1, up), t * 1.2, { jaw = 0.14 + 0.5 * howl, lean = 0.02, fan = lerp(0.2, 1, out(seg(t, 0.1, 0.6))), flare = 1 - 0.4 * suit, nod = -0.42 + 0.25 * howl, haze = 1 })
			armor:Pose(suit, t)
			flames(lair + V(0, 0, 6), 17, 20, t)
			for name, slot in Slots do -- each part of it shuts with a ring of its own
				if suit >= slot - 0.02 and c.once(name) then
					local at = (name == "Helm" and fox.head.Position or name == "Tails" and fox.tips[5] or name == "Legs" and lair + V(0, 4, 5) or fox.joints.chest.Position) + V(0, 0, 4)
					hoop(toLens(at), 2, name == "Tails" and 30 or 17, TRIM, 0.36, SEA_INK, true); hoop(lair + V(0, 0.4, 4), 4, 26, COBALT, 0.42, SEA_INK)
					spark(at, 7, PALE, COBALT); FX.Burst(at, "spark", 14, PALE, COBALT, 46, 1.6, 0.45)
					FX.Sound("steel", 0.6 + slot * 0.5, 1.6); FX.Sound("land", 0.6, 1.4); FX.Shake(name == "Tails" and 1.1 or 0.7)
				end
			end
			if t > 1.14 and c.once("glint") then -- its eyes
				for _, q in armor.eyes do hoop(toLens(q.p.Position + V(0, 0, 1.2)), 0.5, 5, SpiritFoxArmor.Rose, 0.24, nil, true) end
				FX.Sound("steel", 1.6, 1.2)
			end
			local e = smooth(k)
			cam(eye + V(-1.6, -0.2, 1.7) * e, look + V(0, 0.8, 0) * e, 68, lerp(3, -2, k))
		end)

		-- 2. turned on the boss: both blades up, and down across each other
		flames()
		Z = 1.3
		local F = V(G.X * 0.5, FLOOR, G.Z - 1)
		local foe = V(BOSS.X, FLOOR + 8, BOSS.Z + 6)
		local way = CFrame.lookAt(F, V(BOSS.X, FLOOR, BOSS.Z)).Rotation
		local fwd = way.LookVector
		local HIGH = { R = { hand = V(8.4, 13, -1.5), blade = V(0.5, 1, 0.85) }, L = { hand = V(-8.4, 13, -1.5), blade = V(-0.5, 1, 0.85) } }
		local LOW = { R = { hand = V(-3.6, 5, -10), blade = V(-1, -0.42, -0.75) }, L = { hand = V(3.6, 5.8, -9), blade = V(1, -0.42, -0.75) } }
		local WIDE = { R = { hand = V(10, 5.4, -5), blade = V(1, 0.1, -0.35) }, L = { hand = V(-10, 5.4, -5), blade = V(-1, 0.1, -0.35) } }
		local function between(a: any, b: any, k: number, bulge: number?): any
			local o: any = {}
			for _, side in { "R", "L" } do
				local s = side == "R" and 1 or -1
				o[side] = { hand = a[side].hand:Lerp(b[side].hand, k) + V(s * 1.5, 1, -5) * sin(pi * k) * (bulge or 0), blade = a[side].blade:Lerp(b[side].blade, k) + V(s * 0.2, 0.3, -1.2) * sin(pi * k) * (bulge or 0) }
			end
			return o
		end
		local how: any = { jaw = 0.4, lean = 0.1, fan = 1, flare = 0.7, nod = -0.1, haze = 0.7 }
		local function ride(seen: boolean) -- he stands on its brow
			plain(p); folded(p)
			p.scale = S * 0.9
			face(p, "Open", "Smirk")
			p.cf = seen and CFrame.new(fox.head * V(0, 1.62 * 1.42 * Z + 1.4 * p.scale, 1.8)) * way or AWAY
		end
		local eye2, look2 = F + fwd * 36 + V(13, 3.4, 0), F + fwd * 3 + V(0, 14.5, 0)
		cut(c, eye2, look2, 62, -6)
		FX.Sound("thunder", 0.5, 1.4); FX.Sound("rock", 0.4, 1.5)
		local TOP = lerp(SUIT, hit, 0.52)
		run(c, hit, function(k, dt, t)
			local raise, chop = out(seg(t, SUIT, TOP), 3), inn(seg(t, TOP, hit), 2)
			how.jaw = lerp(0.35, 1, out(seg(t, SUIT, SUIT + 0.16)))
			how.lean, how.nod = lerp(0.05, 0.75, chop), lerp(0.18, -0.05, chop)
			fox:Pose(way + F - fwd * 1.5 * raise * (1 - chop) + fwd * 3 * chop, Z, t * 1.3, how)
			armor:Pose(1, t, chop > 0 and between(HIGH, LOW, chop, 1) or between(SpiritFoxArmor.Rest, HIGH, raise))
			ride(true)
			if c.once("roar") then for i = 1, 3 do hoop(toLens(fox.muzzle), 2, 12 + i * 7, i == 2 and FLAME or TRIM, 0.3 + i * 0.06, i == 3 and SEA_INK or nil, true) end; FX.Shake(1) end
			if t > TOP - 0.02 and c.once("shine") then for _, q in armor.points do spark(q, 6, WHITE, COBALT) end; FX.Sound("steel", 1.3, 1.6) end
			if every(t, dt, 14) then hoop(F + V(0, 0.3, 0), 14, 4, floor(t * 14) % 2 == 0 and COBALT or FLAME, 0.24) end
			cam(eye2 - fwd * 3 * k - V(1.5 * k, 0, 0), look2 - V(0, 2.5 * chop, 0), 62 + 4 * chop, lerp(-6, 3, smooth(k)))
		end)

		-- 3. the cut runs ahead, and the fox after it. The server breaks the lane step by step, as far as the cut has come
		local mods = c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
		local R = mods.SerpentRadius or 4.6
		local END = hit + 0.7
		local z0 = math.max(home.Z, 4)
		local A0, B0 = V(home.X, FLOOR, z0), V(BOSS.X, FLOOR, BOSS.Z + 5)
		local moon = { crescent(c), crescent(c) }
		CameraRig.Hit(1); FX.ImpactFrame(COBALT, 0.3); FX.Shake(SHAKE); FX.SpeedLines(0.6, TRIM)
		FX.Sound("cleave", 0.6, 1.8); FX.Sound("slash", 0.55, 1.6); FX.Sound("blastBig", 0.8, 1.2)
		local nose = F + fwd * 14 + V(0, 7, 0)
		for i = 0, 1 do hoop(across(nose, fwd), 2, 22 - i * 6, i == 0 and TRIM or FLAME, 0.42, i == 0 and SEA_INK or nil, i == 1) end
		FX.Puffs(F + fwd * 10 + V(0, 0.5, 0), 12, 20, 2, DUST, 0.6, 2)
		hide(function(at) return (at - F):Dot(fwd) < 8 end)
		local scar = inked(c, "MoonScar", COBALT, NIGHT, 0.1) -- two furrows, one from each blade
		local cuts = { solid(scar, "box", NIGHT), solid(scar, "box", NIGHT) }
		local side = V(-fwd.Z, 0, fwd.X)
		local function chase(at: Vector3): (Vector3, Vector3)
			local e = at + fwd * 5 + side * 30 + V(0, 8.5, 0)
			return V(clamp(e.X, -24, 24), e.Y, math.min(e.Z, 47)), at + fwd * 10 + V(0, 8, 0)
		end
		local e0, l0 = chase(F + fwd * 5)
		cut(c, e0, l0, 76, 5)
		Z = 1.08 -- the whole of it in the picture
		local stop = B0 - fwd * 17 -- its breast, before the boss
		run(c, END, function(k, dt, t)
			local at = A0:Lerp(B0, 0.1 + 0.9 * k)
			local go = smooth(k) * 0.5 + 0.5 * k ^ 1.4
			local ground = (F - fwd * 5):Lerp(V(stop.X, FLOOR, stop.Z), go)
			local bound = abs(sin(k * pi * 2.5))
			how.jaw, how.lean, how.flare, how.nod = 0.9, 0.7 - 0.35 * bound, 1, 0.1 * bound
			fox:Pose(way * A(0.05 * sin(k * pi * 5), 0, 0) + ground + V(0, 2.2 * bound, 0), Z, t * 1.8, how)
			-- cut after cut on the way: open, across, open
			local beat = (k * 3) % 1
			armor:Pose(1, t, beat < 0.45 and between(LOW, WIDE, out(beat / 0.45)) or between(WIDE, LOW, inn((beat - 0.45) / 0.55, 2), 1))
			ride(true)
			for i, draw in moon do
				local tilt = (i == 1 and 0.62 or -0.62) + 0.2 * sin(t * 9 + i)
				draw(way * A(0, 0, tilt) + at + V(0, 5.6, 0) + fwd * 2, 8.6 * R / 4.6 * lerp(0.75, 1.1, out(k)), 1)
			end
			local len = (at - A0).Magnitude
			for i, q in cuts do q.Size, q.CFrame = V(0.9, 0.1, len), way + A0:Lerp(at, 0.5) + V(0, 0.1, 0) + side * (i == 1 and 2.6 or -2.6) end
			if every(t, dt, 16) then
				FX.Rubble(at + V(0, 0.2, 0), 3, 10, ROAD); FX.Puffs(ground + V(0, 0.4, 0), 3, 9, 1.4, DUST, 0.4, 2)
				hoop(across(at + V(0, 5, 0), fwd), 3, 9, floor(t * 16) % 2 == 0 and TRIM or FLAME, 0.26, nil, true)
			end
			FX.Shake(0.7)
			local e, l = chase(ground)
			cam(e, l, 76 + 4 * k, 5 - 7 * k)
		end)

		-- 4. through the boss, crosswise. It goes the way it came: blue plates, then fire, then nothing
		CameraRig.Hit(1.2); FX.ImpactFrame(TRIM, 0.35); FX.Shake(SHAKE)
		FX.Sound("cleave", 0.5, 1.9); FX.Sound("blastBig", 0.6, 1.7); FX.Sound("sub", 0.5, 1.4)
		for i = 0, 3 do hoop(across(foe + V(0, 0, i * 1.4), fwd), 3, 27 - i * 5.5, i % 2 == 0 and TRIM or i == 1 and FLAME or COBALT, 0.45 + i * 0.05, i == 0 and SEA_INK or nil, i % 2 == 1) end
		hoop(V(foe.X, FLOOR + 0.4, foe.Z), 3, 30, COBALT, 0.55, SEA_INK); spark(foe + V(0, 0, 3), 13, WHITE, COBALT)
		FX.Burst(foe, "spark", 34, PALE, COBALT, 60, 2, 0.6); FX.Rubble(V(foe.X, FLOOR + 0.1, foe.Z + 3), 10, 16, ROAD); FX.Puffs(V(foe.X, FLOOR + 0.6, foe.Z + 3), 10, 20, 2.1, DUST, 0.6, 3)
		FX.Mood(); hide()
		local e4, l4 = chase(V(stop.X, FLOOR, stop.Z))
		watch(c, function(k, t)
			local gone = smooth(seg(k, 0.2, 0.6))
			if gone < 0.97 then
				fox:Pose(way + V(stop.X, FLOOR, stop.Z) - V(0, 9 * gone, 0), Z * (1 - 0.6 * gone), t * 1.6, how)
				armor:Pose(math.max(0.02, 1 - 1.3 * gone), t, LOW)
			else
				armor:Pose(); fox:Pose()
			end
			for i, draw in moon do -- both cuts stand in him for a moment
				draw(way * A(0, 0, i == 1 and 0.75 or -0.75) + foe + V(0, 1, 1), 13 + 3 * k, 1 - smooth(seg(k, 0.35, 0.8)))
			end
			for _, q in cuts do q.Size = V(0.9 * (1 - seg(k, 0.3, 0.9)) + 0.05, 0.1, q.Size.Z) end
			plain(p); folded(p)
			p.scale = S
			face(p, "Shut", "Smirk")
			p.cf = k > 0.6 and body(home, 0, S) or AWAY
			if k > 0.6 and c.once("home") then FX.Puffs(home + V(0, 0.5, 0), 6, 5, 1.2, DUST, 0.35, 1.5) end
			settle(seg(k, 0.42, 0.97), e4, l4, 80, -2)
		end)
	end

	------------------------------------------------------------------ R: a stone out of the sky. And the second one
	-- the modelled rock with one ink edge, a mantle of fire round its leading face and a tail of it behind.
	-- draw(at, dir, size, t, heat): size 1 = 22 studs across, dir = where it falls, heat 0..1
	local function meteor(c: any): (Vector3?, Vector3?, number?, number?, number?) -> ()
		local src = Statues:WaitForChild("TwinMeteor") :: Model
		local centre = CFrame.new((src:GetBoundingBox()).Position)
		local shell = inked(c, "MoonMeteor", FIRE_INK, hex("B5452A"), 0.55)
		local rock: { any } = {}
		for _, d in src:GetDescendants() do
			if d:IsA("BasePart") then
				local q = cel(d:Clone())
				q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow, q.CFrame, q.Parent = true, false, false, false, false, AWAY, shell
				table.insert(rock, { p = q, size = d.Size, rel = centre:ToObjectSpace(d.CFrame) })
			end
		end
		local low, high, deep = inked(c, "MoonMeteorFire", FIRE_INK, FLAME, 0.1), inked(c, "MoonMeteorHeart", nil, GOLD, 0.06), inked(c, "MoonMeteorTail", FIRE_INK, BLOOD, 0.12)
		local tongues: { any } = {}
		for i = 1, 42 do
			local kind = i % 3
			tongues[i] = { p = solid(kind == 0 and high or kind == 1 and low or deep, "spike", kind == 0 and GOLD or kind == 1 and FLAME or BLOOD), a = i * 2.39996, kind = kind, h = 0.7 + 0.6 * ((i * 0.618) % 1) }
		end
		local cap = loose(c, "ball", FLAME, 0.7)
		local rings: { any } = {}
		for i = 1, 3 do rings[i] = { p = loose(c, "ring", i == 2 and GOLD or FLAME, 0.25), off = i / 3 } end
		return function(at: Vector3?, dir: Vector3?, size: number?, t: number?, heat: number?)
			if not at or not dir or not size or not t or size < 0.02 then
				for _, q in rock do q.p.CFrame = AWAY end
				for _, q in tongues do q.p.CFrame = AWAY end
				for _, q in rings do q.p.CFrame = AWAY end
				cap.CFrame = AWAY
				return
			end
			local r, h = 11 * size, heat or 1
			local spin = CFrame.new(at) * A(t * 0.5, t * 0.32, 0.4)
			for _, q in rock do q.p.Size, q.p.CFrame = q.size * size, spin * CFrame.new(q.rel.Position * size) * q.rel.Rotation end
			local look = CFrame.lookAt(at, at + dir, abs(dir.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)) -- -Z: down its way
			for i, q in tongues do
				if h < 0.05 then q.p.CFrame = AWAY continue end
				local ring = q.kind == 0 and 0.99 or q.kind == 1 and 0.98 or 0.9
				local lead = q.kind == 0 and -0.12 or q.kind == 1 and 0.05 or 0.3
				local out3 = V(cos(q.a), sin(q.a), 0)
				local foot3 = out3 * r * ring + V(0, 0, lead * r)
				local flow = (out3 * ((q.kind == 0 and 0.35 or 0.75) + 0.12 * sin(t * 13 + i)) + V(0, 0, 1)).Unit
				stab(q.p, look * foot3, look:VectorToWorldSpace(flow), r * (q.kind == 0 and 1 or q.kind == 1 and 1.7 or 2.7) * q.h * h * (1 + 0.14 * sin(t * 21 + i * 2)), r * (q.kind == 2 and 0.62 or 0.46))
			end
			cap.Size, cap.CFrame = V(2.3, 2.3, 1.9) * r * (0.98 + 0.02 * sin(t * 31)), look * CFrame.new(0, 0, -r * 0.16)
			cap.Transparency = 1 - 0.3 * h
			for _, q in rings do -- the air it splits, torn off backwards
				local u = (t * 1.7 + q.off) % 1
				local w = r * lerp(1.12, 1.75, u) * 2
				q.p.Size, q.p.CFrame = V(w, 0.5 * r, w), h > 0.05 and look * CFrame.new(0, 0, lerp(-0.75, 1.5, u) * r) * A(pi / 2, 0, 0) or AWAY
				q.p.Transparency = lerp(0.2, 0.95, u)
			end
		end
	end
	-- a lid of red cloud over the street, with a hole that opens round `at`
	local function clouds(c: any, high: number): (Vector3?, number?, number?) -> ()
		local near, deep = inked(c, "MoonCloud", hex("2A0810"), CLOUD, 0.12), inked(c, "MoonCloudDeep", hex("2A0810"), CLOUD_DEEP, 0.12)
		local list: { any } = {}
		for i = 1, 46 do
			local a, r = i * 2.39996, math.sqrt(i / 46)
			list[i] = { p = solid(i % 2 == 0 and near or deep, "ball", i % 2 == 0 and CLOUD or CLOUD_DEEP), at = V(cos(a) * r * 92, high + 5 * sin(i * 1.7), sin(a) * r * 78 - 34), d = rng:NextNumber(20, 34) }
		end
		return function(at: Vector3?, hole: number?, t: number?)
			for i, e in list do
				if not at or not hole or not t then e.p.CFrame = AWAY continue end
				local flat = V(e.at.X - at.X, 0, e.at.Z - at.Z)
				local m = math.max(0.1, flat.Magnitude)
				local push = math.max(0, hole - m * 0.75)
				e.p.Size = V(e.d, e.d * 0.42, e.d * 0.9) * (1 - 0.35 * clamp(push / 40, 0, 1))
				e.p.CFrame = CFrame.new(e.at + flat / m * push + V(sin(t * 0.8 + i) * 1.5, 0, 0)) * A(0, i, 0)
			end
		end
	end
	-- the hole it leaves: slabs of road standing up round it, and a glowing floor
	local function crater(c: any): (Vector3?, number?, number?) -> ()
		local slabs, glow = inked(c, "MoonSlabs", FIRE_INK, nil, 1), inked(c, "MoonPit", FIRE_INK, FLAME, 0.1)
		local pit, heart = solid(glow, "ball", FLAME), solid(inked(c, "MoonPitHeart", nil, GOLD, 0.1), "ball", GOLD)
		local list: { any } = {}
		for i = 1, 22 do
			local outer = i % 2 == 0
			list[i] = { p = solid(slabs, "box", outer and ROAD or hex("6B6470")), a = i / 22 * pi * 2 + rng:NextNumber(-0.08, 0.08), r = outer and 1 or 0.76, w = rng:NextNumber(0.3, 0.46), h = rng:NextNumber(0.42, 0.72), tilt = rng:NextNumber(0.45, 0.85) }
		end
		return function(at: Vector3?, r: number?, up: number?)
			if not at or not r or not up or up < 0.02 then
				pit.CFrame, heart.CFrame = AWAY, AWAY
				for _, e in list do e.p.CFrame = AWAY end
				return
			end
			pit.Size, pit.CFrame = V(1.75 * r, 0.7, 1.75 * r), CFrame.new(at + V(0, 0.05, 0))
			heart.Size, heart.CFrame = V(1.1 * r, 0.9, 1.1 * r), CFrame.new(at + V(0, 0.1, 0))
			for i, e in list do
				local h = r * e.h * up
				e.p.Size = V(r * e.w, h, r * 0.13)
				e.p.CFrame = CFrame.new(at) * A(0, e.a, 0) * CFrame.new(0, h * 0.3, r * e.r) * A(e.tilt, 0, 0.2 * sin(i * 3))
			end
		end
	end
	function scenes.TwinMeteorFall(c)
		CameraRig.Cap = SHAKE -- also for the moon an awakened hero brings along
		local small, home = c.S, c.pos
		local p, S = begin(c, 2.1)
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local mods = c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
		local R = mods.MeteorRadius or 14
		local split = mods.SplitMeteor or 0
		local GLARE, DUSTY, SECOND = 1.1, 3.4, hit + 1.9 -- ends of the shots. SECOND: METEOR_GAP in HeroPowers
		local z0 = math.max(home.Z, 4)
		local M2 = V(BOSS.X, FLOOR, BOSS.Z + 5)
		local M1 = V(home.X, FLOOR, z0):Lerp(M2, 0.5) -- where the server drops them
		local G = V(clamp(home.X, -9, 9), FLOOR, clamp(home.Z, 12, 24))
		local hide = bricks(c)
		hide(function(at) return at.Z > G.Z - 9 end)
		local first, second, sky, pit = meteor(c), meteor(c), clouds(c, FLOOR + 96), crater(c)
		first(); second(); sky(); pit()
		local gleam, chips = glare(c), embers(c, 24, hex("8D8290"))
		local shade = keep(c, solid(FX.Folder, "tube", NIGHT, 1)) -- what falls on the street before the stone does
		local function shadow(at: Vector3, r: number, dark: number)
			shade.Size, shade.CFrame, shade.Transparency = V(0.12, 2 * r, 2 * r), dark > 0.02 and CFrame.new(at.X, FLOOR + 0.16, at.Z) * A(0, 0, pi / 2) or AWAY, 1 - dark
		end
		local function float(t: number, yaw: number, lean: number?)
			plain(p); folded(p)
			p.rf, p.lf = foot(0.34, -1.5, 0.1, -20), foot(-0.34, -1.42, 0.25, -30)
			p.cf = body(G, yaw, S, 3.4 + 0.25 * sin(t * 2.4), lean or 0)
		end

		-- 1. he leaves the ground; the light leaves the street; and then there are only his eyes
		FX.Mood(hex("C98A92"), -0.34, 0.5, -0.12)
		FX.Sound("sub", 0.5, 1.4); FX.Sound("wind", 0.5, 1, 1.2); FX.Sound("rock", 0.4, 0.8)
		local mid = G + V(0, OrbHero.STAND * S + 3.4, 0)
		local eyeA, lookA = G + V(-7, 12, 27), G + V(0, 4.5, -8)
		local eyeB, lookB = mid + V(-0.9, -0.5, 7.4), mid + V(0, 0.25, 0)
		cut(c, eyeA, lookA, 62, 4)
		run(c, GLARE, function(_, dt, t)
			float(t, pi)
			p.cf -= V(0, 3.4 * S * 0.5 * (1 - out(seg(t, 0, 0.5))), 0)
			local open = seg(t, 0.62, 0.72)
			face(p, open > 0 and "Open" or "Shut", "Smirk")
			if open > 0 and c.once("eyes") then FX.Sound("steel", 1.2, 1.5); FX.Sound("void", 1.2, 0.8); hoop(toLens(mid + V(0, 0.2, 2.4)), 0.8, 7, CRIMSON, 0.3, nil, true) end
			gleam(out(open) * (1 - 0.35 * seg(t, 0.85, 1.1)))
			shadow(M1, lerp(3, 62, smooth(seg(t, 0.02, 0.8))), 0.62 * seg(t, 0, 0.3))
			chips(G, 9, 13, t)
			if every(t, dt, 6) then hoop(G + V(0, 0.3, 0), 1.5, 11, DUST, 0.45) end
			FX.Shake(0.25 + 0.2 * t)
			local e = smooth(seg(t, 0.16, 0.8))
			cam(eyeA:Lerp(eyeB, e), lookA:Lerp(lookB, e), lerp(62, 44, e), lerp(4, -3, e))
		end)

		-- 2. up: the clouds glow, tear, and it comes through
		gleam(0); chips()
		FX.Sound("thunder", 0.45, 1.5); FX.Sound("fireBlast", 0.4, 1.6)
		FX.Mood(hex("E89070"), -0.16, 0.3, 0.1)
		local BIG1, BIG2 = 1.55, 2.3
		local high1 = V(M1.X + 16, FLOOR + 172, M1.Z - 66)
		local rest1 = M1 + V(0, 11 * BIG1 * 0.42, 0)
		local dir1 = (rest1 - high1).Unit
		local function fall1(t: number): Vector3 return high1:Lerp(rest1, seg(t, GLARE, hit) ^ 1.55) end
		local eye2 = V(clamp(G.X - 9, -20, 20), FLOOR + 3, G.Z + 15)
		local low2 = V(M1.X, FLOOR + 14, M1.Z - 20)
		cut(c, eye2, low2, 66, -6)
		run(c, hit, function(_, dt, t)
			float(t, 0, rad(6))
			face(p, "Open", "Smirk")
			local at = fall1(t)
			first(at, dir1, BIG1, t, 1)
			local through = seg(t, GLARE, GLARE + 0.55)
			sky(V(at.X, 0, at.Z), 58 * out(through), t)
			shadow(M1, lerp(62, 20, seg(t, GLARE, hit)), 0.6)
			if at.Y < FLOOR + 118 and c.once("tear") then
				hoop(CFrame.new(at.X, FLOOR + 98, at.Z), 16, 74, FLAME, 0.7, FIRE_INK); hoop(CFrame.new(at.X, FLOOR + 96, at.Z), 10, 52, GOLD, 0.6, nil, true)
				FX.Sound("blastBig", 0.45, 1.7); FX.Shake(1)
			end
			FX.Shake(0.35 + 0.65 * seg(t, GLARE, hit))
			if every(t, dt, 9) then FX.Sound("wind", 0.5 + 0.4 * seg(t, GLARE, hit), 0.8, 0.25) end
			if every(t, dt, 12) then FX.Puffs(V(M1.X, FLOOR + 0.5, M1.Z), 4, 24, 1.2, DUST, 0.4, 1.5) end
			-- the lens tips up after it, and comes down with it
			local tip = smooth(seg(t, GLARE, GLARE + 0.32))
			local want = at:Lerp(V(M1.X, at.Y, M1.Z), 0.25)
			cam(eye2, low2:Lerp(want, tip * 0.86), 66 + 6 * tip, lerp(-6, 4, seg(t, GLARE, hit)))
		end)

		-- 3. one page of ink. Then the street is a hole
		sky()
		local e3, l3 = V(M1.X > 0 and -21 or 21, FLOOR + 14, math.min(M1.Z + 42, 47)), M1 + V(0, 9, 0)
		local function blow(at: Vector3, r: number, big: boolean)
			for i = 1, big and 6 or 4 do
				task.delay((i - 1) * 0.05, function()
					if c.data.Stop then return end
					local color = i % 3 == 1 and GOLD or i % 3 == 2 and CRIMSON or FLAME
					hoop(at + V(0, 0.3 + i * 0.12, 0), 5, r * ((big and 3 or 2.5) - i * 0.28), color, 0.6, i == 1 and FIRE_INK or nil, i % 2 == 0)
					local core = at + V(0, 9, 0)
					hoop(toLens(core + lensFrom(core) * 14), 3, r * ((big and 2 or 1.7) - i * 0.2), color, 0.5, i == 1 and FIRE_INK or nil, true)
				end)
			end
			FX.Burst(at + V(0, 5, 0), "spark", big and 40 or 28, GOLD, CRIMSON, 80, 2.2, 0.75, V(0, 8, 0))
			FX.Rubble(at + V(0, 0.3, 0), big and 14 or 12, r * 1.5, ROAD); FX.Rubble(at + V(0, 0.3, 0), 8, r * 2, hex("6B6470"))
			FX.Puffs(at + V(0, 0.8, 0), big and 16 or 13, r * 1.7, 2.6, DUST, 0.95, 5)
			FX.Sound("blastBig", big and 0.42 or 0.55, 1.9); FX.Sound("rock", 0.45, 1.7); FX.Sound("sub", 0.45, 1.7); FX.Sound("fireBlast", 0.5, 1.3)
		end
		-- the blast itself: thorns of fire out of a dark heart. grow 0..1, then sink 0..1
		local function thorns(count: number): (Vector3?, number?, number?, number?) -> ()
			local dark, warm, hot = inked(c, "MoonBlast", CRIMSON, NIGHT, 0.08), inked(c, "MoonBlastFire", FIRE_INK, FLAME, 0.12), inked(c, "MoonBlastHeart", nil, GOLD, 0.06)
			local veil = loose(c, "ball", FLAME, 0.7)
			local list: { any } = {}
			for i = 1, count do
				local d = spread(count * 2, i)
				list[i] = { p = solid(i % 3 == 0 and dark or i % 3 == 1 and warm or hot, "spike", i % 3 == 0 and NIGHT or i % 3 == 1 and FLAME or GOLD), dir = (d + V(0, 0.12, 0)).Unit, long = rng:NextNumber(0.75, 1.25) * (i % 3 == 2 and 0.72 or 1) }
			end
			return function(at: Vector3?, r: number?, swell: number?, sink: number?)
				local live = at ~= nil and r ~= nil and swell ~= nil and sink ~= nil and sink < 0.98 and swell > 0.02
				if not live then
					veil.CFrame = AWAY
					for _, q in list do q.p.CFrame = AWAY end
					return
				end
				local a, x, s, z = at :: Vector3, r :: number, swell :: number, 1 - (sink :: number)
				veil.Size, veil.CFrame, veil.Transparency = Vector3.one * x * 1.9 * s, CFrame.new(a), 1 - 0.35 * z
				for _, q in list do
					local len = x * 1.35 * q.long * s * (0.35 + 0.65 * z)
					stab(q.p, a + q.dir * x * 0.25 * s, q.dir, len, x * 0.21 * z + 0.05)
				end
			end
		end
		local burst1, burst2 = thorns(44), { thorns(44), split > 0 and thorns(44) or nil }
		first(rest1, dir1, BIG1, hit, 0)
		float(hit, 0)
		cut(c, e3, l3, 66, 6)
		cam(e3, l3, 66, 6)
		page(c, e3, l3, rest1, 74, CREAM, 25)
		hide()
		CameraRig.Cap = 1.25 -- the second is the big one
		CameraRig.Hit(1.2); FX.ImpactFrame(FLAME, 0.4); FX.Shake(1.25)
		shadow(M1, 1, 0)
		blow(M1, R * 1.05, false)
		run(c, DUSTY, function(k, dt, t)
			local T = t - hit
			float(t, 0)
			face(p, "Open", "Smirk")
			first(rest1 - V(0, 2.5 * out(seg(T, 0, 0.12)), 0), dir1, BIG1 * lerp(1, 0.86, seg(T, 0, 0.12)), hit, 0)
			burst1(M1 + V(0, 3, 0), R * 1.15, out(seg(T, 0, 0.16), 4), inn(seg(T, 0.14, 0.5), 2))
			pit(M1, R * 1.12, out(seg(T, 0.02, 0.2), 4))
			if every(t, dt, 7) and T < 0.6 then FX.Puffs(M1 + V(rng:NextNumber(-12, 12), 0.6, rng:NextNumber(-8, 8)), 3, 9, 2, DUST, 0.7, 7) end
			FX.Shake(1.25 * (1 - seg(T, 0.1, 0.7)))
			local e = out(k, 2)
			cam(e3 + V(0, 5, 4) * e, l3 + V(0, 1, 0) * e, 66, lerp(6, 1, e))
		end)

		-- 4. it is quiet. He looks up: there were always two of them
		CameraRig.Trauma = 0
		FX.Mood(hex("B98A96"), -0.2, 0.25, -0.12)
		first(rest1 - V(0, 2.5, 0), dir1, BIG1 * 0.86, hit, 0); burst1()
		hide(function(at) return at.Z > G.Z - 9 end)
		local WHIP = 3.98
		local eyeF, lookF = mid + V(2.1, -1.5, 8.2), mid + V(-0.1, 0.35, 0)
		cut(c, eyeF, lookF, 44, 5)
		FX.Sound("tick", 0.5, 1.4)
		local motes = embers(c, 20, hex("8D8290"))
		run(c, WHIP, function(k, _, t)
			local up = smooth(seg(t, DUSTY + 0.3, DUSTY + 0.48))
			float(t, pi + 0.1, rad(17 * up))
			face(p, t < DUSTY + 0.14 and "Shut" or "Open", up > 0 and "Grin" or "Smirk")
			gleam(sin(pi * seg(t, DUSTY + 0.3, WHIP + 0.2)) ^ 0.7 * 0.8)
			if up > 0 and c.once("look") then FX.Sound("steel", 1.4, 1.3); FX.Sound("void", 0.7, 1.2) end
			motes(G + V(0, 3, 0), 9, 10, t)
			shadow(G + V(0, 0, -10), 80, 0.6 * seg(t, DUSTY + 0.25, WHIP))
			local e = smooth(k)
			cam(eyeF + V(0, -0.5, -1.1) * e, lookF + V(0, 0.8 * up, 0), 44, lerp(5, 0, e))
		end)
		gleam(0); motes()
		local rest2 = M2 + V(0, 8, 0)
		local high2 = V(M2.X - 8, FLOOR + 168, M2.Z - 40)
		local dir2 = (rest2 - high2).Unit
		local BREAK = SECOND - 0.17 -- split, it comes apart over his head
		local function fall2(t: number): Vector3 return high2:Lerp(rest2, seg(t, WHIP - 0.1, SECOND) ^ 1.7) end
		local eye5 = V(clamp(G.X + 8, -20, 20), FLOOR + 4, math.min(G.Z + 14, 44))
		cut(c, eye5, M2 + V(0, 30, 0), 70, -8)
		FX.Sound("thunder", 0.35, 1.7); FX.Sound("blastBig", 0.4, 1.4); FX.Sound("wind", 0.4, 1.5, 0.8); FX.SpeedLines(0.45, GOLD)
		FX.Mood(hex("FF9A78"), -0.12, 0.15, 0.12)
		run(c, SECOND, function(k, dt, t)
			float(t, 0, rad(10))
			face(p, "Open", "Grin")
			local at = fall2(t)
			local apart = out(seg(t, BREAK, SECOND))
			if split > 0 and apart > 0 then
				if c.once("break") then hoop(across(at, dir2), 6, 44, GOLD, 0.3, FIRE_INK, true); spark(at + V(0, 0, 20), 24, CREAM, FLAME); FX.Sound("rock", 0.6, 1.8) end
				first(at + V(split * 1.15 * apart, 0, 0), dir2, BIG2 * 0.66, t, 1)
				second(at - V(split * 1.15 * apart, 0, 0), dir2, BIG2 * 0.66, t + 2, 1)
			else
				second(at, dir2, BIG2, t, 1)
			end
			sky(V(at.X, 0, at.Z), 40 + 45 * k, t)
			shadow(M2, lerp(80, 30, k), 0.62)
			if every(t, dt, 14) then hoop(across(at + dir2 * 20, dir2), 24, 46, floor(t * 14) % 2 == 0 and FLAME or GOLD, 0.24) end
			FX.Shake(0.7 + 0.5 * k)
			-- whipped up to it, then riding down
			cam(eye5, V(at.X, math.max(at.Y - 6, FLOOR + 14), at.Z):Lerp(M2 + V(0, 12, 0), k ^ 3), 70 + 4 * k, lerp(-8, 5, k))
		end)

		-- 5. on top of the first, on top of him
		sky()
		pit()
		local e6, l6 = V(M2.X + 18, FLOOR + 15, M2.Z + 55), M2 + V(0, 13, 0)
		local spots = split > 0 and { M2 + V(split, 0, 0), M2 - V(split, 0, 0) } or { M2 }
		if split > 0 then
			first(spots[1] + V(0, 6, 0), dir2, BIG2 * 0.66, SECOND, 0); second(spots[2] + V(0, 6, 0), dir2, BIG2 * 0.66, SECOND + 2, 0)
		else
			first(); second(rest2, dir2, BIG2, SECOND, 0)
		end
		shadow(M2, 1, 0)
		cut(c, e6, l6, 66, -5)
		cam(e6, l6, 66, -5)
		page(c, e6, l6, M2 + V(0, 9, 0), 62, hex("FFE3B0"), 27)
		hide()
		CameraRig.Cap = SHAKE
		CameraRig.Hit(1.4); FX.ImpactFrame(CRIMSON, 0.5); FX.Flash(GOLD, 0.2, 0.18); FX.Shake(SHAKE)
		FX.Mood(hex("FFB08A"), -0.06, 0.3, 0.05)
		for i, q in spots do task.delay((i - 1) * 0.06, function() if not c.data.Stop then blow(q, split > 0 and R * 0.95 or R * 1.25, true) end end) end
		local pit2 = crater(c)
		local yaw = 0
		watch(c, function(_, t)
			local T = t - SECOND
			local melt = smooth(seg(T, 0.12, 0.62))
			for i, q in spots do
				local draw = split > 0 and i == 1 and first or second
				local size = split > 0 and BIG2 * 0.66 or BIG2
				draw(melt < 0.97 and q + V(0, 6 - 16 * melt, 0) or nil, dir2, size * (1 - 0.35 * melt), SECOND + i, 0)
				burst2[i](q + V(0, 5, 0), split > 0 and R * 1.15 or R * 1.6, out(seg(T, 0, 0.18), 4), inn(seg(T, 0.2, 0.62), 2))
			end
			local close = 1 - smooth(seg(T, 0.75, 1.3))
			pit2(M2, split > 0 and R * 1.35 or R * 1.2, close * out(seg(T, 0.02, 0.2), 4))
			if T > 0.2 and T < 0.7 and every(t, 1 / 60, 8) then FX.Puffs(M2 + V(rng:NextNumber(-16, 16), 1, rng:NextNumber(0, 10)), 3, 10, 2.2, DUST, 0.7, 8) end
			FX.Shake(SHAKE * (1 - seg(T, 0.12, 0.8)))
			plain(p); folded(p)
			p.scale = small
			local down = out(seg(T, 0.45, 0.9))
			p.cf = T > 0.4 and body(home, yaw, small, 3 * (1 - down)) or AWAY
			face(p, "Shut", "Smirk")
			local off = out(seg(T, 0, 0.5))
			settle(seg(T, 0.6, last - SECOND - 0.04), e6 + V(0, 7, 5) * off, l6 - V(0, 2, 0) * off, 66, -5 + 4 * off)
			if T > 0.75 and c.once("calm") then FX.Mood(nil, 0, 0.5) end
		end)
	end

	return scenes
end
