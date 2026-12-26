-- ของขวัญผู้เล่นใหม่: ทดสอบบนสำเนาของ PlayerDataManager กับผู้เล่นและสโตร์จำลอง ไม่แตะเซฟจริง
local V, RS = game.ServerScriptService.Server, game.ReplicatedStorage
local G, SC, SG = require(RS.Shared.GameConfig), require(RS.Shared.ShopConfig), require(RS.Shared.StarterGift)
local Http = game.HttpService
local out = {}
local function ck(n, c, why) table.insert(out, (c and "ok   " or "FAIL ") .. n .. (why == nil and "" or "  [" .. tostring(why) .. "]")) end
local env = { disk = {}, players = {}, owns = {}, sub = {}, policy = {}, says = {}, down = {}, writes = 0, day = "2027-01-05" }
_G.Mon = env
env.store = {}
function env.store:UpdateAsync(k, fn)
	if env.down[k] then error("store is down") end
	local old = env.disk[k] and Http:JSONDecode(env.disk[k]) or nil
	local v = fn(old) if v ~= nil then env.disk[k] = Http:JSONEncode(v) env.writes += 1 end return v
end
env.onAdd = function(f) env.add = f end env.onPass = function(f) env.pass = f end env.onLeave = function(f) env.leave = f end
local src = V:FindFirstChild("MonPDM")
local second = src:Clone() second.Name = "MonPDM2" second.Parent = V -- เซิร์ฟเวอร์เครื่องที่สอง
local D = require(src) D.Init() local A = { add = env.add, leave = env.leave, D = D }
local D2 = require(second) D2.Init() local B = { add = env.add, leave = env.leave, D = D2 }
local id = 930000
local function join(save, opt)
	opt = opt or {} id += 1 local uid = opt.uid or id
	if save then env.disk["Player_" .. uid] = Http:JSONEncode(save) end
	if opt.policy == nil then env.policy[uid] = false else env.policy[uid] = opt.policy end
	env.sub[uid] = opt.sub
	local at = {} local p = { UserId = uid, Name = "S" .. uid, Parent = game.Players, at = at }
	function p:SetAttribute(k, v) at[k] = v end function p:GetAttribute(k) return at[k] end
	env.players[uid] = p; (opt.server or A).add(p) if not opt.fast then task.wait(0.1) end return p
end
local function disk(p) local s = env.disk["Player_" .. p.UserId] return s and Http:JSONDecode(s) end
local function rank(r) return G.RarityRank[r] end
local function many(n, f) local done, ok = 0, {} for i = 1, n do task.spawn(function() local r = f(i) if r.Success then table.insert(ok, r) end done += 1 end) end while done < n do task.wait() end return ok end

------------------------------------------------------------------ โอกาส
local event = G.BannerById.Event.Featured
do
	local sum, bad = 0, {} for _, o in SG.Odds do sum += o.Chance if rank(o.Hero.Rarity) < 4 or o.Hero.Id == event or o.Hero.Premium or o.Hero.Id == "HauntedSwordsman" then table.insert(bad, o.Hero.Id) end end
	ck(`pool of {#SG.Odds}, sums to 100%, no {event}, no premium`, math.abs(sum - 100) < 1e-9 and #bad == 0, table.concat(bad, " "))
	local N, tier, by = 200000, {}, {} for i = 1, N do local h = SG.Roll(math.random) tier[h.Rarity] = (tier[h.Rarity] or 0) + 1 by[h.Id] = (by[h.Id] or 0) + 1 if i % 20000 == 0 then task.wait() end end
	local want, fine, say = { Legendary = 2.2 / 3 * 100, Mythic = 0.65 / 3 * 100, Prism = 0.15 / 3 * 100 }, true, {}
	for r, w in want do local got = (tier[r] or 0) / N * 100 fine = fine and math.abs(got - w) < 0.5 table.insert(say, string.format("%s %.2f%% (%.2f%%)", r, got, w)) end
	ck(`{N} rolls: rarities as 2.2 : 0.65 : 0.15`, fine, table.concat(say, ", "))
	local even = true for _, o in SG.Odds do even = even and math.abs((by[o.Hero.Id] or 0) / N * 100 - o.Chance) < 0.4 end
	ck("uniform inside each rarity, nobody outside the pool", even and by[event] == nil and by.HauntedSwordsman == nil)
	ck("roll edges stay inside", SG.Roll(function() return 0 end) ~= nil and SG.Roll(function() return 1 - 1e-16 end) ~= nil)
end

------------------------------------------------------------------ ผู้เล่นใหม่
do
	local p = join(nil) local v = D.GetProfile(p)
	ck("fresh profile: flag, one pending pull, 10 tickets, on disk", v.StarterGiftV1 and v.StarterPull and v.GiftTickets == 10 and v.FirstFree and disk(p).StarterGiftV1 == true and disk(p).StarterPull == true and disk(p).GiftTickets == 10, `{v.GiftTickets}`)
	ck("nothing was added silently", #v.UnlockedHeroes == 0 and v.EquippedHero == "" and v.Coins == 250 and #env.says == 0)
	A.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId }) v = D.GetProfile(p)
	ck("rejoin before pulling: still pending, still 10", v.StarterPull and v.GiftTickets == 10)
	local got = many(30, function() return D.ClaimStarterPull(p) end)
	local r = got[1]
	ck("30 parallel claims: exactly one pull", #got == 1 and #D.GetProfile(p).UnlockedHeroes == 1, #got)
	ck("Legendary+, free, equipped, pity untouched, tickets untouched", rank(r.Rarity) >= 4 and r.StarterPull and r.Coins == 250 and r.Profile.EquippedHero == r.HeroId and (r.Profile.Pity.Standard or 0) == 0 and r.Profile.GiftTickets == 10 and r.Profile.FirstFree == false, r.HeroId)
	local more = 0 for i = 1, 6 do task.wait(1.05) if D.ClaimStarterPull(p).Success then more += 1 end end
	ck("6 more claims at an allowed pace: none", more == 0, more)
	A.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId }) v = D.GetProfile(p)
	ck("rejoin after pulling: no new gift", v.StarterPull == false and v.GiftTickets == 10 and #v.UnlockedHeroes == 1 and D.ClaimStarterPull(p).Success == false)
end
do -- การสุ่มตัวแรกผ่าน RollHero แบบเดิม
	local a, bad = 0, 0 for i = 1, 400 do local p = join(nil, { fast = true }) local r = D.RollHero(p, i % 2 == 0 and "Event" or "Standard", 1) if r.Success and r.StarterPull and rank(r.Rarity) >= 4 and r.HeroId ~= event and r.HeroId ~= "HauntedSwordsman" and r.Profile.StarterPull == false and r.Coins == 250 then a += 1 else bad += 1 end end
	ck("400 brand-new players press the old free summon on either banner: always the gift", a == 400, `{a} ok {bad} bad`)
	local p = join(nil) local got = many(20, function(i) return i % 2 == 0 and D.ClaimStarterPull(p) or D.RollHero(p, "Standard", 1) end)
	local gifts = 0 for _, r in got do if r.StarterPull then gifts += 1 end end
	ck("both remotes at once: one gift pull", gifts == 1 and D.GetProfile(p).GiftTickets == 10 - (#got - 1), `{#got} answers, {gifts} gift`)
end
do -- แจกแจงผลจริงจากเซิร์ฟเวอร์
	local N, tier, wrong, n = 3000, {}, 0, 0
	for i = 1, N do local r = D.ClaimStarterPull(join(nil, { fast = true })) if r.Success then n += 1 tier[r.Rarity] = (tier[r.Rarity] or 0) + 1 if rank(r.Rarity) < 4 or r.HeroId == event or r.HeroId == "HauntedSwordsman" then wrong += 1 end end if i % 100 == 0 then task.wait() end end
	ck(`{N} fresh accounts through ClaimStarterPull: all Legendary+`, n == N and wrong == 0, string.format("Legendary %.1f%%, Mythic %.1f%%, Prism %.1f%%", (tier.Legendary or 0) / n * 100, (tier.Mythic or 0) / n * 100, (tier.Prism or 0) / n * 100))
end

------------------------------------------------------------------ เซฟเดิม
do
	local old = { Coins = 4321, UnlockedStyles = { "SpiralOrb", "MagmaCoreOrb" }, EquippedStyle = "MagmaCoreOrb", UnlockedHeroes = { "FlameChef", "TriplePirate", "HauntedSwordsman" }, EquippedHero = "TriplePirate", Pity = { Standard = 17, Event = 63 },
		Audio = { Music = 0.25 }, Best = { Solo = 900, Team = 1200 }, Cleared = 2, Awaken = { FlameChef = 3 }, Dupes = { FlameChef = 2 }, Shards = 5, ShardTier = 4, Receipts = { "r1", "r2" }, StarterPackBought = true, FirstCoinBonusUsed = true, PaidCoins = 1000,
		VipDay = "2027-01-04", HeroTickets = 2, HeroTicketDay = "2027-01-04", BannerTarget = { Legendary = "TriplePirate" }, TargetGuaranteed = { Legendary = true }, AwakenVersion = 1 }
	local p = join(old) local d, lost = disk(p), {}
	for k, v in old do if Http:JSONEncode(d[k]) ~= Http:JSONEncode(v) and not (type(v) == "table" and (function() for a, b in v do if d[k][a] ~= b then return false end end return true end)()) then table.insert(lost, k) end end
	ck("existing save: every old field unchanged after the gift", #lost == 0, table.concat(lost, " "))
	ck("and it got the gift", d.StarterGiftV1 and d.StarterPull and d.GiftTickets == 10)
	local r = D.ClaimStarterPull(p) local v = r.Profile
	ck("gift pull: pity, target guarantee, coins, pass tickets, equipped hero stay", r.Success and rank(r.Rarity) >= 4 and v.Pity.Standard == 17 and v.Pity.Event == 63 and v.TargetGuaranteed.Legendary == true and v.Coins == 4321 and v.HeroTickets == 2 and v.EquippedHero == "TriplePirate", `{r.HeroId}`)
	for i = 1, 3 do A.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId }) end v = D.GetProfile(p)
	ck("three rejoins: nothing again", v.GiftTickets == 10 and v.StarterPull == false and v.Coins == 4321)
	-- ตัวซ้ำ
	local all = {} for _, h in G.Heroes do table.insert(all, h.Id) end
	local q = join({ Coins = 10, UnlockedHeroes = all }) r = D.ClaimStarterPull(q)
	ck("duplicate: one copy, like any summon", r.Success and r.IsDuplicate and r.DupeAdded == 1 and r.Profile.Dupes[r.HeroId] == 1 and r.Coins == 10)
	local w = join({ Coins = 0, UnlockedHeroes = { "FlameChef" }, StarterGiftV1 = "yes", StarterPull = true, GiftTickets = -4 }) v = D.GetProfile(w)
	ck("junk in the new fields is cleaned", v.StarterGiftV1 == true and v.GiftTickets == 10)
end

------------------------------------------------------------------ ตั๋วฟรี 10 ใบ
local STD = G.BannerById.Standard
do
	local p = join({ Coins = 0, UnlockedHeroes = { "FlameChef" }, HeroTickets = 1 }, { policy = true }) task.wait(0.1)
	ck("restricted player", p.at.PaidRandomRestricted == true)
	local good, pity = 0, 0
	for i = 1, 10 do task.wait(0.42) local r = D.RollHero(p, "Standard", 1) pity = r.Success and rank(r.Rarity) >= 4 and 0 or pity + 1
		if r.Success and r.UsedGiftTicket and not r.UsedTicket and r.Profile.GiftTickets == 10 - i and r.Profile.Pity.Standard == pity and r.Coins == 0 then good += 1 end end
	ck("restricted: 10 tickets pay 10 summons, count down, move pity by one each", good == 10, good) task.wait(0.5)
	local r = D.RollHero(p, "Standard", 1) local v = D.GetProfile(p)
	ck("the 11th needs coins, the pass ticket stays locked for them, the gift pull still waits", r.Success == false and v.HeroTickets == 1 and v.StarterPull == true and v.GiftTickets == 0)
	A.leave(p) task.wait(0.1) p = join(nil, { uid = p.UserId, policy = true }) ck("used tickets stay used after a rejoin", D.GetProfile(p).GiftTickets == 0)
	local u = join({ Coins = 0, UnlockedHeroes = { "FlameChef" } }, { policy = "down" }) r = D.RollHero(u, "Standard", 1) ck("policy not known yet: gift tickets work", r.Success and r.UsedGiftTicket)
end
do
	local p = join({ Coins = 5000, UnlockedHeroes = { "FlameChef" }, HeroTickets = 1, Pity = { Standard = STD.Pity - 1 } })
	local e = D.RollHero(p, "Event", 1) ck("Event banner: the pass ticket pays, gift tickets stay", e.Success and e.UsedTicket and not e.UsedGiftTicket and e.Profile.GiftTickets == 10 and e.Profile.HeroTickets == 0)
	task.wait(0.5) e = D.RollHero(p, "Event", 1) ck("Event banner without pass ticket: coins", e.Success and e.Profile.Coins == 5000 - 150 + e.Refund and e.Profile.GiftTickets == 10) local c = e.Coins
	task.wait(0.5) e = D.RollHero(p, "Standard", 1) ck("ticket at full pity gives the guarantee and resets it", e.UsedGiftTicket and rank(e.Rarity) >= 4 and e.Profile.Pity.Standard == 0 and e.Coins == c + e.Refund, e.Rarity)
	task.wait(0.5) local t = D.RollHero(p, "Standard", 10) ck("x10: 1500 coins, no gift ticket", t.Success and t.Coins == e.Coins - 1500 + t.Refund and t.Profile.GiftTickets == 9)
	task.wait(1) local before = D.GetProfile(p) local got = many(40, function() return D.RollHero(p, "Standard", 1) end) local v = D.GetProfile(p)
	ck("40 parallel presses: tickets used = summons given, coins still", before.GiftTickets - v.GiftTickets == #got and #got <= 3, `{#got}`)
end
do -- เหรียญกับตั๋วพาสหลังตั๋วฟรีหมด = เหมือนก่อนอัปเดต
	local p = join({ Coins = 1000, UnlockedHeroes = { "FlameChef" }, HeroTickets = 1, StarterGiftV1 = true })
	local a = D.RollHero(p, "Standard", 1) task.wait(0.5) local b = D.RollHero(p, "Standard", 1)
	ck("no gift left: pass ticket first, then 150 coins", a.UsedTicket and not a.UsedGiftTicket and a.Profile.HeroTickets == 0 and not b.UsedTicket and b.Coins == a.Coins - 150 + b.Refund, `{a.Coins} {b.Coins}`)
	task.wait(0.5) ck("junk banner and count are refused", not D.RollHero(p, "Gift", 1).Success and not D.RollHero(p, "Standard", 2).Success)
end

------------------------------------------------------------------ เซฟโหลดไม่ได้ / ย้ายเซิร์ฟเวอร์
do
	local uid = 939001 env.disk["Player_" .. uid] = Http:JSONEncode({ Coins = 777, UnlockedHeroes = { "FlameChef" } }) env.down["Player_" .. uid] = true
	local keep = env.disk["Player_" .. uid] local p = join(nil, { uid = uid }) local v = D.GetProfile(p)
	ck("save could not be read: no gift, claim refused, disk untouched", v.StarterGiftV1 == false and v.StarterPull == false and v.GiftTickets == 0 and not D.ClaimStarterPull(p).Success and env.disk["Player_" .. uid] == keep)
	A.leave(p) task.wait(0.1) env.down["Player_" .. uid] = nil p = join(nil, { uid = uid }) v = D.GetProfile(p)
	ck("next join reads it: gift arrives, coins kept", v.StarterPull and v.GiftTickets == 10 and v.Coins == 777)
end
do
	local p = join({ Coins = 5, UnlockedHeroes = { "FlameChef" } }) local r = D.ClaimStarterPull(p) A.leave(p) -- ใช้แล้วย้ายทันที
	local q = join(nil, { uid = p.UserId, server = B }) local v = D2.GetProfile(q)
	ck("server hop right after the pull: not pending, not granted again", r.Success and v.StarterPull == false and v.GiftTickets == 10 and #v.UnlockedHeroes + (r.IsDuplicate and 1 or 0) == 2 and not D2.ClaimStarterPull(q).Success)
	local x = join({ Coins = 5, UnlockedHeroes = { "FlameChef" } }) D.Release(x) local no = D.ClaimStarterPull(x) -- ปล่อยเซฟแล้ว
	ck("while being moved to another server the pull is refused, and stays", no.Success == false and disk(x).StarterPull == true)
	local y = join(nil, { uid = x.UserId, server = B }) ck("and it can be used over there, once", D2.ClaimStarterPull(y).Success and not D2.ClaimStarterPull(y).Success)
end
local fails = 0 for _, l in out do if l:sub(1, 4) == "FAIL" then fails += 1 end end
table.insert(out, `STARTER GIFT {#out} checks, {fails} failed`)
return table.concat(out, "\n")
