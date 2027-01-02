import re
s=open('tools/lion.py').read()
def fn(name,new):
    global s
    m=re.search(r'^def '+name+r'\(.*?(?=^\S)(?!def '+name+')',s,re.S|re.M); a=m.start(); b=re.compile(r'^\S',re.M).search(s,s.index('\n',a)).start(); s=s[:a]+new.strip('\n')+'\n\n\n'+s[b:]
i=s.index('LIPU = ['); j=s.index('EYE = ('); k=s.index('\n',j)
s=s[:i]+'''LIPU = [(0, -508, 646), (38, -503, 642), (62, -484, 650), (84, -452, 664), (106, -410, 675), (126, -362, 677), (143, -322, 666), (152, -294, 646)]      # 上唇の縁：牙の上でめくれる
LIPD = [(0, -494, 560), (40, -489, 557), (72, -466, 555), (98, -428, 564), (122, -376, 583), (142, -326, 610), (150, -294, 638)]
EYE = ((76, -404, 731), 34)
def almond(u, w):      # 目の開き（内が負）。上は眉に押されてまっすぐ、外へ吊り上がる
    c, s_ = np.cos(np.radians(19)), np.sin(np.radians(19)); a, b = u*c+w*s_, w*c-u*s_; q = np.clip(1-(a/37)**2, -1, 1); return np.maximum(b-(11*q-1), (-25*q+1)-b)'''+s[k:]
fn('mask','''
def mask():
    """面：赤い漆の彫り物。眉間に寄せた皺、吊り上がった目、張り出した鼻、牙の上でめくれた唇"""
    from sculpt import Field
    s = Field((-215, -560, 560), (215, -215, 890), 2.4); Z = [(622, -462, 148), (650, -470, 157), (690, -462, 160), (725, -444, 151), (760, -440, 142), (795, -438, 135), (822, -426, 119), (845, -404, 92), (860, -372, 54)]
    s.loft([(0, (y-226)/2-6, z, w, (-226-y)/2) for z, y, w in Z], 6, mir=False, p=2.15)
    s.ell((0, -428, 668), (104, 84, 34), 16)      # 鼻づらの張り
    s.ell((0, -330, 600), (128, 160, 74), 10, sub=True); s.cap((0, -340, 575), (0, -600, 560), 118, 112, 8, sub=True)      # 口の中
    P = spline(LIPU, 34); s.path(P, 15, 7, mir=True)
    X, Y, Q = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; PP = P[np.argsort(P[:, 1])]; s.f = np.maximum(s.f, (np.interp(Y, PP[:, 1], PP[:, 2])[None, :, None]-9-Q[None, None, :]).astype(np.float32)); s.path(P, np.interp(np.arange(34), [0, 8, 20, 33], [13, 12, 14, 12]), 5, mir=True)
    # 鼻：付け根が深くへこみ、玉と小鼻が前へ張る
    s.cap((0, -432, 748), (0, -474, 712), 20, 26, 12); s.ell((0, -497, 698), (34, 32, 30), 7); s.ell((47, -476, 690), (30, 35, 24), 6); s.path(spline([(20, -508, 672), (44, -508, 666), (68, -486, 676), (74, -462, 692)], 9), 7, 6, mir=True)
    s.path([(28, -522, 680), (38, -520, 683), (48, -512, 686)], [6, 9, 6], 4, mir=False) if 0 else None
    for g in (1, -1): s.path([(g*26, -524, 676), (g*37, -520, 681), (g*49, -508, 682)], [5, 9, 6], 4); s._put(lambda x, y, z, g=g: np.sqrt((x-g*38)**2+((y+516)*.8)**2+((z-680)*1.35)**2)-14, (g*38-14, -536, 668), (g*38+14, -498, 692), 5, True)
    # 頬：小鼻から目の下を通って張り出す帯と、口の端の大きな玉
    s.path(spline([(70, -470, 700), (92, -446, 694), (112, -414, 698), (134, -368, 706), (148, -322, 700)], 16), np.interp(np.arange(16), [0, 5, 11, 15], [13, 17, 24, 18]), 9, mir=True); s.ell((142, -330, 694), (28, 48, 32), 12)
    # 目の上の肉：眉の台。内へ下がって、目にかぶさる
    s.path(spline([(20, -448, 756), (44, -452, 762), (70, -440, 772), (96, -416, 782), (120, -376, 792)], 13), np.interp(np.arange(13), [0, 4, 12], [15, 21, 15]), 9, mir=True)
    s.ell((17, -452, 782), (15, 20, 26), 7); s.path([(0, -478, 792), (0, -470, 760), (0, -466, 750)], [3, 5, 3], 5); s._put(lambda x, y, z: np.sqrt((x/1.)**2+((y+476)/1.6)**2+(np.maximum(np.abs(z-776)-20, 0))**2)-5, (-6, -486, 748), (6, -464, 802), 5, True)
    for z, w, y in ((748, 27, -458), (737, 24, -470)): s.path(spline([(0, y-14, z), (w*.6, y-9, z-2), (w, y+3, z-9)], 7), 5.5, 5, mir=True)      # 鼻の付け根の皺
    c, r = EYE; s.ell((c[0], c[1]-14, c[2]-2), (r+7, r, r-3), 7, sub=True)
    for g in (1, -1):      # まぶた：目の玉を包む皮に、吊り目の形の口を開ける
        def lid(x, y, z, g=g): d = np.sqrt((x-g*c[0])**2+(y-c[1])**2+(z-c[2])**2); return np.maximum(np.maximum(d-r-7.5, r-3-d), np.maximum(-almond(g*x-c[0], z-c[2])*1., y-c[1]-18))
        s._put(lid, (g*c[0]-r-8, c[1]-r-8, c[2]-r-8), (g*c[0]+r+8, c[1]+20, c[2]+r+8), 4)
    s.path(spline([(50, -462, 706), (74, -454, 697), (100, -430, 706), (118, -398, 722)], 11), 5, 6, mir=True)      # 目の下のたるみ
    s.path(spline([(118, -384, 744), (130, -352, 742), (138, -320, 734)], 7), 5.5, 7, mir=True); s.path(spline([(122, -378, 760), (134, -346, 764), (140, -316, 762)], 7), 5, 7, mir=True)      # 目尻の皺
    for i, (z, w, d) in enumerate(((806, 50, 16), (824, 58, 16), (841, 50, 13))):      # 額の皺：中央で下がる
        s.path(spline([(0, -452+i*13, z-d*.6), (26, -450+i*13, z-d*.1), (w, -432+i*14, z+d*.35)], 9), 8, 8, mir=True)
    return s
''')
fn('jaw','''
def jaw():
    from sculpt import Field
    s = Field((-190, -540, 470), (190, -225, 690), 2.4); Z = [(510, -462, 62, -400), (524, -478, 88, -350), (545, -484, 106, -300), (570, -476, 122, -262), (600, -452, 138, -244), (640, -390, 148, -236)]
    s.loft([(0, (y+b)/2, z, w, (b-y)/2) for z, y, w, b in Z], 6, mir=False, p=2.3)
    X, Y, Q = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; P = spline(LIPD, 60); o = np.argsort(P[:, 1]); s.f = np.maximum(s.f, (Q[None, None, :]-np.interp(Y, P[o, 1], P[o, 2])[None, :, None]-2).astype(np.float32))      # 上の縁
    s.ell((0, -352, 606), (114, 140, 60), 8, sub=True); s.cap((0, -340, 640), (0, -250, 640), 118, 124, 6, sub=True)
    s.path(P, np.interp(np.arange(60), [0, 24, 59], [14, 12, 12]), 6, mir=True); s.path(spline([(0, -496, 526), (34, -492, 531), (62, -474, 526), (92, -438, 534), (120, -384, 556), (138, -328, 588)], 24), 11, 7, mir=True); s.ell((0, -478, 514), (52, 27, 14), 9)
    s.path(spline([(112, -402, 536), (132, -350, 562), (142, -300, 596)], 9), 8, 9, mir=True); return s
''')
i=s.index("        C = spline([(0, -478, 0)"); j=s.index('\n',i)
s=s[:i]+"        C = spline([(0, -488, 0), (44, -482, 0), (74, -460, 0), (98, -422, 0), (118, -374, 0), (134, -324, 0), (140, -296, 0)], 200); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]"+s[j:]
i=s.index("        for d, L in ((U, (("); j=s.index('\n',i)
s=s[:i]+"        for d, L in ((U, ((15, 15, 19), (46, 14.5, 18), (118, 8, 15), (137, 9, 15), (157, 9.5, 14), (177, 9, 13), (196, 8, 11))), (D, ((12, 11.5, 18), (36, 11, 17), (98, 8, 13), (117, 9, 14), (137, 9.5, 14), (157, 9, 13), (177, 8, 11)))):"+s[j:]
s=s.replace("((U, 82, -466, 656, 88, 17, -1), (D, 63, -468, 560, 70, 15, 1))","((U, 85, -455, 668, 86, 16, -1), (D, 63, -474, 552, 68, 14.5, 1))")
a=s.index("        for x, z, R, a0, sg in ((45, 777"); b=s.index("        q = [(0, 24), (.12, 24)"); s=s[:a]+s[b:]
s=s.replace("    return join(E_), join(B), join(C)\n","    return join(E_), brows(on, s), join(C)\n")
i=s.index("def deco(s):")
s=s[:i]+'''def brows(on, m):
    """金の渦眉。太い雲の帯に、大きさの違う渦が四つ。目の上端にかぶさる"""
    from sculpt import Field
    s = Field((10, -520, 715), (165, -290, 845), 1.5); SP = ((43, 765, 20, 1), (72, 785, 16.5, 1), (98, 797, 15, 1), (121, 805, 13.5, 1)); C, N = [], []
    for x, z, R, _ in SP: p = on(x, z, 0); n = nz(grad(m, p+[0, 5, 0], 9.)[0]*[1, 1, .3]+[0, -.35, -.12]); C.append(p+n*9); N.append(n)
    B = spline([on(27, 751, 3), on(48, 748, 6), on(74, 763, 6), on(100, 777, 5), on(124, 788, 4), on(133, 800, 3)], 26); s.path(B, np.interp(np.arange(26), [0, 6, 18, 25], [6, 11.5, 11, 6]), 6)
    B2 = B+[0, -7, -5]; s.path(B2[2:-3], 5, 3)
    for (x, z, R, sg), c, n in zip(SP, C, N):
        e = nz(np.cross([0, 0, 1.], n)); w = np.cross(n, e); s.ell(c-n*3, (R, R, 9), 4, R=np.stack([e, w, n], 1), mir=False); t = np.linspace(0, 1, 40); a = np.radians(250)-t*2*np.pi*1.7; r = (R*.86)*(1-t)**.85+1.5; s.path(c+(e*(r*np.cos(a))[:, None]+w*(r*np.sin(a))[:, None])+n*(3+8*t)[:, None], np.interp(t, [0, 1], [R*.22, R*.17]), 1.2)
    np.savez(f'{os.environ["WORK"]}/lion_b.npz', f=s.f, lo=s.lo, h=s.h); v, f = s.mesh(.35); return join([(v, f), flip((v, f))])


'''+s[i:]
s=s.replace("('Brows', B, None)","('Brows', B, .20)")
# 色
s=s.replace("b = mix(A3(26, 24, 118), A3(38, 48, 172), t)","b = mix(A3(20, 18, 98), A3(32, 38, 160), t)")
s=s.replace("look = nz(np.stack([-.10*g, 0*g-1., 0*g-.06], 1))","look = nz(np.stack([-.16*g, 0*g-1., 0*g-.02], 1))")
a="    k = is_('TeethU', 'TeethD'); gold(k); up = is_('TeethU')[k]; p = pos[k]; root = np.where(up, edge(p[:, 2], 618, 650), edge(-p[:, 2], -590, -562));"; assert a in s
s=s.replace(a,"    k = is_('TeethU', 'TeethD'); gold(k); up = is_('TeethU')[k]; p = pos[k]; zl = lambda L: np.interp(p[:, 1], [q_[1] for q_ in L], [q_[2] for q_ in L]); root = np.where(up, edge(p[:, 2]-zl(LIPU), -26, -6), edge(zl(LIPD)-p[:, 2], -26, -6));")
a="gold(is_('Brows'), 1.); k = is_('Brows'); d_ = pos[k, 1];"; assert a in s
s=s.replace(a,"gold(is_('Brows'), 1.1); k = is_('Brows'); y = np.load(f'{W}/lion_b.npz'); g = ((np.abs(pos[k])*[1, 0, 0]+pos[k]*[0, 1, 1]-y['lo'])/y['h']).T; d_ = ndi.map_coordinates(ndi.gaussian_laplace(y['f'], 1.6)*2.56, g, order=1, mode='nearest'); c[k] = mix(c[k], A3(12, 26, 46), np.clip(-d_*1.5-.1, 0, .88)); c[k] = mix(c[k], A3(150, 214, 242), np.clip(d_*.8-.35, 0, .55));")
open('tools/lion.py','w').write(s)
