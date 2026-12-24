--!strict
-- The hero ball as a real character: body, swappable face, stretchy arms and legs, swords.
-- Everything is posed in "unit" space (body radius = 1, front = -Z) and drawn at Scale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local FX = require(script.Parent:WaitForChild("FX"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local OrbHero = {}
OrbHero.__index = OrbHero

local hex = Color3.fromHex
local FORMS: { [string]: any } = {
	Santoryu = { body = "Sword", hand = "Tan", foot = "Boot", arm = hex("D79A6B"), leg = hex("24382B"), extra = { "Hair" }, mouth = "Sword" },
	Infinity = { body = "Void", hand = "Pale", foot = "Shoe", arm = hex("1E2233"), leg = hex("1E2233"), extra = { "Hair", "Blindfold" }, mouth = "Void" },
	SunGod = { body = "Sun", hand = "Fair", foot = "Sandal", arm = hex("F0BE94"), leg = hex("F0BE94"), extra = { "Hair", "Hat" }, mouth = "Sun" },
	Gear5 = { body = "Sun5", hand = "Fair", foot = "Sandal", arm = hex("FFF4EA"), leg = hex("FFF4EA"), extra = { "Hair", "Cloud" }, mouth = "Sun" },
	-- the anime roster. wear = things tied to a joint: { kit part, joint, offset in body radii, scale, colour? }
	BlackLeg = { body = "BlackLeg", eyes = "Orbit", hand = "Fair", foot = "Shoe", arm = hex("1D1E28"), leg = hex("14151D"), extra = { "Hair" }, mouth = "Sun", fire = { hex("2F7BFF"), hex("5CC4FF"), hex("E6FAFF") } },
	FlameFist = { body = "FlameFist", eyes = "Sun", hand = "Tan", foot = "Boot", arm = hex("F2BE92"), leg = hex("23232B"), extra = { "Hair", "Hat" }, mouth = "Sun", fire = { hex("FF4E12"), hex("FF9A2A"), hex("FFE27A") } },
	NineTails = { body = "NineTails", eyes = "Puff", hand = "Fair", foot = "Sandal", arm = hex("FF8A1F"), leg = hex("FF8A1F"), extra = { "Hair" }, mouth = "Sun", fire = { hex("FF8A1F"), hex("FFC93A"), hex("FFF3B0") } },
	Sharingan = { body = "Sharingan", eyes = "Crane", hand = "Pale", foot = "Sandal", arm = hex("D9DCE6"), leg = hex("2B3357"), extra = { "Hair" }, mouth = "Sun", fire = { hex("3B6BFF"), hex("7FC4FF"), hex("F0FAFF") },
		wear = { { "Katana_White", "body", CFrame.new(0.95, 0.75, 1.15) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.rad(-38), 0), 0.8 } } },
	CopyNinja = { body = "CopyNinja", eyes = "Sun", hand = "Fair", foot = "Sandal", arm = hex("26304E"), leg = hex("26304E"), extra = { "Hair" }, mouth = "Sun", masked = true, fire = { hex("3FA8FF"), hex("9ADFFF"), hex("FFFFFF") } },
	UchihaLegend = { body = "UchihaLegend", eyes = "Lantern", hand = "Pale", foot = "Sandal", arm = hex("262B45"), leg = hex("262B45"), extra = { "Hair" }, mouth = "Sun", fire = { hex("FF3B1E"), hex("FF8A2A"), hex("FFE27A") },
		wear = { { "UchihaLegend_Gunbai", "body", CFrame.new(0.95, 0.15, 1.3) * CFrame.Angles(0, 0, math.rad(-28)) * CFrame.Angles(math.rad(-90), 0, 0), 2.6 } } },
	KingOfCurses = { body = "KingOfCurses", eyes = "Crane", hand = "Fair", foot = "Tabi", arm = hex("F4EFE6"), leg = hex("E4DDD0"), extra = { "Hair" }, mouth = "Sun", fire = { hex("FF3B1E"), hex("FF7A2A"), hex("FFE27A") } },
	BlackFlash = { body = "BlackFlash", eyes = "Sun", hand = "Fair", foot = "Shoe", arm = hex("23273F"), leg = hex("191C2E"), extra = { "Hair" }, mouth = "Sun", fire = { hex("2A7CFF"), hex("6FB8FF"), hex("E8F6FF") } },
	TenShadows = { body = "TenShadows", eyes = "Kite", hand = "Pale", foot = "Shoe", arm = hex("20253C"), leg = hex("171A2B"), extra = { "Hair" }, mouth = "Sun", fire = { hex("10131F"), hex("2B3357"), hex("6E86C8") } },
	OneForAll = { body = "OneForAll", eyes = "Bronze", hand = "White", handColor = hex("E9ECEF"), foot = "Boot", footColor = hex("D8342C"), arm = hex("1F8F6A"), leg = hex("177356"), extra = { "Hair" }, mouth = "Sun", fire = { hex("16C98A"), hex("6FFFC4"), hex("F0FFF8") } },
	SymbolOfPeace = { body = "SymbolOfPeace", eyes = "Hermit", hand = "Tan", foot = "Boot", footColor = hex("FFD23B"), arm = hex("2452B8"), leg = hex("2452B8"), extra = { "Hair" }, mouth = "Sun", fire = { hex("FFB52E"), hex("FFE27A"), hex("FFFFFF") } },
	ExplosionKing = { body = "ExplosionKing", eyes = "Lantern", hand = "Fair", foot = "Boot", arm = hex("FFD9B8"), leg = hex("1B1C22"), extra = { "Hair" }, mouth = "Sun", fire = { hex("FF5A1E"), hex("FFA52E"), hex("FFF0A0") },
		wear = { { "ExplosionKing_Gauntlet", "R", CFrame.new(0.02, 0.05, 0.5) * CFrame.Angles(math.rad(90), 0, 0), 0.95 }, { "ExplosionKing_Gauntlet", "L", CFrame.new(-0.02, 0.05, 0.5) * CFrame.Angles(math.rad(90), 0, 0), 0.95 } } },
	HalfColdHalfHot = { body = "HalfColdHalfHot", eyes = "Taiko", hand = "Fair", foot = "Boot", arm = hex("27407E"), leg = hex("27407E"), extra = { "Hair", "HairL" }, mouth = "Sun", fire = { hex("FF5A1E"), hex("FF9A2A"), hex("FFE27A") } },
}
-- roster skills borrow the closest existing body language
local MODE_ALIAS: { [string]: string } = { Raikiri = "BandanaDashSlash" }
OrbHero.STAND = 1.645 -- body centre height above the ground, in body radii

local REST = {
	rh = CFrame.new(1.28, -0.30, -0.25),
	lh = CFrame.new(-1.28, -0.30, -0.25),
	rf = CFrame.new(0.42, -1.45, 0),
	lf = CFrame.new(-0.42, -1.45, 0),
}

export type Pose = {
	cf: CFrame, scale: number, squash: Vector3,
	rh: CFrame, lh: CFrame, rf: CFrame, lf: CFrame,
	eyes: string, mouth: string,
	swords: number, -- 0 none, 1 right, 2 +left, 3 +mouth
	bladeR: CFrame, bladeL: CFrame,
	point: boolean, fold: number, armWidth: number,
	limb: number, -- size of hands and feet relative to the body
	fist: number?, boot: number?, -- size of the right hand and right foot on their own
	kick: boolean?, -- the flames sit on the right foot instead
	fire: number?, flow: Vector3?, -- flames on the right fist; flow = the way they stream (default: behind the fist)
}

function OrbHero.new(heroId: string, ghost: Color3?)
	local self = setmetatable({}, OrbHero)
	self.heroId = heroId
	self.ghost = ghost
	self.model = Instance.new("Model")
	self.model.Name = "OrbHero"
	self.model.Parent = FX.Folder
	self.parts = {} :: { [string]: { part: BasePart, size: Vector3, c: Vector3 } }
	self.visible = {} :: { [string]: boolean }
	self.phase = 0
	self.yaw = 0
	self.slashT = 9
	self.hopT = 9
	self.stretchT = 9
	self.stretchTo = nil :: Vector3?
	self.puppet = false
	self.last = nil :: Vector3?
	self.speed = 0
	self.pose = OrbHero.Rest()
	self:SetForm(heroId)

	if not ghost then
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency = 1, Color3.fromRGB(14, 10, 22), 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = self.model
		self.highlight = hl
	end
	return self
end

function OrbHero.Rest(): Pose
	return {
		cf = CFrame.new(), scale = 2, squash = Vector3.one,
		rh = REST.rh, lh = REST.lh, rf = REST.rf, lf = REST.lf,
		eyes = "EyesOpen", mouth = "MouthSmirk", swords = 0,
		bladeR = CFrame.new(), bladeL = CFrame.new(), point = false, fold = 0, armWidth = 0.13, limb = 1,
	}
end

function OrbHero:_add(key: string, kitName: string)
	local src = Kit:FindFirstChild(kitName) :: BasePart?
	if not src then
		return
	end
	local p = (src :: BasePart):Clone()
	p.Name = key
	p.CastShadow = not self.ghost
	if self.ghost and p:IsA("MeshPart") then
		p.TextureID = ""
		p.Material = Enum.Material.Neon
		p.Color = (key:match("^Eyes") or key:match("^Mouth")) and Color3.new(1, 1, 1) or self.ghost
	end
	p.Parent = self.model
	self.parts[key] = { part = p, size = (src :: BasePart).Size, c = src:GetAttribute("C") :: Vector3 }
	self.visible[key] = true
end

function OrbHero:_limb(key: string, color: Color3)
	local p = Instance.new("Part")
	p.Name, p.Shape = key, Enum.PartType.Cylinder
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Material = self.ghost and Enum.Material.Neon or Enum.Material.SmoothPlastic
	p.Color = self.ghost or color
	p.CastShadow = false
	p.Parent = self.model
	self.parts[key] = { part = p, size = Vector3.one, c = Vector3.zero }
	self.visible[key] = true
end

function OrbHero:_dye(key: string, color: Color3?)
	local e = self.parts[key]
	if e and color and not self.ghost then
		if e.part:IsA("MeshPart") then
			e.part.TextureID = ""
		end
		e.part.Color = color
	end
end

function OrbHero:SetForm(formId: string)
	if self.formId == formId then
		return
	end
	self.formId = formId
	local form = FORMS[formId] or FORMS.Santoryu
	for _, e in self.parts do
		e.part:Destroy()
	end
	table.clear(self.parts)
	table.clear(self.visible)
	self.bandana = false
	self.cel = form.cel == true -- shading painted into the texture, wants less light
	self:_add("Body", form.body .. "_Body")
	for _, x in form.extra do
		self:_add(x, form.body .. "_" .. x)
	end
	if form.body == "Sword" then
		self:_add("Bandana", "Sword_Bandana")
	end
	self:_add("EyesOpen", (form.eyes or form.body) .. "_EyesOpen")
	for _, f in { "EyesShut", "EyesHappy", "MouthSmirk", "MouthGrin", "MouthOpen", "MouthBlow" } do
		if form.masked and f:match("^Mouth") then
			continue
		end
		self:_add(f, form.mouth .. "_" .. f)
	end
	for _, s in { "R", "L" } do
		self:_add("Hand" .. s, "Hand_" .. form.hand)
		self:_add("Point" .. s, "Point_" .. form.hand)
		self:_add("Foot" .. s, "Foot_" .. form.foot)
		self:_limb("Arm" .. s, form.arm)
		self:_limb("Leg" .. s, form.leg)
		self:_dye("Hand" .. s, form.handColor)
		self:_dye("Point" .. s, form.handColor)
		self:_dye("Foot" .. s, form.footColor)
	end
	if form.fire then
		for i, k in { "FlameA", "FlameB", "FlameC" } do
			self:_add(k, "Marlow_" .. k)
			self:_dye(k, form.fire[i])
		end
	end
	self.worn = {}
	for i, w in form.wear or {} do
		self:_add("Wear" .. i, w[1])
		self.worn[i] = w
	end
	if form.body == "Sword" then
		self:_add("BladeR", "Katana_Red")
		self:_add("BladeL", "Katana_Green")
		self:_add("BladeM", "Katana_White")
	end
	self.bandana = false
end

function OrbHero:_show(key: string, on: boolean)
	local e = self.parts[key]
	if e and self.visible[key] ~= on then
		self.visible[key] = on
		e.part.Transparency = on and (self.ghost and 0.35 or 0) or 1
	end
end

function OrbHero:HandWorld(left: boolean?): CFrame
	local p: Pose = self.pose
	local h = left and p.lh or p.rh
	return p.cf * CFrame.new(h.Position * p.scale) * h.Rotation
end

function OrbHero:Render()
	local p: Pose = self.pose
	local S, sq, cf = p.scale, p.squash, p.cf
	local FLIP = FX.FLIP
	local list, cfs = {}, {}
	local function put(key: string, partCf: CFrame, size: Vector3)
		local e = self.parts[key]
		if e then
			if (e.part.Size - size).Magnitude > 0.004 then
				e.part.Size = size
			end
			table.insert(list, e.part)
			table.insert(cfs, partCf)
		end
	end
	local function onBody(key: string, lift: number?)
		local e = self.parts[key]
		if e then
			put(key, cf * CFrame.new((e.c + Vector3.new(0, lift or 0, 0)) * sq * S) * FLIP, e.size * sq * S)
		end
	end
	for _, k in { "Body", "Hair", "HairL", "Hat", "Cloud", "Bandana" } do
		onBody(k)
	end
	onBody("Blindfold", p.fold * 0.52)
	self:_show("Bandana", self.bandana)
	for _, k in { "EyesOpen", "EyesShut", "EyesHappy" } do
		self:_show(k, k == p.eyes)
		onBody(k)
	end
	for _, k in { "MouthSmirk", "MouthGrin", "MouthOpen", "MouthBlow" } do
		self:_show(k, k == p.mouth)
		onBody(k)
	end

	local function limb(key: string, a: Vector3, b: Vector3, w: number)
		local len = (b - a).Magnitude
		if len > 0.02 then
			put(key, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(len, w, w))
		end
	end
	local LS = S * p.limb
	for _, s in { "R", "L" } do
		local sx = s == "R" and 1 or -1
		local h = s == "R" and p.rh or p.lh
		local f = s == "R" and p.rf or p.lf
		local hcf = cf * CFrame.new(h.Position * S) * h.Rotation
		local usePoint = p.point and s == "R" and self.parts["Point" .. s] ~= nil
		local HS = s == "R" and LS * (p.fist or 1) or LS
		self:_show("Hand" .. s, not usePoint)
		self:_show("Point" .. s, usePoint)
		for _, k in { "Hand" .. s, "Point" .. s } do
			local e = self.parts[k]
			if e then
				put(k, hcf * CFrame.new(e.c * HS) * FLIP, e.size * HS)
			end
		end
		local shoulder = cf:PointToWorldSpace(Vector3.new(sx * 0.90, -0.12, -0.05) * sq * S)
		limb("Arm" .. s, shoulder, hcf.Position, p.armWidth * 2 * S)

		local fcf = cf * CFrame.new(f.Position * S - Vector3.new(0, 0.195 * (S - LS), 0)) * f.Rotation
		local fe = self.parts["Foot" .. s]
		local BS = s == "R" and LS * (p.boot or 1) or LS
		put("Foot" .. s, fcf * CFrame.new(fe.c * BS) * FLIP, fe.size * BS)
		limb("Leg" .. s, cf:PointToWorldSpace(Vector3.new(sx * 0.42, -0.80, 0) * sq * S), fcf.Position + fcf.UpVector * 0.12 * LS, 0.34 * LS)

		local blade = self.parts["Blade" .. s]
		if blade then
			self:_show("Blade" .. s, p.swords >= (s == "R" and 1 or 2))
			put("Blade" .. s, hcf * (s == "R" and p.bladeR or p.bladeL) * CFrame.new(blade.c * S) * FLIP, blade.size * S)
		end
	end
	for i, w in self.worn do
		local e = self.parts["Wear" .. i]
		local joint, z = cf, S * w[4]
		if w[2] ~= "body" then
			local h = w[2] == "R" and p.rh or p.lh
			joint, z = cf * CFrame.new(h.Position * S) * h.Rotation, LS * w[4] * (w[2] == "R" and p.fist or 1)
		end
		put("Wear" .. i, joint * CFrame.new(w[3].Position * S) * w[3].Rotation * CFrame.new(e.c * z) * FLIP, e.size * z)
	end
	if self.parts.FlameA then
		local fire = p.fire or 0
		local h = p.kick and p.rf or p.rh -- kickers burn from the boot
		local at = cf * CFrame.new(h.Position * S) * h.Rotation
		if p.flow then
			at = CFrame.lookAt(at.Position, at.Position - p.flow, Vector3.xAxis)
		end
		local t = os.clock()
		for i, k in { "FlameA", "FlameB", "FlameC" } do
			self:_show(k, fire > 0.03)
			if fire > 0.03 then
				local e = self.parts[k]
				local z = S * fire * (1 + 0.09 * math.sin(t * (17 + i * 6) + i))
				put(k, at * CFrame.Angles(0, 0, t * (i % 2 == 0 and -7 or 5) + i) * CFrame.new(e.c * z) * FLIP, e.size * z)
			end
		end
	end
	local m = self.parts.BladeM
	if m then
		self:_show("BladeM", p.swords >= 3)
		put("BladeM", cf * CFrame.new(Vector3.new(-0.1, -0.44, -1.04) * sq * S) * CFrame.Angles(0, math.rad(-84), math.rad(4)) * CFrame.new(m.c * S) * FLIP, m.size * S)
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

local function mix(a: CFrame, b: CFrame, k: number): CFrame
	return a:Lerp(b, k)
end

-- Gameplay animation. `ground` is the point under the ball, `radius` the ball's physics radius.
function OrbHero:Animate(dt: number, ground: Vector3, radius: number, mode: string)
	mode = MODE_ALIAS[mode] or mode
	if self.puppet then
		self.last = nil
		return
	end
	local p: Pose = self.pose
	local last = self.last or ground
	local vel = dt > 0 and (ground - last) / dt or Vector3.zero
	self.last = ground
	local speed = vel.Magnitude
	if speed < 200 then
		self.speed += (speed - self.speed) * math.min(1, dt * 10)
		if speed > 3 then
			local want = math.atan2(-vel.X, -vel.Z)
			local diff = (want - self.yaw + math.pi) % (2 * math.pi) - math.pi
			self.yaw += diff * math.min(1, dt * 14)
		end
	end
	self.slashT += dt
	self.hopT += dt
	self.stretchT += dt
	local run = math.clamp(self.speed / 24, 0, 1.6)
	self.phase += dt * (3 + self.speed * 0.42)
	p.fire, p.fist, p.boot = 0, 1, 1
	local ph = self.phase
	local s, c = math.sin(ph), math.cos(ph)

	local slashing = mode == "BandanaDashSlash" or mode == "AsuraBlades"
	local target = radius * 0.77
	p.scale += (target - p.scale) * math.min(1, dt * 10)
	local S = p.scale

	-- feet: run cycle
	local stride = 0.62 * math.min(run, 1.1)
	p.rf = CFrame.new(0.42, -1.45 + math.max(0, c) * 0.42 * run, -s * stride) * CFrame.Angles(math.max(0, c) * -0.7 * run, 0, 0)
	p.lf = CFrame.new(-0.42, -1.45 + math.max(0, -c) * 0.42 * run, s * stride) * CFrame.Angles(math.max(0, -c) * -0.7 * run, 0, 0)
	local bob = math.abs(s) * 0.14 * run
	local lean = math.rad(-11) * math.min(run, 1.2)
	local spin, tilt = 0, 0
	local sq = Vector3.new(1 - bob * 0.18, 1 + bob * 0.18, 1 - bob * 0.18)

	-- arms
	local rh = CFrame.new(1.24, -0.28 + math.abs(s) * 0.12, s * 0.62 - 0.1) * CFrame.Angles(0.3, 0, 0)
	local lh = CFrame.new(-1.24, -0.28 + math.abs(s) * 0.12, -s * 0.62 - 0.1) * CFrame.Angles(0.3, 0, 0)
	p.eyes, p.mouth, p.swords, p.point, p.fold, p.armWidth, p.limb = "EyesOpen", "MouthSmirk", 0, false, 0, 0.13, 1
	self.bandana = slashing or mode == "SwordTornado"
	p.bladeR, p.bladeL = CFrame.Angles(0.2, 0, 0), CFrame.Angles(0.2, 0, 0)

	if slashing then
		-- swords swept back while sprinting
		p.swords = 3
		lean = math.rad(-24)
		rh = CFrame.new(1.35, -0.15, 0.35 + s * 0.1) * CFrame.Angles(0, math.rad(-150), 0)
		lh = CFrame.new(-1.35, -0.15, 0.35 - s * 0.1) * CFrame.Angles(0, math.rad(150), 0)
		if self.slashT < 0.26 then
			local k = self.slashT / 0.26
			local e = 1 - (1 - k) ^ 3
			spin = e * math.pi * 2
			rh = mix(CFrame.new(1.5, 0.35, 0.1), CFrame.new(-0.5, -0.2, -1.45), e) * CFrame.Angles(0, math.rad(-90 + 150 * e), 0)
			lh = mix(CFrame.new(-1.5, 0.35, 0.1), CFrame.new(0.5, -0.2, -1.45), e) * CFrame.Angles(0, math.rad(90 - 150 * e), 0)
		end
	elseif mode == "SwordTornado" then
		p.swords = 3
		self.spin = (self.spin or 0) + dt * 22
		spin = self.spin
		tilt = math.rad(8)
		rh = CFrame.new(1.55, 0.05, -0.1) * CFrame.Angles(0, math.rad(-90), 0)
		lh = CFrame.new(-1.55, 0.05, -0.1) * CFrame.Angles(0, math.rad(90), 0)
	elseif mode == "GiantBalloon" then
		-- round, light and very pleased about it
		p.mouth, p.eyes, p.limb = "MouthGrin", "EyesHappy", 0.62
		local w = math.sin(os.clock() * 7) * 0.05
		sq = Vector3.new(1.2 + w, 1 - w * 1.4, 1.2 + w)
		rh = CFrame.new(1.6, 0.35 + s * 0.15, -0.1)
		lh = CFrame.new(-1.6, 0.35 - s * 0.15, -0.1)
		lean = 0
	elseif mode == "RubberRicochet" then
		p.mouth = "MouthGrin"
		if self.stretchT < 0.3 and self.stretchTo then
			local k = math.sin(self.stretchT / 0.3 * math.pi)
			local tip = p.cf:PointToObjectSpace(self.stretchTo) / S
			rh = mix(rh, CFrame.lookAt(tip, tip + Vector3.new(tip.X, 0, tip.Z - 0.01)), k)
		end
	elseif self.hopT < 0.45 then
		p.mouth = "MouthGrin"
	end

	-- squash and hop after a bounce
	local hop = 0
	if self.strike then
		-- fist first, body stretched out behind it like a comet
		local w = math.sin(os.clock() * 34) * 0.05
		p.eyes, p.mouth, p.point = "EyesOpen", "MouthOpen", false
		sq = Vector3.new(0.9 + w, 0.9 - w, 1.2)
		lean, tilt, hop = math.rad(-52), 0, 0.55
		spin = 0
		p.rf = CFrame.new(0.38, -1.35 + w, 0.55) * CFrame.Angles(-0.9, 0, 0)
		p.lf = CFrame.new(-0.38, -1.25 - w, 0.85) * CFrame.Angles(-1.1, 0, 0)
		if self.formId == "Santoryu" then -- both blades crossed in front
			p.swords, self.bandana = 3, true
			rh = CFrame.new(-0.35, 0.75, -1.35) * CFrame.Angles(0, math.rad(55), 0)
			lh = CFrame.new(0.35, 0.75, -1.35) * CFrame.Angles(0, math.rad(-55), 0)
		else
			p.fist = 1.35
			rh = CFrame.new(0.55, 1.05, -1.5) * CFrame.Angles(0.8, 0, 0)
			lh = CFrame.new(-1.25, -0.45, 0.75) * CFrame.Angles(-0.4, 0, 0)
		end
	elseif self.hopT < 0.42 then
		local k = self.hopT / 0.42
		hop = math.sin(k * math.pi) * 0.7
		local q = math.cos(k * math.pi * 2) * (1 - k) * 0.22
		sq *= Vector3.new(1 + q, 1 - q, 1 + q)
	end
	p.squash = sq
	p.rh, p.lh = rh, lh
	p.cf = CFrame.new(ground + Vector3.new(0, (OrbHero.STAND + bob + hop) * S, 0)) * CFrame.Angles(0, self.yaw + spin, 0) * CFrame.Angles(lean, 0, tilt)
	self:Render()
end

function OrbHero:Destroy()
	self.model:Destroy()
end

return OrbHero
