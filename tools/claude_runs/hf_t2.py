from hf_lib import *
m=studio(); setup(m,open(R+"/src/Client/OrbHero.luau",encoding="utf-8").read())
print(lua(m,'local K=game.ReplicatedStorage.Kit local B=game.ServerStorage["Backup_2026-12-26_HairFix"] for _,k in {"FrostfireProdigy_Hair","FrostfireProdigy_HairL"} do if not B:FindFirstChild(k) then K[k]:Clone().Parent=B end local ok,e=pcall(function() K[k].DoubleSided=true end) if not ok then return e end end return "ds"'))
g="FlameChef GreenHeir GoldenChampion FrostfireProdigy PinkBrawler BlastHothead".split(); rows=[]
for v in VIEWS:
    yaw,(p,l)=VIEWS[v]; stand(m,[(h,yaw) for h in g]); rows.append(shot(m,p,l,6.2,2 if v=="away" else .4).crop((0,60,1920,480)))
stand(m,[("RubberCaptain",0)]*2); a=shot(m,*TOP,6.2,.5); stand(m,[("RubberCaptain",0)]*2,hide=("Hair","Cap")); b=shot(m,*TOP,6.2,.5)
o=Image.new("RGB",(1920,420*5)); [o.paste(r,(0,i*420)) for i,r in enumerate(rows)]; o.paste(a.crop((480,60,1440,480)),(0,1680)); o.paste(b.crop((480,60,1440,480)),(960,1680)); o.save(RAW+"t2.png"); m.close()
