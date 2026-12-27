local V = game.ServerScriptService.Server
local RS = game.ReplicatedStorage
local A = require(RS.Shared.Awakening)
local G = require(RS.Shared.GameConfig)
local HP = require(RS.Shared.HeroPowers)
local F = require(RS.Shared.Fusion)
local BE = require(V.BreakoutEngine)
local new = BE.new
local engine
BE.new = function(...) engine = new(...) return engine end
local b = Instance.new("BindableFunction") b.Name = "AwTestRun" b.Parent = V
local out = {}
local function ck(n, c) table.insert(out, (c and "ok   " or "FAIL ") .. n) end
local function near(a, x, t) return a ~= nil and math.abs(a - x) < (t or 1e-3) end

local function data()
	-- a private copy on a private store
	local mod = V:WaitForChild("PDMTest") -- made by aw1_unit.py
	local disk = {}
	local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in t do o[k] = deep(v) end return o end
	_G.AwStore = { UpdateAsync = function(_, k, fn) local v = fn(deep(disk[k])) if v ~= nil then disk[k] = game.HttpService:JSONDecode(game.HttpService:JSONEncode(v)) end return deep(disk[k]) end }
	local D = require(mod)
	local n = 0
	local function fake(save)
		n += 1
		local p = { UserId = 900000 + n, Parent = game.Players, SetAttribute = function() end }
		if save then disk["Player_" .. p.UserId] = save end
		D.GetProfile(p)
		return p
	end
	local function call(f, ...) task.wait(0.07) return f(...) end
	local test = G.TEST_MODE
	-- summons go through the real RollHero with a banner that can only give one hero
	local banner = G.BannerById.Standard
	local odds = banner.Odds
	local function only(id) banner.Odds = { { Hero = G.HeroById[id], Chance = 100 } } banner.PityRank = 0 end
	local rank = banner.PityRank
	for k, h in G.HeroById do if A.Heroes[k] and not h then ck("unknown hero " .. k, false) end end

	only("FlameChef")
	local p = fake({ Coins = 1e5 })
	local r = D.RollHero(p, "Standard", 1)
	ck("first hero: new, no copy", r.Success and not r.IsDuplicate and r.DupeAdded == 0 and r.CoinRefund == 0 and next(r.Profile.Dupes) == nil and r.Coins == 1e5)
	r = D.RollHero(p, "Standard", 1)
	ck("again: one copy, no coins", r.IsDupe and r.DupeAdded == 1 and r.ShardsAdded == 0 and r.CoinRefund == 0 and r.Refund == 0 and r.Profile.Dupes.FlameChef == 1 and r.Coins == 1e5 - 150)
	r = D.RollHero(p, "Standard", 10)
	ck("x10: ten copies told and kept", r.DupeAdded == 10 and #r.Rolls == 10 and r.Profile.Dupes.FlameChef == 11)
	for _ = 1, 3 do D.RollHero(p, "Standard", 1) end r = D.RollHero(p, "Standard", 10) local coins = r.Coins
	local spent, before = {}, 24
	ck("24 copies in hand", r.Profile.Dupes.FlameChef == 24)
	for l = 1, 6 do
		local q = call(D.AwakenHero, p, "FlameChef")
		spent[l] = before - (q.Profile.Dupes.FlameChef or 0)
		before = q.Profile.Dupes.FlameChef or 0
		ck("A" .. l .. " " .. tostring(q.Message or ""), q.Success and q.Level == l and D.GetAwakenLevel(p, "FlameChef") == l)
	end
	ck("spent " .. table.concat(spent, ","), table.concat(spent, ",") == "2,2,4,4,6,6" and before == 0)
	ck("six awakenings, not a coin", D.GetProfile(p).Coins == coins)
	for rarity, w in { Common = 24, Rare = 20, Epic = 9, Legendary = 8, Mythic = 7, Prism = 6 } do ck(rarity .. " to A6: " .. A.CostToTop(rarity, 0), A.CostToTop(rarity, 0) == w and #A.Costs[rarity] == 6) end
	ck("no coin price anywhere", (A :: any).PREMIUM_ITEM_COST == nil and D.BuyPremiumAwakenItem == nil and not RS.Remotes:FindFirstChild("BuyPremiumAwakenItem"))
	local q = call(D.AwakenHero, p, "FlameChef")
	ck("A6 is the end: " .. tostring(q.Message), not q.Success)
	r = D.RollHero(p, "Standard", 1)
	ck("A6 copy: 1 shard and 10 coins, nobody left", r.ShardsAdded == 1 and r.CoinRefund == 10 and r.Refund == 10 and r.DupeAdded == 0 and r.Profile.Shards == 1 and r.Profile.ShardTier == 1)
	local c0 = r.Coins
	r = D.RollHero(p, "Standard", 10)
	ck("x10 A6: 10 shards, 100 coins", r.ShardsAdded == 10 and r.CoinRefund == 100 and r.Coins == c0 - 1500 + 100)
	only("PinkBrawler") D.RollHero(p, "Standard", 1) only("FlameChef")
	r = D.RollHero(p, "Standard", 1)
	ck("somebody of that rarity left: shards only", r.ShardsAdded == 1 and r.CoinRefund == 0)
	for rarity, v in { Common = 1, Rare = 2, Epic = 3, Legendary = 5, Mythic = 8, Prism = 12 } do ck("shard value " .. rarity, A.ShardValue[rarity] == v) end

	-- every rarity's price
	for _, id in { "FlameChef", "PinkBrawler", "BlazingBrother", "GreenHeir", "MaskedNinja", "HauntedSwordsman", "RubberCaptain", "TriplePirate", "SpottedSurgeon", "CrimsonCaptain", "CrimsonAvenger", "FoxRascal", "CrimsonMoon", "BlindfoldMage", "ShadowSummoner", "CurseTyrant", "PolearmFighter", "BlastHothead", "FrostfireProdigy", "GoldenChampion", "CheckeredBlade", "SleepyThunder", "OrangeFighter", "RoyalPrince", "AntiMagicBoy", "WindProdigy", "StarDelinquent", "GoldenNightLord", "OrangeReaper", "SnowMaiden", "SpinningCaptain", "WallBreaker", "SpikyAngler", "SilverAssassin", "ShadowSovereign", "GoldenDancer" } do
		local cost = A.Costs[G.HeroById[id].Rarity]
		local all = 0 for _, x in cost do all += x end
		local z = fake({ UnlockedHeroes = { id }, Dupes = { [id] = all } })
		local good, left = true, all
		for l = 1, 6 do local t = call(D.AwakenHero, z, id) left -= cost[l] good = good and t.Success and (t.Profile.Dupes[id] or 0) == left end
		ck(id .. " (" .. G.HeroById[id].Rarity .. ") " .. all .. " copies to A6", good and left == 0)
	end

	-- shards: only from copies of a hero who stands at A6
	G.TEST_MODE = false -- the real rules on who owns what
	local s = fake({ UnlockedHeroes = { "FlameChef", "PinkBrawler", "BlazingBrother", "MaskedNinja", "HauntedSwordsman", "OrangeReaper" }, Awaken = { FlameChef = 6 }, Dupes = { FlameChef = 5, BlazingBrother = 20, MaskedNinja = 9, OrangeReaper = 2 }, Coins = 1000 })
	q = call(D.ConvertDupeToShards, s, "BlazingBrother", 1) ck("A0 copies stay copies: " .. tostring(q.Message), not q.Success and q.Profile.Dupes.BlazingBrother == 20 and q.Profile.Shards == 0)
	A.WAVE = 4 q = call(D.ConvertDupeToShards, s, "OrangeReaper", 1) A.WAVE = 5 ck("later wave neither", not q.Success and q.Profile.Dupes.OrangeReaper == 2)
	q = call(D.ConvertDupeToShards, s, "FlameChef", 3) ck("A6 copies: 3 shards of tier 1", q.Success and q.Profile.Shards == 3 and q.Profile.ShardTier == 1 and q.Profile.Dupes.FlameChef == 2)
	for _, bad in { 5, 0, -1, 0.5, 0 / 0, math.huge, "2", false } do local t = call(D.ConvertDupeToShards, s, "FlameChef", bad) ck("convert " .. tostring(bad) .. " refused", not t.Success and t.Profile.Shards == 3 and t.Profile.Dupes.FlameChef == 2) end
	q = call(D.AwakenHero, s, "HauntedSwordsman") ck("common shards do not reach Prism: " .. tostring(q.Message), not q.Success and q.Message == "ขาดอีก 1 ชิ้น" and q.Profile.Shards == 3)
	q = call(D.AwakenHero, s, "PinkBrawler") ck("A1 of a Common by 2 shards", q.Success and q.UsedShards == 2 and q.Profile.Shards == 1)
	q = call(D.AwakenHero, s, "PinkBrawler") ck("A2 needs 2, has 1: " .. tostring(q.Message), not q.Success and q.Message == "ขาดอีก 1 ชิ้น" and q.Profile.Shards == 1)
	for _ = 1, 6 do q = call(D.AwakenHero, s, "MaskedNinja") end ck("Epic to A6 on 9", q.Success and q.Level == 6)
	ck("coins never moved", q.Profile.Coins == 1000)

	-- a purchase. The product id is only set for this test
	local real = game.Players:GetPlayers()[1]
	local MP, OK, WAIT = game:GetService("MarketplaceService"), Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	local function pay(id, product, who) return D.ProcessReceipt({ PlayerId = who or real.UserId, ProductId = product or 777, PurchaseId = id, CurrencySpent = 10 }) end
	local function has() return D.GetProfile(real).Dupes.HauntedSwordsman or 0 end
	if A.HAUNTED_COPY_PRODUCT_ID then -- not in the shop at the moment; purchases in general: sec2_data.luau
	ck("the shipped id is the placeholder 0", A.HAUNTED_COPY_PRODUCT_ID == 0)
	ck("id 0: nothing is ever granted", pay("a", 0) == WAIT and pay("a", 777) == WAIT)
	A.HAUNTED_COPY_PRODUCT_ID = 777
	disk["Player_" .. real.UserId] = { UnlockedHeroes = { "HauntedSwordsman" }, Coins = 5, PremiumAwakenItems = 3 }
	ck("no profile yet: later", pay("p1") == WAIT)
	D.GetProfile(real)
	ck("profile there: granted, one copy", pay("p1") == OK and has() == 1)
	local kept = disk["Player_" .. real.UserId]
	ck("already in the save when it was confirmed", kept.Dupes.HauntedSwordsman == 1 and table.find(kept.Receipts, "p1") ~= nil)
	ck("same purchase again: confirmed, no second copy", pay("p1") == OK and pay("p1") == OK and has() == 1)
	ck("new purchase: another copy", pay("p2") == OK and has() == 2)
	ck("other product / other player: later", pay("p3", 778) == WAIT and pay("p3", 777, 12345) == WAIT and has() == 2)
	local good = _G.AwStore.UpdateAsync
	_G.AwStore.UpdateAsync = function() error("store down") end
	ck("store down: not confirmed", pay("p4") == WAIT)
	_G.AwStore.UpdateAsync = good
	ck("asked again: confirmed, still one copy for it", pay("p4") == OK and has() == 3)
	-- two at the same moment, with a store that takes its time
	_G.AwStore.UpdateAsync = function(...) task.wait(0.15) return good(...) end
	local got = {} for i = 1, 2 do task.spawn(function() got[i] = pay("p5") end) end task.wait(0.5)
	_G.AwStore.UpdateAsync = good
	ck("the same one twice at once: one copy", got[1] == OK and got[2] == OK and has() == 4)
	for i = 1, 120 do pay("m" .. i) end
	ck("the last 100 receipts are kept", #disk["Player_" .. real.UserId].Receipts == 100 and has() == 124 and pay("m120") == OK and has() == 124)
	c0 = D._SanitizeProfile(disk["Player_" .. real.UserId])
	ck("read back: receipts and copies, legacy items ignored", #c0.Receipts == 100 and c0.Dupes.HauntedSwordsman == 124 and c0.PremiumAwakenItems == nil)
	ck("the screen is not told the receipts", D.GetProfile(real).Receipts == nil)
	q = call(D.AwakenHero, real, "HauntedSwordsman") ck("a bought copy awakens like any other", q.Success and q.UsedDupes == 1 and q.Profile.Coins == 5)
	ck("test helper: +1", D._TestGrantCopy(real) and has() == 124)
	ck("handler set by the real module", pcall(function() MP.ProcessReceipt = V.PlayerDataManager and require(V.PlayerDataManager).ProcessReceipt end))
	A.HAUNTED_COPY_PRODUCT_ID = 0
	end

	-- refusals
	local later = fake({ UnlockedHeroes = { "OrangeReaper" }, Dupes = { OrangeReaper = 9 } })
	A.WAVE = 4 q = call(D.AwakenHero, later, "OrangeReaper") A.WAVE = 5 ck("later wave: " .. tostring(q.Message), not q.Success and q.Profile.Dupes.OrangeReaper == 9)
	q = call(D.AwakenHero, later, "FlameChef") ck("not owned: " .. tostring(q.Message), not q.Success)
	for _, bad in { "Nobody", 5, {}, false } do ck("bad id " .. tostring(bad), not call(D.AwakenHero, later, bad).Success) end
	q = call(D.AwakenHero, later, nil) ck("nil id", not q.Success)
	local d = fake({ UnlockedHeroes = { "FlameChef" }, Dupes = { FlameChef = 12 } })
	task.wait(0.42)
	local wins = 0 for _ = 1, 20 do if D.AwakenHero(d, "FlameChef").Success then wins += 1 end end
	ck("20 at once: " .. wins, wins == 1 and D.GetProfile(d).Dupes.FlameChef == 10)
	G.TEST_MODE = test

	-- saves
	local old = { Coins = 77, UnlockedHeroes = { "FlameChef" }, EquippedHero = "FlameChef", Cleared = 2 }
	local c = D._SanitizeProfile(old)
	ck("old save: fields appear, rest stays", c.Coins == 77 and c.Cleared == 2 and c.UnlockedHeroes[1] == "FlameChef" and next(c.Awaken) == nil and next(c.Dupes) == nil and c.Shards == 0 and c.ShardTier == 0 and #c.Receipts == 0 and c.AwakenVersion == 1)
	c = D._SanitizeProfile({ Awaken = { FlameChef = 9, PinkBrawler = -1, GreenHeir = 2.7, Nobody = 3, MaskedNinja = "4", [5] = 5 }, Dupes = { FlameChef = -4, GreenHeir = 3.9, PinkBrawler = 0 / 0 }, Shards = -3, ShardTier = 99, PremiumAwakenItems = math.huge, Receipts = { 5, "x", false } })
	ck("bad values cleaned", c.Awaken.FlameChef == 6 and c.Awaken.PinkBrawler == nil and c.Awaken.GreenHeir == 2 and c.Awaken.Nobody == nil and c.Awaken.MaskedNinja == nil and c.Dupes.FlameChef == nil and c.Dupes.GreenHeir == 3 and c.Dupes.PinkBrawler == nil and c.Shards == 0 and c.ShardTier == 6 and #c.Receipts == 1 and c.Receipts[1] == "x")
	-- retired names: find one by its hash is not possible, so teach a copy of the table through a known pair
	local rt = fake({ UnlockedHeroes = { "FlameChef" }, Awaken = { FlameChef = 3 }, Dupes = { FlameChef = 4 }, Shards = 7, ShardTier = 2, PremiumAwakenItems = 1, Coins = 500 })
	q = call(D.AwakenHero, rt, "FlameChef") task.wait(0.1)
	local saved = disk["Player_" .. rt.UserId]
	c = D._SanitizeProfile(saved)
	ck("saved and read again", saved.Awaken.FlameChef == 4 and c.Awaken.FlameChef == 4 and (c.Dupes.FlameChef or 0) == 0 and c.Shards == 7 and c.ShardTier == 2 and saved.PremiumAwakenItems == nil and saved.AwakenVersion == 1)

	-- orb styles keep their 15
	local pool = G.GachaPool.BallStyles
	local w = {} for i2, x in pool do w[i2] = x.Weight x.Weight = i2 == 1 and 1 or 0 end
	local o = fake({ Coins = 1000, UnlockedStyles = { pool[1].Id } })
	r = D.RollGacha(o, 1)
	ck("orb copy still 15 coins", r.IsDuplicate and r.Refund == 15 and r.Coins == 1000 - G.GachaPool.ROLL_COST + 15 and G.GachaPool.DUPLICATE_REFUND == 15)
	for i2, x in pool do x.Weight = w[i2] end
	banner.Odds, banner.PityRank = odds, rank
	mod:Destroy()
end

local function match(part)
	local e = engine
	if not e then ck("engine", false) return end
	local p = game.Players:GetPlayers()[1]
	local st = e.playerStates[p]
	if e.bossAI then e.bossAI.nextAttackTimer = 1e9 end
	local log, bossLog = {}, {}
	local hurt = e.callbacks.onBossDamaged
	e.callbacks.onBossDamaged = function(a) table.insert(bossLog, a) end
	local spawns = e.SpawnRow
	e.DamageBlock = function(_, bk, d, o, chain) if not bk.destroyed then table.insert(log, { b = bk, d = d }) end end
	local vfx, fm = {}, e.FireMatch
	e.FireMatch = function(s, remote, kind, d, ...) if kind == "Power" then table.insert(vfx, d) end return fm(s, remote, kind, d, ...) end
	local function ballIn() e.hearts = e.maxHearts or e.hearts for _ = 1, 200 do local x = e:GetPrimaryBall(p) if x and not e:IsFrozen() then return x end task.wait(0.05) end end
	local function clear() for _, x in e.blocks do if not x.destroyed then x.destroyed = true x.part:Destroy() end end table.clear(e.blocks) end
	local function now() return e.clock:Now() end
	local function be(id, level) st.heroId, st.hero, st.awakenLevel = id, G.HeroById[id], level end
	local function sum(l) local t = 0 for _, x in l do t += type(x) == "table" and x.d or x end return t end
	local function kinds(k) local t = {} for _, d in vfx do if d.Kind == k then table.insert(t, d) end end return t end
	local ball
	local extra -- runs once, after the test street is laid
	-- parks the ball and runs only the skill's landing; blocks cannot be hurt, so everything can be counted
	local function cast(key, secs, strike)
		ball = ballIn()
		e:ClearBallTransform(ball) HP.EndStrike(ball)
		table.clear(e.powers) table.clear(e.singularities)
		clear()
		for z = -20, 0, 5 do for x = -24, 24, 8 do e:CreateBlock("Stall", x, z) end end
		if extra then extra() end
		table.clear(log) table.clear(bossLog) table.clear(vfx)
		ball.x, ball.z, ball.vx, ball.vz = 0, 24, 0, -0.1
		local sk = st.hero.Skills[key]
		local ax, az = HP.Aim(e)
		local id = e.clock:Freeze(0.1)
		e.clock:After(0.05, function()
			HP.Land(e, p, sk, sk.Color, ax, az, ball, id)
			if strike then HP.BeginStrike(e, ball, p, sk, sk.Color) end
		end, id)
		local t = os.clock()
		while os.clock() - t < secs do if not strike and ball.part.Parent then ball.x, ball.z, ball.vx, ball.vz = ball.transformBehavior == "StretchPunchChain" and 18 or 28, 28, 0, -0.1 end e.hearts = e.maxHearts or e.hearts task.wait() end
		return sk
	end
	local function m(id, l) return A.GetMods(id, l).SkillDmgMult end
	local function purge() for i = #e.balls, 1, -1 do if e.balls[i].isClone then e.balls[i].part:Destroy() table.remove(e.balls, i) end end end
	local function clones() local n, till = 0, 0 for _, x in e.balls do if x.isClone then n += 1 till = x.expiresAt - now() end end return n, till end
	local function idle(secs) local t = os.clock() while os.clock() - t < secs do if ball.part.Parent and not ball.strike then ball.x, ball.z, ball.vx, ball.vz = 28, 28, 0, -0.1 end e.hearts = e.maxHearts or e.hearts task.wait() end end
	local sm = st.style.SkillDmgMult or 1
	local function dmgs() local t = {} for _, x in log do t[tostring(x.d)] = (t[tostring(x.d)] or 0) + 1 end return game.HttpService:JSONEncode(t) end

	if part == "mods" then
		A.WAVE = 4 ck("later wave: neutral, no nerf", A.GetMods("OrangeReaper", 6).SkillDmgMult == 1 and not A.IsReleased("OrangeReaper") and next(A.GetMods("OrangeReaper", 0), "SkillDmgMult") == nil) A.WAVE = 5
		local n = 0 for id in G.HeroById do if A.IsReleased(id) then n += 1 end end ck("thirty-six are out: " .. n, n == 36)
		local roster, order = 0, { "Stat", "Ability", "Stat", "Ability", "Stat", "Awakened" }
		for id, h in G.HeroById do -- the audit: every hero of the roster, every level
			roster += 1
			local spec, bad, last, seen = A.Heroes[id], {}, 0, {}
			if not A.IsReleased(id) or not spec or #spec.Levels ~= 6 then table.insert(bad, "not out") else
				for l, v in spec.Levels do
					if v.Kind ~= order[l] or #v.Title == 0 or #v.Desc == 0 then table.insert(bad, "A" .. l .. " " .. v.Kind) end
					if l % 2 == 1 then if (v.Dmg or 0) <= last then table.insert(bad, "A" .. l .. " dmg") end last = v.Dmg or 0 elseif next(v.Mods or {}) == nil then table.insert(bad, "A" .. l .. " empty") end
					local a, b2 = A.GetMods(id, l - 1), A.GetMods(id, l) local new = false for k, x in b2 do if k ~= "Level" and k ~= "Awake" and a[k] ~= x then new = true end end if not new then table.insert(bad, "A" .. l .. " changes nothing") end
				end
				if A.CostToTop(h.Rarity, 0) ~= ({ Common = 24, Rare = 20, Epic = 9, Legendary = 8, Mythic = 7, Prism = 6 })[h.Rarity] then table.insert(bad, "cost") end
			end
			ck("audit " .. id .. " " .. h.Rarity .. " wave " .. (spec and spec.Wave or "-") .. " " .. table.concat(bad, ", "), #bad == 0)
		end
		ck("roster of " .. roster .. ", all audited", roster == 36)
		for id, w in { FlameChef = { 0.95, 1.10 }, PinkBrawler = { 0.95, 1.10 }, GreenHeir = { 0.95, 1.10 }, BlazingBrother = { 0.94, 1.09 }, MaskedNinja = { 0.93, 1.09 }, HauntedSwordsman = { 0.92, 1.08 }, RubberCaptain = { 0.92, 1.08 }, TriplePirate = { 0.92, 1.08 }, SpottedSurgeon = { 0.90, 1.08 }, CrimsonCaptain = { 0.92, 1.08 }, CrimsonAvenger = { 0.93, 1.09 }, FoxRascal = { 0.92, 1.08 }, CrimsonMoon = { 0.92, 1.08 }, BlindfoldMage = { 0.92, 1.08 }, ShadowSummoner = { 0.95, 1.10 }, CurseTyrant = { 0.92, 1.08 }, PolearmFighter = { 0.95, 1.10 }, BlastHothead = { 0.95, 1.10 }, FrostfireProdigy = { 0.94, 1.09 }, GoldenChampion = { 0.93, 1.09 }, CheckeredBlade = { 0.93, 1.09 }, SleepyThunder = { 0.94, 1.09 }, OrangeFighter = { 0.92, 1.08 }, RoyalPrince = { 0.94, 1.09 }, AntiMagicBoy = { 0.94, 1.09 }, WindProdigy = { 0.95, 1.10 }, StarDelinquent = { 0.93, 1.09 }, GoldenNightLord = { 0.94, 1.09 }, OrangeReaper = { 0.92, 1.08 }, SnowMaiden = { 0.95, 1.10 }, SpinningCaptain = { 0.93, 1.09 }, WallBreaker = { 0.93, 1.09 }, SpikyAngler = { 0.94, 1.09 }, SilverAssassin = { 0.94, 1.09 }, ShadowSovereign = { 0.92, 1.08 }, GoldenDancer = { 0.95, 1.10 } } do
			ck(string.format("%s A0 x%.2f A6 x%.2f", id, m(id, 0), m(id, 6)), near(m(id, 0), w[1]) and near(m(id, 6), w[2]))
		end
		local t = 0 for _ = 1, 40000 do t += HP.Share(1, 0.95) end ck("1 x 0.95 on average " .. t / 40000, near(t / 40000, 0.95, 0.01))
		ck("99 stays 99", HP.Share(99, 0.92) == 99)
		ck("fusion bonus", near(A.FusionBonus(0, 0), 1) and near(A.FusionBonus(6, 6), 1.09) and near(A.FusionBonus(6, 0), 1.045))
		-- a later wave in the match: exactly its own numbers
		A.WAVE = 4 be("OrangeReaper", 0) local sk = cast("R", 3) A.WAVE = 5 ck("later wave R boss " .. sum(bossLog) .. " of " .. (sk.BossDamage or 0), near(sum(bossLog), sk.BossDamage * (st.style.SkillDmgMult or 1), 4))
	elseif part == "FlameChef" then
		for _, l in { 0, 6 } do
			be(part, l)
			cast("Q", 1) local q = sum(log) ck("A" .. l .. " Q hits " .. #log .. " dmg " .. q, #log > 0)
			cast("E", 1.5) local pts = {} for _, d in vfx do pts[d.Kind] = (pts[d.Kind] or 0) + 1 end ck("A" .. l .. " E bursts " .. game.HttpService:JSONEncode(pts), true)
			local sk = cast("R", 4) ck("A" .. l .. " R pillars " .. #kinds("pillar") .. " boss " .. sum(bossLog) .. " want " .. sk.BossDamage * m(part, l), #kinds("pillar") == (l == 6 and 6 or 5) and near(sum(bossLog), sk.BossDamage * m(part, l) * (st.style.SkillDmgMult or 1), 6))
			if l == 6 then local burn = kinds("awburn") ck("A6 blocks burn, " .. #burn .. " messages", #burn > 0) end
		end
		be(part, 6) cast("Q", 3) local seen = {} for _, h in log do seen[h.b] = (seen[h.b] or 0) + 1 end local three = true for _, k in seen do three = three and k == 3 end ck("A6 Q: the hit, then exactly 2 burns each", three and next(seen) ~= nil)
		-- the ball's own bounce knows nothing of it
		be(part, 0) ball = ballIn() clear() e:ClearBallTransform(ball) HP.EndStrike(ball) table.clear(log) local bl = e:CreateBlock("Stall", 0, 0) ball.x, ball.z, ball.vx, ball.vz = 0, 9, 0, -30
		for _ = 1, 60 do task.wait() if #log > 0 then break end end ck("bounce " .. tostring(log[1] and log[1].d), log[1] and log[1].d >= 1 and log[1].d % 1 == 0)
	elseif part == "PinkBrawler" then
		for _, l in { 0, 6 } do
			be(part, l) cast("Q", 0.4) ck("A" .. l .. " Q left " .. ball.transformUntil - now() .. " x" .. ball.transformDamageMult, near(ball.transformDamageMult, (l == 6 and 1.5 or 1.4) * (st.hero.Skills.Q.Power or 1)))
			local r = {} for i = 1, 8 do r[i] = HP.BallHitMult(e, ball) end ck("A" .. l .. " hits " .. table.concat(r, " "), table.concat(r, " ") == (l == 6 and "1 1 1 2.5 1 1 1 2.5" or "1 1 1 1 1 1 1 1") and #kinds("awflash") == (l == 6 and 2 or 0))
			cast("E", 1.5) ck("A" .. l .. " E punches " .. #kinds("darkspark"), #kinds("darkspark") == (l == 6 and 5 or 4))
			local sk = cast("R", 3) ck("A" .. l .. " R boss " .. sum(bossLog) .. " blocks " .. #log, near(sum(bossLog), sk.BossDamage * m(part, l) * (st.style.SkillDmgMult or 1), 6))
		end
	elseif part == "BlazingBrother" then
		for _, l in { 0, 6 } do
			be(part, l) cast("Q", 1) ck("A" .. l .. " Q blocks " .. #log .. " boss " .. sum(bossLog), #log > 0)
			cast("E", l == 6 and 7 or 6) ck("A" .. l .. " E boss+blocks " .. sum(bossLog) .. " / " .. sum(log), true)
			local sk = cast("R", 7) local sun = kinds("awsun") ck("A" .. l .. " R boss " .. sum(bossLog) .. " want " .. sk.BossDamage * m(part, l) .. ", second sun " .. #sun, near(sum(bossLog), sk.BossDamage * m(part, l) * (st.style.SkillDmgMult or 1), 6) and #sun == (l == 6 and 1 or 0))
		end
	elseif part == "GreenHeir" then
		for _, l in { 0, 6 } do
			be(part, l) cast("Q", 1.5) ck("A" .. l .. " Q blocks " .. #log, #log > 0)
			cast("E", 1.5) ck("A" .. l .. " E blocks " .. #log, #log > 0)
			local sk = cast("R", 2.2, true) ck("A" .. l .. " R boss " .. sum(bossLog) .. ", then form " .. tostring(ball.transformBehavior) .. " x" .. ball.transformDamageMult .. " left " .. math.floor((ball.transformUntil - now()) * 10) / 10, l == 6 and ball.transformBehavior ~= nil and near(ball.transformDamageMult, 1.5) and #kinds("awfist") == 1 or l == 0 and ball.transformBehavior == nil)
			local t = os.clock() while os.clock() - t < 3.5 do ball.x, ball.z, ball.vx, ball.vz = 28, 28, 0, -0.1 task.wait() end ck("A" .. l .. " form over", ball.transformBehavior == nil)
		end
	elseif part == "MaskedNinja" then
		for _, l in { 0, 6 } do
			be(part, l) cast("Q", 0.4) ck("A" .. l .. " Q hits left " .. ball.transformHitsLeft .. ", s " .. ball.transformUntil - now(), ball.transformHitsLeft == (l == 6 and 8 or 6))
			table.clear(bossLog) table.clear(vfx) ball.transformUntil = now() + 0.05 local t = os.clock() while os.clock() - t < 1.5 do if not ball.strike then ball.x = math.clamp(ball.x, -28, 28) ball.vx, ball.vz = 0, 0 if ball.z > 20 then ball.z = 28 end end task.wait() end
			ck("A" .. l .. " after Q: warps " .. #kinds("awwarp") .. ", boss " .. table.concat(bossLog, ","), #kinds("awwarp") == (l == 6 and 1 or 0) and (l == 0 and #bossLog == 0 or l == 6 and #bossLog >= 1))
			cast("E", 1) ck("A" .. l .. " E blocks " .. #log, true)
			local sk = cast("R", 4) ck("A" .. l .. " R rings " .. #kinds("ring") .. " boss " .. sum(bossLog), #kinds("ring") == (l == 6 and 10 or 8) and near(sum(bossLog), sk.BossDamage * m(part, l) * (st.style.SkillDmgMult or 1), 10))
		end
		be(part, 6) cast("Q", 0.3) local warp = ball.awWarp e:ClearBallTransform(ball) ck("a new skill: no warp", warp ~= nil and ball.awWarp == nil)
	elseif part == "HauntedSwordsman" then
		for l, w in { [0] = { 4, 6, 10, 20, 0.6, 3 }, [1] = { 4, 6, 10, 22, 0.6, 3 }, [2] = { 6, 6, 10, 22, 0.6, 3 }, [3] = { 6, 6, 10, 22, 0.5, 3 }, [4] = { 6, 8, 12, 22, 0.5, 4 }, [5] = { 6, 8, 12, 25, 0.5, 4 }, [6] = { 8, 10, 14, 25, 0.5, 4 } } do
			be(part, l) cast("E", 0.3) local d = e.powers.swordDomain local first, left = #d.swords, d.untilT - now()
			local sk = st.hero.Skills.E local ax, az = HP.Aim(e) HP.Land(e, p, sk, sk.Color, ax, az, ball, 0) local cap = #d.swords
			local g = A.GetMods(part, l)
			ck(string.format("A%d swords %d, again %d, %.1f s, gap %.1f queue %d max %d", l, first, cap, left, g.SwordGap, g.SwordQueue, g.DomainMax), first == w[1] and cap == w[2] and near(left, w[4], 0.6) and g.SwordGap == w[5] and g.SwordQueue == w[6] and g.DomainMax == w[3])
		end
		e.powers.swordDomain = nil
		for _, l in { 5, 6 } do
			be(part, l) local casts = {} local pc = e.PlayCopied e.PlayCopied = function(_, _, sk) table.insert(casts, sk) return false end
			cast("Q", 5, true) e.PlayCopied = nil
			ck("A" .. l .. " Q copies " .. #casts .. " powers " .. (casts[1] and casts[1].Power or "-") .. " " .. (casts[2] and casts[2].Power or "-"), #casts == (l == 6 and 2 or 1) and (l == 5 or near(casts[2].Power, casts[1].Power * 0.6)))
		end
		be(part, 0) local sk = cast("R", 7) ck("A0 R boss " .. sum(bossLog) .. " (" .. sk.BossDamage .. " + slaps)", bossLog[1] ~= nil)
	elseif part == "RubberCaptain" then
		for l, w in { [0] = { 9, 4, 2.4, 11, 5, 20 }, [2] = { 11, 4.5, 2.4, 11, 5.5, 20 }, [4] = { 11, 4.5, 2.55, 14.3, 5.5, 20 }, [6] = { 11, 4.5, 2.55, 14.3, 5.5, 23 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q hits %d, %.1f s", l, ball.transformHitsLeft, ball.transformUntil - now()), ball.transformHitsLeft == w[1] and near(ball.transformUntil - now(), w[2] - 0.3, 0.25))
			cast("E", 0.4) ck(string.format("A%d E size x%.2f, wave %.1f, %.1f s", l, ball.radius / ball.baseRadius, ball.transformRadius, ball.transformUntil - now()), near(ball.radius / ball.baseRadius, w[3], 0.01) and near(ball.transformRadius, w[4], 0.01) and near(ball.transformUntil - now(), w[5] - 0.3, 0.25))
			ball.x, ball.z = 0, 9 e:TriggerBalloonShockwave(ball) local pushed = 0 for _, bk in e.blocks do if bk.shovedAt then pushed += 1 end end ck("A" .. l .. " E pushed " .. pushed, (pushed > 0) == (l >= 4))
			local sk = cast("R", 1.2) local far, ax, az = 0, HP.Aim(e) for _, h in log do far = math.max(far, math.sqrt((h.b.x - ax) ^ 2 + (h.b.z - az) ^ 2)) end
			ck(string.format("A%d R boss %d, %d blocks, furthest %.1f", l, sum(bossLog), #log, far), near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 2) and far <= w[6] and #log > 0)
		end
		for _, l in { 5, 6 } do
			be(part, l) cast("R", 1.6, true) ck(string.format("A%d after R: %s, wave %.0f, %.1f s, x%.2f", l, tostring(ball.transformBehavior), ball.transformRadius, ball.transformUntil - now(), ball.radius / ball.baseRadius), l == 5 and ball.transformBehavior == nil or l == 6 and ball.transformBehavior == "InflatedGiantForm" and ball.transformRadius == 6 and ball.awLaugh and ball.transformUntil - now() <= 3 and #kinds("awlaugh") == 1)
		end
		table.clear(log) local waves = 0 local tb = e.TriggerBalloonShockwave e.TriggerBalloonShockwave = function(...) waves += 1 return tb(...) end
		ball.x, ball.z, ball.vx, ball.vz = 0, 9, 0, -30 local t = os.clock() while os.clock() - t < 0.8 and waves == 0 do task.wait() end e.TriggerBalloonShockwave = nil
		ck("A6 giant hits a block: waves " .. waves .. ", " .. #log .. " hits", waves >= 1 and #log > 1) idle(3.2) ck("A6 giant over", ball.transformBehavior == nil and near(ball.radius, ball.baseRadius))
	elseif part == "TriplePirate" then
		for l, w in { [0] = { 9, 5, 6, 6, 4.5 }, [2] = { 12, 5.5, 6, 6, 4.5 }, [4] = { 12, 5.5, 7, 8, 4.5 }, [6] = { 12, 5.5, 7, 8, 5 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q hits %d, %.1f s", l, ball.transformHitsLeft, ball.transformUntil - now()), ball.transformHitsLeft == w[1] and near(ball.transformUntil - now(), w[2] - 0.3, 0.25))
			cast("E", 0.4) ck("A" .. l .. " E radius " .. ball.transformRadius, ball.transformRadius == w[3])
			local sk = cast("R", 0.4) local n, till = clones() ck(string.format("A%d R clones %d for %.1f s, boss %s", l, n, till, tostring(bossLog[1])), n == w[4] and near(till, w[5] - 0.3, 0.25) and near(bossLog[1], sk.BossDamage * m(part, l) * sm, 1))
			purge() table.clear(log) idle(w[5] + 1) ck("A" .. l .. " shadow blades " .. #kinds("awblade") .. ", hits " .. dmgs(), #kinds("awblade") == (l == 6 and 3 or 0) and (#log > 0) == (l == 6))
			for _, h in log do if h.d ~= 3 then ck("blade hit of " .. h.d, false) end end
		end
	elseif part == "SpottedSurgeon" then
		for l, w in { [0] = { 2, 1.25, 10, 8.5, 4, 1, 35, 0 }, [2] = { 2.5, 1.35, 14, 8.5, 4, 1, 35, 0 }, [4] = { 2.5, 1.35, 14, 9.5, 5, 1.15, 35, 0 }, [6] = { 2.5, 1.35, 14, 9.5, 5, 1.15, 28, 20 } } do
			be(part, l) st.cleanseImmuneUntil = 0 st.energy = 0 cast("Q", 0.25)
			ck(string.format("A%d Q immune %.1f s, speed x%.2f, energy %.0f", l, st.cleanseImmuneUntil - now(), ball.swapBoost or 0, st.energy), near(st.cleanseImmuneUntil - now(), w[1] - 0.15, 0.2) and ball.swapBoost == w[2] and near(st.energy, w[3] * (st.style.EnergyGainMult or 1), 0.01))
			cast("E", 0.25) local dome, heal = e.powers["piercezone" .. p.UserId], e.powers._surgeonHeal
			ck(string.format("A%d E %.1f s, bounces %s, gauge %.1f x%.2f, rest %d", l, dome.untilT - now(), tostring(dome.bounces or 4), heal.charge, heal.gain, heal.cooldown), near(dome.untilT - now(), w[4] - 0.15, 0.2) and (dome.bounces or 4) == w[5] and near(heal.charge, 12 * w[6], 0.01) and heal.cooldown == w[7])
			st.energy, st.cleanseImmuneUntil, e.hearts = 30, 0, e.maxHearts - 1 heal.charge = 0 HP.AddHealCharge(e, 1e4, false)
			ck(string.format("A%d heal: hearts %d/%d, energy %d, immune %.1f, next %.1f, lamps %d", l, e.hearts, e.maxHearts, st.energy, math.max(0, st.cleanseImmuneUntil - now()), heal.nextHealAt - now(), #kinds("awheal")), e.hearts == e.maxHearts and st.energy == 30 + w[8] and near(math.max(0, st.cleanseImmuneUntil - now()), l == 6 and 3 or 0) and near(heal.nextHealAt - now(), w[7]) and #kinds("awheal") == (l == 6 and 1 or 0))
			-- the bounces inside the dome, counted with a ball that always runs for its edge
			ball._domeBounces, ball._domeBounceAt = 0, 0 local n = 0 for _ = 1, 9 do ball.x, ball.z, ball.vx, ball.vz = 0, -13, 0, 10 local v0 = ball.vz ball._domeBounceAt = 0 HP.Step(e, now(), 0) if ball.vz < 0 then n += 1 end end ck("A" .. l .. " dome sends it back " .. n .. " times", n == w[5])
			local sk = cast("R", 1) local pow = sk.Power or 1 ck("A" .. l .. " R boss " .. sum(bossLog), near(sum(bossLog), (sk.BossDamage * (0.35 + 0.65 * 1.2) + 100 * pow * 1.2) * m(part, l) * sm, 3))
		end
	elseif part == "CrimsonCaptain" then
		for l, w in { [0] = { 5, 0, 1.2 }, [2] = { 5.5, 1, 1.2 }, [4] = { 5.5, 1, 1.35 }, [6] = { 6.5, 1, 1.35 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.1f s, boss takes x%.2f", l, e.powers._conquerorUntil - now(), HP.BossTakes(e)), near(e.powers._conquerorUntil - now(), w[1] - 0.3, 0.25) and near(HP.BossTakes(e), l == 6 and 1.1 or 1) and #kinds("awpressure") == (l == 6 and 1 or 0))
			if e.bossAI then local hp = e.bossAI.hp hurt(100, p, Vector3.zero) local lost = hp - e.bossAI.hp ck("A" .. l .. " a blow of 100 costs him " .. lost, lost == (l == 6 and 110 or 100)) ck("what a fusion may hold back: " .. e.callbacks.bossHP(), e.callbacks.bossHP() == math.floor(e.bossAI.hp / HP.BossTakes(e))) end
			if l == 6 then idle(6.6) ck("A6 pressure over x" .. HP.BossTakes(e), HP.BossTakes(e) == 1) end
			local sk = cast("E", 0.6) ck("A" .. l .. " E middle wave " .. #kinds("awcrescent") .. ", curves " .. #kinds("cut") .. ", " .. #log .. " hits " .. dmgs() .. ", boss " .. sum(bossLog), #kinds("awcrescent") == w[2] and #kinds("cut") == 8 and near(sum(bossLog), 80 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", 0.6) ck("A" .. l .. " R boss " .. sum(bossLog), near(sum(bossLog), sk.BossDamage * w[3] * m(part, l) * sm, 1))
		end
	elseif part == "CrimsonAvenger" then
		for l, w in { [0] = { 10, 6, 9, 4.4 }, [2] = { 12, 6, 9, 4.4 }, [4] = { 12, 7, 11, 4.4 }, [6] = { 12, 7, 11, 5.2 } } do
			be(part, l) cast("Q", 1) ck("A" .. l .. " Q bolts " .. #kinds("bolt") .. ", eyes " .. #kinds("aweye"), #kinds("bolt") == w[1] + 1 and (#kinds("aweye") > 0) == (l == 6))
			if l == 6 then
				local marked for _, bk in e.blocks do if bk.awEyeUntil then marked = bk end end local plain = 0 for _ = 1, 20000 do plain += HP.MarkedHit(e, marked, 1) end ck("A6 marked block takes x" .. plain / 20000 .. " for " .. marked.awEyeUntil - now(), near(plain / 20000, 1.2, 0.02) and marked.awEyeUntil - now() <= 3)
				local log2 = e.DamageBlock e.DamageBlock = nil marked.hp, marked.maxHP = 1e5, 1e5 for _ = 1, 400 do e:DamageBlock(marked, 1, nil, true) end local lost = 1e5 - marked.hp ck("A6 400 real hits of 1: " .. lost, lost > 420 and lost < 540) e.DamageBlock = log2
				idle(3.1) ck("A6 mark over", HP.MarkedHit(e, marked, 1) == 1)
			end
			cast("E", 4.5) local pow = st.hero.Skills.E.Power or 1 ck("A" .. l .. " E flames " .. #kinds("flame") .. ", boss " .. #bossLog .. " times " .. tostring(bossLog[1]), #kinds("flame") == w[2] * w[3] and #bossLog == w[2] and near(bossLog[1], 16 * pow * m(part, l) * sm, 1))
			local sk = cast("R", 1) ck("A" .. l .. " R width " .. kinds("beam")[1].Width .. " boss " .. sum(bossLog), kinds("beam")[1].Width == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 4))
		end
	elseif part == "FoxRascal" then
		for l, w in { [0] = { 8, 7, 13, 22 }, [2] = { 10, 7.5, 13, 22 }, [4] = { 10, 7.5, 15, 25 }, [6] = { 10, 8.5, 15, 25 } } do
			be(part, l) purge() cast("Q", 0.4) local n, till = clones() ck(string.format("A%d Q clones %d for %.1f s", l, n, till), n == w[1] and near(till, w[2] - 0.3, 0.25))
			for _, x in e.balls do if x.isClone then x.x, x.z, x.vx, x.vz, x.expiresAt = 20, 12, 0, 1, now() end end table.clear(bossLog) idle(1) ck("A" .. l .. " clones over: foxes " .. #kinds("awfox") .. ", boss " .. table.concat(bossLog, ","), clones() == 0 and #kinds("awfox") == (l == 6 and 10 or 0) and sum(bossLog) == (l == 6 and 80 or 0))
			cast("E", 1.6) local rings = kinds("ring") ck("A" .. l .. " E rings " .. #rings .. " up to " .. rings[#rings].Radius, #rings == 5 and near(rings[5].Radius, w[3]) and #bossLog == 5)
			local sk = cast("R", 0.8) ck("A" .. l .. " R blast " .. kinds("nova")[1].Radius - 8 .. " boss " .. sum(bossLog), kinds("nova")[1].Radius == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
		end
		purge()
	elseif part == "CrimsonMoon" then
		for l, w in { [0] = { 8, 2, 13 }, [2] = { 10, 2, 13 }, [4] = { 10, 3, 13 }, [6] = { 10, 3, 15 } } do
			be(part, l) cast("E", 1.2) ck("A" .. l .. " E parts " .. #kinds("prop") .. ", " .. #log .. " hits, boss " .. sum(bossLog), #kinds("prop") == w[1] and #bossLog == w[1])
			local sk = cast("R", 1.05) ck("A" .. l .. " R meteors " .. #kinds("nova") .. " radius " .. kinds("breaker")[1].Radius + 1 .. " boss " .. table.concat(bossLog, "+"), #kinds("nova") == w[2] and kinds("breaker")[1].Radius == w[3] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 2))
			table.clear(log) idle(2) local mm = kinds("awmeteor") local apart = true for i = 2, #mm do apart = apart and (mm[i].Position - mm[i - 1].Position).Magnitude > 3 end ck("A" .. l .. " small meteors " .. #mm .. ", hits " .. dmgs(), #mm == (l == 6 and 3 or 0) and apart and (#log > 0) == (l == 6))
		end
		-- nothing left standing: they stay away
		be(part, 6) cast("R", 0.3) clear() table.clear(vfx) idle(2.5) ck("A6 clean street, meteors " .. #kinds("awmeteor"), #kinds("awmeteor") == 0)
	elseif part == "BlindfoldMage" then
		for l, w in { [0] = { 3.4, 5, 16, 18, 10 }, [2] = { 3.9, 6, 16, 18, 10 }, [4] = { 3.9, 6, 16, 20, 12 }, [6] = { 3.9, 6, 18, 20, 12 } } do
			be(part, l) local sk = cast("Q", 0.3) local s = e.singularities[1] ck(string.format("A%d Q hole r %d for %.1f s", l, s.radius, s.untilT - now()), s.radius == w[3] and near(s.untilT - now(), w[1] - 0.3, 0.2))
			idle(2.6) ck("A" .. l .. " Q crushes " .. #bossLog .. " x " .. bossLog[1], #bossLog == w[2] and near(bossLog[1], 14 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("E", 0.8) local ax, az = HP.Aim(e) local far = 0 for _, h in log do far = math.max(far, math.sqrt((h.b.homeX or h.b.x) ^ 2 * 0 + ((h.b.homeX or h.b.x) - ax) ^ 2 + ((h.b.homeZ or h.b.z) - az) ^ 2)) end ck(string.format("A%d E pushed %d, furthest %.1f", l, #log, far), #log > 0 and far <= w[4] and #kinds("awlimit") == 0)
			cast("R", 0.4) far = 0 for _, h in log do local bx, bz = 0, G.BOSS_Z local dx, dz = bx - 28, bz - 28 far = math.max(far, math.abs((h.b.x - 28) * dz - (h.b.z - 28) * dx) / math.sqrt(dx * dx + dz * dz)) end ck("A" .. l .. " R erased " .. #log .. ", side " .. far, far <= w[5] and far > w[5] - 3 and #log > 0 and near(sum(bossLog), st.hero.Skills.R.BossDamage * m(part, l) * sm, 1))
		end
		for _, x in { { 5, 0, 0 }, { 6, 0, 1 }, { 6, 7, 0 } } do -- level, seconds since Q, blasts
			be(part, x[1]) task.defer(function() if A.GetMods(part, x[1]).Limitless then local ax, az = HP.Aim(e) e.powers["awlimit" .. p.UserId] = { x = ax, z = az, at = now() - x[2] } end end)
			cast("E", 1) local n = 0 for _, h in log do n += h.d == 4 and 1 or 0 end ck(string.format("A%d Q then E after %d s: blasts %d, hit for 4: %d", x[1], x[2], #kinds("awlimit"), n), #kinds("awlimit") == x[3] and (n > 0) == (x[3] == 1))
		end
		be(part, 6) cast("Q", 0.3) ck("A6 Q leaves its mark", e.powers["awlimit" .. p.UserId] ~= nil) idle(2.5) -- its last crushes
	elseif part == "ShadowSummoner" then
		for l, w in { [0] = { 5, 8, 5, 11 }, [2] = { 6, 8, 5, 11 }, [4] = { 6, 10, 5.8, 11 }, [6] = { 6, 10, 5.8, 13 } } do
			be(part, l) cast("Q", 1.6) ck("A" .. l .. " Q steps " .. #kinds("prop") .. ", beasts " .. #kinds("awwolf") .. ", hits " .. #log, #kinds("prop") == 2 * w[1] and #kinds("awwolf") == (l == 6 and 1 or 0) and #bossLog == 1 and #log > 0) if #bossLog ~= 1 then ck("boss log " .. table.concat(bossLog, ","), false) end
			if l == 6 then ck("third beast " .. #(kinds("awwolf")[1].Points) - 1 .. " leaps, r " .. kinds("awwolf")[1].Radius, #(kinds("awwolf")[1].Points) == 7 and kinds("awwolf")[1].Radius == 4.2) end
			cast("E", 1.2) ck("A" .. l .. " E r " .. kinds("sky")[1].Radius .. " x" .. #kinds("sky"), kinds("sky")[1].Radius == w[3] and #kinds("sky") == 7)
			local sk = cast("R", 1.4) local rg = kinds("ring") ck(string.format("A%d R turns %d, last r %.1f, boss %d of %.1f", l, #rg, rg[#rg].Radius, sum(bossLog), sk.BossDamage * m(part, l) * sm), #rg == w[2] and near(rg[#rg].Radius, w[4], 0.01) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 0.51))
		end
	elseif part == "CurseTyrant" then
		for l, w in { [0] = { 3, 17, 14, 1.2 }, [2] = { 5, 17, 14, 1.2 }, [4] = { 5, 19, 18, 1.2 }, [6] = { 5, 19, 18, 1.5 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q cuts " .. #kinds("cut"), #kinds("cut") == w[1])
			cast("E", 0.6) ck("A" .. l .. " E blast " .. kinds("nova")[1].Radius - 2, kinds("nova")[1].Radius == w[2])
			local sk = cast("R", 3.15) local cuts = #kinds("cut") ck(string.format("A%d R %d cuts of width %.1f down the street, %d on the boss, boss %d of %.1f", l, cuts, kinds("cut")[1].Width, #kinds("slay"), sum(bossLog), sk.BossDamage * m(part, l) * sm), cuts == w[3] and kinds("cut")[1].Width == w[4] and #kinds("slay") == 23 and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 0.51))
			table.clear(log) idle(1.5) local only = true for _, h in log do only = only and h.d == 2 end ck("A" .. l .. " after R: cuts " .. #kinds("awshrine") .. ", hits " .. dmgs() .. ", sign " .. #kinds("awdomain"), #kinds("awshrine") == (l == 6 and 6 or 0) and only and (#log > 0) == (l == 6) and #kinds("awdomain") == (l == 6 and 1 or 0))
		end
	elseif part == "PolearmFighter" then
		for l, w in { [0] = { 2.5, 5, 1.5, 1 }, [2] = { 3, 5, 1.5, 1 }, [4] = { 3, 5.5, 1.5, 2 }, [6] = { 3, 5.5, 1.65, 2 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.1f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25))
			HP.BlockHit(e, ball, e.blocks[10]) HP.BlockHit(e, ball, e.blocks[20]) local ones = #log for _, h in log do if h.d ~= 1 and h.d ~= 2 then ck("shock of " .. h.d, false) end end ck("A" .. l .. " Q first block: shocks " .. #kinds("awstaff") .. ", neighbours " .. ones, #kinds("awstaff") == (l >= 2 and 1 or 0) and (l < 2 or ones >= 1))
			cast("E", 0.5) local rows = {} for _, h in log do rows[h.b.z] = h.d end local n = 0 for _ in rows do n += 1 end ck("A" .. l .. " E rows " .. n .. " " .. dmgs(), n == w[4])
			cast("R", 0.4) ck(string.format("A%d R %.1f s x%.2f", l, ball.transformUntil - now(), ball.transformDamageMult), near(ball.transformUntil - now(), w[2] - 0.3, 0.25) and ball.transformDamageMult == w[3])
			table.clear(log) table.clear(vfx) HP.WallBounce(e, ball) task.wait(0.4) ck("A" .. l .. " off the wall: blades " .. #kinds("awknife") .. ", " .. dmgs(), #kinds("awknife") == (l == 6 and 1 or 0) and (l < 6 or (function() for _, h in log do if h.d == 2 then return true end end end)()))
		end
		-- the whole dance, left alone: how often the rail is met, and what it does to the boss
		for _, l in { 5, 6 } do
			be(part, l) cast("R", 0.12, true) local t = os.clock() while os.clock() - t < 6.5 do e.hearts = e.maxHearts or e.hearts task.wait() end
			ck(string.format("A%d a real dance: boss %d in %d blows, rail blades %d, slashes %d", l, sum(bossLog), #bossLog, #kinds("awknife"), #kinds("cut")), (#kinds("awknife") >= 2) == (l == 6))
		end
		-- the staff's flight breaks the first block itself
		be(part, 6) cast("Q", 1.2, true) ck("A6 the flight's first block: shocks " .. #kinds("awstaff"), #kinds("awstaff") == 1)
	elseif part == "BlastHothead" then
		for l, w in { [0] = { 1.8, 4, 11, 2, 26 }, [2] = { 2.2, 6, 11, 2, 26 }, [4] = { 2.2, 6, 12.5, 3, 26 }, [6] = { 2.2, 6, 12.5, 3, 28 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q width " .. kinds("beam")[1].Width .. ", bursts " .. #kinds("boom"), kinds("beam")[1].Width == w[1] and #kinds("boom") == w[2])
			cast("E", 0.6) ck("A" .. l .. " E blasts " .. #kinds("nova") .. " r " .. kinds("nova")[1].Radius - 1, #kinds("nova") == w[4] and kinds("nova")[1].Radius - 1 == w[3])
			local sk = cast("R", 1) ck("A" .. l .. " R big blast " .. kinds("nova")[1].Radius - 11 .. ", boss " .. sum(bossLog), kinds("nova")[1].Radius == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 4) and #kinds("awpop") == 0)
		end
		-- real blocks: three in a row 4.5 apart, the middle one is broken by the skill
		local stub = e.DamageBlock
		for _, l in { 5, 6 } do
			be(part, l) cast("Q", 0.4) clear() local a, b, c, d = e:CreateBlock("Stall", 0, -14.5), e:CreateBlock("Normal", 0, -10), e:CreateBlock("Stall", 0, -5.5), e:CreateBlock("Stall", 9, -10)
			for _, x in { a, c, d } do x.hp, x.maxHP = 50, 50 end b.hp = 1 e.DamageBlock = nil table.clear(vfx)
			local cc = { e = e, pl = p, sk = st.hero.Skills.Q, color = Color3.new(1, 1, 1), x = 0, z = -24, x0 = 0, z0 = 8, ball = ball, pow = 1, cast = 0 }
			local seen = {} e.DamageBlock = function(s, bk, dm, ...) seen[bk] = (seen[bk] or 0) + 1 return getmetatable(e).__index.DamageBlock(s, bk, dm, ...) end
			local hp = { a.hp, c.hp, d.hp } HP.Cast.ArmorPiercingBlast(cc) local first = { hp[1] - a.hp, hp[2] - c.hp, hp[3] - d.hp } task.wait(0.5)
			ck(string.format("A%d a block broken by Q: its neighbours lost %d %d, the far one %d, hit %d times, pictures %d of %d", l, first[1], first[2], first[3], seen[a], #kinds("awpop"), #kinds("awpop") > 0 and #(kinds("awpop")[1].Points) or 0), b.destroyed and first[3] == 0 and #kinds("awpop") == (l == 6 and 1 or 0))
			e.DamageBlock = stub
		end
		-- a full street with its real blocks: no chain without end, no error
		be(part, 6) cast("Q", 0.3) clear() e:SpawnInitialLayout() e.DamageBlock = nil local n0 = e:GetActiveBlockCount() ball = ballIn() local ax, az = HP.Aim(e) table.clear(vfx) HP.Land(e, p, st.hero.Skills.R, Color3.new(1, .5, 0), ax, az, ball, 0) task.wait(1.6) ck("A6 R on a real street: " .. n0 .. " -> " .. e:GetActiveBlockCount() .. ", pictures " .. #kinds("awpop"), #kinds("awpop") >= 1) e.DamageBlock = stub
	elseif part == "FrostfireProdigy" then
		for l, w in { [0] = { 16, 5, 24, 24 }, [2] = { 20, 5, 24, 24 }, [4] = { 20, 6, 35, 24 }, [6] = { 20, 6, 35, 26 } } do
			be(part, l) cast("Q", 0.6) local ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " Q froze " .. ice, ice == w[1])
			cast("E", 1) local top, ones = 0, 0 for _, h in log do top = math.max(top, h.d) ones += h.d == 1 and 1 or 0 end ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " E hits " .. dmgs() .. ", frozen " .. ice .. ", cold " .. #kinds("awfrost"), (top == w[2] or top == w[2] + 1) and #kinds("awfrost") == (l == 6 and 1 or 0) and (ones > 0) == (l == 6) and (l == 6 and ice > 9 or l < 6 and ice == 9))
			local sk = cast("R", 1.5) ice = 0 for _, b in e.blocks do ice += b.frozen and 1 or 0 end ck("A" .. l .. " R froze " .. ice .. " of " .. #e.blocks .. ", blast " .. kinds("nova")[1].Radius - 11 .. ", boss " .. sum(bossLog) .. ", cold " .. #kinds("awfrost"), ice == w[3] and kinds("nova")[1].Radius == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 3) and #kinds("awfrost") == (l == 6 and 1 or 0))
		end
	elseif part == "GoldenChampion" then
		for l, w in { [0] = { 6, 8, 2.4, 14, 12 }, [2] = { 7, 10, 2.4, 14, 12 }, [4] = { 7, 10, 2.8, 17, 12 }, [6] = { 7, 10, 2.8, 17, 14 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q wind " .. kinds("gale")[1].Width .. ", hits " .. #log, kinds("gale")[1].Width == w[1] and #log > 0)
			cast("E", 0.6) ck("A" .. l .. " E lines " .. kinds("cut")[1].Width .. ", blast " .. kinds("boom")[1].Radius, kinds("cut")[1].Width == w[3] and kinds("boom")[1].Radius == w[2])
			st.energy = 0 local sk = cast("R", 1) ck("A" .. l .. " R wave " .. kinds("breaker")[1].Radius - 1 .. ", wind " .. kinds("gale")[1].Width .. ", boss " .. sum(bossLog) .. ", energy " .. st.energy .. ", smiles " .. #kinds("awsmile"), kinds("breaker")[1].Radius == w[4] + 1 and kinds("gale")[1].Width == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and st.energy == (l == 6 and 15 or 0) and #kinds("awsmile") == (l == 6 and 1 or 0))
		end
		-- two on the team, one of them nearly full
		local mate = table.clone(st) mate.energy, mate.x = G.ENERGY_MAX - 5, 9 local fakeP = { UserId = -5, Name = "Mate" } st.energy = 0 be(part, 6) cast("Q", 0.2)
		task.defer(function() e.playerStates = { [p] = st, [fakeP] = mate } end) st.energy = 0 cast("R", 0.5) e.playerStates = { [p] = st } ck("team smile: " .. st.energy .. " and " .. mate.energy .. " of " .. G.ENERGY_MAX, st.energy == 15 and mate.energy == G.ENERGY_MAX and #kinds("awsmile") == 2)
	elseif part == "CheckeredBlade" then
		for l, w in { [0] = { 5, 4, 3, 4.5, 4.5 }, [2] = { 5.5, 5, 3, 4.5, 4.5 }, [4] = { 5.5, 5, 3.5, 5.5, 4.5 }, [6] = { 5.5, 5, 3.5, 5.5, 5 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.2f s, wave %.2f s", l, ball.transformUntil - now(), ball.wavePath.untilT - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25) and near(ball.wavePath.untilT - now(), w[1] - 0.3, 0.25))
			cast("E", 0.3) for i = 1, 7 do HP.BlockHit(e, ball, e.blocks[i * 4]) end local rg = e.powers._fireRings ck(string.format("A%d E rings %d of r %.1f for %.2f s", l, #rg, rg[1].r, rg[1].untilT - now()), #rg == w[2] and rg[1].r == w[4] and near(rg[1].untilT - now(), w[3], 0.05))
			table.clear(log) idle(1.2) ck("A" .. l .. " E burns " .. #log, #log > 0)
			local sk = cast("R", w[5] + 0.6, true) local full = sk.BossDamage * m(part, l) * sm local n = #(e.powers._fireRings or {})
			ck(string.format("A%d R half loops %d, rings dropped %d (%d left), boss %.0f of %.0f..%.0f", l, #kinds("firedragon"), #kinds("awdance"), n, sum(bossLog), full, full * 1.45), (#kinds("awdance") >= 3) == (l == 6) and (n > 0) == (l == 6) and sum(bossLog) >= full - 2 and ball.figure8 == nil)
			if l == 6 then idle(4) ck("A6 rings burn out", #e.powers._fireRings == 0) end
		end
	elseif part == "SleepyThunder" then
		for l, w in { [0] = { 22, 6, 14, 3, 3.5 }, [2] = { 25, 7, 14, 3, 3.5 }, [4] = { 25, 7, 16, 4, 3.5 }, [6] = { 25, 7, 16, 4, 4 } } do
			be(part, l) local sk = cast("Q", 0.6) local d = kinds("thunderdash")[1] local far = (d.To - d.Position) * Vector3.new(1, 0, 1) local th, n3 = kinds("awthunder"), 0 for _, h in log do n3 += h.d == 3 and 1 or 0 end
			ck(string.format("A%d Q dash %.1f, bolts %d, hits for 3: %d", l, far.Magnitude, th[1] and #th[1].Points or 0, n3), near(far.Magnitude, w[1], 0.1) and #th == (l == 6 and 1 or 0) and n3 == (l == 6 and 2 or 0))
			cast("E", 1.9, true) local n, long = 0, 0 for _, x in kinds("thunderdash") do if x.Width == 2.6 then n += 1 long = math.max(long, ((x.To - x.Position) * Vector3.new(1, 0, 1)).Magnitude) end end ck(string.format("A%d E dashes %d, longest %.1f", l, n, long), n == w[2] and near(long, w[3], 0.1))
			sk = cast("R", w[5] + 0.7, true) local full = sk.BossDamage * m(part, l) * sm local hits, wyrm = 0, 0 for _, d in kinds("thunderdash") do hits += d.Width == 4 and 1 or 0 end for _, a in bossLog do wyrm += (near(a, full, 1) or near(a, full * 0.35, 1)) and a or 0 end ck(string.format("A%d R wyrm strikes him %d times for %d, first %.0f; all blows %s", l, hits, wyrm, full, table.concat(bossLog, "+")), hits == (l < 4 and 2 or 4) and near(wyrm, full * (1 + 0.35 * (hits - 1)), 4)) -- below A4 the trip is too long for his third
		end
		be(part, 6) extra = clear cast("Q", 0.6) extra = nil ck("A6 Q on an empty street", #(kinds("awthunder")[1].Points) == 0)
	elseif part == "OrangeFighter" then
		for l, w in { [0] = { 5, 5, 1.5, 16, 1.3 }, [2] = { 5.5, 7, 1.5, 16, 1.3 }, [4] = { 5.5, 7, 1.65, 19, 1.3 }, [6] = { 5.5, 7, 1.65, 19, 1.4 } } do
			be(part, l) local sk = cast("Q", 0.75) local fists = 0 for _, h in log do fists += h.d >= 3 and 1 or 0 end ck(string.format("A%d Q %.2f s x%.2f, pierces %s, fists %d of %d", l, ball.transformUntil - now(), ball.transformDamageMult, tostring(ball.piercing), fists, #log), fists == 5 and #log == 5 and near(ball.transformUntil - now(), w[1] - 0.65, 0.25) and near(ball.transformDamageMult, w[3], 0.01) and (ball.piercing == true) == (l == 6) and #kinds("awgod") == (l == 6 and 1 or 0))
			extra = function() for z = -20, 0, 5 do for x = -20, 20, 8 do e:CreateBlock("Stall", x, z) end end end cast("E", 0.8) extra = nil local ax, az = HP.Aim(e) local want = 0 for _, x in e.blocks do want += (((x.homeX or x.x) - ax) ^ 2 + ((x.homeZ or x.z) - az) ^ 2 <= w[2] ^ 2 or (x.homeZ or x.z) <= az + 6 and math.abs((x.homeX or x.x) - ax) <= 3) and 1 or 0 end ck(string.format("A%d E hits %d, in reach of %d: %d", l, #log, w[2], want), #log == want and want > 0)
			sk = cast("R", 1.2) local full = sk.BossDamage * m(part, l) * sm ck(string.format("A%d R width %d, boss %d of %.1f", l, kinds("wishesorb")[1].Width, sum(bossLog), full), kinds("wishesorb")[1].Width == w[4] and near(sum(bossLog), full, 1))
			local team = { [p] = st } for i = 1, 3 do local mate = table.clone(st) mate.x = i * 7 team[{ UserId = -i, Name = "Mate" .. i }] = mate end
			task.defer(function() e.playerStates = team end) cast("R", 1.2) e.playerStates = { [p] = st } ck(string.format("A%d R with three mates x%.2f", l, sum(bossLog) / full), near(sum(bossLog), full * w[5], 1))
		end
		for _, l in { 5, 6 } do -- a real flight: through the street, and off the boss
			be(part, l) cast("Q", 0.75) table.clear(log) table.clear(bossLog) ball.x, ball.z, ball.vx, ball.vz = 0, 10, 0, -40 ball.steerAt = 0 local up, t = 10, os.clock() local first repeat task.wait() if ball.vz > 0 and not first then first = ball.z end up = math.min(up, ball.z) until os.clock() - t > 1.1
			ck(string.format("A%d first turned back at z %.1f, blocks met %d, boss blows %d", l, first or -99, #log, #bossLog), l == 5 and first and first > -2 or l == 6 and #log >= 4 and #bossLog >= 1 and #bossLog <= 3)
		end
		idle(5.5) ck("A6 the form is over: pierces " .. tostring(ball.piercing), not ball.piercing and ball.transformBehavior == nil)
	elseif part == "RoyalPrince" then
		for l, w in { [0] = { 8, 3, 7, 6, 14 }, [2] = { 9, 4, 7, 6, 14 }, [4] = { 9, 4, 8, 8, 14 }, [6] = { 9, 4, 8, 8, 16 } } do
			be(part, l) cast("Q", 0.6) ck("A" .. l .. " Q cross blast " .. kinds("boom")[1].Radius, kinds("boom")[1].Radius == w[4])
			extra = function() clear() for z = -20, 0, 5 do e:CreateBlock("Stall", 0, z) end end cast("E", 0.3) extra = nil local mines, one = 0, nil for _, x in e.blocks do if x.bigBang then mines += 1 one = one or x end end local left = one.bigBang.untilT - now() table.clear(vfx) HP.BlockHit(e, ball, one) local r0 = kinds("boom")[1].Radius
			ck(string.format("A%d E mines %d for %.1f s, one blow sets off %d of r %d", l, mines, left, #kinds("boom"), r0), mines == w[2] and near(left, w[1] - 0.2, 0.25) and #kinds("boom") == w[2] and r0 == w[3])
			local sk = cast("R", 0.9) local full = sk.BossDamage * m(part, l) * sm ck(string.format("A%d R width %d, boss %s of %.1f, violet %d", l, kinds("beam")[1].Width, table.concat(bossLog, "+"), full, #kinds("awroyal")), kinds("beam")[1].Width == w[5] and near(sum(bossLog), full * (l == 6 and 1.15 or 1), 1.1) and #kinds("awroyal") == (l == 6 and 1 or 0) and (l < 6 or kinds("awroyal")[1].Width == 8))
		end
	elseif part == "AntiMagicBoy" then
		for l, w in { [0] = { 5, 3, 5, 8, 6, 100 }, [2] = { 5.5, 4, 5, 8, 6, 100 }, [4] = { 5.5, 4, 6, 10, 6, 100 }, [6] = { 5.5, 4, 6, 10, 7, 140 } } do
			be(part, l) cast("Q", 0.4) ck(string.format("A%d Q %.2f s", l, ball.antiMagicUntil - now()), near(ball.antiMagicUntil - now(), w[1] - 0.3, 0.25))
			local sk = cast("E", 0.3) local s = e.powers["antireflect" .. p.UserId] local left = s.untilT - now() local miss = HP.CheckReflect(e, ball.x - w[4] - 0.4, ball.z) local n, dmg = 0, 0 for _ = 1, 8 do local ok, d = HP.CheckReflect(e, ball.x - w[4] + 0.2, ball.z) if ok then n += 1 dmg = d end end
			ck(string.format("A%d E %.1f s, sends back %d of %d dmg, further out %s", l, left, n, dmg, tostring(miss)), near(left, w[3] - 0.2, 0.25) and n == w[2] and not miss and near(dmg, 45 * (sk.Power or 1) * m(part, l), 0.51))
			local ai, cut, one = e.bossAI, 0, nil local ab = rawget(ai, "Absorb") ai.shield = { HP = 200, Max = 400 } ai.Absorb = function(_, x) cut += x return 0 end
			local real, broke = e.DamageBlock, false extra = function() one = e:CreateBlock("RuneStone", 14, (28 + G.BOSS_Z + 5) / 2) e:SetWard(one, true) end
			e.DamageBlock = function(z, bk, ...) if bk == one then getmetatable(e).__index.DamageBlock(z, bk, ...) broke = bk.destroyed return end return real(z, bk, ...) end
			sk = cast("R", 0.6) e.DamageBlock, extra, ai.shield, ai.Absorb = real, nil, nil, ab
			ck(string.format("A%d R width %d, shield of 200 loses %d, warded rune stone broken %s, boss %d, glyphs %d", l, kinds("antimagic")[1].Width, cut, tostring(broke), sum(bossLog), #kinds("awrune")), kinds("antimagic")[1].Width == w[5] and cut == w[6] and broke and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #kinds("awrune") == (l == 6 and 1 or 0) and (l < 6 or #(kinds("awrune")[1].Points) == 1))
		end
	elseif part == "WindProdigy" then
		for l, w in { [0] = { 4, 8, 20, 1, 75 }, [2] = { 4.5, 9.5, 20, 1, 75 }, [4] = { 4.5, 9.5, 24, 2, 75 }, [6] = { 4.5, 9.5, 24, 2, 68 } } do
			be(part, l) cast("R", 0.4) ck(string.format("A%d R rides %.2f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[1] - 0.3, 0.25) and ball.piercing)
			cast("Q", 0.3) local lp = ball.orbitLoop ck(string.format("A%d Q loop r %.1f at %.1f %.1f", l, kinds("windloop")[1].Radius, lp and lp.cx or 0, lp and lp.cz or 0), kinds("windloop")[1].Radius == w[2] and lp ~= nil and lp.r == w[2] and math.abs(lp.cx) + lp.r < e.halfWidth and lp.cz + lp.r < G.PADDLE_Z)
			cast("E", 0.3) ball.swapBoost, ball.swapBoostUntil = nil, nil local dur = kinds("tailwind")[1].Duration local got = {} for i = 1, 4 do got[i] = HP.CheckSylphSave(e, ball) and 1 or 0 if i ~= 1 then idle(1.1) end end
			-- 1st: saved, 2nd at once: not; 3rd and 4th a second later each
			ck(string.format("A%d E %d s, saves %s, ball then x%s, spirits %d", l, dur, table.concat(got, " "), tostring(ball.swapBoost), #kinds("awgale")), dur == w[3] and table.concat(got, " ") == (w[4] == 2 and "1 0 1 0" or "1 0 0 0") and ball.swapBoost == (l == 6 and 1.3 or nil) and #kinds("awgale") == (l == 6 and 2 or 0))
			ck("A" .. l .. " E costs " .. e:SkillCost(p, st.hero.Skills.E) .. ", Q " .. e:SkillCost(p, st.hero.Skills.Q), e:SkillCost(p, st.hero.Skills.E) == w[5] and e:SkillCost(p, st.hero.Skills.Q) == st.hero.Skills.Q.Cost)
		end
		-- the real key with 70 energy, and a real fall
		for _, l in { 4, 6 } do
			be(part, l) cast("Q", 0.2) idle(1.5) ballIn() st.energy = 70 local ok = e:TriggerUltimate(p, "E") local after = st.energy ck(string.format("A%d with 70 energy: %s, left %.0f", l, tostring(ok), after), ok == (l == 6) and near(after, l == 6 and 2 or 70, 0.5))
			if l == 6 then task.wait(3.5) ballIn() table.clear(vfx) local balls = #e.balls e:ClearBallTransform(ball) ball.x, ball.z, ball.vx, ball.vz = 28, 36.6, 0, 26 task.wait(0.35) ck(string.format("A6 a real fall: z %.1f vz %.1f, balls %d of %d, x%s for %.1f s", ball.z, ball.vz, #e.balls, balls, tostring(ball.swapBoost), (ball.swapBoostUntil or 0) - now()), ball.vz < 0 and #e.balls == balls and ball.swapBoost == 1.3 and #kinds("awgale") == 1) end
		end
		table.clear(e.powers)
	elseif part == "StarDelinquent" then
		for l, w in { [0] = { 8, 0, 3, 1.8 }, [2] = { 10, 0, 3, 1.8 }, [4] = { 10, 10, 3.5, 1.8 }, [6] = { 10, 10, 3.5, 2.4 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 24, 23) end cast("Q", 1.1) ck("A" .. l .. " Q near: punches " .. #kinds("rushPunch"), #kinds("rushPunch") == w[1] and #log >= w[1])
			extra = function() clear() e:CreateBlock("Stall", 24, 20.1) end cast("Q", 1.1) extra = nil ck("A" .. l .. " Q 8.85 away: " .. #log, #log == w[2])
			local sk = cast("E", 0.6) ck("A" .. l .. " E width " .. kinds("beam")[1].Width .. ", hits " .. #log .. ", boss " .. sum(bossLog), kinds("beam")[1].Width == w[4] and near(sum(bossLog), 85 * (sk.Power or 1) * m(part, l) * sm, 1) and #log > 0)
			sk = cast("R", 0.3) local stop = e.powers._timeStopPierceUntil - now() idle(4) local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R stops time %.2f s, boss %s = %d of %.0f, hang %d, star %d", l, stop, table.concat(bossLog, "+"), sum(bossLog), full, #kinds("awstop"), #kinds("awstar")), near(stop, w[3] - 0.2, 0.25) and near(sum(bossLog), full * (l == 6 and 1.15 or 1), 4) and #kinds("awstop") == (l == 6 and 1 or 0) and #kinds("awstar") == (l == 6 and 1 or 0) and (l < 6 or near(bossLog[#bossLog], full * 0.15, 1)))
		end
	elseif part == "GoldenNightLord" then
		for l, w in { [0] = { 5, 3, 12, 2.5 }, [2] = { 7, 3, 12, 2.5 }, [4] = { 7, 4, 15, 2.5 }, [6] = { 7, 4, 15, 3 } } do
			be(part, l) cast("Q", 0.4) ck("A" .. l .. " Q knives " .. #kinds("knife"), #kinds("knife") == w[1])
			local sk = cast("E", 1) ck("A" .. l .. " E " .. dmgs(), #log == 6 and math.abs(sum(log) / 6 - w[2]) <= 0.6 and near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", w[4] + 1.2) local hang = 0 for _, d in kinds("knife") do if d.Hold then hang += 1 ck("hold", d.Hold == w[4] or nil) out[#out] = nil end end local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R knives %d, stick %d, boss %d of %.1f, spare %d", l, hang, #log, sum(bossLog), full, #kinds("awspare")), hang == w[3] and #log == w[3] and near(sum(bossLog), full, 1) and #kinds("awspare") == 0)
			extra = clear cast("R", w[4] + 1.2) extra = nil local sp = kinds("awspare")[1] ck(string.format("A%d R on an empty street: boss %d of %.1f, spare %d", l, sum(bossLog), full, sp and #sp.Points or 0), near(sum(bossLog), full + (l == 6 and 150 or 0), 1) and (l == 6 and #sp.Points == 15 or l < 6 and sp == nil))
		end
	elseif part == "OrangeReaper" then
		for l, w in { [0] = { 5, 3, 3, 9, 9 }, [2] = { 6, 3, 4, 9, 9 }, [4] = { 6, 3, 4, 10, 11 }, [6] = { 6, 4, 4, 10, 11 } } do
			be(part, l) local sk = cast("Q", 0.6) local x, fits = w[2] * m(part, l), #log > 0 for _, h in log do fits = fits and (h.d == math.floor(x) or h.d == math.ceil(x)) end
			ck(string.format("A%d Q width %d, %s, boss %d", l, kinds("crescent")[1].Width, dmgs(), sum(bossLog)), kinds("crescent")[1].Width == w[1] and fits and near(sum(bossLog), 65 * (sk.Power or 1) * m(part, l) * sm, 1))
			cast("E", 1.3, true) local far = {} for _, d in kinds("tripleBlink") do table.insert(far, math.floor(((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude * 10 + 0.5) / 10) end ck("A" .. l .. " E blinks " .. table.concat(far, " "), #far == w[3] and far[1] == w[4] and far[3] == w[4])
			sk = cast("R", 1.2) local n3, sides = 0, {} for _, h in log do if h.d == 3 then n3 += 1 sides[h.b.x > 0] = true end end local mo = kinds("awmoons")
			ck(string.format("A%d R width %d, boss %d, moons %d hit %d for 3", l, kinds("crescent")[1].Width, sum(bossLog), #mo, n3), kinds("crescent")[1].Width == w[5] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #mo == (l == 6 and 1 or 0) and (l == 6 and n3 >= 6 and sides[true] and sides[false] and mo[1].Width == 4 and #mo[1].Points == 2 or l < 6 and n3 == 0))
		end
	elseif part == "SnowMaiden" then
		local real = getmetatable(e).__index.DamageBlock
		for l, w in { [0] = { 6, 9, 6, 4, 8, 1.5 }, [2] = { 7, 11, 6, 4, 8, 1.5 }, [4] = { 7, 11, 7, 5, 8, 1.5 }, [6] = { 7, 11, 7, 5, 9, 1.75 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 28, 19.5) e:CreateBlock("Stall", 28, 17.8) end cast("Q", 0.2) extra = nil
			local n, one = 0, nil for _, x in e.blocks do if x.brittleUntil then n += 1 one = x end end
			ck(string.format("A%d Q r %d reaches %d, brittle %.2f s", l, kinds("icering")[1].Radius, n, one.brittleUntil - now()), kinds("icering")[1].Radius == w[2] and n == (l >= 2 and 2 or 1) and near(one.brittleUntil - now(), w[1] - 0.15, 0.2))
			one.maxHP, one.hp = 100, 100 e.powers._conquerorUntil = nil real(e, one, 4, p, true) ck(string.format("A%d a blow of 4 takes %.2f", l, 100 - one.hp), near(100 - one.hp, 4 * w[6]))
			local sk = cast("E", 0.3) one = nil for _, x in e.blocks do if x.brittleUntil then one = x end end ck(string.format("A%d E width %d, brittle %.2f s, boss %d", l, kinds("icewave")[1].Width, one.brittleUntil - now(), sum(bossLog)), kinds("icewave")[1].Width == w[4] and near(one.brittleUntil - now(), w[3] - 0.25, 0.2) and near(sum(bossLog), 50 * (sk.Power or 1) * m(part, l) * sm, 1))
			sk = cast("R", 0.3) n = 0 for _, x in e.blocks do n += x.brittleUntil and (x.brittleMult or 1.5) == w[6] and 1 or 0 end ck(string.format("A%d R brittle %d of %d for %.2f s, snow %d, boss %d", l, n, #e.blocks, e.blocks[1].brittleUntil - now(), #kinds("awsnow"), sum(bossLog)), n == #e.blocks and near(e.blocks[1].brittleUntil - now(), w[5] - 0.25, 0.2) and #kinds("awsnow") == (l == 6 and 1 or 0) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local b0 = e.blocks[1] b0.brittleUntil = now() - 0.01 b0.maxHP, b0.hp = 100, 100 real(e, b0, 4, p, true) ck("A" .. l .. " thawed: 4 takes " .. 100 - b0.hp, near(b0.hp, 96))
		end
	elseif part == "SpinningCaptain" then
		for l, w in { [0] = { 5, 1.2, 1.4, 0.10, 4.5 }, [2] = { 5.5, 1.6, 1.4, 0.10, 4.5 }, [4] = { 5.5, 1.6, 1.55, 0.12, 4.5 }, [6] = { 5.5, 1.6, 1.55, 0.12, 5 } } do
			be(part, l) cast("Q", 0.15) ck(string.format("A%d Q hook %.2f s", l, ball.wire and ball.wire.untilT - now() or -1), ball.wire ~= nil and near(ball.wire.untilT - now(), w[2] - 0.1, 0.15)) ball.wire = nil
			extra = function() clear() e:CreateBlock("Normal", 22.5, 28) e:CreateBlock("Normal", 17, 28) end cast("E", 0.3) extra = nil local left = ball.transformUntil - now() local mult = ball.transformDamageMult idle(1.5)
			local hits, odd = 0, 0 for _, h in log do if h.b.x > 22 and h.d == 1 then hits += 1 elseif h.b.x < 22 or h.d ~= 3 then odd += 1 end end
			ck(string.format("A%d E %.2f s x%.2f, blades graze %d times, others %d", l, left, mult, hits, odd), near(left, w[1] - 0.25, 0.25) and near(mult, w[3], 0.01) and (l == 6 and hits >= 3 and hits <= 4 or l < 6 and hits == 0) and odd == 0 and #kinds("awtwin") == (l == 6 and 1 or 0))
			local sk = cast("R", 0.3) left = ball.transformUntil - now() idle(4.9) local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R %.2f s, boss %s of %.1f", l, left, table.concat(bossLog, "+"), full), near(left, w[5] - 0.25, 0.25) and near(sum(bossLog), full * (0.5 + 5 * w[4]), 3) and #bossLog == 6)
			table.clear(log) idle(0.8) ck("A" .. l .. " the blades go with the form", ball.twinBlades == nil and ball.transformBehavior == nil and #log == 0)
		end
	elseif part == "WallBreaker" then
		for l, w in { [0] = { 5, 3, 6, 4, 1.35 }, [2] = { 5.5, 4, 6, 4, 1.35 }, [4] = { 5.5, 4, 7, 5, 1.35 }, [6] = { 5.5, 4, 7, 5, 1.45 } } do
			be(part, l) cast("Q", 0.3) ck(string.format("A%d Q %.2f s, size x%.2f", l, ball.transformUntil - now(), ball.radius / ball.baseRadius), near(ball.transformUntil - now(), w[1] - 0.25, 0.25) and near(ball.radius / ball.baseRadius, w[5], 0.001))
			local mid extra = function() clear() for x = -5, 5 do local z = e:CreateBlock("Stall", x * 5, 8) if x == 0 then mid = z end end end cast("E", 0.3) extra = nil local s = e.powers["hardening" .. p.UserId] local left = s.untilT - now() table.clear(vfx) HP.BlockBroken(e, mid, p)
			ck(string.format("A%d E %.2f s, cracks %d", l, left, #kinds("crack")), near(left, w[3] - 0.25, 0.25) and #kinds("crack") == w[2] * 2)
			local sk = cast("R", 2.4) local full, giants = sk.BossDamage * m(part, l) * sm, l == 6 and 4 or 3 ck(string.format("A%d R steps %d, boss %d of %.1f in %d, the fourth %d", l, #kinds("stomp"), sum(bossLog), full, #bossLog, #kinds("awcolossus")), #kinds("stomp") == giants * w[4] and near(sum(bossLog), full, 0.51) and #bossLog == giants * w[4] and #kinds("awcolossus") == (l == 6 and 5 or 0))
		end
	elseif part == "SpikyAngler" then
		local three = function() clear() e:CreateBlock("Stall", 19.6, -3.2) end
		for l, w in { [0] = { 2, 18, 1.6, 8, 14 }, [2] = { 2.5, 22, 1.6, 8, 14 }, [4] = { 2.5, 22, 1.75, 10, 14 }, [6] = { 2.5, 22, 1.75, 10, 16 } } do
			be(part, l) e.fistGame = nil cast("Q", 0.3) ck(string.format("A%d Q %.2f s x%.2f", l, ball.transformUntil - now(), ball.transformDamageMult), near(ball.transformUntil - now(), w[1] - 0.25, 0.25) and near(ball.transformDamageMult, w[3], 0.01))
			local sk = cast("E", 0.6) local d = kinds("cut")[1] ck(string.format("A%d E cuts %.1f long, boss %d", l, ((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude, sum(bossLog)), near(((d.To - d.Position) * Vector3.new(1, 0, 1)).Magnitude, w[2], 0.1) and near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
			extra = three sk = cast("R", 0.8) extra = nil ck(string.format("A%d R blast %d, a block 6.2 beside it hit %d times, boss %d", l, kinds("nova")[1].Radius, #log, sum(bossLog)), kinds("nova")[1].Radius == w[5] and (#log > 0) == (l >= 4) and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local hand = kinds("awhands")[1] ck("A" .. l .. " all three thrown: ready " .. tostring(hand and hand.Ready), l == 6 and hand.Ready and not hand.Won or l < 6 and hand == nil)
			sk = cast("E", 0.6) local win = l == 6 and 1.25 or 1 hand = kinds("awhands")[1] ck(string.format("A%d the next one: boss %d, x%.2f", l, sum(bossLog), sum(bossLog) / (70 * (sk.Power or 1) * m(part, l) * sm)), near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm * win, 1) and (l < 6 or hand.Won and not hand.Ready))
			sk = cast("E", 0.6) ck("A" .. l .. " and the one after that is plain again: " .. sum(bossLog), near(sum(bossLog), 70 * (sk.Power or 1) * m(part, l) * sm, 1))
		end
		be(part, 6) for _, order in { { "R", "Q", "E" }, { "E", "E", "R", "R", "Q" } } do e.fistGame = nil local got = {} for _, k in order do cast(k, 0.3) got[#got + 1] = kinds("awhands")[1].Ready and "ready" or "-" end ck(table.concat(order) .. " " .. table.concat(got, " "), table.concat(got) == string.rep("-", #order - 1) .. "ready") end
		local sk = cast("R", 1.8, true) local full = sk.BossDamage * m(part, 6) * sm * 1.25 local fly = math.floor(40 * (sk.Power or 1) * m(part, 6) * 1.25 + 0.5) ck(string.format("a won R with its flight: %s, want %.0f and %d", table.concat(bossLog, "+"), full, fly), near(bossLog[1], full, 1) and table.find(bossLog, fly) ~= nil and ball.strikeMult == nil)
		sk = cast("R", 1.8, true) fly = math.floor(40 * (sk.Power or 1) * m(part, 6) + 0.5) ck(string.format("the next flight is plain: %s, want %d", table.concat(bossLog, "+"), fly), table.find(bossLog, fly) ~= nil) e.fistGame = nil
	elseif part == "SilverAssassin" then
		for l, w in { [0] = { 5, 2, 4.5, 0.35, 4 }, [2] = { 5.5, 4, 4.5, 0.35, 4 }, [4] = { 5.5, 4, 5, 0.28, 4 }, [6] = { 5.5, 4, 5, 0.28, 4.5 } } do
			local mid be(part, l) extra = function() clear() for x = -4, 4 do local z = e:CreateBlock("Stall", x * 6, 8) if x == 0 then mid = z end end end cast("Q", 0.3) extra = nil local left = ball.transformUntil - now() table.clear(log) for _ = 1, 40 do HP.BlockHit(e, ball, mid) end local far = 0 for _, h in log do far = math.max(far, math.abs(h.b.x)) end
			ck(string.format("A%d Q %.2f s, tears %.2f of %d, up to %d away", l, left, #log / 40, w[2], far), near(left, w[1] - 0.25, 0.25) and near(sum(log) / 40, w[2] * m(part, l), 0.45) and far == w[2] * 3 and #kinds("awclaw") == (l >= 2 and 40 or 0))
			cast("E", 0.3) ck(string.format("A%d E %.2f s", l, ball.transformUntil - now()), near(ball.transformUntil - now(), w[3] - 0.25, 0.25) and near(e.powers["lightningReflex" .. p.UserId].untilT - now(), w[3] - 0.25, 0.25))
			local sk = cast("R", 0.3) left = ball.homingUntil - now() ck(string.format("A%d R %.2f s, turns every %.2f, boss %d", l, left, ball.homingInterval, sum(bossLog)), near(left, w[5] - 0.25, 0.25) and ball.homingInterval == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1))
			local one = e.blocks[10] HP.BlockHit(e, ball, one) table.clear(log) table.clear(vfx) idle(1.4) local on1 = 0 for _, h in log do on1 += h.b == one and h.d == 1 and 1 or 0 end ck(string.format("A%d R lightning %d, on the block just passed %d", l, #kinds("awbolt"), on1), l == 6 and #kinds("awbolt") >= 4 and on1 == #kinds("awbolt") or l < 6 and #kinds("awbolt") == 0 and on1 == 0)
			if l == 6 then one.destroyed = true table.clear(log) idle(0.4) ck("A6 that one is gone: the next to it is struck, " .. (log[1] and math.floor(math.sqrt((log[1].b.x - one.x) ^ 2 + (log[1].b.z - one.z) ^ 2) * 10) / 10 or "-") .. " away", log[1] and log[1].b ~= one and near(log[1].b.z, one.z, 5.1)) end
			idle(4) ck("A" .. l .. " R is over", ball.homingUntil == nil and ball.homingBolt == nil)
		end
	elseif part == "ShadowSovereign" then
		for l, w in { [0] = { 6, 3, 7, 8, 8 }, [2] = { 6.5, 4, 7, 8, 8 }, [4] = { 6.5, 4, 8, 10, 8 }, [6] = { 6.5, 4, 8, 10, 10 } } do
			be(part, l) cast("Q", 0.3) local s = e.powers["shadowstep" .. p.UserId] local left = s.untilT - now() idle(4.6) ck(string.format("A%d Q %.2f s, shadows %d", l, left, #s.shadows), near(left, w[1] - 0.25, 0.25) and #s.shadows == w[5])
			cast("E", 0.3) local n, till = 0, 0 for _, x in e.powers._walkers do n += 1 till = x.untilT - now() end ck(string.format("A%d E soldiers %d for %.2f s", l, n, till), n == w[2] and near(till, w[3] - 0.25, 0.25))
			extra = clear local sk = cast("E", 4.4) extra = nil ck(string.format("A%d E at the boss: blows %d, shadows go up %d", l, #bossLog, #kinds("awshade")), #bossLog > w[2] and near(bossLog[1], 12 * (sk.Power or 1) * m(part, l) * sm, 1) and #kinds("awshade") == (l == 6 and 4 or 0))
			extra = function() clear() e:CreateBlock("Stall", 0, -24) end sk = cast("R", 2.8) extra = nil local n2 = 0 for _, h in log do n2 += h.d == 2 and 1 or 0 end local full = sk.BossDamage * m(part, l) * sm
			ck(string.format("A%d R blows %d, boss %d of %.1f, shadows %d hurt the block %d times", l, #bossLog, sum(bossLog), full, #kinds("awshade"), n2), #bossLog == w[4] and near(sum(bossLog), full, 0.51) and #kinds("awshade") == (l == 6 and 10 or 0) and (l == 6 and n2 >= 4 or l < 6 and (n2 == 0 or m(part, l) < 1)))
		end
	elseif part == "GoldenDancer" then
		for l, w in { [0] = { 7, 1.3, 8, 1.5, 5 }, [2] = { 8, 1.4, 8, 1.5, 5 }, [4] = { 8, 1.4, 9, 2, 5 }, [6] = { 8, 1.4, 9, 2, 5.5 } } do
			be(part, l) extra = function() clear() e:CreateBlock("Stall", 28, 20.5) end cast("Q", 0.4) extra = nil ck("A" .. l .. " Q r " .. kinds("arc")[1].Radius .. ", a block 7.5 away hit " .. #log, kinds("arc")[1].Radius == w[1] and #log == (l >= 2 and 1 or 0))
			local sk = cast("E", 0.4) local d = kinds("speedbuff")[1] ck(string.format("A%d E team x%.1f for %d s, boss %d", l, d.Mult, d.Duration, sum(bossLog)), d.Mult == w[2] and d.Duration == w[3] and near(sum(bossLog), 55 * (sk.Power or 1) * m(part, l) * sm, 1))
			extra = function() clear() e:CreateBlock("Stall", 20, 22) end sk = cast("R", 0.3) extra = nil for _ = 1, 30 do if #kinds("lighttrail") > 0 then break end ball.x, ball.z = 12, 28 task.wait() end local left, hold = ball.transformUntil - now(), kinds("lighttrail")[1].Hold idle(2.5) local n2 = 0 for _, h in log do n2 += h.d == 2 and 1 or 0 end
			ck(string.format("A%d R %.2f s, trail stays %.1f, boss %d, mirrored %d, hits for 2: %d of %d", l, left, hold, sum(bossLog), #kinds("awlight"), n2, #log), near(left, w[5] - 0.25, 0.25) and hold == w[4] and near(sum(bossLog), sk.BossDamage * m(part, l) * sm, 1) and #kinds("awlight") == (l == 6 and #kinds("lighttrail") or 0) and (l == 6 and n2 == #kinds("awlight") or n2 == 0) and #log == n2)
		end
	elseif part == "other" then
		-- every hero, every key, once: nothing may break
		local n = 0
		for id, h in G.HeroById do for key in h.Skills do if h.Skills[key].Behavior or h.Skills[key].Id then be(id, A.IsReleased(id) and 6 or 0) cast(key, 0.35, true) n += 1 end end end
		ck(n .. " skills cast", e.running)
	elseif part == "fusion" then
		e.DamageBlock, e.FireMatch = nil, nil
		local pick, want = F.Pick, nil
		F.Pick = function(ids) return pick(want or ids) end
		for _, l in { 0, 6 } do
			for _, w in { { "SnowMaiden", "OrangeReaper" }, { "SnowMaiden", "FlameChef" } } do
				ballIn() table.clear(bossLog) st.awakenLevel = l want = w
				local base = 0 for _, h in pick(w).Hits do base += h.Boss end
				e.fusion:Play({ p, p }, 1) local got, t = nil, os.clock() local aim = math.floor(base * A.FusionBonus(l, l) + 0.5)
				while os.clock() - t < 7 and not got do task.wait() if table.find(bossLog, aim) then got = aim end end
				ck("A" .. l .. " duo " .. w[1] .. "+" .. w[2] .. " " .. base .. " -> " .. tostring(got), got ~= nil) task.wait(1.5)
			end
		end
		want = nil ballIn() table.clear(bossLog) st.awakenLevel = 6 be("FlameChef", 6) e.fusion:Play({ p }, 1) task.wait(3.5) local t = 0 for _, a in bossLog do t += a end
		local solo = 0 for _, h in pick({ "FlameChef" }).Hits do solo += h.Boss end ck("solo F " .. solo .. ", A6 total seen " .. t .. " [" .. table.concat(bossLog, ",") .. "]", t >= solo and bossLog[1] == math.floor(pick({ "FlameChef" }).Hits[1].Boss))
		F.Pick = pick
	end
	e.callbacks.onBossDamaged, e.DamageBlock, e.FireMatch = hurt, nil, nil
	ck("still running", e.running)
end
b.OnInvoke = function(what)
	out = {}
	if engine then _G.AwStates = engine.playerStates end
	local ok, err = xpcall(function() if what == "data" then data() else match(what) end end, debug.traceback)
	if engine then engine.playerStates = _G.AwStates end
	ck("no error " .. (ok and "" or tostring(err)), ok)
	return table.concat(out, "\n")
end
