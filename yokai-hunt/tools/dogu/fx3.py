f='tools/fox.py'; s=open(f).read()
def R(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
R("bend, pt=3, th=.40):","bend, pt=3, th=.40, rt=.72):")
R("r = w*(.72, 1., .02)[T.index(t)] if pt == 3","r = w*(rt, 1., .02)[T.index(t)] if pt == 3")
R("L = r.uniform(62, 96) if ch[j] else r.uniform(46, 82); v_, f_, u_ = lock(p[j]-n[j]*(.2 if ch[j] else 1.6), fl[j]+r.normal(0, .05, 3), n[j], L, r.uniform(10.5, 15) if ch[j] else r.uniform(6, 9.5), .10 if ch[j] else .055, A([0, 0, -.03]), th=.05)","L = r.uniform(58, 98); v_, f_, u_ = lock(p[j]-n[j]*1.0, fl[j]+r.normal(0, .07, 3), n[j], L, r.uniform(4.6, 7.6), .07, A([0, 0, -.03]), th=.03, rt=.10)")
R("    # 口の中：切り口は","    nk_ = np.clip(neck*1.15, 0, 1)*(1-.7*sm(.3, .0, np.clip(ao, 0, 1))); c_ = lic(1.5, 46); c_ /= c_.std(); col = col*(1+nk_*(.085*c_+.05*a))[:, None]; col = mix(col, A([[120, 124, 128.]]), nk_*np.clip((-c_-1.05)/.6, 0, 1)*.42)      # 首と胸：細い毛筋\n    # 口の中：切り口は")
open(f,'w').write(s)
