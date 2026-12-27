--!strict
-- Hero awakening (docs/AWAKENING_DESIGN.md): what every level costs and gives. Pure data and small helpers, read by the
-- server (saves, match) and the client (pages, practice street). A new wave = its heroes in HEROES and WAVE raised.
-- Rarities are never written here: they always come from the roster.
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

export type Level = { Kind: string, Title: string, Desc: string, Dmg: number?, Mods: { [string]: any }? }
export type HeroSpec = { Wave: number, A0: number?, Base: { [string]: any }?, Color: Color3, Core: Color3, Style: string, Levels: { Level } }

local Awakening = {}

Awakening.WAVE = 5
Awakening.MAX_LEVEL = 6

-- copies needed for A1 .. A6. Copies (and shards) are the whole price: no coins, no Robux
Awakening.Costs = {
	Common = { 2, 2, 4, 4, 6, 6 },
	Rare = { 2, 2, 2, 4, 4, 6 },
	Epic = { 1, 1, 1, 2, 2, 2 },
	Legendary = { 1, 1, 1, 1, 2, 2 },
	Mythic = { 1, 1, 1, 1, 1, 2 },
	Prism = { 1, 1, 1, 1, 1, 1 },
} :: { [string]: { number } }
Awakening.ShardValue = { Common = 1, Rare = 2, Epic = 3, Legendary = 5, Mythic = 8, Prism = 12 } :: { [string]: number }
-- skill damage only, and only for heroes whose wave is out
Awakening.A0Nerf = { Common = -0.05, Rare = -0.06, Epic = -0.07, Legendary = -0.08, Mythic = -0.08, Prism = -0.10 } :: { [string]: number }
Awakening.MAXED_COIN_REFUND = 10 -- a copy of a finished hero, when nobody of that rarity or below is left to awaken
Awakening.FUSION_PER_LEVEL = 0.015

local hex = Color3.fromHex
local function stat(title: string, desc: string, dmg: number, mods: { [string]: any }?): Level
	return { Kind = "Stat", Title = title, Desc = desc, Dmg = dmg, Mods = mods }
end
local function ability(title: string, desc: string, mods: { [string]: any }): Level
	return { Kind = "Ability", Title = title, Desc = desc, Mods = mods }
end
local function awakened(title: string, desc: string, mods: { [string]: any }): Level
	return { Kind = "Awakened", Title = title, Desc = desc, Mods = mods }
end

-- Dmg is the total so far, not a step (A3 "+10%" already holds A1's 5%). Mods of a later level replace earlier ones.
-- Color / Core / Style: the aura of A6, drawn by Client/AwakeningFX.
Awakening.Heroes = {
	FlameChef = {
		Wave = 1, Color = hex("3D4FE0"), Core = hex("EEF1FF"), Style = "flame",
		Levels = {
			stat("DMG +5% · Wider Q", "Total Skill DMG +5% · Q width 2.4 → 2.8", 0.05, { KickWidth = 2.8 }),
			ability("E +2 Bursts", "E spin bursts 7 → 9", { SpinBursts = 9 }),
			stat("DMG +10% · Bigger E", "Total Skill DMG +10% · E radius 5 → 5.8", 0.10, { SpinRadius = 5.8 }),
			ability("R +1 Fire Pillar", "R firestorm pillars 5 → 6", { Pillars = 6 }),
			stat("DMG +15% · Bigger R", "Total Skill DMG +15% · R pillar radius +1", 0.15, { PillarRadius = 1 }),
			awakened("Cobalt Flame", "Blocks hit by Q/E/R burn for 2s (1 DMG/s)", { BlockBurn = 2, FxColor = hex("3D4FE0"), FxCore = hex("EEF1FF") }),
		},
	},
	PinkBrawler = {
		Wave = 1, Color = hex("B3122B"), Core = hex("12060C"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 6 → 6.5s", 0.05, { EchoTime = 6.5 }),
			ability("E +1 Hit", "E combo hits 4 → 5", { ComboHits = 5 }),
			stat("DMG +10% · Stronger Q", "Total Skill DMG +10% · Q form DMG ×1.4 → ×1.5", 0.10, { EchoMult = 1.5 }),
			ability("Echo Splash +1", "Q echo punches splash to 1 adjacent block", { EchoSplash = 1 }),
			stat("DMG +15% · Bigger R", "Total Skill DMG +15% · R blast radius 13 → 15", 0.15, { StrikeRadius = 15 }),
			awakened("Perfected Dark Spark", "During Q, every 4th punch triggers a Dark Spark for ×2.5 DMG", { FlashEvery = 4, FlashMult = 2.5 }),
		},
	},
	BlazingBrother = {
		Wave = 1, Color = hex("F2541B"), Core = hex("FFF6E4"), Style = "flame",
		Levels = {
			stat("DMG +5% · Bigger Q", "Total Skill DMG +5% · Q blast radius 8 → 9", 0.05, { FistRadius = 9 }),
			ability("E +2 Flame Bolts", "E flame bolts 8 → 10", { Bullets = 10 }),
			stat("DMG +10% · Longer E", "Total Skill DMG +10% · E bolt duration 5 → 6s", 0.10, { BulletTime = 6 }),
			ability("R +1 Burn Tick", "R afterburn ticks 3 → 4", { SunBurns = 4 }),
			stat("DMG +15% · Wider R", "Total Skill DMG +15% · R outer radius 30 → 33", 0.15, { SunOuter = 33 }),
			awakened("Second Sun", "R leaves a mini sun at center for 4s, burning in radius 8 for 1 DMG/s", { SecondSun = 4, SecondSunRadius = 8 }),
		},
	},
	GreenHeir = {
		Wave = 1, Color = hex("1FBF6B"), Core = hex("E9FFF1"), Style = "spark",
		Levels = {
			stat("DMG +5% · Bigger Q", "Total Skill DMG +5% · Q blast radius 9 → 10", 0.05, { TendrilRadius = 10 }),
			ability("Q Pulls +2 Blocks", "Q pulls 7 → 9 blocks", { TendrilPull = 9 }),
			stat("DMG +10% · Wider E", "Total Skill DMG +10% · Each E flick +0.5 width", 0.10, { FlickWiden = 0.5 }),
			ability("E +1 Flick", "E finger flicks 3 → 4", { Flicks = 4 }),
			stat("DMG +15% · Wider R", "Total Skill DMG +15% · R gale width 9 → 10.5", 0.15, { GaleWidth = 10.5 }),
			awakened("100% Full Power", "After R, ball enters Full-Power state for 3s (×1.5 DMG)", { FullPowerTime = 3, FullPowerMult = 1.5 }),
		},
	},
	MaskedNinja = {
		Wave = 1, Color = hex("2E9BE6"), Core = hex("F2FBFF"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 2.5 → 2.8s", 0.05, { DashTime = 2.8 }),
			ability("Q +1 Strike", "Q strikes 3 → 4 times", { DashHits = 4 }),
			stat("DMG +11% · Stronger E Pull", "Total Skill DMG +11% · E pulls 9 → 11 blocks", 0.11, { VoidPull = 11 }),
			ability("R +2 Shurikens", "R shurikens 8 → 10", { Shuriken = 10 }),
			stat("DMG +16% · Bigger R", "Total Skill DMG +16% · R radius 6 → 7", 0.16, { ShurikenRadius = 7 }),
			awakened("Lightning Warp", "When Q ends, ball warps in front of the boss for 1 bonus strike", { WarpStrike = true }),
		},
	},
	HauntedSwordsman = {
		-- the design gives him -8% of his own, whatever tier he stands in
		Wave = 1, A0 = -0.08, Color = hex("8A5BD6"), Core = hex("E4E8F2"), Style = "spirit",
		Base = { DomainFirst = 4, DomainCap = 6, DomainMax = 10, DomainTime = 20, SwordGap = 0.6, SwordQueue = 3 },
		Levels = {
			stat("DMG +5% · Longer E", "Total Skill DMG +5% · E domain 20 → 22s", 0.05, { DomainTime = 22 }),
			ability("+2 Starting Swords", "E starting swords 4 → 6", { DomainFirst = 6 }),
			stat("DMG +11% · Faster Casts", "Total Skill DMG +11% · Sword skill gap 0.6 → 0.5s", 0.11, { SwordGap = 0.5 }),
			ability("+2 Max Swords", "E max swords 6 → 8 (team 12) · queue 3 → 4 skills", { DomainCap = 8, DomainMax = 12, SwordQueue = 4 }),
			stat("DMG +16% · Longer E", "Total Skill DMG +16% · E domain 22 → 25s", 0.16, { DomainTime = 25 }),
			awakened("Awakened Cursed Ring", "E starts with 8 swords, max 10 (team 14) · Q copies 2 skills back-to-back (2nd at 60% power)", { DomainFirst = 8, DomainCap = 10, DomainMax = 14, SecondCopy = 0.6 }),
		},
	},
	---------------------------------------------------------------- wave 2: Sea Rovers and Leaf Village
	RubberCaptain = {
		Wave = 2, Color = hex("FFD765"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q/E", "Total Skill DMG +5% · Q and E forms last +0.5s", 0.05, { FormTime = 0.5 }),
			ability("Q +2 Punches", "Q punch chain 9 → 11 hits", { PunchHits = 11 }),
			stat("DMG +11% · Bigger E", "Total Skill DMG +11% · E size ×2.4 → ×2.55", 0.11, { GiantSize = 2.55 }),
			ability("E Shockwave +30%", "Giant Form shockwave is 30% wider and knocks back surviving blocks", { GiantShock = 1.3 }),
			stat("DMG +16% · Bigger R", "Total Skill DMG +16% · R radius 20 → 23", 0.16, { SkyRadius = 23 }),
			awakened("Awakened Laugh Form", "After R, ball stays Giant for 3s; every block hit emits a radius-6 shockwave", { LaughTime = 3, LaughShock = 6 }),
		},
	},
	TriplePirate = {
		Wave = 2, Color = hex("A6F5B8"), Core = hex("F1FFF4"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 2.5 → 2.8s", 0.05, { SlashTime = 2.8 }),
			ability("Q +1 Slash", "Q slashes 3 → 4 targets", { SlashHits = 4 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E cyclone radius 6 → 7", 0.11, { CycloneRadius = 7 }),
			ability("R +2 Blade Clones", "R blade clones 6 → 8", { BladeClones = 8 }),
			stat("DMG +16% · Longer R", "Total Skill DMG +16% · R clone duration 4.5 → 5s", 0.16, { BladeTime = 5 }),
			awakened("Awakened Nine-Blade", "After R ends, 3 shadow blades slash the densest block cluster for 3 DMG each", { ShadowBlades = 3 }),
		},
	},
	SpottedSurgeon = { -- Q and E only help the team: his damage is R
		Wave = 2, Color = hex("B9A6F0"), Core = hex("5FE0A8"), Style = "spirit",
		Levels = {
			stat("R DMG +6% · Longer Cleanse", "Total Skill DMG +6% · Q team stun immunity 2 → 2.5s", 0.06, { CleanseTime = 2.5 }),
			ability("Faster Q · More Energy", "Q swapped ball speed ×1.25 → ×1.35 · Energy refund 10 → 14", { SwapSpeed = 1.35, SwapEnergy = 14 }),
			stat("R DMG +12% · Longer E", "Total Skill DMG +12% · E dome 8.5 → 9.5s", 0.12, { DomeTime = 9.5 }),
			ability("E +1 Bounce · Faster Heal", "E dome rebounds 4 → 5 · Heal gauge fills 15% faster", { DomeBounces = 5, HealGain = 1.15 }),
			stat("R DMG +18% · Faster Heart CD", "Total Skill DMG +18% · Heart heal cooldown 30 → 24s", 0.18, { HealCooldown = 24 }),
			awakened("Unbreakable Operating Room", "When E heals +1 Heart, whole team gains +20 Energy and 3s stun immunity", { HealEnergy = 20, HealImmune = 3 }),
		},
	},
	CrimsonCaptain = {
		Wave = 2, Color = hex("C4202A"), Core = hex("FFE3DC"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { PressureTime = 5.5 }),
			ability("E 3rd Slash Wave", "E adds a center slash wave dealing 2 DMG", { CenterWave = 2 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E wave width 3 → 3.5", 0.11, { WaveWidth = 3.5 }),
			ability("Stronger R Boss Bonus", "R bonus when slash crosses boss ×1.2 → ×1.35", { LineBonus = 1.35 }),
			stat("DMG +16% · Longer Q", "Total Skill DMG +16% · Q duration 5.5 → 6.5s", 0.16, { PressureTime = 6.5 }),
			awakened("Sovereign's Pressure", "During Q, boss takes +10% DMG from all players", { PressureVuln = 0.1 }),
		},
	},
	CrimsonAvenger = {
		Wave = 2, Color = hex("D8202E"), Core = hex("1C0A14"), Style = "flame",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("Q +2 Chain Targets", "Q chain lightning 10 → 12 blocks", { ChainBlocks = 12 }),
			stat("DMG +11% · Longer E Burn", "Total Skill DMG +11% · E burn 6 → 7 ticks", 0.11, { BurnTicks = 7 }),
			ability("E +2 Burn Targets", "E burns 9 → 11 blocks", { BurnBlocks = 11 }),
			stat("DMG +16% · Wider R", "Total Skill DMG +16% · R width 4.4 → 5.2", 0.16, { ArrowWidth = 5.2 }),
			awakened("Black Flame Gaze", "Blocks hit by Q or E take +20% DMG from all sources for 3s", { BlackEye = 3, BlackEyeMult = 1.2 }),
		},
	},
	FoxRascal = {
		Wave = 2, Color = hex("FF9A1F"), Core = hex("FFE9A8"), Style = "flame",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q clones last 7 → 7.5s", 0.05, { CloneTime = 7.5 }),
			ability("Q +2 Clones", "Q mirror clones 8 → 10", { Clones = 10 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E outer radius 13 → 15", 0.11, { SpiralWiden = 2 }),
			ability("Bigger R Blast", "R boss blast radius 14 → 17", { FoxBlast = 17 }),
			stat("DMG +16% · Longer Q", "Total Skill DMG +16% · Q clones last 7.5 → 8.5s", 0.16, { CloneTime = 8.5 }),
			awakened("Nine-Tailed Manifestation", "Expiring Q clones charge into the boss for 8 DMG each", { CloneRush = 8 }),
		},
	},
	CrimsonMoon = {
		Wave = 2, Color = hex("D92B3A"), Core = hex("FFD9C9"), Style = "spirit",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("E Fox +2 Slashes", "E Armored Nine-Tailed Fox slashes 8 → 10 times", { SerpentParts = 10 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E fox slash radius 4.6 → 5.4", 0.11, { SerpentRadius = 5.4 }),
			ability("R Split Meteor", "R 2nd meteor splits into 2 flanking the boss (same total boss DMG)", { SplitMeteor = 9 }),
			stat("DMG +16% · Bigger R", "Total Skill DMG +16% · R radius 14 → 16", 0.16, { MeteorRadius = 16 }),
			awakened("Blood Moon", "After R, 3 mini meteors rain on remaining block clusters (radius 6, 3 DMG)", { MiniMeteors = 3 }),
		},
	},
	---------------------------------------------------------------- wave 3: Curse Wardens and Hero Academy
	BlindfoldMage = {
		Wave = 3, Color = hex("2E8BFF"), Core = hex("FF3347"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 3.4 → 3.9s", 0.05, { VortexTime = 3.9 }),
			ability("Q +1 Boss Crush", "Q crushes boss 5 → 6 times", { VortexCrush = 6 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E blast radius 18 → 20", 0.11, { PushRadius = 20 }),
			ability("Wider R Erasure", "R erasure beam width 10 → 12", { ErasureWidth = 12 }),
			stat("DMG +16% · Bigger Q", "Total Skill DMG +16% · Q radius 16 → 18", 0.16, { VortexRadius = 18 }),
			awakened("Limitless", "Using E within 6s of Q collides Azure & Crimson at midpoint for a radius-12 blast (4 DMG)", { Limitless = 6, LimitlessRadius = 12, LimitlessDmg = 4 }),
		},
	},
	ShadowSummoner = {
		Wave = 3, Color = hex("7A4BD6"), Core = hex("1C1030"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Bigger Q", "Total Skill DMG +5% · Q radius 3.6 → 4.2", 0.05, { WolfRadius = 4.2 }),
			ability("Q Wolves +1 Step", "Q wolves stride 5 → 6 steps each", { WolfSteps = 6 }),
			stat("DMG +10% · Bigger E", "Total Skill DMG +10% · E radius 5 → 5.8", 0.10, { BirdRadius = 5.8 }),
			ability("R +2 Wheel Turns", "R wheel turns 8 → 10 (same total boss DMG)", { WheelTurns = 10 }),
			stat("DMG +15% · Bigger R", "Total Skill DMG +15% · R final turn radius +2", 0.15, { WheelLast = 2 }),
			awakened("Third Shadow Beast", "Q summons a 3rd shadow wolf that charges straight up center lane", { ThirdBeast = true }),
		},
	},
	CurseTyrant = {
		Wave = 3, Color = hex("D3142C"), Core = hex("1A060C"), Style = "spark",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("Q Second Cross-Cut", "Q adds a 2nd cross-cut at 60% of the way to the boss", { SecondCross = 0.6 }),
			stat("DMG +11% · Bigger E", "Total Skill DMG +11% · E blast radius 15 → 17", 0.11, { ArrowBlast = 17 }),
			ability("R +4 Lane Slashes", "R lane slashes 14 → 18 (same total boss DMG)", { ShrineMarch = 18 }),
			stat("DMG +16% · Wider R", "Total Skill DMG +16% · R slash width 1.2 → 1.5", 0.16, { ShrineWidth = 1.5 }),
			awakened("Full Cursed Shrine", "After R ends, unleashes 6 follow-up slashes on remaining blocks (2 DMG each)", { ShrineAfter = 6 }),
		},
	},
	PolearmFighter = {
		Wave = 3, Color = hex("C24A30"), Core = hex("F2E3D6"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 2.5 → 3s", 0.05, { StaffTime = 3 }),
			ability("Q Impact Shockwave", "Q emits a radius-4 shockwave (1 DMG) on first block hit", { StaffShock = 4 }),
			stat("DMG +10% · Longer R", "Total Skill DMG +10% · R duration 5 → 5.5s", 0.10, { DanceTime = 5.5 }),
			ability("E +1 Cleaved Row", "E cleaves the 2nd densest row as well for 2 DMG", { SecondRow = 2 }),
			stat("DMG +15% · Stronger R", "Total Skill DMG +15% · R DMG ×1.5 → ×1.65", 0.15, { DanceMult = 1.65 }),
			awakened("Three-Weapon Awakening", "During R, every wall bounce fires a blade at the nearest block for 2 DMG", { WallBlades = 2 }),
		},
	},
	BlastHothead = {
		Wave = 3, Color = hex("FF7A1C"), Core = hex("2A1D18"), Style = "flame",
		Levels = {
			stat("DMG +5% · Wider Q", "Total Skill DMG +5% · Q width 1.8 → 2.2", 0.05, { PierceWidth = 2.2 }),
			ability("Q +2 Mini Blasts", "Q mid-flight blasts 4 → 6", { PierceBursts = 6 }),
			stat("DMG +10% · Bigger E", "Total Skill DMG +10% · E radius 11 → 12.5", 0.10, { GrenadeRadius = 12.5 }),
			ability("E +1 Blast Point", "E blasts 2 → 3 points (3rd hits mid-lane)", { MidGrenade = 0.55 }),
			stat("DMG +15% · Bigger R", "Total Skill DMG +15% · R main blast radius 15 → 17", 0.15, { DiveRadius = 17 }),
			awakened("Chain Detonation", "Blocks shattered by Q/E/R explode in radius 3 for 1 DMG (does not chain)", { ChainBurst = 3 }),
		},
	},
	FrostfireProdigy = {
		Wave = 3, Color = hex("63D2FF"), Core = hex("FF7A2A"), Style = "flame",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("Q Freezes +4 Blocks", "Q freezes 16 → 20 blocks", { IceBlocks = 20 }),
			stat("DMG +10% · Stronger E", "Total Skill DMG +10% · E frozen-block DMG 5 → 6", 0.10, { HeatDmg = 6 }),
			ability("R Freezes All Blocks", "R freezes 24 blocks → entire arena", { FreezeAll = true }),
			stat("DMG +15% · Bigger R", "Total Skill DMG +15% · R blast radius 13 → 15", 0.15, { FlashRadius = 15 }),
			awakened("Dual-Pole Convergence", "Blocks ignited by E or R burst with frost (radius 4, 1 DMG) and freeze nearby blocks", { FrostBurst = 4 }),
		},
	},
	GoldenChampion = {
		Wave = 3, Color = hex("FFC21A"), Core = hex("FFF8DC"), Style = "spark",
		Levels = {
			stat("DMG +5% · Wider Q", "Total Skill DMG +5% · Q gale width 6 → 7", 0.05, { GustWidth = 7 }),
			ability("Bigger E Blast", "E post-chop blast radius 8 → 10", { ChopBlast = 10 }),
			stat("DMG +11% · Wider E", "Total Skill DMG +11% · E chop width 2.4 → 2.8", 0.11, { ChopWidth = 2.8 }),
			ability("Bigger R Shockwave", "R post-punch shockwave radius 14 → 17", { SmashRadius = 17 }),
			stat("DMG +16% · Wider R", "Total Skill DMG +16% · R gale width 12 → 14", 0.16, { SmashWidth = 14 }),
			awakened("Final Smile", "R restores +15 Energy to everyone on the team", { SmileEnergy = 15 }),
		},
	},
	---------------------------------------------------------------- wave 4: Blade Corps, Orb Seekers, Grimoire Knights, Phantom Brawlers
	CheckeredBlade = {
		Wave = 4, Color = hex("D9772B"), Core = hex("FFE3A0"), Style = "flame",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { WaterTime = 5.5 }),
			ability("E +1 Fire Ring", "E max fire rings 4 → 5", { SunRings = 5 }),
			stat("DMG +11% · Longer E", "Total Skill DMG +11% · E fire ring lasts 3 → 3.5s", 0.11, { SunRingTime = 3.5 }),
			ability("Bigger E Rings", "E fire ring radius 4.5 → 5.5", { SunRingRadius = 5.5 }),
			stat("DMG +16% · Longer R", "Total Skill DMG +16% · R duration 4.5 → 5s", 0.16, { WyrmTime = 5 }),
			awakened("Sunfire Waltz", "During R, every half-loop of the figure-eight leaves 1 E-style fire ring", { SunDance = true }),
		},
	},
	SleepyThunder = {
		Wave = 4, Color = hex("FFD21F"), Core = hex("FFFBD6"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q Dash", "Total Skill DMG +5% · Q dash range 22 → 25", 0.05, { DashRange = 25 }),
			ability("E +1 Dash", "E dashes 6 → 7 times", { Dashes = 7 }),
			stat("DMG +10% · Longer E Dash", "Total Skill DMG +10% · E dash length 14 → 16 each", 0.10, { DashLength = 16 }),
			ability("R +1 Boss Hit", "R max boss hits 3 → 4 (4th deals 35% DMG)", { WyrmHits = 4 }),
			stat("DMG +15% · Longer R", "Total Skill DMG +15% · R duration 3.5 → 4s", 0.15, { WyrmTime = 4 }),
			awakened("Thunder God Bolt", "At the end of Q's dash, lightning strikes the 2 nearest blocks for 3 DMG each", { Thunderbolts = 2 }),
		},
	},
	OrangeFighter = {
		Wave = 4, Color = hex("E01436"), Core = hex("FFD0C4"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { SurgeTime = 5.5 }),
			ability("Wider E Blast", "E blink blast radius 5 → 7", { BlinkRadius = 7 }),
			stat("DMG +11% · Stronger Q", "Total Skill DMG +11% · Q form DMG ×1.5 → ×1.65", 0.11, { SurgeMult = 1.65 }),
			ability("Wider R Orb", "R orb swath width 16 → 19", { OrbWidth = 19 }),
			stat("DMG +16% · Stronger R Team Buff", "Total Skill DMG +16% · R max team bonus ×1.3 → ×1.4", 0.16, { WishMax = 1.4 }),
			awakened("Crimson God Power", "During Q form, the ball pierces straight through blocks", { GodPierce = true }),
		},
	},
	RoyalPrince = {
		Wave = 4, Color = hex("8E3BFF"), Core = hex("FFD94A"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer E", "Total Skill DMG +5% · E mines last 8 → 9s", 0.05, { MineTime = 9 }),
			ability("E +1 Energy Mine", "E mines 3 → 4 (all can chain-detonate)", { Mines = 4 }),
			stat("DMG +10% · Bigger E", "Total Skill DMG +10% · E mine blast radius 7 → 8", 0.10, { MineBlast = 8 }),
			ability("Bigger Q Cross Blast", "Q cross-point blast radius 6 → 8", { CrossBlast = 8 }),
			stat("DMG +15% · Wider R", "Total Skill DMG +15% · R beam width 14 → 16", 0.15, { BeamWidth = 16 }),
			awakened("Royal Beam", "After R's golden beam, a width-8 violet beam fires down the same line (+15% boss DMG)", { VioletBeam = 8, VioletShare = 0.15 }),
		},
	},
	AntiMagicBoy = {
		Wave = 4, Color = hex("E3192F"), Core = hex("150E16"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { BladeTime = 5.5 }),
			ability("E +1 Deflect", "E max deflections 3 → 4", { Reflects = 4 }),
			stat("DMG +10% · Longer E", "Total Skill DMG +10% · E duration 5 → 6s", 0.10, { ReflectTime = 6 }),
			ability("Longer E Reach", "E deflect radius 8 → 10", { ReflectRadius = 10 }),
			stat("DMG +15% · Wider R", "Total Skill DMG +15% · R charge width 6 → 7", 0.15, { ChargeWidth = 7 }),
			awakened("Magic-Slayer Blade", "R cuts remaining Rune Shield by 50% → 70% and shatters hit Rune Stones instantly", { RuneCut = 0.7 }),
		},
	},
	WindProdigy = {
		Wave = 4, Color = hex("7FF0BE"), Core = hex("F6FFFA"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Longer R", "Total Skill DMG +5% · R arrow trail lasts 2.4 → 2.7s", 0.05, { FollowTime = 2.7 }),
			ability("Wider Q Orbit", "Q tornado orbit radius 8 → 9.5", { OrbitRadius = 9.5 }),
			stat("DMG +10% · Longer E", "Total Skill DMG +10% · E wind barrier lasts 13 → 16s", 0.10, { GuardTime = 16 }),
			ability("E +1 Ball Save", "E saves 1 → 2 falling balls per cast (one per drop)", { GuardSaves = 2 }),
			stat("DMG +15% · Lower E Cost", "Total Skill DMG +15% · E Energy cost 75 → 68", 0.15, { CostE = 68 }),
			awakened("Guardian Wind Spirit", "Balls saved by E's wind barrier gain ×1.3 speed for 2s", { GuardSpeed = 1.3, GuardSpeedTime = 2 }),
		},
	},
	StarDelinquent = {
		Wave = 4, Color = hex("C9FFF6"), Core = hex("10202B"), Style = "spark",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("Q +2 Punches", "Q rush punches 8 → 10", { RushHits = 10 }),
			stat("DMG +11% · Longer Q Reach", "Total Skill DMG +11% · Q target reach 8 → 9.5", 0.11, { RushReach = 9.5 }),
			ability("Longer R Time Stop", "R time stop 3 → 3.5s", { StopTime = 3.5 }),
			stat("DMG +16% · Wider E", "Total Skill DMG +16% · E finger shot width 1.8 → 2.4", 0.16, { FingerWidth = 2.4 }),
			awakened("Frozen Moment", "When R's time stop ends, stored punches land all at once for +15% boss DMG", { StoredFists = 0.15 }),
		},
	},
	GoldenNightLord = {
		Wave = 4, Color = hex("FFCB2E"), Core = hex("7D45D6"), Style = "spark",
		Levels = {
			stat("DMG +5%", "Total Skill DMG +5%", 0.05),
			ability("Q +2 Knives", "Q throws 5 → 7 knives", { Knives = 7 }),
			stat("DMG +10% · Stronger E", "Total Skill DMG +10% · E punch DMG 3 → 4", 0.10, { BarrageDmg = 4 }),
			ability("R +3 Frozen Knives", "R floating knives 12 → 15", { FrozenKnives = 15 }),
			stat("DMG +15% · Longer R Stop", "Total Skill DMG +15% · R time stop 2.5 → 3s", 0.15, { StopTime = 3 }),
			awakened("World Stands Still", "R knives with no block target launch straight into the boss for 10 DMG each", { SpareKnife = 10 }),
		},
	},
	---------------------------------------------------------------- wave 5: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers
	OrangeReaper = {
		Wave = 5, Color = hex("2B49C8"), Core = hex("E5243F"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Wider Q", "Total Skill DMG +5% · Q wave width 5 → 6", 0.05, { WaveWidth = 6 }),
			ability("E +1 Blink", "E blinks 3 → 4 times", { Blinks = 4 }),
			stat("DMG +11% · Longer E Blink", "Total Skill DMG +11% · E blink distance 9 → 10", 0.11, { BlinkStep = 10 }),
			ability("Wider R Eclipse", "R eclipse wave width 9 → 11", { EclipseWidth = 11 }),
			stat("DMG +16% · Stronger Q", "Total Skill DMG +16% · Q wave DMG 3 → 4", 0.16, { WaveDmg = 4 }),
			awakened("Black Moon Eclipse", "After R, 2 mini crescent waves split left & right from the endpoint (width 4, 3 DMG)", { TwinCrescents = 4 }),
		},
	},
	SnowMaiden = {
		Wave = 5, Color = hex("8FD8FF"), Core = hex("FFFFFF"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Longer Q Brittle", "Total Skill DMG +5% · Q brittle lasts 6 → 7s", 0.05, { RingBrittle = 7 }),
			ability("Wider Q Ring", "Q frost ring radius 9 → 11", { RingRadius = 11 }),
			stat("DMG +10% · Longer E Brittle", "Total Skill DMG +10% · E brittle lasts 6 → 7s", 0.10, { WaveBrittle = 7 }),
			ability("Wider E Wave", "E glacier wave width 4 → 5", { WaveWidth = 5 }),
			stat("DMG +15% · Longer R Brittle", "Total Skill DMG +15% · R brittle lasts 8 → 9s", 0.15, { FieldBrittle = 9 }),
			awakened("Absolute Zero Dance", "Blocks made brittle by her skills take ×1.5 → ×1.75 DMG", { BrittleMult = 1.75 }),
		},
	},
	SpinningCaptain = {
		Wave = 5, Color = hex("AEBBCB"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer E", "Total Skill DMG +5% · E duration 5 → 5.5s", 0.05, { SpinTime = 5.5 }),
			ability("Longer Q Grapple", "Q max grapple slingshot 1.2 → 1.6s", { HookTime = 1.6 }),
			stat("DMG +11% · Stronger E", "Total Skill DMG +11% · E DMG ×1.4 → ×1.55", 0.11, { SpinMult = 1.55 }),
			ability("Stronger R Boss Slice", "R boss slice while spinning 10% → 12% per hit", { BossSlice = 0.12 }),
			stat("DMG +16% · Longer R", "Total Skill DMG +16% · R duration 4.5 → 5s", 0.16, { BarrageTime = 5 }),
			awakened("Twin Whirling Blades", "During E & R, shadow blades orbit the ball grazing blocks in radius 4 for 1 DMG every 0.5s", { TwinBlades = 4 }),
		},
	},
	WallBreaker = {
		Wave = 5, Color = hex("FFC93A"), Core = hex("FFF6DC"), Style = "flame",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { GiantTime = 5.5 }),
			ability("E Cracks +1 Block", "E cracks spread 3 → 4 blocks per side", { CrackSpread = 4 }),
			stat("DMG +11% · Longer E", "Total Skill DMG +11% · E duration 6 → 7s", 0.11, { HardenTime = 7 }),
			ability("R Colossi +1 Step", "R colossi take 4 → 5 steps each (same total boss DMG)", { ColossusSteps = 5 }),
			stat("DMG +16% · Bigger Q", "Total Skill DMG +16% · Q size ×1.35 → ×1.45", 0.16, { GiantSize = 1.45 }),
			awakened("Wall-Shattering Roar", "R adds a 4th colossus down center lane covering gaps (same total boss DMG split across 4)", { FourthColossus = true }),
		},
	},
	SpikyAngler = {
		Wave = 5, Color = hex("5CC94A"), Core = hex("FFE27A"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 2 → 2.5s", 0.05, { RockTime = 2.5 }),
			ability("Longer E Scissors", "E scissor slash length 18 → 22", { ScissorsLength = 22 }),
			stat("DMG +10% · Stronger Q", "Total Skill DMG +10% · Q DMG ×1.6 → ×1.75", 0.10, { RockMult = 1.75 }),
			ability("Wider R Blast", "R lane width 8 → 10", { PaperWidth = 10 }),
			stat("DMG +15% · Bigger R Blast", "Total Skill DMG +15% · R blast radius 14 → 16", 0.15, { PaperBlast = 16 }),
			awakened("Full Fist Game", "After casting Q, E, and R in a match (any order), next skill wins the game for +25% DMG, then resets", { WinGame = 1.25 }),
		},
	},
	SilverAssassin = {
		Wave = 5, Color = hex("A77BFF"), Core = hex("EEF2FF"), Style = "spark",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 5 → 5.5s", 0.05, { ClawTime = 5.5 }),
			ability("Q Chain Claws", "Q adjacent claw cleave chains 1 extra hop for 1 DMG", { ClawChain = 1 }),
			stat("DMG +10% · Longer E", "Total Skill DMG +10% · E duration 4.5 → 5s", 0.10, { ReflexTime = 5 }),
			ability("Faster R Zigzag", "R locks onto next block every 0.35 → 0.28s", { RushGap = 0.28 }),
			stat("DMG +15% · Longer R", "Total Skill DMG +15% · R duration 4 → 4.5s", 0.15, { RushTime = 4.5 }),
			awakened("Assassin's Bolt", "During R, every turn strikes the passed block (or nearest surviving block) with lightning for 1 DMG", { AssassinBolt = 1 }),
		},
	},
	ShadowSovereign = {
		Wave = 5, Color = hex("6A35D9"), Core = hex("B79BFF"), Style = "spirit",
		Levels = {
			stat("DMG +5% · Longer Q", "Total Skill DMG +5% · Q duration 6 → 6.5s", 0.05, { StepTime = 6.5 }),
			ability("E +1 Shadow Soldier", "E shadow soldiers 3 → 4", { Soldiers = 4 }),
			stat("DMG +11% · Longer E", "Total Skill DMG +11% · E duration 7 → 8s", 0.11, { SoldierTime = 8 }),
			ability("R +2 Shadow Army", "R shadow army 8 → 10 soldiers (same total boss DMG)", { Army = 10 }),
			stat("DMG +16% · More Q Shadows", "Total Skill DMG +16% · Q max shadow marks 8 → 10", 0.16, { Shadows = 10 }),
			awakened("Monarch of Shadows", "Shadow soldiers from E and R detonate on reaching the boss (radius 5, 2 block DMG)", { ShadowBurst = 5 }),
		},
	},
	GoldenDancer = {
		Wave = 5, Color = hex("FFD23F"), Core = hex("FFFBE6"), Style = "spark",
		Levels = {
			stat("DMG +5% · Wider Q", "Total Skill DMG +5% · Q radius 7 → 8", 0.05, { DanceRadius = 8 }),
			ability("Faster E Team Speed", "E team move speed boost 30% → 40%", { TeamSpeed = 1.4 }),
			stat("DMG +10% · Longer E", "Total Skill DMG +10% · E duration 8 → 9s", 0.10, { SwiftTime = 9 }),
			ability("Longer R Light Trail", "R light trail lingers 1.5 → 2s", { TrailHold = 2 }),
			stat("DMG +15% · Longer R", "Total Skill DMG +15% · R duration 5 → 5.5s", 0.15, { LightTime = 5.5 }),
			awakened("Golden Light Dance", "When R's light trail fades, a perpendicular light slash mirrors it for 2 DMG", { LightCross = 2 }),
		},
	},
} :: { [string]: HeroSpec }

function Awakening.IsReleased(heroId: string): boolean
	local spec = Awakening.Heroes[heroId]
	return spec ~= nil and spec.Wave <= Awakening.WAVE and GameConfig.HeroById[heroId] ~= nil
end

local NEUTRAL: { [string]: any } = table.freeze({ SkillDmgMult = 1 })
local cache: { [string]: { [string]: any } } = {}
-- Everything a hero has at this level. Heroes of a later wave play exactly as before. Read only.
function Awakening.GetMods(heroId: string, level: number): { [string]: any }
	if not Awakening.IsReleased(heroId) then
		return NEUTRAL
	end
	local lvl = math.clamp(math.floor(tonumber(level) or 0), 0, Awakening.MAX_LEVEL)
	local key = heroId .. lvl
	if not cache[key] then
		local spec = Awakening.Heroes[heroId]
		local mods: { [string]: any } = table.clone(spec.Base or {})
		local dmg = 0
		for i = 1, lvl do
			local l = spec.Levels[i]
			dmg = l.Dmg or dmg
			for k, v in l.Mods or {} do
				mods[k] = v
			end
		end
		local nerf = spec.A0 or Awakening.A0Nerf[GameConfig.HeroById[heroId].Rarity] or 0
		mods.SkillDmgMult = math.floor((1 + nerf + dmg) * 1e4 + 0.5) / 1e4
		mods.Level, mods.Awake = lvl, lvl >= Awakening.MAX_LEVEL
		cache[key] = table.freeze(mods)
	end
	return cache[key]
end

-- The energy a skill takes from a hero of this level: the server asks here, and so does every screen that shows the price.
function Awakening.SkillCost(heroId: string, level: number, skill: any): number
	return Awakening.GetMods(heroId, level)["Cost" .. tostring(skill.Key)] or skill.Cost
end

-- What two heroes' levels add to the boss damage of their fusion: at most +9%.
function Awakening.FusionBonus(levelA: number, levelB: number): number
	local top = Awakening.MAX_LEVEL
	return 1 + Awakening.FUSION_PER_LEVEL * (math.clamp(levelA, 0, top) + math.clamp(levelB, 0, top)) * 0.5
end

-- Copies the next level takes; nil when there is none.
function Awakening.CostForNext(rarity: string, currentLevel: number): number?
	local costs = Awakening.Costs[rarity]
	return costs and costs[currentLevel + 1] or nil
end

function Awakening.CanUseShards(shardTier: number, rarity: string): boolean
	local rank = GameConfig.RarityRank[rarity]
	return rank ~= nil and shardTier >= rank
end

-- Copies from here all the way to A6.
function Awakening.CostToTop(rarity: string, currentLevel: number): number
	local n = 0
	for i = currentLevel + 1, Awakening.MAX_LEVEL do
		n += (Awakening.Costs[rarity] or {})[i] or 0
	end
	return n
end

export type Status = { Level: number, Cost: number?, Dupes: number, Shards: number, Have: number, Lack: number }
-- Where a player stands with one hero, from the profile the server sent. Shards: only what this hero may use.
function Awakening.StatusOf(profile: any, heroId: string): Status
	local hero = GameConfig.HeroById[heroId]
	local p = profile or {}
	local level = p.Awaken and p.Awaken[heroId] or 0
	local cost = Awakening.CostForNext(hero.Rarity, level)
	local dupes = p.Dupes and p.Dupes[heroId] or 0
	local shards = Awakening.CanUseShards(p.ShardTier or 0, hero.Rarity) and p.Shards or 0
	local have = dupes + shards
	return { Level = level, Cost = cost, Dupes = dupes, Shards = shards, Have = have, Lack = math.max(0, (cost or 0) - have) }
end

return Awakening
