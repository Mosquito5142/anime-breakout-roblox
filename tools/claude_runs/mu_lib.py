"""mu_lib.py : ตัวช่วยเทสต์งาน MobileUX (จอมือถือจำลอง + สั่งท่าบอส + วัดตำแหน่ง HUD) เซฟอยู่ในหน่วยความจำ คืนค่าทุกอย่างใน close()"""
import sys,time,json,base64,os,cs_push
from cs_push import R,mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/mobile_ux/'
T=mcp_helper.text_of
q=lambda s:"[=====["+s+"]=====]"
SERVER='''local V=game.ServerScriptService:WaitForChild("Server") local BE=require(V.BreakoutEngine) local new,e=BE.new,nil BE.new=function(...) e=new(...) return e end
local calm=true local god=true
game:GetService("RunService").Heartbeat:Connect(function() if e and e.running then if god then e.hearts=e.maxHearts end if e.bossAI and calm then e.bossAI.nextAttackTimer=99 e.bossAI.nextVisitAt=math.huge e.bossAI.nextSummonAt=math.huge end end end)
local ask=Instance.new("RemoteFunction") ask.Name="MUAsk" ask.Parent=game.ReplicatedStorage
ask.OnServerInvoke=function(p,w,x) local b=e and e.bossAI
 if w=="calm" then calm=x elseif w=="energy" then e.playerStates[p].energy=100 e.teamGauge=x or 0
 elseif w=="do" then b[x](b) elseif w=="visit" then b.nextKind=x b:Visit() elseif w=="rage" then b.phase=2 b.rageDue=true
 elseif w=="stun" then b.playerStates[p].stunUntil=e.clock:Now()+x elseif w=="px" then return e.playerStates[p].x end return true end
'''
CLEAN='for _,p in {game.ServerScriptService,game.StarterPlayer.StarterPlayerScripts} do local s=p:FindFirstChild("CsProbeTemp") if s then s:Destroy() end end '
SAVE='{Coins=500,StarterGiftV1=true,Cleared=3,UnlockedHeroes={"FlameChef","TriplePirate","SpottedSurgeon"},EquippedHero="TriplePirate"}'
class Run:
    def __init__(s): s.m=mcp_helper.MCP(); s.m.init()
    def lua(s,c,dm="Client",t=60): return T(s.m.tool("execute_luau",{"datamodel_type":dm,"code":c,"timeout":t},timeout=t+20)).strip()
    def shot(s,n):
        for c in s.m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
            if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"])); return
        print("NO IMAGE",n)
    def device(s,d):
        return s.lua('local v=game:GetService("StudioDeviceSimulatorService") '+(f'v:SetDeviceAsync("{d}") task.wait(.4) pcall(function() if v:GetOrientationAsync()~=Enum.ScreenOrientation.LandscapeLeft and v:GetOrientationAsync()~=Enum.ScreenOrientation.LandscapeRight then v:SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft) end end)' if d else 'pcall(function() v:StopSimulationAsync() end)')+' task.wait(.5) return v:GetDeviceAsync().." "..tostring(workspace.CurrentCamera.ViewportSize)',"Edit")
    def play(s,device=None):
        cs_push.mock(s.m,SAVE)
        print("device",s.device(device))
        s.lua(CLEAN+f'local a=Instance.new("Script") a.Name="CsProbeTemp" a.Source={q(SERVER)} a.Parent=game.ServerScriptService return 1',"Edit")
        s.m.tool("start_stop_play",{"is_start":True},timeout=60); s.ready(); wake_studio(); time.sleep(.5)
        print(s.lua('local u=game:GetService("UserInputService") return tostring(workspace.CurrentCamera.ViewportSize).." "..tostring(u.PreferredInput).." touch "..tostring(u.TouchEnabled).." inset "..tostring(game:GetService("GuiService"):GetGuiInset())'))
    def ready(s):
        for _ in range(60):
            if s.lua('local g=game.Players.LocalPlayer and game.Players.LocalPlayer:FindFirstChild("PlayerGui") return tostring(g and g:FindFirstChild("SoundSettings") and g:FindFirstChild("Quests") and game.ReplicatedStorage:FindFirstChild("MUAsk") and game.Players.LocalPlayer.Character~=nil)',t=5)=="true": time.sleep(1.5); return
            time.sleep(.3)
    def start(s,stage): return s.lua(f'game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer({stage}) local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD local t=os.clock() while not h.Visible and os.clock()-t<8 do task.wait(.1) end task.wait(1.5) return tostring(h.Visible)')
    def tap(s,x,y): s.m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","x":x,"y":y},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=30)
    def leave(s): return s.lua('game.ReplicatedStorage.Remotes.LeaveMatch:FireServer() task.wait(3) return 1')
    def ask(s,*a): return s.lua('return tostring(game.ReplicatedStorage.MUAsk:InvokeServer('+",".join(json.dumps(x) for x in a)+'))')
    def errors(s):
        con=T(s.m.tool("get_console_output",timeout=20))
        bad=[l[:220] for l in con.splitlines() if any(b in l.lower() for b in ("error","attempt to","stack begin","infinite yield","exception")) and "datetimelocale" not in l.lower() and "cannot teleport" not in l.lower()]
        print("script errors",len(bad),bad[:6]); return bad
    def stop(s):
        s.m.tool("start_stop_play",{"is_start":False},timeout=60); time.sleep(3)
    def close(s):
        try: s.stop()
        finally:
            print("clean",s.lua(CLEAN+'return 1',"Edit")); print("device",s.device(None)); cs_push.push(s.m,["PlayerDataManager"]); s.m.close()
# ทุกชิ้นที่เห็นจริงบนจอ เป็นพิกเซลของจอ
RECTS='''local g=game:GetService("GuiService"):GetGuiInset() local o={} local PG=game.Players.LocalPlayer.PlayerGui local function seen(x) while x and not x:IsA("ScreenGui") do if x:IsA("GuiObject") and not x.Visible then return false end x=x.Parent end return x~=nil and x.Enabled end
local function add(n,x) if x and seen(x) then local p,z=x.AbsolutePosition+g,x.AbsoluteSize o[#o+1]=string.format("%s %d,%d %dx%d",n,p.X,p.Y,z.X,z.Y) end end
local h=PG.AnimeBreakoutHUD for _,n in {"BossPanel","HeartsPanel","ComboBadge","SurgeonHealBadge","StunnedBadge","BottomGaugeRail","TeamCards","Casts","FusionCall","FusionWish"} do add(n,h.MatchHUD:FindFirstChild(n,true)) end
for _,b in h.MatchHUD.SkillCluster:GetChildren() do if b:IsA("GuiButton") then add(b.Name,b) end end add("LetterboxTop",h.LetterboxTop) add("LetterboxBottom",h.LetterboxBottom) add("CutIn",h.CutIn) add("Exit",PG.MatchExitAndFocus.LeaveMatchBtn) add("Sound",PG.SoundSettings:FindFirstChild("Open",true))
local mv=h.MatchHUD:FindFirstChild("MoveButtons") if mv then add("MoveLeft",mv.Left) add("MoveRight",mv.Right) end
local tg=PG:FindFirstChild("TouchGui") if tg then o[#o+1]="TouchGui enabled "..tostring(tg.Enabled) for _,d in tg:GetDescendants() do if d:IsA("GuiObject") and d.Parent.Name=="TouchControlFrame" then add("TG."..d.Name,d) end end end return table.concat(o,"\\n")'''
