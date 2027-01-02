import os,sys; sys.path.insert(0,os.environ['S']); import fcn; from fcn import *
q=5.; W,H=860,1000; cz=815; cu=0
sb=cv2.imread('art/raw/hero_sideback.jpg'); k_=1.332*q; px,py=308+cu/1.332,737-cz/1.332
m=np.float32([[k_,0,W/2-px*k_],[0,k_,H/2-py*k_]]); a_=cv2.warpAffine(sb,m,(W,H),flags=cv2.INTER_CUBIC)
names=k['names']; hide=np.isin(k['fpart'],[i for i,n in enumerate(names) if n.startswith(('cloth','kao','lock','hair_cap','yui'))])
n_=cv2.resize(new(-67,cz,q*2,W*2,H*2),(W,H),interpolation=cv2.INTER_AREA); b_=None if 1 else draw(k['V'],k['F'][~hide],k['N'],kuv,atl,-67,cz,q,W,H)
def g(im):
    im=im.copy()
    for z in range(720,911,10): y=int(H/2-(z-cz)*q); cv2.line(im,(0,y),(W,y),(200,160,60) if z%50 else (0,0,255),1); cv2.putText(im,str(z),(2,y-2),0,.5,(0,0,255),1)
    for u in range(-80,81,10): x=int(W/2+u*q); cv2.line(im,(x,0),(x,H),(200,160,60) if u else (0,0,255),1); cv2.putText(im,str(u),(x+2,12),0,.45,(0,0,255),1)
    return im
cv2.imwrite(S+'/sd.jpg',np.hstack([g(a_),g(n_)]))
cv2.imwrite(S+'/yokogao.jpg',np.hstack([a_,n_]),[1,92])
