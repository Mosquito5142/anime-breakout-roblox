--!strict
-- LV2 on screen: Shirogane and his growing arms, the ice, and every warning. Who bursts in for him is in Helpers.
-- The server (Server/Shirogane) decides who is hit; this only shows it, on a clock that waits through cutscenes.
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
local rage = 0 -- seconds into the scene in which he lets go, 0 outside it
local idleAt, idle = 0, 0 -- a gesture now and then while nothing is going on
-- by the side of the street it is on; his right hand is on the players' left
type Arm = { mesh: string, act: string, t: number, len: number, x: number, x2: number, time: number, hit: boolean, z: number? }
local arms: { [number]: Arm } = {}
local trails: { [number]: { part: Part, trail: Trail } } = {} -- the streak behind a striking fist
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
	if arm.act == "wipe" then -- over the middle of the street, pushing the props in; far from the players
		local ready = V(arm.x + side * 4, FLOOR + 12 + sin(t * 30) * 0.4, arm.z)
		if t < len then
			return rest:Lerp(ready, grow), 0.8 + 0.3 * grow, 0.1
		end
		local k = clamp01((t - len) / arm.time)
		local at = V(arm.x + (arm.x2 - arm.x) * smooth(k), FLOOR + 7, arm.z)
		local gone = smooth((t - len - arm.time) / back)
		return at:Lerp(rest, gone), 1.1 - 0.2 * gone, 0.45 * (1 - gone)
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
	local r = clamp01(roar)
	-- the whole body works: it winds up away from the blow, then goes with it
	local wind, follow, both, busy = 0, 0, 0, false
	for side, arm in arms do
		if arm.act ~= "" then
			busy = true
			local pre = smooth(arm.t / (arm.len * 0.7)) * (1 - clamp01((arm.t - arm.len + 0.1) / 0.1))
			local post = arm.t > arm.len - 0.1 and 1 - smooth((arm.t - arm.len) / (arm.time + 0.5)) or 0
			wind += side * pre
			follow += side * post
			both += pre * -10 + post * 24
		end
	end
	idleAt = busy and 0 or idleAt + dt
	if idleAt > 5 then
		idleAt, idle = 0, 1
	end
	idle = busy and 0 or math.max(0, idle - dt / 1.6)
	local tip = sin(clamp01(idle) * math.pi) -- touches his hat; later he flexes
	local low = rage > 0 and rage < 1 and smooth(rage / 0.6) or 0 -- head down, before it breaks out
	local lean = both + r * 10 + low * 16
	local step = sin(t * 0.55) * 1.3 + wind * 1.6 - follow * 2.2
	local yaw = sin(t * 0.7) * 3 + wind * 20 - follow * 26
	local torso = A(rad(b * 0.8 + hurt * 5 - lean), rad(yaw), rad(wind * -7 + follow * 6))
	local snap = t - snapAt < 0.9 and sin(math.min(1, (t - snapAt) / 0.9) * math.pi) or 0
	local head = A(rad(-b * 1.6 + r * 26 + lean * 0.7 - low * 34 - tip * 8), rad(sin(t * 0.6) * 8 - yaw * 0.6), rad(sin(t * 0.9) * 2 + wind * 5))
	local flex = enraged and tip or 0
	local reachHat = enraged and 0 or tip
	local turns = {
		Torso = torso, Head = head, -- the eyes hang on the head
		Braid = A(rad(sin(t * 1.3) * 4 - 3 + lean * 0.8), 0, rad(sin(t * 0.9) * 6 - follow * 30 + wind * 14)),
		Tails = A(rad(sin(t * 1.5) * 3 - 3 - math.abs(follow) * 22 - r * 12), 0, rad(sin(t * 1.1) * 2 + follow * 14)),
		UpperR = A(rad(b * 2 + snap * 95), 0, rad(b * 1.5 + snap * 14)), UpperL = A(rad(-b * 2 + reachHat * 132), 0, rad(-b * 1.5 + reachHat * 16)),
		ForeR = A(rad(snap * 35), 0, 0), ForeL = A(rad(b * 2 + reachHat * 74), 0, 0),
		BeastR = A(rad(b * 3 + r * 12 + snap * 60 + flex * 40), rad(r * -35), rad(b * 2 + r * 34 + flex * 24)), BeastL = A(rad(-b * 3 + r * 12 + flex * 40), rad(r * 35), rad(-b * 2 - r * 34 - flex * 24)),
	}
	local frames = boss:Pose(HOME * CFrame.new(sin(t * 47) * 0.12 * r - step, b * 0.12 - sink - math.abs(follow) * 0.7, hurt * 0.8 - math.abs(follow) * 1.4), turns)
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
			trails[side].part.CFrame = CFrame.new(to)
			trails[side].trail.Enabled = arm.t > arm.len - 0.2 and arm.t < arm.len + arm.time
			if not arm.hit and arm.t >= arm.len then
				arm.hit = true
				if arm.act == "slam" then
					impact(to, 9)
				elseif arm.act == "sweep" or arm.act == "wipe" then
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
				trails[side].trail.Enabled = false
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
	local at, t0 = hat.CFrame, os.clock()
	task.spawn(function() -- real time: the match stands still
		while fly.Parent and os.clock() - t0 < 1.4 do
			local k = (os.clock() - t0) / 1.4
			fly.CFrame = CFrame.new(at.Position + V(26 * k, 26 * k - 34 * k * k, 14 * k)) * at.Rotation * A(k * 9, k * 5, k * 7)
			RunService.RenderStepped:Wait()
		end
		fly:Destroy()
	end)
end

-- Half his health is gone: head down, the hat flies, and both arms break out for good.
local function letGo(seconds: number)
	local stage, pulse = 0, 0
	hurt = 0 -- the match stands still, the flash of the last hit would stay on him
	for side, arm in arms do -- an arm on its way home would hang in the picture
		if arm.act ~= "" then
			arm.act = ""
			trails[side].trail.Enabled = false
			boss:Rest("Beast" .. arm.mesh)
		end
	end
	FX.Mood(hex("8C3040"), -0.18, 0.4, -0.5)
	FX.Sound("charge", 0.5, 1.2, 1)
	StageKit.Scene(seconds, function(t, dt)
		rage = t < seconds and t or 0
		local eyes: Vector3 = boss.joints.Eyes.part.Position
		if t < 1 then
			local k = smooth(t)
			CameraRig.Look(eyes + V(4 - k * 2.5, -1.5, 11 - k * 4), eyes + V(0, -0.3, 0), 46 - k * 6, -5 + k * 5)
			return
		end
		if stage == 0 then
			stage, enraged = 1, true
			throwHat()
			local burning = boss.joints.Eyes.part :: any -- they burn from here on
			burning.TextureID, burning.Color, burning.Material = "", hex("FF4A3E"), Enum.Material.Neon
			FX.ImpactFrame(RED)
			FX.Mood(hex("FF5A6E"), -0.05, 0.1, 0.1)
			FX.Sound("blastBig", 0.6, 1.6)
			FX.Shake(3)
		end
		if t < 2.35 then
			roar = 1
			pulse -= dt
			if pulse <= 0 then
				pulse = 0.24
				FX.Ring(V(0, FLOOR + 0.5, -33), 3, 34, stage % 2 == 0 and WHITE or RED, 0.6)
				FX.Puffs(V(stage % 2 == 0 and 15 or -15, FLOOR + 1, -34), 4, 6, 2.2, hex("8C8494"), 0.6, 7) -- beside him, clear of the lens
				FX.Bolt(eyes + V(FX.Rng:NextNumber(-12, 12), 10, 2), V(FX.Rng:NextNumber(-12, 12), FLOOR, -28), RED, 0.25, 2.4, 0.4)
				FX.Shake(1.6)
				stage += 1
			end
			local k = smooth((t - 1) / 1.35)
			CameraRig.Look(V(-4 + k * 4, FLOOR + 4.2, -17 + k * 5), V(0, FLOOR + 10, -35), 66 + k * 6, 8 - k * 6)
			return
		end
		if stage < 100 then
			stage, roar = 100, 0.35
			for _, s in { -1, 1 } do
				impact(V(s * 8, FLOOR, -27), 20)
			end
			FX.ImpactFrame(WHITE)
			FX.Ring(V(0, FLOOR + 0.5, -28), 4, 46, RED, 0.8)
			FX.Text(V(0, FLOOR + 21, -32), "DEMON KING ENRAGED!", RED, 54, 1.6)
			FX.Shake(3)
		end
		local k = smooth((t - 2.35) / (seconds - 2.35))
		CameraRig.Look(V(-4 + k * 4, FLOOR + 2.2 + k * 22, -13 + k * 24), V(0, FLOOR + 10.5 - k * 5, -35 + k * 14), 68, 2 - 2 * k)
	end)
end

------------------------------------------------------------------ ice pillars
type Pillar = { block: BasePart, born: number, hitAt: number, spikes: { any }, at: Vector3 }
local pillars: { [BasePart]: Pillar } = {}
local SPIKES = { { 0, 0, 3.4, 11, 0, 0 }, { -1.6, 0.4, 2.4, 7, 0.1, 0.3 }, { 1.6, -0.2, 2.6, 8, -0.1, -0.26 }, { 0.5, 1.2, 2, 5, 0.36, -0.1 } }

local function watch(child: Instance)
	if child:GetAttribute("Actor") ~= "IcePillar" or not child:IsA("BasePart") or not folder then
		return
	end
	local at = V(child.Position.X, FLOOR, child.Position.Z)
	local pillar: Pillar = { block = child, born = StageKit.Now, hitAt = -9, spikes = {}, at = at }
	for _, s in SPIKES do
		local p = FX.Mesh("IceSpike", CFrame.new(at), 1, ICE, 0.12)
		p.CastShadow, p.Parent = true, folder
		table.insert(pillar.spikes, { part = p, s = s })
	end
	FX.Sound("ice", 1, 0.9)
	FX.Puffs(at, 5, 4, 1.4, WHITE, 0.5, 2)
	child:GetAttributeChangedSignal("HP"):Connect(function()
		pillar.hitAt = StageKit.Now
	end)
	pillars[child] = pillar
end

local function drop(a: Pillar)
	pillars[a.block] = nil
	for _, s in a.spikes do
		s.part:Destroy()
	end
	FX.Burst(a.at, "spark", 16, WHITE, ICE, 26, 1.4, 0.5)
	FX.Sound("iceCrack", 1.1, 0.9)
end

local function posePillar(a: Pillar)
	local now = StageKit.Now
	local rise = smooth((now - a.born) / 0.35)
	local shake = clamp01(1 - (now - a.hitAt) / 0.25)
	for _, e in a.spikes do
		local s = e.s
		e.part.Size = V(s[3], s[4] * math.max(0.05, rise), s[3] * 0.85)
		e.part.CFrame = CFrame.new(a.at.X + s[1] + sin(now * 60) * 0.25 * shake, FLOOR, a.at.Z + s[2]) * A(s[5], 0, s[6]) * CFrame.new(0, s[4] * rise * 0.46, 0)
	end
end

------------------------------------------------------------------ ice
local ice: BasePart? = nil
local function showIce(d: any)
	if d and not ice and folder then
		local p = FX.Box(CFrame.new(d.X, FLOOR + 0.2, (LINE0 + LINE1) / 2), V(d.Width, 0.16, LINE1 - LINE0), ICE, 1)
		p.Material, p.Reflectance, p.Parent = Enum.Material.Ice, 0.25, folder
		FX.Tween(p, 0.3, { Transparency = 0.25 })
		FX.Text(V(d.X, FLOOR + 6, PADDLE_Z), "ICY FLOOR!", ICE, 34, 1)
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
	FistMarch = function(d)
		for i, x in d.Spots do
			local lands = d.Duration + (i - 1) * d.Step
			StageKit.Zone(x - d.Width / 2, x + d.Width / 2, LINE0, LINE1, lands, RED)
			StageKit.Run(lands - 0.62, nil, function()
				if folder then
					strike(i % 2 == 1 and -1 or 1, "slam", 0.62, x)
				end
			end)
		end
		FX.Text(V(d.Spots[1], FLOOR + 6, PADDLE_Z - 8), "!", RED, 60, 0.8)
		FX.Sound("charge", 0.6, 0.9, d.Duration)
	end,
	ArmClose = function(d)
		local wall = GameConfig.ARENA_WIDTH / 2
		strike(-1, "sweep", d.Duration, -wall, d.Left, d.Time)
		strike(1, "sweep", d.Duration, wall, d.Right, d.Time)
		StageKit.Zone(-wall, d.Left, LINE0, LINE1, d.Duration, RED)
		StageKit.Zone(d.Right, wall, LINE0, LINE1, d.Duration, RED)
		FX.Sound("charge", 0.6, 0.9, d.Duration)
		StageKit.Run(d.Duration, nil, function()
			roar = 0.6
		end)
	end,
	Props = function(d)
		local side = d.Side
		local free = arms[-1].act == "" and arms[1].act == ""
		if d.Act == "sweep" and free then
			local z = 0
			for _, s in d.Spots do
				z += s[3] / #d.Spots
			end
			strike(side, "wipe", d.Duration - 0.55, side * 27, side * -20, 0.5)
			arms[side].z = z
		else
			snapAt = os.clock()
			StageKit.Run(0.45, nil, function() -- the fingers meet at the top of the gesture
				if folder then
					local at = boss.joints.ForeR.part.Position + V(0, 2, 2)
					FX.Burst(at, "spark", 14, WHITE, hex("FFC777"), 26, 1.5, 0.35)
					FX.Sound("tick", 0.7, 1.4)
				end
			end)
		end
		StageProps.Call(d, d.Act == "sweep" and free and "slide" or "fall", side)
	end,
	Pillars = function(d)
		StageKit.Run(0.01, nil, function() -- comes with a scene, waits for its end
			for _, s in d.Spots do
				StageKit.Spot(s[1], s[2], 3.6, d.Duration, ICE)
			end
		end)
	end,
}

local ON: { [string]: (any) -> () } = {
	BossHit = function()
		hurt = 1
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
	ShieldCut = function(d)
		if typeof(d.Position) == "Vector3" then
			FX.Slash(CFrame.new(d.Position + V(0, 1, 0)) * TURN, 6, hex("B57BFF"), 0.3)
			FX.Text(d.Position + V(0, 5, 0), "PADDLE SHRUNK!", hex("B57BFF"), 38, 1.1)
		end
		FX.Sound("slash", 0.8, 1.2)
		if d.UserId == Players.LocalPlayer.UserId then
			FX.Flash(hex("5A2E8C"), 0.25, 0.3)
			FX.Shake(1)
		end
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
	enraged, hurt, sink, roar, rage, idle, idleAt = false, 0, 0, 0, 0, 0, 0
	arms = {
		[-1] = { mesh = "R", act = "", t = 0, len = 1, x = 0, x2 = 0, time = 0, hit = true },
		[1] = { mesh = "L", act = "", t = 0, len = 1, x = 0, x2 = 0, time = 0, hit = true },
	}
	boss = Rig.new("Shirogane", BOSS_JOINTS, f, 1, { Eyes = WHITE })
	for side in arms do
		local fist = FX.Box(CFrame.new(0, -90, 0), Vector3.one, RED, 1)
		fist.Parent = f
		local ends = {}
		for i, y in { -3, 3 } do
			ends[i] = Instance.new("Attachment")
			ends[i].Position, ends[i].Parent = V(0, y, 0), fist
		end
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = ends[1], ends[2]
		trail.Color, trail.Transparency = ColorSequence.new(WHITE, RED), NumberSequence.new(0.25, 1)
		trail.Lifetime, trail.LightEmission, trail.FaceCamera, trail.Enabled = 0.22, 1, true, false
		trail.Parent = fist
		trails[side] = { part = fist, trail = trail }
	end
	Helpers.Enter(f)
	StageProps.Enter(f, arena:WaitForChild("Blocks"))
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
			Helpers.Step(play)
			StageProps.Step()
			for block, a in pillars do
				if block.Parent then
					posePillar(a)
				else
					drop(a)
				end
			end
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
			if type(d) == "table" and d.Boss == "Shirogane" then
				letGo(d.Duration)
			elseif type(d) == "table" and d.Helper then
				snapAt, hurt = os.clock(), 0
				Helpers.Scene(d)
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
	Helpers.Leave()
	StageProps.Leave()
	table.clear(pillars)
	ice, boss = nil, nil
	if folder then
		folder:Destroy()
		folder = nil
	end
end

return Stage2
