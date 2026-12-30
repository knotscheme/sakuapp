import sys; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
from preview_mob import *
n,c,az=sys.argv[1],sys.argv[2],float(sys.argv[3]); fr=[float(x) for x in sys.argv[4].split(',')]; an=load(n)[7]; hi=[str(x) for x in an['names']].index('Hips'); T=an[c+'_T'][:,hi,:2]-an['idle_T'][0,hi,:2]; N=len(T)
q=[]
for t in fr:
    i=min(int(t*30),N-1); im=np.clip(draw((n,c,i,az,400,400,0,(float(T[i,0])*.95,float(T[i,1])*.95))).astype(float)*1.25,0,255).astype(np.uint8); cv2.putText(im,f'{c} {t}',(6,16),0,.5,(255,255,255),1); q.append(im)
cv2.imwrite(f'{WK}/koma_{c}.jpg',np.hstack(q))
