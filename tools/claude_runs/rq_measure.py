"""rq_measure.py [n] : what one Q is worth on the ordinary street, at A0 and A6 (works before and after the rework)"""
from rq_lib import *
TEST='''st.awakenLevel=x local sums={} local N=4
local hurt=e.callbacks.onBossDamaged local boss,hits=0,0 e.callbacks.onBossDamaged=function(d,...) boss+=d hits+=1 end
for i=1,N do
 while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) b.x,b.z,b.vx,b.vz=(i-3)*8,20,5,-20
 for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() local live=0 for _,k in e.blocks do if not k.destroyed then live+=k.hp end end
 st.energy=0 boss,hits=0,0 local sk=st.hero.Skills.Q e:PlayScene(p,sk,b,1) task.wait(sk.CastTime+.05) local t0=e.clock:Now() local over
 while e.clock:Now()-t0<4.7 do task.wait() if not over and b.transformBehavior~="StretchPunchChain" and e.clock:Now()-t0>.2 then over=e.clock:Now()-t0 end if not b.part.Parent then break end end
 local l2=0 for _,k in e.blocks do if not k.destroyed then l2+=k.hp end end
 sums[i]=string.format("boss %d in %d, block hp %d, energy %.0f, form %.2f",boss,hits,live-l2,st.energy,over or -1)
end e.callbacks.onBossDamaged=hurt return table.concat(sums," | ")'''
r=Run(); r.play({'measure':TEST}); print("match",r.start())
try:
    for lv in (0,6): print(f"A{lv}",r.srv('measure',lv))
    r.errors()
finally: r.close()
