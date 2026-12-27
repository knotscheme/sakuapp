cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=4
$S/venv/bin/python tools/mob_shape.py kitsune > $S/r/a.k.txt 2>&1 || tail -4 $S/r/a.k.txt; $S/venv/bin/python tools/make_mob.py kitsune > $S/r/b.k.txt 2>&1 || tail -4 $S/r/b.k.txt
$S/venv/bin/python -c "
import cv2,numpy as np
a=cv2.imread('$S/tex_kitsune.jpg')[120:400]; cv2.imwrite('$S/tkh.jpg',cv2.resize(np.hstack([a[:,150:420],a[:,540:830]]),None,fx=3,fy=3,interpolation=cv2.INTER_CUBIC))"
