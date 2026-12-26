-- Balance simulator: plays whole matches with bots, without Play mode. Not part of the game.
-- Paste into a ModuleScript ServerStorage.SimTemp (Archivable = false), then in Edit mode:
--   local S = assert(loadstring(game.ServerStorage.SimTemp.Source))()
--   S.play("FlameChef", {react=.2,blur=3,slip=.5,dodge=.8}, {"R","Q"}, 3)      one player
--   S.team({"FlameChef","RubberCaptain"}, {react=.35,blur=6,slip=1.5,dodge=.5}, 3)   a team
-- returns { win, time, hp, dealt, hearts }. Bots: good as above, mid {.35,6,1.5,.5}, poor {.5,9,2.5,.2}.
local RS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService").Server
local base = getfenv()
local WS = Instance.new("Folder")
local counts = {}
local quiet = setmetatable({}, { __index = function(_, r) return { FireAllClients = function(_, k) local n = type(k) == "string" and k or type(k) == "table" and k.Type if n then counts[n] = (counts[n] or 0) + 1 end end, FireClient = function() end } end })
local fakeRun = { Heartbeat = { Connect = function() return { Disconnect = function() end } end } }
local cache, fakeGame, req = {}, { GetService = function(_, n) return n == "Workspace" and WS or n == "RunService" and fakeRun or game:GetService(n) end }, nil
req = function(m)
	if m.Name == "Remotes" then return quiet end
	if cache[m] == nil then
		local f = assert(loadstring(m.Source, m.Name))
		setfenv(f, setmetatable({ game = fakeGame, workspace = WS, require = req, script = m }, { __index = base }))
		cache[m] = f()
	end
	return cache[m]
end
local Cfg = req(RS.Shared.GameConfig)
local Engine, Rules, Stages = req(SS.BreakoutEngine), req(RS.Shared.TeamRules), req(RS.Shared.Stages)
function Engine:FireMatch(remote, ...) remote:FireAllClients(...) end -- bots are no Players: count what would be sent
local AI = { ShadowShogun = req(SS.BossAI), Shirogane = req(SS.Shirogane) }
if SS:FindFirstChild("Verdan") then AI.Verdan = req(SS.Verdan) end
local M = { counts = counts, Cfg = Cfg }
-- LV3 curses: how fast the bot is, and which way it goes
local function cursed(ai, st, pl, who, now)
	local v, sign = 1, 1
	if st.vineUntil then
		st.tiedAt = st.tiedAt or now
		if now - st.tiedAt > who.react * 2 + 0.3 then ai:TearVines(pl, st) st.tiedAt = nil else v = 0.35 end
	else st.tiedAt = nil end
	if now < (st.mirrorUntil or 0) then
		st.oddAt = st.oddAt or now
		if now - st.oddAt < who.react * 3 then sign = -1 end
	else st.oddAt = nil end
	return v, sign
end
function M.play(heroId, who, keys, stage, probe, limit)
	local rules = Rules.For(1, stage)
	local pl, hero = { UserId = 1, Name = "bot" }, Cfg.HeroById[heroId]
	local st = { player = pl, seat = 1, x = 0, z = Cfg.PADDLE_Z, width = rules.PaddleWidth, depth = Cfg.PADDLE_DEPTH, energy = 0, isDashing = false, dashIFramesUntil = 0, dashCooldownUntil = 0, slowUntil = 0, stunUntil = 0, style = Cfg.GachaPool.ById.SpiralOrb, heroId = heroId, hero = hero }
	local states, over, ai, e, n = { [pl] = st }, nil, nil, nil, 0
	e = Engine.new(states, { onBossDamaged = function(d, a, p) d = math.floor(d) if ai.Absorb then d = ai:Absorb(d) end if d > 0 then ai:TakeDamage(d, a, p) end end, onPass = function() end, bossHP = function() return ai.hp end, onDefeat = function() over = over or "lose" e.running = false end }, rules)
	ai = AI[rules.Stage.Boss].new(e, states, { onBossDefeated = function() over = over or "win" e.running = false end })
	e:Start() ai:Start()
	local aimFor, seen, off, nt, noise, flip, slide = nil, 0, 0, 0, 0, 0, 0
	local dt = 1 / 60
	while not over and e.clock:Now() < (limit or 420) do
		e:Step(dt) if over then break end
		if not e:IsFrozen() then
			ai:Step(dt) if over then break end
			if probe then probe(ai, e, st) end
			local now = e.clock:Now()
			if now > flip then flip = now + 0.5 st.dashIFramesUntil = math.random() < who.dodge and flip or 0 end
			if now >= st.stunUntil then
				local best, bt
				for _, b in e.balls do if not b.isClone and b.vz > 0.1 then local t = (Cfg.PADDLE_Z - b.z) / b.vz if not bt or t < bt then best, bt = b, t end end end
				local goal = st.x
				if not best then aimFor = nil elseif aimFor ~= best then aimFor, seen, off = best, now, (math.random() - 0.5) * st.width * 0.9 end
				if best and now - seen >= who.react then
					local x, w = best.x + best.vx * bt, e.halfWidth - best.radius
					x = (x + w) % (4 * w) if x > 2 * w then x = 4 * w - x end x -= w
					if now > nt then nt, noise = now + 0.25, (math.random() + math.random() + math.random() - 1.5) * 2 end
					goal = x + noise * who.blur * bt * math.sqrt(best.vx ^ 2 + best.vz ^ 2) / 24 + noise * who.slip + off * 0.6 * st.width / rules.PaddleWidth
				end
				local vk, sign = cursed(ai, st, pl, who, now)
				local v = rules.PaddleSpeed * vk
				local reach = 29 - st.width / 2
				if ai.ice and math.abs(st.x - ai.ice.X) <= ai.ice.Width / 2 then
					slide += (math.clamp((goal - st.x) * 4, -v, v) - slide) * math.min(1, 2.6 * dt)
					st.x = math.clamp(st.x + slide * dt, -reach, reach)
				else
					local step = math.clamp(goal - st.x, -v * dt, v * dt)
					slide = step / dt
					st.x = math.clamp(st.x + step * sign, -reach, reach)
				end
			end
			local want = keys[n % #keys + 1]
			if st.energy >= hero.Skills[want].Cost then
				local busy = false for _, b in e.balls do busy = busy or b.strike ~= nil or (not b.isClone and b.transformBehavior ~= nil) end
				if not busy and e:TriggerUltimate(pl, want) then n += 1 end
			end
			if e.teamGauge >= 100 then e:TriggerTeamSync(pl) end
		end
	end
	local r = { win = over == "win", time = e.clock:Now(), hp = ai.maxHP == math.huge and 0 or ai.hp / ai.maxHP, dealt = ai.dealt or 0, hearts = e.hearts }
	e:Stop() ai:Stop() return r
end
function M.team(heroes, who, stage, probe, limit)
	local n = #heroes
	local rules = Rules.For(n, stage)
	local states, bots, over, ai, e = {}, {}, nil, nil, nil
	for i, h in heroes do
		local pl = { UserId = i, Name = "bot" .. i, DisplayName = "bot" .. i }
		local st = { player = pl, seat = i, x = (i - (n + 1) / 2) * 12, z = Cfg.PADDLE_Z, width = rules.PaddleWidth, depth = Cfg.PADDLE_DEPTH, energy = 0, isDashing = false, dashIFramesUntil = 0, dashCooldownUntil = 0, slowUntil = 0, stunUntil = 0, style = Cfg.GachaPool.ById.SpiralOrb, heroId = h, hero = Cfg.HeroById[h] }
		states[pl] = st
		table.insert(bots, { pl = pl, st = st, seen = 0, off = 0, nt = 0, noise = 0, flip = 0, slide = 0, n = 0 })
	end
	e = Engine.new(states, { onBossDamaged = function(d, a, p) d = math.floor(d) if ai.Absorb then d = ai:Absorb(d) end if d > 0 then ai:TakeDamage(d, a, p) end end, onPass = function() end, bossHP = function() return ai.hp end, onDefeat = function() over = over or "lose" e.running = false end }, rules)
	ai = AI[rules.Stage.Boss].new(e, states, { onBossDefeated = function() over = over or "win" e.running = false end })
	e:Start() ai:Start()
	local dt = 1 / 60
	while not over and e.clock:Now() < (limit or 420) do
		e:Step(dt) if over then break end
		if not e:IsFrozen() then
			ai:Step(dt) if over then break end
			if probe then probe(ai, e, states) end
			local now = e.clock:Now()
			for i, b in bots do
				local st = b.st
				if now > b.flip then b.flip = now + 0.5 st.dashIFramesUntil = math.random() < who.dodge and b.flip or 0 end
				if now >= st.stunUntil then
					local best, bt
					for _, ball in e.balls do if not ball.isClone and ball.vz > 0.1 then
						local t = (Cfg.PADDLE_Z - ball.z) / ball.vz
						local score = t + (ball.owner == b.pl and 0 or 0.8)
						if not bt or score < bt then best, bt = ball, score end
					end end
					local goal = st.x
					if not best then b.aim = nil elseif b.aim ~= best then b.aim, b.seen, b.off = best, now, (math.random() - 0.5) * st.width * 0.9 end
					if best and now - b.seen >= who.react then
						local t = (Cfg.PADDLE_Z - best.z) / best.vz
						local x, w = best.x + best.vx * t, e.halfWidth - best.radius
						x = (x + w) % (4 * w) if x > 2 * w then x = 4 * w - x end x -= w
						if now > b.nt then b.nt, b.noise = now + 0.25, (math.random() + math.random() + math.random() - 1.5) * 2 end
						goal = x + b.noise * who.blur * t * math.sqrt(best.vx ^ 2 + best.vz ^ 2) / 24 + b.noise * who.slip + b.off * 0.6
					end
					local vk, sign = cursed(ai, st, b.pl, who, now)
					local v, reach = rules.PaddleSpeed * vk, 29 - st.width / 2
					st.x = math.clamp(st.x + sign * math.clamp(goal - st.x, -v * dt, v * dt), -reach, reach)
				end
				local key = ({ "R", "Q" })[b.n % 2 + 1]
				if st.energy >= st.hero.Skills[key].Cost and e:TriggerUltimate(b.pl, key) then b.n += 1 end
			end
			if e.teamGauge >= 100 then e:TriggerTeamSync(bots[1].pl) end
		end
	end
	local r = { win = over == "win", time = e.clock:Now(), hp = ai.maxHP == math.huge and 0 or ai.hp / ai.maxHP, dealt = ai.dealt or 0, hearts = e.hearts }
	e:Stop() ai:Stop() return r
end
return M
