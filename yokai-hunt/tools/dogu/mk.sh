export S=/tmp/claude-0/s/610201669388/scratchpad OMP_NUM_THREADS=2 WORK=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt; set -o pipefail
rm -f $S/{sk,fk,bk,kk,sd,fd,bd,yokogao}.jpg
OMP_NUM_THREADS=4 timeout 100 $S/venv/bin/python tools/nanashi_make.py 2>&1 | tail -1 | cut -c1-80 && (for v in ${@:-frontk sidek}; do timeout 60 $S/venv/bin/python $S/$v.py >/dev/null & done; $S/venv/bin/python tools/nanashi_rig.py | cut -c1-60; wait)
$S/venv/bin/python -c "
import cv2,numpy as np;S='$S'
cv2.imwrite(S+'/kk.jpg',np.vstack([cv2.imread(S+'/'+n) for n in ('sk.jpg','fk.jpg','bk.jpg')]))" 2>/dev/null
