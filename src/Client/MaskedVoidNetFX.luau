--!strict
-- The black holes of the Masked Book Ninja's E. Four of them stand side by side behind the paddles for twenty seconds of
-- play and swallow the one ball that slips past; it comes out of a fifth one, right in front of the boss.
-- Kinds "voidnet": { Duration } = the guard goes up, { Save, To } = it has caught a ball at Position and lets it out at To.
-- MakeInk + MakeHole draw such a hole (his cutscenes use them too), MakeStreak the twist of space between two of them.
-- A hole is brush strokes on a logarithmic spiral, sculpted into the Kit by tools/claude_runs/mn_sculpt.luau: turning it
-- makes every stroke run inwards for ever, so nothing has to be resized. Flat black, white and crimson on SmoothPlastic.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local AWAY = CFrame.new(0, -180, 0)
local MATTE = Enum.Material.SmoothPlastic
local PITCH, PAPER, CRIMSON, EMBER = hex("08070C"), hex("F6F7FC"), hex("FF2038"), hex("6E0816")

export type Ink = { white: Model, black: Model, core: Model, eye: Model, Destroy: () -> () }
export type Hole = (cf: CFrame?, r: number?, t: number?, stare: number?) -> ()

local MaskedVoidNetFX = { Pitch = PITCH, Paper = PAPER, Crimson = CRIMSON }

-- where the four stand, and how they lean: like bowls turned to the lane, their front edge runs into the road behind the
-- paddles, and a ball that reaches the save line (Z = 37.5) is inside them
local SPOTS = { -21, -7, 7, 21 }
local LEAN, RADIUS = 0.6, 6.7
MaskedVoidNetFX.Spots = SPOTS
MaskedVoidNetFX.Radius = RADIUS
function MaskedVoidNetFX.Stand(x: number): CFrame
	return CFrame.new(GameConfig.ARENA_ORIGIN + V(x, 3.1, 39.7)) * A(-LEAN, 0, 0)
end

------------------------------------------------------------------ paint
local function tone(name: string, color: Color3, fill: number, rim: Color3?): Model
	local m, hl = Instance.new("Model"), Instance.new("Highlight")
	m.Name = name
	hl.FillColor, hl.FillTransparency = color, fill
	hl.OutlineColor, hl.OutlineTransparency = rim or color, rim and 0 or 1
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	m.Parent = FX.Folder
	return m
end
-- one set of inks can draw any number of holes; the strokes of all of them share its outlines
function MaskedVoidNetFX.MakeInk(name: string): Ink
	local white, black = tone(name .. "White", PAPER, 0.04, PITCH), tone(name .. "Black", PITCH, 0)
	local core, eye = tone(name .. "Core", PITCH, 0, PAPER), tone(name .. "Eye", CRIMSON, 0, EMBER)
	return { white = white, black = black, core = core, eye = eye, Destroy = function()
		white:Destroy()
		black:Destroy()
		core:Destroy()
		eye:Destroy()
	end }
end
local function part(m: Instance, shape: string, color: Color3): BasePart
	local q: any
	if shape == "box" or shape == "ball" then
		q = Instance.new("Part")
		if shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
	else
		q = Kit:WaitForChild(shape):Clone()
	end
	q.Name = "VoidInk"
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = MATTE, 0, color, AWAY, m
	return q
end

-- draw(cf, r, t, stare): cf stands in the middle of the hole and its +Y looks out of it. r = how far the thick strokes reach;
-- the loose ones go half as far again. stare: how wide the crimson eye is open, 1 = as usual. draw() puts it away.
local LAYERS = { -- mesh, tone, height, size, turns (radians a second)
	{ "NinjaVoid_Dark", "black", -0.10, 1.5, 2.6 },
	{ "NinjaVoid_Hair", "white", -0.05, 1.22, 3.4 },
	{ "NinjaVoid_Black", "black", 0.0, 1.1, 4.4 },
	{ "NinjaVoid_White", "white", 0.08, 1.0, 4.4 },
}
function MaskedVoidNetFX.MakeHole(ink: Ink): Hole
	local list: { any } = {}
	for i, l in LAYERS do
		local q = part((ink :: any)[l[2]], l[1] :: string, l[2] == "white" and PAPER or PITCH)
		list[i] = { p = q, base = q.Size, at = q:GetAttribute("At") :: CFrame, up = l[3], size = l[4], turn = l[5] }
	end
	local core, iris, pupil = part(ink.core, "ball", PITCH), part(ink.eye, "ball", CRIMSON), part(ink.core, "ball", PITCH)
	local halo, pit = part(ink.eye, "FX_Ring", CRIMSON), part(ink.black, "ball", PITCH)
	local ring = halo.Size
	local shown, was = false, 0
	return function(cf: CFrame?, r: number?, t: number?, stare: number?)
		if not cf or not r or not t or r < 0.05 then
			if shown then
				shown = false
				for _, q in list do
					q.p.CFrame = AWAY
				end
				core.CFrame, iris.CFrame, pupil.CFrame, halo.CFrame, pit.CFrame = AWAY, AWAY, AWAY, AWAY, AWAY
			end
			return
		end
		shown = true
		local resize = math.abs(r - was) > 0.01
		was = resize and r or was
		for _, q in list do
			local s = r * q.size
			if resize then
				q.p.Size = V(0.05, q.base.Y * s, q.base.Z * s) -- sculpted flat along X
			end
			local at: CFrame = q.at
			q.p.CFrame = cf * CFrame.new(0, q.up * math.min(1, r * 0.3), 0) * A(0, -q.turn * t, 0) * CFrame.new(at.X * s, 0, at.Z * s) * at.Rotation
		end
		local beat = 1 + 0.08 * sin(t * 6)
		local wide = (stare or 1) * beat
		pit.Size, pit.CFrame = V(r * 1.34, 0.1, r * 1.34), cf * CFrame.new(0, -0.12 * math.min(1, r * 0.3), 0) -- nothing shines through it
		local d = r * 0.42
		core.Size, core.CFrame = V(d, r * 0.09, d), cf * CFrame.new(0, 0.2 * math.min(1, r * 0.3), 0)
		if wide < 0.05 then
			iris.CFrame, pupil.CFrame, halo.CFrame = AWAY, AWAY, AWAY
			return
		end
		local e = r * 0.25 * wide
		iris.Size, iris.CFrame = V(e, r * 0.1, e), core.CFrame * CFrame.new(0, r * 0.025, 0)
		pupil.Size, pupil.CFrame = V(e * 0.3, r * 0.1, e * 0.74), core.CFrame * CFrame.new(0, r * 0.045, 0) * A(0, -t * 1.7, 0)
		halo.Size, halo.CFrame = V(ring.X * r * 0.18 * beat, 0.08, ring.Z * r * 0.18 * beat), core.CFrame * CFrame.new(0, r * 0.03, 0)
	end
end

-- Space twisted up into a cord: a black, a white and a crimson strand wound round the line a -> b.
-- draw(a, b, tail, head, w, t): the piece tail..head (0..1) of it, w = how thick it is. draw() puts it away.
function MaskedVoidNetFX.MakeStreak(ink: Ink, n: number): (a: Vector3?, b: Vector3?, tail: number?, head: number?, w: number?, t: number?) -> ()
	local strands: { any } = {}
	for i, l in { { ink.black, PITCH, 1.0 }, { ink.white, PAPER, 0.8 }, { ink.black, PITCH, 0.6 }, { ink.white, PAPER, 0.5 }, { ink.eye, CRIMSON, 0.42 } } :: { any } do
		local row: { BasePart } = {}
		for k = 1, n do
			row[k] = part(l[1], "box", l[2])
		end
		strands[i] = { row = row, wide = l[3], a = i * pi * 2 / 5 }
	end
	return function(a: Vector3?, b: Vector3?, tail: number?, head: number?, w: number?, t: number?)
		if not a or not b or not tail or not head or not w or not t or head - tail < 0.005 or w < 0.03 then
			for _, s in strands do
				for _, q in s.row do
					q.CFrame = AWAY
				end
			end
			return
		end
		local way = CFrame.lookAt(a, b)
		local long = (b - a).Magnitude
		for _, s in strands do
			local function at(u: number): Vector3
				local swing = w * 0.85 * (0.35 + 0.65 * sin(clamp(u, 0, 1) * pi))
				local turn = s.a + u * long * 0.16 - t * 16
				return way * V(cos(turn) * swing, sin(turn) * swing, -u * long)
			end
			local prev = at(tail)
			for k, q in s.row do
				local u = k / n
				local nxt = at(tail + (head - tail) * u)
				local len = (nxt - prev).Magnitude
				local z = math.max(0.05, w * s.wide * sin(pi * clamp((k - 0.5) / n, 0.02, 0.98)) ^ 0.7)
				if len < 0.02 then
					q.CFrame = AWAY
				else
					q.Size, q.CFrame = V(z, z * 0.4, len * 1.12), CFrame.lookAt((prev + nxt) / 2, nxt)
				end
				prev = nxt
			end
		end
	end
end

local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
	FX.Ring(where, r0, r1, color, t, "FX_Ring").Material = MATTE
end
MaskedVoidNetFX.Hoop = hoop

------------------------------------------------------------------ in play
-- SkillShow stages his scenes, which draw with this module: it is asked for when the match runs, not while this one loads
local stage: any, lobby: any = nil, nil
local function sceneOn(): boolean
	stage = stage or require(script.Parent:WaitForChild("SkillShow"))
	return stage.Active
end
local function inMatch(): boolean
	lobby = lobby or require(script.Parent:WaitForChild("LobbyShow"))
	return lobby.InMatch == true
end

local FADE, PREVIEW_TIME = 0.4, 5
-- one row of holes, however many charges hold it up: each charge is the time it has left, in seconds of play
local guard: any = nil

local function takeDown()
	local g = guard
	guard = nil
	if g then
		g.conn:Disconnect()
		g.ink.Destroy()
	end
end

local function putUp(time: number)
	if guard then
		table.insert(guard.charges, time)
		table.sort(guard.charges)
		return
	end
	local ink = MaskedVoidNetFX.MakeInk("MaskedVoidNet")
	local holes: { Hole } = {}
	for i in SPOTS do
		holes[i] = MaskedVoidNetFX.MakeHole(ink)
	end
	-- a cast with a scene ends on the picture of the open holes: they are simply there. Without one they open now
	local g: any = { ink = ink, charges = { time }, preview = CameraRig.Preview, open = sceneOn() and 1 or 0, gulp = nil, conn = nil }
	guard = g
	g.conn = RunService.RenderStepped:Connect(function(dt: number)
		if g.preview ~= CameraRig.Preview and g.preview or not g.preview and not inMatch() then
			takeDown() -- the match or the practice street is over
			return
		end
		if sceneOn() or CameraRig.Preview ~= g.preview then -- the match stands still, and the picture belongs to somebody else
			for _, draw in holes do
				draw()
			end
			return
		end
		for i = #g.charges, 1, -1 do
			g.charges[i] -= dt
			if g.charges[i] <= 0 then
				table.remove(g.charges, i)
			end
		end
		local t = os.clock()
		local alive = #g.charges > 0
		g.open = clamp(g.open + (alive and dt or -dt) / FADE, 0, 1)
		if g.open <= 0 and not alive then
			takeDown()
			return
		end
		local k = g.open
		local wide = alive and 1 - (1 - k) ^ 3 or k * k
		for i, draw in holes do
			local gulp = g.gulp == i and g.gulpAt and math.max(0, 1 - (t - g.gulpAt) / 0.3) or 0
			local r = RADIUS * wide * (1 + 0.035 * sin(t * 3.1 + i * 1.7) + 0.35 * gulp)
			draw(MaskedVoidNetFX.Stand(SPOTS[i]), r, t + i * 0.7 + (alive and 0 or (1 - k) * 1.2), 1 + 0.25 * sin(t * 2.3 + i) ^ 2 + gulp)
		end
	end)
end

-- the ball is wrung through: the hole it fell into gulps, a twist of space runs up the lane, and a hole bursts open at the boss
local function warp(from: Vector3, to: Vector3)
	local nearest = 1
	for i, x in SPOTS do
		if math.abs(GameConfig.ARENA_ORIGIN.X + x - from.X) < math.abs(GameConfig.ARENA_ORIGIN.X + SPOTS[nearest] - from.X) then
			nearest = i
		end
	end
	if guard then
		table.remove(guard.charges) -- the server spends the newest first
		guard.gulp, guard.gulpAt = nearest, os.clock()
	end
	if sceneOn() or not (inMatch() or CameraRig.Preview) then
		return
	end
	local preview = CameraRig.Preview
	local ink = MaskedVoidNetFX.MakeInk("MaskedVoidWarp")
	local inlet, outlet = MaskedVoidNetFX.MakeHole(ink), MaskedVoidNetFX.MakeHole(ink)
	local cord = MaskedVoidNetFX.MakeStreak(ink, 34)
	local a, b = V(from.X, FLOOR + 3.4, from.Z), V(to.X, FLOOR + 3.6, to.Z)
	local face = CFrame.new(b) * A(0.45, 0, 0) -- turned to whoever looks down from above the paddles
	local inFace = CFrame.new(a) * A(-0.2, 0, 0)
	FX.Sound("void", 1.25, 1.2)
	FX.Sound("wind", 1.7, 0.9, 0.4)
	FX.Shake(0.6)
	hoop(inFace, 11, 1, PITCH, 0.3)
	hoop(inFace, 8.5, 0.7, PAPER, 0.26)
	hoop(inFace, 5.5, 0.5, CRIMSON, 0.22)
	local t0, burst = os.clock(), false
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 0.95 or sceneOn() or CameraRig.Preview ~= preview or not (preview or inMatch()) then
			conn:Disconnect()
			ink.Destroy()
			return
		end
		local shut = clamp(t / 0.3, 0, 1)
		inlet(shut < 1 and inFace or nil, 5.2 * (1 - shut * shut), 2 + t * 5, 1.4)
		local head, tail = clamp((t - 0.03) / 0.2, 0, 1), clamp((t - 0.2) / 0.3, 0, 1)
		cord(a, b, tail, head, 1.7 * (1 - 0.6 * tail), t)
		if t > 0.16 then
			local open = clamp((t - 0.16) / 0.14, 0, 1)
			local close = clamp((t - 0.62) / 0.33, 0, 1)
			outlet(face, 6.4 * (1 - (1 - open) ^ 3) * (1 + 0.18 * sin(open * pi)) * (1 - close * close), 4 + t * 2.6, 1.5)
			if not burst then
				burst = true
				hoop(face * CFrame.new(0, 0.5, 0), 1.5, 12.5, PITCH, 0.42)
				hoop(face * CFrame.new(0, 0.7, 0), 1.2, 10, PAPER, 0.36)
				hoop(face * CFrame.new(0, 0.9, 0), 0.8, 6.5, CRIMSON, 0.3)
				FX.Burst(b, "spark", 14, PAPER, CRIMSON, 34, 1.4, 0.4)
				FX.Sound("energyBlast", 1.3, 0.8)
				FX.Shake(0.8)
			end
		end
	end)
end

function MaskedVoidNetFX.Play(at: Vector3, _color: Color3, d: any)
	if d and d.Save then
		warp(at, d.To or at)
	elseif d and d.Duration and d.Duration > 1 and (CameraRig.Preview or inMatch()) then
		putUp(CameraRig.Preview and math.min(d.Duration, PREVIEW_TIME) or d.Duration)
	end
end

return MaskedVoidNetFX
