"""lobbyhud_play.py <part>.. : Play-session tests of the lobby HUD (start data layout:<name> clicks shot:<name> console stop). Shots: lobby_hud_redesign/."""
import os,sys,time,json,base64
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; O=R+'/tools/claude_runs/lobby_hud_redesign/'; os.makedirs(O,exist_ok=True); fails=0
state=lambda: T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return True
        time.sleep(.3)
lua=lambda c,dm="Client",to=50: T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def ck(n,c,why=""):
    global fails; fails+=not c; print(("ok   " if c else "FAIL ")+n+f"  [{str(why)[:700]}]",flush=True)
def shot(n):
    for c in m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=30)["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"])); return
    print("no image",n)
PRE='local P=game.Players.LocalPlayer local PG=P.PlayerGui local H=PG:WaitForChild("AnimeBreakoutHUD") local L=H.LobbyHUD local C=P.PlayerScripts.Client '
Q=lambda c: lua(PRE+c)
last='LV1'
def click(e):
    r=Q(f'local b={e} if not b then return "none" end return b:GetFullName()')
    if "PlayerGui" not in r: raise SystemExit("no button "+e+" "+r[-200:])
    m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","instance_path":"game."+r},{"action":"wait","wait_time_ms":150},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=20); time.sleep(.4)
    global last; now=Q('return L.PlayCorner.StartSoloBtn.Sub.Text.." log "..table.concat(_G.log or {}," ")'); Q('if not _G.log then _G.log={} game:GetService("UserInputService").InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then table.insert(_G.log,string.format("%d,%d@%.1f",i.Position.X,i.Position.Y,os.clock()%1000)) end end) end return 1')
    if now[:3]!=last: print("   stage",last,"->",now[-260:],"after",e); last=now[:3]
LAY='''local o={} local function add(n,b,cap) if not b then o[#o+1]=n.."=MISSING" return end local v=b local q=b while q and q:IsA("GuiObject") do if not q.Visible then v=nil end q=q.Parent end if q and q:IsA("ScreenGui") and not q.Enabled then v=nil end if not v then return end
 local p,s=b.AbsolutePosition,b.AbsoluteSize local st=b:FindFirstChildOfClass("UIStroke") o[#o+1]=string.format("%s=%d,%d,%d,%d",n,p.X,p.Y,p.X+s.X,p.Y+s.Y) if cap then local c=b.Parent.Caption local t=c.TextBounds local x=c.AbsolutePosition.X+c.AbsoluteSize.X/2 o[#o+1]=string.format("%s_word=%d,%d,%d,%d",n,x-t.X/2,c.AbsolutePosition.Y,x+t.X/2,c.AbsolutePosition.Y+c.AbsoluteSize.Y) end end
 add("Coin",L.TopBar.CoinPill) add("Audio",PG.SoundSettings.OpenHolder.Open,true) add("Shop",PG.AnimeBreakoutShop.OpenShopBtnHolder.OpenShopBtn,true) add("Bag",PG.AnimeBreakoutInventory.OpenInventoryBtnHolder.OpenInventoryBtn,true) add("Quest",PG.Quests.OpenHolder.Open,true)
 for _,n in {"OpenHeroesBtn","OpenLoadoutBtn","OpenGachaBtn"} do add(n,L.BottomBar:FindFirstChild(n,true),true) end add("Play",L.PlayCorner.StartSoloBtn) add("Stages",L.PlayCorner.Stages) add("Queue",H.LobbyHUD.QueueBanner)
 local tg=PG:FindFirstChild("TouchGui") local j=tg and tg:FindFirstChild("JumpButton",true) if j and tg.Enabled then add("Jump",j) end
 local i=game:GetService("GuiService").TopbarInset local g=game:GetService("GuiService"):GetGuiInset() local vp=workspace.CurrentCamera.ViewportSize
 return table.concat(o,";").."|"..string.format("%d,%d,%d,%d,%d,%d,%d",vp.X,vp.Y,i.Min.X,i.Min.Y,i.Max.X,i.Max.Y,g.Y)'''
def layout(tag):
    r=Q(LAY); a,b=r.split("|"); vx,vy,ix,_,ixx,iy,gy=map(int,b.split(",")); D={k:list(map(int,v.split(","))) for k,v in (x.split("=") for x in a.split(";"))}
    for k in D: D[k][1]+=gy; D[k][3]+=gy
    N=list(D); bad=[]
    for i,x in enumerate(N):
        for y in N[i+1:]:
            p,q=D[x],D[y]
            if y.startswith(x): continue
            if p[0]<q[2] and q[0]<p[2] and p[1]<q[3] and q[1]<p[3]: bad.append((x,y))
        p=D[x]
        if p[0]<0 or p[1]<0 or p[2]>vx or p[3]>vy: bad.append((x,"off screen"))
        if p[0]<ix and p[1]<iy: bad.append((x,"under Roblox buttons"))
    top=[D[k] for k in("Bag","Shop","Audio","Coin") if k in D]; gaps=[q[0]-p[2] for p,q in zip(top,top[1:])]
    ck(f"layout {tag} {vx}x{vy}: nothing overlaps, gaps>=10",not bad and len(gaps)==3 and min(gaps)>=10,(bad,"gaps",gaps,"topbar",ix,iy,D))
wake_studio()
for a in sys.argv[1:]:
    p,_,arg=a.partition(":"); print("--",a)
    if p=="start":
        if "Client" in state(): print("ALREADY PLAYING - not mine"); sys.exit(1)
        m.tool("start_stop_play",{"is_start":True},timeout=60); print(wait(True)); time.sleep(9)
    elif p=="shot": shot(arg)
    elif p=="layout": layout(arg); shot("lobby_"+arg)
    elif p=="device":  # device:<name part>,<Portrait|LandscapeLeft> or device:default
        n,_,ori=arg.partition(",")
        print(lua(('local S=game:GetService("StudioDeviceSimulatorService") print("ui-test: switching") '+('S:StopSimulationAsync() return S:GetDeviceAsync()' if n=="default" else 'for _,id in S:GetDeviceListAsync() do local i=S:GetDeviceInfoAsync(id) if string.find(tostring(i.Name or id),"'+n+'",1,true) then S:SetDeviceAsync(id) task.wait(.3) S:SetOrientationAsync(Enum.ScreenOrientation.'+(ori or "LandscapeLeft")+') return tostring(i.Name) end end return "no device"')),"Edit")); time.sleep(1.5)
    elif p=="lua": print(Q(arg))
    elif p=="server": print(lua(arg,"Server"))
    elif p=="clicks":
        vis=lambda e: Q(f'return tostring({e})')=="true"
        click('L.BottomBar:FindFirstChild("OpenHeroesBtn",true)'); time.sleep(1.8); shot("click_hero"); k=Q('for _,b in PG.LobbyShow:GetDescendants() do if b:IsA("TextButton") and b.Text=="กลับ" then b.Name="TestBack" return "hero page" end end return "none"'); ck("hero circle opens the hero page, lobby buttons away",k=="hero page" and not vis('PG.AnimeBreakoutShop.OpenShopBtnHolder.Visible') and not vis('PG.AnimeBreakoutInventory.OpenInventoryBtnHolder.Visible'),k); click('PG.LobbyShow:FindFirstChild("TestBack",true)'); time.sleep(1.5); ck("back to the lobby",vis('L.Visible') and vis('PG.AnimeBreakoutShop.OpenShopBtnHolder.Visible'))
        click('L.BottomBar:FindFirstChild("OpenLoadoutBtn",true)'); time.sleep(1.8); shot("click_ball"); ck("ball circle opens the ball styles",vis('H.LoadoutModal.Visible')); click('H.LoadoutModal.CloseBtn'); time.sleep(1.5)
        click('L.BottomBar:FindFirstChild("OpenGachaBtn",true)'); time.sleep(1.8); shot("click_gacha"); ck("gacha circle opens the summon",vis('H.GachaModal.Visible')); click('H.GachaModal.CloseBtn'); time.sleep(1.5)
        click('PG.AnimeBreakoutInventory.OpenInventoryBtnHolder.OpenInventoryBtn'); time.sleep(1); shot("click_bag"); d='PG.AnimeBreakoutInventory:FindFirstChildWhichIsA("TextButton")'; ck("bag opens",vis(d+'.Visible')); Q(d+'.Visible=false return 1'); time.sleep(.3)
        click('PG.AnimeBreakoutShop.OpenShopBtnHolder.OpenShopBtn'); time.sleep(1); shot("click_shop"); d='PG.AnimeBreakoutShop.ShopModalBackdrop'; ck("shop opens",vis(d+'.Visible')); Q(d+'.Visible=false return 1'); time.sleep(.3)
        click('L.TopBar.CoinPill'); time.sleep(1); shot("click_coin"); ck("coin + opens the shop",vis(d+'.Visible')); Q(d+'.Visible=false return 1'); time.sleep(.3)
        click('PG.SoundSettings.OpenHolder.Open'); shot("click_audio"); ck("sound opens",vis('PG.SoundSettings.Panel.Visible')); click('PG.SoundSettings.Panel.MasterToggle'); click('PG.SoundSettings.Panel.Close'); shot("audio_muted"); ck("muted speaker",vis('PG.SoundSettings.OpenHolder.Open.Icon.Off.Visible')); click('PG.SoundSettings.OpenHolder.Open'); click('PG.SoundSettings.Panel.MasterToggle'); click('PG.SoundSettings.Panel.Close')
        click('PG.Quests.OpenHolder.Open'); time.sleep(.6); shot("click_quest"); ck("quests open",vis('PG.Quests.Panel.Visible')); click('PG.Quests.Panel.Close')
    elif p=="restricted":  # VIP where paid random items are restricted: the card says so, no daily coins, no +10%
        S=lambda c: lua('local p=game.Players:GetPlayers()[1] '+c,"Server"); old=S('return tostring(p:GetAttribute("PaidRandomRestricted"))')
        for v,want in (("false","+10% + ป้าย"),("true","ได้เฉพาะป้าย [VIP]")):
            S(f'p:SetAttribute("PaidRandomRestricted",{v})'); time.sleep(.3); Q('P.OpenShopEvent:Fire("Passes","") return 1'); time.sleep(.8); t=Q('local c=PG.AnimeBreakoutShop:FindFirstChild("VIP",true) local a={} for _,l in c:GetChildren() do if l:IsA("TextLabel") then a[#a+1]=l.Text end end return table.concat(a," | ")'); ck("VIP card, restricted "+v,want in t,t); shot("vip_restricted_"+v)
        S(f'p:SetAttribute("PaidRandomRestricted",{old})'); Q('PG.AnimeBreakoutShop.ShopModalBackdrop.Visible=false return 1')
    elif p=="testmode":  # testmode:false before a Play for a real new player; testmode:true puts it back
        print(lua(f'local s=game.ReplicatedStorage.Shared.GameConfig local n s.Source,n=string.gsub(s.Source,"GameConfig.TEST_MODE = %a+","GameConfig.TEST_MODE = {arg}",1) return n.." "..string.match(s.Source,"GameConfig.TEST_MODE = %a+")',"Edit"))
    elif p=="first":  # needs testmode:false
        B='L.PlayCorner.StartSoloBtn'; shot("first_time"); t=Q(f'return {B}.Big.Text.." "..tostring(L.PlayCorner.Stages.Visible)'); click(B); time.sleep(1.8); ck("new player: the button leads to the free summon",t=="สุ่มฟรี false" and Q('return tostring(H.GachaModal.Visible)')=="true",t); shot("first_summon"); click('H.GachaModal.CloseBtn'); time.sleep(1.2)
        r=Q('local x=game.ReplicatedStorage.Remotes.RollHero:InvokeServer("Standard",1) return tostring(x.Success).." "..tostring(x.HeroId).." "..tostring(x.Coins)'); Q('return 1'); lua('local p=game.Players:GetPlayers()[1] p:SetAttribute("CopiesBought",1)',"Server"); time.sleep(1.5); print("summoned",r); click('L.PlayCorner.Stages.LV2'); t=Q(f'return {B}.Big.Text.." "..{B}.Sub.Text.." "..tostring(L.PlayCorner.Stages.LV2.Lock.Visible)'); shot("stage_locked"); ck("LV2 closed: padlock and the reason",t=="สู้เลย! ชนะ LV1 ก่อน true",t); time.sleep(2); t=Q(f'return {B}.Sub.Text'); ck("then LV1 again",t.startswith("LV1"),t); layout("new_player")
    elif p=="queue":
        lua('local c=game.Players:GetPlayers()[1].Character c:PivotTo(CFrame.new(require(game.ReplicatedStorage.Shared.GameConfig).PARTY_CIRCLES[2]+Vector3.new(0,4,0)))',"Server"); time.sleep(2); layout("queue"); shot("queue"); ck("in a circle: banner shown",Q('return tostring(L.QueueBanner.Visible)')=="true"); Q('game.ReplicatedStorage.Remotes.LeaveQueue:FireServer() return 1'); lua('game.Players:GetPlayers()[1].Character:PivotTo(CFrame.new(require(game.ReplicatedStorage.Shared.GameConfig).PARTY_CIRCLES[2]+Vector3.new(0,4,25)))',"Server")
    elif p=="stages":
        for n in (2,3,1):
            click(f'L.PlayCorner.Stages.LV{n}'); print("LV",n,Q(f'local b=L.PlayCorner.Stages.LV{n} return L.PlayCorner.StartSoloBtn.Sub.Text.." lock "..tostring(b.Lock.Visible)'))
    elif p=="play":
        click('L.PlayCorner.StartSoloBtn'); time.sleep(9); shot("match"); r=Q('return table.concat({tostring(L.Visible),tostring(PG.AnimeBreakoutShop.OpenShopBtnHolder.Visible),tostring(PG.AnimeBreakoutInventory.OpenInventoryBtnHolder.Visible),tostring(H:FindFirstChild("MatchHUD") and H.MatchHUD.Visible),tostring(require(C.LobbyShow).InMatch)}," ")'); ck("play starts the match and hides the lobby",r.startswith("false false false"),r)
    elif p=="data":
        r=lua('''local G=require(game.ReplicatedStorage.Shared.GameConfig) local o={} for _,b in G.Banners do local s=0 local n={} for _,x in b.Odds do s+=x.Chance n[x.Hero.Id]=(n[x.Hero.Id] or 0)+x.Chance end o[#o+1]=string.format("%s sum=%.10f pity=%d feat=%s CT=%s SS=%s HS=%s",b.Id,s,b.Pity,tostring(b.Featured),tostring(n.CurseTyrant),tostring(n.SpottedSurgeon),tostring(n.HauntedSwordsman)) end
 local B=require(game.ReplicatedStorage.Shared.BannerTarget) local pr={} for _,h in B.Pool("Prism") do pr[#pr+1]=h.Id end o[#o+1]="target CurseTyrant valid="..tostring(B.IsValid("Mythic","CurseTyrant")).." prism targets="..table.concat(pr,",") return table.concat(o,"\\n")''',"Server"); print(r)
        ck("banners","Event sum=100.0000000000 pity=120 feat=CurseTyrant CT=0.4 " in r and "Standard sum=100.0000000000 pity=40 feat=nil CT=nil SS=0.075 HS=0.075" in r and "valid=false" in r)
        r=Q('local x=game.ReplicatedStorage.Remotes.SetBannerTarget:InvokeServer("Mythic","CurseTyrant") return tostring(x.Success).." "..tostring(x.Message)'); ck("server refuses CurseTyrant as target",r.startswith("false"),r)
    elif p=="console":
        c=T(m.tool("get_console_output",timeout=20)); n=[l for l in c.splitlines() if any(b in l.lower() for b in("error","exception","stack begin","attempt to","invalid argument","infinite yield","exhausted","expected","warn"))]; print("console lines",len(c.splitlines()),"suspicious",len(n)); [print("  ",l[:260]) for l in n[:30]]
    elif p=="stop": m.tool("start_stop_play",{"is_start":False},timeout=40); print("stopped",wait(False))
m.close(); print("FAILS",fails)
