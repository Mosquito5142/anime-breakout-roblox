--!strict
-- โหมดทีม: ทุกอย่างของเพื่อนเป็นสีเทาจางๆ เฉพาะบนเครื่องนี้ จะได้หาตัวเองเจอทันที
-- BallView ใช้กับตัวฮีโร่ MatchExitAndFocus ใช้กับไม้และตัวผู้เล่น PowerFX/VFXController ใช้กับเอฟเฟกต์สกิล
-- ทุกค่าที่ทับจำค่าเดิมไว้คืน และคัตซีนทุกฉากต้องเห็นสีจริงเสมอ
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))

local me = Players.LocalPlayer
local MateGrey = {}
MateGrey.FADE = 0.4 -- ความจางของตัวเพื่อน
MateGrey.FX_FADE = 0.35 -- ความจางของเอฟเฟกต์สกิลเพื่อน

local function grey(v: number): Color3
	return Color3.fromRGB(v, v + 2, v + 8)
end
MateGrey.Grey = grey

local team = false -- เรากำลังเล่นอยู่ในแมตช์แบบทีม (ไม่ใช่คนดู)
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and p.State then
		team = p.State == "Playing" and p.Team == true and p.Spectating ~= true
	end
end)

-- มีคัตซีนอยู่บนจอ (ของฮีโร่หรือของบอส)
local function staged(): boolean
	return SkillShow.Active or CameraRig.Override ~= nil
end
function MateGrey.On(): boolean
	return team and not staged()
end
function MateGrey.IsMate(ball: Instance): boolean
	local owner = ball:GetAttribute("OwnerId")
	return owner ~= nil and owner ~= me.UserId
end

------------------------------------------------------------------ ทาทับและคืนค่า
type Look = { was: { [string]: any }, now: { [string]: any } }
export type Coat = { looks: { [Instance]: Look }, skins: { [Instance]: Instance } }

function MateGrey.Coat(): Coat
	return { looks = {}, skins = {} }
end

-- ถ้ามีใครตั้งค่าใหม่กลางแมตช์ ค่านั้นกลายเป็นค่าเดิมที่ต้องคืน แล้วทาทับอีกครั้ง
function MateGrey.Paint(coat: Coat, o: Instance, prop: string, value: any)
	local look = coat.looks[o]
	if not look then
		look = { was = {}, now = {} }
		coat.looks[o] = look
	end
	local at = (o :: any)[prop]
	if look.now[prop] == nil or at ~= look.now[prop] then
		look.was[prop] = at
		;(o :: any)[prop] = value
		look.now[prop] = (o :: any)[prop] -- อ่านกลับ: ทศนิยมที่เก็บจริงอาจไม่ตรงกับที่ตั้ง
	end
end

function MateGrey.Clear(coat: Coat)
	for o, look in coat.looks do
		for prop, value in look.was do
			if (o :: any)[prop] == look.now[prop] then
				(o :: any)[prop] = value
			end
		end
	end
	for skin, part in coat.skins do
		if part.Parent then
			pcall(function() -- ชิ้นที่ถูกทำลายไปแล้วย้ายกลับไม่ได้
				skin.Parent = part
			end)
		end
	end
	table.clear(coat.looks)
	table.clear(coat.skins)
end

-- เท็กซ์เจอร์ถูกถอดออก แต่ละชิ้นจึงได้เทาคนละระดับ ให้ยังดูเป็นหน้า ผม มือ ได้
local SHADES: { { any } } = {
	{ "^Eyes", 52 }, { "^Mouth", 66 }, { "^Hair", 122 }, { "^Cap", 122 }, { "^Bandana", 110 }, { "^Blindfold", 98 }, { "^Leg", 122 }, { "^Foot", 110 },
	{ "^Hat", 144 }, { "^Gear", 140 }, { "^Stow", 136 }, { "^Trim", 138 }, { "^Wear", 140 }, { "^Arm", 156 }, { "^Sleeve", 156 },
	{ "^Hand", 194 }, { "^Point", 194 }, { "^Blade", 196 }, { "^Flame", 204 },
}
local shadeOf: { [string]: Color3 } = {}
local function shade(name: string): Color3
	local known = shadeOf[name]
	if not known then
		known = grey(172)
		for _, s in SHADES do
			if name:match(s[1]) then
				known = grey(s[2])
				break
			end
		end
		shadeOf[name] = known
	end
	return known
end

-- ทาทั้งโมเดล เรียกซ้ำได้ทุกเฟรม: ชิ้นที่เพิ่งเพิ่มหรือถูกเปลี่ยนสีกลับมาเทาเอง
function MateGrey.Model(coat: Coat, root: Instance)
	local paint = MateGrey.Paint
	for o in coat.looks do
		if not o.Parent then
			coat.looks[o] = nil
		end
	end
	for skin, part in coat.skins do
		if not part.Parent then
			coat.skins[skin] = nil
		end
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			if d:IsA("MeshPart") then
				paint(coat, d, "TextureID", "")
			elseif d:IsA("PartOperation") then -- ตัวฮีโร่บางตัวเป็น Union ที่ใช้สีของตัวเอง ไม่ใช่ Color
				paint(coat, d, "UsePartColor", true)
			end
			paint(coat, d, "Material", Enum.Material.SmoothPlastic)
			paint(coat, d, "Color", shade(d.Name))
			paint(coat, d, "LocalTransparencyModifier", MateGrey.FADE)
		elseif d:IsA("Highlight") then
			paint(coat, d, "FillTransparency", 1)
			paint(coat, d, "OutlineColor", grey(60))
			paint(coat, d, "OutlineTransparency", 0.45)
		elseif d:IsA("Light") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("ParticleEmitter") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") then
			paint(coat, d, "Enabled", false)
		elseif d:IsA("SurfaceAppearance") then -- ปิดไม่ได้ ต้องถอดออกชั่วคราว
			coat.skins[d] = d.Parent :: Instance
			d.Parent = nil
		elseif d:IsA("Decal") then -- รวม Texture
			paint(coat, d, "Color3", grey(110))
			paint(coat, d, "LocalTransparencyModifier", MateGrey.FADE)
		elseif d:IsA("SpecialMesh") then
			paint(coat, d, "TextureId", "")
			paint(coat, d, "VertexColor", Vector3.one)
		elseif d:IsA("Shirt") then
			paint(coat, d, "ShirtTemplate", "")
		elseif d:IsA("Pants") then
			paint(coat, d, "PantsTemplate", "")
		elseif d:IsA("ShirtGraphic") then
			paint(coat, d, "Graphic", "")
		end
	end
end

------------------------------------------------------------------ เอฟเฟกต์สกิลของเพื่อน: สีซีดและจางลง แต่ยังอ่านออก
function MateGrey.Tone(color: Color3): Color3
	local v = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	return color:Lerp(Color3.new(v, v, v), 0.75)
end

local function wears(heroId: any, color: Color3): boolean
	local hero = GameConfig.HeroById[heroId]
	if not hero then
		return false
	end
	if hero.Color == color then
		return true
	end
	for _, s in hero.Skills or {} do
		if type(s) == "table" and s.Color == color then
			return true
		end
	end
	return false
end

-- ของใคร: ดูจากเจ้าของที่บอกมา ไม่มีก็ดูจากสีสกิลของฮีโร่ในแมตช์ ถ้าไม่แน่ใจ (เช่นใช้ฮีโร่ตัวเดียวกัน) ถือว่าไม่ใช่ของเพื่อน
local function fromMate(d: any): boolean
	if type(d.Kind) == "string" and d.Kind:match("^fusion") then -- ท่ารวมเป็นของทุกคน
		return false
	end
	if d.UserId then
		return d.UserId ~= me.UserId
	elseif d.PlayerName then
		return d.PlayerName ~= me.Name
	end
	local balls = (Workspace :: any).World.Arena.Balls:GetChildren()
	if d.BallId then
		for _, b in balls do
			if b:GetAttribute("BallId") == d.BallId then
				return MateGrey.IsMate(b)
			end
		end
		return false
	end
	local mate = false
	for _, b in balls do
		local hero = b:GetAttribute("Hero")
		if d.AwakenHero and hero == d.AwakenHero or not d.AwakenHero and typeof(d.Color) == "Color3" and wears(hero, d.Color) then
			if not MateGrey.IsMate(b) then
				return false
			end
			mate = true
		end
	end
	return mate
end

-- เล่นเอฟเฟกต์หนึ่งครั้ง `draw` ได้ข้อมูลที่ลดสีแล้วถ้าเป็นของเพื่อน
function MateGrey.Cast(d: any, draw: (any) -> ())
	if not team or staged() and not d.Launch or not fromMate(d) then
		draw(d)
		return
	end
	d = table.clone(d)
	d.Mate = true -- AwakeningFX มีสีของตัวเอง จะลดตามนี้
	if typeof(d.Color) == "Color3" then
		d.Color = MateGrey.Tone(d.Color)
	end
	local before: { [Instance]: boolean } = {}
	for _, q in FX.Folder:GetChildren() do
		before[q] = true
	end
	task.spawn(draw, d)
	for _, q in FX.Folder:GetChildren() do
		if not before[q] then
			local all = q:GetDescendants()
			table.insert(all, q)
			for _, p in all do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = MateGrey.FX_FADE
				end
			end
		end
	end
end

return MateGrey
