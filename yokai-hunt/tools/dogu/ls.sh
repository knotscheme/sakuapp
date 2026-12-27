cd /home/user/sakuapp/yokai-hunt/rbx; S=/tmp/claude-0/s/610201669388/scratchpad
for q in "1 6" "2 6" "3 6" "1 9.5"; do (set -- $q; mkdir -p $S/w$1$2; sed "s#/tmp/ui.json#$S/w$1$2/ui.json#" tests/sim.luau > tests/sim_$1$2.luau; UI=load N=$1 AT=$2 timeout 60 $S/lune/bin/lune run tests/sim_$1$2.luau 1 30 1 village touch new | tail -1; rm tests/sim_$1$2.luau; $S/venv/bin/python ../tools/rbx_shot.py $S/w$1$2/ui.json $S/uibg.png $S/L$1_$2.png 2>&1 | tail -2) & done 2>/dev/null; wait 2>/dev/null
$S/venv/bin/python -c "
from PIL import Image
o=Image.new('RGB',(2000,930))
for i,n in enumerate(('1_9.5','1_6','2_6','3_6')): o.paste(Image.open('$S/L%s.png'%n).resize((995,460)),(i%2*1005,i//2*468))
o.save('$S/k.jpg')"
