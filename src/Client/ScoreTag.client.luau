--!strict
-- Over everybody's head: the best score of a single match (nobody has one before their first win), and above it the
-- [VIP] and [HERO] tags of those who bought them. The tags are for the lobby only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local GOLD, INK = Color3.fromRGB(255, 205, 66), Color3.fromRGB(18, 13, 28)
local SEEN_FROM = 50 -- studs; the match camera is further away, so nothing covers the shields

local inMatch = false
local redraw = Instance.new("BindableEvent")
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
	local state = type(payload) == "table" and (payload.State or payload.state)
	if state and (state == "Playing") ~= inMatch then
		inMatch = state == "Playing"
		redraw:Fire()
	end
end)

local function wearTags(player: Player, head: Instance)
	local board = Instance.new("BillboardGui")
	board.Name, board.MaxDistance, board.LightInfluence = "PerkTag", SEEN_FROM, 0
	board.Size, board.StudsOffsetWorldSpace = UDim2.fromScale(7, 1.1), Vector3.new(0, 4.25, 0) -- above the score
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency, text.Size = 1, UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.TextColor3, text.RichText = Enum.Font.GothamBlack, true, GOLD, true
	text.Parent = board
	local edge = Instance.new("UIStroke")
	edge.Thickness, edge.Color = 2, INK
	edge.Parent = text
	local function draw()
		local tags = {}
		if player:GetAttribute("Pass_VIP") == true then
			table.insert(tags, "[VIP]")
		end
		if player:GetAttribute("Sub_MonthlyHeroPass") == true then
			table.insert(tags, '<font color="#FF7D98">[HERO]</font>')
		end
		text.Text = table.concat(tags, " ")
		board.Enabled = #tags > 0 and not inMatch
	end
	draw()
	local watch = {
		player:GetAttributeChangedSignal("Pass_VIP"):Connect(draw),
		player:GetAttributeChangedSignal("Sub_MonthlyHeroPass"):Connect(draw),
		redraw.Event:Connect(draw),
	}
	board.Destroying:Connect(function()
		for _, c in watch do
			c:Disconnect()
		end
	end)
	board.Parent = head
end

local function wear(player: Player, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head then
		return
	end
	local board = Instance.new("BillboardGui")
	board.Name, board.MaxDistance, board.LightInfluence = "ScoreTag", SEEN_FROM, 0
	board.Size, board.StudsOffsetWorldSpace = UDim2.fromScale(6, 1), Vector3.new(0, 3.1, 0) -- above the name
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency, text.Size = 1, UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.TextColor3 = Enum.Font.GothamBlack, true, GOLD
	text.Parent = board
	local edge = Instance.new("UIStroke")
	edge.Thickness, edge.Color = 2, INK
	edge.Parent = text
	local function draw()
		local best = player:GetAttribute("Best") or 0
		board.Enabled = best > 0
		text.Text = "★ " .. Stages.Points(best)
	end
	draw()
	local watch = player:GetAttributeChangedSignal("Best"):Connect(draw)
	board.Destroying:Connect(function()
		watch:Disconnect()
	end)
	board.Parent = head
	wearTags(player, head)
end

local function follow(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		wear(player, character)
	end)
	if player.Character then
		wear(player, player.Character)
	end
end
Players.PlayerAdded:Connect(follow)
for _, player in Players:GetPlayers() do
	task.spawn(follow, player)
end
