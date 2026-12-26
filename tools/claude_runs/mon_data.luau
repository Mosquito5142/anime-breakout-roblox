-- Monetization final: money and target rules on copies of PlayerDataManager with pretend players and stores. No real save.
local V, RS = game.ServerScriptService.Server, game.ReplicatedStorage
local G, B, SC = require(RS.Shared.GameConfig), require(RS.Shared.BannerTarget), require(RS.Shared.ShopConfig)
local Http = game.HttpService
local out = {}
local function ck(n, c, why) table.insert(out, (c and "ok   " or "FAIL ") .. n .. ((c and why == nil) and "" or "  [" .. tostring(why) .. "]")) end
local env = { disk = {}, players = {}, owns = {}, sub = {}, policy = {}, says = {} }
_G.Mon = env
env.store = {}
function env.store:UpdateAsync(k, fn)
	local old = env.disk[k] and Http:JSONDecode(env.disk[k]) or nil
	local v = fn(old) if v ~= nil then env.disk[k] = Http:JSONEncode(v) end return v
end
env.nop = function() end
env.onAdd = function(f) env.add = f end env.onPass = function(f) env.pass = f end env.onLeave = function(f) env.leave = f end
env.day = "2027-01-05"
local D = require(V:FindFirstChild("MonPDM")) D.Init()
local id = 920000
local function join(save, opt)
	opt = opt or {} id += 1 local uid = opt.uid or id if save and save.StarterGiftV1 == nil then save.StarterGiftV1 = true end -- ของขวัญผู้เล่นใหม่เทสต์แยกใน cs_data.luau
	if save then env.disk["Player_" .. uid] = Http:JSONEncode(save) end
	env.policy[uid] = opt.policy
	if env.policy[uid] == nil then env.policy[uid] = false end
	for _, ps in opt.pass or {} do env.owns[uid .. "_" .. SC.PassById[ps].PassId] = true end
	env.sub[uid] = opt.sub
	local at = {} local p = { UserId = uid, Name = "M" .. uid, Parent = game.Players, at = at }
	function p:SetAttribute(k, v) at[k] = v end function p:GetAttribute(k) return at[k] end
	env.players[uid] = p env.add(p) task.wait(0.15) return p
end
local function disk(p) return Http:JSONDecode(env.disk["Player_" .. p.UserId]) end
local n = 0
local function buy(p, what, again) if not again then n += 1 end return D.ProcessReceipt({ ProductId = SC.ProductById[what].ProductId, PlayerId = p.UserId, PurchaseId = "mon" .. n }) end
local T = { Epic = B.Pool("Epic")[1].Id, Legendary = B.Pool("Legendary")[1].Id, Mythic = B.Pool("Mythic")[1].Id, Prism = B.Pool("Prism")[1].Id }

------------------------------------------------------------------ 1. target selector
local std, ev = G.BannerById.Standard, G.BannerById.Event
local eventHero, leak = ev.Featured, false
for _, o in std.Odds do leak = leak or o.Hero.Id == eventHero end
ck("event hero not in Standard, not a valid target", not leak and not B.IsValid(G.HeroById[eventHero].Rarity, eventHero), eventHero)
local sum1 = 0 for _, s in G.GachaPool.BallStyles do sum1 += s.DropRate or 0 end
ck("orb odds add up to 100%", math.abs(sum1 - 1) < 1e-9, sum1)
local bad = {}
for _, b in G.Banners do for _, forced in { false, true } do for _, g in { {}, { Epic = true, Legendary = true, Mythic = true, Prism = true } } do for _, t in { {}, T } do
	local s = 0 for _, o in B.Effective(b, t, g, forced) do s += o.Chance end
	if math.abs(s - 100) > 1e-9 then table.insert(bad, b.Id .. s) end
end end end end
ck("shown odds add up to 100% in all 16 situations", #bad == 0, #bad > 0 and table.concat(bad, " ") or nil)
-- the real draw against the printed odds: same distribution, one long run without the guarantee counter
local rng = Random.new(7) local rnd = function() return rng:NextNumber() end
for _, rarity in B.RARITIES do
	local pool, hits, runMiss, twice, N = B.Pool(rarity), 0, 0, 0, 40000
	local g, others = {}, {}
	for i = 1, N do
		local h = B.Resolve(pool[rng:NextInteger(1, #pool)], T, g, rnd)
		if h.Id == T[rarity] then hits += 1 runMiss = 0 else runMiss += 1 others[h.Id] = (others[h.Id] or 0) + 1 if runMiss > 1 then twice += 1 end end
		if (g[rarity] == true) ~= (runMiss == 1) then twice += 1 end
	end
	local want = #pool == 1 and 1 or 2 / 3
	local spread = true for _, h in pool do if h.Id ~= T[rarity] then spread = spread and math.abs((others[h.Id] or 0) / N - (1 - want) / (#pool - 1)) < 0.01 end end
	ck(`{rarity}: target {string.format("%.4f", hits / N)} of draws (theory {string.format("%.4f", want)}), never missed twice, rest even`, math.abs(hits / N - want) < 0.01 and twice == 0 and spread)
end
do -- first miss is 50%
	local miss, N = 0, 40000 for i = 1, N do local g = {} B.Resolve(B.Pool("Legendary")[2], T, g, rnd) if g.Legendary then miss += 1 end end
	ck("a fresh 50/50 misses half the time", math.abs(miss / N - 0.5) < 0.01, miss / N)
end
do -- each rarity on its own, transfer, untouched when no target
	local g = { Epic = true, Legendary = true }
	local e = B.Resolve(B.Pool("Epic")[3], T, g, rnd)
	ck("guaranteed Epic gives the target and only clears Epic", e.Id == T.Epic and g.Epic == nil and g.Legendary == true)
	local other = B.Pool("Legendary")[3].Id
	ck("guarantee moves to a new target at once", B.Resolve(B.Pool("Legendary")[2], { Legendary = other }, g, rnd).Id == other and g.Legendary == nil)
	local g2 = { Mythic = true } local r = B.Resolve(B.Pool("Mythic")[2], {}, g2, rnd)
	ck("no target: the drawn hero stays, the guarantee waits", r == B.Pool("Mythic")[2] and g2.Mythic == true)
	ck("Common and Rare are never touched", B.Resolve(G.HeroById.FlameChef, { Common = "PinkBrawler" }, {}, rnd).Id == "FlameChef")
end
do -- through the server's own summon: the Legendary+ counter
	local prof = { Pity = { Standard = 0 }, BannerTarget = T, TargetGuaranteed = {} }
	local wrong, longest, epics, seen = 0, 0, 0, {} local last = 0
	for i = 1, 60000 do
		local before = prof.Pity.Standard local h = D._Summon(prof, std, rnd) local rank = G.RarityRank[h.Rarity]
		seen[h.Rarity] = (seen[h.Rarity] or 0) + 1
		if rank >= 4 then longest = math.max(longest, i - last) last = i if prof.Pity.Standard ~= 0 then wrong += 1 end
		else if h.Rarity == "Epic" then epics += 1 end if prof.Pity.Standard ~= before + 1 then wrong += 1 end end
	end
	ck(`60000 summons: {epics} Epics never reset the counter, Legendary+ at the latest after {longest}`, wrong == 0 and longest <= std.Pity, wrong)
	local wrongEvent = 0 local pe = { Pity = {}, BannerTarget = T, TargetGuaranteed = { Epic = true } }
	for i = 1, 3000 do D._Summon(pe, ev, rnd) end
	ck("the event banner ignores targets", pe.TargetGuaranteed.Epic == true)
end
do -- the remote's function
	local p = join({ Coins = 5000, Pity = { Standard = 33 }, TargetGuaranteed = { Legendary = true }, UnlockedHeroes = { "FlameChef" }, BannerTarget = { Prism = eventHero, Epic = "FlameChef" } })
	local v = D.GetProfile(p)
	ck("save with an event hero or a wrong rarity as target is cleaned", next(v.BannerTarget) == nil and v.TargetGuaranteed.Legendary == true)
	local a = D.SetBannerTarget(p, "Legendary", T.Legendary) local b = D.SetBannerTarget(p, "Legendary", B.Pool("Legendary")[2].Id)
	ck("setting and changing keeps counter and guarantee", a.Success and b.Success and b.Profile.Pity.Standard == 33 and b.Profile.TargetGuaranteed.Legendary == true and b.Profile.BannerTarget.Legendary == B.Pool("Legendary")[2].Id)
	local refused = true
	for _, c in { { "Prism", eventHero }, { "Epic", T.Legendary }, { "Common", "FlameChef" }, { "Nope", "x" }, { 5, {} }, { nil, nil }, { "Epic", string.rep("x", 5000) }, { "__index", "Epic" }, { "Epic", 0 / 0 } } do
		task.wait(0.35) refused = refused and D.SetBannerTarget(p, c[1], c[2]).Success == false
	end
	ck("event hero, wrong rarity and junk are refused", refused)
	local busy = 0 for i = 1, 20 do if D.SetBannerTarget(p, "Epic", T.Epic).Busy then busy += 1 end end
	ck("rate limited", busy >= 12, busy)
end

------------------------------------------------------------------ 2. purchases
do
	local p = join({ Coins = 100, UnlockedHeroes = { "FlameChef" } })
	ck("first bonus still open", p.at.FirstCoinBonusUsed == false)
	local r = buy(p, "Coins2") local c1 = D.GetProfile(p).Coins buy(p, "Coins2", true) local c1b = D.GetProfile(p).Coins
	buy(p, "Coins1") local c2 = D.GetProfile(p).Coins
	ck("first pack doubled, same receipt twice pays once, second pack normal", r == Enum.ProductPurchaseDecision.PurchaseGranted and c1 == 3400 and c1b == 3400 and c2 == 4150 and p.at.FirstCoinBonusUsed == true and disk(p).FirstCoinBonusUsed == true, `{c1} {c1b} {c2}`)
	env.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId }) buy(p, "Coins1")
	ck("bonus stays used after a rejoin", D.GetProfile(p).Coins == 4900 and p.at.FirstCoinBonusUsed == true, D.GetProfile(p).Coins)
	local s = join({ Coins = 0 }) local had = 1 -- the starter orb
	buy(s, "StarterPack") local d1 = disk(s) local got = G.GachaPool.ById[d1.UnlockedStyles[#d1.UnlockedStyles]]
	ck("starter pack: 1500 coins and one Rare or Epic orb style", d1.Coins == 1500 and #d1.UnlockedStyles == had + 1 and SC.STARTER_BONUS_RARITIES[got.Rarity] and s.at.StarterPackBought == true, `{d1.Coins} {got.Name}`)
	ck("starter pack does not use up the first coin bonus", s.at.FirstCoinBonusUsed == false)
	buy(s, "StarterPack") local d2 = disk(s)
	ck("second starter pack: exactly 1500 coins", d2.Coins == 3000 and #d2.UnlockedStyles == #d1.UnlockedStyles, d2.Coins)
	local all = {} for _, st in G.GachaPool.BallStyles do table.insert(all, st.Id) end
	local f = join({ Coins = 0, UnlockedStyles = all }) buy(f, "StarterPack")
	ck("all styles owned: 1650 coins", disk(f).Coins == 1650, disk(f).Coins)
end

------------------------------------------------------------------ 3. daily gifts, tickets, automatic summon
do
	local p = join({ Coins = 0, UnlockedHeroes = { "FlameChef" }, VipDay = "2027-01-04", HeroTicketDay = "2027-01-04" }, { pass = { "VIP" }, sub = true }) task.wait(0.2)
	local v = D.GetProfile(p)
	ck("VIP +100 and one ticket on arrival", v.Coins == 100 and v.HeroTickets == 1 and p.at.Pass_VIP == true and p.at.Sub_MonthlyHeroPass == true, `{v.Coins} {v.HeroTickets}`)
	env.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId, pass = { "VIP" }, sub = true }) task.wait(0.2) v = D.GetProfile(p)
	ck("same day again: nothing more", v.Coins == 100 and v.HeroTickets == 1, `{v.Coins} {v.HeroTickets}`)
	local r = D.RollHero(p, "Standard", 1)
	ck("ticket pays for one summon", r.Success and r.UsedTicket == true and r.Coins == 100 and r.Profile.HeroTickets == 0, r.Coins)
	task.wait(0.5) ck("no ticket left: 150 coins needed", D.RollHero(p, "Standard", 1).Success == false)
	env.day = "2027-01-06" env.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId, pass = { "VIP" }, sub = true }) task.wait(0.2) v = D.GetProfile(p)
	ck("next UTC day pays again", v.Coins == 200 and v.HeroTickets == 1, `{v.Coins} {v.HeroTickets}`)
	env.day = "2027-01-03" env.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId, pass = { "VIP" }, sub = true }) task.wait(0.2)
	ck("a clock set back pays nothing", D.GetProfile(p).Coins == 200) env.day = "2027-01-06"
	local q = join({ Coins = 9000, UnlockedHeroes = { "FlameChef" }, HeroTickets = 1 }) local t10 = D.RollHero(q, "Standard", 10)
	ck("ten at once leave the ticket alone", t10.Success and t10.Profile.HeroTickets == 1)
	local plain = D.GetProfile(q) ck("no perks: no gifts, no tags", plain.VipDay == "" and q.at.Pass_VIP == nil and q.at.Sub_MonthlyHeroPass == false)
	task.wait(0.5) local a = D.RollHero(q, "Standard", 1, true) q.at.Pass_AutoSummon = true task.wait(0.5) local a2 = D.RollGacha(q, 1, true)
	ck("automatic summon refused without the pass, also with a faked attribute", a.NeedPass == true and a2.NeedPass == true and D.GetProfile(q).Coins == t10.Coins)
	local w = join({ Coins = 9000, UnlockedHeroes = { "FlameChef" } }, { pass = { "AutoSummon" } }) task.wait(0.2)
	ck("and works with it", D.RollHero(w, "Standard", 1, true).Success == true)
end

------------------------------------------------------------------ 4. policy
do
	local p = join({ Coins = 300, UnlockedHeroes = { "FlameChef" }, HeroTickets = 1, HeroTicketDay = "" }, { policy = true, sub = true }) task.wait(0.2)
	ck("restricted: attribute set, no new ticket", p.at.PaidRandomRestricted == true and D.GetProfile(p).HeroTickets == 1)
	local r = D.RollHero(p, "Standard", 1)
	ck("restricted: earned coins summon normally, the ticket is not used", r.Success and r.UsedTicket == false and r.Profile.HeroTickets == 1 and r.Coins == 150 + r.Refund, r.Coins)
	buy(p, "Coins1") task.wait(0.5) local before = D.GetProfile(p)
	local ok1 = D.RollHero(p, "Standard", 1) task.wait(0.5) local no = D.RollHero(p, "Standard", 1) task.wait(0.5) local no2 = D.RollGacha(p, 1)
	ck("restricted: bought coins cannot be gambled", before.PaidCoins == 1500 and ok1.Success and no.Success == false and no.Region == true and no2.Region == true, `{before.PaidCoins} {no.Coins}`)
	do -- VIP: the same match pays 10% more only where it is allowed; elsewhere only the tag is left
		local yes = join({ Coins = 0, UnlockedHeroes = { "FlameChef" }, VipDay = "2027-01-04" }, { pass = { "VIP" } })
		local nope = join({ Coins = 0, UnlockedHeroes = { "FlameChef" }, VipDay = "2027-01-04" }, { pass = { "VIP" }, policy = true }) task.wait(0.2)
		ck("VIP daily coins: 100 allowed, 0 restricted, both keep the tag", D.GetProfile(yes).Coins == 100 and D.GetProfile(nope).Coins == 0 and nope.at.Pass_VIP == true, `{D.GetProfile(yes).Coins} {D.GetProfile(nope).Coins}`)
		local my, mn = D.FinishMatch(yes, 20, {}), D.FinishMatch(nope, 20, {})
		ck("VIP match bonus: 22 allowed, 20 restricted", my.Coins == 22 and mn.Coins == 20, `{my.Coins} {mn.Coins}`)
	end
	local u = join({ Coins = 1000, UnlockedHeroes = { "FlameChef" } }, { policy = "down" })
	ck("no answer yet: nothing is told", u.at.PaidRandomRestricted == nil) task.wait(6.5)
	ck("no answer after three tries: treated as restricted", u.at.PaidRandomRestricted == true)
	local f = join({ Coins = 1000, UnlockedHeroes = { "FlameChef" } }) ck("allowed player", f.at.PaidRandomRestricted == false)
	buy(f, "Coins1") task.wait(0.1) local x = D.RollHero(f, "Standard", 10)
	ck("allowed: bought coins are spent first", x.Success and x.Profile.PaidCoins == 0, x.Profile and x.Profile.PaidCoins)
end
ck("BallTrailPack is gone", SC.PassById.BallTrailPack == nil and #SC.GamePasses == 4)
local fails = 0 for _, l in out do if l:sub(1, 4) == "FAIL" then fails += 1 end end
table.insert(out, `DATA {#out} checks, {fails} failed`)
return table.concat(out, "\n")
