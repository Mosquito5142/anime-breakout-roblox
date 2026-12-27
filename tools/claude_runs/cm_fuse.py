"""cm_fuse.py : (G1 CrimsonMoonfall was filmed first) fusions around CrimsonMoon / the fox rig and FoxRascal's R as the lobby previews play them, on video -> b6.jpg"""
from cm_lib import *
import subprocess
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
r=Run(); r.play({}); out=[]
cl=lambda a: r.lua(f'return tostring(game.ReplicatedStorage.RqClient:Invoke({a}))')
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
try:
    for tag,a,w in (("G2",'"fuse2","TwinLegend"',8.5),("G3",'"fuse2","FoxSpiritArrow"',8.5),("G4",'"street","FoxRascal","R"',7.5)):
        vid(True); print(tag,cl(a),flush=True); time.sleep(w); v=vid(False); open(O+f"_{tag}.json","w").write(v[v.index("{"):]); out.append(tag); cl('"abort"'); time.sleep(1.2)
    print("left",r.lua('local t={} for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Moon") or d.Name:match("^Fox") or d.Name:match("^Spirit") then t[d.Name]=1 end end return game.HttpService:JSONEncode(t)'))
    r.errors()
finally: r.close()
def f(k):
    v=json.load(open(O+f"_{k}.json"))["artifacts"]["video"]; d=float(subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",v],capture_output=True,text=True).stdout)
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",v,"-vf",f"fps={14/d},scale=228:-2,tile=7x2","-frames:v","1",O+f"_s_{k}.jpg"]); return Image.open(O+f"_s_{k}.jpg")
with ThreadPoolExecutor(2) as p: L=list(p.map(f,out))
P=Image.new("RGB",(1600,sum(i.height for i in L))); y=0
for i in L: P.paste(i,(0,y)); y+=i.height
P.save(O+'b6.jpg')
