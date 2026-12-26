-- the copy of PlayerDataManager that mon_data.luau tests
local function swap(src, a, b) local i, j = string.find(src, a, 1, true) assert(i, "not in the source: " .. a)
	local r, at = "", 1 while i do r ..= string.sub(src, at, i - 1) .. b at = j + 1 i, j = string.find(src, a, at, true) end return r .. string.sub(src, at) end
local V = game.ServerScriptService.Server
local c = V.PlayerDataManager:Clone() local s, me = c.Source, "_G.Mon"
s = swap(s, "return DataStoreService:GetDataStore(DATASTORE_NAME)", "return " .. me .. ".store")
s = swap(s, "Players:GetPlayerByUserId(userId)", me .. ".players[userId]")
s = swap(s, "RunService:IsStudio()", "false")
s = swap(s, "MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)", me .. ".owns[player.UserId .. '_' .. pass.PassId] == true")
s = swap(s, "MarketplaceService:GetUserSubscriptionStatusAsync(player, sub.SubscriptionId)", "{ IsSubscribed = " .. me .. ".sub[player.UserId] == true }")
s = swap(s, "PolicyService:GetPolicyInfoForPlayerAsync(player)", "{ ArePaidRandomItemsRestricted = " .. me .. ".policy[player.UserId] }")
s = swap(s, "(Remotes.Notice :: RemoteEvent):FireClient(player, message)", "table.insert(" .. me .. ".says, message)")
s = swap(s, '(Remotes.Notice :: RemoteEvent):FireClient(player, "โหลด', 'table.insert(' .. me .. '.says, "โหลด')
s = swap(s, 'os.date("!%Y-%m-%d") :: string', me .. ".day")
s = swap(s, "Players.PlayerRemoving:Connect(", me .. ".onLeave(")
s = swap(s, "MarketplaceService.PromptGamePassPurchaseFinished:Connect(", me .. ".onPass(")
s = swap(s, "Players.PlayerAdded:Connect(", me .. ".onAdd(")
s = swap(s, "ipairs(Players:GetPlayers())", "ipairs({})")
s = swap(s, "\t;(Remotes.SetAudio :: RemoteEvent).OnServerEvent", "\tdo return end\n\t;(Remotes.SetAudio :: RemoteEvent).OnServerEvent")
c.Source, c.Name, c.Parent = s, "MonPDM", V
return "copy made"
