"""cm_push.py [names] : the scripts of the CrimsonMoon rework, src -> Studio (Edit), compile-checked"""
from cs_push import *
import cs_push
for k in ("Roster","Awakening","HeroPowers"): F[k]=(S,"Shared","")
for k in ("SkillShow","SkillArt","SpiritFoxRig","SpiritFoxArmor","CrimsonFX","AnimeScenesCrimsonMoon","AnimeScenes"): F[k]=(C,"Client","")
if __name__=="__main__":
    m=mcp_helper.MCP(); m.init(); push(m,sys.argv[1:] or ["Roster","Awakening","HeroPowers","SpiritFoxRig","SpiritFoxArmor","CrimsonFX","AnimeScenesCrimsonMoon","AnimeScenes","SkillShow","SkillArt","PowerFX","AwakeningFX"]); m.close()
