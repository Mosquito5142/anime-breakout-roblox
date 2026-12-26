-- Server side of spec_dome.py: watches the running match and keeps it calm (no boss attacks, no lost balls).
local V = game.ServerScriptService.Server
local BE = require(V.BreakoutEngine) local HP = require(game.ReplicatedStorage.Shared.HeroPowers)
local new, e = BE.new, nil
BE.new = function(...) e = new(...) return e end
local log, calm = {}, true
game:GetService("RunService").Heartbeat:Connect(function()
	if not e or not e.running then return end
	if e.bossAI then e.bossAI.hp = e.bossAI.maxHp or e.bossAI.hp if calm then e.bossAI.nextAttackTimer = 99 end end
	for p in e.playerStates do local x = e:GetPrimaryBall(p) if x and not x.strike and x.z > 27 then x.z = 27 x.vz = -math.abs(x.vz) end end
	local d = HP.SurgeonDome(e)
	if d or (log[#log] and log[#log][2] > 0) then log[#log + 1] = { workspace:GetServerTimeNow(), d and d.Left or 0, e:IsFrozen() and 1 or 0 } end
end)
local b = Instance.new("BindableFunction") b.Name = "SpecLive" b.Parent = V
b.OnInvoke = function(what, v)
	local p = game.Players:GetPlayers()[1]
	local heal = e and e.powers._surgeonHeal
	if what == "clear" then log = {} elseif what == "log" then return log
	elseif what == "hearts" then e.hearts = v elseif what == "combo" then e.combo = v
	elseif what == "charge" then heal.charge = heal.target * v heal.nextHealAt = e.clock:Now() + 999
	elseif what == "heal" then heal.nextHealAt = 0 heal.lockedUntil = 0 e.hearts = 1 HP.AddHealCharge(e, 1e5, false)
	elseif what == "state" then return { running = e ~= nil and e.running, hearts = e and e.hearts, max = e and e.maxHearts, combo = e and e.combo, gauge = e and HP.HealGauge(e), frozen = e and e:IsFrozen() }
	elseif what == "stack" then
		-- four surgeons: three pretend team mates, every one with a dome of his own; the engine is held still meanwhile
		local out, was, st = {}, e.running, e.playerStates[p]
		local keep = e.powers._surgeonHeal
		local key = "piercezone" .. p.UserId
		local function dome(n) e.powers["piercezone" .. n] = { x = 0, z = -26, r = 16, untilT = e.clock:Now() + 8, c = e.powers._lastC, pinball = true } end
		local function gain(domes, amount) for i = 1, 4 do e.powers["piercezone" .. i] = nil end e.powers[key] = nil for i = 1, domes do dome(i) end
			e.powers._surgeonHeal = { active = true, charge = 0, target = 0, nextHealAt = 1e9 }
			local inD = HP.GetSurgeonDome(e, { x = 0, z = -26 }) ~= nil HP.AddHealCharge(e, amount, inD) return e.powers._surgeonHeal.charge end
		out.one, out.four, out.none = gain(1, 10), gain(4, 10), gain(0, 10)
		local states = e.playerStates
		local function target(n, given) e.playerStates = {} for i = 1, n do e.playerStates[i] = st end e.powers._surgeonHeal = { active = true, charge = 0, target = 0, nextHealAt = 1e9, given = given } HP.AddHealCharge(e, 1, false) local t = e.powers._surgeonHeal.target e.playerStates = states return t end
		out.solo, out.team4, out.solo1, out.solo2 = target(1, 0), target(4, 0), target(1, 1), target(1, 2)
		-- the cooldown after a heart
		e.hearts = 1 e.powers._surgeonHeal = { active = true, charge = 0, target = 0, nextHealAt = 0 }
		HP.AddHealCharge(e, 1e5, false) local h = e.powers._surgeonHeal
		out.heartsAfter, out.lock, out.next = e.hearts, h.lockedUntil - e.clock:Now(), h.nextHealAt - e.clock:Now()
		HP.AddHealCharge(e, 100, true) out.inLock = h.charge
		h.lockedUntil = e.clock:Now() HP.AddHealCharge(e, 100, false) out.afterLock = h.charge
		HP.AddHealCharge(e, 1e5, false) out.heartsSecond, out.ready = e.hearts, h.charge >= h.target
		for i = 1, 4 do e.powers["piercezone" .. i] = nil end e.powers._surgeonHeal = keep e.hearts = e.maxHearts
		return out
	end
	return true
end
