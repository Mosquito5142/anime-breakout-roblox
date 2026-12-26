"""aw1_unit.py [data] [match] : Awakening server tests in Play. The data part runs on a copy of PlayerDataManager with a
store of its own (a table), so no real save is ever touched; the match part sets levels on the running match only."""
import os,re,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
parts=sys.argv[1:] or ['data','match']
GROUPS=("mods","FlameChef","PinkBrawler","BlazingBrother","GreenHeir","MaskedNinja","HauntedSwordsman","RubberCaptain","TriplePirate","SpottedSurgeon","CrimsonCaptain","CrimsonAvenger","FoxRascal","CrimsonMoon","BlindfoldMage","ShadowSummoner","CurseTyrant","PolearmFighter","BlastHothead","FrostfireProdigy","GoldenChampion","CheckeredBlade","SleepyThunder","OrangeFighter","RoyalPrince","AntiMagicBoy","WindProdigy","StarDelinquent","GoldenNightLord","OrangeReaper","SnowMaiden","SpinningCaptain","WallBreaker","SpikyAngler","SilverAssassin","ShadowSovereign","GoldenDancer","other","fusion")
named=[k for k in GROUPS if k in parts]
if named and "match" not in parts: parts.append("match")
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=170): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to))
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
TEST=open(R+'/tools/claude_runs/aw1_unit.luau',encoding='utf-8').read()
print("hook",lua('local s=Instance.new("Script") s.Name="AwTest" s.Source=[=====['+TEST+']=====] s.Parent=game.ServerScriptService task.wait(1.5) return game.ServerScriptService.Server:FindFirstChild("AwTestRun")~=nil',"Server"))
srv=lambda w: lua(f'return game.ServerScriptService.Server.AwTestRun:Invoke("{w}")',"Server")
if "data" in parts:
    lua('local V=game.ServerScriptService.Server local c=V.PlayerDataManager:Clone() local s=c.Source local cut="return DataStoreService:GetDataStore(DATASTORE_NAME)" local i,j=string.find(s,cut,1,true) assert(i) c.Source=string.sub(s,1,i-1).."return _G.AwStore"..string.sub(s,j+1) c.Source=string.gsub(c.Source,"burst = %d+, rate = [%d%.]+","burst = 1000, rate = 1000") c.Source=string.gsub(c.Source,"AWAKEN_PAUSE = 0%.4","AWAKEN_PAUSE = 0.05") c.Name="PDMTest" c.Parent=V',"Server")
    print(srv("data"))
if "match" in parts:
    lua('game.ReplicatedStorage:WaitForChild("Remotes").QuickStartSolo:FireServer(1) task.wait(7)')
    for k in named or GROUPS:
        if True: print("==",k); print(srv(k),flush=True)
con=T(m.tool("get_console_output"))
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[mimic]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:300]) for l in errs[:15]]
print([l[:200] for l in con.splitlines() if "PlayerDataManager" in l][:5])
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
