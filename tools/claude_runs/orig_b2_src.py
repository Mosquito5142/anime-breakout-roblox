"""orig_b2_src.py - batch 2 colour edits in src/ (run once, every replacement is counted)"""
import re
F={}
def f(p):
    if p not in F: F[p]=open("src/"+p,encoding="utf-8",newline="").read()
    return p
def r(p,a,b,n=1):
    f(p); c=F[p].count(a); assert c==n,(p,a,c); F[p]=F[p].replace(a,b)
def hexes(p,lo,hi,m): # case-insensitive colour swap between two marker strings
    f(p); i=F[p].index(lo); j=F[p].index(hi,i) if hi else len(F[p]); t=F[p][i:j]
    for a,b in m.items():
        t,c=re.subn('"'+a+'"',lambda x:'"'+(b.lower() if x.group(0)==x.group(0).lower() and a!=a.lower() else b)+'"',t,flags=re.I); print(p,a,"->",b,c); assert c
    F[p]=F[p][:i]+t+F[p][j:]
O="Client/OrbHero.luau"
def form(h,*ab):
    f(O); L=F[O].split("\n"); i=[k for k,l in enumerate(L) if l.startswith("\t"+h+" = {")]; assert len(i)==1
    for a,b in ab: assert L[i[0]].count(a)>=1,(h,a); L[i[0]]=L[i[0]].replace(a,b)
    F[O]="\n".join(L)
form("RoyalPrince",("1E2A5A","1C1C22"))
form("CheckeredBlade",("1E6B4F","1F6F78"),('"Gear", "Stow"','"Gear", "Stow", "Hat", "Trim"'))
form("CrimsonCaptain",("2B2B30","2A2540"),('"Gear", "Stow"','"Gear", "Stow", "Trim"'))
form("SpottedSurgeon",("E3B72A","7C8A3A"),('hand = "Fair"','hand = "Glove"'),('"Gear", "Stow"','"Gear", "Stow", "Hat", "Trim"'),("6FC4FF","9F88E6"),("8FD3FF","B9A6F0"))
form("StarDelinquent",("232C4A","3A3D45"),("1D243C","2E3138"),('{ "Hair" }','{ "Hair", "Hat" }'),("6A4BB5","2F8F8A"),("8E74D8","55B3AC"),("E5DCFF","E0F5F2"))
form("GoldenNightLord",("E0A030","232027"),("D9822B","6E2230"),('{ "Hair" }','{ "Hair", "Hat", "Trim" }'),("D9B43A","4B3A78"),("E8C24A","7A66B4"),("FFF4B8","E4DCF7"))
R="Shared/Roster.luau"
r(R,'"B5292A", "1C1C1F"','"B5292A", "1F2A4A"')
hexes(R,'hero("SpottedSurgeon"','})',{"E3B72A":"7C8A3A","8FD3FF":"B9A6F0","A6DCFF":"C9BAF5","6FC4FF":"9F88E6"})
hexes(R,'hero("StarDelinquent"','})',{"232C4A":"3A3D45","6A4BB5":"2F8F8A","8E74D8":"55B3AC","B7A6F0":"9ED9D3"})
hexes(R,'hero("GoldenNightLord"','})',{"E0A030":"6E2230","D9B43A":"7A66B4"})
r(R,'"1E2A5A", "9B4DFF"','"B87333", "9B4DFF"'); r(R,'"1E6B4F", "FF7A2A"','"1F6F78", "FF7A2A"')
H="Shared/HeroPowers.luau"
for a,b,n in (("8FD3FF","B9A6F0",2),("A6DCFF","C9BAF5",1),("6FC4FF","9F88E6",2),("8E74D8","55B3AC",3),("B7A6F0","9ED9D3",1),("6A4BB5","2F8F8A",1),("D9B43A","7A66B4",3)): r(H,'fromHex("%s")'%a,'fromHex("%s")'%b,n)
# RoyalPrince: the arms, and a violet rim round the golden beam
P="Client/AnimeScenesRoyalPrince.luau"
r(P,'NAVY, DUST','SUIT, DUST'); r(P,'hex("1E2A5A")','hex("1C1C22")'); r(P,', NAVY)',', SUIT)',3)
r(P,'inked(c, "PrinceCannon", GOLD_INK, GOLD, 0.35), inked','inked(c, "PrinceCannon", VIOLET_INK, VIOLET, 0.35), inked')
r(P,'plates[i] = solid(hull, "box", i % 2 == 0 and GOLD or AMBER)','plates[i] = solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID)')
r(P,'throat[i] = { solid(hull, "box", i % 2 == 0 and GOLD or AMBER), solid(hull, "box", i % 2 == 0 and AMBER or GOLD), solid(hull, "box", i % 2 == 0 and GOLD or AMBER) }','throat[i] = { solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID), solid(hull, "box", i % 2 == 0 and ORCHID or VIOLET), solid(hull, "box", i % 2 == 0 and VIOLET or ORCHID) }')
r(P,'local nose, stern = solid(hull, "ball", GOLD)','local nose, stern = solid(hull, "ball", VIOLET)')
r(P,'		local pale, white = ribbon(band, 44','		local gold = ribbon(inked(c, "PrinceCannonGold", nil, GOLD, 0.2), 44, { { GOLD, 1 } }, painted) -- the golden core inside the violet rim\n		local pale, white = ribbon(band, 44')
r(P,'nose.CFrame, stern.CFrame = AWAY, AWAY; pale(); white()','nose.CFrame, stern.CFrame = AWAY, AWAY; gold(); pale(); white()')
r(P,'			pale(skin(0.25), 0, 1, beat * 1.0);','			gold(skin(0.05), 0, 1, beat * 1.45); pale(skin(0.35), 0, 1, beat * 0.95);')
r(P,'white(skin(0.6), 0, 1, beat * 0.5)','white(skin(0.7), 0, 1, beat * 0.5)')
r(P,'local r = solid(orbit, "ring", i % 2 == 0 and CREAM or GOLD)','local r = solid(orbit, "ring", i % 2 == 0 and LILAC or GOLD)')
r(P,'the whole road, in gold','the whole road, in gold with a violet rim'); r(P,'opens from white through cream to gold,','opens in violet,'); r(P,'a pale and a white band','a golden, a pale and a white band')
X="Client/PowerFX.client.luau"
r(X,'		local cores = group(life + 0.15, WHITE, 0.25)\n','		local cores = group(life + 0.15, WHITE, 0.25)\n		local edge = gold and group(life + 0.15, VIOLET, 0.3, VIOLET_INK) or rims\n')
r(X,'gold and { { AMBER, 1 }, { GOLD, 0.84 }, { CREAM, 0.52 }','gold and { { VIOLET, 1 }, { GOLD, 0.76 }, { CREAM, 0.5 }')
r(X,'local home = j < 3 and rims or cores','local home = j == 1 and edge or j < 3 and rims or cores')
r(X,'or amber and gold as wide as the road','or gold in a violet rim as wide as the road')
# CheckeredBlade: the haori sleeves of the scenes
C="Client/AnimeScenesCheckeredBlade.luau"
r(C,'local HAORI, INK = hex("1E6B4F"), hex("141414")','local HAORI, STRIPE, INK = hex("1F6F78"), hex("E8E1CF"), hex("141414")')
r(C,'joint = part("ball", INK), band = part("tube", INK)','joint = part("ball", HAORI), band = part("tube", STRIPE)'); r(C,'along the black blade','along the silver blade')
# CrimsonCaptain: navy cape with a crimson lining at the hem, warm grey sleeve
K="Client/AnimeScenesCrimsonCaptain.luau"
r(K,'local SKIN, CAPE, FOLD = hex("EBBB92"), hex("1C1C1F"), hex("3B3B47")','local SKIN, CAPE, FOLD, SHIRT = hex("EBBB92"), hex("1F2A4A"), hex("31406B"), hex("D6D3CC")')
r(K,'cloth[i][j] = part("box", i % 2 == 0 and CAPE or FOLD)','cloth[i][j] = part("box", j == ROWS and CRIMSON or i % 2 == 0 and CAPE or FOLD)')
r(K,'part("tube", BONE), part("tube", BONE:Lerp(INK, 0.14)), part("tube", SKIN), part("ball", BONE)','part("tube", SHIRT), part("tube", SHIRT:Lerp(INK, 0.14)), part("tube", SKIN), part("ball", SHIRT)')
# SpottedSurgeon
S="Client/AnimeScenesSpottedSurgeon.luau"
r(S,'local ZONE, PALE, DEEP, GRID, INK = hex("8FD3FF"), hex("A6DCFF"), hex("6FC4FF"), hex("EAF8FF"), hex("16263A")','local ZONE, PALE, DEEP, GRID, INK = hex("B9A6F0"), hex("C9BAF5"), hex("9F88E6"), hex("F3EEFF"), hex("241A3A")')
r(S,'local SKIN, HOODIE, CUFF, JEANS, SPOT = hex("D9A97E"), hex("E3B72A"), hex("2A2320"), hex("26304A"), hex("10141F")','local SKIN, HOODIE, CUFF, JEANS, GLOVE, GOLD = hex("D9A97E"), hex("7C8A3A"), hex("2A2320"), hex("26304A"), hex("1C1C23"), hex("E3B72A")')
r(S,'hex("CFE3F2")','hex("DDD6F0")'); r(S,'see-through pale blue, thin white-cyan grid lines','see-through lavender, thin pale rings')
r(S,'spots[j] = part("ball", SPOT)','spots[j] = part("ball", JEANS)') # plain trousers
r(S,'local palm, heel, mark = part("box", SKIN), part("ball", SKIN), { part("box", SPOT), part("box", SPOT) }','local palm, heel, mark = part("box", GLOVE), part("ball", GLOVE), { part("box", GLOVE), part("box", GLOVE) } -- fingerless glove, nothing drawn on it')
r(S,'part("tube", VIOLET), part("ball", HOODIE)','part("tube", VIOLET), part("ball", GOLD)')
r(S,'spotted trousers','plain trousers')
# rings instead of a grid: the four hoops over the top become level rings, the squares on the road become circles
r(S,'a see-through dome with four rings of latitude and four hoops over the top, and its plan drawn on the road.','a see-through dome of level rings stacked to the top, and concentric rings drawn on the road.')
r(S,'''		for i = 1, #LINES * 2 do lines[i] = strip(grid, 1, GRID) end
		return function(at: Vector3?, r: number?, flat''','''		for i = 1, 3 do lines[i] = strip(grid, n, GRID) end
		return function(at: Vector3?, r: number?, flat''')
r(S,'''				local a = turn + i * pi / 4
				q(flat > 0.04 and function(u: number): Vector3
					local b = u * pi
					return at + V(cos(a) * cos(b) * r, 0.1 + sin(b) * r * flat, sin(a) * cos(b) * r)
				end or nil, w, 0, 1, gone)
''','''				local up = MIDS[i]
				q(flat > 0.04 and circle(CFrame.new(at + V(0, 0.25 + sin(up) * r * flat, 0)) * A(0, -turn, 0), r * cos(up)) or nil, w * 0.6, 0, 1, gone)
''')
r(S,'''				local o = LINES[(i - 1) % #LINES + 1]
				local half = math.sqrt(1 - o * o) * r
				q(function(u: number): Vector3
					local s = lerp(-half, half, u)
					return at + (i > #LINES and V(o * r, 0.2, s) or V(s, 0.2, o * r))
				end, w * 0.6, 0, 1, gone)
''','''				q(circle(CFrame.new(at + V(0, 0.2, 0)) * A(0, turn * (i - 2), 0), r * (i * 0.24 - 0.08)), w * 0.6, 0, 1, gone)
''')
r(S,'	local LINES = { -0.72, -0.36, 0, 0.36, 0.72 }\n','	local MIDS = { rad(12), rad(35), rad(57), rad(79) } -- the finer rings between them\n')
i0='	local ZONE, DEEP, GRID, SILVER, INKY = '
r(X,i0+'Color3.fromHex("8FD3FF"), Color3.fromHex("6FC4FF"), Color3.fromHex("EAF8FF"), Color3.fromHex("DCE4EC"), Color3.fromHex("16263A")\n	local DUST = Color3.fromHex("CFE3F2")',i0+'Color3.fromHex("B9A6F0"), Color3.fromHex("9F88E6"), Color3.fromHex("F3EEFF"), Color3.fromHex("DCE4EC"), Color3.fromHex("241A3A")\n	local DUST = Color3.fromHex("DDD6F0")')
r(X,'his("8fd3ff"','his("b9a6f0"'); r(X,'his("6fc4ff"','his("9f88e6"')
r(X,'a plan of thin white-cyan lines on the road and see-through pale blue','thin pale rings on the road and see-through lavender')
r(X,'	local LINES = { -0.72, -0.36, 0, 0.36, 0.72 }\n','	local RINGS = { 0.17, 0.34, 0.69, 0.86 }\n')
r(X,'for i = 1, #LINES * 2 do lines[i] = strokes(lit, 1, ZONE) end','for i = 1, #RINGS do lines[i] = strokes(lit, 28, ZONE) end')
r(X,'''				local o = LINES[(i - 1) % #LINES + 1]
				local half = math.sqrt(1 - o * o) * s
				draw(q, function(u)
					local x = (u * 2 - 1) * half
					return c + (i > #LINES and V(o * s, 0.2, x) or V(x, 0.2, o * s))
				end, 0.14, 1)
''','''				draw(q, ringPath(c + V(0, 0.2, 0), s * RINGS[i], 0), 0.14, 1)
''')
# StarDelinquent: the fighter behind him
A="Client/AnimeScenes.luau"
hexes(A,'-- Phantom Brawlers: Star Cap Delinquent','function scenes.PiercingFingerShot',{"150F26":"0C1F20","4A3390":"1C5F5E","6A4BB5":"2F8F8A","8E74D8":"55B3AC","E8DEFF":"E0F5F2","E5C158":"D3D9E2"})
hexes(A,'function scenes.FrozenMoment','	-----------------',{"C4B2FF":"A9DEDA"})
r(A,'local GOLD, LEATHER, MANE','local SILVER, LEATHER, MANE')
i=F[A].index('-- Phantom Brawlers: Star Cap Delinquent'); j=F[A].index('function scenes.PhantomRushPunches'); t=F[A][i:j]; print("gold->silver",len(re.findall(r'\bGOLD\b',t))); F[A]=F[A][:i]+re.sub(r'\bGOLD\b','SILVER',t).replace("flat purple, lavender-white hits","flat sea-teal, mint-white hits").replace("over a gold rim","over a silver rim")+F[A][j:]
r(X,'Color3.fromHex("150F26"), Color3.fromHex("6A4BB5"), Color3.fromHex("8E74D8"), Color3.fromHex("E8DEFF")','Color3.fromHex("0C1F20"), Color3.fromHex("2F8F8A"), Color3.fromHex("55B3AC"), Color3.fromHex("E0F5F2")')
X0=F[X]; F[X]=re.sub(r'\bPHANTOM_LILAC\b','PHANTOM_MINT',X0)
r(X,'"b7a6f0"','"9ed9d3"'); r(X,'"8e74d8" or tint == "6a4bb5"','"55b3ac" or tint == "2f8f8a"'); r(X,'fromHex("CBBBFF")','fromHex("BDE6E3")')
# GoldenNightLord: violet guardian with silver cylinders, dark green roller
G="Client/AnimeScenesGoldenNightLord.luau"
r(G,'SLEEVE = hex("1A1610"), hex("EAD9C4"), hex("E0A030")','SLEEVE = hex("1A1610"), hex("EAD9C4"), hex("232027")')
r(G,'local FLESH = hex("F2D67A") -- the guardian\'s bare gold, a shade under its plates','-- the guardian: deep royal violet, lighter plates, pale edges\nlocal FLESH, ARMOR, SHADOW, LILAC = hex("4B3A78"), hex("7A66B4"), hex("2E2350"), hex("B7A8E0")')
r(G,'hex("22242B"), hex("3A3E49"), hex("2E8B57")','hex("22242B"), hex("3A3E49"), hex("B7A8E0")'); F[G]=re.sub(r'\bGREEN\b','JEWEL',F[G])
r(G,'hex("E0A82E"), hex("B87F1C"), hex("2E323B"), hex("4B515D")','hex("245A38"), hex("173D26"), hex("2E323B"), hex("4B515D")')
i=F[G].index('inked(c, "GoldenGuardian"'); j=F[G].index('local function ghosts'); t=F[G][i:j]
a='add("chest", "ball", SHADE, V(0.72, 0.5, 0.72), CFrame.new(x * 0.46, -0.65, 1.0))'; assert t.count(a)==1; t=t.replace(a,a.replace("SHADE","DRUM2"))
a='add("chest", "tube", GOLD, V(0.2, 0.82, 0.82)'; assert t.count(a)==1; t=t.replace(a,a.replace("GOLD","DRUM2")).replace("banded in gold","banded in dark steel")
t=re.sub(r'\bGOLD\b','LILAC',t); t=re.sub(r'\bPLATE\b','ARMOR',t); t=re.sub(r'\bSHADE\b','SHADOW',t)
a='add("chest", "ball", JEWEL, V(0.3, 0.3, 0.16), CFrame.new(x * 0.11, -1.52, -0.58)) end -- a heart for a buckle'; assert t.count(a)==1; t=t.replace(a,'add("chest", "box", JEWEL, V(0.2, 0.2, 0.12), CFrame.new(x * 0.24, -1.54, -0.58) * A(0, 0, pi / 4)) end -- a crown of three points for a buckle')
F[G]=F[G][:i]+t+F[G][j:]
r(G,'n == 1 and CREAM or n == 2 and GOLD or PLATE, 0.2, rng','n == 1 and LILAC or n == 2 and ARMOR or FLESH, 0.2, rng'); r(G,'ghost(mark + V(0, 0, 1), AHEAD, 8, GOLD,','ghost(mark + V(0, 0, 1), AHEAD, 8, ARMOR,')
r(G,'rng:NextNumber(3, 4.6), n == 1 and CREAM or GOLD, 0.2, 5)','rng:NextNumber(3, 4.6), n == 1 and LILAC or ARMOR, 0.2, 5)')
i=F[X].index('-- The Golden Night Lord in play'); j=F[X].index('-- The Spotted Hat Surgeon in play'); t=F[X][i:j]
def q(a,b):
    global t; assert t.count(a)==1,(a,t.count(a)); t=t.replace(a,b)
q('silver knives, golden fists','silver knives, violet fists'); q('local HIS = PLATE:ToHex()','local VIOLET, ARMOR, LILAC = Color3.fromHex("4B3A78"), Color3.fromHex("7A66B4"), Color3.fromHex("B7A8E0") -- his guardian\n	local HIS = ARMOR:ToHex()')
q('branch on his gold','branch on his violet'); q('-- one golden fist out of the air','-- one violet fist out of the air')
k=t.index('local function goldenFist'); e=t.index('local sharedPunch, sharedBoom'); u=t[k:e]; u=re.sub(r'\bCREAM\b','LILAC',u); u=re.sub(r'\bGOLD\b','ARMOR',u); u=re.sub(r'\bPLATE\b','VIOLET',u); t=(t[:k]+u+t[e:]).replace('goldenFist','guardianFist')
q('local GOLD, PLATE, CREAM = Color3.fromHex("E8C24A"), Color3.fromHex("D9B43A"), Color3.fromHex("FFF4B8")','local GOLD, CREAM = Color3.fromHex("E8C24A"), Color3.fromHex("FFF4B8")') if 'PLATE' not in t.replace('local GOLD, PLATE, CREAM','') else print("PLATE still used:",[l for l in t.split("\n") if "PLATE" in l])
F[X]=F[X][:i]+t+F[X][j:]
for p,s in F.items(): assert "Material.Neon" not in s or s.count("Material.Neon")==open("src/"+p,encoding="utf-8",newline="").read().count("Material.Neon"); open("src/"+p,"w",encoding="utf-8",newline="").write(s)
print("wrote",*F)
