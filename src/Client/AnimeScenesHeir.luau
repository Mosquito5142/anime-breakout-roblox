--!strict
-- Hero Academy. The Green Spark Heir: DarkTendrilPull, StoredPowerFingerFlick and FullPowerGalePunch.
-- Everything here is painted, never lit: flat greens and mint, ink rims, SmoothPlastic only.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE, EDGE = Color3.new(1, 1, 1), hex("0A1614")
local GREEN, MINT, DEEP, RED = hex("2DE191"), hex("C4FFE2"), hex("12805A"), hex("E13741")
local TENDRIL, DUST = hex("0C1216"), hex("DDE8E2")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, foot, every = kit.begin, kit.watch, kit.cam, kit.face, kit.foot, kit.every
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
	-- tube = along X, box, or a kit mesh: spike = tip up (+Y), flame, ring = flat (normal +Y)
	local MESH: { [string]: string } = { spike = "IceSpike", flame = "FX_Flame", ring = "FX_Ring" }
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if MESH[shape] then
			q = Kit:WaitForChild(MESH[shape]):Clone()
			if q:IsA("MeshPart") then q.TextureID = "" end
		else
			q = Instance.new("Part")
			if shape == "tube" then q.Shape = Enum.PartType.Cylinder end
		end
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Transparency, q.Color, q.CFrame, q.Parent = 0, color, AWAY, m
		return cel(q)
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1))
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3?)
		local lens = CameraRig.Override
		local look = lens and CFrame.lookAt(at, lens.Position) or CFrame.new(at)
		for i, l in { { 1.25, EDGE }, { 1, color or WHITE } } do
			local q = cel(FX.Mesh("FX_Star", look * CFrame.new(0, 0, -i * 0.12) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	local function lantern(c: any): (any, PointLight)
		local lamp = solid(FX.Folder, "box", MINT)
		keep(c, lamp)
		lamp.Transparency, lamp.Size = 1, V(0.2, 0.2, 0.2)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = hex("C8FFE4"), 40, 0, lamp
		return lamp, light
	end
	-- lightning drawn with a pen: jagged, inked, redrawn sixteen times a second.
	-- at(i) = where bolt i starts and ends; power 0..1 = how many of them show
	local function sparks(c: any, n: number): (number, number, number, (number) -> (Vector3, Vector3)) -> ()
		local m = inked(c, "GreenSparks", EDGE)
		local list: { any } = {}
		for i = 1, n do
			local b = { on = false, off = {}, p = {} } :: any
			for j = 1, 5 do
				b.p[j] = solid(m, "box", i % 3 == 0 and WHITE or i % 3 == 1 and GREEN or MINT)
			end
			list[i] = b
		end
		local last = -1
		return function(t: number, power: number, width: number, at: (number) -> (Vector3, Vector3))
			local tick = floor(t * 16)
			local fresh = tick ~= last
			last = tick
			for i, b in list do
				if fresh then
					b.on = rng:NextNumber() < power
					for j = 1, 4 do
						b.off[j] = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1))
					end
				end
				if not b.on or power <= 0 then
					for _, q in b.p do q.CFrame = AWAY end
					continue
				end
				local from, to = at(i)
				local len = (to - from).Magnitude
				local a = from
				for j, q in b.p do
					local e = from:Lerp(to, j / 5) + (j < 5 and b.off[j] * len * 0.17 or Vector3.zero)
					local w = width * (1.1 - 0.17 * j)
					local d = (e - a).Magnitude
					if d > 0.02 then
						q.Size, q.CFrame = V(w, w, d + w * 0.7), CFrame.lookAt((a + e) / 2, e)
					end
					a = e
				end
			end
		end
	end
	-- a dark ribbon with a green border, always turned to the lens: follows path(0..1), thick at the root, a point at the end
	local SEGS = 20
	local function tendril(c: any): ((number) -> Vector3, number, number) -> ()
		local m = inked(c, "Tendril", EDGE)
		local skin, shine = {}, {}
		for j = 1, SEGS do
			skin[j], shine[j] = solid(m, "tube", TENDRIL), solid(m, "box", GREEN)
		end
		return function(path: (number) -> Vector3, reachTo: number, w: number)
			if reachTo < 0.02 or w < 0.02 then
				for j = 1, SEGS do skin[j].CFrame, shine[j].CFrame = AWAY, AWAY end
				return
			end
			local list, cfs = {}, {}
			local a = path(0)
			local lens = CameraRig.Override and CameraRig.Override.Position or a + V(0, 50, 1)
			for j = 1, SEGS do
				local b = path(j / SEGS * reachTo)
				local len = (b - a).Magnitude
				if len > 0.01 then
					local z = w * (1 - 0.72 * (j / SEGS) ^ 1.4)
					local cf = CFrame.lookAt((a + b) / 2, b, lens - a)
					skin[j].Size, shine[j].Size = V(len + z * 0.7, z, z), V(z * 1.75, z * 0.2, len + z * 0.5)
					table.insert(list, skin[j]); table.insert(cfs, cf * A(0, pi / 2, 0))
					table.insert(list, shine[j]); table.insert(cfs, cf * CFrame.new(0, -z * 0.35, 0))
				end
				a = b
			end
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	-- wind you can see: painted hoops that tear along a line, one after another. T = seconds since the blow
	local function gust(c: any, n: number): (Vector3, Vector3, number, number, number, number) -> ()
		local m = inked(c, "Gust", EDGE)
		local rings = {}
		for i = 1, n do rings[i] = solid(m, "ring", i % 3 == 1 and WHITE or i % 3 == 2 and GREEN or MINT) end
		local base = (Kit:WaitForChild("FX_Ring") :: BasePart).Size
		return function(a: Vector3, b: Vector3, T: number, travel: number, r0: number, r1: number)
			local dir = CFrame.lookAt(a, b).Rotation * A(pi / 2, 0, 0)
			for i, q in rings do
				local k = (T - (i - 1) * 0.045) / travel
				if k <= 0 or k >= 1.25 then
					q.CFrame = AWAY
				else
					local r = lerp(r0, r1, out(k, 1.6)) * (i % 2 == 0 and 0.8 or 1)
					local thin = 1 - seg(k, 0.85, 1.25)
					q.Size = V(base.X * r, 0.05 + 0.45 * thin, base.Z * r)
					q.Transparency = 1 - thin
					q.CFrame = dir * A(0, i * 1.3, 0) + a:Lerp(b, math.min(k, 1.02))
				end
			end
		end
	end

	------------------------------------------------------------------ the street
	local function blocks(): { BasePart }
		local list = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(list, b)
			end
		end
		return list
	end
	local function ground(x: number, z: number): number
		local top = FLOOR
		for _, b in blocks() do
			local half = b.ExtentsSize / 2
			if abs(b.Position.X - x) < half.X + 0.6 and abs(b.Position.Z - z) < half.Z + 0.6 then
				top = math.max(top, b.Position.Y + half.Y)
			end
		end
		return top
	end
	-- right in front of the boss or up against the houses there is no room for a lens
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then
			c.pos = V(x, ground(x, z), z)
		end
		return c.pos
	end
	-- keeps the lens above whatever is parked under it
	local function over(eye: Vector3): Vector3
		return V(eye.X, math.max(eye.Y, ground(eye.X, eye.Z) + 1.6), eye.Z)
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	local function settle(c: any, k: number, from: Vector3, to: Vector3, fov: number, roll: number, raid: boolean?)
		local e = smooth(k)
		local eye, look = c.pos + V(6, 14, 20), V(c.pos.X * 0.4, FLOOR + 3, (c.pos.Z + BOSS.Z) / 2)
		if raid then
			eye, look = V(0, FLOOR + 61, 50), V(0, FLOOR, 4)
		end
		cam(from:Lerp(eye, e), to:Lerp(look, e), lerp(fov, raid and 60 or 64, e), roll * (1 - e))
	end
	-- a point on the skin of the right arm: s = 0 shoulder .. 1 glove, a = angle round it
	local function arm(c: any, s: number, a: number, r: number): Vector3
		local q = c.rig.drawn or c.pose
		local z = q.scale
		local from, to = q.cf * (V(0.9, -0.12, -0.05) * z), c.rig:HandWorld().Position
		local cf = CFrame.lookAt(from, to + V(0, 0.001, 0))
		return cf * V(cos(a) * r, sin(a) * r, -(to - from).Magnitude * s)
	end

	------------------------------------------------------------------ Q
	function scenes.DarkTendrilPull(c)
		local p, S, pos, color = begin(c)
		pos = stand(c, 20, 1, 40)
		local side = pos.X > 6 and -1 or 1 -- the lens takes the open side of the street
		local hit = c.data.HitAt
		-- blocks that stand well apart, the nearest of each column: one tendril, one target
		local near: { any } = {}
		for _, b in blocks() do
			local d = V(b.Position.X - pos.X, 0, b.Position.Z - pos.Z)
			if d.Z < -7 and abs(d.X) < 30 then
				table.insert(near, { b = b, at = b.Position, half = b.ExtentsSize / 2, far = d.Magnitude })
			end
		end
		table.sort(near, function(a, b) return a.far < b.far end)
		local prey: { any } = {}
		for _, q in near do
			local clear = #prey < 5
			for _, o in prey do
				if abs(o.at.X - q.at.X) < 7 then clear = false end
			end
			if clear then table.insert(prey, q) end
		end
		while #prey < 4 do -- an empty street: they still bite into the asphalt
			local i = #prey
			table.insert(prey, { at = V(clamp(pos.X, -14, 14) + (i - 1.5) * 8, FLOOR + 1, pos.Z - 17 - (i % 2) * 5), half = V(1.3, 1, 1.3) })
		end
		table.sort(prey, function(a, b) return a.at.X < b.at.X end) -- so they fan out without crossing
		-- What it holds is seen to give. Stand-ins do the moving, so the street itself stays the server's business.
		local double: { any } = {}
		local release = keep(c, Instance.new("Folder"))
		local function restore()
			for _, e in double do
				for _, o in e.old do o.LocalTransparencyModifier = 0 end
			end
			table.clear(double)
		end
		release.Destroying:Connect(restore)
		local function grab()
			for i, q in prey do
				if q.b and q.b.Parent then
					local copy = q.b:Clone()
					local e = { q = q, copy = copy, old = { q.b }, parts = { { p = copy, rel = CFrame.identity } } } :: any
					for _, d in q.b:GetDescendants() do
						if d:IsA("BasePart") then table.insert(e.old, d) end
					end
					for _, d in copy:GetDescendants() do
						if d:IsA("BasePart") then table.insert(e.parts, { p = d, rel = q.b.CFrame:ToObjectSpace(d.CFrame) }) end
					end
					for _, d in e.parts do
						d.p.Anchored, d.p.CanCollide, d.p.CanTouch, d.p.CanQuery = true, false, false, false
					end
					keep(c, copy).Parent = FX.Folder
					double[i] = e
				end
			end
		end
		-- far = studs towards him, up = off its wheels
		local function tug(t: number, far: number, up: number)
			for i, q in prey do
				local e = double[i]
				local base = q.b and q.b.Parent and q.b.CFrame
				if e and not base then -- crushed for real
					for _, d in e.parts do d.p.CFrame = AWAY end
				elseif base then
					local to = V(pos.X - base.X, 0, pos.Z - base.Z).Unit
					local tilt = CFrame.fromAxisAngle(to:Cross(Vector3.yAxis), -up * 0.09)
					local cf = CFrame.new(base.Position + to * far + V(0, up + sin(t * 70 + i * 2) * 0.05 * far, 0)) * tilt * base.Rotation
					q.at = cf.Position
					if e then
						for _, o in e.old do o.LocalTransparencyModifier = 1 end
						for _, d in e.parts do d.p.CFrame = cf * d.rel end
					end
				end
			end
		end
		local whips = {}
		for i = 1, #prey do whips[i] = tendril(c) end
		local zap = sparks(c, 5)
		local function crawl(t: number, power: number)
			zap(t, power, 0.13, function(i)
				local a = i * 2.1 + t * 5
				return arm(c, 0.1 + i * 0.13, a, 0.45 * S), arm(c, 0.45 + i * 0.13, a + 1.8, 0.5 * S)
			end)
		end
		-- while it is only a flicker: little tongues licking round the glove
		local function lick(t: number, size: number)
			local h = c.rig:HandWorld().Position
			for i, w in whips do
				local a0 = i / #whips * pi * 2 + t * 5
				w(function(u: number): Vector3
					local a = a0 + u * 4.2
					local r = (0.5 + 0.9 * u) * (0.55 + 0.45 * size) * S * 0.5
					return h + V(cos(a) * r, (u * 1.5 - 0.35) * size * S * 0.75 + sin(t * 17 + i * 2 + u * 5) * 0.1, sin(a) * r)
				end, clamp(size * (0.75 + 0.25 * sin(t * 23 + i * 1.7)), 0, 1), 0.34 * size + 0.05)
			end
		end
		-- the real thing: out of the glove, over in an arc, once round the block
		local bite: { number } = {}
		local function lash(t: number, from: number, taut: number, thin: number)
			local h = c.rig:HandWorld().Position
			for i, q in prey do
				local mid = q.at - V(0, q.half.Y * 0.1, 0)
				local a0 = math.atan2(h.Z - mid.Z, h.X - mid.X)
				local rx, rz = q.half.X + 0.35, q.half.Z + 0.35
				local foot0 = mid + V(cos(a0) * rx, 0, sin(a0) * rz)
				local fan = (i - (#prey + 1) / 2)
				local bend = h:Lerp(foot0, 0.42) + V(fan * 4.5, 11 - abs(fan) * 1.5, 0) * (1 - taut)
				local e = out(seg(t, from + i * 0.028, from + i * 0.028 + 0.2), 1.7)
				whips[i](function(u: number): Vector3
					if u > 0.74 then
						local a = a0 + (u - 0.74) / 0.26 * 6.6
						return mid + V(cos(a) * rx, (u - 0.74) * 3 - 0.3, sin(a) * rz)
					end
					local s = u / 0.74
					local wave = sin(s * pi) * (1 - taut)
					return h:Lerp(bend, s):Lerp(bend:Lerp(foot0, s), s)
						+ V(sin(s * 11 - t * 26 + i * 2) * 0.8 * wave, cos(s * 9 - t * 22 + i) * 0.6 * wave + sin(t * 90 + s * 40) * 0.07 * taut, 0)
				end, e, (0.8 + 0.25 * taut) * thin)
				if e > 0.93 and not bite[i] then
					bite[i] = t
					hoop(q.at + V(0, 0.3, 0), 0.8, 4.2, i % 2 == 0 and MINT or GREEN, 0.3)
					FX.Puffs(V(q.at.X, FLOOR + 0.4, q.at.Z), 3, 3.5, 0.8, DUST, 0.45, 1)
					FX.Sound("land", 1.1 + i * 0.1, 0.7); FX.Shake(0.4)
				end
			end
		end

		run(c, 0.42, function(k, _, t) -- mumbling into his gloves, faster than anybody can follow
			face(p, "Shut", floor(t * 11) % 2 == 0 and "Blow" or "Smirk")
			p.cf = body(pos, pi + side * 0.22 + sin(t * 41) * 0.012, S, 0, rad(-7)) * A(0, 0, sin(t * 13) * 0.03)
			plant(p, 0.34, 0, 0, rad(-7))
			p.rh, p.lh = reach(0.72, -0.62 + sin(t * 31) * 0.03, -1.0, 55, 0, -14), reach(-0.72, -0.66 + cos(t * 29) * 0.03, -1.0, 55, 0, 14)
			lick(t, 0.32 * smooth(seg(k, 0.35, 1)))
			cam(pos + V(side * 1.4, 4.4, 12.6 - 0.7 * k), pos + V(0, 3.75, 0), 42, side * 2)
		end)
		run(c, 0.66, function(k, _, t) -- and then the eyes come open
			local e = out(k * 1.8)
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi + side * 0.22 + 0.2 * e, S, -0.1 * S * e, rad(4 * e))
			plant(p, 0.34 + 0.2 * e, 0, 0.1 * e, rad(4 * e))
			p.rh, p.lh = reach(1.4, 0.05, -0.75, 30, 0, 0), reach(-1.3, -0.5, -0.1)
			p.fist = 1 + 0.15 * e
			lick(t, 0.32 + 0.75 * e); crawl(t, 0.8)
			if c.once("snap") then
				FX.Sound("void", 1.4, 1, 0.3); FX.Sound("zap", 0.8, 0.8); FX.Shake(0.7)
				hoop(pos + V(0, 0.35, 0), 1, 9, color, 0.4); hoop(pos + V(0, 0.55, 0), 1, 6, EDGE, 0.34)
			end
			cam(pos + V(side * 1.4 - 0.9 * e, 4.3, 11.9 - 1.2 * e), pos + V(-0.8 * e, 3.85, 0), 42, side * (2 - 5 * e))
		end)
		-- from high on his flank: he is at one end of the picture, what he reaches for is at the other
		local mx, mz = 0, 0
		for _, q in prey do mx += q.at.X / #prey; mz += q.at.Z / #prey end
		local L = clamp(pos.Z - mz, 14, 38)
		local flank = pos.X > mx and -1 or 1
		if abs(pos.X + flank * 20) > 30 then flank = -flank end
		local turn = math.atan2(pos.X - mx, pos.Z - mz)
		local eye = over(V(pos.X + flank * (11 + L * 0.28), pos.Y + 10 + L * 0.3, pos.Z + 4 - L * 0.1))
		local look = V(lerp(pos.X, mx, 0.5), pos.Y + 1.5, pos.Z - L * 0.5)
		run(c, 1.0, function(k, _, t) -- the arm comes round and they whip out of it
			local back, go = out(seg(k, 0, 0.22)), out(seg(k, 0.22, 0.42))
			local lean = rad(7 * back - 27 * go)
			face(p, "Open", "Open")
			p.cf = body(pos, turn + 0.55 * back * (1 - go), S, -0.12 * S * go, lean)
			plant(p, 0.5, 0.42, 0.12 * go, lean)
			p.rh = reach(1.35, 0.35, 0.75):Lerp(reach(0.72, 0.25, -1.8, 10), go)
			p.lh, p.fist = reach(-1.25, -0.2, 0.5), 1.2
			if go > 0 then lash(t, 0.74, 0, 1) else lick(t, 1.07) end
			crawl(t, 0.7)
			if go > 0 and c.once("whip") then
				FX.Sound("swing", 0.8, 1.3); FX.Sound("lunge", 1.2, 1); FX.SpeedLines(0.25, MINT); FX.Shake(0.8)
				spark(c.rig:HandWorld().Position, 2.6, MINT)
			end
			cam(eye, look, 50, flank * lerp(4, 1, k))
		end)
		run(c, hit, function(k, _, t) -- got them. Heels in, both arms, everything goes tight
			local e = out(k * 1.6)
			local lean = rad(-27 + 41 * e)
			face(p, k < 0.35 and "Open" or "Shut", "Open")
			p.cf = body(pos + V(0, 0, 0.7 * e), turn + sin(t * 60) * 0.018, S, -0.2 * S * e, lean)
			plant(p, 0.62, 0.35 - 0.8 * e, 0.2 * e, lean)
			p.rh, p.lh = reach(0.72, 0.25, -1.8, 10):Lerp(reach(0.5, -0.1, -1.55, 6), e), reach(-1.25, -0.2, 0.5):Lerp(reach(-0.05, -0.2, -1.4, 6), e)
			p.fist = 1.2
			if c.once("grab") then grab() end
			tug(t, 1.1 * smooth(seg(k, 0.4, 1)), 0)
			lash(t, 0.74, smooth(k * 1.5), 1); crawl(t, 1)
			if c.once("tight") then FX.Sound("charge", 1.3, 1); FX.Shake(0.6) end
			cam(eye, look, 50 - 3 * k, flank * lerp(1, -2, k))
		end)
		CameraRig.Hit(1.1); FX.ImpactFrame(color); FX.Shake(1.4); FX.SpeedLines(0.2, WHITE)
		FX.Sound("swing", 0.6, 1.4); FX.Sound("punch", 0.8, 1)
		spark(c.rig:HandWorld().Position, 3.4, WHITE); hoop(pos + V(0, 0.35, 0.7), 1, 11, MINT, 0.4)
		FX.Puffs(pos + V(0, 0.4, 1.4), 6, 6, 1.1, DUST, 0.5, 1.2)
		local eye2, look2 = over(pos + V(flank * 11.5, 6.5, 2)), pos + V(0, 2.9, -2.4)
		watch(c, function(k, t) -- the yank: he goes back, they come forward. Then a glance at the lens: it worked
			local pull, calm = out(k * 2.6), smooth(seg(k, 0.56, 0.82))
			local lean = rad(26 * (1 - calm))
			face(p, k < 0.5 and "Shut" or "Open", k < 0.5 and "Open" or "Smirk")
			p.cf = body(pos + V(0, 0, 0.7 + 2.2 * pull), lerp(turn, math.atan2(-flank * 11.5, -1), calm), S, -0.22 * S * (1 - calm), lean)
			plant(p, 0.6 - 0.15 * calm, -0.5 * (1 - calm), 0.22 * (1 - calm), lean)
			p.rh = reach(0.5, -0.1, -1.55, 6):Lerp(reach(1.15, 0.15, -0.8, 20), pull):Lerp(reach(1.2, -0.55, -0.6, 40), calm)
			p.lh = reach(-0.05, -0.2, -1.4, 6):Lerp(reach(0.35, 0.0, -1.15, 10), pull):Lerp(reach(-1.28, -0.4, -0.1), calm)
			p.fist = 1.2 - 0.1 * calm
			local home = smooth(seg(k, 0.6, 1))
			tug(t, lerp(1.1, 6.5, pull) * (1 - home), 1.8 * sin(seg(k, 0, 0.5) * pi))
			if k > 0.42 and c.once("drop") then
				for _, q in prey do FX.Puffs(V(q.at.X, FLOOR + 0.4, q.at.Z), 3, 4, 0.9, DUST, 0.5, 1) end
				FX.Sound("land", 0.8, 1); FX.Shake(0.7)
			end
			lash(t, 0.74, 1, 1 - smooth(seg(k, 0.5, 0.7))); crawl(t, 0.6 * (1 - calm))
			local e = smooth(seg(k, 0.5, 0.95))
			cam(eye:Lerp(eye2, e), look:Lerp(look2, e), lerp(47, 50, e), -2 * flank * (1 - k))
		end)
		restore()
	end

	------------------------------------------------------------------ E
	function scenes.StoredPowerFingerFlick(c)
		local p, S, pos, color = begin(c)
		pos = stand(c, 20, 0, 40)
		local side = pos.X > 6 and -1 or 1
		local hit = c.data.HitAt
		local zap, wind = sparks(c, 9), gust(c, 9)
		local lamp, light = lantern(c)
		local boss = V(BOSS.X, FLOOR + 6, BOSS.Z + 5)
		local yaw = math.atan2(pos.X - boss.X, pos.Z - boss.Z) -- square on to the boss
		local lane = CFrame.new(pos) * A(0, yaw, 0)
		local function tip(): Vector3
			local q = c.rig.drawn or p
			return c.rig:HandWorld() * V(0, 0.08 * S, -0.42 * S * (q.fist or 1))
		end
		local AIM, BRACE = reach(0.95, -0.16, -1.5, 4), reach(0.5, -0.5, -1.05, 10, -35)
		-- sparks drawn in to one fingertip, tighter and tighter
		local function gather(t: number, power: number, r: number)
			local h = tip()
			zap(t, power, 0.15, function(i)
				if i <= 4 then
					local a = i * 1.7 + t * 6
					return arm(c, 0.05 + i * 0.15, a, 0.42 * S), arm(c, 0.3 + i * 0.16, a + 1.9, 0.5 * S)
				end
				local a = i * 1.26 + floor(t * 16) * 0.9
				return h + V(cos(a), sin(a), 0.4 * sin(a * 2)) * r, h + V(cos(a + 0.7), sin(a + 0.7), 0) * 0.25
			end)
		end
		local lx = side > 0 and pos.X < -10 and 1 or -2.4
		local front = over((lane * CFrame.new(lx, 4.1, -12.6)).Position)
		run(c, 0.72, function(k, dt, t) -- one breath, heels down, and all of it goes into a finger
			local e = out(k * 1.4)
			local lean = rad(-3 - 9 * e)
			face(p, k < 0.24 and "Shut" or "Open", k < 0.24 and "Blow" or "Smirk")
			p.cf = lane.Rotation * A(0, -0.3 * e, 0) + body(pos, 0, S, -0.24 * S * e).Position
			p.cf *= A(lean, 0, 0)
			p.squash = V(1 + 0.04 * e, 1 - 0.05 * e, 1 + 0.04 * e)
			plant(p, 0.42 + 0.22 * e, 0.4 * e, 0.24 * e, lean)
			p.rh, p.lh = reach(1.1, -0.5, -0.7):Lerp(AIM, e), reach(-1.0, -0.5, -0.7):Lerp(BRACE, e)
			p.fist = 1 + 0.4 * e + (k > 0.3 and sin(t * 70) * 0.02 or 0)
			gather(t, 0.75 * seg(k, 0.12, 0.6), lerp(2.6, 1.4, k))
			lamp.CFrame, light.Brightness = CFrame.new(tip() + V(0, 1, 0)), 0.35 * k
			if every(t, dt, 9) and k > 0.2 then
				hoop(CFrame.lookAt(tip(), front) * A(pi / 2, 0, 0), 1.7 - 0.6 * k, 0.3, floor(t * 9) % 2 == 0 and MINT or color, 0.2)
				FX.Sound("tick", 1 + k, 0.8)
			end
			if c.once("charge") then FX.Sound("charge", 1.1, 1.2) end
			cam(front:Lerp(pos + V(0, 3.7, 0), 0.12 * k), pos + lane:VectorToWorldSpace(V(0.6, 3.5, -0.6)), 46 - 4 * k, -3)
		end)
		local prof = over((lane * CFrame.new(side * 11, 4, -2.6)).Position)
		local aim = (lane * CFrame.new(0, 3.3, -4.6)).Position
		local release = 1.12
		run(c, release, function(k, _, t) -- dead still. The finger bends against the thumb
			local lean = rad(-12)
			face(p, "Open", "Smirk")
			p.cf = lane.Rotation * A(0, -0.3 + 0.2 * k, 0) + body(pos + lane.LookVector * -0.4 * k, 0, S, -0.27 * S).Position
			p.cf *= A(lean, 0, 0)
			plant(p, 0.64, 0.45, 0.27, lean)
			p.rh, p.lh = AIM + V(0, 0, 0.18 * k), BRACE
			p.fist = 1.4 + 0.2 * k + sin(t * 90) * 0.03
			gather(t, 1, lerp(1.7, 0.7, k))
			lamp.CFrame, light.Brightness = CFrame.new(tip() + V(0, 1, 0)), 0.35 + 0.2 * k
			if c.once("hold") then FX.Sound("wind", 1.8, 0.6, 0.3) end
			cam(prof, aim, 50 - 5 * inn(k, 2), side * -2)
		end)
		-- the flick
		local muzzle = tip()
		local from, to = muzzle, boss
		face(p, "Open", "Open")
		FX.Sound("tick", 0.7, 1.6); FX.Sound("energyBlast", 1.2, 1); FX.Sound("wind", 1.4, 1.8, 0.6)
		FX.SpeedLines(0.4, WHITE); FX.Shake(1.6)
		spark(muzzle + lane.LookVector * 1.6, 3.4, WHITE); FX.Burst(muzzle, "spark", 14, WHITE, color, 30, 1, 0.35)
		FX.Puffs(pos + V(0, 0.4, 0.6), 8, 8, 1.3, DUST, 0.6, 1.6)
		local last = 0
		local function blast(t: number)
			local T = t - release
			wind(from, to, T, 0.3, 0.8, 7)
			local z = floor(seg(T, 0, 0.32) * 7)
			if z > last then -- dust kicked up where the first ring has just been
				last = z
				local at = from:Lerp(to, z / 7)
				FX.Puffs(V(at.X, FLOOR + 0.5, at.Z), 4, 3 + z * 0.7, 1 + z * 0.12, DUST, 0.6, 2.4)
			end
		end
		local REST, KICK = CFrame.new(0.72, 0.1, -1.85) * A(rad(8), 0, 0), reach(1.0, 0.85, -1.05, 58)
		local function recoil(e: number)
			local lean = rad(-12 + 27 * e)
			p.point, p.fist, p.squash = true, 1.6, Vector3.one
			p.cf = lane.Rotation * A(0, -0.1 * (1 - e) - 0.35 * e, 0) + body(pos - lane.LookVector * (0.4 + 1.5 * e), 0, S, -0.2 * S * (1 - 0.5 * e)).Position
			p.cf *= A(lean, 0, 0)
			plant(p, 0.6, 0.45, 0.18 * (1 - 0.5 * e), lean)
			p.rh, p.lh = REST:Lerp(KICK, e), BRACE:Lerp(reach(-1.25, 0.1, -0.3), e)
		end
		run(c, hit, function(k, _, t)
			face(p, "Open", "Open"); recoil(out(seg(k, 0.4, 1) * 1.2))
			if k > 0.3 and c.once("hang") then CameraRig.Hit(0.6) end -- the finger is out: let it be seen
			zap(t, 0.7 * (1 - k), 0.15, function(i)
				local a = i * 1.26
				return arm(c, 0.3, a, 0.4 * S), arm(c, 0.95, a + 1, 0.6 * S)
			end)
			lamp.CFrame, light.Brightness = CFrame.new(muzzle), 0.8 * (1 - k)
			blast(t)
			cam(prof + lane.RightVector * side * 0.8 * k, aim - lane.LookVector * -0.6 * k, 52 + 5 * out(k), side * lerp(-2, 4, k))
		end)
		zap(0, 0, 0, function() return pos, pos end)
		light.Brightness = 0
		CameraRig.Hit(1.2); FX.ImpactFrame(color); FX.Shake(2); FX.Sound("boom", 0.8, 1.4)
		spark(boss + V(0, 0, 4), 9, WHITE); hoop(CFrame.lookAt(boss + V(0, 0, 3.5), pos + V(0, 5, 0)) * A(pi / 2, 0, 0), 2, 13, MINT, 0.42)
		local eye = over((lane * CFrame.new(side * 6.5, 7.4, 12.5)).Position)
		watch(c, function(k, t) -- the finger smarts a little
			local calm = smooth(seg(k, 0.45, 1))
			face(p, k < 0.5 and "Shut" or "Open", k < 0.5 and "Open" or "Smirk"); recoil(1 - 0.6 * calm)
			p.point = k < 0.5
			p.fist = lerp(1.6, 1, calm)
			p.rh = KICK * A(sin(t * 34) * 0.18 * (1 - k), 0, 0):Lerp(CFrame.identity, calm)
			blast(t)
			settle(c, seg(k, 0.25, 1), eye, (lane * CFrame.new(0, 3.6, -8)).Position, 60, 4 * side)
		end)
		p.point = false
	end

	------------------------------------------------------------------ R
	function scenes.FullPowerGalePunch(c)
		local small = c.S
		local p, S, pos, color = begin(c, 2.2)
		local home = c.pos
		pos = stand(c, 13, 5, 26)
		local side = pos.X > 4 and -1 or 1
		local hit = c.data.HitAt
		local zap, wind = sparks(c, 12), gust(c, 10)
		local lamp, light = lantern(c)
		local H = 25
		local top = pos + V(0, H, 0)
		FX.Mood(hex("8AD8B8"), -0.14, 0.35, -0.12)

		-- old scars showing through the glove: always on the side the lens is on
		local marks, scars = keep(c, Instance.new("Model")), {}
		marks.Name, marks.Parent = "Scars", FX.Folder
		for i, s in { { -0.08, 0.1, 24, 0.2 }, { 0.07, 0.0, -34, 0.18 }, { -0.05, -0.09, 12, 0.13 } } do
			scars[i] = { p = solid(marks, "box", hex("B8505C")), s = s }
		end
		local function scar(on: boolean)
			local q = c.rig.drawn or p
			local z = q.scale * (q.fist or 1)
			local lens = CameraRig.Override
			local cf = lens and CFrame.lookAt(c.rig:HandWorld().Position, lens.Position)
			for _, e in scars do
				e.p.Size = V(e.s[4], 0.03, 0.03) * z
				e.p.CFrame = on and cf and cf * CFrame.new(e.s[1] * z, e.s[2] * z, -0.3 * z) * A(0, 0, rad(e.s[3])) or AWAY
			end
		end
		-- a tail of painted fire behind him, never over him. way = where it streams
		local tailInk = inked(c, "Tail", EDGE)
		local tail = {}
		for i = 1, 7 do
			tail[i] = solid(tailInk, "flame", i == 1 and WHITE or i <= 3 and MINT or i <= 5 and GREEN or DEEP)
		end
		local function comet(at: Vector3, way: Vector3, len: number, w: number, t: number)
			local cf = CFrame.lookAt(at, at + way + V(0.001, 0, 0.001)) * A(-pi / 2, 0, 0)
			for i, q in tail do
				if len < 0.1 then
					q.CFrame = AWAY
					continue
				end
				local ring = i == 1 and 0 or w * 0.5
				local a = i * 1.05 + t * 9
				local l = len * (i == 1 and 0.75 or 0.6 + 0.4 * abs(sin(t * 15 + i * 1.9)))
				q.Size = V(w * (i <= 3 and 0.8 or 1.1), l, w * (i <= 3 and 0.8 or 1.1))
				q.CFrame = cf * CFrame.new(cos(a) * ring, l * 0.46, sin(a) * ring) * A(0, a, 0)
			end
		end
		-- lightning tearing off him, always away from the body
		local function shed(t: number, power: number, at: Vector3, way: Vector3, r: number)
			zap(t, power, 0.2, function(i)
				local a = i / 12 * pi * 2 + floor(t * 16) * 0.7
				local o = V(cos(a), sin(a * 2.3) * 0.7, sin(a))
				return at + o * S * 1.35, at + o * r + way * (1.5 + i % 4)
			end)
		end

		-- 1. his own fist
		local near = pos + V(-0.9, 4.9, 15)
		run(c, 1.1, function(k, dt, t)
			local shut = out(seg(k, 0.46, 0.6))
			local lean = rad(-13 + 8 * shut)
			face(p, shut > 0 and "Open" or "Shut", "Smirk")
			p.cf = body(pos, pi - side * 0.12, S, -0.06 * S * shut, lean)
			plant(p, 0.42 + 0.12 * shut, 0, 0.06 * shut, lean)
			local shiver = (1 - shut) * sin(t * 44) * 0.014
			p.rh, p.lh = reach(1.0, -0.42 + shiver + 0.08 * shut, -1.4, 52, 0, -8), reach(-1.18, -0.5, 0.05)
			p.fist = 1.34 - 0.18 * sin(seg(k, 0.44, 0.58) * pi) + 0.16 * shut
			scar(true)
			zap(t, shut, 0.15, function(i)
				local a = i * 2.1 + t * 7
				local s = ((i * 0.31 + t * 0.9) % 1)
				return arm(c, s * 0.8, a, 0.34 * S), arm(c, math.min(1.1, s * 0.8 + 0.35), a + 1.7, 0.46 * S)
			end)
			lamp.CFrame, light.Brightness = CFrame.new(pos + V(1, 4, 7)), 0.45 * shut
			if shut > 0 and c.once("close") then
				FX.Sound("land", 0.6, 1.5); FX.Sound("zap", 0.8, 1); FX.Shake(1)
				hoop(pos + V(0, 0.4, 0), 1, 14, color, 0.5); hoop(pos + V(0, 0.6, 0), 1, 9, MINT, 0.42)
				spark(c.rig:HandWorld().Position + V(0, 0, 1), 2.6, MINT)
			end
			if shut > 0 and every(t, dt, 8) then FX.Sound("zap", 1.5 + rng:NextNumber(0, 0.4), 0.35); FX.Shake(0.3) end
			cam(near + V(0.3, -0.4, -2.2) * smooth(k), pos + V(-0.3, 4.05, 0), 42 - 2 * smooth(k), side * lerp(3, -2, k))
		end)
		scar(false)

		-- 2. straight up
		local from2 = over(pos + V(side * 8.5, 3, -14))
		local up = 0
		run(c, 2.25, function(k, dt, t)
			local dip, lift = sin(seg(k, 0, 0.14) * pi), out(seg(k, 0.1, 1), 2.4)
			up = H * lift
			local at = pos + V(0, up, 0)
			local cock = smooth(seg(k, 0.4, 0.9))
			local fly = seg(k, 0.1, 0.2)
			face(p, "Open", "Open")
			-- two turns, and he comes out of them facing the boss
			p.cf = body(at, -pi * 5 * (1 - lift), S, -0.4 * S * dip, rad(-8 * fly * (1 - cock) + 10 * cock))
			if fly > 0 then
				p.rf, p.lf = foot(0.48, -1.2, 0.45 * fly, -40 * fly), foot(-0.46, -1.05, -0.25 * fly, 14 * fly)
			else
				plant(p, 0.6, 0, 0.4 * dip, 0)
			end
			p.rh = reach(1.05, -0.7, 0.2):Lerp(reach(0.75, 0.9, -0.5, 70), fly):Lerp(reach(1.62, 0.32, 0.62, 10), cock)
			p.lh = reach(-1.05, -0.7, 0.2):Lerp(reach(-0.8, -0.1, -1.2), cock)
			p.fist = 1.5 + 0.55 * cock
			p.squash = V(1 - 0.06 * fly, 1 + 0.08 * fly * (1 - cock), 1 - 0.06 * fly)
			local rush = fly * (1 - 0.75 * cock)
			comet(at + V(0, -0.9, 0), V(0, -1, 0), (2.5 + 10 * rush) * fly, 1.9, t)
			shed(t, fly, at + V(0, 3.6, 0), V(0, -1.4, 0), 7.5)
			lamp.CFrame, light.Brightness = CFrame.new(at + V(side * 4, 4, -8)), 0.8
			if fly > 0 and c.once("jump") then
				FX.Sound("jump", 0.6, 1.6); FX.Sound("boom", 0.8, 1.1); FX.Shake(2); FX.SpeedLines(0.5, MINT)
				hoop(pos + V(0, 0.4, 0), 1.5, 20, WHITE, 0.55); hoop(pos + V(0, 0.7, 0), 1, 13, color, 0.45)
				FX.Puffs(pos + V(0, 0.4, 0), 10, 11, 1.8, DUST, 0.8, 1.6); FX.Rubble(pos, 7, 8, hex("3C4A4A"))
			end
			if fly > 0 and every(t, dt, 7) then
				hoop(at + V(0, -0.5, 0), 4.6, 2, floor(t * 7) % 2 == 0 and MINT or color, 0.3); FX.Sound("zap", 1.2 + k, 0.5); FX.Shake(0.5)
			end
			-- the lens is left behind on the ground first, then catches up
			local eye = V(from2.X, math.max(from2.Y, pos.Y + up * 0.72 - 1), from2.Z)
			cam(eye, at + V(0, 3.2 - 0.9 * rush, 0), 50 + 4 * rush, side * lerp(7, -5, k))
		end)

		-- 3. the top of the jump: for a moment there is only the shape of him
		local halo = keep(c, Instance.new("Model"))
		halo.Name, halo.Parent = "Halo", FX.Folder
		local rays, discs = {}, {}
		for i = 1, 18 do rays[i] = solid(halo, "spike", i % 2 == 0 and GREEN or DEEP) end
		for i, col in { DEEP, MINT, hex("1C9A70") } do discs[i] = solid(halo, "tube", col) end
		local line: Highlight? = c.rig.highlight
		local ink0 = line and line.OutlineColor or EDGE
		local guard = keep(c, Instance.new("Folder")) -- whatever happens, he gets his colours back
		guard.Destroying:Connect(function()
			if line then line.FillTransparency, line.OutlineColor = 1, ink0 end
		end)
		-- light round his edges: the same pose in mint, a little larger, just behind him
		local rim: any = OrbHero.new("GreenHeir", MINT)
		keep(c, rim.model)
		for _, e in rim.parts do cel(e.part) end
		local eye3 = V(pos.X + 3.4, top.Y + 0.6, pos.Z - 17.6)
		local function flare(e: number, t: number)
			local mid = top + V(0, 3.9, 0)
			local cf = CFrame.lookAt(mid, eye3) * CFrame.new(0, 0, 7) -- behind him, square to the lens
			for i, q in discs do
				local r = ({ 8.7, 8.1, 7.4 })[i] * e * (1 + 0.03 * sin(t * 19 + i * 2))
				if r < 0.1 then q.CFrame = AWAY continue end
				q.Size, q.CFrame = V(0.1, r * 2, r * 2), cf * CFrame.new(0, 0, -i * 0.12) * A(0, pi / 2, 0)
			end
			for i, q in rays do
				local l = (i % 2 == 0 and 5.2 or 8) * e * (0.8 + 0.2 * sin(t * 23 + i * 2.7))
				if e < 0.05 then q.CFrame = AWAY continue end
				q.Size = V(1.9, l, 0.1)
				q.CFrame = cf * A(0, 0, i / 18 * pi * 2 + t * 0.5) * CFrame.new(0, 7.6 * e + l * 0.42, 0.1)
			end
		end
		FX.Sound("sub", 1.2, 1.2); FX.Sound("charge", 0.7, 1.3)
		run(c, 2.95, function(k, _, t)
			local at = top + V(0, 0.7 * sin(k * pi), 0)
			local dark = k < 0.36
			local e = out(k * 4)
			face(p, "Open", dark and "Smirk" or "Open")
			p.cf = body(at, -0.38 - 0.16 * k, S, 0, rad(9 + 5 * k))
			p.squash = Vector3.one
			p.rf, p.lf = foot(0.72, -1.3, 0.35, -30), foot(-0.5, -1.0, -0.4, 20)
			p.rh, p.lh = reach(2.4, 0.62 + 0.08 * k, 0.5 + 0.2 * k, 10), reach(-1.45, -0.42, -0.75, 10)
			p.armWidth = 0.2
			p.fist = 2.05 + 0.35 * smooth(seg(k, 0.42, 0.8))
			if line then
				line.FillColor, line.FillTransparency, line.OutlineColor = hex("06281D"), dark and 0.12 or 1, dark and MINT or ink0
			end
			local q = table.clone(c.rig.drawn or p)
			q.scale *= 1.16
			q.cf += (q.cf.Position - eye3).Unit * 1.4
			rim:Render(q)
			for key, e2 in rim.parts do e2.part.Transparency = rim.visible[key] and 0 or 1 end
			flare(e * (1 + 0.16 * out(seg(k, 0.42, 0.55)) - 0.1 * k), t)
			comet(at, V(0, -1, 0), 0, 0, t)
			local h = c.rig:HandWorld().Position
			zap(t, dark and 0.35 or 1, 0.2, function(i) -- all of it runs to the fist
				if i <= 8 then
					local a = i / 8 * pi * 2 + floor(t * 16) * 0.8
					local o = V(cos(a), sin(a), 0)
					return h + o * 1.4, h + o * (2.6 + i % 3 * 0.5)
				end
				return arm(c, 0.1 * (i - 8), i * 2, 0.4 * S), arm(c, 0.9, i * 2 + 2, 0.6 * S)
			end)
			lamp.CFrame, light.Brightness = CFrame.new(at + V(3, 4, -9)), dark and 0 or 1
			if not dark and c.once("reveal") then
				FX.Sound("zap", 0.7, 1.4); FX.Sound("lunge", 0.8, 1); FX.Shake(1.2); FX.SpeedLines(0.35, MINT); spark(h + V(0, 0, -1.6), 4, WHITE)
			end
			cam(eye3 + V(-1.2 * k, 0, 1.2 * k), at + V(0, 3.6, 0), 52 - 4 * out(seg(k, 0.4, 0.7)), side * lerp(-4, 3, k))
		end)
		flare(0, 0)
		rim.model:Destroy()
		p.armWidth = 0.13
		if line then line.FillTransparency, line.OutlineColor = 1, ink0 end

		-- 4. down, fist first
		local land = pos
		local aim = (V(BOSS.X, FLOOR + 6, BOSS.Z + 4) - (land + V(0, 3.4, 0))).Unit
		local yaw = math.atan2(-aim.X, -aim.Z)
		local eye4 = over(land + V(side * 21, 5.6, -3))
		local look4 = land + V(0, 4.4, -7)
		FX.Sound("lunge", 0.5, 1.8); FX.Sound("wind", 1.2, 1.4, 0.6); FX.SpeedLines(0.6, WHITE)
		run(c, hit, function(k, dt, t)
			local fall, blow = inn(seg(k, 0, 0.74), 1.8), inn(seg(k, 0.84, 1), 2)
			local at = land:Lerp(top, 1 - fall)
			local down = seg(k, 0.74, 0.8)
			face(p, "Open", "Open")
			local lean = lerp(rad(-62), rad(8 - 34 * blow), down)
			p.cf = body(at, yaw - 0.5 * down * (1 - blow) - 0.3 * side * blow, S, -0.28 * S * down, lean)
			if down > 0 then
				plant(p, 0.66, 0.5 * down, 0.28 * down, lean)
			else
				p.rf, p.lf = foot(0.42, -1.3, 0.6, -46), foot(-0.42, -1.15, 0.9, -60)
			end
			p.rh = reach(0.3, 0.25, -2.0):Lerp(reach(1.5, 0.15, 0.95), down):Lerp(reach(0.35, 0.02, -2.5), blow)
			p.lh = reach(-1.3, 0.1, 0.8):Lerp(reach(-0.5, 0.05, -1.4), down):Lerp(reach(-1.35, -0.1, 0.7), blow)
			p.fist = 2.3 + 0.5 * blow
			comet(at + V(0, 5.6, 1.6), V(0, 1, 0.35), (5 + 6 * fall) * (1 - down), 2.4, t)
			shed(t, 1 - 0.4 * down, at + V(0, 3.4, 0), V(0, 2.2 * (1 - down), 0), 6.5)
			lamp.CFrame, light.Brightness = CFrame.new(at + V(side * 7, 4, -5)), 0.9
			if down < 1 and every(t, dt, 13) then hoop(at + V(0, 5, 0.6), 2.4, 6.4, floor(t * 13) % 2 == 0 and WHITE or color, 0.3) end
			if down > 0 and c.once("land") then
				FX.Shake(1.8); FX.Sound("land", 0.5, 1.6); hoop(land + V(0, 0.4, 0), 1.5, 15, WHITE, 0.4)
				FX.Puffs(land + V(0, 0.4, 2), 7, 10, 0.9, DUST, 0.6, 1.2); FX.Rubble(land, 6, 8, hex("3C4A4A"))
			end
			local late = smooth(seg(k, 0.3, 0.8)) -- the lens falls beside him
			cam(V(lerp(pos.X + side * 19, eye4.X, late), math.max(eye4.Y, at.Y - 1.5 - 2 * late), lerp(pos.Z - 5, eye4.Z, late)), (at + V(0, 4.4, 0)):Lerp(look4, smooth(seg(k, 0.55, 0.9))), 58, side * lerp(-8, 2, k))
		end)

		-- one full-power punch: a cone of torn air the width of the street
		local fist = c.rig:HandWorld().Position + aim * 5.5 -- clear of the glove: the punch itself has to be seen
		local cone = inked(c, "GaleCone", EDGE)
		local shards = {}
		for i = 1, 20 do
			local wide = i % 2 == 0 and 0.25 or 0.12
			local a = i / 20 * pi * 2 + 0.2
			shards[i] = {
				p = solid(cone, "spike", i % 4 == 0 and GREEN or i % 4 == 1 and MINT or i % 4 == 2 and DEEP or color),
				dir = CFrame.lookAt(fist, fist + aim) * A(0, 0, a) * A(wide, 0, 0), len = i % 2 == 0 and 22 or 31, w = i % 2 == 0 and 1.7 or 2.4,
			}
		end
		for _, q in shards do q.p.Transparency = 0.25 end
		CameraRig.Hit(2); FX.ImpactFrame(color); FX.Shake(3)
		FX.Sound("boom", 0.45, 1.8); FX.Sound("blastBig", 0.8, 1.3); FX.Sound("wind", 0.8, 2, 0.8); FX.SpeedLines(0.65, WHITE)
		spark(fist - aim * 1.5, 4.5, WHITE); hoop(land + V(0, 0.4, 0), 2, 15, color, 0.45)
		FX.Burst(fist, "spark", 14, WHITE, color, 60, 1.6, 0.5)
		zap(0, 0, 0, function() return land, land end)
		comet(land, V(0, 1, 0), 0, 0, 0)
		local swept = 0
		local rim = V(BOSS.X, FLOOR + 6, BOSS.Z + 4)
		watch(c, function(k, t)
			local T = t - hit
			wind(fist, rim, T, 0.34, 1.6, 9.5)
			for i, q in shards do
				local grow, gone = out(seg(T, 0, 0.14 + i % 3 * 0.03)), seg(T, 0.2 + i % 4 * 0.03, 0.46)
				if gone >= 1 then q.p.CFrame = AWAY continue end
				-- the point stays at the fist, then the whole shard is carried off down the street
				local l = q.len * grow * (1 - 0.35 * gone)
				local z = q.w * (1 - gone)
				q.p.Size = V(z, math.max(0.1, l), z)
				q.p.CFrame = q.dir * CFrame.new(0, 0, -(l / 2 + 1 + gone * 24)) * A(pi / 2, 0, 0)
			end
			local n = floor(seg(T, 0, 0.36) * 8)
			if n > swept then
				swept = n
				local at = fist:Lerp(rim, n / 8)
				for x = -1, 1, 2 do FX.Puffs(V(at.X + x * (2 + n * 0.8), FLOOR + 0.6, at.Z), 3, 3.5, 0.8 + n * 0.14, DUST, 0.75, 3) end
			end
			if k > 0.3 and c.once("dust") then FX.Puffs(land + V(0, 0.3, 1), 9, 10, 1.1, DUST, 1, 0.8) end
			-- the punch hangs, then he sinks into a low stance with one hand on the street
			local low = smooth(seg(k, 0.2, 0.36))
			local rise = smooth(seg(k, 0.72, 1))
			local z = lerp(S, small, smooth(seg(k, 0.55, 1)))
			local lean = rad(lerp(lerp(-26, -20, low), 0, rise))
			local drop = lerp(lerp(0.28, 0.5, low), 0, rise)
			face(p, "Open", low > 0.5 and "Smirk" or "Open")
			p.scale = z
			p.cf = body(land:Lerp(home, rise), lerp(yaw - side * lerp(0.3, 0.85, low), 0, rise), z, -drop * z, lean)
			plant(p, lerp(0.66, 0.42, rise), 0.5 * (1 - rise), drop, lean)
			p.rh = reach(0.35, 0.02, -2.5):Lerp(reach(1.3, -0.5, -0.75, 20), low):Lerp(reach(1.28, -0.3, -0.25), rise)
			p.lh = reach(-1.35, -0.1, 0.7):Lerp(reach(-0.85, -0.78, -0.85, -20), low):Lerp(reach(-1.28, -0.3, -0.25), rise)
			p.fist = lerp(lerp(2.8, 1.35, low), 1, rise)
			light.Brightness = 0.8 * (1 - low)
			settle(c, seg(k, 0.5, 1), eye4 + V(side * 1.5, 0.8, 1) * out(k * 3), look4, 58, 2 * side, true)
		end)
	end

	return scenes
end
