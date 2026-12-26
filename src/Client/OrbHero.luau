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
	TriplePirate = { body = "Sword", hand = "Tan", foot = "Boot", arm = hex("D79A6B"), leg = hex("26304E"), extra = { "Hair" }, mouth = "Sword", cap = hex("B8BDC7"), hairLift = 0.10, hairScale = Vector3.new(1.04, 1.12, 1.04) },
	BlindfoldMage = { body = "Void", hand = "Pale", foot = "Shoe", arm = hex("ECEAE4"), leg = hex("ECEAE4"), extra = { "Hair", "Blindfold" }, mouth = "Void", cap = hex("C7D6E8"), hairLift = 0.08, hairScale = Vector3.new(1.03, 1.10, 1.04) },
	RubberCaptain = { body = "Sun", hand = "Fair", foot = "Boot", arm = hex("F0BE94"), leg = hex("F0BE94"), extra = { "Hair", "Hat" }, mouth = "Sun", cap = hex("1E1E24"), hairScale = Vector3.new(1.03, 0.90, 1.04) },
	RubberAwakened = { body = "Sun5", hand = "Fair", foot = "Sandal", arm = hex("FFF4EA"), leg = hex("FFF4EA"), extra = { "Hair", "Cloud" }, mouth = "Sun", cap = hex("D6E4F0"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.10, 1.04) },
	-- the anime roster. wear = things tied to a joint: { kit part, joint, offset in body radii, scale, colour? }
	FlameChef = { body = "FlameChef", eyes = "FlameChef", hand = "Fair", foot = "Shoe", arm = hex("F2EFE8"), leg = hex("2E3138"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("8A4B2A"), fire = { hex("2ED1A0"), hex("9AF5D6"), hex("F0FFF9") } },
	BlazingBrother = { body = "BlazingBrother", eyes = "Sun", hand = "Tan", foot = "Boot", arm = hex("F2BE92"), leg = hex("23232B"), extra = { "Hair", "Hat", "Gear", "Trim" }, mouth = "Sun", cap = hex("1F1A1D"), hairLift = 0.05, hairScale = Vector3.new(1.03, 1.06, 1.04), fire = { hex("FF4E12"), hex("FF9A2A"), hex("FFE27A") } },
	FoxRascal = { body = "FoxRascal", eyes = "Puff", hand = "Fair", foot = "Sandal", arm = hex("2D5BBE"), leg = hex("2D5BBE"), extra = { "Hair" }, mouth = "Sun", cap = hex("FFC93A"), hairLift = 0.10, hairScale = Vector3.new(1.04, 1.12, 1.05), fire = { hex("FF8A1F"), hex("FFC93A"), hex("FFF3B0") } },
	CrimsonAvenger = { body = "CrimsonAvenger", eyes = "Crane", hand = "Pale", foot = "Sandal", arm = hex("E8E6EF"), leg = hex("3A2F63"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("1C2B5A"), hairLift = 0.10, hairScale = Vector3.new(1.05, 1.10, 1.08), fire = { hex("3B6BFF"), hex("7FC4FF"), hex("F0FAFF") },
		wear = { { "Katana_White", "body", CFrame.new(0.95, 0.75, 1.15) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.rad(-38), 0), 0.8 } } },
	MaskedNinja = { body = "MaskedNinja", eyes = "Sun", hand = "Fair", foot = "Sandal", arm = hex("3A3D45"), leg = hex("3A3D45"), extra = { "Hair", "Trim" }, mouth = "Sun", masked = true, cap = hex("9C95B5"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.08, 1.06), fire = { hex("3FA8FF"), hex("9ADFFF"), hex("FFFFFF") } },
	CrimsonMoon = { body = "CrimsonMoon", eyes = "Lantern", hand = "Pale", foot = "Sandal", arm = hex("23232A"), leg = hex("23232A"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("D9DCE3"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.08, 1.06), fire = { hex("FF3B1E"), hex("FF8A2A"), hex("FFE27A") },
		wear = { { "CrimsonMoon_Gunbai", "body", CFrame.new(0.95, 0.15, 1.3) * CFrame.Angles(0, 0, math.rad(-28)) * CFrame.Angles(math.rad(-90), 0, 0), 2.6 },
			{ "CrimsonMoon_GunbaiMoon", "body", CFrame.new(0.95, 0.15, 1.3) * CFrame.Angles(0, 0, math.rad(-28)) * CFrame.Angles(math.rad(-90), 0, 0), 2.6 } } },
	CurseTyrant = { body = "CurseTyrant", eyes = "Crane", hand = "Fair", foot = "Tabi", arm = hex("232027"), leg = hex("232027"), extra = { "Hair", "HairL" }, mouth = "Sun", cap = hex("1C1C22"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.10, 1.06), fire = { hex("FF3B1E"), hex("FF7A2A"), hex("FFE27A") } },
	PinkBrawler = { body = "PinkBrawler", eyes = "Sun", hand = "Fair", foot = "Shoe", arm = hex("8E2B3A"), leg = hex("2E323C"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("F07F92"), hairLift = 0.10, hairScale = Vector3.new(1.05, 1.12, 1.08), fire = { hex("2A7CFF"), hex("6FB8FF"), hex("E8F6FF") } },
	ShadowSummoner = { body = "ShadowSummoner", eyes = "Kite", hand = "Pale", foot = "Shoe", footColor = hex("1E2A26"), arm = hex("243D34"), leg = hex("18211E"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("1B2030"), hairLift = 0.10, hairScale = Vector3.new(1.05, 1.10, 1.08), fire = { hex("10131F"), hex("2B3357"), hex("6E86C8") } },
	GreenHeir = { body = "GreenHeir", eyes = "Bronze", hand = "Glove", foot = "Boot", arm = hex("1F8F6A"), leg = hex("177356"), extra = { "Hair", "Trim" }, mouth = "Sun", mouthAt = Vector3.new(0, 0.15, -0.085), cap = hex("1F5A3C"), fire = { hex("16C98A"), hex("6FFFC4"), hex("F0FFF8") } },
	GoldenChampion = { body = "GoldenChampion", eyes = "Hermit", hand = "Tan", foot = "Boot", footColor = hex("FFD23B"), arm = hex("B8323A"), leg = hex("B8323A"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("F5CE3A"), fire = { hex("FFB52E"), hex("FFE27A"), hex("FFFFFF") } },
	BlastHothead = { body = "BlastHothead", eyes = "Lantern", hand = "Fair", foot = "Boot", arm = hex("FFD9B8"), leg = hex("26262D"), extra = { "Hair", "Trim" }, mouth = "Sun", cap = hex("D9602B"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.08, 1.06), fire = { hex("FF5A1E"), hex("FFA52E"), hex("FFF0A0") },
		wear = { { "BlastHothead_Gauntlet", "R", CFrame.new(0.02, 0.05, 0.5) * CFrame.Angles(math.rad(90), 0, 0), 0.95 }, { "BlastHothead_Gauntlet", "L", CFrame.new(-0.02, 0.05, 0.5) * CFrame.Angles(math.rad(90), 0, 0), 0.95 } } },
	FrostfireProdigy = { body = "FrostfireProdigy", eyes = "Taiko", hand = "Fair", foot = "Boot", arm = hex("344E6B"), leg = hex("344E6B"), armL = hex("6B3E26"), legL = hex("6B3E26"), extra = { "Hair", "HairL", "Trim" }, mouth = "Sun", cap = hex("BFE3F5"), capL = hex("E89A3A"), fire = { hex("E8782A"), hex("F0A63A"), hex("FFE7A8") } },
	-- armL, legL = a left side of another colour
	-- mouthAt = moves the mouth out of a body or collar that would swallow it
	-- straight = this hero's own meshes already look down -Z, so they are not turned around like the rest of the kit
	-- onearm = the left sleeve is modelled empty: no arm and no hand in it
	-- cuffs = the sleeves were modelled over the fingers: turn them round to the wrist
	-- ฮีโร่ชุดใหม่ 6 ตัวแรก (รองรับชิ้นส่วน Sleeve, Foot, Gear, Stow, Blade)
	SpinningCaptain = { body = "SpinningCaptain", eyes = "SpinningCaptain", hand = "Pale", foot = "Boot", arm = hex("4A4F57"), leg = hex("E8E6DF"), extra = { "Hair", "Gear", "Trim" }, mouth = "Sun", blade = "SpinningCaptain_Blade", dual = true, straight = true, cap = hex("20252F"), hairLift = 0.16, hairScale = Vector3.new(1.05, 1.22, 1.06), fire = { hex("9FB0BC"), hex("DDE3E8"), hex("FFFFFF") } },
	WallBreaker = { body = "WallBreaker", eyes = "WallBreaker", hand = "Fair", foot = "Boot", arm = hex("4F5A32"), leg = hex("2E2A26"), extra = { "Hair", "Trim" }, mouth = "Sun", straight = true, cuffs = true, cap = hex("1E1E22"), hairLift = 0.18, hairScale = Vector3.new(1.05, 1.20, 1.06), fire = { hex("E0B020"), hex("F5D64A"), hex("FFF8CC") } },
	SpikyAngler = { body = "SpikyAngler", eyes = "SpikyAngler", hand = "Fair", foot = "Boot", arm = hex("E07A2A"), leg = hex("33363F"), extra = { "Hair", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "SpikyAngler_Blade", straight = true, cap = hex("1D2226"), hairLift = 0.08, hairScale = Vector3.new(1.03, 1.08, 1.04), fire = { hex("FF8C1A"), hex("FFB02E"), hex("FFF0B8") } },
	SilverAssassin = { body = "SilverAssassin", eyes = "SilverAssassin", hand = "Pale", foot = "Shoe", arm = hex("9CC7E8"), leg = hex("33363F"), extra = { "Hair", "Trim" }, mouth = "Sun", blade = "SilverAssassin_Blade", dual = true, straight = true, cuffs = true, cel = true, cap = hex("E2E6F0"), hairLift = 0.14, hairScale = Vector3.new(1.05, 1.16, 1.06), fire = { hex("5B2FC9"), hex("A87CFF"), hex("FFFFFF") } },
	ShadowSovereign = { body = "ShadowSovereign", eyes = "ShadowSovereign", hand = "Pale", foot = "Boot", arm = hex("1C2440"), leg = hex("151A2E"), extra = { "Hair" }, mouth = "Sun", blade = "ShadowSovereign_Blade", dual = true, straight = true, cuffs = true, cap = hex("1E1824"), hairLift = 0.15, hairScale = Vector3.new(1.05, 1.18, 1.06), fire = { hex("3B2566"), hex("8E5CFF"), hex("DCC9FF") } },
	GoldenDancer = { body = "GoldenDancer", eyes = "GoldenDancer", hand = "Fair", foot = "Boot", arm = hex("D6E6F2"), leg = hex("B9CAD8"), extra = { "Hair", "Stow" }, mouth = "Sun", blade = "GoldenDancer_Blade", straight = true, cuffs = true, cel = true, cap = hex("B5653A"), hairLift = 0.12, hairScale = Vector3.new(1.05, 1.14, 1.05), fire = { hex("D9A23A"), hex("FFE9A8"), hex("FFFFFF") } },
	-- ฮีโร่ชุดที่ 2 (7 ตัว: OrangeFighter, Crimson Hair Captain, SpottedSurgeon, HauntedSwordsman, PolearmFighter, StarDelinquent, Golden Night Lord)
	OrangeFighter = { body = "OrangeFighter", eyes = "OrangeFighter", hand = "Fair", foot = "Boot", arm = hex("24345C"), leg = hex("24345C"), extra = { "Hair" }, mouth = "Sun", straight = true, cuffs = true, cel = true, cap = hex("D6DCE6"), hairLift = 0.08, hairScale = Vector3.new(1.03, 1.08, 1.04), fire = { hex("E0AC34"), hex("F5D66B"), hex("FFF8CC") } },
	CrimsonCaptain = { body = "CrimsonCaptain", eyes = "CrimsonCaptain", hand = "Fair", foot = "Boot", arm = hex("EBBB92"), leg = hex("2A2540"), extra = { "Hair", "Gear", "Stow", "Trim" }, mouth = "Sun", blade = "CrimsonCaptain_Blade", straight = true, cel = true, onearm = true, cap = hex("B52630"), hairLift = 0.18, hairScale = Vector3.new(1.05, 1.20, 1.06), fire = { hex("7A0F14"), hex("C4202A"), hex("F1EEE6") } },
	SpottedSurgeon = { body = "SpottedSurgeon", eyes = "SpottedSurgeon", hand = "Glove", foot = "Boot", arm = hex("7C8A3A"), leg = hex("26304A"), extra = { "Hair", "Gear", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "SpottedSurgeon_Blade", straight = true, cuffs = true, cel = true, cap = hex("1E2028"), hairLift = 0.05, hairScale = Vector3.new(1.03, 1.06, 1.04), fire = { hex("9F88E6"), hex("B9A6F0"), hex("FFFFFF") } },
	HauntedSwordsman = { body = "HauntedSwordsman", eyes = "HauntedSwordsman", hand = "Pale", foot = "Shoe", arm = hex("3A2A5C"), leg = hex("2B2D36"), extra = { "Hair", "Gear", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "HauntedSwordsman_Blade", straight = true, cuffs = true, cel = true, cap = hex("DDE0EA"), hairLift = 0.14, hairScale = Vector3.new(1.05, 1.18, 1.06), fire = { hex("7B52C4"), hex("A9A3E0"), hex("FFFFFF") },
		wear = { { "HauntedSwordsman_Ring", "L", CFrame.new(0.05, 0.05, -0.18), 1.05 } } },
	PolearmFighter = { body = "PolearmFighter", eyes = "PolearmFighter", hand = "Fair", foot = "Shoe", arm = hex("3B3F46"), leg = hex("2F3238"), extra = { "Hair", "Trim", "Stow" }, mouth = "Sun", blade = "PolearmFighter_Blade", straight = true, cuffs = true, cel = true, cap = hex("6B3A2A"), hairLift = 0.14, hairScale = Vector3.new(1.05, 1.15, 1.06), fire = { hex("A8746A"), hex("E6E6EA"), hex("FFFFFF") } },
	StarDelinquent = { body = "StarDelinquent", eyes = "StarDelinquent", hand = "Fair", foot = "Shoe", arm = hex("3A3D45"), leg = hex("2E3138"), extra = { "Hair", "Hat" }, mouth = "Sun", straight = true, cuffs = true, cap = hex("1F222A"), hairLift = 0.05, hairScale = Vector3.new(1.03, 1.06, 1.04), badge = true, fire = { hex("2F8F8A"), hex("55B3AC"), hex("E0F5F2") } },
	GoldenNightLord = { body = "GoldenNightLord", eyes = "GoldenNightLord", hand = "Pale", foot = "Shoe", arm = hex("232027"), leg = hex("6E2230"), extra = { "Hair", "Hat", "Trim" }, mouth = "Sun", blade = "GoldenNightLord_Blade", straight = true, cuffs = true, cel = true, cap = hex("E3E6EE"), hairLift = 0.12, hairScale = Vector3.new(1.04, 1.14, 1.05), fire = { hex("4B3A78"), hex("7A66B4"), hex("E4DCF7") } },
	-- ฮีโร่ชุดที่ 3 (7 ตัวสุดท้าย: Proud Royal Prince, CheckeredBlade, SleepyThunder, OrangeReaper, SnowMaiden, Shouting Anti-Magic Boy, WindProdigy)
	RoyalPrince = { body = "RoyalPrince", eyes = "RoyalPrince", hand = "White", handColor = hex("F2F2F2"), foot = "Boot", arm = hex("1C1C22"), leg = hex("1C1C22"), extra = { "Hair" }, mouth = "Sun", straight = true, cuffs = true, cel = true, cap = hex("C9CED8"), hairLift = 0.08, hairScale = Vector3.new(1.04, 1.08, 1.05), fire = { hex("9B4DFF"), hex("FFD23A"), hex("FFF8CC") } },
	CheckeredBlade = { body = "CheckeredBlade", eyes = "CheckeredBlade", hand = "Fair", foot = "Sandal", arm = hex("1F6F78"), leg = hex("1F2A2A"), extra = { "Hair", "Gear", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "CheckeredBlade_Blade", straight = true, cuffs = true, cel = true, cap = hex("3E201C"), hairLift = 0.14, hairScale = Vector3.new(1.05, 1.16, 1.06), fire = { hex("FF4E12"), hex("FF7A2A"), hex("FFC04A") } },
	SleepyThunder = { body = "SleepyThunder", eyes = "SleepyThunder", hand = "Fair", foot = "Sandal", arm = hex("E8872B"), leg = hex("1F2326"), extra = { "Hair", "Gear", "Stow", "Trim" }, mouth = "Sun", blade = "SleepyThunder_Blade", straight = true, cuffs = true, cel = true, cap = hex("F2C230"), hairLift = 0.15, hairScale = Vector3.new(1.05, 1.18, 1.06), fire = { hex("F29A1F"), hex("FFE45C"), hex("FFF8CC") } },
	OrangeReaper = { body = "OrangeReaper", eyes = "OrangeReaper", hand = "Fair", foot = "Sandal", arm = hex("1F2A4A"), leg = hex("1F2A4A"), extra = { "Hair", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "OrangeReaper_Blade", straight = true, cuffs = true, cel = true, cap = hex("D96F24"), hairLift = 0.12, hairScale = Vector3.new(1.05, 1.15, 1.06), fire = { hex("1B2A6B"), hex("56C8FF"), hex("DDF3FF") } },
	SnowMaiden = { body = "SnowMaiden", eyes = "SnowMaiden", hand = "Pale", foot = "Sandal", arm = hex("2A3442"), leg = hex("2A3442"), extra = { "Hair", "Trim", "Gear", "Stow" }, mouth = "Sun", blade = "SnowMaiden_Blade", straight = true, cuffs = true, cel = true, cap = hex("DCE2EE"), hairLift = 0.18, hairScale = Vector3.new(1.05, 1.22, 1.06), fire = { hex("8FBED6"), hex("DDF4FF"), hex("FFFFFF") } },
	AntiMagicBoy = { body = "AntiMagicBoy", eyes = "AntiMagicBoy", hand = "Fair", foot = "Boot", arm = hex("3A3D45"), leg = hex("2A2C33"), extra = { "Hair", "Gear", "Stow", "Hat", "Trim" }, mouth = "Sun", blade = "AntiMagicBoy_Blade", straight = true, cuffs = true, cel = true, cap = hex("1E1E22"), hairLift = 0.12, hairScale = Vector3.new(1.05, 1.14, 1.06), fire = { hex("1A0A0C"), hex("8E1B1B"), hex("FF3A3A") } },
	WindProdigy = { body = "WindProdigy", eyes = "WindProdigy", hand = "Pale", foot = "Boot", arm = hex("CFE3F0"), leg = hex("1E242E"), extra = { "Hair", "Gear" }, mouth = "Sun", straight = true, cuffs = true, cel = true, cap = hex("3B2A22"), hairLift = 0.18, hairScale = Vector3.new(1.05, 1.20, 1.06), fire = { hex("7FBF8A"), hex("A8E0B0"), hex("DFF5E1") } },
}
-- roster skills borrow the closest existing body language
local MODE_ALIAS: { [string]: string } = {
	LightningBladeDash = "BandanaDashSlash",
	SpinningSlash = "SwordTornado",
	SpinningSlashBarrage = "SwordTornado",
	LightningCrownRush = "BandanaDashSlash",
	CrimsonPowerSurge = "BandanaDashSlash",
	ThreeSectionStaff = "BandanaDashSlash",
	RicochetBladeDance = "SwordTornado",
	RipplingWaterSlash = "SwordTornado",
	FigureEightFlameWyrm = "BandanaDashSlash",
	ThunderWyrmZigzag = "BandanaDashSlash",
	ArmorBreakingBlackBlade = "BandanaDashSlash",
	GaleArrowDive = "BandanaDashSlash",
}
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
	self.parts = {} :: { [string]: { part: BasePart, size: Vector3, c: Vector3, turn: CFrame } }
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
	self.drawn = nil :: any -- what is on screen while Motion refines the pose
	self.sway, self.swayV = Vector3.zero, Vector3.zero -- how far hair and hats trail behind, in radians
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
	local own = self.straight and kitName:sub(1, #self.straight) == self.straight
	self.parts[key] = { part = p, size = (src :: BasePart).Size, c = src:GetAttribute("C") :: Vector3, turn = own and CFrame.identity or FX.FLIP }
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
	self.parts[key] = { part = p, size = Vector3.one, c = Vector3.zero, turn = CFrame.identity }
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
	local form = FORMS[formId] or FORMS.TriplePirate
	for _, e in self.parts do
		e.part:Destroy()
	end
	table.clear(self.parts)
	table.clear(self.visible)
	self.bandana = false
	self.straight = form.straight and form.body .. "_" or nil
	self.cel = form.cel == true -- shading painted into the texture, wants less light
	self:_add("Body", form.body .. "_Body")
	for _, x in form.extra do
		self:_add(x, form.body .. "_" .. x)
	end
	local hair, hat = self.parts.Hair, self.parts.Hat
	if form.badge and hair and hat then -- ตราติดบนหมวกซึ่งเป็นเมช Hair: ขยาย/ยกไปพร้อมหมวก ไม่งั้นลายบนหมวกโผล่พ้นตรา
		local grow: Vector3 = form.hairScale or Vector3.one
		hat.c = hair.c + (hat.c - hair.c) * grow + Vector3.new(0, form.hairLift or 0, 0)
		hat.size *= grow
	end
	if form.hairLift or form.hairScale then
		for _, hk in { "Hair", "HairL" } do
			local he = self.parts[hk]
			if he then
				if form.hairLift then
					he.c += Vector3.new(0, form.hairLift, 0)
				end
				if form.hairScale then
					he.size *= form.hairScale
				end
			end
		end
	end
	if form.cap then -- hair-coloured skullcap under the locks, covering the crown and upper-back hairline cleanly
		if form.capL then
			-- split dual-colour skullcap (e.g. FrostfireProdigy: right ice-blue, left amber-gold)
			self:_limb("Cap", form.cap)
			local eR = self.parts.Cap
			eR.part.Shape = Enum.PartType.Ball
			eR.size, eR.c = Vector3.one * 2.02, Vector3.new(0.09, 0.50, 0.06) -- ใหญ่พอจะเต็มโพรงใต้ผมที่เป็นเปลือกบาง
			self:_limb("CapL", form.capL)
			local eL = self.parts.CapL
			eL.part.Shape = Enum.PartType.Ball
			eL.size, eL.c = Vector3.one * 2.02, Vector3.new(-0.09, 0.50, 0.06)
		else
			self:_limb("Cap", form.cap)
			local e = self.parts.Cap
			e.part.Shape = Enum.PartType.Ball
			e.size, e.c = Vector3.one * 1.86, Vector3.new(0, 0.25, 0.06)
		end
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
		if form.mouthAt and self.parts[f] and f:match("^Mouth") then
			self.parts[f].c += form.mouthAt
		end
	end
	local customFoot = Kit:FindFirstChild(form.body .. "_Foot") ~= nil
	local customSleeve = Kit:FindFirstChild(form.body .. "_Sleeve") ~= nil
	for _, s in { "R", "L" } do
		self:_add("Hand" .. s, "Hand_" .. form.hand)
		self:_add("Point" .. s, "Point_" .. form.hand)
		self:_add("Foot" .. s, customFoot and (form.body .. "_Foot") or ("Foot_" .. form.foot))
		if customSleeve then
			self:_add("Sleeve" .. s, form.body .. "_Sleeve")
			local e = self.parts["Sleeve" .. s]
			if form.cuffs and e then
				e.c, e.turn = Vector3.new(e.c.X, e.c.Y, -e.c.Z), e.turn * FX.FLIP
			end
		end
		self:_limb("Arm" .. s, s == "L" and form.armL or form.arm)
		self:_limb("Leg" .. s, s == "L" and form.legL or form.leg)
		self:_dye("Hand" .. s, form.handColor)
		self:_dye("Point" .. s, form.handColor)
		self:_dye("Foot" .. s, form.footColor)
	end
	if form.onearm then
		for _, k in { "HandL", "PointL", "ArmL" } do
			local e = self.parts[k]
			if e then
				e.part:Destroy()
				self.parts[k], self.visible[k] = nil, nil
			end
		end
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
		self:_add("BladeR", "Sword_BladeR")
		self:_add("BladeL", "Sword_BladeL")
		self:_add("BladeM", "Sword_BladeM")
	elseif form.blade then
		self:_add("BladeR", form.blade)
		if form.dual then
			self:_add("BladeL", form.blade)
		end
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
	local p: Pose = self.drawn or self.pose
	local h = left and p.lh or p.rh
	return p.cf * CFrame.new(h.Position * p.scale) * h.Rotation
end

-- Hair, hats and whatever is carried on the back drag behind the body and swing past when it stops.
function OrbHero:Sway(dt: number, cf: CFrame, scale: number, cut: boolean?)
	local last: CFrame? = self.swayFrom
	self.swayFrom = cf
	if not last or cut or dt <= 0 then
		return
	end
	dt = math.min(dt, 1 / 20)
	local move = cf:VectorToObjectSpace(cf.Position - last.Position) / dt / math.max(scale, 0.1)
	if move.Magnitude > 140 then
		return
	end
	local axis, angle = last:ToObjectSpace(cf):ToAxisAngle()
	local turn = axis * angle / dt
	local want = Vector3.new(-move.Z, 0, move.X) * 0.013 - turn * 0.022
	want = Vector3.new(math.clamp(want.X, -0.15, 0.15), math.clamp(want.Y, -0.2, 0.2), math.clamp(want.Z, -0.15, 0.15))
	local n = math.max(1, math.ceil(dt * 120))
	for _ = 1, n do
		self.swayV += ((want - self.sway) * 520 - self.swayV * 13) * dt / n
		self.sway += self.swayV * dt / n
	end
end

function OrbHero:Render(shown: Pose?)
	self.drawn = shown
	local p: Pose = shown or self.pose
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
	local sway = CFrame.Angles(self.sway.X, self.sway.Y, self.sway.Z)
	local function onBody(key: string, lift: number?, loose: boolean?)
		local e = self.parts[key]
		if e then
			put(key, (loose and cf * sway or cf) * CFrame.new((e.c + Vector3.new(0, lift or 0, 0)) * sq * S) * e.turn, e.size * sq * S)
		end
	end
	onBody("Body")
	for _, k in { "Hair", "Cap", "CapL", "HairL", "Hat", "Cloud", "Gear", "Stow" } do
		onBody(k, 0, true)
	end
	onBody("Bandana")
	onBody("Trim") -- small details sewn to the body: they do not sway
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
		for _, k in { "Hand" .. s, "Point" .. s, "Sleeve" .. s } do
			local e = self.parts[k]
			if e then
				put(k, hcf * CFrame.new(e.c * HS) * e.turn, e.size * HS)
			end
		end
		local shoulder = cf:PointToWorldSpace(Vector3.new(sx * 0.90, -0.12, -0.05) * sq * S)
		limb("Arm" .. s, shoulder, hcf.Position, p.armWidth * 2 * S)

		local fcf = cf * CFrame.new(f.Position * S - Vector3.new(0, 0.195 * (S - LS), 0)) * f.Rotation
		local fe = self.parts["Foot" .. s]
		local BS = s == "R" and LS * (p.boot or 1) or LS
		put("Foot" .. s, fcf * CFrame.new(fe.c * BS) * fe.turn, fe.size * BS)
		limb("Leg" .. s, cf:PointToWorldSpace(Vector3.new(sx * 0.42, -0.80, 0) * sq * S), fcf.Position + fcf.UpVector * 0.12 * LS, 0.34 * LS)

		local blade = self.parts["Blade" .. s]
		if blade then
			self:_show("Blade" .. s, p.swords >= (s == "R" and 1 or 2))
			put("Blade" .. s, hcf * (s == "R" and p.bladeR or p.bladeL) * CFrame.new(blade.c * S) * blade.turn, blade.size * S)
		end
	end
	for i, w in self.worn do
		local e = self.parts["Wear" .. i]
		local joint, z = cf * sway, S * w[4]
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

	local slashing = mode == "BandanaDashSlash" or mode == "PhantomNineBlades"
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
	elseif mode == "InflatedGiantForm" then
		-- round, light and very pleased about it
		p.mouth, p.eyes, p.limb = "MouthGrin", "EyesHappy", 0.62
		local w = math.sin(os.clock() * 7) * 0.05
		sq = Vector3.new(1.2 + w, 1 - w * 1.4, 1.2 + w)
		rh = CFrame.new(1.6, 0.35 + s * 0.15, -0.1)
		lh = CFrame.new(-1.6, 0.35 - s * 0.15, -0.1)
		lean = 0
	elseif mode == "StretchPunchChain" then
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
		if self.formId == "TriplePirate" then -- both blades crossed in front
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
	self:Sway(dt, p.cf, S)
	self:Render()
end

function OrbHero:Destroy()
	self.gone = true
	self.model:Destroy()
end

return OrbHero
