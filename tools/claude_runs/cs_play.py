"""cs_play.py fresh|old : เดินหน้าจอของขวัญจริงในเพลย์ด้วยเมาส์ (สโตร์ในหน่วยความจำ ไม่แตะเซฟจริง) ภาพลง coop_starter/"""
import sys,time,base64
import cs_push
from cs_push import R,mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/coop_starter/'; m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
state=lambda: T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return True
        time.sleep(.3)
lua=lambda c,dm="Client",to=90: T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def shot(n):
    for c in m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"])); print("  shot",n,flush=True); return
    print("no image",n)
def click(path): print("  click",path.split(".")[-1],T(m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","instance_path":"LocalPlayer.PlayerGui."+path},{"action":"wait","wait_time_ms":80},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=30))[:90],flush=True)
PROF='local p=game.ReplicatedStorage.Remotes.GetProfile:InvokeServer() return "pull="..tostring(p.StarterPull).." gift="..p.GiftTickets.." coins="..p.Coins.." heroes="..#p.UnlockedHeroes.." equipped="..p.EquippedHero.." pity="..tostring(p.Pity.Standard)'
ROLL='local g=game.Players.LocalPlayer.PlayerGui local r=g.AnimeBreakoutHUD.GachaModal return "popup="..tostring(g.StarterGift.Enabled).." modal="..tostring(r.Visible).." roll="..r.RollBtn.Text.." | "..r.ResultBanner.Text:gsub("\\n"," / ").." | badge="..g.AnimeBreakoutHUD:FindFirstChild("GiftBadge",true).Text'
DONE='local g=game.Players.LocalPlayer.PlayerGui.LobbyShow for _,d in g:GetDescendants() do if d:IsA("TextButton") and d.Text=="เสร็จ" then return "card" end end return "no"'
def until_card(s=45):
    t=time.time()
    while time.time()-t<s:
        if lua(DONE)=="card": return round(time.time()-t,1)
        time.sleep(.4)
    return "TIMEOUT"
def teaser(tag):
    # รอจนคัตซีน R เล่นจริงแล้วเก็บภาพ
    t=time.time(); n=0
    # ถนนซ้อมอยู่รอบ X=0 ล็อบบี้อยู่ X<-300
    print("  camera on the street:",lua('local t=os.clock() while workspace.CurrentCamera.CFrame.X<-300 and os.clock()-t<20 do task.wait() end return tostring(workspace.CurrentCamera.CFrame.X>-300).." after "..string.format("%.1f",os.clock()-t)'),flush=True)
    for i in range(12):
        shot(f"{tag}_cutscene_{i}")
        if lua('return tostring(workspace.CurrentCamera.CFrame.X<-300)')=="true": break
which=sys.argv[1]
OLD='{Coins=4321,UnlockedHeroes={"FlameChef","TriplePirate"},EquippedHero="TriplePirate",Pity={Standard=17}}'
try:
    cs_push.mock(m,"nil" if which=="fresh" else OLD)
    m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio(); time.sleep(6)
    print(lua(PROF)); print(lua(ROLL)); shot(which+"_1_popup")
    if which=="fresh":
        click("StarterGift.Box.PullBtn"); time.sleep(.9); shot("fresh_2_machine"); teaser("fresh")
        print("  card after",until_card()); time.sleep(.8); shot("fresh_4_result"); print(lua(PROF))
        lua('for _,d in game.Players.LocalPlayer.PlayerGui.LobbyShow:GetDescendants() do if d:IsA("TextButton") then d.Name=({["เสร็จ"]="CloseCard",["ใช้เลย"]="EquipCard"})[d.Text] or (d.Text:find("ตั๋วฟรี") and "AgainCard") or d.Name if d.Name=="CloseCard" then d.Parent.Name="Card" end end end return 1')
        print(lua('local o={} for _,d in game.Players.LocalPlayer.PlayerGui.LobbyShow.Card:GetChildren() do if d:IsA("TextButton") then o[#o+1]=d.Name.."="..d.Text end end return table.concat(o,", ")'))
        click("LobbyShow.Card.CloseCard"); time.sleep(1.5); shot("fresh_5_lobby_badge"); print(lua(ROLL))
        click("AnimeBreakoutHUD.LobbyHUD.BottomBar.OpenGachaBtnHolder.OpenGachaBtn"); time.sleep(1.5); shot("fresh_6_tickets"); print(lua(ROLL))
        click("AnimeBreakoutHUD.GachaModal.RollBtn"); print("  card after",until_card()); time.sleep(.8); shot("fresh_7_ticket_result"); print(lua(PROF))
    else:
        click("StarterGift.Box.LaterBtn"); time.sleep(.6); print(lua(ROLL)); shot("old_2_later_badge")
        click("AnimeBreakoutHUD.LobbyHUD.BottomBar.OpenGachaBtnHolder.OpenGachaBtn"); time.sleep(1.5); print(lua(ROLL)); shot("old_3_panel_gift")
        click("AnimeBreakoutHUD.GachaModal.DetailsBtn"); time.sleep(.6); shot("old_4_details"); click("AnimeBreakoutHUD.GachaModal.GachaPage.PageClose"); time.sleep(.4)
        TABS='local g=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.GachaModal local o={} for _,n in {"EventTab","StandardTab","OrbTab"} do o[#o+1]=n..(g[n].BackgroundColor3.G>.8 and "*" or "").."@"..tostring(g[n].AbsolutePosition) end local m=game.UserInputService:GetMouseLocation() local top={} for _,x in game.Players.LocalPlayer.PlayerGui:GetGuiObjectsAtPosition(m.X,m.Y-game.GuiService:GetGuiInset().Y) do top[#top+1]=x.Name if #top>3 then break end end return table.concat(o," ").." mouse "..tostring(m).." over "..table.concat(top,",")'
        for tab in ("EventTab","OrbTab","StandardTab","OrbTab","EventTab","StandardTab"):
            click("AnimeBreakoutHUD.GachaModal."+tab); time.sleep(1.2); print(lua(TABS)); print("   ",lua(ROLL))
        shot("old_5_standard_again"); click("AnimeBreakoutHUD.GachaModal.RollBtn"); print("  card after",until_card()); print(lua(PROF))
    con=T(m.tool("get_console_output",timeout=20)); bad=[l[:220] for l in con.splitlines() if any(b in l.lower() for b in ("error","attempt to","stack begin","exception","invalid argument","infinite yield","exhausted")) and "datetimelocale" not in l.lower()]
    print("script errors:",len(bad),*bad[:8],sep="\n  ")
finally:
    m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False); cs_push.push(m,["PlayerDataManager"]); m.close()
