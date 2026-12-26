"""aw1_ui.py <step> ... - drives the Codex by hand in one Play session that stays open between calls.
steps: start | stop | click:<button name> | shot:<file> | wait:<s> | dev:<device id or default> | port | find:<text> | lua:<code> | view:<pair> | errs"""
import os,sys,time,json,base64,io
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from PIL import Image
out=R+"/tools/claude_runs/awakening_wave1/"; m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=60): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def img(r):
    if isinstance(r,dict):
        if r.get("type")=="image": return r.get("data") or r["source"]["data"]
        r=list(r.values())
    if isinstance(r,list):
        for v in r:
            d=img(v)
            if d: return d
def shot(n):
    from review_hero_v2_wake import wake_studio
    wake_studio(); time.sleep(.5)
    d=img(m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)); I=Image.open(io.BytesIO(base64.b64decode(d))).convert("RGB"); I.thumbnail((1280,1280)); I.save(out+n+".jpg",quality=88); print("shot",n)
FIND='''local function find(n) for _,d in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if d.Name==n and d:IsA("GuiButton") then local v=d local ok=true while v and v:IsA("GuiObject") do ok=ok and v.Visible v=v.Parent end if ok and v and (not v:IsA("ScreenGui") or v.Enabled) then return d end end end end
'''
def click(n):
    p=lua(FIND+f'''local b for i=1,40 do b=find("{n}") if b then break end task.wait(.1) end if not b then return "none" end task.wait(.15) b=find("{n}") or b local c=b.AbsolutePosition+b.AbsoluteSize/2 return math.round(c.X)..","..math.round(c.Y)..","..math.round(b.AbsoluteSize.X).."x"..math.round(b.AbsoluteSize.Y)''')
    print("click",n,p)
    if p=="none": return
    x,y,_=p.split(","); m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","x":int(x)+OX,"y":int(y)+OY},{"action":"wait","wait_time_ms":80},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=30)
OX=OY=0
for a in sys.argv[1:]:
    k,_,v=a.partition(":")
    if k=="off": OX,OY=map(int,v.split(",")); continue # the notch, which clicks do not know about
    if k=="start":
        if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
        m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True)
        from review_hero_v2_wake import wake_studio
        wake_studio(); print(lua('if not game:IsLoaded() then game.Loaded:Wait() end game.Players.LocalPlayer.PlayerGui:WaitForChild("LobbyShow",20) task.wait(4) return "ready"'))
    elif k=="stop": m.tool("start_stop_play",{"is_start":False},timeout=40)
    elif k=="click": click(v)
    elif k=="shot": shot(v)
    elif k=="wait": time.sleep(float(v))
    elif k=="dev": print(lua(f'local D=game:GetService("StudioDeviceSimulatorService") {"D:StopSimulationAsync()" if v=="default" else f"""D:SetDeviceAsync("{v}")"""} task.wait(.6) return tostring(workspace.CurrentCamera.ViewportSize)',"Edit"))
    elif k in("port","land"): print(lua(f'local D=game:GetService("StudioDeviceSimulatorService") D:SetOrientationAsync(Enum.ScreenOrientation.{"Portrait" if k=="port" else "LandscapeLeft"}) task.wait(.6) return "ok"',"Edit"))
    elif k=="lua": print(lua(v))
    elif k=="srv": print(lua(v,"Server"))
    elif k=="wake":
        from review_hero_v2_wake import wake_studio
        wake_studio(); time.sleep(.8)
    elif k=="names": print(lua('local o={} for _,d in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if d:IsA("GuiButton") then local v=d local ok=true while v and v:IsA("GuiObject") do ok=ok and v.Visible v=v.Parent end if ok and v and v.Enabled then o[#o+1]=d.Name end end end return table.concat(o," ")'))
    elif k=="grant": # <hero>,<copies>[,<level>] : through the real summon, in this play session only (saves are off in Studio)
        h,n,*l=v.split(","); src=f"""local V=game.ServerScriptService.Server local D=require(V.PlayerDataManager) local G=require(game.ReplicatedStorage.Shared.GameConfig) local p=game.Players:GetPlayers()[1]
local b=G.BannerById.Standard local o,r=b.Odds,b.PityRank b.Odds={{{{Hero=G.HeroById["{h}"],Chance=100}}}} b.PityRank=0 if #require(V.PlayerDataManager)._Real(p).UnlockedHeroes==0 then D.RollHero(p,"Standard",1) end
for i=1,{n} do D.RollHero(p,"Standard",1) end b.Odds,b.PityRank=o,r for i=1,{l[0] if l else 0} do task.wait(.45) D.AwakenHero(p,"{h}") end local q=D.GetProfile(p) print("AWGRANT",q.Dupes["{h}"],q.Awaken["{h}"],q.Shards)"""
        src=src.replace("if #require(V.PlayerDataManager)._Real(p).UnlockedHeroes==0 then D.RollHero(p,\"Standard\",1) end",f'if D.GetProfile(p).FirstFree or not _G.AwHave then D.RollHero(p,"Standard",1) _G.AwHave=true end')
        lua(f'local s=Instance.new("Script") s.Name="AwGrant" s.Source=[=[{src}]=] s.Parent=game.ServerScriptService task.wait({0.6+0.5*int(l[0] if l else 0)})',"Server")
        print("grant",[x for x in T(m.tool("get_console_output")).splitlines() if "AWGRANT" in x][-1:]); lua('local C=game.Players.LocalPlayer.PlayerScripts.Client local p=game.ReplicatedStorage.Remotes.GetProfile:InvokeServer() local s=Instance.new("LocalScript") s.Source=[[local L=require(game.Players.LocalPlayer.PlayerScripts.Client.LobbyShow) L.ProfileChanged:Fire(game.ReplicatedStorage.Remotes.GetProfile:InvokeServer())]] s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(.5)')
    elif k=="heroes": # hero select standing on <hero>
        lua(f'local s=Instance.new("LocalScript") s.Source=[=[local L=require(game.Players.LocalPlayer.PlayerScripts.Client.LobbyShow) local u={{}} for _,h in require(game.ReplicatedStorage.Shared.GameConfig).Heroes do u[h.Id]=true end L.HeroSelect("TriplePirate",{{}},u,function() return true end,function() L.Abort() end,"{v}")]=] s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(1)'); print("heroes",v)
    elif k=="page":
        lua(f'local s=Instance.new("LocalScript") s.Source=[=[local L=require(game.Players.LocalPlayer.PlayerScripts.Client.LobbyShow) local u={{}} for _,h in require(game.ReplicatedStorage.Shared.GameConfig).Heroes do u[h.Id]=true end require(game.Players.LocalPlayer.PlayerScripts.Client.AwakeningUI).Open("{v}",u,function() L.Abort() end)]=] s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(1)'); print("page",v)
    elif k=="lock": # <hero>,<owned>,<owned>...: the Codex as somebody with only these heroes sees it
        h,*o=v.split(","); src=f'local C=game.Players.LocalPlayer.PlayerScripts.Client local L=require(C.LobbyShow) local X=require(C.FusionCodex) X.Open("{h}",{{{",".join(i+"=true" for i in o)}}},function(id) print("codex closed at "..id) L.Abort() end)'
        lua(f'local s=Instance.new("LocalScript") s.Name="CodexLockTest" s.Source=[=[{src}]=] s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(1)'); print("opened",v)
    elif k=="fit": # text that does not fit its label, and buttons below 44 px
        print(lua('''local g=game.Players.LocalPlayer.PlayerGui.LobbyShow local r=g:FindFirstChild("AwakeningUI") or g:FindFirstChild("HeroSelect") or g:FindFirstChild("FusionCodex") if not r then return "no page" end local o={"size "..tostring(r.AbsoluteSize)}
for _,d in r:GetDescendants() do if d:IsA("GuiButton") and math.min(d.AbsoluteSize.X,d.AbsoluteSize.Y)<43.5 then o[#o+1]="small "..d.Name..tostring(d.AbsoluteSize) end
if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text~="" and not d.TextFits then o[#o+1]="cut "..d.Name..": "..d.Text:sub(1,60).." "..tostring(d.AbsoluteSize) end end return table.concat(o,"\\n")'''))
    elif k=="view": # one preview from the open card: starts, plays, comes back to the same pair
        t=time.time(); click("PreviewBtn")
        print(v,lua('''local g=game.Players.LocalPlayer.PlayerGui:FindFirstChild("LobbyShow",true) for i=1,120 do if g:FindFirstChild("FusionPreview",true) then break end task.wait(.05) end return "street "..tostring(g:FindFirstChild("FusionPreview",true)~=nil)'''))
        for i,s in enumerate([2.6,0.7,0.6,0.5]): time.sleep(s if i else max(0,s-0)); shot(f"preview_{v}_{i+1}")
        print(lua('''local g=game.Players.LocalPlayer.PlayerGui:FindFirstChild("LobbyShow",true) for i=1,200 do if g:FindFirstChild("FusionCodex",true) then break end task.wait(.05) end local c=g:FindFirstChild("FusionCodex",true) task.wait(1) local o={} for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end
local balls=0 for _,d in workspace:GetDescendants() do if d:GetAttribute("Practice") then balls+=1 end end local t="" for _,d in c and c:GetDescendants() or {} do if d.Name=="Backdrop" then t=d.Text end end return "back "..tostring(c~=nil).." pair "..t.." left "..game.HttpService:JSONEncode(o).." practice "..balls'''))
    elif k=="film": # <name>,<seconds>,<button to press>[,<fps>] : records, presses, cuts to frames
        import subprocess; n,sec,b,*fps=v.split(","); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(.5); click(b); time.sleep(float(sec))
        r=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]; os.makedirs(out+"film",exist_ok=True)
        subprocess.run(["ffmpeg","-y","-v","error","-i",r,"-vf",f"fps={fps[0] if fps else 8},scale='min(1280,iw)':-2","-q:v","3",f"{out}film/{n}_%03d.jpg"]); print("film",n,len([x for x in os.listdir(out+"film") if x.startswith(n+"_")]))
        subprocess.run(["ffmpeg","-y","-v","error","-i",f"{out}film/{n}_%03d.jpg","-vf","scale=400:-2,tile=5x6","-frames:v","1",f"{out}film/{n}-sheet.jpg"])
    elif k=="errs":
        con=T(m.tool("get_console_output")); open(out+"console_ui.txt","w",encoding="utf8").write(con)
        BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]"); L=con.splitlines()
        E=[i for i,l in enumerate(L) if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
        print("errors",len(E)); [print("  ",L[j][:220]) for i in E[:6] for j in range(i,min(i+3,len(L)))]
m.close()
