from hf_lib import *
tag="after"; F_=sys.argv[1:] or HEROES
m=studio(); setup(m,open(R+"/src/Client/OrbHero.luau",encoding="utf-8").read())
print(lua(m,'local l={} for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p.Name:match("_Hair") or p.Name:match("_Hat$") then l[#l+1]=p end end local d=false task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(l) d=true end) local t=os.clock() while not d and os.clock()-t<15 do task.wait(.1) end return tostring(d)'))
n=int(os.environ.get("PART","0")); G_=F_[(n-1)*12:n*12] if n else F_
capture(m,G_,tag,per=4,warm=2.6)
m.close()
