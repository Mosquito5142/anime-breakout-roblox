--!strict
-- Trial Hunters. The Silver Hair Heir Assassin: AssassinsClaw, LightningReflex and LightningCrownRush.
-- Lightning here is drawn like in a comic: flat jagged ribbons that turn to the lens, three tones and an ink rim.
-- SmoothPlastic only, nothing glows by material. AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE, EDGE = Color3.new(1, 1, 1), hex("150C30")
local VIOLET, DEEP, PALE = hex("A87CFF"), hex("5B2FC9"), hex("F1E9FF")
local STEEL, SHEEN, GROOVE = hex("C9CED6"), hex("F1F4F8"), hex("59627A")
local DUST, ROAD = hex("C9D2E2"), hex("4A4650")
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
	-- ball = a sphere that stretches, tube = along X, box; spike (kit mesh) stands up along +Y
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
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, mesh: string?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		if not mesh then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1)) end -- the thin hoops go without a rim
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	local function facing(at: Vector3): CFrame -- a hoop that looks into the lens
		return CFrame.lookAt(at, at + lensFrom(at)) * A(-pi / 2, 0, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3)
		local look = CFrame.lookAt(at, at + lensFrom(at))
		for i, l in { { 1.25, EDGE }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", look * CFrame.new(0, 0, -i * 0.12) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	local function lantern(c: any, color: Color3): (any, PointLight)
		local lamp = keep(c, solid(FX.Folder, "box", color, 1))
		lamp.Size = V(0.2, 0.2, 0.2)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = color:Lerp(DEEP, 0.35), 24, 0, lamp -- white hair burns out fast: small and violet
		return lamp, light
	end
	-- chips of street: thrown, bounced once, gone
	local function chunks(at: Vector3, n: number, power: number, color: Color3)
		local list = {}
		for i = 1, n do
			local a = i / n * pi * 2 + rng:NextNumber(-0.5, 0.5)
			local z = rng:NextNumber(0.35, 0.85)
			local q = solid(FX.Folder, "box", i % 3 == 0 and EDGE:Lerp(color, 0.4) or color)
			q.Size = V(z, z * 0.7, z * 1.2)
			list[i] = { p = q, v = V(cos(a) * power, power * rng:NextNumber(0.9, 1.7), sin(a) * power) * rng:NextNumber(0.6, 1.1), n = rng:NextNumber(4, 11) }
		end
		local t0 = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			for _, q in list do
				if t >= 0.75 then
					q.p:Destroy()
				else
					q.p.CFrame = CFrame.new(at + V(q.v.X * t, math.max(q.v.Y * t - 34 * t * t, 0.2), q.v.Z * t)) * A(t * q.n, t * q.n * 0.7, q.n)
					if t > 0.5 then q.p.Size *= 0.86 end
				end
			end
			if t >= 0.75 then conn:Disconnect() end
		end)
	end

	------------------------------------------------------------------ lightning
	-- one straight piece of a ribbon: flat layers stacked towards the lens, each { colour, width }
	local BOLT: { any } = { { DEEP, 1 }, { VIOLET, 0.66 }, { WHITE, 0.3 } }
	local TWO: { any } = { { DEEP, 1 }, { PALE, 0.5 } }
	local function strip(m: Instance, layers: { any }, tip: boolean?): (Vector3?, Vector3?, number?) -> ()
		local list = {}
		for i, l in layers do list[i] = { p = solid(m, tip and "spike" or "box", l[1]), w = l[2] } end
		local shown = true
		return function(a: Vector3?, b: Vector3?, w: number?)
			local len = a and b and (b - a).Magnitude or 0
			if not a or not b or len < 0.04 or (w or 0) < 0.015 then
				if shown then
					shown = false
					for _, q in list do q.p.CFrame = AWAY end
				end
				return
			end
			shown = true
			local width = w :: number
			local mid, dir = (a + b) / 2, (b - a) / len
			local see = lensFrom(mid)
			local flat = see - dir * see:Dot(dir)
			flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 1, 0)
			for i, q in list do
				local z = width * q.w
				local lift = flat * (i * 0.05 + width * 0.04 * i)
				if tip then
					q.p.Size = V(z, len * (1 + 0.1 * (1 - q.w)), 0.06)
					q.p.CFrame = CFrame.fromMatrix(mid + lift, dir:Cross(flat), dir)
				else
					q.p.Size = V(z, 0.06, len + z * 0.55)
					q.p.CFrame = CFrame.lookAt(mid + lift, b + lift, flat)
				end
			end
		end
	end
	-- the corners of a comic bolt: left, right, left, right, never in the same place twice
	local function jag(a: Vector3, b: Vector3, n: number, amp: number): { Vector3 }
		local pts = { a }
		local dir = b - a
		local over = dir:Cross(lensFrom((a + b) / 2))
		over = over.Magnitude > 0.01 and over.Unit or V(1, 0, 0)
		local way = rng:NextNumber() < 0.5 and 1 or -1
		for i = 1, n - 1 do
			way = -way
			pts[i + 1] = a:Lerp(b, (i + rng:NextNumber(-0.2, 0.2)) / n) + over * way * amp * rng:NextNumber(0.55, 1.1)
		end
		pts[n + 1] = b
		return pts
	end
	-- a bolt with n corners that ends in a point
	local function bolt(m: Instance, n: number, layers: { any }?): ({ Vector3 }?, number?) -> ()
		local parts = {}
		for i = 1, n do parts[i] = strip(m, layers or BOLT, i == n) end
		return function(pts: { Vector3 }?, w: number?)
			for i, draw in parts do
				if pts and w then
					draw(pts[i], pts[i + 1], w * (1.15 - 0.6 * i / n))
				else
					draw()
				end
			end
		end
	end
	-- a ribbon along fixed corners that is drawn from `tail` to `head` (0..1 of its length)
	local function path(m: Instance, pts: { Vector3 }, layers: { any }?, shape: ((number) -> number)?): any
		local n = #pts - 1
		local cum, total, parts = {}, 0, {}
		for i = 1, n do
			cum[i] = total
			total += (pts[i + 1] - pts[i]).Magnitude
			parts[i] = strip(m, layers or BOLT)
		end
		local self = {}
		function self.At(k: number): Vector3
			local d = clamp(k, 0, 1) * total
			for i = n, 1, -1 do
				if d >= cum[i] then return pts[i]:Lerp(pts[i + 1], clamp((d - cum[i]) / math.max(0.001, (pts[i + 1] - pts[i]).Magnitude), 0, 1)) end
			end
			return pts[1]
		end
		function self.Set(tail: number, head: number, w: number)
			for i, draw in parts do
				local len = math.max(0.001, (pts[i + 1] - pts[i]).Magnitude)
				local f, g = clamp((tail * total - cum[i]) / len, 0, 1), clamp((head * total - cum[i]) / len, 0, 1)
				if g <= f or w < 0.02 then draw() continue end
				draw(pts[i]:Lerp(pts[i + 1], f), pts[i]:Lerp(pts[i + 1], g), w * (shape and shape((i - 0.5) / n) or 1))
			end
		end
		return self
	end
	-- static: short bolts redrawn fourteen times a second. at(i) = where bolt i starts and ends; power = how many of them show
	local function static(c: any, n: number, corners: number?): (number, number, number, ((number) -> (Vector3, Vector3))?) -> ()
		local m = inked(c, "SilverStatic")
		local k = corners or 3
		local list = {}
		for i = 1, n do list[i] = bolt(m, k, TWO) end
		local last = -1
		return function(t: number, power: number, width: number, at: ((number) -> (Vector3, Vector3))?)
			local tick = floor(t * 14)
			if tick == last and power > 0 then return end
			last = tick
			for i, draw in list do
				if at and rng:NextNumber() < power then
					local a, b = at(i)
					draw(jag(a, b, k, (b - a).Magnitude * 0.2), width)
				else
					draw()
				end
			end
		end
	end
	-- the crown: a fan of tall bolts behind the head, redrawn twelve times a second
	local function crown(c: any): (Vector3, number, number, number) -> ()
		local m = inked(c, "LightningCrown")
		local list = {}
		for i = 1, 13 do list[i] = bolt(m, 4) end
		local last = -1
		return function(at: Vector3, r: number, tall: number, t: number)
			local tick = floor(t * 12)
			if tall < 0.05 then
				for _, draw in list do draw() end
				return
			end
			if tick == last then return end
			last = tick
			local see = lensFrom(at)
			local over = V(0, 1, 0):Cross(see).Unit
			for i, draw in list do
				local x = (i - 7) / 6
				local a = x * rad(118) + rng:NextNumber(-0.05, 0.05)
				local dir = over * sin(a) + V(0, 1, 0) * cos(a)
				local len = tall * (i % 2 == 1 and 1 or 0.62) * (1 - 0.42 * abs(x)) * rng:NextNumber(0.86, 1.12)
				local from = at - see * r * 0.75 + dir * r * 0.72
				draw(jag(from, from + dir * (len + r * 0.3), 4, len * 0.13), 0.3 * r * (i % 2 == 1 and 1 or 0.75))
			end
		end
	end

	------------------------------------------------------------------ the hero
	-- something that has to sit exactly where a hand is drawn: runs right after the rig has been posed
	local function after(c: any, fn: () -> ())
		local rig = c.rig
		rig.Render = function(self: any, shown: any)
			OrbHero.Render(self, shown)
			fn()
		end
		keep(c, { Destroy = function() rig.Render = nil end })
	end
	-- hair standing on end: 0 = as it is, 1 = bristling
	local HAIRLINE = 0.45 -- ความสูงไรผมบนหัว (รัศมีหัว = 1)
	local function bristle(c: any): (number, number) -> ()
		local e, cap = c.rig.parts.Hair, c.rig.parts.Cap
		if not e then return function() end end
		local size, at = e.size, e.c
		local capAt = cap and cap.c
		keep(c, { Destroy = function()
			e.size, e.c = size, at
			if cap then cap.c = capAt end
		end })
		return function(k: number, t: number)
			local z = k * (1 + 0.12 * sin(t * 47))
			-- ยืดจากแนวไรผม ไม่ใช่จากกลางก้อน ผมถึงตั้งโดยโคนยังติดหัว และฐานผมขยับตามมาปิดช่องข้างใต้
			local grow = V(1 + 0.05 * z, 1 + 0.15 * z, 1 + 0.05 * z)
			e.size, e.c = size * grow, V(at.X * grow.X, HAIRLINE + (at.Y - HAIRLINE) * grow.Y, at.Z * grow.Z)
			if cap then cap.c = capAt + V(0, 0.07 * z, 0) end
		end
	end
	-- a flat cyan copy of him, for as long as the eye remembers
	local function echo(c: any, color: Color3): any
		local g = OrbHero.new("SilverAssassin", color)
		g.puppet, g.model.Name = true, "SilverEcho"
		for key, e in g.parts do
			cel(e.part).Color = (key:match("^Eyes") or key:match("^Mouth")) and WHITE or color
		end
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.OutlineColor, hl.DepthMode, hl.Parent = color, EDGE, Enum.HighlightDepthMode.Occluded, g.model
		g.pose.cf = AWAY
		g:Render()
		keep(c, { Destroy = function() g:Destroy() end })
		local self = { pose = g.pose, rig = g }
		function self.Show(tr: number) -- 0 = fresh, 1 = gone
			if tr >= 1 then g.pose.cf = AWAY end
			g:Render()
			local glass = clamp((tr - 0.55) / 0.45, 0, 1) -- glassy parts get no ink rim, so he stays a cut-out and only then thins away
			for key, e in g.parts do
				if g.visible[key] then e.part.Transparency = glass end
			end
			hl.FillTransparency, hl.OutlineTransparency = 0.25 + 0.75 * tr, glass
			hl.Enabled = tr < 1
		end
		return self
	end
	local function copy(q: any, p: any)
		for _, k in { "cf", "scale", "squash", "rh", "lh", "rf", "lf", "eyes", "mouth", "armWidth" } do q[k] = p[k] end
	end
	local function point(at: Vector3, dir: Vector3): CFrame -- a hand with its fingers along dir
		return CFrame.lookAt(at, at + dir)
	end
	local function rim(at: Vector3, a: number, r: number): Vector3 -- a spot on an outline as the lens sees it, a little behind it
		local see = lensFrom(at)
		local over = V(0, 1, 0):Cross(see).Unit
		return at + (over * sin(a) + see:Cross(over) * cos(a)) * r - see * 0.4
	end
	local function yawTo(d: Vector3): number
		return math.atan2(-d.X, -d.Z)
	end
	local REST_R, REST_L = reach(1.28, -0.3, -0.25), reach(-1.28, -0.3, -0.25)
	local POCKET_R, POCKET_L = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30)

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
	local function onStreet(at: Vector3): Vector3
		return V(at.X, ground(at.X, at.Z), at.Z)
	end
	-- right in front of the boss or up against the houses there is no room for a lens
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then c.pos = onStreet(V(x, 0, z)) end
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
	-- what is parked on his stage steps out of the picture for the close shots
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Z > -14 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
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
		keep(c, { Destroy = function() set(false) end })
		return set
	end

	------------------------------------------------------------------ props
	-- finger blades, forged in two pieces so they hook: grow(1..4) = how far each one is out
	local function claws(c: any): (any, (number) -> Vector3)
		local m = inked(c, "AssassinClaws")
		local set = {}
		local FINGER = { { -0.23, 0.55 }, { -0.08, 0.74 }, { 0.08, 0.77 }, { 0.23, 0.6 } }
		for i, f in FINGER do
			set[i] = { x = f[1], len = f[2], out = 0, root = solid(m, "ball", GROOVE), blade = solid(m, "spike", STEEL), hook = solid(m, "spike", SHEEN) }
		end
		local tips = {}
		after(c, function()
			local h = c.rig:HandWorld()
			local q = c.rig.drawn or c.pose
			local z = q.scale * (q.limb or 1) * (q.fist or 1)
			for i, f in set do
				local g = f.out
				local L = f.len * z * g
				if g < 0.03 then
					f.root.CFrame, f.blade.CFrame, f.hook.CFrame = AWAY, AWAY, AWAY
					tips[i] = h.Position
					continue
				end
				local base = h * CFrame.new(f.x * z, 0.03 * z, -0.24 * z) * A(rad(12), -f.x * 2.1, 0) * A(-pi / 2, 0, 0) -- +Y runs down the finger
				f.root.Size, f.root.CFrame = V(0.17, 0.2, 0.17) * z, base
				f.blade.Size, f.blade.CFrame = V(0.125 * z, L * 1.02, 0.11 * z), base * CFrame.new(0, L * 0.45, 0)
				local bend = base * CFrame.new(0, L * 0.12, -0.02 * z) * A(rad(-9), 0, 0) -- the honed face, hooked towards the palm
				f.hook.Size, f.hook.CFrame = V(0.06 * z, L * 0.98, 0.11 * z), bend * CFrame.new(0, L * 0.44, 0)
				tips[i] = bend * V(0, L * 0.9, 0)
			end
		end)
		return set, function(i: number): Vector3 return tips[i] or c.rig:HandWorld().Position end
	end
	-- a silver yo-yo on a wire pulled straight: (hand, where it is, size, how far it has turned)
	local function yoyo(c: any): (Vector3?, Vector3?, number?, number?) -> ()
		local m = inked(c, "SilverYoyo")
		local set: { any } = {}
		local function add(shape: string, color: Color3, size: Vector3, at: CFrame) table.insert(set, { p = solid(m, shape, color), size = size, at = at }) end
		add("tube", GROOVE, V(0.34, 1.2, 1.2), CFrame.new()) -- the axle
		for x = -1, 1, 2 do
			add("tube", STEEL, V(0.26, 2, 2), CFrame.new(x * 0.28, 0, 0))
			add("tube", SHEEN, V(0.12, 1.66, 1.66), CFrame.new(x * 0.44, 0, 0))
			add("tube", DEEP, V(0.06, 1.2, 1.2), CFrame.new(x * 0.51, 0, 0))
			add("tube", STEEL, V(0.08, 0.92, 0.92), CFrame.new(x * 0.54, 0, 0))
			add("ball", SHEEN, V(0.3, 0.42, 0.42), CFrame.new(x * 0.58, 0, 0))
			for i = 0, 2 do -- cut-outs, so you can see it spin
				local a = i / 3 * pi * 2
				add("ball", GROOVE, V(0.1, 0.2, 0.2), CFrame.new(x * 0.51, cos(a) * 0.72, sin(a) * 0.72))
			end
		end
		local wire = strip(m, { { DEEP, 1 }, { WHITE, 0.45 } })
		local arc = bolt(m, 7, TWO)
		local last = -1
		return function(hand: Vector3?, at: Vector3?, size: number?, turn: number?)
			if not hand or not at or not size then
				for _, q in set do q.p.CFrame = AWAY end
				wire(); arc()
				return
			end
			local see = lensFrom(at)
			local dir = (at - hand).Magnitude > 0.05 and (at - hand).Unit or V(0, 1, 0)
			local axis = see - dir * see:Dot(dir) + dir:Cross(see) * 0.5 -- its face to the lens, a little askew
			axis = axis.Magnitude > 0.05 and axis.Unit or V(1, 0, 0)
			local up = dir - axis * dir:Dot(axis)
			local cf = CFrame.fromMatrix(at, axis, up.Unit) * A(turn or 0, 0, 0)
			for _, q in set do q.p.Size, q.p.CFrame = q.size * size, cf * CFrame.new(q.at.Position * size) end
			wire(hand, at - dir * 0.5 * size, 0.16)
			local tick = floor(os.clock() * 16)
			if tick ~= last then
				last = tick
				arc(jag(hand, at, 7, 0.55), 0.2)
			end
		end
	end
	-- the ball: plain silver at power 0, a thunderbolt rolled up at power 1
	local function sphere(c: any, name: string): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, name)
		local heart, shell, skin = solid(m, "ball", WHITE), solid(m, "ball", VIOLET, 0.35), solid(m, "ball", STEEL)
		local shine, band = solid(m, "ball", WHITE), solid(m, "tube", DEEP)
		local rays = {}
		for i = 1, 9 do rays[i] = bolt(m, 3) end
		local last = -1
		return function(at: Vector3?, d: number?, power: number?, t: number?)
			if not at or not d or d < 0.06 then
				for _, q in { heart, shell, skin, shine, band } do q.CFrame = AWAY end
				for _, draw in rays do draw() end
				return
			end
			local k, now = power or 1, t or 0
			local z = d * (1 + 0.05 * k * sin(now * 37))
			local cf = CFrame.new(at)
			heart.Size, shell.Size, skin.Size = Vector3.one * z * 0.64, Vector3.one * z * 0.85, Vector3.one * z
			heart.CFrame, shell.CFrame, skin.CFrame = cf, cf, cf
			skin.Color, skin.Transparency = hex("9DA8BE"):Lerp(DEEP, k), 0.5 * k
			band.Size, band.CFrame = V(0.12, 1.02, 1.02) * z, k < 0.5 and cf * A(0, 0.5, 0.35) or AWAY
			shine.Size, shine.CFrame = V(0.3, 0.2, 0.12) * z, k < 0.5 and CFrame.lookAt(at, at + lensFrom(at)) * CFrame.new(0.2 * z, 0.27 * z, -0.37 * z) or AWAY
			local tick = floor(now * 15)
			if tick ~= last then
				last = tick
				for i, draw in rays do
					if k < 0.1 or rng:NextNumber() < 0.15 then draw() continue end
					local see = lensFrom(at)
					local over = V(0, 1, 0):Cross(see)
					over = over.Magnitude > 0.05 and over.Unit or V(1, 0, 0)
					local a = i / 9 * pi * 2 + rng:NextNumber(-0.3, 0.3)
					local dir = over * cos(a) + see:Cross(over) * sin(a)
					draw(jag(at + dir * z * 0.42, at + dir * z * (0.8 + 0.5 * rng:NextNumber()) * (0.6 + 0.4 * k), 3, z * 0.12), z * 0.13 * k)
				end
			end
		end
	end

	------------------------------------------------------------------ Q: the hand is the weapon
	function scenes.AssassinsClaw(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, -8, 34)
		local hit = c.data.HitAt
		local mid = V(0, 1.645 * S, 0)
		local set, tip = claws(c)
		local lamp, light = lantern(c, hex("E9DDFF"))
		local yaw0 = pi - 0.32
		local UP, UPDIR = V(1.42, 0.12, -1.02), V(0.16, 1, -0.22)
		local eye1, look1 = pos + mid + V(-3.4, -0.2, 10.4), pos + mid + V(-1.1, 0.7, 0)
		run(c, 0.5, function(k, _, t) -- hands in his pockets, bored; then one of them comes out
			local e = out(seg(k, 0.12, 0.5))
			face(p, k < 0.2 and "Shut" or "Open", "Smirk")
			local lean = rad(5 - 4 * e)
			p.cf = body(pos, yaw0 + 0.14 * e, S, 0, lean)
			plant(p, 0.42 + 0.1 * e, 0.12 * e, 0, lean)
			p.rh, p.lh = POCKET_R:Lerp(point(UP + V(0, 0.1 * sin(e * pi), 0), UPDIR), e), POCKET_L
			p.fist = 1 + 0.4 * e
			for i, f in set do
				f.out = out(seg(k, 0.36 + i * 0.07, 0.6 + i * 0.07), 2) * (1 + 0.18 * sin(seg(k, 0.4 + i * 0.07, 0.78 + i * 0.07) * pi))
				if k > 0.5 + i * 0.07 and c.once("out" .. i) then FX.Sound("steel", 1.3 + i * 0.16, 0.7) end
			end
			if k > 0.24 and c.once("flick") then FX.Sound("swing", 1.4, 0.8) end
			if k > 0.84 and c.once("glint") then spark(tip(3), 1.9, WHITE); FX.Sound("tick", 1.7, 1.2) end
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(-5, 6, 7)), 0.25 * e
			cam(eye1 - V(0, 0, 1.1 * k), look1, 46, -4)
			local _ = t
		end)
		-- three rips side by side: a dark blue tear, cyan, and a white heart
		local eye, look = pos + V(8.2, 4.6, 12.6), pos + V(2.6, 4.7, -5)
		local front = pos + V(3.6, 6.3, -6)
		local see = (eye - front).Unit
		local over = V(0, 1, 0):Cross(see).Unit
		local rise = see:Cross(over)
		local ripInk = inked(c, "ClawRips")
		local rips = {}
		for i = -1, 1 do
			local pts = {}
			local long = i == 0 and 1 or 0.84
			for j = 0, 20 do
				local u = j / 20
				local x, y = lerp(5.8, -5.8, u) * long, lerp(5, -4.6, u) * long
				local bulge = sin(u * pi) * 1.7
				local at = front + over * (x + i * 1.55 + bulge * 0.62) + rise * (y - i * 1.45 + bulge * 0.72)
				pts[j + 1] = V(at.X, math.max(at.Y, FLOOR + 0.3), at.Z)
			end
			rips[i + 2] = path(ripInk, pts, { { DEEP, 1 }, { i == 0 and VIOLET or STEEL, 0.74 }, { WHITE, 0.3 } }, function(u: number) return 0.04 + sin(u * pi) ^ 0.9 end)
		end
		local BACK, BACKDIR = V(1.5, 1.2, 0.35), V(0.55, 1, 0.35)
		local END, ENDDIR = V(-0.95, -0.62, -1.3), V(-0.75, -0.55, -0.7)
		run(c, hit, function(k) -- turns, coils, and is through before the eye catches up
			local turn, coil = out(seg(k, 0, 0.34)), out(seg(k, 0.05, 0.5))
			local go = smooth(seg(k, 0.6, 0.94))
			face(p, "Open", go > 0 and "Open" or "Smirk")
			local lean = rad(lerp(1 + 5 * coil, -26, go))
			local twist = lerp(-0.5 * coil, 0.6, go)
			p.cf = body(pos + V(0, 0, 0.8 * coil - 3.4 * go), lerp(yaw0 + 0.14, pi * 2, turn) + twist, S, (-0.2 * coil + 0.55 * sin(go * pi) - 0.1 * go) * S, lean)
			plant(p, 0.52 + 0.1 * go, lerp(-0.3 * coil, 0.72, go), 0.2 * coil + 0.1 * go, lean)
			local hand, dir = BACK:Lerp(END, go) + V(0, 0, -1.15 * sin(go * pi)), BACKDIR:Lerp(ENDDIR, go) + V(0, 0, -1.4 * sin(go * pi))
			p.rh = go > 0 and point(hand, dir) or point(UP, UPDIR):Lerp(point(BACK, BACKDIR), coil)
			p.lh = POCKET_L:Lerp(reach(-1.35, 0.05, 0.55), coil)
			p.fist = 1.4 + 0.15 * go
			for _, f in set do f.out = 1 + 0.25 * coil end
			for i, r in rips do r.Set(0, seg(k, 0.66 + i * 0.02, 0.9 + i * 0.025), 1.25) end
			if go > 0 and c.once("rip") then FX.Sound("cleave", 1.4, 1.4); FX.Sound("swing", 0.9, 1.2); FX.SpeedLines(0.2, PALE); FX.Puffs(pos + V(0, 0.4, 1.4), 5, 4, 1, DUST, 0.45, 1.2) end
			light.Brightness = 0.3
			local e = smooth(seg(k, 0, 0.36))
			cam((eye1 - V(0, 0, 1.1)):Lerp(eye, e), look1:Lerp(look, e), lerp(46, 58, e), lerp(-4, 5, e))
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(VIOLET); FX.Shake(1.8)
		FX.Sound("slash", 1.1, 1.6); FX.Sound("blast", 1.3, 0.8)
		spark(front, 4.6, WHITE); hoop(pos + V(0, 0.3, -4), 1, 9, DUST, 0.36)
		for i = -1, 1 do
			FX.Burst(front + over * (i * 1.5 - 3.4) + rise * (-3 - i * 1.4), "spark", 9, WHITE, VIOLET, 34, 0.9, 0.32)
			FX.Burst(front + over * i * 1.5, "spark", 6, WHITE, STEEL, 26, 0.8, 0.28)
		end
		chunks(V(front.X - 3, pos.Y + 0.3, front.Z), 7, 11, ROAD)
		watch(c, function(k, t)
			local T = t - hit
			local gone = smooth(seg(T, 0.1, 0.32))
			for i, r in rips do r.Set(gone * (0.9 + i * 0.03), 1, 1.35 * (1 - 0.75 * gone)) end
			local calm = smooth(seg(k, 0.25, 0.9))
			face(p, "Open", calm > 0.3 and "Smirk" or "Open")
			local lean = rad(-26 * (1 - calm))
			local spot = (pos + V(0, 0, -3.4)):Lerp(home, calm)
			p.cf = body(spot, 0.6 * (1 - calm), S, -0.1 * S * (1 - calm), lean)
			plant(p, lerp(0.62, 0.42, calm), 0.72 * (1 - calm), 0.3 * (1 - calm) - 0.0, lean)
			p.rh, p.lh = point(END, ENDDIR):Lerp(REST_R, calm), reach(-1.35, 0.05, 0.55):Lerp(REST_L, calm)
			p.fist = lerp(1.55, 1, calm)
			for i, f in set do f.out = 1.25 * (1 - smooth(seg(k, 0.3 + i * 0.05, 0.62 + i * 0.05))) end
			if k > 0.35 and c.once("in") then FX.Sound("steel", 1.7, 0.7) end
			light.Brightness = 0.3 * (1 - k)
			settle(seg(k, 0.24, 1), eye, look, 58, 5)
		end)
	end

	------------------------------------------------------------------ E: gone before the thought is finished
	function scenes.LightningReflex(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 18, -8, 26)
		local hit = c.data.HitAt
		local side = pos.X > 0 and -1 or 1
		local mid = V(0, 1.645 * S, 0)
		local N = { onStreet(pos + V(-side * 7, 0, 8)), onStreet(pos + V(side * 7.5, 0, 4.2)), onStreet(pos + V(-side * 6.5, 0, 0.6)), pos }
		local hair = bristle(c)
		local zap = static(c, 9)
		local lamp, light = lantern(c, VIOLET)
		local ghosts = {}
		for i = 1, 3 do ghosts[i] = echo(c, i % 2 == 1 and VIOLET or VIOLET:Lerp(DEEP, 0.55)) end
		local A0 = N[1]
		local face0 = V(side * 0.72, 0, 0.7)
		local eye1, look1 = A0 + mid + V(side * 3.6, -1.2, 10.6), A0 + mid + V(side * 0.5, -0.35, 0)
		local BACK_R, BACK_L = point(V(1.2, 0.28, 1.15), V(0.25, 0.2, 1)), point(V(-1.2, 0.28, 1.15), V(-0.25, 0.2, 1))
		local function crouch(k: number, t: number)
			local lean = rad(-20 * k)
			p.cf = body(A0 + V(sin(t * 61) * 0.03 * k, 0, 0), yawTo(face0), S, -0.5 * S * k, lean)
			plant(p, 0.5 + 0.12 * k, 0.72 * k, 0.5 * k, lean)
			p.squash = V(1 + 0.05 * k, 1 - 0.07 * k, 1 + 0.05 * k)
			p.rh, p.lh = REST_R:Lerp(BACK_R, k), REST_L:Lerp(BACK_L, k)
		end
		run(c, 0.55, function(k, dt, t) -- down like a sprinter, and every hair stands up
			local e = out(k * 1.5)
			face(p, k < 0.18 and "Shut" or "Open", "Smirk")
			crouch(e, t)
			hair(out(seg(k, 0.2, 0.75)), t)
			zap(t, 0.35 + 0.6 * k, 0.17 + 0.1 * k, function(i)
				local x = i % 2 == 0 and 1 or -1
				if i % 3 == 0 then return A0 + V(x * 3.2, 0.2, -0.8), A0 + V(x * rng:NextNumber(4, 5), 2.4 + 2 * k, -1.2) end
				local b = (i / 9 * 2 - 1) * 1.9 + rng:NextNumber(-0.2, 0.2)
				return rim(p.cf.Position, b, S * 1.15), rim(p.cf.Position, b + 0.35, S * 1.85)
			end)
			if c.once("hum") then FX.Sound("charge", 1.4, 1); FX.Sound("zap", 1.1, 0.8) end
			if k > 0.3 and c.once("lit") then
				FX.Sound("zap", 0.8, 1.2); FX.Shake(0.6); hoop(A0 + V(0, 0.3, 0), 1, 9, VIOLET, 0.4, "FX_Ring"); hoop(A0 + V(0, 0.45, 0), 0.6, 6, WHITE, 0.3, "FX_Ring")
			end
			if k > 0.35 and every(t, dt, 9) then hoop(A0 + V(0, 0.25, 0), 5, 1.4, floor(t * 9) % 2 == 0 and DEEP or VIOLET, 0.24, "FX_Ring") end
			lamp.CFrame, light.Brightness = CFrame.new(A0 + V(side * 3, 5, 7)), 0.15 + 0.3 * k * (0.7 + 0.3 * sin(t * 50))
			cam(eye1 - V(side * 0.4, 0, 1.2) * k, look1, 47, side * -5)
		end)
		local eye, look = pos + V(side * 4, 8.2, 20.5), pos + V(0, 2.4, 2.4)
		local ink = inked(c, "ReflexRibbon")
		local LEG = { { 0.03, 0.25 }, { 0.36, 0.58 }, { 0.72, 0.99 } }
		local up = V(0, 1.3 * S, 0)
		local trail: { any } = {}
		run(c, hit, function(k, dt, t) -- three straight lines and two corners
			face(p, "Open", "Open")
			hair(1, t)
			local leg = k < LEG[2][1] and 1 or k < LEG[3][1] and 2 or 3
			local go = smooth(seg(k, LEG[leg][1], LEG[leg][2]))
			local from, to = N[leg], N[leg + 1]
			local d = to - from
			local fast = sin(go * pi)
			local lean = rad(lerp(-22, -40, fast))
			p.cf = body(from:Lerp(to, go), yawTo(d), S, (-0.42 + 0.1 * fast) * S, lean)
			plant(p, 0.45, 0.85 * (leg % 2 == 0 and -1 or 1), 0.42, lean)
			p.squash = V(1 - 0.12 * fast, 1 - 0.1 * fast, 1 + 0.3 * fast)
			p.rh, p.lh = BACK_R, BACK_L
			if k >= LEG[leg][1] and c.once("leg" .. leg) then
				trail[leg] = path(ink, jag(from + up, to + up, 7, 1.15))
				FX.Sound("zap", 1.2 + leg * 0.15, 1.2); FX.Sound("swing", 1.2, 0.9); FX.Shake(0.7)
				spark(from + up, 2.6, WHITE); hoop(from + V(0, 0.3, 0), 1, 6.5, VIOLET, 0.3)
				FX.Puffs(from + V(0, 0.4, 0), 5, 4, 0.9, DUST, 0.4, 1)
				copy(ghosts[leg].pose, p); ghosts[leg].at = k
				if leg == 1 then FX.SpeedLines(hit - t, PALE) end
			end
			for i, r in trail do
				local over = seg(k, LEG[i][2], LEG[i][2] + 0.5)
				r.Set(0.55 * inn(over, 2), i == leg and go or 1, 1.2 * (1 - 0.55 * over))
			end
			for _, g in ghosts do
				if g.at then g.Show(clamp((k - g.at) / 0.5, 0, 1) ^ 1.6) end
			end
			zap(t, 0.8, 0.22, function(i)
				local at = p.cf.Position
				local a = i * 0.7 + floor(t * 14)
				local o = V(cos(a), sin(a * 1.6) * 0.7, sin(a))
				return at + o * S, at + o * S * 1.6 - d.Unit * 2.2
			end)
			lamp.CFrame, light.Brightness = CFrame.new(p.cf.Position + V(0, 3, 4)), 0.5
			local e = smooth(seg(k, 0, 0.16))
			cam((eye1 - V(side * 0.4, 0, 1.2)):Lerp(eye - V(0, 0, 1.6 * k), e), look1:Lerp(look, e), lerp(47, 60, e), side * lerp(-5, 4, e))
			local _ = dt
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(VIOLET); FX.Shake(1.9)
		FX.Sound("thunder", 1.5, 1.2); FX.Sound("zap", 0.7, 1.4)
		spark(pos + up, 5, WHITE); hoop(pos + V(0, 0.3, 0), 1, 13, VIOLET, 0.42); hoop(pos + V(0, 0.5, 0), 1, 8, WHITE, 0.32)
		FX.Burst(pos + up, "spark", 15, WHITE, VIOLET, 36, 1, 0.35); chunks(pos + V(0, 0.3, 0), 7, 11, ROAD)
		local slide = (N[4] - N[3]) * V(1, 0, 1)
		slide = slide.Unit
		watch(c, function(k, t)
			local T = t - hit
			for i, r in trail do
				local gone = smooth(seg(T, 0.02, 0.2 + i * 0.03))
				r.Set(lerp(0.4, 1, gone), 1, 1.1 * (1 - gone))
			end
			for _, g in ghosts do g.Show(1) end
			local skid, calm = out(seg(k, 0, 0.45)), smooth(seg(k, 0.4, 0.95))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(15, 0, calm)) -- heels in
			p.cf = body((pos + slide * 2 * skid):Lerp(home, calm), yawTo(slide) * (1 - calm), S, -0.3 * S * (1 - calm), lean)
			plant(p, 0.55 - 0.13 * calm, -0.7 * (1 - calm), 0.3 * (1 - calm), lean)
			p.squash = Vector3.one
			p.rh, p.lh = reach(1.5, 0.15, 0.1):Lerp(REST_R, calm), reach(-1.5, 0.15, 0.1):Lerp(REST_L, calm)
			hair(1 - calm, t)
			if k < 0.4 and c.once("skid") then FX.Puffs(pos + V(0, 0.3, 0) + slide * 2, 6, 4.5, 1, DUST, 0.42, 1); FX.Sound("wind", 1.5, 0.7, 0.3) end
			zap(t, 0.85 * (1 - seg(k, 0.1, 0.8)), 0.18, function(i)
				local a = i / 9 * pi * 2 + rng:NextNumber(0, 1)
				local o = V(cos(a), sin(a * 2) * 0.8, sin(a))
				local at = p.cf.Position + o * S * (1.1 + 1.2 * k)
				return at, at + o * 1.3
			end)
			light.Brightness = 0.5 * (1 - k)
			settle(seg(k, 0.22, 1), eye - V(0, 0, 1.6), look, 60, side * 4)
		end)
	end

	------------------------------------------------------------------ R: the crown
	function scenes.LightningCrownRush(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 9, 8, 18)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, 1.645 * S, 0)
		local head = pos + mid + V(0, 0.35 * S, 0)
		local clear = clearing(c)
		clear(true)
		local hair = bristle(c)
		local zap = static(c, 12)
		local halo = crown(c)
		local lamp, light = lantern(c, VIOLET)
		local ghosts: { any } = {}
		FX.Mood(hex("6A3FD6"), -0.26, 0.35, -0.2)

		-- 1. somebody who has already decided
		run(c, 0.9, function(k, dt, t)
			local i = 1 + floor(k * 6.5) -- his afterimages are made ready while nothing moves
			if i <= 5 and not ghosts[i] then ghosts[i] = echo(c, i % 2 == 1 and VIOLET or VIOLET:Lerp(DEEP, 0.55)) end
			face(p, "Shut", "Smirk")
			local lean = rad(4 + 1.5 * sin(t * 2.4))
			p.cf = body(pos, -0.16, S, 0, lean)
			plant(p, 0.42, 0, 0, lean)
			p.rh, p.lh = POCKET_R, POCKET_L
			hair(0.12 * smooth(k), t)
			zap(t, 0.22 + 0.2 * k, 0.11, function(j)
				local a = (j / 12 * 2 - 1) * 1.7
				local o = V(sin(a), cos(a), rng:NextNumber(-0.5, 0.1))
				local at = head + o * S * 1.05
				return at, at + (o + V(rng:NextNumber(-0.6, 0.6), 0.4, 0)) * rng:NextNumber(0.6, 1.1)
			end)
			if c.once("hush") then FX.Sound("wind", 0.6, 0.7, 0.8) end
			if every(t, dt, 5) then FX.Sound("zap", 1.7, 0.25) end
			if k > 0.45 and c.once("beat") then FX.Sound("sub", 0.8, 0.9); hoop(G + V(0, 0.25, 0), 1.5, 9, DEEP, 0.5) end
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(3, 9, -6)), 0.25 + 0.15 * sin(t * 40) * k
			cam(pos + mid + V(2.2 - 0.8 * k, -0.25, -10.8 + 1.5 * k), pos + mid + V(0, 0.42, 0), 42, lerp(4, 1, k))
		end)

		-- 2. his eyes open and the sky answers
		CameraRig.Hit(1.1); FX.ImpactFrame(VIOLET); FX.Flash(VIOLET, 0.25, 0.2); FX.Shake(2)
		FX.Sound("thunder", 1, 1.5); FX.Sound("energyBlast", 1.1, 1.2)
		FX.Mood(hex("8F6AEA"), -0.2, 0.3, 0)
		chunks(G + V(0, 0.3, 5), 8, 8, ROAD); FX.Puffs(G + V(0, 0.5, 6), 6, 9, 1.2, DUST, 0.5, 1)
		run(c, 2.0, function(k, dt, t)
			face(p, "Open", "Smirk")
			local e, power = out(k * 3), out(seg(k, 0, 0.28))
			local lean = rad(4 + 5 * e)
			p.cf = body(pos + V(sin(t * 60) * 0.03, 0, 0), -0.16 + 0.1 * k, S, -0.12 * S * e + 0.04 * S * sin(t * 9), lean)
			plant(p, 0.42 + 0.22 * e, 0, 0.12 * e, lean)
			p.rh, p.lh = POCKET_R:Lerp(point(V(1.55, -0.2, -0.35), V(0.7, -0.4, -0.7)), e), POCKET_L:Lerp(point(V(-1.55, -0.2, -0.35), V(-0.7, -0.4, -0.7)), e)
			p.fist = 1.1
			hair(0.12 + power * (0.95 + 0.25 * sin(t * 13)), t)
			halo(head, S, (5.4 + 1.2 * sin(t * 11)) * power, t)
			if k > 0.03 and c.once("eyes") then
				for x = -1, 1, 2 do spark(p.cf * (V(x * 0.36, 0.08, -1.12) * S), 1.15, x == 1 and WHITE or VIOLET) end
				FX.Sound("tick", 1.4, 1.4)
			end
			zap(t, 0.85, 0.24, function(i)
				local a = i / 12 * pi * 2 + floor(t * 14) * 0.6
				local o = V(cos(a), 0, sin(a))
				if i % 3 == 0 then return G + o * 2.6 + V(0, 0.15, 0), G + o * 6.4 + V(0, 0.3, 0) end
				local x, y = i % 2 == 0 and 1 or -1, (i % 4) * 1.5 + 0.4 -- up his sides, never across his face
				return G + V(x * S * 1.3, y, 0.8), G + V(x * S * (1.8 + 0.4 * abs(sin(a))), y + 2, 1)
			end)
			if every(t, dt, 7) then
				local n = floor(t * 7)
				if k < 0.75 then hoop(facing(head - lensFrom(head) * S * 1.3), 1.4 * S, 5.6 * S, n % 3 == 0 and WHITE or n % 3 == 1 and VIOLET or VIOLET:Lerp(DEEP, 0.6), 0.36, "FX_Ring") end
				hoop(G + V(0, 0.3, 0), 2, 15, n % 2 == 0 and VIOLET or DEEP, 0.45)
				FX.Sound("zap", 0.9 + k * 0.6, 0.7); FX.Shake(0.7)
			end
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(0, 8, -7)), 0.5 + 0.25 * sin(t * 55)
			local w = smooth(k)
			cam(pos + mid + V(lerp(1.4, -3.6, w), lerp(-0.25, -1.9, w), lerp(-9.6, -14.2, out(k * 1.6))), pos + mid + V(0, lerp(0.5, 2, out(k * 1.6)), 0), lerp(43, 54, out(k * 1.6)), lerp(1, -6, w))
		end)
		halo(head, S, 0, 0)

		-- 3. a thunderclap where he was, and he is everywhere else
		FX.Sound("thunder", 1.6, 1.6); FX.Sound("blast", 1.5, 1); FX.Shake(1.8); FX.SpeedLines(0.75, PALE)
		FX.Mood(hex("8F6AEA"), -0.14, 0.15, 0)
		hoop(G + V(0, 0.3, 0), 1, 14, WHITE, 0.4); FX.Puffs(G + V(0, 0.5, 0), 7, 6, 1.2, DUST, 0.5, 1.4)
		local NODE = { G + V(-10.5, 0, 3.4), G + V(8.5, 0, 1.2), G + V(-9, 0, -6), G + V(11.5, 0, -9.5), G + V(-1, 0, -14) }
		local HANDS = { -- one frozen moment each
			{ point(V(1.45, 0.75, -0.6), V(0.5, 0.9, -0.5)), point(V(-1.3, -0.1, 0.8), V(-0.3, 0, 1)) },
			{ point(V(1.3, -0.1, 0.8), V(0.3, 0, 1)), point(V(-1.45, 0.75, -0.6), V(-0.5, 0.9, -0.5)) },
			{ point(V(1.2, 0.25, 1.1), V(0.2, 0.2, 1)), point(V(-1.2, 0.25, 1.1), V(-0.2, 0.2, 1)) },
			{ point(V(0.5, 0.35, -1.75), V(0, 0, -1)), point(V(-1.3, 0, 0.7), V(-0.3, 0, 1)) },
			{ point(V(1.5, 0.4, -0.5), V(0.8, 0.5, -0.4)), point(V(-1.5, 0.4, -0.5), V(-0.8, 0.5, -0.4)) },
		}
		local lineInk = inked(c, "CrownPath")
		local links: { any } = {}
		local yoA, yoB = yoyo(c), yoyo(c)
		local chest = V(0, 1.35 * S, 0)
		local eye3, look3 = G + V(1.5, 14.5, 21), G + V(0.4, 1.6, -4)
		run(c, 2.8, function(k, _, t)
			local n = math.min(5, 1 + floor(k / 0.13))
			local from = n > 1 and NODE[n - 1] or G
			local to = NODE[math.min(n + 1, 5)]
			local d = n < 5 and to - NODE[n] or NODE[5] - NODE[4]
			face(p, "Open", "Open")
			local lean = rad(-22)
			p.cf = body(NODE[n], yawTo(d + V(0, 0, n == 5 and 14 or 5)), S * 0.92, (n % 2 == 0 and 0.5 or -0.3) * S, lean)
			p.scale = S * 0.92
			plant(p, 0.5, n % 2 == 0 and 0.8 or -0.8, n % 2 == 0 and 0 or 0.32, lean)
			p.rh, p.lh, p.fist = HANDS[n][1], HANDS[n][2], 1
			hair(1, t)
			if c.once("n" .. n) then
				links[n] = { r = path(lineInk, jag(from + chest, NODE[n] + chest, 7, 1.1)), at = k }
				if ghosts[n] then copy(ghosts[n].pose, p); ghosts[n].at = k end
				FX.Sound("zap", 1 + n * 0.13, 1.1); FX.Shake(0.9)
				spark(NODE[n] + chest + V(0, 1, 0), 3, WHITE); hoop(NODE[n] + V(0, 0.3, 0), 1, 7, n % 2 == 0 and DEEP or VIOLET, 0.35)
			end
			if k > 0.84 then -- and he is out of this picture before it ends
				if c.once("out") then spark(NODE[5] + chest, 3.6, VIOLET); FX.Sound("swing", 1.5, 1) end
				p.cf = CFrame.new(G.X, -120, G.Z)
			end
			local going = inn(seg(k, 0.84, 1), 2)
			for i, g in ghosts do
				if g.at then g.Show(i == n and k < 0.84 and 1 or lerp(0.05 * (n - i), 1, going)) end
				if g.at and i == n and k < 0.84 then copy(g.pose, p) end
			end
			for _, l in links do l.r.Set(0.7 * going, clamp((k - l.at) / 0.07, 0, 1), 0.95 * (1 - 0.8 * going)) end
			-- the yo-yos cross in front of it all, each on its own wire
			local function hand(i: number, left: boolean): Vector3
				local g = ghosts[i]
				return g.rig:HandWorld(left).Position
			end
			local a = out(seg(k, 0.1, 0.5)) * (1 - going)
			if a > 0.02 and ghosts[1] then
				if c.once("yoA") then FX.Sound("steel", 1.5, 1); FX.Sound("swing", 1.3, 1) end
				local h = n == 1 and c.rig:HandWorld().Position or hand(1, false)
				yoA(h, h:Lerp(G + V(lerp(-4, 3, k), 6.6 + 1.2 * sin(k * 6), 7), a), 1.35, t * 34)
			else
				yoA()
			end
			local b = out(seg(k, 0.26, 0.62)) * (1 - going)
			if b > 0.02 and ghosts[2] and ghosts[2].at then
				if c.once("yoB") then FX.Sound("steel", 1.3, 1); FX.Sound("swing", 1.1, 1) end
				local h = n == 2 and c.rig:HandWorld(true).Position or hand(2, true)
				yoB(h, h:Lerp(G + V(lerp(3, -3.5, k), 2.4, 8.5), b), 1.35, -t * 34)
			else
				yoB()
			end
			zap(t, 0)
			lamp.CFrame, light.Brightness = CFrame.new(NODE[n] + V(0, 6, 3)), 0.6 * (1 - going)
			cam(eye3 - V(0, 0, 2 * k), look3, 62, lerp(-4, 3, k))
		end)
		yoA(); yoB()
		for _, l in links do l.r.Set(1, 1, 0) end
		for _, g in ghosts do g.Show(1) end

		-- 4. right beside the ball, low, with everything in the palm of one hand
		local ball, charge = sphere(c, "ThunderBall"), sphere(c, "PalmSphere")
		local B = G + V(-0.6, 2.15, -1)
		local d4 = V(-0.8, 0, 0.6).Unit
		local yaw4 = yawTo(d4)
		local base = V(B.X, FLOOR, B.Z) - d4 * 5.1
		local eye4, look4 = B + V(-1.6, 0.6, 12.4), B + V(2, 1.1, 0)
		FX.Mood(hex("8F6AEA"), -0.24, 0.12, -0.1)
		p.scale = S
		local function lunge(go: number, coil: number, t: number)
			local lean = rad(lerp(4, -21, go))
			local drop = lerp(0.36, 0.6, go)
			p.cf = body(base - d4 * 3.4 * (1 - go), yaw4 + lerp(0.35 * coil, -0.1, go), S, -drop * S, lean)
			plant(p, 0.6, lerp(0.5, 1.05, go), drop, lean)
			local touch = CFrame.lookAlong(p.cf:PointToObjectSpace(B - d4 * 2) / S, p.cf:VectorToObjectSpace(d4))
			p.lh = point(V(-1.5, 0.0, 0.35), V(-0.35, 0.2, -1)):Lerp(touch, go)
			p.rh = reach(1.2, -0.15, -0.9):Lerp(point(V(1.35, 0.35, 0.9), V(0.4, 0.3, 1)), go)
			local _ = t
		end
		run(c, hit, function(k, dt, t)
			face(p, "Open", k < 0.5 and "Smirk" or "Open")
			local go = inn(seg(k, 0.52, 0.96), 2)
			lunge(go, out(k * 3), t)
			hair(0.9, t)
			if c.once("here") then
				spark(base - d4 * 3.4 + mid, 4, WHITE); FX.Sound("zap", 0.9, 1.3); FX.Sound("charge", 1.5, 1.2)
				hoop(base - d4 * 3.4 + V(0, 0.3, 0), 1, 9, VIOLET, 0.35)
			end
			local palm = c.rig:HandWorld(true).Position + d4 * 0.8 + V(0, 0.3, 0.3)
			charge(palm, 1.5 * out(seg(k, 0.06, 0.4)), 1, t)
			ball(B + V(0, 0.06 * sin(t * 30) * k, 0), 3, 0, t)
			zap(t, 0.75, 0.16, function(i)
				local a = i * 0.9 + floor(t * 14)
				local o = V(cos(a), sin(a), sin(a * 1.7) * 0.6)
				if go > 0.7 and i % 3 == 0 then return palm, B - d4 * 1.2 + o * 0.8 end
				return palm + o * 0.7, palm + o * 1.5
			end)
			if k < 0.5 and every(t, dt, 12) then hoop(facing(palm), 2.4, 0.5, PALE, 0.2, "FX_Ring") end
			if go > 0 and c.once("go") then FX.Sound("swing", 0.7, 1.5); FX.SpeedLines(hit - t + 0.12, PALE); FX.Puffs(base - d4 * 3 + V(0, 0.4, 0), 6, 5, 1.1, DUST, 0.45, 1.2) end
			lamp.CFrame, light.Brightness = CFrame.new(palm + V(0, 1.5, 3)), 0.45
			cam(eye4 - V(0, 0, 1.4 * k), look4:Lerp(B + V(1.7, 1, 0), k), lerp(52, 49, k), lerp(-6, -2, k))
		end)
		charge()
		CameraRig.Hit(1.8); FX.ImpactFrame(VIOLET); FX.Flash(PALE, 0.35, 0.22); FX.Shake(3)
		FX.Sound("thunder", 0.7, 1.9); FX.Sound("blastBig", 1, 1.6)
		spark(B, 6.5, WHITE)
		for i = 0, 2 do hoop(CFrame.lookAt(B - d4 * (1 - i * 1.6), B + d4 * 20) * A(-pi / 2, 0, 0), 1, 4.5 + i * 2.4, i == 1 and WHITE or i == 0 and VIOLET or DEEP, 0.34 + i * 0.05) end
		hoop(V(B.X, FLOOR + 0.3, B.Z), 2, 20, VIOLET, 0.5)
		FX.Burst(B, "spark", 24, WHITE, VIOLET, 46, 1.2, 0.45); chunks(V(B.X, FLOOR + 0.3, B.Z), 11, 15, ROAD)

		-- 5. the ball goes off on its own: corner, corner, corner, sparks off everything it touches, and home
		local stops: { Vector3 } = { B }
		local used: { [Instance]: boolean } = {}
		for _, want in { V(-15, 0, -7), V(14, 0, -13), V(-10, 0, -20), V(9, 0, -25), V(17, 0, -2) } do
			local best, far = nil :: BasePart?, 11
			for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
				if b:IsA("BasePart") and not used[b] and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
					local r = ((b.Position - want) * V(1, 0, 1)).Magnitude
					if r < far then best, far = b, r end
				end
			end
			if best then
				used[best] = true
				table.insert(stops, best.Position + V(0, best.ExtentsSize.Y / 2 + 0.8, 0))
			else
				table.insert(stops, V(want.X, FLOOR + 2.6, want.Z))
			end
		end
		table.insert(stops, home + V(0, 1.645 * small, 0))
		local pts: { Vector3 } = {}
		local strikes, total = {}, 0
		for i = 1, #stops - 1 do
			local leg = jag(stops[i], stops[i + 1], 5, 2.5)
			for j, q in leg do
				if j == 1 and i > 1 then continue end
				if #pts > 0 then total += (q - pts[#pts]).Magnitude end
				table.insert(pts, V(q.X, math.max(q.Y, FLOOR + 1), q.Z))
			end
			strikes[i] = total
		end
		local streak = path(inked(c, "ThunderStreak"), pts)
		local eye5, look5 = B + V(-1.6, 0.6, 11), B + V(1.7, 1, 0)
		local GO, BACK = 0.12, 0.98
		local done = 0
		watch(c, function(_, t)
			local T = t - hit
			local k = seg(T, GO, BACK)
			local fade = smooth(seg(T, BACK - 0.02, last - hit - 0.04))
			ball(T < BACK and streak.At(k) or nil, lerp(3.6, 4.4, seg(T, 0, 0.3)), 1, t)
			streak.Set(lerp(math.max(0, k - 0.62), 1, fade), k, lerp(1.3, 2.3, seg(T, 0.1, 0.5)) * (1 - 0.6 * fade))
			while done < #strikes and k > 0 and k * total >= strikes[done + 1] - 0.5 do
				done += 1
				local at = stops[done + 1]
				spark(at, done == #strikes and 5 or 7.5, done % 2 == 0 and VIOLET or WHITE)
				hoop(at, 1, done == #strikes and 8 or 7, done % 2 == 0 and WHITE or VIOLET, 0.32)
				FX.Burst(at, "spark", 10, WHITE, VIOLET, 34, 1.4, 0.35)
				FX.Sound("zap", 1 + done * 0.1, 1.1); FX.Shake(0.9)
			end
			if T > GO and c.once("off") then FX.Sound("thunder", 1.7, 1.2); clear(false) end
			-- he holds the pose, flickers, and is standing where the ball will land
			local gone = T > 0.3
			if gone then
				if c.once("blink") then
					spark(base + V(0, 3, 0), 3.4, WHITE); FX.Puffs(base + V(0, 0.5, 0), 5, 4, 1, DUST, 0.4, 1)
					p.fist = 1
				end
				p.scale = small
				face(p, "Open", "Smirk")
				p.cf = body(home, 0, small)
				plant(p, 0.42, 0, 0, 0)
				p.rh, p.lh = POCKET_R, POCKET_L
				hair(0, t); zap(t, 0)
			else
				lunge(1, 1, t); hair(1, t)
				zap(t, 0.9, 0.22, function(i)
					local a = i / 12 * pi * 2 + rng:NextNumber(0, 0.5)
					local o = V(cos(a), sin(a), sin(a * 2) * 0.4)
					return B + o * 2, B + o * 4.4
				end)
			end
			lamp.CFrame, light.Brightness = CFrame.new((T < BACK and streak.At(k) or home) + V(0, 5, 0)), 0.6 * (1 - fade)
			settle(seg(T, 0.12, 0.85), eye5, look5, 49, -2)
		end)
		ball()
	end

	return scenes
end
