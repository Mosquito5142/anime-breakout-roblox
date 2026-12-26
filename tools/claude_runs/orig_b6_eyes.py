"""orig_b6_eyes.py - play mode: the two wolves up close, and how long the Haunted Ring Swordsman's domain parts stay after E alone and after Q, E, R"""
import os,sys,base64,io,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper; from PIL import Image; from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; lua=lambda c:T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=80))
m.tool("start_stop_play",{"is_start":True},60)
for _ in range(40):
    if "Client" in T(m.tool("get_studio_state")): break
    time.sleep(.4)
time.sleep(4); wake_studio()
print(lua('''local Re=game.ReplicatedStorage.Remotes local FX=require(game.Players.LocalPlayer.PlayerScripts.Client.FX) Re.EquipHero:InvokeServer("HauntedSwordsman") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(4) Re.TestEnergy:FireServer(true) task.wait(.3)
local got=false local k=Re.CutsceneEvent.OnClientEvent:Connect(function(d) if (d.SkillId or d.Skill or d.Id)=="SwordDomain" then got=true end end) for i=1,16 do Re.TriggerUltimate:FireServer("E") task.wait(.25) if got then break end end k:Disconnect() local t0=os.clock() local o={"E played "..tostring(got)} local was=-1
while os.clock()-t0<25 do local n=0 for _,w in {FX.Folder,workspace} do for _,q in w:GetChildren() do if q.Name=="SwordDomain" then n+=1 end end end if n~=was then was=n o[#o+1]=("%.1fs: %d"):format(os.clock()-t0,n) end task.wait(.1) end return table.concat(o," | ")'''))
print(lua('''for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end for i,n in {"P_Wolf","P_WolfPale"} do local p=game.ReplicatedStorage.Kit[n]:Clone() p.Anchored=true p.CFrame=CFrame.new((i-1.5)*3.4,900,0)*CFrame.Angles(0,(i-1.5)*-.9,0) p.Parent=workspace end local L=Instance.new("Part") L.Anchored=true L.Transparency=1 L.CFrame=CFrame.new(0,903,-7) local q=Instance.new("PointLight") q.Range=30 q.Brightness=2 q.Parent=L L.Parent=workspace task.wait(1) return "wolves"'''))
r=m.tool('screen_capture',{"datamodel_type":"Client","capture_id":"w","camera_position":[0,901.4,-8],"look_at_position":[0,900.3,0]})
a=Image.open(io.BytesIO(base64.b64decode([c for c in r["result"]["content"] if c.get("type")=="image"][0]["data"]))).convert("RGB").resize((1000,590))
m.tool("start_stop_play",{"is_start":False},40); m.close(); D=R+'/tools/claude_runs/originality_batch6/'
b=Image.open(D+'play_after/ShadowSovereign_R4.jpg').convert("RGB"); w,h=b.size; b=b.crop((0,int(h*.2),int(w*.6),int(h*.8))).resize((1000,590)); c=Image.new("RGB",(1000,1180)); c.paste(a,(0,0)); c.paste(b,(0,590)); c.save(D+'_close.jpg')
