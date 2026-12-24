--!strict
-- What the scripts of the later stages share: a clock that waits through cutscenes like the server's does, warning
-- zones on the street that fill up until the blow lands, and health bars over helpers.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local FX = require(script.Parent:WaitForChild("FX"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V = Vector3.new

local StageKit = { Now = 0 }

type Job = { from: number, to: number, step: ((number) -> ())?, done: (() -> ())? }
local jobs: { Job } = {}
local frozen = 0

;(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	frozen = math.max(frozen, type(d) == "table" and tonumber(d.Duration) or 2)
end)

-- Call once a frame. Returns the seconds of play in it: 0 while a scene is on.
function StageKit.Advance(dt: number): number
	local scene = math.min(dt, frozen)
	frozen -= scene
	local play = dt - scene
	StageKit.Now += play
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		local k = math.clamp((StageKit.Now - j.from) / math.max(1e-3, j.to - j.from), 0, 1)
		if j.step then
			j.step(k)
		end
		if k >= 1 then
			table.remove(jobs, i)
			if j.done then
				j.done()
			end
		end
	end
	return play
end

-- Runs step(0..1) over `seconds` of play, then done().
function StageKit.Run(seconds: number, step: ((number) -> ())?, done: (() -> ())?)
	table.insert(jobs, { from = StageKit.Now, to = StageKit.Now + seconds, step = step, done = done })
end

-- Finishes everything at once, for leaving the stage.
function StageKit.Clear()
	for _, j in table.clone(jobs) do
		if j.step then
			j.step(1)
		end
	end
	table.clear(jobs)
end

-- A strip of street that is about to be hit, from x `left` to `right`. It is full when the blow lands.
function StageKit.Zone(left: number, right: number, z0: number, z1: number, seconds: number, color: Color3)
	local x, z, w, d = (left + right) / 2, (z0 + z1) / 2, right - left, z1 - z0
	local white = Color3.new(1, 1, 1)
	local parts = {
		FX.Box(CFrame.new(x, FLOOR + 0.25, z), V(w, 0.12, d), color, 0.62),
		FX.Box(CFrame.new(left, FLOOR + 0.35, z), V(0.25, 0.14, d), white, 0),
		FX.Box(CFrame.new(right, FLOOR + 0.35, z), V(0.25, 0.14, d), white, 0),
	}
	local fill = FX.Box(CFrame.new(x, FLOOR + 0.31, z), V(0.4, 0.12, d), color, 0.25)
	table.insert(parts, fill)
	StageKit.Run(seconds, function(k)
		fill.Size = V(math.max(0.4, w * k), 0.12, d)
		if k >= 1 then
			for _, p in parts do
				p:Destroy()
			end
		end
	end)
end

-- A round spot where something is about to appear.
function StageKit.Spot(x: number, z: number, radius: number, seconds: number, color: Color3)
	local ring = FX.Mesh("FX_Ring", CFrame.new(x, FLOOR + 0.3, z), V(radius, 4, radius), color, 0.05)
	local core = FX.Mesh("FX_Swirl", CFrame.new(x, FLOOR + 0.4, z), V(0.1, 0.1, 0.1), color, 0.3)
	local full = core.Size * 10 * V(radius, 0.4, radius)
	StageKit.Run(seconds, function(k)
		core.Size = full * math.max(0.05, k)
		core.CFrame = CFrame.new(x, FLOOR + 0.4, z) * CFrame.Angles(0, k * 9, 0)
		if k >= 1 then
			ring:Destroy()
			core:Destroy()
		end
	end)
end

-- Health of a helper: follows the HP attribute of the block it stands for.
function StageKit.Bar(block: BasePart, name: string, height: number, color: Color3): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Adornee, gui.AlwaysOnTop, gui.LightInfluence = "HelperBar", block, false, 0
	gui.Size, gui.StudsOffsetWorldSpace = UDim2.fromOffset(104, 30), V(0, height, 0)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size, label.Text = 1, UDim2.new(1, 0, 0, 17), string.upper(name)
	label.Font, label.TextSize, label.TextColor3 = Enum.Font.GothamBlack, 13, Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Parent = gui
	local back = Instance.new("Frame")
	back.BackgroundColor3, back.BorderSizePixel = Color3.fromRGB(18, 13, 28), 0
	back.Position, back.Size = UDim2.fromOffset(12, 19), UDim2.new(1, -24, 0, 8)
	back.Parent = gui
	local fill = Instance.new("Frame")
	fill.BackgroundColor3, fill.BorderSizePixel, fill.Size = color, 0, UDim2.fromScale(1, 1)
	fill.Parent = back
	for _, f in { back, fill } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = f
	end
	block:GetAttributeChangedSignal("HP"):Connect(function()
		FX.Tween(fill, 0.15, { Size = UDim2.fromScale(math.clamp((block:GetAttribute("HP") :: number) / (block:GetAttribute("MaxHP") :: number), 0, 1), 1) })
	end)
	gui.Parent = block
	return gui
end

return StageKit
