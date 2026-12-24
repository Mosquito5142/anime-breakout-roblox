--!strict
-- Who did what in a match, and who was its MVP. Numbers only: nothing here touches the game.
local MatchStats = {}
MatchStats.__index = MatchStats

MatchStats.SAVE_DISTANCE = 10 -- the owner's shield was further than this from the ball: they could not have had it

export type Row = { Seat: number, HeroId: string, Name: string, UserId: number, Damage: number, Passes: number, Saves: number, Mvp: boolean }

function MatchStats.new()
	return setmetatable({ by = {} :: { [Player]: { damage: number, passes: number, saves: number, casts: number, dodges: number, blocks: number } } }, MatchStats)
end

local function of(self: any, player: Player): any
	local s = self.by[player]
	if not s then
		s = { damage = 0, passes = 0, saves = 0, casts = 0, dodges = 0, blocks = 0 }
		self.by[player] = s
	end
	return s
end

-- `amount`: what the boss really lost. Several people share it evenly.
function MatchStats.Damage(self: any, amount: number, who: { Player })
	for _, p in who do
		of(self, p).damage += amount / #who
	end
end

-- `player` sent a friend's ball back up. ownerDistance: from the ball to the middle of its owner's shield.
function MatchStats.Pass(self: any, player: Player, ownerDistance: number)
	local s = of(self, player)
	s.passes += 1
	if ownerDistance > MatchStats.SAVE_DISTANCE then
		s.saves += 1
	end
end

-- For the daily quests: "casts" (R only), "dodges" or "blocks".
function MatchStats.Count(self: any, player: Player, what: string)
	of(self, player)[what] += 1
end

function MatchStats.Of(self: any, player: Player): any
	return of(self, player)
end

function MatchStats.Score(damage: number, passes: number, saves: number): number
	return damage / 100 + passes * 2 + saves * 4
end

-- `players`: the ones still here, { [Player] = { seat, heroId } }. One row each in seat order, one MVP;
-- the lower seat wins a tie, and a match in which nobody did anything has none.
function MatchStats.Rows(self: any, players: { [Player]: any }): { Row }
	local rows: { Row } = {}
	for p, st in players do
		local s = of(self, p)
		table.insert(rows, {
			Seat = st.seat, HeroId = st.heroId, Name = p.DisplayName, UserId = p.UserId,
			Damage = math.round(s.damage), Passes = s.passes, Saves = s.saves, Mvp = false,
		})
	end
	table.sort(rows, function(a, b)
		return a.Seat < b.Seat
	end)
	local best: Row?, top = nil, 0
	for _, r in rows do
		local score = MatchStats.Score(r.Damage, r.Passes, r.Saves)
		if score > top then
			best, top = r, score
		end
	end
	if best then
		best.Mvp = true
	end
	return rows
end

return MatchStats
