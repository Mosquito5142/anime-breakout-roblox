"""python fusionpolish_sync.py check|push : the 6 fusion scene files, Studio against src, byte for byte"""
import os, sys, hashlib, json
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "studiomcp"))
import mcp_helper
names = ["FusionShow"] + [f"FusionShowW{i}" for i in range(2, 7)]
m = mcp_helper.MCP(); m.init()
def ex(code): return mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": code}, 60))
LOC = 'local s=game:GetService("StarterPlayer").StarterPlayerScripts.Client.%s '
bad = 0
for n in names:
    raw = open(f"{REPO}/src/Client/{n}.luau", "rb").read(); src = raw.decode("utf-8")
    if sys.argv[1] == "push":
        parts = [src[i:i+60000] for i in range(0, len(src), 60000)]
        lit = "..".join("[=======[\n" + p + "]=======]" for p in parts)
        print(n, "push", ex(LOC % n + f'local new={lit} local f,e=loadstring(new) if not f then error("COMPILE "..tostring(e)) end if s.Source~=new then game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function() return new end) end return #s.Source').strip()[:300])
    h = 'local a,b=1,0 for i=1,#s.Source do a=(a+string.byte(s.Source,i))%65521 b=(b+a)%65521 end return #s.Source..":"..(b*65536+a)'
    import zlib
    want = f"{len(raw)}:{zlib.adler32(raw)}"; got = ex(LOC % n + h).strip().strip('"')
    ok = want in got; bad += not ok
    print(n, "OK" if ok else "DIFF", want, got[:120])
print("ALL IDENTICAL" if not bad else f"{bad} DIFFER"); m.close()
