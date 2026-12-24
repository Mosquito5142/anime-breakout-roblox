--!strict
-- A figure put together from Kit meshes named <Figure>_<Joint>. Each carries where it was modelled: C its centre,
-- P the point it turns about, Up the joint it hangs on ("" for the root). Models and meshes both face -Z (unlike the
-- older Kit meshes, which need FX.FLIP).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")

type Joint = { part: BasePart, c: Vector3, p: Vector3, up: string, size: Vector3 }

local Rig = {}
Rig.__index = Rig

-- `glow`: joints that shine, with the tint of their light. They keep their picture (pupils and all).
function Rig.new(figure: string, joints: { string }, parent: Instance, scale: number, glow: { [string]: Color3 }?)
	local self = setmetatable({ joints = {} :: { [string]: Joint }, model = Instance.new("Model"), scale = scale }, Rig)
	self.model.Name = figure
	for _, name in joints do
		local src = Kit:WaitForChild(figure .. "_" .. name) :: MeshPart
		local part = src:Clone()
		part.Name = name
		part.Size = src.Size * scale
		local color = glow and glow[name]
		if color then
			part.Material, part.Color = Enum.Material.Neon, color
		end
		part.Parent = self.model
		self.joints[name] = {
			part = part, size = part.Size, up = src:GetAttribute("Up") :: string,
			c = (src:GetAttribute("C") :: Vector3) * scale, p = (src:GetAttribute("P") :: Vector3) * scale,
		}
	end
	self.model.Parent = parent
	return self
end

-- Stands the figure at `root`, every joint turned by its entry in `turns`. Returns the frame of each joint.
function Rig.Pose(self: any, root: CFrame, turns: { [string]: CFrame }): { [string]: CFrame }
	local frames: { [string]: CFrame } = {}
	local function frame(name: string): CFrame
		local done = frames[name]
		if done then
			return done
		end
		local j: Joint = self.joints[name]
		local cf = j.up == "" and root or frame(j.up)
		local turn = turns[name]
		if turn then
			cf = cf * CFrame.new(j.p) * turn * CFrame.new(-j.p)
		end
		frames[name] = cf
		return cf
	end
	local parts, cfs = {}, {}
	for name, j in self.joints do
		table.insert(parts, j.part)
		table.insert(cfs, frame(name) * CFrame.new(j.c))
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	return frames
end

function Rig.Show(self: any, name: string, on: boolean)
	self.joints[name].part.Transparency = on and 0 or 1
end

-- Stretches a limb from `from` (its turning point) to `to`. `tip` is where its end was modelled; `thick` its girth.
function Rig.Reach(self: any, name: string, from: Vector3, to: Vector3, tip: Vector3, thick: number)
	local j: Joint = self.joints[name]
	local want = to - from
	if want.Magnitude < 0.5 then
		want = Vector3.new(0, -0.5, 0)
	end
	local arm = (tip * self.scale - j.p) * Vector3.new(thick, 1, thick)
	local flat = arm.X * arm.X + arm.Z * arm.Z
	local long = math.sqrt(math.max(0.2, want.Magnitude ^ 2 - flat)) / math.abs(arm.Y)
	arm *= Vector3.new(1, long, 1)
	local up = math.abs(want.Unit.Y) > 0.98 and Vector3.zAxis or Vector3.yAxis
	local turn = CFrame.lookAt(Vector3.zero, want, up).Rotation * CFrame.lookAt(Vector3.zero, arm, -Vector3.zAxis).Rotation:Inverse()
	local grow = Vector3.new(thick, long, thick)
	j.part.Size = j.size * grow
	j.part.CFrame = CFrame.new(from) * turn * CFrame.new((j.c - j.p) * grow)
end

function Rig.Rest(self: any, name: string)
	local j: Joint = self.joints[name]
	j.part.Size = j.size
end

function Rig.Destroy(self: any)
	self.model:Destroy()
end

return Rig
