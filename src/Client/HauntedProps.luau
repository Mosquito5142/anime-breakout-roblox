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
P.INK, P.NIGHT, P.CURSE, P.LILAC = hex("140B22"), hex("2A1742"), hex("8A5BD6"), hex("B9A2EC")
P.PALE, P.ICE, P.BONE, P.JOINT, P.SILVER = hex("E8E6E0"), hex("CFE8FF"), hex("D8D6CF"), hex("23222C"), hex("DCE4EC")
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
	-- trunk: a cracked pale shell over something dark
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
		add("chest", "spike", P.JOINT, V(1.1, 3.6, 1.1), CFrame.new(s * 4.6, 3.8, 0.3) * A(0.2, 0, s * -0.5))
		add("chest", "spike", P.JOINT, V(0.7, 1.9, 0.7), CFrame.new(s * 3.3, 3.9, 0.5) * A(0.3, 0, s * -0.12))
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
		add("head", "spike", P.NIGHT, V(0.9, 3.2, 0.9), CFrame.new(s * 1.5, 2.2, 0.9) * A(0.5, 0, s * -0.45))
	end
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

return P
