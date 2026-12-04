# プレイ動画の音（オリジナルの 8bit 風 BGM＋効果音）を合成して、録画（video.js）に重ねる
# 使い方：python3 make_video.py <作業フォルダ> <出力.mp4> [頭を切る秒]
import json, subprocess, sys, wave, glob, os
import numpy as np

W, OUT = sys.argv[1], sys.argv[2]
CUT = float(sys.argv[3]) if len(sys.argv) > 3 else 1.4
SR = 44100
EV = [(n, t - CUT) for n, t in json.load(open(W + '/ev.json'))]
END = dict(EV)['stop']
N = int(SR * END)
mix = np.zeros(N)

def f(n):  # MIDI 番号 → 周波数
    return 440 * 2 ** ((n - 69) / 12)

def sq(fr, d, duty=.5, vol=.2, dec=6.0):
    t = np.arange(int(SR * d)) / SR
    w = np.where((t * fr) % 1 < duty, 1.0, -1.0)
    env = np.exp(-t * dec) * np.minimum(1, t * 400)
    return w * env * vol

def tri(fr, d, vol=.3):
    t = np.arange(int(SR * d)) / SR
    w = 2 * np.abs(2 * ((t * fr) % 1) - 1) - 1
    env = np.minimum(1, t * 300) * np.minimum(1, (d - t) * 60)
    return w * env * vol

def noise(d, vol=.2, dec=30.0):
    t = np.arange(int(SR * d)) / SR
    return np.random.uniform(-1, 1, len(t)) * np.exp(-t * dec) * vol

def put(sig, t):
    i = int(t * SR)
    if i >= N or i + len(sig) <= 0:
        return
    if i < 0:
        sig, i = sig[-i:], 0
    e = min(N, i + len(sig))
    mix[i:e] += sig[:e - i]

battle = dict(EV)['battle']
endT = dict(EV)['end']

# ---- BGM
def song(t0, t1, bpm, prog, mel, minor=False, drums=1):
    beat = 60 / bpm
    t, bar = t0, 0
    while t < t1:
        root = prog[bar % len(prog)]
        # ベース（三角波・8分）
        for k in range(8):
            n = root - 24 + (12 if k % 2 else 0)
            put(tri(f(n), beat / 2 * .9, .22), t + k * beat / 2)
        # 和音（矩形波 25%・裏拍）
        third = 3 if minor and root % 12 in (9, 4, 2) else 4
        for k in (1, 3, 5, 7):
            for iv in (0, third, 7):
                put(sq(f(root + iv), beat * .3, .25, .035, 9), t + k * beat / 2)
        # メロディ（矩形波 50%）
        ph = mel[bar % len(mel)]
        for k, n in enumerate(ph):
            if n:
                put(sq(f(n), beat / 2 * .95, .5, .07, 3), t + k * beat / 2)
        # ドラム
        for k in range(8 if drums > 1 else 4):
            st = t + k * beat * (0.5 if drums > 1 else 1)
            if k % (4 if drums > 1 else 2) == 0:
                kt = np.arange(int(SR * .12)) / SR
                put(np.sin(2 * np.pi * (120 - 400 * kt) * kt) * np.exp(-kt * 25) * .35, st)
            elif k % 2 == 0 or drums == 1:
                put(noise(.12, .12, 22), st)
            put(noise(.03, .05, 120), st + (beat / 4 if drums > 1 else beat / 2))
        t += beat * 4
        bar += 1

# 街〜着せかえ：明るい（ハ長調）
song(0, battle, 132, [60, 67, 69, 65], [
    [72, 0, 76, 79, 76, 0, 74, 72], [74, 0, 71, 74, 79, 0, 77, 74],
    [72, 76, 0, 81, 79, 76, 74, 0], [77, 76, 74, 72, 74, 0, 72, 0]])
# バトル：速く・短調
song(battle, endT, 168, [57, 53, 55, 52], [
    [81, 0, 81, 79, 76, 0, 72, 76], [77, 0, 77, 76, 72, 0, 69, 72],
    [79, 0, 79, 77, 74, 0, 71, 74], [76, 77, 79, 80, 83, 0, 80, 0]], minor=True, drums=2)
# 最後：ファンファーレ
for i, n in enumerate([72, 76, 79, 84]):
    put(sq(f(n), .16, .5, .1, 4), endT + i * .11)
for iv in (0, 4, 7, 12):
    put(sq(f(72 + iv), 1.6, .5, .05, 1.2), endT + .46)
put(tri(f(48), 1.6, .3), endT + .46)

# ---- 効果音
for n, t in EV:
    if n == 'click':
        put(sq(f(88), .05, .5, .12, 30), t)
        put(sq(f(95), .07, .5, .1, 25), t + .045)
    elif n == 'tab':
        put(sq(f(84), .06, .25, .1, 25), t)
    elif n == 'scene':
        d = .35
        tt = np.arange(int(SR * d)) / SR
        put(np.random.uniform(-1, 1, len(tt)) * np.sin(np.pi * tt / d) * .1, t - .05)
        for i, m in enumerate([79, 84, 88]):
            put(sq(f(m), .08, .5, .06, 20), t + i * .05)
    elif n == 'boss':  # 低いうなり＋ドーン
        d = 1.2
        tt = np.arange(int(SR * d)) / SR
        put(np.sin(2 * np.pi * (55 - 20 * tt) * tt) * np.exp(-tt * 2) * .5, t)
        put(noise(.8, .3, 4), t)
    elif n == 'spell':  # 上がっていくキラキラ
        for i, m in enumerate([72, 76, 79, 84, 88, 91]):
            put(sq(f(m), .12, .25, .08, 10), t + i * .05)
    elif n == 'ougi':  # ためて大爆発
        for i in range(10):
            put(sq(f(60 + i * 3), .06, .5, .06, 10), t + i * .06)
        bt = t + 1.4
        put(noise(1.2, .5, 3), bt)
        tt = np.arange(int(SR * .6)) / SR
        put(np.sin(2 * np.pi * (90 - 120 * tt) * tt) * np.exp(-tt * 5) * .6, bt)
    elif n == 'fever':
        for i, m in enumerate([79, 83, 86, 91, 86, 91]):
            put(sq(f(m), .1, .5, .1, 8), t + i * .07)
EV_ = dict(EV)
# バトル中の打撃音（ランダム）
rng = np.random.default_rng(3)
t = battle + .6
while t < endT - .2:
    put(noise(.08, .16, 40), t)
    put(sq(f(40 + rng.integers(0, 6)), .07, .5, .08, 30), t)
    if rng.random() < .2:  # 会心
        put(sq(f(91), .1, .5, .06, 15), t + .03)
    t += rng.uniform(.08, .2) if t > EV_.get('ougi', 1e9) + 1.4 else rng.uniform(.18, .45)

# フェードと音量
fade = int(SR * .5)
mix[-fade:] *= np.linspace(1, 0, fade)
mix = np.tanh(mix * 1.1) * .85
pcm = (mix * 32767).astype(np.int16)
with wave.open(W + '/bgm.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

V = max(glob.glob(W + '/vid/*.webm'), key=os.path.getmtime)
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-ss', str(CUT), '-i', V, '-i', W + '/bgm.wav', '-t', f'{END:.2f}',
                '-map', '0:v', '-map', '1:a', '-c:v', 'libx264', '-preset', 'slow', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', '30',
                '-c:a', 'aac', '-b:a', '160k', '-ac', '2', '-movflags', '+faststart', OUT], check=True)
print('ok', OUT, round(END, 2), 's')
