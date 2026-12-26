from hf_lib import *
m=studio(); setup(m); print(light(m)); capture(m,HEROES,"before"); m.close()
for v in VIEWS:
    ims=[Image.open(f"{RAW}{h}_{v}_before.png") for h in HEROES]; w,h=ims[0].size; print(w,h)
    for k in (0,1):
        o=Image.new("RGB",(6*w,3*(h//1+26)),"white"); d=ImageDraw.Draw(o)
        for i,im in enumerate(ims[k*18:k*18+18]): x,y=i%6*w,i//6*(h+26); o.paste(im,(x,y+26)); d.text((x+4,y),HEROES[k*18+i],fill="black",font=F)
        o.save(f"{RAW}grid_{v}_{k+1}.png")
