"""陽子の髪の骨の表を、ゲームへ書き出す。使い方 WORK=… python tools/yoko_kami_dasu.py
→ rbx/src/shared/Nagares.luau（骨・体の距離の表）と rbx/tests/nagare_ref.json（動画と同じ動きの答え。tests/nagare.luau が照らし合わせる）"""
import json, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, yoko_kami as K, yoko_kami_douga as D
R_ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'rbx'); FK = os.environ.get('FUKU', 'final'); SK = '' if FK == 'final' else '_yoko_'+FK; m = K.Kami(f"{os.environ['WORK']}/yoko_{FK}.npz"); f = lambda v, n=2: '{ '+', '.join(f'{x:.{n}f}' for x in v)+' }'
def lv(q): return 0 if q[:3] == 'Mae' else int(q[-1]) if q[-1].isdigit() else 4
g = m.kd.g; n = np.round((g-K.LOW)/K.KIZAMI).astype(int); assert n.min() >= 0 and n.max() < 78*78; tx = ''.join(chr(48+x//78)+chr(48+x % 78) for x in n.ravel()).replace('\\', '~')
L = ['-- tools/yoko_kami_dasu.py が書く。陽子の髪の骨と、体の外までの距離の表（単位は設計図。x=左, y=後ろ, z=上）', 'return {', f'\tunit = {K.M:.0f}, wind = {K.WIND}, weight = {K.OMOSA:.0f}, cell = {m.kd.H}, from = {f(m.kd.O, 0)}, size = {f(g.shape, 0)}, low = {K.LOW}, step = {K.KIZAMI},',
     f'\tjoint = {{ Neck = {f(K.KUBI, 0)}, Head = {f(K.ATAMA, 0)} }},', '\tcap = { '+', '.join(f'{{ "{b}", {f(a, 0)}, {f(c, 0)}, {r:.0f} }}' for b, a, c, r in K.CAP)+' },', '\tbones = {']
L += [f'\t\t{{ name = "{q}", up = "{m.up[q]}", a = {f(m.a[q], 4)}, b = {f(m.b[q], 4)}, k = {m.k[q]}, c = {m.c[q]}, lim = {m.lim[q]}, lv = {lv(q)}, suki = {K.suki(q)}, near = {f(m.lim_[q], 4)}, free = {f(m.free[q], 4)}'+(', yoko = true' if q[:4] == 'Yoko' else '')+' },' for q in m.hair]
L += ['\t},', '\tpair = { '+', '.join(f'{{ "{a}_{j}", "{b}_{j}" }}' for a, b in K.TONARI for j in range(4))+' },', f'\tgrid = "{tx}",', '}', '']
open(R_+'/src/shared/Nagares'+SK+'.luau', 'w').write('\n'.join(L)); fr = []; r6 = lambda a: [round(float(x), 6) for x in np.ravel(a)]
for i in range(D.N):
    k, a, ro, Rb, ve = D.ugoki(i/D.FPS); T = m.step(1/D.FPS, k, a, ro, Rb, ve); fr.append(dict(b=[r6(T[q][0])+r6(T[q][1]) for q in ('Chest', 'Neck', 'Head')], v=r6(ve), **(dict(x=[[round(float(x), 2) for x in m.x[q]] for q in m.hair]) if i % 6 == 5 else {})))
json.dump(dict(name=m.hair, frame=fr), open(R_+'/tests/nagare_ref'+SK+'.json', 'w'), separators=(',', ':')); print('骨', len(m.hair), '表', len(tx), '字')
