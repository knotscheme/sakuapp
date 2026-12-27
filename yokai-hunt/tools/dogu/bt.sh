cd /home/user/sakuapp/yokai-hunt; export WORK=$S OMP_NUM_THREADS=1 PYTHONPATH=$S:tools
timeout 110 bash $S/r5.sh banto; grep -h Error $S/r/*.banto; $S/venv/bin/python $S/z5.py banto $S/bz1.jpg 930:110:-50 930:110:0 930:110:90 930:110:180 930:110:-25 930:110:140
$S/venv/bin/python -c "
import cv2;a=cv2.imread('$S/bz1.jpg');cv2.imwrite('$S/bz1.jpg',cv2.resize(a,None,fx=.8,fy=.8,interpolation=cv2.INTER_AREA))"
