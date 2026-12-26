--!strict
-- Hit feedback for this player: a brief flash along the edges of the screen and a spark burst on the shield.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local FX = require(script.Parent:WaitForChild("FX"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local MobileHud = require(script.Parent:WaitForChild("MobileHud"))

local me = Players.LocalPlayer
local V, hex = Vector3.new, Color3.fromHex
local WHITE, RED = Color3.new(1, 1, 1), hex("FF3B52")

------------------------------------------------------------------ the edges of the screen
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "HitNotes", false, 6
gui.Parent = me:WaitForChild("PlayerGui")
MobileHud.OnChange(function() -- จอมือถือ: ขอบแสงอยู่ที่ขอบกระจกจริง ไม่เป็นกล่องลอยในพื้นที่ปลอดภัย
	gui.ScreenInsets = MobileHud.IsCompact() and Enum.ScreenInsets.None or Enum.ScreenInsets.CoreUISafeInsets
end)

local edges: { Frame } = {}
for i, side in {
	{ UDim2.fromScale(0, 0), UDim2.fromScale(0.1, 1), 0 },
	{ UDim2.fromScale(0.9, 0), UDim2.fromScale(0.1, 1), 180 },
	{ UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.09), 90 },
	{ UDim2.fromScale(0, 0.91), UDim2.fromScale(1, 0.09), 270 },
} :: { any } do
	local e = Instance.new("Frame")
	e.Position, e.Size, e.BorderSizePixel, e.BackgroundTransparency, e.ZIndex = side[1], side[2], 0, 1, 0
	local g = Instance.new("UIGradient")
	g.Rotation, g.Transparency = side[3], NumberSequence.new(0, 1)
	g.Parent = e
	e.Parent = gui
	edges[i] = e
end
local function flash(color: Color3, seconds: number)
	for _, e in edges do
		e.BackgroundColor3, e.BackgroundTransparency = color, 0.5
		TweenService:Create(e, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	end
end

local function burst(at: any, color: Color3)
	if typeof(at) ~= "Vector3" then
		return
	end
	local floor = GameConfig.ARENA_ORIGIN.Y
	FX.Star(CFrame.new(at + V(0, 2, 0)) * CFrame.Angles(-math.pi / 3, 0, 0), 6, color, 0.35)
	FX.Ring(V(at.X, floor + 0.4, at.Z), 1, 11, color, 0.5)
	FX.Ring(V(at.X, floor + 0.6, at.Z), 1, 7, WHITE, 0.35)
	FX.Burst(at + V(0, 1, 0), "spark", 26, WHITE, color, 34, 1.8, 0.6)
	FX.Sound("hurt", 1, 0.7)
end

------------------------------------------------------------------ what happened
local heartAt = -9
local function hit(color: Color3, at: any)
	flash(color, 0.9)
	burst(at, color)
end
local function tint(helper: string): Color3
	return GameConfig.Helpers[helper].Color
end

local ON: { [string]: (any) -> () } = {
	PlayerStunned = function(d)
		if d.Heart then
			heartAt = os.clock()
		end
		if d.UserId ~= me.UserId then
			return
		end
		hit(GameConfig.Helpers[d.Cause] and tint(d.Cause) or RED, d.Position)
	end,
	ShieldCut = function(d)
		if d.UserId == me.UserId then
			hit(tint("Utsuro"), d.Position)
		end
	end,
	Mirrored = function(d)
		if d.UserId == me.UserId then
			hit(tint("Carmine"), d.Position)
		end
	end,
	Tied = function(d)
		if d.UserId == me.UserId then
			hit(tint("Fern"), d.Position)
		end
	end,
	Drained = function(d)
		if d.UserId == me.UserId then
			hit(tint("Mauve"), d.Position)
		end
	end,
	HeartLost = function()
		if os.clock() - heartAt > 0.3 then
			flash(RED, 0.9)
		end
	end,
}
(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
	local fn = LobbyShow.InMatch and ON[kind]
	if fn then
		fn(type(d) == "table" and d or {})
	end
end)
