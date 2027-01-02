S=/tmp/claude-0/s/610201669388/scratchpad; cd /home/user/sakuapp/yokai-hunt/rbx
STUB=1 bash $S/shots.sh c1=chart:1:4 c3=chart:3:7 c6=chart:6:5 c4=chart:4:x 2>&1 | tail -5; grep -a 'エラー\|index' $S/r/ui_c[1346].log | cut -c1-300 | head
$S/venv/bin/python -c "
from PIL import Image
a=[Image.open('$S/h/ui_c%d.png'%n).convert('RGB') for n in (1,3,6,4)]; w,h=a[0].size; o=Image.new('RGB',(w*2,h*2)); [o.paste(x,(i%2*w,i//2*h)) for i,x in enumerate(a)]; o.save('$S/k.png')"
