import sys,os; sys.argv=['x','otaki','900','130','/dev/null']; exec(open(os.environ['S']+'/fv.py').read().split("if __name__")[0])
from npc_shape import NPC
from concurrent.futures import ProcessPoolExecutor
L=['otaki','okinu','itono','hatsu','tomori','rokurota','enkei','ryonen','chiyo','kotaro','gensai','zenimaru','sumi','ibuki','tsuzuri','tanmonoya']
def one(m):
    global n,z0,half
    n=m; f=NPC[m]['face']; z0=(f[0]+f[1])/2-6; half=(f[1]-f[0])*.72
    r=np.hstack([go(0,W=300),go(-50,W=300)]); cv2.putText(r,m,(6,20),0,.6,(255,255,255),1); return r
if __name__=='__main__':
    with ProcessPoolExecutor(3) as e: R=list(e.map(one,L))
    cv2.imwrite(os.environ['S']+'/faces.jpg',np.vstack([np.hstack(R[i:i+3]+[R[0]*0]*(3-len(R[i:i+3]))) for i in range(0,len(R),3)]))
