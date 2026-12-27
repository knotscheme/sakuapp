R=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt; i=0; L=""
for v in "$@"; do set -- $v; i=$((i+1)); L="$L $i"; ( D=$R/gt$i; rm -rf $D; mkdir -p $D/art; cp -r tools $D/; cp -r art/base $D/art/; cp $R/bv.py $D/; cd $D; sed -i -E "s/HH\*[0-9.]+-PP\*[0-9.]+\+HW\*[0-9.]+\)/HH*$1-PP*$2+HW*$3)/; s/tl = np.radians\([0-9.]+\)/tl = np.radians($4)/" tools/body_base.py; sed "s#S+'/gv.jpg'#'gv.jpg'#" $R/gv.py > gv.py; export S=$D; ($R/venv/bin/python tools/body_base.py | sed -n 1,7p; $R/venv/bin/python gv.py main) > log 2>&1 ) & done; wait; for i in $L; do echo "== $i"; cat $R/gt$i/log; done
S=$R $R/venv/bin/python -c "
import cv2,numpy as np,sys; cv2.imwrite('$R/gv.jpg',np.vstack([cv2.imread(f'$R/gt{v}/gv.jpg') for v in '$L'.split()]))"
