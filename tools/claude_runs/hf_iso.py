from hf_lib import *
m=studio(); g=["WindProdigy","CrimsonCaptain","SnowMaiden","SleepyThunder","GoldenDancer","OrangeReaper"]; rows=[]
for tag,h in (("all",()),("noCap",("Cap",)),("noBody",("Body",)),("onlyHair",("Cap","Body")),("noHair",("Hair",))):
    stand(m,[(x,0) for x in g],hide=h); im=shot(m,*TOP,6.2,.7); rows.append(im.crop((0,100,1920,480)))
o=Image.new("RGB",(1920,380*5)); [o.paste(r,(0,i*380)) for i,r in enumerate(rows)]; o.save(RAW+"iso.png")
print(lua(m,'local o={} for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p.Name=="WindProdigy_Hair" or p.Name=="FlameChef_Hair" or p.Name=="Void_Hair" then o[#o+1]=p.Name.." "..p.Material.Name.." refl="..p.Reflectance.." fid="..p.RenderFidelity.Name.." kids="..#p:GetChildren() for _,c in p:GetChildren() do o[#o+1]=c.ClassName..(c:IsA("SurfaceAppearance") and c.ColorMap..c.NormalMap..c.RoughnessMap or "") end end end return table.concat(o,"\\n")'))
m.close()
