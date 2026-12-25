"""嘆きの声。VOICEVOX の歌声（九州そら・麒ヶ島宗麟）に、自分で引いた節と揺れを歌わせ、太鼓・鐘・お堂の響きを重ねる（音は全部ここで作る）
VV=http://… python tools/wail.py 出す先"""
import io, json, os, sys, urllib.request, numpy as np, scipy.signal as sg, scipy.io.wavfile as wf
VV, OUT, R, FR = os.environ['VV'], sys.argv[1], 48000, 93.75
rng = np.random.default_rng(7)
def post(p, d): return urllib.request.urlopen(urllib.request.Request(VV+p, json.dumps(d).encode(), {'Content-Type': 'application/json'}), timeout=100).read()
hz = lambda m: 440*2**((np.asarray(m, float)-69)/12)
def sing(who, pts, vol, vib, seed=1, ph=None):
    """pts: (秒, 音の高さ) の折れ線を滑らかに。vib: (始まり, 深さ半音, 速さ)"""
    T = pts[-1][0]; n = int(T*FR); t = np.arange(n)/FR; m = np.interp(t, *zip(*pts)); m = sg.savgol_filter(m, 9, 2)
    g = np.random.default_rng(seed); w = np.interp(t, np.arange(0, T+.3, .28), g.normal(0, .09, len(np.arange(0, T+.3, .28))))
    for a, d, f in vib: k = np.clip((t-a)/1.1, 0, 1); sp = f*(1+.10*np.sin(1.3*t+seed)); m = m+k*d*np.sin(2*np.pi*np.cumsum(sp)/FR)
    m += w; v = np.interp(t, *zip(*vol))*(1+.05*np.sin(2*np.pi*5.1*t)); P = 12
    ph = ph or [('a', 1.)]; ln = [int(round(n*q)) for _, q in ph]; ln[-1] += n-sum(ln)
    q = dict(f0=[0.]*P+hz(m).tolist()+[0.]*P, volume=[0.]*P+v.tolist()+[0.]*P, phonemes=[dict(phoneme='pau', frame_length=P)]+[dict(phoneme=a, frame_length=l) for (a, _), l in zip(ph, ln)]+[dict(phoneme='pau', frame_length=P)], volumeScale=1., outputSamplingRate=R, outputStereo=False)
    r, x = wf.read(io.BytesIO(post(f'/frame_synthesis?speaker={who}', q))); return x/32768.
def hall(x, sec, dark, seed):
    n = int(sec*R); t = np.arange(n)/R; g = np.random.default_rng(seed); o = np.zeros(n)
    for lo, hi, k in ((60, 400, 1.), (400, 1500, .95), (1500, 4000, .62*dark), (4000, 9000, .34*dark)): o += sg.sosfilt(sg.butter(2, (lo, hi), 'band', fs=R, output='sos'), g.normal(0, 1, n))*np.exp(-6.9*t/(sec*k))
    o *= np.clip(t/.035, 0, 1); return sg.fftconvolve(x, o/np.sqrt((o**2).sum()))
def taiko(a=1.):
    t = np.arange(int(3*R))/R; f = 46+34*np.exp(-t*22); x = np.sin(2*np.pi*np.cumsum(f)/R)*np.exp(-t*2.1)+.35*np.sin(2*np.pi*np.cumsum(f*1.59)/R)*np.exp(-t*6); n = sg.sosfilt(sg.butter(2, 700, fs=R, output='sos'), rng.normal(0, 1, len(t)))*np.exp(-t*45); return a*(x+.5*n)
def bell(a=1., f=116.):
    t = np.arange(int(8*R))/R; return a*sum(k*np.sin(2*np.pi*f*r*t+p)*np.exp(-t*d) for r, k, d, p in ((.5, .5, .35, 0), (1, 1, .45, 1), (1.006, .7, .42, 2), (1.19, .35, .8, 0), (1.71, .4, 1.1, 1), (2.41, .3, 1.7, 2), (3.13, .16, 2.6, 0), (4.2, .1, 4, 1)))*np.clip(t/.004, 0, 1)
def put(o, x, at, k=1.): i = int(at*R); n = min(len(x), len(o)-i); o[i:i+n] += k*x[:n]
nrm = lambda x: x/np.abs(x).max()
def make(name, who, pts, vol, vib, L, low, far, boom, bl, ph=None):
    v = nrm(sing(who, pts, vol, vib, 1, ph)); v2 = nrm(sing(who, [(a, m-.06) for a, m in pts], vol, vib, 5, ph)); T = pts[-1][0]
    v = sg.sosfilt(sg.butter(2, 170, 'high', fs=R, output='sos'), v+.35*np.roll(v2, int(.03*R)))
    if far: v = sg.sosfilt(sg.butter(1, 2400, fs=R, output='sos'), v)
    lo = nrm(sing(3053, [(0, low), (T+1.4, low)], [(0, 0), (1.6, .16), (T, .16), (T+1.4, 0)], [(0, .05, 4.2)], 3, [('o', 1.)])); lo = sg.sosfilt(sg.butter(2, 900, fs=R, output='sos'), lo); lo5 = nrm(sing(3053, [(0, low+7), (T+1.2, low+7)], [(0, 0), (2.6, .1), (T, .1), (T+1.2, 0)], [], 4, [('u', 1.)]))
    out = []
    for s in (0, 1):
        o = np.zeros(int(L*R)); d = 0.55
        put(o, v, d, .20 if far else .42); put(o, hall(v, 5.2, .7 if far else 1., 10+s), d, 1.5 if far else .95)
        put(o, hall(lo, 4., .5, 20+s), .2, .55); put(o, hall(lo5, 4., .5, 30+s), .9, .22)
        for a, k in boom: put(o, taiko(), a, k); put(o, hall(taiko(), 3.4, .5, 40+s), a, k*.7)
        for a, k in bl: put(o, hall(bell(), 5., .6, 50+s), a, k)
        out.append(o)
    x = np.stack(out, 1); t = np.arange(len(x))/R; x *= (np.clip(t/.01, 0, 1)*np.clip((L-t)/2.6, 0, 1)**1.5)[:, None]; x = np.tanh(x/np.abs(x).max()*1.25)*.82
    wf.write(f'{OUT}/{name}.wav', R, (x*32767).astype(np.int16)); print(name, round(L, 1), 'rms', round(float(np.sqrt((x**2).mean())), 3), flush=True)
# 都節（レ・ミ♭・ソ・ラ・シ♭）。A：下からすくって頂へ、こぶしを回して、長く落ちる
A = [(0, 67), (.18, 69), (.42, 70.2), (.6, 74), (1.25, 74), (1.5, 75), (1.72, 74), (2.6, 74), (2.78, 72.6), (2.95, 74), (3.1, 70), (3.9, 69.9), (4.1, 69), (5.2, 69), (5.42, 70), (5.58, 69), (5.8, 67), (6.1, 63.2), (6.4, 62), (8.2, 62), (8.8, 60.5)]
Av = [(0, .05), (.3, .3), (.7, .75), (2.6, .8), (3.1, .55), (4.4, .6), (5.8, .45), (6.6, .35), (8., .16), (8.8, 0)]
P = [('a', .72), ('o', .28)]
W = [(1.8, .28, 5.3), (4.3, .4, 5.0), (6.7, .3, 4.5)]
make('wail', 3016, A, Av, W, 13., 50, False, [(.0, 1.), (6.3, .7)], [(.05, .25)], P)
make('wail_far', 3016, A, Av, W, 13., 50, True, [], [(.0, .35)], P)      # 霧の奥から
