--!strict
-- The six who burst in for a boss: Utsuro, Yukihana, Dondoro (LV2), Carmine, Mauve, Fern (LV3). Each has an entrance
-- of their own, filmed while the match stands still, then does one heavy technique and leaps away.
-- The server (Shirogane.Visit) decides when they come and who is hit; this only shows it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Rig = require(script.Parent:WaitForChild("Rig"))
local StageKit = require(script.Parent:WaitForChild("StageKit"))

local FLOOR, PADDLE_Z = GameConfig.ARENA_ORIGIN.Y, GameConfig.PADDLE_Z
local V, A, rad, sin, cos, hex = Vector3.new, CFrame.Angles, math.rad, math.sin, math.cos, Color3.fromHex
local WHITE, INK, BARK = Color3.new(1, 1, 1), hex("241C30"), hex("2F4A2A")
local TURN = A(0, math.pi, 0) -- they face the players
local LINE0, LINE1 = PADDLE_Z - 7, PADDLE_Z + 6
local LAND, FACE = 0.75, 1.65 -- seconds into the scene: feet on the ground, end of the close-up
local LEAP = 0.75

local Helpers = {}

local function clamp01(k: number): number
	return math.clamp(k, 0, 1)
end
local function smooth(k: number): number
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- clock: play time, plus the seconds of their own scene. act: what they are doing since actAt, the blow falls after actLen.
type Visitor = { kind: string, rig: any, at: Vector3, clock: number, act: string, actAt: number, actLen: number, offset: CFrame, leaveAt: number?, trash: { BasePart } }
-- where a movement is: b breathing, k 0..1 up to the blow, after: seconds since it, busy, up raised arms, throw the release
type Beat = { t: number, b: number, k: number, after: number, busy: boolean, ease: number, up: number, throw: number, since: number }
type Turns = { [string]: CFrame }

local visitor: Visitor? = nil
local folder: Instance? = nil

------------------------------------------------------------------ how each one moves
local pose: { [string]: (v: Visitor, m: Beat) -> (Turns, CFrame) } = {}

function pose.Utsuro(v, m)
	local out = m.busy and m.k > 0.35 or v.leaveAt ~= nil
	v.rig:Show("Drawn", out)
	v.rig:Show("Hilt", not out)
	local lift, twist = 0, 0
	if m.busy then
		if m.after < 0 then
			lift, twist = m.k < 0.35 and 12 * m.k / 0.35 or 12 + 85 * smooth((m.k - 0.35) / 0.4), m.k < 0.35 and 25 * m.k / 0.35 or 25 - 45 * smooth((m.k - 0.35) / 0.4)
		else
			local cut = clamp01(m.after / 0.09)
			lift, twist = (97 - 125 * cut) * m.ease, (-20 + 60 * cut) * m.ease
		end
	end
	return {
		ArmR = A(rad(lift + m.b * 1.5), rad(twist), 0),
		ArmL = A(rad(-m.b * 1.5), 0, 0),
		Body = A(rad(m.busy and m.after > 0 and 16 * m.ease or m.b * 0.6), rad(-twist * 0.6), 0),
		Head = A(rad(-m.b), rad(sin(m.t * 0.7) * 5), 0),
	}, CFrame.new(0, 0, m.throw * -2.5)
end

function pose.Yukihana(_, m)
	local up = m.busy and smooth(m.k / 0.5) * m.ease or 0
	local spin = m.busy and m.after < 0 and smooth(m.k) * 360 or 0
	return {
		Body = A(rad(m.b * 0.5), rad(sin(m.t * 0.9) * 5), 0),
		ArmR = A(rad(8 * m.b + 55 * up), rad(sin(m.t * 1.3) * 8), rad(6 * m.b + 28 * up)),
		ArmL = A(rad(-8 * m.b + 55 * up), rad(-sin(m.t * 1.3) * 8), rad(-6 * m.b - 28 * up)),
		Head = A(rad(-m.b * 1.5 - 8 * up), rad(sin(m.t * 0.8) * 7), rad(sin(m.t * 0.6) * 4)),
	}, CFrame.new(0, up * 1.2, 0) * A(0, rad(spin), 0)
end

function pose.Dondoro(_, m)
	local up = m.busy and (m.after < 0 and smooth(m.k / 0.6) or 1 - clamp01(m.after / 0.08) * 1.15) * m.ease or 0
	return {
		Body = A(rad(-14 * up + m.b), 0, 0),
		ArmR = A(rad(130 * up + 20 + m.b * 5), 0, rad(10 * up)),
		ArmL = A(rad(130 * up + 20 - m.b * 5), 0, rad(-10 * up)),
		Head = A(rad(12 * up - m.b * 2), rad(sin(m.t) * 4), 0),
	}, CFrame.new(0, math.max(0, up) * 2.4 + math.abs(m.b) * 0.25, 0)
end

local function witch(m: Beat, sway: number): Turns
	return {
		Body = A(rad(m.b * 0.6 - m.up * 8 + m.throw * 18), rad(sin(m.t * 0.9) * 4), 0),
		Head = A(rad(-m.b * 1.5 - m.up * 6), rad(sin(m.t * 0.7) * 8), rad(sin(m.t * 0.6) * 5)),
		ArmR = A(rad(m.b * 2 + 60 * m.up - 40 * m.throw), rad(sway), rad(12 * m.up)),
		ArmL = A(rad(-m.b * 2 + 70 * m.up - 40 * m.throw), 0, rad(-16 * m.up)),
	}
end
function pose.Carmine(_, m)
	return witch(m, sin(m.since * 9) * 14 * m.up), CFrame.new(0, 0, m.throw * -1.5)
end
function pose.Fern(_, m)
	return witch(m, 0), CFrame.new(0, 0, m.throw * -1.5)
end
function pose.Mauve(_, m)
	local turns = witch(m, 0)
	local flap = sin(m.t * (6 + 10 * m.up)) * (14 + 14 * m.up)
	turns.WingR, turns.WingL = A(0, rad(flap), 0), A(0, rad(-flap), 0)
	turns.Lamp = A(rad(sin(m.t * 1.7) * 10), 0, rad(sin(m.t * 1.3) * 12))
	return turns, CFrame.new(0, 0.9 + m.b * 0.35 + m.up * 1.5, 0)
end

local function draw(v: Visitor)
	local t = os.clock()
	local since = v.clock - v.actAt
	local after = since - v.actLen
	local on = v.act ~= ""
	local turns, own = pose[v.kind](v, {
		t = t, b = sin(t * 2), k = clamp01(since / v.actLen), after = after, since = since,
		busy = on and after < 0.7, ease = after > 0 and 1 - smooth((after - 0.25) / 0.45) or 1,
		up = on and smooth(since / (v.actLen * 0.6)) * (1 - smooth((after - 0.15) / 0.4)) or 0,
		throw = on and after > 0 and 1 - clamp01(after / 0.3) or 0,
	})
	if v.rig.joints.Eyes.part:GetAttribute("Up") ~= "Head" then -- the others' eyes hang on the head already
		turns.Eyes = turns.Head
	end
	v.rig:Pose(CFrame.new(v.at) * v.offset * TURN * own, turns)
end

------------------------------------------------------------------ how each one arrives
-- An entrance gets k 0..1 until the feet touch the ground and answers where the figure is then. `land` is the moment.
type Entrance = { step: (v: Visitor, k: number, dt: number) -> CFrame, land: (v: Visitor) -> (), start: ((v: Visitor) -> ())? }

local function crater(v: Visitor, dust: Color3, size: number)
	local c = GameConfig.Helpers[v.kind].Color
	FX.ImpactFrame(c)
	FX.Ring(v.at + V(0, 0.4, 0), 2, size, c, 0.6)
	FX.Ring(v.at + V(0, 0.6, 0), 1, size * 0.6, WHITE, 0.45)
	FX.Puffs(v.at + V(0, 1, 0), 12, size, 2.6, dust, 0.9, 5)
	FX.Burst(v.at + V(0, 2, 0), "spark", 40, WHITE, c, 46, 2, 0.7)
	FX.Sound("boom", 0.8, 1.2)
	FX.Shake(2)
end
-- a crown of spikes out of the ground around them, gone when they leave the picture
local function crown(v: Visitor, color: Color3, wood: boolean)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + 0.3
		if sin(a) > 0.55 then
			continue -- nothing in front of the lens
		end
		local h = FX.Rng:NextNumber(6, 12)
		local root = CFrame.new(v.at + V(cos(a) * 6, 0, sin(a) * 5)) * A(sin(a) * 0.3, 0, -cos(a) * 0.3)
		local p = FX.Mesh("IceSpike", root * CFrame.new(0, -h, 0), 1, color, wood and 0 or 0.1)
		p.Size = V(2.6, h, 2.2)
		if wood then
			p.Material = Enum.Material.Wood
		end
		p.CFrame = root * CFrame.new(0, -h * 0.5, 0)
		FX.Tween(p, 0.18 + i * 0.02, { CFrame = root * CFrame.new(0, h * 0.42, 0) }, "Back")
		table.insert(v.trash, p)
	end
end

local ENTER: { [string]: Entrance } = {
	-- cuts open the air, and he drops out of them into a crouch
	Utsuro = {
		start = function(v)
			for i = 0, 4 do
				task.delay(i * 0.07, function()
					FX.Cut(CFrame.new(v.at + V(0, 13, 0)) * A(0, 0, i * 0.7 - 1.2), 26 - i * 2, i % 2 == 0 and WHITE or hex("B57BFF"), 0.4, 0.7)
				end)
			end
			FX.Sound("slash", 0.7, 1.2)
		end,
		step = function(_, k)
			return CFrame.new(0, k < 0.45 and 200 or 30 * (1 - ((k - 0.45) / 0.55) ^ 2), 0)
		end,
		land = function(v)
			crater(v, hex("4A3A5E"), 15)
		end,
	},
	-- comes down turning while the ice blooms under her
	Yukihana = {
		step = function(v, k)
			if FX.Rng:NextNumber() < 0.5 then
				FX.Burst(v.at + V(FX.Rng:NextNumber(-6, 6), 12 * (1 - k), 0), "spark", 3, WHITE, hex("9FE6FF"), 10, 1.2, 0.7)
			end
			return CFrame.new(0, 22 * (1 - smooth(k)), 0) * A(0, (1 - smooth(k)) * 9, 0)
		end,
		start = function()
			FX.Sound("wind", 1.1, 1)
		end,
		land = function(v)
			crown(v, hex("9FE6FF"), false)
			crater(v, WHITE, 14)
			FX.Sound("ice", 0.8, 1.2)
		end,
	},
	-- a falling star with fists
	Dondoro = {
		step = function(v, k, dt)
			local y = 60 * (1 - k * k)
			if dt > 0 then
				FX.Fade(FX.Ball(v.at + V(0, y + 5, 0), 5, hex("5FC8FF"), 0.35), 0.3, { Size = V(0.2, 0.2, 0.2) })
			end
			return CFrame.new(0, y, 0) * A((1 - k) * 14, 0, 0)
		end,
		start = function()
			FX.Sound("lunge", 0.6, 1.2)
		end,
		land = function(v)
			crater(v, hex("8C8494"), 20)
			FX.Sound("thump", 0.6, 1.8)
			FX.Shake(3)
		end,
	},
	-- two halves of a mirror slide together, and she is what they show
	Carmine = {
		start = function(v)
			for _, s in { -1, 1 } do
				local p = FX.Box(CFrame.new(v.at + V(s * 22, 7, 0)), V(9, 15, 0.4), hex("FF6A5E"), 0.35)
				p.Material, p.Reflectance = Enum.Material.Glass, 0.4
				FX.Tween(p, LAND, { CFrame = CFrame.new(v.at + V(s * 1.5, 7, 0)) * A(0, s * 0.4, 0) }, "Quad", "In")
				task.delay(LAND, function()
					p:Destroy()
				end)
			end
			FX.Sound("chime", 0.7, 1.1)
		end,
		step = function(_, k)
			return k < 0.98 and CFrame.new(0, 200, 0) or CFrame.identity
		end,
		land = function(v)
			crater(v, hex("5A1C24"), 13)
			for i = 1, 10 do
				local a = i * 0.63
				local p = FX.Box(CFrame.new(v.at + V(cos(a) * 2, 7 + sin(a) * 3, 1)), V(1.6, 2.4, 0.2), i % 2 == 0 and WHITE or hex("FF6A5E"), 0.15)
				FX.Fade(p, 0.7, { CFrame = p.CFrame * CFrame.new(cos(a) * 11, sin(a) * 9, 6) * A(a * 2, a, a * 3) }, "Quad")
			end
			FX.Sound("iceCrack", 0.8, 1.3)
		end,
	},
	-- a storm of moths gathers into her
	Mauve = {
		start = function()
			FX.Sound("void", 0.9, 1.1)
		end,
		step = function(v, k)
			for _ = 1, 2 do
				local a = FX.Rng:NextNumber(0, 6.28)
				local r = 15 * (1.1 - k)
				local p = FX.Mesh("FX_Star", CFrame.new(v.at + V(cos(a) * r, 6 + sin(a) * r * 0.6, 0)) * A(0, a, a), V(0.9, 0.5, 0.9), FX.Rng:NextNumber() < 0.3 and WHITE or hex("D07BFF"), 0.1)
				FX.Fade(p, 0.35, { CFrame = CFrame.new(v.at + V(0, 6, 0)) * A(a, a, 0) }, "Quad", "In")
			end
			return k < 0.9 and CFrame.new(0, 200, 0) or CFrame.new(0, 2, 0)
		end,
		land = function(v)
			crater(v, hex("5A3A72"), 14)
		end,
	},
	-- the roots carry her up through the floor
	Fern = {
		start = function(v)
			crown(v, hex("8F6A3E"), true)
			FX.Puffs(v.at + V(0, 1, 0), 10, 10, 2.2, hex("6E7A64"), 0.9, 4)
			FX.Sound("rock", 0.6, 1.4)
			FX.Shake(1.4)
		end,
		step = function(_, k)
			return CFrame.new(0, -14 * (1 - smooth(k)), 0) * A(0, (1 - smooth(k)) * 3, 0)
		end,
		land = function(v)
			crater(v, hex("6E7A64"), 14)
		end,
	},
}

------------------------------------------------------------------ who they are
type Look = { joints: { string }, glow: { [string]: Color3 }?, neon: { string }?, sign: string }
local CAST: { [string]: Look } = {
	Utsuro = { joints = { "Body", "Head", "Eyes", "Saya", "Hilt", "ArmR", "Drawn", "ArmL" }, glow = { Eyes = WHITE }, sign = "draw" },
	Yukihana = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, sign = "ice" },
	Dondoro = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, glow = { Eyes = WHITE }, sign = "drum" },
	Carmine = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, neon = { "Eyes" }, sign = "mirror" },
	Mauve = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL", "Lamp", "WingR", "WingL" }, neon = { "Eyes", "Lamp" }, sign = "drain" },
	Fern = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL", "Seed" }, neon = { "Eyes", "Seed" }, sign = "vines" },
}

local function dismiss()
	local v = visitor
	if v then
		visitor = nil
		v.rig:Destroy()
		for _, p in v.trash do
			if p.Parent then
				FX.Fade(p, 0.3)
			end
		end
	end
end

-- What goes off at the blow, in the scene and on the field alike.
local function blow(v: Visitor, act: string)
	local c = GameConfig.Helpers[v.kind].Color
	local front = v.at + V(0, 5, 4)
	if act == "draw" then
		FX.Slash(CFrame.new(front) * TURN, 8, c, 0.3)
		FX.Slash(CFrame.new(front) * TURN * A(0, 0, 1), 6, WHITE, 0.25)
		FX.Sound("slash", 0.9, 1.3)
	elseif act == "drum" then
		FX.Ring(v.at + V(0, 0.4, 0), 1, 13, c, 0.45)
		FX.Ring(v.at + V(0, 1.4, 0), 1, 9, hex("FF7FA6"), 0.4)
		FX.Sound("thump", 0.8, 1.5)
	elseif act == "ice" then
		FX.Ring(v.at + V(0, 0.4, 0), 1, 18, c, 0.6)
		FX.Burst(front, "spark", 40, WHITE, c, 40, 1.8, 0.8)
		FX.Sound("iceCrack", 0.9, 1.2)
	else
		FX.Star(CFrame.new(front + V(0, 1, 0)), 7, c, 0.35)
		FX.Ring(v.at + V(0, 0.4, 0), 1, 12, c, 0.45)
		FX.Sound(act == "ghosts" and "void" or "energyBlast", 1.2, 0.9)
	end
	FX.Shake(1)
end

------------------------------------------------------------------ the scene
local function enter(d: any)
	local look = CAST[d.Helper]
	if not look or not folder then
		return
	end
	dismiss()
	local v: Visitor = { kind = d.Helper, rig = Rig.new(d.Helper, look.joints, folder, 1, look.glow), at = V(d.X, FLOOR, d.Z), clock = 0, act = "", actAt = -9, actLen = 1, offset = CFrame.new(0, 200, 0), trash = {} }
	visitor = v
	for _, name in look.neon or {} do
		v.rig.joints[name].part.Material = Enum.Material.Neon
	end
	local color = GameConfig.Helpers[v.kind].Color
	local how = ENTER[v.kind]
	local line = Instance.new("Highlight")
	line.FillTransparency, line.OutlineColor = 1, INK
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = v.rig.model
	FX.Mood(color:Lerp(WHITE, 0.5), -0.1, 0.25, -0.2)
	if how.start then
		how.start(v)
	end
	local landed, signed, blown = false, false, false
	local gone = d.Duration - 0.12
	StageKit.Scene(d.Duration, function(t, dt)
		v.clock += dt
		if t < LAND then
			v.offset = how.step(v, t / LAND, dt)
			local k = smooth(t / LAND)
			CameraRig.Look(v.at + V(7 - 3 * k, 1.5, 19 - 3 * k), v.at + V(0, lerp(15, 5, k), 0), 64, -6)
		elseif t < FACE then
			if not landed then
				landed = true
				v.offset = CFrame.identity
				how.land(v)
			end
			-- up along the body, to the eyes
			local k = (t - LAND) / (FACE - LAND)
			local eyes: Vector3 = v.rig.joints.Eyes.part.Position
			local rise = smooth(k / 0.45)
			local to = V(eyes.X, lerp(v.at.Y + 2.5, eyes.Y, rise), eyes.Z)
			CameraRig.Look(to + V(lerp(-4, 2.4, smooth(k)), 0.4, lerp(8.5, 5.6, rise)), to, 48, lerp(7, -4, k))
			if k > 0.6 and not signed then
				signed = true
				FX.Star(CFrame.new(eyes + V(0.75, 0.15, 1.2)), 1, WHITE, 0.3) -- a glint in one eye
				FX.Sound("chime", 0.8, 0.9)
			end
		else
			-- the technique is shown once, large
			if v.act == "" then
				v.act, v.actAt, v.actLen = look.sign, v.clock, 0.6
				FX.Sound("charge", 1, 0.9, 0.6)
			end
			local k = (t - FACE) / (d.Duration - FACE)
			if not blown and v.clock - v.actAt >= v.actLen then
				blown = true
				blow(v, v.act)
				FX.SpeedLines(0.3, color)
			end
			CameraRig.Look(v.at + V(lerp(-7.5, -5, k), 1.8, lerp(12, 17, smooth(k))), v.at + V(0.6, 5.4, 0), 60, lerp(7, 2, k))
		end
		if t >= gone and v.act ~= "" and v.clock - v.actAt > 0.7 then
			v.act = ""
			for _, p in v.trash do
				FX.Fade(p, 0.4)
			end
			table.clear(v.trash)
		end
	end)
end

------------------------------------------------------------------ on the field
local function act(d: any)
	local v = visitor
	if not v or v.kind ~= d.Kind then
		return
	end
	local color = GameConfig.Helpers[v.kind].Color
	v.act, v.actAt, v.actLen = d.Act, v.clock, d.Duration
	for _, x in d.Marks or {} do
		StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, d.Duration + d.Flight, color)
	end
	FX.Sound(d.Act == "draw" and "steel" or "charge", 1.1, 0.8, d.Act ~= "draw" and d.Duration or nil)
	local seal = FX.Mesh("FX_Swirl", CFrame.new(v.at + V(0, 0.5, 0)), V(6, 0.4, 6), color, 0.2)
	StageKit.Run(d.Duration, function(k)
		seal.CFrame = CFrame.new(v.at + V(0, 0.5, 0)) * A(0, k * 7, 0)
		if k >= 1 then
			seal:Destroy()
		end
	end, function()
		if visitor == v then
			blow(v, d.Act)
		end
	end)
end

local function leave()
	local v = visitor
	if v and not v.leaveAt then
		v.leaveAt, v.act = v.clock, ""
	end
end

-- Every frame; `play`: how much of it was play time.
function Helpers.Step(play: number)
	local v = visitor
	if not v then
		return
	end
	v.clock += play
	local left = v.leaveAt
	if left then
		local k = (v.clock - left) / LEAP
		if k >= 1 then
			dismiss()
			return
		end
		local crouch = sin(clamp01(k / 0.3) * math.pi) * 1.4
		local up = clamp01((k - 0.25) / 0.75)
		if up > 0 and v.offset == CFrame.identity then -- off the ground
			FX.Ring(v.at + V(0, 0.4, 0), 1, 12, GameConfig.Helpers[v.kind].Color, 0.45)
			FX.Puffs(v.at + V(0, 1, 0), 9, 9, 2.2, hex("8C8494"), 0.7, 4)
			FX.Sound("jump", 0.8, 1.3)
		end
		if up > 0 then
			local side = v.at.X < 0 and -1 or 1
			v.offset = CFrame.new(side * 16 * up, 52 * (1 - (1 - up) ^ 2), -22 * up) * A(up * -4, 0, side * -0.3)
		else
			v.offset = CFrame.identity
			v.at = V(v.at.X, FLOOR - crouch, v.at.Z)
		end
	end
	draw(v)
end

Helpers.On = {
	-- sent together with the scene: they wait for the match to go on
	HelperAct = function(d: any)
		StageKit.Run(0.01, nil, function()
			act(d)
		end)
	end,
	HelperLeave = leave,
} :: { [string]: (any) -> () }

function Helpers.Scene(d: any)
	if type(d) == "table" and d.Helper then
		enter(d)
	end
end
function Helpers.Enter(parent: Instance)
	folder = parent
end
function Helpers.Leave()
	dismiss()
	folder = nil
end

return Helpers
