import os; exec(open(os.environ['S']+'/e70.py').read())
f='tools/shogatsu_make.py'
ed(f,("def fabric(p, on, im):","def fabric(p, on, im, H0=None):"),("H = fill(H, on)\n    m = .55*crease","H = fill(H, on)\n    if H0 is not None: H = H0.astype(np.float32)\n    m = .55*crease"),
("dark = np.clip(1-.34*np.clip(cav, 0, 3)-.10*np.clip(-fine, 0, 2)-.22*np.clip(-lit, 0, 2), .14, 1); hi = np.clip(.30*np.clip(-cav, 0, 3)+.30*np.clip(lit, 0, 2)+.16*np.clip(fine, 0, 2), 0, 1.3)",
 "dark = np.clip(1-.42*np.clip(cav, 0, 3)-.06*np.clip(-fine, 0, 2)-.34*np.clip(-lit, 0, 2), .10, 1); hi = np.clip(.42*np.clip(-cav, 0, 3)+.42*np.clip(lit, 0, 2)+.07*np.clip(fine, 0, 2), 0, 1.5)"),
("(c*.55+A([20, 22, 24.])*(1-g*.6))","(c*(.55-.25*g)+A([19, 21, 22.])*(1-g*.7))"),
("return q, H*s/9*.65+m*.16+tw*.35","return q, H*s/9*.6+m*.09*(1-.6*g[..., 0])+tw*.22"),
("c = c*(1+.10*g*th)[..., None]; hg = hf+g*.34+.06*g*th","c = c*(1+.05*g*th)[..., None]; hg = hf+g*.26+.02*g*th"),
("A([31, 33, 33.])","A([27, 29, 29.])"),("r = .88-.36*m","r = .90-.28*m"),
("c, r, _, hg = karakusa(p, w, h, on, pos, nor); hg = hg*.6","""c, r, _, hg = karakusa(p, w, h, on, pos, nor); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); vv = yy/h; uu = xx/w+.05*np.sin(vv*4+1)+.018*noise(h, w, 60, 120); Hc = np.zeros((h, w), np.float32)
            for u0, w0, a0 in ((.06, .030, 3.2), (.17, .036, 5), (.29, .028, 3.8), (.40, .040, 5.6), (.53, .030, 4), (.64, .038, 5.4), (.76, .030, 4), (.87, .036, 5)): d_ = uu-u0-.05*np.sin(vv*3+u0*20)*vv; W_ = w0*(.55+.7*vv); Hc += a0*np.clip(vv/.25, .35, 1)*(np.exp(-(d_/np.where(d_ > 0, W_*1.2, W_*.5))**2)-.6*np.exp(-((d_+W_)/(W_*.5))**2))
            im = np.zeros((h, w, 5)); im[..., :3] = np.broadcast_to(c, (h, w, 3)); c, hf = fabric(p, on, im, Hc); hg = hg*.5+hf"""))
g='tools/shogatsu_fold.py'
ed(g,("r.uniform(5, 8), r.uniform(2.6, 4.2), 0))","r.uniform(6, 9.5), r.uniform(3.6, 5.8), 0))"),
("((48, 662), 7, 2.6), ((36, 628), 8, 3.4), ((46, 596), 8, 3.6), ((64, 572), 7, 3.2)","((42, 662), 8, 4.2), ((26, 624), 10, 5.4), ((34, 588), 10, 5.6), ((60, 562), 8, 4.8)"),
("s*.10), 9, 2.2, 1))","s*.10), 11, 4.0, 1))"),("-s*.08), 8, 1.7, 1))","-s*.08), 9, 3.0, 1))"),
(".06), 9, 2.6, 1), (arc((14","  .06), 10, 4.2, 1), (arc((14"),("-.07), 9, 2.6, 1)","-.07), 10, 4.2, 1)"),
("7, 5.0, 2))","7, 7.0, 2))"),("8, 2.2, 1))","9, 3.6, 1))"))
