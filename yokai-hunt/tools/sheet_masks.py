"""1枚の三面図から、正面・左・背面の輪郭を切り出す。全員2倍に拡大した画像の座標を単位にする。
→ $WORK/sheets/<名前>.npz  (front/side/back の画像と輪郭、足元の高さ)"""
import os, sys, cv2, numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy import ndimage as ndi
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = os.environ['WORK']+'/sheets'; os.makedirs(OUT, exist_ok=True)
NAMES = 'toumiko menya haha oboro_hito katashiro gaki karakasa kamaitachi tomori rokurota tsuzuri hatsu ibuki miko karasu mokugyo datara tengu butsu kappa dorotabo gama ushioni momen ningyo tsuchigumo jorogumo okinu itono enkei ryonen otaki sayo chiyo kotaro gensai zenimaru sumi shiro tanmonoya chochin shamisen oboro honeonna shino banto gashadokuro nunobito teshoji yanushi shishi mamedanuki nekomata umibozu isonade funayurei bakegani namie nadakichi akaname bakedanuki ungaikyo nue okami mio genji otama'.split()
SPLIT = dict(toumiko=(400, 630), onpumushi=(452, 900), yopiano=(403, 967), uwabaki=(308, 716), tobibako=(330, 700), dankazoe=(258, 738), menya=(380, 600), haha=(430, 600), kageboshi=(325, 700), yotsuashi=(310, 706), tenko=(330, 688), oboro_hito=(388, 660), akaname=(355, 664), bakedanuki=(366, 680), ungaikyo=(368, 682), nue=(325, 717), okami=(396, 624), mio=(396, 622), genji=(392, 634), otama=(392, 632), nadakichi=(500, 822), umibozu=(464, 884), isonade=(345, 1000), funayurei=(443, 886), bakegani=(456, 890), namie=(520, 820), mamedanuki=(345, 688), nekomata=(262, 739), shishi=(294, 736), chochin=(520, 832), shamisen=(512, 822), oboro=(406, 936), honeonna=(420, 800), shino=(528, 860), banto=(520, 850), gashadokuro=(345, 688), nunobito=(357, 672), teshoji=(370, 651), yanushi=(355, 689), tanmonoya=(450, 820), shiro=(280, 740), zenimaru=(385, 675), enkei=(400, 620), ryonen=(400, 630), otaki=(400, 632), sayo=(400, 628), kamaitachi=(236, 795), katashiro=(400, 620), karakasa=(388, 640), karasu=(376, 660), mokugyo=(388, 645), datara=(385, 645), tengu=(441, 905), kappa=(355, 670), dorotabo=(353, 673), gama=(348, 675), ushioni=(340, 681), momen=(385, 650), ningyo=(392, 640), tsuchigumo=(350, 676), jorogumo=(344, 681), okinu=(385, 640), itono=(385, 640))
FX = dict(onpumushi=1.5, yopiano=1.5, nadakichi=1.5, umibozu=1.5, isonade=1.5, funayurei=1.5, bakegani=1.5, namie=1.5, shishi=2.6, chochin=1.5, shamisen=1.5, oboro=1.5, honeonna=1.5, shino=1.5, banto=1.5, tanmonoya=1.5, tengu=1.5)      # 大きな絵は 1.5 倍
GROUND = dict(toumiko=553, onpumushi=535, yopiano=550, uwabaki=398, tobibako=414, dankazoe=404, menya=553, haha=551, kageboshi=522, yotsuashi=506, tenko=545, oboro_hito=553, akaname=532, bakedanuki=530, ungaikyo=520, nue=512, okami=553, mio=553, genji=553, otama=553, nadakichi=724, umibozu=630, isonade=530, funayurei=690, bakegani=600, namie=726, mamedanuki=553, nekomata=536, shishi=489, chochin=712, shamisen=724, oboro=606, honeonna=728, shino=726, banto=725, gashadokuro=482, nunobito=541, teshoji=533, yanushi=533, tanmonoya=722, chiyo=555, kotaro=555, gensai=555, zenimaru=555, sumi=555, shiro=527, enkei=539, ryonen=553, otaki=553, sayo=549, katashiro=548, gaki=547, karakasa=547, kamaitachi=452, tomori=547, rokurota=555, tsuzuri=555, hatsu=555, ibuki=555, miko=555, karasu=541, mokugyo=507, datara=538, tengu=718, kappa=540, dorotabo=510, gama=446, ushioni=454, momen=547, ningyo=552, tsuchigumo=440, jorogumo=434, okinu=553, itono=553)


def cut(n):
    im = cv2.imread(f'{ROOT}/art/raw/{n}_sheet.jpg'); lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); g = GROUND[n]
    bg = np.median(np.concatenate([lab[:, :24], lab[:, -24:]], 1), 1); bg = ndi.gaussian_filter1d(bg, 4, axis=0)[:, None]; d = np.linalg.norm((lab-bg)*[.7, 1.8, 1.8], axis=2)
    # 接地線（横に細く長い線）は背景扱い
    m = np.full(d.shape, cv2.GC_PR_BGD, np.uint8); m[d < 6] = cv2.GC_BGD; m[d > 16] = cv2.GC_PR_FGD; m[d > 34] = cv2.GC_FGD
    core = ndi.binary_opening(d > 10, np.ones((5, 1))); m[~ndi.binary_dilation(core, iterations=2)] = cv2.GC_BGD; m[g+7 if n != 'kamaitachi' else g+45:] = cv2.GC_BGD
    cv2.grabCut(im, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); m = ((m == 1) | (m == 3)).astype(np.uint8)
    if n == 'ushioni': m[395:][im[395:].min(2) > 128] = 0; m = m.copy(); m[425:, 520:] &= (im[425:, 520:].min(2) < 110)      # 落ち影
    if n in ('umibozu', 'isonade', 'funayurei', 'bakegani'): z0 = g-{'umibozu': 34, 'isonade': 46, 'funayurei': 22, 'bakegani': 42}[n]; q = im[z0:].astype(int); m = m.copy(); m[z0:][(q.min(2) > 116) & (q.max(2)-q.min(2) < 16)] = 0      # 足元の落ち影
    if n == 'haha':      # 白い割烹着が地の色に近い。墨の輪郭で囲まれた中を埋める
        ln = im.max(2) < 176; q = ndi.binary_closing(np.pad(ln | (m > 0), 9), np.ones((5, 5)))[9:-9, 9:-9]; f = ndi.binary_fill_holes(q); f[g-46:] = m[g-46:] > 0; f = ndi.binary_opening(f, np.ones((3, 3))) | (m > 0); m = f.astype(np.uint8)
    k, l, s, _ = cv2.connectedComponentsWithStats(m); m = np.isin(l, [i for i in range(1, k) if s[i, 4] > 160])
    if n in ('chiyo', 'kotaro', 'gensai', 'zenimaru', 'sumi', 'shiro', 'tanmonoya', 'banto', 'nekomata', 'mamedanuki', 'namie', 'nadakichi', 'haha', 'menya', 'toumiko'):      # 白い布と足袋が地の色に近い。囲まれた抜けと、足元の抜けを埋める
        z = np.zeros_like(m); z[g-42:] = True; m = m | (ndi.binary_closing(np.pad(m, 9), np.ones((3, 15)))[9:-9, 9:-9] & z); h = ndi.binary_fill_holes(m) & ~m; k, l, s, c = cv2.connectedComponentsWithStats(h.astype(np.uint8))
        for i in range(1, k):
            if n in ('nekomata', 'mamedanuki') and s[i, 4] > 700: continue
            if not (n == 'shiro' and c[i][1] < g-290 and c[i][0] > 600): m = m | (l == i)      # 巻いた尾の穴だけ残す
    a, b = SPLIT.get(n, (385, 640)); fx = FX.get(n, 2); W1 = im.shape[1]; o = {'ground': fx*g}
    if n == 'tengu': m = m.copy(); fr = m.copy(); m[300:, 441:470] = False; fr[:, 441:470] &= np.arange(m.shape[0])[:, None] > 300; a = 441      # 前の絵の翼の先が、横の絵の嘴の列まで来ている
    if n == 'nekomata': m = m.copy(); bk = m.copy(); m[:450, 717:739] = False; bk[450:, 717:739] = False; o['tailcut'] = 717      # 後ろの絵の尾の先が、横の絵の尾の列まで来ている
    if n == 'isonade':      # 三つの絵が、足先と鼻先・尾の先で重なっている。高さで分ける
        im = im.copy(); f = im[:, :362].copy(), m[:, :362].copy(); f[1][:462, 345:] = False; m = m.copy(); m[462:, 345:362] = False; bk = m[:, 990:].copy(); bk[:445, :30] = False; m[445:, 990:] = False; o['iso'] = 1
        for v, i_, m_ in (('front', f[0], f[1]), ('side', im[:, 340:1024], m[:, 340:1024]), ('back', im[:, 990:], bk)): o[v] = cv2.resize(i_, None, fx=fx, fy=fx, interpolation=cv2.INTER_CUBIC); o['m_'+v] = cv2.GaussianBlur(cv2.resize(m_.astype(np.float32), None, fx=fx, fy=fx, interpolation=cv2.INTER_CUBIC), (0, 0), 1.2) > .5
    for v, (x0, x1) in dict(front=(0, a), side=(a, b), back=(b, W1)).items():
        if n == 'isonade': break
        o[v] = cv2.resize(im[:, x0:x1], None, fx=fx, fy=fx, interpolation=cv2.INTER_CUBIC); mm = cv2.resize(m[:, x0:x1].astype(np.float32), None, fx=fx, fy=fx, interpolation=cv2.INTER_CUBIC); o['m_'+v] = (cv2.GaussianBlur(mm, (0, 0), 1.2) > .5)
    np.savez(f'{OUT}/{n}.npz', **o)
    q = []
    for v in ('front', 'side', 'back'):
        w = o[v].copy(); w[~o['m_'+v]] = (150, 60, 150)
        for z in range(0, 1100, 100):
            y = int(o['ground'])-z
            if 0 < y < w.shape[0]: cv2.line(w, (0, y), (w.shape[1], y), (0, 255, 255), 1); cv2.putText(w, str(z), (2, y-3), 0, .55, (0, 255, 255), 1)
        for x in range(0, w.shape[1], 100): cv2.line(w, (x, 0), (x, w.shape[0]), (90, 255, 90), 1); cv2.putText(w, str(x), (x+2, 16), 0, .5, (90, 255, 90), 1)
        q.append(w)
    cv2.imwrite(f'{OUT}/{n}_grid.jpg', np.hstack(q))
    return n, {v: (int(np.flatnonzero(o['m_'+v].any(0))[0]), int(np.flatnonzero(o['m_'+v].any(0))[-1]), int(fx*g)-int(np.flatnonzero(o['m_'+v].any(1))[0]), int(fx*g)-int(np.flatnonzero(o['m_'+v].any(1))[-1])) for v in ('front', 'side', 'back')}


if __name__ == '__main__':
    with ProcessPoolExecutor(4) as e:
        for r in e.map(cut, sys.argv[1:] or NAMES): print(*r)
