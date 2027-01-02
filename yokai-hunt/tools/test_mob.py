"""小さな敵の動きの検査。python tools/test_mob.py：めり込み・浮き・足の滑り・つなぎ目・飛び・伸び・膝の向き"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from preview_mob import *
from mob_motion import MOBS
GR = dict(kappa={'idle': 1}, dorotabo={'idle': 1}, gama={'idle': 1}, ushioni={'idle': 1}, karasu={'idle': 1}, mokugyo={'idle': 1}, datara={'idle': 1}, tengu={'idle': 1}, katashiro={}, gaki={'idle': 1, 'run': 0, 'eat': 1, 'hit': 1, 'die': 1}, karakasa={'idle': 1, 'guard': 1, 'die': 1}, kamaitachi={'idle': 1, 'walk': 1, 'slash': 1, 'hit': 1, 'die': 1})      # 常に地面に着いているべき動き
FEET = dict(kappa=[('FootL', (120, -40, 0)), ('FootR', (-120, -40, 0))], dorotabo=[], gama=[('HandL', (180, -160, 0)), ('HandR', (-180, -160, 0)), ('FootL', (258, 160, 0)), ('FootR', (-258, 160, 0))], ushioni=[(f'Tarsus{i+1}{s}', (g*t[0], t[1], 0)) for i, t in enumerate(((212, -246), (272, -88), (272, 82), (220, 232))) for s, g in (('L', 1), ('R', -1))], karasu=[('FootL', (97, -40, 0)), ('FootR', (-97, -40, 0))], mokugyo=[('FootL', (100, 0, 0)), ('FootR', (-100, 0, 0))], datara=[('Foot', (0, -30, 0))], tengu=[('HockL', (110, -30, 0)), ('HockR', (-110, -30, 0))], gaki=[('FootL', (82, -40, 0)), ('FootR', (-82, -40, 0))], karakasa=[('Foot', (0, -30, 0))], kamaitachi=[('FPawL', (82, -160, 0)), ('FPawR', (-82, -160, 0)), ('HPawL', (90, 230, 0)), ('HPawR', (-90, 230, 0))])


EX = {}
DIVE = {('kageboshi', 'rise'), ('kageboshi', 'die'), ('tenko', 'rise'), ('tenko', 'die'), ('umibozu', 'rise'), ('umibozu', 'die'), ('isonade', 'rise'), ('funayurei', 'die')}      # 水や砂の下へ、わざと潜る動き。海坊主は裾を水面に残すので、水の下で面が伸びる
def test(n):
    d_ = np.load(f'{WK}/{n}_rig.npz'); EX[n] = d_['X'] == 0 if 'X' in d_.files else slice(None)
    P, N, F, U, W, tex, nm, an, J = load(n); from mob_shape import CFG; cm = CFG[n]['H']*100; B, LIMB, _ = skel(n); big = max(1, CFG[n]['H']*1000/1.5); names = list(B); bad = []; note = []; ed_ = np.unique(np.sort(np.r_[F[:, :2], F[:, 1:], F[:, [0, 2]]], axis=1), axis=0); ed_ = ed_[np.random.default_rng(0).permutation(len(ed_))[:9000]]; L0 = np.linalg.norm(P[ed_[:, 0]]-P[ed_[:, 1]], axis=1)
    for c in (c for c in map(str, an['clips']) if not os.environ.get('CLIPS') or c in os.environ['CLIPS'].split(',')):      # CLIPS=idle,walk で分けて回せる
        R, T = an[c+'_R'], an[c+'_T']; lp, v = an[c+'_info']; m = len(T); lo, st_ = [], []
        for i in range(m): V, _ = posed(n, c, i); lo.append(V[EX[n], 2].min()); L = np.linalg.norm(V[ed_[:, 0]]-V[ed_[:, 1]], axis=1); st_.append(np.percentile((L-L0), 99.9))
        lo = A(lo); dive = (n, c) in DIVE; e = lambda k, a, lim: bad.append(f'{c}: {k} {a:.1f} (上限 {lim})') if a > lim else None
        e('めり込みcm', -lo.min()*cm, 1.2*big if n not in ('dorotabo', 'umibozu') and not dive else 999); e('面の伸びcm', max(st_)*cm, 999 if dive and n == 'umibozu' else (7. if n not in ('dorotabo', 'gama') else 28.)*big)
        if GR.get(n, {}).get(c): e('浮きcm', lo.max()*cm, 1.5)
        sp = np.linalg.norm(np.diff(T, axis=0), axis=2).max(1)*cm; ac = np.linalg.norm(np.diff(T, 2, axis=0), axis=2).max()*cm; an_ = np.degrees(np.arccos(np.clip((np.einsum('tbij,tbij->tb', R[1:], R[:-1])-1)/2, -1, 1))).max(); e('1コマの回転(度)', an_, 75)
        if lp: k = np.linalg.norm(T[0]-T[-1], axis=1).max()*cm; e('つなぎ目cm', k, max(sp.max()*1.35, .8))
        for f, q in FEET.get(n, []):      # 地面に着いている足は、床と同じ速さで後ろへ動く（その場の動きは止まる）
            b = names.index(f); X = (A(q)-J[b]) @ R[:, b].transpose(0, 2, 1)+T[:, b]; on = (X[1:, 2] < 2.5) & (X[:-1, 2] < 2.5); d = np.diff(X, axis=0)[:, :2]-[0, v/30]
            if on.any() and c not in ('die',): e(f'{f} の滑りcm/コマ', np.percentile(np.linalg.norm(d[on], axis=1), 90)*cm, 1.6*big if c != 'run' else 3.)
        for a, b, g, mid, pole, pts in LIMB.values():      # 膝・肘が逆に折れていないか：曲げの向きが休みの姿勢と同じ側
            i, j, k = (names.index(x) for x in (a, b, g)); n0 = np.cross(J[j]-J[i], J[k]-J[j]); n0 /= np.linalg.norm(n0)+1e-9; w = np.einsum('tij,j->ti', R[:, i], n0); n1 = np.cross(T[:, j]-T[:, i], T[:, k]-T[:, j]); s = (n1*w).sum(1)/(np.linalg.norm(J[j]-J[i])*np.linalg.norm(J[k]-J[j])); e(f'{b} の逆折れ', -s.min(), .30)
        note.append(f'{c} 最低{lo.min()*cm:.1f} 最高{lo.max()*cm:.1f} 伸び{max(st_)*cm:.1f} 回転{an_:.0f}')
    return n, bad, note


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    t = 0
    with ProcessPoolExecutor(4) as e:
        for n, bad, note in e.map(test, sys.argv[1:] or MOBS): t += len(bad); print('==', n, 'NG', len(bad)); print('  '+' / '.join(note)); [print('  NG', b) for b in bad]
    print('不合格', t); sys.exit(t > 0)
