import re
p='tools/motion.py'; s=open(p).read(); a=s.index("def leap(B, i0"); b=s.index("WALL, REACH_ =")
s=s[:a]+'''# 跳ぶ動きの区切り（秒）。.10 まで沈んで蹴る → .66 まで宙（画面の側が、上がる速さに合わせて進める）→ 着いて受ける。Climb.luau の T0, T1 と同じ
JT0, JT1 = .10, .66


def leap(B, i0, sec=1.10):
    """その場で跳ぶ。腰を落とし、両足で真上へ蹴り、宙で膝を軽くたたみ、両足をそろえて着いて、膝で受ける"""
    ts = np.arange(int(sec*FPS)+1)/FPS; T = lambda *k: track(list(k), ts); o = (0, 0, 0)
    hip = T((0, o), (.10, (0, 16, -104)), (.18, (0, -8, 10)), (.34, (0, -6, 4)), (.54, (0, 0, 0)), (.66, (0, 4, -26)), (.77, (0, 20, -118)), (.90, (0, 8, -52)), (sec, o))
    fL = T((0, o), (.10, (4, -4, 0)), (.18, (4, 4, 34)), (.34, (12, -46, 150)), (.52, (10, -34, 44)), (.66, (8, -22, 2)), (.86, (6, -18, 0)), (sec, o)); fR = T((0, o), (.10, (-4, 4, 0)), (.18, (-4, 16, 40)), (.34, (-10, 14, 112)), (.52, (-10, 18, 30)), (.66, (-8, 12, 0)), (.86, (-6, 8, 0)), (sec, o))
    pL = T((0, 0), (.10, 0), (.18, 44), (.34, 26), (.54, 22), (.66, 2), (sec, 0)); pR = T((0, 0), (.10, 0), (.18, 48), (.34, 40), (.54, 26), (.66, 4), (sec, 0))
    ln = T((0, 0), (.10, 24), (.20, 2), (.36, 11), (.54, 7), (.66, 12), (.77, 27), (.92, 11), (sec, 0)); hd = T((0, 0), (.10, -14), (.20, -8), (.54, 7), (.77, -15), (sec, 0)); u0, a0 = nz(i0['uR']), nz(i0['aR'])
    u = T((0, u0), (.10, (-.26, .58, -.78)), (.20, (-.40, -.28, -.87)), (.36, (-.58, -.16, -.76)), (.54, (-.70, .06, -.66)), (.66, (-.60, .16, -.76)), (.78, (-.40, .30, -.86)), (sec, u0)); a = T((0, a0), (.10, (-.10, .34, -.93)), (.20, (-.18, -.80, -.56)), (.36, (-.46, -.70, -.40)), (.54, (-.58, -.40, -.60)), (.66, (-.38, -.34, -.86)), (.78, (-.18, -.20, -.95)), (sec, a0)); S = []
    for i in range(len(ts)):
        q = {k: (v.copy() if hasattr(v, 'copy') else v) for k, v in i0.items()}; q['hip'] = q['hip']+hip[i]; q['fL'] = q['fL']+fL[i]; q['fR'] = q['fR']+fR[i]; l = ln[i, 0]
        q['FL'] = eul((pL[i, 0], 0, 0)) @ q['FL']; q['FR'] = eul((pR[i, 0], 0, 0)) @ q['FR']; q['Rh'] = eul((l*.6, 0, 0)) @ q['Rh']; q['Rs'] = eul((l*.8, 0, 0)) @ q['Rs']; q['Rc'] = eul((l, 0, 0)) @ q['Rc']; q['Rn'] = eul((l*.4, 0, 0)) @ q['Rn']; q['Rk'] = eul((l*.2+hd[i, 0], 0, 0)) @ q['Rk']; q['uR'], q['aR'] = nz(u[i]), nz(a[i]); S.append(q)
    return sheathed(B, S)


def bound(B, R_, k):
    """駆けながら跳ぶ。走りの、宙に浮く一瞬を引き伸ばした姿。k の足で蹴り、反対の足で着く。終わりは走りの着地のコマと同じなので、そのまま駆け続けられる"""
    n = len(R_); sg = 1 if k == 'R' else -1; h = 'L' if k == 'R' else 'R'; m = int(.76*FPS); S = []; end = n if k == 'R' else n//2
    for i in range(m+1):
        t = i/FPS; u = np.clip((t-JT0)/(JT1-JT0), 0, 1); f = end-n*(.27-.09*np.clip(t/JT0, 0, 1)-.18*u); i0 = int(np.floor(f)); w = f-i0; A_, C_ = R_[i0 % n], R_[(i0+1) % n]; q = {}
        for key, v in A_.items():
            if hasattr(v, 'shape') and v.shape == (3, 3): x, _, y = np.linalg.svd(v*(1-w)+C_[key]*w); q[key] = x @ y
            elif hasattr(v, 'shape'): q[key] = v*(1-w)+C_[key]*w
            else: q[key] = v
        e = np.sin(np.pi*u**.85); q['hip'] = q['hip']+A([0, -6*e, 8*e-30*np.clip(1-abs(t-JT0)/.08, 0, 1)*(t < JT0)])
        q['f'+h] = q['f'+h]+A([0, -52*e, 92*e]); q['f'+k] = q['f'+k]+A([0, 44*e, 66*e]); q['F'+h] = eul((14*e, 0, 0)) @ q['F'+h]; q['F'+k] = eul((20*e, 0, 0)) @ q['F'+k]
        q['Rs'] = eul((-5*e, 0, 0)) @ q['Rs']; q['Rc'] = eul((-4*e, 0, sg*7*e)) @ q['Rc']; q['uR'] = nz(q['uR']+A([-.34, -.05, .20])*e); q['aR'] = nz(q['aR']+A([-.30, -.05, .16])*e); S.append(q)
    return S


'''+s[b:]
s=s.replace("C['jump'] = leap(B, i0), False, 0","C['jump'] = leap(B, i0), False, 0; C['boundR'] = bound(B, C['run'][0], 'R'), False, 0; C['boundL'] = bound(B, C['run'][0], 'L'), False, 0"); open(p,'w').write(s)
