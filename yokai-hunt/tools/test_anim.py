"""動きの検査。足：滑り・めり込み。手：柄から離れていないか、手首・ひねり・肘の可動域、胴への埋まり。全体：急な飛び、輪のつなぎ目、骨の長さ、武器と地面。
python tools/test_anim.py [hero|oni]"""
import os; os.environ.setdefault('OMP_NUM_THREADS', '1')
from motion import *
from concurrent.futures import ProcessPoolExecutor


def check(who):
    R = Rig(who); H = SK[who]['H']; cm = H*100; big = H/(1.7/905); out = []; bad = 0; mk = 'L' if R.side > 0 else 'R'
    for n, (S, lp, v) in ALL[who]().items():
        Q = []; m = dict.fromkeys(('滑り', 'めり込み', '柄ずれ', '手首', 'ひねり', '肘', '膝', '骨', '埋まり', '武器地面', '急変', 'つなぎ目', '武器揺れ', '肩', '肩急変', '鞘と腕', '引きずり浮き'), 0.); Js = []; ds = []; TU = {}
        for i, p in enumerate(S):
            D, P = R.solve(p); Q.append((D, P)); Js.append([P[b] for b in R.names if not b.startswith(('Cloth', 'Hair'))]); ds.append(R.d); up = lambda k, x: m.__setitem__(k, max(m[k], float(x)))
            for b in R.names: assert abs(np.linalg.det(D[b])-1) < 1e-5 and np.isfinite(P[b]).all(), (n, b)
            for k in 'LR':
                t = lambda D, P: P['Foot'+k]+D['Foot'+k] @ (A(R.B['Foot'+k][2])-R.j['Foot'+k]); up('めり込み', (9-t(D, P)[2])*cm)
                if i:
                    D0, P0 = Q[i-1]
                    if max(t(D, P)[2], t(D0, P0)[2]) < 17 and max(P['Foot'+k][2], P0['Foot'+k][2]) < R.j['Foot'+k][2]+6: up('滑り', min(np.linalg.norm((a-b)[:2]-[0, v/FPS]) for a, b in ((t(D, P), t(D0, P0)), (P['Foot'+k], P0['Foot'+k])))*cm)
                for a, b, c in (('UpperArm', 'Forearm', 'Hand'), ('Thigh', 'Shin', 'Foot')):
                    l1, l2 = R.len[a+k]; x, y = P[b+k]-P[a+k], P[c+k]-P[b+k]; up('骨', max(abs(np.linalg.norm(x)-l1), abs(np.linalg.norm(y)-l2))*cm); an = np.degrees(np.arccos(np.clip(nz(x)@nz(y), -1, 1))); up('肘' if a == 'UpperArm' else '膝', an)
                tg, td, tw_ = R.tgt(p, k)
                if k == mk and tw_ > .99: tg, td = R.G, R.d
                if k != mk and p.get('lw', 0) <= 0: tg, td = R.G-R.d*R.gap, R.d
                if tw_ > .99:
                    M, c, d = SK[who]['hand']; sg = 1 if k == 'L' else -1; g = P['Hand'+k]+D['Hand'+k] @ (R.M[k] @ -R.wl); e = g-tg; up('柄ずれ', np.linalg.norm(e-td*(e@td))*cm); up('柄ずれ', np.linalg.norm(D['Hand'+k] @ R.M[k][:, 2]-td)*10)
                    fa = nz(P['Hand'+k]-P['Forearm'+k]); X_ = D['Hand'+k] @ R.M[k]; fx = np.degrees(np.arctan2(fa@X_[:, 0], fa@X_[:, 1])); dv = np.degrees(np.arcsin(np.clip(fa@X_[:, 2], -1, 1)))-29; up('手首', max(abs(fx)-62, dv-42, -dv-40, 0))
                    n_ = np.cross(P['Forearm'+k]-P['UpperArm'+k], fa); 
                    if np.linalg.norm(n_) > .35*R.len['UpperArm'+k][0]: n_ = nz(n_)*sg; pp = X_[:, 0]-fa*(X_[:, 0]@fa); up('ひねり', max(abs(np.degrees(np.arctan2(np.cross(n_, pp)@fa, n_@pp)))-105, 0))
                    C, _, H_ = R.base(p); u = nz(C-H_); c0 = H_+u*np.clip((g-H_)@u, -60, 260); l = (g-c0) @ p['Rc']; 
                    if -60 < (g-H_)@u < 235: up('埋まり', max(1-np.hypot(l[0]/R.body[0], l[1]/R.body[1]), 0)*R.body[1]*cm)
            if p.get('pin', 0) < 1: up('武器地面', -(R.G+R.d*(345 if who == 'hero' else R.wlen))[2]*cm+(0 if who == 'hero' else R.wr*.8*cm))
            if p.get('drag', 0) > .99: up('引きずり浮き', abs((R.G+R.d*R.wlen)[2]-R.wr)*cm)
            if who == 'hero': O, Bs = R.saya(p); up('武器地面', -(O+Bs[:, 2]*398)[2]*cm)
            if who == 'hero' and p['pin'] > .999 and max(q_.get('lw', 0) for q_ in S[max(0, i-6):i+7]) < .01:      # 空いた左腕が、鞘や柄を突き抜けない
                hl = P['HandL']; tip = hl+D['HandL'] @ (R.j['Fingers2L']-R.j['HandL']); ar = np.concatenate([a+(b-a)*np.linspace(0, 1, 9)[:, None] for a, b in ((P['ForearmL'], hl), (hl, tip))]); sc = O+Bs[:, 2]*np.linspace(-130, 398, 60)[:, None]; up('鞘と腕', max(0, 25-np.linalg.norm(ar[:, None]-sc[None], axis=2).min())*cm)
            for k in 'LR':      # 肩のひねり：大きさと、1コマの変化
                m_ = nz(P['Forearm'+k]-P['UpperArm'+k]); tu = np.degrees(twist(D['UpperArm'+k] @ D['UTwA'+k].T, m_)); up('肩', abs(tu)); a_ = tu-TU.get(k, tu); up('肩急変', abs((a_+180) % 360-180)); TU[k] = tu
        Js = np.array(Js); m['急変'] = np.linalg.norm(np.diff(Js, 2, axis=0), axis=2).max()*cm; m['つなぎ目'] = np.linalg.norm(Js[0]-Js[-1], axis=1).max()*cm if lp else 0
        if lp and not v: m['武器揺れ'] = np.degrees(np.arccos(np.clip(np.array(ds)@nz(np.mean(ds, 0)), -1, 1))).max()
        lim = dict(滑り=3*big, めり込み=2, 柄ずれ=.6, 手首=0.5, ひねり=0.5, 肘=150, 膝=152, 骨=.5, 埋まり=5*big, 武器地面=6*big, 急変=30*big**.9, つなぎ目=np.linalg.norm(np.diff(Js, axis=0), axis=2).max()*cm*1.8+2, 武器揺れ=8, 肩=100, 肩急変=40, 鞘と腕=1., 引きずり浮き=6.); ng = [k for k in m if m[k] > lim[k]]; bad += len(ng) > 0
        out.append(f'{who:5}{n:11}{len(S):4} '+' '.join(f'{k}{x:.1f}' for k, x in m.items())+(' ★'+','.join(ng) if ng else ''))
    return out+[f'{who} 要修正 {bad}']


if __name__ == '__main__':
    w = [a for a in sys.argv[1:] if a in ALL] or list(ALL)
    with ProcessPoolExecutor(2) as ex:
        for r in ex.map(check, w): print('\n'.join(r))
