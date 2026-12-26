"""spec_two.py : two real clients. One fights stage 1 as the surgeon; the other stands in the lobby, then watches, goes
back, watches again, walks into a circle, watches until the match ends. Temporary probes, always removed."""
import sys,time,threading,base64; from sync_check import *
import subprocess
q=lambda s:"[=====["+s+"]=====]"
SERVER='''local STS,Players,RS=game:GetService("StudioTestService"),game:GetService("Players"),game:GetService("ReplicatedStorage")
local BE=require(game.ServerScriptService.Server.BreakoutEngine) local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
local r=Instance.new("RemoteEvent") r.Name="LeakProbe" r.Parent=RS local f=Instance.new("RemoteFunction") f.Name="LeakAsk" f.Parent=RS
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running and not _G.Lose then e.hearts=e.maxHearts if e.bossAI then e.bossAI.hp=math.max(e.bossAI.hp,2000) end for p in e.playerStates do local x=e:GetPrimaryBall(p) if x and not x.strike and x.z>27 then x.z=27 x.vz=-math.abs(x.vz) end end end end)
f.OnServerInvoke=function(p,w) if w=="focus" then return p.ReplicationFocus and p.ReplicationFocus.Name or "none" elseif w=="lose" then _G.Lose=true e:DeductHeart(99) return true elseif w=="fighter" then for q in e.playerStates do return q.Name end
 elseif w=="watchers" then local n=0 for _ in e.watchers do n+=1 end return n end end
local got,errs={},{}
game:GetService("LogService").MessageOut:Connect(function(msg,t) if t==Enum.MessageType.MessageError then if not msg:find("DataStore") then errs[#errs+1]="SERVER "..msg end end end)
r.OnServerEvent:Connect(function(p,s) got[#got+1]=p.Name..":\\n"..s end)
local t0=os.clock() while #Players:GetPlayers()<2 and os.clock()-t0<40 do task.wait(.2) end task.wait(4)
local l=Players:GetPlayers() table.sort(l,function(a,b) return a.Name<b.Name end)
for i,p in l do r:FireClient(p,i==1 and "fight" or "watch") end
t0=os.clock() while #got<2 and os.clock()-t0<80 do task.wait(.2) end
STS:EndTest(#l.." players\\n"..table.concat(got,"\\n").."\\nserver errors="..#errs.." "..table.concat(errs," / "))'''
CLIENT='''local RS,Run=game:GetService("ReplicatedStorage"),game:GetService("RunService") local P=game.Players.LocalPlayer local PG=P:WaitForChild("PlayerGui")
local C=P:WaitForChild("PlayerScripts"):WaitForChild("Client") local errs,out={},{}
game:GetService("LogService").MessageOut:Connect(function(m,t) if t==Enum.MessageType.MessageError then if not m:find('DateTimeLocale') then errs[#errs+1]=m end end end)
local r,ask=RS:WaitForChild("LeakProbe"),RS:WaitForChild("LeakAsk") local L=game.Lighting
local Show,Skill,Rig=require(C:WaitForChild("LobbyShow")),require(C:WaitForChild("SkillShow")),require(C:WaitForChild("CameraRig"))
local function ck(n,c,why) out[#out+1]=(c and "ok   " or "FAIL ")..n..(why~=nil and "  ["..tostring(why).."]" or "") end
r.OnClientEvent:Connect(function(role)
 local Re=RS.Remotes local n={VFXEvent=0,CutsceneEvent=0,BossAttackWarning=0} for k in n do Re[k].OnClientEvent:Connect(function() n[k]+=1 end) end
 local last Re.GameStateUpdate.OnClientEvent:Connect(function(p) last=p end)
 local function cam() return workspace.CurrentCamera end
 if role=="fight" then
  Re.EquipHero:InvokeServer("SpottedSurgeon") Re.QuickStartSolo:FireServer(1) task.wait(3) Re.ToggleSpectate:FireServer(true) task.wait(.6)
  ck("a fighter cannot spectate",last.State=="Playing" and last.Spectating==nil and not PG.Spectate.Overlay.Visible and last.Heal==nil)
  Re.TestEnergy:FireServer(true) local t0=os.clock()
  while os.clock()-t0<50 and last.State=="Playing" do for _,k in {"E","Q","R"} do Re.TriggerUltimate:FireServer(k) task.wait(1.6) end end
  ck("the fighter saw his own scenes: "..n.CutsceneEvent,n.CutsceneEvent>3) ck("fighter 0 errors",#errs==0,table.concat(errs," / "))
  r:FireServer(table.concat(out,"\\n")) return
 end
 local who,tints={},{} local function names(t) local o={} for k,v in t do o[#o+1]=k..'x'..v end table.sort(o) return ' {'..table.concat(o,', '):sub(1,500)..'}' end
 local function arena() local o={} for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA('BasePart') and d.Position.X>-300 and d.Position.Y>-20 and d.Transparency<1 then local t=d while t.Parent~=workspace.ClientVFX do t=t.Parent end o[t.Name]=(o[t.Name] or 0)+1 end end return o end
 local w local function zero() table.clear(who) table.clear(tints) w={cc=0,scene=0,scriptable=0,trauma=0,flash=0,arenaFx=0} for k in n do n[k]=0 end end zero()
 local function sum(t) local s,o=0,{} for k,v in t do s+=v o[#o+1]=k.."="..v end table.sort(o) return s,table.concat(o," ") end
 workspace.ClientVFX.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then task.defer(function() if d.Parent and d.Position.X>-300 and d.Position.Y>-20 then w.arenaFx+=1 local t=d while t.Parent and t.Parent~=workspace.ClientVFX do t=t.Parent end who[t.Name..'/'..d.Name]=(who[t.Name..'/'..d.Name] or 0)+1 end end) end end)
 Run.RenderStepped:Connect(function()
  for _,c in L:GetChildren() do if c:IsA("ColorCorrectionEffect") and c.Name~="Grade" and c.Enabled and (math.abs(c.Saturation)>.01 or math.abs(c.Brightness)>.001 or math.abs(c.Contrast)>.01) then w.cc+=1 tints[c.Name]=(tints[c.Name] or 0)+1 end end
  if Skill.Active then w.scene+=1 end if cam().CameraType==Enum.CameraType.Scriptable then w.scriptable+=1 end if Rig.Trauma>.01 then w.trauma+=1 end
  for _,f in PG.ScreenFX:GetChildren() do if f:IsA("Frame") and f.BackgroundTransparency<.99 then w.flash+=1 end end end)
 local S=PG:WaitForChild("Spectate") local over,btn=S.Overlay,S.WatchHolder local lobby=PG.AnimeBreakoutHUD.LobbyHUD local quests=PG:FindFirstChild("Quests",true)
 local root=P.Character.PrimaryPart local home=root.CFrame
 ck("no button while no match runs",not btn.Visible)
 local t0=os.clock() while not btn.Visible and os.clock()-t0<14 do task.wait(.1) end ck("button once a match runs",btn.Visible,string.format("%.1f s",os.clock()-t0))
 task.wait(3) zero() task.wait(6) local a,at=sum(n) local b,bt=sum(w) ck("NOT watching, 6 s of fighting: nothing reaches the lobby",a==0 and b==w.arenaFx and not Show.InMatch,at.." "..bt..names(who).." standing"..names(arena()))
 for _,j in {1,"true",{},0/0} do Re.ToggleSpectate:FireServer(j) task.wait(.35) end Re.ToggleSpectate:FireServer() task.wait(.5) ck("junk does not start it",last.Spectating==nil)
 local function shown() local o={} for _,g in PG:GetChildren() do if g:IsA("ScreenGui") and g.Enabled then for _,f in g:GetChildren() do if f:IsA("GuiObject") and f.Visible and (f.BackgroundTransparency<1 or #f:GetDescendants()>0) then o[#o+1]=g.Name.."."..f.Name end end end end table.sort(o) return table.concat(o," ") end
 local stood=arena() local before=shown() local subject=cam().CameraSubject
 zero() Re.ToggleSpectate:FireServer(true) t0=os.clock() while not over.Visible and os.clock()-t0<3 do task.wait() end
 ck("overlay is up",over.Visible,string.format("%.2f s",os.clock()-t0)) ck("server loads the arena for them",ask:InvokeServer("focus")=="SpectateFocus")
 task.wait(3) r:SetAttribute("Look",true) task.wait(9)
 a,at=sum(n) ck("watching: effects arrive, cutscenes never",n.VFXEvent>0 and n.CutsceneEvent==0 and w.scene==0,at) ck("camera above the street and still",cam().CameraType==Enum.CameraType.Scriptable and w.trauma==0 and (cam().CFrame.Position-Vector3.new(0,2,0)).Magnitude<200,cam().CFrame.Position)
 ck("no flash; tint only for the blink of a blow",w.flash==0 and w.cc<40,"flash "..w.flash.." cc "..w.cc..names(tints)) ck("lobby HUD hidden, no way to watch twice",not lobby.Visible and not btn.Visible) ck("free to move",P.Character.Humanoid.WalkSpeed>0 and not P.Character.PrimaryPart.Anchored)
 local boss,ball=false,false for _,d in workspace.World.Arena:GetDescendants() do if d:IsA("Model") and d.Name:find("Boss") then boss=true end end ck("hearts and boss from the server",last.BossHP>0 and last.Hearts==last.MaxHearts,last.BossHP.." hp "..last.Hearts.." hearts, "..over.Top.Boss:FindFirstChildWhichIsA("TextLabel").Text) ck("nobody's energy or wallet in it",last.Energy==nil and last.Earned==nil and last.UpNext==nil)
 out[#out+1]="on screen: "..shown()
 local function backCheck(name,wait) task.wait(wait or 1.6) zero() task.wait(1.5) local x,xt=sum(n) local y,yt=sum(w) local c=cam() local same=true for k in arena() do if not stood[k] and k~='FX_Flame' and k~='Part' then same=false end end local left=0 for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("BasePart") and d.Position.X>-300 and d.Position.Y>-20 and d.Transparency<1 then left+=1 end end
  ck(name..": lobby again, nothing left over",x==0 and y==w.arenaFx and same and not over.Visible and lobby.Visible and not Show.InMatch and c.CameraType==Enum.CameraType.Custom and c.CameraSubject==subject and c.FieldOfView==70 and (c.CFrame.Position-root.Position).Magnitude<40,xt.." "..yt.." left "..left.." cam "..c.CameraType.Name.." fov "..c.FieldOfView.." lobby "..tostring(lobby.Visible).." far "..math.floor((c.CFrame.Position-root.Position).Magnitude)..names(who).." standing"..names(arena())) end
 Re.ToggleSpectate:FireServer(false) backCheck("back button") ck("same things on screen as before",shown()==before,shown()==before and "" or before.."  ->  "..shown()) ck("server lets go",ask:InvokeServer("focus")=="none" and ask:InvokeServer("watchers")==0)
 Re.ToggleSpectate:FireServer(true) task.wait(1) ck("watching again",over.Visible)
 local spot=require(RS.Shared.GameConfig).PARTY_CIRCLES[1]
 if spot then P.Character:PivotTo(CFrame.new(spot+Vector3.new(0,4,0))) task.wait(1.5) ck("a gathering circle ends it",not over.Visible and last.State=="Queue",last.State) Re.ToggleSpectate:FireServer(true) task.wait(.6) ck("and none may watch from inside one",not over.Visible) P.Character:PivotTo(home) task.wait(1.2) else out[#out+1]="no circle found" end
 Re.ToggleSpectate:FireServer(true) task.wait(1.2) ck("watching to the end",over.Visible) ask:InvokeServer("lose") backCheck("match over") ck("button gone with the match",not btn.Visible) ck("watcher 0 errors",#errs==0,table.concat(errs," / "))
 r:FireServer(table.concat(out,"\\n"))
end)'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("LeakProbeTemp") if s then s:Destroy() end end '
def peek():
    import win_shot
    for i in range(14):
        time.sleep(3); win_shot.grab(R+f"/tools/claude_runs/spectate_surgeon_fix/win_{i:02d}")
if __name__=="__main__":
    m=mcp_helper.MCP(); m.init()
    lua=lambda c,t=150: mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":t},timeout=t+20))
    try:
        print(lua('local f,e=loadstring('+q(SERVER)+') local g,h=loadstring('+q(CLIENT)+') return tostring(e).." "..tostring(h)'))
        lua(CLEAN+f'local a=Instance.new("Script") a.Name="LeakProbeTemp" a.Source={q(SERVER)} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="LeakProbeTemp" b.Source={q(CLIENT)} b.Parent=game.StarterPlayer.StarterPlayerScripts')
        if "peek" in sys.argv: threading.Thread(target=peek,daemon=True).start()
        t=time.time(); print(lua('return tostring(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"leak"))'),"%.0fs"%(time.time()-t),flush=True); time.sleep(3)
    finally:
        print("cleanup",lua(CLEAN+'return tostring(game.ServerScriptService:FindFirstChild("LeakProbeTemp"))..tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("LeakProbeTemp"))')); m.close()
