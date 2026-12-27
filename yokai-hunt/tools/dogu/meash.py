import cv2, numpy as np
R='/home/user/sakuapp/yokai-hunt/art/raw/'
def mask(im):
    # 背景は行ごとにほぼ一定の灰緑。差分＋GrabCut
    lab=cv2.cvtColor(im,cv2.COLOR_BGR2LAB).astype(float)
    bg=np.median(np.concatenate([lab[:,:12],lab[:,-12:]],1),1)[:,None]
    d=np.linalg.norm((lab-bg)*[.6,1.6,1.6],axis=2)
    m=np.full(d.shape,cv2.GC_PR_BGD,np.uint8); m[d<5]=cv2.GC_BGD; m[d>16]=cv2.GC_PR_FGD; m[d>38]=cv2.GC_FGD
    cv2.grabCut(im,m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK)
    m=((m==1)|(m==3)).astype(np.uint8)
    n,l,s,_=cv2.connectedComponentsWithStats(m); keep=np.isin(l,[i for i in range(1,n) if s[i,4]>200])
    return keep.astype(np.uint8)*255
f=cv2.imread(R+'hero_front.jpg'); sb=cv2.imread(R+'hero_sideback.jpg')
views={'front':f,'side':sb[:,:512],'back':sb[:,512:]}
rows=[]
for k,im in views.items():
    m=mask(im); cv2.imwrite(f'h_{k}.png',m)
    ys=np.where(m.any(1))[0]; print(k,im.shape,'y',ys[0],ys[-1])
    for y in range(ys[0],ys[-1]+1,28 if k=='front' else 20):
        r=np.flatnonzero(np.diff(np.r_[0,m[y]>0,0])); print(' ',y,[(int(a),int(b)) for a,b in zip(r[::2],r[1::2]) if b-a>3])
    v=im.copy(); v[m==0]=(255,0,255); rows.append(cv2.resize(v,None,fx=700/v.shape[0],fy=700/v.shape[0]))
cv2.imwrite('hmasks.jpg',np.hstack(rows))
