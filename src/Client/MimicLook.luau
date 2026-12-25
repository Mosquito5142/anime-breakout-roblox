--!strict
-- Curse Wardens. While the Haunted Ring Swordsman plays a copied technique, the scene is the original one, title and all.
-- This only dresses the performer: a thin purple tint and a cursed ring at his feet, and the original's body where
-- the scene is built round that hero's own weapon, sleeves or doubles. Start(rig, data) returns what undoes it.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local P = require(script.Parent:WaitForChild("HauntedProps"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local A = CFrame.Angles

local GHOST: { [string]: boolean } = {
	RubberCaptain = true, TriplePirate = true, FoxRascal = true, SpinningCaptain = true, WallBreaker = true, SilverAssassin = true,
	ShadowSovereign = true, GoldenDancer = true, OrangeFighter = true, CrimsonCaptain = true, SpottedSurgeon = true, PolearmFighter = true,
	GoldenNightLord = true, RoyalPrince = true, CheckeredBlade = true, SleepyThunder = true, OrangeReaper = true, AntiMagicBoy = true, GreenHeir = true,
	SpikyAngler = true,
}

local MimicLook = {}
function MimicLook.Start(rig: any, data: any): () -> ()
	local ghost = GHOST[data.HeroId] == true
	if ghost then
		rig:SetForm(data.HeroId)
	end
	local hl = rig.highlight :: Highlight?
	if hl then
		hl.FillColor, hl.FillTransparency, hl.OutlineColor = P.CURSE, ghost and 0.8 or 0.9, P.CURSE:Lerp(P.INK, 0.35)
	end
	local m = P.Group("MimicRing", P.CURSE, 0.35, P.INK)
	local outer, inner = P.Torus(m, 30, P.CURSE), P.Torus(m, 24, P.NIGHT)
	local t0 = os.clock()
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local at, s = rig.pose.cf.Position, rig.pose.scale
		if at.Y < FLOOR - 20 then -- out of the picture
			outer(); inner()
			return
		end
		local open = 1 - (1 - math.clamp(t / 0.25, 0, 1)) ^ 3
		local ring = CFrame.new(at.X, math.max(FLOOR + 0.35, at.Y - s * 1.45), at.Z)
		outer(ring * A(0.05 * math.sin(t * 5), t * 3, 0.05 * math.cos(t * 5)), s * 1.75 * open, 0.17)
		inner(ring * A(0, -t * 4, 0), s * 1.5 * open, 0.12)
	end)
	return function()
		conn:Disconnect()
		m:Destroy()
		if hl then
			hl.FillTransparency, hl.OutlineColor = 1, Color3.fromRGB(14, 10, 22)
		end
		if ghost and rig.model:IsDescendantOf(game) then
			rig:SetForm(rig.heroId)
		elseif ghost then
			rig.formId = nil -- put away meanwhile: dressed again when it comes back
		end
	end
end

return MimicLook
