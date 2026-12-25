--!strict
-- Orb Seekers. The Proud Royal Prince: VioletCrossBeam, PlantedEnergyMine and GoldenWideBeam.
-- His power is painted in flat tones with an ink rim: violet beams that cross like blades, glossy ringed mines, and
-- one faceted golden cannon as wide as the road. SmoothPlastic only, nothing glows by material.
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
local VIOLET, ORCHID, GRAPE, LILAC = hex("9B4DFF"), hex("B06CFF"), hex("4B1F8C"), hex("E3CCFF")
local GOLD, AMBER, CREAM = hex("FFD23A"), hex("F0A81E"), hex("FFF8CC")
local VIOLET_INK, GOLD_INK = hex("1A0A36"), hex("3A2206")
local GLOVE, SUIT, DUST, ROAD = hex("F2F2F2"), hex("1C1C22"), hex("E6DCC4"), hex("4A4650")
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
	-- box, ball (stretches), tube (along X); spike is a kit mesh standing up along +Y, ring one lying flat
	local function solid(m: Instance, shape: string, color: Color3): any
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

	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); lead < 1 moves the belly to the tail,
	-- profile = its own width along the line instead of a pointed leaf, above = how many layers lie under it already
	type Tones = { any }
	local BEAM: Tones, HEART: Tones = { { GRAPE, 1 }, { VIOLET, 0.76 } }, { { LILAC, 0.36 }, { WHITE, 0.17 } }
	local SPARKS: Tones, SHOCKS: Tones = { { ORCHID, 1 }, { WHITE, 0.5 } }, { { GOLD, 1 }, { WHITE, 0.5 } }
	local GALE: Tones = { { AMBER, 1 }, { GOLD, 0.74 }, { CREAM, 0.34 } }
	local function min01(x: number): number
		return clamp(x, 0, 1)
	end
	local function ribbon(m: Instance, n: number, set: { any }, profile: ((number) -> number)?, above: number?): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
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
					local z = w * (profile and profile((i - 0.5) / n) or math.max(0.05, sin(pi * ((i - 0.5) / n) ^ (lead or 1)) ^ 0.8))
					for j, q in r do
						local wide = z * set[j][2]
						local lift = flat * (j + (above or 0)) * (0.05 + w * 0.02)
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
	-- palmR / palmL = open white glove, fingers along -Z and palm up along +Y
	local function gear(c: any): any
		local rig = c.rig
		local self = { bendR = Vector3.zero, bendL = Vector3.zero, palmR = false, palmL = false }
		local arms: { [string]: any } = {}
		for _, s in { "R", "L" } do
			local e: any = { top = solid(rig.model, "tube", SUIT), low = solid(rig.model, "tube", SUIT), joint = solid(rig.model, "ball", SUIT), palm = {} }
			local side = s == "R" and 1 or -1
			local function add(size: Vector3, at: CFrame)
				table.insert(e.palm, { p = solid(rig.model, "ball", GLOVE), size = size, at = at })
			end
			add(V(0.52, 0.24, 0.52), CFrame.new(0, 0, 0))
			for i = -1, 2 do -- four fingers, spread and curling up a little
				add(V(0.15, 0.15, 0.4), CFrame.new((i - 0.5) * 0.145, 0.05, -0.3 - 0.04 * (1 - abs(i - 0.5))) * A(0.35, (0.5 - i) * 0.2, 0))
			end
			add(V(0.17, 0.17, 0.38), CFrame.new(side * 0.28, 0.06, -0.06) * A(0.35, -side * 0.9, 0))
			arms[s] = e
			for _, q in { e.top, e.low, e.joint } do keep(c, q) end
			for _, q in e.palm do keep(c, q.p) end
		end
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

	-- a jagged line of electricity between two points; it jumps to a new shape sixteen times a second
	local function jag(a: Vector3, b: Vector3, wild: number, seed: number, t: number): (number) -> Vector3
		local beat = floor(t * 16) * 7.3 + seed * 13.7
		return function(u: number): Vector3
			local w = wild * sin(u * pi) ^ 0.5
			return a:Lerp(b, u) + V(math.noise(u * 9.7, beat), math.noise(u * 9.7, beat, 5), math.noise(u * 9.7, beat, 9)) * 2.4 * w
		end
	end

	-- glossy spheres in three flat tones, the bright heart always turned to the lens, tilted hoops in orbit.
	-- one set shares its outlines, so any number of them costs four highlights
	type Paint = { ink: Color3, skin: Color3, pale: Color3, heart: Color3 }
	local VIOLETS: Paint = { ink = VIOLET_INK, skin = ORCHID, pale = LILAC, heart = WHITE }
	local GOLDS: Paint = { ink = GOLD_INK, skin = GOLD, pale = CREAM, heart = WHITE }
	local function globes(c: any, name: string, count: number, paint: Paint, hoops: number): (number, Vector3?, number?, number?) -> ()
		local shell, mid = inked(c, name, paint.ink, paint.skin, 0.4), inked(c, name, nil, paint.pale, 0.25)
		local core, orbit = inked(c, name, nil, paint.heart, 0.05), inked(c, name, paint.ink, paint.pale, 0.35)
		local list: { any } = {}
		for i = 1, count do
			local q: any = { skin = solid(shell, "ball", paint.skin), pale = solid(mid, "ball", paint.pale), heart = solid(core, "ball", paint.heart), glint = solid(core, "ball", WHITE), rings = {} }
			for j = 1, hoops do
				local r = solid(orbit, "ring", paint.pale)
				q.rings[j] = { p = r, base = r.Size }
			end
			list[i] = q
		end
		return function(i: number, at: Vector3?, d: number?, t: number?)
			local q = list[i]
			if not at or not d or not t or d < 0.05 then
				for _, p in { q.skin, q.pale, q.heart, q.glint } do p.CFrame = AWAY end
				for _, r in q.rings do r.p.CFrame = AWAY end
				return
			end
			local beat = 1 + 0.05 * sin(t * 23 + i)
			local look = CFrame.lookAt(at, at + lensFrom(at))
			q.skin.Size, q.skin.CFrame = Vector3.one * d, CFrame.new(at)
			q.pale.Size, q.pale.CFrame = V(0.66 * beat, 0.66 * beat, 0.24) * d, look * CFrame.new(0, 0, -0.40 * d)
			q.heart.Size, q.heart.CFrame = V(0.4 / beat, 0.4 / beat, 0.12) * d, look * CFrame.new(0, 0, -0.5 * d)
			q.glint.Size, q.glint.CFrame = V(0.17, 0.1, 0.08) * d, look * CFrame.new(-0.27 * d, 0.31 * d, -0.33 * d) * A(0, 0, 0.7)
			for j, r in q.rings do
				local w = d * (0.6 + 0.08 * j)
				r.p.Size = V(r.base.X * w, 0.06 * d, r.base.Z * w)
				r.p.CFrame = CFrame.new(at) * A(0, t * (j % 2 == 0 and -3 or 4) + i * 2, 0) * A(0.42 + 0.5 * (j - 1), 0, j % 2 == 0 and -0.75 or 0.5) * A(0, t * 9, 0)
			end
		end
	end

	-- a comic-book star of blades, flat against the picture: r = how far the long ones reach, k = 0..1 of its life
	local function shockStar(c: any, name: string, ink: Color3, tones: { Color3 }, points: number): (Vector3?, number?, number?) -> ()
		local layers: { any } = {}
		for j, color in tones do
			local m = inked(c, name, j == 1 and ink or nil, color, 0.2)
			local blades: { any } = {}
			for i = 1, points do blades[i] = solid(m, "spike", color) end
			layers[j] = { blades = blades, heart = solid(m, "ball", color), size = ({ 1, 0.7, 0.42 })[j] }
		end
		return function(at: Vector3?, r: number?, k: number?)
			local live = at and r and k and k < 1
			local grow, thin = live and out(seg(k :: number, 0, 0.35), 4) or 0, live and 1 - inn(seg(k :: number, 0.3, 1), 2) or 0
			for j, l in layers do
				if not live or thin < 0.03 then
					l.heart.CFrame = AWAY
					for _, q in l.blades do q.CFrame = AWAY end
					continue
				end
				local look = CFrame.lookAt(at :: Vector3, (at :: Vector3) + lensFrom(at :: Vector3)) * CFrame.new(0, 0, -0.5 * j) * A(0, 0, 0.35 * grow)
				local s = (r :: number) * l.size * grow
				l.heart.Size, l.heart.CFrame = V(0.86 * s * thin, 0.86 * s * thin, 0.3), look
				for i, q in l.blades do
					local len = s * (i % 2 == 0 and 0.62 or 1) * (0.7 + 0.3 * thin)
					q.Size, q.CFrame = V(s * 0.3 * thin, len, 0.3), look * A(0, 0, i / points * pi * 2) * CFrame.new(0, len * 0.5, 0)
				end
			end
		end
	end

	-- chips of street that come loose and hang in the draught
	local function chips(c: any, count: number, ink: Color3): (Vector3?, number?, number?, number?) -> ()
		local m = inked(c, "PrinceChips", ink)
		local list: { any } = {}
		for i = 1, count do
			local a, d = i * 2.4, rng:NextNumber(3.4, 7.5)
			local x, z = cos(a) * d, sin(a) * d
			z = abs(z) * (abs(x) < 4.6 and 1 or 0.6) + 0.6 -- behind him, never between his face and the lens
			list[i] = { p = solid(m, "box", i % 3 == 0 and hex("B8AFC0") or hex("8C8698")), at = V(x, 0, z), s = rng:NextNumber(0.3, 0.8), h = rng:NextNumber(1.4, 5.5), spin = rng:NextNumber(2, 5) }
		end
		return function(at: Vector3?, up: number?, wide: number?, t: number?)
			for i, q in list do
				if not at or not up or not wide or not t or up <= 0.01 then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.75, 1.2) * q.s * math.min(1, up * 5)
				q.p.CFrame = CFrame.new(at + q.at * wide + V(0, 0.1 + q.h * up + 0.14 * sin(t * 9 + i), 0)) * A(t * q.spin, i, t * q.spin * 0.7)
			end
		end
	end

	------------------------------------------------------------------ how he stands
	-- arms folded over the breastplate, chin up
	local FOLD_R, FOLD_L = reach(-0.42, -0.4, -1.2, 0, 90, 0), reach(0.42, -0.56, -1.16, 0, -90, 0)
	local FOLD_BR, FOLD_BL = V(0.92, -0.3, -0.25), V(0.92, -0.32, -0.2)
	-- an open hand held up against somebody: fingers to the sky, palm to the front
	local HALT = CFrame.fromMatrix(Vector3.zero, V(-1, 0, 0), V(0, 0, -1), V(0, -1, 0))
	local function fold(p: any, g: any, k: number, fromR: CFrame, fromL: CFrame, bendR: Vector3, bendL: Vector3)
		-- the hands go round the chest and not through it
		local round = V(0, 0, -0.55) * sin(k * pi)
		p.rh, p.lh = fromR:Lerp(FOLD_R, k) + round, fromL:Lerp(FOLD_L, k) + round
		g.bendR, g.bendL = bendR:Lerp(FOLD_BR, k), bendL:Lerp(FOLD_BL, k)
	end
	local PUSH_R, PUSH_L = CFrame.new(0.33, -0.02, -1.95) * HALT * A(0, 0, -0.2), CFrame.new(-0.33, -0.02, -1.95) * HALT * A(0, 0, 0.2)

	------------------------------------------------------------------ Q: two beams, one cross
	local function level(u: number): number -- the same width all along, a point at the head
		return math.min(1, (1 - u) * 7 + 0.04) * math.min(1, 0.35 + u * 9)
	end
	function scenes.VioletCrossBeam(c)
		local p, S, pos = begin(c)
		local home, ball = pos, c.data.BallPosition
		pos = stand(c, 22, -2, 32)
		local hit, last = c.data.HitAt, c.data.Duration
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local clear = clearing(c, pos.Z - 22)
		clear(true)
		local orb = globes(c, "PrinceCharge", 1, VIOLETS, 2)
		local arcs = inked(c, "PrinceArcs", VIOLET_INK, LILAC, 0.2)
		local sparks = {}
		for i = 1, 4 do sparks[i] = ribbon(arcs, 6, SPARKS) end
		local function crackle(at: Vector3?, r: number, t: number)
			for i, draw in sparks do
				if not at then draw() continue end
				local a, b = i * 1.57 + floor(t * 16) * 1.9, i * 2.1 + floor(t * 16) * 2.7
				local dir = V(cos(a) * cos(b), sin(b), sin(a) * cos(b))
				draw(jag(at + dir * r * 0.45, at + dir * r * 0.95, r * 0.2, i, t), 0, 1, 0.1 + r * 0.03)
			end
		end
		-- where the server crosses them
		local M = V(ball.X, 0, ball.Z):Lerp(V(BOSS.X, 0, BOSS.Z + 5), 0.5) + V(0, FLOOR + 4.4, 0)
		local wing = lerp(pos.Z, M.Z, 0.42)
		local bend = { V(clamp(ball.X + 9, -29, 29), FLOOR + 4.4, wing), V(clamp(ball.X - 9, -29, 29), FLOOR + 4.4, wing) }

		-- 1. arms unfold, down into the stance, everything into the hip
		local HIP_R, HIP_L = CFrame.new(1.34, -0.68, -0.28) * A(0, 0.3, 0.5), CFrame.new(0.72, -0.34, -1.24) * A(0.2, -1.2, -0.6)
		local HIP_BR, HIP_BL = V(0.42, 0.12, 0.42), V(0.3, -0.42, -0.42)
		local yaw0 = -0.62
		local eye1, look1 = pos + mid + V(6.2, 0.9, -12.6), pos + mid + V(0.5, 0.75, -0.2)
		FX.Mood(hex("A878FF"), -0.1, 0.35, -0.1)
		run(c, 0.6, function(k, dt, t)
			local e = smooth(seg(k, 0.12, 0.55))
			face(p, "Open", k > 0.6 and "Grin" or "Smirk")
			local lean = rad(-10 * e)
			local j = V(sin(t * 61), 0, cos(t * 53)) * 0.03 * e
			p.cf = body(pos + j, lerp(-0.35, yaw0, e), S, -0.34 * S * e, lean)
			plant(p, 0.42 + 0.3 * e, 0.3 * e, 0.34 * e, lean)
			g.palmR, g.palmL = e > 0.3, e > 0.3
			fold(p, g, 1 - e, HIP_R, HIP_L, HIP_BR, HIP_BL)
			breeze(c, dt, 0.05 * e, 0.05 * sin(t * 24))
			local at: Vector3 = p.cf * (V(1.2, -0.52, -0.92) * S)
			local d = 2.1 * out(seg(k, 0.42, 1), 2)
			orb(1, d > 0.05 and at or nil, d, t)
			crackle(d > 0.5 and at or nil, d, t)
			if c.once("in") then FX.Sound("charge", 1.1, 1.1) end
			if k > 0.4 and every(t, dt, 9) then hoop(toLens(at), 3.4, 0.6, floor(t * 9) % 2 == 0 and LILAC or ORCHID, 0.22, nil, true); FX.Shake(0.2 + 0.4 * k) end
			cam(eye1 + V(-0.4, 0, 1.5) * k, look1, lerp(48, 45, k), lerp(4, 1, k))
		end)

		-- 2. both palms out; the beams swing wide and shut on the same point
		local m = inked(c, "PrinceBeam", VIOLET_INK, VIOLET, 0.75)
		local hot = inked(c, "PrinceBeamHeart", nil, WHITE, 0.1)
		local beams: { any } = {}
		for s = 1, 2 do beams[s] = { skin = ribbon(m, 26, BEAM, level), heart = ribbon(hot, 26, HEART, level, 2) } end
		local through = { skin = ribbon(m, 12, BEAM, level), heart = ribbon(hot, 12, HEART, level, 2) }
		local star = shockStar(c, "PrinceStar", VIOLET_INK, { GRAPE, ORCHID, WHITE }, 14)
		local muzzle = pos + mid + V(0, 0, -2.6 * S)
		local function lane(s: number): (number) -> Vector3
			local B = bend[s]
			local E = M + (M - B) * 0.75
			return function(u: number): Vector3
				if u < 0.36 then return muzzle:Lerp(B, u / 0.36) end
				if u < 0.74 then return B:Lerp(M, (u - 0.36) / 0.38) end
				return M:Lerp(E, (u - 0.74) / 0.26)
			end
		end
		local lanes = { lane(1), lane(2) }
		local eye2, look2 = V(pos.X * 0.7 + 9, FLOOR + 19, pos.Z + 17), V(M.X * 0.7 + pos.X * 0.3, FLOOR + 3, lerp(pos.Z, M.Z, 0.62))
		run(c, hit, function(k, dt, t)
			local go = out(seg(k, 0, 0.24), 4)
			face(p, "Open", "Open")
			local lean = rad(lerp(-10, -20, go))
			local kick = 0.12 * sin(t * 50) * seg(k, 0.2, 0.4)
			p.cf = body(pos + V(0, 0, 0.12 * kick), yaw0 * (1 - go), S, -0.3 * S, lean)
			plant(p, 0.62, lerp(0.3, 0.62, go), 0.3, lean)
			g.palmR, g.palmL = true, true
			p.rh, p.lh = HIP_R:Lerp(PUSH_R, go) + V(0, 0, 0.1 * kick), HIP_L:Lerp(PUSH_L, go) + V(0, 0, 0.1 * kick)
			g.bendR, g.bendL = HIP_BR * (1 - go), HIP_BL * (1 - go)
			breeze(c, dt, -0.08, 0.06 * sin(t * 30))
			muzzle = p.cf * (V(0, 0, -2.45) * S)
			orb(1, go > 0.9 and muzzle or (c.rig:HandWorld().Position + c.rig:HandWorld(true).Position) / 2, 2.1 + 0.5 * go + 0.25 * sin(t * 40), t)
			crackle(muzzle, 2.4, t)
			if k > 0.18 and c.once("fire") then
				FX.Sound("energyBlast", 1.25, 1.3); FX.Sound("lunge", 1.1, 1); FX.Shake(1.3); FX.SpeedLines(0.4, LILAC)
				hoop(CFrame.new(muzzle) * A(pi / 2, 0, 0), 0.8, 6, LILAC, 0.3, VIOLET_INK, true)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 2, 0.4, 2), 3, 4, 1, DUST, 0.45, 1) end
			end
			if k > 0.35 then clear(false) end
			local head = 0.74 * seg(k, 0.18, 1) ^ 1.25
			for s, b in beams do
				b.skin(lanes[s], 0, head, 2.5); b.heart(lanes[s], 0, head, 2.5)
				if head > 0.36 and c.once("turn" .. s) then
					spark(bend[s], 3, LILAC, VIOLET_INK); hoop(toLens(bend[s]), 0.6, 4.4, ORCHID, 0.26, VIOLET_INK, true); FX.Sound("zap", 1.5, 0.6)
				end
			end
			local e = smooth(seg(k, 0.14, 0.92))
			cam((eye1 + V(-0.4, 0, 1.5)):Lerp(eye2, e) + V(9, 1, 0) * sin(e * pi), look1:Lerp(look2, e), lerp(45, 62, e), lerp(1, -3, e))
		end)
		CameraRig.Hit(1.5); FX.ImpactFrame(ORCHID); FX.Shake(2.3)
		FX.Sound("blast", 0.9, 1.4); FX.Sound("energyBlast", 0.8, 1.2); FX.Sound("sub", 0.9, 1)
		local under = V(M.X, FLOOR, M.Z)
		for i = 0, 2 do hoop(under + V(0, 0.3 + i * 0.12, 0), 2, 15 - i * 3.5, i == 0 and GRAPE or i == 1 and VIOLET or LILAC, 0.42 - i * 0.05) end
		FX.Burst(M, "spark", 15, LILAC, VIOLET, 40, 1.2, 0.4); FX.Rubble(under, 6, 8, ROAD); FX.Puffs(under + V(0, 0.5, 0), 8, 9, 1.4, hex("C9B8E6"), 0.45, 1.6)
		local far = V(BOSS.X, FLOOR + 7, BOSS.Z + 6)
		watch(c, function(k, t)
			local T = t - hit
			-- 3. what is left of them runs through the cross and on into the boss
			local tail, head = seg(T, 0.15, 0.31), lerp(0.74, 1, seg(T, 0, 0.07))
			local thin = 2.5 * (1 - 0.6 * tail)
			for s, b in beams do b.skin(lanes[s], tail, head, thin); b.heart(lanes[s], tail, head, thin) end
			local function on(u: number): Vector3 return M:Lerp(far, u) end
			local t0, h0 = seg(T, 0.12, 0.3), seg(T, 0, 0.1)
			through.skin(on, t0, h0, 3.2 * (1 - 0.5 * t0)); through.heart(on, t0, h0, 3.2 * (1 - 0.5 * t0))
			star(M + V(0, 1, 0), 9, seg(T, 0, 0.32))
			orb(1, T < 0.12 and muzzle or nil, 2.6 * (1 - T / 0.12), t); crackle(nil, 0, t)
			if every(t, 1 / 60, 20) and k < 0.7 then FX.Burst(M + V(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), "spark", 3, LILAC, VIOLET, 9, 0.8, 0.3) end
			local calm = smooth(seg(k, 0.12, 0.8))
			face(p, "Open", "Smirk")
			local lean = rad(-20 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body(pos:Lerp(home, calm), 0, S, -0.3 * S * (1 - calm), lean)
			plant(p, lerp(0.62, 0.42, calm), 0.62 * (1 - calm), 0.3 * (1 - calm), lean)
			g.palmR, g.palmL = calm < 0.3, calm < 0.3
			fold(p, g, calm, PUSH_R, PUSH_L, Vector3.zero, Vector3.zero)
			settle(seg(k, 0.1, 0.96), eye2, look2, 62, -3)
			local _ = last
		end)
		star()
	end

	------------------------------------------------------------------ E: three presents for the street
	-- the blocks the server is going to pick: the ones closest to the line from the ball to the boss
	local function targets(c: any, count: number): { Vector3 }
		local a, b = c.data.BallPosition * V(1, 0, 1), BOSS * V(1, 0, 1)
		local d = b - a
		local list: { any } = {}
		for _, q in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if q:IsA("BasePart") and q.Transparency < 0.9 and not (CameraRig.Preview and not q:GetAttribute("Practice")) then
				local at = q.Position * V(1, 0, 1)
				local off = (at - a - d * clamp((at - a):Dot(d) / math.max(0.01, d:Dot(d)), 0, 1)).Magnitude
				table.insert(list, { at = V(q.Position.X, q.Position.Y + q.ExtentsSize.Y / 2 + 1.15, q.Position.Z), off = off })
			end
		end
		table.sort(list, function(x, y) return x.off < y.off end)
		local found = {}
		for i = 1, math.min(count, #list) do found[i] = list[i].at end
		return found
	end
	function scenes.PlantedEnergyMine(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 22, -2, 32)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local clear = clearing(c, pos.Z - 22)
		clear(true)
		local mines = globes(c, "PrinceMine", 3, VIOLETS, 2)
		local group, hot = inked(c, "PrinceTrail", VIOLET_INK, ORCHID, 0.6), inked(c, "PrinceTrailHeart", nil, WHITE, 0.1)
		local trails: { any } = {}
		for i = 1, 3 do trails[i] = { skin = ribbon(group, 9, BEAM), heart = ribbon(hot, 9, HEART, nil, 2) } end
		local spots = targets(c, 3)
		local centre = Vector3.zero
		for i = 1, 3 do -- an empty street still gets its three
			spots[i] = spots[i] or V(clamp(pos.X + (i - 2) * 7, -26, 26), FLOOR + 1.15, lerp(pos.Z, BOSS.Z, 0.6))
			centre += spots[i] / 3
		end
		local UP = CFrame.new(0.82, 2.08, -0.28) * HALT * A(-0.5, 0, 0)
		local BACK = CFrame.new(1.0, 1.9, 0.42) * HALT * A(-0.9, 0, 0)
		local DOWN = CFrame.new(0.5, -0.5, -1.85) * A(-0.35, 0, 0)
		local HIP_L = reach(-1.14, -0.66, 0.02)
		local UP_B, HIP_B = V(0.3, -0.14, 0.05), V(0.42, 0.04, 0.14)
		local function above(i: number, t: number, wide: number): Vector3
			local a = t * 7 + i * pi * 2 / 3
			return c.rig:HandWorld().Position + V(cos(a) * wide, 1.7 + 0.25 * sin(t * 9 + i), sin(a) * wide)
		end
		local yaw0 = 0.3
		local eye1, look1 = pos + mid + V(-4.4, -1.6, -14.4), pos + mid + V(0.4, 2.9, 0)
		FX.Mood(hex("B88AFF"), -0.1, 0.35, -0.1)
		run(c, 0.5, function(k, dt, t)
			local e = out(seg(k, 0.06, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(9 * e)
			p.cf = body(pos, yaw0, S, 0, lean)
			plant(p, 0.48, 0.12 * e, 0, lean)
			g.palmR = e > 0.25
			fold(p, g, 1 - e, UP, HIP_L, UP_B, HIP_B)
			p.rh += V(0.5, 0, 0) * sin(e * pi)
			breeze(c, dt, 0.05 * e, 0.06 * sin(t * 9))
			for i = 1, 3 do
				local born = out(seg(k, 0.3 + i * 0.1, 0.62 + i * 0.1))
				local at = above(i, t, 0.5 + 1.35 * born)
				mines(i, at, 1.7 * born, t)
				if born > 0 and c.once("pop" .. i) then spark(at, 2, LILAC, VIOLET_INK); FX.Sound("chime", 0.8 + i * 0.2, 0.9) end
			end
			if k > 0.4 and every(t, dt, 9) then hoop(c.rig:HandWorld().Position + V(0, 1.7, 0), 4, 1.4, floor(t * 9) % 2 == 0 and LILAC or ORCHID, 0.25, nil, true) end
			cam(eye1 + V(0.3, 0.2, 1.2) * k, look1, lerp(53, 50, k), lerp(-5, -2, k))
		end)
		-- the wrist snaps, and they are on their way
		local from: { Vector3 } = {}
		local eye2 = V(clamp(pos.X * 0.5 + centre.X * 0.5 - 9, -34, 34), FLOOR + 12, lerp(pos.Z, centre.Z, 0.3) + 13)
		local look2 = V(pos.X * 0.2 + centre.X * 0.8, FLOOR + 2, lerp(pos.Z, centre.Z, 0.72))
		run(c, hit, function(k, dt, t)
			local wind, snap = smooth(seg(k, 0, 0.2)), out(seg(k, 0.2, 0.34), 3)
			face(p, "Open", snap > 0 and "Open" or "Grin")
			local lean = rad(lerp(9 + 5 * wind, -20, snap))
			p.cf = body(pos, yaw0 * (1 - snap) - 0.12 * snap, S, -0.2 * S * snap, lean)
			plant(p, 0.5, 0.12 + 0.5 * snap, 0.2 * snap, lean)
			g.palmR = true
			p.rh = UP:Lerp(BACK, wind):Lerp(DOWN, snap) + V(0.1, 0.35, -0.8) * sin(snap * pi)
			p.lh = HIP_L:Lerp(reach(-1.3, -0.3, 0.55), snap)
			g.bendR, g.bendL = UP_B * (1 - snap), HIP_B
			breeze(c, dt, -0.12 * snap, 0)
			if snap > 0 and c.once("snap") then
				FX.Sound("swing", 1.3, 1.3); FX.Sound("lunge", 1.4, 1); FX.SpeedLines(0.35, LILAC); FX.Shake(0.9)
				for i = 1, 3 do from[i] = above(i, t, 1.85) end
			end
			for i = 1, 3 do
				if not from[i] then mines(i, above(i, t, 1.85), 1.7, t); continue end
				local fly = seg(k, 0.24 + i * 0.05, 0.8 + i * 0.05)
				local a, b = from[i], spots[i]
				local over = (a + b) / 2 + V((i - 2) * 5, 5, 0)
				local function path(u: number): Vector3 return a:Lerp(over, u):Lerp(over:Lerp(b, u), u) end
				local u = fly ^ 1.25
				mines(i, path(u), lerp(1.7, 2.3, u) * (1 + 0.35 * sin(seg(k, 0.8 + i * 0.05, 1) * pi)), t)
				local tail = fly < 1 and math.max(0, u - 0.3) or lerp(0.7, 1, seg(k, 0.8 + i * 0.05, 0.92 + i * 0.03))
				trails[i].skin(path, tail, u, 1.15, 1.7); trails[i].heart(path, tail, u, 1.15, 1.7)
				if fly >= 1 and c.once("stick" .. i) then
					hoop(b, 0.8, 4.6, LILAC, 0.3, VIOLET_INK, true); FX.Sound("land", 1.5 + i * 0.15, 1); FX.Shake(0.5)
				end
			end
			if k > 0.34 then clear(false) end
			local e = smooth(seg(k, 0.22, 0.78))
			cam((eye1 + V(0.3, 0.2, 1.2)):Lerp(eye2, e) + V(-9, 1, 0) * sin(e * pi), look1:Lerp(look2, e), lerp(50, 60, e), lerp(-2, 3, e))
		end)
		-- locked on
		CameraRig.Hit(1.3); FX.ImpactFrame(ORCHID); FX.Shake(1.7)
		FX.Sound("energyBlast", 1.4, 1.1); FX.Sound("chime", 0.6, 1.1); FX.Sound("sub", 1.1, 0.8)
		for _, at in spots do
			hoop(toLens(at), 6.4, 1.7, WHITE, 0.24, nil, true); hoop(toLens(at), 8.4, 2.1, ORCHID, 0.32, nil, true)
			spark(at, 3.2, LILAC, VIOLET_INK); FX.Burst(at, "spark", 8, LILAC, VIOLET, 20, 0.9, 0.35)
		end
		watch(c, function(k, t)
			local T = t - hit
			for i, at in spots do mines(i, T < 0.2 and at or nil, 2.3, t) end -- the ones in play take over
			local calm = smooth(seg(k, 0.08, 0.7))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(-20, 5, calm))
			p.cf = body(pos:Lerp(home, calm), lerp(-0.12, 0, calm), S, -0.2 * S * (1 - calm), lean)
			plant(p, 0.46, 0.62 * (1 - calm), 0.2 * (1 - calm), lean)
			g.palmR = calm < 0.3
			fold(p, g, calm, DOWN, reach(-1.3, -0.3, 0.55), Vector3.zero, HIP_B)
			settle(seg(k, 0.14, 0.96), eye2, look2, 60, 3)
		end)
	end

	------------------------------------------------------------------ R: the whole road, in gold with a violet rim
	-- a faceted barrel of light: sixteen flat plates round a throat that opens in violet,
	-- a golden, a pale and a white band painted down whichever side faces the lens, rings running along it, arcs crawling on it
	local function cannon(c: any): (Vector3?, number?, number?, number?, number?) -> ()
		local N = 16
		local hull, band, heart = inked(c, "PrinceCannon", VIOLET_INK, VIOLET, 0.35), inked(c, "PrinceCannonMid", nil, CREAM, 0.12), inked(c, "PrinceCannonCore", nil, WHITE, 0)
		local orbit, bolts = inked(c, "PrinceCannonRings", GOLD_INK, CREAM, 0.3), inked(c, "PrinceCannonArcs", GOLD_INK, CREAM, 0.1)
		local plates, throat = {}, {}
		for i = 1, N do
			plates[i] = solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID)
			throat[i] = { solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID), solid(hull, "box", i % 2 == 0 and ORCHID or VIOLET), solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID) }
		end
		local nose, stern = solid(hull, "ball", VIOLET), solid(heart, "ball", WHITE)
		-- how wide it is at a point along the way: opens like a horn, runs straight, closes at the nose
		local tail0, open0, head0 = 0, 1, 1
		local function flare(s: number): number
			return lerp(0.24, 1, out(clamp((s - tail0) / open0, 0, 1), 1.35))
		end
		local function lineAt(u: number): number return lerp(tail0, head0, u) end
		local function painted(u: number): number return flare(lineAt(u)) * math.min(1, (1 - u) * 6 + 0.05) end
		local gold = ribbon(inked(c, "PrinceCannonGold", nil, GOLD, 0.2), 44, { { GOLD, 1 } }, painted) -- the golden core inside the violet rim
		local pale, white = ribbon(band, 44, { { CREAM, 1 } }, painted), ribbon(heart, 44, { { WHITE, 1 } }, painted)
		local rings, arcs = {}, {}
		for i = 1, 4 do
			local r = solid(orbit, "ring", i % 2 == 0 and LILAC or GOLD)
			rings[i] = { p = r, base = r.Size }
		end
		for i = 1, 5 do arcs[i] = ribbon(bolts, 9, SHOCKS) end
		return function(at: Vector3?, tail: number?, head: number?, r: number?, t: number?)
			if not at or not tail or not head or not r or not t or r < 0.1 or head - tail < 0.5 then
				for i = 1, N do
					plates[i].CFrame = AWAY
					for _, q in throat[i] do q.CFrame = AWAY end
				end
				nose.CFrame, stern.CFrame = AWAY, AWAY; gold(); pale(); white()
				for _, q in rings do q.p.CFrame = AWAY end
				for _, draw in arcs do draw() end
				return
			end
			-- everything is measured along -Z from the palms
			local open = math.min(11, (head - tail) * 0.6) -- how long the throat is
			local s0, s1 = tail + open, head
			local beat = r * (1 + 0.025 * sin(t * 44))
			tail0, open0, head0 = tail, open, head + beat * 0.6
			local base = CFrame.new(at) * A(0, 0, t * 1.8)
			local wide = beat * 2 * math.tan(pi / N) * 1.03
			for i = 1, N do
				local turn = base * A(0, 0, i / N * pi * 2)
				plates[i].Size, plates[i].CFrame = V(wide, 0.4, s1 - s0), turn * CFrame.new(0, beat * cos(pi / N) - 0.2, -(s0 + s1) / 2)
				for j, q in throat[i] do -- three steps of the funnel, each one plate thick
					local z0, z1 = tail + open * (j - 1) / 3, tail + open * j / 3
					local r0, r1 = beat * flare(z0), beat * flare(z1)
					local a, b = turn * V(0, r0, -z0), turn * V(0, r1, -z1)
					q.Size = V(wide * r1 / beat, 0.3, (b - a).Magnitude * 1.03)
					q.CFrame = CFrame.lookAt((a + b) / 2, b, turn.UpVector)
				end
			end
			nose.Size, nose.CFrame = V(beat * 1.98, beat * 1.98, beat * 1.7), CFrame.new(at - V(0, 0, s1))
			stern.Size, stern.CFrame = Vector3.one * beat * 0.56, CFrame.new(at - V(0, 0, tail + 0.4)) -- closes the narrow end
			local function skin(lift: number): (number) -> Vector3
				return function(u: number): Vector3
					local s = lineAt(u)
					local o = at - V(0, 0, s)
					local see = lensFrom(o) * V(1, 1, 0)
					see = see.Magnitude > 0.05 and see.Unit or V(0, 1, 0)
					return o + see * (beat * flare(s) + lift + 0.9 * (1 - clamp((s - tail0) / open0, 0, 1))) * (s > s1 and math.sqrt(math.max(0.05, 1 - ((s - s1) / (beat * 0.85)) ^ 2)) or 1)
				end
			end
			gold(skin(0.05), 0, 1, beat * 1.45); pale(skin(0.35), 0, 1, beat * 0.95); white(skin(0.7), 0, 1, beat * 0.5)
			local len = s1 - s0
			for i, q in rings do
				local s = (t * 62 + i / #rings * len) % math.max(len, 1)
				local w = beat * (1.2 + 0.1 * sin(t * 20 + i * 2))
				q.p.Size = V(q.base.X * w, 0.7, q.base.Z * w)
				q.p.CFrame = CFrame.new(at - V(0, 0, s0 + s)) * A(pi / 2, 0, 0) * A(0.12 * sin(t * 9 + i), t * 8, 0)
			end
			for i, draw in arcs do
				local beatN = floor(t * 14) + i * 5
				local a0, z0 = beatN * 2.4, s0 + ((beatN * 0.618) % 1) * len * 0.7
				draw(function(u: number): Vector3
					local a = a0 + u * 1.9
					local jump = beat * (1.1 + 0.12 * math.noise(u * 8.3, beatN * 1.7))
					return at + V(cos(a) * jump, sin(a) * jump, -(z0 + u * len * 0.3 + 2 * math.noise(u * 9.1, beatN * 3.3)))
				end, 0, 1, 0.42)
			end
		end
	end
	function scenes.GoldenWideBeam(c)
		local small, home, ball = c.S, c.pos, c.data.BallPosition
		local p, S, pos = begin(c, 2.2)
		pos = stand(c, 26, 8, 24)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -30)
		clear(true)
		local g = gear(c)
		local orbs = globes(c, "PrinceSun", 2, GOLDS, 2)
		local arcs = inked(c, "PrinceArcs", GOLD_INK, CREAM, 0.15)
		local bolts = {}
		for i = 1, 9 do bolts[i] = ribbon(arcs, 7, SHOCKS) end
		local function still(from: number)
			for i = from, #bolts do bolts[i]() end
		end
		-- the golden wind: strokes that circle him, low where they pass in front of the lens
		local gust, motes = inked(c, "PrinceWind", GOLD_INK, GOLD, 0.6), {}
		local winds = {}
		for i = 1, 6 do winds[i] = ribbon(gust, 11, GALE) end
		for i = 1, 16 do motes[i] = solid(gust, "box", i % 3 == 0 and CREAM or GOLD) end
		local function wind(power: number, wide: number, t: number)
			local function lift(a: number, h: number): number return 0.5 + h * (0.5 + 0.5 * sin(a)) ^ 1.6 end
			for i, draw in winds do
				if power < 0.04 then draw() continue end
				local a0, r, h = t * (4.6 + (i % 3) * 0.8) + i * 2.1, wide * (0.85 + 0.12 * (i % 3)), 2 + i * 1.5
				draw(function(u: number): Vector3
					local a = a0 + u * 1.9
					return G + V(cos(a) * r, lift(a, h), sin(a) * r)
				end, 0, 1, 0.62 * power, 1.5)
			end
			for i, q in motes do
				local a, y = t * (2.6 + (i % 4) * 0.5) + i * 2.4, (t * (0.5 + (i % 5) * 0.13) + i * 0.37) % 1
				local s = 0.42 * power * sin(y * pi)
				q.Size = V(s, s, s) + Vector3.one * 0.02
				q.CFrame = s > 0.04 and CFrame.new(G + V(cos(a) * wide * 1.15, lift(a, 11 * y), sin(a) * wide * 1.15)) * A(0.78 + t * 5, i, 0.78) or AWAY
			end
		end
		local split, debris = cracks(c, 10, GOLD), chips(c, 20, GOLD_INK)
		FX.Mood(hex("FFD98A"), -0.16, 0.4, -0.05)

		-- 1. he opens his arms, as if the street were his
		local WIDE_R, WIDE_L = CFrame.new(1.98, 0.12, -0.42) * HALT * A(0, 0, 0.1), CFrame.new(-1.98, 0.12, -0.42) * HALT * A(0, 0, -0.1)
		local WIDE_B = V(0.05, -0.2, 0.12)
		run(c, 1.2, function(k, dt, t)
			local e = smooth(seg(k, 0.14, 0.5))
			face(p, k < 0.14 and "Shut" or "Open", "Smirk")
			local lean = rad(lerp(5, 2, e))
			p.cf = body(pos, 0, S, 0, lean)
			plant(p, lerp(0.42, 0.58, e), 0, 0, lean)
			g.palmR, g.palmL = e > 0.2, e > 0.2
			fold(p, g, 1 - e, WIDE_R, WIDE_L, WIDE_B, WIDE_B)
			breeze(c, dt, 0.08 * e, 0.07 * sin(t * 8))
			wind(out(seg(k, 0.2, 0.7)), 5.4, t)
			if c.once("hush") then FX.Sound("wind", 0.8, 1, 1); FX.Sound("charge", 0.7, 0.9) end
			if e > 0.6 and c.once("open") then
				FX.Sound("sub", 1, 0.9); FX.Shake(0.7)
				hoop(pos + V(0, 0.3, 0), 2, 13, GOLD, 0.45, GOLD_INK); hoop(pos + V(0, 0.45, 0), 1.5, 9, CREAM, 0.4)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 6, 0.4, 1), 4, 5, 1.1, DUST, 0.55, 1.2) end
				spark(p.cf * (V(0.36, 0.2, -1.12) * S), 1.6, CREAM, GOLD_INK)
			end
			cam(G + mid + V(0, -0.5 - 0.3 * k, lerp(-14.5, -9.6, smooth(k))), G + mid + V(0, 0.6, 0), lerp(50, 47, k), lerp(-4, 2, k))
		end)

		-- 2. a sun in either hand, and the street starts to come apart
		FX.Sound("charge", 0.9, 1.3); FX.Sound("void", 0.9, 0.9, 0.9)
		local function sun(left: boolean, d: number): Vector3
			return c.rig:HandWorld(left).Position + V(0, 0, -0.34 * S - d * 0.5)
		end
		local eye2 = G + V(-7, 1.6, -15.6)
		run(c, 2.4, function(k, dt, t)
			local load = out(seg(k, 0, 0.8), 2)
			face(p, k > 0.12 and k < 0.36 and "Shut" or "Open", "Grin")
			local shake = 0.03 + 0.07 * load
			local lean = rad(lerp(2, -7, load))
			local sink = 0.26 * load
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * shake, 0.12, S, -sink * S, lean)
			plant(p, 0.58 + 0.18 * load, 0, sink, lean)
			p.squash = V(1 + 0.05 * load, 1 - 0.05 * load, 1 + 0.05 * load)
			local j = V(sin(t * 67), cos(t * 71), 0) * 0.035 * load
			g.palmR, g.palmL = true, true
			p.rh, p.lh = WIDE_R + j, WIDE_L - j
			g.bendR, g.bendL = WIDE_B * (1 + load), WIDE_B * (1 + load)
			breeze(c, dt, 0.12, 0.08 * sin(t * 21))
			wind(1, 6.2, t); split(pos, 10, load, 0.65); debris(pos, smooth(seg(k, 0.1, 1)), 1, t)
			local d = 2.9 * out(seg(k, 0, 0.75)) * (1 + 0.05 * sin(t * 37))
			local R, L = sun(false, d), sun(true, d)
			orbs(1, R, d, t); orbs(2, L, d, t)
			for i, draw in bolts do
				if k < 0.12 then draw() continue end
				local at = i % 2 == 0 and R or L
				local side = i % 2 == 0 and 1 or -1
				local a = floor(t * 16) * 2.4 + i * 1.3
				if i <= 3 then -- to the asphalt
					draw(jag(at, V(at.X + side * (1 + i) + cos(a), FLOOR + 0.2, at.Z + sin(a) * 2), 0.8, i, t), 0, 1, 0.24)
				else
					local dir = V(cos(a), sin(a), 0)
					draw(jag(at + dir * d * 0.5, at + dir * (d * 0.62 + 0.9), 0.45, i, t), 0, 1, 0.2)
				end
			end
			if every(t, dt, 6) then
				hoop(pos + V(0, 0.3, 0), 2.5, 14, floor(t * 6) % 2 == 0 and GOLD or CREAM, 0.36)
				FX.Shake(0.5 + 0.7 * k); FX.Sound("zap", 1 + 0.5 * k, 0.5)
			end
			cam(eye2 + V(2.6, 0.5, 1.4) * smooth(k), G + mid + V(0, 0.25, 0), 56, lerp(6, -2, k))
		end)

		-- 3. both of them into one
		local CLAP_R = CFrame.new(0.3, -0.62, -1.5) * A(0.25, 0, rad(90))
		local CLAP_L = CFrame.new(-0.3, -0.62, -1.5) * A(0.25, 0, rad(-90))
		local HOLD_R, HOLD_L = CLAP_R + V(0.42, 0, 0), CLAP_L - V(0.42, 0, 0)
		local HOLD_B = V(0.42, -0.2, 0.05)
		local eye3, look3 = G + mid + V(6.6, 4.6, -16), G + mid + V(0.3, 0.2, -1)
		run(c, 3.2, function(k, dt, t)
			local sweep, grow = inn(seg(k, 0, 0.3), 2), out(seg(k, 0.3, 0.85))
			face(p, "Open", sweep >= 1 and "Open" or "Grin")
			local lean = rad(lerp(-7, -4, grow))
			p.cf = body(pos + V(sin(t * 61), 0, cos(t * 53)) * 0.1, -0.1, S, -0.3 * S, lean)
			plant(p, 0.76, 0.16, 0.3, lean)
			p.squash = V(1.05, 0.95, 1.05)
			g.palmR, g.palmL = true, true
			local arc = V(0.25, 0, -0.75) * sin(sweep * pi)
			p.rh, p.lh = WIDE_R:Lerp(CLAP_R:Lerp(HOLD_R, grow), sweep) + arc, WIDE_L:Lerp(CLAP_L:Lerp(HOLD_L, grow), sweep) + arc * V(-1, 1, 1)
			g.bendR, g.bendL = (WIDE_B * 2):Lerp(HOLD_B, sweep), (WIDE_B * 2):Lerp(HOLD_B, sweep)
			breeze(c, dt, 0.13, 0.09 * sin(t * 25))
			wind(1, 6.2 - 1.2 * grow, t); split(pos, 10, 1, 0.65); debris(pos, 1 + 0.4 * k, 1 + 0.1 * k, t)
			local at: Vector3 = p.cf * (V(0, -0.8, -1.95) * S)
			if sweep < 1 then
				local d = lerp(2.9, 2.2, sweep)
				orbs(1, sun(false, d), d, t); orbs(2, sun(true, d), d, t)
				still(1)
			else
				if c.once("clap") then
					CameraRig.Shake(1.9); FX.Flash(CREAM, 0.35, 0.25)
					FX.Sound("thump", 1, 1.4); FX.Sound("blast", 1.1, 1.2); FX.SpeedLines(3.25 - t, CREAM)
					hoop(toLens(at), 1, 9, GOLD, 0.36, GOLD_INK, true); hoop(toLens(at), 0.8, 6, WHITE, 0.3, nil, true)
					hoop(pos + V(0, 0.3, 0), 2, 17, GOLD, 0.42)
					spark(at, 6, WHITE, GOLD_INK)
				end
				local d = lerp(1.9, 3, grow) * (1 + 0.05 * sin(t * 41))
				orbs(1, at, d, t); orbs(2)
				for i, draw in bolts do
					local a = floor(t * 16) * 2.4 + i * 0.7
					local dir = (toLens(at) * A(0, a, 0)).LookVector
					if dir.Y > 0.15 then dir *= V(1, -1, 1) end -- his face stays clear
					draw(jag(at + dir * d * 0.5, at + dir * (d * 0.7 + 1.3), 0.55, i, t), 0, 1, 0.22)
				end
				if every(t, dt, 9) then hoop(toLens(at), d * 1.9, d * 0.5, floor(t * 9) % 2 == 0 and CREAM or GOLD, 0.22, nil, true); FX.Shake(1) end
			end
			cam(eye3 + V(-1.6, 0, 1.8) * smooth(k), look3, lerp(52, 47, k), lerp(-5, 3, k))
		end)

		-- 4. out of the way
		clear(false)
		wind(0, 1, 0); still(1)
		FX.Mood(hex("FFD98A"), -0.08, 0.2, 0)
		local beam = cannon(c)
		local R = 7
		local O = V(clamp(ball.X, -26, 26), FLOOR + 4, G.Z - 6.2)
		local reachTo = O.Z - (BOSS.Z + 12)
		local DRAW_R, DRAW_L = CFrame.new(0.62, -0.3, -1.05) * HALT, CFrame.new(-0.62, -0.3, -1.05) * HALT
		local DRAW_B = V(0.55, -0.1, 0.35)
		local side = G.X > 14 and -1 or 1 -- the shoulder with room for a lens
		local eye4, look4 = G + V(side * 16, 12.5, 11), G + V(side * -1.5, 3.6, -13)
		run(c, hit, function(k, dt, t)
			local draw, go = out(seg(k, 0, 0.22)), out(seg(k, 0.26, 0.42), 4)
			face(p, "Open", "Open")
			local lean = rad(lerp(8 * draw, -24, go))
			p.cf = body(pos + V(sin(t * 61), 0, 0.5 * go) * 0.12, 0, S, -0.32 * S, lean)
			plant(p, 0.72, 0.16 + 0.55 * go, 0.32, lean)
			p.squash = V(1, 1, 1 + 0.06 * go)
			g.palmR, g.palmL = true, true
			p.rh, p.lh = HOLD_R:Lerp(DRAW_R, draw):Lerp(PUSH_R, go), HOLD_L:Lerp(DRAW_L, draw):Lerp(PUSH_L, go)
			g.bendR, g.bendL = HOLD_B:Lerp(DRAW_B, draw) * (1 - go), HOLD_B:Lerp(DRAW_B, draw) * (1 - go)
			breeze(c, dt, 0.14 * go, 0.09 * sin(t * 30))
			local palm: Vector3 = p.cf * (V(0, -0.05, lerp(-1.75, -2.5, go)) * S)
			local fly = seg(k, 0.34, 1)
			if fly <= 0 then
				orbs(1, palm, lerp(3.3, 2.6, draw), t)
				if every(t, dt, 14) then hoop(toLens(palm), 6, 1, CREAM, 0.16, nil, true) end
			else
				if c.once("fire") then
					FX.Sound("energyBlast", 0.6, 1.8); FX.Sound("blastBig", 0.9, 1.4); FX.Sound("lunge", 0.5, 1.4)
					FX.SpeedLines(hit - t + 0.1, CREAM); FX.Shake(2.4); FX.Flash(CREAM, 0.3, 0.2)
					hoop(CFrame.new(palm) * A(pi / 2, 0, 0), 1, 11, GOLD, 0.34, GOLD_INK, true)
					hoop(pos + V(0, 0.3, 0), 2, 20, CREAM, 0.42)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 6, 0.5, 0), 5, 7, 1.6, DUST, 0.5, 2) end
				end
				orbs(1, palm, 4 + 0.4 * sin(t * 47), t)
				beam(V(lerp(palm.X, O.X, 0.7), lerp(palm.Y, O.Y, seg(fly, 0, 0.5)), palm.Z), 0.6, 2 + (palm.Z - O.Z + reachTo - 2) * fly ^ 1.2, R * out(seg(fly, 0, 0.7), 2), t)
				if every(t, dt, 13) then
					local z = palm.Z - (palm.Z - O.Z + reachTo) * fly ^ 1.2
					for x = -1, 1, 2 do FX.Puffs(V(O.X + x * 7.5, FLOOR + 0.5, z), 3, 5, 1.7, DUST, 0.5, 2.4) end
					FX.Shake(1.8)
				end
			end
			split(pos, 10, 1, 0.65); debris(pos, 1.4 * (1 - smooth(seg(k, 0, 0.3))), 1.1, t)
			cam(eye4 + V(0, 0.4, 2.4) * go, look4, lerp(56, 66, go), lerp(side * 5, side * -2, smooth(k)))
		end)
		CameraRig.Hit(1.8); FX.ImpactFrame(GOLD); FX.Shake(3)
		FX.Sound("blastBig", 0.7, 1.8); FX.Sound("energyBlast", 0.5, 1.5); FX.Sound("sub", 0.6, 1.5); FX.Sound("rock", 0.7, 1.2)
		local N = V(O.X, FLOOR, BOSS.Z + 11)
		local star = shockStar(c, "PrinceStar", GOLD_INK, { AMBER, GOLD, WHITE }, 16)
		for i = 0, 2 do hoop(N + V(0, 0.4 + i * 0.14, 0), 5, 30 - i * 6, i == 1 and CREAM or i == 0 and AMBER or GOLD, 0.55 - i * 0.06) end
		FX.Burst(N + V(0, 7, 4), "spark", 15, WHITE, GOLD, 60, 1.8, 0.55); FX.Rubble(N, 12, 20, ROAD)

		-- 5. the road is gold from kerb to kerb, and then it is only a road
		local eye5, look5 = V(clamp(G.X * 0.5 + side * 19, -34, 34), FLOOR + 24, G.Z + 17), V(O.X * 0.6, FLOOR + 3, -10)
		local step = p.cf.Position - V(0, p.cf.Y - FLOOR, 0)
		local palm0: Vector3 = p.cf * (V(0, -0.05, -2.5) * S)
		local length = palm0.Z - O.Z + reachTo
		watch(c, function(_, t)
			local T = t - hit
			local fade = smooth(seg(T, 0.42, 0.74))
			if T < 0.74 then
				beam(V(lerp(palm0.X, O.X, 0.7), O.Y, palm0.Z), 0.6 + (length - 4) * inn(seg(T, 0.4, 0.74), 1.6), length, R * (1 + 0.08 * sin(min01(T / 0.3) * pi)) * (1 - 0.8 * fade), t)
			else
				beam()
			end
			orbs(1, T < 0.44 and palm0 or nil, 4 * (1 - seg(T, 0.36, 0.44)), t)
			star(N + V(0, 8, 9), 13, seg(T, 0, 0.5))
			local n = floor(T * 14)
			if T < 0.56 and c.once("surge" .. n) then
				local z = lerp(palm0.Z - 6, N.Z, (n * 0.382) % 1)
				for x = -1, 1, 2 do FX.Puffs(V(O.X + x * 8, FLOOR + 0.6, z), 3, 6, 1.9, n % 2 == 0 and DUST or CREAM, 0.5, 3) end
				hoop(V(O.X, FLOOR + 0.35, z), 6, 13, n % 2 == 0 and GOLD or CREAM, 0.34); FX.Shake(2 * (1 - T))
			end
			if T > 0.5 and c.once("ash") then
				for i = 0, 4 do FX.Burst(V(O.X, FLOOR + 3, lerp(palm0.Z - 4, N.Z, i / 4)), "spark", 8, CREAM, GOLD, 13, 1, 0.5, V(0, 6, 0)) end
			end
			local hop = smooth(seg(T, 0.5, 1.0))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-24 * (1 - hop))
			local hum = V(sin(t * 61), 0, 0) * 0.1 * (1 - hop)
			p.cf = body(step:Lerp(home, hop) + hum, 0, p.scale, -0.32 * S * (1 - hop) + 2.4 * sin(hop * pi), lean)
			plant(p, lerp(0.72, 0.42, hop), 0.71 * (1 - hop), 0.32 * (1 - hop), lean)
			p.squash = Vector3.one
			g.palmR, g.palmL = hop < 0.3, hop < 0.3
			fold(p, g, hop, PUSH_R, PUSH_L, Vector3.zero, Vector3.zero)
			split(G, 10, 1, 0.65 * (1 - seg(T, 0.2, 0.7))); debris()
			local rise = smooth(seg(T, 0.05, 0.55))
			settle(seg(T, 0.5, last - hit - 0.03), (eye4 + V(0, 0.4, 2.4)):Lerp(eye5, rise), look4:Lerp(look5, rise), lerp(66, 62, rise), side * -2 * (1 - rise))
		end)
		beam(); star()
	end

	return scenes
end
