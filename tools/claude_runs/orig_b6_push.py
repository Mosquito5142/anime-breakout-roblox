"""orig_b6_push.py - sends the scripts this pass changed from src/ to Studio through a line patch, then sync_check.py proves they match"""
import os,sys,difflib,json
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
import shutil
base=R+"/tools/claude_runs/originality_batch6/pushed"; os.path.isdir(base) or shutil.copytree(R+"/tools/claude_runs/originality_batch6/src_before",base)
m=mcp_helper.MCP(); m.init()
P={"Server":"game.ServerScriptService.Server.","Shared":"game.ReplicatedStorage.Shared.","Client":"game.StarterPlayer.StarterPlayerScripts.Client."}
for f in ("Client/OrbHero.luau","Client/AnimeScenes.luau","Client/AnimeScenesShadow.luau","Client/AnimeScenesPolearmFighter.luau","Client/AnimeScenesWindProdigy.luau","Client/AnimeScenesSnowMaiden.luau","Client/PowerFX.client.luau","Shared/HeroPowers.luau","Shared/Roster.luau","Shared/GameConfig.luau","Server/BreakoutEngine.luau","Server/Main.server.luau"):
    rd=lambda b:open(os.path.join(b,f if b!=base else os.path.basename(f)),encoding="utf-8").read().split("\n")
    a,b=rd(base),rd(R+"/src"); ops=[]
    for t,i1,i2,j1,j2 in difflib.SequenceMatcher(None,a,b,autojunk=False).get_opcodes():
        if t!="equal": ops.append([i1,a[i1:i2],b[j1:j2]])
    if not ops: continue
    lit=json.dumps(json.dumps(ops[::-1])).replace("\\u","\\\\u") if False else None
    data=json.dumps(ops[::-1],ensure_ascii=False)
    d,n=f.split("/"); path=P[d]+n.split(".")[0]
    code=f'''local s={path} local L=string.split((s.Source:gsub("\\r\\n","\\n")),"\\n")
for _,o in game:GetService("HttpService"):JSONDecode([=====[{data}]=====]) do
 for i,x in o[2] do assert(L[o[1]+i]==x,"line differs: "..tostring(L[o[1]+i])) end
 for _=1,#o[2] do table.remove(L,o[1]+1) end
 for i,x in o[3] do table.insert(L,o[1]+i,x) end end
s.Source=table.concat(L,"\\n") return "patched "..#s.Source'''
    t=mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":code})); print(f,len(ops),"places",t[:300]); assert "patched" in t; shutil.copy(R+"/src/"+f,base+"/"+os.path.basename(f))
m.close()
