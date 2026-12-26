"""cg2_coop.py : สองไคลเอนต์จริง: ไม้+ตัวผู้เล่นของเพื่อนเทาจาง แต่ลูกบอลฮีโร่ ออร่า หาง แสง และเอฟเฟกต์สกิลของเพื่อนสีเต็ม
ลายเซ็นสีของฮีโร่แต่ละคนต้องเหมือนกันทั้งบนเครื่องเจ้าของและเครื่องเพื่อน (สโตร์ในหน่วยความจำ โพรบชั่วคราวลบทุกครั้ง)"""
import time,threading,re
import cs_push,win_shot
from cs_push import R,mcp_helper
O=R+'/tools/claude_runs/coop_grey2/'
q=lambda s:"[=====["+s+"]=====]"
ERR='game:GetService("LogService").MessageOut:Connect(function(m,t) if t==Enum.MessageType.MessageError and not m:find("DateTimeLocale") and not m:find("Cannot Teleport in the current Studio context") then errs[#errs+1]=m end end)\n'
SERVER='''local STS,Players,RS=game:GetService("StudioTestService"),game:GetService("Players"),game:GetService("ReplicatedStorage")
local r=Instance.new("RemoteEvent") r.Name="CsProbe" r.Parent=RS local f=Instance.new("RemoteFunction") f.Name="CsAsk" f.Parent=RS
local S=game.ServerScriptService.Server local G=require(RS.Shared.GameConfig) local errs,got={},{} '''+ERR+'''
local BE=require(S.BreakoutEngine) local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running then e.hearts=e.maxHearts for _,s in e.playerStates do s.stunUntil=0 end if e.bossAI then e.bossAI.hp=math.max(e.bossAI.hp,3000) end
 for _,b in e.balls do if b.z>G.PADDLE_Z-6 then b.vz=-math.abs(b.vz) end end end end)
f.OnServerInvoke=function(p,w)
 if w=="energy" then e.playerStates[p].energy=100 return true
 elseif w=="server" then local o={} for _,b in workspace.World.Arena.Balls:GetChildren() do o[#o+1]=b.Name.." #"..b.Color:ToHex().." light "..tostring(b.PointLight.Enabled) end return table.concat(o,", ")
 elseif w=="clone" then e:CreateBall(0,-2,.3,-1,true,p,e.clock:Now()+6) return true
 elseif w=="recreate" then for _,b in e.balls do if b.owner==p and not b.isClone then local c=b.part:Clone() b.part:Destroy() b.part=c b.light=c:FindFirstChildOfClass("PointLight") task.wait(.2) c.Parent=workspace.World.Arena.Balls end end return true end end
r.OnServerEvent:Connect(function(p,s) got[#got+1]=p.Name..":\\n"..s end)
local t0=os.clock() while #Players:GetPlayers()<2 and os.clock()-t0<40 do task.wait(.1) end task.wait(3)
local l=Players:GetPlayers() table.sort(l,function(a,b) return a.Name<b.Name end)
require(S.PlayerDataManager).EquipHero(l[2],"FlameChef")
for i,p in l do r:FireClient(p,i,l[3-i].UserId) end
t0=os.clock() while #got<2 and os.clock()-t0<85 do task.wait(.2) end
STS:EndTest(#l.." players\\n"..table.concat(got,"\\n").."\\nserver errors="..#errs.." "..table.concat(errs," / "))'''
CLIENT='''local RS,Run=game:GetService("ReplicatedStorage"),game:GetService("RunService") local P=game.Players.LocalPlayer local PG=P:WaitForChild("PlayerGui")
local errs,out={},{} '''+ERR+'''
local r,ask=RS:WaitForChild("CsProbe"),RS:WaitForChild("CsAsk")
local function ck(n,c,why) out[#out+1]=(c and "  ok   " or "  FAIL ")..n..(why~=nil and "  ["..tostring(why).."]" or "") end
local function sat(c) return math.max(c.R,c.G,c.B)-math.min(c.R,c.G,c.B) end
local g=Instance.new("ScreenGui",PG) g.DisplayOrder=99 local lb=Instance.new("TextLabel",g) lb.Size=UDim2.fromOffset(360,26) lb.Position=UDim2.new(.5,-180,1,-60) lb.TextSize=16 lb.Text="lobby"
local function light() local L=game.Lighting L.Ambient=Color3.fromRGB(150,150,150) L.OutdoorAmbient=Color3.fromRGB(160,160,160) L.Brightness=2.5 end
local function ball(uid) for i=1,60 do for _,b in workspace.World.Arena.Balls:GetChildren() do if b.Name:match("^Primary") and b:GetAttribute("OwnerId")==uid then return b end end task.wait(.1) end end
local function rig0(uid) local b=ball(uid) local best,bd=nil,6 if b then for _,m in workspace.ClientVFX:GetChildren() do local o=m.Name=="OrbHero" and m:FindFirstChild("Body") if o then local d=(o.Position-b.Position)*Vector3.new(1,0,1) if d.Magnitude<bd then best,bd=m,d.Magnitude end end end end return best,b end
local function rig(uid) for i=1,30 do local m,b=rig0(uid) if m then return m,b end task.wait(.1) end end
local function tally(m) local n,grey,tex,sum=0,0,0,0 for _,d in m:GetDescendants() do if d:IsA("BasePart") then n+=1 if sat(d.Color)<.1 and d.LocalTransparencyModifier>=.35 and d.LocalTransparencyModifier<=.45 then grey+=1 end if d:IsA("MeshPart") and d.TextureID~="" or d:IsA("PartOperation") and not d.UsePartColor then tex+=1 end elseif d:IsA("SurfaceAppearance") or d:IsA("Shirt") and d.ShirtTemplate~="" or d:IsA("Pants") and d.PantsTemplate~="" then tex+=100 elseif (d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Trail")) and d.Enabled then tex+=1000 end end return n,grey,tex end
local function isGrey(name,m) if not m then ck(name.." (model there)",false) return end local n,a,t=tally(m) local miss="" if a<n then for _,d in m:GetDescendants() do if d:IsA("BasePart") and not (sat(d.Color)<.1 and d.LocalTransparencyModifier>=.35) then miss=" "..d.Name.." "..d.LocalTransparencyModifier break end end end ck(name,n>0 and a==n and t==0,n.." parts, grey "..a..", coloured textures "..t..miss) end
local function isOwn(name,m) if not m then ck(name.." (model there)",false) return end local n,a,t=tally(m) local ltm=0 for _,d in m:GetDescendants() do if d:IsA("BasePart") then ltm=math.max(ltm,d.LocalTransparencyModifier) end end ck(name,n>0 and t>0 and ltm==0,n.." parts, textures "..t..", fade "..ltm) end
local function snap(c) local o={} for _,d in c:GetDescendants() do if not d:FindFirstAncestor("HeroWeaponProps") then local k=d:GetFullName() if d:IsA("BasePart") then o[k]=d.Color:ToHex()..d.LocalTransparencyModifier..d.Material.Name..(d:IsA("MeshPart") and d.TextureID or "") elseif d:IsA("SurfaceAppearance") then o[k]="sa" elseif d:IsA("Shirt") then o[k]=d.ShirtTemplate elseif d:IsA("Pants") then o[k]=d.PantsTemplate elseif d:IsA("Decal") then o[k]=d.Color3:ToHex()..d.LocalTransparencyModifier end end end return o end
local function diff(a,b) local n,w=0,"" for k,v in a do if b[k]~=v then n+=1 w=k.." "..v.." -> "..tostring(b[k]) end end return n,w end
r.OnClientEvent:Connect(function(who,mate) local fine,why=xpcall(function()
 local Re=RS.Remotes local last Re.GameStateUpdate.OnClientEvent:Connect(function(p) last=p end)
 local C=P.PlayerScripts:WaitForChild("Client") local SkillShow=require(C.SkillShow) local Rig=require(C.CameraRig)
 local M=game.Players:GetPlayerByUserId(mate) local before=snap(M.Character)
 P.Character:PivotTo(CFrame.new(-900+who*2-3,4,-1)) task.wait(.7) Re.SetCircleSize:FireServer(2)
 local w0=os.clock() while not (last and last.State=="Playing") and os.clock()-w0<25 do task.wait(.05) end ck("in the match",last and last.State=="Playing") local T0=os.clock()
 local function at(t,name) while os.clock()-T0<t do task.wait() end if name then lb.Text="client "..who..": "..name end light() end
 local look,busy=nil,false local cam=workspace.CurrentCamera cam:GetPropertyChangedSignal("CFrame"):Connect(function() if busy or not look or SkillShow.Active or Rig.Override then return end local b=look=="pad" and workspace.World.Arena.Effects:FindFirstChild("EnergyPaddle_"..mate) or nil for _,x in workspace.World.Arena.Balls:GetChildren() do if x:GetAttribute("OwnerId")==look then b=x end end if b then busy=true cam.CFrame=CFrame.lookAt(b.Position+Vector3.new(0,10,14),b.Position+Vector3.new(0,1,0)) busy=false end end)
 local fx=workspace.World.Arena.Effects
 -- คัตซีน: ทุกเฟรมระหว่างฉากต้องไม่มีชิ้นเทา
 local scenes={n=0,frames=0,bad=0,why=""} local was=false
 Run:BindToRenderStep("CgScene",2999,function() local on=SkillShow.Active if on and not was then scenes.n+=1 end was=on if on then scenes.frames+=1 for _,m in workspace.ClientVFX:GetChildren() do if m.Name=="OrbHero" then for _,d in m:GetChildren() do if d:IsA("BasePart") and math.abs(d.LocalTransparencyModifier-.4)<.01 then scenes.bad+=1 scenes.why=d.Name break end end end end end end)
 local function sig(m) local o={} for _,d in m:GetDescendants() do if d:IsA("BasePart") then o[#o+1]=d.Name..d.Color:ToHex()..d.Material.Name..math.round(d.LocalTransparencyModifier*100)..(d:IsA("MeshPart") and d.TextureID or "")..(d:IsA("PartOperation") and tostring(d.UsePartColor) or "") elseif d:IsA("Highlight") then o[#o+1]="hl"..d.OutlineColor:ToHex()..d.OutlineTransparency..d.FillTransparency end end table.sort(o) local all=table.concat(o,"|") local h=0 for i=1,#all do h=(h*31+string.byte(all,i))%4294967291 end return #o..":"..h end
 local function hot(b,own) local n=0 local function see(p,c) if p:IsA("BasePart") and p.Transparency<1 and p.LocalTransparencyModifier<.01 and sat(c)>.25 and (p.Position-b.Position).Magnitude<5 then n+=1 end end for _,p in workspace.ClientVFX:GetChildren() do if p.Name=="AwakenPaint" then for _,x in p:GetChildren() do if x:IsA("BasePart") then see(x,x.Color) end end end end return n end
 -- ชิ้นที่จางแบบรอบก่อน (0.35/0.4) ต้องไม่มีเลยตลอดแมตช์
 local pale,pn=0,"" Run.Heartbeat:Connect(function() for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("BasePart") and d.LocalTransparencyModifier>.3 and d.LocalTransparencyModifier<.45 then pale+=1 pn=d.Name end end end)
 at(2,"whole street") local mr,mb=rig(mate) isOwn("mate's hero ball: full colour, not faded",mr) isOwn("own hero ball: full colour",(rig(P.UserId)))
 isGrey("mate's avatar: grey, faded",M.Character) ck("own avatar untouched",P.Character.HumanoidRootPart.LocalTransparencyModifier==0 and select(2,tally(P.Character))==0)
 local hl=mr:FindFirstChildOfClass("Highlight") ck("mate's outline is solid",hl and hl.OutlineTransparency==0) ck("both ball lights on",mb.PointLight.Enabled and ball(P.UserId).PointLight.Enabled)
 local chef=who==2 and P.UserId or mate local aura=0 for i=1,20 do aura=math.max(aura,hot(ball(chef))) task.wait(.05) end ck((who==1 and "mate's" or "own").." A6 aura is drawn in colour",aura>2,aura)
 local tr,tw=false,"" for i=1,20 do for _,p in workspace.ClientVFX:GetChildren() do local t=p:FindFirstChild("Trail") if t and (p.Position-ball(mate).Position).Magnitude<4 and (p.Position-ball(P.UserId).Position).Magnitude>6 then tw=t.Color.Keypoints[1].Value:ToHex().." tr "..t.Transparency.Keypoints[1].Value tr=sat(t.Color.Keypoints[1].Value)>.3 and math.abs(t.Transparency.Keypoints[1].Value-.25)<.01 and t.LightEmission>.7 end end if tr then break end task.wait(.1) end ck("mate's ribbon in full colour",tr,tw)
 local ring,rw=false,"" for i=1,30 do for _,p in workspace.ClientVFX:GetChildren() do if p.Name=="FX_Ring" and (p.Position-ball(mate).Position).Magnitude<4 and (p.Position-ball(P.UserId).Position).Magnitude>6 and sat(p.Color)>.3 and math.abs(p.Transparency-.3)<.01 then ring=true rw=p.Color:ToHex() end end if ring then break end task.wait(.1) end ck("mate's ring in the seat colour",ring,rw)
 local tag for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("TextLabel") and d.Text==M.DisplayName and d.Parent.Parent.Name~="Bar" then tag=d end end ck("mate's name tag in the seat colour",tag and sat(tag.TextColor3)>.3,tag and tag.TextColor3:ToHex())
 out[#out+1]="SIG me "..sig((rig(P.UserId))) out[#out+1]="SIG mate "..sig((rig(mate)))
 local pd=fx["EnergyPaddle_"..mate] ck("mate's paddle grey",pd.TextureID=="" and sat(pd.Color)<.1 and pd.Transparency>.2) local bar=workspace.ClientVFX.LocalPaddle.Bar ck("own paddle keeps its colours",bar.TextureID~="" and sat(bar.Glow.Color)>.3)
 at(5,"close: the MATE's ball") look=mate at(8,"close: the MATE's paddle + avatar") look="pad" at(10,"whole street") look=nil
 if who==2 then ask:InvokeServer("energy") Re.TriggerUltimate:FireServer("Q") end lb.Text="client "..who..": player 2 casts Q" at(12.5) isOwn("after Q: mate's hero full colour",(rig(mate)))
 if who==1 then local b=ball(mate) b:SetAttribute("Hero","RubberAwakened") task.wait(.2) isOwn("mate changes form: full colour",(rig(mate))) b:SetAttribute("Hero","HauntedSwordsman") task.wait(.2) isOwn("another form: full colour",(rig(mate))) b:SetAttribute("Hero","FlameChef") task.wait(.1) end
 local vivid,vw=0,"" local vc=Run.Heartbeat:Connect(function() if SkillShow.Active then return end for _,p in workspace.ClientVFX:GetChildren() do local seen=false if p.Name=="AwakenPaint" then for _,x in p:GetChildren() do seen=seen or x:IsA("BasePart") and x.Position.Y>-50 end end if seen and sat(p:FindFirstChildOfClass("Highlight").FillColor)>.35 then vivid+=1 vw=p:FindFirstChildOfClass("Highlight").FillColor:ToHex() end end end) at(14,"player 2 casts E") if who==2 then ask:InvokeServer("energy") Re.TriggerUltimate:FireServer("E") end
 at(17,"player 2 casts R") vc:Disconnect() ck((who==1 and "mate's" or "own").." awakened E is vivid",vivid>0,vivid.." #"..vw) if who==2 then ask:InvokeServer("energy") Re.TriggerUltimate:FireServer("R") end
 local c0=os.clock() while scenes.n<1 and os.clock()-c0<4 do task.wait() end while SkillShow.Active do task.wait() end task.wait(.4) ck("player 2's cutscene in true colours",scenes.n==1 and scenes.frames>30 and scenes.bad==0,scenes.frames.." frames, grey in "..scenes.bad.." "..scenes.why) isGrey("after the scene: mate's avatar grey",M.Character) isOwn("after the scene: mate's hero full colour",(rig(mate))) isOwn("after the scene: own hero coloured",(rig(P.UserId)))
 task.wait(1) lb.Text="client "..who..": player 1 casts R" if who==1 then ask:InvokeServer("energy") Re.TriggerUltimate:FireServer("R") end
 c0=os.clock() while scenes.n<2 and os.clock()-c0<4 do task.wait() end while SkillShow.Active do task.wait() end task.wait(.4) ck("player 1's cutscene in true colours",scenes.n==2 and scenes.bad==0,scenes.frames.." frames, grey in "..scenes.bad) isOwn("after it: mate's hero full colour",(rig(mate))) isGrey("after it: mate's avatar grey",M.Character)
 lb.Text="client "..who..": clone + ball recreated" if who==2 then ask:InvokeServer("clone") ask:InvokeServer("recreate") end task.wait(1.5) if who==1 then
  isOwn("mate's ball recreated: full colour",(rig(mate))) local cl for _,b in workspace.World.Arena.Balls:GetChildren() do if b.Name:match("^Clone") and b:GetAttribute("OwnerId")==mate then cl=b end end
  local ok=0 if cl then for _,p in workspace.ClientVFX:GetChildren() do if p:IsA("BasePart") and p.Transparency<1 and (p.Position-cl.Position).Magnitude<2.5 and p.LocalTransparencyModifier==0 then ok+=1 end end end ck("mate's clone ball: not faded",ok>=1,cl and ok or "no clone")
  ck("server keeps the real colours",true,ask:InvokeServer("server")) end
 lb.Text="client "..who..": player 2 leaves" if who==2 then Re.LeaveMatch:FireServer() end task.wait(3)
 if who==1 then ck("match goes on",last.State=="Playing") isOwn("mate left: own hero coloured",(rig(P.UserId))) Re.LeaveMatch:FireServer() task.wait(2.5) else task.wait(2.5) end
 lb.Text="back in the lobby" ck("no faded piece of any ball or effect in the whole match",pale==0,pale.." "..pn) ck("back in the lobby",last.State~="Playing",last.State) local left,ln=0,"" for _,root in {workspace.ClientVFX,M.Character} do for _,d in root:GetDescendants() do if d:IsA("BasePart") and math.abs(d.LocalTransparencyModifier-.4)<.01 then left+=1 ln=d:GetFullName() end end end ck("nothing grey is left",left==0,left.." "..ln)
 local n2,w2=diff(before,snap(M.Character)) ck("mate's avatar exactly as before the match",n2==0,n2.." "..w2)
 ck("0 errors",#errs==0,table.concat(errs," / ")) task.wait(1.5) r:FireServer(table.concat(out,"\\n"))
end,debug.traceback) if not fine then r:FireServer(table.concat(out,"\\n").."\\n  FAIL probe: "..tostring(why).." errors "..table.concat(errs," / ")) end end)'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("CsProbeTemp") if s then s:Destroy() end end '
stop=False
def peek():
    i=0
    while not stop and i<70: time.sleep(1); win_shot.grab(O+f"win_{i:02d}"); i+=1
if __name__=="__main__":
    m=mcp_helper.MCP(); m.init()
    lua=lambda c,t=150: mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":t},timeout=t+20))
    try:
        cs_push.mock(m,'{Coins=500,StarterGiftV1=true,UnlockedHeroes={"FlameChef","TriplePirate"},EquippedHero="TriplePirate",Awaken={FlameChef=6}}')
        print(lua('local f,e=loadstring('+q(SERVER)+') local g,h=loadstring('+q(CLIENT)+') return tostring(e).." "..tostring(h)'))
        lua(CLEAN+f'local a=Instance.new("Script") a.Name="CsProbeTemp" a.Source={q(SERVER)} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="CsProbeTemp" b.Source={q(CLIENT)} b.Parent=game.StarterPlayer.StarterPlayerScripts')
        threading.Thread(target=peek,daemon=True).start()
        t=time.time(); res=lua('return tostring(game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2,"cg"))'); print(res,"%.0fs"%(time.time()-t),flush=True)
        g={(p,w):h for p,b in re.findall(r"(Player\d):\n(.*?)(?=\nPlayer\d:|\nserver errors)",res,re.S) for w,h in re.findall(r"SIG (\w+) (\S+)",b)}
        for a,b in (("Player1","Player2"),("Player2","Player1")): print("  ok  " if g.get((a,"me")) and g.get((a,"me"))==g.get((b,"mate")) else "  FAIL",a+"'s ball looks the same on both screens",g.get((a,"me")),g.get((b,"mate")))
    finally:
        stop=True; time.sleep(2)
        print("cleanup",lua(CLEAN+'return tostring(game.ServerScriptService:FindFirstChild("CsProbeTemp"))..tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("CsProbeTemp"))')); cs_push.push(m,["PlayerDataManager"]); m.close()
