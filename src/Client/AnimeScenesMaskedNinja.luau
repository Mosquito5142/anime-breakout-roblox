--!strict
-- The Masked Book Ninja: LightningBladeDash, SpiralVoidPull and WarpingGiantShuriken.
-- Lightning shrieks in his hand and he is through the boss before anybody has seen him move; one eye opens, and four black
-- holes tear open behind the paddles; and the winged samurai (WingedTitanRig) rises behind him and throws its two stars
-- through holes in space, out of which they come down the street one after another.
-- Flat tones, ink rims and drawn strokes on SmoothPlastic: nothing in this file glows by material.
-- SkillShow hands over the kit. What the server does lands at HitAt; the pictures below are timed to that.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local VoidFX = require(script.Parent:WaitForChild("MaskedVoidNetFX"))
local WingedTitanRig = require(script.Parent:WaitForChild("WingedTitanRig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE, ICE, CYAN, VOLT, NAVY = Color3.new(1, 1, 1), hex("EAFCFF"), hex("5AE0FF"), hex("1E9BFF"), hex("0A1744")
local NIGHT, PAPER, CRIMSON, BLOOD = hex("08070C"), hex("F6F7FC"), hex("FF2038"), hex("6E0816")
local ROAD, DUST, SMOKE = hex("4A4C5C"), hex("B4C4DA"), hex("7FA6D8")
local AWAY = CFrame.new(0, -120, 0)
local SHAKE = 1.2 -- nothing in these scenes shakes harder than that
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every, foot = kit.begin, kit.watch, kit.cam, kit.face, kit.every, kit.foot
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
	-- box, ball (stretches); spike stands up along +Y
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
		else
			q = Instance.new("Part")
			if shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
		end
		q.Name = "NinjaPaint"
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Transparency, q.Color, q.CFrame = 0, color, AWAY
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
		return CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0) * A(pi, 0, 0)
	end
	local function across(at: Vector3, dir: Vector3): CFrame -- a ring that something flies through
		return CFrame.lookAt(at, at + dir) * A(pi / 2, 0, 0)
	end
	local function spark(at: Vector3, size: number, color: Color3, ink: Color3)
		for i, l in { { 1.25, ink }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * 0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- a ribbon in flat layers, wide(u) = its own width along the line. draws the piece tail..head (0..1) of the line at(u)
	local function leafy(u: number): number
		return math.max(0.05, sin(pi * u) ^ 0.8)
	end
	local function tapered(u: number): number
		return 1.05 - 0.85 * u
	end
	local function ribbon(m: Instance, n: number, set: { any }, wide: ((number) -> number)?, above: number?): (((number) -> Vector3)?, number?, number?, number?) -> ()
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, "box", l[1]) end
		end
		local shown, shape = true, wide or leafy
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
					local z = w * shape((i - 0.5) / n)
					for j, q in r do
						local broad = z * set[j][2]
						local lift = flat * (j + (above or 0)) * (0.05 + w * 0.02)
						q.Size = V(broad, 0.06, len + broad * 0.45)
						q.CFrame = CFrame.lookAt(mid + lift, nxt + lift, flat)
					end
				end
				prev = nxt
			end
		end
	end
	-- a spike with its foot at `at`, pointing along dir
	local function stab(q: any, at: Vector3, dir: Vector3, len: number, wide: number)
		q.Size = V(wide, math.max(0.05, len), wide)
		q.CFrame = CFrame.lookAt(at + dir * len * 0.46, at + dir * (len + 1), abs(dir.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)) * A(-pi / 2, 0, 0)
	end

	------------------------------------------------------------------ lightning
	-- a number between -1 and 1 that belongs to (a, b)
	local function dice(a: number, b: number): number
		return ((sin(a * 127.1 + b * 311.7) * 43758.5453) % 1) * 2 - 1
	end
	-- a jagged line between two points; its corners sit on the joints of an n-piece ribbon and jump twenty times a second
	local function jag(a: Vector3, b: Vector3, wild: number, seed: number, t: number, n: number): (number) -> Vector3
		local beat = floor(t * 20) * 7.3 + seed * 13.7
		return function(u: number): Vector3
			local i = floor(u * n + 0.5)
			return a:Lerp(b, u) + V(dice(i, beat), dice(i, beat + 3.1) * 0.8, dice(i, beat + 7.7)) * wild * sin(clamp(u, 0, 1) * pi) ^ 0.5
		end
	end
	-- a set of bolts under one outline: navy rim, cyan body, a white vein. draw(i, a, b, w, wild, t, tail, head)
	local function storm(c: any, name: string, count: number, n: number, wide: ((number) -> number)?): (number, Vector3?, Vector3?, number?, number?, number?, number?, number?) -> ()
		local rim, vein = inked(c, name, NAVY, VOLT, 0.6), inked(c, name .. "Vein", nil, WHITE, 0)
		local list: { any } = {}
		for i = 1, count do
			list[i] = { skin = ribbon(rim, n, { { VOLT, 1.35 }, { CYAN, 0.86 } }, wide or tapered), vein = ribbon(vein, n, { { WHITE, 0.34 } }, wide or tapered, 2) }
		end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, wild: number?, t: number?, tail: number?, head: number?)
			local q = list[i]
			if not a or not b or not w or not wild or not t then q.skin(); q.vein() return end
			local line = jag(a, b, wild, i, t, n)
			q.skin(line, tail or 0, head or 1, w); q.vein(line, tail or 0, head or 1, w)
		end
	end
	-- a star of blades flat against the picture: r = how far the long ones reach, k = 0..1 of its life
	local function burst(c: any, name: string, tones: { Color3 }, points: number): (Vector3?, number?, number?) -> ()
		local layers: { any } = {}
		for j, color in tones do
			local m = inked(c, name, j == 1 and NAVY or nil, color, 0.05)
			local blades: { any } = {}
			for i = 1, points do blades[i] = { p = solid(m, "spike", color), a = i / points * pi * 2 + dice(i, j) * 0.16, l = 0.62 + 0.38 * abs(dice(i, 9)) } end
			layers[j] = { blades = blades, size = ({ 1, 0.72, 0.46 })[j] }
		end
		return function(at: Vector3?, r: number?, k: number?)
			local grow, thin = k and out(seg(k, 0, 0.3), 4) or 0, k and 1 - inn(seg(k, 0.3, 1), 2) or 0
			for j, l in layers do
				for _, q in l.blades do
					if not at or not r or not k or k >= 1 or thin < 0.03 then q.p.CFrame = AWAY continue end
					local look = CFrame.lookAt(at, at + lensFrom(at)) * CFrame.new(0, 0, -0.4 * j)
					local len = r * l.size * q.l * grow
					q.p.Size = V(math.max(0.05, r * 0.2 * l.size * thin), math.max(0.05, len), 0.25)
					q.p.CFrame = look * A(0, 0, q.a) * CFrame.new(0, len * 0.46, 0)
				end
			end
		end
	end
	-- chunks of street that leave the ground. draw(T): seconds since they jumped; drift = they float instead of falling
	local function rubble(c: any, count: number, at: Vector3, power: number, drift: boolean?): (number?) -> ()
		local m = inked(c, "NinjaRubble", NIGHT)
		local list: { any } = {}
		for i = 1, count do
			local a = i * 2.39996
			local r = rng:NextNumber(0.4, 1)
			list[i] = { p = solid(m, "box", i % 3 == 0 and hex("6E7488") or ROAD), at = at + V(cos(a), 0, sin(a)) * r * power * 0.45, v = V(cos(a) * r, rng:NextNumber(1, 1.9), sin(a) * r) * power, s = rng:NextNumber(0.35, 1) * (0.6 + power * 0.03), spin = rng:NextNumber(3, 9) }
		end
		return function(T: number?)
			for i, q in list do
				local y = T and (drift and q.v.Y * T * 0.55 or q.v.Y * T - 30 * T * T) or -1
				local small = T and (drift and seg(T, 0, 0.15) or 1 - seg(T, 0.55, 1)) or 0
				if not T or small < 0.03 or y < -0.5 then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s * small
				q.p.CFrame = CFrame.new(q.at + V(q.v.X * T * (drift and 0.1 or 1), y, q.v.Z * T * (drift and 0.1 or 1))) * A(T * q.spin * (drift and 0.4 or 1), i, T * q.spin * 0.5)
			end
		end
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
		keep(c, { Destroy = function()
			for _, e in list do
				for _, d in e.set do d.LocalTransparencyModifier = 0 end
			end
		end })
		return function(test: ((Vector3) -> boolean)?)
			for _, e in list do
				local off = test ~= nil and test(e.at)
				if off ~= e.off then
					e.off = off
					for _, d in e.set do d.LocalTransparencyModifier = off and 1 or 0 end
				end
			end
		end
	end
	local function calm(a: any) -- the see-through ribbons that follow every hand stay off
		for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
	end
	local function cut(c: any, eye: Vector3, look: Vector3, fov: number, roll: number?) -- another shot: nobody turns round in the picture
		for _, a in c.crew do a.motion.shown, a.motion.from = nil, nil end
		c.rig.swayFrom = nil
		cam(eye, look, fov, roll)
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 63, 54), e), to:Lerp(V(0, FLOOR, 5), e), lerp(fov, 60, e), roll * (1 - e))
	end
	local function plain(p: any)
		p.squash, p.point, p.fire = Vector3.one, false, 0
		p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
	end
	local function breeze(c: any, dt: number, x: number, z: number) -- the hair is caught by the draught
		c.rig.swayV += V(x, 0, z) * 420 * math.min(dt, 1 / 20)
	end
	-- a page of ink for a few frames. centre = where the strokes run to; shade(true / false) paints whoever stands in it
	local function page(c: any, eye: Vector3, look: Vector3, centre: Vector3, far: number, paper: Color3, open: number, time: number, shade: ((boolean) -> ())?)
		if GuiService.ReducedMotionEnabled then return end
		local sheet, blot = inked(c, "NinjaPage", nil, paper, 0), inked(c, "NinjaBlot", nil, NIGHT, 0)
		local see = (look - eye).Unit
		local plane = CFrame.lookAt(eye + see * far, eye)
		local wall = solid(sheet, "box", paper)
		wall.Size, wall.CFrame = V(far * 9, far * 7, 0.5), plane * CFrame.new(0, 0, 2)
		local way = centre - eye
		local mid = plane:PointToObjectSpace(eye + way * (far / way:Dot(see)))
		for i = 1, 34 do
			local a = i / 34 * pi * 2 + rng:NextNumber(-0.08, 0.08)
			local long = far * rng:NextNumber(1.3, 2.6)
			local q = solid(blot, "spike", NIGHT)
			q.Size = V(far * rng:NextNumber(0.06, 0.24), long, 0.4)
			q.CFrame = plane * CFrame.new(mid.X, mid.Y, 0) * A(0, 0, a) * CFrame.new(0, -(open + long / 2), 0)
		end
		if shade then shade(true) end
		task.delay(time, function()
			sheet:Destroy(); blot:Destroy()
			if shade then shade(false) end
		end)
	end
	local function light(c: any, color: Color3): (Vector3?, number?) -> () -- what a technique throws on the street
		local q = solid(inked(c, "NinjaLight"), "box", color)
		q.Transparency, q.Size = 1, V(0.1, 0.1, 0.1)
		local l = Instance.new("PointLight")
		l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = color, false, 0, 30, q
		return function(at: Vector3?, bright: number?)
			q.CFrame, l.Brightness = at and CFrame.new(at) or AWAY, at and bright or 0
		end
	end

	-- his eyes turn: crimson over the iris, with a slit in it. k = how far they are open
	local function stare(c: any): (number, number) -> ()
		local hot, slit = inked(c, "NinjaStare", BLOOD, CRIMSON, 0), inked(c, "NinjaSlit", nil, NIGHT, 0)
		local list: { any } = {}
		for s = -1, 1, 2 do list[#list + 1] = { s = s, iris = solid(hot, "ball", CRIMSON), slit = solid(slit, "ball", NIGHT), glow = solid(hot, "ball", CRIMSON) } end
		return function(k: number, t: number)
			local p = c.rig.drawn or c.pose
			local eyes = c.rig.parts.EyesOpen -- another hero who copies this has other eyes
			local high = eyes and eyes.c.Y - 0.033 or 0.1
			for _, e in list do
				if k < 0.05 then
					e.iris.CFrame, e.slit.CFrame, e.glow.CFrame = AWAY, AWAY, AWAY
					continue
				end
				local z = p.scale
				local at = p.cf * CFrame.new(V(e.s * 0.37, high, -1.03) * z) * A(0.05, -e.s * 0.36, 0)
				e.iris.Size, e.iris.CFrame = V(0.3, 0.3 * k, 0.1) * z, at
				e.slit.Size, e.slit.CFrame = V(0.075, 0.2 * k, 0.1) * z, at * CFrame.new(0, 0, -0.03 * z)
				e.glow.Size, e.glow.CFrame = V(0.05, 0.05, 0.1) * z * (1 + 0.2 * sin(t * 20)), at * CFrame.new(0.07 * z, 0.07 * z * k, -0.04 * z)
			end
		end
	end

	------------------------------------------------------------------ Q: a blade of lightning
	function scenes.LightningBladeDash(c: any)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local G = V(clamp(home.X, -15, 15), FLOOR, clamp(home.Z, 0, 27))
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local hide = bricks(c)
		hide(function(at) return (at - G).Magnitude < 19 or at.Z > G.Z - 5 end)
		local GO = 0.74 -- the moment he is gone
		local arcs, spider = storm(c, "NinjaVolt", 9, 9), storm(c, "NinjaSpider", 8, 11)
		local claw = burst(c, "NinjaClaw", { VOLT, CYAN, WHITE }, 11)
		local chips, shine = rubble(c, 12, G + V(1.5, 0, -4), 9, true), light(c, CYAN)
		local red = stare(c)
		local function hand(): Vector3 return c.rig:HandWorld().Position end

		-- 1. low before him: he holds it down at the end of his arm, and it screams
		FX.Mood(hex("5C8CFF"), -0.3, 0.2, -0.1)
		FX.Sound("charge", 1.4, 1); FX.Sound("sub", 1.1, 0.7)
		local eye, look = G + V(2.6, 0.9, 12.6), mid + V(-1.5, 0.35, 0)
		cut(c, eye, look, 47, -9)
		run(c, GO, function(k, dt, t)
			plain(p)
			local low, set = out(seg(t, 0, 0.26)), seg(t, 0.56, GO)
			p.cf = body(G, pi - 0.42, S, -0.5 * low - 0.12 * set, rad(-17 * low)) * A(0, 0, rad(-7 * low))
			p.rh = reach(1.62, -0.42, -1.0, -30)
			p.lh = reach(0.95, 0.1, -1.2, 0, 0, -60)
			p.rf, p.lf = foot(0.66, -1.2, 0.35), foot(-0.72, -1.2, -0.35)
			face(p, t < 0.14 and "Shut" or "Open", "Smirk")
			red(out(seg(t, 0.14, 0.24)), t)
			local h = hand()
			local grow = out(seg(t, 0.06, 0.5), 2)
			-- bolts run off his fist in every direction, a few of them down into the road
			for i = 1, 9 do
				local n = floor(t * 14 + i * 0.37)
				local dir = V(dice(i, n), dice(i, n + 5) * 0.9 + 0.1, dice(i, n + 9) * 0.6 + 0.35).Unit
				local long = (3 + 4 * abs(dice(i, n + 2))) * grow
				local to = i % 3 == 0 and V(h.X + dir.X * 5, FLOOR + 0.1, h.Z + dir.Z * 4) or h + dir * long
				arcs(i, grow > 0.05 and h or nil, to, 0.62 * grow, 0.85, t + i * 0.013)
			end
			claw(h, (3.9 + 0.7 * dice(floor(t * 22), 1)) * grow, 0.2 + 0.1 * abs(dice(floor(t * 22), 4)))
			-- and spiders of it crawl away over the asphalt
			for i = 1, 8 do
				local a = i / 8 * pi * 2 + 0.3
				local run0 = (t * 1.7 + i * 0.29) % 1
				local far = V(cos(a), 0, sin(a)) * (8 + 4 * abs(dice(i, 3)))
				local ground = V(h.X, FLOOR + 0.15, h.Z)
				local line = grow > 0.3 and run0 or 0
				spider(i, line > 0 and ground or nil, ground + far, 0.5, 1.3, t, math.max(0, line * 1.3 - 0.45), math.min(1, line * 1.3))
			end
			chips(t > 0.2 and t - 0.2 or nil)
			shine(h + V(0, 0.4, 1), 2.4 * grow * (0.7 + 0.3 * dice(floor(t * 24), 8)))
			if every(t, dt, 9) and grow > 0.2 then
				FX.Sound("zap", 1.5 + 0.7 * k, 0.8)
				hoop(V(h.X, FLOOR + 0.2, h.Z), 1, 7 + 3 * k, floor(t * 9) % 2 == 0 and CYAN or VOLT, 0.22, nil, true)
			end
			breeze(c, dt, 0.05 * dice(floor(t * 20), 2), 0.06 * grow)
			FX.Shake(0.25 * grow + 0.25 * set)
			-- the lens is drawn in, then snaps closer for the last breath
			cam(eye + V(-0.9, 0.2, -1.5) * smooth(k) + V(-0.4, 0.1, -1.1) * out(set), look, 47 - 5 * out(set), lerp(-9, -4, k))
		end)

		-- 2. gone. What is left of him stands in the street like a row of burnt frames
		red(0, 0); claw(); chips()
		for i = 1, 9 do arcs(i) end
		for i = 1, 8 do spider(i) end
		local chest = V(BOSS.X, FLOOR + 9, BOSS.Z + 5.5)
		local from = mid + V(0, 0.2, 0)
		local way = (chest - from).Unit
		local HERE = GO + 0.2 -- he is at the boss
		local ghosts: { any } = {}
		for i = 1, 4 do
			local g: any = OrbHero.new(c.rig.heroId or "MaskedNinja", i % 2 == 0 and CYAN or VOLT)
			for _, e in g.parts do cel(e.part) end
			g.puppet = true
			keep(c, g.model)
			local hl = Instance.new("Highlight")
			hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = i % 2 == 0 and CYAN or VOLT, 0.15, WHITE, Enum.HighlightDepthMode.Occluded, g.model
			g.model.Parent = nil
			ghosts[i] = { g = g, hl = hl, at = (i - 1) * 0.235 }
		end
		local trail = storm(c, "NinjaTrail", 3, 20, function(u: number): number return 0.35 + 0.65 * u end)
		local blade = storm(c, "NinjaBlade", 5, 7)
		hide(function(at) return (at - G).Magnitude < 15 or at.Z > G.Z - 4 end)
		local side = G.X > 0 and -1 or 1
		local eye2, look2 = G + V(side * 9, 5.4, 12.5), G:Lerp(chest, 0.42) + V(0, 2.4, 0)
		cut(c, eye2, look2, 62, side * 5)
		FX.SpeedLines(0.5, ICE)
		FX.Sound("thunder", 1.5, 1.4); FX.Sound("lunge", 1.2, 1.4)
		hoop(G + V(0, 0.3, 0), 1.2, 12, CYAN, 0.36, NAVY); hoop(across(mid, way), 0.8, 7.5, ICE, 0.26, nil, true)
		FX.Puffs(G + V(0, 0.4, 0), 7, 7, 1.2, DUST, 0.45, 1.2)
		local function lunge(at: Vector3, k: number): CFrame
			return CFrame.lookAt(at, at + way) * A(rad(-30), 0, rad(-10 + 26 * k))
		end
		run(c, HERE, function(k, _, t)
			local go = inn(k, 1.4)
			local at = from:Lerp(chest - way * 5.6, go)
			plain(p)
			p.cf = lunge(at, k)
			p.rh, p.lh = reach(0.55, 0.15, -1.75, 10), reach(-1.2, -0.1, 0.9)
			p.rf, p.lf = foot(0.4, -1.1, 0.9, -50), foot(-0.4, -1.25, 0.4, -30)
			face(p, "Open", "Open")
			for _, e in ghosts do
				if go >= e.at and c.once("ghost" .. e.at) then
					local q = e.g.pose
					q.scale, q.cf, q.rh, q.lh, q.rf, q.lf, q.eyes, q.mouth = S, lunge(from:Lerp(chest, e.at), e.at * 2), p.rh, p.lh, p.rf, p.lf, "EyesOpen", "MouthOpen"
					e.g.model.Parent = FX.Folder
					e.g:Render()
				end
			end
			for i = 1, 3 do trail(i, from + V(0, -0.9 + i * 0.5, 0), at + V(0, -0.9 + i * 0.5, 0), 1.5 - i * 0.3, 1.1 + i * 0.35, t) end
			local h = hand()
			for i = 1, 5 do blade(i, h - way * 1.2, h + way * 4.6 + V(dice(i, floor(t * 30)), dice(i, floor(t * 30) + 4), 0) * 1.6, 0.9, 0.6, t + i * 0.01) end
			shine(at, 3)
			cam(eye2 + way * 5 * go, look2:Lerp(chest, go * 0.7), 62, side * 5 * (1 - k))
		end)

		-- 3. close, from the side: his arm is in the boss up to the elbow, and the light has not come out yet
		local eye3, look3 = chest + V(side * 11, -2.6, 11.5), chest + V(side * 0.4, -0.5, 2.6)
		cut(c, eye3, look3, 52, side * -8)
		FX.Sound("steel", 0.8, 1.2)
		local cage = storm(c, "NinjaCage", 7, 9)
		local wound = burst(c, "NinjaWound", { VOLT, CYAN, WHITE }, 15)
		local stood = chest - way * 4.9
		run(c, hit, function(k, _, t)
			plain(p)
			p.cf = lunge(stood + way * 0.5 * out(k), 1)
			p.rh, p.lh = reach(0.5, 0.12, -1.85, 10), reach(-1.25, -0.05, 0.75)
			p.rf, p.lf = foot(0.4, -1.1, 0.9, -50), foot(-0.4, -1.25, 0.4, -30)
			face(p, "Open", "Open")
			for i, e in ghosts do -- they go out one by one
				local gone = seg(t, HERE + (i - 1) * 0.05, HERE + 0.14 + (i - 1) * 0.06)
				e.hl.FillTransparency, e.hl.OutlineTransparency = lerp(0.15, 1, gone), gone
				for _, q in e.g.parts do q.part.Transparency = math.max(q.part.Transparency, gone) end
			end
			for i = 1, 3 do trail(i, from + V(0, -0.9 + i * 0.5, 0), stood + V(0, -0.9 + i * 0.5, 0), (1.5 - i * 0.3) * (1 - 0.7 * k), 1.1 + i * 0.35, t) end
			local h = hand()
			for i = 1, 5 do blade(i, h - way * 1.6, h + way * 4 + V(dice(i, floor(t * 30)), dice(i, floor(t * 30) + 4), 0) * 2.4, 1.05, 0.8, t + i * 0.01) end
			for i = 1, 7 do -- it crawls over the boss
				local a = i / 7 * pi * 2 + dice(i, floor(t * 14)) * 0.3
				local r = (5 + 5 * k) * (0.8 + 0.3 * dice(i, 6))
				cage(i, chest + V(0, 0, 0.6), chest + V(cos(a) * r, sin(a) * r * 0.95, 1.4), 0.75, 1.5, t, 0, out(k * 1.6))
			end
			wound(chest + V(0, 0, 1.2), 3.6 + 2.6 * k, 0.22 + 0.08 * dice(floor(t * 24), 2))
			shine(chest + V(0, 0, 4), 3.4)
			FX.Shake(0.35 + 0.4 * k)
			cam(eye3 + V(-side * 1.2, 0.2, -1.4) * smooth(k), look3, 52 - 6 * inn(k, 2), side * lerp(-8, -4, k))
		end)

		-- 4. now it has: one crooked cut from shoulder to hip, on paper
		for _, e in ghosts do e.g.model.Parent = nil end
		for i = 1, 3 do trail(i) end
		for i = 1, 5 do blade(i) end
		local eye4, look4 = eye3 + V(-side * 1.2, 0.2, -1.4), look3
		page(c, eye4, look4, chest, 46, hex("DDF7FF"), 13, 0.13)
		FX.ImpactFrame(CYAN); CameraRig.Hit(1); FX.Shake(SHAKE)
		FX.Sound("thunder", 0.9, 1.8); FX.Sound("cleave", 0.8, 1.2); FX.Sound("blastBig", 1.2, 0.9)
		local gash = storm(c, "NinjaGash", 2, 12, leafy)
		hoop(toLens(chest + V(0, 0, 2)), 2, 19, CYAN, 0.42, NAVY); hoop(V(BOSS.X, FLOOR + 0.4, BOSS.Z + 6), 3, 24, VOLT, 0.5, NAVY)
		FX.Burst(chest, "spark", 26, WHITE, CYAN, 42, 1.8, 0.5)
		local debris = rubble(c, 16, V(BOSS.X, FLOOR + 1, BOSS.Z + 7), 15)
		local BACK = hit + 0.17
		watch(c, function(_, t)
			local T = t - hit
			local fade = 1 - seg(T, 0.12, 0.42)
			local d = V(side * -0.72, 0.7, 0)
			local core = chest + V(0, 0, 2.6)
			for i = 1, 2 do
				local n = i == 1 and d or V(side * 0.5, 0.86, 0)
				gash(i, fade > 0 and core - n * 13 or nil, core + n * 13, (i == 1 and 2.6 or 1.2) * fade, 1.3, floor(T * 9) / 9 + i, 0, out(seg(T, 0, 0.06)))
			end
			for i = 1, 7 do
				local a = i / 7 * pi * 2 + dice(i, floor(t * 14)) * 0.3
				cage(i, fade > 0.1 and chest + V(0, 0, 0.6) or nil, chest + V(cos(a) * 9, sin(a) * 8, 1.6), 0.7 * fade, 1.6, t)
			end
			wound(chest + V(0, 0, 1.2), 10, seg(T, 0, 0.4))
			debris(T)
			plain(p)
			local home2 = V(home.X, home.Y, home.Z)
			if t < BACK then
				p.cf = lunge(stood + way * 0.5, 1)
				p.rh, p.lh = reach(1.3, 0.35, -0.6, 40), reach(-1.25, -0.05, 0.75)
				cam(eye4 + V(side * 1.4, 0.6, 2.2) * out(T / 0.17), look4, 48, side * -4)
				return
			end
			-- the light itself runs home, and there he is, leaning into the next run
			local e = seg(t, BACK, last)
			if c.once("home") then
				trail(1); hoop(home2 + V(0, 0.3, 0), 1, 9, CYAN, 0.35, NAVY); FX.Sound("zap", 1.2, 1); FX.SpeedLines(0.18, CYAN); FX.Mood()
			end
			local run1 = seg(e, 0, 0.55)
			for i = 1, 3 do trail(i, run1 < 1 and chest + V(0, i - 2, 0) or nil, home2 + V(0, 2.2 + i * 0.4, 0), 1.6 - i * 0.3, 1.6, t, seg(run1, 0.35, 1), seg(run1, 0, 0.5)) end
			p.cf = body(home2, 0, S, -0.15, rad(-24))
			p.rh, p.lh = reach(1.25, -0.5, 0.35), reach(-1.1, -0.2, -0.75)
			p.rf, p.lf = foot(0.5, -1.35, 0.5), foot(-0.5, -1.4, -0.5)
			face(p, "Open", "Smirk")
			local h = hand()
			for i = 1, 5 do
				local dir = V(dice(i, floor(t * 16)), dice(i, floor(t * 16) + 4), dice(i, floor(t * 16) + 8))
				blade(i, h, h + dir * 3.4, 0.55, 0.7, t + i * 0.01)
			end
			shine(h, 2 * (1 - e))
			settle(seg(e, 0, 0.92), eye4 + V(side * 1.4, 0.6, 2.2), look4, 48, side * -4)
		end)
	end

	------------------------------------------------------------------ E: four holes in the world
	function scenes.SpiralVoidPull(c: any)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local G = V(clamp(home.X, -16, 16), FLOOR, clamp(home.Z, -2, 27))
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local hide = bricks(c)
		hide(function(at) return at.Z > G.Z - 6 or (at - G).Magnitude < 14 end)
		local red = stare(c)
		local LOOKS, TEAR = 0.26, 0.74
		local ink = VoidFX.MakeInk("NinjaVoid")
		keep(c, ink)

		-- 1. his eye. The picture itself starts to turn round it
		FX.Mood(hex("B8A8C8"), -0.18, 0.2, -0.55)
		FX.Sound("void", 0.8, 1.1); FX.Sound("wind", 0.6, 1, 0.8)
		-- the brush strokes lie between him and the lens: drawn on glass, wound round the eye
		local frame: { any } = {}
		for i, l in { { "NinjaVoid_White", ink.white, 1.0, 1.0 }, { "NinjaVoid_Hair", ink.white, 0.86, 1.6 }, { "NinjaVoid_Dark", ink.black, 1.08, 1.35 }, { "NinjaVoid_Dark", ink.black, 0.7, 2.1 } } :: { any } do
			local q = Kit:WaitForChild(l[1]):Clone()
			q.Name, q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow, q.CFrame, q.Parent = "VoidInk", true, false, false, false, false, AWAY, l[2]
			cel(q)
			frame[i] = { p = q, base = q.Size, at = q:GetAttribute("At"), size = l[3], turn = l[4] }
		end
		local closing = VoidFX.MakeHole(ink)
		p.cf = body(G, pi - 0.3, S)
		local eyeAt: Vector3 = p.cf * (V(-0.37, 0.1, -1.05) * S)
		local eye, look = eyeAt + V(1.9, 0.35, 8.6), eyeAt + V(0.55, -0.1, 0)
		cut(c, eye, look, 44, -6)
		run(c, TEAR, function(k, dt, t)
			plain(p)
			local push = smooth(seg(t, LOOKS, TEAR))
			p.cf = body(G, pi - 0.3 + 0.12 * push, S, 0, rad(-3))
			p.rh = reach(0.42, 0.72, -1.12, 70):Lerp(reach(1.15, 0.9, -0.75, 60), out(seg(t, 0.1, LOOKS))) -- lifts the band off it
			p.lh = reach(-1.2, -0.5, -0.2)
			face(p, t < LOOKS - 0.06 and "Shut" or "Open", "Smirk")
			local wide = out(seg(t, LOOKS - 0.04, LOOKS + 0.08))
			red(wide * (1 + 0.12 * sin(t * 9)), t)
			local at: Vector3 = p.cf * (V(-0.37, 0.1, -1.05) * S)
			if t > LOOKS and c.once("eye") then
				spark(at + lensFrom(at) * 0.8, 1.5, CRIMSON, NIGHT); FX.Sound("steel", 1.3, 1.3); FX.Sound("sub", 0.9, 1); CameraRig.Hit(0.35)
				hoop(toLens(at + lensFrom(at) * 0.5), 0.3, 2.6, CRIMSON, 0.3, NIGHT, true)
			end
			breeze(c, dt, 0.06 * push, 0.05 * sin(t * 13))
			local e = eye:Lerp(at + V(1.0, 0.15, 5.4), push)
			local to = look:Lerp(at + V(0.1, 0, 0), push)
			local roll = lerp(-6, 16, push)
			cam(e, to, lerp(44, 38, push), roll)
			-- on the glass
			local lens = CameraRig.Override or CFrame.lookAt(e, to)
			local seen = lens:PointToObjectSpace(at)
			local spot = lens * CFrame.new(seen * (2.6 / -seen.Z)) * A(pi / 2, 0, 0)
			local r = lerp(5.6, 2.1, out(seg(t, 0.04, TEAR), 2))
			for i, q in frame do
				local s = r * q.size
				q.p.Size = V(0.05, q.base.Y * s, q.base.Z * s) -- sculpted flat along X
				q.p.CFrame = spot * CFrame.new(0, i * 0.01, 0) * A(0, -(1.2 + t * 2.4) * q.turn - 3 * push * push, 0) * CFrame.new(q.at.X * s, 0, q.at.Z * s) * q.at.Rotation
			end
			-- and at the end it shuts over the lens
			local shut = seg(t, TEAR - 0.13, TEAR)
			closing(shut > 0 and spot * CFrame.new(0, 0.08, 0) or nil, 6 * inn(shut, 1.6), t * 1.6, 0.6)
		end)
		for _, q in frame do q.p:Destroy() end
		closing(); red(0, 0)

		-- 2. along the line behind the paddles: they tear open one after another, and the street starts to run into the fifth
		hide(nil)
		local holes: { any } = {}
		for i, x in VoidFX.Spots do holes[i] = { draw = VoidFX.MakeHole(ink), x = x, at = TEAR + (i - 1) * 0.075 } end
		local drain, exit = VoidFX.MakeHole(ink), VoidFX.MakeHole(ink)
		local cord = VoidFX.MakeStreak(ink, 30)
		local D = V(home.X, FLOOR + 5.2, home.Z):Lerp(V(BOSS.X, FLOOR + 5.2, BOSS.Z + 5), 0.45) -- where the server draws the blocks to
		local X = V(BOSS.X, FLOOR + 8.5, BOSS.Z + 11)
		local bits = inked(c, "NinjaVoidBits", NIGHT)
		local loose: { any } = {}
		for i = 1, 22 do
			loose[i] = { p = solid(bits, "box", ({ hex("F2B23C"), hex("5AA9E8"), hex("D9D4E4"), ROAD })[i % 4 + 1]), a = i * 2.39996, r = 9 + 7 * abs(dice(i, 1)), off = (i * 0.618) % 1, s = 0.7 + 0.9 * abs(dice(i, 2)) }
		end
		local eye2, look2 = V(-27, FLOOR + 6.5, 50), V(-9, FLOOR + 3.5, 38)
		local eye3, look3, look4 = V(0, FLOOR + 28, 50), V(0, FLOOR + 1, 30), V(0, FLOOR + 1, 10)
		cut(c, eye2, look2, 62, 9)
		FX.Sound("void", 1, 1.4); FX.Sound("wind", 0.9, 1.4, 0.9)
		watch(c, function(_, t)
			local sweep, tilt = smooth(seg(t, TEAR, 1.14)), smooth(seg(t, 1.17, hit + 0.02)) -- up and back over the four, then along the cord
			local over = seg(t, hit, last)
			plain(p)
			p.cf = body(home, 0, S, 0.3 * out(sweep), rad(6 * sweep))
			p.rh, p.lh = reach(1.35, 0.35, -0.65, 30), reach(-1.35, 0.35, -0.65, 30)
			face(p, "Open", "Smirk")
			for i, h in holes do
				local k = seg(t, h.at, h.at + 0.24)
				if k > 0 then
					if c.once("tear" .. i) then
						local s = VoidFX.Stand(h.x)
						VoidFX.Hoop(CFrame.new(s.Position) * A(0.3, 0, 0), 1, 13, i % 2 == 0 and PAPER or NIGHT, 0.34)
						VoidFX.Hoop(CFrame.new(s.Position + V(0, 0.3, 0)) * A(0.3, 0, 0), 0.6, 8, CRIMSON, 0.26)
						FX.Sound("energyBlast", 1.5 - i * 0.12, 0.6); FX.Shake(0.55)
					end
					-- they face the lens first and lie down as it climbs
					local stand = VoidFX.Stand(h.x)
					local up = stand.Position + V(0, 3.4 * (1 - sweep), 0)
					local turned = CFrame.new(up) * A(lerp(1.02, -0.6, sweep), 0, lerp(0.5, 0, sweep))
					h.draw(turned, VoidFX.Radius * out(k, 3) * (1 + 0.22 * sin(k * pi)), os.clock() + i * 0.7 + 2 * (1 - k), 1 + 0.5 * (1 - over))
				end
			end
			local pull = seg(t, 0.98, 1.3)
			local shut = seg(t, last - 0.14, last)
			drain(pull > 0 and CFrame.new(D) * A(0.35, 0, 0) or nil, 7.5 * out(pull) * (1 - inn(shut, 2)), t * 1.8, 1.2)
			if pull > 0 and c.once("drain") then FX.Sound("void", 0.7, 1.2); hoop(CFrame.new(D) * A(0.35, 0, 0), 15, 2, PAPER, 0.4, nil, true) end
			for i, q in loose do
				local u = pull > 0 and (seg(t, 0.98, last) * 1.5 + q.off * 0.6) or 0
				if u <= 0 or u >= 1 or shut > 0.6 then q.p.CFrame = AWAY continue end
				local r = q.r * (1 - u) ^ 1.3
				local a = q.a + u * u * 7
				q.p.Size = V(1.7, 1, 1.2) * q.s * (1 - 0.8 * u)
				q.p.CFrame = CFrame.new(D + V(cos(a) * r, lerp(-4, 0.4, u) + 2.2 * sin(u * pi), sin(a) * r)) * A(u * 9 + i, a, u * 6)
			end
			local open = seg(t, 1.1, 1.32)
			if open > 0 and c.once("exit") then
				VoidFX.Hoop(CFrame.new(X) * A(1.2, 0, 0), 1.5, 15, PAPER, 0.4); VoidFX.Hoop(CFrame.new(X) * A(1.2, 0, 0), 1, 9, CRIMSON, 0.32)
				FX.Sound("energyBlast", 1.1, 1.1); FX.Shake(0.8)
			end
			exit(open > 0 and CFrame.new(X) * A(lerp(1.15, 0.6, over), 0, 0) or nil, 6.6 * out(open) * (1 + 0.2 * sin(open * pi)) * (1 - inn(shut, 2)), t * 1.8 + 2, 1.5)
			-- a cord of space runs from the line to the boss: this is where a lost ball goes
			local shot = seg(t, 1.16, 1.36)
			cord(shot > 0 and VoidFX.Stand(7).Position + V(0, 2, 0) or nil, X, seg(t, 1.38, 1.72), out(shot, 2), 1.5, t)
			if t < hit then
				cam(eye2:Lerp(eye3, sweep), look2:Lerp(look3, sweep):Lerp(look4, tilt), 62, 9 * (1 - sweep))
			else
				if c.once("land") then FX.Mood(); FX.Sound("sub", 0.8, 0.8) end
				settle(seg(over, 0, 0.94), eye3, look4, 62, 0)
			end
		end)
	end

	------------------------------------------------------------------ R: the winged samurai
	-- flames that stand up round a place: tongues of azure in two tones
	local function aura(c: any, count: number): (Vector3?, number?, number?, number?) -> ()
		local a, b = inked(c, "NinjaAura", WingedTitanRig.Ink, WingedTitanRig.Azure, 0.15), inked(c, "NinjaAuraPale", nil, WingedTitanRig.Pale, 0.05)
		local list: { any } = {}
		for i = 1, count do
			local lit = i % 3 == 0
			list[i] = { p = solid(lit and b or a, "spike", lit and WingedTitanRig.Pale or WingedTitanRig.Azure), a = i * 2.39996, off = (i * 0.618) % 1, d = 0.6 + 0.5 * abs(dice(i, 5)), lit = lit }
		end
		return function(at: Vector3?, r: number?, tall: number?, t: number?)
			for i, q in list do
				if not at or not r or not tall or not t or tall < 0.1 then q.p.CFrame = AWAY continue end
				local u = (t * 1.5 + q.off) % 1
				local a1 = q.a + u * 0.8
				local spot = at + V(cos(a1) * r * (1 - 0.25 * u), u * tall * 0.75, sin(a1) * r * 0.55)
				stab(q.p, spot, V(cos(a1) * 0.3 + 0.2 * sin(t * 9 + i), 1, 0).Unit, tall * 0.62 * sin(pi * clamp(u + 0.12, 0, 1)) * q.d, tall * 0.13 * q.d * (1 - u * 0.7))
			end
		end
	end

	function scenes.WarpingGiantShuriken(c: any)
		CameraRig.Cap = SHAKE
		local p, S = begin(c)
		local home: Vector3 = c.pos
		local hit, last = c.data.HitAt, c.data.Duration
		calm(c.crew[1])
		local G = V(clamp(home.X, -9, 9), FLOOR, clamp(home.Z, 12, 24))
		local mid = G + V(0, OrbHero.STAND * S, 0)
		local T0 = V(G.X * 0.5, FLOOR, G.Z + 13) -- where the giant stands
		local hide = bricks(c)
		hide(function() return true end)
		local red = stare(c)
		local wisps = aura(c, 34)
		local titan = WingedTitanRig.new(FX.Folder)
		keep(c, titan)
		local ropes: { any } = {}
		local cloth = inked(c, "NinjaRopes", WingedTitanRig.Ink, WingedTitanRig.Azure, 0.2)
		for i = 1, 6 do ropes[i] = ribbon(cloth, 14, { { WingedTitanRig.Deep, 1.2 }, { WingedTitanRig.Azure, 0.8 }, { WingedTitanRig.Pale, 0.26 } }) end
		local stones = rubble(c, 20, T0 + V(0, 0, -4), 22)
		local shine = light(c, WingedTitanRig.Azure)
		local WAKE, RISEN, SEEN, THROW = 0.42, 1.1, 2.65, 3.45
		local spin = 0
		local function seals(t: number)
			p.rh, p.lh = reach(0.16, -0.25 + 0.03 * sin(t * 40), -1.22, 80, 0, 10), reach(-0.16, -0.3 - 0.03 * sin(t * 40), -1.2, 80, 0, -10)
		end
		local function wind(t: number, power: number) -- ribbons of it wind up round the giant
			for i, draw in ropes do
				local u0 = (t * 0.62 + i / 6) % 1.5
				local a = i * pi / 3
				draw(power > 0.03 and function(u: number): Vector3
					local b = a + u * 4.4 + t * 0.7
					local r = 11 + 5 * u
					return T0 + V(cos(b) * r, 0.5 + 33 * u, sin(b) * r * 0.55 + 1)
				end or nil, clamp(u0 - 0.5, 0, 1), clamp(u0, 0, 1), 1.5 * power)
			end
		end

		-- 1. both his eyes, for once; and the road behind him breaks open
		FX.Mood(hex("5C9CFF"), -0.3, 0.3, -0.15)
		FX.Sound("sub", 0.7, 1); FX.Sound("charge", 0.6, 1)
		local eye, look = G + V(2.0, 1.7, -10.6), mid + V(0, 0.55, 0)
		local eye1, look1 = G + V(5.5, 3.2, -25), T0 + V(0, 15.5, 0)
		cut(c, eye, look, 42, 5)
		run(c, RISEN, function(_, dt, t)
			plain(p)
			p.cf = body(G, 0, S, 0.25 * out(seg(t, WAKE, RISEN)))
			seals(t)
			face(p, t < 0.15 and "Shut" or "Open", "Smirk")
			red(out(seg(t, 0.15, 0.24)) * (1 - seg(t, 0.8, 0.95)), t)
			if t > 0.17 and c.once("eyes") then
				for s = -1, 1, 2 do
					local at: Vector3 = p.cf * (V(s * 0.37, 0.1, -1.15) * S)
					spark(at + lensFrom(at) * 0.5, 2, CRIMSON, NIGHT)
				end
				FX.Sound("steel", 1.2, 1.3); hoop(G + V(0, 0.25, 0), 1, 9, CRIMSON, 0.35, NIGHT)
			end
			local up = out(seg(t, WAKE, RISEN), 2.6)
			if up > 0 then
				if c.once("rise") then
					CameraRig.Hit(0.6); FX.Shake(1.1); FX.Sound("rock", 0.6, 1.5); FX.Sound("energyBlast", 0.6, 1.6); FX.Sound("blastBig", 0.8, 0.9)
					hoop(T0 + V(0, 0.4, -2), 3, 34, WingedTitanRig.Azure, 0.7, WingedTitanRig.Ink); hoop(G + V(0, 0.3, 0), 1, 16, WingedTitanRig.Pale, 0.5)
					FX.Puffs(T0 + V(0, 0.6, 2), 12, 17, 1.7, SMOKE, 0.8, 3)
				end
				titan:Pose(CFrame.new(T0 + V(0, -31 * (1 - up), 0)), 1, t, { cross = 1, spread = 0.1 + 0.5 * up, nod = 0.22 * (1 - up), spin = spin })
				spin += dt * 5
				stones(t - WAKE)
				shine(T0 + V(0, 12, -14), 2.2 * up)
				if t < 0.98 then FX.Shake(0.5) end
			end
			wisps(T0 + V(0, 0, -2), 13, 15 * up, t); wind(t, up)
			breeze(c, dt, -0.05 * up, 0.05 * sin(t * 17))
			local e = smooth(seg(t, WAKE - 0.02, RISEN - 0.04))
			cam((eye + V(-0.6, 0.1, 1.4) * smooth(seg(t, 0, WAKE))):Lerp(eye1, e), look:Lerp(look1, e), lerp(42, 62, e), lerp(5, -3, e))
		end)

		-- 2. slowly, straight at it
		red(0, 0); stones()
		p.cf = body(G, 0, S, 0.25)
		local eye2, look2 = T0 + V(0, 17.5, -37), T0 + V(0, 17.2, 0)
		cut(c, eye2, look2, 56, 0)
		FX.Sound("void", 0.6, 1.2); FX.Sound("sub", 0.6, 1.1)
		run(c, SEEN, function(k, dt, t)
			seals(t)
			local creep = smooth(k)
			local burn = out(seg(t, 1.75, 1.9)) * (1 - 0.5 * seg(t, 2.1, SEEN))
			spin += dt * 1.1 -- slow motion
			titan:Pose(CFrame.new(T0), 1, 1.1 + (t - RISEN) * 0.6, { cross = 1, spread = lerp(0.6, 1, out(k, 2)), nod = lerp(0.1, -0.02, creep), spin = spin, flare = 1 + burn })
			wisps(T0 + V(0, 0, 7), 21, 25, t * 0.5); wind(t * 0.6 + 2, 0.75)
			shine(T0 + V(0, 20, -17), 1.6 + burn)
			if t > 1.78 and c.once("glare") then
				local e: Vector3 = titan.eye
				for s = -1, 1, 2 do
					local at = V(T0.X + (e.X - T0.X) * s, e.Y, e.Z)
					spark(at + lensFrom(at) * 1.4, 5, CRIMSON, NIGHT)
				end
				FX.Sound("steel", 0.8, 1.6); FX.Sound("sub", 0.8, 1); FX.Shake(0.5)
			end
			if t > 2.22 and c.once("gem") then
				local g: Vector3 = titan.gem
				spark(g + lensFrom(g) * 1.2, 5.5, WHITE, WingedTitanRig.Deep); FX.Sound("chime", 0.9, 1.1)
			end
			cam(eye2:Lerp(T0 + V(0, 18.6, -31.5), creep), look2:Lerp(T0 + V(0, 18.2, 0), creep), lerp(58, 53, creep), 1.5 * sin(k * pi))
		end)

		-- 3. it uncrosses its arms
		local RELEASE = 3.04
		local lane = T0.X > 0 and -1 or 1
		local eye3, look3 = T0 + V(lane * 12, 8, -47), T0 + V(lane * -1, 16.5, -8)
		local riftInk = VoidFX.MakeInk("NinjaRift")
		keep(c, riftInk)
		local doors: { any } = {}
		for i, side in { "R", "L" } do
			local s = i == 1 and 1 or -1
			doors[i] = { draw = VoidFX.MakeHole(riftInk), side = side, at = T0 + V(s * 27, 20, -10), star = WingedTitanRig.MakeStar(titan.model), from = AWAY }
		end
		cut(c, eye3, look3, 62, lane * 6)
		FX.Sound("swing", 0.5, 1.4)
		run(c, THROW, function(_, dt, t)
			local wound2, fling = smooth(seg(t, SEEN, 2.88)), out(seg(t, 2.88, RELEASE + 0.08), 2)
			seals(t)
			spin += dt * lerp(6, 34, wound2)
			local held = t < RELEASE
			titan:Pose(CFrame.new(T0 + V(0, 0, -1.6 * fling + 1.2 * wound2 * (1 - fling))) * A(-0.09 * fling, 0, 0), 1, t, { cross = 1 - fling, spread = 1 - 0.25 * wound2 * (1 - fling), nod = 0.14 * wound2 * (1 - fling) - 0.06 * fling, spin = spin, held = held, flare = 1.8 })
			wisps(T0 + V(0, 0, -1), 14, 13 + 5 * fling, t); wind(t + 1, 1)
			shine(T0 + V(0, 18, -20), 2.6)
			if not held and c.once("release") then
				for _, d in doors do d.from = titan.hands[d.side] end
				page(c, eye3, look3, T0 + V(0, 18, 0), 80, hex("D9F3FF"), 30, 0.13, function(on: boolean)
					if titan.model.Parent then titan:Shade(on and NIGHT or nil, on and hex("8FE4FF") or nil) end
				end)
				FX.ImpactFrame(WingedTitanRig.Azure); CameraRig.Hit(1); FX.Shake(SHAKE)
				FX.Sound("cleave", 0.6, 1.6); FX.Sound("blastBig", 0.8, 1.3); FX.Sound("lunge", 0.6, 1.4)
				hoop(across(T0 + V(0, 17, -8), V(0, 0, -1)), 4, 36, WingedTitanRig.Pale, 0.5, WingedTitanRig.Ink, true); hoop(T0 + V(0, 0.4, -4), 4, 38, WingedTitanRig.Azure, 0.6, WingedTitanRig.Ink)
				FX.SpeedLines(0.3, WingedTitanRig.Pale)
			end
			for i, d in doors do
				local open, shut = out(seg(t, RELEASE - 0.06, RELEASE + 0.12)), seg(t, THROW - 0.11, THROW)
				local fly = seg(t, RELEASE + 0.05, THROW - 0.1)
				local s = i == 1 and 1 or -1
				d.draw(open > 0 and CFrame.lookAt(d.at, d.at + lensFrom(d.at) + V(-s * 0.35, 0, 0)) * A(-pi / 2, 0, 0) or nil, 8 * open * (1 - shut * shut), t * 2, 1.4)
				if fly > 0 and fly < 1 and not held then
					local at = d.from.Position:Lerp(d.at, inn(fly, 1.5))
					d.star(CFrame.new(at) * A(lerp(0, 0.5, fly), s * 0.7 * fly, 0) * A(0, 0, -s * spin), WingedTitanRig.StarRadius * lerp(1, 0.35, inn(fly, 3)))
				else
					d.star()
				end
				if fly >= 1 and c.once("in" .. i) then VoidFX.Hoop(toLens(d.at), 7, 0.6, CRIMSON, 0.2); FX.Sound("void", 1.5, 0.9) end
			end
			cam(eye3 + V(lane * 2.2, 1.4, -2.6) * out(seg(t, RELEASE, THROW)), look3, 62, lane * lerp(6, 2, seg(t, SEEN, THROW)))
		end)

		-- 4. and down the street they come, out of nothing. Every one strikes where and when the server's does
		titan:Pose(); wisps(); wind(0, 0); shine()
		for _, d in doors do d.draw(); d.star() end
		hide(function(at) return at.Z > G.Z - 2 end)
		local mods: any = c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
		local n, wideR = mods.Shuriken or 8, mods.ShurikenRadius or 6
		local x0, z0 = home.X - GameConfig.ARENA_ORIGIN.X, math.max(home.Z - GameConfig.ARENA_ORIGIN.Z, -99)
		local edge = GameConfig.ARENA_WIDTH / 2 - 3
		local volley: { any } = {}
		for i = 1, n do
			local s, k = i % 2 == 0 and 1 or -1, i / n
			local x = clamp(x0 + (BOSS.X - GameConfig.ARENA_ORIGIN.X - x0) * k + s * 5 * (1 - i / (n + 1)), -edge, edge)
			local z = z0 + (BOSS.Z + 5 - GameConfig.ARENA_ORIGIN.Z - z0) * k
			local to = GameConfig.ARENA_ORIGIN + V(x, i == n and 8 or 1.8, z)
			volley[i] = {
				to = to, s = s, strike = hit + (i - 1) * 0.84 / (n - 1) + 0.18,
				from = V(clamp(to.X + s * 9, -24, 24), FLOOR + 13 + 2 * dice(i, 1), to.Z + 4),
				star = WingedTitanRig.MakeStar(titan.model),
				rift = VoidFX.MakeHole(riftInk), line = nil,
			}
		end
		local tails = inked(c, "NinjaTails", nil, WingedTitanRig.Azure, 0.05)
		local bangs: { any } = {}
		for i = 1, 4 do bangs[i] = burst(c, "NinjaBang", { WingedTitanRig.Deep, WingedTitanRig.Azure, WHITE }, 11) end
		for _, v in volley do
			v.line = ribbon(tails, 8, { { WingedTitanRig.Azure, 1 } }, function(u: number): number return 0.05 + 0.95 * u end)
		end
		local eye4, look4 = V(clamp(home.X * 0.4 + 17, -30, 30), FLOOR + 15, math.min(math.max(home.Z, 4) + 19, 46)), V(home.X * 0.5, FLOOR + 3, math.max(home.Z, 4) - 8)
		local eye5, look5 = V(15, FLOOR + 12, 3), V(BOSS.X - 1, FLOOR + 7, BOSS.Z)
		cut(c, eye4, look4, 62, -6)
		FX.Mood(hex("8CB8FF"), -0.12, 0.2, -0.1)
		FX.Sound("void", 1.3, 1.3)
		watch(c, function(_, t)
			plain(p)
			p.cf = body(home, 0, S, 0, rad(-6))
			p.rh, p.lh = reach(1.0, 0.2, -1.3, 20), reach(-1.2, -0.3, -0.2)
			face(p, "Open", "Smirk")
			local close = volley[n].strike
			for i, v in volley do
				local out0 = v.strike - 0.3
				local open, shut = seg(t, out0 - 0.16, out0), seg(t, out0 + 0.1, out0 + 0.28)
				local mouth = CFrame.lookAt(v.from, v.from + lensFrom(v.from) + (v.to - v.from).Unit * 0.55) * A(-pi / 2, 0, 0)
				v.rift(open > 0 and shut < 1 and mouth or nil, 5 * out(open) * (1 - shut * shut), t * 2.4 + i, 1.4)
				local fly = seg(t, out0, v.strike)
				if fly > 0 and fly < 1 then
					if c.once("out" .. i) then FX.Sound("swing", 0.9 + i * 0.05, 1); VoidFX.Hoop(mouth, 1, 8, i % 2 == 0 and PAPER or CRIMSON, 0.24) end
					local at = v.from:Lerp(v.to, inn(fly, 1.25))
					v.star(CFrame.lookAt(at, at + lensFrom(at)) * A(-0.45, v.s * 0.4, 0) * A(0, 0, t * 26 * v.s), (i == n and 6 or 4.8) * lerp(0.4, 1, out(seg(fly, 0, 0.35))))
				else
					v.star()
				end
				local trail = seg(t, v.strike, v.strike + 0.16)
				v.line(fly > 0 and trail < 1 and function(u: number): Vector3 return v.from:Lerp(v.to, u) end or nil, math.max(trail, inn(fly, 1.25) - 0.4), inn(fly, 1.25), 0.9 * (1 - trail))
				-- where it lands: a crown of splinters, and the rings
				local age = seg(t, v.strike, v.strike + 0.3)
				if age > 0 and c.once("strike" .. i) then
					local ground = V(v.to.X, FLOOR + 0.35, v.to.Z)
					hoop(ground, 1.5, wideR * 1.9, i % 2 == 0 and WingedTitanRig.Azure or WingedTitanRig.Pale, 0.42, WingedTitanRig.Ink)
					hoop(ground + V(0, 0.4, 0), 1, wideR * 1.2, NIGHT, 0.34, nil, true)
					FX.Burst(v.to, "spark", 10, WHITE, CYAN, 30, 1.5, 0.4)
					FX.Sound("blast", 1.1 - i * 0.03, 1.1); FX.Sound("steel", 0.9 + 0.05 * i, 0.8)
					FX.Shake(i == n and SHAKE or 0.75); CameraRig.Hit(i == n and 1 or 0.4)
					if i % 3 == 0 then FX.Puffs(ground, 5, wideR, 1.4, DUST, 0.5, 2.4) end
					if i == n then
						FX.ImpactFrame(WingedTitanRig.Azure); FX.Sound("blastBig", 0.7, 1.7); FX.Mood()
						hoop(toLens(v.to + V(0, 1, 2)), 3, 26, WingedTitanRig.Pale, 0.5, WingedTitanRig.Ink); hoop(ground, 4, 34, WingedTitanRig.Azure, 0.65, WingedTitanRig.Ink)
					end
				end
				if age > 0 then bangs[i % 4 + 1](v.to + V(0, 1.6, 0), i == n and 15 or 7.5, age) end -- four of them take turns: no more burn at once
			end
			local e = smooth(seg(t, THROW + 0.1, close - 0.1))
			if t < close + 0.12 then
				cam(eye4:Lerp(eye5, e), look4:Lerp(look5, e), lerp(62, 56, e), lerp(-6, 4, e))
			else
				settle(seg(t, close + 0.12, last), eye5, look5, 56, 4)
			end
		end)
	end

	return scenes
end
