"""cs_unit.py : เทสต์ของขวัญผู้เล่นใหม่ (cs_data) + เทสต์เงิน/ตั๋วเดิม (mon_data) บนสำเนา PlayerDataManager รันพร้อมกันในเพลย์เดียว
ตัวเกมในเพลย์ใช้สโตร์ในหน่วยความจำ (mock) เซฟจริงไม่ถูกอ่านหรือเขียน"""
import os,sys,time
import cs_push
from cs_push import R,mcp_helper
H=R+'/tools/claude_runs/'; m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
state=lambda: T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return True
        time.sleep(.3)
lua=lambda c,dm="Server",to=200: T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
read=lambda n: open(H+n,encoding="utf-8").read()
if "Client" in state(): sys.exit("ALREADY PLAYING")
SUITES={"cs_data.luau":"Cs","mon_data.luau":"Mon"} # แต่ละชุดมีสำเนาและสโตร์ของตัวเอง
names=sys.argv[1:] or list(SUITES)
try:
    cs_push.mock(m,nopass=False); m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); time.sleep(2)
    for n in names:
        k=SUITES[n]; own=lambda s: s.replace("_G.Mon","_G."+k).replace("MonPDM",k+"PDM")
        print(n,lua(own(read("mon_copy.luau"))))
        lua('local s=Instance.new("Script") s.Name="'+k+'Data" s.Source=[=====[task.spawn(function() local ok,r=xpcall(function() '+own(read(n))+'\nend,debug.traceback) local v=Instance.new("StringValue") v.Name="'+k+'Result" v.Value=tostring(r) v.Parent=game.ServerScriptService end)]=====] s.Parent=game.ServerScriptService return 1')
    for n in names:
        print("==",n); print(lua(f'local v=game.ServerScriptService:WaitForChild("{SUITES[n]}Result",150) return v and v.Value or "TIMEOUT"'),flush=True)
    for l in T(m.tool("get_console_output",timeout=20)).splitlines():
        if any(b in l.lower() for b in ("[playerdatamanager]","error","attempt to","stack begin")): print("  console:",l[:200])
finally:
    m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False)
    cs_push.push(m,["PlayerDataManager"]); m.close()
