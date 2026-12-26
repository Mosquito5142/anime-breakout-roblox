"""orig_b3_src.py - batch 3 edits of src/ (always starts from originality_batch3/src_before). Colours, forms and props only: no numbers, no timing."""
import os,re
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); B=R+'/tools/claude_runs/originality_batch3/src_before/'
F={}; CR=set()
def g(p):
    if p not in F: F[p]=open(B+os.path.basename(p),encoding='utf-8',newline='').read()
    if '\r\n' in F[p]: CR.add(p); F[p]=F[p].replace('\r\n','\n')
    return F[p]
def r(p,a,b,n=1): s=g(p); assert s.count(a)==n,(p,a,s.count(a)); F[p]=s.replace(a,b)
def word(p,a,b): s=g(p); assert re.search(r'\b%s\b'%a,s),(p,a); F[p]=re.sub(r'\b%s\b'%a,b,s)
# ---- OrbHero
O='Client/OrbHero.luau'
def form(h,*ch):
    s=g(O); i=s.index('\t%s = { body = "%s"'%(h,h)); j=s.index('\n',i); l=s[i:j]
    for a,b in ch: assert l.count(a)==1,(h,a,l.count(a)); l=l.replace(a,b)
    F[O]=s[:i]+l+s[j:]
form('OrangeReaper',('arm = hex("1B1B1F"), leg = hex("1B1B1F"), extra = { "Hair", "Stow" }','arm = hex("1F2A4A"), leg = hex("1F2A4A"), extra = { "Hair", "Stow", "Hat", "Trim" }'),('hex("1A0A0C"), hex("B01E2A"), hex("FF4B5C")','hex("1B2A6B"), hex("56C8FF"), hex("DDF3FF")'))
form('SpinningCaptain',('arm = hex("A68A5B")','arm = hex("4A4F57")'),('extra = { "Hair", "Gear" }','extra = { "Hair", "Gear", "Trim" }'),('cap = hex("262022")','cap = hex("20252F")'))
form('SpikyAngler',('arm = hex("3E8E41"), leg = hex("2F6E32"), extra = { "Hair", "Stow" }','arm = hex("E07A2A"), leg = hex("33363F"), extra = { "Hair", "Stow", "Hat", "Trim" }'))
form('HauntedSwordsman',('arm = hex("E8E6E0"), leg = hex("1E2028"), extra = { "Hair", "Gear", "Stow" }','arm = hex("3A2A5C"), leg = hex("2B2D36"), extra = { "Hair", "Gear", "Stow", "Hat", "Trim" }'),('cap = hex("241E22")','cap = hex("CDD1DC")'),
  ('hex("B9D8F0"), hex("CFE8FF"), hex("FFFFFF") } }','hex("7B52C4"), hex("A9A3E0"), hex("FFFFFF") },\n\t\twear = { { "HauntedSwordsman_Ring", "L", CFrame.new(0.05, 0.05, -0.18), 1.05 } } }'))
form('GoldenChampion',('arm = hex("2452B8"), leg = hex("2452B8"), extra = { "Hair" }','arm = hex("B8323A"), leg = hex("B8323A"), extra = { "Hair", "Trim" }'))
form('FrostfireProdigy',('arm = hex("27407E"), leg = hex("27407E"), extra = { "Hair", "HairL" }','arm = hex("344E6B"), leg = hex("344E6B"), armL = hex("6B3E26"), legL = hex("6B3E26"), extra = { "Hair", "HairL", "Trim" }'),('hex("FF5A1E"), hex("FF9A2A"), hex("FFE27A")','hex("E8782A"), hex("F0A63A"), hex("FFE7A8")'))
r(O,'\t-- mouthAt = moves','\t-- armL, legL = a left side of another colour\n\t-- mouthAt = moves')
r(O,'self:_limb("Arm" .. s, form.arm)','self:_limb("Arm" .. s, s == "L" and form.armL or form.arm)'); r(O,'self:_limb("Leg" .. s, form.leg)','self:_limb("Leg" .. s, s == "L" and form.legL or form.leg)')
# ---- OrangeReaper: indigo waves with a sky-cyan rim, silver steel, navy cloth
A='Client/AnimeScenesOrangeReaper.luau'
r(A,'local CRIMSON, BLAZE, BLOOD, INK, BONE = hex("B01E2A"), hex("E83040"), hex("8A1420"), hex("1A0A0C"), hex("F0F0F2")','local ROYAL, SKY, INDIGO, INK, BONE = hex("2C4FC4"), hex("56C8FF"), hex("1B2A6B"), hex("0B1130"), hex("F0F0F2")')
r(A,'local ROSE, PALE, ROBE = hex("FF8A80"), hex("E8E8EE"), hex("1B1B1F")','local FROST, PALE, ROBE = hex("C8EEFF"), hex("E8E8EE"), hex("1F2A4A")')
r(A,'local COAT, FOLD, LINING, SLEEVE = hex("141418"), hex("30303A"), hex("8A1420"), hex("26262C")','local COAT, FOLD, LINING, SLEEVE = hex("17203A"), hex("2B3860"), hex("2C4FC4"), hex("26335A")')
r(A,'local BLACKSTEEL, GUARD, EDGE = hex("17171C"), hex("4C4C58"), hex("C9CEDA")','local STEEL, GUARD, EDGE = hex("C9D5E3"), hex("3A4356"), hex("7FD0F5")')
r(A,'local DUST, REDDUST, ROAD = hex("CDBDB4"), hex("6E343A")','local DUST, BLUEDUST, ROAD = hex("C2C6D2"), hex("3C4A78")')
r(A,'hex("FF9A90")','hex("9AD4FF")')
r(A,'skin = solid(rim, "box", CRIMSON), core = solid(core, "box", INK)','skin = solid(rim, "box", BLAZE), core = solid(core, "box", BLOOD)'); r(A,'inked(c, name .. "Core", nil, INK, 0.05)','inked(c, name .. "Core", nil, BLOOD, 0.05)')
r(A,'solid(rim, "spike", i % 4 == 0 and INK or CRIMSON) end\n\t\tend\n\t\tlocal shown' if 'solid(rim, "spike", i % 4 == 0 and INK or CRIMSON) end\n\t\tend\n\t\tlocal shown' in g(A) else 'list[i].tongue = solid(rim, "spike", i % 4 == 0 and INK or CRIMSON)',('solid(rim, "spike", i % 4 == 0 and BLOOD or BLAZE) end\n\t\tend\n\t\tlocal shown' if 'solid(rim, "spike", i % 4 == 0 and INK or CRIMSON) end\n\t\tend\n\t\tlocal shown' in g(A) else 'list[i].tongue = solid(rim, "spike", i % 4 == 0 and BLOOD or BLAZE)'))
for a,b in (("CRIMSON","ROYAL"),("BLAZE","SKY"),("BLOOD","INDIGO"),("ROSE","FROST"),("BLACKSTEEL","STEEL"),("REDDUST","BLUEDUST")): word(A,a,b)
r(A,'\t\t\tr:_show("Stow", p.swords == 0 and self.katana <= 0)','\t\t\tr:_show("Stow", p.swords == 0 and self.katana <= 0)\n\t\t\tr:_show("Hat", p.swords == 0 and self.katana <= 0) -- the steel plates and the chain of the sword on his back')
r(A,'rig:_show("ArmL", true); rig:_show("Stow", true)','rig:_show("ArmL", true); rig:_show("Stow", true); rig:_show("Hat", true)')
for a,b in (("Black energy with a blazing crimson edge","Deep indigo energy with a sky-blue edge"),("a black katana and","a steel katana and"),("jagged ink-black lightning with a crimson rim","jagged ink-dark lightning with a sky-blue rim"),("black between the reds","dark between the blues"),("a jagged black trench, crimson at the bottom","a jagged black trench, blue at the bottom"),
  ("blazing crimson body, a thick ink-black core","sky-blue body, a thick indigo core"),("tongues of black flame","tongues of indigo flame"),("the black katana with","the steel katana with"),("the coat: black outside, crimson inside","the coat: navy outside, royal blue inside"),("crimson and black boiling","blue and indigo boiling"),("red light on his back, so black cloth","blue light on his back, so navy cloth"),
  ("pale skin and black cloth","pale skin and navy cloth"),("R: the moon goes black","R: the moon goes dark"),("wears black","wears navy"),("the moon comes up crimson","the moon comes up blue")): r(A,a,b)
X='Client/PowerFX.client.luau'; s=g(X); i=s.index('-- The Orange Spike Soul Reaper in play'); j=s.index('-- The Checkered Scar Swordsman in play'); t=s[i:j]
def q(a,b,n=1):
    global t; assert t.count(a)==n,(a,t.count(a)); t=t.replace(a,b)
q('black crescents with a blazing edge','indigo crescents with a sky-blue rim')
q('local CRIMSON, BLAZE, EDGE = Color3.fromHex("B01E2A"), Color3.fromHex("E83040"), Color3.fromHex("1A0A0C")','local ROYAL, SKY, INDIGO, EDGE = Color3.fromHex("2C4FC4"), Color3.fromHex("56C8FF"), Color3.fromHex("1B2A6B"), Color3.fromHex("0B1130")')
q('local ROSE, PALE, ROBE = Color3.fromHex("FF8A80"), Color3.fromHex("E8E8EE"), Color3.fromHex("1B1B1F")','local FROST, PALE, ROBE = Color3.fromHex("C8EEFF"), Color3.fromHex("E8E8EE"), Color3.fromHex("1F2A4A")')
q('local DUST, REDDUST = Color3.fromHex("CDBDB4"), Color3.fromHex("7A2A30")','local DUST, BLUEDUST = Color3.fromHex("C2C6D2"), Color3.fromHex("3C4A78")')
q('group(fly + fade + 0.1, EDGE, 0.05)','group(fly + fade + 0.1, INDIGO, 0.05)')
q('list[i] = { solid(rim, CRIMSON), solid(core, EDGE), solid(rim, WHITE), i % 2 == 0 and solid(rim, i % 4 == 0 and EDGE or CRIMSON, true) or nil }','list[i] = { solid(rim, SKY), solid(core, INDIGO), solid(rim, WHITE), i % 2 == 0 and solid(rim, i % 4 == 0 and INDIGO or SKY, true) or nil }')
q('local black, red = solid(gap, EDGE), solid(gap, CRIMSON)','local black, blue = solid(gap, EDGE), solid(gap, SKY)'); q('span(red, from','span(blue, from')
q('a flat streak of wind, black under white','a flat streak of wind, navy under white')
for a,b in (("CRIMSON","ROYAL"),("BLAZE","SKY"),("ROSE","FROST"),("REDDUST","BLUEDUST")): t=re.sub(r'\b%s\b'%a,b,t)
F[X]=s[:i]+t+s[j:]
H='Shared/HeroPowers.luau'
r(H,'Width = 5, Color = Color3.fromHex("B01E2A")','Width = 5, Color = Color3.fromHex("56C8FF")'); r(H,'Giant = true, Color = Color3.fromHex("1A0A0C")','Giant = true, Color = Color3.fromHex("1B2A6B")')
# ---- SpinningCaptain
S='Client/AnimeScenes.luau'
r(S,'hex("F4F6F8"), hex("3E5236")','hex("F4F6F8"), hex("1E2B4A")')
r(S,'-- UNITED - STATES - OF -','-- three beats, a star on each')
# ---- FrostfireProdigy: his flame is amber now
r(S,'local ice, fire = shards(c, 6), blaze(c, FIRE, HOT, 0.1)','local ice, fire = shards(c, 6), blaze(c, color, HOT, 0.1)')
# ---- SpikyAngler, the grown form
G='Client/AnimeScenesSpikyAngler.luau'
r(G,'hex("2F6E32"), hex("245427"), hex("3E8E41"), hex("F0C23A")','hex("33363F"), hex("24262D"), hex("6E472B"), hex("F1EEE4")')
r(G,'local HAIR, SHEEN = hex("141A16"), hex("2F4D38")','local HAIR, SHEEN = hex("E6ECF5"), hex("B9C6DA")')
r(G,'limb("s", "tube", hex("C8402E")','limb("s", "tube", hex("E07A2A")'); r(G,'-- tall green boots, gold at the top and on the sole, a red strap','-- tall brown boots, cream at the top and on the sole, an orange strap')
r(G,'so dark hair reads against it','so his hair reads against it'); r(G,'a tower of blades going straight up','a tower of silver-white blades going straight up')
# ---- HauntedSwordsman: royal violet and silver, a blue-lavender guardian with a silver crest
P='Client/HauntedProps.luau'
r(P,'hex("140B22"), hex("2A1742"), hex("8A5BD6"), hex("B9A2EC")','hex("140B22"), hex("2A1A4C"), hex("7B52C4"), hex("B9A2EC")')
r(P,'P.PALE, P.ICE, P.BONE, P.JOINT, P.SILVER = hex("E8E6E0"), hex("CFE8FF"), hex("D8D6CF"), hex("23222C"), hex("DCE4EC")','P.PALE, P.ICE, P.BONE, P.JOINT, P.SILVER = hex("ECEAF5"), hex("E3E6EE"), hex("A9A3E0"), hex("2B2752"), hex("D5DBE3")\nP.COAT, P.CREST = hex("3A2A5C"), hex("8F97C4")')
r(P,'a cracked pale shell over something dark','a cracked lavender shell over something dark')
r(P,'''		add("head", "spike", P.NIGHT, V(0.9, 3.2, 0.9), CFrame.new(s * 1.5, 2.2, 0.9) * A(0.5, 0, s * -0.45))
	end''','''		-- silver horns that sweep out and turn up, a smaller indigo pair behind them
		add("head", "spike", P.SILVER, V(0.95, 2.6, 0.95), CFrame.new(s * 2.2, 1.7, 0.4) * A(0.1, 0, s * -1.15))
		add("head", "spike", P.SILVER, V(0.75, 2.6, 0.75), CFrame.new(s * 3.05, 2.75, 0.35) * A(0.05, 0, s * -0.12))
		add("head", "spike", P.CREST, V(0.7, 2.2, 0.7), CFrame.new(s * 1.15, 2.5, 1.2) * A(0.6, 0, s * -0.3))
	end
	-- the crest: a silver blade over the brow with an amethyst at its root
	add("head", "spike", P.SILVER, V(0.7, 3, 1.1), CFrame.new(0, 2.7, -0.3) * A(0.25, 0, 0))
	add("head", "ball", P.CURSE, V(0.7, 0.9, 0.5), CFrame.new(0, 1.35, -1.62))''')
r(P,'add("chest", "spike", P.JOINT, V(1.1, 3.6, 1.1)','add("chest", "spike", P.SILVER, V(1.1, 3.6, 1.1)'); r(P,'add("chest", "spike", P.JOINT, V(0.7, 1.9, 0.7)','add("chest", "spike", P.CREST, V(0.7, 1.9, 0.7)')
C='Client/AnimeScenesHauntedSwordsman.luau'
r(C,'add("tube", P.PALE, V(1.8, 2.3, 2.1)','add("tube", P.COAT, V(1.8, 2.3, 2.1)'); r(C,'add("tube", hex("C9C5BB"), V(0.25, 2.45, 2.25)','add("tube", P.SILVER, V(0.25, 2.45, 2.25)')
r(C,'\t\t-- 1. the ring slides on\n','\t\t-- 1. the ring slides on: until then his own hand is bare\n\t\tlocal rig = c.rig\n\t\trig:_show("Wear1", false)\n\t\tkeep(c, { Destroy = function() rig:_show("Wear1", true) end })\n'); r(C,'\t\thand.Hide()\n','\t\thand.Hide()\n\t\trig:_show("Wear1", true)\n')
# ---- Roster: accents that follow the new outfits
T='Shared/Roster.luau'
def hero(h,*ch):
    s=g(T); i=s.index('hero("%s"'%h); j=s.index('\n\t})',i); l=s[i:j]
    for a,b in ch: assert l.count(a)==1,(h,a,l.count(a)); l=l.replace(a,b)
    F[T]=s[:i]+l+s[j:]
hero('OrangeReaper',('"F07A1E", "1B1B1F"','"F07A1E", "1F2A4A"'),('"B01E2A"','"56C8FF"'),('"1A0A0C"','"2C4FC4"'),('เสี้ยวดำแดงยักษ์','เสี้ยวสีครามขอบฟ้าขนาดยักษ์'))
hero('SpinningCaptain',('"A68A5B", "3E5236"','"7C8BA6", "8E1B2C"'))
hero('SpikyAngler',('"3E8E41", "FFB02E"','"E07A2A", "FFB02E"'))
hero('HauntedSwordsman',('"E8E6E0", "CFE8FF"','"9474DC", "D5DBE3"'),('Color = "CFE8FF"','Color = "D5DBE3"'),('Color = "B9D8F0"','Color = "A9A3E0"'))
hero('GoldenChampion',('"FFCD37", "2D7DF5"','"FFCD37", "D8434B"'),('"5A9BFF"','"F0605A"'))
hero('FrostfireProdigy',('"5AD2FF", "FF5F28"','"7FD3F7", "E8782A"'),('"FF7D41"','"E8782A"'))
for p,s in F.items(): assert s.count('Material.Neon')==open(B+os.path.basename(p),encoding='utf-8',newline='').read().count('Material.Neon'); open(R+'/src/'+p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if p in CR else s)
print('wrote',*F)
