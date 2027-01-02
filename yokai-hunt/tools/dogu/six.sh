S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt
a=($@); for ((i=0;i<${#a[@]};i+=2)); do for v in ${a[@]:i:2}; do VIEW=$v NOGIT=1 T=2 N=4 bash $S/st.sh 6 --look > $S/r/st6_$v.log 2>&1 & done; wait; done; grep -l "Error" $S/r/st6_*.log
$S/venv/bin/python - "$@" <<'P'
import cv2,sys,numpy as np
S='/tmp/claude-0/s/610201669388/scratchpad'; o=[cv2.imread(f'{S}/stage6_{v}.jpg') for v in sys.argv[1:]]
if len(o)%2: o.append(o[0]*0)
cv2.imwrite(S+'/t.jpg',np.vstack([np.hstack(o[i:i+2]) for i in range(0,len(o),2)]))
P
