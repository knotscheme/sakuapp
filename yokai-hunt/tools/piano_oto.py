"""古いピアノの一音を、計算だけで作る。python tools/piano_oto.py 出力先 → pf.ogg と、子守唄の見本 pf_mihon.m4a"""
import numpy as np, sys
from taiko_oto import SR, bp, lp, hp, room, out, R
def pf(f=523.25, s=3.2):      # 少し調子のずれた、三本の弦。木の胴と、槌の当たり
    t = np.arange(int(s*SR))/SR; y = np.zeros_like(t); B = 4.2e-4
    for c, g in ((0, 1.), (4.5, .8), (-6., .62)):      # セント
        for n in range(1, 13):
            h = f*2**(c/1200)*n*np.sqrt(1+B*n*n)
            if h < 11000: y += g*np.sin(2*np.pi*h*t+R.random()*6.28)*(np.sin(np.pi*n/7.3)/(n*np.sin(np.pi/7.3)) if n%7 else .03)*(.72*np.exp(-t*(1.5+.62*n))+.28*np.exp(-t*(.55+.22*n)))
    w = R.standard_normal(len(t)); y += .55*bp(w, 260, 900)*np.exp(-t*42)+.20*bp(w, 1500, 4200)*np.exp(-t*120)
    return lp(y*np.minimum(t/.002, 1), 5200)
if __name__ == '__main__':
    S = (sys.argv[1] if len(sys.argv) > 1 else '.')+'/'; d = out(S+'pf.ogg', room(pf(), 1.4, .30, 3000), .85)
    T = (1, 1.1225, 1.2599, 1.4983, 1.6818); U = ((3, 1), (5, 1), (4, 2), (2, 1), (1, 2), (0, 1), (3, 1), (5, 1), (4, 1), (3, 1), (2, 3), (0, 1), (1, 1), (2, 1), (3, 2), (2, 1), (1, 3), (0, 2))
    m = np.zeros(int((sum(b for _, b in U)*.5+4)*SR)); k = 0.
    for n, b in U:
        if n: p = T[n-1]; q = np.interp(np.arange(int(len(d)/p))*p, np.arange(len(d)), d); i = int(k*SR); q = q[:len(m)-i]; m[i:i+len(q)] += q*.6
        k += b*.5
    out(S+'pf_mihon.m4a', np.tanh(m), .9); o = lambda x: round(20*np.log10(np.sqrt((x[:SR//2]**2).mean())), 1); print(round(len(d)/SR, 2), '全体', o(d), 'スマホ相当(200Hz以上)', o(hp(d, 200, 4)))
