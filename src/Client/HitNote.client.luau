--!strict
-- Tells the player what just hit them: a card on the left with the name of the attack, what it does and the way out,
-- a flash along the edges of the screen, and a burst on the shield. Only for things that happen to this player.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local FX = require(script.Parent:WaitForChild("FX"))

local me = Players.LocalPlayer
local V, hex = Vector3.new, Color3.fromHex
local WHITE, RED = Color3.new(1, 1, 1), hex("FF3B52")

type Note = { string } -- name, how to avoid it next time
local STUNS: { [string]: Note } = {
	ClawWave = { "คลื่นกรงเล็บ", "เห็นคลื่นแดงพุ่งมา ให้เดินออกข้าง" },
	Debris = { "ซากตึกร่วงใส่", "ออกจากวงแดงก่อนของตกถึงพื้น" },
	ShadowSlashLaser = { "ลำแสงคำสาป", "ออกจากแถบแดงก่อนแถบเต็ม" },
	ArmSlam = { "กำปั้นยักษ์ทุบ", "ออกจากช่องแดงก่อนแถบเต็ม" },
	ArmSweep = { "แขนยักษ์กวาดถนน", "หนีไปฝั่งที่พื้นไม่แดง" },
	FistMarch = { "กำปั้นรัวทั้งถนน", "ก้าวเข้าช่องที่เพิ่งโดนทุบไปแล้ว" },
	ArmClose = { "สองแขนหนีบปิดทาง", "ยืนในช่องว่างที่พื้นไม่แดง" },
	ArmLance = { "หอกแขนทะลวง", "ออกจากแถบแดงก่อนแถบเต็ม" },
	Bolts = { "กระสุนเวท", "ออกจากช่องเขียวก่อนแถบเต็ม" },
	BoltFan = { "พัดกระสุนเวท", "ก้าวเข้าช่องที่กระสุนเพิ่งลงไปแล้ว" },
	Cage = { "กรงรากไม้", "ยืนในช่องว่างที่พื้นไม่เขียว" },
	Thorns = { "หนามผุดจากพื้น", "ออกจากแถบแดงก่อนแถบเต็ม" },
	Dondoro = { "คลื่นกลองของดนโดโระ", "มา 3 จังหวะ ขยับหลบทุกจังหวะ" },
}

------------------------------------------------------------------ the cards
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "HitNotes", false, 6
gui.Parent = me:WaitForChild("PlayerGui")

local list = Instance.new("Frame")
list.BackgroundTransparency = 1
list.Position, list.Size = UDim2.new(0, 18, 0.46, 0), UDim2.fromOffset(262, 260) -- beside the street, below the blocks
list.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder = UDim.new(0, 8), Enum.SortOrder.LayoutOrder
layout.Parent = list

type Card = { frame: Frame, bar: Frame, left: number, total: number, key: string }
local cards: { Card } = {}
local order, frozen = 0, 0

local function label(parent: Instance, y: number, h: number, size: number, color: Color3, text: string)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3, l.Text = 1, Enum.Font.GothamBold, size, color, text
	l.Position, l.Size = UDim2.fromOffset(18, y), UDim2.new(1, -28, 0, h)
	l.TextXAlignment, l.TextYAlignment, l.TextWrapped = Enum.TextXAlignment.Left, Enum.TextYAlignment.Center, true
	l.Parent = parent
end

local function close(i: number)
	local c = table.remove(cards, i)
	if c then
		c.frame:Destroy()
	end
end

-- `seconds`: how long the effect lasts; the bar runs out with it.
local function note(key: string, name: string, effect: string, tip: string, color: Color3, seconds: number)
	for i, c in cards do
		if c.key == key then
			close(i)
			break
		end
	end
	if #cards >= 2 then
		close(1)
	end
	order += 1
	local slot = Instance.new("Frame")
	slot.BackgroundTransparency, slot.Size, slot.LayoutOrder = 1, UDim2.new(1, 0, 0, 80), order
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = Color3.fromRGB(18, 13, 28), 0.1, 0
	f.Position, f.Size = UDim2.new(-1.2, 0, 0, 0), UDim2.fromScale(1, 1)
	f.Parent = slot
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f
	local edge = Instance.new("Frame")
	edge.BackgroundColor3, edge.BorderSizePixel = color, 0
	edge.Position, edge.Size = UDim2.fromOffset(6, 10), UDim2.new(0, 4, 1, -20)
	edge.Parent = f
	label(f, 7, 22, 17, color:Lerp(WHITE, 0.25), "โดน " .. name)
	label(f, 29, 18, 14, WHITE, effect)
	label(f, 48, 18, 13, Color3.fromRGB(196, 188, 214), tip)
	local bar = Instance.new("Frame")
	bar.BackgroundColor3, bar.BorderSizePixel = color, 0
	bar.Position, bar.Size = UDim2.new(0, 18, 1, -9), UDim2.new(1, -36, 0, 3)
	bar.Parent = f
	slot.Parent = list
	TweenService:Create(f, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0, 0) }):Play()
	local stay = math.max(3.2, seconds) -- time to read it
	table.insert(cards, { frame = slot, bar = bar, left = stay, total = stay, key = key })
end

------------------------------------------------------------------ the edges of the screen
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
local function hit(key: string, name: string, effect: string, tip: string, color: Color3, seconds: number, at: any)
	note(key, name, effect, tip, color, seconds)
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
		local n = STUNS[d.Cause] or { "การโจมตีของบอส", "ดูแถบสีบนพื้นแล้วเดินออก" }
		local effect = string.format("ติดสตั้น %.1f วิ  พลังงาน -%d", d.Duration or 1, d.EnergyDrain or 0)
		if d.Heart then
			effect = "เสียหัวใจ 1 ดวง  " .. effect
		end
		hit("Stun", n[1], effect, n[2], GameConfig.Helpers[d.Cause] and tint(d.Cause) or RED, d.Duration or 1, d.Position)
	end,
	ShieldCut = function(d)
		if d.UserId == me.UserId then
			hit("Short", "ดาบของอุตสึโระ", string.format("ไม้สั้นลง %d วิ", d.Duration), "มา 2 ดาบ เดินหลบช่องม่วงทั้งสองครั้ง", tint("Utsuro"), d.Duration, d.Position)
		end
	end,
	Mirrored = function(d)
		if d.UserId == me.UserId then
			hit("Mirror", "กระจกของคาร์ไมน์", string.format("ซ้ายขวาสลับกัน %d วิ", d.Duration), "กดซ้ายเพื่อไปขวา กดขวาเพื่อไปซ้าย", tint("Carmine"), d.Duration, d.Position)
		end
	end,
	Tied = function(d)
		if d.UserId == me.UserId then
			hit("Vines", "เถาวัลย์ของเฟิร์น", string.format("เดินช้ามาก %d วิ", d.Duration), "กดพุ่งหลบเพื่อฉีกเถาวัลย์ออกทันที", tint("Fern"), d.Duration, d.Position)
		end
	end,
	VinesTorn = function(d)
		if d.UserId == me.UserId then
			for i, c in cards do
				if c.key == "Vines" then
					close(i)
					break
				end
			end
		end
	end,
	Drained = function(d)
		if d.UserId ~= me.UserId then
			return
		end
		local name, tip = "ฝูงผีเสื้อของโมฟ", "เดินออกจากช่องม่วงก่อนแถบเต็ม"
		if d.Ghost then
			name, tip = "บอลปลอม", "บอลม่วงใสๆ ปล่อยผ่านได้ ไม่เสียหัวใจ"
		end
		hit("Drain", name, `พลังงานหายไป {d.Amount}`, tip, tint("Mauve"), 0, d.Position)
	end,
	HeartLost = function()
		if os.clock() - heartAt > 0.3 then -- otherwise the attack that took it has already been named
			note("Ball", "บอลหลุด", "เสียหัวใจ 1 ดวง", "รับบอลให้ทันก่อนผ่านแนวไม้", RED, 0)
			flash(RED, 0.9)
		end
	end,
}
(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
	local fn = ON[kind]
	if fn then
		fn(type(d) == "table" and d or {})
	end
end)

;(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	frozen = math.max(frozen, type(d) == "table" and tonumber(d.Duration) or 2)
end)

local iced, playing = false, false
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" or p.State == nil then
		return
	end
	playing = p.State == "Playing"
	if not playing then
		while #cards > 0 do
			close(1)
		end
	end
	local ice = playing and p.Ice or nil
	if ice and not iced then
		note("Ice", "สวนน้ำแข็งของยูกิฮานะ", string.format("พื้นลื่น %d วิ", GameConfig.Boss.Shirogane.IceTime), "ออกจากลานน้ำแข็ง หรือกดพุ่งเพื่อไม่ให้ไถล", tint("Yukihana"), GameConfig.Boss.Shirogane.IceTime)
	end
	iced = ice ~= nil
end)

RunService.Heartbeat:Connect(function(dt: number)
	local scene = math.min(dt, frozen)
	frozen -= scene
	list.Visible = frozen <= 0
	for i = #cards, 1, -1 do
		local c = cards[i]
		c.left -= playing and dt - scene or dt * 4
		if c.left <= 0 then
			close(i)
		else
			c.bar.Size = UDim2.new(c.left / c.total, -36 * c.left / c.total, 0, 3)
		end
	end
end)
