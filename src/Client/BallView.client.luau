--!strict
-- Draws every server ball as its hero character and routes skill casts to the cutscene director.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local TeamRules = require(ReplicatedStorage.Shared:WaitForChild("TeamRules"))
local Kit = ReplicatedStorage:WaitForChild("Kit")
local AwakeningFX = require(script.Parent:WaitForChild("AwakeningFX"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local MateGrey = require(script.Parent:WaitForChild("MateGrey"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local MimicLook = require(script.Parent:WaitForChild("MimicLook"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local arena = Workspace:WaitForChild("World"):WaitForChild("Arena")
local balls = arena:WaitForChild("Balls")

-- characters and effects must be in memory before the first cutscene, not popping in during it
task.spawn(function()
	game:GetService("ContentProvider"):PreloadAsync(Kit:GetChildren())
	-- a speck-sized copy stays on the street, so a transformation never waits for the renderer to fetch
	-- a mesh it has not drawn yet (every hero in the match is already drawn by its own ball)
	for i, form in { "RubberAwakened" } do
		local warm = OrbHero.new(form)
		if warm.highlight then
			warm.highlight:Destroy()
		end
		warm.puppet = true
		warm.pose.scale, warm.pose.swords = 0.02, 3
		warm.pose.cf = CFrame.new(i * 0.3, FLOOR + 0.1, -2)
		warm:Render()
	end
end)

local inTeam = false -- several players in this raid: rings then tell whose ball it is
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and p.State then
		inTeam = p.State == "Playing" and p.Team == true
	end
end)

type View = { coat: MateGrey.Coat, grey: boolean, aura: BasePart?, mark: BasePart?, tag: BillboardGui?, seen: Vector3?, landX: number?, part: BasePart, comet: any?, halo: BasePart?, rig: any?, blade: BasePart?, pos: Vector3, trail: any, tornado: { any }? }
local HALO_BASE = (Kit:WaitForChild("FX_Ring") :: BasePart).Size
local views: { [BasePart]: View } = {}

local function add(part: Instance)
	if not part:IsA("BasePart") or views[part] then
		return
	end
	part.LocalTransparencyModifier = 1
	local v: View = { coat = MateGrey.Coat(), grey = false, part = part, rig = nil, blade = nil, pos = part.Position, trail = FX.Ball(part.Position, 0.4, part.Color, 1) }
	if part.Name:match("^Clone") then
		local shadow = part:GetAttribute("Shadow") -- of a fusion too: a dark ball with a rim of light
		local b = shadow and FX.Ball(part.Position, GameConfig.BALL_RADIUS * 1.7, Color3.fromHex("171026"), 0, Enum.Material.SmoothPlastic) or FX.Mesh("FX_Slash", CFrame.new(part.Position), Vector3.new(2.4, 5, 2.4), part.Color, 0.1)
		if shadow then
			local rim = Instance.new("Highlight")
			rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 1, part.Color, 0
			rim.DepthMode, rim.Parent = Enum.HighlightDepthMode.Occluded, b
		end
		if part:GetAttribute("Painted") then -- a fusion's clone
			b.Material = Enum.Material.SmoothPlastic
		end
		v.blade = b
	else
		v.rig = OrbHero.new(part:GetAttribute("Hero") or GameConfig.STARTER_HERO)
		v.halo = FX.Mesh("FX_Ring", CFrame.new(part.Position), 1, Color3.new(1, 1, 1), 0.15) -- keeps the ball findable against the street
	end
	-- ribbon in the equipped orb style's colour
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(-1.35, 0, 0), Vector3.new(1.35, 0, 0)
	a0.Parent, a1.Parent = v.trail, v.trail
	local tr = Instance.new("Trail")
	tr.Name = "Trail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime, tr.LightEmission, tr.LightInfluence, tr.FaceCamera = 0.42, 0.8, 0, true
	tr.WidthScale = NumberSequence.new(1, 0)
	tr.Transparency = NumberSequence.new(0.25, 1)
	tr.Color = ColorSequence.new(part.Color, Color3.new(1, 1, 1))
	tr.Parent = v.trail
	views[part] = v
end
local function remove(part: Instance)
	local v = views[part :: any]
	if v then
		views[part :: any] = nil
		AwakeningFX.Drop(part)
		if v.rig then
			FX.Puffs(v.pos, 6, 5, 1.3, Color3.new(1, 1, 1), 0.5)
			v.rig:Destroy()
		end
		for _, extra in { v.halo, v.aura, v.mark } do
			extra:Destroy()
		end
		if v.blade then
			v.blade:Destroy()
		end
		v.trail:Destroy()
		if v.comet then
			for _, f in v.comet.flames do
				f.m:Destroy()
			end
		end
		if v.tornado then
			for _, l in v.tornado do l.m:Destroy() end
		end
	end
end
balls.ChildAdded:Connect(add)
balls.ChildRemoved:Connect(remove)
for _, b in balls:GetChildren() do
	add(b)
end

-- ฮีโร่ของเพื่อนเป็นสีเทาจางๆ (รวมร่างแปลง โคลน หาง และแสงของลูกบอล) คัตซีนและนอกแมตช์ได้สีเดิมคืน
local MATE_TRAIL, MATE_TRAIL_FADE = ColorSequence.new(MateGrey.Grey(150)), NumberSequence.new(0.7, 1)
local function mateLook(v: View)
	if not v.grey then
		if next(v.coat.looks) then
			MateGrey.Clear(v.coat)
		end
		return
	end
	local coat, paint = v.coat, MateGrey.Paint
	if v.rig then
		MateGrey.Model(coat, v.rig.model)
	end
	if v.blade then
		paint(coat, v.blade, "Material", Enum.Material.SmoothPlastic)
		paint(coat, v.blade, "Color", MateGrey.Grey(150))
		paint(coat, v.blade, "LocalTransparencyModifier", MateGrey.FADE)
		local rim = v.blade:FindFirstChildOfClass("Highlight")
		if rim then
			paint(coat, rim, "OutlineColor", MateGrey.Grey(150))
			paint(coat, rim, "OutlineTransparency", 0.5)
		end
	end
	local trail: Trail = v.trail.Trail
	paint(coat, trail, "Color", MATE_TRAIL)
	paint(coat, trail, "Transparency", MATE_TRAIL_FADE)
	paint(coat, trail, "LightEmission", 0)
	local light = v.part:FindFirstChildOfClass("PointLight")
	if light then
		paint(coat, light, "Enabled", false)
	end
end
-- ก่อนเปิดคัตซีน: คืนสีจริงให้ทุกตัวทันที ฉากจะได้ไม่จำสีเทาไปใช้
local function trueColours()
	for _, v in views do
		MateGrey.Clear(v.coat)
	end
end

local function tornado(v: View, on: boolean, radius: number, color: Color3)
	if on and not v.tornado then
		local layers = {}
		for i = 1, 5 do
			local m = FX.Mesh("FX_Tornado", CFrame.new(v.pos), 0.1, i % 2 == 0 and Color3.new(1, 1, 1) or color, 0.2)
			layers[i] = { m = m, base = (Kit:FindFirstChild("FX_Tornado") :: BasePart).Size }
		end
		v.tornado = layers
	elseif not on and v.tornado then
		for _, l in v.tornado do
			FX.Fade(l.m, 0.3, { Size = l.m.Size * 1.5 })
		end
		v.tornado = nil
	end
	if v.tornado then
		local t = os.clock()
		for i, l in v.tornado do
			l.m.LocalTransparencyModifier = v.grey and MateGrey.FX_FADE or 0
			local r = (2.0 + i * 1.05) * radius / 6
			l.m.Size = l.base * Vector3.new(r, 3.2, r)
			l.m.CFrame = CFrame.new(v.pos.X + math.sin(t * 6 + i) * 0.5, FLOOR + (i - 1) * 2.4, v.pos.Z + math.cos(t * 6 + i) * 0.5) * CFrame.Angles(0, -t * (16 - i * 1.5) + i, 0)
		end
	end
end

-- While a skill carries the ball at the boss it burns like a comet in the skill's colour.
local FLAME_BASE = (Kit:WaitForChild("FX_Flame") :: BasePart).Size
local function comet(v: View, on: boolean, color: Color3)
	if on and not v.comet then
		local flames = {}
		for i = 1, 3 do
			flames[i] = { m = FX.Mesh("FX_Flame", CFrame.new(0, -90, 0), 0.1, i == 3 and Color3.new(1, 1, 1) or color, i == 3 and 0.2 or 0.35), w = 1.25 - i * 0.22 }
		end
		v.comet = { flames = flames, ghostAt = 0 }
	elseif not on and v.comet then
		for _, f in v.comet.flames do
			FX.Fade(f.m, 0.22, { Size = f.m.Size * 0.3 })
		end
		v.comet = nil
	end
	local c = v.comet
	if not c or not v.rig then
		return
	end
	local t = os.clock()
	local at = v.rig.pose.cf.Position
	local boss = GameConfig.Boss.ShadowShogun.Position
	local dir = Vector3.new(boss.X - at.X, 0, boss.Z - at.Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
	local r = v.part.Size.X / 2
	local cf = CFrame.lookAt(at, at - dir) -- the flames stream away from the boss
	for i, f in c.flames do
		local w = r * f.w * (1 + 0.08 * math.sin(t * 31 + i * 2))
		local len = r * (3.4 - i * 0.7) * (1 + 0.12 * math.sin(t * 23 + i))
		f.m.LocalTransparencyModifier = v.grey and MateGrey.FX_FADE or 0
		f.m.Size = FLAME_BASE * Vector3.new(w, len, w)
		f.m.CFrame = cf * CFrame.new(0, 0, r * 0.75) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, t * (i % 2 == 0 and -11 or 9), 0)
	end
	if t > c.ghostAt then
		c.ghostAt = t + 0.035
		local e = FX.Ball(at, r * 1.7, color, 0.55)
		FX.Fade(e, 0.32, { Size = Vector3.one * r * 0.3 })
		FX.Burst(at - dir * r, "spark", 4, Color3.new(1, 1, 1), color, 12, 1.1, 0.35)
	end
end

-- Where a falling ball will reach the shields, walls included. nil while it is not on its way down.
local LAND_Z = GameConfig.ARENA_ORIGIN.Z + GameConfig.PADDLE_Z
local PAST_BLOCKS = GameConfig.ARENA_ORIGIN.Z + 3
local function landing(from: Vector3, to: Vector3, radius: number): number?
	local d = to - from
	if d.Z <= 0.01 or to.Z < PAST_BLOCKS or to.Z > LAND_Z then
		return nil
	end
	local half = GameConfig.ARENA_WIDTH / 2 - radius
	local x = to.X - GameConfig.ARENA_ORIGIN.X + d.X / d.Z * (LAND_Z - to.Z)
	local u = (x + half) % (4 * half) -- unfold the bounces off both walls
	return GameConfig.ARENA_ORIGIN.X + (u <= 2 * half and u - half or 3 * half - u)
end

-- Team look: a ring in the seat's colour, strong for your own ball, faint with a name for a friend's.
local function teamLook(v: View, halo: BasePart)
	local part = v.part
	local seat = TeamRules.Seats[part:GetAttribute("Seat") or 0]
	local own = part:GetAttribute("OwnerId") == Players.LocalPlayer.UserId
	local on = inTeam and seat ~= nil
	if on then
		local grow = own and 1.25 or 1
		if part:GetAttribute("BoostColor") then
			grow *= 1.6 -- stay outside the pass glow, or the owner's colour is lost under it
		end
		halo.Size *= Vector3.new(grow, 1, grow)
		halo.Color = seat.Color
		halo.Transparency = own and 0 or 0.3
	end
	if v.grey then
		halo.Color, halo.Transparency = MateGrey.Grey(150), 0.6
	end

	-- a passed ball glows in the passer's colour until the boost is gone
	local boost = part:GetAttribute("BoostColor")
	if boost and not v.aura then
		v.aura = FX.Mesh("FX_Shock", CFrame.new(v.pos), 1, boost, 0.45)
	elseif not boost and v.aura then
		FX.Fade(v.aura, 0.25, { Size = v.aura.Size * 1.4 })
		v.aura = nil
	end
	if v.aura then
		local r = part.Size.X / 2 * (1.6 + 0.12 * math.sin(os.clock() * 14))
		v.aura.Color = v.grey and MateGrey.Tone(boost) or boost
		v.aura.LocalTransparencyModifier = v.grey and 0.5 or 0
		v.aura.Size = HALO_BASE * Vector3.new(r, 6, r)
		v.aura.CFrame = CFrame.new(v.pos.X, FLOOR + 0.5, v.pos.Z) * CFrame.Angles(0, os.clock() * 6, 0)
	end

	if on and not own and not v.tag then
		local g = Instance.new("BillboardGui")
		g.Size, g.StudsOffsetWorldSpace, g.LightInfluence = UDim2.fromOffset(140, 20), Vector3.new(0, 1, 5), 0
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size, l.Font, l.TextSize = 1, UDim2.fromScale(1, 1), Enum.Font.GothamBold, 15
		l.Text, l.TextColor3, l.TextStrokeTransparency = part:GetAttribute("OwnerName") or seat.Tag, seat.Color, 0.3
		l.Parent = g
		g.Parent = v.trail
		v.tag = g
	end

	-- your own ball shows where it is about to come down
	if v.seen ~= part.Position then
		v.landX = v.seen and landing(v.seen, part.Position, part.Size.X / 2)
		v.seen = part.Position
	end
	local x = on and own and v.landX
	if x then
		local mark = v.mark or FX.Mesh("FX_Ring", CFrame.new(0, -90, 0), 1, seat.Color, 0.2)
		v.mark = mark
		local r = 1.7 + 0.25 * math.sin(os.clock() * 12)
		mark.Size = HALO_BASE * Vector3.new(r, 1, r)
		mark.CFrame = CFrame.new(x, FLOOR + 0.3, LAND_Z)
	elseif v.mark then
		v.mark.CFrame = CFrame.new(0, -90, 0)
	end
end

RunService:BindToRenderStep("BallView", Enum.RenderPriority.Camera.Value - 5, function(dt: number)
	for part, v in views do
		local target = part.Position
		if (target - v.pos).Magnitude > 14 then
			v.pos = target
		else
			v.pos = v.pos:Lerp(target, 1 - math.exp(-dt * 22))
		end
		v.trail.CFrame = CFrame.new(v.pos)
		v.grey = MateGrey.On() and MateGrey.IsMate(part)
		if v.rig then
			-- while the practice street is open only its own ball is on stage
			local off = CameraRig.Preview and not part:GetAttribute("Practice")
			v.rig.model.Parent = not off and FX.Folder or nil
			if off then
				(v.halo :: BasePart).Transparency = 1
				AwakeningFX.Follow(part, v.pos, part.Size.X / 2, false)
				continue
			end
			local hero = part:GetAttribute("Hero")
			if hero and hero ~= v.rig.heroId and not v.rig.puppet then
				v.rig.heroId = hero
				v.rig:SetForm(hero)
			end
			local mode = part:GetAttribute("Mode") or ""
			local striking = part:GetAttribute("Strike") == true and not v.rig.puppet
			v.rig.strike = striking
			v.trail.Trail.Lifetime = (striking and 0.7 or 0.42) * AwakeningFX.Trail(part, v.trail.Trail)
			v.rig:Animate(dt, Vector3.new(v.pos.X, FLOOR, v.pos.Z), part.Size.X / 2, mode)
			local burn: Color3 = AwakeningFX.Tint(part) or part:GetAttribute("StrikeColor") or part.Color
			comet(v, striking, v.grey and MateGrey.Tone(burn) or burn)
			local halo = v.halo :: BasePart
			local hero2 = GameConfig.HeroById[v.rig.heroId]
			local r = part.Size.X / 2 * (1.22 + 0.06 * math.sin(os.clock() * 9))
			halo.Size = HALO_BASE * Vector3.new(r, 1, r)
			halo.CFrame = CFrame.new(v.pos.X, FLOOR + 0.32, v.pos.Z)
			halo.Color = Color3.new(1, 1, 1):Lerp(hero2 and hero2.Color or part.Color, 0.45)
			halo.Transparency = 0.15
			teamLook(v, halo)
			if v.tag then
				v.tag.Enabled = not SkillShow.Active -- names have no place in a cutscene
				if v.grey then
					(v.tag:FindFirstChildOfClass("TextLabel") :: TextLabel).TextColor3 = MateGrey.Grey(205)
				end
			end
			if v.rig.puppet then
				halo.Transparency = 1
			end
			AwakeningFX.Follow(part, v.pos, part.Size.X / 2, not v.rig.puppet and not v.grey)
			tornado(v, mode == "SwordTornado" and not v.rig.puppet, AwakeningFX.Mods(part).CycloneRadius or 6, v.grey and MateGrey.Tone(Color3.fromHex("35F08A")) or Color3.fromHex("35F08A"))
		elseif v.blade then
			local t = os.clock()
			v.blade.CFrame = CFrame.new(v.pos) * CFrame.Angles(0, t * 18, 0)
		end
		mateLook(v) -- หลังสุด: ร่างที่เพิ่งเปลี่ยนในเฟรมนี้ก็เทาทันที
	end
end)

local function rigNear(ballId: any, pos: Vector3?): (any, BasePart?)
	local best, bestD, bestPart = nil, math.huge, nil
	for part, v in views do
		if v.rig then
			if ballId and part:GetAttribute("BallId") == ballId then
				return v.rig, part
			end
			local d = pos and (v.pos - pos).Magnitude or 0
			if d < bestD then
				best, bestD, bestPart = v.rig, d, part
			end
		end
	end
	return best, bestPart
end

local function playCutscene(data: any)
	-- the ball may have been spawned by this very cast, or the last scene may still be closing
	local t0 = os.clock()
	local members: { any } = data.Fusion and data.Fusion.Members or { data }
	local function present(): boolean
		local found = 0
		for p, v in views do
			for _, m in members do
				if v.rig and p:GetAttribute("BallId") == m.BallId then
					found += 1
				end
			end
		end
		return found >= #members
	end
	while os.clock() - t0 < 0.8 and (SkillShow.Active or not present()) do
		task.wait()
	end
	data.Elapsed = os.clock() - t0
	trueColours()
	if data.Fusion then
		local team, extras = {}, {}
		for i, m in members do
			local rig, part = nil, nil
			for p, v in views do
				if v.rig and p:GetAttribute("BallId") == m.BallId then
					rig, part = v.rig, p
				end
			end
			if not rig then -- its ball has not reached this client: a stand-in plays the part
				rig = OrbHero.new(m.HeroId)
				table.insert(extras, rig)
			end
			team[i] = { rig = rig, part = part, heroId = m.HeroId, at = m.BallPosition }
		end
		SkillShow.Play(data, team[1].rig, team)
		for _, rig in extras do
			rig:Destroy()
		end
		return
	end
	local rig, part = rigNear(data.BallId, data.BallPosition)
	if rig then
		data.BallPart = part
		if data.Mimic then
			-- a copied technique: he performs it himself, or as a ghost of its hero where the scene needs that hero's gear
			local look = MimicLook.Start(rig, data)
			AwakeningFX.Scene(data, rig)
			SkillShow.Play(data, rig)
			look()
			return
		end
		if data.HeroId and rig.heroId ~= data.HeroId then
			rig.heroId = data.HeroId
			rig:SetForm(data.HeroId)
		end
		AwakeningFX.Scene(data, rig)
		SkillShow.Play(data, rig)
	end
end
(FX :: any).PlayCutscene = playCutscene; -- used by SkillPreview
(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(data: any)
	if LobbyShow.InMatch and not CameraRig.Preview and type(data) == "table" and data.HeroId then -- a scene of the boss's side is not ours
		playCutscene(data)
	end
end)

-- In-play beats: slashes, stretches and hops.
local swing = 0
;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, data: any)
	if not LobbyShow.InMatch or type(data) ~= "table" or typeof(data.Position) ~= "Vector3" then
		return
	end
	if kind == "BandanaDashSlash" or kind == "HeroRush" or kind == "StretchPunchChain" or kind == "PaddleBounce" or kind == "AlleyOop" then
		local rig, ball = rigNear(data.BallId, data.Position)
		if not rig then
			return
		end
		local pos: Vector3 = data.Position
		if kind == "BandanaDashSlash" or kind == "HeroRush" then
			local tint: Color3 = kind == "HeroRush" and data.Color or Color3.fromHex("35F08A")
			if ball and MateGrey.On() and MateGrey.IsMate(ball) then
				tint = MateGrey.Tone(tint)
			end
			rig.slashT = 0
			swing += 1
			local from = rig.pose.cf.Position
			local dir = Vector3.new(pos.X - from.X, 0, pos.Z - from.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
			local cf = CFrame.lookAt(pos + Vector3.new(0, 1.6, 0), pos + Vector3.new(0, 1.6, 0) + dir)
			FX.Slash(cf * CFrame.new(0, 0, 3) * CFrame.Angles(0, 0, math.rad(swing % 2 == 0 and 24 or -24)), 6.5, tint, 0.28)
			FX.Cut(cf * CFrame.Angles(0, math.rad(swing % 2 == 0 and 28 or -28), 0), 15, tint, 0.22, 0.5)
			FX.Sound("slash", 0.9 + (swing % 4) * 0.08)
			FX.Shake(0.6)
		elseif kind == "StretchPunchChain" then
			rig.stretchT, rig.stretchTo = 0, pos
			rig.hopT = 0
			FX.Star(CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(math.rad(-60), 0, 0), 4, Color3.fromHex("FFE27A"), 0.3)
			FX.Ring(pos - Vector3.new(0, 0.8, 0), 0.6, 5, Color3.new(1, 1, 1), 0.3, "FX_Ring")
			FX.Sound("land", 1.1, 1.2)
			FX.Shake(0.45)
		else
			rig.hopT = 0
			FX.Ring(Vector3.new(pos.X, FLOOR + 0.3, pos.Z), 0.6, 4, data.Color or Color3.new(1, 1, 1), 0.3, "FX_Ring")
			FX.Sound("bounce", 1.25, 0.8)
			FX.Shake(0.15)
		end
	end
end)
