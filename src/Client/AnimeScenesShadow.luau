--!strict
-- Shadow Risers. The Shadow Army Sovereign: ShadowStep, RiseShadows and ShadowArmyMarch, with the shadow
-- soldiers and the knight who leads them. Everything here is painted, never lit: flat obsidian and purple,
-- ink rims, SmoothPlastic only. AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")
-- ahead of the queue: a skill used seconds after joining must not cut with a blade that is still loading
task.spawn(function()
	local first = {}
	for _, name in { "FX_Slash", "FX_Star", "FX_Shock", "FX_Flame", "IceSpike", "Puff" } do table.insert(first, Kit:WaitForChild(name)) end
	game:GetService("ContentProvider"):PreloadAsync(first)
end)

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local HALF = GameConfig.ARENA_WIDTH / 2
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local EDGE, SMOKE, DEEP, VIOLET = hex("120C1E"), hex("2A1B3D"), hex("5B3FA8"), hex("8E5CFF")
local LILAC, SILVER, SPECTRAL = hex("C9B3FF"), hex("E6E2F4"), hex("5CFFB0")
local OBSIDIAN, PLATE = hex("14141C"), hex("40385E")
local KNIGHT, ROYAL, PLUM = hex("1A141C"), hex("6D3EC4"), hex("412378")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, foot, every = kit.begin, kit.watch, kit.cam, kit.face, kit.foot, kit.every
	local street, slam, glint = kit.street, kit.slam, kit.glint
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
	local function quiet(q: any, color: Color3, into: Instance): any
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Color, q.CFrame, q.Parent = color, AWAY, into
		return cel(q)
	end
	-- ball = a sphere that stretches, tube = along X, box, spike = tip up (+Y), flame
	local MESH: { [string]: string } = { spike = "IceSpike", flame = "FX_Flame" }
	local FLAME = (Kit:WaitForChild("FX_Flame") :: BasePart).Size
	local function solid(m: Instance, shape: string, color: Color3): any
		if MESH[shape] then
			local q: any = Kit:WaitForChild(MESH[shape]):Clone()
			if q:IsA("MeshPart") then q.TextureID = "" end
			return quiet(q, color, m)
		end
		local q = Instance.new("Part")
		if shape == "tube" then
			q.Shape = Enum.PartType.Cylinder
		elseif shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
		return quiet(q, color, m)
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, EDGE, t * 1.1))
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t))
	end
	local function spark(at: Vector3, size: number, color: Color3?)
		for i, l in { { 1.25, EDGE }, { 1, color or WHITE } } do
			local q = cel(FX.Mesh("FX_Star", CFrame.new(at + V(0, 0, i * 0.12)) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- one cut: pale edge, coloured body, ink rim; it thins out instead of glowing away
	local function swipe(cf: CFrame, r: number, t: number, color: Color3, way: number?)
		for i, l in { { 0.93, WHITE, 0.7 }, { 0.98, SILVER, 0.8 }, { 1.04, color, 0.9 }, { 1.12, EDGE, 1 } } do
			local z = r * (l[1] :: number)
			local function at(turn: number): CFrame
				return cf * A(0, turn * (way or 1), 0) * CFrame.new(0, -0.07 * (i - 1), -0.57 * z)
			end
			local q = cel(FX.Mesh("FX_Slash", at(-1), V(z, 2, z), l[2] :: Color3, 0))
			FX.Fade(q, t * (l[3] :: number), { CFrame = at(0.5) * FX.FLIP, Size = q.Size * V(1.12, 0.4, 0.1), Transparency = 0.1 }, "Quart")
		end
	end
	local function cross(mark: Vector3, r: number, t: number)
		for way = -1, 1, 2 do
			local cf = CFrame.new(mark) * A(rad(78), 0, 0) * A(0, way * (rad(46) - 0.5), 0) * CFrame.new(0, way * 0.15, 0.72 * r)
			swipe(cf, r, t, way > 0 and VIOLET or DEEP, way)
		end
	end
	local function puff(at: Vector3, n: number, spread: number, size: number, lift: number?)
		FX.Puffs(at, n, spread, size, SMOKE, 0.55, lift or 2)
		FX.Puffs(at + V(0, 0.4, 0), math.ceil(n * 0.5), spread * 0.7, size * 0.6, DEEP, 0.4, (lift or 2) * 1.3)
	end

	-- a flat pool of shadow with a purple edge that never quite holds still
	local function pool(c: any, lobes: number, ink: Color3?): (Vector3, number, number) -> ()
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = "ShadowPool", FX.Folder
		local list = {}
		for i = 0, lobes do
			for layer = 1, 2 do
				table.insert(list, { p = solid(m, "tube", layer == 1 and VIOLET or ink or EDGE), i = i, layer = layer })
			end
		end
		return function(at: Vector3, r: number, t: number)
			for _, q in list do
				if r < 0.05 then
					q.p.CFrame = AWAY
					continue
				end
				local a = q.i / lobes * pi * 2 + sin(t * 0.7 + q.i) * 0.2
				local far = q.i == 0 and 0 or r * (0.6 + 0.08 * sin(t * 3 + q.i * 2.1))
				local z = q.i == 0 and r * 0.86 or r * (0.4 + 0.07 * sin(t * 4 + q.i * 1.7))
				if q.layer == 1 then z += math.min(0.4, 0.12 * r) end
				q.p.Size = V(0.05, z * 2, z * 2)
				-- layers and lobes sit a hair apart so nothing flickers
				q.p.CFrame = CFrame.new(at.X + cos(a) * far, at.Y + 0.06 + q.layer * 0.05 + q.i * 0.002, at.Z + sin(a) * far) * A(0, 0, pi / 2)
			end
		end
	end
	-- smoke that keeps rolling off an area until the rate is set to nothing
	local function smoke(c: any): (Vector3, number, number) -> ()
		local hub = quiet(keep(c, Instance.new("Part")), SMOKE, FX.Folder)
		hub.Transparency = 1
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(DEEP, SMOKE)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.4, 2.4), NumberSequenceKeypoint.new(1, 3.4) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.5, 0.9), NumberRange.new(3, 7), 1.5
		e.Rotation, e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-90, 90), 0, 0
		e.EmissionDirection, e.Rate, e.Parent = Enum.NormalId.Top, 0, hub
		return function(at: Vector3, r: number, rate: number)
			hub.Size, hub.CFrame, e.Rate = V(r * 1.4, 0.1, r * 1.4), CFrame.new(at + V(0, 0.3, 0)), rate
		end
	end
	-- so black armour keeps its edges at night
	local function lantern(c: any): (any, PointLight)
		local lamp = quiet(keep(c, Instance.new("Part")), SMOKE, FX.Folder)
		lamp.Transparency, lamp.Size = 1, V(0.2, 0.2, 0.2)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = hex("D8CCFF"), 56, 0, lamp
		return lamp, light
	end
	-- the aura: ink outside, purple inside, lilac tongues at the core
	local function pillar(c: any): (Vector3, number, number, number) -> ()
		local m = inked(c, "ShadowAura", EDGE)
		local list = {}
		for i, l in { { SMOKE, 1, 1, 0.35 }, { DEEP, 0.84, 0.88, 0.15 }, { VIOLET, 0.62, 0.72, 0.15 } } do
			for n = 1, 2 do
				local q = solid(m, "flame", l[1] :: Color3)
				q.Transparency = l[4]
				table.insert(list, { p = q, w = l[2], h = l[3], n = n + i * 2 })
			end
		end
		return function(at: Vector3, w: number, h: number, t: number)
			for _, f in list do
				if w < 0.05 then
					f.p.CFrame = AWAY
					continue
				end
				local r, y = w * f.w, h * f.h * (f.n % 2 == 0 and 1 or 0.72) * (1 + 0.07 * sin(t * 17 + f.n * 2))
				f.p.Size = V(r * 2, y, r * 2)
				f.p.CFrame = CFrame.new(at + V(0, y * 0.48, 0)) * A(0, t * (f.n % 2 == 0 and 6 or -4.5) + f.n, 0)
			end
		end
	end
	-- his eyes turn solid purple; 0 puts it out
	local function flare(c: any): (number) -> ()
		local src = Kit:WaitForChild("ShadowSovereign_EyesOpen") :: BasePart
		local q: any = src:Clone()
		q.TextureID = ""
		quiet(keep(c, q), VIOLET, FX.Folder)
		local at = src:GetAttribute("C") :: Vector3
		return function(k: number)
			local s = c.rig.drawn or c.pose
			q.Transparency = 1 - 0.8 * clamp(k, 0, 1) -- lashes and pupil still read through it
			q.Size = src.Size * s.scale * 1.02
			q.CFrame = k > 0.02 and s.cf * CFrame.new((at + V(0, 0, -0.035)) * s.scale) or AWAY
		end
	end
	-- what he leaves behind at speed: whole silhouettes of him that thin out
	local function echoes(c: any, n: number): ((number, any) -> (), (number) -> ())
		local list = {}
		for i = 1, n do
			local g: any = OrbHero.new("ShadowSovereign", i % 2 == 0 and DEEP or hex("43307A"))
			keep(c, g.model)
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = 1, EDGE, Enum.HighlightDepthMode.Occluded, g.model
			for key, e in g.parts do
				cel(e.part)
				if key:match("^Eyes") or key:match("^Blade") then e.part.Color = LILAC elseif key:match("^Mouth") or key:match("^Hair") then e.part.Color = SMOKE end
				e.part.CFrame = AWAY
			end
			list[i] = { g = g, hl = hl, born = -1 }
		end
		return function(i: number, pose: any)
			local e = list[i]
			e.g:Render(table.clone(pose))
			e.born = os.clock()
		end, function(life: number)
			for _, e in list do
				if e.born > 0 then
					local k = clamp((os.clock() - e.born) / life, 0, 1)
					for key, q in e.g.parts do
						q.part.Transparency = e.g.visible[key] and 0.12 + 0.88 * k * k or 1
					end
					e.hl.OutlineTransparency = 0.2 + 0.8 * k
				end
			end
		end
	end
	-- height of whatever stands on the street at this spot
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

	-- right in front of the boss there is no room for a lens: the shadow brings him back down the street a little
	local function clear(c: any, z: number): Vector3
		if c.pos.Z < z then
			c.pos = V(c.pos.X, ground(c.pos.X, z), z)
		end
		return c.pos
	end

	------------------------------------------------------------------ the army
	-- Bodies are posed in their own studs: feet at 0, front = -Z, about 6.6 tall.
	-- pose = { drop, lean, twist, nod, rh, lh = fists, rf, lf = feet, aim = which way the weapon stands (tip = +Y) }
	local STAND = {
		drop = 0, lean = 0, twist = 0, nod = 0, rh = V(1.45, 3.2, -0.5), lh = V(-1.4, 2.9, -0.25),
		rf = V(0.55, 0.2, 0.15), lf = V(-0.55, 0.2, -0.1), aim = CFrame.identity,
	}
	local function pose(more: any): any
		local q = table.clone(STAND)
		for k, v in more do q[k] = v end
		return q
	end
	local CURLED = pose({ drop = 0.9, lean = rad(-34), nod = rad(-20), rh = V(0.7, 2.7, -1.0), lh = V(-0.7, 2.5, -1.0), aim = A(rad(-8), 0, rad(24)) })
	local RAISED = pose({ lean = rad(6), nod = rad(4), twist = -0.2, rh = V(1.5, 5.9, -0.5), lh = V(-1.65, 3.2, 0.1), rf = V(0.75, 0.2, 0.5), lf = V(-0.7, 0.2, -0.5), aim = A(rad(-14), 0, rad(-10)) })
	local HELD = pose({ lean = rad(-8), rh = V(1.35, 3.5, -1.15), lh = V(0.55, 3.0, -1.3), rf = V(0.8, 0.2, 0.4), lf = V(-0.8, 0.2, -0.3), aim = A(rad(-10), 0, rad(-20)) })
	local THRUST = pose({ drop = 0.5, lean = rad(-30), twist = 0.4, nod = rad(18), rh = V(0.7, 3.4, -2.3), lh = V(-1.5, 3.3, 0.7), rf = V(0.6, 0.2, 1.3), lf = V(-0.6, 0.2, -1.4), aim = A(rad(-94), 0, 0) })
	local CLEFT = pose({ drop = 0.6, lean = rad(-34), twist = 0.35, nod = rad(20), rh = V(0.1, 2.5, -2.1), lh = V(-0.8, 2.6, -1.6), rf = V(0.7, 0.2, 1.3), lf = V(-0.7, 0.2, -1.4), aim = A(rad(-118), 0, 0) })
	local function mix(a: any, b: any, k: number): any
		local q = {}
		for key, v in a do
			q[key] = type(v) == "number" and lerp(v, b[key], k) or v:Lerp(b[key], k)
		end
		return q
	end
	local function charging(kind: string, t: number): any
		local a = t * 17
		local s, u = sin(a), cos(a)
		local q = pose({
			drop = 0.35 - 0.2 * abs(s), lean = rad(-24), twist = 0.16 * s, nod = rad(14),
			rf = V(0.5, 0.2 + math.max(0, u) * 1.1, -s * 1.5), lf = V(-0.5, 0.2 + math.max(0, -u) * 1.1, s * 1.5),
			rh = V(1.3, 3.3, -1.0), lh = V(-1.35, 3.2 + 0.3 * s, 0.7 * s - 0.4), aim = A(rad(-82), 0, 0),
		})
		if kind == "sword" then
			q.rh, q.aim = V(1.6, 4.9, 0.2), A(rad(38), 0, rad(-18))
		elseif kind == "great" then
			q.rh, q.lh, q.aim = V(1.3, 4.6, 0.1), V(0.7, 4.0, -0.5), A(rad(52), 0, rad(-14))
		end
		return q
	end

	local function soldier(c: any, kind: string): any
		local boss = kind == "great"
		local skin, plate, trim = boss and KNIGHT or OBSIDIAN, boss and hex("3E3458") or PLATE, boss and ROYAL or DEEP
		local m = inked(c, boss and "ShadowKnight" or "ShadowSoldier", boss and ROYAL or VIOLET)
		local set: { any } = {}
		local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame, wave: number?): any
			local q = { p = solid(m, shape, color), joint = joint, size = size, at = at, base = MESH[shape] ~= nil, wave = wave }
			table.insert(set, q)
			return q
		end
		-- chest joint sits at the hips
		add("hips", "ball", skin, V(1.25, 1.15, 0.95), CFrame.new(0, 0.3, 0))
		add("hips", "ball", skin, V(1.95, 1.75, 1.25), CFrame.new(0, 1.4, 0))
		add("hips", "ball", plate, V(1.62, 1.2, 0.72), CFrame.new(0, 1.56, -0.36))
		add("hips", "ball", plate, V(1.1, 0.5, 0.6), CFrame.new(0, 0.82, -0.26))
		add("hips", "tube", trim, V(0.2, 1.28, 1.05), CFrame.new(0, 0.22, 0) * A(0, 0, pi / 2))
		add("hips", "box", boss and LILAC or VIOLET, V(0.27, 0.27, 0.12), CFrame.new(0, 1.62, -0.7) * A(0, 0, pi / 4))
		add("hips", "ball", trim, V(0.95, 0.4, 0.85), CFrame.new(0, 2.2, 0)) -- gorget
		for x = -1, 1, 2 do
			add("hips", "box", plate, V(0.58, 0.95, 0.14), CFrame.new(x * 0.4, -0.28, -0.44) * A(rad(14), 0, rad(x * 8)))
			add("hips", "box", trim, V(0.6, 0.12, 0.17), CFrame.new(x * 0.46, -0.72, -0.55) * A(rad(14), 0, rad(x * 8)))
			-- pauldrons: rim, plate, and the horn on top
			add("hips", "ball", trim, V(1.24, 0.3, 1.2), CFrame.new(x * 1.18, 1.98, 0) * A(0, 0, rad(-x * 24)))
			add("hips", "ball", plate, V(1.14, 0.86, 1.1), CFrame.new(x * 1.2, 2.12, 0) * A(0, 0, rad(-x * 24)))
			add("hips", "spike", skin, V(0.36, boss and 1.5 or 1.0, 0.36), CFrame.new(x * 1.45, 2.35, 0) * A(0, 0, rad(-x * 42)))
			add("hips", "flame", SMOKE, V(0.75, 1.3, 0.75), CFrame.new(x * 1.3, 2.3, 0.2), x)
			add("hips", "flame", DEEP, V(0.42, 0.85, 0.42), CFrame.new(x * 1.3, 2.35, 0.2), x + 3)
		end
		-- helmet: skull, brow, cheek plates round a black slit
		add("head", "ball", skin, V(0.98, 1.1, 1.08), CFrame.new(0, 0.5, 0))
		add("head", "ball", EDGE, V(0.72, 0.42, 0.5), CFrame.new(0, 0.42, -0.34))
		add("head", "ball", plate, V(1.04, 0.36, 1.12), CFrame.new(0, 0.72, -0.05) * A(rad(-8), 0, 0))
		add("head", "box", plate, V(0.14, 0.62, 0.16), CFrame.new(0, 0.36, -0.58) * A(rad(6), 0, 0))
		for x = -1, 1, 2 do
			add("head", "ball", plate, V(0.36, 0.62, 0.7), CFrame.new(x * 0.34, 0.1, -0.26) * A(0, rad(x * 18), rad(-x * 10)))
			add("head", "ball", SPECTRAL, V(0.31, 0.13, 0.12), CFrame.new(x * 0.22, 0.47, -0.57) * A(0, 0, rad(x * 16)))
			add("head", "spike", boss and ROYAL or skin, V(0.26, boss and 0.7 or 0.95, 0.26), CFrame.new(x * 0.42, 0.78, 0.05) * A(rad(30), 0, rad(-x * 34)))
		end
		if boss then -- plume: a mane of royal violet swept back off the crest
			add("head", "box", trim, V(0.16, 0.34, 1.0), CFrame.new(0, 1.05, 0.06))
			for i = 0, 6 do
				local w = 0.62 - abs(i - 3) * 0.06
				add("plume" .. i, "spike", i % 2 == 0 and ROYAL or PLUM, V(w, 2.0 + i * 0.12, w * 0.8), CFrame.identity, i)
			end
		else
			add("head", "spike", trim, V(0.24, 1.0, 0.5), CFrame.new(0, 0.95, 0.1) * A(rad(48), 0, 0))
		end
		if boss then -- two layers of cloth, each hung in four lengths
			for layer = 1, 2 do
				for i = 1, 4 do
					local w = (1.7 + i * 0.36) * (layer == 1 and 1 or 0.78)
					add("cape" .. layer .. i, "box", layer == 1 and PLUM or ROYAL, V(w, 1.12, 0.09), CFrame.new(0, -0.5, layer == 1 and 0 or 0.14))
				end
				for i = -2, 2 do
					add("cape" .. layer .. "4", "spike", layer == 1 and PLUM or ROYAL, V(0.62, 0.9, 0.09) * (layer == 1 and 1 or 0.78), CFrame.new(i * 0.6 * (layer == 1 and 1 or 0.78), -1.0, layer == 1 and 0 or 0.14) * A(pi, 0, 0))
				end
			end
		end
		-- the weapon stands on its grip, tip up
		if kind == "spear" then
			add("arm", "tube", plate, V(6.2, 0.16, 0.16), CFrame.new(0, 0.5, 0) * A(0, 0, pi / 2))
			add("arm", "box", trim, V(0.7, 0.14, 0.2), CFrame.new(0, 3.55, 0))
			add("arm", "spike", LILAC, V(0.62, 1.7, 0.16), CFrame.new(0, 3.55, 0))
			add("arm", "spike", DEEP, V(0.34, 1.2, 0.2), CFrame.new(0, 3.55, 0))
		else
			local len, w = boss and 5.4 or 3.0, boss and 0.95 or 0.46
			add("arm", "tube", trim, V(boss and 1.7 or 0.9, 0.18, 0.18), CFrame.new(0, 0, 0) * A(0, 0, pi / 2))
			add("arm", "box", boss and ROYAL or DEEP, V(w * 2.3, 0.24, 0.32), CFrame.new(0, 0.5, 0))
			add("arm", "box", boss and EDGE or DEEP, V(w, len, 0.14), CFrame.new(0, 0.6 + len / 2, 0))
			add("arm", "spike", boss and EDGE or DEEP, V(w * 1.3, 1.3, 0.14), CFrame.new(0, 0.55 + len, 0))
			add("arm", "box", boss and hex("8C86A6") or LILAC, V(w * 0.52, len, 0.2), CFrame.new(0, 0.6 + len / 2, 0))
			add("arm", "spike", boss and hex("8C86A6") or LILAC, V(w * 0.68, 0.95, 0.2), CFrame.new(0, 0.55 + len, 0))
			if boss then add("arm", "box", ROYAL, V(0.12, len * 0.8, 0.24), CFrame.new(0, 0.7 + len * 0.4, 0)) end
		end
		-- shadow still clinging to the ground
		add("root", "flame", SMOKE, V(2.7, 1.5, 2.7), CFrame.identity, 5)
		add("root", "flame", DEEP, V(1.9, 0.95, 1.9), CFrame.identity, 8)
		local limbs = {}
		for x = -1, 1, 2 do
			limbs[x] = {
				upper = solid(m, "ball", skin), fore = solid(m, "ball", plate), cuff = solid(m, "tube", trim), fist = solid(m, "ball", skin),
				thigh = solid(m, "ball", skin), knee = solid(m, "ball", trim), shin = solid(m, "ball", plate), boot = solid(m, "ball", skin),
			}
		end

		local self = { model = m, kind = kind, chest = Vector3.zero, tip = Vector3.zero }
		local list, cfs = {}, {}
		local function put(p: BasePart, cf: CFrame, size: Vector3)
			if (p.Size - size).Magnitude > 0.004 then p.Size = size end
			table.insert(list, p)
			table.insert(cfs, cf)
		end
		-- where an elbow or a knee goes
		local function hinge(a: Vector3, b: Vector3, l: number, pole: Vector3): Vector3
			local d = b - a
			local len = math.max(d.Magnitude, 0.05)
			local u = d / len
			local side = pole - u * pole:Dot(u)
			return a + d / 2 + (side.Magnitude > 0.01 and side.Unit or pole) * math.sqrt(math.max(0, l * l - len * len / 4))
		end
		function self.Away()
			for _, d in m:GetChildren() do
				if d:IsA("BasePart") then d.CFrame = AWAY end
			end
		end
		function self.Set(cf: CFrame, s: number, q: any, t: number, wind: number?)
			if CameraRig.Held() and self.drawn then
				return -- the blow lands: they hang with everybody else
			end
			self.drawn = true
			table.clear(list)
			table.clear(cfs)
			local hips = cf * CFrame.new(0, (2.65 - q.drop) * s, 0) * A(0, q.twist, 0) * A(q.lean, 0, 0)
			local hand = cf * CFrame.new(q.rh * s) * q.aim
			local joints: { [string]: CFrame } = {
				root = cf, hips = hips, arm = hand,
				head = hips * CFrame.new(0, 2.3 * s, -0.05 * s) * A(0, -q.twist * 0.8, 0) * A(q.nod - q.lean * 0.6, 0, 0),
			}
			if boss then
				local blow = wind or 0
				for i = 0, 6 do
					joints["plume" .. i] = joints.head * CFrame.new(V(0, 1.22 - abs(i - 2) * 0.05, -0.4 + i * 0.15) * s) * A(rad(38 + i * 13 + blow * 22) + sin(t * 6 - i * 0.5) * 0.09, 0, sin(t * 5 + i) * 0.08)
				end
				for layer = 1, 2 do
					local at = hips * CFrame.new(V(0, 2.2, 0.55 + layer * 0.05) * s) * A(-q.lean, 0, 0)
					for i = 1, 4 do
						at *= A(-(rad(5) + blow * rad(i == 1 and 40 or 7) + sin(t * 7 - i * 0.9 - layer) * 0.09), 0, 0)
						joints["cape" .. layer .. i] = at
						at *= CFrame.new(0, -1.0 * s, 0)
					end
				end
			end
			for _, e in set do
				local size = e.size
				local at = joints[e.joint] * CFrame.new(e.at.Position * s) * e.at.Rotation
				if e.wave and e.size.X == e.size.Z then -- flames stand up whatever the body does
					size *= V(1, 1 + 0.2 * sin(t * 13 + e.wave * 2), 1)
					at = CFrame.new(at.Position) * A(rad(8) * sin(t * 6 + e.wave), t * 3 + e.wave, 0)
				end
				if e.base then at *= CFrame.new(0, size.Y * 0.46 * s, 0) end
				put(e.p, at, size * s)
			end
			local up = cf.UpVector
			for x, l in limbs do
				local a, b = hips * (V(x * 1.12, 1.85, 0) * s), cf * ((x == 1 and q.rh or q.lh) * s)
				local el = hinge(a, b, 1.2 * s, cf:VectorToWorldSpace(V(x * 0.8, -0.7, 0.5)))
				local one, two = CFrame.lookAt((a + el) / 2, el, up), CFrame.lookAt(el, b, up)
				local reachL = (b - el).Magnitude
				put(l.upper, one, V(0.56 * s, 0.56 * s, (el - a).Magnitude * 1.3))
				put(l.fore, two * CFrame.new(0, 0, -reachL * 0.45), V(0.62 * s, 0.62 * s, reachL * 1.15))
				put(l.cuff, two * CFrame.new(0, 0, -reachL * 0.78) * A(0, pi / 2, 0), V(0.18, 0.62, 0.62) * s)
				put(l.fist, CFrame.new(b) * two.Rotation, V(0.58, 0.58, 0.62) * s)
				local h, f = hips * (V(x * 0.42, 0, 0) * s), cf * ((x == 1 and q.rf or q.lf) * s)
				local kn = hinge(h, f, 1.36 * s, cf:VectorToWorldSpace(V(x * 0.25, 0.1, -1)))
				put(l.thigh, CFrame.lookAt((h + kn) / 2, kn, cf.LookVector), V(0.78 * s, 0.82 * s, (kn - h).Magnitude * 1.25))
				put(l.knee, CFrame.new(kn) * cf.Rotation, V(0.56, 0.6, 0.6) * s)
				put(l.shin, CFrame.lookAt((kn + f) / 2, f, cf.LookVector), V(0.68 * s, 0.72 * s, (f - kn).Magnitude * 1.15))
				put(l.boot, CFrame.new(f) * cf.Rotation * CFrame.new(0, 0.02 * s, -0.2 * s), V(0.6, 0.46, 1.1) * s)
			end
			self.chest, self.tip = hips * (V(0, 1.4, 0) * s), hand * (V(0, boss and 6 or 3.6, 0) * s)
			Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		self.Away()
		return self
	end
	-- out of the pool: curled up, then standing with the weapon thrown high. k = 0..1
	local function rising(s: any, at: Vector3, scale: number, k: number, t: number, last: any)
		local e = out(k, 2.6)
		s.Set(CFrame.new(at - V(0, 8.8 * scale * (1 - e), 0)), scale, mix(CURLED, last, smooth(seg(k, 0.35, 0.9))), t, 0.15)
	end

	------------------------------------------------------------------ how he moves
	-- daggers: 0 = blades ahead, 1 = reversed, laid back along the forearm
	local function daggers(p: any, reversed: number)
		p.swords = 2
		p.bladeR, p.bladeL = A(0, pi * reversed, 0), A(0, -pi * reversed, 0)
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	local LOW_R, LOW_L = CFrame.new(1.2, -0.6, 0.05) * A(0, 0, rad(-42)) * A(0, rad(-62), 0), CFrame.new(-1.2, -0.6, 0.05) * A(0, 0, rad(42)) * A(0, rad(62), 0)
	local WIDE_R, WIDE_L = reach(2.1, 0.62, -0.1, 22, -72), reach(-2.1, 0.62, -0.1, 22, 72) -- well clear of his hair
	-- one unbroken move back to the street, or all the way out to where the raid is played from
	local function settle(c: any, k: number, from: Vector3, to: Vector3, fov: number, roll: number, raid: boolean?)
		local e = smooth(k)
		local eye, look = c.pos + V(6, 18, 21), V(c.pos.X * 0.4, FLOOR + 3, (c.pos.Z + BOSS.Z) / 2)
		if raid then
			eye, look = V(0, FLOOR + 61, 50), V(0, FLOOR, 4)
		end
		cam(from:Lerp(eye, e), to:Lerp(look, e), lerp(fov, raid and 60 or 66, e), roll * (1 - e))
	end

	------------------------------------------------------------------ Q
	function scenes.ShadowStep(c)
		local p, S, pos, color = begin(c)
		pos = clear(c, -4)
		local puddle, drop, thin = pool(c, 5), echoes(c, 3)
		local side = pos.X > 8 and -1 or 1 -- the lens takes the open side of the street
		local far = pos + V(0, 0, -clamp(pos.Z - (BOSS.Z + 13), 4, 17))
		far = V(far.X, math.max(pos.Y, ground(far.X, far.Z)), far.Z) -- on top of whatever stands there
		local hit = c.data.HitAt
		run(c, 0.3, function(k, _, t) -- coiled low, edges reversed; the shadow closes round his feet
			local e = out(k * 1.5)
			local lean = rad(-26 * e)
			face(p, "Open", "Smirk"); daggers(p, 1)
			p.cf = body(pos + V(0, 0, 0.9 * e), side * 0.25 * e, S, -0.42 * S * e, lean)
			p.squash = V(1 + 0.08 * e, 1 - 0.11 * e, 1 + 0.08 * e)
			plant(p, 0.6, 0.45 * e, 0.42 * e, lean)
			p.rh, p.lh = reach(1.35, -0.62, 0.35, -12, -20), reach(-1.35, -0.62, -0.3, -12, 20)
			puddle(pos, lerp(1, 4.2, e), t)
			if c.once("ring") then
				hoop(pos + V(0, 0.35, 0), 10, 2.2, color, 0.36); hoop(pos + V(0, 0.55, 0), 6.5, 1.6, VIOLET, 0.3)
				FX.Sound("void", 1.3, 0.9, 0.35); FX.Sound("draw", 1.4, 0.8)
			end
			if k > 0.55 and c.once("glint") then spark(c.rig:HandWorld() * V(0, 0.2, S * 1.4), 1.8, LILAC) end
			cam(pos + V(side * (6.8 - k), 2.5, -7.4 + k * 0.8), pos + V(0, 2.4, 0), 52 - 6 * e, -side * 5 * e)
		end)
		FX.SpeedLines(0.5, LILAC); FX.Sound("lunge", 1.1, 1.3); FX.Shake(0.7)
		puff(pos + V(0, 0.5, 0.6), 8, 6, 1.3); hoop(pos + V(0, 0.3, 0), 1.5, 11, VIOLET, 0.4)
		local from, turn = pos + V(0, 0, 0.9), 0
		run(c, 0.9, function(k, dt, t) -- three hard cuts across the lane, a shadow left standing at each
			local e = out(k, 1.7)
			local weave = sin(e * pi * 2) * 3.4 * side
			local lean = rad(-46 + 10 * k)
			turn = -cos(e * pi * 2) * 0.35 * side
			face(p, "Open", "Smirk"); daggers(p, 1)
			p.cf = body(from:Lerp(far, e) + V(weave, 0, 0), turn, S, 0.1, lean) * A(0, 0, rad(-9 * side) * cos(e * pi * 2))
			p.squash = V(0.93, 0.95, 1.12)
			local a = t * 34
			p.rf, p.lf = foot(0.4, -1.3 + 0.25 * math.max(0, cos(a)), 0.4 - sin(a) * 0.85, -34), foot(-0.4, -1.3 + 0.25 * math.max(0, -cos(a)), 0.4 + sin(a) * 0.85, -34)
			p.rh, p.lh = reach(1.3, 0.05, 0.85, 20, 12), reach(-1.3, 0.05, 0.85, 20, -12)
			for i = 1, 3 do
				if e > i * 0.3 - 0.22 and c.once("echo" .. i) then
					drop(i, p); puff(p.cf.Position - V(0, 2.2, -1), 4, 3, 0.95, 1.4)
					FX.Sound("wind", 1.5 + i * 0.1, 0.5, 0.2)
				end
			end
			thin(0.62)
			puddle(pos, 4.2 * (1 - k), t)
			if every(t, dt, 26) then
				local q = cel(FX.Box(p.cf * CFrame.new(rng:NextNumber(-2, 2), rng:NextNumber(-2, 1.5), 2) * p.cf.Rotation:Inverse(), V(0.12, 0.12, rng:NextNumber(3, 6)), rng:NextNumber() < 0.5 and LILAC or VIOLET, 0))
				FX.Fade(q, 0.24, { Size = V(0.02, 0.02, q.Size.Z * 1.6), CFrame = q.CFrame * CFrame.new(0, 0, 4), Transparency = 0.2 }, "Quad")
			end
			cam(pos + V(side * lerp(6.4, 16, out(k * 1.5)), lerp(2.6, 4.4, k), lerp(-6.6, far.Z - pos.Z + 7, smooth(k))), from:Lerp(far, lerp(e * 0.7, 0.8, k)) + V(0, 2.4, 0), 50 + 12 * out(k * 2), side * lerp(-5, 6, k))
		end)
		-- he is at the target before his shadows are: both edges over the shoulders, then the X
		puff(far + V(0, 0.5, 1), 6, 5, 1.2); hoop(far + V(0, 0.3, 0), 1, 7, color, 0.35); FX.Sound("void", 1.6, 0.8, 0.25)
		local eye = far + V(side * 11, 5.6, 8.5)
		run(c, hit, function(k, _, t)
			local up, cut = out(seg(k, 0, 0.4)), inn(seg(k, 0.6, 1), 2)
			local lean = rad(12 * up - 36 * cut)
			face(p, "Open", k > 0.55 and "Open" or "Smirk"); daggers(p, 0)
			p.cf = body(far + V(0, 0, 0.6 * up - 1.4 * cut), 0, S, (0.9 * up * (1 - cut)) - 0.2 * cut, lean)
			p.squash = Vector3.one
			plant(p, 0.55, 0.45 * cut, 0.1 * cut, lean)
			p.rh = reach(1.05, 1.15, 0.35, 95, -20):Lerp(reach(-0.55, -0.55, -1.35, -35, 50), cut)
			p.lh = reach(-1.05, 1.15, 0.35, 95, 20):Lerp(reach(0.55, -0.4, -1.45, -35, -50), cut)
			thin(0.62); puddle(far, 3.4 * out(k * 2), t)
			if cut > 0 and c.once("swing") then FX.Sound("slash", 1.3, 1); FX.Sound("swing", 1.2, 0.8) end
			cam(eye - V(side * k, 0, k), far + V(0, 3.4, -2.4), 56 - 4 * k, side * lerp(6, -3, k))
		end)
		local mark = far + V(0, 5.6, -3.6)
		CameraRig.Hit(1.3); FX.ImpactFrame(color)
		cross(mark, 7.5, 0.55)
		spark(mark + V(0, 0, 0.6), 5.5, SILVER); hoop(far + V(0, 0.35, -2), 1.5, 12, VIOLET, 0.42)
		FX.Burst(mark, "spark", 14, SILVER, VIOLET, 30, 1, 0.35)
		FX.Sound("slash", 0.8, 1.3); FX.Shake(1.5)
		watch(c, function(k, t) -- the shadow folds and he is back on his mark, blades down
			local e = smooth(seg(k, 0.2, 0.8))
			face(p, "Open", "Smirk"); daggers(p, 0)
			p.cf = body(far:Lerp(pos, e), 0, S, sin(e * pi) * 0.7, rad(-24 * (1 - e)))
			p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
			p.rh, p.lh = reach(-0.55, -0.55, -1.35, -35, 50):Lerp(LOW_R, out(k * 1.8)), reach(0.55, -0.4, -1.45, -35, -50):Lerp(LOW_L, out(k * 1.8))
			thin(0.62); puddle(far, 3.4 * (1 - out(k * 1.4)), t)
			settle(c, seg(k, 0.14, 1), eye - V(side, 0, 1), far + V(0, 3.4, -2.4), 52, -3 * side)
		end)
		puddle(pos, 0, 0)
	end

	------------------------------------------------------------------ E
	function scenes.RiseShadows(c)
		local p, S, pos, color = begin(c)
		pos = clear(c, 0)
		local puddle, haze = pool(c, 7), smoke(c)
		local lamp, light = lantern(c)
		lamp.CFrame = CFrame.new(pos + V(3, 12, -9))
		local hit = c.data.HitAt
		local squad = {}
		for i, o in { { -7.4, -2.6, "spear" }, { 7.4, -2.6, "sword" }, { 2.9, 5.6, "spear" } } do
			local x = pos.X + (o[1] :: number)
			if abs(x) > HALF - 1.5 then x = pos.X - (o[1] :: number) * 1.9 end -- too close to the houses: the other side of him
			local z = pos.Z + (o[2] :: number)
			squad[i] = { s = soldier(c, o[3] :: string), at = V(x, ground(x, z), z), pool = pool(c, 5), from = 0.95 + i * 0.08 }
		end
		local mid = V((squad[1].at.X + squad[2].at.X + squad[3].at.X) / 3 - pos.X, 0, 0) -- where the three of them stand, seen from him
		local UP, DOWN = reach(0.85, 1.05, -0.95, 55, 0, 12), reach(0.8, -0.62, -1.3, -28, 0, 0)
		run(c, 0.5, function(k, _, t) -- a calm hand, eyes on the street
			local e = smooth(k * 1.15)
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0.12, S, 0, rad(-13 * e))
			plant(p, 0.42, 0, 0, rad(-13 * e))
			p.rh, p.lh = reach(1.28, -0.3, -0.25):Lerp(UP, e), reach(-1.12, -0.6, 0.05)
			puddle(pos, 5.4 * out(k), t); haze(pos, 5, 34)
			if c.once("pool") then FX.Sound("void", 0.9, 1.1, 0.9); hoop(pos + V(0, 0.35, 0), 1, 8, color, 0.5) end
			cam(pos + V(4.6 - k, 2.8, -11.2 + 0.6 * k), pos + V(0, 3.9, 0), 54, -3)
		end)
		run(c, hit, function(k, _, t) -- holds it... and brings it down
			local hold, down = sin(seg(k, 0, 0.42) * pi / 2), inn(seg(k, 0.4, 0.56), 2)
			local lean = rad(-13 + 9 * hold * (1 - down) - 12 * down)
			face(p, "Open", down > 0.5 and "Open" or "Smirk")
			p.cf = body(pos, 0.12 * (1 - down), S, 0.12 * hold * (1 - down) - 0.12 * S * down, lean)
			plant(p, 0.42 + 0.12 * down, 0, 0.12 * down, lean)
			p.rh, p.lh = (UP + V(0, 0.25 * hold, 0)):Lerp(DOWN, down), reach(-1.12, -0.6, 0.05):Lerp(reach(-1.3, -0.45, 0.35), down)
			puddle(pos, 5.4 + 0.8 * down, t); haze(pos, 5, 34 * (1 - down)); light.Brightness = 1.9 * k
			if down > 0 and c.once("lower") then FX.Sound("swing", 0.9, 1.1) end
			if down >= 1 and c.once("command") then
				hoop(pos + V(0, 0.4, 0), 2, 16, VIOLET, 0.5); FX.Sound("sub", 0.9, 1); FX.Shake(0.7); puff(pos + V(0, 0.3, 2), 3, 7, 0.5, 0.4)
			end
			for i, q in squad do
				q.pool(q.at, 3 * out(seg(t, 0.55 + i * 0.06, 0.95 + i * 0.06)), t)
				local e = seg(t, q.from, q.from + 0.36)
				if e > 0 then
					rising(q.s, q.at, 1.08, e, t, RAISED)
					if c.once("up" .. i) then
						hoop(q.at + V(0, 0.35, 0), 1, 7.5, i == 2 and LILAC or VIOLET, 0.42); puff(q.at + V(0, 0.2, 0), 2, 6, 0.55, 0.4)
						FX.Sound("land", 0.8 + i * 0.12, 0.9); FX.Shake(0.4)
					end
				end
			end
			local e = smooth(seg(k, 0.1, 0.75))
			cam(pos + mid * 0.6 * e + V(lerp(3.6, 5.6, e), lerp(2.8, 3.6, e), lerp(-10.6, -17.5, e)), pos + mid * 0.6 * e + V(0, lerp(3.9, 4.3, e), 0.5 * e), lerp(54, 58, e), lerp(-3, 4, e))
		end)
		for _, q in squad do hoop(q.at + V(0, 0.4, 0), 2, 10, VIOLET, 0.45) end
		FX.Sound("boom", 0.8, 1); FX.Shake(1.3)
		haze(pos, 5, 0)
		-- seen from ahead of them, then round behind for the raid
		local side = pos.X > 8 and -1 or 1
		local eye = pos + mid + V(side * 14, 6, -14)
		eye = V(eye.X, math.max(eye.Y, ground(eye.X, eye.Z) + 3), eye.Z)
		watch(c, function(k, t) -- and they are off, straight up the lane
			face(p, "Open", "Smirk")
			local lean = rad(-16 * (1 - smooth(k)))
			p.cf = body(pos, 0, S, 0, lean); plant(p, 0.42, 0, 0, lean)
			p.rh, p.lh = DOWN:Lerp(reach(0.55, 0.25, -1.6), out(k * 2.4)), reach(-1.2, -0.5, 0.2)
			puddle(pos, 6.2 * (1 - smooth(k)), t)
			for i, q in squad do
				local e, gone = inn(seg(k, 0.04 * i, 1), 1.5), smooth(seg(k, 0.66, 0.98))
				local at = q.at + V(0, 0, -17 * e)
				if gone < 1 then
					q.s.Set(CFrame.new(at + V(0, sin(e * pi) * 1.5 - gone * 9, 0)), 1.08, mix(RAISED, charging(q.s.kind, t + i * 0.13), out(k * 4)), t)
				elseif c.once("gone" .. i) then
					q.s.Away()
				end
				q.pool(q.at, 3 * (1 - out(k * 1.6)), t)
				if k > 0.7 and c.once("sink" .. i) then puff(V(at.X, FLOOR + 0.3, at.Z), 3, 5, 0.7, 0.6) end
			end
			settle(c, seg(k, 0.3, 1), eye, pos + mid + V(0, 3.4, -3 - 5 * k), 58, 3 * side)
		end)
	end

	------------------------------------------------------------------ R
	function scenes.ShadowArmyMarch(c)
		local small = c.S
		local p, S, pos = begin(c, 2.1)
		local eyes, aura, puddle, flood, haze = flare(c), pillar(c), pool(c, 7), pool(c, 11, SMOKE), smoke(c)
		local lamp, light = lantern(c)
		-- the army needs street in front of it and behind it: shadow carries him there if the ball is in a corner
		local sx, sz = clamp(pos.X, -9, 9), clamp(pos.Z, 2, 24)
		local stage = V(sx, ground(sx, sz), sz)
		local street0 = V(sx, FLOOR, sz)
		local ranks = {
			{ 5.2, 2.4, "great", 1.42 },
			{ -5, 2.8, "spear" }, { 10.6, 4.2, "sword" }, { -9.8, 4, "sword" }, { 15, 7.4, "spear" },
			{ -14.2, 7, "spear" }, { 0.8, 8.4, "spear" }, { -7.4, 9.4, "spear" }, { 8.4, 10, "sword" },
		}
		local army: { any } = {}
		local function enlist() -- one body per frame, while everybody looks at his face
			local r = ranks[#army + 1]
			if r then
				local i = #army + 1
				local x, z = clamp(sx + (r[1] :: number), -HALF + 1.5, HALF - 1.5), sz + (r[2] :: number)
				local wave = i == 1 and 2 or i <= 5 and 1 or 3
				army[i] = {
					s = soldier(c, r[3] :: string), size = r[4] or 1.05, home = V(x, ground(x, z), z), y = ground(x, z),
					from = 2.3 + (wave - 1) * 0.2 + (i % 4) * 0.04,
					goal = V(i == 1 and 0 or (r[1] :: number) * 0.75, FLOOR, BOSS.Z + (i == 1 and 8 or 7.5 + (r[2] :: number) * 0.35)),
				}
			end
		end
		FX.Mood(hex("7A5CC0"), -0.16, 0.35, -0.3)

		-- 1. his back. Then one eye over the shoulder
		run(c, 1.0, function(k, _, t)
			enlist()
			local e = smooth(seg(k, 0.3, 0.68))
			local yaw = -1.62 * e
			local still = A(0, -yaw * 0.62, 0) -- the coat turns less than the head, the boots not at all
			face(p, k < 0.24 and "Shut" or "Open", "Smirk"); daggers(p, 0)
			p.cf = body(pos, yaw, S, 0, rad(-3))
			p.rf, p.lf = A(0, -yaw * 0.8, 0) * foot(0.42, -1.45, 0), A(0, -yaw * 0.8, 0) * foot(-0.42, -1.45, 0)
			p.rh, p.lh = still * LOW_R, still * LOW_L
			eyes(seg(k, 0.66, 0.76))
			puddle(pos, 3.4 * out(k), t)
			if c.once("hush") then FX.Sound("void", 0.7, 0.9, 1) end
			if k > 0.68 and c.once("flare") then
				local s = c.rig.drawn or p
				spark(s.cf * (V(0.36, 0.12, -1.22) * S), 2.6, VIOLET); FX.Sound("draw", 0.7, 1.3); FX.Shake(0.4)
				hoop(pos + V(0, 0.35, 0), 1, 9, DEEP, 0.5)
			end
			cam(pos + V(2.4 + 4.2 * e, 5.2 - 1.2 * e, 14.5 - 3.3 * e), pos + V(0, 3.1 + 0.2 * e, 0), 42 - 2 * e, 2 - 4 * k)
		end)

		-- 2. arms wide, and the street loses its light
		FX.Sound("boom", 0.6, 1.6); FX.Sound("void", 0.6, 1.4, 1.2); FX.Shake(1.6)
		hoop(stage + V(0, 0.35, 0), 2, 22, VIOLET, 0.65); hoop(stage + V(0, 0.55, 0), 1, 13, LILAC, 0.45); puff(stage + V(0, 0.4, -4), 5, 16, 0.9, 1)
		if (stage - pos).Magnitude > 1 then puddle(pos, 0, 0) end
		run(c, 2.2, function(k, dt, t)
			enlist()
			local e = out(k * 1.5, 2.4)
			face(p, "Open", "Open"); daggers(p, 0)
			p.cf = body(stage, 0, S, 1.5 * out(k), rad(11 * e))
			p.rf, p.lf = foot(0.4, -1.5, 0.1, -18), foot(-0.4, -1.5, 0.25, -24)
			p.rh, p.lh = LOW_R:Lerp(WIDE_R, e), LOW_L:Lerp(WIDE_L, e)
			eyes(0)
			aura(stage + V(0, 0, -9.5), 7.5 * e, 18 * out(k * 1.6, 2) + 0.1, t); puddle(stage, 3.4 + 5 * e, t); haze(stage + V(0, 0, -5), 7 * e + 1, 30)
			lamp.CFrame, light.Brightness = CFrame.new(stage + V(1, 9, 8)), 2.6 * e
			if every(t, dt, 9) then -- wisps torn off and carried up
				local a = rng:NextNumber(0, 6.28)
				local at = stage + V(cos(a) * 6, 1, sin(a) * 4 - 9)
				local w = cel(FX.Mesh("FX_Flame", CFrame.new(at) * A(0, a, 0), V(0.6, 1.8, 0.6), rng:NextNumber() < 0.5 and DEEP or SMOKE, 0.1))
				FX.Fade(w, 0.7, { CFrame = CFrame.new(at + V(cos(a + 1) * 3, rng:NextNumber(13, 22), sin(a + 1) * 3)) * A(0, a + 3, 0), Size = w.Size * V(0.2, 1.7, 0.2), Transparency = 0.3 }, "Quad")
				FX.Shake(0.45)
			end
			local far = out(k, 2)
			cam(stage + V(2 + 1.5 * far, 6.5 + 3 * far, 12.5 + 3 * far), stage + V(0, 4.6 + 1.4 * far, -3 * far), 52 + 6 * far, 4 - 6 * k)
		end)

		local high = 2.8 -- over whatever stands between the lens and him
		for i = 0, 17 do high = math.max(high, ground(sx - 2 + (i % 3) * 4, sz - 17 + i // 3 * 2.4) - stage.Y + 3) end
		-- 3. the whole lower street goes under, and they come up out of it
		FX.Sound("sub", 0.7, 1.4); FX.Sound("wind", 0.7, 1, 0.9)
		run(c, 3.2, function(k, _, t)
			enlist()
			local e = out(k * 1.7, 2)
			face(p, "Open", "Smirk"); daggers(p, 0)
			p.cf = body(stage, 0, S, 1.5 * (1 - smooth(k * 2)), 0)
			p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
			p.rh, p.lh = WIDE_R:Lerp(LOW_R, smooth(k * 1.4)), WIDE_L:Lerp(LOW_L, smooth(k * 1.4))
			eyes(0)
			aura(stage + V(-1, 0, 7), 6 * (1 - e) , 30 - 22 * e, t); puddle(stage, 0, 0)
			flood(street0 + V(0, 0, 5), 8 + 17 * e, t); haze(street0 + V(0, 0, 5), 20, 90)
			lamp.CFrame, light.Brightness = CFrame.new(stage + V(4, 13, -9)), 2.2
			for i, q in army do
				local u = seg(t, q.from, q.from + 0.42)
				if u > 0 then
					rising(q.s, q.home, q.size, u, t + i, i == 1 and HELD or RAISED)
					if c.once("rise" .. i) then
						hoop(q.home + V(0, 0.45, 0), 1, i == 1 and 12 or 7, i == 1 and ROYAL or VIOLET, 0.45); puff(q.home + V(0, 0.4, 0), i == 1 and 9 or 5, 4.5, i == 1 and 1.7 or 1.1, 3)
						FX.Sound("land", i == 1 and 0.55 or 0.75 + i * 0.05, i == 1 and 1.4 or 0.7); FX.Shake(i == 1 and 1.2 or 0.5)
					end
				end
			end
			local d = smooth(k)
			cam(stage + V(lerp(9, 2.6, d), lerp(13, high, d), lerp(-20, -17, d)), stage + V(lerp(0, 1.4, d), lerp(2, 5, d), lerp(4, 3, d)), lerp(66, 62, d), lerp(-7, 3, d))
		end)

		-- 4. one blade, one word
		local order, hit = 3.36, c.data.HitAt
		local arrive = hit + 0.42
		local function advance(t: number, dt: number)
			for i, q in army do
				local lag = i == 1 and 0 or 0.03 + (i % 4) * 0.025
				local f = inn(seg(t, order + lag, arrive + lag), 1.45)
				local at = q.home:Lerp(q.goal, f)
				q.y += (ground(at.X, at.Z) - q.y) * math.min(1, dt * 14)
				-- the knight clears his king and lands in front of everybody
				local hop = i == 1 and 6.5 * sin(seg(f, 0, 0.42) * pi) or 0
				local ready = i == 1 and HELD or RAISED
				local q2 = mix(ready, charging(q.s.kind, t + i * 0.21), smooth(seg(t, order - 0.04 + lag, order + 0.12 + lag)))
				local blow = seg(t, arrive + lag - 0.12, arrive + lag + 0.04)
				if blow > 0 then q2 = mix(q2, q.s.kind == "spear" and THRUST or CLEFT, inn(blow, 2)) end
				q.at = V(at.X, q.y + hop, at.Z)
				q.s.Set(CFrame.new(q.at) * A(0, -math.atan2(q.goal.X - q.home.X, q.home.Z - q.goal.Z) * f, 0), q.size, q2, t + i, 0.2 + 0.8 * seg(t, order, order + 0.2))
				if t > order + 0.06 and t < arrive and every(t + i * 0.017, dt, 15) then -- shadow torn off behind each of them
					local tail = cel(FX.Mesh("FX_Flame", CFrame.new(q.at + V(0, 2.6, 2)) * A(rad(90), 0, 0), V(0.75, 1.5, 0.75) * q.size, (i + math.floor(t * 15)) % 2 == 0 and DEEP or SMOKE, 0.15))
					FX.Fade(tail, 0.34, { CFrame = tail.CFrame * CFrame.new(0, 3.5, 0), Size = tail.Size * V(0.15, 2, 0.15), Transparency = 0.4 }, "Quad")
				end
			end
		end
		run(c, hit, function(k, dt, t)
			local snap = out(seg(t, 3.2, 3.32), 4)
			local lean = rad(8 * (1 - snap) - 18 * snap)
			face(p, "Open", "Open"); daggers(p, 0)
			p.cf = body(stage, 0.3 * snap, S, -0.1 * S * snap, lean)
			plant(p, 0.52, 0.35 * snap, 0.1 * snap, lean)
			p.rh, p.lh = LOW_R:Lerp(reach(0.5, 0.42, -1.72, 14, -17), snap), LOW_L:Lerp(reach(-1.3, -0.4, 0.55, -20, 20), snap)
			eyes(0)
			aura(stage, 0, 0, t); flood(street0 + V(0, 0, 5), 25, t); haze(street0 + V(0, 0, 5), 20, 60)
			lamp.CFrame = CFrame.new(stage + V(0, 12, -9 - 12 * k))
			if snap >= 0.97 and c.once("order") then
				spark(c.rig:HandWorld() * V(0.3, -0.2, -S * 1.7), 2.2, LILAC); CameraRig.Hit(1.4); FX.ImpactFrame(VIOLET); FX.Sound("draw", 0.8, 1.3); FX.Shake(0.8)
			end
			if t > order and c.once("charge") then
				FX.SpeedLines(arrive - t, LILAC); FX.Sound("boom", 0.55, 1.5); FX.Sound("lunge", 0.7, 1.4); FX.Shake(2.2)
				hoop(stage + V(0, 0.4, 2), 3, 26, VIOLET, 0.55); puff(stage + V(0, 0.6, 5), 12, 16, 1.6, 2)
			end
			if t > order and every(t, dt, 11) then FX.Shake(1.3) end
			advance(t, dt)
			local e = smooth(seg(t, order - 0.02, hit))
			cam(stage + V(lerp(2.6, 18, e), lerp(high, 9, e), lerp(-16.5, -12, e)), stage + V(lerp(1, 0, e), lerp(5, 3, e), lerp(3, -9, e)), lerp(58, 66, e), lerp(3, -5, e))
		end)

		-- 5. they break over the boss like a wave
		local eye0, look0 = stage + V(18, 9, -12), stage + V(0, 3, -9)
		eye0 = V(math.min(eye0.X, 20), eye0.Y, math.max(eye0.Z, -14))
		local crowd = BOSS + V(0, -1, 5)
		p.squash = Vector3.one
		watch(c, function(k, t)
			local dt = 1 / 60
			p.scale = lerp(S, small, smooth(k))
			face(p, "Open", "Smirk"); daggers(p, 0)
			p.cf = body(pos, 0, p.scale) -- home again; the lens is on the boss
			p.rf, p.lf = foot(0.42, -1.45, 0), foot(-0.42, -1.45, 0)
			p.rh, p.lh = reach(0.5, 0.42, -1.72, 14, -17):Lerp(LOW_R, smooth(k * 2)), LOW_L
			eyes(0); aura(stage, 0, 0, t); haze(stage, 5, 0)
			local gone = smooth(seg(t, arrive + 0.22, arrive + 0.56))
			flood(street0 + V(0, 0, 5), 25 * (1 - smooth(seg(k, 0.05, 0.75))), t)
			lamp.CFrame, light.Brightness = CFrame.new(crowd + V(0, 6, 8)), 1.5 * (1 - gone)
			if gone <= 0 then
				advance(t, dt)
			else -- the shadow takes them back
				for i, q in army do
					if gone < 1 then
						q.s.Set(CFrame.new(q.at - V(0, 10 * q.size * gone, 0)), q.size, q.s.kind == "spear" and THRUST or CLEFT, t + i, 0.4)
					elseif c.once("away" .. i) then
						q.s.Away()
					end
				end
				if c.once("fold") then
					for i, q in army do if i % 2 == 1 then puff(V(q.at.X, FLOOR + 0.6, q.at.Z), 5, 5, 1.5, 2.5) end end
				end
			end
			for i = 1, 6 do -- cut after cut, purple against cyan
				if t > arrive - 0.06 + i * 0.055 and c.once("cut" .. i) then
					local tilt = ({ 40, -48, 8, 66, -20, -70 })[i]
					local at = crowd + V((i % 3 - 1) * 4.5, (i % 2) * 4 - 1, 0)
					swipe(CFrame.new(at + V(0, 0, 4)) * A(rad(20), 0, rad(tilt)), 7 + i * 0.6, 0.38, i % 2 == 0 and SPECTRAL or VIOLET, i % 2 == 0 and -1 or 1)
					spark(at + V(0, 0, 3), 4.5, i % 2 == 0 and SPECTRAL or LILAC)
					FX.Sound("slash", 0.9 + i * 0.08, 0.9); FX.Shake(1.4)
				end
			end
			if t > arrive and c.once("slam") then
				CameraRig.Hit(1.5); FX.ImpactFrame(VIOLET); FX.Sound("boom", 0.45, 1.9); FX.Shake(3)
				local base = V(BOSS.X, FLOOR + 0.4, BOSS.Z + 7)
				hoop(base, 3, 30, VIOLET, 0.7); hoop(base + V(0, 0.2, 0), 2, 19, SPECTRAL, 0.5)
				puff(base, 14, 18, 2.6, 4); FX.Burst(crowd, "spark", 30, SPECTRAL, VIOLET, 50, 1.8, 0.6); FX.Rubble(base, 9, 13, PLATE)
				FX.Mood(VIOLET, -0.04, 0.4, 0)
			end
			local go = smooth(seg(t, hit, arrive))
			local eye, look = eye0:Lerp(V(13, FLOOR + 9, BOSS.Z + 27), go), look0:Lerp(crowd, go)
			settle(c, seg(t, arrive + 0.17, c.data.Duration - 0.04), eye, look, 66 - 4 * go, -5 * (1 - go), true)
		end)
	end

	return scenes
end
