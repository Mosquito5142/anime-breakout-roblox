"""rq_unit.py : rules and fairness of the steam form in a running match"""
from rq_lib import *
HEAD='''local out={} local function ck(n,c) out[#out+1]=(c and "ok   " or "FAIL ")..n end local PZ=34
local function ready() while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end return e:GetPrimaryBall(p) end
local function sweep() for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) end
local vfx={} e.FireMatch=function(s,r,kind,d,...) if kind=="Power" and d.Kind=="steamblink" then d.t=e.clock:Now() vfx[#vfx+1]=d elseif kind=="SkillLaunch" or kind=="SkillStrike" then vfx.old=true end return getmetatable(e).__index.FireMatch(s,r,kind,d,...) end
'''
RULES=HEAD+'''for _,lv in {0,1,2,6} do st.awakenLevel=lv local b=ready() e:ClearBallTransform(b) sweep() e:SpawnInitialLayout() table.clear(vfx) b.x,b.z,b.vx,b.vz=-10,22,3,20
 local sk=st.hero.Skills.Q e:PlayScene(p,sk,b,1) local f0=os.clock() while e:IsFrozen() do task.wait() end local cast=os.clock()-f0 local t0=e.clock:Now() local hits0,first,maxz,moves,lx,lz=nil,nil,-99,0,b.x,b.z
 while e.clock:Now()-t0<6 do task.wait() if b.transformBehavior and not hits0 then hits0=b.transformHitsLeft end if not first and b.z<-20 then first=e.clock:Now()-t0 end maxz=math.max(maxz,b.z) if b.x~=lx or b.z~=lz then moves+=1 end lx,lz=b.x,b.z if hits0 and not b.transformBehavior then break end end
 local form=e.clock:Now()-t0 local n,strong,met=#vfx,0,{} local gap,short=0,9 for i,d in vfx do if type(i)=="number" then if d.Strong and not d.First then strong+=1 end met[d.Met or "air"]=(met[d.Met or "air"] or 0)+1 if i>1 then local g=d.t-vfx[i-1].t gap=math.max(gap,g) short=math.min(short,g) end end end
 ck(string.format("A%d scene %.2f s, form %.2f s, first blow after %.3f s",lv,cast,form,first or -1),math.abs(form-(lv>=1 and 4.5 or 4))<.12 and first and first<.08 and math.abs(cast-2)<.1)
 ck(string.format("A%d %d blinks (%d ball moves), %.3f-%.3f s apart, strong %d, %s",lv,n,moves,short,gap,strong,game.HttpService:JSONEncode(met)),strong==(lv>=2 and 11 or 9) and moves<=n+1 and short>=.1 and gap<=.2 and not vfx.old)
 ck("A"..lv.." back to normal",b.transformDamageMult==1 and b.transformSpeedMult==1 and b.part:GetAttribute("Mode")=="" and b.radius==b.baseRadius)
end e.FireMatch=nil return table.concat(out,"\\n")'''
FAIR=HEAD+'''st.awakenLevel=0 sweep() local lost=0 local ded=e.DeductHeart e.DeductHeart=function(s,n) lost+=n end setauto(false)
local function fall(x,z,vx,catch) local b=ready() e:ClearBallTransform(b) HP.EndStrike(b) b.x,b.z,b.vx,b.vz=x,z,vx,30 lost=0 table.clear(vfx)
 local sk=table.clone(st.hero.Skills.Q) e:BeginTransform(b,p,{Behavior="StretchPunchChain",Duration=4},Color3.new(1,.5,.6),1.4,1.5) b.transformHitsLeft=9 b.blinkAt=0 b.vz=30 b.steerAt=1e9 
 local t0=e.clock:Now() local lz,jump,stand,caught,reached=b.z,0,0,false,nil local step=0
 while e.clock:Now()-t0<3 and b.part.Parent do local before,bt=b.z,e.clock:Now() task.wait() if b.z>before then jump=math.max(jump,b.z-before) if before<33 and b.z>33 then step+=1 end end
  if b.z>29 and b.z<33 then stand+=e.clock:Now()-bt reached=reached or e.clock:Now()-t0 if catch then st.x=math.clamp(b.x+4,-23,23) end end if b.vz<0 then caught=true break end end
 local met=vfx[#vfx] return {jump=jump,stand=stand,caught=caught,lost=lost,time=reached or -1,met=met and met.Met} end
for _,c in {{0,10,0},{-20,12,14},{20,16,-20},{8,20,3},{0,29,0},{-12,31,5}} do local r=fall(c[1],c[2],c[3],true) ck(string.format("falls from z %d: longest hop %.1f, waits %.2f s, caught by a shield that arrives late: %s, hearts lost %d",c[2],r.jump,r.stand,tostring(r.caught),r.lost),r.caught and r.lost==0 and r.jump<8 and r.met=="paddle") end
local r=fall(21,10,0,false) ck(string.format("nobody there: stood %.2f s at the shields first, then lost %d",r.stand,r.lost),r.stand>=.14 and r.lost==1 and r.jump<8) setauto(true)
e.DeductHeart=nil e.FireMatch=nil task.wait(1) return table.concat(out,"\\n")'''
if __name__=="__main__":
    r=Run(); r.play({'rules':RULES,'fair':FAIR,'measure':open(R+'/tools/claude_runs/rq_measure.py',encoding='utf-8').read().split("TEST='''")[1].split("'''")[0].replace("N=4","N=3")}); print("match",r.start())
    try:
        
        for k in sys.argv[1:] or ['rules','fair']: print(r.srv(k,0))
        r.errors()
    finally: r.close()
