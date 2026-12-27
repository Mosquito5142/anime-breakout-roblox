--!strict
-- What can be earned in a day. The quests are the main income; matches themselves pay a little, up to a cap,
-- so leaving the game running all night earns nothing. A full day comes to 300 coins (2 Hero Summons/day).
-- To make everybody richer or poorer, change the Coins here, BONUS and MATCH_CAP.
local Daily = {}

export type Quest = { Id: string, Text: string, Goal: number, Coins: number }
export type Deeds = { [string]: number }

Daily.MATCH_CAP = 80 -- coins a day from playing matches
Daily.BONUS = 50 -- for finishing every quest of the day
Daily.LOSS_SHARE = 0.35 -- a lost match pays at most this share of a win, by how far the boss got down
Daily.TOOK_PART = 0.1 -- share of a player's part of the boss they must have dealt for a match to count

local ALWAYS: { Quest } = {
	{ Id = "Play", Text = "Battle the boss 3 times", Goal = 3, Coins = 45 },
	{ Id = "Win", Text = "Defeat the boss 1 time", Goal = 1, Coins = 45 },
}
-- one of each pair a day; the four combinations take turns
local TURNS: { { Quest } } = {
	{
		{ Id = "Damage", Text = "Deal 6,000 total boss damage", Goal = 6000, Coins = 40 },
		{ Id = "Casts", Text = "Use R Ultimate 8 times", Goal = 8, Coins = 40 },
	},
	{
		{ Id = "Dodges", Text = "Dash-dodge boss attacks 5 times", Goal = 5, Coins = 40 },
		{ Id = "Blocks", Text = "Destroy 80 blocks", Goal = 80, Coins = 40 },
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
