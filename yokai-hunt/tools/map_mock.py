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
# 一枚目：ボタンの場所。「里へ帰る」は地図の中へ移し、空いた所へ入れる
im=bg.copy(); q=np.array(im).astype(float); src=q[20:86,1492:1600].copy()
im.paste(im.crop((1290,100,1480,158)).filter(ImageFilter.GaussianBlur(14)),(1290,22)); put(im,band,1384,52,190,64,(12,11,13),.85); icon(im,1346,52,.95)
ImageDraw.Draw(im).text((1374,52),'地図',font=F(24),fill=P,anchor='lm'); im.save(S+'/map_mock_button.png')
# 二枚目：開いた所
m,px,s=W.make('ch1',True); mw=m.width; WW,H=1600,739; k=1060/mw; me=(1.2,-101.5); mate=[('さくら',(-10,-96),(120,190,230)),('けんじ',(-1,-140),(150,206,120))]; cy=-114
# 画面の点 → 地図の点
ox,oy=px(0,cy); ox=WW/2+40-ox*k; oy=H/2-oy*k; at=lambda x,y:(px(x,y)[0]*k+ox,px(x,y)[1]*k+oy); mm=np.zeros((H,WW,3)); r=np.random.default_rng(5)
paper=np.array([206,188,154.])+W.noise(H,WW,70,r)[...,None]*6+W.noise(H,WW,10,r)[...,None]*3+r.standard_normal((H,WW,1))*4
v=m.resize((1060,int(m.height*k)),Image.LANCZOS); pg=Image.fromarray(np.clip(paper,0,255).astype('uint8')); ma=Image.new('L',v.size,255); e=np.minimum(np.arange(1060),1059-np.arange(1060)); ma=Image.fromarray(np.clip(e/150,0,1)[None].repeat(v.height,0).__mul__(255).astype('uint8')); pg.paste(v,(int(ox),int(oy)),ma)
A=np.array(pg).astype(float)
Y,X=np.mgrid[0:H,0:WW]; walk=[(0,y) for y in range(-168,-103,2)]+[(-5,-128),(5,-130),(3,-122),(5,-102),(-4,-107),(6,-108),(1.2,-101.5)]; K=s*k
d=np.min([np.hypot(X-at(*w)[0],Y-at(*w)[1]) for w in walk],0)/K
from scipy.ndimage import map_coordinates
def soft(q): n=gaussian_filter(r.standard_normal((H,WW)),(q*.7,q*1.5)); return n/n.std()
wx,wy=soft(60)*34,soft(60)*26; warp=lambda n: map_coordinates(n,[Y+wy,X+wx],order=1,mode='reflect') # 流れる煙：ゆがめて、筋を作る
big,mid,fine=warp(soft(64)),warp(soft(24)),warp(soft(8)); d=d+big*.9+mid*.7+fine*.22
a=np.clip((d-7.6)/4.2,0,1); a=a*a*(3-2*a)
# モヤ：濃い墨だけで塗りつぶさず、煙の濃淡を付ける。端へ行くほど薄れて、紙が見える
side=np.minimum(X,WW-X)/WW; core=np.clip((side+big*.022+mid*.014-.15)/.10,0,1); core=core*core*(3-2*core)
# モヤの下の道は、先に消しておく（薄い所があっても、先の形は透けない）
hide=np.clip((d-8.6)/2,0,1)[...,None]; A=A*(1-hide)+paper*hide
thick=core*np.clip(.90+.05*mid+.04*big,.74,.98); tone=np.clip(.5+.30*mid+.22*big+.16*fine,0,1.6)[...,None]
smoke=np.array([15,13,14.])+tone**1.6*np.array([40,37,37.])
rim=np.exp(-((a-.3)/.24)**2)*.30*core; A=A*(1-rim[...,None])+np.array([58,40,28])*rim[...,None]
A=A*(1-(a*thick)[...,None])+smoke*(a*thick)[...,None]
u,w=at(*me); glow=np.exp(-(np.hypot(X-u,Y-w)/(9*K))**2)[...,None]; A=A*(.88+.18*glow)+np.array([40,22,4])*glow*.4
ed=np.clip(np.minimum(np.minimum(X,WW-X),np.minimum(Y,H-Y))/90,0,1)[...,None]; A*=.62+.38*ed
im=Image.fromarray(np.clip(A,0,255).astype('uint8')); g=ImageDraw.Draw(im,'RGBA'); I=(34,27,23)
def tag(x,y,t,f=21,c=I): b=g.textbbox((x,y),t,font=F(f),anchor='mm'); g.rounded_rectangle((b[0]-9,b[1]-6,b[2]+9,b[3]+7),4,fill=(238,225,196,238)); g.text((x,y),t,font=F(f),fill=c,anchor='mm')
for i,x,y,t,lx,ly in W.M['ch1']['pins'][:2]: # 着いた所の名
    u,w=at(x,y-3 if i==2 else y); q=at(lx+7,ly-1); g.line((u,w,*q),fill=(*I,210),width=2); tag(q[0]+20,q[1],t.split('（')[0]); g.ellipse((u-15,w-15,u+15,w+15),fill=(168,40,26),outline=(244,232,206),width=2); g.text((u,w),str(i),font=F(19),fill=(250,240,218),anchor='mm')
def who(p,c,t,me=False):
    u,w=at(*p)
    if me:
        for q in range(4): g.ellipse((u-18-q*5,w-18-q*5,u+18+q*5,w+18+q*5),outline=(190,120,20,190-q*44),width=2)
        g.polygon([(u,w-21),(u+14,w+14),(u,w+6),(u-14,w+14)],fill=(236,180,70),outline=(20,16,14))
    else: g.ellipse((u-12,w-12,u+12,w+12),fill=c,outline=(20,16,14),width=3)
    tw=g.textlength(t,font=F(20)); x=u-28-tw if not me and p[0]<0 else u+28; g.rounded_rectangle((x-7,w-15,x+tw+7,w+15),4,fill=(16,14,16,225)); g.text((x,w),t,font=F(20),fill=G if me else c,anchor='lm')
for t,p,c in mate: who(p,c,t)
who(me,G,'あなた',True)
g.text((92,120),'第一章',font=F(24),fill=(150,40,26)); g.text((90,152),'約束',font=F(52),fill=I); g.text((92,224),'霧竹の森',font=F(22),fill=(84,68,54))
def btn(y,t): put(im,band,1454,y,200,68,(14,12,14),.92); ImageDraw.Draw(im).text((1454,y),t,font=F(24),fill=P,anchor='mm')
btn(52,'閉じる'); btn(672,'里へ帰る'); im.save(S+'/map_mock_open.png')
