cd /home/user/sakuapp/yokai-hunt; S=/tmp/claude-0/s/610201669388/scratchpad; export WORK=$S OMP_NUM_THREADS=2; b=$1
for v in wake hit last; do timeout 100 $S/venv/bin/python tools/preview_spirit.py $b $v $S/h/sp_${b}_$v.jpg > $S/h/sp_${b}_$v.log 2>&1 & done; wait
grep -h "Error" $S/h/sp_${b}_*.log | tail -4
$S/venv/bin/python -c "
from PIL import Image
b=Image.new('RGB',(960,1620))
for i,v in enumerate(['wake','hit','last']): b.paste(Image.open('$S/h/sp_${b}_'+v+'.jpg'),(0,i*540))
b.save('$S/h/c_$b.jpg')"
