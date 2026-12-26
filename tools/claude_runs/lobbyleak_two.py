"""Two real clients: one fights stage N as HauntedSwordsman, the other stands in the lobby. Temporary probes, always removed."""
import sys,time; from sync_check import *
m=mcp_helper.MCP(); m.init()
def lua(c,t=150): return mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":t},timeout=t+20))
SERVER='''local STS,Players,RS=game:GetService("StudioTestService"),game:GetService("Players"),game:GetService("ReplicatedStorage")
local r=Instance.new("RemoteEvent") r.Name="LeakProbe" r.Parent=RS
local got,errs={},{}
game:GetService("LogService").MessageOut:Connect(function(msg,t) if t==Enum.MessageType.MessageError then if not msg:find("DataStore") then errs[#errs+1]="SERVER "..msg end end end)
r.OnServerEvent:Connect(function(p,s) got[#got+1]=p.Name..": "..s end)
local t0=os.clock() while #Players:GetPlayers()<2 and os.clock()-t0<40 do task.wait(.2) end task.wait(4)
local l=Players:GetPlayers() table.sort(l,function(a,b) return a.Name<b.Name end)
for i,p in l do r:FireClient(p,i==1 and "fight" or "watch",STAGE) end
t0=os.clock() while #got<2 and os.clock()-t0<70 do task.wait(.2) end
STS:EndTest(#l.." players\\n"..table.concat(got,"\\n").."\\nserver errors="..#errs.." "..table.concat(errs," / "))'''
CLIENT='''local RS,Run=game:GetService("ReplicatedStorage"),game:GetService("RunService") local P=game.Players.LocalPlayer
local C=P:WaitForChild("PlayerScripts"):WaitForChild("Client") local errs={}
game:GetService("LogService").MessageOut:Connect(function(m,t) if t==Enum.MessageType.MessageError then errs[#errs+1]=m end end)
local r=RS:WaitForChild("LeakProbe") local L=game.Lighting
local Show,Skill,Rig=require(C:WaitForChild("LobbyShow")),require(C:WaitForChild("SkillShow")),require(C:WaitForChild("CameraRig"))
r.OnClientEvent:Connect(function(role,stage)
 local Re=RS.Remotes local n={VFXEvent=0,CutsceneEvent=0,BossAttackWarning=0} for k in n do Re[k].OnClientEvent:Connect(function() n[k]+=1 end) end
 local w={cc=0,scene=0,scriptable=0,trauma=0,override=0,frames=0,flash=0,arenaFx=0} local names={}
 workspace.ClientVFX.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then task.defer(function() if d.Parent and d.Position.X>-300 and d.Position.Y>-20 then w.arenaFx+=1 end end) end end)
 Run.RenderStepped:Connect(function() w.frames+=1
  for _,c in L:GetChildren() do if c:IsA("ColorCorrectionEffect") and c.Name~="Grade" and c.Enabled and (math.abs(c.Saturation)>.01 or math.abs(c.Brightness)>.001 or math.abs(c.Contrast)>.01) then w.cc+=1 names[c.Name]=true end end
  if Skill.Active then w.scene+=1 end if workspace.CurrentCamera.CameraType==Enum.CameraType.Scriptable then w.scriptable+=1 end
  if Rig.Trauma>.01 then w.trauma+=1 end if Rig.Override then w.override+=1 end
  for _,f in P.PlayerGui.ScreenFX:GetChildren() do if f:IsA("Frame") and f.BackgroundTransparency<.99 then w.flash+=1 end end end)
 local function say() local o={} for k,v in n do o[#o+1]=k.."="..v end for k,v in w do o[#o+1]=k.."="..v end table.sort(o) local c={} for k in names do c[#c+1]=k end return table.concat(o," ").." ["..table.concat(c,",").."] InMatch="..tostring(Show.InMatch) end
 local extra=""
 if role=="fight" then
  Re.EquipHero:InvokeServer("HauntedSwordsman") Re.QuickStartSolo:FireServer(stage) task.wait(2) Re.TestEnergy:FireServer(true) task.wait(4)
  for _,k in {"Q","E","R"} do local at=n.CutsceneEvent for i=1,20 do Re.TriggerUltimate:FireServer(k) task.wait(.2) if n.CutsceneEvent>at then break end end task.wait(2.6) end task.wait(1)
 else
  task.wait(14) extra=" | LOBBY "..say() 
  if stage==2 then -- the practice street, while the friend fights on
   local a=w.scene Show.PreviewSkill("StarDelinquent","R",function() end) task.wait(3.2) local tint=nil
   local t=os.clock() while os.clock()-t<8 do if L:FindFirstChild("PhantomTimeStop") then tint=true break end task.wait() end
   extra..=" | PREVIEW sceneFrames="..(w.scene-a).." preview="..tostring(Rig.Preview).." timestop seen="..tostring(tint)
   task.wait(.4) Show.Abort() task.wait(.1) extra..=" after close: tint="..tostring(L:FindFirstChild("PhantomTimeStop")).." override="..tostring(Rig.Override).." preview="..tostring(Rig.Preview).." cam="..workspace.CurrentCamera.CameraType.Name
  elseif stage==3 then
   local F=require(RS.Shared.Fusion) local pair for _,p in F.Pairs do pair=p break end local a=w.scene Show.PreviewFusion(pair,function() end) task.wait(7) extra..=" | FUSION PREVIEW "..tostring(pair.Id).." sceneFrames="..(w.scene-a) Show.Abort() task.wait(.1) extra..=" cam="..workspace.CurrentCamera.CameraType.Name end
 end
 r:FireServer(role..(extra~="" and extra or " "..say()).." errors="..#errs.." "..table.concat(errs," / "))
end)'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("LeakProbeTemp") if s then s:Destroy() end end '
q=lambda s:"[=====["+s+"]=====]"
try:
    for st in sys.argv[1:]:
        lua(CLEAN+f'local a=Instance.new("Script") a.Name="LeakProbeTemp" a.Source={q(SERVER.replace("STAGE",st))} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="LeakProbeTemp" b.Source={q(CLIENT)} b.Parent=game.StarterPlayer.StarterPlayerScripts')
        t=time.time(); print("=== STAGE",st,lua('return tostring(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"leak"))'),"%.0fs"%(time.time()-t),flush=True); time.sleep(3)
finally:
    print("cleanup",lua(CLEAN+'return tostring(game.ServerScriptService:FindFirstChild("LeakProbeTemp"))..tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("LeakProbeTemp"))')); m.close()
