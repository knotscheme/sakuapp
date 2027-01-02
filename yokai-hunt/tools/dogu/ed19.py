import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/client/Hud.luau',("		Hud.pad[name] = q\n","		Hud.pad[name] = q\n		if name == \"jump\" then o.Visible = false end -- 置き場所が決まるまで出さない\n"))
import cv2,numpy as np
from PIL import Image,ImageDraw,ImageFont
S=os.environ['S']; f=ImageFont.truetype('/usr/share/fonts/opentype/ipafont-gothic/ipagp.ttf',44)
for n,t in (('a','A案（狩り）「避」の左上'),('b','B案（狩り）「避」の左'),('c','村：「避」と同じ所')):
    i=Image.open(f'{S}/h/{n}.png').convert('RGB'); d=ImageDraw.Draw(i); d.rectangle((20,690,20+d.textlength(t,font=f)+40,764),fill=(15,15,18)); d.text((40,704),t,font=f,fill=(240,214,140)); i.save(f'{S}/h/{n}L.png')
cv2.imwrite(S+'/ジャンプ配置案.jpg',np.vstack([cv2.imread(f'{S}/h/{n}L.png') for n in 'abc']))
