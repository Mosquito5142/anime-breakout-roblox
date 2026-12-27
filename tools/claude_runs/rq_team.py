"""rq_team.py : the team's Q (no scene) at awakening 6 on video, then the practice street as the player sees it"""
from rq_lib import *
LEFT='''local n,skins,neon,neonIn=0,0,0,"" for _,d in workspace.ClientVFX:GetDescendants() do if d.Name=="SteamPaint" or d.Name:match("^Joint") then n+=1 end if d:IsA("SurfaceAppearance") and d.Parent.Name~="SteamWarm" then skins+=1 end end
local hat,body="none","" for _,m in workspace.ClientVFX:GetChildren() do if m.Name=="OrbHero" and m:FindFirstChild("Hat") and m.Hat.Size.X>1 then hat="hat "..m.Hat.Transparency.." arm "..m.ArmR.Color:ToHex() end end
return n.." paint parts, "..skins.." pink skins, "..hat..", ClientVFX children "..#workspace.ClientVFX:GetChildren()'''

r=Run(); r.play({'quick':'''while not e:GetPrimaryBall(p) or e:IsFrozen() do task.wait(.05) end st.awakenLevel=6 local b=e:GetPrimaryBall(p) b.part:SetAttribute("Awaken",6) b.x,b.z,b.vx,b.vz=-6,20,5,-20
 local froze=false e:QuickCast(p,st.hero.Skills.Q,b) local t0=os.clock() while not b.transformBehavior and os.clock()-t0<2 do task.wait() end local t1=os.clock() while b.transformBehavior and os.clock()-t1<8 do froze=froze or e:IsFrozen() task.wait() end
 return string.format("wait %.2f form %.2f froze %s",t1-t0,os.clock()-t1,tostring(froze))'''}); print("match",r.start())
try:
    vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=60))
    vid(True); print("team Q",r.srv('quick')); v=vid(False); time.sleep(1.4); print(r.lua(LEFT)); open(O+"_last.json","w").write(v[v.index("{"):])
    r.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(4) return 1')
    print("street",r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke("street","RubberCaptain","Q"))')); time.sleep(1.5)
    vid(True); time.sleep(8); v=vid(False); open(O+"_street.json","w").write(v[v.index("{"):]); print(r.lua(LEFT))
    r.errors()
finally: r.close()
