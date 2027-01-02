import os,numpy as np,sys
S=os.environ['S']
p='tools/body_base.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("def head(V):","def head(V, F):")
r("V = fit(); V = head(V);","V = fit(); V = head(V);",0)
r("V = head(V); W","V = head(V, F); W")
i=s.index("    w = (ss(ax, 37.6, 40.5)"); j=s.index("\n\n",i)
s=s[:i]+"""    # 耳：外へ出た所を種にして、奥のくぼみまで網目づたいに広げ、耳ごと一つの塊として動かす（中が裂けない）
    n = len(ax); w = ((ax > 40.3) & (z > 794) & (z < 848) & (y > -34) & (y < 6)).astype(float); q4 = F[(np.abs(V[F].mean(1)-[0, -15, 820]) < [70, 45, 50]).all(1)]; E = np.concatenate([q4[:, [i, (i+1) % 4]] for i in range(4)]); E = np.r_[E, E[:, ::-1]]
    for _ in range(3): m = w.copy(); np.maximum.at(m, E[:, 0], w[E[:, 1]]); w = m
    cnt = np.maximum(np.bincount(E[:, 0], minlength=n), 1); core = w > .5
    for _ in range(9): w = np.where(core, 1, np.maximum(w, 0)*.35+.65*np.bincount(E[:, 0], w[E[:, 1]], n)/cnt)
    c = A([39., -17., 819.]); q = (np.c_[ax, y2, z]-c)*A([1.10, 1.30, 1.18])+c+A([0, 2., 11.]); q = np.c_[s*q[:, 0], q[:, 1:]]; V = V*(1-w[:, None])+q*w[:, None]; V[:, 1] -= 9.5*k; return V      # 頭は首より前に出る"""+s[j:]
open(p,'w').write(s)
sys.path.insert(0,'tools'); import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True)); b['V']=B.head(b['V0'],b['F']); np.savez(S+'/body_rig.npz',**b)
V=b['V']; k=(np.abs(V[:,0])>41)&(V[:,2]>800)&(V[:,2]<870); print('耳',V[k].min(0),V[k].max(0))
p='tools/nanashi_shape.py'; s=open(p).read()
r("ov = 854-9*t+rg.uniform(-1.5, 1.5); en","ov = 856-5*t+rg.uniform(-1.5, 1.5); en")
r("(-24+7*t, ov+1), (-9+7*t, ov-6), (0+8*t, (ov+en)/2-4), (4+8*t+","(-25+7*t, ov+4), (-9+7*t, ov-1), (1+8*t, (ov+en)/2-1), (5+8*t+")
r("rg.uniform(.02, .085) if cut","rg.uniform(.0, .028) if cut"); r("rg.uniform(.03, .14), wv","rg.uniform(.02, .07), wv")
r("l = rg.uniform(12, 30); lock([p0, p0+t*l*.5+o*3, p0+t*l+o*6-A([0, 0, 2])]","l = rg.uniform(12, 20); lock([p0, p0+t*l*.5+o*1.5, p0+t*l+o*1.-A([0, 0, 2])]")
r("[1, .5, .15, 0, 0, 0, 0, 0, 0]","[1, .4, .06, 0, 0, 0, 0, 0, 0]")
r("[.975, .5+.5*r1, r1, r1*.995, .985])+puff","[.975, .5+.5*r1, r1, r1*.995, .985])+puff+.12*np.interp(t, [0, .05, .12, .22, .42], [0, .65, 1, .7, 0])*np.exp(-(lm/.95)**4)")
for a,c in (("(0, 45, 750), (32, 36, 755), (53, 8, 753)","(0, 42, 758), (32, 34, 762), (53, 7, 757)"),("(0, 33, 771), (24, 25, 773), (38, 2, 769), (41, -22, 758)","(0, 27, 783), (24, 20, 784), (37, 0, 777), (41, -22, 761)"),
 ("(0, 45, 750), (-32, 36, 755), (-53, 8, 753)","(0, 42, 758), (-32, 34, 762), (-53, 7, 757)"),("(0, 33, 771), (-24, 25, 773), (-38, 2, 769), (-41, -22, 758)","(0, 27, 783), (-24, 20, 784), (-37, 0, 777), (-41, -22, 761)"),
 ("(0, 34, 768), (25, 26, 769), (39, 2, 763)","(0, 28, 780), (25, 21, 781), (38, 0, 772)"),("(0, 27, 776), (20, 20, 777), (31, 0, 772)","(0, 21, 788), (20, 14, 788), (31, -3, 781)")): r(a,c)
r("L = rg.uniform(78, 98) if lay < 2 else rg.uniform(60, 108)","L = rg.uniform(66, 88) if lay < 2 else rg.uniform(54, 96)")
open(p,'w').write(s)
