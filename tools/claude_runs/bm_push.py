"""bm_push.py [names] : the scripts of the VioletErasure rework, src -> Studio (Edit), compile-checked"""
from cs_push import *
import cs_push
F["Roster"]=(S,"Shared","")
for k in ("CameraRig","SkillShow","AnimeScenesBlindfoldMage"): F[k]=(C,"Client","")
m=mcp_helper.MCP(); m.init(); push(m,sys.argv[1:] or ["Roster","CameraRig","AnimeScenesBlindfoldMage","SkillShow"]); m.close()
