"""orig_b6_close.py <Hero>[:yaw] ... - close-ups on the stage that orig_shot.py left standing (play mode)"""
import sys,os,base64,io,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper as h
from PIL import Image
m=h.MCP();m.init(); ims=[]
for a in sys.argv[1:]:
    n,y=(a+":0").split(":")[:2]
    t=h.text_of(m.tool('execute_luau',{'datamodel_type':'Client','code':'''local C=game.Players.LocalPlayer.PlayerScripts.Client local O=require(C.OrbHero) for _,r in _G.OrigRigs do pcall(function() r:Destroy() end) end
local r=O.new("%s") r.pose.cf=CFrame.new(0,900+O.STAND*2,0)*CFrame.Angles(0,math.rad(%s),0) r:Render() _G.OrigRigs={r} return "ok"'''%(n,y)})); time.sleep(.6)
    r=m.tool('screen_capture',{"datamodel_type":"Client","capture_id":"c","camera_position":[0,903.4,-6.2],"look_at_position":[0,903.4,0]})
    ims.append(Image.open(io.BytesIO(base64.b64decode([c for c in r["result"]["content"] if c.get("type")=="image"][0]["data"]))).convert("RGB").resize((640,375)))
m.close(); c=Image.new('RGB',(1920,375*((len(ims)+2)//3)))
for i,x in enumerate(ims): c.paste(x,(i%3*640,i//3*375))
c.save(R+'/tools/claude_runs/originality_batch6/_close.jpg')
