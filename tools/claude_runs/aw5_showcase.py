"""aw5_showcase.py : one row for each Wave 4 hero, his R at A6 round the hit -> awakening_wave4/A6_showcase.jpg"""
import glob,subprocess
D='tools/claude_runs/awakening_wave4/'; args=[]; n=0
for h,t in dict(CheckeredBlade=3.6,SleepyThunder=3.4,OrangeFighter=3.9,RoyalPrince=3.8,AntiMagicBoy=3.7,WindProdigy=3.5,StarDelinquent=3.8,GoldenNightLord=3.8).items():
    fs=sorted(glob.glob(f'{D}film/v_{h}_R_A6_*.jpg'))
    for d in (0.1,0.3,0.5,0.75): args+=['-i',fs[min(len(fs)-1,round((t+d)*8))]]; n+=1
f=''.join(f'[{i}]scale=320:172:force_original_aspect_ratio=increase,crop=320:172[a{i}];' for i in range(n))
subprocess.run(['ffmpeg','-y','-v','error',*args,'-filter_complex',f+''.join(f'[a{i}]' for i in range(n))+f'xstack=inputs={n}:layout='+'|'.join(f'{i%4*320}_{i//4*172}' for i in range(n)),'-frames:v','1','-q:v','3',D+'A6_showcase.jpg'])
