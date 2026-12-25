# same check as sync_check.py (every script, byte for byte through the same hash), in one Studio call
import json; from sync_check import *
m=mcp_helper.MCP(); m.init(); L=[p[0] for p in paths()]
t=mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'local o={} for _,p in game:GetService("HttpService"):JSONDecode([==['+json.dumps(L)+''']==]) do local s=game for _,k in string.split(p,".") do s=s and s:FindFirstChild(k) end
 if not s then o[#o+1]=p.."=MISSING" continue end local x=string.gsub(s.Source,"\\r\\n","\\n") local h=0 for i=1,#x do h=(h*31+string.byte(x,i))%4294967291 end local f,e=loadstring(x) o[#o+1]=p.."="..#x..":"..h..(f and "" or " COMPILE "..tostring(e)) task.wait() end return table.concat(o,"\\n")'''})).strip()
g=dict(l.split("=",1) for l in t.split("\n")); bad=0
for sp,fp in paths():
    s=open(fp,encoding="utf-8").read().replace("\r\n","\n").encode(); h=0
    for b in s: h=(h*31+b)%4294967291
    if g.get(sp)!=f"{len(s)}:{h}": bad+=1; print("DIFF",sp,g.get(sp),f"{len(s)}:{h}")
print("scripts",len(g),"different:",bad); m.close()
