--!strict
-- Trial Hunters. The Green Spiky Angler: FistGameRock, FistGameScissors and FistGamePaper.
-- Everything here is painted, never lit: amber and gold with an ink rim, SmoothPlastic only.
-- The grown-up of FistGamePaper is a body of his own (see `awakened`), never the hero blown up.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE, EDGE = Color3.new(1, 1, 1), hex("1C1206")
local AMBER, GOLD, PALE, EMBER = hex("FFB02E"), hex("FFC65A"), hex("FFE9B8"), hex("E8781A")
local GLOOM, SPLIT = hex("7A4A12"), hex("1A120C")
local DUST, ROAD = hex("DCCBAE"), hex("4A4650")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every = kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function cel(q: any): any
		q.Material = Enum.Material.SmoothPlastic
		return q
	end
	local function inked(c: any, name: string, rim: Color3?): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, rim or EDGE, 0, Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- ball = a sphere that stretches, tube = along X, box; the rest are kit meshes: spike and flame stand up (+Y), ring lies flat
	local MESH: { [string]: string } = { spike = "IceSpike", ring = "FX_Ring", flame = "FX_Flame", swirl = "FX_Swirl" }
	local function solid(m: Instance, shape: string, color: Color3, tr: number?): any
		local q: any
		if MESH[shape] then
			q = Kit:WaitForChild(MESH[shape]):Clone()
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
	-- +Y runs along dir
	local function along(at: Vector3, dir: Vector3): CFrame
		return CFrame.lookAt(at, at + dir + V(0.0001, 0, 0.0001)) * A(-pi / 2, 0, 0)
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, mesh: string?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1, mesh))
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3)
		local lens = CameraRig.Override
		local look = lens and CFrame.lookAt(at, lens.Position) or CFrame.new(at)
		for i, l in { { 1.25, EDGE }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", look * CFrame.new(0, 0, -i * 0.12) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	local function lantern(c: any, color: Color3): (any, PointLight)
		local lamp = keep(c, solid(FX.Folder, "box", color, 1))
		lamp.Size = V(0.2, 0.2, 0.2)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = color, 60, 0, lamp
		return lamp, light
	end
	-- chunks of street: thrown, bounced once, gone
	local function chunks(at: Vector3, n: number, power: number, color: Color3)
		local list = {}
		for i = 1, n do
			local a = i / n * pi * 2 + rng:NextNumber(-0.5, 0.5)
			local z = rng:NextNumber(0.4, 1) * (0.7 + power * 0.05)
			local q = solid(FX.Folder, "box", i % 3 == 0 and EDGE:Lerp(color, 0.4) or color)
			q.Size = V(z, z * 0.7, z * 1.2)
			list[i] = { p = q, v = V(cos(a) * power, power * rng:NextNumber(0.9, 1.7), sin(a) * power) * rng:NextNumber(0.6, 1.1), n = rng:NextNumber(4, 11) }
		end
		local t0 = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			for _, q in list do
				if t >= 0.85 then
					q.p:Destroy()
				else
					local y = q.v.Y * t - 34 * t * t
					q.p.CFrame = CFrame.new(at + V(q.v.X * t, math.max(y, 0.2), q.v.Z * t)) * A(t * q.n, t * q.n * 0.7, q.n)
					if t > 0.6 then q.p.Size *= 0.86 end
				end
			end
			if t >= 0.85 then conn:Disconnect() end
		end)
	end
	-- small arcs, redrawn sixteen times a second. at(i) = where arc i starts and ends; power = how many of them show
	local function sparks(c: any, n: number): (number, number, number, ((number) -> (Vector3, Vector3))?) -> ()
		local m = inked(c, "AmberSparks")
		local list: { any } = {}
		for i = 1, n do
			local b = { on = false, off = {}, p = {} } :: any
			for j = 1, 4 do b.p[j] = solid(m, "box", i % 3 == 0 and WHITE or i % 3 == 1 and PALE or GOLD) end
			list[i] = b
		end
		local last = -1
		return function(t: number, power: number, width: number, at: ((number) -> (Vector3, Vector3))?)
			local tick = floor(t * 16)
			local fresh = tick ~= last
			last = tick
			for i, b in list do
				if fresh then
					b.on = rng:NextNumber() < power
					for j = 1, 3 do b.off[j] = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) end
				end
				if not b.on or power <= 0 or not at then
					for _, q in b.p do q.CFrame = AWAY end
					continue
				end
				local from, to = at(i)
				local len = (to - from).Magnitude
				local a = from
				for j, q in b.p do
					local e = from:Lerp(to, j / 4) + (j < 4 and b.off[j] * len * 0.2 or Vector3.zero)
					local w = width * (1.2 - 0.24 * j)
					local d = (e - a).Magnitude
					if d > 0.02 then q.Size, q.CFrame = V(w, w, d + w * 0.7), CFrame.lookAt((a + e) / 2, e) end
					a = e
				end
			end
		end
	end
	-- aura painted as a wall of flame that always stands behind him, whatever the lens does, so his hair reads against it:
	-- (foot, half width, height, time)
	local function sheets(c: any): (Vector3, number, number, number) -> ()
		local m = inked(c, "AuraSheets", hex("6B3206"))
		local base = (Kit:WaitForChild("FX_Flame") :: BasePart).Size
		local list = {}
		for layer, l in { { hex("CF8A22"), 9, 0.1 }, { AMBER, 7, 0.05 }, { hex("FFDD94"), 6, 0 } } do
			local n = l[2] :: number
			for i = 1, n do
				list[#list + 1] = { p = solid(m, "flame", l[1] :: Color3, l[3] :: number), x = (i - (n + 1) / 2) / ((n - 1) / 2), layer = layer, n = i }
			end
		end
		return function(at: Vector3, r: number, h: number, t: number)
			local lens = CameraRig.Override
			local away = lens and (at - lens.Position) * V(1, 0, 1) or V(0, 0, 1)
			away = away.Magnitude > 0.1 and away.Unit or V(0, 0, 1)
			local over = V(-away.Z, 0, away.X)
			for _, q in list do
				if h < 0.05 or r < 0.05 then q.p.CFrame = AWAY continue end
				local small = 1.2 - 0.24 * q.layer
				local flick = 0.86 + 0.14 * sin(t * (15 + q.n) + q.n * 2.1 + q.layer)
				local tall, wide = h * small * (1 - 0.62 * abs(q.x) ^ 1.5) * flick, r * small * 0.62
				q.p.Size = V(wide / base.X, tall / base.Y, 0.5 / base.Z) * base
				q.p.CFrame = CFrame.lookAlong(at + away * (5.4 - q.layer * 0.7) + over * q.x * r * small + V(0, tall * 0.47, 0), away) * A(0, 0, -q.x * 0.16 + sin(t * 8 + q.n * 1.7) * 0.05)
			end
		end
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
	-- right in front of the boss or up against the houses there is no room for a lens
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then c.pos = V(x, ground(x, z), z) end
		return c.pos
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- cracks running out from under somebody: (how far 0..1, how wide 0..1)
	local function cracks(c: any, at: Vector3, n: number, far: number): (number, number) -> ()
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = "StreetCracks", FX.Folder
		local list = {}
		for i = 1, n do
			local a = i / n * pi * 2 + rng:NextNumber(-0.25, 0.25)
			local from = at + V(cos(a), 0, sin(a)) * 1.1
			local long = far * rng:NextNumber(0.7, 1.1)
			for j = 1, 5 do
				local w = a + rng:NextNumber(-0.65, 0.65)
				local to = from + V(cos(w), 0, sin(w)) * long / 5
				table.insert(list, { a = from, b = to, n = j, w = 0.85 - j * 0.14, rim = solid(m, "box", j % 2 == 0 and GOLD or AMBER), gap = solid(m, "box", SPLIT) })
				from = to
			end
		end
		return function(k: number, thick: number)
			for i, q in list do
				local e = clamp(k * 5 - (q.n - 1), 0, 1)
				local w = q.w * thick
				if e <= 0 or w < 0.02 then q.rim.CFrame, q.gap.CFrame = AWAY, AWAY continue end
				local b = q.a:Lerp(q.b, e)
				local len = (b - q.a).Magnitude + 0.001
				local cf = CFrame.lookAt((q.a + b) / 2, b + V(0, 0, 0.0001))
				q.rim.Size, q.gap.Size = V(w + 0.3 * thick, 0.05, len + 0.35), V(w, 0.05, len + 0.25)
				q.rim.CFrame, q.gap.CFrame = cf + V(0, 0.05 + i % 5 * 0.004, 0), cf + V(0, 0.1 + i % 5 * 0.004, 0)
			end
		end
	end
	-- everything parked where the grown-up stands steps out of the picture until the lens is up high again
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Z > -18 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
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
		keep(c, Instance.new("Folder")).Destroying:Connect(function() set(false) end)
		return set
	end
	local function across(at: Vector3, dir: Vector3): CFrame -- a hoop standing across a direction
		return CFrame.lookAt(at, at + dir + V(0.0001, 0, 0)) * A(-pi / 2, 0, 0)
	end
	-- the energy ball: a pale heart, a gold shell, an amber skin and two hoops running round it
	local function sphere(c: any): (Vector3, number, number) -> ()
		local m = inked(c, "FistGameOrb", hex("8A4A08"))
		local heart, shell, skin = solid(m, "ball", hex("FFFBEA")), solid(m, "ball", PALE:Lerp(GOLD, 0.35), 0.4), solid(m, "ball", AMBER, 0.6)
		local loops, licks = {}, {}
		for i = 1, 2 do loops[i] = solid(m, "ring", i == 1 and WHITE or EMBER) end
		for i = 1, 6 do licks[i] = solid(m, "flame", i % 2 == 0 and AMBER or GOLD, 0.15) end
		local rb, fb = loops[1].Size, licks[1].Size
		return function(at: Vector3, d: number, t: number)
			if d < 0.08 then
				for _, q in m:GetChildren() do
					if q:IsA("BasePart") then q.CFrame = AWAY end
				end
				return
			end
			local z = d * (1 + 0.04 * sin(t * 31))
			heart.Size, shell.Size, skin.Size = Vector3.one * z * 0.62, Vector3.one * z * 0.84, Vector3.one * z
			heart.CFrame, shell.CFrame, skin.CFrame = CFrame.new(at), CFrame.new(at), CFrame.new(at)
			for i, q in loops do
				q.Size = V(rb.X * z * 0.62, 0.05 + z * 0.02, rb.Z * z * 0.62)
				q.CFrame = CFrame.new(at) * A(t * (i == 1 and 7 or -5), t * 3 + i, i * 1.1)
			end
			for i, q in licks do
				local a = i / 6 * pi * 2 + t * 4
				local o = V(cos(a), 0.5 * sin(t * 6 + i * 2), sin(a)).Unit
				q.Size = V(fb.X * z * 0.16, fb.Y * z * 0.24, fb.Z * z * 0.08)
				q.CFrame = along(at + o * z * 0.6, o + V(0, 0.8, 0))
			end
		end
	end

	------------------------------------------------------------------ the grown-up
	-- A skeleton ten studs tall with flesh hung on its joints: pelvis, chest, head, hair (three joints up the spire) and,
	-- per side (R / L), u = upper arm, f = forearm, h = hand, p / q = finger rows, t = thigh, s = shin, o = foot.
	-- Limb joints look down the limb (-Z) with +Y on the elbow or knee side.
	local L = { hip = 4.85, torso = 1.75, neck = 1.55, sx = 1.5, sy = 0.82, upper = 1.75, fore = 1.65, hx = 0.55, thigh = 2.25, shin = 2.25, ankle = 0.45 }
	local REST = {
		drop = 0, lean = 0, twist = 0, nod = 0, turn = 0, jaw = 0, curlR = 1.35, curlL = 1.35, palm = 0, -- palm 1 = right hand flat, fingers up
		rh = V(2.5, 4.8, -0.4), lh = V(-2.5, 4.8, -0.4), rf = CFrame.new(1, 0, 0), lf = CFrame.new(-1, 0, 0),
	}
	local function mix(a: any, b: any, k: number): any
		local o = {}
		for key, v in a do
			local w = b[key]
			o[key] = type(v) == "number" and lerp(v, w, k) or v:Lerp(w, k)
		end
		return o
	end
	local function pose(with: any): any
		local o = table.clone(REST) :: any
		for k, v in with do o[k] = v end
		return o
	end
	local function awakened(c: any): any
		local SKIN, LIGHT, SHADE, LINE = hex("E3B184"), hex("F2C99E"), hex("C48D60"), hex("5E4030")
		local SHORTS, HEM, BOOT, SOLE = hex("33363F"), hex("24262D"), hex("6E472B"), hex("F1EEE4")
		local HAIR, SHEEN = hex("E6ECF5"), hex("B9C6DA")
		local m = inked(c, "AwakenedAngler")
		local set: { any } = {}
		local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame)
			local q = solid(m, shape, color)
			q.Size = size
			table.insert(set, { p = q, joint = joint, at = at })
		end
		local function both(joint: string, shape: string, color: Color3, size: Vector3, at: Vector3, turn: ((number) -> CFrame)?) -- on both halves of a body part
			for x = -1, 1, 2 do add(joint, shape, color, size, CFrame.new(at * V(x, 1, 1)) * (turn and turn(x) or CFrame.identity)) end
		end
		local function limb(joint: string, shape: string, color: Color3, size: Vector3, at: Vector3, turn: ((number) -> CFrame)?) -- on both arms or legs
			for x = -1, 1, 2 do add(joint .. (x > 0 and "R" or "L"), shape, color, size, CFrame.new(at * V(x, 1, 1)) * (turn and turn(x) or CFrame.identity)) end
		end
		local function spike(joint: string, color: Color3, base: Vector3, dir: Vector3, len: number, w: number, d: number)
			add(joint, "spike", color, V(w, len, d), along(base + dir.Unit * len * 0.4, dir.Unit))
		end
		local ALONG = function(_: number): CFrame return A(0, pi / 2, 0) end -- a tube laid down a limb

		-- torso: narrow waist, a wall of a chest, six abs with ink between them
		add("pelvis", "ball", SHADE, V(1.55, 2.2, 1.1), CFrame.new(0, 0.95, 0.04))
		both("pelvis", "ball", SKIN, V(0.62, 1.7, 0.95), V(0.6, 1.0, 0.04), function(x) return A(0, 0, rad(-10 * x)) end)
		for i = 0, 2 do both("pelvis", "ball", i == 1 and SKIN or LIGHT, V(0.52, 0.44, 0.3), V(0.27, 0.52 + i * 0.44, -0.48)) end
		add("pelvis", "box", LINE, V(0.06, 1.35, 0.08), CFrame.new(0, 0.98, -0.575))
		for i = 0, 1 do both("pelvis", "tube", LINE, V(0.44, 0.055, 0.055), V(0.28, 0.74 + i * 0.44, -0.585)) end
		for i = 0, 2 do both("pelvis", "tube", LINE, V(0.42, 0.055, 0.055), V(0.76, 0.75 + i * 0.32, -0.36), function(x) return A(0, rad(42 * x), rad(34 * x)) end) end
		add("chest", "ball", SKIN, V(2.75, 1.95, 1.55), CFrame.new(0, 0.32, 0.04))
		both("chest", "ball", SHADE, V(0.8, 1.6, 1.1), V(1.02, -0.1, 0.14))
		both("chest", "ball", LIGHT, V(1.34, 0.98, 0.62), V(0.64, 0.46, -0.55), function(x) return A(0, 0, rad(12 * x)) end)
		both("chest", "tube", LINE, V(1.02, 0.07, 0.07), V(0.66, 0.0, -0.74), function(x) return A(0, rad(-16 * x), rad(14 * x)) end)
		add("chest", "box", LINE, V(0.07, 0.8, 0.1), CFrame.new(0, 0.42, -0.79))
		both("chest", "tube", LINE, V(0.85, 0.06, 0.06), V(0.55, 1.03, -0.5), function(x) return A(0, rad(-10 * x), rad(8 * x)) end)
		both("chest", "ball", SKIN, V(1.3, 0.72, 0.85), V(0.62, 1.02, 0.12), function(x) return A(0, 0, rad(-26 * x)) end)
		both("chest", "ball", SHADE, V(1.15, 1.5, 0.6), V(0.6, 0.3, 0.6))
		add("chest", "tube", SKIN, V(1.15, 0.76, 0.76), CFrame.new(0, 1.38, 0) * A(0, 0, pi / 2))
		both("chest", "tube", LINE, V(0.8, 0.06, 0.06), V(0.2, 1.36, -0.36), function(x) return A(0, 0, rad(90 - 16 * x)) end)
		-- arms
		limb("u", "ball", LIGHT, V(1.12, 1.1, 1.2), V(0, 0.06, -0.1))
		limb("u", "ball", SKIN, V(0.8, 0.84, 1.95), V(0, 0, -0.95))
		limb("u", "ball", LIGHT, V(0.66, 0.6, 1.1), V(0, -0.22, -1.02))
		limb("u", "ball", SHADE, V(0.6, 0.5, 1.2), V(0, 0.24, -1.0))
		for a = -1, 1, 2 do limb("u", "tube", LINE, V(0.8, 0.055, 0.055), V(a * 0.405, 0, -1.02), ALONG) end
		limb("f", "ball", SHADE, V(0.56, 0.56, 0.56), V(0, 0.04, 0))
		limb("f", "ball", SKIN, V(0.82, 0.84, 1.4), V(0, 0, -0.58))
		limb("f", "ball", SKIN, V(0.54, 0.52, 1.1), V(0, 0, -1.25))
		for a = -1, 1, 2 do limb("f", "tube", LINE, V(0.85, 0.05, 0.05), V(a * 0.2, 0.37, -0.68), ALONG) end
		limb("h", "ball", SKIN, V(0.78, 0.44, 0.82), V(0, 0, -0.26))
		for i = 0, 3 do
			local x = -0.27 + i * 0.18
			limb("p", "ball", LIGHT, V(0.21, 0.23, 0.5), V(x, 0, -0.18))
			limb("q", "ball", SKIN, V(0.19, 0.2, 0.46), V(x, 0, -0.17))
		end
		limb("h", "ball", LIGHT, V(0.25, 0.25, 0.6), V(-0.38, -0.14, -0.34), function(x) return A(rad(-30), rad(-28 * x), 0) end)
		-- shorts, torn off at the knee
		add("pelvis", "ball", SHORTS, V(1.9, 1.15, 1.35), CFrame.new(0, -0.12, 0))
		add("pelvis", "ball", SOLE, V(1.72, 0.24, 1.22), CFrame.new(0, 0.33, 0.01))
		limb("t", "ball", SKIN, V(0.98, 1.02, 2.5), V(0, 0, -1.1))
		limb("t", "ball", SHORTS, V(1.24, 1.28, 2.1), V(0.02, 0, -0.62))
		for i = 0, 6 do
			local a = i / 7 * pi * 2
			local o = V(cos(a) * 0.46, sin(a) * 0.46, -1.15)
			for x = -1, 1, 2 do spike("t" .. (x > 0 and "R" or "L"), i % 2 == 0 and HEM or SHORTS, o, V(cos(a) * 0.12, sin(a) * 0.12, -1), 0.95 + (i * 0.37 % 0.4), 0.52, 0.3) end
		end
		limb("s", "ball", SKIN, V(0.66, 0.64, 0.7), V(0, 0.08, 0))
		limb("s", "ball", SKIN, V(0.8, 0.86, 1.4), V(0, -0.12, -0.6))
		-- tall brown boots, cream at the top and on the sole, an orange strap
		limb("s", "tube", BOOT, V(1.35, 0.82, 0.82), V(0, -0.04, -1.55), ALONG)
		limb("s", "tube", SOLE, V(0.2, 0.96, 0.96), V(0, -0.04, -0.92), ALONG)
		limb("s", "tube", hex("E07A2A"), V(0.16, 0.9, 0.9), V(0, -0.04, -1.85), ALONG)
		limb("o", "ball", BOOT, V(0.84, 0.72, 1.6), V(0, 0.32, -0.26))
		limb("o", "ball", SOLE, V(0.88, 0.26, 1.66), V(0, 0.12, -0.26))

		-- the face: a jaw like a brick, eyes burning out of the shadow of the brow
		add("head", "ball", SKIN, V(1.16, 1.34, 1.24), CFrame.new(0, 0.7, 0))
		add("head", "ball", SKIN, V(0.86, 0.5, 0.86), CFrame.new(0, 0.16, -0.18))
		both("head", "ball", SHADE, V(0.24, 0.6, 0.5), V(0.42, 0.36, -0.2), function(x) return A(0, 0, rad(14 * x)) end)
		both("head", "ball", LINE, V(0.46, 0.28, 0.24), V(0.25, 0.75, -0.52), function(x) return A(0, rad(-18 * x), rad(16 * x)) end)
		both("head", "ball", AMBER, V(0.33, 0.15, 0.16), V(0.255, 0.735, -0.6), function(x) return A(0, rad(-18 * x), rad(18 * x)) end)
		both("head", "ball", hex("FFF3C8"), V(0.13, 0.1, 0.08), V(0.235, 0.73, -0.665))
		both("head", "box", HAIR, V(0.5, 0.13, 0.2), V(0.27, 0.885, -0.58), function(x) return A(0, rad(-18 * x), rad(24 * x)) end)
		add("head", "ball", LIGHT, V(0.18, 0.36, 0.26), CFrame.new(0, 0.55, -0.62) * A(rad(-14), 0, 0))
		both("head", "ball", SKIN, V(0.18, 0.34, 0.3), V(0.6, 0.66, 0.02))
		add("jaw", "ball", LINE, V(0.42, 0.13, 0.16), CFrame.new(0, 0.02, -0.59))
		add("jaw", "ball", hex("FFF6E6"), V(0.34, 0.06, 0.1), CFrame.new(0, 0.05, -0.64))
		add("jaw", "ball", SKIN, V(0.62, 0.32, 0.5), CFrame.new(0, -0.17, -0.36))
		add("jaw", "ball", LIGHT, V(0.3, 0.2, 0.2), CFrame.new(0, -0.17, -0.56))

		-- the hair: a cap, a torn hairline, then a tower of silver-white blades going straight up
		add("head", "ball", HAIR, V(1.32, 0.95, 1.36), CFrame.new(0, 1.12, 0.1))
		add("head", "ball", HAIR, V(1.22, 1.2, 0.85), CFrame.new(0, 0.74, 0.32))
		for i = -3, 3 do
			spike("head", i % 2 == 0 and HAIR or SHEEN, V(i * 0.17, 1.12 - abs(i) * 0.05, -0.5 + abs(i) * 0.05), V(i * 0.12, 1, -0.28), 1.5 - abs(i) * 0.1, 0.42, 0.34)
		end
		for x = -1, 1, 2 do -- the temples, swept up and out
			for i = 0, 2 do spike("head", i == 1 and SHEEN or HAIR, V(x * 0.58, 0.72 + i * 0.22, -0.12 + i * 0.2), V(x * (0.85 - i * 0.15), 1, 0.2), 1.7 + i * 0.5, 0.5, 0.42) end
		end
		local function tier(joint: string, n: number, r: number, len: number, w: number, flare: number, shift: number)
			for i = 1, n do
				local a = i / n * pi * 2 + shift
				local o = V(cos(a), 0, sin(a))
				spike(joint, i % 3 == 0 and SHEEN or HAIR, o * r + V(0, (i * 0.83 % 1) * 1.1, 0), o * flare + V(0, 1, 0), len * (0.82 + (i * 0.61 % 1) * 0.3), w, w * 0.85)
			end
		end
		spike("hairA", HAIR, V(0, 0, 0), V(0, 1, 0), 10, 2.7, 2.4)
		tier("hairA", 9, 0.75, 6.4, 1.25, 0.12, 0.2)
		tier("hairA", 7, 0.85, 3.6, 0.95, 0.42, 0.7)
		spike("hairB", HAIR, V(0, 0, 0), V(0, 1, 0), 9, 2.3, 2.1)
		tier("hairB", 8, 0.7, 5.8, 1.15, 0.14, 0.5)
		tier("hairB", 6, 0.75, 3.2, 0.85, 0.45, 0)
		spike("hairC", HAIR, V(0, -0.4, 0), V(0, 1, 0), 7, 1.7, 1.6)
		tier("hairC", 6, 0.45, 4.4, 0.95, 0.16, 0.9)

		local self = { model = m, ink = m:FindFirstChildOfClass("Highlight"), joints = {} :: { [string]: CFrame }, shown = false }
		local list, cfs = {}, {}
		for i, e in set do list[i] = e.p end
		local function hinge(a: Vector3, b: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3, Vector3)
			local d = b - a
			local len = clamp(d.Magnitude, 0.05, (l1 + l2) * 0.998)
			local u = d.Unit
			local x = clamp((l1 * l1 - l2 * l2 + len * len) / (2 * len), -l1, l1)
			local side = pole - u * pole:Dot(u)
			side = side.Magnitude > 0.01 and side.Unit or pole
			return a + u * x + side * math.sqrt(math.max(0, l1 * l1 - x * x)), a + u * len, side
		end
		function self.Away()
			for i = 1, #list do cfs[i] = AWAY end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		function self.Fade(tr: number)
			for _, q in list do q.Transparency = tr end
			if self.ink then self.ink.OutlineTransparency = tr end
		end
		-- wind = how hard the aura drags at the hair
		function self.Set(cf: CFrame, q: any, t: number, wind: number)
			if CameraRig.Held() and self.shown then return end -- the blow lands: it hangs with everybody else
			self.shown = true
			local J = self.joints
			J.pelvis = cf * CFrame.new(0, L.hip - q.drop, 0) * A(0, q.twist * 0.4, 0) * A(q.lean * 0.45, 0, 0)
			J.chest = J.pelvis * CFrame.new(0, L.torso, 0) * A(0, q.twist * 0.6, 0) * A(q.lean * 0.55, 0, 0)
			J.head = J.chest * CFrame.new(0, L.neck, -0.05) * A(0, q.turn - q.twist * 0.8, 0) * A(q.nod - q.lean * 0.7, 0, 0)
			J.jaw = J.head * CFrame.new(0, 0.12, 0) * A(-q.jaw, 0, 0)
			-- whatever the head does, the tower wants to stand up straight
			local crown = J.head * V(0, 1.15, 0.12)
			local lift = J.head.Rotation:Lerp(cf.Rotation, 0.65)
			J.hairA = CFrame.new(crown) * lift * A(sin(t * 7) * 0.02 * wind, 0, sin(t * 5.3) * 0.025 * wind)
			J.hairB = J.hairA * CFrame.new(0, 4, 0) * A(sin(t * 7 - 0.9) * 0.035 * wind, 0, sin(t * 5.3 - 0.9) * 0.04 * wind)
			J.hairC = J.hairB * CFrame.new(0, 4.2, 0) * A(sin(t * 7 - 1.8) * 0.05 * wind, 0, sin(t * 5.3 - 1.8) * 0.06 * wind)
			for x = -1, 1, 2 do
				local k = x > 0 and "R" or "L"
				local sh = J.chest * V(x * L.sx, L.sy, 0)
				local el, hand, side = hinge(sh, cf * (x > 0 and q.rh or q.lh), L.upper, L.fore, cf:VectorToWorldSpace(V(x * 0.8, -0.5, 0.55)))
				J["u" .. k], J["f" .. k] = CFrame.lookAt(sh, el, side), CFrame.lookAt(el, hand, side)
				local turned = J["f" .. k].Rotation
				if x > 0 and q.palm > 0 then
					turned = turned:Lerp(CFrame.lookAt(Vector3.zero, cf:VectorToWorldSpace(V(0.12, 1, 0.16)), cf:VectorToWorldSpace(V(0, 0, 1))), q.palm)
				end
				J["h" .. k] = CFrame.new(hand) * turned
				local curl = x > 0 and q.curlR or q.curlL
				J["p" .. k] = J["h" .. k] * CFrame.new(0, 0, -0.54) * A(-curl, 0, 0)
				J["q" .. k] = J["p" .. k] * CFrame.new(0, 0, -0.38) * A(-curl * 1.1, 0, 0)
				local sole = cf * (x > 0 and q.rf or q.lf)
				local hip = J.pelvis * V(x * L.hx, 0, 0)
				local kn, an, front = hinge(hip, sole * V(0, L.ankle, 0), L.thigh, L.shin, cf:VectorToWorldSpace(V(x * 0.25, 0.15, -1)))
				J["t" .. k], J["s" .. k] = CFrame.lookAt(hip, kn, front), CFrame.lookAt(kn, an, front)
				J["o" .. k] = CFrame.new(an) * sole.Rotation * CFrame.new(0, -L.ankle, 0)
			end
			for i, e in set do cfs[i] = J[e.joint] * e.at end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		self.Away()
		return self
	end

	------------------------------------------------------------------ Q: rock
	function scenes.FistGameRock(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, -8, 36)
		local hit = c.data.HitAt
		local lamp, light = lantern(c, hex("FFE2AE"))
		local zap = sparks(c, 8)
		-- hoops that close in on the fist, one after the other, and flames that hold on to it
		local m = inked(c, "RockAura", hex("8A4A08"))
		local loops, licks = {}, {}
		for i = 1, 4 do loops[i] = solid(m, "ring", i % 2 == 0 and GOLD or AMBER) end
		for i = 1, 5 do licks[i] = solid(m, "flame", i % 3 == 0 and PALE or i % 3 == 1 and AMBER or GOLD, 0.12) end
		local rb, fb = loops[1].Size, licks[1].Size
		local function aura(t: number, power: number, stream: Vector3)
			local h = c.rig:HandWorld().Position
			for i, q in loops do
				local z = (t * 2.6 + i / 4) % 1
				local d = lerp(1.75, 0.42, inn(z, 1.6)) * S * power
				if power < 0.05 then q.CFrame = AWAY continue end
				q.Size = V(rb.X * d * 0.5, 0.06 + 0.12 * z, rb.Z * d * 0.5)
				q.CFrame = CFrame.new(h) * A(i * 1.3 + t * 3, i * 0.9, t * 5 + i)
			end
			for i, q in licks do
				if power < 0.05 then q.CFrame = AWAY continue end
				local a = i / 5 * pi * 2 + t * 9
				local w, tall = 0.34 * S * power, (0.75 + 0.25 * sin(t * 23 + i * 2)) * S * power
				local cf = along(h, stream)
				q.Size = V(w, tall, w * 0.5) * fb * 0.5
				q.CFrame = cf * A(0, a, 0) * CFrame.new(0.26 * S * power, tall * 0.4, 0) * A(0, 0, -0.18)
			end
			zap(t, power * 0.8, 0.1, function(i)
				local a = i * 0.8 + floor(t * 16) * 0.9
				local o = V(cos(a), sin(a), sin(a * 1.7) * 0.7)
				return h + o * 0.42 * S, h + V(cos(a + 0.7), sin(a + 0.7), sin(a) * 0.7) * (0.8 + 0.3 * power) * S
			end)
		end
		local mid = V(0, 1.645 * S, 0)
		local yaw0, yaw1 = pi + 1.2, pi * 2
		run(c, 0.55, function(k, dt, t) -- "First comes rock..." down into the stance, fist back at the hip
			local e = out(k * 1.5)
			face(p, k < 0.35 and "Shut" or "Open", k < 0.35 and "Smirk" or "Grin")
			local lean = rad(-7 * e)
			p.cf = body(pos, yaw0, S, -0.34 * S * e, lean)
			plant(p, 0.42 + 0.34 * e, 0.36 * e, 0.34 * e, lean)
			p.rh = reach(1.28, -0.3, -0.25):Lerp(reach(1.36, -0.32, 0.5, -10), e)
			p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-0.55, 0.12, -1.42, 20, -20), e)
			p.fist = 1 + 0.35 * smooth(k)
			aura(t, smooth(seg(k, 0.12, 0.8)), V(0, 1, 0))
			if c.once("hum") then FX.Sound("charge", 1.1, 1) end
			if k > 0.2 and every(t, dt, 9) then hoop(pos + V(0, 0.25, 0), 4.2, 1.2, floor(t * 9) % 2 == 0 and AMBER or PALE, 0.3) end
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(6, 5, 6)), 0.12 + 0.25 * k
			cam(pos + mid + V(6.6 - 0.8 * k, -0.4, 8.2 - 1.2 * k), pos + mid + V(-0.1, -0.35, 0), 47, -4)
		end)
		local eye, look = pos + V(12.5, 3.6, -1.5), pos + V(0, 3, -4.2)
		run(c, hit, function(k, dt, t) -- a breath, a step, and everything he has goes down one straight line
			local coil, go = out(k * 2.4), inn(seg(k, 0.5, 0.94), 2)
			face(p, "Open", go > 0 and "Open" or "Grin")
			local lean = rad(lerp(-7 + 9 * coil, -20, go))
			local turn = lerp(yaw0 - 0.2 * coil, yaw1 + 0.22, go)
			p.cf = body(pos + V(0, 0, -2.4 * go), turn, S, lerp(-0.4, -0.22, go) * S + 0.35 * S * sin(seg(k, 0.5, 0.94) * pi), lean)
			plant(p, lerp(0.76, 0.5, go), lerp(0.36, 0.72, go), lerp(0.4, 0.22, go), lean)
			p.rh = reach(1.4, -0.3, 0.62 + 0.12 * coil, -10):Lerp(reach(0.32, 0.5, -2.8), go)
			p.lh = reach(-0.55, 0.12, -1.42, 20, -20):Lerp(reach(-1.32, -0.25, 0.72), go)
			p.fist, p.armWidth = 1.35 + 0.15 * coil + 0.35 * go, 0.13 + 0.05 * go
			aura(t, 1 + 0.2 * coil, go > 0.2 and V(0, 0.25, 1) or V(0, 1, 0))
			if k > 0.12 and c.once("glint") then
				spark(c.rig:HandWorld().Position + V(0.8, 0.8, 0.8), 2, WHITE); FX.Sound("tick", 1.5, 1.2)
			end
			if go > 0 and c.once("go") then
				FX.Sound("swing", 0.7, 1.4); FX.SpeedLines(0.3, PALE)
				FX.Puffs(pos + V(0, 0.4, 1.4), 6, 5, 1.1, DUST, 0.5, 1.2); hoop(pos + V(0, 0.3, 0.6), 1, 7, DUST, 0.35)
			end
			light.Brightness = 0.35
			local e = smooth(seg(k, 0.34, 0.86))
			cam((pos + mid + V(5.8, -0.4, 7)):Lerp(eye, e), (pos + mid + V(-0.1, -0.35, 0)):Lerp(look, e), lerp(47, 58, e), lerp(-4, 4, e))
		end)
		local fist = c.rig:HandWorld().Position
		CameraRig.Hit(1.5); FX.ImpactFrame(AMBER); FX.Shake(1.9)
		FX.Sound("punch", 0.7, 1.5); FX.Sound("boom", 0.8, 1.2)
		for i = 0, 3 do hoop(across(fist - V(0, 0, 1.2 + i * 2.3), V(0, 0, -1)), 0.6 + i * 0.5, 3 + i * 1.7, i % 3 == 0 and WHITE or i % 3 == 1 and AMBER or GOLD, 0.3 + i * 0.05) end
		spark(fist - V(0, 0, 1), 4.4, PALE)
		-- the cone: blades of air thrown forward off the knuckles
		local coneInk = inked(c, "RockCone", hex("8A4A08"))
		local cone = {}
		for i = 1, 16 do cone[i] = { p = solid(coneInk, "spike", i % 4 == 0 and WHITE or i % 4 == 1 and EMBER or i % 4 == 2 and AMBER or GOLD), a = i * 2.4, w = 0.12 + (i % 4) * 0.13, l = rng:NextNumber(0.7, 1.15) } end
		watch(c, function(k, t)
			local T = t - hit
			local e, thin = out(T / 0.16), 1 - inn(seg(T, 0.08, 0.32), 1.5)
			for _, q in cone do
				if thin <= 0.02 then q.p.CFrame = AWAY continue end
				local d = V(cos(q.a) * q.w, sin(q.a) * q.w, -1).Unit
				local len = 11 * q.l * e + 0.1
				q.p.Size = V(1.1 * thin + 0.02, len, 1.1 * thin + 0.02)
				q.p.CFrame = along(fist + d * (0.6 + 5 * seg(T, 0.05, 0.32) + len * 0.45), d)
			end
			local calm = smooth(seg(k, 0.4, 0.95))
			face(p, "Open", calm > 0.4 and "Smirk" or "Open")
			local lean = rad(-20 * (1 - calm))
			p.cf = body(pos + V(0, 0, -2.4 * (1 - calm)), 0.22 * (1 - calm), S, -0.22 * S * (1 - calm), lean)
			plant(p, 0.5 - 0.08 * calm, 0.72 * (1 - calm), 0.22 * (1 - calm), lean)
			p.rh, p.lh = reach(0.32, 0.5, -2.8):Lerp(reach(1.28, -0.3, -0.25), calm), reach(-1.32, -0.25, 0.72):Lerp(reach(-1.28, -0.3, -0.25), calm)
			p.fist, p.armWidth = lerp(1.85, 1, calm), lerp(0.18, 0.13, calm)
			aura(t, 1.2 * (1 - seg(k, 0.1, 0.55)), V(0, 0.25, 1))
			light.Brightness = 0.35 * (1 - k)
			if c.once("dust") then FX.Puffs(V(fist.X, pos.Y + 0.4, fist.Z - 1), 6, 7, 0.9, DUST, 0.5, 0.8); chunks(V(fist.X, pos.Y + 0.3, fist.Z), 7, 10, ROAD) end
			settle(seg(k, 0.3, 1), eye, look, 58, 4)
		end)
	end

	------------------------------------------------------------------ E: scissors
	function scenes.FistGameScissors(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, -8, 36)
		local hit = c.data.HitAt
		local lamp, light = lantern(c, hex("FFE9C0"))
		local zap = sparks(c, 6)
		local RIM = hex("8A4A08")
		-- the blade: a long gold edge with a white core showing on both faces
		local bladeInk = inked(c, "ScissorBlade", RIM)
		local edge, core, guard = solid(bladeInk, "spike", GOLD), solid(bladeInk, "spike", WHITE), solid(bladeInk, "spike", AMBER)
		local function blade(len: number, wide: number)
			if len < 0.05 or wide < 0.03 then
				edge.CFrame, core.CFrame, guard.CFrame = AWAY, AWAY, AWAY
				return
			end
			local h = c.rig:HandWorld()
			local axis, lens = h.LookVector, CameraRig.Override
			local see = lens and lens.Position - h.Position or V(0, 0, 1)
			local right = axis:Cross(see)
			right = right.Magnitude > 0.01 and right.Unit or h.RightVector
			local tip = CFrame.fromMatrix(h.Position + axis * 0.3 * S, right, axis)
			edge.Size, core.Size, guard.Size = V(1.05 * wide, len, 0.16), V(0.46 * wide, len * 0.9, 0.3), V(1.7 * wide, len * 0.2, 0.22)
			edge.CFrame, core.CFrame, guard.CFrame = tip * CFrame.new(0, len * 0.46, 0), tip * CFrame.new(0, len * 0.42, 0), tip * CFrame.new(0, len * 0.08, 0)
		end
		local function point(at: Vector3, dir: Vector3): CFrame -- the hand, with its fingers along dir
			return CFrame.lookAt(at, at + dir)
		end
		-- what a slash leaves in the air: a long lens, gold with a white heart
		local cutInk = inked(c, "ScissorX", RIM)
		local cuts = {}
		for i = 1, 2 do
			cuts[i] = {}
			for j, l in { { AMBER, 1.5, 1, 0.2 }, { GOLD, 1, 0.94, 0.34 }, { WHITE, 0.45, 0.86, 0.5 } } do
				for way = -1, 1, 2 do table.insert(cuts[i], { p = solid(cutInk, "spike", l[1] :: Color3), w = l[2], l = l[3], d = l[4], way = way }) end
				local _ = j
			end
		end
		local function gash(i: number, at: CFrame, half: number, grow: number, wide: number) -- grow runs from one end to the other
			for _, q in cuts[i] do
				local len = half * q.l * (q.way == 1 and clamp(grow * 2, 0, 1) or clamp(grow * 2 - 1, 0, 1))
				if len < 0.1 or wide < 0.03 then q.p.CFrame = AWAY continue end
				q.p.Size = V(q.w * wide, len, q.d)
				q.p.CFrame = at * A(0, 0, (i == 1 and -1 or 1) * rad(48)) * A(0, 0, q.way == 1 and 0 or pi) * CFrame.new(0, len * 0.42, 0)
			end
		end
		local mid = V(0, 1.645 * S, 0)
		local yaw0 = pi + 0.45
		local LONG = 3.1 * S
		local READY, READYDIR = V(1.18, 0.3, -1.1), V(0.8, 0.95, -0.2)
		run(c, 0.55, function(k, dt, t) -- "...then scissors": two fingers, and an edge as long as he is wide
			local e = out(k * 1.8)
			local on = out(seg(k, 0.36, 0.72))
			face(p, k < 0.3 and "Shut" or "Open", on > 0 and "Grin" or "Smirk")
			p.point = true
			local lean = rad(-5 * e)
			p.cf = body(pos, yaw0, S, -0.16 * S * e, lean)
			plant(p, 0.42 + 0.2 * e, -0.22 * e, 0.16 * e, lean)
			p.rh = point(V(1.28, -0.3, -0.25):Lerp(READY, e), V(0, 0, -1):Lerp(READYDIR, e))
			p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-1.12, -0.25, 0.42), e)
			blade(LONG * on, 1 + 0.6 * sin(on * pi))
			local h = c.rig:HandWorld()
			if on > 0 and c.once("lit") then
				spark(h.Position + V(0, 0.8, 0.8), 2.6, WHITE); FX.Sound("steel", 1.1, 1.4); FX.Sound("energyBlast", 1.5, 0.6); FX.Shake(0.5)
				hoop(across(h.Position, h.LookVector), 0.4, 2.6, GOLD, 0.3); FX.Burst(h.Position, "spark", 12, WHITE, GOLD, 18, 0.7, 0.35)
			end
			zap(t, on * 0.7, 0.08, function(i)
				local a = h * V(0.35 * cos(i * 2 + t * 9), 0.35 * sin(i * 2 + t * 9), -0.4 * S - i * LONG / 9)
				return a, a + h.LookVector * 1.1 + V(0.2, 0, 0.3)
			end)
			if k < 0.4 and every(t, dt, 14) then hoop(across(h.Position, h.LookVector), 2, 0.4, PALE, 0.2) end
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(4, 6, 7)), 0.12 + 0.2 * on
			cam(pos + mid + V(3.4 - 0.6 * k, -1.1, 13.4 - 1.2 * k), pos + mid + V(-1.6, 1.7, 0), 52, 4)
		end)
		local front = CFrame.new(pos + V(1, 7, -6))
		local eye, look = pos + V(9.5, 6.4, 13.5), pos + V(0.6, 5, -5)
		-- one diagonal down each way. a, b = where the hand and the edge start and stop
		local STROKE = {
			{ V(1.35, 1.15, -0.5), V(0.75, 1, -0.1), V(-0.85, -0.5, -1.35), V(-0.85, -0.7, -0.6) },
			{ V(-0.9, 1.1, -0.9), V(-0.8, 1, -0.1), V(1.4, -0.55, -0.9), V(0.85, -0.7, -0.6) },
		}
		local function stroke(i: number, e: number): CFrame
			local s = STROKE[i]
			return point(s[1]:Lerp(s[3], e) + V(0, 0, -0.7 * sin(e * pi)), s[2]:Lerp(s[4], e) + V(0, 0, -1.3 * sin(e * pi)))
		end
		run(c, hit, function(k, _, t)
			face(p, "Open", k > 0.24 and "Open" or "Grin")
			p.point = true
			local first, second = smooth(seg(k, 0.3, 0.5)), smooth(seg(k, 0.68, 0.88))
			local lift = smooth(seg(k, 0.5, 0.68))
			local turn = out(seg(k, 0, 0.26))
			local swing = second > 0 and lerp(0.5, -0.55, second) or lerp(-0.45, 0.5, first)
			local lean = rad(-12 - 8 * math.max(first * (1 - lift), second))
			p.cf = body(pos, lerp(yaw0, pi * 2, turn) + swing * turn, S, (-0.16 + 0.3 * sin(first * pi) + 0.45 * sin(second * pi)) * S, lean)
			plant(p, 0.62, first > 0.5 and second < 0.5 and -0.4 or 0.4, 0.16, lean)
			p.rh = k < 0.3 and point(READY, READYDIR):Lerp(stroke(1, 0), smooth(seg(k, 0, 0.26)))
				or k < 0.5 and stroke(1, first) or k < 0.68 and stroke(1, 1):Lerp(stroke(2, 0), lift) or stroke(2, second)
			p.lh = reach(-1.25, -0.1, 0.55 - 0.3 * swing)
			blade(LONG, 1 + 0.35 * sin(first * pi) + 0.35 * sin(second * pi))
			zap(t, 0)
			gash(1, front, 9, seg(k, 0.36, 0.5), 1.15)
			gash(2, front * CFrame.new(0, 0, -0.3), 9, seg(k, 0.74, 0.88), 1.15)
			if k > 0.33 and c.once("one") then FX.Sound("slash", 1.15, 1.4); FX.Shake(0.8); FX.SpeedLines(0.14, PALE); FX.Burst(front.Position, "spark", 9, WHITE, GOLD, 30, 0.8, 0.3) end
			if k > 0.71 and c.once("two") then FX.Sound("slash", 0.9, 1.6); FX.Shake(1); FX.SpeedLines(0.16, PALE); FX.Burst(front.Position, "spark", 9, WHITE, GOLD, 30, 0.8, 0.3) end
			light.Brightness = 0.35
			local e = smooth(seg(k, 0, 0.28))
			cam((pos + mid + V(2.8, -1.1, 12.2)):Lerp(eye, e), (pos + mid + V(-1.6, 1.7, 0)):Lerp(look, e), lerp(52, 62, e), lerp(4, -4, e))
		end)
		-- the X leaves for the middle of the street, where HeroPowers cuts
		CameraRig.Hit(1.2); FX.ImpactFrame(GOLD); FX.Shake(1.8)
		FX.Sound("cleave", 0.9, 1.5); FX.Sound("boom", 1.1, 0.8)
		spark(front.Position, 5, WHITE); hoop(across(front.Position, V(0, 0, -1)), 1, 8, GOLD, 0.35); hoop(pos + V(0, 0.3, -2), 1, 9, DUST, 0.4)
		local target = pos:Lerp(V(BOSS.X, FLOOR, BOSS.Z + 5), 0.52)
		target = V(target.X, FLOOR + 4, target.Z)
		watch(c, function(k, t)
			local T = t - hit
			local fly, thin = inn(seg(T, 0, 0.1), 1.5), 1 - smooth(seg(T, 0.1, 0.28))
			for i = 1, 2 do gash(i, CFrame.new(front.Position:Lerp(target, fly) - V(0, 0, i * 0.3)), 9 + 2 * fly, 1, 1.35 * thin) end
			local calm = smooth(seg(k, 0.35, 0.95))
			face(p, "Open", "Smirk")
			p.point = calm < 0.5
			local lean = rad(-20 * (1 - calm))
			p.cf = body(pos, -0.55 * (1 - calm), S, -0.16 * S * (1 - calm), lean)
			plant(p, lerp(0.62, 0.42, calm), 0.4 * (1 - calm), 0.16 * (1 - calm), lean)
			p.rh, p.lh = stroke(2, 1):Lerp(reach(1.28, -0.3, -0.25), calm), reach(-1.25, -0.1, 0.7):Lerp(reach(-1.28, -0.3, -0.25), calm)
			local gone = seg(k, 0.12, 0.5)
			if gone > 0 and c.once("off") then
				local h = c.rig:HandWorld()
				for i = 1, 3 do FX.Burst(h * V(0, 0, -0.4 * S - i * LONG * 0.28), "spark", 5, WHITE, GOLD, 9, 0.6, 0.35) end
			end
			blade(LONG * (1 - 0.25 * gone), 1 - inn(gone, 1.5))
			light.Brightness = 0.35 * (1 - k)
			settle(seg(k, 0.3, 1), eye, look, 62, -4)
		end)
	end

	------------------------------------------------------------------ R: paper
	function scenes.FistGamePaper(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 9, 10, 16)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local side = pos.X > 0 and -1 or 1
		local clear = clearing(c)
		clear(true)
		local lampA, lightA = lantern(c, hex("FFE6B4"))
		local lampB, lightB = lantern(c, hex("FFE6B4"))
		local zap = sparks(c, 10)
		local split = cracks(c, G, 11, 13)
		local aura = sheets(c)
		local ball = sphere(c)
		-- the wind: two spinning ribbons, low and dirty at first
		local gust = {}
		for i = 1, 2 do gust[i] = solid(keep(c, Instance.new("Model")), "swirl", i == 1 and GLOOM or hex("A8691C"), 0.3) end
		for _, q in gust do (q.Parent :: any).Parent = FX.Folder end
		local gb = gust[1].Size
		local function whirl(r: number, h: number, t: number, tint: number)
			for i, q in gust do
				if r < 0.05 then q.CFrame = AWAY continue end
				local z = r * (i == 1 and 1 or 0.74)
				q.Color = (i == 1 and GLOOM or hex("A8691C")):Lerp(i == 1 and AMBER or PALE, tint)
				q.Size = V(gb.X * z * 0.5, h, gb.Z * z * 0.5)
				q.CFrame = CFrame.new(G + V(0, h * 0.5 + 0.1, 0)) * A(0, t * (i == 1 and -9 or -13) + i, 0)
			end
		end
		-- a mouth pressed shut
		local lip = keep(c, Instance.new("Model"))
		lip.Name, lip.Parent = "ShutMouth", FX.Folder
		local lips = {}
		for i = 1, 2 do lips[i] = solid(lip, "box", hex("5A3320")) end
		FX.Mood(hex("C88A3A"), -0.32, 0.3, -0.25)
		local man: any
		local mid = V(0, 1.645 * S, 0)

		-- 1. a boy who has stopped smiling
		run(c, 1.0, function(k, dt, t)
			if k > 0.3 and c.once("grown") then man = awakened(c) end -- built while nobody is looking
			local e, shake = smooth(seg(k, 0, 0.5)), sin(t * 57) * 0.012 * k
			local lean = rad(-10 - 9 * e)
			face(p, "Shut", "Shut") -- no such mouth: the lips below stand in for it
			p.cf = body(pos, side * 0.1 + shake, S, 0, lean)
			plant(p, 0.42, 0, 0, lean)
			p.rh, p.lh, p.fist = reach(1.3, -0.62, -0.05 + shake * 2, -12), reach(-1.3, -0.62, -0.05 - shake * 2, -12), 1.1
			local q = c.rig.drawn or p
			for i, l in lips do
				l.Size = V(0.17, 0.042, 0.04) * S
				l.CFrame = q.cf * CFrame.new((i == 1 and 1 or -1) * 0.07 * S, -0.27 * S, -1.075 * S) * A(0, 0, (i == 1 and -1 or 1) * 0.3)
			end
			split(0.75 * smooth(seg(k, 0.12, 1)), 0.45 + 0.35 * k)
			whirl(lerp(3.2, 6, k), lerp(0.8, 2.6, k), t, 0)
			zap(t, 0.5 * k, 0.1, function(i)
				local a = i * 0.63 + floor(t * 16) * 0.8
				return G + V(cos(a) * 2.4, 0.2, sin(a) * 2.4), G + V(cos(a + 0.3) * 3.6, 1.2 + i % 3, sin(a + 0.3) * 3.6)
			end)
			if every(t, dt, 6) then
				hoop(G + V(0, 0.3, 0), 1.6, 8 + 5 * k, floor(t * 6) % 2 == 0 and GLOOM or hex("A8691C"), 0.5); FX.Sound("wind", 0.7 + k * 0.4, 0.6, 0.4); FX.Shake(0.2 + 0.5 * k)
			end
			if c.once("low") then FX.Sound("sub", 0.6, 1.2); FX.Sound("void", 0.6, 1, 0.9) end
			if k > 0.4 and c.once("crk") then FX.Sound("rock", 0.8, 1); chunks(G + V(0, 0.2, 0), 6, 6, ROAD) end
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * 5, 9, -9)), 0.2
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * -7, 13, 5)), 1.1
			cam(pos + mid + V(side * lerp(-3.2, -1.4, smooth(k)), lerp(0.4, -1.5, smooth(k)), -12.6 + 2 * k), pos + mid + V(0, -0.45, 0), lerp(44, 41, k), side * lerp(-5, 2, k))
		end)
		for _, l in lips do l.CFrame = AWAY end

		-- 2. everything he will ever have, all at once
		local tower = inked(c, "AuraPillar", hex("8A4A08"))
		local tubes = {}
		for i, l in { { AMBER, 0.45 }, { GOLD, 0.25 }, { hex("FFFBEA"), 0 } } do tubes[i] = solid(tower, "tube", l[1] :: Color3, l[2] :: number) end
		local function pillar(r: number, h: number, t: number)
			for i, q in tubes do
				local z = r * (1.25 - i * 0.25) * (1 + 0.06 * sin(t * 40 + i * 2))
				if z < 0.08 then q.CFrame = AWAY continue end
				q.Size, q.CFrame = V(h, z * 2, z * 2), CFrame.new(G + V(0, h / 2, 0)) * A(0, 0, pi / 2)
			end
		end
		local base = CFrame.new(G) * A(0, side * -0.14, 0)
		local RISE = pose({ drop = 0.7, lean = rad(-20), nod = rad(-26), rh = V(1.9, 5.0, -1.5), lh = V(-1.9, 5.0, -1.5), rf = CFrame.new(1.15, 0, -0.2) * A(0, -0.25, 0), lf = CFrame.new(-1.15, 0, 0.2) * A(0, 0.25, 0) })
		local TALL = pose({ drop = 0.2, lean = rad(3), nod = rad(-9), rh = V(3.0, 5.0, -0.7), lh = V(-3.0, 5.0, -0.7), rf = RISE.rf, lf = RISE.lf })
		run(c, 2.2, function(k, dt, t)
			if c.once("strike") then
				CameraRig.Hit(1.2); FX.ImpactFrame(AMBER); FX.Shake(2.8); FX.Flash(PALE, 0.25, 0.25)
				FX.Sound("blastBig", 0.7, 1.7); FX.Sound("energyBlast", 0.6, 1.5); FX.Mood(hex("FFD08A"), -0.12, 0.35, 0)
				hoop(G + V(0, 0.35, 0), 2, 26, AMBER, 0.6); hoop(G + V(0, 0.6, 0), 1.5, 17, WHITE, 0.5)
				chunks(G + V(0, 0.4, 0), 14, 17, ROAD); FX.Puffs(G + V(0, 0.8, 4), 9, 12, 2, DUST, 0.8, 2)
			end
			-- the light swallows the boy and gives back somebody else
			local swell, open = out(seg(k, 0, 0.16)), smooth(seg(k, 0.26, 0.56))
			pillar(5.2 * swell * (1 - open), 90 * out(seg(k, 0, 0.12)), t)
			if swell < 0.9 then
				face(p, "Shut", "Open")
				p.cf = body(pos, 0, S, 0.6 * swell, rad(14)); p.rh, p.lh = reach(1.5, -0.2, 0.4), reach(-1.5, -0.2, 0.4)
			else
				p.cf = CFrame.new(G.X, -120, G.Z)
				local up = smooth(seg(k, 0.4, 0.9))
				man.Set(base * CFrame.new(sin(t * 60) * 0.03 * (1 - up), 0, 0), mix(RISE, TALL, up), t, 1.6)
			end
			split(1, 0.8 + 0.3 * swell)
			whirl(6 * (1 - open), 3, t, swell)
			aura(G, 7.5 * open, lerp(10, 29, open) * open, t)
			zap(t, 0.7, 0.2, function(i)
				local a = i * 0.63 + floor(t * 16) * 0.7
				local y = (i * 2.7 + floor(t * 16)) % 15
				return G + V(cos(a) * 4, y, sin(a) * 3), G + V(cos(a + 0.5) * 6, y + 2.4, sin(a + 0.5) * 4)
			end)
			if every(t, dt, 8) then
				hoop(G + V(0, 0.4, 0), 3, 17, floor(t * 8) % 3 == 0 and WHITE or AMBER, 0.45); FX.Shake(0.9); FX.Sound("wind", 1.1 + k * 0.3, 0.8, 0.3)
			end
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * 8, 8, -12)), 0.5
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * -9, 17, -9)), 0.45
			-- from his boots up to the end of his hair
			local tilt = smooth(seg(k, 0.36, 0.95))
			cam(G + V(side * lerp(4.5, 6.5, k), 1.4, lerp(-15, -21.5, smooth(k))), G + V(0, lerp(3.2, 12.2, tilt), 0), lerp(52, 66, tilt), side * lerp(8, -4, k))
		end)
		pillar(0, 1, 0)

		-- 3. the arm goes back, and the street gives way under it
		local COIL = pose({ drop = 1.0, lean = rad(5), twist = -0.95, nod = rad(-6), rh = V(3.1, 6.9, 2.2), lh = V(-0.7, 6.9, -3.2), curlR = 0.45, curlL = 0.25, rf = CFrame.new(1.35, 0, 1.7) * A(0, -0.6, 0), lf = CFrame.new(-1.1, 0, -1.7) * A(0, 0.05, 0) })
		local WOUND = pose({ drop = 1.35, lean = rad(9), twist = -1.2, nod = rad(-9), jaw = rad(6), rh = V(2.8, 7.0, 3.0), lh = V(-0.4, 6.7, -3.3), curlR = 0.4, curlL = 0.3, rf = COIL.rf, lf = COIL.lf })
		local PUSH = pose({ drop = 1.25, lean = rad(-15), twist = 0.75, nod = rad(5), jaw = rad(26), rh = V(0.75, 7.0, -4.6), lh = V(-2.9, 5.0, 1.6), curlR = 0.12, palm = 1, rf = CFrame.new(1.2, 0, 2.4) * A(0, -0.4, 0), lf = CFrame.new(-1.15, 0, -2.2) })
		local turned = CFrame.new(G)
		local function cup(): Vector3 -- where the ball sits while the arm is back
			return man.joints.hR.Position + V(0.5, 1.5, -0.3)
		end
		run(c, 3.2, function(k, dt, t)
			local e = smooth(seg(k, 0, 0.42))
			man.Set(turned * CFrame.new(sin(t * 58) * 0.03 * k, 0, 0), mix(mix(TALL, COIL, e), WOUND, smooth(seg(k, 0.45, 1))), t, 1.9)
			ball(cup(), 5 * out(seg(k, 0.18, 0.9), 2), t)
			split(1, 1.1 + 0.6 * k)
			whirl(0, 1, t, 1)
			aura(G, 7.5, 27, t)
			local o = cup()
			zap(t, seg(k, 0.15, 0.4), 0.16, function(i) -- arcs running into the ball
				local a = i * 1.7 + floor(t * 16) * 0.9
				local d = V(cos(a), sin(a * 1.3), sin(a))
				return o + d * (4.4 + i % 3), o + d * 2
			end)
			if c.once("draw") then FX.Sound("charge", 0.7, 1.5); FX.Sound("void", 0.9, 1.2, 0.9) end
			if every(t, dt, 9) then
				local n = floor(t * 9)
				hoop(G + V(0, 0.4, 0), 2, 20, n % 3 == 0 and WHITE or n % 3 == 1 and AMBER or PALE, 0.42)
				if n % 2 == 0 then cel(FX.Ring(G + V(0, 5, 0), 4, 15, PALE, 0.36)) end
				FX.Shake(0.7 + 0.8 * k); FX.Sound("wind", 1 + k * 0.6, 0.7, 0.3)
			end
			if every(t, dt, 3) then chunks(G + V(0, 0.3, 0), 6, 13, ROAD); FX.Sound("rock", 0.9, 0.9); FX.Puffs(G + V(0, 0.5, 0), 6, 11, 0.8, DUST, 0.5, 1) end
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(10, 9, -10)), 0.5
			lampB.CFrame, lightB.Brightness = CFrame.new(o + V(2, 1, -3)), 0.5 * k
			cam(G + V(lerp(13.5, 11.5, k), lerp(4.2, 3.2, k), lerp(-10.5, -9, k)), G + V(1.1, 7.2, 0.4), 60, lerp(6, 1, k))
		end)

		-- 4. paper
		local eye4, look4 = G + V(6.2, 4.2, -16), G + V(0.9, 7, 0)
		run(c, hit, function(k, _, t)
			local go = inn(seg(k, 0.42, 0.92), 2)
			man.Set(turned * CFrame.new(0, 0, -1.6 * go), mix(WOUND, PUSH, go), t, 2)
			local hand = man.joints.hR.Position
			ball((hand + V(0.5, 1.5, -0.3)):Lerp(hand + V(0, 0.4, -2.9), go), 5 - 0.8 * go, t)
			split(1, 1.7); aura(G, 7.5, 27, t); zap(t, 0)
			if go > 0 and c.once("go") then FX.Sound("swing", 0.5, 1.7); FX.SpeedLines(hit - t + 0.2, PALE); FX.Shake(1.4) end
			lampA.CFrame, lampB.CFrame = CFrame.new(G + V(9, 9, -12)), CFrame.new(hand + V(3, 1, -4))
			lightA.Brightness, lightB.Brightness = 0.5, 0.45
			cam((G + V(11.5, 3.2, -9)):Lerp(eye4, smooth(seg(k, 0, 0.45))), (G + V(1.1, 7.2, 0.4)):Lerp(look4, seg(k, 0, 0.45)), lerp(60, 66, go), lerp(1, 7, go))
		end)
		local palm = man.joints.hR.Position + V(0, 0.4, -2.9)
		CameraRig.Hit(1.6); FX.ImpactFrame(AMBER); FX.Flash(PALE, 0.3, 0.2); FX.Shake(3)
		FX.Sound("blastBig", 0.6, 1.9); FX.Sound("energyBlast", 0.5, 1.6)
		for i = 0, 2 do hoop(across(palm + V(0, 0, 1.5 - i * 2), V(0, 0, -1)), 2, 7 + i * 3, i == 1 and WHITE or AMBER, 0.34 + i * 0.05) end

		-- 5. down the street in a quarter of a second (that is when HeroPowers sets off the blast), then up and out
		local goal = V(BOSS.X, FLOOR + 7, BOSS.Z + 5)
		local FLY = 0.24
		local wake = inked(c, "OrbWake", hex("8A4A08"))
		local tails = {}
		for i, l in { { AMBER, 0.35, 3.4 }, { PALE, 0, 1.5 } } do tails[i] = { p = solid(wake, "tube", l[1] :: Color3, l[2] :: number), w = l[3] :: number } end
		local eye5, look5 = G + V(13, 11.5, 21), V(0, FLOOR + 7, -20)
		local rung = 0
		watch(c, function(_, t)
			local T = t - hit
			local k = seg(T, 0, FLY)
			local at = palm:Lerp(goal, k)
			ball(at, T < FLY + 0.02 and lerp(5, 9, k) or 0, t)
			local thin = 1 - smooth(seg(T, 0.12, 0.5))
			local len = (at - palm).Magnitude
			for i, q in tails do
				if thin < 0.02 or len < 0.2 then q.p.CFrame = AWAY continue end
				local w = q.w * thin
				q.p.Size, q.p.CFrame = V(len, w, w), CFrame.lookAt((palm + at) / 2, at) * A(0, pi / 2, 0) * CFrame.new(0, i * 0.01, 0)
			end
			while rung < 6 and k * 6 > rung do -- sonic hoops it punches through
				rung += 1
				hoop(across(palm:Lerp(goal, rung / 6.5), goal - palm), 3, 6.5 + rung * 0.9, rung % 2 == 0 and WHITE or AMBER, 0.4 + rung * 0.02)
				local z = palm:Lerp(goal, rung / 6.5)
				FX.Puffs(V(z.X, FLOOR + 0.6, z.Z), 4, 6, 1.6, DUST, 0.6, 2.4)
			end
			if k >= 1 and c.once("slam") then
				CameraRig.Hit(1.4); FX.Shake(3); FX.Sound("boom", 0.4, 2); FX.Sound("sub", 0.5, 1.6)
			end
			-- the grown-up holds the follow-through, then goes the way he came
			local gone = smooth(seg(T, 0.46, 0.72))
			if gone < 1 then
				man.Set(turned * CFrame.new(0, 0, -1.6), PUSH, t, 2 * (1 - gone))
				if gone > 0 then man.Fade(gone) end
			elseif c.once("away") then
				man.Away()
			end
			if gone > 0 and c.once("puff") then for y = 0, 3 do FX.Puffs(G + V(0, 1 + y * 4.5, 0), 4, 3.4, 1.4, y % 2 == 1 and PALE or DUST, 0.36, 2) end end
			aura(G, 0, 0, t)
			split(1, 1.7 * (1 - smooth(seg(T, 0.6, 1.1))))
			lampA.CFrame, lampB.CFrame = CFrame.new(G + V(10, 12, 10)), CFrame.new(goal + V(0, 8, 12))
			lightA.Brightness, lightB.Brightness = 0.4 * (1 - seg(T, 0.3, 1)), 0.9 * seg(T, 0.2, 0.26) * (1 - seg(T, 0.4, 1))
			-- the boy is back where the ball is by the time the lens is up high
			p.scale, p.fist = small, 1
			face(p, "Open", "Smirk")
			local back = T > 0.6
			p.cf = back and body(home, 0, small) or CFrame.new(home.X, -120, home.Z)
			plant(p, 0.42, 0, 0, 0)
			p.rh, p.lh = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
			if back and c.once("unpark") then clear(false) end
			settle(seg(T, 0.42, last - hit - 0.05), eye5, look5, 62, -4)
		end)
	end

	return scenes
end
