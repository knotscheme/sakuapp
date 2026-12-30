"""音を計算だけで作る（外から取ってこない）。python tools/rbx_sound.py → art/rbx/snd/*.ogg"""
import os, sys, subprocess, numpy as np, imageio_ffmpeg, wave
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
SR = 44100; OUT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/snd'; os.makedirs(OUT, exist_ok=True); R = np.random.default_rng(3)
t_ = lambda s: np.arange(int(s*SR))/SR; noise = lambda s: R.normal(0, 1, int(s*SR)); bp = lambda x, a, b, o=2: sosfilt(butter(o, [a, b], 'band', fs=SR, output='sos'), x); lp = lambda x, a, o=2: sosfilt(butter(o, a, fs=SR, output='sos'), x); hp = lambda x, a, o=2: sosfilt(butter(o, a, 'high', fs=SR, output='sos'), x)
def mix(n, *p):
    o = np.zeros(int(n*SR))
    for at, x in p: i = int(at*SR); m = min(len(x), len(o)-i); o[i:i+m] += x[:m]
    return o
def room(x, s=1.2, w=.25, dark=2600): k = lp(noise(s), dark)*np.exp(-t_(s)*5.5/s); k /= np.sqrt((k**2).sum()); n = len(x)+len(k)-1; return np.pad(x, (0, n-len(x)))+w*fftconvolve(x, k)
def save(n, x, pk=.85, loop=False):
    if sys.argv[1:] and n not in sys.argv[1:]: return      # 名を挙げると、その音だけ作り直す
    x = x-x.mean(); x = np.tanh(x/np.abs(x).max()*1.3); x = x/np.abs(x).max()*pk
    if not loop: f = int(.03*SR); x[-f:] *= np.linspace(1, 0, f)
    p = f'{OUT}/{n}.wav'; w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '5', p[:-3]+'ogg'], check=True); os.remove(p); print(n, round(len(x)/SR, 2))
def ring(fs, s, d, a=None): t = t_(s); return sum((a[i] if a else 1/(i+1)**.5)*np.sin(2*np.pi*f*t+i)*np.exp(-t*d*(1+.35*i)) for i, f in enumerate(fs))
def thump(f0, f1, s, d): t = t_(s); return np.sin(2*np.pi*np.cumsum(f1+(f0-f1)*np.exp(-t*28))/SR)*np.exp(-t*d)
def wind(s, f0, f1, k=1.): t = t_(s); e = np.sin(np.pi*np.clip(t/s, 0, 1))**2.2; x = noise(s); lo, hi = bp(x, f0, f0*2.2), bp(x, f1, f1*2.2); return (lo*(1-e)+hi*e*k)*e
def taiko(v=1., f=62): t = t_(1.3); return v*(thump(f*2.3, f, 1.3, 5.5)+.35*lp(noise(1.3), 900)*np.exp(-t*60)+.18*np.sin(2*np.pi*f*1.59*t)*np.exp(-t*9))
# 見切り：鋼が鳴り、低い一打が腹に響き、澄んだ余韻が残る
save('parry', room(mix(2.2, (0, .9*ring((2093, 3140, 4460, 5870, 7900), 2., 5.5)), (.004, .55*ring((1046.5, 1568, 2637), 2.1, 2.6)), (0, 1.2*hp(noise(.05), 3000)*np.exp(-t_(.05)*90)), (0, 1.1*thump(210, 58, .6, 9))), 1.6, .4, 5000))
save('swing', wind(.30, 700, 2100)); save('swing_heavy', wind(.42, 420, 1500)+.4*wind(.42, 2600, 5200)); save('club', wind(.75, 90, 420)*1.6+.3*wind(.75, 500, 900))
save('cut', room(mix(.5, (0, hp(noise(.16), 1800)*np.exp(-t_(.16)*34)), (.008, 1.1*lp(noise(.3), 700)*np.exp(-t_(.3)*22)), (0, .8*thump(180, 70, .3, 18))), .5, .15)); save('cut_heavy', room(mix(.9, (0, 1.2*hp(noise(.22), 1500)*np.exp(-t_(.22)*22)), (.01, 1.5*lp(noise(.5), 600)*np.exp(-t_(.5)*12)), (0, 1.4*thump(170, 48, .6, 9))), .8, .25))
cr = np.zeros(int(1.6*SR)); [cr.__setitem__(slice(i, i+400), cr[i:i+400]+R.uniform(.2, 1)*R.normal(0, 1, 400)*np.exp(-np.arange(400)/60)) for i in (np.abs(R.exponential(.22, 90))*SR).astype(int) if i+400 < len(cr)]
save('slam', room(mix(2., (0, 1.8*thump(150, 34, 1.6, 4)), (0, 1.3*lp(noise(1.2), 420)*np.exp(-t_(1.2)*6)), (0, .8*bp(noise(.2), 800, 3000)*np.exp(-t_(.2)*30)), (.02, .5*bp(cr, 500, 4200)), (0, .35*ring((311, 523, 817), .8, 9))), 1.6, .4, 1500)); save('stomp', room(mix(1.6, (0, 1.8*thump(110, 30, 1.4, 5)), (0, 1.1*lp(noise(.9), 300)*np.exp(-t_(.9)*8)), (.02, .3*bp(cr, 400, 2600))), 1.4, .35, 1000)); save('crack', room(mix(1.5, (0, 1.2*bp(cr, 300, 3200)), (0, .9*thump(120, 36, 1., 6))), 1., .3))
# 引きずり（輪）：石と鉄がこすれる
def looped(x, m=.4): k = int(m*SR); w = np.linspace(0, 1, k); y = x[:-k].copy(); y[:k] = y[:k]*np.sqrt(w)+x[-k:]*np.sqrt(1-w); return y
n = 3.4; g = noise(n); e = .55+.45*np.clip(lp(noise(n), 9)*22, -1, 1.4); save('drag', looped((lp(g, 260)*2.2+bp(g, 900, 2300)*.38*e+.10*bp(noise(n), 3300, 5200)*np.clip(e, 0, 2)**2)*e), .8, True)
# 咆哮：低い声帯の列に、割れた息と、下の倍音
s = 2.3; t = t_(s); f = 58+34*np.sin(np.pi*np.clip(t/1.9, 0, 1))**.7+5*np.sin(t*37)+3*lp(noise(s), 14)*12; ph = np.cumsum(f)/SR; src = (2*(ph % 1)-1)+.7*(2*((ph*.5) % 1)-1)+.35*noise(s)*(.5+.5*np.sin(2*np.pi*ph)); v = sum(a*bp(src, c*.82, c*1.22) for c, a in ((330, 1.6), (640, 1.3), (1150, .7), (2500, .35)))+.8*lp(src, 160); save('roar', room(np.tanh(v*1.6)*np.clip(t/.14, 0, 1)*np.clip((s-t)/.9, 0, 1), 2.2, .5, 1800)); s = .8; t = t_(s); ph = np.cumsum(74-26*t/s+5*np.sin(t*50))/SR; src = 2*(ph % 1)-1+.4*noise(s); save('grunt', room(np.tanh(1.5*(1.4*bp(src, 280, 460)+bp(src, 600, 900)+.6*lp(src, 170)))*np.clip(t/.03, 0, 1)*np.exp(-t*4), .9, .3))
save('step', mix(.22, (0, .8*lp(noise(.2), 520)*np.exp(-t_(.2)*42)), (.012, .35*bp(noise(.18), 1800, 5200)*np.exp(-t_(.18)*30))), .5); save('oni_step', room(mix(.7, (0, 1.4*thump(95, 36, .6, 11)), (0, .6*lp(noise(.4), 300)*np.exp(-t_(.4)*18))), .7, .25, 900), .8)
save('hurt', mix(.45, (0, 1.2*thump(190, 60, .4, 13)), (0, .9*lp(noise(.3), 900)*np.exp(-t_(.3)*20)))); save('draw', room(mix(1.1, (0, .5*wind(.36, 2400, 6200)), (.30, .55*ring((2349, 3520, 5274), .9, 5.5))), .8, .2, 6000), .6); save('sheathe', mix(.6, (0, .35*wind(.35, 1500, 3600)), (.36, .9*thump(900, 420, .12, 50)), (.36, .4*hp(noise(.04), 2500)*np.exp(-t_(.04)*120))), .55); save('dodge', wind(.34, 300, 1100), .5)
save('drink', mix(.9, *[(i*.26, .8*thump(520-60*i, 230, .13, 24)) for i in range(3)]), .5); save('bell', room(ring((196, 392.6, 587, 931, 1318), 5., .9, [1, .7, .45, .3, .2]), 3., .4, 3000), .7); save('break', room(mix(1.3, (0, 1.2*bp(cr, 1200, 6000)), (0, .9*ring((830, 1410, 2230), 1., 8)), (0, 1.1*thump(200, 60, .5, 10))), 1., .3))
# 落ち葉の道を踏む：踵の重み、葉の砕け、つま先の擦れ。四つを混ぜて使う
def crunch(s, n, a, b, d): x = np.zeros(int(s*SR)); [x.__setitem__(slice(i, i+k), x[i:i+k]+R.uniform(.15, 1)**2*R.normal(0, 1, k)*np.exp(-np.arange(k)/(k*.22))) for i, k in ((int(min(s-.03, abs(R.normal(0, d)))*SR), int(R.uniform(.0015, .012)*SR)) for _ in range(n))]; return bp(x, a, b)
for i in range(4): save(f'leaf{i+1}', mix(.42, (0, .55*lp(noise(.2), 240, 3)*np.exp(-t_(.2)*30)), (0, .5*thump(105, 58, .12, 34)), (.004, 1.5*crunch(.2, 60, 700, 6800, .045)), (.10+.02*i, .75*crunch(.22, 46, 1100, 7600, .05))), .6)
# 溜め：低い唸りと、刀身の鳴り（輪）。速さを上げて使う / 段が上がる合図
n = 3.2; t = t_(n); save('charge', looped(.9*np.sin(2*np.pi*55*t+1.2*np.sin(2*np.pi*3*t))+.5*np.sin(2*np.pi*110.4*t)*(.7+.3*np.sin(2*np.pi*5*t))+.30*bp(noise(n), 300, 900)*2+.10*np.sin(2*np.pi*1244*t)*(.6+.4*np.sin(2*np.pi*7*t))+.06*np.sin(2*np.pi*2489*t+2*np.sin(2*np.pi*4*t))), .7, True)
n = 2.6; t = t_(n); e = np.clip(t/.10, 0, 1)*np.exp(-t*1.15); fl = .65+.35*np.clip(lp(noise(n), 11)*30, -1, 1); save('soul', room((lp(noise(n), 420)*2.0+bp(noise(n), 500, 1700)*.8)*e*fl+.10*crunch(n, 90, 1200, 6000, .9)*np.exp(-t*.6)+.10*np.sin(2*np.pi*(392+6*np.sin(2*np.pi*4*t))*t)*np.exp(-t*1.4)*np.clip(t/.4, 0, 1), 1.6, .35, 3000), .7)      # 青い炎
save('kin', room(mix(1.5, (0, ring((2489, 3951, 5587, 7459, 9956), 1.4, 5)), (0, .5*hp(noise(.02), 5000)*np.exp(-t_(.02)*200))), 1.2, .35, 8000), .7)
# 木魚：うつろな木の胴 / 鈴：小さな玉が震え、澄んで残る / 水しぶき / 流れる水（輪）/ 蝦蟇の声
save('mokugyo', room(mix(.7, (0, 1.2*thump(330, 214, .4, 17)), (0, .6*ring((214, 437, 702), .4, 20)), (0, .5*bp(noise(.03), 500, 2400)*np.exp(-t_(.03)*120))), .9, .22, 1500), .8)
save('suzu', room(mix(2.4, *[(i*.055+.012*(i % 2), (.9-.12*i)*ring((1244, 2510, 3390, 5120), 2., 3.2+1.2*(i > 0), [1, .5, .34, .18])) for i in range(5)], (0, .3*hp(noise(.03), 4000)*np.exp(-t_(.03)*120))), 2.2, .45, 5200), .7)
def drops(s, n, f0, f1): return mix(s, *[(R.uniform(0, s-.12), R.uniform(.2, 1)*(lambda q, f: np.sin(2*np.pi*np.cumsum(f*(1+2.2*q/.09))/SR)*np.exp(-q*46))(t_(.09), R.uniform(f0, f1))) for _ in range(n)])
save('splash', mix(1.1, (0, 1.1*bp(noise(.7), 300, 2600)*np.exp(-t_(.7)*8)*np.clip(t_(.7)/.02, 0, 1)), (0, .9*thump(140, 60, .3, 14)), (.08, .5*drops(1., 34, 420, 1300)*np.exp(-t_(1.)*2.5))))
n = 6.4; save('water', looped(lp(noise(n), 420)*1.1+bp(noise(n), 500, 2200)*.35*(.7+.3*np.clip(lp(noise(n), 2)*30, -1, 1))+.5*drops(n, 210, 260, 900), .6), .6, True)
s = 1.5; t = t_(s); g = np.clip(np.sin(2*np.pi*11.5*t), 0, 1)**.6*np.sin(np.pi*np.clip(t/1.3, 0, 1))**.5; f = 62+16*np.sin(np.pi*t/s); src = 2*(np.cumsum(f)/SR % 1)-1+.25*noise(s); save('croak', room(sum(a*bp(src, c*.8, c*1.25) for c, a in ((190, 1.), (420, .8), (860, .35)))*g, 1.2, .3, 1400), .85)
# 斬る音。風を裂く高い擦れ → 刃が布と骨を断つ「ザシュッ」（中心の高さが落ちていく、ざらついた裂け）→ 刀身の細い余韻。殴る音に聞こえる低い打撃は入れない
def sweepn(s, f0, f1, k, w=1.7):      # 中心の周波数が f0→f1 へ落ちる雑音
    x = noise(s); n = 96; X = np.zeros(len(x)+2048); h = np.hanning(1024)
    for a in range(0, len(x)-1024, 256):
        t = a/SR; f = f1+(f0-f1)*np.exp(-t*k); F = np.fft.rfft(x[a:a+1024]*h); q = np.fft.rfftfreq(1024, 1/SR); F *= np.exp(-.5*(np.log(np.maximum(q, 1)/f)/np.log(w))**2); X[a:a+1024] += np.fft.irfft(F)*h
    return X[:len(x)]
def tear(s, f0, f1, k, d, gr=300):      # 裂け：細かい粒が続けて切れていく
    t = t_(s); x = sweepn(s, f0, f1, k); g = np.zeros(len(t)); p = 0.
    while p < s-.01: i = int(p*SR); m = min(len(g)-i, int(.012*SR)); g[i:i+m] = np.maximum(g[i:i+m], R.uniform(.35, 1)*np.exp(-np.arange(m)/(SR*.0032))); p += R.uniform(.5, 1.6)/gr
    return x/np.abs(x).max()*(.35+.65*g)*np.exp(-t*d)*np.clip(t/.0015, 0, 1)
def steelring(s, f, d, k=1.): t = t_(s); return k*sum(a*np.sin(2*np.pi*f*r*t*(1+.002*np.sin(2*np.pi*5*t))+i)*np.exp(-t*d*(1+.4*i)) for i, (r, a) in enumerate(((1, 1), (1.47, .6), (2.09, .5), (2.76, .35), (3.6, .2))))
for i, (f, d) in enumerate(((7600, 17), (6600, 15), (8600, 19), (7100, 16))):
    hs = sweepn(.12, 9500, 5200, 20)*np.exp(-t_(.12)*26)
    save(f'zan{i+1}', room(mix(.62, (0, .55*hs/np.abs(hs).max()), (.018, 1.0*tear(.34, f, 1500+90*i, 13, d)), (.022, .85*tear(.26, 1900, 520, 14, 17, 150)), (.02, .30*lp(noise(.2), 240)*np.exp(-t_(.2)*24)*np.clip(t_(.2)/.012, 0, 1)), (.012, steelring(.5, 2850+170*i, 13, .10))), .7, .16, 5200), .82)
for i, f in enumerate((6400, 5600)):
    hs = sweepn(.16, 9000, 3800, 16)*np.exp(-t_(.16)*18)
    save(f'zanb{i+1}', room(mix(1.15, (0, .6*hs/np.abs(hs).max()), (.02, 1.1*tear(.62, f, 900, 7.5, 7.5, 240)), (.03, 1.0*tear(.5, 1700, 380, 9, 9, 120)), (.085, .7*tear(.42, 4200, 700, 9, 11, 150)), (.03, .42*lp(noise(.3), 260)*np.exp(-t_(.3)*14)), (.015, steelring(1., 2090+120*i, 6.5, .15))), 1.2, .24, 4600), .86)
save('block', room(mix(.9, (0, steelring(.8, 1480, 8, .8)), (0, .8*hp(noise(.03), 2600)*np.exp(-t_(.03)*140)), (0, .5*thump(260, 120, .2, 22))), .9, .22, 4200), .8)
# 大物の雄叫び。妖怪ごとに、喉の形・息・響きを変える
def voice(f, F, br=.35, sub=.6, jit=.05, seed=1):      # f: 声帯の高さ（列）, F: 喉の響き [(Hz, 強さ)]（列でもよい）
    g = np.random.default_rng(seed); n = len(f); w = np.interp(np.arange(n), np.arange(0, n+900, 900), g.normal(0, jit, len(np.arange(0, n+900, 900)))); ph = np.cumsum(f*(1+w))/SR
    src = (2*(ph % 1)-1)+sub*(2*((ph*.5) % 1)-1)+br*g.normal(0, 1, n)*(.4+.6*np.clip(np.sin(2*np.pi*ph), 0, 1)); return sum(a*bp(src, c*.8, c*1.25) for c, a in F), src
pt = lambda t, *q: np.interp(t, *zip(*q))
nm = lambda x: x/np.abs(x).max()
# 赤鬼：腹の底から、割れるまで張り上げる
s = 3.; t = t_(s); f = pt(t, (0, 46), (.35, 60), (.9, 104), (1.7, 98), (2.4, 66), (3, 44)); e = pt(t, (0, 0), (.12, .55), (.7, 1), (1.8, .95), (2.7, .25), (3, 0)); v, q = voice(f, ((290, 1.5), (610, 2.2), (1150, 2.4), (2600, 2.2)), .55, .9, .07)
save('roar_oni', room(np.tanh(2.6*nm(v*e))*.8+.8*nm(lp(q, 130)*e)+.25*bp(noise(s), 700, 2600)*e**3*.5, 2.6, .36, 2600), .92)
# 大天狗：山にこだまする、鋭い一声と、低い哄笑
s = 3.4; t = t_(s); f = pt(t, (0, 330), (.10, 620), (.35, 880), (.9, 790), (1.25, 420), (1.3, 420), (3.4, 300)); e = pt(t, (0, 0), (.04, .8), (.3, 1), (.95, .8), (1.3, 0), (3.4, 0)); v, _ = voice(f, ((900, 1.), (1750, 1.3), (3100, .8)), .7, .5, .035)
la = np.zeros(len(t))
for i in range(6): a = 1.35+.23*i+.012*i*i; u = t-a; la += np.where((u > 0) & (u < .19), np.sin(np.pi*np.clip(u/.19, 0, 1))**.6*(1-.11*i), 0)
v2, q2 = voice(pt(t, (0, 150), (1.35, 168), (3., 104), (3.4, 90))*(1+.12*la), ((520, 1.4), (1050, 1.2), (2500, .5)), .3, .7, .03, 4); x = .75*nm(v*e)+.9*nm(np.tanh(2*nm(v2*la)))+.5*nm(lp(q2, 170)*la)
r1 = np.zeros(int(5.*SR)); r1[:len(x)] += x; [r1.__setitem__(slice(int(d*SR), int(d*SR)+len(x)), r1[int(d*SR):int(d*SR)+len(x)]+k*lp(x, c)) for d, k, c in ((.42, .34, 2200), (.93, .18, 1300))]; save('roar_tengu', room(r1, 2.8, .4, 2400), .9)
# 牛鬼：井戸の底で鳴るような、長い牛の声。二つの喉がわずかにずれて唸り、末で裏返る
s = 3.8; t = t_(s); f = pt(t, (0, 58), (.5, 72), (1.4, 84), (2.4, 80), (2.9, 118), (3.15, 96), (3.8, 50)); e = pt(t, (0, 0), (.35, .7), (1.2, 1), (2.6, .9), (3., .75), (3.8, 0)); v, q = voice(f, ((210, 1.6), (430, 2.2), (820, 2.0), (1900, 1.5)), .22, .5, .02); v2, _ = voice(f*1.035, ((190, 1.5), (390, 1.2), (2500, .15)), .4, .8, .03, 9)
save('roar_ushioni', room(np.tanh(1.7*nm(v*e))+.6*nm(v2*e)+.55*nm(lp(q, 110)*e)+.2*nm(bp(noise(s), 250, 900)*e), 3.4, .55, 1500), .92)
# 絡新婦：細く美しい女の声が、二度目で、幾つもに裂ける。糸を引き絞る軋みが、その下に重なる
s = 3.9; t = t_(s); f = pt(t, (0, 300), (.25, 420), (.9, 455), (1.35, 400), (1.42, 520), (1.8, 860), (2.7, 800), (3.3, 520), (3.9, 330)); e = pt(t, (0, 0), (.2, .32), (.9, .42), (1.32, .18), (1.45, .5), (1.75, 1), (2.8, .85), (3.4, .3), (3.9, 0)); sp = np.clip((t-1.4)/.4, 0, 1)
v, _ = voice(f*(1+.012*np.sin(2*np.pi*5.4*t)), ((700, 1.2), (1250, 1.3), (2900, .9)), .22, .15, .012, 11); v2, _ = voice(f*.749, ((620, 1.2), (1500, 1.3), (3400, .8)), .6, .8, .05, 12); v3, q3 = voice(f*.25, ((240, 1.4), (560, 1.6), (1300, 1.)), .5, .9, .06, 13)
st = np.sin(2*np.pi*np.cumsum(pt(t, (0, 150), (1.5, 210), (3.9, 90)))/SR); gr = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 14), (1.5, 34), (3.9, 11)))/SR), 0, 1)**8; ck = bp(gr*noise(s), 900, 3600)
save('roar_jorogumo', room(.9*nm(v*e)+sp*(.8*np.tanh(2*nm(v2*e))+.75*np.tanh(2*nm(v3*e)))+.32*nm(ck*e)+.12*st*e+.35*nm(lp(q3, 140)*e)*sp, 3.2, .5, 2600), .9)
# 土蜘蛛：土の底から、岩をこするように唸り、牙を打ち鳴らす
s = 3.2; t = t_(s); f = pt(t, (0, 34), (.5, 48), (1.3, 62), (2.2, 50), (3.2, 30)); e = pt(t, (0, 0), (.3, .6), (1., 1), (2.1, .9), (3.2, 0)); v, q = voice(f, ((130, 1.8), (330, 1.8), (700, 1.5), (1500, 1.2)), .8, 1., .08, 21); x = np.tanh(2.4*nm(v*e))+.6*nm(lp(q, 100)*e)+.5*nm(bp(noise(s), 180, 900)*e*(.5+.5*np.sin(2*np.pi*np.cumsum(f*.5)/SR)))
for i in range(9): k = int((.25+.16*i+.02*(i%3))*SR); u = t_(.07); x[k:k+len(u)] += .55*np.exp(-u*70)*bp(noise(.07), 900, 3800)*5
save('roar_tsuchigumo', room(x, 2.6, .42, 1700), .92)
# 大蝦蟇：腹を膨らませ、泡の連なりのように太く鳴く
s = 2.8; t = t_(s); rt = pt(t, (0, 7), (.6, 15), (1.6, 19), (2.8, 9)); g = np.clip(np.sin(2*np.pi*np.cumsum(rt)/SR), 0, 1)**.45; e = pt(t, (0, 0), (.25, .6), (1.1, 1), (2., .9), (2.8, 0)); v, q = voice(pt(t, (0, 40), (1.2, 58), (2.8, 36)), ((150, 1.4), (360, 2.2), (760, 2.2), (1700, 1.4)), .3, 1., .04)
save('roar_gama', room(np.tanh(2*nm(v*e*g))+.6*nm(lp(q, 100)*e*g)+.16*nm(drops(s, 60, 180, 520)*e), 2., .32, 2000), .9)
# 一本だたら：ふいごの息と、焼けた鉄を打つ響きが混じる、しゃがれ声
s = 2.6; t = t_(s); f = pt(t, (0, 70), (.3, 96), (1., 88), (1.9, 70), (2.6, 52)); e = pt(t, (0, 0), (.08, .9), (.9, 1), (1.7, .7), (2.6, 0)); v, q = voice(f*(1+.10*np.sin(2*np.pi*27*t)), ((400, 1.), (830, 1.4), (1500, 1.1), (3300, .5)), 1.1, 1., .08)
save('roar_datara', room(mix(3., (0, np.tanh(2.4*nm(v*e))*.8), (0, .5*nm(bp(noise(s), 300, 1400)*e*(.6+.4*np.sin(2*np.pi*3.1*t)))), (.10, steelring(1.6, 640, 3.2, .16)), (1.12, steelring(1.4, 590, 3.6, .12))), 2., .4, 1900), .9)
# 鎌鼬：風の笛に、刃をこすり合わせる甲高い鳴き声
s = 2.; t = t_(s); f = pt(t, (0, 900), (.12, 1500), (.5, 1250), (.62, 1700), (1.1, 1350), (2., 700))*(1+.05*np.sin(2*np.pi*31*t)); e = pt(t, (0, 0), (.04, 1), (.45, .7), (.58, .2), (.64, 1), (1.2, .6), (2, 0)); v, _ = voice(f, ((1500, 1.), (2900, 1.2), (4600, .7)), .8, .5, .03)
save('roar_kamaitachi', room(.8*nm(v*e)+.5*nm(wind(s, 500, 2600))+.35*nm(voice(f*.25, ((420, 1.), (900, .8)), .4, .8, .05, 6)[0]*e), 1.8, .35, 3600), .88)
# 千年狐：夜の山にひびく、長く伸びる遠吠え。底に低い唸り、息の終わりがかすれて割れる
s = 3.2; t = t_(s); f = pt(t, (0, 170), (.22, 300), (.55, 470), (1.3, 505), (1.9, 470), (2.4, 380), (3.2, 210))*(1+.016*np.sin(2*np.pi*5.2*t)*np.clip(t-.6, 0, 1)); e = pt(t, (0, 0), (.10, .55), (.5, 1), (1.7, .95), (2.4, .5), (3.2, 0))
v, _ = voice(f, ((520, 1.6), (1050, 1.5), (2500, .7)), .28, .35, .012, 31); v2, q2 = voice(f*.25, ((190, 1.7), (480, 1.8), (1150, 1.2)), .6, 1., .07, 32); v3, _ = voice(f*1.498, ((900, 1.), (2100, .9)), .5, .3, .02, 33)
save('roar_kitsune', room(.95*nm(v*e)+.75*np.tanh(2.2*nm(v2*e))+.22*nm(v3*e*pt(t, (0, 0), (.5, .4), (1.6, 1), (2.6, 1), (3.2, 0)))+.30*nm(lp(q2, 130)*e)+.14*nm(bp(noise(s), 1200, 5200)*e**2), 3.4, .5, 2600), .92)
# 里の音：篝火（輪）、鉄釜の煮える音（輪）、風鈴、遠い篠笛と三味線（輪）
def ks(f, s_, d=.996, a=900):
    N = int(SR/f); y = lp(np.r_[R.uniform(-1, 1, N), np.zeros(N)], a*3)[:N]; o = np.zeros(int(s_*SR))
    for i in range(0, len(o), N): m_ = min(N, len(o)-i); o[i:i+m_] = y[:m_]; y = d*.5*(y+np.roll(y, 1))
    return o/np.abs(o).max()
if not sys.argv[1:] or set(sys.argv[1:]) & {'fire', 'pot', 'furin', 'fue'}:
    n = 9.4; e = lp(noise(n), 1.2); e = .7+.3*e/np.abs(e).max(); x = lp(noise(n), 420)*.55*e+bp(noise(n), 700, 2600)*.05*e
    for _ in range(95): L_ = R.uniform(.004, .03); x += mix(n, (R.uniform(0, n-.1), R.uniform(.1, 1)**2.2*3.2*bp(noise(L_+.02), R.uniform(900, 2200), R.uniform(3500, 7000))*np.exp(-t_(L_+.02)/L_*3)))
    save('fire', looped(x, .6), .55, True)
    n = 7.4; x = lp(noise(n), 300)*.10
    for _ in range(170): f = R.uniform(170, 420); L_ = R.uniform(.03, .08); q = t_(L_); x += mix(n, (R.uniform(0, n-.1), R.uniform(.2, 1)*np.sin(2*np.pi*np.cumsum(f*(1+1.2*q/L_))/SR)*np.sin(np.pi*q/L_)**2))
    save('pot', looped(x, .6), .4, True)
    x = ring((2790, 5480, 7930), 2.8, 1.9, [1, .34, .12]); save('furin', room(mix(3., (0, x), (.23, .55*x[:int(2.6*SR)]), (.61, .3*x[:int(2.2*SR)])), 1.6, .25, 5200), .5)
    # 都節の、ゆっくりした節。遠くの稽古のように、薄く響かせる
    B = .62; N_ = dict(D=293.7, Eb=311.1, G=392., A=440., Bb=466.2, d=587.3, eb=622.3, g=784.); T = 48*B
    def fue(f, L_, f0=None):
        q = t_(L_); vib = 1+.010*np.sin(2*np.pi*5.1*q)*np.clip((q-.35)/.5, 0, 1); g = np.full_like(q, f) if f0 is None else f+(f0-f)*np.exp(-q*22); ph = 2*np.pi*np.cumsum(g*vib)/SR; env = np.clip(q/.09, 0, 1)*np.clip((L_-q)/.22, 0, 1)*(.8+.2*np.sin(np.pi*q/L_)); return (np.sin(ph)+.32*np.sin(2*ph+.4)+.10*np.sin(3*ph)+.05*bp(noise(L_), f*.9, f*3.)[:len(q)])*env
    mel = ((0, 'A', 3), (3, 'Bb', 1), (4, 'A', 2), (6, 'G', 1), (7, 'A', 4), (12, 'd', 3), (15, 'Bb', 1), (16, 'A', 2), (18, 'G', 1), (19, 'Eb', 1), (20, 'D', 4), (26, 'D', 1), (27, 'Eb', 1), (28, 'G', 3), (31, 'A', 1), (32, 'Bb', 2), (34, 'A', 1), (35, 'G', 1), (36, 'A', 5), (43, 'G', 1), (44, 'Eb', 1), (45, 'D', 3)); ev = []; last = None
    for b, k, L_ in mel: ev.append((b*B, .5*fue(N_[k]*2, L_*B*.97, last))); last = N_[k]*2
    for b, k in ((0, 'D'), (2, 'A'), (4, 'D'), (8, 'G'), (10, 'A'), (12, 'D'), (16, 'A'), (18, 'G'), (20, 'D'), (22, 'A'), (24, 'D'), (28, 'G'), (32, 'Bb'), (34, 'A'), (36, 'D'), (38, 'A'), (40, 'D'), (44, 'Eb'), (45, 'D')): ev.append((b*B+.01, .5*ks(N_[k]/2, 1.6, .994)))
    x = mix(T+4, *ev); x = room(lp(x, 2600), 2.4, .8, 2200)[:len(x)]; k = int(T*SR); z = x[:k].copy(); z[:len(x)-k] += x[k:]; save('fue', z, .5, True)
# 木のきしみ：梁や機が、こすれては滑る。細かい打が、木の胴で鳴る
_s = 1.15; _n = int(_s*SR); _x = np.zeros(_n); _p = .05
while _p < .92:
    _i = int(_p*SR); _k = np.sin(np.pi*_p/.95); _x[_i:_i+90] += R.uniform(.5, 1)*(.25+_k)*R.normal(0, 1, 90)*np.exp(-np.arange(90)/22); _p += 1/(34+74*_k+R.uniform(-7, 7))
save('creak', room(sum(a*bp(_x, c*.93, c*1.07) for c, a in ((330, 1.2), (610, 1.4), (1130, 1.), (1870, .55)))+.12*lp(_x, 260), .9, .3, 2200), .6)
# 低い風（輪）：谷と、屋根裏を抜ける
_s = 9.; _t = t_(_s); _g = noise(_s); _e = .55+.45*np.clip(lp(noise(_s), .5)*90, -1, 1.2)
save('wind_low', looped((lp(_g, 210)*1.6+bp(_g, 260, 520)*.7*_e+bp(noise(_s), 640, 720)*.35*np.clip(_e, 0, 2)**2)*(.6+.4*_e), 1.2), .5, True)
# 九尾の首の鈴。小さな玉が中で二、三度当たる
for k in range(1, 4):
    r_ = np.random.default_rng(40+k); f0 = (3350, 3520, 3210)[k-1]; g = lambda v: v*sum(a*np.sin(2*np.pi*f0*q*t_(.55)+i)*np.exp(-t_(.55)*d) for i, (q, a, d) in enumerate(((1, 1, 11), (1.506, .55, 15), (2.03, .38, 20), (2.71, .22, 28), (.52, .12, 14))))
    save(f'suzu{k}', room(mix(.75, (0, g(.8)), (.055+.02*r_.random(), g(.45)), (.13+.03*r_.random(), g(.25)), *([(.22, g(.12))] if k == 2 else [])), .6, .12, 6000), .7)
if len(sys.argv) > 1 and not set(sys.argv[1:]) & {'battle', 'ch7', 'ch8', 'ito', 'roar_shishi', 'hagami', 'tame', 'kousen', 'sho', 'yuki', 'sham1', 'sham2', 'sham3', 'roar_oboro', 'roar_honeonna', 'pc', 'ch6'}: sys.exit()
# 竹林（輪）：葉ずれと、遠い竹のきしみ
n = 16.4; a = lp(noise(n), .35); a = .55+.45*a/np.abs(a).max(); x = bp(noise(n), 900, 5200)*a**2*.55+lp(noise(n), 240)*a*.9
for _ in range(7): i = R.uniform(.5, n-2); L_ = R.uniform(.5, 1.1); q = t_(L_); x += mix(n, (i, .22*np.sin(2*np.pi*np.cumsum(R.uniform(240, 420)*(1+.10*np.sin(q*R.uniform(20, 34))))/SR)*np.clip(np.sin(q*R.uniform(60, 90)), 0, 1)*np.sin(np.pi*q/L_)**2))
save('forest', looped(x, .8), .5, True)
# 戦いの太鼓（輪）：100拍、4小節×2。歪んだ三味線が要所に入る
bt = .6; bars = 8; T = bt*4*bars; ev = []; pat = ('X..x..x.X.x..xx.', 'X..x..x.X..xx.x.')
for b in range(bars):
    for i, c in enumerate(pat[b % 2]):
        if c != '.': ev.append((b*4*bt+i*bt/4+R.normal(0, .004)+.01, taiko(1. if c == 'X' else .5, 58 if c == 'X' else 88)))
    for i in range(16):
        if (i % 4 == 2 or b % 4 == 3 and i > 9): ev.append((b*4*bt+i*bt/4+.01, .16*bp(noise(.09), 1700, 4600)*np.exp(-t_(.09)*55)))
def sham(f, s=1.0):
    N = int(SR/f); y = R.uniform(-1, 1, N); o = np.zeros(int(s*SR))
    for i in range(0, len(o), N): m = min(N, len(o)-i); o[i:i+m] = y[:m]; y = .985*.5*(y+np.roll(y, 1))
    return np.tanh(3*bp(o, 160, 4200))
for b, i, f in ((0, 0, 146.8), (0, 6, 155.6), (1, 8, 146.8), (2, 0, 146.8), (2, 3, 196), (2, 6, 207.7), (3, 8, 196), (4, 0, 146.8), (4, 6, 155.6), (5, 4, 220), (5, 8, 207.7), (6, 0, 146.8), (6, 3, 196), (6, 6, 155.6), (7, 0, 138.6), (7, 8, 146.8)): ev.append((b*4*bt+i*bt/4+.01, .30*sham(f)))
y = mix(T+3, *ev); y = y+.35*np.interp(np.arange(len(y)), np.arange(len(y)), room(y, 1.8, .5, 1600)[:len(y)]); dr = lp(noise(T+3), 90)*.5+.12*np.sin(2*np.pi*73.4*t_(T+3)); y = y+dr[:len(y)]; k = int(T*SR); z = y[:k].copy(); m = len(y)-k; z[:m] += y[k:]*np.linspace(1, 0, m); save('battle', z, .8, True)
# 機織の刀：張った絹糸をはじく音。低い胴鳴りは付けず、短く切れる
if not sys.argv[1:] or 'ito' in sys.argv[1:]:
    for k_, f_ in ((1, 523.), (2, 392.)):
        s = 1.1; x = ks(f_, s, .994, 1500)+.45*ks(f_*2.003, s, .990, 2200)+.25*ks(f_*1.498, s, .991, 1600); q = t_(s); x = x*np.exp(-q*4.2)+.35*bp(noise(s), 2500, 7000)*np.exp(-q*160); save(f'ito{k_}', room(x, .7, .14, 3800), .8)
# 大獅子：木の面の奥から出る、太い獣の声。胴に太鼓が鳴り、終わりに歯が打ち合う
G_ = {'roar_shishi', 'hagami', 'tame', 'kousen', 'sho'}
if not sys.argv[1:] or G_ & set(sys.argv[1:]):
    clack = lambda f, v=1.: v*(ring((f, f*1.62, f*2.41, f*3.7), .32, 26, [1, .6, .4, .2])+.8*bp(noise(.32), 700, 3600)*np.exp(-t_(.32)*95)+.55*thump(170, 78, .32, 17))
    s = 3.6; t = t_(s); f = pt(t, (0, 40), (.3, 54), (.75, 92), (1.5, 100), (2.2, 78), (3.0, 52), (3.6, 36)); e = pt(t, (0, 0), (.16, .5), (.65, 1), (1.9, .96), (2.8, .35), (3.6, 0))
    v, q = voice(f, ((165, 1.7), (390, 2.3), (820, 2.1), (1650, 1.5), (3000, .8)), .5, 1., .06, 41); v2, _ = voice(f*.752, ((120, 1.6), (300, 1.5), (640, 1.3)), .6, 1., .08, 42)
    box = sum(np.exp(-t_(.03)*k)*np.sin(2*np.pi*h*t_(.03)) for h, k in ((210, 90), (520, 120), (930, 150)))      # 木の面の中で響く
    x = np.tanh(2.4*nm(v*e))+.55*nm(np.tanh(2*nm(v2*e)))+.7*nm(lp(q, 95)*e)+.3*nm(bp(noise(s), 500, 2200)*e**2); x = x+.5*nm(fftconvolve(x, box)[:len(x)])
    save('roar_shishi', room(mix(5., (0, x), (.02, taiko(1.1, 46)), (.62, taiko(1.3, 42)), (2.95, 1.0*clack(620)), (3.16, 1.25*clack(560))), 3.6, .5, 2200), .93)
    save('hagami', room(mix(1.2, (0, 1.2*clack(640)), (.012, .7*clack(930)), (0, .9*thump(120, 44, .6, 9))), 1.5, .3, 3200), .9)
    # 光を溜める：低い唸りがせり上がり、鈴のような粒が集まって、ふっと静まる
    s = 2.3; t = t_(s); u = t/s; f = 48*2**(2.1*u**1.5); e = u**1.6*np.clip((s-t)/.07, 0, 1); y = sum(a*np.sin(2*np.pi*np.cumsum(f*k*(1+.004*np.sin(2*np.pi*(5+k)*t)))/SR) for k, a in ((1, 1), (2, .6), (3.01, .4), (5.02, .22), (8.03, .12)))
    x = y*e+.5*nm(bp(noise(s), 180, 900)*e)+.35*nm(hp(noise(s), 3800)*e**2.2)
    for i in range(34): a = s*(1-(1-i/34)**1.7)*.96; b = 1500*2**(1.3*a/s)*(1+.13*(i % 5)); x += mix(s, (a, .22*(.3+a/s)*np.sin(2*np.pi*b*t_(.22))*np.exp(-t_(.22)*20)))
    save('tame', room(x, 1.4, .28, 4200), .85)
    # 光線：裂ける一打ちのあと、太い火の束が唸り続けて、山に尾を引く
    s = 2.5; t = t_(s); e = np.clip(t/.02, 0, 1)*pt(t, (0, 1), (1.9, .92), (2.15, .5), (2.5, 0)); y = sum(np.tanh(3*np.sin(2*np.pi*np.cumsum(h*(1+.02*np.sin(2*np.pi*w*t)))/SR)) for h, w in ((58, 7.), (87.3, 11.), (116.5, 5.)))
    x = .55*nm(y*e)+.9*nm(bp(noise(s), 120, 1300)*e*(.8+.2*np.sin(2*np.pi*23*t)))+.38*nm(bp(noise(s), 2200, 7600)*e)+.6*nm(lp(noise(s), 90)*e)
    save('kousen', room(mix(2.9, (0, x), (0, 1.3*thump(150, 34, 1.2, 4.2)), (0, .8*hp(noise(.12), 1500)*np.exp(-t_(.12)*34))), 3.2, .5, 2400), .93)
    # 初日の出：笙の和音が、息をするようにふくらむ
    s = 9.; t = t_(s); x = np.zeros(len(t))
    for i, h in enumerate((440., 493.9, 587.3, 659.3, 739.99, 880., 987.8)): a = np.clip((t-.35*i)/2.2, 0, 1)*np.clip((s-t)/3.2, 0, 1); x += a*(.9-.07*i)*sum(np.sin(2*np.pi*h*k*t*(1+.0006*np.sin(2*np.pi*(.7+.1*i)*t))+i*k)/k**1.25 for k in range(1, 7))
    save('sho', room(x*(.85+.15*np.sin(2*np.pi*.32*t)), 3.6, .5, 3600), .6)
# 花街：三味線のひと撥（弦が撥の皮打ちと一緒に鳴る）。二の糸、三の糸、低い一の糸の重ね
if not sys.argv[1:] or {'sham1', 'sham2', 'sham3', 'roar_oboro', 'roar_honeonna'} & set(sys.argv[1:]):
    def bachi(fs, s=1.9, gap=.028, bend=0.):
        ev = []
        for i, f in enumerate(fs):
            y = ks(f, s, .9965, 1500)+.5*np.tanh(2.2*ks(f, s, .994, 2600)); y = np.interp(np.arange(len(y))*(1+bend*np.exp(-t_(s)*9)), np.arange(len(y)), y); y = y+.35*bp(y, 1500, 4200); ev += [(i*gap, y*np.exp(-t_(s)*1.7)), (i*gap, .55*thump(330, 190, .16, 34)), (i*gap, .35*bp(noise(.05), 1200, 5200)*np.exp(-t_(.05)*120))]
        return mix(s+.2, *ev)
    save('sham1', room(bachi((293.7,), bend=.012), 1.1, .2, 3200), .8); save('sham2', room(bachi((392.,), bend=-.008), 1.1, .2, 3400), .8); save('sham3', room(bachi((146.8, 220., 311.1), 2.4, .034), 1.5, .26, 2600), .88)
    # 朧車：軸のきしみが長く伸び、火を抱いた木の胴から、割れた男の声が出る
    s = 3.4; t = t_(s); f = pt(t, (0, 44), (.4, 58), (1.0, 88), (2.0, 82), (2.7, 60), (3.4, 38)); e = pt(t, (0, 0), (.2, .5), (.8, 1), (2.1, .95), (2.9, .35), (3.4, 0)); v, q = voice(f*(1+.05*np.sin(2*np.pi*13*t)), ((240, 1.6), (560, 2.1), (1050, 1.8), (2100, 1.0)), .55, 1., .07, 51)
    gr = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 9), (1.1, 27), (2.4, 21), (3.4, 6)))/SR), 0, 1)**9; ck = sum(a*bp(gr*noise(s), c*.94, c*1.06) for c, a in ((410, 1.3), (760, 1.2), (1480, .8), (2350, .5)))
    save('roar_oboro', room(mix(3.8, (0, np.tanh(2.2*nm(v*e))*.8+.6*nm(ck*(.25+e))+.6*nm(lp(q, 105)*e)+.35*nm(bp(noise(s), 200, 1100)*e*(.7+.3*np.sin(2*np.pi*7*t)))), (.05, .8*thump(120, 44, .7, 7)), (.9, .7*taiko(1., 48))), 2.6, .4, 2100), .92)
    # 骨女：言えなかった一声が細く伸び、途中で幾つにも割れて、凍った三味線が鳴り渡る
    s = 3.9; t = t_(s); f = pt(t, (0, 260), (.35, 392), (1.05, 415), (1.35, 392), (1.45, 587), (1.9, 830), (2.6, 784), (3.2, 494), (3.9, 294)); e = pt(t, (0, 0), (.3, .38), (1.1, .5), (1.36, .16), (1.5, .6), (1.85, 1), (2.7, .9), (3.4, .3), (3.9, 0)); sp = np.clip((t-1.35)/.25, 0, 1)
    v, _ = voice(f*(1+.014*np.sin(2*np.pi*4.7*t)), ((780, 1.3), (1400, 1.2), (3100, .8)), .3, .12, .010, 61); v2, _ = voice(f*1.335, ((900, 1.1), (1900, 1.2), (3900, .7)), .6, .5, .04, 62); v3, q3 = voice(f*.25, ((260, 1.5), (620, 1.4), (1300, 1.)), .6, 1., .06, 63)
    save('roar_honeonna', room(mix(4.4, (0, .85*nm(v*e)+sp*(.45*np.tanh(2*nm(v2*e))+.65*np.tanh(2.2*nm(v3*e)))+.3*nm(lp(q3, 140)*e)*sp+.22*nm(bp(noise(s), 2600, 8200)*e**2)), (.02, .5*bachi((293.7, 311.1))), (1.42, .9*bachi((146.8, 155.6, 311.1), 2.4, .02))), 3.6, .52, 3000), .9)
# 雪を踏む音：細かく軋んで、沈む
if not sys.argv[1:] or 'yuki' in sys.argv[1:]:
    sys.argv += [f'yuki{i}' for i in (1, 2, 3)] if sys.argv[1:] else []
    for i in (1, 2, 3): s = .34; t = t_(s); g = np.clip(t/.03, 0, 1)*np.exp(-t*(9+i)); save(f'yuki{i}', .8*crunch(s, 260, 900, 5200, .07+.012*i)*g*3+.35*bp(noise(s), 380+60*i, 1500)*g*(.6+.4*np.sin(2*np.pi*(61+9*i)*t))+.3*lp(noise(s), 200)*np.exp(-t*30), .7)
# 開発者：打鍵（板を叩いて止まる）、音の欠け、機神の起動
if not sys.argv[1:] or 'pc' in sys.argv[1:]:
    sys.argv += ['key1', 'key2', 'key3', 'glitch1', 'glitch2', 'glitch3', 'robo'] if sys.argv[1:] else []
    for i in (1, 2, 3):
        c = lambda f, d, a: a*bp(noise(.09), f, f*2.6)*np.exp(-t_(.09)*d)
        save(f'key{i}', room(mix(.5, *[(q, c(1500+260*i+j*140, 95, .75)+.0*q) for j, q in enumerate((0, .055, .10))], (.165, c(900+90*i, 48, 1.5)), (.165, .9*thump(210, 92, .22, 24)), (.215, c(2600, 120, .5))), .35, .10, 5200), .85)
        # 欠け：同じ短い断片を、音の高さと粗さを変えて繰り返す
        rg = np.random.default_rng(700+i); x = np.zeros(int(.62*SR)); p = 0
        while p < len(x)-2000:
            k = int(rg.choice([.012, .02, .032, .05])*SR); f = rg.choice([70, 140, 220, 440, 880, 1760]); t = np.arange(k)/SR; g = np.sign(np.sin(2*np.pi*f*t))*.5+np.round(rg.normal(0, .5, k)*3)/3*rg.uniform(.1, .7); g = np.repeat(g[::(h := int(rg.choice([2, 6, 14, 26])))], h)[:k]
            for _ in range(int(rg.integers(1, 5))):
                n = min(k, len(x)-p); x[p:p+n] += g[:n]*(rg.random() < .84); p += k
                if p >= len(x): break
        t = np.arange(len(x))/SR; save(f'glitch{i}', room(mix(.8, (0, lp(x*np.exp(-t*5.2), 7600)), (0, .8*thump(130, 46, .3, 13))), .3, .08, 5000), .8)
    s = 3.2; t = t_(s); f = pt(t, (0, 34), (.8, 62), (1.6, 110), (2.2, 118), (3.2, 70)); e = pt(t, (0, 0), (.3, .5), (1.5, 1), (2.3, .8), (3.2, 0)); ph = 2*np.pi*np.cumsum(f)/SR
    x = np.tanh(2.4*(np.sin(ph)+.6*np.sin(2.003*ph)+.4*np.sin(4.01*ph)))*e; w = np.sin(2*np.pi*np.cumsum(pt(t, (0, 260), (1.6, 1450), (3.2, 900)))/SR)*e*.22
    save('robo', room(mix(3.6, (0, nm(x)*.6+w+.3*nm(bp(noise(s), 300, 2600)*e)), (0, 1.0*thump(150, 38, 1., 5)), (1.55, 1.1*thump(170, 40, 1., 5)), (1.55, .5*steelring(310, 1.2, 5))), 1.8, .34, 3000), .92)
# 六章：骨の触れ合う音、家主（梁の軋みと、床下から響く男の声）、がしゃどくろ（大勢の、名を呼ぶ息が、一つの喉に集まる）
if not sys.argv[1:] or 'ch6' in sys.argv[1:]:
    sys.argv += ['bones', 'roar_yanushi', 'roar_gashadokuro'] if sys.argv[1:] else []
    rg = np.random.default_rng(600)
    def tok(f, v): s = .16; t = t_(s); return v*(sum(a*np.sin(2*np.pi*f*q*t+q)*np.exp(-t*d) for q, a, d in ((1, 1, 46), (1.83, .7, 62), (2.71, .45, 90), (4.2, .25, 130)))+.5*bp(noise(s), 900, 4200)*np.exp(-t*190))
    def rattle(s, n, lo, hi, k=1.): return mix(s, *[(float(np.clip(rg.normal(s*.42, s*.2), .01, s-.2)), tok(rg.uniform(lo, hi), rg.uniform(.15, 1)**1.6*k)) for _ in range(n)])
    save('bones', room(rattle(1.3, 26, 330, 1250), 1.0, .24, 4200), .85)
    s = 3.4; t = t_(s); f = pt(t, (0, 34), (.9, 40), (1.3, 62), (2.2, 58), (3.4, 30)); e = pt(t, (0, 0), (.6, .25), (1.15, 1), (2.3, .9), (3.0, .3), (3.4, 0)); v, q = voice(f, ((180, 1.7), (430, 2.0), (900, 1.5), (1900, .7)), .5, 1., .06, 71)
    gr = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 6), (1.0, 19), (1.7, 31), (3.4, 5)))/SR), 0, 1)**10; ck = sum(a*bp(gr*noise(s), c*.94, c*1.06) for c, a in ((230, 1.5), (520, 1.2), (1050, .8)))
    save('roar_yanushi', room(mix(4.2, (0, .8*np.tanh(2.2*nm(v*e))+.8*nm(ck*(.35+e))+.6*nm(lp(q, 95)*e)), (1.05, 1.1*taiko(1.2, 40)), (1.05, .5*rattle(1.2, 14, 160, 420))), 2.4, .42, 1700), .92)
    s = 4.4; t = t_(s); e = pt(t, (0, 0), (.5, .3), (1.2, 1), (2.6, .95), (3.5, .35), (4.4, 0)); x = np.zeros(len(t))
    for i in range(9): # 一人ずつ、少しずれて、息を合わせる
        d = rg.uniform(0, .5); a = rg.choice([1, 1.335, 1.5, .75]); fi = pt(t, (0, 96*a), (.7+d, 128*a), (1.3+d*.4, 165*a), (2.6, 156*a), (4.4, 74*a))*(1+.012*np.sin(2*np.pi*rg.uniform(3, 6)*t+i)); w, _ = voice(fi, ((rg.uniform(420, 620), 1.4), (rg.uniform(900, 1300), 1.1), (2600, .5)), .55, .5, .03, 80+i); x += nm(w)*rg.uniform(.5, 1)*np.clip((t-d)/.5, 0, 1)
    v, q = voice(pt(t, (0, 30), (1.2, 52), (2.6, 48), (4.4, 27)), ((130, 1.8), (330, 1.8), (760, 1.3)), .6, 1., .07, 95)
    save('roar_gashadokuro', room(mix(5.2, (0, .62*nm(x*e)+.85*np.tanh(2.3*nm(v*e))+.55*nm(lp(q, 80)*e)+.25*nm(bp(noise(s), 200, 1500)*e**1.5)), (0, .75*rattle(4.0, 80, 180, 900)), (1.15, 1.2*taiko(1.3, 38))), 3.8, .55, 2300), .93)
# 七章：海坊主（口の無い、霧笛のような低い唸りと、寄せる潮）、磯撫で（濡れた喉の唸りと、釣り針の触れ合い）、津波
if not sys.argv[1:] or 'ch7' in sys.argv[1:]:
    sys.argv += ['surge', 'roar_isonade', 'roar_umibozu'] if sys.argv[1:] else []
    rg = np.random.default_rng(700)
    def sea(s, q, lo=120, hi=1600): t = t_(s); e = pt(t, *q); return nm(bp(noise(s), lo, hi)*e+.8*lp(noise(s), 240)*e**1.3+.25*bp(noise(s), 2200, 6000)*e**2.4)
    save('surge', room(mix(3.0, (0, sea(2.8, ((0, 0), (.5, .35), (.95, 1), (1.4, .75), (2.8, 0)))), (.9, .9*thump(90, 34, .9, 6)), (1.0, .5*drops(1.6, 60, 420, 1500)*np.exp(-t_(1.6)*2))), 1.8, .3, 3200), .9)
    s = 2.8; t = t_(s); f = pt(t, (0, 46), (.5, 70), (.9, 96), (1.7, 82), (2.8, 40)); e = pt(t, (0, 0), (.35, .4), (.8, 1), (1.8, .85), (2.8, 0)); v, q = voice(f, ((240, 1.8), (560, 1.8), (1250, 1.2), (2300, .5)), .7, .9, .09, 72)
    gu = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 9), (.9, 24), (2.8, 8)))/SR), 0, 1)**3; hook = mix(2.6, *[(float(rg.uniform(.2, 2.0)), .22*ring((float(rg.uniform(1500, 2600)), float(rg.uniform(3000, 4700))), .5, 9.)) for _ in range(12)])
    save('roar_isonade', room(mix(3.6, (0, np.tanh(2.4*nm(v*e*(.55+.45*gu)))+.55*nm(lp(q, 120)*e)+.35*nm(bp(noise(s), 500, 3400)*e*gu)), (.2, hook), (.8, 1.0*taiko(1.1, 46))), 2.0, .36, 2400), .92)
    s = 5.0; t = t_(s); e = pt(t, (0, 0), (.8, .5), (1.6, 1), (3.2, .9), (5.0, 0)); x = np.zeros(len(t))
    for k, (a, w) in enumerate(((1, 1.), (1.5, .55), (2.01, .5), (3.02, .28), (4.0, .12))): x += w*np.sin(2*np.pi*np.cumsum(pt(t, (0, 38*a), (1.4, 52*a), (3.2, 50*a), (5, 34*a))*(1+.004*np.sin(2*np.pi*(.7+.3*k)*t)))/SR+k)
    v, q = voice(pt(t, (0, 30), (1.5, 45), (5, 26)), ((150, 1.6), (330, 1.1)), .4, 1., .05, 97)
    save('roar_umibozu', room(mix(6.0, (0, .9*np.tanh(1.8*nm(x*e))+.5*nm(v*e)+.6*nm(lp(q, 80)*e)), (.3, .55*sea(5., ((0, 0), (1.2, .7), (2.6, 1), (5., 0)), 90, 900)), (1.35, 1.2*taiko(1.3, 34))), 4.2, .6, 1500), .93)
# 八章：鵺（女の声・男の声・子の声が、一つの喉で混ざって泣く）、化け狸（腹鼓と、笑うような吠え声）、雲外鏡（青銅をこする、うなる響き）、垢嘗め（濡れた舌）
if not sys.argv[1:] or 'ch8' in sys.argv[1:]:
    sys.argv += ['roar_nue', 'roar_bakedanuki', 'roar_ungaikyo', 'lick', 'pon'] if sys.argv[1:] else []
    rg = np.random.default_rng(800); s = 4.2; t = t_(s); x = np.zeros(len(t))
    for i, (d, a, F, k) in enumerate(((0., 330, ((620, 1.5), (1250, 1.1), (2900, .5)), .8), (.35, 150, ((430, 1.7), (980, 1.1), (2300, .4)), 1.), (.75, 520, ((820, 1.4), (1700, 1.0), (3500, .5)), .55))):      # 三人が、少しずつ遅れて泣き出し、最後にそろう
        f = pt(t, (0, a*.8), (d+.35, a*1.12), (d+.9, a*.94), (2.3, a*1.18), (3.0, a*.96), (4.2, a*.62))*(1+.018*np.sin(2*np.pi*(4.6+i*.7)*t+i)); e = pt(t, (0, 0), (d, 0), (d+.35, .8), (d+.95, .55), (2.2, 1), (3.0, .8), (4.2, 0)); w, _ = voice(f, F, .5, .25, .035, 80+i); x += k*nm(w*e)
    v, q = voice(pt(t, (0, 44), (1.2, 62), (2.3, 92), (4.2, 38)), ((170, 1.8), (400, 1.6), (900, .9)), .6, 1., .08, 88); e = pt(t, (0, 0), (1.3, .35), (2.2, 1), (3.2, .7), (4.2, 0))
    save('roar_nue', room(mix(5.0, (0, .85*nm(x)+.62*np.tanh(2.2*nm(v*e))+.35*nm(lp(q, 100)*e)), (2.1, .8*taiko(1.1, 44))), 3.8, .5, 2300), .92)
    pon = lambda f, k=1.: (lambda t: k*(np.sin(2*np.pi*np.cumsum(f*(1+.55*np.exp(-t*34)))/SR)*np.exp(-t*8.5)+.4*np.sin(2*np.pi*f*1.52*t)*np.exp(-t*15)+.3*lp(noise(.7), 1400)*np.exp(-t*75)))(t_(.7))
    save('pon', room(pon(118), 1.1, .26, 2600), .9)
    s = 2.4; t = t_(s); f = pt(t, (0, 90), (.25, 150), (.6, 205), (1.4, 175), (2.4, 80))*(1+.05*np.sin(2*np.pi*7.5*t)); e = pt(t, (0, 0), (.15, .7), (.6, 1), (1.6, .7), (2.4, 0))*(.62+.38*np.clip(np.sin(2*np.pi*7.5*t), -.6, 1)); v, q = voice(f, ((360, 1.7), (820, 1.5), (1700, .8)), .5, .7, .05, 82)
    save('roar_bakedanuki', room(mix(3.4, (0, .8*pon(112)), (.24, .9*pon(112)), (.62, 1.0*pon(96)), (.70, np.tanh(2.*nm(v*e))*.75+.5*nm(lp(q, 170)*e))), 2.0, .34, 2500), .92)
    s = 3.4; t = t_(s); e = pt(t, (0, 0), (.7, .5), (1.5, 1), (2.4, .7), (3.4, 0)); x = sum(a*np.sin(2*np.pi*np.cumsum(pt(t, (0, f*.985), (1.5, f*1.012), (3.4, f*.97)))/SR+i)*(1+.6*np.sin(2*np.pi*(1.3+.9*i)*t+i)) for i, (f, a) in enumerate(((96, 1.), (227, .8), (415, .65), (668, .45), (1012, .3), (1530, .18))))
    save('roar_ungaikyo', room(mix(4.4, (0, .8*nm(x*e)+.30*nm(bp(noise(s), 700, 3000)*e*(.5+.5*np.sin(2*np.pi*17*t)))), (1.3, .5*ring((523, 1187, 1911, 2844), 2.2, 2.2))), 3.4, .5, 3400), .9)
    s = .62; t = t_(s); g_ = np.clip(np.sin(2*np.pi*np.cumsum(pt(t, (0, 24), (.3, 44), (.62, 16)))/SR), 0, 1)**4
    save('lick', room(nm(sweepn(s, 520, 1700, 1.)*(.35+g_)*np.sin(np.pi*np.clip(t/s, 0, 1))**.8)+.35*np.pad(drops(.5, 9, 380, 1100), (0, int(s*SR)-int(.5*SR))), .7, .22, 3800), .85)
