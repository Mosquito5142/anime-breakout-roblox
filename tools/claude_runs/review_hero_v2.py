import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC
import os, sys, json, time, subprocess, pathlib, ctypes
sys.path.insert(0, REPO_ROOT + r"\tools\studiomcp")
import mcp_helper

def wake_studio():
    try:
        u32 = ctypes.windll.user32
        k32 = ctypes.windll.kernel32
        k32.SetThreadExecutionState(ctypes.c_uint(0x80000003))
        u32.mouse_event(0x0001, 1, 0, 0, 0)
        u32.mouse_event(0x0001, -1, 0, 0, 0)
        EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
        buf = ctypes.create_unicode_buffer(256)
        def cb(hwnd, lparam):
            if u32.IsWindowVisible(hwnd):
                u32.GetWindowTextW(hwnd, buf, 256)
                if "Roblox Studio" in buf.value:
                    u32.ShowWindow(hwnd, 9)
                    u32.SetForegroundWindow(hwnd)
                    return False
            return True
        u32.EnumWindows(EnumWindowsProc(cb), 0)
    except Exception as ex:
        print("WAKE_WARN:", ex, flush=True)

HERO = sys.argv[1]
TAG = sys.argv[2]
REPO = REPO_ROOT
OUT_DIR = os.path.join(REPO, "tools", "claude_runs", f"frames_{HERO}_{TAG}")
os.makedirs(OUT_DIR, exist_ok=True)

def log(*a):
    print(*a, flush=True)

wake_studio()

c = pathlib.Path(REPO) / "src" / "Client"
neon_hits = []
for f in sorted(c.glob("*.luau")):
    txt = f.read_text(encoding="utf-8", errors="replace")
    if f.name == "AnimeScenes.luau":
        log(f"AnimeScenes.luau chars={len(txt)}")
    for idx, line in enumerate(txt.splitlines(), 1):
        if "Material.Neon" in line and not line.strip().startswith("--"):
            neon_hits.append(f"{f.name}:{idx}: {line.strip()[:80]}")
log("NEON_HITS:", len(neon_hits), neon_hits[:5])

m = mcp_helper.MCP()
m.init()
time.sleep(3)
st = ""
for _ in range(15):
    st = mcp_helper.text_of(m.tool("get_studio_state", timeout=30))
    if "Edit" in st or "Client" in st:
        break
    time.sleep(1)
log("INIT_STATE:", st.replace("\n", " | "))
if "Client" in st:
    m.tool("start_stop_play", {"is_start": False}, timeout=30)
    time.sleep(3)

log("START_PLAY:", mcp_helper.text_of(m.tool("start_stop_play", {"is_start": True}, timeout=45)))
for _ in range(15):
    st = mcp_helper.text_of(m.tool("get_studio_state", timeout=30))
    if "Client" in st:
        break
    time.sleep(1)
log("PLAY_STATE:", st.replace("\n", " | "))
time.sleep(2.5)
wake_studio()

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
ms_res = m.tool("execute_luau", {"datamodel_type": "Client", "code": client_start}, timeout=30)
log("EQUIP+MATCH:", mcp_helper.text_of(ms_res))
time.sleep(2.5)

vc_start = m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
log("VC_START:", mcp_helper.text_of(vc_start))
t_rec0 = time.time()

def cast_skill(key, wait_s):
    t_cast = time.time() - t_rec0
    code = f'game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("TriggerUltimate"):FireServer("{key}"); return "CAST_{key}"'
    r = m.tool("execute_luau", {"datamodel_type": "Client", "code": code}, timeout=30)
    log(f"CAST {key} at t={t_cast:.2f}s -> {mcp_helper.text_of(r)}")
    time.sleep(wait_s)
    return t_cast

t_q = cast_skill("Q", 2.8)
t_e = cast_skill("E", 3.0)
t_r = cast_skill("R", 6.2)

vc_stop = m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=60)
vc_txt = mcp_helper.text_of(vc_stop)
log("VC_STOP:", vc_txt[:300])

con = mcp_helper.text_of(m.tool("get_console_output", timeout=30))
lines = con.splitlines()
err_lines = [l for l in lines if any(k in l.lower() for k in ("error", "exception", "stack begin", "attempt to", "invalid argument", "infinite yield")) and "datastore" not in l.lower() and "asset content" not in l.lower() and "403" not in l.lower()]
log(f"CONSOLE_TOTAL_LINES={len(lines)} SCRIPT_ERRORS={len(err_lines)}")
for l in err_lines[:20]:
    log("  ERR:", l)

m.tool("start_stop_play", {"is_start": False}, timeout=30)
m.close()

info = json.loads(vc_txt)
vid = info["artifacts"]["video"]
picks = [
    ("Q_mid", t_q + 0.85),
    ("Q_hit", t_q + 1.35),
    ("E_mid", t_e + 0.85),
    ("E_hit", t_e + 1.45),
    ("R_s1",  t_r + 0.55),
    ("R_s2",  t_r + 1.45),
    ("R_s3",  t_r + 2.55),
    ("R_s4a", t_r + 3.25),
    ("R_s4b", t_r + 3.65),
    ("R_s5",  t_r + 4.45),
]
for name, ts in picks:
    out_jpg = os.path.join(OUT_DIR, f"{name}.jpg")
    subprocess.run(["ffmpeg", "-y", "-ss", f"{ts:.2f}", "-i", vid, "-frames:v", "1", "-vf", "scale='min(1280,iw)':-2", "-q:v", "3", out_jpg],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

sheet = os.path.join(OUT_DIR, "sheet.jpg")
inputs = []
filter_parts = []
for i, (name, _) in enumerate(picks):
    p = os.path.join(OUT_DIR, f"{name}.jpg")
    inputs += ["-i", p]
    filter_parts.append(f"[{i}:v]scale=420:-2,drawtext=text='{name}':x=8:y=8:fontsize=20:fontcolor=white:box=1:boxcolor=black@0.6[v{i}]")
stack = "".join(f"[v{i}]" for i in range(len(picks))) + "xstack=inputs=10:layout=0_0|w0_0|w0+w1_0|w0+w1+w2_0|w0+w1+w2+w3_0|0_h0|w0_h0|w0+w1_h0|w0+w1+w2_h0|w0+w1+w2+w3_h0[out]"
fc = ";".join(filter_parts) + ";" + stack
subprocess.run(["ffmpeg", "-y"] + inputs + ["-filter_complex", fc, "-map", "[out]", "-q:v", "3", sheet],
               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
if not os.path.exists(sheet):
    filter_parts2 = [f"[{i}:v]scale=420:-2[v{i}]" for i in range(len(picks))]
    fc2 = ";".join(filter_parts2) + ";" + stack
    subprocess.run(["ffmpeg", "-y"] + inputs + ["-filter_complex", fc2, "-map", "[out]", "-q:v", "3", sheet],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
log("EXTRACTED_FRAMES:", sorted(os.listdir(OUT_DIR)))
