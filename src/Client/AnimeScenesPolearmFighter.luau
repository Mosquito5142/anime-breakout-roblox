--!strict
-- Curse Wardens. The Spectacles Polearm Fighter: ThreeSectionStaff, SoulCleavingBlade and RicochetBladeDance.
-- Razor-white brush strokes with a jet-black border, dull steel sparks, white vapour. SmoothPlastic only.
-- No curse and no glow: everything here is a weapon that is really swung.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local HALF = GameConfig.ARENA_WIDTH / 2
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.floor
local hex = Color3.fromHex
local WHITE, INK, SLASH, SPARK, VAPOR = Color3.new(1, 1, 1), hex("141418"), hex("E6E6EA"), hex("C8D0C0"), hex("F4F4F8")
local LACQUER, SHEEN, STEEL, SPINE, FULLER, WRAP = hex("1E1E24"), hex("4A4A58"), hex("E6E6EA"), hex("22242C"), hex("8D93A2"), hex("8E8472")
local HAIR, SKIN, CHARCOAL, CHARCOAL2, GOLD, BURN, BURN2, FRAME = hex("6B3A2A"), hex("F0CBA8"), hex("3B3F46"), hex("555B66"), hex("C9A44A"), hex("A8746A"), hex("7E4640"), hex("23262E")
local DUST, PLATE, SCARF, BUTTON = hex("D9DADF"), hex("CDD1DA"), hex("A62B38"), hex("9AA1AD")
local AWAY = CFrame.new(0, -120, 0)
local TAU = pi * 2
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body = kit.run, kit.keep, kit.body
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every = kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function cel(q: any): any
		q.Material = Enum.Material.SmoothPlastic
		return q
	end
	-- a group with one outline round all of it; fill = flat paint over the shading, 1 = none
	local function inked(c: any, name: string, ink: Color3?, paint: Color3?, fill: number?): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint or WHITE, fill or 1
		hl.OutlineColor, hl.OutlineTransparency = ink or WHITE, ink and 0 or 1
		hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- box, ball (stretches), tube (along X); spike is a kit mesh standing up along +Y
	local function solid(m: Instance, shape: string, color: Color3, tr: number?): any
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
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
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		cel(FX.Ring(where, r0, r1, color, t, "FX_Ring"))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number)
		local flat = CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
		for i, l in { { 1.25, INK }, { 1.02, SPARK }, { 0.78, WHITE } } do
			local q = cel(FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.26, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- little chips of steel that fly off and shrink
	local function scatter(m: Instance, count: number, size: number, pull: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local tones = { WHITE, SPARK, SPINE }
		local list: { any } = {}
		for i = 1, count do
			local at, v = born(i)
			list[i] = { p = solid(m, "box", tones[(i - 1) % 3 + 1]), at = at, v = v, s = size * rng:NextNumber(0.5, 1.3), life = rng:NextNumber(0.24, 0.42) }
		end
		return function(T: number?)
			for _, q in list do
				local small = T and T >= 0 and 1 - seg(T / q.life, 0.3, 1) or 0
				if small < 0.03 then q.p.CFrame = AWAY continue end
				local t = T :: number
				local at = q.at + q.v * t + V(0, -pull * t * t, 0)
				at = V(at.X, math.max(FLOOR + 0.1, at.Y), at.Z)
				local dir = q.v + V(0, -2 * pull * t, 0.001)
				q.p.Size, q.p.CFrame = V(0.4, 0.4, 2.6) * q.s * small, CFrame.lookAt(at, at + dir)
			end
		end
	end

	------------------------------------------------------------------ the brush
	-- One stroke along f(u), from u0 to u1, thin at both ends and fattest near its head: white over a wider black one.
	-- It lies flat across `up`; gone = 0..1 how far it has broken up into dashes
	type Path = (number) -> Vector3
	local function paints(c: any): any
		return { ink = inked(c, "SlashInk", INK, INK, 0), white = inked(c, "SlashWhite", INK, WHITE, 0.04) }
	end
	local function brush(w: any, n: number): (Path?, Vector3?, number?, number?, number?, number?) -> ()
		local rows: { any } = {}
		for i = 1, n do rows[i] = { a = solid(w.white, "box", WHITE), b = solid(w.ink, "box", INK), r = rng:NextNumber() } end
		local shown = false
		return function(f: Path?, up: Vector3?, wide: number?, u0: number?, u1: number?, gone: number?)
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
				local b = f(lerp(from, to, i / n))
				local len = (b - a).Magnitude
				local fat = wide * math.max(0.02, sin(pi * ((i - 0.5) / n) ^ 1.5)) ^ 0.8 * (1 - x * 0.75)
				if len < 0.003 or r.r < x or fat < 0.03 then
					r.a.CFrame, r.b.CFrame = AWAY, AWAY
				else
					local dir = (b - a) / len
					local side = dir:Cross(up)
					side = side.Magnitude > 0.01 and side.Unit or V(1, 0, 0)
					local cf = CFrame.fromMatrix((a + b) / 2, side, (-dir):Cross(side), -dir)
					r.a.Size, r.a.CFrame = V(fat, 0.16, len * 1.14), cf
					r.b.Size, r.b.CFrame = V(fat * 1.16 + 0.22, 0.08, len * 1.14 + 0.12), cf
				end
				a = b
			end
		end
	end
	local function circle(cf: CFrame, r: number): Path -- counter-clockwise seen from cf's top
		return function(u) return cf * V(cos(u * TAU) * r, 0, -sin(u * TAU) * r) end
	end
	-- a thin line of n straight pieces
	local function wire(m: Instance, n: number, color: Color3): (Path?, number?) -> ()
		local list = {}
		for i = 1, n do list[i] = solid(m, "tube", color) end
		return function(f: Path?, w: number?)
			if not f or not w then
				for _, q in list do q.CFrame = AWAY end
				return
			end
			local a = f(0)
			for i, q in list do
				local b = f(i / n)
				tube(q, a, b, w)
				q.Size += V(w * 0.6, 0, 0)
				a = b
			end
		end
	end

	------------------------------------------------------------------ props
	-- the ball she hits
	local function shot(c: any): (Vector3?, number?, number?) -> ()
		local m = inked(c, "StruckBall", INK)
		local ball, band, cap = solid(m, "ball", SLASH), solid(m, "tube", CHARCOAL2), solid(m, "ball", SPARK)
		return function(at: Vector3?, size: number?, turn: number?)
			if not at or not size or size < 0.05 then
				ball.CFrame, band.CFrame, cap.CFrame = AWAY, AWAY, AWAY
				return
			end
			local cf = CFrame.new(at) * A(turn or 0, 0, 0.4)
			ball.Size, ball.CFrame = Vector3.one * size, cf
			band.Size, band.CFrame = V(size * 0.2, size * 1.01, size * 1.01), cf
			cap.Size, cap.CFrame = V(size * 0.62, size * 0.62, size * 0.62), cf * CFrame.new(size * 0.22, 0, 0)
		end
	end
	-- thin round spectacles, measured off the ones on her model. Origin = the middle of her head
	local function onHead(az: number, el: number, r: number): Vector3
		local a, e = rad(az), rad(el)
		return V(sin(a) * cos(e), sin(e), -cos(a) * cos(e)) * r
	end
	local function spectacles(m: Instance): (CFrame?, number?) -> ()
		local rims, arms, bridge = {}, {}, wire(m, 2, FRAME)
		for i = 1, 2 do rims[i], arms[i] = wire(m, 20, FRAME), wire(m, 3, FRAME) end
		return function(cf: CFrame?, z: number?)
			for i = 1, 2 do
				if not cf or not z then
					rims[i](); arms[i]()
					continue
				end
				local s = i == 1 and 1 or -1
				local o = CFrame.new(onHead(s * 21, 2, 1.075) * z) * A(0, rad(-s * 21), 0)
				rims[i](function(u) return cf * o * (V(cos(u * TAU), sin(u * TAU), 0) * 0.3 * z) end, 0.034 * z)
				arms[i](function(u) return cf * (onHead(s * lerp(37, 88, u), lerp(4, 6, u), 1.08) * z) end, 0.026 * z)
			end
			if cf and z then
				bridge(function(u) return cf * (onHead(lerp(-5.5, 5.5, u), 5 + 2 * sin(u * pi), 1.09) * z) end, 0.03 * z)
			else
				bridge()
			end
		end
	end
	-- a ring of white-edged steel round something: draw(at, tilt, r, spin, size)
	local function bladeRing(c: any, n: number): (Vector3?, CFrame?, number?, number?, number?) -> ()
		local m = inked(c, "BladeRing", INK)
		local list = {}
		for i = 1, n do
			list[i] = {
				{ p = solid(m, "box", STEEL), s = V(0.8, 0.14, 2.2), o = CFrame.new() },
				{ p = solid(m, "box", WHITE), s = V(0.24, 0.17, 2.3), o = CFrame.new(0.42, 0, -0.05) },
				{ p = solid(m, "box", SPINE), s = V(0.2, 0.22, 1.9), o = CFrame.new(-0.36, 0, 0.12) },
				{ p = solid(m, "spike", STEEL), s = V(0.96, 1.5, 0.16), o = CFrame.new(0.05, 0, -1.7) * A(-pi / 2, 0, 0) * A(0, pi / 2, 0) * A(0, -pi / 2, 0) },
			}
		end
		return function(at: Vector3?, tilt: CFrame?, r: number?, spin: number?, size: number?)
			for i, q in list do
				if not at or not tilt or not r or not spin or not size or size < 0.04 then
					for _, b in q do b.p.CFrame = AWAY end
					continue
				end
				local cf = CFrame.new(at) * tilt * A(0, spin + i / n * TAU, 0) * CFrame.new(r, 0, 0) * A(0, 0.3, 0)
				for _, b in q do b.p.Size, b.p.CFrame = b.s * size, cf * CFrame.new(b.o.Position * size) * b.o.Rotation end
			end
		end
	end
	-- white vapour boiling up round her; it stays off her face
	local function vapour(c: any, n: number): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "Vapour", hex("7C8190"), VAPOR, 0.1)
		local list = {}
		for i = 1, n do list[i] = { p = solid(m, "ball", VAPOR), a = i * 2.4, r = rng:NextNumber(), off = (i * 0.618) % 1, s = rng:NextNumber(0.6, 1.15), v = rng:NextNumber(1.3, 2) } end
		local root = keep(c, solid(FX.Folder, "box", VAPOR, 1))
		root.Name, root.Size = "VapourRoot", V(3, 0.2, 3)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(VAPOR)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.Rate, e.LightEmission, e.LightInfluence = NumberRange.new(0.4, 0.7), NumberRange.new(9, 16), 34, 0, 0.2
		e.SpreadAngle, e.Rotation, e.Enabled, e.Parent = Vector2.new(16, 16), NumberRange.new(0, 360), false, root
		return function(at: Vector3?, z: number?, t: number?, power: number?)
			local on = at and z and t and power and power > 0.02
			e.Enabled = on and (power :: number) > 0.4 or false
			if not on then
				for _, q in list do q.p.CFrame = AWAY end
				return
			end
			local mid, s, now = at :: Vector3, z :: number, t :: number
			root.CFrame = CFrame.new(mid.X, mid.Y - 1.4 * s, mid.Z)
			local see = lensFrom(mid) * V(1, 0, 1)
			see = see.Magnitude > 0.05 and see.Unit or V(0, 0, 1)
			for _, q in list do
				local k = (now * q.v + q.off) % 1
				local dir = V(cos(q.a + now * 1.3), 0, sin(q.a + now * 1.3))
				local front = clamp((dir:Dot(see) - 0.15) / 0.4, 0, 1)
				local d = s * 0.74 * q.s * sin(pi * k ^ 0.6) * (power :: number) * (1 - front)
				if d < 0.05 then q.p.CFrame = AWAY continue end
				q.p.Size = V(d, d * (1.2 + 0.7 * k), d)
				q.p.CFrame = CFrame.new(mid + dir * (1.12 + 0.35 * q.r - 0.25 * k) * s + V(0, (-1.4 + 3.7 * k) * s, 0)) * A(0.25 * dir.Z, 0, -0.25 * dir.X)
			end
		end
	end

	------------------------------------------------------------------ the street
	local function parkedBlocks(): { BasePart }
		local list = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then table.insert(list, b) end
		end
		return list
	end
	-- what is parked on the stage steps out of the picture; show(test) brings back those the test lets through
	local function clearing(c: any): (((Vector3) -> boolean)?) -> ()
		local parked: { any } = {}
		for _, b in parkedBlocks() do
			table.insert(parked, { d = b, at = b.Position })
			for _, d in b:GetDescendants() do
				if d:IsA("BasePart") then table.insert(parked, { d = d, at = b.Position }) end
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
	-- the two places the server aims at, worked out the way it does it
	local function thickest(from: number): Vector3? -- only what stands further up the street than `from`
		local list, best, at = {}, 0, nil :: Vector3?
		for _, b in parkedBlocks() do
			if b.Position.Z < from - 1.5 then table.insert(list, b) end
		end
		for _, a in list do
			local n, sum = 0, Vector3.zero
			for _, b in list do
				if flatFar(a.Position, b.Position) <= 10 then n += 1; sum += b.Position end
			end
			if n > best then best, at = n, V(sum.X / n, FLOOR, sum.Z / n) end
		end
		return at
	end
	local function fullestRow(): number?
		local rows: { [number]: { n: number, z: number } } = {}
		local best: { n: number, z: number }? = nil
		for _, b in parkedBlocks() do
			local k = floor((b.Position.Z - GameConfig.ARENA_ORIGIN.Z) / 3.5 + 0.5)
			local g = rows[k] or { n = 0, z = 0 }
			rows[k] = g
			g.n += 1; g.z += b.Position.Z
			if not best or g.n > best.n then best = g end
		end
		return best and best.z / best.n or nil
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- a light at her back, so dark hair and a dark uniform keep an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK, 1))
		q.Name, q.Size = "PolearmRim", V(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("E4ECFF"), 20, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), power end
	end

	------------------------------------------------------------------ the fighter
	local function aim(dir: Vector3, roll: number?): CFrame
		return CFrame.lookAt(Vector3.zero, dir, V(0, 1, 0.01)) * A(0, 0, roll or 0)
	end
	local ON_SHOULDER = aim(V(0.14, 0.6, 0.79))
	local AT_SHOULDER, ON_HIP = V(1.24, -0.12, -0.74), CFrame.new(-1.12, -0.46, -0.12) * A(rad(-30), rad(-70), 0)
	-- feet apart, k = how low
	local function brace(p: any, k: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf = up * CFrame.new(0.42 + 0.34 * k, 0.32 * k - 1.45, 0.45 * k) * A(-0.25 * k, 0, 0)
		p.lf = up * CFrame.new(-0.42 - 0.34 * k, 0.32 * k - 1.45, -0.5 * k)
	end

	-- what the ball rig does not have on its own: a staff that folds, the wide blade, and what is under the spectacles.
	-- Rotations are in body space; both weapons sit in her right hand unless bladeLeft
	local ROD, GAP = 1.14, 0.2
	local function gear(c: any): any
		local rig = c.rig
		local self = {
			staff = 1, staffRot = ON_SHOULDER, bend1 = 0, bend2 = 0, grip = 0.2, -- grip = how far up the first rod she holds it
			blade = 0, bladeRot = CFrame.new(), bladeLeft = false,
			stiff = 34, -- how fast a weapon follows; huge = at once
			bare = false, awake = false, -- bare = spectacles off, awake = short hair and the burns too
			staffParts = {} :: { any }, tip = AWAY.Position, joint = AWAY.Position, edge = AWAY,
		}
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local rods: { any }, links: { any } = {}, {}
		for i = 1, 3 do rods[i] = { part("tube", LACQUER), part("box", SHEEN), part("tube", SPARK), part("tube", SPARK) } end
		for i = 1, 6 do links[i] = part("tube", i % 3 == 2 and WHITE or SPARK) end
		local all = table.clone(links)
		for _, q in rods do table.move(q, 1, #q, #all + 1, all) end
		self.staffParts = all
		-- the blade: along -Z from the guard, edge down, square at the end
		local bits: { any } = {}
		local function bit(shape: string, color: Color3, size: Vector3, cf: CFrame)
			table.insert(bits, { p = part(shape, color), s = size, o = cf })
		end
		bit("box", PLATE, V(0.09, 0.6, 2.75), CFrame.new(0, -0.02, -1.55))
		bit("box", WHITE, V(0.06, 0.13, 2.8), CFrame.new(0, -0.36, -1.56))
		bit("box", WHITE, V(0.07, 0.7, 0.07), CFrame.new(0, -0.05, -2.95))
		bit("box", SPINE, V(0.14, 0.13, 2.7), CFrame.new(0, 0.33, -1.5))
		bit("box", FULLER, V(0.105, 0.07, 2.2), CFrame.new(0, 0.12, -1.4))
		bit("box", SPINE, V(0.12, 0.46, 0.3), CFrame.new(0, 0, -0.1))
		bit("box", GOLD, V(0.24, 0.78, 0.1), CFrame.new(0, 0, 0.08))
		bit("tube", SPINE, V(1.16, 0.17, 0.17), CFrame.new(0, 0, 0.68) * A(0, pi / 2, 0))
		for i = 1, 5 do
			for s = -1, 1, 2 do bit("box", WRAP, V(0.185, 0.25, 0.05), CFrame.new(0, 0, 0.12 + i * 0.2) * A(s * 0.7, 0, 0)) end
		end
		bit("tube", SPARK, V(0.1, 0.24, 0.24), CFrame.new(0, 0, 1.28) * A(0, pi / 2, 0))

		-- the awakened body: the model wears its spectacles for good, so this one is built without
		local bare: any, awake = nil, false
		local group = keep(c, Instance.new("Model"))
		group.Name, group.Parent = "Collar", rig.model
		local function on(shape: string, color: Color3, size: Vector3, cf: CFrame)
			table.insert(bare.list, { p = part(shape, color), s = size, o = cf })
		end
		local function undress()
			bare = { list = {}, collar = wire(group, 26, SCARF) }
			local n = V(0, -1, 0.277).Unit -- the collar runs lower in front than at the back
			on("ball", SKIN, V(2, 2, 2), CFrame.new())
			on("ball", CHARCOAL, Vector3.one * 1.915, CFrame.new(n * 0.12))
			for s = -1, 1, 2 do on("ball", SKIN, V(0.2, 0.32, 0.24), CFrame.new(s * 1, -0.04, 0.03)) end
			for _, e in { -49, -57 } do on("ball", BUTTON, Vector3.one * 0.085, CFrame.new(onHead(4, e, 1.075))) end
			bare.collarPath = CFrame.lookAt(n * 0.425, n * 2, V(0, 0, -1)) * A(pi / 2, 0, 0)
		end
		local function wake()
			local function patch(color: Color3, az: number, el: number, w: number, h: number, thick: number, roll: number)
				local at = onHead(az, el, 1)
				on("ball", color, V(w, h, thick), CFrame.lookAt(at, at * 2) * A(0, 0, roll))
			end
			-- burns: right cheek down to the jaw, left temple, brow. Ragged pale edge, darker middle
			for _, q in { { 44, -16, 0.52, 0.2, 0.5 }, { 52, -24, 0.4, 0.24, -0.3 }, { 36, -25, 0.36, 0.13, 0.15 }, { 58, -10, 0.24, 0.3, 0.4 }, { -48, -20, 0.38, 0.15, -0.5 }, { -56, -13, 0.2, 0.26, -0.3 }, { -40, -27, 0.26, 0.09, -0.1 }, { -12, 25, 0.34, 0.1, 0.6 } } do
				patch(BURN, q[1], q[2], q[3], q[4], 0.05, q[5])
				patch(BURN2, q[1] + 1.5, q[2] - 0.5, q[3] * 0.55, q[4] * 0.45, 0.075, q[5])
			end
			-- heavy lids and brows drawn down to the middle
			for i = -1, 1, 2 do
				local at = onHead(i * 21, 16.5, 1.045)
				local cf = CFrame.lookAt(at, at * 2) * A(0, 0, i * 0.27)
				on("ball", SKIN, V(0.62, 0.23, 0.12), cf * CFrame.new(0, 0.05, 0))
				on("box", INK, V(0.5, 0.055, 0.05), cf * CFrame.new(0, -0.055, -0.055))
				on("box", HAIR, V(0.46, 0.085, 0.06), cf * CFrame.new(i * -0.02, 0.12, -0.05))
			end
			rig.straight = "HauntedSwordsman_"
			rig:_add("HairL", "HauntedSwordsman_Hair") -- a key her own form leaves free
			rig.straight = "PolearmFighter_"
			rig:_dye("HairL", HAIR)
		end

		for _, a in c.crew do -- she paints her own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local sRot, bRot, last = self.staffRot, self.bladeRot, os.clock()
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			if self.bare and not bare then undress() end
			if self.awake and not awake then awake = true; wake() end
			OrbHero.Render(r, shown)
			r:_show("Stow", false)
			local p = r.drawn or c.pose
			local z, now = p.scale, os.clock()
			local ease = 1 - math.exp(-clamp(now - last, 1 / 480, 1 / 20) * self.stiff)
			last = now
			if bare then
				r:_show("Body", false); r:_show("Hair", not awake)
				for _, q in bare.list do
					q.p.Size, q.p.CFrame = q.s * p.squash * z, p.cf * CFrame.new(q.o.Position * p.squash * z) * q.o.Rotation
				end
				bare.collar(function(u: number): Vector3
					return p.cf * ((bare.collarPath * (V(cos(u * TAU), 0, sin(u * TAU)) * 0.91)) * p.squash * z)
				end, 0.085 * z)
			end
			sRot, bRot = sRot:Lerp(self.staffRot, ease), bRot:Lerp(self.bladeRot, ease)

			-- the staff
			local at = CFrame.new(r:HandWorld().Position) * p.cf.Rotation * sRot
			local s = self.staff * z
			local cf = at * CFrame.new(0, 0, ROD * self.grip * s)
			for i, q in rods do
				if s < 0.05 then
					for _, x in q do x.CFrame = AWAY end
					continue
				end
				local a, b = cf.Position, cf * V(0, 0, -ROD * s)
				tube(q[1], a, b, 0.17 * s)
				q[2].Size, q[2].CFrame = V(0.05, 0.03, ROD * 0.8) * s, cf * CFrame.new(0.02 * s, 0.078 * s, -ROD * 0.5 * s)
				tube(q[3], cf * V(0, 0, 0.02 * s), cf * V(0, 0, -0.13 * s), 0.215 * s)
				tube(q[4], cf * V(0, 0, -(ROD - 0.13) * s), cf * V(0, 0, -(ROD + 0.02) * s), 0.215 * s)
				if i == 3 then self.tip = b break end
				local bend = i == 1 and self.bend1 or self.bend2
				local mid = cf * CFrame.new(0, 0, -ROD * s) * A(bend / 2, 0, 0) -- the chain takes half of the fold
				for j = 1, 3 do
					local o = mid * CFrame.new(0, 0, -GAP * (j - 0.5) / 3 * s)
					local w = links[(i - 1) * 3 + j]
					w.Size, w.CFrame = V(0.035, 0.12, 0.12) * s, o * A(0, 0, j * pi / 2)
				end
				if i == 2 then self.joint = mid.Position end
				cf = mid * CFrame.new(0, 0, -GAP * s) * A(bend / 2, 0, 0)
			end
			if s < 0.05 then
				for _, q in links do q.CFrame = AWAY end
			end

			-- the wide blade
			local bz = self.blade * z
			local held = CFrame.new(r:HandWorld(self.bladeLeft).Position) * p.cf.Rotation * bRot * CFrame.new(0, 0, -0.34 * bz)
			self.edge = held
			for _, q in bits do
				if bz < 0.05 then q.p.CFrame = AWAY continue end
				q.p.Size, q.p.CFrame = q.s * bz, held * CFrame.new(q.o.Position * bz) * q.o.Rotation
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			local h = rig.parts.HairL
			if h then
				h.part:Destroy()
				rig.parts.HairL, rig.visible.HairL = nil, nil
			end
			for _, k in { "Stow", "Body", "Hair" } do rig:_show(k, true) end
		end })
		return self
	end
	-- staff over the right shoulder, left hand on the hip
	local function atEase(p: any, g: any, k: number, rh: CFrame, lh: CFrame)
		p.rh, p.lh = rh:Lerp(CFrame.new(AT_SHOULDER), k), lh:Lerp(ON_HIP, k)
		g.staffRot, g.bend1, g.bend2 = ON_SHOULDER, 0.1 * sin(k * pi), -0.16 * sin(k * pi)
	end

	------------------------------------------------------------------ Q: a home run
	-- The swing in numbers, seen from above for a batter with the ball on her right: degrees, 0 = down the street, minus = her right.
	-- t, yaw = body, hh/hy/hr = where the hands are round the body, head/el = where the staff points, b1/b2 = fold of the chains
	-- (plus = the outer rods trail), low = knees, step = towards the target, lean, kick = front foot off the ground
	type Beat = { number }
	local function between(a: Beat, b: Beat, k: number): Beat
		local o = {}
		for i, x in a do o[i] = lerp(x, b[i], k) end
		return o
	end
	function scenes.ThreeSectionStaff(c)
		local p, S = begin(c)
		local home, hit = c.pos, c.data.HitAt
		local side = home.X > 0 and -1 or 1 -- the ball hangs on the open side of the street; right of the middle she bats left-handed
		local pos = V(clamp(home.X, -HALF + 8, HALF - 8), FLOOR, home.Z)
		c.pos = pos
		local target = V(BOSS.X, FLOOR + 6.5, BOSS.Z + 7) -- his chest: where every home run ends
		local cluster = thickest(c.data.BallPosition.Z)
		local goal = cluster or V(BOSS.X, FLOOR, BOSS.Z)
		local way = (goal - pos) * V(1, 0, 1)
		local F = CFrame.new(pos) * A(0, clamp(math.atan2(-way.X, -way.Z), -1.15, 1.15), 0)
		local mid = OrbHero.STAND * S
		local show = clearing(c)
		local g, light = gear(c), backlight(c)
		local rim = inked(c, "SlashInk", WHITE) -- black lacquer against the night: a white line round the staff
		for _, q in g.staffParts do q.Parent = rim end
		local w, ball = paints(c), shot(c)
		local whirl = { brush(w, 20), brush(w, 14) }
		local arc, wide = brush(w, 40), brush(w, 34)
		local waves = {}
		for i = 1, 3 do waves[i] = brush(w, 14) end
		local rings, seams = {}, {}
		local wrap = inked(c, "Chips", INK)
		for i = 1, 2 do rings[i], seams[i] = wire(wrap, 22, WHITE), wire(wrap, 18, INK) end
		FX.Mood(SPARK, -0.12, 0.25, -0.2)

		local CON = hit - 0.1 -- steel meets ball; then everything stands still until the server lets the ball go
		local LOAD, GO, END = CON - 0.48, CON - 0.23, CON + 0.15
		local HIGH = 3.2 -- of the strike zone
		local level = (HIGH - (mid - 0.3 * S)) / S -- of the hands at contact, seen from her middle
		local keys: { Beat } = {
			--  t,        yaw,  hh,   hy,    hr,   head,  el,  b1,    b2,    low,  step, lean, kick
			{ 0,          -30,  -70,  -0.2,  1.3,  -95,   -8,  0.9,   1.4,   0,    0,    0,    0 },
			{ 0.34,       -74,  -116, 0.5,   1.34, -212,  66,  0.5,   0.75,  0.75, 0,    -4,   0 },
			{ LOAD,       -78,  -120, 0.55,  1.34, -222,  60,  0.65,  0.9,   0.85, 0.12, -5,   0 },
			{ GO,         -82,  -126, 0.45,  1.34, -226,  42,  0.9,   1.2,   0.8,  -0.35, -4,  1 },
			{ CON,        -20,  -60,  level, 1.35, -90,   0,   0,     0,     1,    -0.95, -6,  0 },
			{ END,        78,   112,  0.6,   1.3,  154,   28,  -0.35, -0.5,  0.6,  -1.1, 3,    0 },
			{ END + 0.14, 56,   102,  0.7,   1.28, 168,   38,  -0.6,  -0.85, 0.45, -1.1, 4,    0 },
		}
		local curve = { 3, 1, 1.4, -2, 2, 2 } -- plus = quick start, minus = quick end
		local function beat(t: number): Beat
			for i = 1, #keys - 1 do
				local a, b = keys[i], keys[i + 1]
				if t < b[1] or i == #keys - 1 then
					local k, e = seg(t, a[1], b[1]), curve[i]
					return between(a, b, e < 0 and inn(k, -e) or out(k, e))
				end
			end
			return keys[1]
		end
		local function flat(deg: number): Vector3
			return V(-sin(rad(deg)) * side, 0, -cos(rad(deg)))
		end
		-- a beat as frames in F's space: body, hands, staff (out along -Z, folding towards +Y)
		local function frames(q: Beat): (CFrame, Vector3, CFrame)
			local bodyCf = CFrame.new(0, mid - 0.3 * S * q[10], q[11] * S) * A(0, rad(q[2]) * side, 0) * A(rad(q[12]), 0, 0)
			local hands = bodyCf.Position + (flat(q[3]) * q[5] + V(0, q[4], 0)) * S
			local dir = flat(q[6]) * cos(rad(q[7])) + V(0, sin(rad(q[7])), 0)
			local trail = flat(q[6] - 90)
			return bodyCf, hands, CFrame.fromMatrix(Vector3.zero, trail:Cross(-dir), trail, -dir)
		end
		local GRIP = 0.3
		-- the end of the last rod, or a point `short` of it: what the strokes are painted along
		local function tipAt(t: number, short: number?): Vector3
			local q = beat(t)
			local _, hands, rot = frames(q)
			local cf = CFrame.new(hands) * rot * CFrame.new(0, 0, -(ROD * (1 - GRIP) + GAP / 2) * S) * A(q[8], 0, 0)
			cf *= CFrame.new(0, 0, -(ROD + GAP) * S) * A(q[9], 0, 0)
			return cf * V(0, 0, -(ROD + GAP / 2 - (short or 0)) * S)
		end
		-- everything on her at one moment; tremble = the shiver of the hit-stop
		local function swing(t: number, tremble: number?)
			local q = beat(t)
			local bodyCf, hands, rot = frames(q)
			local shake = (tremble or 0) * sin(os.clock() * 150)
			p.cf = F * CFrame.new(shake * 0.12, 0, 0) * bodyCf
			brace(p, q[10], rad(q[12]))
			p.rf, p.lf = p.rf * A(0, -0.5 * side, 0), p.lf * A(0, -0.5 * side, 0)
			-- in the stance the feet stand one behind the other along the street, the front one lifts for the stride
			local lift = CFrame.new(-0.12 * side * q[13], 0.5 * q[13], -0.12 * q[13])
			if side > 0 then p.lf = lift * p.lf else p.rf = lift * p.rf end
			local inBody = bodyCf.Rotation:Inverse()
			local held = inBody * rot
			local at = bodyCf:PointToObjectSpace(hands) / S
			p.rh = CFrame.new(at) * held
			p.lh = CFrame.new(at + held * V(0, 0, 0.34)) * held -- both fists on the first rod
			g.stiff, g.grip, g.staffRot = 1e6, GRIP, held
			g.bend1, g.bend2 = q[8] + shake * 0.05, q[9] - shake * 0.08
		end

		-- the ball waits where the last rod comes through
		local BIG = 2
		local _, conHands = frames(beat(CON))
		local AT = F * V(conHands.X + 2.65 * S * side, HIGH, conHands.Z - BIG / 2 - 0.1)
		local first = cluster and cluster + V(0, 1.6, 0) or target
		local fly = first - AT
		local far = fly.Magnitude
		local L = CFrame.lookAt(AT, AT + fly) -- down the flight
		local function wrapped(at: Vector3?, size: number, turn: number, power: number)
			ball(at, size, turn)
			for i = 1, 2 do
				if not at then rings[i](); seams[i]() continue end
				local cf = CFrame.new(at) * A(turn, 0, 0.4)
				seams[i](function(u) -- a line wound round it from pole to pole
					local e, a = lerp(-1.35, 1.35, u), u * 7 + i * pi
					return cf * (V(sin(e), cos(e) * cos(a), cos(e) * sin(a)) * size * 0.51)
				end, 0.07 * size)
				local r = size * (0.78 + 0.2 * i) * (1 + 0.06 * sin(turn * 2 + i))
				rings[i](power > 0.02 and circle(CFrame.new(at) * A(0, turn * 0.35 * (i == 1 and 1 or -1), 0) * A(i == 1 and 0.5 or -0.95, 0, 0), r) or nil, 0.075 * power)
			end
		end

		-- 1. into the box: the staff whips round behind her back shoulder
		local function spot(x: number, y: number, z: number): Vector3
			return F * V(x * side, y, z)
		end
		local eye1, look1 = spot(7.5, 3, -15), spot(3.3, 4.1, 0)
		run(c, LOAD, function(k, dt, t)
			face(p, "Open", "Smirk")
			swing(t)
			light(spot(-3, 7, 4), 1.2)
			wrapped(AT + V(0, 0.12 * sin(t * 7), 0), BIG * out(seg(t, 0, 0.16), 2), t * 9, 1)
			local dry = seg(t, 0.36, LOAD)
			local from = math.max(0, t - 0.3)
			whirl[1](t > 0.04 and function(u) return F * tipAt(lerp(from, t, u)) end or nil, V(0, 1, 0), 0.9 * (1 - dry), 0, 1, dry)
			whirl[2](t > 0.04 and function(u) return F * tipAt(lerp(from, t, u), 1.3) end or nil, V(0, 1, 0), 0.45 * (1 - dry), 0, 1, dry)
			if c.once("in") then FX.Sound("swing", 1.1, 1); FX.Sound("steel", 1.7, 0.5); FX.Sound("wind", 1.6, 0.4) end
			if t > 0.3 and c.once("plant") then
				FX.Sound("land", 1.1, 0.8); FX.Sound("steel", 1.3, 0.8); FX.Shake(0.5)
				FX.Puffs(pos + V(0, 0.4, 0), 5, 3.5, 0.7, DUST, 0.35, 0.7)
			end
			cam(eye1 + F:VectorToWorldSpace(V(-1 * side, 0, 1.4)) * smooth(k), look1, lerp(50, 45, k), side * lerp(5, 1, k))
		end)

		-- 2. the front foot lifts, the hips go, and the staff comes round level
		local eye2, look2 = spot(3.2, 8.2, -15), spot(3, 2.7, -1)
		local flatUp, backUp = F:VectorToWorldSpace(V(0, 0.55, -0.83)), F:VectorToWorldSpace(V(0, 0.75, 0.66)) -- strokes lean towards the lens
		local function sweep(t: number, short: number?): Path -- where the steel has been since it left her shoulder
			return function(u) return F * tipAt(lerp(GO + 0.05, t, u), short) end
		end
		-- the big one lies outside the staff: from far behind her across the whole picture, down onto the ball ...
		local function great(u: number): Vector3
			return F * (V(0, HIGH + 3.4 * (1 - u) ^ 1.3, -0.95 * S) + flat(lerp(-292, -94, u)) * lerp(5.8, 4, u) * S)
		end
		-- ... and on round her once it has gone
		local function past(u: number): Vector3
			return F * (V(0, HIGH + 2.2 * u, -0.95 * S) + flat(lerp(-94, 120, u)) * lerp(4, 4.6, u) * S)
		end
		run(c, CON, function(k, _, t)
			local go = seg(t, GO, CON)
			face(p, "Open", go > 0 and "Open" or "Smirk")
			swing(t)
			whirl[1](); whirl[2]()
			light(spot(-3, 7, 4), 1.2)
			wrapped(AT + V(0, 0.12 * sin(t * 7) * (1 - k), 0), BIG, t * 9, 1)
			arc(go > 0.25 and sweep(t) or nil, flatUp, 1.5, math.max(0, go - 0.8), 1)
			if c.once("load") then FX.Sound("charge", 1.5, 0.6) end
			if t > GO + 0.06 and c.once("go") then FX.Sound("swing", 0.65, 1.7); FX.Sound("slash", 0.85, 1.1); FX.SpeedLines(hit - t, WHITE) end
			cam(eye2 + F:VectorToWorldSpace(V(0, -0.8, 2)) * smooth(k), look2, lerp(56, 50, k), side * lerp(4, -4, k))
		end)

		-- 3. contact: the picture stands still
		FX.ImpactFrame(SPARK); FX.Shake(1.8)
		FX.Sound("punch", 0.75, 1.6); FX.Sound("steel", 0.8, 1.4); FX.Sound("thump", 1.3, 1)
		local touch = AT - L.LookVector * BIG * 0.5
		spark(touch + V(0, 0.3, 0), 4)
		local cone = A(pi / 2, 0, 0) -- lays a ring square across the flight
		hoop(L * CFrame.new(0, 0, -0.6) * cone, 1, 6, INK, 0.3); hoop(L * CFrame.new(0, 0, -0.7) * cone, 1, 5, WHITE, 0.26)
		hoop(L * CFrame.new(0, 0, -2.6) * cone, 1, 8.5, WHITE, 0.34)
		local chips = scatter(inked(c, "Chips", INK), 24, 0.36, 20, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return touch, L:VectorToWorldSpace(V(cos(a) * 15, sin(a) * 11 + 5, rng:NextNumber(-30, -8)))
		end)
		run(c, hit, function(k, _, t)
			swing(CON, 1 - k)
			local since = t - CON
			wrapped(AT + L.RightVector * sin(t * 170) * 0.14 * (1 - k), BIG * (1 + 0.14 * (1 - k)), CON * 9, 0)
			arc(sweep(CON), flatUp, 1.5, 0.2, 1)
			wide(great, flatUp, 2.6, 0, out(seg(k, 0, 0.5), 2) * 0.94 + 0.06)
			chips(since * 0.35)
			cam(eye2 + F:VectorToWorldSpace(V(0, -0.8, 2)), look2, 50, side * -4)
		end)

		-- 4. gone: over the far shoulder with the staff, and she watches it fly
		FX.Sound("blast", 1, 1.2); FX.Sound("swing", 0.5, 1.2); FX.Shake(2.2)
		show(function(at) return flatFar(at, pos) > 9 and flatFar(at, AT) > 5 end)
		FX.Puffs(V(AT.X, FLOOR + 0.4, AT.Z), 6, 5, 1, DUST, 0.4, 1)
		-- through the thickest of the blocks and on into the boss: the legs of the flight, and when each one ends
		local legs: { any } = { { from = AT, cf = L, far = far, t0 = 0, t1 = cluster and 0.2 or 0.32 } }
		if cluster then
			legs[2] = { from = first, cf = CFrame.lookAt(first, target), far = (target - first).Magnitude, t0 = 0.2, t1 = 0.36 }
		end
		local HOME = legs[#legs].t1
		local function orbAt(T: number): Vector3
			for i, q in legs do
				if T < q.t1 or i == #legs then
					local k = seg(T, q.t0, q.t1)
					return q.cf * V(0, 0, -q.far * (i == 1 and inn(k, 1.25) or k))
				end
			end
			return target
		end
		for _, q in legs do
			q.lines = {}
			for i = 1, 4 do q.lines[i] = brush(w, 8) end
		end
		local slam = { brush(w, 18), brush(w, 18) }
		local splinters = scatter(inked(c, "Chips", INK), 22, 0.6, 22, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return target, V(cos(a) * 24, sin(a) * 14 + 8, rng:NextNumber(4, 20))
		end)
		local eye3, look3 = spot(6.2, 6.6, 14.5), F * V(3 * side, 2.4, -far * 0.42)
		-- the lens runs after it, up the middle of the street
		local chase, there = V(lerp(pos.X, BOSS.X, 0.6) + 5 * side, FLOOR + 15, math.min(AT.Z - 6, 4)), V(BOSS.X, FLOOR + 5, BOSS.Z + 6)
		watch(c, function(k, t)
			local T = t - hit
			face(p, "Open", "Smirk")
			swing(CON + T)
			light(p.cf.Position + V(0, 4, 4), 1.2 * (1 - 0.7 * k))
			local gone = T >= HOME
			wrapped(not gone and orbAt(T) or nil, BIG * (1.15 + 0.9 * seg(T, 0, HOME)), CON * 9 - T * 40, 0) -- bigger as it gets away, so it stays the same to the eye
			local dry = seg(T, 0.05, 0.19)
			arc(sweep(math.min(CON + T, END)), backUp, 1.1 * (1 - 0.5 * dry), 0.35 + 0.3 * dry, 1, dry)
			wide(past, backUp, 1.9 * (1 - 0.6 * dry), 0, out(seg(T, 0, 0.09), 2), dry)
			for _, leg in legs do
				local run2 = seg(T, leg.t0, leg.t1)
				local late = seg(T, leg.t1, leg.t1 + 0.16)
				for i, q in leg.lines do -- speed lines behind the ball
					local a = i * pi / 2 + 0.6
					local head = run2 * leg.far - 1.5 -- they run outside the ball and end behind it, so it stays in the clear
					local tail = math.max(0, head - 24 - i * 2) + late * 16
					q(run2 > 0 and head - tail > 1 and late < 1 and function(u: number): Vector3
						return leg.cf * V(cos(a) * 2.5, sin(a) * 1.9, -lerp(tail, head, u))
					end or nil, leg.cf:VectorToWorldSpace(V(cos(a), sin(a), 0)), 0.8, 0, 1, late)
				end
				for i = 1, 3 do
					if run2 > 0.25 * i and c.once(leg.t0 .. "cone" .. i) then hoop(leg.cf * CFrame.new(0, 0, -leg.far * 0.25 * i) * cone, 1, 6.5 + i, i == 2 and SPARK or WHITE, 0.32) end
				end
			end
			for i, q in waves do -- the cone it drags along: three open rings, wider the further back
				local x = seg(T, 0.02 + (i - 1) * 0.05, 0.3 + (i - 1) * 0.03)
				local d, r = far * (0.12 + 0.24 * (i - 1)) + 5 * x, lerp(2, 6.4 - 0.6 * i, out(x, 2))
				q(x > 0 and x < 1 and function(u: number): Vector3
					return L * CFrame.new(0, 0, -d) * cone * V(cos(u * TAU + i) * r, 0, sin(u * TAU + i) * r)
				end or nil, L.LookVector, 0.4 * (1 - x), 0, 1, seg(x, 0.35, 0.9))
			end
			if cluster and T >= legs[1].t1 and c.once("through") then
				FX.Sound("punch", 1.1, 1); FX.Shake(1.2); spark(first + V(0, 1, 0), 4)
				hoop(V(first.X, FLOOR + 0.3, first.Z), 1, 9, WHITE, 0.3); hoop(V(first.X, FLOOR + 0.2, first.Z), 1, 11, INK, 0.34)
				FX.Puffs(V(first.X, FLOOR + 0.5, first.Z), 6, 6, 1.2, DUST, 0.4, 1.2)
			end
			if gone and c.once("land") then -- square on the boss
				local front = CFrame.new(target) * cone
				CameraRig.Hit(1.2); FX.ImpactFrame(SPARK); FX.Shake(2.4)
				FX.Sound("boom", 0.9, 1.4); FX.Sound("steel", 0.7, 1.2); FX.Sound("blastBig", 1.1, 0.9)
				spark(target + V(0, 0, 1), 8)
				hoop(front, 1, 15, INK, 0.38); hoop(front * CFrame.new(0, 0.3, 0), 1, 13, WHITE, 0.34); hoop(front * CFrame.new(0, 0.6, 0), 1, 8, SPARK, 0.28)
				hoop(V(target.X, FLOOR + 0.3, target.Z), 2, 17, WHITE, 0.4)
				FX.Puffs(V(target.X, FLOOR + 0.6, target.Z), 9, 10, 1.6, DUST, 0.45, 2)
			end
			splinters(gone and T - HOME or nil)
			for i, q in slam do -- two strokes crossed over him
				local fade = seg(T, HOME + 0.08, HOME + 0.24)
				local cf = CFrame.new(target + V(0, 0, 1.5)) * A(0, 0, i == 1 and 0.7 or -0.7)
				q(gone and function(u: number): Vector3 return cf * V(lerp(-9, 9, u), 1.2 * sin(u * pi), 0) end or nil, V(0, 0, 1), 1.8, 0, out(seg(T, HOME, HOME + 0.06), 2), fade)
			end
			chips(0.035 + T)
			local z = smooth(seg(T, 0.05, HOME))
			local from, to = eye3:Lerp(chase, z), look3:Lerp(there, smooth(seg(T, 0, HOME * 0.8)))
			settle(seg(T, HOME + 0.1, c.data.Duration - hit), from, to, lerp(60, 52, z), side * lerp(5, 1, z))
			if T > 0.16 and c.once("clear") then show() end
		end)
		chips(); splinters(); arc(); wide()
	end

	------------------------------------------------------------------ E: one level cut, kerb to kerb
	function scenes.SoulCleavingBlade(c)
		local p, S = begin(c)
		local home = c.pos
		local hit = c.data.HitAt
		local row = clamp(fullestRow() or (home.Z + BOSS.Z) / 2, BOSS.Z + 8, 20)
		local pos = V(clamp(home.X, -15, 15), FLOOR, clamp(home.Z, row + 10, 31))
		c.pos = pos
		local mid = OrbHero.STAND * S
		local F = CFrame.new(pos)
		local show = clearing(c)
		local g, light = gear(c), backlight(c)
		local w = paints(c)
		local great, over, under, own = brush(w, 44), brush(w, 26), brush(w, 26), brush(w, 20)
		local glint = solid(w.white, "box", WHITE)
		g.staff, g.blade, g.stiff = 0, 1, 40
		FX.Mood(SLASH, -0.16, 0.25, -0.3)

		-- the cut, k = 0..1, in body space: hands and blade swing from far right to far left, edge first
		local function swing(k: number): (CFrame, CFrame, CFrame)
			local a = lerp(-1.75, 1.35, k) -- 0 = straight ahead, minus = her right
			local dir = V(-sin(a), 0, -cos(a))
			local rot = aim(dir, -pi / 2)
			local at = dir * 1.32 + V(0, -0.12, 0)
			return CFrame.new(at) * rot, CFrame.new(at - dir * 0.34 + V(-0.12, 0, 0)) * rot, rot
		end
		local HIP, HIP2 = CFrame.new(1.2, -0.42, -0.5), CFrame.new(0.78, -0.52, -0.95)
		local HOLD = aim(V(0.97, 0.1, -0.02))

		-- 1. low, both hands at the right hip; a line of light runs up the edge
		local eye1, look1 = F * V(2.8, 1.5, -11.4), F * V(1.9, mid - 0.35, 0)
		local WIDE = 0.98
		local function crouch(e: number, t: number)
			face(p, "Open", "Smirk")
			p.cf = F * CFrame.new(0, mid - 0.32 * S * e, 0) * A(0, -0.42 * e, 0) * A(rad(-7 * e), 0, rad(-3 * e))
			brace(p, 1.05 * e, rad(-7 * e))
			p.rh, p.lh = CFrame.new(1.28, -0.3, -0.25):Lerp(HIP, e), CFrame.new(-1.28, -0.3, -0.25):Lerp(HIP2, e)
			g.bladeRot = A(0, 0.42 * e, 0) * HOLD * A(0, 0, 0.015 * sin(t * 50) * e)
			light(F * V(-2.5, 7, 4), 1.2)
		end
		run(c, 0.5, function(k, _, t)
			crouch(out(seg(k, 0, 0.55), 3), t)
			if c.once("in") then FX.Sound("steel", 0.9, 1.1); FX.Sound("wind", 1.5, 0.5) end
			if k > 0.4 and c.once("plant") then FX.Sound("land", 1, 0.9); FX.Shake(0.6); FX.Puffs(pos + V(0, 0.4, 0), 6, 4.5, 0.8, DUST, 0.4, 0.8) end
			cam(eye1 + V(0.3, 0.2, 1.3) * smooth(k), look1, lerp(54, 49, k), lerp(5, 2, k))
		end)
		run(c, WIDE, function(k, _, t)
			crouch(1, t)
			local u = smooth(seg(k, 0.05, 0.75))
			local bz = S * g.blade
			local on = u > 0 and u < 1
			glint.Size = V(0.2, 0.34, 1.1 * sin(u * pi) + 0.05) * bz
			glint.CFrame = on and g.edge * CFrame.new(0, -0.3 * bz, lerp(-0.2, -2.75, u) * bz) or AWAY
			if k > 0.05 and c.once("run") then FX.Sound("steel", 1.7, 0.7); FX.Sound("charge", 1.7, 0.6) end
			if u >= 1 and c.once("star") then FX.Sound("tick", 2, 1.4); spark(g.edge * (V(0, -0.35, -2.9) * bz), 3) end
			cam(eye1 + V(0.3, 0.2, 1.3) + V(0.7, 0.1, 1.1) * smooth(k), look1 + V(0.4, 0, 0) * smooth(k), lerp(49, 45, k), lerp(2, -1, k))
		end)
		glint.CFrame = AWAY

		-- 2. the hips turn, and the stroke crosses the whole street
		show(function(at) return flatFar(at, pos) > 8 and (at.Z < pos.Z - 5 or math.abs(at.X - pos.X) > 9) end)
		local eye2, look2 = V(pos.X * 0.55, FLOOR + 14, pos.Z + 17), V(pos.X * 0.25, FLOOR + 1.5, lerp(pos.Z, row, 0.62))
		local GO = 1.1
		local slant = V(0, 0.86, 0.5) -- the stroke leans towards the lens
		local function street(u: number): Vector3
			return V(lerp(HALF + 3, -HALF - 3, u), FLOOR + 2.7 + 1.1 * sin(u * pi), row + 3.4 * (1 - sin(u * pi)))
		end
		local function lean(d: number, e: number): Path
			return function(u) return street(lerp(0.06, 0.94, u)) + V(0, e, d) end
		end
		local function round(u: number): Vector3 -- the arc of the steel itself
			local a = lerp(-1.75 - 0.42, 1.35 + 0.8, u)
			return F * CFrame.new(0, mid - 0.45 * S, 0) * (V(-sin(a), 0, -cos(a)) * 3.35 * S)
		end
		local function cleave(k: number)
			local e = smooth(k)
			local a, b, r = swing(e)
			p.cf = F * CFrame.new(0, mid - 0.32 * S, -1.1 * e) * A(0, lerp(-0.42, 0.95, e), 0) * A(rad(-9), 0, 0)
			brace(p, 1.05, rad(-9))
			p.rh, p.lh, g.bladeRot = a, b, r
		end
		run(c, hit, function(k, _, t)
			local q = seg(t, GO, hit)
			face(p, "Open", "Open")
			g.stiff = 90
			cleave(q)
			light(p.cf.Position + V(0, 4, 5), 1.2)
			own(q > 0.02 and round or nil, V(0, 1, 0), 2.3, math.max(0, q - 0.7), q)
			local x = inn(seg(t, GO + 0.03, hit), 1.4)
			great(x > 0.01 and street or nil, slant, 6.2, 0, x)
			over(x > 0.2 and lean(-4, 0.8) or nil, slant, 0.9, 0, seg(x, 0.2, 1))
			under(x > 0.1 and lean(4, -0.6) or nil, slant, 0.7, 0, seg(x, 0.1, 0.95))
			if c.once("turn") then FX.Sound("swing", 0.8, 0.8) end
			if t > GO and c.once("go") then FX.Sound("swing", 0.6, 1.8); FX.Sound("slash", 0.75, 1.6); FX.Shake(1.2); FX.SpeedLines(hit - GO, WHITE) end
			local z = smooth(k)
			cam(eye2 + V(1.6, 0.6, 0) * (1 - z), look2, lerp(64, 60, z), lerp(5, -3, z))
		end)

		-- 3. it hangs there, then the ink dries up
		CameraRig.Hit(1.5); FX.ImpactFrame(SLASH); FX.Shake(2.4)
		FX.Sound("cleave", 0.75, 1.7); FX.Sound("steel", 0.7, 1.2); FX.Sound("sub", 0.8, 1)
		local chips = scatter(inked(c, "Chips", INK), 24, 0.42, 22, function(i: number): (Vector3, Vector3)
			local at = street(i / 25)
			return at, V(rng:NextNumber(-20, -4), rng:NextNumber(4, 16), rng:NextNumber(-9, 9))
		end)
		for i = 1, 5 do FX.Puffs(V(lerp(HALF - 4, -HALF + 4, (i - 1) / 4), FLOOR + 0.5, row), 3, 5, 1.1, DUST, 0.4, 1) end
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(k, 0.62, 1))
			face(p, "Open", "Smirk")
			cleave(1)
			if rest > 0 then
				p.cf = p.cf:Lerp(CFrame.new(pos:Lerp(home, rest)) * CFrame.new(0, mid, 0), rest)
				brace(p, 1.05 * (1 - rest), rad(-9 * (1 - rest)))
			end
			light(p.cf.Position + V(0, 4, 5), 1.2 * (1 - k))
			own(round, V(0, 1, 0), 2.3 * (1 - seg(T, 0, 0.16)), 0.3 + 0.65 * seg(T, 0, 0.14), 1)
			local gone = seg(T, 0.05, 0.34)
			great(street, slant, 6.2 * (1 - out(gone, 1.6) * 0.8), 0, 1, gone)
			over(lean(-4 - 3 * gone, 0.8), slant, 0.9, 0, 1, gone); under(lean(4 + 3 * gone, -0.6), slant, 0.7, 0, 1, gone)
			chips(T)
			settle(seg(k, 0.4, 1), eye2, look2, 60, -3)
			if T > 0.2 and c.once("clear") then show() end
		end)
		chips(); great(); over(); under(); own()
	end

	------------------------------------------------------------------ R: the spectacles come off
	function scenes.RicochetBladeDance(c)
		local small = c.S
		local p, S = begin(c, 2.2)
		local home = c.pos
		local pos = V(clamp(home.X, -9, 9), FLOOR, clamp(home.Z, 12, 20))
		c.pos = pos
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local show = clearing(c)
		local g, light = gear(c), backlight(c)
		local w, ball, ring = paints(c), shot(c), bladeRing(c, 8)
		local specs = spectacles(inked(c, "Spectacles"))
		local aura = vapour(c, 50)
		g.staff = 0
		FX.Mood(BURN, -0.16, 0.35, -0.2)

		-- 1. the right hand goes up, eyes shut, and she does not need them any more
		local eye1, look1 = pos + mid + V(-1.4, 0.5, -10.4), pos + mid + V(0.35, 0.1, 0)
		local TEMPLE, HELD = CFrame.new(0.86, 0.12, -1.12) * A(rad(40), rad(20), 0), CFrame.new(1.42, -0.12, -1.62) * A(rad(25), rad(10), 0)
		local OFF, DROP, LAND = 0.3, 0.56, 0.76
		local spot = pos + V(1.6, 0.14, -4.4)
		local from: CFrame? = nil
		local fallen = CFrame.new(spot + V(0, 0.27 * S, 0)) * A(0, 0.42, 0) * A(rad(16), 0, rad(3)) * CFrame.new(0, -0.04 * S, 1.02 * S)
		run(c, 1.0, function(k, _, t)
			local up, pull = smooth(seg(t, 0.03, 0.27)), smooth(seg(t, OFF + 0.03, 0.52))
			face(p, t > 0.2 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, 0.1, S, 0, rad(-4 * up))
			brace(p, 0.15, 0)
			p.rh = CFrame.new(1.28, -0.3, -0.25):Lerp(TEMPLE, up):Lerp(HELD, pull)
			p.lh = CFrame.new(-1.26, -0.34, -0.2)
			light(pos + mid + V(2.5, 3.5, 4), 1.4)
			if c.once("in") then FX.Sound("wind", 0.9, 0.6, 0.8) end
			if t >= OFF then
				local head = p.cf
				local hand = CFrame.new((c.rig :: any):HandWorld().Position) * A(rad(-14), 0.35, rad(-10)) * CFrame.new(onHead(62, 5, 1.08) * -S)
				local cf = head:Lerp(hand, pull)
				if t > DROP then
					from = from or cf
					local f = seg(t, DROP, LAND)
					local b = seg(t, LAND, 0.97)
					cf = (from :: CFrame):Lerp(fallen, inn(f, 2)) + V(0, 0.55 * sin(b * pi) * (1 - b), 0)
					cf *= A(0, 0, 0.16 * sin(b * pi * 2) * (1 - b))
				end
				specs(cf, S)
				if c.once("off") then FX.Sound("tick", 1.7, 0.9); g.bare = true end
			end
			if t > LAND and c.once("clink") then
				FX.Sound("tick", 2.1, 1.6); FX.Sound("steel", 2, 0.8); FX.Shake(0.5)
				spark(spot + V(0, 0.4, -0.4), 2.2); hoop(spot, 0.4, 3.4, WHITE, 0.24)
			end
			if t < DROP + 0.04 then
				local z = smooth(seg(t, 0, DROP))
				cam(eye1 + V(0.2, -0.1, 1.5) * z, look1, lerp(48, 43, z), lerp(-4, -1, z))
			else
				local z = out(seg(t, DROP + 0.04, 1), 2)
				cam(spot + V(-1.6, 1.5, -7.6) + V(0.3, -0.2, 0.9) * z, spot + V(0.1, 1.25, 0), lerp(50, 45, z), lerp(7, 4, z))
			end
		end)

		-- 2. white vapour, and somebody else is standing there
		local TURN = 1.36
		run(c, 2.2, function(k, dt, t)
			local rise = out(seg(t, 1.02, 1.3), 2)
			local open = t > 1.62
			face(p, open and "Open" or "Shut", "Smirk")
			p.cf = body(pos, 0.1 - 0.1 * k, S, 0.12 * sin(seg(t, 1.2, 1.9) * pi), rad(lerp(-6, 5, smooth(seg(t, 1.1, 1.7)))))
			brace(p, 0.55 * rise, 0)
			local tense = 0.03 * sin(t * 60) * rise
			p.rh, p.lh = CFrame.new(1.42 + tense, -0.42, -0.35) * A(0.3, 0, 0), CFrame.new(-1.42 - tense, -0.42, -0.35) * A(0.3, 0, 0)
			c.rig.swayV += V(-0.05 * rise, 0, 0.05 * sin(t * 23)) * 520 * math.min(dt, 1 / 20)
			light(pos + mid + V(0, 5, 3), 1.8)
			aura(p.cf.Position, S, t, rise * (1 + 0.5 * (1 - seg(t, TURN, TURN + 0.2)) * seg(t, 1.2, TURN)))
			specs(t < 1.5 and fallen or nil, S)
			if c.once("rise") then
				FX.Sound("wind", 0.8, 1.6, 1.2); FX.Sound("sub", 0.8, 1.2); FX.Sound("blast", 1.2, 0.8); FX.Shake(1.6)
				for i = 1, 3 do hoop(pos + V(0, 0.2 + i * 0.15, 0), 1, 6 + i * 4, i == 2 and INK or WHITE, 0.3 + i * 0.1) end
				FX.Puffs(pos + V(0, 0.5, 0), 8, 9, 1, VAPOR, 0.45, 1.4)
			end
			if t > TURN and c.once("turn") then
				g.awake = true
				FX.Flash(WHITE, 0.4, 0.16); FX.Shake(2); CameraRig.Hit(0.5); FX.Sound("blast", 0.8, 1.3); FX.Sound("wind", 1.4, 1.2, 0.7)
				FX.Puffs(pos + mid + V(0, 0.6, 0), 9, 6.5, 2.2, VAPOR, 0.34, 2.5)
			end
			if open and c.once("eyes") then FX.Sound("tick", 1.5, 1.2) end
			-- once round her, fast in the middle, ending on her face
			local z = smooth(seg(t, 1.02, 1.98))
			local a = lerp(-0.5, 0.42 - TAU, z)
			local d = lerp(12, 13.5, sin(z * pi)) - 2.8 * smooth(seg(t, 1.8, 2.2))
			cam(pos + mid + V(-sin(a) * d, lerp(-1.6, 1.4, sin(z * pi)), -cos(a) * d), pos + mid + V(0, 0.35, 0), lerp(52, 45, z), lerp(-6, 4, z))
		end)
		specs()

		-- 3. into the middle of the street, one weapon in each hand
		local C = V(pos.X * 0.3, FLOOR, pos.Z - 9)
		local rings = { brush(w, 28), brush(w, 28), brush(w, 24), brush(w, 20) }
		local PLANES = { A(0.16, 0, 0.14), A(-0.3, 0, -0.42), A(0.2, 0, 1.0), A(-0.15, 0, 0.05) }
		local AT = C + V(0, 1.7, -6.6)
		local ARMS = { CFrame.new(1.52, 0.1, -0.15), CFrame.new(-1.52, 0, -0.15) }
		run(c, 3.0, function(k, dt, t)
			local go = out(seg(k, 0.02, 0.6), 2.4)
			local at = pos:Lerp(C, go)
			local spin = -(t - 2.2) * 24 * smooth(seg(k, 0, 0.2))
			local on = smooth(seg(k, 0.05, 0.2))
			face(p, "Open", "Open")
			p.cf = CFrame.new(at + mid + V(0, 1.5 * sin(go * pi) + 0.25, 0)) * A(rad(-9), 0, 0) * A(0, -spin, 0)
			p.rf, p.lf = CFrame.new(0.5, -1.3, 0.3) * A(-0.5, 0, 0), CFrame.new(-0.5, -1.4, -0.2)
			p.rh, p.lh = ARMS[1], ARMS[2]
			g.staff, g.blade, g.bladeLeft, g.stiff, g.grip = on, on, true, 1e6, 0.3
			g.staffRot, g.bladeRot = aim(V(1, 0.12, 0.25), pi / 2), aim(V(-1, 0.1, -0.2), pi / 2)
			g.bend1, g.bend2 = 0.22 + 0.2 * sin(t * 30), 0.4 + 0.25 * sin(t * 30 - 0.7)
			light(at + mid + V(0, 5, 4), 1.6)
			aura(p.cf.Position, S * 0.9, t, 0.75)
			for i, q in rings do
				local u = (t - 2.2) * (24 + i * 3) / TAU + i * 0.37
				local r = ({ 3.3, 2.8, 2.45, 2.0 })[i] * S * on
				q(on > 0.05 and circle(CFrame.new(p.cf.Position) * PLANES[i], r) or nil, PLANES[i].UpVector, ({ 2.3, 1.9, 1.5, 1.1 })[i] * on, u - 0.8, u)
			end
			ball(AT, 2.6 * out(seg(k, 0.3, 0.6)), 0)
			if c.once("go") then FX.Sound("lunge", 0.8, 1.5); FX.Sound("steel", 1, 1); FX.Shake(1.4); FX.SpeedLines(0.35, WHITE); FX.Puffs(pos + V(0, 0.5, 0), 8, 6, 1.4, VAPOR, 0.4, 1.4) end
			if every(t, dt, 11) then FX.Sound("swing", rng:NextNumber(1.2, 1.7), 0.9); FX.Shake(0.7) end
			if every(t, dt, 16) then FX.Puffs(V(at.X, FLOOR + 0.4, at.Z), 2, 7, 0.9, DUST, 0.35, 0.8) end
			cam(at + V(9.4, 5.6, -13.5) + V(1, -1.8, 1.2) * smooth(k), at + V(0, 3.9, 0), lerp(62, 57, k), lerp(-7, 5, k))
		end)
		for _, q in rings do q() end

		-- 4. both at once, crossed, through the ball
		local CUT0 = 3.27
		local slashes = { brush(w, 22), brush(w, 22) }
		local LINES = { rad(38), rad(-38) }
		local eye4, look4 = C + V(14.5, 3.4, -6.5), C + V(0, 3.4, -4)
		local look3 = CFrame.lookAt(AT + V(0.6, 0.5, 0), eye4)
		local function crossed(i: number, r: number): Path -- an arc in front of her, tilted
			local cf = look3 * A(0, 0, LINES[i]) -- flat to the lens
			return function(u)
				local a = lerp(-1.4, 1.4, u) * (i == 1 and 1 or -1)
				return cf * V(sin(a) * r, (cos(a) - 0.6) * r * 0.16, 0)
			end
		end
		run(c, hit, function(k, _, t)
			local coil, go = out(seg(t, 3.0, 3.16), 2), inn(seg(t, CUT0, hit), 1.7)
			face(p, "Open", "Open")
			local lean = rad(lerp(14 * coil, -27, go))
			p.cf = CFrame.new(C:Lerp(C + V(0, 0, -2.9), go) + mid + V(0, 1.2 * sin(seg(t, 3.1, hit) * pi) - 0.3 * go, 0)) * A(lean, 0, 0)
			brace(p, lerp(0.4, 1, go), lean)
			p.rh = CFrame.new(1.28, 0.95, 0.15):Lerp(CFrame.new(-0.45, -0.1, -1.4), go)
			p.lh = CFrame.new(-1.28, 0.95, 0.15):Lerp(CFrame.new(0.45, -0.3, -1.32), go)
			g.stiff, g.grip = 50, 0.3
			g.staffRot = aim(V(0.5, 0.75, 0.6):Lerp(V(-0.75, -0.25, -0.75), go).Unit)
			g.bladeRot = aim(V(-0.5, 0.75, 0.6):Lerp(V(0.75, -0.3, -0.75), go).Unit, 0.6 * go)
			local whip = sin(seg(t, CUT0, hit) * pi)
			g.bend1, g.bend2 = 0.35 * coil * (1 - go) + 0.6 * whip, 0.5 * coil * (1 - go) + 0.9 * whip
			light(p.cf.Position + V(0, 5, 4), 1.6)
			aura(p.cf.Position, S, t, 0.8 * (1 - go))
			ball(AT, 2.6, 0)
			for i, q in slashes do q(go > 0.05 and crossed(i, 6.6) or nil, look3.LookVector, 2.1, 0, go) end
			local near = inn(seg(t, 3.24, hit), 2)
			ring(near > 0 and AT or nil, A(0.3, 0, 0.18), lerp(11, 3.1, near), t * 13, 0.3 + 0.7 * near)
			if c.once("coil") then FX.Sound("charge", 1.1, 1); FX.Sound("steel", 1.3, 0.9) end
			if t > CUT0 and c.once("cut") then FX.Sound("swing", 0.6, 1.8); FX.Sound("slash", 0.7, 1.6); FX.SpeedLines(hit - CUT0, WHITE); FX.Shake(1.2) end
			cam(eye4 + V(-1.4, -0.4, -0.6) * smooth(k), look4 + V(0, -0.7, -1) * smooth(k), lerp(60, 54, smooth(k)), lerp(3, -6, k))
		end)

		-- 5. a ball with a wheel of blades round it has the street to itself
		CameraRig.Hit(2); FX.ImpactFrame(SLASH); FX.Shake(3)
		FX.Sound("cleave", 0.6, 2); FX.Sound("punch", 0.6, 1.6); FX.Sound("steel", 0.6, 1.5); FX.Sound("blastBig", 0.9, 1.2)
		spark(AT, 6.5)
		for i = 1, 3 do hoop(V(AT.X, FLOOR + 0.2 + i * 0.12, AT.Z), 1.5, 8 + i * 5, i == 2 and INK or WHITE, 0.26 + i * 0.05) end
		FX.Puffs(V(AT.X, FLOOR + 0.5, AT.Z), 7, 9, 1.1, VAPOR, 0.4, 1)
		local chipsIn = inked(c, "Chips", INK)
		local chips = scatter(chipsIn, 30, 0.5, 22, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return AT, V(cos(a) * 26, rng:NextNumber(4, 22), sin(a) * 26)
		end)
		eye4 += V(-1.4, -0.4, -0.6); look4 += V(0, -0.7, -1)
		local HOME = home + V(0, OrbHero.STAND * small, 0)
		-- straight up the street into the boss, from flank to flank across him, and home
		local function by(x: number, y: number, z: number): Vector3 return V(BOSS.X + x, FLOOR + y, BOSS.Z + z) end
		local way = { AT, by(0, 6, 6.5), by(12, 8, 3), by(-12, 4, 4), by(0, 7, 6), by(10, 11, 9), HOME }
		local WHEN = { 0.08, 0.27, 0.36, 0.46, 0.55, 0.64, 0.84 } -- T at each of them
		local trails: { any }, marks: { any } = {}, {}
		for i = 1, #way - 1 do trails[i] = { brush(w, 14), brush(w, 8) } end
		for i = 1, 4 do marks[i] = { brush(w, 16), brush(w, 16) } end
		local hitChips: { any } = {}
		for j = 1, 4 do
			hitChips[j] = scatter(chipsIn, 9, 0.6, 22, function(i: number): (Vector3, Vector3)
				local a = i * 2.4 + j
				return way[j + 1], V(cos(a) * 22, sin(a) * 14 + 7, rng:NextNumber(4, 18))
			end)
		end
		-- the lens drops in behind the orb and stays on the boss for the whole beating
		local chase, there = V(BOSS.X + 6, FLOOR + 15, BOSS.Z + 35), by(0, 5.5, 4)
		local orbit = brush(w, 22)
		watch(c, function(_, t)
			local T = t - hit
			-- she follows through, then goes back to where the ball is played from
			local back = smooth(seg(T, 0.22, 0.6))
			local begun = T > 0.22
			face(p, "Open", "Smirk")
			p.scale = lerp(S, small, back)
			local lean = rad(-27 * (1 - back))
			p.cf = CFrame.new((C + V(0, 0, -2.9)):Lerp(home, back) + V(0, OrbHero.STAND * p.scale - 0.3 * (1 - back) + 5 * sin(back * pi), 0)) * A(lean, 0, 0)
			brace(p, 1 - back, lean)
			g.stiff, g.blade = 26, 1 - seg(back, 0.3, 0.6)
			if begun then
				atEase(p, g, back, CFrame.new(-0.45, -0.1, -1.4), CFrame.new(0.45, -0.3, -1.32))
			else
				g.bend1, g.bend2 = sin(T * 70) * 0.1 * (1 - T * 4), 0
			end
			light(p.cf.Position + V(0, 5, 4), 1.6 * (1 - seg(T, 0.8, 1.1)))
			aura()
			for i, q in slashes do
				local gone = seg(T, 0.03, 0.26)
				q(crossed(i, 6.6 + 2 * gone), look3.LookVector, 2.1, 0.2 * gone, 1, gone)
			end
			chips(T)

			-- the orb
			local i = 1
			while i < #way - 1 and T >= WHEN[i + 1] do i += 1 end
			local n = i - 1 + seg(T, WHEN[i], WHEN[i + 1])
			local at = way[i]:Lerp(way[i + 1], n - (i - 1))
			local done = seg(T, WHEN[#way], 1.04) -- the wheel opens once round her and folds up
			local r = lerp(3.1, 3.9, sin(done * pi)) * (done < 1 and 1 or 0)
			ball(done <= 0 and at or nil, 2.6, -t * 30)
			ring(done < 1 and at or nil, A(0.22 * sin(t * 9), 0, 0.16), r, t * 21, 1 - inn(done, 2))
			local o = t * 21 / TAU
			orbit(done < 1 and circle(CFrame.new(at) * A(0.22 * sin(t * 9), 0, 0.16), r + 1.1) or nil, V(0, 1, 0), 0.8 * (1 - done), o - 0.7, o)
			for j, q in trails do
				local head = clamp(n - (j - 1), 0, 1)
				local gone = seg(T, WHEN[j + 1] - 0.02, WHEN[j + 1] + (j == 1 and 0.2 or 0.26))
				local a, b = way[j], way[j + 1]
				local off = (b - a):Cross(V(0, 1, 0)).Unit * 2.7
				local up = j > 1 and j < #trails and V(0, 0.45, 0.9) or V(0, 1, 0) -- round the boss they turn to the lens
				local bow = j > 1 and j < #trails and 5 or 0 -- and bend round the front of him
				q[1](head > 0 and function(v) return a:Lerp(b, v) + V(0, -0.9, bow * sin(v * pi)) end or nil, up, bow > 0 and 2.6 or 3.4, 0, head, gone)
				q[2](head > 0 and function(v) return a:Lerp(b, lerp(0.1, 0.9, v)) + V(0, -1, bow * sin(v * pi)) + off end or nil, up, 0.9, 0, head, gone)
				if n >= j and c.once("bounce" .. j) then
					if j == #trails then
						FX.Sound("steel", 1.9, 1); FX.Sound("land", 1.2, 1); FX.Shake(0.8); hoop(V(b.X, FLOOR + 0.3, b.Z), 1, 7, WHITE, 0.24)
						continue
					end
					local heavy = j == 1 or j == 4 -- square on him; the others are flank cuts
					FX.Sound("steel", 1.05 + j * 0.13, 1.3); FX.Sound(heavy and "cleave" or "slash", heavy and 0.8 or 1.2, 1.2); FX.Shake(heavy and 2.2 or 1.3)
					spark(b + V(0, 0, 1.5), heavy and 8 or 5)
					local front = CFrame.new(b + V(0, 0, 1)) * A(pi / 2, 0, 0)
					hoop(front, 1, heavy and 14 or 8, INK, 0.3); hoop(front * CFrame.new(0, 0.3, 0), 1, heavy and 12.5 or 7, WHITE, 0.26)
					if heavy then
						CameraRig.Hit(1); FX.Sound("blastBig", 1.1, 1); hoop(V(b.X, FLOOR + 0.3, b.Z), 2, 17, WHITE, 0.36)
						FX.Puffs(V(b.X, FLOOR + 0.5, b.Z), 6, 9, 1.4, VAPOR, 0.4, 1.4)
					end
				end
			end
			for j, q in marks do -- what each pass leaves on him
				local s = T - WHEN[j + 1]
				hitChips[j](s)
				for x = 1, 2 do
					local cf = CFrame.new(by(0, 6.5, 7.2)) * A(0, 0, ({ 0.5, -0.25, 0.95, -0.7 })[j] + (x == 1 and 0 or pi / 2 + 0.2))
					local on = s > 0 and (x == 1 or j == 1 or j == 4)
					q[x](on and function(v) return cf * V(lerp(-10, 10, v), 1.6 * sin(v * pi), 0) end or nil, V(0, 0, 1), x == 1 and 2 or 1.5, 0, out(seg(s, 0, 0.05), 2), seg(s, 0.08, 0.26))
				end
			end
			local z = smooth(seg(T, 0.05, 0.27))
			settle(seg(T, 0.64, 1.02), eye4:Lerp(chase, z), look4:Lerp(there, smooth(seg(T, 0.04, 0.22))), lerp(54, 50, z), lerp(-6, 2, z))
			if T > 0.12 and c.once("clear") then show() end
		end)
		chips(); ring(); orbit(); ball()
		for _, q in hitChips do q() end
	end

	return scenes
end
