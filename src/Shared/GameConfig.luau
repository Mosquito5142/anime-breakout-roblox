--!strict
-- Shared game configuration for Hero Brick Breaker

local GameConfig = {}
GameConfig.GAME_TITLE = "Hero Brick Breaker"

-- The testing phase: everybody may pick every hero and every ball power, and fill their energy at will.
-- Saves do not record any of it as owned. Set to false before the game opens to the public.
GameConfig.TEST_MODE = false

-- World & Arena Geometry
GameConfig.ARENA_ORIGIN = Vector3.new(0, 2, 0)
GameConfig.ARENA_WIDTH = 60
GameConfig.ARENA_DEPTH = 84
GameConfig.PADDLE_Z = 34
GameConfig.LOSE_Z = 40
GameConfig.BOSS_Z = -34
GameConfig.LOBBY_ORIGIN = Vector3.new(-900, 0, 20)

-- Camera (Angled Top-Down)
GameConfig.CAMERA_POSITION = Vector3.new(0, 68, 58)
GameConfig.CAMERA_LOOK_AT = Vector3.new(0, 2, -2)

-- Core Gameplay & Co-op Tuning (Bigger, Slower, Cinematic Anime Pacing)
GameConfig.TEAM_MAX_HEARTS = 5
GameConfig.BALL_BASE_SPEED = 24
GameConfig.BALL_MAX_SPEED = 58
GameConfig.BALL_PACE_PER_SEC = 0.4 -- every second of rally adds this much speed
GameConfig.BALL_PACE_KEEP = 0.5 -- share of that pace kept after losing a heart
GameConfig.BALL_RADIUS = 2.6
GameConfig.BALL_BASE_DAMAGE = 25

GameConfig.HITSTOP_BOUNCE = 0.06
GameConfig.HITSTOP_ULTIMATE = 0.45

GameConfig.PADDLE_WIDTH = 12
GameConfig.PADDLE_DEPTH = 1.8
GameConfig.PADDLE_HEIGHT = 2.4
GameConfig.PADDLE_MIN_X = -23
GameConfig.PADDLE_MAX_X = 23
GameConfig.PADDLE_MOVE_SPEED = 24

GameConfig.DASH_COOLDOWN = 2.5
GameConfig.DASH_DISTANCE = 10
GameConfig.DASH_DURATION = 0.2
GameConfig.DASH_IFRAMES = 0.35

GameConfig.ALLEY_OOP_SPEED_MULT = 1.35
GameConfig.ALLEY_OOP_DMG_MULT = 1.5
GameConfig.ALLEY_OOP_DURATION = 4.0

GameConfig.ENERGY_MAX = 100
GameConfig.TEAM_SYNC_MAX = 100
GameConfig.PARTY_CIRCLES = { Vector3.new(-924, 0.03, -1), Vector3.new(-900, 0.03, -1), Vector3.new(-876, 0.03, -1) } -- lobby gathering spots
GameConfig.STARTING_COINS = 150
-- Cars the boss hurls into the open middle of the street. They stay there as obstacles until broken.
GameConfig.CAR_MAX = 5 -- on the street at once
GameConfig.CAR_MIN_Z, GameConfig.CAR_MAX_Z = 5, 17 -- between the blocks and the paddles
GameConfig.CAR_SCALE = 0.72
GameConfig.RAID_INTRO = 3.2 -- seconds the match holds still behind the boss title card

-- Anime Ultimates
GameConfig.Ultimates = {
	MirrorCloneBarrage = {
		Id = "MirrorCloneBarrage",
		Name = "Mirror Clone Barrage",
		Key = "Q",
		Cost = 50,
		MaxClones = 40,
		Duration = 12,
		Description = "Splits active orbs into up to 40 rapid clone orbs",
	},
	SolarWaveBeam = {
		Id = "SolarWaveBeam",
		Name = "Solar Wave Beam",
		Key = "E",
		Cost = 60,
		Duration = 1.8,
		Width = 6,
		DamagePerTick = 35,
		TickRate = 0.15,
		Description = "Fires a piercing vertical Neon laser beam",
	},
	GatheredStarOrb = {
		Id = "GatheredStarOrb",
		Name = "Gathered Star Orb",
		Key = "R",
		Cost = 75,
		Duration = 5.0,
		RadiusMult = 4.0,
		DamageMult = 2.5,
		Piercing = true,
		Description = "Enlarges primary orb 4x with piercing power for 5s",
	},
	TeamSync = {
		Id = "TeamSync",
		Name = "Fusion",
		Key = "F",
		Cost = 100,
		UsesTeamGauge = true,
		Description = "Everybody who joins becomes one attack once the gauge is full, see Shared/Fusion",
	},
}

-- One entry per stage, see Stages.Boss. All of them stand on the same spot with the same hitbox, so skills and
-- cameras may go on using ShadowShogun's (that key is Yomigura; it stays for save/script compatibility).
GameConfig.Boss = {
	ShadowShogun = {
		Id = "ShadowShogun",
		Name = "Yomigura",
		Title = "Curse of the Crossroads",
		MaxHP = 2500,
		Phase2Threshold = 0.5,
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Phase1Cadence = 5.5,
		Phase2Cadence = 4.2,
		SlashWaveSpeed = 38,
		SlashWaveWidth = 10,
		StunDuration = 1.5,
		LaserStunDuration = 0.6,
		StunGrace = 1.0, -- seconds after a stun in which nothing can stun again
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		MeteorCountP1 = 2,
		MeteorCountP2 = 3,
		MeteorWarningTime = 1.8,
		MeteorRadius = 6.5,
		LaserWarningTime = 1.6,
		LaserWidth = 10,
		SlowDuration = 1.5,
		SlowMultiplier = 0.5,
	},
	Shirogane = {
		Id = "Shirogane",
		Name = "Shirogane",
		Title = "White-Robed Demon King",
		Phase2Threshold = 0.5,
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Phase1Cadence = 4.8,
		Phase2Cadence = 3.7,
		StunDuration = 1.4,
		LaserStunDuration = 0.6,
		StunGrace = 1.0,
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		SlamWidth = 13, -- a grown fist coming down
		SlamWarning = 1.4,
		SweepWarning = 1.5, -- a grown arm wiping one side of the street
		SweepTime = 0.35,
		SweepWalk = 12, -- studs the furthest player has to walk to get out of it
		LaserLook = "ArmLance", -- the arm shot straight ahead; this one takes a heart
		LaserWarningTime = 1.5,
		LaserWidth = 9,
		MarchWarning = 1.3, -- fists over the whole line, one strip after another
		MarchStep = 0.45,
		GapWidth = 17, -- what both arms leave open when they close in
		FirstVisit = 15, -- seconds until the first helper bursts in, and between two of them
		VisitGap = 26,
		ShortShield = 0.6, -- what Utsuro's cut leaves of a shield
		ShortTime = 9,
		IceWidth = 28,
		IceTime = 7,
		IcePillars = 3,
		RageKanji = "鬼王解放", -- the title card when he lets go at half health
		RageName = "Demon King Unleashed",
		RageColor = Color3.fromRGB(255, 60, 90),
		-- Street props he calls in with a snap of his fingers; they stay as blocks. By phase where there are two.
		Summon = {
			First = 6, -- seconds until the first one may come
			Every = { 8, 6 }, -- seconds between two calls
			Count = { 3, 4 },
			Low = 14, -- fewer live blocks than this: as many as bring them back to LowTo, but at most Most, and
			-- only Rush seconds after the last call
			LowTo = { 16, 18 },
			Most = 10,
			Rush = 3,
			Max = 28, -- never more live blocks than this after a call
			Warning = 1.3,
			Deck = { "PaperLantern", "Stall", "StoneLantern", "PaperLantern", "Cart", "SpiritLantern", "PaperLantern", "Stall", "StoneLantern", "Cart" },
		},
	},
	Verdan = {
		Id = "Verdan",
		Name = "Verdan",
		Title = "Shadow Canopy Archmage",
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Cadence = 4.6, -- seconds between attacks at the start
		CadenceStep = 0.92, -- times this for every step of damage
		CadenceMin = 1.9,
		RuneHP = 200, -- his shield at every step, against one player
		StunDuration = 1.3,
		LaserStunDuration = 0.6,
		StunGrace = 1.0,
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		Bolts = 2,
		BoltWidth = 7,
		BoltSpeed = 52,
		BoltWarning = 0.6, -- before they leave; the flight takes another second
		LaserLook = "Thorns", -- roots bursting out of one lane; a short stun and drained energy, never a heart
		HeartOnHeavy = false, -- in LV3 only a lost ball costs a heart
		LaserWarningTime = 1.5,
		LaserWidth = 10,
		GateRadius = 4,
		GateWarning = 1.2,
		GateTime = 10,
		MarchWarning = 1.3, -- a fan of bolts over the whole line
		MarchStep = 0.36,
		CageWarning = 1.5, -- roots everywhere but in one gap
		GapWidth = 17,
		SweepWalk = 12,
		FirstVisit = 15, -- seconds until the first witch bursts in, and between two of them
		VisitGap = 26,
		VisitGapMin = 17,
		SpellWarning = 1.15,
		SpellSpeed = 40,
		SpellWidth = 11,
		MirrorTime = 5, -- left is right
		VineTime = 5, -- or until a dash
		Drain = 35,
		Ghosts = 3,
		RageKanji = "森羅覚醒",
		RageName = "Awakening of the Wilds",
		RageColor = Color3.fromRGB(92, 255, 158),
		Summon = { -- what he lets grow out of the floor, see Shirogane.Summon
			First = 6,
			Every = { 8, 6 },
			Count = { 3, 4 },
			Low = 14,
			LowTo = { 16, 18 },
			Most = 10,
			Rush = 3,
			Max = 28,
			Warning = 1.3,
			Deck = { "CursedCrystal", "VinePillar", "RuneStone", "CursedCrystal", "VinePillar", "ManaCrystal", "CursedCrystal", "RuneStone", "VinePillar" },
			RuneCut = 0.2, -- share of the rune shield that goes with a broken rune stone
		},
		GhostSpeed = 26,
		GhostDrain = 12,
	},
}

-- Who bursts in for a boss: the title card of the scene and the colour of what they do
GameConfig.Helpers = {
	Utsuro = { Kanji = "月影・抜刀", Name = "Utsuro: Crescent Blade", Color = Color3.fromHex("B57BFF") },
	Yukihana = { Kanji = "氷華・舞扇", Name = "Yukihana: Frost Garden", Color = Color3.fromHex("9FE6FF") },
	Dondoro = { Kanji = "轟雷・三連鼓", Name = "Dondoro: Sky-Shaking Drums", Color = Color3.fromHex("5FC8FF") },
	Carmine = { Kanji = "紅鏡・反転", Name = "Carmine: Mirror Reversal", Color = Color3.fromHex("FF6A5E") },
	Mauve = { Kanji = "紫蝶・吸宴", Name = "Mauve: Soul-Drain Swarm", Color = Color3.fromHex("D07BFF") },
	Fern = { Kanji = "翠蔓・縛鎖", Name = "Fern: Binding Vines", Color = Color3.fromHex("8BE04A") },
}

-- Destructible Block Types
GameConfig.BlockTypes = {
	Normal = {
		Id = "Normal",
		MaxHP = 1,
		Color = Color3.fromRGB(220, 95, 75),
		AccentColor = Color3.fromRGB(255, 150, 120),
		Score = 10,
		EnergyGain = 4,
		TeamSyncGain = 2,
		Size = Vector3.new(5.5, 2.2, 2.6),
	},
	Armored = {
		Id = "Armored",
		MaxHP = 3,
		Color = Color3.fromRGB(92, 102, 122),
		AccentColor = Color3.fromRGB(165, 180, 205),
		Score = 30,
		EnergyGain = 8,
		TeamSyncGain = 4,
		Size = Vector3.new(5.5, 2.5, 2.6),
	},
	Bomb = {
		Id = "Bomb",
		MaxHP = 1,
		Color = Color3.fromRGB(235, 65, 45),
		AccentColor = Color3.fromRGB(255, 205, 60),
		Score = 25,
		EnergyGain = 6,
		TeamSyncGain = 5,
		BlastRadius = 10,
		BlastDamage = 2,
		Size = Vector3.new(5.5, 2.4, 2.6),
	},
	Car = { -- thrown by the boss, never part of the opening layout
		Id = "Car",
		Obstacle = true,
		MaxHP = 3,
		Color = Color3.fromRGB(240, 180, 60),
		AccentColor = Color3.fromRGB(255, 225, 140),
		Score = 40,
		EnergyGain = 12,
		TeamSyncGain = 6,
		Size = Vector3.new(7.4, 3.3, 3.6), -- parked sideways
	},
	-- Actor: the block is only the body that balls and skills hit, the stage's script on the client draws who it is.
	-- Obstacle: counts towards CAR_MAX.
	IcePillar = {
		Id = "IcePillar",
		MaxHP = 2,
		Color = Color3.fromRGB(170, 230, 255),
		AccentColor = Color3.fromRGB(225, 250, 255),
		Score = 0,
		EnergyGain = 6,
		TeamSyncGain = 3,
		Actor = true,
		Obstacle = true,
		Size = Vector3.new(5, 9, 3.6),
	},
	-- What the bosses of LV2 and LV3 call in (Boss.Summon), drawn by Client/StageProps.
	-- Kind: the plain block it behaves like. HitEnergy: for a hit that does not break it yet.
	PaperLantern = {
		Id = "PaperLantern", Actor = true, MaxHP = 1, Score = 10, EnergyGain = 4, TeamSyncGain = 2,
		Color = Color3.fromRGB(226, 84, 58), AccentColor = Color3.fromRGB(255, 200, 130),
		Size = Vector3.new(4, 4.2, 3.4),
	},
	SpiritLantern = {
		Id = "SpiritLantern", Kind = "Energy", Actor = true, MaxHP = 1, Score = 20, EnergyGain = 18, TeamSyncGain = 8,
		Color = Color3.fromRGB(45, 215, 255), AccentColor = Color3.fromRGB(185, 250, 255),
		Size = Vector3.new(4, 4.2, 3.4),
	},
	Stall = {
		Id = "Stall", Actor = true, MaxHP = 3, Score = 20, EnergyGain = 4, HitEnergy = 2, TeamSyncGain = 3,
		Color = Color3.fromRGB(150, 96, 58), AccentColor = Color3.fromRGB(240, 214, 170),
		Size = Vector3.new(6.4, 4.8, 3.4),
	},
	Cart = {
		Id = "Cart", Actor = true, MaxHP = 3, Score = 20, EnergyGain = 4, HitEnergy = 2, TeamSyncGain = 3,
		Color = Color3.fromRGB(140, 88, 52), AccentColor = Color3.fromRGB(240, 214, 170),
		Size = Vector3.new(6.4, 3.6, 3.2),
	},
	StoneLantern = {
		Id = "StoneLantern", Kind = "Armored", Actor = true, MaxHP = 4, Score = 30, EnergyGain = 8, HitEnergy = 2, TeamSyncGain = 4,
		Color = Color3.fromRGB(150, 152, 166), AccentColor = Color3.fromRGB(255, 214, 140),
		Size = Vector3.new(4, 5.2, 3.6),
	},
	CursedCrystal = {
		Id = "CursedCrystal", Actor = true, MaxHP = 1, Score = 10, EnergyGain = 4, TeamSyncGain = 2,
		Color = Color3.fromRGB(70, 200, 120), AccentColor = Color3.fromRGB(190, 255, 210),
		Size = Vector3.new(4.2, 4.6, 3.4),
	},
	ManaCrystal = {
		Id = "ManaCrystal", Kind = "Energy", Actor = true, MaxHP = 1, Score = 20, EnergyGain = 18, TeamSyncGain = 8,
		Color = Color3.fromRGB(45, 215, 255), AccentColor = Color3.fromRGB(185, 250, 255),
		Size = Vector3.new(4.2, 4.6, 3.4),
	},
	VinePillar = {
		Id = "VinePillar", Actor = true, MaxHP = 3, Score = 20, EnergyGain = 4, HitEnergy = 2, TeamSyncGain = 3,
		Color = Color3.fromRGB(128, 138, 130), AccentColor = Color3.fromRGB(140, 220, 110),
		Size = Vector3.new(4.4, 5.2, 4),
	},
	RuneStone = { -- while his rune shield stands, a ward takes the first hit
		Id = "RuneStone", Kind = "Armored", Actor = true, MaxHP = 3, Score = 30, EnergyGain = 8, HitEnergy = 2, TeamSyncGain = 4,
		Color = Color3.fromRGB(92, 108, 104), AccentColor = Color3.fromRGB(120, 255, 170),
		Size = Vector3.new(5.2, 5, 3),
	},
	Energy = {
		Id = "Energy",
		MaxHP = 1,
		Color = Color3.fromRGB(45, 215, 255),
		AccentColor = Color3.fromRGB(185, 250, 255),
		Score = 20,
		EnergyGain = 18,
		TeamSyncGain = 8,
		Size = Vector3.new(5.5, 2.4, 2.6),
	},
}

-- Gacha Pool & Ball Styles (Free In-Game Coins, Transparent Odds across all 6 tiers)
-- Total rollable Weight = 2000: Common 46% (4x11.5%), Rare 30% (4x7.5%), Epic 15% (4x3.75%),
-- Legendary 6% (3x2%), Mythic 2.5% (2x1.25%), Prism 0.5% (1x0.5%).
local ballStyles = {
	{
		Id = "SpiralOrb",
		Name = "Spiral Orb",
		Rarity = "Starter",
		Weight = 0,
		DropRate = 0,
		Color = Color3.fromRGB(50, 210, 255),
		TrailColor = Color3.fromRGB(140, 240, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.0,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "Balanced starter orb",
	},
	-- Common (46% total = 4 x 11.5%)
	{
		Id = "CrimsonFireball",
		Name = "Crimson Fireball",
		Rarity = "Common",
		Weight = 230,
		DropRate = 0.115,
		Color = Color3.fromRGB(255, 90, 40),
		TrailColor = Color3.fromRGB(255, 170, 50),
		BlockDmgMult = 1.15,
		BossDmgMult = 1.0,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "Block DMG +15%",
	},
	{
		Id = "GaleBreezeOrb",
		Name = "Gale Breeze Orb",
		Rarity = "Common",
		Weight = 230,
		DropRate = 0.115,
		Color = Color3.fromRGB(98, 224, 168),
		TrailColor = Color3.fromRGB(185, 255, 224),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.0,
		SpeedMult = 1.08,
		EnergyGainMult = 1.05,
		BonusText = "Ball Speed +8% · Energy +5%",
	},
	{
		Id = "IronGuardOrb",
		Name = "Iron Guard Orb",
		Rarity = "Common",
		Weight = 230,
		DropRate = 0.115,
		Color = Color3.fromRGB(156, 172, 194),
		TrailColor = Color3.fromRGB(215, 226, 240),
		BlockDmgMult = 1.05,
		BossDmgMult = 1.10,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "Boss DMG +10% · Block +5%",
	},
	{
		Id = "AquaFlowOrb",
		Name = "Aqua Flow Orb",
		Rarity = "Common",
		Weight = 230,
		DropRate = 0.115,
		Color = Color3.fromRGB(58, 178, 242),
		TrailColor = Color3.fromRGB(162, 228, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.0,
		SpeedMult = 1.0,
		EnergyGainMult = 1.12,
		BonusText = "Energy Gain +12%",
	},
	-- Rare (30% total = 4 x 7.5%)
	{
		Id = "ThunderSparkOrb",
		Name = "Thunder Spark Orb",
		Rarity = "Rare",
		Weight = 150,
		DropRate = 0.075,
		Color = Color3.fromRGB(70, 145, 255),
		TrailColor = Color3.fromRGB(175, 225, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.08,
		SpeedMult = 1.15,
		EnergyGainMult = 1.0,
		BonusText = "Ball Speed +15% · Boss +8%",
	},
	{
		Id = "EmeraldPulseOrb",
		Name = "Emerald Pulse Orb",
		Rarity = "Rare",
		Weight = 150,
		DropRate = 0.075,
		Color = Color3.fromRGB(48, 214, 122),
		TrailColor = Color3.fromRGB(165, 255, 200),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.05,
		SpeedMult = 1.04,
		EnergyGainMult = 1.18,
		BonusText = "Energy +18% · Boss +5%",
	},
	{
		Id = "MagmaCoreOrb",
		Name = "Magma Core Orb",
		Rarity = "Rare",
		Weight = 150,
		DropRate = 0.075,
		Color = Color3.fromRGB(235, 86, 36),
		TrailColor = Color3.fromRGB(255, 168, 82),
		BlockDmgMult = 1.25,
		BossDmgMult = 1.12,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "Block +25% · Boss +12%",
	},
	{
		Id = "FrostShardOrb",
		Name = "Frost Shard Orb",
		Rarity = "Rare",
		Weight = 150,
		DropRate = 0.075,
		Color = Color3.fromRGB(122, 218, 255),
		TrailColor = Color3.fromRGB(220, 246, 255),
		BlockDmgMult = 1.10,
		BossDmgMult = 1.12,
		SpeedMult = 1.0,
		EnergyGainMult = 1.05,
		RadiusMult = 1.06,
		BonusText = "Orb Size +6% · Boss +12% · Block +10%",
	},
	-- Epic (15% total = 4 x 3.75%)
	{
		Id = "VoidSpiralStar",
		Name = "Void Spiral Star",
		Rarity = "Epic",
		Weight = 75,
		DropRate = 0.0375,
		Color = Color3.fromRGB(175, 70, 255),
		TrailColor = Color3.fromRGB(220, 150, 255),
		BlockDmgMult = 1.15,
		BossDmgMult = 1.25,
		SpeedMult = 1.0,
		EnergyGainMult = 1.05,
		BonusText = "Boss DMG +25% · Block +15%",
	},
	{
		Id = "SolarFlareOrb",
		Name = "Solar Flare Orb",
		Rarity = "Epic",
		Weight = 75,
		DropRate = 0.0375,
		Color = Color3.fromRGB(255, 148, 38),
		TrailColor = Color3.fromRGB(255, 224, 128),
		BlockDmgMult = 1.35,
		BossDmgMult = 1.20,
		SpeedMult = 1.05,
		EnergyGainMult = 1.0,
		BonusText = "Block +35% · Boss +20% · Speed +5%",
	},
	{
		Id = "PlasmaVoltOrb",
		Name = "Plasma Volt Orb",
		Rarity = "Epic",
		Weight = 75,
		DropRate = 0.0375,
		Color = Color3.fromRGB(96, 132, 255),
		TrailColor = Color3.fromRGB(190, 216, 255),
		BlockDmgMult = 1.10,
		BossDmgMult = 1.12,
		SpeedMult = 1.18,
		EnergyGainMult = 1.22,
		BonusText = "Speed +18% · Energy +22% · Boss +12%",
	},
	{
		Id = "ShadowVortexOrb",
		Name = "Shadow Vortex Orb",
		Rarity = "Epic",
		Weight = 75,
		DropRate = 0.0375,
		Color = Color3.fromRGB(122, 66, 214),
		TrailColor = Color3.fromRGB(196, 154, 255),
		BlockDmgMult = 1.15,
		BossDmgMult = 1.20,
		SpeedMult = 1.04,
		EnergyGainMult = 1.08,
		CritChance = 0.15,
		BonusText = "Boss +20% · Boss Crit 15% (x1.5)",
	},
	-- Legendary (6% total = 3 x 2%)
	{
		Id = "DragonEmberOrb",
		Name = "Dragon Ember Orb",
		Rarity = "Legendary",
		Weight = 40,
		DropRate = 0.02,
		Color = Color3.fromRGB(255, 76, 56),
		TrailColor = Color3.fromRGB(255, 206, 94),
		BlockDmgMult = 1.30,
		BossDmgMult = 1.30,
		SpeedMult = 1.06,
		EnergyGainMult = 1.10,
		SkillDmgMult = 1.10,
		BonusText = "Boss +30% · Skill +10% · Block +30%",
	},
	{
		Id = "TempestCrownOrb",
		Name = "Tempest Crown Orb",
		Rarity = "Legendary",
		Weight = 40,
		DropRate = 0.02,
		Color = Color3.fromRGB(46, 230, 198),
		TrailColor = Color3.fromRGB(180, 255, 240),
		BlockDmgMult = 1.15,
		BossDmgMult = 1.22,
		SpeedMult = 1.20,
		EnergyGainMult = 1.28,
		TeamSyncMult = 1.20,
		BonusText = "Speed +20% · Energy +28% · Fusion +20%",
	},
	{
		Id = "StarlightAegisOrb",
		Name = "Starlight Aegis Orb",
		Rarity = "Legendary",
		Weight = 40,
		DropRate = 0.02,
		Color = Color3.fromRGB(255, 208, 84),
		TrailColor = Color3.fromRGB(255, 244, 196),
		BlockDmgMult = 1.25,
		BossDmgMult = 1.28,
		SpeedMult = 1.05,
		EnergyGainMult = 1.15,
		RadiusMult = 1.10,
		CritChance = 0.20,
		BonusText = "Orb Size +10% · Boss +28% · Crit 20%",
	},
	-- Mythic (2.5% total = 2 x 1.25%)
	{
		Id = "GoldenSpiritOrb",
		Name = "Golden Spirit Orb",
		Rarity = "Mythic",
		Weight = 25,
		DropRate = 0.0125,
		Color = Color3.fromRGB(255, 215, 65),
		TrailColor = Color3.fromRGB(255, 248, 210),
		BlockDmgMult = 1.35,
		BossDmgMult = 1.35,
		SpeedMult = 1.10,
		EnergyGainMult = 1.25,
		TeamSyncMult = 1.22,
		SkillDmgMult = 1.12,
		BonusText = "DMG +35% · Skill +12% · Energy +25% · Fusion +22%",
	},
	{
		Id = "EclipseNovaOrb",
		Name = "Eclipse Nova Orb",
		Rarity = "Mythic",
		Weight = 25,
		DropRate = 0.0125,
		Color = Color3.fromRGB(232, 46, 112),
		TrailColor = Color3.fromRGB(255, 146, 196),
		BlockDmgMult = 1.35,
		BossDmgMult = 1.42,
		SpeedMult = 1.12,
		EnergyGainMult = 1.18,
		SkillDmgMult = 1.15,
		CritChance = 0.25,
		BonusText = "Boss +42% · Skill +15% · Crit 25% (x1.5)",
	},
	-- Prism (0.5% total = 1 x 0.5%)
	{
		Id = "PrismaticInfinityOrb",
		Name = "Prismatic Infinity Orb",
		Rarity = "Prism",
		Weight = 10,
		DropRate = 0.005,
		Color = Color3.fromRGB(255, 140, 240),
		TrailColor = Color3.fromRGB(255, 255, 255),
		BlockDmgMult = 1.50,
		BossDmgMult = 1.50,
		SpeedMult = 1.15,
		EnergyGainMult = 1.30,
		SkillDmgMult = 1.20,
		TeamSyncMult = 1.30,
		RadiusMult = 1.10,
		CritChance = 0.25,
		BonusText = "Boss/Block +50% · Skill +20% · Energy/Fusion +30% · Crit 25%",
	},
}

local ballStylesById = {}
for _, style in ipairs(ballStyles) do
	ballStylesById[style.Id] = style
end

GameConfig.GachaPool = {
	ROLL_COST = 100,
	DUPLICATE_REFUND = 15,
	StarterId = "SpiralOrb",
	BallStyles = ballStyles,
	ById = ballStylesById,
}

-- Stands in wherever some hero has to be shown. Nobody is given it: the first hero comes from the first, free summon.
GameConfig.STARTER_HERO = "TriplePirate"

local Roster = require(script.Parent:WaitForChild("Roster"))
local heroes = Roster.Heroes

local heroById = {}
for _, hero in ipairs(heroes) do
	heroById[hero.Id] = hero
end

GameConfig.Heroes = heroes
GameConfig.HeroById = heroById
-- Six rarities, weakest first. Colours are shared by the shop, the capsule and the hero pages.
GameConfig.Rarities = {
	{ Id = "Common", Color = Color3.fromHex("4AA8FF"), Kanji = "並" }, -- blue
	{ Id = "Rare", Color = Color3.fromHex("46D67A"), Kanji = "稀" }, -- green
	{ Id = "Epic", Color = Color3.fromHex("B04BFF"), Kanji = "極" }, -- purple
	{ Id = "Legendary", Color = Color3.fromHex("FFC62E"), Kanji = "伝" }, -- gold
	{ Id = "Mythic", Color = Color3.fromHex("FF3B4E"), Kanji = "神" }, -- red
	{ Id = "Prism", Color = Color3.fromHex("FF8CF0"), Kanji = "虹", Rainbow = true },
}
GameConfig.RarityRank = {}
for i, r in ipairs(GameConfig.Rarities) do
	GameConfig.RarityRank[r.Id] = i
end

GameConfig.HeroBanner = {
	ROLL_COST = 150, -- a hero they already have becomes a copy to awaken them with, see Shared/Awakening
	Crews = Roster.Crews,
	CrewById = Roster.CrewById,
}

-- The newest hero gets the event banner. Naming the next one here is all it takes: the previous hero
-- then drops from the standard banner like everybody else.
local EVENT_HERO = "CurseTyrant"

-- Turns tier chances (percent, adding up to 100) into the exact chance of every hero. The server rolls on
-- this very list and the shop prints it, so the odds on screen are always the real ones.
local function odds(tiers: { [string]: number }, featured: string?, featuredChance: number?)
	local list = {}
	for _, tier in ipairs(GameConfig.Rarities) do
		local members = {}
		for _, h in ipairs(Roster.Heroes) do
			if h.Rarity == tier.Id and h.Id ~= EVENT_HERO then
				table.insert(members, h)
			end
		end
		for _, h in ipairs(members) do
			table.insert(list, { Hero = h, Chance = (tiers[tier.Id] or 0) / #members })
		end
	end
	if featured then
		table.insert(list, { Hero = heroById[featured], Chance = featuredChance or 0 })
	end
	return list
end
GameConfig.Banners = {
	{
		Id = "Event", Name = "Featured", Featured = EVENT_HERO, Pity = 120, PityText = "Guaranteed",
		Odds = odds({ Common = 55.0, Rare = 32.0, Epic = 10.0, Legendary = 2.0, Mythic = 0.5, Prism = 0.1 }, EVENT_HERO, 0.4),
	},
	{
		Id = "Standard", Name = "Standard", Pity = 40, PityRank = 4, PityText = "Guaranteed Legendary+",
		Odds = odds({ Common = 55.0, Rare = 32.0, Epic = 10.0, Legendary = 2.2, Mythic = 0.65, Prism = 0.15 }),
	},
}
GameConfig.BannerById = {}
for _, b in ipairs(GameConfig.Banners) do
	GameConfig.BannerById[b.Id] = b
end

return GameConfig
