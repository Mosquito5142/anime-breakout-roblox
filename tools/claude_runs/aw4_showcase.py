"""aw4_showcase.py : one row for each Wave 3 hero, his R at A6 round the hit -> awakening_wave3/A6_showcase.jpg"""
import glob,subprocess
D='tools/claude_runs/awakening_wave3/'; args=[]; n=0
for h,t in dict(BlindfoldMage=4.35,ShadowSummoner=3.4,CurseTyrant=5.0,PolearmFighter=3.5,BlastHothead=3.6,FrostfireProdigy=3.7,GoldenChampion=3.9).items():
    fs=sorted(glob.glob(f'{D}film/v_{h}_R_A6_*.jpg'))
    for d in (0.1,0.3,0.5,0.75): args+=['-i',fs[min(len(fs)-1,round((t+d)*8))]]; n+=1
f=''.join(f'[{i}]scale=320:172:force_original_aspect_ratio=increase,crop=320:172[a{i}];' for i in range(n))
subprocess.run(['ffmpeg','-y','-v','error',*args,'-filter_complex',f+''.join(f'[a{i}]' for i in range(n))+f'xstack=inputs={n}:layout='+'|'.join(f'{i%4*320}_{i//4*172}' for i in range(n)),'-frames:v','1','-q:v','3',D+'A6_showcase.jpg'])
