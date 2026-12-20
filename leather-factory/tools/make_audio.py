"""Mofu Leather Tycoon の BGM・効果音を その場で 合成する（すべて自作）
出力：assets/audio/<name>.ogg
使い方: python3 -I tools/make_audio.py [名前...]  （leather-factory フォルダで）
"""
import os, subprocess, sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
OUT = 'assets/audio'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


# ================= 音の 部品 =================
def T(s):
    return np.arange(int(SR * s)) / SR


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env_ad(n, a=0.005, k=6.0):
    e = np.exp(-np.linspace(0, k, n))
    na = max(1, int(SR * a))
    e[:na] *= np.linspace(0, 1, min(na, n))
    return e


def adsr(n, a=0.01, d=0.1, sus=0.7, r=0.08):
    e = np.ones(n) * sus
    na, nd, nr = int(SR * a), int(SR * d), int(SR * r)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na)
    e[na:na + nd] = np.linspace(1, sus, nd)
    nr = min(nr, n)
    e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def phase(freq, n):
    return np.cumsum(np.broadcast_to(np.asarray(freq, dtype=float), n) / SR)


def sine(freq, s):
    n = int(SR * s)
    return np.sin(2 * np.pi * phase(freq, n))


def saw(freq, s):
    n = int(SR * s)
    ph = phase(freq, n)
    return 2 * (ph % 1) - 1


def square(freq, s, duty=0.5):
    n = int(SR * s)
    ph = phase(freq, n) % 1
    return np.where(ph < duty, 1.0, -1.0)


def tri(freq, s):
    n = int(SR * s)
    ph = phase(freq, n) % 1
    return 4 * np.abs(ph - 0.5) - 1


def noise(s):
    return rng.uniform(-1, 1, int(SR * s))


def lp(x, hz, order=2):
    b, a = butter(order, min(hz, SR / 2 - 100) / (SR / 2), 'low')
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), 'high')
    return lfilter(b, a, x)


def bp(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band')
    return lfilter(b, a, x)


def pluck(freq, s, bright=0.6, damp=0.996):
    n = int(SR * s)
    N = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, N)
    buf = np.convolve(buf, np.ones(2) / 2, mode='same') * (1 - bright) + buf * bright
    out = np.zeros(n + N + 1)
    out[:N] = buf
    i = N
    while i < n:
        j = min(i + N, n)
        prev = out[i - N:j - N + 1]
        out[i:j] = damp * 0.5 * (prev[:-1] + prev[1:])[: j - i]
        i = j
    x = out[:n]
    x[-200:] *= np.linspace(1, 0, 200)
    return x


def bell(freq, s, k=5):
    n = int(SR * s)
    x = sine(freq, s) + 0.45 * sine(freq * 2.76, s) * env_ad(n, 0.001, k * 1.6) + 0.2 * sine(freq * 5.4, s) * env_ad(n, 0.001, k * 2.5)
    return x * env_ad(n, 0.002, k)


def glock(freq, s=0.6):
    n = int(SR * s)
    return (sine(freq, s) + 0.3 * sine(freq * 4, s) * env_ad(n, 0.001, 18)) * env_ad(n, 0.001, 7)


def kick(s=0.35, f0=150, f1=45):
    n = int(SR * s)
    f = f1 + (f0 - f1) * np.exp(-np.linspace(0, 12, n))
    return sine(f, s) * env_ad(n, 0.001, 7) + lp(noise(s), 3000) * env_ad(n, 0.0005, 80) * 0.3


def snare(s=0.22):
    n = int(SR * s)
    return hp(noise(s), 1500) * env_ad(n, 0.001, 14) * 0.7 + sine(190, s) * env_ad(n, 0.001, 22) * 0.5


def hat(s=0.05, open_=False):
    n = int(SR * (0.25 if open_ else s))
    return hp(rng.uniform(-1, 1, n), 7000) * env_ad(n, 0.0005, 6 if open_ else 40) * 0.5


def clap(s=0.18):
    n = int(SR * s)
    x = bp(noise(s), 900, 3000)
    e = np.zeros(n)
    for d in (0, 0.012, 0.024):
        i = int(SR * d)
        e[i:] += env_ad(n - i, 0.0005, 30)
    return x * e * 0.8


def shaker(s=0.07):
    n = int(SR * s)
    return hp(noise(s), 5000) * np.sin(np.linspace(0, np.pi, n)) * 0.35


def tom(f=140, s=0.35):
    n = int(SR * s)
    return sine(f * (1 + 0.6 * np.exp(-np.linspace(0, 10, n))), s) * env_ad(n, 0.001, 8)


def brass(freq, s):
    n = int(SR * s)
    x = saw(freq, s) + 0.5 * saw(freq * 1.005, s)
    e = adsr(n, 0.03, 0.1, 0.8, 0.06)
    return lp(x, 1800) * e


def strings(freq, s):
    n = int(SR * s)
    x = saw(freq, s) + saw(freq * 1.004, s) + saw(freq * 0.996, s)
    return lp(x, 2400) * adsr(n, 0.06, 0.2, 0.8, 0.15) * 0.5


def lead(freq, s, duty=0.25, cut=3500, vib=0.0):
    n = int(SR * s)
    f = freq * (1 + vib * np.sin(np.linspace(0, s * 2 * np.pi * 6, n)))
    return lp(square(f, s, duty), cut) * adsr(n, 0.005, 0.08, 0.6, 0.04)


def bassn(freq, s, kind='tri'):
    n = int(SR * s)
    if kind == 'saw':
        x = lp(saw(freq, s), 700)
    elif kind == 'sq':
        x = lp(square(freq, s), 900)
    else:
        x = tri(freq, s) + 0.3 * sine(freq * 2, s)
    return x * adsr(n, 0.005, 0.1, 0.7, 0.03)


def plus(*xs):
    """長さの ちがう 音を 足す"""
    L = max(len(x) for x in xs)
    m = np.zeros(L)
    for x in xs:
        m[:len(x)] += x
    return m


def mix(*parts):
    L = max(int(SR * at) + len(x) for at, x in parts)
    m = np.zeros(L)
    for at, x in parts:
        i = int(SR * at)
        m[i:i + len(x)] += x
    return m


def save(name, x, vol=0.85):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1
    x = np.tanh(x / m * 1.15) / np.tanh(1.15) * vol
    wav = f'/tmp/lf_{name}.wav'
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{name}.ogg'], check=True)
    os.remove(wav)


# ================= 曲の 組み立て =================
CHORD = {'M': [0, 4, 7], 'm': [0, 3, 7], '7': [0, 4, 7, 10], 'm7': [0, 3, 7, 10], 'M7': [0, 4, 7, 11], 'sus': [0, 5, 7], 'dim': [0, 3, 6]}
MAJ = [0, 2, 4, 5, 7, 9, 11]
MIN = [0, 2, 3, 5, 7, 8, 10]


class Song:
    def __init__(self, bpm, bars):
        self.step = 60 / bpm / 4
        self.bars = bars
        self.total = int(SR * self.step * 16 * bars)
        self.m = np.zeros(self.total + SR * 4)

    def put(self, x, bar, k, vol=1.0):
        i = int(SR * (bar * 16 + k) * self.step)
        self.m[i:i + len(x)] += x * vol

    def done(self):
        tail = self.m[self.total:]
        m = self.m[:self.total].copy()
        m[:len(tail)] += tail
        return m


def melody(song, prog, key, scale, rhythms, voice, vol, octave=72, seed=1, rest_bars=()):
    """コードに 合う メロディを 作る（AABA の くりかえしで 曲らしく）"""
    r = np.random.default_rng(seed)
    phrases = {}
    cur = octave
    for b in range(song.bars):
        if b % len(prog) in rest_bars:
            continue
        sec = (b // 4) % 4
        tag = ('A' if sec != 2 else 'B', b % 4)
        root, q = prog[b % len(prog)]
        if tag not in phrases:
            rh = rhythms[r.integers(0, len(rhythms))]
            notes = []
            for idx, (k, l) in enumerate(rh):
                ct = [root + c for c in CHORD[q]]
                strong = k % 4 == 0
                cands = []
                for o in (-12, 0, 12, 24):
                    for deg in (ct if strong else [key + s for s in scale]):
                        n_ = deg + o
                        if octave - 7 <= n_ <= octave + 12:
                            cands.append(n_)
                cands.sort(key=lambda n_: abs(n_ - cur) + r.uniform(0, 3))
                cur = cands[0] if r.uniform() < 0.75 else cands[min(len(cands) - 1, 1)]
                notes.append((k, l, cur))
            phrases[tag] = notes
        for k, l, n_ in phrases[tag]:
            song.put(voice(note(n_), song.step * l + 0.03), b, k, vol)


def comp(song, prog, pattern, voice, vol, octave=60):
    for b in range(song.bars):
        root, q = prog[b % len(prog)]
        for k, l in pattern:
            for c in CHORD[q][:3]:
                n_ = root + c
                while n_ < octave:
                    n_ += 12
                while n_ >= octave + 12:
                    n_ -= 12
                song.put(voice(note(n_), song.step * l), b, k, vol / 3 ** 0.5)


def bassline(song, prog, pattern, kind, vol, octave=36):
    for b in range(song.bars):
        root, q = prog[b % len(prog)]
        base = octave + (root - octave) % 12
        for k, l, iv in pattern:
            song.put(bassn(note(base + iv), song.step * l, kind), b, k, vol)


def drums(song, pat, vol=1.0, fill=True):
    """pat: {'k': [..], 's': [..], 'h': [..], 'c': [..], 'o': [..], 'sh': [..]}"""
    for b in range(song.bars):
        last = fill and b % 8 == 7
        for k in range(16):
            if k in pat.get('k', ()):
                song.put(kick(), b, k, 0.9 * vol)
            if k in pat.get('s', ()):
                song.put(snare(), b, k, 0.5 * vol)
            if k in pat.get('c', ()):
                song.put(clap(), b, k, 0.5 * vol)
            if k in pat.get('h', ()):
                song.put(hat(), b, k, 0.35 * vol)
            if k in pat.get('o', ()):
                song.put(hat(open_=True), b, k, 0.25 * vol)
            if k in pat.get('sh', ()):
                song.put(shaker(), b, k, 0.5 * vol)
            if last and k >= 12:
                song.put(tom(180 - (k - 12) * 25), b, k, 0.45 * vol)


# ================= BGM =================
def bgm_main():  # ふだん：のんびり 工房（ウクレレ・グロッケン・ベース・シェイカー）
    s = Song(100, 16)
    prog = [(60, 'M'), (57, 'm'), (65, 'M'), (67, 'M'), (60, 'M'), (64, 'm'), (65, 'M'), (67, '7')]
    comp(s, prog, [(0, 3), (3, 2), (6, 2), (8, 3), (11, 2), (14, 2)], lambda f, l: pluck(f, l + 0.3, 0.55), 0.35, 60)
    bassline(s, prog, [(0, 4, 0), (6, 2, 7), (8, 4, 0), (12, 2, 7), (14, 2, 12)], 'tri', 0.35)
    melody(s, prog, 60, MAJ, [[(0, 2), (2, 2), (4, 4), (8, 2), (10, 2), (12, 4)], [(0, 3), (3, 1), (4, 2), (6, 2), (8, 6), (14, 2)], [(0, 4), (4, 4), (8, 2), (10, 2), (12, 2), (14, 2)]],
           lambda f, l: glock(f, max(0.5, l)), 0.32, 79, seed=3, rest_bars=(7,))
    drums(s, {'k': (0, 8), 'sh': (2, 6, 10, 14), 'h': (4, 12)}, 0.6)
    return s.done()


def bgm_fluff():  # もふもふフィーバー：はずむ 明るい 速い 曲
    s = Song(142, 16)
    prog = [(65, 'M'), (67, 'M'), (64, 'm'), (69, 'm'), (62, 'm'), (67, 'M'), (60, 'M'), (67, '7')]
    comp(s, prog, [(2, 1), (6, 1), (10, 1), (14, 1)], lambda f, l: lead(f, l + 0.05, 0.5, 2500) * 0.6, 0.5, 64)
    bassline(s, prog, [(0, 2, 0), (3, 1, 12), (4, 2, 0), (8, 2, 0), (11, 1, 12), (12, 2, 7), (14, 2, 5)], 'sq', 0.42)
    melody(s, prog, 60, MAJ, [[(0, 1), (1, 1), (2, 2), (4, 2), (6, 2), (8, 1), (9, 1), (10, 2), (12, 4)], [(0, 2), (2, 1), (3, 1), (4, 4), (8, 2), (10, 2), (12, 2), (14, 2)]],
           lambda f, l: plus(lead(f, l, 0.25, 4000) * 0.7, glock(f * 2, 0.3) * 0.3), 0.38, 76, seed=9)
    drums(s, {'k': (0, 4, 8, 12), 'c': (4, 12), 'h': (2, 6, 10, 14), 'o': (14,)}, 0.8)
    return s.done()


def bgm_rare():  # レアタイム：キラキラ ドキドキ（アルペジオ＋上がっていく コード）
    s = Song(128, 16)
    prog = [(62, 'm'), (70, 'M'), (65, 'M'), (72, 'M'), (62, 'm'), (70, 'M'), (67, 'm'), (69, '7')]
    for b in range(s.bars):
        root, q = prog[b % len(prog)]
        ch = [root + c for c in CHORD[q]] + [root + 12]
        for k in range(16):
            n_ = ch[[0, 1, 2, 3, 2, 1, 2, 3][k % 8]] + 12
            s.put(plus(lead(note(n_), s.step * 0.9, 0.5, 5000) * 0.5, glock(note(n_ + 12), 0.25) * 0.25), b, k, 0.22)
    comp(s, prog, [(0, 16)], lambda f, l: strings(f, l), 0.4, 57)
    bassline(s, prog, [(0, 3, 0), (3, 3, 0), (6, 2, 0), (8, 3, 0), (11, 3, 0), (14, 2, 7)], 'saw', 0.4)
    melody(s, prog, 62, MIN, [[(0, 4), (4, 2), (6, 2), (8, 6), (14, 2)], [(0, 2), (2, 2), (4, 4), (8, 4), (12, 4)]],
           lambda f, l: plus(bell(f, max(0.6, l), 3) * 0.8, lead(f, l, 0.5, 2500) * 0.3), 0.3, 79, seed=21)
    drums(s, {'k': (0, 6, 8), 's': (4, 12), 'h': tuple(range(0, 16, 2)), 'o': (14,)}, 0.75)
    return s.done()


def bgm_gold():  # ゴールドタイム：ファンキーで にぎやか（ブラス・スラップベース・コイン）
    s = Song(118, 16)
    prog = [(65, '7'), (65, '7'), (70, '7'), (65, '7'), (72, '7'), (70, '7'), (65, '7'), (72, '7')]
    for b in range(s.bars):
        root, q = prog[b % len(prog)]
        for k in (0, 3, 6, 10):
            for c in (4, 7, 10):
                n_ = 60 + (root + c - 60) % 12 + 7
                s.put(brass(note(n_), s.step * (2 if k != 10 else 4)), b, k, 0.13)
        if b % 2 == 1:
            s.put(bell(note(96), 0.5, 6), b, 14, 0.12)
            s.put(bell(note(100), 0.5, 6), b, 15, 0.12)
    bassline(s, prog, [(0, 1, 0), (2, 1, 12), (3, 1, 0), (6, 1, 10), (7, 1, 12), (8, 2, 0), (10, 1, 7), (11, 1, 10), (13, 1, 12), (14, 2, 7)], 'saw', 0.5)
    melody(s, prog, 65, [0, 3, 5, 6, 7, 10], [[(0, 2), (2, 1), (3, 1), (4, 2), (6, 2), (8, 4), (12, 2), (14, 2)], [(0, 1), (1, 1), (2, 2), (4, 1), (5, 1), (6, 2), (8, 8)]],
           lambda f, l: brass(f, l) * 0.9, 0.3, 77, seed=5)
    drums(s, {'k': (0, 7, 8, 10), 's': (4, 12), 'h': tuple(range(16)), 'o': (6, 14)}, 0.8)
    return s.done()


def bgm_mutant():  # 変異タイム：ふしぎで ドキドキ（マイナー・ゆれる リード・心臓の 鼓動）
    s = Song(132, 16)
    prog = [(57, 'm'), (57, 'm'), (53, 'M'), (55, 'M'), (57, 'm'), (60, 'M'), (52, 'M'), (52, '7')]
    for b in range(s.bars):
        root, q = prog[b % len(prog)]
        for k in range(16):
            n_ = 36 + (root - 36) % 12 + (12 if k % 4 == 2 else 0)
            s.put(bassn(note(n_), s.step * 0.9, 'saw'), b, k, 0.28)
        s.put(kick(0.3, 90, 40), b, 0, 0.9)
        s.put(kick(0.3, 90, 40), b, 3, 0.6)
    comp(s, prog, [(0, 16)], lambda f, l: strings(f, l) * 0.8, 0.35, 64)
    melody(s, prog, 57, MIN, [[(0, 6), (6, 2), (8, 6), (14, 2)], [(0, 3), (3, 3), (6, 2), (8, 8)]],
           lambda f, l: lead(f, l, 0.5, 1800, vib=0.02) * 0.9, 0.3, 74, seed=13)
    for b in range(0, s.bars, 2):
        s.put(sine(np.linspace(note(91), note(103), int(SR * 0.3)), 0.3) * env_ad(int(SR * 0.3), 0.01, 5), b, 12, 0.08)
    drums(s, {'s': (4, 12), 'h': tuple(range(0, 16, 2)), 'sh': (1, 5, 9, 13)}, 0.7)
    return s.done()


def bgm_boss():  # ボスラッシュ：はげしく ドキドキ（速い 弦・ブラス・タム）
    s = Song(152, 16)
    prog = [(52, 'm'), (52, 'm'), (48, 'M'), (50, 'M'), (52, 'm'), (55, 'M'), (57, 'm'), (59, '7')]
    for b in range(s.bars):
        root, q = prog[b % len(prog)]
        for k in range(16):
            n_ = 60 + (root - 60) % 12 + [0, 0, 7, 0, 12, 0, 7, 0][k % 8]
            s.put(strings(note(n_), s.step * 0.7) * 1.2, b, k, 0.2)
        for k in (0, 6, 12):
            for c in CHORD[q]:
                s.put(brass(note(48 + (root + c - 48) % 12 + 12), s.step * 2), b, k, 0.12)
        s.put(tom(110), b, 10, 0.5)
        s.put(tom(90), b, 11, 0.5)
    bassline(s, prog, [(k, 1, 0 if k % 4 else 12) for k in range(0, 16, 2)], 'saw', 0.5)
    melody(s, prog, 52, MIN, [[(0, 4), (4, 4), (8, 2), (10, 2), (12, 4)], [(0, 2), (2, 2), (4, 2), (6, 2), (8, 8)]],
           lambda f, l: plus(brass(f, l), lead(f * 2, l, 0.25, 3000) * 0.3), 0.3, 76, seed=31)
    drums(s, {'k': (0, 3, 6, 8, 11, 14), 's': (4, 12), 'h': tuple(range(0, 16, 2)), 'o': (14,)}, 0.9)
    return s.done()


# ================= 効果音 =================
def whoosh(s, f0, f1):
    n = int(SR * s)
    x = noise(s)
    out = np.zeros(n)
    for i, f in enumerate(np.geomspace(f0, f1, 10)):
        a, b = i * n // 10, (i + 1) * n // 10
        out[a:b] = bp(x, f * 0.7, f * 1.3)[a:b]
    return out * np.sin(np.linspace(0, np.pi, n)) ** 1.5


def blip(f0, f1, s=0.12, kind='sine'):
    n = int(SR * s)
    f = np.geomspace(f0, f1, n)
    x = sine(f, s) if kind == 'sine' else lp(square(f, s), 4000) * 0.6
    return x * env_ad(n, 0.002, 8)


def sfx_shot_fluff():  # ぽふっ
    return mix((0, blip(500, 180, 0.12)), (0, lp(noise(0.08), 1500) * env_ad(int(SR * 0.08), 0.001, 30) * 0.6), (0.01, whoosh(0.18, 2000, 600) * 0.4))


def sfx_shot_bubble():  # ぷくっ
    return mix((0, blip(300, 1200, 0.09)), (0.04, blip(500, 1600, 0.07) * 0.6), (0, whoosh(0.12, 3000, 1200) * 0.2))


def sfx_shot_twin():  # ぽぽっ
    return mix((0, sfx_shot_fluff()), (0.07, sfx_shot_fluff() * 0.8))


def sfx_shot_net():  # シュバッ
    return mix((0, whoosh(0.3, 600, 4000) * 0.9), (0, blip(900, 300, 0.15, 'sq') * 0.4), (0.12, lp(noise(0.1), 3000) * env_ad(int(SR * 0.1), 0.001, 20) * 0.3))


def sfx_shot_cannon():  # ドゥン！ もこっ
    return mix((0, kick(0.5, 120, 35) * 1.2), (0, lp(noise(0.4), 900) * env_ad(int(SR * 0.4), 0.001, 8) * 0.8), (0.02, blip(400, 150, 0.2) * 0.5))


def sfx_shot_rainbow():  # キュイン
    return mix((0, blip(800, 2400, 0.1, 'sq') * 0.5), (0.03, glock(note(96), 0.3) * 0.4), (0.06, glock(note(100), 0.3) * 0.3), (0, whoosh(0.18, 2000, 6000) * 0.3))


def sfx_shot_star():  # ズドーン＋キラーン
    return mix((0, kick(0.4, 160, 40)), (0, blip(1500, 300, 0.3, 'sq') * 0.4), (0.05, bell(note(96), 0.7, 5) * 0.5), (0.1, bell(note(103), 0.7, 5) * 0.4), (0, whoosh(0.3, 1500, 7000) * 0.4))


def sfx_hit():  # ぽふん（当たった）
    n = int(SR * 0.15)
    return plus(lp(noise(0.15), 900) * env_ad(n, 0.001, 18), blip(260, 140, 0.12) * 0.6)


def sfx_pop():  # ポンッ！（毛が ぬける）
    return mix((0, blip(200, 900, 0.07) * 0.8), (0, lp(noise(0.1), 2500) * env_ad(int(SR * 0.1), 0.0005, 25) * 0.7), (0.05, glock(note(88), 0.5) * 0.35), (0.09, glock(note(93), 0.5) * 0.3))


def sfx_pick():  # ひろう：ピロッ
    return mix((0, glock(note(84), 0.25) * 0.6), (0.06, glock(note(91), 0.35) * 0.6))


def sfx_rare():  # レア：キラリラリーン
    return mix(*[(i * 0.06, bell(note(m), 0.9, 5) * 0.5) for i, m in enumerate([84, 88, 91, 96, 100])])


def sfx_dex():  # 図鑑登録：ページ＋ファンファーレ
    page = whoosh(0.25, 1500, 5000) * 0.4
    fan = [(0.18 + i * 0.1, brass(note(m), 0.16 if i < 3 else 0.6) * 0.5) for i, m in enumerate([72, 76, 79, 84])]
    return mix((0, page), *fan, (0.5, bell(note(96), 1.0, 4) * 0.4), (0.52, bell(note(100), 1.0, 4) * 0.3))


def sfx_event():  # 〇〇タイム スタート：ジャジャーン！
    hits = [(0, 0.12, [60, 64, 67]), (0.15, 0.12, [62, 65, 69]), (0.3, 1.2, [64, 67, 72, 76])]
    parts = []
    for at, l, ch in hits:
        for m in ch:
            parts.append((at, brass(note(m), l) * 0.4))
            parts.append((at, strings(note(m), l) * 0.3))
        parts.append((at, kick(0.4) * 0.8))
    parts.append((0.3, lp(noise(1.2), 6000) * env_ad(int(SR * 1.2), 0.001, 4) * 0.3))
    parts += [(0.35 + i * 0.05, glock(note(m), 0.6) * 0.3) for i, m in enumerate([84, 88, 91, 96, 100, 103])]
    return mix(*parts)


def sfx_event_end():  # おしまい：ポロロン↓
    return mix(*[(i * 0.09, glock(note(m), 0.7) * 0.5) for i, m in enumerate([84, 79, 76, 72])])


def sfx_equip():  # カチャッ
    n = int(SR * 0.06)
    c = hp(noise(0.06), 2500) * env_ad(n, 0.0005, 40)
    return mix((0, c), (0.07, c * 0.8), (0.07, blip(1200, 900, 0.08) * 0.4))


def sfx_buy():  # チーン！（レジ）
    return mix((0, sfx_equip() * 0.6), (0.08, bell(note(93), 1.0, 4) * 0.7), (0.08, bell(note(100), 1.0, 4) * 0.4))


def sfx_rebirth():  # 再生：ゴォォ↑ → パァーン
    s = 2.0
    n = int(SR * s)
    t = np.linspace(0, 1, n)
    up = (sine(120 * 2 ** (t * 4), s) + 0.4 * saw(120 * 2 ** (t * 4), s) * 0.3) * t ** 2 * 0.4
    w = whoosh(s, 300, 6000) * t * 0.5
    chord = [(1.9, strings(note(m), 1.6) * 0.5) for m in (60, 64, 67, 72, 76)]
    return mix((0, plus(up, w)), *chord, (1.9, kick(0.6) * 0.8), *[(1.95 + i * 0.05, bell(note(m), 1.2, 3) * 0.35) for i, m in enumerate([84, 88, 91, 96, 100])])


def sfx_sew():  # ミシン：ダダダッ
    parts = []
    for i in range(8):
        n = int(SR * 0.04)
        parts.append((i * 0.055, (bp(noise(0.04), 800, 2500) * env_ad(n, 0.0005, 20) + sine(140, 0.04) * env_ad(n, 0.001, 15) * 0.5)))
    return mix(*parts)


def sfx_dye():  # 染める：とぷん
    return mix((0, blip(150, 600, 0.15) * 0.8), (0.08, blip(300, 900, 0.1) * 0.4), (0, lp(noise(0.3), 1200) * env_ad(int(SR * 0.3), 0.01, 10) * 0.3))


def sfx_tan():  # 桶：じゃぶじゃぶ
    parts = [(i * 0.13, blip(200 + i * 40, 500 + i * 60, 0.12) * 0.5 + lp(noise(0.12), 1500) * env_ad(int(SR * 0.12), 0.01, 12) * 0.4) for i in range(4)]
    return mix(*parts)


def sfx_stow():  # 銃を しまう：シュッ
    return mix((0, whoosh(0.2, 3000, 800) * 0.7), (0.15, sfx_equip() * 0.4))


def sfx_close():  # 画面を とじる：ぽこっ
    return blip(700, 350, 0.1) * 0.7


def sfx_tab():  # タブ：コッ
    n = int(SR * 0.05)
    return sine(1300, 0.05) * env_ad(n, 0.0005, 30) + bp(noise(0.05), 2000, 5000) * env_ad(n, 0.0005, 50) * 0.3


def sfx_splash():  # はんい：ぼふーん
    s = 0.7
    n = int(SR * s)
    return mix((0, kick(0.5, 100, 40)), (0, lp(noise(s), 1500) * env_ad(n, 0.005, 5) * 0.8), (0.05, glock(note(84), 0.5) * 0.3))


def sfx_mutant():  # 変異が 出た：ふぉわわん
    s = 0.8
    n = int(SR * s)
    f = 400 * (1 + 0.3 * np.sin(np.linspace(0, 18, n)))
    return plus(lead(f, s, 0.5, 2000, 0) * env_ad(n, 0.05, 3) * 0.5, bell(note(91), 0.8, 4) * 0.3)


def sfx_boss():  # ボス：ゴゴゴ…モォォー
    s = 1.6
    n = int(SR * s)
    rumble = lp(noise(s), 200) * np.sin(np.linspace(0, np.pi, n)) * 1.2
    moo = lp(saw(np.linspace(130, 95, n), s), 700) * adsr(n, 0.2, 0.3, 0.7, 0.4) * 0.5
    return plus(rumble, moo)


def sfx_craft():  # できあがり：ぽんっ ♪
    return mix((0, sfx_sew() * 0.5), (0.4, glock(note(79), 0.4) * 0.6), (0.48, glock(note(84), 0.6) * 0.6))


def sfx_sell():  # 売れた：チャリン
    return mix((0, bell(note(96), 0.5, 7) * 0.5), (0.05, bell(note(101), 0.6, 6) * 0.5), (0, hp(noise(0.08), 4000) * env_ad(int(SR * 0.08), 0.001, 25) * 0.3))


ALL = {k: v for k, v in dict(globals()).items() if (k.startswith('bgm_') or k.startswith('sfx_')) and callable(v)}

if __name__ == '__main__':
    only = sys.argv[1:]
    for name, fn in ALL.items():
        if only and name not in only:
            continue
        x = fn()
        save(name, x, 0.8 if name.startswith('bgm') else 0.85)
        print(name, round(len(x) / SR, 2), 's', flush=True)
