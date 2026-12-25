--!strict
-- Orb Seekers. The Orange Gi Martial Artist: CrimsonPowerSurge, BlinkStep and GatheredWishesOrb.
-- His power is painted in flat tones with an ink rim: crimson tongues of flame, thin cyan warp rings, and one enormous
-- faceted ball of everybody's light. SmoothPlastic only, nothing glows by material.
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
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local SURGE, CORAL, DEEP, EMBER = hex("E0312B"), hex("FF6B57"), hex("7A1014"), hex("FFC9A6")
local ICE, SKY, AZURE = hex("FFF3B8"), hex("F5D66B"), hex("E0AC34")
local RED_INK, BLUE_INK = hex("2A0608"), hex("2C2008")
local SKIN, GI, DUST, ROAD = hex("F2C39A"), hex("24345C"), hex("DCE4EA"), hex("4A4650")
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
	-- box, ball (stretches), tube (along X); spike and flame are kit meshes standing up along +Y
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if shape == "spike" or shape == "flame" then
			q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "FX_Flame"):Clone()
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
	-- a flat ring that runs from r0 to r1; crisp = the thin even one instead of the ragged shock
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, crisp: boolean?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		local mesh = crisp and "FX_Ring" or "FX_Shock"
		if ink and r1 < 10 and r0 < r1 then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, ink, t * 1.1, mesh)) end
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	local function toLens(at: Vector3): CFrame -- lies flat against the picture, normal along Y
		return CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3, ink: Color3)
		for i, l in { { 1.25, ink }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end

	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); lead < 1 moves the belly to the tail
	local LIGHT: { any } = { { AZURE, 1 }, { ICE, 0.72 }, { WHITE, 0.34 } }
	local THREAD: { any } = { { SKY, 1 }, { WHITE, 0.5 } }
	local function ribbon(m: Instance, n: number, set: { any }): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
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

	------------------------------------------------------------------ the hero
	-- bent elbows and open palms, which the ball heroes do not have on their own.
	-- elbow = how far each elbow sticks out of the straight line (body radii, mirrored on the left);
	-- palmR / palmL = open hand, fingers along -Z and palm up along +Y; two = a second finger beside the pointing one
	local function gear(c: any): any
		local rig = c.rig
		local self = { bendR = Vector3.zero, bendL = Vector3.zero, palmR = false, palmL = false, two = false }
		local arms: { [string]: any } = {}
		for _, s in { "R", "L" } do
			local e: any = { top = solid(rig.model, "tube", GI), low = solid(rig.model, "tube", SKIN), joint = solid(rig.model, "ball", GI), palm = {} }
			local side = s == "R" and 1 or -1
			local function add(size: Vector3, at: CFrame)
				table.insert(e.palm, { p = solid(rig.model, "ball", SKIN), size = size, at = at })
			end
			add(V(0.52, 0.24, 0.52), CFrame.new(0, 0, 0))
			for i = -1, 2 do -- four fingers, spread and curling up a little
				add(V(0.15, 0.15, 0.4), CFrame.new((i - 0.5) * 0.145, 0.05, -0.3 - 0.04 * (1 - abs(i - 0.5))) * A(0.35, (0.5 - i) * 0.2, 0))
			end
			add(V(0.17, 0.17, 0.38), CFrame.new(-side * 0.28, 0.06, -0.06) * A(0.35, side * 0.9, 0))
			arms[s] = e
			for _, q in { e.top, e.low, e.joint } do keep(c, q) end
			for _, q in e.palm do keep(c, q.p) end
		end
		local second = keep(c, solid(rig.model, "ball", SKIN))
		for _, a in c.crew do -- the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			local len = math.max(0.02, (b - a).Magnitude)
			q.Size, q.CFrame = V(len, w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or c.pose
			local z = p.scale
			for s, e in arms do
				local sx = s == "R" and 1 or -1
				local h: CFrame = r:HandWorld(s == "L")
				local bend: Vector3 = s == "R" and self.bendR or self.bendL
				local bent = bend.Magnitude > 0.05
				r:_show("Arm" .. s, not bent)
				if bent then
					local a = p.cf * (V(sx * 0.9, -0.12, -0.05) * p.squash * z)
					local w = p.armWidth * 2 * z
					local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(V(bend.X * sx, bend.Y, bend.Z)) * z
					tube(e.top, a, mid, w * 1.12); tube(e.low, mid, h.Position, w * 0.95)
					e.joint.Size, e.joint.CFrame = Vector3.one * w * 1.16, CFrame.new(mid)
				else
					e.top.CFrame, e.low.CFrame, e.joint.CFrame = AWAY, AWAY, AWAY
				end
				local open = s == "R" and self.palmR or s == "L" and self.palmL
				if open then r:_show("Hand" .. s, false); r:_show("Point" .. s, false) end
				local lz = z * p.limb
				for _, q in e.palm do
					q.p.Size, q.p.CFrame = q.size * lz, open and h * CFrame.new(q.at.Position * lz) * q.at.Rotation or AWAY
				end
			end
			local h: CFrame = r:HandWorld()
			second.Size = V(0.15, 0.15, 0.5) * z
			second.CFrame = self.two and p.cf.Y > FLOOR - 20 and h * CFrame.new(V(-0.02, 0.0, -0.33) * z) or AWAY
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig:_show("ArmR", true); rig:_show("ArmL", true)
		end })
		return self
	end
	-- the hair is caught by the draught; x lifts it, z swings it sideways (radians)
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	-- the fighting stance: left fist up in front of the chest, right one cocked at the hip
	local GUARD_R, GUARD_L = reach(1.12, -0.45, -0.3), reach(-0.72, -0.12, -1.28, 25)
	local GUARD_BR, GUARD_BL = V(0.25, -0.12, 0.45), V(0.42, -0.3, 0.1)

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
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- what is parked on the stage steps out of the picture for the close shots
	local function clearing(c: any, far: number): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Z > far and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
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
	-- splits that run out through the asphalt; k = how far they have got
	local function cracks(c: any, count: number, glow: Color3): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "StreetCracks")
		local arms: { any } = {}
		for i = 1, count do
			local a = i / count * pi * 2 + rng:NextNumber(-0.18, 0.18)
			local pts, x, turn = { V(cos(a), 0, sin(a)) * 0.12 }, 0.12, a
			for s = 1, 4 do
				turn = a + rng:NextNumber(-0.5, 0.5)
				x += 0.22
				pts[s + 1] = pts[s] + V(cos(turn), 0, sin(turn)) * 0.22
			end
			local segs = {}
			for s = 1, 4 do segs[s] = { solid(m, "box", hex("17101C")), solid(m, "box", glow) } end
			arms[i] = { pts = pts, segs = segs, len = rng:NextNumber(0.75, 1.1) }
		end
		return function(at: Vector3?, r: number?, k: number?, w: number?)
			for _, q in arms do
				for s, pair in q.segs do
					local e = at and k and clamp(k * 4 - (s - 1), 0, 1) or 0
					for j, b in pair do
						if e < 0.05 or not at or not r or not w or w < 0.03 then b.CFrame = AWAY continue end
						local p0 = at + q.pts[s] * r * q.len
						local p1 = p0:Lerp(at + q.pts[s + 1] * r * q.len, e)
						local wide = w * (1.15 - s * 0.24) * (j == 1 and 1 or 0.42)
						b.Size = V(wide, 0.06, (p1 - p0).Magnitude + wide * 0.5)
						b.CFrame = CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 0, 0.0001)) + V(0, 0.08 + j * 0.04, 0)
					end
				end
			end
		end
	end

	------------------------------------------------------------------ the crimson aura
	-- three sculpted cones of flame behind him and a ring of tongues licking up round him.
	-- the tongues between him and the lens stay low, so the face is never covered
	local function aura(c: any, count: number): (Vector3?, number?, number?, number?, number?) -> ()
		-- one group per tone: flat paint over the shading, so the fire reads as cut paper and not as rock
		local m, hot = inked(c, "SurgeAura", RED_INK, hex("FF2E22"), 0.45), inked(c, "SurgeHeart", nil, hex("FF8A6B"), 0.3)
		local back = inked(c, "SurgeCone", RED_INK, hex("A8161A"), 0.45)
		local cones: { any } = {}
		for i, l in { { DEEP, 1.75, 1 }, { SURGE, 1.4, 0.84 }, { CORAL, 1, 0.62 } } do
			local q = solid(back, "flame", l[1] :: Color3)
			cones[i] = { p = q, base = q.Size, w = l[2], h = l[3] }
		end
		local tongues: { any } = {}
		for i = 1, count do
			local q = { a = i / count * pi * 2, h = 0.62 + 0.38 * ((i * 0.618) % 1), set = {} }
			-- a tall blade in three tones, and a short one splitting off its side
			for j, l in { { DEEP, 1.3, 1.07, 0 }, { SURGE, 1, 1, 0 }, { CORAL, 0.52, 0.72, 0 }, { SURGE, 0.72, 0.5, 1 }, { EMBER, 0.24, 0.42, 0 } } do
				q.set[j] = { p = solid((j == 3 or j == 5) and hot or m, "spike", l[1] :: Color3), w = l[2], h = l[3], split = l[4], lift = j }
			end
			tongues[i] = q
		end
		return function(at: Vector3?, r: number?, high: number?, power: number?, t: number?)
			if not at or not r or not high or not power or not t or power < 0.03 then
				for _, q in cones do q.p.CFrame = AWAY end
				for _, q in tongues do
					for _, e in q.set do e.p.CFrame = AWAY end
				end
				return
			end
			local see = lensFrom(at + V(0, high * 0.3, 0)) * V(1, 0, 1)
			see = see.Magnitude > 0.05 and see.Unit or V(0, 0, 1)
			for i, q in cones do
				local w = r * q.w * (0.4 + 0.6 * power) * (1 + 0.05 * sin(t * 23 + i * 2))
				local h = high * q.h * power * (1 + 0.09 * sin(t * 19 + i * 1.7))
				q.p.Size = V(q.base.X * w, h, q.base.Z * w)
				q.p.CFrame = CFrame.new(at - see * r * (2.5 - i * 0.42) + V(0, h * 0.48, 0)) * A(0, t * (i % 2 == 0 and 7 or -5) + i, 0)
			end
			for i, q in tongues do
				local a = q.a + t * 0.8
				local dir = V(cos(a), 0, sin(a))
				local low = lerp(1, 0.1, smooth(seg(dir:Dot(see), -0.1, 0.45)))
				local tall = high * q.h * low * power * (1 + 0.15 * sin(t * 21 + i * 2.4))
				local wide = r * (0.34 + 0.36 * low) * math.min(1, power * 1.5)
				local foot = CFrame.lookAt(at + dir * r * 1.05, at + dir * r * 2.05) -- -Z points away from him
				local bow = -0.2 + 0.12 * sin(t * 12 + i * 1.9) -- leans out, licks back in
				local sway = 0.13 * sin(t * 14 + i * 2.7)
				for _, e in q.set do
					local h = math.max(0.05, tall * e.h * (e.split == 1 and 1 + 0.25 * sin(t * 27 + i) or 1))
					local turn = foot * A(bow * (0.4 + 0.6 * low), 0, sway + (e.split == 1 and (i % 2 == 0 and 0.5 or -0.5) or 0))
					e.p.Size = V(wide * e.w, h, wide * e.w * 0.7)
					e.p.CFrame = turn * CFrame.new(0, h * 0.47 - 0.2, 0) + see * e.lift * 0.17 * r
				end
			end
		end
	end

	------------------------------------------------------------------ Q: everything he has, and then some
	function scenes.CrimsonPowerSurge(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, -6, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local flames = aura(c, 13)
		local split = cracks(c, 9, SURGE)
		local stones: { any } = {}
		local heap = inked(c, "LiftedPebbles", RED_INK)
		for i = 1, 16 do
			local a, d, s = i * 2.4, rng:NextNumber(2.9, 6), rng:NextNumber(0.28, 0.7)
			local x, z = cos(a) * d, sin(a) * d
			if abs(x) < 4 then z = -abs(z) end -- never between his face and the lens
			stones[i] = { p = solid(heap, "box", i % 3 == 0 and hex("6A6472") or ROAD), at = V(x, 0, z), s = s, h = rng:NextNumber(1.2, 3.6), spin = rng:NextNumber(2, 5) }
		end
		local yaw0 = pi - 0.3
		local SIDE_R, SIDE_L = reach(1.2, -0.72, -0.12), reach(-1.2, -0.72, -0.12)
		-- fists up beside the shoulders, elbows out at a right angle
		local WIDE_R, WIDE_L = reach(1.86, 0.4, -0.42, 78), reach(-1.86, 0.4, -0.42, 78)
		local BEND = V(0.34, -0.52, 0.12)
		local eye1, look1 = pos + mid + V(2.8, -1.7, 11.8), pos + mid + V(0, 0.7, 0)
		FX.Mood(hex("E0705A"), -0.1, 0.4, -0.12)
		run(c, 0.6, function(k, dt, t)
			local e = out(seg(k, 0, 0.4))
			face(p, "Shut", "Grin") -- teeth clenched
			local lean = rad(-17 * e)
			local shake = 0.035 * (0.3 + k)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * shake * S, yaw0, S, -0.3 * S * e, lean)
			plant(p, 0.42 + 0.28 * e, 0, 0.3 * e, lean)
			p.squash = V(1 + 0.05 * e, 1 - 0.07 * e, 1 + 0.05 * e)
			local j = V(sin(t * 67), cos(t * 71), 0) * 0.03 * k
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(SIDE_R, e) + j, reach(-1.28, -0.3, -0.25):Lerp(SIDE_L, e) - j
			g.bendR, g.bendL = V(0.3, 0.05, 0.12) * e, V(0.3, 0.05, 0.12) * e
			flames(pos, 1.35 * S, 2.6 + 1.6 * k, 0.55 * smooth(seg(k, 0.15, 0.8)), t)
			breeze(c, dt, 0.05, 0.04 * sin(t * 30))
			if c.once("in") then FX.Sound("charge", 0.8, 1.2); FX.Sound("rock", 1.2, 0.7) end
			if every(t, dt, 8) then hoop(pos + V(0, 0.25, 0), 8.5, 2.4, floor(t * 8) % 2 == 0 and SURGE or CORAL, 0.26); FX.Shake(0.25 + 0.4 * k) end
			for i, q in stones do
				local up = smooth(seg(k, 0.2 + (i % 5) * 0.05, 1))
				q.p.Size = V(1, 0.75, 1.2) * q.s * math.min(1, up * 5 + 0.01)
				q.p.CFrame = up > 0 and CFrame.new(pos + q.at + V(0, 0.1 + q.h * up + 0.12 * sin(t * 9 + i), 0)) * A(t * q.spin, i, t * q.spin * 0.7) or AWAY
			end
			cam(eye1 - V(0, 0, 1.6) * k, look1, 47, -4)
		end)
		-- the head snaps up and it all goes off
		FX.Sound("blast", 0.9, 1.3); FX.Sound("fireBlast", 1.1, 1.1); FX.Shake(1.5); FX.SpeedLines(0.35, CORAL)
		hoop(pos + V(0, 0.3, 0), 2, 13, SURGE, 0.4, RED_INK); for x = -1, 1, 2 do FX.Puffs(pos + V(x * 5.5, 0.4, -1), 4, 5, 1.1, hex("C9B4B0"), 0.5, 1.2) end
		local eye2, look2 = pos + V(5.4, 1.7, 16.5), pos + V(0, 6.4, 0)
		run(c, hit, function(k, dt, t)
			local e = out(seg(k, 0, 0.24), 4)
			local grow = smooth(seg(k, 0.45, 1))
			face(p, "Open", "Open")
			local lean = rad(lerp(-17, 15, e))
			local shake = 0.03 * (1 + grow)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * shake * S, yaw0, S, lerp(-0.3, -0.14, e) * S, lean)
			plant(p, 0.7, 0, lerp(0.3, 0.14, e), lean)
			p.squash = V(1 + 0.03 * grow, 1 + 0.05 * e, 1)
			local j = V(sin(t * 67), cos(t * 71), 0) * 0.025
			p.rh, p.lh = SIDE_R:Lerp(WIDE_R, e) + j, SIDE_L:Lerp(WIDE_L, e) - j
			g.bendR, g.bendL = V(0.3, 0.05, 0.12):Lerp(BEND, e), V(0.3, 0.05, 0.12):Lerp(BEND, e)
			flames(pos, (1.45 + 0.3 * e + 0.25 * grow) * S, lerp(4.2, 14, e) + 8 * grow, 0.55 + 0.45 * e, t)
			split(pos, 9, 0.45 * e + 0.25 * grow, 0.55)
			breeze(c, dt, 0.13, 0.06 * sin(t * 25))
			if every(t, dt, 7) then hoop(pos + V(0, 0.3, 0), 2.5, 15, floor(t * 7) % 2 == 0 and SURGE or CORAL, 0.36); FX.Shake(0.9 + grow) end
			if every(t, dt, 16) then FX.Burst(pos + V(rng:NextNumber(-3, 3), rng:NextNumber(1, 6), rng:NextNumber(-3, 1)), "spark", 4, EMBER, SURGE, 16, 0.9, 0.5, V(0, 26, 0)) end
			for i, q in stones do -- hang in the draught, going up
				q.p.CFrame = CFrame.new(pos + q.at * (1 + 0.35 * e) + V(0, q.h * (1 + 1.3 * k) + 0.12 * sin(t * 9 + i), 0)) * A(t * q.spin * 2, i, t * q.spin)
			end
			local s = smooth(seg(k, 0, 0.5))
			cam((eye1 - V(0, 0, 1.6)):Lerp(eye2, s), look1:Lerp(look2, s), lerp(47, 60, s), lerp(-4, 3, s))
		end)
		CameraRig.Hit(1.5); FX.ImpactFrame(CORAL); FX.Shake(2.6)
		FX.Sound("blastBig", 1, 1.4); FX.Sound("sub", 0.8, 1.2)
		for i = 0, 2 do hoop(pos + V(0, 0.3 + i * 0.12, 0), 2, 24 - i * 6, i == 0 and DEEP or i == 1 and SURGE or CORAL, 0.5 - i * 0.06) end
		spark(pos + mid + V(0, 0.4, -1), 7, EMBER, RED_INK)
		FX.Burst(pos + V(0, 3, 0), "spark", 24, EMBER, SURGE, 24, 1.1, 0.5, V(0, 14, 0))
		FX.Rubble(pos + V(0, 0.1, 0), 9, 11, ROAD); for x = -1, 1, 2 do FX.Puffs(pos + V(x * 8, 0.4, -1), 5, 7, 1.3, hex("C9B4B0"), 0.55, 1.4) end
		watch(c, function(k, t)
			local calm, turn = smooth(seg(k, 0.1, 0.75)), smooth(seg(k, 0.3, 0.95))
			face(p, "Open", calm > 0.4 and "Smirk" or "Open")
			local lean = rad(lerp(15, -5, calm))
			p.cf = body(pos:Lerp(home, turn), lerp(yaw0, 0.5, turn), S, lerp(-0.14, -0.12, calm) * S, lean)
			plant(p, lerp(0.7, 0.42, calm), 0.38 * calm, lerp(0.14, 0.12, calm), lean)
			p.squash = Vector3.one
			p.rh, p.lh = WIDE_R:Lerp(GUARD_R, calm), WIDE_L:Lerp(GUARD_L, calm)
			g.bendR, g.bendL = BEND:Lerp(GUARD_BR, calm), BEND:Lerp(GUARD_BL, calm)
			-- the blaze drops to wisps round his knees and goes out
			local left = 1 - smooth(seg(k, 0.05, 0.6))
			flames(p.cf.Position - V(0, p.cf.Y - pos.Y, 0), lerp(1.3, 2, left) * S, lerp(3.4, 22, left), k < 0.94 and lerp(0.55, 1, left) * (1 - smooth(seg(k, 0.6, 0.94))) or 0, t)
			split(pos, 9, 1, 0.6 * (1 - smooth(seg(k, 0.5, 0.95))))
			for i, q in stones do
				local s = seg(k, 0, 0.5)
				q.p.CFrame = s < 1 and CFrame.new(pos + q.at * (1.35 + 2.4 * out(s, 2)) + V(0, math.max(0, q.h * 2.3 + 5 * s - 13 * s * s), 0)) * A(t * 14, i, t * 9) or AWAY
			end
			settle(seg(k, 0.26, 1), eye2, look2, 60, 3)
		end)
		flames()
	end

	------------------------------------------------------------------ E: here, and then not here
	-- what the eye keeps when he goes: his outline sliced into level strokes that shoot apart
	local function slices(c: any, n: number): (Vector3?, number?, number?) -> ()
		local m = inked(c, "BlinkSlices", BLUE_INK)
		local rows = {}
		for i = 1, n do rows[i] = ribbon(m, 5, THREAD) end
		return function(at: Vector3?, r: number?, k: number?)
			for i, draw in rows do
				if not at or not r or not k or k >= 1 then draw() continue end
				local h = (i - 0.5) / n * 2 - 1
				local half = r * math.sqrt(1 - h * h) * lerp(1.15, 3.4, out(k, 2))
				local drift = (i % 2 == 0 and 1 or -1) * r * 1.5 * k
				local see = lensFrom(at)
				local side = V(0, 1, 0):Cross(see)
				side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
				local o = at + V(0, h * r * 1.25, 0) + side * drift
				draw(function(u: number): Vector3 return o + side * lerp(-half, half, u) end, 0, 1, r * 0.34 * (1 - k * k))
			end
		end
	end
	function scenes.BlinkStep(c)
		local p, S, pos = begin(c)
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local cut, back = slices(c, 7), slices(c, 7)
		local P = V(BOSS.X, 0, BOSS.Z + 13.5)
		P = V(P.X, ground(P.X, P.Z), P.Z)
		local air = P + V(0, 1.6, 0)
		local yaw0 = pi - 0.42
		local TEMPLE = CFrame.lookAt(V(0.92, 0.7, -1.16), V(0.2, 0.56, -1.0))
		local TOUCH = V(0.42, -0.42, -0.12)
		local eye1, look1 = pos + mid + V(-1.2, 0.2, 10.4), pos + mid + V(0.1, 0.55, 0)
		FX.Mood(hex("A9D8F0"), -0.08, 0.4, -0.15)
		run(c, 0.7, function(k, dt, t)
			local e = smooth(seg(k, 0, 0.42))
			face(p, k < 0.3 and "Open" or "Shut", "Smirk")
			local lean = rad(-9 * e)
			p.cf = body(pos, yaw0, S, 0, lean)
			plant(p, 0.42, 0.12 * e, 0, lean)
			p.point, g.two = e > 0.3, e > 0.3
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(TEMPLE, e), reach(-1.28, -0.3, -0.25):Lerp(reach(-1.16, -0.62, -0.05), e)
			g.bendR, g.bendL = TOUCH * e, V(0.16, 0, 0.14) * e
			breeze(c, dt, 0.03 * e, 0.03 * sin(t * 6))
			local temple: Vector3 = p.cf * (V(0.3, 0.6, -1.1) * S)
			if k > 0.36 and every(t, dt, 7) then
				hoop(toLens(temple), 0.35, 3.6 + k, floor(t * 7) % 2 == 0 and WHITE or ICE, 0.34, nil, true)
				FX.Sound("tick", 1.2 + k, 0.7)
			end
			if k > 0.3 and every(t, dt, 6) then hoop(pos + V(0, 0.25, 0), 6.5, 2, ICE, 0.32, nil, true) end
			if k > 0.42 and c.once("touch") then spark(temple, 1.6, WHITE, BLUE_INK); FX.Sound("chime", 1.5, 0.8) end
			cam(eye1 - V(0, 0, 1.8) * smooth(k), look1, lerp(48, 44, k), lerp(-3, 0, k))
		end)
		-- gone
		FX.Sound("pop", 1.1, 1.6); FX.Sound("zap", 1.9, 0.9); FX.Shake(0.8)
		local centre = pos + mid
		for i = -1, 1 do -- level rings, stacked through where he stood
			hoop(centre + V(0, i * 1.9, 0), 1.2, 7.5 - abs(i) * 2, i == 0 and WHITE or ICE, 0.32, BLUE_INK, true)
		end
		spark(centre, 3.6, WHITE, BLUE_INK)
		FX.Burst(centre, "spark", 12, WHITE, ICE, 30, 0.9, 0.3)
		run(c, 0.86, function(k)
			local e = out(seg(k, 0, 0.4), 2)
			p.squash = V(1 - 0.9 * e, 1 + 0.5 * e, 1 - 0.9 * e)
			p.cf = e < 0.98 and body(pos, yaw0, S, 0, rad(-9)) or AWAY
			if e >= 0.98 then p.point, g.two, g.bendR, g.bendL = false, false, Vector3.zero, Vector3.zero end
			cut(centre, S, k)
			cam(eye1 + V(0, 0.4, -1.8 + 2.4 * k), look1, 48, 0)
		end)
		cut()
		-- the lens whips up the street after him
		local eye2, look2 = P + V(17.5, 4.6, 4.5), P + V(0, 4.6, -4.5)
		FX.SpeedLines(0.3, ICE); FX.Sound("wind", 1.8, 1, 0.4)
		run(c, 0.98, function(k)
			p.cf = AWAY
			local e = smooth(k)
			if k > 0.35 and c.once("near") then
				for i = -1, 1 do hoop(air + mid + V(0, i * 1.9, 0), 7 - abs(i) * 2, 1, i == 0 and WHITE or ICE, 0.2, nil, true) end
			end
			back(air + mid, S, k > 0.4 and 1.4 - k or nil)
			cam((eye1 + V(0, 1, 0)):Lerp(eye2, e), look1:Lerp(look2, e), lerp(48, 60, e), 7 * sin(k * pi))
		end)
		back()
		-- there
		FX.Sound("pop", 1.4, 1.4); FX.Shake(1)
		hoop(air + mid, 1, 6.5, ICE, 0.3, BLUE_INK, true)
		local PULL, PUSH = reach(1.2, -0.05, 0.75), reach(0.42, 0.08, -1.95) * A(rad(80), 0, 0)
		run(c, hit, function(k, dt)
			local pop, go = out(seg(k, 0, 0.3)), inn(seg(k, 0.55, 1), 2)
			face(p, "Open", go > 0 and "Open" or "Smirk")
			local lean = rad(lerp(8 * pop, -22, go))
			p.squash = V(0.12 + 0.88 * pop, 1.5 - 0.5 * pop, 0.12 + 0.88 * pop)
			p.cf = body(air - V(0, 1.6, 0) * go, -0.35 * pop * (1 - go), S, 0.5 * pop * (1 - go), lean)
			plant(p, 0.46, 0.55, 0.12, lean)
			p.rh, p.lh = PULL:Lerp(PUSH, go), reach(-0.75, 0.05, -1.35):Lerp(reach(-1.3, -0.3, 0.7), go)
			g.palmR = true
			g.bendR, g.bendL = V(0.3, -0.25, 0.3) * (1 - go), V(0.35, -0.2, 0) * (1 - go)
			breeze(c, dt, 0.1 * go, 0)
			if go > 0 and c.once("go") then FX.Sound("lunge", 1.3, 1.2) end
			cam(eye2 - V(1.5, 0.4, 1.5) * k, look2, 60 - 4 * k, -3)
		end)
		CameraRig.Hit(1.4); FX.ImpactFrame(ICE); FX.Shake(2.1); FX.SpeedLines(0.25, WHITE)
		FX.Sound("energyBlast", 1.1, 1.4); FX.Sound("sub", 1, 1)
		local palm = P + mid + V(0.6, -0.3, -4.6)
		local chest = V(BOSS.X, FLOOR + 9, BOSS.Z + 6)
		local across = CFrame.lookAt(palm, chest) * A(pi / 2, 0, 0)
		hoop(across, 0.8, 7, WHITE, 0.34, BLUE_INK, true); hoop(across * CFrame.new(0, 1.2, 0), 0.6, 4.6, ICE, 0.4, BLUE_INK, true)
		for i = 0, 2 do hoop(P + V(0, 0.3 + i * 0.12, 0), 1.5, 19 - i * 5, i == 1 and SKY or i == 0 and ICE or WHITE, 0.44 - i * 0.06) end
		spark(palm, 4.4, WHITE, BLUE_INK); FX.Puffs(P + V(0, 0.4, 0), 8, 8, 1.2, DUST, 0.5, 1.3)
		FX.Burst(palm, "spark", 16, WHITE, SKY, 34, 1.1, 0.4)
		local shot = inked(c, "BlinkShot", BLUE_INK)
		local streak = ribbon(shot, 9, LIGHT)
		local ball, heart = solid(shot, "ball", SKY), solid(shot, "ball", WHITE)
		watch(c, function(k, t)
			local T = t - hit
			local fly = seg(T, 0.02, 0.15)
			local at = palm:Lerp(chest, fly)
			local live = fly < 1
			ball.Size, ball.CFrame = Vector3.one * 3, live and CFrame.new(at) or AWAY
			heart.Size, heart.CFrame = V(2.1, 0.9, 2.1), live and toLens(at) * CFrame.new(0, -1.2, 0) or AWAY
			streak(function(u: number): Vector3 return palm:Lerp(chest, u) end, smooth(seg(T, 0.08, 0.28)), fly, 1.7)
			if not live and c.once("struck") then
				spark(chest, 6, WHITE, BLUE_INK); hoop(CFrame.new(chest) * A(pi / 2, 0, 0), 1, 9, ICE, 0.32, BLUE_INK, true)
				FX.Burst(chest, "spark", 18, WHITE, SKY, 36, 1.2, 0.4); FX.Sound("punch", 0.9, 1.2); FX.Shake(1.4)
			end
			if T > 0.16 and c.once("rest") then for i = -1, 1 do hoop(P + mid + V(0, i * 1.6, 0), 4.6 - abs(i), 0.5, i == 0 and WHITE or ICE, 0.26, nil, true) end end
			local calm = smooth(seg(k, 0.2, 0.8))
			face(p, "Open", calm > 0.3 and "Smirk" or "Open")
			local lean = rad(-22 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body(P, 0, S, 0, lean)
			plant(p, 0.46, 0.55 - 0.3 * calm, 0.12 * (1 - calm), lean)
			g.palmR = calm < 0.35
			p.rh, p.lh = PUSH:Lerp(GUARD_R, calm), reach(-1.3, -0.3, 0.7):Lerp(GUARD_L, calm)
			g.bendR, g.bendL = GUARD_BR * calm, GUARD_BL * calm
			settle(seg(k, 0.24, 1), eye2 - V(1.5, 0.4, 1.5), look2, 56, -3)
		end)
	end

	------------------------------------------------------------------ R: a little from everybody
	-- the ball of wishes: faceted sky-blue shell, pale inner glow and white heart turned to the lens, rings of light in orbit
	local function wish(c: any): (Vector3?, number?, CFrame?, number?, number?) -> ()
		local shell = inked(c, "WishShell", BLUE_INK, SKY, 0.74)
		local glow, core = inked(c, "WishGlow", nil, ICE, 0.3), inked(c, "WishCore", nil, WHITE, 0.08)
		local orbits = inked(c, "WishOrbits", BLUE_INK, ICE, 0.7)
		local skin, pale, heart = solid(shell, "ball", SKY), solid(glow, "ball", ICE), solid(core, "ball", WHITE)
		local plates: { any } = {}
		local n = 44
		for i = 1, n do -- spread evenly over the ball
			local y = 1 - 2 * (i - 0.5) / n
			local r, a = math.sqrt(1 - y * y), i * 2.39996
			local dir = V(cos(a) * r, y, sin(a) * r)
			plates[i] = { p = solid(shell, "box", i % 3 == 0 and AZURE or i % 3 == 1 and SKY or ICE), at = CFrame.lookAt(dir * 0.485, dir * 2) * A(0, 0, i) }
		end
		local rings: { any } = {}
		for i = 1, 3 do rings[i] = ribbon(orbits, 22, THREAD) end
		return function(at: Vector3?, d: number?, spin: CFrame?, t: number?, orbit: number?)
			if not at or not d or not t or d < 0.05 then
				for _, q in { skin, pale, heart } do q.CFrame = AWAY end
				for _, q in plates do q.p.CFrame = AWAY end
				for _, draw in rings do draw() end
				return
			end
			local beat = 1 + 0.02 * sin(t * 17)
			local turn = CFrame.new(at) * (spin or A(t * 0.7, t * 0.9, 0))
			skin.Size, skin.CFrame = Vector3.one * d * 0.985, CFrame.new(at)
			for _, q in plates do
				q.p.Size = V(0.205, 0.205, 0.03) * d
				q.p.CFrame = turn * CFrame.new(q.at.Position * d) * q.at.Rotation
			end
			local look = CFrame.lookAt(at, at + lensFrom(at))
			pale.Size, pale.CFrame = V(0.56 * beat, 0.56 * beat, 0.24) * d, look * CFrame.new(0, 0, -0.415 * d)
			heart.Size, heart.CFrame = V(0.35 / beat, 0.35 / beat, 0.1) * d, look * CFrame.new(0, 0, -0.51 * d)
			local o = orbit or 0
			for i, draw in rings do
				if o < 0.05 then draw() continue end
				local tilt = look * A(0, 0, i * 1.05 + 0.25 * sin(t * 1.3 + i)) * A(0.42 + 0.08 * sin(t * 2 + i), 0, 0)
				local r = d * (0.6 + i * 0.045) * lerp(1.4, 1, o)
				local a0 = t * (3.4 + i * 0.7) * (i % 2 == 0 and -1 or 1)
				draw(function(u: number): Vector3
					local a = a0 + u * 5.2
					return tilt * V(cos(a) * r, 0, sin(a) * r)
				end, 0, 1, d * 0.042 * o + 0.12, 1)
			end
		end
	end
	-- threads of light that leave the asphalt and the pavements and climb to one point
	local function tribute(c: any, G: Vector3, count: number): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "WishStreams", BLUE_INK, ICE, 0.7)
		local list: { any } = {}
		for i = 1, count do
			local side = i % 4 == 0 -- every fourth one comes from the people on the pavement
			local a = i * 2.39996
			local d = 9 + 25 * math.sqrt((i * 0.381) % 1)
			local from = side and V((i % 8 == 0 and 1 or -1) * rng:NextNumber(29, 34), FLOOR, G.Z + rng:NextNumber(-38, 14)) or V(clamp(G.X + cos(a) * d, -28, 28), FLOOR, G.Z - 9 + sin(a) * d)
			list[i] = { draw = ribbon(m, 7, THREAD), mote = solid(m, "ball", WHITE), from = from, bend = from + V(cos(a) * 3, rng:NextNumber(7, 15), sin(a) * 3), off = (i * 0.618) % 1, rate = rng:NextNumber(0.95, 1.4) }
		end
		return function(to: Vector3?, power: number?, t: number?, stop: number?)
			for i, q in list do
				local gate = power and power * count > i - 1
				local u = t and (t * q.rate + q.off) % 1.25 or 0
				if not to or not gate or not t or u > 1.2 then q.draw(); q.mote.CFrame = AWAY continue end
				local far = (q.from - to).Magnitude
				local last = clamp(1 - (stop or 0) / far, 0.2, 1) -- they end at the skin of the ball
				local function at(s: number): Vector3
					local g = s * s * (1.6 - 0.6 * s)
					return q.from:Lerp(q.bend, g):Lerp(q.bend:Lerp(to, g), g) + V(sin(s * 9 + i), 0, cos(s * 9 + i)) * 0.7 * (1 - s)
				end
				local head = math.min(u, last)
				local lens = CameraRig.Override
				if lens and (at(math.max(0, head - 0.1)) - lens.Position).Magnitude < 17 then q.draw(); q.mote.CFrame = AWAY continue end
				q.draw(at, math.max(0, u - 0.24), head, 0.62, 1.5)
				q.mote.Size, q.mote.CFrame = Vector3.one * (0.75 + 0.2 * sin(t * 20 + i)), u < last and CFrame.new(at(head)) or AWAY
			end
		end
	end
	-- the blast: a painted dome that swells, then sinks flat into the street, with a crown of shards thrown off it
	local function dome(c: any): (Vector3?, number?, number?) -> ()
		local m = inked(c, "WishDome", BLUE_INK, SKY, 0.6)
		local glow = inked(c, "WishDomeGlow", nil, WHITE, 0.15)
		local skin, heart = solid(m, "ball", SKY), solid(glow, "ball", WHITE)
		local bands = { solid(m, "tube", ICE), solid(m, "tube", WHITE) }
		local crown: { any } = {}
		for i = 1, 18 do crown[i] = { p = solid(m, "spike", i % 3 == 0 and WHITE or i % 3 == 1 and ICE or AZURE), a = i / 18 * pi * 2, up = 0.25 + (i % 3) * 0.32 } end
		return function(at: Vector3?, r: number?, k: number?)
			if not at or not r or not k or k >= 1 then
				for _, q in { skin, heart, bands[1], bands[2] } do q.CFrame = AWAY end
				for _, q in crown do q.p.CFrame = AWAY end
				return
			end
			local swell, sink = out(seg(k, 0, 0.42), 3), inn(seg(k, 0.4, 1), 2)
			local wide = r * (0.35 + 0.65 * swell) * (1 + 0.12 * sink)
			local high = wide * 0.95 * (1 - sink)
			skin.Size, skin.CFrame = V(wide * 2, math.max(0.1, high * 2), wide * 2), CFrame.new(at)
			local see = lensFrom(at + V(0, high * 0.5, 0))
			heart.Size = V(wide * 1.15, math.max(0.1, high * 1.15), wide * 1.15) * (1 - sink)
			heart.CFrame = sink < 0.9 and CFrame.new(at + V(see.X * wide, see.Y * high, see.Z * wide) * 0.5) or AWAY
			for i, q in bands do -- the wave that runs out along the ground
				local w = wide * 2 * (1.12 + 0.1 * i + 0.3 * swell)
				q.Size, q.CFrame = V(0.12, w * (1 - 0.12 * i), w * (1 - 0.12 * i)), sink < 0.95 and CFrame.new(at + V(0, 0.12 + i * 0.1, 0)) * A(0, 0, pi / 2) or AWAY
			end
			for _, q in crown do
				local dir = A(0, q.a, 0) * A(q.up, 0, 0)
				local len, w = r * 0.62 * swell * (1 - sink), r * 0.13 * (1 - sink)
				q.p.Size = V(math.max(0.05, w), math.max(0.05, len), math.max(0.05, w))
				q.p.CFrame = CFrame.new(at) * dir * CFrame.new(0, 0, -(wide * (1 - 0.4 * sink * q.up) + len * 0.3)) * A(-pi / 2, 0, 0)
			end
		end
	end
	function scenes.GatheredWishesOrb(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.2)
		pos = stand(c, 7, 17, 22)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -30)
		clear(true)
		local g = gear(c)
		local orb, streams = wish(c), tribute(c, G, 34)
		FX.Mood(hex("8FE0F7"), -0.2, 0.4, -0.08)

		-- light coming loose from the whole street
		local field = keep(c, solid(FX.Folder, "box", ICE))
		field.Transparency, field.Size, field.CFrame = 1, V(62, 0.2, 64), CFrame.new(0, FLOOR + 0.3, G.Z - 14)
		local motes = Instance.new("ParticleEmitter")
		motes.Texture, motes.Color = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(WHITE, SKY)
		motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.9), NumberSequenceKeypoint.new(1, 0) })
		motes.Lifetime, motes.Speed, motes.Rate = NumberRange.new(1, 1.9), NumberRange.new(7, 15), 25
		motes.LightEmission, motes.LightInfluence, motes.EmissionDirection, motes.Parent = 0.4, 0, Enum.NormalId.Top, field

		-- 1. one hand to the sky
		local REACH = reach(0.98, 2.2, -0.12) * A(0.15, -0.35, 0)
		local UP_R, UP_L = reach(0.98, 2.24, -0.1) * A(0.1, -0.5, 0), reach(-0.98, 2.24, -0.1) * A(0.1, 0.5, 0)
		local HOLD = V(0.42, -0.1, 0.1) -- elbows out to the sides
		local function above(d: number, sink: number?): Vector3 -- the ball sits on his palms
			return G + mid + V(0, (2.42 - (sink or 0)) * S + d * 0.47, -0.15 * S)
		end
		run(c, 1.0, function(k, dt, t)
			local e = out(seg(k, 0.12, 0.62))
			face(p, "Open", "Smirk")
			local lean = rad(13 * e)
			p.cf = body(pos, 0.3, S, 0, lean)
			plant(p, 0.5, 0.08, 0, lean)
			g.palmR = e > 0.12
			p.rh, p.lh = reach(1.2, -0.62, -0.1):Lerp(REACH, e) + V(0.45, 0, -0.3) * sin(e * pi), reach(-1.18, -0.66, -0.12)
			g.bendR, g.bendL = V(0.3, -0.2, 0.05) * sin(e * pi), V(0.28, 0.05, 0.14)
			breeze(c, dt, 0.05 + 0.03 * sin(t * 5), 0.08 + 0.05 * sin(t * 6.3))
			if c.once("hush") then FX.Sound("wind", 0.7, 0.8, 1); FX.Sound("charge", 0.7, 1) end
			local palm: Vector3 = c.rig:HandWorld().Position
			local d = 1.7 * out(seg(k, 0.68, 1))
			orb(palm + V(0, 0.5 + d * 0.6, 0), d, nil, t)
			if k > 0.66 and c.once("light") then spark(palm + V(0, 1.2, 0), 3, WHITE, BLUE_INK); FX.Sound("chime", 1, 1.1); hoop(toLens(palm + V(0, 1.2, 0)), 0.5, 5, ICE, 0.4, nil, true) end
			streams(palm + V(0, 1.2, 0), 0.3 * smooth(seg(k, 0.6, 1)), t, 0.6)
			local tilt = smooth(seg(k, 0.12, 0.8))
			cam(G + mid + V(-3.4 + 0.8 * k, -2.5, -10.6 - 1.2 * tilt), G + mid + V(0.1 - 0.5 * tilt, 0.7 + 3.1 * tilt, 0), lerp(46, 54, tilt), lerp(-5, 2, k))
		end)

		-- 2. and the whole street answers
		clear(false)
		motes.Rate = 150
		motes:Emit(50)
		FX.Mood(hex("8FE0F7"), -0.12, 0.3, 0)
		FX.Sound("void", 0.7, 1.3, 0.9)
		local eye2 = V(G.X * 0.4 + 15, FLOOR + 3.4, math.min(49, G.Z + 28))
		local d2 = 1.7
		cam(eye2, V(G.X * 0.8, FLOOR + 8, G.Z - 6), 66, 5) -- cut first: the ball turns its heart to the lens
		run(c, 2.2, function(k, dt, t)
			local e = smooth(seg(k, 0, 0.35))
			face(p, "Open", "Smirk")
			local lean = rad(13 - 5 * e)
			p.cf = body(pos, 0.3 * (1 - e), S, 0, lean)
			plant(p, 0.5, 0.08, 0, lean)
			g.palmR, g.palmL = true, e > 0.2
			p.rh, p.lh = REACH:Lerp(UP_R, e), reach(-1.18, -0.66, -0.12):Lerp(UP_L, e) + V(-0.45, 0, -0.3) * sin(e * pi)
			g.bendR, g.bendL = HOLD * 0.6 * e, V(0.28, 0.05, 0.14):Lerp(HOLD * 0.6, e)
			breeze(c, dt, 0.07, 0.08 * sin(t * 7))
			d2 = lerp(1.7, 11, smooth(k) * 0.6 + 0.4 * k)
			local at = above(d2) + V(0.98 * S * (1 - e), 0, 0)
			orb(at, d2, nil, t, smooth(seg(k, 0.4, 0.9)))
			streams(at, 0.3 + 0.9 * k, t, d2 * 0.46)
			if every(t, dt, 6) then
				hoop(at, d2 * 1.3, d2 * 0.5, floor(t * 6) % 2 == 0 and WHITE or ICE, 0.3, nil, true)
				FX.Sound("chime", 0.8 + k * 0.7, 0.45); FX.Shake(0.2 + 0.4 * k)
			end
			cam(eye2 + V(-5 * k, 1.2 * k, -1), V(G.X * 0.8, FLOOR + lerp(8, 12.5, smooth(k)), G.Z - 6), 66, lerp(5, 1, k))
		end)

		-- 3. as wide as the road, and all of it on two hands
		clear = clearing(c, -30)
		clear(true)
		FX.Sound("sub", 0.6, 1.4); FX.Sound("charge", 0.6, 1.3)
		local split = cracks(c, 10, AZURE)
		local eye3, look3 = G + V(-7.5, 1.3, -21.5), G + V(0, 11.6, 0)
		cam(eye3, look3, 68, -5)
		orb(above(11), 11, nil, 0, 1) -- its heart turns with the cut, not a frame after it
		run(c, 3.2, function(k, dt, t)
			local load = out(seg(k, 0, 0.7), 2)
			face(p, k > 0.3 and k < 0.55 and "Shut" or "Open", k > 0.55 and "Open" or "Grin")
			local lean = rad(8 - 3 * load)
			local j = V(sin(t * 59), 0, cos(t * 47)) * 0.05 * load
			local sink = 0.36 * load
			p.cf = body(pos + j, 0.16, S, -sink * S, lean)
			plant(p, 0.5 + 0.26 * load, 0.1, sink, lean)
			p.squash = V(1 + 0.05 * load, 1 - 0.07 * load, 1 + 0.05 * load)
			g.palmR, g.palmL = true, true
			p.rh, p.lh = UP_R, UP_L
			g.bendR, g.bendL = HOLD * (0.6 + 0.6 * load), HOLD * (0.6 + 0.6 * load)
			breeze(c, dt, 0.1, 0.09 * sin(t * 11))
			local d = lerp(11, 22, out(k, 2)) * (1 + 0.012 * sin(t * 26))
			orb(above(d, sink), d, nil, t, 1)
			streams(above(d, sink), 1, t, d * 0.47)
			split(pos, 11, load, 0.6 * load)
			if every(t, dt, 6) then -- the wind it makes, going out under his boots
				hoop(pos + V(0, 0.3, 0), 2.5, 17, floor(t * 6) % 2 == 0 and ICE or WHITE, 0.4)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 7, 0.4, 2), 4, 7, 1.1, DUST, 0.5, 1) end
				FX.Shake(0.5 + 0.7 * k); FX.Sound("wind", 0.9 + 0.3 * k, 0.6, 0.3)
			end
			cam(eye3 + V(2.5, 0, -4) * k, look3 + V(0, 1.6 * k, 0), lerp(68, 73, k), lerp(-5, -1, k))
		end)

		-- 4. down
		clear(false)
		motes.Rate = 0
		FX.Mood(hex("8FE0F7"), -0.05, 0.2, 0)
		local R = 11
		local L = V(G.X * 0.6, FLOOR + R, G.Z - 19)
		local top = above(22, 0.36)
		local eye4a, look4a = V(27, FLOOR + 5.5, G.Z + 3), G + V(0, 8.4, -3.5)
		cam(eye4a, look4a, 72, -5)
		orb(top, R * 2, A(0, 0.4, 0), 0, 1)
		local eye4, look4 = V(L.X + 15, FLOOR + 41, L.Z + 29), L + V(-1, -4, 3)
		local THROW_R, THROW_L = reach(0.72, -0.5, -1.62) * A(rad(-35), 0, 0), reach(-0.72, -0.5, -1.62) * A(rad(-35), 0, 0)
		local step = G + V(0, 0, -2.6)
		run(c, hit, function(k, dt, t)
			local wind, go = out(seg(k, 0, 0.32)), inn(seg(k, 0.3, 1), 1.8)
			local lunge = smooth(seg(k, 0.3, 0.72))
			face(p, "Open", "Open")
			local lean = rad(lerp(5 + 9 * wind, -40, lunge))
			local drop = lerp(0.36 - 0.2 * wind, 0.42, lunge)
			p.cf = body(pos:Lerp(step, lunge), 0, S, -drop * S, lean)
			plant(p, 0.5, 0.95 * lunge, drop, lean)
			p.squash = V(1, 1 + 0.08 * sin(lunge * pi), 1)
			local over = V(0, 0.5, -0.9) * sin(lunge * pi)
			p.rh, p.lh = (UP_R + V(0, 0, 0.3 * wind)):Lerp(THROW_R, lunge) + over, (UP_L + V(0, 0, 0.3 * wind)):Lerp(THROW_L, lunge) + over
			g.bendR, g.bendL = HOLD * (1 - lunge), HOLD * (1 - lunge)
			breeze(c, dt, -0.1 * lunge, 0)
			local at = (top + V(0, 1.4, 2.2) * wind):Lerp(L, go) + V(0, 2.5 * sin(go * pi), 0)
			orb(at, R * 2, A(-go * 1.6, 0.4, 0), t, 1 - 0.4 * go)
			streams()
			split(pos, 11, 1, 0.6 * (1 - lunge))
			if lunge > 0 and c.once("throw") then FX.Sound("lunge", 0.5, 1.7); FX.Sound("swing", 0.6, 1.4); FX.SpeedLines(hit - t + 0.1, ICE); FX.Shake(1.2) end
			if go > 0.1 and every(t, dt, 12) then hoop(at + V(0, 6, 3), 9, 15, WHITE, 0.24, nil, true) end
			local e = smooth(seg(k, 0.4, 0.94))
			cam(eye4a:Lerp(eye4, e) + V(9, 9, 5) * sin(e * pi), look4a:Lerp(look4, e), lerp(72, 60, e), lerp(-5, 3, e))
		end)
		CameraRig.Hit(1.8); FX.ImpactFrame(ICE); FX.Shake(3)
		FX.Sound("blastBig", 0.8, 1.7); FX.Sound("rock", 0.6, 1.5); FX.Sound("sub", 0.6, 1.4)
		local base = V(L.X, FLOOR, L.Z)
		for i = 0, 2 do hoop(base + V(0, 0.3 + i * 0.14, 0), 8, 32 - i * 6, i == 1 and SKY or i == 0 and ICE or WHITE, 0.5 - i * 0.05) end
		FX.Rubble(base + V(0, 0.1, 0), 14, 21, ROAD); FX.Puffs(base + V(0, 0.5, 0), 14, 21, 2, DUST, 0.6, 2.2)
		FX.Burst(base + V(0, 2, 0), "spark", 30, WHITE, SKY, 60, 1.6, 0.5)

		-- 5. up the road and through the boss
		local STOP = V(BOSS.X, FLOOR + R, BOSS.Z + 16.5)
		local N = V(BOSS.X, FLOOR, BOSS.Z + 9)
		local blast = dome(c)
		local ROLL0, ROLL1 = 0.12, 0.5
		local eye5, look5 = V(G.X * 0.5 + 10, FLOOR + 22, G.Z + 20), V(0, FLOOR + 6, -16)
		watch(c, function(_, t)
			local T = t - hit
			local go = seg(T, ROLL0, ROLL1) ^ 1.35
			local at = L:Lerp(STOP, go)
			if T < ROLL1 then
				orb(at, R * 2, A(-1.6 - go * (L - STOP).Magnitude / R * 1.6, 0.4, 0), t, 0.6 * (1 - go))
				local n = floor(go * 7)
				if go > 0 and c.once("roll" .. n) then
					local foot = V(at.X, FLOOR + 0.4, at.Z)
					for x = -1, 1, 2 do FX.Puffs(foot + V(x * 6, 0, 2), 3, 6, 1.9, DUST, 0.45, 2.4) end
					hoop(foot, 6, 16, n % 2 == 0 and ICE or WHITE, 0.3)
					FX.Rubble(foot, 4, 10, ROAD); FX.Shake(1.6); FX.Sound("rock", 0.7 + n * 0.05, 0.8)
				end
			elseif c.once("boom") then
				orb()
				FX.Sound("energyBlast", 0.6, 1.7); FX.Sound("blastBig", 0.7, 1.7); FX.Shake(3); FX.SpeedLines(0.25, WHITE)
				for i = 0, 2 do hoop(N + V(0, 0.4 + i * 0.14, 0), 6, 36 - i * 7, i == 1 and SKY or i == 0 and ICE or WHITE, 0.55 - i * 0.06) end
				spark(N + V(0, 11, 9), 10, WHITE, BLUE_INK)
				FX.Burst(N + V(0, 6, 4), "spark", 36, WHITE, SKY, 70, 1.9, 0.6); FX.Puffs(N + V(0, 0.6, 3), 12, 24, 2.2, DUST, 0.6, 3)
			end
			blast(T >= ROLL1 and N or nil, 17, seg(T, ROLL1, ROLL1 + 0.62))
			-- he stays in the throw, then comes home
			local hop = smooth(seg(T, 0.5, 1.05))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.4 and "Smirk" or "Open")
			local lean = rad(-40 * (1 - hop))
			p.cf = body(step:Lerp(home, hop), 0, p.scale, -0.42 * S * (1 - hop) + 3.5 * sin(hop * pi), lean)
			plant(p, 0.46, lerp(0.95, 0.25, hop), 0.42 * (1 - hop), lean)
			p.squash = Vector3.one
			g.palmR, g.palmL = hop < 0.3, hop < 0.3
			p.rh, p.lh = THROW_R:Lerp(GUARD_R, hop), THROW_L:Lerp(GUARD_L, hop)
			g.bendR, g.bendL = GUARD_BR * hop, GUARD_BL * hop
			split(G, 11, 1, 0)
			local low = smooth(seg(T, 0.06, 0.5))
			settle(seg(T, 0.6, last - hit - 0.03), eye4:Lerp(eye5, low), look4:Lerp(look5, low), lerp(60, 64, low), 3 * (1 - low))
		end)
		blast()
	end

	return scenes
end
