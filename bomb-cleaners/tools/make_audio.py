"""BOMB CLEANERS の効果音・BGM をその場で合成する（チップチューン風。すべて自作）
出力：assets/audio/<name>.ogg
"""
import os, subprocess
import numpy as np
from scipy.io import wavfile

SR = 44100
OUT = 'assets/audio'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, a=0.005, d=None, s=1.0, r=0.05):
    """簡単なエンベロープ（アタック→減衰→リリース）"""
    e = np.ones(n) * s
    na = max(1, int(SR * a))
    e[:na] = np.linspace(0, 1, na)
    if d:
        nd_ = int(SR * d)
        e[na:na + nd_] = np.linspace(1, s, min(nd_, n - na))[:max(0, min(nd_, n - na))]
    nr = min(n, int(SR * r))
    e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def sq(freq, sec, duty=0.5):
    ph = np.cumsum(np.broadcast_to(freq, int(SR * sec)) / SR) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def tri(freq, sec):
    ph = np.cumsum(np.broadcast_to(freq, int(SR * sec)) / SR) % 1.0
    return 4 * np.abs(ph - 0.5) - 1


def noise(sec, step=1):
    n = int(SR * sec)
    v = rng.uniform(-1, 1, n // step + 1)
    return np.repeat(v, step)[:n]


def lowpass(x, k):
    if k <= 1:
        return x
    return np.convolve(x, np.ones(k) / k, mode='same')


def save(name, x, vol=0.8):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1
    x = x / m * vol
    wav = f'/tmp/bc_{name}.wav'
    wavfile.write(wav, SR, (x * 32767).astype(np.int16))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '5', f'{OUT}/{name}.ogg'], check=True)
    os.remove(wav)


def note(n):
    """MIDI番号 → 周波数"""
    return 440.0 * 2 ** ((n - 69) / 12)


# ---------------- 効果音 ----------------
# 爆弾を置く：ポコッ
def sfx_put():
    s = 0.12
    f = np.linspace(520, 260, int(SR * s))
    return sq(f, s, 0.25) * env(int(SR * s), 0.002, r=0.08)


# 爆発：ドン（ノイズ＋低い音）
def sfx_boom():
    s = 0.7
    n = int(SR * s)
    nz = lowpass(noise(s, 3), 6) * np.exp(-np.linspace(0, 6, n))
    lo = sq(np.linspace(110, 40, n), s, 0.5) * np.exp(-np.linspace(0, 8, n)) * 0.6
    return nz + lo


# アイテムを取る：ピロリン
def sfx_item():
    out = []
    for m in [76, 81, 88]:
        out.append(sq(note(m), 0.06, 0.25) * env(int(SR * 0.06), r=0.02))
    return np.concatenate(out)


# コイン：チャリン
def sfx_coin():
    a = sq(note(83), 0.05, 0.5) * env(int(SR * 0.05), r=0.01)
    b = sq(note(88), 0.22, 0.5) * env(int(SR * 0.22), r=0.2)
    return np.concatenate([a, b])


# ダメージ：ブッ
def sfx_hit():
    s = 0.18
    f = np.linspace(300, 90, int(SR * s))
    return (sq(f, s, 0.5) * 0.7 + lowpass(noise(s, 2), 3) * 0.3) * env(int(SR * s), r=0.1)


# 気絶：ピヨピヨ（下がっていく）
def sfx_down():
    out = []
    for m in [79, 76, 72, 67]:
        out.append(sq(note(m), 0.09, 0.125) * env(int(SR * 0.09), r=0.03))
    return np.concatenate(out)


# 必殺技：キュイーン→ドカン
def sfx_special():
    s1 = 0.45
    up = sq(np.geomspace(200, 1600, int(SR * s1)), s1, 0.25) * np.linspace(0.3, 1, int(SR * s1))
    return np.concatenate([up * 0.6, sfx_boom()])


# ゲージ満タン：キラーン
def sfx_full():
    out = []
    for m in [84, 88, 91, 96]:
        out.append(sq(note(m), 0.05, 0.25) * env(int(SR * 0.05), r=0.01))
    out.append(sq(note(96), 0.25, 0.125) * env(int(SR * 0.25), r=0.22))
    return np.concatenate(out)


# ボタン：ピッ
def sfx_tap():
    return sq(note(84), 0.05, 0.25) * env(int(SR * 0.05), r=0.03)


# カウントダウン：ピッ（READY）／ピーン（GO）
def sfx_ready():
    return sq(note(81), 0.12, 0.5) * env(int(SR * 0.12), r=0.04)


def sfx_go():
    return sq(note(93), 0.4, 0.5) * env(int(SR * 0.4), r=0.3)


# 夜明けの壁：ゴゴン
def sfx_wall():
    s = 0.35
    n = int(SR * s)
    return (tri(np.linspace(90, 50, n), s) + lowpass(noise(s, 4), 8) * 0.5) * np.exp(-np.linspace(0, 5, n))


def jingle(seq, bpm, duty=0.5):
    out = []
    beat = 60 / bpm
    for m, l in seq:
        s = beat * l
        if m is None:
            out.append(np.zeros(int(SR * s)))
        else:
            out.append(sq(note(m), s, duty) * env(int(SR * s), r=min(0.05, s * 0.4)) * 0.6 + tri(note(m - 12), s) * env(int(SR * s), r=0.05) * 0.4)
    return np.concatenate(out)


# 勝ち・負けのジングル
def sfx_win():
    return jingle([(72, .5), (76, .5), (79, .5), (84, 1), (None, .25), (81, .5), (84, 1.5)], 150)


def sfx_lose():
    return jingle([(72, .75), (71, .75), (70, .75), (67, 2)], 110, 0.25)


# ---------------- ガチャ ----------------
# ハンドルを回す：カチカチカチ
def sfx_g_crank():
    out = []
    for i in range(6):
        k = noise(0.02, 1) * np.exp(-np.linspace(0, 9, int(SR * 0.02)))
        out += [k * 0.7 + sq(1400 + i * 80, 0.02, 0.5) * env(int(SR * 0.02), r=0.015) * 0.3, np.zeros(int(SR * 0.07))]
    return np.concatenate(out)


# ドラムロール：だんだん大きく（2秒）
def sfx_g_drum():
    s = 2.0
    n = int(SR * s)
    x = np.zeros(n)
    hit = int(SR * 0.035)
    for i in range(0, n - hit, hit):
        h = lowpass(noise(0.035, 2), 3) * np.exp(-np.linspace(0, 7, hit))
        x[i:i + hit] += h * rng.uniform(0.7, 1.0)
    x *= np.linspace(0.25, 1.0, n) ** 1.5
    return x


# カプセルが開く：ポンッ＋キラ
def sfx_g_pop():
    s = 0.14
    p = sq(np.linspace(300, 900, int(SR * s)), s, 0.5) * env(int(SR * s), r=0.08)
    k = sq(note(96), 0.12, 0.125) * env(int(SR * 0.12), r=0.1) * 0.5
    return np.concatenate([p, k])


# レア以上：キラキラ上がる
def sfx_g_shine():
    out = []
    for m in [79, 84, 88, 91, 96, 100]:
        out.append(sq(note(m), 0.045, 0.25) * env(int(SR * 0.045), r=0.01))
    out.append((sq(note(103), 0.5, 0.125) * 0.6 + tri(note(91), 0.5) * 0.4) * env(int(SR * 0.5), r=0.45))
    return np.concatenate(out)


# ひびが入る・色が上がる：ピキーン
def sfx_g_crack():
    s = 0.08
    c = noise(s, 1) * np.exp(-np.linspace(0, 10, int(SR * s)))
    r = sq(np.geomspace(800, 2400, int(SR * 0.3)), 0.3, 0.25) * env(int(SR * 0.3), r=0.2) * 0.6
    return np.concatenate([c, r])


# カットイン・流れ星：シュッ
def sfx_g_whoosh():
    s = 0.5
    n = int(SR * s)
    nz = noise(s, 1)
    k = np.linspace(14, 2, n).astype(int)
    y = np.array([nz[max(0, i - k[i]):i + 1].mean() for i in range(n)])
    return y * np.sin(np.linspace(0, np.pi, n)) ** 2


# 大当たり：ファンファーレ
def sfx_g_fanfare():
    a = jingle([(67, .25), (67, .25), (67, .25), (72, 1), (None, .25), (76, .5), (79, .5), (84, 2)], 160)
    b = jingle([(60, .25), (60, .25), (60, .25), (64, 1), (None, .25), (67, .5), (72, .5), (76, 2)], 160)
    m = min(len(a), len(b))
    return a[:m] + b[:m] * 0.6


# 結果のカードが出る：ペラッ
def sfx_g_card():
    s = 0.09
    return (lowpass(noise(s, 1), 4) * 0.6 + sq(np.linspace(700, 1100, int(SR * s)), s, 0.25) * 0.3) * env(int(SR * s), r=0.06)


# ---------------- BGM（ループ） ----------------
def song(bpm, bars, chords, mel_fn, bass_oct=36, drums=True, lead_duty=0.25):
    """chords: 1小節ごとのコード（ルートのMIDI, 'maj'/'min'）"""
    beat = 60 / bpm
    step = beat / 4  # 16分
    nstep = bars * 16
    total = int(SR * step * nstep)
    mix = np.zeros(total + SR)
    def put(x, at):
        i = int(SR * at)
        mix[i:i + len(x)] += x
    for b in range(bars):
        root, q = chords[b % len(chords)]
        third = 3 if q == 'min' else 4
        tones = [root, root + third, root + 7]
        for k in range(16):
            at = (b * 16 + k) * step
            # ベース：8分で ルート/5度
            if k % 2 == 0:
                bn = bass_oct + (root % 12) + (7 if k % 8 == 4 else 0)
                put(tri(note(bn), step * 1.8) * env(int(SR * step * 1.8), r=0.02) * 0.55, at)
            # アルペジオ（小さめ）
            an = 60 + (tones[k % 3] % 12)
            put(sq(note(an + 12), step * 0.9, 0.125) * env(int(SR * step * 0.9), r=0.02) * 0.10, at)
            if drums:
                if k % 8 == 0:
                    s = 0.12
                    put(sq(np.linspace(150, 50, int(SR * s)), s) * np.exp(-np.linspace(0, 6, int(SR * s))) * 0.45, at)
                if k % 8 == 4:
                    s = 0.1
                    put(lowpass(noise(s, 2), 2) * np.exp(-np.linspace(0, 7, int(SR * s))) * 0.3, at)
                if k % 2 == 1:
                    s = 0.03
                    put(noise(s, 1) * np.exp(-np.linspace(0, 9, int(SR * s))) * 0.08, at)
    # メロディ
    for b in range(bars):
        for k, m, l in mel_fn(b, chords[b % len(chords)]):
            at = (b * 16 + k) * step
            s = step * l
            put(sq(note(m), s * 0.95, lead_duty) * env(int(SR * s * 0.95), r=0.03) * 0.28, at)
    return mix[:total]


def mel_from(pattern):
    """pattern: 小節ごとの [(16分の位置, ルートからの音程, 長さ)]"""
    def f(b, ch):
        root = 72 + (ch[0] % 12)
        if root > 79:
            root -= 12
        return [(k, root + iv, l) for k, iv, l in pattern[b % len(pattern)]]
    return f


def bgm_battle():
    chords = [(57, 'min'), (53, 'maj'), (55, 'maj'), (52, 'min'), (57, 'min'), (53, 'maj'), (50, 'min'), (52, 'maj')]
    pat = [
        [(0, 0, 2), (2, 3, 2), (4, 7, 3), (8, 10, 2), (10, 7, 2), (12, 3, 4)],
        [(0, 4, 3), (4, 7, 2), (6, 4, 2), (8, 0, 4), (14, 2, 2)],
        [(0, 4, 2), (2, 7, 2), (4, 11, 4), (10, 7, 2), (12, 4, 4)],
        [(0, 3, 4), (4, 7, 2), (6, 3, 2), (8, 0, 6), (14, -2, 2)],
    ]
    return song(150, 16, chords, mel_from(pat))


def bgm_home():
    chords = [(60, 'maj'), (57, 'min'), (53, 'maj'), (55, 'maj')]
    pat = [
        [(0, 0, 2), (2, 4, 2), (4, 7, 4), (10, 9, 2), (12, 7, 4)],
        [(0, 3, 4), (4, 7, 2), (6, 10, 2), (8, 7, 6)],
        [(0, 4, 2), (2, 7, 2), (4, 9, 4), (10, 7, 2), (12, 4, 4)],
        [(0, 7, 4), (4, 4, 2), (6, 2, 2), (8, 0, 8)],
    ]
    return song(120, 16, chords, mel_from(pat), drums=True, lead_duty=0.5)


def bgm_story():
    chords = [(50, 'min'), (46, 'maj'), (48, 'maj'), (45, 'min')]
    pat = [
        [(0, 0, 6), (6, 3, 2), (8, 7, 8)],
        [(0, 4, 4), (4, 7, 4), (8, 4, 8)],
        [(0, 4, 6), (6, 7, 2), (8, 11, 4), (12, 7, 4)],
        [(0, 3, 8), (8, 0, 8)],
    ]
    return song(96, 16, chords, mel_from(pat), drums=True, lead_duty=0.125)


if __name__ == '__main__':
    if os.environ.get('ONLY_GACHA'):
        for nm, fn in [('sfx_g_crank', sfx_g_crank), ('sfx_g_drum', sfx_g_drum), ('sfx_g_pop', sfx_g_pop), ('sfx_g_shine', sfx_g_shine),
                       ('sfx_g_crack', sfx_g_crack), ('sfx_g_whoosh', sfx_g_whoosh), ('sfx_g_fanfare', sfx_g_fanfare), ('sfx_g_card', sfx_g_card)]:
            save(nm, fn())
        raise SystemExit('gacha done')
    for nm, fn in [('sfx_put', sfx_put), ('sfx_boom', sfx_boom), ('sfx_item', sfx_item), ('sfx_coin', sfx_coin), ('sfx_hit', sfx_hit),
                   ('sfx_down', sfx_down), ('sfx_special', sfx_special), ('sfx_full', sfx_full), ('sfx_tap', sfx_tap),
                   ('sfx_ready', sfx_ready), ('sfx_go', sfx_go), ('sfx_wall', sfx_wall), ('sfx_win', sfx_win), ('sfx_lose', sfx_lose)]:
        save(nm, fn())
    for nm, fn in [('sfx_g_crank', sfx_g_crank), ('sfx_g_drum', sfx_g_drum), ('sfx_g_pop', sfx_g_pop), ('sfx_g_shine', sfx_g_shine),
                   ('sfx_g_crack', sfx_g_crack), ('sfx_g_whoosh', sfx_g_whoosh), ('sfx_g_fanfare', sfx_g_fanfare), ('sfx_g_card', sfx_g_card)]:
        save(nm, fn())
    save('bgm_battle', bgm_battle(), 0.7)
    save('bgm_home', bgm_home(), 0.7)
    save('bgm_story', bgm_story(), 0.7)
    print('done')
