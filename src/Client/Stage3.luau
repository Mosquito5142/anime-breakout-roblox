--!strict
-- LV3 on screen: Verdan, his book, bolts, thorns, cage, gates and rune shield, and what the spells of his witches do
-- to a shield. The witches themselves are in Helpers. The server (Server/Verdan) decides who is hit; this only shows
-- it, on a clock that waits through cutscenes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Helpers = require(script.Parent:WaitForChild("Helpers"))
local Rig = require(script.Parent:WaitForChild("Rig"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local StageKit = require(script.Parent:WaitForChild("StageKit"))
local StageProps = require(script.Parent:WaitForChild("StageProps"))

local FLOOR, PADDLE_Z = GameConfig.ARENA_ORIGIN.Y, GameConfig.PADDLE_Z
local V, A, rad, sin, hex = Vector3.new, CFrame.Angles, math.rad, math.sin, Color3.fromHex
local cos = math.cos
local WHITE, GREEN, DEEP, BARK = Color3.new(1, 1, 1), hex("5CFF9E"), hex("1E8A52"), hex("2F4A2A")
local HOME = CFrame.new(0, FLOOR, -36) * A(0, math.pi, 0)
local LINE0, LINE1 = PADDLE_Z - 7, PADDLE_Z + 6 -- how much floor a warning on the players' line covers

local Stage3 = {}
local folder: Folder? = nil
local conns: { RBXScriptConnection } = {}

local function clamp01(k: number): number
	return math.clamp(k, 0, 1)
end
local function smooth(k: number): number
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end

------------------------------------------------------------------ Verdan
local BOSS_JOINTS = { "Body", "Torso", "Cape", "Head", "Eyes", "Crown", "UpperR", "ForeR", "UpperL", "ForeL", "Book" }
local boss: any = nil
local hurt, roar, enraged = 0, 0, false
local act, actAt, actLen, actSide = "", -9, 1, 1
local rage = 0 -- seconds into the scene in which the forest wakes, 0 outside it
local drift = 0 -- he never stands still: which way he floats
local hands: { [string]: BasePart } = {} -- the light he gathers in each hand
local glows: { [string]: number } = { R = 0, L = 0 }

local function play(name: string, len: number, side: number?)
	act, actAt, actLen, actSide = name, StageKit.Now, len, side or 1
end

local function poseBoss(dt: number)
	local t = os.clock()
	hurt = math.max(0, hurt - dt * 5)
	roar = math.max(0, roar - dt)
	local r = clamp01(roar)
	local b = sin(t * 1.4)
	local since = StageKit.Now - actAt
	local hold = act == "fan" and 2.2 or 0.15 -- a fan goes on for a while after the first bolt
	local up = act ~= "" and smooth(since / (actLen * 0.6)) * (1 - smooth((since - actLen - hold) / 0.45)) or 0
	local loose = act ~= "" and since > actLen and 1 - clamp01((since - actLen) / 0.35) or 0 -- the moment it goes off
	local sweep = act == "fan" and clamp01((since - actLen + 0.2) / 2.2) or 0
	local right, left, spread, bow, yaw, rise, glowR, glowL = 0, 0, 0, 0, sin(t * 0.7) * 3, 0, 0, 0
	if act == "bolts" then
		right, spread, yaw, bow, glowR = 95 * up - 45 * loose, 14 * up, yaw + 24 * up - 40 * loose, -6 * up + 14 * loose, up
	elseif act == "fan" then
		-- the arm draws the arc of the fan, the whole body turning with it
		right, spread, yaw, rise, glowR = 92 * up, 10 * up, yaw + actSide * (sweep * 2 - 1) * -48 * up, 1.4 * up, up
	elseif act == "thorns" then
		right, left, bow, rise, glowR, glowL = 135 * up - 125 * loose, 135 * up - 125 * loose, -12 * up + 36 * loose, 2.6 * up * (1 - loose), up, up
	elseif act == "cage" then
		-- arms wide, then he claps the forest shut
		right, left, spread, bow, rise, glowR, glowL = 85 * up, 85 * up, 62 * up * (1 - loose) - 24 * loose, -10 * up + 22 * loose, 2 * up, up, up
	elseif act == "gates" then
		right, left, spread, yaw, glowR, glowL = 50 * up, 50 * up, 55 * up, yaw + sin(since * 5) * 8 * up, up, up
	elseif act == "call" then
		left, spread, yaw, glowL = 125 * up, 18 * up, yaw - 16 * up, up
	end
	local wake = rage > 0 and smooth(rage / 0.8) or 0
	if rage > 0 then
		right, left, spread, rise, glowR, glowL = 70 * wake, 70 * wake, 50 * wake, 5 * wake, wake, wake
		bow = -14 * r
	end
	drift += dt * (1 - 0.7 * up)
	local side = sin(drift * 0.45) * 2.6
	local head = A(rad(-b * 1.6 + r * 20 + bow * 0.5 - (rage > 0 and (1 - wake) * 24 or 0)), rad(sin(t * 0.6) * 7 - yaw * 0.4), rad(sin(t * 0.9) * 3))
	local page = (act == "bolts" or act == "gates" or act == "fan") and up or wake
	local frames = boss:Pose(HOME * CFrame.new(sin(t * 47) * 0.12 * r - side, 1.1 + b * 0.5 + rise, hurt * 0.8 - loose * 1.6) * A(0, 0, rad(-cos(drift * 0.45) * 3)), {
		Body = A(rad(hurt * 4 + bow * -0.3), rad(yaw * 0.4), 0),
		Torso = A(rad(b * 0.8 + hurt * 5 - r * 8 - bow), rad(yaw * 0.6), 0),
		Cape = A(rad(-6 - sin(t * 1.3) * 4 - up * 16 - wake * 26 - loose * 14), 0, rad(sin(t * 0.9) * 2 + cos(drift * 0.45) * 5)),
		Head = head, Eyes = head,
		UpperR = A(rad(b * 2 + right + r * 30), 0, rad(6 + b * 1.5 + spread + r * 30)),
		UpperL = A(rad(-b * 2 + left + r * 30), 0, rad(-6 - b * 1.5 - spread - r * 30)),
		ForeR = A(rad(b * 3 + right * 0.2), 0, 0), ForeL = A(rad(-b * 3 + left * 0.2), 0, 0),
		Book = CFrame.new(-page * 0.6, sin(t * 1.9) * 0.5 + page * 1.6, -page * 2) * A(rad(sin(t * 1.2) * 5), rad(sin(t * 0.8) * 9 + page * sin(t * 3) * 20), rad(sin(t * 1.5) * 5)),
	})
	for s, glow in { R = glowR, L = glowL } do
		glows[s] += (glow - glows[s]) * 0.25
		local j = boss.joints["Fore" .. s]
		local d = glows[s] * (3 + sin(t * 23) * 0.3 + loose * 2)
		hands[s].Size = Vector3.one * math.max(0.05, d)
		hands[s].Transparency = glows[s] < 0.05 and 1 or 0.15
		hands[s].CFrame = frames["Fore" .. s] * CFrame.new(j.c + V(0, -j.size.Y * 0.55, 0))
		if glows[s] > 0.5 and FX.Rng:NextNumber() < 0.25 then
			FX.Burst(hands[s].Position, "spark", 2, WHITE, GREEN, 8, 1.1, 0.4)
		end
	end
end

-- The forest wakes: he looks up, rises, and roots break out of the hall around him.
local function wakeUp(seconds: number)
	local stage, pulse = 0, 0
	hurt = 0 -- the match stands still, the flash of the last hit would stay on him
	FX.Mood(hex("7FCF9A"), -0.18, 0.4, -0.4)
	FX.Sound("void", 0.6, 1.2, 1)
	StageKit.Scene(seconds, function(t, dt)
		rage = t < seconds and t or 0
		local eyes: Vector3 = boss.joints.Eyes.part.Position
		if t < 1 then
			local k = smooth(t)
			CameraRig.Look(eyes + V(-4 + k * 2.5, -1.5, 11 - k * 4), eyes + V(0, -0.3, 0), 46 - k * 6, 5 - k * 5)
			return
		end
		if stage == 0 then
			stage, enraged = 1, true
			FX.ImpactFrame(GREEN)
			FX.Mood(hex("B8FFD0"), -0.02, 0.1, 0.15)
			FX.Sound("blastBig", 0.7, 1.5)
			FX.Sound("rock", 0.5, 1.6)
			for i = 1, 14 do
				local side = i % 2 == 0 and 1 or -1
				local h = FX.Rng:NextNumber(12, 24)
				local root = CFrame.new(side * FX.Rng:NextNumber(11, 25), FLOOR, FX.Rng:NextNumber(-42, -27)) * A(FX.Rng:NextNumber(-0.2, 0.3), 0, side * -FX.Rng:NextNumber(0.1, 0.5))
				local p = FX.Mesh("IceSpike", root * CFrame.new(0, -h, 0), 1, i % 3 == 0 and DEEP or BARK, 0)
				p.Material, p.Size, p.CFrame = Enum.Material.Wood, V(4.5, h, 4), root * CFrame.new(0, -h * 0.5, 0)
				FX.Tween(p, 0.25 + i * 0.05, { CFrame = root * CFrame.new(0, h * 0.44, 0) }, "Back")
				task.delay(seconds - 1.1, function()
					FX.Fade(p, 0.6, { CFrame = root * CFrame.new(0, -h * 0.5, 0) }, "Quad", "In")
				end)
			end
			FX.Text(V(0, FLOOR + 27, -32), "THE FOREST AWAKENS!", GREEN, 54, 1.8)
		end
		roar = math.max(roar, 0.8)
		pulse -= dt
		if pulse <= 0 then
			pulse = 0.26
			stage += 1
			FX.Ring(V(0, FLOOR + 0.5, -33), 3, 36, stage % 2 == 0 and WHITE or GREEN, 0.6)
			FX.Burst(eyes + V(0, -4, 3), "spark", 20, WHITE, GREEN, 50, 2.2, 0.8)
			FX.Shake(1.4)
		end
		local k = smooth((t - 1) / (seconds - 1))
		CameraRig.Look(V(9 - k * 9, FLOOR + 2 + k * k * 20, -19 + k * 27), V(0, FLOOR + 12 - k * 5, -35 + k * 12), 64 + k * 4, -8 + k * 8)
	end)
end

------------------------------------------------------------------ rune shield
local rune: { ball: BasePart, rings: { BasePart }, hit: number }? = nil
local RUNE_AT = V(0, FLOOR + 10, -35)
local function showRune(on: boolean)
	if on and not rune and folder then
		local ball = FX.Ball(RUNE_AT, 27, GREEN, 0.2, Enum.Material.ForceField)
		local rings = {}
		for i = 1, 3 do
			rings[i] = FX.Mesh(i == 2 and "FX_Swirl" or "FX_Ring", CFrame.new(RUNE_AT), V(10, 4, 10), i == 2 and WHITE or GREEN, 0.25)
		end
		ball.Parent = folder
		for _, p in rings do
			p.Parent = folder
		end
		rune = { ball = ball, rings = rings, hit = 0 }
	elseif rune and not on then
		rune.ball:Destroy()
		for _, p in rune.rings do
			p:Destroy()
		end
		rune = nil
	end
end
local function poseRune(dt: number)
	local s = rune
	if not s then
		return
	end
	local t = os.clock()
	s.hit = math.max(0, s.hit - dt * 5)
	s.ball.Color = GREEN:Lerp(WHITE, s.hit)
	s.ball.Size = V(27, 27, 27) * (1 + sin(t * 2) * 0.01 + s.hit * 0.05)
	for i, p in s.rings do -- a seal standing in front of him, turning
		p.CFrame = CFrame.new(RUNE_AT + V(0, 0, 12.5 + i * 0.4)) * A(math.pi / 2, 0, 0) * A(0, t * (i == 2 and -1.3 or 0.6 * i), 0)
	end
end

------------------------------------------------------------------ what a spell does to a shield
type Curse = { parts: { BasePart }, kind: string, bar: BasePart?, untilT: number }
local curses: { [number]: Curse } = {}
local function shieldOf(userId: number): BasePart?
	if userId == Players.LocalPlayer.UserId then
		local mine = FX.Folder:FindFirstChild("LocalPaddle")
		if mine and mine:IsA("Model") then
			return mine.PrimaryPart
		end
	end
	local arena = folder and folder.Parent
	local effects = arena and arena:FindFirstChild("Effects")
	return effects and effects:FindFirstChild("EnergyPaddle_" .. userId) :: BasePart?
end
local function lift(userId: number)
	local c = curses[userId]
	if c then
		curses[userId] = nil
		for _, p in c.parts do
			FX.Fade(p, 0.25)
		end
	end
end
local function lay(userId: number, kind: string, seconds: number)
	lift(userId)
	local parts = {}
	if kind == "vines" then
		for i = 1, 7 do
			parts[i] = FX.Mesh("FX_Ring", CFrame.new(0, -90, 0), V(2, 9, 2), i % 2 == 0 and hex("8BE04A") or hex("3E8A34"), 0)
		end
	else
		for i = 1, 2 do -- two arrowheads that point the wrong way round
			parts[i] = FX.Mesh("FX_Star", CFrame.new(0, -90, 0), V(1.3, 1, 1.3), i == 1 and hex("FF6A5E") or WHITE, 0)
		end
	end
	curses[userId] = { parts = parts, kind = kind, untilT = StageKit.Now + seconds }
end
local function poseCurses()
	local t = os.clock()
	for id, c in curses do
		local bar = shieldOf(id)
		if not bar or StageKit.Now >= c.untilT then
			lift(id)
			continue
		end
		local at, half = bar.Position, bar.Size.X / 2
		if c.kind == "vines" then
			for i, p in c.parts do
				p.CFrame = CFrame.new(at.X + (i - 4) / 3 * (half - 0.6), at.Y, at.Z) * A(0, 0, math.pi / 2 + (i % 2 == 0 and 0.35 or -0.35)) * A(0, t * 1.5 + i, 0)
			end
		else
			local swing = sin(t * 5) * half
			c.parts[1].CFrame = CFrame.new(at.X + swing, at.Y + 2.4, at.Z) * A(0, t * 4, 0)
			c.parts[2].CFrame = CFrame.new(at.X - swing, at.Y + 2.4, at.Z) * A(0, -t * 4, 0)
		end
	end
end

------------------------------------------------------------------ gates
local GATE_TINT = { hex("5CFF9E"), hex("5CE6FF") }
local gates: { { at: Vector3, parts: { BasePart } } } = {}
local function closeGates()
	for _, g in gates do
		for _, p in g.parts do
			FX.Fade(p, 0.35, { Size = p.Size * V(0.1, 1, 0.1) })
		end
	end
	table.clear(gates)
end
local function openGates(spots: { { x: number, z: number } }, r: number, seconds: number)
	closeGates()
	for i, s in spots do
		local at = V(s.x, FLOOR + 0.5, s.z)
		local pool = FX.Mesh("FX_Swirl", CFrame.new(at), V(r, 0.5, r), GATE_TINT[i], 0.1)
		local dark = FX.Box(CFrame.new(at - V(0, 0.2, 0)) * A(0, 0, math.pi / 2), V(0.1, r * 1.9, r * 1.9), hex("0B2018"), 0.15)
		dark.Shape, dark.Material = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic
		gates[i] = { at = at, parts = { pool, FX.Mesh("FX_Ring", CFrame.new(at + V(0, 0.2, 0)), V(r, 7, r), WHITE, 0), dark } }
		FX.Ring(at, 1, r * 2, GATE_TINT[i], 0.5)
	end
	FX.Sound("void", 1.3, 1)
	local mine = gates[1]
	StageKit.Run(seconds, nil, function()
		if gates[1] == mine then
			closeGates()
		end
	end)
end
local function poseGates()
	local t = os.clock()
	for i, g in gates do
		g.parts[1].CFrame = CFrame.new(g.at) * A(0, t * (i == 1 and 3 or -3), 0)
	end
end

------------------------------------------------------------------ roots
-- Thorns burst out of these strips { left, right } between z0 and z1, and sink back.
local function roots(strips: { { number } }, z0: number, z1: number, gap: number)
	local spikes = {}
	for _, s in strips do
		local lanes = math.max(2, math.floor((s[2] - s[1]) / 4.5 + 0.5))
		local w = (s[2] - s[1]) / lanes
		for z = z0, z1, gap do
			for i = 1, lanes do
				local side = i * 2 > lanes and 1 or -1
				local h = FX.Rng:NextNumber(5, 9)
				local p = FX.Mesh("IceSpike", CFrame.new(0, -90, 0), 1, FX.Rng:NextNumber() < 0.4 and DEEP or BARK, 0)
				p.Material, p.Size = Enum.Material.Wood, V(2, h, 1.8)
				local x = s[1] + (i - 0.5) * w + FX.Rng:NextNumber(-w / 4, w / 4)
				table.insert(spikes, { p = p, h = h, cf = CFrame.new(x, FLOOR, z + FX.Rng:NextNumber(-1, 1)) * A(FX.Rng:NextNumber(-0.35, 0.35), 0, -side * FX.Rng:NextNumber(0, 0.4)) })
			end
		end
		FX.Puffs(V((s[1] + s[2]) / 2, FLOOR + 1, PADDLE_Z - 2), 8, 9, 2, hex("6E7A64"), 0.7, 4)
	end
	FX.Sound("rock", 0.7, 1.4)
	FX.Sound("thump", 0.7, 1.2)
	FX.Shake(1.6)
	StageKit.Run(0.85, function(k)
		local out = math.min(1, k / 0.12) * (1 - smooth((k - 0.6) / 0.4))
		for _, s in spikes do
			s.p.CFrame = s.cf * CFrame.new(0, s.h * (out * 0.96 - 0.5), 0)
			if k >= 1 then
				s.p:Destroy()
			end
		end
	end)
end

------------------------------------------------------------------ what the server tells
local WARN: { [string]: (any) -> () } = {
	Bolts = function(d)
		play("bolts", d.Charge)
		for i, x in d.Spots do
			StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, d.Duration, GREEN)
			local seal = FX.Mesh("FX_Swirl", CFrame.new(0, FLOOR + 9, -27) * A(math.pi / 2, 0, 0), V(0.2, 1, 0.2), GREEN, 0.1)
			local full = seal.Size * 10
			local side = (i - (#d.Spots + 1) / 2) * 6
			StageKit.Run(d.Charge, function(k)
				seal.Size = full * V(0.1 + 0.9 * k, 1, 0.1 + 0.9 * k)
				seal.CFrame = CFrame.new(side, FLOOR + 9, -26) * A(math.pi / 2, 0, 0) * A(0, k * 8, 0)
				if k >= 1 then
					seal:Destroy()
				end
			end, i == 1 and function()
				FX.Sound("energyBlast", 1.2, 0.8)
			end or nil)
		end
		FX.Sound("charge", 1.3, 0.6, d.Charge)
	end,
	BoltFan = function(d)
		play("fan", d.Duration, d.Spots[1] < 0 and -1 or 1)
		for i, x in d.Spots do
			local lands = d.Duration + (i - 1) * d.Step
			StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, lands, GREEN)
			StageKit.Run(lands - 0.45, nil, function()
				if not folder then
					return
				end
				local from, to = hands.R.Position, V(x, FLOOR + 2, PADDLE_Z)
				local bolt = FX.Mesh("FX_Slash", CFrame.new(from), V(5, 6, 5), GREEN, 0)
				FX.Star(CFrame.new(from), 4, WHITE, 0.2)
				FX.Sound("energyBlast", 1.1 + i * 0.07, 0.6)
				StageKit.Run(0.45, function(k)
					local at = from:Lerp(to, k) + V(0, sin(k * math.pi) * 5, 0)
					bolt.CFrame = CFrame.lookAt(at, to + V(0, 0, 0.1)) * FX.FLIP
					if k < 1 then
						FX.Fade(FX.Ball(at, 2.4, GREEN, 0.3), 0.22, { Size = Vector3.one * 0.2 })
					else
						bolt:Destroy()
					end
				end, function()
					FX.Ring(V(x, FLOOR + 0.4, PADDLE_Z), 1, d.Width * 0.9, GREEN, 0.4)
					FX.Burst(to, "spark", 14, WHITE, GREEN, 26, 1.5, 0.4)
					FX.Sound("land", 1, 0.7)
					FX.Shake(0.7)
				end)
			end)
		end
		FX.Text(V(d.Spots[1], FLOOR + 6, PADDLE_Z - 8), "!", GREEN, 60, 0.8)
		FX.Sound("charge", 1.1, 0.8, d.Duration)
	end,
	Cage = function(d)
		play("cage", d.Duration)
		local wall = GameConfig.ARENA_WIDTH / 2
		StageKit.Zone(-wall, d.Left, LINE0, LINE1, d.Duration, GREEN)
		StageKit.Zone(d.Right, wall, LINE0, LINE1, d.Duration, GREEN)
		FX.Sound("charge", 0.8, 0.9, d.Duration)
		StageKit.Run(d.Duration, nil, function()
			if folder then
				roots({ { -wall, d.Left }, { d.Right, wall } }, LINE0 + 1, LINE1 - 1, 5)
			end
		end)
	end,
	Thorns = function(d)
		play("thorns", d.Duration)
		StageKit.Zone(d.CenterX - d.Width / 2, d.CenterX + d.Width / 2, d.StartZ + 9, LINE1, d.Duration, hex("FF2A3C"))
		FX.Text(V(d.CenterX, FLOOR + 6, PADDLE_Z - 8), "!", hex("FF2A3C"), 60, 0.8)
		FX.Sound("charge", 0.7, 0.9, d.Duration)
		StageKit.Run(d.Duration, nil, function()
			if folder then
				roots({ { d.CenterX - d.Width / 2, d.CenterX + d.Width / 2 } }, d.StartZ + 11, LINE1 - 1, 4.5)
			end
		end)
	end,
	Props = function(d)
		if act == "" or StageKit.Now - actAt > actLen + 0.6 then -- an attack of his keeps its own gesture
			play("call", d.Duration)
		end
		StageProps.Call(d, "rise", d.Side)
	end,
	Gates = function(d)
		play("gates", d.Duration)
		for i, s in d.Spots do
			StageKit.Spot(s.x, s.z, d.Radius, d.Duration, GATE_TINT[i])
		end
		FX.Sound("charge", 0.9, 0.7, d.Duration)
		StageKit.Run(d.Duration, nil, function()
			if folder then
				openGates(d.Spots, d.Radius, d.Time)
			end
		end)
	end,
}

local function mine(d: any): boolean
	return d.UserId == Players.LocalPlayer.UserId
end
local ON: { [string]: (any) -> () } = {
	BossHit = function()
		hurt = 1
	end,
	RuneShield = function(d)
		showRune(true)
		roar = math.max(roar, 0.8)
		FX.Ring(V(0, FLOOR + 0.5, -30), 3, 26, GREEN, 0.7)
		FX.Text(RUNE_AT + V(0, 12, 6), `LEVEL {d.Level}`, GREEN, 50, 1.6)
		FX.Sound("chime", 0.8, 1.2)
	end,
	RuneHit = function()
		if rune then
			rune.hit = 1
		end
		FX.Sound("iceCrack", 1.3, 0.5)
	end,
	RuneBreak = function()
		showRune(false)
		FX.Ring(CFrame.new(RUNE_AT + V(0, 0, 12)) * A(math.pi / 2, 0, 0), 4, 22, GREEN, 0.6, "FX_Ring")
		FX.Burst(RUNE_AT + V(0, 0, 10), "spark", 60, WHITE, GREEN, 60, 2.4, 0.8)
		FX.Text(RUNE_AT + V(0, 12, 6), "RUNE SHIELD BROKEN!", WHITE, 46, 1.2)
		FX.Sound("iceCrack", 0.7, 1.3)
		FX.Shake(1.2)
	end,
	GatePass = function(d)
		for i, g in gates do
			FX.Ring(g.at, 1, 9, GATE_TINT[i], 0.4)
			FX.Burst(g.at + V(0, 2, 0), "spark", i == d.From and 8 or 22, WHITE, GATE_TINT[i], 26, 1.4, 0.5)
		end
		FX.Sound("void", 1.5, 1)
	end,
	Mirrored = function(d)
		lay(d.UserId, "mirror", d.Duration)
		FX.Text(d.Position + V(0, 5, 0), "CONTROLS REVERSED!", hex("FF6A5E"), 38, 1.3)
		FX.Sound("chime", 1.5, 1)
		if mine(d) then
			FX.Flash(hex("8C2430"), 0.3, 0.35)
		end
	end,
	Tied = function(d)
		lay(d.UserId, "vines", d.Duration)
		FX.Text(d.Position + V(0, 5, 0), mine(d) and "DASH TO BREAK FREE!" or "ROOTED!", hex("8BE04A"), 38, 1.3)
		FX.Sound("wind", 0.7, 1)
	end,
	VinesTorn = function(d)
		lift(d.UserId)
		FX.Burst(d.Position, "spark", 26, WHITE, hex("8BE04A"), 34, 1.6, 0.5)
		FX.Sound("slash", 1.2, 1)
	end,
	Drained = function(d)
		FX.Text(d.Position + V(0, 5, 0), `ENERGY -{d.Amount}`, hex("D07BFF"), 34, 1)
		FX.Burst(d.Position, "spark", 20, WHITE, hex("D07BFF"), 26, 1.4, 0.6)
		FX.Sound("void", 1.1, 0.8)
	end,
}

------------------------------------------------------------------ coming and going
function Stage3.Enter(arena: Instance)
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Stage3Cast"
	f.Parent = arena
	folder = f
	hurt, roar, enraged, act, rage, drift = 0, 0, false, "", 0, 0
	for s in glows do
		glows[s] = 0
		hands[s] = FX.Ball(V(0, -90, 0), 1, GREEN, 1)
		hands[s].Parent = f
	end
	Helpers.Enter(f)
	StageProps.Enter(f, arena:WaitForChild("Blocks"))
	boss = Rig.new("Verdan", BOSS_JOINTS, f, 1)
	boss.joints.Eyes.part.Material = Enum.Material.Neon
	local line = Instance.new("Highlight")
	line.FillTransparency, line.FillColor, line.OutlineColor = 1, WHITE, hex("06140C")
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = boss.model

	local flames: { { part: BasePart, size: Vector3, cf: CFrame } } = {} -- the green fire of the hall
	local scene = arena:FindFirstChild("Stage3")
	for _, d in scene and scene:GetDescendants() or {} do
		if d.Name == "Fire" and d:IsA("BasePart") then
			table.insert(flames, { part = d, size = d.Size, cf = d.CFrame })
		end
	end

	conns = {
		RunService.RenderStepped:Connect(function(dt)
			local step = StageKit.Advance(dt)
			poseBoss(step)
			poseRune(step)
			poseCurses()
			poseGates()
			line.FillTransparency = 1 - math.min(0.5, hurt * 0.5)
			local t = os.clock()
			for i, fl in flames do
				local n = 1 + sin(t * 9 + i * 1.7) * 0.12 + sin(t * 5.3 + i) * 0.1
				fl.part.Size = fl.size * V(1, n * (enraged and 1.35 or 1), 1)
				fl.part.CFrame = fl.cf * A(0, t * 2 + i, 0)
			end
			Helpers.Step(step)
			StageProps.Step()
		end),
		(Remotes.BossAttackWarning :: RemoteEvent).OnClientEvent:Connect(function(d: any)
			local fn = LobbyShow.InMatch and type(d) == "table" and WARN[d.Type]
			if fn then
				fn(d)
			end
		end),
		(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
			local fn = LobbyShow.InMatch and (ON[kind] or Helpers.On[kind])
			if fn then
				fn(type(d) == "table" and d or {})
			end
		end),
		(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
			if not LobbyShow.InMatch then
				return
			end
			if type(d) == "table" and d.Boss == "Verdan" then
				wakeUp(d.Duration)
			elseif type(d) == "table" and d.Helper then
				play("call", 0.7)
				Helpers.Scene(d)
			end
		end),
	}
end

function Stage3.Leave()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	StageKit.Clear()
	closeGates()
	for id in curses do
		lift(id)
	end
	showRune(false)
	Helpers.Leave()
	StageProps.Leave()
	boss = nil
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Stage3
