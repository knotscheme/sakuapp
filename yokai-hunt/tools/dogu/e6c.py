p='tools/ch6_shape.py'; t=open(p).read()
def r(a,b,c=1):
    global t
    assert t.count(a)==c,(t.count(a),a[:70]); t=t.replace(a,b)
r("(142, 15, 146), 26, mir=False)","(150, 11, 154), 40, mir=False)")
r("np.abs(z-(628-(x/42)**2*9))-(11-(np.abs(x)/40)**2*8), np.abs(x)-41), y+205)","np.abs(z-(630-(x/46)**2*8))-(15-(np.abs(x)/46)**2*11), np.abs(x)-47), y+190)")
r("(-42, -300, 600), (42, -205, 645), 3, True)","(-48, -300, 600), (48, -190, 650), 3, True)"); r("(616-(grid(s)[0]/42)**2*9)","(614-(grid(s)[0]/46)**2*5)")
i=t.index("; s = Field((-75, -110, 300), (75, 60, 480), 3.)"); j=t.index("; o = []",i); t=t[:i]+t[j:]
open(p,'w').write(t)
p='tools/ch6_paint.py'; t=open(p).read()
r("A([.55, .3, .12])*1.6","A([.62, .42, .28])"); r("np.linalg.norm(pos-A(w, float), axis=1)-64)/46","(pos-A(w, float))@un_(A(e_, float))-24)/60")
r("for a, w in (('A', (-256, -94, 412)), ('B', (64, -186, 712)), ('C', (26, -128, 338)))","for a, w, e_ in (('A', (-256, -94, 412), (-34, -46, -58)), ('B', (64, -186, 712), (-12, -106, 36)), ('C', (26, -128, 338), (-32, -42, -58)))")
r("A([1.02, 1., .98])*.65","A([.94, .97, 1.])*.65"); r("(158-np.hypot(X[k], Z[k]-530))/18","(140-np.hypot(X[k], Z[k]-530))/50")
r("mz = Z[k]-(628-(X[k]/42)**2*9); m = np.clip((12-np.abs(mz)-(np.abs(X[k])/40)**2*7)/3, 0, 1)*(np.abs(X[k]) < 42)*(Y[k] < -200)","mz = Z[k]-(630-(X[k]/46)**2*8); m = np.clip((17-np.abs(mz)-(np.abs(X[k])/46)**2*11)/2, 0, 1)*(np.abs(X[k]) < 48)*(Y[k] < -186)")
r("        k = is_('Glow'); col[k] = A([240, 205, 160])\n","        k = bo & is_('Ribs', 'Spine', 'Pelvis', 'ArmL', 'ArmR'); cav = np.clip(-nor[k, 2]*.6-.05, 0, .5)[:, None]; col[k] *= 1-cav*.7\n")
open(p,'w').write(t)
