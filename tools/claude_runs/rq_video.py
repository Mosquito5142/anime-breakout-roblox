"""rq_video.py [level] [tag] : one match, two Q casts on video, then frames of the scene and of the form"""
from rq_lib import *
import subprocess,glob,shutil
lv=int(sys.argv[1]) if len(sys.argv)>1 else 0; tag=sys.argv[2] if len(sys.argv)>2 else "v"
CAST='''st.awakenLevel=x if e:GetPrimaryBall(p) then e:GetPrimaryBall(p).part:SetAttribute("Awaken",x) end while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) b.x,b.z,b.vx,b.vz=-6,20,5,-20
local sk=st.hero.Skills.Q e:PlayScene(p,sk,b,1) task.wait(sk.CastTime+4.6) return b.transformBehavior'''
r=Run(); r.play({'cast':CAST}); print("match",r.start()); time.sleep(1.5)
try:
    print(r.lua('game.Players.LocalPlayer:SetAttribute("RqBig","") local seen={} game:GetService("RunService").RenderStepped:Connect(function() for _,d in workspace:GetDescendants() do if d:IsA("Trail") and d.Enabled and not seen[d] then seen[d]=true print("RQTRAIL "..d:GetFullName()) end end end) return 1'))
    print(T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30))[:200]); time.sleep(.5)
    print("cast",r.srv('cast',lv))
    res=T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)); print(res[:900])
    print("left",r.lua('local n,k,sn=0,0,0 for _,d in workspace.ClientVFX:GetDescendants() do if d.Name=="SteamPaint" then n+=1 end if d:IsA("SurfaceAppearance") then k+=1 end if d:IsA("BasePart") and d.Material==Enum.Material.Neon then sn+=1 end end local hat for _,m in workspace.ClientVFX:GetChildren() do local h=m:FindFirstChild("Hat") if h and m:FindFirstChild("Hair") then hat=(hat or "").." "..h.Transparency end end return "pots "..n.." skins "..k.." hats"..tostring(hat)'))
    r.errors()
    v=json.loads(res[res.index("{"):]); open(O+"_last.json","w").write(json.dumps(v))
finally: r.close()
