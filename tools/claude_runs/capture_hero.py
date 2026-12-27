"""capture_hero.py : Reusable 1-command Lean Brief Play Solo verifier & contact-sheet capturer.
Usage:
    python tools/claude_runs/capture_hero.py --hero WallBreaker --slots Q,E --out tools/claude_runs/wallbreaker_qe
Optional:
    --dur Q:2.4,E:2.6,R:5.6   (override capture durations; otherwise auto-reads Cast + 0.5s from Roster)
    --awaken 0                (optional awakening level 0..6, default 0)
"""
import argparse, os, sys, time, json, subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "studiomcp"))
sys.path.insert(0, os.path.join(ROOT, "tools", "claude_runs"))
import mcp_helper
from review_hero_v2_wake import wake_studio

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--hero", required=True)
    ap.add_argument("--slots", default="Q,E,R")
    ap.add_argument("--out", required=True)
    ap.add_argument("--dur", default="")
    ap.add_argument("--awaken", type=int, default=0)
    args = ap.parse_args()

    out_dir = os.path.abspath(args.out)
    os.makedirs(out_dir, exist_ok=True)
    slots = [s.strip().upper() for s in args.slots.split(",") if s.strip()]
    dur_map = {}
    if args.dur:
        for item in args.dur.split(","):
            if ":" in item:
                k, v = item.split(":", 1)
                dur_map[k.strip().upper()] = float(v)

    m = mcp_helper.MCP()
    m.init()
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
    time.sleep(2.4); wake_studio()

    # In-memory temporary Server VM hook (enables TEST_MODE + optional Awakening level without editing saved scripts)
    print("HOOK:", lua(f"""
local s = Instance.new("Script")
s.Name = "_LeanVerifyHook"
s.Source = [[
local GC = require(game.ReplicatedStorage.Shared.GameConfig)
GC.TEST_MODE = true
workspace:SetAttribute("_LeanHookOK", true)
]]
s.Parent = game:GetService("ServerScriptService")
task.wait(0.6)
return tostring(workspace:GetAttribute("_LeanHookOK"))
""", dm="Server"))

    # Query Roster Cast durations + Equip & Start Solo Stage 1
    cast_json = lua(f"""
local RS = game:GetService("ReplicatedStorage")
local Roster = require(RS:WaitForChild("Shared"):WaitForChild("Roster"))
local Remotes = require(RS.Shared:WaitForChild("Remotes"))
local eq = Remotes.EquipHero:InvokeServer("{args.hero}")
task.wait(0.3)
Remotes.QuickStartSolo:FireServer(1)
task.wait(4.5)
Remotes.TestEnergy:FireServer(true)
Remotes.PaddleInput:FireServer(24)
task.wait(0.7)
local out = {{}}
for _, h in ipairs(Roster.Heroes) do
    if h.Id == "{args.hero}" then
        for k, sk in pairs(h.Skills) do
            out[k] = sk.Cast or 2.0
        end
    end
end
return game:GetService("HttpService"):JSONEncode({{ ok = eq and eq.Success, hero = eq and eq.EquippedHero, cast = out }})
""", dm="Client")
    print("SETUP:", cast_json)
    try:
        casts = json.loads(cast_json).get("cast", {})
    except Exception:
        casts = {}

    for idx, slot in enumerate(slots, 1):
        dur = dur_map.get(slot, float(casts.get(slot, 5.2 if slot == "R" else 2.0)) + 0.45)
        cols, rows = (4, 3) if slot == "R" or dur >= 3.8 else (3, 3)
        wake_studio()
        m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
        res = lua(f"""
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
            return "STARTED_TRY_" .. i
        end
    end
end
return "NEVER_STARTED"
""", dm="Client")
        print(f"CAST {slot} -> {res} (wait {dur:.2f}s)")
        time.sleep(dur)
        raw = T(m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=60))
        vid = json.loads(raw)["artifacts"]["video"]
        pr = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", vid], capture_output=True, text=True)
        vdur = max(1.0, float(pr.stdout.strip() or dur))
        fps = (cols * rows) / max(0.5, vdur - 0.15)
        out_img = os.path.join(out_dir, f"{idx}_{slot}.jpg")
        subprocess.run([
            "ffmpeg", "-y", "-v", "error", "-i", vid,
            "-vf", f"fps={fps:.3f},scale=426:240:force_original_aspect_ratio=increase,crop=426:240,tile={cols}x{rows}",
            "-frames:v", "1", "-q:v", "2", out_img
        ], check=True)
        print(f"SHEET {out_img} ({vdur:.2f}s, {os.path.getsize(out_img)//1024} KB)")
        time.sleep(0.7)

    con = T(m.tool("get_console_output", timeout=30))
    errs = [l for l in con.splitlines() if any(k in l.lower() for k in ("error", "attempt to", "invalid argument", "exception")) and "datastore" not in l.lower() and "403" not in l.lower()]
    print(f"SCRIPT_ERRORS={len(errs)}")
    for e in errs[:15]:
        print("  ERR:", e)

    m.tool("start_stop_play", {"is_start": False}, timeout=40); wait_play(False)
    m.close()
    print("DONE")

if __name__ == "__main__":
    main()
