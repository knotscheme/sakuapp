import os,numpy as np
S=os.environ['S']
p='tools/body_base.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("def rig():\n    V, F, uv, UV, W0, n0, jf = fit(); W","""def head(V):
    \"\"\"頭を設定画に合わせる：前後を詰め、顎の角を上げて細くし、顎の線をはっきりさせる\"\"\"
    ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); V = V.copy(); x, y, z = V.T; k = ss(z, 750, 782)
    y2 = -15+(y+15)*(1-.13*k); s = np.sign(x); ax = np.abs(x); f = ss(-y2, 14, 24)      # 耳より前
    zj = np.interp(y2, [-72, -58, -40, -28, -18], [768, 770, 775, 780, 786]); d = zj-z      # 今の顎の線からの深さ
    raise_ = np.interp(y2, [-70, -55, -38, -24], [1., 3.5, 8, 9])*f*ss(z, 756, 774)*(1-ss(z, 790, 818)); nar = .11*f*ss(z, 758, 776)*(1-ss(z, 786, 824))
    under = 4.2*f*ss(d, 0, 7)*(1-ss(d, 12, 30))*ss(ax, 8, 22); V[:, 0] = s*np.maximum(ax*(1-nar)-under, 0); V[:, 1] = y2; V[:, 2] = z+raise_; return V


def rig():
    V, F, uv, UV, W0, n0, jf = fit(); V = head(V); W""")
open(p,'w').write(s)
import sys; sys.path.insert(0,'tools'); import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True))
if 'V0' not in b: b['V0']=b['V']
b['V']=B.head(b['V0']); np.savez(S+'/body_rig.npz',**b)
p='tools/nanashi_shape.py'; s=open(p).read()
r("A([49., 61.5, 65.5])","A([49., 54.5, 65.5])",2); r("R0 = A([49., 63.5, 65.5])","R0 = A([49., 56., 65.5])"); r("(62. if np.cos(b) > 0 else 60.5)","(54.5 if np.cos(b) > 0 else 54.)"); r("TIE = A([0, 51., 797.])","TIE = A([0, 44., 797.])")
r("-15-69*np.cos(a)*np.where(np.cos(a) > 0, .92, 1)","-15-61.5*np.cos(a)*np.where(np.cos(a) > 0, .90, 1)"); r("-85.6+13*np.abs(xc/39)**2.6","-79.5+30*np.abs(xc/39)**2.6"); r("(y+15)/69","(y+15)/61")
r("Y = -83-4.5*T+13*np.abs(UU)**2.6*(1-.55*T)","Y = -77.5-3.5*T+30*np.abs(UU)**2.6*(1-.42*T)")
for a,c in (("(0, 55.5, 859)","(0, 48, 859)"),("[(0, 56, 859), (-9, 60","[(0, 48.5, 859), (-9, 52.5"),("[(0, 56, 859), (9, 60","[(0, 48.5, 859), (9, 52.5"),("[(-1, 57, 857)","[(-1, 49.5, 857)"),("[(1, 57, 857)","[(1, 49.5, 857)")): r(a,c)
i=s.index("    for q in ([(0, 48.5, 859)"); j=s.index("\n",i); L=s[i:j]
import re
def sh(m): return f"({m[1]}, {float(m[2])-7.5 if float(m[2])>53 else float(m[2])}, {m[3]})"
s=s[:i]+re.sub(r"\((-?[\d.]+), ([\d.]+), ([\d.]+)\)",sh,L)+s[j:]
r("y0 = -52+27*t; z0","y0 = -47+24*t; z0"); r("y0 = -44+22*t; z0","y0 = -41+20*t; z0"); r("ov = 851-9*t","ov = 844-8*t"); r("y0 = 2+24*t; z0 = 852","y0 = -1+23*t; z0 = 850"); r("y1 = 1+20*t","y1 = 0+18*t")
r("w, .42, None, 'head', 12,","w, .32, None, 'head', 12,"); r("27+rg.uniform(-5, 12), -L]","35+rg.uniform(-6, 14), -L]")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("np.array([.72, 1.0, 1.35, .9])","np.array([.80, 1.0, 1.22, .92])"); r("(Y+54)/8","(Y+49)/8")
open(p,'w').write(s)
