"""関節の検査。書き出した動きの全コマについて、骨の伸び・曲がりすぎ・急な反転・手と柄のずれを測り、合格済みの三連撃と比べる
python tools/check_joints.py [名前の先頭…]"""
import base64, glob, os, re, sys
import numpy as np
from scipy.spatial.transform import Rotation as Ro
D = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/rbx/src/shared/Motion/hero/'; t = open(D+'init.luau').read()
N = re.findall(r'"(\w+)"', t.split('rest')[0]); rest = np.array([[float(x) for x in v.split(',')] for v in re.findall(r'\{(-?[\d.e-]+,-?[\d.e-]+,-?[\d.e-]+)\}', t)]); I = {n: i for i, n in enumerate(N)}
PAR = {}
for s in 'LR':
    for a, b in ((f'UpperArm{s}', 'Chest'), (f'Forearm{s}', f'UpperArm{s}'), (f'Hand{s}', f'Forearm{s}'), (f'Thigh{s}', 'Hips'), (f'Shin{s}', f'Thigh{s}'), (f'Foot{s}', f'Shin{s}')): PAR[a] = b
PAR.update({a: b for a, b in (('Chest', 'Spine'), ('Neck', 'Chest'), ('Head', 'Neck')) if a in I and b in I}); PAR = {a: b for a, b in PAR.items() if a in I and b in I}


def load(n):
    s = open(D+n+'.luau').read(); m = int(re.search(r'n = (\d+)', s)[1]); a = np.frombuffer(base64.b64decode(re.search(r'data = "([^"]+)"', s)[1]), '<i2').reshape(m, -1, 7).astype(float); return a[..., :3]/4000, Ro.from_quat((a[..., 3:]/32767).reshape(-1, 4)).as_matrix().reshape(m, -1, 3, 3)


def stats(n):
    P, R = load(n); o = {}; st = 0.
    for a, b in PAR.items():
        i, j = I[a], I[b]; loc = np.einsum('tji,tj->ti', R[:, j], P[:, i]-P[:, j]); st = max(st, np.abs(loc-(rest[i]-rest[j])).max())
        rel = np.einsum('tji,tjk->tik', R[:, j], R[:, i]); o[a] = np.degrees(np.linalg.norm(Ro.from_matrix(rel).as_rotvec(), axis=1)); w = np.degrees(np.linalg.norm(Ro.from_matrix(np.einsum('tji,tjk->tik', rel[:-1], rel[1:])).as_rotvec(), axis=1)); o[a+'_v'] = w
    ang = lambda a, b, c: np.degrees(np.arccos(np.clip(np.einsum('ti,ti->t', *(x/np.linalg.norm(x, axis=1, keepdims=True) for x in (P[:, I[a]]-P[:, I[b]], P[:, I[c]]-P[:, I[b]]))), -1, 1)))
    r = {'伸びmm': st*1000}
    for s in 'LR':
        e = ang(f'UpperArm{s}', f'Forearm{s}', f'Hand{s}'); r['肘最小'+s] = e.min(); r['手首'+s] = o['Hand'+s].max(); r['手首速'+s] = o[f'Hand{s}_v'].max(); r['上腕速'+s] = o[f'UpperArm{s}_v'].max(); r['前腕速'+s] = o[f'Forearm{s}_v'].max(); r['膝最小'+s] = ang(f'Thigh{s}', f'Shin{s}', f'Foot{s}').min()
        # 肘の向きが1コマで裏返っていないか（肩と手首を結ぶ軸まわり）
        A, B, C = P[:, I[f'UpperArm{s}']], P[:, I[f'Forearm{s}']], P[:, I[f'Hand{s}']]; ax = C-A; ax /= np.linalg.norm(ax, axis=1, keepdims=True); h = B-A; h = h-ax*np.einsum('ti,ti->t', h, ax)[:, None]; q = np.linalg.norm(h, axis=1); c = np.einsum('ti,ti->t', h[1:], h[:-1])/(q[1:]*q[:-1]+1e-9); sw = np.degrees(np.arccos(np.clip(c, -1, 1))); r['肘の振れ'+s] = (sw*(np.minimum(q[1:], q[:-1]) > .05)).max()
        W, Rw = P[:, I['Weapon']], R[:, I['Weapon']]; d = np.einsum('tji,tj->ti', Rw, P[:, I[f'Hand{s}']]-W); r['柄'+s] = np.ptp(np.linalg.norm(d, axis=1))*1000
    return r


if __name__ == '__main__':
    base = ['slash1', 'slash2', 'slash3', 'heavy']; names = sorted(os.path.basename(f)[:-5] for f in glob.glob(D+'*.luau')); names = [n for n in names if re.search(r'_(\d|guard)$', n) and (len(sys.argv) < 2 or any(n.startswith(a) for a in sys.argv[1:]))]
    T = {n: stats(n) for n in base+names}; ks = list(T['slash1']); worst = {k: (min if '最小' in k else max)(T[b][k] for b in base) for k in ks}
    print('基準'.ljust(17), ' '.join(f'{k}:{worst[k]:.0f}' for k in ks)); bad = 0
    for n in names:
        b = [f'{k}:{T[n][k]:.0f}' for k in ks if not k.startswith('柄') and ((T[n][k] < worst[k]-8) if '最小' in k else (T[n][k] > worst[k]*1.15+2))]; bad += len(b); print(n.ljust(17), '  '.join(b) or '○', ' 柄', f"{T[n]['柄R']:.0f}/{T[n]['柄L']:.0f}")
    print('基準を超えた所', bad)
