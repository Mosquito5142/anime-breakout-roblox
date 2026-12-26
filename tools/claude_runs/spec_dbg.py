from spec_lib import *
H=R+'/tools/claude_runs/'
start()
try:
    print("hook",lua('local s=Instance.new("Script") s.Name="SpecHook" s.Source=[=====['+open(H+"spec_live.luau",encoding="utf-8").read()+']=====] s.Parent=game.ServerScriptService return tostring(game.ServerScriptService.Server:WaitForChild("SpecLive",8))',"Server"))
    print(lua('''local Re=game.ReplicatedStorage.Remotes local last,note Re.GameStateUpdate.OnClientEvent:Connect(function(p) last=p end) Re.Notice.OnClientEvent:Connect(function(...) note=game.HttpService:JSONEncode({...}) end)
task.wait(1) Re.QuickStartSolo:FireServer(1) task.wait(5) return tostring(note).." "..tostring(last and last.State).." "..tostring(last and last.MatchRunning)'''))
    shot("dbg"); print(T(m.tool("get_console_output",timeout=30))[-2500:])
finally: stop(); m.close()
