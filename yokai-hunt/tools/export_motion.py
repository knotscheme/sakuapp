"""動きを Roblox 用に書き出す。python tools/export_motion.py  →  rbx/src/shared/Motion/<hero|oni>/*.luau
座標は Roblox の向き（右=+X, 上=+Y, 前=-Z）、単位は m。骨ごとに「回転の差分（四元数）と関節の位置」を30fpsで持つ。
前へ進む動きは root として分け、ゲーム側が本体を動かす。武器も骨（Weapon / Saya）として入れる。"""
import base64, json, os, sys
os.environ.setdefault('OMP_NUM_THREADS', '1')
from motion import *
from concurrent.futures import ProcessPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); C = A([[-1., 0, 0], [0, 0, 1], [0, 1, 0]])
REACH = dict(hero=(110, 352), oni=(150, 612)); FAST = dict(hero=11., oni=11.)      # 当たりになる刃の範囲(px)と、先端の速さ(m/s)
TWO = ('slash', 'heavy')


def weapon(R, p): d, e = R.d, R.f; return R.G, np.stack([e, np.cross(d, e), d], 1)


def run(who):
    R = Rig(who); H = SK[who]['H']; out = f'{ROOT}/rbx/src/shared/Motion/{who}'; os.makedirs(out, exist_ok=True); only = [a for a in sys.argv[2:]]; names = R.names+['Weapon']+(['Saya'] if who == 'hero' else []); info = []
    for n, (S, lp, v) in ALL[who]().items():
        if only and n not in only: continue
        hip = np.array([q['hip'] for q in S]); r = gs(hip[:, :2], 1. if lp else 4., axis=0, mode='wrap' if lp else 'nearest'); r = np.zeros_like(r)+r.mean(0) if lp else r; r0 = r[0] if not lp else r[0]
        Ps, Qs, tip = [], [], []
        for i, q in enumerate(S):
            D, P_ = R.solve(q); w = [weapon(R, q)]+([R.saya(q)] if who == 'hero' else []); o = A([*r[i], 0])
            P = [P_[b] for b in R.names]+[a for a, _ in w]; M_ = [D[b] for b in R.names]+[b for _, b in w]
            Ps.append((A(P)-o) @ C.T*H); Qs.append(Ro.from_matrix(C @ A(M_) @ C.T).as_quat()); tip.append([(R.G+R.d*k-o)@C.T*H+C@A([*(r[i]-r0), 0])*H for k in REACH[who]])
        Ps, Qs, tip = A(Ps), A(Qs), A(tip); rt = (np.c_[r-r0, np.zeros(len(r))] @ C.T*H)[:, [0, 2]]; sp = np.r_[0, np.linalg.norm(np.diff(tip[:, 1], axis=0), axis=1)*FPS]
        hot = np.flatnonzero(sp > FAST[who]) if n in ('slash1', 'slash2', 'slash3', 'heavy', 'sweep', 'backhand', 'slam') or n[-1].isdigit() and '_' in n else []
        for i in range(1, len(Qs)): s = np.sign((Qs[i]*Qs[i-1]).sum(-1, keepdims=True)); Qs[i] *= np.where(s == 0, 1, s)
        assert np.abs(Ps).max() < 8, (n, np.abs(Ps).max()); a = np.concatenate([np.round(Ps*4000), np.round(Qs*32767)], -1).astype('<i2')
        b = base64.b64encode(a.tobytes()).decode(); assert len(b) < 195000, (n, len(b)); pk = int(sp.argmax())
        open(f'{out}/{n}.luau', 'w').write(f'return {{ n = {len(S)}, loop = {str(bool(lp)).lower()}, speed = {v*H:.3f}, root = {{'+','.join(f'{x:.3f}' for x in rt.ravel())+f'}}, data = "{b}" }}\n')
        if len(hot): json_t = [[round(float(x), 3) for x in t.ravel()] for t in tip]; open(f'{out}/{n}_blade.luau', 'w').write('return {'+','.join('{'+','.join(map(str, t))+'}' for t in json_t)+'}\n')
        info.append(f'{who:5}{n:11}{len(S)/FPS:5.2f}s 進み{-rt[-1][1]:.2f}m 速さ{v*H:.2f}m/s 振り {[(round(float(x[0])/FPS, 2), round(float(x[-1])/FPS, 2)) for x in np.split(hot, np.flatnonzero(np.diff(hot) > 2)+1)] if len(hot) else "-"} 最速{pk/FPS:.2f}s {sp.max():.0f}m/s')
    rest = {b: (C @ R.j[b]*H).round(4).tolist() for b in R.names}; par = R.par
    rest.update(Weapon=[0, 0, 0], Saya=[0, 0, 0]) if who == 'hero' else rest.update(Weapon=[0, 0, 0])
    open(f'{out}/init.luau', 'w').write('-- 骨の並びと、休みの姿勢での位置（m）\nreturn { names = {'+','.join(f'"{x}"' for x in names)+'}, rest = {'+','.join('{'+','.join(map(str, rest[x]))+'}' for x in names)+f'}}, wrist = "{"HandR" if who == "hero" else "HandL"}" }}\n')
    return info


if __name__ == '__main__':
    with ProcessPoolExecutor(2) as ex:
        for r in ex.map(run, sys.argv[1:2] or ['hero', 'oni']): print('\n'.join(r))
