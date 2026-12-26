--!strict
-- What makes the plaza feel alive: hero companions, the gathering circles, station markers, police lights, wipes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stages = require(Shared:WaitForChild("Stages"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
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
		local hero = pl:GetAttribute("Hero") -- nil: they have not summoned anybody yet
		if not hero or not near or LobbyShow.Active or state == "Playing" or shown >= MAX_COMPANIONS then
			drop(pl)
			continue
		end
		shown += 1
		local r = root :: BasePart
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

------------------------------------------------------------------ gathering circles: stand in one with your friends
local RADIUS = 6 -- PartyCircles.RADIUS on the server
type Spot = { at: Vector3, color: Color3, disc: BasePart, ring: BasePart, stage: TextLabel, big: TextLabel, small: TextLabel, count: number, nextRing: number }
local spots: { Spot } = {}
local function signText(parent: Instance, y: number, h: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromScale(0, y), UDim2.fromScale(1, h)
	l.Font, l.TextScaled, l.TextColor3, l.Text = Enum.Font.GothamBlack, true, color, ""
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color = 2, Color3.fromHex("120D1C")
	s.Parent = l
	l.Parent = parent
	return l
end
for i, at in GameConfig.PARTY_CIRCLES do
	local color = ({ Color3.fromHex("38D6FF"), MINT, Color3.fromHex("C07BFF") })[i]
	local disc = FX.Box(CFrame.new(at + V(0, 0.05, 0)) * A(0, 0, pi / 2), V(0.1, RADIUS * 2, RADIUS * 2), color, 0.85)
	;(disc :: Part).Shape = Enum.PartType.Cylinder
	local ring = FX.Mesh("FX_Ring", CFrame.new(at + V(0, 0.16, 0)), V(RADIUS, 2, RADIUS), color, 0.1)
	local board = Instance.new("BillboardGui")
	board.Size, board.StudsOffsetWorldSpace, board.MaxDistance, board.LightInfluence = UDim2.fromScale(11, 4.2), V(0, 9.6, 0), 150, 0
	board.Parent = ring -- not the disc: that one lies on its side, and the offset would turn with it
	spots[i] = { at = at, color = color, disc = disc, ring = ring, stage = signText(board, 0, 0.27, Color3.fromHex("FFCD42")), big = signText(board, 0.29, 0.44, WHITE), small = signText(board, 0.76, 0.24, color), count = 0, nextRing = i * 0.5 }
end
local PAD = spots[2].at -- where the countdown beats: the circle you stand in
local function gathering(t: number)
	for _, s in spots do
		local busy = s.count > 0
		s.disc.Transparency = (busy and 0.62 or 0.86) + 0.05 * sin(t * (busy and 6 or 2.2))
		s.ring.Transparency = busy and 0 or 0.25
		if t > s.nextRing then
			s.nextRing = t + (busy and 0.8 or 2.4)
			FX.Ring(s.at + V(0, 0.3, 0), 1, RADIUS, s.color, busy and 0.8 or 1.4, "FX_Ring")
		end
	end
end
local function signs(list: any)
	for i, s in spots do
		local c = list[i]
		if c then
			s.count = c.Count
			if c.Count == 0 then
				s.stage.Text, s.big.Text, s.small.Text = "", "ยืนรวมทีมตรงนี้", "เล่นด้วยกันได้ 1-4 คน"
			else
				local full = c.Count >= c.Size and " เต็ม" or ""
				s.stage.Text = `LV{c.Stage} {Stages.List[c.Stage].Name}`
				s.big.Text = `{c.Count}/{c.Size}{full} • {c.Left} วิ`
				s.small.Text = table.concat(c.Names, ", ")
			end
		end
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
		em.Enabled = not playing
	end
	companions(dt, t)
	if playing then
		return
	end
	gathering(t)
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
local watched = false -- the match on screen is somebody else's
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" or type(p.State) ~= "string" then
		return
	end
	local before = state
	state = p.State
	queued = state == "Queue"
	if type(p.Circles) == "table" then
		signs(p.Circles)
	end
	local mine = queued and p.Circles and p.Circles[p.Circle]
	if mine then
		PAD = spots[p.Circle].at
		countdown(mine.Left)
	else
		lastCount = -1
	end
	if state == "Playing" and before ~= "Playing" then
		LobbyShow.InMatch = true
		LobbyShow.Abort()
		watched = p.Spectating == true
		if watched then -- no title card: the match has long begun, and they walked in on it
			task.spawn(function()
				LobbyShow.Cover("ดูการแข่ง", 0)
				task.wait(0.9)
				LobbyShow.Reveal(0.45)
			end)
			return
		end
		task.spawn(function()
			if not LobbyShow.IsCovered() then
				LobbyShow.Cover("เริ่มสู้!", 0)
			end
			-- the server holds the match for RAID_INTRO; the engine needs that long to relight the street
			task.wait(0.9)
			local boss = GameConfig.Boss[Stages.List[p.Stage].Boss]
			LobbyShow.Title(string.upper(boss.Name), string.upper(boss.Title))
			task.wait(GameConfig.RAID_INTRO - 1.4)
			LobbyShow.Reveal(0.5)
		end)
	elseif (state == "Lobby" or state == "Queue") and before ~= "Lobby" and before ~= "Queue" then
		LobbyShow.InMatch = false
		SkillShow.Stop()
		FX.Settle()
		local short = watched
		watched = false
		task.spawn(function()
			LobbyShow.Cover("สถานีชิบุยะ", 0)
			task.wait(short and 0.9 or 1.7)
			LobbyShow.Reveal(0.55)
		end)
	end
end)
