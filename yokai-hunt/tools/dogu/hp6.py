import re
p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
s=s.replace("k = SZ[i]*.76","k = SZ[i]*TK"); R("SZ = [1.08,","TK = 1.0; SZ = [1.08,")
# 尾の反り：根元は扇の向き、先は上へ
R("def tail_mesh():","""def bend(i, u, v, w):
    \"\"\"尾の絵の (u 伸びる向き, v 反る向き, w 厚み, 尾の寸法) → 立体の点。先ほど上へ反らせる\"\"\"
    r, d, n, t = frame(i); q = np.clip(u/560, 0, 1.15); a = np.radians((26, 24, 24, 30, 30, 34, 34, 30, 30)[i])*q**1.7; L = np.maximum(u, 1e-6); m = np.sin(a/1.7)*L*.62; return r+(u*np.cos(a*.5)-v*np.sin(a))[:, None]*d+(m+v*np.cos(a))[:, None]*n+w[:, None]*t


def tail_mesh():""")
R("P = r+(V[:, :1]-70)*k*d-(V[:, 1:2]-560)*k*n+V[:, 2:]*k*w;","P = bend(i, (V[:, 0]-70)*k, -(V[:, 1]-560)*k, V[:, 2]*k*1.12);")
R("tuple(r+(c[0]-70)*k*d-(c[1]-560)*k*n)","tuple(bend(i, A([(c[0]-70)*k]), A([-(c[1]-560)*k]), A([0.]))[0])")
R("m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); return m, a","m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); y, x = np.mgrid[0:m.shape[0], 0:m.shape[1]]; o = ndi.binary_opening(np.pad(m, 20, mode='edge'), ndi.generate_binary_structure(2, 1), iterations=9)[20:-20, 20:-20]; tip = poly([(560, 520), (590, 440), (640, 405), (676, 405), (676, 445), (640, 480), (600, 520)], k=1)[y0:y1, x0:x1]; m = m & (ndi.binary_dilation(o, iterations=4) | tip); l, n = ndi.label(m); m = l == 1+np.argmax(ndi.sum(m, l, range(1, n+1))); return m, a      # 細かなとげは落とし、大きな炎の流れだけを残す")
i=s.index("    def idle(p):"); j=s.index("    def run(p):",i)
print(s[i:j])
s=s[:i]+"""    def idle(p):      # 完成画の構え：頭を低く、前足を開き、尾を大きく広げてにらむ
        br = sin(2*p); return {'move': (0, -26, -92+3*br), 'Hips': (-3, 0, 0), 'Spine': (5+.8*br, 0, 4), 'Chest': (6-1.*br, 0, 4+1.5*sin(p)), 'Neck': (30+1.5*br, 0, 5+4*sin(p, .2)), 'Head': (-26-br, 3*sin(p, .1), 6+4*sin(p, .3)), 'Jaw': (0, 0, 0), 'fL': (34, 6, 0, 0), 'fR': (-52, -92, 0, 0), 'bL': (22, 74, 0, 0), 'bR': (-26, 30, 0, 0), 'Tail1': (-4, 0, 3*sin(p)), **fan(p, 1, 4.6, 0)}
"""+s[j:]
open(p,'w').write(s)
