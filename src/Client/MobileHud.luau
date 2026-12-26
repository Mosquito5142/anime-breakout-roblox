--!strict
-- HUD ในแมตช์สำหรับจอมือถือ: ตัดสินว่าเมื่อไรใช้เลย์เอาต์ย่อ จัดตำแหน่ง HUD และปุ่มซ้าย/ขวาแบบกดค้างของเราเอง
-- บนคอมไม่เปลี่ยนอะไร: Dress เก็บค่าเดิมของทุกชิ้นไว้ แล้วคืนให้เมื่อไม่ใช่จอมือถือ
-- ScreenGui ของแมตช์อยู่ในพื้นที่ปลอดภัยของเครื่องอยู่แล้ว (ไม่ทับรอยบาก) ในนี้จึงเว้นแค่ขอบเล็กน้อย
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local HudIcons = require(script.Parent:WaitForChild("HudIcons"))

local MobileHud = {}

local V2 = Vector2.new
local INK, CARD, SIGN, WHITE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(52, 42, 78), Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255)
local PHONE = 500 -- ด้านสั้นของจอที่ถือว่าเป็นโทรศัพท์
local BUTTON_W, BUTTON_H, GAP, EDGE = 84, 78, 8, 12 -- ปุ่มเดิน ก่อนคูณ Scale
local ZONE_W, ZONE_H = EDGE * 2 + BUTTON_W * 2 + GAP, BUTTON_H + EDGE + 10
local SKILLS, SKILLS_W = 0.8, 200 -- ขนาดกลุ่มปุ่มสกิล และความกว้างเต็ม
local BELOW_TOPBAR = 58 -- ใต้ปุ่มของ Roblox มุมซ้ายบน

local function viewport(): Vector2
	return (Workspace.CurrentCamera :: Camera).ViewportSize
end

-- เล่นด้วยนิ้ว (แท็บเล็ตที่ต่อคีย์บอร์ดหรือโน้ตบุ๊กจอสัมผัสที่ใช้เมาส์อยู่ไม่นับ)
function MobileHud.OnTouch(): boolean
	return UserInputService.TouchEnabled and UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
end
function MobileHud.IsCompact(): boolean
	local vp = viewport()
	return MobileHud.OnTouch() or math.min(vp.X, vp.Y) <= PHONE
end
function MobileHud.Scale(): number
	local vp = viewport()
	return math.clamp(math.min(vp.X, vp.Y) / 390, 0.85, 1.4)
end
-- จอแคบ (แนวตั้ง): แถบบอสลงไปอยู่ใต้ปุ่มของ Roblox และเกจลงไปอยู่ขอบล่างสุด
local function isWide(): boolean
	return viewport().X >= 600
end

-- เรียก `fit` ตอนนี้ และทุกครั้งที่ขนาดจอหรือวิธีบังคับเปลี่ยน
function MobileHud.OnChange(fit: () -> ())
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(fit)
	HudIcons.OnResize(fit)
end

-- ใส่ค่าของจอมือถือ และจำค่าเดิมไว้ · ไม่ส่ง props = คืนค่าเดิม
local kept: { [Instance]: { [string]: any } } = {}
function MobileHud.Dress(o: Instance, props: { [string]: any }?)
	local old = kept[o]
	if props then
		if not old then
			old = {}
			kept[o] = old
		end
		for name, value in props do
			if old[name] == nil then
				old[name] = (o :: any)[name]
			end
			(o :: any)[name] = value
		end
	elseif old then
		kept[o] = nil
		for name, value in old do
			(o :: any)[name] = value
		end
	end
end

-- แถบดำบนล่างของคัตซีนฮีโร่
function MobileHud.LetterboxHeight(): number
	return MobileHud.IsCompact() and math.round(34 * MobileHud.Scale()) or 64
end
-- ใต้แถบเลือดบอส
function MobileHud.UnderBoss(): number
	return (isWide() and 6 or BELOW_TOPBAR) + math.round(38 * MobileHud.Scale())
end
local function leftTop(): number
	return isWide() and BELOW_TOPBAR or MobileHud.UnderBoss()
end
-- การ์ดเพื่อนร่วมทีม: ใต้คอมโบ และใต้เกจฮีลเมื่อมี
function MobileHud.CardsTop(hasHeal: boolean): number
	return leftTop() + math.round((hasHeal and 98 or 70) * MobileHud.Scale())
end

--------------------------------------------------------------------------------
-- ปุ่มซ้าย/ขวา
--------------------------------------------------------------------------------
local zone: TextButton? = nil
local faces: { [number]: { plate: Frame, arrow: { Frame } } } = {}
local held: { [InputObject]: { side: number, at: number } } = {} -- นิ้วที่กดค้างอยู่ แต่ละนิ้วกดฝั่งไหน
local order = 0

local function direction(): number
	local side, newest = 0, -1
	for input, h in held do
		if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
			held[input] = nil
		elseif h.at > newest then
			side, newest = h.side, h.at
		end
	end
	return side
end
local function paint()
	local now = direction()
	for side, f in faces do
		local on = side == now
		f.plate.BackgroundColor3, f.plate.BackgroundTransparency = on and SIGN or CARD, on and 0.12 or 0.55
		for _, bar in f.arrow do
			bar.BackgroundColor3 = on and INK or WHITE
		end
	end
end

-- -1 ซ้าย, 1 ขวา, 0 ไม่ได้กด · กดสองปุ่มพร้อมกันยึดนิ้วที่กดทีหลัง
MobileHud.Direction = direction
function MobileHud.Release()
	table.clear(held)
	paint()
end

local function round(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, r), o
end
-- พื้นที่ใสที่รับนิ้วไว้เอง ไม่ให้ทะลุไปลากไม้
local function catcher(name: string, parent: Instance): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.BackgroundTransparency, b.Text, b.AutoButtonColor, b.Selectable, b.Visible = name, 1, "", false, false, false
	b.Parent = parent
	return b
end
local function buildButtons(parent: Instance)
	local z = catcher("MoveButtons", parent) -- ใหญ่กว่าปุ่มและยาวถึงมุมจอ นิ้วเลื่อนข้ามปุ่มได้โดยไม่ต้องยก
	z.AnchorPoint, z.Size = V2(0, 1), UDim2.fromOffset(ZONE_W, ZONE_H)
	zone = z
	for i, side in { -1, 1 } do
		local plate = Instance.new("Frame")
		plate.Name = side < 0 and "Left" or "Right"
		plate.Position, plate.Size = UDim2.fromOffset(EDGE + (i - 1) * (BUTTON_W + GAP), 10), UDim2.fromOffset(BUTTON_W, BUTTON_H)
		plate.Parent = z
		round(plate, 20)
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.ApplyStrokeMode, edge.Parent = INK, 3, Enum.ApplyStrokeMode.Border, plate
		local arrow: { Frame } = {}
		for layer, thick in { 17, 10 } do -- ขอบหมึกก่อน แล้วค่อยเส้นขาว
			for _, up in { -1, 1 } do
				local bar = Instance.new("Frame")
				bar.AnchorPoint, bar.BorderSizePixel, bar.ZIndex = V2(0.5, 0.5), 0, layer + 1
				bar.Position, bar.Size = UDim2.new(0.5, side * -2, 0.5, up * 9), UDim2.fromOffset(26 + thick, thick)
				bar.Rotation, bar.BackgroundColor3 = up * side * -45, layer == 1 and INK or WHITE
				bar.Parent = plate
				round(bar, thick)
				if layer == 2 then
					table.insert(arrow, bar)
				end
			end
		end
		faces[side] = { plate = plate, arrow = arrow }
	end

	local function sideOf(input: InputObject): number
		return input.Position.X < z.AbsolutePosition.X + z.AbsoluteSize.X / 2 and -1 or 1
	end
	z.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then
			order += 1
			held[input] = { side = sideOf(input), at = order }
			paint()
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local h = held[input]
		if h and h.side ~= sideOf(input) then
			h.side = sideOf(input)
			paint()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if held[input] then
			held[input] = nil
			paint()
		end
	end)
	-- ไม่มีสัญญาณยกนิ้วมาถึงเรา: เปิดเมนูของ Roblox หรือสลับแอป
	GuiService.MenuOpened:Connect(MobileHud.Release)
	UserInputService.WindowFocusReleased:Connect(MobileHud.Release)
	paint()
end

--------------------------------------------------------------------------------
-- จัด HUD ของ HUDController (`hud` = ชิ้นส่วนที่ส่งมา)
--------------------------------------------------------------------------------
function MobileHud.Attach(hud: any)
	buildButtons(hud.Match)
	local behindSkills = catcher("TouchGuard", hud.Skills) -- กดพลาดระหว่างปุ่มสกิลต้องไม่ลากไม้ตามนิ้ว
	behindSkills.Size, behindSkills.ZIndex = UDim2.fromScale(1, 1), 0
	local dress, fit = MobileHud.Dress, HudIcons.Fit
	MobileHud.OnChange(function()
		local vp, touch = viewport(), MobileHud.OnTouch()
		local z = zone :: TextButton
		z.Visible = touch
		behindSkills.Visible = touch
		if not touch then
			MobileHud.Release()
		end
		if not MobileHud.IsCompact() then
			for _, o in { hud.Boss, hud.BossName, hud.Phase, hud.BossBar, hud.BossHp, hud.Hearts, hud.Combo, hud.Heal, hud.Stun, hud.Rail, hud.Energy, hud.Sync, hud.Skills } do
				dress(o)
			end
			for _, o in { hud.Boss, hud.Combo, hud.Heal, hud.Stun, hud.CutIn } do
				fit(o).Scale = 1
			end
			-- on a narrow screen the boss bar comes this far left
			fit(hud.Hearts).Scale = math.clamp((vp.X / 2 - 230 - 26) / 196, 0.7, 1)
			fit(hud.Skills).Scale = math.clamp(math.min(vp.X * 0.96 / 1050, vp.Y / 620), 0.5, 1.25)
			return
		end

		local k, wide = MobileHud.Scale(), isWide()
		local function px(n: number): number
			return math.round(n * k)
		end
		-- แถบบอส: ชื่อกับช่วงอยู่บรรทัดเดียว ตัวเลขเลือดอยู่ในแถบ
		dress(hud.Boss, { Position = UDim2.new(0.5, 0, 0, wide and 6 or BELOW_TOPBAR), Size = UDim2.fromOffset(280, 33) })
		dress(hud.BossName, { Position = UDim2.fromOffset(9, 2), Size = UDim2.fromOffset(170, 14), TextSize = 12 })
		dress(hud.Phase, { Position = UDim2.new(1, -8, 0, 3), Size = UDim2.fromOffset(84, 12), TextSize = 9 })
		dress(hud.BossBar, { Position = UDim2.fromOffset(8, 18), Size = UDim2.new(1, -16, 0, 11) })
		dress(hud.BossHp, { TextSize = 10 })
		fit(hud.Boss).Scale = k
		-- ซ้ายบน
		local left, top = 8, leftTop()
		dress(hud.Hearts, { Position = UDim2.fromOffset(left, top) })
		dress(hud.Combo, { Position = UDim2.fromOffset(left, top + px(36)) })
		dress(hud.Heal, { Position = UDim2.fromOffset(left, top + px(69)) })
		fit(hud.Hearts).Scale, fit(hud.Combo).Scale, fit(hud.Heal).Scale = 0.62 * k, 0.68 * k, 0.62 * k
		-- มุมล่างสองข้างเป็นของนิ้วโป้ง เกจอยู่ตรงกลางระหว่างนั้น
		local low = wide and 0 or px(18)
		z.Position = UDim2.new(0, 0, 1, -low)
		fit(z).Scale = k
		dress(hud.Skills, { Position = UDim2.new(1, -px(10), 1, -px(EDGE) - low) })
		fit(hud.Skills).Scale = SKILLS * k
		local fromLeft, fromRight = touch and px(ZONE_W) + 6 or 8, px(SKILLS_W * SKILLS + 10) + 6
		if wide then
			dress(hud.Rail, { AnchorPoint = V2(0, 1), Position = UDim2.new(0, fromLeft, 1, -6), Size = UDim2.new(1, -fromLeft - fromRight, 0, px(12)) })
			dress(hud.Stun, { Position = UDim2.new(0.5, (fromLeft - fromRight) / 2, 1, -px(12) - 14) })
		else
			dress(hud.Rail, { AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -16, 0, px(12)) })
			dress(hud.Stun, { Position = UDim2.new(0.5, 0, 1, -low - px(270 * SKILLS + EDGE + 10)) })
		end
		dress(hud.Energy, { TextSize = px(10) })
		dress(hud.Sync, { TextSize = px(10) })
		fit(hud.Stun).Scale = 0.8 * k
		fit(hud.CutIn).Scale = 0.62 * k
	end)
end

return MobileHud
