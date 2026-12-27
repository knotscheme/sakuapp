TEXONLY=1 timeout 115 $S/venv/bin/python tools/rbx_stage.py 5 2>&1 | grep -v INFO | tail -5; git checkout -q art/rbx/arena.glb
$S/venv/bin/python - <<'F'
import cv2,numpy as np,os
o=[]
for n in 'tatami5 goten byobu wadachi tsubaki kagami kage akatsuchi'.split():
    f=f'art/rbx/{n}_color'; p=f+('.png' if os.path.exists(f+'.png') else '.jpg'); a=cv2.imread(p,-1)
    if a is None: print('no',n); continue
    if a.shape[2]==4: m=a[...,3:]/255.; a=a[...,:3]*m+np.array([150,150,150])*(1-m)
    o.append(cv2.resize(a.astype(np.uint8),(440,440)))
while len(o)%4: o.append(o[0]*0)
cv2.imwrite(os.environ['S']+'/z.jpg',np.vstack([np.hstack(o[i:i+4]) for i in range(0,len(o),4)]))
F
