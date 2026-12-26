from hf_lib import *
m=studio(); g=["WindProdigy","SnowMaiden"]
stand(m,[("WindProdigy",0),("WindProdigy",math.pi),("CrimsonCaptain",0)]); a=shot(m,*TOP,6.2,4); b=match_scale(m,["WindProdigy","CrimsonCaptain","CheckeredBlade"])
a.crop((460,60,1460,560)).save(RAW+"t1.png"); b.resize((b.width*3,b.height*3),0).save(RAW+"t1b.png"); m.close()
