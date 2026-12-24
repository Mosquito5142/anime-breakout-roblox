--!strict
-- The two Top 10 boards of the plaza: best single match alone, and best single match of a team (the team is the
-- entry, whoever its members are). Shared by every server through ordered data stores; Client/TopBoard draws what
-- is published here, as JSON in the attributes Solo and Team of ReplicatedStorage.TopScores.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local Leaderboard = { SIZE = 10 }

local REFRESH = 60
local TRIES = 4
local VERSION = GameConfig.TEST_MODE and "Test1" or "v1" -- scores from the testing phase never reach the real boards

type Kind = "Solo" | "Team"
type Row = { key: string, score: number }

local rows: { [string]: { Row } } = { Solo = {}, Team = {} }
local stores: { [string]: OrderedDataStore } = {}
local names: { [number]: string } = {}
local writing = 0
local board = Instance.new("Folder")
board.Name = "TopScores"

local function idsOf(key: string): { number }
	local ids = {}
	for id in key:gmatch("%d+") do
		table.insert(ids, tonumber(id) :: number)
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
		for _, info in ok and infos or {} do
			names[info.Id] = info.DisplayName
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
	local store = stores[kind]
	if not store then
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, Leaderboard.SIZE):GetCurrentPage()
	end)
	if not ok then
		return -- the last list stays up
	end
	local list: { Row } = {}
	for i, e in page do
		list[i] = { key = e.key, score = e.value }
	end
	learnNames(list)
	rows[kind] = list
	publish(kind)
end

-- A match that counts is over. `players`: everybody who was there at the end.
function Leaderboard.Submit(players: { Player }, team: boolean, score: number)
	score = math.floor(score)
	if #players == 0 or score <= 0 then
		return
	end
	local kind = team and "Team" or "Solo"
	local ids = {}
	for i, p in players do
		ids[i] = p.UserId
		names[p.UserId] = p.DisplayName
	end
	local key = Leaderboard.KeyOf(ids)
	rows[kind] = Leaderboard.Merge(rows[kind], key, score) -- up at once, without waiting for the store
	publish(kind)
	local store = stores[kind]
	if not store then
		return
	end
	writing += 1
	task.spawn(function()
		for try = 1, TRIES do
			local ok = pcall(function()
				store:UpdateAsync(key, function(old: any)
					return (type(old) ~= "number" or score > old) and score or nil
				end)
			end)
			if ok then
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
		while true do
			for kind in rows do
				refresh(kind)
			end
			task.wait(REFRESH)
		end
	end)
	game:BindToClose(function()
		local untilT = os.clock() + 20
		while writing > 0 and os.clock() < untilT do
			task.wait(0.1)
		end
	end)
end

return Leaderboard
