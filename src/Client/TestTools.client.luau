--!strict
-- Testing phase only (GameConfig.TEST_MODE): a button in the match that keeps the energy and the fusion gauge full.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
if not GameConfig.TEST_MODE then
	return
end

local INK, SIGN, TEXT = Color3.fromRGB(18, 13, 28), Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.Enabled, gui.DisplayOrder = "TestTools", false, false, 5
local b = Instance.new("TextButton")
b.Name, b.AnchorPoint, b.Position, b.Size = "Energy", Vector2.new(1, 0.5), UDim2.new(1, -16, 0.30, 0), UDim2.fromOffset(116, 46)
b.Font, b.TextSize, b.AutoButtonColor = Enum.Font.GothamBold, 14, false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = b
b.Parent = gui

local on = false
local function draw()
	b.Text = on and "พลังเต็มตลอด\nเปิดอยู่" or "พลังเต็มตลอด\nปิดอยู่"
	b.BackgroundColor3, b.TextColor3 = on and SIGN or INK, on and INK or TEXT
end
draw()
b.Activated:Connect(function()
	on = not on
	draw()
	;(Remotes.TestEnergy :: RemoteEvent):FireServer(on)
end)
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	gui.Enabled = p.State == "Playing" and not p.Spectating
end)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
