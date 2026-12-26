import re; from hf_lib import *
OLD="RubberCaptain TriplePirate FlameChef BlazingBrother MaskedNinja CrimsonAvenger FoxRascal CrimsonMoon BlindfoldMage PinkBrawler ShadowSummoner CurseTyrant GreenHeir BlastHothead FrostfireProdigy GoldenChampion".split()
s=open(R+"/src/Client/OrbHero.luau",encoding="utf-8").read()
s1=re.sub(r" hairLift = [\d.]+, hairScale = Vector3.new\([^)]*\),","",s)
m=studio(); setup(m,s1); rows=[]
for hide in ((),("Cap","CapL")):
  for v in ("away","toward","front"):
    r=[]
    for a in (0,8):
        yaw,(p,l)=VIEWS[v]; g=OLD[a:a+8]; stand(m,[(h,yaw) for h in g],hide=hide,gap=6.2); im=shot(m,p,l,8.4,.4); r+=[t.crop((0,60,t.width,520)) for t in tiles(im,8,6.2,8.4)]
    rows.append(r)
w,h=rows[0][0].size
for k in (0,1):
    o=Image.new("RGB",(8*w,6*h)); [[o.paste(t,(i*w,j*h)) for i,t in enumerate(r[k*8:k*8+8])] for j,r in enumerate(rows)]; o.save(RAW+f"var{k}.png")
setup(m); m.close()
