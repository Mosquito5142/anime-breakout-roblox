--!strict
-- Sea Rovers. The Crimson Hair Captain: KingsPressure, TwinCrescentSlash and SkySplittingDiagonal.
-- His presence is painted, not lit: crimson and ink-black shock crowns, jagged lightning in three flat tones, crescents
-- with a bone-white core, and one diagonal as wide as a lane. SmoothPlastic only, nothing glows by material.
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
local CRIMSON, BLOOD, INK, BONE = hex("C4202A"), hex("7A0F14"), hex("12060A"), hex("F6F2EA")
local ROSE, STEEL = hex("FF9A8C"), hex("DDE3EA")
local SKIN, CAPE, FOLD, SHIRT = hex("EBBB92"), hex("1F2A4A"), hex("31406B"), hex("D6D3CC")
local DUST, ROAD = hex("CDBDB4"), hex("4A4650")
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
	local function spark(at: Vector3, size: number, color: Color3)
		for i, l in { { 1.25, INK }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end

	type Tones = { any }
	local VOLT: Tones, VOLT_HEART: Tones = { { INK, 1.25 }, { CRIMSON, 0.72 } }, { { ROSE, 0.24 } }
	local COIL: Tones, GALE: Tones = { { INK, 1.2 }, { CRIMSON, 0.7 } }, { { INK, 1 }, { BLOOD, 0.66 }, { CRIMSON, 0.2 } }
	local ARC: Tones, WAKE: Tones = { { INK, 1.15 }, { CRIMSON, 0.8 }, { BONE, 0.34 } }, { { INK, 1 }, { CRIMSON, 0.55 } }
	local function min01(x: number): number
		return clamp(x, 0, 1)
	end
	local function tapered(u: number): number
		return 1.05 - 0.75 * u
	end
	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); lead < 1 moves the belly to the tail,
	-- profile = its own width along the line instead of a pointed leaf, above = how many layers lie under it already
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
						q.Size = V(wide, 0.06, len + wide * (profile == tapered and 0.62 or 0.16))
						q.CFrame = CFrame.lookAt(mid + lift, nxt + lift, flat)
					end
				end
				prev = nxt
			end
		end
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
	-- a jagged bolt between two points; corners sit on the joints of an n-piece ribbon, and it strikes a new shape sixteen times a second
	local function jag(a: Vector3, b: Vector3, wild: number, seed: number, t: number, n: number): (number) -> Vector3
		local beat = floor(t * 16) * 7.3 + seed * 13.7
		return function(u: number): Vector3
			local i = floor(u * n + 0.5)
			local function roll(k: number): number return ((sin(i * 127.1 + beat * 31.7 + k * 74.7) * 43758.5453) % 1) * 2 - 1 end
			return a:Lerp(b, u) + V(roll(1), roll(2) * 0.6, roll(3)) * 1.5 * wild * sin(min01(u) * pi) ^ 0.5
		end
	end
	-- chunks of street on their way up and down again; born says where each one starts and how fast
	local function rubble(c: any, name: string, count: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local m = inked(c, name, INK)
		local list: { any } = {}
		for i = 1, count do
			local at, v = born(i)
			list[i] = { p = solid(m, "box", i % 4 == 0 and BLOOD or i % 2 == 0 and ROAD or hex("6B6470")), at = at, v = v, s = rng:NextNumber(0.5, 1.35), spin = rng:NextNumber(4, 11) }
		end
		return function(T: number?)
			for i, q in list do
				local air = T and q.v.Y * T - 34 * T * T or -1
				local small = T and 1 - seg(T, 0.55, 0.95) or 0
				if not T or T > 0.95 or small < 0.03 then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s * small
				q.p.CFrame = CFrame.new(q.at + V(q.v.X * T, math.max(0, air), q.v.Z * T)) * A(T * q.spin, i, T * q.spin * 0.7)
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

	------------------------------------------------------------------ the captain
	type Hold = { at: Vector3, dir: Vector3 }
	-- the scabbard on his left hip: where its mouth is and the way it points (body radii)
	local MOUTH, SHEATH = V(-1.05, -0.62, -0.42), V(-0.088, -0.27, 0.96).Unit
	local GRIP = 0.34 -- the fist closes this far behind the guard
	local BLADE = 2.7
	local HIP: Hold = { at = MOUTH - SHEATH * GRIP, dir = SHEATH }
	local HIP_BEND = V(0.45, -0.62, -0.72) -- the arm goes round the chest, not through it
	local REST: Hold = { at = V(1.28, -0.4, -0.2), dir = V(0.25, -0.5, -1) }
	local LOW_L: Hold = { at = V(-0.95, -0.55, -1.0), dir = V(-1, -0.65, -0.1) }
	local HIGH_R: Hold = { at = V(1.15, 0.95, -0.65), dir = V(0.75, 1, -0.1) }
	local function hold(h: Hold, edge: Vector3?): CFrame -- the guard bow sits under the fist, on the side of the edge
		return CFrame.lookAt(h.at, h.at + h.dir, -(edge or V(0, -1, 0.01)))
	end
	local function sweep(a: Hold, b: Hold, k: number): Hold -- through the front, arm at full stretch half way
		local bow = sin(k * pi)
		return { at = a.at:Lerp(b.at, k) + V(0, 0, -0.8 * bow), dir = a.dir.Unit:Lerp(b.dir.Unit, k) + V(0, 0, -1.3 * bow) }
	end
	local function slashHold(a: Hold, b: Hold, k: number): CFrame
		return hold(sweep(a, b, k), b.dir.Unit - a.dir.Unit)
	end
	local function tipLine(F: CFrame, z: number, a: Hold, b: Hold): (number) -> Vector3 -- the way the point of the blade goes
		return function(u: number): Vector3
			local h = sweep(a, b, u)
			return F * ((h.at + h.dir.Unit * (BLADE - 0.25)) * z)
		end
	end

	-- what the ball rig does not have on its own: a rolled shirt sleeve over a bent arm, a cape that takes the wind,
	-- a sabre that leaves its scabbard inch by inch, eyes that narrow, crimson running along the steel
	local function gear(c: any): any
		local rig, p0 = c.rig, c.pose
		local self = {
			bend = Vector3.zero, draw = 0, squint = 0, wind = 0.1, aura = 0, coil = 0,
			tip = V(0, -120, 0), root = V(0, -120, 0),
		}
		local mine: { any } = {}
		local function part(shape: string, color: Color3): any
			local q = keep(c, solid(rig.model, shape, color))
			table.insert(mine, q)
			return q
		end
		local sleeve, cuff, fore, joint = part("tube", SHIRT), part("tube", SHIRT:Lerp(INK, 0.14)), part("tube", SKIN), part("ball", SHIRT)
		local steel = part("box", STEEL)
		local COLS, ROWS = 8, 6
		local cloth: { { any } } = {}
		for i = 1, COLS do
			cloth[i] = {}
			for j = 1, ROWS do cloth[i][j] = part("box", j == ROWS and CRIMSON or i % 2 == 0 and CAPE or FOLD) end
		end
		local rim, heart = inked(c, "CaptainEdge", INK, CRIMSON, 0.3), inked(c, "CaptainEdgeHeart", nil, BONE, 0.1)
		local halo = { flat = solid(rim, "box", CRIMSON), tip = solid(rim, "spike", CRIMSON), core = solid(heart, "box", BONE) }
		local coils = { ribbon(rim, 16, COIL, tapered), ribbon(rim, 16, COIL, tapered) }
		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local bendNow = Vector3.zero
		local clock, last = 0, os.clock()
		rig:_show("ArmR", false)
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = math.min(now - last, 1 / 20)
			last = now
			clock += dt * (0.55 + self.wind)
			-- the arm
			bendNow = bendNow:Lerp(self.bend, 1 - math.exp(-dt * 22))
			local h: CFrame = r:HandWorld()
			local a = p.cf * (V(0.9, -0.12, -0.05) * p.squash * z)
			local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(bendNow) * z
			local w = p.armWidth * 2 * z
			tube(sleeve, a, mid, w * 1.3)
			tube(cuff, a:Lerp(mid, 0.86), mid + (mid - a).Unit * 0.05 * z, w * 1.5)
			tube(fore, mid, h.Position, w)
			joint.Size, joint.CFrame = Vector3.one * w * 1.2, CFrame.new(mid)
			-- the sabre: in the scabbard, on its way out, or in his fist
			local sway = p.cf * A(r.sway.X, r.sway.Y, r.sway.Z)
			local sheathed = p.swords == 0
			r:_show("Stow", sheathed)
			local stow = r.parts.Stow
			local out0 = sheathed and self.draw or 0
			if stow and out0 > 0.01 then
				local d = sway:VectorToWorldSpace(-SHEATH * out0 * z)
				stow.part.CFrame += d
				local m = sway * (MOUTH * z)
				steel.Size, steel.CFrame = V(0.05 * z, 0.17 * z, out0 * z), CFrame.lookAt(m + d / 2, m + d, sway.UpVector)
			else
				steel.CFrame = AWAY
			end
			-- his eyes
			local eyes = r.parts.EyesOpen
			if eyes and self.squint ~= 0 then eyes.part.Size *= V(1, 1 - 0.45 * self.squint, 1) end
			-- crimson along the edge
			local blade = h * p.bladeR
			self.root, self.tip = blade * V(0, 0, -0.2 * z), blade * V(0, 0, -BLADE * z)
			local g = sheathed and 0 or self.aura * (1 + 0.1 * sin(now * 27))
			if g < 0.05 then
				halo.flat.CFrame, halo.tip.CFrame, halo.core.CFrame = AWAY, AWAY, AWAY
			else
				local wide = 0.2 + 0.24 * g
				halo.flat.Size, halo.flat.CFrame = V(0.07, wide, 2.35) * z, blade * CFrame.new(0, 0.07 * z, -1.32 * z)
				halo.core.Size, halo.core.CFrame = V(0.1, wide * 0.5, 2.3) * z, blade * CFrame.new(0, 0.07 * z, -1.35 * z)
				halo.tip.Size, halo.tip.CFrame = V(0.07, 0.5 + 0.8 * g, wide * 1.05) * z, blade * CFrame.new(0, 0.12 * z, -2.48 * z) * A(-pi / 2, 0, 0)
			end
			for i, draw in coils do
				if self.coil < 0.05 or sheathed then draw() continue end
				local beat = floor(now * 18) + i * 9
				draw(function(u: number): Vector3
					local turn = u * 11 + now * 13 + i * pi
					local far = (0.3 + 0.16 * math.noise(u * 13.3, beat * 1.7)) * self.coil
					return blade * (V(cos(turn) * far, sin(turn) * far, -0.1 - 2.7 * u) * z)
				end, 0, 1, 0.17 * z * self.coil)
			end
			-- the cape: hangs from the shoulders, or stands out behind him
			local wind = self.wind
			local grid: { { Vector3 } } = {}
			for i = 0, COLS do
				local az = rad(lerp(98, 262, i / COLS))
				local dir = V(sin(az), 0, -cos(az))
				local o = dir:Lerp(V(0, 0, 1), min01(wind) * 0.25).Unit
				local at = dir * 1.13 + V(0, 0.02, 0)
				local col = { sway * (at * z) }
				local step = (1.3 + 1.05 * min01(wind)) / ROWS
				for j = 1, ROWS do
					local v = j / ROWS
					local phi = 0.17 + wind * (0.75 + 0.55 * v) + (0.05 + 0.26 * min01(wind)) * sin(clock * 15 - v * 4.4 + i * 0.75) * v
					at += (o * sin(phi) - V(0, cos(phi), 0)) * step
					col[j + 1] = sway * (at * z)
				end
				grid[i + 1] = col
			end
			for i = 1, COLS do
				for j = 1, ROWS do
					local top = (grid[i][j] + grid[i + 1][j]) / 2
					local low = (grid[i][j + 1] + grid[i + 1][j + 1]) / 2
					local across = grid[i + 1][j + 1] - grid[i][j + 1]
					local q = cloth[i][j]
					q.Size = V(across.Magnitude * 1.1, 0.045 * z, (low - top).Magnitude * 1.12)
					q.CFrame = CFrame.lookAt((top + low) / 2, low, across:Cross(low - top))
				end
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig:_show("ArmR", true); rig:_show("Stow", true)
		end })
		return self
	end
	-- which way the sabre is seated in the fist
	local function seat(S: number): CFrame
		return CFrame.new(0, 0, -GRIP * S)
	end

	------------------------------------------------------------------ pressure
	-- jagged crimson-black lightning: a set of bolts that share two outlines
	local function storm(c: any, name: string, count: number, n: number): (number, Vector3?, Vector3?, number?, number?, number?, number?) -> ()
		local rim, heart = inked(c, name, INK, CRIMSON, 0.45), inked(c, name .. "Heart", nil, ROSE, 0.1)
		local list: { any } = {}
		for i = 1, count do list[i] = { skin = ribbon(rim, n, VOLT, tapered), heart = ribbon(heart, n, VOLT_HEART, tapered, 2) } end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, wild: number?, t: number?, head: number?)
			local q = list[i]
			if not a or not b or not w or not wild or not t then q.skin(); q.heart(); return end
			local line = jag(a, b, wild, i, t, n)
			q.skin(line, 0, head or 1, w); q.heart(line, 0, head or 1, w)
		end
	end
	-- a crown of leaning blades that runs outwards along the street, one crimson, one black
	local function crown(c: any, count: number): (Vector3?, number?, number?) -> ()
		local m = inked(c, "CaptainCrown", INK)
		local list: { any } = {}
		for i = 1, count do
			local a = i / count * pi * 2 + rng:NextNumber(-0.05, 0.05)
			list[i] = { p = solid(m, "spike", i % 3 == 0 and INK or i % 3 == 1 and CRIMSON or BLOOD), dir = V(sin(a), 0, cos(a)), s = rng:NextNumber(0.65, 1.15), wide = 2 * pi / count }
		end
		return function(at: Vector3?, r: number?, h: number?)
			for _, q in list do
				if not at or not r or not h or h < 0.05 then q.p.CFrame = AWAY continue end
				local o = at + q.dir * r
				if abs(o.X) > 36 then q.p.CFrame = AWAY continue end -- not through the houses
				local tall = h * q.s
				q.p.Size = V(math.min(r * q.wide * 1.25, tall * 0.7), tall, 0.5)
				local lean = CFrame.lookAt(o, o + q.dir) * A(-0.75, 0, 0)
				q.p.CFrame = lean * CFrame.new(0, tall * 0.4, 0)
			end
		end
	end
	local function shock(at: Vector3, r: number, t: number) -- three flat rings, black between the reds
		hoop(at + V(0, 0.3, 0), r * 0.12, r, BLOOD, t); hoop(at + V(0, 0.45, 0), r * 0.08, r * 0.8, INK, t * 0.92); hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, CRIMSON, t * 0.85)
	end

	-- a crimson-black X on somebody's chest, flat against the picture: r = half its length, k = 0..1 of its life
	local BRAND: Tones = { { INK, 1.35 }, { CRIMSON, 0.86 }, { BONE, 0.36 } }
	local function brand(c: any, name: string, angles: { number }): (Vector3?, number?, number?, number?) -> ()
		local rim = inked(c, name, BONE)
		local strokes: { any } = {}
		for i in angles do strokes[i] = ribbon(rim, 18, BRAND) end
		return function(at: Vector3?, r: number?, w: number?, k: number?)
			for i, draw in strokes do
				if not at or not r or not w or not k or k >= 1 then draw() continue end
				local face0 = CFrame.lookAt(at, at + lensFrom(at))
				local d = face0.RightVector * cos(angles[i]) + face0.UpVector * sin(angles[i])
				local head = out(seg(k, (i - 1) * 0.05, 0.12 + (i - 1) * 0.05), 3)
				draw(function(u: number): Vector3 return at + d * r * (1 - 2 * u) + face0.LookVector * i * 0.5 end, 0.6 * inn(seg(k, 0.6, 1), 2), head, w * (1 - inn(seg(k, 0.4, 1), 2)))
			end
		end
	end
	-- the weak ones (one point left) tremble on the spot; whatever the server moves meanwhile is left alone
	local function tremble(c: any): (number, number) -> { Vector3 }
		local list: { any } = {}
		local spots: { Vector3 } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if not b:IsA("BasePart") or (CameraRig.Preview and not b:GetAttribute("Practice")) then continue end
			local kind = GameConfig.BlockTypes[string.match(b.Name, "^Block_(%a+)_") or ""]
			local hp = b:GetAttribute("HP") or (kind and kind.MaxHP) or 9
			if hp <= 1 then
				table.insert(list, { b = b, home = b.CFrame, put = b.CFrame })
				table.insert(spots, b.Position)
			end
		end
		local function set(power: number, t: number): { Vector3 }
			for i, q in list do
				if not q.b.Parent or q.b.CFrame ~= q.put then q.gone = true end
				if q.gone then continue end
				q.b.CFrame = power > 0 and q.home * CFrame.new(sin(t * 71 + i) * 0.22 * power, 0, cos(t * 63 + i * 2) * 0.16 * power) * A(0, 0, sin(t * 57 + i * 3) * 0.07 * power) or q.home
				q.put = q.b.CFrame
			end
			return spots
		end
		keep(c, { Destroy = function() set(0, 0) end })
		return set
	end

	------------------------------------------------------------------ Q: he only looks at them
	function scenes.KingsPressure(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 2, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		local bolts, wave, front = storm(c, "CaptainVolt", 12, 9), crown(c, 34), crown(c, 16)
		local lance = storm(c, "CaptainLance", 3, 13)
		local shake = tremble(c)
		local chest = V(BOSS.X, FLOOR + 9, BOSS.Z + 8)
		local EYE = V(-0.36, 0.12, -1.1)
		FX.Mood(BLOOD, -0.36, 0.4, -0.2)

		-- 1. nothing but the eye without the scars, and it narrows
		local GLARE = 0.6
		local eye1, look1 = pos + mid + V(-1.15, 0.3, -4.5) * S, pos + mid + V(-0.12, 0.16, -0.9) * S
		run(c, GLARE, function(k, dt, t)
			local e = smooth(seg(k, 0.15, 0.7))
			face(p, "Open", "Smirk")
			local lean = rad(7 * e)
			p.cf = body(pos, 0.12, S, 0, lean)
			plant(p, 0.46, 0, 0, lean)
			p.rh = reach(1.26, -0.46, -0.12)
			g.bend, g.wind, g.squint = V(0.14, 0.02, 0.1), 0.2 + 0.4 * e, 1.25 * e
			breeze(c, dt, 0.05, 0.07 * sin(t * 11))
			if c.once("in") then FX.Sound("void", 0.8, 0.8, 0.6); FX.Sound("wind", 0.7, 0.8, 0.6) end
			if k > 0.68 and c.once("glare") then
				spark(p.cf * ((EYE + V(-0.12, 0.1, -0.16)) * S), 0.42 * S, ROSE); FX.Sound("tick", 0.7, 1.3); FX.Sound("sub", 1.1, 1)
			end
			for i = 1, 4 do
				if k < 0.55 then bolts(i) continue end
				local a = 0.5 + i * 1.3 + floor(t * 13)
				bolts(i, pos + mid + V(cos(a) * 1.3, sin(a) * 1.2, 1.3) * S, pos + mid + V(cos(a) * 2.6, sin(a) * 2.2, 1.6) * S, 0.5, 0.6, t)
			end
			cam(eye1:Lerp(look1, 0.3 * smooth(k)), look1, lerp(38, 32, k), lerp(-7, -2, k))
		end)

		-- 2. it goes out of him in every direction, and straight down the street
		FX.Sound("sub", 0.8, 1.4); FX.Sound("thunder", 0.9, 1.2); FX.Shake(1.3)
		FX.SpeedLines(0.3, CRIMSON)
		shock(pos, 18, 0.4)
		for x = -1, 1, 2 do FX.Puffs(pos + V(x * 2.4, 0.4, 0.5), 4, 6, 1.2, DUST, 0.5, 1.6) end
		local CUT = 0.92
		local eyeA, lookA = pos + mid + V(-3.4, -2, -12), pos + mid + V(0, 0.9, 0)
		local eyeB, lookB = V(clamp(pos.X * 0.6 + (pos.X > 0 and -9 or 9), -30, 30), FLOOR + 13, pos.Z + 15), V(pos.X * 0.4, FLOOR + 5, lerp(pos.Z, BOSS.Z, 0.6))
		run(c, hit, function(k, dt, t)
			local pop = out(seg(t, GLARE, GLARE + 0.13), 4)
			face(p, "Open", "Smirk")
			local lean = rad(lerp(7, 15, pop))
			local hum = V(sin(t * 61), 0, cos(t * 53)) * 0.045
			p.cf = body(pos + hum, 0, S, 0.16 * S * pop, lean)
			plant(p, 0.46 + 0.14 * pop, 0, 0.12 * pop, lean)
			p.squash = V(1 + 0.05 * pop, 1 + 0.03 * pop, 1 + 0.05 * pop)
			p.rh = reach(1.26, -0.46, -0.12):Lerp(reach(1.72, -0.34, 0.24, 0, 0, 30), pop)
			g.bend, g.wind, g.squint = V(0.14, 0.02, 0.1) * (1 - pop), lerp(0.6, 1.15, pop), lerp(1.25, 0.35, pop)
			breeze(c, dt, 0.14, 0.08 * sin(t * 27))
			local far = lerp(5, 21, out(k, 2))
			for i = 1, 12 do
				local n = floor(t * 11 + i * 0.37)
				local a = i / 12 * pi * 2 + math.noise(n * 1.31, i * 2.7) * 0.6
				local d = V(cos(a), 0, sin(a))
				local lift = i % 3 == 0 and 7 * abs(math.noise(n * 0.77, i * 1.9)) + 1 or 0.4
				local thick = 1
				if t < CUT and d.Z < -0.3 then lift, thick = 0.2, 0.45 end -- never across his face
				bolts(i, pos + d * 1.8 + V(0, 0.4, 0), pos + d * far * (0.75 + 0.25 * abs(sin(i * 5))) + V(0, lift, 0), thick, 1.2, t)
			end
			local beat = (t - GLARE) / 0.2
			wave(pos, lerp(2.4, 15, beat % 1), 3.4 * (1 - beat % 1))
			if every(t, dt, 5) then shock(pos, 21, 0.38); FX.Shake(1.2); FX.Sound("sub", 1, 0.8) end
			-- the blow meant for the boss
			local u = inn(seg(t, CUT - 0.06, hit), 1.4)
			if u > 0 then
				local at = (pos + V(0, 2.4, -2)):Lerp(chest - V(0, 3, 0), u)
				for i = 1, 3 do lance(i, at:Lerp(pos + V(0, 2.4, -2), 0.62), at + V((i - 2) * 2.6 * u, (i % 2) * 2 * u, 0), 2.3, 2, t) end
				front(V(at.X, FLOOR, at.Z), 3 + 3.5 * u, 3.4 + 3 * u)
				if every(t, dt, 14) then hoop(V(at.X, FLOOR + 0.4, at.Z), 2, 10, floor(t * 14) % 2 == 0 and INK or CRIMSON, 0.3); FX.Puffs(V(at.X, FLOOR + 0.5, at.Z), 3, 5, 1.3, DUST, 0.45, 2) end
			end
			local spots = shake(t < hit - 0.05 and pop or 0, t)
			if #spots > 0 and every(t, dt, 16) then
				local at = spots[rng:NextInteger(1, #spots)]
				FX.Burst(at + V(0, 1.5, 0), "spark", 4, ROSE, BLOOD, 12, 0.8, 0.3)
			end
			if t < CUT then
				local e = out(seg(t, GLARE, CUT), 2)
				cam(eyeA + V(-0.6, 0.4, -3.6) * e, lookA, lerp(46, 58, e), lerp(3, -2, e))
			else
				if c.once("cut") then clear(false); FX.Sound("charge", 1.1, 1) end
				local e = smooth(seg(t, CUT, hit))
				cam(eyeB + V(0, 0.6, -2.5) * e, lookB, lerp(60, 56, e), lerp(4, 1, e))
			end
		end)

		-- 3. it lands on the boss, and the whole street feels it
		CameraRig.Hit(1.2); FX.ImpactFrame(CRIMSON, 0.4); FX.Shake(1.3)
		FX.Sound("blastBig", 0.7, 1.4); FX.Sound("sub", 0.6, 1.5); FX.Sound("thunder", 0.7, 1.2)
		for i, l in { { 44, BLOOD, 0.6 }, { 36, INK, 0.56 }, { 29, CRIMSON, 0.52 }, { 18, BONE, 0.36 } } do
			hoop(pos + V(0, 0.25 + i * 0.13, 0), 3, l[1] :: number, l[2] :: Color3, l[3] :: number)
		end
		local under = V(BOSS.X, FLOOR, BOSS.Z + 5)
		local star = shockStar(c, "CaptainStar", INK, { INK, CRIMSON, BONE }, 14)
		shock(under, 17, 0.5)
		FX.Burst(chest, "spark", 15, ROSE, BLOOD, 60, 1.6, 0.45); FX.Puffs(under + V(0, 0.5, 2), 8, 12, 1.6, DUST, 0.5, 1.8)
		for i, at in shake(0, 0) do
			if i <= 10 then FX.Puffs(at + V(0, 0.5, 0), 2, 4, 1.1, DUST, 0.45, 1.6); FX.Burst(at + V(0, 1, 0), "spark", 4, BONE, CRIMSON, 18, 0.9, 0.35) end
		end
		watch(c, function(k, t)
			local T = t - hit
			local gone = seg(T, 0, 0.32)
			star(chest, 13, seg(T, 0, 0.4))
			wave(gone < 1 and pos or nil, lerp(5, 40, out(gone, 2)), 5 * (1 - gone * gone))
			front(gone < 1 and under or nil, lerp(6, 18, out(gone, 2)), 7 * (1 - gone * gone))
			for i = 1, 3 do
				local a = i * 2.1 + floor(t * 14)
				if T < 0.36 then lance(i, chest, chest + V(cos(a) * 10, sin(a) * 9, 1), 1.5 * (1 - T / 0.4), 1.8, t) else lance(i) end
			end
			for i = 1, 12 do
				if gone >= 0.8 then bolts(i) continue end
				local a = i / 12 * pi * 2 + 0.25 * sin(i * 7)
				local d = V(cos(a), 0, sin(a))
				local r0 = lerp(3, 22, gone)
				bolts(i, pos + d * r0 + V(0, 0.8, 0), pos + d * math.min(r0 + 15, abs(d.X) > 0.05 and 38 / abs(d.X) or 99) + V(0, 1 + i % 3, 0), 1.4 * (1 - gone), 1.7, t)
			end
			if T > 0.05 and c.once("calm") then FX.Mood(BLOOD, -0.05, 0.3, 0) end
			local calm = smooth(seg(k, 0.25, 0.8))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(15, 3, calm))
			p.squash = Vector3.one
			p.cf = body(pos:Lerp(home, calm), 0, S, 0.16 * S * (1 - calm), lean)
			plant(p, lerp(0.6, 0.42, calm), 0, 0, lean)
			p.rh = reach(1.72, -0.34, 0.24, 0, 0, 30):Lerp(reach(1.28, -0.3, -0.25), calm)
			g.bend, g.wind, g.squint = Vector3.zero, lerp(1.15, 0.08, calm), 0.3 * calm
			settle(seg(k, 0.3, 0.97), eyeB + V(0, 0.6, -2.5), lookB, 56, 1)
		end)
		wave(); front(); star()
	end

	------------------------------------------------------------------ crescents
	-- a sculpted moon of plates: ink-black body, crimson over it, a stark white cutting edge, horns trailing. cf = the front of it, looking the way it flies
	local function crescent(c: any, name: string): (CFrame?, number?, number?, number?) -> ()
		local N = 22
		local rim, heart, edge = inked(c, name, CRIMSON, INK, 0.4), inked(c, name .. "Heart", nil, CRIMSON, 0.2), inked(c, name .. "Edge", nil, BONE, 0.05)
		local list: { any } = {}
		for i = 1, N do list[i] = { skin = solid(rim, "box", INK), core = solid(heart, "box", CRIMSON), edge = solid(edge, "box", BONE) } end
		return function(cf: CFrame?, r: number?, w: number?, open: number?)
			for i, q in list do
				if not cf or not r or not w or w < 0.05 then q.skin.CFrame, q.core.CFrame, q.edge.CFrame = AWAY, AWAY, AWAY continue end
				local span0 = open or 1.25
				local u = (i - 0.5) / N
				local a = lerp(-span0, span0, u)
				local wide = w * sin(u * pi) ^ 0.75 + 0.04
				local long = r * 2 * span0 / N * 1.12
				local at = cf * CFrame.new(0, 0, r) * A(0, -a, 0) * CFrame.new(0, 0, -r + wide / 2)
				q.skin.Size, q.skin.CFrame = V(long, 0.34 + w * 0.07, wide), at
				-- the red runs out before the horns do, so they end in black points
				local fat = min01((sin(u * pi) - 0.3) / 0.7)
				local red, tall = wide * 0.6 * fat ^ 0.6 + 0.01, 0.34 + w * 0.07
				q.core.Size, q.core.CFrame = V(long, tall * 1.18, red), fat > 0 and at * CFrame.new(0, 0, (red - wide) / 2 - 0.02) or AWAY
				local white = wide * 0.2 + 0.05
				q.edge.Size, q.edge.CFrame = V(long, tall * 1.34, white), at * CFrame.new(0, 0, (white - wide) / 2 - 0.05)
			end
		end
	end

	------------------------------------------------------------------ E: out left, out right, and shut on the same point
	function scenes.TwinCrescentSlash(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 31)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local clear = clearing(c, pos.Z - 22)
		clear(true)
		p.bladeR = seat(S)
		local moons = { crescent(c, "CaptainMoonA"), crescent(c, "CaptainMoonB") }
		local ink = inked(c, "CaptainArc", INK, CRIMSON, 0.85)
		local arcs = { ribbon(ink, 22, ARC), ribbon(ink, 22, ARC) }
		local wakes = { ribbon(ink, 16, WAKE), ribbon(ink, 16, WAKE) }
		-- the curves the server cuts along
		local from, to = V(pos.X, FLOOR + 3.6, pos.Z - 2), V(BOSS.X, FLOOR + 3.6, BOSS.Z + 5)
		local function lane(side: number): (number) -> Vector3
			local over = (from + to) / 2 + V(side * 12, 0, 0)
			return function(u: number): Vector3 return from:Lerp(over, u):Lerp(over:Lerp(to, u), u) end
		end
		local lanes = { lane(1), lane(-1) }

		-- 1. the hand finds the hilt
		local yaw0 = 0.62
		local eye1, look1 = pos + mid + V(-6.4, -0.9, -10.6), pos + mid + V(-0.7, 0.35, -0.6)
		FX.Mood(BLOOD, -0.14, 0.35, -0.08)
		run(c, 0.45, function(k, dt, t)
			local e = out(seg(k, 0, 0.55))
			face(p, "Open", "Smirk")
			local lean = rad(-9 * e)
			p.swords = 0
			p.cf = body(pos, yaw0, S, -0.32 * S * e, lean)
			plant(p, 0.46 + 0.16 * e, 0.3 * e, 0.32 * e, lean)
			p.rh = reach(1.28, -0.3, -0.25):Lerp(hold(HIP), e) + V(0, 0, -0.55) * sin(e * pi)
			g.bend, g.wind, g.squint = HIP_BEND * e, 0.12 + 0.3 * e, 0.6 * e
			g.draw = 0.16 * smooth(seg(k, 0.5, 0.85))
			breeze(c, dt, 0.04, 0.05 * sin(t * 12))
			if c.once("in") then FX.Sound("charge", 1.2, 0.8) end
			if k > 0.5 then -- the glint runs back along the scabbard
				local n = math.min(3, 1 + floor((k - 0.5) * 7))
				if c.once("glint" .. n) then
					spark(p.cf * ((MOUTH + SHEATH * (n - 1) * 0.55 + V(-0.12, 0.05, -0.1)) * S), 1.7 - n * 0.3, n == 2 and ROSE or BONE)
					FX.Sound("tick", 1.3 + n * 0.25, 1)
				end
			end
			cam(eye1 + V(0.8, 0.1, 1.5) * k, look1, lerp(47, 43, k), lerp(5, 2, k))
		end)
		FX.Sound("draw", 1.1, 1.4)

		-- 2. up through the left, down through the right
		local ONE0, ONE1, TWO0, TWO1 = 0.47, 0.6, 0.76, 0.89
		local GO = { 0.55, 0.83 }
		local side = pos.X > 0 and -1 or 1
		local eye2, look2 = pos + V(side * 6.5, 4.6, 11.5), pos + V(side * -1.2, 3.6, -6)
		local eye3, look3 = V(clamp(pos.X * 0.3 + side * 6, -20, 20), FLOOR + 14, math.min(pos.Z + 4, 14)), V(0, FLOOR + 6.5, BOSS.Z + 4)
		local frame: { CFrame } = {}
		local turns = { { 0.75, -0.55 }, { -0.55, 0.7 } }
		local function moonAt(i: number, u: number, size: number, w: number)
			local at, nxt = lanes[i](u), lanes[i](u + 0.02)
			moons[i](CFrame.lookAt(at, nxt) * A(0, 0, i == 1 and 0.62 or -0.62), size, w)
		end
		run(c, hit, function(k, dt, t)
			local s1, s2 = smooth(seg(t, ONE0, ONE1)), smooth(seg(t, TWO0, TWO1))
			local coil = smooth(seg(t, ONE1 + 0.04, TWO0))
			face(p, "Open", (s1 < 1 or (s2 > 0 and s2 < 1)) and "Open" or "Smirk")
			p.swords, g.draw = 1, 0
			local yaw = s2 > 0 and lerp(turns[2][1], turns[2][2], s2) or lerp(turns[1][1], turns[1][2], s1)
			local lean = rad(lerp(lerp(-9, 5, s1), -17, s2) - 3 * coil * (1 - s2))
			p.cf = body(pos, yaw, S, (-0.3 + 0.36 * s1 - 0.32 * s2) * S, lean)
			plant(p, 0.6, lerp(lerp(0.3, -0.25, s1), 0.5, s2), 0.3 - 0.2 * s1 + 0.2 * s2, lean)
			p.rh = s2 > 0 and slashHold(HIGH_R, LOW_L, s2) or slashHold(LOW_L, HIGH_R, s1)
			g.bend = HIP_BEND * 0.8 * (s2 > 0 and s2 or 1 - s1)
			g.wind, g.squint, g.aura = lerp(0.5, 0.95, math.max(sin(s1 * pi), sin(s2 * pi), 0.35)), 0.2, 1
			g.coil = 1.1 * smooth(seg(t, 0.45, 0.56))
			breeze(c, dt, 0.09, (s2 > 0 and 0.12 or -0.12) * (1 - (s2 > 0 and s2 or s1)))
			for i = 1, 2 do
				local s = i == 1 and s1 or s2
				local t0 = i == 1 and ONE0 or TWO0
				if s > 0 and c.once("cut" .. i) then
					frame[i] = CFrame.new(pos + mid) * A(0, (turns[i][1] + turns[i][2]) / 2, 0) * A(rad(-4), 0, 0)
					FX.Sound("slash", i == 1 and 1 or 0.85, 1.5); FX.Sound("swing", 0.9, 1.1); FX.Shake(1.1); FX.SpeedLines(0.16, CRIMSON)
				end
				if frame[i] then -- the arc the point of the sabre leaves hanging
					local line = i == 1 and tipLine(frame[i], S, LOW_L, HIGH_R) or tipLine(frame[i], S, HIGH_R, LOW_L)
					local tail = smooth(seg(t, t0 + 0.1, t0 + 0.34))
					arcs[i](line, tail, math.max(s, 0.02), 1.7 * (1 - 0.6 * tail), 1.2)
				end
				local u = seg(t, GO[i], hit)
				u = i == 1 and u ^ 1.15 or u
				if t >= GO[i] then
					if c.once("off" .. i) then
						hoop(CFrame.lookAt(lanes[i](0.03), lanes[i](0.08)) * A(pi / 2, 0, 0), 0.8, 7, CRIMSON, 0.28, INK, true)
						for x = -1, 1, 2 do FX.Puffs(pos + V(x * 3.4, 0.4, -1.5), 3, 4, 1.1, DUST, 0.45, 1.2) end
						FX.Sound("energyBlast", 1.3 - i * 0.15, 0.9)
					end
					moonAt(i, u, lerp(4.8, 9.6, out(u)), lerp(2.8, 5.6, out(u)))
					wakes[i](lanes[i], math.max(0, u - 0.36), u, 1.5, 1.8)
					if every(t + i * 0.02, dt, 18) then
						local at = lanes[i](u)
						FX.Puffs(V(at.X, FLOOR + 0.5, at.Z), 2, 3.4, 1.1, DUST, 0.4, 1.8); FX.Burst(at, "spark", 4, BONE, CRIMSON, 14, 0.9, 0.3)
					end
				end
			end
			if t > 0.9 and c.once("open") then clear(false) end
			local e = smooth(seg(t, 0.84, 1.36))
			cam(eye2:Lerp(eye3, e), look2:Lerp(look3, e), lerp(60, 57, e), side * lerp(-5, 2, e))
		end)

		-- 3. they shut
		CameraRig.Hit(1.4); FX.ImpactFrame(CRIMSON, 0.5); FX.Shake(1.3)
		FX.Sound("cleave", 0.9, 1.6); FX.Sound("slash", 0.7, 1.4); FX.Sound("sub", 0.8, 1.1)
		local star = shockStar(c, "CaptainStar", INK, { INK, CRIMSON, BONE }, 14)
		local mark = brand(c, "CaptainX", { 0.8, pi - 0.8 })
		local chest = V(BOSS.X, FLOOR + 9.5, BOSS.Z + 9)
		local under = V(to.X, FLOOR, to.Z)
		shock(under, 17, 0.45)
		FX.Burst(chest, "spark", 15, BONE, CRIMSON, 56, 1.3, 0.42); FX.Puffs(under + V(0, 0.5, 0), 9, 10, 1.5, DUST, 0.5, 1.8)
		local chunks = rubble(c, "CaptainRubble", 10, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return under + V(0, 0.4, 0), V(cos(a) * 13, rng:NextNumber(9, 18), sin(a) * 13)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0.02, 0.24)
			for i, moon in moons do -- through one another
				local sgn = i == 1 and -1 or 1
				moon(x < 1 and CFrame.lookAt(to + V(sgn * 7 * x, 1 + 2.5 * x, -2 * x), to + V(sgn * 20, 4, -8)) * A(0, 0, sgn * -0.8) or nil, 8.4 + 1.6 * x, 4.4 * (1 - x * x))
				wakes[i](lanes[i], lerp(0.64, 1, x), 1, 1.5 * (1 - x), 1.8)
				arcs[i]()
			end
			star(chest, 12, seg(T, 0, 0.36)); mark(chest + V(0, 0, 2), 17, 4.4, seg(T, 0, 0.52)); chunks(T)
			if T > 0.05 and T < 0.3 and every(t, 1 / 60, 20) then FX.Burst(to + V(rng:NextNumber(-5, 5), 2, 2), "spark", 3, ROSE, BLOOD, 10, 0.8, 0.35) end
			local calm = smooth(seg(k, 0.1, 0.8))
			face(p, "Open", "Smirk")
			local lean = rad(-20 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body(pos:Lerp(home, calm), 0.7 * (1 - calm), S, -0.26 * S * (1 - calm), lean)
			plant(p, lerp(0.6, 0.42, calm), 0.5 * (1 - calm), 0.3 * (1 - calm), lean)
			-- round to the hip, and home it goes
			local back = smooth(seg(k, 0.1, 0.5))
			local seated = smooth(seg(k, 0.5, 0.68))
			p.swords = seated <= 0 and 1 or 0
			g.draw = 0.7 * (1 - seated)
			if seated >= 1 and c.once("click") then FX.Sound("tick", 0.9, 1.3); FX.Sound("steel", 1.5, 0.7) end
			local free = smooth(seg(k, 0.74, 1))
			p.rh = (hold(LOW_L):Lerp(hold({ at = HIP.at - SHEATH * 0.7, dir = SHEATH }), back) + V(0, 0, -0.3) * sin(back * pi)):Lerp(hold(HIP), seated):Lerp(reach(1.28, -0.3, -0.25), free)
			g.bend, g.wind, g.squint, g.aura = HIP_BEND * (1 - free), lerp(0.6, 0.1, calm), 0, 1 - back
			g.coil = 0
			settle(seg(k, 0.42, 0.97), eye3, look3, 57, side * 2)
		end)
		star(); mark(); chunks()
	end

	------------------------------------------------------------------ R: from one corner of the sky to the other
	-- ten studs of crimson with a white heart, laid along a line: whole while it rips, two halves once it has
	local function cleave(c: any): (((number) -> Vector3)?, number?, number?, number?, number?, Vector3?) -> ()
		local N = 52
		local ragged: { number } = {}
		for i = 1, N do ragged[i] = 1 + (i % 2 == 0 and 0.03 or -0.03) * rng:NextNumber(0.3, 1.3) end
		local function shape(u: number): number
			return math.min(1, (1 - u) * 4.5 + 0.03) * math.min(1, u * 6 + 0.06) * ragged[clamp(floor(u * N) + 1, 1, N)]
		end
		local rim, mid, heart = inked(c, "CaptainCleave", INK, BLOOD, 0.35), inked(c, "CaptainCleaveMid", nil, CRIMSON, 0.2), inked(c, "CaptainCleaveHeart", nil, BONE, 0.05)
		local halves: { any } = {}
		for i = 1, 2 do
			halves[i] = { ribbon(rim, N, { { BLOOD, 1 } }, shape), ribbon(mid, N, { { CRIMSON, 0.8 } }, shape, 1), ribbon(heart, N, { { BONE, 0.32 } }, shape, 2) }
		end
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?, part: number?, off: Vector3?)
			for i, set in halves do
				local split = part or 0
				if not at or (i == 2 and split <= 0) then
					for _, draw in set do draw() end
					continue
				end
				local push = split > 0 and (off or Vector3.zero) * (i == 1 and -split or split) or Vector3.zero
				local wide = split > 0 and (w or 0) * 0.5 or w
				local function line(u: number): Vector3 return at(u) + push end
				for _, draw in set do draw(line, tail, head, wide) end
			end
		end
	end
	-- what it leaves in the asphalt: a jagged black trench, crimson at the bottom
	local function trench(c: any, a: Vector3, b: Vector3): (number?, number?) -> ()
		local m = inked(c, "CaptainTrench")
		local N = 26
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local pts: { Vector3 } = {}
		for i = 0, N do pts[i + 1] = a:Lerp(b, i / N) + across * ((i % 2 == 0 and 1 or -1) * rng:NextNumber(0.25, 1.1)) end
		local rows: { any } = {}
		for i = 1, N do rows[i] = { solid(m, "box", INK), solid(m, "box", CRIMSON) } end
		return function(head: number?, w: number?)
			for i, r in rows do
				local live = head and w and w > 0.03 and i / N <= head + 0.001
				for j, q in r do
					if not live then q.CFrame = AWAY continue end
					local wide = (w :: number) * (j == 1 and 1 or 0.36) * (0.55 + 0.45 * sin(pi * i / (N + 1)))
					local p0, p1 = pts[i], pts[i + 1]
					q.Size = V(wide, 0.06, (p1 - p0).Magnitude + wide * 0.35)
					q.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) + V(0, 0.1 + j * 0.05, 0)
				end
			end
		end
	end
	-- painted storm clouds over the far end of the street, in two halves along the line of the cut.
	-- open = 0 one lid of cloud, 1 = torn apart with the light behind it; size shrinks them away
	local function heavens(c: any, flip: number): (number?, number?, number?) -> ()
		local C = V(0, FLOOR + 47, BOSS.Z - 32)
		local along = V(flip * cos(0.72), sin(0.72), 0)
		local across = V(-along.Y, along.X, 0)
		local tones = { hex("54283A"), hex("74344A") } -- flat paint, or the night swallows them
		local banks = { inked(c, "CaptainCloudsA", INK, tones[1], 0.1), inked(c, "CaptainCloudsB", INK, tones[2], 0.1) }
		local lit, glow = inked(c, "CaptainCloudsLit", nil, hex("D0606A"), 0.1), inked(c, "CaptainRift", nil, ROSE, 0.35)
		local list: { any } = {}
		for row = 1, 4 do
			for i = 1, 12 do
				local x = (i - 6.5) * 14 + (row % 2) * 7
				local at = V(x, (row - 2.5) * 11 + rng:NextNumber(-2, 2), row * 1.2)
				local s = rng:NextNumber(0.85, 1.25)
				local side = at:Dot(across) >= 0 and 1 or -1
				table.insert(list, { p = solid(banks[1 + (i + row) % 2], "ball", tones[1 + (i + row) % 2]), at = at, size = V(23, 13.5, 7) * s, side = side, seed = i + row * 3 })
				if (i + row) % 3 == 0 then -- lit from below, like a brush stroke
					table.insert(list, { p = solid(lit, "ball", hex("D0606A")), at = at + V(2, -3.4, 3), size = V(14, 4.2, 4) * s, side = side, seed = i + row * 3 })
				end
			end
		end
		local rift = ribbon(glow, 18, { { CRIMSON, 1 }, { ROSE, 0.6 }, { BONE, 0.3 } })
		return function(open: number?, t: number?, size: number?)
			if not open or not t or not size or size < 0.04 then
				for _, q in list do q.p.CFrame = AWAY end
				rift()
				return
			end
			for _, q in list do
				local drift = V(sin(t * 0.8 + q.seed) * 0.9, sin(t * 1.1 + q.seed * 2) * 0.4, 0)
				q.p.Size = q.size * size
				q.p.CFrame = CFrame.new(C + q.at + drift + (across * 17 + along * 5) * q.side * open)
			end
			rift(function(u: number): Vector3 return C + along * (u - 0.5) * 150 - V(0, 0, 7) end, 0, 1, 21 * open * size)
		end
	end
	function scenes.SkySplittingDiagonal(c)
		local small, home, ball = c.S, c.pos, c.data.BallPosition
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 9, 19)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -40)
		clear(true)
		local g = gear(c)
		p.bladeR = seat(S)
		local bolts = storm(c, "CaptainVolt", 8, 10)
		local sky = storm(c, "CaptainSky", 6, 13)
		local flip = ball.X > 0 and -1 or 1 -- the server cuts from the corner on the ball's far side
		local clouds = heavens(c, flip)
		local function still()
			for i = 1, 8 do bolts(i) end
			for i = 1, 6 do sky(i) end
		end
		-- dark wind that circles him
		local gust = inked(c, "CaptainWind", INK, BLOOD, 0.7)
		local winds: { any } = {}
		for i = 1, 6 do winds[i] = ribbon(gust, 12, GALE) end
		local function gale(at: Vector3?, wide: number, power: number, t: number)
			for i, draw in winds do
				if not at or power < 0.04 then draw() continue end
				local a0, r, h = t * (4.2 + i % 3) + i * 2.1, wide * (0.85 + 0.14 * (i % 3)), 0.6 + i * 1.25
				draw(function(u: number): Vector3
					local a = a0 + u * 1.7
					return at + V(cos(a) * r, 0.3 + h * (0.5 + 0.5 * sin(a)) ^ 1.8, sin(a) * r) -- low where it passes in front of him
				end, 0, 1, 0.55 * power, 1.4)
			end
		end
		local lampPart = keep(c, solid(FX.Folder, "box", INK)) -- red light on his back
		lampPart.Name, lampPart.Transparency, lampPart.Size = "CaptainRim", 1, V(0.2, 0.2, 0.2)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows, lamp.Parent = CRIMSON, 18, 2.4, false, lampPart
		FX.Mood(BLOOD, -0.36, 0.35, -0.2)

		-- 1. a hand on the hilt, in no hurry
		local CALM, STORM, LEAP = 1.0, 2.1, 3.7
		local eye1, look1 = pos + mid + V(-7.4, -2.5, -10.4), pos + mid + V(-0.9, 0.3, -0.4)
		run(c, CALM, function(k, dt, t)
			local e = smooth(seg(k, 0.12, 0.5))
			face(p, "Open", "Smirk")
			local lean = rad(-3 * e)
			p.cf = body(pos, 0.42, S, -0.12 * S * e, lean)
			plant(p, 0.46 + 0.14 * e, 0.2 * e, 0.12 * e, lean)
			p.swords, g.draw = 0, 0.1 * smooth(seg(k, 0.72, 0.9))
			p.rh = reach(1.28, -0.42, -0.15):Lerp(hold({ at = HIP.at - SHEATH * g.draw, dir = SHEATH }), e) + V(0, 0, -0.55) * sin(e * pi)
			g.bend, g.wind, g.squint = HIP_BEND * e, 0.75 + 0.2 * sin(t * 7), 0.65
			breeze(c, dt, 0.05 + 0.05 * sin(t * 9), 0.13 + 0.08 * sin(t * 13))
			lampPart.CFrame = CFrame.new(pos + mid + V(2.5, 2.5, 4))
			if c.once("hush") then FX.Sound("wind", 0.6, 1, 1); FX.Sound("void", 0.7, 0.8, 0.9) end
			if e >= 1 and c.once("grip") then FX.Sound("tick", 0.8, 1.2) end
			if k > 0.78 and c.once("glint") then
				spark(p.cf * ((MOUTH + V(-0.12, 0.08, -0.1)) * S), 1.6, BONE); FX.Sound("steel", 1.2, 1.1)
			end
			for i = 1, 8 do -- feeling their way over the asphalt
				local n = floor(t * 7 + i * 0.4)
				if (n + i) % 3 == 0 or k < 0.08 then bolts(i) continue end
				local a = i * 0.785 + math.noise(n * 0.7, i * 1.3) * 1.5
				local d = V(cos(a), 0, sin(a))
				local r0 = 3 + 3 * abs(math.noise(n * 1.9, i * 0.6))
				bolts(i, pos + d * r0 + V(0, 0.2, 0), pos + d * (r0 + 4 + 4 * k) + V(0, 0.3 + (d.Z > 0 and 1.5 * k or 0), 0), 0.3 + 0.35 * k, 0.8, t)
			end
			cam(eye1:Lerp(look1, 0.26 * smooth(k)), look1, lerp(47, 42, k), lerp(-5, -1, k))
		end)

		-- 2. steel, and the storm comes up out of the street for it
		local UP: Hold = { at = V(1.32, 0.05, -0.8), dir = V(0.22, 1, -0.2) }
		local eye2, look2 = pos + mid + V(-4.6, -2.5, -13.5), pos + mid + V(0.5, 2.9, 0)
		local strikes = { { -14, 15, 0.04, 0.4 }, { 13, 17, 0.14, 0.52 }, { -23, 23, 0.26, 0.66 }, { 24, 22, 0.36, 0.78 }, { -9, 24, 0.5, 1.01 }, { 11, 25, 0.62, 1.01 } }
		run(c, STORM, function(k, dt, t)
			local whip = smooth(seg(k, 0.02, 0.17))
			local up = smooth(seg(k, 0.18, 0.4))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(-3, 4, up))
			p.cf = body(pos + V(sin(t * 61), 0, 0) * 0.05 * up, lerp(0.42, 0.1, up), S, -0.16 * S, lean)
			plant(p, 0.64, 0.24, 0.16, lean)
			p.swords, g.draw = 1, 0
			p.rh = slashHold(LOW_L, HIGH_R, whip):Lerp(hold(UP, V(0, 0.2, -1)), up)
			g.bend = (HIP_BEND * (1 - whip)):Lerp(V(0.4, -0.35, 0.05), up)
			g.wind, g.squint = 0.95, 0.3
			g.aura, g.coil = smooth(seg(k, 0.35, 0.6)), 1.35 * smooth(seg(k, 0.4, 0.75))
			breeze(c, dt, 0.12, 0.09 * sin(t * 17))
			gale(pos, 6.4, 0.7, t)
			lampPart.CFrame = CFrame.new(pos + mid + V(3, 3, 4.5))
			lamp.Brightness = 3 + 2 * g.coil
			if c.once("out") then FX.Sound("draw", 0.8, 1.6); FX.Sound("slash", 1.1, 1.2); FX.Sound("charge", 0.7, 1); FX.Shake(0.9); FX.SpeedLines(0.2, CRIMSON) end
			if whip > 0.7 and c.once("ting") then spark(g.tip, 2.6, BONE) end
			for i, q in strikes do -- pillars, from the ground up
				if k < q[3] or k > q[4] then sky(i) continue end
				local foot = V(clamp(G.X + q[1], -33, 33), FLOOR, G.Z + q[2])
				local age = (k - q[3]) / (q[4] - q[3])
				sky(i, foot, foot + V(i % 2 == 0 and 5 or -5, 48, 4), 6 * (1 - 0.8 * age ^ 3), 3.8, t, math.min(1, age * 6 + 0.1))
				if c.once("hit" .. i) then
					FX.Sound("thunder", 0.7 + i * 0.07, 1.2); FX.Shake(1.15); lamp.Brightness = 9
					hoop(foot + V(0, 0.3, 0), 1, 11, CRIMSON, 0.4); FX.Puffs(foot + V(0, 0.5, 0), 5, 6, 1.6, DUST, 0.5, 2.4)
				end
			end
			if g.coil > 0.4 and c.once("answer") then
				FX.Sound("thunder", 0.8, 1.4); FX.Flash(CRIMSON, 0.22, 0.2); FX.Shake(1.2); spark(g.tip, 4.4, ROSE); shock(pos, 15, 0.42)
			end
			for i = 1, 8 do
				if i <= 3 and up > 0.5 then -- out of the ground into the steel
					local a = i * 2.1 + floor(t * 12) * 0.9
					bolts(i, pos + V(3 + cos(a) * 3, 0.2, sin(a) * 3), g.root:Lerp(g.tip, 0.2 * i), 0.7, 1, t)
				else
					local a = i * 0.785 + 0.8 + floor(t * 13) * 1.1
					bolts(i, pos + V(cos(a) * 2.8, 0.2, sin(a) * 2.8), pos + V(cos(a) * 8, 0.4 + (sin(a) > 0 and 2 or 0), sin(a) * 8), 0.75, 0.9, t)
				end
			end
			cam(eye2 + V(0.6, 0.1, -2) * smooth(k), look2, lerp(56, 61, out(k)), lerp(6, 1, k))
		end)
		still(); gale(nil, 1, 0, 0)

		-- 3. off the ground, and time forgets to follow
		FX.Mood(BLOOD, -0.26, 0.3, -0.12)
		local RAISE: Hold = { at = V(1.08, 1.16, -0.25), dir = V(0.3, 1, 0.12) }
		local TOP = 9.5
		local L = V(clamp(G.X * 0.4 - flip * 4.5, -12, 12), FLOOR, 0)
		local dust = rubble(c, "CaptainLift", 16, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return pos + V(cos(a) * 3, 0.4, sin(a) * 3 - 1), V(cos(a) * 7, rng:NextNumber(15, 24), sin(a) * 7 - 8)
		end)
		local GO = STORM + 0.18
		local side = flip -- the lens stays clear of the raised arm
		local seen = pos + mid
		run(c, LEAP, function(k, dt, t)
			local slow = seg(t, GO, LEAP)
			local fly = 0.42 * out(seg(slow, 0, 0.22), 2) + 0.58 * slow -- a burst, then he hangs there drifting
			local rise = fly * (2 - fly)
			local crouch = sin(seg(t, STORM, GO + 0.12) * pi)
			local high = smooth(seg(t, STORM, GO + 0.3))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(-6, 10, rise))
			p.cf = body(G:Lerp(L, fly) + V(0, TOP * rise, 0), 0.2, S, -0.34 * S * crouch, lean)
			if slow <= 0 then plant(p, 0.64, 0.25, 0.34 * crouch, lean)
			else p.rf, p.lf = CFrame.new(0.42, -1.12, -0.42 - 0.2 * rise) * A(rad(-20), 0, 0), CFrame.new(-0.4, -1.32, 0.5 + 0.2 * rise) * A(rad(-45), 0, 0) end
			p.squash = V(1 - 0.05 * sin(slow * pi), 1 + 0.08 * sin(slow * pi), 1)
			p.swords, g.draw = 1, 0
			p.rh = hold(UP, V(0, 0.2, -1)):Lerp(hold(RAISE, V(0, 0.4, -1)), high)
			g.bend = V(0.4, -0.35, 0.05):Lerp(V(0.42, 0.1, 0.12), high)
			g.wind, g.squint = 0.7, 0.35
			g.aura, g.coil = 1 + 0.25 * slow, 1.35
			breeze(c, dt, 0.07, 0.05 * sin(t * 6))
			lampPart.CFrame = CFrame.new(p.cf.Position + V(3, 3, 4.5)); lamp.Brightness = 5
			if slow > 0 and c.once("leap") then
				FX.Sound("jump", 0.7, 1.4); FX.Sound("lunge", 0.6, 1.4); FX.Shake(1.3)
				shock(G, 15, 0.7); FX.Puffs(G + V(0, 0.4, 0), 9, 8, 1.5, DUST, 0.9, 1.6)
			end
			if slow > 0.2 and c.once("hang") then FX.Sound("void", 0.55, 1.2, 1.2); FX.Sound("wind", 0.45, 1, 1.2) end
			dust(slow > 0 and (t - GO) * 0.52 or nil)
			for i = 1, 6 do -- pillars that hold their shape far longer than lightning should
				local born = GO + 0.08 + (i - 1) * 0.2
				local age = (t - born) / 0.75
				if age <= 0 or age >= 1 then sky(i) continue end
				local foot = V((i % 2 == 0 and 1 or -1) * (9 + i * 3), FLOOR, G.Z + 12 + i * 2)
				sky(i, foot, foot + V(i % 2 == 0 and 6 or -6, 52, 3), 5.5 * (1 - age ^ 2), 3.8, t * 0.35, math.min(1, age * 5))
			end
			for i = 1, 8 do
				if i > 4 or slow <= 0 then bolts(i) continue end -- a tail of sparks off his heels
				local a = i * 1.57 + floor(t * 6)
				local at = p.cf.Position + V(0, -1.5, 1.5)
				bolts(i, at, at + V(cos(a) * 3.5, -3 - i % 2 * 2, 5 + 2 * sin(a)), 0.6, 1, t * 0.4)
			end
			seen = seen:Lerp(p.cf.Position, 1 - math.exp(-dt * 13))
			local eye = seen + V(side * lerp(-8.2, -5.6, slow), lerp(-3, -3.8, slow), lerp(-11, -9.5, slow))
			cam(V(eye.X, math.max(FLOOR + 1.1, eye.Y), eye.Z), seen + V(side * 0.5, 1.5, 0), lerp(56, 50, slow), side * lerp(-7, 4, slow))
		end)
		still(); dust()

		-- 4. not a sound. then one cut
		clear(false)
		FX.Mood(BLOOD, -0.12, 0.12, -0.2)
		FX.Sound("tick", 0.5, 1.4)
		local AIR = L + V(0, TOP, 0)
		local half = GameConfig.ARENA_WIDTH / 2 - 2
		local a0, b0 = V(-flip * half, FLOOR, GameConfig.PADDLE_Z - 8), V(flip * half, FLOOR, BOSS.Z - 4)
		local along = (b0 - a0).Unit
		local across = V(-along.Z, 0, along.X)
		local function line(u: number): Vector3 return a0:Lerp(b0, u) + V(0, 4.6 + 2.4 * u, 0) end
		local band, moon, split = cleave(c), crescent(c, "CaptainMoon"), trench(c, a0, b0)
		local ink = inked(c, "CaptainArc", INK, CRIMSON, 0.85)
		local arc = ribbon(ink, 24, ARC)
		local rend = brand(c, "CaptainRend", { flip > 0 and pi - 0.72 or 0.72 })
		local A4: Hold = flip > 0 and RAISE or { at = V(-0.5, 1.35, -0.6), dir = V(-0.6, 1, 0.3) }
		local B4: Hold = flip > 0 and { at = V(-0.9, -0.62, -1.1), dir = V(-1, -0.7, -0.35) } or { at = V(1.3, -0.55, -0.85), dir = V(1, -0.7, -0.35) }
		local chest = V(BOSS.X, FLOOR + 10, BOSS.Z + 8)
		local eye4, look4 = V(flip * 4, FLOOR + 8, 19), V(flip * 1.5, FLOOR + 19, BOSS.Z)
		local eyeC = V(flip * 5, FLOOR + 14, 25)
		local swingFrame: CFrame? = nil
		local DRAWN = LEAP + 0.2
		run(c, hit, function(_, dt, t)
			local coil, cut = smooth(seg(t, LEAP, DRAWN)), smooth(seg(t, DRAWN, DRAWN + 0.1))
			face(p, "Open", cut > 0 and "Open" or "Smirk")
			p.cf = body(AIR, flip * lerp(-0.4 * coil, 0.5, cut), S, 0, rad(lerp(12, -22, cut)))
			p.rf, p.lf = CFrame.new(0.5, -1.2, -0.6 + 0.7 * cut) * A(rad(-15), 0, 0), CFrame.new(-0.42, -1.3, 0.7) * A(rad(-50), 0, 0)
			p.squash = Vector3.one
			p.rh = cut > 0 and slashHold(A4, B4, cut) or hold(RAISE, V(0, 0.4, -1)):Lerp(hold(A4, V(0, 0.4, -1)), coil)
			g.bend = V(0.42, 0.1, 0.12) * (1 - cut)
			g.wind, g.aura, g.coil = lerp(0.3, 1.1, cut), 1.25, 1.35 * (1 - cut)
			lampPart.CFrame = CFrame.new(p.cf.Position + V(0, 4, 5)); lamp.Brightness = 4
			clouds(0, t, 1)
			if cut > 0 and c.once("cut") then
				swingFrame = CFrame.new(p.cf.Position) * A(0, flip * 0.05, 0) * A(rad(-6), 0, 0)
				FX.Sound("cleave", 0.7, 1.8); FX.Sound("lunge", 0.5, 1.5); FX.Shake(1.2); FX.SpeedLines(hit - t + 0.08, BONE)
			end
			if swingFrame then
				arc(tipLine(swingFrame, S * 1.35, A4, B4), 0, math.max(cut, 0.02), 4.6, 1.15)
			end
			local u = seg(t, DRAWN + 0.03, hit)
			if u > 0 then
				if c.once("rip") then FX.Sound("blastBig", 0.8, 1.4); FX.Sound("thunder", 0.8, 1.2) end
				band(line, 0, math.max(u, 0.02), 10 * (1 + 0.03 * sin(t * 50)))
				moon(u < 0.99 and CFrame.lookAt(line(u) + V(0, 1.2, 0), line(u + 0.05) + V(0, 1.2, 0)) * A(0, 0, flip * -0.95) or nil, 9.5, 4.6)
				split(u, 2)
				if every(t, dt, 18) then
					local at = line(u)
					for s = -1, 1, 2 do FX.Puffs(V(clamp(at.X + across.X * s * 5, -35, 35), FLOOR + 0.6, at.Z + across.Z * s * 5), 3, 5, 1.6, DUST, 0.5, 2) end
					FX.Burst(at, "spark", 6, BONE, CRIMSON, 30, 1.3, 0.35)
				end
			end
			local e = smooth(seg(t, LEAP, DRAWN)) * 0.12 + 0.88 * smooth(seg(t, DRAWN, hit))
			cam(eye4:Lerp(eyeC, e), look4, lerp(60, 66, e), flip * lerp(-6, 2, e))
		end)

		-- 5. the street in two, the boss under it, and the sky above him in two
		CameraRig.Hit(1.5); FX.ImpactFrame(CRIMSON, 0.6); FX.Shake(1.3)
		FX.Sound("blastBig", 0.6, 1.9); FX.Sound("cleave", 0.6, 1.7); FX.Sound("sub", 0.5, 1.6); FX.Sound("rock", 0.7, 1.3)
		FX.Mood(BLOOD, -0.02, 0.3, 0)
		local star = shockStar(c, "CaptainStar", INK, { INK, CRIMSON, BONE }, 16)
		for i = 1, 3 do shock(a0:Lerp(b0, i * 0.27 + 0.08), 13 + i * 2, 0.45 + i * 0.05) end
		shock(V(BOSS.X, FLOOR, BOSS.Z + 5), 18, 0.6)
		FX.Burst(chest, "spark", 15, BONE, CRIMSON, 60, 1.7, 0.5)
		local chunks = rubble(c, "CaptainRubble", 34, function(i: number): (Vector3, Vector3)
			local s = i % 2 == 0 and 1 or -1
			return a0:Lerp(b0, clamp(0.05 + i / 36 + rng:NextNumber(-0.02, 0.02), 0, 1)) + V(0, 0.5, 0), across * s * rng:NextNumber(4, 15) + V(0, rng:NextNumber(12, 26), 0) + along * rng:NextNumber(-3, 5)
		end)
		local rip = V(flip * cos(0.72), sin(0.72), 0)
		local ripSide = V(-rip.Y, rip.X, 0)
		local over = V(0, FLOOR + 47, BOSS.Z - 24)
		watch(c, function(_, t)
			local T = t - hit
			local open = out(seg(T, 0.05, 0.6), 3)
			local shut = 1 - smooth(seg(T, 0.85, 1.2))
			clouds(open, t, shut)
			local gone = seg(T, 0.14, 0.66)
			if T < 0.12 then band(line, 0, 1, 10.6)
			elseif gone < 1 then band(line, 0.5 * inn(gone, 2), 1, 10 * (1 - gone ^ 1.6), 0.16 + 0.84 * out(gone, 2), across * 6.5 + V(0, 0.6, 0))
			else band() end
			moon()
			local fade = seg(T, 0, 0.2)
			if swingFrame then arc(fade < 1 and tipLine(swingFrame, S * 1.35, A4, B4) or nil, fade, 1, 4.6 * (1 - fade), 1.15) end
			split(1, 2.2 * (1 - smooth(seg(T, 0.8, 1.25))))
			star(chest, 15, seg(T, 0, 0.42)); rend(chest + V(0, 1, 3), 23, 4.4, seg(T, 0, 0.62)); chunks(T)
			for i = 1, 6 do -- what still jumps across the gap in the sky
				if T < 0.12 or T > 1 or (floor(t * 9) + i) % 4 == 0 then sky(i) continue end
				local m = over + rip * ((i - 3.5) * 13)
				sky(i, m + ripSide * 17 * open, m - ripSide * 17 * open + rip * 6, 2.6 * (1 - T), 3.4, t * 0.7)
			end
			for i = 1, 8 do
				if T > 1 then bolts(i) continue end
				local n = floor(t * 10) + i * 5
				local m = (n * 0.618) % 0.86
				local d = (i % 2 == 0 and 1 or -1) * across
				bolts(i, line(m) - V(0, 4, 0), line(m + 0.14) + d * (4 + 5 * abs(math.noise(n * 1.7))) - V(0, 4 - i % 3 * 2, 0), 1.2 * (1 - T), 1.5, t)
			end
			if T < 0.5 and c.once("ash" .. floor(T * 14)) then
				local at = a0:Lerp(b0, (floor(T * 14) * 0.382 + 0.1) % 1)
				FX.Puffs(at + V(0, 0.6, 0), 4, 7, 1.6, DUST, 0.5, 2); FX.Burst(at + V(0, 2, 0), "spark", 5, ROSE, BLOOD, 16, 1, 0.45, V(0, 8, 0))
				FX.Shake(1.2 * (1 - T))
			end
			-- he comes down already putting it away
			local hop = smooth(seg(T, 0.42, 0.98))
			p.scale = lerp(S, small, hop)
			p.bladeR = seat(p.scale)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-22 * (1 - hop))
			p.cf = body(AIR:Lerp(home, hop), flip * 0.5 * (1 - hop), p.scale, 2.2 * sin(hop * pi), lean)
			plant(p, lerp(0.56, 0.42, hop), 0.6 * (1 - hop), 0.1 * (1 - hop), lean)
			local back, seated, free = smooth(seg(T, 0.5, 0.82)), smooth(seg(T, 0.86, 1.02)), smooth(seg(T, 1.12, 1.32))
			p.swords = seated <= 0 and 1 or 0
			g.draw = 0.7 * (1 - seated)
			if seated >= 1 and c.once("click") then FX.Sound("tick", 0.9, 1.4); FX.Sound("steel", 1.5, 0.8) end
			p.rh = (hold(B4):Lerp(hold({ at = HIP.at - SHEATH * 0.7, dir = SHEATH }), back) + V(0, 0, -0.4) * sin(back * pi)):Lerp(hold(HIP), seated):Lerp(reach(1.28, -0.3, -0.25), free)
			g.bend, g.wind, g.squint = HIP_BEND * back * (1 - free), lerp(1.1, 0.1, hop), 0
			g.aura, g.coil = 1.25 * (1 - back), 0
			lamp.Brightness = 4 * (1 - seg(T, 0, 0.5))
			local drift = smooth(seg(T, 0, 0.7))
			settle(seg(T, 0.66, last - hit - 0.03), eyeC + V(0, 1.5, 2.5) * drift, look4 + V(0, 2, 0) * drift, 66, flip * 2)
		end)
		band(); split(); star(); rend(); chunks(); clouds()
	end

	return scenes
end
