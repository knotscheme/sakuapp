# kqs.sh out clip... : 五コマずつ並べる
o=$1; shift; rm -f $S/kq_*.jpg; for c in "$@"; do timeout 55 $S/venv/bin/python $S/mv.py kq_$c.jpg $(for t in ${T:-.05 .11 .16 .22 .34}; do echo $c:$t:${AZ:--30}; done) & done; wait
$S/venv/bin/python -c "
import cv2,numpy as np,os,sys;S=os.environ['S'];cv2.imwrite(S+'/'+sys.argv[1],cv2.resize(np.vstack([cv2.imread(S+f'/kq_{k}.jpg') for k in sys.argv[2:]]),None,fx=.75,fy=.75))" $o "$@"
