"""お供の動きを、全部見せる動画。左に全身（ゆっくり回る）、右に顔の寄り。 python tools/otomo_movie.py 名前 → $WORK/otomo_名前.mp4"""
import sys
from preview_mob import *
from PIL import Image, ImageDraw, ImageFont
from concurrent.futures import ProcessPoolExecutor
FONT = os.environ.get('FONT', '/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf')
SHOW = (('idle', '待つ', 6.), ('walk', '歩く', 4.5), ('run', '走る', 4.5), ('sit', '座る', 6.), ('joy', '喜ぶ', 4.8), ('act', None, 6.6))
ACT = dict(mamedanuki='技：弁当を開けて、握り飯を差し出す', nekomata='技：飛びかかる'); NAME = dict(mamedanuki='豆狸', nekomata='猫又'); W, H = 720, 720


def job(a):
    n, c, i, az, go, at, fx = a; cat = n == 'nekomata'; jp = c == 'act'; info(n, c); big = draw((n, c, i, az, W, H, go, (0, 40+at, (420 if jp else 360) if cat else 480, (1400 if jp else 1000) if cat else 1180))); hd = posed(n, c, i); an, J = load(n)[7:9]; k = [str(q) for q in skel(n)[0]].index('Head'); R, T = an[c+'_R'][i][k], an[c+'_T'][i][k]; p = R @ (A([0, -238, 556])-J[k] if cat else A([0, -30, 872])-J[k])+T
    sm = draw((n, c, i, -28, 360, 360, 0, (p[0], p[1], p[2], 330 if cat else 400))); s2 = draw((n, c, i, -90, 360, 360, go, (0, 40+at, (400 if jp else 330) if cat else 440, (1440 if jp else 1040) if cat else 1220))); return np.hstack([big, np.vstack([sm, s2])])


if __name__ == '__main__':
    n = sys.argv[1]; J, lab = [], []; go = 0.
    for c, ja, sec in SHOW:
        N, (lp, v), rt = info(n, c); m = int(sec*30)
        for f in range(m):
            i = f % N if lp else min(f % (N+18), N-1); go += v/30 if lp else 0; J.append((n, c, i, -35-40*np.sin(2*np.pi*f/m) if c != 'walk' else -35-360*f/m, go, 0 if lp else float(rt[i][1]-rt[0][1])*1., 0)); lab.append(f'{NAME[n]}　{ja or ACT[n]}')
    f0 = ImageFont.truetype(FONT, 34); out = f'{WK}/otomo_{n}.mp4'; import imageio_ffmpeg
    q = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-s', '1080x720', '-r', '30', '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '20', '-movflags', '+faststart', out], stdin=subprocess.PIPE); lay = {}
    for l in set(lab): im = Image.new('L', (1080, 60)); ImageDraw.Draw(im).text((20, 12), l, 255, f0); lay[l] = np.asarray(im)[..., None]/255.
    with ProcessPoolExecutor(int(os.environ.get('PROC', 2))) as e:
        for im, l in zip(e.map(job, J, chunksize=8), lab): im = im.copy(); im[:60] = (im[:60]*(1-lay[l])+240*lay[l]).astype(np.uint8); q.stdin.write(im.tobytes())
    q.stdin.close(); q.wait(); print(out, len(J))
