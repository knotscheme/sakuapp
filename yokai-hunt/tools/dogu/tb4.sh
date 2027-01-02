while pgrep -f tfin.sh >/dev/null; do sleep 2; done
export S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S KITS=$S/tj OMP_NUM_THREADS=1 CPU=4; cd /home/user/sakuapp/yokai-hunt
$S/venv/bin/python tools/tale_shot.py b4 > $S/r/tf_b4.txt 2>&1; $S/venv/bin/python -c "import cv2;cv2.imwrite('art/raw/tale_b4.jpg',cv2.imread('$S/tale_b4.png'),[1,94])"; $S/venv/bin/python tools/rbx_tale.py op3 a4 b2 b4 c3 c4; echo B4 >> $S/r/tfin.txt
