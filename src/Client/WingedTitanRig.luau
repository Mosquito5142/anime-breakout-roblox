--!strict
-- The winged samurai of the Masked Book Ninja's R: a half-figure as tall as a house that stands in the street behind him.
-- Its parts are sculpted once into the Kit (tools/claude_runs/mn_sculpt.luau) and hung on joints here: a head, two arms
-- of three bones, two wings, and a giant star in either hand. One Highlight per tone paints it flat and inks its edge.
-- Pose(cf, scale, t, how) draws it: cf stands on the ground under it and looks along -Z. Pose() puts it away.
-- After it, hands.R / hands.L say where the two stars are in the world, eye / gem where those are.
-- SmoothPlastic only: nothing on it glows by material.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local AZURE, PALE, DEEP, INK, RED = hex("45B6F8"), hex("B8EEFF"), hex("1F74CF"), hex("0A1836"), hex("FF2A3C")
local STEEL, EDGE, GLINT = hex("262833"), hex("8E98B4"), hex("D8F6FF")
local AWAY = CFrame.new(0, -160, 0)
local UPPER = 8 -- the upper arm, in studs at scale 1
local GRIP = 19.2 -- how far along the forearm the fist closes
local STAR = 4.3 -- radius of a star at scale 1

-- cross: 1 = the arms lie in an X over its chest, 0 = flung wide. spread: 0 wings folded to 1 wide open. nod / turn: the
-- head, in radians. spin: the stars, in radians. held: false once they have left its hands. flare: how hard its eyes burn
export type How = { cross: number?, spread: number?, nod: number?, turn: number?, spin: number?, held: boolean?, flare: number? }
type Piece = { p: BasePart, joint: string, size: Vector3, at: CFrame }

local WingedTitanRig = { Azure = AZURE, Pale = PALE, Deep = DEEP, Ink = INK, Red = RED, Steel = STEEL, StarRadius = STAR }
WingedTitanRig.__index = WingedTitanRig

local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function tone(parent: Instance, name: string, color: Color3, fill: number, ink: Color3?): Model
	local m, hl = Instance.new("Model"), Instance.new("Highlight")
	m.Name = name
	hl.FillColor, hl.FillTransparency = color, fill
	hl.OutlineColor, hl.OutlineTransparency = ink or color, ink and 0 or 1
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	m.Parent = parent
	return m
end
local function clone(name: string, parent: Instance, color: Color3?): (BasePart, CFrame)
	local src = Kit:WaitForChild(name) :: BasePart
	local q = src:Clone()
	q.Name = "Titan"
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Material, q.CFrame = Enum.Material.SmoothPlastic, AWAY
	if color then
		q.Color = color
	end
	q.Parent = parent
	return q, src:GetAttribute("At") :: CFrame
end
WingedTitanRig.Tone = tone

-- One dark four-bladed star. draw(cf, r): it lies in the X-Y plane of cf, r = its radius. draw() puts it away.
function WingedTitanRig.MakeStar(parent: Instance, ink: Color3?): ((CFrame?, number?) -> (), () -> ())
	local m = tone(parent, "TitanStar", STEEL, 0.35, ink or GLINT)
	local n = tone(parent, "TitanStarEdge", EDGE, 0.1)
	local list = {}
	for i, name in { "MnStar_Steel", "MnStar_Edge" } do
		local p, at = clone(name, i == 1 and m or n)
		list[i] = { p = p, at = at, size = p.Size, r = 0 }
	end
	return function(cf: CFrame?, r: number?)
		for _, q in list do
			if not cf or not r or r < 0.05 then
				q.p.CFrame = AWAY
				continue
			end
			if math.abs(q.r - r) > 0.01 then
				q.r, q.p.Size = r, q.size * r
			end
			q.p.CFrame = cf * CFrame.new(q.at.Position * r) * q.at.Rotation
		end
	end, function()
		m:Destroy()
		n:Destroy()
	end
end

function WingedTitanRig.new(parent: Instance): any
	local self: any = setmetatable({}, WingedTitanRig)
	local model = Instance.new("Model")
	model.Name = "WingedTitan"
	self.model, self.pieces, self.paints, self.shown, self.scale = model, {} :: { Piece }, {} :: { any }, false, 0
	self.hands = { R = AWAY, L = AWAY } :: { [string]: CFrame }
	self.eye, self.gem = Vector3.zero, Vector3.zero

	local function group(name: string, color: Color3, fill: number, ink: Color3?): Model
		local m = tone(model, name, color, fill, ink)
		local hl = m:FindFirstChildOfClass("Highlight") :: Highlight
		table.insert(self.paints, { hl = hl, color = color, fill = fill, name = name, ink = hl.OutlineColor })
		return m
	end
	local function hang(kitName: string, m: Model, joint: string)
		local p, at = clone(kitName, m)
		table.insert(self.pieces, { p = p, joint = joint, size = p.Size, at = at } :: Piece)
	end
	-- limbs that lie across each other get a group of their own, or their outlines would melt into one
	for _, side in { "R", "L" } do
		hang("AzTitan_WingAzure" .. side, group("WingAzure" .. side, AZURE, 0.42, INK), "wing" .. side)
		hang("AzTitan_WingPale" .. side, group("WingPale" .. side, PALE, 0.4, INK), "wing" .. side)
		hang("AzTitan_WingDeep" .. side, group("WingDeep" .. side, DEEP, 0.35, INK), "wing" .. side)
		hang("AzTitan_WingInk" .. side, group("WingInk" .. side, INK, 0), "wing" .. side)
		hang("AzTitan_Upper" .. side, group("Upper" .. side, AZURE, 0.42, INK), "upper" .. side)
		hang("AzTitan_UpperBand" .. side, group("UpperBand" .. side, PALE, 0.35, INK), "upper" .. side)
		hang("AzTitan_Fore" .. side, group("Fore" .. side, AZURE, 0.42, INK), "fore" .. side)
		hang("AzTitan_Cuff" .. side, group("Cuff" .. side, PALE, 0.35, INK), "fore" .. side)
		hang("AzTitan_Hand" .. side, group("Hand" .. side, hex("7CCBFA"), 0.42, INK), "fore" .. side)
		hang("AzTitan_ForeInk" .. side, group("ForeInk" .. side, INK, 0), "fore" .. side)
	end
	hang("AzTitan_BodyAzure", group("BodyAzure", AZURE, 0.42, INK), "body")
	hang("AzTitan_BodyPale", group("BodyPale", PALE, 0.38, INK), "body")
	hang("AzTitan_BodyDeep", group("BodyDeep", DEEP, 0.35, INK), "body")
	hang("AzTitan_BodyInk", group("BodyInk", INK, 0), "body")
	hang("AzTitan_HeadMask", group("HeadMask", PALE, 0.45, INK), "head")
	hang("AzTitan_HeadAzure", group("HeadAzure", AZURE, 0.42, INK), "head")
	hang("AzTitan_HeadDeep", group("HeadDeep", DEEP, 0.35, INK), "head")
	hang("AzTitan_HeadDark", group("HeadDark", INK, 0.1), "head")
	hang("AzTitan_HeadEye", group("HeadEye", RED, 0, hex("7A0014")), "head")
	hang("AzTitan_HeadGem", group("HeadGem", hex("E9FBFF"), 0.1, INK), "head")
	hang("AzTitan_HeadStone", group("HeadStone", hex("2F7BFF"), 0.05, INK), "head")
	hang("AzTitan_HeadInk", group("HeadInk", INK, 0), "head")
	self.stars = {}
	for _, side in { "R", "L" } do
		local draw = WingedTitanRig.MakeStar(model)
		self.stars[side] = draw
	end
	model.Parent = parent
	return self
end

-- everything but its eyes in one flat colour, for a frame of ink; nil = its own colours again
function WingedTitanRig.Shade(self: any, color: Color3?, edge: Color3?)
	for _, e in self.paints do
		if e.name ~= "HeadEye" then
			e.hl.FillColor, e.hl.FillTransparency = color or e.color, color and 0 or e.fill
			e.hl.OutlineColor = color and (edge or color) or e.ink
		end
	end
end

-- Where the elbow and the fist of a side are and which way its star faces, in its own space. Crossed: each fist holds a star
-- beside the face, on the far side. Open: thrown out and forward.
type Arm = { elbow: Vector3, fist: Vector3 }
local CROSSED: { [string]: Arm } = {
	R = { elbow = V(8.6, 6.6, -10.4), fist = V(-8.8, 15.8, -10.6) },
	L = { elbow = V(-8.6, 6.6, -4.8), fist = V(8.8, 15.8, -9.6) },
}
local OPEN: { [string]: Arm } = {
	R = { elbow = V(14.6, 11.4, -5.6), fist = V(28, 21.5, -14.5) },
	L = { elbow = V(-14.6, 11.4, -5.6), fist = V(-28, 21.5, -14.5) },
}
local COCKED: { [string]: Arm } = { -- half way: the fists pass before the chest
	R = { elbow = V(13.5, 9.5, -10.5), fist = V(-1.5, 18.5, -18.5) },
	L = { elbow = V(-13.5, 9.5, -8.0), fist = V(1.5, 16.5, -15.5) },
}

function WingedTitanRig.Pose(self: any, cf: CFrame?, scale: number?, t: number?, how: How?)
	if not cf or not scale or not t or scale < 0.02 then
		if self.shown then
			self.shown = false
			for _, q in self.pieces do
				q.p.CFrame = AWAY
			end
			self.stars.R()
			self.stars.L()
		end
		return
	end
	self.shown = true
	local h: How = how or {}
	local cross, spread, flare = h.cross or 1, h.spread or 1, h.flare or 1
	local s, breath = scale, sin(t * 2.2)
	local J: { [string]: CFrame } = {}
	J.body = CFrame.new(0, 0.12 * breath, 0)
	J.head = CFrame.new(0, 21 + 0.22 * breath, -1.2) * A(h.nod or 0, h.turn or 0, 0)
	for x = -1, 1, 2 do
		local side = x == 1 and "R" or "L"
		-- folded: turned back and down; open: out and up, with a slow beat
		local beat = 0.045 * sin(t * 2.2 + 0.6)
		J["wing" .. side] = CFrame.new(x * 3.8, 13.4, 3.4) * A(0, x * lerp(1.15, 0.1, spread), x * (lerp(-0.7, 0, spread) + beat))
		local a, b, c = CROSSED[side], COCKED[side], OPEN[side]
		local k = 1 - cross
		local function way(p: Vector3, q: Vector3, r: Vector3): Vector3
			return p:Lerp(q, k):Lerp(q:Lerp(r, k), k)
		end
		local shoulder = V(x * 8.6, 14.6, -0.6)
		local elbow, fist = way(a.elbow, b.elbow, c.elbow), way(a.fist, b.fist, c.fist)
		elbow += V(0, 0.15 * breath, 0)
		fist += V(0, 0.22 * breath, 0)
		-- the upper arm hangs from the shoulder along its -Y, the forearm rises along +Y; -Z of both looks forward
		local down = (shoulder - elbow).Unit
		local out = (V(0, 0, 1) - down * down.Z).Unit
		J["upper" .. side] = CFrame.fromMatrix(elbow + down * UPPER, down:Cross(out), down, out)
		local up = (fist - elbow).Unit
		local back = (V(0, 0.1, 1) - up * up:Dot(V(0, 0.1, 1))).Unit
		J["fore" .. side] = CFrame.fromMatrix(fist - up * GRIP, up:Cross(back), up, back)
		local star = CFrame.new(fist + up * (STAR * 0.3) + V(0, STAR * 0.62, -1.5)) * A(0, -x * 0.1 * cross, 0)
		local world = cf * CFrame.new(star.Position * s) * star.Rotation
		self.hands[side] = world
		if h.held == false then
			self.stars[side]()
		else
			self.stars[side](world * A(0, 0, (h.spin or 0) * -x), STAR * s)
		end
	end
	local list: { BasePart }, cfs: { CFrame } = {}, {}
	local fit = math.abs(self.scale - s) > 0.004
	for _, q: Piece in self.pieces do
		local j = J[q.joint]
		if fit then
			q.p.Size = q.size * s
		end
		table.insert(list, q.p)
		table.insert(cfs, cf * CFrame.new((j * q.at.Position) * s) * j.Rotation * q.at.Rotation)
	end
	if fit then
		self.scale = s
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.eye = cf * (J.head * V(1.75, 1.15, -3.3) * s)
	self.gem = cf * (J.head * V(0, 2.55, -4.5) * s)
	for _, e in self.paints do
		if e.name == "HeadEye" then
			e.hl.OutlineColor = hex("7A0014"):Lerp(hex("FFD0D6"), clamp(flare - 1, 0, 1))
		end
	end
	local _ = pi, cos
end

function WingedTitanRig.Destroy(self: any)
	self.model:Destroy()
end

return WingedTitanRig
