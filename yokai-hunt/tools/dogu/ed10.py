import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
i=s.index("u, w = s.uvs(p), s.mix(d, p, n); return sum("); s=s[:i]+"u, w = s.uvs(p), s.mix(d, p, n); k = mc(s.a['s'], [u['s'][1], u['s'][0]], order=1, mode='nearest')*1.; k = np.where((p[:, 1] < -30) & (p[:, 2] < 875), ss(k, .2, .8), 1); w = dict(f=w['f']+w['s']*(1-k), s=w['s']*k, b=w['b']); return sum("+s[i+len("u, w = s.uvs(p), s.mix(d, p, n); return sum("):]
s+='''

def locks():
    """額の前に垂れる前髪の束。横の絵で額より前に見える房と、正面の絵の毛先の両方に通す（横 px, 高さ py, 正面 px, 太さ）"""
    import kyubi_shape as KS; o = []
    for L in ([(838, 165, 318, 2.2), (792, 200, 268, 3.6), (758, 250, 222, 3.2), (752, 285, 200, 1.6), (764, 312, 190, .1)], [(848, 178, 312, 2.4), (806, 212, 262, 3.8), (776, 255, 226, 3.2), (766, 284, 207, 1.7), (770, 303, 199, .1)], [(858, 188, 306, 2.4), (822, 220, 266, 3.6), (796, 252, 236, 2.8), (782, 276, 218, 1.3), (780, 292, 210, .1)], [(846, 172, 290, 2.4), (796, 205, 244, 3.4), (762, 250, 205, 2.8), (757, 280, 186, 1.4), (762, 300, 178, .1)]):
        q = A(L, float); P, n = KS.spline(np.stack([fx(q[:, 2]), fy(q[:, 0]), fz(q[:, 1])], 1), 14)[:2], None; P = P[0]; w = np.interp(np.linspace(0, 4, len(P)), np.arange(5), q[:, 3]); G, f, _, _ = KS.tube(P, w, 8); o.append((G, f))
    return o
'''
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read()
r("def layer(","for v,g in KH.locks(): d=v-KH.C0; d/=np.linalg.norm(d,axis=1,keepdims=True); G=np.r_[G,g+len(HH)]; HH=np.r_[HH,np.c_[v,v,d,d*0]]\ndef layer(")
r("dd=np.full((px,px),1e9)","al=np.where(np.abs(hn).sum(1)<.1,fr*1.,al); dd=np.full((px,px),1e9)")
open(q,'w').write(s)
