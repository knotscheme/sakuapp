f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("    def fang(g):","""    TH = 2.7
    def howl(p):      # 吠える：頭を引いて息を吸い、前足を踏み出しながら首ごと突き出し、頭を振って吠え、唸って戻る
        t = p*TH; E = lambda a, b: st((t-a)/(b-a)); br, sw = np.sin(pi2*t/2.7), np.sin(pi2*t/2.7+.6)
        pull = E(.02, .46)*(1-E(.46, .64)); go = E(.47, .66)*(1-E(1.78, 2.42)); over = np.exp(-6*max(t-.66, 0))*np.sin(15*max(t-.66, 0)); op = E(.50, .68)*(1-E(1.62, 1.98)); env = E(.62, .76)*(1-E(1.45, 1.8)); tr = lambda lag=0., f_=9.5: env*np.sin(pi2*f_*(t-lag)); turn = env*np.sin(pi2*(t-.62)/1.15); puffs = 1-.5*env*max(np.sin(pi2*(t-.8)/.8), 0)**4
        step_ = E(.40, .52)*(1-E(.54, .64)); q = {'move': (4*turn, 46*pull-78*go-10*over, -14*pull-44*go-12*over+3*tr(.02)), 'Hips': (5*pull+7*go, 0, -5*turn), 'Spine': (-5*pull+3*go+.6*tr(.03), 0, -2*turn), 'Chest': (-9*pull+9*go+5*over+1.*tr(.02), 4*turn, 4*turn), 'Neck': (8-20*pull+26*go+7*over+1.4*tr(.01), 2*turn, 7*turn), 'Head': (-12+34*pull-31*go-6*over+1.8*tr(), 9*turn+1.5*tr(.05, 7.3), 9*turn),
             'Jaw': (5*pull+46*op*puffs+2.2*tr(.02)+3*E(1.9, 2.1)*(1-E(2.3, 2.6))*(.6+.4*np.sin(pi2*14*t)), 0, 0), 'Suzu': (18*pull-26*go*np.exp(-2.2*max(t-.7, 0))*np.cos(8*max(t-.7, 0))+3*tr(.08, 6.), 8*np.sin(pi2*(t-.75)/.6)*env, 0), 'Tail1': (-6*pull+9*go+4*over, 0, 3*sw)}
        ear = -8*pull+44*go+2*tr(.03); q['EarL'], q['EarR'] = (-ear, .5*ear, 0), (-ear, -.5*ear, 0)
        q['fL'] = (13+12*go, -46*(1-go)-118*go, 74*step_, -30*step_); q['fR'] = (-15-10*go, 26+4*go, 0, 0); q['bL'] = (9+7*go, 30+10*go, 0, 0); q['bR'] = (-10-7*go, -34, 0, 0)
        def fold(i, j): y = t-.05*j-.022*i; a = st((y-.05)/.4)*(1-st((y-.50)/.16)); b = st((y-.50)/.20)*(1-st((y-1.85)/.6)); z = max(y-.70, 0); return 5+30*a-34*b-20*b*np.exp(-4.5*z)*np.sin(13*z)
        q.update(fan(lambda i, j: pi2*(t*(1.1+.9*env)+i*.27-j*.15), fold, 4.6+3.2*go)); return q
    def fang(g):""")
R("idle, run, bite = fang(idle), fang(run), fang(bite);","idle, run, bite, howl = fang(idle), fang(run), fang(bite), fang(howl); m = int(round(TH*30));")
R("for k in bite(0)}))","for k in bite(0)}), howl=(TH, {k: [(i/30, howl(i/m)[k]) for i in range(m+1)] for k in howl(0)}))")
open(f,'w').write(s)
