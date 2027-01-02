"""衣装の揺れる骨：袖の袋・縄の房・首の縄・帯の垂れ。先のおもりを重力と慣性で振り、骨の向きにする。
ゲーム側（Puppet.luau）と同じ式。長さは体の単位 u（1.70m = 905u）、時間は秒"""
import numpy as np
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9); G = A([0, 0, -9.8*532.])
# 名前: (親, つけ根, 先, 戻る強さ, 空気の抵抗, 重力の効き, 振れの限り(度), 外向き(体へ入らない向き) または None)
KYUBI = {
    'TareL': ('Hips', (52, 84, 478), (84, 112, 350), 34., 7., 1., 40, (0, 1, 0)), 'TareR': ('Hips', (-52, 84, 478), (-84, 112, 350), 34., 7., 1., 40, (0, 1, 0)),
    'Tare2L': ('TareL', (84, 112, 350), (104, 135, 222), 20., 6., 1., 45, (0, 1, 0)), 'Tare2R': ('TareR', (-84, 112, 350), (-104, 135, 222), 20., 6., 1., 45, (0, 1, 0)),
    'Suzu': ('Chest', (0, -50, 742), (0, -90, 656), 90., 6., .7, 22, (0, -1, 0)),
    'ObiT': ('Hips', (0, -86, 496), (4, -92, 402), 60., 6., 1., 50, (0, -1, 0)),
}
# 布は軽いのに空気を抱くので、振り子より早く落ち着く。重力の効きを強めにして、いつも下へ垂れる流れを保つ
# 袖（設定画の腕の開きで、左の座標）。Sode は腕に通した筒：腕の軸まわりにだけ回って、袋がいつも下へ来る。
# SodeW→SodeT は袖口側の袋の上と下、SodeE は肘側の袋、Fusa は先の房
SODE = {
    'Sode': ('FTwA', (184, 28, 545), (172, 52, 420), 2., 15., 4., 178, 'roll'), 'SodeW': ('Sode', (214, 30, 462), (200, 48, 402), 5., 15., 4.5, 95, None), 'SodeT': ('SodeW', (200, 48, 402), (181, 66, 344), 5., 15., 4.5, 60, None),
    'SodeE': ('Sode', (160, 26, 545), (146, 48, 440), 5., 15., 4.5, 95, None), 'Fusa': ('SodeT', (179, 66, 344), (177, 66, 262), 12., 13., 4., 110, None),
}
FUSA_ = SODE['Fusa'][1]
KYUBI.update({n+q: (t[0]+q, None, None)+t[3:] for n, t in SODE.items() for q in 'LR'})
CAP = [('Hips', 'Chest', 96., 88.), ('ThighL', 'ShinL', 78., 62.), ('ThighR', 'ShinR', 78., 62.)]      # 袖が体へめり込まないように避ける太さ（つけ根, 先）

# 初春の獅子。Nawa: 注連縄の前後の垂れ、Cape: 肩掛け三筋（つけ根と先は shogatsu_rig が形から決める）
SHOGATSU = {
    **{f'Nawa{a}{q}': ('Hips', (x*20, y*88, 492), (x*46, y*93, 380), 46., 7., 1., 58, (0, y, 0)) for a, y in (('F', -1), ('B', .72)) for q, x in (('L', 1), ('R', -1))},
    'Suzu': KYUBI['Suzu'],
    **{'Sode'+q: ('FTwA'+q, None, None, 2., 15., 4., 178, 'roll') for q in 'LR'}, **{'SodeW'+q: ('Sode'+q, None, None, 9., 15., 4., 70, None) for q in 'LR'},
    **{'Cape'+c: ('ShL' if c == 'A' else 'Chest', None, None, 26., 6., .55, 50, None) for c in 'ABC'}, **{'Cape'+c+'2': ('Cape'+c, None, None, 17., 5.5, .6, 34, None) for c in 'ABC'},
}
# 開発者。袖だけが揺れる
KAIHATSU = {n: SHOGATSU[n] for n in ('SodeL', 'SodeR', 'SodeWL', 'SodeWR')}
# 裏衣。Suso: 腰から下の裂け布八枚（二節ずつ）、Mae: 前の長い垂れ、Sage: 組紐の先、Rei: 左腰の鈴（つけ根と先は uragoromo_rig が形から決める）
URAGOROMO = {
    **{f'Suso{c}{q}': ('Hips', None, None, 40., 9., 1.3, 50, None) for c in 'ABCD' for q in 'LR'}, **{f'Suso{c}{q}2': (f'Suso{c}{q}', None, None, 24., 8., 1.3, 32, None) for c in 'ABCD' for q in 'LR'},
    'Mae': ('Hips', None, None, 26., 6.5, .9, 70, None), 'Mae2': ('Mae', None, None, 15., 5.5, .9, 40, None),
    'Sage': ('Hips', (44, -90, 505), (63, -104, 345), 14., 5., 1., 62, (0, -1, 0)), 'Rei': ('Hips', (88, -66, 500), (93, -84, 440), 40., 5., 1., 40, (.6, -.8, 0)),
}
GUREN = {
    **{f'Suso{c}{q}': ('Hips', None, None, 40., 9., 1.3, 50, None) for c in 'BCD' for q in 'LR'}, **{f'Suso{c}{q}2': (f'Suso{c}{q}', None, None, 24., 8., 1.3, 32, None) for c in 'BCD' for q in 'LR'},
    'KusaF': ('Hips', (0, -86, 486), (0, -108, 360), 60., 9., 1.4, 80, (0, -1, 0)), 'KusaB': ('Hips', (0, 58, 486), (0, 98, 360), 60., 9., 1.4, 40, (0, 1, 0)), 'KusaL': ('Hips', (88, -26, 486), (122, -34, 362), 60., 9., 1.4, 70, (1, -.3, 0)), 'KusaR': ('Hips', (-88, -26, 486), (-122, -34, 362), 60., 9., 1.4, 70, (-1, -.3, 0)),
    'SageL': ('Hips', (8, -104, 512), (34, -122, 398), 16., 5., 1.1, 62, (0, -1, 0)), 'SageR': ('Hips', (-8, -104, 512), (-34, -122, 398), 16., 5., 1.1, 62, (0, -1, 0)),
    'NawaL': ('Hips', (12, 92, 532), (200, 160, 588), 130., 11., .5, 14, None), 'NawaR': ('Hips', (-12, 92, 532), (-200, 160, 588), 130., 11., .5, 14, None),
    'TareL': ('Hips', (12, 94, 522), (188, 130, 372), 34., 7., 1.2, 42, (0, 1, 0)), 'TareR': ('Hips', (-12, 94, 522), (-188, 130, 372), 34., 7., 1.2, 42, (0, 1, 0)),
    'ShideL': ('TareL', (80, 130, 486), (80, 130, 374), 16., 5., .8, 60, None), 'ShideR': ('TareR', (-80, 130, 486), (-80, 130, 374), 16., 5., .8, 60, None),
}
HIT = ('Kusa', 'Sode', 'Fusa', 'Cape', 'Nawa', 'Suso', 'Mae', 'Mae2', 'Sage')      # 体を避ける骨
CAPS = {'kyubi': CAP, 'guren': [('Hips', 'Chest', 88., 80.), ('ThighL', 'ShinL', 84., 74.), ('ThighR', 'ShinR', 84., 74.), ('ShinL', 'FootL', 72., 46.), ('ShinR', 'FootR', 72., 46.)], 'uragoromo': [('Hips', 'Chest', 88., 80.), ('ThighL', 'ShinL', 84., 74.), ('ThighR', 'ShinR', 84., 74.), ('ShinL', 'FootL', 72., 46.), ('ShinR', 'FootR', 72., 46.)], 'kaihatsu': [('Hips', 'Chest', 98., 92.), ('ThighL', 'ShinL', 80., 74.), ('ThighR', 'ShinR', 80., 74.)], 'shogatsu': [('Hips', 'Chest', 96., 88.), ('ThighL', 'ShinL', 80., 66.), ('ThighR', 'ShinR', 80., 66.), ('UpperArmL', 'ForearmL', 78., 88., 'Cape'), ('ForearmL', 'HandL', 88., 66., 'Cape')]}      # 五つ目：その骨だけが避ける
def gust(t): return 2.2*(.55+.45*np.sin(t*1.1))*(.8+.35*np.sin(t*2.7+1.3))      # 肩掛けだけに当てる弱い風（m/s2）


def rot(k, t):
    K = A([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); return np.eye(3)+np.sin(t)*K+(1-np.cos(t))*(K @ K)


def between(a, b):
    """向き a を b へ回す"""
    c = np.cross(a, b); s = np.linalg.norm(c); d = float(a @ b)
    if s < 1e-6: return np.eye(3)
    k = c/s; K = A([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); return np.eye(3)+s*K+(1-d)*(K @ K)


WIND = .9      # 走る速さに応じて、後ろへ流す強さ
DRAG = 1.      # 袖は腕に引かれて一緒に動く割合。小さいほど、振りに遅れて取り残される


class Dangle:
    def __init__(s, table, rest, caps=CAP): s.caps, s.clock = caps, 0.; s.t, s.J, s.x, s.v = table, rest, {}, {}; s.ax = {n: nz(A(rest['Hand'+n[-1]], float)-A(rest['Forearm'+n[-1]], float)) for n in ('SodeL', 'SodeR')}

    def step(s, D, P, dt, sub=4, vel=(0, 0, 0)):
        """D, P: 体の骨の向きと位置。揺れる骨の分を足す"""
        s.clock += dt
        for n, (par, a, b, k, c, g, lim, out) in s.t.items():
            out_ = out; out = None if out == 'roll' else out; R = D[par]; piv = P[par]+R @ (A(a, float)-s.J[par]); L = A(b, float)-A(a, float); l = np.linalg.norm(L); r = nz(R @ L); goal = piv+r*l
            if n not in s.x: s.x[n] = goal.copy(); s.v[n] = np.zeros(3); s.v[n+'p'] = piv.copy()
            G_ = (G-A(vel, float)*WIND)*g+(D['Chest'] @ A(out, float)*gust(s.clock)*532. if n[:4] == 'Cape' else 0); own = ((piv-s.v[n+'p'])/dt)*(DRAG if n[:4] in ('Sode', 'Fusa') else 0); p0 = s.v[n+'p']; x, v = s.x[n], s.v[n]; h = dt/sub
            for i in range(sub):
                p = p0+(piv-p0)*(i+1)/sub; v = own+(v-own+(G_+(p+r*l-x)*k)*h)*np.exp(-c*h); y = p+nz(x+v*h-p)*l
                d = (y-p)/l; ca = np.cos(np.radians(lim)); q = d @ r
                if q < ca: e = nz(d-r*q); d = r*ca+e*np.sqrt(1-ca*ca)
                if out is not None:
                    o = P['Hips'] if False else (D['Chest' if par == 'Chest' or n[:4] == 'Cape' else 'Hips'] @ A(out, float)); m = (r @ o)-.04; q = d @ o
                    if q < m: d = nz(d+o*(m-q))
                y = p+d*l
                if n[:4] in HIT:
                    for a_, b_, r0, r1, *pre in s.caps:
                        if pre and n[:4] != pre[0]: continue
                        A0, B0 = P[a_], P[b_]; e = B0-A0; u = np.clip((y-A0) @ e/(e @ e), 0, 1); c_ = A0+e*u; w = y-c_; q = np.linalg.norm(w); rr = r0+(r1-r0)*u; up = np.clip((p-A0) @ e/(e @ e), 0, 1); rr = rr if pre else min(rr, np.linalg.norm(p-A0-e*up)*.96)      # つけ根が体の近くなら、その分だけ許す
                        if q < rr: y = p+nz(y+w/(q+1e-6)*(rr-q)*.35-p)*l
                nv = (y-x)/h; sp, sm = np.linalg.norm(nv), np.linalg.norm(v)+1e-6; v = nv*min(1, sm/(sp+1e-6)); x = y      # 押し戻しで勢いを付けない
            s.x[n], s.v[n], s.v[n+'p'] = x, v, piv.copy(); P[n] = piv
            if out_ == 'roll':      # 腕の軸まわりにだけ回す。腕が真下を向くほど回さない
                ax = nz(R @ s.ax[n]); d = nz(x-piv); a0 = r-ax*(r @ ax); d0 = d-ax*(d @ ax); th = np.arctan2(np.cross(a0, d0) @ ax, a0 @ d0+.06); D[n] = rot(ax, th) @ R
            else: D[n] = between(r, nz(x-piv)) @ R
        for n in ('SodeW', 'SodeT'):      # 両手で握ると左右の袖が重なるので、互いに押しのける
            if n+'L' in s.x:
                a, b = s.x[n+'L'], s.x[n+'R']; e = a-b+D['Chest'][:, 0]*30; q = np.linalg.norm(a-b); m = max(0, 95-q)*.2
                if m > 0: e = nz(e); s.x[n+'L'] = a+e*m; s.x[n+'R'] = b-e*m
        return D, P
