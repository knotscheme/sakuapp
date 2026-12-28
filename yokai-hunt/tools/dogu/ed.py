import re
p='tools/wiki_map.py'; s=open(p).read()
a="    for i, x, y, t, lx, ly in m['pins']:\n"; assert s.count(a)==1
s=s.replace(a,"    for i, x, y, t, lx, ly in [] if game else m['pins']:\n")
a="    for i, x, y, *_ in m['pins']:\n"; assert s.count(a)==1
s=s.replace(a,"    for i, x, y, *_ in [] if game else m['pins']:\n")
a="    u, w = px(*m['start']); tag("; assert s.count(a)==1
s=s.replace(a,"    u, w = px(*m['start']); game or tag(")
open(p,'w').write(s)
p='tools/map_mock.py'; s=open(p).read(); i=s.index('# 一枚目'); s=s[:i]+'''# 一枚目：ボタンの場所。「里へ帰る」は地図の中へ移し、空いた所へ入れる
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
big=W.noise(H,WW,70,r); mid=W.noise(H,WW,26,r); fine=W.noise(H,WW,9,r); d=d+big*.9+mid*.7+fine*.22
a=np.clip((d-7.6)/4.2,0,1); a=a*a*(3-2*a)
# モヤ：濃い墨だけで塗りつぶさず、煙の濃淡を付ける。端へ行くほど薄れて、紙が見える
side=np.minimum(X,WW-X)/WW; core=np.clip((side+ (big*.02+mid*.012) -.13)/.13,0,1); thick=np.clip(.80+.12*mid+.07*big+.04*fine,.55,.97)*(.42+.58*core)
smoke=np.array([20,19,24.])+np.clip(gaussian_filter(big,8)*.6+mid*.7+fine*.25,-1,2.6)[...,None]*np.array([13,13,16.])
rim=np.exp(-((a-.35)/.22)**2)*.22; A=A*(1-rim[...,None])+np.array([64,44,30])*rim[...,None]
A=A*(1-(a*thick)[...,None])+np.clip(smoke,8,90)*(a*thick)[...,None]
u,w=at(*me); glow=np.exp(-(np.hypot(X-u,Y-w)/(9*K))**2)[...,None]; A=A*(.80+.24*glow)+np.array([40,22,4])*glow*.5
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
'''
open(p,'w').write(s)
