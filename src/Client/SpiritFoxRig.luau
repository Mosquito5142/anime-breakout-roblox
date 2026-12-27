--!strict
-- The giant nine-tailed spirit fox: a jointed figure of cel-painted parts, shared by the Fox Spirit Rascal's R and the
-- FoxSpiritArrow fusion. It crouches on four legs, opens its jaws, and carries nine tails that arch over its back.
-- One Highlight per tone paints it flat and inks its edge. SmoothPlastic only: nothing on it glows by material.
-- Pose(cf, scale, t, how) draws it: cf stands on the ground between its paws and looks along -Z. Pose() puts it away.
-- After it, muzzle / eye / head / tips say where those are in the world.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, abs, clamp = math.sin, math.cos, math.pi, math.abs, math.clamp
local hex = Color3.fromHex
local ORANGE, GOLD, FLAME, INK = hex("FF8A1F"), hex("FFD24A"), hex("E03A1A"), hex("2B0A0C")
local BONE, MAW, HAZE = hex("FFF8E8"), hex("3A0714"), hex("FF9A3C")
local AWAY = CFrame.new(0, -160, 0)
local TAILS, LINKS = 9, 10
local HEAD = 1.42 -- how much larger the head is than its own drawing
local ON_HEAD: { [string]: boolean } = { skull = true, snout = true, jaw = true }

-- jaw: 0 shut to 1 wide open. lean: 0 standing tall to 1 crouched low behind its shot. fan: 0 tails together to 1 spread.
-- flare: how far the flames on it lick out. nod / turn: the head, in radians. haze: the see-through shell round it, 0 to 1
export type How = { jaw: number?, lean: number?, fan: number?, flare: number?, nod: number?, turn: number?, haze: number? }
type Piece = { p: BasePart, joint: string, size: Vector3, at: CFrame }
type Bone = { p: BasePart, a: string, b: string, w: number, d: number, long: number }

local SpiritFoxRig = { Orange = ORANGE, Gold = GOLD, Flame = FLAME, Ink = INK }
SpiritFoxRig.__index = SpiritFoxRig

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
-- a spike lies with its foot at `foot` and its point along `dir`
local function aim(foot: Vector3, dir: Vector3, len: number): CFrame
	local d = dir.Unit
	local up = abs(d.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)
	return CFrame.lookAt(foot + d * len * 0.46, foot + d * len, up) * A(-pi / 2, 0, 0)
end

function SpiritFoxRig.new(parent: Instance): any
	local self: any = setmetatable({}, SpiritFoxRig)
	local model = Instance.new("Model")
	model.Name = "SpiritFox"
	self.model, self.paints = model, {}
	self.pieces, self.bones, self.tails, self.wisps = {} :: { Piece }, {} :: { Bone }, {} :: { any }, {} :: { any }
	self.joints, self.scale, self.root = {} :: { [string]: CFrame }, 0, AWAY -- as Pose left them: SpiritFoxArmor hangs its plates on these
	self.shown, self.muzzle, self.eye, self.head, self.tips = false, Vector3.zero, Vector3.zero, AWAY, {} :: { Vector3 }

	local function tone(name: string, color: Color3, fill: number, ink: Color3?): Model
		local m, hl = Instance.new("Model"), Instance.new("Highlight")
		m.Name = name
		hl.FillColor, hl.FillTransparency = color, fill
		hl.OutlineColor, hl.OutlineTransparency = ink or color, ink and 0 or 1
		hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
		m.Parent = model
		self.paints[name] = { hl = hl, color = color, fill = fill, ink = hl.OutlineColor }
		return m
	end
	-- a tone of its own for whatever has to stand out against its neighbour
	local coat, head = tone("Coat", ORANGE, 0.26, INK), tone("Head", ORANGE, 0.24, INK)
	local tailA, tailB = tone("TailsA", ORANGE, 0.22, INK), tone("TailsB", hex("FF7414"), 0.22, INK)
	local gold, red = tone("Gold", GOLD, 0.22, INK), tone("Red", FLAME, 0.2, INK)
	local bone, maw = tone("Bone", BONE, 0.05, INK), tone("Maw", MAW, 0.1)

	local function solid(m: Instance, shape: string, color: Color3, see: number?): BasePart
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
		else
			q = Instance.new("Part")
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
		q.Name = "Fox"
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = Enum.Material.SmoothPlastic, see or 0, color, AWAY, m
		return q
	end
	local function lump(m: Instance, color: Color3, joint: string, size: Vector3, at: Vector3, turn: CFrame?)
		if ON_HEAD[joint] then size, at = size * HEAD, at * HEAD end
		table.insert(self.pieces, { p = solid(m, "ball", color), joint = joint, size = size, at = CFrame.new(at) * (turn or CFrame.identity) })
	end
	local function horn(m: Instance, color: Color3, joint: string, foot: Vector3, dir: Vector3, len: number, wide: number, thick: number?)
		local z = ON_HEAD[joint] and HEAD or 1
		table.insert(self.pieces, { p = solid(m, "spike", color), joint = joint, size = V(wide, len, thick or wide) * z, at = aim(foot * z, dir, len * z) })
	end
	local function link(m: Instance, color: Color3, a: string, b: string, w: number, d: number, long: number?)
		table.insert(self.bones, { p = solid(m, "ball", color), a = a, b = b, w = w, d = d, long = long or 1.3 })
	end

	------------------------------------------------------------------ the body
	lump(coat, ORANGE, "hip", V(4.7, 4.3, 5), Vector3.zero)
	lump(coat, ORANGE, "chest", V(5.5, 5, 5.4), Vector3.zero)
	for row = 0, 2 do -- a ruff of gold licks over its chest
		for i = -1, 1 do
			local x = (i + (row % 2) * 0.5 - (row % 2 == 1 and 0.25 or 0)) * (1.35 - row * 0.12)
			horn(gold, row == 1 and hex("FFE07A") or GOLD, "chest", V(x, 1.5 - row * 1.15, -2.35 - (row == 1 and 0.35 or 0) + abs(x) * 0.25), V(x * 0.28, -1, -0.16 + row * 0.2), 2.7, 1.5, 0.8)
		end
	end
	link(coat, ORANGE, "hip", "chest", 4, 3.7, 1.2)
	link(coat, ORANGE, "chest", "neck", 3.9, 3.7, 1.7)
	link(coat, ORANGE, "neck", "skull", 3.7, 3.5, 1.7)
	for i = 0, 5 do -- a ridge of fire down the back
		local joint = i < 3 and "chest" or "hip"
		horn(red, FLAME, joint, V(0, joint == "chest" and 2 or 1.7, joint == "chest" and -1.2 + i * 1.5 or -2 + (i - 3) * 1.4), V(0, 0.75, 1), 3.4 - i * 0.2, 1.5, 0.7)
	end
	for s = -1, 1, 2 do
		-- the mane: long licks swept back over the shoulders
		for i = 0, 2 do
			local a = 0.25 + i * 0.62
			horn(i == 1 and gold or coat, i == 1 and GOLD or ORANGE, "neck", V(s * sin(a) * 1.4, cos(a) * 1.3, 0.2), V(s * sin(a) * 0.9, cos(a) * 0.75, 1), 4.2 - i * 0.4, 1.5, 0.9)
		end
		horn(red, FLAME, "chest", V(s * 2.2, 0.9, 0.6), V(s * 0.55, 0.45, 1), 3.4, 1.4, 0.8)
		for i = 0, 2 do -- brush strokes of flame along its flank
			horn(red, FLAME, "hip", V(s * (2.1 - i * 0.12), 1 - i * 1, -1.6 + i * 0.5), V(s * 0.12, 0.25, 1), 2.9 - i * 0.3, 0.75, 0.6)
		end
		local side = s == 1 and "R" or "L"
		lump(coat, ORANGE, "shoulder" .. side, V(2.7, 3.6, 3.3), Vector3.zero, A(0, 0, s * 0.3))
		link(coat, ORANGE, "shoulder" .. side, "elbow" .. side, 2.2, 2.3)
		link(coat, ORANGE, "elbow" .. side, "wrist" .. side, 1.6, 1.7)
		horn(red, FLAME, "elbow" .. side, V(0, 0.2, 0.3), V(s * 0.5, 0.25, 1), 2.6, 1.1, 0.7)
		lump(red, FLAME, "wrist" .. side, V(1.9, 1.5, 2), V(0, -0.1, 0))
		lump(red, FLAME, "paw" .. side, V(2.4, 1.15, 2.7), V(0, 0.5, -0.3))
		lump(coat, ORANGE, "thigh" .. side, V(2.6, 4, 4), Vector3.zero, A(0.4, 0, 0))
		link(coat, ORANGE, "thigh" .. side, "knee" .. side, 2.2, 2.4)
		link(coat, ORANGE, "knee" .. side, "heel" .. side, 1.4, 1.5)
		link(red, FLAME, "heel" .. side, "toe" .. side, 1.4, 1.1, 1.5)
		lump(red, FLAME, "toe" .. side, V(2.1, 1, 2.2), V(0, 0.45, 0))
		for i = -1, 2 do -- claws
			local x = (i - 0.5) * 0.58
			horn(bone, BONE, "paw" .. side, V(x, 0.42, -1.25), V(x * 0.3, -0.24, -1), 1.35, 0.46)
			if i < 2 then
				horn(bone, BONE, "toe" .. side, V(x * 0.95, 0.35, -0.8), V(x * 0.3, -0.25, -1), 0.95, 0.38)
			end
		end
	end

	------------------------------------------------------------------ the head
	lump(head, ORANGE, "skull", V(3.1, 2.6, 3.2), Vector3.zero)
	lump(head, ORANGE, "snout", V(2.05, 1.3, 2.7), V(0, -0.22, -1.6))
	lump(head, ORANGE, "snout", V(1.4, 0.95, 2.1), V(0, -0.2, -2.95))
	lump(red, FLAME, "snout", V(0.62, 0.36, 2.6), V(0, 0.32, -2), A(-0.12, 0, 0))
	lump(maw, INK, "snout", V(0.72, 0.5, 0.5), V(0, 0.12, -3.9))
	lump(maw, MAW, "snout", V(1.5, 0.35, 3.1), V(0, -0.72, -2)) -- the roof of its mouth
	lump(maw, MAW, "skull", V(1.9, 1.7, 1.6), V(0, -0.75, -0.9)) -- its throat
	lump(head, ORANGE, "jaw", V(1.75, 0.8, 2.7), V(0, -0.3, -1.35))
	lump(head, ORANGE, "jaw", V(1.2, 0.62, 1.9), V(0, -0.24, -2.45))
	lump(maw, MAW, "jaw", V(1.35, 0.35, 2.9), V(0, 0.06, -1.6))
	lump(red, hex("FF5A3C"), "jaw", V(0.8, 0.3, 2.3), V(0, 0.2, -1.7), A(0.12, 0, 0)) -- the tongue
	horn(gold, GOLD, "jaw", V(0, -0.5, -0.7), V(0, -1, 0.5), 1.9, 1, 0.7) -- a beard of flame
	for s = -1, 1, 2 do
		-- fangs: a long one in front, and a row that gets smaller towards the throat
		horn(bone, BONE, "snout", V(s * 0.5, -0.5, -3.35), V(s * 0.1, -1, -0.08), 1.45, 0.4, 0.44)
		horn(bone, BONE, "jaw", V(s * 0.42, 0, -2.95), V(s * 0.12, 1, -0.08), 1.2, 0.42)
		for i = 1, 4 do
			horn(bone, BONE, "snout", V(s * (0.52 + i * 0.075), -0.55, -3 + i * 0.52), V(s * 0.12, -1, 0), 0.8 - i * 0.07, 0.36)
			horn(bone, BONE, "jaw", V(s * (0.44 + i * 0.08), 0, -2.6 + i * 0.48), V(s * 0.12, 1, 0), 0.66 - i * 0.06, 0.32)
		end
		-- slit eyes under a heavy brow, drawn up at the outer end
		lump(maw, INK, "skull", V(1.62, 0.92, 0.6), V(s * 1, 0.5, -1.14), A(0, -s * 0.55, s * 0.5))
		lump(bone, hex("FFF6C8"), "skull", V(1.3, 0.56, 0.5), V(s * 1.02, 0.47, -1.27), A(0, -s * 0.55, s * 0.5))
		lump(maw, INK, "skull", V(0.17, 0.56, 0.54), V(s * 0.98, 0.47, -1.32), A(0, -s * 0.55, s * 0.12))
		lump(red, FLAME, "skull", V(1.8, 0.46, 0.8), V(s * 1.02, 1.06, -0.92), A(0, -s * 0.5, s * 0.52))
		-- long ears laid back, darker inside
		horn(head, ORANGE, "skull", V(s * 0.95, 0.8, 0.1), V(s * 0.62, 0.95, 0.72), 4.7, 1.8, 0.95)
		horn(maw, MAW, "skull", V(s * 1, 0.95, -0.22), V(s * 0.63, 0.97, 0.68), 3.2, 0.95, 0.8)
		horn(red, FLAME, "skull", V(s * 2.05, 2.95, 1.6), V(s * 0.6, 0.93, 0.72), 2.3, 0.95, 0.7)
		-- cheeks run out in tufts
		horn(gold, GOLD, "skull", V(s * 1.05, -0.35, -0.35), V(s * 1, -0.05, 0.85), 2.9, 1.25, 0.7)
		horn(head, ORANGE, "skull", V(s * 1.1, 0.15, 0), V(s * 0.95, 0.35, 0.95), 3.3, 1.3, 0.7)
		horn(gold, GOLD, "skull", V(s * 0.85, -0.85, -0.25), V(s * 0.72, -0.62, 0.8), 2.3, 1.05, 0.6)
	end

	------------------------------------------------------------------ nine tails
	for i = 1, TAILS do
		local m = i % 2 == 0 and tailB or tailA
		local e: any = { a = (i - 5) / 4, off = i * 1.37, long = i % 2 == 0 and 0.86 or 1, links = {}, core = {}, licks = {}, at = {}, girth = {} }
		for j = 1, LINKS do
			local tip = j == LINKS
			e.links[j] = solid(tip and red or m, "ball", tip and FLAME or ORANGE)
			if j >= 2 and j <= LINKS - 4 then
				e.core[j] = solid(gold, "ball", GOLD)
			end
		end
		e.tip = solid(red, "spike", FLAME)
		for j = 1, 4 do -- tongues of fire that leave its edge
			e.licks[j] = { p = solid(j % 2 == 0 and gold or m, "spike", j % 2 == 0 and GOLD or ORANGE), at = 0.3 + j * 0.14, s = j % 2 == 0 and 1 or -1 }
		end
		self.tails[i] = e
	end

	------------------------------------------------------------------ the fire it is made of: a see-through shell, and wisps
	local shell = Instance.new("Model")
	shell.Name, shell.Parent = "Shell", model
	self.shell = {
		{ p = solid(shell, "ball", HAZE, 0.84), joint = "chest", size = V(9.4, 8.6, 9.4) },
		{ p = solid(shell, "ball", HAZE, 0.86), joint = "hip", size = V(8.4, 8, 8.8) },
		{ p = solid(shell, "ball", GOLD, 0.86), joint = "skull", size = V(6.4, 5.8, 7.4) },
	}
	for i = 1, 16 do
		self.wisps[i] = { p = solid(i % 3 == 0 and red or gold, "spike", i % 3 == 0 and FLAME or GOLD), a = i * 2.39996, off = (i * 0.618) % 1, joint = i % 2 == 0 and "chest" or "hip" }
	end
	model.Parent = parent
	return self
end

-- everything but its eyes and fangs in one flat colour, for a frame of ink; nil = its own colours again
function SpiritFoxRig.Shade(self: any, color: Color3?, edge: Color3?)
	for name, e in self.paints do
		if name ~= "Bone" then
			e.hl.FillColor, e.hl.FillTransparency = color or e.color, color and 0 or e.fill
			e.hl.OutlineColor = color and (edge or color) or e.ink
		end
	end
end

-- one tone painted over: k = 0 its own colours, 1 the given ones. For what is worn on top of it, see SpiritFoxArmor
function SpiritFoxRig.Dye(self: any, name: string, color: Color3, edge: Color3, k: number)
	local e = self.paints[name]
	e.hl.FillColor, e.hl.FillTransparency = e.color:Lerp(color, k), lerp(e.fill, 0.04, k)
	e.hl.OutlineColor = e.ink:Lerp(edge, k)
end

function SpiritFoxRig.Pose(self: any, cf: CFrame?, scale: number?, t: number?, how: How?)
	if not cf or not scale or not t or scale < 0.02 then
		if self.shown then
			self.shown = false
			for _, d in self.model:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = AWAY
				end
			end
		end
		return
	end
	self.shown = true
	local h: How = how or {}
	local jaw, lean, fan = h.jaw or 0, h.lean or 0, h.fan or 1
	local flare, haze = h.flare or 0.5, h.haze or 1
	local s = scale
	local list: { BasePart }, cfs: { CFrame } = {}, {}
	local function put(p: BasePart, at: CFrame, size: Vector3)
		if (p.Size - size).Magnitude > 0.01 * s then
			p.Size = size
		end
		table.insert(list, p)
		table.insert(cfs, at)
	end
	local breath = sin(t * 2.6)

	-- where the joints are, in its own space at scale 1
	local J: { [string]: CFrame } = {}
	local chest = V(0, lerp(6.1, 4.3, lean) + 0.12 * breath, lerp(-1.6, -2.4, lean))
	local hip = V(0, lerp(5.6, 5.9, lean) + 0.06 * breath, lerp(4.4, 3.9, lean))
	J.chest = CFrame.lookAt(chest, chest + (chest - hip) * V(1, 0.6, 1))
	J.hip = CFrame.lookAt(hip, chest)
	local neck = chest + V(0, lerp(2.2, 1.15, lean), lerp(-1.9, -2.7, lean))
	J.neck = CFrame.lookAt(neck, neck + V(0, 0.2 - 0.15 * lean, -1))
	J.skull = CFrame.new(neck + V(0, lerp(1.9, 1, lean), lerp(-2.1, -2.8, lean))) * A(h.nod or 0, h.turn or 0, 0.03 * sin(t * 1.9))
	J.snout = J.skull * A(0.3 * jaw, 0, 0)
	J.jaw = J.skull * CFrame.new(0, -0.62 * HEAD, -0.35 * HEAD) * A(-0.06 - 0.78 * jaw, 0, 0)
	for x = -1, 1, 2 do
		local side = x == 1 and "R" or "L"
		local shoulder = J.chest * V(x * 2.45, 0.1, -0.5)
		local paw = V(x * lerp(3.3, 4.6, lean), 0, lerp(-4.2, -6.4, lean))
		local wrist = paw + V(0, 1.15, 0.7)
		J["shoulder" .. side], J["paw" .. side], J["wrist" .. side] = CFrame.new(shoulder), CFrame.new(paw) * A(0, -x * 0.16, 0), CFrame.new(wrist)
		J["elbow" .. side] = CFrame.new((shoulder + wrist) / 2 + V(x * lerp(0.7, 1.7, lean), 0.35, lerp(1.1, 1.6, lean)))
		local thigh = J.hip * V(x * 2, -0.4, 0.4)
		local toe = V(x * 3.5, 0, 3)
		local heel = toe + V(-x * 0.1, 1.5, 2.3)
		J["thigh" .. side], J["toe" .. side], J["heel" .. side] = CFrame.new(thigh), CFrame.new(toe) * A(0, -x * 0.3, 0), CFrame.new(heel)
		J["knee" .. side] = CFrame.new((thigh + heel) / 2 + V(x * 1.1, 0.2, -1.9))
	end
	local W: { [string]: CFrame } = {}
	for k, j in J do
		W[k] = cf * CFrame.new(j.Position * s) * j.Rotation
	end
	self.joints, self.scale, self.root = W, s, cf
	for _, q: Piece in self.pieces do
		put(q.p, W[q.joint] * CFrame.new(q.at.Position * s) * q.at.Rotation, q.size * s)
	end
	for _, q: Bone in self.bones do
		local a, b = W[q.a].Position, W[q.b].Position
		put(q.p, CFrame.lookAt((a + b) / 2, b, cf.LookVector), V(q.w * s, q.d * s, (b - a).Magnitude * q.long))
	end
	self.eye = W.skull * (V(0.98, 0.47, -1.7) * HEAD * s)
	self.head = W.skull
	self.muzzle = W.skull * (V(0, -0.5, -4) * HEAD * s)

	-- the tails: out of the rump, up in an arch, and curling forward at the end
	local root = J.hip * V(0, 0.9, 2)
	for i, e in self.tails do
		local a = e.a
		local wide = a * lerp(0.3, 1, fan)
		local len = 21 * e.long * lerp(0.8, 1, fan)
		local function way(u: number): Vector3
			local sway = u ^ 1.4 * (1.1 + 0.5 * flare)
			local lift = sin(u * pi * 0.62) * (1.02 - 0.52 * wide * wide) + 0.3 * u ^ 3 * abs(wide)
			return root + V(
				wide * len * 0.98 * (u ^ 0.85) + sin(t * 2.1 + e.off - u * 3.2) * sway,
				len * lift - 2.2 * u * abs(wide) + cos(t * 1.7 + e.off * 1.3 - u * 2.6) * sway * 0.6,
				len * (0.34 * sin(u * pi * 0.85) - 0.52 * u ^ 2.8 * (1 - 0.4 * abs(wide))) + 1.2 * u
			)
		end
		local function girth(u: number): number
			return 3.9 * math.max(0.1, sin(pi * clamp(u * 0.9 + 0.08, 0, 1))) ^ 0.9
		end
		local prev = way(0)
		for j = 1, LINKS do
			local u = j / (LINKS + 0.9)
			local nxt = way(u)
			local mid, dir = (prev + nxt) / 2, nxt - prev
			local w = girth(u - 0.5 / LINKS) * (1 + 0.05 * sin(t * 13 + e.off + j))
			local look = CFrame.lookAt(mid, nxt, V(0, 0, -1))
			local at = cf * CFrame.new(look.Position * s) * look.Rotation
			e.at[j], e.girth[j] = at, w * s
			put(e.links[j], at, V(w, w * 0.82, dir.Magnitude * 1.75) * s)
			local core = e.core[j]
			if core then -- a streak of gold down its front
				put(core, at * CFrame.new(0, w * 0.3 * s, 0), V(w * 0.44 * clamp((LINKS - 3 - j) * 0.34, 0.3, 1), w * 0.36, dir.Magnitude * 1.7) * s)
			end
			prev = nxt
		end
		local before, last = way(0.78), way(1.06 + 0.06 * flare)
		local tip = aim(before, last - before, (last - before).Magnitude * 1.25)
		self.tips[i] = cf * (last * s)
		put(e.tip, cf * CFrame.new(tip.Position * s) * tip.Rotation, V(2.3, (last - before).Magnitude * 1.25, 1.7) * s)
		for j, q in e.licks do
			local p0, p1 = way(q.at), way(q.at + 0.06)
			local dir = (p1 - p0).Unit
			local side = dir:Cross(V(0, 0, 1))
			side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
			local long = (2 + 1.8 * flare) * (1 + 0.3 * sin(t * 11 + e.off * 3 + j * 1.9))
			local lick = aim(p0 + side * q.s * girth(q.at) * 0.28, dir + side * q.s * (0.55 + 0.15 * sin(t * 7 + j)), long)
			put(q.p, cf * CFrame.new(lick.Position * s) * lick.Rotation, V(1.35, long, 0.9) * s)
		end
	end

	for i, q in self.shell do
		put(q.p, W[q.joint], q.size * s * (1 + 0.03 * sin(t * 6 + i * 2)))
		q.p.Transparency = 1 - (i == 3 and 0.12 or 0.14) * haze
	end
	for i, q in self.wisps do -- off its back, up, and gone
		local u = (t * 0.9 + q.off) % 1
		local long = (1.4 + 2 * flare) * sin(pi * u) * haze
		if long < 0.15 then
			put(q.p, AWAY, V(0.1, 0.1, 0.1))
		else
			local foot = J[q.joint].Position + V(cos(q.a) * 2.7, 1.5 + u * 3.6, sin(q.a) * 2.7)
			local wisp = aim(foot, V(cos(q.a) * 0.35, 1, 0.45 + 0.3 * sin(t * 9 + i)), long)
			put(q.p, cf * CFrame.new(wisp.Position * s) * wisp.Rotation, V(0.8 * (1 - u * 0.5), long, 0.6) * s)
		end
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

function SpiritFoxRig.Destroy(self: any)
	self.model:Destroy()
end

return SpiritFoxRig
