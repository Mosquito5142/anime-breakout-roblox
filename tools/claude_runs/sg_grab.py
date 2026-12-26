"""wind_grab.py <tag> <mark> <t> [t ...] - full-size frames of a recorded run, seconds after the scene began, two per row."""
import sys,json,subprocess,os
R=os.path.dirname(os.path.abspath(__file__))+"/frames_SpottedSurgeonMythic_r1/"; tag,mark=sys.argv[1:3]; ts=sys.argv[3:]
j=json.load(open(R+tag+".json")); s=j["marks"][mark]
fs=[f"{R}_g_{tag}_{mark}_{i}.png" for i in range(len(ts))]
ps=[subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{s+float(t):.3f}","-i",j["video"],"-frames:v","1","-vf","scale=960:-2",f]) for t,f in zip(ts,fs)]
[p.wait() for p in ps]
from PIL import Image
im=[Image.open(f).convert("RGB") for f in fs]; w,h=im[0].size; o=Image.new("RGB",(w*2,h*-(-len(im)//2)))
for i,q in enumerate(im): o.paste(q,(i%2*w,i//2*h))
o.save(f"{R}{tag}_{mark}_big.jpg",quality=90); [os.remove(f) for f in fs]
