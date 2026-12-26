-- Server side of the live attacks: watches the running match, and keeps it alive while the client attacks.
local V, G = game.ServerScriptService.Server, require(game.ReplicatedStorage.Shared.GameConfig)
local BE = require(V.BreakoutEngine) local new, e = BE.new, nil
BE.new = function(...) e = new(...) return e end
local quiet = true
game:GetService("RunService").Heartbeat:Connect(function()
	if not e or not e.running then return end
	e.hearts = e.maxHearts
	if quiet and e.bossAI then e.bossAI.nextAttackTimer = 99 end
	for p in e.playerStates do local x = e:GetPrimaryBall(p) if x and not x.strike and x.z > 27 then x.z = 27 x.vz = -math.abs(x.vz) end end
end)
local b = Instance.new("BindableFunction") b.Name = "SecLive" b.Parent = V
b.OnInvoke = function(what, v)
	local p = game.Players:GetPlayers()[1] local st = e and e.playerStates[p]
	if what == "state" then
		return { x = st and st.x, energy = st and st.energy, isDashing = st and st.isDashing, iframes = st and st.dashIFramesUntil - e.clock:Now(), hp = e and e.bossAI and e.bossAI.hp, gauge = e and e.teamGauge,
			running = e ~= nil and e.running, speed = e and e.rules.PaddleSpeed, frozen = e and e:IsFrozen(), test = G.TEST_MODE, pass = p:GetAttribute("SecSpoof"),
			group = p.Character and p.Character.PrimaryPart.CollisionGroup, solid = game:GetService("PhysicsService"):CollisionGroupsAreCollidable("PlayerBodies", "PlayerBodies"), floor = game:GetService("PhysicsService"):CollisionGroupsAreCollidable("PlayerBodies", "Default") }
	elseif what == "energy" then st.energy = v elseif what == "gauge" then e.teamGauge = v elseif what == "test" then G.TEST_MODE = v
	elseif what == "x" then st.x, st.moveBudget = v, 0
	elseif what == "race" then -- how far a shield gets in v seconds of the server's own time
		st.x, st.moveBudget, st.lastInputAt = -24, 0, os.clock() local t = os.clock() task.wait(v) return { far = st.x + 24, took = os.clock() - t }
	elseif what == "stun" then st.stunUntil = e.clock:Now() + v
	elseif what == "hit" then e.bossAI:ResolvePlayerHit(p, st, false, "ClawWave") return { stunned = e.clock:Now() < st.stunUntil } end
	return {}
end
