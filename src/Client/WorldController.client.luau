--!strict
-- Living set: scene and lighting per stage, the animated curse of LV1, trains, flickering signs and the big screen.
-- The later stages bring a scene (ReplicatedStorage.StageSets) and a script of their own (Stage2, Stage3).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local SceneLook = require(Shared:WaitForChild("SceneLook"))
local FX = require(script.Parent:WaitForChild("FX"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local world = Workspace:WaitForChild("World")
local arena, lobby = world:WaitForChild("Arena"), world:WaitForChild("Lobby")
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V, A, rad, sin = Vector3.new, CFrame.Angles, math.rad, math.sin

------------------------------------------------------------------ lighting
SceneLook.Apply("Lobby")
local look = "Lobby" -- "Arena" is LV1, "Arena2" LV2, "Arena3" LV3

-- The street of LV1 stands in the arena; for another stage this client puts it away and sets up that one's.
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local CASTS: { [number]: any } = {
	[2] = require(script.Parent:WaitForChild("Stage2")),
	[3] = require(script.Parent:WaitForChild("Stage3")),
}
local sets = ReplicatedStorage:WaitForChild("StageSets")
local away = Instance.new("Folder")
away.Name, away.Parent = "LV1Away", ReplicatedStorage
local dressed = 1
local function dress(stage: number)
	if stage == dressed then
		return
	end
	local cast = CASTS[dressed]
	if cast then
		cast.Leave()
		local old = arena:FindFirstChild("Stage" .. dressed)
		if old then
			old.Parent = sets
		end
	end
	for _, name in { "Geometry", "Props", "City", "ShadowShogun" } do
		local own = arena:FindFirstChild(name) or away:FindFirstChild(name)
		if own then
			own.Parent = stage == 1 and arena or away
		end
	end
	dressed = stage
	if CASTS[stage] then
		sets:WaitForChild("Stage" .. stage).Parent = arena
		CASTS[stage].Enter(arena)
	end
end
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	local s = type(p) == "table" and p.State
	local stage = (s == "Playing" or s == "Victory" or s == "Defeat") and (p.Stage or 1) or 0
	local want = stage == 0 and "Lobby" or stage == 1 and "Arena" or "Arena" .. stage
	if want ~= look then
		look = want
		dress(math.max(1, stage))
		SceneLook.Apply(want) -- at once, behind the wipe: a tween would restart the light grid every frame
	end
end)

------------------------------------------------------------------ boss
local boss = arena:WaitForChild("ShadowShogun")
local PIVOT = {
	Head = V(0, 12.4, -1), Jaw = V(0, 13.2, -2.2), UpperR = V(5.2, 10.5, -0.1), UpperL = V(-5.2, 10.5, -0.1),
	ForeR = V(8.4, 8, -0.4), ForeL = V(-8.4, 8, -0.4), LowR = V(4.1, 7.4, -0.4), LowL = V(-4.1, 7.4, -0.4),
}
local parts: { [string]: BasePart } = {}
local offs: { [string]: Vector3 } = {}
for _, n in { "Torso", "Head", "Eyes", "Jaw", "UpperR", "UpperL", "ForeR", "ForeL", "LowR", "LowL" } do
	parts[n] = boss:WaitForChild(n) :: BasePart
	offs[n] = (Kit:WaitForChild("Boss_" .. n) :: BasePart):GetAttribute("C") :: Vector3
end
local hl = Instance.new("Highlight")
hl.FillTransparency, hl.FillColor, hl.OutlineColor, hl.OutlineTransparency = 1, Color3.new(1, 1, 1), Color3.fromHex("0C0712"), 0
hl.DepthMode = Enum.HighlightDepthMode.Occluded
hl.Parent = boss

local act, actT, actLen = "", 0, 1
local hurt, sink, enraged = 0, 0, false
local function play(name: string, len: number)
	act, actT, actLen = name, 0, len
end
local function joint(name: string, rot: CFrame): CFrame
	local p = PIVOT[name]
	return CFrame.new(p) * rot * CFrame.new(-p)
end
local frozenUntil = 0
local home = CFrame.new(0, FLOOR - 1.2, -36) * A(0, math.pi, 0)

RunService.RenderStepped:Connect(function(dt: number)
	if look ~= "Arena" then
		return
	end
	local t = os.clock()
	if t < frozenUntil then
		dt *= 0.15
	end
	actT += dt
	hurt = math.max(0, hurt - dt * 5)
	local k = math.clamp(actT / actLen, 0, 1)
	local e = act ~= "" and k < 1 and sin(k * math.pi) or 0
	local b = sin(t * 1.7)
	local rage = enraged and 1.5 or 1

	local torso = home * CFrame.new(0, b * 0.25 - sink, hurt * 0.9) * A(rad(b * 1.2 * rage + hurt * 5), rad(sin(t * 0.8) * 3), rad(sin(t * 1.1) * 1.4))
	local head = A(rad(-b * 2), rad(sin(t * 0.7) * 7), rad(sin(t * 2.3) * 2.5 * rage))
	local jaw = rad(6 + b * 4)
	local uR, uL, fR, fL = A(rad(b * 3), 0, rad(b * 2)), A(rad(-b * 3), 0, rad(-b * 2)), A(rad(b * 4), 0, 0), A(rad(-b * 4), 0, 0)
	local lR, lL = A(rad(sin(t * 2.1) * 6), 0, 0), A(rad(sin(t * 2.1 + 2) * 6), 0, 0)
	if act == "swipe" then
		local w = k < 0.4 and -k / 0.4 or -1 + (k - 0.4) / 0.6 * 2
		torso *= A(0, rad(18 * w * e), 0)
		uR = A(rad(70 * e), rad(-35 * w), rad(35 * e))
		fR = A(rad(35 * e), 0, 0)
		jaw = rad(6 + 22 * e)
	elseif act == "hurl" then
		local up = k < 0.55 and math.min(1, k / 0.4) or 1 - (k - 0.55) / 0.45
		uR, uL = A(rad(135 * up), 0, rad(12 * up)), A(rad(135 * up), 0, rad(-12 * up))
		fR, fL = A(rad(25 * up), 0, 0), A(rad(25 * up), 0, 0)
		head = A(rad(-18 * up), 0, 0)
		jaw = rad(6 + 26 * up)
		torso *= A(rad(9 * up), 0, 0)
	elseif act == "beam" then
		local charge = k < 0.8 and k / 0.8 or 1 - (k - 0.8) / 0.2
		head = A(rad(k < 0.8 and 22 * charge or -26 * charge), 0, sin(t * 40) * 0.02 * charge)
		jaw = rad(10 + 34 * charge)
		uR, uL = A(rad(-25 * charge), 0, rad(-18 * charge)), A(rad(-25 * charge), 0, rad(18 * charge))
	elseif act == "slam" then
		lR, lL = A(rad(60 * e), 0, 0), A(rad(60 * e), 0, 0)
		torso *= A(rad(-10 * e), 0, 0)
	elseif act == "roar" then
		head = A(rad(28 * e), sin(t * 30) * 0.05, 0)
		jaw = rad(6 + 40 * e)
		uR, uL = A(rad(20 * e), 0, rad(45 * e)), A(rad(20 * e), 0, rad(-45 * e))
		torso *= CFrame.new(sin(t * 50) * 0.15 * e, 0, 0)
	end

	local J = {
		Torso = torso, Head = torso * joint("Head", head), UpperR = torso * joint("UpperR", uR), UpperL = torso * joint("UpperL", uL),
		LowR = torso * joint("LowR", lR), LowL = torso * joint("LowL", lL),
	}
	J.Eyes = J.Head
	J.Jaw = J.Head * joint("Jaw", A(-jaw, 0, 0))
	J.ForeR = J.UpperR * joint("ForeR", fR)
	J.ForeL = J.UpperL * joint("ForeL", fL)
	local list, cfs = {}, {}
	for n, cf in J do
		table.insert(list, parts[n])
		table.insert(cfs, cf * CFrame.new(offs[n]) * FX.FLIP)
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	hl.FillTransparency = 1 - math.min(0.55, hurt * 0.6)
end)

;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any)
	if not LobbyShow.InMatch then
		return
	end
	if kind == "BossHit" then
		hurt = 1
	elseif kind == "BossSlashWave" then
		play("swipe", 0.7)
	elseif kind == "BossPhase2" then
		enraged = true
		parts.Eyes.Color = Color3.fromHex("FFD23B")
		play("roar", 1.6)
	elseif kind == "BossDefeated" then
		play("roar", 2)
		local t0 = os.clock()
		task.spawn(function()
			while os.clock() - t0 < 3 do
				sink = ((os.clock() - t0) / 3) ^ 2 * 30
				task.wait()
			end
		end)
	end
end)
;(Remotes.BossAttackWarning :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	if LobbyShow.InMatch and look == "Arena" then
		play(d.Type == "DarkMeteor" and "hurl" or "beam", (d.Duration or 1.6) + 0.35)
	end
end)
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and (p.State == "Lobby" or p.State == "Queue") and (sink > 0 or enraged) then
		sink, enraged, act = 0, false, ""
		parts.Eyes.Color = Color3.fromHex("FF3B3B")
	end
end)

------------------------------------------------------------------ big screen
local bigLabel: TextLabel? = nil
do
	local best = math.huge
	for _, d in arena:WaitForChild("City"):GetDescendants() do
		if d.Name == "BigScreen" and d:IsA("BasePart") and d.Position.Z < 0 and math.abs(d.Position.X) < best then
			best = math.abs(d.Position.X)
			bigLabel = d:FindFirstChild("Label", true) :: TextLabel?
		end
	end
end
;(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	if not LobbyShow.InMatch then
		return
	end
	frozenUntil = os.clock() + (d.Duration or 2)
	local l = bigLabel
	if l and (d.SkillKey == "R" or d.SkillKey == "F") then
		local old, oldC = "緊急速報", l.TextColor3
		l.Text, l.TextColor3 = (d.Kanji or ""):gsub("%s", ""), d.Color or oldC
		task.delay((d.Duration or 3) + 1.5, function()
			l.Text, l.TextColor3 = old, Color3.fromHex("FF4A55")
		end)
	end
end)

------------------------------------------------------------------ flicker + trains
local flick: { { part: BasePart, seed: number } } = {}
task.defer(function()
	for _, d in arena:GetDescendants() do
		if d:IsA("BasePart") and (d.Name == "Wreck_Glow" or d.Name == "Signal_Red" or d.Name == "Ruin_Glow" or d.Name == "Vending_Glow") then
			table.insert(flick, { part = d, seed = math.random() * 50 })
		end
	end
end)
local trains: { { m: Model, home: CFrame, i: number } } = {}
for i = 1, 2 do
	local m = lobby:WaitForChild("Decor"):FindFirstChild("Train" .. i)
	if m and m:IsA("Model") then
		table.insert(trains, { m = m, home = m:GetPivot(), i = i })
	end
end
local tick = 0
RunService.Heartbeat:Connect(function(dt: number)
	tick += dt
	if look == "Arena" then
		if tick > 0.08 then
			tick = 0
			local t = os.clock()
			for _, f in flick do
				local n = math.noise(t * 3, f.seed)
				f.part.LocalTransparencyModifier = n > 0.28 and 0.75 or 0
			end
		end
	else
		-- a train slides through, waits off-screen, comes back
		local u = (os.clock() % 13) / 13
		local x = u < 0.42 and -190 + (u / 0.42) * 380 or -190
		for _, tr in trains do
			tr.m:PivotTo(tr.home + V(x, 0, 0))
		end
	end
end)
