# kvs.sh "絵..." "絵..." : 二つに分けて描いて縦に並べる
export S=/tmp/claude-0/s/610201669388/scratchpad WORK=/tmp/claude-0/s/610201669388/scratchpad OMP_NUM_THREADS=2; cd /home/user/sakuapp/yokai-hunt; rm -f $S/kv.jpg $S/kv[12].jpg
timeout 100 $S/venv/bin/python $S/kv.py kv1.jpg $1 2>&1 | grep -v "^\[" | tail -4 & timeout 100 $S/venv/bin/python $S/kv.py kv2.jpg $2 2>&1 | grep -v "^\[" | tail -4; wait
$S/venv/bin/python -c "
import cv2,numpy as np; cv2.imwrite('$S/kv.jpg',np.vstack([cv2.imread('$S/kv%d.jpg'%i) for i in (1,2)]))"
