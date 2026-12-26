"""hf_cut.py - แผ่นก่อน/หลังคัตซีน: SilverAssassin กับ StarDelinquent"""
from hf_lib import *; from hf_frames import frames
R_=[("SilverAssassin",(1.25,1.4,1.7,2.0),"PolearmFighter","StarDelinquent",(250,40,730,365)),("StarDelinquent",(.6,.7,.8,.9),"StarDelinquent","RubberCaptain",(180,20,700,372))]
W,H=460,311; o=Image.new("RGB",(4*W,4*(H+30)),"white"); d=ImageDraw.Draw(o); r=0
for h,ts,b,a,c in R_:
    for tag,ch in (("before",b),("after",a)):
        for i,f in enumerate(frames(tag,ch,h,ts,"cut_")):
            o.paste(Image.open(f).crop(c).resize((W,H),3).point(lambda v:min(255,int((v/255)**.75*255))),(i*W,r*(H+30)+30)); d.text((i*W+W-90,r*(H+30)+3),f"{ts[i]:.2f}s",fill="#333",font=F)
        d.text((6,r*(H+30)+3),f"{tag.upper()}  {h} (R)",fill="#b00020" if tag=="before" else "#0a7a2f",font=F); r+=1
o.save(OUT+"cutscene_hair_before_after.png")
a=Image.open(RAW+"ms_before.png"); b=Image.open(RAW+"ms_after.png").resize(a.size,0) if 0 else Image.open(RAW+"ms_after.png"); w=max(a.width,b.width); o=Image.new("RGB",(w,a.height+b.height+72),"white"); d=ImageDraw.Draw(o); d.text((6,6),"BEFORE - true match camera distance (all 36)",fill="#b00020",font=F); o.paste(a,(0,36)); d.text((6,42+a.height),"AFTER - true match camera distance (all 36)",fill="#0a7a2f",font=F); o.paste(b,(0,72+a.height)); o.save(OUT+"match_scale_before_after.png")
