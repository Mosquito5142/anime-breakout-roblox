--!strict
-- Looking on at a match from the lobby. The button shows while a match runs on this server; the server decides who
-- watches (MatchManager) and marks their match state with Spectating. Everything here follows that mark, so the way
-- back is the same whether they press the button, the match ends, or they step into a gathering circle.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Stages = require(Shared:WaitForChild("Stages"))
local TeamRules = require(Shared:WaitForChild("TeamRules"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local CombatHud = require(script.Parent:WaitForChild("CombatHud"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local player = Players.LocalPlayer
local V2, V = Vector2.new, Vector3.new
local INK, PLATE, WHITE = HudIcons.Ink, Color3.fromHex("251B38"), Color3.fromRGB(250, 248, 255)
local GOLD, RED = Color3.fromHex("FFD042"), Color3.fromHex("F0475A")

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "Spectate", false, true, 4
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, r), o
end
local function edge(o: Instance, color: Color3, w: number)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.ApplyStrokeMode, s.Parent = color, w, Enum.ApplyStrokeMode.Border, o
end
local function words(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.Text, l.TextSize, l.TextColor3 = 1, Enum.Font.GothamBlack, text, size, color
	l.Parent = parent
	return l
end

local asked = 0
local function ask(on: boolean)
	if os.clock() - asked < 0.35 then -- the server takes no more than that
		return
	end
	asked = os.clock();
	(Remotes.ToggleSpectate :: RemoteEvent):FireServer(on)
end

------------------------------------------------------------------ the button in the lobby, below the quests
local openHolder, open = HudIcons.Button(gui, "Watch", Color3.fromHex("38B6FF"), "ดูการแข่ง")
HudIcons.Draw(open, "Watch")
LobbyShow.Juice(open)
openHolder.Visible = false
do -- a red dot: it is on right now
	local dot = Instance.new("Frame")
	dot.Name, dot.AnchorPoint, dot.Position, dot.Size = "Live", V2(0.5, 0.5), UDim2.new(1, -5, 0, 5), UDim2.fromOffset(14, 14)
	dot.BackgroundColor3, dot.ZIndex, dot.Parent = RED, 5, open
	corner(dot, 7)
	edge(dot, INK, 2.5)
end
open.Activated:Connect(function()
	ask(true)
end)

------------------------------------------------------------------ what a spectator sees
local screen = Instance.new("Frame")
screen.Name, screen.BackgroundTransparency, screen.Size, screen.Visible = "Overlay", 1, UDim2.fromScale(1, 1), false
screen.Parent = gui

local top = Instance.new("Frame")
top.Name, top.AnchorPoint, top.Size, top.BackgroundTransparency = "Top", V2(0.5, 0), UDim2.fromOffset(440, 96), 1
top.Parent = screen
local bossBox = Instance.new("Frame")
bossBox.Name, bossBox.Size, bossBox.BackgroundTransparency, bossBox.Parent = "Boss", UDim2.new(1, 0, 0, 52), 1, top
local bossMark = Instance.new("Frame")
bossMark.Position, bossMark.Size, bossMark.Rotation, bossMark.BackgroundColor3, bossMark.Parent = UDim2.fromOffset(6, 5), UDim2.fromOffset(10, 10), 45, RED, bossBox
corner(bossMark, 2)
edge(bossMark, INK, 2)
local bossName = words(bossBox, "", 17, WHITE)
bossName.Position, bossName.Size, bossName.TextXAlignment = UDim2.fromOffset(24, 0), UDim2.new(1, -150, 0, 20), Enum.TextXAlignment.Left
bossName.TextStrokeColor3, bossName.TextStrokeTransparency = INK, 0
local phase = words(bossBox, "", 12, GOLD)
phase.AnchorPoint, phase.Position, phase.Size, phase.TextXAlignment = V2(1, 0), UDim2.new(1, -2, 0, 0), UDim2.fromOffset(120, 20), Enum.TextXAlignment.Right
phase.TextStrokeColor3, phase.TextStrokeTransparency = INK, 0
local groove = Instance.new("Frame")
groove.Position, groove.Size, groove.BackgroundColor3, groove.ClipsDescendants, groove.Parent = UDim2.fromOffset(0, 25), UDim2.new(1, 0, 0, 20), INK, true, bossBox
corner(groove, 10)
edge(groove, INK, 3)
local fill = Instance.new("Frame")
fill.Name, fill.Size, fill.Parent = "Fill", UDim2.fromScale(1, 1), groove
corner(fill, 9)
HudIcons.Bands(fill, Color3.fromHex("FF5468"), Color3.fromHex("C21F3E"), 0.55)
local hp = words(groove, "", 12, WHITE)
hp.Size, hp.ZIndex, hp.TextStrokeColor3, hp.TextStrokeTransparency = UDim2.fromScale(1, 1), 3, INK, 0.15

local badge = Instance.new("Frame")
badge.Name, badge.AnchorPoint, badge.Position, badge.Size = "Badge", V2(0.5, 0), UDim2.new(0.5, 0, 0, 62), UDim2.fromOffset(196, 30)
badge.BackgroundColor3, badge.Parent = RED, top
corner(badge, 15)
edge(badge, INK, 3)
local live = Instance.new("Frame")
live.AnchorPoint, live.Position, live.Size, live.BackgroundColor3, live.Parent = V2(0, 0.5), UDim2.new(0, 13, 0.5, 0), UDim2.fromOffset(10, 10), WHITE, badge
corner(live, 5)
local badgeText = words(badge, "กำลังรับชมการแข่ง", 15, WHITE)
badgeText.Position, badgeText.Size = UDim2.fromOffset(26, 0), UDim2.new(1, -36, 1, 0)

local left = Instance.new("Frame")
left.Name, left.BackgroundTransparency, left.Size, left.Parent = "Left", 1, UDim2.fromOffset(196, 54), screen
local hearts = CombatHud.Hearts(left, TeamRules.For(TeamRules.MAX_PLAYERS).Hearts)

-- The match stands still for its players' cutscenes. A spectator sees none, so this says what is going on.
local scene = Instance.new("Frame")
scene.Name, scene.AnchorPoint, scene.Position, scene.Size, scene.Visible = "Scene", V2(0.5, 0.5), UDim2.fromScale(0.5, 0.56), UDim2.fromOffset(360, 46), false
scene.BackgroundColor3, scene.BackgroundTransparency, scene.Parent = PLATE, 0.08, screen
corner(scene, 14)
edge(scene, INK, 3)
local sceneText = words(scene, "", 18, GOLD)
sceneText.Position, sceneText.Size, sceneText.TextTruncate = UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, 0), Enum.TextTruncate.AtEnd

local backHolder = Instance.new("Frame")
backHolder.Name, backHolder.BackgroundTransparency, backHolder.AnchorPoint, backHolder.Size = "BackHolder", 1, V2(0.5, 1), UDim2.fromOffset(220, 58)
backHolder.Parent = screen
local back = Instance.new("TextButton")
back.Name, back.AnchorPoint, back.Position, back.Size = "BackToLobby", V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
back.AutoButtonColor, back.Text = false, ""
back.Parent = backHolder
corner(back, 29)
edge(back, INK, 3)
HudIcons.Bands(back, GOLD, Color3.fromHex("E79A1C"), 0.86)
words(back, "กลับล็อบบี้", 24, INK).Size = UDim2.new(1, 0, 1, -6)
LobbyShow.Juice(back)
back.Activated:Connect(function()
	ask(false)
end)

HudIcons.OnResize(function()
	local vp, s = (Workspace.CurrentCamera :: Camera).ViewportSize, HudIcons.Scale()
	openHolder.Position = UDim2.fromOffset(20, HudIcons.LeftTop() + math.ceil((HudIcons.SIZE + HudIcons.LABEL + 16) * s))
	HudIcons.Fit(openHolder).Scale = s
	local wide = vp.X >= 860 -- room for the boss between Roblox's buttons and the sound button
	local fit = math.min(s, (vp.X - 32) / 440, wide and (vp.X / 2 - 26) / 416 or s) -- the hearts stand beside the boss there
	HudIcons.Fit(top).Scale = fit
	top.Position = UDim2.new(0.5, 0, 0, wide and 10 or HudIcons.RowBottom())
	HudIcons.Fit(left).Scale = fit
	left.Position = wide and UDim2.fromOffset(18, 62) or UDim2.fromOffset(16, HudIcons.RowBottom() + math.ceil(104 * fit))
	HudIcons.Fit(scene).Scale = fit
	HudIcons.Fit(backHolder).Scale = s
	backHolder.Position = UDim2.new(0.5, 0, 1, -18)
end)

------------------------------------------------------------------ the camera above the street
local watching = false
local ORIGIN = GameConfig.ARENA_ORIGIN
local LOOK = ORIGIN + V(0, 0, 0)
local FOV = 60
local function vantage(): CFrame
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	-- the street is 60 wide: a narrow window has to stand further back to see both kerbs
	local far = math.max(92, 42 / (math.tan(math.rad(FOV / 2)) * math.max(0.3, vp.X / math.max(1, vp.Y))))
	return CFrame.lookAt(LOOK + V(0, 0.8, 0.6).Unit * far, LOOK)
end
local shown = CFrame.identity
local function hover(dt: number)
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	CameraRig.Trauma = 0 -- the blows are not theirs
	shown = shown:Lerp(vantage(), 1 - math.exp(-dt * 2.4))
	cam.CFrame, cam.FieldOfView = shown, FOV
end
local function start()
	watching = true
	screen.Visible, openHolder.Visible = true, false
	shown = vantage() * CFrame.new(0, 0, 26) -- glides down into place
	RunService:BindToRenderStep("Spectate", Enum.RenderPriority.Camera.Value + 1, hover)
	LobbyShow.Select(back)
end
local function stop()
	watching = false
	screen.Visible, scene.Visible = false, false
	RunService:UnbindFromRenderStep("Spectate")
	if GuiService.SelectedObject == back then
		GuiService.SelectedObject = nil
	end
	local cam = Workspace.CurrentCamera
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if cam then
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		if hum then
			cam.CameraSubject = hum
		end
		if root and root:IsA("BasePart") then -- behind them again, not on the angle left from above
			cam.CFrame = CFrame.lookAt(root.Position + V(0, 4, 13), root.Position + V(0, 2.5, 0))
		end
	end
end

------------------------------------------------------------------ what the server says
local running = false
local function place()
	openHolder.Visible = running and not watching and not LobbyShow.Active
end
LobbyShow.Changed.Event:Connect(place)

local function draw(p: any)
	hearts.Set(p.Hearts, p.MaxHearts)
	bossName.Text = string.upper(Stages.List[p.Stage].Name)
	local endless = p.Endless
	if endless then
		fill.Size = UDim2.fromScale(math.clamp(endless.Shield or endless.Share, 0, 1), 1)
		hp.Text, phase.Text = `{Stages.Points(endless.Dealt)} คะแนน`, `เลเวล {endless.Level}`
	else
		fill.Size = UDim2.fromScale(math.clamp(p.BossHP / math.max(1, p.BossMaxHP), 0, 1), 1)
		hp.Text = string.format("เลือด %d / %d", math.max(0, p.BossHP), p.BossMaxHP)
		phase.Text = p.Phase >= 2 and "ช่วงที่ 2 คลั่ง" or "ช่วงที่ 1"
	end
	live.BackgroundTransparency = os.clock() % 1 < 0.5 and 0 or 0.7
	scene.Visible = p.Scene ~= nil
	if p.Scene then
		sceneText.Text = "กำลังใช้ท่า " .. p.Scene.Name
		sceneText.TextColor3 = (typeof(p.Scene.Color) == "Color3" and p.Scene.Color or GOLD):Lerp(WHITE, 0.35)
	end
end

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" then
		return
	end
	running = p.State == "Lobby" and p.MatchRunning == true and not p.Travelling
	local on = p.Spectating == true
	if on and not watching then
		start()
	elseif watching and not on then
		stop()
	end
	if on then
		draw(p)
	end
	place()
end)
