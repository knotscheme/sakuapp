import sys,time; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from motion import *
w=sys.argv[1]; t=time.time(); C=ALL[w](); R=Rig(w); print(w,round(time.time()-t,1),'s')
