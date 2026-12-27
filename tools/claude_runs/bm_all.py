"""bm_all.py : one session, everything the VioletErasure rework could touch"""
from bm_lib import *
import re,threading
src=open('bm_video.py',encoding='utf-8').read(); CAST=re.search(r"CAST='''(.*?)'''",src,re.S).group(1)
r=Run(); r.play({'cast':CAST,'full':'while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=4,18,4,-20 st.energy=100 st.awakenLevel=0 return 1','mode':'return string.format("energy %d frozen %s blocks %d",st.energy,tostring(e:IsFrozen()),#e.blocks)'}); print("match",r.start()); time.sleep(1)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
cl=lambda *a: r.lua('local v=game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) if x is not None else "nil" for x in a)+') return tostring(v)')
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally:
        v=vid(False); open(O+f"_R_{tag}.json","w").write(v[v.index("{"):])
LEFT='''local t={} for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Mage") then t[d.Name]=(t[d.Name] or 0)+1 end end local n=0 for _,b in workspace.World.Arena.Blocks:GetDescendants() do if b:IsA("BasePart") and b.LocalTransparencyModifier>0 then n+=1 end end return game.HttpService:JSONEncode(t).." hidden blocks "..n.." cam "..tostring(workspace.CurrentCamera.FieldOfView)'''
try:
    for k,lv,x,z,tag in (("R",0,-6,20,"a"),("R",6,21,30,"b"),("R",4,-20,-12,"c"),("Q",0,-6,20,None),("E",0,-6,20,None),("Q",6,-6,20,None),("E",6,-6,20,None)):
        cl("watch",True); f=lambda: r.srv('cast','{lv=%d,x=%d,z=%d,k="%s"}'%(lv,x,z,k))
        print(f"{k} A{lv} ({x},{z})",film(tag,f) if tag else f(),"|",cl("watch",False),"| left",r.lua(LEFT),flush=True)
    r.srv('full',0); r.m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyPress","key_code":"R"}]},timeout=20); time.sleep(1); print("key R after 1 s:",r.srv('mode'),"scene",cl("busy")); time.sleep(6)
    r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
    print("practice",cl("open","BlindfoldMage",6))
    for k,w in (("Q",2.2),("E",2.4),("R",6.6)):
        for _ in range(30):
            if cl("cast",k)=="true": break
            time.sleep(.3)
        time.sleep(w); print(" street",k,cl("info"),r.lua(LEFT))
    for _ in range(30):
        if cl("cast","R")=="true": break
        time.sleep(.3)
    time.sleep(2.6); print("closed in the middle of R:",cl("close")); time.sleep(.6); print(" left",r.lua(LEFT),"active",cl("busy"))
    print("fusion street",cl("open2","BlindfoldMage","CurseTyrant")); print("DomainClash",film("clash",lambda: cl("fuse","DomainClash"))); print(" close",cl("close"),r.lua(LEFT))
    r.errors()
finally: r.close()
