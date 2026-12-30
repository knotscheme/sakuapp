"""陽子の頭：人の頭の雛形を、顔の設計図（art/raw/yoko_head.jpg）の正面と横顔の目印へ合わせる"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y, body_base as B
from kaihatsu_head import front, tris, bx, bz, ss
from scipy.interpolate import RBFInterpolator as RBF, PchipInterpolator as PC
from scipy.ndimage import gaussian_filter1d as g1
A = np.array
# (雛形の絵 x, y, 設計図の x, y)
SIDE = A([(110, 150, 748, 172), (66, 262, 727, 232), (74, 300, 731, 255), (79, 322, 732, 268), (60, 360, 726, 287), (43, 397, 717.5, 305), (52, 415, 722, 314), (68, 425, 731, 319), (54, 462, 729, 330), (80, 477, 737, 338), (63, 490, 735.5, 343), (78, 515, 742, 351), (74, 540, 744, 361), (95, 567, 757, 371.5),
          (180, 575, 783, 367), (230, 525, 806, 346), (257, 430, 826, 316), (290, 303, 846, 261), (322, 345, 857, 283), (265, 350, 824, 288), (212, 612, 795, 381), (232, 690, 803, 402), (270, 80, 836, 146), (420, 105, 895, 172), (498, 185, 915, 208), (514, 240, 919, 240), (500, 330, 912, 290), (428, 470, 884, 350), (440, 580, 884, 388), (490, 670, 900, 420)], float)
_h = [(315, 318, 146, 270), (340, 326, 159.5, 276.5), (285, 316, 126, 270.5), (314, 308, 145, 262.5), (316, 328, 146, 279), (344, 408, 163.5, 311), (335, 477, 158.5, 338), (228, 380, 115.5, 292), (238, 456, 119, 322), (252, 496, 127, 340), (272, 528, 140, 354), (320, 556, 159, 367.5), (193, 322, 92, 274), (210, 418, 104, 306), (222, 290, 108, 240), (228, 190, 109, 200), (300, 98, 140, 160), (265, 575, 140, 374), (240, 612, 138, 392)]
FRONT = A(_h+[(760-a, b, 359-c, d) for a, b, c, d in _h]+[(380, 395, 179.5, 305), (380, 422, 179.5, 319), (380, 476, 179.5, 338), (380, 458, 179.5, 330.5), (380, 502, 179.5, 348), (380, 562, 179.5, 373), (380, 82, 179.5, 146), (380, 330, 179.5, 270)], float)
# 正面の絵の中心からの横 px, 高さ px, 横の絵の px：奥行きの目印
DEEP = [(20, 277, 744), (33, 263, 744.5), (33, 280, 748), (53, 270.5, 768), (16, 311, 738), (21, 338, 750), (40, 300, 757), (52, 300, 778), (30, 322, 750), (45, 335, 772), (30, 350, 757), (45, 350, 783), (20, 364, 757), (40, 252, 750), (54, 250, 772), (20, 250, 735)]
PROF = [(210, 729), (225, 727), (240, 728), (255, 731), (268, 732), (278, 729.5), (287, 726), (297, 720), (305, 717.5), (311, 720), (316, 727), (321, 731.5), (326, 730), (330, 729), (334, 731), (341, 735.5), (345, 737), (351, 742), (357, 742.5), (363, 744.5), (368, 749)]


# あごの線：横の絵の px, 高さ px, 正面の半幅 px（正面・斜め・横の三枚がそろう所）。首の前の線：高さ px, 横の絵の px, 半幅 px
JAW = A([(752, 372, 10), (765, 370, 15), (776, 365, 25), (787, 359, 33), (797, 354, 39), (805, 348.5, 43.5), (811, 342.5, 47), (815.5, 335, 50.5), (818.5, 328, 54), (821.5, 319, 57), (825, 309, 61)], float)
NECK = A([(355, 789, 39.5), (367, 790, 39.5), (377, 796, 39.5), (390, 801, 40.5), (406, 803, 43), (425, 803, 48)], float)


def under(P):
    """あごの線からどれだけ下か（px, 線より上は負）。耳たぶより後ろは首"""
    u, v = Y.HS_+P[:, 1]/Y.Q, 137+(905-P[:, 2])/Y.Q; a = np.abs(P[:, 0])/Y.Q; j = np.interp(u, JAW[:, 0], JAW[:, 1]); f = np.interp(a, [0, 14, 25, 33, 41], [373.5, 370.5, 365, 358, 350]); j = np.where(u < 765, np.maximum(j, f), j); m = (np.interp(u+3, JAW[:, 0], JAW[:, 1])-np.interp(u-3, JAW[:, 0], JAW[:, 1]))/6; return (v-j)/np.sqrt(1+(m*ss(u, 800, 812))**2)      # エラから耳たぶへは線が立つので、線からの近さで測る


def jaw(P):
    """エラからあご先までの角を立て、その下を首へ引っこめる"""
    P = P.copy(); u, v = Y.HS_+P[:, 1]/Y.Q, 137+(905-P[:, 2])/Y.Q; d = under(P); m = (v > 305) & (d > -8) & (u < 872)
    nw = np.interp(v, NECK[:, 0], NECK[:, 2])*Y.Q; nf = float(Y.HY(0))*0+Y.HY(np.interp(v, NECK[:, 0], NECK[:, 1])); c = nf+24.; s = np.sign(P[:, 0]); back = (1-ss(u, 846, 872))*np.maximum(1-ss(u, 820, 830), ss(v, 313, 325))
    t = np.clip((P[:, 1]-c)/24., -1, 0); wx = nw*np.sqrt(np.clip(1-t*t, 0, 1)); inn = np.where(P[:, 1] < nf, 0., wx)      # 首の横幅（この奥行きで）
    k = ss(d, .3, 7.5)*back*m; a = np.abs(P[:, 0]); low = ss(v, 366, 380); tgt = np.where(P[:, 1] < nf, a, np.minimum(a, np.maximum(inn, a*.55))); P[:, 0] = s*(a*(1-k)+tgt*k)
    q = ss(v, 372, 384); fr = nf+24-24*np.sqrt(np.clip(1-(np.abs(P[:, 0])/np.maximum(nw, 1))**2, 0, 1)); P[:, 1] += np.where(P[:, 1] < c, (fr-P[:, 1]), 0)*q      # 首の前は、横の絵の線まで下げる
    lo = ss(v, 379, 386); P[:, 0] *= 1-.06*lo; P[:, 1] += 1.6*lo*(P[:, 1] < c)
    e = np.exp(-((d+2.5)/3.5)**2)*m*(1-ss(u, 812, 826))*ss(u, 768, 785); P[:, 0] += s*e*.9      # 角
    return P


def mild(X, F, it=16):
    """頬・こめかみ・額の面をならす。目・鼻・口・耳・横顔の線は動かさない"""
    F = F[X[F][:, :, 2].min(1) > 735]; E = np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0); n = np.bincount(E.ravel(), minlength=len(X)); a, y, z = np.abs(X[:, 0]), X[:, 1], X[:, 2]
    ez, mz, nz_ = Y.HZ(270.5), Y.HZ(338), Y.HZ(308); eye = 1-ss(np.hypot((a-20)/15, (z-ez)/8.5), 1, 1.45); lip = 1-ss(np.hypot(a/16.5, (z-mz)/8), 1, 1.35); nose = 1-ss(np.hypot(a/12, (z-nz_-6)/20), 1, 1.35); ear = ss(a, 41, 44)*ss(y, -22, -12)*ss(z, 796, 802)*(1-ss(z, 830, 836)); w = (1-np.maximum.reduce([eye, lip, nose, ear]))*ss(z, 748, 756)*(n > 2)*(1-((a < 1.5) & (y < -40))*.9); X = X.copy(); x0 = X[:, 0].copy()
    for _ in range(it):
        for l in (.62, -.5): q = np.zeros_like(X); np.add.at(q, E[:, 0], X[E[:, 1]]); np.add.at(q, E[:, 1], X[E[:, 0]]); X += (q/np.maximum(n, 1)[:, None]-X)*(w*l)[:, None]*(n > 0)[:, None]
    k = 1-ss(z, 800, 830); X[:, 0] = X[:, 0]*(1-k*.8)+x0*k*.8; return X      # あごの幅は設計図のまま


def edges(F): return np.unique(np.sort(np.concatenate([F[:, [i, (i+1) % 4]] for i in range(4)]), 1), axis=0)


def lap(X, E, w, it, back=0.):
    """となりの点との平均へ寄せる。w=点ごとの強さ"""
    n = np.maximum(np.bincount(E.ravel(), minlength=len(X)), 1)[:, None]; X = X.copy()
    for _ in range(it):
        for l in (.6, -back): q = np.zeros_like(X); np.add.at(q, E[:, 0], X[E[:, 1]]); np.add.at(q, E[:, 1], X[E[:, 0]]); X += (q/n-X)*(w*l)[:, None]*(l != 0)
    return X


def pos(X): return np.abs(X[:, 0])/Y.Q, Y.HS_+X[:, 1]/Y.Q, 137+(905-X[:, 2])/Y.Q


def calm(D, X, F):
    """動かした量を、顔の横（こめかみ・ほおの横）ではなだらかにする。面のつなぎ目に折れ目を作らない"""
    F = F[X[F][:, :, 2].min(1) > 735]; a, u, v = pos(X); return lap(D, edges(F), ss(a, 47, 58)*ss(v, 215, 235)*(1-ss(v, 372, 392)), 30)


def young(X, F):
    """若い顔の張り：目の下のたるみの段・口の横の折れをならし、口の横の頬を奥へ引いて、頬の高い所を目の下へ置く"""
    F = F[X[F][:, :, 2].min(1) > 735]; E = edges(F); a, u, v = pos(X); fr = 1-ss(u, 800, 815); X = X.copy()
    X[:, 1] += Y.Q*fr*(2.6*np.exp(-((v-336)/17.)**2)*ss(a, 20, 36)*(1-ss(a, 58, 70))-1.2*np.exp(-((v-293)/11.)**2-((a-38)/14.)**2))
    bag = ss(v, 281.5, 286)*(1-ss(v, 304, 314))*ss(a, 13, 20)*(1-ss(a, 60, 68))*fr; X = lap(X, E, bag, 40, .62)
    side = ss(a, 24.5, 29)*(1-ss(a, 60, 72))*ss(v, 300, 318)*(1-ss(v, 360, 372))*fr; X = lap(X, E, side, 30, .62)
    temp = ss(a, 55, 62)*ss(v, 215, 235)*(1-ss(v, 350, 365))*(1-ss(u, 806, 818)); X = lap(X, E, temp, 40, .62)
    X[:, 1] += Y.Q*4.6*ss(a, 33, 49)*(1-ss(a, 53, 68))*np.exp(-(np.abs(v-272)/17.)**2.4)*fr; r_ = a/np.interp(v, [300, 316, 324, 332, 340, 348, 356, 364], [62, 60, 57, 53.4, 48.6, 42, 36, 24]); X[:, 1] -= Y.Q*7.*ss(r_, .58, .9)*(1-ss(r_, 1.04, 1.25))*ss(v, 262, 294)*(1-ss(v, 346, 366))*(1-ss(u, 800, 822)); X[:, 0] += np.sign(X[:, 0])*Y.Q*2.*np.exp(-((v-328)/10.)**2)*ss(a, 30, 52)*(1-ss(u, 822, 836)); s2 = np.maximum(ss(a, 25.5, 32)*ss(v, 296, 312)*(1-ss(v, 366, 380)), ss(a, 53, 58)*ss(v, 250, 262)*(1-ss(v, 296, 312)))*(1-ss(u, 812, 826)); X = lap(X, E, s2, 45, .62)
    a, u, v = pos(X); w = (.85*np.exp(-((v-246)/np.where(v < 246, 26., 8.5))**2)*ss(v, 196, 226)+.15*np.exp(-((v-289)/8.)**2))*ss(a, 40, 54)*(1-ss(u, 792, 812)); X[:, 1] -= Y.Q*5.5*w; X[:, 0] += np.sign(X[:, 0])*Y.Q*2.6*w; X[:, 2] -= Y.Q*.6*ss(a, 41, 50)*(1-ss(a, 53, 60))*np.exp(-((v-269)/9.)**2)*(1-ss(u, 792, 812)); me = ss(a, 45, 57)*(1-ss(u, 792, 812))*ss(v, 226, 252)*(1-ss(v, 272, 300)); X[:, 1] -= Y.Q*6.4*me; X[:, 0] += np.sign(X[:, 0])*Y.Q*1.*me; X[:, 2] -= Y.Q*2.4*np.exp(-((v-303)/9.)**2)*(1-ss(a, 9, 19))*(1-ss(u, 748, 762)); X[:, 0] -= Y.Q*(1.7+.4*np.sign(X[:, 0]))*(1-ss(a, 21, 32))*ss(v, 268, 290)*(1-ss(v, 311, 319))*(1-ss(u, 762, 776)); X = lap(X, E, ss(a, 13.5, 16)*(1-ss(a, 22, 25))*ss(v, 288, 294)*(1-ss(v, 309, 314))*(1-ss(u, 760, 772)), 12, .45); X = lap(X, E, ss(a, 19.5, 21.5)*(1-ss(a, 25, 28))*np.exp(-((v-338)/4.)**2)*(1-ss(u, 770, 785)), 6, .3)      # 小鼻の溝を絵の線へ。口角の角をならす。鼻先は68・74度の絵より少し高かったので下げる。こめかみ：眉の端から目の横・頬までを、ひと続きのなだらかな線にする（42度の設計図では、目の横のくぼみはごく浅い）
    return X      # 目じりを奥へ回り込ませる（横の設計図は約82度の絵。その角度で比べて5px前に出ていた）


def oku(X):
    """六方向の設計図から一度に解いた、顔の前後の直し（tools/yoko_oku.json。yoko_toku.py が作る）"""
    import json; fn = os.path.dirname(os.path.abspath(__file__))+'/yoko_oku.json'; X = X.copy()
    if not os.path.exists(fn): return X
    for q in json.load(open(fn)):
        q = A(q, float); q[:, 2] *= np.where(q[:, 2] > 0, .15+.85*ss(q[:, 0], 8, 26), 1)      # 真ん中（鼻・口・額）は横顔の輪郭の方が確か。引っ込める分を弱める
        r = np.r_[q, q*[-1, 1, 1]]; r = r[np.unique(r[:, :2].round(1), axis=0, return_index=True)[1]]; f = RBF(r[:, :2], r[:, 2], kernel='linear', smoothing=6.); a, u, v = pos(X); sx = np.clip(X[:, 0]/Y.Q, -66, 66); X[:, 1] += Y.Q*np.clip(f(np.stack([sx, np.clip(v, 225, 370)], 1)), -4.5, 4.5)*(1-ss(u, 806, 826))*ss(v, 205, 232)*(1-ss(v, 371, 384))
    return X


def rin(X, F):
    """正面のあごの線：口の高さは設計図より細く、あごの脇は太くて角ばっていた。丸い弧へ寄せる"""
    X = X.copy(); a, u, v = pos(X); d = np.interp(v, [312, 320, 328, 333, 340, 344, 348, 356, 361, 365, 372], [0, .4, 1.1, 1.5, 1.1, .2, -.5, -1.5, -.9,  .3, 0]); w = np.interp(v, [316, 324, 332, 340, 348, 356, 364, 372], [60, 56.3, 52.3, 47.9, 42.7, 36.1, 22.1, 12]); X[:, 0] += np.sign(X[:, 0])*Y.Q*d*ss(a/w, .45, .95)*(1-ss(u, 815, 835))*(1-ss(v, 372, 378))
    a, u, v = pos(X); t = np.degrees(np.arctan2(a, v-340)); r = np.hypot(a, v-340); k = np.interp(t, [0, 10, 20, 30, 40, 47, 52, 57, 62, 68, 77], [.1, .75, 1.25, 1., .9, 1.3, 2.5, 2.5, 2., 1., 0])*ss(r, 19, 31)*(1-ss(u, 800, 826))*Y.Q      # あごの先：両脇が細く、尖って見えていた。広く丸く
    X[:, 0] += np.sign(X[:, 0])*k*np.sin(np.radians(t)); X[:, 2] -= k*np.cos(np.radians(t)); F = F[X[F][:, :, 2].min(1) > 735]; return lap(X, edges(F), ss(t, 24, 38)*(1-ss(t, 64, 80))*ss(r, 14, 22)*(1-ss(r, 42, 52))*(1-ss(u, 788, 806)), 30, .5)


def tama(a, v):
    """目玉の前の面（px。小さいほど前）。目頭と目じりを結ぶ線から、真ん中が丸く前へふくらむ。黒目の所（a 28〜44）は、ほぼ正面を向ける（顔に沿って斜めにすると、斜めから見て奥の黒目だけ細くつぶれる）"""
    a, v = np.asarray(a, float), np.asarray(v, float); return PC([14, 20, 24, 28, 32, 36, 40, 44, 47, 50, 54, 58], [-76.4, -75.7, -75.2, -74.7, -73.9, -72.8, -71.7, -70.2, -67.5, -63.8, -59., -55.])(np.clip(a, 14, 58))+(v-270.5)**2/25.


def mabuta(X, F):
    """まぶたを、丸い目玉の上へかぶせる（縁が奥へ折れ込んで、へこんで見えていた）"""
    X = X.copy(); F = F[X[F][:, :, 2].min(1) > 735]; a, u, v = pos(X); fr = (X[:, 1] < -20)
    # 眉の骨：真ん中から眉尻・こめかみまで、丸く前へ張る（眉尻からまぶたの外側が4px奥へくぼんでいた）。v232・248・260 の三段の面
    k = [0, 14, 22, 28, 36, 44, 50, 56, 62]; m = [PC(k, q)(np.clip(a, 0, 62)) for q in ([90., 86., 83., 80.3, 75.6, 70., 65.6, 60.6, 55.], [87., 85.4, 82.9, 80.2, 75.9, 70.8, 67., 63., 57.], [84., 82., 79.4, 78.4, 75.6, 70.3, 66.4, 62.4, 57.])]; z_ = np.clip(v, 232, 260); y_ = np.where(z_ < 248, m[0]+(m[1]-m[0])*ss(z_, 232, 248), m[1]+(m[2]-m[1])*ss(z_, 248, 260)); w = ss(v, 208, 232)*(1-ss(v, 262, 270))*ss(a, 20, 30)*(1-ss(a, 57, 62))*fr; X[:, 1] -= w*np.maximum(X[:, 1]+y_*Y.Q, 0); X = lap(X, edges(F), ss(a, 24, 30)*(1-ss(a, 58, 64))*ss(v, 212, 230)*(1-ss(v, 256, 262))*fr, 8, .5)
    a, u, v = pos(X); r = np.hypot((a-35.5)/15.5, (v-270.5)/9.5); w = (1-ss(r, .95, 1.75))*fr; t = (tama(a, v)-.7)*Y.Q; X[:, 1] = X[:, 1]*(1-w)+np.minimum(X[:, 1], t)*w; return lap(X, edges(F), ss(r, .98, 1.15)*(1-ss(r, 1.5, 2.1))*fr*(v < 292), 6, .5)


def zure(a, s):
    """設計図の目は左右で同じ形ではない：本人の右目（s<0）は、目頭が約2.8px 外にある。左目の座標 a → 絵の座標"""
    return a+np.where(np.asarray(s) < 0, 2.8*(1-ss(a, 22, 38))*ss(a, 6, 17), 0)


def modosu(a, s):
    """zure の逆：絵の座標 → 左目の座標"""
    b = a
    for _ in range(12): b = b-(zure(b, s)-a)
    return b


def megasira(X):
    """目頭：穴の鼻側の縁を、絵のまつ毛の線の内側まで広げる。穴の外に描いた目頭は動かず、黒目がそこへ入ると切れて消えて見えた。左右の目の形の違いも、ここで合わせる"""
    X = X.copy(); a, u, v = pos(X); f = X[:, 1] < -18; to = np.interp(v, [266, 268.2, 270, 272, 274, 276.2], [22.4, 22.2, 21., 19.8, 18.6, 17.6]); d = (22.4-to)*(1-ss(v, 276.4, 283))*f; k = np.where(a < 22.4, 1-ss(22.4-a, 0, 13), 1-ss(a-22.4, 0, 7)); b = a-d*k
    b = b+(zure(b, X[:, 0])-b)*ss(v, 250, 264)*(1-ss(v, 277, 290))*f; m = np.abs(b-a) > 1e-9; X[m, 1] += ((tama(b, v)-tama(a, v))*Y.Q)[m]; X[m, 0] = (np.sign(X[:, 0])*b*Y.Q)[m]; return X


def jinchu(X, F):
    """鼻と唇の間：唇のすぐ上が段になって張り出し、その上が谷に見えていた（鼻と口が沈んで見える）。鼻の下から唇まで、なだらかにつなぐ"""
    X = X.copy(); a, u, v = pos(X); d = np.interp(v, [316, 318, 320, 322, 324, 326, 328, 330, 332, 334, 336], [0, -.5, -1.3, -.9, 0, 1., 2.2, 2., 1.3, .4, 0]); X[:, 1] += Y.Q*d*(1+.25*ss(a, 1, 6))*(1-ss(a, 13, 21))*(X[:, 1] < -30); F = F[X[F][:, :, 2].min(1) > 735]; return lap(X, edges(F), (1-ss(a, 14, 22))*ss(v, 317, 321)*(1-ss(v, 328, 332))*(X[:, 1] < -30), 10, .3)


HIRAKI = 5.4      # 耳の上のふちの開き。正面の設計図の耳の外の線（|x| 87.5px）に合わせた。耳たぶは動かさない
def ear(X, P, F):
    """耳：雛形の自然な形をゆがめず、そのまま設計図の場所へ置く（横顔へ合わせる時に引っぱられて斜めになるため）"""
    F_ = F[P[F][:, :, 2].min(1) > 735]; c0 = A([-22.1, 821.6]); r = np.hypot((P[:, 1]-c0[0])/9.4, (P[:, 2]-c0[1])/17.6); sd = np.abs(P[:, 0]) > 34; c1 = A([float(Y.HY(839)), float(Y.HZ(286.5))]); X = X.copy()
    ring = sd & (r > 1.02) & (r < 1.25); core = 1-ss(r, 1.0, 1.42); core[~sd] = 0; k = 1.09; th = np.radians(4.)
    for sg in (1, -1):
        m = sd & (P[:, 0]*sg > 0); d = P[:, 1:]-c0; d = d*k; d[:, 1] *= 1.08; d = np.c_[d[:, 0]*np.cos(th)-d[:, 1]*np.sin(th), d[:, 0]*np.sin(th)+d[:, 1]*np.cos(th)]; q = m & ring; B0 = np.c_[P[q, 1:]-c0, np.ones(q.sum())]; f0 = np.linalg.lstsq(B0, P[q, 0]*sg, rcond=None)[0]      # 耳のつけ根の面
        hd = m & (r > 1.35) & (r < 2.4); f1 = np.linalg.lstsq(np.c_[X[hd, 1:]-c1, np.ones(hd.sum())], X[hd, 0]*sg, rcond=None)[0]; up = P[:, 0]*sg-np.c_[P[:, 1:]-c0, np.ones(len(P))] @ f0; T = np.c_[np.zeros(len(P)), c1+d]; T[:, 0] = sg*(np.c_[d, np.ones(len(P))] @ f1+up*1.12+.2+HIRAKI*ss(d[:, 0], -7, 8)*ss(d[:, 1], -16, 3)*(1-.6*ss(d[:, 1], 6, 21))); w = (core*m)[:, None]; X = X*(1-w)+T*w
    a = ss(r, 1.0, 1.12)*(1-ss(r, 1.9, 2.6))*sd; return lap(X, edges(F_), a, 30, .5)


def futae(X):
    """上まぶた：まつ毛の線と二重の線の間を、ふっくら前へ出す（目じり側が斜めに倒れ、奥の目のまぶたがつぶれて見えた）"""
    X = X.copy(); a, u, v = pos(X); c = np.interp(a, [24, 29, 34, 40, 45, 50, 56], [260.5, 259, 258.4, 259.3, 260.8, 263.4, 266.5]); t = v-c; X[:, 1] -= Y.Q*2.2*np.exp(-(t/np.where(t > 0, 3.2, 7.))**2)*ss(a, 26, 40)*(1-ss(a, 52, 60))*(X[:, 1] < -20); return X


HOHO_V = [256, 262, 268, 274, 280, 286, 292, 298, 304, 310, 316, 322, 328, 334, 340, 346, 352, 358, 364, 371]
HOHO_D = [0, .6, 2.4, 3.8, 4.4, 4.2, 3.5, 2.6, 2.2, 2, 2.2, 2.3, 2.4, 2.3, 2.4, 2.4, 2.2, 1.4, .6, 0]      # 斜め42度の設計図より、頬の線が外へ出ていた量
def kokkaku(X):
    """斜めから見た奥の頬の線：正面と22度の線は合っていて、その間の頬の角だけが丸く張っていた。42度の外の線の所を中心に、設計図の線まで引く"""
    X = X.copy()
    for _ in range(3):
        a, u, v = pos(X); h = a*.743-(u-744)*.669; iv = np.arange(250, 379, 3.); f = X[:, 1] < 10; m = np.array([h[f & (np.abs(v-z) < 4)].max() for z in iv]); t = a*.669+(u-744)*.743
        t0 = np.array([t[f & (np.abs(v-z) < 4) & (h > q-.8)].mean() for z, q in zip(iv, m)]); t0 = ni1(t0); s_ = t-np.interp(v, iv, t0); w = np.exp(-(s_/np.where(s_ > 0, 9., 13.))**2)*np.interp(v, HOHO_V, HOHO_D)/3*(X[:, 1] < 10)*ss(h-np.interp(v, iv, m), -22, -8)*ss(np.hypot((a-37)/17, (v-270)/11), 1.02, 1.5)*Y.Q; X[:, 0] -= np.sign(X[:, 0])*.743*w; X[:, 1] += .669*w
    return X
def ni1(x): from scipy.ndimage import gaussian_filter1d as g; return g(x, 2., mode='nearest')


def head():
    P, F, uv, UV, *_ = B.load(); s = np.stack([bx(SIDE[:, 0]), bz(SIDE[:, 1])], 1); t = np.stack([Y.HY(SIDE[:, 2]), Y.HZ(SIDE[:, 3])], 1); f = RBF(s, t-s, kernel='thin_plate_spline', smoothing=.3); X = P.copy()
    X[:, 1:] += f(np.stack([np.clip(P[:, 1], -100, 60), np.clip(P[:, 2], 738, 900)], 1)); b = FRONT[:, :2]; y0 = np.full(len(b), -72.); a = np.abs(b[:, 0]-380); y0[a > 100] = -35; y0[a > 140] = -10; y0[b[:, 1] > 570] = -25
    s2 = np.stack([bx(b[:, 0]), bz(b[:, 1])], 1); s3 = s2.copy(); s3[:, 1] += f(np.stack([y0, s2[:, 1]], 1))[:, 1]; t2 = np.stack([Y.HX(FRONT[:, 2]), Y.HZ(FRONT[:, 3])], 1); g = RBF(s3, t2-s3, kernel='thin_plate_spline', smoothing=.2)
    d = g(np.stack([X[:, 0], np.clip(X[:, 2], 745, 905)], 1)); d[:, 0] = d[:, 0]; fr = 1-ss(X[:, 1], -40, -8)*.8; X[:, 0] += d[:, 0]; X[:, 2] += d[:, 1]*fr
    T = tris(X); K = [(o*Y.Q, float(Y.HZ(v)), float(Y.HY(u))) for o, v, u in DEEP]
    for it in range(4):
        m = [(0., float(Y.HZ(v)), float(Y.HY(u))-front(X, T, 0., float(Y.HZ(v)))) for v, u in PROF]; q = [(x, z, y-(front(X, T, x, z)+front(X, T, -x, z))/2) for x, z, y in K]
        if it in (0, 3): print('奥行きのずれ', [round(v[2], 1) for v in q], '真ん中', [round(v[2], 1) for v in m[::3]])
        R = A(m+q+[(x*sg, z, 0.) for x in (48, 60) for z in (750, 790, 830, 870) for sg in (1,)]); R = R[np.isfinite(R[:, 2])]; o = R[:, 0] > 0; R = np.r_[R, R[o]*[-1, 1, 1]]; h = RBF(R[:, :2], R[:, 2], kernel='linear', smoothing=1.2)
        d = np.clip(h(np.stack([X[:, 0], np.clip(X[:, 2], 755, 885)], 1)), -14, 14); X[:, 1] += d*(1-ss(X[:, 1], -46, -16))*ss(X[:, 2], 748, 764)*(1-ss(X[:, 2], 868, 892))
    import yoko_naname as N; S_ = [X]; S_.append(mild(X, F)); f_ = N.fit(S_[-1], F); S_.append(S_[-1]+calm(f_-S_[-1], X, F)); S_.append(ear(kokkaku(futae(megasira(mabuta(jinchu(rin(oku(young(N.bone(S_[-1]), F)), F), F), F)))), P, F)); np.savez(os.environ['WORK']+'/steps.npz', *S_, F=F) if os.environ.get('STEPS') else 0; return S_[-1], F, uv, UV


if __name__ == '__main__':
    X, F, uv, UV = head(); np.savez(os.environ['WORK']+'/yoko_head0.npz', X=X, F=F)
