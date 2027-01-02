f='tools/fox.py'; s=open(f).read()
def R(a,b):
    global s; assert s.count(a)==1,(s.count(a),a[:60]); s=s.replace(a,b)
R("(500, 285), (475, 281), (450, 283), (430, 290)","(500, 288), (475, 287), (450, 288), (430, 292)")
R("jf = np.maximum(np.maximum(hd+.8, zz-zl), (ys-362)*K); jf = np.maximum(jf, -pit(15, 341, 355, 5)*9)","""
    # 下顎：口の線で上顎とぴたり合う幅から、丸い底へ。厚みは拡大図の顎の線
    yv, zv = ys[0, :, 0], zl[0, :, 0]; hw = np.zeros(len(yv))
    for i in np.flatnonzero((yv > 316) & (yv < 372)): c_ = hd[:, i, int(round((zv[i]-Z[0])/s.h))] < 0; hw[i] = c_.sum()*s.h/2
    hw = ndi.gaussian_filter1d(np.where(yv > 358, np.interp(358, yv, hw), hw), 1.5)-1.0; bt = (GY-ip(yv, *[UV(*q) for q in CHIN]))*K; dp = np.maximum(zv-bt, 1.); wd = np.maximum(hw, .5); X3 = np.abs(X)[:, None, None]; q_ = ((X3/wd[None, :, None])**2.6+np.clip((zl-zz)/dp[None, :, None], 0, 9)**2.2)**(1/2.4); jf = (q_-1)*np.minimum(wd, dp*1.15)[None, :, None]
    jf = np.maximum(np.maximum(np.maximum(jf, (320.6-ys)*K), zz-zl-1.6), (ys-366)*K); jf = np.maximum(jf, -pit(14, 342, 355, 5)*8)""")
R("\nROWS = ","\nCHIN = [(356, 284), (364, 292), (374, 299), (386, 302), (400, 302.5), (415, 300.5), (430, 297), (445, 293.5), (460, 291), (480, 291)]      # 下顎の底\nROWS = ")
R("[U3(328, 354, g*3.0), U3(327.7, 357, g*2.9), U3(328.5, 359.4, g*2.7)], [5, 3.6, .8]","[U3(332, 354, g*3.2), U3(331.8, 357, g*3.0), U3(332.4, 359.6, g*2.8)], [4.6, 3.4, .8]")
R("[U3(326, 359, g*3.4), U3(325.5, 355, g*3.6), U3(326, 350.8, g*3.4)], [5.6, 4.4, .8]","[U3(329, 358.6, g*2.9), U3(328.4, 355.6, g*3.0), U3(328.8, 351.6, g*2.9)], [4.2, 3.6, .8]")
R("for i in range(5): x = 332+i*4.6;","for i in range(5): x = 336.5+i*4.2;"); R("w = lw(x)*.48;","w = lw(x)*.42;")
R("U3(325, 359.2, g*(.8+i*1.0)), U3(325.1, 357.2, g*(.8+i*1.0))], [2.4, 1.1]","U3(327.4, 358.4, g*(.6+i*.8)), U3(327.4, 356.6, g*(.6+i*.8))], [2.0, 1.0]")
R("    jg = jaw*sm(.2, .5, -nor[:, 1])*sm(330, 318, px); col = col*(1-jg[:, None])+A([[176, 184, 188.]])*jg[:, None]","    jc = A([[196, 205, 210.]])*(1-.20*sm(-.2, -.9, nor[:, 2])-.16*sm(328, 319, px))[:, None]; col = np.where(jaw[:, None], jc, col)      # 下顎：絵の線を伸ばさず、毛の色で塗る")
R("lip = ip(px, *LIP)\n","lip = ip(px, *LIP); lp_ = ip(px, (318, 1.5), (322, 3.5), (330, 6.5), (340, 9.5), (350, 13), (358, 17))\n")
R("*(px < 356)*(px > 317)*1.;","*(px < 358)*(px > 320.5)*(np.abs(x)/K < lp_-.9)*1.;")
R("'Jaw': (1.5+1.5*max(sin(p, .3), 0), 0, 0)","'Jaw': (1.2*max(sin(p, .3), 0), 0, 0)")
open(f,'w').write(s)
