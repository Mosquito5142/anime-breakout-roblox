"""mn_same.py : every script in Studio (Edit) against src, by length and a rolling hash of the bytes; also Neon and test leftovers"""
import glob,os,json
from cs_push import *
H='''local t={} for _,r in {{game.ReplicatedStorage.Shared,"Shared"},{game.ServerScriptService.Server,"Server"},{game.StarterPlayer.StarterPlayerScripts.Client,"Client"}} do for _,d in r[1]:GetDescendants() do if d:IsA("LuaSourceContainer") then local s=d.Source local h=7 for i=1,#s,4096 do for _,b in {string.byte(s,i,math.min(i+4095,#s))} do h=(h*31+b)%2147483647 end end t[r[2].."/"..d.Name]={#s,h} end end end
return game.HttpService:JSONEncode(t)'''
m=mcp_helper.MCP(); m.init(); lua=lambda c: T(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":60},timeout=80)).strip()
S_=json.loads(lua(H)); L={}
for f in glob.glob(R+'/src/*/**/*.luau',recursive=True):
    b=open(f,'rb').read().replace(b'\r\n',b'\n'); h=7
    for x in b: h=(h*31+x)%2147483647
    k=os.path.relpath(f,R+'/src').replace('\\','/').split('/'); L[k[0]+'/'+k[-1].split('.')[0]]=[len(b),h]
print("same",sum(L.get(k)==v for k,v in S_.items()),"studio",len(S_),"src",len(L)); print("differ",[k for k in set(L)|set(S_) if L.get(k)!=S_.get(k)])
print(lua('local o={} for _,p in {game.ServerScriptService,game.StarterPlayer,game.ReplicatedStorage,workspace} do for _,d in p:GetDescendants() do if d.Name=="RqProbeTemp" or d.Name=="MnTemp" or d.Name=="MnBench" or d.Name=="RqAsk" or d.Name=="RqClient" then o[#o+1]=d:GetFullName() end end end local n=0 for _,d in game.ReplicatedStorage.Kit:GetDescendants() do if d:IsA("BasePart") and d.Material==Enum.Material.Neon and (d.Name:match("^NinjaVoid") or d.Name:match("^MnStar") or d.Name:match("^AzTitan")) then n+=1 end end return "test leftovers "..#o.." neon in new Kit parts "..n.." TEST_MODE "..tostring(game.ReplicatedStorage.Shared.GameConfig.Source:match("TEST_MODE = (%a+)"))')); m.close()
