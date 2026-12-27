import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
# 真ん中の線は、横の絵の輪郭（黒い線の内側）に合わせる
r("def tris(X):",'''def profile():
    """横の絵の、額からあごまでの輪郭：高さ py → 横の px"""
    im = cv2.imread(f'{ROOT}/art/raw/kaihatsu_face_ref.png').astype(int); o = []
    for v in range(330, 731, 8):
        row = im[v, 690:1000]; i = np.flatnonzero((row.min(1) < 170) | (np.ptp(row, axis=1) > 45)); o.append((v, 690+i[0]+2))
    return A(o, float)


def tris(X):''')
r("(57, 525, 817), (90, 560, 838)","(48, 512, 806), (63, 520, 821), (28, 470, 776), (30, 520, 785), (90, 560, 838)")
i=s.index("K += [(0, float(fz(v)), 0) for v in (130"); j=s.index("K += [(x, float(fz(v)), 0) for x in (48, 60)")
s=s[:i]+"K += [(0, float(fz(v)), 0) for v in (130, 200, 260)]+[(0, float(fz(v)), float(fy(u))-front(X, T, 0., float(fz(v)))) for v, u in PR]; "+s[j:]
r("    for it in range(3):","    PR = profile()\n    for it in range(4):")
r("round(k[2], 1) for k in K])","round(k[2], 1) for k in K], '真ん中', [round(float(fy(u))-front(X, T, 0., float(fz(v))), 1) for v, u in PR[::4]])")
r("smoothing=.4)\n        d = np.clip","smoothing=.05)\n        d = np.clip")
# 髪の絵の選び方：面の向き
r("def mix(s, d, p):","def mix(s, d, p, n=None):")
r("f = np.maximum(1-ss(a, 56, 68), (1-ss(np.abs(p[:, 0]), 49, 53))*ss(-p[:, 1], 33, 39)*(1-ss(p[:, 2], 845, 855)));","g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])) if n is not None else a; f = (1-ss(g, 48, 64))*(1-ss(a, 66, 78));")
r("def alpha(s, p, d):","def alpha(s, p, d, n=None):"); r("def color(s, p, d):","def color(s, p, d, n=None):"); s=s.replace("s.mix(d, p)","s.mix(d, p, n)")
r("*ss(a, 48, 58))","*(1-w['f']))")
# 前髪：右（本人の右）は輪郭まで浮かせて、額の前に垂らす
i=s.index("bang = ss("); j=s.index("lift = ss(ds.reshape(-1)-1.2,"); s=s[:i]+"bang = ss(-D[:, 1], .5, .7)*(ss(-P[:, 0], 6, 20)+.3*ss(P[:, 0], 18, 28))*ss(P[:, 2], 832, 838); "+s[j:]
r("def cap(h, X, nb=120, nq=54):",'''def vn(P):
    """網の目の向き"""
    a = np.gradient(np.concatenate([P[-3:-1], P, P[1:3]]), axis=0)[2:-2]; b = np.gradient(P, axis=1); n = np.cross(b, a); n /= np.linalg.norm(n, axis=2, keepdims=True)+1e-9; n *= np.sign((n*(P-C0)).sum(2, keepdims=True)); return n


def cap(h, X, nb=120, nq=54):''')
r("        a = h.alpha(P, D).reshape(nb+1, nq); hard","        N = ndi.gaussian_filter(vn(P.reshape(nb+1, nq, 3)), (1.5, 1.5, 0)).reshape(-1, 3); a = h.alpha(P, D, N).reshape(nb+1, nq); hard")
r("L = h.color(P, D)","L = h.color(P, D, N)"); r("    a = h.alpha(P, D).reshape(nb+1, nq); V","    N = ndi.gaussian_filter(vn(P.reshape(nb+1, nq, 3)), (1.5, 1.5, 0)).reshape(-1, 3); a = h.alpha(P, D, N).reshape(nb+1, nq); V")
r("return V, F, V, dd","return V, F, V, dd, np.r_[N, [[0, 0, 1.]]]")
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read()
r("V,G,PS,DS=KH.cap(h,X)","V,G,PS,DS,HN=KH.cap(h,X)"); r("HH=np.c_[V,PS,DS]","HH=np.c_[V,PS,DS,HN]"); r("np.c_[v,KH.C0+d*h.rad(d)[:,None],d]","np.c_[v,KH.C0+d*h.rad(d)[:,None],d,d]")
r("fr=((n@R.T)[:,1]<.05); ","fr=((n@R.T)[:,1]<.05); fr2=(~fr)&(a[:,1]<-50); fr=fr|fr2; n=np.where(fr2[:,None],-n*.0,n); hn=a[:,12:15]; ")
s=s.replace("a[:,9:12]/np.linalg.norm(a[:,9:12],axis=1,keepdims=True))","a[:,9:12]/np.linalg.norm(a[:,9:12],axis=1,keepdims=True),hn)")
r(")[:,None]; im[o2]",")[:,None]; c2[fr2]=c2[fr2]*.55; im[o2]")
open(q,'w').write(s)
