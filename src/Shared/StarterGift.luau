--!strict
-- ของขวัญผู้เล่นใหม่ (รุ่น V1): สุ่มการันตี Legendary ขึ้นไป 1 ครั้ง + ตั๋วสุ่มฟรี ใช้กับตู้ Standard เท่านั้น
-- เซิร์ฟเวอร์สุ่มจาก Odds ชุดนี้ และหน้าจอก็พิมพ์จากชุดเดียวกัน โอกาสที่เห็นจึงเป็นโอกาสจริงเสมอ
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
local ShopConfig = require(script.Parent:WaitForChild("ShopConfig"))

local StarterGift = {}

export type Odd = { Hero: any, Chance: number }

StarterGift.TICKETS = 10
StarterGift.BANNER = "Standard"
StarterGift.MIN_RARITY = "Legendary"

-- ตัวเด่นของตู้อีเวนต์ (อ่านจาก config เปลี่ยนตัวเมื่อไรก็ตามเอง)
local featured: { [string]: boolean } = {}
for _, b in GameConfig.Banners do
	if b.Featured then
		featured[b.Featured] = true
	end
end

-- ตัวที่ของขวัญให้ได้: ไม่ใช่ตัวอีเวนต์ ไม่ใช่ตัวพรีเมียมหรือตัวที่ขายเป็นพาส
local function allowed(hero: any): boolean
	return GameConfig.RarityRank[hero.Rarity] >= GameConfig.RarityRank[StarterGift.MIN_RARITY]
		and not featured[hero.Id]
		and hero.Premium ~= true
		and ShopConfig.PassById[hero.Id] == nil
end

-- น้ำหนักของแต่ละระดับเท่าตู้ Standard (รวมส่วนของตัวที่ตัดออกด้วย) แล้วแบ่งเท่ากันในระดับ
local weight: { [string]: number } = {}
local members: { [string]: { any } } = {}
for _, o in GameConfig.BannerById[StarterGift.BANNER].Odds do
	local rarity = o.Hero.Rarity
	weight[rarity] = (weight[rarity] or 0) + o.Chance
	if o.Chance > 0 and allowed(o.Hero) then
		members[rarity] = members[rarity] or {}
		table.insert(members[rarity], o.Hero)
	end
end
local total = 0
for rarity in members do
	total += weight[rarity]
end

-- โอกาสเป็นเปอร์เซ็นต์ รวมกันได้ 100
local tiers: { { Rarity: string, Chance: number } } = {}
local list: { Odd } = {}
for _, r in GameConfig.Rarities do
	local pool = members[r.Id]
	if pool then
		local chance = weight[r.Id] / total * 100
		table.insert(tiers, { Rarity = r.Id, Chance = chance })
		for _, hero in pool do
			table.insert(list, { Hero = hero, Chance = chance / #pool })
		end
	end
end
StarterGift.Tiers = table.freeze(tiers)
StarterGift.Odds = table.freeze(list)

-- `random` คืนค่าตั้งแต่ 0 ถึงน้อยกว่า 1
function StarterGift.Roll(random: () -> number): any
	local roll = random() * 100
	for _, o in list do
		roll -= o.Chance
		if roll < 0 then
			return o.Hero
		end
	end
	return list[#list].Hero
end

return table.freeze(StarterGift)
