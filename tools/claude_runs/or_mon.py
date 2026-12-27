"""or_mon.py [part...] : numbers, one short match. orient = which side of every crescent goes first (scenes and play);
mask = how long it is worn after an R, where it goes during an E, what is left; film _mask_live.json from close by"""
from or_lib import *
import re
CAST=re.search(r"CAST='''(.*?)'''",open('or_video.py',encoding='utf-8').read(),re.S).group(1)
TEAM=re.search(r"TEAM='''(.*?)'''",open('or_all.py',encoding='utf-8').read(),re.S).group(1)
MON='''_G.RqMon={} _G.RqOn=true local M=_G.RqMon local last={}
task.spawn(function() local RS=game:GetService("RunService") while _G.RqOn do RS.RenderStepped:Wait() local seen={}
 for _,m in workspace.ClientVFX:GetChildren() do if m:IsA("Model") and (m.Name:match("^ReaperMoon$") or m.Name:match("^ReaperEclipse$") or m.Name:match("^ReaperWave$") or m.Name:match("^ReaperTwin$") or m.Name:match("^ReaperHalf%d$") or m.Name:match("^ReaperCross")) and not m.Name:match("Core$") and not m.Name:match("Edge$") then
  local tips,plates={},{} for _,q in m:GetChildren() do if q:IsA("BasePart") and q.Position.Y>-60 then table.insert(q.ClassName=="Part" and plates or tips,q) end end
  if #plates>6 then local best,bp=-1,nil for _,q in plates do if q.Size.Z>best then best=q.Size.Z bp=q end end local at=bp.Position local w=bp.Size.Z
   local e=last[m] last[m]=at if e and (at-e).Magnitude>.12 and w>1 then local v=(at-e).Unit local edge,tail=-1e9,1e9 for _,q in plates do edge=math.max(edge,q.Position:Dot(v)+q.Size.Z/2) end
    local wisp=-1e9 local mean=0 for _,q in tips do wisp=math.max(wisp,q.Position:Dot(v)+q.Size.Y/2) mean+=q.Position:Dot(v)/#tips end
    local cam=workspace.CurrentCamera local boss=cam:WorldToScreenPoint(Vector3.new(0,10,-29)) local tm=Vector3.zero for _,q in tips do tm+=q.Position/#tips end
    local a,b=cam:WorldToScreenPoint(at),cam:WorldToScreenPoint(tm) local r=M[m.Name] or {n=0,ok=0,scr=0,gap=1e9} M[m.Name]=r r.n+=1 r.gap=math.min(r.gap,edge-mean) if edge>wisp and edge>mean then r.ok+=1 end
    if (Vector2.new(a.X,a.Y)-Vector2.new(boss.X,boss.Y)).Magnitude<(Vector2.new(b.X,b.Y)-Vector2.new(boss.X,boss.Y)).Magnitude then r.scr+=1 end end end end end end end) return 1'''
WATCH='''local C=game.Players.LocalPlayer.PlayerScripts.Client local CR,SS=require(C.CameraRig),require(C.SkillShow) _G.RqMask=nil _G.RqBad=0
task.spawn(function() local RS=game:GetService("RunService") local on,off,play,hid=nil,nil,0,0 local t0=os.clock() local ok=false
 while os.clock()-t0<WAIT do local dt=RS.RenderStepped:Wait() local m=workspace.ClientVFX:FindFirstChild("ReaperMaskWisps") local k=workspace.ClientVFX:FindFirstChild("ReaperMask") local vis=k and k:FindFirstChildWhichIsA("BasePart").Position.Y>-60
  if m and not SS.Active then on=on or os.clock() play+=dt if not vis then hid+=1 end end if m and SS.Active and vis then _G.RqBad=(_G.RqBad or 0)+1 end if on and not m and not off then off=os.clock() _G.RqMask=string.format("worn %.2f s of play, frames without it %d, seen during another scene %d, wall %.2f",play,hid,_G.RqBad or 0,off-on) end
  if not SS.Active and CLOSE then local b for _,x in workspace.ClientVFX:GetChildren() do local q=x.Name=="OrbHero" and x:FindFirstChild("Body") if q and q.Size.X>1 then b=q end end if b then local f=b.CFrame CR.Override=CFrame.lookAt(f.Position+f.LookVector*9+f.RightVector*-3+Vector3.new(0,2.5,0),f.Position+Vector3.new(0,.6,0)) CR.Fov=50 end end end if CLOSE then CR.Override=nil CR.Fov=70 end end) return 1'''
LEFT='''local t={} for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Reaper") or (d.Parent and d.Parent.Name:match("^Reaper")) then t[d.Name]=(t[d.Name] or 0)+1 end end return game.HttpService:JSONEncode(t)'''
r=Run(); r.play({'cast':CAST,'team':TEAM}); print("match",r.start())
want=sys.argv[1:] or ["orient","mask"]
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
def save(tag): v=vid(False); open(O+f"_{tag}.json","w").write(v[v.index("{"):])
try:
    if "orient" in want:
        r.lua(MON)
        for k in "QE": print(k,r.srv('cast','{lv=6,x=-6,z=20,k="%s"}'%k))
        vid(True); print("street Q",r.srv('team','{k="Q",lv=0}')); save("TQ")
        vid(True); print("R",r.srv('cast','{lv=6,x=-6,z=20,k="R"}')); time.sleep(.6); save("RT")
        print("ORIENT (n frames, edge ahead of every tongue, edge nearer the boss on the screen, smallest lead in studs)\n ",r.lua('_G.RqOn=false return game.HttpService:JSONEncode(_G.RqMon)'))
    if "mask" in want:
        r.lua(WATCH.replace("WAIT","14").replace("CLOSE","false")); r.lua('return game.ReplicatedStorage.RqClient:Invoke("face",13.6)'); vid(True); print("R",r.srv('cast','{lv=0,x=0,z=20,k="R"}')); time.sleep(5.6); save("mask_live")
        print("MASK",r.lua('return tostring(_G.RqMask)'),"left",r.lua(LEFT))
    if "maskE" in want:
        r.lua(WATCH.replace("WAIT","19").replace("CLOSE","false")); r.srv('cast','{lv=0,x=0,z=20,k="R"}'); r.srv('cast','{lv=0,x=0,z=20,k="E"}'); time.sleep(6)
        print("MASK with an E in between",r.lua('return tostring(_G.RqMask)'),"left",r.lua(LEFT))
    r.errors()
finally: r.close()
