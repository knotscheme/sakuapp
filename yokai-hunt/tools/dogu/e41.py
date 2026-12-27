import os,numpy as np,sys
S=os.environ['S']
def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(a,s.count(a)); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/body_base.py',[("for _ in range(9): w =","for _ in range(22): w =")])
sys.path.insert(0,'tools'); import body_base as B
b=dict(np.load(S+'/body_rig.npz',allow_pickle=True)); b['V']=B.head(b['V0'],b['F']); np.savez(S+'/body_rig.npz',**b)
ed('tools/nanashi_shape.py',[
("(0, 42, 758), (32, 34, 762), (53, 7, 757)","(0, 45.5, 751), (32, 36.5, 756), (53, 8, 754)"),
("(0, 42, 758), (-32, 34, 762), (-53, 7, 757)","(0, 45.5, 751), (-32, 36.5, 756), (-53, 8, 754)"),
("y0 = -57+24*t; z0 = 872-6*t","y0 = -58+21*t; z0 = 872-6*t"),("y1 = -45+14*t","y1 = -48+11.5*t"),
("np.concatenate([np.linspace(1.45, 2.95, nb), -np.linspace(1.45, 2.95, nb)])","np.concatenate([np.linspace(1.84, 2.95, nb), -np.linspace(1.84, 2.95, nb)])"),
("    for _ in range(14):      # はね毛","    for _ in range(0):      # はね毛"),
])
ed('tools/nanashi_make.py',[
("if p['name'] != 'cloth' else (np.abs(pos[:, 0]) < 14)*(pos[:, 2] < 848) | (ndi.map_coordinates(ndi.minimum_filter(im.mean(2), 13), [ys, xs], order=0, mode='nearest') > 128)",
 "if p['name'] != 'cloth' else np.maximum((np.abs(pos[:, 0]) < 14)*(pos[:, 2] < 848) | (pos[:, 2] < 786), ndi.map_coordinates(ndi.gaussian_filter((ndi.minimum_filter(im.mean(2), 17) > 128).astype(np.float32), 5), [ys, xs], order=1, mode='nearest')**2); lk = lk*((ndi.map_coordinates(ndi.minimum_filter(im.mean(2), 15), [ys, xs], order=0, mode='nearest') > 118)*(pos[:, 2] < 772+pos[:, 1]*.2) | (pos[:, 2] < 735) | (pos[:, 1] < -24)) if mt == 'cloth' and p['name'] != 'cloth' else lk"),
])
