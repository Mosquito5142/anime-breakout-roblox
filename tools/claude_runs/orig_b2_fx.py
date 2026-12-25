"""orig_b2_fx.py - fires every in-play effect batch 2 recoloured (no cutscene on), takes pictures, then runs each hero's R once and counts what is left behind"""
import os,sys,time,base64,io
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
from PIL import Image
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c,d="Client":T(m.tool("execute_luau",{"datamodel_type":d,"code":c},timeout=60))
m.tool("start_stop_play",{"is_start":True},60)
for _ in range(40):
    if "Client" in T(m.tool("get_studio_state")): break
    time.sleep(.4)
time.sleep(4)
print(lua('local Re=game.ReplicatedStorage.Remotes local r=Re.EquipHero:InvokeServer("SpottedSurgeon") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(4) return tostring(r and r.Success)'))
COUNT='''local FX=require(game.Players.LocalPlayer.PlayerScripts.Client.FX) local n,o={},{} for _,q in FX.Folder:GetChildren() do n[q.Name]=(n[q.Name] or 0)+1 end for k,v in n do o[#o+1]=k.."="..v end table.sort(o) return table.concat(o," ")'''
before=lua(COUNT); print("before:",before)
O='local O=workspace.World.Arena:FindFirstChild("Floor",true) local o=O and O.Position or Vector3.zero local E=game.ReplicatedStorage.Remotes.VFXEvent local function f(k,x,z,c,d) d.Kind,d.Color,d.Position=k,Color3.fromHex(c),Vector3.new(o.X+x,o.Y,o.Z+z) if d.To then d.To=Vector3.new(o.X+d.To[1],o.Y,o.Z+d.To[2]) end E:FireAllClients("Power",d) end '
ims=[]
def shot(name,code,wait):
    lua(O+code,"Server"); time.sleep(wait); r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":"f"}); ims.append(Image.open(io.BytesIO(base64.b64decode([c for c in r["result"]["content"] if c.get("type")=="image"][0]["data"]))).convert("RGB").resize((640,375))); time.sleep(.6)
loop=lambda s,n=8:'task.spawn(function() for i=1,%d do %s task.wait(.12) end end)'%(n,s)
shot("beam",loop('f("beam",0,14,"FFD23A",{To={0,-24},Width=14})'),.35)
shot("zone",'f("piercezone",0,0,"C9BAF5",{Radius=16,Duration=3})',1)
shot("warp",loop('f("warp",-8,8,"B9A6F0",{To={8,-10}})'),.3)
shot("cut",loop('f("cut",-18,0,"9F88E6",{To={18,-8},Width=6})'),.3)
shot("teal",loop('f("rushPunch",-6,4,"55B3AC",{Radius=3.5}) f("rushPunch",8,-4,"2F8F8A",{Radius=3.5})'),.3)
shot("finger",loop('f("beam",0,12,"9ED9D3",{To={6,-20},Width=1.8})'),.3)
shot("violet",loop('f("rushPunch",-6,4,"7A66B4",{Radius=3.8}) f("boom",8,-4,"7A66B4",{Radius=7})'),.3)
shot("roller",'f("roadroller",0,-20,"E8C24A",{})',.6)
shot("stop",'f("knife",-6,8,"E8C24A",{To={-6,-12}}) f("timestop",0,0,"2F8F8A",{Duration=1.2})',.5)
c=Image.new("RGB",(1920,1125))
for i,x in enumerate(ims): c.paste(x,(i%3*640,i//3*375))
c.save(R+"/tools/claude_runs/originality_batch2/_fx.jpg"); time.sleep(5)
print("after effects:",lua(COUNT))
for h in ("RoyalPrince","SpottedSurgeon","GoldenNightLord"):
    print(h,lua('''local Re=game.ReplicatedStorage.Remotes local n=0 local k=Re.CutsceneEvent.OnClientEvent:Connect(function() n+=1 end) Re.EquipHero:InvokeServer("%s") task.wait(.3) Re.QuickStartSolo:FireServer(1) task.wait(1.5) Re.TestEnergy:FireServer(true)
for i=1,14 do Re.TriggerUltimate:FireServer("R") task.wait(.25) if n>0 then break end end task.wait(11) k:Disconnect() return "R played "..n'''%h),"|",lua(COUNT))
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield")
e=[l for l in T(m.tool("get_console_output")).splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
print("errors",len(e),e[:5]); m.tool("start_stop_play",{"is_start":False},40); m.close()
