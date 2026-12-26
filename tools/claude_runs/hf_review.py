"""hf_review.py <tag> - แผ่นตรวจคัตซีน R: ฮีโร่ละ 12 เฟรม แผ่นละ 6 ตัว -> hairfix_raw/review_<tag>_N.jpg"""
import subprocess,glob; from hf_lib import *; from concurrent.futures import ThreadPoolExecutor
tag=sys.argv[1]; J=[]; N=12; W,H=320,142
for f in sorted(glob.glob(RAW+f"scene_{tag}/*.json"),key=os.path.getmtime):
    j=json.load(open(f)); ks=list(j["marks"]); D=float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",j["video"]],capture_output=True,text=True).stdout)
    for i,h in enumerate(ks):
        n=(j["marks"][ks[i+1]] if i+1<len(ks) else D)-j["marks"][h]-.5
        if n<3: print("short",h,round(n,1)); continue
        J=[q for q in J if q[0]!=h]+[(h,k,j["video"],j["marks"][h]+.35+(n-.9)*k/(N-1)) for k in range(N)]
def go(a): subprocess.run(["ffmpeg","-y","-v","error","-ss",f"{a[3]:.2f}","-i",a[2],"-frames:v","1","-vf",f"scale=640:-2,format=yuvj420p","-q:v","3",f"{RAW}scene_{tag}/rv_{a[0]}_{a[1]}.jpg"])
with ThreadPoolExecutor(5) as e: list(e.map(go,J))
have={a[0] for a in J}; print("missing",[h for h in HEROES if h not in have])
for s in range(6):
    o=Image.new("RGB",(6*W,12*H)); d=ImageDraw.Draw(o)
    for r,h in enumerate(HEROES[s*6:s*6+6]):
        for k in range(N):
            f=f"{RAW}scene_{tag}/rv_{h}_{k}.jpg"
            if h in have and os.path.exists(f): o.paste(Image.open(f).resize((W,H),3),(k%6*W,(r*2+k//6)*H))
        d.text((4,r*2*H+3),h,fill="red",font=F); d.line((0,r*2*H,o.width,r*2*H),fill="red")
    o.save(f"{RAW}review_{tag}_{s}.jpg",quality=90)
