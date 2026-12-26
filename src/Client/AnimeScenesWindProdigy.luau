--!strict
-- Grimoire Knights. The Wind Spirit Prodigy: ToweringTornado, TailwindRescue and GaleArrowDive.
-- Mint-white ribbons of air with an emerald edge, green leaves, and a small spirit who does half of the work.
-- Everything is painted SmoothPlastic with a dark green outline, nothing glows.
-- AnimeScenes hands over its kit and merges what a call returns; PowerFX borrows Props for the same wind in play.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local HALF = GameConfig.ARENA_WIDTH / 2
local BACK = 30 -- the line the tailwind watches (server: TailwindRescue)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.floor
local hex = Color3.fromHex
local WHITE, INK, BREEZE, SAGE, MINT = Color3.new(1, 1, 1), hex("16281F"), hex("DFF5E1"), hex("7FBF8A"), hex("A8E0B0")
local EMERALD, DEEP, LEAF, LEAF2, SKIN, DRESS, GOLD = hex("3E9A66"), hex("24684A"), hex("4FA35B"), hex("86C96B"), hex("F6E2D2"), hex("F4F8F4"), hex("C9A44A")
local HAIR, LOCK, FRINGE = hex("8ED6FF"), hex("63B9EA"), hex("C9ECFF") -- the spirit's sky-blue hair
local QUILL, TIP = hex("98DCA8"), hex("58B078") -- mint again, a step deeper: the stage lights bleach it
local BOOK, PAGE, DUST = hex("6B4A32"), hex("E8DCC0"), hex("DCE8DE")
local AWAY = CFrame.new(0, -120, 0)
local TAU = pi * 2
local rng = FX.Rng

type Path = (number) -> Vector3
type Bag = { trash: { any } } -- a scene's context, or anything else that destroys its trash when it is done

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
	m.Name, m.Parent = "Wind" .. name, FX.Folder
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.FillTransparency = paint or WHITE, fill or 1
	hl.OutlineColor, hl.OutlineTransparency = ink or INK, 0
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	return m
end
-- box, ball (stretches), tube (along X); spike is a kit mesh standing up along +Y
local function solid(m: Instance, shape: string, color: Color3, tr: number?): any
	local q: any
	if shape == "spike" then
		q = Kit:WaitForChild("IceSpike"):Clone()
		if q:IsA("MeshPart") then q.TextureID = "" end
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
local function gust(where: Vector3 | CFrame, r: number, t: number) -- the same twice: emerald behind, white in front
	local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
	hoop(cf * CFrame.new(0, -0.08, 0), r * 0.16, r * 1.08, EMERALD, t * 1.1)
	hoop(cf, r * 0.14, r, BREEZE, t)
end
-- a hoop that stands across `dir` instead of lying on the street
local function across(at: Vector3, dir: Vector3): CFrame
	return CFrame.lookAt(at, at + dir) * A(-pi / 2, 0, 0)
end
local function lensFrom(at: Vector3): Vector3 -- the way to the lens
	local lens = CameraRig.Override or (Workspace.CurrentCamera :: Camera).CFrame
	local d = lens.Position - at
	return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
end
-- a painted star that turns towards the lens
local function spark(at: Vector3, size: number)
	local flat = CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
	for i, l in { { 1.25, DEEP }, { 1.02, MINT }, { 0.78, WHITE } } do
		local q = cel(FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
		FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
	end
end

------------------------------------------------------------------ air
-- One ribbon along f(u), u0 to u1, thin at both ends: pale over a wider emerald one (only the edge is see-through, or the two would flicker). `up` = the way its flat side
-- faces, the same everywhere or worked out for each u; gone = 0..1 how far it has broken up
local function paints(c: Bag): any
	return { edge = inked(c, "Edge", SAGE, 0.15, DEEP), pale = inked(c, "Air", BREEZE, 0.2, SAGE) }
end
type Ribbon = (Path?, (Vector3 | Path)?, number?, number?, number?, number?) -> ()
local function ribbon(w: any, n: number): Ribbon
	local rows: { any } = {}
	for i = 1, n do rows[i] = { a = solid(w.pale, "box", BREEZE), b = solid(w.edge, "box", SAGE, 0.1), r = rng:NextNumber() } end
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
-- round and round something, from h0 to h1 up cf's axis while the radius goes r0 to r1; second = which way it faces
local function coil(cf: CFrame, turns: number, h0: number, h1: number, r0: number, r1: number, spin: number, bow: number?): (Path, Path)
	return function(u)
		local a, r = u * turns * TAU + spin, lerp(r0, r1, bow and u ^ bow or u)
		return cf * V(cos(a) * r, lerp(h0, h1, u), -sin(a) * r)
	end, function(u)
		local a = u * turns * TAU + spin
		return cf:VectorToWorldSpace(V(cos(a), 0, -sin(a)))
	end
end

-- leaves: a blade, a lighter half and a vein. fly(where, power) asks where(i, seed) for each one
local function leaves(c: Bag, n: number, size: number, mask: (() -> (Vector3, number))?): (((number, number) -> (Vector3?, number?))?, number?) -> ()
	local m = inked(c, "Leaves")
	local list: { any } = {}
	for i = 1, n do
		local tone = i % 3 == 0 and LEAF2 or i % 3 == 1 and LEAF or EMERALD
		list[i] = {
			blade = solid(m, "ball", tone), half = solid(m, "ball", tone:Lerp(WHITE, 0.32)), vein = solid(m, "box", DEEP),
			seed = rng:NextNumber(), s = size * rng:NextNumber(0.6, 1.25), v = V(rng:NextNumber(3, 8), rng:NextNumber(2, 6), rng:NextNumber(3, 8)),
		}
	end
	return function(where, power)
		local t = os.clock()
		local lens = (CameraRig.Override or (Workspace.CurrentCamera :: Camera).CFrame).Position
		local head, wide = lens, 0
		if mask then head, wide = mask() end
		local line = head - lens
		for i, q in list do
			local at, z = nil, 1
			if where then
				local a, b = where(i, q.seed)
				at, z = a, b or 1
			end
			if at then -- never right in front of the lens, or between it and his face
				local along = line.Magnitude > 0.1 and (at - lens):Dot(line.Unit) or 0
				if (at - lens).Magnitude < 4.5 or along > 0 and along < line.Magnitude and (lens + line.Unit * along - at).Magnitude < wide * along / line.Magnitude then at = nil end
			end
			local s = q.s * z * (power or 1)
			if not at or s < 0.05 then
				q.blade.CFrame, q.half.CFrame, q.vein.CFrame = AWAY, AWAY, AWAY
				continue
			end
			local cf = CFrame.new(V(at.X, math.max(FLOOR + 0.12, at.Y), at.Z)) * A(t * q.v.X + i, t * q.v.Y + i * 2, t * q.v.Z)
			q.blade.Size, q.blade.CFrame = V(0.62, 0.1, 1.3) * s, cf
			q.half.Size, q.half.CFrame = V(0.3, 0.13, 1.1) * s, cf * CFrame.new(0.13 * s, 0, 0)
			q.vein.Size, q.vein.CFrame = V(0.06, 0.15, 1.65) * s, cf * CFrame.new(0, 0, 0.14 * s)
		end
	end
end
local function around(at: Vector3, r0: number, r1: number, h: number, t: number): (number, number) -> (Vector3?, number?)
	return function(i, seed)
		local k = (t * (0.45 + seed * 0.5) + i * 0.618) % 1
		local a = i * 2.4 + t * (5 + seed * 4)
		local r = lerp(r0, r1, k) * (0.8 + 0.4 * seed)
		return at + V(cos(a) * r, k * h, -sin(a) * r), sin(pi * k) ^ 0.5
	end
end
-- thrown out from a blow, then they rock their way down
local function thrown(from: (number) -> (Vector3, Vector3)): (number, number) -> ((number, number) -> (Vector3?, number?))
	local start: { any } = {}
	return function(T: number, life: number)
		return function(i, seed)
			if not start[i] then start[i] = { from(i) } end
			local at, v = start[i][1], start[i][2]
			local far = (1 - math.exp(-T * 3.5)) / 3.5
			local sway = 0.7 * sin(T * 5 + i) * math.min(1, T * 2)
			return at + v * far + V(sway, -5 * T * T, sway * 0.5), 1 - seg(T / life, 0.45 + 0.3 * seed, 1)
		end
	end
end

-- the tornado: bands wound round a cone that leans the way it is thrown. cf = its foot, +Y = its axis
local function tornado(c: Bag, w: any): (CFrame?, number?, number?, number?, number?) -> ()
	local bands: { any } = {}
	for i = 1, 5 do bands[i] = { r = ribbon(w, i <= 2 and 34 or 24), i = i } end
	local core = inked(c, "Core", MINT, 0.55, SAGE)
	local shells: { any } = {}
	local src = Kit:WaitForChild("FX_Tornado") :: BasePart
	for i = 1, 5 do shells[i] = { p = keep(c, cel(FX.Mesh("FX_Tornado", AWAY, 1, i % 2 == 0 and BREEZE or MINT, 0.45))), i = i } end
	for _, q in shells do q.p.Parent = core end
	return function(cf, h, r, spin, gone)
		local x = gone or 0
		if not cf or not h or not r or not spin or r < 0.1 or x >= 0.98 then
			for _, b in bands do b.r() end
			for _, q in shells do q.p.CFrame = AWAY end
			return
		end
		local waist = r * 0.2
		for _, b in bands do
			local i = b.i
			local wide = i <= 2
			local f, face = coil(cf, wide and 2.4 or 1.5, h * (wide and 0.02 or 0.1 * i - 0.15), h * (wide and 1 or 0.42 + 0.12 * i), waist, r * (wide and 1.04 or 0.42 + 0.13 * i), spin * (1 + i * 0.07) + i * TAU / 5 * 2, 1.35)
			b.r(f, face, (wide and h * 0.15 or h * 0.085) * (1 - x * 0.5), x * 0.6, 1, x)
		end
		for _, q in shells do
			local k = (q.i - 0.5) / 5
			local z = lerp(waist, r, k ^ 1.35) * 0.86 * (1 - x)
			q.p.Size = V(math.max(0.05, z * 2), h / 5 * 1.7, math.max(0.05, z * 2)) * V(1, src.Size.Y, 1)
			q.p.CFrame = x > 0.7 and AWAY or cf * CFrame.new(0.15 * r * sin(spin * 0.5 + q.i), h * k, 0.15 * r * cos(spin * 0.5 + q.i)) * A(0, spin * (1.6 - q.i * 0.12) + q.i, 0)
		end
	end
end

------------------------------------------------------------------ the wind spirit: 1.5 studs at size 1, faces -Z
export type SpiritPose = { arms: number?, kick: number?, flap: number?, shut: boolean? } -- arms: -1 hanging, 0 out, 1 up
local function spirit(c: Bag): (CFrame?, number?, SpiritPose?) -> ()
	local m = inked(c, "Spirit")
	local wingsIn = inked(c, "SpiritWings", BREEZE, 0.6, SAGE)
	local add, draw = sculpt(m)
	-- head, and hair that falls to the waist
	add("ball", SKIN, V(0.6, 0.56, 0.56), CFrame.new(0, 0.36, 0))
	add("ball", HAIR, V(0.7, 0.62, 0.62), CFrame.new(0, 0.43, 0.07))
	for i = -4, 4 do -- the long back of it
		local a = i * 0.34
		add("ball", i % 2 == 0 and HAIR or LOCK, V(0.17, 0.78 - math.abs(i) * 0.05, 0.13), CFrame.new(sin(a) * 0.31, 0.12, cos(a) * 0.3) * A(-0.16 * cos(a), 0, 0.16 * sin(a)))
	end
	for i, x in { -0.21, -0.09, 0.05, 0.19 } do -- fringe
		add("ball", i % 2 == 0 and FRINGE or HAIR, V(0.17, 0.3, 0.11), CFrame.new(x, 0.52, -0.26 + math.abs(x) * 0.35) * A(0.25, 0, x * 1.9))
	end
	for s = -1, 1, 2 do
		add("ball", HAIR, V(0.12, 0.52, 0.12), CFrame.new(s * 0.31, 0.24, -0.08) * A(0, 0, s * 0.12)) -- locks by the cheeks
		add("ball", INK, V(0.085, 0.14, 0.05), CFrame.new(s * 0.12, 0.33, -0.265) * A(0, s * -0.35, 0))
		add("ball", EMERALD, V(0.06, 0.08, 0.05), CFrame.new(s * 0.12, 0.31, -0.276) * A(0, s * -0.35, 0))
		add("ball", WHITE, V(0.034, 0.045, 0.04), CFrame.new(s * 0.12 - 0.015, 0.365, -0.284))
		add("ball", hex("F2B6A8"), V(0.08, 0.04, 0.03), CFrame.new(s * 0.18, 0.24, -0.235) * A(0, s * -0.6, 0))
		add("ball", SKIN, V(0.07, 0.14, 0.06), CFrame.new(s * 0.36, 0.38, 0.02) * A(0, 0, s * -0.7)) -- a pointed ear
	end
	add("box", hex("A8574E"), V(0.07, 0.02, 0.03), CFrame.new(0, 0.215, -0.268))
	-- a circlet of leaves
	for i = -2, 2 do
		add("ball", i % 2 == 0 and LEAF2 or LEAF, V(0.08, 0.19, 0.05), CFrame.new(sin(i * 0.5) * 0.31, 0.68 - math.abs(i) * 0.05, -cos(i * 0.5) * 0.25) * A(0.3, 0, i * -0.35))
	end
	-- a white dress, cut like a bell flower
	add("ball", DRESS, V(0.28, 0.36, 0.22), CFrame.new(0, -0.03, 0))
	add("tube", SAGE, V(0.05, 0.25, 0.2), CFrame.new(0, -0.14, 0) * A(0, 0, pi / 2))
	for i = 1, 4 do
		add("tube", DRESS, V(0.1, 0.22 + i * 0.085, 0.2 + i * 0.08), CFrame.new(0, -0.13 - i * 0.075, 0) * A(0, 0, pi / 2))
	end
	for i = 1, 8 do
		local a = i / 8 * TAU
		add("ball", i % 2 == 0 and DRESS or BREEZE, V(0.21, 0.24, 0.1), CFrame.new(sin(a) * 0.25, -0.47, cos(a) * 0.24) * A(0, a, 0) * A(-0.35, 0, 0))
	end
	-- limbs are drawn apart from the rest, they move
	local limb = {}
	for i = 1, 4 do limb[i] = { solid(m, "tube", SKIN), solid(m, "ball", SKIN) } end
	local wing = {}
	for i = 1, 4 do wing[i] = { solid(wingsIn, "ball", BREEZE, 0.35), solid(wingsIn, "ball", MINT, 0.2), solid(wingsIn, "box", SAGE) } end
	return function(cf, z, pose)
		draw(cf, z)
		if not cf or not z or z < 0.02 then
			for _, q in limb do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
			for _, q in wing do q[1].CFrame, q[2].CFrame, q[3].CFrame = AWAY, AWAY, AWAY end
			return
		end
		local p: SpiritPose = pose or {}
		local t = os.clock()
		for i = 1, 2 do
			local s = i == 1 and 1 or -1
			local a = (p.arms or -0.4) * 1.1 + 0.08 * sin(t * 6 + i)
			local from, to = V(s * 0.12, 0.05, -0.02), V(s * (0.12 + 0.34 * cos(a)), 0.05 + 0.34 * sin(a), -0.12)
			tube(limb[i][1], cf * (from * z), cf * (to * z), 0.075 * z)
			limb[i][2].Size, limb[i][2].CFrame = V(0.1, 0.1, 0.1) * z, cf * CFrame.new(to * z)
			local k = (p.kick or 0.2) + 0.1 * sin(t * 5 + i * 2)
			local hip, toe = V(s * 0.09, -0.45, 0), V(s * 0.09, -0.8 + 0.12 * k * i, 0.3 * k * i)
			tube(limb[i + 2][1], cf * (hip * z), cf * (toe * z), 0.085 * z)
			limb[i + 2][2].Size, limb[i + 2][2].CFrame = V(0.09, 0.13, 0.1) * z, cf * CFrame.new(toe * z)
		end
		local beat = sin(t * (p.flap or 26))
		for i, q in wing do
			local s, low = i % 2 == 0 and 1 or -1, i > 2
			local len, wide = low and 0.62 or 0.92, low and 0.25 or 0.33
			local o = cf * CFrame.new(V(s * 0.07, low and -0.06 or 0.08, 0.15) * z) * A(0, s * (0.35 + 0.45 * beat), 0) * A(0, 0, s * (low and -0.5 or 0.62)) * CFrame.new(s * len * 0.5 * z, 0, 0)
			q[1].Size, q[1].CFrame = V(len, wide, 0.03) * z, o
			q[2].Size, q[2].CFrame = V(len * 0.6, wide * 0.55, 0.045) * z, o * CFrame.new(s * len * 0.1 * z, 0, 0)
			q[3].Size, q[3].CFrame = V(len * 0.8, 0.022, 0.05) * z, o * CFrame.new(s * len * -0.06 * z, 0, 0)
		end
	end
end

------------------------------------------------------------------ what he wears once they are one
-- two feathered wings on his back, measured in body radii. open = 0..1
local function pinions(c: Bag): (CFrame?, number?, number?, number?) -> ()
	local m = inked(c, "Pinions")
	local quills: { any } = {}
	local bones: { any } = {}
	-- along the arm of the wing: where a feather sits, the way it points when open and shut, length, width, layer
	local JOINTS = { V(0.3, 0.1, 0), V(1.0, 0.95, 0.18), V(1.95, 1.3, 0.3) }
	local function onArm(u: number): Vector3
		return u < 0.5 and JOINTS[1]:Lerp(JOINTS[2], u * 2) or JOINTS[2]:Lerp(JOINTS[3], u * 2 - 1)
	end
	for s = -1, 1, 2 do
		local function quill(u: number, open: number, shut: number, len: number, wide: number, layer: number, base: Color3, tip: Color3)
			table.insert(quills, { s = s, u = u, open = rad(open), shut = rad(shut), len = len, wide = wide, layer = layer, tip = solid(m, "ball", tip), blade = solid(m, "ball", base), shaft = solid(m, "box", WHITE) })
		end
		for i = 0, 6 do -- the long ones, fanned from up and out to straight down
			quill(1 - i * 0.055, 52 - i * 19, -62 - i * 4, 2.35 - i * 0.13, 0.44, 0, i % 2 == 0 and QUILL or MINT, TIP)
		end
		for i = 0, 5 do
			quill(0.68 - i * 0.12, -68 - i * 4, -80, 1.5 - i * 0.1, 0.42, 0.07, i % 2 == 0 and BREEZE or MINT, QUILL)
		end
		for i = 0, 7 do -- the short ones that cover the arm
			quill(0.97 - i * 0.12, 20 - i * 13, -70, 0.95 - i * 0.035, 0.36, 0.14, i % 2 == 0 and WHITE or BREEZE, BREEZE)
		end
		for i = 1, 2 do table.insert(bones, { s = s, i = i, p = solid(m, "tube", DRESS), k = solid(m, "ball", EMERALD) }) end
	end
	return function(cf, z, open, flap)
		if not cf or not z or not open or open < 0.02 then
			for _, q in quills do q.tip.CFrame, q.blade.CFrame, q.shaft.CFrame = AWAY, AWAY, AWAY end
			for _, q in bones do q.p.CFrame, q.k.CFrame = AWAY, AWAY end
			return
		end
		local size = z * (0.35 + 0.65 * math.min(1, open))
		local frames = {}
		for s = -1, 1, 2 do
			frames[s] = cf * CFrame.new(V(s * 0.38, 0.25, 0.92) * z) * A(0, s * lerp(-1.15, -0.28 + (flap or 0), open), 0) * A(0, 0, s * lerp(-0.5, 0.06, open))
		end
		for _, q in quills do
			local a = lerp(q.shut, q.open, open)
			local root = onArm(q.u) * V(q.s, 1, 1) * size
			local o = frames[q.s] * CFrame.new(root + V(0, 0, -q.layer * size)) * A(0, 0, q.s > 0 and a or pi - a)
			local len, w = q.len * size, q.wide * size
			q.tip.Size, q.tip.CFrame = V(len, w, 0.1 * size), o * CFrame.new(len * 0.47, 0, 0.02 * size)
			q.blade.Size, q.blade.CFrame = V(len * 0.8, w * 0.92, 0.13 * size), o * CFrame.new(len * 0.36, 0, 0)
			q.shaft.Size, q.shaft.CFrame = V(len * 0.72, 0.035 * size, 0.16 * size), o * CFrame.new(len * 0.36, 0, 0)
		end
		for _, q in bones do
			local a, b = frames[q.s] * (JOINTS[q.i] * V(q.s, 1, 1) * size), frames[q.s] * (JOINTS[q.i + 1] * V(q.s, 1, 1) * size)
			tube(q.p, a, b, (0.3 - q.i * 0.05) * size)
			q.k.Size, q.k.CFrame = Vector3.one * (0.4 - q.i * 0.06) * size, CFrame.new(b)
		end
	end
end
-- half a crown: a band over his left brow with horns growing out of it. cf = the middle of his head
local function onHead(az: number, el: number, r: number): Vector3
	local a, e = rad(az), rad(el)
	return V(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * r
end
local function crown(c: Bag): (CFrame?, number?, number?) -> ()
	local m = inked(c, "Crown")
	local band, horns = {}, {}
	for i = 1, 12 do band[i] = { solid(m, "tube", EMERALD), solid(m, "tube", MINT) } end
	for i, h in { { -14, 0.45 }, { -36, 1.25 }, { -60, 0.75 }, { -82, 0.42 } } do
		horns[i] = { az = h[1], len = h[2], bits = {} }
		for j = 1, 6 do horns[i].bits[j] = { solid(m, "tube", j > 4 and MINT or j % 2 == 0 and EMERALD or DEEP:Lerp(EMERALD, 0.5)), solid(m, "ball", j > 4 and MINT or EMERALD) } end
	end
	local gem, set = solid(m, "ball", BREEZE), solid(m, "ball", GOLD)
	return function(cf, z, grown)
		if not cf or not z or not grown or grown < 0.02 then
			for _, q in band do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
			for _, h in horns do
				for _, q in h.bits do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
			end
			gem.CFrame, set.CFrame = AWAY, AWAY
			return
		end
		local g = math.min(1, grown)
		local function brow(u: number, r: number): Vector3
			return onHead(lerp(10, 10 - 118 * g, u), lerp(37, 24, u), r)
		end
		for i, q in band do
			local a, b = (i - 1) / #band, i / #band
			tube(q[1], cf * (brow(a, 1.24) * z), cf * (brow(b, 1.24) * z), 0.13 * z)
			tube(q[2], cf * ((brow(a, 1.29) + V(0, 0.05, 0)) * z), cf * ((brow(b, 1.29) + V(0, 0.05, 0)) * z), 0.055 * z)
		end
		for _, h in horns do
			local root = onHead(h.az, 34 + h.az * 0.09, 1.25)
			local way, back = onHead(h.az, 58, 1), onHead(h.az, 90, 0.55) + V(0, 0, 0.8)
			local at = root
			for j, q in h.bits do
				local dir = way:Lerp(back.Unit, (j - 1) / 5 * 0.75).Unit
				local to = at + dir * h.len / 6 * grown
				local w = 0.23 * (1 - (j - 1) / 6.3) * (0.6 + h.len * 0.35)
				tube(q[1], cf * (at * z), cf * (to * z), w * z)
				q[2].Size, q[2].CFrame = Vector3.one * w * 0.98 * z, cf * CFrame.new(to * z)
				at = to
			end
		end
		gem.Size, gem.CFrame = V(0.17, 0.24, 0.12) * g * z, cf * CFrame.new(brow(0, 1.3) * z)
		set.Size, set.CFrame = V(0.24, 0.31, 0.1) * g * z, cf * CFrame.new(brow(0, 1.27) * z)
	end
end

------------------------------------------------------------------ the gale bow and its arrow. Both point along -Z
-- cf = the grip, limbs along Y; pull = how far back the string is held, in the same units; returns where the string is held
local function longbow(c: Bag): (CFrame?, number?, number?) -> Vector3
	local m = inked(c, "Bow")
	local add, draw = sculpt(m)
	add("tube", hex("2B4A3B"), V(0.72, 0.2, 0.24), CFrame.new() * A(0, 0, pi / 2))
	for i = -2, 2 do add("tube", GOLD, V(0.045, 0.23, 0.27), CFrame.new(0, i * 0.14, 0) * A(0, 0, pi / 2)) end
	add("ball", BREEZE, V(0.24, 0.34, 0.2), CFrame.new(0, 0, -0.16))
	add("ball", EMERALD, V(0.15, 0.22, 0.2), CFrame.new(0, 0, -0.2))
	local limbs, strings = {}, {}
	local N = 11
	for s = 1, 2 do
		limbs[s] = {}
		for i = 1, N do limbs[s][i] = { solid(m, "box", i % 4 == 0 and GOLD or EMERALD), solid(m, "box", DRESS), solid(m, "ball", EMERALD) } end
		limbs[s].fins = {}
		for i = 1, 4 do limbs[s].fins[i] = { solid(m, "spike", i % 2 == 0 and BREEZE or QUILL), solid(m, "spike", TIP) } end
		strings[s] = solid(m, "tube", WHITE)
	end
	return function(cf, z, pull)
		draw(cf, z)
		if not cf or not z or z < 0.02 then
			for s = 1, 2 do
				for i = 1, N do for _, q in limbs[s][i] do q.CFrame = AWAY end end
				for _, q in limbs[s].fins do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
				strings[s].CFrame = AWAY
			end
			return Vector3.zero
		end
		local d = pull or 0
		local function limb(u: number): Vector3 -- forward out of the grip, back, and the tip turns forward again
			return V(0, 0.32 + 2.15 * u - 0.16 * d * u * u, -0.42 * sin(pi * math.min(1, u * 1.25)) + 0.34 * u * u - 0.55 * seg(u, 0.78, 1) ^ 1.5 + 0.34 * d * u * u)
		end
		local nock = V(0, 0, 0.28 + d)
		for s = 1, 2 do
			local flip = V(1, s == 1 and 1 or -1, 1)
			local a = limb(0) * flip
			for i = 1, N do
				local b = limb(i / N) * flip
				local w = lerp(0.3, 0.1, i / N)
				local o = cf * CFrame.lookAt((a + b) / 2 * z, b * z, V(1, 0, 0))
				local len = (b - a).Magnitude * 1.12
				local q = limbs[s][i]
				q[1].Size, q[1].CFrame = V(w, w * 0.8, len) * z, o
				q[2].Size, q[2].CFrame = V(w * 0.42, w * 0.98, len) * z, o -- a white inlay down both faces
				q[3].Size, q[3].CFrame = Vector3.one * w * 0.95 * z, cf * CFrame.new(b * z)
				a = b
			end
			for i, q in limbs[s].fins do -- small feathers along the front edge
				local at = limb(0.14 + i * 0.16) * flip
				local along = (limb(0.24 + i * 0.16) * flip - at).Unit
				local o = cf * CFrame.lookAt(at * z, (at + along + V(0, 0, -0.42)) * z, V(1, 0, 0)) * CFrame.new(0, 0, -0.45 * z) * A(-pi / 2, 0, 0)
				local len = 1.15 - i * 0.12
				q[1].Size, q[1].CFrame = V(0.13, len, 0.2) * z, o
				q[2].Size, q[2].CFrame = V(0.09, len * 1.18, 0.3) * z, o * CFrame.new(0, 0.06 * z, 0)
			end
			tube(strings[s], cf * (limb(0.93) * flip * z), cf * (nock * z), 0.045 * z)
		end
		return cf * (nock * z)
	end
end
-- cf = its point, len studs long behind it; spin turns the ribbon round the shaft
local function arrow(c: Bag): (CFrame?, number?, number?, number?) -> ()
	local m = inked(c, "Arrow")
	local shaft, core = solid(m, "tube", DRESS), solid(m, "tube", MINT)
	local wrap = {}
	for i = 1, 30 do wrap[i] = solid(m, "box", i % 5 == 0 and SAGE or EMERALD) end
	local add, head = sculpt(m)
	-- the head at size 1 is 3 long: a razor leaf in emerald, a white edge inside it, two barbs
	add("spike", EMERALD, V(1.3, 3, 0.34), CFrame.new(0, 0, 1.5) * A(-pi / 2, 0, 0))
	add("spike", DRESS, V(0.72, 2.7, 0.46), CFrame.new(0, 0, 1.55) * A(-pi / 2, 0, 0))
	add("spike", EMERALD, V(0.34, 2.6, 1.0), CFrame.new(0, 0, 1.7) * A(-pi / 2, 0, 0))
	for i = 0, 3 do
		add("spike", i % 2 == 0 and MINT or SAGE, V(0.34, 1.5, 0.2), A(0, 0, i * pi / 2) * CFrame.new(0.52, 0, 2.95) * A(0, 0.42, 0) * A(-pi / 2, 0, 0))
	end
	add("ball", GOLD, V(0.62, 0.62, 0.5), CFrame.new(0, 0, 3))
	local vanes = {}
	for i = 1, 12 do vanes[i] = { solid(m, "ball", i <= 4 and BREEZE or i <= 8 and MINT or SAGE), solid(m, "box", WHITE) } end
	return function(cf, len, thick, spin)
		if not cf or not len or not thick or len < 0.5 or thick < 0.03 then
			shaft.CFrame, core.CFrame = AWAY, AWAY
			for _, q in wrap do q.CFrame = AWAY end
			for _, q in vanes do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
			head()
			return
		end
		local z = thick
		local turn = spin or 0
		head(cf * A(0, 0, turn), z)
		tube(shaft, cf * V(0, 0, 2.6 * z), cf * V(0, 0, len), 0.34 * z)
		tube(core, cf * V(0, 0, len * 0.72), cf * V(0, 0, len + 0.15 * z), 0.46 * z)
		local function helix(u: number): Vector3
			local a = u * TAU * 3.2 + turn * 2
			local r = 0.27 * z * (1 + u)
			return V(cos(a) * r, sin(a) * r, lerp(3 * z, len * 0.95, u))
		end
		local a = helix(0)
		for i, q in wrap do
			local b = helix(i / #wrap)
			q.Size, q.CFrame = V(0.1 * z, 0.24 * z, (b - a).Magnitude * 1.2), cf * CFrame.lookAt((a + b) / 2, b, V((a.X + b.X), (a.Y + b.Y), 0.001))
			a = b
		end
		for i, q in vanes do -- three rows of four feathers, swept back
			local row, side = floor((i - 1) / 4), (i - 1) % 4
			local o = cf * A(0, 0, turn * 0.6 + side * pi / 2) * CFrame.new(0.2 * z, 0, len - (2.6 - row * 0.95) * z) * A(0, -1.12, 0) * CFrame.new(0.85 * z, 0, 0)
			q[1].Size, q[1].CFrame = V((2 - row * 0.12) * z, 0.12 * z, 0.62 * z), o
			q[2].Size, q[2].CFrame = V(1.6 * z, 0.16 * z, 0.06 * z), o
		end
	end
end

------------------------------------------------------------------ shared with PowerFX
local Props = {
	paints = paints, ribbon = ribbon, coil = coil, circle = circle, leaves = leaves, around = around, thrown = thrown, tornado = tornado,
	spirit = spirit, arrow = arrow, gust = gust, spark = spark, across = across, longbow = longbow, pinions = pinions, crown = crown,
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
	-- a light at his back, so dark hair keeps an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK, 1))
		q.Name, q.Size = "WindRim", V(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("EAFBEF"), 20, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), power end
	end

	------------------------------------------------------------------ the prodigy
	local SHOULDER = V(-1.5, 0.92, -0.2) -- where she hovers when she has nothing to do, in body radii
	-- The model wears the spirit and the grimoire as one mesh. Here they come apart: a book on his hip, and a spirit
	-- who flies where the scene sends her. Also the merged form and the bow; all of it follows the pose that is drawn
	local function gear(c: any): any
		local rig = c.rig
		local self = {
			at = nil :: CFrame?, -- where the spirit is; nil = by his shoulder
			size = 1, pose = { arms = -0.5 } :: SpiritPose,
			open = 0, flap = 0, crown = 0,
			bow = 0, pull = 0, dir = V(0, 0, -1), tilt = -0.4, bolt = 0, spin = 0, -- bolt = the arrow on the string, studs long
			tip = Vector3.zero, spiritCf = AWAY, mask = nil :: any,
		}
		self.mask = function(): (Vector3, number) return c.pose.cf.Position, c.pose.scale * 1.1 end
		local fairy = spirit(c)
		local own = rig.formId == "WindProdigy" -- a hero who copies him keeps what he carries himself
		local addBook, book = sculpt(inked(c, "Grimoire"))
		if own then
			for s = -1, 1, 2 do
				addBook("box", BOOK, V(0.46, 0.58, 0.045), CFrame.new(0, 0, s * 0.09))
				for i = -1, 1, 2 do addBook("box", GOLD, V(0.11, 0.11, 0.06), CFrame.new(0.19, i * 0.25, s * 0.09)) end
			end
			addBook("box", BOOK, V(0.05, 0.58, 0.22), CFrame.new(-0.22, 0, 0))
			addBook("box", PAGE, V(0.4, 0.52, 0.14), CFrame.new(0, 0, 0))
			addBook("ball", EMERALD, V(0.16, 0.2, 0.08), CFrame.new(0, 0, -0.115))
			rig:_show("Gear", false)
		end
		local wings, half, draw, nocked = pinions(c), crown(c), longbow(c), arrow(c)
		for _, a in c.crew do -- the wind here is painted by hand, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or c.pose
			local z, t = p.scale, os.clock()
			local sway = CFrame.Angles(r.sway.X, r.sway.Y, r.sway.Z)
			if own then
				r:_show("Gear", false)
				book(p.cf * sway * CFrame.new(V(0.95, -0.95, -0.42) * z) * A(0.2, -0.9, 0.2), z)
			end
			self.home = p.cf * CFrame.new((SHOULDER + V(0.06 * sin(t * 2.1), 0.1 * sin(t * 3.3), 0)) * z) * A(0, -0.25, 0.08 * sin(t * 2.7))
			self.spiritCf = self.at or self.home
			fairy(self.spiritCf, self.size, self.pose)
			wings(p.cf * sway, z, self.open, self.flap)
			half(p.cf * sway, z, self.crown)
			local held = CFrame.new(r:HandWorld(true).Position) * CFrame.lookAt(Vector3.zero, self.dir) * A(0, 0, self.tilt)
			local nock = draw(held, self.bow * z, self.pull)
			self.tip = nock + self.dir * self.bolt
			nocked(self.bolt > 0.5 and self.bow > 0.3 and CFrame.lookAt(self.tip, self.tip + self.dir) or nil, self.bolt, 0.72 * math.min(1, self.bolt / 6), self.spin)
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			if own then rig:_show("Gear", true) end
		end })
		return self
	end
	-- a hand sent to a place in the world
	local function grab(p: any, at: Vector3): CFrame
		return CFrame.new(p.cf:PointToObjectSpace(at) / p.scale)
	end
	local REST_R, REST_L = CFrame.new(1.28, -0.3, -0.25), CFrame.new(-1.28, -0.3, -0.25)
	local function stand(p: any, k: number)
		p.rf, p.lf = CFrame.new(0.42 + 0.2 * k, -1.45, 0.26 * k), CFrame.new(-0.42 - 0.2 * k, -1.45, -0.28 * k)
	end
	local function toward(at: Vector3, way: Vector3, bank: number?): CFrame -- how she flies: on her front, along her way
		way = way.Magnitude > 0.01 and way.Unit or V(0, 0, -1)
		return CFrame.lookAt(at, at + way) * A(-0.85, 0, bank or 0)
	end

	------------------------------------------------------------------ Q: a tower of wind that walks the lane
	function scenes.ToweringTornado(c)
		local p, S, pos = begin(c)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local side = pos.X > 0 and -1 or 1
		local boss = V(c.data.BossPosition.X, FLOOR, c.data.BossPosition.Z + 5)
		local lane = V(clamp(pos.X, -20, 20), FLOOR, clamp(pos.Z - 14, -18, 16))
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local coils = { ribbon(w, 34), ribbon(w, 34), ribbon(w, 26), ribbon(w, 18) }
		local storm = tornado(c, w)
		local fly = leaves(c, 26, 0.62, g.mask)
		FX.Mood(SAGE, -0.1, 0.25, -0.05)

		-- 1. one arm goes up and stirs the air
		local eye1, look1 = pos + V(-2.8 * side, 3.3, -12.8), pos + mid + V(0, 1.1, 0)
		local UP = 0.5
		local function stir(t: number): (CFrame, number)
			local a = 9 * t + 11 * t * t
			return CFrame.new(0.42 + 0.34 * cos(a), 1.5, -0.2 - 0.34 * sin(a)), a
		end
		local function wind(foot: CFrame, i: number, e: number, spin: number): (Path, Path)
			if i == 1 then return coil(foot, 1.4, 0.1, 1.0 * S * e, 2.1 * S, 1.6 * S, spin) end
			return coil(foot, 1.7, 2.55 * S, (2.55 + 0.85 * e) * S, 1.35 * S, 0.6 * S, spin + pi)
		end
		run(c, UP, function(k, dt, t)
			local e = smooth(seg(k, 0, 0.45))
			local hand, a = stir(t)
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0.12 * side * (1 - e), S, 0.16 * sin(k * pi), rad(4 * e))
			stand(p, 0.6 * e)
			p.rh, p.lh = REST_R:Lerp(hand, e), REST_L:Lerp(CFrame.new(-1.32, -0.5, 0.1), e)
			g.pose = { arms = 0.9 * e, flap = 30 }
			light(pos + mid + V(2.5, 4, 4), 0.8)
			local foot = CFrame.new(pos + V(0, 0.3, 0))
			for i = 1, 2 do -- two ribbons climb round him
				local f, up = wind(foot, i, e, t * 9)
				coils[i](e > 0.05 and f or nil, up, 0.8 * e, 0.05, 0.25 + 0.75 * e)
			end
			local over = CFrame.new(p.cf * (V(0.42, 1.62, -0.2) * S)) * A(0.1, 0, 0.12)
			coils[3](circle(over, S * lerp(0.4, 1.35, e)), V(0, 1, 0), 0.75 * e, a / TAU - 0.72, a / TAU)
			coils[4](circle(over * CFrame.new(0, 0.35, 0), S * lerp(0.3, 0.8, e)), V(0, 1, 0), 0.5 * e, a / TAU - 0.3, a / TAU + 0.3)
			fly(around(pos, 1.7 * S, 2.1 * S, 4.4 * S, t), e)
			if c.once("in") then FX.Sound("wind", 1.3, 1, 0.8); gust(pos + V(0, 0.3, 0), 6, 0.4) end
			if every(t, dt, 8) then FX.Sound("swing", 1.1 + k * 0.5, 0.45) end
			cam(eye1 + V(0.5 * side, 0.3, 1.5) * smooth(k), look1, lerp(52, 47, k), side * lerp(-4, 1, k))
		end)

		-- 2. down comes the arm, and it stands up on the lane, walks once round and is flung at the boss
		show(function(at) return flatFar(at, lane) > 13 and flatFar(at, pos) > 7 and flatFar(at, pos + V(12 * side, 0, 11)) > 13 end)
		local eye2, look2 = pos + V(12.5 * side, 7.5, 13), lane + V(0, 5.2, 2)
		local THROW = 1.06
		local function walk(t: number): (CFrame, number, number) -- foot, height, width
			local up = spring(seg(t, UP + 0.04, 0.86))
			local a = smooth(seg(t, 0.6, THROW)) * TAU
			local at = lane + V(sin(a) * 5.5 * side, 0.2, cos(a) * 5.5)
			local go = inn(seg(t, THROW, hit), 1.7)
			at = at:Lerp(boss + V(0, 3, 0), go) + V(0, 4 * sin(go * pi), 0)
			local lean = CFrame.new(at) * A(-0.95 * sin(go * pi * 0.75), 0, 0.16 * sin(a))
			return lean, 14 * up * (1 - 0.15 * go), 5.4 * up * (1 + 0.15 * go)
		end
		local function sweep(k: number) -- the arm: from over his head to pointing down the lane
			local e = out(seg(k, 0, 0.3), 2)
			local fling = smooth(seg(k, 0.66, 0.95))
			p.cf = body(pos, side * -0.28 * sin(k * pi), S, 0, rad(lerp(4, -12, e) - 5 * fling))
			stand(p, 1)
			p.rh = CFrame.new(0.42, 1.5, -0.2):Lerp(CFrame.new(0.55 + 0.35 * side * cos(k * 9) * (1 - fling), 0.1, -1.5), e):Lerp(CFrame.new(0.62, 0.85, -1.42), fling)
			p.lh = CFrame.new(-1.32, -0.5, 0.1):Lerp(CFrame.new(-1.38, -0.15, 0.45), e)
		end
		run(c, hit, function(k, dt, t)
			face(p, "Open", k < 0.35 and "Open" or "Smirk")
			sweep(k)
			g.pose = { arms = 0.2, flap = 34 }
			light(pos + mid + V(0, 5, 4), 1.2)
			local foot, h, r = walk(t)
			storm(foot, h, r, t * 17)
			local loose = seg(k, 0, 0.25)
			for i = 1, 2 do -- the two that were round him are pulled into it
				local f, up = wind(CFrame.new((pos + V(0, 0.3, 0)):Lerp(foot.Position, inn(loose, 2))), i, 1, t * 11)
				coils[i](loose < 1 and f or nil, up, 0.95, 0, 1, loose)
			end
			coils[3](); coils[4]()
			local ground = CFrame.new(V(foot.X, FLOOR + 0.35, foot.Z))
			if t < THROW then -- what it drags along the road
				coils[3](circle(ground, r * 1.1), V(0, 1, 0), 0.9, -t * 3, -t * 3 + 0.6)
				coils[4](circle(ground, r * 0.75), V(0, 1, 0), 0.6, -t * 4, -t * 4 + 0.5)
			end
			fly(around(foot.Position, r * 0.4, r * 1.5, h, t * 1.3), 1.5)
			if c.once("sweep") then FX.Sound("swing", 0.7, 1.4); FX.Sound("wind", 0.8, 1.6, 1); FX.Shake(0.8); FX.Puffs(lane + V(0, 0.4, 5), 7, 6, 1.1, DUST, 0.45, 1.6) end
			if every(t, dt, 7) then FX.Shake(0.45); FX.Puffs(V(foot.X, FLOOR + 0.4, foot.Z), 2, 6, 0.9, DUST, 0.35, 1) end
			if t > THROW and c.once("fling") then FX.Sound("swing", 0.55, 1.8); FX.Sound("blast", 1.3, 0.8); FX.SpeedLines(hit - THROW, BREEZE); FX.Shake(1.2); gust(foot.Position, 9, 0.35) end
			local z, far = smooth(seg(k, 0, 0.7)), smooth(seg(t, THROW - 0.05, hit))
			cam(eye2 + V(-2 * side, 0.8, -1.5) * z, look2:Lerp(boss + V(0, 7, 4), 0.62 * far), lerp(62, 57, z) - 4 * far, side * lerp(4, -4, z))
		end)

		-- 3. it breaks on him; the leaves take their time
		local foot, h, r = walk(hit)
		local mark = boss + V(0, 7, 2)
		CameraRig.Hit(1.4); FX.ImpactFrame(MINT); FX.Shake(2.2)
		FX.Sound("blast", 0.8, 1.5); FX.Sound("wind", 0.9, 1.6, 0.7); FX.Sound("punch", 0.8, 1.1)
		spark(mark, 5); gust(across(mark, V(0, 0, 1)), 11, 0.34); gust(boss + V(0, 0.4, 0), 14, 0.42)
		FX.Puffs(boss + V(0, 0.6, 1), 8, 9, 1.4, DUST, 0.45, 2)
		local burst = thrown(function(i)
			local a = i * 2.4
			return mark + V(0, 0, 1), V(cos(a) * 20, rng:NextNumber(2, 20), rng:NextNumber(8, 34))
		end)
		eye2 += V(-2 * side, 0.8, -1.5)
		look2 = look2:Lerp(boss + V(0, 7, 4), 0.62)
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(k, 0.15, 0.85))
			face(p, "Open", "Smirk")
			sweep(1)
			p.cf = p.cf:Lerp(body(pos, 0, S), rest)
			stand(p, 1 - rest)
			p.rh, p.lh = p.rh:Lerp(REST_R, rest), p.lh:Lerp(REST_L, rest)
			g.pose = { arms = lerp(1, -0.4, rest) }
			light(pos + mid + V(0, 5, 4), 1.2 * (1 - k))
			storm(foot, h * (1 + T), r * (1 + 2.5 * T), t * 17, seg(T, 0, 0.26))
			coils[3](); coils[4]()
			fly(burst(T, 0.4), 1.7 * (1 - seg(k, 0.8, 1)))
			settle(seg(T, 0.1, 0.38), eye2, look2, 53, side * -4)
			if T > 0.16 and c.once("clear") then show() end
		end)
	end

	------------------------------------------------------------------ E: she keeps the back line
	function scenes.TailwindRescue(c)
		local p, S, pos = begin(c)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local side = pos.X > 0 and -1 or 1
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local cloth = { ribbon(w, 44), ribbon(w, 44), ribbon(w, 36) }
		local rises, rings = {}, {}
		for i = 1, 9 do rises[i] = ribbon(w, 9) end
		for i = 1, 5 do rings[i] = ribbon(w, 18) end
		local wake = ribbon(w, 20)
		local fly = leaves(c, 26, 0.6, g.mask)
		FX.Mood(SAGE, -0.08, 0.25, -0.05)

		-- 1. palm up; she steps off his shoulder and onto it
		local PALM = CFrame.new(-1.62, 0.02, -0.98) * A(0, 0, rad(-90))
		local OFF, ON, GO = 0.08, 0.36, 0.45
		local eye1, look1 = pos + V(-4.6, 4, -11.8), pos + mid + V(-1.1, 0.75, 0)
		local function offer(e: number)
			p.cf = body(pos, 0.14 * e, S, 0, rad(3 * e))
			stand(p, 0.5 * e)
			p.lh, p.rh = REST_L:Lerp(PALM, e), REST_R:Lerp(CFrame.new(1.3, -0.45, 0.1), e)
		end
		local perch = pos
		run(c, GO, function(k, dt, t)
			local e = out(seg(t, 0, 0.26), 2)
			face(p, "Open", "Smirk")
			offer(e)
			light(pos + mid + V(2.5, 4, 4), 0.8)
			local home = p.cf * (SHOULDER * S)
			perch = p.cf * (PALM.Position * S) + V(0, 1.72, 0)
			g.size = lerp(1, 1.5, smooth(seg(t, OFF, ON)))
			local f = smooth(seg(t, OFF, ON))
			local at = home:Lerp(perch, f) + V(-1.1 * sin(f * pi), 0.9 * sin(f * pi), 0)
			g.at = CFrame.new(at) * A(0, lerp(-0.25, 0.3 - TAU, f), 0.25 * sin(f * pi))
			g.pose = { arms = lerp(-0.4, 0.95, seg(t, ON - 0.06, GO)), flap = 34, kick = 0.3 + 0.5 * sin(f * pi) }
			wake(f > 0.05 and function(u: number): Vector3
				local q = smooth(u)
				return home:Lerp(perch, q) + V(-1.1 * sin(q * pi), 0.9 * sin(q * pi) - 0.35, 0)
			end or nil, V(0, 1, 0.3), 0.28, math.max(0, f - 0.6), f, seg(t, ON, GO))
			fly(around(perch - V(0, 2.6, 0), 1.7, 2.6, 2.2, t), 0.55 * e)
			if c.once("in") then FX.Sound("chime", 1.5, 0.8); FX.Sound("wind", 1.6, 0.6, 0.6) end
			if t > ON and c.once("on") then FX.Sound("tick", 1.9, 0.9); gust(perch - V(0, 0.8, 0), 2.8, 0.3) end
			cam(eye1 + V(0.6, 0, 1.8) * smooth(k), look1, lerp(48, 42, k), lerp(4, 0, k))
		end)

		-- 2. along the back line, kerb to kerb, and the air stands up behind her
		wake()
		show(function(at) return at.Z < pos.Z - 4 and flatFar(at, pos) > 7 end)
		local eye2, look2 = V(15 * side, FLOOR + 15, 49), V(-3 * side, FLOOR + 3, 21)
		local FROM, CORNER, DONE = perch, V(-HALF * side, FLOOR + 3.4, BACK), 1.12
		local function path(u: number): Vector3
			return V(lerp(-HALF, HALF, u) * side, FLOOR + 3.4 + 0.8 * sin(u * 7), BACK + 0.9 * sin(u * 9))
		end
		local function barrier(u: number, t: number, lift: number, gone: number)
			for i, q in cloth do
				local h = ({ 2.3, 5, 0.9 })[i]
				q(u > 0.01 and function(v: number): Vector3
					local x = lerp(-HALF, HALF, v) * side
					local a = v * (9 + i) - t * 9 + i * 2
					return V(x, FLOOR + (h + 0.45 * sin(a)) * lift, BACK + 0.8 * cos(a) + (i - 2) * 0.3)
				end or nil, V(0, 0, 1), ({ 3.6, 2.3, 1.3 })[i] * lift, 0, u, gone)
			end
			for i, q in rises do -- drafts going straight up
				local v = (i - 0.5) / #rises
				local s = (t * 2.3 + i * 0.37) % 1
				local x = lerp(-HALF, HALF, v) * side
				q(u > v and function(b: number): Vector3
					return V(x + 0.7 * sin(b * 5 + i), FLOOR + 0.3 + 8.5 * lift * b, BACK + 0.7 * cos(b * 5 + i))
				end or nil, V(0, 0, 1), 0.75, math.max(0, s * 1.3 - 0.45), math.min(1, s * 1.3), gone)
			end
			for i, q in rings do -- rings floating up through it
				local v = (i - 0.5) / #rings
				local s = (t * 1.5 + i * 0.43) % 1
				local at = V(lerp(-HALF, HALF, v) * side, FLOOR + 0.6 + 7 * s * lift, BACK)
				q(u > v and circle(CFrame.new(at) * A(0.2 * sin(t * 4 + i), 0, 0.2 * cos(t * 4 + i)), 2.2 + 0.7 * sin(s * pi)) or nil, V(0, 1, 0), 0.6 * sin(s * pi), t, t + 0.92, gone)
			end
		end
		local function lineLeaves(t: number, u: number): (number, number) -> (Vector3?, number?)
			return function(i, seed)
				local v = (i * 0.618 + seed * 0.1) % 1
				if v > u then return nil, nil end
				local s = (t * (0.9 + seed) + seed * 7) % 1
				return V(lerp(-HALF, HALF, v) * side + sin(t * 4 + i) * 1.2, FLOOR + 0.4 + s * 9, BACK + cos(t * 5 + i) * 1.6), sin(s * pi)
			end
		end
		run(c, hit, function(k, dt, t)
			local send = smooth(seg(k, 0, 0.28))
			face(p, "Open", k < 0.4 and "Open" or "Smirk")
			offer(1)
			p.cf *= A(0, 0.35 * side * send, 0) -- his hand follows her
			p.lh = PALM:Lerp(CFrame.new(-1.6, 0.35, -0.75), send)
			light(pos + mid + V(0, 5, -4), 1.2)
			local a = smooth(seg(t, GO, 0.62))
			local u = seg(t, 0.62, DONE)
			local at = u > 0 and path(u) or FROM:Lerp(CORNER, a) + V(0, 3 * sin(a * pi), 0)
			local way = u > 0 and path(u + 0.02) - at or CORNER - FROM
			g.at, g.size = toward(at, way, 0.5 * sin(t * 12)), lerp(1.5, 2.7, a)
			g.pose = { arms = 0, flap = 44, kick = 0.1 }
			wake(a > 0.05 and a < 1 and function(v: number): Vector3
				return FROM:Lerp(CORNER, v) + V(0, 3 * sin(v * pi), 0)
			end or nil, V(0, 1, 0), 1.1, math.max(0, a - 0.55), a)
			barrier(u, t, 0.85 + 0.15 * u, 0)
			fly(lineLeaves(t, u), 1.35)
			if c.once("go") then FX.Sound("lunge", 1.4, 1.1); FX.Sound("wind", 1.1, 1.4, 0.9); FX.Shake(0.6); gust(FROM, 4.5, 0.32); FX.SpeedLines(0.2, BREEZE) end
			if u > 0 and every(t, dt, 9) then FX.Sound("swing", 1.4 + u * 0.4, 0.6); FX.Puffs(V(at.X, FLOOR + 0.4, BACK), 2, 3.5, 0.8, DUST, 0.35, 1.2) end
			local z = smooth(k)
			cam(eye2 + V(-5 * side, -1.5, 0) * z, look2 + V(3 * side, 0, 0) * z, lerp(66, 61, z), side * lerp(-5, 3, z))
		end)

		-- 3. the whole line lifts at once
		CameraRig.Hit(1.2); FX.ImpactFrame(MINT); FX.Shake(1.9)
		FX.Sound("blast", 1.2, 1.2); FX.Sound("wind", 0.9, 1.7, 0.8); FX.Sound("chime", 1.1, 1)
		for i = 1, 3 do gust(V((i - 2) * 19, FLOOR + 0.4, BACK), 8, 0.36 + i * 0.03) end
		spark(V(0, FLOOR + 5.5, BACK), 4.5)
		local last = g.at.Position
		eye2 += V(-5 * side, -1.5, 0); look2 += V(3 * side, 0, 0)
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(k, 0.1, 0.7))
			face(p, "Open", "Smirk")
			offer(1 - rest)
			p.cf *= A(0, 0.35 * side * (1 - rest), 0)
			p.lh = CFrame.new(-1.6, 0.35, -0.75):Lerp(REST_L, rest)
			light(pos + mid + V(0, 5, -4), 1.2 * (1 - k))
			local back = smooth(seg(T, 0.04, 0.34)) -- she is back at his shoulder before anybody has looked
			local home = g.home.Position
			local at = last:Lerp(home, back) + V(0, 4 * sin(back * pi), 0)
			g.at, g.size = back < 1 and toward(at, home - last, 0) or nil, lerp(2.7, 1, back)
			g.pose = { arms = back < 1 and 0 or 0.9, flap = 34 }
			barrier(1, t, 1 + 0.55 * out(seg(T, 0, 0.12)), seg(T, 0.14, 0.42))
			fly(lineLeaves(t, 1), 1.35 * (1 - seg(T, 0.2, 0.44)))
			settle(seg(T, 0.12, 0.46), eye2, look2, 61, side * 3)
			if T > 0.18 and c.once("clear") then show() end
		end)
	end

	------------------------------------------------------------------ R: two of them, one arrow
	function scenes.GaleArrowDive(c)
		local small = c.S
		local p, S = begin(c, 2.2)
		local home = c.pos
		local pos = V(clamp(home.X, -9, 9), FLOOR, clamp(home.Z, 12, 20))
		c.pos = pos
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local heart = pos + mid
		local show = clearing(c)
		local g, light, w = gear(c), backlight(c), paints(c)
		local trail = { ribbon(w, 30), ribbon(w, 24) }
		local loops = { ribbon(w, 26), ribbon(w, 26), ribbon(w, 26) }
		local rings = {}
		for i = 1, 7 do rings[i] = ribbon(w, 18) end
		local fly = leaves(c, 34, 0.7, g.mask)
		g.size = 1.15
		FX.Mood(SAGE, -0.14, 0.3, -0.12)

		-- 1. a hand goes up, and she is round him faster than the leaves can follow
		local LIFT = CFrame.new(1.12, 0.85, -0.95) * A(rad(70), 0, 0)
		local eye1, look1 = heart + V(-2.6, -0.2, -12.4), heart + V(0.1, 0.55, 0)
		local function orbit(t: number): Vector3
			local a = -0.9 + 5.2 * t + 4.4 * t * t
			return heart + V(cos(a) * 1.72 * S, (0.35 + 0.75 * sin(a * 0.5 + 0.6)) * S, sin(a) * 1.72 * S)
		end
		run(c, 1.0, function(k, dt, t)
			local e = smooth(seg(t, 0.1, 0.55))
			face(p, t < 0.42 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, 0.1 * (1 - k), S, 0.12 * e, rad(2 * e))
			stand(p, 0.3 * e)
			p.rh, p.lh = REST_R:Lerp(LIFT, e), REST_L
			light(heart + V(2.5, 4, 4), 0.8)
			local off = smooth(seg(t, 0, 0.16))
			local at = (heart + SHOULDER * S):Lerp(orbit(t), off)
			local way = orbit(t + 0.02) - orbit(t)
			g.at = CFrame.lookAt(at, at + way) * A(-0.6 * off, 0, 0.35)
			g.pose = { arms = -0.2, flap = 40, kick = 0.4 }
			for i, q in trail do
				local long = i == 1 and 0.34 or 0.2
				q(function(u: number): Vector3
					return orbit(math.max(0, t - long * (1 - u))) - V(0, i == 1 and 0.15 or 0.75, 0)
				end, V(0, 1, 0), (i == 1 and 0.85 or 0.45) * off)
			end
			fly(around(pos + V(0, 0.4, 0), 1.6 * S, 2.3 * S, 3.6 * S, t), e)
			if c.once("in") then FX.Sound("wind", 1.1, 1, 1.2); FX.Sound("chime", 1.3, 0.9) end
			if t > 0.42 and c.once("eyes") then FX.Sound("tick", 1.6, 1); gust(pos + V(0, 0.3, 0), 9, 0.5) end
			if every(t, dt, 6) then FX.Sound("swing", 1.5 + 0.4 * k, 0.45) end
			cam(eye1 + V(1.2, 0.5, 2.2) * smooth(k), look1, lerp(50, 44, smooth(k)), lerp(-5, 2, k))
		end)

		-- 2. arms wide: she goes in at the heart, and comes out as wings
		local from, IN = orbit(1), 1.28
		local over = heart + V(-1.2, 2.2 * S, -2.6 * S)
		run(c, 2.2, function(k, dt, t)
			local wide = out(seg(t, 1.0, 1.22), 2)
			local open = spring(seg(t, 1.32, 1.95))
			face(p, t > 1.12 and t < 1.42 and "Shut" or "Open", t > IN and t < 1.5 and "Open" or "Smirk")
			p.cf = body(pos, 0, S, 1.5 * smooth(seg(t, IN, 1.75)) + 0.12 * sin(t * 5), rad(lerp(2, 9, wide) - 5 * open))
			p.rf, p.lf = CFrame.new(0.4, -1.45, 0.1 + 0.2 * open) * A(-0.35 * open, 0, 0), CFrame.new(-0.4, -1.38, 0.05 + 0.4 * open) * A(-0.55 * open, 0, 0)
			p.rh = LIFT:Lerp(CFrame.new(1.68, 0.38, -0.15), wide)
			p.lh = REST_L:Lerp(CFrame.new(-1.68, 0.38, -0.15), wide)
			light(p.cf.Position + V(0, 5, 3), 1)
			local f = seg(t, 1.0, IN)
			if f < 1 then -- up, a breath, and down into him
				local a, b = out(seg(f, 0, 0.55), 2), inn(seg(f, 0.5, 1), 2)
				local at = from:Lerp(over, a):Lerp(p.cf * V(0, -0.35 * S, -0.9 * S), b)
				g.at = CFrame.lookAt(at, heart) * A(-0.9 * b, 0, 0)
				g.size, g.pose = 1.15 * (1 - 0.55 * b), { arms = lerp(1, 0, b), flap = 44 }
				trail[1](b > 0.02 and function(u: number): Vector3 return over:Lerp(at, u) end or nil, V(1, 0, 0), 0.9)
			else
				g.size = 0
				trail[1]()
			end
			trail[2]()
			if f >= 1 and c.once("merge") then
				local chest = p.cf * V(0, -0.2 * S, -1.1 * S)
				CameraRig.Hit(0.6); FX.Shake(1.9); FX.Flash(BREEZE, 0.3, 0.16)
				FX.Sound("blast", 1.1, 1.3); FX.Sound("wind", 0.7, 1.8, 1.1); FX.Sound("chime", 0.9, 1.1)
				spark(p.cf * V(0, -0.72 * S, -1.2 * S), 3.2)
				for i = 1, 3 do gust(across(chest + V(0, 0, i * 0.5), V(0, 0, -1)), 4 + i * 3.4, 0.3 + i * 0.09) end
				gust(pos + V(0, 0.3, 0), 16, 0.55)
				FX.Puffs(pos + V(0, 0.4, 0), 9, 10, 1.2, DUST, 0.5, 1.4)
			end
			g.open, g.flap = open, 0.16 * sin((t - 1.3) * 7) * open
			g.crown = spring(seg(t, 1.5, 1.85))
			if t > 1.34 and c.once("wings") then FX.Sound("swing", 0.55, 1.6); FX.Shake(0.9) end
			if t > 1.55 and c.once("crown") then FX.Sound("steel", 1.7, 0.7) end
			local up = smooth(seg(t, IN, 1.5))
			for i, q in loops do -- big loose turns of air round the two of them
				local cf = CFrame.new(p.cf.Position + V(0, (i - 2) * 1.6 - 0.8, 0)) * A(0.16 * i - 0.3, 0, 0.14 * (i - 2))
				q(up > 0 and t < 2.12 and circle(cf, (1.7 + 0.35 * i) * S * up) or nil, cf.UpVector, 0.85, t * (1.9 + i * 0.2), t * (1.9 + i * 0.2) + 0.62, seg(t, 1.9, 2.12))
			end
			fly(around(pos + V(0, 0.4, 0), 1.9 * S, 3 * S, 4.4 * S, t), 1.15)
			-- held on his chest until she is in, then once round him, wings and all, and home to his face
			local z = smooth(seg(t, 1.3, 2.08))
			local a = lerp(-0.12, 0.62 - TAU, z)
			local d = lerp(10.6, 15.5, smooth(seg(t, 1.26, 1.5))) - 2.4 * smooth(seg(t, 1.9, 2.2))
			cam(p.cf.Position * V(1, 0.4, 1) + V(0, heart.Y * 0.6, 0) + V(-sin(a) * d, lerp(0.3, 1.8, sin(z * pi)), -cos(a) * d), p.cf.Position + V(0, 0.5, 0), lerp(46, 53, smooth(seg(t, 1.26, 1.5))), lerp(2, -4, sin(z * pi)))
		end)
		for _, q in loops do q() end

		-- 3. the bow
		local YAW = -0.72
		local target = V(c.data.BossPosition.X, FLOOR + 7, c.data.BossPosition.Z + 3)
		heart += V(0, 1.4, 0) -- the wings hold him off the road, there is room for the bow
		local base = heart + V(1.22 * S, -0.46 * S, 0) -- under his eyes, along the cheek
		local dir = (target - base).Unit
		local GRIP = base + dir * 1.5 * S
		local BOW, FULL = 0.7, 1.95
		local turned = CFrame.lookAt(Vector3.zero, dir * V(1, 0, 1)) * A(0, YAW, 0)
		local function hold(k: number, d: number) -- k = bow arm out, d = string back
			p.cf = CFrame.new(heart) * turned * A(rad(3 * d), 0, rad(-3 * d))
			p.rf, p.lf = CFrame.new(0.62, -1.45, 0.3), CFrame.new(-0.62, -1.45, -0.25)
			p.lh = CFrame.new(-1.68, 0.38, -0.15):Lerp(grab(p, GRIP), k)
			p.rh = CFrame.new(1.68, 0.38, -0.15):Lerp(grab(p, GRIP - dir * (0.28 + FULL * d) * BOW * S), k)
		end
		g.dir = dir
		local eye3, look3 = heart + V(7.5, 1.6, -12.4), heart + V(0.6, 0.1, -1.6)
		run(c, 3.0, function(k, dt, t)
			local raise, d = out(seg(t, 2.2, 2.44), 2), smooth(seg(t, 2.46, 2.82))
			face(p, "Open", d > 0.6 and "Smirk" or "Open")
			hold(raise, d)
			g.bow, g.pull = BOW * spring(seg(t, 2.22, 2.5)), FULL * d + 0.02 * sin(t * 70) * d
			g.bolt, g.spin = 7.4 * out(seg(t, 2.36, 2.56)), t * 5 * d
			g.open, g.flap = 1, -0.25 * d + 0.05 * sin(t * 9)
			light(heart + V(-3, 5, 3), 0.9)
			local press = seg(t, 2.5, 2.98)
			for i, q in loops do -- air being squeezed onto the point
				local s = (press * 2.6 + i / 3) % 1
				local at = g.tip + dir * lerp(1.6, -1.4, s)
				local cf = across(at, dir)
				q(press > 0 and circle(cf, lerp(2.8, 0.45, s)) or nil, dir, 0.55 * sin(pi * math.min(1, s * 1.4)) * press, t * 3 + i, t * 3 + i + 0.8)
			end
			for i, q in trail do
				local f, up = coil(across(g.tip - dir * 0.4, dir), 1.5, -2.2, 0.8, 1.9 * press, 0.3, -t * 15 + i * pi)
				q(press > 0.05 and f or nil, up, 0.3 * press)
			end
			fly(function(i, seed) -- the leaves are drawn in too
				local s = (t * 1.7 + seed * 3) % 1
				local a = i * 2.4 + t * 6
				return g.tip + across(Vector3.zero, dir):VectorToWorldSpace(V(cos(a), 0, sin(a))) * lerp(6.5, 0.6, s) + dir * lerp(3, -1, s), sin(pi * s)
			end, 0.9 * press)
			if c.once("bow") then FX.Sound("steel", 1.3, 0.8); FX.Sound("wind", 1.4, 1, 0.8); gust(across(GRIP, dir), 4.5, 0.32) end
			if d > 0.05 and c.once("draw") then FX.Sound("charge", 1.1, 1.1); FX.Sound("tick", 0.7, 0.8) end
			if t > 2.84 and c.once("ready") then FX.Sound("tick", 1.9, 1.3); spark(g.tip, 3); FX.Shake(0.7) end
			local z = smooth(k)
			cam(eye3:Lerp(heart + V(12.6, 2.2, -7), z), look3:Lerp(heart + V(1.6, 0.2, -4), z), lerp(54, 46, z), lerp(5, -2, z))
		end)
		for _, q in loops do q() end

		-- 4. gone. The lens runs with it, all the way down the street
		show(function(at) return at.X < math.min(pos.X, 0) - 9 and at.Z < pos.Z - 6 end)
		local tip0 = g.tip
		local shaft = arrow(c)
		local LONG = 14
		local function where(k: number): Vector3 return tip0:Lerp(target, k ^ 1.2) end
		local function flight(tip: Vector3, t: number, len: number, thick: number, gone: number)
			shaft(len > 0.6 and CFrame.lookAt(tip, tip + dir) or nil, len, thick, t * 13)
			local tail = math.min(20, (tip - tip0).Magnitude + 4)
			for i = 1, 3 do
				local f, up = coil(across(tip - dir * 4.5, dir), 1.5, 0, -tail, 1.5, 3.4, t * 22 + i * TAU / 3)
				loops[i](f, up, 0.6, 0, 1, gone)
			end
		end
		g.bolt = 0
		FX.Sound("swing", 0.5, 2); FX.Sound("blast", 1.2, 1.4); FX.Sound("wind", 1.3, 1.8, 0.7); FX.Shake(1.6); FX.SpeedLines(hit - 3, BREEZE)
		gust(across(tip0, dir), 9, 0.3); spark(tip0, 4)
		for _, q in trail do q() end
		run(c, hit, function(k, dt, t)
			local e = out(seg(k, 0, 0.25))
			face(p, "Open", "Open")
			hold(1, 1)
			p.rh = p.rh:Lerp(CFrame.new(1.6, 0.3, 0.6), e)
			g.pull = FULL * (1 - spring(seg(k, 0, 0.3)))
			g.flap = 0.3 * e
			light(heart + V(-3, 5, 3), 0.9)
			local tip = where(k)
			flight(tip, t, lerp(7.4, LONG, out(seg(k, 0, 0.3))), lerp(0.72, 1.35, out(seg(k, 0, 0.3))), 0)
			for i, q in rings do -- each stays where the arrow went through and opens
				local v = i / (#rings + 1)
				local T = seg(k, v, math.min(1.2, v + 0.42))
				q(T > 0 and T < 1 and circle(across(where(v), dir), lerp(1.2, 4.6, out(T))) or nil, dir, 1 - 0.5 * T, i * 0.3, i * 0.3 + 0.96, inn(T, 2))
			end
			fly(function(i, seed)
				local v = seed * 16
				local a = i * 2.4 + t * 14
				return tip - dir * v + across(Vector3.zero, dir):VectorToWorldSpace(V(cos(a), 0, sin(a))) * (2.6 + v * 0.16), 1
			end, 0.8)
			if every(t, dt, 14) then FX.Puffs(V(tip.X, FLOOR + 0.4, tip.Z + 4), 2, 5, 1, DUST, 0.35, 1); FX.Shake(0.6) end
			local z = smooth(k)
			cam(tip + V(14, 2.2, 1):Lerp(V(9.5, 3, 14), z), tip + V(0, 0, 4.5):Lerp(V(0, 0.4, 1), z), lerp(52, 64, z), lerp(-2, 7, z))
		end)

		-- 5. through him; the ball rides what is left of the wind
		CameraRig.Hit(2); FX.ImpactFrame(MINT); FX.Shake(3)
		FX.Sound("blastBig", 0.9, 1.6); FX.Sound("cleave", 0.7, 1.7); FX.Sound("wind", 0.6, 2, 1.2)
		spark(target, 8)
		for i = 1, 3 do gust(across(target - dir * i, dir), 7 + i * 5, 0.28 + i * 0.07) end
		gust(V(target.X, FLOOR + 0.4, target.Z), 20, 0.5)
		FX.Puffs(V(target.X, FLOOR + 0.6, target.Z), 9, 12, 1.7, DUST, 0.5, 2.5)
		local burst = thrown(function(i)
			local a = i * 2.4
			return target, V(cos(a) * 30, sin(a) * 18 + 8, rng:NextNumber(6, 40))
		end)
		local eye5, look5 = target + V(9.5, 3, 14), target + V(0, 0.4, 1)
		local orb, set = sculpt(inked(c, "ChargedBall"))
		orb("ball", DRESS, Vector3.one, CFrame.new())
		orb("tube", EMERALD, V(0.2, 1.01, 1.01), CFrame.new())
		orb("ball", MINT, Vector3.one * 0.6, CFrame.new(0.24, 0, 0))
		orb("ball", MINT, Vector3.one * 0.6, CFrame.new(-0.24, 0, 0))
		local START, FAR, LAST = V(pos.X, FLOOR + 2.4, pos.Z), V(target.X, FLOOR + 2.4, target.Z + 5), V(home.X, FLOOR + 2.4, home.Z) -- up the arrow's road, then to where it is played from
		local GO, TURN, END = 0.3, 0.6, 0.94
		for _, q in rings do q() end
		watch(c, function(_, t)
			local T = t - hit
			-- he comes down where the ball is played from, and she steps out of him again
			local back = smooth(seg(T, 0.2, 0.62))
			face(p, "Open", "Smirk")
			p.scale = S
			hold(1, 1)
			local stance, rh, lh = p.cf, CFrame.new(1.6, 0.3, 0.6), p.lh
			p.scale = lerp(S, small, back)
			p.cf = stance:Lerp(CFrame.new(home + V(0, OrbHero.STAND * small, 0)), back) + V(0, 3.5 * sin(back * pi), 0)
			stand(p, 1 - back)
			p.rh, p.lh = rh:Lerp(REST_R, back), lh:Lerp(REST_L, back)
			g.pull, g.bow = 0, BOW * (1 - smooth(seg(T, 0.14, 0.36)))
			g.open, g.flap, g.crown = 1 - smooth(seg(T, 0.36, 0.7)), 0.3 * sin(T * 16) * (1 - back), 1 - smooth(seg(T, 0.4, 0.66))
			g.at, g.size, g.pose = nil, spring(seg(T, 0.66, 0.9)), { arms = 0.9 }
			light(p.cf.Position + V(0, 5, 4), 1.6 * (1 - seg(T, 0.7, 1.1)))
			flight(target - dir * 2 * (1 - seg(T, 0, 0.12)), t, LONG * (1 - inn(seg(T, 0.02, 0.2), 2)), 1.35, seg(T, 0.04, 0.34))
			fly(burst(T, 0.9), 1.6)

			local go, home2 = inn(seg(T, GO, TURN), 1.3), seg(T, TURN, END)
			local at = home2 > 0 and FAR:Lerp(LAST, home2) or START:Lerp(FAR, go)
			local on = T > GO - 0.06 and T < END
			set(on and CFrame.new(at) * A(-t * 26, 0, 0) or nil, 3)
			for i = 1, 2 do -- the road the arrow opened, and the ball in the middle of it
				local gone = seg(T, i == 1 and 0.5 or 0.62, i == 1 and 0.98 or 1.02)
				trail[i](function(u: number): Vector3
					return START:Lerp(FAR, u) + V((i == 1 and 0.6 or 1.5) * sin(u * 8 + t * 10 + i), i == 1 and -1.5 or -0.6, 0)
				end, V(0, 1, 0), i == 1 and 4.4 or 1.1, 0, i == 1 and 1 or go, T < GO and i == 2 and 1 or gone)
			end
			for i, q in rings do
				local v = i / (#rings + 1)
				local born = GO + (TURN - GO) * v ^ (1 / 1.3)
				local x = seg(T, born, born + 0.32)
				q(x > 0 and x < 1 and circle(CFrame.new(START:Lerp(FAR, v) - V(0, 1.6, 0)), lerp(1.4, 5.2, out(x))) or nil, V(0, 1, 0), 1.1 - 0.6 * x, i * 0.3, i * 0.3 + 0.96, inn(x, 2))
			end
			if T > GO and c.once("ball") then FX.Sound("lunge", 1.1, 1.3); FX.Sound("wind", 1.5, 1, 0.6); gust(START - V(0, 2, 0), 7, 0.3) end
			if home2 > 0 and c.once("bump") then FX.Sound("punch", 1.1, 1.1); FX.Shake(1.2); spark(FAR + V(0, 1, 0), 4); gust(FAR - V(0, 2, 0), 9, 0.34) end
			if T > END and c.once("home") then FX.Sound("land", 1.2, 0.9); gust(LAST - V(0, 2, 0), 5, 0.26) end
			if T < 0.16 then
				cam(eye5, look5, 64, 7)
			else
				settle(seg(T, 0.16, 0.72), eye5, look5, 64, 7)
			end
			if T > 0.4 and c.once("clear") then show() end
		end)
	end

	return scenes
end

return setmetatable({ Props = Props }, { __call = function(_, kit: any) return build(kit) end })
