import sys,os; S=os.environ['S']; sys.argv=['x']; exec(open(S+'/fc.py').read().split("k=np.load")[0])
exec("def draw"+open(S+'/fc.py').read().split("def draw")[1].split("if __name__")[0])
k=np.load(S+'/nanashi_parts.npz'); T=[cv2.imread(f'art/tex/nanashi_{t}_color.jpg') for t in('body','extra')]; atl=np.hstack(T); off=np.array([0 if k['tex'][p]=='body' else 2048 for p in k['part']]); kuv=np.c_[k['uv'][:,0]*2048+off,k['uv'][:,1]*2048]
new=lambda az,cz,sc,W,H,el=0: draw(k['V'],k['F'],k['N'],kuv,atl,az,cz,sc,W,H,el); old=lambda az,cz,sc,W,H,el=0: draw(a['V'],a['F'],hn,uvp,tx,az,cz,sc,W,H,el)
if __name__=='__main__':
    fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg'); c=lambda im,cx,cy,q: cv2.resize(im[max(0,int(cy-480/q)):int(cy+480/q),int(cx-190/q):int(cx+190/q)],(380,960),interpolation=cv2.INTER_CUBIC)
    P3=lambda f: np.hstack([f(z,455,1.,380,960) for z in (0,-67,180)])
    cv2.imwrite(S+'/n1.jpg',np.vstack([np.hstack([c(fr,384,975-455,1.),c(sb,308,737-455/1.332,1.332),c(sb,719,727-455/1.338,1.338),P3(new)])])); cv2.imwrite(S+'/n0.jpg',P3(old))
    cv2.imwrite(S+'/n2.jpg',np.hstack([new(z,690,2.5,700,1000) for z in (0,-67,180)]))
