"""lobbyhud_patch.py : one-off edits of src for the lobby HUD redesign. Every old text must be there exactly once."""
import re
def rd(f): return open(f,encoding="utf-8",newline="").read()
def ed(f,pairs):
    s=rd(f); crlf="\r\n" in s; s=s.replace("\r\n","\n")
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:90]); s=s.replace(a,b)
    open(f,"w",encoding="utf-8",newline="").write(s.replace("\n","\r\n") if crlf else s); print("ok",f)
def cut(s,a,b): i=s.index(a); j=s.index(b,i); return s[i:j]
C="src/Client/"
# config, server and shop were part 1 (applied)
ed("src/Shared/ShopConfig.luau",[("	IconFile: string,\n	Badge: string?,\n	PaidRandom","	IconFile: string,\n	Badge: string?,\n	DescRestricted: string?, -- shown instead of Desc where paid random items are restricted\n	PaidRandom")])
f=C+"InventoryUI.client.luau"; s=rd(f).replace("\r\n","\n")
RULE="-"*80+"\n"
k=s.index("local openBtn = Instance.new"); i=s.rindex(RULE,0,s.rindex(RULE,0,k)); j=s.index("end)\n",k)+5
ed(f,[(s[i:j],RULE+"-- 1. The bag's picture button in the row along the top right, see HudIcons\n"+RULE+"""local openHolder, openBtn = HudIcons.Button(gui, "OpenInventoryBtn", Color3.fromHex("35D0FF"), "กระเป๋า")
HudIcons.Draw(openBtn, "Bag")
LobbyShow.Juice(openBtn)
HudIcons.OnResize(function()
	HudIcons.PlaceTop(openHolder, "Bag")
end)
"""),
 ('local Thumb = require(','local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\nlocal Thumb = require('),
 ("	openBtn.Visible = not inMatch\n","	showOpen()\n"),
 ("GameStateUpdate.OnClientEvent:Connect(","""local function showOpen() -- with the rest of the lobby: not during a match, its result, or a scene such as the summon
	openHolder.Visible = (lastState == "Lobby" or lastState == "Queue" or lastState == nil) and not LobbyShow.Active
end
LobbyShow.Changed.Event:Connect(showOpen)
GameStateUpdate.OnClientEvent:Connect("""),
 ("		addPassRow(nextOrder, p.Id, p.Name, p.Desc,","		local less = p.DescRestricted and player:GetAttribute(\"PaidRandomRestricted\") ~= false\n		addPassRow(nextOrder, p.Id, p.Name, less and p.DescRestricted or p.Desc,"),
])
# ---- sound
f=C+"SoundSettings.client.luau"; s=rd(f).replace("\r\n","\n")
ed(f,[(cut(s,'local open = button(gui, "Open"','local panel = Instance.new'),"""local openHolder, open = HudIcons.Button(gui, "Open", Color3.fromHex("6A4C93"), "เสียง") -- in the row along the top right, see HudIcons
local setSpeaker = HudIcons.Speaker(open)
LobbyShow.Juice(open)

"""),
 ('local SkillShow = require(','local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\nlocal LobbyShow = require(script.Parent:WaitForChild("LobbyShow")) :: any\nlocal SkillShow = require('),
 (cut(s,"	local on = levels.Master > 0 and","end)\n\nUserInputService.InputChanged"),"	setSpeaker(levels.Master > 0 and (levels.Music > 0 or levels.Effects > 0))\n"),
 (cut(s,"	local s = math.clamp(math.min(vp.X * 0.9 / 700","	panelScale.Scale"),"	HudIcons.PlaceTop(openHolder, \"Audio\", inMatch)\n"),
 ('(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(fit)\nfit()\n','HudIcons.OnResize(fit)\ndraws[#draws]()\n'),
 ("	open.Visible = not SkillShow.Active","	openHolder.Visible = not SkillShow.Active"),
])
# ---- quests
f=C+"Quests.client.luau"; s=rd(f).replace("\r\n","\n")
ed(f,[(cut(s,'local open = Instance.new("TextButton")\n','local HEIGHT ='),"""local openHolder, open, openWord = HudIcons.Button(gui, "Open", Color3.fromHex("FF8A3D"), "เควส")
HudIcons.Draw(open, "Quest")
LobbyShow.Juice(open)
HudIcons.OnResize(function()
	openHolder.Position = UDim2.fromOffset(20, HudIcons.LeftTop())
	HudIcons.Fit(openHolder).Scale = HudIcons.Scale()
end)

"""),
 ('local LobbyShow = require(','local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\nlocal LobbyShow = require('),
 ('	open.Text = done >= #list and "เควสครบแล้ว" or `เควสวันนี้ {done}/{#list}`','	openWord.Text = `เควส {done}/{#list}`\n	openWord.TextColor3 = done >= #list and DONE or TEXT'),
])
# ---- stage buttons: a low version for the dock
ed(C+"StagePicker.luau",[
 ("export type Picker =","-- `Low`: only LV and a padlock, `Refused` tells why a closed stage cannot be picked.\nexport type Low = { Height: number, Refused: (string) -> () }\nexport type Picker ="),
 ("pick: (number) -> ()): Picker","pick: (number) -> (), low: Low?): Picker"),
 ("position, UDim2.fromOffset(width, 42)","position, UDim2.fromOffset(width, high)"),
 ('	local frame = Instance.new("Frame")\n','	local high = low and low.Height or 42\n	local frame = Instance.new("Frame")\n'),
 ("UDim2.fromOffset(each, 42)","UDim2.fromOffset(each, high)"),
 ("corner.CornerRadius = UDim.new(0, 10)","corner.CornerRadius = UDim.new(0, low and high / 2 or 10)"),
 ("stroke.Thickness, stroke.ApplyStrokeMode = 1.5,","stroke.Thickness, stroke.ApplyStrokeMode = low and 2.5 or 1.5,"),
 ('		local big, small = line(b, 5, 18, 16), line(b, 23, 14, 11)\n		big.Text = "LV" .. i\n','''		local big, small = line(b, low and 0 or 5, low and high or 18, 16), line(b, 23, 14, 11)
		big.Text = "LV" .. i
		small.Visible = low == nil
		local lock: Frame? = nil
		if low then
			local l = Instance.new("Frame")
			l.Name, l.BackgroundTransparency, l.AnchorPoint = "Lock", 1, Vector2.new(0.5, 0.5)
			l.Position, l.Size = UDim2.new(1, -13, 0.5, 0), UDim2.fromOffset(16, 20)
			l.Parent = b
			HudIcons.Draw(l, "Lock")
			lock = l
		end
'''),
 ("			if b.Active then\n				pick(i)\n			end","			if chips[i].open then\n				pick(i)\n			elseif low then\n				low.Refused(chips[i].small.Text)\n			end"),
 ("name = stage.Name }","name = stage.Name, lock = lock, open = false }"),
 ("			c.b.Active = open\n","			c.b.Active, c.open = open or low ~= nil, open\n			if c.lock then\n				c.lock.Visible = not open\n				c.big.Size = UDim2.new(1, open and 0 or -14, 0, high)\n			end\n"),
 ("on and SIGN or open and CARD or INK, open and 0 or 0.35","on and SIGN or open and CARD or INK, (open or low) and 0 or 0.35"),
 ("			c.stroke.Color = on and SIGN or EDGE","			c.stroke.Color = low and INK or on and SIGN or EDGE"),
 ("	local chips = {}","	local chips: { any } = {}"),
 ('local LobbyShow = require(','local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\nlocal LobbyShow = require('),
])
# ---- HUD
f=C+"HUDController.client.luau"; s=rd(f).replace("\r\n","\n")
ed(f,[
 (cut(s,'local coinHolder = Instance.new("Frame")','local coinLabel = Instance.new'),"""local coinHolder = Instance.new("Frame") -- keeps its fit scale apart from the pop of the pill inside
coinHolder.Name, coinHolder.BackgroundTransparency = "TopBar", 1
coinHolder.Size = UDim2.fromOffset(HudIcons.COIN_WIDTH, HudIcons.SIZE)
coinHolder.Parent = lobbyContainer
local coinPill = Instance.new("TextButton") -- press it for more coins
coinPill.Name, coinPill.Text, coinPill.AutoButtonColor = "CoinPill", "", false
coinPill.AnchorPoint, coinPill.Position, coinPill.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, 0, 0, 44)
coinPill.BackgroundColor3 = COLORS.BgDark
coinPill.Parent = coinHolder
addCorner(coinPill, 22)
addStroke(coinPill, COLORS.Sign, 2.5, 0)
do
	local coin, plus = Instance.new("Frame"), Instance.new("TextLabel")
	coin.BackgroundTransparency, coin.AnchorPoint, coin.Position, coin.Size = 1, Vector2.new(0, 0.5), UDim2.new(0, 6, 0.5, 0), UDim2.fromOffset(32, 32)
	coin.Parent = coinPill
	HudIcons.Draw(coin, "Coin")
	plus.Name, plus.AnchorPoint, plus.Position, plus.Size = "Plus", Vector2.new(1, 0.5), UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(28, 28)
	plus.BackgroundColor3, plus.Font, plus.Text, plus.TextSize, plus.TextColor3 = COLORS.Emerald, Enum.Font.GothamBlack, "+", 24, COLORS.Ink
	plus.Parent = coinPill
	addCorner(plus, 14)
	LobbyShow.Juice(coinPill)
end

"""),
 ("UDim2.fromOffset(46, 0), UDim2.new(1, -62, 1, 0)","UDim2.fromOffset(44, 0), UDim2.new(1, -86, 1, 0)"),
 ("coinLabel.TextXAlignment = Enum.TextXAlignment.Right\n","""coinLabel.TextXAlignment = Enum.TextXAlignment.Center
coinLabel.TextScaled = true -- a rich player's number shrinks instead of running under the +
do
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize, most.Parent = 20, coinLabel
end
"""),
 ("queueBanner.Position = UDim2.new(0.5, 0, 0, 72) -- below the buttons along the top\n",""),
 ("local queueText = Instance.new","""HudIcons.OnResize(function()
	HudIcons.PlaceTop(coinHolder, "Coin")
	queueBanner.Position = UDim2.new(0.5, 0, 0, HudIcons.BannerTop(360)) -- below the buttons along the top
end)

local queueText = Instance.new"""),
 (cut(s,"-- The dock: three pictures of what you have",RULE+"-- 3. GACHA"),"""local dock: LobbyDock.Dock
dock = LobbyDock.new(lobbyContainer, function(heroId: string): Color3
	return GameConfig.HeroById[heroId].Color
end, function(n: number)
	play.stage = n
	dock.ShowStage(n, play.cleared)
end)

"""),
 ('local COMIC = Font.new("rbxasset://fonts/families/Bangers.json")\n','local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\nlocal LobbyDock = require(script.Parent:WaitForChild("LobbyDock"))\n'),
 (cut(s,"	dockShow(powerCard, equippedCfg.Id","	for styleId, btn in pairs(loadoutRowButtons) do"),"""	dock.ShowBall(equippedCfg.Id, equippedCfg.Color)
	local heroCfg = GameConfig.HeroById[equippedHeroId]
	dock.ShowHero(heroCfg and heroCfg.Id, profileKnown)
	dock.ShowStage(play.stage, play.cleared)
	dock.ShowFirst(profileKnown and heroCfg == nil)

"""),
 ("ballCard.btn.MouseButton1Click","dock.Hero.MouseButton1Click"),("summonCard.btn.MouseButton1Click","dock.Gacha.MouseButton1Click"),("powerCard.btn.MouseButton1Click","dock.Ball.MouseButton1Click"),
 ("startSoloBtn.MouseButton1Click","dock.Play.MouseButton1Click"),
 ('topUpCoinsBtn.MouseButton1Click:Connect(function()\n	openCoinShop("")\nend)','topUpCoinsBtn.MouseButton1Click:Connect(function()\n	openCoinShop("")\nend)\ncoinPill.MouseButton1Click:Connect(function()\n	openCoinShop("")\nend)'),
 ("UDim2.fromOffset(16, 74), UDim2.fromOffset(430, 48) -- below the bag and shop buttons, which lie on top","UDim2.fromOffset(16, 74), UDim2.fromOffset(430, 48)"),
])
