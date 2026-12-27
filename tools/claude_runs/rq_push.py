"""rq_push.py [names] : the scripts of the Q rework, src -> Studio (Edit), compile-checked"""
from cs_push import *
import cs_push
for k in ("HeroPowers","Roster"): F[k]=(S,"Shared","")
F["BreakoutEngine"]=(V,"Server","")
for k in ("SteamForm","SkillShow","SkillPreview","OrangeFX","AnimeScenesOrangeFighter"): F[k]=(C,"Client","")
m=mcp_helper.MCP(); m.init(); push(m,sys.argv[1:] or ["Roster","HeroPowers","BreakoutEngine","SteamForm","SkillShow","AwakeningFX","SkillPreview","BallView"]); m.close()
