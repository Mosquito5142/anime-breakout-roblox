--!strict
-- Wall Scouts. The Roaring Wall Breaker: LightningGiantForm, Hardening and ColossusMarch.
-- Everything here is painted, never lit: gold bolts with an ink rim, tan crystal, SmoothPlastic only.
-- The giants are bodies of their own (see `giant`), never the hero blown up.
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
local WHITE, EDGE = Color3.new(1, 1, 1), hex("1A0F0A")
local GOLD, PALE, AMBER, BLOOD = hex("F5D64A"), hex("FFF6CF"), hex("D99A1C"), hex("C4242A")
local TAN, BONE, SPLIT = hex("C9A27E"), hex("E8DFD0"), hex("2A1C16")
local STEAM, DUST, STONE, STONE2 = hex("FFFAEE"), hex("D8C8B4"), hex("85796A"), hex("6C6256")
local AWAY = CFrame.new(0, -120, 0)
local LANES = { -16, 0, 16 } -- where HeroPowers lets the colossi walk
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
	local function inked(c: any, name: string, rim: Color3): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, rim, 0, Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- ball = a sphere that stretches, tube = along X, box, spike = a kit crystal, tip up (+Y), ring = flat (normal +Y)
	local MESH: { [string]: string } = { spike = "IceSpike", ring = "FX_Ring" }
	local function solid(m: Instance, shape: string, color: Color3): any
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
		q.Transparency, q.Color, q.CFrame = 0, color, AWAY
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
		local lamp = solid(FX.Folder, "box", color)
		keep(c, lamp)
		lamp.Transparency, lamp.Size = 1, V(0.2, 0.2, 0.2)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = color, 60, 0, lamp
		return lamp, light
	end
	-- steam that keeps rolling off a place until its rate is nothing
	local function steam(c: any, size: number, speed: number): (Vector3, Vector3, number) -> ()
		local hub = solid(FX.Folder, "box", STEAM)
		keep(c, hub)
		hub.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(STEAM, hex("EADFC8"))
		e.LightEmission, e.LightInfluence, e.Rate = 0, 0.6, 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.45), NumberSequenceKeypoint.new(0.35, size), NumberSequenceKeypoint.new(1, size * 1.5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.78), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 1), NumberRange.new(speed * 0.6, speed), Vector2.new(22, 22)
		e.Rotation, e.RotSpeed, e.Drag = NumberRange.new(0, 360), NumberRange.new(-60, 60), 1
		e.Parent = hub
		return function(at: Vector3, area: Vector3, rate: number)
			hub.Size, hub.CFrame, e.Rate = area, CFrame.new(at), rate
		end
	end
	-- chunks of stone: thrown, bounced once, gone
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

	------------------------------------------------------------------ lightning, drawn with a pen
	-- small arcs, redrawn sixteen times a second. at(i) = where arc i starts and ends; power = how many of them show
	local function sparks(c: any, n: number): (number, number, number, ((number) -> (Vector3, Vector3))?) -> ()
		local m = inked(c, "GoldSparks", EDGE)
		local list: { any } = {}
		for i = 1, n do
			local b = { on = false, off = {}, p = {} } :: any
			for j = 1, 5 do b.p[j] = solid(m, "box", i % 3 == 0 and PALE or GOLD) end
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
					for j = 1, 4 do b.off[j] = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) end
				end
				if not b.on or power <= 0 or not at then
					for _, q in b.p do q.CFrame = AWAY end
					continue
				end
				local from, to = at(i)
				local len = (to - from).Magnitude
				local a = from
				for j, q in b.p do
					local e = from:Lerp(to, j / 5) + (j < 5 and b.off[j] * len * 0.19 or Vector3.zero)
					local w = width * (1.15 - 0.19 * j)
					local d = (e - a).Magnitude
					if d > 0.02 then q.Size, q.CFrame = V(w, w, d + w * 0.7), CFrame.lookAt((a + e) / 2, e) end
					a = e
				end
			end
		end
	end
	-- the big one: a zigzag slab with a pale heart and forks, always turned to the lens.
	-- (from, to, width, how far down it has come 0..1, time)
	local function thunder(c: any, n: number, forks: number): (Vector3, Vector3, number, number, number) -> ()
		local m = inked(c, "Thunder", hex("6B4208"))
		local skin, heart, limbs = {}, {}, {}
		for i = 1, n do skin[i], heart[i] = solid(m, "box", GOLD), solid(m, "box", PALE) end
		for f = 1, forks do
			limbs[f] = { p = {}, from = 1, way = 1, len = 1 } :: any
			for j = 1, 3 do limbs[f].p[j] = solid(m, "box", j == 1 and GOLD or f % 2 == 0 and GOLD or PALE) end
		end
		local pts: { Vector3 } = {}
		local last = -1
		local function strip(q: any, a: Vector3, b: Vector3, w: number, eye: Vector3, front: number)
			local d = (b - a).Magnitude
			if d < 0.03 or w < 0.03 then q.CFrame = AWAY return end
			q.Size, q.CFrame = V(w, 0.14, d + w * 0.75), CFrame.lookAt((a + b) / 2, b, eye - a) * CFrame.new(0, front, 0)
		end
		return function(a: Vector3, b: Vector3, w: number, k: number, t: number)
			if w < 0.05 or k <= 0 then
				for _, d in m:GetChildren() do
					if d:IsA("BasePart") then d.CFrame = AWAY end
				end
				return
			end
			local lens = CameraRig.Override
			local eye = lens and lens.Position or a + V(0, 0, 40)
			local dir = (b - a).Unit
			local flat = dir:Cross(eye - (a + b) / 2)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis
			local tick = floor(t * 14)
			if tick ~= last or #pts == 0 then
				last = tick
				local far = (b - a).Magnitude / n
				for i = 0, n do
					local kinkIt = i > 0 and i < n
					pts[i + 1] = V(kinkIt and (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.35, 1) or 0, kinkIt and rng:NextNumber(-0.25, 0.25) * far or 0, 0)
				end
				for f, l in limbs do
					l.from, l.way, l.len = rng:NextInteger(2, n - 1), f % 2 == 0 and 1 or -1, rng:NextNumber(0.6, 1.2)
				end
			end
			local function at(i: number): Vector3
				local o = pts[i + 1]
				return a:Lerp(b, i / n) + flat * o.X * w * 1.25 + dir * o.Y
			end
			for i = 1, n do
				local show = clamp(k * n - (i - 1), 0, 1)
				local p, q = at(i - 1), at(i)
				local z = show > 0 and w * (1.2 - 0.35 * i / n) or 0
				strip(skin[i], p, p:Lerp(q, show), z, eye, 0)
				strip(heart[i], p, p:Lerp(q, show), z * 0.42, eye, 0.22)
			end
			for _, l in limbs do
				local p = at(l.from)
				local on = k * n > l.from
				for j, q in l.p do
					local e = p + (flat * l.way * (j == 2 and 0.35 or 1.1) + dir * (j == 2 and 1.3 or 0.7)) * w * 1.9 * l.len
					strip(q, p, e, on and w * 0.42 * (1.15 - j * 0.3) or 0, eye, 0.1)
					p = e
				end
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
	local function over(eye: Vector3): Vector3
		return V(eye.X, math.max(eye.Y, ground(eye.X, eye.Z) + 1.6), eye.Z)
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
	-- a point on the skin of an arm: s = 0 shoulder .. 1 glove, a = angle round it. Second: which way is out
	local function arm(c: any, left: boolean, s: number, a: number, r: number): (Vector3, Vector3, Vector3)
		local q = c.rig.drawn or c.pose
		local from, to = q.cf * (V(left and -0.9 or 0.9, -0.12, -0.05) * q.scale), c.rig:HandWorld(left).Position
		local cf = CFrame.lookAt(from, to + V(0, 0.001, 0))
		local o = cf:VectorToWorldSpace(V(cos(a), sin(a), 0))
		return cf * V(0, 0, -(to - from).Magnitude * s) + o * r, o, cf.LookVector
	end

	------------------------------------------------------------------ giants
	-- A skeleton ten units tall with flesh hung on its joints: pelvis, chest, head, jaw and, per side (R / L),
	-- u = upper arm, f = forearm, h = hand, p / q = finger rows, t = thigh, s = shin, o = foot.
	-- Limb joints look down the limb (-Z) with +Y on the elbow or knee side.
	local REST = {
		drop = 0, lean = 0, twist = 0, nod = 0, turn = 0, jaw = 0, curl = 1.35,
		rh = V(2.3, 4.6, -0.5), lh = V(-2.3, 4.6, -0.5), rf = CFrame.new(0.95, 0, 0), lf = CFrame.new(-0.95, 0, 0),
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
	local function giant(c: any, name: string, s: number, L: any, flesh: (any) -> ()): any
		local m = inked(c, name, EDGE)
		local set: { any } = {}
		local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame)
			local q = solid(m, shape, color)
			q.Size = size * s
			table.insert(set, { p = q, joint = joint, at = CFrame.new(at.Position * s) * at.Rotation })
		end
		flesh({
			add = add,
			both = function(joint: string, shape: string, color: Color3, size: Vector3, at: Vector3, turn: ((number) -> CFrame)?) -- on both halves of a body part
				for x = -1, 1, 2 do add(joint, shape, color, size, CFrame.new(at * V(x, 1, 1)) * (turn and turn(x) or CFrame.identity)) end
			end,
			limb = function(joint: string, shape: string, color: Color3, size: Vector3, at: Vector3, turn: ((number) -> CFrame)?) -- on both arms or legs
				for x = -1, 1, 2 do add(joint .. (x > 0 and "R" or "L"), shape, color, size, CFrame.new(at * V(x, 1, 1)) * (turn and turn(x) or CFrame.identity)) end
			end,
			spike = function(joint: string, color: Color3, base: Vector3, dir: Vector3, len: number, w: number, d: number)
				add(joint, "spike", color, V(w, len, d), along(base + dir.Unit * len * 0.4, dir.Unit))
			end,
		})
		local self = { model = m, ink = m:FindFirstChildOfClass("Highlight"), joints = {} :: { [string]: CFrame }, s = s }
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
		function self.Set(cf: CFrame, q: any)
			if CameraRig.Held() and self.shown then return end -- the blow lands: it hangs with everybody else
			self.shown = true
			local J = self.joints
			J.pelvis = cf * CFrame.new(0, (L.hip - q.drop) * s, 0) * A(0, q.twist * 0.4, 0) * A(q.lean * 0.45, 0, 0)
			J.chest = J.pelvis * CFrame.new(0, L.torso * s, 0) * A(0, q.twist * 0.6, 0) * A(q.lean * 0.55, 0, 0)
			J.head = J.chest * CFrame.new(0, L.neck * s, -0.05 * s) * A(0, q.turn - q.twist * 0.8, 0) * A(q.nod - q.lean * 0.7, 0, 0)
			J.jaw = J.head * CFrame.new(0, 0.3 * s, 0.05 * s) * A(-q.jaw, 0, 0)
			for x = -1, 1, 2 do
				local k = x > 0 and "R" or "L"
				local sh = J.chest * (V(x * L.sx, L.sy, 0) * s)
				local el, hand, side = hinge(sh, cf * ((x > 0 and q.rh or q.lh) * s), L.upper * s, L.fore * s, cf:VectorToWorldSpace(V(x * 0.8, -0.5, 0.55)))
				J["u" .. k], J["f" .. k] = CFrame.lookAt(sh, el, side), CFrame.lookAt(el, hand, side)
				J["h" .. k] = CFrame.new(hand) * J["f" .. k].Rotation
				J["p" .. k] = J["h" .. k] * CFrame.new(0, 0, -0.5 * s) * A(-q.curl, 0, 0)
				J["q" .. k] = J["p" .. k] * CFrame.new(0, 0, -0.36 * s) * A(-q.curl * 1.1, 0, 0)
				local f: CFrame = x > 0 and q.rf or q.lf
				local sole = cf * CFrame.new(f.Position * s) * f.Rotation
				local hip = J.pelvis * (V(x * L.hx, 0, 0) * s)
				local kn, an, front = hinge(hip, sole * V(0, L.ankle * s, 0), L.thigh * s, L.shin * s, cf:VectorToWorldSpace(V(x * 0.25, 0.15, -1)))
				J["t" .. k], J["s" .. k] = CFrame.lookAt(hip, kn, front), CFrame.lookAt(kn, an, front)
				J["o" .. k] = CFrame.new(an) * sole.Rotation * CFrame.new(0, -L.ankle * s, 0)
			end
			for i, e in set do cfs[i] = J[e.joint] * e.at end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		self.Away()
		return self
	end
	local ALONG = function(_: number): CFrame return A(0, pi / 2, 0) end -- a tube laid down a limb

	-- fifteen studs of bare muscle, long white hair and far too many teeth
	local function assaultGiant(c: any): any
		local M, HI, SINEW, DEEP, HAIR, SHEEN = hex("7E3029"), hex("9A443A"), hex("C97363"), hex("4C1C18"), hex("E6ECF2"), hex("C3CEDB")
		local L = { hip = 4.62, torso = 1.8, neck = 1.55, sx = 1.5, sy = 0.82, upper = 1.75, fore = 1.7, hx = 0.55, thigh = 2.15, shin = 2.15, ankle = 0.45 }
		return giant(c, "AssaultGiant", 1.5, L, function(g: any)
			local add, both, limb, spike = g.add, g.both, g.limb, g.spike
			-- torso
			add("pelvis", "ball", M, V(1.9, 1.2, 1.3), CFrame.new(0, 0, 0))
			add("pelvis", "ball", DEEP, V(1.5, 2.1, 1.15), CFrame.new(0, 0.95, 0))
			both("pelvis", "ball", M, V(0.6, 1.6, 0.95), V(0.62, 0.95, 0.02), function(x) return A(0, 0, rad(-8 * x)) end)
			for i = 0, 3 do both("pelvis", "ball", i % 2 == 0 and HI or SINEW, V(0.5, 0.4, 0.3), V(0.27, 0.25 + i * 0.42, -0.5)) end
			for i = 0, 2 do both("pelvis", "tube", SINEW, V(0.6, 0.07, 0.07), V(0.72, 0.6 + i * 0.36, -0.42), function(x) return A(0, rad(38 * x), rad(32 * x)) end) end
			add("chest", "ball", M, V(2.7, 2.0, 1.6), CFrame.new(0, 0.3, 0.02))
			both("chest", "ball", DEEP, V(0.8, 1.6, 1.1), V(1.05, -0.05, 0.12))
			both("chest", "ball", HI, V(1.3, 0.95, 0.6), V(0.62, 0.48, -0.58), function(x) return A(0, 0, rad(12 * x)) end)
			for i = 0, 3 do both("chest", "tube", SINEW, V(1.0 - i * 0.06, 0.065, 0.065), V(0.62, 0.22 + i * 0.17, -0.865 + abs(i - 1.5) * 0.035), function(x) return A(0, rad(-7 * x), rad((-6 + i * 11) * x)) end) end
			add("chest", "box", DEEP, V(0.09, 0.95, 0.1), CFrame.new(0, 0.42, -0.83))
			for i = 0, 2 do both("chest", "tube", SINEW, V(0.7, 0.08, 0.08), V(0.92, -0.42 + i * 0.22, -0.56), function(x) return A(0, rad(-42 * x), rad(24 * x)) end) end
			both("chest", "ball", M, V(1.25, 0.7, 0.8), V(0.6, 1.0, 0.1), function(x) return A(0, 0, rad(-26 * x)) end)
			both("chest", "ball", M, V(1.1, 1.4, 0.6), V(0.6, 0.35, 0.62))
			add("chest", "tube", DEEP, V(1.1, 0.72, 0.72), CFrame.new(0, 1.35, 0) * A(0, 0, pi / 2))
			both("chest", "tube", SINEW, V(0.95, 0.13, 0.13), V(0.22, 1.32, -0.3), function(x) return A(0, 0, rad(90 - 14 * x)) end)
			-- arms
			limb("u", "ball", HI, V(1.02, 1.0, 1.15), V(0, 0.06, -0.12))
			limb("u", "ball", M, V(0.8, 0.86, 1.9), V(0, 0, -0.95))
			limb("u", "ball", HI, V(0.56, 0.5, 1.05), V(0, -0.24, -1.0))
			for a = -1, 1 do limb("u", "tube", SINEW, V(0.85, 0.065, 0.065), V(0.38 - abs(a) * 0.05, a * 0.17, -0.95), ALONG); limb("u", "tube", SINEW, V(0.85, 0.065, 0.065), V(-0.38 + abs(a) * 0.05, a * 0.17, -0.95), ALONG) end
			limb("f", "ball", SINEW, V(0.54, 0.54, 0.54), V(0, 0.04, 0))
			limb("f", "ball", M, V(0.78, 0.8, 1.4), V(0, 0, -0.6))
			limb("f", "ball", DEEP, V(0.52, 0.5, 1.0), V(0, 0, -1.3))
			for a = -1, 1 do limb("f", "tube", SINEW, V(1.15, 0.07, 0.07), V(a * 0.2, 0.36 - abs(a) * 0.07, -0.75), ALONG); limb("f", "tube", SINEW, V(1.1, 0.065, 0.065), V(a * 0.2, -0.36 + abs(a) * 0.07, -0.7), ALONG) end
			limb("h", "ball", HI, V(0.74, 0.46, 0.78), V(0, 0, -0.24))
			for i = 0, 3 do
				local x = -0.26 + i * 0.175
				limb("h", "ball", SINEW, V(0.19, 0.2, 0.2), V(x, 0.13, -0.5))
				limb("p", "ball", HI, V(0.2, 0.22, 0.48), V(x, 0, -0.18))
				limb("q", "ball", M, V(0.18, 0.19, 0.44), V(x, 0, -0.16))
			end
			limb("h", "ball", HI, V(0.24, 0.24, 0.58), V(-0.36, -0.16, -0.36), function(x) return A(rad(-35), rad(-25 * x), 0) end)
			-- legs
			limb("t", "ball", M, V(1.06, 1.12, 2.55), V(0.02, 0, -1.0))
			limb("t", "ball", HI, V(0.74, 0.5, 1.75), V(0, 0.36, -1.05))
			for a = -1, 1 do limb("t", "tube", SINEW, V(1.25, 0.08, 0.08), V(a * 0.24, 0.6 - abs(a) * 0.09, -1.05), ALONG) end
			limb("s", "ball", SINEW, V(0.62, 0.6, 0.66), V(0, 0.08, 0))
			limb("s", "ball", M, V(0.82, 0.86, 1.5), V(0, -0.14, -0.7))
			limb("s", "ball", HI, V(0.4, 0.4, 2.0), V(0, 0.2, -1.05))
			limb("s", "ball", DEEP, V(0.46, 0.5, 1.1), V(0, -0.05, -1.75))
			limb("o", "ball", HI, V(0.72, 0.56, 1.4), V(0, 0.24, -0.28))
			for i = -1, 1 do limb("o", "ball", SINEW, V(0.25, 0.25, 0.36), V(i * 0.21, 0.13, -0.92 + abs(i) * 0.06)) end
			-- the face
			add("head", "ball", HI, V(1.2, 1.36, 1.3), CFrame.new(0, 0.7, 0))
			both("head", "ball", SINEW, V(0.42, 0.26, 0.34), V(0.36, 0.5, -0.47), function(x) return A(0, 0, rad(16 * x)) end)
			for i = 0, 2 do both("head", "tube", DEEP, V(0.4, 0.05, 0.05), V(0.43, 0.42 - i * 0.1, -0.44 + i * 0.03), function(x) return A(0, rad(-48 * x), rad(20 * x)) end) end
			both("head", "ball", EDGE, V(0.44, 0.3, 0.2), V(0.27, 0.74, -0.55), function(x) return A(0, rad(-18 * x), rad(14 * x)) end)
			both("head", "ball", hex("FFD040"), V(0.31, 0.2, 0.16), V(0.27, 0.73, -0.61), function(x) return A(0, rad(-18 * x), rad(14 * x)) end)
			both("head", "ball", EDGE, V(0.075, 0.15, 0.08), V(0.255, 0.73, -0.665))
			both("head", "ball", WHITE, V(0.06, 0.06, 0.05), V(0.31, 0.775, -0.675))
			both("head", "box", EDGE, V(0.5, 0.12, 0.2), V(0.28, 0.9, -0.58), function(x) return A(0, rad(-16 * x), rad(20 * x)) end)
			add("head", "ball", SINEW, V(0.2, 0.36, 0.26), CFrame.new(0, 0.56, -0.62) * A(rad(-14), 0, 0))
			both("head", "ball", EDGE, V(0.07, 0.06, 0.06), V(0.05, 0.43, -0.73))
			add("head", "ball", hex("3A0C0E"), V(0.74, 0.55, 0.7), CFrame.new(0, 0.16, -0.22))
			add("head", "ball", DEEP, V(0.84, 0.16, 0.6), CFrame.new(0, 0.34, -0.33))
			add("jaw", "ball", HI, V(0.86, 0.3, 0.86), CFrame.new(0, -0.27, -0.28))
			add("jaw", "ball", SINEW, V(0.4, 0.26, 0.26), CFrame.new(0, -0.32, -0.62))
			both("jaw", "ball", M, V(0.18, 0.5, 0.44), V(0.42, -0.1, -0.1))
			for i = -3, 3 do -- bared, and sharp
				local x, z = i * 0.095, -0.63 + i * i * 0.021
				add("head", "spike", BONE, V(0.125, 0.3, 0.12), CFrame.new(x, 0.2, z) * A(pi, 0, 0))
				add("jaw", "spike", BONE, V(0.12, 0.28, 0.12), CFrame.new(x + 0.02, -0.12, z + 0.02))
			end
			-- pointed ears
			for x = -1, 1, 2 do
				spike("head", HI, V(x * 0.55, 0.6, 0.02), V(x * 0.8, 0.75, 0.55), 0.85, 0.16, 0.34)
			end
			-- hair: a cap, a torn fringe, long locks to the shoulders, everything else swept back
			add("head", "ball", HAIR, V(1.34, 0.95, 1.38), CFrame.new(0, 1.08, 0.12))
			add("head", "ball", HAIR, V(1.2, 1.2, 0.9), CFrame.new(0, 0.7, 0.32))
			for i, f in { { -0.42, -0.75, 0.75 }, { -0.2, -0.35, 0.6 }, { 0.06, 0.25, 0.7 }, { 0.26, 0.55, 0.66 }, { 0.46, 0.9, 0.8 } } do
				spike("head", i % 2 == 0 and SHEEN or HAIR, V(f[1], 1.3, -0.42), V(f[2], -0.75, -0.42), f[3], 0.3, 0.2)
			end
			for x = -1, 1, 2 do
				for i = 0, 3 do
					spike("head", i == 1 and SHEEN or HAIR, V(x * (0.5 + i * 0.03), 1.1 - i * 0.05, -0.28 + i * 0.22), V(x * (0.42 - i * 0.05), -1, -0.12 + i * 0.16), 1.55 + i * 0.12, 0.36, 0.34)
				end
			end
			for i = -3, 3 do
				spike("head", i % 2 == 0 and HAIR or SHEEN, V(i * 0.15, 1.2, 0.35), V(i * 0.2, -0.45, 0.8), 1.7 - abs(i) * 0.08, 0.42, 0.34)
				spike("head", i % 2 == 0 and SHEEN or HAIR, V(i * 0.15, 1.45 - abs(i) * 0.05, -0.05), V(i * 0.17, 0.42, 0.8), 1.15 - abs(i) * 0.06, 0.38, 0.3)
			end
		end)
	end

	-- eighteen studs, starved: bone over sinew, no lips, no lids
	local function wallColossus(c: any, i0: number): any
		local P, SHADE, SINEW, DARK = hex("D8B39A"), hex("BC917A"), hex("8C4239"), hex("34130F")
		local L = { hip = 4.95, torso = 1.95, neck = 1.55, sx = 1.2, sy = 0.95, upper = 2.0, fore = 2.0, hx = 0.48, thigh = 2.32, shin = 2.32, ankle = 0.42 }
		return giant(c, "WallColossus" .. i0, 1.8, L, function(g: any)
			local add, both, limb = g.add, g.both, g.limb
			add("pelvis", "ball", P, V(1.5, 0.8, 0.95), CFrame.new(0, 0, 0))
			both("pelvis", "ball", SHADE, V(0.5, 0.75, 0.6), V(0.52, 0.22, -0.18), function(x) return A(0, 0, rad(-24 * x)) end)
			add("pelvis", "ball", SINEW, V(1.0, 2.2, 0.78), CFrame.new(0, 1.05, 0.04))
			for i = 0, 2 do add("pelvis", "ball", DARK, V(0.98 - i * 0.02, 0.09, 0.8), CFrame.new(0, 0.62 + i * 0.36, 0.02)) end
			both("pelvis", "tube", P, V(1.5, 0.13, 0.13), V(0.19, 1.05, -0.37), function(_) return A(0, 0, pi / 2) end)
			-- the ribcage: a dark core, bone bands round it
			add("chest", "ball", DARK, V(2.05, 2.05, 1.32), CFrame.new(0, 0.3, 0))
			for i = 0, 5 do
				local w = ({ 1.62, 1.98, 2.18, 2.22, 2.1, 1.76 })[i + 1]
				add("chest", "ball", i == 5 and SHADE or P, V(w, 0.245, w * 0.665), CFrame.new(0, 1.0 - i * 0.31, 0) * A(rad(-9), 0, 0))
			end
			add("chest", "box", P, V(0.3, 1.25, 0.16), CFrame.new(0, 0.5, -0.69) * A(rad(-3), 0, 0))
			both("chest", "ball", SINEW, V(0.72, 0.5, 0.3), V(0.5, 0.82, -0.56), function(x) return A(0, rad(20 * x), rad(16 * x)) end)
			both("chest", "tube", P, V(1.15, 0.17, 0.17), V(0.6, 1.14, -0.3), function(x) return A(0, rad(14 * x), rad(-7 * x)) end)
			both("chest", "ball", SINEW, V(0.95, 0.5, 0.55), V(0.5, 1.14, 0.1), function(x) return A(0, 0, rad(-20 * x)) end)
			add("chest", "tube", SINEW, V(1.1, 0.46, 0.46), CFrame.new(0, 1.42, 0) * A(0, 0, pi / 2))
			both("chest", "tube", P, V(0.95, 0.1, 0.1), V(0.15, 1.4, -0.2), function(x) return A(0, 0, rad(90 - 10 * x)) end)
			-- arms down to the knees
			limb("u", "ball", P, V(0.7, 0.72, 0.75), V(0, 0.03, -0.05))
			limb("u", "ball", SINEW, V(0.54, 0.58, 2.1), V(0, 0, -1.0))
			limb("u", "ball", P, V(0.42, 0.3, 1.5), V(0, 0.2, -0.95))
			limb("f", "ball", P, V(0.46, 0.46, 0.5), V(0, 0.04, 0))
			limb("f", "ball", SINEW, V(0.5, 0.54, 1.9), V(0, 0, -0.95))
			limb("f", "ball", P, V(0.4, 0.28, 1.6), V(0, 0.18, -1.0))
			for a = -1, 1, 2 do
				limb("u", "tube", DARK, V(1.2, 0.05, 0.05), V(a * 0.22, 0.13, -1.0), ALONG)
				limb("f", "tube", DARK, V(1.2, 0.05, 0.05), V(a * 0.2, 0.12, -1.0), ALONG)
			end
			limb("h", "ball", P, V(0.58, 0.32, 0.72), V(0, 0, -0.26))
			for i = 0, 3 do
				local x = -0.21 + i * 0.14
				limb("p", "ball", P, V(0.145, 0.16, 0.5), V(x, 0, -0.18))
				limb("q", "ball", SHADE, V(0.13, 0.14, 0.48), V(x, 0, -0.18))
			end
			limb("h", "ball", SHADE, V(0.17, 0.17, 0.55), V(-0.3, -0.1, -0.34), function(x) return A(rad(-25), rad(-22 * x), 0) end)
			-- legs
			limb("t", "ball", SINEW, V(0.84, 0.92, 2.7), V(0, 0, -1.08))
			limb("t", "ball", P, V(0.58, 0.46, 2.0), V(0, 0.31, -1.08))
			limb("s", "ball", P, V(0.56, 0.56, 0.6), V(0, 0.08, 0))
			limb("s", "ball", SINEW, V(0.62, 0.72, 1.9), V(0, -0.1, -0.85))
			limb("s", "ball", P, V(0.38, 0.34, 2.2), V(0, 0.2, -1.12))
			for a = -1, 1, 2 do
				limb("t", "tube", DARK, V(1.6, 0.06, 0.06), V(a * 0.31, 0.24, -1.1), ALONG)
				limb("s", "tube", DARK, V(1.5, 0.05, 0.05), V(a * 0.2, 0.19, -1.1), ALONG)
			end
			limb("o", "ball", P, V(0.68, 0.5, 1.4), V(0, 0.22, -0.28))
			for i = -1, 1 do limb("o", "ball", SHADE, V(0.23, 0.22, 0.36), V(i * 0.2, 0.12, -0.93 + abs(i) * 0.06)) end
			-- the face
			add("head", "ball", P, V(1.02, 1.12, 1.16), CFrame.new(0, 0.8, 0.02))
			both("head", "ball", SINEW, V(0.3, 0.72, 0.56), V(0.38, 0.32, -0.2))
			both("head", "tube", P, V(0.55, 0.07, 0.07), V(0.44, 0.26, -0.36), function(_) return A(0, 0, pi / 2) end)
			add("head", "ball", SHADE, V(0.92, 0.17, 0.34), CFrame.new(0, 0.97, -0.42))
			both("head", "ball", DARK, V(0.4, 0.36, 0.24), V(0.235, 0.78, -0.47))
			both("head", "ball", hex("FFF0C2"), V(0.24, 0.21, 0.16), V(0.23, 0.77, -0.54))
			both("head", "ball", DARK, V(0.06, 0.07, 0.06), V(0.225, 0.77, -0.61))
			both("head", "ball", P, V(0.36, 0.16, 0.24), V(0.27, 0.56, -0.44), function(x) return A(0, 0, rad(12 * x)) end)
			add("head", "spike", DARK, V(0.16, 0.24, 0.1), CFrame.new(0, 0.56, -0.56))
			add("head", "ball", DARK, V(0.72, 0.5, 0.75), CFrame.new(0, 0.2, -0.14))
			add("jaw", "ball", SHADE, V(0.72, 0.26, 0.82), CFrame.new(0, -0.32, -0.2))
			add("jaw", "ball", P, V(0.38, 0.2, 0.24), CFrame.new(0, -0.35, -0.5))
			for i = -4, 3 do -- a wall of teeth, never covered
				local x = (i + 0.5) * 0.078
				local z = -0.54 + x * x * 1.7
				add("head", "box", BONE, V(0.068, 0.17, 0.07), CFrame.new(x, 0.3, z))
				add("jaw", "box", BONE, V(0.066, 0.16, 0.07), CFrame.new(x, -0.17, z + 0.02))
			end
		end)
	end

	------------------------------------------------------------------ the bite
	-- left hand to his teeth: 0 = down at his side, 1 = at the mouth, 2 = bitten
	local function bite(p: any, k: number)
		local up = math.min(k, 1)
		p.lh = reach(-1.25, -0.55, -0.35):Lerp(reach(-0.24, -0.56, -1.42, 38, -52, 12), up)
		if k > 1 then p.lh = p.lh:Lerp(reach(-0.13, -0.5, -1.27, 46, -60, 14), k - 1) end
	end
	local function bitten(c: any, p: any, size: number)
		local h = c.rig:HandWorld(true).Position
		local lens = CameraRig.Override
		local to = lens and (lens.Position - h).Unit or V(0, 0, 1)
		spark(h + to * 0.9 * p.scale, size * 1.5, BLOOD); spark(h + to * 1.1 * p.scale, size, GOLD)
		FX.Burst(h + to * 0.6, "spark", 12, GOLD, BLOOD, 20, 0.8, 0.35)
		FX.Flash(BLOOD, 0.35, 0.22); FX.ImpactFrame(BLOOD); FX.Shake(1.1)
		FX.Sound("punch", 1.5, 1.2); FX.Sound("zap", 0.7, 1.2)
	end

	-- fifteen studs of tan muscle, a torn dark mane, green eyes and clenched teeth. fists = crystal on the knuckles
	local function mutineer(c: any, fists: boolean): any
		local M, HI, SINEW, DEEP, HAIR, SHEEN = hex("A0633F"), hex("C08254"), hex("84281E"), hex("693828"), hex("2A1B16"), hex("463028")
		local L = { hip = 4.62, torso = 1.8, neck = 1.55, sx = 1.6, sy = 0.82, upper = 1.75, fore = 1.7, hx = 0.58, thigh = 2.15, shin = 2.15, ankle = 0.45 }
		return giant(c, "RoaringGiant", 1.5, L, function(g: any)
			local add, both, limb, spike = g.add, g.both, g.limb, g.spike
			-- torso
			add("pelvis", "ball", M, V(2.0, 1.25, 1.35), CFrame.new(0, 0, 0))
			add("pelvis", "ball", DEEP, V(1.6, 2.1, 1.15), CFrame.new(0, 0.95, 0))
			both("pelvis", "ball", M, V(0.62, 1.6, 0.95), V(0.66, 0.95, 0.02), function(x) return A(0, 0, rad(-8 * x)) end)
			for i = 0, 3 do both("pelvis", "ball", HI, V(0.52, 0.4, 0.32), V(0.28, 0.25 + i * 0.42, -0.5)) end
			for i = 0, 2 do both("pelvis", "tube", SINEW, V(0.5, 0.06, 0.06), V(0.74, 0.6 + i * 0.36, -0.43), function(x) return A(0, rad(38 * x), rad(32 * x)) end) end
			add("chest", "ball", M, V(2.9, 2.0, 1.6), CFrame.new(0, 0.3, 0.02))
			both("chest", "ball", DEEP, V(0.85, 1.6, 1.1), V(1.1, -0.05, 0.12))
			both("chest", "ball", HI, V(1.4, 1.0, 0.66), V(0.66, 0.46, -0.58), function(x) return A(0, 0, rad(12 * x)) end)
			both("chest", "tube", SINEW, V(0.9, 0.06, 0.06), V(0.72, 0.72, -0.84), function(x) return A(0, rad(-12 * x), rad(24 * x)) end)
			both("chest", "tube", SINEW, V(0.55, 0.05, 0.05), V(0.98, 0.42, -0.83), function(x) return A(0, rad(-26 * x), rad(-18 * x)) end)
			add("chest", "box", DEEP, V(0.09, 0.95, 0.1), CFrame.new(0, 0.42, -0.83))
			both("chest", "ball", M, V(1.3, 0.75, 0.85), V(0.62, 1.0, 0.1), function(x) return A(0, 0, rad(-26 * x)) end)
			both("chest", "ball", M, V(1.15, 1.4, 0.6), V(0.62, 0.35, 0.62))
			add("chest", "tube", DEEP, V(1.1, 0.78, 0.78), CFrame.new(0, 1.35, 0) * A(0, 0, pi / 2))
			both("chest", "tube", SINEW, V(0.95, 0.12, 0.12), V(0.24, 1.32, -0.32), function(x) return A(0, 0, rad(90 - 14 * x)) end)
			-- arms
			limb("u", "ball", HI, V(1.14, 1.1, 1.22), V(0, 0.06, -0.12))
			limb("u", "ball", M, V(0.88, 0.94, 1.95), V(0, 0, -0.95))
			limb("u", "ball", HI, V(0.66, 0.6, 1.15), V(0, -0.26, -1.0))
			limb("u", "tube", SINEW, V(1.0, 0.06, 0.06), V(0.42, 0.06, -0.9), ALONG)
			limb("u", "tube", SINEW, V(0.9, 0.06, 0.06), V(-0.42, -0.04, -0.95), ALONG)
			limb("f", "ball", M, V(0.6, 0.6, 0.6), V(0, 0.04, 0))
			limb("f", "ball", HI, V(0.86, 0.88, 1.4), V(0, 0, -0.6))
			limb("f", "ball", M, V(0.58, 0.56, 1.0), V(0, 0, -1.3))
			for a = -1, 1, 2 do limb("f", "tube", SINEW, V(1.0, 0.06, 0.06), V(a * 0.22, 0.36, -0.75), ALONG) end
			limb("h", "ball", HI, V(0.84, 0.52, 0.82), V(0, 0, -0.24))
			for i = 0, 3 do
				local x = -0.29 + i * 0.195
				limb("h", "ball", M, V(0.21, 0.22, 0.22), V(x, 0.14, -0.5))
				limb("p", "ball", HI, V(0.22, 0.24, 0.5), V(x, 0, -0.18))
				limb("q", "ball", M, V(0.2, 0.21, 0.46), V(x, 0, -0.16))
				if fists then
					for _, s in { "hR", "hL" } do
						spike(s, i % 2 == 0 and BONE or TAN, V(x, 0.02, -0.46), V((i - 1.5) * 0.16, 0.12, -1), 0.72, 0.27, 0.27)
						spike(s, hex("DCC4A6"), V(x, 0.2, -0.2), V((i - 1.5) * 0.3, 0.9, -0.7), 0.5, 0.25, 0.25)
					end
				end
			end
			limb("h", "ball", HI, V(0.26, 0.26, 0.6), V(-0.4, -0.16, -0.36), function(x) return A(rad(-35), rad(-25 * x), 0) end)
			-- legs
			limb("t", "ball", M, V(1.14, 1.2, 2.55), V(0.02, 0, -1.0))
			limb("t", "ball", HI, V(0.82, 0.56, 1.75), V(0, 0.38, -1.05))
			limb("t", "tube", SINEW, V(1.2, 0.07, 0.07), V(0.3, 0.55, -1.05), ALONG)
			limb("s", "ball", HI, V(0.66, 0.64, 0.7), V(0, 0.08, 0))
			limb("s", "ball", M, V(0.86, 0.9, 1.5), V(0, -0.14, -0.7))
			limb("s", "ball", HI, V(0.42, 0.42, 2.0), V(0, 0.2, -1.05))
			limb("s", "ball", M, V(0.5, 0.54, 1.1), V(0, -0.05, -1.75))
			limb("o", "ball", HI, V(0.76, 0.58, 1.4), V(0, 0.24, -0.28))
			for i = -1, 1 do limb("o", "ball", M, V(0.27, 0.27, 0.38), V(i * 0.22, 0.13, -0.92 + abs(i) * 0.06)) end
			-- the face: brows down hard, no lips over the teeth
			add("head", "ball", HI, V(1.2, 1.36, 1.3), CFrame.new(0, 0.7, 0))
			both("head", "ball", HI, V(0.44, 0.26, 0.34), V(0.35, 0.52, -0.47), function(x) return A(0, 0, rad(16 * x)) end)
			both("head", "ball", EDGE, V(0.48, 0.31, 0.2), V(0.27, 0.75, -0.55), function(x) return A(0, rad(-18 * x), rad(16 * x)) end)
			both("head", "ball", hex("7DF04A"), V(0.36, 0.2, 0.16), V(0.27, 0.73, -0.61), function(x) return A(0, rad(-18 * x), rad(16 * x)) end)
			both("head", "ball", hex("F4FFB8"), V(0.15, 0.14, 0.08), V(0.25, 0.73, -0.675))
			both("head", "box", HAIR, V(0.52, 0.13, 0.2), V(0.28, 0.91, -0.58), function(x) return A(0, rad(-16 * x), rad(24 * x)) end)
			add("head", "ball", M, V(0.2, 0.36, 0.26), CFrame.new(0, 0.58, -0.62) * A(rad(-14), 0, 0))
			add("head", "ball", hex("3A0C0E"), V(0.98, 0.5, 0.78), CFrame.new(0, 0.2, -0.27))
			add("jaw", "ball", HI, V(0.94, 0.32, 0.9), CFrame.new(0, -0.32, -0.26))
			add("jaw", "ball", M, V(0.44, 0.28, 0.28), CFrame.new(0, -0.36, -0.58))
			both("jaw", "ball", M, V(0.2, 0.6, 0.46), V(0.47, -0.06, -0.08))
			for i = -4, 3 do
				local x = (i + 0.5) * 0.102
				local z = -0.655 + x * x * 1.15
				add("head", "box", BONE, V(0.09, 0.17, 0.08), CFrame.new(x, 0.29, z) * A(0, -x * 1.6, 0))
				add("jaw", "box", BONE, V(0.088, 0.16, 0.08), CFrame.new(x, -0.19, z + 0.01) * A(0, -x * 1.6, 0))
			end
			-- hair: a cap, strands torn across the brow, a mane down to the shoulders
			add("head", "ball", HAIR, V(1.36, 0.95, 1.4), CFrame.new(0, 1.1, 0.12))
			add("head", "ball", HAIR, V(1.25, 1.3, 0.9), CFrame.new(0, 0.7, 0.34))
			for i, f in { { -0.44, -0.6, 0.95 }, { -0.24, -0.3, 0.62 }, { -0.02, 0.12, 0.78 }, { 0.2, 0.42, 0.6 }, { 0.44, 0.65, 1.0 } } do
				spike("head", i % 2 == 0 and SHEEN or HAIR, V(f[1], 1.36, -0.42), V(f[2], -0.85, -0.42), f[3], 0.27, 0.2)
			end
			for x = -1, 1, 2 do
				for i = 0, 3 do
					spike("head", i == 1 and SHEEN or HAIR, V(x * (0.53 + i * 0.03), 1.15 - i * 0.05, -0.3 + i * 0.22), V(x * (0.34 - i * 0.03), -1, -0.1 + i * 0.12), 1.75 + (i % 2) * 0.3, 0.36, 0.32)
				end
			end
			for i = -3, 3 do
				spike("head", i % 2 == 0 and HAIR or SHEEN, V(i * 0.16, 1.2, 0.4), V(i * 0.14, -1, 0.42), 1.9 - abs(i) * 0.08, 0.42, 0.34)
				spike("head", i % 2 == 0 and SHEEN or HAIR, V(i * 0.16, 1.42 - abs(i) * 0.05, -0.02), V(i * 0.3, 0.3, 0.7), 0.85, 0.36, 0.3)
			end
		end)
	end

	-- a boulder cut in eighty flat faces. Set(where, seconds since it broke or nothing)
	local function boulder(c: any, radii: Vector3): any
		local m = inked(c, "Boulder", EDGE)
		local g = (1 + math.sqrt(5)) / 2
		local pts: { Vector3 } = {}
		for _, v in { V(-1, g, 0), V(1, g, 0), V(-1, -g, 0), V(1, -g, 0), V(0, -1, g), V(0, 1, g), V(0, -1, -g), V(0, 1, -g), V(g, 0, -1), V(g, 0, 1), V(-g, 0, -1), V(-g, 0, 1) } do
			table.insert(pts, v.Unit)
		end
		local halves: { [string]: number } = {}
		local function half(a: number, b: number): number
			local key = math.min(a, b) .. "_" .. math.max(a, b)
			if not halves[key] then
				table.insert(pts, (pts[a] + pts[b]).Unit)
				halves[key] = #pts
			end
			return halves[key]
		end
		local faces = {}
		for _, f in { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 },
			{ 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } } do
			local x, y, z = half(f[1], f[2]), half(f[2], f[3]), half(f[3], f[1])
			for _, q in { { f[1], x, z }, { f[2], y, x }, { f[3], z, y }, { x, y, z } } do table.insert(faces, q) end
		end
		for i, v in pts do pts[i] = v * radii * rng:NextNumber(0.8, 1.16) end
		local core = solid(m, "ball", hex("3E362E"))
		core.Size = radii * 1.62
		local list, cfs, bits = {}, {}, {}
		for _, f in faces do
			local a, b, d = pts[f[1]], pts[f[2]], pts[f[3]]
			local mid = (a + b + d) / 3
			local n = mid.Unit
			local color = hex("352F29"):Lerp(hex("857A68"), clamp(0.42 + n.Y * 0.42 - n.Z * 0.12 + rng:NextNumber(-0.26, 0.26), 0, 1))
			local ab, ad, bd = b - a, d - a, d - b
			if ab.Magnitude > ad.Magnitude and ab.Magnitude > bd.Magnitude then a, d = d, a elseif ad.Magnitude > bd.Magnitude then a, b = b, a end
			ab, ad, bd = b - a, d - a, d - b
			local right = ad:Cross(ab).Unit
			local up, back = bd:Cross(right).Unit, bd.Unit
			local h = abs(ab:Dot(up))
			local fly = n * rng:NextNumber(12, 24) + V(0, rng:NextNumber(3, 13), 9)
			local spin = V(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9))
			for _, w in { { ab, CFrame.fromMatrix((a + b) / 2, right, up, back) }, { ad, CFrame.fromMatrix((a + d) / 2, -right, up, -back) } } do
				local q = solid(m, "box", color)
				q.Shape = Enum.PartType.Wedge
				q.Size = V(0.3, h, abs((w[1] :: Vector3):Dot(back)))
				table.insert(list, q)
				table.insert(bits, { at = (w[2] :: CFrame) - mid, mid = mid, size = q.Size, fly = fly, spin = spin })
			end
		end
		local self = {}
		function self.Set(cf: CFrame, broken: number?)
			if CameraRig.Held() then return end
			local T = broken or 0
			core.CFrame = T > 0 and AWAY or cf
			local z = clamp((0.62 - T) / 0.3, 0, 1)
			for i, b in bits do
				if z <= 0 then
					cfs[i] = AWAY
				elseif T > 0 then
					local at = cf * b.mid + b.fly * T - V(0, 34 * T * T, 0)
					cfs[i] = CFrame.new(at.X, math.max(at.Y, FLOOR + 0.4), at.Z) * cf.Rotation * A(b.spin.X * T, b.spin.Y * T, b.spin.Z * T) * b.at
					list[i].Size = V(1.5, b.size.Y * 0.8, b.size.Z * 0.8) * z -- a slab of rock, not a shell
				else
					cfs[i] = cf * (b.at + b.mid)
				end
			end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		return self
	end
	-- whatever is parked in the picture steps out of it. hide(which) replaces what was hidden before; hide() gives it all back
	local function parking(c: any): (((Vector3) -> boolean)?) -> ()
		local gone: { BasePart } = {}
		local function hide(which: ((Vector3) -> boolean)?)
			for _, d in gone do d.LocalTransparencyModifier = 0 end
			table.clear(gone)
			if not which then return end
			for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
				if b:IsA("BasePart") and which(b.Position) and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
					table.insert(gone, b)
					for _, d in b:GetDescendants() do
						if d:IsA("BasePart") then table.insert(gone, d) end
					end
				end
			end
			for _, d in gone do d.LocalTransparencyModifier = 1 end
		end
		keep(c, Instance.new("Folder")).Destroying:Connect(function() hide() end)
		return hide
	end
	-- the first beat of Q and E: teeth to the hand, and the sky comes down on him. Leaves the lens low in front of the giant
	local function summon(c: any, p: any, S: number, pos: Vector3, side: number, untilT: number, zap: any, bolt: any, light: (number) -> ())
		local mid = V(0, 1.645 * S, 0)
		run(c, untilT, function(k, _, t)
			local e, down = out(k * 2.2), seg(k, 0.68, 1)
			local lean = rad(-9 * e)
			face(p, "Open", e > 0.9 and "Grin" or "Open")
			p.cf = body(pos, side * 0.14, S, 0, lean)
			plant(p, 0.5, 0.06, 0, lean)
			bite(p, e + seg(k, 0.45, 0.55)); p.rh = reach(1.25, -0.5, 0.15)
			if k > 0.5 and c.once("bite") then
				spark(c.rig:HandWorld(true).Position + V(0, 0, -1.2), 2.2, GOLD); FX.Sound("punch", 1.5, 1); FX.Sound("zap", 0.8, 1.2)
			end
			zap(t, 0.4 + 0.6 * k, 0.13, function(i)
				local a = i / 9 * pi * 2 + floor(t * 16) * 0.8
				local o = V(cos(a), sin(a), -0.3)
				return pos + mid + o * 1.3 * S, pos + mid + o * (1.9 + (i % 3) * 0.3) * S
			end)
			bolt(pos + V(0, 52, 2), pos + V(0, 0.4, 1), 2.4 * down, down, t)
			light(0.2 + 0.3 * down)
			cam(over(pos + mid + V(side * -1.5, lerp(0, -1.4, k), lerp(-10.5, -13.5, inn(k, 2)))), pos + mid + V(0, lerp(-0.4, 2.2, inn(k, 2)), 0), lerp(44, 58, inn(k, 2)), side * lerp(-5, 3, k))
		end)
		CameraRig.Hit(0.6); FX.Shake(1.2); FX.Flash(GOLD, 0.2, 0.2)
		FX.Sound("thunder", 0.7, 1.7); FX.Sound("blastBig", 0.8, 1)
		hoop(pos + V(0, 0.35, 0), 2, 20, GOLD, 0.5); hoop(pos + V(0, 0.6, 0), 1.5, 13, WHITE, 0.42)
		FX.Puffs(pos + V(0, 1, 4), 9, 10, 2.6, STEAM, 0.8, 3); FX.Puffs(pos + V(0, 6, 7), 7, 9, 2.8, STEAM, 0.75, 7)
		for x = -1, 1, 2 do FX.Puffs(pos + V(x * 7, 0.8, 1), 5, 4.5, 2, STEAM, 0.7, 2) end
		chunks(pos + V(0, 0.4, 0), 10, 16, hex("4A4650"))
	end
	-- the last beat: he is back on his feet where the ball is, arm out, while the lens climbs
	local function returned(c: any, p: any, home: Vector3, z: number)
		face(p, "Open", "Open")
		p.scale = z
		p.cf = body(home, 0, z, 0, rad(-9))
		plant(p, 0.5, 0.25, 0, rad(-9))
		p.rh, p.lh, p.fist = reach(0.55, 0.25, -1.75, 8), reach(-1.25, -0.4, 0.3), 1
	end
	local CROUCH = pose({ drop = 2.5, lean = rad(-55), nod = rad(-20), rh = V(1.6, 1.3, -2.4), lh = V(-1.6, 1.3, -2.4), rf = CFrame.new(1.1, 0, -0.5), lf = CFrame.new(-1.1, 0, 0.8), curl = 1.4 })

	------------------------------------------------------------------ Q
	function scenes.LightningGiantForm(c)
		local home = c.pos
		local p, S, pos = begin(c)
		pos = stand(c, 10, -4, 12)
		local hit = c.data.HitAt
		local side = pos.X > 0 and -1 or 1
		local zap, bolt = sparks(c, 9), thunder(c, 9, 6)
		local puffs = { steam(c, 5, 13), steam(c, 5, 13), steam(c, 5, 12) }
		local lampA, lightA = lantern(c, hex("FFEFD0"))
		local lampB, lightB = lantern(c, hex("FFEFD0"))
		local hide = parking(c)
		local titan = mutineer(c, true)
		local G = V(pos.X, FLOOR, pos.Z)
		lampA.CFrame = CFrame.new(G + V(side * 6, 7, -10))
		summon(c, p, S, G + V(0, pos.Y - FLOOR, 0), side, 0.36, zap, bolt, function(b) lightA.Brightness = b end)
		local function vent(power: number)
			local J = titan.joints
			if not J.chest then return end
			puffs[1](J.chest * V(2.4, 1.6, 1.8), V(1.5, 0.5, 1.5), 12 * power)
			puffs[2](J.chest * V(-2.4, 1.6, 1.8), V(1.5, 0.5, 1.5), 12 * power)
			puffs[3](J.pelvis.Position * V(1, 0, 1) + V(0, FLOOR + 0.6, 2), V(8, 0.4, 5), 20 * power)
		end

		-- out of the steam, eyes first
		local LOOM = pose({ drop = 0.35, lean = rad(-8), nod = rad(-10), rh = V(2.9, 4.6, -1.1), lh = V(-2.9, 4.6, -1.1), rf = CFrame.new(1.2, 0, -0.5) * A(0, -0.25, 0), lf = CFrame.new(-1.2, 0, 0.6) * A(0, 0.3, 0) })
		hide(function(at) return at.Z > -26 end)
		run(c, 0.98, function(k, dt, t)
			local up = smooth(seg(k, 0, 0.72))
			p.cf = CFrame.new(G.X, -120, G.Z) -- he is inside from here on
			titan.Set(CFrame.new(G) * A(0, side * 0.2, 0) * CFrame.new(sin(t * 60) * 0.05, -3 * (1 - out(k * 2)), 0), mix(CROUCH, LOOM, up))
			vent(1)
			if every(t, dt, 9) then FX.Shake(0.6); FX.Sound("zap", 0.9 + k * 0.5, 0.5) end
			if c.once("rise") then FX.Sound("void", 0.8, 1, 0.7) end
			bolt(G + V(0, 58, 3), G + V(0, 0.4, 3), 4.6 * (1 - inn(seg(k, 0, 0.55), 1.6)), 1, t)
			zap(t, 1 - 0.6 * k, 0.32, function(i)
				local o = titan.joints.chest.Position + V(0, (i % 4 - 1.7) * 3, 0)
				local a = i * 2.4 + floor(t * 16) * 0.7
				return o + V(cos(a) * 3, 0, sin(a) * 2 - 1), o + V(cos(a + 0.5) * 6, sin(a * 2) * 2.4, sin(a + 0.5) * 3 - 1)
			end)
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * 9, 9, -13)), 0.5
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * -9, 15, -9)), 0.35
			cam(G + V(side * (6 - 2 * k), 2, -17), G + V(0, lerp(4.5, 10, up), 0), lerp(54, 58, up), side * lerp(-7, 4, k))
		end)
		zap(0, 0, 0); bolt(G, G, 0, 0, 0)

		-- one step, the fist goes back behind him, and then all fifteen studs go into it
		local WIND = pose({ drop = 0.8, lean = rad(-6), twist = -0.75, nod = rad(-8), turn = -0.1, rh = V(2.0, 5.7, 2.3), lh = V(-1.0, 5.9, -3.3), rf = CFrame.new(1.2, 0, 1.3) * A(0, -0.5, 0), lf = CFrame.new(-1.1, 0, -1.5), curl = 1.5 })
		local BLOW = pose({ drop = 1.0, lean = rad(-24), twist = 0.8, nod = rad(-4), rh = V(0.4, 6.7, -5.3), lh = V(-2.6, 5.0, 1.2), rf = CFrame.new(1.0, 0, -2.4), lf = CFrame.new(-1.2, 0, 2.3) * A(rad(-22), 0.3, 0), curl = 1.5 })
		local function lane(z: number): CFrame return CFrame.new(-0.6, FLOOR, z) end
		hide(function(at) return at.Z < 8 end)
		local eyeA, lookA = V(17, FLOOR + 5, -23), V(0.5, FLOOR + 10.4, -9)
		local eyeB, lookB = V(24, FLOOR + 7, -17), V(0, FLOOR + 9.6, -24.5)
		run(c, 1.33, function(k, _, t)
			local e = out(k * 1.5)
			local q = mix(LOOM, WIND, e)
			q.rh += V(sin(t * 70) * 0.04, 0, 0)
			titan.Set(lane(lerp(-4, -8.5, smooth(k))), q)
			vent(0.8)
			if k > 0.35 and c.once("step") then FX.Shake(0.8); FX.Sound("land", 0.5, 1.3); FX.Puffs(V(-2, FLOOR + 0.5, -10), 6, 7, 1.6, DUST, 0.5, 1.5) end
			if k > 0.55 and c.once("glint") then spark(titan.joints.hR.Position + V(1, 0.5, -1), 2.6, BONE); FX.Sound("tick", 1.2, 1.2) end
			lampA.CFrame, lightA.Brightness = CFrame.new(14, FLOOR + 14, -22), 0.6
			lampB.CFrame, lightB.Brightness = CFrame.new(17, FLOOR + 10, -8), 0.4
			cam(eyeA + V(0, 0, k), lookA, 54 - 3 * k, 4)
		end)
		FX.Sound("swing", 0.5, 1.6); FX.SpeedLines(0.24, PALE)
		run(c, hit, function(k)
			local go = inn(k, 2.2)
			titan.Set(lane(lerp(-8.5, -21.4, inn(k, 1.6))), mix(WIND, BLOW, go))
			vent(0.6)
			local e = smooth(k * 1.3)
			cam(eyeA:Lerp(eyeB, e), lookA:Lerp(lookB, e), lerp(51, 58, e), lerp(4, -5, e))
		end)
		titan.Set(lane(-21.4), BLOW)
		local fist = titan.joints.hR and titan.joints.hR.Position + V(0, 0, -1.4) or V(0, FLOOR + 10, -29.5)
		CameraRig.Hit(1.4); FX.ImpactFrame(GOLD, 0.3); FX.Shake(1.25)
		FX.Sound("boom", 0.45, 1.9); FX.Sound("punch", 0.6, 1.6); FX.Sound("rock", 0.6, 1.2)
		local across = CFrame.new(fist) * A(pi / 2, 0, 0)
		hoop(across, 1.5, 15, GOLD, 0.42); hoop(across * CFrame.new(0, 0.7, 0), 1, 9.5, WHITE, 0.34)
		hoop(V(0, FLOOR + 0.35, fist.Z), 3, 21, PALE, 0.5)
		spark(fist + V(2.5, 0.5, 1), 5, PALE)
		chunks(fist, 9, 15, TAN); FX.Puffs(V(0, FLOOR + 0.4, -27), 7, 11, 1.2, DUST, 0.5, 0.8)
		local mult = c.data.RadiusMult or 1.35
		local grown = S * mult
		-- where HeroPowers leaves the ball: in front of the boss, under the fist
		local front = V(BOSS.X, home.Y, BOSS.Z + GameConfig.Boss.ShadowShogun.HitboxSize.Z / 2 + GameConfig.BALL_RADIUS * mult + 1.5)
		watch(c, function(k, t)
			local gone = smooth(seg(t, hit + 0.24, hit + 0.46))
			titan.Set(lane(-21.4 - 0.7 * out(k * 5)), BLOW)
			if gone > 0 then
				titan.Fade(gone)
				if c.once("steam") then
					for y = 0, 2 do FX.Puffs(V(0, FLOOR + 2 + y * 5, -19), 5, 6, 2.1, STEAM, 0.45, 3) end
					hoop(front + V(0, 0.35, 0), 1, 9, GOLD, 0.4)
				end
				if c.once("unpark") then hide() end
			end
			vent(0.6 * (1 - gone))
			lightA.Brightness, lightB.Brightness = 0.6 * (1 - gone), 0.4 * (1 - gone)
			-- he steps out of the steam right there
			local e = out(seg(t, hit + 0.3, hit + 0.55))
			returned(c, p, front + V(0, 1.4 * (1 - e), 2.2 * (1 - e)), lerp(S, grown, e))
			if gone < 0.3 then p.cf = CFrame.new(front.X, -120, front.Z) end
			settle(seg(t, hit + 0.24, c.data.Duration - 0.03), eyeB, lookB, 58, -5)
		end)
	end

	------------------------------------------------------------------ E
	function scenes.Hardening(c)
		local home = c.pos
		local p, S, pos = begin(c)
		pos = stand(c, 9, -2, 6)
		local hit = c.data.HitAt
		local side = pos.X > 0 and -1 or 1
		local zap, bolt = sparks(c, 9), thunder(c, 9, 6)
		local puffs = { steam(c, 5, 13), steam(c, 5, 13), steam(c, 5, 12) }
		local lampA, lightA = lantern(c, hex("FFEFD0"))
		local lampB, lightB = lantern(c, hex("FFEFD0"))
		local hide = parking(c)
		local titan = mutineer(c, false)
		local rock = boulder(c, V(5.3, 4.1, 4.8))
		rock.Set(AWAY)
		local G = V(pos.X, FLOOR, pos.Z)
		local s = titan.s
		lampA.CFrame = CFrame.new(G + V(side * 6, 7, -10))
		summon(c, p, S, G + V(0, pos.Y - FLOOR, 0), side, 0.32, zap, bolt, function(b) lightA.Brightness = b end)
		local function vent(power: number)
			local J = titan.joints
			if not J.chest then return end
			puffs[1](J.chest * V(2.6, 1.2, 2), V(1.5, 0.5, 1.5), 11 * power)
			puffs[2](J.chest * V(-2.6, 1.2, 2), V(1.5, 0.5, 1.5), 11 * power)
			puffs[3](G + V(0, 0.6, 2), V(11, 0.4, 5), 22 * power)
		end
		local wideR, wideL = CFrame.new(1.95, 0, -0.55) * A(0, -0.45, 0), CFrame.new(-1.95, 0, 0.55) * A(0, 0.45, 0)
		local GRIP = pose({ drop = 2.1, lean = rad(-38), nod = rad(-6), rh = V(2.2, 2.6, -3.1), lh = V(-2.2, 2.6, -3.1), rf = wideR, lf = wideL, curl = 0.3 })
		local HOIST = pose({ drop = 1.0, lean = rad(5), nod = rad(-9), rh = V(2.15, 9.6, -0.2), lh = V(-2.15, 9.6, -0.2), rf = wideR, lf = wideL, curl = 0.3 })
		local COIL = pose({ drop = 1.35, lean = rad(20), nod = rad(-14), rh = V(2.15, 9.0, 1.7), lh = V(-2.15, 9.0, 1.7), rf = wideR, lf = wideL, curl = 0.3 })
		local HURL = pose({ drop = 1.25, lean = rad(-36), nod = rad(10), rh = V(1.8, 6.3, -4.9), lh = V(-1.8, 6.3, -4.9), rf = CFrame.new(1.7, 0, -1.9), lf = CFrame.new(-1.8, 0, 1.5) * A(rad(-14), 0.3, 0), curl = 0.2 })
		local base = CFrame.new(G) * A(0, side * 0.12, 0)
		local held = base
		local function carry(off: Vector3, turn: CFrame) -- the stone rests on both palms
			local J = titan.joints
			held = CFrame.new((J.hR.Position + J.hL.Position) / 2 + base:VectorToWorldSpace(off * s)) * base.Rotation * turn
			rock.Set(held)
		end

		-- up off the street, over his head
		hide(function(at) return at.Z > -26 end)
		run(c, 1.16, function(k, dt, t)
			local up = smooth(seg(k, 0.06, 0.62))
			local strain = seg(k, 0.55, 0.7)
			p.cf = CFrame.new(G.X, -120, G.Z)
			local q = mix(GRIP, HOIST, up)
			local out1 = V(0, 0, -1.5 * sin(up * pi))
			q.rh += out1; q.lh += out1
			q.drop += 0.35 * sin(up * pi) + 0.03 * sin(t * 52) * strain
			q.turn = 0.05 * sin(t * 40) * strain
			titan.Set(base * CFrame.new(sin(t * 58) * 0.05, -3.5 * (1 - out(k * 4)), 0), q)
			carry(V(0, 0.5, -1.4):Lerp(V(0, 1.85, 0.5), up), A(lerp(-0.6, 0, up), 0.4, 0))
			vent(1)
			if k > 0.08 and c.once("lift") then
				FX.Sound("rock", 0.6, 1.5); FX.Sound("void", 0.8, 0.9, 0.7)
				chunks(G + V(0, 0.5, -5), 9, 11, STONE); FX.Puffs(G + V(0, 0.6, 1), 8, 9, 1.8, DUST, 0.7, 2.5)
			end
			if strain > 0 and c.once("top") then
				FX.Shake(1.1); FX.Sound("land", 0.45, 1.5); hoop(G + V(0, 0.35, 0), 3, 16, DUST, 0.5)
				for x = -1, 1, 2 do FX.Puffs(G + V(x * 4, 0.6, 1), 5, 5, 1.5, DUST, 0.6, 2.4) end
				chunks(G + V(0, 0.4, 2), 7, 10, STONE2)
			end
			if every(t, dt, 9) then FX.Shake(0.5) end
			bolt(G + V(0, 58, 4), G + V(0, 0.4, 4), 4.4 * (1 - inn(seg(k, 0, 0.36), 1.6)), 1, t)
			zap(t, 0.9 - 0.7 * k, 0.28, function(i)
				local o = titan.joints.chest.Position + V(0, (i % 4 - 1.7) * 3, 0)
				local a = i * 2.4 + floor(t * 16) * 0.7
				return o + V(cos(a) * 3, 0, sin(a) * 2), o + V(cos(a + 0.5) * 6, sin(a * 2) * 2.4, sin(a + 0.5) * 3)
			end)
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * 9, 7, -13)), 0.6
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * -10, 12, -10)), 0.45
			cam(G + V(side * (8 - 2 * k), 2.2, lerp(-19, -21, up)), G + V(0, lerp(5, 10.8, up), 0), lerp(54, 60, up), side * lerp(-6, 5, k))
		end)
		zap(0, 0, 0); bolt(G, G, 0, 0, 0)

		-- back, and over
		local RELEASE = 1.38
		local target = V(0, FLOOR + 10.5, BOSS.Z + 7)
		local lensA, lensB = V(29, FLOOR + 8, -10), V(27, FLOOR + 7, -15)
		local seeA, seeB = V(G.X * 0.6, FLOOR + 11.5, -9), V(0, FLOOR + 10, -21)
		hide(function(at) return at.X > 13 or (abs(at.X - G.X) < 8 and at.Z > G.Z - 11) end)
		run(c, RELEASE, function(k)
			local coil, go = out(seg(k, 0, 0.5)), inn(seg(k, 0.5, 1), 1.7)
			titan.Set(base, mix(mix(HOIST, COIL, coil), HURL, go))
			carry(V(0, 1.85, 0.5):Lerp(V(0, 0.9, -1.7), go), A(-0.9 * go, 0.4, 0))
			vent(0.8)
			if go > 0 and c.once("heave") then FX.Sound("swing", 0.45, 1.7); FX.SpeedLines(0.4, BONE) end
			lampA.CFrame, lightA.Brightness = CFrame.new(16, FLOOR + 15, -6), 0.6
			lampB.CFrame, lightB.Brightness = CFrame.new(16, FLOOR + 12, -26), 0.45
			cam(lensA, seeA, 62, 3)
		end)
		local from = held
		local spin = CFrame.identity
		FX.Shake(0.9)
		run(c, hit, function(k, dt, t)
			local go = k ^ 1.15
			titan.Set(base, HURL)
			spin = A(-5.5 * go, 0, 0.5 * go)
			local at = from.Position:Lerp(target, go) + V(0, 2.4 * sin(go * pi), 0)
			rock.Set(CFrame.new(at) * spin * from.Rotation)
			if every(t, dt, 24) then FX.Puffs(at + V(0, 0, 4), 3, 3, 1.5, DUST, 0.4, 1) end
			vent(0.6)
			local e = smooth(k)
			cam(lensA:Lerp(lensB, e), seeA:Lerp(seeB, e), lerp(62, 58, e), lerp(3, -4, e))
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(TAN, 0.3); FX.Shake(1.25)
		FX.Sound("rock", 0.5, 1.9); FX.Sound("boom", 0.45, 1.8); FX.Sound("land", 0.5, 1.2)
		local across = CFrame.new(target + V(0, 0, 2)) * A(pi / 2, 0, 0)
		hoop(across, 2, 16, BONE, 0.44); hoop(across * CFrame.new(0, 0.7, 0), 1.4, 10, TAN, 0.36)
		hoop(V(0, FLOOR + 0.35, target.Z), 3, 22, TAN, 0.5)
		spark(target + V(4, 1, 3), 5, BONE)
		chunks(target, 12, 17, STONE); chunks(target + V(0, -4, 2), 9, 12, STONE2)
		FX.Puffs(target + V(0, -2, 1), 9, 12, 2.4, DUST, 0.6, 2); FX.Puffs(V(0, FLOOR + 0.6, target.Z + 2), 9, 13, 1.9, DUST, 0.7, 1.8)
		local rest = CFrame.new(target) * A(-5.5, 0, 0.5) * from.Rotation
		watch(c, function(k, t)
			rock.Set(rest, math.max(t - hit, 0.001))
			titan.Set(base, mix(HURL, GRIP, 0.15 * k))
			local gone = smooth(seg(t, hit + 0.2, hit + 0.46))
			if gone > 0 then
				titan.Fade(gone)
				if c.once("steam") then
					for y = 0, 2 do FX.Puffs(G + V(0, 2 + y * 5, 0), 6, 7, 2.8, STEAM, 0.55, 3) end
				end
				if c.once("unpark") then hide() end
			end
			if gone >= 1 and c.once("shell") then -- the armour closes round him
				FX.Sound("ice", 0.9, 1.1); hoop(home + V(0, 0.35, 0), 6, 1.4, TAN, 0.3); FX.Burst(home + V(0, 1.6, 0), "spark", 10, BONE, TAN, 14, 0.7, 0.35)
			end
			vent(0.6 * (1 - gone))
			lightA.Brightness, lightB.Brightness = 0.6 * (1 - gone), 0.45 * (1 - gone)
			returned(c, p, home, S)
			if gone < 0.5 then p.cf = CFrame.new(home.X, -120, home.Z) end
			settle(seg(t, hit + 0.26, c.data.Duration - 0.03), lensB, seeB, 58, -4)
		end)
	end

	------------------------------------------------------------------ R
	-- the wall they were sleeping in: courses of stone that crack, then go
	local function wall(c: any, z: number): any
		local m = inked(c, "GreatWall", EDGE)
		local W, H, D = 6.4, 4.6, 3
		local bricks, veins = {}, {}
		for row = 0, 5 do
			for col = -6, 6 do
				local x = (col + (row % 2) * 0.5) * W
				local lane = 99
				for _, l in LANES do lane = math.min(lane, abs(x - l)) end
				-- jagged stumps stay standing between the lanes and at both ends
				local stump = lane > 6.5 and row <= (abs(x) > 24 and 3 - floor(abs(col * 1.7) % 2) or 0)
				local q = solid(m, "box", (col * 3 + row * 5) % 4 == 0 and STONE2 or (col + row * 2) % 3 == 0 and hex("978A78") or STONE)
				q.Size = V(W - 0.28, H - 0.28, D)
				local at = V(x, FLOOR + (row + 0.5) * H, z)
				local d = V(x * 0.05, 0, 0)
				table.insert(bricks, {
					p = q, at = at, stump = stump, half = H * 0.32, spin = V(rng:NextNumber(-7, 7), rng:NextNumber(-5, 5), rng:NextNumber(-7, 7)),
					v = V(d.X * 9 + rng:NextNumber(-7, 7), rng:NextNumber(2, 11) + row * 1.2, -rng:NextNumber(3, 17)), lag = rng:NextNumber(0, 0.08),
				})
			end
		end
		for i = 1, 9 do -- cracks, running out from behind his chest
			local a = i / 9 * pi * 2 + 0.3
			local from = V(cos(a) * 2, 10 + sin(a) * 2, 0)
			for j = 1, 5 do
				local to = from + V(cos(a) * rng:NextNumber(3, 5.4), sin(a) * rng:NextNumber(2, 3.4), 0) + V(rng:NextNumber(-1.6, 1.6), rng:NextNumber(-1.6, 1.6), 0)
				table.insert(veins, { p = solid(m, "box", SPLIT), a = from, b = to, n = j, w = 0.75 - j * 0.1 })
				from = to
			end
		end
		return function(x0: number, crack: number, T: number) -- T = seconds since it burst; below 0 it still stands
			for _, q in bricks do
				local t = T - q.lag
				if T <= 0 or q.stump then
					q.p.CFrame = CFrame.new(q.at - V(0, 16 * smooth(seg(T, 1.6, 2.2)), 0)) * (T > 0 and A(0, 0, sin(q.at.X) * 0.04) or CFrame.identity)
				else
					t = math.max(t, 0)
					local y = q.at.Y + q.v.Y * t - 32 * t * t
					local lies = y <= FLOOR + q.half
					if lies and not q.t1 then q.t1 = t end
					local g = q.t1 or t
					q.p.CFrame = CFrame.new(q.at.X + q.v.X * g, math.max(y, FLOOR + q.half), q.at.Z + q.v.Z * g) * A(q.spin.X * g, q.spin.Y * g, q.spin.Z * g)
					q.p.Size = V(W * 0.55, H * 0.55, D * 0.8) * clamp((1.45 - T) / 0.6, 0.01, 1)
				end
			end
			for _, v in veins do
				local k = clamp(crack * 5 - (v.n - 1), 0, 1)
				if T > 0 or k <= 0 then v.p.CFrame = AWAY continue end
				local a, b = V(x0 + v.a.X, FLOOR + v.a.Y, z - D / 2 - 0.05), V(x0 + v.b.X, FLOOR + v.b.Y, z - D / 2 - 0.05)
				if b.Y < FLOOR or a.Y < FLOOR then v.p.CFrame = AWAY continue end
				b = a:Lerp(b, k)
				v.p.Size, v.p.CFrame = V(v.w, 0.12, (b - a).Magnitude + 0.4), CFrame.lookAt((a + b) / 2, b + V(0, 0.001, 0), Vector3.zAxis)
			end
		end
	end

	function scenes.ColossusMarch(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.2)
		pos = stand(c, 9, 9, 15)
		local side = pos.X > 0 and -1 or 1
		local hit = c.data.HitAt
		local zap, bolt = sparks(c, 12), thunder(c, 10, 8)
		local lampA, lightA = lantern(c, hex("FFEFD0"))
		local lampB, lightB = lantern(c, hex("FFEFD0"))
		local plume = {}
		for i = 1, 8 do plume[i] = steam(c, i <= 2 and 7 or 5.5, 14) end
		local function still()
			for i = 1, 8 do plume[i](V(0, -100, 0), Vector3.one, 0) end
		end
		-- whatever is parked where the giants stand steps out of the picture until the lens is up high again
		local parked: { BasePart } = {}
		local function clear(on: boolean)
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked) end
		end
		keep(c, Instance.new("Folder")).Destroying:Connect(function() clear(false) end)
		local beast = assaultGiant(c)
		local walkers = {}
		local stone: any
		FX.Mood(hex("C8A080"), -0.2, 0.25, -0.15)
		local mid = V(0, 1.645 * S, 0)

		-- 1. snappy hand-bite -> crisp golden glint -> instant lightning!
		run(c, 0.45, function(k, dt, t)
			for i = 1, 3 do
				if t > 0.08 * i and c.once("walker" .. i) then walkers[i] = wallColossus(c, i) end
			end
			if t > 0.30 and c.once("wall") then stone = wall(c, 32) end
			local e, shut = smooth(seg(t, 0, 0.19)), out(seg(t, 0.19, 0.25))
			local lean = rad(-7 * e - 4 * shut)
			face(p, "Open", shut > 0 and "Grin" or e > 0.7 and "Open" or "Smirk")
			p.cf = body(pos, side * 0.14, S, -0.06 * S * shut, lean)
			plant(p, 0.45, 0, 0.06 * shut, lean)
			bite(p, e + shut); p.rh = reach(1.2, -0.6, 0)
			if shut > 0 and c.once("bite") then
				bitten(c, p, 3); CameraRig.Hit(0.9); FX.Sound("sub", 0.9, 1.2)
			end
			if t > 0.33 and c.once("glint") then
				spark(c.rig:HandWorld(true).Position + V(0, 0.2, -1.2), 2.6, GOLD); FX.Sound("tick", 1.1, 1.3); FX.Sound("zap", 0.7, 1)
			end
			local h = c.rig:HandWorld(true).Position
			zap(t, 0.2 + 0.2 * e + 0.6 * shut, 0.12 + 0.05 * shut, function(i)
				local a = i / 12 * pi * 2 + floor(t * 16) * 0.8
				local o = V(cos(a), sin(a), -0.35)
				if shut > 0 and i > 6 then return pos + mid + o * 1.75 * S + V(0, 0, 2), pos + mid + o * 2.5 * S + V(0, 0, 2) end
				return h + o * 0.4 * S, h + V(o.X, -abs(o.Y), o.Z) * (0.75 + 0.45 * shut) * S
			end)
			lampA.CFrame, lightA.Brightness = CFrame.new(pos + V(side * 5, 7, -8)), 0.12 + 0.2 * shut
			if every(t, dt, 9) then FX.Sound("zap", 1.6, 0.3) end
			cam(over(pos + mid + V(side * -1.5, 0.1, -11.4 + 1.7 * smooth(k))), pos + mid + V(0, -0.8, 0), 40 - 3 * shut, side * lerp(-5, 3, k))
		end)

		-- 2. out of the sky, and up out of the steam
		local G = V(pos.X, FLOOR, pos.Z)
		local base = CFrame.new(G) * A(0, side * 0.16, 0)
		local CURL = pose({ drop = 2.7, lean = rad(-62), nod = rad(-28), rh = V(1.5, 1.1, -2.4), lh = V(-1.5, 1.1, -2.4), rf = CFrame.new(1.05, 0, -0.5), lf = CFrame.new(-1.05, 0, 0.8), curl = 1.4 })
		local TALL = pose({ drop = 0.22, lean = rad(4), nod = rad(-13), rh = V(2.55, 4.3, -0.85), lh = V(-2.55, 4.3, -0.85), rf = CFrame.new(1.05, 0, -0.35) * A(0, -0.2, 0), lf = CFrame.new(-1.05, 0, 0.45) * A(0, 0.25, 0), curl = 1.4 })
		local INHALE = pose({ drop = 0.55, lean = rad(-20), nod = rad(-18), rh = V(1.7, 4.2, -1.9), lh = V(-1.7, 4.2, -1.9), rf = TALL.rf, lf = TALL.lf, curl = 1.2 })
		local ROAR = pose({ drop = 0.4, lean = rad(17), nod = rad(15), jaw = rad(40), rh = V(4.4, 6.5, -0.7), lh = V(-4.4, 6.5, -0.7), rf = CFrame.new(1.2, 0, -0.45) * A(0, -0.25, 0), lf = CFrame.new(-1.2, 0, 0.5) * A(0, 0.3, 0), curl = 0.5 })
		local function vent(power: number) -- steam off his shoulders, his back and round his feet
			local J = beast.joints
			if not J.chest then return end
			plume[1](J.chest * V(2.4, 1.6, 1.8), V(1.5, 0.5, 1.5), 9 * power)
			plume[2](J.chest * V(-2.4, 1.6, 1.8), V(1.5, 0.5, 1.5), 9 * power)
			plume[3](G + V(4.5, 0.5, 1), V(5, 0.4, 5), 14 * power)
			plume[4](G + V(-4.5, 0.5, 1), V(5, 0.4, 5), 14 * power)
			plume[5](J.pelvis * V(0, 1, 2.4), V(3, 1, 1), 7 * power)
		end
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Z > -16 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(parked, b)
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, d) end
				end
			end
		end
		local low = G + V(side * 7, 1.7, -17.5)
		run(c, 1.02, function(k, dt, t)
			local down = seg(t, 0.45, 0.54)
			stone(G.X, 0, -1); clear(true)
			local up = smooth(seg(t, 0.60, 0.98))
			if down < 1 then
				face(p, "Shut", "Open")
				p.cf = body(pos, 0, S, 0, rad(16)); p.rh, p.lh = reach(1.6, 0.5, 0.2), reach(-1.6, 0.5, 0.2)
			else
				if c.once("strike") then
					CameraRig.Hit(1.3); FX.ImpactFrame(GOLD, 0.3); FX.Shake(1.3); FX.Flash(GOLD, 0.2, 0.22)
					FX.Sound("thunder", 0.6, 1.8); FX.Sound("blastBig", 0.8, 1.2)
					hoop(G + V(0, 0.35, 0), 2, 24, GOLD, 0.6); hoop(G + V(0, 0.6, 0), 1.5, 15, WHITE, 0.5)
					FX.Puffs(G + V(0, 1, 5), 9, 9, 2.6, STEAM, 1, 3); FX.Puffs(G + V(0, 6, 9), 7, 9, 2.8, STEAM, 0.9, 7) -- behind him: the lens is close
					for x = -1, 1, 2 do FX.Puffs(G + V(x * 7, 0.8, 1), 5, 4.5, 2, STEAM, 0.9, 2) end
					chunks(G + V(0, 0.4, 0), 12, 18, hex("4A4650"))
				end
				if not CameraRig.Held() then
					p.cf = CFrame.new(G.X, -120, G.Z) -- the hero is inside from here on
					local q = mix(CURL, TALL, up)
					q.nod += rad(10) * sin(up * pi)
					beast.Set(base * CFrame.new(sin(t * 60) * 0.05 * (1 - up), -5 * (1 - out(seg(t, 0.54, 0.80), 2)), 0), q)
				end
				vent(1)
			end
			if k > 0.42 and c.once("rise") then FX.Sound("void", 0.8, 1, 0.7); FX.Sound("boom", 0.5, 1); FX.Puffs(G + V(0, 0.8, 0), 9, 10, 1.5, STEAM, 0.8, 1.6) end
			if every(t, dt, 9) and k < 0.75 then FX.Shake(0.8); FX.Sound("zap", 0.9 + k * 0.5, 0.5) end
			bolt(G + V(0, 58, 3), G + V(0, 0.4, 3), 5 * (1 - inn(seg(k, 0.12, 0.62), 1.6)), down, t)
			zap(t, down < 1 and 0 or 1 - 0.55 * k, 0.34, function(i)
				local J = beast.joints
				local o = (J.chest and J.chest.Position or G + V(0, 6, 0)) + V(0, (i % 4 - 1.7) * 3, 0)
				local a = i * 2.4 + floor(t * 16) * 0.7
				return o + V(cos(a) * 3, 0, sin(a) * 2 - 1), o + V(cos(a + 0.5) * 6, sin(a * 2) * 2.4, sin(a + 0.5) * 3 - 1)
			end)
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * 9, 8, -13)), 0.45
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * -9, 15, -9)), 0.35
			local tilt = smooth(seg(k, 0.12, 0.8))
			cam(low + V(side * -2 * k, 0, 0.5 * k), G + V(0, lerp(3.4, 9.6, tilt), 0), lerp(52, 60, tilt), side * lerp(-9, 5, k))
		end)

		-- The first step: punchy ~0.95s dramatic slow-mo lift -> brief 0.14s stillness -> crushing triple stomp!
		local LIFTED, FALLS = 2.60, 2.74
		local PEAK = 0.5 ^ (1 / 1.25) -- where a foot is highest on its way
		local GAP, FIRST = 0.45, GameConfig.PADDLE_Z - 12
		local STRIDE = (FIRST - (BOSS.Z + 6)) / 3
		local function landing(n: number): number -- z of step n; before the first they stand in the wall
			return n <= -1 and 41 or n == 0 and 35 or FIRST - (n - 1) * STRIDE
		end
		local function march(i: number, T: number, t: number) -- T = seconds since the first foot came down
			if T > 0 then T = math.max(0, T - (i - 1) * 0.08) end -- the first step together, then they fall out of step
			local n = T < 0 and 0 or floor(T / GAP) + 1 -- the last foot that landed (0 before the first)
			local first = t < FALLS and PEAK * smooth(seg(t, 1.65, LIFTED)) or lerp(PEAK, 1, inn(seg(t, FALLS, hit), 2))
			local feet = { [0] = 0, [1] = 0 }
			local highs = { [0] = 0, [1] = 0 }
			for which = 0, 1 do -- odd steps are the right foot
				local step = (n + 1) % 2 == which and n + 1 or n + 2 -- where this foot is off to next
				local from, to = (step - 2) * GAP - 0.2, (step - 1) * GAP
				local k = step == 1 and first or seg(T, from, to)
				feet[which] = lerp(landing(step - 2), landing(step), smooth(k ^ 1.25))
				highs[which] = sin(k ^ 1.25 * pi) * (step == 1 and 1.45 or 1)
			end
			local a = landing(n) + (n <= 0 and 1.5 or 5.2)
			local b = landing(n + 1) + 5.2
			local k = n <= 0 and first or T / GAP - (n - 1)
			local z = lerp(a, b, k * k * (3 - 2 * k) * 0.6 + k * 0.4)
			local x = LANES[i]
			local g = walkers[i]
			local s = g.s
			local bump = abs(sin(clamp(k, 0, 1) * pi))
			local arms = clamp((feet[1] - feet[0]) / 12, -1, 1)
			g.Set(CFrame.new(x, FLOOR, z), pose({
				drop = 0.62 - 0.3 * bump, lean = rad(-13 - 3 * bump), nod = rad(-6 + 5 * sin(t * 3 + i)), turn = (i - 2) * 0.1 + sin(t * 2 + i * 2) * 0.05,
				twist = arms * 0.22, jaw = rad(9 + (n <= 0 and 16 or 6) * bump), curl = 0.42,
				rh = V(2.0, 3.6 + 0.6 * abs(arms), -0.6 + arms * 2.1), lh = V(-2.0, 3.6 + 0.6 * abs(arms), -0.6 - arms * 2.1),
				rf = CFrame.new(0.6, highs[1] * 2.5, (feet[1] - z) / s) * A(rad(-14 * highs[1]), 0, 0),
				lf = CFrame.new(-0.6, highs[0] * 2.5, (feet[0] - z) / s) * A(rad(-14 * highs[0]), 0, 0),
			}))
			return V(x + (n % 2 == 1 and 1 or -1) * 0.6 * s, FLOOR, landing(n)), z, n
		end
		local function billow(power: number)
			for i, g in walkers do
				local J = g.joints
				plume[i](J.chest * V(0, 2, 1.6), V(5, 0.6, 1), 13 * power)
				plume[i + 3](J.pelvis.Position * V(1, 0, 1) + V(0, FLOOR + 0.5, 0), V(7, 0.4, 6), 13 * power)
			end
		end
		local function crash(at: Vector3, power: number)
			hoop(at + V(0, 0.35, 0), 1.6, 9 * power, DUST, 0.45)
			FX.Puffs(at + V(0, 0.6, 0), 6, 7 * power, 1.7, STEAM, 0.65, 2.2); chunks(at + V(0, 0.4, 0), 5, 11, STONE2)
		end
		-- the stone falls cleanly out of the way during the punchier slow-mo reveal
		local burst = 1.30
		local function fallen(t: number): number
			return t < burst and t - burst or t < hit and (t - burst) * 1.15 or (hit - burst) * 1.15 + (t - hit) * 1.8
		end

		-- 3. the voice that brings the wall down
		zap(0, 0, 0); bolt(G, G, 0, 0, 0)
		local ringInk = inked(c, "Roar", EDGE)
		local rings = {}
		for i = 1, 6 do rings[i] = solid(ringInk, "ring", i % 3 == 0 and GOLD or i % 3 == 1 and PALE or BONE) end
		local ringBase = (Kit:WaitForChild("FX_Ring") :: BasePart).Size
		local eye3 = G + V(side * -5, 7, -20)
		run(c, 1.65, function(k, dt, t)
			local breath, yell = smooth(seg(t, 1.02, 1.13)), out(seg(t, 1.14, 1.24), 2.4)
			local q = mix(mix(TALL, INHALE, breath), ROAR, yell)
			q.nod += sin(t * 48) * 0.012 * yell
			q.jaw += sin(t * 61) * 0.03 * yell
			beast.Set(base * CFrame.new(sin(t * 55) * 0.05 * yell, 0, 0), q)
			stone(G.X, seg(t, 1.14, burst - 0.01), fallen(t))
			if t > burst then
				for i = 1, 3 do march(i, t - hit, t) end -- shapes behind the dust
			end
			vent(1)
			if yell > 0 and c.once("roar") then
				FX.Sound("blastBig", 0.6, 1.5); FX.Sound("void", 0.6, 1.8, 0.9); FX.SpeedLines(0.45, PALE); FX.Shake(1.2)
				hoop(G + V(0, 0.4, 0), 3, 22, PALE, 0.5)
			end
			if t > burst and c.once("burst") then
				CameraRig.Hit(0.6); FX.Shake(1.3); FX.Sound("rock", 0.5, 1.8); FX.Sound("blastBig", 0.6, 1.6)
				for x = -3, 3 do FX.Puffs(V(x * 9, FLOOR + 3 + abs(x) % 2 * 5, 29), 4, 8, 2.6, DUST, 1.1, 4) end
			end
			if yell > 0 and every(t, dt, 10) then FX.Shake(1.1) end
			local J = beast.joints
			local mouth = J.head and J.head * V(0, 0.3, -1.3) or G + V(0, 12, 0)
			local across = CFrame.lookAt(mouth, eye3 + V(0, -1, 0)) * A(pi / 2, 0, 0)
			for i, r in rings do
				local w = (t - 1.14 - i * 0.06) / 0.36
				local z = w > 0 and w % 1 or 0
				if w <= 0 or t + (1 - z) * 0.36 > 1.72 then r.CFrame = AWAY continue end
				local d = lerp(2.6, 14, out(z, 1.5))
				r.Size, r.Transparency = V(ringBase.X * d, 0.5 * (1 - z) + 0.04, ringBase.Z * d), clamp(z * 1.3 - 0.3, 0, 1)
				r.CFrame = across * CFrame.new(0, -1 - z * 5, 0) -- off his face, towards the lens
			end
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * -9, 13, -14)), 0.5
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * 13, 11, -8)), 0.35
			cam(eye3 + V(0, 0, -2.5 * out(seg(t, 1.14, 1.35))), G + V(0, 8.6, 2), lerp(52, 60, out(seg(t, 1.14, 1.30))), side * lerp(3, -3, k))
		end)
		for _, r in rings do r.CFrame = AWAY end

		-- 3. the slow one. Embers for a sky, steam down the street, and the lens climbs from their feet to their eyes
		beast.Away(); still()
		FX.Mood(hex("D0502A"), -0.16, 0.12, -0.05)
		local sky = solid(FX.Folder, "box", hex("6E1F16"))
		keep(c, sky)
		sky.Size, sky.CFrame = V(460, 190, 1), CFrame.new(0, FLOOR + 60, 100)
		local paint = Instance.new("SurfaceGui")
		paint.Face, paint.LightInfluence, paint.CanvasSize, paint.Parent = Enum.NormalId.Front, 0, Vector2.new(920, 380), sky
		local air = Instance.new("Frame")
		air.Size, air.BorderSizePixel, air.BackgroundColor3, air.Parent = UDim2.fromScale(1, 1), 0, WHITE, paint
		local fade = Instance.new("UIGradient")
		fade.Rotation, fade.Parent = 90, air
		fade.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, hex("2A0B0C")), ColorSequenceKeypoint.new(0.4, hex("6E1C14")), ColorSequenceKeypoint.new(0.62, hex("B4431C")),
			ColorSequenceKeypoint.new(0.78, hex("E08A34")), ColorSequenceKeypoint.new(1, hex("F0C070")),
		})
		for i, d in { { 150, hex("C85A22") }, { 118, hex("E59A3E") }, { 92, hex("FBD98A") } } do -- a low sun behind the one in the middle
			local disc = Instance.new("Frame")
			disc.AnchorPoint, disc.Position, disc.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.63), UDim2.fromOffset(d[1] :: number, d[1] :: number)
			disc.BackgroundColor3, disc.BorderSizePixel, disc.ZIndex = d[2] :: Color3, 0, i + 1
			local round = Instance.new("UICorner")
			round.CornerRadius, round.Parent, disc.Parent = UDim.new(1, 0), disc, paint
		end
		local ashHub = solid(FX.Folder, "box", STEAM)
		keep(c, ashHub)
		ashHub.Transparency, ashHub.Size, ashHub.CFrame = 1, V(34, 16, 14), CFrame.new(0, FLOOR + 9, 18)
		local ash = Instance.new("ParticleEmitter")
		ash.Texture, ash.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(hex("FFC25A"), hex("7A3A26"))
		ash.LightEmission, ash.LightInfluence, ash.Rate, ash.TimeScale = 0, 0, 70, 0.6
		ash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12, 0.05), NumberSequenceKeypoint.new(0.6, 0.3, 0.14), NumberSequenceKeypoint.new(1, 0) })
		ash.Transparency, ash.Lifetime, ash.Speed = NumberSequence.new(0.1), NumberRange.new(1.6, 2.6), NumberRange.new(1, 3)
		ash.SpreadAngle, ash.Acceleration, ash.Parent = Vector2.new(180, 180), V(side * -4, 1.2, -2), ashHub
		ash:Emit(60)
		for x = -2, 2 do FX.Puffs(V(x * 13, FLOOR + 0.8, 27), 4, 8, 1.4, STEAM, 1, 1.2) end
		FX.Sound("sub", 0.5, 1.8); FX.Sound("void", 0.45, 1.6, 1.6)
		local eye4, look4 = V(4 * side, FLOOR + 1.5, 6), V(0, FLOOR + 11.2, 32)
		local function giants(t: number, power: number)
			stone(G.X, 1, fallen(t))
			for i = 1, 3 do march(i, t - hit, t) end
			billow(power)
			plume[7](V(-15, FLOOR + 0.8, 25), V(20, 0.6, 8), 9 * power)
			plume[8](V(15, FLOOR + 0.8, 25), V(20, 0.6, 8), 9 * power)
			lampA.CFrame, lightA.Brightness = CFrame.new(-17, FLOOR + 14, 8), 0.7
			lampB.CFrame, lightB.Brightness = CFrame.new(17, FLOOR + 14, 8), 0.7
		end
		run(c, LIFTED, function(k, dt, t)
			giants(t, 0.8)
			if t > 1.95 and c.once("groan") then FX.Sound("void", 0.35, 1.8, 1); FX.Sound("rock", 0.35, 0.9) end
			for i = 1, 3 do
				if t > 2.05 + i * 0.12 and c.once("eyes" .. i) then
					for x = -1, 1, 2 do spark(walkers[i].joints.head * (V(x * 0.23, 0.77, -0.75) * walkers[i].s), 1.5, PALE) end
					FX.Sound("tick", 0.6, 1)
				end
			end
			if every(t, dt, 5) then FX.Shake(0.25) end
			local e = smooth(seg(k, 0.02, 0.8))
			cam(V(9 * side, FLOOR + 1.1, 10):Lerp(eye4, e), V(3 * side, FLOOR + 3, 32):Lerp(look4, e), lerp(50, 61, e), side * lerp(-7, 2, e))
		end)

		-- 4. brief stillness -> crushing triple stomp
		run(c, hit, function(_, _, t)
			local go = inn(seg(t, FALLS, hit), 2)
			ash.TimeScale = go > 0 and 1 or 0.08
			giants(t, go > 0 and 0.8 or 0)
			if go > 0 and c.once("fall") then FX.Sound("swing", 0.35, 1.8) end
			cam(eye4 + V(0, 0.3 * go, 0.8 * seg(t, LIFTED, FALLS)), look4 - V(0, 2.4 * go, 0), lerp(61, 64, go), 2 * side)
		end)
		local last4 = eye4 + V(0, 0.3, 0.8)
		CameraRig.Hit(1.5); FX.ImpactFrame(AMBER, 0.4); FX.Shake(1.3)
		FX.Sound("boom", 0.4, 1.9); FX.Sound("rock", 0.5, 1.4); FX.Sound("sub", 0.6, 1.4)
		for i = 1, 3 do crash(V(LANES[i] + 1.1, FLOOR, FIRST), 1.8) end
		for x = -3, 3 do FX.Puffs(V(x * 9, FLOOR + 0.6, FIRST - 5), 4, 7, 1.9, DUST, 0.8, 1.6) end
		local stepped = { 1, 1, 1 }
		-- 5. hold on the impact, then up above their shoulders and along with them, into the boss
		local cut, home5 = hit + 0.28, 3.92
		local eyeH, lookH = V(33 * side, FLOOR + 25, 42), V(0, FLOOR + 8, 8)
		local eye5, look5 = V(23 * side, FLOOR + 36, 40), V(0, FLOOR + 5, -10)
		watch(c, function(_, t)
			stone(G.X, 1, fallen(t))
			local gone = smooth(seg(t, 4.18, c.data.Duration - 0.03))
			for i = 1, 3 do
				local at, z, n = march(i, t - hit, t)
				if n > stepped[i] then
					stepped[i] = n
					crash(at, 1.3); FX.Shake(1.3); FX.Sound("land", 0.5, 1.2)
				end
				if gone > 0 then
					walkers[i].Fade(gone) -- back to steam before the raid goes on
					if c.once("gone" .. i) then
						for y = 0, 2 do FX.Puffs(V(LANES[i], FLOOR + 2 + y * 6, z - 3), 5, 6, 2.8, STEAM, 0.6, 3) end
					end
				end
			end
			if gone > 0 and c.once("clear") then FX.Mood(nil, 0, 0.35) end
			billow(0.45 * (1 - gone))
			plume[7](V(0, -100, 0), Vector3.one, 0); plume[8](V(0, -100, 0), Vector3.one, 0)
			lampA.CFrame, lampB.CFrame = CFrame.new(-20, FLOOR + 26, 14), CFrame.new(20, FLOOR + 26, 14)
			lightA.Brightness, lightB.Brightness = 0.6 * (1 - gone), 0.6 * (1 - gone)
			-- once the lens is up high he is back where the ball is, one arm out: go
			face(p, "Open", "Open")
			p.scale = small
			p.cf = t < cut and CFrame.new(home.X, -120, home.Z) or body(home, 0, small, 0, rad(-9))
			plant(p, 0.5, 0.25, 0, rad(-9))
			p.rh, p.lh, p.fist = reach(0.55, 0.25, -1.75, 8), reach(-1.25, -0.4, 0.3), 1
			if t < cut then
				cam(last4, look4 - V(0, 2.4, 0), 64, 2 * side)
			else
				if c.once("unpark") then clear(false); ash.Rate = 0 end
				local e = smooth(seg(t, cut, home5 + 0.1))
				settle(seg(t, home5 - 0.1, c.data.Duration - 0.04), eyeH:Lerp(eye5, e), lookH:Lerp(look5, e), 58, 3 * side)
			end
		end)
	end

	return scenes
end
