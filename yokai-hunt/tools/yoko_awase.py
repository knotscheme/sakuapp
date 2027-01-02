"""顔の比べ絵：設計図の首のかしげと大きさを、立体の向きに起こしてから並べる（上=立体 中=設計図 下=設計図に立体の目鼻口の線）"""
import numpy as np,cv2,sys
D=sys.argv[1]; L=np.load(D+'/lm.npz'); o=[]
use=[33,133,159,145,362,263,386,374,4,1,168,6,61,291,13,14,17,152,98,327,107,336,105,334,50,280,205,425]
ln=[[33,246,161,160,159,158,157,173,133,155,154,153,145,144,163,7,33],[263,466,388,387,386,385,384,398,362,382,381,380,374,373,390,249,263],[61,40,37,0,267,270,291,321,314,17,84,91,61],[61,81,13,311,291],[98,2,327]]
for i in 'F045':
    m,r=L['m'+i][:,:2],L['r'+i][:,:2]; a,b=m[use]@[1,1j],r[use]@[1,1j]; ca,cb=a.mean(),b.mean(); k=((a-ca)*(b-cb).conj()).sum()/(abs(b-cb)**2).sum(); t=ca-k*cb; M=np.float32([[k.real,-k.imag,t.real],[k.imag,k.real,t.imag]])
    A=cv2.imread(f'{D}/m{i}.png'); B=cv2.warpAffine(cv2.imread(f'{D}/r{i}.png'),M,(A.shape[1],A.shape[0]),flags=cv2.INTER_CUBIC,borderValue=(228,)*3); c=B.copy()
    for q in ln: cv2.polylines(c,[np.round(m[q]*8).astype(np.int32)],False,(0,0,255),1,cv2.LINE_AA,3)
    x,y=m[use].mean(0).astype(int); s=lambda I: I[max(y-240,0):y+250,max(x-230,0):x+250]; o.append(np.vstack([cv2.resize(s(I),(480,490)) for I in (A,B,c)]))
cv2.imwrite(sys.argv[2],np.hstack(o))
