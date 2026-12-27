"""bm_final.py : R in a match at A0 / A4 / A6 from three places, all on video"""
from bm_lib import *
import re
src=open('bm_video.py',encoding='utf-8').read(); CAST=re.search(r"CAST='''(.*?)'''",src,re.S).group(1)
r=Run(); r.play({'cast':CAST})
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
cl=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally:
        v=vid(False); open(O+f"_R_{tag}.json","w").write(v[v.index("{"):])
BACK='for _,b in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if b.Name=="PreviewBar" or b.Name=="FusionPreview" then return "open" end end return "back"'
LEFT='local n=0 for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Mage") then n+=1 end end return n'
try:
    print("match",r.start())
    for lv,x,z,tag in ((0,-6,20,"a"),(6,21,30,"b")):
        cl("watch",True); print(f"R A{lv}",film(tag,lambda: r.srv('cast','{lv=%d,x=%d,z=%d,k="R"}'%(lv,x,z))),"|",cl("watch",False),"| left",r.lua(LEFT),flush=True)
    r.errors()
finally: r.close()
