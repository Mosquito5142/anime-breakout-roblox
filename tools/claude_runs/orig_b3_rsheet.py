# before/after rows of the playtest frames of one or more heroes: Q E R0..R6
import sys; from PIL import Image
D='tools/claude_runs/originality_batch3/'; K=['Q','E']+['R%d'%i for i in range(7)]; W,H=420,250; hs=sys.argv[2:]; c=Image.new('RGB',(W*5,H*4*len(hs)))
for n,h in enumerate(hs):
    for b,s in enumerate(('before','after')):
        for i,k in enumerate(K):
            try: c.paste(Image.open(D+f'play_{s}/{h}_{k}.jpg').convert('RGB').resize((W,H)),(i%5*W,(n*4+b*2+i//5)*H))
            except OSError: pass
c.save(D+'tex/'+sys.argv[1],quality=88)
