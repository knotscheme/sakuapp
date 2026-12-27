exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('tools/voice.py'); i=r.t[0].index(" 'banto1': (53")
r(" 'banto1': (53",""" 'nanashi20': (52, '……これは、里じゃない。', .82, -.05, .8, 'cloth'),
 'nanashi21': (52, '食べない。……まだ、帰る所がある。', .82, -.05, .8, 'cloth'),
 'nanashi22': (52, '書けない。……名を、知らない。', .80, -.06, .7, 'cloth'),
 'nanashi23': (52, '忘れない。名は無くても、いたことは。', .82, -.05, .8, 'cloth'),
 'nanashi24': (52, '……それでも、名を聞く。', .82, -.05, .8, 'cloth'),
 'gasha1': (108, 'わたしたちは、だれでしたか。', .70, -.08, .6, 'ghost'),
 'gasha2': (108, 'なまえを、かいて。', .68, -.08, .7, 'ghost'),
 'gasha3': (108, '……ひが、あたたかい。', .70, -.05, .7, 'ghost'),
 'gasha4': (108, 'おぼえて、いて。', .70, -.05, .8, 'ghost'),
 'yanushi1': (53, 'もう一膳、用意した。', .72, -.16, .6, 'half'),
 'hatsu1': (16, 'おや、早いね。団子、焼けたところだよ。', 1.0, .0, 1.1, 'elder'),
 'hatsu2': (16, 'あんた、その手。……まっくろだよ。', .92, -.02, 1.0, 'elder'),
 'tsuzuri1': (12, '知っていましたよ。妖怪が、人だったことは。', .92, -.04, .8, 'near'),
 'tsuzuri2': (12, '人だと言えば、あなたは、斬れなくなる。', .88, -.05, .8, 'near'),
 'tsuzuri3': (12, 'あなたが斬らなければ、里が、死にます。', .84, -.06, .8, 'near'),
 'tale_f1': (53, '帰り着いた里には、誰もいなかった。炉は熱く、団子は湯気を立てている。はんしょうを鳴らすと、灯りが消え、隣に、灯りを持つ手だけが、現れた。', .94, -.05, .9, 'near'),
 'tale_f2': (53, '顔を布で巻かれた六人が、膳を囲んでいた。空いた席は、ひとつ。椀の中身は、墨だった。ななしは、座り、そして、口を付けなかった。', .94, -.05, .9, 'near'),
 'tale_f3': (53, '里の下には、名も書かれず埋められた人々が、いた。帳面のみっつの欄に、書ける言葉は、無い。ななしは、白いまま、帳面を閉じた。', .94, -.05, .9, 'near'),
 'tale_f4': (53, '骨は、名を返せないまま、火の前で、静かになった。人だと言えば、あなたは、斬れなくなる。つづりは、最初から、知っていた。', .94, -.05, .9, 'near'),
 'banto1': (53"""); r.save()
r=F('tools/rbx_book.py'); r("jorogumo=('roar', 1.3, -30), shishi","nunobito=('walk', .5, -32), teshoji=('reach', .9, -34), yanushi=('roar', 1.6, -30), gashadokuro=('roar', 1.8, -28), jorogumo=('roar', 1.3, -30), shishi"); r("'oboro', 'honeonna'):      # 赤い","'oboro', 'honeonna', 'nunobito', 'teshoji', 'yanushi', 'gashadokuro'):      # 赤い"); r.save()
r=F('tools/rbx_load.py')
r("'\\thana'))]","'\\thana', '\\tura'))]"); r("grade(load('key_ch5')**1.04, .80, .5, 1.12, .92))):","grade(load('key_ch5')**1.04, .80, .5, 1.12, .92)), ('ura', grade(load('key_ch6')**1.0, .78, .5, 1.12, .95))):")
r("    #@@\n","""    # 四枚目：六章から
    D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0); D1 = Image.new('L', (1024, 1024), 0); E = ImageDraw.Draw(D1)
    for i, c in enumerate('裏ノ里'): D.text((130, 84+i*142), c, font=B(132), fill=255, anchor='mm')
    for i, c in enumerate('六章'): E.text((610, 60+i*62), c, font=M(50), fill=235, anchor='mm')
    tips = ('灯りが消えたら、動くな。', '墨の椀には、口を付けるな。', '左右の座敷を、見比べろ。', '書けない名は、書かなくていい。')
    [E.text((512, 492+i*48), t, font=f, fill=245, anchor='mm') for i, t in enumerate(tips)]; assert max(f.getlength(t) for t in tips) < 760
    m0 = np.asarray(D0).astype(np.float32)/255*np.clip((n-.08)*4, .8, 1); m1 = np.asarray(D1).astype(np.float32)/255; c = np.clip(m0+m1, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
    Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text4.png')
"""); r.save()
r=F('tools/rbx_items2.py')
r("v.append(sheet('ui_items6', 'items7', False));","v.append(sheet('ui_items6', 'items7', False)); menpu();")
r("if __name__ == '__main__': ","""def menpu():
    '''六章の飾り「白い面布」：絵は今どきの布マスクなので、紐で結んだ一枚の白い布に描き直す'''
    p = f'{O}/items7.png'; im = cv2.imread(p, -1).astype(np.float32)/255; k = 4; N = C*k; y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; rg = np.random.default_rng(6); u = (x-.5)/.27; v = (y-.30)/.56      # u: 横 −1〜1、v: 縦 0〜1
    w = 1-.10*v+.05*np.sin(v*5+.6); hem = 1+.035*np.sin(u*7+1)+.02*np.sin(u*17); on = (np.abs(u) < w) & (v > .0+.03*u*u) & (v < hem)
    fold = .5+.5*np.sin(u*5.2+.9*np.sin(v*3)+.5); fold = fold*np.clip(v*1.5, 0, 1); gather = np.exp(-v*9)*(.5+.5*np.sin(u*34)); weave = .02*np.sin(x*N*1.1)*np.sin(y*N*1.1); L = .86-.26*fold**2-.20*gather-.16*np.clip(np.abs(u)-.72, 0, 1)*2-.10*v+weave; L += cv2.GaussianBlur(rg.normal(0, 1, (N, N)).astype(np.float32), (0, 0), 14)*.55
    st = cv2.GaussianBlur(((np.sin(x*31)+np.sin(y*23+x*9)) > 1.5).astype(np.float32), (0, 0), 16)*np.clip(v-.55, 0, 1); col = np.dstack([L*.90, L*.965, L])*(1-.55*st[..., None]); al = on.astype(np.float32)
    cv = np.zeros((N, N, 4), np.float32); cv[..., :3] = col; cv[..., 3] = al
    def cord(P, r):
        P = np.array(P, np.float32)*N; q = np.concatenate([P[i:i+1]*(1-t)+P[i+1:i+2]*t for i in range(len(P)-1) for t in np.linspace(0, 1, 40)[:, None, None]]); q = q.reshape(-1, 2); q = cv2.GaussianBlur(q[:, None], (1, 41), 0, borderType=cv2.BORDER_REPLICATE)[:, 0] if len(q) > 60 else q
        for i, (a, b) in enumerate(q): t = .5+.5*math.sin(i*.55); cv2.circle(cv, (int(a), int(b)), int(r*k), (.30+.16*t, .43+.2*t, .55+.22*t, 1), -1, cv2.LINE_AA)
    cord([(.22, .33), (.36, .285), (.5, .30), (.64, .285), (.78, .33)], 2.6); cord([(.78, .33), (.86, .42), (.84, .56), (.88, .64)], 2.2); cord([(.22, .33), (.14, .42), (.17, .55), (.12, .63)], 2.2)
    cord([(.5, .29), (.45, .17), (.52, .07), (.58, .15), (.5, .29)], 2.4); cv2.circle(cv, (int(.5*N), int(.285*N)), int(5*k), (.36, .5, .64, 1), -1, cv2.LINE_AA)
    al = cv[..., 3]; c = cv[..., :3]*np.clip(1.12-.35*(x-.2)-.18*y, .5, 1.1)[..., None]; o = cv2.resize(np.dstack([np.clip(c, 0, 1)*al[..., None], al]), (C, C), interpolation=cv2.INTER_AREA); A = o[..., 3:]; im[2*C:3*C, 2*C:3*C] = np.dstack([o[..., :3]/np.maximum(A, .02), A]); cv2.imwrite(p, (np.clip(im, 0, 1)*255+.5).astype(np.uint8))
if __name__ == '__main__': """); 
if 'import math' not in r.t[0] and ', math' not in r.t[0]: r.t[0]=r.t[0].replace('import numpy','import math, numpy',1) if 'import numpy' in r.t[0] else r.t[0].replace('import ','import math, ',1)
r.save()
