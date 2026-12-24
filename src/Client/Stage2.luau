--!strict
-- LV2 on screen: Shirogane and his growing arms, Utsuro, Yukihana, Dondoro, the ice, and every warning.
-- The server (Server/Shirogane) decides who is hit; this only shows it, on a clock that waits through cutscenes.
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
local WHITE, RED, ICE = Color3.new(1, 1, 1), hex("C2183A"), hex("9FE6FF")
local HOME = CFrame.new(0, FLOOR, -36) * A(0, math.pi, 0)
local TURN = A(0, math.pi, 0) -- everybody faces the players
local LINE0, LINE1 = PADDLE_Z - 7, PADDLE_Z + 6 -- how much street a warning on the players' line covers

local Stage2 = {}
local folder: Folder? = nil
local conns: { RBXScriptConnection } = {}

local function clamp01(k: number): number
	return math.clamp(k, 0, 1)
end
local function smooth(k: number): number
	k = clamp01(k)
	return k * k * (3 - 2 * k)
end

------------------------------------------------------------------ Shirogane
local BOSS_JOINTS = { "Legs", "Torso", "Tails", "Head", "Eyes", "Braid", "Hat", "UpperR", "ForeR", "BeastR", "UpperL", "ForeL", "BeastL" }
local boss: any = nil
local enraged, hurt, sink, roar = false, 0, 0, 0
local snapAt = -9
-- by the side of the street it is on; his right hand is on the players' left
type Arm = { mesh: string, act: string, t: number, len: number, x: number, x2: number, time: number, hit: boolean }
local arms: { [number]: Arm } = {}
local function shoulder(side: number, torso: CFrame): Vector3
	return torso * V(-side * 3.3, 11.4, 0)
end
local function strike(side: number, act: string, len: number, x: number, x2: number?, time: number?)
	local arm = arms[side]
	arm.act, arm.t, arm.len, arm.x, arm.x2, arm.time, arm.hit = act, 0, len, x, x2 or x, time or 0, false
end

local function impact(at: Vector3, size: number)
	FX.Ring(V(at.X, FLOOR + 0.4, at.Z), 2, size, WHITE, 0.45)
	FX.Ring(V(at.X, FLOOR + 0.6, at.Z), 1, size * 0.7, RED, 0.5)
	FX.Puffs(V(at.X, FLOOR + 1, at.Z), 8, size, 2.2, hex("8C8494"), 0.7, 4)
	FX.Sound("thump", 0.7, 1.4)
	FX.Sound("rock", 0.8, 1)
	FX.Shake(1.5)
end

-- Where the hand of a striking arm is, how thick the arm has grown, and how clear it is to see through.
local function hand(side: number, arm: Arm, from: Vector3): (Vector3, number, number)
	local t, len = arm.t, arm.len
	local rest = from + V(side * 4, -10, 5)
	local back = 0.4 -- seconds the arm takes to come home
	local grow = smooth(t / (len * 0.45))
	if arm.act == "slam" then
		local high = from + V(side * 5 + sin(t * 34) * 0.4, 24, 9)
		local low = V(arm.x, FLOOR + 2, PADDLE_Z - 1)
		if t < len - 0.13 then
			return rest:Lerp(high, grow), 0.8 + 0.6 * grow, 0
		end
		local k = clamp01((t - len + 0.13) / 0.13)
		local over = high:Lerp(low, k * k) + V(0, sin(k * math.pi) * 14, 0)
		local gone = smooth((t - len - 0.18) / back)
		return gone > 0 and low:Lerp(rest, gone) or over, 1.4 - 0.5 * gone, k >= 1 and 0.35 * (1 - gone) or 0.15
	elseif arm.act == "sweep" then
		local ready = V(arm.x + side * 6, FLOOR + 9 + sin(t * 30) * 0.4, PADDLE_Z - 14)
		if t < len then
			local low = smooth((t - len + 0.25) / 0.25)
			return rest:Lerp(ready:Lerp(V(arm.x + side * 3, FLOOR + 3, PADDLE_Z - 1), low), grow), 0.8 + 0.4 * grow, 0.1
		end
		local k = clamp01((t - len) / arm.time)
		local at = V(arm.x + (arm.x2 - arm.x) * k, FLOOR + 3, PADDLE_Z - 1)
		local gone = smooth((t - len - arm.time) / back)
		return at:Lerp(rest, gone), 1.2 - 0.3 * gone, 0.35 * (1 - gone)
	end
	-- lance: drawn back like a bowstring, then straight down the lane
	local drawn = from + V(side * 7, -3 + sin(t * 40) * 0.3, -7)
	local far = V(arm.x, FLOOR + 3, PADDLE_Z + 5)
	if t < len - 0.08 then
		return rest:Lerp(drawn, grow), 0.8 + 0.3 * grow, 0
	end
	local k = clamp01((t - len + 0.08) / 0.08)
	local gone = smooth((t - len - 0.15) / back)
	return gone > 0 and far:Lerp(rest, gone) or drawn:Lerp(far, k), 1.1 - 0.2 * gone, k >= 1 and 0.3 * (1 - gone) or 0
end

local TIP = V(7.4, 1.4, -5.2) -- the knuckles of the grown right hand, as modelled
local function poseBoss(dt: number)
	local t = os.clock()
	hurt = math.max(0, hurt - dt * 5)
	roar = math.max(0, roar - dt)
	local b = sin(t * 1.6)
	local r = clamp01(roar) * (roar > 0 and 1 or 0)
	local lean = 0
	for side, arm in arms do
		if arm.act ~= "" then
			lean += side * math.min(1, arm.t / arm.len)
		end
	end
	local torso = A(rad(b * 0.8 + hurt * 5 - r * 8), rad(sin(t * 0.7) * 2.5 - lean * 7), rad(lean * -4))
	local snap = t - snapAt < 0.9 and sin(math.min(1, (t - snapAt) / 0.9) * math.pi) or 0
	local turns = {
		Torso = torso,
		Head = A(rad(-b * 1.6 + r * 24), rad(sin(t * 0.6) * 8 + lean * 10), rad(sin(t * 0.9) * 2)),
		Eyes = A(rad(-b * 1.6 + r * 24), rad(sin(t * 0.6) * 8 + lean * 10), rad(sin(t * 0.9) * 2)),
		Braid = A(rad(sin(t * 1.3) * 4 - 3), 0, rad(sin(t * 0.9) * 6)),
		Tails = A(rad(sin(t * 1.5) * 3 - 3), 0, rad(sin(t * 1.1) * 2)),
		UpperR = A(rad(b * 2 + snap * 95), 0, rad(b * 1.5 + snap * 14)), UpperL = A(rad(-b * 2), 0, rad(-b * 1.5)),
		ForeR = A(rad(snap * 35), 0, 0), ForeL = A(rad(b * 2), 0, 0),
		BeastR = A(rad(b * 3 + r * 40 + snap * 60), 0, rad(b * 2 + r * 18)), BeastL = A(rad(-b * 3 + r * 40), 0, rad(-b * 2 - r * 18)),
	}
	local frames = boss:Pose(HOME * CFrame.new(sin(t * 47) * 0.12 * r, b * 0.12 - sink, hurt * 0.8), turns)
	for side, arm in arms do
		local striking = arm.act ~= ""
		local grown = striking or enraged
		local beast, part = "Beast" .. arm.mesh, boss.joints["Beast" .. arm.mesh].part
		local clear = 0
		if striking then
			arm.t += dt
			local from = shoulder(side, frames.Torso)
			local to, thick, see = hand(side, arm, from)
			clear = see
			boss:Reach(beast, from, to, TIP * V(arm.mesh == "R" and 1 or -1, 1, 1), thick)
			if not arm.hit and arm.t >= arm.len then
				arm.hit = true
				if arm.act == "slam" then
					impact(to, 9)
				elseif arm.act == "sweep" then
					FX.Sound("wind", 0.7, 1.3)
					FX.Shake(1)
				else
					impact(V(arm.x, FLOOR, PADDLE_Z), 7)
					FX.Sound("cleave", 0.8, 1.2)
				end
			end
			if arm.act == "sweep" and arm.t > arm.len and arm.t < arm.len + arm.time then
				FX.Puffs(V(to.X, FLOOR + 1, PADDLE_Z), 2, 4, 1.8, hex("8C8494"), 0.5, 3)
			end
			if arm.t > arm.len + arm.time + 0.62 then
				arm.act = ""
				boss:Rest(beast)
			end
		end
		part.Transparency = grown and clear or 1
		boss:Show("Upper" .. arm.mesh, not grown)
		boss:Show("Fore" .. arm.mesh, not grown)
	end
	return frames
end

local function throwHat()
	local hat = boss.joints.Hat.part
	local fly = hat:Clone()
	fly.Parent = folder
	boss:Show("Hat", false)
	local at = hat.CFrame
	StageKit.Run(1.4, function(k)
		fly.CFrame = CFrame.new(at.Position + V(26 * k, 26 * k - 34 * k * k, 14 * k)) * at.Rotation * A(k * 9, k * 5, k * 7)
		if k >= 1 then
			fly:Destroy()
		end
	end)
end

------------------------------------------------------------------ helpers
type Actor = { kind: string, block: BasePart, rig: any, born: number, act: string, actAt: number, actLen: number, at: Vector3, hitAt: number, spikes: { any }? }
local actors: { [BasePart]: Actor } = {}
local CAST: { [string]: { joints: { string }, glow: { [string]: Color3 }?, color: Color3, bar: number } } = {
	Utsuro = { joints = { "Body", "Head", "Eyes", "Saya", "Hilt", "ArmR", "Drawn", "ArmL" }, glow = { Eyes = WHITE }, color = hex("B57BFF"), bar = 8.6 },
	Yukihana = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, color = ICE, bar = 11.2 },
	Dondoro = { joints = { "Body", "Head", "Eyes", "ArmR", "ArmL" }, glow = { Eyes = WHITE }, color = hex("5FC8FF"), bar = 8.8 },
}
local SPIKES = { { 0, 0, 3.4, 11, 0, 0 }, { -1.6, 0.4, 2.4, 7, 0.1, 0.3 }, { 1.6, -0.2, 2.6, 8, -0.1, -0.26 }, { 0.5, 1.2, 2, 5, 0.36, -0.1 } }

local function watch(child: Instance)
	local kind = child:GetAttribute("Actor")
	if type(kind) ~= "string" or not child:IsA("BasePart") or not folder then
		return
	end
	local actor: Actor = { kind = kind, block = child, rig = nil, born = StageKit.Now, act = "", actAt = -9, actLen = 1, at = child.Position, hitAt = -9 }
	local at = V(child.Position.X, FLOOR, child.Position.Z)
	if kind == "IcePillar" then
		actor.spikes = {}
		for _, s in SPIKES do
			local p = FX.Mesh("IceSpike", CFrame.new(at), 1, ICE, 0.12)
			p.CastShadow, p.Parent = true, folder
			table.insert(actor.spikes :: any, { part = p, s = s })
		end
		FX.Sound("ice", 1, 0.9)
		FX.Puffs(at, 5, 4, 1.4, WHITE, 0.5, 2)
	elseif CAST[kind] then
		local c = CAST[kind]
		actor.rig = Rig.new(kind, c.joints, folder :: Folder, 1, c.glow)
		if kind == "Utsuro" then
			actor.rig:Show("Drawn", false)
		end
		StageKit.Bar(child, kind, c.bar, c.color)
		FX.Ring(at + V(0, 0.4, 0), 1, 8, c.color, 0.5)
		FX.Puffs(at + V(0, 1, 0), 7, 7, 2, hex("4A3A5E"), 0.7, 5)
		FX.Text(at + V(0, 16, 0), string.upper(kind) .. "!", c.color, 34, 1.1)
		FX.Sound("void", 1.2, 0.7)
	else
		return
	end
	child:GetAttributeChangedSignal("HP"):Connect(function()
		actor.hitAt = StageKit.Now
	end)
	actors[child] = actor
end

local function drop(actor: Actor)
	actors[actor.block] = nil
	if actor.rig then
		actor.rig:Destroy()
		FX.Puffs(actor.at, 9, 8, 2.4, CAST[actor.kind].color:Lerp(hex("4A3A5E"), 0.6), 0.8, 6)
		FX.Burst(actor.at + V(0, 4, 0), "spark", 24, WHITE, CAST[actor.kind].color, 32, 1.6, 0.7)
		FX.Sound("void", 0.8, 0.9)
	else
		for _, s in actor.spikes :: { any } do
			s.part:Destroy()
		end
		FX.Burst(actor.at, "spark", 16, WHITE, ICE, 26, 1.4, 0.5)
		FX.Sound("iceCrack", 1.1, 0.9)
	end
end

local function poseActor(a: Actor)
	local now = StageKit.Now
	local age = now - a.born
	local rise = smooth(age / 0.35)
	a.at = a.block.Position
	local x, z = a.at.X, a.at.Z
	local shake = clamp01(1 - (now - a.hitAt) / 0.25)
	if a.spikes then
		for _, e in a.spikes do
			local s = e.s
			e.part.Size = V(s[3], s[4] * math.max(0.05, rise), s[3] * 0.85)
			e.part.CFrame = CFrame.new(x + s[1] + sin(now * 60) * 0.25 * shake, FLOOR, z + s[2]) * A(s[5], 0, s[6]) * CFrame.new(0, s[4] * rise * 0.46, 0)
		end
		return
	end
	local t = os.clock() + x -- not in step with each other
	local b = sin(t * 2)
	local k = clamp01((now - a.actAt) / a.actLen) -- up to the blow
	local after = now - a.actAt - a.actLen -- and from there on
	local busy = a.act ~= "" and after < 0.7
	local ease = after > 0 and 1 - smooth((after - 0.25) / 0.45) or 1
	local turns: { [string]: CFrame } = {}
	local root = CFrame.new(x, FLOOR - 13 * (1 - rise), z) * TURN * CFrame.new(0, 0, shake * 0.8) * A(rad(shake * 8), 0, 0)
	if a.kind == "Utsuro" then
		local out = busy and k > 0.35
		a.rig:Show("Drawn", out)
		a.rig:Show("Hilt", not out)
		local lift, twist = 0, 0
		if busy then
			if after < 0 then
				lift, twist = k < 0.35 and 12 * k / 0.35 or 12 + 85 * smooth((k - 0.35) / 0.4), k < 0.35 and 25 * k / 0.35 or 25 - 45 * smooth((k - 0.35) / 0.4)
			else
				local cut = clamp01(after / 0.09)
				lift, twist = (97 - 125 * cut) * ease, (-20 + 60 * cut) * ease
			end
		end
		turns.ArmR = A(rad(lift + b * 1.5), rad(twist), 0)
		turns.ArmL = A(rad(-b * 1.5), 0, 0)
		turns.Body = A(rad(busy and after > 0 and 12 * ease or b * 0.6), rad(-twist * 0.35), 0)
		turns.Head = A(rad(-b), rad(sin(t * 0.7) * 5), 0)
	elseif a.kind == "Yukihana" then
		local up = busy and smooth(k / 0.5) * ease or 0
		local spin = busy and sin(k * math.pi * 3) * 16 * ease or 0
		turns.Body = A(rad(b * 0.5), rad(spin + sin(t * 0.9) * 5), 0)
		turns.ArmR = A(rad(8 * b + 55 * up), rad(sin(t * 1.3) * 8), rad(6 * b + 22 * up))
		turns.ArmL = A(rad(-8 * b + 55 * up), rad(-sin(t * 1.3) * 8), rad(-6 * b - 22 * up))
		turns.Head = A(rad(-b * 1.5 - 8 * up), rad(sin(t * 0.8) * 7), rad(sin(t * 0.6) * 4))
	else
		local up = busy and (after < 0 and smooth(k / 0.6) or 1 - clamp01(after / 0.08) * 1.15) * ease or 0
		local punch = clamp01(1 - (now - a.hitAt) / 0.3)
		root *= CFrame.new(0, math.max(0, up) * 1.4 + math.abs(b) * 0.25, 0)
		turns.Body = A(rad(-10 * up + b), rad(punch * 22), 0)
		turns.ArmR = A(rad(130 * up + 20 + b * 5 + punch * 75), 0, rad(10 * up))
		turns.ArmL = A(rad(130 * up + 20 - b * 5), 0, rad(-10 * up))
		turns.Head = A(rad(12 * up - b * 2), rad(sin(t) * 4), 0)
	end
	turns.Eyes = turns.Head
	a.rig:Pose(root, turns)
end

------------------------------------------------------------------ ice
local ice: BasePart? = nil
local function showIce(d: any)
	if d and not ice and folder then
		local p = FX.Box(CFrame.new(d.X, FLOOR + 0.2, (LINE0 + LINE1) / 2), V(d.Width, 0.16, LINE1 - LINE0), ICE, 1)
		p.Material, p.Reflectance, p.Parent = Enum.Material.Ice, 0.25, folder
		FX.Tween(p, 0.3, { Transparency = 0.25 })
		FX.Text(V(d.X, FLOOR + 6, PADDLE_Z), "SLIPPERY!", ICE, 34, 1)
		FX.Burst(V(d.X, FLOOR + 1, PADDLE_Z), "spark", 20, WHITE, ICE, 26, 1.3, 0.6)
		FX.Sound("iceCrack", 1, 1)
		ice = p
	elseif ice and not d then
		FX.Fade(ice, 0.4)
		ice = nil
	end
end

------------------------------------------------------------------ what the server tells
local WARN: { [string]: (any) -> () } = {
	ArmSlam = function(d)
		strike(d.Side, "slam", d.Duration, (d.Left + d.Right) / 2)
		StageKit.Zone(d.Left, d.Right, LINE0, LINE1, d.Duration, RED)
		FX.Sound("charge", 0.7, 0.7, d.Duration)
	end,
	ArmSweep = function(d)
		local wall, edge = d.Side < 0 and d.Left or d.Right, d.Side < 0 and d.Right or d.Left
		strike(d.Side, "sweep", d.Duration, wall, edge, d.Time)
		StageKit.Zone(d.Left, d.Right, LINE0, LINE1, d.Duration, RED)
		FX.Sound("charge", 0.8, 0.7, d.Duration)
	end,
	ArmLance = function(d)
		strike(d.CenterX < 0 and -1 or 1, "lance", d.Duration, d.CenterX)
		StageKit.Zone(d.CenterX - d.Width / 2, d.CenterX + d.Width / 2, d.StartZ + 6, LINE1, d.Duration, hex("FF2A3C"))
		FX.Text(V(d.CenterX, FLOOR + 6, PADDLE_Z - 8), "!", hex("FF2A3C"), 60, 0.8)
		FX.Sound("charge", 1.1, 0.9, d.Duration)
	end,
	Snap = function(d)
		snapAt = os.clock()
		StageKit.Run(0.4, nil, function()
			if boss then
				FX.Star(CFrame.new(boss.joints[enraged and "BeastR" or "ForeR"].part.Position + V(0, 1, 3)), 4, WHITE, 0.3)
			end
			FX.Sound("tick", 0.6, 2)
		end)
		for _, s in d.Spots do
			StageKit.Spot(s[1], s[2], 5, d.Duration, hex("8E4BD6"))
		end
	end,
	Pillars = function(d)
		for _, s in d.Spots do
			StageKit.Spot(s[1], s[2], 3.6, d.Duration, ICE)
		end
	end,
}

local ON: { [string]: (any) -> () } = {
	BossHit = function()
		hurt = 1
	end,
	BossPhase2 = function()
		enraged, roar = true, 1.8
		throwHat()
		boss.joints.Eyes.part.Color = hex("FF6A5E")
	end,
	BossDefeated = function()
		roar = 2
		local t0 = os.clock()
		task.spawn(function()
			while folder and os.clock() - t0 < 3 do
				sink = ((os.clock() - t0) / 3) ^ 2 * 30
				task.wait()
			end
		end)
	end,
	HelperAct = function(d)
		local a = typeof(d.Part) == "Instance" and actors[d.Part]
		if not a then
			return
		end
		a.act, a.actAt, a.actLen = d.Act, StageKit.Now, d.Duration
		for _, x in d.Marks or {} do
			local flight = d.Act == "ice" and 0 or 0.55 -- the wave still has to get there
			StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, d.Duration + flight, CAST[a.kind].color)
		end
		if d.Act == "draw" then
			FX.Sound("steel", 0.9, 1.2)
			StageKit.Run(d.Duration, nil, function()
				if actors[d.Part] then
					FX.Slash(CFrame.new(a.at.X, FLOOR + 5, a.at.Z + 4) * TURN, 6, CAST.Utsuro.color, 0.3)
					FX.Sound("slash", 0.9, 1.3)
				end
			end)
		elseif d.Act == "drum" then
			StageKit.Run(d.Duration, nil, function()
				if actors[d.Part] then
					FX.Ring(V(a.at.X, FLOOR + 0.4, a.at.Z), 1, 10, CAST.Dondoro.color, 0.45)
					FX.Ring(V(a.at.X, FLOOR + 1.4, a.at.Z), 1, 7, hex("FF7FA6"), 0.4)
					FX.Sound("thump", 0.8, 1.5)
					FX.Shake(0.8)
				end
			end)
		else
			FX.Sound("ice", 0.9, 0.9)
		end
	end,
	ShieldCut = function(d)
		if typeof(d.Position) == "Vector3" then
			FX.Slash(CFrame.new(d.Position + V(0, 1, 0)) * TURN, 6, CAST.Utsuro.color, 0.3)
			FX.Text(d.Position + V(0, 5, 0), "SHIELD CUT!", CAST.Utsuro.color, 38, 1.1)
		end
		FX.Sound("slash", 0.8, 1.2)
		if d.UserId == Players.LocalPlayer.UserId then
			FX.Flash(hex("5A2E8C"), 0.25, 0.3)
			FX.Shake(1)
		end
	end,
	BallPunched = function(d)
		FX.Star(CFrame.new(d.Position + V(0, 2, 0)), 3.4, hex("FF7FA6"), 0.3)
		FX.Ring(d.Position, 1, 6, CAST.Dondoro.color, 0.3)
		FX.Sound("punch", 1, 1.1)
	end,
}

------------------------------------------------------------------ coming and going
function Stage2.Enter(arena: Instance)
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "Stage2Cast"
	f.Parent = arena
	folder = f
	enraged, hurt, sink, roar = false, 0, 0, 0
	arms = {
		[-1] = { mesh = "R", act = "", t = 0, len = 1, x = 0, x2 = 0, time = 0, hit = true },
		[1] = { mesh = "L", act = "", t = 0, len = 1, x = 0, x2 = 0, time = 0, hit = true },
	}
	boss = Rig.new("Shirogane", BOSS_JOINTS, f, 1, { Eyes = WHITE })
	local line = Instance.new("Highlight")
	line.FillTransparency, line.FillColor, line.OutlineColor = 1, WHITE, hex("0C0712")
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.Parent = boss.model

	local blocks = arena:WaitForChild("Blocks")
	for _, b in blocks:GetChildren() do
		watch(b)
	end
	conns = {
		blocks.ChildAdded:Connect(watch),
		RunService.RenderStepped:Connect(function(dt)
			local play = StageKit.Advance(dt)
			poseBoss(play)
			line.FillTransparency = 1 - math.min(0.5, hurt * 0.5)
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
		(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
			showIce(type(p) == "table" and p.State == "Playing" and p.Ice or nil)
		end),
	}
end

function Stage2.Leave()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	StageKit.Clear()
	table.clear(actors)
	ice, boss = nil, nil
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Stage2
