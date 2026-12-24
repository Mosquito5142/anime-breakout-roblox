--!strict
-- What can be earned in a day. The quests are the main income; matches themselves pay a little, up to a cap,
-- so leaving the game running all night earns nothing. A full day comes to about 20 summons (two times ten).
-- To make everybody richer or poorer, change the Coins here, BONUS and MATCH_CAP.
local Daily = {}

export type Quest = { Id: string, Text: string, Goal: number, Coins: number }
export type Deeds = { [string]: number }

Daily.MATCH_CAP = 500 -- coins a day from playing matches
Daily.BONUS = 500 -- for finishing every quest of the day
Daily.LOSS_SHARE = 0.35 -- a lost match pays at most this share of a win, by how far the boss got down
Daily.TOOK_PART = 0.1 -- share of a player's part of the boss they must have dealt for a match to count

local ALWAYS: { Quest } = {
	{ Id = "Play", Text = "สู้บอส 3 ตา", Goal = 3, Coins = 450 },
	{ Id = "Win", Text = "ชนะบอส 1 ตา", Goal = 1, Coins = 450 },
}
-- one of each pair a day; the four combinations take turns
local TURNS: { { Quest } } = {
	{
		{ Id = "Damage", Text = "ทำดาเมจบอสรวม 6,000", Goal = 6000, Coins = 350 },
		{ Id = "Casts", Text = "ใช้ท่า R 8 ครั้ง", Goal = 8, Coins = 350 },
	},
	{
		{ Id = "Dodges", Text = "กดพุ่งหลบท่าบอส 5 ครั้ง", Goal = 5, Coins = 350 },
		{ Id = "Blocks", Text = "ทำลายสิ่งกีดขวาง 80 ชิ้น", Goal = 80, Coins = 350 },
	},
}

local DAY, THAILAND = 86400, 7 * 3600

-- A new day starts at midnight in Thailand.
function Daily.Today(time: number): number
	return (time + THAILAND) // DAY
end

function Daily.SecondsLeft(time: number): number
	return DAY - (time + THAILAND) % DAY
end

function Daily.Quests(day: number): { Quest }
	local list = table.clone(ALWAYS)
	table.insert(list, TURNS[1][day % 2 + 1])
	table.insert(list, TURNS[2][day // 2 % 2 + 1])
	return list
end

return Daily
