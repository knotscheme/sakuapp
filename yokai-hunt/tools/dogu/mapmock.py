import sys,glob,math,numpy as np
S='/tmp/claude-0/s/610201669388/scratchpad'; sys.path.insert(0,'tools'); sys.argv=['x',S+'/maps.json',S+'/fonts_dl/x/package/files/shippori-mincho-japanese-700-normal.woff']
import wiki_map as W; from PIL import Image,ImageDraw,ImageFont,ImageFilter; from scipy.ndimage import gaussian_filter
F=lambda s: ImageFont.truetype(W.FONT,s); G=(214,172,96); P=(232,226,212)
D=glob.glob(S+'/claude-0/a/*/scratchpad/artifact-files/cb8efa80*')[0]; bg=Image.open(D+'/3a9edf30572b6efef4a4d7c1037ac9bf.jpg').convert('RGB')
U=Image.open('art/rbx/ui/ui.png').convert('RGBA'); band,disc,enso=[U.crop((x,y,x+w,y+h)) for x,y,w,h in ((0,400,1024,192),(0,0,384,384),(384,0,384,384))]
def put(im,src,x,y,w,h,c,a):
    q=src.resize((w,h),Image.LANCZOS); al=q.split()[3].point(lambda v:int(v*a)); im.paste(Image.new('RGB',(w,h),c),(int(x-w/2),int(y-h/2)),al)
def icon(im,x,y,k): # 巻いた絵図
    g=ImageDraw.Draw(im,'RGBA'); z=k
    g.polygon([(x-17*z,y-13*z),(x-6*z,y-17*z),(x+6*z,y-12*z),(x+17*z,y-16*z),(x+17*z,y+13*z),(x+6*z,y+17*z),(x-6*z,y+12*z),(x-17*z,y+16*z)],fill=(222,206,172))
    for a in (-6,6): g.line((x+a*z,y+(-17 if a<0 else -12)*z,x+a*z,y+(12 if a<0 else 17)*z),fill=(120,100,74),width=max(1,int(1.5*z)))
    pts=[(x-12*z,y+9*z),(x-8*z,y+2*z),(x-1*z,y+3*z),(x+3*z,y-4*z),(x+10*z,y-5*z)]; g.line(pts,fill=(40,32,28),width=max(2,int(2.2*z)),joint='curve'); g.ellipse((x+7*z,y-9*z,x+14*z,y-2*z),fill=(172,40,30))
# 一枚目：ボタンの場所
im=bg.copy(); bx,by=1262,72; put(im,disc,bx,by,104,104,(12,11,13),.62); put(im,enso,bx,by,110,110,P,.85); icon(im,bx,by-8,1.15)
ImageDraw.Draw(im).text((bx,by+27),'地図',font=F(19),fill=P,anchor='mm'); im.save(S+'/map_mock_button.png')
# 二枚目：開いた所
m,px,s=W.make('ch1',True); mw=m.width; H=739; k=980/mw; me=(1.2,-101.5); mate=[('さくら',(-7.5,-98.6),(110,176,214)),('けんじ',(1.0,-131),(150,196,120))]
Y,X=np.mgrid[0:m.height:4,0:mw:4]; walk=[(0,y) for y in range(-165,-103,2)]+[(-4,-127),(4,-130),(3,-124),(3.5,-102),(-2,-108),(1.2,-101.5),(6,-104)]
d=np.min([np.hypot(X-px(*w)[0],Y-px(*w)[1]) for w in walk],0)/s; r=np.random.default_rng(3); n=W.noise(d.shape[0],d.shape[1],14,r)*.8+W.noise(d.shape[0],d.shape[1],5,r)*.3
a=np.clip((d+n-6.2)/2.6,0,1); a=a*a*(3-2*a); a=np.array(Image.fromarray((a*255).astype('uint8')).resize(m.size,Image.BICUBIC))/255.
fog=np.array([13,12,14])+np.clip(W.noise(m.height,mw,60,r),-1.5,2.5)[...,None]*4; A=np.array(m).astype(float); A=A*(1-a[...,None]*.985)+fog*a[...,None]*.985
m=Image.fromarray(np.clip(A,0,255).astype('uint8')); g=ImageDraw.Draw(m,'RGBA'); z=mw/980
def who(p,c,t,me=False):
    u,w=px(*p); R=11*z
    if me:
        for q in range(4): g.ellipse((u-(17+q*4)*z,w-(17+q*4)*z,u+(17+q*4)*z,w+(17+q*4)*z),outline=(*G,160-q*38),width=int(2*z))
        g.polygon([(u,w-19*z),(u+12*z,w+12*z),(u,w+5*z),(u-12*z,w+12*z)],fill=G,outline=(20,16,14))
    else: g.ellipse((u-R,w-R,u+R,w+R),fill=c,outline=(20,16,14),width=int(2.5*z))
    f=F(int(18*z)); tw=g.textlength(t,font=f); tx=u+24*z; g.rounded_rectangle((tx-6*z,w-14*z,tx+tw+6*z,w+14*z),4*z,fill=(14,12,14,215)); g.text((tx,w),t,font=f,fill=G if me else c,anchor='lm')
for t,p,c in mate: who(p,c,t)
who(me,G,'あなた',True)
cy=px(0,-116)[1]*k; mm=m.resize((980,int(m.height*k)),Image.LANCZOS); view=mm.crop((0,int(cy-H/2),980,int(cy+H/2)+1))
im=Image.blend(bg.filter(ImageFilter.GaussianBlur(6)),Image.new('RGB',bg.size,(7,8,9)),.88); e=np.minimum(np.arange(980),979-np.arange(980)); ma=np.clip(e/46,0,1)[None].repeat(view.height,0); im.paste(view,(330,0),Image.fromarray((ma*255).astype('uint8')))
g=ImageDraw.Draw(im); g.text((92,150),'第一章',font=F(24),fill=G); g.text((90,184),'約束',font=F(52),fill=P); g.text((92,256),'霧竹の森',font=F(22),fill=(150,142,128))
put(im,band,1440,48,190,64,(12,11,13),.9); g.text((1440,48),'閉じる',font=F(24),fill=P,anchor='mm')
g.polygon([(108,610),(120,640),(108,633),(96,640)],fill=G); g.text((136,626),'あなた',font=F(20),fill=P,anchor='lm'); g.ellipse((98,662,118,682),fill=(110,176,214)); g.text((136,672),'仲間',font=F(20),fill=P,anchor='lm')
im.save(S+'/map_mock_open.png')
