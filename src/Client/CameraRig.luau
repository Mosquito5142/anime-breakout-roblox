--!strict
-- Tiny shared state between the cutscene director (writes) and ArenaController (reads).
local CameraRig = {
	Override = nil :: CFrame?, -- while set, the arena camera uses this exactly
	Fov = 70,
	Trauma = 0, -- 0..3, decays every frame
	Bounds = nil :: { X: number, MinZ: number, MaxZ: number }?, -- set during a cutscene: the lens stays inside the open street
	Preview = false, -- the practice street is open: views and effects of a live raid stand down
}

function CameraRig.Shake(amount: number)
	CameraRig.Trauma = math.min(3, math.max(CameraRig.Trauma, amount))
end

function CameraRig.Look(from: Vector3, to: Vector3, fov: number?, roll: number?)
	local b = CameraRig.Bounds
	if b then
		from = Vector3.new(math.clamp(from.X, -b.X, b.X), from.Y, math.clamp(from.Z, b.MinZ, b.MaxZ))
	end
	CameraRig.Override = CFrame.lookAt(from, to) * CFrame.Angles(0, 0, math.rad(roll or 0))
	CameraRig.Fov = fov or 70
end

function CameraRig.Release()
	CameraRig.Override = nil
	CameraRig.Bounds = nil
	CameraRig.Fov = 70
end

return CameraRig
