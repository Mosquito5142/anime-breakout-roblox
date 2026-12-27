--!strict
-- The F technique: which move comes out of the heroes who joined, and what it is worth.
-- Rules only. The match side is Server/TeamFusion, the picture is Client/FusionShow.
local hex = Color3.fromHex

export type Element = "Fire" | "Lightning" | "Slash" | "Punch" | "Energy"
export type Hit = { At: number, Boss: number } -- seconds into the scene, damage to the boss
export type Move = {
	Tier: number, -- how many heroes are in it
	Id: string, -- which scene plays
	Name: string,
	Kanji: string,
	Color: Color3,
	Duration: number,
	Hits: { Hit }, -- the last one is the big one, the street breaks with it
	Blocks: number, -- damage to every block, 0 when the elements do the work
	Elements: { { Kind: Element, Hero: string, Boost: boolean } },
	Pair: FusionPair?, -- a designed pair is in it: its special lands with the last hit, see Server/FusionSpecials
	PairScale: number?, -- how much of the special: all of it for the two alone, half inside a bigger team
}
export type FusionSpecial = {
	Kind: string, -- "ArmorBreak", "Refund", "Field", "TeamBuff" or "BossDebuff"
	Icon: string, -- the seal on its card in the Codex
	Text: string, -- what it does, for the player
	Params: { [string]: number },
}
export type FusionPair = {
	A: string, B: string, -- hero ids
	Id: string,
	Name: string, -- shown in the match
	NameEn: string, NameTh: string, -- shown in the Codex
	Kanji: string,
	Color: Color3,
	Bonus: number, -- boss damage on top of PAIR_BOSS
	Desc: string, -- what the two balls do
	Special: FusionSpecial,
	Wave: number, -- released once Fusion.WAVE has come this far
	Scene: string?, -- the scene in FusionShow; without one of its own a pair plays "Duo"
}

local Fusion = {}

Fusion.WINDOW = 3.0 -- seconds the team has to join
Fusion.WAVE = 6 -- pairs of later waves do not exist yet, neither in a match nor in the Codex
Fusion.DUO_BOSS = 600 -- any two heroes
Fusion.PAIR_BOSS = 700 -- a designed pair, before its own bonus

Fusion.ElementOf = {
	BlazingBrother = "Fire", FlameChef = "Fire", BlastHothead = "Fire", FrostfireProdigy = "Fire", CrimsonMoon = "Fire",
	MaskedNinja = "Lightning", CrimsonAvenger = "Lightning", ShadowSummoner = "Lightning",
	TriplePirate = "Slash", CurseTyrant = "Slash",
	RubberCaptain = "Punch", PinkBrawler = "Punch", GreenHeir = "Punch", GoldenChampion = "Punch",
	BlindfoldMage = "Energy", FoxRascal = "Energy",
} :: { [string]: Element }

-- What the later heroes bring to a fusion. Kept apart because their own cutscenes were mixed without an
-- element's voice (see SkillShow) and should go on sounding the way they do.
Fusion.LaterElementOf = {
	CrimsonCaptain = "Slash", SpottedSurgeon = "Slash", HauntedSwordsman = "Slash", PolearmFighter = "Slash", SpinningCaptain = "Slash",
	GoldenDancer = "Slash", CheckeredBlade = "Slash", OrangeReaper = "Slash", AntiMagicBoy = "Slash",
	WallBreaker = "Punch", SpikyAngler = "Punch", StarDelinquent = "Punch", GoldenNightLord = "Punch",
	SilverAssassin = "Lightning", SleepyThunder = "Lightning",
	ShadowSovereign = "Energy", OrangeFighter = "Energy", RoyalPrince = "Energy", SnowMaiden = "Energy", WindProdigy = "Energy",
} :: { [string]: Element }
for id, element in Fusion.LaterElementOf do
	Fusion.ElementOf[id] = element
end

local KANJI: { [Element]: string } = { Fire = "炎", Lightning = "雷", Slash = "斬", Punch = "拳", Energy = "気" }
local GOLD = hex("FFD75A")

-- Pairs with a history: a scene of their own, more damage, and a special nobody has alone (docs/FUSION_DESIGN.md)
Fusion.Pairs = {
	{
		A = "RubberCaptain", B = "TriplePirate", Id = "NineSwordFist", Scene = "NineSwordFist", Wave = 1, Bonus = 120,
		Name = "Nine-Blade Fist", NameEn = "Nine-Blade Fist", NameTh = "Nine-Blade Fist", Kanji = "九刀拳", Color = hex("5CF0A0"),
		Desc = "A giant fist launches the swordsman straight ahead, nine blades spinning like a drill into the boss",
		Special = {
			Kind = "ArmorBreak", Icon = "破",
			Text = "Drills a 6-stud line shattering all blocks including Armored, and the boss takes +15% ball DMG from everyone for 6s",
			Params = { Width = 6, BossVuln = 0.15, Seconds = 6 },
		},
	},
	{
		A = "FoxRascal", B = "CrimsonAvenger", Id = "FoxSpiritArrow", Scene = "FoxSpiritArrow", Wave = 1, Bonus = 100,
		Name = "Fox Spirit Arrow", NameEn = "Fox Spirit Arrow", NameTh = "Fox Spirit Arrow", Kanji = "狐霊の矢", Color = hex("B06CFF"),
		Desc = "The fox spirit infuses the arrowhead while the avenger draws a giant bow, firing straight through the lane into the boss",
		Special = {
			Kind = "Refund", Icon = "還",
			Text = "5-stud arrow trail burns with black flames for 8s (+1 DMG to blocks inside) and restores +15 Energy to the whole team",
			Params = { Width = 5, BonusBlockDmg = 1, Seconds = 8, Energy = 15 },
		},
	},
	{
		A = "BlindfoldMage", B = "CurseTyrant", Id = "DomainClash", Scene = "DomainClash", Wave = 1, Bonus = 180,
		Name = "Domain Clash", NameEn = "Domain Clash", NameTh = "Domain Clash", Kanji = "領域衝突", Color = hex("E0489A"),
		Desc = "Two rivals unleash domains from opposite ends of the street, crushing together right where the boss stands",
		Special = {
			Kind = "Field", Icon = "域",
			Text = "18-stud clash zone at center for 6s deals 1 block DMG/s, instantly breaks Armored blocks, and slows boss attacks by 25% for 6s",
			Params = { Radius = 18, TickDmg = 1, Seconds = 6, BossSlow = 0.25 },
		},
	},
	{
		A = "GreenHeir", B = "GoldenChampion", Id = "DoubleSmash", Scene = "DoubleSmash", Wave = 1, Bonus = 80,
		Name = "Double Smash", NameEn = "Double Smash", NameTh = "Double Smash", Kanji = "双撃", Color = hex("FFD746"),
		Desc = "Mentor and successor stand side by side, throwing the same thunderous punch to sweep the whole street",
		Special = {
			Kind = "TeamBuff", Icon = "昂",
			Text = "All team balls grow +30% larger and deal +20% DMG for 8s, plus a 20-stud shockwave dealing 2 block DMG",
			Params = { SizeMult = 1.30, DmgMult = 1.20, Seconds = 8, Radius = 20, BlastDmg = 2 },
		},
	},
	-- wave 2: Sea Rovers and leaders
	{
		A = "GoldenChampion", B = "CrimsonCaptain", Id = "GoldenPressure", Scene = "GoldenPressure", Wave = 2, Bonus = 140,
		Name = "Golden Pressure Smile", NameEn = "Golden Pressure Smile", NameTh = "Golden Pressure Smile", Kanji = "黄金威圧笑", Color = hex("FFB833"),
		Desc = "Golden Smile Champion's ball slams down from above with Crimson Hair Captain's overwhelming pressure, crushing the whole arena",
		Special = {
			Kind = "BossDebuff", Icon = "威",
			Text = "Cracks every block for 8s (+1 ball DMG; Armored loses armor on first hit) and staggers the boss for 1.5s",
			Params = { BonusBlockDmg = 1, Seconds = 8, Stagger = 1.5 },
		},
	},
	{
		A = "RubberCaptain", B = "CrimsonCaptain", Id = "TwinCaptains", Scene = "TwinCaptains", Wave = 2, Bonus = 140,
		Name = "Twin Captains' Command", NameEn = "Twin Captains' Command", NameTh = "Twin Captains' Command", Kanji = "双船長号令", Color = hex("E84855"),
		Desc = "Both balls cross-dash through center street, unleashing twin captains' pressure waves across the entire field",
		Special = {
			Kind = "ArmorBreak", Icon = "覇",
			Text = "All blocks take 2x ball DMG for 8s, and Armored blocks shatter in a single hit during the effect",
			Params = { Mult = 2, Seconds = 8 },
		},
	},
	{
		A = "TriplePirate", B = "SpottedSurgeon", Id = "OpRoomBlades", Scene = "OpRoomBlades", Wave = 2, Bonus = 100,
		Name = "Operating Room Blades", NameEn = "Operating Room Blades", NameTh = "Operating Room Blades", Kanji = "手術三刀", Color = hex("9E86F0"),
		Desc = "A surgical ring covers the upper arena as both balls swap positions to slice in a razor grid",
		Special = {
			Kind = "Field", Icon = "術",
			Text = "Swaps 6 Energy and low-HP blocks down to the front row, and both heroes' balls pierce blocks for 5s",
			Params = { Blocks = 6, Seconds = 5 },
		},
	},
	{
		A = "FlameChef", B = "BlazingBrother", Id = "BlueFlameFeast", Scene = "BlueFlameFeast", Wave = 2, Bonus = 80,
		Name = "Blue Flame Feast", NameEn = "Blue Flame Feast", NameTh = "Blue Flame Feast", Kanji = "蒼炎宴", Color = hex("2ED1A0"),
		Desc = "Both blazing balls orbit center street 3 times, igniting a raging furnace at the heart of the arena",
		Special = {
			Kind = "Field", Icon = "炎",
			Text = "14-stud fire ring at center for 10s burns blocks for 1 DMG/s; any ball passing through ignites for 4s (+1 block DMG)",
			Params = { Radius = 14, TickDmg = 1, Seconds = 10, BallSeconds = 4, BonusBlockDmg = 1 },
		},
	},
	{
		A = "CrimsonCaptain", B = "SpottedSurgeon", Id = "RedDiagnosis", Scene = "RedDiagnosis", Wave = 2, Bonus = 100,
		Name = "Red-Haired Diagnosis", NameEn = "Red-Haired Diagnosis", NameTh = "Red-Haired Diagnosis", Kanji = "紅髪診断", Color = hex("D93B4E"),
		Desc = "Marks weak points on 6 blocks, then cleaves diagonally through every target at once",
		Special = {
			Kind = "BossDebuff", Icon = "診",
			Text = "Instantly destroys 6 marked blocks (prioritizing Armored) and makes the boss take +20% skill DMG for 8s",
			Params = { Blocks = 6, SkillVuln = 0.20, Seconds = 8 },
		},
	},
	-- wave 3: Leaf Village and Curse Wardens
	{
		A = "MaskedNinja", B = "FoxRascal", Id = "TwinSpiral", Scene = "TwinSpiral", Wave = 3, Bonus = 120,
		Name = "Twin Spiral Barrage", NameEn = "Twin Spiral Barrage", NameTh = "Twin Spiral Barrage", Kanji = "双螺旋乱舞", Color = hex("FF9838"),
		Desc = "Mentor and student split into four clones, spiraling upward in a twin vortex straight into the boss",
		Special = {
			Kind = "TeamBuff", Icon = "分",
			Text = "Spawns 2 clone balls on the field for 8s after the cutscene (1 block DMG, losing them costs no Hearts)",
			Params = { Clones = 2, Seconds = 8, BlockDmg = 1 },
		},
	},
	{
		A = "CrimsonMoon", B = "CrimsonAvenger", Id = "CrimsonMoonfall", Scene = "CrimsonMoonfall", Wave = 3, Bonus = 200,
		Name = "Crimson Moonfall", NameEn = "Crimson Moonfall", NameTh = "Crimson Moonfall", Kanji = "紅月天墜", Color = hex("C42847"),
		Desc = "Twin meteors crash into center street, followed by lightning bolts striking right into the crater",
		Special = {
			Kind = "Field", Icon = "月",
			Text = "12-stud flame crater for 7s boosts any ball passing through to x1.3 speed and burns blocks inside for 1 DMG/s",
			Params = { Radius = 12, TickDmg = 1, Seconds = 7, SpeedMult = 1.3, SurgeSeconds = 0.6 },
		},
	},
	{
		A = "BlindfoldMage", B = "PinkBrawler", Id = "PerfectLesson", Scene = "PerfectLesson", Wave = 3, Bonus = 100,
		Name = "Perfect Lesson", NameEn = "Perfect Lesson", NameTh = "Perfect Lesson", Kanji = "完璧の教え", Color = hex("B45CFF"),
		Desc = "The student lands a Dark Spark strike on the boss, followed by the mentor's violet blast on the exact same spot",
		Special = {
			Kind = "TeamBuff", Icon = "黒",
			Text = "For 8s, every team ball hit on the boss triggers an echo punch for +60 bonus DMG (up to 8 times)",
			Params = { Seconds = 8, Hits = 8, Dmg = 60 },
		},
	},
	{
		A = "BlindfoldMage", B = "HauntedSwordsman", Id = "RingCovenant", Scene = "RingCovenant", Wave = 3, Bonus = 160,
		Name = "Ring Domain Covenant", NameEn = "Ring Domain Covenant", NameTh = "Ring Domain Covenant", Kanji = "指輪領域盟約", Color = hex("8B6CE8"),
		Desc = "A violet domain blankets the arena as six spirit blades plant into the floor and the guardian spirit cleaves the boss",
		Special = {
			Kind = "Refund", Icon = "剣",
			Text = "6 spirit blades stay planted for 12s; any ball can collect them for 50 boss DMG + 10 Energy to the collector",
			Params = { Swords = 6, Seconds = 12, Reach = 4, Dmg = 50, Energy = 10 },
		},
	},
	{
		A = "HauntedSwordsman", B = "ShadowSummoner", Id = "SpiritParade", Scene = "SpiritParade", Wave = 3, Bonus = 120,
		Name = "Spirit Parade", NameEn = "Spirit Parade", NameTh = "Spirit Parade", Kanji = "百鬼夜行", Color = hex("9682E0"),
		Desc = "Spirits and shadow beasts stampede from the bottom of the street all the way up to the boss",
		Special = {
			Kind = "TeamBuff", Icon = "輪",
			Text = "A guardian wheel guards the paddle line for 10s, catching up to 2 falling balls and sending them back up",
			Params = { Seconds = 10, Saves = 2 },
		},
	},
	{
		A = "CurseTyrant", B = "PolearmFighter", Id = "RicochetCross", Scene = "RicochetCross", Wave = 3, Bonus = 140,
		Name = "Ricochet Cross Slash", NameEn = "Ricochet Cross Slash", NameTh = "Ricochet Cross Slash", Kanji = "跳刃十字斬", Color = hex("D6384C"),
		Desc = "Both become whirling blades, ricocheting off the walls four times per side and leaving cross-slash marks",
		Special = {
			Kind = "Field", Icon = "斬",
			Text = "4 cross-slash marks linger for 8s; balls passing through slash nearby blocks in a 6-stud radius for 1 DMG",
			Params = { Marks = 4, Seconds = 8, Reach = 5, Radius = 6, Dmg = 1, Cooldown = 0.4 },
		},
	},
	-- wave 4: Hero Academy, ice and fire, Blade Corps
	{
		A = "GreenHeir", B = "BlastHothead", Id = "GaleBlast", Scene = "GaleBlast", Wave = 4, Bonus = 80,
		Name = "Gale Blast Combo", NameEn = "Gale Blast Combo", NameTh = "Gale Blast Combo", Kanji = "烈風爆破", Color = hex("FF7A28"),
		Desc = "Plants charges on 5 blocks, then a gale punch sparks a chain reaction detonation across all of them",
		Special = {
			Kind = "ArmorBreak", Icon = "爆",
			Text = "Up to 5 chain blasts (7-stud radius) instantly shatter all blocks and Armored blocks in range",
			Params = { Blasts = 5, Radius = 7, Dmg = 3, Gap = 0.12 },
		},
	},
	{
		A = "FrostfireProdigy", B = "BlastHothead", Id = "FlashFreeze", Scene = "FlashFreeze", Wave = 4, Bonus = 100,
		Name = "Flash Freeze Burst", NameEn = "Flash Freeze Burst", NameTh = "Flash Freeze Burst", Kanji = "氷爆一閃", Color = hex("78D0FF"),
		Desc = "Flash-freezes half the arena in solid ice, then a sudden heat blast shatters every frozen block at once",
		Special = {
			Kind = "BossDebuff", Icon = "凍",
			Text = "Freezes the denser half of the arena for 4s before shattering all blocks including Armored + slows boss summons by 50% for 8s",
			Params = { Seconds = 4, SummonSlow = 0.5, BossSeconds = 8 },
		},
	},
	{
		A = "FrostfireProdigy", B = "SnowMaiden", Id = "ZeroFlameWaltz", Scene = "ZeroFlameWaltz", Wave = 4, Bonus = 120,
		Name = "Zero Flame Waltz", NameEn = "Zero Flame Waltz", NameTh = "Zero Flame Waltz", Kanji = "零度炎舞", Color = hex("AEE4FF"),
		Desc = "One ball blazes with fire while the other chills with frost, waltzing in a figure-eight across the field",
		Special = {
			Kind = "ArmorBreak", Icon = "零",
			Text = "Thermal shock shatters blocks hit by both ice and fire including Armored + creates 2 slick ice lanes boosting ball speed x1.25 for 6s",
			Params = { Width = 5, LaneX = 12, LaneWidth = 5, Seconds = 6, SpeedMult = 1.25, SurgeSeconds = 0.6 },
		},
	},
	{
		A = "CheckeredBlade", B = "SleepyThunder", Id = "ThunderWaterWyrm", Scene = "ThunderWaterWyrm", Wave = 4, Bonus = 120,
		Name = "Thunder Water Wyrm", NameEn = "Thunder Water Wyrm", NameTh = "Thunder Water Wyrm", Kanji = "雷水龍", Color = hex("40B8D8"),
		Desc = "A water dragon and thunder wyrm intertwine, zigzagging from the bottom of the street to the top",
		Special = {
			Kind = "Field", Icon = "龍",
			Text = "5-stud winding river lasts 8s; balls passing through arc lightning to the 3 nearest blocks for 1 DMG each",
			Params = { Width = 5, Seconds = 8, Bolts = 3, Dmg = 1, Cooldown = 0.45 },
		},
	},
	-- wave 5: Orb Seekers, Grimoire Knights, Phantom Brawlers
	{
		A = "OrangeFighter", B = "RoyalPrince", Id = "WishBeam", Scene = "WishBeam", Wave = 5, Bonus = 180,
		Name = "Wish Upon the Golden Beam", NameEn = "Wish Upon the Golden Beam", NameTh = "Wish Upon the Golden Beam", Kanji = "衆望黄金光線", Color = hex("FFD23A"),
		Desc = "The spirit orb is supercharged by a wide golden beam, merging into a colossal ray splitting the lane",
		Special = {
			Kind = "Refund", Icon = "願",
			Text = "Team Wish: Restore +30 Energy to all or +1 Team Heart (5s vote; defaults to +30 Energy if unchosen or Hearts full)",
			Params = { Energy = 30, Hearts = 1, Seconds = 5 },
		},
	},
	{
		A = "OrangeFighter", B = "CrimsonMoon", Id = "TwinLegend", Scene = "TwinLegend", Wave = 5, Bonus = 220,
		Name = "Twin Legend Nova", NameEn = "Twin Legend Nova", NameTh = "Twin Legend Nova", Kanji = "双伝説新星", Color = hex("FF6B5A"),
		Desc = "Two legends turn into twin energy stars, orbiting each other before detonating at center street",
		Special = {
			Kind = "TeamBuff", Icon = "星",
			Text = "Nova wave deals 2 DMG to every block + team gains +25% ball DMG for 10s + restores +20 Team Gauge",
			Params = { BlastDmg = 2, DmgMult = 1.25, Seconds = 10, Gauge = 20 },
		},
	},
	{
		A = "AntiMagicBoy", B = "WindProdigy", Id = "BlackBladeGale", Scene = "BlackBladeGale", Wave = 5, Bonus = 120,
		Name = "Black Blade Gale", NameEn = "Black Blade Gale", NameTh = "Black Blade Gale", Kanji = "黒剣烈風", Color = hex("5CE0A8"),
		Desc = "A raging cyclone pulls blocks toward center street before a giant black blade cleaves right through it",
		Special = {
			Kind = "ArmorBreak", Icon = "風",
			Text = "Strips every Armored block on the field down to 1 HP, plus a tailwind saves 1 falling ball within 8s",
			Params = { Hp = 1, Saves = 1, Seconds = 8 },
		},
	},
	{
		A = "StarDelinquent", B = "GoldenNightLord", Id = "StoppedBarrage", Scene = "StoppedBarrage", Wave = 5, Bonus = 140,
		Name = "Stopped Moment Barrage", NameEn = "Stopped Moment Barrage", NameTh = "Stopped Moment Barrage", Kanji = "時停乱打", Color = hex("55B3AC"),
		Desc = "Time freezes as both split into afterimages unleashing a punch flurry, then time resumes all at once",
		Special = {
			Kind = "Field", Icon = "時",
			Text = "Freezes blocks and boss hazards for 4s while balls keep comboing; all stored damage detonates together when time resumes",
			Params = { Seconds = 4, BurstDmg = 2 },
		},
	},
	{
		A = "StarDelinquent", B = "ShadowSovereign", Id = "ShadowLegion", Scene = "ShadowLegion", Wave = 5, Bonus = 160,
		Name = "Shadow Legion Rush", NameEn = "Shadow Legion Rush", NameTh = "Shadow Legion Rush", Kanji = "影軍団突撃", Color = hex("7852E0"),
		Desc = "Shadow soldiers erupt in ranks from the floor, charging the boss alongside Star Cap Delinquent's barrage",
		Special = {
			Kind = "Field", Icon = "軍",
			Text = "3 shadow soldiers hold the field for 10s; touching one with a ball sends it dashing at the boss for 40 DMG + bonus Energy",
			Params = { Soldiers = 3, Seconds = 10, Reach = 4, Dmg = 40, Energy = 8 },
		},
	},
	-- wave 6: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers
	{
		A = "OrangeReaper", B = "SnowMaiden", Id = "EclipseSnow", Scene = "EclipseSnow", Wave = 6, Bonus = 140,
		Name = "Eclipse Snow Moon", NameEn = "Eclipse Snow Moon", NameTh = "Eclipse Snow Moon", Kanji = "月蝕雪月", Color = hex("78B4F0"),
		Desc = "A black eclipse rises over the arena as snow falls and a dark crescent wave sweeps across",
		Special = {
			Kind = "Field", Icon = "雪",
			Text = "8s Eclipse Snow field slows hazards and boss moves while every team ball deals +1 bonus block DMG",
			Params = { Seconds = 8, Slow = 0.3, BonusBlockDmg = 1 },
		},
	},
	{
		A = "OrangeReaper", B = "GoldenDancer", Id = "GoldenEclipse", Scene = "GoldenEclipse", Wave = 6, Bonus = 120,
		Name = "Golden Eclipse Dance", NameEn = "Golden Eclipse Dance", NameTh = "Golden Eclipse Dance", Kanji = "黄金月蝕舞", Color = hex("F2C85B"),
		Desc = "Both balls waltz in circles, carving alternating gold and black light slashes across the field",
		Special = {
			Kind = "Field", Icon = "舞",
			Text = "Every 1.5s for 9s, a light slash cuts the densest block row (3 DMG), refunding 2 Energy per hit block to the fusion casters",
			Params = { Seconds = 9, Every = 1.5, Dmg = 3, Energy = 2 },
		},
	},
	{
		A = "SpinningCaptain", B = "WallBreaker", Id = "ColossusSpin", Scene = "ColossusSpin", Wave = 6, Bonus = 140,
		Name = "Colossus Cable Spin", NameEn = "Colossus Cable Spin", NameTh = "Colossus Cable Spin", Kanji = "巨壁鋼線旋", Color = hex("C9A27E"),
		Desc = "Grapple cables spin the colossus at center street as its massive arms sweep the entire lane",
		Special = {
			Kind = "TeamBuff", Icon = "壁",
			Text = "The colossus sits behind the paddles as a safety wall for 10s (unlimited bounces), then rises to slam the boss for 100 DMG",
			Params = { Seconds = 10, Slam = 100 },
		},
	},
	{
		A = "SpinningCaptain", B = "CheckeredBlade", Id = "FlameWheel", Scene = "FlameWheel", Wave = 6, Bonus = 120,
		Name = "Whirlpool Flame Wheel", NameEn = "Whirlpool Flame Wheel", NameTh = "Whirlpool Flame Wheel", Kanji = "渦炎車輪", Color = hex("38B8A8"),
		Desc = "Both balls orbit each other as a spinning wheel of fire and water, sweeping around the arena",
		Special = {
			Kind = "Field", Icon = "渦",
			Text = "14-stud whirlpool at center for 5s doubles Energy from broken blocks and curves passing balls straight toward the boss",
			Params = { Radius = 14, Seconds = 5, EnergyMult = 2, Turn = 1.7 },
		},
	},
	{
		A = "SpikyAngler", B = "SilverAssassin", Id = "LightningReel", Scene = "LightningReel", Wave = 6, Bonus = 100,
		Name = "Lightning Reel Hunt", NameEn = "Lightning Reel Hunt", NameTh = "Lightning Reel Hunt", Kanji = "雷釣暗殺", Color = hex("A87CFF"),
		Desc = "A fishing line hooks Silver Hair Heir Assassin's ball, whipping it straight forward at blinding speed before reeling it back",
		Special = {
			Kind = "Refund", Icon = "釣",
			Text = "For 8s, broken blocks can drop mini Energy orbs (+6 Energy, up to 10 orbs) and the whipped ball pierces Armored blocks",
			Params = { Seconds = 8, Orbs = 10, Chance = 0.5, Energy = 6, Reel = 2 },
		},
	},
	{
		A = "ShadowSovereign", B = "GoldenDancer", Id = "ShadowLightDuet", Scene = "ShadowLightDuet", Wave = 6, Bonus = 120,
		Name = "Shadow Light Duet", NameEn = "Shadow Light Duet", NameTh = "Shadow Light Duet", Kanji = "影光二重奏", Color = hex("C2A8FF"),
		Desc = "Golden Sword Dancer's shadow mirrors every move of the real ball, dancing as a twin pair of light and dark",
		Special = {
			Kind = "TeamBuff", Icon = "影",
			Text = "Both heroes' balls gain a trailing shadow ball for 8s (half block DMG, costs no Hearts on drop, does not fill Team Gauge)",
			Params = { Seconds = 8, BlockDmg = 1 },
		},
	},
} :: { FusionPair }

-- the older, shorter form of the same list: { heroA, heroB, Id, Name, Kanji, Color }
Fusion.Special = {} :: { any }
for i, p in Fusion.Pairs do
	Fusion.Special[i] = { p.A, p.B, Id = p.Id, Name = p.Name, Kanji = p.Kanji, Color = p.Color }
end

-- The released pair these two make, whichever comes first. The same hero twice makes none.
function Fusion.PairOf(a: string, b: string): FusionPair?
	if a == b then
		return nil
	end
	for _, p in Fusion.Pairs do
		if p.Wave <= Fusion.WAVE and (p.A == a and p.B == b or p.A == b and p.B == a) then
			return p
		end
	end
	return nil
end

function Fusion.PartnersOf(heroId: string): { FusionPair }
	local list = {}
	for _, p in Fusion.Pairs do
		if p.Wave <= Fusion.WAVE and (p.A == heroId or p.B == heroId) then
			table.insert(list, p)
		end
	end
	return list
end

-- The strongest released pair in a bigger team.
function Fusion.BestPairIn(heroes: { string }): FusionPair?
	local best: FusionPair? = nil
	for i, a in heroes do
		for j = i + 1, #heroes do
			local p = Fusion.PairOf(a, heroes[j])
			if p and (not best or p.Bonus > best.Bonus) then
				best = p
			end
		end
	end
	return best
end

-- `heroes`: the hero ids of everybody who is in, one to four of them.
function Fusion.Pick(heroes: { string }): Move
	local n = #heroes
	if n <= 1 then
		return {
			Tier = 1, Id = "Solo", Name = "Solo Finisher", Kanji = "奥義連撃", Color = GOLD, Duration = 3,
			Hits = { { At = 0.8, Boss = 90 }, { At = 1.6, Boss = 90 }, { At = 2.45, Boss = 170 } },
			Blocks = 2, Elements = {},
		}
	elseif n == 2 then
		local a, b = heroes[1], heroes[2]
		local ea, eb = Fusion.ElementOf[a], Fusion.ElementOf[b]
		local elements = { { Kind = ea, Hero = a, Boost = ea == eb } }
		if ea ~= eb then
			table.insert(elements, { Kind = eb, Hero = b, Boost = false })
		end
		local pair = Fusion.PairOf(a, b)
		return {
			Tier = 2, Id = pair and (pair.Scene or pair.Id) or "Duo", Name = pair and pair.Name or "Duo Fusion",
			Kanji = pair and pair.Kanji or `{ea == eb and "双" or KANJI[ea]}{KANJI[eb]}合体`, Color = pair and pair.Color or GOLD, Duration = 5,
			Hits = { { At = 4.1, Boss = pair and Fusion.PAIR_BOSS + pair.Bonus or Fusion.DUO_BOSS } },
			Blocks = 0, Elements = elements,
			Pair = pair, PairScale = pair and 1 or nil,
		}
	end
	local hits: { Hit } = {}
	for i = 1, n do -- one after another, then all of them as one
		table.insert(hits, { At = 0.1 + i * 0.8, Boss = 100 })
	end
	local best = Fusion.BestPairIn(heroes)
	table.insert(hits, { At = n == 3 and 5.1 or 6.1, Boss = n == 3 and 500 or 600 })
	return {
		Tier = n, Id = "Team", Name = "Team Finisher", Kanji = "全員合体", Color = GOLD, Duration = n == 3 and 6 or 7,
		Hits = hits, Blocks = 3, Elements = {},
		Pair = best, PairScale = best and 0.5 or nil,
	}
end

-- What the title card says, and when. `heroes`: the entries of the roster.
function Fusion.Titles(move: Move, heroes: { any }): { any }
	local list = {}
	if move.Tier == 1 then
		for i, key in { "Q", "E", "R" } do
			local skill = heroes[1].Skills[key]
			table.insert(list, { At = i == 1 and 0 or move.Hits[i - 1].At + 0.1, Kanji = skill.Kanji, Name = skill.Name, Color = skill.Color })
		end
		return list
	end
	for i, hero in heroes do
		local at = move.Tier == 2 and (i - 1) * 0.85 or (i - 1) * 0.8
		table.insert(list, { At = at, Kanji = hero.Skills.R.Kanji, Name = hero.Name, Color = hero.Color })
	end
	table.insert(list, { At = move.Tier == 2 and 2.0 or move.Tier * 0.8 + 0.4, Kanji = move.Kanji, Name = move.Name, Color = move.Color })
	return list
end

-- Two ways over the street that the server measures and the client draws, in arena coordinates.
-- ZeroFlameWaltz: once round a lying figure eight over the block field, u = 0..1, the right loop first.
function Fusion.Waltz(u: number): (number, number)
	local a = u * 2 * math.pi
	return 22 * math.sin(a), -10 - 8.5 * math.sin(2 * a)
end
-- ThunderWaterWyrm: the middle of the winding water at z, and how steeply it runs sideways there.
Fusion.RIVER_REACH = 30 -- from -30 to 30
function Fusion.River(z: number): (number, number)
	local a = (z + 10) * 0.16
	return 9 * math.sin(a), 9 * 0.16 * math.cos(a)
end

-- ShadowLegion: where its soldiers stand, in the open street below the blocks and well over 8 studs apart.
Fusion.SOLDIERS = { { 0, 15 }, { -17, 10 }, { 17, 10 } }

-- ColossusSpin: the line behind the shields that he sits on. A ball that comes to it goes back up the street.
Fusion.WALL_Z = 37.5

-- How much of an element's effect there is: two of a kind make it half as big again.
function Fusion.Size(base: number, boost: boolean): number
	return boost and math.ceil(base * 1.5) or base
end

return Fusion
