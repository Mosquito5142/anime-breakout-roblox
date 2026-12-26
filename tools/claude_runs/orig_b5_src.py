"""orig_b5_src.py - batch 5 edits of src/ (always starts from originality_batch5/src_before). Colours, parts and the jagged cuff only: no numbers, no timing."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); B=R+'/tools/claude_runs/originality_batch5/src_before/'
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
form('GreenHeir',('hand = "White", handColor = hex("E9ECEF"), foot = "Boot", footColor = hex("D8342C")','hand = "Glove", foot = "Boot"'),X('Trim')) # GreenHeir_Foot is the white boot with its dark sole, a footColor would paint over it
form('BlastHothead',('leg = hex("1B1C22")','leg = hex("26262D")'),X('Trim'))
form('SleepyThunder',('arm = hex("F4C542")','arm = hex("E8872B")'),('"Stow" }','"Stow", "Trim" }'))
form('AntiMagicBoy',('arm = hex("E9BE96"), leg = hex("1E1E22")','arm = hex("3A3D45"), leg = hex("2A2C33")'),('"Stow" }','"Stow", "Hat", "Trim" }'),('cap = hex("8A8482")','cap = hex("1E1E22")'))
form('WallBreaker',('arm = hex("A68A5B"), leg = hex("332E2B")','arm = hex("4F5A32"), leg = hex("2E2A26")'),X('Trim'),('cap = hex("4A3226")','cap = hex("1E1E22")'))
form('SilverAssassin',('arm = hex("3B2A5C"), leg = hex("2B233D")','arm = hex("9CC7E8"), leg = hex("33363F")'),X('Trim'),('hex("3F7FD6"), hex("BFE6FF"), hex("FFFFFF")','hex("5B2FC9"), hex("A87CFF"), hex("FFFFFF")'))
A='Client/AnimeScenesSleepyThunder.luau'
r(A,'HAORI, CLOTH, WRAP, BAND, BROW = hex("F4C542")','HAORI, CLOTH, WRAP, BAND, BROW = hex("E8872B")')
r(A,'for j = 1, 6 do teeth[j] = part("spike", WRAP) end','for j = 1, 10 do teeth[j] = part("box", WRAP) end')
r(A,"""				-- a row of white triangles round the hem of the sleeve, pointing to the elbow
				local cuff = CFrame.lookAt(mid:Lerp(hand, 0.74), mid + V(0, 0, 0.0001))
				for j, q in l.teeth do
					q.Size = V(0.62 * w, 0.42 * (hand - mid).Magnitude + 0.02, 0.22 * w)
					q.CFrame = cuff * A(0, 0, j / 6 * pi * 2) * CFrame.new(0, 0.78 * w, 0) * A(-pi / 2, 0, 0)
				end""","""				-- one jagged white lightning line round the hem of the sleeve
				local cuff = CFrame.lookAt(mid:Lerp(hand, 0.74), mid + V(0, 0, 0.0001))
				local jag = 0.13 * (hand - mid).Magnitude
				local function corner(j: number): Vector3
					local a = j / 10 * pi * 2
					return cuff * V(cos(a) * 0.88 * w, sin(a) * 0.88 * w, j % 2 == 0 and jag or -jag)
				end
				for j, q in l.teeth do
					local from, to = corner(j), corner(j + 1)
					q.Size = V(0.2 * w, 0.2 * w, (to - from).Magnitude + 0.1 * w)
					q.CFrame = CFrame.lookAt((from + to) / 2, to + V(0, 0, 0.0001))
				end""")
A='Client/AnimeScenesAntiMagicBoy.luau'
r(A,'PALE, ROBE = hex("F0655C"), hex("D8D4DC"), hex("1E1E22")','PALE, ROBE = hex("F0655C"), hex("D8D4DC"), hex("3A3D45")')
r(A,'local SKIN, GRIP = hex("E9BE96")','local SLEEVE, GRIP = hex("3A3D45")')
F[A]=g(A).replace('part("tube", SKIN)','part("tube", SLEEVE)').replace('part("ball", SKIN)','part("ball", SLEEVE)').replace('SKIN:Lerp','SLEEVE:Lerp'); assert 'SKIN' not in F[A]
r(A,'FEATHER, QUILL = hex("28242E"), hex("16121A"), hex("2A222E")','FEATHER, QUILL = hex("28242E"), hex("7A1424"), hex("2A222E")\nlocal COVERT = hex("4A0C18") -- the short feathers of the deep crimson wing')
r(A,'covert and QUILL or FEATHER), rim = not covert and solid(dark, "spike", CRIMSON)','covert and COVERT or FEATHER), rim = not covert and solid(dark, "spike", BLAZE)')
A='Client/AnimeScenesWallBreaker.luau'
r(A,'hex("1E1816"), hex("3B2C25")','hex("E6ECF2"), hex("C3CEDB")'); r(A,'hex("3CE09B")','hex("FFD040")'); r(A,'long dark hair','long white hair')
A='Client/AnimeScenesSilverAssassin.luau'
r(A,'CYAN, DEEP, PALE = hex("BFE6FF"), hex("3F7FD6"), hex("EAF7FF")','VIOLET, DEEP, PALE = hex("A87CFF"), hex("5B2FC9"), hex("F1E9FF")')
r(A,'EDGE = Color3.new(1, 1, 1), hex("0C1330")','EDGE = Color3.new(1, 1, 1), hex("150C30")'); r(A,'small and blue','small and violet')
import re
F[A]=re.sub(r'\bCYAN\b','VIOLET',g(A)); r(A,'hex("DDEBFF")','hex("E9DDFF")'); r(A,'FX.Mood(hex("3F7FD6")','FX.Mood(hex("6A3FD6")'); r(A,'FX.Mood(hex("5E9BEA")','FX.Mood(hex("8F6AEA")',3)
A='Client/PowerFX.client.luau'; s=g(A); i=s.index("-- The Silver Assassin's strikes"); j=s.index('\nend\n',i); l=s[i:j]
for a,b in (('branches on his cyan','branches on his violet'),('CYAN, DEEP, PALE, STEEL = Color3.fromHex("BFE6FF"), Color3.fromHex("3F7FD6"), Color3.fromHex("EAF7FF")','VIOLET, DEEP, PALE, STEEL = Color3.fromHex("A87CFF"), Color3.fromHex("5B2FC9"), Color3.fromHex("F1E9FF")'),('EDGE, SPLIT, DUST = Color3.fromHex("0C1330")','EDGE, SPLIT, DUST = Color3.fromHex("150C30")')): assert l.count(a)==1,a; l=l.replace(a,b)
F[A]=s[:i]+re.sub(r'\bCYAN\b','VIOLET',l)+s[j:]
H='Shared/HeroPowers.luau'; r(H,'Color3.fromHex("BFE6FF")','Color3.fromHex("A87CFF")',2)
T='Shared/Roster.luau'; hero=lambda h,*ch: within(T,'hero("%s"'%h,'\n\t})',*ch)
hero('GreenHeir',('"2DE191", "E13741"','"2DE191", "E9ECEF"')); hero('SleepyThunder',('"F4C542", "F29A1F"','"E8872B", "FFE45C"')); hero('AntiMagicBoy',('"1E1E22", "8E1B1B"','"3A3D45", "B82938"')); hero('WallBreaker',('"4A3326", "3E8C7A"','"4F5A32", "FFD040"'))
hero('SilverAssassin',('"E6E8EE", "3B2A5C"','"E6E8EE", "A87CFF"'),('Color = "BFE6FF"','Color = "A87CFF"'),('Color = "3F7FD6"','Color = "7B4DE0"'))
for p,s in F.items(): assert s.count('Material.Neon')==open(B+os.path.basename(p),encoding='utf-8',newline='').read().count('Material.Neon'); open(R+'/src/'+p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if p in CR else s)
print('wrote',*F)
