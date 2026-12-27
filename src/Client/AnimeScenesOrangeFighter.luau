--!strict
-- Orb Seekers. The Orange Gi Martial Artist: CrimsonPowerSurge, BlinkStep and GatheredWishesOrb.
-- His power is painted in flat tones with an ink rim: crimson tongues of flame and fists, a cyan cannon fired from an arm's
-- length, and one enormous faceted ball of everybody's light. SmoothPlastic only, nothing glows by material.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local OrangeFX = require(script.Parent:WaitForChild("OrangeFX"))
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
local FROST, CYAN, DEEPSEA, SEA_INK = hex("DDF8FF"), hex("7FDDF7"), hex("3AA9E6"), hex("0E2038") -- the cannon of E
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
	local WISP: { any } = { { CYAN, 1 }, { WHITE, 0.5 } }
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
		pos = stand(c, 20, -6, 30)
		local ball: Vector3 = c.data.BallPosition
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local flames = aura(c, 13)
		local split = cracks(c, 9, SURGE)
		local clear = clearing(c, -30)
		local fist, drop = OrangeFX.MakeFists(5)
		local ghost, dropGhost = OrangeFX.MakeFists(4)
		keep(c, { Destroy = drop }); keep(c, { Destroy = dropGhost })
		local yaw0 = pi - 0.3
		local SIDE_R, SIDE_L = reach(1.2, -0.72, -0.12), reach(-1.2, -0.72, -0.12)
		-- fists up beside the shoulders, elbows out at a right angle
		local WIDE_R, WIDE_L = reach(1.86, 0.4, -0.42, 78), reach(-1.86, 0.4, -0.42, 78)
		local BEND = V(0.34, -0.52, 0.12)
		local ERUPT, THROW = 0.34, 0.64

		-- 1. everything pulled in
		local eye1, look1 = pos + mid + V(2.8, -1.7, 11.8), pos + mid + V(0, 0.7, 0)
		FX.Mood(hex("E0705A"), -0.1, 0.3, -0.12)
		run(c, ERUPT, function(k, dt, t)
			local e = out(seg(k, 0, 0.5))
			face(p, "Shut", "Grin") -- teeth clenched
			local lean = rad(-17 * e)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.04 * S, yaw0, S, -0.3 * S * e, lean)
			plant(p, 0.42 + 0.28 * e, 0, 0.3 * e, lean)
			p.squash = V(1 + 0.05 * e, 1 - 0.07 * e, 1 + 0.05 * e)
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(SIDE_R, e), reach(-1.28, -0.3, -0.25):Lerp(SIDE_L, e)
			g.bendR, g.bendL = V(0.3, 0.05, 0.12) * e, V(0.3, 0.05, 0.12) * e
			flames(pos, 1.35 * S, 2.6 + 1.6 * k, 0.55 * smooth(k), t)
			if c.once("in") then FX.Sound("charge", 1, 1.2) end
			if every(t, dt, 11) then hoop(pos + V(0, 0.25, 0), 8.5, 2.4, floor(t * 11) % 2 == 0 and SURGE or CORAL, 0.2) end
			cam(eye1 - V(0, 0, 1.4) * k, look1, 47, -4)
		end)

		-- 2. and out: the blaze stands up round him
		FX.Sound("blast", 0.9, 1.4); FX.Sound("fireBlast", 1.1, 1.2); FX.Shake(2); FX.SpeedLines(0.3, CORAL)
		CameraRig.Hit(0.8)
		for i = 0, 2 do hoop(pos + V(0, 0.3 + i * 0.12, 0), 2, 20 - i * 5, i == 0 and DEEP or i == 1 and SURGE or CORAL, 0.42 - i * 0.05, i == 0 and RED_INK or nil) end
		FX.Rubble(pos + V(0, 0.1, 0), 8, 10, ROAD)
		for x = -1, 1, 2 do FX.Puffs(pos + V(x * 5.5, 0.4, -1), 4, 5, 1.1, hex("C9B4B0"), 0.5, 1.2) end
		run(c, THROW, function(k, dt, t)
			local e = out(seg(k, 0, 0.35), 4)
			face(p, "Open", "Open")
			local lean = rad(lerp(-17, 12, e))
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.04 * S, yaw0, S, lerp(-0.3, -0.14, e) * S, lean)
			plant(p, 0.7, 0, lerp(0.3, 0.14, e), lean)
			p.squash = V(1, 1 + 0.05 * e, 1)
			p.rh, p.lh = SIDE_R:Lerp(WIDE_R, e), SIDE_L:Lerp(WIDE_L, e)
			g.bendR, g.bendL = V(0.3, 0.05, 0.12):Lerp(BEND, e), V(0.3, 0.05, 0.12):Lerp(BEND, e)
			flames(pos, (1.45 + 0.4 * e) * S, lerp(4.2, 17, e), 0.55 + 0.45 * e, t)
			split(pos, 9, 0.7 * e, 0.55)
			breeze(c, dt, 0.13, 0.06 * sin(t * 25))
			cam(eye1 - V(0, 0, 1.4) + V(1.5, 1.6, 3.6) * out(k), look1 + V(0, 1.6, 0) * out(k), lerp(47, 56, out(k)), lerp(-4, 3, k))
		end)

		-- 3. seen from up the street: five punches, five fists of fire past the lens
		clear(true)
		local eye2, look2 = pos + mid + V(-4.6, -1.2, -12.5), pos + mid + V(0.4, 0.5, 0)
		local COCK_R, COCK_L = reach(1.3, -0.02, 0.45), reach(-1.3, -0.02, 0.45)
		local OUT_R, OUT_L = reach(0.42, 0.12, -1.95), reach(-0.42, 0.12, -1.95)
		local GAP = (hit - THROW) / 5
		local from: { Vector3 } = {}
		cam(eye2, look2, 58, 5)
		run(c, hit, function(k, dt, t)
			local T = math.min(k * 5, 4.999)
			local n, u = floor(T), T % 1
			local right = n % 2 == 0
			local jab = u < 0.4 and out(u / 0.4) or 1 - 0.55 * smooth((u - 0.4) / 0.6)
			face(p, "Open", "Open")
			local lean = rad(-15)
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.03 * S, (right and 0.34 or -0.34) * jab, S, -0.16 * S, lean)
			plant(p, 0.62, 0.4, 0.16, lean)
			p.squash = V(1, 1, 1 + 0.07 * jab)
			p.rh = COCK_R:Lerp(OUT_R, right and jab or 0)
			p.lh = COCK_L:Lerp(OUT_L, right and 0 or jab)
			g.bendR, g.bendL = V(0.35, -0.2, 0.2) * (right and 1 - jab or 1), V(0.35, -0.2, 0.2) * (right and 0 or 1) + V(0.35, -0.2, 0.2) * (right and 1 or -jab)
			if c.once("punch" .. n) then
				from[n + 1] = (p.cf * CFrame.new(V(right and 0.42 or -0.42, 0.1, -2.1) * S)).Position
				spark(from[n + 1], 3.4, EMBER, RED_INK)
				hoop(CFrame.new(from[n + 1]) * A(pi / 2, 0, 0), 0.6, 5, n % 2 == 0 and SURGE or CORAL, 0.24, RED_INK, true)
				FX.Sound("punch", 1 + n * 0.08, 1.2); FX.Sound("fireWhoosh", 1.2 + n * 0.08, 0.7); FX.Shake(1)
				if n == 0 then FX.SpeedLines(hit - t, CORAL) end
			end
			for i = 1, 5 do -- out of his fist, wider and wider, past the lens
				local age = from[i] and (T - (i - 1)) / 1.7 or -1
				if age < 0 or age > 1 then fist(i) continue end
				local s = i - 3
				local side = i % 2 == 1 and 1 or -1 -- the lens stands on his left: that side bows out wider
				local bow = V(side > 0 and 5.5 or -9.5, 1.4 + 1.3 * abs(s), -7)
				local goal = pos + mid + V(side > 0 and 7 or -15, 3 + 2 * abs(s), -20)
				local e = age ^ 1.15
				local at = from[i]:Lerp(from[i] + bow, e):Lerp((from[i] + bow):Lerp(goal, e), e)
				fist(i, CFrame.lookAt(at, from[i] + bow * 1.6), 1.25 + 0.75 * age, t)
			end
			for i = 1, 4 do -- the ones the eye only thinks it sees
				local r = floor(t * 24) * 7 + i * 13
				local x, y = sin(r * 1.7) * 1.7, cos(r * 2.3) * 0.9
				x += x < 0 and -1.1 or 1.1 -- to both sides of his face
				local at = p.cf * (V(x, 0.1 + y, -1.5 - 0.5 * sin(r)) * S)
				ghost(i, CFrame.lookAt(at, at + V(x * 0.12, 0, -1)), 0.8, t)
			end
			flames(pos, 1.8 * S, 16, 1, t)
			split(pos, 9, 0.8, 0.55)
			breeze(c, dt, 0.1, 0.08 * sin(t * 25))
			cam(eye2 + V(1.2, 0.3, -1.6) * k, look2, 58 + 5 * k, 5 - 3 * k)
		end)
		for i = 1, 4 do ghost(i) end
		clear(false)

		-- 4. from behind him: they hang over the ball in a fan, and wait for the word
		CameraRig.Hit(1.2); FX.ImpactFrame(CORAL); FX.Shake(2.2)
		FX.Sound("blastBig", 1.1, 1.2); FX.Sound("sub", 0.9, 1.1)
		hoop(pos + V(0, 0.3, 0), 2, 17, SURGE, 0.45, RED_INK); hoop(pos + V(0, 0.5, 0), 1.5, 12, CORAL, 0.38)
		FX.Burst(pos + V(0, 3, 0), "spark", 20, EMBER, SURGE, 24, 1.1, 0.5, V(0, 14, 0))
		local home = ball - V(0, ball.Y - pos.Y, 0)
		local eye3, look3 = V(home.X * 0.8 + 7, FLOOR + 17, home.Z + 19), V(home.X, FLOOR + 3, home.Z - 9)
		watch(c, function(k, t)
			local calm = smooth(seg(k, 0.35, 0.9))
			face(p, "Open", calm > 0.4 and "Smirk" or "Open")
			local lean = rad(lerp(-20, -5, calm))
			p.squash = Vector3.one
			p.cf = body(home, 0.2 * (1 - calm), S, -0.14 * S, lean)
			plant(p, lerp(0.62, 0.42, calm), 0.4, 0.14, lean)
			p.rh, p.lh = OUT_R:Lerp(GUARD_R, calm), COCK_L:Lerp(GUARD_L, calm)
			g.bendR, g.bendL = GUARD_BR * calm, V(0.35, -0.2, 0.2):Lerp(GUARD_BL, calm)
			local left = 1 - smooth(seg(k, 0.1, 0.7))
			flames(home, lerp(1.3, 1.8, left) * S, lerp(3.4, 14, left), k < 0.96 and lerp(0.5, 1, left) * (1 - smooth(seg(k, 0.7, 0.96))) or 0, t)
			split(pos, 9, 1, 0.6 * (1 - smooth(seg(k, 0.4, 0.9))))
			local come = out(seg(k, 0, 0.4))
			for i = 1, 5 do
				local rest = OrangeFX.FistRest(ball, i)
				local far = rest + V((i - 3) * 1.5, 1.5, -9)
				fist(i, far:Lerp(rest, come) + V(0, 0.18 * sin(t * 13 + i * 1.7), 0), OrangeFX.FIST, t)
			end
			settle(seg(k, 0.16, 1), eye3, look3, 60, 2)
		end)
		flames()
	end

	------------------------------------------------------------------ E: here, and then not here
	-- what the eye keeps when he goes: his outline sliced into level strokes that shoot apart
	local function slices(c: any, n: number): (Vector3?, number?, number?) -> ()
		local m = inked(c, "BlinkSlices", SEA_INK)
		local rows = {}
		for i = 1, n do rows[i] = ribbon(m, 5, WISP) end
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
	-- the charge between his palms: a cyan ball with a white heart turned to the lens, two bands round it, and the wind
	-- that runs into it from all sides
	local function charge(c: any): (Vector3?, number?, number?, number?) -> ()
		local shell, glow = inked(c, "CannonCharge", SEA_INK, CYAN, 0.25), inked(c, "CannonChargeHeart", nil, WHITE, 0.05)
		local air = inked(c, "CannonWind", SEA_INK, FROST, 0.4)
		local skin, heart = solid(shell, "ball", CYAN), solid(glow, "ball", WHITE)
		local bands, winds = {}, {}
		for i = 1, 2 do bands[i] = ribbon(air, 14, WISP) end
		for i = 1, 9 do winds[i] = { draw = ribbon(air, 7, WISP), a = i * 2.4, off = (i * 0.618) % 1, tilt = -0.5 + (i * 0.37) % 1 } end
		return function(at: Vector3?, d: number?, t: number?, pull: number?)
			if not at or not d or not t or d < 0.05 then
				skin.CFrame, heart.CFrame = AWAY, AWAY
				for _, draw in bands do draw() end
				for _, q in winds do q.draw() end
				return
			end
			local beat = 1 + 0.06 * sin(t * 37)
			local look = CFrame.lookAt(at, at + lensFrom(at))
			skin.Size, skin.CFrame = Vector3.one * d * beat, CFrame.new(at)
			heart.Size, heart.CFrame = V(0.66, 0.66, 0.2) * d / beat, look * CFrame.new(0, 0, -0.5 * d)
			for i, draw in bands do
				local tilt = look * A(0, 0, i * 1.5 + t * 2) * A(0.4, 0, 0)
				local r = d * (0.78 + 0.1 * i)
				draw(function(u: number): Vector3
					local a = t * (i == 1 and 13 or -11) + u * 4.6
					return tilt * V(cos(a) * r, 0, sin(a) * r)
				end, 0, 1, 0.16 + d * 0.08, 1)
			end
			for _, q in winds do
				local u = pull and pull > 0.05 and (t * 2.6 + q.off) % 1.2 or 2
				if u >= 1.15 then q.draw() continue end
				q.draw(function(s: number): Vector3
					local r = d * 0.5 + 6.5 * (1 - s) ^ 1.4
					local a = q.a + s * 2.6
					return look * V(cos(a) * r, sin(a) * r, q.tilt * r * 0.6)
				end, math.max(0, u - 0.35), math.min(1, u), 0.4 * (pull or 0), 1.4)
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
		local power = charge(c)
		local beam, dropBeam = OrangeFX.MakeBeam()
		keep(c, { Destroy = dropBeam })
		local P = V(BOSS.X, 0, BOSS.Z + 13.5)
		P = V(P.X, ground(P.X, P.Z), P.Z)
		local air = V(BOSS.X, FLOOR + 7.2, BOSS.Z + 16) -- in his face, off the ground
		local CHARGE, GONE = 0.7, 0.85

		-- 1. both hands back at the hip, and everything runs together between them
		local yaw0 = pi - 0.95
		local HIP = V(1.5, -0.42, -1.05)
		local HOLD_R, HOLD_L = CFrame.new(HIP + V(0.3, -0.46, 0.34)) * A(0.35, 0.5, 0), CFrame.new(HIP + V(-0.42, 0.5, 0.3)) * A(-0.45, 0.4, pi)
		local BACK_R, BACK_L = V(0.35, -0.05, 0.35), V(-0.1, -0.5, -0.4)
		local eye1, look1 = pos + mid + V(-3.8, -0.9, 13), pos + mid + V(-1.4, 0.2, 0)
		FX.Mood(hex("7FC8F0"), -0.2, 0.3, -0.1)
		run(c, CHARGE, function(k, dt, t)
			local e = out(seg(k, 0, 0.34))
			face(p, k < 0.25 and "Shut" or "Open", k > 0.55 and "Open" or "Grin")
			local lean = rad(-12 * e)
			local j = V(sin(t * 61), 0, cos(t * 53)) * 0.035 * k * S
			p.cf = body(pos + j, lerp(pi - 0.3, yaw0, e), S, -0.24 * S * e, lean)
			plant(p, 0.42 + 0.26 * e, 0.3 * e, 0.24 * e, lean)
			p.squash = V(1 + 0.03 * e, 1 - 0.05 * e, 1 + 0.03 * e)
			g.palmR, g.palmL = e > 0.3, e > 0.3
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(HOLD_R, e), reach(-1.28, -0.3, -0.25):Lerp(HOLD_L, e)
			g.bendR, g.bendL = BACK_R * e, BACK_L * e
			local at: Vector3 = p.cf * (HIP * S)
			local d = 2.3 * out(seg(k, 0.2, 1), 2)
			power(at, d, t, smooth(seg(k, 0.12, 0.4)))
			breeze(c, dt, 0.06 + 0.05 * k, 0.05 * sin(t * 21))
			if c.once("in") then FX.Sound("charge", 1.1, 1.4); FX.Sound("wind", 1.3, 0.9, 0.7) end
			if every(t, dt, 9) then
				hoop(pos + V(0, 0.25, 0), 9, 2.2, floor(t * 9) % 2 == 0 and CYAN or FROST, 0.26, nil, true)
				if k > 0.25 then hoop(toLens(at), 4.4, 1, floor(t * 9) % 2 == 0 and WHITE or CYAN, 0.2, nil, true) end
				FX.Shake(0.3 + 0.7 * k); FX.Sound("tick", 1 + k, 0.6)
			end
			if k > 0.86 and c.once("full") then spark(at, 4, WHITE, SEA_INK); FX.Sound("chime", 1.5, 0.9) end
			cam(eye1 + V(0.7, 0.2, -2.6) * smooth(k), look1, lerp(50, 44, k), lerp(-5, 1, k))
		end)

		-- 2. gone, and there
		FX.Sound("pop", 1.2, 1.6); FX.Sound("zap", 1.9, 1); FX.Shake(1)
		local centre = pos + mid
		for i = -1, 1 do hoop(centre + V(0, i * 1.9, 0), 1.2, 7.5 - abs(i) * 2, i == 0 and WHITE or CYAN, 0.24, SEA_INK, true) end
		spark(centre, 4.4, WHITE, SEA_INK)
		FX.SpeedLines(0.32, FROST); FX.Flash(FROST, 0.3, 0.12)
		run(c, GONE, function(k)
			local e = out(seg(k, 0, 0.3), 2)
			p.squash = V(1 - 0.9 * e, 1 + 0.6 * e, 1 - 0.9 * e)
			p.cf = e < 0.97 and body(pos, yaw0, S, 0, 0) or AWAY
			power()
			cut(centre, S, 0.12 + 0.7 * k) -- what the eye keeps of him
			cam(eye1 + V(0.7, 0.4, -2.6 + 1.6 * k), look1, 46, 1)
		end)
		cut()

		local eye2, look2 = V(BOSS.X + 18, FLOOR + 6.4, BOSS.Z + 25), V(BOSS.X, FLOOR + 9.6, BOSS.Z + 9)
		local face0 = air + mid
		cam(eye2, look2, 62, -6)
		FX.Sound("pop", 1.5, 1.5); FX.Shake(1.2)
		hoop(CFrame.new(face0) * A(0, 0, pi / 2), 1, 7, FROST, 0.3, SEA_INK, true); hoop(face0, 1, 6.5, CYAN, 0.3, SEA_INK, true)
		local YAW = -0.3
		local THRUST_R, THRUST_L = reach(0.36, 0.06, -1.86) * A(rad(80), 0, -0.25), reach(-0.36, 0.06, -1.86) * A(rad(80), 0, 0.25)
		run(c, hit, function(k, dt, t)
			local pop, go = out(seg(k, 0, 0.22)), inn(seg(k, 0.62, 1), 2)
			face(p, "Open", "Open")
			local lean = rad(lerp(10 * pop, -16, go))
			p.squash = V(0.12 + 0.88 * pop, 1.5 - 0.5 * pop, 0.12 + 0.88 * pop)
			p.cf = body(air, lerp(YAW - 0.75, YAW, go), S, 0, lean)
			plant(p, 0.5, 0.6, 0.2, lean)
			g.palmR, g.palmL = true, true
			p.rh, p.lh = HOLD_R:Lerp(THRUST_R, go), HOLD_L:Lerp(THRUST_L, go)
			g.bendR, g.bendL = BACK_R * (1 - go), BACK_L * (1 - go)
			back(face0, S, k < 0.6 and 0.3 + k or nil)
			power(p.cf * (HIP:Lerp(V(0, 0.05, -2.25), go) * S), 2.5 + 1.1 * go, t, 0.6)
			breeze(c, dt, 0.12, 0)
			if go > 0 and c.once("go") then FX.Sound("lunge", 1.2, 1.3) end
			cam(eye2 - V(1.6, 0, 1.6) * k, look2, 62 - 5 * k, -6)
		end)
		back(); power()

		-- 3. from an arm's length
		CameraRig.Hit(1.6); FX.ImpactFrame(FROST, 0.6); FX.Shake(3); FX.SpeedLines(0.5, WHITE)
		FX.Sound("energyBlast", 0.8, 1.7); FX.Sound("blastBig", 0.9, 1.4); FX.Sound("sub", 0.8, 1.3)
		local muzzle: Vector3 = p.cf * (V(0, 0.05, -2.2) * S)
		local chest = V(BOSS.X, FLOOR + 10.4, BOSS.Z + 6)
		local goal = V(BOSS.X, FLOOR + 14, BOSS.Z - 26)
		local way = (goal - muzzle).Unit
		spark(muzzle, 8, WHITE, SEA_INK)
		for i = 0, 2 do hoop(P + V(0, 0.3 + i * 0.12, 0), 2, 24 - i * 6, i == 1 and CYAN or i == 0 and DEEPSEA or WHITE, 0.5 - i * 0.06, i == 0 and SEA_INK or nil) end
		FX.Puffs(P + V(0, 0.4, 0), 10, 11, 1.5, DUST, 0.55, 1.6)
		local STOP, OUT = 0.5, 0.68
		watch(c, function(k, t)
			local T = t - hit
			local shut = smooth(seg(T, STOP, OUT))
			if T < OUT then
				local open = out(seg(T, 0, 0.08))
				beam(muzzle, muzzle:Lerp(goal, open), 3.5 * out(seg(T, 0, 0.1), 2) * (1 - shut), t, shut * 0.7)
			else
				beam()
			end
			local n = floor(T * 12)
			if T < STOP and c.once("ring" .. n) then -- one shock after another, round the beam and along the street
				OrangeFX.Splash(chest + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0), way, 4 + 0.7 * n)
				if n % 2 == 0 then
					hoop(CFrame.lookAt(muzzle, muzzle + way) * CFrame.new(0, 0, -1) * A(pi / 2, 0, 0), 2, 9, WHITE, 0.3, SEA_INK, true)
					hoop(P + V(0, 0.4, -4), 4, 15 + 3 * n, CYAN, 0.36, SEA_INK)
				end
				FX.Shake(1.4)
			end
			local calm = smooth(seg(T, OUT, OUT + 0.35))
			local jolt = (1 - shut) * 0.12
			face(p, "Open", calm > 0.3 and "Smirk" or "Open")
			local lean = rad(-16 * (1 - calm))
			p.squash = Vector3.one
			-- the recoil shoves him back, then he drops to the street
			local slide = 1.8 * out(seg(T, 0, OUT))
			p.cf = body(air:Lerp(P, calm) + V(sin(t * 67) * jolt, cos(t * 59) * jolt, slide * (1 - calm)), YAW * (1 - calm), S, 0, lean)
			plant(p, 0.46, 0.6 - 0.35 * calm, 0.2 * (1 - calm), lean)
			g.palmR, g.palmL = calm < 0.35, calm < 0.35
			p.rh, p.lh = THRUST_R:Lerp(GUARD_R, calm), THRUST_L:Lerp(GUARD_L, calm)
			g.bendR, g.bendL = GUARD_BR * calm, GUARD_BL * calm
			settle(seg(T, OUT - 0.1, c.data.Duration - hit), eye2 - V(1.6, 0, 1.6) + V(1, 0.6, 2) * out(seg(T, 0, 0.5)), look2, 57 + 5 * out(seg(T, 0, 0.3)), -6)
		end)
		beam()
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
	-- two hands of shadow that hold against the ball from the other side, on arms that reach back to the boss
	local function shadowHands(c: any): (Vector3?, number?, number?) -> ()
		local m = inked(c, "BossGrip", hex("B07CFF"), hex("1C1030"), 0.12)
		local list: { any } = {}
		for _, side in { -1, 1 } do
			local h: any = { side = side, arm = solid(m, "ball", hex("1C1030")), bits = {} }
			local function add(size: Vector3, at: CFrame) table.insert(h.bits, { p = solid(m, "ball", hex("1C1030")), size = size, at = at }) end
			add(V(5.4, 5.2, 2.2), CFrame.new())
			for i = 1, 4 do add(V(1.5, 5, 1.5), CFrame.new((i - 2.5) * 1.5, 3.6 - abs(i - 2.5) * 0.4, -0.7) * A(-0.35, 0, (2.5 - i) * 0.16)) end
			add(V(1.6, 4, 1.6), CFrame.new(-side * 3.1, 0.6, -0.6) * A(-0.25, 0, side * 0.95))
			table.insert(list, h)
		end
		return function(at: Vector3?, r: number?, k: number?)
			for _, h in list do
				if not at or not r or not k or k < 0.03 then
					h.arm.CFrame = AWAY
					for _, q in h.bits do q.p.CFrame = AWAY end
					continue
				end
				local dir = V(h.side * 0.62, 0.22, -0.75).Unit
				local palm = at + dir * (r + 0.6 + 7 * (1 - k))
				local cf = CFrame.lookAt(palm, at)
				for _, q in h.bits do q.p.Size, q.p.CFrame = q.size * k, cf * CFrame.new(q.at.Position * k) * q.at.Rotation end
				local root = V(BOSS.X + h.side * 5, FLOOR + 13, BOSS.Z)
				h.arm.Size, h.arm.CFrame = V(2.6 * k, 2.6 * k, (root - palm).Magnitude + 2), CFrame.lookAt((root + palm) / 2, palm)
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

		-- 5. up the road and into the boss. He holds it, for a moment
		local STOP = V(BOSS.X, FLOOR + R, BOSS.Z + 16.5)
		local N = V(BOSS.X, FLOOR, BOSS.Z + 9)
		local blast, grip = dome(c), shadowHands(c)
		local ROLL0, ROLL1, BOOM = 0.12, 0.5, 0.95
		local eye5, look5 = V(G.X * 0.5 + 10, FLOOR + 22, G.Z + 20), V(0, FLOOR + 6, -16)
		local eye6, look6 = V(BOSS.X + 33, FLOOR + 8, BOSS.Z + 8), V(BOSS.X, FLOOR + 12, BOSS.Z + 7.5)
		local touch = STOP + V(0, 0.5, -R)
		local rays = {}
		local flare = inked(c, "WishFlare", BLUE_INK, ICE, 0.5)
		for i = 1, 14 do rays[i] = { draw = ribbon(flare, 4, i % 3 == 0 and WISP or THREAD), a = i / 14 * pi * 2, off = (i * 0.618) % 1 } end
		watch(c, function(_, t)
			local T = t - hit
			local go = seg(T, ROLL0, ROLL1) ^ 1.35
			local at = L:Lerp(STOP, go)
			local push = seg(T, ROLL1, BOOM)
			if T < ROLL1 then
				orb(at, R * 2, A(-1.6 - go * (L - STOP).Magnitude / R * 1.6, 0.4, 0), t, 0.6 * (1 - go))
				local n = floor(go * 7)
				if go > 0 and c.once("roll" .. n) then
					local foot = V(at.X, FLOOR + 0.4, at.Z)
					for x = -1, 1, 2 do FX.Puffs(foot + V(x * 6, 0, 2), 3, 6, 1.9, DUST, 0.45, 2.4) end
					hoop(foot, 6, 16, n % 2 == 0 and ICE or WHITE, 0.3)
					FX.Rubble(foot, 4, 10, ROAD); FX.Shake(1.6); FX.Sound("rock", 0.7 + n * 0.05, 0.8)
				end
			elseif T < BOOM then
				if c.once("meet") then
					clear = clearing(c, -30)
					clear(true)
					cam(eye6, look6, 66, -5) -- before the ball turns its heart to the lens
					CameraRig.Hit(1); FX.Shake(2.6); FX.SpeedLines(BOOM - ROLL1, WHITE)
					FX.Sound("rock", 0.5, 1.6); FX.Sound("charge", 0.7, 1.5); FX.Sound("sub", 0.8, 1.2)
					spark(touch + V(4, 0, 0), 8, WHITE, BLUE_INK)
				end
				-- shoved back a little, squeezed, and then it wins ground again
				local shove = 2.6 * sin(math.min(1, push / 0.62) * pi) - 2.4 * inn(seg(push, 0.62, 1), 2)
				local shake = V(sin(t * 71), sin(t * 83), sin(t * 97)) * (0.12 + 0.3 * push)
				local ball = STOP + V(0, 0, shove) + shake
				local d = R * 2 * (1 - 0.1 * sin(math.min(1, push / 0.75) * pi) + 0.1 * inn(seg(push, 0.75, 1), 2))
				orb(ball, d, A(-1.6 - (L - STOP).Magnitude / R * 1.6 - T * 2.4, 0.4, 0), t, 0)
				grip(ball, d / 2, out(seg(push, 0, 0.18)) * (1 - 0.7 * inn(seg(push, 0.78, 1), 2)))
				touch = ball + V(0, 0.5, -d / 2)
				for i, q in rays do -- what is squeezed out between the two of them
					local u = (T * 5.5 + q.off) % 1
					local dir = V(0.5 * cos(q.a), sin(q.a), 0.55 * sin(i * 2.2)).Unit
					q.draw(function(s: number): Vector3 return touch + dir * (7 + (13 + 5 * push) * s) end, math.max(0, u - 0.45), u, 1.5 * (1 - u * 0.6), 1.3)
				end
				local n = floor(push * 6)
				if c.once("wind" .. n) then
					hoop(CFrame.new(touch) * A(pi / 2, 0, 0), 8, 17 + 2 * n, n % 2 == 0 and WHITE or SKY, 0.28, nil, true)
					hoop(V(BOSS.X, FLOOR + 0.4, touch.Z), 5, 20 + 2 * n, n % 2 == 0 and ICE or CYAN, 0.34)
					for x = -1, 1, 2 do FX.Puffs(V(BOSS.X + x * 9, FLOOR + 0.5, touch.Z), 3, 7, 1.6, DUST, 0.4, 2) end
					FX.Burst(touch, "spark", 14, WHITE, SKY, 60, 1.5, 0.4); FX.Rubble(V(BOSS.X, FLOOR + 0.1, touch.Z + 3), 3, 12, ROAD)
					FX.Shake(1.4 + 1.6 * push); FX.Sound("wind", 0.8 + 0.2 * n, 0.8, 0.2)
				end
			elseif c.once("boom") then
				orb(); grip(); clear(false)
				for _, q in rays do q.draw() end
				CameraRig.Hit(2); FX.ImpactFrame(ICE, 1)
				FX.Sound("energyBlast", 0.6, 1.8); FX.Sound("blastBig", 0.6, 1.9); FX.Sound("sub", 0.5, 1.6); FX.Shake(4); FX.SpeedLines(0.4, WHITE)
				spark(N + V(5, 11, 9), 14, WHITE, BLUE_INK)
				FX.Burst(N + V(0, 6, 4), "spark", 40, WHITE, SKY, 80, 2, 0.7); FX.Puffs(N + V(0, 0.6, 3), 14, 28, 2.4, DUST, 0.7, 3)
				FX.Rubble(N + V(0, 0.1, 4), 7, 13, ROAD)
			end
			-- ring after ring: flat along the street, and standing round the boss
			for i = 1, 5 do
				if T > BOOM + (i - 1) * 0.06 and c.once("blast" .. i) then
					local color = i % 3 == 1 and ICE or i % 3 == 2 and CYAN or WHITE
					hoop(N + V(0, 0.3 + i * 0.14, 0), 6, 46 - i * 5, color, 0.6)
					local core = N + V(0, 11, 0)
					hoop(toLens(core + lensFrom(core) * 21), 3, 25 - i * 2.4, i % 2 == 0 and CYAN or i == 3 and WHITE or DEEPSEA, 0.5, i == 1 and SEA_INK or nil, true)
				end
			end
			blast(T >= BOOM and N or nil, 20, seg(T, BOOM, BOOM + 0.72))
			-- he stays in the throw, then comes home
			local hop = smooth(seg(T, 1.1, 1.6))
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
			if T < ROLL1 then
				cam(eye4:Lerp(eye5, low), look4:Lerp(look5, low), lerp(60, 64, low), 3 * (1 - low))
			else -- from the side, where both of them can be seen; it pushes in on the struggle and is blown back by the end of it
				local off = out(seg(T, BOOM, BOOM + 0.3))
				settle(seg(T, BOOM + 0.34, last - hit - 0.03), eye6 + V(-3 * push + 5 * off, 5 * off, 7 * off), look6, lerp(66, 60, push) + 8 * off, lerp(-5, 3, push) * (1 - off))
			end
		end)
		blast()
	end

	return scenes
end
