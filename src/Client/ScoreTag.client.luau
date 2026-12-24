--!strict
-- Everybody's best score of a single match, over their head. Nobody has one before their first win.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))

local GOLD, INK = Color3.fromRGB(255, 205, 66), Color3.fromRGB(18, 13, 28)
local SEEN_FROM = 50 -- studs; the match camera is further away, so nothing covers the shields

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
