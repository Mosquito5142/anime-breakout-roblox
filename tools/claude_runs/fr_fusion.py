"""bm_clash.py : DomainClash through the lobby's own preview, on video"""
from fr_lib import *
import re
src=open('fr_video.py',encoding='utf-8').read(); CAST=re.search(r"CAST='''(.*?)'''",src,re.S).group(1)
r=Run(); r.play({'cast':CAST})
vid=lambda on: T(r.m.tool("video_capture",{"datamodel_type":"Client","is_start":on},timeout=90))
cl=lambda *a: r.lua('return tostring(game.ReplicatedStorage.RqClient:Invoke('+",".join(json.dumps(x) for x in a)+'))')
def film(tag,f):
    vid(True); time.sleep(.3)
    try: return f()
    finally:
        v=vid(False); open(O+f"_F_{tag}.json","w").write(v[v.index("{"):])
BACK='for _,b in game.Players.LocalPlayer.PlayerGui:GetDescendants() do if b.Name=="PreviewBar" or b.Name=="FusionPreview" then return "open" end end return "back"'
LEFT='local n=0 for _,d in workspace.ClientVFX:GetDescendants() do if d.Name:match("^Fox") then n+=1 end end return n'
try:
    cl("watch",True); print("FoxSpiritArrow",film("clash",lambda:(cl("fuse2","FoxSpiritArrow"),time.sleep(10.5)))); print(r.lua(BACK))
    for _ in range(15):
        if r.lua(BACK)=="back": break
        time.sleep(.4)
    print(cl("watch",False)); print("left",r.lua(LEFT))
    r.errors()
finally: r.close()
