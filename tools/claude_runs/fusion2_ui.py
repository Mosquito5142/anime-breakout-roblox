"""fusion2_ui.py <PairId> ... - opens each pair's card in the Fusion Codex, clicks its preview button, films the scene, and checks that it comes back clean.
Frames and sheet_<pair>.jpg go to fusion_wave2/."""
import os,sys,time,json,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from PIL import Image
from review_hero_v2_wake import wake_studio
HERO={"GoldenPressure":"GoldenChampion","TwinCaptains":"CrimsonCaptain","OpRoomBlades":"SpottedSurgeon","BlueFlameFeast":"FlameChef","RedDiagnosis":"CrimsonCaptain"}
pairs=sys.argv[1:] or list(HERO); out=R+"/tools/claude_runs/fusion_wave2/"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return
        time.sleep(.2)
def lua(c,to=60): return T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=to)).strip()
FIND='''local function find(n) for _,d in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if d.Name==n and d:IsA("GuiButton") then local v=d local ok=true while v and v:IsA("GuiObject") do ok=ok and v.Visible v=v.Parent end if ok and v and (not v:IsA("ScreenGui") or v.Enabled) then return d end end end end
'''
def click(n):
    p=lua(FIND+f'''local b for i=1,60 do b=find("{n}") if b then break end task.wait(.05) end if not b then return "none" end task.wait(.12) b=find("{n}") or b local c=b.AbsolutePosition+b.AbsoluteSize/2 return math.round(c.X)..","..math.round(c.Y)''')
    assert p!="none",n
    x,y=map(int,p.split(",")); m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"moveTo","x":x,"y":y},{"action":"wait","wait_time_ms":60},{"action":"mouseButtonClick","mouse_button":"left"}]},timeout=30)
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
lua('if not game:IsLoaded() then game.Loaded:Wait() end game.Players.LocalPlayer.PlayerGui:WaitForChild("LobbyShow",20) task.wait(3)')
# hooks: when the scene starts and ends, and every Neon part that is on the stage meanwhile
lua('''local s=Instance.new("LocalScript") s.Name="FusionWatch" s.Source=[=[local C=script.Parent.Client local FX=require(C.FX) local K=require(C.SkillShow) local play=K.Play _G.W={}
K.Play=function(d,...) local w={id=d.SkillId,t0=os.time()+os.clock()%1,at=workspace:GetServerTimeNow(),neon={},frames=0} _G.W[d.SkillId]=w local on=true
 local R=game:GetService("RunService") local function look(sig,k) w[k]={} task.spawn(function() while on do sig:Wait() if not on then break end if k=="drawn" then w.frames+=1 end for _,q in FX.Folder:GetDescendants() do if q:IsA("BasePart") and q.Material==Enum.Material.Neon and q.Transparency<1 and q.Position.Y>-50 then local n=q:GetFullName():gsub("^Workspace%.","") local z=w[k][n] or {n=0,first=workspace:GetServerTimeNow()-w.at} z.n+=1 z.last=workspace:GetServerTimeNow()-w.at w[k][n]=z end end end end) end
 look(R.PreRender,"mid") look(R.PreAnimation,"drawn") -- drawn: after every script of the render step, so it is what the frame shows
 task.spawn(function() local q=Instance.new("Part") q.Name="PlantedControl" q.Anchored=true q.CanCollide=false q.Size=Vector3.one*.05 q.Transparency=.98 q.CFrame=CFrame.new(0,-20,0) q.Parent=FX.Folder task.wait(1) q.Material=Enum.Material.Neon task.wait(.2) q:Destroy() end) -- control: the drawn count must catch this one
 local r=play(d,...) on=false w.took=workspace:GetServerTimeNow()-w.at return r end
local b=Instance.new("BindableFunction") b.Name="OpenCodex" b.Parent=script.Parent b.OnInvoke=function(h) local L=require(C.LobbyShow) task.spawn(function() require(C.FusionCodex).Open(h,{},function() L.Abort() end) end) end
b:SetAttribute("Ready",true)
script.Parent.WatchGet.OnInvoke=function() return _G.W end]=] local g=Instance.new("BindableFunction") g.Name="WatchGet" g.Parent=game.Players.LocalPlayer.PlayerScripts s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(.5)''')
COUNT='''local o={} for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end local n=0 for _,d in workspace:GetDescendants() do if d:GetAttribute("Practice") then n+=1 end end return game.HttpService:JSONEncode(o).." practice "..n'''
jobs=[]
def fmt(z): return {k:'%dx %.2f-%.2fs'%(v['n'],v['first'],v['last']) for k,v in z.items()} if z else 0
for q in pairs:
    lua(f'game.Players.LocalPlayer.PlayerScripts.OpenCodex:Invoke("{HERO[q]}")'); click(q); time.sleep(.25)
    before=lua(COUNT)
    m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); tv=time.time()
    click("PreviewBtn")
    r=json.loads(lua(f'''local g=game.Players.LocalPlayer.PlayerScripts.WatchGet for i=1,400 do local w=g:Invoke()["{q}"] if w and w.took then break end task.wait(.03) end local w=g:Invoke()["{q}"] return game.HttpService:JSONEncode({{took=w and w.took,mid=w and w.mid,drawn=w and w.drawn,frames=w and w.frames,ago=w and workspace:GetServerTimeNow()-w.at}})'''))
    start=time.time()-r["ago"]-tv
    v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
    back=lua('''local g=game.Players.LocalPlayer.PlayerGui.LobbyShow for i=1,160 do if g:FindFirstChild("FusionCodex",true) then break end task.wait(.03) end local c=g:FindFirstChild("FusionCodex",true) task.wait(.8) local t="" for _,d in c and c:GetDescendants() or {} do if d.Name=="Backdrop" then t=d.Text end end return tostring(c~=nil).." "..t''')
    print(q,"scene %.2fs frames %s Neon drawn %s | seen mid-frame %s | back in Codex: %s"%(r["took"] or -1,r["frames"],fmt(r["drawn"]),fmt(r["mid"]),back),"\n   before",before,"\n   after ",lua(COUNT),flush=True)
    for i in range(12): jobs.append((q,i,subprocess.Popen(["ffmpeg","-y","-v","error","-ss","%.2f"%(start+.35+i*.4),"-i",v,"-frames:v","1","-vf","scale=960:-2","-q:v","3",f"{out}{q}_{i:02d}.jpg"])))
con=T(m.tool("get_console_output")); open(out+"console_ui.txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:8]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
[p.wait() for _,_,p in jobs]
for q in pairs:
    f=[Image.open(f"{out}{q}_{i:02d}.jpg") for i in range(12) if os.path.exists(f"{out}{q}_{i:02d}.jpg")]
    if not f: print("no frames",q); continue
    w,h=640,int(640*f[0].height/f[0].width); s=Image.new("RGB",(w*3,h*((len(f)+2)//3)))
    for i,x in enumerate(f): s.paste(x.resize((w,h)),(i%3*w,i//3*h))
    s.save(f"{out}sheet_{q}.jpg",quality=86)
