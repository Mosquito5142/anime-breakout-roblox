--!strict
-- Real 3D portraits for the interface: the very models used in play, posed inside a ViewportFrame.
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local StyleOrb = require(script.Parent:WaitForChild("StyleOrb"))

local Thumb = {}
local V = Vector3.new
local cache: { [string]: Model } = {}

local function still(parts: { Instance }): Model
	local m = Instance.new("Model")
	for _, p in parts do
		if p:IsA("BasePart") and p.Transparency < 1 then
			for _, c in p:GetChildren() do
				if not c:IsA("SurfaceAppearance") and not c:IsA("DataModelMesh") then
					c:Destroy()
				end
			end
			p.Parent = m
		end
	end
	return m
end

local function heroModel(id: string): Model
	local key = "hero:" .. id
	if not cache[key] then
		local rig = OrbHero.new(id)
		local p = rig.pose
		p.scale, p.mouth = 2, "MouthGrin"
		p.cf = CFrame.Angles(0, math.rad(-14), 0)
		p.rh = CFrame.new(1.3, 0.35, -0.75) * CFrame.Angles(math.rad(60), 0, 0)
		p.lh = CFrame.new(-1.32, -0.35, -0.2)
		rig:Render()
		cache[key] = still(rig.model:GetChildren())
		rig:Destroy()
	end
	return cache[key]
end

local function orbModel(id: string): Model
	local key = "orb:" .. id
	if not cache[key] then
		local orb = StyleOrb.new(id)
		orb:Set(V(0, 0, 0), 2.6)
		local parts: { Instance } = { orb.core, orb.glow, orb.halo }
		for _, e in orb.extras do
			table.insert(parts, e.p)
		end
		cache[key] = still(parts) -- takes the parts over, so the orb is not destroyed
	end
	return cache[key]
end

local function frame(parent: Instance, model: Model, eye: Vector3, at: Vector3, fov: number): ViewportFrame
	local f = Instance.new("ViewportFrame")
	f.BackgroundTransparency, f.Size = 1, UDim2.fromScale(1, 1)
	f.Ambient, f.LightColor, f.LightDirection = Color3.fromRGB(176, 170, 190), Color3.fromRGB(255, 250, 240), V(0.5, -0.8, 1)
	local cam = Instance.new("Camera")
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(eye, at), fov
	cam.Parent = f
	f.CurrentCamera = cam
	model:Clone().Parent = f
	f.Parent = parent
	return f
end

-- The whole ball character, feet included.
function Thumb.Hero(parent: Instance, id: string): ViewportFrame
	return frame(parent, heroModel(id), V(0, 0.7, -13), V(0, -0.15, 0), 31)
end
-- Closer, for small tiles.
function Thumb.Face(parent: Instance, id: string): ViewportFrame
	return frame(parent, heroModel(id), V(0, 0.8, -13), V(0, 0.45, 0), 27)
end
function Thumb.Orb(parent: Instance, id: string): ViewportFrame
	return frame(parent, orbModel(id), V(0, 1.2, -9), V(0, 0, 0), 38)
end

return Thumb
