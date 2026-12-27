"""rq_street.py : practice street, the second Q (the street's own lights are up by then)"""
from rq_lib import *
r=Run(); r.play()
try:
    r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke("street","RubberCaptain","Q"))'); time.sleep(10)
    vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=60))
    pos=json.loads(r.lua('for _,b in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if b.Name=="TryQ" then local c=b.AbsolutePosition+b.AbsoluteSize/2 return "["..math.floor(c.X)..","..math.floor(c.Y).."]" end end return "null"')); print(pos)
    vid(True); print(T(r.m.tool("user_mouse_input",{"datamodel_type":"Client","actions":[{"action":"mouseButtonClick","mouse_button":"left","x":pos[0],"y":pos[1]}]},timeout=20))[:200]); time.sleep(3); v=vid(False)
    open(O+"_street.json","w").write(v[v.index("{"):]); r.errors()
finally: r.close()
