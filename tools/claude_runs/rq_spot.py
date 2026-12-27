"""rq_spot.py : the scene of Q from several places on the street, one picture each, and the lights around"""
from rq_lib import *
import subprocess
SP=[(-8,20),(-8,-14),(6,-21),(0,6),(18,-8)]
r=Run(); r.play({'cast':'''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() local b=e:GetPrimaryBall(p) b.x,b.z,b.vx,b.vz=x[1],x[2],0,-1 e:PlayScene(p,st.hero.Skills.Q,b,1) task.wait(2.2) e:ClearBallTransform(b) task.wait(.5) return 1'''})
print("match",r.start()); time.sleep(2)
try:
    for x,z in SP:
        print((x,z),r.lua(f'''local s=0 local o="" for _,l in workspace:GetDescendants() do if l:IsA("PointLight") and l.Enabled then local p=l.Parent local at=p:IsA("Attachment") and p.WorldPosition or p:IsA("BasePart") and p.Position local d=at and (at-Vector3.new({x},4,{z})).Magnitude if d and d<l.Range then s+=l.Brightness*(1-d/l.Range)^2 if not p.Name:find("LightAnchor") then o..=p:GetFullName().." b"..l.Brightness.." r"..l.Range.." d"..math.floor(d).."; " end end end end return string.format("sum %.2f ",s)..o'''))
    vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=60))
    vid(True)
    for x,z in SP: r.srv('cast','{%d,%d}'%(x,z))
    v=vid(False); open(O+"_spot.json","w").write(v[v.index("{"):]); r.errors()
finally: r.close()
V=json.load(open(O+"_spot.json"))["artifacts"]["video"]
subprocess.run(["ffmpeg","-y","-loglevel","error","-i",V,"-vf","fps=4,scale=320:-2,tile=4x10","-frames:v","1","-q:v","3",O+"_a.jpg"])
