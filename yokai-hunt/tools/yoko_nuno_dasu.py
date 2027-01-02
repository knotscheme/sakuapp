"""陽子の布（スカートとスカーフ）の表を、ゲームへ書き出す。使い方 WORK=… python tools/yoko_nuno_dasu.py（着せ替えは FUKU=名 を付ける → Nunos_yoko_名.luau・nuno_ref_yoko_名.json）
→ rbx/src/shared/Nunos.luau と rbx/tests/nuno_ref.json（tools/yoko_nuno.py と同じ動きの答え。tests/nuno.luau が照らし合わせる）"""
import json, os, pickle, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, yoko_poze as Z, yoko_nuno as K
A = np.array; R_ = Z.ROOT+'/rbx'; f = lambda v, n=3: '{ '+', '.join(f'{float(x):.{n}f}'.rstrip('0').rstrip('.') for x in np.ravel(v))+' }'
n = Z.Ningyo(); s = n.nu; J = n.Jr; o0 = np.stack([np.sin(s.th), -np.cos(s.th), 0*s.th], 1); near = []
for a, b, r1, r2 in K.ASHI:      # 休みで脚に近い所は、休みの近さまでしか押さない
    for k in 'LR':
        A0 = J[a+k]; e = J[b+k]-A0; q = []
        for g in (0, 1):
            for u in K.FU: y = s.X[:, :-1]+(s.X[:, 1:]-s.X[:, :-1])*u; y = (y+np.roll(y, -1, 0))/2 if g else y; t = np.clip((y-A0) @ e/(e @ e), 0, 1); q.append(np.linalg.norm(y-A0-t[..., None]*e, axis=2)-1.)
        near.append(q)      # [間][節の所] → 16列×3節
SK = '' if K.FUKU == 'final' else '_yoko_'+K.FUKU; B = ['Hips', 'Chest', *(['ForearmL', 'ForearmR'] if K.SODE else []), *(b+k for b in ('Thigh', 'Shin', 'Foot') for k in 'LR')]
for k in (1, -1) if K.KUTSU else ():      # 足先
    A0, B0 = A(K.KUTSU[0])*[k, 1, 1], A(K.KUTSU[1])*[k, 1, 1]; e = B0-A0; q = []
    for g in (0, 1):
        for u in K.FU: y = s.X[:, :-1]+(s.X[:, 1:]-s.X[:, :-1])*u; y = (y+np.roll(y, -1, 0))/2 if g else y; t = np.clip((y-A0) @ e/(e @ e), 0, 1); q.append(np.linalg.norm(y-A0-t[..., None]*e, axis=2)-1.)
    near.append(q)
L = ['-- tools/yoko_nuno_dasu.py が書く。陽子のスカートとスカーフの表（単位は設計図。x=左, y=後ろ, z=上）', 'return {', f'\tunit = {K.M:.0f}, wind = {K.WIND}, floor = {K.JI}, sune = {K.SUNE},'+(f' tate = {K.TATE}, mi = {f(K.MI)},' if K.SODE else '')+(f' foot = {f([*K.KUTSU[0], *K.KUTSU[1], *K.KUTSU[2:]])},' if K.KUTSU else ''), '\tjoint = { '+', '.join(f'{b} = {f(J[b])}' for b in B)+' },',
     f'\tx = {f(s.X)},', f'\tlen = {f(s.L)},', f'\twide = {f(s.wd[:, 1:])},', f'\tturn = {f(s.R0, 5)},', '\tnear = {']+['\t\t{ '+', '.join(f(q, 2) for q in c)+' },' for c in near]+['\t},', '\tscarf = { '+', '.join(f'{q} = {f(v)}' if not K.SODE else f'{q} = {{ up = "{s.par[q]}", {f(v)[2:-2]} }}' for q, v in s.S.items())+' },', '}', '']
open(R_+'/src/shared/Nunos'+SK+'.luau', 'w').write('\n'.join(L))
mv = pickle.load(open(os.environ.get('MOTION') or os.environ['WORK']+'/yoko_ugoki.pkl', 'rb')); r = lambda a, k=5: [round(float(x), k) for x in np.ravel(a)]; out = []; ask = s.step; names = s.names; rec = []
def step(s_, D, P, J_, dt, vel=(0, 0, 0), sub=4):
    b = [r(D[q])+r(P[q], 3) for q in B]; o = K.Nuno.step(s_, D, P, J_, dt, vel, sub); rec.append(dict(b=b, v=r(vel, 3), x=[r(D[q], 4)+r(P[q], 2) for q in names] if len(rec) % 5 == 4 else None)); return o
no = np.zeros(len(n.W), bool); n.skin = lambda only=None: None; reset = n.reset
def re2(): reset(); n.nu.step = lambda *a, **k: step(n.nu, *a, **k); n.nu.clock = 0.
n.reset = re2
for c, sec in (('run', 1.5), ('walk', 1.), ('slash1', 9), ('guren_4', 9), ('dodge', 9)):
    S, lp, v = mv[c]; rec = []
    for _ in n.run(S, 0, min(sec, len(S)/30-.04) if not lp else sec, lp, v, no): pass
    out.append(dict(name=c, frame=rec)); print(c, len(rec), 'コマ')
json.dump(dict(bones=B, names=names, clip=out), open(R_+'/tests/nuno_ref'+SK+'.json', 'w'), separators=(',', ':'))
