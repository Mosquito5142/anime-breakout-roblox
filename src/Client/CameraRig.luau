--!strict
-- Tiny shared state between the cutscene director (writes) and ArenaController (reads).
local CameraRig = {
	Override = nil :: CFrame?, -- while set, the arena camera uses this exactly
	Fov = 70,
	Trauma = 0, -- 0..3, decays every frame
	Cap = 3, -- a scene may set it lower: nobody shakes its picture harder than that. Release puts it back
	Bounds = nil :: { X: number, MinZ: number, MaxZ: number }?, -- set during a cutscene: the lens stays inside the open street
	Preview = false, -- the practice street is open: views and effects of a live raid stand down
}

local holdUntil, holdNext, punchAt, punch = 0, 0, 0, 0

-- A heavy blow connects: the picture hangs for a few frames and the lens kicks in.
function CameraRig.Hit(strength: number?)
	local now = os.clock()
	if now < holdNext then
		return
	end
	local s = strength or 1
	holdUntil, holdNext = now + 0.07 * s, now + 0.5
	punchAt, punch = now, 9 * s
end
function CameraRig.Held(): boolean
	return os.clock() < holdUntil
end

function CameraRig.Shake(amount: number)
	CameraRig.Trauma = math.min(CameraRig.Cap, math.max(CameraRig.Trauma, amount))
end

function CameraRig.Look(from: Vector3, to: Vector3, fov: number?, roll: number?)
	if CameraRig.Override and CameraRig.Held() then
		return
	end
	local now = os.clock()
	local b = CameraRig.Bounds
	if b then
		from = Vector3.new(math.clamp(from.X, -b.X, b.X), from.Y, math.clamp(from.Z, b.MinZ, b.MaxZ))
	end
	-- somebody is holding this camera
	local far = math.min((to - from).Magnitude, 30)
	local drift = Vector3.new(math.noise(now * 0.7, 3), math.noise(now * 0.8, 9), 0) * far * 0.012
	CameraRig.Override = CFrame.lookAt(from, to + drift) * CFrame.Angles(0, 0, math.rad((roll or 0) + math.noise(now * 0.6, 21) * 0.8))
	CameraRig.Fov = (fov or 70) - punch * math.exp(-(now - punchAt) * 9)
end

function CameraRig.Release()
	CameraRig.Override = nil
	CameraRig.Bounds = nil
	CameraRig.Cap = 3
	CameraRig.Fov = 70
end

return CameraRig
