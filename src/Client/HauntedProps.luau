--!strict
-- Curse Wardens. What the Haunted Ring Swordsman's kit is made of, shared by his cutscenes and PowerFX:
-- spectral swords, rings, painted glints, the guardian spirit and its beam. Built from parts, SmoothPlastic only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local hex = Color3.fromHex
local AWAY = CFrame.new(0, -160, 0)

local P = {}
P.AWAY = AWAY
P.INK, P.NIGHT, P.CURSE, P.LILAC = hex("140B22"), hex("2A1A4C"), hex("7B52C4"), hex("B9A2EC")
P.PALE, P.ICE, P.BONE, P.JOINT, P.SILVER = hex("ECEAF5"), hex("E3E6EE"), hex("A9A3E0"), hex("2B2752"), hex("D5DBE3")
P.COAT, P.CREST = hex("3A2A5C"), hex("8F97C4")
P.SLAB, P.SLAB2 = hex("6A6480"), hex("4E4866")

------------------------------------------------------------------ paint
-- one ink outline round everything in it; fill = flat paint over the shading, 1 = none
function P.Group(name: string, paint: Color3?, fill: number?, ink: Color3?): Model
	local m = Instance.new("Model")
	m.Name, m.Parent = name, FX.Folder
	local hl = Instance.new("Highlight")
	hl.FillColor, hl.FillTransparency = paint or P.ICE, fill or 1
	hl.OutlineColor, hl.OutlineTransparency = ink or P.INK, ink and 0 or 1
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	return m
end
-- box, ball (stretches), tube (along X), spike (stands up along +Y)
function P.Solid(m: Instance, shape: string, color: Color3, tr: number?): any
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
	q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = Enum.Material.SmoothPlastic, tr or 0, color, AWAY, m
	return q
end
function P.Tube(q: BasePart, a: Vector3, b: Vector3, w: number)
	q.Size = V(math.max(0.03, (b - a).Magnitude), w, w)
	q.CFrame = CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
end
-- a thin flat ring that runs from r0 to r1 and is gone
function P.Hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
	FX.Ring(where, r0, r1, color, t, "FX_Ring").Material = Enum.Material.SmoothPlastic
end
-- a painted star that turns towards the lens
function P.Glint(at: Vector3, size: number, t: number?)
	local lens = CameraRig.Override or (Workspace.CurrentCamera :: Camera).CFrame
	local d = lens.Position - at
	local flat = CFrame.lookAt(at, at + (d.Magnitude > 0.05 and d.Unit or V(0, 1, 0.01))) * A(pi / 2, 0, 0)
	for i, l: any in { { 1.25, P.INK }, { 1.05, P.LILAC }, { 0.8, Color3.new(1, 1, 1) } } do
		local q = FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * l[1], l[2], 0)
		q.Material = Enum.Material.SmoothPlastic
		FX.Fade(q, t or 0.3, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
	end
end
-- a ring with a body, lying flat in cf. draw() hides it
function P.Torus(m: Instance, n: number, color: Color3, tr: number?): (CFrame?, number?, number?) -> ()
	local list = {}
	for i = 1, n do list[i] = P.Solid(m, "box", color, tr) end
	return function(cf: CFrame?, r: number?, w: number?)
		if not cf or not r or not w or r < 0.02 or w < 0.01 then
			for _, q in list do q.CFrame = AWAY end
			return
		end
		local long = 2 * r * math.tan(pi / n) + w * 0.3
		for i, q in list do
			q.Size, q.CFrame = V(w, w, long), cf * A(0, i / n * pi * 2, 0) * CFrame.new(r, 0, 0)
		end
	end
end
-- his own katana as a pale ghost of itself. The point is -Z
function P.Sword(m: Instance): (CFrame?, number?) -> ()
	local src = Kit:WaitForChild("HauntedSwordsman_Blade") :: MeshPart
	local q = src:Clone()
	q.TextureID, q.Material, q.Color, q.CastShadow = "", Enum.Material.SmoothPlastic, P.ICE, false
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
	q.CFrame, q.Parent = AWAY, m
	local guard, knob = P.Solid(m, "box", P.CURSE), P.Solid(m, "ball", P.LILAC)
	local centre = src:GetAttribute("C") :: Vector3
	return function(cf: CFrame?, scale: number?)
		if not cf or not scale or scale < 0.02 then
			q.CFrame, guard.CFrame, knob.CFrame = AWAY, AWAY, AWAY
			return
		end
		q.Size = src.Size * V(2.6, 2.6, 1) * scale -- a little stouter than the real one, it is read from far above
		q.CFrame = cf * CFrame.new(centre * scale)
		guard.Size, guard.CFrame = V(0.8, 0.8, 0.16) * scale, cf * CFrame.new(0, 0, -0.05 * scale) * A(0, 0, pi / 4)
		knob.Size, knob.CFrame = V(0.42, 0.42, 0.42) * scale, cf * CFrame.new(0, 0, 0.72 * scale)
	end
end

-- the street where a sword went in: cracks running out of the hole and a few slabs pushed up round it
function P.Cracks(m: Instance, at: Vector3, r: number)
	local rng = FX.Rng
	local turn = rng:NextNumber(0, pi)
	local function strip(a: Vector3, b: Vector3, w: number)
		local q = P.Solid(m, "box", P.INK)
		q.Size, q.CFrame = V(w, 0.12, (b - a).Magnitude + w * 0.5), CFrame.lookAt((a + b) / 2, b)
	end
	local hole = P.Solid(m, "tube", P.INK)
	hole.Size, hole.CFrame = V(0.14, r * 0.62, r * 0.62), CFrame.new(at + V(0, 0.24, 0)) * A(0, 0, pi / 2)
	for i = 1, 6 do
		local a = turn + i / 6 * pi * 2 + rng:NextNumber(-0.25, 0.25)
		local far = r * rng:NextNumber(0.75, 1.25)
		local mid = at + V(cos(a) * far * 0.5, 0.26, sin(a) * far * 0.5)
		local b = a + rng:NextNumber(-0.5, 0.5)
		strip(at + V(0, 0.26, 0), mid, 0.34)
		strip(mid, mid + V(cos(b), 0, sin(b)) * far * 0.55, 0.18)
	end
	for i = 1, 5 do
		local a = turn + (i + 0.5) / 5 * pi * 2
		local q = P.Solid(m, "box", i % 2 == 0 and P.SLAB or P.SLAB2)
		q.Size = V(rng:NextNumber(0.7, 1.1), 0.36, rng:NextNumber(0.5, 0.8))
		q.CFrame = CFrame.new(at + V(cos(a) * r * 0.46, 0.3, sin(a) * r * 0.46)) * A(0, -a + pi / 2, 0) * A(-0.45, 0, 0)
	end
end

------------------------------------------------------------------ the guardian spirit: about 14 studs, faces -Z
export type SpiritPose = { rise: number?, handR: Vector3?, handL: Vector3?, jaw: number?, lean: number?, spread: number? }
function P.Spirit(ink: Color3?): any
	local m = P.Group("GuardianSpirit", P.BONE, 0.9, ink or P.LILAC)
	local HEAD = 1.32
	local fixed: { any } = {} -- { part, size, place in its frame, frame }
	local function add(frame: string, shape: string, color: Color3, size: Vector3, cf: CFrame, tr: number?)
		table.insert(fixed, { q = P.Solid(m, shape, color, tr), size = size, cf = cf, frame = frame })
	end
	-- trunk: a cracked lavender shell over something dark
	add("chest", "ball", P.JOINT, V(5.2, 5.6, 3.8), CFrame.new(0, -0.3, 0))
	add("chest", "ball", P.BONE, V(6.4, 3.6, 4.4), CFrame.new(0, 1.3, 0.1) * A(0.12, 0, 0))
	add("chest", "ball", P.CURSE, V(1.5, 1.9, 1), CFrame.new(0, -0.7, -1.62))
	for i = 1, 3 do
		for _, s in { -1, 1 } do
			add("chest", "tube", P.BONE, V(2.5 - i * 0.25, 0.5, 0.5), CFrame.new(s * (1.6 - i * 0.1), 0.35 - i * 0.85, -1.75 + i * 0.12) * A(0, s * -0.42, s * 0.3))
		end
	end
	for _, s in { -1, 1 } do
		add("chest", "ball", P.BONE, V(2.7, 2.3, 2.8), CFrame.new(s * 3.7, 1.7, 0) * A(0, 0, s * -0.3))
		add("chest", "spike", P.SILVER, V(1.1, 3.6, 1.1), CFrame.new(s * 4.6, 3.8, 0.3) * A(0.2, 0, s * -0.5))
		add("chest", "spike", P.CREST, V(0.7, 1.9, 0.7), CFrame.new(s * 3.3, 3.9, 0.5) * A(0.3, 0, s * -0.12))
	end
	-- a torn dark mantle over the shoulders
	for i = -4, 4 do
		local x = i * 0.95
		add("chest", "spike", i % 2 == 0 and P.NIGHT or P.JOINT, V(1.5, 3.4 - math.abs(i) * 0.2, 0.7), CFrame.new(x, 1.5 - math.abs(i) * 0.06, -1.95 + math.abs(i) * 0.3) * A(pi - 0.1, 0, i * 0.07))
		add("chest", "ball", P.JOINT, V(1.7, 1.2, 2.6), CFrame.new(x, 2.7 - math.abs(i) * 0.16, -0.7 + math.abs(i) * 0.12))
	end
	add("chest", "tube", P.JOINT, V(2.4, 1.6, 1.6), CFrame.new(0, 3.1, -0.5) * A(0, 0, pi / 2))
	-- head: a long skull under a dark cowl, one slit of an eye
	add("head", "ball", P.BONE, V(3.5, 3.5, 3.9), CFrame.new(0, 0, 0))
	add("head", "ball", P.JOINT, V(4.3, 3.9, 4), CFrame.new(0, 0.6, 0.95))
	add("head", "ball", P.INK, V(2.7, 2.3, 1.9), CFrame.new(0, -1.35, -0.85)) -- the dark of the mouth
	for _, s in { -1, 1 } do
		-- silver horns that sweep out and turn up, a smaller indigo pair behind them
		add("head", "spike", P.SILVER, V(0.95, 2.6, 0.95), CFrame.new(s * 2.2, 1.7, 0.4) * A(0.1, 0, s * -1.15))
		add("head", "spike", P.SILVER, V(0.75, 2.6, 0.75), CFrame.new(s * 3.05, 2.75, 0.35) * A(0.05, 0, s * -0.12))
		add("head", "spike", P.CREST, V(0.7, 2.2, 0.7), CFrame.new(s * 1.15, 2.5, 1.2) * A(0.6, 0, s * -0.3))
	end
	-- the crest: a silver blade over the brow with an amethyst at its root
	add("head", "spike", P.SILVER, V(0.7, 3, 1.1), CFrame.new(0, 2.7, -0.3) * A(0.25, 0, 0))
	add("head", "ball", P.CURSE, V(0.7, 0.9, 0.5), CFrame.new(0, 1.35, -1.62))
	add("head", "ball", P.INK, V(3.1, 1.25, 0.8), CFrame.new(0, 0.25, -1.62))
	add("head", "ball", P.CURSE, V(2.6, 0.85, 0.75), CFrame.new(0, 0.25, -1.78))
	add("head", "ball", Color3.new(1, 1, 1), V(1.7, 0.42, 0.75), CFrame.new(0, 0.25, -1.9))
	for i = -3, 3 do
		add("head", "spike", Color3.new(1, 1, 1), V(0.44, 1.15, 0.44), CFrame.new(i * 0.4, -1.3, -1.5 + math.abs(i) * 0.17) * A(pi, 0, 0))
		add("jaw", "spike", Color3.new(1, 1, 1), V(0.42, 0.85, 0.42), CFrame.new(i * 0.38, 0.42, -2.1 + math.abs(i) * 0.17))
	end
	add("jaw", "ball", P.JOINT, V(2.9, 1.1, 3), CFrame.new(0, -0.2, -1.1))
	add("jaw", "ball", P.BONE, V(2.2, 0.8, 1.7), CFrame.new(0, -0.4, -1.75))
	-- hair, tail and arms move on their own
	local hair, tail, arms = {}, {}, {}
	for i = 1, 9 do hair[i] = { P.Solid(m, "tube", P.JOINT), P.Solid(m, "tube", P.NIGHT), P.Solid(m, "spike", P.NIGHT) } end
	for i = 1, 8 do tail[i] = P.Solid(m, "ball", P.JOINT:Lerp(P.CURSE, i / 10), i > 5 and 0.35 or 0) end
	for i = 1, 2 do
		local claws = {}
		for j = 1, 5 do claws[j] = P.Solid(m, "spike", P.JOINT) end
		arms[i] = { up = P.Solid(m, "tube", P.JOINT), fore = P.Solid(m, "tube", P.BONE), knot = P.Solid(m, "ball", P.BONE), cuff = P.Solid(m, "tube", P.CURSE), palm = P.Solid(m, "ball", P.BONE), claws = claws }
	end
	local self = { Model = m }
	-- root stands on the floor. hands are places in root space, at scale 1
	function self.Draw(root: CFrame, scale: number, t: number, o: SpiritPose?)
		local pose: SpiritPose = o or {}
		local base = root * CFrame.new(0, ((pose.rise or 1) - 1) * 16 * scale, 0)
		local chest = CFrame.new(sin(t * 1.7) * 0.15, 7.6 + sin(t * 2.3) * 0.25, 0) * A(-(pose.lean or 0.18), 0, sin(t * 1.3) * 0.03)
		local head = chest * CFrame.new(0, 4.9, -1.7) * A(-0.12 + sin(t * 1.9) * 0.04, sin(t * 1.1) * 0.08, 0)
		local frames: { [string]: CFrame } = { chest = chest, head = head, jaw = head * CFrame.new(0, -1.1 * HEAD, 0.5 * HEAD) * A(-0.12 - 0.75 * (pose.jaw or 0), 0, 0) }
		local function put(q: BasePart, size: Vector3, cf: CFrame)
			q.Size, q.CFrame = size * scale, base * CFrame.new(cf.Position * scale) * cf.Rotation
		end
		local function rod(q: BasePart, a: Vector3, b: Vector3, w: number)
			P.Tube(q, base * (a * scale), base * (b * scale), w * scale)
		end
		for _, f in fixed do
			local g = f.frame == "chest" and 1 or HEAD
			put(f.q, f.size * g, frames[f.frame] * CFrame.new(f.cf.Position * g) * f.cf.Rotation)
		end
		for i, h in hair do
			local a = (i - 5) / 4
			local from = head * V(a * 1.7, 1.4 - math.abs(a) * 0.9, 1.7)
			local sway = sin(t * 2.6 + i * 0.9)
			local mid = from + V(a * 1.5 + sway * 0.3, 0.1 - math.abs(a) * 0.4, 2.2)
			local tip = mid + V(a * 1.2 + sway * 0.8, -1.6 + cos(t * 2.1 + i) * 0.4, 1.8)
			rod(h[1], from, mid, 0.62); rod(h[2], mid, tip, 0.46)
			local way = (tip - mid).Unit
			put(h[3], V(0.5, 1.8, 0.5), CFrame.lookAt(tip + way * 0.8, tip + way * 2) * A(-pi / 2, 0, 0))
		end
		for i, q in tail do
			local u = i / #tail
			put(q, V(4.4 - u * 3, 2.1 - u * 0.7, 3.4 - u * 2.2), CFrame.new(sin(t * 2.4 - u * 4) * u * 1.6, 6 - u * 6.2, 0.2 + u * u * 3))
		end
		for i, a in arms do
			local s = i == 1 and 1 or -1
			local shoulder = chest * V(3.9 * s, 1.5, 0)
			local rest = V(5.2 * s, 5.4 + sin(t * 2 + i) * 0.35, -3.2)
			local hand = (i == 1 and pose.handR or pose.handL) or rest
			local elbow = (shoulder + hand) / 2 + V(1.7 * s, 0.7, 1.1)
			rod(a.up, shoulder, elbow, 1.05); rod(a.fore, elbow, hand, 1.25)
			rod(a.cuff, elbow:Lerp(hand, 0.74), elbow:Lerp(hand, 0.88), 1.6)
			put(a.knot, V(1.5, 1.5, 1.5), CFrame.new(elbow))
			local cf = CFrame.lookAt(hand, hand + (hand - elbow).Unit + V(0, 0, 0.001))
			put(a.palm, V(2.1, 1.3, 2.2), cf)
			local open = pose.spread or 0.6
			for j, q in a.claws do
				local fan = j == 5 and -s * 1.25 or (j - 2.5) * 0.42 * open
				local c = cf * A(0, fan, 0) * A(-0.35 * (1 - open), 0, 0)
				put(q, V(0.75, 3.2, 0.75), c * CFrame.new(0, 0, j == 5 and -1.8 or -2.4) * A(-pi / 2, 0, 0))
			end
		end
	end
	function self.Grip(root: CFrame, scale: number): Vector3 -- between the claws, under the chin
		return root * (V(0, 8, -7) * scale)
	end
	function self.Destroy() m:Destroy() end
	return self
end

------------------------------------------------------------------ the beam: 12 wide at w = 1
function P.Beam(): any
	local veil = P.Group("CurseBeamVeil", P.NIGHT, 0.55, P.CURSE)
	local heart = P.Group("CurseBeam", P.ICE, 0.2)
	local skin, core, white = P.Solid(veil, "tube", P.NIGHT, 0.4), P.Solid(heart, "tube", P.LILAC), P.Solid(heart, "tube", Color3.new(1, 1, 1))
	white.Parent = heart
	local mouth, nose = P.Solid(veil, "ball", P.CURSE, 0.35), P.Solid(heart, "ball", Color3.new(1, 1, 1))
	local helix, hoops = {}, {}
	for i = 1, 36 do helix[i] = P.Solid(veil, "box", i % 2 == 0 and P.LILAC or P.CURSE) end
	for i = 1, 3 do hoops[i] = P.Torus(veil, 20, P.LILAC) end
	local self = {}
	function self.Draw(a: Vector3, b: Vector3, w: number, t: number)
		if w < 0.02 then
			self.Hide()
			return
		end
		local jit = 1 + 0.05 * sin(t * 70)
		P.Tube(skin, a, b, 12 * w * jit)
		P.Tube(core, a, b, 6.2 * w * jit)
		P.Tube(white, a, b + (b - a).Unit * 0.1, 3.4 * w)
		mouth.Size, mouth.CFrame = V(1, 1, 1) * 14 * w * jit, CFrame.new(a)
		nose.Size, nose.CFrame = V(1, 1, 1) * 7.5 * w, CFrame.new(b)
		local axis = CFrame.lookAt(a, b)
		local len = (b - a).Magnitude
		local half = #helix / 2
		local function spot(i: number, side: number): Vector3
			local u = i / half
			local ang = u * pi * 5 - t * 26 + side * pi
			return axis * V(cos(ang) * 6.3 * w, sin(ang) * 6.3 * w, -u * len)
		end
		for i, q in helix do
			local side, n = i > half and 1 or 0, (i - 1) % half
			local p, r = spot(n, side), spot(n + 1, side)
			q.Size, q.CFrame = V(0.7 * w, 0.7 * w, (r - p).Magnitude * 1.04), CFrame.lookAt((p + r) / 2, r)
		end
		for i, q in hoops do
			local u = (t * 2.4 + i / 3) % 1
			q(axis * CFrame.new(0, 0, -u * len) * A(pi / 2, 0, 0), (6.6 + u * 1.8) * w, 0.7 * w)
		end
	end
	function self.Hide()
		for _, g in { veil, heart } do
			for _, q in g:GetChildren() do
				if q:IsA("BasePart") then q.CFrame = AWAY end
			end
		end
	end
	function self.Destroy() veil:Destroy(); heart:Destroy() end
	return self
end

-- One of the Shadow Monarch's soldiers, small and quick to draw: black armour, a horned helmet, violet eyes, a spear.
-- 6.6 tall, feet at cf, front -Z. draw() hides it; `rush` 0..1 = at rest .. running with the spear down
function P.Soldier(m: Instance): (CFrame?, number?, number?, number?) -> ()
	local BODY, PLATE, TRIM, VIOLET, EYE = hex("1C1429"), hex("352A4E"), hex("5636A0"), hex("7852E0"), hex("E2D0FF")
	local set: { any } = {}
	local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame)
		table.insert(set, { q = P.Solid(m, shape, color), joint = joint, size = size, at = at })
	end
	add("hips", "ball", BODY, V(1.9, 2.5, 1.3), CFrame.new(0, 1.0, 0))
	add("hips", "ball", PLATE, V(1.66, 1.4, 0.8), CFrame.new(0, 1.35, -0.36))
	add("hips", "box", VIOLET, V(0.32, 0.32, 0.14), CFrame.new(0, 1.45, -0.78) * A(0, 0, pi / 4))
	add("hips", "tube", TRIM, V(0.24, 1.45, 1.15), CFrame.new(0, 0.1, 0) * A(0, 0, pi / 2))
	add("head", "ball", BODY, V(1.15, 1.25, 1.2), CFrame.new(0, 0.5, 0))
	add("head", "ball", PLATE, V(1.24, 0.5, 1.3), CFrame.new(0, 0.8, -0.03))
	add("head", "spike", VIOLET, V(0.34, 1.35, 0.6), CFrame.new(0, 1.35, 0.2) * A(0.6, 0, 0))
	for x = -1, 1, 2 do
		add("head", "ball", EYE, V(0.4, 0.18, 0.16), CFrame.new(x * 0.27, 0.46, -0.58) * A(0, 0, x * 0.3))
		add("head", "spike", TRIM, V(0.32, 1.15, 0.32), CFrame.new(x * 0.6, 1.15, 0) * A(0, 0, -x * 0.6))
		add("hips", "ball", PLATE, V(1.2, 0.95, 1.2), CFrame.new(x * 1.15, 1.95, 0))
		add("hips", "ball", TRIM, V(1.3, 0.3, 1.3), CFrame.new(x * 1.15, 1.75, 0) * A(0, 0, -x * 0.35))
		add("hips", "spike", BODY, V(0.36, 1.05, 0.36), CFrame.new(x * 1.45, 2.55, 0) * A(0, 0, -x * 0.7))
		add("leg" .. x, "ball", BODY, V(0.78, 1.5, 0.85), CFrame.new(0, -0.6, 0))
		add("leg" .. x, "tube", PLATE, V(1.35, 0.66, 0.7), CFrame.new(0, -1.65, 0) * A(0, 0, pi / 2))
		add("leg" .. x, "ball", BODY, V(0.8, 0.55, 1.25), CFrame.new(0, -2.35, -0.2))
	end
	add("spear", "tube", TRIM, V(6.4, 0.2, 0.2), CFrame.new(0, 0.4, 0) * A(0, 0, pi / 2))
	add("spear", "spike", EYE, V(0.8, 1.9, 0.24), CFrame.new(0, 4.3, 0))
	add("spear", "box", VIOLET, V(0.9, 0.18, 0.28), CFrame.new(0, 3.5, 0))
	add("spear", "ball", BODY, V(0.55, 0.55, 0.55), CFrame.identity)
	local arms = { P.Solid(m, "tube", BODY), P.Solid(m, "tube", BODY) }
	local parts: { BasePart } = { arms[1], arms[2] }
	for _, e in set do
		table.insert(parts, e.q)
	end
	return function(cf: CFrame?, scale: number?, t: number?, rush: number?)
		local s = scale or 1
		if not cf or s < 0.02 then
			for _, q in parts do
				q.CFrame = AWAY
			end
			return
		end
		local now, go = t or 0, rush or 0
		local step = sin(now * 17) * go
		local hips = cf * CFrame.new(0, (2.6 + math.abs(step) * 0.35 + sin(now * 3) * 0.05 * (1 - go)) * s, 0) * A(-0.42 * go, step * 0.2, 0)
		local joints: { [string]: CFrame } = {
			hips = hips,
			head = hips * CFrame.new(0, 2.25 * s, 0) * A(0.3 * go, 0, 0),
			["leg-1"] = hips * CFrame.new(-0.52 * s, 0, 0) * A(step * 0.95 + 0.42 * go, 0, 0),
			leg1 = hips * CFrame.new(0.52 * s, 0, 0) * A(-step * 0.95 + 0.42 * go, 0, 0),
			spear = cf * CFrame.new(V(1.75 - 0.5 * go, 2.9 + 0.7 * go, -0.55 - 0.6 * go) * s) * A(-pi / 2 * go, 0, 0),
		}
		for _, e in set do
			e.q.Size, e.q.CFrame = e.size * s, joints[e.joint] * CFrame.new(e.at.Position * s) * e.at.Rotation
		end
		P.Tube(arms[1], hips * (V(1.1, 1.8, 0) * s), joints.spear.Position, 0.5 * s)
		P.Tube(arms[2], hips * (V(-1.1, 1.8, 0) * s), hips * (V(-1.45 + 0.7 * go, 0.5 + 0.5 * go, -0.5 - 0.8 * go) * s), 0.5 * s)
	end
end

-- The face of a clock lying in cf, 12 towards its -Z. draw(cf, radius, turn of the long hand); draw() hides it
function P.Clock(m: Instance, color: Color3, hands: Color3): (CFrame?, number?, number?) -> ()
	local ink, rim, inner = P.Torus(m, 28, P.INK), P.Torus(m, 28, color), P.Torus(m, 20, color)
	local ticks, long, short, hub = {}, {}, {}, P.Solid(m, "tube", hands)
	for i = 1, 12 do
		ticks[i] = { P.Solid(m, "box", P.INK), P.Solid(m, "box", i % 3 == 0 and hands or color) }
	end
	for i = 1, 2 do
		long[i], short[i] = P.Solid(m, "box", i == 1 and P.INK or hands), P.Solid(m, "box", i == 1 and P.INK or color)
	end
	local all: { any } = { long[1], long[2], short[1], short[2], hub }
	for _, row in ticks do
		table.insert(all, row[1])
		table.insert(all, row[2])
	end
	return function(cf: CFrame?, r: number?, turn: number?)
		if not cf or not r or r < 0.1 then
			ink()
			rim()
			inner()
			for _, q in all do
				q.CFrame = AWAY
			end
			return
		end
		local w = r * 0.045
		ink(cf, r, w * 1.9)
		rim(cf * CFrame.new(0, w * 0.6, 0), r, w)
		inner(cf * CFrame.new(0, w * 0.3, 0), r * 0.3, w * 0.5)
		local function bar(q: BasePart, a: number, from: number, to: number, wide: number, lift: number)
			q.Size = V(wide, w * 0.7, math.max(0.03, to - from))
			q.CFrame = cf * A(0, -a, 0) * CFrame.new(0, lift, -(from + to) / 2)
		end
		for i, row in ticks do
			local a, big = i / 12 * pi * 2, i % 3 == 0
			local from, wide = r * (big and 0.76 or 0.84), r * (big and 0.05 or 0.028)
			bar(row[1], a, from - w * 0.5, r * 0.95, wide + w * 0.9, w * 0.2)
			bar(row[2], a, from, r * 0.93, wide, w * 0.6)
		end
		local a = turn or 0
		bar(short[1], a / 12, -r * 0.08, r * 0.5, r * 0.105, w * 0.9)
		bar(short[2], a / 12, -r * 0.06, r * 0.47, r * 0.06, w * 1.3)
		bar(long[1], a, -r * 0.14, r * 0.8, r * 0.08, w * 1.5)
		bar(long[2], a, -r * 0.12, r * 0.77, r * 0.042, w * 1.9)
		hub.Size, hub.CFrame = V(w * 3, r * 0.13, r * 0.13), cf * CFrame.new(0, w * 1.6, 0) * A(0, 0, pi / 2)
	end
end

------------------------------------------------------------------ the wall that walks (ColossusSpin): about 13 studs, faces -Z
-- cf = the ground between his feet. Hands are places in cf, at scale 1. sit 0..1: down on the road, legs in front of him.
export type ColossusPose = { r: Vector3?, l: Vector3?, lean: number?, sit: number?, turn: number?, jaw: number?, step: number? }
function P.Colossus(m: Instance): (CFrame?, number?, ColossusPose?) -> ()
	local SKIN, SINEW, SCAR, TEETH, HAIR, EYE = hex("C9A27E"), hex("A8744E"), hex("8A4A38"), hex("F1E8D6"), hex("2A1C16"), hex("FFD040")
	local CLOTH, STRAP, STONE = hex("4F5A32"), hex("5A3A26"), hex("85796A")
	local set: { any } = {}
	local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame)
		table.insert(set, { q = P.Solid(m, shape, color), joint = joint, size = size, at = at })
	end
	add("hips", "ball", CLOTH, V(3.9, 2.8, 2.9), CFrame.identity)
	add("hips", "tube", STRAP, V(0.6, 3.5, 2.7), CFrame.new(0, 1, 0) * A(0, 0, pi / 2))
	add("hips", "box", STONE, V(1.1, 0.9, 0.4), CFrame.new(0, 1, -1.35))
	add("chest", "box", STRAP, V(0.55, 5, 0.3), CFrame.new(0, 0.1, -1.72) * A(0.05, 0, 0.75)) -- one strap across, front and back
	add("chest", "box", STRAP, V(0.55, 5, 0.3), CFrame.new(0, 0.1, 1.72) * A(-0.05, 0, 0.75))
	add("hips", "ball", SKIN, V(3.2, 3.6, 2.3), CFrame.new(0, 1.5, 0))
	add("chest", "ball", SKIN, V(5.6, 3.8, 3.2), CFrame.new(0, 0.5, 0))
	add("chest", "ball", SINEW, V(4.6, 3.2, 1.6), CFrame.new(0, 0.7, 1.05))
	for x = -1, 1, 2 do
		add("chest", "ball", SKIN:Lerp(TEETH, 0.18), V(2.5, 1.7, 1.2), CFrame.new(x * 1.15, 0.75, -1.25) * A(0, x * -0.25, x * 0.12))
		add("chest", "ball", SINEW, V(2.3, 2, 2.2), CFrame.new(x * 2.7, 1.25, 0))
		add("chest", "ball", STONE, V(2.7, 1.5, 2.6), CFrame.new(x * 3, 1.85, 0) * A(0, 0, x * -0.35)) -- a slab of the wall on each shoulder
		add("chest", "tube", SCAR, V(1.7, 0.2, 0.24), CFrame.new(x * 1.2, -0.35, -1.5) * A(0, x * -0.3, x * 0.2))
		add("chest", "box", SCAR, V(0.22, 2.4, 0.2), CFrame.new(x * 0.95, 0.6, 1.78) * A(0, 0, x * 0.35))
		for i = 0, 2 do
			add("hips", "ball", SKIN:Lerp(TEETH, 0.12), V(1.15, 0.8, 0.7), CFrame.new(x * 0.62, 0.7 + i * 0.75, -1.02))
		end
		add("head", "ball", HAIR, V(0.72, 0.5, 0.3), CFrame.new(x * 0.48, 0.42, -1.02) * A(0, x * -0.3, x * 0.3))
		add("head", "ball", EYE, V(0.42, 0.26, 0.24), CFrame.new(x * 0.48, 0.4, -1.14) * A(0, x * -0.3, x * 0.3))
		add("head", "ball", SINEW, V(0.5, 0.8, 0.6), CFrame.new(x * 1.12, 0.2, 0))
	end
	add("chest", "tube", SINEW, V(1.6, 1.5, 1.5), CFrame.new(0, 2.3, -0.1) * A(0, 0, pi / 2))
	add("head", "ball", SKIN, V(2.3, 2.5, 2.4), CFrame.new(0, 0.35, 0))
	add("head", "box", HAIR, V(1.5, 0.55, 0.3), CFrame.new(0, -0.32, -1.0))
	add("head", "box", TEETH, V(1.35, 0.2, 0.3), CFrame.new(0, -0.17, -1.08))
	add("jaw", "ball", SKIN, V(1.7, 0.85, 1.4), CFrame.new(0, -0.25, -0.45))
	add("jaw", "box", TEETH, V(1.25, 0.2, 0.3), CFrame.new(0, 0.07, -1.0))
	for i = 1, 13 do -- a head of hair that never saw a comb
		local a = i * 2.4
		local far = 0.25 + (i % 4) * 0.28
		local way = V(cos(a) * far, 1.05 - far * 0.45, sin(a) * far + 0.25).Unit
		add("head", "spike", HAIR, V(1.25, 2.3, 1.25), CFrame.lookAt(V(0, 0.45, 0.1) + way * 1.25, V(0, 0.45, 0.1) + way * 3) * A(-pi / 2, 0, 0))
	end
	local arms, legs = {}, {}
	for i = 1, 2 do
		arms[i] = { up = P.Solid(m, "tube", SKIN), fore = P.Solid(m, "tube", SINEW), knot = P.Solid(m, "ball", SKIN), palm = P.Solid(m, "ball", SKIN), knuckles = P.Solid(m, "ball", SKIN:Lerp(TEETH, 0.25)), band = P.Solid(m, "tube", SCAR) }
		legs[i] = { up = P.Solid(m, "tube", CLOTH), fore = P.Solid(m, "tube", CLOTH:Lerp(HAIR, 0.3)), knot = P.Solid(m, "ball", CLOTH), sole = P.Solid(m, "ball", SINEW) }
	end
	return function(cf: CFrame?, scale: number?, pose: ColossusPose?)
		local s = scale or 1
		if not cf or s < 0.02 then
			for _, e in set do e.q.CFrame = AWAY end
			for _, list in { arms, legs } do
				for _, limb in list do
					for _, q in limb :: any do q.CFrame = AWAY end
				end
			end
			return
		end
		local o: ColossusPose = pose or {}
		local sit, lean, step = o.sit or 0, o.lean or 0, o.step or 0
		local hips = cf * CFrame.new(0, (5 - 3.6 * sit) * s, 0) * A(-lean * 0.5, 0, 0)
		local chest = hips * CFrame.new(0, 3.4 * s, 0) * A(-lean * 0.5, 0, 0)
		local head = chest * CFrame.new(0, 3.55 * s, -0.25 * s) * A(lean * 0.6, o.turn or 0, 0)
		local joints: { [string]: CFrame } = { hips = hips, chest = chest, head = head, jaw = head * CFrame.new(0, -0.74 * s, 0) * A(-0.7 * (o.jaw or 0), 0, 0) }
		for _, e in set do
			local w = (e.joint == "head" or e.joint == "jaw") and s * 1.35 or s
			e.q.Size, e.q.CFrame = e.size * w, joints[e.joint] * CFrame.new(e.at.Position * w) * e.at.Rotation
		end
		local function bend(limb: any, a: Vector3, b: Vector3, out: Vector3, w: number)
			local mid = (a + b) / 2 + out * math.sqrt(math.max(0, (3.1 * s) ^ 2 - ((b - a).Magnitude / 2) ^ 2))
			P.Tube(limb.up, a, mid, w * s)
			P.Tube(limb.fore, mid, b, w * 0.86 * s)
			limb.knot.Size, limb.knot.CFrame = V(1, 1, 1) * w * 1.12 * s, CFrame.new(mid)
			return mid
		end
		for i, x in { 1, -1 } do
			local a = arms[i]
			local hand = cf * (((i == 1 and o.r or o.l) or V(x * 3.6, 4.4, -0.8)) * s)
			local mid = bend(a, chest * (V(x * 2.9, 1.1, 0) * s), hand, cf:VectorToWorldSpace(V(x * 0.75, -0.6, 0.3).Unit), 1.45)
			local way = CFrame.lookAt(hand, hand + (hand - mid) + V(0, 0, 0.0001))
			a.palm.Size, a.palm.CFrame = V(1.9, 1.75, 1.9) * s, way
			a.knuckles.Size, a.knuckles.CFrame = V(1.8, 1.2, 0.9) * s, way * CFrame.new(0, 0.15 * s, -0.7 * s)
			a.band.Size, a.band.CFrame = V(0.4, 1.5, 1.5) * s, CFrame.new(mid:Lerp(hand, 0.72)) * way.Rotation * A(0, pi / 2, 0)
			local l = legs[i]
			local stride = sin(step + (i == 1 and 0 or pi)) * (step ~= 0 and 1 or 0)
			local foot = cf * ((V(x * 1.35, 0.55 + math.max(0, stride) * 0.8, stride * 1.5 - 0.2)):Lerp(V(x * 2.9, 0.6, -4.2), sit) * s)
			bend(l, hips * (V(x * 1.1, -0.4, 0) * s), foot, cf:VectorToWorldSpace(V(x * 0.25, 0.25, -0.9):Lerp(V(x * 0.3, 0.9, -0.1), sit).Unit), 1.75)
			l.sole.Size, l.sole.CFrame = V(1.7, 1.1, 2.6) * s, CFrame.new(foot) * cf.Rotation * CFrame.new(0, 0, -0.45 * s)
		end
	end
end

return P
