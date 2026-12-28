p='tools/uragoromo_shape.py'; s=open(p).read()
def r(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("STR = {'A': ((33, 63), (45, 61), .30, -6), 'B': ((62, 100), (76, 100), .42, 16), 'C': ((99, 140), (108, 135), .38, 4), 'D': ((139, 180), (142, 173), .34, 0)}",
  "STR = {'A': ((31, 63), (42, 60), .26, -4), 'B': ((62, 100), (80, 99), .34, 14), 'C': ((99, 140), (111, 136), .36, 2), 'D': ((139, 180), (143, 172), .34, -4)}")
r("L = 1+(dl/354 if sg > 0 else dl*.6/354)+(saw(t, seed, 9, .17, .55)-.09); L[0] -= .02","L = 1+(dl/354 if sg > 0 else dl*.6/354)+tear(t, seed)")
r("# ---------------------------------------------------------------- 腰から下の裂け布\n","""# ---------------------------------------------------------------- 腰から下の裂け布
def tear(t, seed, a=1.):
    \"\"\"太い切れ込みが二つ三つと、細かなほつれ\"\"\"
    h = np.random.default_rng(seed+50); k = h.integers(4, 6); x = np.r_[0, np.sort(h.uniform(.12, .88, k)), 1]; y = np.where((np.arange(k+2)+seed) % 2 == 0, h.uniform(.02, .07, k+2), -h.uniform(.02, .075, k+2)); return a*(np.interp(t, x, y)+h.uniform(-.05, .05)*(t-.5)*2+h.uniform(-.008, .008, len(t)))
""")
r("+2*np.sin(v*6+seed)*ss(v, .3, 1.)[None]); P = P+","+2*np.sin(v*6+seed)*ss(v, .3, 1.)[None]+(k == 'B')*9*u*ss(v, .4, 1.)[None]*0+(k in 'AB')*(10*(u if k == 'B' else 1-u)-3)*ss(v, .35, 1.)[None]); P = P+")
r("y -= 3.2*np.sin(","yr = ring_at(np.pi, 0)[1]*0-4-(80+58*np.clip((WZ-z)/(WZ-HZ), 0, 1)**.9)*np.clip(1-(np.abs(x)/(90+113*np.clip((WZ-z)/(WZ-HZ), 0, 1)))**2.25, 0, 1)**(1/2.25)-7; y = np.where(x > 30, np.minimum(y, yr*ss(x, 30, 55)+y*(1-ss(x, 30, 55))), y); y -= 3.2*np.sin(")
r("L = 1+saw(t, 31, 11, .13, .5)-.05+.05*(t-.5)","L = 1+tear(t, 3, 1.1)-.02+.05*(t-.5)")
r("lambda t: saw(t, 4, 23, .17)-.03+.06*np.cos(t*2*np.pi)","lambda t: saw(t, 4, 29, .11, .5)-.03+.05*np.cos(t*2*np.pi)")
r("lambda t: saw(t, 7, 21, .12)-.03","lambda t: saw(t, 7, 27, .08, .5)-.02")
r("'rag_R', 'N', -1, .5, lambda t: saw(t, 12, 19, .34, .5)-.10+.12*np.cos(t*2*np.pi)","'rag_R', 'N', -1, .6, lambda t: saw(t, 12, 25, .20, .6)-.05+.07*np.cos(t*2*np.pi)")
r("RY, RD, PH = 63., 58., np.radians(84)","RY, RD, PH = 66., 74., np.radians(70)")
r("slab('ko', s0+2, s1-2-(9 if br else 0), t-.017, t+.017,","wd = .05 if i in (0, 7) else .021; slab('ko', s0+(0 if wd > .03 else 2), s1-(0 if wd > .03 else 2)-(9 if br else 0), t-wd, t+wd,")
r("(s0, s0+4.2, 3.2), (s1-(6.5 if k == 4 else 5.), s1, 3.8)","(s0, s0+4.6, 3.6), (s1-(8 if k == 4 else 6.), s1, 4.4)")
r("[[0, 7, 2, -6], [-5, 3, 9, 0], [2, 9, -3, -8], [-6, 0, 6, 8]]","[[-4, 13, 3, -12], [-10, -1, 14, -3], [-2, 15, -3, -13], [-13, -4, 5, 13]]")
open(p,'w').write(s)
