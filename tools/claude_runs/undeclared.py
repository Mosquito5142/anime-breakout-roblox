"""functions called before (or without) their local declaration in a file: loadstring lets those through"""
import re,sys
G=set("print warn error assert pcall xpcall type typeof tostring tonumber pairs ipairs next select require setmetatable getmetatable rawget rawset rawequal rawlen unpack function if while and or not return elseif then in until do else local for".split())
for p in sys.argv[1:]:
    s=open(p,encoding='utf-8').read()
    s=re.sub(r'--\[\[.*?\]\]',lambda m:'\n'*m[0].count('\n'),s,flags=re.S); s=re.sub(r'"(?:\\.|[^"\\\n])*"','""',s); s=re.sub(r'--[^\n]*','',s)
    out={}
    for m in re.finditer(r'(?<![\w.:])([A-Za-z_]\w*)\(',s):
        n=m[1]
        if n in G or n in out: continue
        before=s[:m.start()]
        if re.search(r'\blocal\s+(function\s+)?([\w\s,:?]*,\s*)?'+n+r'\b|[(,]\s*'+n+r'\s*[:,)?]|\bfor\s+[\w\s,]*\b'+n+r'\b|\btype\s+'+n,before) or re.search(r'(local\s+)?function\s*[\w.:]*$',before[-40:]): continue
        out[n]=before.count('\n')+1
    print(p.split('/')[-1],out or 'clean')
