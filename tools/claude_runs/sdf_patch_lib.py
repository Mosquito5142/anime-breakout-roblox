import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def patch(path,edits):
    raw=open(f"{R}/{path}",encoding="utf8",newline="").read(); crlf="\r\n" in raw; s=raw.replace("\r\n","\n")
    for a,b in edits:
        assert s.count(a)==1,(path,s.count(a),a[:90]); s=s.replace(a,b)
    open(f"{R}/{path}","w",encoding="utf8",newline="").write(s.replace("\n","\r\n") if crlf else s)
