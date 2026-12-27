--!strict
-- Rubber Laugh Captain's Q: he pumps himself full of steam, turns pink, drops his hat and blinks from blow to blow.
-- The look of the form, the scene that starts it, his poses while it lasts and the picture of every blink are in here;
-- what the form does is in HeroPowers ("the blink form"). Flat cel paint throughout: nothing in this file glows.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local SteamForm = { Mode = "StretchPunchChain" }

local V, A = Vector3.new, CFrame.Angles
local hex = Color3.fromHex
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local MATTE = Enum.Material.SmoothPlastic
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local AWAY = CFrame.new(0, -90, 0)
local HERO = "RubberCaptain"
local STEAM, SHADE, PINK, HOT = hex("FFFFFF"), hex("FFDDE2"), hex("FF8896"), hex("F0506E")
local SKIN_TONE = hex("F0697C") -- plain parts, next to the tinted meshes under the same light
local SHORTS = hex("2B3A67")
local rng = FX.Rng

------------------------------------------------------------------ paint
-- Parts of one colour stand in one Model whose Highlight fills them: they melt into one shape with one outline, and are
-- as bright at night as they were picked. The Highlight only takes parts without any transparency.
local pots: { [string]: { model: Model, light: Highlight, n: number } } = {}
local function paint(p: BasePart, color: Color3)
	local key = color:ToHex()
	local pot = pots[key]
	if not pot then
		local model, h = Instance.new("Model"), Instance.new("Highlight")
		model.Name = "SteamPaint"
		h.FillColor, h.FillTransparency = color, 0.08
		h.OutlineColor, h.OutlineTransparency = hex("B9566B"), color == STEAM and 0.35 or 1
		h.DepthMode, h.Enabled, h.Parent = Enum.HighlightDepthMode.Occluded, false, model
		pot = { model = model, light = h, n = 0 }
		pots[key] = pot
		model.ChildAdded:Connect(function(c)
			if c:IsA("BasePart") then
				pot.n += 1
				h.Enabled = true
			end
		end)
		model.ChildRemoved:Connect(function(c)
			if c:IsA("BasePart") then
				pot.n -= 1
				h.Enabled = pot.n > 0
			end
		end)
		model.Parent = FX.Folder
	end
	p.Material, p.Color, p.Transparency, p.CastShadow = MATTE, color, 0, false
	p.Parent = pot.model
end
local function mesh(name: string, cf: CFrame, size: Vector3, color: Color3): BasePart
	local p = (Kit:WaitForChild(name) :: BasePart):Clone()
	if p:IsA("MeshPart") then
		p.TextureID = ""
	end
	p.Size, p.CFrame = p.Size * size, cf
	paint(p, color)
	return p
end
local function box(cf: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Size, p.CFrame = size, cf
	paint(p, color)
	return p
end
-- grows or shrinks into `goal` and is gone. It never turns see-through: the paint would drop off
local function wipe(p: BasePart, t: number, goal: { [string]: any }, style: string?, dir: string?)
	FX.Tween(p, t, goal, style or "Quart", dir)
	Debris:AddItem(p, t)
end
local function ring(at: Vector3, r0: number, r1: number, color: Color3, t: number)
	local p = mesh("FX_Ring", CFrame.new(at) * A(0, rng:NextNumber(0, 6), 0), V(r0, 3, r0), color)
	local s = (Kit:WaitForChild("FX_Ring") :: BasePart).Size
	wipe(p, t, { Size = s * V(r1, 0.3, r1) })
end
local function star(at: Vector3, size: number, color: Color3, t: number)
	local eye = (workspace.CurrentCamera :: Camera).CFrame.Position
	local p = mesh("FX_Star", CFrame.lookAt(at, eye) * A(-pi / 2, 0, 0) * A(0, rng:NextNumber(0, 6), 0), V(0.35, 1, 0.35) * size, color)
	FX.Tween(p, t * 0.35, { Size = p.Size * V(3, 1, 3) }, "Quint")
	task.delay(t * 0.35, wipe, p, t * 0.65, { Size = p.Size * V(0.1, 1, 0.1), CFrame = p.CFrame * A(0, 0.9, 0) }, "Quad", "In")
end

------------------------------------------------------------------ steam
type Puff = { p: BasePart, at: Vector3, v: Vector3, born: number, life: number, size: number, turn: CFrame, color: Color3 }
local puffs: { Puff } = {}
local spare: { [string]: { BasePart } } = {}
local PUFF = (Kit:WaitForChild("Puff") :: BasePart).Size
local MOST = 140
local clock, pace = 0, 1 -- the steam has a clock of its own: `pace` below 1 is slow motion
local stepping: RBXScriptConnection? = nil
local lastUse = 0

type Ghost = { rig: any, light: Highlight, born: number, life: number, scale: number, busy: boolean }
local ghosts: { [string]: { Ghost } } = {}

local function park(i: number)
	local q = puffs[i]
	puffs[i] = puffs[#puffs]
	puffs[#puffs] = nil
	q.p.Parent = nil
	table.insert(spare[q.color:ToHex()], q.p)
end
-- Everything off the street at once: another scene starts, or nobody has steamed for a while.
function SteamForm.Clear()
	for i = #puffs, 1, -1 do
		park(i)
	end
	for _, list in spare do
		for _, p in list do
			p:Destroy()
		end
	end
	table.clear(spare)
	for _, list in ghosts do
		for _, g in list do
			g.rig:Destroy()
		end
	end
	table.clear(ghosts)
	for _, pot in pots do
		for _, p in pot.model:GetChildren() do
			if p:IsA("BasePart") then
				p:Destroy()
			end
		end
		pot.model:Destroy()
	end
	table.clear(pots)
	if stepping then
		stepping:Disconnect()
		stepping = nil
	end
end
local function step(dt: number)
	local now = os.clock()
	dt *= pace
	clock += dt
	for i = #puffs, 1, -1 do
		local q = puffs[i]
		local k = (clock - q.born) / q.life
		if k >= 1 then
			park(i)
		elseif k >= 0 then
			q.v = q.v * math.exp(-dt * 2.6) + V(0, 5 * dt, 0)
			q.at += q.v * dt
			local s = k < 0.3 and 0.35 + 0.65 * (1 - (1 - k / 0.3) ^ 2) or 1 - ((k - 0.3) / 0.7) ^ 2
			q.p.Size = PUFF * q.size * math.max(0.03, s)
			q.p.CFrame = CFrame.new(q.at) * q.turn * A(k * 1.4, k, 0)
		end
	end
	for _, list in ghosts do
		for _, g in list do
			if g.busy then
				local k = (now - g.born) / g.life
				if k >= 1 then
					g.busy = false
					g.rig.model.Parent = nil
				else -- the outline stays a moment longer than the body
					g.light.FillTransparency = 0.12 + 0.88 * k * k
					g.light.OutlineTransparency = 0.1 + 0.9 * k ^ 4
					g.rig.pose.scale = g.scale * (1 - 0.18 * k)
					g.rig:Render()
				end
			end
		end
	end
	if now - lastUse > 1.2 then
		SteamForm.Clear()
	end
end
local function wake()
	lastUse = os.clock()
	if not stepping then
		stepping = RunService.RenderStepped:Connect(step)
	end
end
local function puff(at: Vector3, v: Vector3, size: number, life: number, after: number?, color: Color3?)
	if #puffs >= MOST then
		return
	end
	wake()
	local c = color or STEAM
	local key = c:ToHex()
	spare[key] = spare[key] or {}
	local turn = A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
	local p = table.remove(spare[key])
	if p then
		p.CFrame, p.Size = AWAY, PUFF * 0.03
		paint(p, c)
	else
		p = mesh("Puff", AWAY, V(0.03, 0.03, 0.03), c)
	end
	table.insert(puffs, { p = p :: BasePart, at = at, v = v, born = clock + (after or 0), life = life, size = size, turn = turn, color = c })
end
-- all round, low over the street
local function gust(at: Vector3, n: number, speed: number, size: number, life: number)
	for i = 1, n do
		local a = i / n * 2 * pi + rng:NextNumber(-0.25, 0.25)
		puff(at, V(cos(a) * speed, rng:NextNumber(0.5, 3), sin(a) * speed), size * rng:NextNumber(0.7, 1.1), life * rng:NextNumber(0.8, 1.15), nil, i % 4 == 0 and SHADE or nil)
	end
end
-- a curl: a row of puffs along a bent line, fat at the root and thin at the tip, that climbs as one
local function wisp(at: Vector3, dir: Vector3, long: number, size: number, life: number)
	local side = dir:Cross(V(0, 0, 1))
	side = side.Magnitude > 0.1 and side.Unit or V(1, 0, 0)
	local bend = rng:NextNumber(0.6, 1.1) * (rng:NextNumber() < 0.5 and -1 or 1)
	local n = 7
	for i = 0, n - 1 do
		local k = i / (n - 1)
		puff(at + dir * long * k * 0.55 + side * sin(k * pi * 1.5) * bend * long * 0.2, dir * long * 1.5 * (0.6 + k), size * (1 - 0.72 * k), life * (1 - 0.25 * k), k * 0.1)
	end
end

------------------------------------------------------------------ the look
-- His skin is painted into the texture of his meshes. Kit.SteamSkin holds one surface per texture (made by
-- tools/claude_runs/rq_kit.py); its Color multiplies the paint, so only this form is pink and no mesh is changed. The
-- renderer needs a moment to mix a surface it has never drawn and shows bare white until then, so a speck of each stays
-- on the street from the start.
local SKIN = { Body = "Body", HandR = "Limb", HandL = "Limb", PointR = "Limb", PointL = "Limb" }
local LIMBS = { "ArmR", "ArmL", "LegR", "LegL" }

task.spawn(function()
	local from = Kit:WaitForChild("SteamSkin")
	for i, l in { { "Sun_Body", "Body" }, { "Hand_Fair", "Limb" }, { "Point_Fair", "Limb" } } do
		local p = (Kit:WaitForChild(l[1]) :: BasePart):Clone()
		p.Name, p.Size, p.CFrame, p.CastShadow = "SteamWarm", p.Size * 0.02, CFrame.new(0.3 * i, FLOOR + 0.1, -2.4), false
		from:WaitForChild(l[2]):Clone().Parent = p
		p.Parent = FX.Folder
	end
end)

-- Hat off; `pink`: and steamed through.
function SteamForm.Dress(rig: any, pink: boolean)
	if rig.formId ~= HERO then
		return -- somebody who has only copied the technique keeps his own clothes
	end
	local s = rig.steam
	if not s or s.body ~= rig.parts.Body.part then -- SetForm has made new parts since
		s = { body = rig.parts.Body.part, skins = {}, limbs = {}, pink = false }
		rig.steam = s
		for _, key in LIMBS do
			s.limbs[key] = rig.parts[key].part.Color
		end
		rig:_show("Hat", false)
	end
	if pink and not s.pink then
		s.pink = true
		local from = Kit:FindFirstChild("SteamSkin")
		for key, name in SKIN do
			local e, src = rig.parts[key], from and from:FindFirstChild(name)
			if e and src then
				local skin = src:Clone()
				skin.Parent = e.part
				table.insert(s.skins, skin)
			end
		end
		for key in s.limbs do
			rig.parts[key].part.Color = SKIN_TONE
		end
	end
end
function SteamForm.Undress(rig: any)
	local s = rig.steam
	if not s then
		return
	end
	rig.steam = nil
	if rig.parts.Body and s.body == rig.parts.Body.part then
		for _, skin in s.skins do
			skin:Destroy()
		end
		for key, color in s.limbs do
			rig.parts[key].part.Color = color
		end
		rig:_show("Hat", true)
	end
end

-- Knees and an elbow. The hero ball's limbs are straight lines; the low crouch needs them bent. `at` holds the joints in
-- the world; it is read every time the rig is drawn. Returns what takes them off again.
local function joints(rig: any, at: { [string]: Vector3 }): () -> ()
	local made: { [string]: Part } = {}
	local function limb(key: string, color: Color3, ball: boolean?): Part
		local p = Instance.new("Part")
		p.Name, p.Shape = "Joint" .. key, ball and Enum.PartType.Ball or Enum.PartType.Cylinder
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Parent = MATTE, color, rig.model
		made[key] = p
		return p
	end
	for _, s in { "R", "L" } do
		limb("Thigh" .. s, SHORTS)
		limb("Shin" .. s, PINK)
		limb("Knee" .. s, PINK, true)
	end
	limb("Upper", PINK)
	limb("Fore", PINK)
	limb("Elbow", PINK, true)
	local function line(key: string, a: Vector3, b: Vector3, w: number)
		made[key].Size = V(math.max(0.05, (b - a).Magnitude), w, w)
		made[key].CFrame = CFrame.lookAt((a + b) / 2, b) * A(0, pi / 2, 0)
	end
	rig.Render = function(self: any, shown: any)
		OrbHero.Render(self, shown)
		if self.steamGone then -- in one frame, not shrinking
			for _, e in self.parts do
				e.part.CFrame = AWAY
			end
			for _, q in made do
				q.CFrame = AWAY
			end
			return
		end
		local swell = 1 + 0.3 * (self.steamPulse or 0)
		local p = shown or self.pose
		local S, cf: CFrame = p.scale, p.cf
		local skin = self.parts.ArmR.part.Color
		for key, q in made do
			if key:sub(1, 5) ~= "Thigh" then
				q.Color = skin
			end
		end
		for _, s in { "R", "L" } do
			self:_show("Leg" .. s, false)
			local sx = s == "R" and 1 or -1
			local hip = cf:PointToWorldSpace(V(sx * 0.5, -0.62, 0.1) * p.squash * S)
			local foot = cf:PointToWorldSpace((s == "R" and p.rf or p.lf).Position * S)
			local knee = at["Knee" .. s]
			line("Thigh" .. s, hip, knee, 0.56 * S * swell)
			line("Shin" .. s, knee, foot, 0.34 * S * swell)
			made["Knee" .. s].Size, made["Knee" .. s].CFrame = V(0.46, 0.46, 0.46) * S * swell, CFrame.new(knee)
		end
		self:_show("ArmL", false)
		local shoulder = cf:PointToWorldSpace(V(-0.9, -0.12, -0.05) * p.squash * S)
		line("Upper", shoulder, at.Elbow, 0.27 * S)
		line("Fore", at.Elbow, cf:PointToWorldSpace(p.lh.Position * S), 0.27 * S)
		made.Elbow.Size, made.Elbow.CFrame = V(0.27, 0.27, 0.27) * S, CFrame.new(at.Elbow)
	end
	return function()
		rig.Render = nil -- the class's own again
		rig.steamGone, rig.steamPulse = nil, nil
		for _, p in made do
			p:Destroy()
		end
		for _, key in { "LegR", "LegL", "ArmL" } do
			rig:_show(key, true)
		end
	end
end

------------------------------------------------------------------ in play
-- What he leaves behind: his silhouette in one pink, crouched or with the fist out. `held`: this very pose, in steam.
local function silhouette(hero: string, at: Vector3, yaw: number, scale: number, punching: boolean, held: any?)
	local list = ghosts[hero] or {}
	ghosts[hero] = list
	local g: Ghost? = nil
	for _, q in list do
		if not q.busy then
			g = q
		end
	end
	if not g then
		if #list >= 4 then
			return
		end
		local rig: any = OrbHero.new(hero, PINK)
		rig.puppet = true
		for _, e in rig.parts do
			e.part.Material, e.part.Color, e.part.CastShadow = MATTE, PINK, false
		end
		local light = Instance.new("Highlight")
		light.FillColor, light.OutlineColor, light.DepthMode = PINK, STEAM, Enum.HighlightDepthMode.Occluded
		light.Parent = rig.model
		g = { rig = rig, light = light, born = 0, life = 0, scale = 1, busy = false }
		table.insert(list, g :: Ghost)
	end
	local q = g :: Ghost
	q.born, q.life, q.scale, q.busy = os.clock(), 0.3, scale, true
	local p = q.rig.pose
	p.scale, p.eyes, p.mouth, p.squash = scale, "None", "None", punching and V(0.92, 0.92, 1.18) or V(1.08, 0.9, 1.08)
	for key, e in q.rig.parts do -- no face and no hat, and no part see-through or the paint drops off
		local off = key == "Hat" or key:match("^Eyes") or key:match("^Mouth") or key:match("^Point") or key:match("^Flame") or key:match("^Blade")
		e.part.Transparency = off and 1 or 0
	end
	p.cf = CFrame.new(at.X, FLOOR + scale * (punching and 1.5 or 1.2), at.Z) * A(0, yaw, 0) * A(rad(punching and -34 or -20), 0, 0)
	if punching then
		p.rh, p.lh = CFrame.new(0.45, 0.35, -2.1), CFrame.new(-1.2, -0.3, 0.7)
		p.rf, p.lf = CFrame.new(0.5, -1.2, 0.9) * A(-0.9, 0, 0), CFrame.new(-0.6, -1.35, -0.2)
	else
		p.rh, p.lh = CFrame.new(0.5, -1.0, -0.8), CFrame.new(-1.3, -0.5, -0.3)
		p.rf, p.lf = CFrame.new(1.2, -1.0, 0), CFrame.new(-1.2, -1.0, 0)
	end
	if held then
		q.life = 0.42
		p.cf, p.squash, p.rh, p.lh, p.rf, p.lf = held.cf, held.squash, held.rh, held.lh, held.rf, held.lf
	end
	q.light.FillColor, q.light.OutlineColor = held and STEAM or PINK, held and PINK or STEAM
	q.light.FillTransparency, q.light.OutlineTransparency = 0.12, 0.1
	q.rig:Render()
	q.rig.model.Parent = FX.Folder
	wake()
end

local blows = 0
-- The picture of one blink, see HeroPowers.BlinkDone.
function SteamForm.Blink(d: any)
	local from, to: Vector3 = d.Position, d.To
	local way = V(to.X - from.X, 0, to.Z - from.Z)
	local long = way.Magnitude
	local dir = long > 0.05 and way.Unit or V(0, 0, -1)
	local lift = V(0, 2.6, 0)
	local scale = (d.Radius or GameConfig.BALL_RADIUS) * 0.77
	blows += 1
	if long > 2 then
		silhouette(d.Hero or HERO, from, math.atan2(-dir.X, -dir.Z), scale, blows % 2 == 0 or d.First == true)
		gust(from + V(0, 1.2, 0), d.First and 10 or 5, d.First and 9 or 6, d.First and 1.5 or 1.05, 0.42)
		-- the line he took: a pink edge, a white heart, thin where he left
		local a, b = from + lift, to + lift
		for i, l in { { PINK, 1.15, 0.2 }, { STEAM, 0.5, 0.26 } } do
			local w = (l[2] :: number) * (d.First and 1.8 or 1)
			local cf = CFrame.lookAt(a:Lerp(b, 0.5) + V(0, (i - 1) * 0.35, 0), b + V(0, (i - 1) * 0.35, 0))
			local p = box(cf, V(w, w * 0.5, long), l[1] :: Color3)
			wipe(p, l[3] :: number, { Size = V(0.04, 0.04, long * 0.35), CFrame = cf * CFrame.new(0, 0, -long * 0.32) }, "Quad", "In")
		end
		FX.Sound("swing", rng:NextNumber(1.5, 1.9), 0.55)
	end
	local met = d.Met
	if met == "boss" or met == "block" then
		local big = (d.First and 2 or met == "boss" and 1.35 or 1) * (d.Strong and 1 or 0.72)
		local at = to + lift + dir * scale * 0.9 + V(0, 1.2, 0)
		star(at, 3.4 * big, HOT, 0.26)
		star(at + V(0, 0.4, 0.2), 2.1 * big, STEAM, 0.2)
		ring(V(to.X, FLOOR + 0.5, to.Z), 1, 3.4 * big, STEAM, 0.28)
		if d.Strong then
			ring(V(to.X, FLOOR + 0.35, to.Z), 0.8, 4.4 * big, PINK, 0.34)
			gust(to + dir + V(0, 1.6, 0), 4, 7 * big, 0.85 * big, 0.36)
		end
		FX.Sound("punch", rng:NextNumber(0.95, 1.2) - (d.First and 0.25 or 0), d.First and 1.4 or 0.75)
		FX.Shake(d.First and 1.8 or d.Strong and 0.5 or 0.25)
		if d.First then
			FX.ImpactFrame(PINK)
			FX.SpeedLines(0.25, SHADE)
			gust(to + V(0, 1.6, 2), 9, 13, 1.7, 0.6)
		end
	elseif met == "wall" then
		ring(V(to.X, FLOOR + 0.5, to.Z), 0.6, 2.6, PINK, 0.24)
		gust(to + V(0, 1.4, 0), 3, 5, 0.8, 0.32)
		FX.Sound("thump", 1.5, 0.45)
	end
end

-- Is this rig in the form right now? `mode`: the ball's Mode attribute, a moment later than the end of his scene.
function SteamForm.Sync(rig: any, mode: string): boolean
	if rig.steamScene then
		return false -- the scene dresses him itself
	end
	local on = not rig.puppet and (mode == SteamForm.Mode or os.clock() < (rig.steamHold or 0))
	if on then
		SteamForm.Dress(rig, true)
	else
		SteamForm.Undress(rig)
	end
	return on
end

-- Instead of OrbHero.Animate while the form lasts: he does not run, he is there. Fist out as he arrives, then low.
function SteamForm.Animate(rig: any, dt: number, ground: Vector3, radius: number)
	local now = os.clock()
	local p = rig.pose
	local last: Vector3 = rig.last or ground
	local move = V(ground.X - last.X, 0, ground.Z - last.Z)
	if move.Magnitude > 1 then
		rig.yaw = math.atan2(-move.X, -move.Z)
		rig.steamAt = now
		rig.steamArm = not rig.steamArm
	end
	rig.last, rig.speed = ground, 0
	rig.slashT += dt
	rig.hopT += dt
	rig.stretchT += dt
	local S = radius * 0.77
	local age = now - (rig.steamAt or 0)
	local out = math.clamp(1 - (age - 0.07) / 0.06, 0, 1) -- 1: the fist is out
	local beat = sin(now * 26) * 0.035
	p.scale, p.squash = S, V(1.06 + beat, 0.92 - beat, 1.06 + beat):Lerp(V(0.9, 0.9, 1.2), out)
	p.eyes, p.mouth, p.swords, p.point, p.fold, p.limb, p.fire, p.boot, p.armWidth = "EyesOpen", "MouthGrin", 0, false, 0, 1, 0, 1, 0.13
	local hit, back = CFrame.new(0.35, 0.3, -2), CFrame.new(1.25, -0.35, 0.6)
	local low = CFrame.new(1.05, -0.75, -0.75)
	local right = low:Lerp(rig.steamArm and hit or back, out)
	local left = low:Lerp(rig.steamArm and back or hit, out)
	p.rh, p.lh = right, CFrame.new(-left.X, left.Y, left.Z)
	p.fist = 1 + 0.35 * (rig.steamArm and out or 0)
	p.rf = CFrame.new(0.95, -1.12, 0.1):Lerp(CFrame.new(0.5, -1.2, 0.85) * A(-0.8, 0, 0), out)
	p.lf = CFrame.new(-0.95, -1.12, 0.1):Lerp(CFrame.new(-0.5, -1.3, 0.3) * A(-0.4, 0, 0), out)
	p.cf = CFrame.new(ground + V(0, 1.32 * S, 0)) * A(0, rig.yaw, 0) * A(rad(-14 - 22 * out), 0, 0)
	rig:Sway(dt, p.cf, S, move.Magnitude > 1)
	rig:Render()
	if now >= (rig.steamNext or 0) then -- it never stops pouring off him
		rig.steamNext = now + 0.045
		local a = rng:NextNumber(0, 2 * pi)
		puff(ground + V(cos(a) * S * 0.8, S * rng:NextNumber(1.2, 2.2), sin(a) * S * 0.8), V(cos(a) * 2.5, 5, sin(a) * 2.5), rng:NextNumber(0.55, 0.95), rng:NextNumber(0.35, 0.5))
	end
end

------------------------------------------------------------------ the scene
-- He drops low and slams a fist on the street, the hat slides onto his back. Then slow motion: the lens creeps in while he
-- pumps, turns pink and steams. Stillness, his eyes flash out of the shadow, and only his shape in steam is left.
local DROP, SLAM, HOLD, GLINT, GONE = 0.12, 0.42, 0.65, 1.52, 1.74 -- seconds into a scene of 2
local PUMPS = { 0.72, 1.1 }
function SteamForm.Scene(h: any): (c: any) -> ()
	local run, lerp, smooth = h.run, h.lerp, h.smooth
	local function perform(c: any, at: { [string]: Vector3 })
		local rig, p, S, pos = c.rig, c.pose, c.S, c.pos
		local up = 0 -- the lens is low: a block close in front is hopped onto, one further off is looked over
		local near: BasePart?, gap = nil, 6
		for _, b in c.glass do
			local dz = b.Position.Z - b.ExtentsSize.Z / 2 - pos.Z
			if b.Position.Y + b.ExtentsSize.Y / 2 > pos.Y + 0.1 then
				up = 2.8
				if dz < gap then
					near, gap = b, dz
				end
			end
		end
		if near then
			local half = near.ExtentsSize / 2
			pos, up = V(math.clamp(pos.X, near.Position.X - half.X * 0.6, near.Position.X + half.X * 0.6), near.Position.Y + half.Y, near.Position.Z), 0
		end
		if up == 0 then -- he stands on them now, so they are a floor and not a pane of glass
			for _, b in c.glass do
				b.LocalTransparencyModifier = 0
			end
			table.clear(c.glass)
		end
		local turn = CFrame.new(pos) * A(0, pi - 0.12, 0) -- he looks into the lens
		local function spot(x: number, y: number, z: number): Vector3
			return turn * (V(x, y, z) * S)
		end
		-- hands and feet that stay where they are on the street, however the body moves
		local function hold(w: Vector3, r: CFrame): CFrame
			local rel = p.cf:ToObjectSpace(CFrame.new(w) * turn.Rotation * r)
			return CFrame.new(rel.Position / S) * rel.Rotation
		end
		local function crouch(k: number, deep: number)
			local high = lerp(OrbHero.STAND, 1.42 - 0.16 * deep, k)
			p.cf = CFrame.new(spot(0, high, -0.12 * k)) * turn.Rotation * A(rad(-43) * k, 0, rad(-5) * k)
			p.squash = V(1 + 0.07 * deep, 1 - 0.1 * deep, 1 + 0.07 * deep)
			p.rf, p.lf = hold(spot(lerp(0.42, 1.5, k), 0.2, 0.1), A(0, rad(-28) * k, 0)), hold(spot(lerp(-0.42, -1.5, k), 0.2, 0.1), A(0, rad(28) * k, 0))
			at.KneeR, at.KneeL = spot(lerp(0.5, 1.5, k), lerp(0.7, 1.12 - 0.06 * deep, k), lerp(-0.1, -0.5, k)), spot(lerp(-0.5, -1.5, k), lerp(0.7, 1.12 - 0.06 * deep, k), lerp(-0.1, -0.5, k))
			local fist = spot(1.3, 1.4, -0.3):Lerp(spot(0.62, 0.3, -1.12), k)
			p.rh, p.fist = hold(fist, A(rad(-90) * k, 0, 0)), 1 + 0.3 * k
			p.lh = hold(spot(-1.3, 1.4, -0.3):Lerp(at.KneeL + V(0, 0.27 * S, 0), k), A(rad(-20), rad(35) * k, 0))
			at.Elbow = spot(-1.3, 1.5, 0):Lerp(spot(-1.72, 1.95, -0.05), k)
			p.eyes, p.mouth = k > 0.6 and "EyesShut" or "EyesOpen", "MouthSmirk"
		end
		local D: number = c.data.Duration
		local pace1 = D / 2
		local eye = turn * CFrame.new(0, 0, 0)
		local function look(side: number, back: number, high: number, aim: number, fov: number, roll: number)
			CameraRig.Look((eye * CFrame.new(side, high + up, -back)).Position, pos + turn.RightVector * 0.55 * S + V(0, aim * S, 0), fov, roll)
		end
		FX.Mood(hex("FFD9DF"), -0.05, 0.15, 0.08)
		local lamp = Instance.new("Part") -- the night is blue and would turn the pink violet
		lamp.Size, lamp.Transparency, lamp.CFrame = V(0.1, 0.1, 0.1), 1, CFrame.new(spot(0.6, 3.1, -3.4))
		lamp.Anchored, lamp.CanCollide, lamp.CanTouch, lamp.CanQuery = true, false, false, false
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = hex("FFE6E0"), 18, 1.7, lamp
		lamp.Parent = FX.Folder
		c.trash[#c.trash + 1] = lamp

		-- the shadow of his hair over the eyes: a flat shell that only comes through his face as a band under the fringe
		local hat: BasePart?, shade: Part? = nil, nil
		if rig.formId == HERO then
			local e = rig.parts.Hat
			local h = e.part:Clone() :: BasePart
			h.Size, h.Transparency, h.Parent = e.size * S, 0, rig.model
			c.trash[#c.trash + 1] = h
			hat = h
			local q = Instance.new("Part")
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
			q.Material, q.Color, q.Transparency, q.Size, q.Parent = MATTE, hex("120814"), 1, V(2.16, 1.45, 2.1) * S, rig.model
			local round = Instance.new("SpecialMesh") -- a ball part would stay a true ball
			round.MeshType, round.Parent = Enum.MeshType.Sphere, q
			c.trash[#c.trash + 1] = q
			shade = q
			SteamForm.Dress(rig, false)
		end
		local flush = 0
		-- everything that hangs on him, once a frame: hat, shadow, heartbeat
		local function wear(t: number)
			if rig.steamGone then
				return
			end
			local pulse = 0
			for _, at0 in PUMPS do
				if t > at0 then
					pulse = math.max(pulse, math.exp(-(t - at0) * 7))
				end
			end
			rig.steamPulse = pulse
			if rig.highlight then
				rig.highlight.FillColor = HOT
				rig.highlight.FillTransparency = 1 - math.max(flush, 0.42 * pulse)
			end
			local body: CFrame = (rig.drawn or p).cf
			if hat then
				local e = rig.parts.Hat
				local k = math.clamp((t - DROP) / (HOLD - 0.05 - DROP), 0, 1)
				local ease = smooth(k)
				local on, back = CFrame.new(e.c * S), CFrame.new(V(0.3, 0.05, 1.3) * S) * A(rad(74), 0, rad(-12))
				local cf = body * on:Lerp(back, ease)
				local arc = V(0, 0.9 * S * sin(pi * k), 0) + turn.RightVector * (1.5 * S * sin(pi * k))
				hat.CFrame = (cf + arc) * A(0, 0, -2 * pi * ease) * e.turn
			end
			if shade then
				shade.CFrame = body * CFrame.new(V(0, 0.18, -0.045) * S)
				shade.Transparency = 1 - 0.55 * math.clamp((t - SLAM) / 0.2, 0, 1) * (t > GLINT + 0.03 and 0.45 or 1)
			end
		end

		-- 1. a small hop, the hat comes loose, and down onto the fist
		run(c, D * HOLD / 2, function(_: number, _: number, now: number)
			local t = now / pace1
			if t > DROP and c.once("hat") then
				FX.Sound("swing", 0.9, 0.9)
			end
			if t > SLAM and c.once("slam") then
				ring(spot(0.62, 0.12, -1.12), 1, 8.5, STEAM, 0.45)
				ring(spot(0.62, 0.2, -1.12), 0.6, 5, SHADE, 0.36)
				for i = 0, 7 do -- along the street, out to both sides: never up in front of him
					local s = i % 2 == 0 and 1 or -1
					puff(spot(s * 1.1, 0.2, 0.25), turn.RightVector * s * (9 + 2.2 * i) + turn.LookVector * (3 - i), 0.5 + 0.08 * i, 0.45)
				end
				FX.Sound("punch", 0.55, 1.6)
				FX.Shake(1.6)
				CameraRig.Hit(0.8)
			end
			local fall = math.clamp((t - 0.24) / (SLAM - 0.24), 0, 1) ^ 2
			local land = t > SLAM and math.exp(-(t - SLAM) * 11) or 0
			crouch(fall, 0.3 + 1.5 * land)
			p.cf += V(0, 0.75 * S * sin(pi * math.clamp(t / 0.36, 0, 1)) * (1 - fall), 0)
			p.eyes = t > 0.3 and "EyesShut" or "EyesOpen"
			wear(t)
			local k = smooth(t / HOLD)
			look(-3.4 + 1.6 * k, lerp(13.5, 11.2, k), lerp(4, 2.2, k), lerp(1.75, 1.15, k), 48, lerp(-6, -3, k))
		end)
		-- 2. slow motion: pump, pump
		FX.Mood(hex("FFC2CC"), -0.22, 0.2, 0.12)
		run(c, D * GLINT / 2, function(_: number, _: number, now: number)
			local t = now / pace1
			local since = 9
			for i, at0 in PUMPS do
				if t > at0 then
					since = t - at0
					if c.once("pump" .. i) then -- every heartbeat throws a wave of it up his back
						if i == 1 then
							SteamForm.Dress(rig, true)
							FX.Sound("wind", 0.8, 1, 1.1)
						end
						ring(spot(0, 0.15, 0), 2, 7 + 2 * i, i == 1 and PINK or STEAM, 0.6)
						for s = -1, 1, 2 do
							wisp(spot(s * 0.7, 1.9, 0.95), (turn.RightVector * s * 0.55 + V(0, 1, 0)).Unit, 6 + i, 1.5, 0.62)
							wisp(spot(s * 1.75, 1.2, 0.5), (turn.RightVector * s * 1.2 + V(0, 0.9, 0)).Unit, 4.6, 0.95, 0.55)
						end
						FX.Sound("thump", 0.5 + 0.08 * i, 1.6)
						FX.Shake(0.7)
					end
				end
			end
			pace = 0.26 + 0.74 * math.exp(-since * 10) -- out it bursts, and hangs in the air
			flush = t < PUMPS[1] and 0.5 * math.clamp((t - HOLD) / (PUMPS[1] - HOLD), 0, 1) or 0
			if c.steamed == nil or os.clock() - c.steamed > 0.045 then
				c.steamed = os.clock()
				local a = rng:NextNumber(-1, 1)
				puff(spot(a * 1.9, rng:NextNumber(0.9, 2.3), 0.95), turn.RightVector * a * 6 + V(0, rng:NextNumber(9, 16), 0), rng:NextNumber(0.8, 1.6), rng:NextNumber(0.4, 0.6), nil, a > 0.6 and SHADE or nil)
			end
			crouch(1, 0.35 + 0.9 * math.exp(-since * 6))
			wear(t)
			local k = smooth((t - HOLD) / (GLINT - HOLD))
			look(lerp(-1.8, -0.9, k), lerp(11.2, 8.4, k), lerp(2.2, 1.1, k), lerp(1.15, 1.05, k), lerp(48, 45, k), lerp(-3, 4, k))
		end)
		-- 3. nothing moves; the eyes; and he is not there any more
		run(c, D, function(_: number, _: number, now: number)
			local t = now / pace1
			crouch(1, 0.35)
			p.eyes = t > GLINT + 0.03 and "EyesOpen" or "EyesShut"
			wear(t)
			if t > GLINT + 0.03 and c.once("glint") then
				if rig.formId == HERO then
					local head: CFrame = (rig.drawn or p).cf
					for s = -1, 1, 2 do
						star(head:PointToWorldSpace(V(s * 0.36 + 0.1, 0.27, -1.16) * S), 0.3, STEAM, 0.18)
					end
				end
				FX.Sound("swing", 2.1, 0.8)
			end
			if t > GONE and c.once("gone") then
				pace = 1
				silhouette(c.data.HeroId, pos, 0, S, false, rig.drawn or p)
				rig.steamGone = true
				if rig.highlight then
					rig.highlight.FillTransparency = 1
				end
				if hat then
					hat.Transparency = 1
				end
				if shade then
					shade.Transparency = 1
				end
				gust(spot(0, 0.5, 0.3), 16, 17, 1.7, 0.5)
				ring(spot(0, 0.15, 0), 2, 11, STEAM, 0.35)
				star(spot(0, 1.7, 1.4), 6, STEAM, 0.24)
				FX.ImpactFrame(PINK)
				FX.SpeedLines(0.3, SHADE)
				FX.Sound("lunge", 1.4, 1.4)
				FX.Shake(1.4)
			end
			local still, out = smooth((t - GLINT) / 0.1), smooth((t - GONE) / (2 - GONE))
			look(-0.9, 8.4 - 0.8 * still + 4 * out, 1.1 + 1.2 * out, 1.05, 45 - 4 * still + 16 * out, 4 - 3 * out)
		end)
		FX.Mood()
	end
	return function(c: any)
		local rig = c.rig
		local at: { [string]: Vector3 } = { KneeR = c.pos, KneeL = c.pos, Elbow = c.pos }
		rig.steamScene = true
		local undo = joints(rig, at)
		local ok, err = pcall(perform, c, at)
		undo()
		pace = 1
		if rig.highlight then
			rig.highlight.FillTransparency = 1
		end
		rig.steamScene = nil
		rig.steamHold = ok and os.clock() + 0.5 or 0 -- until the ball's own Mode arrives
		if not ok then
			error(err, 0)
		end
	end
end

return SteamForm
