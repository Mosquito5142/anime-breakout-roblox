"""or_video.py [keys] [level] [x] [z] [tag] : one match, each key cast once from (x, z) on video -> orange_reaper_rework/_<key>_<tag>.json, and the scene's own console errors"""
from or_lib import *
keys=sys.argv[1] if len(sys.argv)>1 else "R"; lv=int(sys.argv[2]) if len(sys.argv)>2 else 0
x,z=(sys.argv[3],sys.argv[4]) if len(sys.argv)>4 else ("-6","20"); tag=sys.argv[5] if len(sys.argv)>5 else f"A{lv}"
CAST='''st.awakenLevel=x.lv while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) b.part:SetAttribute("Awaken",x.lv)
for _,k in e.blocks do if not k.destroyed then k.destroyed=true k.part:Destroy() end end table.clear(e.blocks) e:SpawnInitialLayout() e:ClearBallTransform(b) task.wait(.4)
b.x,b.z,b.vx,b.vz=x.x,x.z,5,-20 local sk=st.hero.Skills[x.k] local n0=0 for _,q in e.blocks do n0+=q.destroyed and 0 or 1 end local dmg,at=0,nil local t0=e.clock:Now() local r0=os.clock() local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(d,...) dmg+=d at=at or os.clock()-r0 return cb(d,...) end
e:PlayScene(p,sk,b,1) task.wait(sk.HitAt+.15) local n1=0 for _,q in e.blocks do n1+=q.destroyed and 0 or 1 end local d1=dmg task.wait(sk.CastTime-sk.HitAt+1.2) e.callbacks.onBossDamaged=cb local n2=0 for _,q in e.blocks do n2+=q.destroyed and 0 or 1 end return "end "..n2..string.format(" blocks %d -> %d, boss %d, first at %.2f s (hit %.2f cast %.2f)",n0,n1,d1,at or -1,sk.HitAt,sk.CastTime)'''
r=Run(); r.play({'cast':CAST}); print("match",r.start()); time.sleep(1.5)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
try:
    for k in keys:
        r.lua('return game.ReplicatedStorage.RqClient:Invoke("watch",true)'); vid(True); time.sleep(.3); print(k,r.srv('cast','{lv=%d,x=%s,z=%s,k="%s"}'%(lv,x,z,k))); v=vid(False)
        open(O+f"_{k}_{tag}.json","w").write(v[v.index("{"):]); print("during scene:",r.lua('return game.ReplicatedStorage.RqClient:Invoke("watch",false)'))
    print("left",r.lua('local t={} for _,d in workspace.ClientVFX:GetChildren() do local n=d.ClassName.." "..d.Name t[n]=(t[n] or 0)+1 end return game.HttpService:JSONEncode(t)'))
    r.errors()
finally: r.close()
