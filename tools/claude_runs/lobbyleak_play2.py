import time,threading; from sync_check import *
m=mcp_helper.MCP(); m.init()
def lua(c,dm="Client",t=60): return mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":dm,"code":c,"timeout":t},timeout=t+20))
if "Client" not in mcp_helper.text_of(m.tool("get_studio_state")): m.tool("start_stop_play",{"is_start":True},timeout=60); time.sleep(8)
# 1. FireMatch: server side, with stand-in remotes and the real method
print("FIREMATCH",lua('''local E=require(game.ServerScriptService.Server.BreakoutEngine) local B=require(game.ServerScriptService.Server.BossAI)
local me=game.Players:GetPlayers()[1] local gone={Parent=nil,Name="left"} local sent={}
local fake={FireClient=function(_,p,...) sent[#sent+1]=p.Name.."("..select("#",...)..")" end,FireAllClients=function() sent[#sent+1]="ALL!" end}
local function go(st) sent={} E.FireMatch({playerStates=st},fake,"Power",{}) return "["..table.concat(sent,",").."]" end
return "in match: "..go({[me]={}}).."  lobby only: "..go({}).."  me+left: "..go({[me]={},[gone]={}}).."  only left: "..go({[gone]={}})''',"Server"))
# 2. a whole engine and boss without this player: nothing may arrive at the lobby client; then with them: it must
eng='''local S=game.ServerScriptService.Server local E,B,H=require(S.BreakoutEngine),require(S.BossAI),require(game.ReplicatedStorage.Shared.HeroPowers)
local T=require(game.ReplicatedStorage.Shared.TeamRules) local me=game.Players:GetPlayers()[1]
local rules=T.For(1) local e=E.new(%s,{onBossDamaged=function() end,onDefeat=function() end},rules) e.running=true
local b=B.new(e,e.playerStates,{onBossDefeated=function() end}) b.running=true
e:DeductHeart(1) e:HealHeart(1) b:Show("X",{}) b:Warn({Type="X"}) b:OnPhase2() e:FireMatch(require(game.ReplicatedStorage.Shared.Remotes).CutsceneEvent,{}) require(S.FusionSpecials).Fx(e,"x",0,0,Color3.new(),nil) return "ok"'''
count='local n={} local cs={} for _,k in {"VFXEvent","CutsceneEvent","BossAttackWarning"} do n[k]=0 cs[#cs+1]=game.ReplicatedStorage.Remotes[k].OnClientEvent:Connect(function() n[k]+=1 end) end task.wait(3) for _,c in cs do c:Disconnect() end return `VFX={n.VFXEvent} Cutscene={n.CutsceneEvent} Warning={n.BossAttackWarning}`'
def during(server,client,delay=1):
    m2=mcp_helper.MCP(); m2.init(); r=[]
    t=threading.Thread(target=lambda:(time.sleep(delay),r.append(mcp_helper.text_of(m2.tool("execute_luau",{"datamodel_type":"Server","code":server},timeout=60))))); t.start(); o=lua(client); t.join(); m2.close(); return r,o
print("STATE",lua('return tostring(workspace.CurrentCamera.CameraType)'))
print("ENGINE without me",during(eng%"{}",count)); print("ENGINE with me   ",during(eng%"{[me]={}}",count))
# 3. where lobby rings come from, and the PlayerModule warning
print("RINGS",lua('local o={} local c=workspace.ClientVFX.DescendantAdded:Connect(function(d) if d.Name=="FX_Ring" then task.defer(function() o[#o+1]=("%d,%d,%d"):format(d.Position.X,d.Position.Y,d.Position.Z) end) end end) task.wait(5) c:Disconnect() local C=require(game.ReplicatedStorage.Shared.GameConfig) return table.concat(o," | ").."  lobby="..tostring(C.LOBBY_ORIGIN).." arena="..tostring(C.ARENA_ORIGIN).." me="..tostring(game.Players.LocalPlayer.Character:GetPivot().Position).." PlayerModule="..tostring(game.Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule"))'))
# 4. leaving in the middle of R with both time stops on
print(lua('local Re=game.ReplicatedStorage.Remotes Re.EquipHero:InvokeServer("HauntedSwordsman") Re.QuickStartSolo:FireServer(1) task.wait(1) Re.TestEnergy:FireServer(true) task.wait(4.5) return "in match "..tostring(workspace.CurrentCamera.CameraType)'))
srv='''local R=game.ReplicatedStorage.Remotes local at=Vector3.new(0,2,10)
R.VFXEvent:FireAllClients("Power",{Kind="timestop",Duration=5,Position=at,Color=Color3.new(1,0,0)}) R.VFXEvent:FireAllClients("Power",{Kind="timestop",Tone="gold",Duration=5,Position=at,Color=Color3.new(1,0,0)})
task.wait(.6) R.GameStateUpdate:FireAllClients({State="Lobby"}) return "sent lobby"'''
print("LEAVE",during(srv,'''local R=game.ReplicatedStorage.Remotes local L=game.Lighting local got local c=R.CutsceneEvent.OnClientEvent:Connect(function(d) got=d.SkillId end)
local function look() local o={} for _,x in L:GetChildren() do if x:IsA("ColorCorrectionEffect") and x.Name~="Grade" then o[#o+1]=("%s on=%s s=%.2f b=%.2f"):format(x.Name,tostring(x.Enabled),x.Saturation,x.Brightness) end end return table.concat(o,"; ").." | vfx="..#workspace.ClientVFX:GetDescendants().." cam="..tostring(workspace.CurrentCamera.CameraType) end
local seen={} local function mark(s) seen[#seen+1]=s..": "..look() end local done
local g=R.GameStateUpdate.OnClientEvent:Connect(function(p) if p.State=="Lobby" and not done then done=true for i=1,3 do game:GetService("RunService").RenderStepped:Wait() end mark("3 frames after") end end)
for i=1,20 do R.TriggerUltimate:FireServer("R") task.wait(.1) if got then break end end
local t=os.clock() while not done and os.clock()-t<8 do if os.clock()-t>1 then seen[1]="before: "..look() end task.wait() end task.wait(1.5) mark("1.5s after") c:Disconnect() g:Disconnect() return tostring(got).."\\n"..table.concat(seen,"\\n")''',3))
con=mcp_helper.text_of(m.tool("get_console_output")); print("\n".join(l for l in con.splitlines() if any(k in l.lower() for k in ("attempt","error","[skillshow]","infinite")))[-1500:])
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
