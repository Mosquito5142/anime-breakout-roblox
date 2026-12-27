"""of_unit.py : OrangeFighter in a running match: fists on few blocks, E's rebound, the real keys, team casts, copies, the practice street, leftovers"""
from of_lib import *
HEAD='''local out={} local function ck(n,c) out[#out+1]=(c and "ok   " or "FAIL ")..n end
local function ready() while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.03) end return e:GetPrimaryBall(p) end
local function sweep() for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) end
local B={} local hurt=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(d,...) B[#B+1]={d=d,t=e.clock:Now()} return hurt(d,...) end
local G=require(game.ReplicatedStorage.Shared.GameConfig) local A=require(game.ReplicatedStorage.Shared.Awakening) local sm=st.style and st.style.SkillDmgMult or 1
'''
FEW=HEAD+'''for _,lv in {0,2,4,6} do st.awakenLevel=lv local b=ready() e:ClearBallTransform(b) HP.EndStrike(b) sweep()
 local two={e:CreateBlock("Armored",-20,0),e:CreateBlock("Armored",20,-6)} b.x,b.z,b.vx,b.vz=0,20,4,20 table.clear(B) local sk=st.hero.Skills.Q e:PlayScene(p,sk,b,1) while e:IsFrozen() do task.wait() end local t0=e.clock:Now() local z0=b.z local left=nil
 while e.clock:Now()-t0<.75 do task.wait() if not left and b.z<z0-.5 then left=e.clock:Now()-t0 end end
 local want=math.floor(12*sk.Power*A.GetMods("OrangeFighter",lv).SkillDmgMult*sm+.5) local n,first,last=0,nil,nil for _,q in B do if math.abs(q.d-want)<=1 then n+=1 first=first or q.t last=q.t end end
 local dead=0 for _,k in two do dead+=k.destroyed and 1 or 0 end
 ck(string.format("A%d two blocks broken %d, three fists at the boss for %d: %d, over %.2f s, ball leaves after %.2f s",lv,dead,want,n,(last or 0)-(first or 0),left or -1),dead==2 and n==3 and math.abs(last-first-.12)<.05 and left and left>.4 and left<.62)
end e.callbacks.onBossDamaged=hurt e:SpawnInitialLayout() return table.concat(out,"\\n")'''
BLINK=HEAD+'''for _,q in {{0,-10,26},{0,28,30},{2,0,-22},{4,-28,-30},{6,5,10}} do local lv=q[1] st.awakenLevel=lv local b=ready() e:ClearBallTransform(b) HP.EndStrike(b) sweep() e:SpawnInitialLayout() table.clear(B)
 b.x,b.z,b.vx,b.vz=q[2],q[3],5,20 local sk=st.hero.Skills.E local r=lv>=2 and 7 or 5 local ax,az=HP.Aim(e) e:PlayScene(p,sk,b,1) while e:IsFrozen() do task.wait() end local in0=0 for _,k in e.blocks do if not k.destroyed and ((k.x-ax)^2+(k.z-az)^2<=r*r or k.z<=az+6 and math.abs(k.x-ax)<=3) then in0+=1 end end
 local t0=e.clock:Now() local inside,down,far=0,nil,-99 while e.clock:Now()-t0<1 do task.wait() if math.abs(b.x)<8 and math.abs(b.z+34)<5 then inside+=1 end if not b.strike and b.vz>0 then down=down or e.clock:Now()-t0 end far=math.max(far,b.z) end
 local want=math.floor(90*sk.Power*A.GetMods("OrangeFighter",lv).SkillDmgMult*sm+.5)
 ck(string.format("A%d E from (%d,%d): boss %d of %d, blocks left in the blast %d, off the boss after %.2f s, ticks inside him %d, z then up to %.1f",lv,q[2],q[3],B[1] and B[1].d or 0,want,in0,down or -1,inside,far),B[1] and math.abs(B[1].d-want)<=1 and in0==0 and down and down<.35 and inside==0)
end e.callbacks.onBossDamaged=hurt return table.concat(out,"\\n")'''
COPY=HEAD+'''local id,hero=st.heroId,st.hero local b=ready() st.heroId,st.hero="HauntedSwordsman",G.HeroById.HauntedSwordsman b.part:SetAttribute("Hero","HauntedSwordsman") st.awakenLevel=x task.wait(.2)
for _,k in {"Q","E"} do b=ready() e:ClearBallTransform(b) HP.EndStrike(b) sweep() e:SpawnInitialLayout() b.x,b.z,b.vx,b.vz=4,18,4,-20 table.clear(B) local n0=0 for _,q in e.blocks do n0+=q.destroyed and 0 or 1 end
 local sk=table.clone(G.HeroById.OrangeFighter.Skills[k]) sk.Mimic=true e:PlayScene(p,sk,b,1,G.HeroById.OrangeFighter) while e:IsFrozen() do task.wait() end task.wait(1.4) local n1=0 for _,q in e.blocks do n1+=q.destroyed and 0 or 1 end
 ck("copied "..k.." form "..tostring(b.transformBehavior)..", blocks "..n0.." -> "..n1..", boss hits "..#B,#B>0 and n1<n0 and (k=="E" or b.transformBehavior=="CrimsonPowerSurge")) end
st.heroId,st.hero=id,hero b.part:SetAttribute("Hero",id) e.callbacks.onBossDamaged=hurt return table.concat(out,"\\n")'''
TEAM='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end st.awakenLevel=x.lv local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=-6,20,5,-20 e:QuickCast(p,st.hero.Skills[x.k],b) task.wait(1.6) return string.format("%s at %.1f %.1f",tostring(b.transformBehavior),b.x,b.z)'''
FULL='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=4,18,4,-20 st.energy=100 st.awakenLevel=0 return 1'''
LEFT='''local t={} for _,d in workspace.ClientVFX:GetChildren() do if d:IsA("Model") and d.Name~="OrbHero" then t[d.Name]=(t[d.Name] or 0)+1 end end return game.HttpService:JSONEncode(t)'''
WATCH='''local seen,bad={},{} _G.ofc=workspace.ClientVFX.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then task.defer(function() local m=d:FindFirstAncestorWhichIsA("Model") local n=m and m.Name or "" if n:match("^Crimson") or n:match("^Cannon") or n:match("^Surge") or n:match("^Wish") or n:match("^Boss") or n:match("^Blink") then seen[n]=(seen[n] or 0)+1 if d.Material==Enum.Material.Neon then bad[n]=true end end end) end end) _G.ofs=function() return game.HttpService:JSONEncode({seen=seen,neon=bad}) end return 1'''
r=Run(); r.play({'few':FEW,'blink':BLINK,'copy':COPY,'team':TEAM,'full':FULL,'mode':'local b=e:GetPrimaryBall(p) return b and tostring(b.transformBehavior).." energy "..math.floor(st.energy)','heal':'local ai=e.bossAI return tostring(ai and ai.hp)'}); print("match",r.start())
key=lambda k: r.m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyPress","key_code":k}]},timeout=20)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=60))
try:
    r.lua(WATCH); want=sys.argv[1:] or ["rules","copy","keys","team","street"]
    if "rules" in want: print(r.srv('few',0)); print(r.srv('blink',0))
    if "copy" in want: print(r.srv('copy',6))
    if "keys" in want:
        for k,w in (("Q",2.6),("E",2.9),("R",6.6)): r.srv('full',0); key(k); time.sleep(w); print("key",k,r.srv('mode'))
    if "team" in want:
        vid(True); print("team Q",r.srv('team','{k="Q",lv=6}')); print("team E",r.srv('team','{k="E",lv=6}')); v=vid(False); open(O+"_T_A6.json","w").write(v[v.index("{"):])
    time.sleep(1); print("left",r.lua(LEFT)); print(r.lua('return _G.ofs()'))
    if "street" in want:
        r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
        c=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
        print("practice",c("open","OrangeFighter",6))
        for k,w in (("Q",2.4),("E",2.8),("R",6.5)):
            for _ in range(30):
                if c("cast",k)=="true": break
                time.sleep(.3)
            time.sleep(w); print(k,c("info"))
        time.sleep(1); print("close",c("close")); time.sleep(.5); print("left",r.lua(LEFT))
    r.errors()
finally: r.close()
