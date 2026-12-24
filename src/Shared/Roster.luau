--!strict
-- Every hero in the game. All of them come from summoning; nobody starts with one.
-- Rarer means stronger; drop rates live in GameConfig.Banners.
-- Luffy, Zoro and Gojo are the three the game was built on, so they are Mythic.
-- Every skill is its own thing: the Id picks its effect (HeroPowers) and its cutscene (Client/AnimeScenes).
-- The first three keep their scenes in Client/SkillShow, where Behavior picks them.
local hex = Color3.fromHex

export type Skill = { [string]: any }

-- Per-rarity power: how hard ultimates hit the boss and how much everything else scales.
local POWER: { [string]: { Boss: number, Mult: number } } = {
	Common = { Boss = 260, Mult = 1.0 },
	Rare = { Boss = 355, Mult = 1.12 },
	Epic = { Boss = 460, Mult = 1.3 },
	Legendary = { Boss = 500, Mult = 1.45 },
	Mythic = { Boss = 600, Mult = 1.7 },
	Prism = { Boss = 740, Mult = 1.95 },
}

local CREWS = {
	{ Id = "OnePiece", Name = "One Piece", Kanji = "海賊", Color = hex("FFC337") },
	{ Id = "Naruto", Name = "Naruto", Kanji = "忍", Color = hex("FF8723") },
	{ Id = "JujutsuKaisen", Name = "Jujutsu Kaisen", Kanji = "呪", Color = hex("A54BFF") },
	{ Id = "MyHeroAcademia", Name = "My Hero", Kanji = "英雄", Color = hex("32D787") },
}

local COST = { Q = 35, E = 55, R = 80 }

local function hero(id: string, crew: string, rarity: string, name: string, kanji: string, tagline: string, c1: string, c2: string, skills: { [string]: Skill })
	local power = POWER[rarity]
	for key, sk in skills do
		sk.Key = key
		sk.Behavior = sk.Behavior or sk.Id
		sk.Cost = COST[key]
		sk.CastTime, sk.HitAt = sk.Cast, sk.Hit
		sk.Color = hex(sk.Color)
		sk.Power = power.Mult
		if key == "R" then
			sk.BossDamage = power.Boss
		end
	end
	return {
		Id = id, Crew = crew, Rarity = rarity,
		Name = name, Kanji = kanji, Tagline = tagline,
		Color = hex(c1), SecondaryColor = hex(c2),
		Skills = skills,
	}
end

local HEROES = {
	------------------------------------------------------------------ One Piece
	hero("SunGod", "OnePiece", "Mythic", "Gear 5 Sun God", "太陽神", "หัวเราะ ยืด แล้วก็ชนะ", "F5F5FF", "FFD74B", {
		Q = { Id = "RubberRicochet", Behavior = "RubberRicochet", Name = "Gomu Rubber Whip", Kanji = "ゴムゴムの鞭", Cast = 1.55, Hit = 1.55, Color = "F5F5FF", Blurb = "ชกไล่ทีละบล็อก แล้วปิดท้ายที่บอส" },
		E = { Id = "GiantBalloon", Behavior = "GiantBalloon", Name = "Gum-Gum Giant", Kanji = "ゴムゴムの巨人", Cast = 2.9, Hit = 2.9, Color = "FFE678", RadiusMult = 2.4, Blurb = "กัด เป่า แล้วตัวใหญ่ยักษ์" },
		R = { Id = "BajrangGun", Behavior = "BajrangGun", Name = "Bajrang Gun", Kanji = "ゴムゴムの猿神銃", Cast = 5.2, Hit = 4.35, Color = "FF4137", Blurb = "หมัดยักษ์ลงมาจากฟ้า" },
	}),
	hero("Santoryu", "OnePiece", "Mythic", "Santoryu Swordsman", "三刀流", "สามดาบ ไม่มีลังเล", "2DE173", "106E3A", {
		Q = { Id = "OniGiri", Behavior = "BandanaDashSlash", Name = "Bandana Oni Giri", Kanji = "三刀流 • 鬼斬り", Cast = 1.7, Hit = 1.7, Color = "2DE173", Blurb = "ชักดาบสามเล่ม ไล่ฟันไม่หยุด" },
		E = { Id = "DragonTwister", Behavior = "SwordTornado", Name = "Dragon Twister", Kanji = "黒縄 • 大龍巻", Cast = 2.1, Hit = 2.1, Color = "3CFFA5", Blurb = "หมุนเป็นพายุดาบฉีกทุกอย่าง" },
		R = { Id = "AsuraNineBlades", Behavior = "AsuraBlades", Name = "Asura: 9-Sword", Kanji = "鬼気九刀流 • 阿修羅", Cast = 5.0, Hit = 4.25, Color = "9B4BFF", Blurb = "ดาบเก้าเล่ม และหกคมที่ฟันต่อเนื่อง" },
	}),
	hero("BlackLeg", "OnePiece", "Common", "Black Leg Ifrit", "魔神風脚", "พ่อครัวไม่ใช้มือสู้", "37AFFF", "FF8228", {
		Q = { Id = "DiableConcasse", Name = "Diable Concasse", Kanji = "粗砕", Cast = 1.6, Hit = 1.25, Color = "FF7D23", Blurb = "ส้นเท้าไฟฟาดลงมาตามทางจนถึงบอส" },
		E = { Id = "IfritBoeufBurst", Name = "Ifrit Boeuf Burst", Kanji = "牛肉バースト", Cast = 1.8, Hit = 1.4, Color = "41C3FF", Blurb = "ไฟสีฟ้าหมุนกระจายออกทีละก้าว" },
		R = { Id = "HellMemories", Name = "Ifrit: Hell Memories", Kanji = "地獄の思い出", Cast = 4.6, Hit = 3.6, Color = "2DB9FF", Blurb = "เสาไฟสีฟ้าเดินหน้าเข้าหาบอส" },
	}),
	hero("FlameFist", "OnePiece", "Rare", "Flame Emperor", "火拳", "ลุกโชนที่สุดในตอนท้าย", "FF6923", "FFC837", {
		Q = { Id = "HikenFireFist", Name = "Hiken: Fire Fist", Kanji = "火拳", Cast = 1.6, Hit = 1.2, Color = "FF6E23", Blurb = "หมัดไฟกว้างเต็มทาง" },
		E = { Id = "HiganFireGun", Name = "Higan: Fire Gun", Kanji = "火銃", Cast = 1.7, Hit = 1.4, Color = "FFA52D", Blurb = "กระสุนไฟแปดนัดโค้งเข้าหาบอส" },
		R = { Id = "DaiEnkaiEntei", Name = "Dai Enkai: Entei", Kanji = "大炎戒 • 炎帝", Cast = 4.8, Hit = 3.6, Color = "FF5519", Blurb = "ทิ้งดวงอาทิตย์ลูกเล็กลงกลางถนน" },
	}),
	------------------------------------------------------------------ Naruto
	hero("CopyNinja", "Naruto", "Epic", "Copy Ninja", "写輪眼", "พันวิชาในมือเดียว", "4BBEFF", "C8E1F5", {
		Q = { Id = "Raikiri", Name = "Raikiri", Kanji = "雷切", Cast = 1.7, Hit = 1.4, Color = "5AD7FF", Blurb = "เร็วดั่งสายฟ้า บอลทะลุและซิกแซ็ก" },
		E = { Id = "KamuiVortex", Name = "Kamui Vortex", Kanji = "神威", Cast = 1.8, Hit = 1.4, Color = "7D55DC", Blurb = "บิดบล็อกหายไปอีกมิติ" },
		R = { Id = "KamuiShuriken", Name = "Kamui Shuriken", Kanji = "神威手裏剣", Cast = 4.6, Hit = 3.4, Color = "55BEFF", Blurb = "ดาวกระจายยักษ์แปดอันฟันเข้าไป" },
	}),
	hero("Sharingan", "Naruto", "Legendary", "Eternal Sharingan", "須佐能乎", "สายฟ้าที่ฟันแม้แต่เทพ", "9146F5", "46B4FF", {
		Q = { Id = "ChidoriStream", Name = "Chidori Stream", Kanji = "千鳥流し", Cast = 1.6, Hit = 1.2, Color = "50C3FF", Blurb = "สายฟ้ากระโดดใส่สิบบล็อก" },
		E = { Id = "Amaterasu", Name = "Amaterasu", Kanji = "天照", Cast = 1.8, Hit = 1.4, Color = "7A3CC8", Blurb = "ไฟดำที่ไม่มีวันดับ" },
		R = { Id = "IndraArrow", Name = "Indra's Arrow", Kanji = "インドラの矢", Cast = 4.9, Hit = 3.8, Color = "9B5FFF", Blurb = "ธนูดอกเดียว ทะลุทุกอย่าง" },
	}),
	hero("NineTails", "Naruto", "Mythic", "Nine-Tails Sage", "九喇嘛", "พูดแล้วไม่คืนคำ", "FFB923", "FF5F19", {
		Q = { Id = "ShadowClone", Name = "Shadow Clone", Kanji = "多重影分身", Cast = 1.6, Hit = 1.3, Color = "FFC332", Blurb = "ร่างแยกแปดลูก พุ่งใส่บอสพร้อมกัน" },
		E = { Id = "Rasenshuriken", Name = "Rasenshuriken", Kanji = "螺旋手裏剣", Cast = 1.8, Hit = 1.4, Color = "73EBFF", Blurb = "พุ่งเข้าไปแล้วระเบิดเป็นโดมคมดาบ" },
		R = { Id = "TailedBeastBomb", Name = "Kurama Beast Bomb", Kanji = "尾獣玉", Cast = 4.9, Hit = 3.8, Color = "FF7823", Blurb = "จิ้งจอกยิงระเบิดพลังไปตามถนน" },
	}),
	hero("UchihaLegend", "Naruto", "Prism", "Uchiha Legend", "宇智波", "ตำนานแห่งอุจิวะ", "C32D37", "784BDC", {
		Q = { Id = "MajesticFlame", Name = "Majestic Flame", Kanji = "豪火滅却", Cast = 1.8, Hit = 1.3, Color = "FF501E", Blurb = "คลื่นไฟกวาดขึ้นไปทั้งถนน" },
		E = { Id = "WoodDragon", Name = "Wood Dragon", Kanji = "木龍の術", Cast = 1.9, Hit = 1.4, Color = "B0813F", Blurb = "มังกรไม้เลื้อยเข้าหาบอส" },
		R = { Id = "TengaiShinsei", Name = "Tengai Shinsei", Kanji = "天碍震星", Cast = 5.2, Hit = 3.9, Color = "DC4B2D", Blurb = "อุกกาบาตลูกแรก แล้วตามด้วยลูกที่สอง" },
	}),
	------------------------------------------------------------------ Jujutsu Kaisen
	hero("Infinity", "JujutsuKaisen", "Mythic", "Infinity Sorcerer", "無下限", "ไม่มีใครเข้าใกล้ได้", "A546FF", "3CAAFF", {
		Q = { Id = "LapseBlue", Behavior = "GravityPull", Name = "Lapse: Blue (Pull)", Kanji = "術式順転「蒼」", Cast = 1.75, Hit = 1.75, Color = "37A5FF", Blurb = "หลุมสีน้ำเงินดูดบล็อกและบอสมาบดขยี้" },
		E = { Id = "ReversalRed", Behavior = "RepulsionBlast", Name = "Reversal: Red (Blast)", Kanji = "術式反転「赫」", Cast = 2.0, Hit = 1.5, Color = "FF3741", Blurb = "แรงระเบิดสีแดงผลักทุกอย่างกระเด็น" },
		R = { Id = "HollowPurple", Behavior = "HollowPurple", Name = "Hollow Purple", Kanji = "虚式「茈」", Cast = 5.2, Hit = 4.35, Color = "AF41FF", Blurb = "ลบทั้งทางให้หายไป รวมถึงบอส" },
	}),
	hero("BlackFlash", "JujutsuKaisen", "Common", "Black Flash Brawler", "黒閃", "ชกก่อน และชกซ้ำ", "E62D46", "2A7CFF", {
		Q = { Id = "DivergentFist", Name = "Divergent Fist", Kanji = "逕庭拳", Cast = 1.6, Hit = 1.25, Color = "41A5F5", Blurb = "ทุกหมัดโดนซ้ำอีกหนึ่งครั้ง" },
		E = { Id = "BlackFlashChain", Name = "Black Flash Chain", Kanji = "黒閃連撃", Cast = 1.8, Hit = 1.35, Color = "EB2337", Blurb = "ประกายดำสี่ครั้ง แรงขึ้นทุกครั้ง" },
		R = { Id = "SoulBlackFlash", Name = "Soul Black Flash", Kanji = "魂の一撃", Cast = 4.5, Hit = 3.5, Color = "DC192D", Blurb = "หมัดเดียวสมบูรณ์แบบ ผ่าถนนทั้งสาย" },
	}),
	hero("TenShadows", "JujutsuKaisen", "Rare", "Ten Shadows", "十種影法術", "เรียกพวกมันจากเงาตัวเอง", "5A78C8", "EBC34B", {
		Q = { Id = "DivineDogs", Name = "Divine Dogs", Kanji = "玉犬「渾」", Cast = 1.7, Hit = 1.3, Color = "8CA0DC", Blurb = "หมาป่าเงาสองตัวเปิดทางให้" },
		E = { Id = "NueLightning", Name = "Nue Lightning", Kanji = "鵺 • 雷撃", Cast = 1.8, Hit = 1.4, Color = "FFB937", Blurb = "นกสายฟ้าฟาดลงไปตลอดทาง" },
		R = { Id = "Mahoraga", Name = "Mahoraga", Kanji = "魔虚羅", Cast = 4.9, Hit = 3.4, Color = "F0C84B", Blurb = "วงล้อหมุนแปดครั้ง ยิ่งหมุนยิ่งแกร่ง" },
	}),
	hero("KingOfCurses", "JujutsuKaisen", "Prism", "King of Curses", "両面宿儺", "จงรู้ที่ของตัวเอง", "E12837", "2D141E", {
		Q = { Id = "Dismantle", Name = "Dismantle", Kanji = "解", Cast = 1.6, Hit = 1.2, Color = "EB2D3C", Blurb = "คมมองไม่เห็นไขว้กันหน้าบอล" },
		E = { Id = "DivineFlame", Name = "Fuga: Divine Flame", Kanji = "竈「開」", Cast = 1.9, Hit = 1.5, Color = "FF7323", Blurb = "ธนูไฟที่จบด้วยระเบิด" },
		R = { Id = "MalevolentShrine", Name = "Malevolent Shrine", Kanji = "伏魔御廚子", Cast = 5.2, Hit = 3.7, Color = "D71E2D", Blurb = "ศาลเจ้าผุดขึ้น แล้วฟันไม่หยุด" },
	}),
	------------------------------------------------------------------ My Hero
	hero("OneForAll", "MyHeroAcademia", "Rare", "One For All", "全身常時", "ยิ้มไว้ แล้วค่อยต่อย", "2DE191", "E13741", {
		Q = { Id = "Blackwhip", Name = "Blackwhip", Kanji = "黒鞭", Cast = 1.8, Hit = 1.3, Color = "23C391", Blurb = "แส้ดึงบล็อกมารวมกันแล้วบดขยี้" },
		E = { Id = "DelawareSmash", Name = "Fa Jin: Delaware Smash", Kanji = "発勁", Cast = 1.7, Hit = 1.3, Color = "55F5AF", Blurb = "ดีดนิ้วครั้งเดียว ลมแรงดั่งพายุ" },
		R = { Id = "DetroitSmash", Name = "Detroit Smash", Kanji = "100%", Cast = 4.7, Hit = 3.6, Color = "32EB9B", Blurb = "พลังเต็มร้อย แค่แรงลมก็พังบล็อก" },
	}),
	hero("ExplosionKing", "MyHeroAcademia", "Common", "Explosion King", "爆殺王", "ดัง ดังกว่า ดังที่สุด", "FF7823", "FFD741", {
		Q = { Id = "ApShot", Name = "AP Shot", Kanji = "徹甲弾", Cast = 1.5, Hit = 1.15, Color = "FFA52D", Blurb = "กระสุนเจาะเกราะ พุ่งตรงไม่มีเบี้ยว" },
		E = { Id = "StunGrenade", Name = "Stun Grenade", Kanji = "閃光弾", Cast = 1.6, Hit = 1.3, Color = "FFE15F", Blurb = "ระเบิดแสงสองลูก ที่นี่กับที่บอส" },
		R = { Id = "HowitzerImpact", Name = "Howitzer Impact", Kanji = "榴弾砲着弾", Cast = 4.7, Hit = 3.6, Color = "FF5F19", Blurb = "หมุนเป็นพายุไฟแล้วพุ่งลงไป" },
	}),
	hero("HalfColdHalfHot", "MyHeroAcademia", "Epic", "Half-Cold Half-Hot", "半冷半燃", "พลังของเขาเอง ทั้งสองซีก", "5AD2FF", "FF5F28", {
		Q = { Id = "IceWall", Name = "Heaven-Piercing Ice", Kanji = "穿天氷壁", Cast = 1.7, Hit = 1.2, Color = "73E1FF", Blurb = "แช่แข็งบล็อก แตกแล้วโดนตัวข้างๆ ด้วย" },
		E = { Id = "FlashfreezeHeatwave", Name = "Flashfreeze Heatwave", Kanji = "膨冷熱波", Cast = 1.9, Hit = 1.4, Color = "FF7D41", Blurb = "ร้อนฉับพลัน ของที่แข็งอยู่ระเบิดหมด" },
		R = { Id = "PhosphorAegir", Name = "Phosphor: Glacial Aegir", Kanji = "赫灼熱拳 • 燐", Cast = 4.9, Hit = 3.7, Color = "55CDFF", Blurb = "น้ำแข็งกับไฟพร้อมกันในแวบเดียว" },
	}),
	hero("SymbolOfPeace", "MyHeroAcademia", "Legendary", "Symbol of Peace", "平和の象徴", "ไม่ต้องกลัวแล้ว เพราะเขามาแล้ว!", "FFCD37", "2D7DF5", {
		Q = { Id = "TexasSmash", Name = "Texas Smash", Kanji = "テキサス", Cast = 1.5, Hit = 1.2, Color = "FFD746", Blurb = "หมัดเดียว ลมล้วนๆ พุ่งขึ้นไป" },
		E = { Id = "CarolinaSmash", Name = "Carolina Smash", Kanji = "カロライナ", Cast = 1.7, Hit = 1.35, Color = "5A9BFF", Blurb = "สับไขว้กลางอากาศแล้วระเบิด" },
		R = { Id = "UnitedStatesSmash", Name = "United States of Smash", Kanji = "合衆国", Cast = 5.0, Hit = 3.9, Color = "FFC82D", Blurb = "แรงทั้งหมดที่มี ในหมัดเดียว" },
	}),
}

local crewById = {}
for _, c in CREWS do
	crewById[c.Id] = c
end

return { Heroes = HEROES, Crews = CREWS, CrewById = crewById }
