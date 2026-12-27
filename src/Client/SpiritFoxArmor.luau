--!strict
-- Samurai armor for the giant fox of SpiritFoxRig: cobalt plates with a bright rim, laid over it like shingles, a horned
-- helm, wide shoulder guards, a sheath on each of the nine tails, and two armored arms with a blade in either hand.
-- new(rig) hangs it on a rig. After rig:Pose, call Pose(k, t, arms): k = 0 none of it .. 1 all of it locked on; the
-- plates fly in one after another. Two flat tones make the look: every plate lies on a slightly larger bright one.
-- SmoothPlastic only: nothing on it glows by material.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local COBALT, TRIM, INDIGO, DEEP, INK = hex("2D5BFF"), hex("7BB4FF"), hex("2438C8"), hex("1A2590"), hex("0B1440")
local PALE, LILAC, ROSE, HAZE = hex("CFE2FF"), hex("9C9BFF"), hex("FF4F86"), hex("4F7DFF")
local AWAY = CFrame.new(0, -160, 0)
local HEAD = 1.42 -- as in SpiritFoxRig

-- where a hand is and where its blade points, both in the fox's own space at scale 1
export type Arm = { hand: Vector3, blade: Vector3 }
type Plate = { face: BasePart, rim: BasePart, joint: string, size: Vector3, at: CFrame, slot: number }

local SpiritFoxArmor = { Cobalt = COBALT, Trim = TRIM, Ink = INK, Rose = ROSE }
SpiritFoxArmor.__index = SpiritFoxArmor

-- when each piece of it snaps shut, in k
SpiritFoxArmor.Slots = { Chest = 0.16, Shoulders = 0.36, Legs = 0.5, Helm = 0.66, Tails = 0.96 }
local SLOTS = SpiritFoxArmor.Slots

function SpiritFoxArmor.new(rig: any): any
	local self: any = setmetatable({}, SpiritFoxArmor)
	local model = Instance.new("Model")
	model.Name = "SpiritFoxArmor"
	self.rig, self.model, self.shown = rig, model, false
	self.plates, self.bands, self.horns = {} :: { Plate }, {} :: { any }, {} :: { any }
	self.hands = { R = Vector3.zero, L = Vector3.zero } -- world, after Pose
	self.points = { R = Vector3.zero, L = Vector3.zero } -- the tips of the blades

	local function tone(name: string, color: Color3, fill: number, ink: Color3?): Model
		local m, hl = Instance.new("Model"), Instance.new("Highlight")
		m.Name = name
		hl.FillColor, hl.FillTransparency = color, fill
		hl.OutlineColor, hl.OutlineTransparency = ink or color, ink and 0 or 1
		hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
		m.Parent = model
		return m
	end
	local face, rim = tone("Plates", COBALT, 0.12), tone("Rims", TRIM, 0.05)
	local limb, fist = tone("Arms", INDIGO, 0.12, TRIM), tone("Fists", LILAC, 0.15, PALE)
	local steel, edge, eyes = tone("Blades", hex("4C86FF"), 0.08, PALE), tone("Edges", PALE, 0.02), tone("Eyes", ROSE, 0, hex("FFD3E2"))

	local function solid(m: Instance, shape: string, color: Color3): BasePart
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
		else
			q = Instance.new("Part")
			if shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
		end
		q.Name = "FoxArmor"
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = Enum.Material.SmoothPlastic, 0, color, AWAY, m
		return q
	end
	self.solid = solid
	-- `at`: in the space of the joint, its -Z looks away from the body
	local function plate(joint: string, slot: number, size: Vector3, at: CFrame, color: Color3?)
		table.insert(self.plates, { face = solid(face, "box", color or COBALT), rim = solid(rim, "box", TRIM), joint = joint, size = size, at = at, slot = slot } :: Plate)
	end
	-- shingles over an egg of radii R round a joint: rows from the top down, `turns` = where round it (0 = in front)
	local function coat(joint: string, slot: number, R: Vector3, rows: { number }, turns: { number }, w: number, h: number, stagger: number?)
		for i, up in rows do
			for _, a in turns do
				local turn = a + (i % 2 == 0 and (stagger or 0) or 0)
				local d = V(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))
				local n = V(d.X / R.X, d.Y / R.Y + 0.12, d.Z / R.Z).Unit -- the lower edge stands off a little
				local p = d * R
				plate(joint, slot, V(w, h, 0.34), CFrame.lookAt(p, p + n))
			end
		end
	end

	coat("chest", SLOTS.Chest, V(2.95, 2.75, 3), { 0.62, 0.22, -0.18, -0.6 }, { -1.02, -0.51, 0, 0.51, 1.02 }, 1.5, 1.42, 0.25)
	coat("chest", SLOTS.Chest, V(2.95, 2.75, 3), { 0.5, 0, -0.5 }, { -1.95, -1.5, 1.5, 1.95 }, 1.5, 1.7)
	coat("hip", SLOTS.Chest, V(2.6, 2.4, 2.75), { 0.55, 0, -0.5 }, { -2.1, -1.6, -1.1, 1.1, 1.6, 2.1 }, 1.45, 1.6)
	coat("neck", SLOTS.Chest, V(2.35, 2.2, 2.3), { 0.1, -0.5 }, { -1.2, -0.6, 0, 0.6, 1.2 }, 1.4, 1.35, 0.3)
	for s = -1, 1, 2 do
		local side = s == 1 and "R" or "L"
		-- the great shoulder guards: three wide leaves, each under the one above and further out
		for i = 0, 2 do
			for j = 0, 2 do
				local at = CFrame.new(s * (2.2 + j * 1.75), 3.5 - i * 1.5 - j * 0.42, -1.5 - i * 0.42 + j * 0.3) * A(0.24, -s * 0.16 * j, -s * 0.24)
				plate("chest", SLOTS.Shoulders, V(1.85, 1.75, 0.45), at, i == 0 and LILAC or nil)
			end
		end
		coat("shoulder" .. side, SLOTS.Legs, V(1.5, 1.95, 1.8), { 0.2, -0.4 }, { s * -0.2, s * 0.6, s * 1.4 }, 1.3, 1.4)
		coat("thigh" .. side, SLOTS.Legs, V(1.45, 2.1, 2.1), { 0.45, 0, -0.45 }, { s * 0.6, s * 1.25, s * 1.9 }, 1.4, 1.35)
		coat("elbow" .. side, SLOTS.Legs, V(1.05, 1.2, 1.1), { 0.35, -0.75 }, { -0.7, 0, 0.7 }, 1.05, 1.3)
		coat("wrist" .. side, SLOTS.Legs, V(1.05, 1.1, 1.1), { 0.85, 0.15 }, { -0.7, 0, 0.7 }, 0.95, 1.1)
		-- the helm: two great horns, cheek guards
		local root = V(s * 0.85, 1.25, -0.75) * HEAD
		local bend = root + V(s * 2.3, 1.7, -0.6)
		local tip = bend + V(s * 0.9, 4.6, -0.2)
		for i, l in { { root, bend, 1.7 }, { bend - (tip - bend) * 0.14, tip, 1.55 } } :: { any } do
			local d = l[2] - l[1]
			table.insert(self.horns, { p = solid(limb, "spike", INDIGO), size = V(l[3], d.Magnitude * (i == 1 and 1.5 or 1.1), l[3]), at = CFrame.lookAt(l[1] + d * (i == 1 and 0.62 or 0.5), l[2] + d, V(0, 0, 1)) * A(-pi / 2, 0, 0) })
		end
		plate("skull", SLOTS.Helm, V(1.5, 1.2, 0.35), CFrame.new(V(s * 1.72, -0.2, -0.35) * HEAD) * A(0, -s * 1.25, s * 0.3))
		plate("skull", SLOTS.Helm, V(1.3, 1.05, 0.35), CFrame.new(V(s * 1.5, -0.85, -0.35) * HEAD) * A(0, -s * 1.2, s * 0.45))
	end
	table.insert(self.horns, { p = solid(fist, "ball", LILAC), size = V(0.95, 2.3, 0.6), at = CFrame.new(V(0, 1.6, -1.2) * HEAD) * A(0.35, 0, 0) }) -- the drop on its brow

	-- its eyes: rose slivers over the old ones
	self.eyes = {}
	for s = -1, 1, 2 do
		table.insert(self.eyes, { p = solid(eyes, "ball", ROSE), at = CFrame.new(V(s * 1.0, 0.46, -1.42) * HEAD) * A(0, -s * 0.5, s * 0.56), size = V(1.5, 0.46, 0.6) * HEAD })
	end

	-- the tails: at every link a bright band all round, and two shingles on the side that is seen
	for i, e in rig.tails do
		for j = 1, #e.links - 1 do
			local b: any = { tail = i, link = j, band = solid(rim, "ball", TRIM), tiles = {} }
			for n = 1, 2 do
				b.tiles[n] = { face = solid(face, "box", COBALT), rim = solid(rim, "box", TRIM) }
			end
			table.insert(self.bands, b)
		end
	end

	-- the arms
	self.arms = {}
	for s = -1, 1, 2 do
		local a: any = { s = s, side = s == 1 and "R" or "L", bones = {}, tiles = {}, fingers = {} }
		for i, w in { 2.3, 2.0 } do
			a.bones[i] = { p = solid(limb, "ball", INDIGO), w = w }
			for n = 1, 6 do
				table.insert(a.tiles, { face = solid(face, "box", COBALT), rim = solid(rim, "box", TRIM), bone = i, u = (n - 1) // 2 * 0.3 - 0.3, turn = (n % 2 == 0 and 0.5 or -0.5), w = w })
			end
		end
		a.elbow, a.palm = solid(limb, "ball", INDIGO), solid(fist, "ball", LILAC)
		for i = 1, 4 do
			a.fingers[i] = solid(fist, "ball", LILAC)
		end
		a.hilt, a.guard = solid(fist, "ball", LILAC), solid(edge, "ball", PALE)
		a.blade, a.edge, a.core = solid(steel, "spike", COBALT), solid(edge, "spike", PALE), solid(steel, "spike", DEEP)
		table.insert(self.arms, a)
	end
	model.Parent = rig.model.Parent
	return self
end

-- the blades held out and up, as it stands and waits
local REST: { [string]: Arm } = {
	R = { hand = V(10.6, 6.6, -4.6), blade = V(0.3, 1, 0.05) },
	L = { hand = V(-10.6, 6.6, -4.6), blade = V(-0.3, 1, 0.05) },
}
SpiritFoxArmor.Rest = REST

function SpiritFoxArmor.Pose(self: any, k: number?, t: number?, arms: { [string]: Arm }?)
	local rig = self.rig
	if not k or not t or k <= 0 or not rig.shown then
		if self.shown then
			self.shown = false
			for _, d in self.model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = AWAY
				end
			end
			for name in rig.paints do
				rig:Dye(name, COBALT, TRIM, 0)
			end
			for _, q in rig.shell do
				q.p.Color = hex("FF9A3C")
			end
		end
		return
	end
	self.shown = true
	local W, s = rig.joints, rig.scale
	local list: { BasePart }, cfs: { CFrame } = {}, {}
	local function put(p: BasePart, at: CFrame, size: Vector3)
		if (p.Size - size).Magnitude > 0.01 * s then
			p.Size = size
		end
		table.insert(list, p)
		table.insert(cfs, at)
	end
	-- how far a piece is on its way: 0 not there yet, 1 locked. It overshoots a little when it lands
	local function shut(slot: number, late: number): number
		return clamp((k - slot + 0.14 - late * 0.06) / 0.12, 0, 1)
	end
	-- a plate and the bright one under it. cf: its middle, -Z outwards
	local function lay(f: BasePart, r: BasePart, cf: CFrame, size: Vector3, e: number)
		if e <= 0 then
			table.insert(list, f)
			table.insert(cfs, AWAY)
			table.insert(list, r)
			table.insert(cfs, AWAY)
			return
		end
		local far = (1 - e) ^ 2 * 7 * s
		local at = cf * CFrame.new(0, far * 0.3, -far)
		if e < 1 then
			at *= A(0, 0, (1 - e) * 2.2)
		end
		local grow = 0.35 + 0.65 * e + 0.25 * sin(e * pi)
		put(r, at, (size + V(0.3, 0.3, 0)) * s * grow)
		put(f, at * CFrame.new(0, 0, -size.Z * 0.35 * s), size * s * grow)
	end

	-- the fox under it turns from fire to steel, part by part
	local slotOf = { Coat = SLOTS.Chest, Gold = SLOTS.Shoulders, Red = SLOTS.Legs, Head = SLOTS.Helm, Maw = SLOTS.Helm, TailsA = SLOTS.Tails - 0.08, TailsB = SLOTS.Tails - 0.04 }
	for name, slot in slotOf do
		local e = shut(slot, 0)
		local color = name == "Gold" and hex("4F7BFF") or name == "Red" and hex("6C8CFF") or name == "Head" and hex("2E4FEA") or name == "Maw" and INK or INDIGO
		if name == "TailsB" then color = hex("2C48DC") end
		rig:Dye(name, color, TRIM, e)
	end
	for _, q in rig.shell do
		q.p.Color = hex("FF9A3C"):Lerp(HAZE, clamp(k * 1.4, 0, 1))
	end

	for i, q: Plate in self.plates do
		local at = W[q.joint] * CFrame.new(q.at.Position * s) * q.at.Rotation
		local e = shut(q.slot, (i * 0.618) % 1)
		lay(q.face, q.rim, at, q.size, e)
	end
	local helm = shut(SLOTS.Helm, 0.5)
	for _, q in self.horns do -- they grow out of the helm
		local z = math.max(0.02, helm + 0.2 * sin(helm * pi))
		put(q.p, helm > 0 and W.skull * CFrame.new(q.at.Position * s) * q.at.Rotation or AWAY, q.size * s * z)
	end
	local open = shut(SLOTS.Helm, 1)
	for _, q in self.eyes do
		put(q.p, open > 0 and W.skull * CFrame.new(q.at.Position * s) * q.at.Rotation or AWAY, q.size * s * math.max(0.02, open))
	end

	for _, b in self.bands do
		local e = rig.tails[b.tail]
		local at: CFrame, w: number = e.at[b.link], e.girth[b.link]
		local on = shut(SLOTS.Tails - 0.3 + b.link * 0.033, 0.3 * (b.tail % 3))
		if on <= 0 then
			put(b.band, AWAY, Vector3.one)
			for _, q in b.tiles do
				lay(q.face, q.rim, AWAY, Vector3.one, 0)
			end
			continue
		end
		local long: number = e.links[b.link].Size.Z / 1.75
		put(b.band, at * CFrame.new(0, 0, long * 0.42), V(w * 1.1, w * 0.92, 0.42 * s) * (1 + 0.5 * sin(on * pi)))
		for n, q in b.tiles do
			local a = (n == 1 and 0.62 or -0.62) + (b.link % 2 == 0 and 0.22 or -0.22)
			local dir = at * CFrame.new(sin(a) * w * 0.47, cos(a) * w * 0.4, (n - 1.5) * long * 0.28)
			local out = dir:VectorToWorldSpace(V(sin(a), cos(a), 0))
			lay(q.face, q.rim, CFrame.lookAt(dir.Position, dir.Position + out, at.LookVector), V(w / s * 0.5, long / s * 0.66, 0.2), on)
		end
	end

	-- the arms: from under the shoulder guards to where the hands are wanted
	local held = arms or REST
	local ready = shut(SLOTS.Shoulders + 0.06, 0)
	local root: CFrame = rig.root
	for _, a in self.arms do
		local want: Arm = held[a.side] or REST[a.side]
		local shoulder: Vector3 = W.chest * (V(a.s * 3.9, 2.3, -1) * s)
		local hand: Vector3 = shoulder:Lerp(root * (want.hand * s), ready)
		local way: Vector3 = root:VectorToWorldSpace(want.blade).Unit
		local mid = (shoulder + hand) / 2
		local reach = (hand - shoulder).Magnitude
		local bow = math.sqrt(math.max(0.4, (4.9 * s) ^ 2 - (reach / 2) ^ 2)) -- two bones of one length
		local elbow = mid + (root:VectorToWorldSpace(V(a.s * 0.35, 0.9, 0.35)).Unit) * math.min(bow, 3 * s)
		self.hands[a.side], self.points[a.side] = hand, hand + way * 17.5 * s
		if ready <= 0 then
			for _, q in { a.elbow, a.palm, a.hilt, a.guard, a.blade, a.edge, a.core } do
				put(q, AWAY, q.Size)
			end
			for _, q in a.bones do put(q.p, AWAY, q.p.Size) end
			for _, q in a.fingers do put(q, AWAY, q.Size) end
			for _, q in a.tiles do lay(q.face, q.rim, AWAY, Vector3.one, 0) end
			continue
		end
		local ends = { { shoulder, elbow }, { elbow, hand } }
		local frames = {}
		for i, l in ends do
			local d = l[2] - l[1]
			local see = root:VectorToWorldSpace(V(0, 0.35, -1)) -- the shingles lie on its front
			frames[i] = { cf = CFrame.lookAt((l[1] + l[2]) / 2, l[2], see), long = d.Magnitude }
			put(a.bones[i].p, frames[i].cf, V(a.bones[i].w * s, a.bones[i].w * s, d.Magnitude * 1.35))
		end
		put(a.elbow, CFrame.new(elbow), Vector3.one * 2.3 * s)
		for _, q in a.tiles do
			local f = frames[q.bone]
			local on = f.cf * CFrame.new(sin(q.turn) * q.w * 0.52 * s, cos(q.turn) * q.w * 0.52 * s, -q.u * f.long)
			local out = on:VectorToWorldSpace(V(sin(q.turn), cos(q.turn), 0))
			lay(q.face, q.rim, CFrame.lookAt(on.Position, on.Position + out, f.cf.LookVector), V(q.w * 0.52, f.long / s * 0.27, 0.26), shut(SLOTS.Shoulders + 0.1, (q.u + 0.5)))
		end
		local grip = CFrame.lookAt(hand, hand + way, root:VectorToWorldSpace(V(0, 0.2, -1))) -- -Z along the blade, Y towards its front
		put(a.palm, grip, V(2, 1.9, 2.1) * s)
		for i, q in a.fingers do
			put(q, grip * CFrame.new(0, 0.72 * s, (i - 2.5) * 0.52 * s), V(1.7, 0.85, 0.56) * s)
		end
		put(a.hilt, grip * CFrame.new(0, 0, 1.3 * s), V(0.95, 0.95, 4.2) * s)
		put(a.guard, grip * CFrame.new(0, 0, -1.5 * s), V(3, 1.1, 0.5) * s)
		local grown = clamp((k - SLOTS.Shoulders) / 0.2, 0.02, 1) -- the steel runs out of the hilt
		local long = 16 * grown
		local blade = grip * CFrame.new(0, 0, -(1.5 + long / 2) * s) * A(-pi / 2, 0, 0)
		put(a.edge, blade * CFrame.new(0, 0.4 * s, 0), V(2.5, long + 1.2, 0.5) * s)
		put(a.blade, blade, V(1.85, long, 0.78) * s)
		put(a.core, blade * CFrame.new(0, -long * 0.08 * s, 0), V(0.62, long * 0.8, 1.05) * s)
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function SpiritFoxArmor.Destroy(self: any)
	self.model:Destroy()
end

return SpiritFoxArmor
