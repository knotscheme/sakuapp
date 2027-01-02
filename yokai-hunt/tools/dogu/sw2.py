from PIL import Image,ImageDraw,ImageFont
import os
F='/tmp/claude-0/s/610201669388/scratchpad/fonts_dl/x/package/files/'
f=[x for x in os.listdir(F) if 'yuji' in x and x.endswith('.woff')][0]; ft=ImageFont.truetype(F+f,54)
r=Image.new('RGB',(2000,1080),(26,23,22)); d=ImageDraw.Draw(r)
for i,(n,j) in enumerate(zip('mumei shiranagashi uemura honeshigure tsujikaze yakusoku'.split(),'無銘 白流し 飢村 骨時雨 辻風 約束'.split())):
    a=Image.open('/home/user/sakuapp/yokai-hunt/art/rbx/ui/sword_%s.png'%n); x,y=i%2*1000,i//2*360; r.paste(a,(x,y+70),a); d.text((x+40,y+14),j,font=ft,fill=(226,214,190))
r.save('/home/user/sakuapp/yokai-hunt/art/preview/swords.jpg',quality=90)
