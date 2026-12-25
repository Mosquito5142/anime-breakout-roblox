"""orig_b2_push.py - sends the scripts this pass changed from src/ to Studio through a line patch, then sync_check.py proves they match"""
import os,sys,difflib,json
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
base=sys.argv[1]; m=mcp_helper.MCP(); m.init()
P={"Shared":"game.ReplicatedStorage.Shared.","Client":"game.StarterPlayer.StarterPlayerScripts.Client."}
for f in ("Client/OrbHero.luau","Client/AnimeScenes.luau","Client/AnimeScenesRoyalPrince.luau","Client/AnimeScenesCheckeredBlade.luau","Client/AnimeScenesCrimsonCaptain.luau","Client/AnimeScenesSpottedSurgeon.luau","Client/AnimeScenesGoldenNightLord.luau","Client/PowerFX.client.luau","Shared/Roster.luau","Shared/HeroPowers.luau"):
    rd=lambda b:open(os.path.join(b,f),encoding="utf-8").read().split("\n")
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
    print(f,len(ops),"places",mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":code}))[:300])
m.close()
