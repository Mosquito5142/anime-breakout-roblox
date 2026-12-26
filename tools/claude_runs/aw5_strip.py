"""aw5_strip.py <hero> [key=R] : the frames round the hit at A0 | A3 | A6, one row each -> awakening_wave4/progress_*.jpg"""
import sys,glob,subprocess,os
D='tools/claude_runs/awakening_wave4/'; H=sys.argv[1]; k=sys.argv[2] if len(sys.argv)>2 else 'R'; fps=8
HIT=dict(CheckeredBlade=3.6,SleepyThunder=3.4,OrangeFighter=3.9,RoyalPrince=3.8,AntiMagicBoy=3.7,WindProdigy=3.5,StarDelinquent=3.8,GoldenNightLord=3.8)[H]
off=float(sys.argv[3]) if len(sys.argv)>3 else 0
args=[]; n=0
for l in (0,3,6):
    fs=sorted(glob.glob(f'{D}film/v_{H}_{k}_A{l}_*.jpg'))
    for d in (0.05,0.3,0.55,0.95):
        i=min(len(fs)-1,max(0,round((HIT+off+d)*fps))); args+=['-i',fs[i]]; n+=1
f=''.join(f'[{i}]scale=320:180:force_original_aspect_ratio=increase,crop=320:180[a{i}];' for i in range(n))
lay='|'.join(f'{(i%4)*320}_{(i//4)*180}' for i in range(n))
subprocess.run(['ffmpeg','-y','-v','error',*args,'-filter_complex',f+''.join(f'[a{i}]' for i in range(n))+f'xstack=inputs={n}:layout={lay}','-frames:v','1','-q:v','3',f'{D}progress_A0_A3_A6_{H}.jpg'])
