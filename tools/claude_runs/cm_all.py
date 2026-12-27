"""cm_all.py : one session, everything the CrimsonMoon rework could touch: levels and places, copies, real keys, practice street, closing in mid-scene, fusion street, leftovers"""
from cm_lib import *
import re
src=open('cm_video.py',encoding='utf-8').read(); CAST=re.search(r"CAST='''(.*?)'''",src,re.S).group(1)
COPY='''local G=require(game.ReplicatedStorage.Shared.GameConfig) local id,hero=st.heroId,st.hero while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.03) end local b=e:GetPrimaryBall(p)
st.heroId,st.hero="HauntedSwordsman",G.HeroById.HauntedSwordsman b.part:SetAttribute("Hero","HauntedSwordsman") st.awakenLevel=x.lv task.wait(.2) e:ClearBallTransform(b) HP.EndStrike(b) b.x,b.z,b.vx,b.vz=4,18,4,-20
for _,q in e.blocks do if not q.destroyed then q.destroyed=true q.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout()
local n0,d=0,0 for _,q in e.blocks do n0+=q.destroyed and 0 or 1 end local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(v,...) d+=v return cb(v,...) end
local sk=table.clone(G.HeroById.CrimsonMoon.Skills[x.k]) sk.Mimic=true e:PlayScene(p,sk,b,1,G.HeroById.CrimsonMoon) while e:IsFrozen() do task.wait() end task.wait(1.4) local n1=0 for _,q in e.blocks do n1+=q.destroyed and 0 or 1 end
e.callbacks.onBossDamaged=cb st.heroId,st.hero=id,hero b.part:SetAttribute("Hero",id) return string.format("blocks %d -> %d boss %d",n0,n1,d)'''
FULL='while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=4,18,4,-20 st.energy=100 st.awakenLevel=0 return 1'
BURN='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) for _,q in e.blocks do if not q.destroyed then q.destroyed=true q.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() e:ClearBallTransform(b) task.wait(.3)
st.awakenLevel=0 for _,q in e.blocks do q.hp=40 q.maxHp=40 end if not x.all then for _,q in e.blocks do if math.abs(q.x)>4 or q.z>-6 then q.moonFire=nil else q.hp=41 end end end b.x,b.z,b.vx,b.vz=0,20,3,-20
local log,seen,far,n={}, {},0,0 local D=e.DamageBlock local hits={} e.DamageBlock=function(s,q,dmg,...) hits[q]=hits[q] or {} table.insert(hits[q],string.format("%.2f:%d",s.clock:Now(),dmg)) return D(s,q,dmg,...) end
local boss=0 local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(d,...) boss+=d return cb(d,...) end
e:LandSkill(p,st.hero.Skills.Q,st.hero.Color,0,-29,b,0) local t0=e.clock:Now() if x.few then task.wait(.05) end local peak,last=0,0
while e.clock:Now()-t0<9.5 do b.z=30 b.vz=0 b.vx=0 local c=0 for _,q in e.blocks do if q.moonBurn and not q.destroyed then c+=1 if not seen[q] then local best=99 for o in seen do best=math.min(best,math.sqrt((o.x-q.x)^2+(o.z-q.z)^2)) end seen[q]=true n+=1 if e.clock:Now()-t0>.9 then far=math.max(far,best) end end end end peak=math.max(peak,c) if c>0 then last=e.clock:Now()-t0 end
 if x.few and not x.done and e.clock:Now()-t0>.75 then x.done=true local kept=false for _,q in e.blocks do if q.moonBurn then if kept then q.moonBurn=nil q.moonFire=nil q.part:SetAttribute("MoonBurn",nil) seen[q]=nil n-=1 end kept=true end end peak=0 end task.wait() end
e.DamageBlock=nil e.callbacks.onBossDamaged=cb local eg,most="",0 for q,h in hits do if #h>most then most=#h eg=table.concat(h," ") end end local attr=0 for _,q in e.blocks do if q.part and q.part.Parent and q.part:GetAttribute("MoonBurn") then attr+=1 end end b.vz=-20
return string.format("ever alight %d of %d, peak %d, out after %.2f s, longest spread jump %.1f, most hits on one block %d [%s], boss %d, attributes left %d",n,#e.blocks,peak,last,far,most,eg,boss,attr)'''
TEAM='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) for _,q in e.blocks do if not q.destroyed then q.destroyed=true q.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() e:ClearBallTransform(b) task.wait(.3) st.awakenLevel=x.lv b.part:SetAttribute("Awaken",x.lv) b.x,b.z,b.vx,b.vz=-6,18,3,-20
local n0,n1=0,0 for _,q in e.blocks do n0+=q.destroyed and 0 or 1 end local steps,rad={},0 local W=e.DamageWhere local cb=e.callbacks.onBossDamaged local boss,nb=0,0 e.callbacks.onBossDamaged=function(d,...) boss+=d nb+=1 return cb(d,...) end e:QuickCast(p,st.hero.Skills[x.k],b) task.wait(x.k=="Q" and 2.2 or 1.4) e.callbacks.onBossDamaged=cb for _,q in e.blocks do n1+=q.destroyed and 0 or 1 end return string.format("blocks %d -> %d, boss %d in %d blows",n0,n1,boss,nb)'''
BAL='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) for _,q in e.blocks do if not q.destroyed then q.destroyed=true q.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() e:ClearBallTransform(b) task.wait(.3) st.awakenLevel=x.lv or 0 b.x,b.z,b.vx,b.vz=x.x,x.z,0,0
local L=table.clone(e.blocks) local x0,z0=x.x,math.max(x.z,4) local tx,tz=0-x0,-29-z0 local n=math.sqrt(tx*tx+tz*tz) local function off(q) return math.abs((q.x-x0)*tz-(q.z-z0)*tx)/n end local pos={} for _,q in L do pos[q]=off(q) end
local boss=0 local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(d,...) boss+=d return cb(d,...) end
local sk=st.hero.Skills.Q if x.scene then e:PlayScene(p,sk,b,1) else e:QuickCast(p,sk,b) end local t0 local out={} local lit={} local lanes,nl,far=0,0,0 for _,q in L do if pos[q]<=6.5 then lanes+=1 end end
local w0=os.clock() local marks={.8,1.7,2.6,3.4,4.3,8} local i=1 t0=nil
while i<=#marks and os.clock()-w0<14 do if t0 then b.x,b.z,b.vx,b.vz=26,30,0,0 else b.x,b.z,b.vx,b.vz=x.x,x.z,0,0 end local any=false for _,q in L do if q.moonFire then any=true if not lit[q] then lit[q]=true if pos[q]>6.5 then nl+=1 far=math.max(far,pos[q]) end end end end
 if not t0 and (any or e.powers._moonFlames) then t0=e.clock:Now() end if t0 and e.clock:Now()-t0>=marks[i] then local inn,o,bu=0,0,0 for _,q in L do if q.destroyed then if pos[q]<=6.5 then inn+=1 else o+=1 end elseif q.moonBurn then bu+=1 end end out[#out+1]=string.format("+%.1fs lane gone %d outside gone %d burning %d",marks[i],inn,o,bu) i+=1 end task.wait() end
e.callbacks.onBossDamaged=cb local a=0 for _,q in e.blocks do if q.part and q.part:GetAttribute("MoonBurn") then a+=1 end end local left=0 for _,q in L do if not q.destroyed then left+=1 end end b.vz=-20
return string.format("%d blocks, %d in lane | %s | spread to %d outside (farthest %.1f from the middle) | left %d | boss %d | attrs %d flames %s",#L,lanes,table.concat(out,"; "),nl,far,left,boss,a,tostring(e.powers._moonFlames~=nil))'''
r=Run(); r.play({'bal':BAL,'burn':BURN,'team':TEAM,'cast':CAST,'copy':COPY,'full':FULL,'mode':'return string.format("energy %d frozen %s",st.energy,tostring(e:IsFrozen()))'}); print("match",r.start()); time.sleep(1)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
cl=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally:
        v=vid(False); open(O+f"_{tag}.json","w").write(v[v.index("{"):])
LEFT='''local t={} for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Moon") or d.Name:match("^Spirit") or d.Name=="SpiritFox" then t[d.Name]=(t[d.Name] or 0)+1 end end local n=0 for _,b in workspace.World.Arena.Blocks:GetDescendants() do if b:IsA("BasePart") and b.LocalTransparencyModifier>0 then n+=1 end end return game.HttpService:JSONEncode(t).." hidden blocks "..n.." cam "..math.floor(workspace.CurrentCamera.FieldOfView)'''
def street(k):
    for _ in range(40):
        if cl("cast",k)=="true": return
        time.sleep(.25)
    print("  street cast refused",k)
want=sys.argv[1:]
try:
    for name,L in (("fin",(("Q",0,-6,20,"Q_a"),("E",0,-6,20,"E_a"),("R",0,-6,20,"R_a"),("Q",0,-20,-12,"Q_far"),("R",4,-6,20,"R_a4"))),("c1",(("Q",6,-6,20,"Q_a6"),("E",2,-6,20,"E_a2"),("E",6,-6,20,"E_a6"))),("c2",(("R",4,-6,20,"R_a4"),("R",5,8,28,None),("R",6,-20,-12,"R_a6"))),("c3",(("Q",0,21,30,None),("E",0,-20,-10,"E_far"),("Q",3,-20,-12,"Q_far"),("E",3,21,30,None)))):
        if name not in want: continue
        for k,lv,x,z,tag in L:
            cl("watch",True); f=lambda: r.srv('cast','{lv=%d,x=%d,z=%d,k="%s"}'%(lv,x,z,k))
            print(f"{k} A{lv} ({x},{z})",film(tag,f) if tag else f(),"|",cl("watch",False),"| left",r.lua(LEFT),flush=True)
    if "bal" in want:
        for tag,a in (("bal","x=0,z=20,scene=true"),(None,"x=0,z=20"),(None,"x=-20,z=26"),(None,"x=20,z=-12,lv=6")): f=lambda: r.srv('bal','{%s}'%a); print("BAL",a,film(tag,f) if tag else f(),r.lua(LEFT),flush=True)
    if "burn" in want:
        print("BURN all",film("burn",lambda: r.srv('burn','{all=true}')),r.lua(LEFT),flush=True)
        print("BURN from one",r.srv('burn','{all=true,few=true}'),r.lua(LEFT),flush=True)
    if "team" in want:
        for k,lv in (("Q",0),("E",0),("E",2),("E",3)): print("no scene",k,lv,film("T"+k+str(lv),lambda: r.srv('team','{k="%s",lv=%d}'%(k,lv))),r.lua(LEFT),flush=True)
    if "copy" in want:
        for k,lv in (("Q",0),("E",0),("Q",6),("E",6)):
            f=lambda: r.srv('copy','{k="%s",lv=%d}'%(k,lv)); print("copy",k,lv,film("C"+k+"_a",f) if lv==0 else f(),r.lua(LEFT),flush=True)
    if "keys" in want:
        for k,w in (("Q",2.4),("E",2.8),("R",6.2)):
            r.srv('full',0); r.m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyPress","key_code":k}]},timeout=20); time.sleep(.8); print("key",k,r.srv('mode'),"scene",cl("busy"),flush=True); time.sleep(w)
    if "street" in want or "fuse" in want:
        r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
        if "street" in want:
         print("practice",cl("open","CrimsonMoon",6))
         for k,w in (("Q",2.4),("E",2.8),("R",6.4)): street(k); time.sleep(w); print(" street",k,cl("info"),r.lua(LEFT),flush=True)
         for k,w in (("Q",.6),("E",.8),("R",2.4)):
             street(k); time.sleep(w); print(" closed in the middle of",k,cl("close")); time.sleep(.6); print("  left",r.lua(LEFT),"active",cl("busy")); cl("open","CrimsonMoon",0)
        if "fuse" in want:
            print("open",cl("open2","CrimsonMoon","CrimsonAvenger"),film("F1",lambda: cl("fuse","CrimsonMoonfall")),cl("close"),r.lua(LEFT))
            print("open",cl("open2","OrangeFighter","CrimsonMoon"),film("F2",lambda: cl("fuse","TwinLegend")),cl("close"),r.lua(LEFT))
            print("open",cl("open2","FoxRascal","CrimsonAvenger"),film("F3",lambda: cl("fuse","FoxSpiritArrow")),cl("close"),r.lua(LEFT))
            print("open",cl("open","FoxRascal",0)); film("fox",lambda:(street("R"),time.sleep(6.4))); print(cl("close"),r.lua(LEFT))
    r.errors()
finally: r.close()
