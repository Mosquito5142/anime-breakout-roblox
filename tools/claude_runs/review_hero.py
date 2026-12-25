import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC

import os, sys, json, time, subprocess, pathlib, difflib
sys.path.insert(0, REPO_ROOT + r"\tools\studiomcp")
import mcp_helper

HERO = sys.argv[1]
TAG = sys.argv[2]
REPO = REPO_ROOT
OUT_DIR = os.path.join(REPO, "tools", "claude_runs", f"frames_{HERO}_{TAG}")
os.makedirs(OUT_DIR, exist_ok=True)

# 1. Diff vs baseline_client
print("=== DIFF vs baseline_client ===")
b = pathlib.Path(REPO) / "tools" / "claude_runs" / "baseline_client"
c = pathlib.Path(REPO) / "src" / "Client"
neon_hits = []
for f in sorted(c.glob("*.luau")):
    bf = b / f.name
    if not bf.exists():
        continue
    old = bf.read_text(encoding="utf-8", errors="replace").splitlines()
    new = f.read_text(encoding="utf-8", errors="replace").splitlines()
    if old != new:
        d = list(difflib.unified_diff(old, new, n=0))
        adds = [l for l in d if l.startswith("+") and not l.startswith("+++")]
        dels = [l for l in d if l.startswith("-") and not l.startswith("---")]
        print(f"  {f.name}: +{len(adds)} -{len(dels)}")
        for l in adds:
            if "Material.Neon" in l and not l.lstrip("+").strip().startswith("--"):
                neon_hits.append((f.name, l.strip()))
print("NEON_HITS:", neon_hits)

# 2. Playtest via StudioMCP
m = mcp_helper.MCP()
m.init()
time.sleep(2)

st = mcp_helper.text_of(m.tool("get_studio_state"))
if "Client" in st:
    m.tool("start_stop_play", {"is_start": False})
    time.sleep(2)

print("=== Starting Play Solo ===")
m.tool("start_stop_play", {"is_start": True})
time.sleep(5)

client_start = (
    'local RS = game:GetService("ReplicatedStorage")\n'
    'local Remotes = RS:WaitForChild("Remotes")\n'
    f'local eq = Remotes:WaitForChild("EquipHero"):InvokeServer("{HERO}")\n'
    'task.wait(0.4)\n'
    'Remotes:WaitForChild("QuickStartSolo"):FireServer(1)\n'
    'task.wait(1.5)\n'
    'Remotes:WaitForChild("TestEnergy"):FireServer(true)\n'
    'return "EQ=" .. tostring(eq and eq.Success) .. ":" .. tostring(eq and eq.EquippedHero) .. " MSG=" .. tostring(eq and eq.Message)\n'
)
ms_res = m.tool("execute_luau", {"datamodel_type": "Client", "code": client_start})
print("EQUIP+MATCH:", mcp_helper.text_of(ms_res))
time.sleep(2.5)

vc_start = m.tool("video_capture", {"datamodel_type": "Client", "is_start": True})
print("VC_START:", mcp_helper.text_of(vc_start))
t_rec0 = time.time()

def cast_skill(key, wait_s):
    t_cast = time.time() - t_rec0
    code = f'game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("TriggerUltimate"):FireServer("{key}"); return "CAST_{key}"'
    r = m.tool("execute_luau", {"datamodel_type": "Client", "code": code})
    print(f"CAST {key} at t={t_cast:.2f}s -> {mcp_helper.text_of(r)}")
    time.sleep(wait_s)
    return t_cast

t_q = cast_skill("Q", 2.8)
t_e = cast_skill("E", 3.0)
t_r = cast_skill("R", 6.2)

vc_stop = m.tool("video_capture", {"datamodel_type": "Client", "is_start": False})
vc_txt = mcp_helper.text_of(vc_stop)
print("VC_STOP:", vc_txt[:500])

con = mcp_helper.text_of(m.tool("get_console_output"))
lines = con.splitlines()
err_lines = [l for l in lines if any(k in l.lower() for k in ("error", "exception", "stack begin", "attempt to", "invalid argument", "infinite yield")) and "datastore" not in l.lower() and "asset content" not in l.lower() and "403" not in l.lower()]
print(f"CONSOLE_TOTAL_LINES={len(lines)} SCRIPT_ERRORS={len(err_lines)}")
for l in err_lines[:20]:
    print("  ERR:", l)

m.tool("start_stop_play", {"is_start": False})
m.close()

try:
    info = json.loads(vc_txt)
    vid = info["artifacts"]["video"]
    picks = [
        ("Q_mid", t_q + 0.75),
        ("Q_hit", t_q + 1.25),
        ("E_mid", t_e + 0.9),
        ("E_hit", t_e + 1.45),
        ("R_s1",  t_r + 0.5),
        ("R_s2",  t_r + 1.4),
        ("R_s3",  t_r + 2.4),
        ("R_s4",  t_r + 3.5),
        ("R_s5",  t_r + 4.4),
    ]
    for name, ts in picks:
        out_jpg = os.path.join(OUT_DIR, f"{name}.jpg")
        subprocess.run(["ffmpeg", "-y", "-ss", f"{ts:.2f}", "-i", vid, "-frames:v", "1", "-q:v", "3", out_jpg],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    saved = sorted(os.listdir(OUT_DIR))
    print("EXTRACTED_FRAMES:", saved)
except Exception as e:
    print("FRAME_EXTRACT_ERR:", e)

