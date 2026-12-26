"""spec_screens.py : the lobby button, the spectator's screen and the fighter's corner on phones and a tablet, fed by
states sent from the server of a Play session (the real loop is held off meanwhile). Checks that nothing overlaps."""
from spec_lib import *
import spec_lib
HOOK='''local MM=require(game.ServerScriptService.Server.MatchManager) local Re=game.ReplicatedStorage.Remotes local mode="off" local real=MM.BroadcastState
local base={State="Playing",Stage=1,BossHP=1234,BossMaxHP=2500,Phase=2,Hearts=2,MaxHearts=5,Combo=56,Players={},Frozen=false}
MM.BroadcastState=function() if mode=="off" then return real() end local p=table.clone(base)
 if mode=="lobby" then p={State="Lobby",HeroId="SpottedSurgeon",Circles={},MatchRunning=true} elseif mode=="watch" then p.Spectating=true p.Frozen=true p.Scene={Name="Levitating Slash Zone",Color=Color3.new(1,1,0)}
 elseif mode=="fight" then p.HeroId="SpottedSurgeon" p.TeamGauge=40 p.TeamGaugeMax=100 p.Energy=70 p.EnergyMax=100 p.DashCooldown=0 p.DashMaxCooldown=1 p.Seat=1 p.ReachX=26 p.PaddleSpeed=60 p.Heal={Pct=64,Ready=false,Rest=0,RestMax=18} end Re.GameStateUpdate:FireAllClients(p) end
local b=Instance.new("BindableFunction") b.Name="SpecScreen" b.Parent=game.ServerScriptService b.OnInvoke=function(m) mode=m return true end'''
mode=lambda x: lua(f'return game.ServerScriptService.SpecScreen:Invoke("{x}")',"Server")
def device(n,ori): return lua('local S=game:GetService("StudioDeviceSimulatorService") '+('S:StopSimulationAsync() return "default"' if not n else 'for _,id in S:GetDeviceListAsync() do local i=S:GetDeviceInfoAsync(id) if string.find(tostring(i.Name or id),"'+n+'",1,true) then S:SetDeviceAsync(id) task.wait(.3) S:SetOrientationAsync(Enum.ScreenOrientation.'+ori+') return tostring(i.Name) end end return "no device"'),"Edit")
BOX='''local PG=game.Players.LocalPlayer.PlayerGui local out={} local g=game:GetService("GuiService") local inset=g:GetGuiInset().Y local vp=workspace.CurrentCamera.ViewportSize
local function add(n,b) if not b then return end local q=b while q and q:IsA("GuiObject") do if not q.Visible then return end q=q.Parent end if q and q:IsA('ScreenGui') and not q.Enabled then return end local p,s=b.AbsolutePosition,b.AbsoluteSize out[n]={p.X,p.Y+inset,p.X+s.X,p.Y+s.Y+inset} end
local S=PG.Spectate add("Watch",S.WatchHolder.Watch) local quest=PG:FindFirstChild("Quests") if quest then add("Quest",quest.OpenHolder.Open) end
local H=PG.AnimeBreakoutHUD if H.LobbyHUD.Visible then for _,n in {"OpenHeroesBtn","OpenLoadoutBtn","OpenGachaBtn"} do add(n,H.LobbyHUD.BottomBar:FindFirstChild(n,true)) end add("Play",H.LobbyHUD.PlayCorner.StartSoloBtn) end
if S.Overlay.Visible then add("Boss",S.Overlay.Top.Boss) add("Badge",S.Overlay.Top.Badge) add("Hearts",S.Overlay.Left:FindFirstChild("HeartsPanel")) add("Scene",S.Overlay.Scene) add("Back",S.Overlay.BackHolder.BackToLobby) end
add("Sound",PG.SoundSettings.OpenHolder.Open) for _,n in {"HeartsPanel","ComboBadge","SurgeonHealBadge"} do add("My"..n,H:FindFirstChild(n,true)) end
for _,d in H:GetDescendants() do if d:IsA("GuiObject") and (d.Name=="BossBar" or d.Name=="BossPanel" or d.Name=="BossHUD") then add("My"..d.Name,d) end end
local tg=PG:FindFirstChild("TouchGui") if tg and tg.Enabled then add("Jump",tg:FindFirstChild("JumpButton",true)) end
local t=g.TopbarInset return game.HttpService:JSONEncode({vp={vp.X,vp.Y},bar={t.Min.X,t.Max.Y},b=out})'''
def look(tag):
    d=json.loads(lua(BOX)); D=d["b"]; vx,vy=d["vp"]; bad=[]; N=list(D)
    for i,x in enumerate(N):
        p=D[x]
        if p[0]<0 or p[1]<0 or p[2]>vx or p[3]>vy: bad.append((x,"off screen"))
        if p[0]<d["bar"][0] and p[1]<d["bar"][1]-3 and x!="MyBossPanel": bad.append((x,"under Roblox buttons"))
        for y in N[i+1:]:
            q=D[y]
            if p[0]<q[2]-1 and q[0]<p[2]-1 and p[1]<q[3]-1 and q[1]<p[3]-1: bad.append((x,y))
    ck(f"{tag} {vx:.0f}x{vy:.0f}: {len(D)} things, none overlap",not bad,(bad,{k:[round(v) for v in D[k]] for k in D} if bad else N)); shot("screen_"+tag)
start()
try:
    lua('local s=Instance.new("Script") s.Name="SpecHook2" s.Source=[=====['+HOOK+']=====] s.Parent=game.ServerScriptService game.ServerScriptService:WaitForChild("SpecScreen",6)',"Server")
    for n,ori,t in ((None,"","pc"),("iPhone 1","LandscapeLeft","phone_wide"),("iPhone 1","Portrait","phone_tall"),("iPad","LandscapeLeft","tablet")):
        print("device",device(n,ori)); time.sleep(1.2)
        for w in ("lobby","watch","fight"): mode(w); time.sleep(2); look(t+"_"+w)
        mode("lobby"); time.sleep(1.2)
    mode("off"); e=errors(); ck("0 console errors",not e,e[:4])
finally: print("device",device(None,"")); stop(); m.close()
print("FAILS",spec_lib.fails)
