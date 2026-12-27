--!strict
-- Curse Wardens. The Blindfold Sorcerer's R, VioletErasure: a crimson sphere and an azure one drift into each other in
-- slow motion, and what is born where they meet erases the street up to the boss.
-- Flat tones, ink rims and see-through shells on SmoothPlastic: nothing in this file glows by material.
-- AnimeScenes hands over its kit and merges what this returns. His Q and E are staged in SkillShow.
local GuiService = game:GetService("GuiService")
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
local RED, ROSE, BLOOD, RED_INK = hex("FF2A3C"), hex("FF6B7E"), hex("8C0F2A"), hex("2B0410")
local BLUE, FOAM, DEEP, BLUE_INK = hex("2F8CFF"), hex("9BE4FF"), hex("174E9E"), hex("061430")
local VIOLET, PALE, DUSK, INK = hex("8B3DFF"), hex("F5E8FF"), hex("3B1478"), hex("12061F")
local LILAC, NIGHT, ROAD = hex("C79BFF"), hex("06040D"), hex("4A4650")
local AWAY = CFrame.new(0, -120, 0)
local SHAKE = 1.35 -- nothing in this scene shakes harder than that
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
	-- box, ball (stretches), tube (along X), ring (flat, radius 1 at size 1); spike stands up along +Y
	local function solid(m: Instance, shape: string, color: Color3, see: number?): any
		local q: any
		if shape == "spike" or shape == "ring" then
			q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "FX_Ring"):Clone()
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
		q.Transparency, q.Color, q.CFrame = see or 0, color, AWAY
		cel(q).Parent = m
		return q
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, crisp: boolean?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		local mesh = crisp and "FX_Ring" or "FX_Shock"
		if ink then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, ink, t * 1.1, mesh)) end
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
	local function spark(at: Vector3, size: number, color: Color3, ink: Color3)
		for i, l in { { 1.25, ink }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); even = the same width all along
	local function ribbon(m: Instance, n: number, set: { any }, even: boolean?): (((number) -> Vector3)?, number?, number?, number?) -> ()
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, "box", l[1]) end
		end
		local shown = true
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?)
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
					local z = even and w or w * math.max(0.05, sin(pi * (i - 0.5) / n) ^ 0.8)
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
	local function lamp(q: any, color: Color3, range: number, power: number): PointLight
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = color, range, power, false, q
		return l
	end
	-- `n` directions spread evenly over a ball
	local function spread(n: number, i: number): Vector3
		local y = 1 - 2 * (i - 0.5) / n
		local r, a = math.sqrt(1 - y * y), i * 2.39996
		return V(cos(a) * r, y, sin(a) * r)
	end

	------------------------------------------------------------------ the hero: elbows, and hands that can fold
	-- fold = open hands with fingers along -Z and the palm along +Y; two = a second finger beside the pointing one
	local function gear(c: any): any
		local rig = c.rig
		local self = { bend = Vector3.zero, fold = false, two = false }
		local parts = rig.parts
		local sleeve: Color3 = parts.ArmR and parts.ArmR.part.Color or WHITE
		local skin = hex("F2C9B4")
		local arms: { [string]: any } = {}
		for _, s in { "R", "L" } do
			local e: any = { top = solid(rig.model, "tube", sleeve), low = solid(rig.model, "tube", sleeve), joint = solid(rig.model, "ball", sleeve), palm = {} }
			local side = s == "R" and 1 or -1
			local function add(size: Vector3, at: CFrame)
				table.insert(e.palm, { p = solid(rig.model, "ball", skin), size = size, at = at })
			end
			add(V(0.46, 0.22, 0.5), CFrame.new())
			for i = -1, 2 do
				add(V(0.14, 0.15, 0.5 - 0.05 * abs(i - 0.5)), CFrame.new((i - 0.5) * 0.13, 0.03, -0.38) * A(0.1, (0.5 - i) * 0.07, 0))
			end
			add(V(0.16, 0.16, 0.36), CFrame.new(-side * 0.25, 0.08, -0.08) * A(0.3, side * 0.7, 0))
			arms[s] = e
			for _, q in { e.top, e.low, e.joint } do keep(c, q) end
			for _, q in e.palm do keep(c, q.p) end
		end
		local second = keep(c, solid(rig.model, "ball", skin))
		for _, a in c.crew do
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			local len = math.max(0.02, (b - a).Magnitude)
			q.Size, q.CFrame = V(len, w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		rig.Render = function(r: any, shown: any)
			OrbHero.Render(r, shown)
			local p = r.drawn or c.pose
			local z = p.scale
			for s, e in arms do
				local sx = s == "R" and 1 or -1
				local h: CFrame = r:HandWorld(s == "L")
				local bent = self.bend.Magnitude > 0.05
				r:_show("Arm" .. s, not bent)
				if bent then
					local a = p.cf * (V(sx * 0.9, -0.12, -0.05) * p.squash * z)
					local w = p.armWidth * 2 * z
					local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(V(self.bend.X * sx, self.bend.Y, self.bend.Z)) * z
					tube(e.top, a, mid, w * 1.12); tube(e.low, mid, h.Position, w * 0.95)
					e.joint.Size, e.joint.CFrame = Vector3.one * w * 1.14, CFrame.new(mid)
				else
					e.top.CFrame, e.low.CFrame, e.joint.CFrame = AWAY, AWAY, AWAY
				end
				if self.fold then r:_show("Hand" .. s, false); r:_show("Point" .. s, false) end
				local lz = z * p.limb
				for _, q in e.palm do
					q.p.Size, q.p.CFrame = q.size * lz, self.fold and h * CFrame.new(q.at.Position * lz) * q.at.Rotation or AWAY
				end
			end
			second.Size = V(0.15, 0.15, 0.52) * z
			second.CFrame = self.two and r:HandWorld() * CFrame.new(V(-0.03, 0.02, -0.36) * z) or AWAY
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig:_show("ArmR", true); rig:_show("ArmL", true)
		end })
		return self
	end
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end

	------------------------------------------------------------------ the street
	-- every block on it, so that a shot can take some of them out of the picture. set(test) hides those the test accepts
	local function bricks(c: any): ((((Vector3) -> boolean)?) -> ())
		local list: { any } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				local set: { BasePart } = { b }
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(set, d) end
				end
				table.insert(list, { at = b.Position, set = set, off = false })
			end
		end
		table.clear(c.glass) -- this scene decides alone what is seen of them
		local function set(test: ((Vector3) -> boolean)?)
			for _, e in list do
				local off = test ~= nil and test(e.at)
				if off ~= e.off then
					e.off = off
					for _, d in e.set do d.LocalTransparencyModifier = off and 1 or 0 end
				end
			end
		end
		keep(c, { Destroy = function()
			for _, e in list do
				for _, d in e.set do d.LocalTransparencyModifier = 0 end
			end
		end })
		return set
	end

	------------------------------------------------------------------ the crimson sphere: it rages
	local function crimson(c: any): (Vector3?, number?, number?) -> ()
		local shell = inked(c, "MageCrimson", RED_INK, RED, 0.25)
		local dark = inked(c, "MageCrimsonCoat", RED_INK, BLOOD, 0.2)
		local hot = inked(c, "MageCrimsonHeart", nil, ROSE, 0.15)
		local skin, glow, heart = solid(shell, "ball", RED), solid(hot, "ball", ROSE), solid(FX.Folder, "ball", hex("FFE9E2"))
		local haze = { solid(FX.Folder, "ball", RED, 0.72), solid(FX.Folder, "ball", ROSE, 0.86) }
		for _, q in { heart, haze[1], haze[2] } do keep(c, q) end
		local light = lamp(skin, RED, 26, 2.2)
		local tongues: { any } = {}
		for i = 1, 56 do
			local back = i % 2 == 0
			tongues[i] = { p = solid(back and dark or shell, "spike", back and BLOOD or RED), dir = spread(56, i), long = (back and 0.66 or 0.5) * rng:NextNumber(0.75, 1.25), off = i * 1.7, wide = back and 0.19 or 0.14 }
		end
		local arcs: { any } = {}
		for i = 1, 5 do
			arcs[i] = { draw = ribbon(dark, 11, { { BLOOD, 1 } }), edge = ribbon(hot, 11, { { ROSE, 0.5 }, { hex("FFE9E2"), 0.2 } }), tilt = A(i * 0.9, i * 1.4, i * 0.5) }
		end
		local dust: { any } = {}
		for i = 1, 40 do dust[i] = { p = solid(i % 3 == 0 and hot or dark, "box", i % 3 == 0 and ROSE or BLOOD), a = i / 40 * pi * 2, r = rng:NextNumber(0.8, 1.02), size = rng:NextNumber(0.02, 0.05), ring = i % 2 } end
		return function(at: Vector3?, d: number?, w: number?)
			light.Enabled = at ~= nil
			if not at or not d or not w or d < 0.05 then
				for _, q in { skin, glow, heart, haze[1], haze[2] } do q.CFrame = AWAY end
				for _, q in tongues do q.p.CFrame = AWAY end
				for _, q in arcs do q.draw(); q.edge() end
				for _, q in dust do q.p.CFrame = AWAY end
				return
			end
			local look = CFrame.lookAt(at, at + lensFrom(at))
			local jolt = 1 + 0.035 * sin(w * 31) + 0.02 * sin(w * 47)
			skin.Size, skin.CFrame = V(jolt, 2 - jolt, jolt) * d * 0.9, CFrame.new(at)
			glow.Size, glow.CFrame = V(0.6 * jolt, 0.52, 0.2) * d, look * CFrame.new(0.05 * d, 0.03 * d, -0.4 * d) * A(0, 0, w * 3)
			heart.Size, heart.CFrame = V(0.32, 0.25 * jolt, 0.1) * d, look * CFrame.new(0.06 * d, 0.04 * d, -0.49 * d) * A(0, 0, w * 3)
			for i, q in haze do
				q.Size, q.CFrame = Vector3.one * d * (1 + 0.17 * i + 0.03 * sin(w * 13 + i)), CFrame.new(at)
			end
			local spin = A(0.3, w * 2.6, 0.2)
			for i, q in tongues do -- whipped along the way it turns
				local dir = spin:VectorToWorldSpace(q.dir)
				if dir:Dot(look.LookVector) > 0.5 then q.p.CFrame = AWAY continue end
				local side = V(0, 1, 0):Cross(dir)
				side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
				local long = d * q.long * (1 + 0.4 * sin(w * 17 + q.off * 3))
				local along = (dir + side * (0.9 + 0.35 * sin(w * 9 + q.off)) + V(0, 0.35, 0)).Unit
				q.p.Size = V(q.wide * d, long, q.wide * d)
				q.p.CFrame = CFrame.lookAt(at + dir * d * 0.4 + along * long * 0.42, at + dir * d * 0.4 + along * long) * A(-pi / 2, 0, 0)
			end
			for i, q in arcs do -- jagged: every knot kicks out or in
				local a0 = w * (3.2 + i * 0.5) * (i % 2 == 0 and -1 or 1)
				local kick = floor(w * 12)
				local turn = CFrame.new(at) * q.tilt
				local function line(u: number): Vector3
					local n = floor(u * 11 + 0.5)
					local r = d * (0.64 + 0.1 * sin(n * 2.4 + kick * 1.3 + i))
					return turn * V(cos(a0 + u * 3) * r, d * 0.06 * sin(n * 3.1 + kick), sin(a0 + u * 3) * r)
				end
				q.draw(line, 0, 1, d * 0.09); q.edge(line, 0, 1, d * 0.1)
			end
			for i, q in dust do
				local a = q.a + w * (q.ring == 0 and 1.7 or -1.3)
				local turn = CFrame.new(at) * (q.ring == 0 and A(0.35, 0, 0.3) or A(-0.3, 0, -0.5))
				q.p.Size = V(1, 0.7, 1.3) * d * q.size
				q.p.CFrame = turn * CFrame.new(cos(a) * d * q.r, sin(a * 3 + i) * 0.03 * d, sin(a) * d * q.r) * A(w * 3 + i, i, 0)
			end
		end
	end
	------------------------------------------------------------------ the azure sphere: it is calm, and draws everything in
	local function azure(c: any): (Vector3?, number?, number?) -> ()
		local shell = inked(c, "MageAzure", BLUE_INK, BLUE, 0.3)
		local flow = inked(c, "MageAzureVortex", BLUE_INK, FOAM, 0.35)
		local skin, sea = solid(shell, "ball", BLUE), solid(shell, "ball", DEEP)
		local glow, heart = solid(FX.Folder, "ball", FOAM), solid(FX.Folder, "ball", hex("F0FBFF"))
		local haze = { solid(FX.Folder, "ball", BLUE, 0.74), solid(FX.Folder, "ball", FOAM, 0.88) }
		for _, q in { glow, heart, haze[1], haze[2] } do keep(c, q) end
		local light = lamp(skin, BLUE, 26, 2.2)
		local bands: { any }, wash: { any } = {}, {}
		for i = 1, 5 do bands[i] = ribbon(flow, 14, { { FOAM, 1 }, { WHITE, 0.4 } }) end
		for i = 1, 6 do wash[i] = ribbon(flow, 12, { { BLUE, 1 }, { FOAM, 0.5 } }) end
		local motes: { any } = {}
		for i = 1, 22 do motes[i] = { p = solid(flow, "ball", i % 2 == 0 and WHITE or FOAM), off = (i * 0.618) % 1, dir = spread(22, i) } end
		return function(at: Vector3?, d: number?, w: number?)
			light.Enabled = at ~= nil
			if not at or not d or not w or d < 0.05 then
				for _, q in { skin, sea, glow, heart, haze[1], haze[2] } do q.CFrame = AWAY end
				for _, draw in bands do draw() end
				for _, draw in wash do draw() end
				for _, q in motes do q.p.CFrame = AWAY end
				return
			end
			local look = CFrame.lookAt(at, at + lensFrom(at))
			skin.Size, skin.CFrame = Vector3.one * d * 0.94, CFrame.new(at)
			sea.Size, sea.CFrame = V(0.8, 0.8, 0.3) * d, look * CFrame.new(0.05 * d, -0.06 * d, -0.345 * d)
			glow.Size, glow.CFrame = V(0.46, 0.46, 0.16) * d, look * CFrame.new(-0.05 * d, 0.05 * d, -0.45 * d)
			heart.Size, heart.CFrame = V(0.24, 0.24, 0.08) * d, look * CFrame.new(-0.05 * d, 0.05 * d, -0.51 * d)
			for i, q in haze do
				q.Size, q.CFrame = Vector3.one * d * (1.02 + 0.16 * i + 0.012 * sin(w * 4 + i)), CFrame.new(at)
			end
			for i, draw in bands do -- long smooth sashes that hug it
				local turn = CFrame.new(at) * A(0.25 * sin(i * 2), 0, 0.3 + 0.12 * i)
				local y = (i - 3) * 0.17
				local r = math.sqrt(math.max(0.02, 0.3 - y * y))
				local a0 = w * (1.5 + i * 0.12) + i * 1.9
				draw(function(u: number): Vector3
					local a = a0 + u * 3.6
					return turn * (V(cos(a) * r, y + 0.03 * sin(a * 2 + i), sin(a) * r) * d)
				end, 0, 1, d * 0.06)
			end
			for i, draw in wash do -- and the air that falls into it, in spirals
				local a0 = w * 2.1 + i / 6 * pi * 2
				local tilt = look * A(0.95 + 0.1 * sin(i), 0, 0.2)
				draw(function(u: number): Vector3
					local r = d * lerp(1.02, 0.52, u ^ 0.7)
					return tilt * V(cos(a0 + u * 2.7) * r, 0, sin(a0 + u * 2.7) * r)
				end, 0, 1, d * 0.07)
			end
			for i, q in motes do
				local u = (w * 0.55 + q.off) % 1
				q.p.Size = Vector3.one * d * 0.04 * (1 - u * 0.6)
				q.p.CFrame = CFrame.new(at) * A(0, u * 2.4, 0) * CFrame.new(q.dir * d * lerp(1.15, 0.5, u))
			end
		end
	end
	------------------------------------------------------------------ the violet one: it takes both, and gives nothing back
	local function erasure(c: any): (Vector3?, number?, number?, number?) -> ()
		local shell = inked(c, "MageErasure", INK, VIOLET, 0.25)
		local halos = inked(c, "MageErasureHalos", LILAC, DUSK, 0.15)
		local skin, glow, heart = solid(shell, "ball", VIOLET), solid(FX.Folder, "ball", LILAC), solid(FX.Folder, "ball", PALE)
		local haze = { solid(FX.Folder, "ball", VIOLET, 0.7), solid(FX.Folder, "ball", LILAC, 0.84) }
		for _, q in { glow, heart, haze[1], haze[2] } do keep(c, q) end
		local light = lamp(skin, VIOLET, 40, 2.6)
		local rings: { any }, licks: { any }, chips: { any } = {}, {}, {}
		for i = 1, 3 do rings[i] = ribbon(halos, 26, { { DUSK, 1 }, { VIOLET, 0.45 } }, true) end
		for i = 1, 4 do licks[i] = ribbon(shell, 10, { { INK, 1 }, { DUSK, 0.6 } }) end
		for i = 1, 26 do chips[i] = { p = solid(halos, "box", DUSK), a = i / 26 * pi * 2, r = rng:NextNumber(0.92, 1.14), size = rng:NextNumber(0.03, 0.07) } end
		return function(at: Vector3?, d: number?, w: number?, orbit: number?)
			light.Enabled = at ~= nil
			if not at or not d or not w or d < 0.05 then
				for _, q in { skin, glow, heart, haze[1], haze[2] } do q.CFrame = AWAY end
				for _, draw in rings do draw() end
				for _, draw in licks do draw() end
				for _, q in chips do q.p.CFrame = AWAY end
				return
			end
			local o = orbit or 1
			local beat = 1 + 0.025 * sin(w * 23)
			local look = CFrame.lookAt(at, at + lensFrom(at))
			skin.Size, skin.CFrame = Vector3.one * d * 0.96 * beat, CFrame.new(at)
			glow.Size, glow.CFrame = V(0.68 * beat, 0.68 * beat, 0.24) * d, look * CFrame.new(0, 0, -0.41 * d)
			heart.Size, heart.CFrame = V(0.44 / beat, 0.44 / beat, 0.12) * d, look * CFrame.new(0, 0, -0.51 * d)
			for i, q in haze do
				q.Size, q.CFrame = Vector3.one * d * (1.02 + 0.16 * i + 0.03 * sin(w * 19 + i * 2)), CFrame.new(at)
			end
			for i, draw in rings do
				local tilt = look * A(0, 0, i * 1.05 + 0.5 * sin(w * 0.8 + i)) * A(0.36, w * (i % 2 == 0 and -4 or 5), 0)
				local r = d * (0.66 + i * 0.08) * lerp(1.8, 1, o)
				draw(function(u: number): Vector3
					local wave = 1 + 0.03 * sin(u * pi * 10 + i)
					return tilt * V(cos(u * pi * 2) * r * wave, 0, sin(u * pi * 2) * r * wave)
				end, 0, o, d * 0.06)
			end
			for i, draw in licks do -- dark currents that run round the heart
				local a0 = -w * 5 + i * pi / 2
				draw(function(u: number): Vector3
					local a, r = a0 + u * 1.9, d * lerp(0.47, 0.36, u)
					return look * V(cos(a) * r, sin(a) * r, -d * 0.36)
				end, 0, 1, d * 0.1)
			end
			for i, q in chips do
				local a = q.a + w * 3.4
				q.p.Size = V(1, 0.6, 1.4) * d * q.size * o
				q.p.CFrame = CFrame.new(at) * A(0.5, 0, 0.35) * CFrame.new(cos(a) * d * q.r, 0.05 * d * sin(i * 2.2), sin(a) * d * q.r) * A(w * 4 + i, i, 0)
			end
		end
	end
	------------------------------------------------------------------ lightning cut out of paper
	local function forks(c: any, count: number): (number, Vector3?, Vector3?, number?, number?) -> ()
		local rim, core = inked(c, "MageForks", DUSK, VIOLET, 0.1), inked(c, "MageForkCores", nil, PALE, 0)
		local list: { any } = {}
		for i = 1, count do
			list[i] = {}
			for s = 1, 7 do list[i][s] = { solid(rim, "box", VIOLET), solid(core, "box", PALE) } end
		end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, seed: number?)
			local e = list[i]
			if not a or not b or not w or not seed then
				for _, q in e do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
				return
			end
			local far = (b - a).Magnitude
			local see = lensFrom((a + b) / 2)
			local side = (b - a):Cross(see)
			side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
			local function knot(s: number): Vector3 -- five on the way, and two that split off
				return a:Lerp(b, s / 5) + (s > 0 and s < 5 and side * far * 0.17 * (s % 2 == 0 and -1 or 1) * (0.5 + 0.5 * abs(sin(seed * 3.7 + s * 5.1))) or Vector3.zero)
			end
			for s, q in e do
				local p0, p1, z
				if s <= 5 then
					p0, p1, z = knot(s - 1), knot(s), w * (1.15 - s * 0.17)
				else
					p0 = knot(s - 4)
					p1, z = p0 + ((b - a).Unit + side * (s == 6 and 1 or -1)).Unit * far * 0.26, w * 0.45
				end
				for j, r in q do
					local wide = z * (j == 1 and 1 or 0.45)
					r.Size = V(wide, wide * 0.5, (p1 - p0).Magnitude + wide * 0.7)
					r.CFrame = CFrame.lookAt((p0 + p1) / 2, p1 + V(0, 0.0001, 0), see) + see * j * 0.1
				end
			end
		end
	end

	------------------------------------------------------------------ R
	function scenes.VioletErasure(c)
		CameraRig.Cap = SHAKE -- also for the blast an awakened hero brings along
		local small, home = c.S, c.pos
		local p, S = begin(c, 2.3)
		local hit, last = c.data.HitAt, c.data.Duration
		local ORDER, TWIN, FUSE, SNAP, CHASE = 1.1, 2.4, 3.7, 4.15, 4.6 -- where a shot ends
		local STILL = FUSE - 0.26 -- everything stops
		local GO = SNAP + 0.17 -- the fingers go out, and it flies

		-- The first three shots stand where the houses are out of the picture, in front of a curtain of night. From the
		-- launch on he is where the ball is, and the sphere flies the lane the server erases.
		local G = V(0, FLOOR, clamp(home.Z, 6, 22))
		local HOVER = 2.1 -- too high for the aura of an awakened hero: it stays on the street
		local mid = G + V(0, OrbHero.STAND * S + HOVER, 0)
		local hide = bricks(c)
		hide(function() return true end)
		local g = gear(c)
		local red, blue, violet, fork = crimson(c), azure(c), erasure(c), forks(c, 9)
		red(); blue(); violet()

		-- painted flat, or the lamps of the street would shine on it
		local cloth = inked(c, "MageNight", nil, NIGHT, 1)
		local dye = cloth:FindFirstChildOfClass("Highlight") :: Highlight
		local curtain = {}
		for i = 1, 4 do curtain[i] = solid(cloth, "box", NIGHT, 1) end
		curtain[1].Size, curtain[1].CFrame = V(150, 110, 1), CFrame.new(G + V(0, 40, -15))
		curtain[2].Size, curtain[2].CFrame = V(150, 0.2, 60), CFrame.new(G + V(0, 0.2, 14))
		local function wings() -- in front of the lamps on both pavements
			for i = -1, 1, 2 do
				local q = curtain[i == 1 and 4 or 3]
				q.Size, q.CFrame = V(1, 110, 21), CFrame.new(G + V(i * 19, 40, -4.5))
			end
		end
		wings()
		local function night(k: number)
			dye.FillTransparency = 1 - k
			for _, q in curtain do q.Transparency = math.min(0.98, 1 - k) end
		end
		-- dust of stars and flakes of ink. They run on the clock of the scene: slow when it is slow, still when it stands still
		local sky, flakes = {} :: { any }, inked(c, "MageInkMotes", VIOLET, INK, 0.1)
		for i = 1, 70 do
			local ink = i % 5 == 0
			local z = rng:NextNumber(-13, 4)
			sky[i] = { p = keep(c, solid(ink and flakes or FX.Folder, ink and "box" or "ball", i % 3 == 0 and LILAC or PALE)), x = rng:NextNumber(-22, 22), y = rng:NextNumber(0, 26), z = z,
				size = ink and rng:NextNumber(0.2, 0.42) or rng:NextNumber(0.06, 0.17), up = rng:NextNumber(0.5, 1.8), ink = ink }
		end
		local function stars(w: number, k: number)
			for i, q in sky do
				if k < 0.03 or q.z > -4 and abs(q.x) < 3 then q.p.CFrame = AWAY continue end
				local tw = q.ink and 1 or 0.65 + 0.35 * sin(w * 5 + i * 2.3)
				q.p.Size = (q.ink and V(1, 0.25, 1.4) or Vector3.one) * q.size * k * tw
				q.p.CFrame = CFrame.new(G + V(q.x + 0.5 * sin(w + i), (q.y + w * q.up * 2) % 26 - 1, q.z)) * A(w + i, i, w * 0.7)
			end
		end

		-- hands folded in front of his chest, fingers up
		local SIGN_R = CFrame.new(0.13, -1, -1.2) * A(pi / 2, 0, 0) * A(0, 0.12, 0) * A(0, 0, pi / 2)
		local SIGN_L = CFrame.new(-0.13, -1, -1.2) * A(pi / 2, 0, 0) * A(0, -0.12, 0) * A(0, 0, -pi / 2)
		local ELBOW = V(0.34, -0.2, 0.05)
		local w = 0 -- the clock of the scene: it runs slower than the real one, or not at all
		local function float(dt: number, rate: number, lift: number)
			w += dt * rate
			local y = HOVER * lift + 0.14 * sin(w * 2.6) * lift
			p.cf = body(G, pi, S, y, rad(3))
			p.rf, p.lf = reach(0.34, -1.42, 0.12, 24), reach(-0.34, -1.34, 0.3, 40)
			g.fold, g.bend = true, ELBOW
			p.rh, p.lh = SIGN_R, SIGN_L
		end

		-- 1. the light goes out over the street, and he leaves the ground
		FX.Mood(hex("D9D6F2"), -0.22, 0.45, 0.05)
		FX.Sound("void", 0.6, 1.3, 1)
		run(c, ORDER, function(k, dt, t)
			local e = smooth(seg(k, 0, 0.6))
			float(dt, 1, e)
			local close = smooth(seg(k, 0.12, 0.62))
			local swing = V(0.55, -0.2, 0.25) * (1 - close)
			p.rh, p.lh = SIGN_R + swing, SIGN_L + V(-swing.X, swing.Y, swing.Z)
			face(p, "Open", "Smirk")
			night(smooth(seg(k, 0.12, 0.7)))
			stars(w, smooth(seg(k, 0.4, 0.8)))
			breeze(c, dt, 0.055, 0.05 * sin(t * 6))
			if c.once("lift") then
				for i = 0, 1 do hoop(G + V(0, 0.5 + i * 0.1, 0), 1.5, 11 - i * 3, i == 0 and DUSK or LILAC, 0.7) end
				FX.Sound("wind", 0.7, 0.8, 1)
			end
			if close >= 1 and c.once("sign") then
				local at = (p.cf * CFrame.new(V(0, -0.5, -1.5) * S)).Position
				hoop(toLens(at), 0.6, 7, LILAC, 0.5, DUSK, true); spark(at, 2.6, PALE, DUSK)
				FX.Sound("chime", 0.6, 1.2); FX.Sound("sub", 1, 0.9)
			end
			cam(mid + V(0.9 * (1 - k), lerp(-2.4, -0.5, smooth(k)), lerp(14, 11.6, smooth(k))), mid + V(0, 0.75, 0), 42, lerp(-4, 0, k))
		end)
		night(1)

		-- 2. crimson on one side of him, azure on the other
		local FAR, WIDE = 9, 7.4 -- how far out they hang, and how large they are
		local streams = inked(c, "MageStreams", INK)
		local lines: { any } = {}
		for i = 1, 6 do
			local warm = i % 2 == 1
			lines[i] = { warm = warm, draw = ribbon(streams, 14, warm and { { BLOOD, 1 }, { RED, 0.7 }, { hex("FFD9D2"), 0.25 } } or { { DEEP, 1 }, { BLUE, 0.7 }, { FOAM, 0.28 } }), n = (i - 1) // 2 }
		end
		local function tableau(x: number, d: number, dy: number, dz: number, flow: number)
			local rAt, bAt = mid + V(-x, dy, dz), mid + V(x, dy, dz)
			red(rAt, d, w * 1.7); blue(bAt, d, w)
			for _, q in lines do -- out of a sphere, over the shoulders, and down to the folded hands
				local s = q.warm and -1 or 1
				local from = q.warm and rAt or bAt
				local peak = mid + V(s * 1.6, 2.7 + q.n * 0.85, -1.4 + q.n * 0.6)
				local goal = mid + V(-s * (3.4 + q.n * 1.5), 1.1 - q.n * 1.5, 1.4)
				local u0 = (w * 0.9 + q.n * 0.33) % 1
				q.draw(flow > 0.02 and function(u: number): Vector3
					local a, b = from:Lerp(peak, u), peak:Lerp(goal, u)
					return a:Lerp(b, u) + V(0, 0.35 * sin(u * 9 - w * 6 + q.n * 2), 0)
				end or nil, math.max(0.12, u0 * 1.4 - 0.62), math.min(1, 0.12 + u0 * 1.4), 0.62 * flow)
			end
			return rAt, bAt
		end
		local eye2 = V(0, 0.1, 19.4)
		cam(mid + eye2 - V(0, 0, 5), mid, 48, 0)
		FX.Sound("charge", 0.55, 1.2); FX.Sound("fireBlast", 0.6, 0.9); FX.Sound("void", 0.5, 1.2, 1.3)
		run(c, TWIN, function(k, dt, t)
			local come = out(seg(k, 0, 0.3), 4)
			float(dt, lerp(1.3, 0.34, smooth(seg(k, 0, 0.28))), 1) -- they burst out at full speed, then time thickens
			p.fold = out(seg(k, 0.02, 0.24)) -- the wind of it lifts the blindfold
			face(p, "Open", "Smirk")
			stars(w, 1)
			local rAt, bAt = tableau(FAR, WIDE * come, 0.2, 0, smooth(seg(k, 0.25, 0.5)))
			if c.once("twins") then
				FX.Shake(0.8)
				hoop(toLens(rAt), 2, 9, ROSE, 0.5, RED_INK, true); hoop(toLens(bAt), 9, 2.5, FOAM, 0.55, BLUE_INK, true)
			end
			if k > 0.2 and c.once("eyes") then
				for s = -1, 1, 2 do spark((p.cf * CFrame.new(V(s * 0.33, 0.2, -1.25) * S)).Position, 1.5, FOAM, BLUE_INK) end
				FX.Sound("chime", 0.45, 1)
			end
			if every(t, dt, 2.5) and k > 0.3 then hoop(toLens(bAt - V(0, 0, 1)), 8, 4.6, FOAM, 0.6, nil, true) end
			breeze(c, dt, 0.035, 0.03 * sin(w * 9))
			local back = out(seg(k, 0, 0.35))
			cam(mid + eye2 - V(0, 0, 5 * (1 - back) + 2.6 * smooth(seg(k, 0.3, 1))), mid, 48, 0)
		end)

		-- 3. slower still. They slide into each other in front of him, ring through ring
		local MEET = V(0, -2.9, 3.2)
		local rims = { solid(inked(c, "MageRingRed", RED_INK), "ring", RED), solid(inked(c, "MageRingBlue", BLUE_INK), "ring", BLUE) }
		local lens = keep(c, solid(FX.Folder, "ball", LILAC, 0.35))
		FX.Sound("sub", 0.5, 1.2); FX.Sound("wind", 0.45, 1, 1)
		run(c, STILL, function(k, dt, t)
			float(dt, lerp(0.34, 0.2, k), 1)
			p.fold = 1
			face(p, "Open", "Smirk")
			stars(w, 1)
			local come = smooth(seg(k, 0, 0.62))
			local fall = inn(seg(k, 0.8, 1), 2.4) -- and then all of it falls into one point
			local x, d = lerp(FAR, 1.75, come) * (1 - fall), lerp(WIDE, 4.7, come) * (1 - fall)
			local rAt, bAt = tableau(x, d, MEET.Y * smooth(seg(k, 0, 0.42)), MEET.Z * come, 1 - smooth(seg(k, 0.1, 0.5)))
			local touch = seg(k, 0.4, 0.62) -- how far they overlap
			local core = mid + MEET
			for i, q in rims do
				local at = i == 1 and rAt or bAt
				local r = d * 0.57 * lerp(1.25, 1, come)
				q.Size = V(2 * r, 2.4, 2 * r)
				q.CFrame = come > 0.15 and fall < 0.96 and toLens(at + lensFrom(at) * d * 0.62) * A(0, w * (i == 1 and 6 or -4), 0) or AWAY
			end
			local over = clamp(d * 0.5 - x, 0, d)
			lens.Size = V(math.max(0.05, over * 1.7), math.max(0.05, d * 0.66 * touch), 1)
			lens.CFrame = touch > 0 and fall < 0.96 and CFrame.new(core + V(0, 0, d * 0.56)) or AWAY
			local seed = floor(t * 13)
			for i = 1, 9 do
				if touch < 0.15 or fall > 0.75 or (seed + i) % 4 == 0 then fork(i) continue end
				local a = i / 9 * pi * 2 + sin(seed * 1.9 + i) * 0.5
				local far = (2.4 + 3 * abs(sin(seed * 2.7 + i * 1.3))) * (0.5 + 0.5 * touch) * (1 - fall)
				local from = core + V(0, 0, d * 0.62)
				fork(i, from + V(cos(a), sin(a), 0) * 0.5, from + V(cos(a) * far, sin(a) * far * 0.85, 0.4), 0.22, seed + i)
			end
			if touch > 0 and fall == 0 and every(t, dt, 6) then -- space gives way round it
				hoop(toLens(core + V(0, 0, 3.6)), 2, 11, floor(t * 6) % 2 == 0 and LILAC or DUSK, 0.6, nil, true)
				FX.Sound("zap", 0.6 + 0.3 * k, 0.6)
			end
			if touch > 0 then FX.Shake(0.55 * touch * (1 - fall)) end
			if touch > 0 and c.once("touch") then FX.Sound("thunder", 0.6, 0.9); FX.Sound("charge", 0.45, 1.2) end
			if fall > 0 and c.once("fall") then
				FX.Sound("void", 1.3, 1.2, 0.3)
				hoop(toLens(core + V(0, 0, 2)), 13, 0.6, LILAC, STILL - t + 0.02, DUSK, true)
			end
			breeze(c, dt, 0.03 * (1 - fall), 0.02 * sin(w * 9))
			cam(mid + eye2 - V(0, 0, lerp(2.6, 4.4, smooth(k))) + V(0, 0.5 * come, 0), mid + V(0, -0.7 * come, 0), lerp(48, 45, k), 0)
		end)
		-- nothing moves, nothing sounds. One point of light
		red(); blue()
		for i = 1, 9 do fork(i) end
		for _, q in lines do q.draw() end
		rims[1].CFrame, rims[2].CFrame, lens.CFrame = AWAY, AWAY, AWAY
		CameraRig.Trauma = 0
		local point = keep(c, solid(inked(c, "MagePoint", VIOLET), "ball", PALE))
		point.Size, point.CFrame = Vector3.one * 0.55, CFrame.new(mid + MEET)
		run(c, FUSE, function(_, dt) float(dt, 0, 1) end)
		point.CFrame = AWAY

		-- 4. and it is violet. One frame of ink, then he is under it
		local eye4, look4 = mid + V(-1.4, -4, 20.5), mid + V(0, 4.1, 0)
		cam(eye4, look4, 58, 4) -- cut before the picture hangs
		local blot = inked(c, "MageBlot", nil, INK, 0)
		local spokes: { any } = {}
		local bang = mid + V(0, 1.5, 0)
		if not GuiService.ReducedMotionEnabled then
			dye.FillColor = PALE
			curtain[3].CFrame, curtain[4].CFrame = AWAY, AWAY -- the spikes run past them
			for i = 1, 26 do
				local a = i / 26 * pi * 2 + rng:NextNumber(-0.08, 0.08)
				local long = rng:NextNumber(20, 30)
				local q = solid(blot, "spike", INK)
				q.Size = V(rng:NextNumber(1.6, 4), long, 0.4)
				q.CFrame = CFrame.new(G.X, bang.Y, G.Z - 13) * A(0, 0, a) * CFrame.new(0, -(8 + long / 2), 0)
				spokes[i] = q
			end
		end
		CameraRig.Hit(1.2); FX.ImpactFrame(LILAC, 0.5); FX.Shake(1.2)
		FX.Sound("energyBlast", 0.6, 1.7); FX.Sound("blastBig", 0.8, 1.4); FX.Sound("sub", 0.6, 1.5)
		local above = mid + V(0, 8.2, -0.5)
		run(c, SNAP, function(k, dt, t)
			float(dt, 1.4, 1)
			face(p, "Open", "Grin")
			if t > FUSE + 0.12 and c.once("dark") then
				dye.FillColor = NIGHT
				wings()
				for _, q in spokes do q:Destroy() end
				for i = 0, 2 do hoop(toLens(above - V(0, 0, 2 + i * 0.3)), 3, 19 - i * 4, i == 0 and DUSK or i == 1 and VIOLET or PALE, 0.42 - i * 0.05, i == 0 and INK or nil, true) end
			end
			stars(w, 1)
			local e = out(seg(k, 0, 0.55), 4)
			violet((mid + MEET):Lerp(above, e), lerp(1, 8.2, e), w, out(seg(k, 0.15, 0.7)))
			breeze(c, dt, 0.09, 0.08 * sin(t * 23))
			FX.Shake(0.5)
			cam(eye4 + V(0.6 * k, 0, -1.2 * k), look4, 58, 4 - 3 * k)
		end)

		-- The street again. Two fingers, and it is on its way
		local target = V(BOSS.X, FLOOR + 9, BOSS.Z + 5)
		local flat = V(target.X - home.X, 0, target.Z - home.Z)
		local fwd = flat.Magnitude > 1 and flat.Unit or V(0, 0, -1)
		local side = V(-fwd.Z, 0, fwd.X) * (home.X > 0 and -1 or 1) -- the side of the lane with more room for a lens
		local yaw = math.atan2(-fwd.X, -fwd.Z)
		for _, q in curtain do q.CFrame = AWAY end
		for _, a in c.crew do a.motion.shown = nil end -- he does not turn round in the picture: it is a cut
		c.rig.swayFrom = nil
		stars(0, 0)
		hide(function(at: Vector3): boolean -- what stands round him, or between him and the lens
			local d = at - home
			return d:Dot(fwd) < 11 and d:Dot(side) > -7
		end)
		FX.Mood(hex("C3B4F0"), -0.42, 0, -0.1)
		local hand = home + V(0, OrbHero.STAND * S + 1.4, 0)
		local start = hand + fwd * 8.2
		local eyeS, lookS = home + side * 15.5 + fwd * 1 + V(0, 3.1, 0), hand + fwd * 4.4 + V(0, 0.1, 0)
		cam(eyeS, lookS, 54, -5)
		local function thrust(e: number, lift: number)
			p.cf = body(home - fwd * 0.5 * (1 - e) + fwd * 0.5 * e, yaw, S, 1.1 * lift, rad(lerp(7, -13, e)))
			p.rf, p.lf = reach(0.4, -1.42, lerp(0.1, 0.55, e), 25), reach(-0.4, -1.42, lerp(0.1, -0.35, e), 10)
			p.rh, p.lh = CFrame.new(V(0.75, 0.15, -0.72):Lerp(V(0.38, 0.12, -1.95), e)), reach(-1.25, -0.35, 0.25 + 0.3 * e)
			g.fold, g.two, p.point = false, true, true
			g.bend = V(0.2, -0.22, 0.12) * (1 - e)
		end
		local LAND = 13.5
		local function flight(t: number): (Vector3, number)
			local e = seg(t, GO, hit)
			local k = 0.45 * e + 0.55 * e * e
			local d = lerp(7.6, LAND, k)
			local at = start:Lerp(target, k)
			return V(at.X, math.max(at.Y, FLOOR + d * 0.46), at.Z), d
		end
		-- what it leaves of the road: a band of nothing with bright edges, and splinters standing along both sides
		local groove = inked(c, "MageCorridor", INK, VIOLET, 0.35)
		local band = { solid(groove, "box", DUSK), keep(c, solid(FX.Folder, "box", LILAC)), keep(c, solid(FX.Folder, "box", PALE)) }
		local shards: { any } = {}
		for i = 1, 44 do shards[i] = { p = solid(groove, "spike", i % 3 == 0 and LILAC or i % 3 == 1 and VIOLET or DUSK), u = 0.16 + (i // 2) / 26, s = i % 2 == 0 and 1 or -1, h = rng:NextNumber(2.2, 5.4), lean = rng:NextNumber(0.35, 0.75) } end
		local road = V(target.X - home.X, 0, target.Z - home.Z)
		local ground0 = V(home.X, FLOOR, home.Z) + fwd * 3
		local whole = math.max(1, road.Magnitude - 3)
		local function corridor(head: number, fade: number, t: number)
			local len = clamp(head, 0, 1) * whole
			for i, q in band do
				local wide = ({ 13, 10.4, 5.2 })[i] * fade * (1 + 0.04 * sin(t * 31 + i))
				q.Size = V(math.max(0.05, wide), 0.08, math.max(0.05, len))
				q.CFrame = len > 0.5 and fade > 0.03 and CFrame.lookAt(ground0 + fwd * len / 2, ground0 + fwd * len) + V(0, 0.1 + i * 0.07, 0) or AWAY
			end
			for i, q in shards do
				local grow = out(seg(head * whole - q.u * whole, 0, 7)) * fade
				if grow < 0.04 then q.p.CFrame = AWAY continue end
				local across = V(-fwd.Z, 0, fwd.X) * q.s
				local at = ground0 + fwd * q.u * whole + across * 6.4
				q.p.Size = V(1.5, q.h * grow, 1.5)
				q.p.CFrame = CFrame.lookAt(at, at + across) * A(-q.lean, 0, 0) * CFrame.new(0, q.h * grow * 0.4, 0)
			end
		end
		corridor(0, 0, 0)
		run(c, CHASE, function(_, dt, t)
			w += dt * 1.6
			local e = out(seg(t, GO - 0.03, GO + 0.09), 4)
			thrust(e, 1)
			face(p, "Open", t > GO and "Open" or "Grin")
			breeze(c, dt, 0.1, 0.05 * sin(t * 25))
			local at, d = flight(t)
			violet(at, d, w, 1)
			corridor((at - ground0):Dot(fwd) / whole, seg(t, GO, GO + 0.1), t)
			if t >= GO and c.once("snap") then
				local tip = hand + fwd * 5
				local plane = CFrame.lookAt(tip, tip + fwd) * A(pi / 2, 0, 0)
				CameraRig.Hit(1); FX.Shake(1.3)
				hoop(plane, 1.5, 15, LILAC, 0.45, INK); hoop(plane * CFrame.new(0, 1.2, 0), 1, 10, PALE, 0.36, nil, true)
				hoop(home + V(0, 0.35, 0), 2, 18, VIOLET, 0.5, INK); spark(tip, 6, PALE, INK)
				FX.Puffs(home - side * 5 + V(0, 0.5, 0), 6, 7, 1.1, hex("8F7BB8"), 0.5, 1.4); FX.Rubble(home + fwd * 4 + V(0, 0.1, 0), 7, 11, ROAD)
				FX.SpeedLines(0.35, LILAC)
				FX.Sound("tick", 1, 1.6); FX.Sound("blastBig", 0.9, 1.5); FX.Sound("lunge", 0.45, 1.6); FX.Sound("sub", 0.7, 1.3)
			end
			local go = seg(t, GO, CHASE)
			cam(eyeS + V(0, 0, 0) - fwd * 1.5 * go, lookS + fwd * 5 * go * go, 54 + 6 * go, -5 + 3 * go)
		end)

		-- 5. down the road, and there is no road any more
		local function wide5(at: Vector3): (Vector3, Vector3)
			local eye = at - fwd * 23 + side * 13 + V(0, 9.5, 0)
			return V(clamp(eye.X, -23, 23), math.max(eye.Y, FLOOR + 9), eye.Z), at + fwd * 5 + V(0, -2.2, 0)
		end
		local WAKE = 10 * 10
		local function erased(front: number): (Vector3) -> boolean -- as wide as the lane the server clears
			return function(at: Vector3): boolean
				local d = at - home
				local along = d:Dot(fwd)
				return along < front and (d - fwd * along).Magnitude ^ 2 < WAKE + 30 or along < 4 and d:Dot(side) > -7
			end
		end
		local at5 = flight(CHASE)
		local e5, l5 = wide5(at5)
		cam(e5, l5, 66, 4)
		FX.SpeedLines(hit - CHASE, LILAC)
		run(c, hit, function(k, dt, t)
			w += dt * 1.6
			thrust(1, 1)
			local at, d = flight(t)
			violet(at, d, w, 1)
			corridor((at - ground0):Dot(fwd) / whole, 1, t)
			hide(erased((at - home):Dot(fwd) + d * 0.4))
			local foot = V(at.X, FLOOR + 0.4, at.Z)
			if every(t, dt, 11) then
				local plane = CFrame.lookAt(at, at + fwd) * A(pi / 2, 0, 0)
				local n = floor(t * 11)
				hoop(plane, d * 0.55, d * 1.05, n % 2 == 0 and PALE or VIOLET, 0.4, INK, true)
				hoop(foot, 4, 13, n % 2 == 0 and LILAC or DUSK, 0.35)
				FX.Rubble(foot + fwd * 3, 4, 13, n % 2 == 0 and ROAD or DUSK)
				for s = -1, 1, 2 do FX.Puffs(foot + side * s * 9, 2, 4, 1.1, hex("8F7BB8"), 0.42, 2.2) end
				FX.Sound("rock", 0.7 + 0.2 * k, 0.8)
			end
			FX.Shake(0.7 + 0.4 * k)
			local eye, look = wide5(at)
			cam(eye, look, 66 + 4 * k, 4 - 3 * k)
		end)

		local N = V(BOSS.X, FLOOR, BOSS.Z + 6)
		local core = V(BOSS.X, FLOOR + 10, BOSS.Z + 4)
		violet()
		hide()
		CameraRig.Hit(1.3); FX.ImpactFrame(LILAC, 0.5); FX.Flash(LILAC, 0.28, 0.25); FX.Shake(SHAKE); FX.Mood(hex("A88CF0"), -0.1, 0.3, 0)
		FX.Sound("energyBlast", 0.5, 1.9); FX.Sound("blastBig", 0.6, 1.9); FX.Sound("sub", 0.45, 1.6)
		FX.Burst(core, "spark", 40, PALE, VIOLET, 75, 2, 0.7); FX.Rubble(N + V(0, 0.1, 3), 12, 20, ROAD); FX.Rubble(N + V(0, 0.1, 3), 8, 26, DUSK)
		FX.Puffs(N + V(0, 0.6, 2), 14, 26, 2.4, hex("A793CC"), 0.65, 3)
		local dome = inked(c, "MageBlast", INK, VIOLET, 0.3)
		local shell, veil, white = solid(dome, "ball", VIOLET), keep(c, solid(FX.Folder, "ball", LILAC, 0.6)), keep(c, solid(FX.Folder, "ball", PALE))
		local crown: { any } = {}
		for i = 1, 22 do crown[i] = { p = solid(dome, "spike", i % 3 == 0 and PALE or i % 3 == 1 and VIOLET or DUSK), dir = spread(22, i), long = rng:NextNumber(0.7, 1.25) } end
		local e6, l6 = wide5(target)
		watch(c, function(_, t)
			local T = t - hit
			w += 0.02
			-- swells, bites into itself, and is gone
			local swell, sink = out(seg(T, 0, 0.2), 4), inn(seg(T, 0.2, 0.52), 2)
			local r = 13 * swell * (1 - sink)
			local see = lensFrom(core)
			shell.Size, shell.CFrame = Vector3.one * math.max(0.05, r * 2), r > 0.1 and CFrame.new(core) or AWAY
			veil.Size, veil.CFrame = Vector3.one * math.max(0.05, r * 2.4), r > 0.1 and CFrame.new(core) or AWAY
			veil.Transparency = 0.55 + 0.4 * sink
			white.Size, white.CFrame = Vector3.one * math.max(0.05, r * 1.25), r > 0.1 and CFrame.new(core + see * r * 0.45) or AWAY
			for i, q in crown do
				local len = 13 * q.long * swell * (1 - sink)
				local d = (q.dir + V(0, 0.15, 0)).Unit
				q.p.Size = V(2.6 * (1 - sink) + 0.05, math.max(0.05, len), 2.6 * (1 - sink) + 0.05)
				q.p.CFrame = len > 0.2 and d:Dot(see) < 0.45 and CFrame.lookAt(core + d * (r * 0.8 + len * 0.45), core + d * 60) * A(-pi / 2, 0, 0) or AWAY
			end
			for i = 1, 6 do
				if T > (i - 1) * 0.055 and c.once("ring" .. i) then
					local color = i % 3 == 1 and PALE or i % 3 == 2 and VIOLET or LILAC
					hoop(N + V(0, 0.3 + i * 0.12, 0), 5, 44 - i * 4.5, color, 0.58, i == 1 and INK or nil)
					hoop(toLens(core + see * 15), 3, 27 - i * 2.6, i % 2 == 0 and DUSK or color, 0.5, i == 1 and INK or nil, true)
				end
			end
			corridor(1, 1 - smooth(seg(T, 0.12, 0.5)), t)
			-- he lets his hand sink; the blindfold is back where it belongs
			local calm = smooth(seg(T, 0.2, last - hit - 0.05))
			thrust(1 - calm, 1 - calm)
			p.scale = lerp(S, small, calm)
			p.cf = body(home, yaw, p.scale, 1.1 * (1 - calm), rad(-13 * (1 - calm)))
			p.fold = 1 - calm
			g.two, p.point = calm < 0.4, calm < 0.4
			face(p, "Open", "Smirk")
			local off = out(seg(T, 0, 0.3))
			local e = smooth(seg(T, 0.28, last - hit - 0.03))
			cam((e6 - fwd * 5 * off + V(0, 3 * off, 0)):Lerp(V(0, FLOOR + 61, 50), e), l6:Lerp(V(0, FLOOR, 4), e), lerp(70, 60, e), lerp(1, 0, e))
		end)
		p.fold = 0
	end

	return scenes
end
