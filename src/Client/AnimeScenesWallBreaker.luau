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

	------------------------------------------------------------------ Q
	function scenes.LightningGiantForm(c)
		local p, S, pos = begin(c)
		pos = stand(c, 22, 0, 36)
		local hit = c.data.HitAt
		local side = pos.X > 8 and -1 or 1
		local zap, bolt = sparks(c, 9), thunder(c, 9, 6)
		local puff = steam(c, 3.4, 13)
		local lamp, light = lantern(c, hex("FFEBA8"))
		local mid = V(0, 1.645 * S, 0) -- the middle of his body
		local function wrist(t: number, power: number, r: number)
			local h = c.rig:HandWorld(true).Position
			zap(t, power, 0.1, function(i)
				if i <= 4 then
					local a, b = arm(c, true, 0.35 + i * 0.1, i * 1.9 + t * 6, 0.32 * S), arm(c, true, 0.65 + i * 0.1, i * 1.9 + t * 6 + 1.8, 0.42 * S)
					return a, b
				end
				local a = i * 1.26 + floor(t * 16) * 0.9
				local o = V(cos(a), sin(a), 0.3)
				return h + o * 0.42 * S, h + V(cos(a + 0.8), sin(a + 0.8), 0.3) * r * S
			end)
		end
		run(c, 0.45, function(k, _, t) -- he has done this before. It still hurts
			local e = smooth(k * 1.15)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi + side * 0.16, S, 0, rad(-5 * e))
			plant(p, 0.42, 0.08, 0, rad(-5 * e))
			bite(p, e); p.rh = reach(1.2, -0.55, -0.1)
			if e > 0.75 then p.mouth = "MouthOpen" end
			wrist(t, 0.25 + 0.6 * k, 0.85)
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(-2, 5, 6)), 0.2 + 0.1 * k
			if c.once("hum") then FX.Sound("charge", 1.2, 0.9) end
			cam(pos + mid + V(side * -1.6, -0.1, 9.6 - 1.2 * k), pos + mid + V(0.1 * side, -0.75, 0), 41, side * 3)
		end)
		local crown = pos + V(0, 12, 0)
		run(c, 0.86, function(k, dt, t) -- teeth. The sky answers
			face(p, "Open", "Grin")
			p.cf = body(pos, pi + side * 0.16, S, -0.12 * S, rad(-11))
			plant(p, 0.55, 0.15, 0.12, rad(-11))
			bite(p, 1 + out(k * 5)); p.rh = reach(1.25, -0.35, 0.35); p.fist = 1.1
			if c.once("bite") then bitten(c, p, 2.4); CameraRig.Hit(0.7) end
			local wide = smooth(seg(k, 0.2, 0.6))
			local r = lerp(9, 2.2, inn(k, 2)) -- arcs circling in over his head
			zap(t, 0.5 + 0.5 * k, 0.12 + 0.24 * wide, function(i)
				if wide < 0.3 then
					local h, a = c.rig:HandWorld(true).Position, i * 0.7
					return h + V(cos(a), sin(a), 0.3) * 0.4 * S, h + V(cos(a), sin(a), 0.3) * 1.1 * S
				end
				local a = i / 9 * pi * 2 + t * 7
				return crown + V(cos(a) * r, sin(i * 2.4) * 1.6, sin(a) * r), crown + V(cos(a + 1.1) * r * 0.75, sin(i * 1.3) * 1.2, sin(a + 1.1) * r * 0.75)
			end)
			if every(t, dt, 12) then FX.Sound("zap", 1.3 + k * 0.6, 0.5); FX.Shake(0.35) end
			light.Brightness = 0.2 + 0.15 * k
			cam(pos + mid + V(side * lerp(-1.6, 5, wide), lerp(-0.1, -1.3, wide), lerp(8.4, 15.5, wide)), pos + mid + V(0, lerp(-0.75, 3.4, wide), 0), lerp(41, 60, wide), side * lerp(3, -5, wide))
		end)
		local eye, look = pos + mid + V(side * 5, -1.3, 15.5), pos + mid + V(0, 3.4, 0)
		local sky = pos + V(0, 46, -2)
		run(c, hit, function(k, dt, t) -- a first thin stroke finds him, then the rest comes down it
			local caught = out(seg(k, 0.36, 0.7))
			face(p, caught > 0 and "Shut" or "Open", caught > 0 and "Open" or "Grin")
			local lean = rad(lerp(-11, 24, caught))
			p.cf = body(pos, pi + side * 0.16 + sin(t * 70) * 0.02 * caught, S, (0.5 * caught) * S, lean)
			p.rf, p.lf = CFrame.new(0.5, -1.45, 0.1 - 0.3 * caught) * A(rad(-20 * caught), 0, 0), CFrame.new(-0.5, -1.4, -0.1 - 0.25 * caught) * A(rad(-26 * caught), 0, 0)
			p.lh = reach(-0.13, -0.5, -1.27, 46, -60, 14):Lerp(reach(-1.7, 0.62, 0.2, 40), caught)
			p.rh = reach(1.25, -0.35, 0.35):Lerp(reach(1.7, 0.62, 0.2, 40), caught)
			if caught > 0 and c.once("touch") then
				FX.Sound("thunder", 1.5, 1); FX.Shake(1.2); hoop(pos + V(0, 0.35, 0), 1, 8, GOLD, 0.35)
			end
			bolt(sky, pos + V(0, 1.5, 0), 0.7 + 0.5 * k, seg(k, 0, 0.36), t)
			local a0 = pos + mid
			zap(t, 0.9, 0.2, function(i)
				local a = i / 9 * pi * 2 + floor(t * 16) * 0.8
				local o = V(cos(a), sin(a * 1.7) * 0.8, sin(a))
				return a0 + o * 1.3 * S, a0 + o * (3.4 + i % 3)
			end)
			puff(pos + V(0, 0.6, -2), V(8, 0.4, 3), 40 * caught)
			light.Brightness = 0.3 + 0.25 * caught
			cam(eye:Lerp(pos + mid + V(side * 6, -1.2, 17), k), look, 60, side * -5)
		end)
		CameraRig.Hit(1.6); FX.ImpactFrame(GOLD); FX.Shake(2.6); FX.Flash(GOLD, 0.16, 0.2)
		FX.Sound("thunder", 0.9, 1.6); FX.Sound("boom", 0.6, 1.5)
		hoop(pos + V(0, 0.35, 0), 1.5, 17, GOLD, 0.5); hoop(pos + V(0, 0.6, 0), 1, 11, WHITE, 0.4)
		FX.Puffs(pos + V(0, 0.6, -1.5), 13, 17, 1.9, STEAM, 0.8, 2.2); FX.Puffs(pos + V(0, 3, -4), 6, 11, 1.7, STEAM, 0.65, 6)
		chunks(pos + V(0, 0.4, 0), 9, 13, hex("4A4650"))
		zap(0, 0, 0)
		local from, to = pos + mid + V(side * 6, -1.2, 17), look
		watch(c, function(k, t) -- bigger, steaming, and very awake
			local big, calm = out(k * 3), smooth(seg(k, 0.35, 0.85))
			local z = S * lerp(1, c.data.RadiusMult or 1.35, big)
			face(p, k < 0.3 and "Shut" or "Open", "Open")
			p.scale = z
			p.cf = body(pos, pi * (1 - calm), z, 0.5 * S * (1 - out(k * 2.2)), rad(24 * (1 - calm)))
			p.rf, p.lf = CFrame.new(0.5, -1.45, 0), CFrame.new(-0.5, -1.45, 0)
			p.rh, p.lh = reach(1.7, 0.62, 0.2, 40):Lerp(reach(1.35, -0.2, -0.4), calm), reach(-1.7, 0.62, 0.2, 40):Lerp(reach(-1.35, -0.2, -0.4), calm)
			bolt(sky, pos + V(0, 0.4, 0), 4.2 * (1 - inn(seg(k, 0.08, 0.5), 2)), 1, t)
			puff(pos + V(0, 0.6, -2), V(10, 0.4, 4), 60 * (1 - k))
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(0, 9, 5)), 0.7 * (1 - k)
			settle(seg(k, 0.42, 1), from, to, 60, side * -5)
		end)
	end

	------------------------------------------------------------------ E
	function scenes.Hardening(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, -4, 34)
		local hit = c.data.HitAt
		local side = -1 -- the lens is on the side of the arm that matters
		local lamp, light = lantern(c, hex("FFE9CF"))
		-- plates for the right arm: s = where along it, a = round it, at = when it snaps on
		local shell = inked(c, "HardShell", SPLIT)
		local plates = {}
		for i = 1, 14 do
			local row = floor((i - 1) / 4)
			plates[i] = { p = solid(shell, "spike", i % 3 == 0 and BONE or i % 3 == 1 and TAN or hex("DCC4A6")), s = 0.3 + row * 0.2, a = i * pi / 2 + row * 0.8, at = 0.08 + i * 0.025 + row * 0.015, n = i }
		end
		local claws = {}
		for i = 1, 4 do claws[i] = { p = solid(shell, "spike", i % 2 == 0 and BONE or TAN), x = (i - 2.5) * 0.16, at = 0.4 + i * 0.02 } end
		local function harden(t: number)
			for _, q in plates do
				local k = seg(t, q.at, q.at + 0.09)
				if k <= 0 then q.p.CFrame = AWAY continue end
				local at, o, way = arm(c, false, q.s, q.a, lerp(1.6, 0.2, inn(k, 2)) * S)
				q.p.Size = V(0.42, 0.86, 0.24) * S * (0.6 + 0.4 * k)
				q.p.CFrame = along(at, o * 0.62 - way * 0.75) * A(0, q.n, 0)
				if k >= 1 and c.once("snap" .. q.n) and q.n % 2 == 0 then FX.Sound("ice", 1.1 + q.n * 0.03, 0.5); FX.Shake(0.25) end
			end
			local z = S * (p.fist or 1)
			local h = c.rig:HandWorld()
			for i, q in claws do
				local k = out(seg(t, q.at, q.at + 0.08))
				if k <= 0 then q.p.CFrame = AWAY continue end
				q.p.Size = V(0.17, 0.62 * k, 0.17) * z
				q.p.CFrame = h * CFrame.new(q.x * z, 0.1 * z, -0.34 * z) * A(rad(-78), 0, rad((i - 2.5) * -9))
			end
		end
		local UP, DOWN = reach(1.5, 1.12, -0.4, 78), reach(0.6, -0.92, -1.3, -40)
		local function kneel(e: number, lean: number)
			local up = A(-lean, 0, 0)
			local drop = 0.46 * e
			p.rf = up * CFrame.new(0.55 + 0.1 * e, drop - 1.45, -0.42 * e)
			p.lf = up * CFrame.new(-0.55, drop - 1.45, 0.62 * e) * A(rad(-52 * e), 0, 0)
			return -drop * S
		end
		local yaw = pi + side * 0.3
		run(c, 0.5, function(k, _, t) -- down on one knee, the arm goes up and turns to crystal
			local e = out(k * 1.8)
			local lean = rad(8 * e)
			face(p, k < 0.25 and "Shut" or "Open", "Smirk")
			p.cf = body(pos, yaw, S, kneel(e, lean), lean)
			p.rh, p.lh = reach(1.2, -0.3, -0.3):Lerp(UP, e), reach(-1.2, -0.4, -0.3):Lerp(reach(-0.72, -0.72, -0.95), e)
			p.fist, p.armWidth = 1 + 0.28 * e, 0.13 + 0.06 * e
			harden(t)
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(side * 4, 6, 7)), 0.2
			cam(pos + V(side * 4.2, 2.6, 11.4 - 1.6 * k), pos + V(side * -0.3, 3.3, 0), 46, side * 4)
		end)
		local strike = 0.96
		run(c, strike, function(k, _, t) -- held for a breath, then all of him goes into it
			local coil, go = out(k * 1.6), inn(seg(k, 0.68, 1), 2)
			local lean = rad(lerp(8 + 8 * coil, -21, go))
			face(p, "Open", go > 0 and "Open" or "Grin")
			p.cf = body(pos, yaw + side * 0.25 * coil * (1 - go), S, kneel(1, lean) + 0.5 * S * sin(seg(k, 0.5, 1) * pi), lean)
			p.rh = (UP + V(0.12, 0.12, 0.35) * coil):Lerp(DOWN, go)
			p.lh = reach(-0.72, -0.72, -0.95):Lerp(reach(-1.3, 0.2, 0.55), go)
			p.fist = 1.28 + 0.12 * coil + 0.2 * go
			harden(t)
			if k > 0.2 and c.once("glint") then spark(c.rig:HandWorld().Position + V(0, 0.6, 1.4), 1.9, BONE); FX.Sound("tick", 1.4, 1.2) end
			if go > 0 and c.once("fall") then FX.Sound("swing", 0.6, 1.4); FX.SpeedLines(0.16, BONE) end
			local e = smooth(seg(k, 0.4, 1))
			cam(pos + V(side * lerp(4.2, 2, e), lerp(2.6, 5, e), lerp(9.8, 15, e)), pos + V(side * -0.3, lerp(3.3, 1.9, e), 0), lerp(46, 56, e), side * lerp(4, 0, e))
		end)
		-- where it lands. The split runs along the row, both ways
		local at = c.rig:HandWorld().Position
		at = V(at.X, FLOOR, at.Z)
		-- of the lines close by, the one with the fewest things parked on it
		local rowZ, least = at.Z, math.huge
		for _, dz in { 0.6, 2.2, 3.8, 5.4 } do
			local n = dz * 0.2
			for x = -28, 28, 4 do
				if ground(x, at.Z + dz) > FLOOR + 0.1 then n += 1 end
			end
			if n < least then rowZ, least = at.Z + dz, n end
		end
		local floorInk = keep(c, Instance.new("Model"))
		floorInk.Name, floorInk.Parent = "StreetSplit", FX.Folder
		local crystal = inked(c, "HardCrystal", SPLIT)
		local runs, spikes = {}, {}
		local function shard(x: number, z: number, far: number, tall: number, tilt: number)
			local q = solid(crystal, "spike", ({ TAN, BONE, hex("DCC4A6"), hex("B08A66") })[#spikes % 4 + 1])
			table.insert(spikes, { p = q, at = V(x, FLOOR, z), far = far, h = tall, w = clamp(tall * 0.42, 0.8, 2.2), turn = A(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 3), -tilt) })
		end
		local reachOut = 0
		for way = -1, 1, 2 do
			local a = at
			local i = 0
			while abs(a.X) < 29.5 or i < 2 do
				i += 1
				local b = V(clamp(a.X + way * rng:NextNumber(2.4, 3.6), -30, 30), FLOOR, lerp(at.Z, rowZ, math.min(1, i / 2)) + (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.3, 1.1))
				if abs(b.X - a.X) < 0.3 then break end
				local f0, f1 = abs(a.X - at.X), abs(b.X - at.X)
				reachOut = math.max(reachOut, f1)
				table.insert(runs, { a = a, b = b, f0 = f0, f1 = f1, w = clamp(1.9 - i * 0.09, 0.8, 1.9), rim = solid(floorInk, "box", TAN), gap = solid(floorInk, "box", SPLIT) })
				local tip = b + V(way * rng:NextNumber(0.6, 1.4), 0, (i % 2 == 0 and 1 or -1) * rng:NextNumber(1.6, 2.6)) -- a side crack
				table.insert(runs, { a = b, b = tip, f0 = f1, f1 = f1 + 2, w = 0.4, rim = solid(floorInk, "box", TAN), gap = solid(floorInk, "box", SPLIT) })
				local tall = 2.9 + (i * 1.7 % 2.6)
				shard(b.X, b.Z, f1, tall, way * 0.3)
				shard(b.X - way * 0.9, b.Z + 0.7, f1, tall * 0.55, way * 0.62)
				shard(b.X + way * 0.7, b.Z - 0.6, f1 + 0.5, tall * 0.45, way * -0.35)
				a = b
				if i > 24 then break end
			end
		end
		local crown = {}
		for i = 1, 13 do crown[i] = solid(crystal, "spike", i % 2 == 0 and BONE or TAN) end
		-- far = how much of the street is split (studs), tall = how far the crystal stands, sink 0..1
		local function split(far: number, tall: number, sink: number, ringK: number)
			for _, q in runs do
				local k = seg(far, q.f0, q.f1)
				if k <= 0 then continue end
				local b = q.a:Lerp(q.b, k)
				local len = (b - q.a).Magnitude
				if len < 0.05 then continue end
				local w = q.w * (1 - sink)
				local cf = CFrame.lookAt((q.a + b) / 2, b)
				q.rim.Size, q.gap.Size = V(w + 0.5 * (1 - sink) + 0.02, 0.06, len + 0.5), V(w + 0.02, 0.06, len + 0.35)
				q.rim.CFrame, q.gap.CFrame = cf + V(0, 0.05, 0), cf + V(0, 0.09, 0)
			end
			for _, q in spikes do
				local k = seg(far, q.far - 0.5, q.far + 5)
				if k <= 0 then continue end
				local h = q.h * tall * (1 - (1 - k) ^ 3 + 0.35 * sin(k * pi)) * (1 - sink)
				q.p.Size = V(q.w, math.max(h, 0.05) * 1.7, q.w)
				q.p.CFrame = CFrame.new(q.at) * q.turn * CFrame.new(0, h * 0.12, 0)
			end
			for i, q in crown do
				local a = i / 13 * pi * 2
				local h = 2.9 * sin(clamp(ringK, 0, 1) ^ 0.6 * pi)
				if h < 0.05 then q.CFrame = AWAY continue end
				local d = V(cos(a), 0, sin(a))
				q.Size = V(0.95, h * 1.6, 0.95)
				q.CFrame = along(at + d * (2 + ringK * 5) + V(0, 0.2, 0), d * 0.7 + V(0, 1, 0))
			end
		end
		CameraRig.Hit(1); FX.ImpactFrame(TAN); FX.Shake(1.8)
		FX.Sound("rock", 0.8, 1.4); FX.Sound("ice", 0.7, 1.2); FX.Sound("boom", 0.8, 1)
		hoop(at + V(0, 0.3, 0), 1, 13, BONE, 0.45); hoop(at + V(0, 0.5, 0), 0.8, 8.5, TAN, 0.36)
		FX.Puffs(at + V(0, 0.4, 0), 8, 8, 1.3, DUST, 0.55, 1.6); chunks(at + V(0, 0.3, 0), 10, 12, TAN)
		local function braced(t: number, rise: number)
			local lean = rad(lerp(-21, -2, rise))
			p.cf = body(pos, yaw, S, kneel(1 - 0.75 * rise, lean), lean)
			p.rh, p.lh = DOWN:Lerp(reach(1.0, -0.4, -0.9), rise), reach(-1.3, 0.2, 0.55):Lerp(reach(-1.2, -0.4, -0.3), rise)
			p.fist = 1.6 - 0.3 * rise
			harden(t)
		end
		local eye, look = pos + V(side * 1.5, 7.4, 18), pos + V(-pos.X * 0.25, 1.2, 0)
		run(c, hit, function(k, dt, t) -- it races away from him
			face(p, "Shut", "Open"); braced(t, 0)
			local far = reachOut * out(k, 1.5)
			split(far, 0.8, 0, k)
			if every(t, dt, 14) then
				for way = -1, 1, 2 do
					local x = at.X + way * far
					if abs(x) < 30 then FX.Puffs(V(x, FLOOR + 0.5, rowZ), 2, 2.4, 1.1, DUST, 0.45, 2.4) end
				end
				FX.Sound("rock", 1.3 + k * 0.4, 0.5); FX.Shake(0.7)
			end
			light.Brightness = 0.35
			local e = out(k, 2)
			cam((pos + V(side * 2, 5, 15)):Lerp(eye, e), (pos + V(side * -0.3, 1.9, 0)):Lerp(look, e), lerp(56, 66, e), 0)
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(BONE); FX.Shake(2.2)
		FX.Sound("rock", 0.6, 1.5); FX.Sound("ice", 0.5, 1.4)
		for _, q in spikes do
			if q.h > 3.8 then FX.Puffs(q.at + V(0, 0.4, 0), 2, 2.6, 1, DUST, 0.5, 1.5) end
		end
		watch(c, function(k, t) -- the dust thins, and he looks up
			local rise = smooth(seg(k, 0.25, 0.8))
			face(p, k < 0.18 and "Shut" or "Open", k < 0.18 and "Open" or "Grin"); braced(t, rise)
			split(99, 0.8 + 0.5 * out(k * 6), inn(seg(k, 0.55, 1), 2), 1)
			light.Brightness = 0.35 * (1 - k)
			settle(seg(k, 0.25, 1), eye, look, 66, 0)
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
		FX.Mood(hex("C8A080"), -0.2, 0.3, -0.15)
		local mid = V(0, 1.645 * S, 0)

		-- 1. the bite. He looks down the street, the lens looks back at him
		run(c, 1.0, function(k, dt, t)
			-- the big bodies are built while nobody is looking, one a beat
			for i = 1, 3 do
				if k > i * 0.13 and c.once("walker" .. i) then walkers[i] = wallColossus(c, i) end
			end
			if k > 0.5 and c.once("wall") then stone = wall(c, 32) end
			local e, shut = smooth(seg(k, 0.05, 0.52)), out(seg(k, 0.6, 0.7))
			local lean = rad(-7 * e - 4 * shut)
			face(p, "Open", shut > 0 and "Grin" or e > 0.7 and "Open" or "Smirk")
			p.cf = body(pos, side * 0.14, S, -0.06 * S * shut, lean)
			plant(p, 0.45, 0, 0.06 * shut, lean)
			bite(p, e + shut); p.rh = reach(1.2, -0.6, 0)
			if shut > 0 and c.once("bite") then
				bitten(c, p, 3); CameraRig.Hit(1.2); FX.Sound("sub", 0.9, 1.2)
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
		run(c, 2.2, function(k, dt, t)
			local down = seg(k, 0, 0.09)
			stone(G.X, 0, -1); clear(true)
			local up = smooth(seg(k, 0.16, 0.82))
			if down < 1 then
				face(p, "Shut", "Open")
				p.cf = body(pos, 0, S, 0, rad(16)); p.rh, p.lh = reach(1.6, 0.5, 0.2), reach(-1.6, 0.5, 0.2)
			else
				if c.once("strike") then
					CameraRig.Hit(1.3); FX.ImpactFrame(GOLD); FX.Shake(3); FX.Flash(GOLD, 0.2, 0.22)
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
					beast.Set(base * CFrame.new(sin(t * 60) * 0.05 * (1 - up), -5 * (1 - out(seg(k, 0.09, 0.5), 2)), 0), q)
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

		-- 3. the voice that brings the wall down
		zap(0, 0, 0); bolt(G, G, 0, 0, 0)
		local ringInk = inked(c, "Roar", EDGE)
		local rings = {}
		for i = 1, 6 do rings[i] = solid(ringInk, "ring", i % 3 == 0 and GOLD or i % 3 == 1 and PALE or BONE) end
		local ringBase = (Kit:WaitForChild("FX_Ring") :: BasePart).Size
		local eye3 = G + V(side * -5, 7, -20)
		local burst = 2.72
		run(c, 3.2, function(k, dt, t)
			local breath, yell = smooth(seg(k, 0, 0.16)), out(seg(k, 0.17, 0.32), 2.4)
			local q = mix(mix(TALL, INHALE, breath), ROAR, yell)
			q.nod += sin(t * 48) * 0.012 * yell
			q.jaw += sin(t * 61) * 0.03 * yell
			beast.Set(base * CFrame.new(sin(t * 55) * 0.05 * yell, 0, 0), q)
			stone(G.X, seg(t, 2.36, burst - 0.02), t - burst)
			vent(1)
			if yell > 0 and c.once("roar") then
				FX.Sound("blastBig", 0.6, 1.5); FX.Sound("void", 0.6, 1.8, 0.9); FX.SpeedLines(0.75, PALE); FX.Shake(2.2)
				hoop(G + V(0, 0.4, 0), 3, 22, PALE, 0.5)
			end
			if t > burst and c.once("burst") then
				CameraRig.Hit(0.9); FX.Shake(3); FX.Sound("rock", 0.5, 1.8); FX.Sound("blastBig", 0.6, 1.6)
				for x = -3, 3 do FX.Puffs(V(x * 9, FLOOR + 3 + abs(x) % 2 * 5, 29), 4, 8, 2.6, DUST, 0.7, 4) end
			end
			if yell > 0 and every(t, dt, 10) then FX.Shake(1.1) end
			local J = beast.joints
			local mouth = J.head and J.head * V(0, 0.3, -1.3) or G + V(0, 12, 0)
			local across = CFrame.lookAt(mouth, eye3 + V(0, -1, 0)) * A(pi / 2, 0, 0)
			for i, r in rings do
				local w = (t - 2.38 - i * 0.075) / 0.42
				local z = w > 0 and w % 1 or 0
				if w <= 0 or t + (1 - z) * 0.42 > 3.32 then r.CFrame = AWAY continue end
				local d = lerp(2.6, 14, out(z, 1.5))
				r.Size, r.Transparency = V(ringBase.X * d, 0.5 * (1 - z) + 0.04, ringBase.Z * d), clamp(z * 1.3 - 0.3, 0, 1)
				r.CFrame = across * CFrame.new(0, -1 - z * 5, 0) -- off his face, towards the lens
			end
			lampA.CFrame, lightA.Brightness = CFrame.new(G + V(side * -9, 13, -14)), 0.5
			lampB.CFrame, lightB.Brightness = CFrame.new(G + V(side * 13, 11, -8)), 0.35
			cam(eye3 + V(0, 0, -2.5 * out(seg(k, 0.17, 0.5))), G + V(0, 8.6, 2), lerp(52, 60, out(seg(k, 0.17, 0.4))), side * lerp(3, -3, k))
		end)
		for _, r in rings do r.CFrame = AWAY end

		-- 4 and 5. they were in there all along. Feet land where and when HeroPowers says: every 0.45 s
		beast.Away(); still()
		local GAP, FIRST = 0.45, GameConfig.PADDLE_Z - 12
		local STRIDE = (FIRST - (BOSS.Z + 6)) / 3
		local function landing(n: number): number -- z of step n; before the first they stand in the wall
			return n <= -1 and 41 or n == 0 and 35 or FIRST - (n - 1) * STRIDE
		end
		local function march(i: number, T: number, t: number) -- T = seconds since the first foot came down
			if T > 0 then T = math.max(0, T - (i - 1) * 0.08) end -- the first step together, then they fall out of step
			local n = floor(T / GAP) + 1 -- the last foot that landed (0 before the first)
			local feet = { [0] = 0, [1] = 0 }
			local highs = { [0] = 0, [1] = 0 }
			for which = 0, 1 do -- odd steps are the right foot
				local step = (n + 1) % 2 == which and n + 1 or n + 2 -- where this foot is off to next
				local from, to = (step - 2) * GAP - 0.2, (step - 1) * GAP
				if step == 1 then from = -0.52 end
				local k = seg(T, from, to)
				feet[which] = lerp(landing(step - 2), landing(step), smooth(k ^ 1.25))
				highs[which] = sin(k ^ 1.25 * pi)
			end
			local a = landing(n) + (n <= 0 and 1.5 or 5.2)
			local b = landing(n + 1) + 5.2
			local k = n <= 0 and seg(T, -0.5, 0) or T / GAP - (n - 1)
			local z = lerp(a, b, k * k * (3 - 2 * k) * 0.6 + k * 0.4)
			local x = LANES[i]
			local g = walkers[i]
			local s = g.s
			local bump = abs(sin(clamp(k, 0, 1) * pi))
			local arms = clamp((feet[1] - feet[0]) / 12, -1, 1)
			g.Set(CFrame.new(x, FLOOR, z), pose({
				drop = 0.62 - 0.3 * bump, lean = rad(-13 - 3 * bump), nod = rad(-6 + 5 * sin(t * 3 + i)), turn = (i - 2) * 0.1 + sin(t * 2 + i * 2) * 0.05,
				twist = arms * 0.22, jaw = rad(9 + 6 * bump), curl = 0.42,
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
		local eye4, look4 = V(7 * side, FLOOR + 3.4, -1), V(0, FLOOR + 10.6, 26)
		for x = -2, 2 do FX.Puffs(V(x * 13, FLOOR + 2, 25), 4, 9, 2.6, STEAM, 0.7, 4) end
		FX.Sound("sub", 0.6, 1.6)
		run(c, hit, function(k, _, t)
			stone(G.X, 1, t - burst)
			for i = 1, 3 do march(i, t - hit, t) end
			billow(0.8)
			lampA.CFrame, lightA.Brightness = CFrame.new(-17, FLOOR + 15, 6), 0.6
			lampB.CFrame, lightB.Brightness = CFrame.new(17, FLOOR + 15, 6), 0.6
			if k > 0.3 and c.once("groan") then FX.Sound("void", 0.6, 1.4, 0.7) end
			cam(eye4 + V(0, 0, -2 * k), look4, 58, side * lerp(4, 1, k))
		end)
		CameraRig.Hit(2); FX.ImpactFrame(hex("D8B39A")); FX.Shake(3)
		FX.Sound("boom", 0.4, 1.9); FX.Sound("rock", 0.5, 1.4); FX.Sound("sub", 0.6, 1.4)
		for i = 1, 3 do crash(V(LANES[i] + 1.1, FLOOR, FIRST), 1.8) end
		for x = -3, 3 do FX.Puffs(V(x * 9, FLOOR + 0.6, FIRST - 5), 4, 7, 1.9, DUST, 0.8, 1.6) end
		local stepped = { 1, 1, 1 }
		local cut = hit + 0.34 -- hold on the impact, then up above their shoulders
		local eye5, look5 = V(34 * side, FLOOR + 31, 41), V(0, FLOOR + 6, 2)
		watch(c, function(_, t)
			stone(G.X, 1, t - burst)
			local gone = smooth(seg(t, 4.86, c.data.Duration - 0.03))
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
			billow(0.45 * (1 - gone))
			lampA.CFrame, lampB.CFrame = CFrame.new(-20, FLOOR + 26, 14), CFrame.new(20, FLOOR + 26, 14)
			lightA.Brightness, lightB.Brightness = 0.6 * (1 - gone), 0.6 * (1 - gone)
			-- once the lens is up high he is back where the ball is, one arm out: go
			face(p, "Open", "Open")
			p.scale = small
			p.cf = t < cut and CFrame.new(home.X, -120, home.Z) or body(home, 0, small, 0, rad(-9))
			plant(p, 0.5, 0.25, 0, rad(-9))
			p.rh, p.lh, p.fist = reach(0.55, 0.25, -1.75, 8), reach(-1.25, -0.4, 0.3), 1
			if t < cut then
				cam(eye4 + V(0, 0, -2), look4, 58, side)
			else
				if c.once("unpark") then clear(false) end
				settle(seg(t, cut + 0.32, c.data.Duration - 0.05), eye5, look5, 58, 3 * side)
			end
		end)
	end

	return scenes
end
