"""寿司を飛ばして届けろ の効果音・BGM をその場で合成する（和風。すべて自作）
出力：assets/audio/<name>.ogg
使い方: python3 -I tools/make_audio.py （sushi-fling フォルダで）
"""
import os, subprocess
import numpy as np
from scipy.io import wavfile

SR = 44100
OUT = 'assets/audio'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)


def T(sec):
    return np.arange(int(SR * sec)) / SR


def note(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def decay(n, k):
    return np.exp(-np.linspace(0, k, n))


def pluck(freq, sec, bright=0.5, damp=0.996):
    """琴・三味線っぽい はじく音（Karplus-Strong）"""
    n = int(SR * sec)
    N = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, N)
    if bright < 1:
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


def sine(freq, sec):
    ph = np.cumsum(np.broadcast_to(freq, int(SR * sec)) / SR)
    return np.sin(2 * np.pi * ph)


def noise(sec):
    return rng.uniform(-1, 1, int(SR * sec))


def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode='same') if k > 1 else x


def bell(freq, sec, k=5):
    n = int(SR * sec)
    x = sine(freq, sec) + 0.5 * sine(freq * 2.76, sec) * decay(n, k * 1.6) + 0.25 * sine(freq * 5.4, sec) * decay(n, k * 2.5)
    return x * decay(n, k)


def wood(freq=900, sec=0.12):
    n = int(SR * sec)
    return (sine(freq, sec) * 0.8 + lowpass(noise(sec), 3) * 0.3) * decay(n, 40)


def taiko(sec=0.5, f0=110, f1=55):
    n = int(SR * sec)
    return (sine(np.linspace(f0, f1, n), sec) + lowpass(noise(sec), 30) * 0.4 * decay(n, 25)) * decay(n, 8)


def mix(*parts):
    L = max(int(SR * at) + len(x) for at, x in parts)
    m = np.zeros(L)
    for at, x in parts:
        i = int(SR * at)
        m[i:i + len(x)] += x
    return m


def save(name, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1
    x = x / m * vol
    wav = f'/tmp/sf_{name}.wav'
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{name}.ogg'], check=True)
    os.remove(wav)


# ---------------- 効果音 ----------------
def sfx_stop():  # ゲージを止める：カッ
    return mix((0, wood(1100)), (0.0, wood(700) * 0.4))


def sfx_throw():  # 投げる：ヒュッ
    s = 0.35
    n = int(SR * s)
    x = noise(s)
    out = np.zeros(n)
    for i, k in enumerate(np.linspace(18, 3, 8)):
        a, b = i * n // 8, (i + 1) * n // 8
        out[a:b] = lowpass(x, int(k))[a:b]
    env = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return out * env + sine(np.linspace(300, 900, n), s) * env * 0.15


def sfx_wasabi():  # わさびブースト：シュワーン↑
    s = 0.45
    n = int(SR * s)
    up = sine(np.linspace(300, 1400, n), s) * decay(n, 3) * 0.5
    fizz = lowpass(noise(s), 2) * decay(n, 5) * 0.5
    return mix((0, up + fizz), (0.12, bell(note(88), 0.4, 8) * 0.3), (0.2, bell(note(93), 0.4, 8) * 0.3))


def sfx_bounce():  # かさで跳ねる：ぽよん
    s = 0.45
    n = int(SR * s)
    f = 220 + 260 * np.abs(np.sin(np.linspace(0, 3.2 * np.pi, n))) * decay(n, 2)
    return sine(f, s) * decay(n, 5)


def sfx_catch():  # キャッチ：琴のじゃらん
    ns = [67, 69, 72, 74, 76]
    return mix(*[(i * 0.06, pluck(note(m), 0.9, 0.6) * 0.8) for i, m in enumerate(ns)])


def sfx_perfect():  # ぴったり：キラキラ
    ns = [84, 88, 91, 96]
    return mix(*[(i * 0.07, bell(note(m), 0.8, 6) * 0.6) for i, m in enumerate(ns)], (0, sfx_catch() * 0.6))


def sfx_miss():  # とどかない：ぽてっ
    s = 0.3
    n = int(SR * s)
    return sine(np.linspace(260, 120, n), s) * decay(n, 12) + lowpass(noise(s), 20) * decay(n, 20) * 0.5


def sfx_gate():  # ゲートにゴン
    s = 0.9
    n = int(SR * s)
    return mix((0, taiko(0.6, 90, 45)), (0, bell(155, s, 4) * 0.35), (0, bell(233, s, 5) * 0.2))


def sfx_glow():  # 光るネタ：シャラララン
    ns = [79, 84, 86, 91, 96, 98, 103]
    return mix(*[(i * 0.05, bell(note(m), 1.0, 5) * 0.5) for i, m in enumerate(ns)])


def sfx_merge():  # 合体：ポン！キラッ
    s = 0.15
    n = int(SR * s)
    pop = sine(np.linspace(500, 1200, n), s) * decay(n, 15)
    return mix((0, pop), (0.08, bell(note(91), 0.7, 6) * 0.6), (0.16, bell(note(96), 0.7, 6) * 0.5))


def sfx_lane():  # レーンの寿司をつつく：ぷにっ
    s = 0.12
    n = int(SR * s)
    return mix((0, sine(np.linspace(700, 1000, n), s) * decay(n, 18)), (0, pluck(note(84), 0.15, 0.4) * 0.3))


def sfx_gold():  # 金のお客さん：チーン
    return mix((0, bell(note(81), 1.4, 3)), (0.12, bell(note(88), 1.2, 3) * 0.6))


def sfx_open():  # パネルを開く：ポン
    return pluck(note(79), 0.3, 0.5)


# ---------------- BGM（ループ） ----------------
# 和風の音階（ド レ ミ ソ ラ）で 明るく
def song(bpm, bars, chords, mel, fest=False):
    beat = 60 / bpm
    step = beat / 4
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 2)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    for b in range(bars):
        root = chords[b % len(chords)]
        for k in range(16):
            at = (b * 16 + k) * step
            # ベース（三味線っぽく はじく）
            if k % 4 == 0 or (k % 8 == 6):
                bn = 43 + (root % 12) + (7 if k == 8 else 0)
                put(pluck(note(bn), step * 3, 0.7, 0.993) * 0.55, at)
            # 琴の伴奏
            if k % 4 == 2:
                for d, iv in enumerate([0, 7, 12]):
                    put(pluck(note(60 + (root % 12) + iv), step * 4, 0.5) * 0.12, at + d * 0.015)
            # たいこ・ひょうしぎ
            if fest:
                if k in (0, 3, 8, 10):
                    put(taiko(0.4, 120, 60) * 0.6, at)
                if k % 4 == 2:
                    put(wood(1300, 0.08) * 0.2, at)
                if k == 12:
                    put(taiko(0.25, 200, 140) * 0.35, at)
            else:
                if k in (0, 8):
                    put(taiko(0.35, 100, 60) * 0.35, at)
                if k % 4 == 2:
                    put(wood(1200, 0.07) * 0.12, at)
    for b in range(bars):
        for k, n_, l in mel[b % len(mel)]:
            at = (b * 16 + k) * step
            s = step * l
            if fest:
                # 笛っぽい音（ゆれる）
                nn = int(SR * s)
                vib = note(n_) * (1 + 0.012 * np.sin(np.linspace(0, s * 2 * np.pi * 6, nn)))
                env = np.minimum(1, np.linspace(0, 8, nn)) * np.minimum(1, np.linspace(6, 0, nn))
                put((sine(vib, s) + 0.2 * sine(vib * 2, s)) * env * 0.22, at)
            else:
                put(pluck(note(n_), s + 0.4, 0.55) * 0.35, at)
    # ループのつなぎめ：はみ出た分を頭に足す
    tail = m[total:]
    m = m[:total]
    m[:len(tail)] += tail
    return m


def bgm_main():
    chords = [60, 57, 65, 67]
    C = 72
    mel = [
        [(0, C + 4, 2), (2, C + 7, 2), (4, C + 9, 4), (10, C + 7, 2), (12, C + 4, 4)],
        [(0, C + 2, 2), (2, C + 4, 2), (4, C + 7, 2), (6, C + 4, 2), (8, C + 2, 6)],
        [(0, C + 9, 2), (2, C + 7, 2), (4, C + 9, 2), (6, C + 12, 2), (8, C + 9, 4), (12, C + 7, 4)],
        [(0, C + 4, 2), (2, C + 2, 2), (4, C, 4), (10, C + 2, 2), (12, C + 4, 4)],
        [(0, C + 7, 3), (4, C + 9, 2), (6, C + 7, 2), (8, C + 4, 4), (12, C + 2, 4)],
        [(0, C + 4, 2), (2, C + 7, 2), (4, C + 12, 4), (8, C + 9, 4), (12, C + 7, 4)],
        [(0, C + 9, 2), (2, C + 12, 2), (4, C + 14, 4), (8, C + 12, 2), (10, C + 9, 2), (12, C + 7, 4)],
        [(0, C + 4, 4), (4, C + 2, 4), (8, C, 8)],
    ]
    return song(108, 16, chords, mel)


def bgm_fest():
    chords = [62, 62, 67, 69]
    C = 74
    mel = [
        [(0, C, 2), (2, C + 3, 2), (4, C + 5, 2), (6, C + 7, 2), (8, C + 10, 4), (12, C + 7, 4)],
        [(0, C + 5, 2), (2, C + 7, 2), (4, C + 5, 2), (6, C + 3, 2), (8, C, 8)],
        [(0, C + 7, 2), (2, C + 10, 2), (4, C + 12, 4), (8, C + 10, 2), (10, C + 7, 2), (12, C + 5, 4)],
        [(0, C + 3, 2), (2, C + 5, 2), (4, C + 3, 2), (6, C, 2), (8, C - 2, 4), (12, C, 4)],
    ]
    return song(132, 16, chords, mel, fest=True)


# ---------------- 追加（v73）：飛んでいるときの ハラハラ曲・光の玉の演出の音 ----------------
def bgm_fly():  # 飛んでいる：ハラハラ（陰音階・速い三味線のきざみ・たいこ・時計の音）
    bpm = 152
    step = 60 / bpm / 4
    bars = 8
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 3)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    D = 38  # レ
    roots = [0, 0, -4, -2, 0, 0, 1, -2]  # レ レ シ♭ ド レ レ ミ♭ ド
    pat = [0, 0, 12, 0, 7, 0, 13, 0, 0, 0, 12, 0, 10, 0, 7, 5]
    for b in range(bars):
        r = D + roots[b]
        for k in range(16):
            at = (b * 16 + k) * step
            # 三味線のきざみ（16 分）
            acc = 1.0 if k % 4 == 0 else 0.6
            put(pluck(note(r + 12 + pat[k]), step * 2.5, 0.75, 0.99) * 0.22 * acc, at)
            # たいこ（つまずくリズム）
            if k in (0, 6, 8, 11, 14):
                put(taiko(0.35, 120, 55) * (0.7 if k in (0, 8) else 0.45), at)
            # 時計のチクタク（8 分）
            if k % 2 == 0:
                put(wood(1700 if k % 4 == 0 else 1400, 0.05) * 0.12, at)
        # 小節の 終わりに たいこの連打（4・8 小節目）
        if b % 4 == 3:
            for j in range(4):
                put(taiko(0.2, 180, 110) * (0.3 + 0.1 * j), (b * 16 + 12 + j) * step)
        # （v118）弦の うなり（トレモロ）は 「ぶーん」と ふるえて 聞こえるので やめた
    # 笛の 合いの手（高い音で ヒューッ）
    for b in (1, 3, 5, 7):
        at = (b * 16 + 8) * step
        s = step * 6
        nn = int(SR * s)
        f = note(D + 36 + roots[b]) * (1 + 0.06 * np.linspace(0, 1, nn) ** 2) * (1 + 0.01 * np.sin(np.linspace(0, s * 2 * np.pi * 7, nn)))
        env = np.minimum(1, np.linspace(0, 6, nn)) * np.minimum(1, np.linspace(4, 0, nn))
        put((sine(f, s) + 0.25 * sine(f * 2, s)) * env * 0.13, at)
    tail = m[total:]
    m = m[:total]
    m[:len(tail)] += tail
    return m


def sfx_riser():  # 光の玉が降りてくる：だんだん高く・明るくなる シュワァァ…（4.4 秒）
    s = 4.4
    n = int(SR * s)
    t = np.linspace(0, 1, n)
    out = np.zeros(n)
    x = noise(s)
    # 風の音：だんだん 明るく
    for i, k in enumerate(np.linspace(40, 2, 16)):
        a, b = i * n // 16, (i + 1) * n // 16
        out[a:b] = lowpass(x, int(k))[a:b]
    out *= (0.15 + 0.85 * t ** 2) * 0.35
    # 上がっていく音（2 つ ずらして ゆらぐ）
    f = 180 * 2 ** (t * 2.6)
    up = (sine(f, s) + 0.5 * sine(f * 1.007, s) + 0.3 * sine(f * 2, s)) * (0.1 + 0.9 * t ** 1.5) * 0.3
    # キラキラが だんだん ふえる
    parts = [(0, out + up)]
    tt = 0.2
    scale = [86, 88, 91, 93, 96, 98, 100, 103, 105, 108]
    while tt < s - 0.1:
        k = tt / s
        parts.append((tt, bell(note(scale[int(rng.integers(0, len(scale)))]), 0.5, 9) * (0.08 + 0.25 * k)))
        tt += 0.32 - 0.25 * k
    y = mix(*parts)[:n]
    y[-300:] *= np.linspace(1, 0, 300)
    return y


def sfx_burst():  # はじける：ドーン＋シャララン
    s = 1.8
    n = int(SR * s)
    crash = lowpass(noise(s), 2) * decay(n, 6) * 0.5
    boom = taiko(1.2, 90, 35) * 1.2
    ns = [84, 88, 91, 96, 100, 103]
    return mix((0, boom), (0, crash), *[(0.03 + i * 0.04, bell(note(m_), 1.2, 4) * 0.4) for i, m_ in enumerate(ns)], (0, pluck(note(50), 1.5, 0.8) * 0.6))


def sfx_count():  # 数字が ふえる：ピッ（高さは ゲームで変える）
    s = 0.09
    n = int(SR * s)
    return (sine(note(84), s) + 0.4 * sine(note(96), s)) * decay(n, 25)


def sfx_tierup():  # レアが上がる：ジャーン！（琴＋鐘＋たいこ）
    ns = [62, 69, 74, 77, 81, 86]
    return mix((0, taiko(0.6, 140, 60) * 0.8), *[(i * 0.025, pluck(note(m_), 1.2, 0.7) * 0.5) for i, m_ in enumerate(ns)], (0.05, bell(note(93), 1.2, 4) * 0.5), (0.1, bell(note(98), 1.0, 5) * 0.35))


def sfx_heart():  # 心臓：ドクン
    s = 0.3
    n = int(SR * s)
    return sine(np.linspace(75, 40, n), s) * decay(n, 10) + lowpass(noise(s), 60) * decay(n, 30) * 0.3



# ---------------- 追加（v116）：〇〇タイムごとの BGM ----------------
def _loop(m, total):
    tail = m[total:]
    m = m[:total]
    m[:len(tail)] += tail
    return m


def flute(freq, s, vib=0.012, breath=0.15):
    """笛（ゆれる＋息の音）"""
    nn = int(SR * s)
    f = freq * (1 + vib * np.sin(np.linspace(0, s * 2 * np.pi * 5.5, nn)))
    env = np.minimum(1, np.linspace(0, 7, nn)) * np.minimum(1, np.linspace(5, 0, nn))
    br = lowpass(noise(s), 4) * breath * env
    return ((sine(f, s) + 0.25 * sine(f * 2, s) + 0.08 * sine(f * 3, s)) * env + br)


def bgm_kaze():  # 風タイム：さわやか・速い琴のアルペジオ・笛・風の音
    bpm = 126
    step = 60 / bpm / 4
    bars = 16
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 3)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    roots = [65, 67, 64, 69, 65, 67, 72, 67]  # F G E A F G C G（明るい）
    arp = [0, 7, 12, 16, 19, 16, 12, 7]
    for b in range(bars):
        r = roots[b % len(roots)]
        for k in range(16):
            at = (b * 16 + k) * step
            # 琴のアルペジオ（流れる 16 分）
            iv = arp[k % 8] if r % 12 in (5, 7, 0) else [0, 7, 12, 15, 19, 15, 12, 7][k % 8]
            put(pluck(note(r - 12 + iv), step * 3, 0.6) * (0.16 if k % 4 == 0 else 0.1), at)
            if k in (0, 10):
                put(pluck(note(r - 24), step * 6, 0.7, 0.994) * 0.45, at)
            if k in (4, 12):
                put(wood(1500, 0.05) * 0.1, at)
            if k % 2 == 1:
                put(lowpass(noise(0.05), 2) * decay(int(SR * 0.05), 30) * 0.05, at)  # シャッ（すず）
        # 風の ふきぬけ（ゆっくり ふくらむ ノイズ）
        if b % 4 == 0:
            s = step * 64
            nn = int(SR * s)
            w = lowpass(noise(s), 25) * np.sin(np.linspace(0, np.pi, nn)) ** 2
            w *= 0.7 + 0.3 * np.sin(np.linspace(0, s * 2 * np.pi * 0.7, nn))
            put(w * 0.18, b * 16 * step)
    C = 79
    mel = [
        [(0, C, 3), (3, C + 2, 1), (4, C + 4, 4), (8, C + 7, 4), (12, C + 4, 4)],
        [(0, C + 2, 2), (2, C + 4, 2), (4, C + 2, 2), (6, C, 2), (8, C - 3, 8)],
        [(0, C + 4, 2), (2, C + 7, 2), (4, C + 9, 6), (10, C + 7, 2), (12, C + 4, 4)],
        [(0, C + 2, 4), (4, C + 4, 2), (6, C + 2, 2), (8, C, 8)],
    ]
    for b in range(bars):
        if b % 8 >= 6:
            continue  # ときどき 笛は おやすみ
        for k, n_, l in mel[b % len(mel)]:
            s = step * l + 0.05
            nn = int(SR * s)
            # 音の さいごを 上に すべらせる（風っぽく）
            put(flute(note(n_), s) * 0.2, (b * 16 + k) * step)
    return _loop(m, total)


def bgm_tairyo():  # 大漁タイム：漁師の 民謡ふう・大だいこ・手びょうし・かけ声・波
    bpm = 138
    step = 60 / bpm / 4
    bars = 16
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 3)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    def clap():
        s = 0.12
        return lowpass(noise(s), 2) * decay(int(SR * s), 35)

    def yell(f0, s=0.35):  # 「ソーレ！」っぽい かけ声（声のような うなり）
        nn = int(SR * s)
        f = np.linspace(f0 * 1.15, f0 * 0.85, nn)
        env = np.minimum(1, np.linspace(0, 10, nn)) * np.minimum(1, np.linspace(4, 0, nn))
        x = sum(sine(f * h, s) / h for h in range(1, 7))
        form = lowpass(noise(s), 3) * 0.2
        return (x + form) * env

    roots = [62, 62, 67, 69, 62, 62, 67, 62]  # レの 民謡音階
    for b in range(bars):
        r = roots[b % len(roots)]
        for k in range(16):
            at = (b * 16 + k) * step
            # 大だいこ ドン・ドドン
            if k in (0, 6, 8):
                put(taiko(0.5, 95, 48) * 0.8, at)
            if k in (4, 12):
                put(taiko(0.2, 260, 180) * 0.35, at)  # しめだいこ
                put(clap() * 0.35, at)
            # 三味線（どっしり）
            if k % 4 == 0 or k % 8 == 3:
                put(pluck(note(r - 12 + (7 if k == 8 else 0)), step * 3, 0.8, 0.992) * 0.4, at)
            if k % 4 == 2:
                for d, iv in enumerate([0, 5, 12]):
                    put(pluck(note(r + iv), step * 3, 0.7) * 0.1, at + d * 0.012)
        # 4 小節ごとに かけ声（ソーレ・ヨイショ）
        if b % 4 == 3:
            put(yell(220, 0.32) * 0.16, (b * 16 + 8) * step)
            put(yell(260, 0.4) * 0.16, (b * 16 + 12) * step)
        # 波の音
        if b % 2 == 0:
            s = step * 32
            nn = int(SR * s)
            w = lowpass(noise(s), 40) * (np.sin(np.linspace(0, np.pi, nn)) ** 3)
            put(w * 0.12, b * 16 * step)
    C = 74
    mel = [  # 民謡ふう（ラ・ド・レ・ミ・ソ）
        [(0, C + 7, 2), (2, C + 10, 2), (4, C + 12, 6), (10, C + 10, 2), (12, C + 7, 4)],
        [(0, C + 5, 2), (2, C + 7, 2), (4, C + 5, 2), (6, C + 3, 2), (8, C, 6), (14, C + 3, 2)],
        [(0, C + 5, 4), (4, C + 7, 2), (6, C + 10, 2), (8, C + 12, 4), (12, C + 15, 4)],
        [(0, C + 12, 2), (2, C + 10, 2), (4, C + 7, 2), (6, C + 5, 2), (8, C + 7, 8)],
    ]
    for b in range(bars):
        for k, n_, l in mel[b % len(mel)]:
            s = step * l + 0.05
            # 篠笛（大きく ゆらす）＋ 三味線で なぞる
            put(flute(note(n_), s, vib=0.02, breath=0.1) * 0.2, (b * 16 + k) * step)
            put(pluck(note(n_ - 12), s + 0.3, 0.6) * 0.12, (b * 16 + k) * step)
    return _loop(m, total)


def bgm_moon():  # 満月タイム：しっとり・都節の 尺八ふう・鐘・ゆっくりの 琴
    bpm = 76
    step = 60 / bpm / 4
    bars = 12
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 5)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    roots = [57, 57, 53, 52, 57, 50, 52, 52]  # ラ ラ ファ ミ ラ レ ミ ミ（都節）
    for b in range(bars):
        r = roots[b % len(roots)]
        # ゆっくり ひろがる 和音（ふわっと）
        s = step * 16 + 1.0
        nn = int(SR * s)
        env = np.minimum(1, np.linspace(0, 3, nn)) * np.minimum(1, np.linspace(3, 0, nn))
        pad = sum(sine(note(r + iv), s) * a for iv, a in ((0, 1), (7, 0.6), (12, 0.5), (15 if r % 12 != 4 else 13, 0.3)))
        put(pad * env * 0.05, b * 16 * step)
        for k in range(16):
            at = (b * 16 + k) * step
            if k == 0:
                put(pluck(note(r - 12), step * 10, 0.4, 0.997) * 0.4, at)
            if k in (4, 6, 10, 12):
                iv = {4: 7, 6: 12, 10: 8 if r % 12 == 9 else 7, 12: 3 if r % 12 == 9 else 5}[k]
                put(pluck(note(r + iv), step * 6, 0.45, 0.996) * 0.14, at)
        # 鐘（2 小節に 1 回）
        if b % 2 == 0:
            put(bell(note(r + 24), 3.0, 1.6) * 0.12, b * 16 * step)
        # 虫の声（りーん）
        if b % 3 == 1:
            for j in range(6):
                put(sine(4200, 0.05) * decay(int(SR * 0.05), 6) * 0.025, (b * 16 + 9) * step + j * 0.07)
    C = 69
    mel = [  # ラ シ♭ レ ミ ファ
        [(0, C + 12, 6), (6, C + 13, 2), (8, C + 12, 4), (12, C + 7, 4)],
        [(0, C + 8, 4), (4, C + 7, 4), (8, C + 5, 8)],
        [(0, C + 5, 4), (4, C + 7, 2), (6, C + 8, 2), (8, C + 12, 8)],
        [(0, C + 13, 4), (4, C + 12, 4), (8, C + 8, 4), (12, C + 7, 4)],
        [(0, C + 7, 8), (8, C + 5, 4), (12, C + 4, 4)],
        [(0, C, 16)],
    ]
    for b in range(bars):
        for k, n_, l in mel[b % len(mel)]:
            s = step * l + 0.1
            # 尺八ふう：息が 多く、ゆれは おそく
            put(flute(note(n_ - 12), s, vib=0.008, breath=0.35) * 0.24, (b * 16 + k) * step)
    return _loop(m, total)


def sfx_hanabi():  # 花火：遠くで ドーン＋パチパチ（v119）
    s = 2.2
    n = int(SR * s)
    boom = (sine(np.linspace(70, 38, n), s) * decay(n, 9) + lowpass(noise(s), 40) * decay(n, 6) * 0.7)
    x = boom.copy()
    # パチパチ（あとから まばらに）
    for j in range(40):
        at = int(SR * (0.25 + rng.uniform(0, 1.6)))
        c = noise(0.012) * decay(int(SR * 0.012), 8) * rng.uniform(0.05, 0.18) * (1 - at / n)
        x[at:at + len(c)] += c
    return lowpass(x, 3)

def sleigh(sec=0.12):
    """鈴（シャンシャン）：高い 金属の ノイズを みじかく"""
    n = int(SR * sec)
    x = noise(sec)
    x = x - lowpass(x, 6)  # 高い音だけ のこす
    jing = sum(sine(f, sec) * a for f, a in ((5200, 0.5), (6900, 0.35), (8300, 0.25)))
    return (x * 0.8 + jing * 0.4) * decay(n, 10)


def bgm_xmas():  # クリスマスタイム：鈴・ベル・はずむ ピチカートの ベース（メロディは 自作）
    bpm = 132
    step = 60 / bpm / 4
    bars = 16
    total = int(SR * step * bars * 16)
    m = np.zeros(total + SR * 4)

    def put(x, at):
        i = int(SR * at)
        m[i:i + len(x)] += x

    # C → Am → F → G の くりかえし（後半は F → G → C → C）
    prog = [60, 57, 53, 55, 60, 57, 53, 55, 53, 55, 60, 57, 53, 55, 60, 60]
    for b in range(bars):
        r = prog[b]
        minor = r == 57
        third = 3 if minor else 4
        for k in range(16):
            at = (b * 16 + k) * step
            # 鈴：8 分で シャン、うらは 小さく
            if k % 2 == 0:
                put(sleigh() * (0.16 if k % 4 == 0 else 0.09), at)
            # ベース：1・3 拍に 根音、2・4 拍に 5 度（ピチカート）
            if k in (0, 8):
                put(pluck(note(r - 24), step * 4, 0.35, 0.993) * 0.42, at)
            if k in (4, 12):
                put(pluck(note(r - 17), step * 4, 0.35, 0.993) * 0.32, at)
            # 和音の きざみ（2・4 拍）
            if k in (4, 12):
                for iv in (0, third, 7):
                    put(pluck(note(r + iv), step * 3, 0.6, 0.99) * 0.07, at)
        # 4 小節ごとに 大きな ベル
        if b % 4 == 0:
            put(bell(note(r + 24), 2.6, 1.8) * 0.12, b * 16 * step)
    # メロディ（ベルと 笛を かさねる）：(16分の位置, 音, 長さ)
    E, D, C_, G, A, F, B = 76, 74, 72, 67, 69, 77, 71
    phr = [
        [(0, G, 2), (2, C_, 2), (4, E, 4), (8, D, 2), (10, C_, 2), (12, D, 4)],
        [(0, E, 2), (2, G + 12, 2), (4, A + 12, 4), (8, G + 12, 4), (12, E, 4)],
        [(0, F, 2), (2, E, 2), (4, D, 4), (8, C_, 2), (10, A, 2), (12, C_, 4)],
        [(0, B, 4), (4, D, 4), (8, G, 8)],
    ]
    for b in range(bars):
        for k, n_, l in phr[b % 4] if b < 12 else [(0, E, 4), (4, D, 4), (8, C_, 8)] if b % 2 else [(0, G, 2), (2, A, 2), (4, C_, 4), (8, E, 4), (12, D, 4)]:
            at = (b * 16 + k) * step
            s = step * l + 0.05
            put(bell(note(n_), s + 0.6, 3.5) * 0.16, at)
            put(flute(note(n_), s, vib=0.01, breath=0.08) * 0.12, at)
        # 後半は きらきら（上の オクターブで 小さく）
        if b >= 8 and b % 2 == 1:
            for j in range(4):
                put(bell(note(84 + (j * 3) % 7), 0.6, 4) * 0.05, (b * 16 + 12 + j) * step)
    return _loop(m, total)


def sfx_xmas():  # クリスマスの 召喚：鈴の シャラン＋ベル 3 つ
    x = np.zeros(int(SR * 2.4))
    for j in range(10):
        s = sleigh(0.1) * 0.5
        i = int(SR * j * 0.035)
        x[i:i + len(s)] += s
    for j, n_ in enumerate((79, 84, 88)):
        b = bell(note(n_), 1.8, 2.5) * 0.6
        i = int(SR * (0.25 + j * 0.12))
        x[i:i + len(b)] += b[: len(x) - i]
    return x


# 曲ごとの 音の大きさ（平均が そろうように）
BGM_VOL = {'bgm_kaze': 0.5, 'bgm_tairyo': 0.62, 'bgm_moon': 0.4, 'bgm_xmas': 0.5}

if __name__ == '__main__':
    import sys
    if len(sys.argv) > 1:
        # 名前を指定したら それだけ作る
        for nm in sys.argv[1:]:
            save(nm, globals()[nm](), BGM_VOL.get(nm, 0.7) if nm.startswith('bgm') else 0.8)
            print(nm, flush=True)
        raise SystemExit
    for nm in ['sfx_stop', 'sfx_throw', 'sfx_wasabi', 'sfx_bounce', 'sfx_catch', 'sfx_perfect', 'sfx_miss', 'sfx_gate', 'sfx_glow', 'sfx_merge', 'sfx_lane', 'sfx_gold', 'sfx_open']:
        save(nm, globals()[nm]())
        print(nm, flush=True)
    save('bgm_main', bgm_main(), 0.7)
    print('bgm_main', flush=True)
    save('bgm_fest', bgm_fest(), 0.7)
    print('bgm_fest', flush=True)
    for nm in ['bgm_fly', 'bgm_kaze', 'bgm_tairyo', 'bgm_moon', 'sfx_riser', 'sfx_burst', 'sfx_count', 'sfx_tierup', 'sfx_heart', 'sfx_hanabi', 'bgm_xmas', 'sfx_xmas']:
        save(nm, globals()[nm](), BGM_VOL.get(nm, 0.7) if nm.startswith('bgm') else 0.8)
        print(nm, flush=True)
