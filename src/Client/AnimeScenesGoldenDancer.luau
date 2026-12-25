--!strict
-- Shadow Risers. The Golden Sword Dancer: SwordDance, SwiftStep and DanceOfLight.
-- Her light is cut out of paper: long tapered ribbons in three flat tones (gold edge, cream, white heart) with an ink rim.
-- SmoothPlastic only, nothing glows by material. AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local WHITE, EDGE = Color3.new(1, 1, 1), hex("2A1B0C")
local GOLD, CREAM, PALE, AMBER = hex("D9A23A"), hex("FFE9A8"), hex("FFF4CC"), hex("A8701E")
local STEEL, SHEEN, SHADE = hex("DDE2EA"), hex("F7F9FC"), hex("A9B2C2")
local IVORY, DUST = hex("ECEAE4"), hex("E6DCC6")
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
	local function inked(c: any, name: string): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, EDGE, 0, Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- box, tube (along X), ball (stretches), wedge; spike (kit mesh) stands up along +Y
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
		elseif shape == "wedge" then
			q = Instance.new("WedgePart")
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
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		if r1 < 8.5 and r0 < r1 then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1)) end -- a wide rim turns to mud as it fades, a closing one blots the road
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3)
		local look = CFrame.lookAt(at, at + lensFrom(at))
		for i, l in { { 1.25, EDGE }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", look * CFrame.new(0, 0, -i * 0.12) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	local function shards(at: Vector3, n: number, power: number)
		FX.Burst(at, "spark", n, WHITE, CREAM, power, 0.9, 0.38)
		FX.Burst(at, "spark", n // 2, CREAM, GOLD, power * 0.7, 1.1, 0.45)
	end

	------------------------------------------------------------------ ribbons of light
	local LIGHT: { any } = { { GOLD, 1 }, { CREAM, 0.68 }, { WHITE, 0.24 } }
	local WIND: { any } = { { GOLD, 1 }, { PALE, 0.62 } }
	-- draws the piece tail..head (0..1) of the line at(u), pointed at both ends; lead > 1 moves the belly towards the head
	local function ribbon(m: Instance, n: number, layers: { any }?): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
		local set = layers or LIGHT
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, "box", l[1]) end
		end
		local shown = true
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?, lead: number?)
			if not at or not tail or not head or not w or head - tail < 0.004 or w < 0.03 then
				if shown then
					shown = false
					for _, r in rows do
						for _, q in r do q.CFrame = AWAY end
					end
				end
				return
			end
			shown = true
			local prev = at(tail)
			for i, r in rows do
				local nxt = at(lerp(tail, head, i / n))
				local len = (nxt - prev).Magnitude
				if len < 0.01 then
					for _, q in r do q.CFrame = AWAY end
				else
					local mid, dir = (prev + nxt) / 2, (nxt - prev) / len
					local see = lensFrom(mid)
					local flat = see - dir * see:Dot(dir)
					flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 1, 0)
					local z = w * math.max(0.05, sin(pi * ((i - 0.5) / n) ^ (lead or 1)) ^ 0.8)
					for j, q in r do
						local wide = z * set[j][2]
						local lift = flat * j * (0.05 + w * 0.02)
						q.Size = V(wide, 0.06, len + wide * 0.16)
						q.CFrame = CFrame.lookAt(mid + lift, nxt + lift, flat)
					end
				end
				prev = nxt
			end
		end
	end
	-- wind curling round a pair of boots: power = how tight and how much of it there is
	local function swirl(c: any, count: number): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "BootWind")
		local list = {}
		for i = 1, count do list[i] = ribbon(m, 12, WIND) end
		return function(at: Vector3?, r: number?, power: number?, t: number?)
			for i, draw in list do
				if not at or not r or not power or not t or power < 0.04 then draw() continue end
				local a0 = i / count * pi * 2 + t * (8 + i % 2 * 3)
				local high = 0.15 + ((i * 0.37 + t * 0.9) % 1) * 0.9
				local wide = r * (0.8 + 0.3 * (i % 3) / 2)
				draw(function(u: number): Vector3
					local a = a0 + u * 3.3
					local z = wide * (0.75 + 0.4 * u)
					return at + V(cos(a) * z, high + 0.45 * u, sin(a) * z * 0.9)
				end, 0, 0.35 + 0.65 * power, 0.42 * power, 1.5)
			end
		end
	end

	------------------------------------------------------------------ the longsword
	-- replaces the plain one: four ground faces, a gold guard, a white grip. aura = 0..1, light running along the edges
	local function sword(c: any): any
		local m = inked(c, "SilverLongsword")
		local set: { any } = {}
		local function add(shape: string, color: Color3, size: Vector3, at: CFrame): any
			local e = { p = solid(m, shape, color), size = size, at = at }
			table.insert(set, e)
			return e
		end
		local L, W, T = 1.95, 0.165, 0.05
		local along = CFrame.fromMatrix(V(0, 0, -0.42 - L / 2), V(0, 0, 1), V(1, 0, 0), V(0, 1, 0))
		for i, turn in { A(0, 0, 0), A(0, pi, 0), A(0, 0, pi), A(pi, 0, 0) } do
			add("wedge", i % 2 == 0 and SHEEN or i == 1 and SHADE or STEEL, V(L, T, W), along * turn * CFrame.new(0, T / 2, -W / 2))
		end
		add("spike", STEEL, V(T * 1.9, 1, W * 2.3), CFrame.new(0, 0, -0.42 - L) * A(-pi / 2, 0, 0))
		add("box", GOLD, V(0.115, 0.055, 0.75), CFrame.new(0, 0, -0.8)) -- inlay in the fuller
		add("box", GOLD, V(0.2, 0.34, 0.14), CFrame.new(0, 0, -0.37))
		for x = -1, 1, 2 do
			add("box", GOLD, V(0.15, 0.36, 0.11), CFrame.new(0, x * 0.29, -0.42) * A(x * 0.35, 0, 0))
			add("ball", CREAM, V(0.16, 0.14, 0.14), CFrame.new(0, x * 0.46, -0.49))
		end
		add("ball", CREAM, V(0.26, 0.17, 0.17), CFrame.new(0, 0, -0.37))
		add("tube", IVORY, V(0.72, 0.15, 0.15), CFrame.new(0, 0, 0.05) * A(0, pi / 2, 0))
		for i = 0, 2 do add("tube", GOLD, V(0.05, 0.17, 0.17), CFrame.new(0, 0, -0.14 + i * 0.22) * A(0, pi / 2, 0)) end
		add("ball", GOLD, V(0.22, 0.22, 0.2), CFrame.new(0, 0, 0.47))
		local halo = {}
		for i, l in { { GOLD, 0.42, 0.03 }, { CREAM, 0.27, 0.045 } } do
			halo[i] = { flat = solid(m, "box", l[1] :: Color3), tip = solid(m, "spike", l[1] :: Color3), w = l[2] :: number, t = l[3] :: number }
		end
		local self = { aura = 0, tip = V(0, -120, 0), root = V(0, -120, 0) }
		for _, a in c.crew do -- she paints her own ribbons, the see-through ones that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local rig = c.rig
		rig.Render = function(r: any, shown: any) -- right after the rig is posed, so it sits exactly in the hand
			OrbHero.Render(r, shown)
			local h, z = r:HandWorld(), (r.drawn or c.pose).scale
			for _, q in set do
				q.p.Size, q.p.CFrame = q.size * z, h * CFrame.new(q.at.Position * z) * q.at.Rotation
			end
			for _, q in halo do
				local a = self.aura * (1 + 0.1 * sin(os.clock() * 23))
				if a < 0.05 then
					q.flat.CFrame, q.tip.CFrame = AWAY, AWAY
				else
					local wide = (W + q.w * a * 0.8) * 2 * 0.72
					local long = 1.1 + q.w * a * 1.4
					q.flat.Size, q.flat.CFrame = V(q.t, wide, L) * z, h * CFrame.new(0, 0, (-0.5 - L / 2) * z)
					q.tip.Size, q.tip.CFrame = V(q.t, long, wide * 1.12) * z, h * CFrame.new(0, 0, (-0.5 - L) * z) * A(-pi / 2, 0, 0)
				end
			end
			self.root, self.tip = h * V(0, 0, -0.5 * z), h * V(0, 0, (-0.8 - L) * z)
		end
		keep(c, { Destroy = function() rig.Render = nil end })
		return self
	end
	-- a hand with the blade along dir; edge = the way the cutting edge looks
	local function grip(at: Vector3, dir: Vector3, edge: Vector3?): CFrame
		return CFrame.lookAt(at, at + dir, edge or V(0, 1, 0))
	end

	------------------------------------------------------------------ the hero
	-- the ponytail is caught by the breeze; x lifts it, z swings it sideways (radians)
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end
	-- a flat golden cut-out of her, for as long as the eye remembers
	local function echo(c: any, color: Color3): any
		local g = OrbHero.new("GoldenDancer", color)
		g.puppet, g.model.Name = true, "GoldenEcho"
		for key, e in g.parts do
			cel(e.part).Color = (key:match("^Eyes") or key:match("^Mouth")) and WHITE or color
		end
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.OutlineColor, hl.DepthMode, hl.Parent = color, EDGE, Enum.HighlightDepthMode.Occluded, g.model
		g.pose.cf = AWAY
		g:Render()
		keep(c, { Destroy = function() g:Destroy() end })
		local self = { pose = g.pose, at = nil :: number? }
		function self.Show(tr: number) -- 0 = fresh, 1 = gone
			if tr >= 1 then g.pose.cf = AWAY end
			g:Render()
			local glass = clamp((tr - 0.4) / 0.6, 0, 1) -- see-through parts lose their rim, so she thins away only at the end
			for key, e in g.parts do
				if g.visible[key] then e.part.Transparency = glass end
			end
			hl.FillTransparency, hl.OutlineTransparency = 0.2 + 0.8 * tr, glass
			hl.Enabled = tr < 1
		end
		return self
	end
	local function copy(q: any, p: any)
		for _, k in { "cf", "scale", "squash", "rh", "lh", "rf", "lf", "eyes", "mouth", "armWidth" } do q[k] = p[k] end
		q.swords = 1
	end
	local function yawTo(d: Vector3): number
		return math.atan2(-d.X, -d.Z)
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	local REST_L = reach(-1.28, -0.3, -0.25)
	local LOW = grip(V(1.28, -0.32, -0.35), V(0.35, -0.42, -1), V(1, 0.2, 0)) -- blade low at her side
	local WING = reach(-1.4, 0.25, 0.35) -- the free arm, held out like a dancer's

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
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- what is parked on her stage steps out of the picture for the close shots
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

	------------------------------------------------------------------ Q: one turn, one line of light
	function scenes.SwordDance(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, -8, 34)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local blade = sword(c)
		local m = inked(c, "DanceCrescent")
		local wide, thin = ribbon(m, 26), ribbon(m, 20, WIND)
		local HIGH, HIGHDIR = V(1.2, 0.95, -0.35), V(0.16, 1, 0.1)
		local BACK, BACKDIR = V(1.45, 0.25, 0.1), V(1, 0.12, 0.35)
		local END, ENDDIR = V(-0.55, -0.12, -1.42), V(-1, -0.16, -0.35)
		local yaw0 = pi - 0.35
		local eye1, look1 = pos + mid + V(1.6, -0.6, 12.4), pos + mid + V(-1, 1.7, 0)
		run(c, 0.5, function(k, dt)
			local e = out(seg(k, 0.05, 0.7))
			face(p, k < 0.22 and "Shut" or "Open", "Smirk")
			local lean = rad(5 * e)
			p.cf = body(pos, yaw0, S, 0, lean)
			plant(p, 0.42 - 0.06 * e, 0.14 * e, 0, lean)
			p.rh, p.lh = LOW:Lerp(grip(HIGH, HIGHDIR, V(1, 0, 0)), e), REST_L:Lerp(WING, e)
			breeze(c, dt, 0.1 * e, 0.1 * sin(k * 9))
			blade.aura = 0.75 * seg(k, 0.55, 1)
			if c.once("draw") then FX.Sound("draw", 1.15, 1.1) end
			if k > 0.62 then -- the glint runs up the steel
				local n = math.min(3, 1 + floor((k - 0.62) * 9))
				if c.once("glint" .. n) then spark(blade.root:Lerp(blade.tip, n / 3), 0.9 + n * 0.5, n == 3 and WHITE or CREAM); FX.Sound("tick", 1.4 + n * 0.2, 0.8) end
			end
			cam(eye1 - V(0, 0, 1.2 * k), look1, 48, -3)
		end)
		-- the blade as seen from above: degrees from the boss, clockwise. a turn on her toes with the arm swinging through
		local function turnAt(g: number): number return lerp(200, 0, g) end
		local function edgeAt(u: number): Vector3
			local a = rad(lerp(132, -78, u))
			return pos + mid + V(sin(a) * 8, 0.1 + sin(a) * 1.5, -cos(a) * 8)
		end
		local eye, look = pos + V(3.5, 14.5, 13), pos + V(0.6, 2, -3.2)
		run(c, hit, function(k, dt, t)
			local coil, go = out(seg(k, 0, 0.3)), smooth(seg(k, 0.3, 0.9))
			face(p, "Open", go > 0.1 and "Open" or "Smirk")
			local lean = rad(-7 * coil - 8 * go)
			p.cf = body(pos, pi * 2 - rad(turnAt(go)) - 0.25 * coil * (1 - go), S, (0.32 * sin(go * pi) - 0.14 * coil * (1 - go)) * S, lean)
			plant(p, 0.42 + 0.14 * go, lerp(0.1, 0.55, go), 0.12 * coil * (1 - go), lean)
			local swing = smooth(seg(go, 0.25, 1))
			p.rh = go > 0 and grip(BACK:Lerp(END, swing) + V(0, 0, -0.9 * sin(swing * pi)), BACKDIR:Lerp(ENDDIR, swing) + V(0, 0, -1.2 * sin(swing * pi)), V(0, 0.25, -1))
				or grip(HIGH, HIGHDIR, V(1, 0, 0)):Lerp(grip(BACK, BACKDIR, V(0, 0.25, -1)), coil)
			p.lh = WING:Lerp(reach(-1.5, 0.2, 0.2), go)
			blade.aura = 0.75 + 0.25 * go
			breeze(c, dt, 0.12 * go, 0)
			local head = smooth(seg(go, 0.34, 1))
			wide(edgeAt, math.max(0, head - 0.86), head, 2.1 * (0.4 + 0.6 * head), 1.35)
			thin(function(u) return edgeAt(u) * V(1, 1, 1) + V(0, 1.5 - u, 0) end, math.max(0, head - 0.6), head * 0.94, 0.5, 1.4)
			if go > 0 and c.once("go") then FX.Sound("swing", 1, 1.3); FX.Sound("wind", 1.5, 0.7, 0.4); FX.SpeedLines(0.22, PALE); FX.Puffs(pos + V(0, 0.4, 0), 6, 4.5, 0.9, DUST, 0.45, 1) end
			if head > 0.1 and head < 1 and every(t, dt, 22) then FX.Burst(edgeAt(head), "spark", 4, WHITE, CREAM, 14, 0.8, 0.35) end
			local e = smooth(seg(k, 0, 0.45))
			cam((eye1 - V(0, 0, 1.2)):Lerp(eye, e), look1:Lerp(look, e), lerp(48, 60, e), lerp(-3, 5, e))
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(CREAM); FX.Shake(1.7)
		FX.Sound("slash", 1.3, 1.5); FX.Sound("chime", 1.2, 0.8)
		spark(edgeAt(0.62), 4.4, WHITE); hoop(pos + V(0, 0.3, 0), 2, 10, CREAM, 0.36)
		for i = 0, 4 do shards(edgeAt(0.2 + i * 0.17), 7, 26) end
		watch(c, function(k, t)
			local gone = smooth(seg(t - hit, 0.1, 0.32))
			wide(edgeAt, lerp(0.14, 1, gone), 1, 2.3 * (1 - 0.6 * gone), 1.2)
			thin()
			local calm = smooth(seg(k, 0.35, 1))
			face(p, "Open", "Smirk")
			local lean = rad(-15 * (1 - calm))
			p.cf = body(pos:Lerp(home, calm), 0, S, -0.16 * S * (1 - calm), lean)
			plant(p, lerp(0.56, 0.42, calm), 0.55 * (1 - calm), 0.16 * (1 - calm), lean)
			p.rh, p.lh = grip(END, ENDDIR, V(0, 0.25, -1)):Lerp(LOW, smooth(k * 1.6)), reach(-1.5, 0.2, 0.2):Lerp(REST_L, calm)
			blade.aura = 1 - smooth(k * 1.5)
			settle(seg(k, 0.26, 1), eye, look, 60, 5)
		end)
	end

	------------------------------------------------------------------ E: the street is one step long
	function scenes.SwiftStep(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 17, 5, 26)
		local hit = c.data.HitAt
		local side = pos.X > 0 and 1 or -1 -- she comes from the middle of the street
		local mid = V(0, OrbHero.STAND * S, 0)
		local from = onStreet(pos + V(-side * 14, 0, 2.5))
		local way = pos - from
		local d = (way * V(1, 0, 1)).Unit
		local yaw = yawTo(d)
		local blade = sword(c)
		local wind = swirl(c, 5)
		local m = inked(c, "SwiftRibbons")
		local lines = {}
		for i = 1, 4 do lines[i] = ribbon(m, 14, i == 1 and LIGHT or WIND) end
		local ghosts: { any } = {}
		for i = 1, 3 do ghosts[i] = echo(c, i % 2 == 1 and CREAM or CREAM:Lerp(GOLD, 0.5)) end
		local TRAIL, TRAILDIR = V(1.25, 0.05, 0.75), V(0.3, 0.22, 1)
		local GUARD = reach(-1.2, -0.45, -0.85)
		local eye1, look1 = from + mid + V(side * 9, -1.3, 7.6), from + mid + V(side * 0.4, -0.7, 0)
		run(c, 0.45, function(k, dt, t)
			local e = out(k * 1.5)
			face(p, k < 0.15 and "Shut" or "Open", "Smirk")
			local lean = rad(-5 * e)
			p.cf = body(from, yaw, S, -0.46 * S * e, lean)
			plant(p, 0.46 + 0.08 * e, 0.85 * e, 0.46 * e, lean)
			p.squash = V(1 + 0.05 * e, 1 - 0.07 * e, 1 + 0.05 * e)
			p.rh, p.lh = LOW:Lerp(grip(TRAIL, TRAILDIR, V(1, 0, 0)), e), REST_L:Lerp(GUARD, e)
			breeze(c, dt, 0.08, 0.08 * sin(t * 14))
			wind(from + V(0, 0.1, 0), lerp(5.4, 3.2, out(k)), out(k * 1.6), t)
			blade.aura = 0.6 * k
			if c.once("coil") then FX.Sound("wind", 1.3, 1, 0.6); FX.Sound("draw", 1.5, 0.6) end
			if k > 0.5 and every(t, dt, 9) then hoop(from + V(0, 0.25, 0), 5, 1.6, PALE, 0.26) end
			if k > 0.8 and c.once("glint") then spark(blade.tip, 1.8, WHITE); FX.Sound("tick", 1.8, 1) end
			cam(eye1 - V(side * 0.6, 0, 1.4) * k, look1, 48, side * -4)
		end)
		local eye, look = pos + V(-side * 4, 5.2, 18.5), pos + V(-side * 6.5, 2.6, 1)
		local reachTo = way.Magnitude
		local over = V(0, 1, 0):Cross(d)
		-- ribbons that hang where she has been, each at its own height
		local function stream(i: number): (number) -> Vector3
			local high, wide = ({ 1.5, 0.45, 2.5, 3.5 })[i] * S * 0.5, ({ 1.1, -0.9, -1.3, 0.7 })[i]
			return function(u: number): Vector3
				return from + way * u + V(0, high + 0.35 * sin(u * 6 + i * 1.7), 0) + over * (wide + 0.4 * cos(u * 5 + i))
			end
		end
		local paths = { stream(1), stream(2), stream(3), stream(4) }
		run(c, hit, function(k, dt, t)
			local go = smooth(seg(k, 0.04, 0.8))
			local fast = sin(go * pi)
			face(p, "Open", "Open")
			local lean = rad(lerp(-10, -21, fast))
			p.cf = body(from:Lerp(pos, go), yaw, S, (-0.4 + 0.25 * fast) * S, lean)
			plant(p, 0.42, 0.95, 0.4 - 0.25 * fast, lean)
			p.squash = V(1 - 0.1 * fast, 1 - 0.08 * fast, 1 + 0.26 * fast)
			p.rh, p.lh = grip(TRAIL, TRAILDIR, V(1, 0, 0)), GUARD
			breeze(c, dt, 0.13, 0)
			blade.aura = 0.6 + 0.4 * go
			for i, draw in lines do
				local h = clamp(go - 0.04 * i, 0, 1)
				draw(paths[i], math.max(0, h - 0.8), h, (i == 1 and 1.5 or 0.95) * (0.4 + 0.6 * fast), 1.7)
			end
			wind(p.cf.Position - mid + V(0, 0.4, 0), 2.6, 0.8, t)
			if go > 0 and c.once("go") then
				FX.Sound("lunge", 1.2, 1.3); FX.Sound("swing", 1.4, 1); FX.SpeedLines(hit - t, PALE); FX.Shake(0.8)
				hoop(from + V(0, 0.3, 0), 1, 8, PALE, 0.34); FX.Puffs(from + V(0, 0.4, 0), 7, 5, 1.1, DUST, 0.45, 1.2)
			end
			for i = 1, 3 do -- wind rings she has gone through, and what the eye still sees of her
				if go > i * 0.25 - 0.17 and c.once("ring" .. i) then
					local at = from:Lerp(pos, go) + mid
					hoop(CFrame.lookAt(at, at + d) * A(-pi / 2, 0, 0), 1.2, 4.6 + i * 0.5, i % 2 == 0 and GOLD or CREAM, 0.42)
					copy(ghosts[i].pose, p); ghosts[i].at = t
					ghosts[i].pose.cf -= d * 2.6 -- a step behind, never over her
				end
			end
			for _, g in ghosts do
				if g.at then g.Show(clamp((t - g.at) / 0.3, 0.12, 1)) end
			end
			local e = smooth(seg(k, 0, 0.3))
			cam((eye1 - V(side * 0.6, 0, 1.4)):Lerp(eye, e), look1:Lerp(look, e):Lerp(pos + V(0, 2.8, 1), smooth(seg(k, 0.4, 1))), lerp(48, 58, e), side * lerp(-4, 4, e))
		end)
		CameraRig.Hit(1.3); FX.ImpactFrame(PALE); FX.Shake(1.6)
		FX.Sound("wind", 1.7, 1.2, 0.5); FX.Sound("chime", 1.4, 0.9); FX.Sound("land", 1.4, 0.9)
		for i = 0, 2 do hoop(pos + V(0, 0.3 + i * 0.12, 0), 1 + i, 19 - i * 5, i == 1 and CREAM or i == 0 and PALE or WHITE, 0.42 - i * 0.06) end
		spark(pos + mid + d * 2.4, 3.8, WHITE); shards(pos + V(0, 1, 0), 16, 30)
		watch(c, function(k, t)
			local gone = smooth(seg(t - hit, 0.03, 0.26))
			for i, draw in lines do draw(paths[i], lerp(0.16, 1, gone), 1, (i == 1 and 1.4 or 0.9) * (1 - 0.5 * gone), 1.5) end
			for _, g in ghosts do
				if g.at then g.Show(clamp((t - g.at) / 0.3, 0, 1)) end
			end
			-- up on her toes, one boot tucked behind
			local up, calm = sin(seg(k, 0, 0.7) * pi), smooth(seg(k, 0.5, 1))
			face(p, k > 0.12 and k < 0.6 and "Happy" or "Open", "Smirk")
			p.cf = body((pos + d * 0.9 * out(k * 2)):Lerp(home, calm), yaw * (1 - calm), S, 0.16 * S * up, rad(5 * up))
			p.squash = Vector3.one
			p.rf, p.lf = CFrame.new(0.3, -1.5, 0) * A(rad(-28 * up), 0, 0), CFrame.new(-0.36, -1.45 + 0.4 * up, 0.55 * up) * A(rad(-45 * up), 0, 0)
			p.rh, p.lh = grip(TRAIL, TRAILDIR, V(1, 0, 0)):Lerp(LOW, smooth(k * 2)), GUARD:Lerp(WING, out(k * 2)):Lerp(REST_L, calm)
			wind(p.cf.Position - mid, 2.6 + 1.4 * k, 1 - smooth(seg(k, 0.15, 0.85)), t)
			blade.aura = 1 - smooth(k * 1.5)
			settle(seg(k, 0.26, 1), eye, pos + V(0, 2.8, 1), 58, side * 4)
		end)
	end

	------------------------------------------------------------------ R: the lattice
	-- the ball: polished silver at power 0, full of light at power 1
	local function sphere(c: any): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "DanceBall")
		local skin, heart, shine = solid(m, "ball", STEEL), solid(m, "ball", CREAM), solid(m, "ball", WHITE)
		local bands = { solid(m, "tube", GOLD), solid(m, "tube", GOLD) }
		local rays = {}
		for i = 1, 8 do rays[i] = solid(m, "spike", i % 2 == 0 and GOLD or CREAM) end
		return function(at: Vector3?, size: number?, power: number?, t: number?)
			if not at or not size or size < 0.06 then
				for _, q in { skin, heart, shine, bands[1], bands[2] } do q.CFrame = AWAY end
				for _, q in rays do q.CFrame = AWAY end
				return
			end
			local k, now = power or 0, t or 0
			local see = lensFrom(at)
			local look = CFrame.lookAt(at, at + see)
			skin.Size, skin.CFrame, skin.Color = Vector3.one * size, CFrame.new(at), STEEL:Lerp(GOLD, k)
			heart.Size, heart.CFrame = V(0.8, 0.8, 0.2) * size, k > 0.1 and look * CFrame.new(0, 0, -0.42 * size) or AWAY
			shine.Size, shine.CFrame = V(0.26, 0.16, 0.1) * size, look * CFrame.new(-0.2 * size, 0.25 * size, -0.5 * size)
			for i, q in bands do
				q.Size, q.CFrame = V(0.09, 1.03, 1.03) * size, k < 0.5 and CFrame.new(at) * A(now * 3, i * pi / 2 + 0.4, 0.3) or AWAY
			end
			for i, q in rays do
				if k < 0.1 then q.CFrame = AWAY continue end
				local long = size * (i % 2 == 0 and 0.75 or 0.5) * k * (1 + 0.2 * sin(now * 30 + i * 2))
				q.Size = V(size * 0.24, long, size * 0.08)
				q.CFrame = look * A(0, 0, i / 8 * pi * 2 + now * 2.4) * CFrame.new(0, size * 0.5 + long * 0.42, 0)
			end
		end
	end
	function scenes.DanceOfLight(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 9, 8, 18)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c)
		clear(true)
		local blade = sword(c)
		FX.Mood(hex("F2C96A"), -0.16, 0.4, -0.05)

		-- 1. still, and the light comes up out of the street
		local box = keep(c, solid(FX.Folder, "box", CREAM))
		box.Transparency, box.Size, box.CFrame = 1, V(15, 0.2, 9), CFrame.new(G + V(0, 0.3, 1))
		local motes = Instance.new("ParticleEmitter")
		motes.Texture, motes.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(PALE, GOLD)
		motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.5), NumberSequenceKeypoint.new(1, 0) })
		motes.Lifetime, motes.Speed, motes.Rate = NumberRange.new(0.9, 1.6), NumberRange.new(3, 6), 34
		motes.LightEmission, motes.LightInfluence, motes.EmissionDirection, motes.Parent = 0.4, 0, Enum.NormalId.Top, box
		motes:Emit(12)
		local READY, READYDIR = V(1.05, -0.5, -0.95), V(0.3, 1, -0.06)
		run(c, 1.0, function(k, dt, t)
			face(p, k < 0.3 and "Shut" or "Open", "Smirk")
			local lean = rad(3 + sin(t * 2.4))
			p.cf = body(pos, -0.5, S, 0, lean)
			plant(p, 0.44, 0.1, 0, lean)
			local e = out(seg(k, 0, 0.45))
			p.rh, p.lh = LOW:Lerp(grip(READY, READYDIR, V(1, 0, 0)), e), reach(-1.25, -0.35, 0.1)
			breeze(c, dt, 0.07 + 0.04 * sin(t * 5), 0.13 + 0.07 * sin(t * 6.3))
			blade.aura = 0.55 * smooth(seg(k, 0.35, 1))
			if c.once("hush") then FX.Sound("wind", 0.8, 0.7, 1); FX.Sound("draw", 0.9, 1) end
			if k > 0.32 and c.once("eyes") then
				for x = -1, 1, 2 do spark(p.cf * (V(x * 0.36, 0.08, -1.12) * S), 0.9, x == 1 and WHITE or CREAM) end
				FX.Sound("chime", 0.9, 1)
			end
			if k > 0.7 and c.once("glint") then spark(blade.tip, 2.2, WHITE); FX.Sound("tick", 1.5, 1.2) end
			cam(pos + mid + V(2.4 - 1.1 * k, -0.9, -13.8 + 1.6 * k), pos + mid + V(0.5, 1.5, 0), 45, lerp(4, 1, k))
		end)

		-- the lattice: strand 1 is the lunge, two more for every beat of the dance
		local weave = inked(c, "LightLattice")
		local strands: { any } = {}
		local function strand(a: Vector3, b: Vector3, bow: Vector3, w: number)
			table.insert(strands, {
				at = function(u: number): Vector3 return a:Lerp(b, u) + bow * sin(u * pi) end,
				draw = ribbon(weave, 14), w = w, head = 0, tail = 0, push = 0,
			})
		end
		local P0, P1 = G + V(-12, 0, 2.5), G + V(9, 0, 4.5)
		strand(P0 + V(-3, 1.4, -2.4), P1 + V(5, 5.6, -3), V(0, -1.1, 0), 1.5)
		local NODE = { G + V(-9.5, 0, -2.5), G + V(9, 0, -5), G + V(-8.5, 0, -8), G + V(1.5, 0, -10.5) }
		local before = P1
		for i, n in NODE do
			local s = i % 2 == 1 and -1 or 1 -- the way this beat travels
			local z = (before.Z + n.Z) / 2
			local low, high = 0.9 + i % 3 * 0.7, 8.6 + i % 2 * 1.6
			strand(V(G.X - s * 15, FLOOR + low, z + 1), V(G.X + s * 15, FLOOR + high, z - 1), V(0, i % 2 == 0 and 1.5 or -1.3, 1), 1.25)
			strand(V(G.X - s * (4 + i * 2.2), FLOOR + 10.5, z), V(G.X + s * (3 + i), FLOOR + 0.6, z - 1), V(s * 1.5, 0, 0.6), 0.85)
			before = n
		end
		-- side = 1 swings the whole lattice round behind her, for the lens that watches from the side
		local function web(boost: number, side: number?)
			local h = side or 0
			for _, q in strands do
				q.draw(function(u: number): Vector3
					local o = q.at(u) + V(0, 0, q.push)
					return h > 0 and o:Lerp(V(G.X - 10 + (o.Z - G.Z + 5) * 0.35, o.Y + 0.8, G.Z - 6 + (o.X - G.X) * 0.95), h) or o
				end, q.tail, q.head, q.w * boost, 1)
			end
		end

		-- 2. a lunge right across the street
		FX.Mood(hex("F2C96A"), -0.1, 0.2, 0)
		local ghosts: { any } = {}
		for i = 1, 4 do ghosts[i] = echo(c, i % 2 == 1 and CREAM or CREAM:Lerp(GOLD, 0.5)) end
		local d2 = (P1 - P0).Unit
		local SWEEP, SWEEPDIR = V(1.35, -0.25, 0.5), V(0.6, -0.12, 1)
		local THRUST, THRUSTDIR = V(0.7, 0.2, -1.65), V(0.12, 0.12, -1)
		run(c, 2.2, function(k, dt, t)
			local coil, go = out(seg(k, 0, 0.2)), smooth(seg(k, 0.2, 0.74))
			local fast = sin(go * pi)
			local calm = smooth(seg(k, 0.78, 1))
			face(p, "Open", go > 0 and calm == 0 and "Open" or "Smirk")
			local lean = rad(lerp(-7 * coil, -22, go) + 10 * calm)
			p.cf = body(P0:Lerp(P1, go), yawTo(d2), S, (-0.4 * coil + 0.42 * fast) * S, lean)
			plant(p, 0.45, lerp(0.8 * coil, 1.05, go), 0.4 * coil - 0.3 * fast, lean)
			p.squash = V(1 - 0.08 * fast, 1 - 0.06 * fast, 1 + 0.2 * fast)
			local stab = smooth(seg(go, 0.45, 0.95))
			p.rh, p.lh = LOW:Lerp(grip(SWEEP, SWEEPDIR, V(1, 0, 0)), coil):Lerp(grip(THRUST, THRUSTDIR, V(1, 0, 0)), stab), reach(-1.25, 0.1, -0.6):Lerp(reach(-1.3, 0.35, 0.95), stab)
			breeze(c, dt, 0.12 * go, 0.05 * sin(t * 9))
			blade.aura = 0.55 + 0.45 * go
			strands[1].head = go
			web(1 + 0.25 * fast)
			if go > 0 and c.once("go") then
				FX.Sound("lunge", 0.9, 1.4); FX.Sound("slash", 1.1, 1); FX.SpeedLines(0.5, PALE); FX.Shake(1)
				hoop(P0 + V(0, 0.3, 0), 1, 10, CREAM, 0.4); FX.Puffs(P0 + V(0, 0.4, 0), 8, 6, 1.2, DUST, 0.5, 1.4)
			end
			if go > 0.05 and go < 0.98 and every(t, dt, 24) then FX.Burst(strands[1].at(go), "spark", 5, WHITE, CREAM, 12, 0.9, 0.45) end
			if k > 0.76 and c.once("stop") then spark(blade.tip, 3, WHITE); FX.Sound("steel", 1.4, 0.9); FX.Puffs(P1 + V(0, 0.3, 0), 5, 4, 0.9, DUST, 0.4, 1) end
			cam(G + V(lerp(-6, 4, smooth(k)), 4.6, 19.5), G + V(lerp(-7, 5, smooth(seg(k, 0.08, 0.85))), 3.6, 2), 56, lerp(-5, 4, k))
		end)

		-- 3. left, right, left, right
		local eye3, look3 = G + V(1.5, 9.5, 22), G + V(0, 4.4, -5)
		local beatNow = 0
		run(c, 3.0, function(k, dt, t)
			local n = math.min(4, 1 + floor(k * 4))
			local b = clamp(k * 4 - (n - 1), 0, 1)
			local start, stop = n == 1 and P1 or NODE[n - 1], NODE[n]
			local go = smooth(seg(b, 0, 0.62))
			local s = n % 2 == 1 and -1 or 1
			local dir = stop - start
			face(p, "Open", "Open")
			local lean = rad(-24)
			p.cf = body(start:Lerp(stop, go), yawTo(V(dir.X, 0, dir.Z - 6)) - s * 0.5 * go, S, (0.12 + 0.5 * sin(go * pi)) * S, lean)
			plant(p, 0.48, 0.8 * s, 0.05, lean)
			p.squash = V(1, 1, 1 + 0.16 * sin(go * pi))
			-- the cut goes the way she goes: from low behind to high ahead
			local x = s * lerp(-1.25, 1.2, go)
			p.rh = grip(V(x, lerp(-0.45, 0.75, go), -0.65 - 0.8 * sin(go * pi)), V(s * lerp(-1, 1, go), lerp(-0.35, 0.7, go), -0.35 - sin(go * pi)), V(0, 1, -0.4))
			p.lh = reach(s > 0 and -1.35 or -1.2, 0.3, 0.7)
			blade.aura = 1
			breeze(c, dt, 0.08, -s * 0.12)
			for i = 1, n do
				local h = i < n and 1 or seg(b, 0, 0.5)
				strands[i * 2].head, strands[i * 2 + 1].head = smooth(h), i < n and 1 or smooth(seg(b, 0.18, 0.7))
			end
			web(1 + 0.35 * (1 - b))
			if beatNow ~= n then
				beatNow = n
				FX.Sound("slash", 1.05 + n * 0.13, 1.25); FX.Sound("swing", 1.2 + n * 0.1, 0.8); FX.Shake(0.9)
				copy(ghosts[n].pose, p); ghosts[n].at = t
			end
			if b > 0.45 and c.once("snap" .. n) then
				spark(strands[n * 2].at(0.96), 3, n % 2 == 0 and CREAM or WHITE); shards(strands[n * 2].at(0.5), 7, 24)
			end
			for _, g in ghosts do
				if g.at then g.Show(clamp((t - g.at) / 0.3, 0.01, 1)) end
			end
			cam(eye3 - V(0, 0, 2 * k), look3, 62, lerp(4, -3, k) + s * 1.5)
		end)
		for _, g in ghosts do g.Show(1) end

		-- 4. down through the ball, and everything she has drawn answers
		local ball = sphere(c)
		local B = G + V(0, 3, -9)
		local base = V(B.X - 0.6, FLOOR, B.Z + 7.4)
		local top = base + V(0, 4.6, 2)
		local ink = inked(c, "FinalCut")
		local final = ribbon(ink, 24)
		local function cut(u: number): Vector3
			local a = rad(lerp(128, -22, u))
			return base + mid + V(0.9, sin(a) * 7.6 - 0.4, -cos(a) * 7.6)
		end
		local UP, UPDIR = V(0.55, 1.3, 0.1), V(0.02, 0.85, 1)
		local DOWN, DOWNDIR = V(0.42, -0.15, -1.6), V(0.02, -0.36, -1)
		local eye4, look4 = B + V(18, 1.4, 6.5), B + V(0, 5.2, 3.2)
		FX.Mood(hex("F2C96A"), -0.2, 0.12, -0.1)
		run(c, hit, function(k, dt, t)
			local hang, fall = out(seg(k, 0, 0.45)), inn(seg(k, 0.5, 0.96), 2)
			face(p, "Open", "Open")
			local lean = rad(lerp(16 * hang, -13, fall))
			p.cf = body(top:Lerp(base, fall) + V(0, 1.2 * hang * (1 - fall), 0), 0, S, -0.3 * S * fall, lean)
			plant(p, 0.5, lerp(0.2, 0.75, fall), lerp(0.45, 0.3, fall), lean)
			p.squash = V(1 - 0.06 * fall, 1 + 0.12 * sin(fall * pi), 1)
			local chop = smooth(seg(fall, 0.25, 1))
			p.rh = grip(UP:Lerp(DOWN, chop) + V(0, 0.35, -0.7) * sin(chop * pi), UPDIR:Lerp(DOWNDIR, chop) + V(0, 0.7, -0.6) * sin(chop * pi), V(0, 0.7, -0.7))
			p.lh = reach(-1.25, 0.6, -0.5):Lerp(reach(-1.4, 0.2, 0.8), fall)
			breeze(c, dt, -0.13 * fall, 0)
			blade.aura = 1 + 0.35 * hang
			ball(B + V(0, 0.08 * sin(t * 9), 0), 3.2, 0, t)
			web(1, 1)
			final(cut, 0, smooth(seg(chop, 0.1, 1)), 2.3, 1.25)
			if c.once("leap") then FX.Sound("jump", 1, 1); FX.Sound("charge", 1.7, 0.8) end
			if hang > 0.8 and c.once("glint") then spark(blade.tip, 3.4, WHITE); FX.Sound("tick", 1.3, 1.3) end
			if fall > 0 and c.once("fall") then FX.Sound("swing", 0.7, 1.5); FX.SpeedLines(hit - t + 0.1, PALE) end
			cam(eye4 - V(1.4, 0, 0) * k, look4:Lerp(B + V(0, 1.7, 2.6), smooth(k)), lerp(60, 50, smooth(k)), lerp(-6, -2, k))
		end)
		CameraRig.Hit(1.8); FX.ImpactFrame(CREAM); FX.Shake(3)
		FX.Sound("cleave", 0.8, 1.7); FX.Sound("boom", 0.7, 1.5); FX.Sound("chime", 0.8, 1.2)
		spark(B, 6.5, WHITE); shards(B, 24, 46)
		hoop(CFrame.lookAt(B, B + V(1, 0, 0.3)) * A(-pi / 2, 0, 0), 1.4, 7.5, CREAM, 0.4)
		hoop(V(B.X, FLOOR + 0.3, B.Z), 2, 20, GOLD, 0.5); hoop(V(B.X, FLOOR + 0.5, B.Z), 1, 13, CREAM, 0.4)
		FX.Puffs(V(B.X, FLOOR + 0.4, B.Z), 9, 10, 1.4, DUST, 0.55, 1.6)

		-- 5. the ribbons let go one after another, and the ball takes the light with it
		local stops: { Vector3 } = { B, V(G.X - 15, FLOOR + 3, -13), V(G.X + 11, FLOOR + 3, -25), home + V(0, OrbHero.STAND * small, 0) }
		local function flight(u: number): Vector3
			local x = clamp(u, 0, 1) * 3
			local i = math.min(3, 1 + floor(x))
			return stops[i]:Lerp(stops[i + 1], x - i + 1)
		end
		local comet = ribbon(ink, 21)
		local GO, BACK = 0.14, 0.98
		local corner = 0
		watch(c, function(_, t)
			local T = t - hit
			local k = seg(T, GO, BACK)
			local fade = smooth(seg(T, BACK - 0.03, last - hit - 0.05))
			ball(T < BACK and flight(k) or nil, lerp(3.6, 4, seg(T, 0, 0.3)), out(T / 0.12), t)
			comet(flight, lerp(math.max(0, k - 0.42), 1, fade), k, 1.9 * (1 - 0.6 * fade), 1.6)
			if T > GO and c.once("off") then FX.Sound("lunge", 1.1, 1.2); clear(false) end
			while corner < 3 and k * 3 >= corner + 1 do
				corner += 1
				spark(stops[corner + 1], corner == 3 and 4 or 6, corner % 2 == 0 and CREAM or WHITE); shards(stops[corner + 1], 9, 30)
				hoop(stops[corner + 1], 1, 7, CREAM, 0.32); FX.Sound("chime", 1 + corner * 0.15, 0.8)
			end
			-- taut, then a snap: each strand flies up the street and cuts itself short
			for i, q in strands do
				local s = seg(T, 0.13 + i * 0.045, 0.3 + i * 0.045)
				q.push, q.tail = -11 * inn(s, 2), smooth(seg(s, 0.35, 1))
				if s > 0.4 and c.once("cut" .. i) then
					local at = q.at(0.55) + V(0, 0, q.push)
					shards(at, 6, 28); FX.Shake(0.6)
					if i % 2 == 1 then spark(at, 4.2, i % 4 == 1 and WHITE or CREAM); FX.Sound("slash", 1.3 + i * 0.06, 0.8) end
				end
			end
			web(T < 0.13 and 1.75 or 1.2, 1 - smooth(seg(T, 0.13, 0.42)))
			final(cut, smooth(seg(T, 0.1, 0.34)), 1, 2.4, 1.1)
			-- she holds the cut, then one light hop home
			local hop = smooth(seg(T, 0.36, 0.86))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.5 and "Smirk" or "Open")
			local lean = rad(-13 * (1 - hop))
			p.cf = body(base:Lerp(home, hop), 0, p.scale, -0.3 * S * (1 - hop) + 5 * sin(hop * pi), lean)
			plant(p, 0.46, 0.75 * (1 - hop), 0.3 * (1 - hop), lean)
			p.squash = Vector3.one
			p.rh, p.lh = grip(DOWN, DOWNDIR, V(0, 0.7, -0.7)):Lerp(LOW, hop), reach(-1.4, 0.2, 0.8):Lerp(REST_L, hop)
			blade.aura = 1.2 * (1 - hop)
			settle(seg(T, 0.14, 0.9), eye4 - V(1.4, 0, 0), B + V(0, 1.7, 2.6), 50, -2)
		end)
		ball()
	end

	return scenes
end
