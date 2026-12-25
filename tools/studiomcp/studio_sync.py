
import os, json, sys, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mcp_helper

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

MAP = {
    "ReplicatedStorage.Shared.Roster": "src/Shared/Roster.luau",
    "ReplicatedStorage.Shared.HeroPowers": "src/Shared/HeroPowers.luau",
    "ReplicatedStorage.Shared.GameConfig": "src/Shared/GameConfig.luau",
    "ReplicatedStorage.Shared.Remotes": "src/Shared/Remotes.luau",
    "ServerScriptService.Server.BreakoutEngine": "src/Server/BreakoutEngine.luau",
    "ServerScriptService.Server.MatchManager": "src/Server/MatchManager.luau",
    "ServerScriptService.Server.PlayerDataManager": "src/Server/PlayerDataManager.luau",
    "StarterPlayer.StarterPlayerScripts.Client.OrbHero": "src/Client/OrbHero.luau",
    "StarterPlayer.StarterPlayerScripts.Client.AnimeScenes": "src/Client/AnimeScenes.luau",
    "StarterPlayer.StarterPlayerScripts.Client.PowerFX": "src/Client/PowerFX.client.luau",
    "StarterPlayer.StarterPlayerScripts.Client.ArenaController": "src/Client/ArenaController.client.luau",
    "StarterPlayer.StarterPlayerScripts.Client.HUDController": "src/Client/HUDController.client.luau",
    "StarterPlayer.StarterPlayerScripts.Client.LobbyShow": "src/Client/LobbyShow.luau",
    "StarterPlayer.StarterPlayerScripts.Client.BallView": "src/Client/BallView.client.luau",
    "StarterPlayer.StarterPlayerScripts.Client.TestTools": "src/Client/TestTools.client.luau",
}

def get_studio_source(m, path):
    parts = path.split(".")
    expr = f'game:GetService("{parts[0]}")'
    for p in parts[1:]:
        expr += f':FindFirstChild("{p}")'
    code = f'local s = {expr}; if not s then return "MISSING" end; return s.Source'
    r = m.tool("execute_luau", {"datamodel_type": "Edit", "code": code})
    return mcp_helper.text_of(r)

def set_studio_source(m, path, src_text):
    parts = path.split(".")
    expr = f'game:GetService("{parts[0]}")'
    for p in parts[1:]:
        expr += f':FindFirstChild("{p}")'
    # Use long bracket with safe level
    eq = "=" * 6
    while f"]{eq}]" in src_text or f"[{eq}[" in src_text:
        eq += "="
    code = f'local s = {expr}; if not s then error("MISSING: {path}") end; s.Source = [{eq}[\n{src_text}]{eq}]; return tostring(#s.Source)'
    # Wait: leading newline in long bracket is stripped by Lua! So put one newline after [{eq}[
    r = m.tool("execute_luau", {"datamodel_type": "Edit", "code": code})
    return mcp_helper.text_of(r)

cmd = sys.argv[1] if len(sys.argv) > 1 else "diff"
m = mcp_helper.MCP()
m.init()

if cmd == "diff":
    for sp, fp in MAP.items():
        full = os.path.join(REPO, fp)
        local_src = open(full, "r", encoding="utf-8").read().replace("\r\n", "\n")
        studio_src = get_studio_source(m, sp).replace("\r\n", "\n")
        # mcp_helper.text_of wraps execute_luau return value? Let's check exact match
        if studio_src == local_src:
            print(f"OK   {sp} ({len(local_src)} chars)")
        else:
            print(f"DIFF {sp}: local={len(local_src)} studio={len(studio_src)} head_studio={repr(studio_src[:40])}")
elif cmd == "push":
    sp = sys.argv[2]
    fp = MAP[sp]
    full = os.path.join(REPO, fp)
    local_src = open(full, "r", encoding="utf-8").read().replace("\r\n", "\n")
    res = set_studio_source(m, sp, local_src)
    print(f"PUSHED {sp} ({len(local_src)} chars) -> {res}")
elif cmd == "pull":
    sp = sys.argv[2]
    fp = MAP[sp]
    full = os.path.join(REPO, fp)
    studio_src = get_studio_source(m, sp)
    open(full, "w", encoding="utf-8", newline="\n").write(studio_src)
    print(f"PULLED {sp} -> {fp} ({len(studio_src)} chars)")

m.close()

