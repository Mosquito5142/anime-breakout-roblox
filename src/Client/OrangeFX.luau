--!strict
-- The Orange Gi Martial Artist's fists and cannon: the pieces his scenes and the street both draw with.
-- Fists = the five crimson bolts of Q in play. Cannon = the point-blank beam of E where no scene is shown (a team).
-- Flat cel paint throughout, one ink outline per group: nothing in this file glows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local OrangeFX = { FIST = 2.9 } -- how large a fist is on the street

local V, A = Vector3.new, CFrame.Angles
local hex = Color3.fromHex
local sin, cos, pi = math.sin, math.cos, math.pi
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local AWAY = CFrame.new(0, -120, 0)
local MATTE = Enum.Material.SmoothPlastic
local WHITE = Color3.new(1, 1, 1)
local SURGE, CORAL, DEEP, EMBER, RED_INK = hex("E0312B"), hex("FF6B57"), hex("8E1418"), hex("FFC9A6"), hex("2A0608")
local FROST, CYAN, AZURE, SEA_INK = hex("DDF8FF"), hex("7FDDF7"), hex("3AA9E6"), hex("0E2038")
local rng = FX.Rng

-- parts in one group melt into one flat shape; fill = how little of the shading is left to see
local function group(name: string, color: Color3, fill: number, ink: Color3?): Model
	local m, hl = Instance.new("Model"), Instance.new("Highlight")
	m.Name = name
	hl.FillColor, hl.FillTransparency = color, fill
	hl.OutlineColor, hl.OutlineTransparency = ink or WHITE, ink and 0 or 1
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	m.Parent = FX.Folder
	return m
end
local function solid(m: Instance, shape: string, color: Color3): BasePart
	local q: any
	if shape == "spike" then
		q = Kit:WaitForChild("IceSpike"):Clone()
	else
		q = Instance.new("Part")
		if shape == "tube" then
			q.Shape = Enum.PartType.Cylinder
		else
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
	end
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = MATTE, 0, color, AWAY, m
	return q
end
local function lens(): Vector3
	return (workspace.CurrentCamera :: Camera).CFrame.Position
end
local function hoop(cf: CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, mesh: string?)
	if ink then
		FX.Ring(cf, r0 * 1.07, r1 * 1.07, ink, t * 1.1, mesh).Material = MATTE
	end
	FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh).Material = MATTE
end
local function star(at: Vector3, size: number, color: Color3)
	local p = FX.Mesh("FX_Star", CFrame.lookAt(at, lens()) * A(pi / 2, 0, 0), V(0.1, 1, 0.1) * size, color, 0)
	p.Material = MATTE
	FX.Fade(p, 0.26, { Size = p.Size * V(10, 1, 10), CFrame = p.CFrame * A(0, 1.1, 0), Transparency = 0 }, "Quint")
end

-- `count` crimson fists, each with a coat of fire streaming off it. pose(i, cf, size, t): cf looks where it flies
function OrangeFX.MakeFists(count: number): ((number, CFrame?, number?, number?) -> (), () -> ())
	local shell, hot = group("CrimsonFists", SURGE, 0.35, RED_INK), group("CrimsonFistHeat", CORAL, 0.25)
	local coat = group("CrimsonFistCoat", DEEP, 0.3, RED_INK)
	local list = {}
	for i = 1, count do
		local e: any = { bits = {}, tail = {} }
		local function add(m: Model, color: Color3, size: Vector3, at: Vector3)
			table.insert(e.bits, { p = solid(m, "ball", color), size = size, at = at })
		end
		add(shell, SURGE, V(1.05, 0.95, 1.05), V(0, 0, 0))
		for f = -1, 2 do -- four fingers folded down the front, a hot edge along each
			local x = (f - 0.5) * 0.26
			add(shell, SURGE, V(0.27, 0.86, 0.44), V(x, 0.02 - math.abs(f - 0.5) * 0.04, -0.42))
			add(hot, CORAL, V(0.11, 0.5, 0.1), V(x, 0.1, -0.62))
		end
		add(shell, SURGE, V(0.8, 0.27, 0.32), V(-0.06, -0.3, -0.56)) -- the thumb across them
		for j = 1, 5 do
			e.tail[j] = { p = solid(j <= 2 and hot or coat, "spike", j <= 2 and EMBER or DEEP), a = j * 2.4, long = j <= 2 and 1.7 or 2.7, wide = j <= 2 and 0.34 or 0.62 }
		end
		list[i] = e
	end
	local function pose(i: number, cf: CFrame?, size: number?, t: number?)
		local e = list[i]
		if not cf or not size or not t or size < 0.05 then
			for _, b in e.bits do b.p.CFrame = AWAY end
			for _, b in e.tail do b.p.CFrame = AWAY end
			return
		end
		for _, b in e.bits do
			b.p.Size, b.p.CFrame = b.size * size, cf * CFrame.new(b.at * size)
		end
		for j, b in e.tail do
			local long = b.long * size * (1 + 0.16 * sin(t * 31 + j * 2 + i))
			local r = (j <= 2 and 0.12 or 0.3) * size
			b.p.Size = V(b.wide, 1, b.wide) * size * V(1, 0, 1) + V(0, long, 0)
			b.p.CFrame = cf * CFrame.new(cos(b.a) * r, sin(b.a) * r, 0.3 * size) * A(pi / 2, 0, 0) * A(0.12 * sin(t * 19 + j), 0, 0.12 * cos(t * 23 + j)) * CFrame.new(0, long * 0.46, 0)
		end
	end
	return pose, function()
		shell:Destroy()
		hot:Destroy()
		coat:Destroy()
	end
end
-- where fist i of five waits over the ball, and which way it looks: the scene leaves them there, play takes them from there
function OrangeFX.FistRest(at: Vector3, i: number): CFrame
	local s = i - 3
	local p = V(at.X + s * 4.3, FLOOR + 5.6 - math.abs(s) * 0.7, at.Z - 5.6 + math.abs(s) * 1.6)
	return CFrame.lookAt(p, p + V(s * 0.16, 0, -1))
end

function OrangeFX.Impact(at: Vector3, r: number)
	hoop(CFrame.new(at), 0.6, r, SURGE, 0.3, RED_INK)
	hoop(CFrame.new(at + V(0, 0.3, 0)), 0.4, r * 0.66, EMBER, 0.24, nil, "FX_Ring")
	star(at + V(0, 1.2, 0), r * 0.62, EMBER)
	FX.Burst(at + V(0, 0.8, 0), "spark", 8, EMBER, SURGE, 26, 0.9, 0.35)
end

-- d.Points: whom each of them meets; the i-th gets there at Time + (i - 1) * Gap, as the server counts it
function OrangeFX.Fists(at: Vector3, d: any)
	local count = #d.Points
	local pose, done = OrangeFX.MakeFists(count)
	local t0 = os.clock()
	local met: { [number]: boolean } = {}
	FX.Sound("lunge", 1.3, 1.1)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local left = false
		for i, goal: Vector3 in d.Points do
			local set, fly = (i - 1) * d.Gap, d.Time
			local rest = OrangeFX.FistRest(at, i)
			local target = goal.Y > FLOOR + 3 and goal or V(goal.X, FLOOR + 1.6, goal.Z)
			local k = math.clamp((t - set) / fly, 0, 1)
			if k >= 1 then
				if not met[i] then
					met[i] = true
					pose(i)
					OrangeFX.Impact(target, 6)
					FX.Sound("punch", 1 + i * 0.09, 1)
					FX.Shake(0.7)
				end
				continue
			end
			left = true
			local side = (i - 3) * 2.6
			local bend = rest.Position:Lerp(target, 0.45) + V(side, 3, 0)
			local function on(u: number): Vector3
				return rest.Position:Lerp(bend, u):Lerp(bend:Lerp(target, u), u)
			end
			local e = k * k * (1.5 - 0.5 * k)
			local p, nxt = on(e), on(math.min(1, e + 0.04))
			local dir = nxt - p
			pose(i, dir.Magnitude > 0.02 and CFrame.lookAt(p, nxt) or rest.Rotation + p, OrangeFX.FIST, t)
		end
		if not left then
			conn:Disconnect()
			done()
		end
	end)
end

-- The beam: a dark blue coat, a cyan body and a white heart, each one a little nearer to the lens. from .. to in studs,
-- r = radius; tail (0..1) = how much of it, from his hands on, has already gone by
function OrangeFX.MakeBeam(): ((Vector3?, Vector3?, number?, number?, number?) -> (), () -> ())
	local coat, bodyM, heart = group("CannonCoat", AZURE, 0.25, SEA_INK), group("CannonBody", CYAN, 0.2), group("CannonHeart", WHITE, 0.05)
	local layers = {}
	for i, l in { { coat, AZURE, 1, 0 }, { bodyM, CYAN, 0.74, 0.4 }, { heart, FROST, 0.44, 0.78 } } do
		layers[i] = { tube = solid(l[1] :: any, "tube", l[2] :: any), a = solid(l[1] :: any, "ball", l[2] :: any), b = solid(l[1] :: any, "ball", l[2] :: any), w = l[3] :: number, lift = l[4] :: number }
	end
	local coils = {} -- waves that run along it
	for i = 1, 5 do coils[i] = solid(coat, "ball", CYAN) end
	local function beam(from: Vector3?, to: Vector3?, r: number?, t: number?, tail: number?)
		if not from or not to or not r or not t or r < 0.05 then
			for _, l in layers do l.tube.CFrame, l.a.CFrame, l.b.CFrame = AWAY, AWAY, AWAY end
			for _, c in coils do c.CFrame = AWAY end
			return
		end
		local a = from:Lerp(to, tail or 0)
		local long = math.max(0.1, (to - a).Magnitude)
		local way = (to - from).Unit
		local mid = a:Lerp(to, 0.5)
		local see = lens() - mid
		see -= way * see:Dot(way)
		see = see.Magnitude > 0.1 and see.Unit or V(0, 1, 0)
		local turn = CFrame.lookAt(Vector3.zero, way, see)
		for i, l in layers do
			local w = r * l.w * (1 + 0.05 * sin(t * 43 + i * 2))
			local lift = see * r * l.lift
			l.tube.Size, l.tube.CFrame = V(long, w * 2, w * 2), (turn + mid + lift) * A(0, pi / 2, 0)
			l.a.Size, l.a.CFrame = V(2.25, 2.25, 2.6) * w, turn + a + lift
			l.b.Size, l.b.CFrame = V(2.5, 2.5, 3) * w, turn + to + lift
		end
		for i, c in coils do
			local u = (t * 3.4 + i / #coils) % 1
			c.Size, c.CFrame = V(2.24, 2.24, 1.5) * r, turn + a:Lerp(to, u)
		end
	end
	return beam, function()
		coat:Destroy()
		bodyM:Destroy()
		heart:Destroy()
	end
end
-- what it does to whoever stands in it: rings that open round the beam, flat spikes of light, sparks. `way` = where it goes
function OrangeFX.Splash(at: Vector3, way: Vector3, r: number)
	local across = CFrame.lookAt(at, at + way) * A(pi / 2, 0, 0)
	hoop(across, r * 0.5, r * 2.2, FROST, 0.36, SEA_INK, "FX_Ring")
	hoop(across * CFrame.new(0, -1.4, 0), r * 0.4, r * 1.6, CYAN, 0.3, SEA_INK)
	FX.Burst(at, "spark", 10, WHITE, CYAN, 46, 1.2, 0.4)
end

function OrangeFX.Cannon(to: Vector3)
	local from = V(to.X, FLOOR + 4, to.Z + 2)
	local goal = V(BOSS.X, FLOOR + 6, BOSS.Z - 16)
	local face = V(BOSS.X, FLOOR + 5, BOSS.Z + 6)
	local way = (goal - from).Unit
	local beam, done = OrangeFX.MakeBeam()
	local t0, ringAt, n = os.clock(), 0, 0
	FX.Sound("energyBlast", 0.95, 1.5)
	FX.Shake(1.8)
	star(from + V(0, 2, 0), 5, WHITE)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 0.6 then
			conn:Disconnect()
			done()
			return
		end
		local open, shut = 1 - (1 - math.min(1, t / 0.09)) ^ 3, math.clamp((t - 0.38) / 0.22, 0, 1)
		beam(from, from:Lerp(goal, open), 3.4 * (1 - shut * shut), t, shut * 0.6)
		if t > ringAt and t < 0.4 then
			ringAt, n = t + 0.09, n + 1
			OrangeFX.Splash(face + V(rng:NextNumber(-1, 1), 0, 0), way, 4)
			hoop(CFrame.new(face.X, FLOOR + 0.4, face.Z + 2), 2, 9 + 2 * n, n % 2 == 0 and CYAN or FROST, 0.36, SEA_INK)
		end
	end)
end

return OrangeFX
