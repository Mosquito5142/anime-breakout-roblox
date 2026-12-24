--!strict
-- LV3 on screen: Verdan, his book, bolts, thorns, gates and rune shield, the three witches and what their spells do
-- to a shield. The server (Server/Verdan) decides who is hit; this only shows it, on a clock that waits through
-- cutscenes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local FX = require(script.Parent:WaitForChild("FX"))
local Rig = require(script.Parent:WaitForChild("Rig"))
local StageKit = require(script.Parent:WaitForChild("StageKit"))

local FLOOR, PADDLE_Z = GameConfig.ARENA_ORIGIN.Y, GameConfig.PADDLE_Z
local V, A, rad, sin, hex = Vector3.new, CFrame.Angles, math.rad, math.sin, Color3.fromHex
local WHITE, GREEN, DEEP, BARK = Color3.new(1, 1, 1), hex("5CFF9E"), hex("1E8A52"), hex("2F4A2A")
local HOME = CFrame.new(0, FLOOR, -36) * A(0, math.pi, 0)
local TURN = A(0, math.pi, 0) -- everybody faces the players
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
local act, actAt, actLen = "", -9, 1

local function play(name: string, len: number)
	act, actAt, actLen = name, StageKit.Now, len
end

local function poseBoss(dt: number)
	local t = os.clock()
	hurt = math.max(0, hurt - dt * 5)
	roar = math.max(0, roar - dt)
	local r = clamp01(roar)
	local b = sin(t * 1.4)
	local since = StageKit.Now - actAt
	local up = act ~= "" and smooth(since / (actLen * 0.6)) * (1 - smooth((since - actLen - 0.15) / 0.45)) or 0
	local loose = act ~= "" and since > actLen and 1 - clamp01((since - actLen) / 0.2) or 0 -- the moment it goes off
	local right, left, spread, bow = 0, 0, 0, 0
	if act == "bolts" then
		right, spread = 85 * up - 30 * loose, 12 * up
	elseif act == "thorns" then
		right, left, bow = 120 * up - 100 * loose, 120 * up - 100 * loose, -8 * up + 26 * loose
	elseif act == "gates" then
		right, left, spread = 45 * up, 45 * up, 50 * up
	elseif act == "call" then
		left, spread = 110 * up, 16 * up
	end
	local head = A(rad(-b * 1.6 + r * 20 + bow * 0.5), rad(sin(t * 0.6) * 7), rad(sin(t * 0.9) * 3))
	local page = (act == "bolts" or act == "gates") and up or 0
	boss:Pose(HOME * CFrame.new(sin(t * 47) * 0.12 * r, 1.1 + b * 0.5, hurt * 0.8), {
		Body = A(rad(hurt * 4), rad(sin(t * 0.7) * 2), 0),
		Torso = A(rad(b * 0.8 + hurt * 5 - r * 8 - bow), rad(sin(t * 0.7) * 2.5), 0),
		Cape = A(rad(-6 - sin(t * 1.3) * 4 - up * 10), 0, rad(sin(t * 0.9) * 2)),
		Head = head, Eyes = head,
		UpperR = A(rad(b * 2 + right + r * 30), 0, rad(6 + b * 1.5 + spread + r * 30)),
		UpperL = A(rad(-b * 2 + left + r * 30), 0, rad(-6 - b * 1.5 - spread - r * 30)),
		ForeR = A(rad(b * 3 + right * 0.2), 0, 0), ForeL = A(rad(-b * 3 + left * 0.2), 0, 0),
		Book = CFrame.new(-page * 0.6, sin(t * 1.9) * 0.5 + page * 1.6, -page * 2) * A(rad(sin(t * 1.2) * 5), rad(sin(t * 0.8) * 9), rad(sin(t * 1.5) * 5)),
	})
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

------------------------------------------------------------------ witches
type Actor = { kind: string, block: BasePart, rig: any, born: number, act: string, actAt: number, actLen: number, at: Vector3, hitAt: number }
local actors: { [BasePart]: Actor } = {}
local WITCH: { [string]: { joints: { string }, color: Color3 } } = {
	Carmine = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, color = hex("FF6A5E") },
	Mauve = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL", "Lamp", "WingR", "WingL" }, color = hex("D07BFF") },
	Fern = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL", "Seed" }, color = hex("8BE04A") },
}

local function watch(child: Instance)
	local kind = child:GetAttribute("Actor")
	local w = type(kind) == "string" and WITCH[kind]
	if not w or not child:IsA("BasePart") or not folder then
		return
	end
	local actor: Actor = { kind = kind :: string, block = child, rig = Rig.new(kind :: string, w.joints, folder, 1), born = StageKit.Now, act = "", actAt = -9, actLen = 1, at = child.Position, hitAt = -9 }
	for _, glow in { "Eyes", "Lamp", "Seed" } do
		local j = actor.rig.joints[glow]
		if j then
			j.part.Material = Enum.Material.Neon
		end
	end
	local at = V(child.Position.X, FLOOR, child.Position.Z)
	StageKit.Bar(child, kind :: string, 9.4, w.color)
	FX.Ring(at + V(0, 0.4, 0), 1, 8, w.color, 0.5)
	FX.Puffs(at + V(0, 1, 0), 7, 7, 2, w.color:Lerp(hex("241C30"), 0.7), 0.7, 5)
	FX.Text(at + V(0, 16, 0), string.upper(kind :: string) .. "!", w.color, 34, 1.1)
	FX.Sound("void", 1.2, 0.7)
	child:GetAttributeChangedSignal("HP"):Connect(function()
		actor.hitAt = StageKit.Now
	end)
	actors[child] = actor
end

local function drop(a: Actor)
	actors[a.block] = nil
	a.rig:Destroy()
	local color = WITCH[a.kind].color
	FX.Puffs(a.at, 9, 8, 2.4, color:Lerp(hex("241C30"), 0.6), 0.8, 6)
	FX.Burst(a.at + V(0, 4, 0), "spark", 24, WHITE, color, 32, 1.6, 0.7)
	FX.Sound("void", 0.8, 0.9)
end

local function poseActor(a: Actor)
	local now = StageKit.Now
	local rise = smooth((now - a.born) / 0.35)
	a.at = a.block.Position
	local x, z = a.at.X, a.at.Z
	local shake = clamp01(1 - (now - a.hitAt) / 0.25)
	local t = os.clock() + x -- not in step with each other
	local b = sin(t * 2)
	local since = now - a.actAt
	local up = a.act ~= "" and smooth(since / (a.actLen * 0.6)) * (1 - smooth((since - a.actLen - 0.15) / 0.4)) or 0
	local throw = a.act ~= "" and since > a.actLen and 1 - clamp01((since - a.actLen) / 0.3) or 0
	local float = a.kind == "Mauve" and 0.9 + b * 0.35 or 0
	local root = CFrame.new(x, FLOOR + float - 13 * (1 - rise), z) * TURN * CFrame.new(0, 0, shake * 0.8) * A(rad(shake * 8), 0, 0)
	local head = A(rad(-b * 1.5 - up * 6), rad(sin(t * 0.7) * 8), rad(sin(t * 0.6) * 5))
	local turns: { [string]: CFrame } = {
		Body = A(rad(b * 0.6 - up * 5 + throw * 14), rad(sin(t * 0.9) * 4), 0),
		Head = head, Eyes = head,
		ArmR = A(rad(b * 2 + 42 * up - 34 * throw), rad(a.kind == "Carmine" and sin(since * 9) * 14 * up or 0), rad(8 * up)),
		ArmL = A(rad(-b * 2 + 60 * up - 30 * throw), 0, rad(-14 * up)),
	}
	if a.kind == "Mauve" then
		local flap = sin(t * (6 + 10 * up)) * (14 + 14 * up)
		turns.WingR, turns.WingL = A(0, rad(flap), 0), A(0, rad(-flap), 0)
		turns.Lamp = A(rad(sin(t * 1.7) * 10), 0, rad(sin(t * 1.3) * 12))
	end
	a.rig:Pose(root, turns)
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
	Thorns = function(d)
		play("thorns", d.Duration)
		StageKit.Zone(d.CenterX - d.Width / 2, d.CenterX + d.Width / 2, d.StartZ + 9, LINE1, d.Duration, hex("FF2A3C"))
		FX.Text(V(d.CenterX, FLOOR + 6, PADDLE_Z - 8), "!", hex("FF2A3C"), 60, 0.8)
		FX.Sound("charge", 0.7, 0.9, d.Duration)
		StageKit.Run(d.Duration, nil, function()
			if not folder then
				return
			end
			local spikes = {}
			for z = d.StartZ + 11, LINE1 - 1, 4.5 do
				for _, side in { -1, 1 } do
					local h = FX.Rng:NextNumber(5, 9)
					local p = FX.Mesh("IceSpike", CFrame.new(0, -90, 0), 1, FX.Rng:NextNumber() < 0.4 and DEEP or BARK, 0)
					p.Material, p.Size = Enum.Material.Wood, V(2, h, 1.8)
					table.insert(spikes, { p = p, h = h, cf = CFrame.new(d.CenterX + side * FX.Rng:NextNumber(0.6, d.Width / 2 - 1), FLOOR, z) * A(FX.Rng:NextNumber(-0.35, 0.35), 0, -side * FX.Rng:NextNumber(0, 0.45)) })
				end
			end
			FX.Puffs(V(d.CenterX, FLOOR + 1, PADDLE_Z - 2), 8, 9, 2, hex("6E7A64"), 0.7, 4)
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
		end)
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
	Snap = function(d)
		play("call", 0.7)
		FX.Sound("chime", 0.7, 0.9)
		for _, s in d.Spots do
			StageKit.Spot(s[1], s[2], 5, d.Duration, GREEN)
		end
	end,
}

local function mine(d: any): boolean
	return d.UserId == Players.LocalPlayer.UserId
end
local ON: { [string]: (any) -> () } = {
	BossHit = function()
		hurt = 1
	end,
	BossPhase2 = function()
		enraged, roar = true, 1.8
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
		FX.Text(RUNE_AT + V(0, 12, 6), "RUNE BROKEN!", WHITE, 46, 1.2)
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
	HelperAct = function(d)
		local a = typeof(d.Part) == "Instance" and actors[d.Part]
		if not a then
			return
		end
		local cfg = GameConfig.Boss.Verdan
		local color = WITCH[a.kind].color
		a.act, a.actAt, a.actLen = d.Act, StageKit.Now, d.Duration
		for _, x in d.Marks or {} do
			local flight = (PADDLE_Z - a.at.Z - 4) / cfg.SpellSpeed -- the spell still has to get there
			StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, d.Duration + flight, color)
		end
		local seal = FX.Mesh("FX_Swirl", CFrame.new(a.at.X, FLOOR + 0.5, a.at.Z), V(5, 0.4, 5), color, 0.2)
		FX.Sound("charge", 1.4, 0.5, d.Duration)
		StageKit.Run(d.Duration, function(k)
			seal.CFrame = CFrame.new(a.at.X, FLOOR + 0.5, a.at.Z) * A(0, k * 7, 0)
			if k >= 1 then
				seal:Destroy()
			end
		end, function()
			if actors[d.Part] then
				FX.Star(CFrame.new(a.at.X, FLOOR + 6, a.at.Z + 4), 4, color, 0.3)
				FX.Sound(d.Act == "ghosts" and "void" or "energyBlast", 1.4, 0.7)
			end
		end)
	end,
	Mirrored = function(d)
		lay(d.UserId, "mirror", d.Duration)
		FX.Text(d.Position + V(0, 5, 0), "LEFT IS RIGHT!", WITCH.Carmine.color, 38, 1.3)
		FX.Sound("chime", 1.5, 1)
		if mine(d) then
			FX.Flash(hex("8C2430"), 0.3, 0.35)
		end
	end,
	Tied = function(d)
		lay(d.UserId, "vines", d.Duration)
		FX.Text(d.Position + V(0, 5, 0), mine(d) and "DASH TO BREAK FREE!" or "TIED!", WITCH.Fern.color, 38, 1.3)
		FX.Sound("wind", 0.7, 1)
	end,
	VinesTorn = function(d)
		lift(d.UserId)
		FX.Burst(d.Position, "spark", 26, WHITE, WITCH.Fern.color, 34, 1.6, 0.5)
		FX.Sound("slash", 1.2, 1)
	end,
	Drained = function(d)
		FX.Text(d.Position + V(0, 5, 0), `-{d.Amount} ENERGY`, WITCH.Mauve.color, 34, 1)
		FX.Burst(d.Position, "spark", 20, WHITE, WITCH.Mauve.color, 26, 1.4, 0.6)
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
	hurt, roar, enraged, act = 0, 0, false, ""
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

	local blocks = arena:WaitForChild("Blocks")
	for _, b in blocks:GetChildren() do
		watch(b)
	end
	conns = {
		blocks.ChildAdded:Connect(watch),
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
			for block, a in actors do
				if block.Parent then
					poseActor(a)
				else
					drop(a)
				end
			end
		end),
		(Remotes.BossAttackWarning :: RemoteEvent).OnClientEvent:Connect(function(d: any)
			local fn = type(d) == "table" and WARN[d.Type]
			if fn then
				fn(d)
			end
		end),
		(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
			local fn = ON[kind]
			if fn then
				fn(type(d) == "table" and d or {})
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
	table.clear(actors)
	boss = nil
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Stage3
