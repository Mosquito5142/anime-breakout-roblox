"""cs_coop.py : สองไคลเอนต์จริงในแมตช์เดียว ไม้เพื่อนต้องเทา ไม้เราสีเดิม ไม่มี "▼ คุณ" (สโตร์ในหน่วยความจำ โพรบชั่วคราวลบทุกครั้ง)"""
import sys,time,threading,glob,os
import cs_push,win_shot
from cs_push import R,mcp_helper
O=R+'/tools/claude_runs/coop_starter/'
q=lambda s:"[=====["+s+"]=====]"
SERVER='''local STS,Players,RS=game:GetService("StudioTestService"),game:GetService("Players"),game:GetService("ReplicatedStorage")
local r=Instance.new("RemoteEvent") r.Name="CsProbe" r.Parent=RS local f=Instance.new("RemoteFunction") f.Name="CsAsk" f.Parent=RS
local BE=require(game.ServerScriptService.Server.BreakoutEngine) local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running then e.hearts=e.maxHearts if e.bossAI then e.bossAI.hp=math.max(e.bossAI.hp,2000) end end end)
local function fx() return workspace.World.Arena.Effects end
f.OnServerInvoke=function(p,w,x) local n="EnergyPaddle_"..tostring(x)
 if w=="look" then local b=fx():FindFirstChild(n) return b and {b.Color,b.TextureID,b.Transparency,b.Glow.Color,b.Glow.Transparency,b.PointLight.Enabled}
 elseif w=="reset" then local b=fx()[n] b.Color=Color3.new(1,0,0) b.Glow.Color=Color3.new(0,1,0) b.Transparency=0.05 return true
 elseif w=="recreate" then local b=fx()[n] local c=b:Clone() b:Destroy() task.wait(.2) c.Parent=fx() return true elseif w=="drop" then fx()[n]:Destroy() return true end end
local got,errs={},{}
game:GetService("LogService").MessageOut:Connect(function(m,t) if t==Enum.MessageType.MessageError and not m:find("DateTimeLocale") and not m:find("Cannot Teleport in the current Studio context") then errs[#errs+1]=m end end)
r.OnServerEvent:Connect(function(p,s) got[#got+1]=p.Name..":\\n"..s end)
local t0=os.clock() while #Players:GetPlayers()<2 and os.clock()-t0<40 do task.wait(.2) end task.wait(4)
local l=Players:GetPlayers() table.sort(l,function(a,b) return a.Name<b.Name end)
for i,p in l do r:FireClient(p,i,l[3-i].UserId) end
t0=os.clock() while #got<2 and os.clock()-t0<60 do task.wait(.2) end
STS:EndTest(#l.." players\\n"..table.concat(got,"\\n").."\\nserver errors="..#errs.." "..table.concat(errs," / "))'''
CLIENT='''local RS=game:GetService("ReplicatedStorage") local P=game.Players.LocalPlayer local PG=P:WaitForChild("PlayerGui")
local errs,out={},{} game:GetService("LogService").MessageOut:Connect(function(m,t) if t==Enum.MessageType.MessageError and not m:find("DateTimeLocale") and not m:find("Cannot Teleport in the current Studio context") then errs[#errs+1]=m end end)
local r,ask=RS:WaitForChild("CsProbe"),RS:WaitForChild("CsAsk")
local function ck(n,c,why) out[#out+1]=(c and "  ok   " or "  FAIL ")..n..(why~=nil and "  ["..tostring(why).."]" or "") end
local function hex(c) return "#"..c:ToHex() end
local function sat(c) local _,s=c:ToHSV() return s end
local function marker() for _,root in {workspace,PG} do for _,d in root:GetDescendants() do if d.Name=="SelfPaddleMarker" or d:IsA("TextLabel") and (d.Text=="▼" or d.Text=="คุณ" or d.Text:find("▼ คุณ")) then return d:GetFullName() end end end end
r.OnClientEvent:Connect(function(who,mate) local fine,why=xpcall(function()
 local Re=RS.Remotes local last Re.GameStateUpdate.OnClientEvent:Connect(function(p) last=p end)
 local pop=PG:WaitForChild("StarterGift") local w0=os.clock() while not pop.Enabled and os.clock()-w0<10 do task.wait(.1) end ck("lobby popup offers the gift",pop.Enabled,string.format("%.1f s",os.clock()-w0)) if who==2 then pop.Enabled=false end
 P.Character:PivotTo(CFrame.new(RS and Vector3.new(-900,4,-1)+Vector3.new(who*2-3,0,0))) task.wait(1) Re.SetCircleSize:FireServer(2)
 local t0=os.clock() while not (last and last.State=="Playing") and os.clock()-t0<25 do task.wait(.1) end ck("in the match",last and last.State=="Playing",string.format("%.0f s",os.clock()-t0)) task.wait(1.5)
 local fx=workspace.World.Arena.Effects local n="EnergyPaddle_"..mate
 local function grey(name) local b=fx:FindFirstChild(n) if not b then ck(name.." (paddle there)",false) return end local g=b.Glow
  ck(name,sat(b.Color)<.1 and sat(g.Color)<.1 and b.TextureID=="" and b.Transparency>.2 and not b.PointLight.Enabled and g.Material==Enum.Material.SmoothPlastic,hex(b.Color).." glow "..hex(g.Color).." tr "..string.format("%.2f",b.Transparency)) end
 grey("mate's paddle is grey") local bar=workspace.ClientVFX.LocalPaddle.Bar local sv=ask:InvokeServer("look",P.UserId)
 ck("own paddle: server's colours and texture",bar.Color==sv[1] and bar.TextureID==sv[2] and bar.TextureID~="" and bar.Transparency==0 and bar.Glow.Color==sv[4] and sat(bar.Glow.Color)>.3,"glow "..hex(bar.Glow.Color))
 local hl=bar:FindFirstChild("SelfPaddleHighlight") local moved=false if hl then for i=1,40 do local a=hl.OutlineTransparency task.wait() moved=moved or hl.OutlineTransparency~=a or not hl.Enabled end end ck("one still gold outline",hl~=nil and not moved)
 ck("no marker anywhere",marker()==nil,marker()) ck("popup is gone in the match",not pop.Enabled) ck("leave button shown",PG.MatchExitAndFocus.LeaveMatchBtn.Visible)
 local s2=ask:InvokeServer("look",mate) ck("server still has the mate's own colours",s2[2]~="" and sat(s2[4])>.3 and s2[6]==true,hex(s2[4]))
 r:SetAttribute("Look",true) task.wait(7)
 if who==1 then ask:InvokeServer("reset",mate) task.wait(.6) grey("server resets colours mid-match: grey again") ask:InvokeServer("recreate",mate) task.wait(.8) grey("paddle recreated: grey again") local tags=0 for _,d in fx:GetDescendants() do if d.Name=="TeammateTag" then tags+=1 end end ck("one name tag",tags==1,tags) ask:InvokeServer("drop",mate) end
 task.wait(who==1 and 0 or 3)
 if who==2 then Re.LeaveMatch:FireServer() task.wait(2.5) ck("leaver: back in the lobby, button hidden",last.State~="Playing" and not PG.MatchExitAndFocus.LeaveMatchBtn.Visible,last.State)
  local b=fx:FindFirstChild("EnergyPaddle_"..mate) if b then ck("leaver: mate's paddle has its colours back",b.TextureID~="" and b.PointLight.Enabled and sat(b.Glow.Color)>.3 and b.Transparency<.1,hex(b.Glow.Color)) else ck("leaver: mate's paddle not loaded in the lobby",true) end
 else local t=os.clock() while fx:FindFirstChild(n) and os.clock()-t<12 do task.wait(.1) end task.wait(.5) bar=workspace.ClientVFX.LocalPaddle.Bar ck("mate left: own paddle unchanged, match goes on",last.State=="Playing" and bar.TextureID~="" and sat(bar.Glow.Color)>.3 and fx:FindFirstChild(n)==nil) end
 ck("0 errors",#errs==0,table.concat(errs," / ")) r:FireServer(table.concat(out,"\\n"))
end,debug.traceback) if not fine then r:FireServer(table.concat(out,"\\n").."\\n  FAIL probe: "..tostring(why)) end end)'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("CsProbeTemp") if s then s:Destroy() end end '
def peek():
    # หน้าต่างของไคลเอนต์อย่างเดียว ถ่ายไปเรื่อยๆ แล้วค่อยเลือก
    for i in range(26): time.sleep(2); win_shot.grab(O+f"win_{i:02d}")
m=mcp_helper.MCP(); m.init()
lua=lambda c,t=150: mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":t},timeout=t+20))
try:
    cs_push.mock(m,'{Coins=500,UnlockedHeroes={"FlameChef","TriplePirate"},EquippedHero="TriplePirate"}')
    print(lua('local f,e=loadstring('+q(SERVER)+') local g,h=loadstring('+q(CLIENT)+') return tostring(e).." "..tostring(h)'))
    lua(CLEAN+f'local a=Instance.new("Script") a.Name="CsProbeTemp" a.Source={q(SERVER)} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="CsProbeTemp" b.Source={q(CLIENT)} b.Parent=game.StarterPlayer.StarterPlayerScripts')
    threading.Thread(target=peek,daemon=True).start()
    t=time.time(); print(lua('return tostring(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"cs"))'),"%.0fs"%(time.time()-t),flush=True); time.sleep(3)
finally:
    print("cleanup",lua(CLEAN+'return tostring(game.ServerScriptService:FindFirstChild("CsProbeTemp"))..tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("CsProbeTemp"))')); cs_push.push(m,["PlayerDataManager"]); m.close()
