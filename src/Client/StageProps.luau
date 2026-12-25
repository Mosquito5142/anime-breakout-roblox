--!strict
-- The props Shirogane and Verdan call onto the field (GameConfig.Boss.*.Summon): what they look like, the marks that
-- announce them, and how they arrive. The block itself is an invisible body from the server (Actor); this draws it.
-- Everything is plain toon-coloured parts under one ink outline. No Neon.
local GameConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
local FX = require(script.Parent:WaitForChild("FX"))
local StageKit = require(script.Parent:WaitForChild("StageKit"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V, CF, A, hex = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local WHITE, INK = Color3.new(1, 1, 1), hex("120C18")
local WAIT = 1.5 -- a prop whose block never came (something was in the way) crumbles after this long

local StageProps = {}
type Piece = { part: BasePart, at: CFrame }
type Prop = { id: string, model: Model, pieces: { Piece }, ward: BasePart?, block: BasePart?, x: number, z: number, yaw: number, landed: number?, hitAt: number, last: CFrame? }
local folder: Folder? = nil
local conn: RBXScriptConnection? = nil
local coming: { Prop } = {}
local standing: { [BasePart]: Prop } = {}

------------------------------------------------------------------ building; y 0 is the floor, +z faces the players
local function build(id: string): (Model, { Piece })
	local model = Instance.new("Model")
	model.Name = id
	local pieces: { Piece } = {}
	local function add(size: Vector3, at: CFrame, color: string, shape: string?): BasePart
		local p: any = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
		if shape == "Ball" or shape == "Cylinder" then
			p.Shape = (Enum.PartType :: any)[shape]
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, hex(color), size
		p.CastShadow = size.X * size.Y * size.Z > 4
		p.Parent = model
		table.insert(pieces, { part = p, at = at })
		return p
	end
	local function drum(h: number, d: number, at: CFrame, color: string): BasePart -- an upright cylinder
		return add(V(h, d, d), at * A(0, 0, math.pi / 2), color, "Cylinder")
	end
	local function roof(w: number, h: number, d: number, y: number, color: string) -- ridge from left to right
		add(V(w, h, d / 2), CF(0, y, d / 4) * A(0, math.pi, 0), color, "Wedge")
		add(V(w, h, d / 2), CF(0, y, -d / 4), color, "Wedge")
	end
	local function glow(p: BasePart, color: string)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = hex(color), 11, 1.6, false
		l.Parent = p
	end

	if id == "PaperLantern" or id == "SpiritLantern" then
		local spirit = id == "SpiritLantern"
		local paper, rib, cap = spirit and "5FE3FF" or "F0623E", spirit and "D9FAFF" or "FFC98A", "2A2030"
		for i, d in { 2.5, 3.3, 3.6, 3.3, 2.5 } do -- rounded paper, rib by rib
			local p = drum(0.68, d, CF(0, 0.2 + i * 0.68, 0), paper)
			if i == 3 and spirit then
				glow(p, "5FE3FF")
			end
			if i < 5 then
				drum(0.14, d * 0.5 + ({ 3.3, 3.6, 3.3, 2.5 })[i] * 0.5 + 0.08, CF(0, 0.54 + i * 0.68, 0), rib)
			end
		end
		drum(0.5, 2, CF(0, 0.28, 0), cap)
		drum(0.5, 2, CF(0, 4.18, 0), cap)
		add(V(1.5, 1.5, 0.3), CF(0, 2.24, 1.72) * A(0, 0, math.pi / 4), spirit and "FFFFFF" or "FFE7B8") -- the shop's crest
		add(V(0.7, 0.7, 0.3), CF(0, 2.24, 1.8) * A(0, 0, math.pi / 4), spirit and "1E8FB8" or "8E2F3C")
	elseif id == "Stall" then
		add(V(6, 1.7, 2.6), CF(0, 0.95, 0), "9A6238")
		add(V(6.4, 0.3, 3.1), CF(0, 1.9, 0), "C58B55")
		for i = -1, 1 do
			add(V(1.6, 1.1, 0.14), CF(i * 1.9, 0.98, 1.34), "7A4A2A")
		end
		for _, x in { -2.8, 2.8 } do
			add(V(0.32, 4, 0.32), CF(x, 2.1, -1.1), "5A3A2C")
			add(V(0.32, 3.6, 0.32), CF(x, 1.9, 1.2), "5A3A2C")
		end
		for i = 1, 6 do -- striped awning, sloping to the front
			add(V(1.09, 0.28, 3.7), CF(-2.72 + (i - 1) * 1.09, 4.15, 0.1) * A(0.22, 0, 0), i % 2 == 0 and "F3E6CC" or "B23A3E")
		end
		for i, c in { "F2A33C", "E5573F", "F2A33C", "7FB24A" } do -- goods on the counter
			add(V(0.9, 0.9, 0.9), CF(-2.1 + (i - 1) * 1.4, 2.45, 0.5), c, "Ball")
		end
	elseif id == "Cart" then
		add(V(5, 0.4, 2.4), CF(0, 1.45, 0), "A8703F")
		for _, z in { -1.15, 1.15 } do
			add(V(5, 0.8, 0.25), CF(0, 1.95, z), "7E5030")
		end
		add(V(0.25, 0.8, 2.4), CF(-2.45, 1.95, 0), "7E5030")
		for _, z in { -0.8, 0.8 } do
			add(V(2, 0.25, 0.25), CF(2.4, 1.25, z) * A(0, 0, -0.3), "5A3A2C") -- shafts
		end
		for _, z in { -1.42, 1.42 } do
			local face = CF(-0.4, 1.3, z) * A(0, math.pi / 2, 0)
			add(V(0.3, 2.6, 2.6), face, "4A3226", "Cylinder")
			add(V(0.36, 1.9, 1.9), face, "C58B55", "Cylinder")
			add(V(0.42, 0.6, 0.6), face, "4A3226", "Cylinder")
			add(V(0.4, 0.22, 2.1), face, "4A3226")
			add(V(0.4, 2.1, 0.22), face, "4A3226")
		end
		for i, x in { -1.5, 0.1, 1.6 } do -- rice bales, roped
			add(V(1.5, 1.5, 1.9), CF(x, 2.4, 0), i % 2 == 0 and "D9B56E" or "E6C98A")
			add(V(1.58, 0.2, 1.98), CF(x, 2.4, 0), "8E6A36")
		end
	elseif id == "StoneLantern" then
		add(V(3.4, 0.6, 3.2), CF(0, 0.3, 0), "8C8F9E")
		add(V(2.6, 0.5, 2.4), CF(0, 0.85, 0), "A3A6B4")
		drum(1.3, 1.3, CF(0, 1.7, 0), "8C8F9E")
		add(V(2.7, 0.45, 2.5), CF(0, 2.5, 0), "A3A6B4")
		add(V(1.9, 1.3, 1.8), CF(0, 3.35, 0), "8C8F9E")
		add(V(1.1, 0.9, 1.95), CF(0, 3.35, 0), "FFD38A") -- lit windows
		add(V(2.05, 0.9, 0.95), CF(0, 3.35, 0), "FFD38A")
		add(V(3.9, 0.3, 3.5), CF(0, 4.12, 0), "6E7182")
		roof(3.6, 0.8, 3.3, 4.62, "7C8092")
		add(V(0.7, 0.7, 0.7), CF(0, 5.1, 0), "A3A6B4", "Ball")
		add(V(1.3, 0.2, 1), CF(-0.9, 0.68, 1), "6E9A58") -- moss
	elseif id == "CursedCrystal" or id == "ManaCrystal" then
		local mana = id == "ManaCrystal"
		local dark, mid, light = mana and "1E8FB8" or "1F7A48", mana and "45D7FF" or "3FC77A", mana and "D9FAFF" or "B8FFD2"
		for i = 0, 4 do -- the broken floor around it
			local a = i / 5 * math.pi * 2
			add(V(1.2, 0.7, 0.9), CF(math.cos(a) * 1.5, 0.3, math.sin(a) * 1.2) * A(0.3, a, 0.2), i % 2 == 0 and "5E6A64" or "727E78")
		end
		for i, s in { { 0, 0, 1.5, 4, 0, 0 }, { -1.15, 0.3, 1.05, 2.7, 0.1, 0.34 }, { 1.15, 0.2, 1.1, 3, -0.05, -0.32 }, { 0.3, 1, 0.8, 1.8, 0.35, -0.1 } } do
			local base = CF(s[1], 0, s[2]) * A(s[5], 0, s[6]) * A(0, math.pi / 4, 0)
			local p = add(V(s[3], s[4] * 0.78, s[3]), base * CF(0, s[4] * 0.39, 0), i % 2 == 0 and dark or mid)
			add(V(s[3] * 0.3, s[4] * 0.6, s[3] * 0.3), base * CF(s[3] * 0.4, s[4] * 0.42, s[3] * 0.4), light) -- the edge that catches the light
			for _, turn in { 0, math.pi } do -- cut tip
				add(V(s[3], s[4] * 0.24, s[3] / 2), base * A(0, turn, 0) * CF(0, s[4] * 0.9, -s[3] / 4), i % 2 == 0 and mid or light, "Wedge")
			end
			if i == 1 and mana then
				glow(p, "45D7FF")
			end
		end
	elseif id == "VinePillar" then
		add(V(4, 0.7, 3.8), CF(0, 0.35, 0), "8E9890")
		drum(3.4, 2.7, CF(0, 2.4, 0), "A7B0A6")
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			add(V(0.3, 3.2, 0.5), CF(math.cos(a) * 1.33, 2.4, math.sin(a) * 1.33) * A(0, -a, 0), "7C867F")
		end
		drum(0.5, 3.4, CF(0, 4.2, 0), "8E9890")
		add(V(1.9, 0.8, 1.8), CF(0.3, 4.7, -0.1) * A(0.2, 0.5, 0.2), "A7B0A6") -- where it broke off
		for i = 0, 9 do -- a vine winding up
			local a, y = i * 0.8, 0.7 + i * 0.4
			add(V(0.42, 0.42, 1.25), CF(math.cos(a) * 1.5, y, math.sin(a) * 1.5) * A(0, -a, 0) * A(-0.35, 0, 0), "3E6B34")
			if i % 2 == 0 then
				add(V(0.95, 0.75, 0.95), CF(math.cos(a) * 1.75, y + 0.25, math.sin(a) * 1.75), i % 4 == 0 and "6FB04A" or "4F9440", "Ball")
			end
		end
	else -- RuneStone
		add(V(5, 0.6, 2.9), CF(0, 0.3, 0), "4C5A56")
		add(V(4.2, 3.3, 1.7), CF(0, 2.1, 0), "667872")
		for _, s in { -1, 1 } do -- shoulders
			add(V(1.7, 1, 2.1), CF(s * 1.05, 4.25, 0) * A(0, s * -math.pi / 2, 0), "667872", "Wedge")
		end
		for _, s in { -1, 1 } do
			add(V(0.4, 3.3, 1.9), CF(s * 2.1, 2.1, 0), "4C5A56")
			add(V(0.3, 1.5, 0.2), CF(s * 0.42, 2.65, 0.9) * A(0, 0, s * 0.5), "8CFFB4") -- the rune: an arrow over a bar
		end
		add(V(0.3, 2.4, 0.2), CF(0, 2.1, 0.88), "8CFFB4")
		add(V(1.7, 0.3, 0.2), CF(0, 1.1, 0.9), "8CFFB4")
		add(V(1.4, 0.35, 0.9), CF(-1.4, 3.85, 0.5), "4F9440")
	end
	return model, pieces
end

local function pose(p: Prop, cf: CFrame)
	for _, e in p.pieces do
		e.part.CFrame = cf * e.at
	end
	if p.ward then
		p.ward.CFrame = cf * CF(0, 2.6, 0)
	end
end

local function make(id: string, x: number, z: number): Prop
	local model, pieces = build(id)
	model.Parent = folder
	return { id = id, model = model, pieces = pieces, x = x, z = z, yaw = FX.Rng:NextNumber(-0.16, 0.16), hitAt = -9 }
end

------------------------------------------------------------------ marks on the floor
local function mark(x: number, z: number, size: Vector3, seconds: number, color: Color3)
	local function slab(y: number, c: Color3, t: number): BasePart
		local p = FX.Box(CF(x, FLOOR + y, z), V(size.X, 0.1, size.Z), c, t)
		p.Material = Enum.Material.SmoothPlastic
		return p
	end
	local rim, bed, fill = slab(0.2, WHITE, 0), slab(0.26, INK, 0.25), slab(0.32, color, 0)
	rim.Size += V(0.7, 0, 0.7)
	StageKit.Run(seconds, function(k)
		fill.Size = V(math.max(0.2, size.X * k), 0.1, math.max(0.2, size.Z * k))
	end, function()
		rim:Destroy()
		bed:Destroy()
		fill:Destroy()
	end)
end

-- What the server announced: marks first, then the props come in and are down when their blocks are.
-- how: "fall" from above, "slide" in from `side`, "rise" out of the floor
function StageProps.Call(d: any, how: string, side: number)
	if not folder then
		return
	end
	local green = how == "rise"
	FX.Sound("charge", 1.3, 0.5, d.Duration)
	for i, s in d.Spots do
		local id, x, z = s[1], s[2], s[3]
		local cfg = (GameConfig.BlockTypes :: any)[id]
		mark(x, z, cfg.Size, d.Duration, cfg.Kind == "Energy" and hex("45D7FF") or hex(green and "4FD98A" or "FFB347"))
		local lead = how == "rise" and 0.6 or 0.55
		StageKit.Run(math.max(0.01, d.Duration - lead), nil, function()
			if not folder then
				return
			end
			local p = make(id, x, z)
			table.insert(coming, p)
			if green then
				FX.Puffs(V(x, FLOOR + 0.6, z), 4, 4, 1.2, hex("7A867E"), 0.5, 2)
			end
			StageKit.Run(lead, function(k)
				local at = CF(x, FLOOR, z) * A(0, p.yaw, 0)
				if p.landed then
					return -- its block is already there
				elseif how == "fall" then
					at *= CF(0, 26 * (1 - k * k), 0) * A((1 - k) * 0.5, (1 - k) * 2, (1 - k) * 0.4)
				elseif how == "slide" then
					at = CF(side * 34 * (1 - k) ^ 2, 0, 0) * at * A(0, 0, side * -0.25 * (1 - k))
				else
					at *= CF(FX.Rng:NextNumber(-0.12, 0.12) * (1 - k), -5.6 * (1 - k) ^ 2, 0)
				end
				pose(p, at)
			end, function()
				p.landed = p.landed or StageKit.Now
				if folder then
					FX.Puffs(V(x, FLOOR + 0.6, z), 5, 5, 1.3, hex(green and "7A867E" or "A89C94"), 0.5, 2)
					if i == 1 then
						FX.Sound(green and "rock" or "thump", green and 0.9 or 1.1, 0.8)
						FX.Shake(0.5)
					end
				end
			end)
		end)
	end
end

------------------------------------------------------------------ once they stand
local function setWard(p: Prop, on: boolean)
	if on and not p.ward then
		local w = FX.Ball(V(0, -90, 0), 1, hex("9DFFC8"), 0.5, Enum.Material.SmoothPlastic)
		w.Size, w.Parent = V(6.8, 6.8, 5.6), p.model.Parent
		p.ward, p.last = w, nil
	elseif p.ward and not on then
		FX.Burst(p.ward.Position, "spark", 18, WHITE, hex("5CFF9E"), 26, 1.4, 0.4)
		FX.Sound("iceCrack", 1.4, 0.7)
		p.ward:Destroy()
		p.ward = nil
	end
end

local function remove(p: Prop)
	p.model:Destroy()
	if p.ward then
		p.ward:Destroy()
		p.ward = nil
	end
end

local function adopt(child: Instance)
	local id = child:GetAttribute("Actor")
	if not folder or not child:IsA("BasePart") or type(id) ~= "string" or id == "IcePillar" then
		return
	end
	local x, z = child.Position.X, child.Position.Z
	local prop: Prop? = nil
	for i, p in coming do
		if p.id == id and math.abs(p.x - x) < 0.5 and math.abs(p.z - z) < 0.5 then
			prop = table.remove(coming, i)
			break
		end
	end
	local p = prop or make(id, x, z)
	p.block, p.landed = child, StageKit.Now
	standing[child] = p
	child:GetAttributeChangedSignal("HP"):Connect(function()
		p.hitAt = StageKit.Now
	end)
	child:GetAttributeChangedSignal("Ward"):Connect(function()
		p.hitAt = StageKit.Now
		setWard(p, child:GetAttribute("Ward") == true)
	end)
	setWard(p, child:GetAttribute("Ward") == true)
end

function StageProps.Step()
	local now = StageKit.Now
	for i = #coming, 1, -1 do
		local p = coming[i]
		if p.landed and now - p.landed > WAIT then
			table.remove(coming, i)
			FX.Puffs(V(p.x, FLOOR + 1, p.z), 5, 4, 1.4, hex("8C8494"), 0.5, 2)
			remove(p)
		end
	end
	for block, p in standing do
		if not block.Parent then
			standing[block] = nil
			remove(p)
			continue
		end
		-- the body leans as it wears down, and skills may push it; `last` spares the ones that stand still
		local shake = math.max(0, 1 - (now - p.hitAt) / 0.25)
		if shake > 0 or p.last ~= block.CFrame then
			p.last = shake == 0 and block.CFrame or nil
			pose(p, block.CFrame * CF(math.sin(now * 60) * 0.3 * shake, -block.Size.Y / 2, 0) * A(0, p.yaw, 0))
		end
	end
end

function StageProps.Enter(parent: Instance, blocks: Instance)
	local f = Instance.new("Folder")
	f.Name = "Props"
	local m = Instance.new("Model") -- one outline around everything in it
	m.Name = "Cast"
	m.Parent = parent
	f.Parent = m
	folder = f
	local line = Instance.new("Highlight")
	line.FillTransparency, line.OutlineColor, line.DepthMode = 1, INK, Enum.HighlightDepthMode.Occluded
	line.Parent = m
	for _, b in blocks:GetChildren() do
		adopt(b)
	end
	conn = blocks.ChildAdded:Connect(adopt)
end

function StageProps.Leave()
	if conn then
		conn:Disconnect()
		conn = nil
	end
	table.clear(coming)
	table.clear(standing)
	if folder then
		(folder.Parent :: Instance):Destroy()
		folder = nil
	end
end

return StageProps
