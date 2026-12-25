
import pathlib
p = pathlib.Path(r"C:\Users\mos\Documents\GitHub\anime-breakout-roblox\tools\claude_runs\review_hero.py")
txt = p.read_text(encoding="utf-8")

# Replace server_equip + client_start with Client EquipHero + QuickStartSolo
old = '''# In-memory equip on Server (never saved to DataStore)'''
idx = txt.find(old)
end_idx = txt.find("# Start video capture")
assert idx != -1 and end_idx != -1

replacement = '''# Equip via Remotes.EquipHero from Client (TEST_MODE allows all heroes, Studio DataStore is off so never saved)
client_start = f'''
local RS = game:GetService("ReplicatedStorage")
local Remotes = RS:WaitForChild("Remotes")
local eq = Remotes:WaitForChild("EquipHero"):InvokeServer("{HERO}")
task.wait(0.3)
Remotes:WaitForChild("QuickStartSolo"):FireServer(1)
task.wait(1.5)
Remotes:WaitForChild("TestEnergy"):FireServer(true)
return "EQ=" .. tostring(eq and eq.Success) .. ":" .. tostring(eq and eq.EquippedHero) .. " MSG=" .. tostring(eq and eq.Message)
'''
ms_res = m.tool("execute_luau", {"datamodel_type": "Client", "code": client_start})
print("EQUIP+MATCH:", mcp_helper.text_of(ms_res))
time.sleep(2.5)

'''
p.write_text(txt[:idx] + replacement + txt[end_idx:], encoding="utf-8")
print("Updated review_hero.py")

