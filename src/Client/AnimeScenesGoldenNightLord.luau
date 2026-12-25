--!strict
-- Phantom Brawlers. The Golden Night Lord: KnifeThrow, PhantomBarrage and StoppedTimeRoadRoller.
-- Gold, silver and a sick yellow-green, painted in flat layers: SmoothPlastic only.
-- The guardian, the knives and the road roller are sculpted here out of real pieces; PowerFX borrows the last two (FX.GoldenNight).
-- AnimeScenes hands over its kit and merges what this returns.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local INK, SKIN, SLEEVE = hex("1A1610"), hex("EAD9C4"), hex("232027")
local GOLD, PLATE, SHADE, CREAM = hex("E8C24A"), hex("D9B43A"), hex("A87A1C"), hex("FFF4B8")
-- the guardian: deep royal violet, lighter plates, pale edges
local FLESH, ARMOR, SHADOW, LILAC = hex("4B3A78"), hex("7A66B4"), hex("2E2350"), hex("B7A8E0")
local MASK, MASK2, JEWEL = hex("22242B"), hex("3A3E49"), hex("B7A8E0")
local STEEL, SHEEN, HILT = hex("C9CED6"), hex("F4F7FA"), hex("2A2C34")
local BILE, MOSS = hex("C9D64A"), hex("7C9C3E")
local TRUCK, TRUCK2, DRUM, DRUM2 = hex("245A38"), hex("173D26"), hex("2E323B"), hex("4B515D")
local DUST, ROAD = hex("D8CBA6"), hex("5A5346")
local AWAY = CFrame.new(0, -120, 0)
local ALONG = A(0, pi / 2, 0) -- lays a tube along Z
local rng = FX.Rng

------------------------------------------------------------------ pieces
local function cel(q: any): any
	q.Material = Enum.Material.SmoothPlastic
	return q
end
-- box, ball (stretches), tube (along X), wedge (falls away towards -Z), spike (stands up along +Y), fist (front = +Z)
local function solid(m: Instance, shape: string, color: Color3): any
	local q: any
	if shape == "spike" or shape == "fist" then
		q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "GiantFist"):Clone()
		if q:IsA("MeshPart") then q.TextureID = "" end
	else
		q = Instance.new("Part")
		if shape == "tube" then
			q.Shape = Enum.PartType.Cylinder
		elseif shape == "wedge" then
			q.Shape = Enum.PartType.Wedge
		elseif shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
	end
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Transparency, q.Color, q.CFrame = 0, color, AWAY
	cel(q).Parent = m
	return q
end
type Piece = { shape: string, color: Color3, size: Vector3, at: CFrame }
-- returns draw(cf, scale); draw() puts it away
local function sculpt(parent: Instance, pieces: { Piece }): (CFrame?, number?) -> ()
	local parts: { BasePart }, cfs: { CFrame } = {}, {}
	for i, q in pieces do parts[i] = solid(parent, q.shape, q.color) end
	local was, shown = 0, false
	return function(cf: CFrame?, scale: number?)
		local z = scale or 1
		if not cf or z < 0.02 then
			if shown then
				shown = false
				for _, p in parts do p.CFrame = AWAY end
			end
			return
		end
		shown = true
		if abs(was - z) > 0.002 then
			was = z
			for i, q in pieces do parts[i].Size = q.size * z end
		end
		for i, q in pieces do cfs[i] = cf * CFrame.new(q.at.Position * z) * q.at.Rotation end
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- a throwing knife: grip at the origin, point along -Z, 2.8 studs from pommel to point
local function knifePieces(): { Piece }
	local L: { Piece } = {}
	local function add(shape: string, color: Color3, size: Vector3, at: CFrame) table.insert(L, { shape = shape, color = color, size = size, at = at }) end
	add("box", STEEL, V(0.08, 0.36, 1.2), CFrame.new(0, 0, -0.78))
	for s = 0, 1 do add("wedge", STEEL, V(0.08, 0.18, 0.62), A(0, 0, s * pi) * CFrame.new(0, 0.09, 0) + V(0, 0, -1.69)) end
	add("box", SHEEN, V(0.1, 0.07, 1.34), CFrame.new(0, 0.15, -0.84))
	add("box", DRUM2, V(0.1, 0.05, 0.95), CFrame.new(0, -0.03, -0.72))
	add("box", MASK, V(0.2, 0.56, 0.12), CFrame.new(0, 0, -0.14))
	add("tube", HILT, V(0.66, 0.2, 0.2), CFrame.new(0, 0, 0.22) * ALONG)
	add("tube", GOLD, V(0.07, 0.24, 0.24), CFrame.new(0, 0, 0.2) * ALONG)
	add("ball", STEEL, V(0.27, 0.27, 0.2), CFrame.new(0, 0, 0.6))
	return L
end

-- the road roller: wheels on y = 0, drum towards -Z, 14 studs from drum to tail
local HUB = V(0, 2.6, -4.4)
local function rollerPieces(): { Piece }
	local L: { Piece } = {}
	local function add(shape: string, color: Color3, size: Vector3, at: CFrame) table.insert(L, { shape = shape, color = color, size = size, at = at }) end
	-- the drum
	add("tube", DRUM, V(7, 5.2, 5.2), CFrame.new(HUB))
	for _, x in { -3.3, 0, 3.3 } do add("tube", DRUM2, V(0.34, 5.36, 5.36), CFrame.new(HUB + V(x, 0, 0))) end
	for s = -1, 1, 2 do
		add("tube", DRUM2, V(0.2, 3.9, 3.9), CFrame.new(HUB + V(s * 3.55, 0, 0)))
		add("tube", TRUCK2, V(0.5, 1.5, 1.5), CFrame.new(HUB + V(s * 3.75, 0, 0)))
		add("tube", STEEL, V(0.66, 0.7, 0.7), CFrame.new(HUB + V(s * 3.8, 0, 0)))
		-- the yoke that carries it
		add("box", TRUCK, V(0.55, 1, 4.6), CFrame.new(s * 4.05, 3.3, -2.8) * A(rad(-14), 0, 0))
		add("box", TRUCK2, V(0.6, 0.3, 4.4), CFrame.new(s * 4.05, 2.9, -2.8) * A(rad(-14), 0, 0))
		-- back wheels
		add("tube", MASK, V(1.7, 4.4, 4.4), CFrame.new(s * 3, 2.2, 3.7))
		add("tube", DRUM2, V(1.84, 2.9, 2.9), CFrame.new(s * 3, 2.2, 3.7))
		add("tube", TRUCK, V(1.98, 1.8, 1.8), CFrame.new(s * 3, 2.2, 3.7))
		add("tube", STEEL, V(2.12, 0.6, 0.6), CFrame.new(s * 3, 2.2, 3.7))
		add("box", TRUCK, V(1.9, 0.4, 4.5), CFrame.new(s * 3, 4.75, 3.6))
		-- posts, lamps, hazard stripes
		add("box", MASK, V(0.32, 3.3, 0.32), CFrame.new(s * 2.35, 7.2, -0.7))
		add("box", MASK, V(0.32, 3.3, 0.32), CFrame.new(s * 2.35, 7.2, 2.5))
		add("tube", MASK, V(0.6, 1.25, 1.25), CFrame.new(s * 1.75, 5.05, -1.95) * ALONG)
		add("tube", CREAM, V(0.66, 0.95, 0.95), CFrame.new(s * 1.75, 5.05, -2) * ALONG)
		add("ball", SHEEN, V(0.3, 0.3, 0.12), CFrame.new(s * 1.75 - 0.18, 5.25, -2.32))
		for i = 0, 2 do add("box", MASK, V(0.1, 1.5, 0.42), CFrame.new(s * 2.46, 3.7, -1 + i * 1.05) * A(rad(35), 0, 0)) end
		-- pipes at the back
		add("tube", STEEL, V(3.4, 0.5, 0.5), CFrame.new(s * 1.5, 7.2, 5.5) * A(0, 0, pi / 2))
		add("tube", MASK, V(0.5, 0.72, 0.72), CFrame.new(s * 1.5, 8.7, 5.5) * A(0, 0, pi / 2))
		add("tube", STEEL, V(0.9, 0.44, 0.44), CFrame.new(s * 1.5, 9.1, 5.75) * A(rad(35), 0, 0) * A(0, 0, pi / 2))
	end
	add("box", TRUCK, V(8.6, 0.7, 0.8), CFrame.new(0, 4.1, -1.15))
	-- the body of it
	add("box", TRUCK, V(4.8, 1.9, 7.6), CFrame.new(0, 3.7, 2))
	add("box", MASK, V(4.3, 0.9, 7.8), CFrame.new(0, 2.5, 2))
	add("box", TRUCK2, V(4.95, 0.3, 7.7), CFrame.new(0, 2.95, 2))
	add("box", TRUCK, V(4.4, 1.6, 1.4), CFrame.new(0, 5.2, -1.2)) -- dash
	add("box", TRUCK, V(4.6, 2, 3.1), CFrame.new(0, 5.6, 4.6)) -- engine
	add("wedge", TRUCK, V(4.6, 0.8, 3.1), CFrame.new(0, 7, 4.6) * A(0, pi, 0))
	add("box", TRUCK2, V(4.2, 0.24, 2.4), CFrame.new(0, 6.72, 4.3))
	for i = 0, 3 do add("box", MASK, V(3.4, 0.24, 0.16), CFrame.new(0, 4.1 + i * 0.6, 6.2)) end
	add("box", MASK, V(5.6, 0.8, 0.5), CFrame.new(0, 2.7, 6.1))
	-- the cab
	add("box", MASK2, V(4.6, 0.3, 3.4), CFrame.new(0, 4.75, 0.9))
	add("box", MASK, V(1.7, 0.4, 1.5), CFrame.new(0, 5.3, 1.7))
	add("box", MASK, V(1.7, 1.6, 0.35), CFrame.new(0, 6.1, 2.4) * A(rad(8), 0, 0))
	add("tube", STEEL, V(1.1, 0.16, 0.16), CFrame.new(0, 6, -0.4) * A(rad(-30), 0, 0) * A(0, 0, pi / 2))
	add("tube", MASK, V(0.16, 1.4, 1.4), CFrame.new(0, 6.5, -0.12) * A(rad(-30), 0, 0) * A(0, 0, pi / 2))
	add("box", TRUCK, V(5.8, 0.45, 4.7), CFrame.new(0, 9, 0.9))
	add("box", TRUCK2, V(6, 0.2, 4.9), CFrame.new(0, 8.75, 0.9))
	add("box", TRUCK, V(4.4, 0.25, 3.3), CFrame.new(0, 9.32, 0.9))
	add("tube", GOLD, V(0.6, 0.8, 0.8), CFrame.new(0, 9.7, 0.9) * A(0, 0, pi / 2))
	return L
end
-- nose down over whoever stands at `at`: the drum in the street before him, the tail up on his shoulders
local function rollerRest(at: Vector3, tilt: number): CFrame
	return CFrame.new(at.X, FLOOR + HUB.Y, at.Z + 9.5) * A(0, pi, 0) * A(-tilt, 0, 0) * CFrame.new(-HUB)
end
FX.GoldenNight = { solid = solid, sculpt = sculpt, knife = knifePieces, roller = rollerPieces, rest = rollerRest }

-- blocks a scene has taken off the stage. One listener from before the driver's and one from after it (see clearing),
-- so whichever order they run in, hidden stays hidden
local HIDDEN: { BasePart } = {}
local function hideParked()
	for _, d in HIDDEN do d.LocalTransparencyModifier = 1 end
end
RunService.RenderStepped:Connect(hideParked)

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every = kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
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
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, crisp: boolean?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		local mesh = crisp and "FX_Ring" or "FX_Shock"
		if r1 < 12 and r0 < r1 then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, INK, t * 1.1, mesh)) end
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	local function across(at: Vector3, dir: Vector3): CFrame -- stands across `dir` instead of lying on the street
		return CFrame.lookAt(at, at + dir) * A(-pi / 2, 0, 0)
	end
	local function lensFrom(at: Vector3): Vector3
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	local function spark(at: Vector3, size: number, color: Color3?)
		local flat = CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
		for i, l in { { 1.25, INK }, { 1, color or WHITE } } do
			local q = cel(FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- a streak behind something fast: two flat needles, bright inside silver
	local function streak(m: Instance, color: Color3): (Vector3?, Vector3?, number?) -> ()
		local parts = { solid(m, "spike", color), solid(m, "spike", WHITE) }
		return function(head: Vector3?, tail: Vector3?, w: number?)
			local len = head and tail and (tail - head).Magnitude or 0
			if not head or not tail or not w or len < 0.2 or w < 0.03 then
				for _, q in parts do q.CFrame = AWAY end
				return
			end
			for i, q in parts do
				local long, wide = len * (i == 1 and 1 or 0.7), w * (i == 1 and 1 or 0.45)
				q.Size = V(wide, long, wide)
				q.CFrame = CFrame.lookAt(head, tail) * A(-pi / 2, 0, 0) * CFrame.new(0, long / 2, 0)
			end
		end
	end
	-- a comic-book star of blades, flat against the picture: r = how far the long ones reach, k = 0..1 of its life
	local function shockStar(c: any, tones: { Color3 }, points: number): (Vector3?, number?, number?) -> ()
		local layers: { any } = {}
		for j, color in tones do
			local m = inked(c, "NightStar", j == 1 and INK or nil, color, 0.2)
			local blades: { any } = {}
			for i = 1, points do blades[i] = solid(m, "spike", color) end
			layers[j] = { blades = blades, heart = solid(m, "ball", color), size = ({ 1, 0.7, 0.42 })[j] }
		end
		return function(at: Vector3?, r: number?, k: number?)
			local live = at and r and k and k < 1
			local grow, thin = live and out(seg(k :: number, 0, 0.35), 4) or 0, live and 1 - inn(seg(k :: number, 0.3, 1), 2) or 0
			for j, l in layers do
				if not live or thin < 0.03 then
					l.heart.CFrame = AWAY
					for _, q in l.blades do q.CFrame = AWAY end
					continue
				end
				local look = CFrame.lookAt(at :: Vector3, (at :: Vector3) + lensFrom(at :: Vector3)) * CFrame.new(0, 0, -0.5 * j) * A(0, 0, 0.35 * grow)
				local s = (r :: number) * l.size * grow
				l.heart.Size, l.heart.CFrame = V(0.86 * s * thin, 0.86 * s * thin, 0.3), look
				for i, q in l.blades do
					local len = s * (i % 2 == 0 and 0.62 or 1) * (0.7 + 0.3 * thin)
					q.Size, q.CFrame = V(s * 0.3 * thin, len, 0.3), look * A(0, 0, i / points * pi * 2) * CFrame.new(0, len * 0.5, 0)
				end
			end
		end
	end
	-- chunks of street on their way up and down again
	local function rubble(c: any, count: number, at: Vector3, wide: number, high: number): (number?) -> ()
		local m = inked(c, "NightRubble", INK)
		local list: { any } = {}
		for i = 1, count do
			local a = rng:NextNumber(0, pi * 2)
			list[i] = { p = solid(m, "box", i % 3 == 0 and SHADE or ROAD), v = V(cos(a) * wide, rng:NextNumber(0.55, 1) * high, sin(a) * wide), s = rng:NextNumber(0.6, 1.5), spin = rng:NextNumber(4, 11) }
		end
		return function(T: number?)
			for i, q in list do
				local small = T and 1 - seg(T, 0.55, 0.95) or 0
				if not T or T < 0 or small < 0.03 then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s * small
				q.p.CFrame = CFrame.new(at + V(q.v.X * T, math.max(0, q.v.Y * T - 34 * T * T), q.v.Z * T)) * A(T * q.spin, i, T * q.spin * 0.7)
			end
		end
	end
	-- golden motes out of a box; they are paint too, not light
	local function motes(c: any, c1: Color3, c2: Color3): (CFrame, Vector3, number, number, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", GOLD))
		q.Name, q.Transparency = "NightMotes", 1
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(c1, c2)
		e.LightEmission, e.LightInfluence, e.Rate, e.Drag = 0.35, 0, 0, 1
		e.Lifetime, e.SpreadAngle = NumberRange.new(0.35, 0.75), Vector2.new(20, 20)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-160, 160)
		e.Parent = q
		return function(cf: CFrame, box: Vector3, rate: number, size: number, speed: number)
			q.Size, q.CFrame, e.Rate = box, cf, rate
			e.Size, e.Speed = NumberSequence.new(size, 0), NumberRange.new(speed * 0.5, speed)
		end
	end
	-- painted flames that stand in a ring round him, never between him and the lens
	local function aura(c: any, count: number): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "NightAura", INK)
		local list: { any } = {}
		for i = 1, count do
			list[i] = { p = solid(m, "spike", i % 3 == 0 and CREAM or i % 3 == 1 and GOLD or BILE), a = i / count * pi * 2, tall = i % 2 == 0 and 0.6 or 1, s = rng:NextNumber(0.75, 1.15) }
		end
		return function(at: Vector3?, r: number?, power: number?, t: number?)
			if not at or not r or not power or not t or power < 0.02 then
				for _, q in list do q.p.CFrame = AWAY end
				return
			end
			local lens = lensFrom(at)
			local flat = V(lens.X, 0, lens.Z).Unit
			for i, q in list do
				local a = q.a + t * 1.4
				local d = V(cos(a), 0, sin(a))
				local h = power * q.s * q.tall * 13 * smooth(seg(-d:Dot(flat), 0.15, 0.7)) * (0.8 + 0.4 * math.noise(i * 2.3, t * 7))
				if h < 0.2 then q.p.CFrame = AWAY continue end
				q.p.Size = V(0.35 + h * 0.075, h, 0.45)
				q.p.CFrame = CFrame.lookAt(at + d * r, at + d * (r + 1)) * A(-0.12, 0, 0.16 * sin(t * 12 + i)) * CFrame.new(0, h * 0.38, 0)
			end
		end
	end
	local function poof(at: Vector3, s: number, n: number)
		FX.Puffs(at, n, s * 2.4, s * 0.5, CREAM, 0.4, 2)
		FX.Puffs(at + V(0, s, 0), math.ceil(n * 0.6), s * 1.7, s * 0.4, DUST, 0.34, 2.5)
	end
	local function scatter(at: Vector3, n: number, speed: number) -- it comes apart into golden dust
		FX.Burst(at, "spark", n, CREAM, GOLD, speed, 1.1, 0.6, V(0, 3, 0))
		FX.Burst(at + V(0, 2.5, 0), "spark", n, GOLD, PLATE, speed * 0.8, 0.9, 0.7, V(0, 3, 0))
	end

	------------------------------------------------------------------ the street
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number, twist: number?)
		local up = A(-lean, 0, 0) * A(0, -(twist or 0), 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end
	local function real(b: Instance): boolean
		return b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice"))
	end
	local function ground(x: number, z: number): number
		local top = FLOOR
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if real(b) then
				local half = b.ExtentsSize / 2
				if abs(b.Position.X - x) < half.X + 0.6 and abs(b.Position.Z - z) < half.Z + 0.6 then top = math.max(top, b.Position.Y + half.Y) end
			end
		end
		return top
	end
	-- right in front of the boss or up against the houses there is no room for a lens
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then c.pos = V(x, ground(x, z), z) end
		return c.pos
	end
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number) -- back to where the raid is watched from
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- what is parked on the stage steps out of the picture for the close shots
	local function clearing(c: any, far: number): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if real(b) and b.Position.Z > far then
				table.insert(parked, b)
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, d) end
				end
			end
		end
		local conn = RunService.RenderStepped:Connect(hideParked)
		local function set(on: boolean)
			HIDDEN = on and parked or {}
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked); conn:Disconnect() end
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end

	------------------------------------------------------------------ him: sleeves that bend, fingers that open, eyes that narrow
	local HOME_R, HOME_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	local FOLD_R, FOLD_L = reach(-0.74, -0.52, -0.98, 0, 82, 0), reach(0.74, -0.72, -0.86, 0, -82, 0)
	local ELBOW_R, ELBOW_L = V(0.74, -0.2, -0.56), V(-0.74, -0.24, -0.5)
	local function gear(c: any): any
		local rig, p0 = c.rig, c.pose
		local self = { bendR = Vector3.zero, bendL = Vector3.zero, openR = 0, openL = 0, squint = 0.3 }
		local arms: { any } = {}
		for i = 1, 2 do
			local a = { up = keep(c, solid(rig.model, "tube", SLEEVE)), fore = keep(c, solid(rig.model, "tube", SLEEVE)), joint = keep(c, solid(rig.model, "ball", SLEEVE)), now = Vector3.zero, digits = {} :: { any } }
			for n = 1, 5 do a.digits[n] = { keep(c, solid(rig.model, "tube", SKIN)), keep(c, solid(rig.model, "ball", SKIN)) } end
			arms[i] = a
		end
		for _, a in c.crew do -- the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * ALONG
		end
		local last = os.clock()
		rig:_show("ArmR", false); rig:_show("ArmL", false)
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			for i, arm in arms do
				local s = i == 1 and 1 or -1
				arm.now = arm.now:Lerp(i == 1 and self.bendR or self.bendL, 1 - math.exp(-dt * 24))
				local h: CFrame = r:HandWorld(i == 2)
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(arm.now) * z
				local w = p.armWidth * 2 * z
				tube(arm.up, a, mid, w * 1.32); tube(arm.fore, mid, h.Position, w * 1.18)
				arm.joint.Size, arm.joint.CFrame = Vector3.one * w * 1.34, CFrame.new(mid)
				local open = i == 1 and self.openR or self.openL
				for n, d in arm.digits do -- four fingers and a thumb, splayed
					if open < 0.05 then d[1].CFrame, d[2].CFrame = AWAY, AWAY continue end
					local thumb = n == 5
					local f = h * (thumb and CFrame.new(-0.2 * s * z, 0, -0.02 * z) * A(0, 1.15 * s * open, 0) or CFrame.new((n - 2.5) * 0.125 * z, 0.03 * z, -0.2 * z) * A(0.12, (2.5 - n) * 0.34 * open, 0))
					local len = (thumb and 0.36 or 0.42) * open * z
					d[1].Size, d[1].CFrame = V(len, 0.12 * z, 0.12 * z), f * CFrame.new(0, 0, -len / 2) * ALONG
					d[2].Size, d[2].CFrame = Vector3.one * 0.12 * z, f * CFrame.new(0, 0, -len)
				end
			end
			local eyes = r.parts.EyesOpen
			if eyes and self.squint ~= 0 then eyes.part.Size *= V(1, 1 - 0.4 * self.squint, 1) end
		end
		function self.fold(p: any, k: number, fromR: CFrame, fromL: CFrame, t: number) -- arms across the chest, going round the front of him
			local bow = V(0, 0, -0.5) * sin(k * pi)
			local tap = V(0, 0.012 * sin(t * 5), 0)
			p.rh, p.lh = fromR:Lerp(FOLD_R, k) + bow + tap, fromL:Lerp(FOLD_L, k) + bow + tap
			self.bendR, self.bendL = ELBOW_R * k, ELBOW_L * k
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig:_show("ArmR", true); rig:_show("ArmL", true)
		end })
		return self
	end

	------------------------------------------------------------------ The Golden Phantom Guardian
	-- Its own body in chest units (chest centre = 0, front = -Z), 6.3 of them from crest to sole: eight studs at GUARD.
	-- pose = { rh, lh, rf, lf = where fists and boots are; twist, lean, nod; open = 0 fist .. 1 spread hand; yell }
	local GUARD = 8 / 6.3
	local STAND_R, STAND_L = V(0.85, -3.6, 0.35), V(-0.7, -3.35, 0.95)
	local function guardian(c: any): any
		local m = inked(c, "GoldenGuardian", INK)
		local set: { any } = {}
		local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame): any
			local q = { p = solid(m, shape, color), joint = joint, size = size, at = at }
			table.insert(set, q)
			return q
		end
		-- torso: a slab of shoulders over a narrow waist, plated down the front
		add("chest", "ball", FLESH, V(2.7, 1.75, 1.45), CFrame.new(0, 0.08, 0))
		add("chest", "ball", SHADOW, V(2, 0.85, 1.05), CFrame.new(0, 0.82, 0.16))
		add("chest", "ball", FLESH, V(1.55, 1.75, 1.05), CFrame.new(0, -0.95, 0.02))
		add("chest", "ball", MASK, V(0.75, 0.8, 0.72), CFrame.new(0, 1.02, 0))
		for x = -1, 1, 2 do
			add("chest", "ball", ARMOR, V(1.3, 0.98, 0.56), CFrame.new(x * 0.56, 0.24, -0.56) * A(0, rad(-x * 14), rad(x * 8)))
			add("chest", "box", MASK, V(0.14, 1.5, 0.12), CFrame.new(x * 0.82, 0.25, -0.76) * A(0, rad(-x * 22), rad(x * 10))) -- straps
			add("chest", "ball", SHADOW, V(0.62, 1.55, 0.95), CFrame.new(x * 0.95, -0.42, 0.1) * A(0, 0, rad(-x * 16)))
			for i = 0, 2 do add("chest", "ball", ARMOR, V(0.48 - i * 0.03, 0.33, 0.22), CFrame.new(x * 0.25, -0.5 - i * 0.34, -0.5 + i * 0.015)) end
			-- shoulder gear: dark domes over a gold rim, a stud on top
			add("chest", "ball", LILAC, V(1.45, 0.34, 1.42), CFrame.new(x * 1.52, 0.46, 0) * A(0, 0, rad(-x * 22)))
			add("chest", "ball", MASK, V(1.34, 1.12, 1.32), CFrame.new(x * 1.55, 0.64, 0) * A(0, 0, rad(-x * 22)))
			add("chest", "ball", MASK2, V(0.9, 0.5, 0.95), CFrame.new(x * 1.66, 1.02, -0.06) * A(0, 0, rad(-x * 22)))
			add("chest", "ball", STEEL, V(0.32, 0.32, 0.26), CFrame.new(x * 1.66, 0.7, -0.62))
			-- the twin cylinders on its back, banded in dark steel, a hose from each up to the helmet
			add("chest", "tube", STEEL, V(1.9, 0.72, 0.72), CFrame.new(x * 0.46, 0.3, 1.0) * A(0, 0, pi / 2))
			add("chest", "ball", STEEL, V(0.72, 0.6, 0.72), CFrame.new(x * 0.46, 1.25, 1.0))
			add("chest", "ball", DRUM2, V(0.72, 0.5, 0.72), CFrame.new(x * 0.46, -0.65, 1.0))
			for _, y in { 0.85, -0.2 } do add("chest", "tube", DRUM2, V(0.2, 0.82, 0.82), CFrame.new(x * 0.46, y, 1.0) * A(0, 0, pi / 2)) end
			add("chest", "tube", MASK, V(0.36, 0.26, 0.26), CFrame.new(x * 0.46, 1.62, 1.0) * A(0, 0, pi / 2))
			add("chest", "tube", MASK2, V(0.95, 0.18, 0.18), CFrame.lookAt(V(x * 0.44, 1.66, 0.62), V(x * 0.4, 1.6, 0.2)) * ALONG)
		end
		add("chest", "box", MASK, V(1.4, 1.1, 0.24), CFrame.new(0, 0.3, 0.68))
		add("chest", "tube", MASK, V(0.34, 1.32, 1.12), CFrame.new(0, -1.58, 0.02) * A(0, 0, pi / 2))
		add("chest", "ball", SHADOW, V(1.35, 0.85, 1.02), CFrame.new(0, -1.86, 0.04))
		for x = -1, 1, 2 do add("chest", "box", JEWEL, V(0.2, 0.2, 0.12), CFrame.new(x * 0.24, -1.54, -0.58) * A(0, 0, pi / 4)) end -- a crown of three points for a buckle
		add("chest", "box", JEWEL, V(0.26, 0.26, 0.12), CFrame.new(0, -1.64, -0.58) * A(0, 0, pi / 4))
		-- head: a dark helmet, the jaw and the brow plate gold
		add("head", "ball", FLESH, V(0.9, 1, 0.95), CFrame.new(0, 0.48, -0.02))
		add("head", "box", ARMOR, V(0.62, 0.3, 0.3), CFrame.new(0, 0.08, -0.34))
		add("head", "ball", MASK, V(1.12, 0.98, 1.14), CFrame.new(0, 0.78, 0.08))
		add("head", "box", MASK, V(1, 0.26, 0.2), CFrame.new(0, 0.5, -0.46))
		add("head", "wedge", LILAC, V(0.24, 0.5, 0.46), CFrame.new(0, 1.05, -0.4) * A(rad(-6), 0, 0))
		add("head", "box", LILAC, V(0.2, 0.24, 0.95), CFrame.new(0, 1.24, 0.1) * A(rad(8), 0, 0))
		add("head", "box", ARMOR, V(0.13, 0.28, 0.14), CFrame.new(0, 0.33, -0.5))
		for x = -1, 1, 2 do
			add("head", "ball", INK, V(0.38, 0.2, 0.1), CFrame.new(x * 0.23, 0.51, -0.53) * A(0, 0, rad(x * 16)))
			add("head", "ball", SHEEN, V(0.31, 0.12, 0.1), CFrame.new(x * 0.23, 0.505, -0.56) * A(0, 0, rad(x * 16)))
			add("head", "ball", INK, V(0.07, 0.12, 0.06), CFrame.new(x * 0.18, 0.5, -0.61))
			add("head", "box", LILAC, V(0.44, 0.1, 0.14), CFrame.new(x * 0.23, 0.64, -0.55) * A(0, 0, rad(x * 20)))
			add("head", "box", MASK, V(0.2, 0.72, 0.62), CFrame.new(x * 0.47, 0.38, -0.12))
			add("head", "tube", LILAC, V(0.16, 0.36, 0.36), CFrame.new(x * 0.6, 0.68, 0.04))
			add("head", "tube", STEEL, V(0.2, 0.18, 0.18), CFrame.new(x * 0.62, 0.68, 0.04))
		end
		local mouth = add("head", "box", INK, V(0.34, 0.05, 0.1), CFrame.new(0, 0.12, -0.47))
		-- arms and legs are solved every frame
		local arms: { [number]: any }, legs: { [number]: any } = {}, {}
		for _, x in { 1, -1 } do
			local hand: { any } = {}
			for n = 1, 4 do hand[n] = { solid(m, "box", FLESH), solid(m, "box", n % 2 == 0 and FLESH or ARMOR) } end
			arms[x] = {
				upper = solid(m, "ball", FLESH), elbow = solid(m, "ball", MASK), fore = solid(m, "ball", FLESH), guard = solid(m, "tube", MASK),
				rimA = solid(m, "tube", ARMOR), rimB = solid(m, "tube", ARMOR), palm = solid(m, "box", FLESH), back = solid(m, "box", MASK2), thumb = solid(m, "box", FLESH), hand = hand,
			}
			legs[x] = { upper = solid(m, "ball", FLESH), knee = solid(m, "ball", JEWEL), rim = solid(m, "ball", ARMOR), fore = solid(m, "ball", FLESH), shin = solid(m, "ball", ARMOR), boot = solid(m, "ball", MASK), cuff = solid(m, "tube", MASK2) }
		end
		local self = { model = m, ink = m:FindFirstChildOfClass("Highlight") :: Highlight, fist = Vector3.zero, fistL = Vector3.zero, drawn = false }
		local list: { BasePart }, cfs: { CFrame } = {}, {}
		local function put(p: BasePart, cf: CFrame, size: Vector3)
			if (p.Size - size).Magnitude > 0.004 then p.Size = size end
			table.insert(list, p); table.insert(cfs, cf)
		end
		-- the joint between `a` and `to` for bones l1 and l2, bent towards `pole`; bones stretch when it is too far
		local function hinge(a: Vector3, to: Vector3, l1: number, l2: number, pole: Vector3): Vector3
			local d = to - a
			local len = math.max(d.Magnitude, 0.05)
			local u = d / len
			local far = math.max(1, len / ((l1 + l2) * 0.99))
			l1 *= far; l2 *= far
			local along = clamp((l1 * l1 - l2 * l2 + len * len) / (2 * len), -l1, l1)
			local side = pole - u * pole:Dot(u)
			return a + u * along + (side.Magnitude > 0.01 and side.Unit or V(1, 0, 0)) * math.sqrt(math.max(0, l1 * l1 - along * along))
		end
		function self.Away()
			for _, d in m:GetChildren() do
				if d:IsA("BasePart") then d.CFrame = AWAY end
			end
		end
		function self.Set(cf: CFrame, s: number, q: any)
			if CameraRig.Held() and self.drawn then
				return -- the blow lands: it hangs with everybody else
			end
			self.drawn = true
			table.clear(list); table.clear(cfs)
			local chest = cf * A(0, q.twist or 0, 0) * A(q.lean or 0, 0, 0)
			local joints: { [string]: CFrame } = {
				chest = chest,
				head = chest * CFrame.new(0, 1.18 * s, -0.06 * s) * A(0, -(q.twist or 0) * 0.85, 0) * A((q.nod or 0) - (q.lean or 0) * 0.6, 0, 0),
			}
			mouth.size = V(0.34, 0.05 + 0.2 * (q.yell or 0), 0.1)
			for _, e in set do put(e.p, joints[e.joint] * CFrame.new(e.at.Position * s) * e.at.Rotation, e.size * s) end
			local up = cf.UpVector
			for x, l in arms do
				local sh = chest * (V(x * 1.46, 0.42, 0) * s)
				local to = cf * ((x == 1 and q.rh or q.lh) * s)
				local el = hinge(sh, to, 1.16 * s, 1.2 * s, cf:VectorToWorldSpace(V(x * 0.9, -0.75, 0.3)))
				local a, b = CFrame.lookAt((sh + el) / 2, el, up), CFrame.lookAt(el, to, up)
				local far = (to - el).Magnitude
				put(l.upper, a, V(0.88, 0.92, (el - sh).Magnitude / s * 1.3) * s)
				put(l.elbow, CFrame.new(el), V(0.64, 0.64, 0.64) * s)
				put(l.fore, b * CFrame.new(0, 0, -far * 0.42), V(0.76, 0.78, far / s * 1.1) * s)
				put(l.guard, b * CFrame.new(0, 0, -far * 0.56) * ALONG, V(far / s * 0.5, 0.84, 0.84) * s)
				put(l.rimA, b * CFrame.new(0, 0, -far * 0.31) * ALONG, V(0.13, 0.94, 0.94) * s)
				put(l.rimB, b * CFrame.new(0, 0, -far * 0.81) * ALONG, V(0.13, 0.9, 0.9) * s)
				-- the hand: four fingers of two joints each, curled into a fist or spread
				local h = CFrame.new(to) * b.Rotation
				local z, open = s * 1.25 * (q.fist or 1), q.open or 0
				local curl = 1 - open
				put(l.palm, h * CFrame.new(0, 0, 0.02 * z), V(0.68, 0.6, 0.5) * z)
				put(l.back, h * CFrame.new(0, 0.3 * z, 0.02 * z), V(0.56, 0.12, 0.4) * z)
				for n, d in l.hand do
					local fx = (n - 2.5) * 0.17
					local f = h * CFrame.new(fx * z, 0.17 * z, -0.2 * z) * A(0, -fx * 1.5 * open, 0) * A(-0.25 * curl, 0, 0)
					put(d[1], f * CFrame.new(0, 0, -0.17 * z), V(0.155, 0.24, 0.36) * z)
					local g = f * CFrame.new(0, 0, -0.32 * z) * A(-1.55 * curl - 0.12, 0, 0)
					put(d[2], g * CFrame.new(0, 0, -0.16 * z), V(0.15, 0.2, 0.36) * z)
				end
				put(l.thumb, h * CFrame.new(-x * lerp(0.2, 0.44, open) * z, lerp(-0.12, 0, open) * z, lerp(-0.34, -0.14, open) * z) * A(0, x * lerp(1.2, 0.7, open), 0), V(0.18, 0.2, 0.42) * z)
				if x == 1 then self.fist = to else self.fistL = to end
			end
			for x, l in legs do
				local hip = chest * (V(x * 0.46, -1.86, 0) * s)
				local to = cf * ((x == 1 and (q.rf or STAND_R) or (q.lf or STAND_L)) * s)
				local kn = hinge(hip, to, 1.05 * s, 1.05 * s, cf:VectorToWorldSpace(V(x * 0.45, 0.15, -1)))
				local a, b = CFrame.lookAt((hip + kn) / 2, kn, cf.LookVector), CFrame.lookAt((kn + to) / 2, to, cf.LookVector)
				put(l.upper, a, V(0.86, 0.9, (kn - hip).Magnitude / s * 1.32) * s)
				put(l.rim, CFrame.new(kn) * b.Rotation * CFrame.new(0, 0.12 * s, 0), V(0.7, 0.56, 0.72) * s)
				put(l.knee, CFrame.new(kn) * b.Rotation * CFrame.new(0, 0.28 * s, 0), V(0.46, 0.44, 0.48) * s)
				put(l.fore, b, V(0.66, 0.7, (to - kn).Magnitude / s * 1.25) * s)
				put(l.shin, b * CFrame.new(0, 0.2 * s, 0), V(0.4, 0.44, 0.85) * s)
				put(l.cuff, CFrame.new(to) * b.Rotation * CFrame.new(0, 0, 0.14 * s) * ALONG, V(0.26, 0.66, 0.66) * s)
				put(l.boot, CFrame.new(to) * cf.Rotation * CFrame.new(0, -0.1 * s, -0.2 * s), V(0.56, 0.46, 1.05) * s)
			end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		self.Away()
		return self
	end
	-- one fist of a flurry, 0 = guard, 1 = arm at full length, below 0 = drawn back
	local function jab(x: number, e: number): Vector3
		local v = V(0.95, 0.05, -1.05):Lerp(V(0.35, 0.12, -3.1), e)
		return V(v.X * x, v.Y, v.Z)
	end
	local function flurry(right: boolean, e: number): any
		return {
			rh = jab(1, right and e or -0.15), lh = jab(-1, right and -0.15 or e), rf = V(0.9, -3.4, 0.9), lf = V(-0.85, -3.3, -0.35),
			twist = (right and 0.5 or -0.5) * e, lean = rad(-14), nod = rad(3), yell = 1, fist = 1.12,
		}
	end
	-- afterimages: whole golden fists that shoot on and thin out
	local FIST = (Kit:WaitForChild("GiantFist") :: BasePart).Size
	local function ghosts(c: any): (Vector3, Vector3, number, Color3, number, number) -> ()
		local m = inked(c, "NightAfterimages", INK)
		return function(at: Vector3, dir: Vector3, size: number, color: Color3, t: number, travel: number)
			local up = abs(dir.Unit.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)
			local q, cf = solid(m, "fist", color), CFrame.lookAt(at, at + dir, up)
			size *= 0.3
			q.Size, q.CFrame = FIST * size, cf * CFrame.new(0, 0, 1.1 * size) * FX.FLIP
			FX.Fade(q, t, { CFrame = cf * CFrame.new(0, 0, 1.1 * size - travel) * FX.FLIP, Size = FIST * size * V(0.3, 0.3, 1.25), Transparency = 0.1 }, "Quart")
		end
	end
	local STAR = { INK, GOLD, CREAM }

	------------------------------------------------------------------ Q: five knives between five fingers
	-- where the server's fan of five ends: the first obstacle on each line, or the end of the street
	local function fanEnds(from: Vector3): { Vector3 }
		local base = math.atan2(BOSS.X - from.X, -(BOSS.Z - from.Z))
		local ends: { Vector3 } = {}
		for i = 1, 5 do
			local a = base + (i - 3) * rad(12.5)
			local d = V(sin(a), 0, -cos(a))
			local far = 48
			local limit = (from.Z - (BOSS.Z + 5)) / math.max(0.2, -d.Z)
			far = math.min(far, math.max(8, limit))
			for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
				if real(b) then
					local r = b.Position - from
					local along = r.X * d.X + r.Z * d.Z
					if along > 3 and along < far and V(r.X - d.X * along, 0, r.Z - d.Z * along).Magnitude <= 2.6 then far = along end
				end
			end
			ends[i] = V(from.X, FLOOR + 3, from.Z) + d * far
		end
		return ends
	end
	function scenes.KnifeThrow(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local clear = clearing(c, pos.Z - 14)
		clear(true)
		local side = pos.X > 0 and -1 or 1
		local steel, wind = inked(c, "NightKnives", INK), inked(c, "NightStreaks", nil, SHEEN, 0.35)
		local knives: { any } = {}
		for i = 1, 5 do knives[i] = { draw = sculpt(steel, knifePieces()), trail = streak(wind, STEEL), from = CFrame.new() } end
		local ends = fanEnds(home)
		-- the fan between his fingers, spread = how far it has opened
		local function held(i: number, spread: number): CFrame
			return c.rig:HandWorld() * CFrame.new((i - 3) * 0.1 * S, 0.06 * S, -0.16 * S) * A(0, (3 - i) * rad(21) * spread, 0) * A(0, 0, pi / 2)
		end
		FX.Mood(STEEL, -0.03, 0.3, -0.05)

		-- 1. up beside his head, five fanned blades, and a smile
		local RAISED, COCKED = reach(1.42, 0.78, -0.55, 82, 0, -8), reach(1.5, 0.95, 0.2, 105, 0, -14)
		local eye1, look1 = pos + mid + V(3.6, -0.9, -11), pos + mid + V(0.85, 0.75, 0)
		run(c, 0.45, function(k, dt)
			local e = smooth(seg(k, 0, 0.55))
			local fan = out(seg(k, 0.35, 0.8), 2.4)
			face(p, "Open", "Smirk")
			local lean = rad(5 * e)
			p.cf = body(pos, -0.22 * e, S, 0, lean)
			plant(p, 0.5, 0.14 * e, 0.02, lean)
			p.rh, p.lh = HOME_R:Lerp(RAISED, e) + V(0.2, 0, -0.4) * sin(e * pi), HOME_L:Lerp(reach(-1.12, -0.62, -0.1, 0, 0, -30), e)
			g.bendR, g.bendL, g.openR, g.squint = V(0.3, -0.3, 0.05) * e, V(-0.2, -0.02, 0.15) * e, fan, 0.3 + 0.3 * e
			breeze(c, dt, 0.03, 0.05)
			for i, q in knives do q.draw(k > 0.2 and held(i, fan) or nil, 0.42 * S * math.min(1, seg(k, 0.2, 0.4) + 0.2)) end
			if k > 0.35 and c.once("fan") then FX.Sound("draw", 1.3, 1.2) end
			for i = 1, 5 do
				if k > 0.45 + i * 0.09 and c.once("glint" .. i) then spark(held(i, fan) * V(0, 0, -0.9 * S), 0.55, WHITE); FX.Sound("tick", 1.5 + i * 0.12, 0.7) end
			end
			cam(eye1 + V(-0.6, 0.1, 1.6) * smooth(k), look1, lerp(50, 44, k), lerp(-5, -1, k))
		end)

		-- 2. the wrist snaps, the fingers fly open, and they are gone
		local LET = 0.7
		local THROWN = reach(0.42, 0.22, -1.72, -6, 0, 0)
		local eye2, look2 = pos + V(side * 11, 5, 4.5), pos + V(0, 2.8, -8)
		run(c, hit, function(k, dt, t)
			local cock = smooth(seg(t, 0.45, 0.6))
			local flick = out(seg(t, 0.62, 0.74), 3)
			face(p, "Open", flick > 0 and "Grin" or "Smirk")
			local lean = rad(lerp(5 + 5 * cock, -17, flick))
			p.cf = body(pos + V(0, 0, -0.9 * flick), lerp(-0.22 - 0.3 * cock, 0.3, flick), S, -0.12 * S * flick, lean)
			plant(p, 0.56, lerp(0.14, 0.5, flick), 0.02 + 0.12 * flick, lean)
			p.rh = RAISED:Lerp(COCKED, cock):Lerp(THROWN, flick)
			p.lh = reach(-1.12, -0.62, -0.1, 0, 0, -30):Lerp(reach(-1.3, -0.2, 0.55), flick)
			g.bendR, g.bendL, g.openR, g.squint = V(0.3, -0.25, 0.05) * (1 - flick), V(-0.2, -0.05, 0.12), 1.25, 0.45
			breeze(c, dt, flick > 0 and 0.12 or -0.05, 0)
			if flick > 0 and c.once("whip") then FX.Sound("swing", 1.3, 1.5) end
			if t >= LET and c.once("let") then
				for i, q in knives do q.from = held(i, 1) end
				FX.Sound("slash", 1.6, 1.4); FX.Sound("steel", 1.4, 1); FX.SpeedLines(0.35, SHEEN); FX.Shake(0.7)
				hoop(across(c.rig:HandWorld().Position + V(0, 0, -1), V(0, 0, -1)), 0.5, 4.5, SHEEN, 0.24, true)
			end
			local fly = seg(t, LET, hit) ^ 1.25
			for i, q in knives do
				if t < LET then q.draw(held(i, 1), 0.42 * S) continue end
				local a = q.from.Position
				local at = a:Lerp(ends[i], fly)
				q.draw(CFrame.lookAt(at, ends[i]) * A(0, 0, pi / 2 + t * 26), lerp(0.42 * S, 1.35, math.min(1, fly * 3)))
				local dir = (ends[i] - a).Unit
				q.trail(at + dir * 0.2, at - dir * math.min((at - a).Magnitude, 7), 0.36)
			end
			local e = smooth(seg(t, LET - 0.02, hit))
			if t < LET - 0.08 then
				cam(eye1 + V(-0.6, 0.1, 1.6), look1, 44, -1)
			else
				cam(eye2 + V(side * 0.6, 0.8, -2) * e, look2 + V(0, 0, -5) * e, lerp(54, 60, e), side * lerp(-5, 2, e))
			end
		end)

		-- 3. five hits in one
		CameraRig.Hit(1.4); FX.ImpactFrame(STEEL); FX.Shake(1.9)
		FX.Sound("cleave", 1.2, 1.4); FX.Sound("steel", 0.9, 1.4); FX.Sound("sub", 1, 0.8)
		for i, at in ends do
			spark(at + V(0, 0, 0.8), i == 3 and 3.6 or 2.4, i == 3 and WHITE or SHEEN)
			hoop(across(at, at - V(pos.X, at.Y, pos.Z)), 0.6, 4, i % 2 == 0 and STEEL or SHEEN, 0.28, true)
			FX.Burst(at, "spark", 7, WHITE, STEEL, 26, 0.8, 0.35)
		end
		local star = shockStar(c, { INK, STEEL, WHITE }, 12)
		watch(c, function(k, t)
			local T = t - hit
			star(ends[3] + V(0, 0.4, 1.4), 6.5, seg(T, 0, 0.24))
			local thin = 1 - seg(T, 0, 0.1)
			for i, q in knives do
				local dir = (ends[i] - q.from.Position).Unit
				q.draw(CFrame.lookAt(ends[i], ends[i] + dir) * A(0.05 * sin(T * 90) * (1 - seg(T, 0, 0.2)), 0, pi / 2), 1.35 * (1 - smooth(seg(T, 0.2, 0.32))))
				q.trail(ends[i], ends[i] - dir * 7 * thin, 0.36 * thin)
			end
			if T > 0.05 and c.once("street") then clear(false) end
			local calm = smooth(seg(k, 0.2, 0.85))
			face(p, calm > 0.35 and calm < 0.9 and "Shut" or "Open", "Smirk")
			local lean = rad(-17 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -0.9)):Lerp(home, calm), 0.3 * (1 - calm), S, -0.12 * S * (1 - calm), lean)
			plant(p, lerp(0.56, 0.42, calm), 0.5 * (1 - calm), 0.14 * (1 - calm), lean)
			p.rh, p.lh = THROWN:Lerp(HOME_R, calm), reach(-1.3, -0.2, 0.55):Lerp(HOME_L, calm)
			g.bendR, g.bendL, g.openR = V(0.12, -0.05, 0) * sin(calm * pi), Vector3.zero, 1.25 * (1 - calm)
			settle(seg(k, 0.12, 0.98), eye2 + V(side * 0.6, 0.8, -2), look2 + V(0, 0, -5), 60, side * 2)
		end)
		star()
	end

	------------------------------------------------------------------ E: he does not even unfold his arms
	function scenes.PhantomBarrage(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 17, 1, 28)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g, gd, ghost = gear(c), guardian(c), ghosts(c)
		local dust = motes(c, CREAM, GOLD)
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		local side = pos.X > 0 and -1 or 1
		local AHEAD = V(0, 0, -1)
		local post = V(pos.X, FLOOR + 4.9, pos.Z - 6) -- its chest, right in front of him
		FX.Mood(GOLD, -0.05, 0.3, -0.05)
		local function smug(k: number, t: number)
			face(p, "Open", "Smirk")
			local lean = rad(6 * k)
			p.squash = Vector3.one
			p.cf = body(pos, 0, S, 0.02 * S * sin(t * 4) * k, lean)
			plant(p, lerp(0.42, 0.52, k), 0, 0.02, lean)
			g.fold(p, k, HOME_R, HOME_L, t)
			g.squint = 0.3 + 0.3 * k
		end

		-- 1. arms folded; it is simply there
		local eye1, look1 = pos + V(side * 10.5, 3.2, -17), pos + V(0, 4.3, -3)
		run(c, 0.45, function(k, dt, t)
			smug(smooth(seg(k, 0, 0.6)), t)
			breeze(c, dt, -0.05, 0.04)
			local rise = out(seg(k, 0.18, 0.8), 2.4)
			if k > 0.18 then
				if c.once("rise") then
					poof(post + V(0, -2, 0), 1.6, 8); FX.Sound("void", 1.1, 1, 0.4); FX.Sound("charge", 1, 0.9, 0.5); FX.Shake(0.8)
					for i = 1, 3 do hoop(V(post.X, FLOOR + 0.2 + i * 0.12, post.Z), 1, 5 + i * 3.4, i == 2 and CREAM or GOLD, 0.36 + i * 0.06) end
				end
				local guard = smooth(seg(k, 0.45, 1))
				gd.Set(CFrame.new(post + V(0, -2 * (1 - rise), 2.2 * (1 - rise))), GUARD * lerp(0.35, 1, rise), {
					rh = V(1.9, -0.6, 0.5):Lerp(V(0.95, 0.15, -0.95), guard), lh = V(-1.9, -0.6, 0.5):Lerp(V(-0.95, 0.15, -0.95), guard),
					lean = rad(8 - 18 * guard), nod = rad(-6 * (1 - guard)), open = 1 - guard, yell = 0.2,
				})
			end
			dust(CFrame.new(post + V(0, -3, 0)), V(5, 0.5, 5), 60 * rise, 0.7, 14)
			cam(eye1 + V(-side * 1.2, 0.3, 1.6) * smooth(k), look1, lerp(56, 50, k), side * lerp(5, 1, k))
		end)

		-- 2. left, right, left, right, too fast to count; the last one takes its time
		local T0, BEAT, QUICK = 0.47, 0.066, 11
		local LASTAT = T0 + BEAT * QUICK
		local eye2, look2 = pos + V(side * 15.5, 5.2, -6), pos + V(0, 4.4, -8)
		local eye2b = pos + V(side * 13.5, 6.4, -3)
		local star = shockStar(c, STAR, 14)
		local count = 0
		run(c, hit, function(k, dt, t)
			smug(1, t)
			local i = clamp(floor((t - T0) / BEAT) + 1, 1, QUICK + 1)
			local f = clamp((t - T0) / BEAT - (i - 1), 0, 1)
			local e = f < 0.45 and out(f / 0.45, 2) or 1 - 0.85 * smooth((f - 0.45) / 0.55)
			local right = i % 2 == 0
			if i > QUICK then
				local w = seg(t, LASTAT, hit)
				right, e = true, w < 0.5 and -0.8 * out(w / 0.5) or lerp(-0.8, 1.3, inn(seg(w, 0.5, 1), 1.8))
			end
			local at = post + V(0, 0, -1.6 * seg(t, T0, hit) - 1.4 * (i > QUICK and math.max(e, 0) or 0))
			gd.Set(CFrame.new(at), GUARD, flurry(right, e))
			breeze(c, dt, 0.05 + 0.03 * math.max(e, 0), 0.04 * sin(t * 30))
			dust(CFrame.new(at + V(0, -3, 0)), V(5, 0.5, 5), 45, 0.7, 14)
			if i <= QUICK and i > count then
				count = i
				local x = right and 0.4 or -0.4
				for n = 1, 3 do
					ghost(at + V(rng:NextNumber(-1.7, 1.7), rng:NextNumber(-1.3, 1.5), rng:NextNumber(-2.2, -1.2)) * GUARD, AHEAD, rng:NextNumber(2.4, 3.8), n == 1 and LILAC or n == 2 and ARMOR or FLESH, 0.2, rng:NextNumber(6, 10))
				end
				local mark = at + V(x + rng:NextNumber(-1, 1), rng:NextNumber(-0.9, 1.2), -3.9) * GUARD
				hoop(across(mark, AHEAD), 0.5, 2.8 + i * 0.22, right and CREAM or GOLD, 0.2)
				if i % 2 == 0 then spark(mark, 1.3, WHITE) end
				if i % 3 == 0 then FX.Puffs(V(mark.X, FLOOR + 0.4, mark.Z - 2), 3, 5, 1, DUST, 0.35, 1.4) end
				FX.Sound("punch", 1.15 + i * 0.045, 0.7); FX.Shake(0.3 + i * 0.07)
			end
			if i > QUICK and c.once("wind") then FX.Sound("swing", 0.75, 1.4); FX.SpeedLines(0.25, CREAM) end
			local m = smooth(k)
			cam(eye2:Lerp(eye2b, m), look2 + V(0, 0, -1.5 * m), lerp(58, 62, m), side * lerp(4, -4, m))
		end)

		-- 3. the end of the lane
		local mark: Vector3 = gd.fist + V(0, 0, -1.6)
		CameraRig.Hit(1.5); FX.ImpactFrame(GOLD); FX.Shake(2.3)
		FX.Sound("punch", 0.65, 1.6); FX.Sound("blast", 0.85, 1.2); FX.Sound("sub", 0.8, 1.1)
		for i = 1, 4 do hoop(across(mark + V(0, 0, -i * 2.2), AHEAD), 0.8, 3.4 + i * 1.8, i % 2 == 0 and GOLD or CREAM, 0.24 + i * 0.05) end
		hoop(V(mark.X, FLOOR + 0.35, mark.Z), 1, 13, GOLD, 0.38); hoop(V(mark.X, FLOOR + 0.5, mark.Z), 1, 9, BILE, 0.34)
		ghost(mark + V(0, 0, 1), AHEAD, 8, ARMOR, 0.34, 17)
		FX.Burst(mark, "spark", 15, CREAM, GOLD, 44, 1.2, 0.4)
		watch(c, function(k, t)
			local T = t - hit
			star(mark + V(0, 0, 0.6), 7, seg(T, 0, 0.26))
			if T > 0.05 and c.once("street") then clear(false) end
			local gone = inn(seg(T, 0.12, 0.27), 1.6)
			if gone < 1 then
				gd.Set(CFrame.new(post + V(0, 1.2 * gone, -3)), GUARD * (1 - 0.7 * gone), flurry(true, lerp(1.3, 0.3, gone)))
			elseif c.once("fold") then
				gd.Away()
			end
			if gone > 0.35 and c.once("dust") then scatter(post + V(0, 0, -3), 14, 17); FX.Sound("wind", 1.5, 0.7, 0.3) end
			dust(CFrame.new(post + V(0, -1, -3)), V(4, 5, 4), T < 0.25 and 90 or 0, 0.8, 9)
			local calm = smooth(seg(k, 0.55, 1))
			face(p, "Open", "Smirk")
			local lean = rad(6 * (1 - calm))
			p.cf = body(pos:Lerp(home, calm), 0, S, 0, lean)
			plant(p, lerp(0.52, 0.42, calm), 0, 0.02 * (1 - calm), lean)
			g.fold(p, 1 - calm, HOME_R, HOME_L, t)
			g.squint = 0.3
			settle(seg(k, 0.16, 0.98), eye2b, look2 + V(0, 0, -1.5), 62, side * -4)
		end)
		star()
	end

	------------------------------------------------------------------ R: the world is his
	function scenes.StoppedTimeRoadRoller(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 9, 19)
		pos = V(pos.X, FLOOR, pos.Z)
		c.pos = pos
		local hit, last = c.data.HitAt, c.data.Duration
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -40)
		clear(true)
		local g, gd, ghost = gear(c), guardian(c), ghosts(c)
		local flames, dust = aura(c, 54), motes(c, CREAM, BILE)
		local side = pos.X > 0 and -1 or 1
		-- the colour of stopped time goes with the trash even if the scene is cut short
		local grade = keep(c, Instance.new("ColorCorrectionEffect"))
		grade.Name, grade.Parent = "NightTimeStop", Lighting
		local calmEyes = GuiService.ReducedMotionEnabled
		local function plain()
			grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = 0, 0, 0, WHITE
		end
		local STOP = 1.5
		local function frozen(age: number)
			if age < 0 then return end
			if age < 0.15 and not calmEyes then -- one negative, then bile and moss
				grade.Contrast, grade.Saturation, grade.Brightness, grade.TintColor = -2, -0.2, 0, BILE:Lerp(WHITE, 0.45)
			else
				local e = out((age - 0.15) / 0.3)
				grade.Contrast, grade.Saturation, grade.Brightness = lerp(0.8, 0.3, e), lerp(-0.9, -0.55, e), -0.02
				grade.TintColor = BILE:Lerp(WHITE, 0.28)
			end
		end
		-- dust that hangs in the air. It runs on its own clock, so it can stop dead
		local crowd = inked(c, "NightDust")
		local specks: { any } = {}
		for i = 1, 60 do
			local z = i % 2 == 0 and rng:NextNumber(-24, 0) or rng:NextNumber(-9, 9)
			specks[i] = { p = solid(crowd, "box", i % 3 == 0 and CREAM or i % 3 == 1 and GOLD or BILE), at = V(rng:NextNumber(-15, 15), rng:NextNumber(0, 14), z), v = rng:NextNumber(3, 8), s = rng:NextNumber(0.12, 0.34) }
		end
		local clock = 0
		local function drift(dt: number, power: number)
			clock += dt
			for i, q in specks do
				local at = pos + V(q.at.X, 0.4 + (q.at.Y + clock * q.v) % 14, q.at.Z)
				local lens = CameraRig.Override
				if power < 0.03 or (lens and (lens.Position - at).Magnitude < 7) then q.p.CFrame = AWAY continue end -- never a slab in the lens
				q.p.Size = V(1, 1, 1) * q.s * power
				q.p.CFrame = CFrame.new(at) * A(clock * 2 + i, i, clock)
			end
		end
		FX.Mood(MOSS, -0.12, 0.35, -0.15)

		-- 1. his back. Then, slowly, the rest of him
		run(c, 1.0, function(k, dt, t)
			local turn = smooth(seg(k, 0.26, 0.86))
			local grin = k > 0.7
			face(p, "Open", grin and "Grin" or "Smirk")
			local yaw = lerp(0.12, pi - 0.42, turn) -- the shoulders go, the feet only follow half way
			local lean = rad(lerp(5, -5, turn))
			p.cf = body(pos, yaw, S, -0.03 * S * sin(turn * pi), lean)
			plant(p, 0.56, 0.08, 0.02, lean, 0.45 * turn)
			p.rh, p.lh = reach(1.1, -0.72, -0.12, 0, 0, 30), reach(-1.1, -0.72, -0.12, 0, 0, -30) -- on his hips
			g.bendR, g.bendL, g.squint = V(0.36, -0.12, 0.12), V(-0.36, -0.12, 0.12), 0.45
			breeze(c, dt, -0.07, 0.07 * sin(t * 9))
			flames(pos, 6.4, 0.35 + 0.45 * smooth(k), t)
			drift(dt, smooth(k))
			dust(CFrame.new(pos + V(0, 0.4, -1)), V(9, 0.4, 7), 40, 0.6, 15)
			if c.once("hush") then FX.Sound("wind", 0.55, 1, 0.9); FX.Sound("sub", 0.55, 0.9) end
			if turn > 0.05 and c.once("turn") then FX.Sound("void", 0.9, 0.9, 0.6) end
			if grin and c.once("grin") then
				spark(p.cf * (V(0.42, 0.12, -1.2) * S), 1.5, CREAM); FX.Sound("draw", 0.7, 1); FX.Sound("tick", 1.3, 1); FX.Shake(0.5)
				hoop(pos + V(0, 0.3, 0), 2, 16, GOLD, 0.5)
			end
			local e = smooth(k)
			cam(pos + V(lerp(-3.4, 1.6, e), lerp(1.4, 3, e), lerp(12.5, 9.2, e)), pos + mid + V(lerp(0.6, 0, e), 0.55, 0), lerp(50, 42, e), lerp(-7, 3, e))
		end)

		-- 2. it comes out of him with its arms thrown wide, and everything stops
		local over = pos + V(0, 9.4, -4.6)
		local domeSkin = inked(c, "NightDome", nil, BILE, 1)
		local dome: { any } = {}
		for i, l in { { GOLD, 0.45 }, { BILE, 0.6 }, { MOSS, 0.55 } } do
			dome[i] = solid(domeSkin, "ball", l[1] :: Color3)
			dome[i].Transparency = l[2]
		end
		run(c, 2.0, function(k, dt, t)
			local age = t - STOP
			local rise = out(seg(t, 1.02, 1.36), 2.4)
			local wide = out(seg(t, STOP - 0.08, STOP + 0.08), 3)
			local live = math.min(t, STOP + 0.12)
			if c.once("rise") then
				poof(pos + V(0, 5, -5), 2, 11); FX.Sound("void", 0.7, 1.5, 0.8); FX.Sound("charge", 0.65, 1.1, 0.7); FX.Shake(1.3)
				hoop(pos + V(0, 0.3, -1), 1.5, 16, GOLD, 0.5); hoop(pos + V(0, 0.5, -1), 1, 10, BILE, 0.42)
			end
			face(p, "Open", wide > 0 and "Open" or "Grin")
			local lean = rad(lerp(-6, 9, wide))
			p.cf = body(pos, pi - 0.12, S, 0, lean)
			plant(p, 0.66, 0.06, 0.04, lean)
			p.rh = reach(1.1, -0.72, -0.12, 0, 0, 30):Lerp(reach(0.62, -0.42, -1.2, 40), smooth(seg(t, 1.05, 1.35))):Lerp(reach(1.85, 0.72, -0.35, 25, -55, 0), wide)
			p.lh = reach(-1.1, -0.72, -0.12, 0, 0, -30):Lerp(reach(-0.62, -0.42, -1.2, 40), smooth(seg(t, 1.05, 1.35))):Lerp(reach(-1.85, 0.72, -0.35, 25, 55, 0), wide)
			g.bendR, g.bendL = V(0.5, -0.2, -0.1) * (1 - wide) + V(0.02, -0.12, 0) * wide, V(-0.5, -0.2, -0.1) * (1 - wide) + V(-0.02, -0.12, 0) * wide
			g.openR, g.openL = 1.2 * wide, 1.2 * wide
			local cross = smooth(seg(t, 1.1, 1.38))
			gd.Set(CFrame.new((pos + V(0, 4, -3)):Lerp(over, rise) + V(0, 0.12 * sin(live * 5), 0)) * A(0, pi, 0), GUARD * lerp(0.35, 1.0, rise), {
				rh = V(1.9, -0.8, -0.3):Lerp(V(-0.45, 0.25, -1.35), cross):Lerp(V(2.9, 0.72, -0.6), wide), lh = V(-1.9, -0.8, -0.3):Lerp(V(0.45, 0.0, -1.45), cross):Lerp(V(-2.9, 0.72, -0.6), wide),
				rf = V(0.95, -3.45, 0.5), lf = V(-0.95, -3.2, 0.9), lean = rad(-12 * cross * (1 - wide) + 12 * wide), nod = rad(6 * wide), open = wide, yell = wide, fist = 1.05,
			})
			flames(pos, 7, age < 0 and lerp(0.8, 1.25, rise) or 1.25, live)
			dust(CFrame.new(pos + V(0, 0.4, -1)), V(11, 0.4, 8), age < 0 and 60 or 0, 0.7, 22)
			drift(age < 0 and dt * (1 + 3 * rise) or 0, 1)
			breeze(c, dt, -0.1 * (1 - wide), 0)
			if age >= 0 then
				if c.once("stop") then
					FX.Mood(nil, nil, 0.05)
					gd.ink.OutlineColor = CREAM
					FX.Sound("void", 0.45, 1.8, 0.9); FX.Sound("boom", 0.5, 1.5); FX.Sound("sub", 0.5, 1.3); FX.Shake(2.2); CameraRig.Hit(0.6)
					for i = 1, 4 do task.delay((i - 1) * 0.06, hoop, pos + V(0, 0.3 + i * 0.1, 0), 2, 18 + i * 13, i % 2 == 0 and CREAM or BILE, 0.46 + i * 0.05) end
				end
				frozen(age)
				for i, q in dome do
					local r = 150 * inn(seg(age, (i - 1) * 0.06, 0.36 + (i - 1) * 0.06), 1.5)
					q.Size, q.CFrame = V(1, 1, 1) * math.max(r, 0.1), (r > 149 or r < 0.2) and AWAY or CFrame.new(over)
				end
				for i = 0, 1 do
					if age > 0.2 + i * 0.17 and c.once("tick" .. i) then FX.Sound("tick", 0.8 - i * 0.22, 1.7) end
				end
			end
			local e = out(k * 1.25, 2)
			cam(pos + V(lerp(1.6, side * 4.6, e), lerp(3, 2.4, e), lerp(9.2, 19, e)), pos + V(0, lerp(4, 7.6, e), 0), lerp(42, 58, e), lerp(3, -4, e))
		end)
		for _, q in dome do q.CFrame = AWAY end
		dust(AWAY, V(1, 1, 1), 0, 1, 0)
		flames()

		-- 3. twelve knives that have nowhere to be just yet
		local steel, wind = inked(c, "NightKnives", INK), inked(c, "NightStreaks", nil, SHEEN, 0.35)
		local knives: { any } = {}
		for i = 1, 12 do
			local row = (i - 1) % 2
			local u = (i - 6.5) / 5.5
			local at = pos + V(u * 10.5, 4.4 + 5.6 * cos(u * 1.45) + row * 1.5, -9.5 + 3.2 * u * u - row * 1.8)
			local to = V(BOSS.X + u * 6 + (row - 0.5) * 2, FLOOR + 5.5 + 5.5 * ((i * 0.618) % 1), BOSS.Z + 6.5)
			knives[i] = { draw = sculpt(steel, knifePieces()), trail = streak(wind, STEEL), at = at, to = to, cf = CFrame.lookAt(at, to) * A(0, 0, u * 0.7) }
		end
		-- first down the points at him, then right past them, then out along the arc at what they are for
		local eye3: { Vector3 } = { pos + V(-side * 7, 4.6, -19.5), pos + V(-side * 18.5, 7.4, -9), pos + V(-side * 7.5, 10.6, 4.5) }
		local look3: { Vector3 } = { pos + V(0, 6.6, -3), pos + V(0, 7.4, -11), pos + V(0, 6.6, -22) }
		local function glide(list: { Vector3 }, e: number): Vector3
			return list[1]:Lerp(list[2], e):Lerp(list[2]:Lerp(list[3], e), e)
		end
		local function idle(pointing: number, dt: number)
			face(p, "Open", "Grin")
			p.cf = body(pos, 0, S, 0, rad(4 * (1 - pointing)))
			plant(p, 0.6, 0.1, 0.03, rad(4 * (1 - pointing)))
			breeze(c, dt, 0.02, 0)
		end
		run(c, 2.8, function(k, dt, t)
			frozen(t - STOP)
			idle(0, dt)
			p.rh, p.lh = reach(1.42, 0.95, -0.35, 80), reach(-1.1, -0.72, -0.12, 0, 0, -30)
			g.bendR, g.bendL, g.openR, g.openL = V(0.3, -0.25, 0), V(-0.42, 0.02, 0.12), 1, 0
			if c.once("faces") then -- a cut: he already stands the other way round
				for _, q in c.crew do q.motion.from, q.motion.fresh = nil, false end
			end
			if k < 0.55 then
				gd.Set(CFrame.new(pos + V(0, 9.4, 1.5)), GUARD, { rh = V(2.3, 0.7, -0.7), lh = V(-2.3, 0.7, -0.7), lean = rad(4), open = 1 })
			elseif c.once("aside") then
				gd.Away() -- the lens comes round through where it stands
			end
			drift(0, 1)
			for i, q in knives do
				local a = (i - 1) * 0.018
				local pop = out(seg(t, 2.0 + a, 2.1 + a), 3)
				q.draw(pop > 0 and q.cf + q.cf.LookVector * -5 * (1 - pop) or nil, 1.55 * math.max(pop, 0.1)) -- thrown, and stopped dead
				q.trail(pop > 0 and pop < 1 and q.at or nil, q.at - q.cf.LookVector * 7 * (1 - pop), 0.5)
				if pop >= 1 and c.once("k" .. i) then FX.Sound("tick", 1.2 + i * 0.06, 0.6) end
				local gl = seg(k, 0.3 + i * 0.045, 0.34 + i * 0.045)
				if gl > 0 and c.once("g" .. i) then spark(q.cf * V(0, 0, -2.6), 0.8, WHITE) end
			end
			if c.once("in") then FX.Sound("steel", 0.7, 1.2); FX.Sound("wind", 0.45, 0.6, 0.7) end
			local e = smooth(k) * 0.75 + k * 0.25
			cam(glide(eye3, e), glide(look3, e), lerp(58, 62, e), side * lerp(7, -3, e))
		end)

		-- 4. and it all moves again
		local truckInk = inked(c, "NightRoller", CREAM) -- a pale rim: black would drown in the night sky
		local truck = sculpt(truckInk, rollerPieces())
		local shadow = keep(c, solid(FX.Folder, "tube", INK))
		shadow.Name, shadow.Transparency = "NightRollerShadow", 0.35
		local lampAt = keep(c, solid(FX.Folder, "box", CREAM))
		lampAt.Name, lampAt.Transparency, lampAt.Size = "NightLamp", 1, V(0.2, 0.2, 0.2)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = hex("FFF3DC"), 34, 0, false, lampAt
		local GO, STUCK, CUT = 2.94, 3.16, 3.2
		local TILT = 0.8
		local land = rollerRest(BOSS, TILT)
		local POINT = reach(0.5, -0.12, -1.72, -16)
		local eye4, look4 = pos + V(side * 14.5, 5.4, 2), pos + V(0, 6.8, -11)
		local eye4b, look4b = V(side * 19, FLOOR + 3, BOSS.Z + 25), V(0, FLOOR + 11, BOSS.Z + 5)
		local chunks = rubble(c, 20, V(BOSS.X, FLOOR + 0.6, BOSS.Z + 11), 17, 26)
		run(c, hit, function(k, dt, t)
			local down = out(seg(t, 2.84, 2.98), 3)
			idle(down, dt)
			if t < GO then frozen(t - STOP) elseif c.once("resume") then
				plain(); FX.Mood(GOLD, -0.04, 0.1, 0); gd.ink.OutlineColor = INK
				FX.Flash(CREAM, 0.35, 0.18); FX.Sound("tick", 0.6, 1.8); FX.Sound("cleave", 1.1, 1.4); FX.Sound("lunge", 0.6, 1.5)
				FX.Shake(1.5); FX.SpeedLines(0.3, CREAM); hoop(pos + V(0, 0.3, 0), 3, 22, CREAM, 0.35)
			end
			local lean = rad(-15 * down)
			p.cf = body(pos + V(0, 0, -0.8 * down), 0, S, -0.08 * S * down, lean)
			plant(p, 0.62, 0.4 * down, 0.08 * down, lean)
			p.rh, p.lh, p.point = reach(1.42, 0.95, -0.35, 80):Lerp(POINT, down), reach(-1.1, -0.72, -0.12, 0, 0, -30), down > 0.1
			g.bendR, g.openR = V(0.3, -0.25, 0) * (1 - down), 1 - math.min(1, down * 4)
			drift(t < GO and 0 or dt * 4, 1 - seg(t, 3.1, 3.4))
			if t < CUT then
				gd.Set(CFrame.new(pos + V(0, 10.4, 1.2)), GUARD, { rh = V(1.6, 1.6, -0.6):Lerp(V(0.7, -0.4, -2.5), down), lh = V(-2.1, 0.3, -0.5), lean = rad(-12 * down), twist = 0.35 * down, open = 1 - down, yell = down })
			elseif c.once("leap") then
				gd.Away()
			end
			local fly = inn(seg(t, GO, STUCK), 1.5)
			for i, q in knives do
				local at = q.at:Lerp(q.to, fly)
				q.draw(CFrame.lookAt(at, q.to + (q.to - q.at)) * A(0, 0, (i - 6.5) * 0.13 + fly * 9), lerp(1.55, 1.8, fly))
				q.trail(fly > 0 and at or nil, at - (q.to - q.at).Unit * math.min(12, (at - q.at).Magnitude), 0.8 * (1 - seg(t, STUCK, STUCK + 0.1)))
				if t >= STUCK - 0.02 + (i % 4) * 0.02 and c.once("stick" .. i) then
					spark(q.to + V(0, 0, 0.8), 2.2, i % 2 == 0 and WHITE or CREAM); FX.Burst(q.to, "spark", 5, WHITE, STEEL, 26, 0.9, 0.3)
					FX.Sound("steel", 0.9 + i * 0.05, 0.8); FX.Shake(1)
				end
			end
			-- the sky gets heavy
			local fall = inn(seg(t, 3.12, hit), 1.9)
			if fall > 0 then
				local high = land + V(0, 48 * (1 - fall), 0)
				lampAt.CFrame, lamp.Brightness = CFrame.new(high * HUB + V(side * 7, -1, 9)), 1.6
				truck(high * A(0.25 * (1 - fall), 0.3 * (1 - fall), 0.22 * (1 - fall)), 1)
				shadow.Size, shadow.CFrame = V(0.06, 15 * fall + 3, 15 * fall + 3), CFrame.new(BOSS.X, FLOOR + 0.12, BOSS.Z + 8) * A(0, 0, pi / 2)
				if c.once("falls") then FX.Sound("wind", 0.45, 1.6, 0.6); FX.Sound("void", 0.6, 1.1, 0.5) end
				FX.Shake(0.4 + fall)
				if fall > 0.4 and c.once("rush") then FX.SpeedLines(0.35, CREAM) end
			end
			if t < CUT then
				local e = smooth(seg(t, 2.8, CUT))
				cam(eye4 + V(0, 0, 0.8) * e, look4 + V(0, 0, -2) * e, lerp(63, 66, e), side * -4)
			else -- from the kerb, looking up at what is coming
				local e = inn(seg(t, CUT, hit), 2)
				cam(eye4b, (look4b + V(0, 20, 0)):Lerp(look4b, e), lerp(74, 66, e), side * lerp(-9, -4, e))
			end
		end)

		-- 5. ROAD ROLLER. And then the fists
		shadow.CFrame = AWAY
		local rim = truckInk:FindFirstChildOfClass("Highlight") :: Highlight
		rim.OutlineColor = INK
		plain()
		CameraRig.Hit(2); FX.ImpactFrame(GOLD); FX.Shake(3)
		FX.Sound("blastBig", 0.5, 1.9); FX.Sound("rock", 0.6, 1.6); FX.Sound("steel", 0.45, 1.7); FX.Sound("sub", 0.45, 1.7)
		local foot0 = V(BOSS.X, FLOOR, BOSS.Z + 10)
		for i = 1, 3 do hoop(foot0 + V(0, 0.2 + i * 0.12, 0), 2, 12 + i * 8, i == 2 and CREAM or GOLD, 0.4 + i * 0.06) end
		FX.Puffs(foot0 + V(0, 0.8, 0), 12, 17, 2.4, DUST, 0.55, 3); FX.Burst(foot0 + V(0, 3, 0), "spark", 15, CREAM, GOLD, 60, 1.7, 0.5)
		local star = shockStar(c, STAR, 16)
		for _, q in knives do q.draw(); q.trail() end
		local BOOM = hit + 0.6
		local N = 10
		local count = 0
		local eye5, look5 = V(side * 17, FLOOR + 13, BOSS.Z + 27), V(0, FLOOR + 9, BOSS.Z + 6)
		watch(c, function(_, t)
			local T = t - hit
			local pump = seg(t, hit + 0.06, BOOM - 0.05)
			local i = clamp(floor(pump * N) + 1, 1, N)
			local f = clamp(pump * N - (i - 1), 0, 1)
			local e = f < 0.5 and out(f / 0.5, 2) or 1 - smooth((f - 0.5) / 0.5)
			local burst = seg(t, BOOM, last)
			-- the roller is hammered flatter with every fist
			local jolt = pump > 0 and pump < 1 and e or 0
			local rest = rollerRest(BOSS, TILT - 0.42 * smooth(pump)) + V(0, -0.35 * jolt, 0)
			local whole = 1 - smooth(seg(t, BOOM, BOOM + 0.09))
			truck(whole > 0.03 and rest or nil, whole)
			lampAt.CFrame, lamp.Brightness = CFrame.new(foot0 + V(side * 9, 11, 11)), 1.1 * whole
			local seat = rest * V(0, 7.4, 3.6)
			local gone = seg(t, BOOM + 0.04, BOOM + 0.2)
			if T > 0.03 and gone < 1 then
				local lands = out(seg(T, 0.03, 0.12), 2)
				local right = i % 2 == 0
				local hi, lo = V(1.15, 1.9, -0.5), V(0.55, -2.35, -1.9)
				local r, l = hi:Lerp(lo, right and e or 0), hi:Lerp(lo, right and 0 or e)
				if pump >= 1 or i == N then r, l = hi:Lerp(lo, e), hi:Lerp(lo, e) end
				gd.Set(CFrame.new(seat + V(0, 4.1 + 9 * (1 - lands) + 3 * gone, -0.6)) * A(0, pi, 0), GUARD * (1.0 - 0.8 * gone), {
					rh = r, lh = V(-l.X, l.Y, l.Z), rf = V(1.05, -3.2, 0.1), lf = V(-1.05, -3.2, 0.1), lean = rad(-30 - 10 * jolt), nod = rad(-4), yell = 1, fist = 1.15, twist = (right and 0.3 or -0.3) * jolt,
				})
				if pump > 0 and i > count then
					count = i
					local blow = rest * V(right and -1.3 or 1.3, 7.6, 2.2)
					for n = 1, 2 do ghost(blow + V(rng:NextNumber(-2.4, 2.4), rng:NextNumber(3.5, 6), rng:NextNumber(-1.5, 2)), V(0, -1, 0.15), rng:NextNumber(3, 4.6), n == 1 and LILAC or ARMOR, 0.2, 5) end
					hoop(blow + V(0, 0.5, 0), 0.6, 5.5, i % 2 == 0 and CREAM or GOLD, 0.22); spark(blow + V(0, 0.8, 0.5), 1.8, WHITE)
					hoop(foot0 + V(0, 0.3, 0), 3, 13 + i, i % 2 == 0 and GOLD or BILE, 0.26)
					FX.Sound("punch", 0.85 + i * 0.05, 0.9); FX.Sound("steel", 0.6 + i * 0.05, 0.6); FX.Shake(1.2 + i * 0.1)
				end
			elseif gone >= 1 and c.once("fold") then
				gd.Away(); scatter(seat + V(0, 5, 0), 14, 24)
			end
			chunks(t < BOOM and T or nil)
			if t >= BOOM then
				if c.once("boom") then
					CameraRig.Hit(1.2); FX.Flash(CREAM, 0.4, 0.3); FX.Shake(3)
					FX.Sound("blastBig", 0.45, 2); FX.Sound("fireBlast", 0.6, 1.5); FX.Sound("sub", 0.4, 1.8)
					for n = 1, 5 do hoop(foot0 + V(0, 0.3 + n * 0.14, 0), 3, 13 + n * 9, n % 2 == 0 and CREAM or n == 3 and BILE or GOLD, 0.34 + n * 0.05) end
					FX.Puffs(foot0 + V(0, 2, 0), 14, 20, 3, GOLD, 0.5, 5); FX.Puffs(foot0 + V(0, 5, 0), 9, 12, 2.4, CREAM, 0.42, 6)
					FX.Burst(foot0 + V(0, 5, 0), "spark", 15, CREAM, GOLD, 70, 2, 0.5)
				end
				chunks(t - BOOM)
			end
			star(foot0 + V(0, 5.5, 2), t < BOOM and 12 or 19, t < BOOM and seg(T, 0, 0.26) or seg(t, BOOM, BOOM + 0.32))
			if burst > 0.1 and c.once("street") then clear(false) end
			-- he watches, arms folded, and goes back to being a ball
			local calm = smooth(seg(t, BOOM + 0.1, last))
			p.scale, p.point = lerp(S, small, calm), false
			p.squash = Vector3.one
			face(p, "Open", "Grin")
			p.cf = body(pos:Lerp(home, calm), 0, p.scale, 1.2 * sin(calm * pi), 0)
			plant(p, 0.5, 0, 0, 0)
			g.fold(p, 1 - calm, HOME_R, HOME_L, t)
			g.openR, g.openL = 0, 0
			if t < BOOM then
				local m = smooth(seg(T, 0, 0.6))
				cam(eye4b:Lerp(eye5, m), look4b:Lerp(look5, m), lerp(66, 60, m), side * lerp(-4, 3, m))
			else
				settle(seg(t, BOOM + 0.05, last - 0.03), eye5, look5, 60, side * 3)
			end
		end)
		truck(); star(); chunks(); gd.Away()
	end

	return scenes
end
