--!strict
-- Weight for the hero ball during a cutscene. Scenes write the pose they want into rig.pose; this turns it
-- into the pose that is drawn: beats flow into each other, hands and feet overshoot and settle, the body
-- stretches with speed and squashes on landing, and fast fists, boots and blades leave a ribbon behind.
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))

local Motion = {}
Motion.__index = Motion

local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local BLEND = 0.16 -- seconds one beat takes to flow into the next
local CUT = 5 -- body radii; a longer jump is a cut on purpose and stays one
local FAR = 3.2 -- a hand further out than this is a stretched punch: it has to land where the scene says
local RIBBON_SPEED = 30 -- studs per second before a ribbon shows

-- damped spring towards `goal`; hz = how quick, damp < 1 = overshoots a little
local function spring(x: Vector3, v: Vector3, goal: Vector3, hz: number, damp: number, dt: number): (Vector3, Vector3)
	local w = hz * 2 * math.pi
	local n = math.max(1, math.ceil(dt * 120))
	local h = dt / n
	for _ = 1, n do
		v += ((goal - x) * w * w - v * 2 * damp * w) * h
		x += v * h
	end
	return x, v
end

local function ribbon(color: Color3, faceCamera: boolean): any
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Ribbon", V(0.1, 0.1, 0.1), 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = CFrame.new(0, -120, 0)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.Color = ColorSequence.new(WHITE:Lerp(color, 0.25), color)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new(1, 0)
	t.Lifetime, t.MinLength, t.LightEmission, t.LightInfluence = 0.17, 0.05, 0.85, 0
	t.FaceCamera, t.Enabled = faceCamera, false
	t.Parent = p
	p.Parent = FX.Folder
	return { part = p, a = a, b = b, trail = t, last = nil }
end

function Motion.new(rig: any, color: Color3?)
	local tint = color or WHITE
	return setmetatable({
		rig = rig,
		shown = nil, -- the pose on screen
		from = nil, -- what was on screen when this beat began
		age = 1,
		vel = { rh = Vector3.zero, lh = Vector3.zero, rf = Vector3.zero, lf = Vector3.zero },
		stretch = Vector3.zero, stretchV = Vector3.zero, -- only X is used
		ribbons = { R = ribbon(tint, false), L = ribbon(tint, false), foot = ribbon(tint, true) },
		held = false,
	}, Motion)
end

-- A new beat of the scene starts: remember what is on screen.
function Motion:Beat()
	if self.shown then
		self.from, self.age = table.clone(self.shown), 0
		self.fresh = true
	end
end

function Motion:_joint(key: string, goal: CFrame, hz: number, damp: number, dt: number)
	local s = self.shown
	local now: CFrame = s[key]
	if goal.Position.Magnitude > FAR then
		self.vel[key] = Vector3.zero
		s[key] = goal
		return
	end
	local at = now.Position
	if at.Magnitude > FAR then -- coming home from a stretched punch
		at = at.Unit * FAR
	end
	local x, v = spring(at, self.vel[key], goal.Position, hz, damp, dt)
	self.vel[key] = v
	s[key] = CFrame.new(x) * now.Rotation:Lerp(goal.Rotation, 1 - math.exp(-dt * 26))
end

function Motion:_ribbon(name: string, a: Vector3, b: Vector3, on: boolean, dt: number, cut: boolean)
	local r = self.ribbons[name]
	r.part.CFrame = CFrame.new(a)
	r.a.WorldPosition, r.b.WorldPosition = a, b
	local speed = r.last and (b - r.last).Magnitude / math.max(dt, 1 / 240) or 0
	r.last = b
	if cut then
		r.trail:Clear()
		speed = 0
	end
	r.trail.Enabled = on and speed > RIBBON_SPEED
end

function Motion:Step(dt: number)
	local rig = self.rig
	local want = rig.pose
	dt = math.clamp(dt, 1 / 480, 1 / 20)
	if CameraRig.Held() and self.shown then -- the blow lands: everything hangs for a few frames
		self.held = true
		rig:Render(self.shown)
		return
	end
	if self.held then
		self.held = false
		self:Beat()
	end
	if not self.shown then
		self.shown = table.clone(want)
	end
	local s = self.shown
	local before: CFrame = s.cf
	local cut = false

	-- body: flows out of the previous beat unless the scene jumps on purpose
	self.age += dt
	if self.fresh then
		self.fresh = false
		if (self.from.cf.Position - want.cf.Position).Magnitude > CUT * want.scale then
			self.from, cut = nil, true
			for k in self.vel do
				self.vel[k] = Vector3.zero
			end
			s.rh, s.lh, s.rf, s.lf = want.rh, want.lh, want.rf, want.lf
		end
	end
	local cf: CFrame = want.cf
	if self.from and self.age < BLEND then
		local k = self.age / BLEND
		cf = self.from.cf:Lerp(cf, k * k * (3 - 2 * k))
	end

	-- stretch along the jump, squash when it ends
	local vy = cut and 0 or math.abs(cf.Y - before.Y) / dt / math.max(want.scale, 0.1)
	local goal = vy < 120 and math.min(vy * 0.013, 0.2) or 0
	self.stretch, self.stretchV = spring(self.stretch, self.stretchV, V(goal, 0, 0), 4.2, 0.32, dt)
	local q = math.clamp(self.stretch.X, -0.16, 0.24)
	local breath = math.sin(os.clock() * 3.1) * 0.012

	-- things that simply follow
	for _, k in { "eyes", "mouth", "swords", "point", "kick", "flow" } do
		s[k] = want[k]
	end
	local follow = 1 - math.exp(-dt * 24)
	for _, k in { "scale", "fold", "armWidth", "limb", "fist", "boot", "fire" } do
		local goalN = want[k]
		s[k] = goalN and (s[k] or goalN) + (goalN - (s[k] or goalN)) * follow or nil
	end
	s.bladeR, s.bladeL = s.bladeR:Lerp(want.bladeR, follow), s.bladeL:Lerp(want.bladeL, follow)
	s.squash = want.squash * V(1 - q * 0.5 - breath * 0.5, 1 + q + breath, 1 - q * 0.5 - breath * 0.5)
	s.cf = cf

	-- hands overshoot a touch, feet are steadier and never sink into the street
	self:_joint("rh", want.rh, 8.5, 0.6, dt)
	self:_joint("lh", want.lh, 8, 0.6, dt)
	for _, k in { "rf", "lf" } do
		self:_joint(k, want[k], 10, 0.8, dt)
		local f: CFrame = s[k]
		local floorY = math.min(want[k].Y, -1.45)
		if f.Y < floorY then
			s[k] = f + V(0, floorY - f.Y, 0)
		end
	end

	rig:Sway(dt, cf, s.scale, cut)
	rig:Render(s)

	-- ribbons
	local S = s.scale
	for _, side in { "R", "L" } do
		local hand: CFrame = rig:HandWorld(side == "L")
		local blade = rig.parts["Blade" .. side]
		local armed = blade and s.swords >= (side == "R" and 1 or 2)
		if armed then
			local edge = hand * (side == "R" and s.bladeR or s.bladeL)
			local len = math.max(blade.size.X, blade.size.Y, blade.size.Z) * S
			self:_ribbon(side, edge * V(0, 0, -len * 0.3), edge * V(0, 0, -len * 0.92), true, dt, cut)
		else
			local w = 0.26 * S * (s.limb or 1) * (side == "R" and s.fist or 1)
			self:_ribbon(side, hand.Position - V(0, w, 0), hand.Position + V(0, w, 0), true, dt, cut)
		end
	end
	local boot = cf * (s.rf.Position * S)
	local w = 0.24 * S * (s.boot or 1)
	self:_ribbon("foot", boot - V(0, w, 0), boot + V(0, w, 0), s.kick == true, dt, cut)
end

function Motion:Destroy()
	for _, r in self.ribbons do
		r.trail.Enabled = false
		r.part:Destroy()
	end
	self.rig.drawn = nil
end

return Motion
