import os,numpy as np,sys,re
S=os.environ['S']
p='tools/body_base.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("[1., 3.5, 8, 9])*f*ss(z, 756, 774)*(1-ss(z, 790, 818))","[9., 12, 16.5, 14])*f*ss(z, 752, 774)*(1-ss(z, 786, 842))")
r("on = w[:, 0] > 0;","q = q+w*A([0, 3., 11.]); on = w[:, 0] > 0;")
r("q[:, 1:]][on]; return V      # 耳","q[:, 1:]][on]; V[:, 1] -= 9.5*k; return V      # 耳。頭は首より前に出る")
open(p,'w').write(s)
sys.path.insert(0,'tools'); import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True)); b['V']=B.head(b['V0']); np.savez(S+'/body_rig.npz',**b)
V=b['V']; k=(np.abs(V[:,0])>41)&(V[:,2]>800)&(V[:,2]<870); print('耳',V[k].min(0),V[k].max(0))
p='tools/nanashi_shape.py'; s=open(p).read()
s=s.replace("A([0, -15, 838.])","A([0, -26, 838.])"); r("A([49., 54.5, 65.5])","A([49., 57., 67.5])",2); r("R0 = A([49., 56., 65.5])","R0 = A([49., 58.5, 67.5])"); r("(54.5 if np.cos(b) > 0 else 54.)","57.")
r("TIE = A([0, 44., 797.]); TD = nz(A([0, .80, -.60])); TU = A([0, .60, .80])","TIE = A([0, 32., 798.]); TD = nz(A([0, .90, -.436])); TU = A([0, .436, .90])")
r("TIE+A([0, 21, -26])","TIE+A([0, 27, -20])"); r("TIE+A([0, 26, -L*.62])","TIE+A([0, 40, -L*.56])"); r("35+rg.uniform(-6, 14), -L]","48+rg.uniform(-10, 18), -L*.97]")
r("[1.0, 1.03, 1.18, 1.42, 1.54, 1.50, 1.45, 1.72, 2.02, 2.20]","[1.0, 1.03, 1.18, 1.40, 1.44, 1.38, 1.36, 1.62, 2.00, 2.20]"); r("1.36 if 1.3 < k < 1.9 else 9","1.30 if 1.3 < k < 1.85 else 9")
r("-15-61.5*np.cos(a)*np.where(np.cos(a) > 0, .90, 1)","-26-62*np.cos(a)*np.where(np.cos(a) > 0, .90, 1)"); r("-79.5+30*np.abs(xc/39)**2.6","-88.5+33*np.abs(xc/39)**2.6"); r("z = 857+1.5*(y+15)/61","z = 856.5+14*(y+88)/124")
r("Y = -77.5-3.5*T+30*np.abs(UU)**2.6*(1-.42*T)","Y = -86.5-2.5*T+33*np.abs(UU)**2.6*(1-.30*T)"); r("Z = 868.8+1.0*np.sin(X*.09+1)*top-T*(122.8+","Z = 866+5.*np.abs(UU)**2*(1-T)+1.0*np.sin(X*.09+1)*top-T*(120+")
i=s.index("    V, F, U = lathe([(.1, -4.5)"); j=s.index("\n\n",i); L=s[i:j]
def sh(m):
    y,z=float(m[2]),float(m[3])
    return f"({m[1]}, {y-11:g}, {z+13:g})" if z>800 else m[0]
s=s[:i]+re.sub(r"\((-?[\d.]+), ([\d.]+), ([\d.]+)\)",sh,L)+s[j:]
r("y0 = -47+24*t; z0 = 868-6*t","y0 = -57+24*t; z0 = 872-6*t"); r("y1 = -39+11*t","y1 = -45+14*t"); r("zb = (800-10","zb = (802-10")
r("y0 = -41+20*t; z0 = 872-8*t","y0 = -50+20*t; z0 = 879-8*t"); r("ov = 844-8*t+rg.uniform(-1.5, 1.5); en = 822-26*t","ov = 854-9*t+rg.uniform(-1.5, 1.5); en = 826-26*t")
r("(-29+7*t, ov+9), (-13+7*t, ov+1), (3+7*t, ov-7), (13+7*t, (ov+en)/2-4), (17+6*t+","(-39+7*t, ov+9), (-24+7*t, ov+1), (-9+7*t, ov-6), (0+8*t, (ov+en)/2-4), (4+8*t+")
r("y0 = -1+23*t; z0 = 850","y0 = -10+27*t; z0 = 856"); r("y1 = 0+18*t","y1 = -8+24*t")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("(Y+49)/8, 0, 1)*np.clip((-23-Y)/4","(Y+59)/8, 0, 1)*np.clip((-30-Y)/4"); r("(-Y-46)/7","(-Y-54)/7"); r("(Z-840)/5, 0, 1)*np.clip((Y+50)/8, 0, 1)*((X < 40.5) | (Z > 846))","(Z-849)/5, 0, 1)*np.clip((Y+60)/8, 0, 1)*((X < 40.5) | (Z > 856))")
open(p,'w').write(s)
