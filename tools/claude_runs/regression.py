import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC
import os, sys, json, time, subprocess, datetime, ctypes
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
    except Exception:
        pass

REPO = REPO_ROOT
TAG = datetime.datetime.now().strftime("%Y%m%d-%H%M")
OUT = os.path.join(REPO, "tools", "claude_runs", "regression_" + TAG)
os.makedirs(OUT, exist_ok=True)
heroes = sys.argv[1:]

wake_studio()
m = mcp_helper.MCP(); m.init(); time.sleep(3)
T = lambda n, a=None, to=45: mcp_helper.text_of(m.tool(n, a or {}, timeout=to))

for _ in range(15):
    st = T("get_studio_state")
    if "Edit" in st or "Client" in st:
        break
    time.sleep(1)

def errs(con):
    out = []
    for l in con.splitlines():
        ll = l.lower()
        if any(k in ll for k in ("error", "exception", "stack begin", "attempt to", "invalid argument", "infinite yield")) \
           and "datastore" not in ll and "asset content" not in ll and "403" not in ll:
            out.append(l)
    return out

results = []
for H in heroes:
    wake_studio()
    st = T("get_studio_state")
    if "Client" in st:
        m.tool("start_stop_play", {"is_start": False}, timeout=30); time.sleep(2.5)
    m.tool("start_stop_play", {"is_start": True}, timeout=45)
    for _ in range(15):
        if "Client" in T("get_studio_state"):
            break
        time.sleep(1)
    time.sleep(2.5)
    wake_studio()
    start = ('local RS = game:GetService("ReplicatedStorage")\n'
             'local Remotes = RS:WaitForChild("Remotes")\n'
             f'local eq = Remotes:WaitForChild("EquipHero"):InvokeServer("{H}")\n'
             'task.wait(0.4)\n'
             'Remotes:WaitForChild("QuickStartSolo"):FireServer(1)\n'
             'task.wait(1.5)\n'
             'Remotes:WaitForChild("TestEnergy"):FireServer(true)\n'
             'return "EQ=" .. tostring(eq and eq.Success) .. ":" .. tostring(eq and eq.EquippedHero)\n')
    eq = T("execute_luau", {"datamodel_type": "Client", "code": start})
    time.sleep(2.5)
    T("video_capture", {"datamodel_type": "Client", "is_start": True})
    t0 = time.time(); casts = {}
    for key, w in (("Q", 2.8), ("E", 3.0), ("R", 6.2)):
        casts[key] = time.time() - t0
        T("execute_luau", {"datamodel_type": "Client", "code": f'game:GetService("ReplicatedStorage").Remotes.TriggerUltimate:FireServer("{key}"); return "CAST"'})
        time.sleep(w)
    vc = T("video_capture", {"datamodel_type": "Client", "is_start": False}, to=60)
    con = T("get_console_output")
    e = errs(con)
    m.tool("start_stop_play", {"is_start": False}, timeout=30); time.sleep(1.5)
    frame = ""
    try:
        vid = json.loads(vc)["artifacts"]["video"]
        frame = os.path.join(OUT, H + "_R.jpg")
        subprocess.run(["ffmpeg", "-y", "-ss", f"{casts['R'] + 2.6:.2f}", "-i", vid, "-frames:v", "1", "-vf", "scale='min(1280,iw)':-2", "-q:v", "3", frame],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        subprocess.run(["ffmpeg", "-y", "-ss", f"{casts['R'] + 3.55:.2f}", "-i", vid, "-frames:v", "1", "-vf", "scale='min(1280,iw)':-2", "-q:v", "3", os.path.join(OUT, H + "_R2.jpg")],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception as ex:
        frame = "NO_VIDEO " + str(ex)
    line = f"{H}: equip={eq} SCRIPT_ERRORS={len(e)} frame={frame}"
    print(line, flush=True)
    for l in e[:8]: print("   ERR:", l[:200], flush=True)
    results.append(line)
m.close()

# Build contact sheet of R2 frames for fast visual check
sheet = os.path.join(OUT, "reg_sheet.jpg")
inputs = []
fp = []
n = len(heroes)
for i, H in enumerate(heroes):
    p = os.path.join(OUT, H + "_R2.jpg")
    if not os.path.exists(p): p = os.path.join(OUT, H + "_R.jpg")
    inputs += ["-i", p]
    fp.append(f"[{i}:v]scale=420:-2[v{i}]")
if n == 6:
    stack = "".join(f"[v{i}]" for i in range(6)) + "xstack=inputs=6:layout=0_0|w0_0|w0+w1_0|0_h0|w0_h0|w0+w1_h0[out]"
    subprocess.run(["ffmpeg", "-y"] + inputs + ["-filter_complex", ";".join(fp) + ";" + stack, "-map", "[out]", "-q:v", "3", sheet],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

open(os.path.join(OUT, "summary.txt"), "w", encoding="utf8").write("\n".join(results))
print("OUT", OUT, flush=True)
