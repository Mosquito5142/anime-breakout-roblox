--!strict
-- Blade Corps. The Checkered Scar Swordsman: RipplingWaterSlash, SunfireCircleDance and FigureEightFlameWyrm.
-- Woodblock-print water and layered sunfire: flat paint, ink outlines, SmoothPlastic only.
-- In the R a sculpted flame wyrm comes out of the ring his black katana draws, and wraps itself round the ball.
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
local WATER, DEEP, FOAM, NAVY = hex("3FA9F5"), hex("1F5F99"), hex("F4F8FF"), hex("0E2A47")
local ORANGE, GOLD, CREAM, BLOOD = hex("FF7A2A"), hex("FFC04A"), hex("FFF1B0"), hex("8A1C14")
local HAORI, STRIPE, INK = hex("1F6F78"), hex("E8E1CF"), hex("141414")
local MIST, DUST, SMOKE = hex("BFE0FA"), hex("CDBDB4"), hex("C9A595")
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
	local function spark(at: Vector3, size: number, color: Color3, ink: Color3?)
		for i, l in { { 1.25, ink or BLOOD }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end

	------------------------------------------------------------------ water and fire
	-- three flat paints that lie on top of each other: only the outermost carries the ink line
	local function paint(c: any, name: string, water: boolean?): { Model }
		if water then return { inked(c, name, NAVY, DEEP, 0.3), inked(c, name .. "Mid", nil, WATER, 0.3), inked(c, name .. "Foam", nil, FOAM, 0.15) } end
		return { inked(c, name, BLOOD, ORANGE, 0.35), inked(c, name .. "Mid", nil, GOLD, 0.25), inked(c, name .. "Core", nil, CREAM, 0.1) }
	end
	type Tones = { any } -- { colour, share of the width, paint group }
	local SUN: Tones, STREAM: Tones = { { ORANGE, 1, 1 }, { GOLD, 0.62, 2 }, { CREAM, 0.26, 3 } }, { { DEEP, 1, 1 }, { WATER, 0.76, 2 }, { FOAM, 0.2, 3 } }
	local BREATH: Tones, WHISKER: Tones = { { MIST, 1, 2 }, { WHITE, 0.66, 3 } }, { { GOLD, 1, 2 } }
	local function min01(x: number): number
		return clamp(x, 0, 1)
	end
	local function tapered(u: number): number
		return 1.05 - 0.75 * u
	end
	local function comet(u: number): number -- thin tail, full head
		return 0.12 + 0.88 * u ^ 0.7
	end
	local function even(): number
		return 1
	end
	-- a flame, claw or horn: a flat point that stands on `at`, looks along `dir` and shows the lens its broad side
	local function tongue(q: any, at: Vector3, dir: Vector3, len: number, wide: number)
		if len < 0.06 or wide < 0.03 then q.CFrame = AWAY return end
		local see = lensFrom(at)
		local x = dir:Cross(see)
		x = x.Magnitude > 0.05 and x.Unit or V(1, 0, 0)
		q.Size = V(wide, len, math.max(0.08, wide * 0.4))
		q.CFrame = CFrame.fromMatrix(at + dir * len * 0.46, x, dir)
	end
	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); lead < 1 moves the belly to the tail,
	-- each layer goes into the paint group it names; profile = its own width along the line instead of a pointed leaf, above = how many layers lie under it already
	local function ribbon(m: { Instance }, n: number, set: { any }, profile: ((number) -> number)?, above: number?): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m[l[3]], "box", l[1]) end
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

	-- a light at his back, so dark cloth keeps an edge against the night
	local function backlight(c: any, name: string, color: Color3): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = name, 1, V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = color, 18, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), math.min(power, 2.2) * 0.4 end
	end


	-- flames along a line: `lean` says where each one points, h how tall they are
	local function flames(m: { Instance }, n: number): (((number) -> Vector3)?, number, number, number, number, ((number, Vector3) -> Vector3)?) -> ()
		local list: { any } = {}
		for i = 1, n do list[i] = { solid(m[1], "spike", i % 3 == 0 and BLOOD or ORANGE), solid(m[2], "spike", GOLD) } end
		return function(at: ((number) -> Vector3)?, tail: number, head: number, h: number, t: number, lean: ((number, Vector3) -> Vector3)?)
			for i, q in list do
				if not at or not lean or h < 0.05 or head - tail < 0.01 then q[1].CFrame, q[2].CFrame = AWAY, AWAY continue end
				local u = lerp(tail, head, (i - 0.5) / n)
				local p = at(u)
				local dir = lean(u, p).Unit
				local len = h * (0.55 + 0.75 * abs(math.noise(i * 3.7, t * 7))) * (i % 2 == 0 and 1 or 0.7)
				tongue(q[1], p, dir, len, len * 0.42)
				tongue(q[2], p + lensFrom(p) * 0.12, dir, len * 0.6, len * 0.24)
			end
		end
	end
	-- drops, embers or chunks of street: up, over and gone. born says where each one starts and how fast
	local function scatter(m: { Instance }, tones: { any }, shape: string, count: number, size: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local list: { any } = {}
		for i = 1, count do
			local tone = tones[(i - 1) % #tones + 1]
			local at, v = born(i)
			list[i] = { p = solid(m[tone[2]], shape, tone[1]), at = at, v = v, s = size * rng:NextNumber(0.5, 1.3), life = rng:NextNumber(0.6, 1) }
		end
		return function(T: number?)
			for i, q in list do
				local x = T and T / q.life or 1
				if not T or T < 0 or x >= 1 then q.p.CFrame = AWAY continue end
				local small = 1 - seg(x, 0.55, 1)
				if small < 0.03 then q.p.CFrame = AWAY continue end
				local y = math.max(FLOOR + 0.1, q.at.Y + q.v.Y * T - 26 * T * T)
				local flying = V(q.v.X, q.v.Y - 52 * T, q.v.Z)
				local at = V(q.at.X + q.v.X * T, y, q.at.Z + q.v.Z * T)
				q.p.Size = shape == "box" and V(1, 0.7, 1.2) * q.s * small or V(0.8, 0.8, 1.5) * q.s * small
				q.p.CFrame = shape == "box" and CFrame.new(at) * A(T * 7 + i, i, T * 5) or CFrame.lookAt(at, at + flying + V(0, 0, 0.01))
			end
		end
	end
	local SPRAY: Tones, EMBERS: Tones, STONES: Tones = { { FOAM, 3 }, { WATER, 2 }, { FOAM, 3 }, { DEEP, 1 } }, { { ORANGE, 1 }, { GOLD, 2 }, { CREAM, 3 } }, { { hex("4A4650"), 1 }, { hex("6B6470"), 1 } }

	-- a wave off a woodblock print: striped columns that climb, lean over and break into white claws.
	-- cf = the middle of its foot, looking the way it runs
	local CURL = { V(0, 0, 3), V(0, 1.5, 1.75), V(0, 2.75, 0.45), V(0, 3.35, -1), V(0, 2.95, -2.2), V(0, 2.1, -2.75) }
	local function breaker(c: any, m: { Instance }, n: number): (CFrame?, number?, number?, number?) -> ()
		local cols: { any } = {}
		for i = 1, n do
			local q: any = { rows = {}, claws = {}, froth = {} }
			for j = 1, #CURL - 1 do
				local g = j == 5 and 3 or j == 4 and (i % 2 == 0 and 3 or 2) or i % 2 == 0 and 2 or 1
				q.rows[j] = solid(m[g], "box", g == 3 and FOAM or g == 2 and WATER or DEEP)
			end
			for j = 1, 2 do q.claws[j] = solid(m[3], "spike", FOAM) end
			for j = 1, 2 do q.froth[j] = solid(m[3], "ball", FOAM) end
			cols[i] = q
		end
		return function(cf: CFrame?, wide: number?, high: number?, t: number?)
			for i, q in cols do
				if not cf or not wide or not high or not t or high < 0.1 then
					for _, set in q do for _, d in set do d.CFrame = AWAY end end
					continue
				end
				local x = (i - 0.5) / n * 2 - 1
				local z = high / 3.35 * (1 - 0.62 * x * x) * (1 + 0.1 * sin(t * 12 + i * 1.3))
				local function at(j: number): Vector3
					local p = CURL[j]
					return cf * V(x * wide / 2, p.Y * z, p.Z * z + x * x * wide * 0.22)
				end
				local right = cf.RightVector
				for j, d in q.rows do
					local a, b = at(j), at(j + 1)
					local n0 = (b - a):Cross(right)
					d.Size = V(wide / n * 1.14, 0.32 * z + 0.05, (b - a).Magnitude * 1.16)
					d.CFrame = CFrame.lookAt((a + b) / 2, b, n0.Y < 0 and -n0 or n0)
				end
				local lip, crest = at(6), at(4)
				for j, d in q.claws do
					local dir = (cf:VectorToWorldSpace(V((j - 1.5) * 1.1 + x * 0.4, -0.75, -1.1 + 0.3 * sin(t * 15 + i + j)))).Unit
					tongue(d, lip + right * (j - 1.5) * wide / n * 0.8, dir, 1.15 * z, 0.5 * z)
				end
				for j, d in q.froth do
					local s = z * (0.62 + 0.24 * sin(t * 17 + i * 2 + j * 3))
					d.Size = V(1, 0.85, 1) * s
					d.CFrame = CFrame.new((j == 1 and crest or lip) + V(sin(i * 5 + j) * 0.4, 0.3 * z, cos(i * 3 + j) * 0.3))
				end
			end
		end
	end

	-- the sunfire wyrm, eighteen studs of it: horned head, jaw, whiskers, mane, and a body in three layers of flame with fins.
	-- f(v) is the line it swims along, v0 where the head is, nothing is drawn before vmin; gap = studs between joints, R = its girth
	local function wyrm(c: any, name: string): (((number) -> Vector3)?, number?, number?, number?, number?, number?, number?) -> ()
		local m = paint(c, name)
		local dark, lit = inked(c, name .. "Ink", nil, BLOOD, 0.05), inked(c, name .. "Eyes", nil, WHITE, 0)
		local N = 24
		local segs: { any } = {}
		for i = 1, N do
			segs[i] = {
				skin = solid(m[1], "ball", ORANGE), mid = solid(m[2], "ball", GOLD), core = solid(m[3], "ball", CREAM),
				fin = solid(i % 2 == 0 and dark or m[1], "spike", i % 2 == 0 and BLOOD or ORANGE), fin2 = solid(m[2], "spike", GOLD), low = solid(m[1], "spike", ORANGE),
			}
		end
		local tuft: { any } = {}
		for i = 1, 5 do tuft[i] = solid(i % 2 == 0 and m[2] or m[1], "spike", i % 2 == 0 and GOLD or ORANGE) end
		-- the head, in its own space: nose along -Z, one unit = its half width
		local head: { any } = {}
		local function piece(g: Instance, shape: string, color: Color3, size: Vector3, cf: CFrame, jaw: boolean?)
			table.insert(head, { p = solid(g, shape, color), size = size, cf = cf, jaw = jaw })
		end
		local function point(g: Instance, color: Color3, a: Vector3, b: Vector3, w: number, jaw: boolean?) -- a spike from a to b
			local y = (b - a).Unit
			local x = y:Cross(V(0.02, 0.1, 1)).Unit
			piece(g, "spike", color, V(w, (b - a).Magnitude, w), CFrame.fromMatrix((a + b) / 2, x, y), jaw)
		end
		local function bar(g: Instance, color: Color3, a: Vector3, b: Vector3, w: number)
			piece(g, "tube", color, V((b - a).Magnitude * 1.12, w, w), CFrame.lookAt((a + b) / 2, b) * A(0, pi / 2, 0))
		end
		piece(m[1], "ball", ORANGE, V(1.9, 1.5, 2.1), CFrame.new(0, 0.12, 0.1))
		piece(m[1], "ball", ORANGE, V(1.25, 0.8, 2.3), CFrame.new(0, 0, -1.25))
		piece(m[2], "ball", GOLD, V(0.8, 0.5, 2.2), CFrame.new(0, 0.3, -1.05) * A(rad(-9), 0, 0))
		piece(m[2], "ball", GOLD, V(1.12, 0.62, 0.72), CFrame.new(0, 0.12, -2.15))
		piece(dark, "ball", BLOOD, V(1.05, 0.55, 2.1), CFrame.new(0, -0.32, -0.95)) -- the inside of the mouth
		piece(m[1], "ball", ORANGE, V(1.05, 0.42, 2.1), CFrame.new(0, -0.18, -0.95), true)
		piece(m[2], "ball", GOLD, V(0.75, 0.34, 1.7), CFrame.new(0, -0.3, -1.0), true)
		piece(dark, "ball", hex("D8342C"), V(0.5, 0.16, 1.5), CFrame.new(0, 0.05, -0.95), true)
		point(m[2], GOLD, V(0, -0.3, -1.7), V(0, -1.25, -1.05), 0.5, true)
		point(m[1], ORANGE, V(0, -0.25, -1.1), V(0, -1.35, -0.2), 0.6, true)
		for s = -1, 1, 2 do
			piece(dark, "ball", BLOOD, V(0.2, 0.2, 0.26), CFrame.new(s * 0.3, 0.28, -2.42))
			piece(dark, "ball", INK, V(0.42, 0.62, 0.95), CFrame.new(s * 0.72, 0.42, -0.72) * A(0, 0, s * 0.35))
			piece(lit, "ball", WHITE, V(0.4, 0.4, 0.68), CFrame.new(s * 0.8, 0.4, -0.76) * A(rad(-8), 0, s * 0.35))
			piece(dark, "box", BLOOD, V(0.42, 0.22, 1.25), CFrame.new(s * 0.68, 0.76, -0.75) * A(rad(-20), 0, s * -0.35)) -- brow, angry
			point(m[3], CREAM, V(s * 0.42, -0.12, -2.0), V(s * 0.4, -0.72, -2.1), 0.24)
			point(m[3], CREAM, V(s * 0.5, -0.1, -1.4), V(s * 0.5, -0.5, -1.42), 0.2)
			point(m[3], CREAM, V(s * 0.36, -0.08, -1.75), V(s * 0.38, 0.45, -1.85), 0.2, true)
			-- horns: three joints and a point, swept back, with one branch
			local h = { V(s * 0.5, 0.7, 0.05), V(s * 0.85, 1.35, 0.65), V(s * 1.1, 1.65, 1.55), V(s * 1.05, 2.3, 2.75) }
			bar(m[3], CREAM, h[1], h[2], 0.42); bar(m[3], CREAM, h[2], h[3], 0.32)
			point(m[3], CREAM, h[3] - (h[4] - h[3]) * 0.12, h[4], 0.36)
			point(m[3], CREAM, h[2], h[2] + V(s * 0.55, 0.95, 0.1), 0.3)
			point(m[1], ORANGE, V(s * 0.8, -0.05, 0.1), V(s * 1.75, -0.35, 1.25), 0.6) -- cheek flames
			point(m[2], GOLD, V(s * 0.8, 0.15, 0.3), V(s * 1.6, 0.4, 1.5), 0.5)
		end
		local mane: { any } = {}
		for i = 1, 14 do mane[i] = solid(i % 3 == 0 and dark or i % 3 == 1 and m[1] or m[2], "spike", i % 3 == 0 and BLOOD or i % 3 == 1 and ORANGE or GOLD) end
		local whiskers = { ribbon(m, 12, WHISKER, tapered), ribbon(m, 12, WHISKER, tapered) }
		local shown = true
		local function hide(q: any) for _, d in q do d.CFrame = AWAY end end
		return function(f: ((number) -> Vector3)?, v0: number?, vmin: number?, gap: number?, R: number?, t: number?, jaw: number?)
			if not f or not v0 or not vmin or not gap or not R or not t or R < 0.06 then
				if shown then
					shown = false
					for _, q in segs do hide(q) end
					hide(tuft); hide(mane)
					for _, q in head do q.p.CFrame = AWAY end
					whiskers[1](); whiskers[2]()
				end
				return
			end
			shown = true
			local v = v0
			local last = f(v)
			local face0: Vector3? = nil
			local tail, tailDir = last, V(0, 0, 1)
			for i, q in segs do
				local pace = math.max((f(v) - f(v - 0.004)).Magnitude / 0.004, 0.5)
				v -= gap / pace
				local here = f(v)
				local len = (last - here).Magnitude
				if v < vmin or len < 0.01 then hide(q) last = here continue end
				local u = i / N
				local r = R * (0.72 + 0.42 * sin(min01(u * 1.5) * pi)) * (1 - 0.86 * u ^ 2.4)
				local dir = (last - here) / len
				if i <= 2 then face0 = face0 and (face0 + dir) or dir end
				local mid = (last + here) / 2
				local see = lensFrom(mid)
				local flat = see - dir * see:Dot(dir)
				flat = flat.Magnitude > 0.05 and flat.Unit or V(0, 1, 0)
				local cf = CFrame.lookAt(mid, mid + dir, flat)
				q.skin.Size, q.skin.CFrame = V(r * 2, r * 2, len * 2.1), cf
				q.mid.Size, q.mid.CFrame = V(r * 1.34, r * 0.5, len * 2), cf * CFrame.new(0, r * 0.86, 0)
				q.core.Size, q.core.CFrame = V(r * 0.62, r * 0.4, len * 1.9), cf * CFrame.new(0, r * 1.05, 0)
				local up = V(0, 1, 0) - dir * dir.Y
				up = up.Magnitude > 0.1 and up.Unit or flat
				local lick = 0.8 + 0.5 * math.noise(i * 2.7, t * 8)
				tongue(q.fin, mid + up * r * 0.7, (up * 0.9 - dir * 1.1).Unit, r * 2.5 * lick, r * 1.25)
				tongue(q.fin2, mid + up * r * 0.75 + see * 0.15, (up * 0.8 - dir * 1.2).Unit, r * 1.6 * lick, r * 0.75)
				tongue(q.low, mid - up * r * 0.7, (-up * 0.6 - dir * 1.3).Unit, r * 1.5 * lick, r * 0.9)
				tail, tailDir = here, -dir
				last = here
			end
			for i, d in tuft do
				if v < vmin then d.CFrame = AWAY continue end
				local side = tailDir:Cross(lensFrom(tail))
				side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
				tongue(d, tail - tailDir * 0.3, (tailDir + side * (i - 3) * 0.34 + V(0, 0.2 * sin(t * 13 + i), 0)).Unit, R * (3.2 - abs(i - 3) * 0.7), R * 0.8)
			end
			-- the head
			local fwd = face0 and face0.Unit or (f(v0) - f(v0 - 0.01) + V(0, 0, -0.0001)).Unit
			local H = R * 1.45
			local at = CFrame.lookAt(f(v0) + fwd * H * 0.5, f(v0) + fwd * H * 2, abs(fwd.Y) > 0.96 and V(0, 0, 1) or V(0, 1, 0))
			local hinge = CFrame.new(0, -0.3, 0.1) * A(-(jaw or 0.4), 0, 0)
			for _, q in head do
				local rel = q.jaw and hinge * q.cf or q.cf
				q.p.Size, q.p.CFrame = q.size * H, at * CFrame.new(rel.Position * H) * rel.Rotation
			end
			for i, d in mane do
				local a = (i - 0.5) / 14 * pi * 2
				local o = V(sin(a), cos(a), 0)
				local wave = 0.8 + 0.5 * math.noise(i * 4.1, t * 7)
				tongue(d, at * (V(o.X * 0.62, o.Y * 0.55 + 0.1, 0.55) * H), at:VectorToWorldSpace(V(o.X * 0.8, o.Y * 0.8 + 0.12, 1.15)).Unit, 2.1 * H * wave, 0.85 * H)
			end
			for i, draw in whiskers do
				local s = i == 1 and 1 or -1
				draw(function(u: number): Vector3
					return at * (V(s * (0.5 + 1.5 * sin(u * 2.3)), 0.05 + 0.55 * u * sin(t * 9 - u * 6 + i), -2.1 + 5.2 * u) * H)
				end, 0, 1, 0.2 * H)
			end
		end
	end
	-- burnt marks on the road: ink with a glowing middle
	local function scorch(c: any, name: string, spots: { Vector3 }): (number?, number?) -> ()
		local m = inked(c, name)
		local list: { any } = {}
		for i, at in spots do list[i] = { at = at, r = rng:NextNumber(1.6, 2.5), a = solid(m, "tube", INK), b = solid(m, "tube", BLOOD), c = solid(m, "tube", ORANGE) } end
		return function(head: number?, w: number?)
			for i, q in list do
				local on = head and w and w > 0.03 and i / #list <= head
				for j, d in { q.a, q.b, q.c } do
					if not on then d.CFrame = AWAY continue end
					local r = q.r * ({ 1, 0.7, 0.36 })[j] * (w :: number) * 2
					d.Size, d.CFrame = V(0.06, r, r * 0.85), CFrame.new(q.at + V(0, 0.06 + j * 0.05, 0)) * A(0, i, 0) * A(0, 0, pi / 2)
				end
			end
		end
	end

	------------------------------------------------------------------ the swordsman
	type Hold = { at: Vector3, dir: Vector3 }
	local HIP: Hold = { at = V(1.2, -0.5, -0.3), dir = V(0.78, 0.02, 0.75) } -- level, drawn back past the right hip
	local LEFT: Hold = { at = V(-1.0, -0.12, -0.85), dir = V(-1, 0.06, 0.12) }
	local OUT_R: Hold = { at = V(1.4, -0.12, -0.7), dir = V(1, 0.04, -0.3) }
	local CHEST: Hold = { at = V(0.42, -0.42, -1.25), dir = V(0.42, 1, -0.3) } -- two hands, blade standing in front of the shoulder
	local SHEATH: Hold = { at = V(-0.62, -0.45, -1.05), dir = V(-0.42, -0.28, 0.9) }
	local LOW: Hold = { at = V(0.95, -0.62, -0.95), dir = V(0.72, -0.34, -0.7) }
	local THRUST: Hold = { at = V(0.34, 0.02, -1.5), dir = V(-0.06, 0.12, -1) }
	local LANCE: Hold = { at = V(0.3, -0.62, -1.35), dir = V(-0.05, 0.1, -1) }
	local REST: Hold = { at = V(1.28, -0.4, -0.3), dir = V(0.3, -0.45, -1) }
	local FREE_L, FREE_R = CFrame.new(-1.28, -0.3, -0.25), CFrame.new(1.28, -0.3, -0.25)
	local function hold(h: Hold, edge: Vector3?): CFrame -- the edge of the blade looks along `edge`
		return CFrame.lookAt(h.at, h.at + h.dir, -(edge or V(0, -1, 0.01)))
	end
	local function sweep(a: Hold, b: Hold, k: number): Hold -- through the front, arms at full stretch half way
		local bow = sin(k * pi)
		return { at = a.at:Lerp(b.at, k) + V(0, 0, -0.75 * bow), dir = a.dir.Unit:Lerp(b.dir.Unit, k) + V(0, 0, -1.3 * bow) }
	end
	local function slashHold(a: Hold, b: Hold, k: number): CFrame
		return hold(sweep(a, b, k), b.dir.Unit - a.dir.Unit)
	end
	local function tipLine(F: CFrame, z: number, a: Hold, b: Hold, far: number): (number) -> Vector3
		return function(u: number): Vector3
			local h = sweep(a, b, u)
			return F * ((h.at + h.dir.Unit * far) * z)
		end
	end
	local function second(rh: CFrame, k: number, free: CFrame): CFrame -- the left hand takes the end of the grip
		return free:Lerp(rh * CFrame.new(-0.05, 0, 0.42), k)
	end
	-- a circle round `cf`, starting behind its -Z and running the way he spins
	local function circle(cf: CFrame, r: number, a0: number, span: number): (number) -> Vector3
		return function(u: number): Vector3
			local a = a0 + u * span
			return cf * V(sin(a) * r, 0, cos(a) * r)
		end
	end

	-- what the ball rig does not have on its own: haori sleeves over bent arms, eyes that narrow or fly open,
	-- and water or fire along the silver blade
	local function gear(c: any, m: { Instance }, element: string): any
		local rig, p0 = c.rig, c.pose
		local self = { bendR = Vector3.zero, bendL = Vector3.zero, squint = 0.2, stern = true, power = 0, tip = V(0, -120, 0), root = V(0, -120, 0) }
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local arms: { any } = {}
		for i = 1, 2 do arms[i] = { up = part("tube", HAORI), fore = part("tube", HAORI), joint = part("ball", HAORI), band = part("tube", STRIPE), now = Vector3.zero } end
		local wet = element == "water"
		local coils = { ribbon(m, 16, wet and STREAM or SUN, tapered), ribbon(m, 16, wet and STREAM or SUN, tapered) }
		local licks: { any } = {}
		for i = 1, wet and 0 or 10 do licks[i] = { solid(m[1], "spike", ORANGE), solid(m[2], "spike", GOLD) } end
		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local last = os.clock()
		rig:_show("ArmR", false); rig:_show("ArmL", false)
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			for i, arm in arms do
				local s = i == 1 and 1 or -1
				arm.now = arm.now:Lerp(i == 1 and self.bendR or self.bendL, 1 - math.exp(-dt * 22))
				local h: CFrame = r:HandWorld(i == 2)
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(arm.now) * z
				local w = p.armWidth * 2 * z
				tube(arm.up, a, mid, w * 1.3); tube(arm.fore, mid, h.Position, w * 1.45)
				tube(arm.band, mid:Lerp(h.Position, 0.32), mid:Lerp(h.Position, 0.58), w * 1.52)
				arm.joint.Size, arm.joint.CFrame = Vector3.one * w * 1.38, CFrame.new(mid)
			end
			local eyes = r.parts.EyesOpen
			if eyes and self.squint ~= 0 then eyes.part.Size *= V(1, 1 - 0.45 * self.squint, 1) end
			local mouth = r.parts.MouthSmirk -- turned over, the smirk is a set jaw
			if mouth and self.stern and p.mouth == "MouthSmirk" then mouth.part.CFrame *= A(0, 0, pi) end
			r:_show("Stow", p.swords == 0)
			local blade = r:HandWorld() * p.bladeR
			self.root, self.tip = blade * V(0, 0, -0.35 * z), blade * V(0, 0.05 * z, -2.6 * z)
			local g = p.swords > 0 and self.power or 0
			for i, draw in coils do
				if g < 0.05 then draw() continue end
				draw(function(u: number): Vector3
					local turn = u * 9 - now * 12 + i * pi
					local far = (wet and 0.3 or 0.2) * g * (1 - 0.5 * u)
					return blade * (V(cos(turn) * far, sin(turn) * far, -0.45 - 2.3 * u) * z)
				end, 0, 1, (wet and 0.2 or 0.13) * z * min01(g))
			end
			for i, q in licks do
				if g < 0.05 then q[1].CFrame, q[2].CFrame = AWAY, AWAY continue end
				local at = blade * (V(0, 0.08, -0.4 - 2.2 * (i - 0.5) / 10) * z)
				local dir = (V(0, 0.8, 0) + blade.UpVector * 0.4 - blade.LookVector * 0.5).Unit
				local len = z * g * (0.4 + 0.55 * abs(math.noise(i * 5.1, now * 8)))
				tongue(q[1], at, dir, len, 0.2 * z); tongue(q[2], at + lensFrom(at) * 0.1, dir, len * 0.6, 0.12 * z)
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			rig:_show("ArmR", true); rig:_show("ArmL", true); rig:_show("Stow", true)
		end })
		return self
	end

	------------------------------------------------------------------ Q: the water breaks
	function scenes.RipplingWaterSlash(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local water = paint(c, "BladeWater", true)
		local g = gear(c, water, "water")
		local light = backlight(c, "BladeRim", hex("9AD4FF"))
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		local wave = breaker(c, water, 17)
		local arc = ribbon(water, 26, STREAM)
		local mist: { any }, wakes: { any } = {}, {}
		for i = 1, 3 do mist[i], wakes[i] = ribbon(water, 16, STREAM), ribbon(water, 26, STREAM) end
		FX.Mood(DEEP, -0.08, 0.35, 0)

		-- 1. low, the blade drawn level past the right hip, water winding round it
		local eye1, look1 = pos + mid + V(4.6, -0.5, -10.2), pos + mid + V(0.9, -0.1, 0)
		run(c, 0.5, function(k, dt, t)
			local drop = smooth(seg(k, 0.05, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(-10 * drop)
			p.swords = 1
			p.cf = body(pos, -0.55 * drop, S, -0.42 * S * drop, lean)
			plant(p, 0.46 + 0.22 * drop, 0.45 * drop, 0.42 * drop, lean)
			p.rh = hold(REST):Lerp(hold(HIP), drop)
			p.lh = second(p.rh, smooth(seg(k, 0.3, 0.7)), FREE_L)
			g.bendR, g.bendL = V(0.2, -0.12, 0.05) * drop, V(-0.1, -0.2, -0.3) * drop
			g.power, g.squint = smooth(seg(k, 0.25, 0.9)), 0.2 + 0.45 * drop
			breeze(c, dt, 0.04 * drop, 0.04 * sin(t * 14))
			light(pos + mid + V(-2.5, 3, 4.5), 2.2)
			for i, draw in mist do -- low round his feet, open towards the lens
				local a0 = t * 5 + i * 2.1
				draw(function(u: number): Vector3
					local a = a0 + u * 2.2
					return pos + V(cos(a) * (3.7 + i * 0.35), 0.5 + i * 0.35 + 0.35 * sin(a * 2), sin(a) * (3.7 + i * 0.35))
				end, 0, 1, 0.75 * smooth(seg(k, 0.1, 0.5)), 1.3)
			end
			if c.once("in") then FX.Sound("steel", 0.9, 1); FX.Sound("water", 0.9, 1.1) end
			if drop > 0.7 and c.once("set") then
				FX.Sound("land", 0.9, 0.8); FX.Shake(0.4); hoop(pos + V(0, 0.25, 0), 1.5, 8, FOAM, 0.3, DEEP, true)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 4, 0.3, 2.5), 3, 2.5, 0.8, FOAM, 0.45, 0.9) end
			end
			cam(eye1 + V(-0.8, 0, 1.6) * smooth(k), look1, lerp(48, 43, k), lerp(-4, -1, k))
		end)
		for _, draw in mist do draw() end

		-- 2. one level cut, and the street is a river
		local from, to = V(pos.X, FLOOR, pos.Z - 4), V(BOSS.X, FLOOR, BOSS.Z + 7)
		local run0 = (to - from).Unit
		local across = V(-run0.Z, 0, run0.X)
		local CUT0, CUT1, GO = 0.54, 0.76, 0.72
		local side = pos.X > 0 and -1 or 1
		local eye2, look2 = pos + V(side * 8, 8.2, 9.5), pos + V(side * -1, 2.2, -5)
		local eye3, look3 = V(clamp(pos.X * 0.5 + side * 19, -31, 31), FLOOR + 10.5, lerp(pos.Z, to.Z, 0.42)), V(pos.X * 0.2 - side * 2, FLOOR + 3.2, lerp(pos.Z, to.Z, 0.78))
		local frame: CFrame? = nil
		local function surf(u: number, wide: number, high: number, t: number)
			local at = from:Lerp(to, u) + across * 1.1 * sin(u * 9)
			wave(CFrame.lookAt(at, at + run0), wide, high, t)
		end
		local function wake(tail: number, head: number, w: number, t: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3
					return from:Lerp(to, u) + across * ((i - 2) * 2.6 + 1.5 * sin(u * 13 + i * 2 - t * 3)) + V(0, (i == 2 and 3.4 or 2.2) + 0.7 * sin(u * 16 + i), 0)
				end, tail, head, w * (i == 2 and 1.3 or 1), 0.8)
			end
		end
		run(c, hit, function(k, dt, t)
			local s = smooth(seg(t, CUT0, CUT1))
			face(p, "Open", s > 0 and "Open" or "Smirk")
			local lean = rad(lerp(-10, -4, s))
			p.swords = 1
			p.cf = body(pos + V(0, 0, -1.4 * s), lerp(-0.7, 0.6, s), S, lerp(-0.46, -0.3, s) * S, lean)
			plant(p, 0.7, lerp(0.45, -0.5, s), lerp(0.46, 0.3, s), lean)
			p.rh = s > 0 and slashHold(HIP, LEFT, s) or hold(HIP)
			p.lh = second(p.rh, 1, FREE_L)
			g.bendR, g.bendL = V(0.2, -0.12, 0.05) * (1 - s), V(-0.1, -0.2, -0.3) * (1 - 0.5 * s)
			g.power, g.squint = 1.2 - 0.7 * seg(t, 0.8, hit), 0.35
			breeze(c, dt, 0.08, -0.12 * (1 - s))
			light(pos + mid + V(-side * 4, 4, -5), 2.4)
			if s > 0 and c.once("cut") then
				frame = CFrame.new(pos + mid + V(0, -0.36 * S, -0.7)) * A(rad(-3), 0, 0)
				FX.Sound("swing", 0.7, 1.4); FX.Sound("slash", 0.85, 1.5); FX.Sound("water", 0.7, 1.5); FX.Shake(1.1); FX.SpeedLines(0.22, FOAM)
			end
			if frame then
				local tail = smooth(seg(t, 0.72, 1.02))
				arc(tipLine(frame, S, HIP, LEFT, 3), tail, math.max(s, 0.02), 3 * (0.15 + 0.85 * s) * (1 - 0.6 * tail), 1.1)
			end
			if t >= GO then
				local u = seg(t, GO, hit) ^ 1.15
				local grown = out(seg(t, GO, GO + 0.28))
				if c.once("go") then
					clear(false)
					FX.Sound("wind", 0.9, 1, 0.6); FX.Shake(1.4)
					hoop(pos + V(0, 0.3, -2), 1, 9, FOAM, 0.32, DEEP)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 3, 0.4, -2), 4, 4.5, 1.1, FOAM, 0.45, 1.6) end
				end
				surf(u, lerp(5, 13.5, grown), lerp(2, 6.6, grown), t)
				wake(math.max(0, u - 0.55), u, 1.5 * grown, t)
				if every(t, dt, 18) then
					local at = from:Lerp(to, u)
					for x = -1, 1, 2 do FX.Puffs(at + across * x * 6 + V(0, 0.8, 1), 2, 2.8, 1, FOAM, 0.4, 2.4) end
					FX.Burst(at + V(0, 6, -1), "spark", 5, WHITE, WATER, 16, 0.9, 0.3); FX.Shake(0.8)
				end
			end
			local e = smooth(seg(t, 0.68, hit))
			cam(eye2:Lerp(eye3, e), look2:Lerp(look3, e), lerp(58, 56, e), side * lerp(-5, 2, e))
		end)

		-- 3. it breaks
		CameraRig.Hit(1.6); FX.ImpactFrame(WATER); FX.Shake(2.2)
		FX.Sound("water", 0.55, 1.9); FX.Sound("blast", 0.9, 1.1); FX.Sound("cleave", 0.95, 1.2)
		local star = shockStar(c, "BladeStar", NAVY, { DEEP, WATER, FOAM }, 14)
		hoop(to + V(0, 0.3, 0), 2, 15, DEEP, 0.42); hoop(to + V(0, 0.45, 0), 1.5, 12, WATER, 0.38); hoop(to + V(0, 0.6, 0), 1, 8, FOAM, 0.34)
		FX.Burst(to + V(0, 6, 1), "spark", 15, WHITE, WATER, 40, 1.2, 0.42); FX.Puffs(to + V(0, 0.8, 0), 9, 10, 1.7, FOAM, 0.45, 3)
		local spray = scatter(water, SPRAY, "ball", 26, 1.15, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return to + V(0, 2.5, 0), V(cos(a) * 15, rng:NextNumber(10, 19), sin(a) * 10 + 5)
		end)
		local drips = scatter(water, SPRAY, "ball", 12, 0.5, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return pos + mid + V(cos(a), 0, sin(a)) * 3, V(cos(a) * 5, rng:NextNumber(4, 10), sin(a) * 5)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0, 0.18)
			if x < 1 then surf(1 + 0.05 * x, 13.5 + 5 * x, 6.6 * (1 - x), t) else wave() end
			local ebb = seg(T, 0, 0.26)
			wake(lerp(0.45, 1, ebb), 1, 1.5 * (1 - ebb), t)
			arc(); spray(T); drips(T)
			star(to + V(0, 5, 3), 10, seg(T, 0, 0.34))
			-- held a moment, then the blade comes down
			local calm = smooth(seg(k, 0.3, 0.92))
			face(p, "Open", "Smirk")
			local lean = rad(-4 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.4)):Lerp(home, calm), 0.6 * (1 - calm), S, -0.3 * S * (1 - calm), lean)
			plant(p, lerp(0.7, 0.42, calm), -0.5 * (1 - calm), 0.3 * (1 - calm), lean)
			p.swords = k < 0.9 and 1 or 0
			p.rh = hold(LEFT):Lerp(hold(REST), smooth(seg(k, 0.25, 0.7))):Lerp(FREE_R, smooth(seg(k, 0.88, 1)))
			p.lh = second(p.rh, 1 - smooth(seg(k, 0.15, 0.4)), FREE_L)
			g.bendR, g.bendL = Vector3.zero, V(-0.05, -0.1, -0.15) * (1 - calm)
			g.power, g.squint = 0.5 * (1 - smooth(seg(k, 0, 0.5))), 0.2
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.12, 0.96), eye3, look3, 56, side * 2)
		end)
		star(); spray(); drips()
	end

	------------------------------------------------------------------ E: a circle drawn in sunfire
	function scenes.SunfireCircleDance(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, -4, 26)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local fire = paint(c, "BladeFire")
		local g = gear(c, fire, "fire")
		local light = backlight(c, "BladeRim", hex("FFB070"))
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		local band, tongues = ribbon(fire, 44, SUN, comet), flames(fire, 40)
		local ring, crown = ribbon(fire, 44, SUN, even), flames(fire, 44)
		local arcs = { ribbon(fire, 18, SUN), ribbon(fire, 18, SUN), ribbon(fire, 18, SUN) }
		FX.Mood(ORANGE, -0.1, 0.35, 0)
		local side = pos.X > 0 and -1 or 1

		-- 1. two hands on the grip, knees coiled, sparks along the black edge
		local eye1, look1 = pos + mid + V(-3.6, -1.2, -9.8), pos + mid + V(0.2, 0.25, 0)
		run(c, 0.45, function(k, dt, t)
			local coil = smooth(seg(k, 0, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(-7 * coil)
			p.swords = 1
			p.cf = body(pos + V(sin(t * 60) * 0.03 * k, 0, 0), -0.35 * coil, S, -0.4 * S * coil, lean)
			plant(p, 0.46 + 0.2 * coil, 0.3 * coil, 0.4 * coil, lean)
			p.rh = hold(REST):Lerp(hold(CHEST), coil)
			p.lh = second(p.rh, smooth(seg(k, 0.15, 0.5)), FREE_L)
			g.bendR, g.bendL = V(0.3, -0.1, 0.1) * coil, V(-0.3, -0.12, 0) * coil
			g.power, g.squint = smooth(seg(k, 0.2, 0.95)), 0.2 + 0.5 * coil
			breeze(c, dt, -0.07 * coil, 0.05 * sin(t * 19))
			light(pos + mid + V(2.5, 3, 4.5), 2 + 2 * k)
			if c.once("in") then FX.Sound("steel", 0.85, 1); FX.Sound("charge", 1.3, 0.9) end
			if k > 0.25 and c.once("lit") then FX.Sound("wind", 1.2, 0.9); hoop(pos + V(0, 0.25, 0), 7, 1.5, ORANGE, 0.3, nil, true) end
			if k > 0.2 and every(t, dt, 22) then FX.Burst(g.root:Lerp(g.tip, rng:NextNumber()), "spark", 4, CREAM, ORANGE, 9, 0.8, 0.35, V(0, 14, 0)) end
			cam(eye1 + V(0.5, 0.1, 1.4) * smooth(k), look1, lerp(50, 45, k), lerp(4, 1, k))
		end)

		-- 2. all the way round; the ring he draws opens over the street
		local GO0, GO1, OPEN = 0.5, 1.0, 1.02
		local eye2, look2 = pos + V(side * 7.5, 6.8, 12), pos + V(0, 2.2, -2)
		local eye3, look3 = pos + V(side * 6, 15, 17), pos + V(0, 0.5, -6)
		local FAR, START = 4.05 * S, 1.93
		local hub = pos + mid + V(0, -0.35 * S, 0)
		run(c, hit, function(k, dt, t)
			clear(t < 0.95)
			local e = seg(t, GO0, GO1)
			local turn = smooth(e) * 0.5 + e * 0.5
			local yaw = turn * pi * 2
			local land = smooth(seg(t, GO1, 1.22))
			face(p, "Open", t < GO1 and "Open" or "Smirk")
			local lean = rad(-6)
			local hopUp = sin(e * pi) * 0.5
			p.swords = 1
			p.cf = body(pos, -0.35 * (1 - e) + yaw, S, lerp(-0.3, -0.45, land) * S + hopUp * S, lean)
			plant(p, 0.6, 0.4 * (1 - 2 * land), lerp(0.25, 0.45, land), lean)
			local spread = smooth(seg(t, 0.45, 0.58))
			p.rh = hold(CHEST):Lerp(hold(OUT_R, V(0, 0, -1)), spread):Lerp(hold(LOW), land)
			p.lh = second(p.rh, 1 - spread, CFrame.new(-1.45, 0.15, 0.1)):Lerp(FREE_L, land)
			g.bendR, g.bendL = V(0.3, -0.1, 0.1) * (1 - spread), V(-0.3, -0.12, 0) * (1 - spread)
			g.power, g.squint = 1.3 - 0.5 * land, 0.3
			breeze(c, dt, 0.05, 0.2 * (1 - land))
			light(pos + mid + V(-side * 3, 4, -4), 3.5)
			if e > 0 and c.once("spin") then
				FX.Sound("swing", 0.8, 1.4); FX.Sound("fireWhoosh", 0.8, 1.5); FX.Sound("slash", 0.9, 1.2); FX.SpeedLines(0.35, GOLD); FX.Shake(1)
				FX.Puffs(pos + V(0, 0.3, 0), 7, 5, 1, DUST, 0.45, 1)
			end
			local gone = seg(t, OPEN, OPEN + 0.12)
			if e > 0 and gone < 1 then -- the ribbon behind the tip of the blade
				local at = circle(CFrame.new(hub), FAR, START - 0.35, yaw + 0.35 * e)
				band(at, 0, 1, 2.5 * (1 - gone))
				tongues(at, 0, 1, 2.6 * (1 - gone), t, function(_, q) return (q - hub).Unit * 0.7 + V(0, 1, 0) + (q - hub):Cross(V(0, 1, 0)).Unit * 0.7 end)
			else
				band(); tongues(nil, 0, 0, 0, t)
			end
			if t >= OPEN then
				if c.once("open") then FX.Sound("blast", 1, 1); FX.Shake(1.6); hoop(pos + V(0, 0.3, 0), 3, 15, ORANGE, 0.4, BLOOD) end
				local o = seg(t, OPEN, hit)
				local r = lerp(FAR, 16.5, out(o, 1.8))
				local y = lerp(hub.Y, FLOOR + 3.4, smooth(o))
				local at = circle(CFrame.new(pos.X, y, pos.Z), r, t * 5, pi * 2)
				ring(at, 0, 1, 2.3)
				crown(at, 0, 1, 3.4, t, function(_, q) return V(q.X - pos.X, 0, q.Z - pos.Z).Unit * 0.5 + V(0, 1, 0) + V(q.Z - pos.Z, 0, pos.X - q.X).Unit * -0.8 end)
				for i, draw in arcs do -- crimson swirls inside it
					local a0 = t * 9 + i * 2.1
					draw(function(u: number): Vector3
						local a, rr = a0 + u * 1.7, r * (0.35 + 0.5 * u)
						return V(pos.X + sin(a) * rr, y - 0.6, pos.Z + cos(a) * rr)
					end, 0, 1, 1.5 * sin(min01(o * 1.05) * pi), 1.4)
				end
				if every(t, dt, 20) then
					local a = rng:NextNumber(0, pi * 2)
					FX.Burst(V(pos.X + sin(a) * r, y, pos.Z + cos(a) * r), "spark", 6, CREAM, ORANGE, 18, 1.1, 0.4, V(0, 12, 0))
				end
			end
			local z = smooth(seg(t, 0.85, hit))
			cam(eye2:Lerp(eye3, z), look2:Lerp(look3, z), lerp(56, 62, z), side * lerp(-5, 2, z))
		end)

		-- 3. low, blade down, embers going up
		CameraRig.Hit(1.6); FX.ImpactFrame(ORANGE); FX.Shake(2.2)
		FX.Sound("fireBlast", 0.8, 1.6); FX.Sound("cleave", 0.9, 1.2); FX.Sound("sub", 0.8, 1)
		local star = shockStar(c, "BladeStar", BLOOD, { ORANGE, GOLD, CREAM }, 16)
		hoop(pos + V(0, 0.3, 0), 5, 20, ORANGE, 0.4); hoop(pos + V(0, 0.45, 0), 4, 17, GOLD, 0.36); hoop(pos + V(0, 0.6, 0), 3, 13, CREAM, 0.32)
		FX.Puffs(pos + V(0, 0.5, 0), 8, 13, 1.5, SMOKE, 0.5, 1.8)
		local embers = scatter(fire, EMBERS, "box", 24, 0.62, function(i: number): (Vector3, Vector3)
			local a = i / 24 * pi * 2
			return pos + V(cos(a) * 9, 1, sin(a) * 9), V(cos(a) * 6, rng:NextNumber(12, 20), sin(a) * 6)
		end)
		band(); tongues(nil, 0, 0, 0, 0)
		for _, draw in arcs do draw() end
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0, 0.26)
			if x < 1 then
				local r = 16.5 + 4 * out(x)
				local at = circle(CFrame.new(pos.X, FLOOR + 3.4, pos.Z), r, t * 5, pi * 2)
				ring(at, 0, 1, 2.3 * (1 - x))
				crown(at, 0, 1, 3.8 * (1 - x), t, function(_, q) return V(q.X - pos.X, 0, q.Z - pos.Z).Unit * 0.6 + V(0, 1, 0) end)
			else
				ring(); crown(nil, 0, 0, 0, t)
			end
			star(pos + mid + V(0, 0.5, -1.5), 9, seg(T, 0, 0.3)); embers(T)
			local calm = smooth(seg(k, 0.32, 0.92))
			face(p, "Open", "Smirk")
			local lean = rad(-6 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body(pos:Lerp(home, calm), 0, S, -0.45 * S * (1 - calm), lean)
			plant(p, lerp(0.6, 0.42, calm), -0.4 * (1 - calm), 0.45 * (1 - calm), lean)
			p.swords = k < 0.9 and 1 or 0
			p.rh = hold(LOW):Lerp(hold(REST), calm):Lerp(FREE_R, smooth(seg(k, 0.88, 1)))
			p.lh = FREE_L
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			g.power, g.squint = 0.8 * (1 - smooth(seg(k, 0, 0.6))), 0.2
			light(pos + mid + V(0, 4, 4), 3 * (1 - calm))
			settle(seg(k, 0.12, 0.96), eye3, look3, 62, side * 2)
		end)
		star(); embers(); ring(); crown(nil, 0, 0, 0, 0)
	end

	------------------------------------------------------------------ R: the wyrm that flies an eight
	function scenes.FigureEightFlameWyrm(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 8, 19)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local flip = G.X > 0 and -1 or 1
		local clear = clearing(c, -40)
		clear(true)
		local fire = paint(c, "BladeFire")
		local g = gear(c, fire, "fire")
		p.bladeR = CFrame.new()
		local light = backlight(c, "BladeRim", hex("FFB070"))
		local air = { AWAY, inked(c, "BladeBreath", nil, MIST, 0.1), inked(c, "BladeBreathCore", nil, WHITE, 0) } :: any
		local wisps: { any } = {}
		for i = 1, 6 do wisps[i] = ribbon(air, 14, BREATH) end
		FX.Mood(hex("FF9A5A"), -0.16, 0.35, -0.1)

		-- 1. one long breath
		local function sheathed()
			p.rh = CFrame.new(1.34, -0.72, -0.2)
			p.lh = CFrame.new(-1.3, -0.72, -0.55) * A(0, rad(-20), 0)
			g.bendR, g.bendL = V(0.18, 0.02, 0.1), V(-0.22, 0.02, 0)
		end
		run(c, 0.8, function(k, dt, t)
			local fill = smooth(seg(k, 0, 0.38))
			local blow = smooth(seg(k, 0.4, 0.6))
			face(p, "Open", blow > 0.05 and "Blow" or "Smirk")
			p.swords = 0
			p.squash = V(1, 1, 1):Lerp(V(1.05, 1.04, 1.05), fill * (1 - blow))
			local lean = rad(3 * fill - 6 * blow)
			p.cf = body(pos, 0.1, S, (0.05 * fill - 0.14 * blow) * S, lean)
			plant(p, 0.5 + 0.1 * blow, 0.16 * blow, 0.14 * blow, lean)
			sheathed()
			g.squint = 0.7 + 0.5 * fill
			breeze(c, dt, 0.02, 0.05 * sin(t * 7))
			light(pos + mid + V(-3, 3, 4.5), 2.6)
			local lips = p.cf * (V(0, -0.36, -1.1) * S)
			for i, draw in wisps do
				local s = i % 2 == 0 and 1 or -1
				local late = 0.4 + (i - 1) * 0.05
				draw(function(u: number): Vector3
					local ph = u * (6 + i * 0.5) + i
					return lips + V(s * (0.12 + (1.3 + 0.3 * i) * u + 0.4 * sin(ph) * u), (0.2 * i - 1.1) * u + 0.4 * cos(ph) * u + 0.5 * u * u, -0.2 - (0.5 + 0.1 * i) * u)
				end, inn(seg(k, late + 0.22, 1.12), 1.4), out(seg(k, late, late + 0.32), 2), 0.36, 0.8)
			end
			if c.once("in") then FX.Sound("wind", 1.5, 0.9, 0.7) end
			if blow > 0 and c.once("out") then FX.Sound("wind", 0.8, 1.2, 0.6) end
			local a = lerp(-0.62, 0.3, smooth(k) * 0.6 + k * 0.4)
			local far = lerp(9.4, 8.2, k)
			cam(pos + V(sin(a) * far, mid.Y + 0.3, -cos(a) * far), pos + mid + V(0, 0.45, 0), lerp(46, 42, k), lerp(-3, 1, k))
		end)
		for _, draw in wisps do draw() end

		-- 2. eyes open; steel; one whole turn with the sun on the end of it
		local FAR, START = 4.1 * S, 1.93
		local hub = pos + mid + V(0, 0.1, 0)
		local tilt = CFrame.new(hub) * A(rad(-15), 0, 0) -- low in front of him, high behind: it frames him
		local band, tongues = ribbon(fire, 48, SUN, comet), flames(fire, 46)
		local star = shockStar(c, "BladeStar", BLOOD, { ORANGE, GOLD, CREAM }, 16)
		local function halo(cf: CFrame, r: number, a0: number, span: number, w: number, h: number, t: number)
			local at = circle(cf, r, a0, span)
			band(at, 0, 1, w)
			tongues(at, 0, 1, h, t, function(_, q)
				local o = (q - cf.Position).Unit
				return o * 0.9 + V(0, 0.65, 0) + o:Cross(cf.UpVector) * 0.7
			end)
		end
		run(c, 1.8, function(k, dt, t)
			local draw0 = smooth(seg(k, 0.12, 0.24))
			local e = seg(k, 0.2, 0.66)
			local turn = (smooth(e) + e) / 2
			local yaw = turn * pi * 2
			local done = smooth(seg(k, 0.66, 0.84))
			face(p, "Open", k > 0.1 and k < 0.68 and "Open" or "Smirk")
			p.squash = Vector3.one
			local lean = rad(-5 + 3 * done)
			p.cf = body(pos, 0.1 + yaw, S, (-0.16 + 0.35 * sin(e * pi) - 0.1 * done) * S, lean)
			plant(p, 0.62, 0.2, 0.18, lean)
			p.swords = k > 0.1 and 1 or 0
			if k <= 0.1 then
				sheathed()
				p.rh, g.bendR = CFrame.new(-0.6, -0.5, -1.22) * A(0, rad(62), 0), V(0.5, -0.3, -0.6)
			else
				p.rh = hold(SHEATH):Lerp(hold(OUT_R, V(0, 0, -1)), draw0)
				p.lh = CFrame.new(-1.3, -0.62, -0.55):Lerp(CFrame.new(-1.4, 0.2, 0.15), draw0)
				g.bendR, g.bendL = V(0.5, -0.3, -0.6) * (1 - draw0), V(-0.1, 0, 0)
			end
			g.squint = k < 0.05 and 1.2 or lerp(-0.4, 0.15, smooth(seg(k, 0.35, 0.8))) -- wide open
			g.power = 1.4 * draw0
			breeze(c, dt, 0.04, 0.22 * sin(e * pi))
			light(pos + mid + V(2, 4, 5), 3 + 2 * draw0)
			if c.once("eyes") then FX.Sound("tick", 1.4, 1.2); FX.Flash(CREAM, 0.25, 0.18); spark(pos + mid + V(-0.75, 0.9, -2.7), 1.7, WHITE, BLOOD) end
			if k > 0.1 and c.once("draw") then
				FX.Sound("steel", 0.8, 1.5); FX.Sound("swing", 0.7, 1.4); FX.Shake(1.2); spark(p.cf * (V(-0.8, -0.4, -1.4) * S), 2.6, CREAM)
			end
			if e > 0 and c.once("spin") then
				FX.Sound("fireWhoosh", 0.7, 1.7); FX.Sound("fireBlast", 1, 1.2); FX.SpeedLines(0.4, GOLD); FX.Shake(1.6)
				hoop(pos + V(0, 0.3, 0), 2, 14, ORANGE, 0.45); FX.Puffs(pos + V(0, 0.4, 0), 8, 7, 1.3, SMOKE, 0.5, 1.4)
			end
			if e > 0 then halo(tilt, FAR, START - 0.15, yaw + 0.25 * e, lerp(1.9, 2.5, done) * (1 + 0.06 * sin(t * 25)), 2.7 + 0.7 * done, t) end
			if e >= 1 and c.once("closed") then FX.Sound("blast", 0.8, 1.2); CameraRig.Hit(0.7); FX.Shake(1.8); hoop(tilt, FAR * 0.9, FAR * 1.6, GOLD, 0.35, nil, true) end
			if e > 0 and every(t, dt, 24) then
				local a = START + yaw
				FX.Burst(tilt * V(sin(a) * FAR, 0, cos(a) * FAR), "spark", 6, CREAM, ORANGE, 18, 1.1, 0.4, V(0, 10, 0))
			end
			local a = lerp(0.3, -0.35, smooth(k))
			local far = lerp(8.2, 15.8, out(seg(k, 0.08, 0.42), 2))
			cam(pos + V(sin(a) * far, mid.Y + lerp(0.3, 1.9, smooth(seg(k, 0.1, 0.5))), -cos(a) * far), pos + mid + V(0, 0.45, 0), lerp(42, 54, smooth(seg(k, 0.08, 0.4))), lerp(1, -3, k))
		end)

		-- 3. something with horns comes through the ring
		local beast = wyrm(c, "SunfireWyrm")
		local GIRTH, LONG = 1.25, 18
		local gate = pos + V(0, 5, -4)
		local far3 = gate.Z - (BOSS.Z + 14)
		local function line3(v: number): Vector3
			return V(gate.X * (1 - 0.35 * v) + flip * -2.4 * sin(v * 7), gate.Y + 1 + 2 * sin(v * 10.5), gate.Z + 1.5 - far3 * v)
		end
		local lag, lagTo = nil :: Vector3?, nil :: Vector3?
		run(c, 3.0, function(k, dt, t)
			local swing = smooth(seg(k, 0, 0.12))
			face(p, "Open", "Open")
			local lean = rad(-14)
			p.swords = 1
			p.cf = body(pos + V(0, 0, 1.2), 0, S, -0.3 * S, lean)
			plant(p, 0.62, 0.55, 0.32, lean)
			p.rh = hold(OUT_R, V(0, 0, -1)):Lerp(hold(THRUST), swing)
			p.lh = second(p.rh, swing, CFrame.new(-1.4, 0.2, 0.15))
			g.bendR, g.bendL = V(0.2, -0.15, 0), V(-0.2, -0.15, 0)
			g.squint, g.power = 0.3, 1
			breeze(c, dt, 0.1, 0.05 * sin(t * 20))
			light(p.cf.Position + V(0, 4, 5), 3)
			local shut = smooth(seg(k, 0.5, 0.75)) -- the ring stands up to let it out, then burns down
			if shut < 1 then
				halo(CFrame.new(hub:Lerp(gate, swing)) * A(rad(lerp(-15, -90, swing)), 0, 0), lerp(FAR, 5.6, swing) * (1 - 0.3 * shut), t * 6, pi * 2, 2.4 * (1 - shut), 3 * (1 - shut), t)
			else
				band(); tongues(nil, 0, 0, 0, t)
			end
			local v = 1.04 * seg(k, 0.05, 1) ^ 0.92
			if v > 0 then
				if c.once("burst") then
					FX.Sound("fireBlast", 0.6, 1.8); FX.Sound("void", 0.9, 1.3, 1); FX.Shake(2.4); FX.Flash(ORANGE, 0.28, 0.2)
					hoop(CFrame.new(gate) * A(pi / 2, 0, 0), 3, 12, GOLD, 0.4, BLOOD)
				end
				beast(line3, v, 0, LONG / 24, GIRTH, t, 0.35 + 0.35 * (0.5 + 0.5 * sin(t * 9)))
				local at = line3(v)
				if every(t, dt, 16) then
					FX.Burst(line3(math.max(0, v - 0.12)) + V(0, 1, 0), "spark", 6, CREAM, ORANGE, 16, 1.2, 0.45, V(0, 9, 0)); FX.Shake(0.7)
				end
				if every(t, dt, 7) then hoop(V(at.X, FLOOR + 0.3, at.Z), 1, 7, floor(t * 7) % 2 == 0 and ORANGE or GOLD, 0.4) end
			end
			-- the lens runs beside it
			local h = line3(math.max(v, 0.1))
			local eye = V(clamp(h.X + flip * lerp(16, 15.5, k), -34, 34), FLOOR + lerp(5.5, 6.6, k), h.Z + lerp(1, -3.5, smooth(k)))
			local to = V(h.X, h.Y * 0.55 + (FLOOR + 5) * 0.45, h.Z + lerp(2.5, 3.6, k))
			local f = 1 - math.exp(-dt * 20)
			lag, lagTo = lag and lag:Lerp(eye, f) or eye, lagTo and lagTo:Lerp(to, f) or to
			cam(lag :: Vector3, lagTo :: Vector3, lerp(64, 60, k), flip * lerp(6, -4, k))
		end)
		band(); tongues(nil, 0, 0, 0, 0)

		-- 4. it winds itself round the ball, and the ball catches fire
		local pyre = flames(fire, 26)
		local reachOut = -8
		local function ballAt(e: number): Vector3
			return pos + V(0, 1.7 * smooth(seg(e, 0, 0.5)), reachOut * inn(e, 1.7))
		end
		local function wrap(centre: Vector3, v0: number, r: number): (number) -> Vector3
			return function(v: number): Vector3
				local back = v0 - v
				local rr = r * (1 - 0.1 * back / 6)
				return centre + V(sin(v) * rr, 3.9 - back * 1.05 + 0.3 * sin(v * 2), cos(v) * rr)
			end
		end
		local function burn(centre: Vector3, r: number, h: number, t: number) -- only where it does not hide him
			local see = lensFrom(centre)
			local yawTo = math.atan2(-see.X, -see.Z)
			pyre(function(u: number): Vector3 return centre + V(sin(yawTo + (u - 0.5) * 3.6) * r, -1.9 * S * 0.8, cos(yawTo + (u - 0.5) * 3.6) * r) end, 0, 1, h, t, function(_, q) return V(q.X - centre.X, 0, q.Z - centre.Z).Unit * 0.25 + V(0, 1, 0.15) end)
		end
		local eye4, look4 = V(0, 0, 0), V(0, 0, 0)
		run(c, hit, function(k, dt, t)
			face(p, "Open", "Open")
			local lean = rad(-16 - 10 * k)
			local at = ballAt(k)
			p.swords = 1
			p.cf = body(at, 0, S, 0, lean)
			p.rf, p.lf = CFrame.new(0.42, -1.3, 0.5) * A(-0.7, 0, 0), CFrame.new(-0.42, -1.2, 0.85) * A(-1, 0, 0)
			p.rh = hold(LANCE); p.lh = second(p.rh, 1, FREE_L)
			g.bendR, g.bendL = V(0.2, -0.3, 0), V(-0.2, -0.3, 0)
			g.squint, g.power = 0.3, 1.2 + 0.4 * k
			breeze(c, dt, 0.13, 0.05 * sin(t * 23))
			light(p.cf.Position + V(0, 4, 5), 4)
			local tight = smooth(seg(k, 0, 0.6))
			local v0 = 1.2 + 6.94 * k -- at the blow only the tail lies in front of him, below his face
			beast(wrap(p.cf.Position, v0, lerp(9, 5.3, tight)), v0, -99, 27 / 24, GIRTH * 0.72, t, 0.5 + 0.5 * k)
			burn(p.cf.Position, 2.5, 6.5 * smooth(seg(k, 0.25, 0.7)), t)
			if c.once("coil") then FX.Sound("fireWhoosh", 0.6, 1.7); FX.SpeedLines(0.6, GOLD); FX.Sound("charge", 0.8, 1.1) end
			if k > 0.35 and c.once("lit") then FX.Sound("fireBlast", 1.1, 1.3); FX.Shake(1.8); hoop(p.cf.Position, 3, 11, GOLD, 0.35, BLOOD) end
			if every(t, dt, 18) then FX.Burst(p.cf.Position, "spark", 7, CREAM, ORANGE, 26, 1.2, 0.35); FX.Shake(1) end
			eye4, look4 = at + V(flip * lerp(8.5, 6.5, k), lerp(3, 5.5, k), lerp(-13.5, -12, k)), p.cf.Position + V(0, 0.3, 0)
			cam(eye4, look4, lerp(60, 66, k), flip * lerp(-6, 3, k))
		end)

		-- 5. from above: an eight written up the street, and back down it
		local at0 = ballAt(1)
		CameraRig.Hit(1.9); FX.ImpactFrame(ORANGE); FX.Shake(3)
		FX.Sound("blastBig", 0.6, 1.9); FX.Sound("fireBlast", 0.55, 1.8); FX.Sound("sub", 0.55, 1.5)
		local under = V(at0.X, FLOOR, at0.Z)
		local blastAt = look4 - (eye4 - look4).Unit * 5 -- behind him, so he stands out against it
		hoop(under + V(0, 0.3, 0), 3, 20, ORANGE, 0.45); hoop(under + V(0, 0.45, 0), 2, 16, GOLD, 0.4); hoop(under + V(0, 0.6, 0), 1.5, 11, CREAM, 0.35)
		FX.Puffs(under + V(0, 0.6, 0), 9, 12, 1.8, SMOKE, 0.5, 2.2)
		local stones = scatter({ inked(c, "BladeStones", BLOOD) }, STONES, "box", 18, 1, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return under + V(cos(a) * 2, 0.4, sin(a) * 2), V(cos(a) * 14, rng:NextNumber(12, 22), sin(a) * 14)
		end)
		local embers = scatter(fire, EMBERS, "box", 22, 0.7, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return at0 + V(0, 3, 0), V(cos(a) * 20, rng:NextNumber(4, 20), sin(a) * 16)
		end)
		local top = BOSS.Z + 11
		-- v runs 0..1 once round: out along one side, over the crossing, round in front of the boss and home again
		local function eight(v: number): Vector3
			local th = v * pi * 2
			local up = (1 - cos(th)) / 2
			return V(lerp(at0.X * (1 - smooth(min01(v * 1.6))) + home.X * smooth(seg(v, 0.6, 1)), 0, up) + 15 * sin(th * 2) * (0.35 + 0.65 * up ^ 0.35), FLOOR + 4.4, lerp(v < 0.5 and at0.Z or home.Z, top, up))
		end
		local spots: { Vector3 } = {}
		for i = 1, 14 do local q = eight(i / 15); spots[i] = V(q.X, FLOOR, q.Z) end
		local burnt = scorch(c, "BladeScorch", spots)
		local trail, crest = ribbon(fire, 80, SUN, even), flames(fire, 60)
		local T0, T1 = 0.16, 0.92
		watch(c, function(_, t)
			local T = t - hit
			local v = smooth(seg(T, T0, T1)) * 0.45 + seg(T, T0, T1) * 0.55
			local land = smooth(seg(T, T1 - 0.08, T1 + 0.12))
			p.scale = lerp(S, small, land)
			p.squash = Vector3.one
			face(p, "Open", land > 0.5 and "Smirk" or "Open")
			local q, ahead = eight(v), eight(math.min(1, v + 0.01))
			local way = ahead - q
			local yaw = v > 0 and v < 0.985 and way.Magnitude > 0.01 and math.atan2(-way.X, -way.Z) or 0
			local ground0 = v <= 0 and at0 or V(q.X, lerp(FLOOR + 2.2, home.Y, land), q.Z)
			p.cf = body(ground0, yaw * (1 - land), p.scale, 0, rad(-24 * (1 - land)))
			if land < 0.5 then
				p.rf, p.lf = CFrame.new(0.42, -1.3, 0.5) * A(-0.7, 0, 0), CFrame.new(-0.42, -1.2, 0.85) * A(-1, 0, 0)
			else
				plant(p, 0.42, 0, 0, 0)
			end
			p.swords = land < 0.7 and 1 or 0
			p.rh = hold(LANCE):Lerp(FREE_R, land); p.lh = second(p.rh, 1 - land, FREE_L)
			g.power, g.squint = 1.4 * (1 - land), 0.2
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			light(p.cf.Position + V(0, 4, 5), 4 * (1 - land))
			star(blastAt, 13, seg(T, 0, 0.36)); stones(T); embers(T)
			pyre(nil, 0, 0, 0, t)
			-- the wyrm still winds round the ball while both of them fly
			local size = 1 - smooth(seg(T, T1 - 0.1, T1 + 0.08))
			local v0 = 8.14 + T * 13
			beast(wrap(p.cf.Position, v0, lerp(5.3, 6, seg(T, 0.1, 0.4)) * (0.4 + 0.6 * size)), v0, -99, 27 / 24 * math.max(size, 0.05), GIRTH * lerp(0.72, 1.15, smooth(seg(T, 0.1, 0.4))) * size, t, 0.8)
			local cool = 1 - smooth(seg(T, T1 - 0.06, 1.12))
			if v > 0.01 then
				trail(eight, 0, v, 3.4 * cool)
				crest(eight, 0, v, 3 * cool, t, function(_, o) return V(sin(o.Z * 3 + t * 9) * 0.8, 0.8, cos(o.X * 2 + t * 7) * 0.8 + 0.3) end)
				burnt(v, cool)
				for i = 1, 8 do
					if v > i / 8.5 and c.once("ring" .. i) then
						local o = eight(i / 8.5)
						hoop(V(o.X, FLOOR + 4, o.Z), 1.5, 8, i % 2 == 0 and GOLD or ORANGE, 0.4)
						FX.Burst(o, "spark", 8, CREAM, ORANGE, 24, 1.4, 0.4); FX.Shake(1.1)
						FX.Sound("fireWhoosh", 0.8 + i * 0.05, 1)
					end
				end
				if v > 0.5 and c.once("boss") then
					FX.Sound("fireBlast", 0.7, 1.5); FX.Shake(2)
					hoop(V(0, FLOOR + 4.2, top), 2, 14, CREAM, 0.42, BLOOD)
				end
			end
			if land > 0.5 and c.once("home") then hoop(home + V(0, 0.3, 0), 1, 8, GOLD, 0.24); FX.Sound("land", 0.9, 1) end
			settle(seg(T, 0.1, 0.62), eye4, look4, 66, flip * 3)
			if T > 0.3 and c.once("clear") then clear(false) end
		end)
		star(); stones(); embers(); burnt(); trail(); crest(nil, 0, 0, 0, 0); beast()
	end

	return scenes
end
