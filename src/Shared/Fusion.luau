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
}

local Fusion = {}

Fusion.WINDOW = 3.0 -- seconds the team has to join

Fusion.ElementOf = {
	BlazingBrother = "Fire", FlameChef = "Fire", BlastHothead = "Fire", FrostfireProdigy = "Fire", CrimsonMoon = "Fire",
	MaskedNinja = "Lightning", CrimsonAvenger = "Lightning", ShadowSummoner = "Lightning",
	TriplePirate = "Slash", CurseTyrant = "Slash",
	RubberCaptain = "Punch", PinkBrawler = "Punch", GreenHeir = "Punch", GoldenChampion = "Punch",
	BlindfoldMage = "Energy", FoxRascal = "Energy",
} :: { [string]: Element }

local KANJI: { [Element]: string } = { Fire = "炎", Lightning = "雷", Slash = "斬", Punch = "拳", Energy = "気" }
local GOLD = hex("FFD75A")

-- pairs with a history get a scene of their own and hit a little harder
local SPECIAL = {
	{ "RubberCaptain", "TriplePirate", Id = "NineSwordFist", Name = "หมัดเก้าดาบ", Kanji = "九刀拳", Color = hex("5CF0A0") },
	{ "FoxRascal", "CrimsonAvenger", Id = "FoxSpiritArrow", Name = "ศรจิ้งจอกเพลิง", Kanji = "狐霊の矢", Color = hex("B06CFF") },
	{ "BlindfoldMage", "CurseTyrant", Id = "DomainClash", Name = "ปะทะเขตแดน", Kanji = "領域衝突", Color = hex("E0489A") },
	{ "GreenHeir", "GoldenChampion", Id = "DoubleSmash", Name = "Double Smash", Kanji = "双撃", Color = hex("FFD746") },
}
Fusion.Special = SPECIAL

local function specialOf(a: string, b: string): any?
	for _, s in SPECIAL do
		if (s[1] == a and s[2] == b) or (s[1] == b and s[2] == a) then
			return s
		end
	end
	return nil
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
		local s = specialOf(a, b)
		return {
			Tier = 2, Id = s and s.Id or "Duo", Name = s and s.Name or "ท่ารวมคู่",
			Kanji = s and s.Kanji or `{ea == eb and "双" or KANJI[ea]}{KANJI[eb]}合体`, Color = s and s.Color or GOLD, Duration = 5,
			Hits = { { At = 4.1, Boss = s and 700 or 600 } },
			Blocks = 0, Elements = elements,
		}
	end
	local hits: { Hit } = {}
	for i = 1, n do -- one after another, then all of them as one
		table.insert(hits, { At = 0.1 + i * 0.8, Boss = 100 })
	end
	table.insert(hits, { At = n == 3 and 5.1 or 6.1, Boss = n == 3 and 500 or 600 })
	return {
		Tier = n, Id = "Team", Name = "ท่าปิดฉากทั้งทีม", Kanji = "全員合体", Color = GOLD, Duration = n == 3 and 6 or 7,
		Hits = hits, Blocks = 3, Elements = {},
	}
end

-- How much of an element's effect there is: two of a kind make it half as big again.
function Fusion.Size(base: number, boost: boolean): number
	return boost and math.ceil(base * 1.5) or base
end

return Fusion
