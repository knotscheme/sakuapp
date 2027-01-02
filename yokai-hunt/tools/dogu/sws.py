
from PIL import Image, ImageDraw, ImageFont
S='/tmp/claude-0/s/610201669388/scratchpad'; F=S+'/fonts_dl/x/package/files'
N=[('shiranagashi','白流し','形代'),('uemura','飢村','餓鬼'),('honeshigure','骨時雨','唐傘'),('tsujikaze','辻風','鎌鼬'),('yakusoku','約束','赤鬼')]
f=ImageFont.truetype(F+'/yuji-syuku-japanese-400-normal.woff',64); g=ImageFont.truetype(F+'/shippori-mincho-japanese-700-normal.woff',26)
r=Image.new('RGB',(1800,2150),(30,31,31)); D=ImageDraw.Draw(r)
for i,(n,a,b) in enumerate(N):
    y=i*430; m=Image.open(f'art/rbx/ui/sword_{n}.png').convert('RGBA').resize((1150,460),Image.LANCZOS); r.paste(m,(130,y-15),m)
    z=Image.open(f'{S}/sw_{n}_z.png').convert('RGBA').resize((520,416),Image.LANCZOS); r.paste(z,(1270,y+8),z)
    for k,c in enumerate(a): D.text((70,y+80+k*74),c,font=f,fill=(228,222,206),anchor='mm')
    D.text((70,y+80+len(a)*74),b,font=g,fill=(176,60,44),anchor='mm'); D.line((30,y+429,1770,y+429),fill=(58,58,56),width=1)
r.save('art/preview/swords.jpg',quality=93)