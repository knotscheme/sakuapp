# ui.sh 名前 [N] → $S/ui_名前.png
cd /home/user/sakuapp/yokai-hunt/rbx; S=/tmp/claude-0/s/610201669388/scratchpad
UI=$1 N=$2 timeout 60 $S/lune/bin/lune run tests/sim.luau 1 30 1 village touch new | tail -4
[ -f $S/uibg.png ] || $S/venv/bin/python -c "
from PIL import Image
im=Image.open('/root/.claude/uploads/0490e32e-e176-596a-9828-f0858354a60c/bde4c1b3-image.png').convert('RGB'); im.resize((1688,780)).save('$S/uibg.png')"
$S/venv/bin/python ../tools/rbx_shot.py /tmp/ui.json $S/uibg.png $S/ui_$1.png
