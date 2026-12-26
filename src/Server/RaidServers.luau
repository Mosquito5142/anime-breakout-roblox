--!strict
-- Every team plays on a server of its own: this moves teams there and back.
-- What happens on arrival is MatchManager's business. The travel data can be read by players, so it only
-- says who belongs together, never what anybody owns.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Stages = require(Shared:WaitForChild("Stages"))
local TeamRules = require(Shared:WaitForChild("TeamRules"))

export type Ticket = {
	Squad: { number }, -- user ids, the leader first
	Circle: number, -- where they gathered; 0 when they did not
	Stage: number,
	Vip: string?, -- the private server they came from
}

local RaidServers = {}

local TRIES = 3
local GIVE_UP = 40 -- seconds: a player who is still here by then is not going

local pdm: any = nil
type Trip = { options: TeleportOptions, tries: number, onStay: (Player) -> () }
local trips: { [Player]: Trip } = {}

local function stay(player: Player)
	local trip = trips[player]
	if trip then
		trips[player] = nil
		pdm.Reclaim(player)
		trip.onStay(player)
	end
end

-- Saves first, then moves everybody in one go. False: nobody left, and this server keeps their saves.
local function send(team: { Player }, options: TeleportOptions, onStay: (Player) -> ()): boolean
	local left, safe = #team, true
	for _, p in team do
		task.spawn(function()
			if not pdm.Release(p) then
				safe = false
			end
			left -= 1
		end)
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 15 do
		task.wait(0.05)
	end

	if left == 0 and safe then
		for try = 1, TRIES do
			local group = {}
			for _, p in team do
				if p.Parent == Players then
					table.insert(group, p)
					trips[p] = { options = options, tries = 1, onStay = onStay }
				end
			end
			if #group == 0 then
				return true
			end
			local ok, err = pcall(function()
				TeleportService:TeleportAsync(game.PlaceId, group, options)
			end)
			if ok then
				for _, p in group do
					local trip = trips[p]
					task.delay(GIVE_UP, function()
						if trip and trips[p] == trip and p.Parent == Players then
							stay(p)
						end
					end)
				end
				return true
			end
			warn("[RaidServers] " .. tostring(err))
			task.wait(try)
		end
	end
	for _, p in team do
		trips[p] = nil
		pdm.Reclaim(p)
	end
	return false
end

function RaidServers.ToRaid(team: { Player }, circle: number, stage: number, onStay: (Player) -> ()): boolean
	local ticket: Ticket = { Squad = {}, Circle = circle, Stage = stage, Vip = game.PrivateServerOwnerId ~= 0 and game.PrivateServerId or nil }
	for i, p in team do
		ticket.Squad[i] = p.UserId
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ Raid = ticket })
	return send(team, options, onStay)
end

function RaidServers.ToLobby(team: { Player }, ticket: Ticket, onStay: (Player) -> ()): boolean
	local options = Instance.new("TeleportOptions")
	if ticket.Vip then
		options.VipServerId = ticket.Vip
	end
	options:SetTeleportData({ Home = ticket.Circle })
	return send(team, options, onStay)
end

local function travelData(player: Player): any
	local join = player:GetJoinData()
	if not RunService:IsStudio() and join.SourcePlaceId ~= game.PlaceId then
		return {} -- another experience can send people here with whatever it likes
	end
	return type(join.TeleportData) == "table" and join.TeleportData or {}
end

local function isFiniteInt(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) ~= math.huge and v == math.floor(v)
end

-- The raid this player was sent here for, if this really is a raid server.
function RaidServers.TicketOf(player: Player): Ticket?
	local raid = travelData(player).Raid
	if type(raid) ~= "table" or type(raid.Squad) ~= "table" or #raid.Squad == 0 then
		return nil
	end
	if not RunService:IsStudio() and (game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0) then
		return nil -- Studio's test servers have no id, so there the ticket has to do
	end
	local cleanSquad: { number } = {}
	for i = 1, math.min(#raid.Squad, TeamRules.MAX_PLAYERS) do
		local uid = raid.Squad[i]
		if isFiniteInt(uid) and uid > 0 and not table.find(cleanSquad, uid) then
			table.insert(cleanSquad, uid)
		end
	end
	if #cleanSquad == 0 then
		return nil
	end
	local stageNum = tonumber(raid.Stage)
	local stage = (isFiniteInt(stageNum) and stageNum and stageNum >= 1 and stageNum <= #Stages.List) and Stages.List[stageNum] or nil
	local circleNum = tonumber(raid.Circle)
	local cleanCircle = (isFiniteInt(circleNum) and circleNum and circleNum >= 0) and circleNum or 0
	return { Squad = cleanSquad, Circle = cleanCircle, Stage = stage and stage.Ready and stage.Id or 1, Vip = type(raid.Vip) == "string" and raid.Vip or nil }
end

-- The circle a player coming home left from.
function RaidServers.HomeOf(player: Player): number?
	local home = travelData(player).Home
	return (isFiniteInt(home) and home >= 1) and home or nil
end

function RaidServers.Init(playerData: any)
	pdm = playerData
	TeleportService.TeleportInitFailed:Connect(function(player: Player, result: Enum.TeleportResult, message: string)
		local trip = trips[player]
		if not trip then
			return
		end
		warn(`[RaidServers] {result.Name}: {message}`)
		trip.tries += 1
		if trip.tries > TRIES then
			stay(player)
			return
		end
		task.wait(result == Enum.TeleportResult.Flooded and 15 or 1)
		if trips[player] == trip and player.Parent == Players then
			local ok = pcall(function()
				TeleportService:TeleportAsync(game.PlaceId, { player }, trip.options)
			end)
			if not ok then
				stay(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		trips[player] = nil
	end)
end

return RaidServers
