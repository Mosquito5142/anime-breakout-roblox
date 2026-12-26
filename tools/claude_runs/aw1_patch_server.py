import re,sys
class F:
    def __init__(s,p):
        s.p=p; t=open(p,encoding='utf-8',newline='').read(); s.cr='\r\n' in t; s.t=t.replace('\r\n','\n')
    def R(s,a,b,n=1):
        c=s.t.count(a); assert c==n,(s.p,c,a[:100]); s.t=s.t.replace(a,b)
    def save(s): open(s.p,'w',encoding='utf-8',newline='').write(s.t.replace('\n','\r\n') if s.cr else s.t)
if __name__=='__main__':
    e=F('src/Server/BreakoutEngine.luau')
    e.R('	heroId: string,\n','	heroId: string,\n	awakenLevel: number?, -- 0 .. 6, read from the save when the raid starts\n')
    e.R('	orbitLoop: any?,\n}','	orbitLoop: any?,\n	skillMult: number?, -- the awakening of whoever cast its form, for what the form does to the street\n	awWarp: any?, -- strikes once more when its form has run out, see HeroPowers.EndForm\n}')
    e.R('	ball.bladeDance = nil\n	ball.radius','	ball.bladeDance = nil\n	ball.skillMult, ball.awWarp = nil, nil\n	ball.radius')
    e.R('''		part:SetAttribute("Seat", ownerState.seat)
''','''		part:SetAttribute("Seat", ownerState.seat)
		if not isClone then
			part:SetAttribute("Awaken", ownerState.awakenLevel or 0)
		end
''')
    e.R('self:DamageBlock(other, 2, ball.lastHitBy, true)','self:DamageBlock(other, HeroPowers.Share(2, ball.skillMult or 1), ball.lastHitBy, true)')
    e.R('onBossDamaged(45, ball.lastHitBy, worldPos)','onBossDamaged(math.floor(45 * (ball.skillMult or 1) + 0.5), ball.lastHitBy, worldPos)')
    e.R('self:DamageBlock(block, 1, ball.lastHitBy, false)','self:DamageBlock(block, HeroPowers.Share(1, ball.skillMult or 1), ball.lastHitBy, false)')
    e.R('onBossDamaged(22, ball.lastHitBy, worldPos)','onBossDamaged(math.floor(22 * (ball.skillMult or 1) + 0.5), ball.lastHitBy, worldPos)')
    e.R('self:DamageBlock(block, 2, s.owner, true)','self:DamageBlock(block, HeroPowers.Share(2, s.mult or 1), s.owner, true)')
    e.R('now >= ball.transformUntil then\n			self:ClearBallTransform(ball)','now >= ball.transformUntil then\n			HeroPowers.EndForm(self, ball)')
    e.R('''									else
										self:ClearBallTransform(ball)''','''									else
										HeroPowers.EndForm(self, ball)''')
    e.R('''						if ball.transformHitsLeft <= 0 then
							self:ClearBallTransform(ball)''','''						if ball.transformHitsLeft <= 0 then
							HeroPowers.EndForm(self, ball)''')
    e.R('pierceDmg = pierceDmg * teamDmg +','pierceDmg = pierceDmg * teamDmg * HeroPowers.BallHitMult(self, ball) +')
    e.R('							dmg = dmg * teamDmg +','							dmg = dmg * teamDmg * HeroPowers.BallHitMult(self, ball) +')
    e.R('dmg *= teamDmg * FusionSpecials.GetBossDamageMult(self, false) * vulnMult','dmg *= teamDmg * FusionSpecials.GetBossDamageMult(self, false) * vulnMult * HeroPowers.BallHitMult(self, ball)')
    # a warp waiting for the form to end keeps the block damage guard
    e.save()
    m=F('src/Server/MatchManager.luau')
    m.R('		heroId = hero.Id,\n','		heroId = hero.Id,\n		awakenLevel = playerDataManager and playerDataManager.GetAwakenLevel(player, hero.Id) or 0,\n')
    m.save()
    t=F('src/Server/TeamFusion.luau')
    t.R('local Fusion = require(Shared:WaitForChild("Fusion"))\n','local Awakening = require(Shared:WaitForChild("Awakening"))\nlocal Fusion = require(Shared:WaitForChild("Fusion"))\n')
    t.R('	local bonus = UltimateQueue.Bonus(chain)\n','''	local bonus = UltimateQueue.Bonus(chain)
	if #members == 2 then -- two heroes, a set pair or not: both awakenings count
		bonus *= Awakening.FusionBonus(e.playerStates[members[1]].awakenLevel or 0, e.playerStates[members[2]].awakenLevel or 0)
	end
''')
    t.save()
    p=F('src/Client/SkillPreview.luau')
    p.R('local function newEngine(arena: any, heroId: string): any','local function newEngine(arena: any, heroId: string, awakenLevel: number?): any')
    p.R('	self.arena, self.heroId = arena, heroId\n','	self.arena, self.heroId, self.awakenLevel = arena, heroId, awakenLevel or 0\n')
    p.R('	part:SetAttribute("Mode", "")\n	self.nextId','	part:SetAttribute("Mode", "")\n	if not isClone then\n		part:SetAttribute("Awaken", self.awakenLevel)\n	end\n	self.nextId')
    p.R('self:DamageWhere(ball.owner, 2, function(b)','self:DamageWhere(ball.owner, HeroPowers.Share(2, ball.skillMult or 1), function(b)')
    p.R('self:DamageWhere(ball.owner, 1, function(b)','self:DamageWhere(ball.owner, HeroPowers.Share(1, ball.skillMult or 1), function(b)')
    p.R('ball.transformUntil, ball.bladeDance = nil, 0, nil\n','ball.transformUntil, ball.bladeDance = nil, 0, nil\n	ball.skillMult, ball.awWarp = nil, nil\n')
    p.R('self:DamageBlock(b, 2, s.owner, true)','self:DamageBlock(b, HeroPowers.Share(2, s.mult or 1), s.owner, true)')
    p.R('now > ball.transformUntil then\n			self:ClearBallTransform(ball)','now > ball.transformUntil then\n			HeroPowers.EndForm(self, ball)')
    p.R('self:DamageBlock(b, ball.transformDamageMult >= 1.5 and 2 or 1, Players.LocalPlayer)','self:DamageBlock(b, (ball.transformDamageMult >= 1.5 and 2 or 1) * HeroPowers.BallHitMult(self, ball), Players.LocalPlayer)')
    p.R('''-- Opens the practice street for one hero, or for the two of a fusion.''','''-- Opens the practice street for one hero as awakened as the player's own, or for the two of a fusion.''')
    p.R('function SkillPreview.Open(heroId: string, partnerId: string?): any','function SkillPreview.Open(heroId: string, partnerId: string?, awakenLevel: number?): any')
    p.R('newEngine(arena, heroId)\n','newEngine(arena, heroId, awakenLevel)\n')
    p.save()
