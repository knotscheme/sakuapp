import cv2,numpy as np,subprocess,sys
from PIL import Image,ImageDraw,ImageFont
S=__import__('os').environ['S']+'/'; R=S+'wiki7/yokai-hunt/'; FT=S+'fonts_dl/x/package/files/yuji-syuku-japanese-400-normal.woff'
W,H,F=1920,1080,30
C=[('op1',5.0,'国を守ってきた、五つの石が、砕けた。','kata1',.3,(480,384)),('c1',4.7,'霧が、村を一つずつ、呑んでいく。','kata2',.3,(480,384)),('op2',6.3,'霧の中で名を呼ばれ、返事をした者は、\n帰ってこなかった。','kata3',.3,(480,400)),('op3',5.0,'これは、名を失くした者の、話である。','kata4',.3,(470,390)),(None,3.6,None,None,0,None)]
rg=np.random.default_rng(3)
def fog(seed):
    r=np.random.default_rng(seed); a=sum(cv2.resize(r.random((3*k,8*k)).astype(np.float32),(W*2//4,H//4),interpolation=cv2.INTER_CUBIC)/k for k in(1,2,4)); a-=a.min(); return a/a.max()
FG=fog(1)
def text(s,size,y,sp=1.45):
    L=Image.new('L',(W,H),0); d=ImageDraw.Draw(L); f=ImageFont.truetype(FT,size)
    for i,l in enumerate(s.split('\n')): d.text((W//2,y+i*size*sp),l,font=f,fill=255,anchor='mm')
    return np.asarray(L).astype(np.float32)[...,None]/255
tot=sum(c[1] for c in C); TRY=len(sys.argv)>1
if not TRY: p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(F),'-i','-','-c:v','libx264','-preset','veryfast','-crf','18','-pix_fmt','yuv420p',S+'ad/op_v.mp4'],stdin=subprocess.PIPE)
sheet=[]; t0=0
for k,(n,du,cap,vo,vd,ce) in enumerate(C):
    N=round(du*F)
    if n: im=cv2.imread(f'{R}art/rbx/ui/tale_{n}.png')[...,::-1]; im=cv2.resize(im,None,fx=3,fy=3,interpolation=cv2.INTER_LANCZOS4); T=text(cap,54,920 if '\n' in cap else 960); SH=cv2.GaussianBlur(T[...,0],(0,0),14)[...,None]
    else:
        T=text('禍狩',300,470); T2=text('M A G A G A R I',56,730)
        T=np.maximum(T,T2*.85)
    for i in ([N//2] if TRY else range(N)):
        q=i/N; t=i/F
        if n:
            w=760*(1-.10*q); h=w*9/16; x=ce[0]-w/2+(k%2*2-1)*14*(q-.5); y=ce[1]-h/2
            M=np.array([[w*3/W,0,x*3],[0,h*3/H,y*3]],np.float32); a=cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_LINEAR|cv2.WARP_INVERSE_MAP).astype(np.float32)/255
            a=a*.86; g=FG[:,int((t0+t)*9):][:,:W//4]; g=cv2.resize(g,(W,H))[...,None]; yy=np.linspace(0,1,H,dtype=np.float32)[:,None,None]
            m=np.clip(g-.35,0,1)*(.25+.75*yy)*.75; a=a*(1-m)+np.array([.62,.65,.64],np.float32)*m
            a=a*(1-.45*np.clip(yy-.65,0,1)/.35*1.0); c=min(1,max(0,(t-.35)/.5))*min(1,(du-t)/.4); a=a*(1-SH*.75*c); a=a*(1-T*c)+np.array([.93,.91,.86],np.float32)*T*c
            fa=min(1,t/.5,(du-t)/.4)
        else: a=np.zeros((H,W,3),np.float32); g=cv2.resize(FG[:,int((t0+t)*9):][:,:W//4],(W,H))[...,None]; a+=np.clip(g-.4,0,1)*np.array([.22,.25,.25],np.float32); c=min(1,max(0,(t-.15)/.35)); a=a*(1-T*c)+np.array([.92,.9,.85],np.float32)*T*c; fa=min(1,t/.2,(du-t)/.8)
        a=(np.clip(a*max(0,fa),0,1)*255).astype(np.uint8)
        if TRY: sheet.append(cv2.resize(a,(640,360),interpolation=cv2.INTER_AREA))
        else: p.stdin.write(a.tobytes())
    t0+=du
if TRY: sheet.append(sheet[0]*0); cv2.imwrite(S+'ic.jpg',np.vstack([np.hstack(sheet[:3]),np.hstack(sheet[3:6])])[...,::-1])
else:
    p.stdin.close(); p.wait(); A=R+'art/rbx/snd/'; t=0; inp=[]; fl=[]
    for n,g,d in [('forest',.5,0),('fue',.4,1000)]: fl.append((n,g,d))
    for (n,du,cap,vo,vd,ce) in C:
        if vo: fl.append(('vo_'+vo,1.5,int((t+vd)*1000)))
        if not n: fl+= [('bell',.9,int((t+.1)*1000))]
        t+=du
    for n,g,d in fl: inp+=(['-stream_loop','-1'] if n=='forest' else [])+['-i',A+n+'.ogg']
    fc=';'.join(f'[{i}]volume={g},adelay={d}:all=1[a{i}]' for i,(n,g,d) in enumerate(fl))+';'+''.join(f'[a{i}]' for i in range(len(fl)))+f'amix={len(fl)}:normalize=0,alimiter=limit=.9,afade=t=out:st={tot-1.2}:d=1.2[o]'
    subprocess.run(['ffmpeg','-v','error','-y']+inp+['-i',S+'ad/op_v.mp4','-filter_complex',fc,'-map',f'{len(fl)}:v','-map','[o]','-c:v','copy','-c:a','aac','-b:a','192k','-t',str(tot),'-movflags','+faststart',S+'ad/冒頭映像.mp4'],check=True)
