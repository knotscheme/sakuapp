import sys,time,importlib.util as u; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools'); sys.argv=['x','hero']
import numpy as np, preview_anim as V
src=open(sys.path[0]+'/../../../../..'+'/tmp/claude-0/s/610201669388/scratchpad/preview_old.py').read() if 0 else open('/tmp/claude-0/s/610201669388/scratchpad/preview_old.py').read()
g={'__name__':'old','__file__':V.__file__}; exec(src,g)
S=V.ALL['hero']()['slash1'][0]; V.draw(S[0]); g['draw'](S[0])
for i in (0,9,14):
    t=time.time(); a=V.draw(S[i]); t1=time.time(); b=g['draw'](S[i]); print(i,'最大差',np.abs(a.astype(int)-b).max(),'新',round(t1-t,3),'旧',round(time.time()-t1,3))
