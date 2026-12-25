"""動きの検査：接地した足の滑り、めり込み、武器と手のずれ、急な飛び、輪のつなぎ目、膝の伸びすぎ"""
from motion import *
bad = 0
for who in ('hero', 'oni'):
    R = Rig(who); cm = SK[who]['H']*100; big = SK[who]['H']/(1.7/905)
    for n, (S, lp, v) in ALL[who]().items():
        Q = [R.solve(p) for p in S]; J = np.array([[P[b] for b in R.names] for _, P in Q]); slip = pen = lh = wp = 0; tip = []
        for i, ((D, P), p) in enumerate(zip(Q, S)):
            h = 'HandR' if who == 'hero' else 'HandL'; sg = R.side; g = P[h]+D[h] @ A([-sg*R.grip[1], 0, -R.grip[0]]); d = D[h] @ A([0, -1., 0]); tip.append(g+d*(370 if who == 'hero' else 420)); wp = max(wp, -tip[-1][2])
            for b in R.names: assert abs(np.linalg.det(D[b])-1) < 1e-5 and np.isfinite(P[b]).all(), (n, b)
            if p['two'] > .99: q = P['HandL']+D['HandL'] @ A([-R.grip[1], 0, -R.grip[0]]) if who == 'hero' else g; e = q-g; lh = max(lh, np.linalg.norm(e-d*(e@d)))
            for k in 'LR':
                t = P['Foot'+k]+D['Foot'+k] @ (A(R.B['Foot'+k][2])-R.j['Foot'+k]); pen = max(pen, 9-t[2])
                if i:      # 爪先が地面にある間に動いた量（1コマ）
                    D0, P0 = Q[i-1]; t0 = P0['Foot'+k]+D0['Foot'+k] @ (A(R.B['Foot'+k][2])-R.j['Foot'+k])
                    if max(t[2], t0[2]) < 17 and max(P['Foot'+k][2], P0['Foot'+k][2]) < R.j['Foot'+k][2]+6: slip = max(slip, min(np.linalg.norm((t-t0)[:2]-[0, v/FPS]), np.linalg.norm((P['Foot'+k]-P0['Foot'+k])[:2]-[0, v/FPS])))      # 踵か爪先を軸にした回転は滑りに数えない
        ex = [i for i, b in enumerate(R.names) if not b.startswith(('Cloth', 'Hair'))]; jump = np.linalg.norm(np.diff(J[:, ex], axis=0), axis=2).max(); acc = np.linalg.norm(np.diff(J[:, ex], 2, axis=0), axis=2).max() if len(J) > 2 else 0; seam = np.linalg.norm(J[0, ex]-J[-1, ex], axis=1).max() if lp else 0
        m = [x*cm for x in (slip, pen, lh, wp, jump, seam, acc)]; ng = m[0] > 3*big or m[1] > 2 or m[2] > 2 or m[3] > 6*big or m[6] > 30*big**.9 or (lp and seam > jump*1.8+2); bad += ng
        print(f'{who:5}{n:11}{len(S):4}コマ 接地足の滑り{m[0]:5.1f} めり込み{m[1]:5.1f} 左手{m[2]:5.1f} 武器の地面{m[3]:6.1f} 最大移動{m[4]:5.1f} 急変{m[6]:5.1f} つなぎ目{m[5]:5.1f}cm 進む速さ{v*cm/100:4.1f}m/s', '★' if ng else '')
print('要修正', bad)
