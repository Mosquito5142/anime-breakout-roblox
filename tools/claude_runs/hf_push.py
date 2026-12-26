import sys; from hf_lib import *; import pull_chunked
m=studio()
for n in sys.argv[1:]: print(n,pull_chunked.push_chunked(m,"StarterPlayer.StarterPlayerScripts.Client."+n,R+f"/src/Client/{n}.luau"))
m.close()
