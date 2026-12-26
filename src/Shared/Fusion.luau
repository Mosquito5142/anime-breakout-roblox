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
		Name = "หมัดเก้าดาบ", NameEn = "Nine-Blade Fist", NameTh = "หมัดเก้าดาบ", Kanji = "九刀拳", Color = hex("5CF0A0"),
		Desc = "หมัดยักษ์ชกส่งนักดาบออกไปทั้งตัว ดาบเก้าเล่มหมุนเป็นสว่าน เจาะแนวตรงขึ้นไปหาบอส",
		Special = {
			Kind = "ArmorBreak", Icon = "破",
			Text = "เจาะแนวตรงกว้าง 6 studs ทำลายทุกบล็อกรวม Armored และบอสรับดาเมจจากบอลทุกคน +15% นาน 6 วิ",
			Params = { Width = 6, BossVuln = 0.15, Seconds = 6 },
		},
	},
	{
		A = "FoxRascal", B = "CrimsonAvenger", Id = "FoxSpiritArrow", Scene = "FoxSpiritArrow", Wave = 1, Bonus = 100,
		Name = "ศรจิ้งจอกเพลิง", NameEn = "Fox Spirit Arrow", NameTh = "ศรจิ้งจอกเพลิง", Kanji = "狐霊の矢", Color = hex("B06CFF"),
		Desc = "จิ้งจอกอัดพลังใส่หัวลูกศร อีกคนง้างคันธนูยักษ์ แล้วยิงเป็นเส้นตรงทะลุถนนไปถึงบอส",
		Special = {
			Kind = "Refund", Icon = "還",
			Text = "เส้นทางลูกศรกว้าง 5 studs ติดไฟดำ 8 วิ บล็อกในเส้นรับดาเมจเพิ่ม +1 และทุกคนในทีมคืนพลังงาน +15",
			Params = { Width = 5, BonusBlockDmg = 1, Seconds = 8, Energy = 15 },
		},
	},
	{
		A = "BlindfoldMage", B = "CurseTyrant", Id = "DomainClash", Scene = "DomainClash", Wave = 1, Bonus = 180,
		Name = "ปะทะเขตแดน", NameEn = "Domain Clash", NameTh = "ปะทะเขตแดน", Kanji = "領域衝突", Color = hex("E0489A"),
		Desc = "สองคู่ปรับกางอาณาเขตจากคนละฝั่งของถนน แล้วบีบเข้าหากันจนชนกันตรงที่บอสยืนอยู่",
		Special = {
			Kind = "Field", Icon = "域",
			Text = "วงปะทะกลางสนามรัศมี 18 studs นาน 6 วิ สร้างดาเมจบล็อก 1/วิ ทำลาย Armored ทันที และบอสโจมตีช้าลง 25% นาน 6 วิ",
			Params = { Radius = 18, TickDmg = 1, Seconds = 6, BossSlow = 0.25 },
		},
	},
	{
		A = "GreenHeir", B = "GoldenChampion", Id = "DoubleSmash", Scene = "DoubleSmash", Wave = 1, Bonus = 80,
		Name = "Double Smash", NameEn = "Double Smash", NameTh = "ดับเบิล สแมช", Kanji = "双撃", Color = hex("FFD746"),
		Desc = "ศิษย์กับอาจารย์ยืนเคียงกัน ง้างหมัดพร้อมกัน แล้วชกหมัดเดียวกันจนลมกวาดทั้งถนน",
		Special = {
			Kind = "TeamBuff", Icon = "昂",
			Text = "บอลทุกคนในทีมใหญ่ขึ้น 30% และดาเมจ +20% นาน 8 วิ พร้อมคลื่นกระแทกรัศมี 20 studs ดาเมจบล็อก 2",
			Params = { SizeMult = 1.30, DmgMult = 1.20, Seconds = 8, Radius = 20, BlastDmg = 2 },
		},
	},
	-- wave 2: Sea Rovers and leaders
	{
		A = "GoldenChampion", B = "CrimsonCaptain", Id = "GoldenPressure", Scene = "GoldenPressure", Wave = 2, Bonus = 140,
		Name = "Golden Pressure Smile", NameEn = "Golden Pressure Smile", NameTh = "รอยยิ้มแรงกดดันทอง", Kanji = "黄金威圧笑", Color = hex("FFB833"),
		Desc = "บอลของ Golden Smile Champion ทุบลงจากฟ้าพร้อมแรงกดดันของ Crimson Hair Captain กดบล็อกทั้งสนาม",
		Special = {
			Kind = "BossDebuff", Icon = "威",
			Text = "บล็อกทุกก้อนในสนามติดรอยร้าว 8 วิ รับดาเมจบอล +1 (Armored เสียเกราะทันทีเมื่อโดนครั้งแรก) และบอสชะงัก 1.5 วิ",
			Params = { BonusBlockDmg = 1, Seconds = 8, Stagger = 1.5 },
		},
	},
	{
		A = "RubberCaptain", B = "CrimsonCaptain", Id = "TwinCaptains", Scene = "TwinCaptains", Wave = 2, Bonus = 140,
		Name = "Twin Captains' Command", NameEn = "Twin Captains' Command", NameTh = "คำสั่งสองกัปตัน", Kanji = "双船長号令", Color = hex("E84855"),
		Desc = "บอลทั้งสองพุ่งสวนกันเป็นกากบาทกลางสนาม ปล่อยคลื่นแรงกดดันสองกัปตันคลุมทั้งสนาม",
		Special = {
			Kind = "ArmorBreak", Icon = "覇",
			Text = "บล็อกทั้งสนามรับดาเมจจากบอล x2 นาน 8 วิ และบล็อก Armored แตกในครั้งเดียวตลอดช่วงนั้น",
			Params = { Mult = 2, Seconds = 8 },
		},
	},
	{
		A = "TriplePirate", B = "SpottedSurgeon", Id = "OpRoomBlades", Scene = "OpRoomBlades", Wave = 2, Bonus = 100,
		Name = "Operating Room Blades", NameEn = "Operating Room Blades", NameTh = "สามดาบห้องผ่าตัด", Kanji = "手術三刀", Color = hex("9E86F0"),
		Desc = "วงผ่าตัดกางคลุมครึ่งบนสนาม บอลทั้งสองสลับตำแหน่งฟันเป็นตาราง",
		Special = {
			Kind = "Field", Icon = "術",
			Text = "สลับตำแหน่งบล็อกพลังงานและบล็อก HP ต่ำลงมาแถวล่าง 6 ก้อน และบอลของทั้งคู่ทะลุบล็อกได้ 5 วิ",
			Params = { Blocks = 6, Seconds = 5 },
		},
	},
	{
		A = "FlameChef", B = "BlazingBrother", Id = "BlueFlameFeast", Scene = "BlueFlameFeast", Wave = 2, Bonus = 80,
		Name = "Blue Flame Feast", NameEn = "Blue Flame Feast", NameTh = "งานเลี้ยงเปลวไฟคราม", Kanji = "蒼炎宴", Color = hex("2ED1A0"),
		Desc = "บอลทั้งสองลุกเป็นไฟวิ่งวนรอบกลางสนาม 3 รอบ จุดเตาไฟกลางสนาม",
		Special = {
			Kind = "Field", Icon = "炎",
			Text = "วงไฟรัศมี 14 studs กลางสนามนาน 10 วิ เผาบล็อก 1/วิ และบอลทุกคนที่ผ่านวงติดไฟ 4 วิ (+1 ดาเมจบล็อก)",
			Params = { Radius = 14, TickDmg = 1, Seconds = 10, BallSeconds = 4, BonusBlockDmg = 1 },
		},
	},
	{
		A = "CrimsonCaptain", B = "SpottedSurgeon", Id = "RedDiagnosis", Scene = "RedDiagnosis", Wave = 2, Bonus = 100,
		Name = "Red-Haired Diagnosis", NameEn = "Red-Haired Diagnosis", NameTh = "วินิจฉัยผมแดง", Kanji = "紅髪診断", Color = hex("D93B4E"),
		Desc = "ทำเครื่องหมายจุดอ่อนบนบล็อก 6 ก้อน แล้วฟันเฉียงผ่านทุกเป้าพร้อมกัน",
		Special = {
			Kind = "BossDebuff", Icon = "診",
			Text = "ทำลายบล็อกที่ถูกมาร์ก 6 ก้อนทันที (เลือก Armored ก่อน) และบอสรับดาเมจจากสกิล +20% นาน 8 วิ",
			Params = { Blocks = 6, SkillVuln = 0.20, Seconds = 8 },
		},
	},
	-- wave 3: Leaf Village and Curse Wardens
	{
		A = "MaskedNinja", B = "FoxRascal", Id = "TwinSpiral", Scene = "TwinSpiral", Wave = 3, Bonus = 120,
		Name = "Twin Spiral Barrage", NameEn = "Twin Spiral Barrage", NameTh = "เกลียวคู่ร่างแยก", Kanji = "双螺旋乱舞", Color = hex("FF9838"),
		Desc = "อาจารย์กับศิษย์แยกร่างเป็นสี่ แล้วหมุนเป็นเกลียวคู่พุ่งขึ้นไปหาบอส",
		Special = {
			Kind = "TeamBuff", Icon = "分",
			Text = "หลังคัตซีนสร้างบอลโคลน 2 ลูกอยู่ในสนาม 8 วิ ทำดาเมจบล็อก 1 และไม่เสียหัวใจเมื่อตก",
			Params = { Clones = 2, Seconds = 8, BlockDmg = 1 },
		},
	},
	{
		A = "CrimsonMoon", B = "CrimsonAvenger", Id = "CrimsonMoonfall", Scene = "CrimsonMoonfall", Wave = 3, Bonus = 200,
		Name = "Crimson Moonfall", NameEn = "Crimson Moonfall", NameTh = "อุกกาบาตจันทราสีเลือด", Kanji = "紅月天墜", Color = hex("C42847"),
		Desc = "อุกกาบาตสองลูกตกลงกลางสนาม แล้วสายฟ้าฟาดซ้ำลงมาที่จุดตก",
		Special = {
			Kind = "Field", Icon = "月",
			Text = "หลุมอุกกาบาตไฟรัศมี 12 studs นาน 7 วิ บอลทุกคนที่ผ่านเร็ว x1.3 และบล็อกในหลุมรับดาเมจ 1/วิ",
			Params = { Radius = 12, TickDmg = 1, Seconds = 7, SpeedMult = 1.3, SurgeSeconds = 0.6 },
		},
	},
	{
		A = "BlindfoldMage", B = "PinkBrawler", Id = "PerfectLesson", Scene = "PerfectLesson", Wave = 3, Bonus = 100,
		Name = "Perfect Lesson", NameEn = "Perfect Lesson", NameTh = "บทเรียนสมบูรณ์แบบ", Kanji = "完璧の教え", Color = hex("B45CFF"),
		Desc = "ศิษย์ชกบอสจนเกิดประกายดำ แล้วพลังม่วงของอาจารย์ซ้ำลงที่จุดเดิม",
		Special = {
			Kind = "TeamBuff", Icon = "黒",
			Text = "ทุกครั้งที่บอลของใครก็ตามชนบอสภายใน 8 วิ เกิดหมัดสะท้อนใส่บอสเพิ่ม 60 ดาเมจ (สูงสุด 8 ครั้ง)",
			Params = { Seconds = 8, Hits = 8, Dmg = 60 },
		},
	},
	{
		A = "BlindfoldMage", B = "HauntedSwordsman", Id = "RingCovenant", Scene = "RingCovenant", Wave = 3, Bonus = 160,
		Name = "Ring Domain Covenant", NameEn = "Ring Domain Covenant", NameTh = "พันธสัญญาอาณาเขตแหวน", Kanji = "指輪領域盟約", Color = hex("8B6CE8"),
		Desc = "อาณาเขตสีม่วงคลุมสนาม ดาบวิญญาณหกเล่มปักลงพื้น วิญญาณผู้พิทักษ์ฟันผ่านบอส",
		Special = {
			Kind = "Refund", Icon = "剣",
			Text = "ดาบวิญญาณ 6 เล่มปักสนามนาน 12 วิ บอลของทุกคนเก็บได้ เล่มละ 50 ดาเมจบอส + คืนพลังงาน 10 ให้คนเก็บ",
			Params = { Swords = 6, Seconds = 12, Reach = 4, Dmg = 50, Energy = 10 },
		},
	},
	{
		A = "HauntedSwordsman", B = "ShadowSummoner", Id = "SpiritParade", Scene = "SpiritParade", Wave = 3, Bonus = 120,
		Name = "Spirit Parade", NameEn = "Spirit Parade", NameTh = "ขบวนร้อยอสูร", Kanji = "百鬼夜行", Color = hex("9682E0"),
		Desc = "วิญญาณและสัตว์เงาวิ่งเป็นขบวนจากล่างขึ้นบนของสนาม กวาดทางไปถึงบอส",
		Special = {
			Kind = "TeamBuff", Icon = "輪",
			Text = "กงล้อผู้พิทักษ์เฝ้าหน้าโล่ 10 วิ ช่วยรับบอลที่กำลังจะตกได้ 2 ครั้งแล้วส่งกลับขึ้นไป",
			Params = { Seconds = 10, Saves = 2 },
		},
	},
	{
		A = "CurseTyrant", B = "PolearmFighter", Id = "RicochetCross", Scene = "RicochetCross", Wave = 3, Bonus = 140,
		Name = "Ricochet Cross Slash", NameEn = "Ricochet Cross Slash", NameTh = "ฟันไขว้ใบมีดสะท้อน", Kanji = "跳刃十字斬", Color = hex("D6384C"),
		Desc = "ทั้งสองกลายเป็นใบมีด กระดอนระหว่างกำแพงสนามข้างละสี่ครั้ง ทิ้งรอยฟันไขว้ไว้",
		Special = {
			Kind = "Field", Icon = "斬",
			Text = "รอยฟันไขว้ 4 จุดค้างบนสนาม 8 วิ บอลที่ผ่านจุดรอยฟันจะฟันบล็อกรอบตัวรัศมี 6 studs ดาเมจ 1",
			Params = { Marks = 4, Seconds = 8, Reach = 5, Radius = 6, Dmg = 1, Cooldown = 0.4 },
		},
	},
	-- wave 4: Hero Academy, ice and fire, Blade Corps
	{
		A = "GreenHeir", B = "BlastHothead", Id = "GaleBlast", Scene = "GaleBlast", Wave = 4, Bonus = 80,
		Name = "Gale Blast Combo", NameEn = "Gale Blast Combo", NameTh = "ลมหมัดระเบิดลูกโซ่", Kanji = "烈風爆破", Color = hex("FF7A28"),
		Desc = "วางระเบิดบนบล็อก 5 จุด แล้วลมหมัดพัดชนวนให้ระเบิดต่อกันเป็นทอด",
		Special = {
			Kind = "ArmorBreak", Icon = "爆",
			Text = "ระเบิดลูกโซ่สูงสุด 5 จุด รัศมี 7 studs ทำลายบล็อกและ Armored ทุกก้อนในรัศมีทันที",
			Params = { Blasts = 5, Radius = 7, Dmg = 3, Gap = 0.12 },
		},
	},
	{
		A = "FrostfireProdigy", B = "BlastHothead", Id = "FlashFreeze", Scene = "FlashFreeze", Wave = 4, Bonus = 100,
		Name = "Flash Freeze Burst", NameEn = "Flash Freeze Burst", NameTh = "แช่แข็งระเบิดฉับพลัน", Kanji = "氷爆一閃", Color = hex("78D0FF"),
		Desc = "น้ำแข็งคลุมบล็อกครึ่งสนาม แล้วระเบิดความร้อนทำให้ทุกก้อนที่แข็งแตกพร้อมกัน",
		Special = {
			Kind = "BossDebuff", Icon = "凍",
			Text = "แช่แข็งบล็อกครึ่งสนาม (ฝั่งที่มีบล็อกมากกว่า) นาน 4 วิ แล้วแตกพร้อมกันรวม Armored + บอสเรียกลูกน้อง/สิ่งกีดขวางช้าลง 50% นาน 8 วิ",
			Params = { Seconds = 4, SummonSlow = 0.5, BossSeconds = 8 },
		},
	},
	{
		A = "FrostfireProdigy", B = "SnowMaiden", Id = "ZeroFlameWaltz", Scene = "ZeroFlameWaltz", Wave = 4, Bonus = 120,
		Name = "Zero Flame Waltz", NameEn = "Zero Flame Waltz", NameTh = "ระบำเปลวไฟศูนย์องศา", Kanji = "零度炎舞", Color = hex("AEE4FF"),
		Desc = "บอลหนึ่งลุกไฟ อีกลูกเป็นน้ำแข็ง เต้นวนสลับกันเป็นเลขแปดทั่วสนาม",
		Special = {
			Kind = "ArmorBreak", Icon = "零",
			Text = "ช็อกอุณหภูมิทำลายบล็อกที่โดนทั้งน้ำแข็งและไฟทันทีรวม Armored + สร้างทางน้ำแข็งลื่น 2 เส้น บอลที่ผ่านเร็ว x1.25 นาน 6 วิ",
			Params = { Width = 5, LaneX = 12, LaneWidth = 5, Seconds = 6, SpeedMult = 1.25, SurgeSeconds = 0.6 },
		},
	},
	{
		A = "CheckeredBlade", B = "SleepyThunder", Id = "ThunderWaterWyrm", Scene = "ThunderWaterWyrm", Wave = 4, Bonus = 120,
		Name = "Thunder Water Wyrm", NameEn = "Thunder Water Wyrm", NameTh = "มังกรสายน้ำอัสนี", Kanji = "雷水龍", Color = hex("40B8D8"),
		Desc = "มังกรน้ำกับมังกรสายฟ้าพันกัน วิ่งซิกแซกจากล่างขึ้นบนของสนาม",
		Special = {
			Kind = "Field", Icon = "龍",
			Text = "ทางน้ำคดเคี้ยวกว้าง 5 studs นาน 8 วิ บอลที่ผ่านทางน้ำจะปล่อยสายฟ้ากระโดดใส่บล็อกใกล้สุด 3 ก้อน ก้อนละ 1 ดาเมจ",
			Params = { Width = 5, Seconds = 8, Bolts = 3, Dmg = 1, Cooldown = 0.45 },
		},
	},
	-- wave 5: Orb Seekers, Grimoire Knights, Phantom Brawlers
	{
		A = "OrangeFighter", B = "RoyalPrince", Id = "WishBeam", Scene = "WishBeam", Wave = 5, Bonus = 180,
		Name = "Wish Upon the Golden Beam", NameEn = "Wish Upon the Golden Beam", NameTh = "ลำแสงทองคำอธิษฐาน", Kanji = "衆望黄金光線", Color = hex("FFD23A"),
		Desc = "ลูกพลังรวมความปรารถนาถูกยิงด้วยลำแสงทองกว้าง กลายเป็นลำแสงยักษ์ผ่ากลางสนาม",
		Special = {
			Kind = "Refund", Icon = "願",
			Text = "คำขอของทีม: คืนพลังงานทุกคน +30 หรือฟื้นหัวใจทีม +1 (โหวตเลือกภายใน 5 วิ ถ้าไม่เลือกหรือหัวใจเต็มจะได้พลังงาน +30)",
			Params = { Energy = 30, Hearts = 1, Seconds = 5 },
		},
	},
	{
		A = "OrangeFighter", B = "CrimsonMoon", Id = "TwinLegend", Scene = "TwinLegend", Wave = 5, Bonus = 220,
		Name = "Twin Legend Nova", NameEn = "Twin Legend Nova", NameTh = "โนวาสองตำนาน", Kanji = "双伝説新星", Color = hex("FF6B5A"),
		Desc = "สองตำนานกลายเป็นดาวพลังสองดวง โคจรรอบกันแล้วระเบิดกลางสนาม",
		Special = {
			Kind = "TeamBuff", Icon = "星",
			Text = "คลื่นโนวาทำดาเมจ 2 ทุกบล็อกในสนาม + ทั้งทีมได้ดาเมจบอล +25% นาน 10 วิ + คืนเกจทีม +20",
			Params = { BlastDmg = 2, DmgMult = 1.25, Seconds = 10, Gauge = 20 },
		},
	},
	{
		A = "AntiMagicBoy", B = "WindProdigy", Id = "BlackBladeGale", Scene = "BlackBladeGale", Wave = 5, Bonus = 120,
		Name = "Black Blade Gale", NameEn = "Black Blade Gale", NameTh = "พายุดาบดำ", Kanji = "黒剣烈風", Color = hex("5CE0A8"),
		Desc = "พายุหมุนพัดบล็อกเข้าหากลางสนาม แล้วดาบดำยักษ์ฟันผ่าพายุ",
		Special = {
			Kind = "ArmorBreak", Icon = "風",
			Text = "ลบล้างเกราะ Armored ทุกก้อนในสนามให้เหลือ HP 1 และลมส่งท้ายช่วยกันบอลตกได้ 1 ครั้งภายใน 8 วิ",
			Params = { Hp = 1, Saves = 1, Seconds = 8 },
		},
	},
	{
		A = "StarDelinquent", B = "GoldenNightLord", Id = "StoppedBarrage", Scene = "StoppedBarrage", Wave = 5, Bonus = 140,
		Name = "Stopped Moment Barrage", NameEn = "Stopped Moment Barrage", NameTh = "รัวหมัดหยุดเวลา", Kanji = "時停乱打", Color = hex("55B3AC"),
		Desc = "เวลาหยุด สองคนแยกเป็นภาพติดตารุมรัวหมัด แล้วเวลาเดินต่อพร้อมกันทั้งสนาม",
		Special = {
			Kind = "Field", Icon = "時",
			Text = "หยุดบล็อกและสิ่งกีดขวางที่บอสเรียกไว้นิ่ง 4 วิ บอลยังวิ่งเก็บคอมโบได้ปกติ และดาเมจที่สะสมระเบิดลงพร้อมกันเมื่อเวลาเดินต่อ",
			Params = { Seconds = 4, BurstDmg = 2 },
		},
	},
	{
		A = "StarDelinquent", B = "ShadowSovereign", Id = "ShadowLegion", Scene = "ShadowLegion", Wave = 5, Bonus = 160,
		Name = "Shadow Legion Rush", NameEn = "Shadow Legion Rush", NameTh = "กองทัพเงาจู่โจม", Kanji = "影軍団突撃", Color = hex("7852E0"),
		Desc = "เงาทหารผุดจากพื้นเป็นแถว วิ่งขึ้นไปหาบอสพร้อมหมัดของ Star Cap Delinquent",
		Special = {
			Kind = "Field", Icon = "軍",
			Text = "ทหารเงา 3 ตนยืนประจำสนาม 10 วิ บอลชนแล้วทหารหายพร้อมพุ่งทำดาเมจบอส 40 และช่วยเติมพลังตอนบล็อกเหลือน้อย",
			Params = { Soldiers = 3, Seconds = 10, Reach = 4, Dmg = 40, Energy = 8 },
		},
	},
	-- wave 6: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers
	{
		A = "OrangeReaper", B = "SnowMaiden", Id = "EclipseSnow", Scene = "EclipseSnow", Wave = 6, Bonus = 140,
		Name = "Eclipse Snow Moon", NameEn = "Eclipse Snow Moon", NameTh = "จันทราดับแดนหิมะ", Kanji = "月蝕雪月", Color = hex("78B4F0"),
		Desc = "พระจันทร์ดับดวงขึ้นเหนือสนาม หิมะตก แล้วคลื่นจันทร์เสี้ยวสีดำกวาดผ่าน",
		Special = {
			Kind = "Field", Icon = "雪",
			Text = "แดนหิมะจันทรา 8 วิ ชะลอสิ่งกีดขวาง/ท่าบอส และบอลทุกคนทำดาเมจบล็อกเพิ่ม +1",
			Params = { Seconds = 8, Slow = 0.3, BonusBlockDmg = 1 },
		},
	},
	{
		A = "OrangeReaper", B = "GoldenDancer", Id = "GoldenEclipse", Scene = "GoldenEclipse", Wave = 6, Bonus = 120,
		Name = "Golden Eclipse Dance", NameEn = "Golden Eclipse Dance", NameTh = "ระบำจันทราสีทอง", Kanji = "黄金月蝕舞", Color = hex("F2C85B"),
		Desc = "สองลูกเต้นเป็นวง ฟันเป็นเส้นแสงสีทองสลับดำทั่วสนาม",
		Special = {
			Kind = "Field", Icon = "舞",
			Text = "ทุก 1.5 วิ นาน 9 วิ เกิดเส้นแสงฟันตัดแถวที่มีบล็อกมากที่สุด (ดาเมจ 3) และแต่ละบล็อกที่โดนคืนพลังงาน 2 ให้เจ้าของท่าคู่",
			Params = { Seconds = 9, Every = 1.5, Dmg = 3, Energy = 2 },
		},
	},
	{
		A = "SpinningCaptain", B = "WallBreaker", Id = "ColossusSpin", Scene = "ColossusSpin", Wave = 6, Bonus = 140,
		Name = "Colossus Cable Spin", NameEn = "Colossus Cable Spin", NameTh = "สลิงหมุนร่างยักษ์", Kanji = "巨壁鋼線旋", Color = hex("C9A27E"),
		Desc = "สายเคเบิลเกี่ยวร่างยักษ์ให้หมุนกลางสนาม ร่างยักษ์กวาดแขนเป็นวง",
		Special = {
			Kind = "TeamBuff", Icon = "壁",
			Text = "ร่างยักษ์นั่งเป็นกำแพงกันตกด้านหลังโล่ 10 วิ (รับบอลเด้งกลับไม่จำกัดครั้ง) แล้วลุกขึ้นทุบบอสปิดท้ายอีก 100 ดาเมจ",
			Params = { Seconds = 10, Slam = 100 },
		},
	},
	{
		A = "SpinningCaptain", B = "CheckeredBlade", Id = "FlameWheel", Scene = "FlameWheel", Wave = 6, Bonus = 120,
		Name = "Whirlpool Flame Wheel", NameEn = "Whirlpool Flame Wheel", NameTh = "กงล้อเพลิงน้ำวน", Kanji = "渦炎車輪", Color = hex("38B8A8"),
		Desc = "สองลูกหมุนรอบกันเป็นวงล้อไฟและน้ำ วิ่งเป็นวงรอบสนาม",
		Special = {
			Kind = "Field", Icon = "渦",
			Text = "น้ำวนกลางสนามรัศมี 14 studs นาน 5 วิ บล็อกที่แตกดรอปพลังงาน x2 และบอลที่ผ่านน้ำวนโค้งพุ่งเข้าหาบอส",
			Params = { Radius = 14, Seconds = 5, EnergyMult = 2, Turn = 1.7 },
		},
	},
	{
		A = "SpikyAngler", B = "SilverAssassin", Id = "LightningReel", Scene = "LightningReel", Wave = 6, Bonus = 100,
		Name = "Lightning Reel Hunt", NameEn = "Lightning Reel Hunt", NameTh = "เบ็ดสายฟ้าล่าสังหาร", Kanji = "雷釣暗殺", Color = hex("A87CFF"),
		Desc = "เบ็ดเกี่ยวบอลของ Silver Hair Heir Assassin เหวี่ยงเป็นเส้นตรงด้วยความเร็วสูง แล้วกระชากกลับ",
		Special = {
			Kind = "Refund", Icon = "釣",
			Text = "ตลอด 8 วิ บล็อกที่แตกมีโอกาสดรอปลูกพลังงานเล็ก (เก็บได้ +6 พลังงาน สูงสุด 10 ลูก) และบอลที่ถูกเหวี่ยงทะลุ Armored",
			Params = { Seconds = 8, Orbs = 10, Chance = 0.5, Energy = 6, Reel = 2 },
		},
	},
	{
		A = "ShadowSovereign", B = "GoldenDancer", Id = "ShadowLightDuet", Scene = "ShadowLightDuet", Wave = 6, Bonus = 120,
		Name = "Shadow Light Duet", NameEn = "Shadow Light Duet", NameTh = "ระบำคู่แสงและเงา", Kanji = "影光二重奏", Color = hex("C2A8FF"),
		Desc = "เงาของ Golden Sword Dancer เต้นตามทุกการเคลื่อนที่ของบอลจริง เกิดเป็นบอลคู่แสงและเงา",
		Special = {
			Kind = "TeamBuff", Icon = "影",
			Text = "บอลของทั้งคู่มีบอลเงาวิ่งตามหลัง 8 วิ ทำดาเมจบล็อกครึ่งหนึ่งของบอลจริง ไม่เสียหัวใจเมื่อตก และไม่เติมเกจทีม",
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
			Tier = 1, Id = "Solo", Name = "ท่ารวมพลัง", Kanji = "奥義連撃", Color = GOLD, Duration = 3,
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
			Tier = 2, Id = pair and (pair.Scene or pair.Id) or "Duo", Name = pair and pair.Name or "ท่ารวมคู่",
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
		Tier = n, Id = "Team", Name = "ท่าปิดฉากทั้งทีม", Kanji = "全員合体", Color = GOLD, Duration = n == 3 and 6 or 7,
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
