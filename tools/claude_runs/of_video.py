"""of_video.py [keys] [level] [x] [z] : one match, each key cast once from (x, z) on video -> orange_rework/_<key>.mp4 path in json, plus a sheet"""
from of_lib import *
import subprocess
keys=sys.argv[1] if len(sys.argv)>1 else "QER"; lv=int(sys.argv[2]) if len(sys.argv)>2 else 0
x,z=(sys.argv[3:5]+["-6","20"])[:2] if len(sys.argv)>4 else ("-6","20")
CAST='''st.awakenLevel=x.lv while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) b.part:SetAttribute("Awaken",x.lv)
for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() e:ClearBallTransform(b) task.wait(.4)
b.x,b.z,b.vx,b.vz=x.x,x.z,5,-20 local sk=st.hero.Skills[x.k] e:PlayScene(p,sk,b,1) task.wait(sk.CastTime+1.3) return string.format("ball %.1f %.1f v %.0f %.0f hearts %d",b.x,b.z,b.vx,b.vz,e.hearts)'''
T_={"Q":1.8,"E":2.2,"R":5.85}
r=Run(); r.play({'cast':CAST}); print("match",r.start()); time.sleep(1.5)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
out={}
try:
    for k in keys:
        vid(True); time.sleep(.3); print(k,r.srv('cast','{lv=%d,x=%s,z=%s,k="%s"}'%(lv,x,z,k))); v=vid(False); out[k]=v[v.index("{"):]
        open(O+f"_{k}_A{lv}.json","w").write(out[k])
    print("left",r.lua('local t={} local neon=0 for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("Model") and d.Name~="OrbHero" then t[d.Name]=(t[d.Name] or 0)+1 end if d:IsA("BasePart") and d.Material==Enum.Material.Neon then neon+=1 end end return game.HttpService:JSONEncode(t).." neon "..neon'))
    r.errors()
finally: r.close()
for k,j in out.items():
    v=json.loads(j)["artifacts"]["video"]
    fps=8 if k!="R" else 5
    n=int((T_[k]+1.9)*fps); 
    subprocess.run(["ffmpeg","-y","-loglevel","error","-i",v,"-vf",f"fps={fps},scale=320:-2,tile=5x{-(-n//5)}","-frames:v","1","-q:v","4",O+f"_{k}_A{lv}.jpg"])
    print(k,v)
