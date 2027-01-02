# rz.sh '見る所…' : 作り直して、拡大を見比べる。引数 = az:cx:cz:half
cd /home/user/sakuapp/yokai-hunt; [ -n "$NB" ] || timeout 100 $S/venv/bin/python tools/airobo_make.py 2>&1 | grep "三角\|Error\|File" | cut -c1-200
i=0; for q in $*; do $S/venv/bin/python $S/rv.py $S/rz_$i.png $q 2>&1 | grep Error & i=$((i+1)); done; wait
$S/venv/bin/python - $* <<'P'
import cv2,sys,os,numpy as np
S=os.environ['S'];s=cv2.imread('art/raw/airobo_sheet.jpg');s=cv2.copyMakeBorder(s,400,400,400,400,cv2.BORDER_CONSTANT,value=(205,205,205));o=[]
for i,q in enumerate(sys.argv[1:]):
    az,cx,cz,h=map(float,q.split(':'));r=cv2.imread(f'{S}/rz_{i}.png');u=r.shape[0];X={0:271+cx,-90:680+cx,180:1075+cx}.get(az)
    if X is None: o.append(np.vstack([r,r*0])); continue
    y=727-cz;c=s[int(y-h+400):int(y+h+400),int(X-h+400):int(X+h+400)];o.append(np.vstack([cv2.resize(c,(u,u),interpolation=cv2.INTER_CUBIC),r]))
cv2.imwrite(S+'/look.jpg',np.hstack(o))
P
