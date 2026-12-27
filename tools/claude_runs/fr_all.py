"""fr_all.py : one session, everything the FoxRascal rework could touch: levels and places, copies, real keys, practice street, closing in mid-scene, fusion street, leftovers"""
from fr_lib import *
import re
src=open('fr_video.py',encoding='utf-8').read(); CAST=re.search(r"CAST='''(.*?)'''",src,re.S).group(1)
COPY='''local G=require(game.ReplicatedStorage.Shared.GameConfig) local id,hero=st.heroId,st.hero while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.03) end local b=e:GetPrimaryBall(p)
st.heroId,st.hero="HauntedSwordsman",G.HeroById.HauntedSwordsman b.part:SetAttribute("Hero","HauntedSwordsman") st.awakenLevel=x.lv task.wait(.2) e:ClearBallTransform(b) HP.EndStrike(b) b.x,b.z,b.vx,b.vz=4,18,4,-20
for _,q in e.blocks do if not q.destroyed then q.destroyed=true q.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout()
local n0,d=0,0 for _,q in e.blocks do n0+=q.destroyed and 0 or 1 end local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(v,...) d+=v return cb(v,...) end
local sk=table.clone(G.HeroById.FoxRascal.Skills[x.k]) sk.Mimic=true e:PlayScene(p,sk,b,1,G.HeroById.FoxRascal) while e:IsFrozen() do task.wait() end task.wait(1.4) local n1=0 for _,q in e.blocks do n1+=q.destroyed and 0 or 1 end
e.callbacks.onBossDamaged=cb st.heroId,st.hero=id,hero b.part:SetAttribute("Hero",id) return string.format("blocks %d -> %d boss %d",n0,n1,d)'''
FULL='while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=4,18,4,-20 st.energy=100 st.awakenLevel=0 return 1'
r=Run(); r.play({'cast':CAST,'copy':COPY,'full':FULL,'mode':'return string.format("energy %d frozen %s",st.energy,tostring(e:IsFrozen()))'}); print("match",r.start()); time.sleep(1)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
cl=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally:
        v=vid(False); open(O+f"_{tag}.json","w").write(v[v.index("{"):])
LEFT='''local t={} for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Fox") or d.Name:match("^Spirit") or d.Name=="SpiritFox" then t[d.Name]=(t[d.Name] or 0)+1 end end local n=0 for _,b in workspace.World.Arena.Blocks:GetDescendants() do if b:IsA("BasePart") and b.LocalTransparencyModifier>0 then n+=1 end end return game.HttpService:JSONEncode(t).." hidden blocks "..n.." cam "..math.floor(workspace.CurrentCamera.FieldOfView)'''
def street(k):
    for _ in range(40):
        if cl("cast",k)=="true": return
        time.sleep(.25)
    print("  street cast refused",k)
want=sys.argv[1:] or ["casts","copy","keys","street"]
try:
    if "casts" in want:
        for k,lv,x,z,tag in (("Q",6,-6,20,"Q_a6"),("E",6,-6,20,"E_a6"),("R",0,-6,20,"R_a"),("R",6,-20,-12,"R_a6"),("Q",0,21,30,None),("E",0,-20,-10,None),("Q",3,-20,-12,None),("E",4,21,30,None)):
            cl("watch",True); f=lambda: r.srv('cast','{lv=%d,x=%d,z=%d,k="%s"}'%(lv,x,z,k))
            print(f"{k} A{lv} ({x},{z})",film(tag,f) if tag else f(),"|",cl("watch",False),"| left",r.lua(LEFT),flush=True)
    if "copy" in want:
        for k,lv in (("Q",0),("E",0),("Q",6),("E",6)):
            f=lambda: r.srv('copy','{k="%s",lv=%d}'%(k,lv)); print("copy",k,lv,film("C"+k+"_a",f) if lv==0 else f(),r.lua(LEFT),flush=True)
    if "keys" in want:
        for k,w in (("Q",2.4),("E",2.8),("R",6.2)):
            r.srv('full',0); r.m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyPress","key_code":k}]},timeout=20); time.sleep(.8); print("key",k,r.srv('mode'),"scene",cl("busy"),flush=True); time.sleep(w)
    if "street" in want:
        r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
        print("practice",cl("open","FoxRascal",6))
        for k,w in (("Q",2.4),("E",2.8),("R",6.4)): street(k); time.sleep(w); print(" street",k,cl("info"),r.lua(LEFT),flush=True)
        for k,w in (("Q",.6),("E",.8),("R",2.4)):
            street(k); time.sleep(w); print(" closed in the middle of",k,cl("close")); time.sleep(.6); print("  left",r.lua(LEFT),"active",cl("busy")); cl("open","FoxRascal",0)
        cl("close"); print("fusion street",cl("open2","FoxRascal","CrimsonAvenger"),cl("fuse","FoxSpiritArrow"),cl("close"),r.lua(LEFT))
    r.errors()
finally: r.close()
