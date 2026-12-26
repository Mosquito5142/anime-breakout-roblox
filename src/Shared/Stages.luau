--!strict
-- The three stages. They share one arena size and one starting speed; what grows is the boss, its health and
-- how fast the ball may get. A stage that is not Ready is shown in the lobby but cannot be picked.
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

export type Stage = {
	Id: number,
	Name: string, -- of the boss
	Boss: string, -- key in GameConfig.Boss, once it exists
	HP: number, -- against one player
	BallMax: number,
	Score: number, -- for a win
	Coins: number, -- for a win; the harder the stage, the more
	Ready: boolean,
	Step: number?, -- a stage without an end: this much damage, by one player, is one step harder and pays Coins
}

local Stages = {}

Stages.List = {
	{ Id = 1, Name = "Yomigura", Boss = "ShadowShogun", HP = 2500, BallMax = GameConfig.BALL_MAX_SPEED, Score = 2500, Coins = 20, Ready = true },
	{ Id = 2, Name = "Shirogane", Boss = "Shirogane", HP = 5000, BallMax = 68, Score = 5000, Coins = 35, Ready = true },
	-- no end: it goes on until the hearts are gone, and the score is the damage dealt.
	{ Id = 3, Name = "Verdan", Boss = "Verdan", HP = math.huge, BallMax = 80, Score = 0, Coins = 15, Ready = true, Step = 2500 },
} :: { Stage }

-- "Open", "Soon" (not built yet) or "Locked" (the one before it has not been beaten).
-- `cleared` is the highest stage the player has won.
function Stages.Access(id: any, cleared: number): string
	local stage = type(id) == "number" and Stages.List[id]
	if not stage or not stage.Ready then
		return "Soon"
	elseif not GameConfig.TEST_MODE and cleared < stage.Id - 1 then
		return "Locked"
	end
	return "Open"
end

-- 12500 -> "12,500"
function Stages.Points(score: number): string
	local n = tonumber(score) or 0
	if n ~= n or n == math.huge or n == -math.huge then
		n = 0
	end
	local s = tostring(math.max(0, math.floor(n))):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end

return Stages
