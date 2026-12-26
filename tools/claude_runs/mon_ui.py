"""mon_ui.py <part>.. : live screens of the monetization work, in the Play session that mon_play.py started. Shots go to monetization_final/."""
import os,sys,time,json,base64
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; O=R+'/tools/claude_runs/monetization_final/'; os.makedirs(O,exist_ok=True); fails=0
lua=lambda c,dm="Client",to=50: T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def ck(n,c,why=""):
    global fails; c=bool(c) and "sabuiltin" not in str(why); fails+=not c; print(("ok   " if c else "FAIL ")+n+f"  [{str(why)[:260]}]",flush=True)
def shot(n):
    r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=30)
    for c in r["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"]))
PRE='local P=game.Players.LocalPlayer local PG=P.PlayerGui local H=PG:WaitForChild("AnimeBreakoutHUD") local M=H.GachaModal '
def click(path):  # path: a Luau expression for a button; a real mouse click on its middle
    r=lua(PRE+f'local b={path} if not b then return "none" end return b:GetFullName()')
    if "PlayerGui" not in r or "sabuiltin" in r: raise SystemExit("no button "+path+" "+r[-160:])
    m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","instance_path":"game."+r},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=20); time.sleep(.35); return True
Q=lambda c: lua(PRE+c)
def openStandard():
    if Q('for _,l in PG.LobbyShow:GetDescendants() do if l:IsA("TextButton") and l.Text=="เสร็จ" then l.Name="MonDone" return "card" end end return "no"')=="card": click('PG.LobbyShow:FindFirstChild("MonDone",true)'); time.sleep(.9)
    if Q('return tostring(M.Visible)')!="true": click('H.LobbyHUD:FindFirstChild("OpenGachaBtn",true)'); time.sleep(1.2)
    click('M.StandardTab'); time.sleep(.6)
wake_studio()
for part in sys.argv[1:]:
    print("--",part)
    if part=="tag":
        print(lua('local c=P or game.Players.LocalPlayer local h=c.Character.Head local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Scriptable cam.CFrame=CFrame.lookAt(h.Position+h.CFrame.LookVector*13+Vector3.new(0,3,0),h.Position+Vector3.new(0,2.2,0)) task.wait(.6) return tostring(h.PerkTag.Enabled).." "..h.PerkTag.TextLabel.Text')); shot("tag"); lua('workspace.CurrentCamera.CameraType=Enum.CameraType.Custom')
    elif part=="target":
        openStandard(); shot("standard"); 
        for r in ("Epic","Legendary","Mythic","Prism"):
            click(f'M.BannerView.TargetStrip.Target{r}'); time.sleep(.4)
            if r=="Epic": shot("picker")
            n=Q('local l=M.GachaPage.PageList local a={} for _,c in l:GetChildren() do if c:IsA("TextButton") then table.insert(a,c.Name) end end return table.concat(a,",")')
            ck(f"{r}: event hero not offered","CurseTyrant" not in n and len(n)>3,n)
            click('M.GachaPage.PageList:FindFirstChildWhichIsA("TextButton")'); time.sleep(.6)
        a=lua('local p=game.ReplicatedStorage.Remotes.GetProfile:InvokeServer() return game.HttpService:JSONEncode(p.BannerTarget)'); ck("four targets saved by the server",len(json.loads(a))==4,a); shot("standard_targets")
    elif part=="details":
        openStandard()
        for tab in ("Standard","Event","Orb"):
            click(f'M.{tab}Tab'); time.sleep(.4); click('M.DetailsBtn'); time.sleep(.5); shot("details_"+tab)
            t=Q('local s,n,tot=0,0,"" for _,r in M.GachaPage.PageList:GetChildren() do if r.Name=="Odds" then local l=r:GetChildren() local a,b for _,q in l do if q:IsA("TextLabel") then if not a then a=q.Text else b=q.Text end end end if a=="รวมทั้งหมด" then tot=b elseif not b:find("รวม") then s+=tonumber((b:gsub("%%",""))) n+=1 end end end return string.format("%.6f|%d|%s",s,n,tot)').split("|")
            ck(f"{tab}: printed odds sum",abs(float(t[0])-100)<.0001 and t[2]=="100%",t)
            Q('local l=M.GachaPage.PageList l.CanvasPosition=Vector2.new(0,99999) return 1'); time.sleep(.2); shot("details_"+tab+"_rules"); click('M.GachaPage.PageClose')
    elif part=="shop":
        for flag in ("false","true"):
            lua(f'game.Players:GetPlayers()[1]:SetAttribute("PaidRandomRestricted",{flag})',"Server")
            for tab in ("Passes","Coins"):
                lua(f'game.Players.LocalPlayer.OpenShopEvent:Fire("{tab}","")'); time.sleep(1.2); shot(f"shop_{tab}_restricted_{flag}")
                t=lua('local s=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutShop.ShopModalBackdrop.ShopModal local a={} for _,c in s:FindFirstChildWhichIsA("ScrollingFrame"):GetChildren() do if c:IsA("Frame") then for _,l in c:GetChildren() do if l:IsA("TextLabel") or l:IsA("TextButton") then table.insert(a,l.Text) end end end end return (s.RegionNotice.Visible and "NOTICE " or "")..table.concat(a," | ")')
                if tab=="Coins": ck(f"coins tab, restricted {flag}",("Coin Pack" not in t and t.startswith("NOTICE")) if flag=="true" else (t.count("ครั้งแรก x2!")==5 and "แพ็กเริ่มต้น" in t and not t.startswith("NOTICE")),t)
                else: ck(f"passes tab, restricted {flag}",all(x in t for x in ("Haunted","VIP","สุ่มไว")) and "แพ็กพลังบอล" not in t and (("Hero Pass" in t)==(flag=="false")),t)
        lua('game.Players:GetPlayers()[1]:SetAttribute("PaidRandomRestricted",false)',"Server"); time.sleep(.4)
        b='PG.AnimeBreakoutShop.ShopModalBackdrop.ShopModal'; click(b+':FindFirstChild("StarterDetails",true)'); time.sleep(1); shot("starter_odds"); t=Q(f'return {b}.StarterOdds:FindFirstChildWhichIsA("TextLabel").Text'); ck("starter pack odds page","%" in t,t.replace("\n"," / "))
        lua('game.Players:GetPlayers()[1]:SetAttribute("FirstCoinBonusUsed",true)',"Server"); time.sleep(.5); t=Q(f'local n=0 for _,l in {b}:GetDescendants() do if l:IsA("TextLabel") and l.Text=="ครั้งแรก x2!" then n+=1 end end return tostring(n)'); ck("bonus used: badges gone",t=="0",t)
        lua('game.Players:GetPlayers()[1]:SetAttribute("FirstCoinBonusUsed",false)',"Server"); Q('PG.AnimeBreakoutShop.ShopModalBackdrop.Visible=false return 1')
    elif part=="auto":
        openStandard(); Q('return 1')
        coins=lambda: int(lua('return game.ReplicatedStorage.Remotes.GetProfile:InvokeServer().Coins'))
        print("show skipped:",Q('return tostring(M.SkipCutsceneToggle:FindFirstChildWhichIsA("TextLabel").Text)'))
        if Q('return M.SkipCutsceneToggle:FindFirstChildWhichIsA("TextLabel").Text')!="✓": click('M.SkipCutsceneToggle')
        while "จนเหรียญหมด" not in Q('return M.AutoStopAtBtn.Text'): click('M.AutoStopAtBtn')
        c0=coins(); click('M.AutoBtn'); time.sleep(4); shot("auto_skip"); on=Q('return M.AutoBtn.Text'); click('M.AutoBtn'); time.sleep(1); c1=coins(); time.sleep(2); c2=coins()
        ck("skip mode: rolls by itself, stops at the button",on=="หยุดสุ่มอัตโนมัติ" and c0-c1>=450 and c1==c2 and Q('return M.AutoBtn.Text')=="สุ่มอัตโนมัติ (AUTO)",(on,c0,c1,c2))
        click('M.AutoBtn'); time.sleep(1.5); click('M.CloseBtn'); time.sleep(1); c1=coins(); time.sleep(2); c2=coins(); ck("closing the panel stops it",c1==c2 and Q('return tostring(M.Visible)')=="false",(c1,c2))
    elif part=="autohit":
        openStandard()
        while "Legendary+" not in Q('return M.AutoStopAtBtn.Text'): click('M.AutoStopAtBtn')
        lua('_G.x=1'); click('M.AutoBtn'); t0=time.time(); 
        while time.time()-t0<50 and Q('return M.AutoBtn.Text')!="สุ่มอัตโนมัติ (AUTO)": time.sleep(1)
        time.sleep(1.2); shot("auto_hit"); t=Q('local a={} for _,l in PG.LobbyShow:GetDescendants() do if l:IsA("TextLabel") or l:IsA("TextButton") then table.insert(a,l.Text) end end return table.concat(a," | ")')
        ck("stops by itself at Legendary or better and shows it",any(x in t for x in("LEGENDARY","MYTHIC","PRISM")) and "หยุดสุ่ม" not in t,(round(time.time()-t0),t)); click('PG.LobbyShow:FindFirstChildWhichIsA("Frame",true)') if False else None
    elif part=="autoshow":
        openStandard()
        if Q('return M.SkipCutsceneToggle:FindFirstChildWhichIsA("TextLabel").Text')=="✓": click('M.SkipCutsceneToggle')
        while "จนเหรียญหมด" not in Q('return M.AutoStopAtBtn.Text'): click('M.AutoStopAtBtn')
        click('M.AutoBtn'); time.sleep(3); shot("auto_show"); time.sleep(9); t=Q('return H.AutoBar.Visible and H.AutoBar:FindFirstChildWhichIsA("TextLabel").Text or "hidden"'); ck("with the show: goes on to the next ball","ครั้งที่" in t and "ครั้งที่ 1 " not in t,t)
        click('H.AutoBar.AutoStopBtn'); time.sleep(1.5); shot("auto_stopped"); ck("stop button in the bar returns to the panel",Q('return tostring(M.Visible).." "..tostring(H.AutoBar.Visible)')=="true false"); click('M.SkipCutsceneToggle')
    elif part=="nopass":
        openStandard(); lua('game.Players:GetPlayers()[1]:SetAttribute("Pass_AutoSummon",nil)',"Server"); time.sleep(.3); click('M.AutoBtn'); time.sleep(1); shot("auto_nopass")
        t=Q('local d=PG.AnimeBreakoutShop.ShopModalBackdrop local a={tostring(d.Visible)} for _,l in d.ShopModal:GetChildren() do if l:IsA("TextLabel") then table.insert(a,l.Text) end end return table.concat(a," | ")'); ck("without the pass the shop opens",t.startswith("true") and "ต้องมีพาส 'สุ่มไว / อัตโนมัติ' ก่อน" in t,t)
        lua('game.Players:GetPlayers()[1]:SetAttribute("Pass_AutoSummon",true)',"Server"); Q('PG.AnimeBreakoutShop.ShopModalBackdrop.Visible=false return 1')
    elif part=="extra":
        S=lambda c: lua('local p=game.Players:GetPlayers()[1] '+c,"Server")
        S('p:SetAttribute("PaidRandomRestricted",true) p:SetAttribute("Pass_DoubleCoins",nil)'); lua('game.Players.LocalPlayer.OpenShopEvent:Fire("Passes","")'); time.sleep(1); shot("shop_Passes_restricted_unowned")
        t=Q('local a={} for _,l in PG.AnimeBreakoutShop.ShopModalBackdrop.ShopModal:GetDescendants() do if l:IsA("TextLabel") then table.insert(a,l.Text) end end return table.concat(a," | ")'); ck("restricted, not owned: 2x Coins and Hero Pass hidden, notice shown","2x เหรียญถาวร" not in t and "Hero Pass รายเดือน |" not in t and "VIP Pass" in t and "ไม่เปิดขายในภูมิภาค" in t,t)
        S('p:SetAttribute("PaidRandomRestricted",false) p:SetAttribute("Pass_DoubleCoins",true) p:SetAttribute("Sub_MonthlyHeroPass",true)'); Q('PG.AnimeBreakoutShop.ShopModalBackdrop.Visible=false return 1')
        if Q('return tostring(M.Visible)')=="true": click('M.CloseBtn'); time.sleep(.6)
        lua('local h=game.Players.LocalPlayer.Character.Head local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Scriptable cam.CFrame=CFrame.lookAt(h.Position+h.CFrame.LookVector*13+Vector3.new(0,3,0),h.Position+Vector3.new(0,2.2,0)) task.wait(.5)'); shot("tag_both")
        t=lua('local g=game.Players.LocalPlayer.Character.Head.PerkTag return tostring(g.Enabled)..g.TextLabel.Text'); ck("both tags",t.startswith("true[VIP]") and "[HERO]" in t,t); lua('workspace.CurrentCamera.CameraType=Enum.CameraType.Custom')
        S('local s=Instance.new("Script") s.Source=[[local D=require(game.ServerScriptService.Server.PlayerDataManager) game.ReplicatedStorage.Remotes.GetProfile.OnServerInvoke=function(p) local v=D.GetProfile(p) v.HeroTickets=2 return v end]] s.Parent=game.ServerScriptService task.wait(.3)')
        openStandard(); time.sleep(.6); shot("ticket"); t=Q('return M.RollBtn.Text.." | "..M.ResultBanner.Text'); ck("tickets shown, single summon costs one","สุ่มฟรีด้วยตั๋ว" in t and "ตั๋วสุ่ม 2 ใบ" in t,t); click('M.CloseBtn'); time.sleep(.5)
    elif part=="match":
        lua('game.ReplicatedStorage.Remotes.QuickStartSolo:FireServer(1) task.wait(8)'); t=lua('local h=game.Players.LocalPlayer.Character:FindFirstChild("Head") local g=h and h:FindFirstChild("PerkTag") return tostring(g and g.Enabled)'); shot("match"); ck("tags hidden in a match",t=="false",t)
m.close(); print("UI FAILS",fails)
