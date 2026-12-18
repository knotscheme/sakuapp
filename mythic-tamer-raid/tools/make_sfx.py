"""ガチャ・孵化の効果音をその場で合成して assets/sfx/*.ogg に書き出す（外部の音は使わない）。
使い方: python3 -I tools/make_sfx.py → python3 -I tools/rbx_upload_audio.py
"""
import os, subprocess
import numpy as np

SR = 44100
OUT = 'assets/sfx'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a=0.005, dec=0.4):
    t = np.arange(n) / SR
    e = np.exp(-t / dec)
    ai = max(1, int(a * SR))
    e[:ai] *= np.linspace(0, 1, ai)
    return e


def bell(f, d=1.6, dec=0.5, amp=1.0):
    """きらきらしたベル（倍音がずれた金属っぽい音）"""
    t = t_(d)
    s = np.zeros_like(t)
    for k, a, dd in ((1, 1, 1), (2.0, .5, .7), (3.01, .3, .5), (4.2, .18, .35), (5.4, .1, .25), (8.9, .05, .15)):
        s += a * np.sin(2 * np.pi * f * k * t) * np.exp(-t / (dec * dd))
    s *= env(len(t), 0.002, 99)
    return s * amp


def brass(f, d=1.0, amp=1.0, vib=True):
    """ファンファーレ用のブラス（のこぎり波を柔らかく）"""
    t = t_(d)
    v = 1 + (0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.3, 0, 1) if vib else 0)
    ph = np.cumsum(f * v / SR)
    s = np.zeros_like(t)
    for k in range(1, 12):
        s += np.sin(2 * np.pi * k * ph) / k * np.exp(-k * 0.18)
    a = np.clip(t / 0.03, 0, 1) * (0.75 + 0.25 * np.exp(-t / 0.12))
    rel = np.clip((d - t) / 0.12, 0, 1)
    return s * a * rel * amp


def noise(d):
    return rng.standard_normal(int(SR * d))


def lp(x, fc):
    from scipy.signal import butter, lfilter
    b, a = butter(2, min(fc, SR / 2 - 100) / (SR / 2))
    return lfilter(b, a, x)


def hp(x, fc):
    from scipy.signal import butter, lfilter
    b, a = butter(2, fc / (SR / 2), 'high')
    return lfilter(b, a, x)


def reverb(x, wet=0.3, size=1.0):
    """かんたんなリバーブ（くし形フィルタ4本＋オールパス2本）"""
    from scipy.signal import lfilter
    out = np.concatenate([x, np.zeros(int(SR * 1.2 * size))])
    y = np.zeros_like(out)
    for dl, g in ((1557, .84), (1617, .83), (1491, .85), (1422, .86)):
        dl = int(dl * size)
        a = np.zeros(dl + 1); a[0] = 1; a[dl] = -g
        y += lfilter([1], a, out)
    y /= 4
    for dl, g in ((225, .5), (556, .5)):
        b = np.zeros(dl + 1); b[0] = -g; b[dl] = 1
        a = np.zeros(dl + 1); a[0] = 1; a[dl] = -g
        y = lfilter(b, a, y)
    y = lp(y, 7000)
    return out * (1 - wet) + y * wet * 0.5


def mix(parts, d):
    out = np.zeros(int(SR * d))
    for at, s in parts:
        i = int(at * SR)
        n = min(len(s), len(out) - i)
        if n > 0:
            out[i:i + n] += s[:n]
    return out


def save(name, x, wet=0.25, size=1.0, gain=0.9):
    x = reverb(x, wet, size) if wet > 0 else x
    # 最後の無音を切る
    a = np.abs(x)
    idx = np.nonzero(a > 1e-3 * a.max())[0]
    x = x[: idx[-1] + 1] if len(idx) else x
    fade = min(len(x), int(0.05 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / (np.abs(x).max() + 1e-9) * gain
    wav = f'{OUT}/{name}.wav'
    import wave
    with wave.open(wav, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '6', f'{OUT}/{name}.ogg'], check=True)
    os.remove(wav)
    print(name, round(len(x) / SR, 2), 's')


# 1) プレゼントが落ちる：ヒュー（下がる笛）→ ポン（着地）
d = 0.9
t = t_(0.45)
f = 900 * np.exp(-t * 2.2)
whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(t / 0.05, 0, 1) * 0.25
air = lp(noise(0.45), 2500) * np.linspace(0.02, 0.12, len(t))
tt = t_(0.4)
thud = np.sin(2 * np.pi * np.cumsum(140 * np.exp(-tt * 8) + 60) / SR) * np.exp(-tt / 0.09)
pop = bell(midi(84), 0.4, 0.12, 0.35)
save('g_drop', mix([(0, whistle + air), (0.45, thud), (0.45, pop)], d), wet=0.15)

# 2) ためる：ぶるぶる＋上がっていくきらきら（0.6秒）。tier ごとに長さちがい
for name, dur, top in (('g_charge', 0.7, 84), ('g_charge_big', 1.4, 96)):
    parts = []
    n = int(dur / 0.06)
    for i in range(n):
        p = 64 + (top - 64) * i / max(1, n - 1)
        parts.append((i * 0.06, bell(midi(p), 0.3, 0.08, 0.25 + 0.4 * i / n)))
        # ガタガタ
        parts.append((i * 0.06, hp(noise(0.03), 1500) * env(int(0.03 * SR), 0.001, 0.008) * 0.25))
    t = t_(dur)
    nz = noise(dur)
    k = (t / dur) ** 2
    riser = (lp(nz, 1200) * (1 - k) + lp(nz, 7000) * k) * (t / dur) ** 1.5 * 0.3
    save(name, mix(parts + [(0, riser)], dur + 0.4), wet=0.2)

# 3) はじける：ドーン＋キラキラの雨
def burst(name, big):
    d = 2.4 if big else 1.6
    t = t_(0.8)
    boom = np.sin(2 * np.pi * np.cumsum(50 + 120 * np.exp(-t * 6)) / SR) * np.exp(-t / 0.25) * 0.9
    crack = lp(noise(0.8), 5000) * np.exp(-t_(0.8) / 0.08) * 0.6
    parts = [(0, boom), (0, crack)]
    notes = [84, 88, 91, 96, 100, 103, 108] if big else [84, 88, 91, 96, 100]
    for k in range(28 if big else 16):
        parts.append((0.03 + rng.random() * (1.0 if big else 0.6), bell(midi(rng.choice(notes)), 1.0, 0.25, 0.18)))
    shimmer = hp(noise(d), 6000) * np.exp(-t_(d) / (0.6 if big else 0.35)) * 0.15
    parts.append((0, shimmer))
    save(name, mix(parts, d), wet=0.35, size=1.2)
burst('g_burst', False)
burst('g_burst_big', True)

# 4) 結果のジングル（レア度ごと）
C = 72  # ド
def jingle(name, seq, chord, chord_at, hold, horn=False, wet=0.3):
    parts = []
    for at, n, dd in seq:
        parts.append((at, bell(midi(n), 1.2, 0.35, 0.5)))
        if horn:
            parts.append((at, brass(midi(n - 12), dd, 0.35)))
    for n in chord:
        parts.append((chord_at, bell(midi(n), hold + 1, 0.9, 0.35)))
        if horn:
            parts.append((chord_at, brass(midi(n - 12), hold, 0.3)))
    save(name, mix(parts, chord_at + hold + 1.2), wet=wet, size=1.1)

# コモン・レア：ピロン
jingle('g_res1', [(0, C + 7, .12)], [C + 12, C + 16], 0.1, 0.4)
# エピック：ドミソド
jingle('g_res2', [(0, C, .1), (0.09, C + 4, .1), (0.18, C + 7, .1)], [C + 12, C + 16, C + 19], 0.27, 0.7)
# レジェンド：ファンファーレ（タタタ・ターン）
jingle('g_res3', [(0, C + 7, .11), (0.12, C + 7, .11), (0.24, C + 7, .11)], [C + 12, C + 16, C + 19, C + 24], 0.38, 1.0, horn=True)
# ミシック・ウルトラ：大ファンファーレ
jingle('g_res4', [(0, C, .15), (0.15, C + 4, .15), (0.3, C + 7, .15), (0.45, C + 5, .12), (0.57, C + 9, .12), (0.69, C + 12, .2)],
       [C + 12, C + 16, C + 19, C + 24, C + 28], 0.9, 1.6, horn=True, wet=0.35)

# 5) シークレット：神秘的なゴーン＋上がるハープ
parts = []
t = t_(3.0)
gong = sum(a * np.sin(2 * np.pi * 110 * k * t) * np.exp(-t / (1.6 / k ** .5)) for k, a in ((1, 1), (2.76, .5), (5.4, .3), (8.9, .15)))
parts.append((0, gong * 0.5))
for i, n in enumerate([60, 63, 67, 70, 72, 75, 79, 82, 84, 87, 91, 96]):
    parts.append((0.15 + i * 0.07, bell(midi(n), 1.2, 0.4, 0.3)))
save('g_secret', mix(parts, 3.2), wet=0.4, size=1.3)

# 6) カードがめくれる（10連）：ポン。レア度で高さ・音色
for k, (n, ex) in enumerate(((79, 0), (84, 0), (88, 1), (91, 2)), 1):
    t = t_(0.5)
    flip = hp(noise(0.06), 2000) * env(int(0.06 * SR), 0.001, 0.015) * 0.3
    s = mix([(0, flip), (0.01, bell(midi(n), 0.6, 0.15, 0.6))] + [(0.06 * j, bell(midi(n + [4, 7, 12][j - 1]), 0.7, 0.2, 0.4)) for j in range(1, ex + 1)], 0.8)
    save(f'g_card{k}', s, wet=0.2)

# 7) 孵化のタップ：コツン＋光がたまる
for k, n in enumerate((76, 81, 88), 1):
    t = t_(0.15)
    knock = np.sin(2 * np.pi * 900 * t) * np.exp(-t / 0.02) * 0.5 + hp(noise(0.15), 3000) * np.exp(-t / 0.01) * 0.3
    save(f'h_tap{k}', mix([(0, knock), (0.02, bell(midi(n), 0.8, 0.3, 0.5)), (0.08, bell(midi(n + 7), 0.8, 0.3, 0.3))], 1.0), wet=0.25)

# 8) ボス前の警告音「ビーン、ビーン」：にごった四角い波のブザー（w_alarm＝中ボス2回、w_alarm_big＝ラスボス3回・低くて重い）
def buzz(f, d, amp=1.0, det=1.012):
    t = t_(d)
    s = np.zeros_like(t)
    for ff in (f, f * det):  # 少しずらした2本でうなり（ビーン）
        ph = 2 * np.pi * ff * t
        s += np.tanh(np.sin(ph) * 4) * 0.5  # 角のまるい四角い波
    s = lp(s, 4200)
    a = np.clip(t / 0.015, 0, 1) * np.clip((d - t) / 0.04, 0, 1)
    return s * a * amp


save('w_alarm', mix([(0, buzz(740, 0.42)), (0, buzz(1110, 0.42, 0.35)),
                     (0.55, buzz(740, 0.42)), (0.55, buzz(1110, 0.42, 0.35))], 1.2), wet=0.2)
parts = []
for i in range(3):
    at = i * 0.62
    parts += [(at, buzz(370, 0.5)), (at, buzz(392, 0.5, 0.7)), (at, buzz(185, 0.5, 0.5, 1.02))]  # 短2度でぶつけて不気味に
t = t_(2.2)
rumble = lp(noise(2.2), 120) * np.clip(t / 0.3, 0, 1) * np.clip((2.2 - t) / 0.4, 0, 1) * 1.5
parts.append((0, rumble))
save('w_alarm_big', mix(parts, 2.4), wet=0.3, size=1.2)


# 9) ウルトラレアの奥義（ガチャで見せる）：ため → カットイン → 発動の大爆発 → 余韻、属性ごとの音、決めのジングル
def sweep(f0, f1, d, amp=1.0):
    t = t_(d)
    f = f0 * (f1 / f0) ** (t / d)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * amp


# ため：地鳴り＋低いうなりがだんだん上がる（1.5秒）
d = 1.5
t = t_(d)
rum = lp(noise(d), 150) * (t / d) ** 1.2 * 2.0
growl = (sweep(45, 180, d, 0.6) + sweep(90, 360, d, 0.25)) * (t / d) ** 1.5
rise = (lp(noise(d), 800) * (1 - t / d) + hp(noise(d), 3000) * (t / d)) * (t / d) ** 2 * 0.35
save('u_charge', growl + rum + rise, wet=0.2)

# カットイン：シャキーン（金属のこすれ＋高い鐘）＋ドン
t = t_(0.5)
scrape = hp(noise(0.5), 4000) * np.exp(-t / 0.12) * 0.5
shing = sum(bell(f, 1.4, 0.5, a) for f, a in ((2637, 0.5), (3520, 0.35), (5274, 0.2)))
tt = t_(0.7)
don = np.sin(2 * np.pi * np.cumsum(40 + 160 * np.exp(-tt * 10)) / SR) * np.exp(-tt / 0.3) * 1.2
save('u_slash', mix([(0, scrape), (0, shing), (0.02, don)], 1.6), wet=0.3, size=1.1)

# 発動：大爆発（重低音の落ち込み＋バリバリ＋長い残響）
d = 2.6
t = t_(d)
sub = np.sin(2 * np.pi * np.cumsum(32 + 140 * np.exp(-t * 5)) / SR) * np.exp(-t / 0.7) * 1.4
crack = lp(noise(d), 6000) * np.exp(-t / 0.12) * 0.9
roar = lp(noise(d), 900) * np.exp(-t / 0.9) * 0.8
debris = []
for k in range(18):
    at = 0.05 + rng.random() * 1.2
    n = int(0.05 * SR)
    debris.append((at, hp(noise(0.05), 1500) * env(n, 0.001, 0.012) * (0.4 * (1 - at / 1.4))))
save('u_blast', mix([(0, sub), (0, crack), (0, roar)] + debris, d), wet=0.35, size=1.4, gain=0.95)

# 余韻：キーン（高い鐘がのびる）＋きらきら
parts = [(0, bell(midi(100), 2.4, 1.2, 0.5)), (0, bell(midi(107), 2.4, 1.0, 0.3))]
for k in range(10):
    parts.append((0.05 + k * 0.09, bell(midi(rng.choice([96, 100, 103, 108])), 1.0, 0.3, 0.15)))
save('u_ring', mix(parts, 2.6), wet=0.45, size=1.3)

# 属性の音（発動に重ねる）
d = 2.0
t = t_(d)
fire = (lp(noise(d), 1800) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 7 * t))) + hp(noise(d), 2500) * (rng.random(len(t)) > 0.997) * 2.0) * np.exp(-t / 0.9)
save('u_fire', fire, wet=0.2)
wave_env = np.clip(t / 0.5, 0, 1) * np.exp(-np.clip(t - 0.5, 0, None) / 0.6)
nz = noise(d)
water = (lp(nz, 400) * (1 - wave_env) + lp(nz, 2800) * wave_env) * wave_env * 1.4 + sweep(220, 60, d, 0.2) * wave_env
save('u_water', water, wet=0.35)
parts = []
for k in range(7):
    n = int(0.35 * SR)
    creak = lp(sweep(120 + k * 25, 70 + k * 20, 0.35, 1) * (1 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * t_(0.35)))), 1500) * env(n, 0.02, 0.15) * 0.5
    parts.append((k * 0.18, creak))
parts.append((0, lp(noise(d), 600) * np.exp(-t / 0.8) * 0.6))
save('u_grass', mix(parts, d), wet=0.3)
parts = []
for i, n in enumerate([84, 88, 91, 96, 100, 103]):
    parts.append((i * 0.05, bell(midi(n), 2.0, 0.9, 0.35)))
parts.append((0, hp(noise(d), 6000) * np.exp(-t / 0.8) * 0.25))
save('u_light', mix(parts, d), wet=0.45, size=1.3)
dark = (sweep(70, 40, d, 0.8) * (1 + 0.6 * np.sin(2 * np.pi * 3 * t)) + lp(noise(d), 250) * 1.2) * np.clip(t / 0.15, 0, 1) * np.exp(-t / 0.9)
save('u_dark', dark, wet=0.4, size=1.3)

# 決めのジングル（ウルトラ登場）：短く力強いファンファーレ
seq = [(0, C + 7, .1), (0.1, C + 7, .1), (0.2, C + 12, .5)]
parts = []
for at, n, dd in seq:
    parts.append((at, brass(midi(n - 12), dd, 0.5)))
    parts.append((at, bell(midi(n + 12), 1.0, 0.3, 0.3)))
for n in (C, C + 4, C + 7, C + 12):
    parts.append((0.45, brass(midi(n - 12), 1.2, 0.35)))
    parts.append((0.45, bell(midi(n + 12), 1.8, 0.8, 0.25)))
tt = t_(0.6)
parts.append((0.45, np.sin(2 * np.pi * np.cumsum(50 + 100 * np.exp(-tt * 8)) / SR) * np.exp(-tt / 0.25) * 0.9))
save('u_get', mix(parts, 2.2), wet=0.35, size=1.2)


# 10) ガチャのはじめの空（2026-12-10）：空ごと・できごとごとの音
# 青空：明るいハープのアルペジオ
parts = [(i * 0.07, bell(midi(n), 1.2, 0.4, 0.5)) for i, n in enumerate([72, 76, 79, 84, 88, 91])]
save('s_day', mix(parts, 1.8), wet=0.3)
# 夜空：神秘的なチャイム（短調っぽく）＋低いパッド
t = t_(2.4)
pad = sum(np.sin(2 * np.pi * midi(n) * t) for n in (45, 52, 57)) * np.clip(t / 0.6, 0, 1) * np.exp(-t / 1.6) * 0.25
parts = [(0, pad)] + [(0.1 + i * 0.16, bell(midi(n), 1.6, 0.7, 0.4)) for i, n in enumerate([81, 76, 84, 88])]
save('s_night', mix(parts, 2.6), wet=0.45, size=1.3)
# 小鳥のさえずり
parts = []
for k in range(9):
    d = 0.12
    tt = t_(d)
    f0 = 2600 + rng.random() * 1400
    ch = np.sin(2 * np.pi * np.cumsum(f0 + 900 * np.sin(2 * np.pi * 30 * tt)) / SR) * env(len(tt), 0.005, 0.04)
    parts.append((k * 0.13 + rng.random() * 0.05, ch * 0.5))
save('s_birds', mix(parts, 1.6), wet=0.2)
# 流れ星：ヒューン（高い音が下がる）＋きらきら
d = 1.2
t = t_(d)
wh = (hp(noise(d), 3000) * np.sin(np.pi * t / d) ** 2) * 0.4 + sweep(3200, 1200, d, 0.15) * np.sin(np.pi * t / d)
parts = [(0, wh)] + [(0.3 + i * 0.08, bell(midi(n), 0.8, 0.25, 0.25)) for i, n in enumerate([96, 100, 103, 108])]
save('s_whoosh', mix(parts, 1.6), wet=0.35)
# 流星群：きらきらの雨＋何本ものヒューン＋盛り上がるパッド
d = 3.2
t = t_(d)
pad = sum(np.sin(2 * np.pi * midi(n) * t) * (1 + 0.3 * np.sin(2 * np.pi * 5 * t)) for n in (60, 64, 67, 72)) * np.clip(t / 1.5, 0, 1) * np.clip((d - t) / 0.6, 0, 1) * 0.15
parts = [(0, pad)]
for k in range(30):
    parts.append((rng.random() * 2.6, bell(midi(rng.choice([88, 91, 96, 100, 103, 108])), 0.8, 0.25, 0.2)))
for k in range(6):
    w = hp(noise(0.6), 3000) * np.sin(np.pi * t_(0.6) / 0.6) ** 2 * 0.3
    parts.append((k * 0.4, w))
save('s_shower', mix(parts, d), wet=0.4, size=1.3)
# 鼓動（竜の目）：ドクン、ドクン
parts = []
for at in (0, 0.55):
    tt = t_(0.4)
    th = np.sin(2 * np.pi * np.cumsum(45 + 40 * np.exp(-tt * 20)) / SR) * np.exp(-tt / 0.12)
    parts += [(at, th), (at + 0.16, th * 0.7)]
save('s_heart', mix(parts, 1.3), wet=0.15, gain=0.95)
# 竜の咆哮：のこぎり波のうなり＋ざらつき（フォルマントっぽく帯域を動かす）
d = 2.0
t = t_(d)
f = 90 + 60 * np.sin(np.pi * t / d) + 8 * np.sin(2 * np.pi * 9 * t)
ph = np.cumsum(f) / SR
saw = sum(np.sin(2 * np.pi * k * ph) / k for k in range(1, 30))
grit = lp(noise(d), 2500) * 0.6
x = (saw * 0.6 + grit) * np.clip(t / 0.08, 0, 1) * np.clip((d - t) / 0.6, 0, 1)
roar = lp(x, 1800) + hp(lp(x, 4000), 700) * 0.5
save('s_roar', roar, wet=0.35, size=1.4, gain=0.95)
# 天へ昇る：大きく上がるヒューン＋明るい和音
d = 2.2
t = t_(d)
rise = (lp(noise(d), 600) * (1 - t / d) + hp(noise(d), 2500) * (t / d)) * (t / d) * 0.8 + sweep(120, 900, d, 0.25) * (t / d)
parts = [(0, rise)] + [(1.6, bell(midi(n), 2.0, 1.0, 0.35)) for n in (72, 76, 79, 84, 88)] + [(1.6, brass(midi(n - 12), 1.2, 0.3)) for n in (72, 76, 79)]
save('s_rise', mix(parts, 3.4), wet=0.4, size=1.3)
# 鳳凰：高い鳴き声（ビブラート）＋炎のごうっ
d = 1.6
t = t_(d)
f = 1500 + 700 * np.sin(np.pi * t / d) + 60 * np.sin(2 * np.pi * 11 * t)
cry = sum(np.sin(2 * np.pi * k * np.cumsum(f) / SR) / k ** 1.5 for k in range(1, 6)) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.7) * 0.5
flame = lp(noise(d), 1500) * np.sin(np.pi * t / d) * 0.6
save('s_cry', cry + flame, wet=0.35)
# サンタ：鈴の音（シャンシャン）
parts = []
for k in range(10):
    n = int(0.25 * SR)
    jing = hp(noise(0.25), 5000) * env(n, 0.002, 0.06) * 0.4
    parts += [(k * 0.18, jing), (k * 0.18, bell(midi(96 + (k % 2) * 3), 0.5, 0.15, 0.2))]
save('s_bells', mix(parts, 2.2), wet=0.25)
# 日食：不気味な低いうなり＋ゴーン
d = 2.6
t = t_(d)
drone = (sweep(55, 45, d, 0.6) + np.sin(2 * np.pi * 58 * t) * 0.4) * np.clip(t / 0.5, 0, 1) * np.clip((d - t) / 0.5, 0, 1)
gong = sum(a * np.sin(2 * np.pi * 82 * k * t) * np.exp(-t / (1.8 / k ** .5)) for k, a in ((1, 1), (2.76, .5), (5.4, .3)))
save('s_drone', drone + gong * 0.4, wet=0.45, size=1.4)

# ラウンジのピアノ：ド(C5)〜ド(C6) の半音13音。弦2本（少しずらす）＋倍音（高いほど早く消える・少しずれる）＋ハンマーの音
PIANO_N = ['p_c', 'p_cs', 'p_d', 'p_ds', 'p_e', 'p_f', 'p_fs', 'p_g', 'p_gs', 'p_a', 'p_as', 'p_b', 'p_c2']
for i, name in enumerate(PIANO_N):
    f0 = midi(72 + i)
    d = 1.8
    t = t_(d)
    x = np.zeros_like(t)
    B = 0.0004  # 弦の固さ（倍音が少し高くずれる）
    for k in range(1, 13):
        fk = f0 * k * np.sqrt(1 + B * k * k)
        if fk > 16000:
            break
        amp = (1 / k ** 1.1) * (0.6 if k == 1 else 1.0) * np.exp(-((k - 3) ** 2) / 40)
        dec = 1.1 / (1 + 0.35 * (k - 1)) * (523 / f0) ** 0.3
        for det in (1.0, 1.0012):
            x += amp * np.sin(2 * np.pi * fk * det * t + k) * (0.62 * np.exp(-t / (dec * 0.35)) + 0.38 * np.exp(-t / (dec * 2.2)))
    x *= np.clip(t / 0.003, 0, 1)
    ham = lp(noise(0.04), 3000) * env(int(0.04 * SR), 0.001, 0.012) * 0.25
    x[:len(ham)] += ham
    save(name, x, wet=0.22, size=0.9, gain=0.85)
