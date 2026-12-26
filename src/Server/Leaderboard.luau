--!strict
-- The two Top 10 boards of the plaza: best single match alone, and best single match of a team (the team is the
-- entry, whoever its members are). Shared by every server through ordered data stores; Client/TopBoard draws what
-- is published here, as JSON in the attributes Solo and Team of ReplicatedStorage.TopScores.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local Leaderboard = { SIZE = 10 }

local REFRESH = 60
local TRIES = 4
local MAX_VALID_SCORE = 50_000_000 -- upper sanity bound for a single match score
local MAX_TEAM_SIZE = 4
local VERSION = if GameConfig.TEST_MODE == true then "Test1" else "v1" -- scores from the testing phase never reach the real boards

local function isValidScore(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge and v > 0 and v <= MAX_VALID_SCORE
end

type Kind = "Solo" | "Team"
type Row = { key: string, score: number }

local rows: { [string]: { Row } } = { Solo = {}, Team = {} }
local localBest: { [string]: { [string]: number } } = { Solo = {}, Team = {} }
local stores: { [string]: OrderedDataStore } = {}
local storeOffline = false
local names: { [number]: string } = {}
local writing = 0
local board = Instance.new("Folder")
board.Name = "TopScores"

local function isApiBlocked(err: any): boolean
	local msg = tostring(err):lower()
	return msg:find("studio access", 1, true) ~= nil
		or msg:find("api services", 1, true) ~= nil
		or msg:find("403", 1, true) ~= nil
end

local function idsOf(key: string): { number }
	local ids = {}
	for id in key:gmatch("%-?%d+") do
		local n = tonumber(id)
		if n then
			table.insert(ids, n)
		end
	end
	return ids
end

local function learnNames(list: { Row })
	local ask, asked = {}, {}
	for _, r in list do
		for _, id in idsOf(r.key) do
			if id > 0 and not names[id] and not asked[id] then
				asked[id] = true
				table.insert(ask, id)
			end
		end
	end
	if #ask > 0 then
		local ok, infos = pcall(function()
			return UserService:GetUserInfosByUserIdsAsync(ask)
		end)
		if ok and type(infos) == "table" then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

local function publish(kind: string)
	local out = {}
	for i, r in rows[kind] do
		local who, ids = {}, idsOf(r.key)
		for k, id in ids do
			who[k] = names[id] or "Player"
		end
		out[i] = { Name = table.concat(who, ", "), Score = r.score, Ids = ids }
	end
	board:SetAttribute(kind, HttpService:JSONEncode(out))
end

-- Keeps one row for each key, the best first.
function Leaderboard.Merge(list: { Row }, key: string, score: number): { Row }
	local out: { Row } = {}
	local best = score
	for _, r in list do
		if r.key == key then
			best = math.max(best, r.score)
		else
			table.insert(out, r)
		end
	end
	table.insert(out, { key = key, score = best })
	table.sort(out, function(a, b)
		return a.score > b.score or a.score == b.score and a.key < b.key
	end)
	for i = #out, Leaderboard.SIZE + 1, -1 do
		out[i] = nil
	end
	return out
end

function Leaderboard.KeyOf(userIds: { number }): string
	local ids = table.clone(userIds)
	table.sort(ids)
	return table.concat(ids, "_")
end

local function refresh(kind: string)
	if storeOffline then
		return
	end
	local store = stores[kind]
	if not store then
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, Leaderboard.SIZE):GetCurrentPage()
	end)
	if not ok then
		if RunService:IsStudio() and isApiBlocked(page) then
			storeOffline = true
		end
		return -- the last list stays up
	end
	local list: { Row } = {}
	for _, e in page do
		if type(e.key) == "string" and isValidScore(e.value) then
			table.insert(list, { key = e.key, score = math.floor(e.value) })
		end
	end
	-- Keep locally submitted scores visible even before OrderedDataStore eventual consistency catches up
	for key, score in localBest[kind] do
		list = Leaderboard.Merge(list, key, score)
	end
	learnNames(list)
	rows[kind] = list
	publish(kind)
end

-- Server-internal only (never exposed to clients). A match that counts is over. `players`: everybody who was there at the end.
function Leaderboard.Submit(players: { Player }, team: boolean, score: number)
	if type(players) ~= "table" or #players == 0 or #players > MAX_TEAM_SIZE then
		return
	end
	if type(team) ~= "boolean" then
		return
	end
	if not isValidScore(score) then
		if type(score) ~= "number" or score ~= score or score == math.huge or score > MAX_VALID_SCORE then
			warn(string.format("[Leaderboard] Rejected invalid score submission: %s", tostring(score)))
		end
		return
	end
	score = math.floor(score)
	if score <= 0 then
		return
	end
	local kind = team and "Team" or "Solo"
	local ids: { number } = {}
	local seen: { [number]: boolean } = {}
	for _, p in players do
		if typeof(p) == "Instance" and p:IsA("Player") and not seen[p.UserId] then
			seen[p.UserId] = true
			table.insert(ids, p.UserId)
			names[p.UserId] = p.DisplayName
		end
	end
	if #ids == 0 then
		return
	end
	local key = Leaderboard.KeyOf(ids)
	local prev = localBest[kind][key]
	if not prev or score > prev then
		localBest[kind][key] = score
	end
	rows[kind] = Leaderboard.Merge(rows[kind], key, score) -- up at once, without waiting for the store
	publish(kind)
	if storeOffline then
		return
	end
	local store = stores[kind]
	if not store then
		return
	end
	writing += 1
	task.spawn(function()
		for try = 1, TRIES do
			local ok, err = pcall(function()
				store:UpdateAsync(key, function(old: any)
					return (type(old) ~= "number" or score > old) and score or nil
				end)
			end)
			if ok then
				break
			end
			if RunService:IsStudio() and isApiBlocked(err) then
				storeOffline = true
				break
			end
			task.wait(2 ^ try)
		end
		writing -= 1
	end)
end

function Leaderboard.Init()
	board.Parent = ReplicatedStorage
	for kind in rows do
		publish(kind)
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(`AnimeBreakout_Top_{kind}_{VERSION}`)
		end)
		if ok then
			stores[kind] = store
		end
	end
	task.spawn(function()
		while not storeOffline do
			for kind in rows do
				refresh(kind)
			end
			task.wait(REFRESH)
		end
	end)
	game:BindToClose(function()
		local untilT = os.clock() + (RunService:IsStudio() and 3 or 20)
		while writing > 0 and os.clock() < untilT do
			task.wait(0.1)
		end
	end)
end

return Leaderboard
