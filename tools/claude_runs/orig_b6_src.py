"""orig_b6_src.py - batch 6 edits of src/ (always starts from originality_batch6/src_before). Colours, part lists and names only: no numbers, no timing."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); B=R+'/tools/claude_runs/originality_batch6/src_before/'
F={}; CR=set()
def g(p):
    if p not in F: F[p]=open(B+os.path.basename(p),encoding='utf-8',newline='').read()
    if '\r\n' in F[p]: CR.add(p); F[p]=F[p].replace('\r\n','\n')
    return F[p]
def r(p,a,b,n=1): s=g(p); assert s.count(a)==n,(p,a,s.count(a)); F[p]=s.replace(a,b)
def within(p,start,end,*ch):
    s=g(p); i=s.index(start); j=s.index(end,i+1); l=s[i:j]
    for a,b in ch: assert l.count(a)==1,(start,a,l.count(a)); l=l.replace(a,b)
    F[p]=s[:i]+l+s[j:]
O='Client/OrbHero.luau'; form=lambda h,*ch: within(O,'\t%s = { body = "%s"'%(h,h),'\n',*ch); X=('extra = { "Hair"','extra = { "Hair", "Trim"')
form('ShadowSovereign',('arm = hex("1A1A1F"), leg = hex("141418")','arm = hex("1C2440"), leg = hex("151A2E")'))
form('ShadowSummoner',('foot = "Shoe", arm = hex("20253C"), leg = hex("171A2B")','foot = "Shoe", footColor = hex("1E2A26"), arm = hex("243D34"), leg = hex("18211E")'),X)
form('PolearmFighter',('arm = hex("2A2F45"), leg = hex("222638")','arm = hex("3B3F46"), leg = hex("2F3238")'),X,('cap = hex("263D2F")','cap = hex("5A3024")'))
form('WindProdigy',('arm = hex("EDEAE2")','arm = hex("CFE3F0")'),('cap = hex("231D22")','cap = hex("33241D")'))
form('SnowMaiden',('arm = hex("1B1B1F"), leg = hex("1B1B1F")','arm = hex("2A3442"), leg = hex("2A3442")'),X,('cap = hex("1B1A22")','cap = hex("CDD2DE")'))
form('GoldenDancer',('arm = hex("ECEAE4"), leg = hex("D8D2C6")','arm = hex("D6E6F2"), leg = hex("B9CAD8")'))
A='Client/AnimeScenesShadow.luau'
r(A,'LILAC, SILVER, CYAN = hex("C9B3FF"), hex("E6E2F4"), hex("4FC3FF")','LILAC, SILVER, SPECTRAL = hex("C9B3FF"), hex("E6E2F4"), hex("5CFFB0")')
r(A,'KNIGHT, CRIMSON, WINE = hex("1A141C"), hex("A82438"), hex("6A1626")','KNIGHT, ROYAL, PLUM = hex("1A141C"), hex("6D3EC4"), hex("412378")')
import re
F[A]=re.sub(r'\bWINE\b','PLUM',re.sub(r'\bCRIMSON\b','ROYAL',re.sub(r'\bCYAN\b','SPECTRAL',g(A)))); r(A,'hex("4A3440")','hex("3E3458")'); r(A,'a mane of crimson','a mane of royal violet')
A='Client/PowerFX.client.luau'; r(A,'Color3.fromHex("4FC3FF")\n-- { shape','Color3.fromHex("5CFFB0")\n-- { shape')
A='Client/AnimeScenes.luau'; r(A,'prop(c, "P_Wolf", hex("E8ECF4"))','prop(c, "P_WolfPale")')
H='Shared/HeroPowers.luau'; r(H,'throw(c, "P_Wolf", lx, lz, x, z, { Time = 0.13, Size = 1, Tint = d == 1 and Color3.fromHex("E8ECF4") or nil, Leap = 3 })','throw(c, d == 1 and "P_WolfPale" or "P_Wolf", lx, lz, x, z, { Time = 0.13, Size = 1, Leap = 3 })')
A='Client/AnimeScenesPolearmFighter.luau'
r(A,'NAVY, NAVY2, GOLD, BURN, BURN2, FRAME = hex("2E4A3A"), hex("F0CBA8"), hex("2A2F45"), hex("3A4160"), hex("C9A44A")','CHARCOAL, CHARCOAL2, GOLD, BURN, BURN2, FRAME = hex("6B3A2A"), hex("F0CBA8"), hex("3B3F46"), hex("555B66"), hex("C9A44A")')
r(A,'wire(group, 26, NAVY2)','wire(group, 26, SCARF)'); r(A,'local DUST, PLATE = hex("D9DADF"), hex("CDD1DA")','local DUST, PLATE, SCARF, BUTTON = hex("D9DADF"), hex("CDD1DA"), hex("A62B38"), hex("9AA1AD")')
r(A,'on("ball", GOLD,','on("ball", BUTTON,'); F[A]=re.sub(r'\bNAVY2\b','CHARCOAL2',re.sub(r'\bNAVY\b','CHARCOAL',g(A)))
A='Client/AnimeScenesWindProdigy.luau'
r(A,'local HAIR, QUILL, TIP = hex("8FD8A0"), hex("98DCA8"), hex("58B078") -- mint again, a step deeper: the stage lights bleach it','local HAIR, LOCK, FRINGE = hex("8ED6FF"), hex("63B9EA"), hex("C9ECFF") -- the spirit\'s sky-blue hair\nlocal QUILL, TIP = hex("98DCA8"), hex("58B078") -- mint again, a step deeper: the stage lights bleach it')
r(A,'add("ball", i % 2 == 0 and HAIR or SAGE,','add("ball", i % 2 == 0 and HAIR or LOCK,'); r(A,'add("ball", i % 2 == 0 and BREEZE or HAIR,','add("ball", i % 2 == 0 and FRINGE or HAIR,')
T='Shared/Roster.luau'; hero=lambda h,*ch: within(T,'hero("%s"'%h,'\n\t})',*ch)
hero('ShadowSovereign',('"1A1A1F", "8E5CFF"','"1C2440", "8E5CFF"')); hero('ShadowSummoner',('"5A78C8", "EBC34B"','"3E7A62", "EBC34B"')); hero('PolearmFighter',('"2E4A3A", "2A2F45"','"6B3A2A", "3B3F46"'))
hero('WindProdigy',('"EDEAE2", "A8E0B0"','"CFE3F0", "A8E0B0"')); hero('SnowMaiden',('"DDF4FF", "7A5AA8"','"C4E4F7", "7A5AA8"')); hero('GoldenDancer',('"ECEAE4", "E8C86A"','"D6E6F2", "B5653A"'))
# old names out of the internals
E='Server/BreakoutEngine.luau'
# _timeStopUntil is taken: it is the time stop shared with the Golden Night Lord; this one is only the Star Cap Delinquent's piercing hits, so it needs its own name
for p in (E,H): assert '_timeStopPierceUntil' not in g(p) and 'polearmBossBonus' not in g(p)
for p in (E,H): F[p]=g(p).replace('_jotaroStopUntil','_timeStopPierceUntil').replace('makiBossBonus','polearmBossBonus')
for new in ('timeStopBoss','timeStopHit'): assert new not in g(E)
F[E]=re.sub(r'\bjotaroStopBoss\b','timeStopBoss',F[E]); F[E]=re.sub(r'\bjotaroStop\b','timeStopHit',F[E])
r('Shared/GameConfig.luau','Anime Breakout: Shibuya Incident','Anime Breakout'); r('Server/Main.server.luau','Anime Breakout: Shibuya Night','Anime Breakout')
for p,s in F.items():
    assert s.count('Material.Neon')==open(B+os.path.basename(p),encoding='utf-8',newline='').read().count('Material.Neon'); assert not re.search('jotaro|makiboss|yuta|shibuya',s,re.I),p
    open(R+'/src/'+p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if p in CR else s)
print('wrote',*F)
