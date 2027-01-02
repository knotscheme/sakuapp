import os,numpy as np,sys
S=os.environ['S']
p='tools/body_base.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("V[:, 2] = z+raise_; return V","""V[:, 2] = z+raise_
    w = (ss(ax, 37.6, 40.5)*ss(z, 794, 800)*(1-ss(z, 846, 852))*ss(y2, -30, -26)*(1-ss(y2, 2, 6)))[:, None]; c = A([39., -19., 819.]); q = np.c_[ax, V[:, 1], V[:, 2]]; q = q+w*((q-c)*(A([1.12, 1.36, 1.20])-1)); on = w[:, 0] > 0; V[on] = np.c_[s*q[:, 0], q[:, 1:]][on]; return V      # 耳""")
open(p,'w').write(s)
sys.path.insert(0,'tools'); import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True)); b['V']=B.head(b['V0']); np.savez(S+'/body_rig.npz',**b)
V=b['V']; k=(np.abs(V[:,0])>41)&(V[:,2]>790)&(V[:,2]<860); print('耳',V[k].min(0),V[k].max(0))
p='tools/nanashi_shape.py'; s=open(p).read()
r("Z = 871.5+1.0","Z = 868.8+1.0"); r("*top-T*(125.5+","*top-T*(122.8+")
r("(-24+6*t, (z0+ov)/2+2), (-10+6*t, ov)","(-29+7*t, ov+9), (-13+7*t, ov+1)"); r("(5+7*t, ov-9), (13","(3+7*t, ov-7), (13")
r("h = 1.045+rg.uniform(-.014, .022)","h = 1.045+rg.uniform(-.010, .012)"); r("for i in range(22):      # 輪郭","for i in range(16):      # 輪郭"); r("for _ in range(34):      # はね毛","for _ in range(14):      # はね毛")
r("(3., 2.2, 1.6, 1.2, .9, .7, .6)[i]","(2.5, 1.9, 1.4, 1.1, .8, .65, .55)[i]")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("[0, 0, 1]*(16*np.clip((575-q[:, 2:])/37, 0, 1)) if v == 'left' and p['name'].startswith('uchisode') else q)","[0, 0, 1]*(16*np.clip((575-q[:, 2:])/37, 0, 1)) if v == 'left' and p['name'].startswith('uchisode') else q-[0, 0, 1]*np.maximum(q[:, 2:]-849, 0)*1.7 if p['name'] == 'cloth' else q)")
r("k = np.maximum(k, np.clip((Z-840)/5","fc = np.clip((-Y-46)/7, 0, 1)*np.clip((Z-764)/8, 0, 1)*np.clip((868-Z)/10, 0, 1); c = c*(1-.93*fc)[:, None]      # 布の奥：影だけ。顔は描かない\n    k = np.maximum(k, np.clip((Z-840)/5")
open(p,'w').write(s)
