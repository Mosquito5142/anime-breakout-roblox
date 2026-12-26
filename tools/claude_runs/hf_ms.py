from hf_lib import *
m=studio(); r=match_scale(m,HEROES); r.resize((r.width*3,r.height*3),0).save(RAW+"ms_before.png"); print(r.size); m.close()
g="FlameChef CrimsonAvenger GoldenChampion GreenHeir FrostfireProdigy PinkBrawler CurseTyrant BlastHothead RubberCaptain".split()
o=Image.new("RGB",(9*220,4*300))
for i,h in enumerate(g):
    for j,v in enumerate(VIEWS): o.paste(Image.open(f"{RAW}{h}_{v}_before.png").crop((0,50,317,482)).resize((220,300),3),(i*220,j*300))
o.save(RAW+"old.png")
