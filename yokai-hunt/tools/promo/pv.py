import cv2,numpy as np,subprocess,sys,os
from PIL import Image,ImageDraw,ImageFont
S=os.environ['S']+'/'; R=S+'wiki7/yokai-hunt/'; FT=S+'fonts_dl/x/package/files/yuji-syuku-japanese-400-normal.woff'
W,H,F=1920,1080,30; TRY='try' in sys.argv
r=np.random.default_rng(1); FG=sum(cv2.resize(r.random((3*k,8*k)).astype(np.float32),(W*2//4,H//4),interpolation=cv2.INTER_CUBIC)/k for k in(1,2,4)); FG-=FG.min(); FG/=FG.max()
def text(L): # [(字,大きさ,y)]
    A=Image.new('L',(W,H),0); d=ImageDraw.Draw(A)
    for s,z,y,g in L: d.text((530 if '返事をするな' in s or '名を呼ばれても' in s or '一人でも' in s else W//2,y),s,font=ImageFont.truetype(FT,z),fill=g,anchor='mm')
    a=np.asarray(A).astype(np.float32)/255; return a[...,None],cv2.GaussianBlur((a>.3).astype(np.float32),(0,0),22)[...,None]
kc=cv2.VideoCapture(S+'kyubi_ougi3.mp4'); KY=[]
while 1:
    o,f=kc.read()
    if not o: break
    KY.append(f)
def still(p,z0,z1,cx=.5,cy=.5,fog=0,g=1.):
    im=cv2.imread(p); h,w=im.shape[:2]; im=cv2.resize(im,None,fx=2,fy=2,interpolation=cv2.INTER_LANCZOS4); w2=min(w,h*16/9)*2
    def fn(q,t):
        ww=w2/(z0+(z1-z0)*q); hh=ww*9/16; x=np.clip(cx*w*2-ww/2,0,w*2-ww); y=np.clip(cy*h*2-hh/2,0,h*2-hh)
        a=cv2.warpAffine(im,np.float32([[ww/W,0,x],[0,hh/H,y]]),(W,H),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP).astype(np.float32)/255; a=a**(1/g)
        if fog: m=np.clip(cv2.resize(FG[:,int(t*12):][:,:W//4],(W,H))[...,None]-.4,0,1)*np.linspace(.3,1,H,dtype=np.float32)[:,None,None]*fog; a=a*(1-m)+np.float32([.60,.62,.60])*m
        return a
    return fn
def seq(n,a,b): return lambda q,t: cv2.imread(f'{S}ad/og/{n}/{min(b-1,a+int(t*F+.001)):03d}.jpg').astype(np.float32)/255*1.12
def ky(a): return lambda q,t: cv2.resize(KY[min(len(KY)-1,a+int(t*F+.001))],(W,H),interpolation=cv2.INTER_CUBIC).astype(np.float32)/255*1.1
def end(q,t): return np.clip(cv2.resize(FG[:,int(t*10):][:,:W//4],(W,H))[...,None]-.4,0,1)*np.float32([.25,.25,.22])
RW=R+'art/raw/'
CX=.5
G=[ # 名, 秒, 絵, 字, 入り, 出, 音, 四角く切る時の中心
 ('oni',2.1,still(R+'art/promo/sozai/kyubi_yoko.jpg',1.0,1.10,.5,.4,0,1.15),[('名を呼ばれても、',104,430,255),('返事をするな。',126,610,255)],0,.05,[('stomp',1.,.0),('stomp',1.,.7),('roar_kitsune',.55,1.0),('vo_kata3',1.7,.9)],.68),
 ('tori',4.6,still(RW+'forest_key.jpg',1,1.16,.5,.55,.7),[('霧の中で名を呼ばれ、返事をした者は、',56,850,255),('帰ってこなかった。',56,935,255)],.15,.1,[],.5),
 ('yaku',2.7,seq('yakusoku',20,102),None,0,0,[('cut_heavy',1.,.1),('club',.9,1.75)],.55),
 ('hata',1.25,seq('hataori',66,104),4,0,0,[('roar_tsuchigumo',.8,0),('cut',.8,.1)],.45),
 ('muen',2.1,seq('muen',46,112),4,0,0,[('bones',1.,.05),('slam',.9,1.4)],.6),
 ('hats',1.7,seq('hatsuhi',114,166),4,0,0,[('roar_shishi',.9,.05)],.5),
 ('kyubi',4.9,ky(177),None,0,.1,[('roar_kitsune',1.,.05),('surge',.7,2.0),('fire',.9,3.35),('slam',1.,3.35)],.5),
 ('p2',.7,still(RW+'key_ch2.jpg',1.05,1.13,g=1.2),1,.0,.0,[],.5),
 ('p5',.7,still(RW+'ch5_street.jpg',1.05,1.13),1,0,0,[],.5),
 ('p6',.7,still(RW+'key_ch6.jpg',1.05,1.13,g=1.25),1,0,0,[],.62),
 ('p7',.7,still(RW+'key_ch4.jpg',1.05,1.13,g=1.2),1,0,0,[],.5),
 ('real',1.2,still(S+'icon/スクショ2_斬る.jpg',1.0,1.04),2,0,0,[('cut',.9,.05)],.3),
 ('sato',1.2,still(S+'icon/スクショ1_里.jpg',1.0,1.04),2,0,0,[],.5),
 ('end',4.0,end,[('禍狩',290,350,255),('M A G A G A R I',50,560,225),('Robloxで「禍狩」を検索',84,740,255),('無料で遊べる　スマホ・パソコン対応',46,865,230),('声　VOICEVOX:麒ヶ島宗麟',26,1020,150)],.2,.7,[('bell',1.,.05)],.5)]
CAP={1:[('六つの章、六つの怪異',110,540,255)],2:[('一人でも、四人でも',110,950,255)],4:[('刀ごとに、奥義がある',100,950,255)]}
VERT='v' in sys.argv
VT={'oni':[('名を呼ばれても、',104,170,255),('返事をするな。',128,320,255)],'tori':[('霧の中で名を呼ばれ、',72,180,255),('返事をした者は、帰ってこなかった。',58,300,255)],1:[('六つの章、六つの怪異',92,250,255)],2:[('一人でも、四人でも',100,250,255)],4:[('刀ごとに、奥義がある',92,250,255)],'end':[('禍狩',360,620,255),('M A G A G A R I',58,870,225),('Robloxで',72,1100,255),('「禍狩」を検索',118,1230,255),('無料で遊べる　スマホ・パソコン対応',50,1400,230),('声　VOICEVOX:麒ヶ島宗麟',30,1800,150)]}
CTA=[('Robloxで「禍狩」を検索',74,1660,255)]
if VERT:
    def text(L):
        A=Image.new('L',(1080,1920),0); d=ImageDraw.Draw(A)
        for s,z,y,g in L: d.text((540,y),s,font=ImageFont.truetype(FT,z),fill=g,anchor='mm')
        a=np.asarray(A).astype(np.float32)/255; return a[...,None],cv2.GaussianBlur((a>.3).astype(np.float32),(0,0),22)[...,None]
    CT=text(CTA)
    def vert(a,n,cx):
        if n=='end': return cv2.resize(a[:, 660:1267],(1080,1920))
        x=int(np.clip(cx*W-540,0,W-1080)); q=a[:,x:x+1080]; o=cv2.resize(cv2.GaussianBlur(cv2.resize(a[:,656:1264],(135,240)),(0,0),6),(1080,1920))*.35
        o[420:1500]=q; o=o*(1-CT[1]*.5); return o*(1-CT[0])+np.float32([.86,.92,.94])*CT[0]
tot=sum(g[1] for g in G); t0=0; SH={k:text(VT[k] if VERT else v) for k,v in CAP.items()}; p=None; sheet=[]; fl=[('forest',.45,0),('fue',.4,.8),('battle',.62,6.7)]; O=S+f'ad/pv_{int(VERT)}.mp4'
if not TRY: p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgr24','-s',('1080x1920' if VERT else f'{W}x{H}'),'-r',str(F),'-i','-','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p',O],stdin=subprocess.PIPE)
C=np.float32([.86,.92,.94]); V=1-.32*np.clip(np.hypot(*np.meshgrid(np.linspace(-1,1,W),np.linspace(-1,1,H)))-.65,0,1)[...,None].astype(np.float32)
for i,(n,du,fn,tx,fi,fo,sd,cx) in enumerate(G):
    N=round(du*F); own=isinstance(tx,list); T=text(VT[n] if VERT else tx) if own else SH.get(tx)
    for s,v,d in sd: fl.append((s,v,t0+d))
    for k in ([N//3,int(N*.8)] if TRY else range(N)):
        t=k/F; a=fn(k/N,t)
        if n!='end': a=a*V
        if VERT: a=vert(a,n,cx)
        if T is not None:
            c=min(1,max(0,(t-.0)/.12 if n=='oni' else (t-.15)/.35)) if own else 1.; a=a*(1-T[1]*(.75 if own else .6)*c); a=a*(1-T[0]*c)+C*T[0]*c
        a=a*(min(1,t/fi if fi else 1)*min(1,(du-t)/fo if fo else 1))
        if not fi and k<3 and n[0]!='p' or n=='yaku' and k<4: a=a+(3-min(k,3))*.16
        a=(np.clip(a,0,1)*255).astype(np.uint8)
        if TRY: sheet.append(cv2.resize(a,(225,400) if VERT else (400,225),interpolation=cv2.INTER_AREA))
        else: p.stdin.write(a.tobytes())
    t0+=N/F
print('長さ',t0); NC=9 if VERT else 5
if TRY: sheet+= [sheet[0]*0]*(-len(sheet)%NC); cv2.imwrite(S+'ic.jpg',np.vstack([np.hstack(sheet[j:j+NC]) for j in range(0,len(sheet),NC)]))
else:
    p.stdin.close(); p.wait(); inp=[]; 
    for n,v,d in fl: inp+=(['-stream_loop','2'] if n=='forest' else [])+['-i',R+f'art/rbx/snd/{n}.ogg']
    fc=';'.join(f'[{i}]aresample=48000,aformat=channel_layouts=stereo,volume={v},adelay={int(d*1000)}:all=1[a{i}]' for i,(n,v,d) in enumerate(fl))+';'+''.join(f'[a{i}]' for i in range(len(fl)))+f'amix={len(fl)}:normalize=0,alimiter=limit=.89:level=0,afade=t=out:st={t0-1.4}:d=1.4[o]'
    subprocess.run(['ffmpeg','-v','error','-y']+inp+['-i',O,'-filter_complex',fc,'-map',f'{len(fl)}:v','-map','[o]','-c:v','copy','-c:a','aac','-b:a','192k','-t',str(t0),'-movflags','+faststart',S+'ad/紹介動画_'+('縦' if VERT else '横')+'.mp4'],check=True)
