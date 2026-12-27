import os,sys; sys.path.insert(0,os.environ['S']); import fcn; from fcn import *
from PIL import Image,ImageDraw,ImageFont; import glob
fr=cv2.imread('art/raw/hero_front.jpg'); sb=cv2.imread('art/raw/hero_sideback.jpg'); W,H,k=420,960,1.
def c(im,cx,cy,q): x0=cx-W/2/q; m=np.float32([[q,0,-x0*q],[0,q,-(cy-H/2/q)*q]]); return cv2.warpAffine(im,m,(W,H),flags=cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
sh=[c(fr,384,975-455,1.),c(sb,308,737-455/1.332,1.332)]
f=lambda g:[g(z,455,1.*2,W*2,H*2) for z in (0,-67)]
o,n=[ [cv2.resize(q,(W,H),interpolation=cv2.INTER_AREA) for q in f(g)] for g in (old,new)]
im=np.hstack([sh[0],o[0],n[0],sh[1],o[1],n[1]]); im=np.vstack([np.full((56,im.shape[1],3),28,np.uint8),im])
p=Image.fromarray(im[...,::-1]); d=ImageDraw.Draw(p); ft=[q for q in glob.glob('/usr/share/fonts/**/*',recursive=True)+glob.glob(S+'/**/*.[to]tf',recursive=True) if any(t in q for t in('CJK','ipag','Shippori','NotoSansJP','NotoSerifJP'))]
F=ImageFont.truetype(ft[0],30) if ft else None; print(ft[:2])
for i,t in enumerate(['設定画','今のゲーム','新しいナナシ']*2): d.text((i*W+120,8),t,font=F,fill=(235,235,230))
p.save('art/preview/nanashi_compare.jpg',quality=92)
