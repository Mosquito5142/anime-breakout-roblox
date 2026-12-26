--!strict
-- What the scripts of the later stages share: a clock that waits through cutscenes like the server's does, scenes
-- of the boss's side, and warning zones on the street that fill up until the blow lands.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local V = Vector3.new

local StageKit = { Now = 0 }

type Job = { from: number, to: number, step: ((number) -> ())?, done: (() -> ())? }
local jobs: { Job } = {}
local frozen = 0

;(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	if not LobbyShow.InMatch then
		return
	end
	frozen = math.max(frozen, type(d) == "table" and tonumber(d.Duration) or 2)
end)

-- Who only watches is sent no scene, just that the match stands still.
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and p.Spectating then
		frozen = p.Frozen and 0.25 or 0
	end
end)

-- Call once a frame. Returns the seconds of play in it: 0 while a scene is on.
function StageKit.Advance(dt: number): number
	local scene = math.min(dt, frozen)
	frozen -= scene
	local play = dt - scene
	StageKit.Now += play
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		local k = math.clamp((StageKit.Now - j.from) / math.max(1e-3, j.to - j.from), 0, 1)
		if j.step then
			j.step(k)
		end
		if k >= 1 then
			table.remove(jobs, i)
			if j.done then
				j.done()
			end
		end
	end
	return play
end

-- Runs step(0..1) over `seconds` of play, then done().
function StageKit.Run(seconds: number, step: ((number) -> ())?, done: (() -> ())?)
	table.insert(jobs, { from = StageKit.Now, to = StageKit.Now + seconds, step = step, done = done })
end

-- A scene in real time, while the match stands still: step(t, dt) every frame, t in seconds. The camera is its to use.
local scene = 0
function StageKit.Scene(seconds: number, step: (number, number) -> ())
	scene += 1
	local mine, t = scene, 0
	task.spawn(function()
		while mine == scene and t < seconds do
			local dt = RunService.RenderStepped:Wait()
			t += dt
			if mine == scene then
				step(math.min(t, seconds), dt)
			end
		end
		if mine == scene then
			CameraRig.Release()
			FX.Mood()
		end
	end)
end

-- Finishes everything at once, for leaving the stage.
function StageKit.Clear()
	scene += 1
	CameraRig.Release()
	for _, j in table.clone(jobs) do
		if j.step then
			j.step(1)
		end
	end
	table.clear(jobs)
end

-- A strip of street that is about to be hit, from x `left` to `right`. It is full when the blow lands.
function StageKit.Zone(left: number, right: number, z0: number, z1: number, seconds: number, color: Color3)
	local x, z, w, d = (left + right) / 2, (z0 + z1) / 2, right - left, z1 - z0
	local white = Color3.new(1, 1, 1)
	local parts = {
		FX.Box(CFrame.new(x, FLOOR + 0.25, z), V(w, 0.12, d), color, 0.62),
		FX.Box(CFrame.new(left, FLOOR + 0.35, z), V(0.25, 0.14, d), white, 0),
		FX.Box(CFrame.new(right, FLOOR + 0.35, z), V(0.25, 0.14, d), white, 0),
	}
	local fill = FX.Box(CFrame.new(x, FLOOR + 0.31, z), V(0.4, 0.12, d), color, 0.25)
	table.insert(parts, fill)
	StageKit.Run(seconds, function(k)
		fill.Size = V(math.max(0.4, w * k), 0.12, d)
		if k >= 1 then
			for _, p in parts do
				p:Destroy()
			end
		end
	end)
end

-- A round spot where something is about to appear.
function StageKit.Spot(x: number, z: number, radius: number, seconds: number, color: Color3)
	local ring = FX.Mesh("FX_Ring", CFrame.new(x, FLOOR + 0.3, z), V(radius, 4, radius), color, 0.05)
	local core = FX.Mesh("FX_Swirl", CFrame.new(x, FLOOR + 0.4, z), V(0.1, 0.1, 0.1), color, 0.3)
	local full = core.Size * 10 * V(radius, 0.4, radius)
	StageKit.Run(seconds, function(k)
		core.Size = full * math.max(0.05, k)
		core.CFrame = CFrame.new(x, FLOOR + 0.4, z) * CFrame.Angles(0, k * 9, 0)
		if k >= 1 then
			ring:Destroy()
			core:Destroy()
		end
	end)
end

return StageKit
