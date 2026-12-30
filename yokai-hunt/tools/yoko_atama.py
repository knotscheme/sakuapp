"""頭の大きさ：設計図は 6.4 頭身。立体では頭が大きく見えるので、色と影を付け終わった後に、頭と髪だけを首の付け根から小さくする。
yoko_parts.npz（設計図と同じ寸法。測る・色を写す用）→ yoko_final.npz（見せる・ゲームへ出す用）"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y
OO = .93      # 頭の大きさ
TE = .88      # 手の大きさ（手首から先。設計図より8%長く、腕と頭を細くした分も合わせる）
KUBI = np.array([0, 10., 752])
def atama(o=OO):
    w = os.environ['WORK']; k = dict(np.load(w+'/yoko_parts.npz')); nm = k['names'][k['part']].astype(str); V = k['V'].astype(float); BODY = ('torso', 'sleeve', 'cuff', 'collar', 'eriin', 'tail', 'band', 'knot', 'tag', 'skirt', 'leg', 'shoe', 'sole', 'heel', 'kou', 'strap', 'buckle', 'pin', 'hand')
    m = ~np.any([np.char.startswith(nm, b) for b in BODY], 0); t = np.clip((V[:, 2]-715)/60, 0, 1); t = t*t*(3-2*t); f = 1-(1-o)*t*m; V = KUBI+(V-KUBI)*f[:, None]
    for g in 'LR': h = nm == 'hand_'+g; c = np.array(Y.P['Hand'], float)*[1 if g == 'L' else -1, 1, 1]; V[h] = c+(V[h]-c)*TE
    k['V'] = V.astype(k['V'].dtype); np.savez(w+'/yoko_final.npz', **k); z = V[m][:, 2].max(); return z
if __name__ == '__main__': z = atama(); print('背', round(z), '頭身', round(z/(z-(752+(765-752)*OO)), 2))
