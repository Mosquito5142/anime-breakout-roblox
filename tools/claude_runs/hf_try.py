from hf_lib import *
m=studio(); setup(m); print(stand(m,[(h,0) for h in HEROES[:6]]))
d=110; im=shot(m,[0,903.3+d*.788,d*.616],[0,903.3,0]); im.save(RAW+"try.png"); print(im.size); print(T(m.tool("get_console_output"))[-600:]); m.close()
