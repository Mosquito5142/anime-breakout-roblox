--!strict
-- Soul Wardens. The Snow Dance Soul Maiden: FrostRingDance, GlacierWaveDance and AbsoluteZeroField.
-- A pure white katana with a silk ribbon, six-sided seals of frost, faceted ice that stands up and breaks, and the white
-- robe the frost puts on her. Everything is painted SmoothPlastic with a dark ice-navy outline, nothing glows.
-- AnimeScenes hands over its kit and merges what a call returns; PowerFX borrows Props for the same ice in play.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp = math.rad, math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local WHITE, INK = Color3.new(1, 1, 1), hex("1E3044")
local SNOW, ICE, PALE, RIM, DEEP = hex("EEF9FF"), hex("DDF4FF"), hex("C4ECFF"), hex("8FBED6"), hex("5F93B4")
local ROBE, GLACIER = hex("F4FAFF"), hex("A9D6EC")
local AWAY = CFrame.new(0, -120, 0)
local UP = V(0, 1, 0)
local TAU = pi * 2
local rng = FX.Rng

type Path = (number) -> Vector3
type Bag = { trash: { any } } -- a scene's context, or anything else that destroys its trash when it is done
export type Spire = { at: Vector3, dir: Vector3, h: number, w: number, spin: number }

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function seg(p: number, a: number, b: number): number
	return clamp((p - a) / (b - a), 0, 1)
end
local function out(p: number, k: number?): number
	return 1 - (1 - clamp(p, 0, 1)) ^ (k or 3)
end
local function inn(p: number, k: number?): number
	return clamp(p, 0, 1) ^ (k or 3)
end
local function smooth(p: number): number
	p = clamp(p, 0, 1)
	return p * p * (3 - 2 * p)
end
local function spring(p: number): number -- 0..1, runs a little past the end and comes back
	p = clamp(p, 0, 1)
	return 1 - (1 - p) ^ 3 * cos(p * 7)
end

------------------------------------------------------------------ paint
local function keep(c: Bag, q: any): any
	table.insert(c.trash, q)
	return q
end
local function cel(q: any): any
	q.Material = Enum.Material.SmoothPlastic
	return q
end
-- a group with one outline round all of it; fill = flat paint over the shading, 1 = none
local function inked(c: Bag, name: string, paint: Color3?, fill: number?, ink: Color3?): Model
	local m = keep(c, Instance.new("Model"))
	m.Name, m.Parent = "Snow" .. name, FX.Folder
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.FillTransparency = paint or WHITE, fill or 1
	hl.OutlineColor, hl.OutlineTransparency = ink or INK, 0
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	return m
end
-- box, wedge, ball (stretches), tube (along X); spike is the kit's faceted crystal standing up along +Y
local function solid(m: Instance, shape: string, color: Color3, tr: number?): any
	local q: any
	if shape == "spike" then
		q = Kit:WaitForChild("IceSpike"):Clone()
		q.UsePartColor = true
	elseif shape == "wedge" then
		q = Instance.new("WedgePart")
	else
		q = Instance.new("Part")
		if shape == "tube" then
			q.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
	end
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Transparency, q.Color, q.CFrame = tr or 0, color, AWAY
	cel(q).Parent = m
	return q
end
local function tube(q: any, a: Vector3, b: Vector3, w: number)
	q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
end
-- a sculpture: parts with a size and a place of their own, moved and scaled as one
local function sculpt(m: Instance): ((string, Color3, Vector3, CFrame, number?) -> (), (CFrame?, number?) -> ())
	local bits: { any } = {}
	return function(shape, color, size, cf, tr)
		table.insert(bits, { p = solid(m, shape, color, tr), s = size, o = cf })
	end, function(cf, z)
		for _, b in bits do
			if not cf or not z or z < 0.02 then
				b.p.CFrame = AWAY
			else
				b.p.Size, b.p.CFrame = b.s * z, cf * CFrame.new(b.o.Position * z) * b.o.Rotation
			end
		end
	end
end
local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
	cel(FX.Ring(where, r0, r1, color, t, "FX_Ring"))
end
local function gust(where: Vector3 | CFrame, r: number, t: number) -- the same twice: glacier blue behind, white in front
	local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
	hoop(cf * CFrame.new(0, -0.08, 0), r * 0.16, r * 1.08, RIM, t * 1.1)
	hoop(cf, r * 0.14, r, SNOW, t)
end
-- the frame whose +Y runs along dir
local function along(at: Vector3, dir: Vector3, spin: number?): CFrame
	local side = math.abs(dir.Unit.Y) > 0.99 and V(0, 0, 1) or UP
	return CFrame.lookAt(at, at + dir, side) * A(-pi / 2, 0, 0) * A(0, spin or 0, 0)
end
local function lensAt(): Vector3
	return (CameraRig.Override or (Workspace.CurrentCamera :: Camera).CFrame).Position
end
-- a painted star that turns towards the lens
local function spark(at: Vector3, size: number)
	local d = lensAt() - at
	local flat = CFrame.lookAt(at, at + (d.Magnitude > 0.05 and d or UP)) * A(pi / 2, 0, 0)
	for i, l in { { 1.25, INK }, { 1.05, RIM }, { 0.8, WHITE } } do
		local q = cel(FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
		FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
	end
end

------------------------------------------------------------------ silk and cold air
-- One band along f(u), u0 to u1, thin at both ends: white over a wider blue one. `up` = the way its flat side faces
local function paints(c: Bag): any
	return { edge = inked(c, "Edge", RIM, 0.2, INK), pale = inked(c, "Air", SNOW, 0.15, RIM) }
end
type Band = (Path?, (Vector3 | Path)?, number?, number?, number?, number?) -> ()
local function band(w: any, n: number): Band
	local rows: { any } = {}
	for i = 1, n do rows[i] = { a = solid(w.pale, "box", SNOW), b = solid(w.edge, "box", RIM), r = rng:NextNumber() } end
	local shown = false
	return function(f, up, wide, u0, u1, gone)
		local from, to, x = u0 or 0, u1 or 1, gone or 0
		if not f or not up or not wide or wide < 0.04 or to - from < 0.008 or x >= 0.98 then
			if shown then
				shown = false
				for _, r in rows do r.a.CFrame, r.b.CFrame = AWAY, AWAY end
			end
			return
		end
		shown = true
		local a = f(from)
		for i, r in rows do
			local u = lerp(from, to, i / n)
			local b = f(u)
			local len = (b - a).Magnitude
			local fat = wide * math.max(0.02, sin(pi * ((i - 0.5) / n) ^ 1.3)) ^ 0.75 * (1 - x * 0.75)
			if len < 0.003 or r.r < x or fat < 0.03 then
				r.a.CFrame, r.b.CFrame = AWAY, AWAY
			else
				local dir = (b - a) / len
				local face = typeof(up) == "function" and up(u) or up :: Vector3
				local side = dir:Cross(face)
				side = side.Magnitude > 0.01 and side.Unit or V(1, 0, 0)
				local cf = CFrame.fromMatrix((a + b) / 2, side, (-dir):Cross(side), -dir)
				r.a.Size, r.a.CFrame = V(fat * 0.72, 0.14, len * 1.12), cf
				r.b.Size, r.b.CFrame = V(fat * 1.12 + 0.16, 0.07, len * 1.12 + 0.08), cf
			end
			a = b
		end
	end
end
local function circle(cf: CFrame, r: number): Path -- counter-clockwise seen from cf's top
	return function(u) return cf * V(cos(u * TAU) * r, 0, -sin(u * TAU) * r) end
end
local function coil(cf: CFrame, turns: number, h0: number, h1: number, r0: number, r1: number, spin: number): (Path, Path)
	return function(u)
		local a, r = u * turns * TAU + spin, lerp(r0, r1, u)
		return cf * V(cos(a) * r, lerp(h0, h1, u), -sin(a) * r)
	end, function(u)
		local a = u * turns * TAU + spin
		return cf:VectorToWorldSpace(V(cos(a), 0, -sin(a)))
	end
end

-- snow: six-armed flakes and single petals. fly(where, power) asks where(i, seed) for each one;
-- actor = a pose whose face stays clear
type Where = (number, number) -> (Vector3?, number?)
local function snow(c: Bag, n: number, size: number, actor: any?): (Where?, number?) -> ()
	local m = inked(c, "Flakes", nil, nil, DEEP)
	local list: { any } = {}
	for i = 1, n do
		local q: any = { seed = rng:NextNumber(), s = size * rng:NextNumber(0.65, 1.3), v = V(rng:NextNumber(1, 3), rng:NextNumber(1, 4), rng:NextNumber(1, 3)), arms = {} }
		if i % 3 == 0 then
			q.petal, q.fold = solid(m, "ball", ROBE), solid(m, "ball", PALE)
		else
			for j = 1, 3 do q.arms[j] = solid(m, "box", j == 1 and WHITE or SNOW) end
			q.heart = solid(m, "box", PALE)
		end
		list[i] = q
	end
	return function(where, power)
		local t, lens = os.clock(), lensAt()
		local line = actor and actor.cf.Position - lens or Vector3.zero
		for i, q in list do
			local at, z = nil, 1
			if where then
				local a, b = where(i, q.seed)
				at, z = a, b or 1
			end
			if at and line.Magnitude > 0.1 then -- never between the lens and her face
				local far = (at - lens):Dot(line.Unit)
				if far > 0 and far < line.Magnitude and (lens + line.Unit * far - at).Magnitude < actor.scale * 1.15 * far / line.Magnitude then at = nil end
			end
			if at and (at - lens).Magnitude < 5 then at = nil end -- or right in front of it
			local s = q.s * z * (power or 1)
			if not at or s < 0.05 then
				if q.petal then q.petal.CFrame, q.fold.CFrame = AWAY, AWAY else q.heart.CFrame = AWAY end
				for _, a in q.arms do a.CFrame = AWAY end
				continue
			end
			local cf = CFrame.new(at.X, math.max(FLOOR + 0.15, at.Y), at.Z) * A(t * q.v.X + i, t * q.v.Y + i * 2, t * q.v.Z)
			if q.petal then
				q.petal.Size, q.petal.CFrame = V(0.62, 0.1, 0.95) * s, cf
				q.fold.Size, q.fold.CFrame = V(0.26, 0.13, 0.72) * s, cf * CFrame.new(0.08 * s, 0, 0.06 * s)
			else
				for j, a in q.arms do a.Size, a.CFrame = V(0.13, 0.1 + j * 0.012, 1.05) * s, cf * A(0, j * pi / 3, 0) end
				q.heart.Size, q.heart.CFrame = V(0.36, 0.17, 0.36) * s, cf * A(0, pi / 6, 0)
			end
		end
	end
end
local function around(at: Vector3, r0: number, r1: number, h: number, t: number): Where
	return function(i, seed)
		local k = (t * (0.3 + seed * 0.35) + i * 0.618) % 1
		local a = i * 2.4 + t * (1.6 + seed * 1.8)
		local r = lerp(r0, r1, k) * (0.8 + 0.4 * seed)
		return at + V(cos(a) * r, k * h, -sin(a) * r), sin(pi * k) ^ 0.5
	end
end
-- mist: fat flat puffs that keep to the ground
local function mist(c: Bag, n: number): (Where?, number?) -> ()
	local m = inked(c, "Mist", SNOW, 0.35, PALE)
	local src = Kit:WaitForChild("Puff") :: BasePart
	local list: { any } = {}
	for i = 1, n do
		local q = src:Clone() :: any
		q.TextureID, q.Color, q.CFrame = "", i % 3 == 0 and ICE or SNOW, AWAY
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		cel(q).Parent = m
		list[i] = { p = q, seed = rng:NextNumber() }
	end
	return function(where, power)
		local t, lens = os.clock(), lensAt()
		for i, q in list do
			local at, z = nil, 1
			if where then
				local a, b = where(i, q.seed)
				at, z = a, b or 1
			end
			z *= power or 1
			if not at or z < 0.05 or (at - lens).Magnitude < 5 + z then
				q.p.CFrame = AWAY
			else
				q.p.Size = src.Size * V(1.25, 0.62, 1.25) * z
				q.p.CFrame = CFrame.new(at) * A(0, i * 2.1 + t * 0.4 * (i % 2 == 0 and 1 or -1), 0)
			end
		end
	end
end
-- glitter: sparkling powder thrown out of a box of air
local function powder(c: Bag, size: Vector3, grain: number, life: number): (Vector3, number, number) -> ()
	local q = solid(FX.Folder, "box", SNOW, 1)
	keep(c, q)
	q.Name, q.Size = "SnowPowder", size
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission, e.LightInfluence = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(WHITE, PALE), 0.35, 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, grain * 0.4), NumberSequenceKeypoint.new(0.2, grain), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime, e.Rate, e.Drag, e.SpreadAngle = NumberRange.new(life * 0.5, life), 0, 2.5, Vector2.new(180, 180)
	e.Acceleration, e.Rotation, e.RotSpeed = V(0, -9, 0), NumberRange.new(0, 360), NumberRange.new(-120, 120)
	e.Shape, e.ShapeStyle, e.Parent = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume, q
	return function(at, count, speed)
		q.CFrame, e.Speed = CFrame.new(at), NumberRange.new(speed * 0.3, speed)
		e:Emit(count)
	end
end

------------------------------------------------------------------ ice
local function spire(at: Vector3, h: number, w: number, lean: Vector3?): Spire
	return { at = at, dir = (UP + (lean or Vector3.zero)).Unit, h = h, w = w, spin = rng:NextNumber(0, TAU) }
end
-- n crystals in three outlined groups, so neighbours keep an edge between them. draw(i, spire, k): k = how far it has grown;
-- fill = flat paint for ice that stands up out of the street lights
local function crystals(c: Bag, n: number, fill: number?): (number, Spire?, number?) -> ()
	local groups = { inked(c, "Ice", PALE, fill), inked(c, "Ice", PALE, fill), inked(c, "Ice", PALE, fill) }
	local list: { any } = {}
	for i = 1, n do
		local m = groups[i % 3 + 1]
		list[i] = { solid(m, "spike", PALE), solid(m, "spike", i % 2 == 0 and ICE or GLACIER), solid(m, "spike", RIM), on = false }
	end
	return function(i, s, k)
		local q = list[i]
		if not s or not k or k < 0.03 then
			if q.on then
				q.on = false
				for j = 1, 3 do q[j].CFrame = AWAY end
			end
			return
		end
		q.on = true
		local h, w = s.h * k, s.w * (0.35 + 0.65 * math.min(1.1, k))
		local foot = along(s.at, s.dir, s.spin)
		q[1].Size, q[1].CFrame = V(w, h, w), foot * CFrame.new(0, h * 0.36, 0)
		q[2].Size, q[2].CFrame = V(w * 0.9, h * 0.86, w * 0.9), foot * A(0, pi / 4, 0) * CFrame.new(0, h * 0.31, 0)
		q[3].Size, q[3].CFrame = V(w * 1.3, h * 0.42, w * 1.3), foot * A(0, 0.4, 0) * CFrame.new(0, h * 0.1, 0)
	end
end
-- splinters: load(list) says what they come from, draw(T, life) throws them
local function shards(c: Bag, n: number): (({ Spire }, number) -> (), (number?, number?) -> ())
	local m = inked(c, "Shards")
	local list: { any } = {}
	for i = 1, n do list[i] = { p = solid(m, "spike", i % 3 == 0 and WHITE or i % 3 == 1 and ICE or PALE) } end
	return function(from, power)
		for i, q in list do
			local s = from[(i - 1) % #from + 1]
			local a = rng:NextNumber(0, TAU)
			local u = rng:NextNumber(0.05, 0.75)
			q.at = s.at + s.dir * s.h * u
			q.v = V(cos(a) * power * rng:NextNumber(0.4, 1), power * rng:NextNumber(0.1, 0.9), sin(a) * power * rng:NextNumber(0.4, 1))
			local z = clamp(s.w * rng:NextNumber(0.3, 0.6), 0.35, 3.2)
			q.size, q.spin = V(z * 0.55, z * rng:NextNumber(1.3, 2.2), z * 0.4), V(rng:NextNumber(4, 12), i, rng:NextNumber(3, 10))
		end
	end, function(T, life)
		for _, q in list do
			local k = T and life and T / life or 1
			if k >= 1 or not q.at or not T then
				q.p.CFrame = AWAY
			else
				local far = (1 - math.exp(-T * 4)) / 4
				local at = q.at + q.v * far - V(0, 26 * T * T, 0)
				q.p.Size = q.size * (1 - k * k)
				q.p.CFrame = CFrame.new(at.X, math.max(FLOOR + 0.2, at.Y), at.Z) * A(q.spin.X * T, q.spin.Y, q.spin.Z * T)
			end
		end
	end
end

-- a seal of frost lying on the street: three six-sided rings, and a snow crystal growing out of the middle.
-- draw(cf, r, open, gone, spin)
local function seal(c: Bag, thick: number?): (CFrame?, number?, number?, number?, number?) -> ()
	local fat = thick or 1
	local white, blue = inked(c, "Seal", SNOW, 0.15, RIM), inked(c, "SealEdge", RIM, 0.2, INK)
	local rings: { any } = {}
	for i, d in { { 1, 0.5, 0 }, { 0.7, 0.3, 1 }, { 0.36, 0.36, 0 } } do
		rings[i] = { r = d[1], w = d[2], turn = d[3], sides = {} }
		for j = 1, 6 do rings[i].sides[j] = { solid(white, "box", SNOW), solid(blue, "box", RIM) } end
	end
	local arms: { any } = {}
	for i = 1, 6 do
		arms[i] = { solid(white, "box", WHITE), solid(blue, "box", RIM), solid(white, "box", ICE), solid(blue, "box", DEEP), branches = {} }
		for j = 1, 4 do arms[i].branches[j] = solid(white, "box", SNOW) end
	end
	local on = false
	return function(cf, r, open, gone, spin)
		local x = gone or 0
		if not cf or not r or not open or open < 0.02 or x >= 0.98 then
			if on then
				on = false
				for _, g in rings do
					for _, q in g.sides do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
				end
				for _, q in arms do
					for j = 1, 4 do q[j].CFrame, q.branches[j].CFrame = AWAY, AWAY end
				end
			end
			return
		end
		on = true
		local thin = fat * (1 - x)
		for i, g in rings do
			local R = r * g.r * out(seg(open, 0.12 * (i - 1), 0.7 + 0.12 * (i - 1)), 3)
			local base = cf * A(0, (spin or 0) * (i % 2 == 0 and -1 or 1) + g.turn * pi / 6, 0)
			for j, q in g.sides do
				local o = base * A(0, j * pi / 3, 0) * CFrame.new(0, 0, -R * 0.866)
				local w = g.w * thin
				q[1].Size, q[1].CFrame = V(math.max(0.05, R), 0.12, math.max(0.03, w)), o
				q[2].Size, q[2].CFrame = V(math.max(0.05, R + w * 1.2), 0.06, math.max(0.03, w * 1.9 + 0.1)), o * CFrame.new(0, -0.04, 0)
			end
		end
		local L = r * 0.94 * out(seg(open, 0.1, 1), 2)
		for j, q in arms do
			local o = cf * A(0, (spin or 0) + j * pi / 3 + pi / 6, 0)
			local w = 0.3 * thin
			q[1].Size, q[1].CFrame = V(math.max(0.03, w), 0.14, math.max(0.05, L * 0.86)), o * CFrame.new(0, 0.01, -L * 0.43)
			q[2].Size, q[2].CFrame = V(math.max(0.03, w * 1.9 + 0.1), 0.05, math.max(0.05, L * 0.88)), o * CFrame.new(0, -0.05, -L * 0.44)
			local z = math.max(0.05, 1.5 * thin * math.min(1, r / 9) * seg(open, 0.5, 0.9))
			q[3].Size, q[3].CFrame = V(z * 0.62, 0.2, z * 0.62), o * CFrame.new(0, 0.02, -L) * A(0, pi / 4, 0)
			q[4].Size, q[4].CFrame = V(z, 0.08, z), o * CFrame.new(0, -0.03, -L) * A(0, pi / 4, 0)
			for n, b in q.branches do
				local far, side = n <= 2 and 0.52 or 0.76, n % 2 == 0 and 1 or -1
				local len = math.max(0.05, r * (n <= 2 and 0.24 or 0.16) * seg(open, far, far + 0.24))
				b.Size, b.CFrame = V(math.max(0.03, w * 0.85), 0.13, len), o * CFrame.new(0, 0, -L * far) * A(0, side * 0.95, 0) * CFrame.new(0, 0, -len / 2)
			end
		end
	end
end

------------------------------------------------------------------ the katana: all white, a snow flower for a guard, silk at the pommel
-- In body radii: the grip is the origin, the blade runs along -Z with its edge to -Y. draw(cf, z, wind, frost)
local TIP = 2.72 -- from the grip to the point
local POMMEL = 0.6
local function katana(c: Bag): (CFrame?, number?, Vector3?, number?) -> ()
	local m = inked(c, "Katana")
	local add, draw = sculpt(m)
	local N, L = 7, TIP - 0.4 - 0.34
	local function bow(u: number): number return 0.15 * u * u end -- how far the blade has curved back
	for i = 1, N do
		local a, b = (i - 1) / N, i / N
		local p, q = V(0, bow(a), -0.36 - L * a), V(0, bow(b), -0.36 - L * b)
		local cf = CFrame.lookAt((p + q) / 2, q)
		local len = (q - p).Magnitude * 1.03
		add("box", WHITE, V(0.052, 0.17, len), cf)
		add("box", PALE, V(0.06, 0.035, len), cf * CFrame.new(0, 0.074, 0)) -- the back
		add("box", ICE, V(0.058, 0.02, len), cf * CFrame.new(0, -0.03, 0)) -- the temper line
	end
	add("wedge", WHITE, V(0.052, 0.17, 0.34), CFrame.lookAt(V(0, 0.15, -0.36 - L), V(0, 0.27, -1.36 - L)) * CFrame.new(0, 0, -0.17) * A(0, 0, pi))
	-- the guard: six petals on a ring
	add("tube", RIM, V(0.05, 0.3, 0.3), CFrame.new(0, 0, -0.31) * A(0, pi / 2, 0))
	for i = 1, 6 do
		local o = CFrame.new(0, 0, -0.33) * A(0, 0, i * pi / 3)
		add("ball", ROBE, V(0.19, 0.25, 0.07), o * CFrame.new(0, 0.17, 0))
		add("box", RIM, V(0.022, 0.15, 0.08), o * CFrame.new(0, 0.15, 0))
	end
	add("ball", PALE, V(0.16, 0.16, 0.1), CFrame.new(0, 0, -0.34))
	add("tube", ICE, V(0.09, 0.17, 0.13), CFrame.new(0, 0, -0.25) * A(0, pi / 2, 0))
	-- the hilt: white silk over pale blue
	add("tube", ROBE, V(0.78, 0.14, 0.12), CFrame.new(0, 0, 0.18) * A(0, pi / 2, 0))
	for i = 0, 4 do
		for s = -1, 1, 2 do add("box", RIM, V(0.03, 0.09, 0.05), CFrame.new(s * 0.055, 0, -0.1 + i * 0.14) * A(pi / 4, 0, 0)) end
	end
	add("tube", ICE, V(0.07, 0.17, 0.15), CFrame.new(0, 0, POMMEL - 0.03) * A(0, pi / 2, 0))
	add("ball", WHITE, V(0.13, 0.13, 0.13), CFrame.new(0, 0, POMMEL + 0.03))

	-- the ribbon: two tails that hang, drag and flutter by themselves
	local silk = inked(c, "Ribbon", ROBE, 0.45)
	local tails: { any } = {}
	for i = 1, 2 do
		local tail: any = { n = i == 1 and 13 or 9, now = {}, old = {}, bits = {}, i = i }
		for j = 1, tail.n do tail.bits[j] = { solid(silk, "box", ROBE), solid(silk, "box", j == tail.n and RIM or ICE) } end
		tails[i] = tail
	end
	local last: number? = nil
	local frost: { any } = {}
	local cold = inked(c, "BladeIce")
	for i = 1, 9 do frost[i] = { solid(cold, "spike", i % 2 == 0 and WHITE or ICE), solid(cold, "spike", RIM), u = i / 9, a = i * 2.4, s = rng:NextNumber(0.7, 1.25) } end

	return function(cf, z, wind, iced)
		draw(cf, z)
		if not cf or not z or z < 0.02 then
			last = nil
			for _, t in tails do
				for _, b in t.bits do b[1].CFrame, b[2].CFrame = AWAY, AWAY end
			end
			for _, q in frost do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
			return
		end
		local clock = os.clock()
		local dt = last and clamp(clock - last, 1 / 240, 1 / 25) or 1 / 60
		local knot = cf * V(0, 0, (POMMEL + 0.04) * z)
		local blow = wind or Vector3.zero
		for _, t in tails do
			local step = 0.2 * z
			local fresh = not last or (knot - t.now[1]).Magnitude > 7 -- a cut: the silk comes along as it was
			if fresh then
				local by = last and knot - t.now[1] or nil
				for j = 1, t.n + 1 do
					t.now[j] = by and t.now[j] + by or knot + (cf.LookVector * -0.6 - UP * 0.4) * step * (j - 1)
					t.old[j] = t.now[j]
				end
			end
			t.now[1] = knot
			local side = blow.Magnitude > 0.1 and blow:Cross(UP) or cf.RightVector
			side = side.Magnitude > 0.01 and side.Unit or V(1, 0, 0)
			for j = 2, t.n + 1 do
				local wave = sin(clock * 9 - j * 0.75 + t.i * 1.7)
				local push = blow * (0.75 + 0.35 * sin(clock * 3.1 + t.i)) + (side * wave + UP * 0.5 * cos(clock * 7 - j * 0.6 + t.i)) * 26
				local now = t.now[j]
				t.now[j] = now + (now - t.old[j]) * 0.93 + (push - V(0, 22, 0)) * dt * dt
				t.old[j] = now
			end
			for _ = 1, 3 do
				for j = 2, t.n + 1 do
					local a, b = t.now[j - 1], t.now[j]
					local d = b - a
					local over = d.Magnitude - step
					if d.Magnitude > 0.001 then
						local fix = d.Unit * over
						if j == 2 then t.now[j] = b - fix else t.now[j - 1], t.now[j] = a + fix * 0.3, b - fix * 0.7 end
					end
					if t.now[j].Y < FLOOR + 0.3 then t.now[j] = V(t.now[j].X, FLOOR + 0.3, t.now[j].Z) end
				end
			end
			for j, q in t.bits do
				local a, b = t.now[j], t.now[j + 1]
				local dir = b - a
				dir = dir.Magnitude > 0.001 and dir.Unit or -UP
				local flat = dir:Cross(side:Lerp(UP, 0.35))
				local x = flat.Magnitude > 0.05 and flat.Unit or V(1, 0, 0)
				local o = CFrame.fromMatrix((a + b) / 2, x, (-dir):Cross(x), -dir)
				local w = (t.i == 1 and 0.2 or 0.15) * z * (0.75 + 0.45 * j / t.n)
				q[1].Size, q[1].CFrame = V(w, 0.035 * z, step * 1.14), o
				q[2].Size, q[2].CFrame = V(w * 0.4, 0.05 * z, step * 1.14), o * CFrame.new(w * 0.3, 0, 0)
			end
		end
		last = clock
		for _, q in frost do -- crystals on the steel, from the point to the hand
			local k = spring(seg((iced or 0) * 1.35, q.u, q.u + 0.35)) * q.s
			if (iced or 0) < 0.02 or k < 0.05 then
				q[1].CFrame, q[2].CFrame = AWAY, AWAY
			else
				local o = cf * CFrame.new(V(0, 0.15 * (1 - q.u) ^ 2, -TIP + 0.2 + q.u * (TIP - 0.6)) * z) * A(0, 0, q.a) * A(0.5, 0, 0)
				local h = 0.36 * k * z
				q[1].Size, q[1].CFrame = V(0.12 * k * z, h, 0.12 * k * z), o * CFrame.new(0, h * 0.36, 0)
				q[2].Size, q[2].CFrame = V(0.15 * k * z, h * 0.45, 0.15 * k * z), o * CFrame.new(0, h * 0.1, 0)
			end
		end
	end
end

------------------------------------------------------------------ the white robe the frost puts on her, measured in body radii
local LOW, HIGH = -1.7, 1.45 -- how far the frost has climbed: nothing, everything
local function onHead(az: number, el: number, r: number): Vector3
	local a, e = rad(az), rad(el)
	return V(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * r
end
-- draw(rig, pose, level)
local function veil(c: Bag, rig: any): (any, number) -> ()
	local cloth, trim = inked(c, "Robe", ROBE, 0.62), inked(c, "RobeIce")
	local bits: { any } = {} -- { part, size, place on the body, height the frost reaches it at }
	local function put(m: Model, shape: string, color: Color3, size: Vector3, cf: CFrame, at: number?)
		table.insert(bits, { p = solid(m, shape, color), s = size, o = cf, y = at or cf.Position.Y })
	end
	local function round(a: number, y: number, r: number, tilt: number): CFrame
		return CFrame.new(0, y, 0) * A(0, a, 0) * CFrame.new(0, 0, -r) * A(tilt, 0, 0)
	end
	-- the skirt: two rows of folds, a hem of glacier blue, a crest on every other fold
	for i = 1, 18 do
		local a = i / 18 * TAU
		put(cloth, "box", i % 2 == 0 and ROBE or ICE, V(0.44, 0.56, 0.1), round(a, -0.8, 1.13, 0.34), -0.95)
		local low = round(a + pi / 18, -1.16, 1.3, 0.42)
		put(cloth, "box", i % 2 == 0 and ICE or ROBE, V(0.52, 0.52, 0.1), low, -1.4)
		put(trim, "box", RIM, V(0.54, 0.085, 0.13), low * CFrame.new(0, -0.25, 0), -1.5)
		if i % 2 == 0 then
			for j = 1, 3 do put(trim, "box", RIM, V(0.03, 0.2, 0.03), low * CFrame.new(0, -0.02, -0.06) * A(0, 0, j * pi / 3), -1.2) end
		end
		put(trim, "box", PALE, V(0.42, 0.15, 0.12), round(a, -0.58, 1.09, 0.1), -0.6) -- the sash
	end
	put(trim, "box", RIM, V(0.9, 0.05, 0.05), round(0, -0.58, 1.17, 0.1), -0.5)
	-- the collar, left over right, and what hangs from the knot
	for s = -1, 1, 2 do
		local a, b = V(s * 0.78, -0.42, -0.9), V(s * -0.1, -0.68, -1.2)
		put(cloth, "box", s == 1 and ICE or ROBE, V(0.2, 0.07, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, s * 0.02, 0), -0.4)
		put(trim, "box", RIM, V(0.045, 0.09, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) * CFrame.new(s * -0.09, s * 0.02, 0), -0.38)
		put(cloth, "box", ROBE, V(0.13, 0.62, 0.05), CFrame.new(s * 0.1, -0.92, -1.29) * A(0.34, 0, s * 0.12), -0.8)
		put(trim, "box", RIM, V(0.13, 0.06, 0.07), CFrame.new(s * 0.14, -1.2, -1.4) * A(0.34, 0, s * 0.12), -1.1)
	end
	put(trim, "spike", WHITE, V(0.16, 0.3, 0.12), CFrame.new(0, -0.6, -1.22), -0.5)
	-- the mantle: petals of ice standing off her shoulders and round her back
	for i = -7, 7 do
		if math.abs(i) >= 2 then
			local a = i / 7 * 2.9
			local long = 0.5 + 0.22 * math.abs(i) / 7
			put(trim, "spike", i % 2 == 0 and SNOW or PALE, V(0.3, long, 0.12), CFrame.new(0, -0.4, 0) * A(0, -a, 0) * CFrame.new(0, 0, -1.1) * A(-0.75, 0, 0) * CFrame.new(0, long * 0.3, 0), -0.25)
		end
	end
	-- the bow on her back
	for s = -1, 1, 2 do
		put(cloth, "ball", ROBE, V(0.72, 0.46, 0.2), CFrame.new(s * 0.36, -0.5, 1.28) * A(0, 0, s * 0.35), -0.4)
		put(cloth, "ball", PALE, V(0.4, 0.22, 0.24), CFrame.new(s * 0.36, -0.5, 1.29) * A(0, 0, s * 0.35), -0.4)
	end
	put(cloth, "ball", ICE, V(0.26, 0.3, 0.26), CFrame.new(0, -0.55, 1.3), -0.4)
	-- a snow crystal in her hair
	local pin = CFrame.new(onHead(-58, 34, 1.32))
	pin = CFrame.lookAt(pin.Position, pin.Position * 2)
	for j = 1, 3 do put(trim, "box", j == 1 and WHITE or SNOW, V(0.07, 0.56, 0.07), pin * A(0, 0, j * pi / 3), 0.75) end
	put(trim, "spike", RIM, V(0.17, 0.2, 0.16), pin * CFrame.new(0, 0, -0.04), 0.75)

	-- the parts that move: sleeves to the wrist with a long fall of cloth, and the train
	local sleeves: { any } = {}
	for s = 1, 2 do
		sleeves[s] = { solid(cloth, "tube", ROBE), solid(cloth, "tube", ICE), solid(trim, "tube", RIM), solid(cloth, "box", ROBE), solid(cloth, "box", ICE), solid(trim, "box", RIM), solid(cloth, "tube", ROBE) }
	end
	local train: { any } = {}
	for i = 1, 3 do
		train[i] = {}
		for j = 1, 8 do train[i][j] = { solid(cloth, "box", (i + j) % 2 == 0 and ROBE or SNOW), solid(trim, "box", RIM) } end
	end
	-- the line of frost itself
	local edge: { any } = {}
	for i = 1, 16 do edge[i] = { solid(trim, "spike", i % 2 == 0 and WHITE or ICE), rng:NextNumber(0.7, 1.4) } end

	local hair: any, src: any = nil, rig.parts.Hair
	if src then
		hair = keep(c, src.part:Clone())
		hair.Name, hair.TextureID, hair.Color, hair.Transparency, hair.CastShadow = "SnowHair", "", hex("E4F3FC"), 1, false
		cel(hair).Parent = cloth
	end
	local worn = false
	local function away()
		for _, b in bits do b.p.CFrame = AWAY end
		for _, s in sleeves do for _, q in s do q.CFrame = AWAY end end
		for _, t in train do for _, q in t do q[1].CFrame, q[2].CFrame = AWAY, AWAY end end
		for _, q in edge do q[1].CFrame = AWAY end
		if hair then hair.CFrame, hair.Transparency = AWAY, 1 end
	end
	local dyed: { any } = {}
	for k, y in { ArmR = -0.2, ArmL = -0.2, LegR = -1.3, LegL = -1.3, Cap = 0.7 } do
		local e = rig.parts[k]
		if e then table.insert(dyed, { p = e.part, c = e.part.Color, y = y }) end
	end
	local function dress(level: number)
		for _, d in dyed do d.p.Color = d.c:Lerp(ROBE, seg(level, d.y, d.y + 0.3)) end
		for _, k in { "SleeveR", "SleeveL" } do rig:_show(k, level < -0.05) end
	end
	keep(c, { Destroy = function() dress(LOW) end })
	return function(p, level)
		if level <= LOW + 0.01 then
			if worn then
				worn = false
				away(); dress(LOW)
			end
			return
		end
		worn = true
		dress(level)
		local S, t = p.scale, os.clock()
		local sway = A(rig.sway.X, rig.sway.Y, rig.sway.Z)
		local body = p.cf
		for _, b in bits do
			local k = spring(seg(level, b.y, b.y + 0.3))
			if k < 0.03 then
				b.p.CFrame = AWAY
			else
				local o = b.o
				b.p.Size, b.p.CFrame = b.s * S * V(1, k, k), body * (b.y > 0 and sway or CFrame.identity) * CFrame.new(o.Position * S) * o.Rotation
			end
		end
		for i, s in sleeves do
			local x = i == 1 and 1 or -1
			local k = spring(seg(level, -0.2, 0.25))
			if k < 0.05 then
				for _, q in s do q.CFrame = AWAY end
				continue
			end
			local h = i == 1 and p.rh or p.lh
			local a = body * (V(x * 0.9, -0.12, -0.05) * S)
			local b = body * (h.Position * S)
			tube(s[1], a, a:Lerp(b, 0.52), 0.44 * S * k)
			tube(s[2], a:Lerp(b, 0.42), a:Lerp(b, 0.86), 0.56 * S * k)
			tube(s[3], a:Lerp(b, 0.8), a:Lerp(b, 0.9), 0.61 * S * k)
			s[7].Size, s[7].CFrame = V(0.34, 0.62 * k, 0.62 * k) * S, body * CFrame.new(h.Position * S) * h.Rotation * CFrame.new(0, 0, 0.27 * S) * A(0, pi / 2, 0) -- over the dark band of the glove
			local dir = (b - a) * V(1, 0, 1)
			dir = dir.Magnitude > 0.15 * S and dir.Unit or body.LookVector * V(1, 0, 1)
			local fall = a:Lerp(b, 0.62) - V(0, 0.46 * S * k, 0)
			local o = CFrame.lookAt(fall, fall + dir) * A(0.12 * sin(t * 3 + i), 0, 0.08 * sin(t * 2.3 + i))
			s[4].Size, s[4].CFrame = V(0.12, 0.72 * k, 0.5) * S, o
			s[5].Size, s[5].CFrame = V(0.15, 0.6 * k, 0.12) * S, o * CFrame.new(0, 0.02 * S, 0.08 * S)
			s[6].Size, s[6].CFrame = V(0.14, 0.08 * k, 0.52) * S, o * CFrame.new(0, -0.36 * S * k, 0)
		end
		for i, line in train do -- three tails of silk spreading over the street behind her
			local side = i - 2
			local function f(u: number): Vector3
				local w = body * (V(side * (0.2 + 0.75 * u), lerp(-0.62, -1.5, out(u, 2.4)), 1.3 + 2.1 * u) * S)
				return V(w.X + 0.22 * S * u * sin(t * 2.6 - u * 5 + i), math.max(FLOOR + 0.18, w.Y + 0.2 * S * u * sin(t * 3.1 - u * 6 + i)), w.Z)
			end
			local a = f(0)
			for j, q in line do
				local b = f(j / #line)
				local k = seg(level, -0.4 - j * 0.1, 0.1 - j * 0.1)
				if k < 0.05 then
					q[1].CFrame, q[2].CFrame = AWAY, AWAY
				else
					local o = CFrame.lookAt((a + b) / 2, b)
					local len, w = (b - a).Magnitude * 1.12, (0.34 + 0.05 * j) * S * k
					q[1].Size, q[1].CFrame = V(w, 0.05 * S, len), o
					q[2].Size, q[2].CFrame = j == #line and V(w * 1.04, 0.07 * S, len * 0.22) or V(w * 0.08, 0.065 * S, len), j == #line and o * CFrame.new(0, 0, -len * 0.42) or o
				end
				a = b
			end
		end
		local climbing = sin(pi * seg(level, LOW, HIGH)) ^ 0.5
		local r = level < -0.5 and lerp(1.45, 1.12, seg(level, -1.4, -0.5)) or math.sqrt(math.max(0.02, 1.32 - (level - 0.1) ^ 2 * 0.72))
		for i, q in edge do
			local h = 0.5 * q[2] * climbing
			local front = cos(i / #edge * TAU) > 0.45 and level > -0.55 and level < 0.85 -- not across her face
			if h < 0.06 or front then
				q[1].CFrame = AWAY
			else
				q[1].Size = V(0.24 * climbing, h, 0.14) * S
				q[1].CFrame = body * CFrame.new(0, math.min(level, 1.2) * S, 0) * A(0, i / #edge * TAU, 0) * CFrame.new(0, h * 0.25 * S, -r * S) * A(-0.25, 0, 0)
			end
		end
		local real = rig.parts.Hair
		if hair and real then
			local k = seg(level, 0.15, HIGH)
			hair.Transparency = 1 - 0.9 * smooth(k)
			hair.Size, hair.CFrame = real.part.Size * 1.025, k > 0.01 and real.part.CFrame or AWAY
		end
	end
end

------------------------------------------------------------------ shared with PowerFX
local Props = {
	paints = paints, band = band, coil = coil, circle = circle, snow = snow, around = around, mist = mist, powder = powder,
	spire = spire, crystals = crystals, shards = shards, seal = seal, katana = katana, veil = veil, gust = gust, spark = spark,
}

local function build(kit: any): { [string]: (any) -> () }
	local run, body, begin, watch, cam, face, every = kit.run, kit.body, kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ the street
	-- what is parked on the stage steps out of the picture; show(test) brings back those the test lets through
	local function clearing(c: any): (((Vector3) -> boolean)?) -> ()
		local parked: { any } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(parked, { d = b, at = b.Position })
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, { d = d, at = b.Position }) end
				end
			end
		end
		for _, q in parked do q.d.LocalTransparencyModifier = 1 end
		local function show(test: ((Vector3) -> boolean)?)
			for i = #parked, 1, -1 do
				if not test or test(parked[i].at) then
					parked[i].d.LocalTransparencyModifier = 0
					table.remove(parked, i)
				end
			end
		end
		keep(c, { Destroy = function() show() end })
		return show
	end
	local function flatFar(a: Vector3, b: Vector3): number
		return ((a - b) * V(1, 0, 1)).Magnitude
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- a light at her back, so dark hair keeps an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK, 1))
		q.Name, q.Size = "SnowRim", V(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("E4F4FF"), 20, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), power end
	end

	------------------------------------------------------------------ the maiden
	-- The sword in her hand is the sculpted one, the sheathed hilt at her hip is gone while it is out.
	local function gear(c: any): any
		local rig = c.rig
		local self = {
			at = nil :: CFrame?, -- where the sword stands by itself; nil = in her right hand
			wind = V(5, 5, 9), -- what the ribbon flies in
			frost = 0, -- ice on the blade, from the point to the hand
			robe = LOW, -- how far the frost has climbed up her
			sword = CFrame.new(),
		}
		local blade, dress = katana(c), veil(c, rig)
		local own = rig.formId == "SnowMaiden" -- a hero who copies her keeps what they carry themselves
		for _, a in c.crew do -- the cold air here is painted by hand, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or c.pose
			if own then r:_show("Stow", false) end
			self.sword = self.at or r:HandWorld()
			blade(self.sword, p.scale, self.wind, self.frost)
			dress(p, self.robe)
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			if own then rig:_show("Stow", true) end
		end })
		return self
	end
	local REST_R, REST_L = CFrame.new(1.28, -0.3, -0.25), CFrame.new(-1.28, -0.3, -0.25)
	local function stand(p: any, k: number)
		p.rf, p.lf = CFrame.new(0.42 + 0.2 * k, -1.45, 0.26 * k), CFrame.new(-0.42 - 0.2 * k, -1.45, -0.28 * k)
	end
	-- a sword at `grip` pointing along dir; back = the way its back looks
	local function aim(grip: Vector3, dir: Vector3, back: Vector3?): CFrame
		return CFrame.lookAt(grip, grip + dir, back or UP)
	end
	local function hold(p: any, sword: CFrame)
		local o = p.cf:ToObjectSpace(sword)
		p.rh = CFrame.new(o.Position / p.scale) * o.Rotation
	end
	local function grab(p: any, at: Vector3): CFrame -- a hand sent to a place in the world
		return CFrame.new(p.cf:PointToObjectSpace(at) / p.scale)
	end
	-- the blade swung over from straight up (0) to straight down (1), the way she faces
	local function turned(p: any, grip: Vector3, k: number): CFrame
		return CFrame.new(p.cf * (grip * p.scale)) * CFrame.lookAt(Vector3.zero, p.cf.LookVector * V(1, 0, 1)) * A(pi / 2 - pi * k, 0, 0)
	end
	local GUARD = V(0.72, -0.22, -1.05)
	local function guard(p: any): CFrame
		return p.cf * CFrame.new(GUARD * p.scale) * CFrame.lookAt(Vector3.zero, V(-0.42, 0.75, -0.62))
	end

	------------------------------------------------------------------ Q: the point goes into the street and winter comes out of it
	function scenes.FrostRingDance(c)
		local p, S, pos = begin(c)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local side = pos.X > 0 and -1 or 1
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local air = { band(w, 30), band(w, 24) }
		local mark, fly, fog = seal(c), snow(c, 24, 0.5, p), mist(c, 14)
		local ice = crystals(c, 27)
		local load, splinter = shards(c, 60)
		local glitter = powder(c, V(18, 1, 18), 1.3, 0.6)
		FX.Mood(PALE, -0.12, 0.25, -0.12)
		local ground = V(pos.X, FLOOR + 0.3, pos.Z)
		local ring: { Spire } = {}
		for i = 1, 27 do
			local outer = i <= 17
			local a = outer and i / 17 * TAU or (i - 17) / 10 * TAU + 0.3
			local d = V(cos(a), 0, sin(a))
			ring[i] = spire(ground + d * (outer and 8.7 or 5.6) * rng:NextNumber(0.95, 1.05), (outer and 5 or 2.8) * rng:NextNumber(0.75, 1.3), (outer and 1.7 or 1.05) * rng:NextNumber(0.85, 1.2), d * rng:NextNumber(0.22, 0.5))
		end

		-- 1. straight up, and the cold winds itself round the steel
		local WIND, PLANT, IN = 0.5, 1.0, 1.1
		local HIGH_GRIP = V(0.86, 0.72, -0.8)
		local turn = pos.Z < -9 and -1 or 1 -- the boss is where the lens would stand: she turns round for it, and back in the jump
		local yaw = turn < 0 and pi or 0
		local eye1, look1 = pos + V(-3.4 * side * turn, 1.7, -12.4 * turn), pos + mid + V(0.5 * turn, 1.7, 0)
		run(c, WIND, function(k, dt, t)
			local e = out(seg(k, 0, 0.55), 2)
			face(p, k < 0.4 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, yaw + 0.1 * side * (1 - e), S, 0.1 * sin(k * pi), rad(3 * e))
			stand(p, 0.4 * e)
			hold(p, guard(p):Lerp(turned(p, HIGH_GRIP, 0), e))
			p.lh = REST_L:Lerp(CFrame.new(-1.3, -0.05, -0.62), e)
			g.wind, g.frost = V(9 * side, 12, 16), 0.75 * seg(k, 0.35, 1)
			light(pos + mid + V(2.5, 4, 4 * turn), 0.8)
			local steel = along(g.sword.Position, g.sword.LookVector)
			for i, q in air do
				local f, up = coil(steel, 1.6, 0.4 * S, 2.8 * S * e, 0.55 * S, 0.22 * S, t * 11 + i * pi)
				q(k > 0.12 and f or nil, up, (i == 1 and 0.55 or 0.36) * e, 0.05, 0.2 + 0.8 * e)
			end
			fly(around(pos, 1.4 * S, 2.3 * S, 5 * S, t), e)
			fog(function(i, seed)
				local a = i / 14 * TAU + t * 0.5
				return ground + V(cos(a), 0, sin(a)) * lerp(2.2, 4.8 + seed, e) + V(0, 0.2, 0), 0.8 + 0.5 * seed
			end, e)
			if c.once("in") then FX.Sound("draw", 1.3, 0.8); FX.Sound("wind", 1.6, 0.7, 0.7); FX.Sound("chime", 1.4, 0.7) end
			cam(eye1 + V(0.6 * side, -0.2, 1.6 * turn) * smooth(k), look1, lerp(58, 54, k), side * lerp(-5, 1, k))
		end)

		-- 2. up off the street, the point turned down, and in
		show(function(at) return flatFar(at, pos) > 13 and flatFar(at, pos + V(12 * side, 0, 13)) > 11 end)
		local point = pos + V(0, 0, -1.42 * S)
		local GRIP = point + V(0, 1.68 * S, 0)
		local planted = aim(GRIP, -UP, V(0, 0, 1))
		local eye2, look2 = pos + V(12 * side, 8.4, 13.5), pos + V(0, 2.4, -1)
		run(c, hit, function(k, dt, t)
			local rise, fall = smooth(seg(t, WIND, 0.88)), inn(seg(t, 0.92, PLANT + 0.06), 2)
			local press = out(seg(t, IN - 0.04, hit), 2)
			face(p, "Open", t < IN and "Open" or "Smirk")
			p.cf = body(pos, yaw * (1 - smooth(seg(t, WIND, 0.84))) - 0.12 * side * rise * (1 - fall), S, 3.1 * rise * (1 - fall), rad(9 * rise - 20 * fall + 7 * press))
			p.rf = CFrame.new(0.45, -1.45 + 0.35 * rise * (1 - fall), 0.35 * rise)
			p.lf = CFrame.new(-0.45, -1.45, -0.25 * rise)
			local sword = turned(p, HIGH_GRIP:Lerp(V(0.05, 0.85, -1.2), rise), rise):Lerp(planted, fall)
			hold(p, sword)
			p.lh = CFrame.new(-1.3, -0.05, -0.62):Lerp(grab(p, sword * V(0, 0, 0.42 * S)), rise)
			g.at = fall >= 1 and planted or nil
			g.wind, g.frost = V(7 * side, fall >= 1 and 26 or -6, 10), 0.75
			light(pos + mid + V(0, 5, 4), 1.1)
			if t > PLANT + 0.05 and c.once("plant") then
				FX.Sound("steel", 0.9, 1.2); FX.Sound("ice", 0.8, 1); FX.Shake(1)
				gust(V(point.X, FLOOR + 0.35, point.Z), 5, 0.28); spark(V(point.X, FLOOR + 1, point.Z), 2.6)
			end
			-- a thin seal waits on the street, then the frost runs out along it
			local wait = seg(t, 0.6, 0.9)
			mark(CFrame.new(ground), lerp(5.2, 9, press), math.max(0.72 * wait, press), 0.72 * (1 - press), 0.5 * (1 - press))
			for i, q in air do
				q(t < 0.92 and circle(CFrame.new(ground + V(0, 0.4 + i, 0)), (1.7 + 0.5 * i) * S) or nil, UP, 0.6, -t * 1.5 + i / 2, -t * 1.5 + i / 2 + 0.35, seg(t, 0.75, 0.92))
			end
			fly(around(pos, 1.5 * S, 3.6 * S, 4.6 * S, t), 1)
			fog(function(i, seed)
				local a = i / 14 * TAU + t * 0.5
				return ground + V(cos(a), 0, sin(a)) * lerp(4.8 + seed, 9.6, press) + V(0, 0.2, 0), 0.8 + 0.5 * seed
			end, 1 + 0.3 * press)
			if c.once("up") then FX.Sound("swing", 1, 1); FX.Shake(0.4) end
			if t > 0.9 and c.once("down") then FX.Sound("lunge", 1.2, 1.1); FX.SpeedLines(0.16, SNOW) end
			local z = smooth(seg(k, 0, 0.8))
			cam(eye2 + V(-1.6 * side, 0.4, -1.4) * z, look2, lerp(58, 61, z), side * lerp(5, -3, z))
		end)

		-- 3. all at once it stands up round her; and all at once it breaks
		CameraRig.Hit(1.4); FX.ImpactFrame(PALE); FX.Shake(2.3)
		FX.Sound("ice", 0.7, 1.7); FX.Sound("iceCrack", 1, 1.1); FX.Sound("punch", 0.8, 0.9)
		spark(V(point.X, FLOOR + 1.4, point.Z), 6); gust(ground, 13, 0.42)
		load(ring, 22)
		eye2 += V(-1.6 * side, 0.4, -1.4)
		local BREAK = 0.2
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(T, 0.14, 0.36))
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0, S, 0.25 * sin(rest * pi), rad(-13 * (1 - rest)))
			stand(p, 0.5 * rest)
			local draw = planted:Lerp(guard(p), rest) + V(0, 1.6 * sin(rest * pi), 0)
			hold(p, draw)
			p.lh = grab(p, planted * V(0, 0, 0.42 * S)):Lerp(CFrame.new(-1.2, -0.25, -0.6), rest)
			g.at = rest <= 0 and planted or nil
			g.wind, g.frost = V(6 * side, 18 * (1 - rest), 10), 0.75 * (1 - rest)
			light(pos + mid + V(0, 5, 4), 1.1 * (1 - k))
			mark(CFrame.new(ground), 9 + 1.2 * out(T * 5), 1, seg(T, 0.22, 0.4))
			for i, s in ring do
				ice(i, s, T < BREAK and spring(seg(T, (i > 17 and 0 or 0.025), 0.13 + (i > 17 and 0 or 0.025))) or 0)
			end
			splinter(T > BREAK and T - BREAK or nil, 0.24)
			if T > BREAK and c.once("break") then FX.Sound("iceCrack", 1.4, 1.2); glitter(ground + V(0, 2, 0), 70, 16); show() end
			fly(around(pos, 2 * S, 5 * S, 4.5 * S, t), 1.1 * (1 - seg(T, 0.26, 0.4)))
			fog(function(i, seed)
				local a = i / 14 * TAU + t * 0.5
				return ground + V(cos(a), 0, sin(a)) * (9.6 + 5 * out(T * 3)) + V(0, 0.2, 0), 0.8 + 0.5 * seed
			end, 1.3 * (1 - seg(T, 0.12, 0.38)))
			settle(seg(T, 0.12, 0.39), eye2, look2, 61, side * -3)
		end)
	end

	------------------------------------------------------------------ E: half a circle along the street, and the glacier walks
	function scenes.GlacierWaveDance(c)
		local p, S, home = begin(c)
		local pos = V(clamp(home.X, -16, 16), FLOOR, clamp(home.Z, 4, 24)) -- it needs a lane to run down; she is back at the ball when it is over
		c.pos = pos
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local side = pos.X > 0 and -1 or 1
		local boss = V(c.data.BossPosition.X, FLOOR + 0.2, c.data.BossPosition.Z + 4)
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local cut, echo = band(w, 40), band(w, 26)
		local fly, fog = snow(c, 24, 0.5, p), mist(c, 20)
		local ROWS, ARC, LAST = 19, 13, 9
		local ice = crystals(c, ROWS * 3 + ARC + LAST)
		local load, splinter = shards(c, 80)
		local glitter = powder(c, V(12, 3, 40), 1.4, 0.6)
		FX.Mood(PALE, -0.12, 0.25, -0.12)
		local base = V(pos.X, FLOOR + 0.2, pos.Z)
		local start = base + V(0, 0, -4 * S)
		local way = (boss - start).Unit
		local across = way:Cross(UP).Unit
		local ridge: { any } = {}
		for i = 1, ROWS do
			local u = (i - 1) / (ROWS - 1)
			local at = start:Lerp(boss, u * 0.94)
			local big = lerp(3.4, 8, u)
			table.insert(ridge, { u = u, s = spire(at + across * rng:NextNumber(-0.5, 0.5), big * rng:NextNumber(0.85, 1.2), 1.5 + big * 0.14, way * 0.3 + across * rng:NextNumber(-0.15, 0.15)) })
			for s = -1, 1, 2 do
				table.insert(ridge, { u = u + 0.02, s = spire(at + across * s * rng:NextNumber(1.5, 2.4), big * rng:NextNumber(0.38, 0.62), 1 + big * 0.07, way * 0.2 + across * s * rng:NextNumber(0.35, 0.7)) })
			end
		end
		local function sweep(e: number): (Vector3, number) -- the way the blade points; from her left round the front to her right
			local a = lerp(pi + 0.12, -0.45, e)
			return V(cos(a), 0, -sin(a)), a
		end
		local fringe: { any } = {}
		for i = 1, ARC do
			local d = sweep((i - 0.5) / ARC * 0.9)
			fringe[i] = { u = (i - 0.5) / ARC * 0.9, s = spire(base + d * 3.5 * S * rng:NextNumber(0.96, 1.06), rng:NextNumber(1.6, 2.9), 0.95, d * 0.6) }
		end
		local wall: { Spire } = {}
		for i = 1, LAST do
			local a = (i - 1) / (LAST - 1) * pi
			local d = V(cos(a), 0, sin(a))
			wall[i] = spire(boss + d * V(7, 0, 3), rng:NextNumber(8, 13) * (1 - 0.25 * math.abs(cos(a))), rng:NextNumber(2.4, 3.4), d * 0.28)
		end

		-- 1. low on her left, a hand above the asphalt, and ice along the edge
		local GO, SWUNG = 0.45, 0.86
		local eye1, look1 = pos + V(1.6, 1.9, -13), pos + V(-2.3, mid.Y - 0.9, 0)
		local function low(e: number): CFrame
			local d = sweep(e)
			return aim(base + V(0, 0.84 * S, 0) + d * 1.12 * S, d + V(0, -0.12, 0), d:Cross(V(0, -1, 0)) + V(0, 0.6, 0))
		end
		local function crouch(e: number, k: number)
			p.cf = body(pos, lerp(0.5, -0.75, e) * k, S, 0, rad(-9 * k))
			p.rf, p.lf = CFrame.new(0.42 + 0.35 * k, -1.45, 0.45 * k), CFrame.new(-0.42 - 0.3 * k, -1.45, -0.35 * k)
		end
		run(c, GO, function(k, dt, t)
			local e = out(seg(k, 0, 0.5), 2)
			face(p, "Open", "Smirk")
			crouch(0, e)
			hold(p, guard(p):Lerp(low(0), e))
			p.lh = REST_L:Lerp(CFrame.new(-1.25, 0.1, -0.7), e)
			g.wind, g.frost = V(14, 6, 12), smooth(seg(t, 0.1, 0.4))
			light(pos + mid + V(2.5, 4, 4), 0.8)
			fly(function(i, seed) -- the air's own water settles on the blade
				local s = (t * 2.2 + seed * 3) % 1
				local a = i * 2.4
				return (g.sword * V(0, 0, -lerp(0.5, 2.6, (i * 0.618) % 1) * S)) + V(cos(a), sin(a) + 0.4, 0.4) * lerp(3, 0.2, s), sin(pi * s)
			end, 0.8 * e)
			fog(function(i, seed)
				return base + V(lerp(-9, 5, i / 20), 0.2, sin(i * 2.4) * 2.6 + 1), 0.55 + 0.5 * seed
			end, e)
			if c.once("in") then FX.Sound("draw", 1.1, 0.8); FX.Sound("ice", 1.5, 0.6) end
			if t > 0.3 and c.once("rime") then FX.Sound("iceCrack", 1.8, 0.7); spark(g.sword * V(0, 0, -2.6 * S), 1.8) end
			cam(eye1 + V(-0.9, -0.2, 1.4) * smooth(k), look1, lerp(54, 49, k), lerp(5, -1, k))
		end)

		-- 2. the half circle; what it cut stands up and runs up the lane
		show(function(at) return math.abs((at - start):Dot(across)) > 7 and flatFar(at, pos) > 12 and flatFar(at, pos + V(12 * side, 0, 9)) > 12 end)
		local eye2, look2 = pos + V(12.5 * side, 6.6, 12), pos + V(0, 2.6, -3)
		local function runAt(t: number): number return inn(seg(t, 0.74, hit), 1.25) end
		run(c, hit, function(k, dt, t)
			local e = smooth(seg(t, GO, SWUNG))
			local r = runAt(t)
			face(p, "Open", t < SWUNG and "Open" or "Smirk")
			crouch(e, 1)
			hold(p, low(e))
			p.lh = CFrame.new(-1.25, 0.1, -0.7):Lerp(CFrame.new(-1.4, 0.2, 0.5), e)
			g.wind, g.frost = V(lerp(-20, -6, e), 9, 12), 1 - 0.7 * e
			light(pos + mid + V(0, 5, 4), 1.1)
			local gone = seg(t, SWUNG - 0.04, 1.14)
			for i, q in { cut, echo } do
				local far, h = (i == 1 and 2.95 or 2.3) * S, i == 1 and 0.62 or 1.1
				q(e > 0.02 and function(u: number): Vector3
					return base + sweep(u) * (far + 2.2 * gone) + V(0, h, 0)
				end or nil, UP, i == 1 and 2.5 or 0.8, math.max(0, e - 0.75) + 0.2 * gone, e, gone)
			end
			for i, q in fringe do ice(ROWS * 3 + i, q.s, spring(seg(e, q.u, q.u + 0.25))) end
			for i, q in ridge do ice(i, q.s, spring(seg(r, q.u * 0.93, q.u * 0.93 + 0.16))) end
			local front = start:Lerp(boss, r)
			fog(function(i, seed)
				local back = (i * 0.618 % 1) * 13
				return front - way * back + across * sin(i * 2.4) * (2.4 + back * 0.28) + V(0, 0.3, 0), 0.7 + 0.7 * seed
			end, seg(t, 0.7, 0.85))
			fly(function(i, seed)
				local a = i * 2.4 + t * 5
				return front - way * seed * 9 + V(cos(a) * 3.2, 2 + 4 * seed + sin(a) * 1.4, 0), 1
			end, 1.2 * seg(t, 0.7, 0.85))
			if c.once("go") then FX.Sound("slash", 0.8, 1.4); FX.Sound("swing", 0.7, 1.2); FX.Shake(0.8); FX.SpeedLines(0.25, SNOW) end
			if t > 0.74 and c.once("run") then FX.Sound("ice", 0.7, 1.4); FX.Sound("wind", 0.9, 1.2, 0.7); FX.Shake(1) end
			if r > 0 and every(t, dt, 11) then FX.Sound("ice", 1 + r * 0.6, 0.6); FX.Shake(0.7) end
			local z = smooth(seg(t, 0.7, hit))
			cam(eye2 + V(2 * side, 2.6, -3.5) * z, look2:Lerp(front + V(0, 4.5, 0), 0.6 * z), lerp(64, 60, z), side * lerp(5, -4, z))
		end)

		-- 3. it closes over the boss, and is snow
		CameraRig.Hit(1.5); FX.ImpactFrame(PALE); FX.Shake(2.4)
		FX.Sound("ice", 0.6, 1.8); FX.Sound("iceCrack", 0.8, 1.3); FX.Sound("punch", 0.7, 1)
		spark(boss + V(0, 7, 3), 8); gust(boss + V(0, 0.2, 0), 15, 0.4)
		local all: { Spire } = {}
		for _, q in wall do table.insert(all, q) end
		for i, q in ridge do
			if i % 3 == 1 then table.insert(all, q.s) end
		end
		load(all, 24)
		eye2 += V(2 * side, 2.6, -3.5)
		look2 = look2:Lerp(boss + V(0, 4.5, 0), 0.6)
		local BREAK = 0.2
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(T, 0.06, 0.36))
			face(p, "Open", "Smirk")
			crouch(1, 1 - rest)
			-- she lets the sword finish its turn, over her head and home, the ribbon after it
			local d = V(cos(-0.45 - 2.4 * rest), 1.3 * sin(rest * pi), -sin(-0.45 - 2.4 * rest))
			local flow = aim(base + V(0, lerp(0.84, 1.9, sin(rest * pi) ^ 0.7) * S, 0) + V(cos(-0.45), 0, -sin(-0.45)) * 1.12 * S, d)
			local sword = low(1):Lerp(flow, seg(rest, 0, 0.3)):Lerp(guard(p), seg(rest, 0.55, 1))
			local away = (home - pos) * smooth(seg(T, 0.14, 0.36))
			p.cf += away
			hold(p, sword + away)
			p.lh = CFrame.new(-1.4, 0.2, 0.5):Lerp(CFrame.new(-1.2, -0.25, -0.6), rest)
			g.wind, g.frost = V(-8, 8, 14), 0.3 * (1 - rest)
			light(pos + mid + V(0, 5, 4), 1.1 * (1 - k))
			cut(); echo()
			local up = T < BREAK
			for i, q in ridge do ice(i, q.s, up and 1 or 0) end
			for i, q in fringe do ice(ROWS * 3 + i, q.s, up and 1 or 0) end
			for i, q in wall do ice(ROWS * 3 + ARC + i, q, up and spring(seg(T, 0, 0.13)) or 0) end
			splinter(not up and T - BREAK or nil, 0.24)
			if not up and c.once("break") then FX.Sound("iceCrack", 1.3, 1.3); glitter(start:Lerp(boss, 0.6) + V(0, 3, 0), 90, 14); show() end
			fly(around(boss, 3, 11, 9, t), 1.4 * (1 - seg(T, 0.24, 0.4)))
			fog(function(i, seed)
				local a = i / 20 * TAU
				return boss + V(cos(a), 0, sin(a) * 0.7) * (5 + 9 * out(T * 3)) + V(0, 0.3, 0), 0.8 + 0.8 * seed
			end, 1 - seg(T, 0.14, 0.38))
			settle(seg(T, 0.14, 0.39), eye2, look2, 60, side * -4)
		end)
	end

	------------------------------------------------------------------ R: absolute zero
	function scenes.AbsoluteZeroField(c)
		local small = c.S
		local p, S = begin(c, 2.1)
		local home = c.pos
		local pos = V(clamp(home.X, -9, 9), FLOOR, clamp(home.Z, 12, 20))
		c.pos = pos
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local heart = pos + mid
		local ground = V(pos.X, FLOOR + 0.3, pos.Z)
		local side = pos.X > 0 and -1 or 1
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local trace, trace2 = band(w, 44), band(w, 30)
		local mark, great = seal(c, 0.8), seal(c, 2.6)
		local fly, fog = snow(c, 34, 0.55, p), mist(c, 46)
		FX.Mood(PALE, -0.12, 0.3, -0.12)

		-- 1. the point goes in beside her and she turns the hilt once round, slowly
		local point = pos + V(1.0 * S, 0, -1.2 * S)
		local GRIP = point + V(0, 1.5 * S, 0)
		local IN = 0.24
		local function planted(turn: number): CFrame
			return aim(GRIP, -UP, V(sin(turn), 0, cos(turn)))
		end
		local eye1, look1 = heart + V(-4.2, 0.5, -11.2), heart + V(0.75, -0.75, 0)
		local function poised(k: number)
			p.cf = body(pos, -0.1 * k, S, 0, rad(-3 * k))
			stand(p, 0.25 * k)
			p.lh = REST_L:Lerp(CFrame.new(-1.22, -0.15, -0.72), k)
		end
		run(c, 1.0, function(k, dt, t)
			local fall = inn(seg(t, 0.05, IN), 2)
			local e = smooth(seg(t, 0.3, 0.96))
			face(p, t < 0.5 and "Shut" or "Open", "Smirk")
			poised(1)
			local raised = planted(0) + V(0, 1.15 * S, 0)
			hold(p, raised:Lerp(planted(0), fall))
			g.at = fall >= 1 and planted(e * TAU) or nil
			local a = e * TAU
			g.wind = fall < 1 and V(8, 14, 10) or V(sin(a), 0.75, cos(a)) * 26 -- the silk goes round with the hilt
			light(heart + V(2.5, 4, 4), 0.8)
			local c0 = CFrame.new(point.X, FLOOR + 0.45, point.Z)
			trace(e > 0.01 and circle(c0, 1.05 * S) or nil, UP, 0.42, 0.25, 0.25 + e)
			trace2(e > 0.01 and circle(c0 * CFrame.new(0, 1.9 * S, 0), 0.75 * S) or nil, UP, 0.3, 0.25 + math.max(0, e - 0.4), 0.25 + e, seg(t, 0.86, 1))
			mark(CFrame.new(ground), 7.5, 0.85 * smooth(seg(t, 0.4, 1)), 0.35, 0.3 * (1 - e))
			fly(around(ground, 1.6 * S, 2.6 * S, 3.4 * S, t * 0.7), seg(t, 0.2, 0.5))
			fog(function(i, seed)
				if i > 16 then return nil, nil end
				local b = i / 16 * TAU + t * 0.3
				return ground + V(cos(b), 0, sin(b)) * (3.4 + 3.4 * k + seed) + V(0, 0.1, 0), 0.6 + 0.5 * seed
			end, seg(t, IN, 0.6))
			if fall >= 1 and c.once("in") then
				CameraRig.Hit(0.5); FX.Shake(1); FX.Sound("steel", 0.8, 1.2); FX.Sound("ice", 1.2, 0.8)
				gust(V(point.X, FLOOR + 0.35, point.Z), 6, 0.4); spark(V(point.X, FLOOR + 1, point.Z), 2.4)
			end
			if t > 0.34 and c.once("turn") then FX.Sound("chime", 1.1, 1); FX.Sound("wind", 1.7, 0.7, 0.8) end
			if t > 0.5 and c.once("eyes") then FX.Sound("tick", 1.8, 0.7) end
			cam(eye1 + V(1.5, -0.2, 0.9) * smooth(k), look1, lerp(50, 45, smooth(k)), lerp(4, -1, k))
		end)

		-- 2. frost up the blade, over her hand, and all the way up her
		local petals: { any } = {}
		for i = 1, 24 do
			local inner = i <= 10
			local a = inner and i / 10 * TAU or (i - 10) / 14 * TAU + 0.2
			petals[i] = { d = V(cos(a), 0, sin(a)), r = inner and 1.75 or 2.45, lean = inner and 0.65 or 1.25, h = inner and 2.7 or 2.4, u = inner and 0 or 0.35, spin = -a }
		end
		local bloom = crystals(c, 24)
		local function flower(k: number, gone: number) -- petals of ice opening round her feet
			for i, q in petals do
				local open = seg(k, q.u, q.u + 0.6)
				local d = q.d * q.lean * smooth(open)
				bloom(i, { at = ground + q.d * q.r * S * (0.8 + 0.2 * open), dir = (UP + d).Unit, h = q.h, w = 1.35, spin = q.spin }, spring(open) * (1 - gone))
			end
		end
		run(c, 2.2, function(k, dt, t)
			local up = smooth(seg(t, 1.34, 1.98))
			local open = out(seg(t, 1.5, 1.95), 2)
			face(p, t < 1.9 and "Shut" or "Open", "Smirk")
			poised(1)
			p.cf = body(pos, lerp(-0.1, 0, open), S, 0.35 * smooth(seg(t, 1.4, 2)), rad(lerp(-3, 4, open)))
			hold(p, planted(0))
			p.lh = CFrame.new(-1.22, -0.15, -0.72):Lerp(CFrame.new(-1.62, 0.12, -0.4), open)
			g.at, g.wind = planted(0), V(8, 30 * up + 10, 16)
			g.frost = smooth(seg(t, 1.0, 1.4)) * (1 - 0.55 * seg(t, 1.8, 2.1))
			g.robe = lerp(LOW, HIGH, up)
			light(heart + V(2, 5, 4), 0.9)
			trace(circle(CFrame.new(point.X, FLOOR + 0.45, point.Z), (1.05 + 1.2 * seg(t, 1, 1.3)) * S), UP, 0.42, 0, 1, seg(t, 1, 1.3))
			trace2(up > 0 and up < 1 and circle(CFrame.new(heart + V(0, lerp(-1.5, 1.5, up) * S, 0)) * A(0.12, 0, 0.1), 1.75 * S) or nil, UP, 0.55, t * 2, t * 2 + 0.7)
			mark(CFrame.new(ground), lerp(7.5, 9.5, smooth(k)), lerp(0.85, 1, k), 0.35 * (1 - k))
			flower(seg(t, 1.55, 2.12), 0)
			fly(around(ground, 1.7 * S, 3 * S, 4.4 * S, t), 1.1)
			fog(function(i, seed)
				if i > 22 then return nil, nil end
				local b = i / 22 * TAU + t * 0.3
				return ground + V(cos(b), 0, sin(b)) * (6.8 + 2.6 * k + seed * 2) + V(0, 0.1, 0), 0.7 + 0.6 * seed
			end, 1)
			if c.once("frost") then FX.Sound("ice", 1.4, 1); FX.Sound("iceCrack", 1.6, 0.8) end
			if t < 1.4 and every(t, dt, 9) then FX.Sound("ice", 1.6 + k, 0.4) end
			if up > 0 and c.once("climb") then FX.Sound("wind", 1.3, 1.2, 0.9); FX.Sound("ice", 0.9, 1.2); FX.Shake(0.8); gust(ground, 9, 0.5) end
			if t > 1.95 and c.once("dressed") then
				FX.Sound("chime", 0.9, 1.3); FX.Shake(1); FX.Flash(SNOW, 0.22, 0.2)
				gust(ground + V(0, 0.2, 0), 15, 0.5); spark(heart + V(-1.05 * S, 0.85 * S, -1.1 * S), 2.2)
			end
			-- the steel first, then the lens steps back and walks half round her
			local z = smooth(seg(t, 1.24, 2.1))
			local a, d = lerp(-0.75, 0.42, z), lerp(6.6, 13.4, smooth(seg(t, 1.24, 1.75)))
			local at = (point + V(0, 1.2 * S, 0)):Lerp(heart + V(0, 0.1, 0), smooth(seg(t, 1.24, 1.6)))
			cam(at + V(sin(a) * d, lerp(0.6, 1.5, z), -cos(a) * d), at, lerp(50, 47, z), lerp(-5, 2, z))
		end)
		trace(); trace2()

		-- 3. she stands up straight, and lifts it; the street goes under
		FX.Mood(PALE, 0, 0.5, -0.1)
		local chill = keep(c, Instance.new("ColorCorrectionEffect")) -- black night turns to pale ice twilight
		chill.Name, chill.Parent = "SnowChill", Lighting
		FX.Tween(chill, 0.55, { TintColor = hex("C6E4F6"), Brightness = 0.17, Contrast = -0.06, Saturation = -0.28 }, "Sine")
		local LIFTED = V(0.98, 0.5, -0.8)
		local eye3, look3 = heart + V(-6.4, -1.7, -14), heart + V(0.4, 1.7, 0)
		local function flood(t: number, k: number): Where -- mist over the whole street, thickest at its sides
			return function(i, seed)
				local x, z = (i * 0.618 % 1) * 2 - 1, (i * 0.414 + seed * 0.05) % 1
				local at = V(x * 31 + sin(t * 0.8 + i) * 1.5, FLOOR + 0.2, lerp(33, -34, z))
				at = ground:Lerp(at, out(k, 2))
				if flatFar(at, pos) < 6.5 then at = ground + (at - ground + V(0.01, 0, 0)).Unit * 6.5 end
				return at, 1.5 + 1.3 * seed
			end
		end
		run(c, 3.0, function(k, dt, t)
			local pull, over = smooth(seg(t, 2.2, 2.5)), smooth(seg(t, 2.42, 2.86))
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0, S, 0.35 * (1 - over), rad(4))
			stand(p, 0.2)
			local low3 = planted(0) + V(0, 1.4 * S * pull, 0)
			hold(p, low3:Lerp(turned(p, LIFTED, 1 - over), seg(t, 2.36, 2.5)))
			p.lh = CFrame.new(-1.62, 0.12, -0.4):Lerp(CFrame.new(-1.45, -0.28, -0.5), over)
			g.at = pull <= 0 and planted(0) or nil
			g.robe, g.frost, g.wind = HIGH, 0.45 * (1 - over), V(14, 12, 20)
			light(heart + V(-3, 5, 5), 1.2)
			mark(CFrame.new(ground), 9.5, 1)
			flower(1, 0)
			fly(around(ground, 2 * S, 6 * S, 5 * S, t), 1.2)
			fog(flood(t, seg(t, 2.2, 2.8)), lerp(0.8, 1, k))
			if c.once("pull") then FX.Sound("steel", 1.2, 0.9); FX.Sound("wind", 0.7, 1.3, 1.2); gust(V(point.X, FLOOR + 0.35, point.Z), 5, 0.35) end
			if t > 2.84 and c.once("high") then FX.Sound("chime", 1.3, 1.2); spark(g.sword * V(0, 0, -TIP * S), 3) end
			local z = smooth(k)
			cam(eye3 + V(1.6, 0.4, -2.4) * z, look3, lerp(52, 57, z), lerp(-5, 1, z))
		end)

		-- 4. one stroke down, and a pillar the size of a tower stands in the street
		local CORE = V(0, FLOOR + 0.2, -13)
		show(function(at) return flatFar(at, CORE) > 17 and at.Z < pos.Z - 6 end)
		local eye4, look4 = pos + V(12.5 * side, 3.2, 17), pos + V(-1.5 * side, 6, -10)
		local pillar: { any } = { { u = 0, s = spire(CORE, 54, 14) } }
		for i = 1, 7 do
			local a = i / 7 * TAU
			local d = V(cos(a), 0, sin(a))
			table.insert(pillar, { u = 0.12, s = spire(CORE + d * 5.5, rng:NextNumber(26, 39), rng:NextNumber(7.5, 9.5), d * 0.14) })
		end
		for i = 1, 11 do
			local a = i / 11 * TAU + 0.2
			local d = V(cos(a), 0, sin(a))
			table.insert(pillar, { u = 0.35, s = spire(CORE + d * 10.5, rng:NextNumber(9, 19), rng:NextNumber(4, 6), d * rng:NextNumber(0.3, 0.55)) })
		end
		local field: { any } = {}
		local line = (eye4 - pos) * V(1, 0, 1)
		for i = 1, 200 do
			if #field >= 48 then break end
			local at = V(rng:NextNumber(-28, 28), FLOOR + 0.2, rng:NextNumber(-34, 32))
			local s = clamp((at - pos):Dot(line.Unit), 0, line.Magnitude)
			local ok = flatFar(at, pos) > 7.5 and flatFar(at, CORE) > 13 and flatFar(at, pos + line.Unit * s) > 6
			for _, q in field do ok = ok and flatFar(at, q.s.at) > 4.2 end
			if ok then
				local d = (at - CORE) * V(1, 0, 1)
				local far = d.Magnitude
				table.insert(field, { u = far / 60, s = spire(at, rng:NextNumber(4, 9.5) * (at.Z > pos.Z - 4 and 0.6 or 1), rng:NextNumber(1.7, 3), d.Unit * rng:NextNumber(0.1, 0.55)) })
			end
		end
		local tower, spikes = crystals(c, #pillar, 0.6), crystals(c, #field, 0.75)
		local glitter = powder(c, V(56, 22, 66), 2.6, 1)
		local STROKE, RISE = 3.2, 3.27
		local function stroke(k: number): CFrame
			return turned(p, LIFTED:Lerp(V(0.75, -0.1, -1.35), k), 0.62 * k)
		end
		run(c, hit, function(k, dt, t)
			local down = inn(seg(t, 3.06, STROKE), 2)
			face(p, "Open", down > 0.5 and "Open" or "Smirk")
			p.cf = body(pos, 0, S, 0.2 * (1 - down), rad(lerp(4, -9, down)))
			stand(p, 0.2 + 0.7 * down)
			hold(p, stroke(down))
			p.lh = CFrame.new(-1.45, -0.28, -0.5):Lerp(CFrame.new(-1.5, 0.1, 0.5), down)
			g.at, g.robe, g.wind = nil, HIGH, V(0, 8, 26)
			light(heart + V(0, 5, -4), 1.2)
			mark(CFrame.new(ground), 9.5, 1)
			great(CFrame.new(CORE + V(0, 0.15, 0)), 27, smooth(seg(t, 3.02, 3.34)), 0, 0.4 * (1 - k))
			flower(1, 0)
			local r = out(seg(t, RISE, hit + 0.06), 1.6)
			for i, q in pillar do tower(i, q.s, out(seg(r, q.u, q.u + 0.62), 2)) end
			fly(function(i, seed) -- what falls off it
				local s = (t * 1.2 + seed * 2) % 1
				local a = i * 2.4
				return CORE + V(cos(a) * 15, lerp(34, 1, s), sin(a) * 9 + 9), 2.6 * seg(r, 0, 0.3)
			end, 1)
			fog(flood(t, 1), 1.1)
			if c.once("low") then FX.Sound("charge", 0.6, 1) end
			if down > 0 and c.once("stroke") then FX.Sound("slash", 0.7, 1.4); FX.Sound("swing", 0.6, 1.4) end
			if t > RISE and c.once("rise") then
				FX.Sound("sub", 0.8, 1.6); FX.Sound("ice", 0.5, 2); FX.Sound("rock", 0.7, 1.4); FX.Shake(1.8); FX.SpeedLines(hit - RISE, SNOW)
				gust(CORE + V(0, 0.3, 0), 22, 0.45)
			end
			if r > 0 then FX.Shake(1 + r) end
			local z = smooth(seg(t, 3.12, hit))
			cam(eye4 + V(0.5 * side, 0.5, 3) * z, look4:Lerp(pos + V(-2.5 * side, 15.5, -22), z), lerp(58, 74, z), side * lerp(-3, 5, z))
		end)

		-- the whole street stops
		CameraRig.Hit(2.2); FX.ImpactFrame(SNOW); FX.Flash(WHITE, 0.45, 0.35); FX.Shake(3)
		FX.Sound("ice", 0.45, 2); FX.Sound("blastBig", 0.9, 1.5); FX.Sound("iceCrack", 0.6, 1.8)
		spark(CORE + V(0, 14, 12), 14)
		for i = 1, 3 do gust(CORE + V(0, 0.4 + i, 0), 18 + i * 10, 0.4 + i * 0.1) end
		eye4 += V(0.5 * side, 0.5, 3)
		look4 = pos + V(-2.5 * side, 15.5, -22)

		-- 5. a breath; then every piece of it lets go
		local load, splinter = shards(c, 130)
		local all: { Spire } = {}
		for i = 1, math.max(#field, #pillar) do
			if pillar[i] then table.insert(all, pillar[i].s) end
			if field[i] then table.insert(all, field[i].s) end
		end
		load(all, 30)
		local BREAK = 0.4
		watch(c, function(_, t)
			local T = t - hit
			local back = smooth(seg(T, 0.5, 0.9))
			face(p, T < BREAK and "Shut" or "Open", "Smirk")
			-- she is back where the ball is played from, and in her own clothes
			p.scale = S
			p.cf = body(pos, 0, S, 0, rad(-9))
			local stance = p.cf
			p.scale = lerp(S, small, back)
			p.cf = stance:Lerp(CFrame.new(home + V(0, OrbHero.STAND * small, 0)), back) + V(0, 2.6 * sin(back * pi), 0)
			stand(p, 0.9 * (1 - back))
			hold(p, stroke(1):Lerp(guard(p), back))
			p.lh = CFrame.new(-1.5, 0.1, 0.5):Lerp(REST_L, back)
			g.robe = lerp(HIGH, LOW, smooth(seg(T, 0.46, 0.92)))
			g.wind = V(0, 8, 26 * (1 - back) + 6)
			light(p.cf.Position + V(0, 5, 4), 1.2 * (1 - seg(T, 0.7, 1.1)))
			local up = T < BREAK
			mark(CFrame.new(ground), 9.5, 1, seg(T, 0.36, 0.6))
			great(CFrame.new(CORE + V(0, 0.15, 0)), 27 + 3 * out(T * 3), 1, seg(T, 0.36, 0.62))
			flower(1, up and 0 or 1)
			for i, q in pillar do tower(i, q.s, up and 1 or 0) end
			for i, q in field do spikes(i, q.s, up and spring(seg(T, q.u * 0.16, q.u * 0.16 + 0.12)) or 0) end
			splinter(not up and T - BREAK or nil, 0.62)
			if not up and c.once("break") then
				FX.Sound("iceCrack", 1.1, 1.8); FX.Sound("ice", 1.5, 1.4); FX.Sound("chime", 0.8, 1.2); FX.Shake(1.6)
				FX.Mood(PALE, 0, 0.5, -0.05)
				FX.Tween(chill, 0.5, { TintColor = WHITE, Brightness = 0, Contrast = 0, Saturation = 0 }, "Sine")
				glitter(V(0, FLOOR + 11, -2), 260, 20)
				show()
			end
			fly(function(i, seed)
				local a = i * 2.4
				return V(cos(a) * 24, FLOOR + 14 - 13 * seg(T, 0.2, 1.15) + 7 * seed, sin(a) * 24 - 2) + V(sin(t * 3 + i), 0, 0), 2.2
			end, seg(T, 0, 0.2) * (1 - seg(T, 0.85, 1.12)))
			fog(flood(t, 1), 1.1 * (1 - seg(T, 0.5, 0.92)))
			settle(seg(T, 0.34, 0.98), eye4 + V(0.4 * side, 0.3, 1) * T, look4, 74, side * 5)
		end)
	end

	return scenes
end

return setmetatable({ Props = Props }, { __call = function(_, kit: any) return build(kit) end })
