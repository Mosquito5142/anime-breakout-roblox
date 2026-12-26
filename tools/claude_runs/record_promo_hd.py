"""record_promo_hd.py : Record clean UI-free in-game clips of the 5 promo heroes + gameplay in Studio,
build assets/promo/roblox_trailer_30s.mp4 (<= 29s, 100% real gameplay per Roblox rules),
and extract sharp Full-HD thumbnails T1-T5 + preview sheet."""
import os, sys, time, json, subprocess
from PIL import Image, ImageEnhance, ImageOps, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "studiomcp"))
sys.path.insert(0, os.path.join(ROOT, "tools", "claude_runs"))

import mcp_helper
from review_hero_v2_wake import wake_studio

OUT = os.path.join(ROOT, "assets", "promo")
RAW = os.path.join(OUT, "raw_clips")
os.makedirs(RAW, exist_ok=True)

m = mcp_helper.MCP()
m.init()
T = mcp_helper.text_of


def state():
    return T(m.tool("get_studio_state", timeout=30))


def wait_play(on: bool):
    for _ in range(80):
        if ("Client" in state()) == on:
            return True
        time.sleep(0.3)
    return False


def lua(code: str, dm="Client", to=60):
    return T(m.tool("execute_luau", {"datamodel_type": dm, "code": code}, timeout=to)).strip()


if "Client" in state():
    m.tool("start_stop_play", {"is_start": False}, timeout=40)
    wait_play(False)

m.tool("start_stop_play", {"is_start": True}, timeout=60)
wait_play(True)
wake_studio()

# Wait for client load & hide all persistent HUD ScreenGuis (keep cutscene ScreenGuis intact)
print("INIT:", lua("""
local Players = game:GetService("Players")
local p = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(2.5)
local pg = p:WaitForChild("PlayerGui")
for _, g in pg:GetChildren() do
    if g:IsA("ScreenGui") and g.Name ~= "LobbyShow" then
        g.Enabled = false
    end
end
return "ok"
"""))

HEROES = [
    ("HauntedSwordsman", 1, 5.8, 0.52, "T2_HauntedSwordsman.jpg"),
    ("SpottedSurgeon",   1, 5.8, 0.56, "T1_SpottedSurgeon.jpg"),
    ("SleepyThunder",    1, 5.5, 0.48, "T3_SleepyThunder.jpg"),
    ("ShadowSovereign",  1, 5.5, 0.50, "T4_ShadowSovereign.jpg"),
    ("AntiMagicBoy",     1, 5.5, 0.50, "T5_AntiMagicBoy.jpg"),
]

clip_paths = []
for idx, (hero, stage, dur, peak_ratio, thumb_name) in enumerate(HEROES):
    print(f"=== Recording {hero} ({idx+1}/{len(HEROES)}) ===")
    setup = f"""
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local p = Players.LocalPlayer
local Remotes = require(RS:WaitForChild("Shared"):WaitForChild("Remotes"))
Remotes.EquipHero:InvokeServer("{hero}")
task.wait(0.35)
Remotes.QuickStartSolo:FireServer({stage})
task.wait(1.6)
Remotes.TestEnergy:FireServer(true)
local pg = p:WaitForChild("PlayerGui")
for _, g in pg:GetChildren() do
    if g:IsA("ScreenGui") and g.Name ~= "LobbyShow" and g.Name ~= "CutsceneOverlay" then
        g.Enabled = false
    end
end
return "ready"
"""
    print(" setup:", lua(setup))
    wake_studio()
    m.tool("video_capture", {"datamodel_type": "Client", "is_start": True}, timeout=30)
    if idx == 0:
        # Let 1.8s of live brick-breaking gameplay show before R on first hero
        time.sleep(1.8)
    else:
        time.sleep(0.35)
    lua("""
local RS = game:GetService("ReplicatedStorage")
local Remotes = require(RS:WaitForChild("Shared"):WaitForChild("Remotes"))
Remotes.TriggerUltimate:FireServer("R")
return "cast"
""")
    time.sleep(dur)
    res_raw = T(m.tool("video_capture", {"datamodel_type": "Client", "is_start": False}, timeout=60))
    vid = json.loads(res_raw)["artifacts"]["video"]
    dst_clip = os.path.join(RAW, f"{idx+1}_{hero}_R.mp4")
    # Copy / normalize clip to 1920x1080 30fps clean MP4
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-i", vid,
        "-vf", "scale=1920:1080:force_original_aspect_ratio=increase,crop=1920:1080,eq=saturation=1.12:contrast=1.06",
        "-r", "30", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p", "-an",
        dst_clip
    ], check=True)
    clip_paths.append(dst_clip)

    # Probe duration and extract peak Full-HD frame for Thumbnail
    pr = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1", dst_clip],
        capture_output=True, text=True
    )
    clip_dur = float(pr.stdout.strip() or dur)
    peak_t = max(0.5, min(clip_dur - 0.3, clip_dur * peak_ratio))
    raw_frame = os.path.join(RAW, f"{hero}_peak.png")
    subprocess.run([
        "ffmpeg", "-y", "-v", "error", "-ss", f"{peak_t:.2f}", "-i", dst_clip,
        "-frames:v", "1", raw_frame
    ], check=True)
    im = Image.open(raw_frame).convert("RGB")
    im = ImageEnhance.Sharpness(im).enhance(1.18)
    thumb_dst = os.path.join(OUT, thumb_name)
    im.save(thumb_dst, "JPEG", quality=95, optimize=True)
    print(f" saved {dst_clip} ({clip_dur:.1f}s) + {thumb_name} ({os.path.getsize(thumb_dst)//1024} KB)")

    # Leave match cleanly before next hero
    lua("""
local RS = game:GetService("ReplicatedStorage")
local Remotes = require(RS:WaitForChild("Shared"):WaitForChild("Remotes"))
Remotes.LeaveMatch:FireServer()
task.wait(1.0)
return "left"
""")

m.tool("start_stop_play", {"is_start": False}, timeout=40)
wait_play(False)
m.close()

# Concatenate all 5 clips into assets/promo/roblox_trailer_30s.mp4 (trimmed cleanly to <= 28.5s)
concat_list = os.path.join(RAW, "concat.txt")
with open(concat_list, "w", encoding="utf-8") as f:
    for cp in clip_paths:
        f.write(f"file '{cp.replace(os.sep, '/')}'\n")

trailer = os.path.join(OUT, "roblox_trailer_30s.mp4")
subprocess.run([
    "ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", concat_list,
    "-t", "28.5", "-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an",
    trailer
], check=True)
print(f"TRAILER READY: {trailer} ({os.path.getsize(trailer)//1024} KB)")
