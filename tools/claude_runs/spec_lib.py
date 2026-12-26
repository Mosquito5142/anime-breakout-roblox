import os,sys,time,json,base64
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
O=R+'/tools/claude_runs/spectate_surgeon_fix/'; os.makedirs(O,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; fails=0
state=lambda: T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(100):
        if ("Client" in state())==on: return True
        time.sleep(.3)
def lua(c,dm="Client",to=120): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def ck(n,c,why=""):
    global fails; fails+=not c; print(("ok   " if c else "FAIL ")+n+f"  [{str(why)[:600]}]",flush=True)
def shot(n):
    for c in m.tool("screen_capture",{"datamodel_type":"Client","capture_id":n},timeout=40)["result"]["content"]:
        if c.get("type")=="image": open(O+n+".jpg","wb").write(base64.b64decode(c["data"])); return
    print("no image",n)
def start():
    if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False)
    m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio(); time.sleep(6)
def stop(): m.tool("start_stop_play",{"is_start":False},timeout=60); wait(False)
def errors():
    con=T(m.tool("get_console_output",timeout=30)); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[matchclock]","[matchmanager]")
    return [l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
