import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mcp_helper

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

def get_expr(path):
    parts = path.split(".")
    expr = f'game:GetService("{parts[0]}")'
    for p in parts[1:]:
        expr += f':FindFirstChild("{p}")'
    return expr

def pull_chunked(m, path, out_rel):
    expr = get_expr(path)
    total = int(mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": f"return tostring(#({expr}.Source))"})).strip())
    chunks = []
    pos = 1
    step = 40000
    while pos <= total:
        end = min(total, pos + step - 1)
        code = f"return string.sub({expr}.Source, {pos}, {end})"
        chunk = mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": code}))
        chunks.append(chunk)
        pos = end + 1
    full = "".join(chunks)
    assert len(full.encode("utf-8")) == total, f"byte len mismatch {len(full.encode('utf-8'))} != {total}"
    out_path = os.path.join(REPO, out_rel)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write(full.replace("\r\n", "\n"))
    print(f"PULLED {path} -> {out_rel} ({len(full)} chars)")

def push_chunked(m, path, in_rel):
    expr = get_expr(path)
    in_path = os.path.join(REPO, in_rel)
    src = open(in_path, "r", encoding="utf-8").read().replace("\r\n", "\n")
    # Build in chunks into _G.__src_buf to avoid any execute_luau input size limits
    step = 40000
    m.tool("execute_luau", {"datamodel_type": "Edit", "code": "_G.__src_buf = {}"})
    pos = 0
    idx = 0
    while pos < len(src):
        idx += 1
        part = src[pos:pos + step]
        eq = "=" * 6
        while f"]{eq}]" in part or f"[{eq}[" in part:
            eq += "="
        code = f"_G.__src_buf[{idx}] = [{eq}[\n{part}]{eq}]; return tostring(#_G.__src_buf[{idx}])"
        r = m.tool("execute_luau", {"datamodel_type": "Edit", "code": code})
        got = mcp_helper.text_of(r).strip()
        assert got == str(len(part.encode("utf-8"))), f"chunk {idx} mismatch {got} != {len(part.encode('utf-8'))}"
        pos += step
    code = f"local s = {expr}; s.Source = table.concat(_G.__src_buf); _G.__src_buf = nil; return tostring(#s.Source)"
    res = mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": code})).strip()
    assert res == str(len(src.encode("utf-8"))), f"final len mismatch {res} != {len(src.encode('utf-8'))}"
    print(f"PUSHED {path} ({res} chars)")

if __name__ == "__main__":
    cmd = sys.argv[1]
    m = mcp_helper.MCP()
    m.init()
    try:
        if cmd == "pull":
            pull_chunked(m, sys.argv[2], sys.argv[3])
        elif cmd == "push":
            push_chunked(m, sys.argv[2], sys.argv[3])
        elif cmd == "diff":
            expr = get_expr(sys.argv[2])
            total = int(mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": f"return tostring(#({expr}.Source))"})).strip())
            local = open(os.path.join(REPO, sys.argv[3]), "r", encoding="utf-8").read().replace("\r\n", "\n")
            print(f"{sys.argv[2]}: studio={total} local={len(local)}")
    finally:
        m.close()
