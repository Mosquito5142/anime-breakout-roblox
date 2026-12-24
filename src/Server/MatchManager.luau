--!strict
-- Manages Lobby Queue Pad, QuickStartSolo, all 16 Hero 3D Weapon Props (Zero-Neon Cel-Shaded),
-- Energy Shield Paddles, BreakoutEngine + BossAI lifecycle, 10Hz GameStateUpdate, and Rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BreakoutEngine = require(script.Parent:WaitForChild("BreakoutEngine"))
local BossAI = require(script.Parent:WaitForChild("BossAI"))

local MatchManager = {}

local STATE_BROADCAST_INTERVAL = 0.1
local END_SCREEN_DURATION = 4.0

local playerDataManager: any = nil
local initialized = false

local matchState: "Lobby" | "Playing" | "Victory" | "Defeat" = "Lobby"
local queue: { Player } = {}
local queueCountdown: number = 0
local queueTimerActive = false

local activePlayers: { [Player]: any } = {}
local currentEngine: any = nil
local currentBossAI: any = nil
local lastOutcomeCoins: { [number]: number } = {}

local function getEffectsFolder(): Folder
	local world = Workspace:FindFirstChild("World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "World"
		world.Parent = Workspace
	end
	local arena = world:FindFirstChild("Arena")
	if not arena then
		arena = Instance.new("Folder")
		arena.Name = "Arena"
		arena.Parent = world
	end
	local effects = arena:FindFirstChild("Effects")
	if effects and effects:IsA("Folder") then
		return effects
	end
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = arena
	return folder
end

local function addInkHighlight(target: Instance, fillColor: Color3, fillTransparency: number?)
	local hl = Instance.new("Highlight")
	hl.Name = "CelOutline"
	hl.FillColor = fillColor
	hl.FillTransparency = fillTransparency or 0.82
	hl.OutlineColor = Color3.fromRGB(16, 18, 28)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = target
end

local function makePropPart(name: string, size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weldPartTo(part: BasePart, anchor: BasePart, offset: CFrame)
	part.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.Parent = part
end

local function buildKatanaOnto(model: Model, anchor: BasePart, rootOffset: CFrame, hiltColor: Color3, bladeColor: Color3, edgeColor: Color3, namePrefix: string)
	local hilt = makePropPart(namePrefix .. "_Hilt", Vector3.new(0.26, 0.26, 1.15), hiltColor, Enum.Material.Fabric, model)
	weldPartTo(hilt, anchor, rootOffset * CFrame.new(0, 0, 0.25))

	local tsuba = makePropPart(namePrefix .. "_Tsuba", Vector3.new(0.55, 0.55, 0.14), Color3.fromRGB(235, 190, 65), Enum.Material.Metal, model)
	weldPartTo(tsuba, anchor, rootOffset * CFrame.new(0, 0, -0.35))

	local blade = makePropPart(namePrefix .. "_Blade", Vector3.new(0.14, 0.28, 3.6), bladeColor, Enum.Material.Metal, model)
	weldPartTo(blade, anchor, rootOffset * CFrame.new(0, 0, -2.2))

	local edge = makePropPart(namePrefix .. "_Edge", Vector3.new(0.08, 0.12, 3.55), edgeColor, Enum.Material.SmoothPlastic, model)
	weldPartTo(edge, anchor, rootOffset * CFrame.new(0, -0.14, -2.2))
end

local function attachHeroWeapons(player: Player, hero: any): Model?
	local char = player.Character
	if not char then
		return nil
	end

	local existing = char:FindFirstChild("HeroWeaponProps")
	if existing then
		existing:Destroy()
	end

	local rightHand = (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	local leftHand = (char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")) :: BasePart?
	local rightLeg = (char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg")) :: BasePart?
	local leftLeg = (char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg")) :: BasePart?
	local head = char:FindFirstChild("Head") :: BasePart?
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")) :: BasePart?

	local model = Instance.new("Model")
	model.Name = "HeroWeaponProps"
	model.Parent = char

	local weaponType = hero and hero.WeaponType or "ThreeKatanas"
	local heroColor = (hero and hero.Color) or Color3.fromRGB(45, 225, 115)

	if weaponType == "ThreeKatanas" then
		-- 1. Zoro: 3 Katanas (Right hand, Left hand, Mouth)
		if rightHand and rightHand:IsA("BasePart") then
			buildKatanaOnto(model, rightHand, CFrame.new(0, -0.35, -0.2) * CFrame.Angles(math.rad(-10), math.rad(-12), 0), Color3.fromRGB(22, 95, 50), Color3.fromRGB(215, 225, 235), Color3.fromRGB(45, 235, 120), "RightKatana")
		end
		if leftHand and leftHand:IsA("BasePart") then
			buildKatanaOnto(model, leftHand, CFrame.new(0, -0.35, -0.2) * CFrame.Angles(math.rad(-10), math.rad(12), 0), Color3.fromRGB(95, 25, 45), Color3.fromRGB(210, 220, 230), Color3.fromRGB(60, 255, 165), "LeftKatana")
		end
		if head and head:IsA("BasePart") then
			buildKatanaOnto(model, head, CFrame.new(0.25, -0.32, -0.62) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(245, 245, 250), Color3.fromRGB(235, 242, 250), Color3.fromRGB(165, 255, 210), "MouthKatana")
		end
	elseif weaponType == "Gear5Clouds" then
		-- 2. Luffy Gear 5: White SmoothPlastic hagoromo cloud scarf ring
		if torso and torso:IsA("BasePart") then
			local cloudOffsets = {
				{ pos = Vector3.new(-2.0, 0.8, 0.2), size = 1.15 },
				{ pos = Vector3.new(-1.8, 1.7, 0.7), size = 1.35 },
				{ pos = Vector3.new(-0.9, 2.35, 1.05), size = 1.45 },
				{ pos = Vector3.new(0.0, 2.55, 1.15), size = 1.55 },
				{ pos = Vector3.new(0.9, 2.35, 1.05), size = 1.45 },
				{ pos = Vector3.new(1.8, 1.7, 0.7), size = 1.35 },
				{ pos = Vector3.new(2.0, 0.8, 0.2), size = 1.15 },
				{ pos = Vector3.new(-1.5, 0.2, -0.45), size = 0.95 },
				{ pos = Vector3.new(1.5, 0.2, -0.45), size = 0.95 },
			}
			for idx, c in ipairs(cloudOffsets) do
				local puff = makePropPart("Gear5Cloud_" .. tostring(idx), Vector3.new(c.size, c.size, c.size), Color3.fromRGB(245, 248, 255), Enum.Material.SmoothPlastic, model)
				puff.Shape = Enum.PartType.Ball
				weldPartTo(puff, torso, CFrame.new(c.pos))
			end
		end
	elseif weaponType == "IfritLegs" then
		-- 3. Sanji: Blue-orange flame cuffs wrapping both legs
		local legTargets = { { leg = rightLeg, tag = "R", col = Color3.fromRGB(55, 185, 255) }, { leg = leftLeg, tag = "L", col = Color3.fromRGB(255, 130, 40) } }
		for _, item in ipairs(legTargets) do
			if item.leg and item.leg:IsA("BasePart") then
				for i = 1, 4 do
					local ang = (i - 1) * math.rad(90)
					local flame = makePropPart("IfritFlame_" .. item.tag .. tostring(i), Vector3.new(0.45, 1.1, 0.45), item.col, Enum.Material.SmoothPlastic, model)
					weldPartTo(flame, item.leg, CFrame.new(math.cos(ang) * 0.55, -0.1, math.sin(ang) * 0.55) * CFrame.Angles(math.rad(15), ang, 0))
				end
			end
		end
	elseif weaponType == "FlameFistHat" then
		-- 4. Ace: Orange cowboy hat + flaming fist gauntlets
		if head and head:IsA("BasePart") then
			local brim = makePropPart("AceHatBrim", Vector3.new(0.18, 2.3, 2.3), Color3.fromRGB(235, 115, 35), Enum.Material.SmoothPlastic, model)
			brim.Shape = Enum.PartType.Cylinder
			weldPartTo(brim, head, CFrame.new(0, 0.65, 0) * CFrame.Angles(0, 0, math.rad(90)))
			local crown = makePropPart("AceHatCrown", Vector3.new(0.85, 1.35, 1.35), Color3.fromRGB(245, 130, 40), Enum.Material.SmoothPlastic, model)
			crown.Shape = Enum.PartType.Cylinder
			weldPartTo(crown, head, CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)))
			local band = makePropPart("AceHatBand", Vector3.new(0.24, 1.44, 1.44), Color3.fromRGB(215, 45, 40), Enum.Material.SmoothPlastic, model)
			band.Shape = Enum.PartType.Cylinder
			weldPartTo(band, head, CFrame.new(0, 0.78, 0) * CFrame.Angles(0, 0, math.rad(90)))
		end
		for idx, hand in ipairs({ rightHand, leftHand }) do
			if hand and hand:IsA("BasePart") then
				local fist = makePropPart("FlameFist_" .. tostring(idx), Vector3.new(1.15, 1.15, 1.15), Color3.fromRGB(255, 125, 35), Enum.Material.SmoothPlastic, model)
				fist.Shape = Enum.PartType.Ball
				weldPartTo(fist, hand, CFrame.new(0, -0.2, 0))
			end
		end
	elseif weaponType == "KuramaAura" then
		-- 5. Naruto: Golden Nine-Tails shoulder aura crests + glowing chakra orb at right hand
		if torso and torso:IsA("BasePart") then
			for _, side in ipairs({ -1, 1 }) do
				local crest = makePropPart("KuramaCrest_" .. tostring(side), Vector3.new(0.9, 1.8, 0.5), Color3.fromRGB(255, 185, 35), Enum.Material.SmoothPlastic, model)
				weldPartTo(crest, torso, CFrame.new(side * 1.45, 0.9, 0.55) * CFrame.Angles(0, 0, math.rad(-side * 22)))
			end
			local tailArc = makePropPart("KuramaTailHalo", Vector3.new(2.8, 0.7, 0.4), Color3.fromRGB(255, 145, 30), Enum.Material.SmoothPlastic, model)
			weldPartTo(tailArc, torso, CFrame.new(0, 1.5, 0.95))
		end
		if rightHand and rightHand:IsA("BasePart") then
			local orb = makePropPart("ChakraOrb", Vector3.new(1.25, 1.25, 1.25), Color3.fromRGB(115, 230, 255), Enum.Material.SmoothPlastic, model)
			orb.Shape = Enum.PartType.Ball
			weldPartTo(orb, rightHand, CFrame.new(0, -0.65, -0.35))
		end
	elseif weaponType == "SusanooBlade" then
		-- 6. Sasuke: Kusanagi sword + purple Susanoo ribcage arcs
		if rightHand and rightHand:IsA("BasePart") then
			buildKatanaOnto(model, rightHand, CFrame.new(0, -0.35, -0.2) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(30, 25, 40), Color3.fromRGB(215, 220, 235), Color3.fromRGB(145, 75, 255), "Kusanagi")
		end
		if torso and torso:IsA("BasePart") then
			for _, side in ipairs({ -1, 1 }) do
				for r = 1, 3 do
					local rib = makePropPart("SusanooRib_" .. tostring(side) .. "_" .. tostring(r), Vector3.new(0.28, 0.28, 2.2), Color3.fromRGB(135, 65, 245), Enum.Material.SmoothPlastic, model)
					rib.Transparency = 0.25
					weldPartTo(rib, torso, CFrame.new(side * 1.75, -0.6 + r * 0.65, 0.15) * CFrame.Angles(0, math.rad(side * 24), math.rad(side * 12)))
				end
			end
		end
	elseif weaponType == "RaikiriHand" then
		-- 7. Kakashi: Crackling cyan Raikiri lightning cluster on right hand
		if rightHand and rightHand:IsA("BasePart") then
			local core = makePropPart("RaikiriCore", Vector3.new(1.1, 1.1, 1.1), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, model)
			core.Shape = Enum.PartType.Ball
			weldPartTo(core, rightHand, CFrame.new(0, -0.35, 0))
			for i = 1, 5 do
				local ang = (i - 1) * math.rad(72)
				local spike = makePropPart("RaikiriBolt_" .. tostring(i), Vector3.new(0.2, 1.35, 0.2), Color3.fromRGB(190, 240, 255), Enum.Material.SmoothPlastic, model)
				weldPartTo(spike, rightHand, CFrame.new(math.cos(ang) * 0.55, -0.35, math.sin(ang) * 0.55) * CFrame.Angles(math.rad(35), ang, math.rad(25)))
			end
		end
	elseif weaponType == "GunbaiOrbs" then
		-- 8. Madara: Gunbai war fan on back + 5 black Truth-Seeking Orbs
		if torso and torso:IsA("BasePart") then
			local fanHandle = makePropPart("GunbaiHandle", Vector3.new(0.32, 3.8, 0.32), Color3.fromRGB(65, 40, 30), Enum.Material.Wood, model)
			weldPartTo(fanHandle, torso, CFrame.new(0.35, 0.2, 0.95) * CFrame.Angles(0, 0, math.rad(-25)))
			local fanBlade = makePropPart("GunbaiFan", Vector3.new(2.6, 2.8, 0.28), Color3.fromRGB(225, 210, 185), Enum.Material.SmoothPlastic, model)
			weldPartTo(fanBlade, torso, CFrame.new(0.85, 1.35, 1.0) * CFrame.Angles(0, 0, math.rad(-25)))
			local fanTrim = makePropPart("GunbaiTrim", Vector3.new(1.3, 1.3, 0.34), Color3.fromRGB(195, 35, 45), Enum.Material.SmoothPlastic, model)
			weldPartTo(fanTrim, torso, CFrame.new(0.85, 1.35, 1.02) * CFrame.Angles(0, 0, math.rad(-25)))

			for i = 1, 5 do
				local ang = math.rad(-70 + (i - 1) * 35)
				local orb = makePropPart("TruthOrb_" .. tostring(i), Vector3.new(0.85, 0.85, 0.85), Color3.fromRGB(20, 22, 30), Enum.Material.SmoothPlastic, model)
				orb.Shape = Enum.PartType.Ball
				weldPartTo(orb, torso, CFrame.new(math.sin(ang) * 2.7, 1.1 + math.cos(ang) * 1.4, 1.35))
			end
		end
	elseif weaponType == "CursedOrbs" then
		-- 9. Gojo: Floating Lapse Blue (left) & Reversal Red (right) SmoothPlastic orbs
		if torso and torso:IsA("BasePart") then
			local blueOrb = makePropPart("LapseBlueOrb", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(55, 165, 255), Enum.Material.SmoothPlastic, model)
			blueOrb.Shape = Enum.PartType.Ball
			weldPartTo(blueOrb, torso, CFrame.new(-2.4, 1.2, -0.5))

			local redOrb = makePropPart("ReversalRedOrb", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(255, 55, 65), Enum.Material.SmoothPlastic, model)
			redOrb.Shape = Enum.PartType.Ball
			weldPartTo(redOrb, torso, CFrame.new(2.4, 1.2, -0.5))
		end
	elseif weaponType == "CursedBlades" then
		-- 10. Sukuna: 4 floating crimson-black slash blades behind back
		if torso and torso:IsA("BasePart") then
			for i = 1, 4 do
				local spread = (i - 2.5) * 0.95
				local blade = makePropPart("SukunaBlade_" .. tostring(i), Vector3.new(0.24, 3.2, 0.55), Color3.fromRGB(215, 30, 45), Enum.Material.SmoothPlastic, model)
				weldPartTo(blade, torso, CFrame.new(spread * 1.15, 1.2 + math.abs(spread) * 0.2, 1.2) * CFrame.Angles(0, 0, math.rad(-spread * 18)))
			end
		end
	elseif weaponType == "CursedFists" then
		-- 11. Yuji: Black-crimson cursed knuckle gauntlets on both hands
		for idx, hand in ipairs({ rightHand, leftHand }) do
			if hand and hand:IsA("BasePart") then
				local gauntlet = makePropPart("BlackFlashFist_" .. tostring(idx), Vector3.new(1.1, 1.1, 1.1), Color3.fromRGB(30, 20, 32), Enum.Material.SmoothPlastic, model)
				weldPartTo(gauntlet, hand, CFrame.new(0, -0.15, 0))
				local ring = makePropPart("BlackFlashRing_" .. tostring(idx), Vector3.new(1.25, 0.35, 1.25), Color3.fromRGB(235, 35, 55), Enum.Material.SmoothPlastic, model)
				weldPartTo(ring, hand, CFrame.new(0, -0.15, 0))
			end
		end
	elseif weaponType == "ShadowWolves" then
		-- 12. Megumi: Dark & White Divine Dog spirit silhouettes flanking torso
		if torso and torso:IsA("BasePart") then
			local wolves = { { x = -2.3, col = Color3.fromRGB(28, 32, 46), tag = "DarkWolf" }, { x = 2.3, col = Color3.fromRGB(235, 240, 248), tag = "WhiteWolf" } }
			for _, w in ipairs(wolves) do
				local wolfHead = makePropPart(w.tag .. "_Head", Vector3.new(1.15, 1.0, 1.65), w.col, Enum.Material.SmoothPlastic, model)
				weldPartTo(wolfHead, torso, CFrame.new(w.x, 0.7, -0.25))
				for _, earSide in ipairs({ -0.35, 0.35 }) do
					local ear = makePropPart(w.tag .. "_Ear", Vector3.new(0.28, 0.75, 0.32), w.col, Enum.Material.SmoothPlastic, model)
					weldPartTo(ear, torso, CFrame.new(w.x + earSide, 1.45, -0.05) * CFrame.Angles(0, 0, math.rad(-earSide * 25)))
				end
			end
		end
	elseif weaponType == "FullCowling" then
		-- 13. Deku: Emerald lightning shoulder arcs + iconic red iron-sole gloves
		if torso and torso:IsA("BasePart") then
			for _, side in ipairs({ -1, 1 }) do
				local arc = makePropPart("OfaLightning_" .. tostring(side), Vector3.new(0.24, 2.2, 0.24), Color3.fromRGB(45, 235, 150), Enum.Material.SmoothPlastic, model)
				weldPartTo(arc, torso, CFrame.new(side * 1.55, 0.85, 0.25) * CFrame.Angles(math.rad(20), 0, math.rad(-side * 28)))
			end
		end
		for idx, hand in ipairs({ rightHand, leftHand }) do
			if hand and hand:IsA("BasePart") then
				local glove = makePropPart("DekuGlove_" .. tostring(idx), Vector3.new(0.95, 1.0, 0.95), Color3.fromRGB(215, 45, 55), Enum.Material.SmoothPlastic, model)
				weldPartTo(glove, hand, CFrame.new(0, -0.1, 0))
			end
		end
	elseif weaponType == "HeroAura" then
		-- 14. All Might: Golden-blue heroic shoulder plumes + silver gauntlets
		if torso and torso:IsA("BasePart") then
			for _, side in ipairs({ -1, 1 }) do
				local plume = makePropPart("HeroPlume_" .. tostring(side), Vector3.new(0.85, 2.1, 0.45), Color3.fromRGB(255, 205, 55), Enum.Material.SmoothPlastic, model)
				weldPartTo(plume, torso, CFrame.new(side * 1.65, 1.15, 0.45) * CFrame.Angles(0, 0, math.rad(-side * 25)))
				local stripe = makePropPart("HeroStripe_" .. tostring(side), Vector3.new(0.45, 1.7, 0.52), Color3.fromRGB(45, 125, 245), Enum.Material.SmoothPlastic, model)
				weldPartTo(stripe, torso, CFrame.new(side * 1.65, 1.15, 0.45) * CFrame.Angles(0, 0, math.rad(-side * 25)))
			end
		end
	elseif weaponType == "GrenadierBracers" then
		-- 15. Bakugo: Iconic twin cylindrical Grenadier Bracers on forearms
		for idx, hand in ipairs({ rightHand, leftHand }) do
			if hand and hand:IsA("BasePart") then
				local bracer = makePropPart("GrenadierBracer_" .. tostring(idx), Vector3.new(1.4, 1.45, 1.45), Color3.fromRGB(45, 85, 48), Enum.Material.Metal, model)
				bracer.Shape = Enum.PartType.Cylinder
				weldPartTo(bracer, hand, CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)))
				local cap = makePropPart("GrenadierCap_" .. tostring(idx), Vector3.new(0.32, 1.55, 1.55), Color3.fromRGB(255, 130, 35), Enum.Material.SmoothPlastic, model)
				cap.Shape = Enum.PartType.Cylinder
				weldPartTo(cap, hand, CFrame.new(0, -0.45, 0) * CFrame.Angles(0, 0, math.rad(90)))
			end
		end
	elseif weaponType == "IceFireShoulders" then
		-- 16. Todoroki: Jagged cyan ice crystals (right) + sculpted flame crests (left)
		if torso and torso:IsA("BasePart") then
			for i = 1, 3 do
				local ice = makePropPart("IceCrystal_" .. tostring(i), Vector3.new(0.45, 1.45 + i * 0.25, 0.45), Color3.fromRGB(125, 228, 255), Enum.Material.SmoothPlastic, model)
				weldPartTo(ice, torso, CFrame.new(1.55 + (i - 2) * 0.3, 1.1 + i * 0.12, (i - 2) * 0.35) * CFrame.Angles(math.rad(12 * i), 0, math.rad(-22 - i * 8)))
			end
			for i = 1, 3 do
				local flame = makePropPart("FireCrest_" .. tostring(i), Vector3.new(0.5, 1.35 + i * 0.25, 0.5), Color3.fromRGB(255, 105, 35), Enum.Material.SmoothPlastic, model)
				weldPartTo(flame, torso, CFrame.new(-1.55 + (i - 2) * 0.3, 1.1 + i * 0.12, (i - 2) * 0.35) * CFrame.Angles(math.rad(-12 * i), 0, math.rad(22 + i * 8)))
			end
		end
	end

	addInkHighlight(model, heroColor, 0.85)
	return model
end

local function createEnergyPaddle(player: Player, hero: any, style: any, x: number): BasePart
	local effectsFolder = getEffectsFolder()
	local origin = GameConfig.ARENA_ORIGIN
	local color = (hero and hero.Color) or (style and style.Color) or Color3.fromRGB(50, 210, 255)

	local paddle = Instance.new("Part")
	paddle.Name = "EnergyPaddle_" .. tostring(player.UserId)
	paddle.Size = Vector3.new(GameConfig.PADDLE_WIDTH, GameConfig.PADDLE_HEIGHT, GameConfig.PADDLE_DEPTH)
	paddle.Anchored = true
	paddle.CanCollide = false
	paddle.CanTouch = false
	paddle.CanQuery = false
	paddle.Material = Enum.Material.SmoothPlastic
	paddle.Color = color
	paddle.Transparency = 0.08
	paddle.CFrame = CFrame.new(origin.X + x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2)
	paddle.Parent = effectsFolder

	addInkHighlight(paddle, color, 0.72)

	return paddle
end

local function teleportCharacter(player: Player, targetCFrame: CFrame)
	local char = player.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCFrame
	end
end

local function teleportToLobby(player: Player)
	local lobbyOrigin = GameConfig.LOBBY_ORIGIN
	local offsetX = math.random(-6, 6)
	local offsetZ = math.random(-6, 6)
	teleportCharacter(player, CFrame.new(lobbyOrigin.X + offsetX, lobbyOrigin.Y + 5, lobbyOrigin.Z + offsetZ))
end

local function addPlayerToMatch(player: Player, slotIndex: number, totalSlots: number)
	if activePlayers[player] then
		return
	end

	local style = playerDataManager and playerDataManager.GetEquippedStyle(player)
		or GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	local hero = playerDataManager and playerDataManager.GetEquippedHero(player)
		or GameConfig.HeroById[GameConfig.STARTER_HERO]

	local spacing = 12
	local startX = -((totalSlots - 1) * spacing) * 0.5
	local initialX = math.clamp(startX + (slotIndex - 1) * spacing, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)

	local paddlePart = createEnergyPaddle(player, hero, style, initialX)

	local origin = GameConfig.ARENA_ORIGIN
	local spawnPos = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.PADDLE_Z + 1.5)
	local lookAtBoss = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.BOSS_Z)
	teleportCharacter(player, CFrame.lookAt(spawnPos, lookAtBoss))

	local weaponModel = attachHeroWeapons(player, hero)

	activePlayers[player] = {
		player = player,
		x = initialX,
		z = GameConfig.PADDLE_Z,
		width = GameConfig.PADDLE_WIDTH,
		depth = GameConfig.PADDLE_DEPTH,
		energy = 0,
		isDashing = false,
		dashIFramesUntil = 0,
		dashCooldownUntil = 0,
		slowUntil = 0,
		stunUntil = 0,
		style = style,
		heroId = hero.Id,
		hero = hero,
		paddlePart = paddlePart,
		weaponModel = weaponModel,
	}
end

local function removePlayerFromQueue(player: Player)
	local idx = table.find(queue, player)
	if idx then
		table.remove(queue, idx)
	end
	if #queue == 0 then
		queueTimerActive = false
		queueCountdown = 0
	end
end

local function cleanupMatchObjects()
	if currentBossAI then
		currentBossAI:Stop()
		currentBossAI = nil
	end
	if currentEngine then
		currentEngine:Stop()
		currentEngine = nil
	end
	for _, pState in pairs(activePlayers) do
		if pState.paddlePart then
			pState.paddlePart:Destroy()
			pState.paddlePart = nil
		end
		if pState.weaponModel then
			pState.weaponModel:Destroy()
			pState.weaponModel = nil
		end
	end
end

local function endMatch(victory: boolean)
	if matchState ~= "Playing" then
		return
	end

	matchState = victory and "Victory" or "Defeat"
	local bossCfg = GameConfig.Boss.ShadowShogun
	local reward = victory and bossCfg.RewardCoinsWin or bossCfg.RewardCoinsLoss

	table.clear(lastOutcomeCoins)
	local finishedPlayers: { Player } = {}

	for player, _ in pairs(activePlayers) do
		table.insert(finishedPlayers, player)
		if player.Parent == Players and playerDataManager then
			playerDataManager.AddCoins(player, reward)
			lastOutcomeCoins[player.UserId] = reward
		end
	end

	cleanupMatchObjects()
	MatchManager.BroadcastState()

	task.delay(END_SCREEN_DURATION, function()
		table.clear(activePlayers)
		table.clear(lastOutcomeCoins)
		matchState = "Lobby"

		for _, player in ipairs(finishedPlayers) do
			if player.Parent == Players then
				teleportToLobby(player)
			end
		end

		MatchManager.BroadcastState()
	end)
end

local function startMatch(squad: { Player })
	if matchState ~= "Lobby" or #squad == 0 then
		return
	end

	local validSquad: { Player } = {}
	for _, p in ipairs(squad) do
		if p.Parent == Players and table.find(validSquad, p) == nil then
			table.insert(validSquad, p)
		end
	end
	if #validSquad == 0 then
		return
	end

	table.clear(queue)
	queueTimerActive = false
	queueCountdown = 0
	table.clear(activePlayers)
	table.clear(lastOutcomeCoins)

	matchState = "Playing"

	for i, player in ipairs(validSquad) do
		addPlayerToMatch(player, i, #validSquad)
	end

	currentEngine = BreakoutEngine.new(activePlayers, {
		onBossDamaged = function(damage: number, attacker: Player?, hitPos: Vector3)
			if currentBossAI then
				currentBossAI:TakeDamage(damage, attacker, hitPos)
			end
		end,
		onDefeat = function()
			endMatch(false)
		end,
	})

	currentBossAI = BossAI.new(currentEngine, activePlayers, {
		onBossDefeated = function()
			endMatch(true)
		end,
	})

	currentEngine:Start()
	currentBossAI:Start()
	MatchManager.BroadcastState()
end

local function startQueueCountdown()
	if queueTimerActive then
		return
	end
	queueTimerActive = true
	queueCountdown = GameConfig.QUEUE_COUNTDOWN

	task.spawn(function()
		while queueTimerActive and #queue > 0 and matchState == "Lobby" do
			if queueCountdown <= 0 then
				local squadCopy = table.clone(queue)
				startMatch(squadCopy)
				break
			end
			task.wait(1)
			if queueTimerActive and #queue > 0 and matchState == "Lobby" then
				queueCountdown = math.max(0, queueCountdown - 1)
			end
		end
		queueTimerActive = false
	end)
end

local function joinQueue(player: Player)
	if matchState ~= "Lobby" then
		return
	end
	if table.find(queue, player) ~= nil then
		return
	end
	if #queue >= GameConfig.QUEUE_MAX_PLAYERS then
		return
	end

	table.insert(queue, player)
	startQueueCountdown()
	MatchManager.BroadcastState()
end

function MatchManager.BroadcastState()
	local stateRemote = Remotes.GameStateUpdate :: RemoteEvent
	local now = os.clock()
	local bossCfg = GameConfig.Boss.ShadowShogun

	local bossHP = currentBossAI and currentBossAI.hp or bossCfg.MaxHP
	local bossMaxHP = currentBossAI and currentBossAI.maxHP or bossCfg.MaxHP
	local phase = currentBossAI and currentBossAI.phase or 1
	local hearts = currentEngine and currentEngine.hearts or GameConfig.TEAM_MAX_HEARTS
	local maxHearts = currentEngine and currentEngine.maxHearts or GameConfig.TEAM_MAX_HEARTS
	local combo = currentEngine and currentEngine.combo or 0
	local teamGauge = currentEngine and currentEngine.teamGauge or 0

	local perPlayerSummary: { [number]: any } = {}
	for p, pState in pairs(activePlayers) do
		perPlayerSummary[p.UserId] = {
			Name = p.Name,
			HeroId = pState.heroId,
			Energy = math.floor(pState.energy),
			DashCD = math.max(0, pState.dashCooldownUntil - now),
			IsStunned = now < pState.stunUntil,
			X = pState.x,
		}
	end

	for _, player in ipairs(Players:GetPlayers()) do
		local pState = activePlayers[player]
		if pState then
			stateRemote:FireClient(player, {
				State = matchState,
				HeroId = pState.heroId,
				BossName = bossCfg.Name,
				BossHP = bossHP,
				BossMaxHP = bossMaxHP,
				Phase = phase,
				Hearts = hearts,
				MaxHearts = maxHearts,
				Combo = combo,
				TeamGauge = math.floor(teamGauge),
				TeamGaugeMax = GameConfig.TEAM_SYNC_MAX,
				Energy = math.floor(pState.energy),
				EnergyMax = GameConfig.ENERGY_MAX,
				DashCooldown = math.max(0, pState.dashCooldownUntil - now),
				DashMaxCooldown = GameConfig.DASH_COOLDOWN,
				IsSlowed = now < pState.slowUntil,
				IsStunned = now < pState.stunUntil,
				CoinsAwarded = lastOutcomeCoins[player.UserId] or 0,
				Players = perPlayerSummary,
			})
		else
			local isQueued = table.find(queue, player) ~= nil
			local equippedHero = playerDataManager and playerDataManager.GetEquippedHero(player)
			stateRemote:FireClient(player, {
				State = isQueued and "Queue" or "Lobby",
				HeroId = equippedHero and equippedHero.Id or GameConfig.STARTER_HERO,
				QueueCount = #queue,
				QueueMax = GameConfig.QUEUE_MAX_PLAYERS,
				QueueCountdown = queueCountdown,
				MatchInProgress = matchState == "Playing",
			})
		end
	end
end

local function hookQueuePad()
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 15)
		if not world then
			return
		end
		local lobby = world:WaitForChild("Lobby", 15)
		if not lobby then
			return
		end
		local queuePad = lobby:WaitForChild("QueuePad", 15)
		if not queuePad then
			return
		end

		local padPart: BasePart? = nil
		if queuePad:IsA("BasePart") then
			padPart = queuePad
		elseif queuePad:IsA("Model") then
			padPart = queuePad.PrimaryPart or queuePad:FindFirstChildWhichIsA("BasePart")
		end

		if not padPart then
			return
		end

		padPart.Touched:Connect(function(hit: BasePart)
			local char = hit.Parent
			if not char then
				return
			end
			local player = Players:GetPlayerFromCharacter(char)
			if player then
				joinQueue(player)
			end
		end)
	end)
end

function MatchManager.Init(pdm: any)
	if initialized then
		return
	end
	initialized = true
	playerDataManager = pdm

	hookQueuePad()

	local quickStartRemote = Remotes.QuickStartSolo :: RemoteEvent
	quickStartRemote.OnServerEvent:Connect(function(player: Player)
		if matchState == "Lobby" then
			startMatch({ player })
		elseif matchState == "Playing" then
			local count = 0
			for _ in pairs(activePlayers) do
				count += 1
			end
			if count < GameConfig.QUEUE_MAX_PLAYERS and not activePlayers[player] then
				addPlayerToMatch(player, count + 1, count + 1)
				MatchManager.BroadcastState()
			end
		end
	end)

	local leaveQueueRemote = Remotes.LeaveQueue :: RemoteEvent
	leaveQueueRemote.OnServerEvent:Connect(function(player: Player)
		removePlayerFromQueue(player)
		MatchManager.BroadcastState()
	end)

	local paddleInputRemote = Remotes.PaddleInput :: RemoteEvent
	paddleInputRemote.OnServerEvent:Connect(function(player: Player, targetX: any, isDashing: any)
		if matchState ~= "Playing" then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end
		if type(targetX) ~= "number" or targetX ~= targetX then
			return
		end

		local now = os.clock()
		if now < pState.stunUntil then
			pState.isDashing = false
			return
		end
		if currentEngine and currentEngine:IsFrozen() then
			return
		end

		local clampedX = math.clamp(targetX, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)

		if now < pState.slowUntil then
			local maxDelta = 1.0
			local delta = math.clamp(clampedX - pState.x, -maxDelta, maxDelta)
			pState.x = math.clamp(pState.x + delta, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)
		else
			pState.x = clampedX
		end

		if type(isDashing) == "boolean" then
			pState.isDashing = isDashing and (now < pState.dashIFramesUntil)
		end

		if pState.paddlePart then
			local origin = GameConfig.ARENA_ORIGIN
			pState.paddlePart.CFrame = CFrame.new(origin.X + pState.x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2)
		end
	end)

	local triggerDashRemote = Remotes.TriggerDash :: RemoteEvent
	triggerDashRemote.OnServerEvent:Connect(function(player: Player)
		if matchState ~= "Playing" then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end

		local now = os.clock()
		if now < pState.stunUntil or now < pState.dashCooldownUntil then
			return
		end
		if currentEngine and currentEngine:IsFrozen() then
			return
		end

		pState.dashCooldownUntil = now + GameConfig.DASH_COOLDOWN
		pState.dashIFramesUntil = now + GameConfig.DASH_IFRAMES
		pState.isDashing = true

		local origin = GameConfig.ARENA_ORIGIN
		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		vfxEvent:FireAllClients("Dash", {
			Position = Vector3.new(origin.X + pState.x, origin.Y + 2, origin.Z + GameConfig.PADDLE_Z),
			HeroId = pState.heroId,
			Color = pState.hero and pState.hero.Color or nil,
			PlayerName = player.Name,
		})
	end)

	local triggerUltRemote = Remotes.TriggerUltimate :: RemoteEvent
	triggerUltRemote.OnServerEvent:Connect(function(player: Player, skillKeyOrId: any)
		if matchState ~= "Playing" or not currentEngine then
			return
		end
		if type(skillKeyOrId) ~= "string" then
			return
		end
		currentEngine:TriggerUltimate(player, skillKeyOrId)
	end)

	local triggerSyncRemote = Remotes.TriggerTeamSync :: RemoteEvent
	triggerSyncRemote.OnServerEvent:Connect(function(player: Player)
		if matchState ~= "Playing" or not currentEngine then
			return
		end
		currentEngine:TriggerTeamSync(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		removePlayerFromQueue(player)
		local pState = activePlayers[player]
		if pState then
			if pState.paddlePart then
				pState.paddlePart:Destroy()
			end
			if pState.weaponModel then
				pState.weaponModel:Destroy()
			end
			activePlayers[player] = nil

			if matchState == "Playing" then
				local remaining = 0
				for _ in pairs(activePlayers) do
					remaining += 1
				end
				if remaining == 0 then
					cleanupMatchObjects()
					matchState = "Lobby"
				end
			end
		end
	end)

	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum >= STATE_BROADCAST_INTERVAL then
			accum = 0
			MatchManager.BroadcastState()
		end
	end)
end

return MatchManager
