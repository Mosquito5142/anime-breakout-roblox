--!strict
-- What makes the plaza feel alive: hero companions, the raid pad, station markers, police lights, wipes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local StyleOrb = require(script.Parent:WaitForChild("StyleOrb"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A, sin, cos, pi = Vector3.new, CFrame.Angles, math.sin, math.cos, math.pi
local WHITE, MINT = Color3.new(1, 1, 1), Color3.fromHex("2BE58E")
local player = Players.LocalPlayer
local lobby = Workspace:WaitForChild("World"):WaitForChild("Lobby")
local GROUND = 0.03
local MAX_COMPANIONS = 8
local state, queued = "Lobby", false

------------------------------------------------------------------ companions: your hero walks with you
type Pal = { rig: any, orb: any, hero: string, style: string, pos: Vector3, nextHop: number }
local pals: { [Player]: Pal } = {}
local function drop(pl: Player)
	local p = pals[pl]
	if p then
		pals[pl] = nil
		p.rig:Destroy()
		p.orb:Destroy()
	end
end
Players.PlayerRemoving:Connect(drop)

local function companions(dt: number, t: number)
	local cam = Workspace.CurrentCamera.CFrame.Position
	local shown = 0
	for _, pl in Players:GetPlayers() do
		local char = pl.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local near = root and (root.Position - GameConfig.LOBBY_ORIGIN).Magnitude < 130 and (pl == player or (root.Position - cam).Magnitude < 90)
		if not near or LobbyShow.Active or state == "Playing" or shown >= MAX_COMPANIONS then
			drop(pl)
			continue
		end
		shown += 1
		local r = root :: BasePart
		local hero = pl:GetAttribute("Hero") or GameConfig.STARTER_HERO
		local style = pl:GetAttribute("Style") or GameConfig.GachaPool.StarterId
		local flat = r.CFrame.LookVector * V(1, 0, 1)
		flat = flat.Magnitude > 0.1 and flat.Unit or V(0, 0, -1)
		local side = V(-flat.Z, 0, flat.X)
		local goal = V(r.Position.X, GROUND, r.Position.Z) + side * 2.9 - flat * 1.4
		local pal = pals[pl]
		if pal and (pal.hero ~= hero or pal.style ~= style) then
			local at = pal.pos
			drop(pl)
			pal = nil
			local cfg = GameConfig.HeroById[hero]
			FX.Puffs(at + V(0, 1, 0), 7, 3, 0.7, WHITE, 0.55)
			FX.Ring(at + V(0, 0.1, 0), 0.6, 3.4, cfg and cfg.Color or WHITE, 0.5)
			goal = at
		end
		if not pal then
			pal = { rig = OrbHero.new(hero), orb = StyleOrb.new(style, true), hero = hero, style = style, pos = goal, nextHop = t + 1 }
			pals[pl] = pal
			FX.Puffs(goal + V(0, 1, 0), 5, 2.4, 0.55, WHITE, 0.5)
		end
		local p = pal :: Pal
		local gap = goal - p.pos
		if gap.Magnitude > 30 then
			p.pos = goal
		elseif gap.Magnitude > 0.35 then
			p.pos += gap * (1 - math.exp(-dt * 5))
		end
		if t > p.nextHop then
			p.nextHop = t + FX.Rng:NextNumber(3.5, 7)
			p.rig.hopT = 0
		end
		p.rig:Animate(dt, p.pos, 1.12, "")
		local a = t * 1.7
		p.orb:Set(p.pos + V(cos(a) * 1.55, 1.9 + sin(t * 2.3) * 0.3, sin(a) * 1.55), 0.42)
	end
	for pl in pals do
		if not pl.Parent then
			drop(pl)
		end
	end
end

------------------------------------------------------------------ raid pad
local pad = lobby:WaitForChild("QueuePad") :: BasePart
local PAD = pad.Position
local steam = Instance.new("ParticleEmitter")
steam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
steam.Color, steam.LightEmission, steam.LightInfluence = ColorSequence.new(WHITE, MINT), 1, 0
steam.Size, steam.Lifetime = NumberSequence.new(0.35, 0), NumberRange.new(0.8, 1.6)
steam.Speed, steam.SpreadAngle, steam.Rate = NumberRange.new(3, 7), Vector2.new(4, 4), 16
steam.EmissionDirection = Enum.NormalId.Top
steam.Parent = pad
-- four thin light pillars mark the corners
local pillars: { BasePart } = {}
for _, c in { { -11.7, -4.2 }, { 11.7, -4.2 }, { -11.7, 4.2 }, { 11.7, 4.2 } } do
	local p = FX.Box(CFrame.new(PAD + V(c[1], 3, c[2])), V(0.16, 6, 0.16), MINT, 0.45)
	table.insert(pillars, p)
end
local nextRing = 0
local function raidPad(t: number)
	local busy = queued and 1 or 0
	steam.Rate = queued and 70 or 16
	pad.Transparency = 0.42 - 0.12 * sin(t * (queued and 7 or 2.2))
	for i, p in pillars do
		local h = (queued and 9 or 4.5) + sin(t * 2.4 + i * 1.3) * 1.2
		p.Size = V(0.16, h, 0.16)
		p.Position = V(p.Position.X, PAD.Y + h / 2, p.Position.Z)
		p.Transparency = 0.55 - busy * 0.3
	end
	if t > nextRing then
		nextRing = t + (queued and 0.7 or 2.4)
		FX.Ring(PAD + V(0, 0.35, 0), 1, 3.9, MINT, queued and 0.7 or 1.4, "FX_Ring")
	end
end
local lastCount = -1
local function countdown(n: number)
	if n == lastCount then
		return
	end
	lastCount = n
	if n > 0 and n <= 5 and not LobbyShow.Active then
		local hot = n <= 2
		LobbyShow.Count(n, hot and Color3.fromHex("FF2F4A") or Color3.fromHex("0E6B47"))
		FX.Ring(PAD + V(0, 0.4, 0), 2, 6, hot and Color3.fromHex("FF4A5E") or MINT, 0.6)
		FX.Sound("tick", hot and 1.7 or 1.2, 1.2)
	end
end

------------------------------------------------------------------ station markers: something worth walking up to
type Marker = { step: (number) -> () }
local markers: { Marker } = {}
local function above(modelName: string, y: number): (Vector3, CFrame)
	local part = (lobby:WaitForChild(modelName) :: Model).PrimaryPart :: BasePart
	return V(part.Position.X, y, part.Position.Z), part.CFrame * FX.FLIP
end
do -- a capsule turning over the gacha wall, lid cycling through the rarities
	local at, face = above("GachaShrine", 13.4)
	local HUES = { Color3.fromHex("FF7A4A"), Color3.fromHex("3F96FF"), Color3.fromHex("B04BFF"), Color3.fromHex("FFCB2E") }
	local bits = {}
	for _, n in { "Capsule_Top", "Capsule_Base" } do
		local src = Kit:WaitForChild(n) :: BasePart
		local p = src:Clone()
		p.Material = Enum.Material.SmoothPlastic
		p.Size = src.Size * 1.25
		p.Parent = FX.Folder
		bits[n] = { p = p, c = src:GetAttribute("C") :: Vector3 }
	end
	local glint = 0
	table.insert(markers, { step = function(t: number)
		local cf = CFrame.new(at + V(0, sin(t * 1.6) * 0.35, 0)) * face.Rotation * A(0, t * 1.1, 0.35)
		local u = t / 1.6
		local i = math.floor(u)
		bits.Capsule_Top.p.Color = HUES[i % 4 + 1]:Lerp(HUES[(i + 1) % 4 + 1], math.clamp((u % 1) * 3 - 2, 0, 1))
		local open = math.max(0, sin(t * 0.8)) ^ 8 * 0.7
		bits.Capsule_Top.p.CFrame = cf * CFrame.new((bits.Capsule_Top.c + V(0, open, 0)) * 1.25) * FX.FLIP
		bits.Capsule_Base.p.CFrame = cf * CFrame.new(bits.Capsule_Base.c * 1.25) * FX.FLIP
		if t > glint then
			glint = t + 1.3
			FX.Star(face * CFrame.new(FX.Rng:NextNumber(-5, 5), FX.Rng:NextNumber(-3.5, 2.5), -1.8), 0.7, WHITE, 0.45)
		end
	end })
end
do -- your equipped style floats over the lockers
	local at = above("LoadoutStand", 12.6)
	local orb, id = nil :: any, ""
	table.insert(markers, { step = function(t: number)
		local now = player:GetAttribute("Style") or GameConfig.GachaPool.StarterId
		if now ~= id then
			if orb then
				orb:Destroy()
			end
			orb, id = StyleOrb.new(now), now
		end
		orb:Set(at + V(0, sin(t * 1.4) * 0.3, 0), 1.7)
	end })
end

------------------------------------------------------------------ police lights, and motes of the thing under the street
local red: { Light }, blue: { Light } = {}, {}
for _, d in lobby:GetDescendants() do
	if d:IsA("PointLight") then
		if d.Color.R > 0.95 and d.Color.G < 0.3 then
			table.insert(red, d)
		elseif d.Color.B > 0.95 and d.Color.R < 0.35 then
			table.insert(blue, d)
		end
	end
end
local motes = Instance.new("Part")
motes.Anchored, motes.CanCollide, motes.CanTouch, motes.CanQuery, motes.Transparency = true, false, false, false, 1
motes.Size = V(80, 1, 66)
motes.Position = V(GameConfig.LOBBY_ORIGIN.X, 0.5, 0)
motes.Parent = FX.Folder
local em = Instance.new("ParticleEmitter")
em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
em.Color, em.LightEmission, em.LightInfluence = ColorSequence.new(Color3.fromHex("C58BFF"), Color3.fromHex("5B2BD0")), 0.8, 0
em.Size, em.Transparency = NumberSequence.new(0.28, 0), NumberSequence.new(0.25, 1)
em.Lifetime, em.Rate, em.Speed = NumberRange.new(4, 7), 22, NumberRange.new(0.6, 1.8)
em.SpreadAngle, em.Acceleration = Vector2.new(30, 30), V(0.3, 0.25, 0)
em.EmissionDirection = Enum.NormalId.Top
em.Parent = motes

local wasPlaying = false
RunService.RenderStepped:Connect(function(dt: number)
	local t = os.clock()
	local playing = LobbyShow.InMatch
	if playing ~= wasPlaying then
		wasPlaying = playing
		em.Enabled, steam.Enabled = not playing, not playing
	end
	companions(dt, t)
	if playing then
		return
	end
	raidPad(t)
	for _, m in markers do
		m.step(t)
	end
	local beat = (t * 1.6) % 1
	for _, l in red do
		l.Brightness = beat < 0.5 and 2.4 or 0.2
	end
	for _, l in blue do
		l.Brightness = beat >= 0.5 and 2.4 or 0.2
	end
end)

------------------------------------------------------------------ state: wipes and countdown
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" or type(p.State) ~= "string" then
		return
	end
	local before = state
	state = p.State
	queued = state == "Queue"
	if queued then
		countdown(math.ceil(p.QueueCountdown or 0))
	else
		lastCount = -1
	end
	if state == "Playing" and before ~= "Playing" then
		LobbyShow.InMatch = true
		LobbyShow.Abort()
		task.spawn(function()
			if not LobbyShow.IsCovered() then
				LobbyShow.Cover("RAID START", 0)
			end
			-- the server holds the match for RAID_INTRO; the engine needs that long to relight the street
			task.wait(0.9)
			LobbyShow.Title(string.upper(GameConfig.Boss.ShadowShogun.Name), string.upper(GameConfig.Boss.ShadowShogun.Title))
			task.wait(GameConfig.RAID_INTRO - 1.4)
			LobbyShow.Reveal(0.5)
		end)
	elseif (state == "Lobby" or state == "Queue") and before ~= "Lobby" and before ~= "Queue" then
		LobbyShow.InMatch = false
		task.spawn(function()
			LobbyShow.Cover("SHIBUYA STATION", 0)
			task.wait(1.7)
			LobbyShow.Reveal(0.55)
		end)
	end
end)
