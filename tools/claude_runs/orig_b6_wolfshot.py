"""orig_b6_wolfshot.py - edit mode: temporary clones of the two wolves, one picture, clones removed"""
import os,sys,base64,io
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper; from PIL import Image
m=mcp_helper.MCP(); m.init(); lua=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
print(lua('''local g=Instance.new("Model") g.Name="_wolf6" for i,n in {"P_Wolf","P_WolfPale"} do local p=game.ReplicatedStorage.Kit[n]:Clone() p.CFrame=CFrame.new((i-1.5)*4,900,0)*CFrame.Angles(0,(i-1.5)*-.9,0) p.Parent=g end g.Parent=workspace task.wait(2) return "up"'''))
try:
    r=m.tool('screen_capture',{"datamodel_type":"Edit","capture_id":"w","camera_position":[0,901.4,-8],"look_at_position":[0,900.3,0]})
    a=Image.open(io.BytesIO(base64.b64decode([c for c in r["result"]["content"] if c.get("type")=="image"][0]["data"]))).convert("RGB"); a.save(R+'/tools/claude_runs/originality_batch6/_wolves.jpg')
finally: print(lua('workspace._wolf6:Destroy() return "removed "..tostring(workspace:FindFirstChild("_wolf6"))'))
m.close()
