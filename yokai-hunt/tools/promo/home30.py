"""Roblox の頁・ホームに載せる 30 秒（実機の録画だけ）。W=録画 A.mp4 B.mp4 P.mp4 と同じ名の wav（48k・2ch）の置き場 → W/home30.mp4
A 門と狩の一覧／B 一章の妖怪戦（障子の刀）／P 赤鬼戦（九尾）。
つなぎ目：録画の区切りの止まりゴマ（HOLE）は抜く。戦いの間は、曲の拍（0.6 秒）がずれない所で切る。せりふの途中では切らない。"""
import os, subprocess, numpy as np, cv2
from scipy.io import wavfile
W = os.environ['W']; R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); FPS = 30; SR = 48000; LEN = 30.
HOLE = dict(A=[], B=[(8.93, 9.14), (18.42, 18.61), (25.98, 26.18)], P=[(8.87, 9.04), (17.67, 17.88), (24.64, 24.84), (31.44, 31.64), (38.51, 38.74), (46.04, 46.24)])
# 元, 始め, 終わり, 入りの重ね（秒）, 重ね方, 音の重ね, 音量dB, ほか
C = [('P', 34.75, 36.10, .15, 'k', .05, 0, dict(aout=35.95)), ('A', 1.50, 2.80, .40, 's', .45, 9, {}), ('A', 3.75, 4.85, .15, 'x', .2, 9, {}), ('A', 9.65, 10.85, .15, 'x', .2, 9, dict(tail=1.1)),
     ('A', 17.15, 17.72, .30, 'x', .3, 9, dict(hold=.53)), ('B', 3.70, 4.97, .40, 's', .6, 0, {}), ('B', 9.15, 10.80, .15, 'x', .2, 0, {}), ('B', 16.80, 18.20, .12, 'x', .2, 0, {}), ('B', 19.50, 22.90, .10, 'x', .2, 0, {}),
     ('P', 3.05, 4.45, .40, 's', .6, 2, {}), ('P', 9.30, 10.54, .30, 'x', .4, 0, {}), ('P', 23.85, 25.70, .10, 'x', .2, 0, {}), ('P', 29.90, 31.34, .12, 'x', .2, 0, {}), ('P', 33.95, 34.75, .12, 'x', .2, 0, {}),
     ('P', 35.85, 39.30, .15, 'x', .12, 0, dict(tail=1.1)), ('P', 44.00, 46.55, .30, 'x', .4, 0, {}), ('P', 62.70, 64.25, .40, 's', .5, 2, dict(tail=.8)), ('P', 50.00, None, .45, 'x', .5, -99, dict(zoom=1))]
def tmap(k, s, n, dt):      # 止まりゴマを飛ばした、元の時刻の並び
    t = s+np.arange(n)*dt
    for a, b in HOLE[k]:
        if s < b: t = np.where(t >= a, t+(b-max(a, min(s, b)) if s > a else b-a), t)
    return t
def dur(k, s, e, o): return e-s-sum(b-a for a, b in HOLE[k] if s <= a and b <= e)+o.get('hold', 0)
D = [dur(k, s, e, o) if e else 0 for k, s, e, *_, o in C]; D[-1] = LEN-sum(D); T = np.round(np.cumsum([0]+D)*FPS)/FPS
def frames():
    F = {}; need = {}
    for i, (k, s, e, *_, o) in enumerate(C):
        nx = C[i+1][3] if i+1 < len(C) else 0; n = int(round((T[i+1]-T[i]+nx)*FPS))+1; t = tmap(k, s, n, 1/FPS)
        if 'hold' in o: t = np.minimum(t, e)
        q = np.round(t*FPS).astype(int); need[i] = q
    for k in 'ABP':
        want = set(int(j) for i, q in need.items() if C[i][0] == k for j in q); c = cv2.VideoCapture(f'{W}/{k}.mp4'); j = 0; w = int(c.get(3)); h = int(c.get(4)); z = w/1920
        while want and j <= max(want):
            ok = c.grab()
            if j in want: F[k, j] = c.retrieve()[1]
            j += 1
    return F, need
def look(f, zoom):
    z = f.shape[1]/1920; x, y, w, h = (340, 262, 980, 518) if zoom else (130, 0, 1680, 888); a = f[int(y*z):int((y+h)*z), int(x*z):int((x+w)*z)]; o = np.zeros((1080, 1920, 3), np.float32); o[32:1048] = cv2.resize(a, (1920, 1016), interpolation=cv2.INTER_AREA if a.shape[1] > 1920 else cv2.INTER_LANCZOS4); return o
E_ = lambda u: (lambda q: q*q*(3-2*q))(min(1, max(0, u)))
def slide(a, b, u):      # 場所が変わる所：横に流す。速い所ほど、横にぼかす。上下の黒は動かさない
    f = lambda q: 4*q**3 if q < .5 else 1-(2-2*q)**3/2
    p = min(1, max(0, f(u))); k = int(abs(f(min(1, u+.05))-f(max(0, u-.05)))*1920*.32)|1; x = int(round(p*1920)); o = np.concatenate([a[32:1048], b[32:1048]], 1)
    lo, hi = max(0, x-k), min(3840, x+1920+k); w = o[:, lo:hi]; w = cv2.blur(w, (k, 1), borderType=cv2.BORDER_REPLICATE) if k > 2 else w; r = np.zeros_like(a); r[32:1048] = w[:, x-lo:x-lo+1920]; return r
def video():
    F, need = frames(); lg = cv2.imread(f'{R}/tools/promo/play_logo.png', -1).astype(np.float32); la = lg[..., 3:]/255
    p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', '1920x1080', '-r', '30', '-i', '-', '-c:v', 'libx264', '-preset', 'fast', '-crf', '17', '-pix_fmt', 'yuv420p', f'{W}/v.mp4'], stdin=subprocess.PIPE); N = int(LEN*FPS)
    get = lambda i, t: look(F[C[i][0], int(need[i][min(len(need[i])-1, int(round((t-T[i])*FPS)))])], 'zoom' in C[i][7])
    for m in range(N):
        t = m/FPS; i = min(len(C)-1, int(np.searchsorted(T, t+1e-6, 'right'))-1); o = get(i, t); x, w = C[i][3], C[i][4]; u = (t-T[i]+1/FPS)/(x+1/FPS)
        if u < 1:
            if w == 'k': o = o*E_(u*2-1) if u >= .5 or i == 0 else get(i-1, t)*E_(1-u*2)      # いったん黒へ
            elif w == 's': o = slide(get(i-1, t), o, u)
            else: o = get(i-1, t)*(1-E_(u))+o*E_(u)
            if i == 0: o = get(0, t)*E_(.35+u)
        if i == len(C)-1: a = la*E_((t-T[i]-.45)/.55); o = o*(1-a)+lg[..., :3]*a
        o *= E_((LEN-t)/.35); p.stdin.write(np.clip(o+.5, 0, 255).astype(np.uint8).tobytes())
    p.stdin.close(); assert p.wait() == 0
def snd(n):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{R}/art/rbx/snd/{n}.ogg', '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout; return np.frombuffer(b, np.float32).reshape(-1, 2)
def audio():
    X = {}; out = np.zeros((int(LEN*SR)+SR*3, 2), np.float32); g = lambda d: 10**(d/20)
    for k in 'ABP':      # 止まりゴマの穴を、短く重ねてつなぐ
        X[k] = wavfile.read(f'{W}/{k}.wav')[1].astype(np.float32)/32768
    for i, (k, s, e, _, _, f, db, o) in enumerate(C):
        if db < -90: continue
        pre = min(f/2, T[i]); nx = o.get('tail', C[i+1][5]/2 if i+1 < len(C) else 0); L = T[i+1]-T[i]+pre+nx; n = int(L*SR); y = np.zeros((n, 2), np.float32); s0 = max(0, s-pre); a = s0; w = 0; x = X[k]
        for h0, h1 in HOLE[k]+[(1e9, 1e9)]:
            if h1 <= a or w >= n: continue
            if h0 <= a: a = h1; continue
            m = min(n-w, int((h0-a)*SR)); q = x[int(a*SR):int(a*SR)+m]; q = np.pad(q, ((0, m-len(q)), (0, 0))).copy(); c = int(.012*SR)
            if w: q[:c] *= np.linspace(0, 1, c)[:, None]
            if m < n-w: q[-c:] *= np.linspace(1, 0, c)[:, None]
            y[w:w+m] += q; w += m; a = h1
        t = np.arange(n)/SR; en = np.sin(np.clip(t/max(f, .02), 0, 1)*np.pi/2)
        if 'aout' in o: q = pre+o['aout']-s; en *= np.cos(np.clip((t-q+.25)/.25, 0, 1)*np.pi/2)
        else: q = nx+(pre if 'tail' not in o else 0); q = max(q, .1); en *= np.cos(np.clip((t-(L-min(q, 2*nx+1e-6 if 'tail' not in o else q)))/max(min(q, 2*nx+1e-6 if 'tail' not in o else q), .02), 0, 1)*np.pi/2)
        j = int((T[i]-pre)*SR); out[j:j+n] += y*en[:, None]*g(db)
    wd = snd('forest'); n = int(LEN*SR); c = SR; lp = wd[:-c].copy(); lp[:c] = lp[:c]*np.linspace(0, 1, c)[:, None]+wd[-c:]*np.linspace(1, 0, c)[:, None]; bed = np.tile(lp, (4, 1))[:n]; lv = np.interp(np.arange(n)/SR, [0, 1.2, 1.8, T[8]+2.9, T[9], T[10], T[16], T[17], LEN-.8, LEN], [0, .02, .10, .06, .22, .06, .10, .26, .2, 0]); out[:n] += bed*lv[:, None]
    for n_, t, v in (('bell', T[4]+.05, .22), ('soul', T[17]-.15, .5), ('bell', T[17]+.45, .34)): y = snd(n_); j = int(t*SR); y = y[:len(out)-j]; out[j:j+len(y)] += y*v
    for i in [i for i, c in enumerate(C) if c[4] == 's']: y = snd('swing_heavy'); j = int((T[i]+.06)*SR); out[j:j+len(y)] += y*.22      # 流れる音（ゲームの風切り）
    out = out[:n]; out[-int(.6*SR):] *= np.linspace(1, 0, int(.6*SR))[:, None]; out /= max(1, np.abs(out).max()); wavfile.write(f'{W}/a.wav', SR, (out*32767).astype(np.int16))
if __name__ == '__main__':
    print('つなぎ目', [round(float(t), 2) for t in T]); audio(); video()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{W}/v.mp4', '-i', f'{W}/a.wav', '-af', 'loudnorm=I=-16:TP=-3:LRA=12', '-ar', '48000', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-t', '30', '-movflags', '+faststart', f'{W}/home30.mp4'], check=True)
