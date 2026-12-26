local function swap(src, a, b) local i, j = string.find(src, a, 1, true) assert(i, "not in the source: " .. a)
	local r = "" local at = 1 while i do r ..= string.sub(src, at, i - 1) .. b at = j + 1 i, j = string.find(src, a, at, true) end return r .. string.sub(src, at) end

local V=game.ServerScriptService.Server
for count = 1, 12 do
	local c = V.PlayerDataManager:Clone() local s, me = c.Source, "_G.Sec" .. count
	s = swap(s, "return DataStoreService:GetDataStore(DATASTORE_NAME)", me .. ".name = DATASTORE_NAME return " .. me .. ".store")
	s = swap(s, "Players:GetPlayerByUserId(userId)", me .. ".players[userId]")
	s = swap(s, "RunService:IsStudio()", "false")
	s = swap(s, "MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)", me .. ".owns[player.UserId .. '_' .. pass.PassId] == true")
	s = swap(s, "(Remotes.Notice :: RemoteEvent):FireClient(player, message)", me .. ".said = message") -- pretend players hear nothing
	s = swap(s, "Players.PlayerRemoving:Connect(", me .. ".onLeave(")
	s = swap(s, "MarketplaceService.PromptGamePassPurchaseFinished:Connect(", me .. ".onPass(")
	s = swap(s, "Players.PlayerAdded:Connect(", me .. ".nop(")
	s = swap(s, "ipairs(Players:GetPlayers())", "ipairs({})")
	s = swap(s, "\t;(Remotes.SetAudio :: RemoteEvent).OnServerEvent", "\tdo return end\n\t;(Remotes.SetAudio :: RemoteEvent).OnServerEvent")
	c.Source, c.Name, c.Parent = s, "SecPDM" .. count, V
end
local c = V.Leaderboard:Clone() c.Source = swap(c.Source, "local Leaderboard = {", "local Leaderboard = { VERSION = (GameConfig.TEST_MODE == true and 'Test1' or 'v1'),") c.Name = "SecBoard" c.Parent = V
return "copies made"
