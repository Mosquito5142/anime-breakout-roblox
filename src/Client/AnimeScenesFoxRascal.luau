--!strict
-- The Fox Spirit Rascal: MirrorCloneRush, SpiralBladeBurst and FoxSpiritOrb.
-- A double kneads a ball of wind into his palm; two of them put four blades on it; and the nine-tailed spirit
-- (SpiritFoxRig) swallows the light of the street and spits it at the boss.
-- Flat tones, ink rims and see-through shells on SmoothPlastic: nothing in this file glows by material.
-- SkillShow hands over the kit. What the server does lands at HitAt; the pictures below are timed to that.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local SpiritFoxRig = require(script.Parent:WaitForChild("SpiritFoxRig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local WIND, FOAM, DEEP, SEA_INK = hex("4FD6F5"), hex("D8F8FF"), hex("1C8FC4"), hex("0B2740")
local ORANGE, GOLD, FLAME, FIRE_INK = hex("FF8A1F"), hex("FFD24A"), hex("E03A1A"), hex("2B0A0C")
local NIGHT, VIOLET, CRIMSON, LILAC, PALE = hex("1A0D33"), hex("9B3DFF"), hex("FF4A2A"), hex("C79BFF"), hex("F3E6FF")
local SMOKE, SMOKE_INK, ROAD = hex("F4F2FA"), hex("77708F"), hex("4A4650")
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
		q.Name = "FoxPaint"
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
	-- white cel smoke with an edge: swells at once, curls outwards, and is gone
	local function poof(c: any, at: Vector3, size: number)
		local m, shade = inked(c, "FoxPoof", SMOKE_INK, SMOKE, 0.12), inked(c, "FoxPoofShade", SMOKE_INK, hex("CFCBE2"), 0.12)
		for i = 1, 16 do
			local dir = (spread(16, i) + V(0, 0.15, 0)) * V(1, 0.85, 0.8)
			local dim = i % 3 == 0 -- the shaded side of it
			local d = size * rng:NextNumber(0.34, 0.62)
			local q = solid(dim and shade or m, "ball", dim and hex("CFCBE2") or SMOKE)
			q.Size, q.CFrame = Vector3.one * d * 0.3, CFrame.new(at + dir * size * 0.2)
			FX.Tween(q, 0.09, { Size = Vector3.one * d, CFrame = CFrame.new(at + dir * size * 0.46) }, "Quart")
			task.delay(0.09 + 0.006 * i, function()
				if q.Parent then FX.Tween(q, 0.17, { Size = Vector3.one * 0.05, CFrame = CFrame.new(at + dir * size * 0.95 + V(0, size * 0.22, 0)) }, "Quad", "In") end
			end)
		end
		task.delay(0.4, function() m:Destroy(); shade:Destroy() end)
		hoop(V(at.X, FLOOR + 0.3, at.Z), 1, size * 1.3, SMOKE, 0.3)
		FX.Sound("pop", 0.8, 1.6); FX.Sound("land", 1.5, 0.6)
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

	------------------------------------------------------------------ the hero and his doubles
	local function plain(p: any)
		p.squash, p.point, p.fire = Vector3.one, false, 0
		p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
	end
	local function seal(p: any, t: number)
		local j = sin(t * 30) * 0.02
		p.rh, p.lh = reach(0.2, -0.1 + j, -1.25, 85, 0, 0), reach(-0.2, -0.22 + j, -1.2, 0, 0, -80)
		p.point = true
	end
	local function touch(p: any, right: boolean, at: Vector3, far: number?) -- a hand at a place in the world, as far as an arm goes
		local v = p.cf:PointToObjectSpace(at) / p.scale
		local root = V(right and 0.9 or -0.9, -0.12, -0.05)
		local d = v - root
		local most = far or 1.6
		p[right and "rh" or "lh"] = CFrame.new(d.Magnitude > most and root + d.Unit * most or v)
	end
	local function double(c: any): any
		local g = OrbHero.new("FoxRascal")
		g.puppet = true
		g.model.Name, g.model.Parent = "FoxDouble", nil
		local pose = g.pose
		pose.scale = c.S
		for _, k in { "FlameA", "FlameB", "FlameC" } do
			if g.parts[k] then cel(g.parts[k].part) end
		end
		local a = { rig = g, pose = pose, motion = Motion.new(g, c.data.Color), size = c.S }
		calm(a)
		keep(c, { Destroy = function() a.motion:Destroy(); g:Destroy() end })
		return { pose = pose, rig = g, Show = function(on: boolean)
			local i = table.find(c.crew, a)
			if on and not i then
				g.model.Parent = FX.Folder
				table.insert(c.crew, a)
			elseif not on and i then
				g.model.Parent = nil
				table.remove(c.crew, i)
			end
		end }
	end
	-- fist, or whatever is in it, first
	local function rush(p: any, at: Vector3, to: Vector3, lean: number)
		face(p, "Open", "Open")
		p.cf = CFrame.lookAt(at, to + V(0, 0, 0.001)) * A(lean, 0, 0)
		p.squash = V(0.93, 0.93, 1.14)
		p.rf, p.lf = foot(0.38, -1.3, 0.7, -50), foot(-0.38, -1.2, 0.95, -60)
		p.rh, p.lh = reach(0.36, 0.3, -1.95, 30), reach(-1.25, -0.35, 0.75)
	end
	-- off the boss and home in one somersault
	local function tumble(p: any, from: Vector3, to: Vector3, yaw: number, S: number, k: number, high: number)
		local e = smooth(k)
		local at = from:Lerp(to + V(0, OrbHero.STAND * S, 0), e) + V(0, sin(pi * e) * high, 0)
		plain(p)
		p.cf = CFrame.new(at) * A(0, yaw, 0) * A(pi * 2 * smooth(seg(k, 0.05, 0.85)), 0, 0)
		p.rh, p.lh = reach(1.2, 0.2, -0.5), reach(-1.2, 0.2, -0.5)
		face(p, k > 0.7 and "Happy" or "Open", "Grin")
	end

	------------------------------------------------------------------ the wind
	-- a ball of it: a white heart, bands that race round it every way, and streaks it draws in
	local function gale(c: any): (Vector3?, number?, number?, number?) -> ()
		local shell, flow = inked(c, "FoxWind", SEA_INK, WIND, 0.3), inked(c, "FoxWindBands", SEA_INK, FOAM, 0.2)
		local skin, sea, heart = solid(shell, "ball", WIND), solid(shell, "ball", DEEP), loose(c, "ball", WHITE)
		local haze = { loose(c, "ball", WIND, 0.72), loose(c, "ball", FOAM, 0.86) }
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = WIND, 16, 1.6, false, skin
		local bands: { any }, wash: { any } = {}, {}
		for i = 1, 5 do bands[i] = ribbon(flow, 11, { { FOAM, 1 }, { WHITE, 0.45 } }) end
		for i = 1, 5 do wash[i] = ribbon(flow, 8, { { WIND, 1 }, { WHITE, 0.45 } }) end
		return function(at: Vector3?, d: number?, w: number?, pull: number?)
			light.Enabled = at ~= nil
			if not at or not d or not w or d < 0.08 then
				for _, q in { skin, sea, heart, haze[1], haze[2] } do q.CFrame = AWAY end
				for _, draw in bands do draw() end
				for _, draw in wash do draw() end
				return
			end
			local look = CFrame.lookAt(at, at + lensFrom(at))
			local beat = 1 + 0.03 * sin(w * 41)
			skin.Size, skin.CFrame = Vector3.one * d * 0.92 * beat, CFrame.new(at)
			sea.Size, sea.CFrame = V(0.78, 0.78, 0.3) * d, look * CFrame.new(0.05 * d, -0.05 * d, -0.335 * d)
			heart.Size, heart.CFrame = V(0.46, 0.46, 0.16) * d * beat, look * CFrame.new(0, 0, -0.45 * d)
			for i, q in haze do q.Size, q.CFrame = Vector3.one * d * (1.04 + 0.17 * i + 0.03 * sin(w * 23 + i)), CFrame.new(at) end
			for i, draw in bands do
				if i <= 3 then
					local a0 = -w * 13 + i / 3 * pi * 2
					draw(function(u: number): Vector3
						local x = d * lerp(0.1, 0.49, u)
						return look * V(cos(a0 + u * 3) * x, sin(a0 + u * 3) * x, -math.sqrt(0.262 * d * d - x * x))
					end, 0, 1, d * 0.12)
					continue
				end
				local turn = look * A(i == 4 and 0.3 or -0.35, 0, i == 4 and 0.5 or -0.6) * A(0, w * (11 + i) * (i % 2 == 0 and -1 or 1), 0)
				draw(function(u: number): Vector3
					local a = u * 4.2
					return turn * V(cos(a) * d * 0.64, 0.03 * d * sin(a * 2), sin(a) * d * 0.64)
				end, 0, 1, d * 0.09)
			end
			local p = pull or 0
			for i, draw in wash do
				local a0 = -w * 8 + i / 5 * pi * 2
				local tilt = look * A(pi / 2 - 0.25, 0, 0.3 * sin(i * 2))
				draw(p > 0.03 and function(u: number): Vector3
					local r = d * lerp(0.6 + 1.1 * p, 0.56, u ^ 0.7)
					return tilt * V(cos(a0 + u * 2.4) * r, 0, sin(a0 + u * 2.4) * r)
				end or nil, 0, 1, d * 0.12 * p)
			end
		end
	end
	-- four curved blades round it. plane: normal along Y; grown(i) 0..1 = how far blade i is out
	local function shuriken(c: any): (CFrame?, number?, number?, ((number) -> number)?) -> ()
		local PIECES = 9
		local back, front = inked(c, "FoxBlades", SEA_INK, FOAM, 0.12), inked(c, "FoxBladeEdges", nil, WIND, 0.1)
		local list: { any } = {}
		for i = 1, 4 do
			list[i] = {}
			for j = 1, PIECES do list[i][j] = { solid(back, "box", FOAM), solid(front, "box", WIND) } end
		end
		local rims = { loose(c, "ring", WIND, 0.6), loose(c, "ring", FOAM, 0.8) }
		return function(plane: CFrame?, r: number?, w: number?, grown: ((number) -> number)?)
			if not plane or not r or not w or r < 0.1 then
				for _, e in list do
					for _, q in e do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
				end
				rims[1].CFrame, rims[2].CFrame = AWAY, AWAY
				return
			end
			for i, e in list do
				local g = grown and grown(i) or 1
				local function edge(u: number): Vector3
					local a = -w + i * pi / 2 + 0.62 * u ^ 1.5
					local x = r * lerp(0.2, 1, u)
					return V(cos(a) * x, 0, sin(a) * x)
				end
				for j, q in e do
					if g < 0.05 then q[1].CFrame, q[2].CFrame = AWAY, AWAY continue end
					local p0, p1 = edge((j - 1) / PIECES * g), edge(j / PIECES * g)
					local wide = r * 0.5 * (1 - ((j - 0.5) / PIECES) ^ 1.25) + 0.015 * r
					local at = plane * CFrame.lookAt((p0 + p1) / 2, p1)
					local len = (p1 - p0).Magnitude
					q[1].Size, q[1].CFrame = V(wide, r * 0.05, len * 1.35), at
					q[2].Size, q[2].CFrame = V(wide * 0.36, r * 0.075, len * 1.3), at * CFrame.new(wide * 0.3, 0, 0)
				end
			end
			local all = grown and math.min(grown(1), grown(4)) or 1
			for i, q in rims do
				local x = r * (i == 1 and 1.03 or 0.7) * all
				q.Size, q.CFrame = V(2 * x, 0.6, 2 * x), all > 0.1 and plane * A(0, w * 3, 0) or AWAY
			end
		end
	end
	-- wind that screws itself into something: strands on a widening cone behind the point
	local function screw(c: any, count: number): (Vector3?, Vector3?, number?, number?, number?, number?) -> ()
		local m = inked(c, "FoxScrew", SEA_INK, FOAM, 0.2)
		local strands: { any } = {}
		for i = 1, count do strands[i] = ribbon(m, 12, i % 2 == 0 and { { WIND, 1 }, { WHITE, 0.4 } } or { { FOAM, 1 }, { WIND, 0.35 } }) end
		return function(tip: Vector3?, dir: Vector3?, long: number?, wide: number?, w: number?, thick: number?)
			if not tip or not dir or not long or not wide or not w or not thick then
				for _, draw in strands do draw() end
				return
			end
			local look = CFrame.lookAt(tip, tip + dir)
			for i, draw in strands do
				local a0 = w * 9 + i / count * pi * 2
				draw(function(u: number): Vector3
					local r = wide * (0.12 + u ^ 0.8)
					return look * V(cos(a0 + u * 4.6) * r, sin(a0 + u * 4.6) * r, u * long)
				end, 0, 1, thick)
			end
		end
	end

	------------------------------------------------------------------ Q: a double puts the wind into his hand
	function scenes.MirrorCloneRush(c)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit = c.data.HitAt
		calm(c.crew[1])
		local G = V(clamp(home.X, -13, 15), FLOOR, clamp(home.Z, -4, 28)) -- where there is room for a lens
		local hide = bricks(c)
		hide(function(at) return (at - G).Magnitude < 17 or at.Z > G.Z end)
		local twin, wind, drill = double(c), gale(c), screw(c, 7)
		wind()
		local mark = V(BOSS.X, FLOOR + 7, BOSS.Z + 6.5)
		local fwd, side, yaw = heading(G, mark)
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local palm = mid + V(-2.75, 0.55, 2.55) -- where the ball grows
		local there = G + V(-6.6, 0, 0.9)
		local DONE, GONE = 0.95, 1.15

		-- 1. poof: there are two of him, and four hands on one ball of wind
		FX.Mood(hex("BFD6EA"), -0.12, 0.25, -0.08)
		local eye, look = mid + V(-3.1, 1, 15.2), mid + V(-3, 0.45, 0)
		cut(c, eye, look, 46, -3)
		run(c, DONE, function(k, dt, t)
			plain(p)
			local on = out(seg(t, 0.02, 0.2))
			p.cf = body(G, pi + 0.22, S, 0, rad(-5 * on))
			touch(p, true, palm - V(0, 0.95, 0), 1.75)
			p.lh = reach(-1.25, -0.45, -0.2):Lerp(reach(-0.55, -0.5, -1.25), on)
			face(p, "Open", t < 0.3 and "Smirk" or "Grin")
			if t > 0.06 and c.once("poof") then poof(c, there + V(0, 3, 0), 5.2); twin.Show(true) end
			local q = twin.pose
			plain(q)
			q.cf = body(there, -pi / 2 - 0.42, S, 0, rad(-9))
			face(q, "Open", "Open")
			-- cupped over it, and round and round
			local a, r = t * 15, 1.15 + 0.25 * sin(t * 9)
			touch(q, true, palm + V(cos(a) * r * 0.7, 0.3 + (1.1 + 0.35 * sin(a)) , 0.9), 2.1)
			touch(q, false, palm + V(-cos(a) * r * 0.7, -(0.95 + 0.35 * sin(a)), 1.1), 2.1)
			local grow = seg(t, 0.24, 0.86)
			local d = (0.25 + 2.35 * out(grow, 2)) * (1 + 0.09 * sin(t * 38) * (1 - grow))
			wind(grow > 0 and palm + V(sin(t * 53), cos(t * 47), 0) * 0.07 * (1 - grow) or nil, d, t * 1.4, 1 - 0.55 * grow)
			if grow > 0 and every(t, dt, 9) then
				hoop(toLens(palm), 5.5, 1.4, floor(t * 9) % 2 == 0 and FOAM or WIND, 0.22, nil, true)
				FX.Sound("wind", 1.3 + grow, 0.6, 0.2)
			end
			if grow >= 1 and c.once("ready") then -- it holds
				hoop(toLens(palm), 1, 8, FOAM, 0.35, SEA_INK, true); hoop(V(palm.X, FLOOR + 0.3, palm.Z), 1, 9, WIND, 0.4)
				spark(palm + V(0, 0, 1.6), 4.2, WHITE, DEEP); FX.Sound("chime", 1.2, 1.2); FX.Sound("energyBlast", 1.6, 0.6); FX.Shake(0.5)
			end
			c.rig.swayV += V(0.05, 0, 0.05 * sin(t * 21)) * 260 * math.min(dt, 0.05) * grow
			cam(eye - V(-0.5, 0.3, 2.6) * smooth(k), look + V(0.35, 0.1, 0) * smooth(k), 46, lerp(-3, 2, k))
		end)

		-- 2. and there is one of him
		poof(c, there + V(0, 3, 0), 5.4)
		twin.Show(false)
		local eye2, look2 = eye - V(-0.5, 0.3, 2.6), look + V(0.35, 0.1, 0)
		run(c, GONE, function(k, dt, t)
			plain(p)
			local e = out(k)
			p.cf = body(G, pi + 0.22, S, 0, rad(-5 - 6 * e))
			touch(p, true, palm - V(0, 0.95, 0), 1.75)
			p.lh = reach(-0.55, -0.5, -1.25):Lerp(reach(-1.3, -0.1, 0.2), e)
			face(p, "Open", "Grin")
			wind(palm, 2.6, t * 1.4, 0.45)
			c.rig.swayV += V(0.05, 0, 0.05 * sin(t * 21)) * 260 * math.min(dt, 0.05)
			cam(eye2 + V(1.6, -0.5, -1.4) * e, look2 + V(1.1, 0, 0) * e, 46, 2 + 3 * k)
		end)

		-- 3. low behind him: one breath, and he is at the boss
		hide(function(at) return (at - G):Dot(fwd) < 9 end)
		local GO = lerp(GONE, hit, 0.26)
		local start = mid + V(0, 0.4, 0)
		local dir = (mark - start).Unit
		local close = mark - dir * 3.6
		local function lens(at: Vector3): (Vector3, Vector3)
			local e = at - fwd * 12.5 + side * 6 + V(0, 2.4, 0)
			return V(clamp(e.X, -23, 23), math.max(e.Y, FLOOR + 2.4), e.Z), at + fwd * 7 + V(0, 0.8, 0)
		end
		local e3, l3 = lens(start)
		cut(c, e3, l3, 60, 5)
		run(c, hit, function(_, dt, t)
			local coil = out(seg(t, GONE, GO))
			local go = inn(seg(t, GO, hit), 1.7)
			local at = start:Lerp(close, go)
			if t < GO then
				plain(p)
				p.cf = body(G - fwd * 0.8 * coil, yaw, S, -0.42 * S * coil, rad(-14 * coil))
				p.rf, p.lf = foot(0.5, -1.45 + 0.4 * coil, -0.5), foot(-0.5, -1.45 + 0.4 * coil, 0.6)
				p.rh, p.lh = reach(1.35, -0.35, 0.75), reach(-0.8, 0, -1.2)
				face(p, "Open", "Grin")
			else
				if c.once("go") then
					FX.Sound("lunge", 0.8, 1.6); FX.Sound("wind", 0.8, 1.2, 0.4); FX.SpeedLines(hit - GO, FOAM); FX.Shake(0.9)
					hoop(G + V(0, 0.3, 0), 1.5, 12, FOAM, 0.4, SEA_INK); hoop(across(start, dir), 1, 8, WIND, 0.32, nil, true)
					FX.Puffs(G + V(0, 0.4, 0), 7, 7, 1.3, SMOKE, 0.45, 1.4)
				end
				rush(p, at, mark, rad(-16))
				if every(t, dt, 22) then hoop(across(at, dir), 1.2, 5.5, floor(t * 22) % 2 == 0 and FOAM or WIND, 0.24, nil, true) end
			end
			local h: Vector3 = c.rig:HandWorld().Position
			local ball = t < GO and h + V(0, 1.5, 0) or at + dir * (1.95 * S + 1)
			wind(ball, 2.6 + 1.2 * go, t * 1.7, 0.6)
			drill(t >= GO and ball + dir * 1.5 or nil, -dir, 9 * go + 1, 2.6, t, 0.5)
			local e, l = lens(start:Lerp(close, go * 0.86))
			cam(e, l, 60 + 8 * go, 5 - 8 * go)
		end)

		-- 4. the whole gale goes into the boss
		local e4, l4 = lens(start:Lerp(close, 0.86))
		wind(); hide()
		CameraRig.Hit(1.1); FX.ImpactFrame(WIND, 0.25); FX.Shake(SHAKE)
		FX.Sound("blastBig", 1.15, 1.6); FX.Sound("energyBlast", 0.9, 1.3); FX.Sound("sub", 0.8, 1.2)
		for i = 0, 3 do hoop(across(mark - dir * i * 1.4, dir), 2, 17 - i * 3.2, i % 2 == 0 and FOAM or WIND, 0.42 + i * 0.05, i == 0 and SEA_INK or nil, i % 2 == 1) end
		hoop(V(BOSS.X, FLOOR + 0.4, BOSS.Z + 7), 3, 24, FOAM, 0.55, SEA_INK)
		spark(mark - dir * 2.5, 8, WHITE, DEEP)
		FX.Burst(mark, "spark", 26, WHITE, WIND, 55, 1.7, 0.5); FX.Rubble(V(BOSS.X, FLOOR + 0.1, BOSS.Z + 9), 8, 13, ROAD)
		FX.Puffs(V(BOSS.X, FLOOR + 0.6, BOSS.Z + 8), 9, 16, 1.8, SMOKE, 0.6, 2.4)
		FX.Mood()
		watch(c, function(k, t)
			local T = t - hit
			local fade = 1 - seg(T, 0.06, 0.3)
			drill(fade > 0.05 and mark - dir * 1 or nil, -dir, 6 + 12 * out(seg(T, 0, 0.2)), 3 + 9 * out(seg(T, 0, 0.22)), t * 1.3, 1.5 * fade)
			local back = seg(k, 0.12, 0.94)
			if back <= 0 then rush(p, close, mark, rad(-16)) else tumble(p, close, home, yaw, S, back, 9) end
			settle(seg(k, 0.2, 1), e4, l4, 68, -3)
		end)
	end

	------------------------------------------------------------------ E: three of him, four blades
	function scenes.SpiralBladeBurst(c)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local throw = c.data.HitAt
		calm(c.crew[1])
		local G = V(clamp(home.X, -13, 13), FLOOR, clamp(home.Z, -4, 26))
		local hide = bricks(c)
		hide(function(at) return (at - G).Magnitude < 18 or at.Z > G.Z end)
		local left, right, wind, blades, drill = double(c), double(c), gale(c), shuriken(c), screw(c, 6)
		wind(); blades()
		local mark = V(BOSS.X, FLOOR + 8, BOSS.Z + 7)
		local fwd, side, yaw = heading(G, mark)
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local hub = mid + V(-0.7, 6.4, 0.6)
		local SHAPED = 1.05
		local BOOM = throw + 0.4 -- when the first ring of the server runs out
		local SLAM = BOOM + 0.34
		local face4 = CFrame.lookAt(hub, hub + V(0.12, 0.42, 1)) * A(-pi / 2, 0, 0) -- turned towards the lens
		local spots = { G + V(-5.9, 0, 0.7), G + V(5.6, 0, 0.7) }
		local function out4(t: number): (number) -> number
			return function(i: number): number return out(seg(t, 0.28 + i * 0.13, 0.46 + i * 0.13), 4) end
		end

		-- 1. one feeds the wind, one draws the blades, and he holds it up
		FX.Mood(hex("BFD6EA"), -0.12, 0.25, -0.08)
		local streams = inked(c, "FoxStreams", SEA_INK, FOAM, 0.2)
		local feed: { any } = {}
		for i = 1, 5 do feed[i] = ribbon(streams, 9, { { WIND, 1 }, { WHITE, 0.45 } }) end
		local eye, look = mid + V(0.2, 0.6, 22.5), mid + V(0, 3.6, 0)
		cut(c, eye, look, 47, 3)
		run(c, SHAPED, function(k, dt, t)
			plain(p)
			local on = out(seg(t, 0, 0.18))
			p.cf = body(G, pi, S, 0, rad(4 * on))
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(reach(0.75, 1.62, -0.3, 80), on), reach(-1.28, -0.3, -0.25):Lerp(reach(-1.15, -0.72, 0.1), on)
			face(p, "Open", t > 0.35 and "Open" or "Grin")
			for i, d in { left, right } do
				if t > 0.03 + i * 0.05 and c.once("poof" .. i) then poof(c, spots[i] + V(0, 3, 0), 5); d.Show(true) end
				local q = d.pose
				plain(q)
				q.cf = body(spots[i], pi + (i == 1 and 0.72 or -0.72), S, 0.25 * abs(sin(t * 8 + i)), rad(9))
				face(q, "Open", i == 1 and "Open" or "Grin")
				if i == 1 then
					for h = 0, 1 do touch(q, h == 0, hub + V(-4.2 + h * 0.8, -2 + h * 0.6 + 0.3 * sin(t * 22 + h * 2), 2.6), 2.3) end
				else -- his hand runs down the edge he is drawing
					local n = clamp((t - 0.41) / 0.13, 0, 3.99)
					local a = (n % 1) * 1.6 - 0.8
					touch(q, false, hub + V(3.6, sin(a) * 1.6 - 1.2, 2.4), 2.4)
					touch(q, true, hub + V(4.6, -2.4 - sin(a) * 0.9, 2.4), 2.3)
				end
			end
			local grow = out(seg(t, 0.16, 0.5))
			wind(grow > 0 and hub or nil, 0.3 + 1.9 * grow, t * 1.4, 0)
			local w = t * 9 + 14 * inn(seg(t, 0.7, SHAPED), 2)
			blades(grow > 0.2 and face4 or nil, 4.7, w, out4(t))
			for i = 1, 4 do
				if t > 0.3 + i * 0.13 and c.once("blade" .. i) then
					local a = -w + i * pi / 2 + 0.6
					spark(face4 * V(cos(a) * 3.6, 0.6, sin(a) * 3.6), 2.6, WHITE, DEEP); FX.Sound("steel", 1 + i * 0.14, 1); FX.Sound("swing", 1.1 + i * 0.1, 0.7)
				end
			end
			local from: Vector3 = left.rig:HandWorld().Position
			for i, draw in feed do -- the wind he sends up
				local u0 = (t * 2.6 + i / 5) % 1
				draw(t > 0.25 and function(u: number): Vector3
					return from:Lerp(hub, u) + V(0, sin(u * pi) * (0.5 + i * 0.3), 0) + V(0, cos(u * 8 - t * 20 + i), sin(u * 8 - t * 20 + i)) * 0.45
				end or nil, math.max(0, u0 - 0.45), math.min(1, u0 + 0.1), 0.5)
			end
			if t > 0.82 and c.once("ready") then
				hoop(face4 * CFrame.new(0, -0.6, 0), 2, 9.5, FOAM, 0.35, SEA_INK, true); hoop(G + V(0, 0.3, 0), 2, 15, WIND, 0.45)
				FX.Sound("chime", 0.95, 1.2); FX.Sound("energyBlast", 1.2, 0.8); FX.Shake(0.7)
			end
			if every(t, dt, 8) then FX.Sound("wind", 1 + k, 0.6, 0.2) end
			cam(eye - V(0, 0.9, 2.6) * smooth(k), look + V(0, 0.4, 0) * smooth(k), 47, lerp(3, -2, k))
		end)
		for _, draw in feed do draw() end

		-- 2. two puffs of smoke. He leans back under it, and lets go
		for i, d in { left, right } do poof(c, spots[i] + V(0, 3, 0), 5); d.Show(false) end
		hide(function(at) return (at - G):Dot(fwd) < 10 end)
		local start = mid + V(0, 3.6, 0) + fwd * 3
		local dir = (mark - start).Unit
		local eyeT, lookT = mid - fwd * 13.5 + side * 7.5 + V(0, 0.6, 0), mid + fwd * 5 + V(0, 3, 0)
		local eyeB = mark - fwd * 32 + side * 12 + V(0, 9, 0)
		eyeB = V(clamp(eyeB.X, -23, 23), eyeB.Y, eyeB.Z)
		cut(c, eyeT, lookT, 58, -5)
		local function flat(at: Vector3, tilt: number): CFrame return CFrame.lookAt(at, at + fwd) * A(0, 0, tilt) end
		run(c, BOOM, function(_, dt, t)
			local cock, go = out(seg(t, SHAPED, throw - 0.04)), out(seg(t, throw - 0.04, throw + 0.08), 4)
			plain(p)
			p.cf = body(G - fwd * cock * (1 - go) + fwd * 1.4 * go, yaw - 0.5 * cock * (1 - go) + 0.35 * go, S, 0, rad(16 * cock * (1 - go) - 26 * go))
			p.rh = reach(1, 1.45, 0.55 * cock, 60):Lerp(reach(0.25, 0.1, -1.95, 0), go)
			p.lh = reach(-0.95, 0.35, -1.2):Lerp(reach(-1.3, -0.2, 0.6), go)
			p.rf, p.lf = foot(0.5, -1.45, 0.75), foot(-0.45, -1.45, -0.75)
			face(p, "Open", go > 0 and "Open" or "Grin")
			local f = seg(t, throw, BOOM)
			local held: Vector3 = c.rig:HandWorld().Position + V(0, 1.9, 0)
			local at = f > 0 and start:Lerp(mark, f ^ 1.25) or held
			local r = lerp(4.7, 7, f)
			wind(at, 2.2 + 1.2 * f, t * 1.5, 0)
			blades(flat(at, lerp(0.5, 0.22, f)), r, t * 26, nil)
			if f > 0 then
				if c.once("throw") then
					FX.Sound("lunge", 0.7, 1.7); FX.Sound("slash", 0.8, 1.2); FX.SpeedLines(0.4, FOAM); FX.Shake(1)
					hoop(across(start, dir), 1.5, 12, FOAM, 0.36, SEA_INK); hoop(G + V(0, 0.3, 0), 2, 14, WIND, 0.4)
				end
				hide(function(q) return (q - at):Dot(fwd) < 3 and abs((q - G):Dot(side)) < 6 or (q - G):Dot(fwd) < 10 end)
				if every(t, dt, 20) then
					hoop(across(at, dir), 2, 8, floor(t * 20) % 2 == 0 and FOAM or WIND, 0.26, nil, true)
					FX.Puffs(V(at.X, FLOOR + 0.4, at.Z), 2, 5, 1, SMOKE, 0.35, 1.6)
				end
			end
			local e = smooth(f)
			cam(eyeT:Lerp(eyeB, e), lookT:Lerp(mark - V(0, 2, 0), e), lerp(58, 60, e), -5 + 8 * e)
		end)

		-- 3. it opens into a dome of wind, and he comes straight through
		wind(); blades()
		local x0, z0 = home.X, home.Z -- where the server draws its rings
		local mods = c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
		local R = 13 + (mods.SpiralWiden or 0)
		local N = V(x0 + (BOSS.X - x0) * 0.8, FLOOR, z0 + (BOSS.Z + 5 - z0) * 0.8):Lerp(V(BOSS.X, FLOOR, BOSS.Z + 5), 0.5)
		CameraRig.Hit(0.9); FX.ImpactFrame(WIND, 0.2); FX.Shake(1.2)
		FX.Sound("blastBig", 1.05, 1.6); FX.Sound("wind", 0.6, 1.5, 0.7); FX.Sound("energyBlast", 0.8, 1.2)
		FX.Rubble(N + V(0, 0.1, 0), 10, 15, ROAD); FX.Puffs(N + V(0, 0.5, 0), 12, R * 1.2, 1.9, SMOKE, 0.6, 2.4)
		local domeM = inked(c, "FoxDome", SEA_INK, WIND, 0.75)
		local shell, core = solid(domeM, "ball", WIND, 0.62), loose(c, "ball", FOAM, 0.45)
		local arms: { any }, swirl = {}, inked(c, "FoxDomeWind", SEA_INK, FOAM, 0.15)
		for i = 1, 9 do arms[i] = ribbon(swirl, 14, i % 3 == 0 and { { WIND, 1 }, { WHITE, 0.4 } } or { { FOAM, 1 }, { WIND, 0.3 } }) end
		local function dome(T: number, w: number)
			local swell, sink = out(seg(T, 0, 0.26), 3), inn(seg(T, 0.4, 0.68), 2)
			local r = R * swell * (1 - 0.15 * sink)
			local thin = 1 - sink
			shell.Size, shell.CFrame = V(2, 1.5, 2) * math.max(0.05, r), thin > 0.02 and CFrame.new(N) * A(0, w * 3, 0) or AWAY
			shell.Transparency = 0.62 + 0.38 * sink
			core.Size, core.CFrame = V(2, 1.7, 2) * math.max(0.05, r * 0.42 * thin), thin > 0.02 and CFrame.new(N + V(0, 1, 0)) or AWAY
			for i, draw in arms do -- from the road up to the crown, all turning the same way
				local a0 = w * 7 + i / 9 * pi * 2
				draw(thin > 0.04 and function(u: number): Vector3
					local tall = u * pi * 0.47
					local x = cos(tall) * r * 1.03
					return N + V(cos(a0 + u * 2.7) * x, sin(tall) * r * 0.78, sin(a0 + u * 2.7) * x)
				end or nil, seg(T, 0.3, 0.72) * 0.8, out(seg(T, 0, 0.2)), 1.5 * thin)
			end
			for i = 1, 5 do -- in step with the blows of the server
				if T > (i - 1) * 0.13 and c.once("ring" .. i) then hoop(N + V(0, 0.3 + i * 0.1, 0), 2, (3 + i * 2) * R / 13 * 1.25, i % 2 == 0 and WIND or FOAM, 0.4, i == 5 and SEA_INK or nil) end
			end
		end
		local from2 = mid + fwd * 1.4
		local body2 = V(BOSS.X, FLOOR + 7, BOSS.Z + 9.5)
		local dir2 = (body2 - from2).Unit
		run(c, SLAM, function(_, dt, t)
			dome(t - BOOM, t)
			local go = seg(t, BOOM + 0.05, SLAM) ^ 1.35
			local at = from2:Lerp(body2, go)
			if go > 0 then
				rush(p, at, body2 + dir2 * 5, rad(-14))
				if c.once("dive") then
					FX.Sound("lunge", 1, 1.6); FX.SpeedLines(0.34, GOLD)
					hoop(across(from2, dir2), 1, 9, GOLD, 0.32, FIRE_INK, true); FX.Puffs(G + V(0, 0.4, 0), 6, 7, 1.2, SMOKE, 0.4, 1.4)
				end
				drill(at + dir2 * 5, -dir2, 9, 2.8, t, 0.5)
				if every(t, dt, 24) then hoop(across(at, dir2), 1.4, 5, floor(t * 24) % 2 == 0 and FOAM or GOLD, 0.24, nil, true) end
			end
			cam(eyeB + fwd * 3 * go, mark + V(0, -2 - 0.5 * go, 0), 60 + 3 * go, 3 - 4 * go)
		end)
		drill()
		CameraRig.Hit(1.1); FX.Shake(SHAKE)
		FX.Sound("punch", 0.7, 1.8); FX.Sound("blastBig", 0.95, 1.4); FX.Sound("sub", 0.7, 1.2)
		spark(body2 + dir2 * 2 + V(0, 1, 2), 8, WHITE, FIRE_INK)
		for i = 0, 2 do hoop(across(body2 + dir2 * (2 - i * 1.6), dir2), 2, 15 - i * 3.5, i == 1 and GOLD or FOAM, 0.42 + i * 0.05, i == 0 and SEA_INK or nil, i == 1) end
		FX.Burst(body2, "spark", 22, WHITE, GOLD, 50, 1.6, 0.45)
		hide(); FX.Mood()
		local e3 = eyeB + fwd * 3
		watch(c, function(k, t)
			dome(t - BOOM, t)
			local back = seg(k, 0.12, 0.94)
			if back <= 0 then rush(p, body2, body2 + dir2 * 5, rad(-14)) else tumble(p, body2, home, yaw, S, back, 9) end
			settle(seg(k, 0.2, 1), e3, mark - V(0, 2.5, 0), 63, -1)
		end)
	end

	------------------------------------------------------------------ the spirit's orb: night with cracks of fire in it
	local function beastOrb(c: any): (Vector3?, number?, number?, number?) -> ()
		local shell = inked(c, "FoxOrb", VIOLET, NIGHT, 0.06)
		local cold, hot = inked(c, "FoxOrbCold", nil, VIOLET, 0.1), inked(c, "FoxOrbHot", nil, CRIMSON, 0.1)
		local halo = inked(c, "FoxOrbHalo", hex("0C0418"), VIOLET, 0.25)
		local skin, sheen = solid(shell, "ball", NIGHT), loose(c, "ball", hex("4A2390"), 0.35)
		local haze = { loose(c, "ball", VIOLET, 0.74), loose(c, "ball", CRIMSON, 0.88) }
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = VIOLET, 34, 2.4, false, skin
		local cracks: { any }, rings: { any }, chips: { any } = {}, {}, {}
		for i = 1, 20 do
			local warm = i % 2 == 0
			cracks[i] = { draw = ribbon(warm and hot or cold, 8, warm and { { CRIMSON, 1 }, { hex("FFC46B"), 0.4 } } or { { VIOLET, 1 }, { PALE, 0.4 } }), seed = i * 3.7 }
		end
		for i = 1, 2 do rings[i] = ribbon(halo, 26, i == 2 and { { FLAME, 1 }, { GOLD, 0.4 } } or { { VIOLET, 1 }, { PALE, 0.35 } }, true) end
		for i = 1, 24 do chips[i] = { p = solid(halo, "box", i % 3 == 0 and CRIMSON or NIGHT), a = i / 24 * pi * 2, r = rng:NextNumber(0.72, 1), size = rng:NextNumber(0.03, 0.065) } end
		return function(at: Vector3?, d: number?, w: number?, orbit: number?)
			light.Enabled = at ~= nil
			if not at or not d or not w or d < 0.08 then
				for _, q in { skin, sheen, haze[1], haze[2] } do q.CFrame = AWAY end
				for _, q in cracks do q.draw() end
				for _, draw in rings do draw() end
				for _, q in chips do q.p.CFrame = AWAY end
				return
			end
			local o = orbit or 1
			local look = CFrame.lookAt(at, at + lensFrom(at))
			local beat = 1 + 0.02 * sin(w * 29)
			skin.Size, skin.CFrame = Vector3.one * d * beat, CFrame.new(at)
			sheen.Size, sheen.CFrame = V(0.62, 0.5, 0.16) * d, look * CFrame.new(-0.12 * d, 0.16 * d, -0.44 * d) * A(0, 0, 0.5)
			for i, q in haze do q.Size, q.CFrame = Vector3.one * d * (1.04 + 0.16 * i + 0.03 * sin(w * 17 + i * 2)), CFrame.new(at) end
			local flick = floor(w * 9)
			for i, q in cracks do -- they jump from place to place over the skin that is seen
				local n = flick + floor(q.seed)
				local a0 = i / 20 * pi * 2 + sin(n * 2.3 + i)
				local x0, y0 = cos(a0) * (0.1 + 0.16 * abs(sin(n * 1.7 + i))), sin(a0) * (0.1 + 0.16 * abs(sin(n * 1.7 + i)))
				local a1 = a0 + sin(n * 3.1 + i * 2) * 0.9
				q.draw(function(u: number): Vector3
					local s = floor(u * 8 + 0.5)
					local kick = s > 0 and s < 8 and 0.045 * (s % 2 == 0 and 1 or -1) * (0.6 + 0.4 * sin(s * 2.7 + n * 1.9 + i)) or 0
					local x = (x0 + cos(a1) * u * 0.36 - sin(a1) * kick) * d
					local y = (y0 + sin(a1) * u * 0.36 + cos(a1) * kick) * d
					local far = math.sqrt(x * x + y * y)
					if far > d * 0.485 then x, y = x / far * d * 0.485, y / far * d * 0.485 end
					return look * V(x, y, -math.sqrt(math.max(0.0001, d * d * 0.265 - x * x - y * y)))
				end, 0, 1, d * 0.036)
			end
			for i, draw in rings do
				local tilt = look * A(0, 0, i * 1.05 + 0.4 * sin(w * 0.9 + i)) * A(0.34, w * (i % 2 == 0 and -5 or 6), 0)
				local r = d * (0.62 + i * 0.075) * lerp(1.7, 1, o)
				draw(o > 0.03 and function(u: number): Vector3
					return tilt * V(cos(u * pi * 2) * r, 0.03 * d * sin(u * pi * 10), sin(u * pi * 2) * r)
				end or nil, 0, o, d * 0.028)
			end
			for i, q in chips do
				local a = q.a + w * 3.2
				q.p.Size = V(1, 0.6, 1.4) * d * q.size * math.max(0.02, o)
				q.p.CFrame = CFrame.new(at) * A(0.5, 0, 0.35) * CFrame.new(cos(a) * d * q.r, 0.07 * d * sin(i * 2.2), sin(a) * d * q.r) * A(w * 4 + i, i, 0)
			end
		end
	end
	-- golden fire that stands up round somebody
	local function blaze(c: any, count: number): (Vector3?, number?, number?, number?) -> ()
		local low, high = inked(c, "FoxBlaze", FIRE_INK, ORANGE, 0.25), inked(c, "FoxBlazeHeart", nil, GOLD, 0.15)
		local list: { any } = {}
		for i = 1, count do list[i] = { a = i / count * pi * 2, h = 0.6 + 0.4 * ((i * 0.618) % 1), p = solid(low, "spike", i % 3 == 0 and FLAME or ORANGE), q = solid(high, "spike", GOLD) } end
		return function(at: Vector3?, r: number?, tall: number?, t: number?)
			for i, e in list do
				if not at or not r or not tall or not t or tall < 0.1 then e.p.CFrame, e.q.CFrame = AWAY, AWAY continue end
				local dir = V(cos(e.a + t * 0.9), 0, sin(e.a + t * 0.9))
				local near = seg(dir:Dot(lensFrom(at) * V(1, 0, 1)), -0.1, 0.5) -- low in front of him: his face stays clear
				local h = tall * e.h * lerp(1, 0.22, near) * (1 + 0.16 * sin(t * 21 + i * 2.4))
				local lean = (dir * (0.16 + 0.1 * sin(t * 12 + i * 1.9)) + V(0.12 * sin(t * 14 + i), 1, 0)).Unit
				stab(e.p, at + dir * r, lean, h, r * 0.62); stab(e.q, at + dir * r * 0.97 + lensFrom(at) * r * 0.2, lean, h * 0.62, r * 0.32)
			end
		end
	end

	------------------------------------------------------------------ R
	function scenes.FoxSpiritOrb(c)
		CameraRig.Cap = SHAKE -- also for the blast an awakened hero brings along
		local small, home = c.S, c.pos
		local p, S = begin(c, 2.1)
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local RISE, GATHER, STILL, CHASE = 1.2, 2.8, 3.4, 4.2 -- where a shot ends
		local GLINT, FLY = 3.08, STILL + 0.2
		local LAND = hit + 0.18 -- the server's blast at the boss
		local mods = c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
		local BLAST = mods.FoxBlast or 14

		local G = V(0, FLOOR, clamp(home.Z, 4, 18))
		local Z = 1.3
		local hide = bricks(c)
		hide(function() return true end)
		local fox = SpiritFoxRig.new(FX.Folder)
		keep(c, { Destroy = function() fox:Destroy() end })
		local bomb, fire = beastOrb(c), blaze(c, 14)
		bomb(); fire()
		local w = 0 -- the clock of the scene: it runs slower than the real one, or not at all
		local function puffOfFire(at: Vector3, n: number, wide: number)
			FX.Puffs(at, n, wide, 1.7, hex("FFB45A"), 0.6, 3); FX.Burst(at + V(0, 1, 0), "spark", 20, GOLD, FLAME, 34, 1.8, 0.7, V(0, 14, 0))
		end

		-- 1. fire round him, and what stands up behind him out of the road
		FX.Mood(hex("E8B48C"), -0.2, 0.4, 0.05)
		FX.Sound("fireBlast", 0.7, 1.2); FX.Sound("sub", 0.8, 1)
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local behind = G + V(0, 0, -15.5)
		cut(c, mid + V(0, -0.6, 12), mid + V(0, 0.7, 0), 46, -3)
		run(c, RISE, function(k, dt, t)
			w = t
			plain(p); seal(p, t)
			p.rh, p.lh = p.rh - V(0, 0.55, 0), p.lh - V(0, 0.55, 0)
			local up = out(seg(t, 0.32, 1), 3)
			p.cf = body(G, pi, S, 0.5 * smooth(k))
			face(p, t < 0.4 and "Shut" or "Open", t < 0.4 and "Smirk" or "Open")
			fire(G, 1.35 * S, (3 + 5.5 * out(seg(t, 0.05, 0.4))), t)
			if t > 0.32 then
				if c.once("rise") then
					FX.Sound("blastBig", 0.6, 1.6); FX.Sound("fireBlast", 0.55, 1.5); FX.Shake(1.2)
					for i = 0, 2 do hoop(behind + V(0, 0.3 + i * 0.1, 0), 4, 30 - i * 7, i == 0 and FLAME or i == 1 and ORANGE or GOLD, 0.6 - i * 0.06, i == 0 and FIRE_INK or nil) end
					puffOfFire(behind + V(0, 1, 0), 12, 20); FX.Rubble(behind + V(0, 0.1, 4), 9, 14, ROAD)
				end
				fox:Pose(CFrame.new(behind - V(0, 22 * (1 - up), 0)) * A(0, pi, 0), Z * lerp(0.75, 1, up), w, { jaw = 0.12 + 0.75 * seg(t, 0.85, 1.05), lean = 0.05, fan = lerp(0.1, 1, out(seg(t, 0.5, 1.15), 3)), flare = 1, nod = -0.14 })
				if t > 0.88 and c.once("roar") then
					FX.Sound("rock", 0.4, 1.4); FX.Sound("thunder", 0.5, 1.2); FX.Shake(1)
					for i = 1, 2 do hoop(toLens(fox.muzzle), 2, 14 + i * 7, i == 1 and GOLD or ORANGE, 0.35 + i * 0.08, nil, true) end
				end
			end
			if every(t, dt, 10) then hoop(G + V(0, 0.25, 0), 9, 2, floor(t * 10) % 2 == 0 and ORANGE or GOLD, 0.26) end
			local back = smooth(seg(t, 0.24, 0.95))
			c.rig.swayV += V(0.09, 0, 0.05 * sin(t * 23)) * 400 * math.min(dt, 0.05)
			cam((mid + V(0, -0.6, 12)):Lerp(G + V(5, 2.6, 27), back), (mid + V(0, 0.7, 0)):Lerp(G + V(0, 14, -11), back), lerp(46, 66, back), lerp(-3, 2, k))
		end)
		fire()

		-- 2. down the road now, and he rides on its brow. It opens its jaws, and the light of nine tails runs into them
		local F = G + V(0, 0, 11)
		local how: any = { jaw = 0.2, lean = 0, fan = 1, flare = 0.6, nod = 0, haze = 1 }
		local function ride(seen: boolean)
			plain(p)
			p.scale = 1.55
			local seat = fox.head * CFrame.new(0, 1.62 * 1.42 * Z + 1.5 * 1.55, 0.6)
			p.cf = seen and CFrame.new(seat.Position) * A(0, 0, 0) * A(rad(-14), 0, 0) or AWAY
			p.rf, p.lf = foot(0.55, -1.3, -0.35), foot(-0.55, -1.3, 0.35)
			p.rh, p.lh = reach(0.75, 0.35, -1.5), reach(-1.3, 0.1, 0.3)
			face(p, "Open", "Open")
		end
		local function mouth(d: number): Vector3 return fox.muzzle + V(0, 0.6, -d * 0.52 - 0.6) end
		fox:Pose(CFrame.new(F), Z, w, how)
		local BIG = 8.4
		local beadsCold, beadsHot = inked(c, "FoxBeads", VIOLET, NIGHT, 0.05), inked(c, "FoxBeadsHot", FIRE_INK, CRIMSON, 0.05)
		local beads: { any } = {}
		for i = 1, 54 do
			local warm = i % 3 == 0
			beads[i] = { p = solid(warm and beadsHot or beadsCold, "ball", warm and CRIMSON or i % 3 == 1 and VIOLET or NIGHT), tail = (i - 1) % 9 + 1, off = (i * 0.618) % 1, a = i * 2.4, size = rng:NextNumber(0.45, 1) }
		end
		local threads: { any } = {}
		for i = 1, 9 do threads[i] = ribbon(i % 2 == 0 and beadsHot or beadsCold, 18, i % 2 == 0 and { { CRIMSON, 1 }, { GOLD, 0.35 } } or { { NIGHT, 1 }, { VIOLET, 0.6 } }) end
		local function inflow(goal: Vector3, d: number, power: number)
			for i, q in beads do
				local u = (w * 1.25 + q.off) % 1
				if power < 0.05 then q.p.CFrame = AWAY continue end
				local e = u ^ 1.7
				local from: Vector3 = fox.tips[q.tail]
				local a = q.a + u * 5
				local at = from:Lerp(goal, e) + V(0, sin(u * pi) * 6, 0) + V(cos(a), sin(a), sin(a * 0.7)) * (1 - e) * 2.6
				q.p.Size, q.p.CFrame = Vector3.one * q.size * (1.15 - 0.55 * u) * power, CFrame.new(at)
			end
			for i, draw in threads do
				local from: Vector3 = fox.tips[i]
				local u0 = (w * 0.8 + i * 0.37) % 1
				local a0 = i * 0.7 - w * 4
				draw(power > 0.05 and function(u: number): Vector3
					local r = sin(u * pi) * 3 + d * 0.5 * u ^ 6
					return from:Lerp(goal, u ^ 1.25) + V(0, sin(u * pi) * 5, 0) + V(cos(a0 + u * 9), sin(a0 + u * 9), 0) * r
				end or nil, math.max(0, u0 * 1.5 - 0.5), math.min(1, u0 * 1.5), 0.6 * power)
			end
		end
		FX.Mood(hex("C9A2D8"), -0.26, 0.3, 0.05)
		ride(true)
		how.lean = 0.25
		fox:Pose(CFrame.new(F), Z, w, how)
		local aim2 = F + V(0, 9.5, -14.5)
		local eyeA, eyeC = aim2 + V(19, 1.5, -17), aim2 + V(13.5, -4.6, -17.5)
		cut(c, eyeA + V(2, 2, 2), aim2 + V(0, 2.4, 3), 58, 4)
		FX.Sound("void", 0.6, 1.3, 1.2); FX.Sound("charge", 0.5, 1.2)
		run(c, GATHER, function(k, dt, t)
			w += dt * lerp(1, 0.42, smooth(seg(k, 0.12, 0.4))) -- time thickens
			how.jaw, how.lean = lerp(0.2, 1, out(seg(k, 0.02, 0.3), 3)), lerp(0.25, 0.92, smooth(seg(k, 0, 0.42)))
			how.nod, how.flare = lerp(0, 0.14, smooth(seg(k, 0, 0.4))), 0.6 + 0.4 * k
			fox:Pose(CFrame.new(F), Z, w, how)
			ride(true)
			local grow = seg(k, 0.16, 1)
			local d = BIG * (0.06 + 0.94 * smooth(grow))
			local at = mouth(BIG)
			bomb(grow > 0 and at or nil, d, w * 1.6, out(seg(k, 0.35, 0.7)))
			inflow(at, d, smooth(seg(k, 0.05, 0.25)))
			if every(t, dt, 4) and k > 0.15 then hoop(toLens(at), d * 0.5 + 9, d * 0.5 + 0.5, floor(t * 4) % 2 == 0 and VIOLET or CRIMSON, 0.42, nil, true) end
			if every(t, dt, 5) then FX.Sound("charge", 0.5 + 0.5 * k, 0.8); FX.Sound("zap", 0.7 + 0.4 * k, 0.4) end
			FX.Shake(0.15 + 0.45 * k)
			-- from beside it, down to the road in front of it
			local e = smooth(k)
			cam((eyeA + V(2, 2, 2)):Lerp(eyeC, e), (aim2 + V(0, 2.4, 3)):Lerp(aim2 + V(0, 1.2, -0.5), e), lerp(58, 54, e), lerp(4, -4, e))
		end)

		-- 3. pressed together until nothing moves
		inflow(Vector3.zero, 0, 0)
		FX.Sound("void", 1.3, 1.2, 0.3)
		local TIGHT = 3.3
		for i = 1, 4 do
			task.delay((i - 1) * 0.055, function()
				if not c.data.Stop then hoop(toLens(mouth(BIG)), 12 + i, TIGHT * 0.5, i % 2 == 0 and CRIMSON or LILAC, 0.2, i == 1 and NIGHT or nil, true) end
			end)
		end
		run(c, GLINT, function(k, dt)
			w += dt * 0.42 * (1 - k)
			how.flare = 1 - 0.8 * k
			fox:Pose(CFrame.new(F), Z, w, how); ride(true)
			bomb(mouth(BIG), lerp(BIG, TIGHT, out(k, 3)), w * 1.6, 1)
			FX.Shake(0.4 * (1 - k))
			cam(eyeC + V(0, 0, 1.6) * k, aim2 + V(0, 1.2, -0.5), 54 - 4 * k, -4)
		end)
		CameraRig.Trauma = 0
		local eyeE: Vector3 = fox.eye
		cut(c, eyeE + V(8.5, 0.6, -7.5), eyeE + V(-0.6, -0.5, -1.6), 40, -7)
		local gleam = inked(c, "FoxGlint", FLAME, WHITE, 0)
		local rays: { BasePart } = {}
		for i = 1, 8 do rays[i] = solid(gleam, "spike", WHITE) end
		run(c, STILL, function(k)
			fox:Pose(CFrame.new(F), Z, w, how); ride(true)
			bomb(mouth(BIG), TIGHT, w * 1.6, 1)
			if k > 0.3 and c.once("glint") then
				hoop(toLens(eyeE + lensFrom(eyeE) * 0.7), 0.4, 3.6, GOLD, 0.24, nil, true)
				FX.Sound("steel", 1.7, 1.3); FX.Sound("tick", 0.8, 1.6)
			end
			local shine = sin(pi * clamp((k - 0.25) / 0.75, 0, 1)) ^ 0.6
			local flat = CFrame.lookAt(eyeE, eyeE + lensFrom(eyeE))
			local star = toLens(eyeE + lensFrom(eyeE) * 1.1).Position
			for i, q in rays do
				local a = i * pi / 4 + 0.35 * k
				if shine < 0.05 then q.CFrame = AWAY else stab(q, star, flat:VectorToWorldSpace(V(cos(a), sin(a), 0)), (i % 2 == 0 and 2.7 or 1.1) * shine, 0.42 * shine) end
			end
			cam(eyeE + V(8.5, 0.6, -7.5) * (1 - 0.05 * k), eyeE + V(-0.6, -0.5, -1.6), 40, -7)
		end)

		-- 4. one frame of ink. Then all of it at once
		local start = mouth(TIGHT)
		local eye4, look4 = V(22.5, FLOOR + 6.5, start.Z - 8), start + V(0, 2, 1)
		cut(c, eye4, look4, 64, 4)
		if not GuiService.ReducedMotionEnabled then
			local sheet, blot = inked(c, "FoxPage", nil, hex("FFF1DE"), 0), inked(c, "FoxBlot", nil, NIGHT, 0)
			local wall = solid(sheet, "box", PALE)
			local see = (look4 - eye4).Unit
			local plane = CFrame.lookAt(start + see * 26, eye4)
			wall.Size, wall.CFrame = V(260, 190, 0.5), plane * CFrame.new(0, 0, 2)
			local centre = plane:PointToObjectSpace(eye4 + (start - eye4) * ((plane.Position - eye4):Dot(see) / (start - eye4):Dot(see)))
			for i = 1, 30 do
				local a = i / 30 * pi * 2 + rng:NextNumber(-0.08, 0.08)
				local long = rng:NextNumber(34, 70)
				local q = solid(blot, "spike", NIGHT)
				q.Size = V(rng:NextNumber(2.5, 7.5), long, 0.4)
				q.CFrame = plane * CFrame.new(centre.X, centre.Y, 0) * A(0, 0, a) * CFrame.new(0, -(17 + long / 2), 0)
			end
			fox:Shade(NIGHT, FLAME)
			task.delay(0.15, function() sheet:Destroy(); blot:Destroy(); fox:Shade() end)
		end
		CameraRig.Hit(1.2); FX.ImpactFrame(LILAC, 0.4); FX.Shake(1.2)
		FX.Sound("energyBlast", 0.55, 1.8); FX.Sound("blastBig", 0.7, 1.6); FX.Sound("sub", 0.5, 1.6)

		local target = V(BOSS.X, FLOOR + 9, BOSS.Z + 5)
		local dir = (target - start).Unit
		local fwd, side = heading(start, target)
		local function flight(t: number): (Vector3, number)
			local e = seg(t, FLY, LAND)
			local k = 0.22 * e + 0.78 * e ^ 2.3
			local d = lerp(TIGHT, 9.6, out(seg(t, FLY, FLY + 0.2))) + 2.4 * k
			local at = start:Lerp(target, k)
			return V(at.X, math.max(at.Y, FLOOR + d * 0.46), at.Z), d
		end
		-- the breath behind it: dark in the middle, violet round that, and fire twisted round all of it
		local beamOut, beamIn = inked(c, "FoxBeam", NIGHT, VIOLET, 0.3), inked(c, "FoxBeamHeart", nil, NIGHT, 0.05)
		local tubes = { solid(beamOut, "tube", VIOLET), solid(beamIn, "tube", NIGHT), loose(c, "tube", LILAC, 0.72) }
		local twists: { any } = {}
		for i = 1, 4 do twists[i] = ribbon(beamIn, 20, i % 2 == 0 and { { CRIMSON, 1 }, { GOLD, 0.4 } } or { { VIOLET, 1 }, { PALE, 0.4 } }) end
		local function breath(a: Vector3, b: Vector3, thick: number, t: number)
			local len = (b - a).Magnitude
			if len < 1 or thick < 0.05 then
				for _, q in tubes do q.CFrame = AWAY end
				for _, draw in twists do draw() end
				return
			end
			local look = CFrame.lookAt(a, b)
			for i, q in tubes do
				local x = thick * (({ 1, 0.62, 1.35 })[i]) * (1 + 0.06 * sin(t * 37 + i))
				q.Size, q.CFrame = V(len, x, x), look * CFrame.new(0, 0, -len / 2) * A(0, pi / 2, 0)
			end
			for i, draw in twists do
				local a0 = -t * 16 + i * pi / 2
				draw(function(u: number): Vector3
					local r = thick * 0.6
					return look * V(cos(a0 + u * len * 0.32) * r, sin(a0 + u * len * 0.32) * r, -u * len)
				end, 0, 1, thick * 0.24)
			end
		end
		run(c, CHASE, function(_, dt, t)
			w += dt
			local go = seg(t, FLY, CHASE)
			local kick = out(seg(t, FLY, FLY + 0.12), 4)
			how.jaw, how.lean, how.flare, how.nod = 1, lerp(0.92, 0.6, kick), 0.3 + 0.7 * kick, lerp(0.14, -0.06, kick)
			fox:Pose(CFrame.new(F + V(sin(t * 71), 0, cos(t * 63)) * 0.09 * kick + V(0, 0, 1.6 * kick)), Z, w * 1.4, how); ride(true)
			local at, d = flight(t)
			bomb(at, d, t * 1.6, 1)
			breath(fox.muzzle + V(0, 0.6, 1), at, 4.4 * kick * (t > FLY and 1 or 0), t)
			if t >= FLY and c.once("fire") then
				CameraRig.Hit(1); FX.Shake(SHAKE)
				local plane = across(start, dir)
				hoop(plane, 2, 19, LILAC, 0.5, NIGHT); hoop(plane * CFrame.new(0, 1.5, 0), 1.5, 13, FLAME, 0.42, nil, true); hoop(plane * CFrame.new(0, -2, 0), 1.5, 24, VIOLET, 0.55, nil, true)
				hoop(V(start.X, FLOOR + 0.35, start.Z), 3, 26, ORANGE, 0.55, FIRE_INK)
				FX.Puffs(V(start.X, FLOOR + 0.6, start.Z), 9, 15, 1.7, hex("8F6AA8"), 0.55, 2); FX.Rubble(V(start.X, FLOOR + 0.1, start.Z), 10, 16, ROAD)
				FX.SpeedLines(0.5, LILAC)
				FX.Sound("energyBlast", 0.45, 1.9); FX.Sound("blastBig", 0.55, 1.8); FX.Sound("thunder", 0.6, 1.3)
			end
			if go > 0 and every(t, dt, 13) then hoop(across(at, dir), d * 0.5, d * 1.05, floor(t * 13) % 2 == 0 and VIOLET or FLAME, 0.36, nil, true) end
			if go > 0 then FX.Shake(0.8) end
			cam(eye4 + V(0, 0.8, -3 * go), look4 + dir * 7 * go * go, 64 + 5 * go, 4 - 5 * go)
		end)

		-- 5. after it, down the street
		fox:Pose()
		local function chase(at: Vector3): (Vector3, Vector3)
			local eye = at - fwd * 23 + side * 13.5 + V(0, 9, 0)
			return V(clamp(eye.X, -23, 23), math.max(eye.Y, FLOOR + 9), eye.Z), at + fwd * 5 + V(0, -2, 0)
		end
		-- the road behind it is scorched black, and burns along both edges
		local scar = inked(c, "FoxScar", FLAME, NIGHT, 0.1)
		local band = solid(scar, "box", NIGHT)
		local flames: { any }, edge = {}, inked(c, "FoxScarFire", FIRE_INK, ORANGE, 0.2)
		for i = 1, 40 do flames[i] = { p = solid(edge, "spike", i % 3 == 0 and GOLD or i % 3 == 1 and ORANGE or FLAME), u = (i // 2) / 20, s = i % 2 == 0 and 1 or -1, h = rng:NextNumber(2, 5) } end
		local whole = (target - start).Magnitude
		local floor0 = V(start.X, FLOOR + 0.12, start.Z)
		local acrossRoad = V(-fwd.Z, 0, fwd.X)
		local function scorch(head: number, fade: number, t: number)
			local len = clamp(head, 0, 1) * whole
			band.Size, band.CFrame = V(9.5 * fade + 0.05, 0.1, math.max(0.05, len)), len > 0.5 and fade > 0.03 and CFrame.lookAt(floor0 + fwd * len / 2, floor0 + fwd * len) or AWAY
			for i, q in flames do
				local grow = out(seg(len - q.u * whole, 0, 6)) * fade
				if grow < 0.05 then q.p.CFrame = AWAY continue end
				stab(q.p, floor0 + fwd * q.u * whole + acrossRoad * q.s * 5.2, (V(0, 1, 0) + acrossRoad * q.s * 0.35 - fwd * (0.3 + 0.2 * sin(t * 17 + i))).Unit, q.h * grow * (1 + 0.2 * sin(t * 23 + i * 2)), 1.5)
			end
		end
		local at5 = flight(CHASE)
		local e5, l5 = chase(at5)
		ride(false)
		cut(c, e5, l5, 67, 4)
		FX.SpeedLines(LAND - CHASE, LILAC)
		run(c, LAND, function(k, dt, t)
			ride(false)
			local at, d = flight(t)
			bomb(at, d, t * 1.6, 1)
			breath(start, at, 4.6, t)
			local gone = (at - start):Dot(fwd)
			scorch(gone / whole, 1, t)
			hide(function(q)
				local far = (q - start):Dot(fwd)
				return far < gone + d * 0.35 and abs((q - start):Dot(acrossRoad)) < 8 or far < 4
			end)
			local ground = V(at.X, FLOOR + 0.4, at.Z)
			if every(t, dt, 11) then
				local n = floor(t * 11)
				hoop(across(at, dir), d * 0.55, d * 1.1, n % 2 == 0 and VIOLET or FLAME, 0.38, NIGHT, true)
				hoop(ground, 4, 14, n % 2 == 0 and ORANGE or VIOLET, 0.35)
				FX.Rubble(ground + fwd * 3, 4, 14, n % 2 == 0 and ROAD or NIGHT)
				for s = -1, 1, 2 do FX.Puffs(ground + side * s * 8, 2, 4, 1.1, hex("7A5A94"), 0.42, 2.2) end
				FX.Sound("rock", 0.7 + 0.2 * k, 0.8)
			end
			FX.Shake(0.75 + 0.4 * k)
			local eye, look = chase(at)
			cam(eye, look, 67 + 4 * k, 4 - 3 * k)
		end)

		-- night and fire in one blow, as wide as the server's
		local N = V(BOSS.X, FLOOR, BOSS.Z + 6)
		local core = V(BOSS.X, FLOOR + 10, BOSS.Z + 4)
		bomb(); breath(start, start, 0, 0); hide()
		CameraRig.Hit(1.3); FX.ImpactFrame(LILAC, 0.4); FX.Flash(VIOLET, 0.22, 0.22); FX.Shake(SHAKE); FX.Mood(hex("C49AE8"), -0.08, 0.3, 0)
		FX.Sound("energyBlast", 0.45, 1.9); FX.Sound("blastBig", 0.5, 1.9); FX.Sound("fireBlast", 0.5, 1.6); FX.Sound("sub", 0.45, 1.6)
		FX.Burst(core, "spark", 40, GOLD, VIOLET, 75, 2, 0.7); FX.Rubble(N + V(0, 0.1, 3), 12, 20, ROAD); FX.Rubble(N + V(0, 0.1, 3), 8, 26, NIGHT)
		FX.Puffs(N + V(0, 0.6, 2), 14, 26, 2.4, hex("8A6AA8"), 0.65, 3)
		local dark, warm = inked(c, "FoxBlast", VIOLET, NIGHT, 0.08), inked(c, "FoxBlastFire", FIRE_INK, ORANGE, 0.2)
		local veil = loose(c, "ball", VIOLET, 0.6)
		local crown: { any } = {}
		for i = 1, 28 do crown[i] = { p = solid(i % 2 == 0 and warm or dark, "spike", i % 2 == 0 and (i % 4 == 0 and GOLD or ORANGE) or NIGHT), dir = spread(28, i), long = rng:NextNumber(0.75, 1.25) } end
		local e6, l6 = chase(target)
		local yaw = select(3, heading(home, target))
		watch(c, function(_, t)
			local T = t - LAND
			-- swells, bites into itself, and is gone
			local swell, sink = out(seg(T, 0, 0.2), 4), inn(seg(T, 0.2, 0.54), 2)
			local r = BLAST * 0.88 * swell * (1 - sink)
			local see = lensFrom(core)
			bomb(r > 0.2 and core or nil, r * 1.7, t * 1.6, 1)
			veil.Size, veil.CFrame = Vector3.one * math.max(0.05, r * 2.2), r > 0.1 and CFrame.new(core) or AWAY
			veil.Transparency = 0.6 + 0.35 * sink
			for _, q in crown do
				local len = BLAST * 0.95 * q.long * swell * (1 - sink)
				local d = (q.dir + V(0, 0.15, 0)).Unit
				if len < 0.3 or d:Dot(see) > 0.5 then q.p.CFrame = AWAY else stab(q.p, core + d * r * 0.66, d, len, 3 * (1 - sink) + 0.05) end
			end
			for i = 1, 7 do
				if T > (i - 1) * 0.05 and c.once("blast" .. i) then
					local color = i % 3 == 1 and VIOLET or i % 3 == 2 and ORANGE or LILAC
					hoop(N + V(0, 0.3 + i * 0.12, 0), 5, BLAST * (3.1 - i * 0.3), color, 0.6, i == 1 and NIGHT or nil)
					hoop(toLens(core + see * 15), 3, BLAST * (1.95 - i * 0.18), i % 2 == 0 and FLAME or color, 0.5, i == 1 and NIGHT or nil, true)
				end
			end
			scorch(1, 1 - smooth(seg(T, 0.12, 0.5)), t)
			-- he is back where he was, and rather pleased
			plain(p)
			p.scale = small
			local off = out(seg(T, 0, 0.3))
			local e = smooth(seg(T, 0.24, last - LAND - 0.03))
			if T > 0.3 then
				if c.once("home") then puffOfFire(home + V(0, 1, 0), 6, 5) end
				p.cf = body(home, yaw, small, 1.2 * (1 - out(seg(T, 0.3, 0.55))))
				p.rh, p.lh = reach(0.8, 1.05, -0.7), reach(-1.25, -0.4, -0.1)
				face(p, "Happy", "Grin")
			else
				p.cf = AWAY
			end
			cam((e6 - fwd * 5 * off + V(0, 3 * off, 0)):Lerp(V(0, FLOOR + 61, 50), e), l6:Lerp(V(0, FLOOR, 4), e), lerp(71, 60, e), lerp(1, 0, e))
		end)
	end

	return scenes
end
