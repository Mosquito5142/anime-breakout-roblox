"""compares the R camera path and the timings of every hero, before against after"""
import json
D='tools/claude_runs/originality_batch1/play_'
for h in ['RubberCaptain','TriplePirate','FoxRascal','BlindfoldMage','CurseTyrant','OrangeFighter']:
    try: a,b=[json.load(open(D+s+'/'+h+'.json')) for s in ('before','after')]
    except FileNotFoundError: print(h,'missing'); continue
    A,B=json.loads(a['info']),json.loads(b['info'])
    d=[(p[0],q[0],round(max(abs(p[i]-q[i]) for i in (1,2,3)),1)) for p,q in zip(A['track'][1:],B['track'][1:])]
    print(h,'errors',len(a['errors']),'->',len(b['errors']),'| cast/hit same:',[c[:3] for c in A['cs']]==[c[:3] for c in B['cs']],[c[0] for c in B['cs']],'| samples',len(A['track']),len(B['track']),'| median camera difference',sorted(x[2] for x in d)[len(d)//2],'worst',max(d,key=lambda x:x[2]))
