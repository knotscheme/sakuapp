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


if __name__ == '__main__':
    for nm in ['sfx_stop', 'sfx_throw', 'sfx_wasabi', 'sfx_bounce', 'sfx_catch', 'sfx_perfect', 'sfx_miss', 'sfx_gate', 'sfx_glow', 'sfx_merge', 'sfx_lane', 'sfx_gold', 'sfx_open']:
        save(nm, globals()[nm]())
        print(nm, flush=True)
    save('bgm_main', bgm_main(), 0.7)
    print('bgm_main', flush=True)
    save('bgm_fest', bgm_fest(), 0.7)
    print('bgm_fest', flush=True)
