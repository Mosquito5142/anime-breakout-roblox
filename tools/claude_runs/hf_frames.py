"""hf_frames.py <tag> <Hero> <chunk> t1 t2 ... - ดึงเฟรมจากวิดีโอคัตซีน"""
import subprocess; from hf_lib import *
def frames(tag,chunk,h,ts,pre=""):
    j=json.load(open(RAW+f"scene_{tag}/{chunk}.json")); ps=[];o=[]
    for t in ts:
        f=f"{RAW}scene_{tag}/{pre}{h}_{t:.2f}.jpg"; o.append(f); ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{j['marks'][h]+t:.2f}","-i",j["video"],"-frames:v","1","-vf","scale=960:-2","-q:v","3",f]))
    [p.wait() for p in ps]; return o
def grid(fs,path,cols=4,w=480,lab=None):
    ims=[Image.open(f) for f in fs if os.path.exists(f)]; h=int(w*ims[0].height/ims[0].width); o=Image.new("RGB",(cols*w,-(-len(ims)//cols)*h)); d=ImageDraw.Draw(o)
    for i,im in enumerate(ims): o.paste(im.resize((w,h),3),(i%cols*w,i//cols*h)); d.text((i%cols*w+5,i//cols*h+3),(lab or [os.path.basename(f)[:-4] for f in fs])[i],fill="red",font=F)
    o.save(path); print(path)
if __name__=="__main__":
    a=sys.argv; grid(frames(a[1],a[3],a[2],[float(x) for x in a[4:]]),RAW+"frames.jpg")
