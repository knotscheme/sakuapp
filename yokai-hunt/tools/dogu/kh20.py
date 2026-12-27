# 送られた画像（斜め）と、同じ向き・同じ大きさで頬の輪郭を比べる
from ks2 import *
u=cv2.imread('/root/.claude/uploads/0490e32e-e176-596a-9828-f0858354a60c/1a76c196-image.png'); k=924/u.shape[1]; u=cv2.resize(u,None,fx=k,fy=k); u=u[720:2000]; o=[u]
# 目尻〜口の高さで大きさを合わせる：目(v=430,z≈813.6)=y520, 口(v=605,z≈776)=y890
q=(890-520)/37.4; h=1280/2/q; 
import sys
for a in (35,42):
    zc=813.6-(640-520)/q; p=view(a,(0,-32,zc),h,(924,1280),False); m=(np.abs(p.astype(int)-200).max(2)>4); L=[np.flatnonzero(r)[0] if r.any() else 923 for r in m]
    um=(np.abs(u.astype(int)-200).max(2)>12); U=[np.flatnonzero(r)[0] if r.any() else 923 for r in um]; d=int(np.median(A(U)[620:1000]-A(L)[620:1000])); c=p.copy()
    for y in range(450,1180): cv2.circle(c,(int(U[y]-d),y),1,(0,0,255),-1)
    print(a,'ずれ',d,[int(U[y]-d-L[y]) for y in range(560,1160,50)]); o.append(c)
cv2.imwrite(S+'/look.jpg',np.hstack(o))
