# compares the Q/E/R playtests before and after: errors, skills, cast and hit times, the R camera (field of view track)
import json; D='tools/claude_runs/originality_batch3/play_'; bad=0
for h in 'OrangeReaper SpinningCaptain SpikyAngler HauntedSwordsman GoldenChampion FrostfireProdigy'.split():
    try: a,b=[json.load(open(D+s+'/'+h+'.json')) for s in('before','after')]
    except OSError: print(h,"missing"); bad+=1; continue
    x,y=json.loads(a['info']),json.loads(b['info']); same=[c[:3] for c in x['cs']]==[c[:3] for c in y['cs']]; ok=same and len(y['cs'])==3 and not b['errors'] and b['equip'].endswith(h)
    f=[abs(p[4]-q[4]) for p,q in zip(x['track'],y['track'])]; dt=[abs(p[0]-q[0]) for p,q in zip(x['track'],y['track'])]
    bad+=not ok; print(h,"errors",len(a['errors']),"->",len(b['errors']),"cast/hit same",same,[c[:3] for c in y['cs']],"R samples",len(x['track']),len(y['track']),"FOV gap median",sorted(f)[len(f)//2],"max",max(f))
print("bad",bad)
