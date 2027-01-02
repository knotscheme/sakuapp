export S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S KITS=$S/tj OMP_NUM_THREADS=1 CPU=3; cd /home/user/sakuapp/yokai-hunt
for n in op3 a4 b2 b4 c3 c4; do timeout 600 $S/venv/bin/python tools/tale_shot.py $n > $S/r/tf_$n.txt 2>&1; $S/venv/bin/python -c "import cv2;cv2.imwrite('art/raw/tale_$n.jpg',cv2.imread('$S/tale_$n.png'),[1,94])"; done
$S/venv/bin/python tools/rbx_tale.py op3 a4 b2 b4 c3 c4; echo DONE
