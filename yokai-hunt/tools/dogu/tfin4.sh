export S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S KITS=$S/tj OMP_NUM_THREADS=1 BRUSH=$S/fonts_dl/x/package/files/yuji-syuku-japanese-400-normal.woff; cd /home/user/sakuapp/yokai-hunt
printf "d1\nd2\nd3\nd4\n" | xargs -P 2 -I{} sh -c 'timeout 900 $S/venv/bin/python tools/tale_shot.py {} > $S/r/tf_{}.txt 2>&1; $S/venv/bin/python -c "import cv2;cv2.imwrite(\"art/raw/tale_{}.jpg\",cv2.imread(\"$S/tale_{}.png\"),[1,94])"'
$S/venv/bin/python tools/rbx_tale.py d1 d2 d3 d4; echo DONE
