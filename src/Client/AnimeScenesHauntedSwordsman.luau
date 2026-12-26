--!strict
-- Curse Wardens. The Haunted Ring Swordsman: MimicCopy, SwordDomain and GuardianSpiritRampage.
-- AnimeScenes hands over its kit and merges what this returns. Props come from HauntedProps, SmoothPlastic only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local P = require(script.Parent:WaitForChild("HauntedProps"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp = math.rad, math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every = kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	local DOWN = A(rad(-90), 0, 0) -- the point of the katana to the ground
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- what is parked on the stage steps out of the picture
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(parked, b)
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, d) end
				end
			end
		end
		local function set(on: boolean)
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked) end
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end

	------------------------------------------------------------------ Q: the copy itself is PowerFX, here he only calls for it
	function scenes.MimicCopy(c)
		local p, S, pos = begin(c)
		p.swords = 1
		watch(c, function(_, t) -- short, and it stays close: the copied technique's own scene cuts in right after it
			local up = out(seg(t, 0.02, 0.26))
			local call = smooth(seg(t, 0.3, 0.5))
			face(p, t < 0.2 and "Shut" or "Open", t < 0.35 and "Smirk" or "Grin")
			p.swords = 1
			p.cf = body(pos, pi - 0.25, S, 0.5 * call, rad(6 * up - 10 * call))
			p.rh, p.bladeR = reach(1.35, -0.75, -0.2), A(rad(-35), rad(-25), 0)
			p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-1.35, 0.85, -0.7, 30), up)
			if t > 0.2 and c.once("ring") then P.Glint(c.rig:HandWorld(true).Position + V(0, 0.3, 0.6), 2.8); FX.Sound("tick", 1.7, 1.1) end
			cam(pos + V(-2.8, 4, 12.6 - 1.6 * smooth(t / 0.75)), pos + V(0, 3.3, 0), 50, -4)
		end)
	end

	------------------------------------------------------------------ E: he plants the sword, the domain opens from it
	function scenes.SwordDomain(c)
		local p, S, pos = begin(c)
		local hit = c.data.HitAt
		p.swords = 1
		FX.Mood(hex("9A86C8"), -0.25, 0.35, -0.2)
		run(c, hit, function(k)
			local lift, drop = out(seg(k, 0, 0.5)), inn(seg(k, 0.68, 1), 2)
			face(p, k < 0.45 and "Shut" or "Open", k < 0.68 and "Smirk" or "Open")
			p.swords = 1
			p.cf = body(pos, pi - 0.35, S, 1.1 * lift * (1 - drop), rad(8 * lift - 20 * drop))
			local high, low = reach(0.45, 1.45, -0.75), reach(0.35, -0.15, -1.35)
			p.rh = reach(1.35, -0.4, -0.4):Lerp(high, lift):Lerp(low, drop)
			p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(0.05, 1.7, -0.75), lift):Lerp(reach(-0.05, 0.1, -1.35), drop)
			p.bladeR = DOWN
			if k > 0.4 and c.once("up") then FX.Sound("draw", 0.9, 1.2); P.Glint(c.rig:HandWorld().Position + V(0, -2, 1), 3) end
			if drop > 0 and c.once("down") then FX.Sound("lunge", 0.8, 1.1) end
			cam(pos + V(5.4 - k, 2.4 + k, 12.5 - k), pos + V(0, 3.9, 0), 52, 6 - k * 3)
		end)
		local foot = V(pos.X, FLOOR + 0.4, pos.Z + 2.6)
		P.Hoop(foot, 1, 12, P.LILAC, 0.45); P.Hoop(foot + V(0, 0.2, 0), 1, 7, WHITE, 0.3)
		FX.Puffs(foot, 7, 6, 1.4, hex("B8AFCF"), 0.5, 1.5)
		FX.ImpactFrame(P.LILAC); FX.Sound("boom", 0.7, 1.2); FX.Sound("void", 0.8, 1.2, 0.6); FX.Shake(1.6)
		watch(c, function(_, t)
			local T = t - hit
			face(p, "Open", "Smirk")
			p.cf = body(pos, pi - 0.35, S, 0, rad(-20 * (1 - seg(T, 0.1, 0.4))))
			p.rh, p.lh, p.bladeR = reach(0.35, -0.15, -1.35), reach(-0.05, 0.1, -1.35), DOWN
			settle(seg(T, 0.08, 0.5), pos + V(3.6, 3, 9.5), pos + V(0, 3.4, 0), 52, 3)
		end)
	end

	------------------------------------------------------------------ R
	-- the left hand, for one close shot: fingers up, back of the hand to -Z. The third finger waits for the ring
	local function closeHand(c: any): any
		local m = keep(c, P.Group("RingHand", hex("DDB49E"), 0.55, P.INK))
		local SKIN, SHADE = hex("EFD3BF"), hex("D9B4A0")
		local g = keep(c, P.Group("VowRing", P.SILVER, 0.35, P.INK))
		local list: { any } = {}
		local function add(shape: string, color: Color3, size: Vector3, cf: CFrame) table.insert(list, { q = P.Solid(m, shape, color), size = size, cf = cf }) end
		add("ball", SKIN, V(2.5, 2.7, 1.1), CFrame.new(0, 0, 0))
		add("ball", SKIN, V(2.2, 1.4, 1.05), CFrame.new(0, -0.9, 0))
		add("tube", SKIN, V(1.4, 1.25, 1.1), CFrame.new(0, -1.9, 0) * A(0, 0, pi / 2))
		add("tube", P.COAT, V(1.8, 2.3, 2.1), CFrame.new(0, -3.1, 0) * A(0, 0, pi / 2))
		add("tube", P.SILVER, V(0.25, 2.45, 2.25), CFrame.new(0, -2.3, 0) * A(0, 0, pi / 2))
		local FINGERS: { any } = { { -0.98, 0.75, 1.35, 0.2 }, { -0.36, 1.12, 1.75, 0.06 }, { 0.3, 1.18, 1.9, -0.05 }, { 0.92, 0.95, 1.6, -0.18 } }
		local ringAt = CFrame.identity
		for i, f in FINGERS do
			local cf = CFrame.new(f[1], f[2], 0) * A(0, 0, f[4])
			local w = i == 1 and 0.5 or 0.6
			add("tube", SKIN, V(f[3], w, w), cf * CFrame.new(0, f[3] / 2, 0) * A(0, 0, pi / 2))
			add("ball", SKIN, V(w, w, w), cf * CFrame.new(0, f[3], 0))
			add("ball", SHADE, V(w * 0.7, w * 0.35, 0.2), cf * CFrame.new(0, f[3] * 0.52, -w * 0.45))
			add("ball", hex("F8E9E2"), V(w * 0.62, w * 0.8, 0.16), cf * CFrame.new(0, f[3] + 0.02, -w * 0.44))
			if i == 2 then ringAt = cf end
		end
		add("tube", SKIN, V(1.5, 0.66, 0.66), CFrame.new(1.45, 0.05, -0.1) * A(0, 0, rad(48)))
		add("ball", SKIN, V(0.66, 0.66, 0.66), CFrame.new(1.94, 0.6, -0.1))
		local band, line = P.Torus(g, 22, P.SILVER), P.Torus(g, 22, P.CURSE)
		local stone = P.Solid(g, "ball", P.CURSE)
		return {
			Draw = function(cf: CFrame, s: number, k: number) -- k: 0 above the finger tip, 1 = on
				for _, q in list do
					q.q.Size, q.q.CFrame = q.size * s, cf * CFrame.new(q.cf.Position * s) * q.cf.Rotation
				end
				local o = cf * CFrame.new(ringAt.Position * s) * ringAt.Rotation * CFrame.new(0, lerp(3.4, 0.5, k) * s, 0) * A((1 - k) * 0.5, (1 - k) * 3, 0)
				band(o, 0.4 * s, 0.2 * s); line(o, 0.43 * s, 0.08 * s)
				stone.Size, stone.CFrame = V(0.34, 0.3, 0.26) * s, o * CFrame.new(0, 0, -0.5 * s)
				return o.Position
			end,
			Hide = function() m.Parent, g.Parent = nil, nil end,
		}
	end
	-- the title card over the last shot
	local function card(c: any): (number) -> ()
		local gui = keep(c, Instance.new("ScreenGui"))
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "RingVowCard", true, false, 6, false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		local bar = Instance.new("Frame")
		bar.AnchorPoint, bar.Position, bar.BorderSizePixel = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.3), 0
		bar.BackgroundColor3, bar.BackgroundTransparency, bar.Rotation, bar.Parent = P.INK, 0.12, -3, gui
		local grad = Instance.new("UIGradient")
		grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) })
		grad.Parent = bar
		local function word(text: string, y: number, h: number, color: Color3, font: string): TextLabel
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3 = 1, text, true, color
			l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.9, h)
			l.FontFace = Font.new(font, Enum.FontWeight.Bold)
			local s = Instance.new("UIStroke")
			s.Thickness, s.Color, s.Parent = 2, P.CURSE, l
			l.Parent = bar
			return l
		end
		word("誓約解放", 0.4, 0.6, WHITE, "rbxasset://fonts/families/NotoSansJP.json")
		word("RING VOW", 0.82, 0.24, P.ICE, "rbxasset://fonts/families/Bangers.json")
		return function(k: number)
			gui.Enabled = k > 0
			bar.Size = UDim2.fromScale(lerp(1.4, 1, out(k, 4)), 0.24 * out(k * 1.6, 3))
		end
	end

	function scenes.GuardianSpiritRampage(c)
		c.pos = V(clamp(c.pos.X, -20, 20), FLOOR, clamp(c.pos.Z, 4, 27))
		local p, S, pos = begin(c, 2.3)
		local hit = c.data.HitAt
		local clear = clearing(c)
		clear(true)
		p.swords = 1
		local hand = closeHand(c)
		local spirit = P.Spirit()
		keep(c, { Destroy = function() spirit.Destroy() end })
		local beam = P.Beam()
		keep(c, { Destroy = function() beam.Destroy() end })
		local title = card(c)
		-- a purple light at their backs
		local rim = keep(c, P.Solid(FX.Folder, "box", P.CURSE, 1))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = P.CURSE, 40, 0, false, rim
		local orb = keep(c, P.Group("CurseCharge", P.LILAC, 0.25, P.INK))
		local ball, seed = P.Solid(orb, "ball", P.CURSE, 0.25), P.Solid(orb, "ball", WHITE)
		local rings = { P.Torus(orb, 18, P.LILAC), P.Torus(orb, 18, P.NIGHT) }
		-- he faces the boss from the first shot to the last; the spirit stands at his back
		local root = CFrame.new(pos + V(0, 0, 6.5))
		local BIG = 1.15
		local mouth = spirit.Grip(root, BIG)
		spirit.Draw(root, BIG, 0, { rise = -0.4 })
		FX.Mood(hex("8C78B8"), -0.2, 0.2, -0.15)

		-- 1. the ring slides on: until then his own hand is bare
		local rig = c.rig
		rig:_show("Wear1", false)
		keep(c, { Destroy = function() rig:_show("Wear1", true) end })
		run(c, 0.5, function(k, _, t)
			face(p, "Shut", "Smirk")
			p.cf = body(pos, 0, S)
			p.lh = reach(-1.1, -0.6, 0.3)
			local at = pos + V(-1.2, 4.1, -5.4)
			local on = smooth(seg(k, 0.08, 0.62))
			local ringAt = hand.Draw(CFrame.new(at) * A(rad(6), sin(t * 2) * 0.05 + 0.2, rad(4)), 0.8, on)
			if on >= 1 and c.once("on") then
				P.Glint(ringAt + V(0, 0, -0.7), 2.2, 0.3)
				P.Hoop(CFrame.new(ringAt) * A(pi / 2, 0, 0), 0.4, 4, P.CURSE, 0.35)
				FX.Flash(P.CURSE, 0.4, 0.25); FX.Sound("tick", 1.5, 1.5); FX.Sound("void", 1.4, 1, 0.4)
			end
			cam(at + V(1.3 - k * 0.5, 0.9, -5.6 + k * 0.7), at + V(0, 0.55, 0), 44, 5)
		end)
		hand.Hide()
		rig:_show("Wear1", true)

		-- 2. it erupts behind him
		FX.Sound("boom", 0.6, 1.4); FX.Sound("void", 0.6, 1.3, 0.7); FX.Shake(1.8)
		local back = root.Position + V(0, 0.3, 0)
		P.Hoop(back, 2, 17, P.CURSE, 0.5); P.Hoop(back + V(0, 0.3, 0), 1, 11, P.LILAC, 0.4)
		FX.Puffs(back + V(0, 0, 6), 8, 12, 1.5, hex("4A3A66"), 0.6, 3)
		local function him(t: number, lean: number)
			p.swords = 1
			p.cf = body(pos, 0, S, 0, rad(lean))
			p.rh, p.bladeR = reach(1.35, -0.65, -0.3), A(rad(-30), rad(-30), 0)
			p.lh = reach(-1.45, 0.45, -0.75, 40 + sin(t * 20))
		end
		run(c, 0.95, function(k, _, t)
			face(p, "Open", "Smirk"); him(t, 6)
			local e = out(seg(k, 0, 0.65), 3)
			spirit.Draw(root, BIG, t, { rise = e + 0.06 * sin(k * pi), handR = V(6.4, 5 + e * 7, -1.5), handL = V(-6.4, 5 + e * 7, -1.5), jaw = seg(k, 0.3, 0.7), spread = 1, lean = -0.02 })
			rim.CFrame, l.Brightness = root * CFrame.new(0, 9, 7), 2.5 * e
			if k > 0.35 and c.once("roar") then FX.Sound("thunder", 0.6, 1.2); FX.Shake(1.4) end
			cam(pos + V(7 - k * 2, 2.4, -15 - k * 2), pos + V(-0.5, 8, 3), 62, -5)
		end)

		-- 3. the charge
		FX.Mood(hex("6A4AA8"), -0.62, 0.2, -0.35)
		FX.Sound("charge", 0.8, 1.2)
		run(c, hit, function(k, dt, t)
			face(p, "Open", "Open"); him(t, 8)
			local shut = smooth(seg(k, 0, 0.35))
			local grip = V(3.3, 7.8, -5.4)
			spirit.Draw(root, BIG, t, { handR = V(6.4, 12, -1.5):Lerp(grip, shut), handL = V(-6.4, 12, -1.5):Lerp(grip * V(-1, 1, 1), shut), jaw = 1, spread = 0.9, lean = 0.05 - 0.12 * k })
			local r = (0.6 + 3.4 * inn(k, 1.4)) * (1 - 0.35 * seg(k, 0.88, 1))
			ball.Size, ball.CFrame = Vector3.one * r * (1 + 0.06 * sin(t * 50)), CFrame.new(mouth)
			seed.Size, seed.CFrame = Vector3.one * r * 0.55, CFrame.new(mouth)
			rings[1](CFrame.new(mouth) * A(t * 9, 0.5, 0), r * 0.85, 0.16); rings[2](CFrame.new(mouth) * A(1.2, 0, t * -11), r * 1.05, 0.2)
			rim.CFrame, l.Brightness = root * CFrame.new(0, 9, 7), 3 + 3 * k
			if every(t, dt, 18) then
				local a, h = FX.Rng:NextNumber(0, 6.28), FX.Rng:NextNumber(-1, 1)
				local q = P.Solid(FX.Folder, "box", h > 0 and P.LILAC or P.ICE)
				q.Size, q.CFrame = V(0.4, 0.4, 1.8), CFrame.lookAt(mouth + V(cos(a) * 8, h * 6, sin(a) * 5 - 2), mouth)
				FX.Fade(q, 0.22, { CFrame = CFrame.new(mouth), Size = V(0.1, 0.1, 0.4), Transparency = 0.2 }, "Quad", "In")
			end
			if every(t, dt, 9) then FX.Shake(0.4 + k) end
			cam(pos + V(-10 + k * 2, 6 + k * 1.5, -14.5 + k * 2), pos + V(0, 9.4, 1), 58, 6 - k * 3)
		end)

		-- 4. the beam, 5. the boss
		clear(false)
		for _, q in { ball, seed } do q.CFrame = P.AWAY end
		rings[1](); rings[2]()
		local target = V(BOSS.X, FLOOR + 8, BOSS.Z + 3)
		FX.Mood(hex("B8A0E8"), -0.2, 0.08, 0)
		local function high(T: number) cam(pos + V(17 - T * 4, 27, 22), V(pos.X * 0.4, FLOOR + 3, -9), 66, -5) end
		high(0) -- the picture hangs on the new angle, not on the old one
		beam.Draw(mouth, target, 1, hit)
		CameraRig.Hit(1.4); FX.ImpactFrame(P.LILAC); FX.Shake(3)
		FX.Sound("boom", 0.45, 1.8); FX.Sound("energyBlast", 0.7, 1.5)
		watch(c, function(_, t)
			local T = t - hit
			face(p, "Open", "Open"); him(t, 10)
			local w = (0.8 + 0.2 * out(seg(T, 0, 0.08))) * (1 - inn(seg(T, 0.6, 0.86), 2))
			local tip = target
			beam.Draw(mouth, tip, w, t)
			spirit.Draw(root, BIG, t, { handR = V(6.6, 8, -4.5), handL = V(-6.6, 8, -4.5), jaw = 1, spread = 1, lean = 0.12 })
			rim.CFrame, l.Brightness = root * CFrame.new(0, 9, 7), 4 * (1 - seg(T, 0.5, 0.9))
			if T > 0.1 and c.once("reach") then
				P.Hoop(CFrame.new(target) * A(pi / 2, 0, 0), 2, 16, WHITE, 0.4); FX.Sound("blast", 0.7, 1.3)
			end
			if T < 0.55 then
				high(T)
			else
				if c.once("impact") then
					CameraRig.Hit(1); FX.Shake(2.6); FX.Sound("boom", 0.6, 1.6)
					P.Hoop(V(BOSS.X, FLOOR + 0.5, BOSS.Z + 5), 3, 24, P.LILAC, 0.5); P.Hoop(CFrame.new(target) * A(pi / 2, 0, 0), 2, 13, P.CURSE, 0.45)
					FX.Puffs(V(BOSS.X, FLOOR + 2, BOSS.Z + 6), 10, 13, 2.6, hex("6B5A8E"), 0.6, 4)
				end
				local k = seg(T, 0.55, 1)
				title(k)
				cam(V(BOSS.X + 12 - k * 2, FLOOR + 5, BOSS.Z + 26 - k * 2), V(BOSS.X, FLOOR + 10, BOSS.Z), 58, 6)
			end
		end)
	end

	return scenes
end
