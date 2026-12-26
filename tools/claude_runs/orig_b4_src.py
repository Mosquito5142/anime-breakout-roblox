"""orig_b4_src.py - batch 4 edits of src/ (always starts from originality_batch4/src_before). Colours, parts and three blurbs only: no numbers, no timing."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); B=R+'/tools/claude_runs/originality_batch4/src_before/'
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
O='Client/OrbHero.luau'; form=lambda h,*ch: within(O,'\t%s = { body = "%s"'%(h,h),'\n',*ch); X=lambda *n:('extra = { "Hair"','extra = { "Hair", '+', '.join('"%s"'%k for k in n))
form('FlameChef',('eyes = "Orbit"','eyes = "FlameChef"'),('arm = hex("1D1E28"), leg = hex("14151D")','arm = hex("F2EFE8"), leg = hex("2E3138")'),X('Trim'),('hex("2F7BFF"), hex("5CC4FF"), hex("E6FAFF")','hex("2ED1A0"), hex("9AF5D6"), hex("F0FFF9")'))
form('BlazingBrother',('"Hat" }','"Hat", "Gear", "Trim" }'))
form('MaskedNinja',('arm = hex("26304E"), leg = hex("26304E")','arm = hex("3A3D45"), leg = hex("3A3D45")'),X('Trim'))
form('CrimsonAvenger',('arm = hex("D9DCE6"), leg = hex("2B3357")','arm = hex("E8E6EF"), leg = hex("3A2F63")'),X('Trim'))
form('CrimsonMoon',('arm = hex("262B45"), leg = hex("262B45")','arm = hex("23232A"), leg = hex("23232A")'),X('Trim'))
at='"body", CFrame.new(0.95, 0.15, 1.3) * CFrame.Angles(0, 0, math.rad(-28)) * CFrame.Angles(math.rad(-90), 0, 0), 2.6 }'
r(O,'wear = { { "CrimsonMoon_Gunbai", '+at+' } },','wear = { { "CrimsonMoon_Gunbai", '+at+',\n\t\t\t{ "CrimsonMoon_GunbaiMoon", '+at+' } },')
form('PinkBrawler',('arm = hex("23273F"), leg = hex("191C2E")','arm = hex("8E2B3A"), leg = hex("2E323C")'),X('Trim'))
A='Client/AnimeScenes.luau'
within(A,'\tfunction scenes.BlazingHeelCrush(c)','\n\tend\n',('"spark", 4, HOT, color','"spark", 4, MINT, color'),('FX.SpeedLines(0.5, HOT)','FX.SpeedLines(0.5, MINT)'))
r(A,'local HOT, FIRE, BLUE = hex("FFE27A"), hex("FF7A2A"), hex("41C3FF")','local HOT, FIRE, BLUE = hex("FFE27A"), hex("FF7A2A"), hex("41C3FF")\nlocal MINT = hex("9AF5D6") -- the chef\'s emerald fire, its hot edge')
within(A,'\tfunction scenes.BlueFirestormPillar(c)','\n\tend\n',('FX.Mood(hex("6E86C8")','FX.Mood(hex("6EC0A8")'),('hex("DDE4F4")','hex("DDF4EC")'))
H='Shared/HeroPowers.luau'
within(H,'function cast.BlueFlameSpinKick(c)','\nend\n',('i % 2 == 0 and BLUE or FIRE','i % 2 == 0 and c.color or MINT'))
r(H,'local BLUE, FIRE, INK = Color3.fromHex("41C3FF"), Color3.fromHex("FF7D23"), Color3.fromHex("1A1024")','local BLUE, FIRE, INK = Color3.fromHex("41C3FF"), Color3.fromHex("FF7D23"), Color3.fromHex("1A1024")\nlocal MINT = Color3.fromHex("9AF5D6") -- the chef\'s emerald fire')
T='Shared/Roster.luau'; hero=lambda h,*ch: within(T,'hero("%s"'%h,'\n\t})',*ch)
hero('FlameChef',('"37AFFF", "FF8228"','"2ED1A0", "9AF5D6"'),('Color = "FF7D23"','Color = "2ED1A0"'),('Color = "41C3FF"','Color = "4FE0B4"'),('Color = "2DB9FF"','Color = "2ED1A0"'),('ไฟสีฟ้าหมุน','ไฟสีมรกตหมุน'),('เสาไฟสีฟ้า','เสาไฟสีมรกต'))
hero('CrimsonMoon',('"C32D37", "784BDC"','"C32D37", "D9A93A"'))
for p,s in F.items(): assert s.count('Material.Neon')==open(B+os.path.basename(p),encoding='utf-8',newline='').read().count('Material.Neon'); open(R+'/src/'+p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if p in CR else s)
print('wrote',*F)
