"""hf_zoom.py <tag> Hero:t,t,t ... - เฟรมซูมสว่างขึ้น ไว้ดูผมดำบนฟ้าดำ"""
import glob; from hf_lib import *; from hf_frames import frames; from PIL import ImageEnhance
tag=sys.argv[1]; fs=[]
for a in sys.argv[2:]:
    h,t=a.split(":"); ch=[f for f in sorted(glob.glob(RAW+f"scene_{tag}/*.json"),key=os.path.getmtime) if h in json.load(open(f))["marks"]][-1]; fs+=frames(tag,os.path.basename(ch)[:-5],h,[float(x) for x in t.split(",")])
W=480; o=Image.new("RGB",(4*W,-(-len(fs)//4)*300)); d=ImageDraw.Draw(o)
for i,f in enumerate(fs):
    im=Image.open(f); im=im.crop((180,30,780,405)).resize((W,300),3).point(lambda v:min(255,int((v/255)**.55*255))); o.paste(im,(i%4*W,i//4*300)); d.text((i%4*W+4,i//4*300+3),os.path.basename(f)[:-4],fill="red",font=F)
o.save(RAW+"zoom.jpg")
