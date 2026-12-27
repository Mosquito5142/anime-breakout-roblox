"""fr_push.py [names] : the scripts of the FoxRascal rework, src -> Studio (Edit), compile-checked"""
from cs_push import *
import cs_push
F["Roster"]=(S,"Shared","")
for k in ("SkillShow","SpiritFoxRig","AnimeScenesFoxRascal","FusionShow","AnimeScenes"): F[k]=(C,"Client","")
m=mcp_helper.MCP(); m.init(); push(m,sys.argv[1:] or ["Roster","SpiritFoxRig","AnimeScenesFoxRascal","AnimeScenes","FusionShow","SkillShow","PowerFX","AwakeningFX"]); m.close()
