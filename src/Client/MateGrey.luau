--!strict
-- โหมดทีม: ไม้และตัวผู้เล่นของเพื่อนเป็นสีเทาจางๆ เฉพาะบนเครื่องนี้ (ใช้โดย MatchExitAndFocus)
-- ลูกบอลฮีโร่ ออร่า และเอฟเฟกต์สกิลของเพื่อนใช้สีเต็มเหมือนเดิม ห้ามเอามาทาที่นี่
-- ทุกค่าที่ทับจำค่าเดิมไว้คืน และคัตซีนทุกฉากต้องเห็นสีจริงเสมอ
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local MateGrey = {}
local FADE = 0.4 -- ความจางของตัวผู้เล่นเพื่อน

local function grey(v: number): Color3
	return Color3.fromRGB(v, v + 2, v + 8)
end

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

local BODY, HANDLE = grey(172), grey(194) -- ผมและเครื่องประดับ (Handle) สว่างกว่าตัวเล็กน้อย

-- ทาทั้งโมเดล เรียกซ้ำได้เรื่อยๆ: ชิ้นที่เพิ่งเพิ่มหรือถูกเปลี่ยนสีกลับมาเทาเอง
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
			elseif d:IsA("PartOperation") then -- Union ใช้สีของตัวเอง ไม่ใช่ Color
				paint(coat, d, "UsePartColor", true)
			end
			paint(coat, d, "Material", Enum.Material.SmoothPlastic)
			paint(coat, d, "Color", d.Name == "Handle" and HANDLE or BODY)
			paint(coat, d, "LocalTransparencyModifier", FADE)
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
			paint(coat, d, "LocalTransparencyModifier", FADE)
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

return MateGrey
