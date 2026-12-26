# puts polq_scene.luau in place of the Q block (between the Q and E headers)
import os,re
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
f=R+'/src/Client/AnimeScenesPolearmFighter.luau'; s=open(f,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
D='\t'+'-'*66+' '
a=s.index(D+'Q: '); b=s.index(D+'E: ')
s=s[:a]+open(os.path.dirname(os.path.abspath(__file__))+'/polq_scene.luau',encoding='utf-8').read().replace('\r\n','\n')+s[b:]
open(f,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s); print('ok',crlf)
