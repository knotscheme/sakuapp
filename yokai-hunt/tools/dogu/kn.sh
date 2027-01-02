# kr.sh 出力 clip:… （4 つずつ並列）
cd /home/user/sakuapp/yokai-hunt; out=$1; shift; i=0; L=(); while [ $# -gt 0 ]; do f=kr_$$_$i.jpg; L+=($f); timeout 110 $S/venv/bin/python $S/kvn.py $f ${@:1:4} 2>&1 | grep -v "^$" | tail -2 & shift $(( $# < 4 ? $# : 4 )); i=$((i+1)); [ $((i%3)) = 0 ] && wait; done; wait
cd $S; venv/bin/python -c "
import cv2,numpy as np,sys; cv2.imwrite('$out',np.vstack([cv2.imread(f) for f in sys.argv[1:]]))" ${L[@]}; rm -f ${L[@]}
