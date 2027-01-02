exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('tools/stage6.py')
r("HAND_ = (.355, .015, .775, .205)","HAND_ = (.565, .005, .77, .21)")
r("    return sat(a, .72)*A6(","""    sys.path.insert(0, f'{ROOT}/tools'); import body_base as B; _, _, uv, UV, _, _ = B.rig(); q = (np.asarray(uv, float)-(u0, v0))/((u1-u0), (v1-v0)); t = q[UV]; t = t[((t > -.02) & (t < 1.02)).all((1, 2)) & (np.asarray(uv, float)[UV][..., 1].max(1) < .19)]; m = np.zeros((S, S), np.uint8)
    for p in t: cv2.fillConvexPoly(m, np.round(np.c_[p[:, 0]*S, (1-p[:, 1])*S]).astype(np.int32), 1)
    n_, l_, st_, _ = cv2.connectedComponentsWithStats(m); m = (l_ == 1+st_[1:, 4].argmax()).astype(np.uint8); base = np.median(a[m > 0], 0); m = cv2.GaussianBlur(cv2.dilate(m, np.ones((9, 9), np.uint8)).astype(np.float32), (0, 0), 4)[..., None]; a = a*m+base*(1-m)      # 手のまわりは、ただの肌の色
    return sat(a, .72)*A6(""")
r("; U_ = U_ if M3 > 0","; U_ = np.where((U_[..., 1] > 1.).any(1)[:, None, None], .03, U_); U_ = U_ if M3 > 0"); r.save()
