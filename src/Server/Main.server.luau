--!strict
-- Server entry point for Anime Breakout: Ninja Valley (Phase 1 MVP)
-- Assumes this Script lives under ServerScriptService.Server alongside the server modules,
-- and Shared modules live under ReplicatedStorage.Shared.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Initialize Shared Remotes first so clients can WaitForChild cleanly
local Shared = ReplicatedStorage:WaitForChild("Shared")
local _Remotes = require(Shared:WaitForChild("Remotes"))

local ServerFolder = script.Parent
local PlayerDataManager = require(ServerFolder:WaitForChild("PlayerDataManager"))
local MatchManager = require(ServerFolder:WaitForChild("MatchManager"))

PlayerDataManager.Init()
MatchManager.Init(PlayerDataManager)

print("[AnimeBreakout] Server initialized cleanly (PlayerDataManager + MatchManager + BreakoutEngine + BossAI).")
