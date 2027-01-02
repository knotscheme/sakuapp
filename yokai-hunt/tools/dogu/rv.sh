cd /home/user/sakuapp/yokai-hunt; S=/tmp/claude-0/s/610201669388/scratchpad
for n in 1 2; do (sed "s#/tmp/ui.json#/tmp/ur$n.json#" rbx/tests/sim.luau > rbx/tests/sim_r$n.luau; cd rbx; UI=result N=$n timeout 60 $S/lune/bin/lune run tests/sim_r$n.luau 1 30 1 village touch new | grep -v "○" | tail -5; $S/venv/bin/python ../tools/rbx_shot.py /tmp/ur$n.json $S/uibg.png $S/ur_$n.png; rm tests/sim_r$n.luau) & done; wait
$S/venv/bin/python -c "
from PIL import Image
a=[Image.open(f'$S/ur_{n}.png').convert('RGB') for n in (1,2)]; w,h=a[0].size; o=Image.new('RGB',(w,h*2)); [o.paste(q,(0,i*h)) for i,q in enumerate(a)]; o.resize((1266,1170)).save('$S/ur.png')"
