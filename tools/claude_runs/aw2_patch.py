"""Awakening round 2: one-time patch of the server/shared side (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def cut(s,a,b): # from a up to (not including) b
        i=s.t.index(a); j=s.t.index(b,i); s.t=s.t[:i]+s.t[j:]
    def w(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])

a=F('Shared/Awakening.luau')
a.r('Common = { 1, 1, 2, 2, 3, 3 }','Common = { 2, 2, 4, 4, 6, 6 }'); a.r('Rare = { 1, 1, 1, 2, 2, 3 }','Rare = { 2, 2, 2, 4, 4, 6 }')
a.r('Awakening.PREMIUM_ITEM_COST = 400\n','')
a.r('-- copies needed for A1 .. A6\n','-- copies needed for A1 .. A6. Copies (and shards) are the whole price: no coins, no Robux\n')
a.r('Awakening.FUSION_PER_LEVEL = 0.015\n','''Awakening.FUSION_PER_LEVEL = 0.015
-- TODO (บอส): สร้าง Developer Product ใน Roblox Creator Dashboard ("สำเนา Haunted Ring Swordsman +1") แล้วใส่ Product ID ที่นี่
Awakening.HAUNTED_COPY_PRODUCT_ID = 0
Awakening.HAUNTED_ID = "HauntedSwordsman" -- whose copy that product is
''')
a.r('Dupes: number, Items: number, Shards','Dupes: number, Shards')
a.r('Items and Shards: only what this hero may use.','Shards: only what this hero may use.')
a.r('	local items = hero.Premium and p.PremiumAwakenItems or 0\n',''); a.r('dupes + items + shards','dupes + shards'); a.r('Dupes = dupes, Items = items,','Dupes = dupes,')
a.r('export type Status =','''-- Copies from here all the way to A6.
function Awakening.CostToTop(rarity: string, currentLevel: number): number
	local n = 0
	for i = currentLevel + 1, Awakening.MAX_LEVEL do
		n += (Awakening.Costs[rarity] or {})[i] or 0
	end
	return n
end

export type Status =''')
a.w()

r=F('Shared/Remotes.luau'); r.r('	"BuyPremiumAwakenItem",\n',''); r.w()

p=F('Server/PlayerDataManager.luau')
p.r('local HttpService = game:GetService("HttpService")\n','local HttpService = game:GetService("HttpService")\nlocal MarketplaceService = game:GetService("MarketplaceService")\n')
p.r('	PremiumAwakenItems: number, -- each stands in for a copy of a premium hero\n','	Receipts: { string }, -- the last purchases already handed out, oldest first\n')
p.r('		PremiumAwakenItems = 0,\n','		Receipts = {},\n')
p.r('	profile.PremiumAwakenItems = readCount(raw.PremiumAwakenItems)\n','''	if type(raw.Receipts) == "table" then
		for _, id in ipairs(raw.Receipts) do
			if type(id) == "string" and #profile.Receipts < RECEIPTS_KEPT then
				table.insert(profile.Receipts, id)
			end
		end
	end
''')
p.r('		PremiumAwakenItems = profile.PremiumAwakenItems,\n','		Receipts = table.clone(profile.Receipts),\n')
p.r('	local view: any = cloneProfile(profile)\n','	local view: any = cloneProfile(profile)\n	view.Receipts = nil -- the server\'s own business\n')
p.r('conversions or purchases of one player\n','or conversions of one player\nlocal RECEIPTS_KEPT = 100\n')
p.r('two awakenings, or','two awakenings or')
# saving: say whether it was really written, and always write the newest state
p.r('-- Returns whether everything the player has is safely stored. `release`: they are leaving this server.\nlocal function saveProfile(userId: number, release: boolean?): boolean',
'-- Returns whether everything the player has is safely stored, and whether this call really wrote it. `release`: they are\n-- leaving this server.\nlocal function saveProfile(userId: number, release: boolean?): (boolean, boolean)')
p.r('		return true -- nothing here that may be written\n','		return true, false -- nothing here that may be written\n')
p.r('''	local payload: any = cloneProfile(profile)
	payload.Lock = not release and { Id = sessionId, At = os.time() } or nil
	dirtyFlags''','	dirtyFlags')
p.r('			return payload\n','''			-- read only now: of two saves on their way, the later one never brings back an older state
			local payload: any = cloneProfile(profile)
			payload.Lock = not release and { Id = sessionId, At = os.time() } or nil
			return payload
''')
p.r('tostring(err)))\n		return false\n','tostring(err)))\n		return false, false\n')
p.r('		released[userId] = true\n	end\n	return true\nend','		released[userId] = true\n	end\n	return true, not lost\nend')
p.r('	return saveProfile(player.UserId, true)\nend','	return (saveProfile(player.UserId, true))\nend')
# awakening
p.r('		-- copies first, then the premium item, then shards\n','		-- copies first, then shards. Nothing else pays for it\n')
p.r('		local items = hero.Premium and math.min(profile.PremiumAwakenItems, cost - copies) or 0\n		local shards = cost - copies - items\n','		local shards = cost - copies\n')
p.r('		profile.PremiumAwakenItems -= items\n',''); p.r('UsedItems = items, ','')
p.r('''		local have = profile.Dupes[heroId] or 0
		if n > have then''','''		if Awakening.IsReleased(heroId) and (profile.Awaken[heroId] or 0) < Awakening.MAX_LEVEL then
			return "ปลุกถึง A6 ก่อน ถึงจะแลกสำเนาเป็นเศษได้"
		elseif not Awakening.IsReleased(heroId) then
			return "ตัวละครนี้ยังปลุกพลังไม่ได้"
		end
		local have = profile.Dupes[heroId] or 0
		if n > have then''')
p.cut('function PlayerDataManager.BuyPremiumAwakenItem','function PlayerDataManager.Init()')
p.r('function PlayerDataManager.Init()\n','''------------------------------------------------------------------ the Robux copy of the premium hero
local NOT_YET, GRANTED = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted

local function giveHauntedCopy(player: Player, profile: PlayerProfile)
	local id = Awakening.HAUNTED_ID
	profile.Dupes[id] = (profile.Dupes[id] or 0) + 1
	dirtyFlags[player.UserId] = true
	player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1) -- the open page asks for the new profile
end

-- Roblox asks this for every purchase until it hears PurchaseGranted, also after a rejoin or on another server. The copy
-- and the receipt's id go into the save together, so a purchase that is already in there is never paid out again; and it
-- is only confirmed once that save is stored.
function PlayerDataManager.ProcessReceipt(receipt: any): Enum.ProductPurchaseDecision
	local product = Awakening.HAUNTED_COPY_PRODUCT_ID
	if product <= 0 or receipt.ProductId ~= product then
		return NOT_YET -- nothing we know how to hand out
	end
	local userId: number, purchase = receipt.PlayerId, tostring(receipt.PurchaseId)
	local player, profile = Players:GetPlayerByUserId(userId), profiles[userId]
	if not player or not profile or loading[userId] or readOnly[userId] or released[userId] then
		return NOT_YET -- no save to put it in: asked again when they come back
	end
	if not table.find(profile.Receipts, purchase) then
		table.insert(profile.Receipts, purchase)
		while #profile.Receipts > RECEIPTS_KEPT do
			table.remove(profile.Receipts, 1)
		end
		giveHauntedCopy(player, profile)
	end
	local _, stored = saveProfile(userId)
	return stored and GRANTED or NOT_YET
end

-- Studio only: the copy without the purchase, for trying the page out.
function PlayerDataManager._TestGrantCopy(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	giveHauntedCopy(player, profiles[player.UserId] or loadProfile(player))
	return true
end

function PlayerDataManager.Init()
''')
p.r('''	;(Remotes.BuyPremiumAwakenItem :: RemoteFunction).OnServerInvoke = function(player: Player)
		return PlayerDataManager.BuyPremiumAwakenItem(player)
	end
''','	MarketplaceService.ProcessReceipt = PlayerDataManager.ProcessReceipt -- the only place in the game that sets it\n')
p.w()

h=F('Shared/HeroPowers.luau')
h.r('HeroPowers.ModsOf = modsOf\n','''HeroPowers.ModsOf = modsOf
-- Tells the screens how awakened the caster is: Client/AwakeningFX adds the look of that level.
local function mark(e: any, pl: any, d: any): any
	local mods = modsOf(e, pl)
	if (mods.Level or 0) > 0 then
		local st = e.playerStates and pl and e.playerStates[pl]
		d.Awaken, d.AwakenHero = mods.Level, st and st.heroId or e.heroId
	end
	return d
end
HeroPowers.Mark = mark
''')
h.r('	emit(c.e, "Power", d)\nend\nlocal function world','	emit(c.e, "Power", mark(c.e, c.pl, d))\nend\nlocal function world')
h.r('emit(e, "SkillLaunch", { BallId = ball.id, Color = s.color, Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z), To = s.via and Vector3.new(e.arenaOrigin.X + s.via.x, BOSS.Y, e.arenaOrigin.Z + s.via.z) or BOSS })',
'emit(e, "SkillLaunch", mark(e, s.player, { BallId = ball.id, Color = s.color, Position = Vector3.new(e.arenaOrigin.X + ball.x, e.arenaOrigin.Y, e.arenaOrigin.Z + ball.z), To = s.via and Vector3.new(e.arenaOrigin.X + s.via.x, BOSS.Y, e.arenaOrigin.Z + s.via.z) or BOSS }))')
h.r('emit(e, "SkillStrike", { BallId = ball.id, Color = s.color, Position = at })','emit(e, "SkillStrike", mark(e, s.player, { BallId = ball.id, Color = s.color, Position = at }))')
h.w()

b=F('Server/BreakoutEngine.luau')
b.r('''	self:FireMatch(Remotes.VFXEvent, "TeamCast", {
''','''	self:FireMatch(Remotes.VFXEvent, "TeamCast", HeroPowers.Mark(self, player, {
''')
b.r('''		Seat = pState.seat,
		Name = skill.Name,
	})''','''		Seat = pState.seat,
		Name = skill.Name,
	}))''')
b.r('	self:FireMatch(cutsceneEvent, {\n		HeroId','	self:FireMatch(cutsceneEvent, HeroPowers.Mark(self, player, {\n		HeroId')
b.r('		Mimic = source ~= nil or nil,\n	})','		Mimic = source ~= nil or nil,\n	}))')
b.w()

s=F('Client/SkillPreview.luau')
s.r('PlayerName = "", UserId = 0, Mimic = mimic or nil,\n		}\n','PlayerName = "", UserId = 0, Mimic = mimic or nil,\n		}\n		HeroPowers.Mark(e, nil, current)\n')
s.w()

f=F('Client/FX.luau')
f.r('function FX.ImpactFrame(tint: Color3?)\n	-- one soft two-tone beat, never a strobe\n','-- `sharp`: 0 to 1, a harder one for an awakened hero\nfunction FX.ImpactFrame(tint: Color3?, sharp: number?)\n	-- one soft two-tone beat, never a strobe\n	local k = sharp or 0\n')
f.r('	CameraRig.Hit()\n','	CameraRig.Hit(1 + 0.9 * k)\n'); f.r('-1, 1.6, 0.02','-1, 1.6 + 0.7 * k, 0.02'); f.r('task.delay(0.09, ','task.delay(0.09 + 0.05 * k, ')
f.w()
