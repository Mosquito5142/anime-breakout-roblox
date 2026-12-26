--!strict
-- Cutscenes: the three starters are staged here, the roster in HeroScenes. The F technique is in FusionShow.
-- The server freezes the match for data.Duration seconds;
-- here the ball character is taken over ("puppet") and performs the technique.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent:WaitForChild("Audio"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Fusion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fusion"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp = math.rad, math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local WHITE, BLUE, RED, PURPLE, GREEN = Color3.new(1, 1, 1), hex("2F8CFF"), hex("FF2A3C"), hex("9A35FF"), hex("35F08A")
local rng = FX.Rng

local SkillShow = { Active = false, Skill = nil :: string? }

-- A technique sounds like its hero's element, unless it is one of these.
local SOUNDS_LIKE: { [string]: string } = {
	EverblackFlame = "Fire", FlameArrowBlast = "Fire",
	SkywardIceSpikes = "Ice", SuddenHeatBurst = "Ice",
	TimberSerpent = "Earth", TwinMeteorFall = "Earth",
	SpiralVoidPull = "Energy", WarpingGiantShuriken = "Energy", TwinShadowWolves = "Energy",
	EightTurnWheelGuardian = "Slash",
	NineSwordFist = "Slash", FoxSpiritArrow = "Energy", DomainClash = "Energy", DoubleSmash = "Punch",
	GoldenPressure = "Punch", TwinCaptains = "Punch", OpRoomBlades = "Slash", BlueFlameFeast = "Fire", RedDiagnosis = "Slash",
}

local function out(p: number, k: number?): number
	return 1 - (1 - clamp(p, 0, 1)) ^ (k or 3)
end
local function inn(p: number, k: number?): number
	return clamp(p, 0, 1) ^ (k or 3)
end
local function smooth(p: number): number
	p = clamp(p, 0, 1)
	return p * p * (3 - 2 * p)
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
-- sub-progress of p between a and b
local function seg(p: number, a: number, b: number): number
	return clamp((p - a) / (b - a), 0, 1)
end

local function body(pos: Vector3, yaw: number, S: number, hop: number?, lean: number?): CFrame
	return CFrame.new(pos + V(0, OrbHero.STAND * S + (hop or 0), 0)) * A(0, yaw, 0) * A(lean or 0, 0, 0)
end
local function reach(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * A(rad(rx or 0), rad(ry or 0), rad(rz or 0))
end

-- crew and beats: a fusion only, see FusionShow
type Ctx = { t0: number, rig: any, pose: any, S: number, pos: Vector3, data: any, trash: { Instance }, once: (string) -> boolean, crew: { any }, beats: { number } }

-- Runs fn every frame until `untilT` seconds after the start of the scene.
local function run(c: Ctx, untilT: number, fn: (p: number, dt: number, t: number) -> ())
	local from = os.clock() - c.t0
	local span = math.max(0.01, untilT - from)
	for _, a in c.crew do
		a.motion:Beat()
	end
	while true do
		local dt = RunService.RenderStepped:Wait()
		if c.data.Stop then
			error("stopped", 0) -- a preview was closed or the match left half way
		end
		local t = os.clock() - c.t0
		local p = clamp((t - from) / span, 0, 1)
		fn(p, dt, t)
		for _, a in c.crew do
			a.motion:Step(dt)
		end
		if p >= 1 then
			break
		end
	end
end

local function keep(c: Ctx, p: any): any
	table.insert(c.trash, p)
	return p
end

local function orb(c: Ctx, color: Color3, size: number): (Vector3, number) -> ()
	local core = keep(c, FX.Ball(V(0, -50, 0), size, WHITE:Lerp(color, 0.12), 0))
	local glow = keep(c, FX.Ball(V(0, -50, 0), size, color, 0.45))
	local halo = keep(c, FX.Ball(V(0, -50, 0), size, color, 0.8))
	local swirl = keep(c, FX.Mesh("FX_Swirl", CFrame.new(0, -50, 0), size * 0.7, color, 0.62))
	local motes = Instance.new("ParticleEmitter") -- energy boiling off the surface
	motes.Texture, motes.Color, motes.LightEmission, motes.LightInfluence = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(WHITE, color), 1, 0
	motes.Lifetime, motes.Rate, motes.Drag = NumberRange.new(0.2, 0.45), 45, 2
	motes.SpreadAngle, motes.LockedToPart = Vector2.new(180, 180), true
	motes.Parent = core
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, 26, 1.1
	l.Parent = core
	local base = swirl.Size / (size * 0.7)
	return function(pos: Vector3, d: number)
		local t = os.clock()
		d = math.max(d, 0.05)
		core.Size, core.CFrame = V(d, d, d) * (0.5 + 0.03 * sin(t * 31)), CFrame.new(pos)
		halo.Size, halo.CFrame = V(d, d, d) * (1.42 + 0.08 * sin(t * 13)), CFrame.new(pos)
		motes.Size = NumberSequence.new(d * 0.32, 0)
		motes.Speed = NumberRange.new(d * 1.2, d * 2.6)
		glow.Size, glow.CFrame = V(d, d, d), CFrame.new(pos)
		swirl.Size, swirl.CFrame = base * d * 0.53, CFrame.new(pos) * A(t * 5, t * 9, t * 3)
		l.Range = 12 + d * 5
	end
end

local scenes: { [string]: (Ctx) -> () } = {}

------------------------------------------------------------------ SWORDSMAN
function scenes.BandanaDashSlash(c: Ctx)
	local rig, p, S, pos = c.rig, c.pose, c.S, c.pos
	FX.Mood(hex("B8C8D8"), -0.12, 0.2, -0.25)
	-- 1. ties the bandana over his brow, eyes closed
	run(c, 0.55, function(k)
		p.eyes, p.mouth, p.swords = "EyesShut", "MouthSmirk", 0
		p.cf = body(pos, pi - 0.25, S, 0, rad(8))
		local pull = inn(seg(k, 0.55, 0.95), 2)
		p.rh = reach(1.3 + pull * 0.45, 0.62, 0.1 + pull * 0.35)
		p.lh = reach(-1.3 - pull * 0.45, 0.62, 0.1 + pull * 0.35)
		rig.bandana = k > 0.5
		if k > 0.86 and c.once("knot") then
			FX.Sound("land", 1.8, 0.8)
			FX.Star(CFrame.new(pos + V(0, 5.6, 1.6)), 2.6, GREEN, 0.35)
		end
		CameraRig.Look(pos + V(-1.5, 5.2, 9.5 - k), pos + V(0, 3.9, 0), 46, -4)
	end)
	-- 2. three blades out, one after another
	run(c, 1.15, function(k)
		p.eyes, p.mouth = "EyesOpen", "MouthSmirk"
		p.cf = body(pos, pi - 0.25, S, 0, 0)
		local n = math.min(3, 1 + math.floor(k * 3.2))
		p.swords = n
		local r, l = out(seg(k, 0, 0.3)), out(seg(k, 0.3, 0.6))
		p.rh = reach(1.35, -0.6 + r * 0.55, -0.35, 0, -60 + r * 20, 0)
		p.lh = reach(-1.35, -0.6 + l * 0.55, -0.35, 0, 60 - l * 20, 0)
		p.bladeR, p.bladeL = A(rad(35), 0, 0), A(rad(35), 0, 0)
		for i = 1, 3 do
			if n >= i and c.once("draw" .. i) then
				FX.Sound("draw", 0.9 + i * 0.12)
				local at = i == 1 and rig:HandWorld(false).Position or i == 2 and rig:HandWorld(true).Position or (p.cf * V(0, -0.8, -2.3))
				FX.Star(CFrame.new(at + V(0, 1, 0.8)), 2.4, i == 1 and RED or i == 2 and GREEN or WHITE, 0.3)
			end
		end
		CameraRig.Look(pos + V(lerp(-3, 3, k), 3.6, 9.2), pos + V(0, 3.4, 0), 50, lerp(-4, 5, k))
	end)
	-- 3. coils, then is simply gone
	run(c, 1.5, function(k)
		p.swords = 3
		p.cf = body(pos, lerp(pi - 0.25, 0, smooth(k * 1.6)), S, -0.35 * S * out(k), rad(-18) * k)
		p.squash = V(1.08, 0.9, 1.08)
		p.rh, p.lh = reach(-0.55, -0.15, -1.25, 0, 60), reach(0.55, -0.15, -1.25, 0, -60)
		p.bladeR, p.bladeL = CFrame.new(), CFrame.new()
		if c.once("coil") then
			FX.SpeedLines(0.8, hex("BFFFDB"))
			FX.Sound("wind", 1.7, 0.7, 0.6)
		end
		CameraRig.Look(pos + V(5.5, 2.2, 7.5), pos + V(0, 3.2, -1), 56, 8)
	end)
	FX.Mood()
	run(c, c.data.Duration, function(k)
		if c.once("go") then
			FX.Sound("lunge", 1)
			FX.Ring(pos + V(0, 0.3, 0), 1, 8, GREEN, 0.5)
			FX.Puffs(pos, 7, 5, 1.5, hex("CFC9D6"), 0.6)
			FX.Shake(0.8)
		end
		p.cf = body(pos + V(0, 0, -k * 1.5), 0, S, 0, rad(-28))
		p.rh, p.lh = reach(1.35, -0.1, 0.45, 0, -150), reach(-1.35, -0.1, 0.45, 0, 150)
	end)
end

function scenes.SwordTornado(c: Ctx)
	local rig, p, S, pos = c.rig, c.pose, c.S, c.pos
	rig.bandana = true
	FX.Mood(hex("BFE8D4"), -0.1, 0.25, -0.1)
	run(c, 0.75, function(k)
		p.swords, p.eyes, p.mouth = 3, k < 0.6 and "EyesShut" or "EyesOpen", "MouthSmirk"
		p.cf = body(pos, pi + 0.35 + k * 0.4, S, -0.3 * S * out(k), rad(-6))
		p.rh, p.lh = reach(1.4, -0.35, 0.25, 0, -120, 20), reach(0.35, -0.5, -1.2, 0, -100, -10)
		p.bladeR, p.bladeL = CFrame.new(), CFrame.new()
		if c.once("s") then FX.Sound("draw", 0.8) end
		CameraRig.Look(pos + V(3.5, 2.4, 9 - k * 1.5), pos + V(0, 3.2, 0), 48, 6)
	end)
	local layers = {}
	for i = 1, 5 do
		local m = keep(c, FX.Mesh("FX_Tornado", CFrame.new(pos), 0.1, i % 2 == 0 and WHITE or GREEN, 0.15))
		layers[i] = { m = m, base = m.Size / 0.1, i = i }
	end
	run(c, c.data.Duration, function(k, _, t)
		local power = out(k, 2)
		p.cf = body(pos, pi + 0.75 + inn(k, 2) * 46, S, 0.3 * S, rad(4))
		p.rh, p.lh = reach(1.6, 0, 0, 0, -90), reach(-1.6, 0, 0, 0, 90)
		p.eyes, p.mouth = "EyesOpen", "MouthGrin"
		for _, l in layers do
			local r = (2.0 + l.i * 1.05) * power
			l.m.Size = l.base * V(r, 3.4 * power, r)
			l.m.CFrame = CFrame.new(pos + V(sin(t * 6 + l.i) * 0.5, (l.i - 1) * 2.6 * power, cos(t * 6 + l.i) * 0.5)) * A(0, -t * (16 - l.i * 1.5) + l.i, 0)
		end
		if math.floor(t * 9) ~= math.floor((t - 0.016) * 9) then
			FX.Sound("slash", 0.8 + k * 0.5, 0.6)
			FX.Slash(CFrame.new(pos + V(0, 2 + k * 5, 0)) * A(0, t * 9, rad(12)), 4 + k * 4, GREEN, 0.3)
			FX.Shake(0.25 + k * 0.5)
		end
		if c.once("w") then FX.Sound("wind", 1.1, 1, 1.4) FX.Puffs(pos, 10, 9, 1.7, hex("CFC9D6"), 1.1, 3) end
		local a = lerp(0.35, 1.5, smooth(k))
		CameraRig.Look(pos + V(sin(a) * 14, lerp(3, 17, smooth(k)), cos(a) * 14), pos + V(0, lerp(3.5, 5, k), 0), 58, -6)
	end)
	FX.Mood()
end

function scenes.PhantomNineBlades(c: Ctx)
	local rig, p, S = c.rig, c.pose, 2.3
	local pos = c.pos -- right where the ball is
	local aura = hex("8A3DFF")
	rig.bandana = true
	FX.Mood(hex("8E7AC8"), -0.28, 0.3, -0.35)
	FX.Sound("boom", 0.35, 0.7)
	-- 1. stillness; the aura rises
	local flames = {}
	for i = 1, 3 do
		local f = keep(c, FX.Mesh("FX_Flame", CFrame.new(pos), 0.1, i == 1 and hex("4A1C96") or aura, 0.5))
		flames[i] = { m = f, base = f.Size / 0.1 }
	end
	local function burn(power: number, t: number)
		for i, f in flames do
			local r = (5.6 - i * 0.7) * power
			f.m.Size = f.base * V(r, r * (1.9 + 0.3 * sin(t * 17 + i * 2)), r)
			local lens = CameraRig.Override
			local away = lens and V(pos.X - lens.X, 0, pos.Z - lens.Z).Unit or V(0, 0, -1)
			f.m.CFrame = CFrame.new(pos + away * 5.2 + V(0, 0.1, 0)) * A(0, t * (i % 2 == 0 and 5 or -4) + i, 0)
		end
	end
	p.scale = S
	run(c, 1.0, function(k, _, t)
		p.swords, p.eyes, p.mouth = 3, "EyesShut", "MouthSmirk"
		p.cf = body(pos, pi, S)
		p.rh, p.lh = reach(1.3, -0.5, -0.3, -50, -25), reach(-1.3, -0.5, -0.3, -50, 25)
		p.bladeR, p.bladeL = CFrame.new(), CFrame.new()
		burn(out(k), t)
		CameraRig.Look(pos + V(0, 2.4 + k, 13 - k * 3), pos + V(0, 4.2, 0), 50)
	end)
	-- 2. two more of him step out of the smoke: three faces, nine swords
	local ghosts = {}
	for i = 1, 2 do
		local g = OrbHero.new("TriplePirate", i == 1 and hex("A45CFF") or hex("5B2BD9"))
		g.puppet = true
		g.bandana = true
		keep(c, g.model)
		ghosts[i] = g
	end
	local function ghostPose(k: number, t: number, cf: CFrame)
		for i, g in ghosts do
			local sx = i == 1 and 1 or -1
			local q = g.pose
			q.scale, q.swords, q.eyes, q.mouth = S * 0.98, 3, "EyesOpen", "MouthOpen"
			q.cf = cf * CFrame.new(V(sx * 2.1 * k, 0.6 * k + sin(t * 5 + i) * 0.1, 0.7 * k) * S * 0.95) * A(0, -sx * rad(32) * k, sx * rad(-10) * k)
			q.rh = reach(1.35, 0.5, -0.5, 40, -30 * sx, 0)
			q.lh = reach(-1.35, 0.5, -0.5, 40, 30 * sx, 0)
			g:Render()
			local lens = CameraRig.Override -- a clone must never fill the lens
			g.model.Parent = (lens and (lens.Position - q.cf.Position).Magnitude < 9.5) and nil or FX.Folder
		end
	end
	run(c, 2.35, function(k, _, t)
		if c.once("open") then
			p.eyes, p.mouth = "EyesOpen", "MouthOpen"
			FX.ImpactFrame(hex("B070FF"))
			FX.Ring(pos + V(0, 0.3, 0), 2, 22, aura, 0.8)
			FX.Sound("boom", 0.6, 1.2)
			FX.Shake(1.6)
		end
		p.cf = body(pos, pi, S, 0.1 * sin(t * 6))
		p.rh, p.lh = reach(1.5, 0.05, -0.55, 20, -40), reach(-1.5, 0.05, -0.55, 20, 40)
		burn(1.25 + 0.1 * sin(t * 9), t)
		ghostPose(out(k * 1.8), t, p.cf)
		if math.floor(t * 12) ~= math.floor((t - 0.016) * 12) then
			local a = pos + V(rng:NextNumber(-7, 7), rng:NextNumber(0, 10), rng:NextNumber(-3, 3))
			FX.Bolt(a, a + V(rng:NextNumber(-3, 3), rng:NextNumber(2, 5), 0), hex("D9B8FF"), 0.15, 1, 0.18)
		end
		local a = lerp(-0.5, 0.45, smooth(k))
		CameraRig.Look(pos + V(sin(a) * 13, lerp(2, 5, k), cos(a) * 13), pos + V(0, 4.8, 0), 54, lerp(-5, 4, k))
	end)
	-- 3. the rush: he vanishes, nine cuts cross the curse
	run(c, 2.65, function(k, _, t)
		p.cf = body(pos, pi - pi * smooth(k * 1.4), S, -0.5 * S * out(k), rad(-24))
		p.rh, p.lh = reach(1.35, -0.1, 0.45, 0, -150), reach(-1.35, -0.1, 0.45, 0, 150)
		burn(1.3 * (1 - k * 0.5), t)
		if k < 0.22 then
			ghostPose(1 - k * 3, t, p.cf)
		elseif c.once("fold") then
			for _, g in ghosts do g.model.Parent = nil end
			FX.Burst(p.cf.Position, "spark", 40, hex("D9B8FF"), aura, 30, 2, 0.5)
		end
		if c.once("l") then FX.SpeedLines(1.6, hex("E2CCFF")) end
		CameraRig.Look(pos + V(7, 3, 10), pos + V(0, 4, -3), 58, 8)
	end)
	for _, f in flames do f.m.Transparency = 1 end
	for _, g in ghosts do g.model.Parent = nil end
	FX.Sound("lunge", 0.8, 1.4)
	FX.Mood(hex("8E78C8"), -0.16, 0.08, -0.3)
	local landing = V(0, FLOOR + 2.8, -21.5) -- on top of the front row, if it still stands
	run(c, 3.75, function(k, _, t)
		-- blink positions around the boss, one per cut
		local n = math.min(8, math.floor(k * 9))
		local a = n * 2.4
		local at = BOSS + V(cos(a) * 11, sin(a * 1.7) * 5 - 2, 9)
		p.cf = CFrame.lookAt(at, BOSS) * A(0, 0, a)
		p.rh, p.lh = reach(-0.5, 0, -1.4, 0, 60), reach(0.5, 0, -1.4, 0, -60)
		if c.once("cut" .. n) then
			local cf = CFrame.new(BOSS + V(rng:NextNumber(-3, 3), rng:NextNumber(-4, 4), 7)) * A(0, 0, a * 1.9)
			FX.Cut(cf, 34, n % 3 == 0 and hex("35F08A") or hex("B06BFF"), 0.75 + (8 - n) * 0.09, 0.9)
			FX.Slash(cf * A(rad(90), 0, 0), 9, aura, 0.3)
			FX.Sound("slash", 0.85 + n * 0.06, 1.1)
			FX.Shake(0.9)
		end
		CameraRig.Look(V(lerp(-9, 9, smooth(k)), 9, -4), BOSS, 62, lerp(-9, 9, k))
	end)
	-- 4. back turned, blades going home
	FX.Mood(hex("A898D4"), -0.1, 0.1, -0.35)
	run(c, c.data.HitAt, function(k)
		p.cf = body(landing, pi, S, 0, rad(10))
		p.eyes, p.mouth, p.swords = "EyesShut", "MouthSmirk", 3
		p.rh, p.lh = reach(1.2, -0.55, 0.1, 0, lerp(-90, -160, out(k)), 0), reach(-1.2, -0.55, 0.1, 0, lerp(90, 160, out(k)), 0)
		CameraRig.Look(V(-3.5, 5.2, -9.5 + k * 0.6), V(0.5, 7.2, -26), 58, -3)
	end)
	-- click.
	FX.Sound("draw", 0.6, 1.4)
	FX.ImpactFrame(hex("B070FF"))
	FX.Mood()
	for i = 1, 9 do
		FX.Cut(CFrame.new(BOSS + V(0, 0, 6)) * A(0, 0, i * pi / 9 + 0.2), 46, i % 2 == 0 and aura or GREEN, 0.7, 1.3)
	end
	FX.Sound("boom", 0.8, 1.4)
	FX.Ring(CFrame.new(BOSS + V(0, 0, 5)) * A(pi / 2, 0, 0), 2, 26, aura, 0.7)
	FX.Burst(BOSS, "spark", 70, aura, GREEN, 60, 2.2, 0.9)
	FX.Shake(2.6)
	run(c, c.data.Duration, function(k)
		p.swords = 0
		CameraRig.Look(V(-3.5, 5.2, -8.9 + k * 2), V(0.5, 7.2, -26), 58 + k * 6, -3)
	end)
	for _, g in ghosts do g:Destroy() end
end

------------------------------------------------------------------ SORCERER
function scenes.GravityPull(c: Ctx)
	local p, S, pos = c.pose, c.S, c.pos
	local aim = c.data.AimPosition + V(0, 3, 0)
	local set = orb(c, BLUE, 1)
	FX.Mood(hex("9CC4FF"), -0.2, 0.25, -0.1)
	FX.Sound("wind", 0.7, 0.9, 1.6)
	run(c, 1.1, function(k, _, t)
		p.point, p.eyes, p.mouth = true, "EyesOpen", k > 0.5 and "MouthGrin" or "MouthSmirk"
		p.cf = body(pos, pi - 0.3, S, (0.9 + sin(t * 4) * 0.12) * out(k))
		p.rf, p.lf = reach(0.36, -1.4, 0.15, 25), reach(-0.36, -1.35, 0.3, 40)
		p.rh, p.lh = reach(0.95, 0.35, -1.0, 80, 0, 0), reach(-1.05, -0.75, 0.3)
		local tip = p.cf * (V(0.95, 1.55, -1.05) * S)
		local d = 0.4 + out(k) * 2.6
		set(tip, d)
		if math.floor(t * 14) ~= math.floor((t - 0.016) * 14) then
			-- streaks fall into the orb
			local dir = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			local s = FX.Box(CFrame.lookAt(tip + dir * 7, tip), V(0.12, 0.12, 2.2), hex("9FD0FF"), 0.1)
			FX.Fade(s, 0.28, { CFrame = CFrame.lookAt(tip + dir * 0.6, tip - dir), Size = V(0.04, 0.04, 0.5), Transparency = 0.2 }, "Quad", "In")
		end
		CameraRig.Look(pos + V(-4.2 + k, 2.8, 13.2 - k), pos + V(0.2, 5.5, 0), 50, 5)
	end)
	FX.Sound("lunge", 0.6)
	FX.Shake(0.5)
	local from = p.cf * (V(0.95, 1.55, -1.05) * S)
	run(c, c.data.Duration, function(k)
		p.cf = body(pos, lerp(pi - 0.3, 0, smooth(k * 2)), S, 0.9)
		p.rh = reach(0.5, 0.25, -1.45, 10)
		local e = smooth(k)
		set(from:Lerp(aim, e) + V(0, sin(e * pi) * 4, 0), 3 + e * 3)
		CameraRig.Look((pos + V(-8, 6, 13)):Lerp(pos + V(-10, 9, 16), e), (pos + V(-1, 5.5, 0)):Lerp(aim:Lerp(pos + V(0, 3, 0), 0.3), e), 60, 5 - 5 * e)
	end)
	FX.Mood()
end

function scenes.RepulsionBlast(c: Ctx)
	local p, S, pos = c.pose, c.S, c.pos
	local aim = c.data.AimPosition + V(0, 2.4, 0)
	local flat = V(aim.X - pos.X, 0, aim.Z - pos.Z)
	local yaw = flat.Magnitude > 1 and math.atan2(-flat.X, -flat.Z) or 0
	local fwd = CFrame.Angles(0, yaw, 0)
	local set = orb(c, RED, 1)
	FX.Mood(hex("FFB0A8"), -0.25, 0.25, -0.2)
	FX.Sound("boom", 0.3, 0.5)
	local tip = pos
	run(c, 1.25, function(k, _, t)
		p.point, p.eyes, p.mouth = true, "EyesOpen", "MouthSmirk"
		p.cf = body(pos, yaw, S, 0.7 * out(k))
		p.rf, p.lf = reach(0.36, -1.42, 0.1, 15), reach(-0.36, -1.38, 0.25, 30)
		p.rh, p.lh = reach(1.05, -0.12, -1.3, 0, 6, 0), reach(-1.15, -0.55, 0.2)
		tip = p.cf * (V(1.0, -0.02, -2.6) * S)
		-- swells, then collapses to a needle point
		local d = k < 0.6 and lerp(0.3, 2.5, out(k / 0.6)) or lerp(2.5, 0.6, inn((k - 0.6) / 0.4, 2))
		set(tip, d + sin(t * 40) * 0.07)
		if math.floor(t * 16) ~= math.floor((t - 0.016) * 16) then
			local dir = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
			FX.Bolt(tip + dir * d * 0.5, tip + dir * (d + 1.4), hex("FF9A8C"), 0.12, 0.5, 0.07)
			FX.Shake(0.15 + k * 0.4)
		end
		local cam = fwd * V(lerp(-6.4, -4.6, k), 1.6, -12.5)
		CameraRig.Look(pos + V(0, 1.2, 0) + cam, pos + fwd * V(1.0, 4.0, -1.2), lerp(50, 43, k), 5)
	end)
	run(c, c.data.HitAt, function(k)
		if c.once("fire") then
			FX.Flash(hex("FF4A4A"), 0.55, 0.25)
			FX.Sound("lunge", 0.5, 1.3)
			FX.SpeedLines(0.4, hex("FFC2B8"))
		end
		set(tip:Lerp(aim, inn(k, 2)), 2.2)
		p.cf = body(pos + fwd * V(0, 0, k * 0.8), yaw, S, 0.7)
		CameraRig.Look(pos + fwd * V(4, 6, 12), aim, 62, -4)
	end)
	set(V(0, -80, 0), 0.1)
	FX.ImpactFrame(RED)
	FX.Mood()
	FX.Sound("boom", 0.75, 1.5)
	FX.Shake(2.2)
	FX.Ring(aim - V(0, 2, 0), 2, 20, RED, 0.6)
	FX.Ring(CFrame.new(aim) * fwd * A(pi / 2, 0, 0), 1, 13, hex("FFB0A0"), 0.45, "FX_Ring")
	FX.Fade(FX.Ball(aim, 5, WHITE, 0), 0.35, { Size = V(17, 17, 17) })
	FX.Fade(FX.Ball(aim, 3, RED, 0.05), 0.6, { Size = V(38, 38, 38) })
	FX.Burst(aim, "spark", 90, hex("FFE0D0"), RED, 80, 2.6, 0.9)
	FX.Burst(aim, "fire", 40, hex("FFB08A"), RED, 40, 6, 0.7, V(0, 14, 0))
	FX.Puffs(aim - V(0, 1.5, 0), 10, 15, 2.4, hex("E8C4C4"), 0.8, 5)
	run(c, c.data.Duration, function(k, _, t)
		-- shockwaves keep rolling down the street, and the recoil slides him back
		for i = 1, 3 do
			if k > i * 0.2 and c.once("wave" .. i) then
				local at = aim + fwd * V(0, 0, -i * 6)
				FX.Ring(CFrame.new(at) * fwd * A(pi / 2, 0, 0), 2, 12 + i * 3, i % 2 == 0 and WHITE or RED, 0.4, "FX_Ring")
				FX.Bolt(at, at + V(rng:NextNumber(-12, 12), rng:NextNumber(4, 12), rng:NextNumber(-6, 6)), hex("FF9A8C"), 0.2, 1.6, 0.4)
				FX.Shake(1.6)
			end
		end
		p.cf = body(pos + fwd * V(0, 0, 0.8 + out(k) * 2.2), yaw, S, 0.7, rad(10) * (1 - k))
		CameraRig.Look(pos + fwd * V(6, 6 + k, 13 - k * 3), aim + fwd * V(2, 0, 2), 58 - k * 6, -4 + k * 6)
	end)
end

function scenes.VioletErasure(c: Ctx)
	local p, S = c.pose, 2.3
	local pos = c.pos -- right where the ball is
	p.scale = S
	FX.Mood(hex("8C96E0"), -0.3, 0.3, -0.3)
	local float = function(t: number) return 1.6 + sin(t * 3) * 0.12 end
	local function legs()
		p.rf, p.lf = reach(0.34, -1.4, 0.15, 25), reach(-0.34, -1.34, 0.32, 40)
	end
	-- 1. two fingers hook the blindfold and lift
	run(c, 0.75, function(k, _, t)
		legs()
		p.eyes, p.mouth = "EyesOpen", "MouthSmirk"
		p.cf = body(pos, pi, S, float(t) * out(k))
		p.rh, p.lh = reach(lerp(1.28, 0.62, smooth(k)), lerp(-0.3, 0.05, smooth(k)), lerp(-0.25, -1.12, smooth(k)), 60), reach(-1.2, -0.6, 0.15)
		CameraRig.Look(pos + V(1.5, 5.2, 11 - k * 2.5), pos + V(0, 5.6, 0), 46)
	end)
	-- 2. the eyes
	run(c, 1.55, function(k, _, t)
		legs()
		p.fold = out(k * 1.5)
		p.cf = body(pos, pi, S, float(t))
		p.rh = CFrame.new(V(0.62, 0.05 + p.fold * 0.55, -1.12):Lerp(V(1.35, -0.5, -0.2), smooth(seg(k, 0.4, 0.75)))) * A(rad(60), 0, 0)
		if k > 0.25 and c.once("eye") then
			FX.Sound("water", 0.5, 1)
			FX.Star(CFrame.new(p.cf * (V(-0.33, 0.2, -1.25) * S)), 3.2, hex("8FE0FF"), 0.5)
			FX.Flash(hex("BFEFFF"), 0.35, 0.4)
		end
		CameraRig.Look(pos + V(0, 5.3, lerp(8.2, 6.6, out(k))), pos + V(0, 5.45, 0), 36)
	end)
	-- 3. blue on one hand, red on the other
	local setB, setR = orb(c, BLUE, 1), orb(c, RED, 1)
	run(c, 2.6, function(k, _, t)
		legs()
		p.fold, p.mouth = 1, "MouthGrin"
		p.cf = body(pos, pi, S, float(t))
		p.rh, p.lh = reach(1.75, 0.15, -0.35, 80), reach(-1.75, 0.15, -0.35, 80)
		local d = out(k * 1.4) * 3.4
		setB(p.cf * (V(2.0, 1.15, -0.5) * S), d + sin(t * 30) * 0.08)
		setR(p.cf * (V(-2.0, 1.15, -0.5) * S), d + cos(t * 30) * 0.08)
		if c.once("b") then FX.Sound("wind", 0.6, 1, 2.4) end
		if k > 0.12 and c.once("r") then FX.Sound("boom", 0.4, 0.5) end
		CameraRig.Look(pos + V(0, 3.2, 14.5 - k), pos + V(0, 6, 0), 56, lerp(-3, 3, k))
	end)
	-- 4. they collapse into each other
	local setP = orb(c, PURPLE, 1)
	run(c, 3.6, function(k, _, t)
		legs()
		p.cf = body(pos, lerp(pi, 0, smooth(seg(k, 0.55, 1))), S, float(t))
		local turn = smooth(seg(k, 0.55, 1))
		local centre = pos + V(0, 8.6, lerp(1.2, -4.5, turn))
		local close = 1 - smooth(seg(k, 0, 0.5))
		local a = k * 15
		p.rh, p.lh = reach(0.75, 0.6, -1.2, 70), reach(-0.75, 0.6, -1.2, 70)
		if k < 0.5 then
			setB(centre + V(cos(a), sin(a) * 0.5, sin(a)) * 5.2 * close, 3.4 - k)
			setR(centre - V(cos(a), sin(a) * 0.5, sin(a)) * 5.2 * close, 3.4 - k)
			FX.Shake(0.2 + k)
		else
			if c.once("merge") then
				setB(V(0, -80, 0), 0.1)
				setR(V(0, -80, 0), 0.1)
				FX.ImpactFrame(PURPLE)
				FX.Sound("boom", 0.5, 1.3)
				FX.Ring(CFrame.new(centre) * A(pi / 2, 0, 0), 1, 13, PURPLE, 0.6)
				FX.Shake(1.8)
				FX.Mood(hex("A88CF0"), -0.3, 0.2, -0.2)
			end
			setP(centre, lerp(2.2, 5.5, out(seg(k, 0.5, 1))) + sin(t * 34) * 0.2)
			if math.floor(t * 18) ~= math.floor((t - 0.016) * 18) then
				local dir = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit
				FX.Bolt(centre + dir * 2, centre + dir * 7, hex("E2BFFF"), 0.14, 1.2, 0.22)
			end
		end
		local ca = lerp(0.1, 1.9, smooth(k))
		CameraRig.Look(pos + V(sin(ca) * 15, 4.5, cos(ca) * 15), pos + V(0, 7, -1), 56, 4)
	end)
	-- 5. released; the street ahead simply stops existing
	local from = pos + V(0, 8.6, -4.5)
	local travel = c.data.HitAt - 3.6
	run(c, c.data.HitAt, function(k, _, t)
		if c.once("go") then
			FX.Sound("lunge", 0.4, 1.6)
			FX.Flash(hex("C88CFF"), 0.5, 0.3)
			FX.SpeedLines(travel, hex("E8D0FF"))
		end
		p.point = true
		p.cf = body(pos + V(0, 0, out(k) * 1.2), 0, S, 1.6)
		p.rh = reach(0.35, 0.3, -1.45)
		local at = from:Lerp(BOSS + V(0, -2, 4), inn(k, 1.6))
		local d = lerp(5.5, 15, k)
		setP(at, d + sin(t * 40) * 0.3)
		FX.Shake(0.8 + k)
		if math.floor(t * 20) ~= math.floor((t - 0.016) * 20) then
			FX.Ring(V(at.X, FLOOR + 0.3, at.Z), 2, 9, PURPLE, 0.4)
			FX.Burst(at, "spark", 10, hex("F0D8FF"), PURPLE, 30, 1.6, 0.5)
		end
		CameraRig.Look(pos + V(12, 7 + k * 3, 17 + k * 3), (pos + V(2, 7, -8)):Lerp(at + V(0, 1, 0), smooth(k) * 0.75), 60, 3)
	end)
	setP(V(0, -80, 0), 0.1)
	FX.ImpactFrame(PURPLE)
	FX.Flash(WHITE, 0.9, 0.55)
	FX.Mood()
	FX.Sound("boom", 0.55, 1.8)
	FX.Shake(3)
	FX.Fade(FX.Ball(BOSS, 12, PURPLE, 0.05), 0.8, { Size = V(64, 64, 64) })
	FX.Ring(V(BOSS.X, FLOOR + 0.4, BOSS.Z + 6), 3, 36, PURPLE, 0.9)
	FX.Ring(CFrame.new(BOSS + V(0, 0, 4)) * A(pi / 2, 0, 0), 3, 30, hex("E2BFFF"), 0.7, "FX_Ring")
	run(c, c.data.Duration, function(k)
		CameraRig.Look(pos + V(12, 10 + k * 3, 20 + k * 3), (pos + V(2, 7, -8)):Lerp(BOSS + V(0, 0, 4), 0.75), 60 + k * 4, 3 - 3 * k)
	end)
	p.fold = 0
end

------------------------------------------------------------------ RUBBER
function scenes.StretchPunchChain(c: Ctx)
	local p, S, pos = c.pose, c.S, c.pos
	local aim = c.data.AimPosition + V(0, 2, 0)
	FX.Mood(hex("FFE9C8"), -0.05, 0.2, 0.1)
	-- 1. winds the arm up like a propeller
	run(c, 0.7, function(k, _, t)
		p.eyes, p.mouth = "EyesOpen", "MouthGrin"
		p.cf = body(pos, pi - 0.2, S, math.abs(sin(t * 12)) * 0.25)
		local a = inn(k, 1.6) * 34
		p.rh = reach(1.3, cos(a) * 1.7, sin(a) * 1.7)
		p.lh = reach(-1.1, -0.1, -0.8)
		if math.floor(a / pi) ~= math.floor((a - 0.9) / pi) then
			FX.Sound("slash", 0.7 + k, 0.4)
		end
		CameraRig.Look(pos + V(2.4, 3.2, 9.5), pos + V(0, 3.6, 0), 52, -6)
	end)
	-- 2. arm snaps far behind him
	local back = V(1.1, 0.1, 5.2)
	run(c, 1.05, function(k)
		p.cf = body(pos, 0, S, 0, rad(-14) * out(k))
		p.rh = CFrame.new(V(1.2, 0, 0):Lerp(back, out(k, 4)))
		p.armWidth = lerp(0.13, 0.08, k)
		p.squash = V(0.95, 0.95, 1.14)
		if c.once("s") then FX.Sound("jump", 0.6, 1.2) FX.SpeedLines(0.7) end
		CameraRig.Look(pos + V(9.5, 3.2, 3.5), pos + V(0, 3.2, 1.5), 60, 5)
	end)
	-- 3. ...and it arrives
	run(c, c.data.Duration, function(k)
		local tip = p.cf:PointToObjectSpace(aim) / S
		local e = k < 0.55 and inn(k / 0.55, 2) or 1 - smooth((k - 0.55) / 0.45) * 0.8
		p.rh = CFrame.new(back:Lerp(tip, e))
		p.cf = body(pos, 0, S, 0, rad(-22))
		p.mouth = "MouthOpen"
		if k > 0.5 and c.once("hit") then
			FX.Sound("land", 0.7, 1.6)
			FX.Star(CFrame.new(aim + V(0, 1, 2)), 6, hex("FFE27A"), 0.4)
			FX.Ring(aim - V(0, 1.6, 0), 1, 9, WHITE, 0.4)
			FX.Shake(1)
		end
		CameraRig.Look(pos + V(5, 6, 12), (pos + V(0, 3, -3)):Lerp(aim, 0.6), 62)
	end)
	FX.Mood()
end

function scenes.InflatedGiantForm(c: Ctx)
	local p, S, pos = c.pose, c.S, c.pos
	local big = S * (c.data.RadiusMult or 2.4)
	FX.Mood(hex("FFEBD0"), -0.06, 0.2, 0.08)
	-- 1. looks at his thumb. bites it.
	run(c, 0.85, function(k)
		p.eyes = k < 0.55 and "EyesOpen" or "EyesShut"
		p.mouth = k < 0.5 and "MouthOpen" or "MouthBlow"
		p.cf = body(pos, pi - 0.15, S, 0, rad(4) * sin(k * pi))
		local e = smooth(k / 0.5)
		p.rh = CFrame.new(V(1.28, -0.3, -0.25):Lerp(V(0.16, -0.62, -1.3), e)) * A(rad(70) * e, rad(30) * e, 0)
		p.lh = reach(-1.15, -0.75, 0.1)
		if k > 0.52 then
			if c.once("bite") then
				FX.Sound("tick", 0.6, 1.4)
				FX.Star(CFrame.new(p.cf * (V(-0.12, -0.3, -1.5) * S)), 1.4, hex("FFE27A"), 0.35)
				FX.Text(p.cf * (V(0.9, 0.7, -1.2) * S), "CHOMP!", WHITE, 34, 0.7)
				FX.Shake(0.4)
			end
			p.squash = V(1, 1, 1) + V(1, -1, 1) * 0.07 * sin((k - 0.52) * 40) * (1 - k)
		end
		CameraRig.Look(pos + V(1.4, 3.6, 8.6 - k * 1.8), pos + V(0.2, 3.3, 0), 44, 3)
	end)
	-- 2. blows: three huge breaths, each one lands as a jump in size
	run(c, 2.35, function(k, _, t)
		local puffs = 3
		local x = k * puffs
		local i = math.min(puffs - 1, math.floor(x))
		local f = x - i
		if c.once("puff" .. i) then
			FX.Sound("wind", 1.2 - i * 0.2, 1.1, 0.5)
			FX.Sound("jump", 0.55 - i * 0.1, 1.2)
		end
		-- cheeks fill first (wide squash), then the air runs into the body
		local swell = seg(f, 0.35, 0.7)
		local scale = lerp(S, big, (i + out(swell, 2)) / puffs)
		local wob = math.exp(-seg(f, 0.45, 1) * 4) * sin(f * 26) * 0.13 * (f > 0.4 and 1 or 0)
		local cheek = sin(seg(f, 0, 0.45) * pi) * 0.16
		p.scale = scale
		local fat = 0.24 * (i + out(swell, 2)) / puffs -- rounder with every breath
		p.squash = V(1 + fat + cheek + wob, 1 - cheek * 0.7 - wob, 1 + fat + cheek * 0.5 + wob)
		p.eyes, p.mouth = "EyesShut", "MouthBlow"
		local fit = S / scale -- hands and feet stay small-ish while the body balloons
		p.cf = body(pos, pi - 0.15, scale, 0, 0)
		p.rh = CFrame.new(0.16, -0.60, -1.22 - fat - cheek * 0.4) * A(rad(70), rad(30), 0)
		p.lh = reach(-1.25 - fat, -0.2 + k * 0.5, 0)
		p.limb = fit ^ 0.62
		p.armWidth = 0.13 * p.limb
		-- thumb stays sealed to the lips however far they travel
		p.rh = CFrame.new(0.16 * p.limb, -0.40 - 0.20 * p.limb, -0.93 * (1 + fat + cheek * 0.5 + wob) - 0.29 * p.limb) * A(rad(70), rad(30), 0)
		if f > 0.38 and c.once("pop" .. i) then
			FX.Puffs(pos, 6 + i * 2, scale * 2.2, 1.2 + i * 0.4, WHITE, 0.55)
			FX.Shake(0.4 + i * 0.3)
		end
		-- the lens barely retreats, so the body visibly fills the street
		local d = lerp(12.5, 23, smooth(k))
		CameraRig.Look(pos + V(d * 0.18, lerp(3.0, 4.2, k), d), pos + V(0, lerp(4.2, big * 1.5, smooth(k)), 0), 56, 3 - 5 * k)
	end)
	-- 3. ta-da
	run(c, c.data.Duration, function(k)
		local q = math.exp(-k * 4) * sin(k * 22) * 0.12
		p.scale, p.limb, p.armWidth = big, (S / big) ^ 0.62, 0.09
		p.squash = V(1.22 + q, 1 - q, 1.22 + q)
		p.eyes, p.mouth = "EyesHappy", "MouthGrin"
		p.cf = body(pos, lerp(pi - 0.15, pi * 0.25, smooth(k)), big, sin(k * pi) * 5)
		p.rh, p.lh = reach(1.65, 0.6, -0.1), reach(-1.65, 0.6, -0.1)
		if c.once("d") then FX.Sound("jump", 0.4, 1.4) end
		CameraRig.Look(pos + V(3.4, 6 + k * 10, 23 + k * 5), pos + V(0, big * 1.6, 0), 54, -2)
	end)
	FX.Mood()
end

function scenes.SkyfallGiantFist(c: Ctx)
	local rig, p, S = c.rig, c.pose, 2.3
	local pos = c.pos -- right where the ball is
	p.scale = S
	-- 1. the drums: heartbeats against a dimmed city
	FX.Mood(hex("C8B8C0"), -0.35, 0.25, -0.8)
	run(c, 1.3, function(k, _, t)
		local beat = math.floor(t / 0.42)
		local f = (t % 0.42) / 0.42
		if c.once("beat" .. beat) then
			FX.Sound("boom", 1.5, 0.9)
			FX.Sound("land", 0.5, 1.5)
			FX.Ring(pos + V(0, 0.3, 0), 1, 9 + beat * 3, WHITE, 0.45, "FX_Ring")
			FX.Shake(0.7)
		end
		local th = math.exp(-f * 5) * 0.12
		p.eyes, p.mouth = "EyesShut", "MouthSmirk"
		p.cf = body(pos, pi, S, 0, rad(16))
		p.squash = V(1 + th, 1 - th, 1 + th)
		p.rh, p.lh = reach(1.2, -0.7, -0.1), reach(-1.2, -0.7, -0.1)
		CameraRig.Look(pos + V(0, 3.4, 12 - k * 3 - th * 6), pos + V(0, 4, 0), 48)
	end)
	-- 2. white
	FX.Flash(WHITE, 1, 0.3)
	FX.ImpactFrame(hex("FFE9A8"))
	FX.Mood(hex("FFF4E4"), 0.02, 0.2, 0.15)
	rig:SetForm("RubberAwakened")
	FX.Sound("boom", 0.7, 1.4)
	FX.Ring(pos + V(0, 0.3, 0), 2, 26, WHITE, 0.8)
	FX.Puffs(pos - V(0, 0, 7), 9, 12, 1.4, WHITE, 0.9, 4)
	FX.Shake(1.8)
	run(c, 2.35, function(k, _, t)
		local hop = math.abs(sin(t * 9)) * 1.1
		p.eyes, p.mouth = "EyesHappy", "MouthGrin"
		p.cf = body(pos, pi + sin(t * 9) * 0.25, S, hop, rad(6))
		p.squash = V(1, 1, 1) + V(-1, 1, -1) * 0.12 * sin(t * 18)
		p.rh, p.lh = reach(1.35, 0.75 + sin(t * 18) * 0.25, -0.3), reach(-1.35, 0.75 - sin(t * 18) * 0.25, -0.3)
		if math.floor(t * 5) ~= math.floor((t - 0.016) * 5) then
			FX.Text(pos + V(rng:NextNumber(-6, 6), rng:NextNumber(6, 10), 1), "HA HA!", hex("FFE9A8"), 30, 0.6)
			FX.Sound("jump", 1.3, 0.6)
		end
		CameraRig.Look(pos + V(lerp(-4, 4, k), 3, 11), pos + V(0, 5, 0), 54, sin(t * 9) * 3)
	end)
	-- 3. leaps over the crossing; the fist grows and grows
	local sky = V(pos.X * 0.4, 40, clamp(pos.Z - 1, 2, 20))
	local fist = keep(c, FX.Prop("GiantFist", CFrame.new(0, -80, 0), 1))
	local fbase = fist.Size
	local flame = keep(c, FX.Mesh("FX_Flame", CFrame.new(0, -80, 0), 1, hex("FF3A1E"), 0.35))
	local flbase = flame.Size
	local dir = (BOSS - sky).Unit
	-- a swollen moon hangs behind him so the black fist reads as a silhouette
	local moon = keep(c, FX.Ball(sky + V(-0.9, 2.6, 18), 1, WHITE, 1))
	local bb = Instance.new("BillboardGui") -- a drawn disc: a sphere part shows its facets at this size
	bb.Size, bb.LightInfluence, bb.Brightness, bb.MaxDistance = UDim2.fromScale(27, 27), 0, 1, 1000
	bb.Parent = moon
	local disc = Instance.new("Frame")
	disc.Size, disc.BorderSizePixel, disc.BackgroundColor3 = UDim2.fromScale(1, 1), 0, WHITE
	disc.Parent = bb
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = disc
	local shade = Instance.new("UIGradient")
	shade.Color, shade.Rotation = ColorSequence.new(hex("FF5A3C"), hex("8E1230")), 70
	shade.Parent = disc
	local rim = Instance.new("Highlight")
	rim.FillTransparency, rim.OutlineColor, rim.DepthMode = 1, hex("FF6A3C"), Enum.HighlightDepthMode.Occluded
	rim.Parent = fist
	local heat = Instance.new("PointLight")
	heat.Color, heat.Range, heat.Brightness = hex("FF8A5A"), 22, 1
	heat.Parent = fist
	local function setFist(at: Vector3, size: number, t: number)
		fist.Size = fbase * size
		local cf = CFrame.lookAt(at, at + dir)
		fist.CFrame = cf * CFrame.new(V(-0.02, -0.01, 1.1) * size) * FX.FLIP
		flame.Size = flbase * V(size * 0.62, size * 1.15, size * 0.62)
		flame.CFrame = cf * A(rad(90), 0, 0) * A(0, t * 7, 0)
		-- the giant fist stands in for the hand: aim the arm at its wrist
		local wrist = p.cf:PointToObjectSpace((cf * CFrame.new(0, 0, 3.0 * size)).Position) / p.scale
		p.rh = CFrame.new(wrist)
	end
	run(c, 2.75, function(k)
		if c.once("j") then
			FX.Sound("jump", 0.7, 1.6)
			FX.Puffs(pos, 9, 8, 2, WHITE, 0.7)
		end
		p.eyes, p.mouth = "EyesOpen", "MouthGrin"
		p.cf = CFrame.new(pos:Lerp(sky, out(k))) * A(rad(-20), k * pi * 3, 0)
		p.squash = V(0.86, 1.22, 0.86)
		local at = pos:Lerp(sky, out(k))
		CameraRig.Look(pos:Lerp(sky, out(k) * 0.8) + V(-5, -3, 12), at, 62)
	end)
	run(c, 3.75, function(k, _, t)
		local size = lerp(1, 5.6, k < 0.33 and out(k / 0.33) * 0.35 or k < 0.66 and 0.35 + out((k - 0.33) / 0.33) * 0.3 or 0.65 + out((k - 0.66) / 0.34) * 0.35)
		for i = 0, 2 do
			if k >= i / 3 and c.once("grow" .. i) then
				FX.Sound("jump", 0.45 - i * 0.08, 1.6)
				FX.Sound("boom", 0.5, 0.8)
				FX.Shake(1)
			end
		end
		p.cf = CFrame.lookAt(sky, BOSS) * A(rad(-8), 0, 0)
		p.squash = Vector3.one
		p.eyes, p.mouth = "EyesOpen", k > 0.6 and "MouthOpen" or "MouthGrin"
		p.lh = reach(-1.2, 0.2, -0.7)
		p.armWidth = 0.13 + k * 0.32
		setFist(sky + V(-7 - k * 3.5, 4 + k * 2.5, 4), size, t)
		if math.floor(t * 16) ~= math.floor((t - 0.016) * 16) then
			local a = fist.Position + V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit * size * 1.4
			FX.Bolt(a, a + V(rng:NextNumber(-7, 7), rng:NextNumber(-7, 7), rng:NextNumber(-4, 4)), k > 0.5 and hex("FF3A2E") or hex("201018"), 0.14, 1.6, 0.35)
		end
		CameraRig.Look(sky + V(lerp(4, 1, k), -3, lerp(-9.5, -18, smooth(k))), sky + V(lerp(-1, -4.6, k), 0.8 + k * 1.9, 0), 60, lerp(8, -5, k))
	end)
	-- 4. down it comes
	run(c, c.data.HitAt, function(k, _, t)
		if c.once("slam") then
			FX.SpeedLines(1)
			FX.Sound("wind", 0.6, 1.5, 0.8)
			FX.Sound("lunge", 0.4, 1.6)
		end
		p.armWidth = 0.45
		setFist((sky + V(-10.5, 6.5, 4)):Lerp(BOSS + V(0, -1, 5), inn(k, 2)), 5.6, t)
		FX.Shake(0.6 + k)
		CameraRig.Look((fist.Position + V(-15, -7, -13)):Lerp(V(-15, 7, 9), smooth(k * 1.15)), fist.Position:Lerp(BOSS + V(0, 2, 0), inn(k, 4)), 62, 5)
	end)
	FX.ImpactFrame(hex("FF5040"))
	FX.Flash(WHITE, 0.85, 0.4)
	FX.Mood()
	FX.Sound("boom", 0.45, 2)
	FX.Shake(3)
	FX.Ring(V(0, FLOOR + 0.4, BOSS.Z + 6), 3, 44, WHITE, 1)
	FX.Ring(V(0, FLOOR + 1, BOSS.Z + 6), 3, 30, hex("FF5040"), 0.8)
	FX.Puffs(V(0, FLOOR + 1, BOSS.Z + 8), 14, 24, 4, hex("EDE6E8"), 1.2, 6)
	FX.Burst(BOSS, "spark", 80, hex("FFE9A8"), RED, 80, 2.6, 1)
	run(c, c.data.Duration, function(k, _, t)
		setFist(BOSS + V(0, -1, 5), 5.6, t)
		flame.Transparency = 0.15 + k * 0.85
		CameraRig.Look(V(-15 + k * 5, 7 + k * 14, 9 + k * 14), BOSS, 66)
	end)
	FX.Fade(fist, 0.25, { Size = fist.Size * 0.05 }, "Back", "In")
	rig:SetForm("RubberCaptain")
	FX.Puffs(sky, 5, 4, 1.5, WHITE, 0.5)
end

local helpers = {
	run = run, keep = keep, orb = orb, body = body, reach = reach,
	out = out, inn = inn, smooth = smooth, lerp = lerp, seg = seg,
}
local roster = require(script.Parent:WaitForChild("AnimeScenes"))(helpers)
local fusions = require(script.Parent:WaitForChild("FusionShow"))(helpers)
local STAGE = Vector3.new(0, FLOOR, GameConfig.ARENA_ORIGIN.Z + 15) -- the open part of the street, where a fusion meets

------------------------------------------------------------------ driver
-- Players, projectiles and leftover smoke stay out of the picture. Obstacles never vanish: the performer
-- hops on top of whatever is around the ball, and blocks right before the lens only turn to glass.
local function hideList(): { BasePart }
	local list = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			for _, d in pl.Character:GetDescendants() do
				if d:IsA("BasePart") then table.insert(list, d) end
			end
		end
	end
	for _, d in FX.Folder:GetChildren() do
		if d.Name == "LocalPaddle" then
			for _, q in d:GetDescendants() do
				if q:IsA("BasePart") then table.insert(list, q) end
			end
		elseif d:IsA("BasePart") then
			table.insert(list, d) -- leftover smoke and debris from play
		end
	end
	for _, d in (Workspace :: any).World.Arena.Effects:GetDescendants() do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
	return list
end
-- height the performer stands at, and the blocks to turn to glass
local function footing(x: number, z: number, scale: number): (number, { BasePart })
	local lift, glass = 0, {}
	local reachX, reachZ = 3 + scale, 1.6 + scale
	for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
		if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
			local half = b.ExtentsSize / 2
			local dx, dz = math.abs(b.Position.X - x) - half.X, b.Position.Z - z
			if dx < scale and math.abs(dz) - half.Z < scale then
				lift = math.max(lift, b.Position.Y + half.Y - FLOOR)
			elseif dx < reachX and dz > 0 and dz < reachZ + 14 then
				table.insert(glass, b)
			end
		end
	end
	return lift, glass
end

local playing: any = nil -- what the scene on stage was called with
-- `team`: the balls of a fusion, { rig, part, heroId, at }, the first one being `rig`.
function SkillShow.Play(data: any, rig: any, team: { any }?)
	local hero = GameConfig.HeroById[data.HeroId]
	local scene = roster[data.SkillId] or scenes[data.Behavior]
	if team then
		scene = fusions[data.Fusion.Id] or #team == 2 and fusions.Duo or nil -- a pair without a scene of its own
	end
	if not scene or SkillShow.Active then
		return
	end
	SkillShow.Active = true
	playing = data
	SkillShow.Skill = data.SkillId -- whose scene it is: the sword domain stays in its own caster's picture
	Audio.Voice = SOUNDS_LIKE[team and data.Fusion.Id or data.SkillId or ""] or (team or not Fusion.LaterElementOf[data.HeroId]) and Fusion.ElementOf[data.HeroId] or nil
	Audio.Duck(true)
	local done: { [string]: boolean } = {}
	local pose = OrbHero.Rest()
	pose.scale = math.min(rig.pose.scale, GameConfig.BALL_RADIUS * 0.77) -- a cast while still ballooned starts at normal size
	rig.puppet, rig.pose = true, pose
	local spot: Vector3 = team and #team > 1 and STAGE or data.BallPosition
	local lift, glass = footing(spot.X, spot.Z, data.SkillKey == "R" and 2.3 or pose.scale)
	local ground = V(spot.X, FLOOR + lift, spot.Z)
	local crew: { any } = { { rig = rig, pose = pose, home = ground, hero = hero, size = pose.scale } }
	for i, a in team or {} do
		if i > 1 then
			local p = OrbHero.Rest()
			p.scale = GameConfig.BALL_RADIUS * 0.77
			a.rig.puppet, a.rig.pose = true, p
			crew[i] = { rig = a.rig, pose = p, hero = GameConfig.HeroById[a.heroId], size = p.scale }
		end
		crew[i].home = V(a.at.X, FLOOR + (footing(a.at.X, a.at.Z, crew[i].size)), a.at.Z)
	end
	CameraRig.Bounds = { X = 37, MinZ = -40, MaxZ = 50 }
	local c: Ctx = {
		t0 = os.clock() - (data.Elapsed or 0), rig = rig, pose = pose, S = pose.scale, pos = ground, data = data, trash = {},
		crew = crew, beats = team and data.Fusion.Beats or {},
		once = function(key: string): boolean
			if done[key] then return false end
			done[key] = true
			return true
		end,
	}
	local hidden = hideList()
	for _, a in crew do
		a.motion = Motion.new(a.rig, a.hero and a.hero.Color or data.Color)
	end
	-- neutral key light riding beside the lens, so skin stays skin under coloured technique light
	local key = keep(c, FX.Ball(V(0, -60, 0), 0.2, WHITE, 1))
	local keyLight = Instance.new("PointLight")
	keyLight.Color, keyLight.Range, keyLight.Brightness = hex("FFF1E4"), 30, rig.cel and 0.3 or 0.8 -- cel shading is painted in, so it needs less
	keyLight.Parent = key
	local ballLights: { Light } = {}
	for _, a in team or { { part = data.BallPart } } do
		local l = a.part and a.part:FindFirstChildWhichIsA("PointLight")
		if l then
			table.insert(ballLights, l)
		end
	end
	local lights: { Light } = {} -- shields glow in team colours; keep that off the actor's face
	for _, h in hidden do
		for _, q in h:GetChildren() do
			if q:IsA("Light") and q.Enabled then
				q.Enabled = false
				table.insert(lights, q)
			end
		end
	end
	local flames: { any } = {} -- burning wrecks keep emitting even when the part is hidden
	for _, q in (Workspace :: any).World.Arena.Effects:GetDescendants() do
		if (q:IsA("ParticleEmitter") or q:IsA("Fire") or q:IsA("Smoke") or q:IsA("Trail") or q:IsA("Light")) and q.Enabled then
			q.Enabled = false
			table.insert(flames, q)
		end
	end
	local hideConn = RunService.RenderStepped:Connect(function()
		local actor = pose.cf.Position
		local lens = CameraRig.Override
		if lens then
			local dir = lens.Position - actor
			key.CFrame = CFrame.new(actor + dir.Unit * math.min(dir.Magnitude * 0.7, 9 * pose.scale / 2) + V(0, 3, 0))
		end
		for _, l in ballLights do
			l.Enabled = false
		end
		for _, p in hidden do
			p.LocalTransparencyModifier = 1
		end
		if lens and lens.Position.Z > ground.Z then -- only while they really are in front of the lens
			for _, p in glass do
				p.LocalTransparencyModifier = lens.Position.Y < p.Position.Y + 4 and 0.7 or 0
			end
		end
	end)
	local ok, err = pcall(scene, c)
	if not ok and not data.Stop then
		warn("[SkillShow] " .. tostring(data.SkillId or data.Behavior) .. ": " .. tostring(err))
	end
	hideConn:Disconnect()
	for _, l in ballLights do
		l.Enabled = true
	end
	for _, l in lights do
		l.Enabled = true
	end
	for _, q in flames do
		q.Enabled = true
	end
	for _, p in hidden do
		p.LocalTransparencyModifier = 0
	end
	for _, p in glass do
		p.LocalTransparencyModifier = 0
	end
	for _, t in c.trash do
		t:Destroy()
	end
	FX.Mood()
	for _, a in crew do
		a.motion:Destroy()
		a.rig.pose.squash = Vector3.one
		a.rig.puppet = false
	end
	CameraRig.Release()
	Audio.Voice = nil
	Audio.Duck(false)
	SkillShow.Active = false
	playing = nil
end

-- Cuts the scene off: it cleans up after itself on its next frame.
function SkillShow.Stop()
	if playing then
		playing.Stop = true
	end
end

return SkillShow
