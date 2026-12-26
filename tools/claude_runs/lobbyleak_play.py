"""LobbyLeakFix check in one solo playtest: lobby silence, a match as HauntedSwordsman, leaving in the middle of a scene."""
import sys,time; from sync_check import *
m=mcp_helper.MCP(); m.init()
def lua(c,dm="Client",t=120): return mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":dm,"code":c,"timeout":t},timeout=t+20))
print(mcp_helper.text_of(m.tool("start_stop_play",{"is_start":True},timeout=60))[:100]); time.sleep(9)
# watcher: everything a player could notice, sampled every frame
WATCH='''local L,RS=game.Lighting,game:GetService("RunService")
local P=game.Players.LocalPlayer local G=P.PlayerGui
local W={cc={},vfx={},frames=0,flash=0,edge=0,box=0,script=0,jump=0,fov=0,shake=0,lines=0}
local rig=require(P.PlayerScripts.Client.CameraRig)
local last=workspace.CurrentCamera.CFrame
local a=workspace.ClientVFX.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then W.vfx[d.Name]=(W.vfx[d.Name] or 0)+1 end end)
local neutral=function(c) return c.TintColor==Color3.new(1,1,1) and math.abs(c.Brightness)<1e-3 and math.abs(c.Saturation)<1e-3 and math.abs(c.Contrast)<1e-3 end
local b=RS.RenderStepped:Connect(function() W.frames+=1
 for _,c in L:GetChildren() do if c:IsA("ColorCorrectionEffect") and c.Name~="Grade" and c.Enabled and not neutral(c) then W.cc[c.Name]=(W.cc[c.Name] or 0)+1 end end
 local cam=workspace.CurrentCamera if cam.CameraType==Enum.CameraType.Scriptable then W.script+=1 end
 if (cam.CFrame.Position-last.Position).Magnitude>1 then W.jump+=1 end last=cam.CFrame if math.abs(cam.FieldOfView-70)>.01 then W.fov+=1 end
 local s=G:FindFirstChild("ScreenFX") if s then for _,f in s:GetChildren() do if f:IsA("Frame") and f.BackgroundTransparency<.99 then W.flash+=1 end if f.BackgroundTransparency==1 and f.Visible and #f:GetChildren()>50 then W.lines+=1 end end end
 for _,f in G.HitNotes:GetChildren() do if f.BackgroundTransparency<.99 then W.edge+=1 break end end
 if G.AnimeBreakoutHUD.LetterboxTop.Position.Y.Offset>-1 then W.box+=1 end
end)
local function report() a:Disconnect() b:Disconnect() local o={} for k,v in W do if type(v)=="table" then local t={} for n,c in v do t[#t+1]=n.."="..c end v="{"..table.concat(t,",").."}" end o[#o+1]=k.."="..tostring(v) end table.sort(o) return table.concat(o," ") end
'''
FIRE='''local R=game.ReplicatedStorage.Remotes local C=require(game.ReplicatedStorage.Shared.GameConfig)
local O=C.ARENA_ORIGIN local at=O+Vector3.new(0,2,10) local red=Color3.fromHex("FF2A3C") local me=game.Players:GetPlayers()[1]
local v=function(k,d) d.Position=d.Position or at R.VFXEvent:FireAllClients(k,d) end
local pw=function(k,d) d.Kind=k d.Color=d.Color or red d.Radius=d.Radius or 8 v("Power",d) end
for _,id in {"HauntedSwordsman","StarDelinquent","GoldenNightLord","SnowMaiden","BlindfoldMage"} do local h=C.HeroById[id] if h then for _,key in {"Q","E","R"} do local s=h.Skills[key]
 R.CutsceneEvent:FireAllClients({HeroId=id,HeroName=h.Name,SkillKey=key,SkillId=s.Id,Behavior=s.Behavior,Name=s.Name,Kanji=s.Kanji,Duration=2,HitAt=1,BallId=1,BallPosition=at,AimPosition=O,BossPosition=C.Boss.ShadowShogun.Position,Color=s.Color,SecondaryColor=h.SecondaryColor,PlayerName="x",UserId=1,Mimic=id~="HauntedSwordsman" or nil,Chain=2}) end end end
R.CutsceneEvent:FireAllClients({Boss="Shirogane",Duration=2}) R.CutsceneEvent:FireAllClients({Helper="Utsuro",Duration=2})
pw("timestop",{Duration=2}) pw("timestop",{Duration=2,Tone="gold"}) pw("boom",{}) pw("ring",{}) pw("nova",{}) pw("copycast",{SkillId="x",SkillKey="Q"})
for _,k in {"BlockBreak","BlockHit","BossHit","BossImpact","HeartLost","PerfectDodge","Dash","BossSlashWave","InflatedGiantForm","BandanaDashSlash","PaddleBounce","Singularity","BossPhase2","BossDefeated"} do v(k,{Color=red,Radius=8,Damage=5,Type="DarkMeteor",Hearts=1,MaxHearts=3,EnergyGain=5,UserId=me.UserId,PlayerName="x",Duration=1,Width=8,StartZ=-20,EndZ=20,CenterX=0,HeroId="HauntedSwordsman",BlockType="Normal"}) end
v("PlayerStunned",{UserId=me.UserId,Duration=1,EnergyDrain=1,PlayerName="x"}) v("TeamCast",{Seat=1,HeroId="HauntedSwordsman",Name="x"})
R.BossAttackWarning:FireAllClients({Type="DarkMeteor",Positions={O},Radius=6,Duration=1}) R.BossAttackWarning:FireAllClients({Type="ShadowSlashLaser",CenterX=0,StartZ=-20,EndZ=20,Width=8,Duration=1})
return "fired"'''
part=lambda: lua(WATCH+'local n=0 local cs={} for _,k in {"VFXEvent","CutsceneEvent","BossAttackWarning"} do cs[#cs+1]=game.ReplicatedStorage.Remotes[k].OnClientEvent:Connect(function() n+=1 end) end\ntask.wait(6) for _,c in cs do c:Disconnect() end return "events="..n.." InMatch="..tostring(require(P.PlayerScripts.Client.LobbyShow).InMatch).." "..report()')
import threading
def during(fn,delay=1.5):
    m2=mcp_helper.MCP(); m2.init(); res=[]
    def go(): time.sleep(delay); res.append(mcp_helper.text_of(m2.tool("execute_luau",{"datamodel_type":"Server","code":fn},timeout=60)))
    t=threading.Thread(target=go); t.start(); out=part(); t.join(); m2.close(); return res,out
def errs(tag):
    con=mcp_helper.text_of(m.tool("get_console_output")); bad=[l for l in con.splitlines() if any(k in l.lower() for k in ("error","attempt to","stack begin","infinite yield","[skillshow]","exception","not a valid"))]
    print("CONSOLE",tag,len(bad)); print("\n".join(bad[:25]))
print("shared state?",lua('return tostring(require(game.Players.LocalPlayer.PlayerScripts.Client.SkillShow).Active)..tostring(require(game.Players.LocalPlayer.PlayerScripts.Client.FX).Powers~=nil)'))
print("LOBBY baseline",part()); print("LOBBY fired   ",during(FIRE)); errs("after lobby")
if "lobby" in sys.argv: m.close(); sys.exit()
# --- match
print(lua('local Re=game.ReplicatedStorage.Remotes local r=Re.EquipHero:InvokeServer("HauntedSwordsman") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(1.5) Re.TestEnergy:FireServer(true) task.wait(5) return "equip "..tostring(r.Success).." InMatch="..tostring(require(game.Players.LocalPlayer.PlayerScripts.Client.LobbyShow).InMatch)'))
for k in "QER":
    print("MATCH",k,lua(WATCH+f'''local R=game.ReplicatedStorage.Remotes local got local v=0
local c=R.CutsceneEvent.OnClientEvent:Connect(function(d) got=(got or "")..tostring(d.SkillId).."/"..tostring(d.HeroId)..(d.Mimic and "(mimic) " or " ") end) local c2=R.VFXEvent.OnClientEvent:Connect(function() v+=1 end)
local act=0 local s=require(P.PlayerScripts.Client.SkillShow) local h=RS.RenderStepped:Connect(function() if s.Active then act+=1 end end)
for i=1,24 do R.TriggerUltimate:FireServer("{k}") task.wait(.25) if got then break end end task.wait(7) c:Disconnect() c2:Disconnect() h:Disconnect()
return "cutscene="..tostring(got).." sceneFrames="..act.." vfxEvents="..v.." "..report()'''))
errs("after match casts")
print("MATCH fired (positive control)",during(FIRE)); errs("after control")
m.close()
