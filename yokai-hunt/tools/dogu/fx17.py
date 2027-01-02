import os; S=os.environ['S']
f='tools/fox.py'; s=open(f).read()
def R(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("    D, bs = dress(s); o += [('Teeth'","""    # しわ：牙をむくと寄る皮のひだ。ふだんは皮の下に沈み、口が開くと骨（Shiwa, Miken）が浮かせる
    fold, brow = [], []; FD = [(((397, 222), (406, 225), (418, 229), (431, 234), (444, 238)), 3.6), (((387, 230), (397, 234), (410, 240), (424, 247), (437, 252)), 4.0), (((377, 238), (387, 243), (400, 251), (412, 259)), 3.6)]
    CR = [((353, 338), (361, 336.5), (369, 338), (374.5, 343), (376.5, 350), (374, 357)), ((360, 330), (369, 329), (378, 333), (384, 341), (386, 350), (383, 358))]
    for g in (1, -1):
        for P_, r in [([UV(*q) for q in p], r) for p, r in FD]+[(p, 4.4) for p in CR]:
            P_ = A(P_, float); t = np.linspace(0, len(P_)-1, 11); q = np.stack([PchipInterpolator(np.arange(len(P_)), P_[:, i])(t) for i in (0, 1)], 1); w = np.sin(np.pi*np.linspace(.09, .95, 11))**.7
            fold.append(sweep([lift(s, A(U3(a, b, 0))+[0, 0, 0], (g, 0, 0), -r*c-1.2) if P_[0, 0] < 400 and P_ is None else lift(s, A(U3(a, b, 0)), (g*1., -.25, .35), -r*c-1.0) for (a, b), c in zip(q, w)], r*w, 8))
        for x0, x1, v0, v1, r in ((9, 5, 176, 208, 4.2), (17, 12, 190, 211, 3.4)):      # 眉間の縦じわ
            v = np.linspace(v0, v1, 9); w = np.sin(np.pi*np.linspace(.12, .92, 9))**.7; brow.append(sweep([lift(s, A([g*x, -250, 0])+[0, 0, (GY-UV(400, b)[1])*K], (0, -1, .1), -r*c-1.0) for x, b, c in zip(np.linspace(x0, x1, 9), v, w)], r*w, 8))
    D, bs = dress(s); o += [('Shiwa', join(fold), None), ('Miken', join(brow), None), ('Teeth'""")
R("k = nm == 'Cheek'; e_","k = np.isin(nm, ('Shiwa', 'Miken')); dn = np.clip((nor*(pos-A([0, -150, 600]))/np.linalg.norm(pos-A([0, -150, 600]), axis=1)[:, None]).sum(1), -1, 1); w_ = sm(.10, .75, dn)[:, None]; col[k] = (A([[96, 98, 104.]])*(1-w_)+A([[214, 222, 226.]])*w_)[k]; k = nm == 'Cheek'; e_")
R("B['Jaw'] = ('Head', HINGE);","B['Jaw'] = ('Head', HINGE); B['ShiwaL'] = ('Head', (0., -190., 600.)); B['ShiwaR'] = ('Head', (0., -190., 600.)); B['Miken'] = ('Head', (0., -200., 540.));")
R("    if part == 'Cheek': j","    if part == 'Miken': return {'Miken': one}\n    if part == 'Shiwa': return {'ShiwaL': (x > 0)*1., 'ShiwaR': (x <= 0)*1.}\n    if part == 'Cheek': j")
R("q['Snout'] = (-9*o, 0, 0); return q","q['Snout'] = (-9*o, 0, 0); q['ShiwaL'] = (-4.2*o, 0, 4.0*o); q['ShiwaR'] = (-4.2*o, 0, -4.0*o); q['Miken'] = (3.0*o, 0, 0); return q")
open(f,'w').write(s)
f=S+'/roar.py'; s=open(f).read()
R("loc('Snout',rx(-9),'Head');","loc('Snout',rx(-9),'Head'); loc('ShiwaL',rz(4.0)@rx(-4.2),'Head'); loc('ShiwaR',rz(-4.0)@rx(-4.2),'Head'); loc('Miken',rx(3.0),'Head');")
R("def ry(d)","def rz(d): a=np.radians(d); return A([[np.cos(a),-np.sin(a),0],[np.sin(a),np.cos(a),0],[0,0,1]])\ndef ry(d)")
open(f,'w').write(s)
