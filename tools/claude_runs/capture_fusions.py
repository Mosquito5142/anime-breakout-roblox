import os, sys, json, time, subprocess, pathlib, ctypes
from PIL import Image, ImageDraw
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "studiomcp"))
import mcp_helper

TAG = sys.argv[1] if len(sys.argv) > 1 else "before"
IDS = sys.argv[2:] if len(sys.argv) > 2 else ["FoxSpiritArrow", "DomainClash", "TwinLegend", "BlackBladeGale", "CrimsonMoonfall", "RingCovenant"]
OUT = pathlib.Path(REPO) / "tools" / "claude_runs" / f"fusion_frames_{TAG}"
OUT.mkdir(parents=True, exist_ok=True)

def wake():
    try:
        u32 = ctypes.windll.user32
        EnumWindowsProc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)
        buf = ctypes.create_unicode_buffer(256)
        def cb(hwnd, lp):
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

wake()
m = mcp_helper.MCP()
m.init()
time.sleep(3)

def wait_state(want, tries=20):
    st = ""
    for _ in range(tries):
        st = mcp_helper.text_of(m.tool("get_studio_state", timeout=20))
        if want in st:
            return st
        time.sleep(1)
    return st

st = wait_state("Edit", 8)
if "Client" in st:
    m.tool("start_stop_play", {"is_start": False}, timeout=30)
    time.sleep(3)

PROBE_LUA = '''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
for _, n in {"_FusionCaptureProbe", "_FusionCaptureEvt"} do
    local a = SPS:FindFirstChild(n); if a then a:Destroy() end
    local b = RS:FindFirstChild(n); if b then b:Destroy() end
end
local ev = Instance.new("BindableEvent")
ev.Name = "_FusionCaptureEvt"
ev.Parent = RS
local ls = Instance.new("LocalScript")
ls.Name = "_FusionCaptureProbe"
ls.Source = [[
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Fusion = require(RS:WaitForChild("Shared"):WaitForChild("Fusion"))
local Client = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
local LobbyShow = require(Client:WaitForChild("LobbyShow"))
local ev = RS:WaitForChild("_FusionCaptureEvt")
ev.Event:Connect(function(fid)
    if fid == "__CLOSE__" then
        
        local pg = Players.LocalPlayer:FindFirstChild('PlayerGui')
        local btn = pg and pg:FindFirstChild('PreviewBack', true)
        if btn and btn:IsA('GuiButton') then
            for _, c in ipairs(getconnections and getconnections(btn.MouseButton1Click) or {}) do c:Fire() end
        end
        if LobbyShow.Home then pcall(LobbyShow.Home) end

        return
    end
    for _, p in ipairs(Fusion.Pairs) do
        if p.Id == fid then
            task.spawn(function() LobbyShow.PreviewFusion(p, function() end) end)
            break
        end
    end
end)
]]
ls.Parent = SPS
return "OK"
'''

CLEAN_LUA = '''
local RS = game:GetService("ReplicatedStorage")
local SPS = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local a = SPS:FindFirstChild("_FusionCaptureProbe"); if a then a:Destroy() end
local b = RS:FindFirstChild("_FusionCaptureEvt"); if b then b:Destroy() end
return "CLEANED"
'''

try:
    m.tool("execute_luau", {"datamodel_type": "Edit", "code": PROBE_LUA}, timeout=20)
    m.tool("start_stop_play", {"is_start": True}, timeout=45)
    wait_state("Client", 20)
    time.sleep(3.5)
    wake()

    for fid in IDS:
        # start short 9s recording for this single fusion
        m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
        lua = f'game:GetService("ReplicatedStorage"):WaitForChild("_FusionCaptureEvt"):Fire("{fid}"); return "FIRED:{fid}"'
        r = mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Client", "code": lua}, timeout=20))
        print(f"CAPTURE {fid}: {r.strip()}", flush=True)
        time.sleep(8.6)
        vc_txt = mcp_helper.text_of(m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=60))
        # close preview and wait 1.5s before next
        m.tool("execute_luau", {"datamodel_type": "Client", "code": 'game:GetService("ReplicatedStorage"):WaitForChild("_FusionCaptureEvt"):Fire("__CLOSE__"); return "CLOSED"'}, timeout=20)
        time.sleep(1.5)
        info = json.loads(vc_txt)
        vid = info["artifacts"]["video"]
        beats = [("buildup", 3.6), ("mid", 4.9), ("climax", 6.2), ("impact", 7.1)]
        imgs = []
        for label, off in beats:
            p = OUT / f"{fid}_{label}.jpg"
            subprocess.run(["ffmpeg", "-y", "-ss", f"{off:.2f}", "-i", vid, "-frames:v", "1", "-vf", "scale='min(640,iw)':-2", "-q:v", "3", str(p)],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if p.exists():
                imgs.append((label, Image.open(p).convert("RGB")))
        if imgs:
            w, h = imgs[0][1].size
            gw, gh = min(640, w), int(h * (min(640, w) / w))
            sheet = Image.new("RGB", (gw * 2, (gh + 26) * 2), (18, 12, 30))
            draw = ImageDraw.Draw(sheet)
            for i, (label, im) in enumerate(imgs[:4]):
                cx, cy = (i % 2) * gw, (i // 2) * (gh + 26)
                sheet.paste(im.resize((gw, gh), Image.LANCZOS), (cx, cy + 26))
                draw.text((cx + 10, cy + 6), f"{fid} [{TAG}] - {label}", fill=(255, 220, 120))
            sheet.save(OUT / f"{fid}_sheet.jpg", quality=85)
            print(f"  SHEET {fid}_sheet.jpg OK", flush=True)

    m.tool("start_stop_play", {"is_start": False}, timeout=30)
    wait_state("Edit", 15)
finally:
    m.tool("execute_luau", {"datamodel_type": "Edit", "code": CLEAN_LUA}, timeout=20)
    m.close()
print("ALL DONE", flush=True)
