"""動きの検査：足のめり込み・滑り、握りのずれ、急な飛び、繰り返しのつなぎ目"""
from anim import *
bad = 0
for who in ('hero', 'oni'):
    R = Rig(who); px = SK[who]['H']*100
    for n, (fr, lp) in ALL[who]().items():
        S = [R.solve(p) for p in fr]; J = A([[P[b] for b in R.names] for _, P in S]); slip = pen = off = 0; lh = 0
        for (D, P), p in zip(S, fr):
            for k in 'LR':
                slip = max(slip, np.linalg.norm((P['Foot'+k]-A(p['foot'+k][:3], float))[:2])); toe = P['Foot'+k]+D['Foot'+k] @ (A(R.B['Foot'+k][2])-R.j['Foot'+k]); pen = max(pen, 10-toe[2])
            h = 'HandR' if who == 'hero' else 'HandL'; sg = R.side; g = P[h]+D[h] @ A([-sg*R.grip[1], 0, -R.grip[0]]); off = max(off, np.linalg.norm(g-A(p['grip'], float)))
            if who == 'hero' and p['two'] > .99: d = D[h] @ A([0, -1., 0]); q = P['HandL']+D['HandL'] @ A([-R.grip[1], 0, -R.grip[0]]); e = q-g; lh = max(lh, np.linalg.norm(e-d*(e@d)), abs(e@d+R.gap))
            for b in R.names: assert abs(np.linalg.det(D[b])-1) < 1e-5 and np.isfinite(P[b]).all(), (n, b)
        jump = np.linalg.norm(np.diff(J, axis=0), axis=2).max(); seam = np.linalg.norm(J[0]-J[-1], axis=1).max() if lp else 0
        m = [x*px for x in (slip, pen, off, jump, seam)]; ng = m[0] > 6 or lh*px > 5 or m[1] > 6 or (lp and seam > jump*1.6+2); bad += ng
        print(f'{who:5}{n:11}{len(fr):4}コマ 足のずれ{m[0]:5.1f} めり込み{m[1]:5.1f} 握り{m[2]:5.1f} 最大移動{m[3]:5.1f} つなぎ目{m[4]:5.1f} 左手のずれ{lh*px:5.1f} cm', '★' if ng else '')
print('要修正', bad)
