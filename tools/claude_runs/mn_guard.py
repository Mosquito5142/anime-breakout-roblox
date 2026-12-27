"""mn_guard.py save|expire : the four live holes: save = a ball really falls past the paddle (one and two charges), a scene over the holes, leaving the match; expire = the full 20 s"""
from mn_lib import *
import threading
CASTE='''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) st.awakenLevel=0 e:ClearBallTransform(b) b.x,b.z,b.vx,b.vz=-6,14,4,-20 if x then e:PlayScene(p,st.hero.Skills.E,b,1) while e:IsFrozen() do task.wait() end else e:QuickCast(p,st.hero.Skills.E,b) end return "up, saves "..#e.powers._voidSaves'''
DROP='''setauto(false) while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end local b=e:GetPrimaryBall(p) e:ClearBallTransform(b) HP.EndStrike(b) st.x=-22 b.x,b.z,b.vx,b.vz=x,30,0,24 local n=#e.balls local top,saved=0,nil local t0=os.clock() while os.clock()-t0<1.2 do st.x=-22 if b.z>top then top=b.z end if not saved and b.z<0 then saved=string.format("%.2f s at x %.1f z %.1f",os.clock()-t0,b.x,b.z) end if saved then break end task.wait() end setauto(true)
return string.format("fell to z %.1f, balls %d -> %d, out again: %s, charges left %d",top,n,#e.balls,tostring(saved),(function() local c=0 for _,s in e.powers._voidSaves do if (s.left or 0)>0 then c+=1 end end return c end)())'''
SEE='''local n,vis,bad,off=0,0,0,0 local cam=workspace.CurrentCamera for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("BasePart") and d.Name=="VoidInk" then n+=1 if d.Position.Y>-50 then vis+=1 end if d.Material==Enum.Material.Neon then bad+=1 end end end return string.format("%d parts, %d in view, neon %d",n,vis,bad)'''
r=Run(); r.play({'e':CASTE,'drop':DROP}); print("match",r.start()); time.sleep(1)
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally: v=vid(False); open(O+f"_{tag}.json","w").write(v[v.index("{"):])
try:
    if "save" in sys.argv:
        print(r.srv('e','true')); time.sleep(.5); print("standing",r.lua(SEE)); r.shot("_live"); 
        print("SAVE",film("SAVE",lambda: (r.srv('drop','9'),time.sleep(1.2))[0])); print("after",r.lua(SEE),flush=True)
        print(r.srv('e','false'),r.srv('e','false')); time.sleep(.6); print("two charges",r.lua(SEE))
        print("SAVE 1 of 2",r.srv('drop','-20')); time.sleep(1.2); print("after",r.lua(SEE)); print("SAVE 2 of 2",r.srv('drop','20')); time.sleep(1.2); print("after",r.lua(SEE),flush=True)
        print(r.srv('e','false')); time.sleep(.5)
        r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1'); print("left the match",r.lua(SEE))
    if "expire" in sys.argv:
        t=time.time(); print(r.srv('e','false')); out=[]
        while time.time()-t<24: out.append(f"{time.time()-t:.1f}s {r.lua(SEE).split(',')[1]}"); time.sleep(.9 if time.time()-t>17 else 3)
        print(" | ".join(out)); print("end",r.lua(SEE),r.lua('local t={} for _,d in workspace.ClientVFX:GetChildren() do if d.Name:match("Void") then t[#t+1]=d.Name end end return "models "..#t'))
    r.errors()
finally: r.close()
