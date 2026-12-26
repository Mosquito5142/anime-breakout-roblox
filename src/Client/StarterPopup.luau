--!strict
-- ป๊อปอัปของขวัญผู้เล่นใหม่ในล็อบบี้ แสดงอย่างเดียว: ของจริงอยู่ที่เซิร์ฟเวอร์ ปิดไปก็ไม่หาย
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local StarterGift = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StarterGift"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local make, round, text, button = LobbyShow.UI.make, LobbyShow.UI.round, LobbyShow.UI.text, LobbyShow.UI.button
local INK, CARD, EDGE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(34, 27, 50), Color3.fromRGB(94, 82, 124)
local WHITE, MUTED, GOLD = Color3.fromRGB(245, 248, 255), Color3.fromRGB(165, 178, 205), Color3.fromRGB(255, 210, 65)
local BOLD = Font.fromEnum(Enum.Font.GothamBold)
local CENTER = Enum.TextXAlignment.Center
local W, H = 460, 372

local StarterPopup = {}

export type Popup = { Update: (show: boolean, tickets: number) -> () }

-- "Legendary 73.33% · Mythic 21.67% · Prism 5%"
function StarterPopup.OddsText(): string
	local parts = {}
	for _, t in StarterGift.Tiers do
		local n = string.gsub(string.gsub(string.format("%.2f", t.Chance), "0+$", ""), "%.$", "")
		table.insert(parts, `{t.Rarity} {n}%`)
	end
	return table.concat(parts, " · ")
end

function StarterPopup.new(playerGui: Instance, pull: () -> ()): Popup
	local old = playerGui:FindFirstChild("StarterGift")
	if old then
		old:Destroy()
	end
	local gui = make("ScreenGui", { Name = "StarterGift", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 18, Enabled = false }, playerGui)
	make("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45 }, gui)
	local box = make("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundColor3 = INK, Active = true }, gui)
	round(box, 18, GOLD, 3)
	local fit = make("UIScale", {}, box)
	local function resize()
		local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
		fit.Scale = math.clamp(math.min(vp.X * 0.92 / W, vp.Y * 0.9 / H), 0.5, 1.15)
	end
	HudIcons.OnResize(resize)
	resize()

	text(box, "ของขวัญผู้เล่นใหม่!", 28, GOLD, UDim2.fromOffset(0, 16), UDim2.new(1, 0, 0, 36), { TextXAlignment = CENTER })
	-- การ์ดของขวัญสองใบ
	local function gift(x: number, head: string, line: string): Frame
		local card = make("Frame", { Position = UDim2.fromOffset(x, 64), Size = UDim2.fromOffset(206, 168), BackgroundColor3 = CARD }, box)
		round(card, 14, EDGE, 1.5)
		text(card, head, 17, WHITE, UDim2.fromOffset(8, 96), UDim2.new(1, -16, 0, 24), { TextXAlignment = CENTER })
		text(card, line, 14, MUTED, UDim2.fromOffset(8, 120), UDim2.new(1, -16, 0, 40), { TextXAlignment = CENTER, TextWrapped = true, FontFace = BOLD, TextYAlignment = Enum.TextYAlignment.Top })
		return card
	end
	local first = gift(18, "ฮีโร่ Legendary ขึ้นไป", "สุ่มฟรี 1 ครั้ง ได้แน่นอน 1 ตัว")
	local art = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0.5, -40, 0, 10), Size = UDim2.fromOffset(80, 80) }, first)
	HudIcons.Draw(art, "Gacha")
	local second = gift(236, "ตั๋วสุ่มฟรี", "ใช้ได้ที่ตู้ 'ตัวละคร' ใบละ 1 ครั้ง")
	local ticket = make("Frame", { Position = UDim2.new(0.5, -58, 0, 24), Size = UDim2.fromOffset(116, 56), BackgroundColor3 = GOLD, Rotation = -5 }, second)
	round(ticket, 10, INK, 3)
	local count = text(ticket, "", 30, INK, UDim2.new(), UDim2.fromScale(1, 1), { Name = "Count", TextXAlignment = CENTER })

	text(box, "โอกาสของการสุ่มการันตี", 13, MUTED, UDim2.fromOffset(18, 240), UDim2.new(1, -36, 0, 18), { TextXAlignment = CENTER, FontFace = BOLD })
	text(box, StarterPopup.OddsText(), 14, WHITE, UDim2.fromOffset(18, 258), UDim2.new(1, -36, 0, 20), { Name = "Odds", TextXAlignment = CENTER })
	local go = button(box, "สุ่มเลย!", GOLD, UDim2.fromOffset(18, 296), UDim2.fromOffset(268, 56))
	go.Name, go.BackgroundColor3, go.TextColor3, go.TextSize = "PullBtn", GOLD, INK, 22
	local later = button(box, "ไว้ทีหลัง", EDGE, UDim2.fromOffset(298, 296), UDim2.fromOffset(144, 56))
	later.Name = "LaterBtn"

	local closed = false -- ปิดแล้วไม่เด้งซ้ำในรอบนี้ เข้าเกมใหม่ถึงเตือนอีก
	go.MouseButton1Click:Connect(function()
		closed, gui.Enabled = true, false
		pull()
	end)
	later.MouseButton1Click:Connect(function()
		closed, gui.Enabled = true, false
	end)

	return {
		Update = function(show: boolean, tickets: number)
			local on = show and not closed
			count.Text = `x{tickets}`
			if on and not gui.Enabled then
				gui.Enabled = true
				LobbyShow.Select(go)
			elseif not on then
				gui.Enabled = false
			end
		end,
	}
end

return StarterPopup
