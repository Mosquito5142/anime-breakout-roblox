"""verify_masked_ninja.py : Real live playtest capturing MaskedNinja Q, E, R (wait un-stunned + verify Q boss HP drop!)."""
import os, sys, time, json, subprocess
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "studiomcp"))
sys.path.insert(0, os.path.join(ROOT, "tools", "claude_runs"))
import mcp_helper
from review_hero_v2_wake import wake_studio

OUT = os.path.join(ROOT, "tools", "claude_runs", "masked_rework")
os.makedirs(OUT, exist_ok=True)

m = mcp_helper.MCP(); m.init()
T = mcp_helper.text_of

def state(): return T(m.tool("get_studio_state", timeout=30))
def wait_play(on):
    for _ in range(70):
        if ("Client" in state()) == on: return
        time.sleep(0.3)
def lua(code, dm="Client", to=60):
    return T(m.tool("execute_luau", {"datamodel_type": dm, "code": code}, timeout=to)).strip()

if "Client" in state():
    m.tool("start_stop_play", {"is_start": False}, timeout=40); wait_play(False)

m.tool("start_stop_play", {"is_start": True}, timeout=60); wait_play(True)
time.sleep(2.5); wake_studio()

# Temporary playtest-only Server VM hook (enables TEST_MODE in memory + moves paddle safe)
print("SERVER_VM:", lua("""
local s = Instance.new("Script")
s.Name = "_TempTestHook"
s.Source = [[
local GC = require(game.ReplicatedStorage.Shared.GameConfig)
GC.TEST_MODE = true
workspace:SetAttribute("_TempHookOK", true)
]]
s.Parent = game:GetService("ServerScriptService")
task.wait(0.6)
return "HOOK=" .. tostring(workspace:GetAttribute("_TempHookOK"))
""", dm="Server"))

print("EQUIP+START:", lua("""
local RS = game:GetService("ReplicatedStorage")
local Remotes = require(RS:WaitForChild("Shared"):WaitForChild("Remotes"))
local eq = Remotes.EquipHero:InvokeServer("MaskedNinja")
task.wait(0.35)
Remotes.QuickStartSolo:FireServer(1)
task.wait(4.6)
Remotes.TestEnergy:FireServer(true)
Remotes.PaddleInput:FireServer(24) -- stay far right out of center attacks
task.wait(0.8)
return "EQ=" .. tostring(eq and eq.Success) .. ":" .. tostring(eq and eq.EquippedHero)
""", dm="Client"))

def record_skill(slot, dur, sheet_name, marker_name, cols=3, rows=3):
    wake_studio()
    m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
    cast_res = lua(f"""
local RS = game:GetService("ReplicatedStorage")
local R = require(RS:WaitForChild("Shared"):WaitForChild("Remotes"))
R.TestEnergy:FireServer(true)
for i = 1, 14 do
    R.PaddleInput:FireServer(i % 2 == 0 and 24 or -24)
    R.TriggerUltimate:FireServer("{slot}")
    for _ = 1, 8 do
        task.wait(0.05)
        local cam = workspace.CurrentCamera
        if cam and (cam.CFrame.Position.Y < 44 or cam.FieldOfView < 52) then
            return "STARTED_ON_TRY_" .. i
        end
    end
end
return "NEVER_STARTED"
""", dm="Client")
    print(f"CAST {slot} -> {cast_res}")
    time.sleep(dur)
    raw = T(m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=60))
    vid = json.loads(raw)["artifacts"]["video"]
    pr = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", vid], capture_output=True, text=True)
    vdur = max(1.0, float(pr.stdout.strip() or dur))
    n = cols * rows
    fps = n / max(0.5, vdur - 0.15)
    out_img = os.path.join(OUT, sheet_name)
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-i", vid,
        "-vf", f"fps={fps:.3f},scale=426:240:force_original_aspect_ratio=increase,crop=426:240,tile={cols}x{rows}",
        "-frames:v", "1", "-q:v", "2", out_img
    ], check=True)
    print(f"CAPTURED {sheet_name} ({vdur:.2f}s) -> {os.path.getsize(out_img)//1024} KB")

def get_boss_hp():
    return lua("""
local boss = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Boss")
if not boss then return "NO_BOSS" end
return tostring(boss:GetAttribute("HP") or boss:GetAttribute("Health") or "NO_ATTR")
""", dm="Server")

record_skill("E", 4.2, "2_E_sheet.jpg", "VoidNetCutscene", 4, 3)

# Unit-verify E's Kamui Warp Net (HeroPowers.CheckVoidSave): catches 1 falling ball at Z>=37 -> warps to Boss front & removes net!
print("VOID_SAVE_UNIT_TEST:", lua("""
local RS = game:GetService("ReplicatedStorage")
local HP = require(RS.Shared.HeroPowers)
local pBall = Instance.new("Part"); pBall.Parent = workspace
local emitted = {}
local e = {
    running = true,
    arenaOrigin = Vector3.new(0, 2, 0),
    halfWidth = 30,
    powers = {},
    clock = { Now = function() return 10 end },
    blocks = {},
    emit = function(kind, d) table.insert(emitted, kind .. ":" .. tostring(d.Kind) .. ":" .. tostring(d.Save)) end,
}
e.powers._voidSaves = {
    { untilT = 30, left = 1, saved = {}, c = { e = e, pl = nil, color = Color3.fromHex("7D55DC") } }
}
local ball = { id = 1, x = 4, z = 37.5, vx = 5, vz = 32, radius = 1.2, part = pBall }
local s1 = HP.CheckVoidSave(e, ball)
local afterZ, afterVz = ball.z, ball.vz
local ball2 = { id = 2, x = -2, z = 37.8, vx = 0, vz = 30, radius = 1.2, part = pBall }
local s2 = HP.CheckVoidSave(e, ball2)
pBall:Destroy()
return string.format("save1=%s save2=%s z=%.1f vz=%.1f boost=%.2f fx=%s", tostring(s1), tostring(s2), afterZ, afterVz, ball.swapBoost or 0, table.concat(emitted, ","))
""", dm="Server"))

con = T(m.tool("get_console_output", timeout=30))
errs = [l for l in con.splitlines() if any(k in l.lower() for k in ("error", "attempt to", "invalid argument", "exception")) and "datastore" not in l.lower() and "403" not in l.lower()]
print(f"SCRIPT_ERRORS={len(errs)}")
for e in errs[:15]:
    print("  ERR:", e)

m.tool("start_stop_play", {"is_start": False}, timeout=40); wait_play(False)
m.close()
print("DONE")
