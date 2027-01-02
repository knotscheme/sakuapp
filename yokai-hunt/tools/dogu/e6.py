import re
p='tools/lion.py'; s=open(p).read()
i=s.index("    def kneel(t, q):"); j=s.index("    def bow(t, q):")
s=s[:i]+'''    def kneel(t, q):      # 脚を斬られて崩れ、顎から地に落ちる。長くもがいて、ようやく起き上がる（顔へ刃が届く、ただ一つの隙）
        f = E(t, .15, .85)*(1-E(t, 8.7, 9.7)); im = np.exp(-6*max(t-.85, 0))*np.sin(15*max(t-.85, 0))*(t > .85); br = f*np.sin(pi2*t/1.1); w = ho(t, 4.2, 4.6, 5.6, 6.1)+ho(t, 7.3, 7.6, 8.4, 8.8); tr = w*np.sin(pi2*t*2.3)
        a = 25*f+2*im-3*w; v = piv(a, HJ); q.update(move=v+[0, -36*f, -66*f+4*br+7*w], Hips=(a, 0, 0), Rump=(-9*f+2*tr, 0, 0), Chest=(9*f+br, 0, 2.5*tr), Neck=(16*f+5*im+1.5*br, 5*f+4*tr, 0), Head=(-36*f-6*im, 10*f*(1-w)+2*br+5*tr, 3*tr), Jaw=(9*f+6*br+20*ho(t, .05, .2, .3, .7)+8*w, 0, 0), Tail1=(16*f, 0, 10*tr))
        q['fL'] = (56*f+6, -14-210*f, 0, 0); q['fR'] = (-56*f-6, 26-150*f, 0, 0); return ears(q, 26*f, 1.)
'''+s[j:]
assert s.count("('kneel', 5.0, kneel)")==1; s=s.replace("('kneel', 5.0, kneel)","('kneel', 10.0, kneel)"); open(p,'w').write(s)
p='rbx/src/shared/Config.luau'; s=open(p).read(); i=s.index("-- 催しの討伐：大獅子。"); j=s.index("C.foe.shishi =",i)
b='''-- 催しの討伐：大獅子。高さ二十四メートル。数字は、本当の大きさでのメートル（上の倍率は掛けない）
-- limbs: 刃が届く所 { 骨, 骨, 太さ, 下げる, 前へ, 所 }、turn: 向き直る速さ（ラジアン/秒）、view: 画面を引く時の大きさ、sight: 追ってくる距離、out: 縁の外へも出てくる余地
-- room: 前へ走る長さ（場の外へは走り出さない）、back: 後ろにいる相手へも使う、far: 遠くの一人を狙う
-- fell: 脚を斬ると崩れが溜まり、満ちると倒れる。傷が入るのは、倒れている間の顔だけ。need: 崩すのに要る傷の量, at: 倒れた顔までの距離, r: 顔の広さ, from・to: 顔が地にある間（秒）, rest: 起きてから次に崩せるまで
C.size.shishi = 12
;(C.mobs :: any).shishi = { name = "大獅子", hp = 7200, size = 12, view = 5, body = 6.2, reach = 17, sight = 90, out = 18, turn = 1.3, giant = true, move = "walk", v = 6.4, near = 12, gain = 90, flinch = 1e9, big = true, boss = true, rest = 2.4, area = { 0, 0, 29 },
	fell = { need = 950, at = FACE_AT, r = 6.5, from = 0.7, to = 8.9, rest = 5, parry = 14, ougi = 60 },
	limbs = {
		{ "FLowerL", "FPawL", 1.7, 1.8, 0, "leg" }, { "FLowerR", "FPawR", 1.7, 1.8, 0, "leg" }, { "HMetaL", "HPawL", 1.7, 1.8, 0, "leg" }, { "HMetaR", "HPawR", 1.7, 1.8, 0, "leg" },
		{ "Head", "Jaw", 3.4, 1.8, 3.0, "face" },
	},
	react = { parry = { "hit", 1.05, 1 }, kneel = { "kneel", 9.9, 1 } },
	attacks = {
		{ clip = "bite", speed = 1, lock = 0.62, stop = 2.15, range = { 7, 19 }, w = 4, clack = { 1.0, 1.28 }, hits = { { kind = "circle", at = 12.8, from = 0.95, to = 1.08, r = 4.6, dmg = 17, parry = true }, { kind = "circle", at = 12.8, from = 1.23, to = 1.36, r = 4.6, dmg = 13, parry = true } } },
		{ clip = "claw", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 14 }, w = 4, hits = { { kind = "circle", at = 8.4, from = 0.94, to = 1.12, r = 5.4, dmg = 16, parry = true } } },
		{ clip = "stomp", speed = 1, lock = 0.80, stop = 2.7, range = { 0, 20 }, w = 3, cry = 0.4, hits = { { kind = "circle", at = 8, from = 1.38, to = 1.50, r = 5.4, dmg = 20 }, { kind = "ring", at = 8, from = 1.44, to = 2.74, r = 22, speed = 16, dmg = 11, slam = 3.6 } } },
		{ clip = "whirl", speed = 1, lock = 0.70, stop = 4.2, range = { 6, 20 }, w = 3, mane = true, hits = { { kind = "arc", from = 1.28, to = 1.42, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 1.88, to = 2.02, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 2.48, to = 2.62, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 3.16, to = 3.34, r = 19, ang = 50, dmg = 15, parry = true } } },
		{ clip = "ram", speed = 1, lock = 1.05, stop = 3.2, range = { 18, 44 }, w = 3, room = 32, hits = { { kind = "body", from = 1.28, to = 2.40, r = 6.6, at = 6, dmg = 22 } } },
		{ clip = "spin", speed = 1, lock = 0.10, stop = 2.4, range = { 0, 12 }, w = 2, back = true, hits = { { kind = "body", from = 0.86, to = 1.46, r = 12.4, dmg = 15 } } },
		{ clip = "leap", speed = 1, lock = 0.95, stop = 3.2, range = { 18, 40 }, w = 3, room = 24, high = { 1.05, 1.92 }, hits = { { kind = "body", from = 1.93, to = 2.10, r = 9, dmg = 24 }, { kind = "ring", from = 2.0, to = 3.3, r = 24, speed = 17, dmg = 11, slam = 4.4 } } },
		{ clip = "breath", speed = 1, lock = 1.2, stop = 5.4, range = { 18, 70 }, w = 0, far = true, breath = { 0.15, 2.30, 4.35 }, hits = { { kind = "beam", from = 2.36, to = 4.30, a0 = 30, a1 = -30, t0 = 2.45, t1 = 4.20, r = 2.2, near = 21, far = 46, dmg = 26 } } },
	} }
'''
open('/tmp/claude-0/s/610201669388/scratchpad/lioncfg.txt','w').write(b)
s=s[:i]+b.replace('FACE_AT','13')+s[j:]; open(p,'w').write(s)
