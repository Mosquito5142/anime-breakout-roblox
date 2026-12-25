import sys, json, subprocess, threading, queue, time, os

import glob as _glob, os as _os2
_c = sorted(_glob.glob(_os2.path.join(_os2.environ["LOCALAPPDATA"], "Roblox", "Versions", "*", "StudioMCP.exe")), key=_os2.path.getmtime)
EXE = _c[-1] if _c else ""  # newest StudioMCP on this PC
LOG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "mcp_stderr.log")

class MCP:
    def __init__(self):
        self.p = subprocess.Popen([EXE], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=open(LOG, "ab"),
                                  bufsize=0)
        self.q = queue.Queue()
        self.n = 0
        threading.Thread(target=self._read, daemon=True).start()

    def _read(self):
        for line in self.p.stdout:
            line = line.decode("utf-8", "replace").strip()
            if line:
                self.q.put(line)
        self.q.put(None)

    def send(self, obj):
        self.p.stdin.write((json.dumps(obj) + "\n").encode("utf-8"))
        self.p.stdin.flush()

    def call(self, method, params=None, timeout=600):
        self.n += 1
        rid = self.n
        msg = {"jsonrpc": "2.0", "id": rid, "method": method}
        if params is not None:
            msg["params"] = params
        self.send(msg)
        end = time.time() + timeout
        while True:
            left = end - time.time()
            if left <= 0:
                raise TimeoutError(method)
            try:
                line = self.q.get(timeout=left)
            except queue.Empty:
                raise TimeoutError(method)
            if line is None:
                raise RuntimeError("server closed")
            try:
                r = json.loads(line)
            except Exception:
                continue
            if r.get("id") == rid:
                return r

    def notify(self, method, params=None):
        msg = {"jsonrpc": "2.0", "method": method}
        if params is not None:
            msg["params"] = params
        self.send(msg)

    def tool(self, name, args=None, timeout=600):
        a = dict(args or {})
        if name != "list_roblox_studios" and "studio_id" not in a:
            if not getattr(self, "_sid", None):
                try:
                    sr = self.call("tools/call", {"name": "list_roblox_studios", "arguments": {}}, 30)
                    st = json.loads(text_of(sr)).get("studios", [])
                    pick = next((s["id"] for s in st if s.get("placeId") == 135855008121793), None) or next((s["id"] for s in st if s.get("mode") != "Unavailable"), None)
                    self._sid = pick
                except Exception:
                    self._sid = None
            if getattr(self, "_sid", None):
                a["studio_id"] = self._sid
        return self.call("tools/call", {"name": name, "arguments": a}, timeout)

    def init(self):
        r = self.call("initialize", {"protocolVersion": "2024-11-05", "capabilities": {},
                                     "clientInfo": {"name": "batch-import", "version": "1.0"}}, 60)
        self.notify("notifications/initialized")
        return r

    def close(self):
        try:
            self.p.stdin.close()
        except Exception:
            pass
        time.sleep(0.5)
        self.p.kill()

def text_of(r):
    try:
        return "\n".join(c.get("text", json.dumps(c)) for c in r["result"]["content"])
    except Exception:
        return json.dumps(r, ensure_ascii=False)

if __name__ == "__main__":
    # usage: python mcp_helper.py calls.json
    # calls.json = list of {"name": tool, "args": {...}, "timeout": s}
    calls = json.load(open(sys.argv[1], encoding="utf-8"))
    m = MCP()
    m.init()
    out = []
    for c in calls:
        if c["name"] == "tools/list":
            r = m.call("tools/list", {}, 60)
        else:
            r = m.tool(c["name"], c.get("args"), c.get("timeout", 600))
        out.append({"call": c, "result": r})
        print("=== " + c["name"] + " " + json.dumps(c.get("args", {}), ensure_ascii=False))
        if c.get("save"):
            json.dump(r, open(c["save"], "w", encoding="utf-8"), ensure_ascii=False, indent=1)
            print("(saved to " + c["save"] + ")")
        else:
            t = text_of(r) if "result" in r and "content" in r.get("result", {}) else json.dumps(r, ensure_ascii=False, indent=1)
            lim = c.get("limit", 20000)
            print(t[:lim] + ("\n...[truncated]" if len(t) > lim else ""))
        sys.stdout.flush()
    m.close()
