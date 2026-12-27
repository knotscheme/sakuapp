cd /home/user/sakuapp/yokai-hunt; S=/tmp/claude-0/s/610201669388/scratchpad
for q in 3:1 4: 5:1 6:; do (n=${q%:*}; sed "s#/tmp/ui.json#/tmp/ui$n.json#" rbx/tests/sim.luau > rbx/tests/sim_$n.luau; cd rbx; [ -n "${q#*:}" ] && export AT=1; UI=musou N=$n timeout 60 $S/lune/bin/lune run tests/sim_$n.luau 1 30 1 village touch new | grep -v "○\|エラー 0" | tail -3; $S/venv/bin/python ../tools/rbx_shot.py /tmp/ui$n.json $S/uibg.png $S/um_$n.png; rm tests/sim_$n.luau) & done; wait
$S/venv/bin/python -c "
from PIL import Image
o=Image.new('RGB',(1688,780)); [o.paste(Image.open(f'$S/um_{n}.png').convert('RGB').resize((844,390)),((i%2)*844,(i//2)*390)) for i,n in enumerate((3,4,5,6))]; o.save('$S/um.png')
i=Image.open('art/rbx/ui/fx_musou.png').convert('RGBA'); o=Image.new('RGB',(1024,1024),(120,130,130)); o.paste(Image.new('RGB',i.size,(10,8,10)),(0,0),i.getchannel('A')); o.save('$S/fxm.png')"
