"""tt_capture.py solo|coop [n] : ถ่ายฟุตเทจใหม่ของคลิป TikTok (ร่างตื่น RubberCaptain, เกมเพลย์, โหมดทีม)
เซฟจำลองในหน่วยความจำ + โพรบชั่วคราว + บอทคุมไม้ (แก้ ArenaController ชั่วคราวใน Edit) คืนจาก src ทุกครั้งใน finally"""
import sys,time,json,threading,subprocess,os,ctypes,shutil
import ctypes.wintypes as W
import cs_push
from cs_push import R,mcp_helper
import pull_chunked as pc
from review_hero_v2_wake import wake_studio
SIZE=tuple(map(int,os.environ.get("TT_SIZE","2592,1536").split(",")))
RAW=R+'/assets/promo/raw/'
q=lambda s:"[=====["+s+"]=====]"
ARENA="StarterPlayer.StarterPlayerScripts.Client.ArenaController"
SAVE='{Coins=500,StarterGiftV1=true,UnlockedHeroes={"RubberCaptain","AntiMagicBoy","ShadowSovereign","SpottedSurgeon","SleepyThunder"},EquippedHero="RubberCaptain",Awaken={RubberCaptain=6}}'
# ---- บอทคุมไม้ + กล้อง + ซ่อน HUD (ใช้ร่วมกันทั้งเดี่ยวและทีม)
COMMON='''local RS,Run=game:GetService("ReplicatedStorage"),game:GetService("RunService") local P=game.Players.LocalPlayer local PG=P:WaitForChild("PlayerGui")
local G=require(RS:WaitForChild("Shared"):WaitForChild("GameConfig")) local Re=RS:WaitForChild("Remotes")
local C=P.PlayerScripts:WaitForChild("Client") local SkillShow=require(C:WaitForChild("SkillShow")) local Rig=require(C:WaitForChild("CameraRig"))
local seen,off,offAt={},0,0
Run.Heartbeat:Connect(function(dt) for _,b in (workspace.World:FindFirstChild("Arena") and workspace.World.Arena:FindFirstChild("Balls") or Instance.new("Folder")):GetChildren() do local s=seen[b] local p=b.Position if s and p~=s.p then s.v=(p-s.p)/math.max(s.dt+dt,.001) s.p=p s.dt=0 elseif s then s.dt+=dt else seen[b]={p=p,v=Vector3.zero,dt=0} end end for b in seen do if not b.Parent then seen[b]=nil end end end)
_G.TTBot=function(x) local best,bt,mine=nil,99,false
 for b,s in seen do if s.v.Z>2 then local t=(G.PADDLE_Z-3-b.Position.Z)/s.v.Z local own=b:GetAttribute("OwnerId")==P.UserId if t>-.05 and (own and not mine or (own==mine and t<bt)) then mine=own or mine bt=t local w=27 local e=b.Position.X+s.v.X*t for i=1,3 do if e>w then e=2*w-e elseif e<-w then e=-2*w-e end end best=e end end end
 if not best and _G.TTLane then best=_G.TTLane end
 if not best then for b in seen do if b:GetAttribute("OwnerId")==P.UserId then best=b.Position.X*.5 end end end
 if os.clock()-offAt>1.1 then offAt=os.clock() off=(math.random()-.5)*6 end
 if not best then return 0 end local d=best+off-x return math.abs(d)<.7 and 0 or d>0 and 1 or -1 end
local function clean() for _,g in PG:GetChildren() do if g:IsA("ScreenGui") and g.Name~="LobbyShow" and g.Name~="CutsceneOverlay" and g.Name~="FXScreen" then g.Enabled=false end end pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end) end
task.spawn(function() local A=require(C:WaitForChild("Audio")) while true do if A.Levels.Music>0 then A.Set("Music",0) end task.wait(.2) end end)
local cam=workspace.CurrentCamera local mode,last,sx=nil,nil,0
cam:GetPropertyChangedSignal("CFrame"):Connect(function() if not mode or cam.CFrame==last or SkillShow.Active or Rig.Override then return end
 if mode=="follow" then local b for x in seen do if x:GetAttribute("OwnerId")==P.UserId then b=x end end if b then sx+=(b.Position.X*.62-sx)*.09 end last=cam.CFrame+Vector3.new(sx,0,0)
 else last=CFrame.lookAt(mode.at,mode.to) cam.FieldOfView=mode.fov end cam.CFrame=last last=cam.CFrame end)
'''
SERVER_COMMON='''local V=game.ServerScriptService:WaitForChild("Server") local BE=require(V.BreakoutEngine) local D=require(V.PlayerDataManager) local G=require(game.ReplicatedStorage.Shared.GameConfig) local Players=game:GetService("Players") local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
local RS=game:GetService("ReplicatedStorage") local ask=Instance.new("RemoteFunction") ask.Name="TTAsk" ask.Parent=RS local calm=true
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running then e.hearts=e.maxHearts for _,s in e.playerStates do s.stunUntil=0 end if e.bossAI then e.bossAI.hp=math.max(e.bossAI.hp,3000) if calm then e.bossAI.nextAttackTimer=99 end end end end)
ask.OnServerInvoke=function(p,w,x) if w=="energy" then e.playerStates[p].energy=100 elseif w=="pace" then e.pace=x elseif w=="calm" then calm=x elseif w=="equip" then return D.EquipHero(p,x) end return true end
'''
SOLO=COMMON+'''
local ask=RS:WaitForChild("TTAsk") local function cast(k) ask:InvokeServer("energy") Re.TriggerUltimate:FireServer(k) end
workspace:GetAttributeChangedSignal("TT"):Connect(function() local w=workspace:GetAttribute("TT") if not w then return end task.spawn(function()
 if w=="start" then mode=nil Re.QuickStartSolo:FireServer(1) task.wait(4) clean() workspace:SetAttribute("TTdone","start")
 elseif w=="rubber" then clean() local t0=os.clock() local o={} for _,k in {"Q","E","R"} do task.wait(k=="Q" and .7 or 1.1) o[#o+1]=string.format("%s=%.2f",k,os.clock()-t0) cast(k) local a=os.clock() while not SkillShow.Active and os.clock()-a<2 do task.wait() end while SkillShow.Active do task.wait() end end task.wait(4) workspace:SetAttribute("TTdone",table.concat(o," "))
 elseif w=="R" then clean() task.wait(.6) cast("R") local a=os.clock() while not SkillShow.Active and os.clock()-a<2 do task.wait() end while SkillShow.Active do task.wait() end task.wait(1.6) workspace:SetAttribute("TTdone","R")
 elseif string.sub(w,1,5)=="leave" then mode=nil Re.LeaveMatch:FireServer() task.wait(2.5) ask:InvokeServer("equip",string.sub(w,7)) task.wait(1) workspace:SetAttribute("TTdone","leave")
 elseif w=="game" then clean() mode="follow" ask:InvokeServer("pace",34) workspace:SetAttribute("TTdone","game") end end) end)
'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("CsProbeTemp") if s then s:Destroy() end end '
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def lua(c,dm="Edit",t=150): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c,"timeout":t},timeout=t+20)).strip()
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(100):
        if ("Client" in state())==on: return
        time.sleep(.3)
def setup(server,client):
    cs_push.mock(m,SAVE)
    r=lua(f'''local s={pc.get_expr(ARENA)} local a="keyDir = steering()" local i,j=string.find(s.Source,a,1,true) assert(i) s.Source=string.sub(s.Source,1,i-1).."keyDir = if _G.TTBot then _G.TTBot(currentX) else steering()"..string.sub(s.Source,j+1) return tostring(loadstring(s.Source)~=nil)''')
    assert r=="true",r
    e=lua('local f,e=loadstring('+q(server)+') local g,h=loadstring('+q(client)+') return tostring(e).." "..tostring(h)'); assert e=="nil nil",e
    lua(CLEAN+f'local a=Instance.new("Script") a.Name="CsProbeTemp" a.Source={q(server)} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="CsProbeTemp" b.Source={q(client)} b.Parent=game.StarterPlayer.StarterPlayerScripts')
def restore():
    print("cleanup",lua(CLEAN+'return tostring(game.ServerScriptService:FindFirstChild("CsProbeTemp"))..tostring(game.StarterPlayer.StarterPlayerScripts:FindFirstChild("CsProbeTemp"))'))
    pc.push_chunked(m,ARENA,"src/Client/ArenaController.client.luau"); cs_push.push(m,["PlayerDataManager"])
SIM='local v=game:GetService("StudioDeviceSimulatorService") '
def device(w=0,h=0):
    """จอจำลองความละเอียดสูงสำหรับถ่าย (0 = คืนค่าเดิม: ไม่จำลองจอ)"""
    if w: return lua(SIM+f'assert(v:GetDeviceAsync()=="default") local id=v:CreateDeviceAsync({{Name="TTCam",DeviceForm=Enum.DeviceForm.Desktop,Width={w},Height={h},PixelDensity=96}}) v:SetDeviceAsync(id) task.wait(.5) return id.." "..tostring(workspace.CurrentCamera.ViewportSize)')
    return lua(SIM+'pcall(function() v:StopSimulationAsync() end) pcall(function() v:RemoveDeviceAsync("TTCam") end) task.wait(.3) return v:GetDeviceAsync()')
def solo():
    def go(w,t=40):
        lua(f'workspace:SetAttribute("TTdone",nil) workspace:SetAttribute("TT",nil) task.wait() workspace:SetAttribute("TT","{w}")',"Client")
        return lua(f'local t=os.clock() while not workspace:GetAttribute("TTdone") and os.clock()-t<{t} do task.wait(.05) end return tostring(workspace:GetAttribute("TTdone"))',"Client")
    def rec(on): return T(m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
    def keep(res,name): shutil.copy(json.loads(res)["artifacts"]["video"],RAW+name); print("saved",name)
    try:
        want=sys.argv[2:] or ["RubberCaptain","AntiMagicBoy","ShadowSovereign","SpottedSurgeon","SleepyThunder","SleepyThunder+game"]
        print(device(*SIZE)); setup(SERVER_COMMON,SOLO)
        m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio(); time.sleep(6)
        print(lua("return tostring(workspace.CurrentCamera.ViewportSize)","Client"))
        for i,h in enumerate(want):
            if i or h!="RubberCaptain": go("leave "+h.split("+")[0])
            print(h,go("start")); wake_studio()
            if h=="SleepyThunder+game": go("game"); time.sleep(2); rec(True); time.sleep(15); keep(rec(False),"Gameplay_Fast.mp4")
            elif h=="RubberCaptain": rec(True); print("casts",go("rubber")); keep(rec(False),"RubberCaptain_Awakened_QER_hd.mp4")
            else: rec(True); go("R"); keep(rec(False),h+"_R_hd.mp4")
        print(T(m.tool("get_console_output"))[-700:])
    finally:
        m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False); restore(); print("device",device()); print(state()[:200])
if __name__=="__main__":
    try:
        if sys.argv[1]=="solo": solo()
        else:
            import tt_coop; tt_coop.run(int(sys.argv[2]) if len(sys.argv)>2 else 4,sys.modules[__name__])
    finally: m.close()
