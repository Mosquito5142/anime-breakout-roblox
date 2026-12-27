"""or_lib.py : OrangeReaper test helpers (of_lib for this hero). In-memory save, TEST_MODE is never touched."""
import sys,time,json,base64,os,cs_push
from cs_push import R,mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/orange_reaper_rework/'
T=mcp_helper.text_of
q=lambda s:"[=====["+s+"]=====]"
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("RqProbeTemp") if s then s:Destroy() end end '
SAVE='{Coins=500,StarterGiftV1=true,Cleared=3,UnlockedHeroes={"FlameChef","OrangeReaper","HauntedSwordsman","CrimsonAvenger"},EquippedHero="OrangeReaper"}'
SERVER='''local V=game.ServerScriptService:WaitForChild("Server") local BE=require(V.BreakoutEngine) local A=require(game.ReplicatedStorage.Shared.Awakening) local HP=require(game.ReplicatedStorage.Shared.HeroPowers)
local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
local auto=true
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running then e.hearts=e.maxHearts if e.bossAI then e.bossAI.hp=e.bossAI.maxHP e.bossAI.nextAttackTimer=99 e.bossAI.nextVisitAt=math.huge e.bossAI.nextSummonAt=math.huge end
 for p,st in e.playerStates do local b=e:GetPrimaryBall(p) if b and auto and b.z>15 and b.vz>0 then st.x=math.clamp(b.x,-23,23) end end end end)
local ask=Instance.new("BindableFunction") ask.Name="RqAsk" ask.Parent=V
local F={}
--TESTS
ask.OnInvoke=function(name,x) local p=game.Players:GetPlayers()[1] local ok,r=xpcall(F[name],debug.traceback,e,p,e and e.playerStates[p],x,function(v) auto=v end) return ok and tostring(r) or "ERR "..tostring(r) end
'''
CLIENT='''local C=script.Parent:WaitForChild("Client") local SP=require(C:WaitForChild("SkillPreview")) local SS=require(C:WaitForChild("SkillShow"))
local ask=Instance.new("BindableFunction") ask.Name="RqClient" ask.Parent=game.ReplicatedStorage local st
local BY=setmetatable({},{__mode='k'}) local FXM=require(C:WaitForChild('FX')) for _,k in {'Mesh','Ball','Box'} do local f=FXM[k] FXM[k]=function(...) local p=f(...) BY[p]=(debug.info(2,'s') or ''):match('[^.]*$')..':'..debug.info(2,'l')..'<'..(debug.info(3,'s') or ''):match('[^.]*$')..':'..tostring((debug.info(3,'l'))) return p end end local CR=require(C:WaitForChild("CameraRig")) local pk,neon,on,t0=0,{},false,0 game:GetService("RunService").RenderStepped:Connect(function() if on and not SS.Active and pk==0 then t0=os.clock() end if on and SS.Active then pk=math.max(pk,CR.Trauma) end end)
workspace.DescendantAdded:Connect(function(d) if on and SS.Active and d:IsA("BasePart") then task.defer(function() if d.Material==Enum.Material.Neon then local n=d.Name.."@"..string.format("%.1f",os.clock()-t0) n=n.." "..(BY[d] or "") neon[n]=(neon[n] or 0)+1 end end) end end)
ask.OnInvoke=function(w,x,y) if w=="watch" then local o=string.format("shake %.2f neon %s",pk,game.HttpService:JSONEncode(neon)) pk,neon,on=0,{},x t0=os.clock() return o end if w=="face" then local til=os.clock()+x task.spawn(function() while os.clock()<til do game:GetService("RunService").RenderStepped:Wait() if not SS.Active then local b for _,m in workspace.ClientVFX:GetChildren() do local q=m.Name=="OrbHero" and m:FindFirstChild("Body") if q and q.Size.X>1 then b=q end end if b then local f=b.Position CR.Override=CFrame.lookAt(f+b.CFrame.LookVector*8.5-b.CFrame.RightVector*3+Vector3.new(0,3,0),f+Vector3.new(0,.7,0)) CR.Fov=48 end end end CR.Override=nil CR.Fov=70 end) return 1 end if w=="open" then st=SP.Open(x,nil,y) return tostring(st~=nil) elseif w=="cast" then return tostring(st.Cast(x)) elseif w=="street" then require(C:WaitForChild("LobbyShow")).PreviewSkill(x,y,function() end) return 1 elseif w=="fuse2" then for _,q in require(game.ReplicatedStorage.Shared.Fusion).Pairs do if q.Id==x then task.spawn(require(C:WaitForChild("LobbyShow")).PreviewFusion,q,function() end) return 1 end end elseif w=="abort" then require(C:WaitForChild("LobbyShow")).Abort() return 1 elseif w=="open2" then st=SP.Open(x,y,0) return tostring(st~=nil) elseif w=="fuse" then local pr for _,q in require(game.ReplicatedStorage.Shared.Fusion).Pairs do if q.Id==x then pr=q end end local done=false st.Fuse(pr,function() done=true end) local t=os.clock() while not done and os.clock()-t<9 do task.wait() end return "finished "..tostring(done) elseif w=="busy" then return SS.Active
 elseif w=="info" then local b=st.Engine.balls[1] return string.format("%s left %s broken %d boss %d",tostring(b.transformBehavior),tostring(b.transformHitsLeft),st.Engine.broken,st.Engine.bossDamage) elseif w=="close" then for _,k in {"Close","Stop","Destroy"} do if st[k] then st[k](st) return k end end end end
'''
class Run:
    def __init__(s): s.m=mcp_helper.MCP(); s.m.init()
    def lua(s,c,dm="Client",t=60): return T(s.m.tool("execute_luau",{"datamodel_type":dm,"code":c,"timeout":t},timeout=t+20)).strip()
    def srv(s,name,x="nil",t=120): return s.lua(f'return game.ServerScriptService.Server.RqAsk:Invoke("{name}",{x})',"Server",t)
    def shot(s,n):
        for c in s.m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
            if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"])); return
        print("NO IMAGE",n)
    def play(s,tests={}):
        cs_push.mock(s.m,SAVE)
        s.lua(CLEAN+f'local a=Instance.new("Script") a.Name="RqProbeTemp" a.Source={q(SERVER.replace('--TESTS',chr(10).join('F.'+k+'=function(e,p,st,x,setauto) '+v+' end' for k,v in tests.items())))} a.Parent=game.ServerScriptService local b=Instance.new("LocalScript") b.Name="RqProbeTemp" b.Source={q(CLIENT)} b.Parent=game.StarterPlayer.StarterPlayerScripts return 1',"Edit")
        s.m.tool("start_stop_play",{"is_start":True},timeout=60)
        for _ in range(60):
            if s.lua('local g=game.Players.LocalPlayer and game.Players.LocalPlayer:FindFirstChild("PlayerGui") return tostring(g and g:FindFirstChild("SoundSettings") and game.Players.LocalPlayer.Character~=nil)',t=5)=="true": break
            time.sleep(.3)
        wake_studio(); time.sleep(2)
    def start(s,stage=1): return s.lua(f'game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer({stage}) local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD local t=os.clock() while not h.Visible and os.clock()-t<12 do task.wait(.1) end task.wait(2) return tostring(h.Visible)')
    def errors(s):
        con=T(s.m.tool("get_console_output",timeout=20))
        bad=[l[:300] for l in con.splitlines() if any(b in l.lower() for b in ("error","attempt to","stack begin","infinite yield","exception","[skillshow]","[mimic]")) and "datetimelocale" not in l.lower() and "cannot teleport" not in l.lower()]
        print("script errors",len(bad)); [print("  ",b) for b in bad[:8]]; return bad
    def stop(s): s.m.tool("start_stop_play",{"is_start":False},timeout=60); time.sleep(3)
    def close(s):
        try: s.stop()
        finally: print("clean",s.lua(CLEAN+'return 1',"Edit")); cs_push.push(s.m,["PlayerDataManager"]); s.m.close()
