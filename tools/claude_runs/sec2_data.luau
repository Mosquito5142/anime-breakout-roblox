-- Attacks on the economy, each group on its own fake players and stores, all groups at once. Copies of PlayerDataManager.
local V, RS = game.ServerScriptService.Server, game.ReplicatedStorage
local G, S = require(RS.Shared.GameConfig), require(RS.Shared.Stages)
local Http = game.HttpService
local out = {}
local function ck(n, c, why) table.insert(out, (c and "ok   " or "FAIL ") .. n .. (c and "" or "  <- " .. tostring(why))) end
local function store()
	local s = { disk = {}, calls = 0, lag = 0, down = false }
	function s:UpdateAsync(k, fn)
		s.calls += 1
		if s.lag > 0 then task.wait(s.lag) end
		if s.down then error("store is down") end
		local old = s.disk[k] and Http:JSONDecode(s.disk[k]) or nil
		local v = fn(old)
		if v ~= nil then s.disk[k] = Http:JSONEncode(v) end
		return v
	end
	return s
end
local count = 0
local function server(st) -- one more server, sharing whatever store it is given
	count += 1
	local env = { store = st, players = {}, owns = {} }
	_G["Sec" .. count] = env
	local c = V:FindFirstChild("SecPDM" .. count) -- made by sec2_pen.py: a script may not read sources
	env.nop = function() end
	env.onLeave = function(f) env.leave = f end env.onPass = function(f) env.pass = f end env.nop = function() end
	env.D = require(c) env.D.Init()
	return env
end
local id = 910000
local function player(env, uid)
	if not uid then id += 1 uid = id end
	local at = {}
	local p = { UserId = uid, Name = "F" .. uid, Parent = game.Players, at = at }
	function p:SetAttribute(k, v) at[k] = v end
	function p:GetAttribute(k) return at[k] end
	env.players[uid] = p
	env.D.GetProfile(p)
	return p
end
local function key(p) return "Player_" .. p.UserId end
local function disk(st, p) return st.disk[key(p)] and Http:JSONDecode(st.disk[key(p)]) end
local function rich(st, uid, t) t = t or {} t.Coins = t.Coins or 1e5 st.disk["Player_" .. uid] = Http:JSONEncode(t) end
local function fresh(env, t) id += 1 rich(env.store, id, t) return player(env, id) end
local function leave(env, p) p.Parent = nil env.players[p.UserId] = nil env.leave(p) end

local groups = {}
function groups.handover()
	local st = store() local A, B = server(st), server(st)
	local p = fresh(A)
	ck("handover: release works", A.D.Release(p) and disk(st, p).Lock == nil)
	local r = A.D.RollHero(p, "Standard", 10)
	ck("save-scum: no summon once the save is handed over", not r.Success, r.Message)
	ck("save-scum: no orb roll, equip or awakening either", not A.D.RollGacha(p, 1).Success and not A.D.EquipHero(p, "FlameChef").Success and not A.D.AwakenHero(p, "FlameChef").Success)
	A.D.Reclaim(p)
	task.wait(1)
	ck("teleport failed: everything works again", A.D.RollHero(p, "Standard", 1).Success)
	ck("teleport failed: the lock is back", disk(st, p).Lock ~= nil)
	-- slow hand-over, given up while it is still on its way
	local q = fresh(A) st.lag = 1
	task.spawn(A.D.Release, q) task.wait(0.2)
	ck("nothing can be rolled while the release is under way", not A.D.RollHero(q, "Standard", 1).Success)
	A.D.Reclaim(q) task.wait(1.5) st.lag = 0
	ck("late hand-over after a reclaim keeps the lock", disk(st, q).Lock ~= nil) 
	ck("and the session still saves", A.D.RollHero(q, "Standard", 1).Success)
	-- a server that is late must not bring an old state back
	local z = fresh(A, { Coins = 5000 })
	A.D.Release(z)
	local z2 = player(B, z.UserId)
	B.D.RollHero(z2, "Standard", 10) leave(B, z2) task.wait(0.3)
	local now = disk(st, z).Coins
	ck("played on elsewhere and left (no lock)", now <= 3600 and disk(st, z).Lock == nil, now)
	A.D.Reclaim(z) task.wait(0.3)
	-- home, raid, home, raid: every stop has to be able to save, old saves without an owner too
	local h, want = fresh(A, { Coins = 9000 }), 9000 local good = true
	for hop = 1, 4 do
		local here = hop % 2 == 1 and A or B
		if hop > 1 then h = player(here, h.UserId) end
		want += here.D.FinishMatch(h, 5, {}).Coins
		good = good and here.D.Release(h) and disk(st, h).Coins == want and disk(st, h).Lock == nil
		leave(here, h)
	end
	ck("four server changes: saved at every stop", good and want == 9020, `{want} {disk(st, h).Coins}`)
	ck("rollback dupe: the late server cannot write its 5000 coins back", disk(st, z).Coins == now, disk(st, z).Coins)
end
function groups.rejoin()
	local st = store() local A = server(st)
	local p = fresh(A, { Coins = 9000 }) st.lag = 1
	task.spawn(leave, A, p) task.wait(0.2)
	local back = player(A, p.UserId) st.lag = 0 -- same server, before the last save is through
	local before = disk(st, p).Coins
	task.wait(0.5)
	local r = A.D.RollHero(back, "Standard", 10)
	A.D.Release(back)
	ck("quick rejoin: the new visit is saved", r.Success and disk(st, p).Coins < before, `{before} -> {disk(st, p).Coins}`)
end
function groups.storeSpam()
	local st = store() local A = server(st) local p = fresh(A, { UnlockedHeroes = { "FlameChef", "PinkBrawler" } })
	task.wait(0.2) local c0, done = st.calls, 0
	for i = 1, 30 do if A.D.EquipHero(p, i % 2 == 0 and "FlameChef" or "PinkBrawler").Success then done += 1 end task.wait(0.2) end
	ck("store flood: 6 s of equipping writes at most twice", done >= 15 and st.calls - c0 <= 2, `{done} equips, {st.calls - c0} writes`)
	task.wait(8.5)
	ck("store flood: the last state does get saved", disk(st, p).EquippedHero == "FlameChef", disk(st, p).EquippedHero)
end
function groups.passes()
	local st = store() local A = server(st) local DOUBLE, HAUNTED = 2133598637, 2133782486
	local p = fresh(A)
	for _, k in { "Pass_DoubleCoins", "Pass_VIP", "Sub_MonthlyHeroPass", "StarterPackBought" } do p.at[k] = true end
	ck("spoofed attributes pay nothing extra", A.D.FinishMatch(p, 20, {}).Coins == 20)
	local q = fresh(A) A.owns[q.UserId .. "_" .. DOUBLE] = true
	A.pass(q, DOUBLE, true)
	ck("a real 2x pass pays double", A.D.FinishMatch(q, 20, {}).Coins == 40)
	A.pass(q, HAUNTED, false)
	A.pass(q, HAUNTED, true) -- the signal without the purchase: asks four times, then gives up
	ck("faked purchase signal unlocks nothing", not table.find(A.D.GetProfile(q).Receipts or {}, "x") and not q.at.Pass_HauntedSwordsman)
	A.owns[p.UserId .. "_" .. HAUNTED] = true A.pass(p, HAUNTED, true)
	task.wait(8.5) ck("a real one unlocks and is saved", p.at.Pass_HauntedSwordsman and table.find(disk(st, p).UnlockedHeroes, "HauntedSwordsman") ~= nil)
	ck("the faked one never reached the save", not table.find(disk(st, q).UnlockedHeroes or {}, "HauntedSwordsman"))
end
function groups.receipts()
	local st = store() local A = server(st) local p = fresh(A, { Coins = 0, FirstCoinBonusUsed = true })
	local OK, NO = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	local function buy(prod, pid, who) return A.D.ProcessReceipt({ PlayerId = (who or p).UserId, ProductId = prod, PurchaseId = pid }) end
	local function coins() return A.D.GetProfile(p).Coins end
	ck("receipt granted once, asked three times", buy(3752622817, "a") == OK and buy(3752622817, "a") == OK and buy(3752622817, "a") == OK and coins() == 750, coins())
	st.down = true local r = buy(3752622817, "b") st.down = false
	ck("store down: not granted", r == NO)
	ck("asked again: granted, coins once", buy(3752622817, "b") == OK and coins() == 1500, coins())
	ck("starter pack, and a second one that was paid for", buy(3752623351, "c") == OK and buy(3752623351, "d") == OK and coins() == 4500, coins())
	st.lag = 0.15 local two = {} for i = 1, 2 do task.spawn(function() two[i] = buy(3752622817, "tw") end) end task.wait(0.6) st.lag = 0
	ck("the same receipt twice at once: coins once", two[1] == OK and two[2] == OK and coins() == 5250, coins())
	local bad = 0
	for _, x in { 1, "x", {}, { PlayerId = 0 / 0, ProductId = 3752622817, PurchaseId = "z" }, { PlayerId = p.UserId, ProductId = 0 / 0, PurchaseId = "z" }, { PlayerId = p.UserId, ProductId = 3752622817 }, { PlayerId = p.UserId, ProductId = 3752622817, PurchaseId = string.rep("z", 200) } } do
		local ok, d = pcall(A.D.ProcessReceipt, x) if not ok or d ~= NO then bad += 1 end
	end
	ck("broken receipts refused without an error", bad == 0 and coins() == 5250, bad)
	-- bought at the moment they leave, asked again at the next visit
	st.lag = 0.5 local res task.spawn(function() res = buy(3752622817, "e") end) task.wait(0.1) leave(A, p) st.lag = 0
	local p2 = player(A, p.UserId) local again = A.D.ProcessReceipt({ PlayerId = p.UserId, ProductId = 3752622817, PurchaseId = "e" })
	ck("leaving during a purchase: exactly once", again == OK and A.D.GetProfile(p2).Coins == 6000, `{res} {A.D.GetProfile(p2).Coins}`)
end
function groups.arguments()
	local st = store() local A = server(st) local p = fresh(A, { UnlockedHeroes = { "FlameChef" } })
	local cyc = {} cyc.a = cyc
	local junk = { 0 / 0, math.huge, -math.huge, -1, 0, 1.5, 2, 11, 1e308, "10", string.rep("x", 1e5), "", {}, cyc, true, Vector3.zero, game, function() end }
	local errs, won, before = 0, 0, A.D.GetProfile(p).Coins
	local names = { "RollHero", "RollGacha", "AwakenHero", "ConvertDupeToShards", "EquipHero", "EquipBallStyle" }
	for _, j in junk do
		for _, n in names do
			local ok, r = pcall(A.D[n], p, if n == "RollHero" then "Standard" elseif n == "ConvertDupeToShards" then "FlameChef" else j, j)
			if not ok then errs += 1 elseif r.Success then won += 1 end
			local ok2, r2 = pcall(A.D[n], p, j, 1)
			if not ok2 then errs += 1 elseif r2.Success and n ~= "RollGacha" then won += 1 end
		end
		task.wait(0.45)
	end
	ck("junk arguments: no error, no gain, no coins moved", errs == 0 and won == 0 and A.D.GetProfile(p).Coins == before, `{errs} {won} {before} {A.D.GetProfile(p).Coins}`)
end
function groups.mutex()
	local st = store() local A = server(st) local p = fresh(A, { Coins = 1500, UnlockedHeroes = { "FlameChef" } })
	local n = 0
	for _ = 1, 40 do task.spawn(function() local r = A.D.RollHero(p, "Standard", 10) if r.Success then n += 1 end end) end
	task.wait(0.5)
	ck("40 summons at once with money for one", n == 1 and A.D.GetProfile(p).Coins == 0, `{n} {A.D.GetProfile(p).Coins}`)
	local q = fresh(A) local get = A.D.GetProfile(q)
	G.BannerById.SecBroken = { Id = "SecBroken", Pity = 10, PityRank = 0, Odds = {} } -- the summon itself breaks
	local r = A.D.RollHero(q, "SecBroken", 1) G.BannerById.SecBroken = nil
	task.wait(0.5)
	ck("an error inside never leaves the player locked", r.Success == false and A.D.RollHero(q, "Standard", 1).Success)
end
function groups.dailyCap()
	local st = store() local A = server(st) local p = fresh(A, { Coins = 0 }) local got = 0
	for i = 1, 8 do got += A.D.FinishMatch(p, 35, {}).Coins leave(A, p) p = player(A, p.UserId) end
	ck("daily cap holds over 8 rejoins", got == 80 and A.D.GetProfile(p).Coins == 80, `{got} {A.D.GetProfile(p).Coins}`)
	local a = A.D.FinishMatch(p, 0, { Play = 3 }).QuestCoins leave(A, p) p = player(A, p.UserId)
	ck("a quest pays once a day", a == 45 and A.D.FinishMatch(p, 0, { Play = 3 }).QuestCoins == 0)
	ck("broken amounts pay nothing", A.D.FinishMatch(p, 0 / 0, {}).Coins == 0 and A.D.FinishMatch(p, math.huge, {}).Coins == 0 and not A.D.RecordScore(p, 0 / 0, false, 1))
end
-- Alone at the end, because it flips the switch for everybody.
local function live()
	G.TEST_MODE = false
	local st = store() local A = server(st) local p = player(A) local v = A.D.GetProfile(p)
	ck("TEST_MODE off: 250 coins, no hero, nothing unlocked", v.Coins == 250 and v.EquippedHero == "" and #v.UnlockedHeroes == 0 and #v.UnlockedStyles == 1)
	ck("TEST_MODE off: equipping what one does not own", not A.D.EquipHero(p, "RubberCaptain").Success and not A.D.EquipBallStyle(p, "VoidSpiralStar").Success)
	ck("TEST_MODE off: a save of its own", A.name == "AnimeBreakout_PlayerData_Live1", A.name)
	ck("TEST_MODE off: stages locked", S.Access(1, 0) == "Open" and S.Access(2, 0) == "Locked" and S.Access(3, 1) == "Locked" and S.Access(3, 2) == "Open")
	local c = V.SecBoard
	ck("TEST_MODE off: the real boards", require(c).VERSION == "v1")
	G.TEST_MODE = true
end
local b = Instance.new("BindableFunction") b.Name = "SecData" b.Parent = V
local left, t0 = 0, os.clock()
task.spawn(function()
	for name, f in groups do left += 1 task.spawn(function() local ok, e = xpcall(f, debug.traceback) if not ok then ck(name .. " ran through", false, e) end left -= 1 end) end
end)
b.OnInvoke = function()
	while left > 0 and os.clock() - t0 < 70 do task.wait(0.1) end
	ck("all groups finished", left == 0, left)
	local ok, e = pcall(live) G.TEST_MODE = true ck("live settings ran through", ok, e)
	return table.concat(out, "\n")
end
