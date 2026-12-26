--!strict
-- Networking contract for Hero Brick Breaker
-- Creates ReplicatedStorage.Remotes on Server; waits for them on Client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local REMOTE_EVENTS = {
	"PaddleInput",
	"TriggerDash",
	"TriggerUltimate",
	"TriggerTeamSync",
	"GameStateUpdate",
	"VFXEvent",
	"BossAttackWarning",
	"QuickStartSolo",
	"LeaveQueue",
	"SetCircleSize",
	"SetCircleStage",
	"CutsceneEvent",
	"SetAudio",
	"Notice",
	"TestEnergy",
	"FusionVote",
	"ToggleSpectate",
	"LeaveMatch",
}

local REMOTE_FUNCTIONS = {
	"GetProfile",
	"RollGacha",
	"RollHero",
	"EquipBallStyle",
	"EquipHero",
	"AwakenHero",
	"ConvertDupeToShards",
	"SetBannerTarget",
	"ClaimStarterPull",
}

local Remotes: { [string]: any } = {}
local isServer = RunService:IsServer()

local folder: Folder
if isServer then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing and existing:IsA("Folder") then
		folder = existing
	else
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end

	for _, name in ipairs(REMOTE_EVENTS) do
		local ev = folder:FindFirstChild(name)
		if not (ev and ev:IsA("RemoteEvent")) then
			ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = folder
		end
		Remotes[name] = ev
	end

	for _, name in ipairs(REMOTE_FUNCTIONS) do
		local fn = folder:FindFirstChild(name)
		if not (fn and fn:IsA("RemoteFunction")) then
			fn = Instance.new("RemoteFunction")
			fn.Name = name
			fn.Parent = folder
		end
		Remotes[name] = fn
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder

	for _, name in ipairs(REMOTE_EVENTS) do
		Remotes[name] = folder:WaitForChild(name)
	end

	for _, name in ipairs(REMOTE_FUNCTIONS) do
		Remotes[name] = folder:WaitForChild(name)
	end
end

Remotes.Folder = folder

function Remotes.Get()
	return Remotes
end

return Remotes
