"""陽子の母だけの動き（陽子編一章の終わり）。戸を開ける to・手をふく te・「どちらさま」dochira・霧の声に気づいて呼びかける yobikake
手の値は、体の前で重ねた手からのずれ。R0/L0 は重ねた時の手首の位置"""
import numpy as np
A = np.array; st = lambda u: (lambda v: v*v*(3-2*v))(np.clip(u, 0, 1)); L0, R0 = A([66, -148, 572.]), A([-64, -167, 577.]); OR = A([.84, -.14, -.54, -.10, .95, -.24]); OL = A([-.80, -.10, -.60, .10, .95, -.24])
def te_(P, O, side, w): return tuple((A(P, float)-(R0 if side else L0))*w)+(0,), tuple((A(O, float)-(OR if side else OL))*w)
def soe(w): h, o = te_((58, -140, 590), (-.95, -.10, -.28, .06, .98, -.10), 0, w); return dict(hL=h, hLo=o)      # 残った左手は、垂らさずお腹に添える
def moves(idle):
    def to(p):      # 引き戸を、右手で横へ引く。半歩出て、相手を見る（3.6秒）
        t = p*3.6; u = st(t/.55)*(1-st((t-2.15)/.8)); s = st((t-.55)/.95); lean = st((t-.3)/.5)*(1-st((t-1.7)/.8)); h, o = te_((-48-128*s, -212+10*s, 692), (.20-.34*s, -.40, .89, -.10-.10*s, -.93, -.33), 1, u)      # 手のひらを戸へ向け、指は上、親指は内
        return {**idle(p*0), 'hR': h, 'hRo': o, **soe(u), 'hRb': 24+32*u, 'Hips': (2*lean, 0, -5*s*lean), 'Spine': (4*lean, 0, 0), 'Chest': (4*lean, 0, 7*lean-15*s*lean), 'Neck': (2*lean, 0, 0), 'Head': (3*lean, 0, 6*s*lean), 'UpperArmR': (0, 5*u, 0)}
    def te(p):      # 前掛けで手をふく。うつむいて、右、左、と返す（くり返し 3.2秒）
        w = 2*np.pi*p; a, b = np.sin(2*w), np.sin(w); hr, orr = te_((-40+15*a, -172-4*b, 566+12*b), (.80, -.10, -.55, -.10, .96, -.10+.18*a), 1, 1); hl, ol = te_((60-9*a, -146, 566-6*b), (-.78, -.08, -.62, .10, .96, -.18-.14*a), 0, 1)
        return {**idle(p*0), 'hR': hr, 'hRo': orr, 'hL': hl, 'hLo': ol, 'Spine': (2.5, 0, 0), 'Chest': (4+.6*b, 0, 1.6*b), 'Neck': (6, 0, 0), 'Head': (13+1.2*b, 1.5*b, 2*b)}
    def dochira(p):      # 顔を見て、首をかしげ、手を胸の前へ。知らない人を見る目。終わりに小さく会釈（5.4秒）
        t = p*5.4; u = st((t-.75)/.75)*(1-st((t-3.7)/.95)); k = st((t-.55)/.65)*(1-st((t-3.0)/.7)); e = np.exp(-((t-3.85)/.34)**2); br = np.sin(2*np.pi*p*2); h, o = te_((-44, -140-6*np.sin(np.pi*u)*(t < 1.6), 694+1.5*br), (.78, -.12, .60, .02, .98, .16), 1, u)
        return {**idle(p*0), 'hR': h, 'hRo': o, **soe(u), 'Hips': (-1.5*k, 0, 0), 'Spine': (-1.5*k+2*e, 0, 0), 'Chest': (-1.8*k+3*e-.5*br, 0, 2*k), 'Neck': (-1.5*k+3*e, 2.5*k, 0), 'Head': (2*k+7*e, 7.5*k, -3*k), 'UpperArmR': (0, 6*u, 0)}
    def yobikake(p):      # 霧の方へ顔を向け、半ば手を伸ばしかけて、止める（5.0秒）
        t = p*5.; u = st((t-1.1)/.9)*(1-st((t-3.3)/1.1)); k = st((t-.3)/.7)*(1-st((t-3.7)/1.1)); h, o = te_((-86, -262, 668), (-.05, -.93, .30, .62, .30, -.66), 1, u)
        return {**idle(p*0), 'hR': h, 'hRo': o, **soe(u), 'Hips': (2.5*u, 0, 3*k), 'Spine': (3.5*u, 0, 2*k), 'Chest': (3.5*u, 0, 4*k), 'Neck': (-1*k, 0, 3*k), 'Head': (-3*k, -2*u, 8*k), 'UpperArmR': (-6*u, 4*u, 0)}
    return dict(to=(3.6, to, 0), te=(3.2, te, 0), dochira=(5.4, dochira, 0), yobikake=(5., yobikake, 0))
