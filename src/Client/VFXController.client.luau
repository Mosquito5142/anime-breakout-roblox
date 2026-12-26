--!strict
-- Moment-to-moment match effects and boss telegraphs. Skill cutscenes live in SkillShow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V, hex = Vector3.new, Color3.fromHex
local WHITE, RED, INK, GOLD = Color3.new(1, 1, 1), hex("FF2A3C"), hex("1A1016"), hex("FFCF4A")
local rng = FX.Rng

local budget, budgetAt = 0, 0
local function affordable(): boolean -- caps simultaneous debris when a whole wall goes at once
	local now = os.clock()
	if now - budgetAt > 0.12 then
		budget, budgetAt = 0, now
	end
	budget += 1
	return budget <= 12
end

local function debris(pos: Vector3, color: Color3, sliced: boolean)
	if sliced then
		-- the block parts along the cut
		for _, s in { -1, 1 } do
			local p = FX.Box(CFrame.new(pos + V(s * 1.4, 0, 0)), V(2.6, 2.1, 2.4), color, 0)
			p.Material = Enum.Material.Concrete
			FX.Tween(p, 0.55, { CFrame = CFrame.new(pos + V(s * 4.6, 2.2, rng:NextNumber(-2, 2))) * CFrame.Angles(s * 1.2, 0.6, -s * 1.9) }, "Quad")
			FX.Fade(p, 0.6, { Size = V(1.2, 1, 1.1) }, "Quad", "In")
		end
	else
		for i = 1, 5 do
			local d = V(rng:NextNumber(-1, 1), rng:NextNumber(0.5, 1.3), rng:NextNumber(-1, 1))
			local s = rng:NextNumber(0.5, 1.2)
			local p = FX.Box(CFrame.new(pos + d), V(s, s * 0.8, s), i % 2 == 0 and color or color:Lerp(INK, 0.45), 0)
			p.Material = Enum.Material.Concrete
			FX.Fade(p, rng:NextNumber(0.45, 0.7), { Size = V(0.1, 0.1, 0.1), CFrame = CFrame.new(pos + d * rng:NextNumber(3, 6)) * CFrame.Angles(d.X * 5, d.Y * 5, d.Z * 5), Transparency = 0.1 }, "Quad")
		end
	end
	FX.Puffs(pos, 3, 2.6, 0.9, hex("CFC9D6"), 0.45)
end

local on: { [string]: (any, Vector3) -> () } = {}

function on.BlockBreak(d, pos)
	if not affordable() then
		return
	end
	debris(pos, d.Color or WHITE, d.Sliced == true)
	FX.Sound("rock", rng:NextNumber(0.8, 1.15), 0.7)
	if d.IsBomb then
		FX.Sound("boom", 1.1)
		FX.Fade(FX.Ball(pos, 3, hex("FF8A2E"), 0.05), 0.4, { Size = V(17, 17, 17) })
		FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 1, 11, hex("FFB347"), 0.45)
		FX.Puffs(pos, 7, 9, 2, hex("4A4250"), 0.8, 4)
		FX.Burst(pos, "fire", 16, hex("FFE07A"), hex("FF5A1E"), 26, 3, 0.5)
		FX.Shake(1)
	elseif d.BlockType == "Energy" then
		FX.Burst(pos, "spark", 14, hex("DFFBFF"), hex("45D7FF"), 24, 1.4, 0.6)
		FX.Star(CFrame.new(pos + V(0, 2, 0)) * CFrame.Angles(math.rad(-60), 0, 0), 3, hex("7DEBFF"), 0.35)
	end
end

FX.World = on; -- the skill preview plays block hits through the same code
function on.BlockHit(d, pos)
	if affordable() then
		FX.Burst(pos + V(0, 1, 0), "spark", 6, WHITE, d.Color or GOLD, 18, 0.9, 0.3)
		FX.Sound("tick", 1.4, 0.5)
	end
end

function on.BossHit(d, pos)
	local big = (d.Damage or 0) >= 100
	if (d.Damage or 0) <= 24 then -- one of a storm of small hits: numbers rain all over the boss, each one light
		FX.Text(pos + V(rng:NextNumber(-11, 11), rng:NextNumber(-9, -1), 4), tostring(d.Damage or ""), WHITE, 36, 0.6)
		FX.Burst(pos + V(rng:NextNumber(-4, 4), rng:NextNumber(-3, 5), 0), "spark", 6, WHITE, hex("B04BFF"), 26, 1.3, 0.35)
		FX.Sound("land", 0.8, 0.35)
		return
	end
	FX.Text(pos + V(rng:NextNumber(-3, 3), 5, 0), tostring(d.Damage or ""), big and GOLD or WHITE, big and 60 or 32, big and 1.2 or 0.7)
	FX.Burst(pos + V(0, 2, 0), "spark", big and 30 or 10, WHITE, hex("B04BFF"), big and 44 or 24, 1.5, 0.5)
	FX.Sound("land", 0.6, 0.9)
	FX.Shake(big and 1.4 or 0.3)
end

function on.HeartLost()
	FX.Flash(RED, 0.35, 0.5)
	FX.Shake(1.2)
	FX.Sound("hurt", 0.8, 1)
end

function on.PerfectDodge(_, pos)
	FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 1, 9, GOLD, 0.45)
	FX.Text(pos + V(0, 5, 0), "หลบสวย!  +25", GOLD, 38, 1)
	FX.Sound("chime", 1.2)
end

function on.PlayerStunned(_, pos)
	FX.Burst(pos + V(0, 3, 0), "spark", 16, GOLD, RED, 20, 1.2, 0.6)
	FX.Text(pos + V(0, 5, 0), "ติดสตั้น!", RED, 40, 1)
	FX.Flash(hex("7A0F1E"), 0.3, 0.35)
	FX.Shake(1.2)
end

function on.Dash(d, pos)
	local c = d.Color or WHITE
	for i = -1, 1 do
		FX.Fade(FX.Box(CFrame.new(pos + V(0, 1 + i, 0)), V(9, 0.18, 0.18), c, 0.2), 0.25, { Size = V(16, 0.03, 0.03) })
	end
	FX.Puffs(V(pos.X, FLOOR + 0.5, pos.Z), 4, 4, 1, hex("CFC9D6"), 0.4)
	FX.Sound("lunge", 1.4, 0.5)
end

function on.AlleyOop(d, pos)
	local c = d.Color or GOLD
	FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 1, 9, c, 0.5)
	FX.Text(pos + V(0, 5, 0), "ส่งบอลสวย!", c, 42, 1)
	FX.Sound("chime", 1.5)
	FX.Shake(0.5)
end

function on.InflatedGiantForm(d, pos)
	local r = d.Radius or 11
	FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 2, r, hex("FFE9A8"), 0.5)
	FX.Puffs(V(pos.X, FLOOR + 0.8, pos.Z), 8, r * 0.8, 1.8, WHITE, 0.6, 2)
	FX.Sound("jump", 0.45, 1.3)
	FX.Shake(0.8)
end

-- Lapse: a hole that eats the street for a few seconds.
function on.Singularity(d, pos)
	local tint: Color3 = d.Color or hex("2F8CFF")
	local core = FX.Ball(pos, 4, INK, 0, Enum.Material.SmoothPlastic)
	local halo = FX.Ball(pos, 5, tint, 0.45)
	local swirl = FX.Mesh("FX_Swirl", CFrame.new(pos), 4, tint:Lerp(Color3.new(1, 1, 1), 0.4), 0.1)
	local disc = FX.Mesh("FX_Shock", CFrame.new(V(pos.X, FLOOR + 0.35, pos.Z)), V(1, 3, 1), tint, 0.35)
	local sb, db = swirl.Size, disc.Size
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = tint, 40, 3
	l.Parent = core
	FX.Sound("void", 0.6, 1.2, d.Duration)
	local t0, nextStreak = os.clock(), 0
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= d.Duration then
			conn:Disconnect()
			for _, p in { core, halo, swirl, disc } do p:Destroy() end
			FX.Fade(FX.Ball(pos, 2, hex("9FD0FF"), 0.1), 0.35, { Size = V(16, 16, 16) })
			FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 1, 13, tint, 0.45)
			FX.Sound("energyBlast", 1.2, 0.9)
			FX.Shake(1.2)
			return
		end
		local w = 1 + math.sin(t * 13) * 0.06
		halo.Size = V(5.4, 5.4, 5.4) * w
		swirl.Size = sb * w
		swirl.CFrame = CFrame.new(pos) * CFrame.Angles(0, t * 9, 0.4)
		local k = 1 - (t * 1.6) % 1
		disc.Size = db * V(d.Radius * k, 1, d.Radius * k)
		disc.CFrame = CFrame.new(V(pos.X, FLOOR + 0.35, pos.Z)) * CFrame.Angles(0, t * 3, 0)
		if t > nextStreak then
			nextStreak = t + 0.05
			local a = rng:NextNumber(0, math.pi * 2)
			local from = pos + V(math.cos(a) * d.Radius, rng:NextNumber(-1, 4), math.sin(a) * d.Radius)
			FX.Fade(FX.Box(CFrame.lookAt(from, pos), V(0.16, 0.16, 3), hex("9FD0FF"), 0.15), 0.35, { CFrame = CFrame.lookAt(pos + (from - pos).Unit * 2, pos), Size = V(0.05, 0.05, 0.4), Transparency = 0.2 }, "Quad", "In")
		end
	end)
end

function on.BossSlashWave(_, pos)
	FX.Sound("lunge", 0.55, 1.2)
	FX.Ring(V(pos.X, FLOOR + 0.3, pos.Z), 1, 8, RED, 0.4)
	FX.Shake(0.6)
end

-- The ball leaves for the boss: a kick of dust where it stood and a shock ring it punches through.
-- a team's Q or E goes off without a scene: the ball itself has to show it
function on.TeamCast(d, pos)
	local color: Color3 = d.Color or WHITE
	local at = V(pos.X, FLOOR + 3, pos.Z)
	FX.Star(CFrame.new(at + V(0, 2, 0)) * CFrame.Angles(-math.pi / 3, 0, 0), 9, color, 0.35)
	FX.Ring(V(pos.X, FLOOR + 0.4, pos.Z), 7, 1, color, 0.25)
	FX.Burst(at, "spark", 18, WHITE, color, 26, 1.4, 0.35)
end

function on.SkillLaunch(d, pos)
	local color: Color3 = d.Color or WHITE
	local at = V(pos.X, FLOOR + 3, pos.Z)
	local to = V(d.To.X, at.Y, d.To.Z)
	local cf = CFrame.lookAt(at, to)
	FX.Ring(V(pos.X, FLOOR + 0.4, pos.Z), 1, 9, color, 0.45)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			FX.Ring(cf * CFrame.new(0, 0, -4 - i * 5) * CFrame.Angles(math.pi / 2, 0, 0), 0.8, 5.5 - i * 1.2, i == 1 and WHITE or color, 0.35, "FX_Ring")
		end)
	end
	FX.Puffs(V(pos.X, FLOOR + 0.6, pos.Z), 8, 7, 1.8, hex("CFC9D6"), 0.6)
	FX.Burst(at, "spark", 26, WHITE, color, 40, 1.6, 0.45)
	FX.SpeedLines(0.35, color:Lerp(WHITE, 0.6))
	FX.Sound("lunge", 0.8, 1.4)
	FX.Shake(0.9)
end
-- ...and arrives. Always on the boss, whatever stood in between.
function on.SkillStrike(d, pos)
	local color: Color3 = d.Color or WHITE
	FX.ImpactFrame(color)
	FX.Star(CFrame.new(pos + V(0, 0, 1.5)), 11, WHITE, 0.4)
	FX.Star(CFrame.new(pos + V(0, 0, 1)) * CFrame.Angles(0, 0, 0.6), 15, color, 0.5)
	FX.Fade(FX.Ball(pos, 3, WHITE, 0), 0.25, { Size = V(12, 12, 12) })
	FX.Fade(FX.Ball(pos, 2, color, 0.15), 0.45, { Size = V(24, 24, 24) })
	FX.Ring(CFrame.new(pos + V(0, 0, 1)) * CFrame.Angles(math.pi / 2, 0, 0), 1, 15, color, 0.5, "FX_Ring")
	FX.Ring(V(pos.X, FLOOR + 0.4, pos.Z + 2), 2, 18, color, 0.55)
	FX.Burst(pos, "spark", 60, WHITE, color, 70, 2.4, 0.7)
	FX.Puffs(V(pos.X, FLOOR + 1, pos.Z + 3), 9, 12, 2.4, hex("CFC9D6"), 0.8, 4)
	for i = 1, 4 do
		FX.Cut(CFrame.new(pos + V(0, 0, 2)) * CFrame.Angles(0, 0, i * 0.8 + rng:NextNumber(-0.2, 0.2)), 26, i % 2 == 0 and WHITE or color, 0.35, 0.6)
	end
	FX.Sound("boom", 0.75, 1.5)
	FX.Sound("land", 0.6, 1.6)
	FX.Shake(2)
end

function on.BossPhase2(d, pos)
	if d.BossName ~= GameConfig.Boss.ShadowShogun.Name then
		return -- the later bosses have a scene for it, see Stage2 and Stage3
	end
	FX.ImpactFrame(RED)
	FX.Ring(V(pos.X, FLOOR + 0.4, pos.Z + 5), 3, 40, RED, 1)
	FX.Text(pos + V(0, 24, 0), "คำสาปตื่นขึ้นแล้ว!", RED, 54, 2)
	FX.Sound("blastBig", 0.6, 1.6)
	FX.Shake(2.4)
end

function on.BossDefeated(_, pos)
	FX.ImpactFrame(WHITE)
	FX.Flash(WHITE, 0.8, 0.9)
	for i = 1, 5 do
		task.delay(i * 0.18, function()
			local at = pos + V(rng:NextNumber(-7, 7), rng:NextNumber(2, 16), rng:NextNumber(0, 6))
			FX.Fade(FX.Ball(at, 3, i % 2 == 0 and hex("B04BFF") or WHITE, 0.1), 0.5, { Size = V(18, 18, 18) })
			FX.Sound("blastBig", 0.6 + i * 0.1, 1.1)
			FX.Shake(1.6)
		end)
	end
end

function on.BossImpact(d, _)
	if d.Type == "DarkMeteor" then
		for _, p in d.Positions do
			FX.Fade(FX.Ball(p, 3, hex("FF5A2E"), 0.05), 0.4, { Size = V(15, 15, 15) })
			FX.Ring(V(p.X, FLOOR + 0.3, p.Z), 1, d.Radius * 1.25, hex("FF7A3A"), 0.5)
			FX.Puffs(p, 8, 9, 2.2, hex("5A515E"), 0.9, 4)
			FX.Burst(p, "fire", 18, hex("FFE07A"), hex("FF4A1E"), 30, 3, 0.6)
			FX.Sound("boom", 0.9)
		end
		FX.Shake(1.3)
	elseif d.Type == "ShadowSlashLaser" then
		local len = math.abs(d.EndZ - d.StartZ) + 6
		local cf = CFrame.new(d.CenterX, FLOOR + 3, (d.StartZ + d.EndZ) / 2)
		FX.Fade(FX.Box(cf, V(d.Width * 0.45, 5, len), WHITE, 0), 0.35, { Size = V(0.1, 0.2, len) }, "Quad", "In")
		FX.Fade(FX.Box(cf, V(d.Width, 6.5, len), RED, 0.35), 0.5, { Size = V(d.Width * 1.5, 0.3, len) })
		for z = d.StartZ, d.EndZ, 8 do
			FX.Bolt(V(d.CenterX - d.Width / 2, FLOOR + 1, z), V(d.CenterX + d.Width / 2, FLOOR + 6, z + 6), hex("FF9AA6"), 0.35, 1.6, 0.3)
		end
		FX.Sound("boom", 0.7, 1.2)
		FX.Shake(1.8)
	end
end

;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, data: any)
	local fn = on[tostring(kind)]
	if fn and LobbyShow.InMatch and not CameraRig.Preview then
		data = type(data) == "table" and data or {}
		local function draw(d: any)
			fn(d, typeof(d.Position) == "Vector3" and d.Position or GameConfig.ARENA_ORIGIN)
		end
		if kind == "TeamCast" or kind == "Dash" or kind == "SkillLaunch" or kind == "SkillStrike" then
			require(script.Parent:WaitForChild("MateGrey")).Cast(data, draw) -- ของเพื่อนสีซีดและจางลง
		else
			draw(data)
		end
	end
end)

------------------------------------------------------------------ telegraphs
local function flatDisc(pos: Vector3, r: number, color: Color3, tr: number): Part
	local p = FX.Box(CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), V(0.12, r * 2, r * 2), color, tr)
	p.Shape = Enum.PartType.Cylinder
	return p
end

(Remotes.BossAttackWarning :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	if not LobbyShow.InMatch or type(d) ~= "table" or (d.Type ~= "DarkMeteor" and d.Type ~= "ShadowSlashLaser") then
		return -- the later stages draw their own warnings, see StageKit
	end
	local t = d.Duration or 1.6
	if d.Type == "DarkMeteor" then
		for _, p in d.Positions do
			local at = V(p.X, FLOOR + 0.25, p.Z)
			FX.Fade(flatDisc(at, d.Radius, hex("8A0F1E"), 0.45), t, { Transparency = 0.35 }, "Linear")
			FX.Fade(flatDisc(at + V(0, 0.06, 0), 0.4, RED, 0.35), t, { Size = V(0.12, d.Radius * 2, d.Radius * 2), Transparency = 0.2 }, "Linear")
			local ring = FX.Mesh("FX_Ring", CFrame.new(at + V(0, 0.12, 0)), V(d.Radius, 4, d.Radius), WHITE, 0.1)
			FX.Fade(ring, t, { Transparency = 0.1, CFrame = ring.CFrame * CFrame.Angles(0, 2, 0) }, "Linear")
		end
	else
		local len = math.abs(d.EndZ - d.StartZ) + 6
		local mid = V(d.CenterX, FLOOR + 0.25, (d.StartZ + d.EndZ) / 2)
		FX.Fade(FX.Box(CFrame.new(mid), V(d.Width, 0.12, len), hex("8A0F1E"), 0.5), t, { Transparency = 0.4 }, "Linear")
		FX.Fade(FX.Box(CFrame.new(mid + V(0, 0.06, 0)), V(0.4, 0.12, len), RED, 0.3), t, { Size = V(d.Width, 0.12, len), Transparency = 0.15 }, "Linear")
		for _, s in { -1, 1 } do
			FX.Fade(FX.Box(CFrame.new(mid + V(s * d.Width / 2, 0.1, 0)), V(0.25, 0.14, len), WHITE, 0), t, { Transparency = 0 }, "Linear")
		end
	end
	FX.Sound("wind", 0.8, 0.5, t)
end)
