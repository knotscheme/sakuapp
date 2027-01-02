exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('tools/stage6.py')
r("mk('hada6', lambda: (cv2.resize(cv2.imread(f'{ROOT}/art/base/skin.png').astype(np.float32), (S, S))*A6(.52, .54, .56), .85, 2))","""HAND_ = (.355, .015, .775, .205)      # 素体の肌の絵のうち、手の所だけ（u0, v0, u1, v1）。体の写った絵は、送らない
def t_hada():
    a = cv2.imread(f'{ROOT}/art/base/skin.png').astype(np.float32); h, w = a.shape[:2]; u0, v0, u1, v1 = HAND_; a = cv2.resize(a[int((1-v1)*h):int((1-v0)*h), int(u0*w):int(u1*w)], (S, S), interpolation=cv2.INTER_CUBIC); a = cv2.bilateralFilter(a, 9, 18, 7)
    return sat(a, .72)*A6(.50, .54, .58)*(1+.035*nz6(2)+.03*nz6(9)), .85, 2
mk('hada6', t_hada)""")
r("U_ = UV[uv[fk_] if uv.shape == F.shape else F[fk_]]; U_ = U_ if M3 > 0","U_ = (np.asarray(uv, float)[UV[fk_]]-np.array(HAND_[:2]))/(np.array(HAND_[2:])-np.array(HAND_[:2])); print('手の絵', U_.reshape(-1, 2).min(0).round(3), U_.reshape(-1, 2).max(0).round(3)); U_ = U_ if M3 > 0"); r.save()
