--!strict
-- Everything that depends on the stage and on how many people started the match. Two or more is a team match.
-- The count is taken once, at the start: somebody leaving does not change the rules mid-raid.

local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
local Stages = require(script.Parent:WaitForChild("Stages"))

export type Rules = {
	Stage: Stages.Stage,
	BallMax: number,
	Players: number,
	Team: boolean,
	Hearts: number,
	PaddleWidth: number,
	PaddleSpeed: number, -- grows with the stage's ball, so a return that can be reached in LV1 can be in LV3
	ReachX: number, -- how far the middle of a shield can go to either side
	BossHP: number,
	Step: number, -- damage that makes a stage without an end one step harder; for the others all of the boss
	GaugeMult: number,
	RespawnDelay: number,
	ExtraMeteors: number,
	BounceHitstop: boolean,
}

local TeamRules = {}

TeamRules.MAX_PLAYERS = 4
TeamRules.LAUNCH_GAP = 1.0 -- seconds between the first balls of a team
TeamRules.EDGE_X = 29 -- the outer edge of a shield stops here, one stud short of the wall

-- One look per seat, never per hero: two players may bring the same one.
TeamRules.Seats = {
	{ Tag = "P1", Color = Color3.fromHex("38B6FF") },
	{ Tag = "P2", Color = Color3.fromHex("FF9A2E") },
	{ Tag = "P3", Color = Color3.fromHex("4BE36B") },
	{ Tag = "P4", Color = Color3.fromHex("FF6FCF") },
}

local HEARTS = { 5, 7, 9, 11 }
local WIDTH = { 10, 8.5, 7.5, 6.5 }
local GAUGE = { 1, 0.65, 0.5, 0.4 }
-- Measured, not multiplied: each extra ball adds less than a whole player's damage. These keep the fight
-- about as long as a solo one.
local BOSS_HP = { 1, 1.84, 2.4, 2.96 } -- times the health of the stage

function TeamRules.For(players: number, stageId: number?): Rules
	local stage = Stages.List[stageId or 1]
	local n = math.clamp(math.floor(players), 1, TeamRules.MAX_PLAYERS)
	return {
		Stage = stage,
		BallMax = stage.BallMax,
		Players = n,
		Team = n > 1,
		Hearts = HEARTS[n],
		PaddleWidth = WIDTH[n],
		PaddleSpeed = GameConfig.PADDLE_MOVE_SPEED * stage.BallMax / GameConfig.BALL_MAX_SPEED,
		ReachX = TeamRules.EDGE_X - WIDTH[n] / 2,
		BossHP = math.floor(stage.HP * BOSS_HP[n] + 0.5),
		Step = math.floor((stage.Step or stage.HP) * BOSS_HP[n] + 0.5),
		GaugeMult = GAUGE[n],
		RespawnDelay = n > 1 and 3 or 1.5,
		ExtraMeteors = n >= 3 and 1 or 0,
		BounceHitstop = n == 1, -- hitstop slows the whole street, four balls would make it stutter
	}
end

return TeamRules
